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

## Niveles 2 a 5

Se añadirán en sus fases.
