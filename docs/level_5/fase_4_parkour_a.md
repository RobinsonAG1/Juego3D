# Nivel 5 — Fase 4: Parkour A («Las Murallas»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §4.

## 1. Objetivo

Construir el primer parkour del nivel final y estrenar los **peligros en una
sección**: una **barredora** en P2 y un **péndulo** sobre el Bastión. Repasa
las plataformas frágiles y el trampolín, y sube de Y = 0 a Y = 3,5 sobre
**vacío real**: caer o tocar un peligro devuelve al último checkpoint.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `scripts/levels/level_5_section.gd` | `Level5Section` (`@tool`, hereda de `Level4Section`): carga las tablas desde `Level5Data`, incluida la de peligros |
| `levels/level_5/parkour_a.tscn` | Sección: plataformas de obsidiana, ambiente del eclipse, `Entry`/`Exit` y KillZone local |
| `levels/level_5/tests/test_parkour_a.tscn` + `scripts/levels/test_level_5_parkour_a.gd` | Prueba aislada (el Player empieza en CP1) |
| `scripts/tests/verify_l5_phase_4_parkour_a.gd` + `levels/_verify_l5_phase_4.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/parkour_section.gd` | Nueva tabla `hazard_table` (`name`, `kind` = `pendulum`/`sweeper`/`spikes`, `position` y, opcionales, `yaw_degrees` y `time_offset`), escenas `pendulum_scene`, `sweeper_scene` y `spike_trap_scene`, y `get_hazards()`. Cada peligro conserva los parámetros de su prefab. Con la tabla vacía se construye exactamente lo mismo que antes. |
| `scripts/levels/level_5_data.gd` | Tablas del Parkour A: plataformas, frágiles, trampolín, checkpoints, peligros y saltos |

`Level3Section` y `Level4Section` no cambian: nunca rellenan `hazard_table`.

## 3. Recorrido

Coordenadas locales: Y = 0 es la cara superior de PlataformaCP1.

```text
 Y 3,5                                     ┌──Bastión──P──CP2─┬─Pasarela─┐ Exit
                                           │   (macizo)       │          │
 Y 0,5                          ┌P3──T1┐   │                  └──────────┘
 Y 0   ┌CP1┐  ┌P1┐ ┌──P2──┐ ┌C1┐ ┌C2┐                         P = péndulo
       └───┘  └──┘ │  B   │ └──┘ └──┘                         B = barredora
       0   4 6,5 9,5 11,5 17,5 19,5 22,5 24,5 27,5 29,5 33,5 34,5 44,5 50,5
```

| Pieza | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| PlataformaCP1 | Fija | 4 × 4 | 2,0 | 0,0 | **CP1** en el centro |
| P1 | Fija | 3 × 3 | 8,0 | 0,0 | |
| P2 | Fija | 6 × 6 | 14,5 | 0,0 | **Barredora** en el centro |
| C1, C2 | **Frágiles** | 3 × 3 | 21,0 / 26,0 | 0,0 | Borde cian; ceden a los 0,7 s y vuelven a los 3 s |
| P3 | Fija | 4 × 4 | 31,5 | 0,5 | **T1** en X = 32,5 (borde lejano a ras de P3) |
| Bastión | Fija, **maciza** | 10 × 4 | 39,5 | 3,5 | Muralla de 6 m (hasta Y = −2,5); **péndulo** en X = 40; **CP2** en X = 43 |
| Pasarela | Fija | 6 × 3 | 47,5 | 3,5 | Exit en `(50,5, 3,6, 0)` |

- Todas las piezas fijas son de obsidiana con el borde naranja de siempre.
- **KillZone local** a Y = −6, de X = −7 a 57 y 40 m de ancho.
- La sección lleva el ambiente del eclipse (cielo violeta oscuro, niebla
  violeta 0,008, luz ambiental 0,25, sol frío de 0,35 con sombras).

**Precisión sobre el diseño:** el diseño no fijaba el grosor del Bastión. Es
un bloque **macizo** de muralla, como los pilares del Nivel 4: así el salto
con trampolín nunca puede pasar por debajo de una losa, y la sección se lee
como lo que dice su nombre.

### Saltos

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| A1 | CP1 → P1 | **2,5** | 0,0 | **61,1 %** del alcance corriendo (andando no es fiable: 92 %) |
| A2 | P1 → P2 | 2,0 | 0,0 | 48,9 % |
| A3 | P2 → C1 | 2,0 | 0,0 | 48,9 % |
| A4 | C1 → C2 | 2,0 | 0,0 | 48,9 % |
| A5 | C2 → P3 | 2,0 | +0,5 | 54,9 % del alcance con subida |
| A6 | T1 → Bastión (trampolín) | 1,0 | +3,0 | Alcance 5,20 m corriendo / 3,47 m andando |
| A7 | Bastión → Pasarela | 0 | 0,0 | Continuo |

### Peligros

- **Barredora** (centro de P2): el brazo de 3,2 m pasa por toda la plataforma
  menos las esquinas (con los pies a 3,68 m del eje no llega). Su poste
  sólido (r = 0,3 m) obliga a rodearlo.
- **Péndulo** (X = 40, oscila a lo ancho): franja de peligro de X = 39,45 a
  40,55 para el centro del jugador. El peor aterrizaje del trampolín llega a
  X = 38,7: aterrizar nunca coincide con el péndulo.
- Golpear un peligro antes de CP2 devuelve a CP1; CP2 está pasado el péndulo.

## 4. Pruebas

Verificación headless de `levels/_verify_l5_phase_4.tscn`:
**234 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (34 s reales).

- **Datos:** posición, tamaño y superficie de las 8 piezas; Bastión macizo;
  frágiles con los tiempos de su escena; T1 a ras de P3; cada hueco y
  desnivel de la tabla de saltos igual al de la geometría; porcentajes de A1
  y A5; alcance del trampolín; el brazo llega a los bordes de P2 pero no a
  las esquinas, ni a P1 ni a C1; peor aterrizaje (38,7) antes de la franja
  del péndulo (39,45); CP2 pasado el péndulo; Exit en el borde de la Pasarela.
- **Sección generada:** tablas cargadas, saltos válidos, Entry/Exit,
  KillZone (altura, cobertura, capa y máscara), ambiente, piezas fijas de
  obsidiana, frágiles cian, T1, CP1, CP2, barredora y péndulo con los valores
  de sus prefabs; rayos sobre cada superficie, vacío bajo cada hueco, Bastión
  macizo hasta su pie, poste sólido y libre el carril del bot; reconstruir no
  duplica.
- **Con un Player real** (bot con `Input.action_press`, carril Z = 0,9):

| Prueba | Resultado |
|---|---|
| Parado a 2 m del eje de la barredora | Un golpe y reaparece en CP1 de pie |
| Parado en la franja del péndulo (antes de CP2) | Un golpe y reaparece en CP1 de pie |
| Parado sobre C1 | Cede, cae a la KillZone, reaparece en CP1 y C1 vuelve |
| En una esquina de P2 durante 5 s | Ningún golpe |
| Ventana para salir de P1 hacia P2 | **60 %** de cada vuelta de la barredora |
| Ventana para cruzar el péndulo desde X = 38 | **59 %** de cada periodo |
| Saliendo de P1 en mal momento | El brazo le golpea al cruzar P2 y reaparece en CP1 |
| **Recorrido completo corriendo** | A1, espera a la barredora, A2–A5 sin pararse, T1 lo lanza al Bastión (aterriza en X ≈ 36,7), espera al péndulo, cruza, activa CP2 y llega a la Exit en **11,3 s**, sin golpes ni respawns |
| Caída desde la Pasarela | Reaparece en CP2 |

Las dos ventanas confirman que los peligros **obligan a mirar** (no se puede
pasar a ciegas siempre) pero sin castigar: más de la mitad del ciclo es
segura.

### Cómo cronometra el bot

Antes de salir, el bot simula su propio movimiento (aceleración de 20 m/s²,
saltos de 7,5 m/s, gravedad de 22) con el reloj del peligro y un margen de
0,25 m. Solo sale si en ninguna posición la hoja o el brazo tocarían su
cápsula. Para la prueba del mal momento busca el caso contrario y comprueba
que el golpe llega de verdad.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 104 comprobaciones, 0 fallos |
| Nivel 5, fases 2 y 3 | 114 y 180 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3, 4 y 5 | Sin errores |

Los Parkour A y B de los Niveles 3 y 4 siguen igual con la tabla de peligros
vacía: la ampliación de `parkour_section.gd` no les afecta.

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_4.tscn --quit-after 40000
```

Para jugarlo: abre `levels/level_5/tests/test_parkour_a.tscn` y pulsa **F6**.

## 6. Siguiente fase

Fase 5: **Laberinto 2 — «El Patio de los Pinchos»** (15 × 11, a Y = 3,5).

- `maze_features.gd`: símbolo `X` (trampa de pinchos) de forma aditiva.
- `Level5Data`: mapa con entrada oeste abierta, CP3 en la casilla de entrada,
  pinchos X1 y X2 desfasados 1,3 s y el muro bajo W3 que los evita.
- Para la prueba manual: si el péndulo se ve venir a tiempo desde el
  aterrizaje del trampolín y si la barredora se entiende como «sáltala o
  espérala».
