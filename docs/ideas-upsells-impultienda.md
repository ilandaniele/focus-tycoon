# Ideas: funciones bloqueadas, upsells y checkout con Impultienda

> Documento de ideas para decidir. No hay nada implementado todavía.

---

## 1. Reglas del juego (lo que no se negocia)

Estas reglas ya están en el diseño y protegen la marca cozy y de bienestar:

- **Nunca vender avance:** nada de monedas, naturaleza, experiencia, niveles ni saltar sesiones.
- **Nunca mostrar ofertas durante una sesión de foco o de meditación.**
- **Nunca bloquear una función que ya era gratis** ni castigar a quien no compra.
- **Como máximo una oferta por día,** con un botón claro para cerrarla. Sin cuentas regresivas falsas ni "última oportunidad".
- **Sin claims médicos** en los contenidos de meditación que se vendan.

Todo lo que se vende es **cosmético, de comodidad o de contenido extra**.

---

## 2. Qué bloquear dentro de la app (catálogo de productos)

### 2.1 Producto base: Premium (pago único)

Ya existe en el código (`premium`). Hoy desbloquea sonidos extra, estadísticas ampliadas y decoraciones exclusivas. Propuesta para que valga más:

| Incluye | Detalle |
|---|---|
| **Estadísticas Pro** | Historial completo, calendario anual tipo mapa de calor, exportar a CSV, metas semanales propias. |
| **Sonidos extra** | Fogata, mar, lluvia sobre techo, tren nocturno, ruido blanco y rosa. |
| **Decoraciones exclusivas** | Farol premium (ya existe) y 10 decoraciones más. |
| **Temas del temporizador** | Colores y estilos para la pantalla de foco. |
| **Fotos del parque** | Guardar una postal del parque en alta resolución, sin interfaz, para compartir o usar de fondo de pantalla. |
| **Nombrar animales** | Ponerle nombre a cada animal y verlo en su ficha. |

Precio de referencia: **USD 4,99**, con precio regional más bajo en Latinoamérica.

### 2.2 Productos adicionales (los upsells)

| # | Producto | Qué es | Precio ref. | Por qué funciona |
|---|---|---|---|---|
| 1 | **Packs de bioma temático** | Set de decoración y plantas con una estética: Jardín japonés, Otoño, Tropical, Invierno mágico, Granja. | USD 1,99 c/u | Es lo que más mira el público cozy: decorar. |
| 2 | **Variantes de animales** | Colores alternativos (albino, nocturno) y accesorios (bufanda, gorrito, moño) para las 75 especies. | USD 0,99 por bioma | Coleccionismo, sin afectar la economía. |
| 3 | **Edificios de lujo** | Cafetería, mirador, invernadero o tren del parque, con visitantes que los usan. | USD 1,99 | Hace al parque más "tycoon" y vivo. |
| 4 | **Clima y horario del parque** | Noche con faroles, lluvia, nieve o atardecer. | USD 1,99 | Cambia toda la vista. Gran impacto visual y poco trabajo de arte. |
| 5 | **Packs de sonidos** | Sonidos ambientales temáticos (ciudad, biblioteca antigua, cabaña). | USD 0,99 | Mejora el foco, que es el uso diario. |
| 6 | **Meditaciones extra** | Más ejercicios guiados por texto, por ejemplo para antes de dormir o para pausas en el trabajo. Sin claims médicos. | USD 1,99 | Alimenta el lado de bienestar. |
| 7 | **Bundle "Todo incluido"** | Premium y todos los packs con descuento. Si ya compraste algo, pagás la diferencia. | USD 9,99 | Sube el ticket promedio. |
| 8 | **Regalar Premium** | Código para regalarle a un amigo o compañero de estudio. | Igual a Premium | Crecimiento boca a boca. Encaja perfecto con códigos vendidos en Impultienda. |
| 9 | **Propina al desarrollador** | "Invitame un café": USD 1, 3 o 5, a cambio de un cartel de agradecimiento en el parque. | Libre | Funciona con públicos que aprecian un juego sin publicidad. |
| 10 | **Licencias para grupos** | Paquete de códigos Premium para escuelas, academias o equipos de trabajo. | Por volumen | Venta B2B, ideal para vender por Impultienda. |
| 11 | **Merchandising físico** | Peluches, stickers, agendas de estudio o pósters del parque. | Variable | Los bienes físicos **no** pasan por las reglas de las tiendas de apps: se pueden vender por Impultienda sin restricción. |

---

## 3. Upsells post-compra: cuándo ofrecer qué

Un upsell post-compra se muestra **justo después de que el usuario compra algo**, cuando su confianza y su interés están más altos. Momentos propuestos:

| Momento | Oferta | Ejemplo de mensaje |
|---|---|---|
| **Justo después de comprar Premium** (pantalla de agradecimiento) | Bundle "Todo incluido" pagando solo la diferencia. | "¡Gracias por tu apoyo! Completá tu parque con todos los packs por USD 5 más." |
| **Después de comprar un pack de bioma** | Variantes de animales de ese mismo bioma. | "Tus pingüinos quedarían geniales con bufanda." |
| **Después de comprar un pack de sonidos** | Otro pack de sonidos o Premium (si no lo tiene). | "Probá también la cabaña con fogata." |
| **Después de cualquier compra** | Regalar Premium a un amigo. | "¿Estudiás con alguien? Regalale Premium." |

### Momentos de venta fuera de la compra (con suavidad)

| Momento | Oferta | Por qué |
|---|---|---|
| Al tocar algo bloqueado (sonido, estadística, decoración con candado) | Vista previa y botón de compra. | La oferta responde a un interés real. |
| Al completar todas las especies de un bioma | Variantes de ese bioma. | Logro y orgullo: el mejor momento para coleccionar más. |
| Al subir de nivel 5, 10 y 15 | Pack temático con una vista previa del parque decorado. | Celebración, no presión. |
| En Progreso, después de 7 días con sesiones | Estadísticas Pro con una muestra borrosa del mapa de calor. | El usuario ya valora sus datos. |
| Fin de una sesión larga (más de 50 min) | **Nunca.** Solo el resumen y la recompensa. | Proteger el momento de logro y la confianza. |

---

## 4. Checkout con Impultienda: cómo se conectaría

### 4.1 Lo más importante: las reglas de Google Play y Apple

> **Atención:** dentro de las apps instaladas desde Google Play o la App Store, vender **funciones digitales** con un pago externo (Impultienda) está **prohibido en la mayoría de los países**. Hay que usar el sistema de pago de cada tienda. Si se incumple, la app puede ser rechazada o retirada.

Excepciones conocidas, que cambian seguido y hay que verificar antes de lanzar:

- **Estados Unidos:** después de los fallos contra Apple y Google (2025), se permiten enlaces a pagos externos en la tienda de EE. UU., con condiciones.
- **Unión Europea (DMA), Corea del Sur, Japón e India:** hay programas de pago alternativo, pero con comisión reducida y trámites propios.
- **Latinoamérica:** en general, **no hay excepción**. Las compras dentro de la app tienen que pasar por Google Play Billing o Apple.

**Dónde Impultienda sí se puede usar sin problemas:**

| Canal | ¿Impultienda permitido? |
|---|---|
| **Versión web** (la que ya está publicada) | **Sí.** No hay tienda de apps de por medio. |
| **APK descargado directo** (fuera de Google Play) | **Sí.** |
| **Productos físicos** (merch) | **Sí,** en cualquier canal. |
| **Venta de códigos en la web de Impultienda**, canjeables en la app | **Depende:** Google lo permite en más casos y Apple lo restringe mucho. Hay que revisarlo con las políticas vigentes. |
| **Botón de compra dentro de la app de Google Play o App Store** que abre Impultienda | **No,** salvo en los países con excepción. |

### 4.2 Propuesta: checkout híbrido

Un mismo catálogo de productos y **tres formas de pagar** según dónde corre la app:

| Dónde corre la app | Cómo paga el usuario |
|---|---|
| App de Google Play | Google Play Billing (ya implementado). |
| App de la App Store | Compras de Apple (falta implementar). |
| Web y APK directo | **Checkout de Impultienda.** |

**Flujo en la web y el APK directo con Impultienda:**

```mermaid
sequenceDiagram
  participant U as Usuario
  participant A as App (web/APK)
  participant S as Servidor (Cloudflare Worker)
  participant I as Impultienda
  U->>A: Toca "Obtener Premium"
  A->>S: Pide un enlace de compra (token de un solo uso)
  S-->>A: Enlace al checkout de Impultienda
  A->>I: Abre el checkout
  U->>I: Paga
  I->>S: Aviso de pago aprobado (webhook firmado)
  S->>S: Registra la compra para ese jugador
  A->>S: Consulta compras al volver
  S-->>A: Premium activo
  A-->>U: Pantalla de agradecimiento y upsell
```

**Opción alternativa más simple: códigos de canje.**

1. El usuario compra en Impultienda.
2. Recibe un código por email.
3. Lo canjea en **Perfil › Canjear código**.

Ventajas:

- Sirve para **regalar**, para **licencias de grupos** y para vender en ferias o por redes sociales.
- No requiere que la app sepa nada de Impultienda.

### 4.3 Qué hay que confirmar de Impultienda

No encontré documentación pública de Impultienda. Para diseñar la integración necesito saber:

1. ¿Tiene **webhooks** que avisen cuando un pago se aprueba? ¿Vienen firmados?
2. ¿Permite **productos digitales** sin envío y con entrega por email (por ejemplo, un código)?
3. ¿Se pueden pasar **datos propios en el enlace del checkout** (un token de compra) y recibirlos de vuelta en el webhook?
4. ¿Qué **medios de pago** acepta (tarjeta, Mercado Pago, transferencia) y en qué **países**?
5. ¿Qué **comisión** cobra?

### 4.4 Qué habría que construir

| Pieza | Dónde | Esfuerzo |
|---|---|---|
| Pantalla de tienda con vista previa de cada pack y candados | App | Medio |
| Pantalla de agradecimiento con upsell post-compra | App | Bajo |
| `ImpultiendaStore` (tercera implementación de la interfaz de tienda, junto a la de Google Play y la de prueba) | App | Bajo |
| Pantalla "Canjear código" | App | Bajo |
| Endpoint del webhook de Impultienda, tabla de compras y de códigos | Servidor (Worker + D1) | Medio |
| Contenido nuevo: packs, variantes de animales, sonidos | Arte y datos | Alto, es lo que más tiempo lleva |
| Compras de Apple (para iOS) | App | Medio, necesita cuenta de Apple |

---

## 5. Recomendación

1. **Primero, códigos de canje + Impultienda para la web, el APK directo y las licencias de grupos.** Es lo más simple, no choca con las tiendas en esos canales y sirve para regalos y B2B.
2. **Después, la pantalla de agradecimiento con upsell** y el **bundle "Todo incluido"**, que suben el ticket promedio con poco trabajo.
3. **Contenido:** empezar con **2 packs de bioma** y **clima del parque**, que dan el mayor impacto visual por esfuerzo.
4. **En Google Play y la App Store,** vender los mismos productos con el pago de cada tienda.
