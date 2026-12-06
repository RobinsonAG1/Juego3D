# Nivel 5 — Fase 8: checklist final

Fecha: 2026-12-06
Estado: completado. El Nivel 5 está jugable de principio a fin y el juego
tiene sus cinco niveles encadenados.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Cerrar el Nivel 5 comprobando, sobre el nivel ensamblado y con un Player real
donde se puede, los seis criterios de aceptación del diseño (§10), además de
la cadena completa Nivel 1 → Nivel 2 → Nivel 3 → Nivel 4 → Nivel 5 → Nivel 1,
y dejar constancia del estado final del juego.

## 2. Archivos de la fase

### Nuevos

- `scripts/tests/verify_l5_phase_8_checklist.gd`: verificación del checklist.
- `levels/_verify_l5_phase_8.tscn`: escena de arranque de la verificación.

### Modificados

- `docs/level_5/diseno.md`: §10 con los criterios marcados.
- `docs/diseno_niveles_3_a_5.md`: el estado pasa de «propuesta» a
  «construido», con enlaces a los tres checklists finales.

No se ha modificado ninguna escena ni script jugable en esta fase.

## 3. Recorrido completo

```
Nivel 1 ─▶ Nivel 2 ─▶ Nivel 3 ─▶ Nivel 4 ─▶ Nivel 5 «La Ciudadela del Eclipse»
                                              │
                                              ├─ Laberinto 1 (Y = 0): palanca L ▸ rastrillo D; muros bajos W1, W2 ─▶ E
                                              ├─ Parkour A: CP1 ▸ P1 ▸ P2 (barredora) ▸ C1 ▸ C2 ▸ P3 (T1) ▸ Bastión (péndulo) ▸ CP2 ▸ Pasarela
                                              ├─ Laberinto 2 (Y = 3,5): CP3 ▸ pinchos X1, X2 (ciclo de 2 s) ─▶ E · W3 solo lleva a un callejón
                                              ├─ Parkour B: CP4 ▸ M8 ▸ J1 ▸ J2 (barredora) ▸ Rellano ▸ E3 ▸ Isla (CP5)
                                              │             ▸ C3 ▸ C4 ▸ C5 ▸ J3 (T2) ▸ Puerta (CP6, 2 péndulos) ▸ CUMBRE
                                              │     └─ vacío real en los dos parkours: KillZone local ─▶ último CP
                                              └─ meta final (Y = 9,5): «¡Has completado los 5 niveles!» ─▶ Nivel 1
```

- `project.godot` sigue arrancando en `res://levels/level_1.tscn`.
- La meta del Nivel 4 carga `level_5.tscn`; la meta final del Nivel 5 muestra
  el mensaje durante 8 s y a los 6 s carga el Nivel 1. No hay menú: el juego
  vuelve a empezar.
- Leyenda: rojo = peligro, cian = frágil, lima = trampolín, violeta = móvil,
  CUMBRE con borde dorado.

## 4. Criterios de aceptación (diseño §10)

| # | Criterio | Resultado | Evidencia |
|---|---|---|---|
| 1 | Ningún salto obligatorio supera el 61,1 % ni sube más de 0,6 m sin trampolín | **Cumplido** | Física leída del prefab del Player (salto 7,5, gravedad 22, correr 6): alcance en llano 4,09 m. Tablas: los 17 saltos sin trampolín (A1–A5, A7, B1–B10, B12) ≤ 61,1 %; los más largos, A1 y B9 (2,5 m); subidas máximas +0,5 m (A5, B2). Medido sobre las piezas construidas: 19 saltos, hueco máximo 2,50 m, contando M8 y E3 en sus dos paradas. A6 y B11 llevan trampolín (vértice 3,84 m; a +3 m llega a 5,20 m corriendo y 3,47 m andando). Los muros bajos (0,8 m) no son obligatorios: los recorridos andando no pisan ningún `=`. Con un Player real: A1 aterriza en P1 (X local 8,05) y B9 se salta desde la frágil C4 dentro de la carrera C3 ▸ C4 ▸ C5 ▸ T2 ▸ Puerta. |
| 2 | Cada peligro tiene una ventana segura ≥ 0,9 s y su hitbox no alcanza ningún checkpoint ni zona de aterrizaje | **Cumplido** | 12 s de física con una cápsula del jugador en el paso de cada peligro: barredoras (r = 2 m, carril) pasadas ≤ 0,40 s y **4,40 s** libres; péndulos (centro del paso) pasadas ≤ 0,18 s y **1,02 s** libres; pinchos arriba 0,7 s y **1,3 s** sin pinchos (ciclo de 2,0 s, ver §10). Ventanas para salir desde el punto de espera (modelo del bot): barredoras 2,88 s de 4,8 s, péndulos 1,43 s de 2,4 s, los dos péndulos de una carrera 1,09 s, pinchos 0,57 s de 2,0 s (hay que elegir el momento). En los mismos 12 s ninguna forma de golpe toca ninguna de las 30 zonas: spawn y CP1–CP6, las 17 piezas de los parkours salvo la plataforma de cada barredora, el aterrizaje de T1 en el Bastión (hasta X 39,10; el péndulo empieza en 39,85) y el de T2 en la Puerta (hasta 70,10; Pendulo1 en 71,85), el recorrido de M8 y E3, y las 4 casillas vecinas de los pinchos. |
| 3 | Tocar un peligro reaparece en el checkpoint de ese tramo y restaura las frágiles; el segundo de invulnerabilidad evita golpes dobles | **Cumplido** | Cada peligro tiene su checkpoint delante y sin otro en medio. Con el Player quieto en su paso, los 7 golpean **una sola vez** (aunque el jugador sigue dentro durante el fundido), ningún otro peligro cuenta golpe y hay un único respawn: barredora A y péndulo A → CP1; pinchos X1 y X2 → CP3; barredora B → CP4; Pendulo1 y Pendulo2 → CP6. Con C1–C2 (péndulo A) y C3–C5 (péndulos B) rotas al empezar el respawn, al acabar están enteras. Tras un respawn en CP3, el jugador puesto sobre X2 en alto no recibe golpe mientras dura la invulnerabilidad (48 pasos de física a velocidad real); al acabar, un único golpe lo devuelve a CP3. |
| 4 | La palanca es obligatoria aun saltando muros bajos | **Cumplido** | Datos: sin la palanca la E es inalcanzable andando y saltando muros; los muros de 2,5 m superan el vértice del salto (1,28 m). El recorrido experto (45 pasos) pasa por la palanca antes que por el rastrillo. En el nivel: empujando y saltando 2,5 s contra el rastrillo cerrado desde (11, 11) el jugador se queda a 0,55 m de su centro. Con un Player real saltando W1 y W2 (cima 0,80 m), la palanca abre el rastrillo a los 10,9 s y llega a la E en 32,1 s. |
| 5 | ~~El Laberinto 2 se puede cruzar andando o saltando el muro bajo~~ → solo por el camino largo, pasando los dos pinchos (ajuste de §10) | **Cumplido** | Datos: saltando W3 el recorrido más corto es el mismo (33 pasos) y, sin pisar pinchos, la E es inalcanzable andando y saltando. Con un Player real: el camino largo, 34 pasos en ~25,7 s, cruza los dos pinchos cronometrándolos sin ningún golpe; saltando W3 (cima 0,80 m) baja hasta (7, 9) y el muro de (8, 9) lo para a 0,40 m de su cara. |
| 6 | La meta del Nivel 4 carga el Nivel 5; la Cumbre muestra el mensaje final y vuelve al Nivel 1 | **Cumplido** | Al tocar la meta de la CUMBRE se muestra «¡Has completado los 5 niveles!» y a los 6 s se carga `level_1.tscn` con el mensaje aún en pantalla; el GameManager registra el Nivel 1. La meta del Nivel 4 carga `level_5.tscn`: Player en la S, en el suelo, sin farol y con su checkpoint inicial. Cadena: cada nivel existe y su única meta lleva al siguiente (1 → 2 → 3 → 4 → 5 → 1). |

## 5. Verificación de la Fase 8

Verificación headless de `levels/_verify_l5_phase_8.tscn`:
**158 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (130 s reales).

Orden de la prueba (un único Player real sobre `level_5.tscn`):

1. **Datos:** física del Player, tablas de saltos y recorridos de los dos
   laberintos.
2. **Saltos medidos** entre las piezas construidas del nivel.
3. **Tramos:** cada peligro con su checkpoint delante.
4. **Ventanas de salida** con el modelo de cruce del bot.
5. **12 s de física:** ventanas medidas con una cápsula y alcance de los
   peligros sobre las 30 zonas.
6. **Palanca:** rastrillo cerrado y Laberinto 1 saltando muros.
7. **Parkour A:** A1 real, golpes de la barredora y del péndulo.
8. **Laberinto 2:** camino largo andando y atajo de W3 cerrado.
9. **Pinchos** e **invulnerabilidad.**
10. **Parkour B:** golpe de la barredora, carrera real C3 ▸ C4 ▸ C5 ▸ T2,
    golpes de los dos péndulos.
11. **Meta final** y vuelta al Nivel 1; **meta del Nivel 4**; **cadena de
    niveles** (un nodo vacío hace de escena actual para que el cambio de
    escena no destruya la prueba).

Detalles de la prueba:

- Los checkpoints se activan una sola vez, así que la prueba los activa en
  el orden de una partida (CP1, CP2, CP3, CP4, CP5, CP6).
- Para que la restauración de las frágiles no dependa de su propio
  temporizador (3 s), la prueba las hace temblar justo antes de cada golpe:
  en el respawn siguen rotas y solo el respawn puede devolverlas.
- La prueba de invulnerabilidad adelanta el reloj de X2 al principio de su
  fase en alto. Cuando se escribió, la invulnerabilidad se medía en
  tiempo real y con `--fixed-fps 60` cabían muchos más pasos de física que
  a velocidad real. Desde el 2026-12-06 se cuenta en pasos de juego (60
  pasos), igual a cualquier velocidad.
- Al salir, Godot avisa de recursos en uso. Es el aviso conocido de fases
  anteriores: solo aparece en las pruebas headless y no afecta al juego.

## 6. Regresiones completas

| Verificación | Comprobaciones | Fallos |
|---|---:|---:|
| Nivel 5, Fase 2 — peligros y meta final | 114 | 0 |
| Nivel 5, Fase 3 — Laberinto 1 | 180 | 0 |
| Nivel 5, Fase 4 — Parkour A | 234 | 0 |
| Nivel 5, Fase 5 — Laberinto 2 | 134 | 0 |
| Nivel 5, Fase 6 — Parkour B | 367 | 0 |
| Nivel 5, Fase 7 — ensamblado y partida completa | 105 | 0 |
| Nivel 5, Fase 8 — checklist final | 158 | 0 |
| **Total Nivel 5** | **1 292** | **0** |
| Nivel 4, Fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 106 (988) | 0 |
| Nivel 3, Fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 (910) | 0 |
| Nivel 2, Fases 2 a 8 | — | 0 en todas |

`level_1` a `level_5` y las 12 pruebas aisladas de los Niveles 3, 4 y 5
(`levels/level_N/tests/`) arrancan en headless sin errores.

## 7. Comandos útiles

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Checklist del Nivel 5 (unos segundos con --fixed-fps 60)
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_8.tscn --quit-after 90000

# Arrancar el juego desde el Nivel 1
godot --path .
```

## 8. Estado final y notas

- **El juego tiene sus cinco niveles**, encadenados y verificados:

| Nivel | Nombre | Mecánica nueva | Dificultad | Checklist |
|---|---|---|---:|---|
| 1 | — (greybox) | Saltos fijos | 2/10 | — |
| 2 | Ruinas de arenisca | Plataformas móviles con pausa | 4/10 | [level_2/fase_8_checklist.md](../level_2/fase_8_checklist.md) |
| 3 | Las Minas de Cuarzo | Plataformas frágiles, palanca y rastrillo | 5/10 | [level_3/fase_8_checklist.md](../level_3/fase_8_checklist.md) |
| 4 | Los Jardines Colgantes | Trampolines, elevadores y muros bajos | 6/10 | [level_4/fase_8_checklist.md](../level_4/fase_8_checklist.md) |
| 5 | La Ciudadela del Eclipse | Péndulos, barredoras y pinchos + todo lo anterior | 7,5/10 | este documento |

- El Nivel 5 reúne todo lo anterior: palanca y rastrillo, 3 muros bajos
  opcionales, 2 trampolines, 1 lanzadera y 1 elevador, 5 frágiles, 7
  peligros, 6 checkpoints más el spawn, vacío real en los dos parkours y la
  meta final a 9,5 m.
- Dificultad prevista 7,5/10. El bot hace el recorrido completo, andando por
  los laberintos y sin un solo golpe, en 2 min 15 s (Fase 7, con los pinchos
  rápidos); con los atajos de muros bajos el Laberinto 1 baja a 32 s. El
  Laberinto 2 ya no tiene atajo. Un
  jugador que explore tardará más (objetivo del diseño, 7–10 min).
- **Nota sobre los péndulos.** El criterio 2 se cumple como lo define el
  diseño: en el centro del paso quedan 1,02 s libres entre pasadas. Pero el
  péndulo oscila a lo ancho, así que fuera del centro las dos ventanas de cada
  periodo no son iguales: en el carril del bot (Z = 0,9) son de 0,85 s y
  1,18 s. Con los márgenes del bot (0,2 m), la ventana para salir corriendo
  es de 1,43 s por periodo, repartida en dos tramos (el mayor, 0,88 s); para
  los dos péndulos de la Puerta de una sola carrera, 1,09 s en dos tramos
  de ~0,54 s. El bot los cruza siempre a la primera. Si en la prueba manual la
  Puerta se siente justa, lo más sencillo es subir el periodo de los péndulos
  (2,4 → 2,6 s); no se ha cambiado nada.
- La verificación automática no sustituye una pasada manual (F5 desde el
  Nivel 1 o F6 en `level_5.tscn`) para valorar: si el aviso de los pinchos
  (0,4 s) se lee a tiempo, si B9 desde frágil se entiende como «hay que ir
  corriendo», si el elevador E3 se distingue en la penumbra del eclipse y si
  el mensaje final se lee bien antes de volver al Nivel 1.
- No quedan escenas de depuración ni nodos temporales en el nivel final.

## 9. Historial de commits del Nivel 5

| Fase | Commit |
|---|---|
| 1 — diseño (junto con los Niveles 3 y 4) | `a0bcf16` |
| 2 — peligros y meta final | `642d725` |
| 3 — Laberinto 1 | `63591d3` |
| 4 — Parkour A | `a1c36ca` |
| 5 — Laberinto 2 | `1ec02c7` |
| 6 — Parkour B | `1d4aa49` |
| 7 — ensamblado | `8ba2347` |
| 8 — checklist final | este commit |

## 10. Ajustes tras la prueba manual

Tras jugar el nivel se pidieron dos cambios en el Laberinto 2:

1. **El atajo era demasiado fácil.** Bajando todo a la derecha desde la
   entrada y saltando W3 se llegaba a la salida en 21 pasos sin pasar ningún
   pincho. Ahora un muro en **(8, 9)** (local (21, 0, 24)), en el pasillo de
   la salida, cierra ese paso. W3 sigue en su sitio, pero pasado W3 solo hay
   un callejón: para salir hay que volver a saltarlo. El único camino es el
   largo (33 pasos), por los dos pinchos.
2. **Los pinchos salían muy lento.** El ciclo pasa de 3,0 s (1,6 + 0,4 +
   1,0) a **2,0 s**: 1,0 s abajo, 0,3 s de aviso y 0,7 s arriba, con X1 y X2
   desfasados medio ciclo (1,0 s), así que nunca están arriba a la vez.
   Siguen quedando 1,3 s sin pinchos por ciclo (criterio ≥ 0,9 s), pero para
   cruzar desde parado solo hay una ventana de ~0,57 s cada 2 s: hay que
   elegir el momento.

Cambios:

| Archivo | Cambio |
|---|---|
| `scripts/levels/level_5_data.gd` | Mapa del Laberinto 2 con el muro en (8, 9); tiempos `SPIKE_DOWN_TIME`, `SPIKE_WARNING_TIME`, `SPIKE_UP_TIME` y `maze_2_spike_timing()`; `SPIKE_OFFSET` 1,3 → 1,0 |
| `scripts/levels/maze_features.gd` | Nuevo `spike_timing` (vacío por defecto: los laberintos anteriores no cambian) que se aplica a cada trampa |
| `scripts/levels/level_5_maze.gd` | El Laberinto 2 usa `maze_2_spike_timing()` |
| `scripts/tests/verify_l5_phase_5_maze_2.gd` | Mapa (71 celdas, 0 bucles saltando, 6 callejones), ritmo y desfase nuevos, barrido y prueba con un Player real del atajo cerrado |
| `scripts/tests/verify_l5_phase_8_checklist.gd` | Criterio 5 reescrito; las ventanas de salida piden ≥ 0,4 s (la física sigue en ≥ 0,9 s) |
| `docs/level_5/diseno.md`, `fase_5_laberinto_2.md`, `docs/diseno_niveles_3_a_5.md` | Notas del ajuste |

La escena `prefabs/world/spike_trap.tscn` conserva sus tiempos (3,0 s): el
ritmo rápido es un dato del Nivel 5.
