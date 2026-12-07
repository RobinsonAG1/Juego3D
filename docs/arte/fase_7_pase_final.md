# Dirección de arte — Fase 7: pase final

Fecha: 2026-12-06
Estado: hecho y verificado.
Fase anterior: [fase_6_nivel_5.md](fase_6_nivel_5.md).

![El personaje en los cinco niveles](img/fase_7_personaje.png)

El explorador al principio del primer parkour de cada nivel (1 a 5) y, abajo
a la derecha, el Nivel 2 en escala de grises.

## 1. Qué se ha hecho

| Tema | Resultado |
|---|---|
| Contraste del personaje | Comprobado con capturas en los cinco niveles |
| Zonas de caída visibles entre las nubes | Tapadas en los Niveles 2, 3 y 4 con un fondo liso bajo la bruma (el Nivel 5 ya lo tenía) |
| Claraboya del Nivel 3 | Ahora tiene un haz de luz tenue hasta el cristal gigante |
| Deriva de 0,4 m al cargar el Nivel 1 en caliente | Corregida |
| Luces omni propias de los niveles | Inventariadas. No se han tocado |
| Rendimiento | Medido con y sin decoración en este equipo |

## 2. Archivos modificados

| Archivo | Cambio |
|---|---|
| `scripts/decor/decor_level.gd` | `add_void_bed()`: fondo liso bajo un banco de nubes |
| `scripts/decor/decor_level_2.gd`, `_3.gd`, `_4.gd` | Usan ese fondo bajo su bruma o sus nubes |
| `scripts/decor/decor_level_5.gd` | Usa la función común en vez de su copia |
| `scripts/decor/decor_level_3.gd` | Haz de luz de la claraboya (`SkylightShaft`) |
| `scripts/levels/level_1.gd` | Congela la física del jugador un paso al arrancar |
| `scripts/tests/verify_decor_phase_2_level_1.gd` | Exige que el jugador quede en la S (antes toleraba la deriva) |
| `scripts/tests/verify_decor_phase_4_level_3.gd` | El tope de mallas del Nivel 3 sube de 45 a 50: el fondo de bruma y el haz son dos mallas más (47) |
| `scripts/tests/level_shot.gd` | Opciones `--at` y `--shift` para fotografiar al personaje |

## 3. Coherencia entre niveles

| Nivel | Se reconoce por | Landmark | Adelanta el siguiente con |
|---|---|---|---|
| 1 · El Patio de Piedra | Piedra clara, musgo, luz de mañana | Puerta con el sol y la luna | — |
| 2 · Las Ruinas Móviles | Arenisca, atardecer, engranajes | Acueducto roto | Una grieta con resplandor |
| 3 · Las Minas de Cuarzo | Azul oscuro, cuarzo pálido, farol | Cristal gigante bajo la claraboya | Luz de día y plantas en la claraboya |
| 4 · Los Jardines Colgantes | Setos, cielo azul, mar de nubes | Templete blanco | La ciudadela lejana con su eclipse |
| 5 · La Ciudadela del Eclipse | Obsidiana, cielo violeta, estrellas | Torre del homenaje y eclipse | Un recuerdo de cada nivel anterior |

Lo que comparten los cinco: el mismo kit de props, murales con el mismo trazo
y las mismas reglas (nada en el suelo de los pasillos, nada a menos de 6 m del
recorrido, sin colisión, sin luces añadidas).

## 4. Prueba de los tres filtros

| Nivel | Escala de grises | Distancia | Personaje |
|---|---|---|---|
| 1 | Bien | Bien | Bien: oscuro sobre piedra clara |
| 2 | Bien | Bien | **Justo**: marrón sobre arenisca. Se distingue por el sombrero y la sombra |
| 3 | Bien | Bien | Bien: el farol lo ilumina sobre fondo oscuro |
| 4 | La plataforma se separa poco del pilar blanco de detrás (ya era así) | Bien | Bien |
| 5 | Bien | Bien | **Justo**: oscuro sobre bruma oscura |

Comprobado sobre capturas fijas con el personaje parado, no jugando. En los
Niveles 2 y 5 el personaje es lo menos contrastado de la pantalla; no se ha
cambiado nada para remediarlo porque implicaría tocar el personaje o la luz.

## 5. Presupuestos

| Nivel | Triángulos (máx. 60 000) | Luces omni añadidas (máx. 12) | Emisores (máx. 8) | Mallas |
|---|---:|---:|---:|---:|
| 1 | 13 286 | 0 | 4 | 33 |
| 2 | 15 142 | 0 | 3 | 37 |
| 3 | 13 660 | 0 | 4 | 47 |
| 4 | 29 765 | 0 | 5 | 65 |
| 5 | 19 350 | 0 | 6 | 63 |

Ningún elemento de decoración tiene colisión.

## 6. Rendimiento medido

En este equipo (portátil con RTX 5060, 1280 × 720, sin sincronía vertical),
cámara del jugador en el inicio de cada nivel:

| Nivel | Llamadas de dibujo: con / sin decoración | Tiempo por fotograma: con / sin |
|---|---:|---:|
| 1 | 294 / 246 | 0,69 / 0,66 ms |
| 2 | 511 / 459 | 0,93 / 0,87 ms |
| 3 | 449 / 402 | 0,85 / 0,86 ms |
| 4 | 617 / 544 | 0,94 / 0,83 ms |
| 5 | 632 / 555 | 1,12 / 0,95 ms |

La decoración añade entre 47 y 77 llamadas de dibujo y, como mucho,
0,17 ms por fotograma aquí. **No es una medida en un equipo modesto**: con
esta gráfica todo va sobrado y las diferencias son casi ruido. Tampoco se ha
probado el renderizador Compatibility.

### Hallazgo: lo que más pesa no es la decoración

Las partículas de los **checkpoints** y de las **metas** usan una esfera con
la resolución por defecto: 4 224 triángulos por partícula. Cada checkpoint son
24 partículas (unos 101 000 triángulos) y la meta final 48 (unos 203 000).
En el Nivel 2 se midieron unos 640 000 triángulos por fotograma sin la
decoración, frente a los 15 142 de toda su decoración. Las llamas de las
antorchas del Nivel 2 usan la misma esfera (4 224 cada una).

**Corregido después, con permiso del usuario.** Solo cambia el número de
segmentos de cuatro esferas; tamaño, material y comportamiento son los mismos.

| Prefab | Esfera | Segmentos | Triángulos: antes → ahora |
|---|---|---|---:|
| `checkpoint_l2.tscn` | Partícula de la ráfaga | 8 × 4 | 4 224 → 80 |
| `level_goal_final.tscn` | Partícula de la ráfaga | 8 × 4 | 4 224 → 80 |
| `torch.tscn` | Llama | 16 × 8 | 4 224 → 288 |
| `lever.tscn` | Pomo | 16 × 8 | 4 224 → 288 |

Triángulos por fotograma medidos al inicio de cada nivel, con decoración:

| Nivel | Antes | Ahora |
|---|---:|---:|
| 1 | 27 270 | 27 270 |
| 2 | 658 414 | 70 606 |
| 3 | 144 766 | 33 502 |
| 4 | 150 598 | 51 142 |
| 5 | 281 686 | 74 902 |

Las llamadas de dibujo no cambian. El Nivel 1 no usa estos prefabs.

## 7. Luces omni de los niveles

Ninguna proyecta sombras y todas tienen poco alcance (4 a 14 m).

| Nivel | Total | De qué son |
|---|---:|---|
| 1 | 3 | 2 balizas, meta |
| 2 | 14 | 8 antorchas, 3 checkpoints, 2 balizas, meta |
| 3 | 28 | 17 guías, 3 checkpoints, 2 palancas, 2 rejas, 2 balizas, meta, farol del jugador |
| 4 | 14 | 8 guías, 3 checkpoints, 2 balizas, meta |
| 5 | 23 | 12 guías, 6 checkpoints, 2 balizas, palanca, rastrillo, meta |

El presupuesto de 12 del documento se refería a la decoración, que no añade
ninguna. Estas luces son del juego: marcan el camino. Al no tener sombras y
estar repartidas por el nivel, pocas coinciden sobre el mismo píxel. Mi
recomendación es dejarlas.

## 8. Deriva del Nivel 1

- **Qué pasaba:** al cargar el Nivel 1 con el juego ya en marcha, el jugador
  aparecía 0,40 m al oeste de la S.
- **Causa:** el nivel recoloca sus secciones al arrancar, pero el motor de
  física tarda un paso en enterarse. Durante ese paso las colisiones de las
  otras secciones siguen en el origen, encima del jugador, y lo empujan.
- **Arreglo:** `level_1.gd` congela la física del jugador durante ese paso,
  igual que hacen los Niveles 2 a 5.
- **Medido:** de 0,40 m a 0,00 m.

## 9. Criterios de aceptación del documento

| Criterio | Estado |
|---|---|
| Cada nivel se reconoce a simple vista, sin texto | Sí, sobre capturas |
| Ningún elemento decorativo usa un color reservado ni tiene colisión | Sí, lo comprueban las pruebas. Excepción prevista: el anillo dorado del eclipse al tocar la meta |
| Los tres filtros se superan en todos los niveles | Con los matices de la sección 4 |
| Se cumplen los presupuestos | Sí |
| Se mantienen 60 FPS | Aquí sí, de sobra. Sin medir en un equipo modesto |
| Cambiar el `.tres` del tema cambia luz, niebla y materiales | Luz y niebla, sí. En los Niveles 4 y 5 el tema no cambia los muros (`theme_mazes = false`), para conservar los setos y la obsidiana |
| Geometría jugable y marcadores sin modificar | Sí; cada prueba los compara con el nivel sin decorar |
| Sin referencias a franquicias o marcas | Sí |

## 10. Lo que queda fuera

- No se ha jugado ningún nivel de principio a fin tras la decoración.
- Audio: los reproductores están listos, pero **no hay ningún sonido nuevo**.
  La lista está en [audio_list.md](audio_list.md).
- La ciudadela lejana del Nivel 4 sigue leyéndose poco: es gris claro sobre
  un cielo claro.
- Rayos de luz e interpolación de temas del Nivel 5: no hechos
  ([fase_6_nivel_5.md](fase_6_nivel_5.md) §9).

## 11. Pruebas

Regresión completa: 39 verificaciones y 18 arranques de escena, sin fallos.
En la primera pasada falló una comprobación: el tope de mallas del Nivel 3
(47 frente a 45), que se subió a 50 como se indica en la sección 2. Las
pruebas de decoración de los Niveles 2 a 5 pasan también a velocidad real.

```powershell
godot --headless --fixed-fps 60 --path . res://levels/_verify_decor_phase_2.tscn --quit-after 4000
```
