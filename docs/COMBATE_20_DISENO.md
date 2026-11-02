# Combate 20 — árbol y guardianes con básicos simultáneos

**Estado:** contrato aprobado por José e implementado como perfil local de combate. No implica publicación ni reemplaza la versión 19 publicada.

## Decisión de diseño

El árbol permanece fijo. El jugador apunta su básico con cursor o dedo y decide cuándo abrir el disparo. Cada guardián desplegado, en paralelo, busca objetivos y ejecuta su básico con su propio alcance, cadencia y mejoras. Cambiar de retrato, deslizar o usar Q/E selecciona el guardián que recibirá poderes; esa selección no controla el apuntado del árbol ni detiene los básicos de los demás.

El objetivo es que el jugador corrija una amenaza concreta mientras el escuadrón resuelve blancos que puede atender por sí mismo. La emergencia del árbol conserva su ciclo y sus cargas, separado del nuevo básico manual.

## Contrato del runtime

| Elemento | ID o API | Comportamiento |
|---|---|---|
| Perfil | `tree_command_20` | Opt-in por configuración; no altera perfiles históricos. Requiere `manual_tree_control: true`. |
| Básico del árbol | `attack:tree:basic` | Apunta a la posición pedida por el cursor/dedo. Tiene origen, daño, cadencia y alcance propios. |
| Selección de poderes | `set_selected_guardian(roster_instance_id)` | Solo cambia el destinatario de habilidades. `set_controlled_guardian` queda como alias compatible. |
| Entrada de apuntado | `set_manual_aim(position, firing)` | `firing=false` actualiza preview/retícula; `firing=true` habilita disparos repetidos por la cadencia del árbol. |
| Preview | `get_tree_aim_preview()` | Devuelve `valid`, `in_range`, `requested_position`, `resolved_position`, `origin`, `direction`, `distance` y `range`. `resolved_position` limita el dibujo; un punto pedido fuera de rango no dispara. |
| Estado UI | `selected_guardian_instance_id`, `guardian_auto_attacks_enabled`, `combat_profile_id`, `tree_aim_preview` | Publicado por `get_status()`. También se conserva `controlled_guardian_instance_id` por compatibilidad. |
| Emergencia | `cast_tree_emergency()` | Continúa siendo una acción distinta; no se agrega un botón de básico adicional. |

Los IDs de instancia del roster son la referencia para poderes, mejoras y equipo. El ID seleccionado no se usa para calcular el origen, el objetivo ni la cadencia de los básicos guardianes. Los puestos corresponden al orden `roster_instances[slot]`; `_slot_position(slot)` y `get_guardian_states()[slot]` exponen el mismo ancla para que la vista seleccione el muñeco.

## Cifras iniciales

La configuración está aislada en [`data/tree_command_20.json`](../data/tree_command_20.json). Son valores de arranque deliberados, no un resultado de balance medido:

| Básico | Daño inicial | Intervalo | Alcance / origen | Proyectil |
|---|---:|---:|---|---|
| Árbol | 14 | 0,70 s | 300; centro + (0, −36) | 650 unidades/s; radio 7; un objetivo, sin área ni perforación |
| Guardianes | daño base de cada ficha × 1,08 | intervalo normal × 0,92 | conserva origen, rango y forma de ataque de cada ficha | conserva proyectil, área y efectos existentes |

El ajuste de guardián es deliberadamente moderado: no multiplica por tres el daño de todas las fichas. Antes de equipo y mejoras, Vigía pasa de 19 a 20,52 de daño y de 0,90 a 0,828 s; Tejedor, de 16 a 17,28 y de 1,30 a 1,196 s; Paladín, de 30 a 32,4 y de 1,20 a 1,104 s. El equipo, los efectos por instancia, las mejoras de escuadrón y las evoluciones siguen componiéndose con esos valores mediante las rutas existentes. El básico del árbol recibe la mejora global de daño del árbol, no el equipo o las mejoras particulares de un guardián.

## Objetivos y posiciones

La política `target:tree_command_threat_weighted_v1` usa este orden:

1. Interrumpir preparaciones activas de golpe o curación.
2. Atender enemigos cuyo impacto estimado llegue dentro de 3 s.
3. Elegir otros objetivos dentro del alcance, favoreciendo corredores rápidos, apoyos y enemigos resistentes; dar un pequeño bono a remates.

Los objetivos urgentes pueden romper el foco breve de 1,35 s. Para objetivos normales, se penaliza 14 puntos elegir un blanco ya atendido por otro guardián. Tejedor favorece grupos dentro de su área; Paladín favorece amenazas interiores y grupos que entren en su cono. La decisión siempre respeta el rango físico: el Paladín usa su origen real y 105 unidades de alcance, más el radio del enemigo al comprobar contacto. Los guardianes no persiguen y no salen de sus anclas.

La formación `tree_guardian_ring_v1` usa centro (450, 350), radio base 132 y comienzo angular −60°. La rotación deja libres los add-ons situados arriba y abajo del árbol. El radio aumenta solo si la plantilla requiere más espacio para sostener al menos 196 unidades entre anclas vecinas: con 2–3 guardianes se mantiene en 132; con plantillas mayores, se calcula desde esa separación mínima.

## Progresión y guardado

No se cambia el esquema de saves ni la identidad de las fichas. `RunProgression` sigue usando claves `upgrade_id|roster_instance_id`; el snapshot de equipo y afinidades sigue indexado por ID de guardián. La carga de combate incluye `combat_profile_id`, roster, equipo, `item_loadouts` y afinidades; el recibo incluye el estado de progresión, contadores del básico del árbol y ataques/daño útil de básicos por ID de guardián. Este perfil desactiva los add-ons de árbol y fija un loadout de combate vacío incluso si un save anterior los reporta; esa preferencia del perfil no elimina compras ni modifica el save. Selección, retícula y timers de básicos son estado de combate, no progreso permanente.

Amparo de rechazo conserva su carga, cono ampliado y empuje cuando el Paladín resuelve su básico autónomo. La carga solo se consume en un ataque válido. El efecto visual del tajo expone `half_angle` y `ward_rebuff` para mantener legible la evolución.

## Archivos de esta implementación

- [`scripts/battle.gd`](../scripts/battle.gd): perfil opt-in, APIs, timers separados, básicos guardianes concurrentes, selección aislada, retícula del árbol, selección de objetivos, evento/contadores y guardado del perfil en la carga de combate.
- [`data/tree_command_20.json`](../data/tree_command_20.json): cifras, formación y política de objetivos del perfil 20.
- [`tests/iteration_20_combat.gd`](../tests/iteration_20_combat.gd): contrato de apuntado, básicos concurrentes, rango físico, amenazas prioritarias, equipo/mejoras/evolución, recibo y pausas.

La configuración de la horda de la iteración 16 queda intacta. La integración de la configuración de Main y la presentación/input de HUD y vista pertenecen al cambio concurrente de UI; este documento fija la API que consumen.

## Verificación y límites

El harness de Battle pasó **78/78 checks** en Godot 4.7.2 (`--headless --path . --script tests/iteration_20_combat.gd`). Cubrió que cambiar de guardián mientras se dispara no interrumpe el árbol, el perfil ignora add-ons heredados sin alterar el save, los tres guardianes atacan estando seleccionado el Tejedor, el básico del árbol resuelve impactos independientes, pausa/carta/final congelan ambas cadencias sin disparos acumulados al reanudar y los IDs de progresión/equipo se conservan en el recibo. También activó Amparo desde un poder real y comprobó que el siguiente básico autónomo del Paladín aplica el tajo y el empuje.

Esto valida reglas y datos del fixture, no la diversión de una partida humana ni la suficiencia de daño activo frente a juego AFK. La cadencia manual del árbol, la legibilidad de prioridades y el ajuste entre aporte automático y oportunidad del jugador quedan pendientes de partida humana con el runtime integrado. La geometría para plantillas mayores a tres se calcula, pero el harness cubre el roster actual de tres; validar el máximo soportado y pantallas finales al integrar la UI. No se alteraron oleadas para mejorar artificialmente el resultado.
