# Nivel 3 — Las Minas de Cuarzo

Fecha: 2026-12-05
Estado: propuesta de diseño (equivale a la Fase 1 del Nivel 2).
Visión general: [diseño de los Niveles 3 a 5](../diseno_niveles_3_a_5.md).

## 1. Concepto

Una mina abandonada bajo tierra, de noche. Muros de roca oscura, vetas de
cristal que brillan en cian y violeta, y un puente de cuarzo que se quiebra al
pisarlo.

- **Mecánica nueva 1:** plataformas **frágiles** (borde cian) que caen 0,7 s
  después de pisarlas y vuelven a los 3 s.
- **Mecánica nueva 2:** **palanca y rastrillo** en los laberintos: la salida
  está cerrada hasta encontrar la palanca, escondida en un callejón.
- **Repaso:** plataformas móviles del Nivel 2 (una lanzadera y una lateral).
- **Dificultad:** 5/10. **Tiempo objetivo:** 4–6 min.

```text
Laberinto 1 ──► Parkour A ──► CP1 ──► Laberinto 2 ──► Parkour B ──► META
«Galería de       «Puente de           «Vetas            «La Grieta
 las Vagonetas»    Cuarzo» (foso)       Profundas»        Azul» (vacío)
 palanca 1                              palanca 2         CP2, CP3
```

## 2. Ambiente

| Elemento | Valor propuesto |
|---|---|
| Cielo | Negro azulado, sin sol visible |
| Luz direccional | Luna fría, energía 0,25, sombras activas |
| Luz ambiental | Azul oscuro, energía 0,15 |
| Niebla | Azul, `fog_density = 0,02` (más densa que el Nivel 2) |
| Farol del jugador | `OmniLight3D` cálida, rango 7 m, añadida por `level_3.gd` como hija del Player (no se toca `player.tscn`) |
| Muros | `mat_rock_dark` |
| Cristales | `mat_crystal` emisivo; decoración sin colisión en muros y techos |
| Guías | Flechas de cristal cian (fase 1) y doradas (fase 2) |

## 3. Laberinto 1 — «La Galería de las Vagonetas»

19 × 13 casillas de 3 m (**57 × 39 m**), muros de 2,5 m.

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
| Celdas libres | 108 |
| Bucles | 0 |
| Callejones | 7 |
| Camino S→E con el rastrillo abierto | 43 pasos = 129 m |
| **Recorrido real S→L→E** | **67 pasos = 201 m** |
| Palanca a 12 casillas (36 m) del camino principal | Sí |
| E alcanzable sin activar la palanca | **No** (validado) |

Coordenadas locales (S = origen):

| Elemento | Celda | Local |
|---|---|---|
| Spawn | (1, 1) | (0, 0,1, 0) |
| Palanca `L` | (3, 7) | (6, 0, 18) |
| Rastrillo `D` | (10, 9) | (27, 0, 24) — bloquea el pasillo este-oeste |
| Salida `E` / Exit | (18, 11) | (51, 0,1, 30) |

Guías (fase 1 = antes de la palanca, fase 2 = después):

| Celda | Fase 1 (cian) | Fase 2 (dorada) |
|---|---|---|
| (1, 1) S | SUR | — |
| (3, 11) | OESTE (hacia la palanca) | ESTE |
| (13, 11) | — | ESTE |
| (17, 7) | — | SUR |

- El jugador encuentra primero el rastrillo cerrado (luz ámbar). El haz cian de
  la palanca, visible por encima de los muros, señala dónde buscar.
- Faro sobre la casilla E, como en los niveles anteriores.

## 4. Parkour A — «El Puente de Cuarzo» (foso recuperable)

Coordenadas locales: Entry en X = 0, línea central Z = 0, cara superior en
Y = 0 (centro de las plataformas en Y = −0,25, grosor 0,5).

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Borde |
|---|---|---|---:|---:|---|
| Pad | Fija | 4 × 4 | 2,0 | 0,0 | Naranja |
| C1 | **Frágil** | 3 × 3 | 7,0 | 0,0 | Cian |
| C2 | **Frágil** | 3 × 3 | 11,5 | 0,0 | Cian |
| P2 | Fija | 4 × 4 | 17,0 | 0,0 | Naranja |
| C3 | **Frágil** | 3 × 3 | 22,5 | 0,0 | Cian |
| C4 | **Frágil** | 3 × 3 | 27,5 | 0,0 | Cian |
| P3 (**CP1**) | Fija | 4 × 4 | 33,0 | 0,0 | Naranja |
| Pasarela | Fija | 6 × 3 | 38,0 | 0,0 | Naranja |

- **Exit** local en `(41, 0,1, 0)`.
- **Foso** sólido a Y = −2,5 bajo X ∈ [0, 35], con paredes de contención.
  A 2,5 m el jugador (1,8 m) cabe bajo las plataformas, así que una frágil que
  se restaura nunca lo atrapa. *(Revisado en la Fase 4: el foso a −2 m del
  Nivel 2 no deja sitio bajo las plataformas.)*
- **Rampa de regreso** dentro del foso: sube hacia el oeste desde
  `(9,5, −2,5, 3,5)` hasta el borde este de la repisa del Pad (run 5,5 m,
  rise 2,5 m, 24,4°). La repisa mide 4 × 3 m, al sur del Pad.
- Sin KillZone de muerte; solo seguridad a Y = −15.
- Enseñanza: C1 y C2 con huecos cortos (1,5 m) y P2 fija entre parejas para
  respirar. Nunca hay más de 2 frágiles seguidas.

| # | Salto | Hueco | Desnivel | % alcance llano | % alcance real |
|---|---|---:|---:|---:|---:|
| A1 | Pad → C1 | 1,5 | 0,0 | 36,7 % | 36,7 % |
| A2 | C1 → C2 | 1,5 | 0,0 | 36,7 % | 36,7 % |
| A3 | C2 → P2 | 2,0 | 0,0 | 48,9 % | 48,9 % |
| A4 | P2 → C3 | 2,0 | 0,0 | 48,9 % | 48,9 % |
| A5 | C3 → C4 | 2,0 | 0,0 | 48,9 % | 48,9 % |
| A6 | C4 → P3 | 2,0 | 0,0 | 48,9 % | 48,9 % |
| A7 | P3 → Pasarela | 0 | 0,0 | continuo | — |

## 5. Laberinto 2 — «Las Vetas Profundas»

13 × 9 casillas (**39 × 27 m**). La segunda línea empieza con un espacio: es
la entrada oeste abierta y debe conservarse.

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
| Celdas libres | 49 |
| Bucles | 0 |
| Callejones | 6 |
| Camino S→E con el rastrillo abierto | 21 pasos = 63 m |
| **Recorrido real S→L→E** | **29 pasos = 87 m** |
| E alcanzable sin la palanca | **No** |

| Elemento | Celda | Local |
|---|---|---|
| Entrada abierta / Entry | (0, 1) | centro de la casilla `(-3, 0,1, 0)` *(revisado en la Fase 5: con el desfase de 1,5 m del ensamblador, así el borde oeste del suelo coincide con el final de la pasarela)* |
| Spawn de prueba | (1, 1) | (0, 0,1, 0) |
| Palanca `L` | (1, 5) | (0, 0, 12) |
| Rastrillo `D` | (6, 7) | (15, 0, 18) — bloquea el pasillo este-oeste |
| Salida `E` / Exit | (12, 7) | (33, 0,1, 18) |

Guías: (1,1) SUR · (3,7) OESTE en fase 1 y ESTE en fase 2 · (11,5) SUR ·
(11,7) ESTE.

Sin checkpoint propio: se conserva CP1.

## 6. Parkour B — «La Grieta Azul» (vacío real)

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Borde |
|---|---|---|---:|---:|---|
| PlataformaCP2 (**CP2**) | Fija | 4 × 4 | 2,0 | 0,0 | Naranja |
| M5 | Móvil, lanzadera X | 3 × 3 | 7,5 (inicio) | 0,0 | Violeta |
| C5 | **Frágil** | 3 × 3 | 16,5 | 0,0 | Cian |
| J1 | Fija | 3 × 3 | 21,5 | 0,5 | Naranja |
| Isla (**CP3**) | Fija | 5 × 5 | 27,5 | 1,0 | Naranja |
| M6 | Móvil, lateral Z | 3 × 4 | 33,5 | 1,0 | Violeta |
| J2 | Fija | 4 × 4 | 39,0 | 1,0 | Naranja |
| C6 | **Frágil** | 3 × 3 | 44,5 | 1,0 | Cian |
| C7 | **Frágil** | 3 × 3 | 49,5 | 1,0 | Cian |
| META | Fija | 4 × 4 | 55,0 | 1,0 | **Dorado** |

| Móvil | `travel` | `speed` | `pause_time` | `phase` | `centered` | Deriva | Espera entre extremos |
|---|---|---:|---:|---:|---|---:|---:|
| M5 | (4, 0, 0) | 2,0 | 0,8 | 0,0 | false | 1,36 m | 2,8 s |
| M6 | (0, 0, 4) | 1,5 | 0,8 | 0,5 | true | 1,02 m | 3,47 s |

`smooth = false` en ambas. La pausa (0,8 s) supera el tiempo de salto (0,68 s).

| # | Salto | Hueco | Desnivel | % alcance llano | Alcance real | % alcance real |
|---|---|---:|---:|---:|---:|---:|
| B1 | CP2 → M5 (pausa cercana) | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B2 | M5 (pausa lejana) → C5 | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B3 | C5 → J1 | 2,0 | +0,5 | 48,9 % | 3,64 | 54,9 % |
| B4 | J1 → Isla | 2,0 | +0,5 | 48,9 % | 3,64 | 54,9 % |
| B5 | Isla → M6 (pausa) | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B6 | M6 (pausa) → J2 | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B7 | J2 → C6 | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B8 | C6 → C7 | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |
| B9 | C7 → META | 2,0 | 0,0 | 48,9 % | 4,09 | 48,9 % |

- De móvil a frágil sí (B2); **de frágil a móvil nunca**.
- B3 es el salto más exigente: sale de una frágil y sube 0,5 m (margen 1,64 m).
- La lateral M6 llega a J2, que es 4 × 4 (regla del Nivel 2: destino ≥ 4 × 4).
- **KillZone local** a Y = −6 (cara superior −5). Respawn en CP2 o CP3.
- **Meta** en `(55, 1,0, 0)`: `Level2Goal` con
  `next_level = "res://levels/level_4.tscn"` y
  `message = "Nivel 4 próximamente"`.

## 7. Ensamblado (posiciones resultantes)

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Maze1 | (0, 0, 0) | (51, 0,1, 30) |
| ParkourA | (52,5, 0, 30) | (93,5, 0,1, 30) |
| Maze2 | (98, 0, 30) | (131, 0,1, 48) |
| ParkourB | (132,5, 0, 48) | — |

| Checkpoint | Mundo |
|---|---|
| Spawn | (0, 0,1, 0) |
| CP1 | (85,5, 0, 30) |
| CP2 | (134,5, 0, 48) |
| CP3 | (160, 1,0, 48) |
| Meta | (187,5, 1,0, 48) |

- Altura: todo a Y = 0 salvo el final del Parkour B (+0,5 y +1,0).
- KillZone global a Y = −30 calculada desde los marcadores, como en el Nivel 2.

## 8. Archivos

### Nuevos
- `levels/level_3.tscn` y `levels/level_3/{maze_1, parkour_a, maze_2, parkour_b}.tscn`
  con sus pruebas en `levels/level_3/tests/`.
- `scripts/levels/level_3_data.gd`, `scripts/levels/level_3.gd`
  (sobre `level_runner.gd`), `scripts/levels/maze_features.gd`.
- `crumbling_platform`, `lever`, `gate` (script + prefab).
- Materiales `mat_rock_dark`, `mat_crystal`, `mat_edge_cyan`, `mat_lever`.
- Audio: `crumble.wav`, `lever.wav`, `gate_open.wav` (cortos, sintetizados).

### Modificados de forma aditiva
- `parkour_section.gd`: `crumbling_table` y `crumbling_platform_scene`.
- `level_2_goal.gd`: **sin cambios**; la meta del Nivel 2 ya apunta a
  `level_3.tscn`.

## 9. Criterios de aceptación

Todos cumplidos el 2026-12-06; evidencia en
[fase_8_checklist.md](fase_8_checklist.md).

- [x] Saltos obligatorios ≤ 49 % del alcance en llano y subidas ≤ 0,6 m.
- [x] Ninguna frágil precede a una móvil; ningún checkpoint sobre frágil.
- [x] Toda frágil se cruza andando antes de que caiga (0,63 s < 0,7 s).
- [x] Las frágiles se restauran al reaparecer.
- [x] Sin la palanca, la E de cada laberinto es inalcanzable; con ella, el
      rastrillo se abre y queda abierto tras un respawn.
- [x] Caer en Parkour A no penaliza; caer en Parkour B reaparece en CP2/CP3.
- [x] La meta del Nivel 2 carga el Nivel 3 y la del Nivel 3 muestra
      «Nivel 4 próximamente» mientras no exista.
