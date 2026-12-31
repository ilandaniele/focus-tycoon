# Declaraciones del bloqueo de apps

Textos listos para pegar en Play Console y en el pedido a Apple. Están en inglés porque los leen los revisores.

## Google Play: servicio en primer plano `specialUse`

Dónde: Play Console › Supervisar y mejorar › Contenido de la app › Servicios en primer plano. Aparece después de subir un AAB que use el servicio.

Video: `docs/store/app-blocker-demo.mp4` (2 min 45 s, versión 8, grabado en el emulador con la app en inglés). Play pide un enlace, así que hay que subirlo a un lugar donde el revisor lo pueda abrir sin pedir acceso (por ejemplo, YouTube como "No listado").

**Enviado el 2026-12-27 con la versión 8**, con este texto y el video en https://www.youtube.com/watch?v=TsG4F8LML4g (no listado). Con la versión 9 (2026-12-27) se actualizó el texto para los modos avisar, interrumpir y bloquear; el campo admite unas 1000 letras, así que allí va una versión resumida. El video sigue siendo el de la versión 8. Con la versión 12 (2026-12-29) se sumaron los avisos para cerrar apps, que el video no muestra.

**Description of the functionality**

> Focus Tycoon is a focus timer. The user can optionally choose apps that distract them and have the game react when they open those apps: while a focus session is running, after a daily time limit the user sets, or as a repeating reminder to close them. All options are off by default. The user picks the reaction: a notification only, a full-screen notice that can also open the app for 5 minutes, or a full-screen notice with only a button back to the game. The foreground service runs only when the user has turned an option on, granted the permissions and chosen at least one app: during a focus session, or all day while a daily limit or the reminder is on (it resumes after a restart). The service checks which app is in the foreground to know when to react. A visible notification stays on while the service runs, showing the minutes used today when a daily limit is set. The service stops when the session is paused, ends or is cancelled, and when the user turns the daily limit and the reminder off. No app usage data leaves the device.

**Agregado con la versión 15 (2026-12-30), resumido para entrar en 1000 letras** (el servicio ahora también corre en toda sesión de foco o meditación):

> During a focus or meditation session the user started, the service also shows an ongoing notification with the countdown. If the user grants Usage access and keeps the "Pause the timer if I use another app" setting on, the service pauses the countdown and alerts the user when another app stays open for a few seconds. It stops when the session ends.

**Why no other foreground service type fits**

> The service does not play media, track location, sync data, or use the camera, microphone or a connected device. It must run for the whole focus session, or all day while the user keeps a daily limit or the reminder, which is longer than a short service allows.

**User impact if the task is deferred**

> The user starts a session and expects the chosen apps to be paused at that moment. If the start is deferred, those apps open normally and the feature fails at the time the user asked for it.

**User impact if the task is interrupted**

> If the service is paused or restarted, the chosen apps open normally in the middle of the session the user started. The focus timer itself keeps working and no data is lost.

**What the video shows**

> 1. Focus: the user opens the app blocking card and reads the in-app disclosure.
> 2. The user grants Usage access and Display over other apps.
> 3. The user chooses Chrome as the app to block and sets a daily limit.
> 4. The service notification shows the minutes used today.
> 5. When Chrome reaches the limit, the notice appears. "5 more minutes" lets the user continue; "Back to my park" returns to the game.
> 6. The user turns on "Block during focus" and starts a session: opening Chrome shows the blocking notice.
> 7. The user ends the session and turns the limit off: Chrome opens normally and the notification is gone.

## Apple: entitlement Family Controls (Distribution)

Requiere la cuenta de Apple Developer paga. Lo pide el Account Holder, en Certificates, Identifiers & Profiles › Capability Requests. La guía de Apple indica enviar el mismo pedido para cada extensión de Screen Time:

| Bundle ID | Qué es |
|---|---|
| `com.focustycoon.game` | App |
| `com.focustycoon.game.monitor` | Device Activity Monitor |
| `com.focustycoon.game.shield` | Shield Configuration |
| `com.focustycoon.game.report` | Device Activity Report |

Guía: https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement

**Request text**

> Focus Tycoon is a focus timer game. Users can optionally choose apps, with Apple's FamilyActivityPicker, to be shielded on their own device while a focus session they started is running. We use FamilyControls with individual authorization, ManagedSettings to shield the chosen apps, DeviceActivity to start and end the shield on schedule, and a Device Activity Report to show the user their own usage today. The feature is off by default, the shield is removed during breaks, when paused and when the session ends, and the user can turn it off at any time. App selections and usage data stay on the device: we do not collect or share them, and we do not use them for advertising.
