# Dirección de arte — Fase 6: Nivel 5, La Ciudadela del Eclipse

Fecha: 2026-12-06
Estado: construido y verificado.
Fase anterior: [fase_5_nivel_4.md](fase_5_nivel_4.md).

![Nivel 5 decorado](img/fase_6_nivel_5.png)

Arriba: mural de la palanca junto al inicio, estandarte en un pasillo y Las
Murallas. Abajo: La Escalera del Eclipse, el eclipse completo sobre la torre
del homenaje al tocar la meta, y Las Murallas en escala de grises.

## 1. Decisión de partida

El documento describe «El Santuario del Eclipse (amanecer)», un templo de
mármol claro. El nivel construido es **«La Ciudadela del Eclipse»**:
obsidiana con remates dorados bajo un cielo violeta, con péndulos, barredoras
y pinchos. Por decisión del usuario, **la decoración se adapta al nivel
actual**.

## 2. Idea

Una ciudadela que sale de la bruma bajo un eclipse que avanza. El sol y la
luna están en el cielo desde el primer paso; la luna se acerca con cada
checkpoint y lo tapa del todo al tocar la meta.

## 3. Archivos

### Nuevos

| Archivo | Contenido |
|---|---|
| `scenes/decor/decor_level_5.tscn` | Decoración del nivel (se instancia en `level_5.tscn`) |
| `scripts/decor/decor_level_5.gd` | Coloca la decoración y mueve el eclipse |
| `scripts/decor/props/decor_eclipse.gd` + `eclipse.tscn` | Sol, luna y anillo final |
| `scripts/decor/props/decor_obelisk.gd` + `obelisk.tscn` | Obelisco de obsidiana |
| `scripts/tests/verify_decor_phase_6_level_5.gd` + `levels/_verify_decor_phase_6.tscn` | Verificación |

### Modificados

| Archivo | Cambio |
|---|---|
| `levels/level_5.tscn` | Un nodo nuevo, `Decor`. Nada más |
| `themes/theme_level_5.tres` | Reescrito: «La Ciudadela del Eclipse», con la luz que el nivel ya tenía |
| `scripts/decor/props/decor_mural.gd` | Tres pictogramas nuevos: barredora, péndulo y pinchos |
| `scripts/decor/props/decor_citadel.gd` | Opciones `eclipse` (quitarlo) y `windows`. La ciudadela del Nivel 4 no cambia |
| `scripts/tests/level_shot.gd` | La cámara de capturas ve hasta 4 000 m (antes 600), el valor por defecto de Godot |
| `docs/arte/audio_list.md` | Sonidos del Nivel 5 |

`level_5.gd`, las secciones, sus datos, los prefabs y los materiales no cambian.

## 4. Qué cambia en el aspecto del nivel

Una sola cosa: **el cielo se ve más oscuro hacia arriba**. Antes la niebla lo
tapaba entero y quedaba de un violeta liso; ahora lo tapa a medias
(`fog_sky_affect = 0,5`) y aparece el «cielo violeta muy oscuro» que pedía el
diseño del nivel. Hace falta para que el eclipse y las estrellas destaquen.
A la altura del horizonte el color es el mismo de antes.

Todo lo demás es idéntico y la prueba lo compara con el nivel sin decorar:
colores del cielo, luz ambiental violeta, niebla, sol, exposición. Los muros
conservan `mat_obsidian` y sus remates dorados.

## 5. El eclipse

- Un disco solar crema y un disco lunar oscuro, a 260 m tras la meta y 115 m
  por encima. Sus materiales ignoran la niebla: se ven desde todo el nivel.
- **7 pasos**: uno por cada checkpoint (CP1–CP6) y el último al tocar la meta.
  Se conecta a `GameManager.checkpoint_activated` y a la señal `completed` de
  la meta final.
- Cada checkpoint cuenta una vez. Repetirlo o volver a uno anterior no mueve
  la luna. Saltarse uno tampoco rompe nada: cuenta el más avanzado.
- Al tocar la meta la luna tapa el sol, aparece un **anillo dorado** y cae una
  lluvia de chispas claras sobre la cumbre.
- No es una luz: no cambia la iluminación del nivel.

Para verlo en el editor sin jugar: en `decor_level_5.tscn`, propiedad
**Eclipse Preview** (0 a 7). Debe quedar en −1; la prueba lo comprueba.

## 6. Qué se ha colocado

| Zona | Decoración |
|---|---|
| Laberintos 1 y 2 | Hilada algo más clara en la base de los muros. **Estandartes** planos con el emblema del eclipse en muros del camino hacia la salida |
| Alrededor | 11 islotes con obeliscos (enteros y partidos), columnas rotas, un arco y cuarzo |
| Parkour A | Dos lienzos de **muralla** con arcos y una torre con ventanas a cada lado, saliendo de la bruma |
| Parkour B | **Avenida de 12 obeliscos** que salen de la bruma y crecen con la escalera, a 15 m o más |
| Cumbre | Dos obeliscos de 24 m enmarcan la meta. Detrás, la **torre del homenaje** (landmark) con el eclipse encima |
| Vacío | Bruma violeta oscura bajo los dos tramos de parkour, con un fondo liso que tapa las zonas de caída (antes se veían en rosa) |
| Cielo | 180 estrellas en una sola malla |
| Partículas | Polvo en los laberintos, ceniza clara que sube junto a los dos parkour, polvo al deshacerse una plataforma frágil y las chispas del final |

### Recuerdos de los niveles anteriores

El documento pedía que cada tramo evocara un nivel previo. Se ha hecho con una
pieza por tramo, con la piedra oscura de este nivel para no mezclar estilos:
un arco roto (Nivel 1) junto al Laberinto 1, un engranaje que gira (Nivel 2)
junto al Parkour A, cuarzo (Nivel 3) junto al Laberinto 2 y un árbol en flor
(Nivel 4) junto al Parkour B.

### Murales

| Mural | Pictograma | Dónde |
|---|---|---|
| 1 | Palanca que abre el rastrillo | A la vista desde el inicio, a la derecha de la primera guía |
| 2 | Figura que salta un brazo que gira | Muro de frente al bajar el último pasillo del Laberinto 1 |
| 3 | Figura que espera ante unos pinchos que suben y bajan | De frente al entrar en el Laberinto 2 |
| 4 | Figura que espera a que pase un peso que oscila | Muro de frente al bajar el último pasillo del Laberinto 2 |

## 7. Reglas de legibilidad

- **Pasillos:** nada en el suelo. Estandartes y murales entre 1,6 y 2,3 m, con
  6 cm de relieve como mucho.
- **Estandartes:** solo en casillas libres del camino. Nunca en una casilla
  con guía, palanca, rastrillo, muro bajo o pinchos, ni junto a la entrada o
  la salida.
- **Parkour:** no hay nada entre plataformas. Toda la decoración con volumen
  está a 6 m o más del recorrido.
- **Colores:** violetas y grises oscuros; emblemas, ranuras y ventanas en
  crema o lila pálido. El **dorado** solo aparece en el anillo final.
- **Rojo de peligro:** nada en la decoración se le parece.
- **Sin colisión** y **sin luces añadidas**.

### Prueba de los tres filtros

| Filtro | Resultado |
|---|---|
| Escala de grises | Las plataformas (borde claro) se separan de la bruma y de las murallas, que quedan casi negras |
| Distancia | El peso rojo de los péndulos y el borde de las plataformas se leen desde la plataforma anterior |
| Personaje | No comprobado con capturas del explorador |

Comprobado sobre capturas, no jugando el nivel entero.

## 8. Presupuesto

| Concepto | Usado | Máximo |
|---|---:|---:|
| Triángulos de decoración | 19 350 | 60 000 |
| Luces omni de decoración | 0 | 12 |
| Emisores de partículas | 6 | 8 |
| Mallas | 63 | — |

Dos de los seis emisores están apagados casi siempre (polvo de las frágiles
y chispas del final). El eclipse son 4 mallas y unos 1 000 triángulos; se mueve
con un `Tween` solo cuando avanza, no gasta nada el resto del tiempo.

El nivel tiene 23 luces omni suyas; no se han tocado. No se ha medido el rendimiento en un portátil sin GPU dedicada.

## 9. Diferencias con el documento

| Documento | Aplicado | Motivo |
|---|---|---|
| Santuario de mármol al amanecer | Ciudadela de obsidiana bajo el eclipse | Decisión del usuario |
| Altar dorado con reliquia | La meta dorada que ya existe, enmarcada por obeliscos y la torre | La cumbre ya es dorada y lleva su columna de luz |
| Sol a (−12, 90, 0), luz cálida | Sol y luz del nivel, sin tocar | Decisión del usuario |
| Rayos de luz en conos translúcidos | No se han hecho | Transparencias grandes cuestan rendimiento y el sol del nivel no está alineado con el eclipse |
| Interpolar el tema entre tramos | No se ha hecho | El nivel tiene un solo ambiente |
| Cada tramo con los materiales de un nivel previo | Un recuerdo por tramo con la piedra de este nivel | El propio documento avisa del riesgo de mezclar estilos |
| Suelo de camino y callejón | No se pinta | El nivel ya trae sus guías |

El eclipse no coincide con la dirección de la luz: el sol del nivel alumbra
desde atrás y arriba, y el eclipse está delante, sobre la meta, para que se
vea al avanzar.

## 10. Pruebas

`levels/_verify_decor_phase_6.tscn`: **224 comprobaciones, 0 fallos**, igual
con `--fixed-fps 60` que a velocidad real.

- Presupuestos, ausencia de colisión y ninguna luz añadida.
- Luz idéntica a la del nivel sin decorar, salvo el cielo visible; obsidiana intacta.
- Secciones y marcadores en el mismo sitio que sin decoración; mismos
  checkpoints, péndulos, barredoras, pinchos, plataformas y colisiones.
- Pasillos: relieve y altura de estandartes; ninguno en casillas con guía o mecánica.
- Murales: pictograma, sitio, orientación, altura, relieve y emisión.
- Decoración con volumen a 6 m o más; torre, bruma (tapa las zonas de caída) y estrellas.
- Eclipse: 7 pasos; avanza con cada checkpoint, no cuenta dos veces ni
  retrocede; con CP6 aún no hay anillo; la meta lo completa, muestra el anillo
  y lanza las chispas; reconstruir la decoración conserva el avance.
- Audio: buses y cuatro reproductores vacíos y en silencio.
- El jugador arranca en el mismo punto que sin decoración y baja el primer
  pasillo acabando en el mismo sitio. Reconstruir no duplica nada.

El avance del eclipse se prueba emitiendo las señales, no llegando a pie a
cada checkpoint.

## 11. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_6.tscn --quit-after 4000
```

Para jugarlo: abre `levels/level_5.tscn` y pulsa **F6**.

## 12. Siguiente fase

Fase 7: pase final de los cinco niveles.
