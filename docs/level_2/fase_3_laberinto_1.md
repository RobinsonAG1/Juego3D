# Nivel 2 — Fase 3: Laberinto 1 («El Patio de Piedra»)

Fecha: 2026-12-05
Estado: construido y verificado. Commit de la fase pendiente al cerrar el reporte.

## 1. Objetivo

Construir la primera sección del Nivel 2 reutilizando `MazeGenerator` y los
prefabs existentes, con el mapa exacto del brief, seis guías visuales y sin
tocar ninguna escena del Nivel 1.

## 2. Archivos de la fase

### Nuevos
- `scripts/levels/level_2_data.gd`: mapa, medidas y datos de las seis guías.
- `scripts/levels/level_2_maze.gd`: constructor `@tool` del laberinto y sus guías.
- `levels/level_2/maze_1.tscn`: sección jugable con marcadores Entry/Exit.
- `levels/level_2/tests/test_maze_1.tscn`: prueba aislada con Player y KillZone.
- `scripts/levels/test_level_2_maze_1.gd`: registro del nivel y checkpoint inicial.
- `scripts/tests/verify_phase_3_maze_1.gd`: verificación automática de la fase.
- `levels/_verify_phase_3.tscn`: escena de arranque de la verificación.
- `assets/materials/mat_floor_path.tres`: suelo claro del camino correcto.

### Reutilizados sin cambios
- `scripts/maze_generator.gd`, `prefabs/world/beacon.tscn`,
  `prefabs/world/floor_arrow.tscn`, `prefabs/world/torch.tscn`,
  `prefabs/world/kill_zone.tscn`, `prefabs/player/player.tscn`,
  `scripts/game_manager.gd` y los materiales de arenisca.

### Aplazado
- `scripts/levels/level_2_section.gd` se creará en la Fase 4, cuando existan las
  tablas de Parkour A. Crearlo ahora sería código sin consumidor.

## 3. Mapa y validación

Mapa de 17 × 11 casillas (51 × 33 m), casilla de 3 m, muros de 2,5 m:

```text
#################
#S      #       #
# ##### # ### # #
# #     # #   # #
# # ##### # ### #
# #       # #   #
### ### # # #####
# # # # # #     #
# # # # # ### # #
#   #   #   # # E
#################
```

| Métrica | Valor |
|---|---:|
| Columnas × filas | 17 × 11 |
| Celdas libres | 80 |
| Bucles | 0 |
| Celdas del camino S→E | 44 |
| Tramos del camino | 43 |
| Longitud del camino | 129 m |
| Cruces de grado 3 | 5 |
| Puntos de guía (S + 5 cruces) | 6 |

La S se cuenta como bifurcación porque tiene dos salidas: el camino correcto al
este y el callejón sur de 4 casillas. Los otros cinco puntos son cruces reales
de grado 3.

**Cambio del 2026-12-06:** el mapa original tenía tres bloques macizos de
muro (9 × 9 m o más) que se veían como cuadros sin nada dentro. Se han
sustituido por pasillos sin salida alargando tres callejones que ya existían:

| Bloque | Casillas abiertas | Callejón que se alarga |
|---|---|---|
| Noreste, bajo (15,3) | (15,4), (15,5), (14,5), (13,5) | El de (15,1)–(15,3): ahora mide 7 casillas |
| Oeste, sobre (1,9) | (1,8), (1,7) | El de (3,5) al sur: ahora mide 8 casillas |
| Centro-sur, junto a (7,9) | (6,9), (5,9), (5,8), (5,7) | El de (7,5) al sur: ahora mide 8 casillas |

Son 10 casillas libres más (de 70 a 80), todas de callejón. El camino S→E,
los cruces y las seis guías no cambian, y sigue sin haber bucles.

### Las seis guías

Coordenadas locales con la S en el origen. La antorcha se monta en la pared
junto a la salida correcta.

| Celda | Posición (X, Z) | Correcto | Callejón | Antorcha (X, Y, Z) |
|---|---|---|---:|---|
| (1,1) S | (0, 0) | Este | Sur, 4 casillas | (0,90, 1,35, −1,44) |
| (3,5) | (6, 12) | Este | Sur, 6 casillas | (8,40, 1,35, 10,56) |
| (7,5) | (18, 12) | Este | Sur, 4 casillas | (20,40, 1,35, 10,56) |
| (9,5) | (24, 12) | Norte | Sur, 6 casillas | (25,44, 1,35, 9,60) |
| (13,1) | (36, 0) | Sur | Este, 4 casillas | (34,56, 1,35, 2,40) |
| (13,7) | (36, 18) | Este | Sur, 2 casillas | (38,40, 1,35, 16,56) |

## 4. Cómo funciona

- `Level2Maze` lee `Level2Data.MAZE_1_MAP` y las medidas, configura el
  `MazeGenerator` hijo y lo reconstruye. El mapa y las medidas se editan en
  `level_2_data.gd`; la lógica de la sección no cambia.
- **Suelo:** un quad fino por celda libre. Las 44 celdas del camino usan
  `mat_floor_path` (arenisca clara); las 26 celdas de callejón usan
  `mat_floor_dark`. Las guías no tienen colisión.
- **Flechas:** una `floor_arrow` por punto, girada según el camino correcto.
  La flecha base apunta al este; sur = −90°, norte = +90°.
- **Antorchas:** una por punto, montada a 1,35 m sobre la pared contigua a la
  salida correcta. Los callejones quedan sin antorcha y más oscuros.
- **Faro:** el `MazeGenerator` lo instancia sobre la E mediante `beacon_scene`.
- **Entry/Exit:** la Entry coincide con el SpawnPoint en (0, 0,1, 0); la Exit
  con el ExitPoint en (45, 0,1, 24). El ensamblador usará estos marcadores.
- **Sin KillZone local:** la seguridad del Nivel 2 será una zona global. La
  escena de prueba aislada sí incluye una KillZone para no caer al vacío.
- **Editor:** activa `Regenerate` en el nodo raíz `Maze1` para previsualizar el
  mapa y las guías. En el juego se reconstruye automáticamente al iniciar.

## 5. Pruebas

Verificación headless de `levels/_verify_phase_3.tscn`: **92 comprobaciones, 0 fallos**.

Se comprobó:

- Mapa: 17 × 11, 80 celdas libres, 0 bucles, 44 celdas de camino, 43 tramos,
  129 m, S en (1,1) y E en (16,9).
- Las seis bifurcaciones del brief están cubiertas.
- Marcadores Entry/Exit y SpawnPoint/ExitPoint en las posiciones exactas.
- Faro sobre la E; suelo de 51 × 0,5 × 33 m y muros de 2,5 m en la capa 1.
- 80 parches de suelo: 44 claros y 36 oscuros, todos quads sin colisión.
- 6 flechas en las posiciones y giros correctos.
- 6 antorchas encendidas en las posiciones previstas.
- La escena de prueba coloca al Player en la S, mira al este y registra el
  checkpoint inicial.

Además se ejecutó `levels/level_1.tscn` en headless durante 180 frames: sin
errores y con los dos parkours validando sus saltos.

## 6. Notas para las siguientes fases

- La Exit del Laberinto 1 queda en (45, 0,1, 24). El ensamblador colocará la
  Entry de Parkour A en `Exit + (1,5, 0, 0)`, es decir, en X = 46,5.
- El borde este del suelo del laberinto está en X = 51; el desfase de media
  casilla deja la entrada de Parkour A sobre la línea del suelo, sin hueco.
- Las columnas, arcos y parches de musgo decorativos se reservan para el
  ensamblado final, para no repetirlos en cada prueba de sección.
