# Dirección de arte — Fase 2: Nivel 1, El Patio de Piedra (mañana)

Fecha: 2026-12-06
Estado: construido y verificado.
Fase anterior: [fase_1_temas_y_kit.md](fase_1_temas_y_kit.md).

![Nivel 1 decorado](img/fase_2_nivel_1.png)

Arriba: vista general, inicio con el primer mural y el portón al fondo, mural
del checkpoint. Abajo: meta con el portón, foso del Parkour A y la misma vista
en escala de grises.

## 1. Idea

La entrada al templo flota sobre un lecho de niebla matinal. Piedra clara con
musgo, columnas rotas alrededor y, tras la meta, el portón del templo con el
símbolo del sol y la luna.

## 2. Archivos

### Nuevos

| Archivo | Contenido |
|---|---|
| `scenes/decor/decor_level_1.tscn` | Decoración del nivel (se instancia en `level_1.tscn`) |
| `scripts/decor/decor_level_1.gd` | Coloca la decoración del Nivel 1 |
| `scripts/decor/decor_level.gd` | Base común para los cinco niveles |
| `scripts/decor/props/decor_mural.gd` + `mural.tscn` | Murales (3 pictogramas) |
| `scripts/decor/props/decor_gate.gd` + `gate.tscn` | Portón del templo |
| `default_bus_layout.tres` | Buses de audio Master, Music, Ambient y SFX |
| `docs/arte/audio_list.md` | Lista de sonidos que faltan |
| `scripts/tests/level_shot.gd` + `levels/tests/level_shot.tscn` | Herramienta de capturas |
| `scripts/tests/verify_decor_phase_2_level_1.gd` + `levels/_verify_decor_phase_2.tscn` | Verificación |

### Modificados

| Archivo | Cambio |
|---|---|
| `levels/level_1.tscn` | Un nodo nuevo, `Decor`, que instancia `decor_level_1.tscn`. Nada más |
| `scripts/decor/decor_prop.gd` | Opción `use_theme` para que un prop conserve su paleta |
| `scripts/decor/props/decor_vegetation.gd` | Hierba y enredadera reutilizables desde otras mallas |

`level_1.gd`, las cuatro secciones, los prefabs y los materiales antiguos no
cambian. Las secciones sueltas (`maze_1.tscn`, etc.) se ven como antes.

## 3. Cómo funciona

`Decor` espera a que `level_1.gd` ensamble las secciones y entonces construye
todo a partir de los marcadores y de los mapas: no hay coordenadas fijas. Si
una sección se mueve o el mapa cambia, la decoración la sigue.

Al final aplica `themes/theme_level_1.tres`: cielo, sol, niebla y los
materiales de los dos laberintos.

Valores ajustables en el Inspector de `Decor`: semilla, densidad de musgo y de
enredaderas, hierba de los fosos, número de nubes de la niebla y distancia del
portón.

## 4. Qué se ha colocado

| Zona | Decoración |
|---|---|
| Laberintos 1 y 2 | Muros de piedra clara con zócalo oscuro, musgo y hierba encima, enredaderas en la parte alta. Suelo del camino correcto claro y callejones oscuros (decals planos) |
| Alrededor | 8 columnas, la mitad rotas, sobre islotes de roca que asoman de la niebla. Un arco roto junto a la salida del Laberinto 2 |
| Fosos de los parkours | Hierba, manchas de tierra, rocas pequeñas y raíces |
| Meta | Dos columnas enmarcan el portal dorado |
| Landmark | Portón del templo de 34 m tras la meta, visible por encima de los muros desde el inicio |
| Adelanto del Nivel 2 | Resplandor ámbar apagado en el vano del portón, con siluetas de ruinas de arenisca |
| Vacío | Lecho de niebla blanca bajo todo el nivel (150 nubes en un MultiMesh) |
| Partículas | Motas de polvo sobre los dos laberintos, hojas en el foso A y mariposas crema lejanas |

### Murales

| Mural | Pictograma | Dónde |
|---|---|---|
| 1 | Figura caminando hacia una puerta | Muro izquierdo del primer pasillo, a 6 m de la S |
| 2 | Figura saltando un hueco | Último pasillo del Laberinto 1, antes del Parkour A |
| 3 | Figura junto a un pilar que se enciende | Muro exterior del Laberinto 2, de frente al llegar desde CP1 |

Sin texto, de 1,6 a 2,3 m de altura, relieve de 4 cm y emisión 0,25.

## 5. Reglas de legibilidad

- **Pasillos:** solo decals planos en el suelo (0,8 cm). En los muros, el
  zócalo sobresale 4 cm y las enredaderas 10 cm; el límite es 15 cm.
- **Parkour:** en los fosos, nada con volumen a menos de 3 m de una plataforma
  ni sobre las rampas.
- **Decoración alta:** columnas, arco y portón están a más de 6 m del
  recorrido. Las dos columnas de la meta quedan detrás del final.
- **Colores:** todo desaturado; ningún color reservado.
- **Sin colisión** en toda la decoración.

### Prueba de los tres filtros

| Filtro | Resultado |
|---|---|
| Escala de grises | Las plataformas (gris medio) se separan del foso (más oscuro) y del muro. El camino correcto es más claro que el callejón |
| Distancia | El borde de la siguiente plataforma y el foso se leen desde la anterior |
| Personaje | El explorador, marrón, destaca sobre la piedra clara y sobre el suelo en sombra |

Comprobado sobre capturas, no jugando el nivel entero.

## 6. Presupuesto

| Concepto | Usado | Máximo |
|---|---:|---:|
| Triángulos de decoración | 13 286 | 60 000 |
| Luces omni de decoración | 0 | 12 |
| Emisores de partículas | 4 | 8 |
| Mallas (llamadas de dibujo aprox.) | 37 nodos | — |

El vestido de cada laberinto y de cada foso es una sola malla. En este equipo
(RTX 5060) el nivel va a unos 1 300 FPS sin sincronía vertical. No se ha
probado en un portátil sin GPU dedicada.

## 7. Diferencias con el documento

| Documento | Aplicado | Motivo |
|---|---|---|
| Parkour B sobre el vacío, con niebla debajo | Foso con hierba, como el A | En el juego el Parkour B tiene foso seguro. La niebla rodea todo el nivel |
| Columnas y hierba «fuera del laberinto» | Columnas sobre islotes en la niebla; hierba encima de los muros | Fuera del laberinto no hay suelo |
| Arco en la salida del Laberinto 2 | Arco al lado de la salida | Un arco no puede ir sobre un pasillo |
| Sonido provisional | Reproductores con el stream vacío | Es lo que pide el §13; la lista está en `audio_list.md` |
| «Pañuelo lima» del personaje | — | El explorador no lleva pañuelo |

## 8. Pruebas

Verificación headless de `levels/_verify_decor_phase_2.tscn`:
**96 comprobaciones, 0 fallos**, igual con `--fixed-fps 60` que a velocidad
real.

- **Presupuestos:** triángulos, luces, emisores y ausencia de colisión.
- **Tema:** ambiente, niebla, exposición, cielo y sol del tema; muros y suelo
  de los dos laberintos; un solo entorno y un solo sol.
- **Geometría intacta:** secciones, marcadores y meta en sus posiciones
  exactas; los muros que dice el mapa; plataformas y foso del Parkour A.
- **Pasillos:** ningún vértice del vestido entra más de 0,15 m en un pasillo.
  Decals planos, uno por casilla, con el material correcto.
- **Murales:** los tres existen, son distintos, están en su sitio y dentro de
  altura, relieve y emisión.
- **Decoración alta** a 6 m o más del recorrido; portón tras la meta.
- **Fosos:** nada con volumen cerca de las plataformas.
- **Audio:** los 4 buses y los 2 reproductores, vacíos.
- **Jugador:** arranca en el mismo punto que sin decoración y recorre el
  primer pasillo sin tropezar. Reconstruir la decoración no duplica nada.

### Incidencia encontrada (anterior a esta fase)

Cuando el Nivel 1 se carga con el juego ya en marcha (por ejemplo al volver
desde la meta del Nivel 5), el jugador aparece 0,4 m al oeste de la S. Ocurre
igual con y sin decoración. Es la misma deriva que se corrigió en el Nivel 2
(ver `docs/level_2/fase_7_ensamblado.md`); el Nivel 1 no tiene ese arreglo.
No se ha tocado.

## 9. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_2.tscn --quit-after 4000
```

```powershell
godot --path . res://levels/tests/level_shot.tscn -- --level=res://levels/level_1.tscn --pos=10,38,52 --look=34,0,16 --shot=C:/ruta/nivel_1.png
```

Para jugarlo: abre `levels/level_1.tscn` y pulsa **F6**.

## 10. Siguiente fase

Fase 3: **Nivel 2, Las Ruinas Móviles (atardecer)**.
