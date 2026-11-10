class_name ItemInventory
extends RefCounted
## Modelo de inventario en memoria. No lee ni escribe archivos.

const SCHEMA_VERSION: int = 1
const HERO_IDS: Array[String] = ["archer", "mage", "sentinel"]
const SLOT_IDS: Array[String] = ["weapon", "bond"]
const FAMILY_IDS: Array[String] = ["senda", "raiz", "amparo"]
const MAX_INSTANCE_RANK: int = 3
const MAX_SAFE_INTEGER: int = 9007199254740991

var definitions: Dictionary = {}
var families: Dictionary = {}
var legacy_presets: Dictionary = {}
var state: Dictionary = {}
var last_error: String = ""
var catalog_valid: bool = false


func _init(catalog_data: Dictionary = {}, initial_state: Variant = null) -> void:
	catalog_valid = _load_catalog(catalog_data)
	if not catalog_valid:
		last_error = "El catálogo de objetos no tiene una estructura válida."
		state = _empty_state()
		return
	if initial_state == null:
		state = _new_player_state()
		return
	state = _empty_state()
	if not (initial_state is Dictionary and initial_state.is_empty()):
		var result: Dictionary = import_state(initial_state)
		if not bool(result.get("accepted", false)):
			last_error = str(result.get("reason", "No se pudo importar el inventario."))


func _load_catalog(catalog_data: Dictionary) -> bool:
	definitions.clear()
	families.clear()
	legacy_presets.clear()
	if int(catalog_data.get("version", -1)) != 1:
		return false
	var raw_definitions: Variant = catalog_data.get("definitions")
	var raw_families: Variant = catalog_data.get("families")
	var raw_legacy: Variant = catalog_data.get("legacy_presets")
	if not raw_definitions is Array or not raw_families is Array or not raw_legacy is Dictionary:
		return false
	if raw_definitions.size() != 12 or raw_families.size() != FAMILY_IDS.size():
		return false
	for raw_definition: Variant in raw_definitions:
		if not raw_definition is Dictionary or not _valid_definition(raw_definition):
			return false
		var definition_id: String = str(raw_definition.get("id", ""))
		if definitions.has(definition_id):
			return false
		definitions[definition_id] = raw_definition.duplicate(true)
	for raw_family: Variant in raw_families:
		if not raw_family is Dictionary or not _valid_family(raw_family):
			return false
		var family_id: String = str(raw_family.get("id", ""))
		if families.has(family_id):
			return false
		families[family_id] = raw_family.duplicate(true)
	for family_id: String in FAMILY_IDS:
		if not families.has(family_id):
			return false
	for preset_id: String in ["balanced", "swift", "focus"]:
		var preset: Variant = raw_legacy.get(preset_id)
		if not preset is Dictionary:
			return false
		for key: String in ["damage_multiplier", "interval_multiplier"]:
			if not _is_finite_number(preset.get(key)) or float(preset[key]) <= 0.0:
				return false
		if not preset.get("name") is String or str(preset["name"]).strip_edges().is_empty():
			return false
		legacy_presets[preset_id] = preset.duplicate(true)
	return _has_one_starter_weapon_per_hero()


func _valid_definition(definition: Dictionary) -> bool:
	for key: String in ["id", "name", "slot", "affinity", "drop_source", "rarity", "description", "icon"]:
		if not definition.get(key) is String or str(definition[key]).strip_edges().is_empty():
			return false
	if str(definition["slot"]) not in SLOT_IDS or str(definition["affinity"]) not in FAMILY_IDS:
		return false
	if not _is_integer_between(definition.get("rank_base"), 1, MAX_INSTANCE_RANK):
		return false
	if not _is_integer_between(definition.get("sell_value"), 0, MAX_SAFE_INTEGER):
		return false
	if not definition.get("compatible_heroes") is Array or definition["compatible_heroes"].is_empty():
		return false
	var seen_heroes: Dictionary = {}
	for hero: Variant in definition["compatible_heroes"]:
		if not hero is String or str(hero) not in HERO_IDS or seen_heroes.has(hero):
			return false
		seen_heroes[hero] = true
	if not definition.get("starter") is bool:
		return false
	return _valid_effect_shape(definition.get("effect"))


func _valid_family(family: Dictionary) -> bool:
	var family_id: String = str(family.get("id", ""))
	if family_id not in FAMILY_IDS or not family.get("name") is String or str(family["name"]).strip_edges().is_empty():
		return false
	var raw_thresholds: Variant = family.get("thresholds")
	if not raw_thresholds is Array or raw_thresholds.size() < 2 or raw_thresholds.size() > 3:
		return false
	var thresholds: Dictionary = {}
	for threshold: Variant in family["thresholds"]:
		if not threshold is Dictionary or not _is_integer_between(threshold.get("pieces"), 1, 6):
			return false
		var pieces: int = int(threshold["pieces"])
		if pieces not in [2, 4, 6] or thresholds.has(pieces):
			return false
		for key: String in ["label", "description"]:
			if not threshold.get(key) is String or str(threshold[key]).strip_edges().is_empty():
				return false
		if not _valid_effect_shape(threshold.get("effect")):
			return false
		thresholds[pieces] = true
	return thresholds.has(2) and thresholds.has(4)


func _valid_effect_shape(value: Variant) -> bool:
	if value is Array:
		if value.is_empty():
			return false
		for effect: Variant in value:
			if not _valid_effect_shape(effect):
				return false
		return true
	if not value is Dictionary:
		return false
	for key: String in ["target", "stat", "operation"]:
		if not value.get(key) is String or str(value[key]).strip_edges().is_empty():
			return false
	if str(value["operation"]) not in ["add", "set", "enable", "multiply"]:
		return false
	if not value.has("value") or not _is_supported_effect_value(value["value"]):
		return false
	if value.has("ability_id") and (not value["ability_id"] is String or str(value["ability_id"]).strip_edges().is_empty()):
		return false
	if value.has("hero_id") and (not value["hero_id"] is String or str(value["hero_id"]) not in HERO_IDS):
		return false
	return true


func _is_supported_effect_value(value: Variant) -> bool:
	if value is bool or value is String:
		return true
	if value is int or value is float:
		return is_finite(float(value))
	if value is Dictionary:
		for item: Variant in value.values():
			if not _is_supported_effect_value(item):
				return false
		return true
	if value is Array:
		for item: Variant in value:
			if not _is_supported_effect_value(item):
				return false
		return true
	return false


func _has_one_starter_weapon_per_hero() -> bool:
	var starter_by_hero: Dictionary = {}
	for definition: Dictionary in definitions.values():
		if not bool(definition.get("starter", false)):
			continue
		if str(definition.get("slot", "")) != "weapon":
			return false
		for hero: Variant in definition.get("compatible_heroes", []):
			if starter_by_hero.has(hero):
				return false
			starter_by_hero[hero] = str(definition["id"])
	return starter_by_hero.size() == HERO_IDS.size()


func _empty_state() -> Dictionary:
	var equipment: Dictionary = {}
	for hero: String in HERO_IDS:
		equipment[hero] = {"weapon": "", "bond": ""}
	return {
		"version": SCHEMA_VERSION,
		"inventory": [],
		"equipment": equipment,
		"claimed_rewards": {},
		"transactions": {}
	}


func create_empty_state() -> Dictionary:
	return _empty_state()


func _new_player_state() -> Dictionary:
	var next: Dictionary = _empty_state()
	for hero: String in HERO_IDS:
		var starter: Dictionary = {}
		for definition: Dictionary in definitions.values():
			if bool(definition.get("starter", false)) and hero in definition.get("compatible_heroes", []):
				starter = definition
				break
		if starter.is_empty():
			continue
		var instance_id: String = "starter:%s:weapon" % hero
		var instance: Dictionary = _make_instance(instance_id, str(starter["id"]), int(starter["rank_base"]), [], "starter")
		next["inventory"].append(instance)
		next["equipment"][hero]["weapon"] = instance_id
	return next


func export_state() -> Dictionary:
	return state.duplicate(true)


func get_definition(definition_id: String) -> Dictionary:
	if definitions.has(definition_id):
		return definitions[definition_id].duplicate(true)
	if definition_id.begins_with("legacy:"):
		return _legacy_definition(definition_id.trim_prefix("legacy:"))
	return {}


func get_instance(instance_id: String) -> Dictionary:
	var index: int = _inventory_index(instance_id)
	return state["inventory"][index].duplicate(true) if index >= 0 else {}


func _legacy_definition(preset_id: String) -> Dictionary:
	if not legacy_presets.has(preset_id):
		return {}
	var preset: Dictionary = legacy_presets[preset_id]
	var name: String = str(preset["name"])
	return {
		"id": "legacy:%s" % preset_id,
		"name": name,
		"slot": "weapon",
		"affinity": "",
		"compatible_heroes": HERO_IDS.duplicate(),
		"rank_base": 1,
		"effect": {
			"target": "basic",
			"stat": "legacy_preset",
			"operation": "set",
			"value": {
				"damage_multiplier": float(preset["damage_multiplier"]),
				"interval_multiplier": float(preset["interval_multiplier"])
			}
		},
		"drop_source": "legacy_migration",
		"rarity": "legacy",
		"description": "Preserva el modificador del equipo anterior: %.2f× daño y %.2f× intervalo." % [float(preset["damage_multiplier"]), float(preset["interval_multiplier"])],
		"icon": "gear:legacy:%s" % preset_id,
		"sell_value": 0,
		"sellable": false,
		"legacy": true
	}


func _make_instance(instance_id: String, definition_id: String, rank: int, affixes: Array, acquired_run_id: String, extras: Dictionary = {}) -> Dictionary:
	var instance: Dictionary = {
		"instance_id": instance_id,
		"definition_id": definition_id,
		"rank": rank,
		"affixes": affixes.duplicate(true),
		"acquired_run_id": acquired_run_id,
		"version": 1
	}
	for key: String in ["rarity", "item_level", "sell_value"]:
		if extras.has(key):
			instance[key] = extras[key]
	return instance


func _normalize_import(source: Variant) -> Dictionary:
	if not source is Dictionary:
		return {"accepted": false, "reason": "invalid_state"}
	var source_version: Variant = source.get("version")
	if not _is_integer_between(source_version, 0, 2147483647):
		return {"accepted": false, "reason": "invalid_version"}
	if int(source_version) > SCHEMA_VERSION:
		return {"accepted": false, "reason": "future_version"}
	var normalized: Dictionary = source.duplicate(true)
	var migrated: bool = int(source_version) < SCHEMA_VERSION
	if migrated:
		# Inventory schema 0 stored the same item/equipment data without receipts.
		normalized["version"] = SCHEMA_VERSION
		normalized["claimed_rewards"] = normalized.get("claimed_rewards", {})
		normalized["transactions"] = normalized.get("transactions", {})
	if not _valid_state(normalized):
		return {"accepted": false, "reason": "invalid_state"}
	return {"accepted": true, "state": normalized, "migrated": migrated}


func import_state(source: Variant) -> Dictionary:
	var normalized: Dictionary = _normalize_import(source)
	if not bool(normalized.get("accepted", false)):
		last_error = str(normalized.get("reason", "invalid_state"))
		return {"accepted": false, "reason": last_error, "changed": false}
	var incoming: Dictionary = normalized["state"]
	var changed: bool = incoming != state
	state = incoming.duplicate(true)
	last_error = ""
	return {"accepted": true, "reason": "", "migrated": bool(normalized.get("migrated", false)), "changed": changed}


func merge_state(source: Variant) -> Dictionary:
	var normalized: Dictionary = _normalize_import(source)
	if not bool(normalized.get("accepted", false)):
		last_error = str(normalized.get("reason", "invalid_state"))
		return {"accepted": false, "reason": last_error, "changed": false}
	var incoming: Dictionary = normalized["state"]
	var merged: Dictionary = state.duplicate(true)
	var merged_instances: Dictionary = {}
	for instance: Dictionary in merged["inventory"]:
		merged_instances[str(instance["instance_id"])] = instance
	for incoming_instance: Dictionary in incoming["inventory"]:
		var instance_id: String = str(incoming_instance["instance_id"])
		if merged_instances.has(instance_id):
			if merged_instances[instance_id] != incoming_instance:
				last_error = "instance_conflict"
				return {"accepted": false, "reason": last_error, "changed": false}
		else:
			merged_instances[instance_id] = incoming_instance.duplicate(true)
			merged["inventory"].append(incoming_instance.duplicate(true))
	for hero: String in HERO_IDS:
		for slot: String in SLOT_IDS:
			var current_id: String = str(merged["equipment"][hero][slot])
			var source_id: String = str(incoming["equipment"][hero][slot])
			if source_id.is_empty():
				continue
			if current_id.is_empty():
				merged["equipment"][hero][slot] = source_id
			elif current_id != source_id:
				last_error = "equipment_conflict"
				return {"accepted": false, "reason": last_error, "changed": false}
	for reward_id: Variant in incoming["claimed_rewards"].keys():
		if merged["claimed_rewards"].has(reward_id) and merged["claimed_rewards"][reward_id] != incoming["claimed_rewards"][reward_id]:
			last_error = "reward_conflict"
			return {"accepted": false, "reason": last_error, "changed": false}
		merged["claimed_rewards"][reward_id] = incoming["claimed_rewards"][reward_id]
	for transaction_id: Variant in incoming["transactions"].keys():
		if merged["transactions"].has(transaction_id) and merged["transactions"][transaction_id] != incoming["transactions"][transaction_id]:
			last_error = "transaction_conflict"
			return {"accepted": false, "reason": last_error, "changed": false}
		merged["transactions"][transaction_id] = incoming["transactions"][transaction_id]
	if not _valid_state(merged):
		last_error = "invalid_merge"
		return {"accepted": false, "reason": last_error, "changed": false}
	var changed: bool = merged != state
	state = merged
	last_error = ""
	return {"accepted": true, "reason": "", "changed": changed, "migrated": bool(normalized.get("migrated", false))}


func import_legacy_equipment(equipment_by_hero: Dictionary, owned_presets: Array, source_id: String) -> Dictionary:
	var source: String = source_id.strip_edges()
	if source.is_empty() or equipment_by_hero.size() != HERO_IDS.size():
		return _reject("invalid_legacy_source")
	var owned: Dictionary = {}
	for preset_value: Variant in owned_presets:
		if not preset_value is String or not legacy_presets.has(str(preset_value)) or owned.has(preset_value):
			return _reject("invalid_legacy_owned")
		owned[preset_value] = true
	if owned.is_empty():
		return _reject("invalid_legacy_owned")
	var equipment_payload: Dictionary = {}
	for hero: String in HERO_IDS:
		var preset_value: Variant = equipment_by_hero.get(hero)
		if not preset_value is String or not legacy_presets.has(str(preset_value)):
			return _reject("invalid_legacy_equipment")
		if not owned.has(preset_value):
			return _reject("legacy_equipment_not_owned")
		equipment_payload[hero] = str(preset_value)
	var owned_ids: Array = owned.keys()
	owned_ids.sort()
	var fingerprint: String = _fingerprint({"equipment": equipment_payload, "owned": owned_ids})
	var transaction_id: String = "legacy_equipment:%s" % source
	var replay: Dictionary = _replay_transaction(transaction_id, "legacy_equipment", fingerprint)
	if not replay.is_empty():
		return replay
	var next: Dictionary = state.duplicate(true)
	var new_instances: Array[Dictionary] = []
	for hero: String in HERO_IDS:
		for preset_id: Variant in owned_ids:
			var instance_id: String = "legacy:%s:%s" % [hero, str(preset_id)]
			var existing_index: int = _inventory_index(instance_id, next["inventory"])
			var expected_instance: Dictionary = _make_instance(instance_id, "legacy:%s" % str(preset_id), 1, [], "legacy_migration")
			expected_instance["legacy"] = true
			if existing_index >= 0:
				if next["inventory"][existing_index] != expected_instance:
					return _reject("legacy_instance_conflict")
			else:
				new_instances.append(expected_instance)
	for instance: Dictionary in new_instances:
		next["inventory"].append(instance)
	for hero: String in HERO_IDS:
		var selected_preset: String = str(equipment_payload[hero])
		var selected_instance: String = "legacy:%s:%s" % [hero, selected_preset]
		var equipped_before: String = str(next["equipment"][hero]["weapon"])
		if not equipped_before.is_empty() and equipped_before != selected_instance:
			var current_instance: Dictionary = _instance_from(equipped_before, next["inventory"])
			if current_instance.is_empty() or not str(current_instance.get("instance_id", "")).begins_with("starter:"):
				return _reject("legacy_equipment_conflict")
			_remove_instance_from(next["inventory"], equipped_before)
			next["equipment"][hero]["weapon"] = ""
		next["equipment"][hero]["weapon"] = selected_instance
	var result: Dictionary = {"accepted": true, "reason": "", "changed": true, "migrated": true, "instance_ids": new_instances.map(func(item: Dictionary) -> String: return str(item["instance_id"]))}
	_record_transaction(next, transaction_id, "legacy_equipment", fingerprint, result)
	if not _valid_state(next):
		return _reject("invalid_legacy_migration")
	state = next
	last_error = ""
	return result


func add_loot(reward_id: String, loot: Dictionary) -> Dictionary:
	var stable_reward_id: String = reward_id.strip_edges()
	if stable_reward_id.is_empty() or not loot.get("items", []) is Array:
		return _reject("invalid_reward")
	var fingerprint: String = _fingerprint(loot)
	if state["claimed_rewards"].has(stable_reward_id):
		if str(state["claimed_rewards"][stable_reward_id]) != fingerprint:
			return _reject("reward_conflict")
		var prior: Variant = state["transactions"].get("reward:%s" % stable_reward_id, {}).get("result", {})
		var duplicate_result: Dictionary = prior.duplicate(true) if prior is Dictionary else {"accepted": true}
		duplicate_result["accepted"] = true
		duplicate_result["already_claimed"] = true
		duplicate_result["changed"] = false
		return duplicate_result
	var raw_items: Array = loot.get("items", [])
	var run_id: String = str(loot.get("run_id", stable_reward_id)).strip_edges()
	if run_id.is_empty():
		return _reject("invalid_run_id")
	var prepared: Array[Dictionary] = []
	for index: int in range(raw_items.size()):
		var raw_item: Variant = raw_items[index]
		if not raw_item is Dictionary:
			return _reject("invalid_loot_item")
		var definition_id: String = str(raw_item.get("definition_id", ""))
		var definition: Dictionary = get_definition(definition_id)
		if definition.is_empty() or bool(definition.get("legacy", false)):
			return _reject("unknown_definition")
		var rank_value: Variant = raw_item.get("rank", definition.get("rank_base", 1))
		if not _is_integer_between(rank_value, 1, MAX_INSTANCE_RANK):
			return _reject("invalid_rank")
		var affixes_value: Variant = raw_item.get("affixes", [])
		if not _valid_affixes(affixes_value):
			return _reject("invalid_affixes")
		var extras: Dictionary = {}
		var rarity_value: Variant = raw_item.get("rarity", "")
		if rarity_value is String and not str(rarity_value).strip_edges().is_empty():
			extras["rarity"] = str(rarity_value).strip_edges()
		if raw_item.has("item_level"):
			var level_value: Variant = raw_item.get("item_level")
			if not _is_integer_between(level_value, 1, 12):
				return _reject("invalid_loot_meta")
			extras["item_level"] = int(level_value)
		if raw_item.has("sell_value"):
			var forged_sale: Variant = raw_item.get("sell_value")
			if not _is_integer_between(forged_sale, 0, MAX_SAFE_INTEGER):
				return _reject("invalid_loot_meta")
			extras["sell_value"] = int(forged_sale)
		var instance_id: String = "reward:%s:%d" % [stable_reward_id, index]
		prepared.append(_make_instance(instance_id, definition_id, int(rank_value), affixes_value, run_id, extras))
	var next: Dictionary = state.duplicate(true)
	for instance: Dictionary in prepared:
		if _inventory_index(str(instance["instance_id"]), next["inventory"]) >= 0:
			return _reject("instance_conflict")
		next["inventory"].append(instance)
	next["claimed_rewards"][stable_reward_id] = fingerprint
	var result: Dictionary = {"accepted": true, "reason": "", "changed": true, "already_claimed": false, "instance_ids": prepared.map(func(item: Dictionary) -> String: return str(item["instance_id"]))}
	_record_transaction(next, "reward:%s" % stable_reward_id, "add_loot", fingerprint, result)
	if not _valid_state(next):
		return _reject("invalid_reward_state")
	state = next
	last_error = ""
	return result


func equip(hero_id: String, slot_id: String, instance_id: String, transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	var request: Dictionary = {"hero_id": hero_id, "slot_id": slot_id, "instance_id": instance_id}
	var fingerprint: String = _fingerprint(request)
	var replay: Dictionary = _replay_transaction(tx_id, "equip", fingerprint)
	if not replay.is_empty():
		return replay
	if hero_id not in HERO_IDS or slot_id not in SLOT_IDS or tx_id.is_empty():
		return _reject("invalid_target")
	var instance: Dictionary = _instance_from(instance_id, state["inventory"])
	if instance.is_empty():
		return _reject("not_owned")
	var definition: Dictionary = get_definition(str(instance["definition_id"]))
	if definition.is_empty() or str(definition.get("slot", "")) != slot_id:
		return _reject("incompatible_slot")
	if hero_id not in definition.get("compatible_heroes", []):
		return _reject("incompatible_hero")
	for other_hero: String in HERO_IDS:
		for other_slot: String in SLOT_IDS:
			var equipped_id: String = str(state["equipment"][other_hero][other_slot])
			if equipped_id == instance_id and (other_hero != hero_id or other_slot != slot_id):
				return _reject("already_equipped")
	var next: Dictionary = state.duplicate(true)
	var changed: bool = str(next["equipment"][hero_id][slot_id]) != instance_id
	next["equipment"][hero_id][slot_id] = instance_id
	var result: Dictionary = {"accepted": true, "reason": "", "changed": changed, "hero_id": hero_id, "slot_id": slot_id, "instance_id": instance_id}
	_record_transaction(next, tx_id, "equip", fingerprint, result)
	state = next
	last_error = ""
	return result


func unequip(hero_id: String, slot_id: String, transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	var request: Dictionary = {"hero_id": hero_id, "slot_id": slot_id}
	var fingerprint: String = _fingerprint(request)
	var replay: Dictionary = _replay_transaction(tx_id, "unequip", fingerprint)
	if not replay.is_empty():
		return replay
	if hero_id not in HERO_IDS or slot_id not in SLOT_IDS or tx_id.is_empty():
		return _reject("invalid_target")
	var next: Dictionary = state.duplicate(true)
	var current_id: String = str(next["equipment"][hero_id][slot_id])
	var changed: bool = not current_id.is_empty()
	next["equipment"][hero_id][slot_id] = ""
	var result: Dictionary = {"accepted": true, "reason": "", "changed": changed, "hero_id": hero_id, "slot_id": slot_id, "instance_id": current_id}
	_record_transaction(next, tx_id, "unequip", fingerprint, result)
	state = next
	last_error = ""
	return result


func compare(hero_id: String, slot_id: String, instance_id: String, deployed_hero_ids: Array = HERO_IDS) -> Dictionary:
	if hero_id not in HERO_IDS or slot_id not in SLOT_IDS:
		return {"accepted": false, "reason": "invalid_target"}
	var candidate: Dictionary = _instance_from(instance_id, state["inventory"])
	if candidate.is_empty():
		return {"accepted": false, "reason": "not_owned"}
	var candidate_definition: Dictionary = get_definition(str(candidate["definition_id"]))
	if candidate_definition.is_empty() or str(candidate_definition.get("slot", "")) != slot_id:
		return {"accepted": false, "reason": "incompatible_slot"}
	if hero_id not in candidate_definition.get("compatible_heroes", []):
		return {"accepted": false, "reason": "incompatible_hero"}
	for equipped_hero: String in HERO_IDS:
		for equipped_slot: String in SLOT_IDS:
			if str(state["equipment"][equipped_hero][equipped_slot]) == instance_id and (equipped_hero != hero_id or equipped_slot != slot_id):
				return {
					"accepted": false,
					"reason": "already_equipped",
					"equipped_hero_id": equipped_hero,
					"equipped_slot_id": equipped_slot
				}
	var current_id: String = str(state["equipment"][hero_id][slot_id])
	var current: Dictionary = _instance_from(current_id, state["inventory"]) if not current_id.is_empty() else {}
	var current_definition: Dictionary = get_definition(str(current.get("definition_id", ""))) if not current.is_empty() else {}
	var before_equipment: Dictionary = state["equipment"].duplicate(true)
	var after_equipment: Dictionary = state["equipment"].duplicate(true)
	after_equipment[hero_id][slot_id] = instance_id
	var normalized_roster: Array[String] = _normalize_hero_list(deployed_hero_ids)
	return {
		"accepted": true,
		"reason": "",
		"hero_id": hero_id,
		"slot_id": slot_id,
		"current": {"instance": current.duplicate(true), "definition": current_definition.duplicate(true)},
		"candidate": {"instance": candidate.duplicate(true), "definition": candidate_definition.duplicate(true)},
		"summary": {"current_name": str(current_definition.get("name", "Sin equipo")), "candidate_name": str(candidate_definition.get("name", "")), "changed": current_id != instance_id},
		"effects_before": _effects_for_slot(current_definition),
		"effects_after": _effects_for_slot(candidate_definition),
		"effect_delta": _effect_delta(current_definition, candidate_definition),
		"affinity_before": _resolve_affinities_for_equipment(before_equipment, normalized_roster),
		"affinity_after": _resolve_affinities_for_equipment(after_equipment, normalized_roster)
	}


func preview_junk_sale() -> Dictionary:
	var candidates: Array[String] = _safe_junk_ids()
	var items: Array[Dictionary] = []
	var proceeds: int = 0
	for instance_id: String in candidates:
		var instance: Dictionary = get_instance(instance_id)
		var definition: Dictionary = get_definition(str(instance.get("definition_id", "")))
		var sale_value: int = _sale_value(instance, definition)
		items.append({
			"instance_id": instance_id,
			"name": str(definition.get("name", "Pieza")),
			"sale_value": sale_value
		})
		if sale_value < 0 or proceeds > MAX_SAFE_INTEGER - sale_value:
			return {"accepted": false, "ids": [], "items": [], "proceeds": 0, "reason": "sale_value_limit"}
		proceeds += sale_value
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var name_order: int = str(a.get("name", "")).naturalnocasecmp_to(str(b.get("name", "")))
		return name_order < 0 if name_order != 0 else str(a.get("instance_id", "")) < str(b.get("instance_id", ""))
	)
	return {
		"accepted": true,
		"ids": items.map(func(item: Dictionary) -> String: return str(item.get("instance_id", ""))),
		"items": items,
		"proceeds": proceeds,
		"reason": "" if not items.is_empty() else "no_safe_junk"
	}


func sell_junk_items(instance_ids: Array, transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	if tx_id.is_empty():
		return _reject("invalid_transaction_id")
	var normalized_ids: Array[String] = []
	for value: Variant in instance_ids:
		if not value is String or str(value).strip_edges().is_empty() or str(value) in normalized_ids:
			return _reject("invalid_selection")
		normalized_ids.append(str(value))
	if normalized_ids.is_empty():
		return _reject("invalid_selection")
	normalized_ids.sort()
	var fingerprint: String = _fingerprint({"ids": normalized_ids})
	var replay: Dictionary = _replay_transaction(tx_id, "sell_junk_items", fingerprint)
	if not replay.is_empty():
		return replay
	return _sell_safe_ids(normalized_ids, tx_id, "sell_junk_items", fingerprint)


func sell(instance_id: String, transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	if tx_id.is_empty():
		return _reject("invalid_transaction_id")
	var fingerprint: String = _fingerprint({"instance_id": instance_id})
	var replay: Dictionary = _replay_transaction(tx_id, "sell", fingerprint)
	if not replay.is_empty():
		return replay
	return _sell_safe_ids([instance_id], tx_id, "sell", fingerprint)


func _sell_safe_ids(instance_ids: Array, tx_id: String, transaction_kind: String, fingerprint: String) -> Dictionary:
	var safe_ids: Array[String] = _safe_junk_ids()
	var sale_values: Dictionary = {}
	var proceeds: int = 0
	for instance_id_value: Variant in instance_ids:
		var instance_id: String = str(instance_id_value)
		var instance: Dictionary = get_instance(instance_id)
		if instance.is_empty():
			return _reject("not_owned")
		if _is_equipped(instance_id):
			return _reject("item_equipped")
		var definition: Dictionary = get_definition(str(instance.get("definition_id", "")))
		if _is_protected_or_favorite(instance) or not _is_junk_plain(instance, definition):
			return _reject("item_not_sellable")
		if instance_id not in safe_ids:
			return _reject("not_safe_duplicate")
		var sale_value: int = _sale_value(instance, definition)
		if sale_value < 0 or proceeds > MAX_SAFE_INTEGER - sale_value:
			return _reject("sale_value_limit")
		sale_values[instance_id] = sale_value
		proceeds += sale_value
	var next: Dictionary = state.duplicate(true)
	for instance_id_value: Variant in instance_ids:
		_remove_instance_from(next["inventory"], str(instance_id_value))
	var sale_records: Array[Dictionary] = []
	for instance_id_value: Variant in instance_ids:
		var instance_id: String = str(instance_id_value)
		var sold: Dictionary = get_instance(instance_id)
		sale_records.append({"instance_id": instance_id, "definition_id": str(sold.get("definition_id", "")), "sale_value": int(sale_values[instance_id])})
	var result: Dictionary = {
		"accepted": true,
		"reason": "",
		"changed": true,
		"ids": instance_ids.duplicate(),
		"items": sale_records,
		"instance_id": str(instance_ids[0]) if instance_ids.size() == 1 else "",
		"proceeds": proceeds,
		"sale_value": proceeds,
		"light_delta": proceeds,
		"currency": "light"
	}
	_record_transaction(next, tx_id, transaction_kind, fingerprint, result)
	if not _valid_state(next):
		return _reject("invalid_sale_state")
	state = next
	last_error = ""
	return result


func _safe_junk_ids() -> Array[String]:
	var groups: Dictionary = {}
	for value: Variant in state.get("inventory", []):
		if not value is Dictionary:
			continue
		var instance: Dictionary = value
		var definition: Dictionary = get_definition(str(instance.get("definition_id", "")))
		if not _is_junk_plain(instance, definition):
			continue
		var affixes: Array = instance.get("affixes", [])
		var group_key: String = str(instance.get("definition_id", "")) + "|" + _fingerprint(affixes)
		if not groups.has(group_key):
			groups[group_key] = []
		groups[group_key].append(instance)
	var result: Array[String] = []
	for group_value: Variant in groups.values():
		if not group_value is Array or group_value.size() < 2:
			continue
		var group: Array = group_value
		for candidate_value: Variant in group:
			if not candidate_value is Dictionary:
				continue
			var candidate: Dictionary = candidate_value
			var candidate_id: String = str(candidate.get("instance_id", ""))
			if _is_equipped(candidate_id) or _is_protected_or_favorite(candidate):
				continue
			var candidate_rank: int = int(candidate.get("rank", 1))
			var candidate_upgrade: int = _upgrade_level(candidate)
			var has_retained_alternative: bool = false
			for alternative_value: Variant in group:
				if not alternative_value is Dictionary:
					continue
				var alternative: Dictionary = alternative_value
				var alternative_id: String = str(alternative.get("instance_id", ""))
				if alternative_id == candidate_id:
					continue
				if int(alternative.get("rank", 1)) < candidate_rank or _upgrade_level(alternative) < candidate_upgrade:
					continue
				var same_strength: bool = int(alternative.get("rank", 1)) == candidate_rank and _upgrade_level(alternative) == candidate_upgrade
				if same_strength:
					var alternative_locked: bool = _is_protected_or_favorite(alternative) or _is_equipped(alternative_id)
					var candidate_locked: bool = _is_protected_or_favorite(candidate) or _is_equipped(candidate_id)
					if candidate_locked != alternative_locked:
						if not alternative_locked:
							continue
					elif alternative_id.naturalnocasecmp_to(candidate_id) <= 0:
						continue
				has_retained_alternative = true
				break
			if has_retained_alternative:
				result.append(candidate_id)
	result.sort()
	return result


func _is_junk_plain(instance: Dictionary, definition: Dictionary) -> bool:
	if definition.is_empty() or _marker_is_set(definition.get("legacy", false)):
		return false
	for key: String in ["protected", "is_protected", "favorite", "is_favorite", "favorited", "locked"]:
		if definition.has(key) and _marker_is_set(definition[key]):
			return false
	var sellable_value: Variant = definition.get("sellable", true)
	if not sellable_value is bool or not sellable_value:
		return false
	if str(instance.get("definition_id", "")).begins_with("legacy:") or str(instance.get("instance_id", "")).begins_with("legacy:"):
		return false
	if str(definition.get("rarity", "")) not in ["common", "uncommon"]:
		return false
	var instance_rarity: String = str(instance.get("rarity", ""))
	if not instance_rarity.is_empty() and instance_rarity not in ["common", "uncommon"]:
		return false
	var affixes_value: Variant = instance.get("affixes", [])
	if not affixes_value is Array or not affixes_value.is_empty():
		return false
	if _upgrade_level(instance) < 0 or _sale_value(instance, definition) < 0:
		return false
	for key: String in ["special_effect", "special_effects", "effects", "effect_override", "effect_overrides", "custom_effect", "custom_effects", "socket", "sockets", "socketed", "socketed_gem", "socketed_gems", "gem_socket", "gem_socketed", "gem_instance_id", "gem_ids", "gems"]:
		if instance.has(key) and _marker_is_set(instance[key]):
			return false
		if definition.has(key) and _marker_is_set(definition[key]):
			return false
	return true


func _is_protected_or_favorite(instance: Dictionary) -> bool:
	if str(instance.get("instance_id", "")).begins_with("starter:") or str(instance.get("acquired_run_id", "")) == "starter":
		return true
	for key: String in ["protected", "is_protected", "favorite", "is_favorite", "favorited", "locked", "legacy"]:
		if _marker_is_set(instance.get(key, false)):
			return true
	return false


func _marker_is_set(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return is_finite(float(value)) and float(value) != 0.0
	if value is String:
		return not str(value).strip_edges().is_empty()
	if value is Array or value is Dictionary:
		return not value.is_empty()
	return value != null


func _is_equipped(instance_id: String) -> bool:
	for hero: String in HERO_IDS:
		for slot: String in SLOT_IDS:
			if str(state.get("equipment", {}).get(hero, {}).get(slot, "")) == instance_id:
				return true
	return false


func _upgrade_level(instance: Dictionary) -> int:
	var value: Variant = instance.get("forge_level", 0)
	return int(value) if _is_integer_between(value, 0, MAX_SAFE_INTEGER) else -1


func _sale_value(instance: Dictionary, definition: Dictionary) -> int:
	if definition.is_empty():
		return -1
	var stored_value: Variant = instance.get("sell_value", null)
	if _is_integer_between(stored_value, 0, MAX_SAFE_INTEGER):
		return int(stored_value)
	var base_value: int = int(definition.get("sell_value", 0))
	var rank: int = int(instance.get("rank", 1))
	if base_value < 0 or rank < 1 or base_value > MAX_SAFE_INTEGER / rank:
		return -1
	return base_value * rank


func resolve_affinities(deployed_hero_ids: Array = HERO_IDS) -> Dictionary:
	return _resolve_affinities_for_equipment(state["equipment"], _normalize_hero_list(deployed_hero_ids))


func affinity_tier(family_id: String, count: int) -> int:
	if not families.has(family_id): return 0
	var best: int = 0
	var raw_thresholds: Variant = families[family_id].get("thresholds", [])
	if raw_thresholds is Array:
		for threshold: Variant in raw_thresholds:
			if not threshold is Dictionary: continue
			var pieces: int = int(threshold.get("pieces", 0))
			if pieces > 0 and count >= pieces: best = maxi(best, pieces)
	return best


func build_run_snapshot(roster: Array) -> Dictionary:
	var item_loadouts: Dictionary = {}
	var deployed_heroes: Array[String] = []
	var seen_roster_ids: Dictionary = {}
	for entry: Variant in roster:
		if not entry is Dictionary:
			last_error = "invalid_roster"
			return {}
		var roster_id: String = str(entry.get("roster_instance_id", "")).strip_edges()
		var hero_id: String = str(entry.get("definition_id", entry.get("hero_id", ""))).strip_edges()
		if roster_id.is_empty() or seen_roster_ids.has(roster_id) or hero_id not in HERO_IDS or hero_id in deployed_heroes:
			last_error = "invalid_roster"
			return {}
		seen_roster_ids[roster_id] = true
		deployed_heroes.append(hero_id)
		var loadout: Dictionary = {"hero_id": hero_id, "weapon": {}, "bond": {}}
		for slot: String in SLOT_IDS:
			var instance_id: String = str(state["equipment"][hero_id][slot])
			if instance_id.is_empty():
				continue
			var instance: Dictionary = _instance_from(instance_id, state["inventory"])
			var definition: Dictionary = get_definition(str(instance.get("definition_id", "")))
			if instance.is_empty() or definition.is_empty():
				last_error = "invalid_equipment_state"
				return {}
			loadout[slot] = {"instance": instance.duplicate(true), "definition": definition.duplicate(true)}
		item_loadouts[roster_id] = loadout
	var affinity_modifiers: Dictionary = _resolve_affinities_for_equipment(state["equipment"], deployed_heroes)
	var snapshot_definitions: Dictionary = definitions.duplicate(true)
	for loadout: Dictionary in item_loadouts.values():
		for slot: String in SLOT_IDS:
			var entry: Dictionary = loadout[slot]
			if entry.is_empty():
				continue
			var definition: Dictionary = entry["definition"]
			snapshot_definitions[str(definition["id"])] = definition.duplicate(true)
	last_error = ""
	return {
		"item_loadouts": item_loadouts,
		"item_definitions": snapshot_definitions,
		"affinity_modifiers": affinity_modifiers
	}


func _resolve_affinities_for_equipment(equipment: Dictionary, deployed_hero_ids: Array[String]) -> Dictionary:
	var counts: Dictionary = {"senda": 0, "raiz": 0, "amparo": 0}
	for hero: String in deployed_hero_ids:
		if hero not in HERO_IDS or not equipment.has(hero):
			continue
		for slot: String in SLOT_IDS:
			var instance_id: String = str(equipment[hero].get(slot, ""))
			if instance_id.is_empty():
				continue
			var instance: Dictionary = _instance_from(instance_id, state["inventory"])
			if instance.is_empty():
				continue
			var definition: Dictionary = get_definition(str(instance.get("definition_id", "")))
			var affinity: String = str(definition.get("affinity", ""))
			if counts.has(affinity):
				counts[affinity] = int(counts[affinity]) + 1
	var tiers: Dictionary = {}
	var effects: Array[Dictionary] = []
	for family_id: String in FAMILY_IDS:
		var active: Array[int] = []
		var family: Dictionary = families[family_id]
		var ordered_thresholds: Array = family["thresholds"].duplicate(true)
		ordered_thresholds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["pieces"]) < int(b["pieces"]))
		for threshold: Dictionary in ordered_thresholds:
			var pieces: int = int(threshold["pieces"])
			if int(counts[family_id]) < pieces:
				continue
			active.append(pieces)
			effects.append({"family_id": family_id, "threshold": pieces, "effect": threshold["effect"].duplicate(true), "label": str(threshold["label"]), "description": str(threshold["description"])})
		tiers[family_id] = active
	return {"counts": counts, "tiers": tiers, "effects": effects}


func _effects_for_slot(definition: Dictionary) -> Array:
	if definition.is_empty():
		return []
	var value: Variant = definition.get("effect", {})
	if value is Array:
		return value.duplicate(true)
	return [value.duplicate(true)] if value is Dictionary else []


func _effect_delta(before_definition: Dictionary, after_definition: Dictionary) -> Array[Dictionary]:
	var before: Array = _effects_for_slot(before_definition)
	var after: Array = _effects_for_slot(after_definition)
	var deltas: Array[Dictionary] = []
	for effect_after: Variant in after:
		if not effect_after is Dictionary:
			continue
		var matched_effect: Dictionary = {}
		for effect_before: Variant in before:
			if effect_before is Dictionary and effect_before.get("target") == effect_after.get("target") and effect_before.get("stat") == effect_after.get("stat") and effect_before.get("ability_id", "") == effect_after.get("ability_id", ""):
				matched_effect = effect_before
				break
		var before_value: Variant = matched_effect.get("value", 0)
		var after_value: Variant = effect_after.get("value", 0)
		var delta: Variant = null
		if before_value is int or before_value is float:
			if after_value is int or after_value is float:
				delta = float(after_value) - float(before_value)
		deltas.append({"target": effect_after.get("target", ""), "stat": effect_after.get("stat", ""), "ability_id": effect_after.get("ability_id", ""), "before": before_value, "after": after_value, "delta": delta})
	for effect_before: Variant in before:
		if not effect_before is Dictionary:
			continue
		var still_present: bool = false
		for effect_after: Variant in after:
			if effect_after is Dictionary and effect_after.get("target") == effect_before.get("target") and effect_after.get("stat") == effect_before.get("stat") and effect_after.get("ability_id", "") == effect_before.get("ability_id", ""):
				still_present = true
				break
		if not still_present:
			deltas.append({"target": effect_before.get("target", ""), "stat": effect_before.get("stat", ""), "ability_id": effect_before.get("ability_id", ""), "before": effect_before.get("value"), "after": 0, "delta": -float(effect_before.get("value", 0)) if effect_before.get("value", 0) is int or effect_before.get("value", 0) is float else null})
	return deltas


func _valid_state(value: Dictionary) -> bool:
	if not _is_integer_between(value.get("version"), SCHEMA_VERSION, SCHEMA_VERSION):
		return false
	if not value.get("inventory") is Array or not value.get("equipment") is Dictionary or not value.get("claimed_rewards") is Dictionary or not value.get("transactions") is Dictionary:
		return false
	var instances: Dictionary = {}
	for instance_value: Variant in value["inventory"]:
		if not instance_value is Dictionary or not _valid_instance(instance_value):
			return false
		var instance_id: String = str(instance_value["instance_id"])
		if instances.has(instance_id):
			return false
		instances[instance_id] = instance_value
	var equipment: Dictionary = value["equipment"]
	if equipment.size() != HERO_IDS.size():
		return false
	var equipped_instances: Dictionary = {}
	for hero: String in HERO_IDS:
		if not equipment.get(hero) is Dictionary or equipment[hero].size() != SLOT_IDS.size():
			return false
		for slot: String in SLOT_IDS:
			var instance_id_value: Variant = equipment[hero].get(slot)
			if not instance_id_value is String:
				return false
			var instance_id: String = str(instance_id_value)
			if instance_id.is_empty():
				continue
			if not instances.has(instance_id) or equipped_instances.has(instance_id):
				return false
			var definition: Dictionary = get_definition(str(instances[instance_id]["definition_id"]))
			if definition.is_empty() or str(definition.get("slot", "")) != slot or hero not in definition.get("compatible_heroes", []):
				return false
			equipped_instances[instance_id] = true
	for reward_id: Variant in value["claimed_rewards"].keys():
		if not reward_id is String or str(reward_id).strip_edges().is_empty() or not value["claimed_rewards"][reward_id] is String:
			return false
	for transaction_id: Variant in value["transactions"].keys():
		if not transaction_id is String or str(transaction_id).strip_edges().is_empty():
			return false
		var transaction: Variant = value["transactions"][transaction_id]
		if not transaction is Dictionary or not transaction.get("kind") is String or not transaction.get("fingerprint") is String or not transaction.get("result") is Dictionary:
			return false
	return true


func _valid_instance(instance: Dictionary) -> bool:
	for key: String in ["instance_id", "definition_id", "acquired_run_id"]:
		if not instance.get(key) is String or str(instance[key]).strip_edges().is_empty():
			return false
	if not _is_integer_between(instance.get("version"), 1, 1) or not _is_integer_between(instance.get("rank"), 1, MAX_INSTANCE_RANK):
		return false
	if not instance.get("affixes") is Array or not _valid_affixes(instance["affixes"]):
		return false
	var definition_id: String = str(instance["definition_id"])
	if get_definition(definition_id).is_empty():
		return false
	if definition_id.begins_with("legacy:") and not bool(instance.get("legacy", false)):
		return false
	if instance.has("rarity"):
		var rarity_value: Variant = instance["rarity"]
		if not rarity_value is String or str(rarity_value) not in ["common", "uncommon", "rare", "unique"]:
			return false
	if instance.has("item_level") and not _is_integer_between(instance["item_level"], 1, 12):
		return false
	if instance.has("sell_value") and not _is_integer_between(instance["sell_value"], 0, MAX_SAFE_INTEGER):
		return false
	return true


func _valid_affixes(value: Variant) -> bool:
	if not value is Array or value.size() > 4:
		return false
	var seen: Dictionary = {}
	for affix: Variant in value:
		if not affix is Dictionary:
			return false
		var affix_id: String = str(affix.get("id", ""))
		if affix_id.is_empty() or seen.has(affix_id) or not _valid_effect_shape(affix.get("effect")):
			return false
		seen[affix_id] = true
	return true


func _inventory_index(instance_id: String, inventory: Variant = null) -> int:
	var source: Array = state.get("inventory", []) if inventory == null else inventory
	for index: int in range(source.size()):
		if str(source[index].get("instance_id", "")) == instance_id:
			return index
	return -1


func _instance_from(instance_id: String, inventory: Array) -> Dictionary:
	var index: int = _inventory_index(instance_id, inventory)
	return inventory[index] if index >= 0 else {}


func _remove_instance_from(inventory: Array, instance_id: String) -> void:
	var index: int = _inventory_index(instance_id, inventory)
	if index >= 0:
		inventory.remove_at(index)


func _record_transaction(target_state: Dictionary, transaction_id: String, kind: String, fingerprint: String, result: Dictionary) -> void:
	target_state["transactions"][transaction_id] = {
		"kind": kind,
		"fingerprint": fingerprint,
		"result": result.duplicate(true)
	}


func _replay_transaction(transaction_id: String, kind: String, fingerprint: String) -> Dictionary:
	if transaction_id.strip_edges().is_empty():
		return {}
	if not state["transactions"].has(transaction_id):
		return {}
	var transaction: Dictionary = state["transactions"][transaction_id]
	if str(transaction.get("kind", "")) != kind or str(transaction.get("fingerprint", "")) != fingerprint:
		return _reject("transaction_conflict")
	var replay: Dictionary = transaction.get("result", {}).duplicate(true)
	replay["accepted"] = true
	replay["duplicate"] = true
	replay["changed"] = false
	replay["reason"] = ""
	return replay


func _fingerprint(value: Variant) -> String:
	return JSON.stringify(_canonical_value(value))


func _canonical_value(value: Variant) -> Variant:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		var canonical: Dictionary = {}
		for key: Variant in keys:
			canonical[str(key)] = _canonical_value(value[key])
		return canonical
	if value is Array:
		var canonical_array: Array = []
		for entry: Variant in value:
			canonical_array.append(_canonical_value(entry))
		return canonical_array
	return value


func _normalize_hero_list(source: Array) -> Array[String]:
	var result: Array[String] = []
	for hero_value: Variant in source:
		var hero_id: String = str(hero_value)
		if hero_id in HERO_IDS and hero_id not in result:
			result.append(hero_id)
	return result


func _is_integer_between(value: Variant, minimum: int, maximum: int) -> bool:
	if value is int:
		return int(value) >= minimum and int(value) <= maximum
	if value is float:
		return is_finite(value) and value >= float(minimum) and value <= float(maximum) and floor(value) == value
	return false


func _is_finite_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _reject(reason: String) -> Dictionary:
	last_error = reason
	return {"accepted": false, "reason": reason, "changed": false}
