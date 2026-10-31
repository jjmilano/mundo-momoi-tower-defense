# Plan 16 — P06: catálogo, inventario y flujo de equipo

## Alcance

Este corte añade el catálogo inicial, un modelo de inventario en memoria y su integración con el refugio. `ItemInventory` no abre archivos ni guarda progreso. `ExpeditionStore` carga `data/items16.json` y conserva la autoridad sobre `light`, historial, commits y la persistencia del estado exportado.

El catálogo contiene 12 definiciones: cuatro por afinidad; slots `weapon` y `bond`; compatibilidad explícita por guardián; rareza, rango base, efecto, fuente, icono simbólico y valor de venta. Los tres nombres de escuela y los valores son propuestas de implementación, no contenido de arte aprobado. Los iconos `gear:*` son identificadores para UI y todavía no apuntan a assets raster.

## Estado e instancias

El estado exportado es una copia profunda con esta forma:

```json
{
  "version": 1,
  "inventory": [
    {
      "instance_id": "reward:run-42:0",
      "definition_id": "senda_weapon_archer",
      "rank": 1,
      "affixes": [],
      "acquired_run_id": "run-42",
      "version": 1
    }
  ],
  "equipment": {
    "archer": {"weapon": "reward:run-42:0", "bond": ""},
    "mage": {"weapon": "", "bond": ""},
    "sentinel": {"weapon": "", "bond": ""}
  },
  "claimed_rewards": {},
  "transactions": {}
}
```

Sin segundo argumento, el constructor crea un perfil nuevo con un arma starter visible para cada guardián y los vínculos vacíos. Para una migración, pasar `{}` o llamar `create_empty_state()` evita esos starters. `import_legacy_equipment(equipment_by_hero, owned_presets, source_id)` convierte las alternativas poseídas de balanced/swift/focus para cada guardián, equipa el preset exacto por guardián y registra un recibo. Los IDs quedan estables como `legacy:<hero>:<preset>`; no se pueden vender. La definición conserva explícitamente los multiplicadores antiguos de daño e intervalo.

No pasar `lab_profile` a esta conversión. El plan P06 ordena migrar el estado de expedición sin mezclar la configuración de entrenamiento.

## API

- `export_state()` devuelve una copia profunda. Mutar la copia no cambia el modelo.
- `import_state(source)` reemplaza el estado sólo después de validar catálogo, instancias, slots, equipo y recibos completos. Acepta el esquema anterior de inventario `version: 0`, incorporando recibos vacíos; rechaza esquema futuro/corrupto sin alterar el estado actual.
- `merge_state(source)` combina por ID estable. Repetir la misma fusión no duplica piezas; un ID, equipo o recibo en conflicto cancela la operación sin cambios.
- `add_loot(reward_id, {"run_id": ..., "items": [...]})` reclama una recompensa una sola vez. Cada entrada lleva `definition_id`, y puede declarar `rank` y `affixes`; los IDs de instancias se derivan de recompensa e índice. Un reclamo sin piezas usa `items: []`. Repetir el mismo ID y contenido devuelve el resultado previo; reusar el ID con otro contenido se rechaza. Un duplicado de definición es una instancia aparte; su conversión a luz la decide `ExpeditionStore`.
- `equip(hero_id, slot_id, instance_id, transaction_id)` exige propiedad, slot y compatibilidad. Una instancia no puede ocupar dos slots. Los recibos enlazan cada ID de transacción a una huella del pedido.
- `unequip(hero_id, slot_id, transaction_id)` conserva la instancia en el inventario.
- `compare(hero_id, slot_id, instance_id, deployed_hero_ids)` devuelve actual, propuesta, efectos antes/después, diferencia aditiva y afinidades antes/después; no cambia el estado.
- `sell(instance_id, transaction_id)` rechaza objetos equipados y legado. Devuelve `sale_value`, `light_delta` y `proceeds`; no modifica `light`.
- `resolve_affinities(deployed_hero_ids)` cuenta piezas de los slots de todos los guardianes desplegados y activa los umbrales 2/4.
- `build_run_snapshot(roster)` devuelve exactamente `item_loadouts`, `item_definitions` y `affinity_modifiers`. Los loadouts se indexan por `roster_instance_id`; cada slot trae copias de `instance` y `definition`. El snapshot es independiente de cambios posteriores en el refugio.

Los efectos usan `{target, stat, operation, value}` y pueden añadir `ability_id` o `hero_id`. `value` admite números, booleanos o parámetros estructurados. Los umbrales de Senda, Raíz y Amparo son conductuales; las operaciones de combate consumen la lista resuelta que trae el snapshot. Los valores iniciales sirven para cablear y requieren balance de combate.

## Comprobaciones focalizadas

`tests/iteration_16_item_inventory.gd` cubre catálogo, starters y slots visibles, compatibilidad, comparación, snapshot de 2 guardianes, umbrales 2/4, recompensas repetidas y vacías, venta idempotente, legado balanced/swift/focus, importación/fusión, rechazo de payload corrupto/futuro y ausencia de mutación ante conflictos.

Invocación del módulo en Godot 4:

```powershell
& 'C:\Users\jjmil\AppData\Local\CodexTools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/iteration_16_item_inventory.gd
```

La batería del modelo valida reglas en memoria. `tests/iteration_16_flow_migration.tscn` complementa esa cobertura con migración a schema 3, guardado atómico de equipamiento/venta, snapshot para Battle, construcción de la armería y un flujo de dos partidas: obtener una pieza, equiparla, recargar el save y verificarla en el snapshot siguiente. Estas pruebas no certifican balance ni diversión con personas.
