class_name TreeProgression16
extends RefCounted
## Pure rules: the caller owns currency, transaction receipts and persistence.
const DATA_PATH := "res://data/tree_progress16.json"
var definitions: Dictionary = {}
var valid := false

func _init() -> void:
	if not FileAccess.file_exists(DATA_PATH): return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not raw is Dictionary or int(raw.get("version", -1)) != 1 or not raw.get("branches") is Array: return
	for entry: Variant in raw.branches:
		if not entry is Dictionary: return
		var id: String = str(entry.get("id", ""))
		var rank_max: int = int(entry.get("maximum_rank", 0))
		if id.is_empty() or definitions.has(id) or rank_max <= 0 or not entry.get("costs") is Array or entry.costs.size() != rank_max: return
		for cost: Variant in entry.costs:
			if typeof(cost) not in [TYPE_INT, TYPE_FLOAT] or int(cost) <= 0 or float(cost) != float(int(cost)): return
		definitions[id] = entry.duplicate(true)
	valid = not definitions.is_empty()

func validate_ranks(ranks: Variant) -> bool:
	if not valid or not ranks is Dictionary: return false
	for id: Variant in ranks:
		if not definitions.has(str(id)): return false
		var value: Variant = ranks[id]
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or float(value) != float(int(value)) or int(value) < 0 or int(value) > int(definitions[str(id)].maximum_rank): return false
	return true

func preview(ranks: Dictionary, id: String, balance: int) -> Dictionary:
	if not validate_ranks(ranks) or not definitions.has(id) or balance < 0: return {"ok": false, "reason": "invalid_state"}
	var definition: Dictionary = definitions[id]
	var current: int = int(ranks.get(id, 0))
	if current >= int(definition.maximum_rank): return {"ok": false, "reason": "maximum_rank"}
	var cost: int = int(definition.costs[current])
	return {"ok": true, "affordable": balance >= cost, "id": id, "current_rank": current, "next_rank": current + 1, "cost": cost, "name": definition.name, "description": definition.description}

func purchase(ranks: Dictionary, id: String, balance: int) -> Dictionary:
	var offer := preview(ranks, id, balance)
	if not bool(offer.get("ok", false)): return offer
	if not bool(offer.affordable): return {"ok": false, "reason": "insufficient_light"}
	var next: Dictionary = ranks.duplicate(true)
	next[id] = int(offer.next_rank)
	return {"ok": true, "ranks": next, "light_delta": -int(offer.cost), "id": id, "rank": int(offer.next_rank)}

func modifiers(ranks: Dictionary) -> Dictionary:
	if not validate_ranks(ranks): return {}
	var result := {"core_health_multiplier": 1.0, "basic_damage_multiplier": 1.0, "ability_cooldown_multiplier": 1.0}
	for id: String in definitions:
		var definition: Dictionary = definitions[id]
		var stat: String = str(definition.stat)
		if result.has(stat): result[stat] = float(result[stat]) + float(definition.per_rank) * int(ranks.get(id, 0))
	return result
