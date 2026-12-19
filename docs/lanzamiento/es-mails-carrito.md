# Mails de carrito en español

Viven en las mismas 5 plantillas de Brevo que los alemanes ([de-mails-upsells.md](de-mails-upsells.md)). El asunto usa
`{% if contact.CHECKOUT_LANGUAGE == "es" %}…{% elif contact.CHECKOUT_LANGUAGE == "en" %}…{% else %}…{% endif %}`; el cuerpo, la misma
condición anidada (`{% else %}{% if … == "en" %}…{% else %}…{% endif %}{% endif %}`). El servidor guarda `CHECKOUT_LANGUAGE`
al recibir `order.abandoned` de Impultienda (`server/src/brevo.ts`): "es" para español, "de" para alemán, "en" para cualquier otro
idioma del navegador. Sin dato de idioma, alemán.

| # | Cuándo | Asunto | Texto | Botón |
|---|---|---|---|---|
| 1 | 10 min | Tu parque te sigue esperando | Estuviste a un paso de conseguir Focus Tycoon. Tu carrito sigue guardado. 10 % de descuento, se aplica solo en el checkout. | Terminar la compra |
| 2 | 45 min | 20 % para tu parque | Cada sesión de concentración hace crecer tu parque: árboles, animales, siete biomas. Un solo pago, sin suscripción y sin crear una cuenta. | Ir al checkout |
| 3 | Día 1 | Tu tiempo de concentración, a la vista | Ves crecer tu tiempo de estudio o de trabajo. Pomodoro, sonidos de fondo, metas diarias y la guía en PDF (en español, inglés y alemán). | Lo quiero |
| 4 | Día 2 | Sin rachas, sin culpa | Una pausa no te hace perder nada. No se corta ninguna racha, nada se castiga. | Quiero Focus Tycoon |
| 5 | Día 3 | Último recordatorio de nuestra parte | Último mail sobre tu carrito. El 20 % sigue disponible. | Terminar la compra |

## Inglés

| # | Asunto | Texto | Botón |
|---|---|---|---|
| 1 | Your park is still waiting for you | You were one step away from getting Focus Tycoon. Your cart is still saved. 10% off, applied automatically at checkout. | Complete purchase |
| 2 | 20% off your focus park | Every focus session grows your park: trees, animals, seven biomes. One payment, no subscription, no account needed. | Go to checkout |
| 3 | Focus time you can see | Your study or work time becomes visible. Pomodoro, background sounds, daily goals, plus the focus guide as a PDF (in English, Spanish and German). | Get it now |
| 4 | No streaks, no guilt | Taking a break costs you nothing here. No streak breaks, nothing gets punished. | Get Focus Tycoon |
| 5 | A last reminder from us | Our last email about your cart. Your 20% discount is still waiting. | Complete purchase |
