# Nivel 5 — Fase 2: peligros, meta final, materiales y audio

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) y
[diseño general §4.6](../diseno_niveles_3_a_5.md).

## 1. Objetivo

Crear las piezas nuevas del Nivel 5 antes de construir ninguna sección: los
tres **peligros** (péndulo, barredora y trampa de pinchos) sobre una base
común, la **meta final** que cierra el juego y vuelve al Nivel 1, los
materiales de la ciudadela y los sonidos. Comprobarlo todo con un Player real.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/world/hazard.gd` | `Hazard` (`@tool`, `Area3D`): base de los peligros |
| `scripts/world/pendulum.gd` + `prefabs/world/pendulum.tscn` | `Pendulum`: hoja roja colgada que oscila |
| `scripts/world/sweeper.gd` + `prefabs/world/sweeper.tscn` | `Sweeper`: poste sólido y brazo rojo que gira a ras de suelo |
| `scripts/world/spike_trap.gd` + `prefabs/world/spike_trap.tscn` | `SpikeTrap`: pinchos que suben y bajan en una casilla |
| `scripts/world/final_goal.gd` + `prefabs/world/level_goal_final.tscn` | `FinalGoal`: meta final con columna de luz, partículas, mensaje y vuelta al Nivel 1 |
| `assets/materials/mat_obsidian.tres` | Obsidiana: casi negra, violácea y brillante |
| `assets/materials/mat_hazard.tres` | Rojo emisivo = peligro |
| `assets/materials/mat_goal_column.tres` | Columna de luz dorada, transparente y sin sombreado |
| `assets/audio/hazard_hit.wav` (0,4 s) | Golpe seco |
| `assets/audio/pendulum_whoosh.wav` (0,5 s) | Soplido de la hoja al pasar por el centro |
| `assets/audio/spikes.wav` (0,3 s) | Chirrido metálico al subir los pinchos |
| `scripts/tests/verify_l5_phase_2_prefabs.gd` + `levels/_verify_l5_phase_2.tscn` | Verificación automática |

### Sin cambios

`game_manager.gd`, `player.gd`, `parkour_section.gd`, `maze_features.gd` y
todas las escenas de los Niveles 1 a 4. La tabla de peligros de
`parkour_section.gd` y el símbolo `X` de `maze_features.gd` llegarán en las
Fases 3 a 6, cuando haya una sección que los use.

## 3. Base de los peligros — `Hazard`

- `Area3D` en la capa de triggers (`collision_layer = 4`) con máscara 2
  (jugador), en el grupo `hazards`.
- En cada paso de física, si `is_dangerous()` es cierto y el jugador solapa el
  área, llama a `GameManager.request_respawn()` y el jugador reaparece en el
  último checkpoint. Emite `hit(body)` y suena `hazard_hit.wav`.
- **No golpea durante la invulnerabilidad** que el GameManager ya activaba
  tras cada respawn (1 s; su comentario la reservaba «para peligros de daño»).
  Así que `game_manager.gd` no cambia.
- Tras un golpe espera `hit_cooldown` (1 s) antes de contar otro: mientras
  dura el fundido el jugador sigue dentro del área.
- **Reloj propio:** avanza con el paso de física y empieza en `time_offset`
  segundos. `set_time()` lo coloca (pruebas y sincronización). El diseño
  expresa los desfases en periodos (péndulos, 0,25) o en segundos (pinchos,
  1,3 s); aquí todo va en segundos: 0,6 s y 1,3 s.
- Las piezas se **generan en código** y no se guardan en la escena: los
  prefabs solo llevan los parámetros, los materiales y los sonidos.

## 4. Los tres peligros

### Péndulo — `Pendulum`

```text
Pendulum (origen en el suelo, bajo el pivote)
├── Visual/Mount          ← soporte de hierro en el pivote (Y = 5,5)
├── Visual/Pivot/Arm      ← brazo de 4,5 m
├── Visual/Pivot/Blade    ← hoja roja 0,3 × 1,2 × 1,2
├── Shape                 ← forma de golpe: sigue a la hoja
├── Sound                 ← soplido al cruzar la vertical
└── HitSound
```

| Parámetro | Valor |
|---|---:|
| `pivot_height` / `arm_length` | 5,5 / 4,5 m |
| `amplitude_degrees` / `period` | ±60° / 2,4 s |
| `blade_size` | 0,3 (a lo largo del paso) × 1,2 × 1,2 m |
| Hoja en la vertical | de 0,4 a 1,6 m sobre el suelo |

Oscila en el plano YZ local: el jugador cruza en X una franja de
0,3 + 0,8 = 1,1 m. Ángulo = 60° · sin(2π t / 2,4).

### Barredora — `Sweeper`

| Parámetro | Valor |
|---|---:|
| Brazo | de 0,3 a 3,2 m del eje, de 0,3 a 0,7 m de alto, 0,25 m de grueso |
| Giro | 75°/s (una vuelta cada 4,8 s) |
| Poste | `StaticBody3D` en la capa 1, r = 0,3 m, 1,2 m de alto, remate dorado |

Un salto pasa por encima de 0,7 m durante 0,459 s.

### Trampa de pinchos — `SpikeTrap`

| Fase | Duración | Pinchos |
|---|---:|---|
| Abajo | 1,6 s | Escondidos bajo el suelo |
| Aviso | 0,4 s | Asoman 0,1 m (no dañan) |
| Arriba | 1,0 s | 0,6 m; **dañan** |

Huella de 3 × 3 m (una casilla) con 4 × 4 púas rojas sobre una rejilla de
hierro con marco rojo. La forma de golpe mide 2,5 × 0,6 × 2,5 m (0,25 m de
margen por lado) y no hay colisión sólida: se pisa el suelo del laberinto.
Suena al subir.

## 5. Meta final — `FinalGoal`

Hereda de `Level2Goal`. Al tocarla:

1. Suena `victory_chime.wav` y saltan partículas doradas.
2. Muestra «¡Has completado los 5 niveles!» con `GameManager.show_message()`.
3. Emite `completed`.
4. A los **6 s** llama a `GameManager.finish_level("res://levels/level_1.tscn")`.

Lleva pedestal de obsidiana, aro dorado, luz cálida y una **columna de luz
dorada de 40 m** sin sombra, visible desde todo el nivel.

**Diferencia con el diseño:** el diseño mostraba el mensaje 6 s y volvía a los
6 s, así que el texto empezaba a desvanecerse justo al cambiar de escena. El
mensaje dura **8 s**: sigue en pantalla unos 2 s después de cargar el Nivel 1.

## 6. Pruebas

Verificación headless de `levels/_verify_l5_phase_2.tscn`:
**114 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (69 s reales).

- **Recursos:** obsidiana oscura y violácea; rojo de peligro emisivo y
  distinto del naranja de las fijas; columna dorada transparente; los 3
  sonidos con su duración y sin bucle.
- **Comunes a los tres peligros:** heredan de `Hazard`, capa y máscara,
  grupo, material rojo, forma de golpe y sonido de golpe generados y sin
  guardar en la escena.
- **Péndulo:** periodo, 0° / ±60°, hoja a 0,4 m del suelo, solo se mueve en
  YZ, la forma de golpe y el pivote visual siguen al ángulo, desfase de 0,25
  periodos entre dos péndulos.
- **Barredora:** vuelta de 4,8 s, medidas y altura del brazo, la forma gira
  con él, poste sólido, remate dorado.
- **Pinchos:** ciclo de 3 s, estados y altura de las púas en cada uno, solo
  dañan arriba, 16 púas, sin colisión sólida, desfase de 1,3 s.
- **Ventanas medidas** con una cápsula del tamaño del jugador, paso a paso:

| Peligro | Posición | Daña por pasada | Ventana segura |
|---|---|---:|---:|
| Péndulo | Centro de la franja | **0,18 s** (diseño ≈ 0,20) | **1,02 s** (≥ 0,9) |
| Péndulo | A 0,6 m de la franja / fuera del arco | nunca | — |
| Barredora | r = 2 m | **0,42 s** (diseño ≤ 0,42) | 4,38 s |
| Barredora | Pies a 0,76 m / a 3,7 m del eje | nunca | — |
| Pinchos | Centro de la casilla | **1,00 s** | **2,00 s** |
| Pinchos | Casilla de al lado | nunca | — |

- **Con un Player real** (bot con `Input.action_press`):

| Prueba | Resultado |
|---|---|
| Parado bajo el péndulo | Le golpea; reaparece en el checkpoint de pie; **un solo respawn** aunque siga dentro durante el fundido |
| Recién reaparecido, sobre los pinchos arriba | Invulnerable: ni golpe ni respawn |
| Parado sobre los pinchos | Ni abajo ni en el aviso; el golpe llega al subir (t = 2,02 s) y reaparece |
| Andando sobre los pinchos recién bajados | Cruza la casilla en 1,52 s, antes de que suban (1,6 s) |
| Corriendo tras una pasada del péndulo | Cruza la franja sin golpe |
| A 2 m del eje, saltando cuando llega el brazo | Sin golpe; vuelve a caer en el mismo sitio |
| Andando hacia el poste | Se detiene a 0,70 m del eje, sin golpe |
| Parado a 2 m del eje | El brazo le golpea y reaparece |
| Meta final | Mensaje y partículas al tocarla; a los 4 s sigue en el nivel; a los 6 s carga el Nivel 1, con el mensaje aún en pantalla y el Nivel 1 registrado |

### Detalles de la prueba

- La invulnerabilidad del GameManager se medía en **tiempo real**
  (milisegundos del sistema) cuando se escribió esta fase. Desde el
  2026-12-06 se cuenta en pasos de juego (1 s = 60 pasos de física); la
  prueba sigue esperando a que acabe antes de cada golpe.
- En headless las partículas de un disparo se apagan enseguida: la prueba
  mira si se lanzaron en el instante en que se toca la meta.
- Para que la vuelta al Nivel 1 no destruya la prueba, un nodo vacío hace de
  escena actual (el mismo truco que en las pruebas de las metas anteriores).

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 104 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

Al salir, Godot avisa de recursos de audio en uso (el soplido del péndulo, que
suena dos veces por periodo durante toda la prueba). Es el aviso conocido de
las pruebas headless con audio; no afecta al juego.

## 7. Comandos

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Verificación de esta fase
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_2.tscn --quit-after 30000
```

## 8. Siguiente fase

Fase 3: **Laberinto 1 — «La Cripta Sellada»** (21 × 13, palanca, rastrillo y
dos muros bajos).

- `scripts/levels/level_5_data.gd` con el mapa y las guías por fases.
- Validar con BFS: la palanca es obligatoria aun saltando muros bajos;
  recorrido real de 93 pasos andando y 45 saltando.
- `levels/level_5/maze_1.tscn` (obsidiana con remate dorado) y su prueba
  aislada.
