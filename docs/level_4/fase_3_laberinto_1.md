# Nivel 4 — Fase 3: Laberinto 1 («El Seto del Jardinero»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §3.

## 1. Objetivo

Construir el primer laberinto del Nivel 4 y estrenar el **muro bajo** (`=`):
un bloque de seto de 0,8 m que se puede saltar para tomar atajos opcionales.
El laberinto se resuelve siempre sin saltarlo.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_4_data.gd` | `Level4Data`: mapa del Laberinto 1, guías y utilidades de ruta andando / saltando muros bajos |
| `scripts/levels/level_4_maze.gd` | `Level4Maze` (`@tool`, hereda de `MazeFeatures`): carga mapa, guías y medidas según `maze_index` |
| `levels/level_4/maze_1.tscn` | Sección: seto alto, suelo de sendero, muros bajos de seto claro, flechas cian, `Entry`/`Exit` |
| `levels/level_4/tests/test_maze_1.tscn` | Prueba aislada con cielo de mañana, sol cálido con sombras y niebla 0,003 |
| `scripts/levels/test_level_4_maze_1.gd` | Arranque de la prueba (congelado de un paso de física, sin farol) |
| `scripts/tests/verify_l4_phase_3_maze_1.gd` + `levels/_verify_l4_phase_3.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/maze_features.gd` | Símbolo `=`: levanta un `StaticBody3D` de una casilla × `low_wall_height` (0,8 m) en `Features/LowWalls`. Nuevos `low_wall_height`, `low_wall_material` y `get_low_walls()`. Un mapa sin `=` construye exactamente lo mismo que antes. |

`maze_generator.gd` **no cambia**: para él `=` es una celda libre con suelo;
el bloque se levanta encima.

## 3. Mapa

```text
###################
#S      #   #     #
#=##### # # # ### #     = muro bajo (3 × 0,8 × 3 m)
#   #   # #     # #
# # # ### ####### #
# # #   #   #     #
# # ### ### # #####
# #   # # # #     #
### #=# # # ##### #
#   #   #   #     #
# ### ####### ### #
#             =   E
###################
```

| Métrica | Diseño | Medido |
|---|---:|---:|
| Celdas libres (incluye muros bajos) | 111 | 111 |
| Bucles andando / saltando muros | 0 / 3 | 0 / 3 |
| Callejones (andando) | 5 | 5 |
| Recorrido andando S → E | 39 pasos = 117 m | 39 pasos = 117 m |
| Recorrido saltando muros | 27 pasos = 81 m | 27 pasos = 81 m |
| Cruces en el recorrido andando | ≥ 3 | 3 |

| Muro bajo | Celda | Local | Ahorro en el recorrido experto |
|---|---|---|---:|
| W1 | (1, 2) | (0, 0, 3) | 39 → 35 |
| W2 | (5, 8) | (12, 0, 21) | 35 → 31 |
| W3 | (14, 11) | (39, 0, 30) | 31 → 27 |

**Precisión sobre el diseño:** el ahorro de 4 pasos por muro es *acumulado*
siguiendo el recorrido experto (W1 → W2 → W3). **W2 por sí solo no acorta
nada**: está en la ruta que abre W1. Saltar solo W1 o solo W3 sí ahorra
4 pasos cada uno.

- Entry `(0, 0,1, 0)`, Exit `(51, 0,1, 30)`, faro sobre la E.
- Guías (fase 1, flechas cian con luz cálida) en la S y en cada cruce del
  recorrido andando: (1,1) ESTE · (5,11) ESTE · (17,9) SUR · (17,11) ESTE.
  Los atajos no llevan flecha.
- Sin palanca ni rastrillo: la sección está desbloqueada desde el principio.

## 4. Pruebas

Verificación headless de `levels/_verify_l4_phase_3.tscn`:
**111 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Mapa:** 13 × 19, S y E, los 3 muros bajos en su celda, todas las métricas
  de la tabla, el recorrido andando sin ningún `=`, el corto saltando los 3,
  el ahorro acumulado y que cada muro está en un pasillo recto.
- **Guías:** las 4 de los datos coinciden con la S y los cruces del recorrido
  andando, con la dirección del siguiente paso.
- **Prueba aislada:** Player en la S sin deriva, en el suelo, sin farol; nivel
  y checkpoint registrados; cielo de mañana, niebla 0,003 y sol cálido con
  sombras.
- **Sección:** Entry/Exit/SpawnPoint/ExitPoint, faro, bloques de seto alto de
  2,5 m (`mat_hedge`), suelo de sendero 57 × 0,5 × 39, los 3 muros bajos
  (posición, 3 × 0,8 × 3, capa 1, `mat_hedge_low`, cara superior a 0,8 m),
  sin palancas ni rastrillos, 4 guías con su giro y material, suelo a Y = 0
  en las 108 celdas libres; reconstruir dos veces no duplica nada.
- **Barrido con la cápsula del jugador:** el recorrido andando está libre; el
  corto, a ras de suelo, choca exactamente con los 3 muros bajos.
- **Con un Player real** (bot con `Input.action_press`):
  - Pegado a W1 y parado, sube de un salto (0,8 m).
  - Cada muro bajo, en los dos sentidos: corre, salta, queda de pie encima
    (Y = 0,8) y baja a la casilla del otro lado.
  - Recorrido andando S → E en 13 tramos: **26,5 s**, sin subirse a ningún
    muro.
  - Recorrido saltando los 3 muros en 6 tramos: **17,5 s**.

### Nota sobre el bot

Una pulsación de `Input.action_press` cuenta como «recién pulsada» en el paso
de física siguiente. Si el bot la soltaba y la volvía a pulsar en ese mismo
paso (porque el muro seguía delante), la aplazaba otra vez y el jugador nunca
saltaba. El bot espera ahora 15 pasos antes de repetir el salto. Es un detalle
de la prueba, no del juego.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 64 y 88 comprobaciones, 0 fallos |
| Nivel 4, Fase 2 | 73 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_3.tscn --quit-after 20000
```

Para jugarlo: abre `levels/level_4/tests/test_maze_1.tscn` y pulsa **F6**.

## 6. Siguiente fase

Fase 4: **Parkour A — «Las Terrazas»** (foso recuperable a Y = −2).

- `parkour_section.gd`: `jump_pad_table` y `jump_pad_scene` (aditivo).
- `Level4Data`: tablas de plataformas, pilares macizos desde el foso, T1,
  elevador E1 (con flecha y zumbido), CP1 y saltos A1–A6.
- La Exit queda a Y = 4,6: el Laberinto 2 está 4,5 m más alto.
- Para la prueba manual: si los muros bajos se distinguen bien del seto alto
  y si W1, pegado al spawn, se entiende como invitación a saltar.
