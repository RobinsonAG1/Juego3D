# Explorador — Fase 5: variantes de color y contorno

Fecha: 2026-12-06
Estado: construido y verificado. Por defecto el juego se ve igual que tras
la Fase 4: sin variante asignada y sin contorno.

## 1. Objetivo

Los dos extras del encargo: tres variantes de color (skins) mediante un
recurso con la paleta, y un contorno opcional apagado por defecto.

## 2. Archivos

| Archivo | Contenido |
|---|---|
| `scripts/player/explorer_palette.gd` | Recurso `ExplorerPalette`: los 11 colores del personaje y un nombre |
| `assets/player/skins/explorador_clasico.tres` | Variante Clásico (los colores por defecto) |
| `assets/player/skins/explorador_selva.tres` | Variante Selva |
| `assets/player/skins/explorador_polar.tres` | Variante Polar |
| `scripts/player/explorer_model.gd` | Grupo **Aspecto**: `palette`, `outline_enabled`, `outline_color`, `outline_width`; `set_palette()` y `set_outline()` |
| `scripts/player/character_test.gd` | Tecla 0 (variante) y tecla O (contorno) |
| `scripts/tests/verify_explorer_phase_5_extras.gd` + `levels/_verify_explorer_phase_5.tscn` | Verificación automática |

## 3. Variantes de color

| Variante | Sombrero | Chaqueta | Pantalón | Mochila |
|---|---|---|---|---|
| **Clásico** | #8A5A3C | #7A4A2E | #93805A | #5C4334 |
| **Selva** | #6E6238 | #4F5B32 (oliva) | #6B5A3E | #7A6A45 |
| **Polar** | #5F7186 | #3F5673 (azul pizarra) | #5A5F66 | #6B4A36 |

Ninguna usa colores vivos con significado en el juego, y en las tres el
sombrero y la chaqueta se distinguen de la piedra clara, la arenisca y la
obsidiana.

### Cómo cambiar la del juego

1. Abre `prefabs/player/player.tscn` y selecciona `Visual/Explorer`.
2. En el Inspector, grupo **Aspecto**, arrastra un `.tres` de
   `assets/player/skins` a **Palette**.

Con una variante asignada, sus colores sustituyen a los del grupo **Paleta**
cada vez que el modelo se reconstruye. Para editar colores uno a uno, deja
**Palette** vacío. Para volver al aspecto original, asigna Clásico.

Por código: `model.set_palette(load("res://assets/player/skins/explorador_selva.tres"))`.

### Crear una variante nueva

Duplica uno de los `.tres`, cámbiale el nombre y los colores. Evita los
tonos vivos de rojo, naranja, dorado, lima, verde, cian y violeta.

## 4. Contorno

Una línea oscura alrededor del personaje, por la técnica de casco invertido:
una segunda pasada dibuja las caras traseras de cada malla, engordada
1,2 cm. No añade mallas ni triángulos al modelo, pero cada pieza se dibuja
dos veces.

Como las mallas son de caras planas, engordarlas por su normal abriría
grietas en las aristas. Por eso cada vértice guarda en su color una normal
suavizada (la media de las caras que lo comparten) y el contorno usa esa.

- Se activa con **Outline Enabled** en el grupo **Aspecto**, o con
  `model.set_outline(true)`.
- **Outline Color** (#1A1410) y **Outline Width** (0,012 m) son ajustables.
- Mientras el personaje parpadea por invulnerabilidad no se dibuja: un
  contorno opaco taparía la transparencia. Vuelve solo al acabar.

## 5. Escena de prueba

`levels/tests/character_test.tscn` (F6), teclas nuevas:

| Tecla | Qué hace |
|---|---|
| 0 | Cambia de variante: Selva → Polar → Clásico |
| O | Pone o quita el contorno |

## 6. Pruebas

`levels/_verify_explorer_phase_5.tscn`: **71 comprobaciones, 0 fallos**, igual con
`--fixed-fps 60` que a velocidad real.

- **Por defecto:** sin variante, sin contorno y sin segunda pasada.
- **Los tres `.tres`:** cargan como `ExplorerPalette`, 11 colores opacos,
  ninguno reservado, distintos entre sí y con contraste frente a las tres
  piedras; Clásico coincide con los colores por defecto del modelo.
- **Aplicar una variante:** cambia chaqueta, sombrero, pantalón, mochila y
  piel sin alterar mallas, triángulos ni medidas; no corta la animación en
  curso; sin variante se respetan los colores cambiados a mano.
- **Contorno:** segunda pasada en todos los materiales, casco invertido sin
  luz, color y grosor del Inspector, grosor proporcional a la escala, se
  mantiene al reconstruir y desaparece al apagarlo; normales suavizadas en
  todos los vértices.
- **Contorno y parpadeo:** se oculta mientras parpadea y vuelve después.
- **Teclas 0 y O** de la escena de prueba.
- **En el juego:** el Player sigue sin variante ni contorno y con su
  colisión de siempre.

### Regresión

| Verificación | Resultado |
|---|---|
| Nivel 2, fases 2 a 8 | 0 fallos |
| Nivel 3, fases 2 a 8 | 100, 98, 223, 102, 233, 65 y 89 comprobaciones, 0 fallos |
| Nivel 4, fases 2 a 8 | 73, 111, 271, 110, 240, 77 y 106 comprobaciones, 0 fallos |
| Nivel 5, fases 2 a 7 | 114, 180, 234, 134, 367 y 105 comprobaciones, 0 fallos |
| Nivel 5, fase 8 | 158 comprobaciones; **1 fallo en una de 9 ejecuciones** (ver abajo) |
| Explorador, fases 1 a 5 | 114, 72, 65, 48 y 71 comprobaciones, 0 fallos |
| `level_1` a `level_5`, las 12 pruebas aisladas y `character_test` | Sin errores |

**Fallo intermitente en el checklist del Nivel 5.** En la pasada de
regresión marcó 1 fallo de 158. Repetido 8 veces seguidas, pasó las 8 con
0 fallos, así que no se pudo ver qué comprobación fue. La sospechosa es la
de invulnerabilidad sobre los pinchos: mide 1 s de tiempo real contra una
fase de pinchos de 0,7 s de tiempo de juego, y en headless el juego corre
mucho más rápido que el reloj, de modo que depende de la carga de la
máquina. Es una fragilidad de esa prueba, no confirmada como causa, y no
afecta a la partida.

**Arreglo posterior (mismo día).** El `GameManager` ya no mide la
invulnerabilidad con el reloj del sistema, sino en pasos de juego: 1 s son
60 pasos de física, a cualquier velocidad. La regresión completa pasó
después con 0 fallos en las 33 verificaciones.

Capturas: [Clásico](img/variante_clasico.png), [Selva](img/variante_selva.png),
[Polar](img/variante_polar.png) y [contorno](img/contorno.png).

## 7. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_5.tscn --quit-after 6000
```

## 8. Cierre

Con esta fase termina el encargo del personaje: modelo, animaciones, estados
especiales, integración y extras. Queda fuera, por decisión, el pañuelo; y
sin conectar, el giro de doble salto, porque el juego no tiene doble salto.
