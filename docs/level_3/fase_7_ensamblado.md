# Nivel 3 — Fase 7: ensamblado del nivel completo

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Unir las cuatro secciones en `levels/level_3.tscn` y comprobar que el Nivel 3
se juega de principio a fin. Desde esta fase la meta del Nivel 2 carga el
Nivel 3.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_3.tscn` | Maze1, ParkourA, Maze2, ParkourB, `Assembler`, Player, entorno de cueva, luna y KillZone global |
| `scripts/levels/level_3.gd` | Arranque del nivel: ensamblado, entorno único, farol, Player en el SpawnPoint, KillZone global y checkpoint inicial |
| `scripts/tests/verify_l3_phase_7_level_3.gd` + `levels/_verify_l3_phase_7.tscn` | Verificación del ensamblado y partida completa con bot |

### Modificados

| Archivo | Cambio |
|---|---|
| `scripts/tests/verify_phase_2_prefabs.gd` (Nivel 2) | La meta ya no muestra el mensaje: comprueba que carga `level_3.tscn` |
| `scripts/tests/verify_phase_8_checklist.gd` (Nivel 2) | Ídem, y que el Player del Nivel 3 aparece en la S |
| `scripts/tests/verify_l3_phase_2_prefabs.gd` | Mide los tiempos de la frágil en tiempo de juego (ver §5) |
| `docs/level_2/fase_8_checklist.md` | La meta del Nivel 2 ya carga el Nivel 3 |

`level_assembler.gd`, `level_2.gd` y las secciones **no cambian**. El diseño
mencionaba un `level_runner.gd` común; no existe en el proyecto, así que
`level_3.gd` sigue el patrón de `level_2.gd` y añade el farol.

## 3. Cómo arranca el nivel

1. Congela la física del Player y le añade el farol (`lantern.tscn`).
2. `Assembler.assemble()` encadena las secciones: cada Entry queda 1,5 m
   después de la Exit anterior. Es idempotente.
3. Borra los `WorldEnvironment` y `Sun` de las secciones: queda solo la cueva
   del nivel (fondo negro azulado, ambiente 0,15, niebla 0,02, luna 0,25).
4. Espera un paso de física (colisiones generadas sincronizadas), coloca al
   Player en el SpawnPoint del Laberinto 1 y ajusta la KillZone global.
5. Registra el nivel y el checkpoint inicial, y reactiva al Player.

## 4. Posiciones resultantes

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Maze1 | (0, 0, 0) | (51, 0,1, 30) |
| ParkourA | (52,5, 0, 30) | (93,5, 0,1, 30) |
| Maze2 | (98, 0, 30) | (131, 0,1, 48) |
| ParkourB | (132,5, 0, 48) | (189,5, 1,1, 48) |

| Punto | Mundo |
|---|---|
| Spawn | (0, 0,1, 0) |
| CP1 | (85,5, 0, 30) |
| CP2 | (134,5, 0, 48) |
| CP3 | (160, 1, 48) |
| Meta | (187,5, 1, 48) |

KillZones: la global a Y = −30, de X −20 a 209,5 y Z −20 a 68 (marcadores
± 20 m), la de seguridad del Parkour A (−15) y la local del Parkour B (−6).

## 5. Pruebas

Verificación headless de `levels/_verify_l3_phase_7.tscn`:
**64 comprobaciones, 0 fallos**, igual a velocidad real que con
`--fixed-fps 60`.

- **Ensamblado:** cada sección en su origen; cada Entry = Exit anterior +
  (1,5, 0, 0); repetir el ensamblado no mueve nada; un único entorno, una
  única luz direccional, un Player y una cámara; CP1, CP2, CP3 y meta en sus
  posiciones; meta hacia el Nivel 4; 7 frágiles y 2 móviles; palancas sin
  activar y rastrillos cerrados; 3 KillZones y la global cubriendo todo.
- **Inicio:** Player en el SpawnPoint sin deriva tras 30 pasos, en el suelo,
  con farol; nivel y checkpoint inicial registrados.
- **Uniones:** en los tres empalmes (Laberinto 1 → Parkour A, Parkour A →
  Laberinto 2, Laberinto 2 → Parkour B) hay suelo a Y = 0 a ambos lados del
  borde y la cápsula del jugador cruza sin chocar.
- **Partida completa con un Player real** (bot con `Input.action_press`):
  1. **Laberinto 1:** sigue el recorrido S → palanca → E (67 pasos en 21
     tramos rectos), activa la palanca al llegar y cruza el rastrillo abierto.
  2. **Parkour A:** corre desde la E y cruza las 4 frágiles hasta la
     pasarela; CP1 se activa.
  3. **Laberinto 2:** entra por la casilla abierta hasta la S y sigue
     S → palanca → E (29 pasos en 11 tramos).
  4. **Parkour B:** activa CP2, espera las pausas de M5 y M6, activa CP3 y
     llega a la META.
  5. La meta muestra «Nivel 4 próximamente» y el nivel sigue cargado.
  6. **Sin ningún respawn.** Tiempo del bot por el recorrido óptimo:
     **102,5 s** de juego (un jugador que explora tardará más; objetivo del
     diseño, 4–6 min).
- **Nivel 2 → Nivel 3:** las Fases 2 y 8 del Nivel 2 comprueban ahora que la
  meta carga `level_3.tscn`, que el GameManager lo registra y que el Player
  del Nivel 3 aparece en la S. Para que el cambio de escena no destruya la
  prueba, se pone antes un nodo vacío como escena actual.

### `--fixed-fps 60` y tiempos

Con `--fixed-fps 60` Godot avanza 1/60 s por fotograma sin esperar al reloj:
la partida completa (más de 100 s de juego) se verifica en unos 4 s reales.
La Fase 2 del Nivel 3 medía los tiempos de la frágil con el reloj real
(`Time.get_ticks_msec`) y en ese modo fallaba; ahora los mide en pasos de
física y da 0 fallos en ambos modos.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, Fases 2 a 6 | 100, 98, 223, 102 y 233 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las 4 pruebas aisladas del Nivel 3 en headless | Sin errores |

## 6. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l3_phase_7.tscn --quit-after 40000
```

Para jugarlo: abre `levels/level_3.tscn` y pulsa **F6**, o empieza en el
Nivel 1 (F5) y llega hasta aquí.

## 7. Notas para la Fase 8

- Queda el **checklist final** (`docs/level_3/diseno.md` §9): marcar cada
  criterio con su evidencia, como en el Nivel 2.
- Prueba manual en F5/F6: visibilidad del haz de las palancas con la niebla,
  lectura de los bordes cian, pausas de M6 y si el farol basta.
