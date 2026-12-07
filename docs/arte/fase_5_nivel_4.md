# Dirección de arte — Fase 5: Nivel 4, Los Jardines Colgantes (mañana)

Fecha: 2026-12-06
Estado: construido y verificado.
Fase anterior: [fase_4_nivel_3.md](fase_4_nivel_3.md).

![Nivel 4 decorado](img/fase_5_nivel_4.png)

Arriba: mural del muro bajo junto al inicio, mural del trampolín al final del
Laberinto 1, Parkour A con jardines flotantes. Abajo: la fuente, la meta con
el templete y la ciudadela al fondo, y el Parkour A en escala de grises.

## 1. Decisión de partida

El documento describe «La Torre de los Vientos (noche)», con doble salto. El
nivel construido es **«Los Jardines Colgantes»**: terrazas de setos a la luz
de la mañana, con trampolines, elevadores y muros bajos. Por decisión del
usuario, **la decoración se adapta al nivel actual**.

## 2. Idea

Jardines que flotan y suben hacia el cielo. Setos con flores, guirnaldas que
cuelgan de los bordes, árboles y columnas blancas sobre islotes, una fuente,
un mar de nubes debajo y un templete blanco tras la meta.

## 3. Archivos

### Nuevos

| Archivo | Contenido |
|---|---|
| `scenes/decor/decor_level_4.tscn` | Decoración del nivel (se instancia en `level_4.tscn`) |
| `scripts/decor/decor_level_4.gd` | Coloca la decoración del Nivel 4 |
| `scripts/decor/props/decor_tree.gd` + `tree.tscn` | Árbol, con o sin flores |
| `scripts/decor/props/decor_fountain.gd` + `fountain.tscn` | Fuente |
| `scripts/decor/props/decor_pavilion.gd` + `pavilion.tscn` | Templete (landmark) |
| `scripts/decor/props/decor_citadel.gd` + `citadel.tscn` | Ciudadela lejana con eclipse |
| `scripts/tests/verify_decor_phase_5_level_4.gd` + `levels/_verify_decor_phase_5.tscn` | Verificación |

### Modificados

| Archivo | Cambio |
|---|---|
| `levels/level_4.tscn` | Un nodo nuevo, `Decor`. Nada más |
| `themes/theme_level_4.tres` | Reescrito: «Los Jardines Colgantes», con la luz que el nivel ya tenía |
| `scripts/level_theme.gd`, `scripts/theme_applier.gd` | Propiedades nuevas `ambient_from_sky` y `sky_ground` (por defecto no cambian nada) |
| `scripts/decor/decor_level.gd` | Opción `theme_mazes`, y `pit_layout` y `free_spot` para vestir fosos |
| `scripts/decor/props/decor_mural.gd` | Dos pictogramas nuevos |

`level_4.gd`, las secciones, sus datos, los prefabs y los materiales no cambian.

## 4. Qué cambia en el aspecto del nivel

Una sola cosa: **el cielo ahora se ve azul**. Antes la niebla lo tapaba por
completo y se veía de un crema liso; el diseño del nivel pedía «cielo azul
claro con horizonte crema». Se consigue con `fog_sky_affect = 0,3`.

Todo lo demás es idéntico y la prueba lo compara con el nivel sin decorar:
colores del cielo, luz ambiental tomada del cielo, niebla, sol, exposición.
Los setos conservan `mat_hedge` (el tema no toca los laberintos).

## 5. Qué se ha colocado

| Zona | Decoración |
|---|---|
| Laberintos 1 y 2 | Zócalo de piedra al pie de los setos, brotes y **flores** pálidas encima, algunas enredaderas. **Guirnaldas** colgando por fuera, lejos de la entrada y la salida |
| Alrededor | 10 jardines sobre islotes: 7 árboles (la mitad en flor) y 3 columnas blancas con arbusto |
| Parkour A | Césped, flores caídas y matas en el foso. Una **fuente** y dos árboles flotando a los lados |
| Parkour B | 7 jardines flotantes que suben con la escalera, a 14–22 m a los lados |
| Landmark | **Templete** blanco de 10 m con cúpula, 34 m tras la meta, entre dos árboles en flor |
| Adelanto del Nivel 5 | Silueta lejana de una ciudadela oscura con un eclipse encima |
| Vacío | Mar de nubes bajo todo el nivel, otro banco bajo La Escalera del Viento y nubes altas a los lados |
| Partículas | Pétalos sobre los laberintos, mariposas y salpicaduras en la fuente, hojas al viento junto al Parkour B |

### Murales

| Mural | Pictograma | Dónde |
|---|---|---|
| 1 | Figura que salta por encima de un bloque bajo | Seto a la izquierda del primer pasillo, junto al primer atajo |
| 2 | Trampolín que lanza a la figura hasta una repisa | Al fondo del último pasillo del Laberinto 1, antes del primer trampolín |

Quien llega al final por el atajo ve el mural 2 a su derecha, no de frente.

## 6. Reglas de legibilidad

- **Pasillos:** nada en el suelo. Zócalo de 4 cm y enredaderas de 10 cm. Las
  flores están solo encima de los setos.
- **Parkour:** en el foso, nada con volumen a menos de 3 m de plataformas,
  pilares, trampolín, elevador y rampa.
- **Decoración con volumen** a 6 m o más del recorrido.
- **Colores:** verdes desaturados, nunca el lima de los trampolines. La
  corona del eclipse es crema pálido, no el dorado de la meta.
- **Nubes:** azuladas, algo más oscuras que la piedra blanca de las
  plataformas, para que estas no se pierdan sobre ellas.
- **Sin colisión** en toda la decoración.

### Prueba de los tres filtros

| Filtro | Resultado |
|---|---|
| Escala de grises | La plataforma se separa del foso. Contra el pilar blanco que tiene detrás se separa poco: ya era así, los dos son de la misma piedra |
| Distancia | El borde de color de la siguiente plataforma se lee desde la anterior |
| Personaje | No comprobado con capturas del explorador |

Comprobado sobre capturas, no jugando el nivel entero.

## 7. Presupuesto

| Concepto | Usado | Máximo |
|---|---:|---:|
| Triángulos de decoración | 29 753 | 60 000 |
| Luces omni de decoración | 0 | 12 |
| Emisores de partículas | 5 | 8 |
| Mallas | 64 | — |

Es el nivel con más decoración: la mayor parte de los triángulos son nubes
(tres bancos en MultiMesh). Las 64 mallas se deben a que cada árbol e islote
es una pieza propia. El nivel tiene 14 luces omni suyas; no se han tocado.

No se ha medido el rendimiento en un portátil sin GPU dedicada.

## 8. Diferencias con el documento

| Documento | Aplicado | Motivo |
|---|---|---|
| Torre de los Vientos, de noche | Jardines colgantes, de mañana | Decisión del usuario |
| Mural del doble salto | Murales del muro bajo y del trampolín | Son las mecánicas que tiene el nivel |
| «Fuentes y macetas en los rellanos» (diseño del nivel) | Fuente en un islote aparte | Nada puede estar a menos de 3 m de una plataforma |
| Suelo de camino y callejón | No se pinta | El nivel ya trae sus guías |

## 9. Pruebas

`levels/_verify_decor_phase_5.tscn`: **167 comprobaciones, 0 fallos**, igual
con `--fixed-fps 60` que a velocidad real.

- Presupuestos, ausencia de colisión y ninguna luz añadida.
- Luz idéntica a la del nivel sin decorar, salvo el cielo visible; setos intactos.
- Secciones, marcadores, muros, muros bajos, elevadores y trampolines.
- Pasillos: vestido dentro de margen; flores solo sobre los setos; guirnaldas
  solo por fuera y a 6 m o más de entradas y salidas.
- Murales: pictograma, sitio, orientación, altura, relieve y emisión.
- Decoración con volumen a 6 m o más; foso; templete, ciudadela y nubes.
- Audio: buses y reproductores vacíos.
- El jugador arranca en el mismo punto que sin decoración y recorre el primer
  pasillo. Reconstruir no duplica nada.

## 10. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_5.tscn --quit-after 4000
```

Para jugarlo: abre `levels/level_4.tscn` y pulsa **F6**.

## 11. Siguiente fase

Fase 6: **Nivel 5**, «La Ciudadela del Eclipse». Hay que confirmar si, donde
el documento y el nivel construido difieran, también manda el nivel actual.
