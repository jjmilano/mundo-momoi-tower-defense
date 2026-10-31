extends SceneTree

const ItemInventoryScript = preload("res://scripts/item_inventory.gd")
const Forge16Script = preload("res://scripts/forge16.gd")

var checks: int = 0
var failures: Array[String] = []


class RejectingInventory extends RefCounted:
	var catalog_valid: bool = true
	var snapshot: Dictionary = {}
	var definitions: Dictionary = {}

	func _init(source: Dictionary, item_catalog: Dictionary) -> void:
		snapshot = source.duplicate(true)
		for definition: Variant in item_catalog.get("definitions", []):
			if definition is Dictionary:
				definitions[str(definition.get("id", ""))] = definition.duplicate(true)

	func export_state() -> Dictionary:
		return snapshot.duplicate(true)

	func import_state(_source: Variant) -> Dictionary:
		return {"accepted": false, "reason": "forced_rejection", "changed": false}

	func get_definition(definition_id: String) -> Dictionary:
		return definitions.get(definition_id, {}).duplicate(true)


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
	var item_catalog_value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	var gem_catalog_value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/gems.json"))
	var recipes_value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/forge_recipes.json"))
	_check(item_catalog_value is Dictionary and gem_catalog_value is Dictionary and recipes_value is Dictionary, "los tres catálogos JSON se pueden leer")
	if not item_catalog_value is Dictionary or not gem_catalog_value is Dictionary or not recipes_value is Dictionary:
		quit(1)
		return
	var item_catalog: Dictionary = item_catalog_value
	var forge: Variant = Forge16Script.new(gem_catalog_value, recipes_value)
	_check(bool(forge.catalog_valid), "Forge16 acepta los datos de gemas y recetas")
	_test_legacy_state_is_additive(item_catalog, forge)
	_test_gem_reward_claim(item_catalog, forge)
	_test_fusion_and_receipts(item_catalog, forge)
	_test_gem_slots(item_catalog, forge)
	_test_upgrade(item_catalog, forge)
	_test_reforge(item_catalog, forge)
	_test_rejected_import_rolls_back(item_catalog, forge)
	_test_invalid_extension_is_read_only(item_catalog, forge)
	if failures.is_empty():
		print("RESULT | PASS | %d focused checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _new_inventory(catalog: Dictionary, gem_instances: Array = []) -> Variant:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	if gem_instances.is_empty():
		return inventory
	var state: Dictionary = inventory.export_state()
	state["gems"] = gem_instances.duplicate(true)
	state["gem_sockets"] = {"archer": "", "mage": "", "sentinel": ""}
	var imported: Dictionary = inventory.import_state(state)
	_check(bool(imported.get("accepted", false)), "el fixture de inventario y gemas importa de forma atómica")
	return inventory


func _gem(instance_id: String, definition_id: String = "gema_filo", rank: int = 1) -> Dictionary:
	return {"instance_id": instance_id, "definition_id": definition_id, "rank": rank, "acquired_run_id": "fixture", "version": 1}


func _test_legacy_state_is_additive(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var old_state: Dictionary = inventory.export_state()
	var original_copy: Dictionary = old_state.duplicate(true)
	_check(not old_state.has("gems") and not old_state.has("gem_sockets"), "un save P06 conserva su forma sin campos de gemas")
	var validated: Dictionary = forge.validate_inventory(inventory)
	_check(bool(validated.get("accepted", false)) and inventory.export_state() == original_copy, "validar un save P06 no lo reescribe ni agrega campos al modelo")
	var reopened: Variant = ItemInventoryScript.new(catalog, old_state)
	_check(bool(reopened.catalog_valid) and str(reopened.last_error).is_empty() and reopened.export_state() == original_copy, "importar y exportar el save P06 conserva su contenido exacto")
	var preview: Dictionary = forge.build_gem_snapshot(reopened)
	_check(preview.get("gem_loadouts", {}).size() == 3 and reopened.export_state() == original_copy, "la lectura de ranuras faltantes usa vacíos sin migrar el archivo")


func _test_gem_reward_claim(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var entries: Array[Dictionary] = [
		{"definition_id": "gema_filo", "rank": 1},
		{"definition_id": "gema_filo", "rank": 1},
		{"definition_id": "gema_filo", "rank": 1}
	]
	var first: Dictionary = forge.grant_gems(inventory, "starter-gems", "run-first", entries, "milestone:starter-gems")
	_check(bool(first.get("accepted", false)) and (first.get("granted_gems", []) as Array).size() == 3 and int(first.get("light_delta", -1)) == 0, "el primer resultado puede acreditar tres gemas sin sumar otra moneda")
	var after: Dictionary = inventory.export_state()
	var first_repeat: Dictionary = forge.grant_gems(inventory, "starter-gems", "run-later", entries, "milestone:starter-gems")
	_check(bool(first_repeat.get("duplicate", false)) and inventory.export_state() == after, "repetir el recibo estable en otro resultado no duplica gemas")
	var reopened: Variant = ItemInventoryScript.new(catalog, after)
	_check(bool(reopened.catalog_valid) and reopened.export_state() == after, "cerrar y reabrir conserva el estado extendido y los recibos P07")
	var new_transaction_repeat: Dictionary = forge.grant_gems(inventory, "starter-gems", "run-later", entries, "milestone:starter-gems:retry")
	_check(bool(new_transaction_repeat.get("already_claimed", false)) and inventory.export_state() == after, "el claim protege la recompensa incluso con otro transaction_id")
	var conflict: Dictionary = forge.grant_gems(inventory, "starter-gems", "run-later", [{"definition_id": "gema_raiz", "rank": 1}], "milestone:starter-gems:conflict")
	_check(not bool(conflict.get("accepted", false)) and str(conflict.get("reason", "")) == "reward_conflict" and inventory.export_state() == after, "el mismo reward_id no admite otro contenido")
	var fusion: Dictionary = forge.fuse_gems(inventory, ["reward_gem:starter-gems:0", "reward_gem:starter-gems:1", "reward_gem:starter-gems:2"], "starter-gems:fuse")
	var fused_gems: Array[Dictionary] = forge.list_gems(inventory)
	_check(bool(fusion.get("accepted", false)) and fused_gems.size() == 1 and int(fused_gems[0]["instance"]["rank"]) == 2, "las tres gemas iniciales permiten verificar la fusión 3:1")


func _test_fusion_and_receipts(catalog: Dictionary, forge: Variant) -> void:
	var gems: Array[Dictionary] = [
		_gem("gem-filo-1"), _gem("gem-filo-2"), _gem("gem-filo-3"), _gem("gem-filo-4"),
		_gem("gem-root-1", "gema_raiz"), _gem("gem-filo-rank2", "gema_filo", 2)
	]
	var inventory: Variant = _new_inventory(catalog, gems)
	var before: Dictionary = inventory.export_state()
	var source_copy: Dictionary = before.duplicate(true)
	var too_few: Dictionary = forge.preview_fusion(inventory, ["gem-filo-1", "gem-filo-2"])
	_check(not bool(too_few.get("accepted", false)) and str(too_few.get("reason", "")) == "fusion_requires_three_gems", "la fusión rechaza dos materiales")
	var duplicates: Dictionary = forge.preview_fusion(inventory, ["gem-filo-1", "gem-filo-1", "gem-filo-2"])
	_check(not bool(duplicates.get("accepted", false)) and str(duplicates.get("reason", "")) == "invalid_gem_selection", "la fusión exige tres IDs distintos")
	var mixed_family: Dictionary = forge.preview_fusion(inventory, ["gem-filo-1", "gem-filo-2", "gem-root-1"])
	_check(not bool(mixed_family.get("accepted", false)) and str(mixed_family.get("reason", "")) == "gems_must_match", "la fusión rechaza familias distintas")
	var mixed_rank: Dictionary = forge.preview_fusion(inventory, ["gem-filo-1", "gem-filo-2", "gem-filo-rank2"])
	_check(not bool(mixed_rank.get("accepted", false)) and str(mixed_rank.get("reason", "")) == "gems_must_match", "la fusión rechaza rangos mezclados")
	var preview: Dictionary = forge.preview_fusion(inventory, ["gem-filo-3", "gem-filo-1", "gem-filo-2"], "fusion:test")
	_check(bool(preview.get("accepted", false)) and int(preview.get("cost_light", -1)) == 0 and int(preview.get("resulting_gem", {}).get("instance", {}).get("rank", 0)) == 2, "la vista previa muestra materiales, costo cero y resultado de rango II")
	_check(str(preview.get("resulting_instance_id", "")) == "gem:fusion:test" and inventory.export_state() == before and source_copy == before, "la vista previa es determinista y no altera el estado ni la copia de origen")
	var fused: Dictionary = forge.fuse_gems(inventory, ["gem-filo-3", "gem-filo-1", "gem-filo-2"], "fusion:test")
	_check(bool(fused.get("accepted", false)) and int(fused.get("light_delta", 1)) == 0 and str(fused.get("resulting_instance_id", "")) == str(preview["resulting_instance_id"]), "la transacción consume las mismas tres piezas y crea el resultado previsto")
	var after_fusion: Dictionary = inventory.export_state()
	_check((after_fusion.get("gems", []) as Array).size() == 4 and inventory.get_instance("gem-filo-1").is_empty() and int(inventory.get_instance("starter:archer:weapon").get("rank", 0)) == 1, "la fusión 3:1 elimina sólo materiales y no altera el equipo")
	var replay: Dictionary = forge.fuse_gems(inventory, ["gem-filo-1", "gem-filo-2", "gem-filo-3"], "fusion:test")
	_check(bool(replay.get("duplicate", false)) and not bool(replay.get("changed", true)) and inventory.export_state() == after_fusion, "reintentar la fusión conserva el recibo y no repite el gasto")
	var conflict: Dictionary = forge.fuse_gems(inventory, ["gem-filo-1", "gem-filo-2", "gem-filo-4"], "fusion:test")
	_check(not bool(conflict.get("accepted", false)) and str(conflict.get("reason", "")) == "transaction_conflict" and inventory.export_state() == after_fusion, "el mismo transaction_id no acepta materiales diferentes")
	var at_cap: Variant = _new_inventory(catalog, [_gem("max-1", "gema_filo", 3), _gem("max-2", "gema_filo", 3), _gem("max-3", "gema_filo", 3)])
	var cap_result: Dictionary = forge.preview_fusion(at_cap, ["max-1", "max-2", "max-3"])
	_check(not bool(cap_result.get("accepted", false)) and str(cap_result.get("reason", "")) == "gem_at_max_rank", "el rango máximo III no puede fusionarse")


func _test_gem_slots(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = _new_inventory(catalog, [_gem("socket-gem-1"), _gem("socket-gem-2", "gema_savia"), _gem("socket-gem-3"), _gem("socket-gem-4")])
	var before: Dictionary = inventory.export_state()
	var preview: Dictionary = forge.preview_socket(inventory, "sentinel", "socket-gem-1")
	_check(bool(preview.get("accepted", false)) and str(preview.get("hero_id", "")) == "sentinel" and int(preview.get("cost_light", -1)) == 0, "el tercer guardián tiene un engaste inicial disponible")
	_check(inventory.export_state() == before, "la vista previa del engaste no cambia el estado")
	var socketed: Dictionary = forge.socket_gem(inventory, "sentinel", "socket-gem-1", "socket:sentinel")
	_check(bool(socketed.get("accepted", false)) and str(inventory.export_state()["gem_sockets"]["sentinel"]) == "socket-gem-1", "el engaste persiste el ID de gema en el slot del guardián")
	var blocked_fusion: Dictionary = forge.preview_fusion(inventory, ["socket-gem-1", "socket-gem-3", "socket-gem-4"])
	_check(not bool(blocked_fusion.get("accepted", false)) and str(blocked_fusion.get("reason", "")) == "gem_equipped", "una gema engastada nunca se acepta como material de fusión")
	var replacement: Dictionary = forge.preview_socket(inventory, "sentinel", "socket-gem-2")
	_check(bool(replacement.get("accepted", false)) and str(replacement.get("current_gem", {}).get("instance", {}).get("instance_id", "")) == "socket-gem-1", "cambiar gema muestra cuál se retira del slot")
	forge.socket_gem(inventory, "sentinel", "socket-gem-2", "socket:sentinel:replace")
	_check(str(inventory.export_state()["gem_sockets"]["sentinel"]) == "socket-gem-2" and forge.list_gems(inventory).size() == 4, "reemplazar un engaste conserva las gemas en el inventario")
	var snapshot: Dictionary = forge.build_gem_snapshot(inventory)
	_check(str(snapshot["gem_loadouts"]["sentinel"]["instance"]["instance_id"]) == "socket-gem-2" and str(snapshot["gem_loadouts"]["sentinel"]["effect"]["stat"]) == "max_hp", "el snapshot expone definición y efecto del engaste al guardián")
	var root_rank_two: Dictionary = forge.effect_for_gem(_gem("root-rank-two", "gema_raiz", 2))
	_check(str(root_rank_two.get("stat", "")) == "root_on_hit" and float(root_rank_two.get("value", {}).get("duration_s", 0.0)) == 0.65, "la gema de control produce la duración que el resolver de combate puede aplicar")
	var removed: Dictionary = forge.unsocket_gem(inventory, "sentinel", "socket:sentinel:remove")
	_check(bool(removed.get("accepted", false)) and str(inventory.export_state()["gem_sockets"]["sentinel"]).is_empty() and forge.list_gems(inventory).size() == 4, "retirar una gema la conserva en el inventario")
	var removed_replay: Dictionary = forge.unsocket_gem(inventory, "sentinel", "socket:sentinel:remove")
	_check(bool(removed_replay.get("duplicate", false)) and forge.list_gems(inventory).size() == 4, "reintentar retiro devuelve su recibo sin perder la gema")
	var invalid_hero: Dictionary = forge.preview_socket(inventory, "tree", "socket-gem-1")
	_check(not bool(invalid_hero.get("accepted", false)) and str(invalid_hero.get("reason", "")) == "invalid_socket", "el engaste valida IDs de guardianes")


func _test_upgrade(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var original: Dictionary = inventory.export_state()
	var low_preview: Dictionary = forge.preview_upgrade(inventory, "starter:archer:weapon", 4)
	_check(bool(low_preview.get("accepted", false)) and not bool(low_preview.get("can_afford", true)) and int(low_preview.get("cost_light", 0)) == 5, "la mejora anticipa el costo y señala saldo insuficiente")
	_check(inventory.export_state() == original, "la vista previa de mejora no modifica equipo ni saldo")
	var low_result: Dictionary = forge.upgrade_item(inventory, "starter:archer:weapon", 4, "upgrade:low")
	_check(not bool(low_result.get("accepted", false)) and str(low_result.get("reason", "")) == "insufficient_light" and inventory.export_state() == original, "saldo insuficiente rechaza mejora sin registrar una transacción parcial")
	var preview: Dictionary = forge.preview_upgrade(inventory, "starter:archer:weapon", 30)
	var upgraded: Dictionary = forge.upgrade_item(inventory, "starter:archer:weapon", 30, "upgrade:archer:1")
	_check(bool(upgraded.get("accepted", false)) and int(upgraded.get("light_delta", 0)) == -5 and int(upgraded.get("resulting_instance", {}).get("forge_level", 0)) == 1, "mejorar consume luz declarada y sube un nivel separado del rango")
	_check(upgraded.get("resulting_instance", {}) == preview.get("resulting_instance", {}) and float(upgraded.get("resulting_effect", {}).get("value", 0)) == 3.0, "la instancia persistida coincide con el preview y suma un punto de daño")
	var roster: Array[Dictionary] = [{"roster_instance_id": "roster-archer", "definition_id": "archer"}]
	var raw_snapshot: Dictionary = inventory.build_run_snapshot(roster)
	var enhanced_snapshot: Dictionary = forge.apply_upgrades_to_snapshot(raw_snapshot)
	var enhanced_effect: Dictionary = enhanced_snapshot.get("item_loadouts", {}).get("roster-archer", {}).get("weapon", {}).get("definition", {}).get("effect", {})
	var raw_effect: Dictionary = raw_snapshot.get("item_loadouts", {}).get("roster-archer", {}).get("weapon", {}).get("definition", {}).get("effect", {})
	_check(float(enhanced_effect.get("value", 0)) == 3.0 and float(raw_effect.get("value", 0)) == 2.0, "el snapshot de combate aplica +1 en una copia sin alterar catálogo ni inventario")
	var after: Dictionary = inventory.export_state()
	var replay: Dictionary = forge.upgrade_item(inventory, "starter:archer:weapon", 30, "upgrade:archer:1")
	_check(bool(replay.get("duplicate", false)) and not bool(replay.get("changed", true)) and inventory.export_state() == after, "reintentar una mejora no consume recursos ni suma otro nivel")
	var conflict: Dictionary = forge.upgrade_item(inventory, "starter:mage:weapon", 30, "upgrade:archer:1")
	_check(not bool(conflict.get("accepted", false)) and str(conflict.get("reason", "")) == "transaction_conflict" and inventory.export_state() == after, "reutilizar un recibo para otra pieza se rechaza")
	var second: Dictionary = forge.upgrade_item(inventory, "starter:archer:weapon", 30, "upgrade:archer:2")
	var third: Dictionary = forge.upgrade_item(inventory, "starter:archer:weapon", 30, "upgrade:archer:3")
	_check(bool(second.get("accepted", false)) and bool(third.get("accepted", false)) and int(inventory.get_instance("starter:archer:weapon").get("forge_level", 0)) == 3, "la mejora progresa de forma determinista hasta +3")
	var capped: Dictionary = forge.preview_upgrade(inventory, "starter:archer:weapon", 30)
	_check(not bool(capped.get("accepted", false)) and str(capped.get("reason", "")) == "max_upgrade_level", "la forja no supera +3")
	var legacy_inventory: Variant = ItemInventoryScript.new(catalog, {})
	var legacy_payload: Dictionary = legacy_inventory.export_state()
	legacy_payload["inventory"].append({"instance_id": "legacy:archer:swift", "definition_id": "legacy:swift", "rank": 1, "affixes": [], "acquired_run_id": "migration", "version": 1, "legacy": true})
	var legacy_model: Variant = ItemInventoryScript.new(catalog, {})
	legacy_model.import_state(legacy_payload)
	var legacy_upgrade: Dictionary = forge.preview_upgrade(legacy_model, "legacy:archer:swift", 30)
	_check(not bool(legacy_upgrade.get("accepted", false)) and str(legacy_upgrade.get("reason", "")) == "legacy_item", "los objetos legados no entran a la forja")


func _test_reforge(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var original: Dictionary = inventory.export_state()
	var archer_index: int = -1
	for index: int in range(original["inventory"].size()):
		if str(original["inventory"][index].get("instance_id", "")) == "starter:archer:weapon":
			archer_index = index
			break
	var first_affix: Dictionary = {"id": "old_secondary", "effect": {"target": "basic", "stat": "range", "operation": "add", "value": 2}}
	var second_affix: Dictionary = {"id": "keep_secondary", "effect": {"target": "tree", "stat": "barrier", "operation": "add", "value": 4}}
	original["inventory"][archer_index]["affixes"] = [first_affix, second_affix]
	inventory.import_state(original)
	var before: Dictionary = inventory.export_state()
	var preview: Dictionary = forge.preview_reforge(inventory, "starter:archer:weapon", 0, 30)
	_check(bool(preview.get("accepted", false)) and (preview.get("options", []) as Array).size() == 2 and int(preview.get("cost_light", 0)) == 6, "reforjar muestra dos alternativas y el costo antes de confirmar")
	_check(inventory.export_state() == before, "la vista previa de refuerzo no altera la instancia equipada")
	var option_id: String = str(preview["options"][0]["id"])
	var selected_preview: Dictionary = forge.preview_reforge(inventory, "starter:archer:weapon", 0, 30, option_id)
	var committed: Dictionary = forge.reforge_item(inventory, "starter:archer:weapon", 0, option_id, 30, "reforge:archer:1")
	var saved_instance: Dictionary = inventory.get_instance("starter:archer:weapon")
	_check(bool(committed.get("accepted", false)) and int(committed.get("light_delta", 0)) == -6, "reforjar aplica el costo visible")
	_check(saved_instance == selected_preview.get("resulting_instance", {}) and committed.get("resulting_instance", {}) == saved_instance, "el resultado confirmado coincide campo a campo con el preview")
	_check(str(saved_instance.get("definition_id", "")) == "senda_weapon_archer" and int(saved_instance.get("rank", 0)) == 1 and saved_instance["affixes"][1] == second_affix, "reforjar conserva pieza, rango y los otros atributos secundarios")
	var after: Dictionary = inventory.export_state()
	var replay: Dictionary = forge.reforge_item(inventory, "starter:archer:weapon", 0, option_id, 30, "reforge:archer:1")
	_check(bool(replay.get("duplicate", false)) and inventory.export_state() == after, "reintentar refuerzo no cambia dos veces el atributo")
	var no_affix: Dictionary = forge.preview_reforge(inventory, "starter:mage:weapon", 0, 30)
	_check(not bool(no_affix.get("accepted", false)) and str(no_affix.get("reason", "")) == "no_reforgeable_affix", "la pieza sin atributo secundario no se destruye ni recibe un resultado oculto")
	var after_preview: Dictionary = forge.preview_reforge(inventory, "starter:archer:weapon", 0, 30)
	var alternate_option_id: String = str(after_preview["options"][0]["id"])
	var low_balance: Dictionary = forge.reforge_item(inventory, "starter:archer:weapon", 0, alternate_option_id, 1, "reforge:low")
	_check(not bool(low_balance.get("accepted", false)) and str(low_balance.get("reason", "")) == "insufficient_light" and inventory.export_state() == after, "refuerzo sin saldo se rechaza sin mutación parcial")
	var unknown_option: Dictionary = forge.reforge_item(inventory, "starter:archer:weapon", 0, "hidden_option", 30, "reforge:hidden")
	_check(not bool(unknown_option.get("accepted", false)) and str(unknown_option.get("reason", "")) == "invalid_reforge_option" and inventory.export_state() == after, "no se acepta un resultado de reforja que no estaba entre las opciones")


func _test_rejected_import_rolls_back(catalog: Dictionary, forge: Variant) -> void:
	var source: Variant = ItemInventoryScript.new(catalog)
	var before: Dictionary = source.export_state()
	var rejecting: Variant = RejectingInventory.new(before, catalog)
	var result: Dictionary = forge.upgrade_item(rejecting, "starter:archer:weapon", 30, "upgrade:forced-write-failure")
	_check(not bool(result.get("accepted", false)) and str(result.get("reason", "")) == "inventory_rejected", "un rechazo al importar el candidato cancela la transacción")
	_check(rejecting.export_state() == before, "un fallo de commit conserva el estado previo completo")


func _test_invalid_extension_is_read_only(catalog: Dictionary, forge: Variant) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var corrupt: Dictionary = inventory.export_state()
	corrupt["gems"] = [_gem("duplicate-gem"), _gem("duplicate-gem")]
	corrupt["gem_sockets"] = {"archer": "", "mage": "", "sentinel": ""}
	var import_result: Dictionary = inventory.import_state(corrupt)
	_check(bool(import_result.get("accepted", false)), "ItemInventory preserva claves P07 como extensión aditiva")
	var before: Dictionary = inventory.export_state()
	var validation: Dictionary = forge.validate_inventory(inventory)
	_check(not bool(validation.get("accepted", false)) and inventory.export_state() == before, "Forge16 detecta IDs de gemas duplicados sin corregir silenciosamente el guardado")
