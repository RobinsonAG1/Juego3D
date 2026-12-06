# Dirección de arte — Fase 1: sistema de temas y kit de props

Fecha: 2026-12-06
Estado: construido y verificado. Todavía **no se ha tocado ningún nivel**.
Documento de referencia: `direccion_de_arte_5_niveles.md`.

![Los cinco temas en la galería](img/fase_1_temas.png)

## 1. Qué incluye

- `LevelTheme`: un recurso por nivel con cielo, sol, ambiente, niebla,
  materiales y paleta.
- `ThemeApplier`: aplica un tema al WorldEnvironment, al sol, a los
  MazeGenerator y a la decoración.
- 11 props hechos por código y `DecorScatter` para repetirlos en MultiMesh.
- `decor_gallery`: escena de prueba con todos los props y los 5 temas.

Todo es nuevo. No se ha modificado ninguna escena, script ni material que ya
existiera.

## 2. Archivos

| Archivo | Contenido |
|---|---|
| `scripts/level_theme.gd` | Recurso `LevelTheme` |
| `scripts/theme_applier.gd` | Nodo `ThemeApplier` (`@tool`) |
| `themes/theme_level_1.tres` … `theme_level_5.tres` | Un tema por nivel |
| `scripts/decor/decor_mesh_builder.gd` | Junta primitivas en una sola malla |
| `scripts/decor/decor_prop.gd` | Base de los props (caché de mallas, grupo `decor`) |
| `scripts/decor/decor_scatter.gd` | Muchas copias de un prop en un MultiMesh |
| `scripts/decor/props/decor_*.gd` + `scenes/decor/props/*.tscn` | Los 11 props |
| `assets/materials/decor/` y `assets/shaders/` | 4 materiales compartidos y 3 shaders |
| `scripts/decor/decor_gallery.gd` + `scenes/decor/decor_gallery.tscn` | Galería |
| `scripts/tests/verify_decor_phase_1_kit.gd` + `levels/_verify_decor_phase_1.tscn` | Verificación |

## 3. Cómo usarlo

### Cambiar un tema

Abre `themes/theme_level_N.tres` en el Inspector y cambia lo que quieras:
colores del cielo, sol, niebla, materiales o paleta. No hay que tocar código.

### Aplicar un tema a un nivel (fases siguientes)

1. Añade un nodo `ThemeApplier` a la escena del nivel.
2. Asigna **Level Theme**, **Environment Path** (el WorldEnvironment) y
   **Sun Path** (la DirectionalLight3D).
3. En el editor, marca **Apply Now** para verlo. En el juego se aplica solo.

El applier cambia materiales y luces. No mueve ni reconstruye geometría.

### Colocar un prop

Instancia la escena de `scenes/decor/props/`, ajusta sus valores en el
Inspector y marca **Rebuild Now**. Para más de 10 copias iguales usa un nodo
`DecorScatter` con la escena del prop.

### Galería

Abre `scenes/decor/decor_gallery.tscn` y pulsa **F6**.

| Tecla | Acción |
|---|---|
| 1 a 5 | Cambia de tema |
| Flechas | Orbita la cámara |
| Q / E | Aleja / acerca |
| A / D | Desplaza la vista por la fila |

Arriba a la izquierda se ven los triángulos de decoración, las luces y los FPS.

## 4. Los props

| Prop | Escena | Opciones principales |
|---|---|---|
| Columna | `column.tscn` | Altura 3–6 m, rota con escombros |
| Arco | `arch.tscn` | Ancho, altura, roto |
| Muro con relieve | `relief_wall.tscn` | Símbolo: sol, luna o ambos; emisión ≤ 0,3 |
| Antorcha / brasero | `torch.tscn` | De pared o de pie; luz opcional (energía 1,2, rango 4) |
| Cristal | `crystal.tscn` | Número de prismas, brillo |
| Vegetación | `vegetation.tscn` | Arbusto, hierba o enredadera |
| Roca | `rock.tscn` | Piezas, deformación |
| Engranaje | `gear.tscn` | Dientes, velocidad de giro |
| Nubes | `clouds.tscn` | Número y volumen; derivan solas |
| Estalactita | `stalactite.tscn` | Número y largo |
| Banderín | `banner.tscn` | Tela que ondea |

El muro con relieve ya lleva el símbolo del templo (sol con rayos y disco
lunar) que pide el hilo conductor.

## 5. Optimización

- **Una malla por prop.** Las cajas, cilindros y conos de cada prop se funden
  en una sola malla con color por vértice: 1 o 2 llamadas de dibujo por prop
  en lugar de una por pieza.
- **4 materiales para toda la decoración.** Opaco, emisivo, tela y nube. El
  color va en los vértices y la energía de emisión en el alfa, así que no
  hace falta un material por objeto ni por color.
- **Mallas compartidas.** Dos props con los mismos valores usan la misma
  malla en memoria.
- **MultiMesh para lo repetido.** La hierba (220 matas) y las nubes (28) de la
  galería son una llamada de dibujo cada una.
- **Movimiento en el shader.** Banderines y nubes se animan en la GPU. Solo el
  engranaje usa un script por fotograma.
- **Sin colisión y sin física** en ningún prop.
- **Sombras solo donde aportan.** Columnas, arcos y muros proyectan sombra; el
  resto no. Las luces de las antorchas nunca proyectan sombra.
- **Tapas ocultas sin triángulos.** Las bases que apoyan en el suelo o quedan
  tapadas no se generan.
- **Distancia de dibujado** opcional por prop (`max_view_distance`).
- **Ambiente de color plano** y cielo calculado una sola vez.

La galería completa (15 props, 220 matas de hierba y 28 nubes) suma
**5 859 triángulos** y 2 luces omni. El presupuesto por nivel es de 60 000
triángulos y 12 luces.

## 6. Diferencias con el documento

| Tema | Documento | Aplicado | Motivo |
|---|---|---|---|
| Todos | — | `tonemap_white = 3` (campo nuevo del tema) | Con el punto blanco por defecto la piedra clara se quemaba al sol (riesgo que el documento ya avisa en el Nivel 1) |
| Nivel 2 | Sol `#FFB066` | Sol `(1, 0.8, 0.62)` | Con el sol original la arenisca se veía naranja saturado, igual que el borde de las plataformas |
| Nivel 3 | Ambiente `#2A2230` × 0,5, niebla 0,02 | Ambiente `(0.36, 0.33, 0.43)` × 0,8, niebla 0,01, exposición 1,3 | Con los valores originales no se veía nada a 15 m |
| Nivel 4 | Exposición sin indicar | Exposición 1,4 | La piedra quedaba casi negra con la luna a 0,35 |

Todos son valores del `.tres`: se pueden devolver a los del documento desde el
Inspector.

## 7. Pendiente de decidir antes de la Fase 2

El documento describe un proyecto algo distinto del actual:

- **Los Niveles 4 y 5 ya están construidos** y tienen ambientación propia
  (el 5 es una ciudadela con eclipse y cielo violeta). El documento los da
  como «geometría pendiente» y propone torre nocturna y santuario al amanecer.
- **El Nivel 3 actual es oscuro y azul**, sin lava. El documento propone una
  caverna de magma.
- **El explorador no lleva pañuelo verde lima** (se quitó en la Fase 3 del
  personaje) y mide 1,8 m de cápsula, no 1,6 m.
- En el juego el **verde lima es el color de los trampolines** y el verde el
  de la palanca, además de los seis colores de la tabla.
- Las escenas del proyecto están en `levels/` y `prefabs/`; la decoración
  nueva va en `scenes/decor/`, como pide el documento.

Los temas de esta fase siguen el documento. Aplicarlos a los Niveles 3, 4 y 5
cambiaría el aspecto que tienen ahora.

## 8. Pruebas

Verificación headless de `levels/_verify_decor_phase_1.tscn`:
**525 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Temas:** los 5 cargan, tienen las 9 claves de paleta y los 4 materiales.
  Ningún color está saturado ni se parece a uno reservado. El camino correcto
  es más claro que el suelo y el callejón más oscuro (prueba de grises).
- **ThemeApplier:** con cada tema fija cielo, ambiente, niebla, glow,
  exposición, color, energía y giro del sol. Cambia los materiales de un
  laberinto ya generado sin moverlo ni reconstruirlo, y los colores del prop.
- **Props:** los 11 están en el grupo `decor`, no tienen colisión, pesan
  menos de 800 triángulos, comparten malla entre copias y usan como mucho 3
  superficies. Sus colores pasan la regla con los 5 temas. Las luces no
  proyectan sombra y respetan energía 1,2 y rango 4.
- **Medidas:** la antorcha de pared y la enredadera sobresalen 0,15 m como
  máximo; el símbolo del muro queda entre 1,6 y 2,3 m.
- **Scatter:** 50 copias en un solo MultiMesh.
- **Galería:** dentro del presupuesto, las teclas 1 a 5 cambian el tema y la
  decoración no tiene colisión.

No comprobado: los 60 FPS en un portátil sin GPU dedicada (este equipo tiene
una RTX 5060) ni el renderer Compatibility; el proyecto usa Forward+.

## 9. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_1.tscn --quit-after 4000
```

```powershell
godot --path . res://scenes/decor/decor_gallery.tscn -- --theme=2
```

## 10. Siguiente fase

Fase 2: **Nivel 1 completo** — `decor_level_1.tscn`, tema aplicado, murales y
nodos de sonido provisionales.
