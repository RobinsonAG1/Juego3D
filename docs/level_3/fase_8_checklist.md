# Nivel 3 — Fase 8: checklist final

Fecha: 2026-12-06
Estado: completado. El Nivel 3 está jugable de principio a fin.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Cerrar el Nivel 3 comprobando, sobre el nivel ensamblado y con un Player real
donde se puede, los siete criterios de aceptación del diseño (§9), además de
la cadena de niveles Nivel 1 → Nivel 2 → Nivel 3, y dejar constancia del
estado final.

## 2. Archivos de la fase

### Nuevos

- `scripts/tests/verify_l3_phase_8_checklist.gd`: verificación del checklist.
- `levels/_verify_l3_phase_8.tscn`: escena de arranque de la verificación.

### Modificados

- `docs/level_3/diseno.md`: §9 con los criterios marcados.

No se ha modificado ninguna escena ni script jugable en esta fase.

## 3. Recorrido completo

```
Nivel 1 ──meta──▶ Nivel 2 ──meta──▶ Nivel 3 «Las Minas de Cristal»
                                      │
                                      ├─ Laberinto 1 (palanca ─▶ rastrillo) ─▶ E
                                      ├─ Parkour A: Pad ▸ C1 ▸ C2 ▸ P2 ▸ C3 ▸ C4 ▸ P3 (CP1) ▸ pasarela
                                      │     └─ foso a Y = −2,5 con rampa de vuelta a la repisa
                                      ├─ Laberinto 2 (palanca ─▶ rastrillo) ─▶ E
                                      ├─ Parkour B: CP2 ▸ M5 ▸ C5 ▸ J1 ▸ isla (CP3) ▸ M6 ▸ J2 ▸ C6 ▸ C7 ▸ META
                                      │     └─ vacío real: KillZone local ─▶ CP2 / CP3
                                      └─ meta: «Nivel 4 próximamente»
```

- `project.godot` sigue arrancando en `res://levels/level_1.tscn`.
- La meta del Nivel 1 apunta a `level_2.tscn`; la del Nivel 2, a
  `level_3.tscn`; la del Nivel 3, a `level_4.tscn`, que aún no existe, así que
  muestra «Nivel 4 próximamente» y el nivel sigue cargado.
  *Actualizado en la Fase 7 del Nivel 4:* `level_4.tscn` ya existe y la meta
  del Nivel 3 lo carga. Las verificaciones de las Fases 6, 7 y 8 del Nivel 3
  comprueban ahora el cambio de nivel (Player del Nivel 4 en la S, en el
  suelo, con su checkpoint inicial). El mensaje solo se ve si falta la escena.
- Leyenda: C = frágil (borde cian), M = móvil (violeta), resto fijas
  (naranja), META dorada.

## 4. Criterios de aceptación (diseño §9)

| # | Criterio | Resultado | Evidencia (Fase 8 salvo que se indique) |
|---|---|---|---|
| 1 | Saltos obligatorios ≤ 49 % del alcance en llano y subidas ≤ 0,6 m | **Cumplido** | Física leída del prefab del Player (salto 7,5, gravedad 22, correr 6). Los 16 saltos (A1–A7, B1–B9) ≤ 48,9 %; subidas máximas +0,5 m (B3, B4) y alcanzables con el desnivel real. Las pausas de M5 y M6 (0,8 s) superan los 0,68 s de un salto. |
| 2 | Ninguna frágil precede a una móvil; ningún checkpoint sobre frágil | **Cumplido** | En el orden de piezas de ambos parkours, tras C1–C7 nunca viene una M; como máximo 2 frágiles seguidas. Un rayo bajo CP1, CP2 y CP3 en el nivel ensamblado choca con una `LevelPlatform` fija, no con una `CrumblingPlatform`. |
| 3 | Toda frágil se cruza andando antes de que caiga | **Cumplido** | Leído de los 7 nodos reales: (3 − 0,5) m / 4 m/s = 0,625 s < 0,7 s. Un Player **andando** (sin correr) cruza C1–C4 hasta la pasarela y C6–C7 hasta META sin caer y sin respawns. |
| 4 | Las frágiles se restauran al reaparecer | **Cumplido** | Tras caer desde C5 y desde C6, la frágil ya está sólida y en reposo al reaparecer. Con las 7 frágiles caídas a la vez, un respawn las restaura todas. |
| 5 | Sin la palanca la E es inalcanzable; con ella el rastrillo se abre y sigue abierto tras un respawn | **Cumplido** | En los mapas de ambos laberintos: sin palanca no hay camino S→E; la palanca se alcanza con el rastrillo cerrado y queda fuera del camino principal; 0 bucles y 4 cruces en el recorrido. En el nivel: un rayo confirma que el rastrillo cerrado corta el paso; el Player activa la palanca al tocarla, el rastrillo se abre (rayo libre) y sigue abierto tras un respawn, en los dos laberintos. |
| 6 | Caer en Parkour A no penaliza; caer en Parkour B reaparece en CP2/CP3 | **Cumplido** | A: el Player pisa C1, cae al foso (Y = −2,5, en el suelo), camina hasta la rampa y sube a la repisa sin ningún respawn. B: cayendo desde C5 reaparece en CP2 (2,07 s) y desde C6 en CP3 (2,13 s), en la posición del checkpoint. |
| 7 | La meta del Nivel 2 carga el Nivel 3 y la del Nivel 3 muestra «Nivel 4 próximamente» | **Cumplido** | La meta del Nivel 1 lleva al Nivel 2. Al tocar la meta del Nivel 2 se carga `level_3.tscn`: Player en la S, en el suelo y con farol; el GameManager registra el nivel y su checkpoint inicial. La meta del Nivel 3 muestra «Nivel 4 próximamente» y el nivel sigue cargado. |

Criterios generales de la visión de conjunto, ya cubiertos en fases previas y
repetidos aquí: camino S→E en cada laberinto, 0 bucles, ≥ 3 cruces en el
recorrido, palanca fuera del camino principal y rastrillo imprescindible;
pausas de las móviles ≥ 0,68 s.

## 5. Verificación de la Fase 8

Verificación headless de `levels/_verify_l3_phase_8.tscn`:
**88 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

Orden de la prueba (un único Player real sobre `level_3.tscn`):

1. **Datos:** física del Player, 16 saltos, pausas, orden de frágiles y mapas
   de los dos laberintos.
2. **Nivel ensamblado:** un Player, una cámara, sin nodos de depuración;
   checkpoints sobre fijas.
3. **Palancas y rastrillos** de los dos laberintos, y respawn.
4. **Cruces andando** del Parkour A y del tramo final del Parkour B.
5. **Caída en el foso** del Parkour A y vuelta por la rampa.
6. **Respawns** del Parkour B en CP2 y CP3, y restauración de las frágiles.
7. **Meta del Nivel 3.** El paso 4 ya lleva al jugador andando hasta la meta
   (también se comprueba); para ver el mensaje desde cero la prueba rearma la
   meta, que solo se dispara una vez.
8. **Cadena de niveles:** meta del Nivel 1, y meta del Nivel 2 cargando el
   Nivel 3 (con un nodo vacío como escena actual para que el cambio de escena
   no destruya la prueba).

Al salir, Godot avisa de que `victory_chime.wav` sigue en uso (el sonido de la
meta del Nivel 2, que suena mientras se cambia de escena). Es el mismo aviso
conocido de las Fases 2, 6 y 8 del Nivel 2: solo aparece en las pruebas y no
afecta al juego.

## 6. Regresiones completas

| Verificación | Comprobaciones | Fallos |
|---|---:|---:|
| Nivel 3, Fase 2 — prefabs (frágil, palanca, rastrillo, farol) | 100 | 0 |
| Nivel 3, Fase 3 — Laberinto 1 | 98 | 0 |
| Nivel 3, Fase 4 — Parkour A | 223 | 0 |
| Nivel 3, Fase 5 — Laberinto 2 | 102 | 0 |
| Nivel 3, Fase 6 — Parkour B | 233 | 0 |
| Nivel 3, Fase 7 — ensamblado y partida completa | 64 | 0 |
| Nivel 3, Fase 8 — checklist final | 88 | 0 |
| **Total Nivel 3** | **908** | **0** |
| Nivel 2, Fases 2 a 8 | — | 0 en todas |

Todas las verificaciones del Nivel 3 se ejecutaron con `--fixed-fps 60`; la
Fase 8 también a velocidad real (44 s reales, mismo resultado).

`level_1`, `level_2`, `level_3` y las 4 pruebas aisladas del Nivel 3
(`levels/level_3/tests/`) arrancan en headless sin errores.

## 7. Comandos útiles

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Checklist del Nivel 3 (unos segundos con --fixed-fps 60)
godot --headless --fixed-fps 60 --path . res://levels/_verify_l3_phase_8.tscn --quit-after 40000

# Arrancar el juego desde el Nivel 1
godot --path .
```

## 8. Estado final y notas

- El Nivel 3 está completo: dos laberintos con palanca y rastrillo, dos
  parkours con 7 frágiles y 2 móviles, tres checkpoints (CP1, CP2, CP3) más el
  spawn inicial, entorno de cueva con farol, kill zones y meta.
- Dificultad prevista 5/10: las frágiles añaden presión de tiempo, pero se
  cruzan andando; el castigo sigue siendo corto (foso sin penalización en A,
  respawn de unos 2 s en B).
- Tiempo del bot por el recorrido óptimo: 102,5 s (Fase 7); un jugador que
  explore los laberintos tardará más (objetivo del diseño, 4–6 min).
- La verificación automática no sustituye una pasada manual (F5 desde el
  Nivel 1 o F6 en `level_3.tscn`) para valorar: la visibilidad del haz de las
  palancas con la niebla, la lectura de los bordes cian, si se adivina hacia
  qué lado se detiene M6 y si el farol basta.
- No quedan escenas de depuración ni nodos temporales en el nivel final.
- Siguiente paso: el **Nivel 4**, cuya escena no existe todavía; su diseño
  está en `docs/level_4/`. *(Ensamblado en su Fase 7: ver
  `docs/level_4/fase_7_ensamblado.md`.)*

## 9. Historial de commits del Nivel 3

| Fase | Commit |
|---|---|
| 1 y 2 — diseño de los Niveles 3–5 y prefabs | `a0bcf16` |
| 3 — Laberinto 1 | `f6eb947` |
| 4 y 5 — Parkour A y Laberinto 2 (y foso del Nivel 2 corregido) | `cc56cb6` |
| 6 — Parkour B | `2057464` |
| 7 — ensamblado | `0b1575b` |
| 8 — checklist final | `ce7b4f0` |
