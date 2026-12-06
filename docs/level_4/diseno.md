# Nivel 4 — Los Jardines Colgantes

Fecha: 2026-12-05
Estado: propuesta de diseño (equivale a la Fase 1 del Nivel 2).
Visión general: [diseño de los Niveles 3 a 5](../diseno_niveles_3_a_5.md).

## 1. Concepto

Terrazas ajardinadas que suben hacia el cielo de la mañana. Laberintos de setos,
fuentes, pilares de piedra blanca y trampolines de hojas que lanzan al
jugador a la terraza siguiente. **Es el primer nivel vertical:** termina
**13,5 m** por encima de donde empieza.

- **Mecánica nueva 1:** **trampolines** (borde verde lima) que lanzan a 3,84 m
  de altura y permiten subir 3 m.
- **Mecánica nueva 2:** **elevadores** (móviles verticales, borde violeta).
- **Mecánica nueva 3:** **muros bajos** de seto (0,8 m) en los laberintos:
  atajos opcionales para quien salta.
- **Repaso:** lanzadera horizontal.
- **Dificultad:** 6/10. **Tiempo objetivo:** 4–6 min.

```text
Laberinto 1 ──► Parkour A ──► CP1 ──► Laberinto 2 ──► Parkour B ──► META
«El Seto del     «Las Terrazas»        «El Jardín        «La Escalera
 Jardinero»       Y 0 → 4,5 (foso)      Alto» Y 4,5       del Viento» Y 4,5 → 13,5
 3 atajos         trampolín+elevador    2 atajos          CP2, CP3
```

## 2. Ambiente

| Elemento | Valor propuesto |
|---|---|
| Cielo | Azul claro con horizonte crema |
| Sol | Cálido, bajo (mañana), sombras activas |
| Niebla | Muy suave, `fog_density = 0,003` (se ve la altura ganada) |
| Muros de laberinto | `mat_hedge` (seto verde) de 2,5 m |
| Muros bajos | `mat_hedge` más claro, 0,8 m |
| Plataformas | Piedra blanca con bordes de color (código general) |
| Decoración | Fuentes y macetas sin colisión en los rellanos |

## 3. Laberinto 1 — «El Seto del Jardinero»

19 × 13 casillas (**57 × 39 m**). `=` es un muro bajo (bloque de
3 × 0,8 × 3 m) que se puede saltar.

```text
###################
#S      #   #     #
#=##### # # # ### #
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

| Métrica | Valor |
|---|---:|
| Celdas libres (incluye muros bajos) | 111 |
| Bucles andando / saltando muros | 0 / **3** |
| Callejones | 5 |
| Recorrido andando S→E | 39 pasos = 117 m |
| **Recorrido saltando muros** | **27 pasos = 81 m** |

| Muro bajo | Celda | Local | Une | Ahorro |
|---|---|---|---|---:|
| W1 | (1, 2) | (0, 0, 3) | S con el pasillo de la fila 3 | 4 pasos |
| W2 | (5, 8) | (12, 0, 21) | Filas 7 y 9 | 4 pasos |
| W3 | (14, 11) | (39, 0, 30) | Pasillo final hacia la E | 4 pasos |

- El ahorro es acumulado siguiendo el recorrido experto W1 → W2 → W3
  (39 → 35 → 31 → 27). W2 por sí solo no acorta: está en la ruta que abre W1
  (comprobado en la Fase 3).
- Salida `E` / Exit: (18, 11) → `(51, 0,1, 30)`.
- Guías (recorrido andando): (1,1) ESTE · (5,11) ESTE · (17,9) SUR ·
  (17,11) ESTE. Los atajos no llevan flecha: son un premio por observar.
- El muro bajo W1 está pegado al spawn a propósito: enseña la mecánica en el
  primer segundo, sin texto.

## 4. Parkour A — «Las Terrazas» (foso recuperable)

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| Pad | Fija | 4 × 4 | 2,0 | 0,0 | Naranja |
| P1 | Fija | 4 × 4 | 7,5 | 0,0 | **T1** 2 × 2 en X = 8,5 |
| P2 | Pilar | 6 × 4 | 13,5 | **3,0** | Bloque macizo desde el foso (Y −2 → 3) |
| P3 | Pilar | 4 × 4 | 20,5 | 3,0 | Bloque macizo |
| E1 | **Elevador** | 3 × 3 | 25,5 | 3,0 → 4,5 | Violeta + flecha |
| P4 (**CP1**) | Pilar | 4 × 4 | 30,5 | **4,5** | Bloque macizo |
| Pasarela | Fija | 6 × 3 | 35,5 | 4,5 | Naranja |

- **Exit** local en `(38,5, 4,6, 0)`: el Laberinto 2 queda a **Y = 4,5**.
- **Foso** sólido a Y = −2 bajo X ∈ [0, 32,5] con rampa de regreso al Pad.
  Los pilares llegan hasta el foso: desde abajo no hay huecos donde quedarse
  atascado ni forma de trepar.
- Trampolín T1: borde lejano a ras del borde de P1; hueco de 1,0 m hasta P2.
- *Construido en la Fase 4:* el suelo del foso queda a **Y = −2,5** (no −2)
  para que el jugador (1,8 m) quepa bajo Pad y P1 (cara inferior a −0,5).
  Del foso se sale por la rampa (5,5 m, 24,4°) hasta una repisa junto al Pad.
  T1 lanza a 3,73 m medidos (3,84 teóricos); andando aterriza en P2 a 0,4 m
  del borde, corriendo a 2,65 m.

| Elevador | `travel` | `speed` | `pause_time` | Ciclo | Espera máxima |
|---|---|---:|---:|---:|---:|
| E1 | (0, 1,5, 0) | 1,0 | 1,5 | 6,0 s | 6,0 s sobre P3 |

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| A1 | Pad → P1 | 1,5 | 0,0 | 36,7 % |
| A2 | T1 → P2 (**trampolín**) | 1,0 | **+3,0** | Alcance a +3 m: 5,20 m corriendo / 3,47 m andando |
| A3 | P2 → P3 | 2,0 | 0,0 | 48,9 % |
| A4 | P3 → E1 (abajo, en pausa) | 1,5 | 0,0 | 36,7 % |
| A5 | E1 (arriba, en pausa) → P4 | 1,5 | 0,0 | 36,7 % |
| A6 | P4 → Pasarela | 0 | 0,0 | continuo |

## 5. Laberinto 2 — «El Jardín Alto» (Y = 4,5)

15 × 11 casillas (**45 × 33 m**), entrada oeste abierta.

```text
###############
 S    #       #
#=### # ##### #
#     #     # #
# ####### # ###
#       # #   #
####### ##### #
#   #   =     #
# ### ### ### #
#         #   E
###############
```

| Métrica | Valor |
|---|---:|
| Celdas libres | 73 |
| Bucles andando / saltando | 0 / **2** |
| Callejones | 4 |
| Recorrido andando | 37 pasos = 111 m |
| **Recorrido saltando muros** | **21 pasos = 63 m** |

| Muro bajo | Celda | Local | Ahorro |
|---|---|---|---:|
| W4 | (1, 2) | (0, 0, 3) | 8 pasos |
| W5 | (8, 7) | (21, 0, 18) | 8 pasos |

- Entry: borde oeste `(-4,5, 0,1, 0)`. Exit: (14, 9) → `(39, 0,1, 24)`.
  *Construido en la Fase 5:* la Entry va en el **centro de la casilla abierta
  (0, 1), `(-3, 0,1, 0)`**, como en el Laberinto 2 del Nivel 3: el ensamblador
  la pone 1,5 m después del final de la pasarela, así que el suelo empieza
  justo donde acaba la pasarela. Con −4,5 quedaría un hueco de 1,5 m sobre el
  vacío. Por eso las posiciones de §7 desde el Laberinto 2 se corren 1,5 m al
  oeste.
- *Medido en la Fase 5:* el recuento automático da 5 callejones: el quinto es
  la casilla de entrada (0, 1), que en el nivel continúa la pasarela.
- Guías: (1,1) ESTE · (5,9) ESTE · (13,7) SUR · (13,9) ESTE.
- El suelo del laberinto está a 4,5 m sobre el vacío: los muros exteriores son
  completos, así que no se puede caer. Sin checkpoint propio (se conserva CP1).

## 6. Parkour B — «La Escalera del Viento» (vacío real)

Coordenadas locales (Y = 0 equivale a Y = 4,5 en el mundo).

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| PlataformaCP2 (**CP2**) | Fija | 4 × 4 | 2,0 | 0,0 | Naranja |
| J1 | Fija | 4 × 4 | 8,0 | 0,0 | **T2** en X = 9,0 |
| J2 | Fija | 6 × 4 | 14,0 | **3,0** | Llegada del trampolín |
| M7 | Móvil, lanzadera X | 3 × 3 | 20,5 (inicio) | 3,0 | Violeta |
| Isla (**CP3**) | Fija | 5 × 5 | 30,5 | 3,5 | Naranja |
| E2 | **Elevador** | 3 × 3 | 36,0 | 3,5 → 5,5 | Violeta + flecha |
| J3 | Fija | 4 × 4 | 41,0 | 5,5 | **T3** en X = 42,0 |
| J4 | Fija | 6 × 4 | 47,0 | **8,5** | Llegada del trampolín |
| META | Fija | 4 × 4 | 54,0 | **9,0** | **Dorado** |

| Móvil | `travel` | `speed` | `pause_time` | `phase` | Deriva | Espera / ciclo |
|---|---|---:|---:|---:|---:|---:|
| M7 | (4, 0, 0) | 2,0 | 0,8 | 0,0 | 1,36 m | 2,8 s entre extremos |
| E2 | (0, 2, 0) | 1,0 | 1,5 | 0,0 | — | ciclo 7,0 s |

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| B1 | CP2 → J1 | 2,0 | 0,0 | 48,9 % |
| B2 | T2 → J2 (**trampolín**) | 1,0 | +3,0 | 5,20 / 3,47 m |
| B3 | J2 → M7 (pausa cercana) | 2,0 | 0,0 | 48,9 % |
| B4 | M7 (pausa lejana) → Isla | 2,0 | +0,5 | 54,9 % del alcance con subida |
| B5 | Isla → E2 (abajo) | 1,5 | 0,0 | 36,7 % |
| B6 | E2 (arriba) → J3 | 1,5 | 0,0 | 36,7 % |
| B7 | T3 → J4 (**trampolín**) | 1,0 | +3,0 | 5,20 / 3,47 m |
| B8 | J4 → META | 2,0 | +0,5 | 54,9 % |

- Las llegadas de trampolín (J2, J4) tienen 6 m de fondo: el peor lanzamiento
  aterriza a 4,2 m del borde. *Medido en la Fase 2:* el más profundo aterriza
  a 2,70 m, porque desde el borde lejano la cápsula roza la cara del pilar al
  subir ([fase_2_prefabs.md](fase_2_prefabs.md) §5). Se mantienen los 6 m.
- Se espera al elevador sobre la Isla (fija, con CP3).
- **KillZone local** a Y = −6 local. Caer desde J4 (8,5 m) tarda ~1,6 s.
- **Meta** en `(54, 9,0, 0)` local: `Level2Goal` con
  `next_level = "res://levels/level_5.tscn"` y
  `message = "Nivel 5 próximamente"`.
- *Construido en la Fase 6:* prefab `level_goal_l4.tscn` y **Exit** local en
  `(56, 9,1, 0)`, al final de la META. KillZone con el centro a Y = −6 (cara
  superior a −5). Medido con el bot: corriendo desde el borde de J2, la
  carrerilla y el vuelo (~0,9 s) superan la pausa de 0,8 s de M7, así que se
  aterriza con M7 ya alejándose despacio; no da problemas.

## 7. Ensamblado (posiciones resultantes)

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Maze1 | (0, 0, 0) | (51, 0,1, 30) |
| ParkourA | (52,5, 0, 30) | (91, 4,6, 30) |
| Maze2 | (95,5, 4,5, 30) | (134,5, 4,6, 54) |
| ParkourB | (136, 4,5, 54) | — |

| Checkpoint | Mundo |
|---|---|
| Spawn | (0, 0,1, 0) |
| CP1 | (83, 4,5, 30) |
| CP2 | (138, 4,5, 54) |
| CP3 | (166,5, 8,0, 54) |
| Meta | (190, 13,5, 54) |

Perfil de altura: Maze1 0 → Parkour A 0 → 3 → 4,5 → Maze2 4,5 →
Parkour B 4,5 → 7,5 → 8 → 10 → 13 → **13,5**.

## 8. Archivos

### Nuevos
- `levels/level_4.tscn`, `levels/level_4/*.tscn` y sus pruebas.
- `scripts/levels/level_4_data.gd`, `scripts/levels/level_4.gd`.
- `scripts/world/jump_pad.gd` + `prefabs/world/jump_pad.tscn`.
- Materiales `mat_hedge`, `mat_hedge_low`, `mat_stone_white`, `mat_edge_lime`.
- Audio: `jump_pad.wav`, `elevator_loop.wav`.

### Modificados de forma aditiva
- `player.gd`: método `launch(vertical_velocity)`.
- `parkour_section.gd`: `jump_pad_table` y `jump_pad_scene`.
- `maze_features.gd`: símbolo `=` (muro bajo).

## 9. Criterios de aceptación

*Comprobados en la Fase 8 sobre el nivel ensamblado
([fase_8_checklist.md](fase_8_checklist.md)).*

- [x] Saltos normales ≤ 49 % del alcance en llano y subidas ≤ 0,6 m.
- [x] Cada trampolín deja al jugador sobre su plataforma corriendo y andando;
      desde parado vuelve a caer en el trampolín y se relanza.
- [x] Ningún salto pulsado tras el lanzamiento recorta la altura.
- [x] Los elevadores se toman y se dejan en pausa; nunca hay que esperar sobre
      una plataforma móvil o frágil.
- [x] Los laberintos se resuelven sin saltar muros bajos; saltándolos el
      recorrido baja de 117 a 81 m y de 111 a 63 m.
- [x] Caer en Parkour A no penaliza; en Parkour B reaparece en CP2/CP3.
- [x] La meta del Nivel 3 carga el Nivel 4.
