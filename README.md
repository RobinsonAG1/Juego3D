# Laberinto 3D — Nivel 1 (greybox)

Estado: Fase 1 (diseño), Fase 2 (prefabs y GameManager) y Fase 3 (Laberinto 1) completadas.
Probado con **Godot 4.7.2** (debería abrir en cualquier Godot 4.x reciente).

## Cómo probar

1. Abre `project.godot` con Godot 4.
2. Pulsa **F5** (escena de prueba) o **F6** con `levels/maze_1.tscn` abierta.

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
  test_level.tscn          # Escena de prueba (main scene)
  maze_1.tscn              # Laberinto 1 generado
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
```

Dónde va cada script:

- `player.gd` → nodo raíz **Player** (`CharacterBody3D`) del prefab.
- `third_person_camera.gd` → nodo **CameraPivot** dentro del prefab.
- `test_level.gd` → nodo raíz **TestLevel** de la escena de prueba.
- `maze_1.gd` → nodo raíz **Maze1** de `levels/maze_1.tscn`.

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

## Siguiente paso propuesto

Fase 4: construir `parkour_a` (rampa del foso, P1–P3 y pasarela), con su
marcador Entry coincidiendo con el Exit del Laberinto 1 y validación automática
de saltos.
