# Combate 20 — árbol y guardianes con básicos simultáneos

**Estado:** contrato aprobado por José e implementado como perfil local de combate. No implica publicación ni reemplaza la versión 19 publicada.

## Decisión de diseño

El árbol permanece fijo. El jugador apunta su básico con cursor o dedo y decide cuándo abrir el disparo. Cada guardián desplegado, en paralelo, busca objetivos y ejecuta su básico con su propio alcance, cadencia y mejoras. Cambiar de retrato, deslizar o usar Q/E selecciona el guardián que recibirá poderes; esa selección no controla el apuntado del árbol ni detiene los básicos de los demás.

El objetivo es que el jugador corrija una amenaza concreta mientras el escuadrón resuelve blancos que puede atender por sí mismo. La emergencia del árbol conserva su ciclo y sus cargas, separado del nuevo básico manual.

## Contrato del runtime

| Elemento | ID o API | Comportamiento |
|---|---|---|
| Perfil | `tree_command_20` | Opt-in por configuración; no altera perfiles históricos. Requiere `manual_tree_control: true`. |
| Básico del árbol | `attack:tree:basic` · `focus_circle` | El cursor/dedo fija el centro del círculo; al mantener el botón, el pulso golpea de inmediato a todos los enemigos vivos dentro del radio. El origen del árbol solo emite el VFX. |
| Selección de poderes | `set_selected_guardian(roster_instance_id)` | Solo cambia el destinatario de habilidades. `set_controlled_guardian` queda como alias compatible. |
| Entrada de apuntado | `set_manual_aim(position, firing)` | `firing=false` actualiza preview/retícula; `firing=true` habilita disparos repetidos por la cadencia del árbol. |
| Preview | `get_tree_aim_preview()` | Devuelve `valid`, `in_range`, `attack_kind`, `radius`, `requested_position`, `resolved_position`, `range_origin`, `origin`, `direction`, `distance` y `range`. El alcance de 300 se mide desde el centro del árbol; el centro solicitado define el área y el punto resuelto limita el preview. Un centro solicitado fuera de rango no dispara. |
| Estado UI | `selected_guardian_instance_id`, `guardian_auto_attacks_enabled`, `combat_profile_id`, `tree_aim_preview` | Publicado por `get_status()`. También se conserva `controlled_guardian_instance_id` por compatibilidad. |
| Emergencia | `cast_tree_emergency()` | Continúa siendo una acción distinta; no se agrega un botón de básico adicional. |

Los IDs de instancia del roster son la referencia para poderes, mejoras y equipo. El ID seleccionado no se usa para calcular el origen, el objetivo ni la cadencia de los básicos guardianes. Los puestos corresponden al orden `roster_instances[slot]`; `_slot_position(slot)` y `get_guardian_states()[slot]` exponen el mismo ancla para que la vista seleccione el muñeco.

## Cifras iniciales

La configuración está aislada en [`data/tree_command_20.json`](../data/tree_command_20.json). Son valores de arranque deliberados, no un resultado de balance medido:

| Básico | Daño inicial | Intervalo | Alcance / objetivo |
|---|---:|---:|---|---|
| Árbol | 14 por enemigo | 0,70 s | Centro pedido por cursor/dedo; radio 45 más radio propio del enemigo; alcance 300 desde el centro del árbol | Pulso instantáneo de área. Centro + (0, −36) solo ubica el emisor visual; no hay proyectil ni daño en vacío. |
| Guardianes | daño base de cada ficha × 1,08 | intervalo normal × 0,92 | conserva origen, rango y forma de ataque de cada ficha | conserva proyectil, área y efectos existentes; el básico automático del Tejedor afecta como máximo cuatro blancos |

El ajuste de guardián es deliberadamente moderado: no multiplica por tres el daño de todas las fichas. Antes de equipo y mejoras, Vigía pasa de 19 a 20,52 de daño y de 0,90 a 0,828 s; Tejedor, de 16 a 17,28 y de 1,30 a 1,196 s; Paladín, de 30 a 32,4 y de 1,20 a 1,104 s. El equipo, los efectos por instancia, las mejoras de escuadrón y las evoluciones siguen componiéndose con esos valores mediante las rutas existentes. El básico del árbol recibe la mejora global de daño del árbol, no el equipo o las mejoras particulares de un guardián. Los guardianes que no encuentran blanco o están en retirada conservan la cadencia lista; el timer vuelve a cargarse solo al iniciar un ataque y nunca acumula ráfagas al volver de pausa.

`guardian_basics.mage_max_targets=4` limita solo el básico automático de área del Tejedor. Al impacto, elige hasta cuatro enemigos vivos por distancia al centro del splash y luego por ID estable; conserva radio visual, alcance, daño, cadencia y efectos propios. No limita los poderes manuales ni el área completa del árbol. Los proyectiles adicionales que aporten afinidades siguen siendo un beneficio de build independiente del splash base.

## Objetivos y posiciones

La política `target:tree_command_threat_weighted_v1` usa este orden:

1. Interrumpir preparaciones activas de golpe o curación.
2. Atender enemigos cuyo impacto estimado llegue dentro de 3 s.
3. Elegir otros objetivos dentro del alcance, favoreciendo corredores rápidos, apoyos y enemigos resistentes; dar un pequeño bono a remates.

Los objetivos urgentes pueden romper el foco breve de 1,35 s. Para objetivos normales, se penaliza 14 puntos elegir un blanco ya atendido por otro guardián. Tejedor favorece grupos dentro de su área; Paladín favorece amenazas interiores y grupos que entren en su cono. La decisión siempre respeta el rango físico: el Paladín usa su origen real y 105 unidades de alcance, más el radio del enemigo al comprobar contacto. Los guardianes no persiguen y no salen de sus anclas.

La formación `tree_guardian_ring_v1` usa centro (450, 350), radio base 132 y comienzo angular −60°. El radio aumenta solo si la plantilla requiere más espacio para sostener al menos 196 unidades entre anclas vecinas: con 2–3 guardianes se mantiene en 132; con plantillas mayores, se calcula desde esa separación mínima. La selección directa de muñeco sigue usando el orden de `roster_instances` y los anclajes de `_slot_position(slot)`.

## Progresión y guardado

No se cambia el esquema de saves ni la identidad de las fichas. `RunProgression` sigue usando claves `upgrade_id|roster_instance_id`; el snapshot de equipo y afinidades sigue indexado por ID de guardián. La carga de combate incluye `combat_profile_id`, roster, equipo, `item_loadouts` y afinidades; el recibo incluye el estado de progresión, contadores del básico del árbol y ataques/daño útil de básicos por ID de guardián. Este perfil desactiva los add-ons de árbol y fija un loadout de combate vacío incluso si un save anterior los reporta; esa preferencia del perfil no elimina compras ni modifica el save. Selección, retícula y timers de básicos son estado de combate, no progreso permanente.

Amparo de rechazo conserva su carga, cono ampliado y empuje cuando el Paladín resuelve su básico autónomo. La carga solo se consume en un ataque válido. El efecto visual del tajo expone `half_angle` y `ward_rebuff` para mantener legible la evolución.

## Archivos de esta implementación

- [`scripts/battle.gd`](../scripts/battle.gd): perfil opt-in, APIs, timers separados, básicos guardianes concurrentes, selección aislada, retícula del árbol, selección de objetivos, evento/contadores y guardado del perfil en la carga de combate.
- [`data/tree_command_20.json`](../data/tree_command_20.json): cifras, formación y política de objetivos del perfil 20.
- [`tests/iteration_20_combat.gd`](../tests/iteration_20_combat.gd): contrato de apuntado, básicos concurrentes, rango físico, amenazas prioritarias, equipo/mejoras/evolución, recibo y pausas.
- [`data/scenarios/iteration_20_horde.json`](../data/scenarios/iteration_20_horde.json): escala opcional de horda 20, sin cambiar el calendario histórico 16.
- [`tests/iteration_20_horde.gd`](../tests/iteration_20_horde.gd) y [`tests/iteration_20_pressure_probe.gd`](../tests/iteration_20_pressure_probe.gd): director, cola, límites por capítulo y comparación AFK/aim-circle.

La configuración de la horda de la iteración 16 queda intacta. La horda20 conserva los IDs de capítulos `approach`, `crossing` y `root_guardian`, sus premios `ward`/`spark` y la opción de recompensa del segundo capítulo. Programa 42/54/66 enemigos por capítulo (162 en total, jefe incluido), con topes simultáneos 18/25/40. Las tandas de 14–18 llegan con pausas deliberadas; los avisos señalan apoyos, brutos, élites y jefe. El jefe queda al segundo 172, después de las llegadas programadas. Si un burst no cabe en la cola de 40, se conserva entero y espera; no se parte ni se descartan enemigos comunes. La cola deja contadores de pico, diferimientos, supresiones, descartes y mayor espera. No se aumentan HP ni se agregan especies.

La integración de la configuración de Main y la presentación/input de HUD y vista pertenecen al cambio concurrente de UI; este documento fija la API que consumen.

## Verificación y límites

Las suites pasan con **115/115 checks de combate** y **52/52 checks del director**. El probe final de 12 corridas está resumido en [`PRESION_20.md`](PRESION_20.md). Mide extremos deterministas —básicos automáticos sin intervención frente a un centro de área idealizado— y no representa una partida humana. Los resultados tras limitar el splash automático del Tejedor se reportan allí; no se infiere diversión ni balance humano de esta comparación.

La entrada del perfil también cubre los bordes de gesto que podían dejar un disparo sostenido: un `mouse-up` sin pulsación previa no apunta ni dispara, y la pérdida de foco de ventana o la pausa de aplicación limpia pulsación, arrastre y `manual_firing`. En portrait, Q/E, tap y swipe dejan visible el retrato elegido dentro del roster estrecho; el swipe cambia un solo guardián al soltar y nunca gasta poderes. Estas rutas se comprobaron con eventos inyectados en `tests/iteration_20_hud.gd` (60/60), no en un teléfono físico.

La simulación valida reglas y presión del director con semillas acotadas; no demuestra diversión, accesibilidad del círculo ni equilibrio para toda persona. La oportunidad real de apuntar, la claridad de amenazas y la convivencia del daño automático con los poderes necesitan partida humana con la UI integrada. No se alteraron HP para subir la presión ni se tocaron los datos del capítulo 16.
