# Dirección de arte — Fase 4: Nivel 3, Las Minas de Cuarzo (subsuelo)

Fecha: 2026-12-06
Estado: construido y verificado.
Fase anterior: [fase_3_nivel_2.md](fase_3_nivel_2.md).

![Nivel 3 decorado](img/fase_4_nivel_3.png)

Arriba: mural de la palanca frente al inicio, mural de la losa frágil al final
del Laberinto 1, foso del Parkour A. Abajo: la vagoneta, la meta con el
cristal gigante y la claraboya, y el foso en escala de grises. Las capturas
están tomadas sin el farol del jugador: jugando se ve más cerca del personaje.

## 1. Decisión de partida

El documento de dirección de arte describe «La Caverna de Magma» (lava,
plataformas con borde rojo). El nivel construido es **«Las Minas de Cuarzo»**:
una mina oscura y azulada, con farol, palancas, rejas y plataformas frágiles
de borde cian. Por decisión del usuario, **la decoración se adapta al nivel
actual**. No hay lava, ni luces cálidas, ni cambios en el ambiente.

## 2. Idea

Una mina abandonada que el jugador recorre con su farol. Vetas de cuarzo
pálido en los muros, cristales y estalagmitas alrededor, una vagoneta cargada
y, sobre el vacío de La Grieta Azul, un cristal gigante bajo una claraboya.
Casi todo se ve por su propio brillo: no se añade ninguna luz.

## 3. Archivos

### Nuevos

| Archivo | Contenido |
|---|---|
| `scenes/decor/decor_level_3.tscn` | Decoración del nivel (se instancia en `level_3.tscn`) |
| `scripts/decor/decor_level_3.gd` | Coloca la decoración del Nivel 3 |
| `scripts/decor/props/decor_minecart.gd` + `minecart.tscn` | Vagoneta sobre un tramo de vía |
| `scripts/decor/props/decor_skylight.gd` + `skylight.tscn` | Claraboya con luz de día y enredaderas |
| `scripts/tests/verify_decor_phase_4_level_3.gd` + `levels/_verify_decor_phase_4.tscn` | Verificación |

### Modificados

| Archivo | Cambio |
|---|---|
| `levels/level_3.tscn` | Un nodo nuevo, `Decor`. Nada más |
| `themes/theme_level_3.tres` | Reescrito: se llama «Las Minas de Cuarzo» y copia el ambiente que el nivel ya tenía |
| `scripts/level_theme.gd`, `scripts/theme_applier.gd` | Propiedad nueva `sky_enabled` (por defecto activada: los demás temas no cambian). Desactivada, el fondo es un color liso |
| `scripts/decor/props/decor_mural.gd` | Dos pictogramas nuevos |

`level_3.gd`, las secciones, sus datos, los prefabs y los materiales no cambian.

## 4. El ambiente no cambia

El tema 3 de la Fase 1 seguía al documento (tonos de magma). Ahora repite los
valores exactos que tenía `level_3.tscn`:

| | Valor |
|---|---|
| Fondo | Color liso (0,02 0,03 0,06), sin cielo |
| Luna | (0,6 0,7 1,0), energía 0,25, a (−55°, −35°) |
| Ambiente | (0,25 0,35 0,6) × 0,15 |
| Niebla | (0,08 0,14 0,25), densidad 0,02 |
| Glow | Desactivado |
| Muros y suelo | `mat_rock_dark` y `mat_floor_dark`, los del nivel |

Probé a activar el glow y lo descarté para no cambiar el aspecto del nivel.

## 5. Qué se ha colocado

| Zona | Decoración |
|---|---|
| Laberintos 1 y 2 | Zócalo oscuro y algo de liquen sobre los muros. **Vetas de cuarzo** pálido en los muros que dan al camino S→E. Un cristal fino a cada lado de la salida |
| Alrededor | 5 racimos de cristal y 3 grupos de estalagmitas sobre islotes de roca |
| Laberinto 1 | Una **vagoneta** cargada de cuarzo sobre un tramo de vía, en una repisa al norte («La Galería de las Vagonetas») |
| Parkour A | Polvo de roca, cascotes y esquirlas de cuarzo en el foso |
| Parkour B | Bruma azul oscura en el fondo, 6 rocas flotantes con cuarzo a 14–22 m |
| Landmark | Cristal gigante de 17 m, 22 m tras la meta |
| Adelanto del Nivel 4 | Claraboya sobre el cristal: luz de día pálida y enredaderas (Los Jardines Colgantes) |
| Partículas | Motas sobre los laberintos, destellos que suben del fondo de la grieta y polvo al deshacerse una plataforma frágil |

Las vetas siguen el camino S→E, no el de la palanca: para eso están las
flechas del nivel.

### Murales

| Mural | Pictograma | Dónde |
|---|---|---|
| 1 | Figura que acciona una palanca, flecha y reja que sube | Muro que el jugador tiene delante al empezar |
| 2 | Losa partida con polvo y figura que corre | De frente al bajar el último pasillo del Laberinto 1, antes de la primera frágil |

El mural 1 no está en el documento: lo he añadido porque la palanca es la otra
mecánica nueva del nivel.

### Polvo de las plataformas frágiles

Un solo emisor para las 7 plataformas: salta a la que empieza a deshacerse
(señal `crumble_started`). El crujido ya lo tenía el nivel (`crumble.wav`).

## 6. Reglas de legibilidad

- **Pasillos:** nada en el suelo. Vetas de 3 cm de relieve entre 1,6 y 2,3 m.
- **Parkour:** en el foso, nada con volumen a menos de 3 m de una plataforma,
  fija o frágil.
- **Decoración con volumen** a 6 m o más del recorrido. Los cristales de las
  salidas miden menos de 0,4 m de ancho.
- **Colores:** el cuarzo es blanco azulado pálido (#D6E4F2), nunca el cian de
  los checkpoints ni el de las plataformas frágiles.
- **Sin colisión** en toda la decoración.

### Prueba de los tres filtros

| Filtro | Resultado |
|---|---|
| Escala de grises | Las plataformas son lo más claro de la escena; el foso y los muros, lo más oscuro |
| Distancia | El borde de la siguiente plataforma se lee desde la anterior |
| Personaje | No comprobado con capturas del explorador |

Comprobado sobre capturas, no jugando el nivel entero.

## 7. Presupuesto

| Concepto | Usado | Máximo |
|---|---:|---:|
| Triángulos de decoración | 13 628 | 60 000 |
| Luces omni de decoración | 0 | 12 |
| Emisores de partículas | 4 | 8 |
| Mallas | 45 | — |

**El nivel ya tenía 28 luces omni** (guías, faros, palancas, rejas,
checkpoints y el farol), más del doble del máximo del documento. La
decoración no añade ninguna. No se han tocado.

No se ha medido el rendimiento en un portátil sin GPU dedicada.

## 8. Diferencias con el documento

| Documento | Aplicado | Motivo |
|---|---|---|
| Caverna de magma, lava, luces cálidas | Mina de cuarzo, sin lava ni luces | Decisión del usuario |
| Ambiente 0,5 o más | 0,15, el del nivel | El nivel se juega con farol |
| Estalactitas de 8 m | Estalagmitas de 3–4,5 m alrededor | No hay techo del que colgarlas |
| Cristales junto a la salida correcta de cada bifurcación | Vetas a lo largo del camino S→E | Con la palanca, la dirección correcta cambia a mitad del laberinto |
| Mural solo de la losa agrietada | Además, mural de la palanca | Segunda mecánica nueva |
| Abertura con cielo estrellado | Claraboya con luz de día y plantas | El Nivel 4 construido son Los Jardines Colgantes |
| Suelo de camino y callejón | No se pinta | El nivel ya trae sus guías en dos fases |

## 9. Pruebas

`levels/_verify_decor_phase_4.tscn`: **151 comprobaciones, 0 fallos**, igual
con `--fixed-fps 60` que a velocidad real.

- Presupuestos, ausencia de colisión y ninguna luz añadida.
- Ambiente idéntico al original; materiales del nivel intactos.
- Secciones, marcadores, muros, 7 plataformas frágiles, palancas y rejas.
- Pasillos: vestido y vetas dentro de margen y de altura.
- Murales: pictograma, sitio, orientación, altura, relieve y emisión.
- Decoración con volumen a 6 m o más; foso; landmark y claraboya.
- Polvo: enlazado a las 7 frágiles, salta a la que se deshace, no se duplica
  al reconstruir.
- Audio: buses y reproductores vacíos.
- El jugador arranca en el mismo punto que sin decoración, con su farol.

No se prueba que el jugador recorra un pasillo: al empezar mira a un muro.

## 10. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_4.tscn --quit-after 4000
```

Para jugarlo: abre `levels/level_3.tscn` y pulsa **F6**.

## 11. Siguiente fase

Fase 5: **Nivel 4**. El documento describe «La Torre de los Vientos (noche)»
y el nivel construido es «Los Jardines Colgantes»: hay que confirmar si
también se adapta al nivel actual.
