# Nivel 2 — Fase 4: Parkour A («El Paso Seguro»)

Fecha: 2026-12-05
Estado: construido y verificado.

## 1. Objetivo

Construir el tutorial de parkour del Nivel 2 con dos plataformas móviles, un
foso sólido con rampa de regreso, CP1 y una pasarela de salida. Todo el
parkour queda a la misma altura (superficie en Y = 0) y los saltos obligatorios
se pueden hacer con la plataforma móvil en pausa.

## 2. Archivos de la fase

### Nuevos
- `scripts/levels/level_2_section.gd`: carga las tablas de `Level2Data` antes
  de construir la sección. Hereda toda la lógica de `ParkourSection`.
- `levels/level_2/parkour_a.tscn`: sección jugable con entorno, Entry, Exit y
  KillZone de seguridad.
- `levels/level_2/tests/test_parkour_a.tscn`: prueba aislada con Player.
- `scripts/levels/test_level_2_parkour_a.gd`: registro del nivel y checkpoint
  inicial de la prueba.
- `scripts/tests/verify_phase_4_parkour_a.gd`: verificación automática.
- `levels/_verify_phase_4.tscn`: escena de arranque de la verificación.

### Modificados de forma aditiva
- `scripts/levels/level_2_data.gd`: tablas de Parkour A y constantes de altura.
- `scripts/levels/parkour_section.gd`:
  - `moving_platform_table` y `moving_platform_scene`.
  - `rail_table`, `rail_scene` y `rail_post_scene`.
  - `floor_scene` para separar el suelo del foso de las plataformas con borde.
  - Las tablas nuevas están vacías por defecto y `floor_scene` usa la misma
    escena que antes; el Nivel 1 no cambia.

### Reutilizados sin cambios
- `moving_platform.gd` / `moving_platform.tscn`, `platform_l2.tscn`,
  `platform.tscn`, `ramp.tscn`, `rail.tscn`, `rail_post.tscn`,
  `checkpoint_l2.tscn`, `kill_zone.tscn`, `player.tscn` y `GameManager`.

## 3. Geometría

Coordenadas locales: Entry en X = 0, línea central Z = 0. La cara superior de
todas las plataformas queda en Y = 0; el foso está a Y = −2,5 (corregido el
2026-12-05; ver §8).

| Elemento | Tamaño X × Z | Centro X | Centro Z | Superficie | Borde |
|---|---|---:|---:|---:|---|
| Pad inicial | 4 × 4 | 2 | 0 | Y = 0 | Naranja |
| M1 (lanzadera) | 3 × 3 | 7 | 0 | Y = 0 | Violeta |
| P2 | 4 × 4 | 16 | 0 | Y = 0 | Naranja |
| M2 (lateral) | 3 × 4 | 21,5 | 0 | Y = 0 | Violeta |
| P3 + CP1 | 4 × 4 | 27 | 0 | Y = 0 | Naranja |
| Pasarela | 6 × 3 | 32 | 0 | Y = 0 | Naranja |
| Repisa de la rampa | 4 × 3 | 2 | 3,5 | Y = 0 | Naranja |
| Foso | 29 × 12 | 14,5 | 0 | Y = −2,5 | Sin borde |

- **Entry:** (0, 0,1, 0). **Exit:** (35, 0,1, 0).
- **P3 y pasarela son continuas:** P3 termina en X = 29 y la pasarela empieza
  en X = 29.
- **CP1:** en el centro exacto de P3, (27, 0, 0). Usa la variante del Nivel 2
  con luz, partículas y sonido; el respawn sigue usando el `global_transform`
  del checkpoint.
- **Foso:** suelo sólido de X = 0 a 29, Z ±6, con paredes de contención de
  2,5 m (de Y = −2,5 a Y = 0). La única salida del foso es la rampa del inicio.

## 4. Saltos

| # | Tramo | Hueco | Desnivel | % del alcance (4,09 m) | ¿Válido? |
|---|---|---:|---:|---:|---|
| A1 | Pad → M1 (extremo cercano) | 1,5 m | 0,0 m | 36,7 % | Sí, con M1 en pausa |
| A2 | M1 (extremo lejano) → P2 | 1,5 m | 0,0 m | 36,7 % | Sí, con M1 en pausa |
| A3 | P2 → M2 | 2,0 m | 0,0 m | 48,9 % | Sí, con M2 en pausa |
| A4 | M2 → P3 | 2,0 m | 0,0 m | 48,9 % | Sí, con M2 en pausa |
| A5 | P3 → pasarela | 0,0 m | 0,0 m | 0 % | Continuo |

- M1: `travel = (4, 0, 0)`, `centered = false`, `speed = 1,5`, `pause = 1,0 s`.
  En el extremo cercano su borde está en X = 5,5; en el lejano, en X = 12,5.
- M2: `travel = (0, 0, 4)`, `centered = true`, `speed = 1,5`, `pause = 0,75 s`.
  Su extensión en X es fija (20 a 23), así que los huecos de 2,0 m no cambian
  con el movimiento lateral.
- Las pausas (1,0 s y 0,75 s) superan el tiempo de salto (0,68 s). La deriva
  teórica es 1,02 m, pero en los saltos obligatorios la plataforma está quieta.
- `smooth = false` en ambas para que la velocidad sea constante y predecible.

## 5. Foso, rampa y rieles

- **Rampa:** 3 m de ancho, `run = 5,5 m`, `rise = 2,5 m`, pendiente de 24,4°
  (límite 25°). Está dentro del foso: arranca en `(9,5, −2,5, 3,5)` y sube
  hacia el oeste (yaw 180°) hasta el borde este de la repisa (X = 4, Y = 0).
  Ocupa Z ∈ [2, 5], fuera del paso de M1 (Z ≤ 1,5).
- **Repisa:** 4 × 3 m pegada al lado +Z del pad inicial. La rampa solo conecta
  con el inicio; desde el foso no se puede subir a P2, P3 ni a la pasarela.
  Desde la parte alta de la rampa sí se puede saltar a M1, que es el siguiente
  paso del recorrido.
- **Rieles:** una tira emisiva en el suelo del foso bajo la trayectoria de M1
  (X = 7 a 11) y de M2 (Z = −2 a 2), con un poste de 1 m en cada extremo.
  Son decorativos y no tienen colisión.
- **KillZone de seguridad:** en Y = −15, tamaño 50 × 2 × 20. No es una muerte
  inmediata: solo recoge al jugador si sale del foso o de la pasarela.

## 6. Cómo se edita

Las medidas y las tablas están en `scripts/levels/level_2_data.gd`:

- `parkour_a_platforms()`: pad, P2, P3, pasarela, repisa, foso y paredes.
- `parkour_a_ramps()`: rampa de regreso.
- `parkour_a_moving_platforms()`: M1 y M2.
- `parkour_a_checkpoints()`: CP1.
- `parkour_a_rails()`: rieles y postes.
- `parkour_a_jumps()`: saltos que valida el constructor.

`Level2Section` aplica esas tablas antes de construir. En el editor, activa
`Regenerate` en el nodo raíz `ParkourA` para previsualizar los cambios. En el
juego la sección se reconstruye automáticamente al iniciar.

## 7. Pruebas

Verificación headless de `levels/_verify_phase_4.tscn`: **355 comprobaciones,
0 fallos**.

Se comprobó:

- Las 14 entradas de plataformas/estructuras y las 7 paredes.
- Posiciones, tamaños, alturas de superficie y capas de colisión.
- Bordes naranjas en plataformas estables; sin borde en foso y paredes.
- M1 y M2: tamaño, recorrido, velocidad, pausa, `centered`, `smooth = false`,
  borde violeta y cinemática en los dos extremos.
- Los cinco saltos A1–A5 y los huecos calculados desde los bordes reales.
- CP1 en el centro de P3, con sonido, luz y partículas.
- La rampa: 4,5 × 2,0 m, 24,0°, y su borde alto coincide con la repisa.
- Rieles: tiras de 4 m, postes de 1 m en los extremos y giro correcto de M2.
- La KillZone de seguridad en Y = −15.
- La escena de prueba: Player sobre el pad, nivel registrado, checkpoint
  inicial y sin caída al foso tras 20 frames de física.

Además:

- `levels/level_1.tscn` en headless: sin errores; los dos parkours del Nivel 1
  siguen validando sus saltos.
- `levels/_verify_phase_3.tscn`: **92 comprobaciones, 0 fallos**.

## 8. Notas para la siguiente fase

- La Exit de Parkour A queda en (35, 0,1, 0). El ensamblador colocará la Entry
  del Laberinto 2 en `Exit + (1,5, 0, 0)`, es decir, en X = 36,5.
- El Laberinto 2 es la siguiente sección: mapa de 11 × 7, entrada abierta en la
  segunda fila y CP2 después de su salida.
- La meta del Nivel 2 y el ensamblado final se reservan para las fases 7–8.

## 8. Corrección del foso (2026-12-05)

Al construir el Parkour A del Nivel 3 se detectó que el foso original no tenía
salida. Una sonda con un Player real lo confirmó:

- Con el foso a −2 m y plataformas de 0,5 m quedaban 1,5 m libres bajo ellas;
  el jugador mide 1,8 m y no podía pasar bajo el Pad.
- El borde bajo de la rampa (Z = 8,5) estaba en un pasillo cuya única entrada
  quedaba debajo de la propia rampa. El jugador se detenía en Z = 5,36.

Como el Parkour A no tiene KillZone de muerte, quien caía al foso no podía
seguir jugando. Cambios en `level_2_data.gd`:

- `PIT_TOP_Y = −2,5` (y `PIT_CENTER_Y`, `PIT_WALL_CENTER_Y`, `PIT_WALL_HEIGHT`).
  Quedan 2,0 m libres bajo las plataformas, así que el jugador también pasa
  bajo M1 sin que lo empuje. Sigue sin poder salir saltando (1,28 m).
- Rampa nueva dentro del foso (ver §5) y repisa de 4 × 3 m.
- Se eliminan `FosoRampa` y las paredes `ParedRampaSur/Oeste/Este`; la pared
  sur cubre ahora los 29 m del foso.
- Los rieles bajan con el suelo del foso (Y = −2,45).

Verificación: la Fase 4 y el checklist de la Fase 8 hacen ahora que un Player
real caiga al foso, camine hasta el pie de la rampa, la suba hasta la repisa y
vuelva al pad sin respawn. Ambas pasan con 0 fallos.

