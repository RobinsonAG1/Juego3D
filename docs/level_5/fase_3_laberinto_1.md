# Nivel 5 — Fase 3: Laberinto 1 («La Cripta Sellada»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §2 y §3.

## 1. Objetivo

Construir el primer laberinto del nivel final. Junta las dos mecánicas de
laberinto ya conocidas: la **palanca que abre un rastrillo** (Nivel 3) y los
**muros bajos** que se saltan para tomar atajos (Nivel 4). La palanca es
obligatoria: sin ella la E es inalcanzable, aunque se salten los muros.
Estrena el aspecto de la ciudadela: **obsidiana con remate dorado** bajo el
eclipse.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_5_data.gd` | `Level5Data`: mapa del Laberinto 1, guías por fases y utilidades de ruta que combinan rastrillo cerrado/abierto y andar/saltar muros bajos |
| `scripts/levels/level_5_maze.gd` | `Level5Maze` (`@tool`, hereda de `MazeFeatures`): carga mapa, guías y medidas según `maze_index` y añade el remate dorado |
| `assets/materials/mat_gold_trim.tres` | Dorado metálico con un brillo suave (emisión 0,45) para el remate |
| `levels/level_5/maze_1.tscn` | Sección: muros y muros bajos de obsidiana, suelo oscuro, flechas de cristal, `Entry`/`Exit` |
| `levels/level_5/tests/test_maze_1.tscn` | Prueba aislada con el ambiente del eclipse |
| `scripts/levels/test_level_5_maze_1.gd` | Arranque de la prueba (congelado de un paso de física, sin farol) |
| `scripts/tests/verify_l5_phase_3_maze_1.gd` + `levels/_verify_l5_phase_3.tscn` | Verificación automática con bot |

### Sin cambios

`maze_features.gd`, `maze_generator.gd`, `lever.gd`, `gate.gd` y las escenas
de los Niveles 1 a 4. `MazeFeatures` ya sabía levantar palanca, rastrillo,
muros bajos y guías por fases; `Level5Maze` solo carga los datos y añade el
remate.

## 3. Mapa

```text
#####################
#S#       #     #   #
# # ### # # ### # # #
# #   # # # # #   # #
# ##### # # # ##### #
#       # #     # # #
#=####### ##### # # #      L = palanca
#       # #   #   # #      D = rastrillo
# ##### # # # ##### #      = = muro bajo (3 × 0,8 × 3 m)
#   #L  = # # #   # #
# # ##### #D# # # # #
# #         #   #   E
#####################
```

| Métrica | Diseño | Medido |
|---|---:|---:|
| Celdas libres (rastrillo y muros bajos incluidos) | 122 | 122 |
| Bucles andando / saltando muros | 0 / 2 | 0 / 2 |
| Callejones | 5 | 5 |
| Camino S → E con el rastrillo abierto | 49 pasos = 147 m | 49 pasos = 147 m |
| **Recorrido real S → palanca → E andando** | **93 pasos = 279 m** | **93 pasos = 279 m** |
| **Recorrido real saltando muros** | **45 pasos = 135 m** | **45 pasos = 135 m** |
| Palanca a 22 casillas del camino principal | Sí | 22 |
| E alcanzable sin la palanca, aun saltando muros | No | No |

| Elemento | Celda | Local |
|---|---|---|
| Spawn / Entry | (1, 1) | (0, 0,1, 0) |
| Palanca | (5, 9) | (12, 0, 24), mirando al este (su único lado abierto) |
| Muro bajo W1 | (8, 9) | (21, 0, 24) |
| Muro bajo W2 | (1, 6) | (0, 0, 15) |
| Rastrillo | (11, 10) | (30, 0, 27), cruzado en el pasillo norte-sur |
| Salida / Exit | (20, 11) | (57, 0,1, 30), faro sobre la E |

| Atajos saltados | Recorrido real |
|---|---:|
| Ninguno | 93 pasos |
| Solo W1 | 57 pasos (−36) |
| Solo W2 | 61 pasos (−32) |
| W1 y W2 | 45 pasos |

**Precisión sobre el diseño:** los «12 pasos» de W2 son su ahorro *después*
de saltar W1 (57 → 45). Por sí solo W2 ahorra 32: evita la vuelta por el
este hasta la columna 9 en la ida a la palanca.

## 4. Guías

Flechas de cristal cian (fase 1) hasta la palanca; al activarla se ocultan y
aparecen las doradas (fase 2) hacia la salida. Hay flecha en la S y en cada
cruce del recorrido andando, con la dirección del siguiente paso (la misma
regla que en el Nivel 3).

| Fase | Guías |
|---|---|
| 1 | (1,1) SUR · (7,1) ESTE · (9,11) OESTE · (1,9) NORTE · (1,7) ESTE |
| 2 | (1,9) ESTE · (9,11) ESTE · (19,11) ESTE |

- **(1,7) ESTE** no es un cruce andando, pero W2 lo parece: la flecha aparta
  al jugador del salto que le devolvería cerca de la S.
- **Diferencia con el diseño:** se añade **(1,9) ESTE** en la fase 2. Al
  volver de la palanca, (1,9) es un cruce (al sur hay un callejón) y su flecha
  de fase 1 ya se ha ocultado. Con ella, el recorrido de vuelta queda cubierto
  igual que la ida. Ahora son 8 guías (5 + 3).
- Los atajos no llevan flecha.

## 5. Aspecto: obsidiana con remate dorado

- Muros de 2,5 m y muros bajos con `mat_obsidian`; suelo `mat_floor_dark`.
- **Remate dorado** (`Features/Trim`): una losa de 0,12 m de alto sobre cada
  tramo de muro (77 tramos) y sobre cada muro bajo (2), con 0,05 m de vuelo
  por lado. Solo es visual: **sin colisión** (los muros siguen terminando a
  2,5 y 0,8 m) y **sin sombra**. Se regenera con el resto de `Features`.
- El brillo suave del dorado dibuja el trazado en la penumbra y marca los
  muros bajos a 0,92 m: se distinguen de un vistazo de los altos.
- Prueba aislada con el ambiente del diseño: cielo violeta muy oscuro, luz
  ambiental violeta 0,25, niebla violeta 0,008 y sol blanco frío de energía
  0,35 con sombras. Sin farol. El anillo del eclipse llegará con el nivel
  ensamblado (Fase 7).

## 6. Pruebas

Verificación headless de `levels/_verify_l5_phase_3.tscn`:
**180 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (110 s reales).

- **Mapa:** 13 × 21, S, E, palanca, rastrillo y los 2 muros bajos en su celda;
  todas las métricas de la tabla; sin palanca no hay camino ni saltando; el
  recorrido andando no usa ningún `=`, el corto salta los dos; el ahorro de
  cada atajo; cada muro bajo está en un pasillo recto.
- **Guías:** las de los datos cubren la S y cada cruce del recorrido, con su
  fase y dirección; la única extra es (1,7) ESTE, junto a W2.
- **Prueba aislada:** Player en la S sin deriva, en el suelo, sin farol; nivel
  y checkpoint registrados; cielo, luz ambiental, niebla y sol del eclipse.
- **Sección:** Entry/Exit/SpawnPoint/ExitPoint, faro, muros de obsidiana de
  2,5 m, suelo 63 × 0,5 × 39, muros bajos (posición, 3 × 0,8 × 3, capa 1,
  obsidiana, cara superior a 0,8 m), 79 remates dorados a su altura sin
  colisión ni sombra, palanca y rastrillo (posición, giro, enlace, cerrado),
  guías con su giro, material y luz, suelo a Y = 0 en las 120 celdas libres;
  reconstruir dos veces no duplica nada y vuelve a bloquear.
- **Barrido con la cápsula del jugador:** con el rastrillo cerrado, el camino
  principal solo choca al entrar en el rastrillo; abierto, no choca nunca; el
  recorrido corto, a ras de suelo, choca exactamente con los 2 muros bajos.
- **Con un Player real** (bot con `Input.action_press`):

| Prueba | Resultado |
|---|---|
| Pegado a W2 y parado | Sube de un salto (0,8 m) |
| Cada muro bajo, en los dos sentidos | Corre, salta, queda de pie encima y baja al otro lado |
| Contra el rastrillo cerrado, corriendo y saltando | No pasa: se queda pegado a las barras (su centro, a 0,55 m del eje del rastrillo) |
| Llega a la palanca | Se activa, `unlocked` una vez, cambian las guías, el rastrillo es pasable a los 1,3 s y sigue abierto tras un respawn |
| Recorrido andando S → palanca → E (27 tramos) | Palanca a los **30,4 s**, E a los **61,0 s**, sin subirse a ningún muro |
| Recorrido saltando muros (15 tramos) | Palanca a los **10,9 s**, E a los **32,1 s** |

Saltar los dos muros deja el laberinto en algo más de la mitad del tiempo:
«quien ve W1 vuelve en la mitad de tiempo», como pedía el diseño.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 104 comprobaciones, 0 fallos |
| Nivel 5, Fase 2 | 114 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3, 4 y 5 | Sin errores |

## 7. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_3.tscn --quit-after 30000
```

Para jugarlo: abre `levels/level_5/tests/test_maze_1.tscn` y pulsa **F6**.

## 8. Siguiente fase

Fase 4: **Parkour A — «Las Murallas»** (vacío real, Y 0 → 3,5).

- `parkour_section.gd`: tabla de peligros (péndulo y barredora) de forma
  aditiva.
- `Level5Data`: plataformas, frágiles C1 y C2, trampolín T1, CP1 y CP2,
  barredora en P2 y péndulo en el Bastión.
- Exit local en `(50,5, 3,6, 0)`: el Laberinto 2 queda a Y = 3,5.
- Para la prueba manual: si el remate dorado se ve bien en la penumbra y si
  W1, junto a la palanca, se entiende como salida rápida.
