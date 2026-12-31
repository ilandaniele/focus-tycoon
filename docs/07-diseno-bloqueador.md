# Diseño: límites y bloqueo de apps durante el foco

Estado (21/12/2026): implementado.
- Android: plugin en `native/android/app-blocker` (Kotlin, AAR en `addons/AppBlocker/bin`, se recompila con `./gradlew copyAars`). Probado en el emulador: permisos, selector, bloqueo, pausa, reanudar y terminar.
- iOS: plugin en `native/ios/app-blocker` (ObjC++ y Swift, se compila en el workflow `iOS simulator`) y tres extensiones (monitor, pantalla de bloqueo y reporte de uso) que `add_extensions.rb` agrega al proyecto de Xcode exportado. En el simulador solo se comprueba que compila y arranca: probar el bloqueo de verdad requiere un iPhone real, la cuenta de Apple paga y el entitlement Family Controls.
- En iOS, las ventanas de foco futuras de menos de 15 minutos no se bloquean, porque DeviceActivity no acepta intervalos más cortos. La ventana en curso se bloquea siempre.

Límite diario (27/12/2026, solo Android):
- La persona elige apps y un límite total por día (15 a 120 min). Al llegar, salta la pantalla aunque el juego esté cerrado. Avisa cuando quedan 5 min.
- La pantalla ofrece volver al parque o "5 minutos más" (el botón se habilita a los 5 s). Nunca encierra: el botón de inicio del teléfono sigue funcionando.
- `UsageTracker` suma el uso del día con los eventos de Android desde la medianoche. `BlockerService.sync` arranca o detiene el servicio y `BootReceiver` lo reanuda al reiniciar o actualizar.
- iPhone: apagado en `NativeAppBlocker.is_supported()`. En iPhone y en la web la tarjeta dice "por ahora en Android, en iPhone muy pronto".

Investigación de diciembre de 2026 (políticas de Play, documentación de Godot 4.7 y foros de Apple).

## Objetivo
Durante una sesión de foco, la persona puede elegir apps que la distraen (por ejemplo TikTok o Instagram) para que queden bloqueadas hasta que termine la sesión. Fuera de la sesión, puede ver cuánto las usó.

## Reglas del producto
- Opcional y apagado por defecto. Se activa en Ajustes › "Bloquear apps durante el foco".
- Nunca encierra a nadie: terminar la sesión desbloquea todo al instante, y los descansos programados también desbloquean.
- No castiga: abrir una app bloqueada solo muestra la pantalla de bloqueo. No quita monedas, no corta rachas y no cambia la economía.
- Las recompensas no dependen del uso de otras apps. En iOS es imposible (los minutos no salen del sistema) y en Android lo mantenemos igual para que las dos plataformas se comporten igual.
- El texto dice "bloquea las apps que elijas mientras dura la sesión". Nunca dice que mide o garantiza la concentración real, y no hace promesas de salud.
- Los datos de uso nunca salen del teléfono: no se sincronizan, no van al servidor y no se usan para publicidad.

## Plataformas

### Android (Play)
Camino elegido: permiso de acceso al uso + servicio en primer plano + pantalla superpuesta. No usamos AccessibilityService: Play no lo permite para apps que no son de accesibilidad sin una declaración con video, el riesgo de rechazo es alto y Android 16 puede revocarlo.

- **Medir:** `UsageStatsManager` con el permiso `PACKAGE_USAGE_STATS`. La persona lo concede en Ajustes con `Settings.ACTION_USAGE_ACCESS_SETTINGS`. Da los minutos por app y día, y la app que está en pantalla (último `ACTIVITY_RESUMED`).
- **Elegir apps:** listar las apps con ícono en el launcher usando `<queries>` con la intención `MAIN/LAUNCHER`. No pedir `QUERY_ALL_PACKAGES`, que Play restringe.
- **Bloquear:** al iniciar la sesión (con la app en primer plano) arranca un servicio en primer plano de tipo `specialUse`. Cada ~1 s revisa la app en pantalla; si está en la lista, muestra una pantalla superpuesta de Focus Tycoon con el tiempo restante y el botón "Volver a mi parque". Necesita el permiso "Mostrar sobre otras apps" (`SYSTEM_ALERT_WINDOW`), que la persona concede en Ajustes.
- **Fin:** el servicio se detiene solo a la hora de fin, aunque se cierre el juego.
- **Plugin:** plugin Android v2 de Godot (Kotlin, `GodotPlugin`, `@UsedByGodot`, señales), como `addons/NotificationSchedulerPlugin`. Docs: https://docs.godotengine.org/en/4.7/tutorials/platform/android/android_plugin.html
- **Trámites en Play Console:** declaración del servicio en primer plano `specialUse` con un video del flujo, aviso destacado dentro de la app antes de pedir los permisos, y actualizar el formulario de seguridad de datos y la política de privacidad.

### iOS (App Store)
Camino único: Screen Time API (iOS 16+, autorización individual).

- **Elegir apps:** `FamilyActivityPicker`. Devuelve tokens opacos: el juego nunca ve qué apps son, solo puede mostrarlas con `Label(token)`.
- **Bloquear:** al iniciar la sesión, `ManagedSettingsStore().shield.applications = tokens`; al terminar, se vacía. Además se programa un `DeviceActivitySchedule` con la hora de fin, así una extensión `DeviceActivityMonitor` quita el bloqueo aunque el juego esté cerrado.
- **Pantalla de bloqueo:** extensiones `ShieldConfiguration` y `ShieldAction` con los colores del juego y el botón "Volver a mi parque".
- **Medir:** los minutos solo se pueden mostrar dentro de una vista de una extensión `DeviceActivityReport`. El juego no puede leer los números.
- **Requisitos:**
  - Cuenta paga de Apple Developer (US$99 por año).
  - Entitlement Family Controls (Distribution), que Apple aprueba a mano. Se pide en https://developer.apple.com/contact/request/family-controls-distribution y tarda de 1 a más de 5 semanas. Es lo que más demora: conviene pedirlo apenas se pague la cuenta.
- **Integración con Godot:**
  - El código nativo va como plugin iOS (`.gdip` + `.xcframework` en `res://ios/plugins`).
  - Las cuatro extensiones y el App Group no se pueden declarar desde Godot. Se agregan al proyecto de Xcode exportado con un script posterior al export (XcodeGen o la gema `xcodeproj`), que corre en el workflow de macOS de GitHub Actions.

### Web
El bloqueo no está disponible y la opción no aparece. El freno del contador sí (ver abajo).

## Arquitectura en el juego
- `FocusTimer.focus_windows(now)` (dominio, con tests): devuelve las ventanas de foco que quedan, sin los descansos. Si la sesión está en pausa o terminó, la lista está vacía.
- `scripts/platform/app_blocker_backend.gd`: interfaz que no hace nada (web, escritorio y tests).
- `scripts/platform/native_app_blocker.gd`: llama al singleton `AppBlocker`, que tiene la misma API en Android y en iOS.
- El autoload `Platform` elige la implementación, igual que con las notificaciones.
- Métodos de la interfaz:
  - `is_supported()`
  - `permission_state()`
  - `request_permissions()`
  - `pick_apps()`
  - `selected_count()`
  - `start_blocking(end_unix)`
  - `stop_blocking()`
  - `show_usage_report()`
- Señales: `permissions_changed` y `selection_changed`.
- Cada cambio de fase de `FocusService` llama a `Platform.sync_app_block(ventanas)`, que bloquea o desbloquea. El selector y el reporte de uso son diálogos nativos.
- Nada de esto toca `Economy`.

## Interfaz
- **Ajustes:**
  - interruptor "Bloquear apps durante el foco";
  - botón "Elegir apps (N)";
  - estado de los permisos, con un botón para concederlos;
  - "Ver mi uso": en iOS abre la vista del Report; en Android muestra una lista simple de hoy y de la semana.
- **Antes de pedir permisos:** pantalla de aviso propia que explica qué se pide, para qué, y que los datos no salen del teléfono. Es la misma que se graba para el video de Play.
- **Pantalla de foco:** un candado pequeño cuando el bloqueo está activo.
- **Textos:** nuevas claves en `locale/{en,es,de,fr}.json`.

### Recordatorio para cerrar la app
Ajuste `app_reminder_min` (0, 1, 5, 10 o 15; apagado por defecto). El servicio avisa "Cierra <app>" con los minutos de hoy al entrar a una app elegida y repite mientras siga abierta, con o sin sesión y sin límite diario. No bloquea nada. En iPhone todavía no existe; en la web no es posible.

### Freno del contador al usar otra app
Ajuste `away_pause` (prendido por defecto; pide el permiso con una explicación al empezar la primera sesión). Vale para foco y meditación. Pausa el tiempo, no quita nada: la sesión sigue donde estaba al tocar "Reanudar".

- **Sigue contando:** juego minimizado, pantalla de inicio, pantalla apagada, Ajustes del teléfono o la pantalla de bloqueo del juego.
- **Android:** el servicio muestra un aviso fijo con la cuenta regresiva durante toda la sesión. Si otra app está abierta `away_grace_s` segundos, guarda la hora, cancela los avisos de fin de fase y avisa. Solo necesita "Acceso al uso". Sin ese permiso el contador sigue.
- **Web:** `IdleDetector` (Chrome y Edge) dice si la persona usa la computadora, no qué abre. Si está activa fuera del juego por más de un minuto, se frena desde el momento en que empezó. Sin permiso, en Firefox o en Safari el contador sigue.
- **iPhone:** no es posible saber si hay otra app abierta. La opción no aparece.

## Fases y costo
1. **Android, solo medir** (permiso de uso, lista de apps, "Ver mi uso"): 2 a 3 días. No exige declaraciones especiales en Play.
2. **Android, bloquear** (servicio `specialUse` y pantalla superpuesta): 3 a 4 días, más la declaración en Play con video.
3. **iOS:**
   - plugin, extensiones y script de Xcode: 5 a 7 días;
   - requiere la cuenta de Apple paga y el entitlement aprobado;
   - sin Mac, se compila en GitHub Actions; probar el bloqueo de verdad requiere un iPhone real con el entitlement de desarrollo.
4. **Textos legales:** política de privacidad, formulario de seguridad de datos de Play y etiquetas de privacidad de App Store.

Recomendación: hacer la fase 1 y la fase 2 después de que la app esté publicada en Play (para no sumar declaraciones a la primera revisión). Pedir el entitlement de Apple en cuanto se pague la cuenta.

## Riesgos
- Play puede rechazar el uso de `specialUse` si el video no muestra claramente que la persona activa el bloqueo.
- Apple puede tardar semanas o rechazar el entitlement. En ese caso, iOS sale sin bloqueo.
- Los fabricantes con ahorro de batería agresivo (Xiaomi, Samsung) pueden matar el servicio. Hay que mostrar una guía para excluir la app de la optimización de batería.
