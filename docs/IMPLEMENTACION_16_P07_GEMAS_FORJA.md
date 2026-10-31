# Implementación 16 — gemas y forja

Fecha: 30/10/2026. Estado: módulo de reglas y datos implementado; la integración de refugio/resultado se coordina por separado. Esta entrega cubre gemas y forja P07.1–P07.3; no implementa el árbol permanente P07.4 ni modifica Battle/Main.

## Modelo y compatibilidad

`scripts/forge16.gd` opera sobre un `ItemInventory` temporal. No lee ni escribe archivos. La integración debe guardar en una sola copia de `ExpeditionStore.data` el `model.export_state()` y el cambio de luz devuelto por la operación, usando el `_commit` existente. Si el guardado falla, descarta ese modelo temporal.

El estado P07 se agrega dentro de `items` sin subir el schema de ItemInventory:

```text
gems: Array[GemInstance]
gem_sockets: {archer: instance_id | "", mage: instance_id | "", sentinel: instance_id | ""}
```

Una `GemInstance` tiene `instance_id`, `definition_id`, `rank` (I–III), `acquired_run_id` y `version`. Las transacciones usan `items.transactions`; los reclamos de recompensa usan `items.claimed_rewards` con el prefijo `gem_reward:`. El estado P06 sin estas claves se interpreta como inventario vacío de gemas. Las lecturas y previews no escriben ni normalizan el archivo; las claves aparecen al confirmar una operación.

## Datos y reglas

- `data/gems.json` define tres familias propias: Filo (daño básico), Raíz (duración de raíz al impactar) y Savia (resistencia máxima del árbol). Cada familia tiene efectos explícitos en rangos I, II y III. El formato de Filo y Raíz coincide con modificadores de equipo que Battle ya consume; hay que agregar los efectos de gemas a ese resolver. Savia requiere además que Battle lea su aumento al preparar la vida máxima del árbol.
- `data/forge_recipes.json` define una fusión 3:1 de tres IDs distintos, misma definición y mismo rango. Se rechazan gemas engastadas, mezclas y rango III. La fusión no cuesta luz.
- Hay un engaste inicial por guardián. Cambiar o retirar una gema conserva todas las instancias; la nueva ocupa el slot y la anterior vuelve a quedar suelta.
- Mejorar aumenta un nivel separado del rango del objeto, hasta +3. Cada nivel sube de forma fija el valor de su efecto principal: costes 5, 8 y 12 de luz. Los objetos legados y efectos no soportados se rechazan.
- Reforjar cuesta 6 de luz y cambia un único atributo secundario por una de dos alternativas visibles. Conserva definición, slot, afinidad, rango y los demás atributos. Una pieza sin afijo secundario no se puede reforjar.
- Los valores de mejora y reforja son hipótesis iniciales de balance; requieren evaluación jugando.

El primer resultado concede tres gemas Filo de rango I bajo el claim estable `starter-gems`, tanto en victoria como en derrota. `grant_gems` permite acreditar ese premio exactamente una vez. No se agregan drops posteriores ni probabilidades.

## API pública

```gdscript
var forge = Forge16.new(gems_data, forge_recipes_data)

forge.grant_gems(inventory, reward_id, run_id, entries, transaction_id)
forge.list_gems(inventory)
forge.build_gem_snapshot(inventory)
forge.apply_upgrades_to_snapshot(item_snapshot)

forge.preview_fusion(inventory, gem_ids, transaction_id = "")
forge.fuse_gems(inventory, gem_ids, transaction_id)
forge.preview_socket(inventory, hero_id, gem_id)
forge.socket_gem(inventory, hero_id, gem_id, transaction_id)
forge.preview_unsocket(inventory, hero_id)
forge.unsocket_gem(inventory, hero_id, transaction_id)

forge.preview_upgrade(inventory, item_id, light_balance)
forge.upgrade_item(inventory, item_id, light_balance, transaction_id)
forge.preview_reforge(inventory, item_id, affix_index, light_balance, option_id = "")
forge.reforge_item(inventory, item_id, affix_index, option_id, light_balance, transaction_id)
```

Previews son de solo lectura. Las mejoras y reforjas incluyen `cost_light`, `light_delta`, los atributos antes/después y `resulting_instance`. En `preview_reforge` sin `option_id`, `options` contiene las dos elecciones válidas; al pasar un `option_id`, se incluye la instancia final prevista. Los commits registran su recibo por `transaction_id`; el mismo pedido devuelve `duplicate: true`, `changed: false`, y reutilizar un ID para otro pedido se rechaza. Los métodos devuelven `light_delta` negativo para una compra; la capa de persistencia debe aplicarlo en el mismo `_commit` que guarda el inventario.

Ejemplo de premio inicial:

```gdscript
var result: Dictionary = forge.grant_gems(
    inventory,
    "starter-gems",
    run_id,
    [
        {"definition_id": "gema_filo", "rank": 1},
        {"definition_id": "gema_filo", "rank": 1},
        {"definition_id": "gema_filo", "rank": 1}
    ],
    "milestone:starter-gems"
)
```

El claim depende de `reward_id` y contenido, no del `run_id`, para que otro resultado no vuelva a otorgar el paquete. Los IDs resultantes son `reward_gem:starter-gems:0..2`.

`build_gem_snapshot` entrega `{gem_loadouts, gem_definitions}` por `hero_id`, con `{instance, definition, effect}` o `{}` si el slot está vacío. Los efectos son `basic.damage +N` (Filo), `basic.root_on_hit = {duration_s: N}` (Raíz), y `tree.max_hp +N` (Savia).

`apply_upgrades_to_snapshot` devuelve una copia independiente del snapshot de inventario y reemplaza el efecto principal de las piezas con su valor mejorado. ExpeditionStore debe llamarlo después de `ItemInventory.build_run_snapshot`; Battle consume esa copia por el camino existente de `item_loadouts`. La definición del catálogo y el inventario persistido quedan intactos.

## Verificación

Ejecutar con Godot 4.7.2:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/iteration_16_forge.gd
```

La suite cubre 61 comprobaciones: lectura de P06 sin claves nuevas, copia y preview inmutables, premio único, fusión y rangos, slots, snapshot, efectos de gema y mejora en el snapshot, coste/techo de mejora, vista previa de reforja, invariantes de la pieza, IDs idempotentes, saldo insuficiente, estado corrupto y rechazo atómico al importar el candidato. El rechazo de importación simula el límite de commit del modelo; el integrador debe verificar además el fallo real de `_commit` del ExpeditionStore.

