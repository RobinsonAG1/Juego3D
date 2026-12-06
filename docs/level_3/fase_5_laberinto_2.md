# Nivel 3 — Fase 5: Laberinto 2 («Las Vetas Profundas»)

Fecha: 2026-12-05
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Construir la tercera sección del Nivel 3: un laberinto de 13 × 9 casillas,
más corto que el primero, con la misma mecánica de palanca y rastrillo. Se
entra por una casilla abierta en el borde oeste, justo después de la pasarela
del Parkour A.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_3/maze_2.tscn` | Sección jugable: `Level3Maze` con `maze_index = 1` y marcadores `Entry`/`Exit` |
| `levels/level_3/tests/test_maze_2.tscn` | Prueba aislada: cueva, luna, Player en la entrada abierta y KillZone |
| `scripts/levels/test_level_3_maze_2.gd` | Arranque de la prueba: farol, congelado de un paso de física y colocación en `Entry` |
| `scripts/tests/verify_l3_phase_5_maze_2.gd` + `levels/_verify_l3_phase_5.tscn` | Verificación automática |

### Modificados

| Archivo | Cambio |
|---|---|
| `scripts/tests/verify_l3_phase_3_maze_1.gd` | Espera 0,3 s antes de salir (ver §5) |
| `docs/level_3/diseno.md` | Entry del Laberinto 2 y coordenadas de ensamblado (ver §4) |

### Reutilizados sin cambios

`Level3Maze`, `MazeFeatures`, `Level3Data` (el mapa y las guías ya estaban
desde la Fase 3), `MazeGenerator`, `lever.tscn`, `gate.tscn`,
`lantern.tscn` y `GameManager`. **No hubo que escribir lógica nueva.**

## 3. Mapa y validación

```text
#############
 S#         #
# ### ### ###
#   #   #   #
### # ##### #
#L# # #     #
# # ### ### #
#     D #   E
#############
```

| Métrica | Valor |
|---|---:|
| Casillas | 13 × 9 (39 × 27 m) |
| Celdas libres (incluida la entrada) | 49 |
| Bucles | 0 |
| Callejones (incluye el de la palanca; sin contar la entrada) | 6 |
| Camino S→E con el rastrillo abierto | 21 pasos = 63 m |
| **Recorrido real S→L→E** | **29 pasos = 87 m** |
| Palanca fuera del camino principal | 4 casillas (12 m) |
| E alcanzable sin la palanca | **No** |
| Bloques de muro generados | 28 |

| Elemento | Celda | Local |
|---|---|---|
| Entrada abierta / Entry | (0, 1) | (−3, 0,1, 0) |
| S / SpawnPoint | (1, 1) | (0, 0,1, 0) |
| Palanca | (1, 5) | (0, 0, 12) |
| Rastrillo | (6, 7) | (15, 0, 18), girado 90° |
| Salida / Exit | (12, 7) | (33, 0,1, 18) |

Guías: (1,1) SUR y (3,7) OESTE en fase 1 (cian); (3,7) ESTE, (11,5) SUR y
(11,7) ESTE en fase 2 (doradas). Son la S y los cruces del recorrido real.

## 4. Entry: cambio respecto al diseño

El diseño ponía la Entry en el borde oeste del laberinto (X = −4,5). El
ensamblador coloca cada Entry 1,5 m después de la Exit anterior, y la Exit del
Parkour A está en el final de la pasarela. Con la Entry en −4,5 quedaría un
hueco de 1,5 m entre la pasarela y el suelo del laberinto.

Se usa el mismo criterio que en el Nivel 2: **Entry en el centro de la
casilla abierta, (−3, 0,1, 0)**. Así el borde oeste del suelo (X = −4,5) queda
justo al final de la pasarela. La verificación lo comprueba.

Esto desplaza 1,5 m hacia el oeste las posiciones mundiales desde el
Laberinto 2. `diseno.md` §7 ya está actualizado:

| Sección / punto | Mundo |
|---|---|
| Maze2 (origen) | (98, 0, 30) |
| Exit del Maze2 | (131, 0,1, 48) |
| ParkourB (origen) | (132,5, 0, 48) |
| CP2 / CP3 / Meta | (134,5, 0, 48) / (160, 1, 48) / (187,5, 1, 48) |

## 5. Pruebas

Verificación headless de `levels/_verify_l3_phase_5.tscn`:
**102 comprobaciones, 0 fallos**.

Es la misma batería de la Fase 3 adaptada al segundo mapa:

- **Datos:** 13 × 9 con la entrada oeste abierta, 49 celdas libres, 0 bucles,
  S/E/L/D en sus celdas, camino abierto de 21 pasos que pasa por el rastrillo,
  E inalcanzable sin palanca, palanca alcanzable desde la S y desde la entrada,
  recorrido real de 29 pasos (87 m), palanca a 4 casillas y 6 callejones.
- **Guías derivadas del recorrido:** coinciden con las 5 de los datos.
- **Prueba aislada:** Player en la entrada abierta, sin deriva tras 30 pasos,
  en el suelo y con farol; nivel y checkpoint registrados; cueva con niebla.
- **Sección:** Entry en el centro de (0,1), Exit, SpawnPoint en la S,
  ExitPoint, faro, 28 bloques de muro de roca oscura de 2,5 m, suelo de
  39 × 0,5 × 27 y **borde oeste del suelo en Entry − 1,5**.
- **Elementos:** palanca en (0, 0, 12) y rastrillo en (15, 0, 18) girado 90° y
  enlazado; 2 guías de fase 1 visibles y 3 de fase 2 ocultas.
- **Física:** suelo a Y = 0 en todas las celdas libres, incluida la entrada.
- **Idempotencia**, **barrido con la cápsula del jugador** (el rastrillo
  cerrado es el único corte) y **palanca activada por un Player real** (abre
  el rastrillo, cambia las guías y sigue abierto tras un respawn).

### Aviso intermitente al salir

En una de cada dos o tres ejecuciones, las Fases 3 y 5 imprimían al salir
«2 ObjectDB instances were leaked» y «1 resources still in use». Con
`--verbose` se ve que es `gate_open.wav` (1,2 s): el servidor de audio aún lo
retiene cuando la prueba sale justo después de liberar la sección. Ambas
verificaciones esperan ahora 0,3 s antes de salir; tres ejecuciones seguidas
de cada una salen limpias. No afecta al juego.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, Fases 2, 3 y 4 | 100, 98 y 223 comprobaciones, 0 fallos |
| `level_1`, `level_2` y las pruebas aisladas del Nivel 3 en headless | Sin errores |

## 6. Comandos

```powershell
godot --headless --path . res://levels/_verify_l3_phase_5.tscn --quit-after 3600
```

Para jugarlo: abre `levels/level_3/tests/test_maze_2.tscn` y pulsa **F6**.

## 7. Notas para las siguientes fases

- La Exit queda en `(33, 0,1, 18)`. La Entry del Parkour B irá en
  `Exit + (1,5, 0, 0)`, en el borde oeste de la plataforma de CP2.
- Fase 6: **Parkour B — «La Grieta Azul»**, con vacío real (KillZone local a
  Y = −6), las móviles M5 y M6, las frágiles C5–C7, CP2, CP3 y la meta. Habrá
  que añadir sus tablas a `Level3Data` y el caso `parkour_b` en
  `Level3Section`.
