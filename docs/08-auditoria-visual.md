# Auditoría visual, zoo y rendimiento (2026-12-26)

Diagnóstico inicial. Prioridad: teléfono.

**Avance (2026-12-26):** hechos los pasos 1 y 2 de la sección 5, más M1 y M2. Resultado con el parque lleno: 328 dibujos (zoom 1), 720 (zoom 0,5) y 166 MB de texturas. Los objetivos eran 500, 700 y 150 MB: los dos últimos quedan apenas arriba. Las plantas acuáticas forman su propio estanque (B7). También están M5 a M9 y M11 (terreno nuevo con un solo shader): 290 dibujos, 615 con zoom 0,5 y 191 MB. Los números de abajo son los de antes.

**Avance (2026-12-27):** hechos M3, M4, M10, M12, M13, B1 y B4. Parque lleno: 321 dibujos, 663 con zoom 0,5 y 203 MB de texturas. Quedan B2, B3, B5 y B6, y bajar texturas a 150 MB.

**Cierre (2026-12-27):** todos los puntos resueltos o decididos.
- B2: música propia en el parque (`tools/audio/park_music.py`), en pausa durante el foco y la meditación.
- B5 y B6: elefante al nivel 10 (950 monedas), buitre al 7, cebra al 8, mapache al 4 y dos animales en el nivel 1. Un test comprueba que cada recinto tenga un animal disponible cuando se desbloquea.
- B3: sin mipmaps. La captura con zoom 0,5 a 1080 px se ve nítida y sumarían un 33 % de memoria. Revisar si en un teléfono real de baja resolución se nota brillo.
- Memoria: el catálogo cargaba cada dibujo completo más una copia. Con miniaturas de 192 px, recorrerlo entero deja 80 MB en vez de 129. Zoo armado: 111 MB, dentro del objetivo de 150. El benchmark con las 75 especies a la vez sigue en 203 MB.
- Benchmark con zoom 0,5 limitado a 60 fps en esta PC: mediana 16,7 ms, máximo 17 ms.

**Cómo se midió.** Godot 4.7.2, build de desarrollo, renderer Compatibility, 1080x2160, RTX 5070 Ti Laptop. Tres parques: vacío, zoo armado a mano (24x24) y benchmark (150 objetos, 75 especies). La GPU de escritorio sirve para comparar entre sí, no para predecir fps en un teléfono. **Sin verificar:** fps, batería y temperatura en un teléfono real.

## 1. Números

| Parque | Dibujos | GPU | CPU de render | Texturas |
|---|---|---|---|---|
| Vacío, zoom 1 | 705 | 0,17 ms | 1,2 ms | 30 MB |
| Zoo armado, zoom 1 | 811 | 0,18 ms | 1,5 ms | 120 MB |
| Benchmark, zoom 1 | 1104 | 0,42 ms | 1,9 ms | 349 MB |
| Benchmark, zoom 0,5 | 1460 | 0,88 ms | 2,6 ms | 349 MB |

- La GPU no es el límite. Los problemas son **memoria de texturas** y **cantidad de dibujos** (CPU).
- El suelo solo cuesta unos 580 de los 705 dibujos del parque vacío: cada casilla usa una textura suelta y corta el agrupado.
- Los 75 animales suman solo unos 57 dibujos: el costo de los animales es memoria.
- Primera carga del parque lleno: 1,7 s bloqueando el hilo principal en esta PC. Con texturas ya cargadas: 12 ms.

## 2. Hallazgos

### Alta

| # | Hallazgo | Evidencia | Arreglo |
|---|---|---|---|
| A1 | Texturas sin comprimir y con mucho vacío | Animales: 179 MB si se cargan todos; solo se usa el 28 % del lienzo. Objetos: 68 MB, 45 % usado | Recortar tiras al contorno común. Estimado: animales de 179 a unos 50 MB sin perder calidad. Después, probar ASTC/ETC2 |
| A2 | Suelo sin atlas | 582 dibujos menos al ocultarlo | Un solo atlas de suelo y caminos. Estimado: de 700 a menos de 200 dibujos |
| A3 | Sin límite de fps en el parque | `main.gd` limita fps solo con pantallas abiertas | Límite de 60, y opción de 30 para ahorrar batería |
| A4 | No existe el jardín | 65 plantas sueltas, una por casilla, separadas entre sí. No hay canteros, macetas largas, cercos ni setos que se unan | Sistema de jardines (sección 3) |
| A5 | Plantar en serie es lento | Después de cada compra se cierra la colocación | Modo pincel: seguir colocando hasta tocar Listo |
| A6 | Nada nuevo de plantas desde el nivel 7 | Niveles 1 a 6: 65 plantas. Niveles 7 a 15: 0 | Repartir las actuales y sumar nuevas hasta el 15 |

### Media

| # | Hallazgo | Evidencia | Arreglo |
|---|---|---|---|
| M1 | Plantas con arte roto | Cortadas por el borde: `tree_pine_tall`, `dead_tree`, `tree_poplar`, `mushroom_giant`, `water_reeds`. Caras negras: `plant_giant_leaf` (26 %), `flowers_yellow` (2,5 %) | Re-renderizar |
| M2 | Plantas repetidas o mal nombradas | `lavender` es `flower_tulips` en violeta; `sunflower` no es un girasol; `tree_birch` tiene tronco marrón | Modelos propios |
| M3 | Árboles "gigantes" que no lo son | `cactus_giant`, `tree_baobab_giant` y `jungle_giant` se leen iguales o más chicos que el normal | Subir escala y dar silueta propia |
| M4 | Dos estilos mezclados | Copas poliédricas lisas junto a árboles con hojas detalladas | Elegir uno (recomendado: hojas detalladas) |
| M5 | Búho nival es el búho común | Misma silueta y mismo color, 400 monedas | Teñir de blanco con motas |
| M6 | Insectos casi invisibles | Ocupan 0,3 a 0,8 % del cuadro del animal; a zoom normal son puntos | Escala x2 a x2,5 y suelo del insectario más claro |
| M7 | Acuáticos parados sobre el agua | Pez, delfín y orca muestran sombra de suelo, sin ondas ni agua que los tape | Onda en la base, tinte sumergido, sin sombra |
| M8 | Animales quietos sin vida | 57 de 75 no tienen esqueleto: respiran y se balancean. Muchos casi no se mueven en reposo | Gestos baratos por código: saltito, mirar, dormir, comer |
| M9 | Tocar un animal no hace nada | `_tap_object` solo revisa objetos | Saltito, corazón, nombre y etapa |
| M10 | Recintos vacíos | Piso liso y dos adornos por recinto | 4 a 6 detalles por bioma: charco, roca, comedero, cueva |
| M11 | Pasto plano | Gran rombo verde uniforme | Variación suave de color, flores al borde de los caminos |
| M12 | Visitantes oscuros e iguales | 3 modelos con ropa gris | Aclarar y teñir ropa: más variedad sin más texturas |
| M13 | HUD tapa el 22 % superior | Recursos, objetivos y Premios/Tienda en tres filas | Objetivos, Premios y Tienda como íconos en una fila |
| M14 | Animales recortados al animarse | Tocan el borde: jirafa, mantarraya y rana | Se arregla junto con A1 |

### Baja

- B1. No se puede girar ni espejar objetos. Espejar no cuesta memoria.
- B2. Hay control de volumen de música, pero ningún código reproduce música.
- B3. Sin mipmaps: puede haber brillo en los bordes con zoom lejano. Suben la memoria un 33 %: hacerlo después de A1.
- B4. Puestos de comida y regalos muy oscuros; el de regalos parece una feria de verduras.
- B5. Elefante: nivel 7 y 600 monedas, antes y más barato que buitre y cebra (nivel 9).
- B6. Solo 1 animal en el nivel 1 y 2 en el nivel 2, contra 11 en el nivel 6.
- B7. Alga y junco de agua se plantan en pasto común.

## 3. Jardines: propuesta

1. **Canteros que se unen.** Tierra con borde; las casillas vecinas forman un solo cantero, igual que los recintos.
2. **Flores densas.** 4 a 6 matas por casilla, en grupos de un color. Una textura por casilla: el mismo costo que hoy.
3. **Setos y cercos bajos** que se conectan en línea y esquina.
4. **Piezas de jardín:** pérgola, maceta larga, arco de flores, camino de lajas con pasto, farol bajo, estanque con borde de plantas.
5. **Plantas nuevas (unas 20), niveles 7 a 15:** rosal, hortensia, girasol real, lavanda real, margaritas, glicina, bonsái, arce japonés, sauce, magnolia, jacarandá, helecho arborescente, nenúfar gigante, orquídea, suculentas, hiedra, limonero, topiario animal, bambú dorado, árbol de cerezo gigante.
6. **Jardines temáticos:** japonés, desierto, tropical, rosedal. Completar uno da puntos. Nunca se pierde nada por no hacerlo.

## 4. Presupuesto propuesto para móvil

| Medida | Hoy (lleno) | Objetivo |
|---|---|---|
| Texturas | 349 MB | menos de 150 MB |
| Dibujos, zoom 1 | 1104 | menos de 500 |
| Dibujos, zoom 0,5 | 1460 | menos de 700 |
| Fps en parque | sin límite | 60, con opción 30 |

Lo nuevo entra solo si el benchmark sigue dentro del objetivo.

## 5. Orden recomendado

1. **Liberar presupuesto:** A1, A2, A3, M14.
2. **Jardines:** A4, A5, A6, B7.
3. **Arreglar plantas:** M1 a M4.
4. **Animales:** M5 a M9.
5. **Ambiente:** M10 a M13, B1, B4.
6. **Progresión y sonido:** B2, B5, B6.
