# Pasos pendientes

Todo lo que se puede hacer sin dinero, teléfono ni Mac ya está hecho (ver `docs/ESTADO.md`). Lo que sigue necesita al dueño de la cuenta. Orden recomendado:

## 1. Backup de la keystore (gratis, antes que nada)
Copiar `~/.focus-tycoon/release.keystore` y `~/.focus-tycoon/release.env` a un lugar seguro fuera de esta PC (gestor de contraseñas o disco externo). Sin esa clave no se puede actualizar la app en Play.

## 2. Perfilado en teléfono real (6.2, gratis)
1. En el teléfono: Ajustes › Acerca del teléfono › tocar 7 veces "Número de compilación". Luego Opciones de desarrollador › Depuración USB.
2. Conectar por USB y aceptar la huella de la PC.
3. Instalar y medir:
   ```bash
   adb install -r build/android/focus-tycoon-debug.apk
   adb shell dumpsys meminfo com.focustycoon.game
   adb shell dumpsys gfxinfo com.focustycoon.game
   ```
4. Jugar 5 minutos (mover cámara, colocar objetos, sesión de foco) y anotar PSS total y fps en `docs/ESTADO.md` 6.2.
5. Probar la notificación de fin de foco con el teléfono bloqueado.

## 3. Google Play (6.6 Android, USD 25 una vez)
1. Cuenta creada el 21/12/2026 (personal, "Ilan Daniele"). Prueba cerrada: 12 testers durante 14 días antes de producción; grupo y mensaje en `docs/store/testers.md`.
2. App creada el 22/12/2026 (id de Play Console 4975243610455852899, paquete `com.focustycoon.game`). Ya cargados: ficha en en-US, es-419, es-ES, de-DE y fr-FR, contenido de la app, contacto, 178 países y el grupo de testers en Pruebas cerradas › Alpha.
3. Ficha: copiar `docs/store/listing.{es,en,de,fr}.md` (de y fr solo traen los textos visibles). Gráficos: correr `godot --path . -s res://tools/store_shots.gd -- --benchmark --locale=en` (o `es`, `de`, `fr`; sale en `build/store/<idioma>/`) (con ventana) y subir de `build/store/` el ícono `icon_512.png`, el gráfico destacado `feature_graphic.png` y las capturas `play_*.png` (mínimo 2; la de progreso usa sesiones demo de la última semana).
4. Política de privacidad: https://github.com/ilandaniele/focus-tycoon/blob/main/docs/store/privacy.es.md
5. Clasificación de contenido y seguridad de datos: respuestas en `docs/store/listing.*.md`. Bloqueo de apps: declaración `specialUse` y video en `docs/store/declaraciones-bloqueador.md`.
6. Versión 3 (0.2.1) aprobada y publicada en Pruebas cerradas › Alpha el 22/12/2026. Versión 6 (crecimiento de plantas y animales) publicada el 26/12/2026. El enlace de inscripción está en `docs/store/testers.md`: falta pasarlo a 12 testers y que sigan inscritos 14 días seguidos.
7. **Hecho (2026-12-23):** perfil de pagos creado y 5 compras únicas activas en 174 países: `premium` US$ 26,99; `focus_pro` US$ 52,90; `cosmetic_pack_garden`, `cosmetic_pack_night` y `cosmetic_pack_winter` US$ 7,50. Opción de compra `buy`; textos en en-US, es-419, es-ES, de-DE y fr-FR, tomados de `store.<id>` y `store.<id>.desc` de `locale/*.json`. Google redondea la carga masiva de precios (52,90 pasa a 54,99): los países en dólares sin IVA se corrigieron uno por uno. Inscripto en la comisión del 15 % desde el 2026-12-25 (grupo de cuentas "Ilan Daniele", sin otras cuentas asociadas). Cuenta bancaria agregada el 2026-12-25, con verificación pendiente: falta confirmar en el perfil de pagos el monto del depósito de prueba de Google (Configuración › Perfil de pagos).
8. Canal interno activo desde 2026-12-23 con la versión 4 (compras activadas) y la lista "Purchase testers", que también es la de testers de licencias (no se les cobra). **Compras probadas (2026-12-24)** en el emulador `focus_play` (android-36 con Google Play, cuenta de tester de licencias): los 5 precios, compra de `cosmetic_pack_garden` con tarjeta de prueba, confirmación (la compra sigue activa 8 minutos después), restauración tras borrar los datos y cancelación. Se usó un APK de la versión 4 instalado a mano (preset "Android", `--export-release`), porque Play seguía entregando la versión 3 a esa cuenta 90 minutos después de unirse al canal interno. Versión 5 (crecimiento de plantas y animales) publicada en el canal interno el 2026-12-25; la planta nueva y su ficha se probaron en el emulador con un APK de la versión 5. Play entregaba la versión 3 porque la cuenta estaba en la prueba cerrada y no en la interna (una cuenta recibe solo una de las dos); invitación a la interna aceptada el 2026-12-25. Play entregó la versión 5 en el emulador ese mismo día, después de borrar los datos de la app Google Play Store (guardaba la prueba anterior). Enlace: https://play.google.com/apps/internaltest/4700245150675431722.
9. **Antes de producción:** el preset "Android AAB" lleva `custom_features="closed_test"`, que abre todo lo premium a los testers sin guardarlo como compra. Vaciar ese campo, volver a exportar y actualizar la declaración "Sign in details" (hoy dice que nada requiere pago).
10. **Versión 7 en revisión** desde el 2026-12-27: `build/android/focus-tycoon-release.aab` y notas en `docs/store/novedades-v7.md`.
11. **Versión 8 (0.3.0): aprobada y publicada el 2026-12-27** (prueba cerrada, declaración del bloqueador y textos de la ficha). **Versión 9 (0.4.0): aprobada y publicada el 2026-12-27.** **Versión 10 (0.4.1): aprobada y publicada el 2026-12-28**. **Versión 11 (0.4.2): aprobada y publicada el 2026-12-28** (`build/android/focus-tycoon-release-v11.aab`, notas en `docs/store/novedades-v11.md`). **Versión 12 (0.5.0): aprobada y publicada el 2026-12-29** (`build/android/focus-tycoon-release-v12.aab`, notas en `docs/store/novedades-v12.md`), junto con la descripción sin foto del parque, los gráficos nuevos en los 5 idiomas (declarados sin etiqueta de IA) y el texto actualizado del bloqueador. **Versión 13 (0.5.1): aprobada y publicada el 2026-12-29** (`build/android/focus-tycoon-release-v13.aab`, notas en `docs/store/novedades-v13.md`) **Versión 14 (0.5.2): enviada a revisión el 2026-12-29** (`build/android/focus-tycoon-release-v14.aab`, notas en `docs/store/novedades-v14.md`). **Versión 15 (0.5.3): preparada el 2026-12-30, sin subir** (`build/android/focus-tycoon-release-v15.aab`, notas en `docs/store/novedades-v15.md`). Al subirla: agregar el texto de `declaraciones-bloqueador.md` y publicar la política de privacidad nueva (merge de dev a main).
12. Para cada versión nueva: subir `version/code` en `export_presets.cfg` (preset "Android AAB") y volver a exportar.

## 4. iOS (6.5, USD 99 por año para publicar)
1. Sin Mac: el workflow "iOS simulator" de GitHub Actions compila y corre el juego en el simulador en cada push a `dev` o `main`. La captura queda en el artifact `ios-simulator` de cada corrida.
2. Capturas de App Store Connect (6,9"): `build/store/appstore_*.png`, mismo comando que arriba.
3. Para publicar: cuenta Apple Developer, poner el Team ID real en el preset "iOS" de `export_presets.cfg` y firmar. Se puede firmar en CI con certificados guardados como secrets de GitHub, sin Mac propia. Pedir también el entitlement Family Controls: texto y bundle IDs en `docs/store/declaraciones-bloqueador.md`.
4. Plugins iOS: el workflow compila godot-storekit2 y godot-notification-scheduler v6.0 contra Godot 4.7.2 (`.github/scripts/build-ios-plugins.sh`, con caché) y los incluye en el export. En el simulador el juego arranca con los backends `AppleStore` y `PluginNotificationBackend`. Falta probar compras reales en TestFlight con productos creados en App Store Connect.

## 5. Opcional
- El email de contacto es público en `docs/store/`. Si preferís, usar una dirección solo para soporte.
