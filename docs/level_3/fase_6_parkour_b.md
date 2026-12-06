# Nivel 3 — Fase 6: Parkour B («La Grieta Azul»)

Fecha: 2026-12-05
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Construir la última sección del Nivel 3: el «examen» sobre vacío real. Combina
las plataformas móviles del Nivel 2 con las frágiles, sube 1 m en dos saltos
de +0,5 m y termina en la meta. Caer lleva a la KillZone local y se reaparece
en CP2 o CP3, con las frágiles restauradas.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_3/parkour_b.tscn` | Sección jugable: cueva, luna, 4 luces de cristal, `Entry`/`Exit` y KillZone local |
| `prefabs/world/level_goal_l3.tscn` | Meta del Nivel 3: hereda de `level_goal_l2.tscn` con `next_level = "res://levels/level_4.tscn"` y `message = "Nivel 4 próximamente"` |
| `levels/level_3/tests/test_parkour_b.tscn` | Prueba aislada con el Player sobre CP2 |
| `scripts/levels/test_level_3_parkour_b.gd` | Arranque de la prueba (farol y congelado de un paso de física) |
| `scripts/tests/verify_l3_phase_6_parkour_b.gd` + `levels/_verify_l3_phase_6.tscn` | Verificación automática con bot |

### Modificados

| Archivo | Cambio |
|---|---|
| `scripts/levels/level_3_data.gd` | `GOAL_EDGE_MATERIAL`, alturas `B_MID_TOP_Y`/`B_HIGH_TOP_Y` y tablas `parkour_b_platforms/moving_platforms/crumbling/checkpoints/rails/jumps/goals` |
| `scripts/levels/level_3_section.gd` | Caso `parkour_b` (antes solo avisaba) |

`parkour_section.gd`, `level_2_goal.gd` y los prefabs del Nivel 2 **no
cambian**.

## 3. Geometría

Coordenadas locales: Entry en X = 0 (borde oeste de CP2), línea central Z = 0.

| Pieza | Tipo | Tamaño X × Z | X | Superficie | Borde |
|---|---|---|---|---:|---|
| PlataformaCP2 (**CP2**) | Fija | 4 × 4 | [0, 4] | 0,0 | Naranja |
| M5 | Móvil, lanzadera X | 3 × 3 | [6, 9] ↔ [10, 13] | 0,0 | Violeta |
| C5 | **Frágil** | 3 × 3 | [15, 18] | 0,0 | Cian |
| J1 | Fija | 3 × 3 | [20, 23] | 0,5 | Naranja |
| Isla (**CP3**) | Fija | 5 × 5 | [25, 30] | 1,0 | Naranja |
| M6 | Móvil, lateral Z | 3 × 4 | [32, 35], Z ±2 | 1,0 | Violeta |
| J2 | Fija | 4 × 4 | [37, 41] | 1,0 | Naranja |
| C6 | **Frágil** | 3 × 3 | [43, 46] | 1,0 | Cian |
| C7 | **Frágil** | 3 × 3 | [48, 51] | 1,0 | Cian |
| META | Fija | 4 × 4 | [53, 57] | 1,0 | **Dorado** |

| Móvil | `travel` | `speed` | `pause_time` | `phase` | `centered` | Ciclo |
|---|---|---:|---:|---:|---|---:|
| M5 | (4, 0, 0) | 2,0 | 0,8 | 0,0 | false | 5,6 s |
| M6 | (0, 0, 4) | 1,5 | 0,8 | 0,5 | true | 6,93 s |

- **Meta** en `(55, 1, 0)`. **Exit** en `(57, 1,1, 0)`.
- **KillZone local** en `(28,5, −6, 0)`, 90 × 2 × 40 (cara superior a −5).
- Rieles violeta flotantes bajo M5 (Y = −1,5) y M6 (Y = −0,5), con postes de
  1 m que llegan a la cara inferior de cada móvil, como en el Nivel 2.

| # | Salto | Hueco | Desnivel | % alcance llano | Alcance real | % real |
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

Reglas cumplidas: ninguna frágil precede a una móvil; como máximo 2 frágiles
seguidas; saltos desde frágil ≤ 2 m; CP2 y CP3 sobre fijas; la lateral M6
llega a J2 (4 × 4); las pausas (0,8 s) superan el tiempo de salto (0,68 s).

### Cómo se cruza M6

M6 se detiene con su centro en Z = ±2, así que en la pausa cubre Z ∈ [0, 4]
o [−4, 0]. Se salta desde la isla (5 m de ancho) alineado con la pausa, por
ejemplo a Z ≈ +1,5. Una vez encima conviene apartarse del borde y esperar a la
siguiente pausa en el mismo lado para saltar a J2.

## 4. Pruebas

Verificación headless de `levels/_verify_l3_phase_6.tscn`:
**233 comprobaciones, 0 fallos** (estable en ejecuciones repetidas).

- **Datos y reglas:** posiciones, tamaños y alturas de las 10 piezas; móviles;
  huecos y desniveles calculados desde la geometría iguales a la tabla de
  saltos; alcance real con subida; pausas; reglas de frágiles y checkpoints;
  META dorada; meta en el centro de META.
- **Sección generada:** `Level3Section` con `parkour_b`, `validate_jumps()`,
  Entry/Exit, KillZone local (cara superior −5, cubre todo, capa 4 y máscara
  2), cueva, bordes y materiales de fijas, móviles y frágiles, CP2, CP3,
  rieles y meta (`Level2Goal` hacia `level_4.tscn` con el mensaje y sonido).
  `level_4.tscn` no existe todavía.
- **Vacío real:** ningún rayo encuentra suelo bajo los 9 huecos hasta Y = −20.
- **Recorrido completo con un Player real** (bot con `Input.action_press`):
  1. Espera en el borde de CP2 a que M5 llegue a su pausa cercana y salta.
  2. Viaja en M5 hasta la pausa lejana y salta a C5 → J1 → isla seguido
     (dos subidas de 0,5 m, frágil cruzada corriendo).
  3. Pasa por CP3 (se activa), se coloca en el borde de la isla en Z = +1,5,
     espera la pausa sur de M6 y salta.
  4. Se aparta del borde de M6, espera la siguiente pausa sur y salta a J2.
  5. Vuelve a la línea central y corre J2 → C6 → C7 → META.
  6. La meta muestra «Nivel 4 próximamente» y no cambia de escena; las
     3 frágiles han caído tras pasar; ningún respawn en todo el recorrido.
- **Respawn:** cayendo desde C6 reaparece en CP3, y con CP2 como checkpoint,
  cayendo desde C5 reaparece en CP2. En los dos casos tarda unos 2,1 s, la
  frágil ya está restaurada y el jugador queda de pie.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, Fases 2 a 5 | 100, 98, 223 y 102 comprobaciones, 0 fallos |
| `level_1`, `level_2` y las 4 pruebas aisladas del Nivel 3 en headless | Sin errores |

## 5. Comandos

```powershell
godot --headless --path . res://levels/_verify_l3_phase_6.tscn --quit-after 12000
```

Para jugarlo: abre `levels/level_3/tests/test_parkour_b.tscn` y pulsa **F6**.

## 6. Notas para las siguientes fases

- Fase 7: **ensamblado** de `levels/level_3.tscn` con `LevelAssembler`
  (Maze1 → ParkourA → Maze2 → ParkourB, desfase 1,5 m), un único entorno de
  cueva y un único Player con farol, KillZone global a Y = −30 y el arranque
  con congelado de un paso de física (`level_3.gd`). Posiciones esperadas en
  `diseno.md` §7.
- La meta del Nivel 2 ya apunta a `res://levels/level_3.tscn`: en cuanto
  exista la escena, terminar el Nivel 2 cargará el Nivel 3.
- La prueba manual en F6 debe valorar si la pausa de 0,8 s de M6 se lee bien
  con la niebla y si la isla deja ver hacia qué lado se detiene M6.
