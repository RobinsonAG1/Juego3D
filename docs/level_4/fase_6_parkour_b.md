# Nivel 4 — Fase 6: Parkour B («La Escalera del Viento»)

Fecha: 2026-12-06
Estado: construido y verificado.
Diseño de referencia: [diseno.md](diseno.md) §6.

## 1. Objetivo

Construir el último parkour del Nivel 4: sube de Y = 0 a Y = 9 (de 4,5 a
13,5 en el mundo) sobre **vacío real**, con dos trampolines, una lanzadera y
un elevador. Caer lleva a la KillZone y se reaparece en CP2 o CP3. La meta
lleva al Nivel 5; mientras no exista, muestra «Nivel 5 próximamente».

## 2. Archivos de la fase

### Nuevos

| Archivo | Contenido |
|---|---|
| `prefabs/world/level_goal_l4.tscn` | Meta del Nivel 4: hereda de `level_goal_l2.tscn` con `next_level = "res://levels/level_5.tscn"` y `message = "Nivel 5 próximamente"` |
| `levels/level_4/parkour_b.tscn` | Sección: piedra blanca con borde naranja, META dorada, cielo de jardín con niebla 0,003, sol con sombras, `Entry`/`Exit` y KillZone local |
| `levels/level_4/tests/test_parkour_b.tscn` | Prueba aislada con el Player sobre CP2 |
| `scripts/levels/test_level_4_parkour_b.gd` | Arranque de la prueba (congelado de un paso de física) |
| `scripts/tests/verify_l4_phase_6_parkour_b.gd` + `levels/_verify_l4_phase_6.tscn` | Verificación automática con bot |

### Modificados de forma aditiva

| Archivo | Cambio |
|---|---|
| `scripts/levels/level_4_data.gd` | Alturas del Parkour B y sus tablas: fijas, M7 y E2, T2 y T3, CP2 y CP3, saltos B1–B8 y meta |
| `scripts/levels/level_4_section.gd` | `section_key` admite `parkour_b` (con tabla de metas) |

## 3. Trazado

Coordenadas locales (Y = 0 es Y = 4,5 en el mundo), línea central Z = 0.
Todas las fijas tienen 0,5 m de grosor.

| Pieza | Tipo | X | Tamaño X × Z | Superficie |
|---|---|---|---|---:|
| PlataformaCP2 (CP2) | Fija | [0, 4] | 4 × 4 | 0 |
| J1 (+ T2 en [8, 10]) | Fija | [6, 10] | 4 × 4 | 0 |
| J2 | Fija | [11, 17] | 6 × 4 | 3 |
| M7 | Lanzadera X | [19, 22] → [23, 26] | 3 × 3 | 3 |
| Isla (CP3) | Fija | [28, 33] | 5 × 5 | 3,5 |
| E2 | Elevador | [34,5, 37,5] | 3 × 3 | 3,5 → 5,5 |
| J3 (+ T3 en [41, 43]) | Fija | [39, 43] | 4 × 4 | 5,5 |
| J4 | Fija | [44, 50] | 6 × 4 | 8,5 |
| META (meta) | Fija, borde dorado | [52, 56] | 4 × 4 | 9 |

| Salto | Hueco | Desnivel | Comprobación |
|---|---:|---:|---|
| B1 CP2 → J1 | 2,0 | 0 | 48,9 % |
| B2 T2 → J2 (trampolín) | 1,0 | +3,0 | 5,20 m corriendo / 3,47 m andando |
| B3 J2 → M7 (pausa cercana) | 2,0 | 0 | 48,9 % |
| B4 M7 (pausa lejana) → Isla | 2,0 | +0,5 | 54,9 % del alcance con subida |
| B5 Isla → E2 (abajo) | 1,5 | 0 | 36,7 % |
| B6 E2 (arriba) → J3 | 1,5 | 0 | 36,7 % |
| B7 T3 → J4 (trampolín) | 1,0 | +3,0 | 5,20 m corriendo / 3,47 m andando |
| B8 J4 → META | 2,0 | +0,5 | 54,9 % |

- **M7:** recorrido (4, 0, 0) a 2 m/s con pausas de 0,8 s (más que los
  0,68 s de un salto); 2,8 s entre extremos, ciclo de 5,6 s.
- **E2:** sube 2 m a 1 m/s con pausas de 1,5 s; ciclo de 7 s. Flecha violeta
  y zumbido, como E1. Se espera sobre la Isla (fija, con CP3).
- **KillZone local** con el centro a Y = −6 (cara superior a −5), de X = −6
  a 62 y 40 m de ancho.
- Entry `(0, 0,1, 0)`, Exit `(56, 9,1, 0)`. Meta en `(54, 9, 0)`.

## 4. Pruebas

Verificación headless de `levels/_verify_l4_phase_6.tscn`:
**240 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Datos:** posiciones, tamaños, superficies y grosores del diseño; META
  dorada; T2 y T3 a ras de su plataforma con el borde lejano en el borde;
  M7 (pausa > salto, deriva de 1,36 m) y E2 (ciclo de 7 s, abajo a la altura
  de la Isla y arriba a la de J3); huecos y desniveles de B1–B8 calculados
  desde la geometría; saltos en llano ≤ 49 % y con subida ≤ 0,6 m y ≤ 55 %;
  llegadas de trampolín de 6 m (andando se llega y corriendo no se pasa);
  CP2, CP3 y meta sobre plataformas fijas.
- **Sección:** tablas, `validate_jumps()`, Entry/Exit, KillZone (posición,
  cobertura, capa 4 y máscara 2), cielo y sol; materiales; móviles con su
  base, recorrido y borde violeta; solo E2 lleva flecha y zumbido;
  trampolines lima; CP2, CP3 y meta (lleva al Nivel 5 con el mensaje
  «Nivel 5 próximamente» y sonido); rayos sobre cada fija y **vacío real**
  bajo los 8 huecos.
- **Con un Player real** (bot con `Input.action_press`):

| Prueba | Resultado |
|---|---|
| Recorrido corriendo CP2 → META | **22,5 s** con las esperas a M7 y E2. T2 lanza una vez y la cima es 3,73 m aunque se pulse salto justo tras el lanzamiento. Despega a M7 en su pausa cercana, viaja sobre ella y salta a la Isla en la pausa lejana. Activa CP3, toma E2 abajo (desplazamiento 0,000) y lo deja arriba (2,000). T3 lo lanza a J4 y salta a la META |
| Meta | Muestra «Nivel 5 próximamente», no cambia de escena y el jugador sigue sobre la META |
| Andando sobre T2 y T3 | Aterriza en J2 a X = 11,43 y en J4 a X = 44,43 (0,43 m dentro) |
| Parado sobre T3 | Se relanza y nunca baja de J3 |
| Caída entre la Isla y E2 | Respawn en CP3 en 1,5 s, de pie |
| Caída en B1 con CP2 | Respawn en CP2 en 1,3 s, de pie |
| Recorrido completo | 0 respawns |

### Regresiones

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 64 y 88 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 5 | 73, 111, 271 y 110 comprobaciones, 0 fallos |
| `level_1`, `level_2`, `level_3` y las pruebas aisladas de los Niveles 3 y 4 | Sin errores |

Al cerrar en headless aparece el mismo aviso de audio que en la Fase 4 (el
zumbido de E2 en bucle). No afecta al juego.

## 5. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_l4_phase_6.tscn --quit-after 30000
```

Para jugarlo: abre `levels/level_4/tests/test_parkour_b.tscn` y pulsa **F6**.

## 6. Prueba manual pendiente

- Si se entiende que hay que esperar a M7 en el borde de J2 y saltar en
  cuanto llega.
- B4 y B8 (+0,5 m, 2 m de hueco) piden correr: andando quedan al 82 % del
  alcance.

## 7. Siguiente fase

Fase 7: **ensamblado** de `levels/level_4.tscn` (Maze1 → ParkourA → Maze2 →
ParkourB con el ensamblador, offset 1,5 m) y la meta del Nivel 3 pasa a
cargar el Nivel 4.
