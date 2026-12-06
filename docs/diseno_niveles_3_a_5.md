# Niveles 3, 4 y 5 — Diseño general

Fecha: 2026-12-05
Estado: construido. Los tres niveles están completos y verificados; ver el
checklist final de cada uno ([Nivel 3](level_3/fase_8_checklist.md),
[Nivel 4](level_4/fase_8_checklist.md), [Nivel 5](level_5/fase_8_checklist.md)).

Detalle por nivel:

- [Nivel 3 — Las Minas de Cuarzo](level_3/diseno.md)
- [Nivel 4 — Los Jardines Colgantes](level_4/diseno.md)
- [Nivel 5 — La Ciudadela del Eclipse](level_5/diseno.md)

## 1. Punto de partida

Los Niveles 1 y 2 fijan una fórmula que los tres niveles nuevos conservan:

```text
Laberinto 1 ──► Parkour A ──► Laberinto 2 ──► Parkour B ──► Meta
```

- Las secciones se encadenan con `LevelAssembler` por sus marcadores
  `Entry`/`Exit` y el desfase `(1,5, 0, 0)`. El desfase conserva la Y, así que
  un nivel puede **subir** de altura sin coordenadas fijas.
- Los datos (mapas, plataformas, móviles, checkpoints, saltos) viven en un
  `level_N_data.gd`; las secciones solo los leen.
- Parkour A suele ser **recuperable** (foso sólido + rampa); Parkour B suele ser
  **vacío real** con KillZone local y checkpoints.
- El `LevelGoal` del nivel anterior ya apunta al siguiente por convención:
  `level_2` → `res://levels/level_3.tscn`. Los niveles nuevos siguen la cadena
  `level_3` → `level_4` → `level_5` → final.

### Capacidad del jugador (sin cambios)

| Magnitud | Valor |
|---|---:|
| Tiempo en el aire | 0,6818 s |
| Altura máxima | 1,2784 m |
| Alcance en llano (6 m/s) | 4,0909 m |
| Alcance con +0,5 m | 3,6415 m |
| Alcance andando (4 m/s) | 2,7273 m |
| Cápsula | radio 0,4 m, alto 1,8 m |

**No se toca la física del jugador.** La dificultad sube con mecánicas nuevas,
no con saltos más largos.

## 2. Curva de dificultad

| Nivel | Nombre | Ambiente | Mecánica nueva | Dificultad | Peor salto | Checkpoints | Tiempo objetivo |
|---|---|---|---|---:|---:|---:|---|
| 1 | — (greybox) | Día neutro | Saltos fijos | 2/10 | 61,1 % | 2 | 2–3 min |
| 2 | Ruinas de arenisca | Atardecer | Plataformas móviles con pausa | 4/10 | 48,9 % | 3 | 3–5 min |
| **3** | **Las Minas de Cuarzo** | Cueva nocturna, cristales | **Plataformas frágiles** + **palanca y rastrillo** | **5/10** | 48,9 % (54,9 % con +0,5) | 3 | 4–6 min |
| **4** | **Los Jardines Colgantes** | Mañana, terrazas verdes | **Trampolines**, **elevadores** y **muros bajos** (atajos) | **6/10** | 48,9 % (54,9 % con +0,5) | 3 | 4–6 min |
| **5** | **La Ciudadela del Eclipse** | Eclipse, obsidiana y oro | **Péndulos**, **barredoras** y **pinchos** + todo lo anterior | **7,5/10** | 61,1 % | 6 | 7–10 min |

Principios:

1. **Una idea nueva por nivel**, enseñada primero en un sitio seguro (Parkour A
   o el foso recuperable) y examinada después sobre el vacío (Parkour B).
2. **Ningún salto obligatorio supera el 61,1 %** del alcance en llano (el
   máximo del Nivel 1). Hasta el Nivel 4 el tope es 48,9 %, como el Nivel 2.
3. **Subidas ≤ 0,6 m** en salto normal. Las subidas de 3 m solo se hacen con
   trampolín y los cambios de altura grandes, con elevador.
4. **Nunca dos exigencias de tiempo en el mismo salto**: no se salta de una
   plataforma frágil a una móvil, ni se espera junto a un peligro.
5. **Respawn corto**: todo tramo con peligro empieza con checkpoint; los
   checkpoints nunca están sobre plataformas frágiles ni móviles.

## 3. Código de colores (se amplía el del Nivel 2)

| Borde / color | Significado | Existe |
|---|---|---|
| Naranja | Plataforma fija | Sí (`mat_edge_orange`) |
| Violeta | Plataforma móvil o elevador | Sí (`mat_edge_violet`) |
| Dorado | Meta | Sí (`mat_goal`) |
| **Cian pálido** | **Plataforma frágil** (se rompe) | Nuevo `mat_edge_cyan` |
| **Verde lima** | **Trampolín** | Nuevo `mat_edge_lime` |
| **Rojo** | **Peligro** (péndulo, barredora, pinchos) | Nuevo `mat_hazard` |
| Ámbar | Palanca / rastrillo cerrado | Nuevo `mat_lever` |

## 4. Mecánicas nuevas (especificación)

Todas son prefabs nuevos con `@tool` y parámetros exportados, como
`MovingPlatform`. Ninguna cambia el comportamiento de los Niveles 1 y 2.

### 4.1 Plataforma frágil — `CrumblingPlatform` (Nivel 3)

`prefabs/world/crumbling_platform.tscn` + `scripts/world/crumbling_platform.gd`

| Parámetro | Valor | Motivo |
|---|---:|---|
| `size` | 3 × 0,5 × 3 m | Cruzarla a 6 m/s cuesta 0,5 s |
| `collapse_delay` | 0,7 s | Tiempo desde que se pisa hasta que cae |
| `shake_amplitude` | 0,05 m | Aviso visual durante el retardo |
| `fall_time` | 0,3 s | Hunde la malla 1 m y la desvanece |
| `respawn_time` | 3,0 s | Vuelve a aparecer (fundido 0,3 s) |

- Detección: `Area3D` "Sensor" de 0,3 m sobre la cara superior.
- Al terminar `collapse_delay` desactiva la colisión.
- Se **restaura al instante** con `GameManager.respawn_finished`, para que el
  jugador nunca reaparezca ante un tramo roto.
- Reglas: como máximo **3 frágiles seguidas**; salto desde frágil ≤ 2,0 m
  (2,5 m solo en el Nivel 5); nunca checkpoint encima; nunca de frágil a móvil.
- Margen: tras aterrizar quedan ≤ 2,5 m por recorrer: 0,42 s corriendo
  (0,63 s andando) frente a 0,7 s de retardo.

### 4.2 Palanca y rastrillo — `Lever` + `Gate` (Nivel 3)

`prefabs/world/lever.tscn`, `prefabs/world/gate.tscn`, scripts homónimos.

- La palanca se activa **al tocarla** (no hay acción "interactuar" en el
  `InputMap`; no se añade ninguna).
- Al activarse emite `activated`; el rastrillo enlazado baja 2,6 m en 1,2 s y
  desactiva su colisión. Sonido corto y luz que pasa de ámbar a verde.
- Mientras no se ha activado, la palanca proyecta un **haz de luz cian de 8 m**
  visible por encima de los muros (guía sin texto, como el faro).
- El estado **no se reinicia al reaparecer** (no hay peligros en los
  laberintos del Nivel 3). Solo se reinicia si se recarga la escena.
- En el mapa ASCII: `L` = palanca, `D` = rastrillo. Ambos son celdas libres
  para `MazeGenerator`, así que el generador **no cambia**.

### 4.3 Trampolín — `JumpPad` (Niveles 4 y 5)

`prefabs/world/jump_pad.tscn` + `scripts/world/jump_pad.gd`

| Parámetro | Valor |
|---|---:|
| `size` | 2 × 0,1 × 2 m (sobre el extremo de su plataforma) |
| `launch_velocity` | 13,0 m/s |
| Altura del vértice | 3,84 m |
| Tiempo hasta caer a +3 m | 0,867 s |
| Alcance a +3 m | 5,20 m corriendo · 3,47 m andando |

- Conserva la velocidad horizontal. Se dispara al entrar y también si el
  jugador vuelve a aterrizar dentro (comprobación en `_physics_process`).
- Cambio **aditivo** en `player.gd`: método `launch(vertical_velocity)` que
  fija `velocity.y` y pone a cero `coyote` y `buffer`, para que un salto
  pulsado justo después no recorte el impulso (7,5 < 13,0).
- Regla: hueco del borde del trampolín a la plataforma superior = **1,0 m**,
  subida = **3,0 m**, plataforma de llegada **≥ 6 m de fondo** (el peor caso,
  lanzado desde el borde lejano, aterriza a 4,2 m).
- Comprobado: lanzado desde el borde cercano a 6 m/s, al alcanzar la cara del
  bloque superior va a 3,30 m (> 3,0 m); andando, a 3,82 m.

### 4.4 Elevador (Niveles 4 y 5)

**No es un prefab nuevo**: es `MovingPlatform` con `travel` vertical,
`centered = false` y `smooth = false`. Se pinta violeta y lleva una flecha
hacia arriba.

- Se sube en la **pausa inferior** (hueco 1,5 m, subida 0).
- Si el elevador está arriba, la subida (≥ 1,5 m) supera la altura de salto:
  el jugador espera. Espera máxima = un ciclo (6,0–7,0 s).
- La espera siempre es sobre una plataforma fija y sin peligros.

### 4.5 Muro bajo (Niveles 4 y 5)

- Símbolo `=` en el mapa: bloque de **3 × 0,8 × 3 m** (una casilla).
- 0,8 m = 62,6 % de la altura máxima: se sube saltando desde parado.
- Crea **atajos opcionales**. El camino andando nunca los necesita.
- Se valida con dos BFS: uno sin saltar muros (recorrido mínimo garantizado) y
  otro saltándolos (recorrido experto).

### 4.6 Peligros (Nivel 5)

Todos son `Area3D` en la capa 4 con máscara 2 que llaman a
`GameManager.request_respawn()` si `GameManager.is_invulnerable()` es falso.
Esa API ya existe: el comentario de `request_respawn()` reserva la
invulnerabilidad "para peligros de daño".

| Peligro | Prefab | Parámetros | Ventana segura |
|---|---|---|---|
| **Péndulo** | `pendulum.tscn` | Pivote a 5,5 m, brazo 4,5 m, ±60°, periodo 2,4 s, hoja 0,3 × 1,2 × 1,2 m | Peligro 0,20 s por pasada; ~1,0 s libre entre pasadas. Cruzar la franja (1,1 m) cuesta 0,18 s |
| **Barredora** | `sweeper.tscn` | Poste central r = 0,3 m (colisiona), brazo 3,2 m a 0,3–0,7 m de altura, 75°/s | Por encima de 0,7 m durante 0,459 s de salto. A r ≥ 2,0 m la barra pasa en ≤ 0,42 s |
| **Pinchos** | `spike_trap.tscn` | Celda 3 × 3 m; aviso 0,4 s (asoman 0,1 m), arriba 1,0 s, abajo 1,6 s | Cruzar la celda: 0,63 s frente a 1,6 s abajo |

- Los péndulos de un mismo tramo se desfasan **0,25 periodos** (0,6 s): quien
  pasa el primero justo después de su pasada encuentra el segundo a 39° (2,8 m)
  del centro.
- *Nivel 5, ajuste tras la prueba manual:* los pinchos del Laberinto 2 usan
  un ciclo más rápido (abajo 1,0 s, aviso 0,3 s, arriba 0,7 s) definido en
  `Level5Data`; la escena conserva los tiempos de la tabla.
- Los péndulos van al aire libre (Parkour). En los laberintos se usan pinchos,
  que caben en una casilla sin atravesar muros.

## 5. Arquitectura propuesta

Se sigue la estrategia del Nivel 2: **solo cambios aditivos**, tablas vacías
por defecto y nada que altere los Niveles 1 y 2.

### Nuevos (compartidos por los tres niveles)

| Archivo | Nivel en que se crea |
|---|---|
| `scripts/world/crumbling_platform.gd` + `prefabs/world/crumbling_platform.tscn` | 3 |
| `scripts/world/lever.gd` + `prefabs/world/lever.tscn` | 3 |
| `scripts/world/gate.gd` + `prefabs/world/gate.tscn` | 3 |
| `scripts/levels/maze_features.gd` — lee el mapa y coloca `L`, `D`, `=`, `X`, flechas, antorchas y faro | 3 (se amplía en 4 y 5) |
| `scripts/levels/level_runner.gd` — arranque genérico (copia parametrizada de `level_2.gd`) | 3 |
| `scripts/world/jump_pad.gd` + `prefabs/world/jump_pad.tscn` | 4 |
| `scripts/world/hazard.gd` (base) + `pendulum`, `sweeper`, `spike_trap` | 5 |
| `scripts/world/final_goal.gd` + `prefabs/world/level_goal_final.tscn` | 5 |
| Materiales `mat_edge_cyan`, `mat_edge_lime`, `mat_hazard`, `mat_lever`, `mat_crystal`, `mat_rock_dark`, `mat_hedge`, `mat_obsidian` | 3–5 |

### Modificados de forma aditiva

1. `scripts/levels/parkour_section.gd`: tablas nuevas `crumbling_table`,
   `jump_pad_table` y `hazard_table` (vacías por defecto). Los elevadores usan
   la `moving_platform_table` existente.
2. `scripts/player/player.gd`: método nuevo `launch()`. No cambia ningún valor.
3. `level_2_goal.gd` se reutiliza en los Niveles 3 y 4 cambiando
   `next_level` y `message` desde el Inspector.

### Sin cambios

`game_manager.gd`, `maze_generator.gd`, `level_assembler.gd`,
`moving_platform.gd`, `checkpoint.gd`, `kill_zone.gd`, `project.godot`
y todas las escenas de los Niveles 1 y 2.

## 6. Plan de trabajo (igual que el Nivel 2)

Cada nivel se construye en 8 fases con su verificación headless:

| Fase | Contenido |
|---|---|
| 1 | Validación del diseño contra el proyecto real |
| 2 | Prefabs, materiales y audio nuevos del nivel |
| 3 | Laberinto 1 + prueba aislada |
| 4 | Parkour A + prueba aislada |
| 5 | Laberinto 2 + prueba aislada |
| 6 | Parkour B + prueba aislada |
| 7 | Ensamblado (`levels/level_N.tscn`) |
| 8 | Checklist final y regresiones de todos los niveles |

Orden recomendado: Nivel 3 → 4 → 5, porque cada uno reutiliza los prefabs
del anterior y el 5 los combina todos.

## 7. Cómo se validaron las cifras

Los mapas y las tablas de saltos de estos documentos salen de un script de
validación (BFS + cinemática del salto) con la misma física que `player.gd`:

- Cada laberinto: S→E alcanzable, **0 bucles** andando, ≥ 3 cruces en el
  recorrido, palanca fuera del camino principal y rastrillo imprescindible
  (sin él la E es inalcanzable, incluso saltando muros bajos).
- Cada salto: hueco < alcance real con su desnivel y subida ≤ 0,6 m; saltos
  con trampolín comprobados con 13 m/s.
- Las plataformas móviles y elevadores: pausa ≥ 0,68 s (tiempo de salto).

## 8. Riesgos

- **Plataformas frágiles + cámara:** si la cámara se comprime, el jugador
  puede dudar sobre la frágil. Si en la prueba manual se siente injusto, subir
  `collapse_delay` a 0,85 s antes de tocar la geometría.
- **Trampolín y techo de cámara:** el `SpringArm3D` puede comprimirse contra
  el bloque superior durante el ascenso. Es el mismo comportamiento que en los
  laberintos.
- **Atajos de muros bajos** en el Nivel 5 recortan mucho el Laberinto 1
  (93 → 45 casillas). Es intencionado: premia observar, pero la palanca sigue
  siendo obligatoria.
- **Final del juego:** no existe menú principal. La meta del Nivel 5 muestra el
  mensaje final y vuelve al Nivel 1 (ver diseño del Nivel 5).
