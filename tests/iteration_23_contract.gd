extends SceneTree
## Iteración 23 (F0 de KDR): contrato de status/result del combate y determinismo.
## Copia el fixture mínimo de iteration_20_combat y no toca perfiles reales.

const Battle = preload("res://scripts/battle.gd")
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
]
const REQUIRED_STATUS_KEYS: Array[String] = [
	"contract_version", "runtime_version", "content_version", "seed",
	"wave", "wave_index", "enemies", "rings", "shields", "core", "cooldowns",
	"cooldown_max", "threats", "priority_threat", "next_encounter", "skill_targets",
	"running", "paused", "elapsed", "wave_progress", "ritual_progress",
	"damage_by_sector", "director",
]
const REQUIRED_RESULT_KEYS: Array[String] = [
	"won", "outcome", "run_id", "seed", "scenario_id", "content_version",
	"contract_version", "runtime_version", "kills", "elapsed", "core",
	"pending_loot", "damage_by_sector", "boss_spawned", "victory_condition",
]

var checks: int = 0
var failures: Array[String] = []
var last_result: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String, detail: String = "") -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		var message: String = label if detail.is_empty() else "%s | %s" % [label, detail]
		failures.append(message)
		push_error("FAIL | " + message)


func _run() -> void:
	var battle: Variant = _new_battle("iter23-contract", 42)
	if battle != null:
		_test_status_contract(battle)
		_test_result_contract(battle)
	if _test_determinism(17) and _test_determinism(42) and _test_determinism(73):
		pass
	if failures.is_empty():
		print("RESULT | PASS | %d iteration 23 contract checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _new_battle(run_id: String, seed_value: int) -> Variant:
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
		"seed": seed_value,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"archer": "focus", "mage": "swift", "sentinel": "balanced"},
		"tree_addons": false,
		"addon_loadout": []
	}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	if not bool(battle.content_valid):
		_check(false, "Battle acepta la configuración aislada en iteración 23")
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


func _test_status_contract(battle: Variant) -> void:
	var status: Dictionary = battle.get_status()
	var missing: Array[String] = []
	for key: String in REQUIRED_STATUS_KEYS:
		if not status.has(key):
			missing.append(key)
	_check(missing.is_empty(), "status conserva todas las claves del contrato F0", "faltan: " + ", ".join(missing))
	_check(int(status.get("contract_version", -1)) == 1, "status expone contract_version 1")
	_check(int(status.get("contract_version", -1)) == Battle.CONTRACT_VERSION, "status usa la constante CONTRACT_VERSION de battle.gd")
	_check(str(status.get("runtime_version", "")) == Battle.RUNTIME_VERSION, "status conserva runtime_version")
	_check(not str(status.get("content_version", "")).is_empty(), "status conserva content_version")
	_check(int(status.get("seed", -1)) == 42, "status conserva el seed de la run")
	_check((status.get("rings", []) as Array).size() == 4, "rings sigue teniendo 4 sectores")
	_check((status.get("shields", []) as Array).size() == 4, "shields sigue teniendo 4 sectores")
	_check((status.get("threats", []) as Array).size() == 4, "threats sigue teniendo 4 sectores")
	_check(status.get("priority_threat", null) is Dictionary, "priority_threat sigue siendo un objeto")
	_check(status.get("directory", null) == null, "el contrato no agrega claves fuera de lo documentado (muestra)")


func _test_result_contract(battle: Variant) -> void:
	last_result.clear()
	battle.battle_finished.connect(_on_battle_finished)
	battle.debug_win()
	_check(not last_result.is_empty(), "debug_win emite battle_finished con result")
	var missing: Array[String] = []
	for key: String in REQUIRED_RESULT_KEYS:
		if not last_result.has(key):
			missing.append(key)
	_check(missing.is_empty(), "result conserva todas las claves del contrato F0", "faltan: " + ", ".join(missing))
	_check(int(last_result.get("contract_version", -1)) == 1, "result expone contract_version 1")
	_check(str(last_result.get("runtime_version", "")) == Battle.RUNTIME_VERSION, "result conserva runtime_version")
	_check(int(last_result.get("seed", -1)) == 42, "result conserva el seed")
	_check(bool(last_result.get("won", false)), "result conserva won=true al ganar")
	battle.battle_finished.disconnect(_on_battle_finished)


func _on_battle_finished(result: Dictionary) -> void:
	last_result = result.duplicate(true)


func _test_determinism(seed_value: int) -> bool:
	var first: Variant = _new_battle("iter23-det-%d" % seed_value, seed_value)
	var second: Variant = _new_battle("iter23-det-%d" % seed_value, seed_value)
	if first == null or second == null:
		_check(false, "fixture de determinismo disponible para seed %d" % seed_value)
		return false
	var summary_a: String = _step_and_summarize(first)
	var summary_b: String = _step_and_summarize(second)
	var equal: bool = summary_a == summary_b
	_check(equal, "mismo seed produce el mismo resultado (seed %d)" % seed_value, "a=%s b=%s" % [summary_a, summary_b])
	first.queue_free()
	second.queue_free()
	return equal


func _step_and_summarize(battle: Variant) -> String:
	var step: float = 1.0 / 60.0
	for index: int in range(360):
		battle.step(step)
	var status: Dictionary = battle.get_status()
	var summary: Dictionary = {
		"elapsed": snappedf(float(status.get("elapsed", 0.0)), 0.0001),
		"spawned": int(battle.spawned),
		"kills": int(battle.kills),
		"enemies": int(battle.enemies.size()),
		"wave": int(battle.wave),
		"tick": int(battle.simulation_tick),
		"core": snappedf(float(status.get("core", 0.0)), 0.0001),
		"rings": status.get("rings", []),
		"seed": int(status.get("seed", 0)),
	}
	return JSON.stringify(summary, "", true, true)
