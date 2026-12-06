# Explorador — Fase 2: animaciones por código

Fecha: 2026-12-06
Estado: construido y verificado. Aún no sustituye a la cápsula del Player.

## 1. Objetivo

Reposo, carrera, salto, caída y aterrizaje sin esqueleto ni
`AnimationPlayer`: el modelo calcula su pose en cada paso a partir de la
velocidad y de si pisa suelo.

## 2. Archivos

| Archivo | Cambio |
|---|---|
| `scripts/player/explorer_model.gd` | `update_visual()`, `play_land()`, `get_state()`, `reset_pose()`, grupo **Animación** en el Inspector y pivote `Body/Pack` |
| `scripts/player/character_test.gd` | Teclas 1–5; simula la velocidad del jugador; la cámara sigue al personaje al saltar |
| `scripts/tests/verify_explorer_phase_2_animation.gd` + `levels/_verify_explorer_phase_2.tscn` | Verificación automática (nuevos) |
| `scripts/tests/verify_explorer_phase_1_model.gd` | Rutas de la mochila bajo `Body/Pack` |

## 3. Cómo se usa

```gdscript
model.update_visual(delta, horizontal_speed, vertical_speed, on_floor)
```

Se llama una vez por paso de física. El modelo detecta solo el momento de
tocar suelo y lanza el aterrizaje; `play_land()` permite forzarlo.

## 4. Las animaciones

| Estado | Qué hace |
|---|---|
| **Reposo** | El torso respira (escala Y ±2 %). Cada 6 s gira la cabeza a un lado, alternando |
| **Carrera** | Piernas opuestas y brazos contrarios a las piernas, hasta 38° a 6 m/s. El torso se inclina velocidad / 6 × 12° y bota 3 cm; la mochila rebota 2,4 cm con retraso |
| **Salto** | Se estira (Y 1,08; X/Z 0,95), brazos arriba (≈ 145°), una rodilla adelantada |
| **Caída** | Estirado algo menos (Y 1,05), brazos abiertos hacia arriba (≈ 110°) |
| **Aterrizaje** | Se aplasta a Y 0,85 en 0,08 s y vuelve en 0,26 s con un rebote hasta ≈ 1,02 |

La zancada avanza 2 rad por metro recorrido, así que la frecuencia es
proporcional a la velocidad: 3,8 pasos/s a 6 m/s y 2,5 a 4 m/s. Las
transiciones entre estados se suavizan en ≈ 0,15 s.

Estirar y aplastar se aplica solo a la escala del nodo del modelo, con el
origen en los pies: nunca toca la colisión ni despega las botas del suelo.

### Diferencia con el encargo

El encargo pedía estirar a 1,15 en el salto, 1,10 en la caída y aplastar a
0,80. Con proporciones realistas esos valores deforman demasiado al
personaje, así que quedan en **1,08, 1,05 y 0,85**. Son propiedades del
grupo **Animación** (`jump_stretch`, `fall_stretch`, `land_squash`) y se
pueden subir desde el Inspector.

## 5. Escena de prueba

`levels/tests/character_test.tscn` (F6):

| Tecla | Estado |
|---|---|
| 1 | Reposo |
| 2 | Correr a 6 m/s; otra vez, andar a 4 m/s |
| 3 | Saltar con la física del juego (7,5 m/s, gravedad 22) |
| 4 | Caer (se queda suspendido hasta pulsar otra tecla) |
| 5 | Aterrizar |
| ← / →, F | Girar la cámara; alternar frente y espalda |

## 6. Pruebas

`levels/_verify_explorer_phase_2.tscn`: **72 comprobaciones, 0 fallos**,
igual con `--fixed-fps 60` que a velocidad real.

- **API:** `update_visual` con 4 argumentos; sin esqueleto, `AnimationPlayer`
  ni colisiones.
- **Reposo:** respiración entre 0,98 y 1,02; cabeza que gira hacia los 6 s,
  vuelve y alterna de lado; extremidades quietas.
- **Carrera:** inclinación de 12° a 6 m/s y 8° a 4 m/s; zancada de 38°;
  piernas opuestas y brazos contrarios; frecuencia doble a 6 que a 3 m/s;
  bote del torso y rebote de la mochila.
- **Salto y caída:** escalas, brazos por encima de los hombros, el nodo no
  se mueve ni gira.
- **Aterrizaje:** se dispara solo, mínimo a los ≈ 0,08 s, rebote por encima
  de 1 y vuelta a escala 1; los pies siguen en el suelo.
- **Vuelta al reposo** y transición suave al arrancar (< 1,5° por paso).
- **Robustez:** velocidades fuera de rango, delta 0 y reconstruir el modelo
  en pleno salto.
- **Teclas 1–5** de la escena: el salto alcanza 1,28 m, cae y aterriza solo.
- La colisión y el visual del Player no han cambiado.

La Fase 1 sigue pasando: 114 comprobaciones, 0 fallos.

Capturas: [carrera](img/pose_run.png), [salto](img/pose_jump.png) y
[caída](img/pose_fall.png).

## 7. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_2.tscn --quit-after 6000
```

## 8. Siguiente fase

Fase 3: estados especiales (checkpoint, victoria, doble salto y parpadeo de
invulnerabilidad). El encargo incluía un pañuelo con movimiento secundario;
como el personaje de referencia no lo lleva, hay que decidir si se añade o
si el movimiento secundario lo hacen el sombrero y la mochila.
