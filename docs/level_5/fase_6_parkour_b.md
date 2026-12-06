# Nivel 5 — Fase 6: Parkour B («La Escalera del Eclipse»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §6.

## 1. Objetivo

Construir el último tramo del juego. Sube de Y = 3,5 a Y = 9,5 en el nivel
ensamblado y repasa todo lo aprendido:

- la lanzadera M8 y la barredora en J2;
- el elevador E3, que se espera en el Rellano;
- tres frágiles seguidas, con **B9, el salto más exigente del juego**;
- el trampolín T2;
- los **dos péndulos desfasados** de la Puerta del Eclipse.

Termina en la CUMBRE con la **meta final**.

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `levels/level_5/parkour_b.tscn` | Sección: obsidiana, ambiente del eclipse, `Entry`/`Exit`, KillZone local y meta final (`level_goal_final.tscn`) |
| `levels/level_5/tests/test_parkour_b.tscn` + `scripts/levels/test_level_5_parkour_b.gd` | Prueba aislada (el Player empieza en CP4) |
| `scripts/tests/verify_l5_phase_6_parkour_b.gd` + `levels/_verify_l5_phase_6.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/level_5_data.gd` | Tablas del Parkour B: plataformas, móviles, frágiles, trampolín, checkpoints, peligros, saltos y meta |
| `scripts/levels/level_5_section.gd` | Clave `parkour_b`. Las móviles toman la superficie de obsidiana de la sección y conservan su borde violeta (`get_moving_platforms()`) |

`parkour_section.gd` no cambia: la tabla de peligros de la Fase 4 ya cubre
los péndulos desfasados con `time_offset`.

## 3. Recorrido

Coordenadas locales: Y = 0 es la cara superior de PlataformaCP4.

| Pieza | Tipo | Tamaño X × Z | Centro X | Superficie | Notas |
|---|---|---|---:|---:|---|
| PlataformaCP4 | Fija | 4 × 4 | 2,0 | 0,0 | **CP4** en el centro |
| M8 | **Lanzadera** X | 3 × 3 | 7,5 → 11,5 | 0,0 | Borde violeta |
| J1 | Fija | 4 × 4 | 17,0 | 0,5 | |
| J2 | Fija | 6 × 6 | 24,0 | 0,5 | **Barredora** en el centro |
| Rellano | Fija | 3 × 3 | 30,5 | 0,5 | Se espera al elevador lejos de la barredora |
| E3 | **Elevador** | 3 × 3 | 35,0 | 0,5 → 3,0 | Flecha violeta y zumbido |
| Isla | Fija | 5 × 5 | 40,5 | 3,0 | **CP5** en el centro |
| C3, C4, C5 | **Frágiles** | 3 × 3 | 46,5 / 51,5 / 57,0 | 3,0 | Borde cian; ceden a los 0,7 s y vuelven a los 3 s |
| J3 | Fija | 4 × 4 | 62,5 | 3,0 | **T2** en X = 63,5, a ras del borde este |
| Puerta del Eclipse | Fija, **maciza** | 14 × 4 | 72,5 | 6,0 | Muro de 6 m; **CP6** en X = 67; péndulos en X = 72 y 76 |
| CUMBRE | Fija | 6 × 6 | 84,5 | 6,0 | **Borde dorado**, meta final en el centro |

| Móvil | `travel` | `speed` | `pause_time` | Resultado |
|---|---|---:|---:|---|
| M8 | (4, 0, 0) | 2,0 | 0,75 | 2,75 s entre extremos; deriva 1,36 m en un salto (0,68 s < 0,75 s de pausa) |
| E3 | (0, 2,5, 0) | 1,25 | 1,2 | Ciclo de 6,4 s |

- **KillZone local** a Y = −6, de X = −8 a 96 y 40 m de ancho.
- **Exit** en `(87,5, 6,1, 0)`, el borde este de la CUMBRE. Es la última
  sección, pero el marcador sigue la convención de las demás.

**Precisiones sobre el diseño:**

- La **Puerta** es un bloque **macizo** desde Y = 0, como el Bastión del
  Parkour A. Así el salto con trampolín nunca pasa por debajo de una losa.
- Las **móviles** usan la obsidiana de la sección en vez de la arenisca de su
  prefab. El borde violeta, que es lo que las identifica, no cambia.

### Saltos

| # | Salto | Hueco | Desnivel | Comprobación |
|---|---|---:|---:|---|
| B1 | CP4 → M8 (pausa cercana) | 2,0 | 0,0 | 48,9 % |
| B2 | M8 (pausa lejana) → J1 | 2,0 | +0,5 | 54,9 % del alcance con subida |
| B3 | J1 → J2 | 2,0 | 0,0 | 48,9 % |
| B4 | J2 → Rellano | 2,0 | 0,0 | 48,9 % |
| B5 | Rellano → E3 (abajo) | 1,5 | 0,0 | 36,7 % |
| B6 | E3 (arriba) → Isla | 1,5 | 0,0 | 36,7 % |
| B7 | Isla → C3 | 2,0 | 0,0 | 48,9 % |
| B8 | C3 → C4 | 2,0 | 0,0 | 48,9 % |
| **B9** | C4 → C5 | **2,5** | 0,0 | **61,1 %**, el máximo del juego; andando sería el 92 % |
| B10 | C5 → J3 | 2,0 | 0,0 | 48,9 % |
| B11 | T2 → Puerta (trampolín) | 1,0 | +3,0 | Alcance 5,20 m corriendo / 3,47 m andando |
| B12 | Puerta → CUMBRE | 2,0 | 0,0 | 48,9 % |

Ningún salto sin trampolín supera el 61,1 % ni sube más de 0,6 m.

**El trampolín y la cara de la Puerta:** para no chocar con el muro, los pies
tienen que ir a +3 m al llegar a él. Corriendo, eso pide lanzarse antes de
X = 63,2. El aterrizaje más largo de B10 cae en X = 62,6, así que siempre
hay sitio.

### Peligros

- **Barredora** (centro de J2): igual que la del Parkour A. El brazo de
  3,2 m barre toda J2 menos las esquinas y no llega ni a J1 ni al Rellano.
- **Péndulos de la Puerta** (X = 72 y 76, oscilan a lo ancho): periodo de
  2,4 s, el segundo desfasado 0,6 s (un cuarto de periodo). Cuando uno pasa
  por el centro, el otro está en un extremo.
  - Entre las dos franjas quedan 2,9 m para pararse.
  - El peor aterrizaje del trampolín (X = 69,7) queda antes de la primera
    franja (71,45).
- **CP6** (X = 67) está entre el borde de la Puerta y el primer péndulo. La
  cima del trampolín pasa a solo 0,84 m sobre la Puerta, por debajo de los
  3 m del cilindro del checkpoint: nadie puede saltar por encima de CP6 sin
  activarlo.

## 4. Pruebas

Verificación headless de `levels/_verify_l5_phase_6.tscn`:
**367 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real (59 s reales; a velocidad real el recorrido completo tarda 31,1 s,
porque se cuentan también las esperas a los péndulos y a la barredora).

- **Datos:**
  - Posición, tamaño y superficie de las 13 piezas; la Puerta maciza y la
    CUMBRE dorada.
  - M8: deriva, pausa y tiempo entre extremos. E3: ciclo y alturas.
  - T2 a ras de J3; cada hueco y desnivel de la tabla igual al de la
    geometría; porcentajes de B2, B5/B6 y B9 y los límites del 61,1 % y de
    0,6 m.
  - Trampolín: alcance y lanzamiento a tiempo de superar la Puerta.
  - Alcance de la barredora; desfase de los péndulos; sitio entre franjas.
  - Checkpoints y meta.
- **Sección generada:**
  - Tablas, saltos válidos, Entry/Exit, KillZone, ambiente y materiales.
  - M8 y E3 de obsidiana con borde violeta; solo E3 lleva flecha y zumbido.
  - Frágiles, T2, CP4–CP6 y la meta final (FinalGoal hacia el Nivel 1).
  - Barredora y péndulos con los valores de su prefab y los relojes 0,6 s
    desfasados.
  - Rayos sobre cada superficie, vacío bajo los 12 huecos, la Puerta maciza
    hasta su pie y el poste sólido.
  - Reconstruir no duplica.
- **Con un Player real** (bot con `Input.action_press`, carril Z = 0,9):

| Prueba | Resultado |
|---|---|
| Parado a 2 m del eje de la barredora | Un golpe y reaparece en CP4 de pie |
| En una esquina de J2 durante 5 s | Ningún golpe |
| Ventana para salir de J1 hacia J2 | **60 %** de cada vuelta (2,9 s) |
| Ventana para cruzar cada péndulo | **59 %** de cada periodo (1,4 s) |
| Ventana para cruzar **los dos de una carrera** | **45 %** de cada periodo (1,1 s) |
| Saliendo de J1 en mal momento | El brazo le golpea al cruzar J2 y reaparece en CP4 |
| **Recorrido completo corriendo** | B1 en la pausa cercana de M8, viaje y B2 en la lejana; barredora; Rellano; E3 abajo y arriba (CP5); tres frágiles sin pararse; T2 a la Puerta (aterriza en X ≈ 67,7, CP6); los dos péndulos y B12. Toca la meta final en **27,5 s**, con el mensaje «¡Has completado los 5 niveles!», sin golpes ni respawns |
| Parado en la franja de cada péndulo | Un golpe y reaparece en CP6 |
| Cruzando la Puerta en mal momento | Una hoja le golpea y reaparece en CP6 |
| Parado sobre C3 (con CP5) | Cede, cae, reaparece en CP5 y C3 vuelve |
| Caída en el hueco del elevador (con CP4) | Reaparece en CP4 |

La meta final vuelve al Nivel 1 a los 6 s; eso ya se prueba en la Fase 2.
Aquí la espera se alarga para que la prueba no cambie de escena.

Todos los peligros dejan más de 0,9 s seguros por ciclo, como pide el
criterio de aceptación.

### Cómo cronometra el bot

Antes de salir de J1 o de la Puerta, el bot simula su propia carrera con el
reloj de cada peligro y solo sale si ninguna hoja ni brazo tocaría su
cápsula (con margen). En la Puerta simula los dos péndulos a la vez. Para
las pruebas de mal momento busca justo el caso contrario y comprueba que el
golpe llega.

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 104 comprobaciones, 0 fallos |
| Nivel 5, fases 2 a 5 | 114, 180, 234 y 139 comprobaciones, 0 fallos |
| `level_1` a `level_4` y las pruebas aisladas de los Niveles 3, 4 y 5 | Sin errores |

El Parkour A del Nivel 5 sigue igual: `Level5Section` solo añade la clave
`parkour_b`, y la superficie de obsidiana de las móviles no le afecta porque
no tiene ninguna.

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l5_phase_6.tscn --quit-after 60000
```

Para jugarlo: abre `levels/level_5/tests/test_parkour_b.tscn` y pulsa **F6**.
Al tocar la meta, el juego vuelve al Nivel 1 a los 6 s.

## 6. Siguiente fase

Fase 7: **ensamblado del Nivel 5**.

- `levels/level_5.tscn` + `scripts/levels/level_5.gd`: Laberinto 1,
  Parkour A, Laberinto 2 y Parkour B unidos con `LevelAssembler`, con la
  palanca, los checkpoints CP1–CP6 y la meta final.
- La meta del Nivel 4 pasa a cargar el Nivel 5.
- Para la prueba manual:
  - si se entiende que hay que cruzar los dos péndulos de una carrera o
    pararse entre ellos;
  - si B9 se lee como el salto que pide ir corriendo.
