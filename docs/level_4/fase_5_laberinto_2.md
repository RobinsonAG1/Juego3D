# Nivel 4 — Fase 5: Laberinto 2 («El Jardín Alto»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §5.

## 1. Objetivo

Construir el segundo laberinto del Nivel 4, que en el nivel ensamblado queda
a Y = 4,5, justo después de la pasarela del Parkour A. Repite el muro bajo
(`=`) con dos atajos que ahorran 8 pasos cada uno. Se resuelve siempre sin
saltarlos.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_4/maze_2.tscn` | Sección (`Level4Maze` con `maze_index` = 1): seto alto, suelo de sendero, muros bajos de seto claro, flechas cian, `Entry`/`Exit` |
| `levels/level_4/tests/test_maze_2.tscn` | Prueba aislada: cielo de mañana, sol cálido con sombras, niebla 0,003 y KillZone a Y = −8 (la entrada está abierta) |
| `scripts/levels/test_level_4_maze_2.gd` | Arranque de la prueba: el Player empieza en la casilla abierta de entrada |
| `scripts/tests/verify_l4_phase_5_maze_2.gd` + `levels/_verify_l4_phase_5.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/level_4_data.gd` | `MAZE_2_MAP` y `maze_2_guides()` |
| `scripts/levels/level_4_maze.gd` | `maze_index` admite «Laberinto 2» |

`maze_features.gd` y `maze_generator.gd` **no cambian**.

## 3. Mapa

```text
###############
 S    #       #      ← la casilla (0,1) es la entrada oeste abierta
#=### # ##### #      = muro bajo (3 × 0,8 × 3 m)
#     #     # #
# ####### # ###
#       # #   #
####### ##### #
#   #   =     #
# ### ### ### #
#         #   E
###############
```

| Métrica | Diseño | Medido |
|---|---:|---:|
| Celdas libres (incluye muros bajos) | 73 | 73 |
| Bucles andando / saltando muros | 0 / 2 | 0 / 2 |
| Callejones (andando) | 4 | 4 + la entrada abierta |
| Recorrido andando S → E | 37 pasos = 111 m | 37 pasos = 111 m |
| Recorrido saltando muros | 21 pasos = 63 m | 21 pasos = 63 m |
| Cruces en el recorrido andando | ≥ 3 | 3 |

| Muro bajo | Celda | Local | Ahorro |
|---|---|---|---:|
| W4 | (1, 2) | (0, 0, 3) | 8 pasos (37 → 29) |
| W5 | (8, 7) | (21, 0, 18) | 8 pasos (37 → 29) |

A diferencia del Laberinto 1, cada muro ahorra lo mismo por sí solo; los dos
juntos dejan el recorrido en 21 pasos.

- **Entry `(-3, 0,1, 0)`**, en el centro de la casilla abierta (0, 1).
  Exit `(39, 0,1, 24)`, faro sobre la E. SpawnPoint en la S `(0, 0,1, 0)`.
- Guías (flechas cian con luz cálida): (1,1) ESTE · (5,9) ESTE · (13,7) SUR ·
  (13,9) ESTE. Los atajos no llevan flecha.
- El borde exterior está completo salvo la entrada y la E: no se puede caer.
  Sin checkpoint propio (se conserva CP1). Sin palanca ni rastrillo.

**Desviación del diseño:** el diseño ponía la Entry en el borde oeste
`(-4,5, 0,1, 0)`. El ensamblador coloca la Entry 1,5 m después del final de la
pasarela del Parkour A, así que con −4,5 quedaría un hueco de 1,5 m sobre el
vacío a 4,5 m de altura. Con −3 (igual que el Laberinto 2 del Nivel 3) el
suelo empieza justo donde acaba la pasarela. Las posiciones de `diseno.md`
§7 desde el Laberinto 2 se corrigen 1,5 m al oeste: Maze2 en (95,5, 4,5, 30),
ParkourB en (136, 4,5, 54) y la Meta en (190, 13,5, 54).

**Callejones:** el recuento automático da 5 porque cuenta la casilla de
entrada (0, 1), que solo toca la S. En el nivel ensamblado continúa la
pasarela, así que callejones de verdad hay 4, como en el diseño.

## 4. Pruebas

Verificación headless de `levels/_verify_l4_phase_5.tscn`:
**110 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Mapa:** 11 × 15, S y E, entrada (0,1) abierta, borde exterior completo
  salvo la entrada y la E, los 2 muros bajos en su celda, todas las métricas,
  el recorrido andando sin ningún `=`, el corto saltando los 2, el ahorro de
  8 pasos de cada muro y que cada muro está en un pasillo recto.
- **Guías:** las 4 de los datos coinciden con la S y los cruces del recorrido
  andando, con la dirección del siguiente paso.
- **Prueba aislada:** Player en la entrada abierta sin deriva, en el suelo,
  sin farol; nivel y checkpoint registrados; cielo, niebla y sol.
- **Sección:** Entry en el centro de (0,1) mirando a +X, Exit, SpawnPoint en
  la S, ExitPoint, faro; seto alto de 2,5 m; suelo 45 × 0,5 × 33 con el borde
  oeste en la Entry − 1,5; los 2 muros bajos (posición, 3 × 0,8 × 3, capa 1,
  `mat_hedge_low`, cara superior a 0,8 m); sin palancas ni rastrillos; 4 guías
  con su giro y material; suelo a Y = 0 en las 71 celdas libres; reconstruir
  dos veces no duplica nada.
- **Barrido con la cápsula del jugador:** el recorrido andando está libre; el
  corto, a ras de suelo, choca exactamente con los 2 muros bajos.
- **Con un Player real** (bot con `Input.action_press`):
  - Pegado a W4 y parado, sube de un salto (0,8 m).
  - Cada muro bajo, en los dos sentidos: corre, salta, queda de pie encima y
    baja al otro lado.
  - Recorrido andando S → E en 13 tramos: **25,5 s**, sin subirse a ningún
    muro.
  - Recorrido saltando los 2 muros en 6 tramos: **13,7 s**.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 64 y 88 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 4 | 73, 111 y 271 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_5.tscn --quit-after 30000
```

Para jugarlo: abre `levels/level_4/tests/test_maze_2.tscn` y pulsa **F6**.

## 6. Siguiente fase

Fase 6: **Parkour B — «La Escalera del Viento»** (vacío real, Y 4,5 → 13,5).

- `Level4Data`: tablas del Parkour B (trampolines T2 y T3, elevador, CP2,
  CP3, KillZone local y saltos B1–B8).
- Meta `level_goal_l4` con `next_level = "res://levels/level_5.tscn"` y el
  mensaje «Nivel 5 próximamente».
