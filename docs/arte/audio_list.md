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

## Niveles 3 a 5

Se añadirán en sus fases.
