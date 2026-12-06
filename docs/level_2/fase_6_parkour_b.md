# Nivel 2 — Fase 6: Parkour B («El Examen»)

Fecha: 2026-12-05
Estado: construido y verificado.

## 1. Objetivo

Construir el parkour final del Nivel 2: un recorrido sobre el vacío con dos
plataformas móviles, dos checkpoints, una subida de +0,5 m y una meta dorada.
No hay foso sólido: caer lleva a la KillZone local y reaparece en CP2 o CP3.

## 2. Archivos de la fase

### Nuevos
- `levels/level_2/parkour_b.tscn`: sección jugable con Entry, Exit, KillZone y
  entorno propio.
- `levels/level_2/tests/test_parkour_b.tscn`: prueba aislada con Player.
- `scripts/levels/test_level_2_parkour_b.gd`: registra el nivel y el checkpoint
  inicial de la prueba.
- `scripts/tests/verify_phase_6_parkour_b.gd`: verificación automática.
- `levels/_verify_phase_6.tscn`: escena de arranque de la verificación.

### Modificados de forma aditiva
- `scripts/levels/level_2_data.gd`:
  - Constante `GOAL_EDGE_MATERIAL` (borde dorado).
  - Tablas `parkour_b_platforms()`, `parkour_b_moving_platforms()`,
    `parkour_b_checkpoints()`, `parkour_b_rails()`, `parkour_b_jumps()` y
    `parkour_b_goals()`.
- `scripts/levels/parkour_section.gd`:
  - `goal_scene` y `goal_table` para colocar metas desde datos.
  - Las plataformas aceptan `edge_material` opcional; si falta, conservan el
    borde de su escena.
  - Ambas tablas están vacías por defecto: el Nivel 1 y Parkour A no cambian.
- `scripts/levels/level_2_section.gd`: nueva clave `parkour_b` y carga de la
  tabla de metas.

### Reutilizados sin cambios
- `platform_l2.tscn`, `moving_platform.tscn`, `checkpoint_l2.tscn`,
  `level_goal_l2.tscn`, `rail.tscn`, `rail_post.tscn`, `kill_zone.tscn`,
  `player.tscn`, `Level2Goal`, `MovingPlatform` y `GameManager`.

## 3. Geometría

Coordenadas locales: Entry en X = 0 (borde de la plataforma CP2), centro en
Z = 0. La superficie de CP2, J1, M3 e isla está en Y = 0; J2, M4 y META están
en Y = +0,5.

| Elemento | Nodo | Tamaño X × Z | Centro X | Superficie | Borde |
|---|---|---|---:|---:|---|
| Plataforma CP2 | `PlataformaCP2` | 4 × 4 | 2,0 | 0,0 | Naranja |
| J1 | `J1` | 3 × 3 | 7,5 | 0,0 | Naranja |
| M3 (lanzadera) | `M3` | 3 × 3 | 12,5 | 0,0 | Violeta |
| Isla + CP3 | `Isla` | 5 × 5 | 22,5 | 0,0 | Naranja |
| J2 | `J2` | 4 × 4 | 29,0 | +0,5 | Naranja |
| M4 (lateral) | `M4` | 3 × 4 | 34,5 | +0,5 | Violeta |
| META | `META` | 4 × 4 | 40,0 | +0,5 | Dorado |

- **Entry:** `(0, 0,1, 0)`. **Exit:** `(42, 0,6, 0)`, al borde este de META.
- La plataforma de CP2 se llama `PlataformaCP2` para no chocar con el nodo del
  checkpoint `CP2`.
- **KillZone local:** centro `(21, −6, 0)`, tamaño `80 × 2 × 40`.

## 4. Saltos

| # | Tramo | Hueco | Desnivel | % del alcance | ¿Válido? |
|---|---|---:|---:|---:|---|
| B1 | CP2 → J1 | 2,0 m | 0,0 m | 48,9 % | Sí |
| B2 | J1 → M3 (extremo cercano) | 2,0 m | 0,0 m | 48,9 % | Sí, con M3 en pausa |
| B3 | M3 (extremo lejano) → isla | 2,0 m | 0,0 m | 48,9 % | Sí, con M3 en pausa |
| B4 | Isla → J2 | 2,0 m | **+0,5 m** | 54,9 % del alcance con +0,5 m | Sí (2,0 < 3,64) |
| B5 | J2 → M4 | 2,0 m | 0,0 m | 48,9 % | Sí, con M4 en pausa |
| B6 | M4 → META | 2,0 m | 0,0 m | 48,9 % | Sí, con M4 en pausa |

- M3: `travel = (4, 0, 0)`, `centered = false`, `speed = 2,0`, `pause = 1,0 s`.
  Extremo cercano en X = 11; extremo lejano en X = 18.
- M4: `travel = (0, 0, 4)`, `centered = true`, `speed = 1,5`,
  `pause = 0,75 s`, `phase = 0,5`, `smooth = false`.
- Las pausas (1,0 s y 0,75 s) superan el tiempo de salto (0,68 s).
- El único desnivel es B4 (+0,5 m): 39,1 % de la altura máxima y 54,9 % del
  alcance disponible con esa subida.

## 5. Checkpoints, rieles y meta

- **CP2:** centro de `PlataformaCP2`, en `(2, 0, 0)`.
- **CP3:** centro de la isla, en `(22,5, 0, 0)`, lejos del borde.
- Ambos usan `checkpoint_l2.tscn`: luz, partículas y sonido, con la lógica de
  respawn de `Checkpoint`.
- **Rieles flotantes:** tiras violetas de 4 m bajo la trayectoria de M3 y M4,
  sin suelo. Los postes de 1 m llegan justo a la cara inferior de cada móvil:
  - `RailM3` en `(14,5, −1,5, 0)`, yaw 0; postes de −1,5 a −0,5.
  - `RailM4` en `(34,5, −1,0, 0)`, yaw 90; postes de −1,0 a 0,0.
- **META:** `level_goal_l2.tscn` sobre la plataforma META, en `(40, 0,5, 0)`.
  Portal dorado, luz y sonido de victoria; carga `levels/level_3.tscn` o
  muestra «Nivel 3 próximamente». El borde de la plataforma usa el material
  dorado `mat_goal.tres`.
- **Caída:** la KillZone local está en Y = −6, muy por debajo de los rieles.

## 6. Cómo se edita

- `parkour_b_platforms()`: plataformas fijas. META puede llevar
  `"edge_material"` para usar el borde dorado.
- `parkour_b_moving_platforms()`: M3 y M4.
- `parkour_b_checkpoints()`: CP2 y CP3.
- `parkour_b_rails()`: rieles y postes.
- `parkour_b_jumps()`: saltos validados por el constructor.
- `parkour_b_goals()`: posición de la meta.

En el editor, activa `Regenerate` en el nodo raíz `ParkourB`. En el juego la
sección se reconstruye al iniciar.

## 7. Pruebas

Verificación headless de `levels/_verify_phase_6.tscn`: **257 comprobaciones,
0 fallos**.

Se comprobó:

- Las cinco plataformas, sus tamaños, superficies y bordes (naranja, dorado y
  violeta en los móviles).
- M3 y M4: recorrido, velocidad, pausa, `phase`, `centered`, `smooth = false`,
  extremos de la cinemática y borde violeta.
- Los seis saltos B1–B6 y los huecos calculados desde los bordes reales.
- B4 con +0,5 m: alcance disponible 3,64 m frente a un hueco de 2,0 m.
- CP2 y CP3 en el centro de sus plataformas, con luz, partículas y sonido.
- Rieles flotantes: tira de 4 m, postes de 1 m y altura correcta hasta la cara
  inferior del móvil.
- La meta sobre META: capa, máscara, nivel siguiente, mensaje, sonido, portal
  y luz.
- La KillZone local en Y = −6.
- La escena de prueba: Player sobre CP2, nivel registrado, checkpoint inicial
  y sin caída al vacío tras 20 frames de física.

Además:

- `levels/level_1.tscn` en headless: sin errores; los dos parkours del Nivel 1
  siguen validando sus saltos.
- Fase 4: **355 comprobaciones, 0 fallos**. Fase 5: **89 comprobaciones,
  0 fallos**.
- `parkour_b.tscn` y su escena de prueba cargan sin errores.

## 8. Notas para la siguiente fase

La Fase 7 monta el nivel completo:

- `levels/level_2.tscn` con las cuatro secciones y un `LevelAssembler`.
- Alineación por marcadores: cada Entry se coloca en la Exit anterior más
  `(1,5, 0, 0)`. La Entry de Parkour B quedará en X = 28,5 respecto a Maze 2.
- `scripts/levels/level_2.gd`: Player en el SpawnPoint del Laberinto 1,
  registro del nivel y KillZone global de seguridad en Y = −30.
- La meta de Parkour B ya está integrada; la Fase 7 solo debe verificar que el
  recorrido completo encadena sin escalones ni huecos.
