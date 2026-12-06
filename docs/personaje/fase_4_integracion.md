# Explorador — Fase 4: integración con el jugador

Fecha: 2026-12-06
Estado: construido y verificado. El explorador ya es el personaje del juego.

## 1. Objetivo

Sustituir la cápsula azul por el explorador en los cinco niveles sin cambiar
nada de cómo se juega: misma colisión, misma física y misma cámara.

## 2. Archivos

| Archivo | Cambio |
|---|---|
| `prefabs/player/player.tscn` | `Visual` ya no tiene `Body` ni `Visor`: contiene `Explorer` (`ExplorerModel`) |
| `scripts/player/player.gd` | Pasa la velocidad al modelo en cada paso, conecta el checkpoint y la invulnerabilidad, y añade `celebrate()` |
| `scripts/world/final_goal.gd` | Al tocar la meta final llama a `celebrate()` del jugador |
| `scripts/tests/verify_explorer_phase_4_player.gd` + `levels/_verify_explorer_phase_4.tscn` | Verificación automática (nuevos) |
| `scripts/tests/verify_explorer_phase_1…3` | Comprueban que el Player lleva el explorador |

## 3. Cómo queda el jugador

```
Player (CharacterBody3D)
├── CollisionShape3D        cápsula 0,4 × 1,8 m (sin cambios)
├── Visual                  lo orienta player.gd hacia el movimiento
│   └── Explorer            ExplorerModel
└── CameraPivot → SpringArm3D → Camera3D   (sin cambios)
```

`player.gd` hace cuatro cosas nuevas:

| Cuándo | Qué |
|---|---|
| Cada paso de física, tras moverse | `model.update_visual(delta, velocidad horizontal, velocidad vertical, is_on_floor())` |
| `GameManager.checkpoint_activated` | `model.play_checkpoint()` |
| Mientras `GameManager.is_invulnerable()` | `model.set_ghost(true)`; al acabar, `false` |
| La meta final llama a `celebrate(6 s)` | `model.play_celebrate(12 saltos)` |

### Decisiones

- **El giro sigue en `player.gd`**, que orienta `Visual` como antes. El
  encargo pedía un `face_direction()` en el modelo, pero habría duplicado
  ese código. El modelo no se gira a sí mismo.
- **El checkpoint inicial no dispara el saltito.** Al empezar un nivel se
  registra un checkpoint en el punto de salida; el jugador ignora los
  checkpoints durante su primer medio segundo.
- **Solo celebra la meta final.** Las metas de los niveles 1 a 4 cambian de
  escena al instante, así que no hay tiempo para una celebración.
- **La cámara no se toca.** El explorador mide lo mismo que la cápsula
  (1,8 m), así que el encuadre es el de siempre. Al empezar un laberinto,
  con un muro justo detrás, la cámara queda muy cerca del personaje, igual
  que ocurría con la cápsula.
- **El farol del Nivel 3 no se toca.** Sigue siendo una luz a 1,6 m sobre el
  jugador; ilumina los hombros y la mochila.
- **Sin modelo, el jugador funciona igual.** Si se quita `Explorer` de
  `Visual`, `player.gd` no falla.

## 4. Pruebas

`levels/_verify_explorer_phase_4.tscn`: **49 comprobaciones, 0 fallos**,
igual con `--fixed-fps 60` que a velocidad real. Usa un Player real movido
con `Input`.

- **Escena:** colisión, cámara, física, grupo y capas sin cambios; `Visual`
  solo contiene el explorador.
- **Inicio:** el modelo cabe en la cápsula, pies a la altura de los del
  jugador, en reposo, sin saltito por el checkpoint inicial.
- **Carrera:** 6 m/s con inclinación de 12° y zancada; 8° andando; el giro lo
  hace `Visual` y el modelo sigue recto dentro de él; al soltar, reposo.
- **Salto:** sube 1,34 m y dura 0,68 s, como antes; el modelo salta, cae y
  aterriza; estirar y aplastar no toca la colisión.
- **Checkpoint:** saltito de 0,3 m solo visual (el jugador no se mueve ni
  deja el suelo); un jugador recién aparecido lo ignora.
- **Invulnerabilidad:** tras reaparecer parpadea durante 1 s de juego (60 pasos) y deja de hacerlo al acabar.
- **Meta final:** al tocarla celebra con los brazos arriba durante los 6 s de
  espera y vuelve al reposo.

### Regresión

Regresión completa con el explorador como jugador: **todo a 0 fallos**, con
los mismos recuentos que antes del cambio.

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 106 comprobaciones, 0 fallos |
| Nivel 5, fases 2 a 8 | 114, 180, 234, 134, 367, 105 y 158 comprobaciones, 0 fallos |
| Explorador, fases 1 a 4 | 114, 72, 65 y 48 comprobaciones, 0 fallos |
| `level_1` a `level_5`, las 12 pruebas aisladas y `character_test` | Sin errores |

Incluye las partidas completas del bot en los niveles 3, 4 y 5: los saltos,
los peligros y los tiempos salen igual que con la cápsula.

Capturas en el juego: [Nivel 1](img/juego_nivel_1.png),
[Nivel 3](img/juego_nivel_3.png) y [Nivel 4](img/juego_nivel_4.png).

## 5. Corrección posterior: el personaje miraba de lado

Al jugar, pulsar W hacía que el personaje mirase a la derecha. Los niveles
colocan al jugador girado (mirando a +X) y los checkpoints lo reaparecen con
su orientación, pero `player.gd` aplicaba el rumbo del movimiento, que está
en coordenadas del mundo, como giro local de `Visual`. El error era igual al
giro del jugador: 90° en todos los niveles.

El fallo ya existía con la cápsula; no se notaba porque era simétrica y solo
se desviaba el visor. Ahora `player.gd` resta el giro del propio jugador.

La verificación de esta fase sube a **94 comprobaciones**: prueba W, A, S y
D con el jugador girado 0°, −90°, 90°, 180° y 37°, y en todas el personaje
mira hacia donde se mueve. La regresión completa sigue en 0 fallos.

## 6. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_4.tscn --quit-after 30000
```

Para jugarlo: **F5** desde el Nivel 1, o abre cualquier nivel y pulsa **F6**.

## 7. Siguiente fase

Fase 5 (extras): contorno opcional y tres variantes de color mediante un
recurso con la paleta.
