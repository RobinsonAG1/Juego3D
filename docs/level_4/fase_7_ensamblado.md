# Nivel 4 — Fase 7: ensamblado del nivel completo

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §7.

## 1. Objetivo

Unir las cuatro secciones en `levels/level_4.tscn` y comprobar que el Nivel 4
se juega de principio a fin. Desde esta fase la meta del Nivel 3 carga el
Nivel 4.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_4.tscn` | Maze1, ParkourA, Maze2, ParkourB, `Assembler` (offset 1,5 m), Player, cielo de mañana, sol y KillZone global |
| `scripts/levels/level_4.gd` | Arranque del nivel: ensamblado, cielo y sol únicos, Player en el SpawnPoint, KillZone global y checkpoint inicial. Sin farol (es de día) |
| `scripts/tests/verify_l4_phase_7_level_4.gd` + `levels/_verify_l4_phase_7.tscn` | Verificación del ensamblado y partida completa con bot |

### Modificados (solo pruebas y documentación)

| Archivo | Cambio |
|---|---|
| `scripts/tests/verify_l3_phase_6_parkour_b.gd` | La meta del Nivel 3 ya no muestra el mensaje: comprueba que carga `level_4.tscn` y después sigue con los respawns |
| `scripts/tests/verify_l3_phase_7_level_3.gd` | Ídem al final de la partida completa, y que el Player del Nivel 4 aparece en la S |
| `scripts/tests/verify_l3_phase_8_checklist.gd` | Criterio 7: la meta del Nivel 3 carga el Nivel 4. Durante la prueba andando de C6-C7 la meta se desarma para no cambiar de nivel a mitad del checklist |
| `docs/level_3/fase_8_checklist.md` | La meta del Nivel 3 ya carga el Nivel 4 |

La meta del Nivel 3 (`level_goal_l3.tscn`) **no cambia**: ya apuntaba a
`res://levels/level_4.tscn`; mientras la escena no existía mostraba
«Nivel 4 próximamente». `level_assembler.gd` y las secciones tampoco cambian.

Las tres pruebas del Nivel 3 usan el mismo truco que las del Nivel 2 en su
día: un nodo vacío hace de escena actual, así `change_scene_to_file` libera
ese nodo y no la prueba.

## 3. Cómo arranca el nivel

1. Congela la física del Player.
2. `Assembler.assemble()` encadena las secciones: cada Entry queda 1,5 m
   después de la Exit anterior. Es idempotente.
3. Borra el `WorldEnvironment` y el `Sun` de cada sección: queda el cielo de
   mañana (niebla 0,003) y el sol cálido de `level_4.tscn`.
4. Tras un paso de física, coloca al Player en el SpawnPoint del Laberinto 1
   mirando a +X, ajusta la KillZone global (Y = −30) a los marcadores y
   registra el nivel con su checkpoint inicial.

## 4. Posiciones resultantes

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Maze1 | (0, 0, 0) | (51, 0,1, 30) |
| ParkourA | (52,5, 0, 30) | (91, 4,6, 30) |
| Maze2 | (95,5, 4,5, 30) | (134,5, 4,6, 54) |
| ParkourB | (136, 4,5, 54) | (192, 13,6, 54) |

| Punto | Mundo |
|---|---|
| Spawn | (0, 0,1, 0) |
| CP1 | (83, 4,5, 30) |
| CP2 | (138, 4,5, 54) |
| CP3 | (166,5, 8, 54) |
| Meta | (190, 13,5, 54) |

Coinciden con `diseno.md` §7 tras la corrección de la Fase 5 (la Entry del
Laberinto 2 en X = −3). La meta queda **13,5 m** por encima del spawn.

KillZones: la global (Y = −30, de X = −20 a 212 y de Z = −20 a 74), la de
seguridad del Parkour A (Y = −15, bajo el foso) y la local del Parkour B
(Y = −1,5 en el mundo). La del Parkour B empieza en X = 130, lejos del foso
del Parkour A (que acaba en X = 85).

## 5. Pruebas

Verificación headless de `levels/_verify_l4_phase_7.tscn`:
**77 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Ensamblado:** las 4 secciones en su origen; cada Entry a 1,5 m de la Exit
  anterior; ensamblar otra vez no mueve nada; un solo `WorldEnvironment`
  (cielo, niebla 0,003), un solo sol con sombras, un Player y una cámara;
  CP1, CP2, CP3 y la meta en sus posiciones; la meta lleva al Nivel 5 con
  «Nivel 5 próximamente» y está a Y = 13,5; 3 trampolines, 3 móviles (2 de
  ellos elevadores), 5 muros bajos y ninguna frágil; las 3 KillZones.
- **Inicio:** Player en el SpawnPoint sin deriva, en el suelo, sin farol,
  nivel registrado y checkpoint inicial.
- **Uniones** (Laberinto 1 → Parkour A a Y = 0; Parkour A → Laberinto 2 y
  Laberinto 2 → Parkour B a Y = 4,5): hay suelo a la misma altura a ambos
  lados del borde y la cápsula del jugador cruza sin chocar.
- **Partida completa con un Player real** (bot con `Input.action_press`):

| Tramo | Resultado | Tiempo acumulado |
|---|---|---:|
| Laberinto 1 andando (39 pasos, sin subirse a ningún muro bajo) | Llega a la E | 26,5 s |
| Parkour A: A1, T1 → P2, A3, E1 (abajo → arriba), CP1 | Sin caer al foso | 40,3 s |
| Laberinto 2 desde la pasarela por la casilla abierta, saltando W4 y W5 (21 pasos) | Llega a la E | 57,4 s |
| Parkour B: CP2, T2 → J2, M7, Isla (CP3), E2, T3 → J4, META | Meta: «Nivel 5 próximamente», sigue en el Nivel 4 | **84,6 s** |

Sin ningún respawn. El bot sigue el recorrido óptimo; un jugador que explore
los laberintos tardará más (objetivo del diseño: 4–6 min).

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 6 | 73, 111, 271, 110 y 240 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

Las fases 6, 7 y 8 del Nivel 3 suman comprobaciones (233, 65 y 89) porque
ahora verifican que se carga el Nivel 4. Al cerrar en headless aparece el
mismo aviso de audio de las fases anteriores (zumbido de los elevadores); no
afecta al juego.

## 6. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_7.tscn --quit-after 40000
```

Para jugarlo: abre `levels/level_4.tscn` y pulsa **F6**, o pulsa **F5** y
juega desde el Nivel 1.

## 7. Siguiente fase

Fase 8: **checklist final** del Nivel 4 sobre el nivel ensamblado (criterios
de `diseno.md` §9) y la cadena Nivel 1 → … → Nivel 4 → «Nivel 5 próximamente».
