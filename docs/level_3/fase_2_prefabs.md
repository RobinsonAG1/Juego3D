# Nivel 3 — Fase 2: prefabs, materiales y audio

Fecha: 2026-12-05
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Crear las piezas nuevas del Nivel 3 antes de construir ninguna sección:
la **plataforma frágil**, la **palanca** y el **rastrillo**, con sus
materiales y sonidos. No se ha tocado ningún script ni escena existente.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/world/crumbling_platform.gd` | `CrumblingPlatform` (`@tool`, `StaticBody3D`) |
| `prefabs/world/crumbling_platform.tscn` | 3 × 0,5 × 3 m, cuarzo con borde cian |
| `scripts/world/lever.gd` | `Lever` (`Area3D`) |
| `prefabs/world/lever.tscn` | Base, maneta, luz, haz de 8 m, sonido |
| `scripts/world/gate.gd` | `Gate` (`@tool`, `StaticBody3D`) |
| `prefabs/world/gate.tscn` | Rastrillo 3 × 2,5 × 0,3 m con 7 barrotes |
| `assets/materials/mat_edge_cyan.tres` | Borde de plataforma frágil |
| `assets/materials/mat_quartz.tres` | Superficie de la frágil |
| `assets/materials/mat_crystal.tres` | Cristal emisivo (decoración y guías) |
| `assets/materials/mat_rock_dark.tres` | Muros de la mina |
| `assets/materials/mat_iron.tres` | Barrotes y base de la palanca |
| `assets/materials/mat_lever.tres` / `mat_lever_active.tres` | Maneta ámbar / verde |
| `assets/materials/mat_lever_beam.tres` | Haz transparente sin sombreado |
| `assets/audio/crumble.wav` (0,45 s), `lever.wav` (0,35 s), `gate_open.wav` (1,2 s) | Sonidos sintetizados |
| `scripts/tests/verify_l3_phase_2_prefabs.gd` + `levels/_verify_l3_phase_2.tscn` | Verificación automática |

### Sin cambios

`game_manager.gd`, `player.gd`, `parkour_section.gd`, `maze_generator.gd` y
todas las escenas de los Niveles 1 y 2. Las tablas de `parkour_section.gd`
para frágiles se añadirán en la Fase 4, cuando haya una sección que las use.

## 3. Plataforma frágil — `CrumblingPlatform`

```text
CrumblingPlatform (StaticBody3D, capa 1)
├── Visual            ← solo se mueve esto (temblor y caída)
│   ├── Mesh
│   └── Edge          ← generado si hay edge_material
├── Collision
├── Sensor (Area3D, capa 4 / máscara 2)
│   └── Shape         ← 0,3 m sobre la cara superior
└── Sound
```

Ciclo: **reposo → tiembla (0,7 s) → rota (3,0 s) → reposo**.

| Parámetro | Valor |
|---|---:|
| `collapse_delay` | 0,7 s |
| `shake_amplitude` | 0,05 m |
| `fall_time` / `fall_distance` | 0,3 s / 1,0 m |
| `respawn_time` | 3,0 s |
| `restore_time` | 0,3 s (escala 0,6 → 1) |
| `reset_on_respawn` | `true` |

Decisiones:

- **El cuerpo físico no se mueve.** El temblor y la caída solo desplazan
  `Visual`; así el temblor no empuja al jugador y la colisión se desactiva de
  golpe al terminar el retardo.
- **Se restaura con `GameManager.respawn_finished`.** La señal ya existía; no
  hace falta tocar el `GameManager`.
- **No reaparece dentro del jugador.** Si al cumplirse los 3 s el jugador está
  en el volumen del sensor, espera al siguiente paso de física.
- `trigger()` y `reset()` son públicos (útiles para pruebas y para el
  ensamblado). Señales: `crumble_started`, `collapsed`, `restored`.

## 4. Rastrillo — `Gate`

- El origen está **a ras de suelo**, en el centro del hueco.
- Sin rotar ocupa el eje X y **bloquea el paso en Z** (pasillo norte-sur).
  Con `yaw = 90°` bloquea un pasillo **este-oeste**. Los dos rastrillos del
  Nivel 3 están en pasillos este-oeste, así que irán con `yaw = 90°`.
- `open()`: luz ámbar → verde, sonido, se hunde 2,6 m en 1,2 s y al terminar
  desactiva la colisión. `is_open()` es `true` al ordenarlo; `is_passable()`,
  cuando ya se puede pasar.
- `close()` lo devuelve al estado inicial (pruebas y reinicios).
- Los barrotes se generan desde `size` y `bar_count`, igual que las
  plataformas generan su malla.

## 5. Palanca — `Lever`

- Se activa **al tocarla**; es de un solo uso.
- Abre los rastrillos de `targets` (rutas en el Inspector) y los enlazados por
  código con `link_gate()`. El constructor del laberinto usará `link_gate()`.
- Sin activar: maneta y luz ámbar, maneta a −50° y **haz cian hasta 8 m**,
  visible por encima de los muros de 2,5 m.
- Activada: maneta y luz verdes, maneta a +50°, haz oculto.
- **No se reinicia al reaparecer** el jugador: el rastrillo sigue abierto.

## 6. Pruebas

Verificación headless de `levels/_verify_l3_phase_2.tscn`:
**100 comprobaciones, 0 fallos**.

Se comprobó:

- Los 8 materiales y los 3 sonidos cargan; duraciones 0,45 / 0,35 / 1,2 s.
- **Frágil, estático:** capa 1, sensor en capa 4 / máscara 2 a 0,4 m sobre el
  centro, borde cian, superficie de cuarzo, y que cambiar `size` reconstruye
  colisión y sensor.
- **Frágil con un Player real:** cae 1 m sobre ella y aterriza a Y = 0; a los
  0,5 s sigue de pie; se rompe a los 0,67 s medidos (0,7 s de física); el
  jugador cae; reaparece a los 3,03 s con colisión, malla visible y escala 1.
- **Respawn:** `respawn_finished` la restaura al instante; `reset()` en reposo
  no hace nada; dos `trigger()` seguidos cuentan una vez.
- **No reaparece dentro del jugador** y sí lo hace al apartarse.
- **Rastrillo:** colisión 3 × 2,5 × 0,3; 7 barrotes y 2 travesaños; un rayo lo
  detecta en Z sin rotar y en X con 90°; abierto deja de bloquear a los 1,3 s y
  queda hundido 2,6 m; `close()` vuelve a bloquear.
- **Palanca con un Player real:** se activa al tocarla, abre un rastrillo por
  ruta y otro por código, oculta el haz, pasa a verde, gira la maneta a +50° y
  no se repite. Tras `respawn_finished` los rastrillos siguen abiertos.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| `level_1.tscn` y `level_2.tscn` en headless | Sin errores |

Las fases 2 y 8 del Nivel 2 imprimen al salir «1 resources still in use».
Ese aviso ya aparecía antes de esta fase (comprobado sobre el árbol limpio) y
no afecta al resultado.

## 7. Comandos

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Verificación de esta fase
godot --headless --path . res://levels/_verify_l3_phase_2.tscn --quit-after 3600
```

## 8. Siguiente fase

Fase 3: **Laberinto 1 — «La Galería de las Vagonetas»**.

- `scripts/levels/level_3_data.gd` con el mapa 19 × 13 y las guías en dos fases.
- `scripts/levels/maze_features.gd`: lee `L` y `D` del mapa, coloca la palanca
  y el rastrillo (`yaw = 90°`), los enlaza con `link_gate()` y enciende las
  guías doradas al activar la palanca.
- `levels/level_3/maze_1.tscn` y su prueba aislada.
