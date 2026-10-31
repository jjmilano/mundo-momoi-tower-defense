# Iteración 16C — equipo y afinidades en combate

Fecha: 30/10/2026. Estado: integración local y verificación focal. No publicada.

## Qué quedó conectado

`Battle.setup(config)` consume la foto congelada que entrega `ItemInventory.build_run_snapshot(roster)`:

- `item_loadouts`, indexado por `roster_instance_id`, con instancia y definición para los slots `weapon` y `bond`.
- `item_definitions`, catálogo incluido como respaldo si una definición no viene anidada en el slot.
- `affinity_modifiers`, con conteos, umbrales 2/4 y efectos ya resueltos sobre el roster desplegado.

Battle hace una copia profunda de las tres keys y expone los resultados necesarios en `get_status()`: `affinity_modifiers`, `equipment_effects` por guardián y `affinity_barrier_cooldown_remaining`. El registro de combate preserva la foto en `loadout`; el resultado expone `item_loadouts`, `affinity_modifiers` y `equipment_effects`. Battle no recalcula conteos ni muta instancias o definiciones.

Los efectos de equipo aceptan `{target, stat, operation, value[, ability_id, hero_id]}`. Los básicos admiten `damage`, `interval_s`, `range` y `splash_radius`; las habilidades filtran por `ability_id` y admiten `radius`/`duration`; `tree.barrier` se suma a las barreras del árbol. Se procesan también los efectos de afijos presentes en la instancia. Los presets históricos `balanced`, `swift` y `focus` sobreviven a la migración y no se aplican dos veces junto al mapa legacy neutral.

`RunProgression` sigue siendo la autoridad de XP, cartas y efectos temporales. El equipo persistente se resuelve desde la foto de objetos, sin copiar sus efectos a las mejoras temporales.

## Comportamiento de las afinidades

| Afinidad | 2 piezas | 4 piezas |
|---|---|---|
| Senda | Los proyectiles básicos atraviesan un blanco adicional. | Cada tercer básico lanza una rama lateral de 40% de daño. |
| Raíz | El impacto básico aplica raíz y ralentización durante 0,6 s. | Al morir un enemigo enraizado, la raíz alcanza a un enemigo cercano durante 0,6 s; afecta como máximo a uno y no se encadena. |
| Amparo | El básico del Paladín puede interrumpir preparaciones enemigas. | Cada interrupción confirmada concede 18 de barrera al árbol durante 4 s; se activa como máximo cada 12 s. |

Los efectos se aplican según la foto de todo el roster; cambiar el guardián activo no apaga un umbral. Amparo 2 filtra por `hero_id: sentinel`. Las barreras del árbol también suman los efectos `tree.barrier` del equipo. En el vínculo Amparo de +12, la barrera del umbral 4 llega a 30 puntos.

Las piezas aplican sus efectos al guardián o habilidad correspondiente: daño/rango básico; radio del básico o de Descarga; duración de Tiro penetrante, Raíces y Amparo; y barrera del árbol. En el Paladín, `basic.splash_radius` abre su cono de impacto; el preview reproduce el mismo ángulo. En proyectiles con radio básico, el preview dibuja el área en el punto de impacto.

## Reglas manuales para una pasada de juego

1. Preparar cuatro piezas Senda entre los guardianes desplegados. Apuntar a dos enemigos pequeños alineados: un mismo proyectil debe dañar a los dos; verificar una rama lateral al tercer básico.
2. Preparar cuatro piezas Raíz. Confirmar el control de 0,6 s en el primer impacto, matar ese enemigo y verificar que sólo el enemigo cercano más próximo recibe la raíz. La baja del enemigo propagado no debe iniciar otra cadena.
3. Preparar cuatro piezas Amparo. Con un enemigo anunciando ataque, golpear primero con Vigía: no debe interrumpirlo. Cambiar al Paladín y golpearlo durante la preparación: debe interrumpir y mostrar la barrera del árbol. Con el vínculo Amparo equipado, el umbral debe mostrar 30 puntos; la barrera dura 4 s y vuelve a estar disponible a los 12 s.
4. Comparar las piezas por héroe: +2 al daño básico de Senda, +12 al rango del vínculo Senda, radios de Raíz y duraciones de Amparo. Verificar que el preview y el impacto usen el mismo radio/alcance.
5. Cargar un preset histórico `swift` o `focus`: sus multiplicadores deben conservarse desde la instancia migrada y el mapa legacy neutro no debe duplicarlos.
6. En el piloto completo, una partida sólo termina por árbol destruido o jefe derrotado; alcanzar 180 s con el jefe vivo no concede victoria. Los capítulos siguen sin limpieza obligatoria. Los contratos de resultado y recompensa están documentados en [`IMPLEMENTACION_16_COMBATE.md`](IMPLEMENTACION_16_COMBATE.md).

## Verificación guardada

Godot 4.7.2, ejecución headless local:

- `tests/iteration_16_equipment_combat.gd`: **39/39** checks; snapshot real, estadísticas por héroe, penetración y rama, raíces, interrupción acotada a Paladín, barrera y migración legacy. Log: [`runtime-equipo-afinidades.log`](../evidence/iteracion-16/runtime-equipo-afinidades.log).
- `tests/iteration_16_combat_runtime.gd`: **41/41** checks; escenario, apuntado, continuidad de capítulos, derrota por árbol y victoria al derrotar jefe. Log: [`runtime-combate-16c.log`](../evidence/iteracion-16/runtime-combate-16c.log).
- `tests/iteration_16_item_inventory.gd`: **44/44** checks; estructura del snapshot, afinidades, transacciones, migración y ventas. Log: [`runtime-inventario-16c.log`](../evidence/iteracion-16/runtime-inventario-16c.log).

La prueba automática no reemplaza la pasada manual descrita arriba. No se exportó ni publicó esta iteración.
