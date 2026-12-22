# Declaraciones del bloqueo de apps

Textos listos para pegar en Play Console y en el pedido a Apple. Están en inglés porque los leen los revisores.

## Google Play: servicio en primer plano `specialUse`

Dónde: Play Console › Supervisar y mejorar › Contenido de la app › Servicios en primer plano. Aparece después de subir un AAB que use el servicio.

Video: `docs/store/app-blocker-demo.mp4` (1 min 38 s, grabado en el emulador con la app en inglés). Play pide un enlace, así que hay que subirlo a un lugar donde el revisor lo pueda abrir sin pedir acceso (por ejemplo, YouTube como "No listado").

**Description of the functionality**

> Focus Tycoon is a focus timer. The user can optionally choose apps that distract them and have those apps blocked while a focus session is running. The feature is off by default. The foreground service starts only when the user starts a focus session with the feature on, permissions granted and at least one app chosen. While the session runs, the service checks which app is in the foreground and, if it is one of the chosen apps, shows a full-screen notice with the time left and a button to return to the game. A visible notification, "Blocking the apps you chose", stays on while the service runs. The service stops when the session is paused, ends or is cancelled by the user. No app usage data leaves the device.

**Why no other foreground service type fits**

> The service does not play media, track location, sync data, or use the camera, microphone or a connected device. It must run for the whole focus session, which can last longer than the limit of a short service.

**User impact if the task is deferred**

> The user starts a session and expects the chosen apps to be blocked at that moment. If the start is deferred, those apps open normally and the feature fails at the time the user asked for it.

**User impact if the task is interrupted**

> If the service is paused or restarted, the chosen apps are unblocked in the middle of the session the user started. The focus timer itself keeps working and no data is lost.

**What the video shows**

> 1. Profile › Settings: the user turns on "Block during focus" and reads the in-app disclosure.
> 2. The user grants Usage access and Display over other apps.
> 3. The user chooses Chrome as the app to block.
> 4. The user starts a focus session and the service notification appears.
> 5. Opening Chrome shows the blocking notice; "Back to my park" returns to the game.
> 6. The user ends the session and Chrome opens normally.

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
