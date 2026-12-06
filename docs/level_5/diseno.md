# Nivel 5 — La Ciudadela del Eclipse

Fecha: 2026-12-05
Estado: propuesta de diseño (equivale a la Fase 1 del Nivel 2).
Visión general: [diseño de los Niveles 3 a 5](../diseno_niveles_3_a_5.md).

## 1. Concepto

El nivel final. Una ciudadela de obsidiana con remates dorados bajo un eclipse:
cielo violeta oscuro, un anillo de luz en lo alto y la cumbre iluminada como
destino. Combina todo lo aprendido y añade **peligros que mueven el ritmo**.

- **Mecánicas nuevas:** **péndulos**, **barredoras** y **trampas de pinchos**
  (rojo = peligro). Tocar un peligro reaparece en el último checkpoint.
- **Repaso:** palanca y rastrillo, muros bajos, frágiles, móvil, elevador y
  trampolines.
- **Dificultad:** 7,5/10. **Tiempo objetivo:** 7–10 min.
- **Seis checkpoints**: todo tramo con peligro empieza con uno.

```text
Laberinto 1 ──► Parkour A ──────► Laberinto 2 ──► Parkour B ─────────────► CUMBRE
«La Cripta       «Las Murallas»    «El Patio de    «La Escalera del Eclipse»
 Sellada»        CP1, CP2          los Pinchos»    CP4, CP5, CP6
 palanca+atajos  Y 0 → 3,5         CP3, Y 3,5      Y 3,5 → 9,5
```

## 2. Ambiente

| Elemento | Valor propuesto |
|---|---|
| Cielo | Violeta muy oscuro; anillo de eclipse emisivo como decoración lejana |
| Luz direccional | Blanca fría y tenue (energía 0,35), sombras activas |
| Luz ambiental | Violeta, energía 0,25 |
| Niebla | Violeta, `fog_density = 0,008` |
| Muros | `mat_obsidian` con remate dorado |
| Peligros | `mat_hazard` rojo emisivo: se leen desde lejos |
| Cumbre | Columna de luz dorada visible desde todo el nivel |

## 3. Laberinto 1 — «La Cripta Sellada»

21 × 13 casillas (**63 × 39 m**). Palanca, rastrillo y dos muros bajos.

```text
#####################
#S#       #     #   #
# # ### # # ### # # #
# #   # # # # #   # #
# ##### # # # ##### #
#       # #     # # #
#=####### ##### # # #
#       # #   #   # #
# ##### # # # ##### #
#   #L  = # # #   # #
# # ##### #D# # # # #
# #         #   #   E
#####################
```

| Métrica | Valor |
|---|---:|
| Celdas libres | 122 |
| Bucles andando / saltando | 0 / 2 |
| Callejones | 5 |
| Camino S→E con el rastrillo abierto | 49 pasos = 147 m |
| **Recorrido real S→L→E andando** | **93 pasos = 279 m** |
| **Recorrido real saltando muros** | **45 pasos = 135 m** |
| Palanca a 22 casillas (66 m) del camino principal | Sí |
| E alcanzable sin la palanca, aun saltando muros | **No** |

| Elemento | Celda | Local |
|---|---|---|
| Spawn | (1, 1) | (0, 0,1, 0) |
| Palanca `L` | (5, 9) | (12, 0, 24) |
| Muro bajo W1 | (8, 9) | (21, 0, 24) — salida rápida de la sala de la palanca (ahorra 36 pasos) |
| Muro bajo W2 | (1, 6) | (0, 0, 15) — atajo de la columna oeste (ahorra 12 pasos) |
| Rastrillo `D` | (11, 10) | (30, 0, 27) — bloquea el pasillo norte-sur |
| Salida `E` / Exit | (20, 11) | (57, 0,1, 30) |

Guías (fase 1 cian hacia la palanca, fase 2 dorada hacia la salida):
(1,1) SUR · (7,1) ESTE · (9,11) OESTE · (1,9) NORTE y luego ESTE ·
(9,11) ESTE · (19,11) ESTE. *(Fase 3: se añade (1,9) ESTE en la fase 2 para
cubrir también ese cruce a la vuelta.)*

- Es el laberinto más largo del juego **si no se observa**. W1 está junto a la
  palanca: quien lo ve vuelve en la mitad de tiempo.
- Sin peligros: el respawn en el spawn no castiga.

## 4. Parkour A — «Las Murallas» (vacío real)

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| PlataformaCP1 (**CP1**) | Fija | 4 × 4 | 2,0 | 0,0 | Naranja |
| P1 | Fija | 3 × 3 | 8,0 | 0,0 | |
| P2 | Fija | 6 × 6 | 14,5 | 0,0 | **Barredora** en el centro |
| C1 | **Frágil** | 3 × 3 | 21,0 | 0,0 | Cian |
| C2 | **Frágil** | 3 × 3 | 26,0 | 0,0 | Cian |
| P3 | Fija | 4 × 4 | 31,5 | 0,5 | **T1** en X = 32,5 |
| Bastión | Fija | 10 × 4 | 39,5 | **3,5** | **Péndulo** en X = 40,0; **CP2** en X = 43,0 |
| Pasarela | Fija | 6 × 3 | 47,5 | 3,5 | |

- **Exit** local en `(50,5, 3,6, 0)`: el Laberinto 2 queda a **Y = 3,5**.
- **KillZone local** a Y = −6. Sin foso: en el nivel final las caídas cuestan
  un respawn, pero CP1 está al principio de la sección.
- La barredora de P2 (brazo 3,2 m, 75°/s) obliga a saltarla una vez: el brazo
  alcanza los bordes de la plataforma (3,0 m); solo las esquinas quedan fuera.
- El péndulo oscila **a lo ancho** (eje Z) a 5,5 m del suelo del Bastión. El
  peor aterrizaje del trampolín llega a X = 38,7 y la franja de peligro
  empieza en 39,45: aterrizar nunca coincide con el péndulo.

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| A1 | CP1 → P1 | **2,5** | 0,0 | **61,1 %** (igual que el máximo del Nivel 1) |
| A2 | P1 → P2 | 2,0 | 0,0 | 48,9 % |
| A3 | P2 → C1 | 2,0 | 0,0 | 48,9 % |
| A4 | C1 → C2 | 2,0 | 0,0 | 48,9 % |
| A5 | C2 → P3 | 2,0 | +0,5 | 54,9 % del alcance con subida |
| A6 | T1 → Bastión (**trampolín**) | 1,0 | +3,0 | 5,20 / 3,47 m |
| A7 | Bastión → Pasarela | 0 | 0,0 | continuo |

## 5. Laberinto 2 — «El Patio de los Pinchos» (Y = 3,5)

15 × 11 casillas (**45 × 33 m**), entrada oeste abierta. `X` = trampa de
pinchos.

*Ajuste tras la prueba manual (2026-12-06):* el atajo de W3 era demasiado
fácil (bajar todo a la derecha, saltar W3 y salir sin pasar ningún pincho), así
que un muro en **(8, 9)** lo cierra: solo queda el camino largo. Los pinchos
pasan a un ciclo de **2,0 s** para que suban y bajen casi sin parar. Detalle en
[fase_8_checklist.md](fase_8_checklist.md) §10.

```text
###############
 S#   #       #
# # ### ##### #
# #     #  X  #
# ####### ### #
# #  X    # # #
# # ####### # #
#   =     #   #
##### # ### ###
#     # #     E
###############
```

| Métrica | Valor |
|---|---:|
| Celdas libres | ~~72~~ 71 |
| Bucles andando / saltando | 0 / ~~1~~ 0 |
| Callejones | ~~4~~ 6 |
| **Único recorrido (cruza los 2 pinchos)** | **33 pasos = 99 m** |
| ~~Recorrido saltando el muro bajo (evita los pinchos)~~ | ~~21 pasos = 63 m~~ — cerrado por el muro de (8, 9) |

| Elemento | Celda | Local |
|---|---|---|
| Entrada / Entry | (0, 1) | ~~borde oeste `(-4,5, 0,1, 0)`~~ centro de la casilla `(-3, 0,1, 0)` *(Fase 5: el ensamblador ya deja 1,5 m tras el Exit anterior)* |
| **CP3** | (0, 1) | `(-3, 0, 0)`, en la casilla de entrada |
| Pinchos X1 | (5, 5) | (12, 0, 12) |
| Pinchos X2 | (11, 3) | (30, 0, 6) |
| Muro bajo W3 | (4, 7) | (9, 0, 18) |
| Muro que cierra el atajo | (8, 9) | (21, 0, 24) |
| Salida `E` / Exit | (14, 9) | (39, 0,1, 24) |

- Guías: (1,1) SUR · (13,3) SUR · (11,7) SUR · (11,9) ESTE.
- Pinchos: ~~aviso 0,4 s, arriba 1,0 s, abajo 1,6 s; X1 y X2 desfasados
  1,3 s~~ → abajo **1,0 s**, aviso **0,3 s**, arriba **0,7 s** (ciclo de
  2,0 s); X1 y X2 desfasados **1,0 s** (medio ciclo: nunca están arriba a la
  vez). Los tiempos están en `Level5Data` (`maze_2_spike_timing()`); la escena
  `spike_trap.tscn` conserva sus valores (3,0 s).
- **CP3** es necesario: sin él, un pincho devolvería al jugador al Bastión.
- ~~El muro bajo W3 es el atajo «experto»: evita los dos pinchos.~~ W3 sigue
  ahí, pero pasado W3 solo hay un callejón: para salir hay que volver a
  saltarlo.

## 6. Parkour B — «La Escalera del Eclipse» (vacío real)

Coordenadas locales (Y = 0 equivale a Y = 3,5 en el mundo).

| Nodo | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| PlataformaCP4 (**CP4**) | Fija | 4 × 4 | 2,0 | 0,0 | |
| M8 | Móvil, lanzadera X | 3 × 3 | 7,5 (inicio) | 0,0 | Violeta |
| J1 | Fija | 4 × 4 | 17,0 | 0,5 | |
| J2 | Fija | 6 × 6 | 24,0 | 0,5 | **Barredora** en el centro |
| Rellano | Fija | 3 × 3 | 30,5 | 0,5 | Espera segura del elevador |
| E3 | **Elevador** | 3 × 3 | 35,0 | 0,5 → 3,0 | Violeta + flecha |
| Isla (**CP5**) | Fija | 5 × 5 | 40,5 | 3,0 | |
| C3 | **Frágil** | 3 × 3 | 46,5 | 3,0 | |
| C4 | **Frágil** | 3 × 3 | 51,5 | 3,0 | |
| C5 | **Frágil** | 3 × 3 | 57,0 | 3,0 | |
| J3 | Fija | 4 × 4 | 62,5 | 3,0 | **T2** en X = 63,5 |
| Puerta del Eclipse | Fija | 14 × 4 | 72,5 | **6,0** | **CP6** en X = 67,0; péndulos en X = 72,0 y 76,0 |
| CUMBRE | Fija | 6 × 6 | 84,5 | 6,0 | **Dorado**, meta final |

| Móvil | `travel` | `speed` | `pause_time` | Deriva | Espera / ciclo |
|---|---|---:|---:|---:|---:|
| M8 | (4, 0, 0) | 2,0 | 0,75 | 1,36 m | 2,75 s entre extremos |
| E3 | (0, 2,5, 0) | 1,25 | 1,2 | — | ciclo 6,4 s |

Péndulos de la Puerta: periodo 2,4 s, desfase 0,25 (0,6 s) entre ellos.

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| B1 | CP4 → M8 (pausa) | 2,0 | 0,0 | 48,9 % |
| B2 | M8 (pausa) → J1 | 2,0 | +0,5 | 54,9 % |
| B3 | J1 → J2 | 2,0 | 0,0 | 48,9 % |
| B4 | J2 → Rellano | 2,0 | 0,0 | 48,9 % |
| B5 | Rellano → E3 (abajo) | 1,5 | 0,0 | 36,7 % |
| B6 | E3 (arriba) → Isla | 1,5 | 0,0 | 36,7 % |
| B7 | Isla → C3 | 2,0 | 0,0 | 48,9 % |
| B8 | C3 → C4 | 2,0 | 0,0 | 48,9 % |
| B9 | C4 → C5 | **2,5** | 0,0 | **61,1 %** — el salto más exigente del juego (desde frágil, hay que ir corriendo) |
| B10 | C5 → J3 | 2,0 | 0,0 | 48,9 % |
| B11 | T2 → Puerta (**trampolín**) | 1,0 | +3,0 | 5,20 / 3,47 m |
| B12 | Puerta → CUMBRE | 2,0 | 0,0 | 48,9 % |

- Se espera al elevador en el **Rellano**, no junto a la barredora.
- Tres frágiles seguidas (C3–C5): el máximo permitido.
- **KillZone local** a Y = −6 local.
- **Meta final** en `(84,5, 6,0, 0)` local (ver sección 8).
- *Fase 6:* la Puerta es un bloque **macizo** desde Y = 0 (como el Bastión) y
  las móviles usan la obsidiana de la sección con su borde violeta
  ([fase_6_parkour_b.md](fase_6_parkour_b.md)).

## 7. Ensamblado (posiciones resultantes)

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Maze1 | (0, 0, 0) | (57, 0,1, 30) |
| ParkourA | (58,5, 0, 30) | (109, 3,6, 30) |
| Maze2 | (115, 3,5, 30) | (154, 3,6, 54) |
| ParkourB | (155,5, 3,5, 54) | — |

| Checkpoint | Mundo | Protege |
|---|---|---|
| Spawn | (0, 0,1, 0) | Laberinto 1 |
| CP1 | (60,5, 0, 30) | Saltos, barredora y frágiles de Parkour A |
| CP2 | (101,5, 3,5, 30) | Tras el péndulo del Bastión |
| CP3 | (112, 3,5, 30) | Pinchos del Laberinto 2 |
| CP4 | (157,5, 3,5, 54) | Móvil, barredora y elevador |
| CP5 | (196, 6,5, 54) | Frágiles y trampolín |
| CP6 | (222,5, 9,5, 54) | Péndulos de la Puerta del Eclipse |
| Meta | (240, 9,5, 54) | — |

*Fase 7:* con la Entry del Laberinto 2 en el centro de su casilla (Fase 5),
el Laberinto 2 queda en X = 113,5 y el Parkour B en X = 154, 1,5 m antes que
en esta tabla. Así, CP3 queda en 110,5, CP4 en 156, CP5 en 194,5, CP6 en 221
y la meta en 238,5. Las alturas no cambian
([fase_7_ensamblado.md](fase_7_ensamblado.md)).

Perfil de altura: 0 → 0,5 → 3,5 (Bastión) → 3,5 (Laberinto 2) → 4 → 6,5
(Isla) → **9,5** (Cumbre).

## 8. Final del juego

No existe menú principal, así que el final se resuelve con lo que ya hay:

- `scripts/world/final_goal.gd` (hereda de `Level2Goal`): reproduce
  `victory_chime.wav`, muestra «¡Has completado los 5 niveles!» con
  `GameManager.show_message(..., 6.0)` y, tras 6 s, llama a
  `GameManager.finish_level("res://levels/level_1.tscn")`.
- La UI de mensajes vive en el autoload, así que el texto sigue visible
  durante el cambio de escena.
- Columna de luz dorada sobre la Cumbre y partículas al tocar la meta.
- Si más adelante se crea un menú, solo hay que cambiar `next_level`.
- *Construido en la Fase 2:* el mensaje dura **8 s** (no 6) para que siga en
  pantalla al cargar el Nivel 1; la vuelta sigue siendo a los 6 s. La columna
  de luz mide 40 m y usa un material nuevo, `mat_goal_column`
  ([fase_2_prefabs.md](fase_2_prefabs.md)).

## 9. Archivos

### Nuevos
- `levels/level_5.tscn`, `levels/level_5/*.tscn` y sus pruebas.
- `scripts/levels/level_5_data.gd`, `scripts/levels/level_5.gd`.
- `scripts/world/hazard.gd` (base) y `pendulum`, `sweeper`, `spike_trap`
  (script + prefab).
- `scripts/world/final_goal.gd` + `prefabs/world/level_goal_final.tscn`.
- Materiales `mat_obsidian`, `mat_hazard`.
- Audio: `hazard_hit.wav`, `pendulum_whoosh.wav`, `spikes.wav`.

### Modificados de forma aditiva
- `parkour_section.gd`: `hazard_table` (tipo, posición, parámetros).
- `maze_features.gd`: símbolo `X` (pinchos) y checkpoints de laberinto por tabla.

## 10. Criterios de aceptación

*Comprobados en la Fase 8 sobre el nivel ensamblado
([fase_8_checklist.md](fase_8_checklist.md)).*

- [x] Ningún salto obligatorio supera el 61,1 % ni sube más de 0,6 m sin
      trampolín.
- [x] Cada peligro tiene una ventana segura ≥ 0,9 s y su hitbox no alcanza
      ningún checkpoint ni zona de aterrizaje.
- [x] Tocar un peligro reaparece en el checkpoint de ese tramo (CP1–CP6) y
      restaura las frágiles; el segundo de invulnerabilidad evita golpes
      dobles.
- [x] La palanca es obligatoria aun saltando muros bajos.
- [x] ~~El Laberinto 2 se puede cruzar andando (pasando los pinchos) o
      saltando el muro bajo (evitándolos).~~ *Ajustado tras la prueba
      manual:* el Laberinto 2 solo se cruza por el camino largo, pasando los
      dos pinchos; el muro de (8, 9) cierra el atajo de W3.
- [x] La meta del Nivel 4 carga el Nivel 5; la Cumbre muestra el mensaje final
      y vuelve al Nivel 1.
