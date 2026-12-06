# Explorador — Fase 3: estados especiales

Fecha: 2026-12-06
Estado: construido y verificado. Aún no sustituye a la cápsula del Player.

## 1. Objetivo

Las reacciones puntuales del personaje: saltito al activar un checkpoint,
celebración en la meta, giro para un futuro doble salto y parpadeo mientras
es invulnerable.

**Sin pañuelo.** El encargo incluía un pañuelo con movimiento secundario; el
personaje de referencia no lo lleva y se decidió no añadirlo. El movimiento
secundario lo hace la mochila (Fase 2).

## 2. Archivos

| Archivo | Cambio |
|---|---|
| `scripts/player/explorer_model.gd` | `play_checkpoint()`, `play_celebrate()`, `play_double_jump()`, `set_ghost()`, `is_ghost()`, `get_action()` y el grupo **Estados especiales** |
| `scripts/player/character_test.gd` | Teclas 6–9 |
| `scripts/tests/verify_explorer_phase_3_special.gd` + `levels/_verify_explorer_phase_3.tscn` | Verificación automática (nuevos) |

## 3. Los estados

| Función | Qué hace | Duración |
|---|---|---|
| `play_checkpoint()` | Saltito de 0,3 m levantando los brazos; acaba con un pequeño aterrizaje | 0,36 s |
| `play_celebrate(hops = 3)` | Saltos de 0,45 m con los brazos arriba y la cabeza hacia atrás | 0,5 s por salto |
| `play_double_jump()` | Una vuelta completa sobre sí mismo, con arranque y frenada suaves | 0,25 s |
| `set_ghost(true / false)` | Parpadeo semitransparente, 8 veces por segundo, entre 30 % y 75 % de opacidad | Hasta apagarlo |

`get_action()` devuelve la acción en curso (`checkpoint`, `celebrate`,
`double_jump`) o vacío. `get_state()` sigue devolviendo el estado de
movimiento de la Fase 2.

### Cómo conviven con el movimiento

- Las acciones se **suman** a la animación de movimiento: un checkpoint
  tocado corriendo da el saltito sin dejar de correr.
- En el aire, el checkpoint solo levanta los brazos; no añade un salto sobre
  el salto.
- Una acción nueva sustituye a la que estuviera en curso.
- El saltito y el giro se aplican a los pivotes internos (`Body`, `LegL`,
  `LegR`), **no** a la posición ni a la rotación del nodo del modelo, que son
  de quien lo use: el jugador seguirá orientándolo hacia donde se mueve.
- El doble salto no existe todavía en el juego: `play_double_jump()` queda
  hecho y sin conectar.

### Limitación conocida del parpadeo

Mientras parpadea, alguna pieza del propio personaje se transparenta a
través de otra (por ejemplo, la mochila a través del torso). Dura lo que la
invulnerabilidad, 1 s. Si molesta, la alternativa es parpadear mostrando y
ocultando el modelo, sin transparencia.

## 4. Escena de prueba

`levels/tests/character_test.tscn` (F6):

| Tecla | Estado |
|---|---|
| 1–5 | Reposo, correr / andar, saltar, caer, aterrizar |
| 6 | Checkpoint |
| 7 | Victoria |
| 8 | Fantasma (alterna) |
| 9 | Giro de doble salto; en pleno salto da un segundo impulso |
| ← / →, F | Girar la cámara; alternar frente y espalda |

## 5. Pruebas

`levels/_verify_explorer_phase_3.tscn`: **65 comprobaciones, 0 fallos**,
igual con `--fixed-fps 60` que a velocidad real.

- **Checkpoint:** saltito de 0,3 m en 0,36 s, brazos por encima de 120°, los
  pies nunca bajan del suelo, aterrizaje al final y vuelta al reposo.
- **Victoria:** tres saltos de 0,45 m en 1,5 s, brazos arriba más del 70 %
  del tiempo; se puede pedir un solo salto.
- **Doble salto:** 0,25 s, giro siempre en el mismo sentido, media vuelta a
  la mitad, cuerpo y piernas girando como una pieza, y al acabar queda
  mirando al frente con su pose de salto.
- **Fantasma:** todos los materiales parpadean a la vez entre 0,30 y 0,75,
  8 veces por segundo, sin cambiar colores ni pose; se mantiene al
  reconstruir el modelo y al apagarlo vuelve a ser opaco.
- **Combinaciones:** checkpoint en el aire y corriendo, acción que sustituye
  a otra, `reset_pose()` y carrera sin acciones igual que en la Fase 2.
- En todas, el nodo del modelo no se mueve ni gira.
- **Teclas 6–9** de la escena de prueba.
- La colisión y el visual del Player no han cambiado.

Las Fases 1 y 2 siguen pasando: 114 y 72 comprobaciones, 0 fallos.

Capturas: [victoria](img/pose_celebrate.png) y [fantasma](img/pose_ghost.png).

## 6. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_3.tscn --quit-after 6000
```

## 7. Siguiente fase

Fase 4: **integración con el jugador y la cámara**. El explorador sustituye
a la cápsula azul dentro de `Visual`, `player.gd` le pasa la velocidad en
cada paso, y se conectan el checkpoint, la meta y la invulnerabilidad. Es la
primera fase que toca el juego, así que incluye la regresión completa de los
cinco niveles.
