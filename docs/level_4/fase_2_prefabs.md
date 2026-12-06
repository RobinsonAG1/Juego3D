# Nivel 4 — Fase 2: prefabs, materiales y audio

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Crear las piezas nuevas del Nivel 4 antes de construir ninguna sección: el
**trampolín** con el método `launch()` del jugador, los materiales del jardín y
los sonidos. Comprobar también el **elevador**, que no es un prefab nuevo sino
una `MovingPlatform` vertical.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/world/jump_pad.gd` | `JumpPad` (`@tool`, `Area3D`) |
| `prefabs/world/jump_pad.tscn` | Trampolín 2 × 0,1 × 2 m de seto claro con borde lima y sonido |
| `assets/materials/mat_hedge.tres` | Seto alto (muros de laberinto, 2,5 m) |
| `assets/materials/mat_hedge_low.tres` | Seto bajo, más claro (muros de 0,8 m y trampolín) |
| `assets/materials/mat_stone_white.tres` | Piedra blanca de plataformas y pilares |
| `assets/materials/mat_edge_lime.tres` | Borde emisivo verde lima = trampolín |
| `assets/audio/jump_pad.wav` (0,4 s) | «Boing» de muelle, barrido ascendente |
| `assets/audio/elevator_loop.wav` (1,0 s) | Zumbido de motor en bucle (`loop_mode` = Forward) |
| `scripts/tests/verify_l4_phase_2_prefabs.gd` + `levels/_verify_l4_phase_2.tscn` | Verificación automática |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/player/player.gd` | `launch(vertical_velocity)`, `is_launch_locked()` y `launch_lock_time` (0,15 s). Sin llamar a `launch()` el jugador se comporta exactamente igual. |

### Sin cambios

`moving_platform.gd`, `parkour_section.gd`, `maze_features.gd`,
`game_manager.gd` y todas las escenas de los Niveles 1 a 3. La tabla de
trampolines de `parkour_section.gd` y el muro bajo `=` de `maze_features.gd`
llegarán en las Fases 3 y 4, cuando haya una sección que los use.

## 3. Trampolín — `JumpPad`

```text
JumpPad (Area3D, capa 4 / máscara 2)   ← origen en la cara superior de la plataforma
├── Visual
│   ├── Plate    ← 2 × 0,1 × 2, asoma 2 cm
│   └── Edge     ← marco lima generado
├── Shape        ← sensor 2 × 0,5 × 2 sobre la cara superior
└── Sound
```

| Parámetro | Valor |
|---|---:|
| `size` | 2 × 0,1 × 2 m |
| `launch_velocity` | 13,0 m/s |
| `cooldown` | 0,25 s |
| Vértice teórico / medido a 60 Hz | 3,84 m / 3,73 m |

Decisiones:

- **Sin colisión sólida.** Se pisa la plataforma de debajo; la placa es solo
  visual. Así la altura de la superficie no cambia y las cifras de salto del
  diseño (subida de 3,0 m) siguen valiendo.
- **Se dispara por estado, no por entrada al área.** En cada paso de física
  lanza al jugador que esté en el suelo con los **pies** (su origen) dentro de
  la huella. Sirve igual si llega andando o si vuelve a caer encima, y una
  cápsula que solo roza el sensor desde el lado no lo dispara.
- Conserva la velocidad horizontal. `launch_body()` es público (pruebas) y
  emite `launched(body)`. Rebote visual de la placa con un tween elástico.
- El vértice medido (3,73 m) es 0,11 m menor que el teórico por la
  integración a 60 pasos por segundo (≈ v·dt/2). No afecta: la subida es
  de 3,0 m.

### `Player.launch()`

Fija `velocity.y`, anula el coyote time y el jump buffer y **bloquea el salto
0,15 s**. El bloqueo hace falta porque en el paso siguiente al lanzamiento el
jugador todavía cuenta como en el suelo: sin él, el coyote time se recargaría y
un salto pulsado justo entonces cambiaría los 13 m/s por 7,5 m/s. Durante el
bloqueo la gravedad actúa aunque `is_on_floor()` siga siendo cierto.

## 4. Elevador

`MovingPlatform` con `travel` vertical, `centered = false`, `smooth = false`
y borde violeta. Sin cambios en el script. La flecha hacia arriba y el zumbido
en bucle se añadirán al construir las secciones.

| Elevador | `travel` | `speed` | `pause_time` | Ciclo |
|---|---|---:|---:|---:|
| E1 (Parkour A) | (0, 1,5, 0) | 1,0 | 1,5 | 6,0 s |
| E2 (Parkour B) | (0, 2, 0) | 1,0 | 1,5 | 7,0 s |

## 5. Pruebas

Verificación headless de `levels/_verify_l4_phase_2.tscn`:
**73 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

La prueba monta el tramo del Parkour A del diseño: P1 (4 × 4, Y = 0), T1 en
X = 8,5 con el borde lejano a ras de P1, hueco de 1,0 m y un pilar P2 de
6 m de fondo con la cara superior a Y = 3.

- **Recursos:** los 4 materiales (seto verde, seto bajo más claro, piedra
  clara, lima emisivo y distinto del violeta) y los 2 sonidos con su duración;
  el del elevador en bucle y el del trampolín no.
- **Trampolín estático:** capa 4 / máscara 2, grupo `jump_pads`, sensor
  2 × 0,5 × 2, placa a +2 cm, borde lima, sin colisión sólida; cambiar `size`
  reconstruye el sensor.
- **`launch()`:** fija la velocidad, activa el bloqueo y lo suelta antes de
  0,2 s; el jugador despega y vuelve a aterrizar.
- **Con un Player real:**
  - Corriendo desde P1: un único lanzamiento, en el borde cercano; aterriza
    sobre P2 a 2,15 m del borde.
  - Andando desde P1: aterriza sobre P2 a 0,47 m del borde.
  - **Barrido** de 5 puntos de lanzamiento × corriendo/andando: los 10 casos
    aterrizan sobre P2, entre 0,57 y 2,70 m del borde.
  - Parado sobre el trampolín: se relanza 3 veces en 3 s y vuelve a caer sobre
    él.
  - Pulsando salto en los 20 pasos siguientes al lanzamiento: el vértice sigue
    en 3,73 m (sin recorte).
  - Al lado del trampolín, con la cápsula tocando el sensor y los pies fuera:
    no lanza.
- **Elevadores E1 y E2 con un Player real:** ciclo de 6,0 y 7,0 s; el jugador
  espera abajo en la pausa inicial, sube hasta Y = 4,5 / 5,0, sigue arriba
  durante la pausa, no pierde el suelo y no se desplaza en horizontal.

### Diferencia con el diseño: el peor aterrizaje

El diseño calculaba que, lanzado desde el **borde lejano**, el jugador
aterriza a 4,2 m del borde de P2. En la práctica no llega tan lejos: a 1 m de
la pared la cápsula aún no ha subido a Y = 3, **roza la cara del pilar**,
pierde la velocidad horizontal, resbala hacia arriba y el control en el aire
la mete sobre P2 (aterriza a 1,76 m). El aterrizaje más profundo medido es de
2,70 m, desde X ≈ 8,1. Los 6 m de fondo de las llegadas sobran y se mantienen
como margen.

Para la prueba manual: andando desde el borde cercano el jugador aterriza a
solo 0,47–0,57 m del borde de P2. Es seguro (los pies están sobre P2), pero es
el caso más justo.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 64 y 88 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las 4 pruebas aisladas del Nivel 3 en headless | Sin errores |

Al salir, Godot avisa de objetos sin liberar en las pruebas que usan audio con
`--fixed-fps 60`. Ocurre también en la Fase 2 del Nivel 3 sin ninguno de estos
cambios (comprobado), y no afecta al resultado ni al juego.

## 6. Comandos

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Verificación de esta fase
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_2.tscn --quit-after 20000
```

## 7. Siguiente fase

Fase 3: **Laberinto 1 — «El Seto del Jardinero»** (19 × 13, 3 muros bajos).

- `scripts/levels/level_4_data.gd` con el mapa y las guías.
- `maze_features.gd`: símbolo `=` → bloque de seto bajo de 3 × 0,8 × 3 m.
- Validar con dos BFS: andando (39 pasos) y saltando muros (27 pasos).
- `levels/level_4/maze_1.tscn` y su prueba aislada.
