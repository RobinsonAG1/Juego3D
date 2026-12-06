# Nivel 2 — Fase 8: checklist final

Fecha: 2026-12-05
Estado: completado. El Nivel 2 está jugable de principio a fin.

## 1. Objetivo

Cerrar el Nivel 2 comprobando los criterios de aceptación, el recorrido
completo, el encadenamiento con el Nivel 1, la meta, las caídas recuperables y
el respawn en checkpoints, y dejar constancia del estado final.

## 2. Archivos de la fase

### Nuevos

- `scripts/tests/verify_phase_8_checklist.gd`: verificación del checklist.
- `levels/_verify_phase_8.tscn`: escena de arranque de la verificación.

No se ha modificado ninguna escena ni script jugable en esta fase.

## 3. Recorrido completo

```
Nivel 1 ──meta──▶ Nivel 2
                    │
                    ├─ Laberinto 1 ──▶ Parkour A ──▶ CP1
                    ├─ Laberinto 2 ──▶ CP2
                    ├─ Parkour B ──▶ CP3 ──▶ META
                    └─ Nivel 3 (desde 2026-12-06; antes «Nivel 3 próximamente»)
```

- `project.godot` sigue arrancando en `res://levels/level_1.tscn`.
- La meta del Nivel 1 apunta a `res://levels/level_2.tscn`, que ya existe.
- La meta del Nivel 2 apunta a `res://levels/level_3.tscn`. Desde la Fase 7
  del Nivel 3 (2026-12-06) la escena existe y la meta la carga; el mensaje
  «Nivel 3 próximamente» queda solo como respaldo.
- El Nivel 2 mantiene una única KillZone global a `Y = −30`, además de la
  seguridad de Parkour A (`Y = −15`) y la KillZone local de Parkour B
  (`Y = −6`).

## 4. Criterios de aceptación

| Criterio de la Fase 1 | Resultado | Evidencia |
|---|---|---|
| Saltos obligatorios ≤ 49 % del alcance en llano | **Cumplido** | Peor hueco 2,0 m = 48,9 % (Fase 8). |
| Subidas ≤ 0,6 m | **Cumplido** | Única subida: B4 con +0,5 m (Fases 4, 6 y 8). |
| Saltos posibles con la móvil en pausa | **Cumplido** | Pausas de 0,75–1,0 s frente a 0,68 s de salto (Fase 8). |
| Caer en Parkour A no penaliza | **Cumplido** | Foso sólido a `Y = −2,5`, sin respawn; un Player real cae, sube la rampa y vuelve al pad (Fase 8, corregido el 2026-12-05: antes la rampa no se alcanzaba desde el foso). |
| El foso no permite salir caminando ni saltando a P2/P3 | **Cumplido** | Desnivel de 2,5 m > altura de salto de 1,28 m (Fase 8); la rampa solo sube al pad inicial. |
| Caer en Parkour B respawnea en CP2/CP3 en menos de 5 s | **Cumplido** | Respawn real desde la KillZone local; posición exacta en CP2 y CP3 (Fase 8). |
| Cambiar una medida en `level_2_data.gd` reconstruye sin tocar la lógica | **Cumplido** | Las secciones leen mapas, plataformas, móviles, rieles, checkpoints y saltos de `Level2Data`; la lógica no contiene coordenadas fijas (Fases 3–7). |
| Checkpoints con feedback visual y sonoro | **Cumplido** | CP1, CP2 y CP3 tienen luz, partículas, sonido y reproductor (Fases 4, 6 y 8). |
| Móviles violeta y estables naranjas; meta dorada | **Cumplido** | Materiales y bordes verificados en Fases 2, 4 y 6. |

## 5. Verificación de la Fase 8

Verificación headless de `levels/_verify_phase_8.tscn`: **126 comprobaciones,
0 fallos**.

Se comprobó:

- **Datos:** tiempo de salto 0,6818 s, altura 1,2784 m, alcance 4,0909 m.
- **Saltos A1–A5 y B1–B6:** todos dentro del 49 %, sin subidas mayores de
  0,6 m y alcanzables con el desnivel real. Peor hueco: 2,0 m.
- **Móviles:** `smooth = false` y pausa suficiente para saltar en todas.
- **Laberintos:** 17×11 con 80 celdas libres y camino S→E; 11×7 con 31 celdas
  libres y camino S→E.
- **Nivel 1:** cuatro secciones, un único Player y una única cámara; su meta
  apunta al Nivel 2 y la escena existe.
- **Nivel 2:** cuatro secciones, un único Player y una única cámara; sin nodos
  con nombres de depuración, prueba o verificación.
- **Checkpoints:** CP1, CP2 y CP3 con luz, partículas, sonido y reproductor.
- **KillZones:** exactamente tres (global, seguridad A y local B), con sus
  posiciones, tamaños, capa 4 y máscara 2.
- **Foso A:** un rayo bajo el hueco del pad encuentra el suelo recuperable a
  `Y = −2,5`; el jugador cae y se queda en el foso sin respawn, y después
  camina hasta la rampa, sube a la repisa y vuelve al pad.
- **Vacío B:** rayos en los seis huecos (B1–B6) no encuentran ningún cuerpo,
  confirmando que es vacío real.
- **Respawn:** entrar en la KillZone local de Parkour B reaparece en CP2 y en
  CP3, en la posición exacta del checkpoint y en menos de 5 s (dos fundidos de
  0,3 s).
- **Meta:** apunta a `level_3.tscn`. *Actualizado el 2026-12-06:* el Nivel 3
  ya existe; al entrar en el portal se carga `level_3.tscn`, el GameManager lo
  registra y su Player aparece en la S. La prueba pone un nodo vacío como
  escena actual para que el cambio de escena no la destruya (igual en la
  Fase 2).

## 6. Regresiones completas

Todas las fases se han vuelto a ejecutar al cerrar el nivel:

| Verificación | Comprobaciones | Fallos |
|---|---:|---:|
| Fase 2 — prefabs, materiales y audio | 47 | 0 |
| Fase 3 — Laberinto 1 | 92 | 0 |
| Fase 4 — Parkour A | 355 | 0 |
| Fase 5 — Laberinto 2 | 89 | 0 |
| Fase 6 — Parkour B | 257 | 0 |
| Fase 7 — ensamblado | 78 | 0 |
| Fase 8 — checklist final | 126 | 0 |
| **Total** | **1044** | **0** |

`level_1.tscn` y `level_2.tscn` arrancan en headless sin errores.

## 7. Comandos útiles

```powershell
# Importar recursos nuevos
godot --headless --editor --quit --path .

# Ejecutar una verificación
godot --headless --path . res://levels/_verify_phase_8.tscn --quit-after 3600

# Arrancar el juego desde el Nivel 1
godot --path .
```

## 8. Estado final y notas

- El Nivel 2 está completo: dos laberintos, dos parkours, tres checkpoints
  (CP1, CP2 y CP3) más el spawn inicial del Laberinto 1, dos pares de
  plataformas móviles, kill zones y meta.
- Sin enemigos ni límite de tiempo; dificultad prevista 4/10 y castigo corto
  al caer.
- La verificación automática cubre geometría, física de caída, respawn y
  mensajes. Sigue siendo recomendable una pasada manual para valorar el tacto
  de los saltos, la cámara y el ritmo de las plataformas móviles.
- No quedan escenas de depuración ni nodos temporales en el nivel final.
- El Nivel 3 queda pendiente: su escena no existe y la meta muestra el aviso
  correspondiente.

## 9. Historial de commits del Nivel 2

| Fase | Commit |
|---|---|
| 2 — prefabs y materiales | `b96b840` |
| 3 — Laberinto 1 | `b5f7cda`, `09674fb` |
| 4 — Parkour A | `b24f25f`, `636fad7` |
| 5 — Laberinto 2 | `28f7493`, `974808a` |
| 6 — Parkour B | `1ed8e4e`, `26c2d83` |
| 7 — ensamblado | `9f7e72a`, `d77c94e` |
| 8 — checklist final | `ec35473` + documentación |
