extends SceneTree
## R9: crítico elegible de incursión (contrato aditivo, RNG determinista).
##
## Cubre: datos de balance, catálogo ES/EN, mejora squad_crit_chance (+5 % por
## rango, tope 25 %), multiplicador 1.75 sobre básicos del árbol y guardianes,
## una tirada por golpe/pulso, determinismo por semilla y exposición en
## get_status()/resultado sin consumir RNG cuando la probabilidad es cero.

const Battle = preload("res://scripts/battle.gd")
const BalanceDB = preload("res://scripts/data/balance_db.gd")
const L10nScript = preload("res://scripts/l10n.gd")
const RUN_UPGRADES_PATH: String = "res://data/run_upgrades.json"
const CRIT_ID: String = "squad_crit_chance"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
]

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


func _run() -> void:
	_test_balance_and_catalog()
	_test_progression_modifier()
	_test_zero_chance_keeps_rng()
	_test_guardian_crit_roll()
	_test_tree_crit_roll()
	_test_seed_determinism()
	_test_status_and_result()

	if failures.is_empty():
		print("RESULT | PASS | %d iteration 26 crit checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d iteration 26 crit checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_balance_and_catalog() -> void:
	var db: Variant = BalanceDB.new()
	_check(bool(db.load_all()), "BalanceDB carga data/balance")
	_check(bool(db.crit_enabled()), "el crítico queda habilitado en el balance")
	var bounds: Array[float] = db.crit_chance_bounds()
	_check(bounds.size() == 2 and is_equal_approx(bounds[0], 0.0) and is_equal_approx(bounds[1], 0.25), "el rango de crítico es [0.0, 0.25]")
	_check(is_equal_approx(db.clamp_crit_chance(0.9), 0.25), "el crítico se recorta al 25 %")
	_check(is_equal_approx(db.crit_multiplier(), 1.75), "el multiplicador de crítico es 1.75")

	var data: Variant = _read_json(RUN_UPGRADES_PATH)
	_check(data is Dictionary, "run_upgrades.json es JSON válido")
	var upgrade: Dictionary = {}
	if data is Dictionary:
		for candidate: Variant in (data as Dictionary).get("upgrades", []):
			if candidate is Dictionary and str(candidate.get("id", "")) == CRIT_ID:
				upgrade = candidate
	_check(not upgrade.is_empty(), "run_upgrades declara squad_crit_chance")
	_check(int(upgrade.get("max_rank", 0)) == 5, "la mejora de crítico admite cinco rangos")
	var values: Dictionary = upgrade.get("rank_values", {})
	_check(is_equal_approx(float(values.get("crit_chance_bonus", 0.0)), 0.05), "cada rango suma +5 % de crítico")
	_check(is_equal_approx(float(values.get("crit_chance_cap", 0.0)), 0.25), "la mejora declara tope de 25 %")
	_check(not str(upgrade.get("name", "")).is_empty() and not str(upgrade.get("effect_text", "")).is_empty(), "la mejora conserva nombre y texto fuente")

	_check(L10nScript.load_catalogs(true) and L10nScript.content_catalog_valid(), "el catálogo de contenido EN es válido")
	L10nScript.install("en")
	var english_name: String = L10nScript.content("run_upgrades", CRIT_ID, "name", str(upgrade.get("name", "")))
	var english_effect: String = L10nScript.content("run_upgrades", CRIT_ID, "effect_text", str(upgrade.get("effect_text", "")))
	_check(english_name == "True Edge", "el catálogo EN traduce el nombre del crítico")
	_check(english_effect.contains("5%") and english_effect.contains("1.75"), "el catálogo EN traduce el efecto del crítico")
	L10nScript.install("es")


func _test_progression_modifier() -> void:
	var battle: Variant = _new_battle("iter26-crit-progression")
	if battle == null:
		return
	var progression: Variant = battle.progression
	_check(progression != null, "la incursión configura la progresión")
	if progression != null:
		_check(not progression.get_modifiers("squad").has("crit_chance"), "sin rangos no hay bonus de crítico")
		progression._ranks["%s|squad" % CRIT_ID] = 1
		_check(is_equal_approx(float(progression.get_modifiers("squad").get("crit_chance", 0.0)), 0.05), "un rango suma 0.05 de crítico")
		progression._ranks["%s|squad" % CRIT_ID] = 5
		_check(is_equal_approx(float(progression.get_modifiers("squad").get("crit_chance", 0.0)), 0.25), "cinco rangos llegan al 25 %")
		progression._ranks["%s|squad" % CRIT_ID] = 6
		_check(is_equal_approx(float(progression.get_modifiers("squad").get("crit_chance", 0.0)), 0.25), "el bonus se recorta a 0.25 aunque el rango exceda el tope")
		progression._ranks.erase("%s|squad" % CRIT_ID)
	battle.queue_free()


func _test_zero_chance_keeps_rng() -> void:
	var battle: Variant = _new_battle("iter26-crit-zero")
	if battle == null:
		return
	var status: Dictionary = battle.get_status()
	var crit_status: Dictionary = status.get("crit", {})
	_check(bool(crit_status.get("enabled", false)), "el estado expone enabled=true")
	_check(is_equal_approx(float(crit_status.get("chance", -1.0)), 0.0), "sin la mejora la probabilidad base es 0")
	_check(is_equal_approx(float(crit_status.get("multiplier", 0.0)), 1.75), "el estado expone el multiplicador fijo 1.75")
	var enemy: Dictionary = _spawn_at(battle, "sprout", 2, battle._slot_position(2) + Vector2(24.0, 0.0))
	enemy["hp"] = 500.0
	enemy["max_hp"] = 500.0
	var state_before: int = int(battle.rng.state)
	var rolls_before: int = int(battle.crit_rolls)
	var hp_before: float = float(enemy.get("hp", 0.0))
	var expected: float = battle._basic_damage(2) * battle._equipment_modifier(2, "damage_multiplier") * battle._hero_damage_multiplier(2)
	battle._auto_attack(2)
	_check(int(battle.crit_rolls) == rolls_before, "con probabilidad 0 no se registra tirada")
	_check(int(battle.rng.state) == state_before, "con probabilidad 0 no se consume el RNG de combate")
	_check(is_equal_approx(hp_before - float(enemy.get("hp", 0.0)), expected), "sin crítico el golpe conserva el daño base")
	battle.queue_free()


func _test_guardian_crit_roll() -> void:
	var battle: Variant = _new_battle("iter26-crit-guardian")
	if battle == null:
		return
	battle.progression._ranks["%s|squad" % CRIT_ID] = 5
	var enemy: Dictionary = _spawn_at(battle, "sprout", 2, battle._slot_position(2) + Vector2(24.0, 0.0))
	enemy["hp"] = 500.0
	enemy["max_hp"] = 500.0
	var base_damage: float = battle._basic_damage(2) * battle._equipment_modifier(2, "damage_multiplier") * battle._hero_damage_multiplier(2)
	var threshold: float = float(battle._basic_crit_chance())
	_check(is_equal_approx(threshold, 0.25), "con cinco rangos el guardián usa 0.25 de probabilidad")
	var crit_seed: int = _seed_with_first_roll(true, threshold)
	var miss_seed: int = _seed_with_first_roll(false, threshold)
	_check(crit_seed > 0 and miss_seed > 0, "el test encuentra semillas con y sin crítico")

	var hp_before: float = float(enemy.get("hp", 0.0))
	var rolls_before: int = int(battle.crit_rolls)
	var hits_before: int = int(battle.crit_hits)
	battle.rng.seed = crit_seed
	battle._auto_attack(2)
	_check(int(battle.crit_rolls) == rolls_before + 1, "el golpe de guardián hace una tirada")
	_check(int(battle.crit_hits) == hits_before + 1, "la tirada ganadora marca el impacto como crítico")
	_check(is_equal_approx(hp_before - float(enemy.get("hp", 0.0)), base_damage * 1.75), "el crítico multiplica el golpe por 1.75")
	_check(float(battle.crit_damage_real) > 0.0, "el estado acumula el daño extra de crítico")

	enemy["hp"] = 500.0
	hp_before = 500.0
	hits_before = int(battle.crit_hits)
	battle.rng.seed = miss_seed
	battle._auto_attack(2)
	_check(int(battle.crit_hits) == hits_before, "una tirada fallida no inflige crítico")
	_check(is_equal_approx(hp_before - float(enemy.get("hp", 0.0)), base_damage), "una tirada fallida conserva el daño base")
	var status_crit: Dictionary = battle.get_status().get("crit", {})
	_check(int(status_crit.get("rolls", 0)) == int(battle.crit_rolls) and int(status_crit.get("crits", 0)) == int(battle.crit_hits), "get_status publica las tiradas y los impactos críticos")
	battle.queue_free()


func _test_tree_crit_roll() -> void:
	var battle: Variant = _new_battle("iter26-crit-tree")
	if battle == null:
		return
	battle.progression._ranks["%s|squad" % CRIT_ID] = 5
	var focus: Vector2 = battle.CENTER + Vector2(90.0, 0.0)
	var first: Dictionary = _spawn_at(battle, "sprout", 0, focus)
	var second: Dictionary = _spawn_at(battle, "sprout", 1, focus + Vector2(18.0, 0.0))
	for enemy: Dictionary in [first, second]:
		enemy["hp"] = 500.0
		enemy["max_hp"] = 500.0
	battle.set_manual_aim(focus, true)
	var damage: float = 14.0 * clampf(float(battle.tree_progress_modifiers.get("basic_damage_multiplier", 1.0)), 1.0, 2.0)
	var threshold: float = float(battle._basic_crit_chance())
	var crit_seed: int = _seed_with_first_roll(true, threshold)
	var miss_seed: int = _seed_with_first_roll(false, threshold)

	var first_before: float = float(first.get("hp", 0.0))
	var second_before: float = float(second.get("hp", 0.0))
	var rolls_before: int = int(battle.crit_rolls)
	var hits_before: int = int(battle.crit_hits)
	battle.rng.seed = crit_seed
	_check(battle._tree_basic_attack(), "el pulso del árbol se resuelve con enemigos en foco")
	_check(int(battle.crit_rolls) == rolls_before + 1, "el pulso del árbol hace una sola tirada para todos los objetivos")
	_check(int(battle.crit_hits) == hits_before + 2, "la tirada crítica se aplica a cada objetivo alcanzado")
	_check(is_equal_approx(first_before - float(first.get("hp", 0.0)), damage * 1.75), "el crítico del árbol multiplica al primer objetivo por 1.75")
	_check(is_equal_approx(second_before - float(second.get("hp", 0.0)), damage * 1.75), "el crítico del árbol multiplica al segundo objetivo por 1.75")
	var fired: Dictionary = _last_event(battle, "tree_basic_fired")
	_check(bool(fired.get("crit", false)) and is_equal_approx(float(fired.get("crit_multiplier", 0.0)), 1.75), "el evento del árbol publica el crítico")

	first["hp"] = 500.0
	second["hp"] = 500.0
	hits_before = int(battle.crit_hits)
	battle.rng.seed = miss_seed
	_check(battle._tree_basic_attack(), "el segundo pulso también se resuelve")
	_check(int(battle.crit_hits) == hits_before, "un pulso sin crítico no marca impactos")
	_check(is_equal_approx(500.0 - float(first.get("hp", 0.0)), damage), "el pulso sin crítico conserva el daño base")
	_check(is_equal_approx(500.0 - float(second.get("hp", 0.0)), damage), "el pulso sin crítico no altera al segundo objetivo")
	battle.queue_free()


func _test_seed_determinism() -> void:
	var first_battle: Variant = _new_battle("iter26-crit-seed-a")
	var second_battle: Variant = _new_battle("iter26-crit-seed-b")
	if first_battle == null or second_battle == null:
		return
	var results: Array[float] = []
	for battle: Variant in [first_battle, second_battle]:
		battle.progression._ranks["%s|squad" % CRIT_ID] = 5
		var enemy: Dictionary = _spawn_at(battle, "sprout", 2, battle._slot_position(2) + Vector2(24.0, 0.0))
		enemy["hp"] = 500.0
		enemy["max_hp"] = 500.0
		var before: float = float(enemy.get("hp", 0.0))
		battle.rng.seed = 20261111
		battle._auto_attack(2)
		results.append(before - float(enemy.get("hp", 0.0)))
	_check(results.size() == 2 and is_equal_approx(results[0], results[1]), "dos combates con la misma semilla resuelven el mismo crítico")
	_check(is_equal_approx(float(first_battle.crit_rolls), float(second_battle.crit_rolls)), "dos combates con la misma semilla consumen las mismas tiradas")
	first_battle.queue_free()
	second_battle.queue_free()


func _test_status_and_result() -> void:
	var battle: Variant = _new_battle("iter26-crit-result")
	if battle == null:
		return
	battle.progression._ranks["%s|squad" % CRIT_ID] = 5
	var captured: Array = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: captured.append(result))
	battle.debug_win()
	_check(captured.size() == 1, "terminar la batalla emite un resultado")
	if captured.size() == 1:
		var result: Dictionary = captured[0]
		var crit_result: Dictionary = result.get("crit", {})
		_check(bool(crit_result.get("enabled", false)), "el resultado publica enabled")
		_check(is_equal_approx(float(crit_result.get("chance", -1.0)), 0.25), "el resultado publica la probabilidad efectiva")
		_check(is_equal_approx(float(crit_result.get("multiplier", 0.0)), 1.75), "el resultado publica el multiplicador")
		_check(crit_result.has("rolls") and crit_result.has("crits") and crit_result.has("extra_damage"), "el resultado publica tiradas, impactos y daño extra")
	battle.queue_free()


func _new_battle(run_id: String) -> Variant:
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"archer": "focus", "mage": "swift", "sentinel": "balanced"}
	}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	_check(bool(battle.content_valid), "Battle acepta la configuración aislada tree_command_20")
	if not bool(battle.content_valid):
		battle.queue_free()
		return null
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	battle.spawn_timer = 999.0
	battle.run_spawn_cooldown = 999.0
	return battle


func _spawn_at(battle: Variant, kind: String, side: int, position: Vector2) -> Dictionary:
	battle._spawn_enemy(false, kind, side, -1, "iteration-26-crit")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = position - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["initial_distance"] = offset.length()
	enemy["sector"] = side
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["speed"] = 35.0
	enemy["threat_active"] = false
	return enemy


func _seed_with_first_roll(below: bool, threshold: float, start: int = 1) -> int:
	for candidate: int in range(start, start + 4096):
		var probe: RandomNumberGenerator = RandomNumberGenerator.new()
		probe.seed = candidate
		if (probe.randf() < threshold) == below:
			return candidate
	return -1


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	for index: int in range(battle.combat_events.size() - 1, -1, -1):
		var event: Dictionary = battle.combat_events[index]
		if str(event.get("type", "")) == event_type:
			return event
	return {}
