# Nivel 4 — Fase 4: Parkour A («Las Terrazas»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §4.

## 1. Objetivo

Construir el primer parkour del Nivel 4: subir de Y = 0 a Y = 4,5 con el
**trampolín T1** y el **elevador E1**, sobre un foso recuperable. Caer no
penaliza: del foso se vuelve al Pad andando por una rampa.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_4_section.gd` | `Level4Section` (`@tool`, hereda de `ParkourSection`): carga las tablas de `Level4Data` y decora los elevadores con flecha violeta hacia arriba y zumbido en bucle. `get_elevators()` |
| `levels/level_4/parkour_a.tscn` | Sección: piedra blanca con borde naranja, foso y paredes de musgo, rampa, cielo de jardín con niebla 0,003, sol con sombras, `Entry`/`Exit` y KillZone de seguridad a Y = −15 |
| `levels/level_4/tests/test_parkour_a.tscn` | Prueba aislada con el Player en el Pad |
| `scripts/levels/test_level_4_parkour_a.gd` | Arranque de la prueba (congelado de un paso de física) |
| `scripts/tests/verify_l4_phase_4_parkour_a.gd` + `levels/_verify_l4_phase_4.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/parkour_section.gd` | `jump_pad_scene` y `jump_pad_table` (nombre, posición, `size` y `launch_velocity` opcionales). Los saltos con `launch_velocity` se validan con esa velocidad vertical: la subida debe quedar bajo la cima y el hueco dentro del alcance a esa altura. Una sección sin trampolines construye y valida exactamente lo mismo que antes. |
| `scripts/levels/level_4_data.gd` | Medidas del parkour y del foso, y las tablas del Parkour A (plataformas y pilares, rampa, T1, E1, CP1 y saltos A1–A6). |

## 3. Trazado

Coordenadas locales, línea central Z = 0.

| Pieza | Tipo | X | Tamaño X × Z | Superficie |
|---|---|---|---|---:|
| Pad | Fija | [0, 4] | 4 × 4 | 0 |
| P1 (+ T1 en [7,5, 9,5]) | Fija | [5,5, 9,5] | 4 × 4 | 0 |
| P2 | Pilar macizo | [10,5, 16,5] | 6 × 4 | 3 |
| P3 | Pilar macizo | [18,5, 22,5] | 4 × 4 | 3 |
| E1 | Elevador | [24, 27] | 3 × 3 | 3 → 4,5 |
| P4 (CP1) | Pilar macizo | [28,5, 32,5] | 4 × 4 | 4,5 |
| Pasarela | Fija | [32,5, 38,5] | 6 × 3 | 4,5 |

| Salto | Hueco | Desnivel | Comprobación |
|---|---:|---:|---|
| A1 Pad → P1 | 1,5 | 0 | 36,7 % corriendo · 55 % andando |
| A2 T1 → P2 (trampolín 13 m/s) | 1,0 | +3,0 | alcance a +3 m: 5,20 corriendo · 3,47 andando |
| A3 P2 → P3 | 2,0 | 0 | 48,9 % corriendo · 73 % andando |
| A4 P3 → E1 (abajo, en pausa) | 1,5 | 0 | 36,7 % |
| A5 E1 (arriba, en pausa) → P4 | 1,5 | 0 | 36,7 % |
| A6 P4 → Pasarela | 0 | 0 | continuo |

- **E1:** sube 1,5 m a 1 m/s con pausas de 1,5 s; ciclo de 6 s. Borde
  violeta, flecha violeta hacia arriba en la cara oeste y zumbido en bucle
  (−14 dB, se oye a menos de 10 m).
- **Foso:** suelo de musgo a **Y = −2,5** en X ∈ [0, 32,5] × Z ∈ [−6, 6],
  con paredes hasta Y = 0. Los pilares bajan hasta el suelo del foso: no hay
  huecos donde quedarse atascado. Rampa de 5,5 m (24,4°) a Z = 3,5 que sube
  hacia el oeste hasta la **Repisa** junto al Pad.
- Entry `(0, 0,1, 0)`, Exit `(38,5, 4,6, 0)`; el Laberinto 2 queda a Y = 4,5.

**Desviación del diseño:** el diseño ponía el foso a Y = −2. A esa altura
el jugador (1,8 m) no cabe bajo Pad y P1 (cara inferior a −0,5) y no podría
llegar desde el hueco A1 hasta el pie de la rampa. Se baja a −2,5, como en el
Parkour A del Nivel 3. Anotado en `diseno.md` §4.

## 4. Pruebas

Verificación headless de `levels/_verify_l4_phase_4.tscn`:
**271 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Datos:** posiciones, tamaños y superficies del diseño; pilares macizos
  hasta el foso; T1 a ras de P1 con el borde lejano en el borde de P1; E1
  (recorrido, velocidad, pausa, ciclo de 6 s, arriba a la altura de P4);
  huecos y desniveles de A1–A6 calculados desde la geometría; saltos
  normales ≤ 49 % del alcance; alcance de A2 a +3 m; sin trampolín no se
  sube a P2; andando desde el borde cercano de T1 se llega a P2; CP1 sobre
  P4; foso, paredes, repisa y rampa.
- **Sección:** tablas, `validate_jumps()`, Entry/Exit, KillZone, cielo,
  niebla y sol; materiales (piedra blanca + naranja, musgo sin borde, lima en
  T1, violeta en E1); cinemática de E1 en 0 / 1,4 / 2,25 / 3,75 / 6 s;
  flecha hacia +Y en la cara oeste; zumbido sonando; rayos sobre cada pieza y
  bajo cada hueco; el jugador cabe bajo Pad y P1; pilares macizos; reconstruir
  no duplica nodos ni decoraciones.
- **Con un Player real** (bot con `Input.action_press`):

| Recorrido | Resultado |
|---|---|
| Corriendo, Pad → final de la pasarela | **12,1 s**. T1 lanza una vez; cima 3,73 m aunque se pulsa salto justo tras el lanzamiento; aterriza en P2 a X = 13,15; toma E1 con desplazamiento 0,000 (pausa de abajo) y lo deja con 1,500 (pausa de arriba); activa CP1 y el checkpoint pasa a CP1 |
| Andando | **18,0 s**. Aterriza en P2 a X = 10,90 (0,4 m dentro) |
| Parado sobre T1 | Se relanza al menos dos veces y vuelve a caer sobre P1 |
| Caída por A1, A2, A3, A4 y A5 | Llega al suelo del foso (Y = −2,5), vuelve por la rampa a la repisa y al Pad |
| Toda la prueba | **0 respawns** |

El tiempo de los recorridos incluye la espera a que E1 empiece la pausa de
abajo (hasta 6 s).

### Aviso al cerrar en headless

Al salir aparece `1 resources still in use at exit`: es el zumbido de E1,
un `AudioStreamPlayer3D` en bucle. Es el mismo aviso de audio que ya daban
`victory_chime` y `jump_pad` en headless; pararlo en `_exit_tree` no lo
quita, así que no se añade código para ello. No afecta al juego.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 64 y 88 comprobaciones, 0 fallos |
| Nivel 4, fases 2 y 3 (y la 4 en la misma tanda: 271, 0 fallos) | 73 y 111 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_4.tscn --quit-after 30000
```

Para jugarlo: abre `levels/level_4/tests/test_parkour_a.tscn` y pulsa **F6**.

## 6. Prueba manual pendiente

- Si el salto andando con T1 (aterriza a 0,4 m del borde de P2) se siente
  justo; corriendo sobra margen. Si se queda corto, cae al foso y vuelve.
- Si la flecha y el zumbido bastan para entender que hay que esperar a E1
  abajo.

## 7. Siguiente fase

Fase 5: **Laberinto 2 — «El Jardín Alto»** (Y = 4,5).

- Mapa, guías y muros bajos en `Level4Data`; `Level4Maze` con
  `maze_index` = Laberinto 2.
- Ojo: el recuento por BFS da 5 callejones frente a los 4 del diseño, porque
  la casilla de entrada abierta al oeste cuenta como uno.
