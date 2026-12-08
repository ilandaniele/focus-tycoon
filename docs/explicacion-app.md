# Focus Tycoon: qué es, cómo funciona y dónde venderla

> Documento de presentación de punta a punta. Estado a diciembre de 2026, versión 0.2.1.

---

## 1. Qué es, en una frase

**Focus Tycoon** es un juego para el celular (Android e iOS, y también navegador) que convierte tu tiempo real de estudio, trabajo, lectura o meditación en recursos para construir un **zoológico isométrico "cozy"**: un parque tranquilo, lindo y relajado, sin presión ni castigos.

Mezcla dos categorías de apps:

- **Productividad:** un temporizador de foco tipo Pomodoro.
- **Juegos de gestión y construcción** ("tycoon"): diseñás y hacés crecer tu propio parque de animales.

La idea central: **no se avanza jugando, se avanza concentrándose**. El parque es la recompensa visible del hábito.

---

## 2. Qué problema resuelve

| Problema | Cómo lo encara Focus Tycoon |
|---|---|
| Las apps Pomodoro se abandonan cuando baja la motivación inicial. | El progreso es visible: cada sesión se transforma en árboles, caminos, recintos y animales nuevos. |
| Los juegos de gestión suelen enganchar de forma compulsiva (energía, esperas, rachas que se pierden). | No hay energía ni esperas. Si un día no jugás, no perdés nada. Hay un **tope diario** que desalienta el exceso. |
| Las apps de meditación suelen ser serias o caras. | Incluye ejercicios breves de respiración (1–10 min) que también dan recompensas, sin suscripción. |

---

## 3. A quién está dirigida

### Perfiles principales

| Perfil | Edad | Qué busca | Cómo usa la app |
|---|---|---|---|
| **Estudiante** | 16–25 | Sostener bloques de estudio y ver que avanza. | Sesiones de 25–50 min en modo "estudio". |
| **Profesional remoto / freelancer** | 25–45 | Trabajo profundo sin distracciones; métricas de su semana. | Bloques de 45–90 min, mira estadísticas por modo. |
| **Buscador de bienestar** | Todas | Pausas conscientes durante el día. | Respiraciones guiadas de 1–5 min. |

### Perfil psicográfico (quién se engancha)

- Le gustan los juegos **cozy** (de los que relajan, no de los que estresan): granjas, jardines, decoración, coleccionar animalitos.
- Usa o usó apps de productividad gamificada (temporizadores con plantas, mascotas o ciudades), o apps de hábitos.
- Prefiere **pagar una vez** antes que una suscripción, y valora que no haya publicidad ni rastreo.
- Público mayormente joven-adulto, con fuerte presencia femenina en el segmento cozy, aunque el juego no está pensado para un género en particular.

### Para quién **no** está pensada

- **Niños menores de 13 años:** no es un producto infantil (la ficha de tienda apunta a público general/adolescente-adulto).
- Quien busca un juego de gestión competitivo o con economía compleja.
- Quien necesita una herramienta clínica: la meditación es **bienestar general**, no tratamiento, y la app **no mide ni verifica la concentración real**, solo cuenta tiempo.

---

## 4. Cómo funciona: el ciclo principal

```mermaid
flowchart LR
  A[Parque] -->|Foco| B[Elegir duración y modo]
  B --> C[Sesión de foco]
  A -->|Meditar| M[Respiración guiada]
  C --> D[Resumen y recompensa]
  M --> D
  D --> E[Monedas · Naturaleza · Experiencia]
  E --> F[Construir: caminos, plantas, recintos]
  F --> G[Adoptar animales]
  G --> A
  E --> L[Subir de nivel y desbloquear]
  L --> F
```

Hay tres ritmos de juego:

- **Corto (una sesión):** 15 a 90 minutos de foco o 1 a 10 de respiración.
- **Medio (un día):** 3 objetivos diarios y 1 a 3 compras en el catálogo.
- **Largo (semanas):** 15 niveles, ampliaciones del parque y colección de especies.

---

## 5. Cómo funciona en detalle

### 5.1 Primer uso: tutorial

La primera vez, una guía de 6 pasos (se puede saltar):

1. Bienvenida.
2. Primera sesión de foco, o aceptar un **regalo inicial** (300 monedas + 10 de naturaleza).
3. Abrir el catálogo.
4. Plantar un árbol.
5. Construir un recinto de pradera.
6. Adoptar el primer conejo.

En 2–3 minutos el jugador ya tiene un parque con vida.

### 5.2 Sesiones de foco (productividad)

- **Llegar es rápido:** desde el parque, tocás `Foco`, elegís una duración y arranca. Dos toques.
- **Duraciones:** atajos de 15, 25, 45, 50 o 90 minutos, o cualquier valor entre 5 y 180.
- **Modos:** estudio, trabajo, lectura y proyecto. Cada sesión guarda su modo para las estadísticas.
- **Ciclos con descanso:** podés programar N ciclos con descansos de X minutos; la app pasa de foco a descanso sola.
- **Pausa manual:** congela el reloj; ese tiempo no cuenta como foco.
- **Sonidos de fondo opcionales:** lluvia, bosque, ruido marrón o silencio, con volumen propio.
- **Funciona aunque cierres la app:** el tiempo se calcula con marcas de hora guardadas, no con un contador en vivo. Si el sistema cierra la app y volvés después del final, la sesión figura completa y la recompensa se cobra **una sola vez**.
- **Recordatorios (opcionales, apagados por defecto):** aviso al terminar la sesión y un recordatorio diario a la hora que elijas.

**Cómo termina una sesión:**

| Resultado | Qué pasa |
|---|---|
| Completada | Recompensa completa: ~2,4 monedas, 0,1 de naturaleza y 1 de experiencia por minuto. |
| Interrumpida | Se guarda igual. Cobra la mitad por los minutos hechos. Si fueron menos de 5, no cobra, pero **sin ningún mensaje negativo**. |

### 5.3 Meditación y respiración

Ejercicios con un círculo animado que se expande y contrae marcando el ritmo, campana al empezar y terminar, tono suave en cada fase y vibración opcional:

| Ejercicio | Patrón | Duraciones |
|---|---|---|
| Respiración caja | inhala 4 · sostén 4 · exhala 4 · sostén 4 | 1, 2, 5 min |
| Respiración 4-7-8 | inhala 4 · sostén 7 · exhala 8 | 1, 2, 4 min |
| Respiración coherente | inhala 5 · exhala 5 | 2, 5, 10 min |
| Respiración por rondas con retención | 30 respiraciones y retención, con advertencia previa | 3, 6, 9 min |
| Atención plena guiada | textos breves cada 30–60 s | 3, 5, 10 min |
| Pausa consciente | 3 respiraciones y una consigna | 1 min |

La meditación es la fuente principal de **puntos de naturaleza**, necesarios para los animales y los recintos avanzados. Así el juego incentiva combinar foco con pausas.

Aviso visible en pantalla: *"Ejercicios de bienestar general. No sustituyen atención médica ni psicológica."*

### 5.4 Recursos y economía

| Recurso | De dónde sale | Para qué sirve |
|---|---|---|
| **Monedas** | Minutos de foco (principal) | Caminos, plantas, decoración, recintos, ampliaciones |
| **Naturaleza** | Meditación (principal) y algo de foco | Recintos avanzados y animales |
| **Experiencia (XP)** | Todo minuto recompensado | Subir de nivel (no se gasta) |

**Tope diario de bienestar** (clave del diseño anti-compulsivo):

- Hasta 4 h de foco por día: recompensa completa.
- De 4 a 8 h: recompensa a la mitad.
- Más de 8 h: se registra, pero sin recompensa, con un mensaje que sugiere descansar.
- Meditación: hasta 60 min recompensables por día.

**Ingreso de referencia:**

| Perfil | Foco/día | Monedas/día aprox. | Llega a nivel 5 |
|---|---|---|---|
| Ligero | 25 min | ~63 + objetivos | más lento |
| Medio | 2 h | ~293 + objetivos | ~día 6 (nivel 15 ~día 74) |
| Intenso | 8 h | ≤ 874 (tope) | más rápido, con techo |

Todos los números del balance viven en archivos de datos (`data/*.json`), así que se pueden ajustar sin tocar código.

### 5.5 El zoológico

- **Mapa isométrico de 34×34 casillas.** Arrancás con un área de 12×12 y la ampliás 4 veces (16×16 hasta 28×28) a medida que subís de nivel. El resto es zona salvaje, con un camino de entrada para los visitantes.
- **Construcción:** elegís un objeto, aparece un "fantasma" que sigue el dedo, verde si se puede poner y rojo si no, y confirmás con un toque. Mover objetos es gratis y quitar uno devuelve el 50 % de las monedas.
- **Catálogo:** 93 objetos.
  - 3 tipos de camino.
  - 65 plantas y árboles.
  - 13 decoraciones (bancos, faroles, fuente, estanque, estatua, muñeco de nieve…).
  - 7 recintos.
  - 5 edificios cosméticos (carrito de helados, arco de entrada, puesto de comida, baños, tienda de regalos).
- **Recintos de forma libre:** se agranda o achica casilla por casilla, y la capacidad crece con el tamaño.
- **Biomas:** pradera, bosque, nieve, sabana, desierto, acuario e insectario.
- **75 especies:**
  - Pradera: conejo, erizo, oveja, vaca…
  - Bosque: zorro, oso, lobo, panda, gorila…
  - Nieve: pingüino, foca, morsa, leopardo de las nieves…
  - Sabana: elefante, león, jirafa, rinoceronte…
  - Desierto: camello, tortuga, escorpión…
  - Acuario: pez payaso, pulpo, delfín, orca, ballena jorobada…
  - Insectario: mariquita, mariposa, abeja, escarabajo…

  Cada animal necesita un recinto de su bioma con lugar libre. El catálogo de animales se ordena por nivel de desbloqueo.
- **Vida en el parque:** los animales tienen animación en reposo y pasean por su recinto. Los **visitantes** recorren los caminos que trazaste y se detienen a mirar recintos y edificios. Son decorativos: no afectan la economía.
- **Cámara táctil:** arrastrar para moverse y pellizcar para zoom (0,5× a 2×). En computadora, mouse y rueda.

### 5.6 Progresión y metas

- **15 niveles.** Cada uno desbloquea especies, biomas, plantas y ampliaciones, y una tarjeta "Nuevo en el catálogo" muestra qué se sumó.
- **3 objetivos diarios** que cambian cada día. Por ejemplo: completar 1 sesión, 50 min de foco, 3 min de meditación o colocar 3 objetos. Si no se cumplen, simplemente cambian al día siguiente, sin castigo.
- **4 cadenas de misiones:** Cuidador novato, Foco profundo, Mente serena y Coleccionista.
- **Logros únicos:** por ejemplo, primera sesión, 10 horas de foco, todas las especies o meditar 7 días distintos (no hace falta que sean seguidos).
- **Perfil:** nivel, colección de especies, objetos colocados e hitos.

### 5.7 Estadísticas

Minutos de foco por día de los últimos 7 días, total semanal, sesiones completadas e interrumpidas, y desglose por modo. Las estadísticas ampliadas (historial completo y exportar a CSV) son parte de Premium.

### 5.8 Privacidad y datos

- **Sin cuenta, sin email, sin publicidad y sin rastreadores.** Todo se guarda en el dispositivo, con escritura segura: ante un cierre forzado se pierde como mucho la última acción.
- **Respaldo opcional en la nube:** jugador anónimo con un token aleatorio del que el servidor guarda solo una versión cifrada (hash). Se sube el historial de recursos, sin datos personales.
- **Comentarios desde la app:** opción "Enviar comentario" en Ajustes.
- **Políticas de privacidad** publicadas en español e inglés.

### 5.9 Accesibilidad

- Botones de 48 dp como mínimo.
- Textos escalables del 100 al 150 %.
- Contraste AA.
- Indicadores que no dependen solo del color.
- Vibración opcional.
- Modo "reducir movimiento".
- Español e inglés, detectado del sistema y cambiable en Perfil.

### 5.10 Anti-trampa (lo que garantiza y lo que no)

- **Garantiza:**
  - Cada sesión cobra una sola vez.
  - Nunca se cobran más minutos que los planificados.
  - Partir el tiempo en muchas sesiones cortas no rinde más.
  - El tope diario acota el máximo.
- **Detecta:** el reloj del teléfono atrasado a propósito.
- **No garantiza:** que el usuario esté concentrado, ni que no adelante el reloj sin conexión. Por honestidad, la app nunca afirma verificar la concentración real.

---

## 6. Modelo de negocio

| Qué | Detalle |
|---|---|
| **Gratis** | El juego completo: todo el ciclo, todas las especies, todos los biomas y las estadísticas básicas. |
| **Premium (pago único)** | Sonidos extra, estadísticas ampliadas (historial, CSV) y decoraciones exclusivas. |
| **Packs cosméticos** | Decoraciones sin efecto en la economía (primer pack: `cosmetic_pack_garden`). |
| **Prohibido por diseño** | Vender monedas, naturaleza o experiencia; saltar sesiones; anuncios durante el foco. |

Este modelo es **"pagás por lo lindo, nunca por avanzar"**. Encaja con el público cozy y con el posicionamiento de bienestar, y evita la mala fama del *pay-to-win*. La conversión esperada es de 2–4 % de usuarios, como referencia del mercado y no como promesa.

**Precio sugerido (a validar):** Premium entre USD 3,99 y 5,99, y packs entre USD 0,99 y 1,99. Las tiendas permiten fijar precios por país, así que en Latinoamérica conviene bajarlos según el poder adquisitivo.

---

## 7. Tecnología (resumen)

- **Motor:** Godot 4.7 con GDScript tipado. Un solo código para Android, iOS y web.
- **Lógica separada del motor:** la lógica de juego es pura y está cubierta por 269 tests automáticos, incluida una simulación de 30 días de economía.
- **Arte:**
  - Modelos 3D libres de derechos (CC0 / CC-BY) renderizados en isométrico con Blender.
  - El arte se cambia sin tocar la lógica.
- **Servidor:** Cloudflare Workers + D1 para el respaldo opcional y los comentarios. Es plan gratuito y tiene revisión de seguridad hecha.
- **CI:** GitHub Actions corre tests, arranque, servidor y compilación iOS en simulador.

### Estado de cada plataforma

| Plataforma | Estado |
|---|---|
| **Web** | Publicada en https://focus-tycoon.ilandaniele.workers.dev |
| **Android** | AAB firmado y listo. Para publicar falta la cuenta de Google Play (USD 25, pago único). |
| **iOS** | Compila y corre en el simulador vía CI. Para publicar falta la cuenta de Apple Developer (USD 99 por año) y una Mac o CI con firma. |

---

## 8. En qué países se podría vender

### 8.1 Criterios usados

1. **Idioma ya soportado:** hoy español e inglés. Es la ventaja inmediata.
2. **Gasto en apps:** hay países que descargan mucho pero pagan poco, y otros al revés.
3. **Afinidad con la categoría:** productividad gamificada, bienestar y juegos cozy.
4. **Barreras regulatorias** para juegos y apps.

> Nota: lo que sigue es un análisis cualitativo basado en tendencias generales del mercado de apps móviles. Antes de invertir en marketing conviene validar con datos actuales de las tiendas (Google Play Console, App Store Connect, informes tipo Sensor Tower o data.ai).

### 8.2 Prioridad 1: lanzar ya (inglés y español, sin trabajo extra)

| País / región | Por qué |
|---|---|
| **Estados Unidos** | El mercado de apps que más gasta. Fuerte en productividad, bienestar y juegos cozy. Además hay una gran población hispanohablante. iOS domina, así que importa tener la versión de Apple. |
| **Reino Unido, Canadá, Australia, Nueva Zelanda, Irlanda** | Inglés, alto gasto por usuario y cultura de pago único. Buen público de estudiantes universitarios. |
| **España** | Español nativo, gasto medio-alto en Europa y gran comunidad de estudiantes y opositores, que encaja perfecto con las sesiones largas de estudio. |
| **México** | El mercado hispanohablante más grande. Mucha descarga, con Android dominante. |
| **Argentina, Chile, Colombia, Perú, Uruguay** | Español nativo y público universitario grande. Gasto por usuario bajo: conviene precios regionales bajos y apostar al volumen y al boca a boca. |
| **Países nórdicos, Países Bajos, Singapur** | Alto dominio del inglés y alto gasto. Aceptan apps en inglés sin traducir. |

### 8.3 Prioridad 2: con traducción (alto potencial)

| País | Idioma a agregar | Por qué |
|---|---|---|
| **Brasil** | Portugués | Mercado enorme de descargas, gran cultura de estudio para vestibular y concursos, y muy receptivo a juegos cozy. Precio regional bajo. |
| **Alemania, Austria, Suiza** | Alemán | Alto gasto, valoran la privacidad (sin rastreo es un argumento de venta) y prefieren el pago único. |
| **Francia, Bélgica, Canadá francófono** | Francés | Gasto medio-alto. |
| **Japón** | Japonés | Uno de los mercados de juegos móviles que más gasta, con fuerte gusto por lo cozy, lo *kawaii* y los animales. Es exigente con la localización y la calidad visual. |
| **Corea del Sur** | Coreano | Cultura intensa de estudio, gasto alto y popularidad de los temporizadores de estudio. Requiere clasificación de juegos local (GRAC), aunque las tiendas suelen gestionarla. |
| **Taiwán, Hong Kong** | Chino tradicional | Cultura de estudio, alto gasto en iOS y afinidad con las apps de foco gamificadas. |
| **Italia, Polonia, Turquía** | Idioma local | Gasto medio y públicos estudiantiles grandes. |

### 8.4 Prioridad 3 o con cuidado

| País | Comentario |
|---|---|
| **India, Indonesia, Filipinas, Vietnam** | Enorme volumen de descargas, pero muy bajo gasto por usuario. Sirven para crecer en usuarios, no en ingresos. Filipinas e India ya entienden inglés. Vietnam e Indonesia pueden exigir licencias o registros locales para juegos. |
| **China continental** | **No recomendado por ahora.** Un juego necesita una licencia oficial (ISBN), no hay Google Play, y las tiendas Android son de terceros, con requisitos de socio local. |
| **Rusia y países sancionados** | Hay restricciones de pagos y de tiendas. Evitar. |

### 8.5 Requisitos legales a tener en cuenta

- **Unión Europea / Reino Unido (GDPR):** el modelo sin cuenta, sin email y sin rastreo simplifica mucho el cumplimiento. Igual hay que mantener actualizada la política de privacidad y la sección de seguridad de datos de las tiendas.
- **Estados Unidos (COPPA):** no apuntar a menores de 13 años en la ficha ni en la publicidad.
- **Claims de salud:** en ningún país decir que trata la ansiedad, el estrés, el TDAH ni nada médico. La app ya respeta esta regla.
- **Clasificación por edad:** cuestionario IARC en Google Play y en App Store. Las respuestas ya están preparadas en `docs/store/`.

### 8.6 Recomendación de lanzamiento

1. **Fase 1 (sin costo de traducción):** Estados Unidos, Canadá, Reino Unido, Australia, Nueva Zelanda, Irlanda, España, México y el resto de Latinoamérica. Precios regionales en Latinoamérica.
2. **Fase 2:** traducir al **portugués** (Brasil) y al **alemán**, con la mejor relación esfuerzo-retorno.
3. **Fase 3:** **japonés** y **coreano**, que son mercados de alto valor, cuando haya métricas de retención buenas en la fase 1 (objetivo: que el 25 % de los usuarios siga activo al día 7).

---

## 9. Diferenciales frente a la competencia

Existen apps de foco gamificadas, por ejemplo con árboles, mascotas o ciudades. Focus Tycoon se diferencia en estos puntos:

- **Profundidad de juego de gestión real:** mapa grande, recintos de forma libre, 7 biomas, 75 especies y visitantes. No es solo una colección de stickers.
- **Foco y meditación juntos**, cada uno con su recurso. Incentiva pausas sanas, no solo trabajar más.
- **Anti-compulsivo por diseño:** tope diario, sin rachas punitivas y sin castigo por interrumpir.
- **Privacidad total:** sin cuenta, sin publicidad y sin rastreo.
- **Sin suscripción:** pago único y cosméticos.
- **Honestidad:** no promete medir la concentración ni curar nada.

---

## 10. Próximos pasos para salir a la venta

1. Abrir la cuenta de **Google Play** (USD 25), crear los productos `premium` y `cosmetic_pack_garden`, y subir el AAB a una prueba interna.
2. Abrir la cuenta de **Apple Developer** (USD 99 por año), configurar la firma y probar compras en iOS (el plugin de compras de iOS falta).
3. Definir precios por país.
4. Hacer una beta cerrada con estudiantes y medir:
   - retención al día 7;
   - sesiones por semana;
   - porcentaje que inicia su primera sesión el primer día.
5. Lanzamiento de la fase 1 de países.
