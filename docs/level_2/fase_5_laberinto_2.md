# Nivel 2 — Fase 5: Laberinto 2 («El Descanso»)

Fecha: 2026-12-05
Estado: construido y verificado.

## 1. Objetivo

Construir el segundo laberinto del Nivel 2: un mapa corto de descanso entre
CP1 y el Parkour B, con dos bifurcaciones señalizadas. La salida alimenta la
siguiente sección mediante sus marcadores, sin coordenadas fijas en el
ensamblado.

## 2. Archivos de la fase

### Nuevos
- `scripts/levels/level_2_maze_2.gd`: especializa `Level2Maze` con el mapa y
  las dos bifurcaciones del Laberinto 2; desactiva el contraste de suelo.
- `levels/level_2/maze_2.tscn`: sección con `MazeGenerator`, Entry, Exit y faro.
- `levels/level_2/tests/test_maze_2.tscn`: prueba aislada con Player y una
  KillZone de seguridad.
- `scripts/levels/test_level_2_maze_2.gd`: registra el nivel y el checkpoint
  inicial de la prueba.
- `scripts/tests/verify_phase_5_maze_2.gd`: verificación automática.
- `levels/_verify_phase_5.tscn`: escena de arranque de la verificación.

### Modificados de forma aditiva
- `scripts/levels/level_2_data.gd`: `MAZE_2_MAP` y `maze_2_junctions()`.
- `scripts/levels/level_2_maze.gd`: nuevo `paint_floor_patches` (por defecto
  `true`). El Laberinto 1 no cambia; el Laberinto 2 lo pone a `false`.

### Reutilizados sin cambios
- `scripts/maze_generator.gd`, `prefabs/world/floor_arrow.tscn`,
  `prefabs/world/torch.tscn`, `prefabs/world/beacon.tscn`, `player.tscn`,
  `kill_zone.tscn`, `GameManager` y los materiales de arenisca.

## 3. Mapa

Mapa de 11 columnas × 7 filas (33 × 21 m). La segunda fila empieza con un
espacio: es la entrada abierta desde el oeste.

```text
###########
 S    #   #
# ### # # #
# #   # # #
# # ### ###
# #       E
###########
```

- **S** en la celda (1,1). **E** en la celda (10,5).
- **31 celdas libres, 0 bucles.**
- **Camino S→E:** 18 celdas, 17 tramos = **51 m**.
- **Entrada abierta:** celda (0,1), en `(-3, 0, 0)` respecto a la S.
- **Exit real:** `(27, 0, 12)` respecto a la S, sobre el borde este.
- **Entry / Exit de la sección:** `(-3, 0,1, 0)` y `(27, 0,1, 12)`, mirando al
  este. El ensamblador usará estos marcadores, no estas coordenadas.

## 4. Bifurcaciones y guías

| Celda | Posición local | Correcto | Callejón | Flecha | Antorcha |
|---|---|---:|---|---|---|
| (1,1) | (0, 0, 0) | Este | Sur, 4 casillas (12 m) | Sí | Muro norte, junto al este |
| (7,5) | (18, 0, 12) | Este | Norte en L, 8 casillas (24 m) | Sí | Muro sur, junto al este |

- **Flecha:** en el centro de la celda, a Y = 0,02, apuntando al este (giro 0).
- **Antorcha:** montada sobre el muro contiguo a la salida correcta, a 1,35 m
  de altura, con su luz cálida.
- **Sin contraste de suelo:** el brief solo pide flechas y antorchas. El
  Laberinto 1 conserva sus parches claros y oscuros.

El callejón norte de (7,5) mide **8 pasos reales** (4 al norte, 2 al este y 2
al sur hasta el fondo), no 6 como decía el brief. El mapa es fijo y coincide con
la validación de la Fase 1; no se altera.

## 5. Cómo se edita

- `MAZE_2_MAP` en `scripts/levels/level_2_data.gd` define la geometría.
- `maze_2_junctions()` define celda, dirección correcta y desplazamiento de la
  antorcha. Cambiar una celda o una dirección recoloca flecha y antorcha.
- `Level2Maze2` aplica ambos al iniciar. En el editor, activa `Regenerate` en el
  nodo raíz `Maze2` o en su hijo `Maze` para previsualizar.

## 6. Pruebas

Verificación headless de `levels/_verify_phase_5.tscn`: **89 comprobaciones,
0 fallos**.

Se comprobó:

- Tamaño del mapa, ancho de todas las filas y entrada abierta.
- S en (1,1), E en (10,5), 31 celdas libres y 0 bucles.
- Camino de 18 celdas / 17 tramos / 51 m desde la S.
- Entry a `(-3, 0, 0)` y Exit a `(27, 0, 12)` respecto a la S.
- Las dos bifurcaciones: celda, dirección correcta y posición de la antorcha.
- Que el camino sigue al este en ambas bifurcaciones.
- Callejones de 4 y 8 pasos.
- SpawnPoint, ExitPoint y faro en sus celdas; suelo de 33 × 21; muros de 2,5 m.
- Dos flechas y dos antorchas, con posición y giro correctos; cero parches de
  suelo.
- Escena de prueba: Player en la entrada, nivel registrado, checkpoint inicial
  y sin caída al vacío tras 20 frames de física.

Además:

- `levels/level_1.tscn` en headless: sin errores; los dos parkours del Nivel 1
  siguen validando sus saltos.
- `levels/_verify_phase_4.tscn`: **355 comprobaciones, 0 fallos**.
- `levels/level_2/maze_2.tscn` y su escena de prueba cargan sin errores.

## 7. Notas para la siguiente fase

- La Exit del Laberinto 2 queda en `(27, 0,1, 12)`. El ensamblador colocará la
  Entry del Parkour B en `Exit + (1,5, 0, 0)`, es decir, en X = 28,5.
- El Parkour B empieza con CP2 sobre una plataforma de 4 × 4 m. CP2 y el resto
  de checkpoints (CP3) se construyen en la Fase 6.
- El Parkour B es el «examen»: sin foso sólido, KillZone local a Y = −6 y
  seguridad global en la Fase 8.
