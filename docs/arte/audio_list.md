# Lista de sonidos pendientes

Los reproductores ya existen, con el stream vacío. Para poner un sonido:
copia el archivo a `assets/audio/`, abre `scenes/decor/decor_level_N.tscn` y
asígnalo en **Stream** al nodo indicado. Suena solo al empezar el nivel. Los
loops deben importarse con **Loop** activado.

Buses: `Master`, `Music` (−6 dB), `Ambient` (−4 dB), `SFX`.

Todo debe ser original o de licencia libre. Sin material con derechos.

## Nivel 1 — El Patio de Piedra

| Nodo | Bus | Archivo sugerido | Duración | Descripción | Estilo |
|---|---|---|---|---|---|
| `Audio/Ambient` | Ambient | `l1_ambient_morning.ogg` | Loop de 40–60 s | Pájaros de mañana y viento suave entre piedras. Sin tráfico ni voces | Grabación de campo tranquila, pocos agudos estridentes |
| `Audio/Music` | Music | `l1_music_courtyard.ogg` | Loop de 60–90 s | Flauta ligera sobre un colchón muy suave. Escala pentatónica, tempo lento (60–70 bpm) | Calma y curiosidad; melodía sencilla que no canse en bucle |

## Nivel 2 — Las Ruinas Móviles

| Nodo | Bus | Archivo sugerido | Duración | Descripción | Estilo |
|---|---|---|---|---|---|
| `Audio/Ambient` | Ambient | `l2_ambient_dusk.ogg` | Loop de 40–60 s | Viento cálido y seco, gotas de agua lejanas con eco, algún pájaro al atardecer | Espacio abierto y vacío |
| `Audio/Music` | Music | `l2_music_ruins.ogg` | Loop de 60–90 s | Marimba o kalimba con un patrón que se repite, como un mecanismo. 80–90 bpm | Curiosidad y algo de misterio |
| `Creak Stream` (propiedad de `Decor`) | SFX | `l2_platform_creak.ogg` | Loop de 2–4 s | Piedra que roza y cadena o polea que cruje | Grave y seco, sin chirridos agudos |

El crujido se asigna una sola vez en la propiedad **Creak Stream** del nodo
`Decor`: cada plataforma móvil tiene su reproductor 3D y suena solo mientras
se mueve.

## Nivel 3 — Las Minas de Cuarzo

| Nodo | Bus | Archivo sugerido | Duración | Descripción | Estilo |
|---|---|---|---|---|---|
| `Audio/Ambient` | Ambient | `l3_ambient_mine.ogg` | Loop de 40–60 s | Gotas de agua con eco, aire que corre por una galería, algún crujido lejano de madera | Cueva grande y vacía |
| `Audio/Music` | Music | `l3_music_quartz.ogg` | Loop de 60–90 s | Drone grave con notas sueltas de campanas de cristal o celesta. 60 bpm | Tensión tranquila, sin percusión marcada |

El crujido de las plataformas frágiles ya existe (`crumble.wav`).

## Nivel 4 — Los Jardines Colgantes

| Nodo | Bus | Archivo sugerido | Duración | Descripción | Estilo |
|---|---|---|---|---|---|
| `Audio/Ambient` | Ambient | `l4_ambient_garden.ogg` | Loop de 40–60 s | Pájaros, agua de fuente lejana, hojas movidas por una brisa suave | Mañana luminosa y abierta |
| `Audio/Music` | Music | `l4_music_gardens.ogg` | Loop de 60–90 s | Arpa o guitarra clásica con una melodía ascendente, flauta de apoyo. 80–90 bpm | Ligereza y ganas de subir |

El zumbido de los elevadores ya existe (`elevator_loop.wav`).

## Nivel 5 — La Ciudadela del Eclipse

| Nodo | Bus | Archivo sugerido | Duración | Descripción | Estilo |
|---|---|---|---|---|---|
| `Audio/Ambient` | Ambient | `l5_ambient_citadel.ogg` | Loop de 40–60 s | Viento frío entre muros altos, algún eco metálico lejano | Espacio enorme y vacío, grave |
| `Audio/Music` | Music | `l5_music_eclipse.ogg` | Loop de 90–120 s | Cuerdas graves con ecos muy suaves de los cuatro temas anteriores (flauta, marimba, campanas de cristal, arpa). 70 bpm | Solemne, de final de viaje, sin percusión fuerte |
| `Audio/Bell` | SFX | `l5_bell.ogg` | 2–3 s, sin loop | Una campana grave con cola larga | Suena cada vez que el eclipse avanza un paso |
| `Audio/Choir` | Music | `l5_choir.ogg` | 6–8 s, sin loop | Coro suave que sube y se resuelve en un acorde mayor | Suena al tocar la meta, con el anillo del eclipse |

`Bell` y `Choir` no suenan al empezar el nivel: los dispara la decoración.
Deben importarse **sin** Loop. Los sonidos de los peligros y la victoria ya
existen (`pendulum_whoosh.wav`, `spikes.wav`, `hazard_hit.wav`,
`victory_chime.wav`).
