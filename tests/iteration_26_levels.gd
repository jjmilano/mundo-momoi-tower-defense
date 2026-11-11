extends SceneTree
## Iteración 26 — R10: progresión de incursión hasta nivel 12.
## Verifica la tabla config-driven, el tope de nivel y que cada subida 2..12
## ofrezca tres cartas elegibles y distintas con el escuadrón completo.

const RunProgression = preload("res://scripts/run_progression.gd")
const DATA_PATH: String = "res://data/run_upgrades.json"
const ROSTER: Array = [
	{"roster_instance_id": "guard-archer", "definition_id": "archer"},
	{"roster_instance_id": "guard-mage", "definition_id": "mage"},
	{"roster_instance_id": "guard-sentinel", "definition_id": "sentinel"}
]
const ADDONS: Array = ["thorn", "frost"]

var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _expected_cost(level: int) -> int:
	# Coste para pasar del nivel `level` al siguiente.
	return 10 + 8 * (level - 1) + (level - 1) * (level - 2)


func _make_progression(seed: int) -> Variant:
	var progression: Variant = RunProgression.new()
	var configured: bool = progression.configure(ROSTER, ADDONS, seed)
	if not configured:
		printerr("CONFIG ERROR | " + str(progression.last_error))
	return progression


func _run() -> void:
	print("=== Iteration 26 level progression checks ===")
	var data: Dictionary = _read_json(DATA_PATH)
	_check(not data.is_empty(), "run_upgrades.json es JSON válido")
	_test_table_contract(data)
	_test_level_cap()
	_test_offers_through_level_12()
	if failures.is_empty():
		print("RESULT | PASS | %d checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_table_contract(data: Dictionary) -> void:
	var progression_data: Dictionary = data.get("progression", {})
	var costs: Array = progression_data.get("xp_costs_to_next_level", [])
	_check(int(progression_data.get("starting_level", 0)) == 1, "la incursión sigue empezando en nivel 1")
	_check(int(progression_data.get("maximum_level", 0)) == 12, "el nivel máximo de incursión es 12")
	_check(int(progression_data.get("offer_size", 0)) == 3, "la oferta sigue siendo de tres cartas")
	_check(costs.size() == 11, "la tabla contiene once costes para los niveles 2–12")
	var series_ok: bool = true
	var expected: Array[int] = []
	for level_index: int in range(costs.size()):
		var level: int = level_index + 1
		var value: int = int(costs[level_index])
		expected.append(_expected_cost(level))
		if value != _expected_cost(level):
			series_ok = false
	_check(series_ok, "cada coste respeta xp(n) = 10 + 8(n-1) + (n-1)(n-2) para n = 1..11")
	_check(expected == [10, 18, 28, 40, 54, 70, 88, 108, 130, 154, 180], "la serie documentada es 10,18,28,40,54,70,88,108,130,154,180")
	var progression: Variant = _make_progression(2601)
	var state: Dictionary = progression.get_state()
	_check(bool(state.get("configured", false)), "RunProgression acepta la tabla de doce niveles")
	_check(int(state.get("maximum_level", 0)) == 12 and int(state.get("run_level", 0)) == 1, "el estado expone máximo 12 y nivel inicial 1")
	_check(int(state.get("xp_to_next", 0)) == 10 and int(state.get("xp_current", -1)) == 0, "en nivel 1 el estado pide 10 XP y acumula 0")
	_check(progression.gain_xp("enemy-contract", 4), "una muerte normal entrega XP")
	state = progression.get_state()
	_check(int(state.get("xp_current", 0)) == 4 and int(state.get("xp_to_next", 0)) == 10, "4 XP quedan dentro del nivel 1 sin subir")


func _test_level_cap() -> void:
	var costs: Array = _read_json(DATA_PATH).get("progression", {}).get("xp_costs_to_next_level", [])
	var progression: Variant = _make_progression(2602)
	for level_index: int in range(costs.size()):
		var reached: bool = progression.gain_xp("enemy-cap-%d" % level_index, int(costs[level_index]))
		var state: Dictionary = progression.get_state()
		var expected_level: int = level_index + 2
		_check(reached and int(state.get("run_level", 0)) == expected_level, "la subida a nivel %d se aplica con el coste configurado" % expected_level)
		if expected_level < 12:
			_check(int(state.get("xp_to_next", 0)) == int(costs[level_index + 1]), "en nivel %d el estado pide el coste del siguiente nivel" % expected_level)
	var capped: Dictionary = progression.get_state()
	_check(int(capped.get("run_level", 0)) == 12, "once subidas llevan la incursión al nivel 12")
	_check(int(capped.get("xp_to_next", -1)) == 0, "en el nivel máximo ya no se pide XP")
	var pending: Array = capped.get("pending_choices", [])
	_check(pending.size() == 11, "se encolaron once decisiones de nivel, una por subida")
	var levels: Array[int] = []
	var sources_ok: bool = true
	for raw_choice: Variant in pending:
		if not raw_choice is Dictionary:
			sources_ok = false
			continue
		var choice: Dictionary = raw_choice
		levels.append(int(choice.get("level", 0)))
		if str(choice.get("source", "")) != "level_up":
			sources_ok = false
	_check(levels == [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], "las decisiones de nivel respetan la secuencia 2..12")
	_check(sources_ok, "todas las decisiones encoladas son subidas de nivel")
	var overflow_granted: bool = progression.gain_xp("enemy-overflow", 999)
	var overflow: Dictionary = progression.get_state()
	var table_total: int = 0
	for raw_cost: Variant in costs:
		table_total += int(raw_cost)
	_check(overflow_granted, "la XP extra posterior al tope se registra")
	_check(int(overflow.get("run_level", 0)) == 12 and int(overflow.get("xp_to_next", -1)) == 0, "el nivel queda topado en 12 aunque sobre XP")
	_check(int(overflow.get("xp_total", 0)) == table_total + 999, "la XP total acumulada conserva el excedente sin gastarlo")
	_check(int(overflow.get("xp_current", -1)) == 999, "el excedente se muestra dentro del nivel 12")
	var overflow_pending: Array = overflow.get("pending_choices", [])
	_check(overflow_pending.size() == 11, "el excedente no encola decisiones de nivel adicionales")


func _test_offers_through_level_12() -> void:
	var costs: Array = _read_json(DATA_PATH).get("progression", {}).get("xp_costs_to_next_level", [])
	var progression: Variant = _make_progression(2603)
	var offered_levels: Array[int] = []
	var behaviors_seen: int = 0
	var selections_ok: bool = true
	var unique_ok: bool = true
	var eligible_ok: bool = true
	for level_index: int in range(costs.size()):
		progression.gain_xp("enemy-offer-%d" % level_index, int(costs[level_index]))
		var state: Dictionary = progression.get_state()
		var choice: Dictionary = state.get("current_choice", {})
		var options: Array = choice.get("options", [])
		var expected_level: int = level_index + 2
		offered_levels.append(int(choice.get("level", 0)))
		if str(choice.get("source", "")) != "level_up" or options.size() != 3:
			selections_ok = false
		var seen_keys: Dictionary = {}
		var seen_ids: Dictionary = {}
		var behavior_count: int = 0
		for raw_option: Variant in options:
			if not raw_option is Dictionary:
				eligible_ok = false
				continue
			var option: Dictionary = raw_option
			var option_id: String = str(option.get("option_id", ""))
			var upgrade_id: String = str(option.get("upgrade_id", ""))
			var target_id: String = str(option.get("target_instance_id", ""))
			var rank: int = int(option.get("rank", -1))
			var maximum: int = int(option.get("max_rank", 0))
			var key: String = "%s|%s" % [upgrade_id, target_id]
			if option_id.is_empty() or upgrade_id.is_empty() or target_id.is_empty():
				eligible_ok = false
			if seen_keys.has(key) or seen_ids.has(option_id):
				unique_ok = false
			seen_keys[key] = true
			seen_ids[option_id] = true
			if rank < 0 or maximum <= 0 or rank >= maximum:
				eligible_ok = false
			if not upgrade_id.begins_with("fallback_"):
				behavior_count += 1
		if behavior_count == 0:
			selections_ok = false
		else:
			behaviors_seen += 1
		var chosen: Dictionary = {}
		for raw_option: Variant in options:
			var option: Dictionary = raw_option
			if not str(option.get("upgrade_id", "")).begins_with("fallback_"):
				chosen = option
				break
		if chosen.is_empty():
			selections_ok = false
			break
		var result: Dictionary = progression.choose_upgrade(str(choice.get("choice_id", "")), str(chosen.get("option_id", "")))
		if not bool(result.get("accepted", false)):
			selections_ok = false
		var after: Dictionary = progression.get_state()
		if int(after.get("run_level", 0)) != expected_level:
			selections_ok = false
	_check(offered_levels == [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], "cada nivel 2..12 materializa su propia decisión")
	_check(selections_ok, "cada decisión ofrece tres cartas y acepta una conducta elegida")
	_check(unique_ok, "las ofertas no repiten carta ni destinatario dentro de la misma decisión")
	_check(eligible_ok, "todas las cartas ofrecidas tienen destinatario y rango pendiente")
	_check(behaviors_seen == 11, "cada oferta incluye al menos una mejora de combate o evolución")
	var final_state: Dictionary = progression.get_state()
	_check(int(final_state.get("run_level", 0)) == 12, "elegir en cada subida llega al nivel 12")
	_check((final_state.get("pending_choices", []) as Array).is_empty(), "tras la última elección no quedan decisiones pendientes")
	var ranks: Dictionary = final_state.get("upgrade_ranks", {})
	_check(not ranks.is_empty(), "las once elecciones registran rangos de mejora")
	var events: Array = final_state.get("event_log", [])
	var offered_events: int = 0
	var selected_events: int = 0
	for raw_event: Variant in events:
		if not raw_event is Dictionary:
			continue
		match str(raw_event.get("type", "")):
			"choice_offered":
				offered_events += 1
			"upgrade_selected", "evolution_selected":
				selected_events += 1
	_check(offered_events == 11 and selected_events == 11, "el registro contiene once ofertas y once selecciones")
