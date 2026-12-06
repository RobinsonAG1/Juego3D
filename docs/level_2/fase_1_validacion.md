# Nivel 2 — Fase 1: validación, estructura y archivos

Fecha: 2026-12-05
Estado: propuesta para confirmación. No se ha modificado todavía ninguna escena jugable.

## 1. Diferencias reales con el brief (importante)

Antes de construir he revisado el proyecto actual. Estos puntos cambian el plan:

| Elemento del brief | Estado real | Decisión |
|---|---|---|
| `moving_platform.gd` / `.tscn` | **No existe** | Se crea en la Fase 2 con `AnimatableBody3D`, `travel`, `speed`, `pause_time`, `phase`, `centered`, `smooth`. |
| `LevelAssembler` | **No existe** | Se crea `scripts/levels/level_assembler.gd` (`@tool`). El Nivel 1 conserva su `level_1.gd`; no se refactoriza. |
| `platform` con borde emisivo | Existe `platform.tscn`, pero **sin borde** | Se añade a `LevelPlatform` un `edge_material` opcional (por defecto `null`, el Nivel 1 no cambia). |
| `checkpoint` con id/order/RespawnPoint/sonido | `checkpoint.gd` solo guarda su propio `global_transform` y cambia de material | Se reutiliza tal cual. El checkpoint se coloca en el punto de respawn (centro de la plataforma). Para el Nivel 2 se crea una variante con sonido/luz/partículas; no se toca la del Nivel 1. |
| `GameManager.start_level` / `load_level` / `restart_level` | **No existen** | Se usa la API real: `register_level()` + `set_initial_checkpoint()`. No hace falta tocar `game_manager.gd`. |
| `LevelGoal` del Nivel 1 | Ya apunta a `res://levels/level_2.tscn` | No se toca. En cuanto exista `level_2.tscn`, el Nivel 1 cargará el Nivel 2. |
| CameraRig separado | El `player.tscn` ya trae `CameraPivot` + `SpringArm3D` + `Camera3D` | Se reutiliza. No se duplica cámara. |
| `parkour_section.gd` | Ya soporta plataformas, rampas, checkpoints y validación de saltos | Se amplía de forma aditiva con una tabla de plataformas móviles. Las tablas nuevas quedan vacías por defecto: el Nivel 1 no cambia. |
| `maze_generator.gd` | Genera muros, suelo y marcadores; **no** genera flechas, antorchas ni contraste de suelo | Se crea `level_2_maze.gd`, que carga el mapa desde `level_2_data.gd` y coloca las guías. |
| Nombres `maze_1.tscn`, `parkour_a.tscn`, `maze_2.tscn`, `parkour_b.tscn` | **Ya existen** y los usa el Nivel 1 | Las secciones del Nivel 2 van a `levels/level_2/`. El ensamblado final sigue siendo `levels/level_2.tscn` (lo exige el LevelGoal del Nivel 1). |
| `level_2_data.gd` | No existe | Se crea en `scripts/levels/level_2_data.gd`, siguiendo la organización actual de `scripts/`. |

## 2. Capacidad del jugador

Con `run_speed = 6,0 m/s`, `jump_velocity = 7,5 m/s` y `gravity = 22 m/s²`:

- Tiempo en el aire: `2 × 7,5 / 22 = 0,6818 s`.
- Altura máxima: `7,5² / (2 × 22) = 1,2784 m`.
- Alcance horizontal en llano: `6 × 0,6818 = 4,0909 m`.
- Alcance con desnivel `+0,5 m`: `6 × (7,5 + √(7,5² − 2·22·0,5)) / 22 = 3,6416 m`.

## 3. Tabla de saltos obligatorios

La distancia es el hueco entre bordes. El porcentaje se calcula sobre los 4,0909 m de alcance en llano, como pide el brief.

| # | Tramo | Salto | Hueco | Desnivel | % distancia máx. | % altura máx. | Alcance con ese desnivel | % de ese alcance | ¿Válido? |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| A1 | Parkour A | Pad → M1 (extremo cercano) | 1,5 m | 0,0 m | **36,7 %** | 0 % | 4,09 m | 36,7 % | Sí, con M1 en pausa |
| A2 | Parkour A | M1 (extremo lejano) → P2 | 1,5 m | 0,0 m | **36,7 %** | 0 % | 4,09 m | 36,7 % | Sí, con M1 en pausa |
| A3 | Parkour A | P2 → M2 | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M2 en pausa |
| A4 | Parkour A | M2 → P3 | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M2 en pausa |
| A5 | Parkour A | P3 → pasarela | 0,0 m | 0,0 m | 0 % | 0 % | — | — | Continuo, sin salto |
| B1 | Parkour B | CP2 → J1 | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí |
| B2 | Parkour B | J1 → M3 (extremo cercano) | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M3 en pausa |
| B3 | Parkour B | M3 (extremo lejano) → isla | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M3 en pausa |
| B4 | Parkour B | Isla → J2 | 2,0 m | **+0,5 m** | **48,9 %** | **39,1 %** | 3,64 m | 54,9 % | Sí (2,0 < 3,64) |
| B5 | Parkour B | J2 → M4 | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M4 en pausa |
| B6 | Parkour B | M4 → META | 2,0 m | 0,0 m | **48,9 %** | 0 % | 4,09 m | 48,9 % | Sí, con M4 en pausa |

**Peor salto obligatorio:** 2,0 m = **48,9 %** del alcance en llano, por debajo del límite del 49 %. La única subida es de **0,5 m** (39,1 % de la altura máxima), por debajo de 0,6 m. El salto B4 es el más exigente en la práctica: 2,0 m sobre un alcance disponible de 3,64 m, con un margen de 1,64 m.

## 4. Deriva de las plataformas móviles

Deriva = `v_plataforma × 0,6818 s`. En los saltos obligatorios la plataforma está **en pausa** en un extremo, así que su velocidad es 0 y la deriva es 0. La deriva solo afecta a los saltos opcionales que se hacen con la plataforma en movimiento.

| Plataforma | Eje | Velocidad | Deriva (pausa = 0) | Deriva con `smooth` (pico 1,5×) | Destino | Tamaño destino | Regla ≥ 4×4 |
|---|---|---:|---:|---:|---|---|---|
| M1 (lanzadera) | X | 1,5 m/s | 1,02 m | 1,53 m | P2 | 4×4 | Sí |
| M2 (lateral) | Z | 1,5 m/s | 1,02 m | 1,53 m | P3 | 4×4 | Sí |
| M3 (lanzadera) | X | 2,0 m/s | 1,36 m | 2,05 m | Isla | 5×5 | Sí |
| M4 (lateral) | Z | 1,5 m/s | 1,02 m | 1,53 m | META | 4×4 | Sí |

- Recomiendo **`smooth = false`** en M2 y M4 (y en todas, por predictibilidad). Con `smooth` el pico de deriva lateral sube a 1,53 m; P3 y META son 4×4, así que desde el centro seguiría siendo seguro, pero el movimiento constante es más justo.
- En M2/M4, cuando la plataforma está en pausa en un extremo, su profundidad de 4 m se solapa 2 m con la línea central. El salto obligatorio se puede hacer desde esa franja; el destino (P3/META) también tiene 4 m de fondo. **No hay que cambiar la geometría.**
- Tiempos de espera: M1 = 4/1,5 + 1,0 = **3,67 s** entre extremos; M2 = 4/1,5 + 0,75 = **3,42 s**; M3 = 4/2,0 + 1,0 = **3,0 s**; M4 = **3,42 s** con `phase = 0,5`. Todos por debajo de 4 s y con pausa (0,75–1,0 s) superior o igual al tiempo de salto (0,68 s).

## 5. Validación de los laberintos

He ejecutado un BFS sobre los dos mapas del brief:

| Laberinto | Tamaño | Celdas libres | Bucles | Bifurcaciones | Camino S→E | Longitud del camino | Callejón más largo |
|---|---|---:|---:|---:|---|---:|---:|
| Maze 1 | 17×11 | 70 | **0** | **6** | (45, 0, 24) | 43 celdas = 129 m | 6 celdas = 18 m |
| Maze 2 | 11×7 | 31 | **0** | **2** | (27, 0, 12) | 17 celdas = 51 m | 8 celdas = 24 m |

- **Nota (2026-12-06):** el Maze 1 se amplió después a 80 celdas libres para sustituir tres bloques macizos por pasillos sin salida; los callejones más largos pasan a 8 celdas (24 m). Ver [fase_3_laberinto_1.md](fase_3_laberinto_1.md) §3. La tabla refleja el mapa original del brief.
- **Maze 1:** las 6 bifurcaciones del brief están en (0,0), (6,12), (18,12), (24,12), (36,0) y (36,18). Todas las direcciones correctas coinciden. Sin bucles. Tiempo estimado: ~22 s a velocidad de carrera en línea recta; con giros y algún callejón, muy por debajo de 4 min.
- **Maze 2:** las 2 bifurcaciones están en (0,0) y (18,12); la entrada es la celda abierta de (-3,0,0). Sin bucles. El callejón norte mide en realidad **8 celdas (24 m)**, no 6 como dice el brief. No rompe el objetivo de 15–20 s: camino 51 m + callejón 48 m de ida y vuelta ≈ 16,5 s a 6 m/s. Como el mapa está marcado como fijo, **no lo cambio**; solo lo dejo anotado.
- El "callejón SUR de 6 casillas" de Maze 1 en (6,12) y (24,12) es un callejón en L (4 al sur + 2 al este/oeste); por eso el brief habla de 6. Correcto.

## 6. Estructura de carpetas propuesta

```text
levels/
  level_2.tscn                     # ensamblado final (destino del LevelGoal del Nivel 1)
  level_2/
    maze_1.tscn
    parkour_a.tscn
    maze_2.tscn
    parkour_b.tscn
    tests/
      test_maze_1.tscn
      test_parkour_a.tscn
      test_maze_2.tscn
      test_parkour_b.tscn
      test_level_2.tscn

scripts/
  levels/
    level_2.gd
    level_2_data.gd
    level_2_section.gd
    level_2_maze.gd
    level_assembler.gd
  world/
    moving_platform.gd
    torch.gd
    level_2_checkpoint.gd
    level_2_goal.gd

prefabs/world/
  moving_platform.tscn
  platform_l2.tscn
  torch.tscn
  rail.tscn
  rail_post.tscn
  column.tscn
  arch.tscn
  checkpoint_l2.tscn
  level_goal_l2.tscn

assets/
  materials/
    mat_wall_ruins.tres
    mat_floor_ruins.tres
    mat_floor_dark.tres
    mat_sandstone.tres
    mat_moss.tres
    mat_edge_orange.tres
    mat_edge_violet.tres
  audio/
    checkpoint_chime.wav
    victory_chime.wav
```

## 7. Archivos nuevos, reutilizados y modificados

### Nuevos
- `levels/level_2.tscn` y las cuatro secciones en `levels/level_2/`.
- `scripts/levels/level_2.gd`: arranque, colocación del Player, meta y KillZone global de seguridad a Y = −30.
- `scripts/levels/level_2_data.gd`: mapas, tablas de plataformas, móviles, rampas, checkpoints, saltos y guías.
- `scripts/levels/level_2_section.gd`: carga las tablas de datos en `ParkourSection` antes de construir.
- `scripts/levels/level_2_maze.gd`: carga el mapa desde los datos y coloca flechas, antorchas y parches de suelo.
- `scripts/levels/level_assembler.gd`: `@tool`, encadena `Entry`/`Exit` con el desfase de media casilla `(1,5, 0, 0)`.
- `scripts/world/moving_platform.gd` + `prefabs/world/moving_platform.tscn`.
- `scripts/world/torch.gd` + `prefabs/world/torch.tscn`.
- `prefabs/world/platform_l2.tscn` (borde naranja).
- `prefabs/world/rail.tscn`, `rail_post.tscn`.
- `prefabs/world/column.tscn`, `arch.tscn` (decoración sin colisión).
- `scripts/world/level_2_checkpoint.gd` + `prefabs/world/checkpoint_l2.tscn` (sonido, luz y partículas; hereda de `Checkpoint`).
- `scripts/world/level_2_goal.gd` + `prefabs/world/level_goal_l2.tscn` (portal dorado grande y sonido de victoria).
- Materiales de arenisca/musgo/bordes y dos WAV cortos sintetizados.

### Reutilizados sin cambios
- `prefabs/player/player.tscn` (incluye cámara y SpringArm).
- `prefabs/world/platform.tscn` (base), `ramp.tscn`, `kill_zone.tscn`, `beacon.tscn`, `floor_arrow.tscn`, `crate.tscn`.
- `scripts/maze_generator.gd`, `game_manager.gd`, `world/checkpoint.gd`, `world/kill_zone.gd`, `world/level_goal.gd`, `world/beacon.gd`, `world/platform.gd`, `world/ramp.gd`, `levels/parkour_section.gd`.
- `assets/materials/mat_arrow.tres`, `mat_beacon.tres`, `mat_goal.tres`, `mat_killzone.tres`, `mat_checkpoint*.tres`.

### Modificados de forma aditiva (con aviso)
1. `scripts/world/platform.gd`: nuevo `edge_material` opcional. Por defecto `null`; el Nivel 1 no cambia.
2. `scripts/levels/parkour_section.gd`: nueva tabla `moving_platform_table` y escena `moving_platform_scene`. Vacías por defecto; el Nivel 1 no cambia.
3. No se toca `checkpoint.gd`, `level_goal.gd`, `game_manager.gd` ni `project.godot`: el Nivel 1 y su meta siguen igual.

## 8. Decisiones de diseño

- **Nombres de sección:** `levels/level_2/` para no sobrescribir `levels/maze_1.tscn`, `parkour_a.tscn`, `maze_2.tscn` y `parkour_b.tscn` del Nivel 1. El ensamblado sigue en `levels/level_2.tscn`.
- **Ensamblado:** `LevelAssembler` como hijo de `level_2`, con las cuatro secciones como hijas. Alinea `ParkourA.Entry = Maze1.Exit + (1,5,0,0)`, `Maze2.Entry = ParkourA.Exit + (1,5,0,0)` y `ParkourB.Entry = Maze2.Exit + (1,5,0,0)`. Es idempotente y `@tool`.
- **Checkpoints:** se mantiene el sistema actual (el checkpoint guarda su propio transform). CP1/CP2/CP3 se colocan en el centro de su plataforma; el respawn queda dentro del suelo, nunca en el borde. La variante del Nivel 2 añade sonido, luz y partículas sin cambiar la lógica de respawn.
- **Cámara:** el `SpringArm3D` existente es la solución. No hace falta hacer paredes semitransparentes; en pasillos estrechos el brazo acerca la cámara.
- **Alturas:** todo el Nivel 2 está a Y = 0 salvo J2, M4 y META, que suben +0,5. El ensamblador alinea los marcadores a Y = 0,1 y no introduce escalones.
- **Parkour A seguro:** foso sólido a Y = −2 con paredes de contención (corregido a −2,5 con la rampa dentro del foso en 2026-12-05; ver `fase_4_parkour_a.md` §8); la rampa solo sube al pad inicial, no a P2/P3. Sin KillZone de muerte (solo seguridad a Y = −15).
- **Parkour B:** vacío real; KillZone local a Y = −6 (top −5) y KillZone global de seguridad a Y = −30. El respawn usa CP2/CP3.
- **Meta:** `level_3.tscn` con mensaje "Nivel 3 próximamente" si no existe. El LevelGoal del Nivel 1 ya apunta a `level_2.tscn`.

## 9. Riesgos y notas

- **M2/M4 en pausa en un extremo** dejan solo 2 m de solape con la línea central; es suficiente, pero si en la prueba manual se siente injusto, la alternativa es reducir `travel` a (0,0,2) o subir la pausa a 1,0 s. No lo cambio en esta fase.
- **Callejón norte de Maze 2:** 8 celdas (24 m), no 6. No afecta a la solución ni al tiempo objetivo.
- **Inicio del Laberinto 1:** la cámara empieza pegada a la pared oeste; el SpringArm la comprime. Es el mismo comportamiento que en el Nivel 1 y se resuelve en cuanto el jugador avanza.
- **Smooth:** recomiendo desactivarlo en las laterales para que la deriva máxima sea 1,02 m y no 1,53 m.

## 10. Criterios de aceptación previstos

- [ ] Todos los saltos obligatorios ≤ 49 % del alcance en llano y ≤ 0,6 m de subida.
- [ ] Todos los saltos obligatorios posibles con la plataforma en pausa en un extremo.
- [ ] Caer en Parkour A no penaliza; el foso no permite llegar caminando a P2/P3.
- [ ] Caer en Parkour B respawnea en CP2 o CP3 en menos de 5 s del siguiente salto.
- [ ] Cambiar una medida en `level_2_data.gd` reconstruye la sección sin tocar la lógica.
- [ ] Checkpoints con feedback visual y sonoro; plataformas móviles violetas y estables naranjas.
