extends SceneTree
## G03 del plan 17: escenario de estrés local (25/40/60 enemigos). Sólo simulación
## headless en esta PC; no son FPS de navegador ni de teléfono.

const Battle = preload("res://scripts/battle.gd")
const SCENARIO_FILE: String = "res://tests/data/scenarios/iteration_17_stress.json"
const SIZES: Array[int] = [25, 40, 60]
const STEPS: int = 300
const STEP: float = 1.0 / 60.0

var rows: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var fixture: Variant = _make_battle()
	var fixture_valid: bool = fixture != null and bool(fixture.content_valid)
	if fixture != null:
		fixture.queue_free()
	if not fixture_valid:
		print("RESULT | FAIL | el escenario de estrés no valida")
		quit(1)
		return
	for size: int in SIZES:
		rows.append(_measure(size))
	var file: FileAccess = FileAccess.open("res://evidence/iteracion-17/g03/stress.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"scenario": SCENARIO_FILE, "rows": rows}, "\t"))
		file.close()
	print("STRESS17 | " + JSON.stringify(rows))
	quit(0)


func _make_battle() -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": "stress-17",
		"scenario_id": "iteration_17_stress",
		"scenario_file": SCENARIO_FILE,
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": ["archer", "mage"],
		"roster": [
			{"roster_instance_id": "stress:archer", "definition_id": "archer"},
			{"roster_instance_id": "stress:mage", "definition_id": "mage"}
		]
	})
	return battle


func _measure(size: int) -> Dictionary:
	var battle: Variant = _make_battle()
	battle.start_battle()
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	for index: int in range(size):
		battle._spawn_enemy(false, "sprout", index % 4, -1)
		var enemy: Dictionary = battle.enemies[-1]
		enemy["angle"] = float(index % 16) * TAU / 16.0
		enemy["distance"] = 120.0 + float(index % 8) * 22.0
	var timings: Array[float] = []
	for step_index: int in range(STEPS):
		var target: Dictionary = {}
		for enemy: Dictionary in battle.enemies:
			if float(enemy.get("hp", 0.0)) > 0.0:
				target = enemy
				break
		if not target.is_empty():
			battle.set_manual_aim(battle._enemy_position(target), true)
		var started: int = Time.get_ticks_usec()
		battle.step(STEP)
		timings.append(float(Time.get_ticks_usec() - started) / 1000.0)
	timings.sort()
	var total: float = 0.0
	for value: float in timings:
		total += value
	var row: Dictionary = {
		"enemies": size,
		"max_alive": (battle.enemies as Array).size(),
		"mean_ms": snappedf(total / float(timings.size()), 0.01),
		"p95_ms": snappedf(timings[int(timings.size() * 0.95)], 0.01),
		"max_ms": snappedf(timings[-1], 0.01),
		"scope": "headless simulation only"
	}
	battle.queue_free()
	return row
