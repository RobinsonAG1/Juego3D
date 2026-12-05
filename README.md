# Laberinto 3D — Nivel 1 (greybox)

Estado: Fases 1–8 completadas (diseño, prefabs, secciones, ensamblado y pruebas finales).
Probado con **Godot 4.7.2** (debería abrir en cualquier Godot 4.x reciente).

## Cómo probar

1. Abre `project.godot` con Godot 4.
2. Pulsa **F5** para jugar el **Nivel 1 completo** (`levels/level_1.tscn`).
3. Para probar una sección suelta, abre su escena y pulsa **F6**: `maze_1`, `test_parkour_a`, `test_maze_2` o `test_parkour_b`.

## Controles

| Acción | Teclado / ratón | Mando |
|---|---|---|
| Mover | WASD o flechas | Stick izquierdo |
| Correr | Shift | L1 |
| Saltar | Espacio | A / Cross |
| Cámara | Ratón (capturado) | Stick derecho |
| Liberar ratón | Esc | — |
| Recapturar ratón | Clic izquierdo | — |

## Estructura creada

```text
project.godot
levels/
  level_1.tscn             # Nivel 1 ensamblado (main scene)
  test_level.tscn          # Prototipo inicial de pruebas
  maze_1.tscn              # Laberinto 1 generado
  parkour_a.tscn           # Sección de parkour A
  test_parkour_a.tscn      # Prueba aislada de parkour A
  maze_2.tscn              # Laberinto 2 generado
  test_maze_2.tscn         # Prueba aislada del Laberinto 2
  parkour_b.tscn           # Sección de parkour B
  test_parkour_b.tscn      # Prueba aislada de parkour B
prefabs/
  player/player.tscn       # Jugador con cámara integrada
  world/
    platform.tscn          # Plataforma de greybox
    ramp.tscn              # Rampa configurable (run + rise)
    crate.tscn             # Caja de 1,2 m
    checkpoint.tscn        # Punto de control
    kill_zone.tscn         # Zona de caída
    level_goal.tscn         # Meta provisional
    beacon.tscn            # Faro de referencia
    floor_arrow.tscn       # Flecha de suelo
assets/
  materials/               # Paleta de materiales StandardMaterial3D
scripts/
  game_manager.gd          # Autoload: checkpoint, respawn, cambio de nivel
  player/player.gd         # Movimiento + salto
  camera/third_person_camera.gd
  world/                   # Scripts de los prefabs
  levels/test_level.gd     # Red de seguridad temporal
  levels/maze_1.gd         # Ensamblado del Laberinto 1
  levels/level_1.gd        # Ensamblado del Nivel 1 por marcadores
  levels/parkour_section.gd # Constructor de parkour por tablas
  levels/test_parkour_a.gd # Checkpoint inicial de la prueba
  levels/test_maze_2.gd    # Checkpoint inicial de la prueba
  levels/test_parkour_b.gd # Checkpoint inicial de la prueba
```

Dónde va cada script:

- `player.gd` → nodo raíz **Player** (`CharacterBody3D`) del prefab.
- `third_person_camera.gd` → nodo **CameraPivot** dentro del prefab.
- `test_level.gd` → nodo raíz **TestLevel** de la escena de prueba.
- `maze_1.gd` → nodo raíz **Maze1** de `levels/maze_1.tscn`.
- `level_1.gd` → nodo raíz **Level1** de `levels/level_1.tscn`.
- `parkour_section.gd` → nodo raíz **ParkourA** o **ParkourB**.
- `test_parkour_a.gd` → nodo raíz **TestParkourA** de la escena de prueba.
- `test_maze_2.gd` → nodo raíz **TestMaze2** de la escena de prueba.
- `test_parkour_b.gd` → nodo raíz **TestParkourB** de la escena de prueba.

## Laberinto 1 — El Patio de Piedra

- Mapa de **15×11 casillas** de 3 m: **45×33 m**, muros de 2,5 m.
- **Spawn** en la casilla S: `(0, 0,1, 0)`.
- **Salida** en el borde este: `(40,5, 0,1, 24)`. El muro de esa fila está abierto.
- Marcadores estáticos **Entry** (inicio) y **Exit** (borde real de salida).
- **6 flechas** de suelo en el inicio, las bifurcaciones y los giros principales.
- **Faro** sobre la casilla E, visible por encima de los muros.
- **KillZone** de 64×2×48 m centrada en `(18, -3, 12)`.
- El spawn se registra como **checkpoint inicial**; al caer se reaparece ahí.
- Verificado: 37 bloques de muro, 70 celdas libres y ruta más corta de 29 pasos.

## Parkour A — Salto del foso

Se construye con `parkour_section.gd` a partir de tablas `Array[Dictionary]`.
El origen de la sección es su marcador **Entry**, en el borde del Laberinto 1.

| Tramo | Medida |
|---|---|
| Entry → P1 | hueco 1,5 m, subida 0,0 m |
| P1 → P2 | hueco 2,5 m, subida 0,5 m |
| P2 → P3 | hueco 2,5 m, subida 0,5 m |
| Foso | suelo 2 m por debajo, con rampa de recuperación 5 m / 2 m (21,8°) |
| Pasarela tras P3 | 1 m llano + 4 m rampa (4,3°) + 1 m llano, 3 m de ancho |
| Salida | `(21,5, 0,7, 0)` local, 0,7 m por debajo de P3 |

- **CP1** sobre P3, en `(14, 1, 0)`.
- Flechas en P1, P3, el foso y la salida.
- **KillZone** de 27×2×18 m centrada en `(10,5, -5, 0)`.
- Validación automática: 3 saltos válidos; hueco máximo 2,5 m = **61,1 %**
  del alcance de 4,09 m; subidas de 0,5 m.
- Verificado con raycasts: P1 = 0,0 m; P2 = 0,5 m; P3 = 1,0 m;
  rampa de pasarela a 0,85 m en su punto medio; salida = 0,7 m.

## Laberinto 2 — Galería de la Grieta

- Mapa de **9×7 casillas** de 3 m: **27×21 m**, muros de 2,5 m.
- **Entrada oeste** en `(-4,5, 0,1, 0)`, abierta en el borde.
- **Salida este** en `(22,5, 0,1, 12)`, abierta en el borde.
- **Spawn local** en `(0, 0,1, 0)`; casilla E en `(21, 0,1, 12)`.
- Al alinear los marcadores, el suelo queda a la misma altura que la pasarela
  de Parkour A (top 0,7 m); no hay escalón entre secciones.
- **6 flechas** de suelo: inicio, cuatro giros y salida.
- **Faro** sobre la casilla E.
- **KillZone** de 48×2×30 m centrada en `(9, -3, 6)`.
- No tiene checkpoint propio: se conserva CP1 de Parkour A.
- Verificado: 25 celdas libres, todas alcanzables, ruta más corta de 15 pasos,
  aperturas oeste y este libres de muros.

## Parkour B — Ascenso al Mirador

- **Entry** local en `(0, 0,1, 0)`: coincide con el Exit del Laberinto 2.
- **CP2** al inicio, 0,6 m dentro del suelo de entrada, en `(-0,6, 0, 0)`.
  Así el respawn nunca queda al borde del primer hueco.
- Plataformas: **B1** top 0,0; **B2** top 0,5; **B3** top 1,0; **B4** top 1,5;
  **Mirador** top 1,5 (5×5 m).
- Saltos: 1,5 / 2,5 / 2,5 / 2,0 / 2,5 m, con subidas de 0 / 0,5 / 0,5 / 0,5 / 0 m.

| Tramo | Hueco | Subida |
|---|---|---|
| Entry → B1 | 1,5 m | 0,0 m |
| B1 → B2 | 2,5 m | 0,5 m |
| B2 → B3 | 2,5 m | 0,5 m |
| B3 → B4 | 2,0 m | 0,5 m |
| B4 → Mirador | 2,5 m | 0,0 m |

- **Foso** 2 m por debajo, con rampa de recuperación de 5 m / 2 m (21,8°).
- **Exit** local en `(27, 1,6, 0)`, sobre el Mirador. La meta se colocará ahí al
  ensamblar `level_1`.
- **6 flechas**: B1–B4, Mirador y rampa del foso.
- **KillZone** de 37×2×18 m centrada en `(11,5, -5, 0)`.
- Validación automática: **5 saltos válidos**; hueco máximo 2,5 m = **61,1 %**
  del alcance de 4,09 m; subidas máximas de 0,5 m.
- Verificado con raycasts: B1 = 0,0 m; B2 = 0,5 m; B3 = 1,0 m; B4 = 1,5 m;
  Mirador = 1,5 m; rampa del foso a −1,8 m. **0 fallos**.

## Nivel 1 ensamblado

`levels/level_1.tscn` es la escena principal (**F5**). Instancia las cuatro
secciones y las encadena **por sus marcadores**:

```text
Maze1.Exit ──► ParkourA.Entry
ParkourA.Exit ──► Maze2.Entry
Maze2.Exit ──► ParkourB.Entry
```

- `level_1.gd` alinea las secciones en tiempo de ejecución; **no hay coordenadas
  fijas** entre ellas.
- Se conserva **un solo Player** (el del Laberinto 1) y **un solo entorno/sol**
  (los de las demás secciones se liberan).
- Las **KillZone locales se sustituyen por una sola global** de 140×2×60 m en
  `(58, -4, 18)`, con la cara superior en **−3 m**. Queda por debajo del foso
  recuperable (top −2 m), así que caer al foso no provoca respawn.
- La **meta** se coloca sobre el Exit de Parkour B, a ras del Mirador:
  `(116, 2,2, 36)` en coordenadas de mundo.
- Sin `level_2.tscn`, al tocar la meta muestra **“Nivel 2 próximamente”**.
- Checkpoint inicial en el spawn del Laberinto 1, `(0, 0,1, 0)`.
- El recorrido sube de 0 a 2,2 m sin escalones: Maze1 0,0 → Parkour A 0,0–0,7
  → Maze2 0,7 → Parkour B 0,7–2,2.
- Verificado: las tres uniones con distancia **0,0000 m**, 1 jugador, 1 entorno,
  1 sol y 13 raycasts de suelo con **0 fallos**.

## Pruebas finales (Fase 8)

- **Foso recuperable:** el jugador se queda en el foso a −2 m; ninguna KillZone
  lo devuelve al checkpoint antes de tiempo.
- **Caída antes de CP1:** respawn en el spawn del Laberinto 1.
- **CP1:** al pisar P3, el checkpoint pasa a `(54,5, 1, 0, 24)`.
- **CP2:** al entrar en Parkour B, el checkpoint pasa a `(88,4, 0,7, 36)`.
- **Caída después de CP2:** respawn en CP2, sin repetir el Laberinto 2.
- **Meta:** con `level_2.tscn` ausente, muestra “Nivel 2 próximamente”.
- Resultado global de la prueba automática: **0 fallos**.

## Recorrido de prueba

Vista lateral. Los huecos se miden de borde a borde; el suelo de 40×40 m está
debajo para poder repetir sin perder la partida.

```text
Inicio (z = 10)
   │
   │ subir 1 m
   ▼
┌─────────┐  1.0 m  ┌────────┐  2.0 m  ┌────────┐  3.2 m  ┌─────────┐
│ P1 4×4  │◄───────►│ P2 3×3 │◄───────►│ P3 3×3 │◄───────►│ P4 4×4  │
│ top 1.0 │         │top 1.75│         │top 2.50│         │ top 2.50│
└─────────┘         └────────┘         └────────┘         └─────────┘
                                                           (carrera)
```

- P1: primer salto, sin hueco real (solo desnivel de 1 m). Seguro.
- P2: hueco de 1 m y desnivel de 0,75 m. Muy fácil.
- P3: hueco de 2 m y desnivel de 0,75 m. Fácil.
- P4: hueco de 3,2 m a la misma altura. Pide correr, pero queda lejos del límite.
- P4 es verde para señalar "final del tramo" (guía visual, sin texto).
- Dificultad estimada del tramo: **2/10**.

## Números del salto (y por qué)

Con `jump_velocity = 7.5` y `gravity = 22`:

- Altura máxima: `v² / (2g) = 1,28 m`.
- Tiempo total en el aire: `2v / g = 0,68 s`.
- Alcance horizontal máximo a 6 m/s: `≈ 4,09 m`.
- Distancia de diseño al 62 %: `≈ 2,54 m`.

El hueco más largo de la prueba (3,2 m) queda por debajo del alcance máximo,
pero es solo una escena de prototipo. El Nivel 1 se diseñará con huecos de 2,5 m
como máximo (61 % del alcance) y subidas de 0,5 m.

## Decisiones técnicas

- **El cuerpo no rota, solo el modelo (`Visual`).** Así la cámara no gira con el
  personaje y el movimiento relativo a la cámara sigue siendo predecible.
- **Yaw en el pivote, pitch en el SpringArm3D.** Evita acumulación de rotaciones
  y el brazo puede colisionar con el mundo sin mover el pivote.
- **SpringArm3D con forma esférica y exclusión del propio jugador.** La cámara
  no atraviesa paredes ni se acerca por culpa de la cápsula del personaje.
- **Suavizado exponencial (`1 - exp(-k·dt)`).** La sensación es igual a 60, 120
  o 144 FPS; el ratón apunta a un objetivo y el rig lo alcanza suavemente.
- **Altura de salto fija, sin "jump cut".** Para un platformer de precisión es
  más legible saber siempre cuánto se va a subir. Si más adelante se quiere
  salto variable, se puede añadir sin tocar el resto.
- **Coyote 0,12 s y buffer 0,10 s.** Cubren errores humanos de unos pocos frames
  sin regalar saltos: nunca permiten un doble salto.
- **En el aire se conserva el impulso al soltar el stick.** Clave para que un
  salto largo con carrera no se frene a mitad de vuelo.
- **El respawn real ya está en `GameManager`:** fundido de 0,3 s, checkpoint
  persistente y 1 s de invulnerabilidad tras reaparecer.

## Ajustes rápidos

Todos los valores están exportados en el inspector de `Player`:

- `walk_speed` / `run_speed`: ritmo base (4,0 / 6,0 m/s).
- `jump_velocity` / `gravity`: forma del salto (7,5 m/s y 22 m/s²).
- `coyote_time`, `jump_buffer_time`: tolerancia (0,12 s y 0,10 s).
- `air_control`: 0 = sin control aéreo, 1 = control total.
- En `CameraPivot`: sensibilidad, suavizado y límites de pitch.
- `spring_length` en el SpringArm3D: distancia de cámara.

## Checklist de prueba

- [ ] Caminar, correr y ver que el modelo gira hacia la dirección de avance.
- [ ] Orbitar la cámara con ratón y stick; acercarla contra una pared.
- [ ] Saltar en el sitio y comprobar la altura (~1,28 m).
- [ ] Salir del borde de P2 y pulsar salto tarde: debe funcionar (coyote).
- [ ] Pulsar salto justo antes de aterrizar: debe saltar solo (buffer).
- [ ] Cruzar el hueco de 3,2 m con carrera.
- [ ] Esc libera el ratón; clic lo recaptura.
- [ ] En `maze_1`: salir del spawn, seguir las flechas y llegar al faro.
- [ ] En `maze_1`: caer por el borde este y comprobar el fundido y el respawn.
- [ ] En `test_parkour_a`: cruzar los tres saltos y activar CP1.
- [ ] En `test_parkour_a`: caer al foso y subir por la rampa de recuperación.
- [ ] En `test_parkour_a`: recorrer la pasarela y comprobar la bajada suave.
- [ ] En `test_maze_2`: entrar por el oeste, seguir las flechas y llegar al faro.
- [ ] En `test_maze_2`: comprobar que la salida este está abierta.
- [ ] En `test_parkour_b`: cruzar los cinco saltos y activar CP2.
- [ ] En `test_parkour_b`: caer al foso y subir por la rampa de recuperación.
- [ ] En `test_parkour_b`: llegar al Mirador y comprobar el Exit.
- [ ] En `level_1` (**F5**): recorrer Laberinto 1 → Parkour A → Laberinto 2 →
      Parkour B y llegar al Mirador.
- [ ] En `level_1`: caer al foso y comprobar que **no** hay respawn; subir por la rampa.
- [ ] En `level_1`: caer antes y después de CP1/CP2 y comprobar el respawn.
- [ ] En `level_1`: tocar la meta y leer “Nivel 2 próximamente”.

## Siguiente paso propuesto

El Nivel 1 queda cerrado en greybox. Falta la **prueba manual en F5** siguiendo el
checklist y, si se quiere, el pulido visual (materiales, iluminación, sonido) o
empezar el Nivel 2.
