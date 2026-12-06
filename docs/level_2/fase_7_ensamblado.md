# Nivel 2 — Fase 7: ensamblado del nivel completo

Fecha: 2026-12-05
Estado: construido y verificado.

## 1. Objetivo

Unir las cuatro secciones del Nivel 2 en una sola escena jugable, encadenadas
por sus marcadores `Entry`/`Exit` con el desfase de media casilla, y arrancar
al jugador en el SpawnPoint del Laberinto 1 con un único entorno, una única luz
y una KillZone global de seguridad.

## 2. Archivos de la fase

### Nuevos

- `levels/level_2.tscn`: nivel completo con las cuatro secciones, el
  `Assembler`, el `Player`, el entorno de atardecer, el sol y la KillZone
  global.
- `scripts/levels/level_2.gd`: arranque del nivel (ensamblado, entorno, spawn,
  checkpoint inicial y KillZone global).
- `scripts/levels/level_assembler.gd`: `LevelAssembler`, encadenador genérico
  por marcadores.
- `scripts/tests/verify_phase_7_level_2.gd`: verificación automática.
- `levels/_verify_phase_7.tscn`: escena de arranque de la verificación.

### Reutilizados sin cambios

- Las cuatro secciones de `levels/level_2/` (`maze_1.tscn`, `parkour_a.tscn`,
  `maze_2.tscn`, `parkour_b.tscn`).
- `player.tscn`, `kill_zone.tscn`, `Level2Goal`, `GameManager`.
- El `LevelGoal` del Nivel 1 ya apuntaba a `res://levels/level_2.tscn`, así que
  el Nivel 1 carga el Nivel 2 sin tocar nada.

## 3. Ensamblado por marcadores

`LevelAssembler` recibe una lista de secciones y un desfase. La primera queda
fija; cada siguiente se desplaza para que su `Entry` quede en:

```
Entry_actual = Exit_anterior + offset
offset = (1,5, 0, 0)
```

`assemble()` es idempotente: recalcula la posición de cada sección desde el
Exit anterior, no acumula desplazamientos. Se ejecuta dos veces al arrancar
(una desde el `_ready` del propio Assembler y otra desde `level_2.gd`), lo que
también sirve de comprobación de idempotencia.

| Sección | Posición resultante | Entry | Exit |
|---|---|---:|---:|
| Maze1 | (0, 0, 0) | (0, 0,1, 0) | (45, 0,1, 24) |
| ParkourA | (46,5, 0, 24) | (46,5, 0,1, 24) | (81,5, 0,1, 24) |
| Maze2 | (86, 0, 24) | (83, 0,1, 24) | (113, 0,1, 36) |
| ParkourB | (114,5, 0, 36) | (114,5, 0,1, 36) | (156,5, 0,1, 36) |

La meta final queda en `(154,5, 0,5, 36)`, sobre la plataforma META de
Parkour B. Es el último elemento del recorrido: no hay que encadenar nada más.

## 4. Arranque del nivel

`level_2.gd` hace, en este orden:

1. Desactiva la física del `Player` durante un frame.
2. Ensambla las secciones y elimina los entornos y soles duplicados de cada
   una (se conserva solo el de `level_2.tscn`).
3. Espera un `physics_frame` para que el servidor de física sincronice las
   colisiones recién generadas por los laberintos.
4. Coloca al `Player` en `Maze1/Maze/Generated/SpawnPoint` con orientación
   este (`-90°`).
5. Calcula la KillZone global a partir de todos los `Entry`/`Exit`.
6. Registra el nivel y guarda el spawn como checkpoint inicial.
7. Reactiva la física del `Player`.

### Incidencia: deriva de 0,4 m en el primer frame

Al colocar al jugador en el mismo frame en que se generaban las colisiones,
el servidor de física todavía tenía los muros en transformaciones antiguas
(identidad). El primer `move_and_slide()` lo empujaba 0,4 m al oeste.

La solución es la del paso 1–3: física desactivada, espera de un
`physics_frame` y colocación después. La verificación comprueba que el jugador
se queda exactamente en el SpawnPoint tras 30 frames de física.

## 5. Entorno y KillZone

- **Entorno único:** cielo de atardecer (arriba azul oscuro, horizonte cálido),
  luz ambiental cálida, tonemap filmic y niebla suave (`fog_density = 0,006`).
- **Sol único:** `DirectionalLight3D` cálido con sombras.
- Los `WorldEnvironment` y `Sun` de las secciones se liberan al arrancar.
- **KillZone global:** centro `(78,25, −30, 18)`, tamaño `196,5 × 2 × 76`,
  capa 4 (triggers) y máscara 2 (jugador). Cubre todo el recorrido con 20 m de
  margen. Las KillZone locales de Parkour A (`Y = −15`) y Parkour B
  (`Y = −6`) siguen activas.

## 6. Cómo se edita

- Orden o desfase del encadenado: propiedades `sections` y `offset` del nodo
  `Assembler` en `level_2.tscn`.
- En el editor, activa `Assemble Now` en el Inspector del `Assembler` para
  previsualizar el encadenado.
- Entorno, sol y niebla: nodos `WorldEnvironment` y `Sun` de `level_2.tscn`.
- Altura de la KillZone global: constante `KILL_ZONE_Y` en `level_2.gd`.
- Las posiciones de las secciones no se escriben a mano: salen de los
  marcadores.

## 7. Pruebas

Verificación headless de `levels/_verify_phase_7.tscn`: **78 comprobaciones,
0 fallos**.

Se comprobó:

- Que `level_2.tscn` carga y contiene las cuatro secciones.
- El `Assembler`: cuatro secciones, desfase `(1,5, 0, 0)` y posiciones
  resultantes `(0,0,0)`, `(46,5,0,24)`, `(86,0,24)` y `(114,5,0,36)`.
- Que cada `Entry` coincide con el `Exit` anterior más el desfase.
- Que `assemble()` devuelve `true` y es idempotente al repetirlo.
- Continuidad del suelo en X: Maze1 → Pad de Parkour A, pasarela → Maze2 y
  Maze2 → plataforma CP2, con todas las superficies en `Y = 0`.
- El `Player` en el SpawnPoint generado, mirando al este, sin caer y sin
  deriva tras 30 frames.
- `GameManager`: nivel registrado y checkpoint inicial en el spawn.
- Un único `WorldEnvironment` y un único sol, con niebla y sombras.
- La KillZone global: posición, tamaño, capa y máscara.
- Las KillZone locales de Parkour A y Parkour B.
- CP2 y CP3 en sus posiciones globales.
- La meta de Parkour B en `(154,5, 0,5, 36)`.

Regresiones:

- Fase 4: **355 comprobaciones, 0 fallos**.
- Fase 5: **89 comprobaciones, 0 fallos**.
- Fase 6: **257 comprobaciones, 0 fallos**.
- `levels/level_1.tscn` en headless: sin errores.

## 8. Notas para la siguiente fase

La Fase 8 es el checklist final del Nivel 2:

- Repasar el recorrido completo de principio a fin (laberintos, saltos,
  checkpoints, móviles y meta).
- Comprobar que el Nivel 1 encadena con el Nivel 2 y que la meta del Nivel 2
  muestra «Nivel 3 próximamente».
- Revisar que no queden nodos de depuración ni escenas de prueba mal
  registradas.
- Documentar el resultado final.
