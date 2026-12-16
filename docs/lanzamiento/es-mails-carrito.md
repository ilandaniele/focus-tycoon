# Mails de carrito en español

Viven en las mismas 5 plantillas de Brevo que los alemanes ([de-mails-upsells.md](de-mails-upsells.md)). Cada texto usa
`{% if contact.CHECKOUT_LANGUAGE == "es" %}…{% else %}…{% endif %}`: español si el comprador está en un país hispanohablante, alemán en el resto.
El servidor guarda `CHECKOUT_LANGUAGE` al recibir `order.abandoned` de Impultienda (`server/src/brevo.ts`).

| # | Cuándo | Asunto | Texto | Botón |
|---|---|---|---|---|
| 1 | 10 min | Tu parque te sigue esperando | Estuviste a un paso de conseguir Focus Tycoon. Tu carrito sigue guardado. 10 % de descuento, se aplica solo en el checkout. | Terminar la compra |
| 2 | 45 min | 20 % para tu parque | Cada sesión de concentración hace crecer tu parque: árboles, animales, siete biomas. Un solo pago, sin suscripción y sin crear una cuenta. | Ir al checkout |
| 3 | Día 1 | Tu tiempo de concentración, a la vista | Ves crecer tu tiempo de estudio o de trabajo. Pomodoro, sonidos de fondo, metas diarias y la guía en PDF (en alemán). | Lo quiero |
| 4 | Día 2 | Sin rachas, sin culpa | Una pausa no te hace perder nada. No se corta ninguna racha, nada se castiga. | Quiero Focus Tycoon |
| 5 | Día 3 | Último recordatorio de nuestra parte | Último mail sobre tu carrito. El 20 % sigue disponible. | Terminar la compra |
