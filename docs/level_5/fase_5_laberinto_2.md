# Nivel 5 — Fase 5: Laberinto 2 («El Patio de los Pinchos»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §5.

> *Ajuste posterior (tras la prueba manual, ver
> [fase_8_checklist.md](fase_8_checklist.md) §10):* un muro en (8, 9) cierra el
> atajo de W3 y los pinchos pasan a un ciclo de 2,0 s (1,0 + 0,3 + 0,7 s,
> desfase 1,0 s). Las cifras de este documento son las de la Fase 5.

## 1. Objetivo

Construir el segundo laberinto del Nivel 5, a Y = 3,5 en el nivel
ensamblado, y estrenar las **trampas de pinchos dentro de un laberinto**. El
camino andando cruza dos pinchos que hay que cronometrar. Saltar el muro bajo
W3 los evita: es el atajo «experto». **CP3**, en la casilla de entrada, hace
que un pincho devuelva al principio del laberinto y no al Bastión.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_5/maze_2.tscn` | Sección: obsidiana con remate dorado, `maze_index = 1`, `Entry`/`Exit` |
| `levels/level_5/tests/test_maze_2.tscn` + `scripts/levels/test_level_5_maze_2.gd` | Prueba aislada con el ambiente del eclipse; el Player empieza en la Entry (CP3) |
| `scripts/tests/verify_l5_phase_5_maze_2.gd` + `levels/_verify_l5_phase_5.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/maze_features.gd` | Símbolo `X`: una `SpikeTrap` sobre la casilla, en `Features/Spikes`, con el desfase de `spike_offsets` (celda → segundos). Nuevos `spike_trap_scene` y `get_spike_traps()`. El grupo `Spikes` solo se crea si el mapa tiene pinchos: los laberintos anteriores generan exactamente lo mismo. |
| `scripts/levels/level_5_maze.gd` | Opción «Laberinto 2»; checkpoints propios del laberinto en `Features/Checkpoints` (`get_checkpoints()`) |
| `scripts/levels/level_5_data.gd` | `MAZE_2_MAP`, guías, desfases de los pinchos y CP3. `count_dead_ends` ya no cuenta las entradas abiertas del borde (el Laberinto 1 no cambia: sigue con 5) |

## 3. Mapa

```text
###############
 S#   #       #      ← entrada oeste abierta (casilla (0,1), CP3)
# # ### ##### #
# #     #  X  #      X = trampa de pinchos
# ####### ### #      = = muro bajo
# #  X    # # #
# # ####### # #
#   =     #   #
##### # ### ###
#     #       E
###############
```

| Métrica | Diseño | Medido |
|---|---:|---:|
| Celdas libres | 72 | 72 |
| Bucles andando / saltando | 0 / 1 | 0 / 1 |
| Callejones | 4 | 4 (sin contar la entrada abierta) |
| Recorrido andando (cruza los 2 pinchos) | 33 pasos = 99 m | 33 pasos = 99 m |
| **Recorrido saltando W3 (evita los pinchos)** | **21 pasos = 63 m** | **21 pasos = 63 m** |

Sin pisar pinchos ni saltar W3 la E es inalcanzable; saltando W3, sí.

| Elemento | Celda | Local |
|---|---|---|
| Entry y **CP3** | (0, 1) | (−3, 0,1, 0) / (−3, 0, 0) |
| Spawn de la S | (1, 1) | (0, 0,1, 0) |
| Pinchos X1 | (5, 5) | (12, 0, 12), desfase 0 s |
| Pinchos X2 | (11, 3) | (30, 0, 6), desfase **1,3 s** |
| Muro bajo W3 | (4, 7) | (9, 0, 18) |
| Salida / Exit | (14, 9) | (39, 0,1, 24), faro sobre la E |

- Guías (flechas de cristal cian): (1,1) SUR · (13,3) SUR · (11,7) SUR ·
  (11,9) ESTE. Son la S y los tres cruces del recorrido andando. W3 no lleva
  flecha.
- Los pinchos están en pasillos rectos: se cruzan en línea, sin girar encima.
- Con el desfase de 1,3 s, X1 y X2 **nunca están arriba a la vez**.

**Diferencia con el diseño:** el diseño ponía la Entry en el borde oeste
(−4,5). Se deja en el **centro de la casilla de entrada (−3)**, como en el
Laberinto 2 del Nivel 4. El ensamblador coloca cada Entry 1,5 m después del
Exit anterior, así que el borde oeste del laberinto toca justo el final de la
Pasarela del Parkour A.

## 4. Pruebas

Verificación headless de `levels/_verify_l5_phase_5.tscn`:
**139 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (55 s reales; a velocidad real el recorrido andando tarda 25,3 s).

- **Mapa:** 11 × 15, S, E, entrada abierta, pinchos, W3 y todas las métricas.
  Comprueba qué recorrido pisa los pinchos y cuál usa W3, que sin pinchos ni
  W3 no hay camino, los pasillos rectos de pinchos y W3, los desfases y CP3.
- **Guías:** las 4 de los datos son la S y los cruces del recorrido andando.
- **Prueba aislada:** Player en la Entry sin deriva, en el suelo, sin farol;
  nivel y checkpoint registrados; ambiente del eclipse.
- **Sección:** Entry, Exit, SpawnPoint, ExitPoint y faro. Muros de obsidiana,
  suelo 45 × 0,5 × 33 y la entrada abierta con suelo hasta el borde. W3 de
  0,8 m con remate dorado. Las 2 trampas en su casilla, con su desfase, sus
  tiempos y en el grupo de peligros; sin colisión sólida (se pisa el suelo).
  Los relojes van 1,3 s desfasados. CP3 en la entrada, sin palancas ni
  rastrillos, 4 guías y suelo a Y = 0 en todas las celdas libres.
  Reconstruir dos veces no duplica nada.
- **Barrido con la cápsula:** desde la entrada, el recorrido andando no choca
  con nada (los pinchos no son sólidos); el corto solo choca al entrar en W3.
- **Con un Player real** (bot con `Input.action_press`):

| Prueba | Resultado |
|---|---|
| Pegado a W3 y parado | Sube de un salto (0,8 m) |
| W3 en los dos sentidos | Corre, salta, queda encima y baja al otro lado |
| Con el checkpoint lejos (como si fuera CP2) | Al pisar la entrada, CP3 se activa y pasa a ser el checkpoint |
| Parado sobre X1 | El golpe llega al subir los pinchos y reaparece en **CP3** |
| Ventana para cruzar un pincho desde la casilla anterior | **42 %** del ciclo de 3 s |
| Cruzando X1 en mal momento | El pincho le golpea y reaparece en CP3 |
| **Recorrido andando** CP3 → E (13 tramos) | **25,0 s**, con 1,0 s de espera a los pinchos, sin golpes ni respawns |
| **Recorrido saltando W3** (5 tramos) | **13,7 s**, sin esperar a ningún pincho |

Como pedía el diseño, el atajo «experto» evita los dos pinchos y deja el
laberinto en algo más de la mitad del tiempo.

### Cómo cronometra el bot

Se para en la casilla anterior a cada pincho (a 3 m de su centro). Antes de
salir, simula su carrera (aceleración de 20 m/s² hasta 6 m/s) con el reloj de
la trampa y un margen de 0,3 m y 0,1 s. Solo sale si los pinchos no estarán
arriba mientras su cápsula pisa la zona de golpe (2,5 × 2,5 m).

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 104 comprobaciones, 0 fallos |
| Nivel 5, fases 2 a 4 | 114, 180 y 234 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3, 4 y 5 | Sin errores |

Los laberintos de los Niveles 3 y 4 y el Laberinto 1 del Nivel 5 siguen
igual: no tienen casillas `X`, así que la ampliación de `maze_features.gd`
no les crea nada nuevo.

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_5.tscn --quit-after 30000
```

Para jugarlo: abre `levels/level_5/tests/test_maze_2.tscn` y pulsa **F6**.

## 6. Siguiente fase

Fase 6: **Parkour B — «La Escalera del Eclipse»** (Y 3,5 → 9,5 en el nivel).

- `Level5Data`: CP4, lanzadera M8, J1, J2 con barredora, Rellano, elevador
  E3, Isla (CP5), frágiles C3–C5 (B9 es el salto más exigente del juego),
  J3 con T2, la Puerta del Eclipse (CP6 y dos péndulos desfasados) y la
  CUMBRE con la meta final.
- Para la prueba manual: si los pinchos en aviso (asoman 0,1 m) se leen a
  tiempo en la penumbra y si W3 se ve como atajo desde el pasillo.
