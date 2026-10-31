# Implementación 16 — combate y progresión de partida

Fecha: 30/10/2026. Estado: piloto local implementado y comprobado en Godot headless; pendiente de observación de balance con jugadores. No publicado.

## Alcance

El paquete implementa P04 y la primera pasada de P05 de `PLAN_MAESTRO_16_REEMPLAZO.md` y `PLAN_16_COMBATE_PROGRESION.md`: combate de árbol fijo con apuntado manual, un encuentro propio de tres minutos, presión que atraviesa los cambios de capítulo, roles de héroe/enemigo y una progresión temporal de XP, cartas y botín de sesión.

El piloto termina en victoria al derrotar al Guardián de la Raíz. Los 180 segundos son el horizonte del encuentro y detienen nuevas apariciones; el tiempo por sí solo no concede victoria. Si el jefe sigue vivo después del minuto tres, el combate permanece activo hasta que caiga o el árbol sea destruido.

## Contrato runtime

`Battle.setup(config)` recibe el escenario como parte de `RunConfig`:

```gdscript
{
  "scenario_file": "res://data/scenarios/iteration_16_horde.json",
  "scenario_id": "iteration_16_horde",
  "manual_tree_control": true,
  "defense_mode": "tree",
  "seed": 20261030,
  "run_id": "...",
  "roster": [...],
  "equipment": {...},
  "tree_addons": false
}
```

La API pública que consume el flujo es:

- `set_manual_aim(world_position, firing)` conserva el punto solicitado y la dirección anterior si el vector es cero. El héroe seleccionado dispara con su cadencia normal sólo cuando el punto está dentro de su alcance.
- `set_controlled_guardian(roster_instance_id)` cambia el héroe activo por su ID estable.
- `get_manual_aim_preview(slot)` describe origen del arma, punto solicitado y efectivo, dirección, alcance, zona de impacto y si el básico puede ejecutarse.
- `status_changed` entrega `chapter_index`, `chapter_progress`, `encounter_progress`, vida del jefe cuando está presente, y campos `aim_requested`, `aim_effective`, `manual_attack_origin`, `manual_aim_range`, `aim_in_range`/`aim_out_of_range` y sus alias `manual_aim_in_range`/`manual_aim_out_of_range`.
- `battle_finished(result)` conserva `run_id`, `won`, `outcome`, `elapsed`, `encounter_id`, `boss_defeated`, `boss_kills`, `completed_chapter_ids` (IDs estables, p. ej. `root_guardian`), `completed_chapter_numbers` (números 1–3), `chapter_rewards`, `loot_applied`, `loot_skipped` y `victory_condition` (`boss_defeated` o `tree_destroyed`). `chapter_rewards` contiene IDs de tickets de carta, no montos de moneda. El flujo calcula el recurso persistente según el resultado y reclama con `run_id` idempotente.
- `get_combat_record()` registra semilla, carga, eventos de encuentro, apariciones, avisos, disparos, XP, loot temporal, capítulos y resultado.

`content_valid` y `content_errors` quedan disponibles tras `setup`; el validador comprueba IDs de evento únicos, orden y rango de tiempos, referencias de enemigos, duración de 180 segundos en tres fases, capacidad de cola y una aparición del jefe en el capítulo final.

## Encuentro y presión

`data/scenarios/iteration_16_horde.json` es independiente de los escenarios 14/15. Tiene tres capítulos de 60 segundos, 600 puntos de vida del árbol, tope de 18 enemigos vivos y cola de 12 apariciones. Un enemigo que sigue vivo cruza el cambio de capítulo; la transición no limpia, espera ni cambia su objetivo. Si se llena la cola, el jefe recibe prioridad sobre una aparición común y el registro explica cada supresión.

El calendario abre con Brotes y Corredores, añade Chamán y un Élite durante el segundo tramo, y presenta al jefe a los 128 segundos, seis segundos después de su aviso. Los últimos eventos comunes salen antes del segundo 165. Las apariciones están identificadas por IDs estables y sector de entrada; los cuatro frentes no limitan el apuntado del jugador.

La derrota se adjudica cuando la vida del árbol llega a cero. El capítulo final se registra como completado al derrotar al jefe. El jefe puede caer antes de los 180 segundos; alcanzar 180 segundos con vida no produce victoria. No hay limpieza obligatoria entre capítulos.

## Roles y cifras del piloto

Vigía ancla a 88 px del centro, dispara un proyectil estrecho con alcance 270 y prioriza precisión a un blanco. Tejedor comparte el ancla, alcanza 250 px y aplica 16 de daño en un radio de 55; su valor de daño se multiplica por el número de objetivos dentro del área. Paladín se ancla a 50 px del centro, alcanza 105 px, barre un cono de ±0,62 radianes y hasta tres objetivos. Los tres permanecen quietos y pueden orientarse en 360°.

El origen del ataque se deriva del desplazamiento visible de cada arma: Vigía `[12,-18]`, Tejedor `[17,-34]`, Paladín `[14,-8]`. Los guardianes inactivos no ejecutan básicos.

Los números siguientes son hipótesis de TTK para un objetivo aislado: `salud del enemigo / (daño del básico / intervalo)`. Excluyen desplazamiento hasta alcance, animación y viaje del proyectil, mejoras, equipo, interrupciones y exposición. No son tiempos medidos en una partida.

| Objetivo | Salud | Vigía: 19/0,9 s | Tejedor: 16/1,3 s | Paladín: 30/1,2 s |
|---|---:|---:|---:|---:|
| Brote | 46 | 2,2 s | 3,7 s | 1,8 s |
| Corredor | 28 | 1,3 s | 2,3 s | 1,1 s |
| Demoledor | 200 | 9,5 s | 16,3 s | 8,0 s |
| Chamán | 60 | 2,8 s | 4,9 s | 2,4 s |
| Élite | 180 | 8,5 s | 14,6 s | 7,2 s |
| Guardián de la Raíz | 650 | 30,8 s | 52,8 s | 26,0 s |

El Tejedor compensa su básico aislado con área y control; se debe medir contra 3 y 5 enemigos agrupados. Paladín sólo puede aprovechar la ventaja de cleave cuando varios blancos están cerca del árbol y dentro del cono. La prueba de runtime confirma esos patrones de alcance, no que el balance ya sea divertido o justo.

Élite: 180 de vida, golpe anunciado de 26, 1,8 s de preparación; una interrupción lo expone por 3 s con multiplicador de daño 1,4. Jefe: 650 de vida y dos ataques alternos con preparación y nombre visibles: Golpe de raíz (48, 1,8 s) y Pulso de copa (62, 2,4 s). A mitad de vida cambia a fase 2: velocidad ×1,2, daño ×1,15 y aspecto diferenciado. Una interrupción también expone al jefe durante 3 s.

## Lectura del apuntado y del campo

El básico sólo evalúa el punto dado por el jugador. Fuera de alcance no consume ataque; fuera de trayectoria el proyectil puede fallar; no hay selección alternativa de IA. El preview dibuja el origen real, el rango, la trayectoria y el área efectiva: el círculo de impacto del Tejedor, el cono de Paladín o la línea de Vigía. Si el punto está lejos, distingue con dos trazos el punto pedido y el límite alcanzable y lo rotula **FUERA DE ALCANCE**.

La cámara mantiene visibles las cuatro entradas en el modo manual. Se retiran los medallones cardinales de sector y los avisos direccionales de enemigos fuera de pantalla. El suelo manual usa vegetación y piedras bajas dispersas; omite los cuatro caminos de piedra que formaban una falsa barrera y la textura decorativa `recinto-rombo-cuatro-accesos-v3.png`. La pared funcional del modo anterior no participa en este encuentro.

Avisos breves identifican Élite, llegada del jefe, patrón de ataque, segunda fase, derrota del jefe y recogida automática del botín. El jefe tiene una silueta propia y barra con nombre/vida visible mientras está en escena. No se agregó audio nuevo.

## XP, cartas y botín temporal

La XP continúa otorgándose una sola vez por muerte confirmada. Umbrales de XP a nivel siguiente: `10, 18, 28, 40, 54, 70, 88, 108`; la oferta conserva tres opciones y los filtros existentes por equipo, destinatario, rango y efecto disponible. Se cambia la mejora de guardia estática del Paladín por **Corte de raíz**, +12% de daño básico por rango, para dar una opción que altere el ataque que el jugador controla.

Los capítulos 1 y 2 recogen automáticamente, sin detener el combate, una bendición temporal de guardián y una chispa que reduce recargas o refuerza el próximo básico. El segundo capítulo agrega una carta con ID `chapter:iteration_16_horde:crossing`. El botín desaparece al terminar la sesión; no agrega moneda ni pieza permanente. `loot_applied` informa cuántos efectos temporales se usaron.

`RunProgression.request_encounter_reward(encounter_id, encounter_kind, chapter_index)` acepta IDs estables para capítulo, élite y jefe, y evita repetir el mismo ticket en la incursión. `request_wave_reward()` se conserva como adaptador compatible con el runtime anterior. El piloto usa el ticket de capítulo 2; los tickets de élite/jefe están disponibles para una próxima pasada de ritmo.

## Verificación guardada

Comando ejecutado con Godot 4.7.2:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/iteration_16_combat_runtime.gd
```

Resultado: **41/41 comprobaciones pasan**, log en [`evidence/iteracion-16/runtime-combate.log`](../evidence/iteracion-16/runtime-combate.log). La fixture carga `Battle.setup` con el archivo del escenario, compila la cámara, orienta Vigía y Paladín en cuatro frentes, comprueba una oferta XP de tres opciones e idempotencia de su ID, aplica un disparo real, prueba fallo fuera de trayectoria y fuera de alcance, cruza el capítulo con un Demoledor vivo, verifica loot sin pausa, registra derrota del árbol, registra victoria al morir el jefe y confirma que 180 segundos con jefe vivo no ganan. La última comprobación deja dibujar la retícula y el jefe en el árbol de escena para detectar errores de render GDScript.

No se ejecutó una sesión manual observada por una persona ni una prueba de balance por semillas/plantillas. Los TTK son una hipótesis estática y la lectura táctil en distintos tamaños necesita revisión visual. No se exportó ni publicó.
