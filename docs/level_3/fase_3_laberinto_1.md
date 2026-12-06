# Nivel 3 — Fase 3: Laberinto 1 («La Galería de las Vagonetas»)

Fecha: 2026-12-05
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Construir la primera sección del Nivel 3: un laberinto de 19 × 13 casillas
cuya salida está cerrada por un rastrillo hasta encontrar la palanca,
escondida en un callejón. Las guías cambian de fase al activarla.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_3_data.gd` | `Level3Data`: mapas de los dos laberintos, guías en dos fases y utilidades de ruta (BFS con rastrillo abierto o cerrado) |
| `scripts/levels/maze_features.gd` | `MazeFeatures` (`@tool`): constructor genérico de laberintos con palanca, rastrillo y guías por fases |
| `scripts/levels/level_3_maze.gd` | `Level3Maze`: carga el Laberinto 1 o 2 desde `Level3Data` (`maze_index`) |
| `levels/level_3/maze_1.tscn` | Sección jugable con marcadores `Entry`/`Exit` |
| `levels/level_3/tests/test_maze_1.tscn` | Prueba aislada: entorno de cueva, luna, Player con farol y KillZone |
| `scripts/levels/test_level_3_maze_1.gd` | Arranque de la prueba aislada |
| `prefabs/world/lantern.tscn` | Farol del jugador (`OmniLight3D` cálida, 7 m) |
| `scripts/tests/verify_l3_phase_3_maze_1.gd` + `levels/_verify_l3_phase_3.tscn` | Verificación automática |

### Reutilizados sin cambios

`MazeGenerator`, `Level2Data` (lectura de mapas, `direction_yaw`,
`cell_to_local`, `count_loops`), `lever.tscn`, `gate.tscn`,
`floor_arrow.tscn`, `beacon.tscn`, `player.tscn`, `kill_zone.tscn` y
`GameManager`.

## 3. Mapa y validación

```text
###################
#S#               #
# ##### ### ##### #
#     # #   #   # #
##### # ### # # ###
#   # #   # # #   #
# # # # # ### ### #
# #L# # #     #   #
# ### ######### # #
# #   #   D   # # #
# # ### ##### # # #
#       #       # E
###################
```

| Métrica | Valor |
|---|---:|
| Casillas | 19 × 13 (57 × 39 m) |
| Celdas libres | 108 |
| Bucles | 0 |
| Callejones (incluye el de la palanca) | 7 |
| Camino S→E con el rastrillo abierto | 43 pasos = 129 m |
| **Recorrido real S→L→E** | **67 pasos = 201 m** |
| Palanca fuera del camino principal | 12 casillas (36 m) |
| E alcanzable sin la palanca | **No** |
| Bloques de muro generados | 65 |

| Elemento | Celda | Local |
|---|---|---|
| Spawn / Entry | (1, 1) | (0, 0,1, 0) |
| Palanca | (3, 7) | (6, 0, 18), mirando al norte (lado abierto) |
| Rastrillo | (10, 9) | (27, 0, 24), girado 90° |
| Salida / Exit | (18, 11) | (51, 0,1, 30) |

### Guías

| Celda | Fase | Dirección | Color |
|---|---:|---|---|
| (1, 1) S | 1 | Sur | Cian (`mat_crystal`) |
| (3, 11) | 1 | Oeste, hacia la palanca | Cian |
| (3, 11) | 2 | Este | Dorado (`mat_goal`) |
| (13, 11) | 2 | Este | Dorado |
| (17, 7) | 2 | Sur | Dorado |

Cada guía es una flecha de suelo más una luz de 0,9 a 2 m de altura (cian o
dorada). Al activar la palanca, la fase 1 se oculta y se muestra la fase 2.

## 4. Cómo funciona

- `Level3Maze` carga el mapa y las guías de `Level3Data` según `maze_index`
  (0 = Laberinto 1) y llama a `MazeFeatures.rebuild()`.
- `MazeFeatures` configura el `MazeGenerator` hijo (roca oscura, suelo oscuro,
  faro) y lo reconstruye. Para el generador, `L` y `D` son celdas libres, así
  que **no hubo que tocar `maze_generator.gd`**.
- Después crea `Features/`:
  - `Levers/Lever_3_7`, orientada hacia el lado abierto de su callejón.
  - `Gates/Gate_10_9`, girado según su pasillo (`Level3Data.gate_yaw`): 90° si
    el pasillo es este-oeste.
  - `Guides/Phase1` y `Guides/Phase2`.
- Cada palanca se enlaza con todos los rastrillos del mapa mediante
  `link_gate()`. Al activarse, `MazeFeatures` emite `unlocked` y cambia de
  fase las guías.
- `rebuild()` es idempotente: sustituye `Features` entero.
- **Editor:** `Regenerate` en el nodo raíz `Maze1` previsualiza el mapa, la
  palanca, el rastrillo y las guías.
- `MazeFeatures` está pensado para los Niveles 4 y 5: ahí se añadirán los
  símbolos `=` (muro bajo) y `X` (pinchos) sin cambiar los laberintos del 3.

### Incidencia: deriva de 0,4 m en la prueba aislada

La primera versión de la prueba aislada dejaba al jugador en
`(-0,40, 0, 0)` tras arrancar. Es la misma incidencia que se documentó en la
Fase 7 del Nivel 2: el laberinto genera sus colisiones en `_ready` y el primer
`move_and_slide()` choca con muros en transformaciones aún no sincronizadas.

`test_level_3_maze_1.gd` aplica la misma solución que `level_2.gd`: congela al
jugador, espera un `physics_frame` y lo coloca en el `SpawnPoint`. La
verificación comprueba ahora que tras 30 pasos de física no hay deriva.

## 5. Pruebas

Verificación headless de `levels/_verify_l3_phase_3.tscn`:
**98 comprobaciones, 0 fallos**.

Se comprobó:

- **Datos:** 19 × 13, 108 celdas libres, 0 bucles, S/E/L/D en sus celdas,
  camino abierto de 43 pasos que pasa por el rastrillo, E inalcanzable sin
  palanca, palanca alcanzable con el rastrillo cerrado, recorrido real de
  67 pasos (201 m), palanca a 12 casillas del camino y 7 callejones.
- **Guías derivadas del recorrido:** se recalculan la S y todos los cruces
  del recorrido S→L→E con su fase y dirección, y coinciden con las 5 guías de
  los datos.
- **Prueba aislada:** Player en la S sin deriva tras 30 pasos y en el suelo,
  con farol; nivel y checkpoint registrados; entorno de cueva con niebla.
- **Sección:** Entry/Exit, SpawnPoint/ExitPoint, faro, 65 bloques de muro de
  2,5 m en la capa 1 con roca oscura y suelo de 57 × 0,5 × 39 m.
- **Elementos:** palanca en (6, 0, 18), rastrillo en (27, 0, 24) girado 90° y
  enlazado; 2 guías de fase 1 visibles y 3 de fase 2 ocultas, cada una en su
  celda, con su giro, material y luz.
- **Física:** un rayo encuentra el suelo a Y = 0 en todas las celdas libres; un
  muro a 2,5 m.
- **Idempotencia:** dos `rebuild()` seguidos dejan 1 palanca, 1 rastrillo,
  5 guías y un solo `Features`.
- **Barrido con cápsula del jugador** (radio 0,4, alto 1,8) a lo largo del
  camino S→E: con el rastrillo cerrado solo se corta en el rastrillo; abierto,
  el camino queda libre.
- **Palanca con un Player real:** se activa al llegar, desbloquea la sección
  una sola vez, cambia las guías de fase, el rastrillo se abre y a los 1,3 s
  un rayo atraviesa su hueco. Tras `respawn_finished` sigue abierto.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, Fase 2 | 100 comprobaciones, 0 fallos |
| `level_1.tscn`, `level_2.tscn` y `test_maze_1.tscn` en headless | Sin errores |

## 6. Comandos

```powershell
godot --headless --path . res://levels/_verify_l3_phase_3.tscn --quit-after 3600
```

Para jugarlo: abre `levels/level_3/tests/test_maze_1.tscn` y pulsa **F6**.

## 7. Notas para las siguientes fases

- La Exit queda en `(51, 0,1, 30)`. El ensamblador colocará la Entry de
  Parkour A en `Exit + (1,5, 0, 0)`, es decir, en X = 52,5.
- La prueba manual en F6 debe valorar si el haz de la palanca se ve bien desde
  el rastrillo cerrado con la niebla de 0,02 y si la luz del farol basta.
- Fase 4: **Parkour A — «El Puente de Cuarzo»**, con la primera aparición de
  las plataformas frágiles. Habrá que añadir a `parkour_section.gd` la tabla
  `crumbling_table` (vacía por defecto).
