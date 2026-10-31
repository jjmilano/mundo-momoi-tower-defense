extends SceneTree

const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

var checks: int = 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _run() -> void:
	var catalog_value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	_check(catalog_value is Dictionary, "el catálogo JSON se puede leer")
	if not catalog_value is Dictionary:
		quit(1)
		return
	var catalog: Dictionary = catalog_value
	_check((catalog.get("definitions", []) as Array).size() == 12 and (catalog.get("families", []) as Array).size() == 3, "el catálogo define 12 piezas y tres afinidades")

	_test_starters_and_defensive_copy(catalog)
	_test_rewards_equipment_affinities_and_sales(catalog)
	_test_import_migration_and_corruption(catalog)
	_test_legacy_conversion(catalog)

	if failures.is_empty():
		print("RESULT | PASS | %d focused checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_starters_and_defensive_copy(catalog: Dictionary) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	_check(bool(inventory.catalog_valid), "el módulo acepta el catálogo validado")
	_check((inventory.state["inventory"] as Array).size() == 3, "un usuario nuevo recibe una arma starter por guardián")
	_check(str(inventory.state["equipment"]["archer"]["weapon"]) == "starter:archer:weapon" and str(inventory.state["equipment"]["mage"]["weapon"]) == "starter:mage:weapon" and str(inventory.state["equipment"]["sentinel"]["weapon"]) == "starter:sentinel:weapon", "los starters quedan equipados en el héroe compatible")
	_check(str(inventory.state["equipment"]["archer"]["bond"]).is_empty() and str(inventory.state["equipment"]["mage"]["bond"]).is_empty() and str(inventory.state["equipment"]["sentinel"]["bond"]).is_empty(), "los tres slots de vínculo existen y parten vacíos")
	var exported: Dictionary = inventory.export_state()
	exported["inventory"][0]["rank"] = 3
	_check(int(inventory.state["inventory"][0]["rank"]) == 1, "export_state devuelve una copia profunda")
	var empty_inventory: Variant = ItemInventoryScript.new(catalog, {})
	_check((empty_inventory.export_state()["inventory"] as Array).is_empty(), "un estado vacío explícito no agrega starters durante una migración")


func _test_rewards_equipment_affinities_and_sales(catalog: Dictionary) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var loot: Dictionary = {
		"run_id": "run-synergy",
		"items": [
			{"definition_id": "senda_bond_all"},
			{"definition_id": "senda_bond_all"},
			{"definition_id": "senda_weapon_mage"}
		]
	}
	var reward: Dictionary = inventory.add_loot("reward-family-build", loot)
	_check(bool(reward.get("accepted", false)) and (inventory.state["inventory"] as Array).size() == 6, "un botín genera instancias distintas, incluso con definiciones repetidas")
	var after_reward: Dictionary = inventory.export_state()
	var reward_again: Dictionary = inventory.add_loot("reward-family-build", loot)
	_check(bool(reward_again.get("already_claimed", false)) and not bool(reward_again.get("changed", true)) and inventory.export_state() == after_reward, "reclamar la misma recompensa dos veces es idempotente")
	var changed_payload: Dictionary = inventory.add_loot("reward-family-build", {"run_id": "run-synergy", "items": []})
	_check(not bool(changed_payload.get("accepted", false)) and inventory.export_state() == after_reward, "un reward_id no se puede reutilizar con otro contenido")
	var empty_reward: Dictionary = inventory.add_loot("reward-empty", {"run_id": "run-empty", "items": []})
	var empty_reward_again: Dictionary = inventory.add_loot("reward-empty", {"run_id": "run-empty", "items": []})
	_check(bool(empty_reward.get("accepted", false)) and bool(empty_reward_again.get("already_claimed", false)) and (inventory.state["inventory"] as Array).size() == 6, "un reclamo sin piezas registra recibo sin inventar objetos")

	var wrong_hero: Dictionary = inventory.equip("archer", "weapon", "reward:reward-family-build:2", "equip-wrong-hero")
	_check(not bool(wrong_hero.get("accepted", false)) and str(wrong_hero.get("reason", "")) == "incompatible_hero", "equipar valida compatibilidad de guardián")
	var equip_archer: Dictionary = inventory.equip("archer", "bond", "reward:reward-family-build:0", "equip-archer-bond")
	var equip_mage_bond: Dictionary = inventory.equip("mage", "bond", "reward:reward-family-build:1", "equip-mage-bond")
	var equip_mage_weapon: Dictionary = inventory.equip("mage", "weapon", "reward:reward-family-build:2", "equip-mage-weapon")
	_check(bool(equip_archer.get("accepted", false)) and bool(equip_mage_bond.get("accepted", false)) and bool(equip_mage_weapon.get("accepted", false)), "equipar valida slots compatibles y acepta tres transacciones")
	var replay_equip: Dictionary = inventory.equip("mage", "weapon", "reward:reward-family-build:2", "equip-mage-weapon")
	_check(bool(replay_equip.get("duplicate", false)) and not bool(replay_equip.get("changed", true)), "reintentar una transacción de equipamiento devuelve su recibo")
	var conflicting_transaction: Dictionary = inventory.equip("archer", "weapon", "starter:archer:weapon", "equip-mage-weapon")
	_check(not bool(conflicting_transaction.get("accepted", false)) and str(conflicting_transaction.get("reason", "")) == "transaction_conflict", "el ID de transacción no se reutiliza para otra operación")

	var two_hero_roster: Array[Dictionary] = [
		{"roster_instance_id": "roster-archer", "definition_id": "archer"},
		{"roster_instance_id": "roster-mage", "definition_id": "mage"}
	]
	var snapshot: Dictionary = inventory.build_run_snapshot(two_hero_roster)
	var affinity: Dictionary = snapshot.get("affinity_modifiers", {})
	_check(snapshot.keys().size() == 3 and snapshot.has("item_loadouts") and snapshot.has("item_definitions") and snapshot.has("affinity_modifiers"), "el snapshot entrega sólo los tres contratos de combate acordados")
	_check((snapshot["item_loadouts"] as Dictionary).has("roster-archer") and (snapshot["item_loadouts"] as Dictionary).has("roster-mage"), "los loadouts se indexan por roster_instance_id")
	_check(int(affinity.get("counts", {}).get("senda", -1)) == 4 and affinity.get("tiers", {}).get("senda", []) == [2, 4], "la afinidad cuenta las cuatro piezas de ambos guardianes desplegados")
	_check((affinity.get("effects", []) as Array).size() == 2 and str(affinity["effects"][0].get("effect", {}).get("stat", "")) == "pierce_targets", "los umbrales 2/4 entregan sus efectos resueltos")
	_check(int(affinity.get("counts", {}).get("amparo", -1)) == 0, "el snapshot no cuenta equipo de un guardián fuera del roster desplegado")
	var archer_loadout: Dictionary = snapshot["item_loadouts"]["roster-archer"]
	_check(str(archer_loadout["bond"]["instance"]["instance_id"]) == "reward:reward-family-build:0" and str(archer_loadout["bond"]["definition"]["id"]) == "senda_bond_all", "cada slot del snapshot contiene instancia y definición inmutables")

	var comparison: Dictionary = inventory.compare("mage", "weapon", "starter:mage:weapon", ["archer", "mage"])
	_check(bool(comparison.get("accepted", false)) and comparison.get("summary", {}).get("current_name", "") == "Báculo de Senda" and comparison.get("summary", {}).get("candidate_name", "") == "Báculo de Raíz", "compare presenta el equipo actual y la pieza propuesta")
	var before_compare: Dictionary = inventory.export_state()
	inventory.compare("mage", "weapon", "starter:mage:weapon", ["archer", "mage"])
	_check(inventory.export_state() == before_compare, "compare no escribe ni muta el estado")

	var equipped_sale: Dictionary = inventory.sell("reward:reward-family-build:0", "sell-equipped")
	_check(not bool(equipped_sale.get("accepted", false)) and str(equipped_sale.get("reason", "")) == "item_equipped", "no se vende el vínculo equipado")
	var unequip: Dictionary = inventory.unequip("archer", "bond", "unequip-archer-bond")
	var sale: Dictionary = inventory.sell("reward:reward-family-build:0", "sell-archer-bond")
	var sale_replay: Dictionary = inventory.sell("reward:reward-family-build:0", "sell-archer-bond")
	_check(bool(unequip.get("accepted", false)) and bool(sale.get("accepted", false)) and int(sale.get("light_delta", -1)) == 3, "vender devuelve el cambio de luz sin modificar el saldo")
	_check(bool(sale_replay.get("duplicate", false)) and not bool(sale_replay.get("changed", true)) and inventory.get_instance("reward:reward-family-build:0").is_empty(), "reintentar venta no vuelve a borrar ni acreditar la instancia")


func _test_import_migration_and_corruption(catalog: Dictionary) -> void:
	var source: Variant = ItemInventoryScript.new(catalog)
	var payload: Dictionary = source.export_state()
	var imported: Variant = ItemInventoryScript.new(catalog, {})
	var first_import: Dictionary = imported.import_state(payload)
	var repeated_import: Dictionary = imported.import_state(payload)
	_check(bool(first_import.get("accepted", false)) and bool(first_import.get("changed", false)), "import_state adopta un estado íntegro de forma atómica")
	_check(bool(repeated_import.get("accepted", false)) and not bool(repeated_import.get("changed", true)) and imported.export_state() == payload, "reimportar la misma foto no duplica ni altera datos")

	var schema_zero: Dictionary = payload.duplicate(true)
	schema_zero["version"] = 0
	schema_zero.erase("claimed_rewards")
	schema_zero.erase("transactions")
	var migrated: Variant = ItemInventoryScript.new(catalog, {})
	var migration_result: Dictionary = migrated.import_state(schema_zero)
	var migration_repeat: Dictionary = migrated.import_state(schema_zero)
	_check(bool(migration_result.get("accepted", false)) and bool(migration_result.get("migrated", false)), "la migración v0 agrega recibos vacíos y conserva las piezas")
	_check(bool(migration_repeat.get("accepted", false)) and not bool(migration_repeat.get("changed", true)) and migrated.export_state()["inventory"] == schema_zero["inventory"], "repetir la migración no altera ni duplica instancias")

	var before_corruption: Dictionary = imported.export_state()
	var corrupt: Dictionary = before_corruption.duplicate(true)
	corrupt["inventory"].append(corrupt["inventory"][0].duplicate(true))
	var corrupt_result: Dictionary = imported.import_state(corrupt)
	_check(not bool(corrupt_result.get("accepted", false)) and imported.export_state() == before_corruption, "un inventario corrupto se rechaza sin reemplazar el estado anterior")
	var future: Dictionary = before_corruption.duplicate(true)
	future["version"] = 99
	var future_result: Dictionary = imported.import_state(future)
	_check(not bool(future_result.get("accepted", false)) and str(future_result.get("reason", "")) == "future_version" and imported.export_state() == before_corruption, "una versión futura se rechaza intacta")

	var merge_result: Dictionary = imported.merge_state(before_corruption)
	_check(bool(merge_result.get("accepted", false)) and not bool(merge_result.get("changed", true)), "fusionar un estado ya incorporado es idempotente")
	var conflicting: Dictionary = before_corruption.duplicate(true)
	conflicting["inventory"][0]["rank"] = 2
	var before_conflict: Dictionary = imported.export_state()
	var conflict_result: Dictionary = imported.merge_state(conflicting)
	_check(not bool(conflict_result.get("accepted", false)) and imported.export_state() == before_conflict, "una fusión con ID conflictivo no muta el inventario")


func _test_legacy_conversion(catalog: Dictionary) -> void:
	var legacy: Variant = ItemInventoryScript.new(catalog, {})
	var old_equipment: Dictionary = {"archer": "swift", "mage": "focus", "sentinel": "balanced"}
	var old_equipment_copy: Dictionary = old_equipment.duplicate(true)
	var owned_presets: Array[String] = ["balanced", "swift", "focus"]
	var result: Dictionary = legacy.import_legacy_equipment(old_equipment, owned_presets, "expedition-v1")
	_check(bool(result.get("accepted", false)) and bool(result.get("migrated", false)) and (legacy.state["inventory"] as Array).size() == 9, "la migración convierte las alternativas poseídas por cada guardián")
	_check(legacy.state["equipment"] == {"archer": {"weapon": "legacy:archer:swift", "bond": ""}, "mage": {"weapon": "legacy:mage:focus", "bond": ""}, "sentinel": {"weapon": "legacy:sentinel:balanced", "bond": ""}}, "la migración conserva exactamente el preset equipado por héroe")
	_check(old_equipment == old_equipment_copy, "la conversión no modifica el perfil de origen")
	var swift_definition: Dictionary = legacy.get_definition("legacy:swift")
	_check(is_equal_approx(float(swift_definition["effect"]["value"]["damage_multiplier"]), 0.8) and is_equal_approx(float(swift_definition["effect"]["value"]["interval_multiplier"]), 0.8), "el objeto swift preserva los dos multiplicadores históricos")
	var before_repeat: Dictionary = legacy.export_state()
	var repeated: Dictionary = legacy.import_legacy_equipment(old_equipment, ["focus", "swift", "balanced"], "expedition-v1")
	_check(bool(repeated.get("duplicate", false)) and legacy.export_state() == before_repeat, "la migración legacy repetida devuelve el recibo sin duplicar")
	var invalid: Dictionary = legacy.import_legacy_equipment({"archer": "swift", "mage": "unknown", "sentinel": "balanced"}, owned_presets, "bad-source")
	_check(not bool(invalid.get("accepted", false)) and legacy.export_state() == before_repeat, "un perfil legacy inválido no deja piezas parciales")
	var legacy_sale: Dictionary = legacy.sell("legacy:archer:swift", "sell-legacy")
	_check(not bool(legacy_sale.get("accepted", false)) and str(legacy_sale.get("reason", "")) == "item_equipped", "una pieza legacy equipada conserva su estado")
	legacy.unequip("archer", "weapon", "unequip-legacy")
	var legacy_sale_after_unequip: Dictionary = legacy.sell("legacy:archer:swift", "sell-legacy-after-unequip")
	_check(not bool(legacy_sale_after_unequip.get("accepted", false)) and str(legacy_sale_after_unequip.get("reason", "")) == "item_not_sellable", "las alternativas legacy no se pueden vender aunque se retiren")
	var snapshot: Dictionary = legacy.build_run_snapshot([{"roster_instance_id": "legacy-mage", "definition_id": "mage"}])
	_check((snapshot.get("item_definitions", {}) as Dictionary).has("legacy:focus"), "el snapshot de combate incluye la definición legacy equipada")
