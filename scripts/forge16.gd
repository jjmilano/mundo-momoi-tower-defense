class_name Forge16
extends RefCounted
## Reglas puras de gemas y forja sobre ItemInventory. No persiste en disco.

const HERO_IDS: Array[String] = ["archer", "mage", "sentinel"]
const GEM_MAX_RANK: int = 3
const MAX_SAFE_INTEGER: int = 9007199254740991

var gem_definitions: Dictionary = {}
var gem_families: Dictionary = {}
var fusion_recipe: Dictionary = {}
var upgrade_recipe: Dictionary = {}
var reforge_recipe: Dictionary = {}
var catalog_valid: bool = false
var last_error: String = ""


func _init(gem_catalog: Dictionary = {}, recipe_data: Dictionary = {}) -> void:
	catalog_valid = _load_data(gem_catalog, recipe_data)
	if not catalog_valid:
		last_error = "El catálogo de gemas o recetas no tiene una estructura válida."


func _load_data(gem_catalog: Dictionary, recipe_data: Dictionary) -> bool:
	gem_definitions.clear()
	gem_families.clear()
	if int(gem_catalog.get("version", -1)) != 1 or int(recipe_data.get("version", -1)) != 1:
		return false
	var raw_families: Variant = gem_catalog.get("families")
	var raw_definitions: Variant = gem_catalog.get("definitions")
	if not raw_families is Array or not raw_definitions is Array or raw_families.size() != 3 or raw_definitions.size() != 3:
		return false
	for raw_family: Variant in raw_families:
		if not raw_family is Dictionary:
			return false
		var family_id: String = str(raw_family.get("id", ""))
		if family_id.is_empty() or gem_families.has(family_id) or not _nonempty_string(raw_family.get("name")):
			return false
		gem_families[family_id] = raw_family.duplicate(true)
	var seen_definition_families: Dictionary = {}
	for raw_definition: Variant in raw_definitions:
		if not raw_definition is Dictionary or not _valid_gem_definition(raw_definition):
			return false
		var definition_id: String = str(raw_definition["id"])
		if gem_definitions.has(definition_id):
			return false
		gem_definitions[definition_id] = raw_definition.duplicate(true)
		var family_id: String = str(raw_definition["family"])
		if not gem_families.has(family_id) or seen_definition_families.has(family_id):
			return false
		seen_definition_families[family_id] = true
	var raw_fusion: Variant = recipe_data.get("gem_fusion")
	var raw_upgrade: Variant = recipe_data.get("upgrade")
	var raw_reforge: Variant = recipe_data.get("reforge")
	if not raw_fusion is Dictionary or not raw_upgrade is Dictionary or not raw_reforge is Dictionary:
		return false
	if not _is_integer_between(raw_fusion.get("input_count"), 3, 3) or not _is_integer_between(raw_fusion.get("max_rank"), 1, GEM_MAX_RANK) or not _is_integer_between(raw_fusion.get("cost_light"), 0, MAX_SAFE_INTEGER):
		return false
	fusion_recipe = raw_fusion.duplicate(true)
	if not _is_integer_between(raw_upgrade.get("max_level"), 1, 3) or not raw_upgrade.get("cost_by_next_level") is Array or raw_upgrade["cost_by_next_level"].size() != int(raw_upgrade["max_level"]):
		return false
	for cost: Variant in raw_upgrade["cost_by_next_level"]:
		if not _is_integer_between(cost, 1, MAX_SAFE_INTEGER):
			return false
	if not raw_upgrade.get("increments_by_stat") is Dictionary or raw_upgrade["increments_by_stat"].is_empty():
		return false
	for stat_value: Variant in raw_upgrade["increments_by_stat"].keys():
		var increment: Variant = raw_upgrade["increments_by_stat"][stat_value]
		if not _nonempty_string(stat_value) or not _is_finite_number(increment) or float(increment) <= 0.0:
			return false
	upgrade_recipe = raw_upgrade.duplicate(true)
	if not _is_integer_between(raw_reforge.get("cost_light"), 1, MAX_SAFE_INTEGER) or not raw_reforge.get("options") is Array or raw_reforge["options"].size() != 3:
		return false
	var option_ids: Dictionary = {}
	for raw_option: Variant in raw_reforge["options"]:
		if not raw_option is Dictionary or not _valid_reforge_option(raw_option):
			return false
		var option_id: String = str(raw_option["id"])
		if option_ids.has(option_id):
			return false
		option_ids[option_id] = true
	reforge_recipe = raw_reforge.duplicate(true)
	return gem_families.size() == 3 and gem_definitions.size() == 3


func _valid_gem_definition(definition: Dictionary) -> bool:
	for key: String in ["id", "family", "name", "description"]:
		if not _nonempty_string(definition.get(key)):
			return false
	if not definition.get("effects_by_rank") is Array or definition["effects_by_rank"].size() != GEM_MAX_RANK:
		return false
	for effect: Variant in definition["effects_by_rank"]:
		if not _valid_numeric_effect(effect):
			return false
	return true


func _valid_reforge_option(option: Dictionary) -> bool:
	for key: String in ["id", "label", "description"]:
		if not _nonempty_string(option.get(key)):
			return false
	return _valid_numeric_effect(option.get("effect"))


func _valid_numeric_effect(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: String in ["target", "stat"]:
		if not _nonempty_string(value.get(key)):
			return false
	if str(value.get("operation", "")) not in ["add", "multiply", "set"]:
		return false
	return _valid_effect_value(value.get("value"))


func _valid_effect_value(value: Variant) -> bool:
	if value is int or value is float:
		return is_finite(float(value))
	if value is Dictionary and not value.is_empty():
		for nested: Variant in value.values():
			if not _valid_effect_value(nested):
				return false
		return true
	return false


func _nonempty_string(value: Variant) -> bool:
	return value is String and not str(value).strip_edges().is_empty()


func _empty_gem_sockets() -> Dictionary:
	return {"archer": "", "mage": "", "sentinel": ""}


func validate_inventory(inventory: RefCounted) -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	return {"accepted": true, "reason": "", "changed": false}


func _prepare_state(inventory: RefCounted) -> Dictionary:
	if not catalog_valid:
		return _reject("invalid_catalog")
	if inventory == null or not inventory.has_method("export_state") or not inventory.has_method("import_state"):
		return _reject("invalid_inventory")
	var catalog_flag: Variant = inventory.get("catalog_valid")
	if catalog_flag is bool and not bool(catalog_flag):
		return _reject("invalid_inventory")
	var raw_state: Variant = inventory.call("export_state")
	if not raw_state is Dictionary:
		return _reject("invalid_inventory")
	var state: Dictionary = raw_state.duplicate(true)
	if not state.get("inventory") is Array or not state.get("transactions") is Dictionary:
		return _reject("invalid_inventory")
	var has_gems: bool = state.has("gems")
	var has_sockets: bool = state.has("gem_sockets")
	if has_gems != has_sockets:
		return _reject("invalid_gem_state")
	if not has_gems:
		state["gems"] = []
		state["gem_sockets"] = _empty_gem_sockets()
	if not _valid_extension_state(state):
		return _reject("invalid_gem_state")
	return {"accepted": true, "reason": "", "state": state}


func _valid_extension_state(state: Dictionary) -> bool:
	if not state.get("gems") is Array or not state.get("gem_sockets") is Dictionary or not state.get("transactions") is Dictionary:
		return false
	var seen_item_ids: Dictionary = {}
	for item_value: Variant in state["inventory"]:
		if not item_value is Dictionary:
			return false
		var item_id: String = str(item_value.get("instance_id", ""))
		if item_id.is_empty() or seen_item_ids.has(item_id):
			return false
		seen_item_ids[item_id] = true
		if item_value.has("forge_level") and not _is_integer_between(item_value["forge_level"], 0, int(upgrade_recipe.get("max_level", 0))):
			return false
	var gem_by_id: Dictionary = {}
	for gem_value: Variant in state["gems"]:
		if not gem_value is Dictionary or not _valid_gem_instance(gem_value):
			return false
		var gem_id: String = str(gem_value["instance_id"])
		if gem_by_id.has(gem_id) or seen_item_ids.has(gem_id):
			return false
		gem_by_id[gem_id] = gem_value
	var sockets: Dictionary = state["gem_sockets"]
	if sockets.size() != HERO_IDS.size():
		return false
	var socketed_ids: Dictionary = {}
	for hero_id: String in HERO_IDS:
		var gem_id_value: Variant = sockets.get(hero_id)
		if not gem_id_value is String:
			return false
		var gem_id: String = str(gem_id_value)
		if gem_id.is_empty():
			continue
		if not gem_by_id.has(gem_id) or socketed_ids.has(gem_id):
			return false
		socketed_ids[gem_id] = hero_id
	for transaction_id: Variant in state["transactions"].keys():
		if not transaction_id is String or str(transaction_id).strip_edges().is_empty():
			return false
		var receipt: Variant = state["transactions"][transaction_id]
		if not receipt is Dictionary or not receipt.get("kind") is String or not receipt.get("fingerprint") is String or not receipt.get("result") is Dictionary:
			return false
	return true


func _valid_gem_instance(instance: Dictionary) -> bool:
	for key: String in ["instance_id", "definition_id", "acquired_run_id"]:
		if not _nonempty_string(instance.get(key)):
			return false
	if not _is_integer_between(instance.get("rank"), 1, GEM_MAX_RANK) or not _is_integer_between(instance.get("version"), 1, 1):
		return false
	return gem_definitions.has(str(instance["definition_id"]))


func _find_gem(state: Dictionary, instance_id: String) -> Dictionary:
	for gem: Dictionary in state.get("gems", []):
		if str(gem.get("instance_id", "")) == instance_id:
			return gem
	return {}


func _find_item(state: Dictionary, instance_id: String) -> Dictionary:
	for item: Dictionary in state.get("inventory", []):
		if str(item.get("instance_id", "")) == instance_id:
			return item
	return {}


func _socketed_hero_for(state: Dictionary, gem_instance_id: String) -> String:
	for hero_id: String in HERO_IDS:
		if str(state["gem_sockets"].get(hero_id, "")) == gem_instance_id:
			return hero_id
	return ""


func _transaction_context(inventory: RefCounted, transaction_id: String, kind: String, payload: Dictionary) -> Dictionary:
	if not _valid_transaction_id(transaction_id):
		return _reject("invalid_transaction_id")
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	var state: Dictionary = prepared["state"]
	var fingerprint: String = _fingerprint(payload)
	if state["transactions"].has(transaction_id):
		var receipt: Dictionary = state["transactions"][transaction_id]
		if str(receipt.get("kind", "")) != kind or str(receipt.get("fingerprint", "")) != fingerprint:
			return _reject("transaction_conflict")
		var replay: Dictionary = receipt.get("result", {}).duplicate(true)
		replay["accepted"] = true
		replay["reason"] = ""
		replay["duplicate"] = true
		replay["changed"] = false
		return {"accepted": true, "reason": "", "replay": replay, "state": state, "fingerprint": fingerprint}
	return {"accepted": true, "reason": "", "state": state, "fingerprint": fingerprint}


func _commit_transaction(inventory: RefCounted, state: Dictionary, transaction_id: String, kind: String, fingerprint: String, result: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	var receipt_result: Dictionary = result.duplicate(true)
	receipt_result["transaction_id"] = transaction_id
	receipt_result["accepted"] = true
	receipt_result["reason"] = ""
	receipt_result["changed"] = true
	receipt_result["duplicate"] = false
	next["transactions"][transaction_id] = {"kind": kind, "fingerprint": fingerprint, "result": receipt_result.duplicate(true)}
	var import_result: Variant = inventory.call("import_state", next)
	if not import_result is Dictionary or not bool(import_result.get("accepted", false)):
		return _reject("inventory_rejected")
	last_error = ""
	return receipt_result


func _valid_transaction_id(transaction_id: String) -> bool:
	return not transaction_id.is_empty() and transaction_id == transaction_id.strip_edges() and transaction_id.length() <= 160 and not transaction_id.contains("\n") and not transaction_id.contains("\r")


func preview_fusion(inventory: RefCounted, gem_instance_ids: Array, transaction_id: String = "") -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	if gem_instance_ids.size() != int(fusion_recipe.get("input_count", 0)):
		return _reject("fusion_requires_three_gems")
	var ids: Array[String] = []
	for id_value: Variant in gem_instance_ids:
		if not id_value is String or str(id_value).strip_edges().is_empty() or str(id_value) in ids:
			return _reject("invalid_gem_selection")
		ids.append(str(id_value))
	ids.sort()
	var state: Dictionary = prepared["state"]
	var materials: Array[Dictionary] = []
	var first_definition_id: String = ""
	var first_rank: int = 0
	for gem_id: String in ids:
		var gem: Dictionary = _find_gem(state, gem_id)
		if gem.is_empty():
			return _reject("gem_not_owned")
		if not _socketed_hero_for(state, gem_id).is_empty():
			return _reject("gem_equipped")
		if materials.is_empty():
			first_definition_id = str(gem["definition_id"])
			first_rank = int(gem["rank"])
		elif str(gem["definition_id"]) != first_definition_id or int(gem["rank"]) != first_rank:
			return _reject("gems_must_match")
		materials.append(gem.duplicate(true))
	if first_rank >= int(fusion_recipe["max_rank"]):
		return _reject("gem_at_max_rank")
	var output_id: String = "preview:gem:%s:%d" % [first_definition_id, first_rank + 1]
	if not transaction_id.is_empty():
		if not _valid_transaction_id(transaction_id):
			return _reject("invalid_transaction_id")
		output_id = "gem:%s" % transaction_id
	var output_gem: Dictionary = _make_gem(output_id, first_definition_id, first_rank + 1, "forge:%s" % transaction_id)
	var definition: Dictionary = gem_definitions[first_definition_id].duplicate(true)
	var cost: int = int(fusion_recipe["cost_light"])
	last_error = ""
	return {
		"accepted": true,
		"reason": "",
		"action": "fusion",
		"ready_to_confirm": true,
		"can_afford": true,
		"cost_light": cost,
		"light_delta": -cost,
		"materials": materials,
		"consumed_instance_ids": ids,
		"resulting_instance_id": output_id,
		"resulting_gem": {"instance": output_gem, "definition": definition, "effect": effect_for_gem(output_gem)}
	}


func _make_gem(instance_id: String, definition_id: String, rank: int, acquired_run_id: String) -> Dictionary:
	return {"instance_id": instance_id, "definition_id": definition_id, "rank": rank, "acquired_run_id": acquired_run_id, "version": 1}


func fuse_gems(inventory: RefCounted, gem_instance_ids: Array, transaction_id: String) -> Dictionary:
	var ids: Array[String] = []
	for id_value: Variant in gem_instance_ids:
		if not id_value is String:
			return _reject("invalid_gem_selection")
		ids.append(str(id_value))
	ids.sort()
	var payload: Dictionary = {"gem_instance_ids": ids}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "fuse_gems", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var preview: Dictionary = preview_fusion(inventory, ids, transaction_id)
	if not bool(preview.get("accepted", false)):
		return preview
	var state: Dictionary = context["state"]
	for consumed_id: String in preview["consumed_instance_ids"]:
		for index: int in range(state["gems"].size()):
			if str(state["gems"][index].get("instance_id", "")) == consumed_id:
				state["gems"].remove_at(index)
				break
	var output_gem: Dictionary = preview["resulting_gem"]["instance"].duplicate(true)
	if not _find_gem(state, str(output_gem["instance_id"])).is_empty():
		return _reject("gem_instance_conflict")
	state["gems"].append(output_gem)
	preview.erase("ready_to_confirm")
	preview.erase("can_afford")
	return _commit_transaction(inventory, state, transaction_id, "fuse_gems", str(context["fingerprint"]), preview)


func grant_gems(inventory: RefCounted, reward_id: String, run_id: String, entries: Array, transaction_id: String) -> Dictionary:
	var stable_reward_id: String = reward_id.strip_edges()
	var stable_run_id: String = run_id.strip_edges()
	if not _valid_transaction_id(stable_reward_id) or not _valid_transaction_id(stable_run_id) or entries.is_empty() or entries.size() > 32:
		return _reject("invalid_gem_reward")
	var normalized_entries: Array[Dictionary] = []
	for entry_value: Variant in entries:
		if not entry_value is Dictionary:
			return _reject("invalid_gem_reward_item")
		var definition_id: String = str(entry_value.get("definition_id", ""))
		var rank_value: Variant = entry_value.get("rank", 1)
		if not gem_definitions.has(definition_id) or not _is_integer_between(rank_value, 1, GEM_MAX_RANK):
			return _reject("invalid_gem_reward_item")
		normalized_entries.append({"definition_id": definition_id, "rank": int(rank_value)})
	# The milestone is account-stable: a later result cannot mint it again merely because run_id changed.
	var payload: Dictionary = {"reward_id": stable_reward_id, "entries": normalized_entries}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "grant_gems", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var state: Dictionary = context["state"]
	if not state.get("claimed_rewards") is Dictionary:
		return _reject("invalid_reward_state")
	var claim_id: String = "gem_reward:%s" % stable_reward_id
	var fingerprint: String = str(context["fingerprint"])
	if state["claimed_rewards"].has(claim_id):
		if str(state["claimed_rewards"][claim_id]) != fingerprint:
			return _reject("reward_conflict")
		var prior: Dictionary = {}
		for receipt: Variant in state["transactions"].values():
			if receipt is Dictionary and str(receipt.get("kind", "")) == "grant_gems" and str(receipt.get("fingerprint", "")) == fingerprint:
				prior = receipt.get("result", {}).duplicate(true)
				break
		prior["accepted"] = true
		prior["reason"] = ""
		prior["already_claimed"] = true
		prior["duplicate"] = true
		prior["changed"] = false
		last_error = ""
		return prior
	var granted: Array[Dictionary] = []
	for index: int in range(normalized_entries.size()):
		var entry: Dictionary = normalized_entries[index]
		var instance_id: String = "reward_gem:%s:%d" % [stable_reward_id, index]
		if not _find_gem(state, instance_id).is_empty() or not _find_item(state, instance_id).is_empty():
			return _reject("gem_instance_conflict")
		var gem: Dictionary = _make_gem(instance_id, str(entry["definition_id"]), int(entry["rank"]), stable_run_id)
		state["gems"].append(gem)
		granted.append(_gem_display(gem))
	state["claimed_rewards"][claim_id] = fingerprint
	var result: Dictionary = {
		"accepted": true,
		"reason": "",
		"action": "grant_gems",
		"reward_id": stable_reward_id,
		"run_id": stable_run_id,
		"already_claimed": false,
		"granted_gems": granted,
		"light_delta": 0
	}
	return _commit_transaction(inventory, state, transaction_id, "grant_gems", fingerprint, result)


func preview_socket(inventory: RefCounted, hero_id: String, gem_instance_id: String) -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	if hero_id not in HERO_IDS:
		return _reject("invalid_socket")
	var state: Dictionary = prepared["state"]
	var gem: Dictionary = _find_gem(state, gem_instance_id)
	if gem.is_empty():
		return _reject("gem_not_owned")
	var current_hero: String = _socketed_hero_for(state, gem_instance_id)
	if not current_hero.is_empty():
		return _reject("gem_already_socketed")
	var current_gem_id: String = str(state["gem_sockets"].get(hero_id, ""))
	var current_gem: Dictionary = _find_gem(state, current_gem_id) if not current_gem_id.is_empty() else {}
	var next_sockets: Dictionary = state["gem_sockets"].duplicate(true)
	next_sockets[hero_id] = gem_instance_id
	var definition: Dictionary = gem_definitions[str(gem["definition_id"])].duplicate(true)
	last_error = ""
	return {
		"accepted": true,
		"reason": "",
		"action": "socket",
		"ready_to_confirm": true,
		"can_afford": true,
		"cost_light": 0,
		"light_delta": 0,
		"hero_id": hero_id,
		"gem": {"instance": gem.duplicate(true), "definition": definition, "effect": effect_for_gem(gem)},
		"current_gem": _gem_display(current_gem),
		"resulting_sockets": next_sockets
	}


func socket_gem(inventory: RefCounted, hero_id: String, gem_instance_id: String, transaction_id: String) -> Dictionary:
	var payload: Dictionary = {"hero_id": hero_id, "gem_instance_id": gem_instance_id}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "socket_gem", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var preview: Dictionary = preview_socket(inventory, hero_id, gem_instance_id)
	if not bool(preview.get("accepted", false)):
		return preview
	var state: Dictionary = context["state"]
	state["gem_sockets"][hero_id] = gem_instance_id
	preview.erase("ready_to_confirm")
	preview.erase("can_afford")
	return _commit_transaction(inventory, state, transaction_id, "socket_gem", str(context["fingerprint"]), preview)


func preview_unsocket(inventory: RefCounted, hero_id: String) -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	if hero_id not in HERO_IDS:
		return _reject("invalid_socket")
	var state: Dictionary = prepared["state"]
	var gem_id: String = str(state["gem_sockets"].get(hero_id, ""))
	if gem_id.is_empty():
		return _reject("socket_empty")
	var gem: Dictionary = _find_gem(state, gem_id)
	var next_sockets: Dictionary = state["gem_sockets"].duplicate(true)
	next_sockets[hero_id] = ""
	last_error = ""
	return {
		"accepted": true,
		"reason": "",
		"action": "unsocket",
		"ready_to_confirm": true,
		"can_afford": true,
		"cost_light": 0,
		"light_delta": 0,
		"hero_id": hero_id,
		"gem": _gem_display(gem),
		"resulting_sockets": next_sockets
	}


func unsocket_gem(inventory: RefCounted, hero_id: String, transaction_id: String) -> Dictionary:
	var payload: Dictionary = {"hero_id": hero_id}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "unsocket_gem", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var preview: Dictionary = preview_unsocket(inventory, hero_id)
	if not bool(preview.get("accepted", false)):
		return preview
	var state: Dictionary = context["state"]
	state["gem_sockets"][hero_id] = ""
	preview.erase("ready_to_confirm")
	preview.erase("can_afford")
	return _commit_transaction(inventory, state, transaction_id, "unsocket_gem", str(context["fingerprint"]), preview)


func list_gems(inventory: RefCounted) -> Array[Dictionary]:
	var prepared: Dictionary = _prepare_state(inventory)
	var result: Array[Dictionary] = []
	if not bool(prepared.get("accepted", false)):
		return result
	var state: Dictionary = prepared["state"]
	for gem: Dictionary in state["gems"]:
		var displayed: Dictionary = _gem_display(gem)
		displayed["socketed_hero"] = _socketed_hero_for(state, str(gem["instance_id"]))
		result.append(displayed)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_name: String = str(a.get("definition", {}).get("name", ""))
		var b_name: String = str(b.get("definition", {}).get("name", ""))
		if a_name != b_name:
			return a_name.naturalnocasecmp_to(b_name) < 0
		var a_rank: int = int(a.get("instance", {}).get("rank", 1))
		var b_rank: int = int(b.get("instance", {}).get("rank", 1))
		if a_rank != b_rank:
			return a_rank < b_rank
		return str(a.get("instance", {}).get("instance_id", "")) < str(b.get("instance", {}).get("instance_id", ""))
	)
	return result


func build_gem_snapshot(inventory: RefCounted) -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return {}
	var state: Dictionary = prepared["state"]
	var gem_loadouts: Dictionary = {}
	var snapshot_definitions: Dictionary = {}
	for hero_id: String in HERO_IDS:
		var gem_id: String = str(state["gem_sockets"].get(hero_id, ""))
		if gem_id.is_empty():
			gem_loadouts[hero_id] = {}
			continue
		var gem: Dictionary = _find_gem(state, gem_id)
		var display: Dictionary = _gem_display(gem)
		gem_loadouts[hero_id] = display
		var definition: Dictionary = display.get("definition", {})
		snapshot_definitions[str(definition.get("id", ""))] = definition.duplicate(true)
	last_error = ""
	return {"gem_loadouts": gem_loadouts, "gem_definitions": snapshot_definitions}


func _gem_display(gem: Dictionary) -> Dictionary:
	if gem.is_empty():
		return {}
	var definition_id: String = str(gem.get("definition_id", ""))
	var definition: Dictionary = gem_definitions.get(definition_id, {}).duplicate(true)
	return {"instance": gem.duplicate(true), "definition": definition, "effect": effect_for_gem(gem)}


func effect_for_gem(instance: Dictionary) -> Dictionary:
	var definition: Dictionary = gem_definitions.get(str(instance.get("definition_id", "")), {})
	var rank: int = int(instance.get("rank", 0))
	if definition.is_empty() or rank < 1 or rank > GEM_MAX_RANK:
		return {}
	return definition["effects_by_rank"][rank - 1].duplicate(true)


func apply_upgrades_to_snapshot(snapshot: Dictionary) -> Dictionary:
	if not snapshot.get("item_loadouts") is Dictionary or not snapshot.get("item_definitions") is Dictionary:
		last_error = "invalid_item_snapshot"
		return {}
	var result: Dictionary = snapshot.duplicate(true)
	var loadouts: Dictionary = result["item_loadouts"]
	for roster_id: Variant in loadouts.keys():
		if not loadouts[roster_id] is Dictionary:
			last_error = "invalid_item_snapshot"
			return {}
		var loadout: Dictionary = loadouts[roster_id]
		for slot_id: String in ["weapon", "bond"]:
			var piece_value: Variant = loadout.get(slot_id, {})
			if not piece_value is Dictionary or piece_value.is_empty():
				continue
			var piece: Dictionary = piece_value
			var instance: Variant = piece.get("instance", {})
			var definition: Variant = piece.get("definition", {})
			if not instance is Dictionary or not definition is Dictionary or definition.is_empty():
				last_error = "invalid_item_snapshot"
				return {}
			var level_value: Variant = instance.get("forge_level", 0)
			if not _is_integer_between(level_value, 0, int(upgrade_recipe.get("max_level", 0))):
				last_error = "invalid_forge_level"
				return {}
			var level: int = int(level_value)
			if level == 0:
				continue
			var upgraded_definition: Dictionary = definition.duplicate(true)
			var effect: Dictionary = _effective_primary_effect(upgraded_definition, level)
			if effect.is_empty():
				last_error = "unsupported_primary_effect"
				return {}
			upgraded_definition["effect"] = effect
			piece["definition"] = upgraded_definition
			loadout[slot_id] = piece
		loadouts[roster_id] = loadout
	result["item_loadouts"] = loadouts
	last_error = ""
	return result


func preview_upgrade(inventory: RefCounted, instance_id: String, light_balance: int) -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	if not _is_integer_between(light_balance, 0, MAX_SAFE_INTEGER):
		return _reject("invalid_light_balance")
	var state: Dictionary = prepared["state"]
	var instance: Dictionary = _find_item(state, instance_id)
	if instance.is_empty():
		return _reject("item_not_owned")
	var definition: Dictionary = inventory.call("get_definition", str(instance.get("definition_id", "")))
	if definition.is_empty() or bool(definition.get("legacy", false)) or bool(instance.get("legacy", false)):
		return _reject("legacy_item")
	var current_level: int = int(instance.get("forge_level", 0))
	if current_level < 0 or current_level >= int(upgrade_recipe.get("max_level", 0)):
		return _reject("max_upgrade_level")
	var current_effect: Dictionary = _effective_primary_effect(definition, current_level)
	var next_effect: Dictionary = _effective_primary_effect(definition, current_level + 1)
	if current_effect.is_empty() or next_effect.is_empty():
		return _reject("unsupported_primary_effect")
	var cost: int = int(upgrade_recipe["cost_by_next_level"][current_level])
	var next_instance: Dictionary = instance.duplicate(true)
	next_instance["forge_level"] = current_level + 1
	last_error = ""
	return {
		"accepted": true,
		"reason": "",
		"action": "upgrade",
		"ready_to_confirm": light_balance >= cost,
		"can_afford": light_balance >= cost,
		"cost_light": cost,
		"light_delta": -cost,
		"item_id": instance_id,
		"item_name": str(definition.get("name", "")),
		"slot": str(definition.get("slot", "")),
		"affinity": str(definition.get("affinity", "")),
		"rank": int(instance.get("rank", 1)),
		"current_level": current_level,
		"next_level": current_level + 1,
		"current_effect": current_effect,
		"resulting_effect": next_effect,
		"resulting_instance": next_instance
	}


func upgrade_item(inventory: RefCounted, instance_id: String, light_balance: int, transaction_id: String) -> Dictionary:
	var payload: Dictionary = {"instance_id": instance_id}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "upgrade_item", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var preview: Dictionary = preview_upgrade(inventory, instance_id, light_balance)
	if not bool(preview.get("accepted", false)):
		return preview
	if not bool(preview.get("can_afford", false)):
		return _reject_with_data("insufficient_light", preview)
	var state: Dictionary = context["state"]
	var index: int = _item_index(state, instance_id)
	if index < 0:
		return _reject("item_not_owned")
	state["inventory"][index] = preview["resulting_instance"].duplicate(true)
	preview.erase("ready_to_confirm")
	preview.erase("can_afford")
	return _commit_transaction(inventory, state, transaction_id, "upgrade_item", str(context["fingerprint"]), preview)


func _effective_primary_effect(definition: Dictionary, level: int) -> Dictionary:
	var effect_value: Variant = definition.get("effect")
	if not effect_value is Dictionary or not _valid_numeric_effect(effect_value) or str(effect_value.get("operation", "")) != "add" or not (effect_value.get("value") is int or effect_value.get("value") is float):
		return {}
	var effect: Dictionary = effect_value.duplicate(true)
	var stat: String = str(effect.get("stat", ""))
	if not upgrade_recipe.get("increments_by_stat", {}).has(stat):
		return {}
	var increment: float = float(upgrade_recipe["increments_by_stat"][stat])
	effect["value"] = float(effect["value"]) + increment * float(level)
	if floor(float(effect["value"])) == float(effect["value"]):
		effect["value"] = int(round(float(effect["value"])))
	return effect


func _item_index(state: Dictionary, instance_id: String) -> int:
	for index: int in range(state["inventory"].size()):
		if str(state["inventory"][index].get("instance_id", "")) == instance_id:
			return index
	return -1


func preview_reforge(inventory: RefCounted, instance_id: String, affix_index: int, light_balance: int, option_id: String = "") -> Dictionary:
	var prepared: Dictionary = _prepare_state(inventory)
	if not bool(prepared.get("accepted", false)):
		return prepared
	if not _is_integer_between(light_balance, 0, MAX_SAFE_INTEGER):
		return _reject("invalid_light_balance")
	var state: Dictionary = prepared["state"]
	var instance: Dictionary = _find_item(state, instance_id)
	if instance.is_empty():
		return _reject("item_not_owned")
	var definition: Dictionary = inventory.call("get_definition", str(instance.get("definition_id", "")))
	if definition.is_empty() or bool(definition.get("legacy", false)) or bool(instance.get("legacy", false)):
		return _reject("legacy_item")
	var affixes: Variant = instance.get("affixes", [])
	if not affixes is Array or affix_index < 0 or affix_index >= affixes.size():
		return _reject("no_reforgeable_affix")
	var current_affix: Variant = affixes[affix_index]
	if not current_affix is Dictionary or str(current_affix.get("id", "")).is_empty():
		return _reject("invalid_affix")
	var options: Array[Dictionary] = _visible_reforge_options(str(current_affix.get("id", "")))
	if options.size() != 2:
		return _reject("invalid_reforge_options")
	var selected: Dictionary = {}
	if not option_id.is_empty():
		for option: Dictionary in options:
			if str(option["id"]) == option_id:
				selected = option
				break
		if selected.is_empty():
			return _reject("invalid_reforge_option")
	var resulting_instance: Dictionary = {}
	if not selected.is_empty():
		resulting_instance = instance.duplicate(true)
		var next_affixes: Array = affixes.duplicate(true)
		next_affixes[affix_index] = _affix_from_option(selected)
		resulting_instance["affixes"] = next_affixes
	var cost: int = int(reforge_recipe.get("cost_light", 0))
	last_error = ""
	return {
		"accepted": true,
		"reason": "",
		"action": "reforge",
		"ready_to_confirm": light_balance >= cost and not selected.is_empty(),
		"can_afford": light_balance >= cost,
		"cost_light": cost,
		"light_delta": -cost,
		"item_id": instance_id,
		"slot": str(definition.get("slot", "")),
		"affinity": str(definition.get("affinity", "")),
		"rank": int(instance.get("rank", 1)),
		"affix_index": affix_index,
		"current_affix": current_affix.duplicate(true),
		"options": options,
		"selected_option": selected.duplicate(true),
		"resulting_instance": resulting_instance
	}


func _visible_reforge_options(current_affix_id: String) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for option: Variant in reforge_recipe.get("options", []):
		if not option is Dictionary or str(option.get("id", "")) == current_affix_id:
			continue
		options.append(option.duplicate(true))
		if options.size() >= 2:
			break
	return options


func _affix_from_option(option: Dictionary) -> Dictionary:
	return {"id": str(option["id"]), "label": str(option["label"]), "description": str(option["description"]), "effect": option["effect"].duplicate(true)}


func reforge_item(inventory: RefCounted, instance_id: String, affix_index: int, option_id: String, light_balance: int, transaction_id: String) -> Dictionary:
	var payload: Dictionary = {"instance_id": instance_id, "affix_index": affix_index, "option_id": option_id}
	var context: Dictionary = _transaction_context(inventory, transaction_id, "reforge_item", payload)
	if not bool(context.get("accepted", false)):
		return context
	if context.has("replay"):
		last_error = ""
		return context["replay"]
	var preview: Dictionary = preview_reforge(inventory, instance_id, affix_index, light_balance, option_id)
	if not bool(preview.get("accepted", false)):
		return preview
	if not bool(preview.get("can_afford", false)):
		return _reject_with_data("insufficient_light", preview)
	var state: Dictionary = context["state"]
	var index: int = _item_index(state, instance_id)
	if index < 0:
		return _reject("item_not_owned")
	state["inventory"][index] = preview["resulting_instance"].duplicate(true)
	preview.erase("ready_to_confirm")
	preview.erase("can_afford")
	return _commit_transaction(inventory, state, transaction_id, "reforge_item", str(context["fingerprint"]), preview)


func _reject_with_data(reason: String, source: Dictionary) -> Dictionary:
	var result: Dictionary = source.duplicate(true)
	result["accepted"] = false
	result["reason"] = reason
	result["changed"] = false
	last_error = reason
	return result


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
