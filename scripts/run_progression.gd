extends RefCounted
## Progreso temporal de una defensa. No aplica daño, curación ni efectos al combate.

const DATA_PATH: String = "res://data/run_upgrades.json"
const DEFAULT_MAXIMUM_LEVEL: int = 12
const DEFAULT_OFFER_SIZE: int = 3
const FALLBACK_HEAL: String = "fallback_heal_tree"
const FALLBACK_BARRIER: String = "fallback_barrier_guardian"
const FALLBACK_SQUAD_BARRIER: String = "fallback_barrier_squad"

var last_error: String = ""
var _is_configured: bool = false
var _data: Dictionary = {}
var _upgrade_defs: Dictionary = {}
var _evolution_defs: Dictionary = {}
var _fallback_defs: Dictionary = {}
var _xp_costs: Array[int] = []
var _maximum_level: int = DEFAULT_MAXIMUM_LEVEL
var _offer_size: int = DEFAULT_OFFER_SIZE
var _level: int = 1
var _xp_total: int = 0
var _last_wave_index: int = 0
var _seed: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _roster: Array[Dictionary] = []
var _addons: Array[Dictionary] = []
var _ranks: Dictionary = {}
var _unlocked_evolutions: Dictionary = {}
var _enemy_xp_claims: Dictionary = {}
var _rewarded_waves: Dictionary = {}
var _rewarded_encounters: Dictionary = {}
var _pending_choices: Array[Dictionary] = []
var _events: Array[Dictionary] = []
var _decision_sequence: int = 0
var _combat_context_known: bool = false
var _core_heal_available: bool = true
var _barrier_available: bool = true


func configure(roster: Array, addons: Array, seed: int) -> bool:
	_reset_run()
	_seed = seed
	_rng = RandomNumberGenerator.new()
	_rng.seed = int(posmod(seed, 2147483647)) + 104729
	if not _load_data():
		return false
	_normalize_roster(roster)
	_normalize_addons(addons)
	if _roster.is_empty():
		last_error = "La progresión requiere al menos un guardián activo."
		return false
	_is_configured = true
	return true


func gain_xp(enemy_id: Variant, amount: int) -> bool:
	if not _is_configured or amount <= 0 or enemy_id == null:
		return false
	var claim_key: String = "%d:%s" % [typeof(enemy_id), str(enemy_id)]
	if _enemy_xp_claims.has(claim_key):
		return false
	_enemy_xp_claims[claim_key] = amount
	_xp_total += amount
	_queue_reached_levels()
	return true


func request_wave_reward(wave_index: int) -> bool:
	return request_encounter_reward("chapter:%02d" % wave_index, "chapter", wave_index)


func request_encounter_reward(encounter_id: String, encounter_kind: String, chapter_index: int = -1) -> bool:
	if not _is_configured or encounter_id.is_empty() or encounter_kind not in ["chapter", "elite", "boss"]:
		return false
	if chapter_index < -1 or _rewarded_encounters.has(encounter_id):
		return false
	if encounter_kind == "chapter" and (chapter_index < 0 or _rewarded_waves.has(chapter_index)):
		return false
	_rewarded_encounters[encounter_id] = {"kind": encounter_kind, "chapter_index": chapter_index}
	if encounter_kind == "chapter":
		_rewarded_waves[chapter_index] = true
	_last_wave_index = maxi(_last_wave_index, chapter_index)
	_enqueue_ticket("wave_reward", _level, chapter_index, false, encounter_id, encounter_kind)
	_events.append({"type": "encounter_reward_queued", "encounter_id": encounter_id, "encounter_kind": encounter_kind, "chapter_index": chapter_index})
	return true


func set_combat_context(context: Dictionary) -> bool:
	if not _is_configured:
		return false
	var core_max: float = float(context.get("core_max", 0.0))
	var core: float = float(context.get("core", core_max))
	if core_max <= 0.0 or is_nan(core_max) or is_inf(core_max) or is_nan(core) or is_inf(core):
		return false
	core = clampf(core, 0.0, core_max)
	var next_heal_available: bool = core < core_max
	var barrier_hp: float = float(context.get("barrier_hp", 0.0))
	var barrier_remaining: float = float(context.get("barrier_remaining", 0.0))
	if is_nan(barrier_hp) or is_inf(barrier_hp): barrier_hp = 0.0
	if is_nan(barrier_remaining) or is_inf(barrier_remaining): barrier_remaining = 0.0
	var barrier_definition: Dictionary = _fallback_defs.get(FALLBACK_BARRIER, {})
	var barrier_effect: Dictionary = barrier_definition.get("effect", {})
	var barrier_capacity: float = core_max * float(barrier_effect.get("amount_ratio", 0.1))
	var barrier_duration: float = float(barrier_effect.get("duration_s", 10.0))
	var next_barrier_available: bool = barrier_hp < barrier_capacity or barrier_remaining < barrier_duration
	var eligibility_changed: bool = not _combat_context_known or next_heal_available != _core_heal_available or next_barrier_available != _barrier_available
	_combat_context_known = true
	_core_heal_available = next_heal_available
	_barrier_available = next_barrier_available
	if eligibility_changed:
		_refresh_pending_fallback_eligibility()
	return eligibility_changed


func get_state() -> Dictionary:
	if _is_configured:
		_materialize_current_choice()
	var xp_at_level_start: int = _xp_spent_for_level(_level)
	var xp_current: int = maxi(0, _xp_total - xp_at_level_start)
	var xp_to_next: int = 0
	if _is_configured and _level < _maximum_level and _xp_costs.size() >= _level:
		xp_to_next = _xp_costs[_level - 1]
	var pending: Array[Dictionary] = []
	for choice: Dictionary in _pending_choices:
		pending.append(choice.duplicate(true))
	var current_choice: Dictionary = pending[0] if not pending.is_empty() else {}
	return {
		"configured": _is_configured,
		"valid": _is_configured,
		"last_error": last_error,
		"run_seed": _seed,
		"run_level": _level,
		"level": _level,
		"maximum_level": _maximum_level,
		"xp_total": _xp_total,
		"xp_current": xp_current,
		"xp_into_level": xp_current,
		"xp_to_next": xp_to_next,
		"xp_for_next_level": xp_to_next,
		"wave": _last_wave_index,
		"rewarded_encounters": _rewarded_encounters.keys(),
		"roster": _roster.duplicate(true),
		"addons": _addons.duplicate(true),
		"pending_choices": pending,
		"current_choice": current_choice,
		"upgrade_ranks": _ranks.duplicate(true),
		"unlocked_evolutions": _unlocked_evolutions.keys(),
		"event_log": _events.duplicate(true)
	}


func choose_upgrade(choice_id: String, option_id: String) -> Dictionary:
	if not _is_configured:
		return _rejected("not_configured")
	_materialize_current_choice()
	if _pending_choices.is_empty():
		return _rejected("no_pending_choice")
	var choice: Dictionary = _pending_choices[0]
	if str(choice.get("choice_id", "")) != choice_id:
		return _rejected("choice_not_current")
	var selected: Dictionary = {}
	for option: Dictionary in choice.get("options", []):
		if str(option.get("option_id", "")) == option_id:
			selected = option
			break
	if selected.is_empty():
		return _rejected("option_not_offered")
	if not _option_still_eligible(choice, selected):
		return _rejected("option_no_longer_eligible")
	_pending_choices.pop_front()
	var event: Dictionary = _apply_selected_option(choice, selected)
	_events.append(event.duplicate(true))
	_invalidate_pending_options()
	_materialize_current_choice()
	return {"accepted": true, "event": event.duplicate(true)}


func skip_choice(choice_id: String) -> Dictionary:
	if not _is_configured:
		return _rejected("not_configured")
	_materialize_current_choice()
	if _pending_choices.is_empty():
		return _rejected("no_pending_choice")
	var choice: Dictionary = _pending_choices[0]
	if str(choice.get("choice_id", "")) != choice_id:
		return _rejected("choice_not_current")
	_pending_choices.pop_front()
	var event: Dictionary = {
		"type": "choice_skipped",
		"choice_id": choice_id,
		"source": str(choice.get("source", "")),
		"level": int(choice.get("level", _level)),
		"wave_index": int(choice.get("wave_index", -1))
	}
	_events.append(event.duplicate(true))
	_materialize_current_choice()
	return {"accepted": true, "event": event.duplicate(true)}


func get_modifiers(instance_id: String) -> Dictionary:
	var result: Dictionary = {}
	if not _is_configured or instance_id.is_empty():
		return result
	var definition_id: String = _definition_for_target(instance_id)
	var upgrade_counts: Dictionary = {}
	for upgrade_id: String in _upgrade_defs.keys():
		var definition: Dictionary = _upgrade_defs[upgrade_id]
		var scope: String = str(definition.get("recipient_scope", "unit"))
		var target_id: String = "squad" if scope == "squad" else instance_id
		if scope == "squad" and definition_id not in ["squad", "archer", "mage", "sentinel"]:
			continue
		if scope == "unit" and str(definition.get("definition_id", "")) != definition_id:
			continue
		if scope == "addon" and str(definition.get("definition_id", "")) != definition_id:
			continue
		var rank: int = _rank_for(upgrade_id, target_id)
		if rank <= 0:
			continue
		upgrade_counts[upgrade_id] = rank
		var values: Dictionary = definition.get("rank_values", {})
		_match_upgrade_modifiers(result, upgrade_id, rank, values)
	if not upgrade_counts.is_empty():
		result["upgrade_ranks"] = upgrade_counts
	var volley_evolution_key: String = _rank_key("evolution_archer_triple_volley", instance_id)
	if _unlocked_evolutions.has(volley_evolution_key):
		var volley_definition: Dictionary = _evolution_defs.get("evolution_archer_triple_volley", {})
		result["volley_evolution"] = volley_definition.get("effect", {}).duplicate(true)
	var roots_evolution_key: String = _rank_key("evolution_roots_death_slow", instance_id)
	if _unlocked_evolutions.has(roots_evolution_key):
		var roots_definition: Dictionary = _evolution_defs.get("evolution_roots_death_slow", {})
		result["roots_death_slow"] = roots_definition.get("effect", {}).duplicate(true)
	var ward_rebuff_key: String = _rank_key("evolution_sentinel_ward_rebuff", instance_id)
	if _unlocked_evolutions.has(ward_rebuff_key):
		var ward_rebuff_definition: Dictionary = _evolution_defs.get("evolution_sentinel_ward_rebuff", {})
		result["sentinel_ward_rebuff"] = ward_rebuff_definition.get("effect", {}).duplicate(true)
	return result


func _reset_run() -> void:
	last_error = ""
	_is_configured = false
	_data.clear()
	_upgrade_defs.clear()
	_evolution_defs.clear()
	_fallback_defs.clear()
	_xp_costs.clear()
	_maximum_level = DEFAULT_MAXIMUM_LEVEL
	_offer_size = DEFAULT_OFFER_SIZE
	_level = 1
	_xp_total = 0
	_last_wave_index = 0
	_seed = 0
	_roster.clear()
	_addons.clear()
	_ranks.clear()
	_unlocked_evolutions.clear()
	_enemy_xp_claims.clear()
	_rewarded_waves.clear()
	_rewarded_encounters.clear()
	_pending_choices.clear()
	_events.clear()
	_decision_sequence = 0
	_combat_context_known = false
	_core_heal_available = true
	_barrier_available = true


func _load_data() -> bool:
	if not FileAccess.file_exists(DATA_PATH):
		last_error = "No existe %s." % DATA_PATH
		return false
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		last_error = "No se pudo leer %s." % DATA_PATH
		return false
	var parser: JSON = JSON.new()
	var parse_error: Error = parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not parser.data is Dictionary:
		last_error = "run_upgrades.json no contiene JSON válido."
		return false
	_data = parser.data
	var progression: Dictionary = _data.get("progression", {})
	var costs: Variant = progression.get("xp_costs_to_next_level", [])
	if not costs is Array:
		last_error = "Falta la tabla de costes incrementales de nivel."
		return false
	for value: Variant in costs:
		if (not value is int and not value is float) or not is_finite(float(value)) or int(value) <= 0 or floor(float(value)) != float(value):
			last_error = "Los costes de XP deben ser enteros positivos."
			return false
		_xp_costs.append(int(value))
	_maximum_level = int(progression.get("maximum_level", DEFAULT_MAXIMUM_LEVEL))
	_level = int(progression.get("starting_level", 1))
	_offer_size = int(progression.get("offer_size", DEFAULT_OFFER_SIZE))
	if _level < 1 or _maximum_level < _level or _offer_size < 1 or _xp_costs.size() != _maximum_level - _level:
		last_error = "Configuración de progresión incompatible: niveles %d–%d, %d costes y %d opciones." % [_level, _maximum_level, _xp_costs.size(), _offer_size]
		return false
	var upgrades: Variant = _data.get("upgrades", [])
	var evolutions: Variant = _data.get("evolutions", [])
	var fallbacks: Variant = _data.get("fallbacks", [])
	if not upgrades is Array or not evolutions is Array or not fallbacks is Array:
		last_error = "Las listas de mejoras, evoluciones y fallback deben ser arreglos."
		return false
	for item: Variant in upgrades:
		if not _is_valid_definition(item, "upgrade"):
			return false
		_upgrade_defs[str(item["id"])] = item.duplicate(true)
	for item: Variant in evolutions:
		if not _is_valid_definition(item, "evolution"):
			return false
		_evolution_defs[str(item["id"])] = item.duplicate(true)
	for item: Variant in fallbacks:
		if not _is_valid_definition(item, "fallback"):
			return false
		_fallback_defs[str(item["id"])] = item.duplicate(true)
	if _upgrade_defs.is_empty() or not _fallback_defs.has(FALLBACK_HEAL) or not _fallback_defs.has(FALLBACK_BARRIER) or not _fallback_defs.has(FALLBACK_SQUAD_BARRIER):
		last_error = "La tabla debe contener mejoras y los tres fallback esperados."
		return false
	for evolution_id: String in _evolution_defs.keys():
		var requirements: Dictionary = _evolution_defs[evolution_id].get("requires", {})
		if requirements.is_empty():
			last_error = "La evolución %s no declara requisitos." % evolution_id
			return false
		for required_upgrade: String in requirements.keys():
			if not _upgrade_defs.has(required_upgrade):
				last_error = "La evolución %s requiere la mejora desconocida %s." % [evolution_id, required_upgrade]
				return false
			if int(requirements[required_upgrade]) > int(_upgrade_defs[required_upgrade].get("max_rank", 0)):
				last_error = "La evolución %s exige un rango inalcanzable de %s." % [evolution_id, required_upgrade]
				return false
	return true


func _is_valid_definition(value: Variant, kind: String) -> bool:
	if not value is Dictionary:
		last_error = "Definición de %s inválida." % kind
		return false
	var item: Dictionary = value
	var item_id: String = str(item.get("id", ""))
	if item_id.is_empty() or str(item.get("name", "")).is_empty() or str(item.get("effect_text", "")).is_empty():
		last_error = "Cada definición de %s requiere ID, nombre y efecto." % kind
		return false
	if kind in ["upgrade", "evolution"] and str(item.get("definition_id", "")).is_empty() and str(item.get("recipient_scope", "")) != "squad":
		last_error = "La definición %s requiere un destinatario." % item_id
		return false
	if kind == "upgrade" and (int(item.get("max_rank", 0)) <= 0 or not item.get("rank_values", {}) is Dictionary):
		last_error = "La mejora %s no define rangos válidos." % item_id
		return false
	return true


func _normalize_roster(roster: Array) -> void:
	var used_ids: Dictionary = {}
	for index: int in range(roster.size()):
		var entry: Variant = roster[index]
		var definition_id: String = ""
		var instance_id: String = ""
		if entry is Dictionary:
			definition_id = str(entry.get("definition_id", entry.get("unit_id", "")))
			instance_id = str(entry.get("roster_instance_id", entry.get("instance_id", "")))
		elif entry is String:
			definition_id = str(entry)
			instance_id = "run:%s:%d" % [definition_id, index + 1]
		if definition_id not in ["archer", "mage", "sentinel"]:
			continue
		if instance_id.is_empty():
			instance_id = "run:%s:%d" % [definition_id, index + 1]
		if used_ids.has(instance_id):
			instance_id = "%s#%d" % [instance_id, index + 1]
		used_ids[instance_id] = true
		_roster.append({"roster_instance_id": instance_id, "definition_id": definition_id})


func _normalize_addons(addons: Array) -> void:
	for index: int in range(addons.size()):
		var entry: Variant = addons[index]
		var addon_id: String = ""
		var instance_id: String = ""
		if entry is Dictionary:
			addon_id = str(entry.get("addon_id", entry.get("definition_id", "")))
			instance_id = str(entry.get("addon_instance_id", entry.get("instance_id", "")))
		elif entry is String:
			addon_id = str(entry)
		if addon_id not in ["thorn", "frost"]:
			continue
		if instance_id.is_empty():
			instance_id = "run:addon:%s:%d" % [addon_id, index + 1]
		_addons.append({"addon_instance_id": instance_id, "definition_id": addon_id})


func _queue_reached_levels() -> void:
	while _level < _maximum_level and _xp_total >= _xp_spent_for_level(_level + 1):
		_level += 1
		_enqueue_ticket("level_up", _level, -1, true)


func _xp_spent_for_level(level: int) -> int:
	var spent: int = 0
	var levels_to_count: int = clampi(level - 1, 0, _xp_costs.size())
	for index: int in range(levels_to_count):
		spent += _xp_costs[index]
	return spent


func _enqueue_ticket(source: String, level: int, wave_index: int, before_wave_rewards: bool, encounter_id: String = "", encounter_kind: String = "") -> void:
	_decision_sequence += 1
	var ticket: Dictionary = {
		"choice_id": "run:%d:decision:%04d" % [_seed, _decision_sequence],
		"source": source,
		"level": level,
		"wave_index": wave_index,
		"encounter_id": encounter_id,
		"encounter_kind": encounter_kind,
		"options": [],
		"materialized": false
	}
	if before_wave_rewards:
		var insert_at: int = _pending_choices.size()
		for index: int in range(_pending_choices.size()):
			if str(_pending_choices[index].get("source", "")) == "wave_reward":
				insert_at = index
				break
		_pending_choices.insert(insert_at, ticket)
		_invalidate_pending_options()
	else:
		_pending_choices.append(ticket)


func _materialize_current_choice() -> void:
	while not _pending_choices.is_empty():
		if bool(_pending_choices[0].get("materialized", false)):
			return
		var choice: Dictionary = _pending_choices[0]
		var options: Array[Dictionary] = _build_options(choice)
		if options.is_empty():
			_pending_choices.pop_front()
			_record_choice_auto_skip(choice)
			continue
		choice["options"] = options
		choice["materialized"] = true
		_pending_choices[0] = choice
		_events.append({
			"type": "choice_offered",
			"choice_id": str(choice.get("choice_id", "")),
			"source": str(choice.get("source", "")),
			"level": int(choice.get("level", _level)),
			"wave_index": int(choice.get("wave_index", -1)),
			"encounter_id": str(choice.get("encounter_id", "")),
			"encounter_kind": str(choice.get("encounter_kind", "")),
			"option_count": options.size()
		})
		return


func _build_options(choice: Dictionary) -> Array[Dictionary]:
	var source: String = str(choice.get("source", ""))
	var candidates: Array[Dictionary] = []
	var evolution_candidates: Array[Dictionary] = []
	for upgrade_id: String in _upgrade_defs.keys():
		var definition: Dictionary = _upgrade_defs[upgrade_id]
		for recipient: Dictionary in _recipients_for(definition):
			var recipient_id: String = str(recipient.get("target_instance_id", ""))
			var rank: int = _rank_for(upgrade_id, recipient_id)
			var maximum: int = int(definition.get("max_rank", 1))
			if rank >= maximum:
				continue
			var weight: int = int(definition.get("base_weight", 1)) * (2 if rank > 0 else 1)
			candidates.append(_make_option_seed(upgrade_id, definition, recipient, rank, maximum, weight, "upgrade"))
	# A completed recipe is meaningful at the next decision, including a level-up.
	# Limiting it to chapter rewards made evolutions almost unreachable in a short run.
	if source in ["wave_reward", "level_up"]:
		for evolution_id: String in _evolution_defs.keys():
			var evolution: Dictionary = _evolution_defs[evolution_id]
			for recipient: Dictionary in _recipients_for(evolution):
				var target_id: String = str(recipient.get("target_instance_id", ""))
				var evolution_key: String = _rank_key(evolution_id, target_id)
				if _unlocked_evolutions.has(evolution_key) or not _evolution_recipe_met(evolution, target_id):
					continue
				var option: Dictionary = _make_option_seed(evolution_id, evolution, recipient, 0, 1, 1, "evolution")
				option["category"] = "evolution"
				evolution_candidates.append(option)
		candidates.append_array(evolution_candidates)
	var fallbacks: Array[Dictionary] = _fallback_candidates()
	candidates.append_array(fallbacks)
	var selected: Array[Dictionary] = []
	var selected_keys: Dictionary = {}
	for option: Dictionary in evolution_candidates:
		if selected.size() >= _offer_size:
			break
		selected.append(option)
		selected_keys[_candidate_key(option)] = true
	if selected.is_empty():
		var behaviors: Array[Dictionary] = []
		for option: Dictionary in candidates:
			if str(option.get("category", "")) in ["upgrade", "evolution"]:
				behaviors.append(option)
		if not behaviors.is_empty():
			var guaranteed: Dictionary = _draw_weighted(behaviors)
			selected.append(guaranteed)
			selected_keys[_candidate_key(guaranteed)] = true
	while selected.size() < _offer_size:
		var remaining: Array[Dictionary] = []
		for option: Dictionary in candidates:
			if not selected_keys.has(_candidate_key(option)) and not _duplicates_nonstacking_fallback(option, selected):
				remaining.append(option)
		if remaining.is_empty():
			break
		var picked: Dictionary = _draw_weighted(remaining)
		selected.append(picked)
		selected_keys[_candidate_key(picked)] = true
	var result: Array[Dictionary] = []
	for index: int in range(selected.size()):
		var option: Dictionary = selected[index].duplicate(true)
		option["option_id"] = "%s:option:%02d" % [str(choice.get("choice_id", "")), index + 1]
		option.erase("category")
		result.append(option)
	return result


func _make_option_seed(item_id: String, definition: Dictionary, recipient: Dictionary, rank: int, maximum: int, weight: int, category: String) -> Dictionary:
	var target_id: String = str(recipient.get("target_instance_id", ""))
	var target_definition_id: String = str(recipient.get("target_definition_id", ""))
	var scope: String = str(recipient.get("recipient_scope", definition.get("recipient_scope", "unit")))
	var result: Dictionary = {
		"upgrade_id": item_id,
		"target_instance_id": target_id,
		"target_definition_id": target_definition_id,
		"recipient_scope": scope,
		"recipient_name": str(recipient.get("recipient_name", target_id)),
		"rank": rank,
		"max_rank": maximum,
		"weight": weight,
		"name": str(definition.get("name", item_id)),
		"description": str(definition.get("effect_text", "")),
		"effect_text": str(definition.get("effect_text", "")),
		"category": category
	}
	if category == "evolution":
		result["rank"] = 0
		result["max_rank"] = 1
	return result


func _recipients_for(definition: Dictionary) -> Array[Dictionary]:
	var scope: String = str(definition.get("recipient_scope", "unit"))
	var required_definition: String = str(definition.get("definition_id", ""))
	var recipients: Array[Dictionary] = []
	if scope == "unit":
		for entry: Dictionary in _roster:
			if str(entry.get("definition_id", "")) == required_definition:
				recipients.append({
					"target_instance_id": str(entry.get("roster_instance_id", "")),
					"target_definition_id": required_definition,
					"recipient_scope": "unit",
					"recipient_name": str(entry.get("roster_instance_id", required_definition))
				})
		return recipients
	if scope == "addon":
		for entry: Dictionary in _addons:
			if str(entry.get("definition_id", "")) == required_definition:
				recipients.append({
					"target_instance_id": str(entry.get("addon_instance_id", "")),
					"target_definition_id": required_definition,
					"recipient_scope": "addon",
					"recipient_name": str(entry.get("addon_instance_id", required_definition))
				})
		return recipients
	if scope == "squad" and not _roster.is_empty():
		recipients.append({"target_instance_id": "squad", "target_definition_id": "squad", "recipient_scope": "squad", "recipient_name": "Escuadrón"})
	if scope == "tree":
		recipients.append({"target_instance_id": "tree", "target_definition_id": "tree", "recipient_scope": "tree", "recipient_name": "Árbol"})
	return recipients


func _fallback_candidates() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var heal_definition: Dictionary = _fallback_defs.get(FALLBACK_HEAL, {})
	if _core_heal_available and not heal_definition.is_empty():
		result.append(_make_option_seed(FALLBACK_HEAL, heal_definition, {"target_instance_id": "tree", "target_definition_id": "tree", "recipient_scope": "tree", "recipient_name": "Árbol"}, 0, 1, 1, "fallback"))
	var barrier_definition: Dictionary = _fallback_defs.get(FALLBACK_BARRIER, {})
	if _barrier_available and not barrier_definition.is_empty():
		result.append(_make_option_seed(FALLBACK_BARRIER, barrier_definition, {"target_instance_id": "tree", "target_definition_id": "tree", "recipient_scope": "tree", "recipient_name": "Árbol"}, 0, 1, 1, "fallback"))
	var squad_barrier: Dictionary = _fallback_defs.get(FALLBACK_SQUAD_BARRIER, {})
	if _barrier_available and not squad_barrier.is_empty() and not _roster.is_empty():
		result.append(_make_option_seed(FALLBACK_SQUAD_BARRIER, squad_barrier, {"target_instance_id": "squad", "target_definition_id": "squad", "recipient_scope": "squad", "recipient_name": "Escuadrón"}, 0, 1, 1, "fallback"))
	return result


func _duplicates_nonstacking_fallback(option: Dictionary, selected: Array[Dictionary]) -> bool:
	if str(option.get("category", "")) != "fallback":
		return false
	var definition: Dictionary = _fallback_defs.get(str(option.get("upgrade_id", "")), {})
	var effect: Dictionary = definition.get("effect", {})
	if bool(effect.get("stackable", true)):
		return false
	var effect_key: String = "%s|%s" % [str(effect.get("effect_id", "")), str(effect.get("basis", ""))]
	if effect_key == "|":
		return false
	for picked: Dictionary in selected:
		if str(picked.get("category", "")) != "fallback":
			continue
		var picked_definition: Dictionary = _fallback_defs.get(str(picked.get("upgrade_id", "")), {})
		var picked_effect: Dictionary = picked_definition.get("effect", {})
		if bool(picked_effect.get("stackable", true)):
			continue
		var picked_key: String = "%s|%s" % [str(picked_effect.get("effect_id", "")), str(picked_effect.get("basis", ""))]
		if picked_key == effect_key:
			return true
	return false


func _refresh_pending_fallback_eligibility() -> void:
	for index: int in range(_pending_choices.size() - 1, -1, -1):
		var choice: Dictionary = _pending_choices[index]
		if not bool(choice.get("materialized", false)):
			continue
		var old_options: Array = choice.get("options", [])
		var new_options: Array[Dictionary] = []
		var seen_nonstacking_effects: Dictionary = {}
		var has_heal: bool = false
		var has_barrier: bool = false
		var changed: bool = false
		for raw_option: Variant in old_options:
			if not raw_option is Dictionary:
				continue
			var option: Dictionary = raw_option
			var item_id: String = str(option.get("upgrade_id", ""))
			if item_id == FALLBACK_HEAL and not _core_heal_available:
				changed = true
				continue
			if _is_barrier_fallback(item_id) and not _barrier_available:
				changed = true
				continue
			if item_id == FALLBACK_HEAL:
				has_heal = true
			if _is_barrier_fallback(item_id):
				has_barrier = true
			if _fallback_defs.has(item_id):
				var effect: Dictionary = _fallback_defs[item_id].get("effect", {})
				if not bool(effect.get("stackable", true)):
					var effect_key: String = "%s|%s" % [str(effect.get("effect_id", "")), str(effect.get("basis", ""))]
					if seen_nonstacking_effects.has(effect_key):
						changed = true
						continue
					seen_nonstacking_effects[effect_key] = true
			new_options.append(option)
		if _core_heal_available and not has_heal and new_options.size() < _offer_size:
			var heal_option: Dictionary = _make_fallback_option(FALLBACK_HEAL, choice, new_options)
			if not heal_option.is_empty():
				new_options.append(heal_option)
				changed = true
		if _barrier_available and not has_barrier and new_options.size() < _offer_size:
			var barrier_option: Dictionary = _make_fallback_option(FALLBACK_BARRIER, choice, new_options)
			if not barrier_option.is_empty():
				new_options.append(barrier_option)
				changed = true
		if not changed:
			continue
		choice["options"] = new_options
		_pending_choices[index] = choice
		_update_choice_offer_count(str(choice.get("choice_id", "")), new_options.size())
		if new_options.is_empty():
			_pending_choices.remove_at(index)
			_record_choice_auto_skip(choice)


func _make_fallback_option(item_id: String, choice: Dictionary, extra_options: Array[Dictionary] = []) -> Dictionary:
	var definition: Dictionary = _fallback_defs.get(item_id, {})
	if definition.is_empty():
		return {}
	var is_squad: bool = str(definition.get("recipient_scope", "")) == "squad"
	var target_id: String = "squad" if is_squad else "tree"
	var target_definition_id: String = "squad" if is_squad else "tree"
	var recipient_scope: String = "squad" if is_squad else "tree"
	var recipient_name: String = "Escuadrón" if is_squad else "Árbol"
	var option: Dictionary = _make_option_seed(item_id, definition, {"target_instance_id": target_id, "target_definition_id": target_definition_id, "recipient_scope": recipient_scope, "recipient_name": recipient_name}, 0, 1, 1, "fallback")
	option["option_id"] = _next_context_option_id(choice, extra_options)
	option.erase("category")
	return option


func _is_barrier_fallback(item_id: String) -> bool:
	if not _fallback_defs.has(item_id):
		return false
	var effect: Dictionary = _fallback_defs[item_id].get("effect", {})
	return str(effect.get("effect_id", "")) == "barrier"


func _next_context_option_id(choice: Dictionary, extra_options: Array[Dictionary] = []) -> String:
	var used: Dictionary = {}
	var choice_id: String = str(choice.get("choice_id", ""))
	var ordinal: int = 1
	var all_options: Array = choice.get("options", []).duplicate()
	all_options.append_array(extra_options)
	for option: Dictionary in all_options:
		var option_id: String = str(option.get("option_id", ""))
		used[option_id] = true
		var expected_prefix: String = "%s:option:" % choice_id
		if option_id.begins_with(expected_prefix):
			var suffix: String = option_id.substr(expected_prefix.length())
			if suffix.is_valid_int():
				ordinal = maxi(ordinal, int(suffix) + 1)
	while used.has("%s:option:%02d" % [choice_id, ordinal]):
		ordinal += 1
	return "%s:option:%02d" % [choice_id, ordinal]


func _update_choice_offer_count(choice_id: String, option_count: int) -> void:
	for index: int in range(_events.size() - 1, -1, -1):
		var event: Dictionary = _events[index]
		if str(event.get("type", "")) != "choice_offered" or str(event.get("choice_id", "")) != choice_id:
			continue
		event["option_count"] = option_count
		_events[index] = event
		return


func _record_choice_auto_skip(choice: Dictionary) -> void:
	_events.append({
		"type": "choice_auto_skipped",
		"choice_id": str(choice.get("choice_id", "")),
		"source": str(choice.get("source", "")),
		"level": int(choice.get("level", _level)),
		"wave_index": int(choice.get("wave_index", -1)),
		"encounter_id": str(choice.get("encounter_id", "")),
		"encounter_kind": str(choice.get("encounter_kind", "")),
		"reason": "no_eligible_options"
	})


func _evolution_recipe_met(evolution: Dictionary, target_id: String) -> bool:
	var requirements: Dictionary = evolution.get("requires", {})
	if requirements.is_empty():
		return false
	for upgrade_id: String in requirements.keys():
		if _rank_for(upgrade_id, target_id) < int(requirements[upgrade_id]):
			return false
	return true


func _draw_weighted(options: Array[Dictionary]) -> Dictionary:
	var total_weight: int = 0
	for option: Dictionary in options:
		total_weight += maxi(1, int(option.get("weight", 1)))
	if total_weight <= 0:
		return {}
	var roll: int = _rng.randi_range(1, total_weight)
	for option: Dictionary in options:
		roll -= maxi(1, int(option.get("weight", 1)))
		if roll <= 0:
			return option
	return options.back()


func _candidate_key(option: Dictionary) -> String:
	return "%s|%s" % [str(option.get("upgrade_id", "")), str(option.get("target_instance_id", ""))]


func _option_still_eligible(choice: Dictionary, option: Dictionary) -> bool:
	var item_id: String = str(option.get("upgrade_id", ""))
	var target_id: String = str(option.get("target_instance_id", ""))
	if _upgrade_defs.has(item_id):
		var definition: Dictionary = _upgrade_defs[item_id]
		return _recipient_exists(str(option.get("recipient_scope", "")), target_id, str(option.get("target_definition_id", ""))) and _rank_for(item_id, target_id) < int(definition.get("max_rank", 0))
	if _evolution_defs.has(item_id):
		return str(choice.get("source", "")) in ["wave_reward", "level_up"] and not _unlocked_evolutions.has(_rank_key(item_id, target_id)) and _evolution_recipe_met(_evolution_defs[item_id], target_id)
	if _fallback_defs.has(item_id):
		if item_id == FALLBACK_HEAL and not _core_heal_available:
			return false
		if _is_barrier_fallback(item_id) and not _barrier_available:
			return false
		return _recipient_exists(str(option.get("recipient_scope", "")), target_id, str(option.get("target_definition_id", "")))
	return false


func _recipient_exists(scope: String, target_id: String, target_definition_id: String) -> bool:
	if scope == "tree":
		return target_id == "tree"
	if scope == "squad":
		return target_id == "squad" and not _roster.is_empty()
	var entries: Array[Dictionary] = _addons if scope == "addon" else _roster
	var id_key: String = "addon_instance_id" if scope == "addon" else "roster_instance_id"
	for entry: Dictionary in entries:
		if str(entry.get(id_key, "")) == target_id and str(entry.get("definition_id", "")) == target_definition_id:
			return true
	return false


func _apply_selected_option(choice: Dictionary, selected: Dictionary) -> Dictionary:
	var item_id: String = str(selected.get("upgrade_id", ""))
	var target_id: String = str(selected.get("target_instance_id", ""))
	var event: Dictionary = selected.duplicate(true)
	event.erase("option_id")
	event.erase("weight")
	event["choice_id"] = str(choice.get("choice_id", ""))
	event["source"] = str(choice.get("source", ""))
	event["wave_index"] = int(choice.get("wave_index", -1))
	event["encounter_id"] = str(choice.get("encounter_id", ""))
	event["encounter_kind"] = str(choice.get("encounter_kind", ""))
	if _upgrade_defs.has(item_id):
		var next_rank: int = _rank_for(item_id, target_id) + 1
		_ranks[_rank_key(item_id, target_id)] = next_rank
		event["type"] = "upgrade_selected"
		event["rank_after"] = next_rank
		event["modifiers"] = get_modifiers(target_id)
		return event
	if _evolution_defs.has(item_id):
		_unlocked_evolutions[_rank_key(item_id, target_id)] = true
		event["type"] = "evolution_selected"
		event["rank_after"] = 1
		event["effect"] = _evolution_defs[item_id].get("effect", {}).duplicate(true)
		event["modifiers"] = get_modifiers(target_id)
		return event
	if _fallback_defs.has(item_id):
		var fallback: Dictionary = _fallback_defs[item_id]
		event["type"] = "fallback_selected"
		event["effect"] = fallback.get("effect", {}).duplicate(true)
		return event
	event["type"] = "choice_selected"
	return event


func _invalidate_pending_options() -> void:
	for index: int in range(_pending_choices.size()):
		var ticket: Dictionary = _pending_choices[index]
		ticket["options"] = []
		ticket["materialized"] = false
		_pending_choices[index] = ticket


func _rank_for(item_id: String, target_id: String) -> int:
	return int(_ranks.get(_rank_key(item_id, target_id), 0))


func _rank_key(item_id: String, target_id: String) -> String:
	return "%s|%s" % [item_id, target_id]


func _definition_for_target(instance_id: String) -> String:
	if instance_id == "squad":
		return "squad"
	for entry: Dictionary in _roster:
		if str(entry.get("roster_instance_id", "")) == instance_id:
			return str(entry.get("definition_id", ""))
	for entry: Dictionary in _addons:
		if str(entry.get("addon_instance_id", "")) == instance_id:
			return str(entry.get("definition_id", ""))
	return ""


func _match_upgrade_modifiers(result: Dictionary, upgrade_id: String, rank: int, values: Dictionary) -> void:
	match upgrade_id:
		"archer_damage":
			result["basic_damage_multiplier"] = 1.0 + float(values.get("basic_damage_bonus", 0.15)) * rank
		"archer_branch":
			var ratios: Array = values.get("extra_damage_ratio_by_rank", [0.6, 0.8])
			result["branch_extra_damage_ratio"] = float(ratios[mini(rank, ratios.size()) - 1]) if not ratios.is_empty() else 0.0
			result["branch_every_n_basic_attacks"] = int(values.get("every_n_basic_attacks", 3))
		"archer_volley_radius":
			result["volley_radius_multiplier"] = 1.0 + float(values.get("volley_radius_bonus", 0.2)) * rank
		"mage_splash":
			result["splash_radius_multiplier"] = 1.0 + float(values.get("splash_radius_bonus", 0.2)) * rank
		"mage_roots_duration":
			result["roots_duration_bonus_s"] = float(values.get("roots_duration_bonus_s", 1.0)) * rank
		"mage_slow_damage":
			result["slow_target_damage_multiplier"] = 1.0 + float(values.get("slow_target_damage_bonus", 0.15)) * rank
		"sentinel_cleave":
			result["cleave_targets_bonus"] = int(values.get("cleave_targets_bonus", 1)) * rank
		"sentinel_impact":
			result["basic_damage_multiplier"] = 1.0 + float(values.get("basic_damage_bonus", 0.12)) * rank
		"sentinel_ward_cooldown":
			result["ward_cooldown_multiplier"] = maxf(0.1, 1.0 - float(values.get("ward_cooldown_reduction", 0.1)) * rank)
		"thorn_third_shot":
			result["every_n_shots"] = int(values.get("every_n_shots", 3))
			result["every_third_shot_bonus_damage_ratio"] = float(values.get("bonus_damage_ratio", 0.6))
		"frost_slow_duration":
			result["slow_duration_bonus_s"] = float(values.get("slow_duration_bonus_s", 0.6)) * rank
		"squad_basic_interval":
			result["basic_interval_multiplier"] = maxf(0.1, 1.0 - float(values.get("basic_interval_reduction", 0.05)) * rank)
		"squad_crit_chance":
			result["crit_chance"] = minf(float(values.get("crit_chance_cap", 0.25)), float(values.get("crit_chance_bonus", 0.05)) * rank)


func _rejected(reason: String) -> Dictionary:
	return {"accepted": false, "reason": reason, "event": {}}
