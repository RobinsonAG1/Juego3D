# Nivel 4 — Fase 8: checklist final

Fecha: 2026-12-06
Estado: completado. El Nivel 4 está jugable de principio a fin.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Cerrar el Nivel 4 comprobando, sobre el nivel ensamblado y con un Player real
donde se puede, los siete criterios de aceptación del diseño (§9), además de
la cadena de niveles Nivel 1 → Nivel 2 → Nivel 3 → Nivel 4 → «Nivel 5
próximamente», y dejar constancia del estado final.

## 2. Archivos de la fase

### Nuevos

- `scripts/tests/verify_l4_phase_8_checklist.gd`: verificación del checklist.
- `levels/_verify_l4_phase_8.tscn`: escena de arranque de la verificación.

### Modificados

- `docs/level_4/diseno.md`: §9 con los criterios marcados.

No se ha modificado ninguna escena ni script jugable en esta fase.

## 3. Recorrido completo

```
Nivel 1 ──meta──▶ Nivel 2 ──meta──▶ Nivel 3 ──meta──▶ Nivel 4 «Los Jardines Colgantes»
                                                        │
                                                        ├─ Laberinto 1 (Y = 0): 3 muros bajos opcionales ─▶ E
                                                        ├─ Parkour A: Pad ▸ P1 (T1) ▸ P2 ▸ P3 ▸ E1 ▸ P4 (CP1) ▸ pasarela
                                                        │     └─ foso a Y = −2,5 con rampa de vuelta a la repisa
                                                        ├─ Laberinto 2 (Y = 4,5): 2 muros bajos opcionales ─▶ E
                                                        ├─ Parkour B: CP2 ▸ J1 (T2) ▸ J2 ▸ M7 ▸ Isla (CP3) ▸ E2 ▸ J3 (T3) ▸ J4 ▸ META
                                                        │     └─ vacío real: KillZone local ─▶ CP2 / CP3
                                                        └─ meta (Y = 13,5): «Nivel 5 próximamente»
```

- `project.godot` sigue arrancando en `res://levels/level_1.tscn`.
- La meta del Nivel 3 carga `level_4.tscn`; la del Nivel 4 apunta a
  `level_5.tscn`, que aún no existe, así que muestra «Nivel 5 próximamente» y
  el nivel sigue cargado.
  *Actualizado en la Fase 7 del Nivel 5:* `level_5.tscn` ya existe y la meta
  del Nivel 4 lo carga. Las verificaciones de las Fases 6, 7 y 8 del Nivel 4
  comprueban ahora el cambio de nivel (Player del Nivel 5 en la S, en el
  suelo, con su checkpoint inicial). El mensaje solo se ve si falta la escena.
- Leyenda: T = trampolín (borde lima), E = elevador (violeta con flecha y
  zumbido), M = lanzadera (violeta), resto fijas (naranja), META dorada.

## 4. Criterios de aceptación (diseño §9)

| # | Criterio | Resultado | Evidencia |
|---|---|---|---|
| 1 | Saltos normales ≤ 49 % del alcance en llano y subidas ≤ 0,6 m | **Cumplido** | Física leída del prefab del Player (salto 7,5, gravedad 22, correr 6). Los 11 saltos normales (A1, A3–A6, B1, B3–B6, B8) ≤ 48,9 %; subidas máximas +0,5 m (B4, B8), alcanzables con el desnivel real. Los 3 de trampolín (A2, B2, B7) se miden aparte (criterio 2). |
| 2 | Cada trampolín deja al jugador sobre su plataforma corriendo y andando; desde parado se relanza | **Cumplido** | Datos: vértice teórico 3,84 m; a +3 m llega a 5,20 m corriendo y 3,47 m andando (hueco 1 m, fondo 6 m). En el nivel, T1, T2 y T3: un solo lanzamiento, vértice 3,73 m; aterriza **2,74 m** dentro corriendo y **0,72 m** dentro andando (en P2, J2 y J4). Parado: 3 lanzamientos en 3,5 s sin deriva y sin bajar nunca de la plataforma. |
| 3 | Ningún salto pulsado tras el lanzamiento recorta la altura | **Cumplido** | El Player bloquea el salto 0,15 s tras `launch()`. Parado en T1, T2 y T3 y pulsando salto en pasos alternos durante los 20 primeros pasos desde el lanzamiento, el vértice sigue en **3,73 m**. |
| 4 | Los elevadores se toman y se dejan en pausa; nunca hay que esperar sobre una móvil o frágil | **Cumplido** | Datos: E1 y E2 paran a ras de la fija de abajo (P3, Isla) y de la de arriba (P4, J3); pausas de 1,5 s (E1, E2) y 0,8 s (M7) ≥ 0,68 s de un salto. No hay frágiles en el nivel. En el nivel: se espera sobre P3, la Isla y J2 (fijas); E1 y E2 se toman con desplazamiento 0,000 al despegar y al aterrizar, y se dejan arriba con 1,500 y 2,000; encima se pasan 2,32 s (E1) y 2,82 s (E2), menos de medio ciclo. Sobre M7 se pasan 1,67 s (menos que recorrido + pausa, 2,8 s). CP1, CP2 y CP3 están sobre fijas. |
| 5 | Los laberintos se resuelven sin saltar muros bajos; saltándolos el recorrido baja de 117 a 81 m y de 111 a 63 m | **Cumplido** | Datos: recorridos de 117 / 81 m y 111 / 63 m; el recorrido andando no pisa ningún `=`. Con un Player real en el nivel: Laberinto 1 andando (39 pasos, 26,5 s, sin subirse a ningún muro) y saltando (27 pasos, 17,5 s, cima 0,80 m); Laberinto 2 andando (37 pasos, 25,5 s) y saltando (21 pasos, 13,7 s). Sin respawns. |
| 6 | Caer en Parkour A no penaliza; en Parkour B reaparece en CP2/CP3 | **Cumplido** | A: cayendo entre P2 y P3 y entre P3 y E1 el Player queda en el foso (Y = −2,5) y sube por la rampa a la repisa, sin respawn y sin cambiar el checkpoint. B: cayendo en B1 reaparece en CP2 en 1,35 s; en B5, en CP3 en 1,55 s; desde J4 (la caída más alta), en CP3 en 1,78 s. Siempre de pie en el checkpoint. |
| 7 | La meta del Nivel 3 carga el Nivel 4 | **Cumplido** | Al tocar la meta del Nivel 3 se carga `level_4.tscn`: Player en la S, en el suelo y sin farol; el GameManager registra el Nivel 4 con su checkpoint inicial. La meta del Nivel 1 lleva al Nivel 2 y la del Nivel 2 al Nivel 3. La meta del Nivel 4 muestra «Nivel 5 próximamente» y el nivel sigue cargado con el jugador a 13,5 m. |

## 5. Verificación de la Fase 8

Verificación headless de `levels/_verify_l4_phase_8.tscn`:
**104 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (167 s reales).

Orden de la prueba (un único Player real sobre `level_4.tscn`):

1. **Datos:** física del Player, 14 saltos, trampolines, pausas y paradas de
   las móviles, y recorridos de los dos laberintos.
2. **Nivel ensamblado:** un Player, una cámara, sin nodos de depuración ni
   frágiles; checkpoints sobre fijas.
3. **Trampolines** T1, T2 y T3 corriendo, andando y parados.
4. **Salto pulsado tras el lanzamiento** en los tres trampolines.
5. **Elevadores** E1 y E2 y **lanzadera** M7.
6. **Laberintos** andando y saltando muros, los dos.
7. **Caídas** al foso del Parkour A y **respawns** del Parkour B.
8. **Meta del Nivel 4.**
9. **Cadena de niveles:** metas de los Niveles 1 y 2, y meta del Nivel 3
   cargando el Nivel 4 (con un nodo vacío como escena actual para que el
   cambio de escena no destruya la prueba).

Detalle de la prueba: los checkpoints se activan una sola vez. CP3 ya se toca
al probar E2, así que antes de cada caída del Parkour B la prueba comprueba
que el checkpoint está activo y lo vuelve a guardar, como quedaría en una
partida que avanza de CP2 a CP3.

Al salir, Godot avisa de recursos de audio en uso (el zumbido de los
elevadores y el sonido de la meta). Es el aviso conocido de fases anteriores:
solo aparece en las pruebas headless y no afecta al juego.

## 6. Regresiones completas

| Verificación | Comprobaciones | Fallos |
|---|---:|---:|
| Nivel 4, Fase 2 — prefabs (trampolín y elevador) | 73 | 0 |
| Nivel 4, Fase 3 — Laberinto 1 | 111 | 0 |
| Nivel 4, Fase 4 — Parkour A | 271 | 0 |
| Nivel 4, Fase 5 — Laberinto 2 | 110 | 0 |
| Nivel 4, Fase 6 — Parkour B | 240 | 0 |
| Nivel 4, Fase 7 — ensamblado y partida completa | 77 | 0 |
| Nivel 4, Fase 8 — checklist final | 104 | 0 |
| **Total Nivel 4** | **986** | **0** |
| Nivel 3, Fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 | 0 |
| Nivel 2, Fases 2 a 8 | — | 0 en todas |

`level_1` a `level_4` y las 8 pruebas aisladas de los Niveles 3 y 4
(`levels/level_3/tests/` y `levels/level_4/tests/`) arrancan en headless sin
errores.

## 7. Comandos útiles

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Checklist del Nivel 4 (unos segundos con --fixed-fps 60)
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_8.tscn --quit-after 40000

# Arrancar el juego desde el Nivel 1
godot --path .
```

## 8. Estado final y notas

- El Nivel 4 está completo: dos laberintos de seto con 5 muros bajos
  opcionales, dos parkours con 3 trampolines, 2 elevadores y una lanzadera,
  tres checkpoints (CP1, CP2, CP3) más el spawn inicial, cielo de mañana,
  kill zones y meta a 13,5 m de altura.
- Dificultad prevista 6/10: el castigo sigue siendo corto (foso sin
  penalización en A, respawn de menos de 2 s en B).
- Tiempo del bot por el recorrido óptimo: 84,6 s (Fase 7); un jugador que
  explore los laberintos tardará más (objetivo del diseño, 4–6 min).
- La verificación automática no sustituye una pasada manual (F5 desde el
  Nivel 1 o F6 en `level_4.tscn`) para valorar: si se entiende que hay que
  esperar a M7 en el borde de J2, si B4 y B8 (+0,5 m) piden correr de forma
  clara, si los muros bajos se leen como atajos y si el zumbido y la flecha
  anuncian bien los elevadores.
- No quedan escenas de depuración ni nodos temporales en el nivel final.
- Siguiente paso: el **Nivel 5**, cuya escena no existe todavía; su diseño
  está en `docs/level_5/`. *(Ensamblado en su Fase 7: ver
  `docs/level_5/fase_7_ensamblado.md`.)*

## 9. Historial de commits del Nivel 4

| Fase | Commit |
|---|---|
| 1 — diseño (junto con los Niveles 3 y 5) | `a0bcf16` |
| 2 — trampolín y prefabs | `362fff6` |
| 3 — Laberinto 1 | `d33b9fb` |
| 4 — Parkour A | `387eac0` |
| 5 — Laberinto 2 | `7f00d73` |
| 6 — Parkour B | `7af11d9` |
| 7 — ensamblado | `7ef2808` |
| 8 — checklist final | este commit |
