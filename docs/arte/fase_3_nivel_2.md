# Dirección de arte — Fase 3: Nivel 2, Las Ruinas Móviles (atardecer)

Fecha: 2026-12-06
Estado: construido y verificado.
Fase anterior: [fase_2_nivel_1.md](fase_2_nivel_1.md).

![Nivel 2 decorado](img/fase_3_nivel_2.png)

Arriba: vista general, mural de la lanzadera al final del Laberinto 1, foso del
Parkour A con los engranajes. Abajo: mural de la plataforma lateral, meta con
el acueducto y la grieta, y el foso en escala de grises.

## 1. Idea

Una ciudad antigua cuyos mecanismos siguen funcionando. Arenisca, sol bajo y
sombras largas, ruinas que flotan sobre una niebla ámbar, engranajes que giran
junto a las plataformas móviles y un acueducto roto en el horizonte.

## 2. Archivos

### Nuevos

| Archivo | Contenido |
|---|---|
| `scenes/decor/decor_level_2.tscn` | Decoración del nivel (se instancia en `level_2.tscn`) |
| `scripts/decor/decor_level_2.gd` | Coloca la decoración del Nivel 2 |
| `scripts/decor/props/decor_aqueduct.gd` + `aqueduct.tscn` | Acueducto roto (landmark) |
| `scripts/decor/props/decor_rift.gd` + `rift.tscn` | Grieta con resplandor |
| `scripts/tests/verify_decor_phase_3_level_2.gd` + `levels/_verify_decor_phase_3.tscn` | Verificación |

### Modificados

| Archivo | Cambio |
|---|---|
| `levels/level_2.tscn` | Un nodo nuevo, `Decor`. Nada más |
| `themes/theme_level_2.tres` | Usa los materiales de arenisca que el nivel ya tenía; sol a −26°; `fog_sky_affect` 0,25 |
| `scripts/level_theme.gd`, `scripts/theme_applier.gd` | Propiedad nueva `fog_sky_affect` (por defecto 1: los demás temas no cambian) |
| `scripts/decor/decor_level.gd` | Camino ordenado del laberinto, punto exterior, muro de frente a la salida e islotes, para reutilizar en los niveles siguientes |
| `scripts/decor/props/decor_mural.gd` | Dos pictogramas nuevos |

`level_2.gd`, las cuatro secciones, sus datos, los prefabs y los materiales
no cambian.

## 3. Cambios de aspecto en lo que ya existía

El tema sustituye la luz que tenía el nivel:

| | Antes | Ahora |
|---|---|---|
| Sol | Alto (−55°), energía 1,35 | Bajo (−26°), energía 1,2: sombras largas |
| Ambiente | (0,72 0,66 0,58) × 0,8 | (0,79 0,64 0,48) × 0,5 |
| Cielo | Azul oscuro (0,18 0,27 0,5) a naranja (0,86 0,55 0,35) | Azul grisáceo (0,48 0,56 0,69) a ámbar (0,95 0,73 0,54), más claro |

Muros, suelos, guías de camino, flechas y antorchas conservan sus materiales.

## 4. Qué se ha colocado

| Zona | Decoración |
|---|---|
| Laberintos 1 y 2 | Zócalo oscuro en los muros, musgo y hierba encima, enredaderas en la parte alta. El suelo no se repinta: el nivel ya trae sus guías |
| Alrededor | 3 columnas y 3 arcos, la mitad rotos, sobre islotes de roca |
| Parkour A | Parejas de engranajes que giran en el muro norte del foso, bajo cada plataforma móvil. Raíles y traviesas grabados en el suelo del foso |
| Parkour B | 6 fragmentos de ruina flotando a 14–24 m a los lados del vacío |
| Landmark | Acueducto roto de 22 m de alto y unos 160 m de largo, 38 m tras la meta |
| Adelanto del Nivel 3 | Grieta de roca oscura con una fisura granate bajo el arco central |
| Vacío | Lecho de niebla ámbar bajo todo el nivel (230 nubes en un MultiMesh) |
| Partículas | Polvo de arena sobre los dos laberintos y pájaros lejanos sobre el vacío |

### Murales

| Mural | Pictograma | Dónde |
|---|---|---|
| 1 | Figura sobre una losa con raíles y flechas ↔ | Muro que el jugador tiene de frente al bajar el último pasillo del Laberinto 1 |
| 2 | Losa entre raíles vista desde arriba, flechas ↕ | Losa de piedra sobre el muro norte del foso, antes de la primera plataforma lateral |

Sin texto, de 1,6 a 2,3 m, relieve de 4 cm y emisión 0,25.

## 5. Reglas de legibilidad

- **Pasillos:** nada en el suelo. Zócalo de 4 cm y enredaderas de 10 cm.
- **Parkour:** los engranajes quedan pegados al muro y por debajo de las
  plataformas. La losa del mural 2 está a más de 3 m de cualquier plataforma,
  contando el recorrido de las móviles.
- **Decoración alta** a 6 m o más del recorrido.
- **Colores:** todo desaturado. La fisura de la grieta es granate apagado
  (#8C3A28, valor 0,55), lejos y pequeña.
- **Sin colisión** en toda la decoración.

### Prueba de los tres filtros

| Filtro | Resultado |
|---|---|
| Escala de grises | Las plataformas son más claras que el foso y que los muros |
| Distancia | El borde de la siguiente plataforma se lee desde la anterior |
| Personaje | No se ha comprobado en esta fase con capturas del explorador |

Comprobado sobre capturas, no jugando el nivel entero.

## 6. Presupuesto

| Concepto | Usado | Máximo |
|---|---:|---:|
| Triángulos de decoración | 15 130 | 60 000 |
| Luces omni de decoración | 0 | 12 |
| Emisores de partículas | 3 | 8 |
| Mallas | 36 | — |

**El nivel ya tenía 14 luces omni** (sus antorchas), dos más que el máximo del
documento. La decoración no añade ninguna. No se han tocado.

No se ha medido el rendimiento en un portátil sin GPU dedicada.

## 7. Diferencias con el documento

| Documento | Aplicado | Motivo |
|---|---|---|
| Sol a (−20, 60) | (−26, 60) | Para que entre algo más de sol en los pasillos. Criterio visual sobre capturas, sin medir |
| Color del sol | Algo menos naranja | Ajustado en la Fase 1 |
| Braseros nuevos | Ninguno | El nivel ya supera el máximo de luces |
| Suelo de camino y callejón del tema | Los del nivel | Las pruebas del Nivel 2 dependen de esos materiales |

## 8. Pruebas

`levels/_verify_decor_phase_3.tscn`: **141 comprobaciones, 0 fallos**, igual
con `--fixed-fps 60` que a velocidad real.

- Presupuestos y ausencia de colisión.
- Tema aplicado; un solo entorno y un solo sol; materiales de arenisca intactos.
- Secciones, marcadores, muros, plataformas móviles y las 14 antorchas en su sitio.
- Pasillos: nada entra más de 0,15 m.
- Murales: pictograma, sitio, orientación, altura, relieve y emisión.
- Engranajes bajo las plataformas y pegados al muro; raíles planos dentro del foso.
- Decoración alta a 6 m o más; acueducto y grieta tras la meta.
- Audio: buses, reproductores vacíos y un crujido por plataforma móvil que la sigue.
- El jugador arranca en el mismo punto que sin decoración y recorre el primer
  pasillo; las plataformas siguen moviéndose; reconstruir no duplica nada.

## 9. Comandos

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_3.tscn --quit-after 4000
```

Para jugarlo: abre `levels/level_2.tscn` y pulsa **F6**.

## 10. Siguiente fase

Fase 4: **Nivel 3**. Antes hay que decidir qué ambientación manda: el
documento describe un nivel distinto del que ya está construido.
