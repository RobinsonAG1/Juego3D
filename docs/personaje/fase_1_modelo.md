# Explorador — Fase 1: modelo estático

Fecha: 2026-12-06
Estado: construido y verificado. Aún no sustituye a la cápsula del Player.

## 1. Objetivo

Un protagonista original, del arquetipo «explorador de aventuras», low-poly
facetado y con proporciones realistas, según las imágenes de referencia:
sombrero de ala ancha, chaqueta de cuero abierta, camisa, pantalón caqui,
botas y mochila con bolsillos y un rollo de manta encima.

Está hecho por código: sin assets externos, sin Blender y sin esqueleto, con
pivotes preparados para animarlo en las fases siguientes.

La primera versión (chibi, con esferas y cápsulas) se descartó a favor de
esta.

## 2. Decisiones respecto al encargo

| Encargo | Decisión | Motivo |
|---|---|---|
| Proporciones chibi con primitivas | Proporciones realistas y caras planas | Las imágenes de referencia |
| Altura 1,6 m | **1,8 m con sombrero** | Con proporciones realistas llena la colisión actual |
| Colisión de 0,35 × 1,6 m | Se mantiene la actual (0,4 × 1,8 m) | Los cinco niveles y sus pruebas están medidos con ella |
| Pañuelo de dos puntas | No se incluye | No aparece en las imágenes. Se puede añadir en la Fase 3 |
| Rollo de cuerda | Rollo de manta sobre la mochila | Las imágenes de referencia |
| `scripts/explorer_model.gd` | `scripts/player/explorer_model.gd` | Convención del proyecto |
| `scenes/character_test.tscn` | `levels/tests/character_test.tscn` | No existe la carpeta `scenes` |
| `face_direction()` | Pendiente de la Fase 4 | `player.gd` ya gira el nodo `Visual` |

## 3. Archivos

| Archivo | Contenido |
|---|---|
| `scripts/player/explorer_model.gd` | `ExplorerModel` (`@tool`): construye el modelo y expone tamaños y paleta |
| `scripts/player/character_test.gd` + `levels/tests/character_test.tscn` | Escena de prueba |
| `scripts/tests/verify_explorer_phase_1_model.gd` + `levels/_verify_explorer_phase_1.tscn` | Verificación automática |

## 4. Cómo se construye

Cada pieza es una malla propia (`ArrayMesh`) formada por cajas, troncos de
pirámide y prismas de 6 u 8 lados. Cada triángulo lleva su propia normal, y
eso da el aspecto facetado. Las piezas simétricas o del mismo color (los dos
ojos, las hebillas, los bolsillos) comparten una sola malla.

## 5. Árbol de nodos

```
Explorer (ExplorerModel)
├── Body                    pivote en la cadera
│   ├── Pelvis, Jacket, JacketTrim, Shirt, BeltFront, Neck
│   ├── Backpack, BackpackFlap, Pockets, Bedroll, Straps, Buckles
│   ├── Head                pivote en el cuello
│   │   ├── Skull, Nose, Mouth, Eyes, Hair
│   │   └── Hat             pivote inclinado
│   │       └── Brim, Crown, Band
│   └── ArmL / ArmR         pivote en el hombro
│       └── Sleeve, Hand
├── LegL / LegR             pivote en la cadera
│   └── Trouser, Cuff, Boot
```

## 6. Medidas y presupuesto

| Dato | Valor | Límite |
|---|---:|---:|
| Altura con sombrero | 1,80 m | 1,8 m (colisión) |
| Ancho (brazos) | 0,72 m | 0,8 m (colisión) |
| Mallas | 30 | 45 |
| Triángulos | 1 120 | 3 000 |

Origen en los pies y mirando a −Z. La cabeza mide ≈ 1/6 de la altura.

## 7. Paleta

| Pieza | Color |
|---|---|
| Sombrero | #8A5A3C, banda #553828 |
| Chaqueta | #7A4A2E |
| Camisa | #C9B48A |
| Pantalón | #93805A |
| Botas y cinturón | #4A3024 |
| Mochila | #5C4334 |
| Hebillas | #9A8468 |
| Piel / pelo | #E8B48F / #4A3226 |

Ninguno coincide con los colores que tienen significado en el juego. Las
hebillas se desaturaron porque el primer tono se acercaba al naranja de las
plataformas.

## 8. Inspector

Todas las propiedades están en los grupos **Tamaño** y **Paleta**. En el
editor, cambiar cualquiera reconstruye el modelo al momento; la casilla
**Rebuild Now** lo fuerza. `model_scale` multiplica todas las medidas y
`head_width` escala la cabeza entera con su sombrero.

## 9. Pruebas

`levels/_verify_explorer_phase_1.tscn`: **112 comprobaciones, 0 fallos**.

- Jerarquía de pivotes y piezas; simetría de brazos y piernas.
- Medidas, orientación, proporción de la cabeza, ala más ancha que los
  hombros, mochila cubriendo la espalda y botas en el suelo.
- Caras planas: cada triángulo con una sola normal.
- Presupuesto de mallas y triángulos; materiales lisos con rugosidad 0,9.
- Paleta exacta y ningún color con significado en el juego (rojo, naranja,
  dorado, lima, verde, cian, violeta).
- Sombrero y chaqueta se distinguen de la piedra clara, la arenisca y la
  obsidiana.
- Reconstrucción al cambiar color y escala, sin piezas duplicadas.
- La escena de prueba: cámara a 6 m y 35°, suelo y sombra bajo el personaje.
- La colisión y el visual del Player no han cambiado.

Capturas: [frente](img/explorer_front.png), [espalda](img/explorer_back.png),
[tres cuartos](img/explorer_q3.png), [perfil](img/explorer_side.png) y
[a 6 m, como en el juego](img/explorer_game.png).

## 10. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_explorer_phase_1.tscn --quit-after 3000
```

Para verlo: abre `levels/tests/character_test.tscn` y pulsa **F6**.
← / → giran la cámara y **F** alterna frente y espalda.

## 11. Cambio posterior

En la Fase 2 la mochila pasó a tener su propio pivote (`Body/Pack`) para
poder rebotar, y sus cierres son una pieza aparte (`Clasps`): 31 mallas y
114 comprobaciones.

## 12. Siguiente fase

Fase 2: animaciones por código de reposo, carrera, salto, caída y aterrizaje,
con las teclas 1–5 en la escena de prueba.
