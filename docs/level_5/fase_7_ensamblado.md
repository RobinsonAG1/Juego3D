# Nivel 5 — Fase 7: ensamblado del nivel completo

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §7.

## 1. Objetivo

Unir las cuatro secciones en `levels/level_5.tscn` y que la meta del Nivel 4
lleve a él. Se comprueba la partida completa, de la S del Laberinto 1 a la
meta final de la CUMBRE, y la vuelta al Nivel 1.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_5.tscn` | Laberinto 1, Parkour A, Laberinto 2 y Parkour B, `Assembler` (desfase 1,5 m), Player, cielo del eclipse, sol y KillZone global |
| `scripts/levels/level_5.gd` | Igual que `level_4.gd`: ensambla, deja un único cielo y sol, coloca al Player en la S, crea la KillZone global y registra el nivel |
| `scripts/tests/verify_l5_phase_7_level_5.gd` + `levels/_verify_l5_phase_7.tscn` | Verificación automática con bot |

### Modificados (solo pruebas y documentación)

| Archivo | Cambio |
|---|---|
| `scripts/tests/verify_l4_phase_6_parkour_b.gd` | La meta del Nivel 4 ya carga el Nivel 5: comprueba el cambio de escena en lugar del mensaje |
| `scripts/tests/verify_l4_phase_7_level_4.gd` | Ídem, al final de la partida completa |
| `scripts/tests/verify_l4_phase_8_checklist.gd` | Ídem: el Nivel 5 arranca con el Player en la S y su checkpoint inicial |
| `docs/level_4/fase_8_checklist.md` | Nota sobre el cambio |
| `docs/level_5/diseno.md` | Posiciones resultantes corregidas (§7) |

La meta del Nivel 4 (`level_goal_l4.tscn`) no cambia: ya apuntaba a
`level_5.tscn`. El mensaje «Nivel 5 próximamente» solo se vería si faltara
la escena. `level_assembler.gd` y las secciones tampoco cambian.

Para probar el cambio de escena sin perder la prueba, se usa la técnica de la
Fase 7 del Nivel 4: un nodo vacío hace de escena actual y es el que libera
`change_scene_to_file`.

## 3. Cómo arranca el nivel

1. El Player se congela un paso de física mientras las secciones generan sus
   colisiones.
2. El `Assembler` encadena las secciones: cada Entry queda 1,5 m después del
   Exit anterior.
3. Se borran los cielos y soles de los dos parkours y queda solo el de
   `level_5.tscn`, el mismo ambiente del eclipse.
4. El Player se coloca en el SpawnPoint del Laberinto 1, mirando a +X.
5. La KillZone global (Y = −30) se ajusta a los marcadores con 20 m de margen.
   Las KillZones locales de los parkours (Y = −6 de cada sección) siguen ahí.
6. Se registran el nivel y el checkpoint inicial. No hay farol.

## 4. Posiciones resultantes

| Sección | Origen en el mundo | Exit en el mundo |
|---|---|---|
| Laberinto 1 | (0, 0, 0) | (57, 0,1, 30) |
| Parkour A | (58,5, 0, 30) | (109, 3,6, 30) |
| Laberinto 2 | (**113,5**, 3,5, 30) | (152,5, 3,6, 54) |
| Parkour B | (**154**, 3,5, 54) | (241,5, 9,6, 54) |

| Punto | Mundo | Protege |
|---|---|---|
| Spawn | (0, 0,1, 0) | Laberinto 1 |
| CP1 | (60,5, 0, 30) | Saltos, barredora y frágiles del Parkour A |
| CP2 | (101,5, 3,5, 30) | Tras el péndulo del Bastión |
| CP3 | (110,5, 3,5, 30) | Pinchos del Laberinto 2 |
| CP4 | (156, 3,5, 54) | Lanzadera, barredora y elevador |
| CP5 | (194,5, 6,5, 54) | Frágiles y trampolín |
| CP6 | (221, 9,5, 54) | Péndulos de la Puerta del Eclipse |
| Meta final | (238,5, 9,5, 54) | — |

**Diferencia con el diseño:** el Laberinto 2 y el Parkour B quedan **1,5 m
antes** que en la tabla del diseño. Su Entry está en el centro de la casilla
de entrada (−3), no en el borde (−4,5), como se explicó en la Fase 5. Así el
borde oeste del Laberinto 2 toca justo el final de la Pasarela. Las alturas
no cambian: 0 → 3,5 → 9,5 m.

## 5. Pruebas

Verificación headless de `levels/_verify_l5_phase_7.tscn`:
**105 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (138 s reales).

La primera pasada a velocidad real falló en la vuelta al Nivel 1, por un
fallo de la prueba y no del juego. La espera contaba fotogramas de proceso,
y en headless a velocidad real van mucho más rápido que 60 por segundo: la
prueba dejaba de esperar antes de los 6 s de la meta. Ahora cuenta pasos de
física, que siempre son 1/60 s de juego. Se corrigió igual en las pruebas
adaptadas del Nivel 4.

- **Ensamblado:**
  - Cada sección en su origen y cada Entry 1,5 m después del Exit anterior.
    El ensamblador es idempotente.
  - Un solo cielo del eclipse y un solo sol frío; un Player y una cámara.
  - CP1–CP6 y la meta final en el mundo. La meta vuelve al Nivel 1 con su
    mensaje y está 9,5 m sobre el spawn.
  - Piezas: 2 trampolines, 2 móviles (1 elevador), 5 frágiles, 3 muros
    bajos, la palanca y el rastrillo del Laberinto 1, y 7 peligros
    (2 barredoras, 3 péndulos, 2 pinchos).
  - 3 KillZones: la global cubre todo con margen y las locales quedan bajo
    los suelos de los laberintos.
- **Inicio:** Player en la S sin deriva, en el suelo y sin farol; nivel y
  checkpoint registrados; rastrillo cerrado.
- **Uniones:** en las tres hay suelo a la misma altura a ambos lados del
  borde, y la cápsula del jugador las cruza sin chocar.
- **Partida completa con un Player real** (bot con `Input.action_press`):

| Tramo | Qué hace el bot | Termina a los |
|---|---|---:|
| Laberinto 1 andando | 93 pasos sin subirse a los muros bajos. La palanca abre el rastrillo a los 30,4 s | 61,0 s |
| Parkour A | CP1, A1, barredora, frágiles, T1 al Bastión, péndulo, CP2 y Pasarela | 73,5 s |
| Laberinto 2 andando | Entra a ras de la Pasarela (CP3) y cruza los dos pinchos cronometrándolos | 100,5 s |
| Parkour B | CP4, M8, barredora, E3 (CP5), frágiles, T2 a la Puerta (CP6), los dos péndulos y B12 | **128,2 s** |
| Meta final | «¡Has completado los 5 niveles!» y, a los 6 s, el Nivel 1, con el mensaje aún en pantalla | — |

Toda la partida, sin atajos, se hace sin un solo golpe ni respawn en
**2 min 8 s** de juego.

- **Enlace con el Nivel 4:** la meta del Nivel 4 carga el Nivel 5, que
  arranca con el Player en la S, en el suelo, sin farol y con su checkpoint
  inicial.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 106 comprobaciones, 0 fallos (6, 7 y 8 ya cargan el Nivel 5) |
| Nivel 5, fases 2 a 6 | 114, 180, 234, 139 y 367 comprobaciones, 0 fallos |
| `level_1` a `level_5` y las pruebas aisladas de los Niveles 3, 4 y 5 | Sin errores |

La Fase 8 del Nivel 4 pasa de 104 a 106 comprobaciones: en lugar del mensaje
comprueba que el Nivel 5 arranca con el Player en la S y con su checkpoint
inicial.

## 6. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_7.tscn --quit-after 90000
```

Para jugarlo: abre `levels/level_5.tscn` y pulsa **F6**, o empieza desde el
Nivel 1 con **F5** y llega hasta aquí.

## 7. Siguiente fase

Fase 8: **checklist final del Nivel 5** con los criterios de aceptación de
[diseno.md](diseno.md) §10 sobre el nivel ensamblado: saltos, ventanas de los
peligros, respawns por tramo, palanca obligatoria, las dos formas de cruzar
el Laberinto 2 y la cadena completa Nivel 1 → … → Nivel 5 → Nivel 1.
