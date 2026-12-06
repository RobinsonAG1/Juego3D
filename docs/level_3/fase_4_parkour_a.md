# Nivel 3 — Fase 4: Parkour A («El Puente de Cuarzo»)

Fecha: 2026-12-05
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md).

## 1. Objetivo

Construir la segunda sección del Nivel 3: un puente de cuarzo sobre un foso
recuperable donde aparecen por primera vez las **plataformas frágiles**. Dos
parejas de frágiles separadas por una plataforma fija, CP1 en P3 y una
pasarela de salida.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_3_section.gd` | `Level3Section` (`@tool`): como `Level2Section`, carga las tablas de `Level3Data` según `section_key` |
| `levels/level_3/parkour_a.tscn` | Sección jugable: entorno de cueva, luna, 3 luces de cristal, `Entry`/`Exit` y KillZone de seguridad |
| `levels/level_3/tests/test_parkour_a.tscn` | Prueba aislada con el Player en el Pad |
| `scripts/levels/test_level_3_parkour_a.gd` | Arranque de la prueba: farol, congelado de un paso de física, nivel y checkpoint |
| `scripts/tests/verify_l3_phase_4_parkour_a.gd` + `levels/_verify_l3_phase_4.tscn` | Verificación automática |

### Modificados

| Archivo | Cambio |
|---|---|
| `scripts/levels/parkour_section.gd` | **Aditivo:** `crumbling_platform_scene` y `crumbling_table` (vacía por defecto) y `_spawn_crumbling_platform()`. Admite `collapse_delay` y `respawn_time` opcionales por plataforma. Los Niveles 1 y 2 no cambian. |
| `scripts/levels/level_3_data.gd` | Constantes del parkour y del foso; tablas `parkour_a_platforms/ramps/crumbling/checkpoints/jumps` |
| `docs/level_3/diseno.md` | Foso a −2,5 m y nueva rampa (ver §4) |

## 3. Geometría

Coordenadas locales: Entry en X = 0, línea central Z = 0, cara superior de
todas las plataformas en Y = 0.

| Pieza | Tipo | Tamaño X × Z | X | Material / borde |
|---|---|---|---|---|
| Pad | Fija | 4 × 4 | [0, 4] | Roca oscura / naranja |
| C1 | **Frágil** | 3 × 3 | [5,5, 8,5] | Cuarzo / cian |
| C2 | **Frágil** | 3 × 3 | [10, 13] | Cuarzo / cian |
| P2 | Fija | 4 × 4 | [15, 19] | Roca oscura / naranja |
| C3 | **Frágil** | 3 × 3 | [21, 24] | Cuarzo / cian |
| C4 | **Frágil** | 3 × 3 | [26, 29] | Cuarzo / cian |
| P3 (**CP1**) | Fija | 4 × 4 | [31, 35] | Roca oscura / naranja |
| Pasarela | Fija | 6 × 3 | [35, 41] | Roca oscura / naranja |
| Repisa | Fija | 4 × 3, Z [2, 5] | [0, 4] | Roca oscura / naranja |

| Salto | Hueco | % alcance corriendo (4,09 m) | % alcance andando (2,73 m) |
|---|---:|---:|---:|
| A1 Pad → C1 | 1,5 | 36,7 % | 55,0 % |
| A2 C1 → C2 | 1,5 | 36,7 % | 55,0 % |
| A3 C2 → P2 | 2,0 | 48,9 % | 73,3 % |
| A4 P2 → C3 | 2,0 | 48,9 % | 73,3 % |
| A5 C3 → C4 | 2,0 | 48,9 % | 73,3 % |
| A6 C4 → P3 | 2,0 | 48,9 % | 73,3 % |
| A7 P3 → Pasarela | 0 | continuo | — |

- **Exit** en `(41, 0,1, 0)`. CP1 en `(33, 0, 0)`.
- Frágiles con los tiempos del prefab: caen 0,7 s después de pisarlas y vuelven
  a los 3 s (o al instante con `respawn_finished`).
- Nunca hay más de 2 frágiles seguidas; los saltos desde frágil son ≤ 2,0 m;
  CP1 está sobre una plataforma fija.
- Cruzar una frágil andando: 2,5 m / 4 m/s = 0,625 s < 0,7 s.

## 4. Foso y rampa: cambio respecto al diseño

El diseño copiaba el foso del Nivel 2 (Y = −2 y rampa hacia el sur). Al
construirlo aparecieron dos problemas:

1. **El jugador no cabe bajo las plataformas.** Con el foso a −2 m y
   plataformas de 0,5 m quedan 1,5 m libres; el jugador mide 1,8 m. Una
   frágil que se restaura sobre un jugador caído lo atraparía.
2. **La rampa del Nivel 2 no se alcanzaba desde el foso.** Su borde bajo estaba en
   Z = 8,5, en un pasillo cuya única entrada quedaba *debajo* de la propia
   rampa y del Pad. Una sonda con un Player real lo confirmó en el Nivel 2: el
   jugador se quedaba en Z = 5,36 bajo la rampa y en Z = −2,39 bajo el Pad.
   Ya está corregido; ver §7.

Solución en el Nivel 3:

- **Foso a Y = −2,5** (paredes de 2,5 m). Quedan 2,0 m libres bajo las
  plataformas y sigue siendo imposible salir saltando (altura de salto 1,28 m).
- **Rampa dentro del foso:** borde bajo en `(9,5, −2,5, 3,5)`, sube hacia el
  oeste (yaw 180°) 5,5 m hasta el borde este de la repisa (X = 4, Y = 0).
  Pendiente 24,4° (límite 25°). Ocupa Z ∈ [2, 5], fuera de la huella de C1.
- Se eliminan el pasillo `FosoRampa` y sus tres paredes; las paredes norte y
  sur cubren ahora los 35 m del foso.

Ruta de salida: caminar por el foso hasta X ≥ 9,5 (se puede pasar bajo C1 y
C2), ir al sur hasta Z ≈ 3,5 y subir la rampa hacia el oeste hasta la repisa.

## 5. Pruebas

Verificación headless de `levels/_verify_l3_phase_4.tscn`:
**223 comprobaciones, 0 fallos**.

- **Datos:** posiciones y tamaños de las 8 piezas del recorrido, caras
  superiores en Y = 0, huecos calculados desde la geometría iguales a la tabla
  de saltos, peor salto 48,9 % del alcance corriendo, reglas de frágiles
  (máximo 2 seguidas, salto desde frágil ≤ 2 m, CP1 sobre fija, cruce andando
  < 0,7 s), foso, paredes, repisa y rampa.
- **Sección generada:** `Level3Section`, `validate_jumps()`, Entry/Exit,
  KillZone de seguridad, entorno de cueva, luces de cristal, bordes y
  materiales de fijas y frágiles, tiempos de las frágiles, grupo, CP1 y giro
  de la rampa.
- **Física:** un rayo bajo cada hueco encuentra el foso a −2,5; una cápsula del
  jugador cabe en el foso bajo todas las plataformas; la rampa está a −1,25 en
  su punto medio. C1 cae a los 0,7 s, deja pasar un rayo y se restaura con
  `respawn_finished`.
- **Recorrido con un Player real** (bot con `Input.action_press`):
  - Corriendo: llega a la pasarela sin bajar de Y = −0,3, pisa las 4 frágiles,
    activa CP1, las 4 caen tras pasar y vuelven solas a los 3 s.
  - **Andando** (sin correr): también llega a la pasarela sin caer.
  - Foso: de pie sobre C1, cae al foso; C1 se restaura encima **sin mover al
    jugador**; sin respawn. Camina bajo C2, sube la rampa, queda en la repisa a
    Y = 0 y vuelve al Pad.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, Fases 2 y 3 | 100 y 98 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `test_maze_1` y `test_parkour_a` en headless | Sin errores |

Las fases 2, 6 y 8 del Nivel 2 imprimen «1 resources still in use at exit» al
salir. Ya ocurría con el árbol limpio (comprobado con `git stash`); no lo
introduce esta fase.

## 6. Comandos

```powershell
godot --headless --path . res://levels/_verify_l3_phase_4.tscn --quit-after 7200
```

Para jugarlo: abre `levels/level_3/tests/test_parkour_a.tscn` y pulsa **F6**.

## 7. Notas para las siguientes fases

- **Nivel 2 — foso sin salida (corregido):** el Parkour A del Nivel 2 tenía el
  problema del §4. Se le aplicó la misma solución (foso a −2,5 y rampa dentro
  del foso); sus Fases 4 y 8 comprueban ahora la salida con un Player real.
  Detalle en [../level_2/fase_4_parkour_a.md](../level_2/fase_4_parkour_a.md) §8.
- La Exit queda en `(41, 0,1, 0)`. El ensamblador colocará la Entry del
  Laberinto 2 en `Exit + (1,5, 0, 0)`.
- La prueba manual en F6 debe valorar si las 3 luces de cristal y el farol
  bastan para leer los bordes cian con la niebla de 0,02.
- Fase 5: **Laberinto 2 — «Las Vetas Profundas»**, reutilizando
  `Level3Maze` con `maze_index = 1`.
