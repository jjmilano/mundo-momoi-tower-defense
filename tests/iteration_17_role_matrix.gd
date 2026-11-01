extends SceneTree
## G02 del plan 17: matriz de roles con origen controlado. Cada caso congela
## plantilla, posición, equipo, semilla y ventana; sólo cambia la clase activa.
## No es una tasa de victoria humana ni una prueba de diversión.

const Battle = preload("res://scripts/battle.gd")

const STEP: float = 1.0 / 60.0
const WINDOW: float = 6.0
const CLASSES: Array[String] = ["archer", "mage", "sentinel"]
const OUTPUT_PATH: String = "res://evidence/iteracion-17/g02/role-matrix.json"

var rows: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var cases: Array[Dictionary] = _cases()
	for class_id: String in CLASSES:
		for case_data: Dictionary in cases:
			rows.append(_run_case(class_id, case_data))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence/iteracion-17/g02"))
	var file: FileAccess = FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"window_s": WINDOW, "seed": 42, "rows": rows}, "\t"))
		file.close()
	print("ROLE_MATRIX | " + JSON.stringify(rows))
	quit(0)


func _cases() -> Array[Dictionary]:
	return [
		{"id": "single_far", "kind": "sprout", "count": 1, "distance": 200.0, "spread": 0.0},
		{"id": "group3_far", "kind": "sprout", "count": 3, "distance": 200.0, "spread": 0.16},
		{"id": "group5_far", "kind": "sprout", "count": 5, "distance": 200.0, "spread": 0.30},
		{"id": "single_close", "kind": "sprout", "count": 1, "distance": 85.0, "spread": 0.0},
		{"id": "group3_close", "kind": "sprout", "count": 3, "distance": 85.0, "spread": 0.30},
		{"id": "group5_close", "kind": "sprout", "count": 5, "distance": 85.0, "spread": 0.55},
		{"id": "tank_far", "kind": "brute", "count": 1, "distance": 200.0, "spread": 0.0},
		{"id": "runner_far", "kind": "runner", "count": 1, "distance": 260.0, "spread": 0.0},
		{"id": "shaman_far", "kind": "shaman", "count": 1, "distance": 240.0, "spread": 0.0},
		{"id": "both_sides", "kind": "sprout", "count": 2, "distance": 180.0, "spread": 0.20, "mirror": true}
	]


func _make_battle(class_id: String) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	var roster: Array[Dictionary] = [
		{"roster_instance_id": "matrix:%s:a" % class_id, "definition_id": class_id},
		{"roster_instance_id": "matrix:%s:b" % class_id, "definition_id": class_id}
	]
	battle.setup({
		"run_id": "matrix-%s" % class_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "desktop-fixture-pending",
		"laboratory_fixture": true,
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": [class_id, class_id],
		"roster": roster
	})
	if not battle.content_valid:
		push_error("Matriz de roles: configuración inválida para %s: %s" % [class_id, battle.content_errors])
		return null
	battle.start_battle()
	battle.run_progression_enabled = false
	battle.progression = null
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.active_waves.clear()
	battle.enemies.clear()
	battle.effects.clear()
	battle.continuous_encounter = false
	battle.controlled_guardian_instance_id = str(battle.roster_instances[0].get("roster_instance_id", ""))
	return battle


func _spawn_case(battle: Variant, case_data: Dictionary) -> void:
	var kind: String = str(case_data["kind"])
	var count: int = int(case_data["count"])
	var distance: float = float(case_data["distance"])
	var spread: float = float(case_data["spread"])
	for index: int in range(count):
		var offset: float = 0.0 if count == 1 else lerpf(-spread, spread, float(index) / float(count - 1))
		battle._spawn_enemy(false, kind, 0, -1)
		var enemy: Dictionary = battle.enemies[-1]
		enemy["angle"] = offset
		enemy["distance"] = distance
		enemy["heal_timer"] = 999.0
		if bool(case_data.get("mirror", false)):
			battle._spawn_enemy(false, kind, 0, -1)
			var mirrored: Dictionary = battle.enemies[-1]
			mirrored["angle"] = PI - offset
			mirrored["distance"] = distance
			mirrored["heal_timer"] = 999.0


func _run_case(class_id: String, case_data: Dictionary) -> Dictionary:
	var battle: Variant = _make_battle(class_id)
	if battle == null:
		return {"class": class_id, "case": case_data["id"], "error": "invalid_config"}
	_spawn_case(battle, case_data)
	var initial_by_id: Dictionary = {}
	for enemy: Dictionary in battle.enemies:
		var angle: float = float(enemy["angle"])
		initial_by_id[int(enemy["id"])] = {
			"hp": float(enemy["hp"]),
			"side": "east" if absf(angle) < PI * 0.5 else "west"
		}
	var initial_core: float = float(battle.core)
	var attacks_before: int = int(battle.manual_basic_attacks)
	var hits_before: int = int(battle.manual_shots_hit)
	var missed_before: int = int(battle.manual_shots_missed)
	var damage_before: float = float(battle.damage_useful)
	var out_of_range_steps: int = 0
	var first_kill: float = -1.0
	var steps: int = int(round(WINDOW / STEP))
	for step_index: int in range(steps):
		var target: Dictionary = _nearest_enemy(battle)
		if target.is_empty():
			break
		battle.set_manual_aim(battle._enemy_position(target), true)
		if not bool(battle.get_manual_aim_preview().get("in_range", false)):
			out_of_range_steps += 1
		battle._update_basic_attacks(STEP)
		battle._update_effects(STEP)
		for enemy: Dictionary in battle.enemies:
			if float(enemy["hp"]) > 0.0:
				battle._update_enemy(enemy, STEP)
		battle._remove_dead()
		if first_kill < 0.0 and int(battle.kills) > 0:
			first_kill = float(step_index + 1) * STEP
	var remaining_hp: float = 0.0
	var damage_by_side: Dictionary = {"east": 0.0, "west": 0.0}
	for raw_id: Variant in initial_by_id:
		var enemy_id: int = int(raw_id)
		var start_hp: float = float(initial_by_id[raw_id]["hp"])
		var side: String = str(initial_by_id[raw_id]["side"])
		var current: Dictionary = battle._find_enemy_by_id(enemy_id)
		var hp_left: float = maxf(0.0, float(current.get("hp", 0.0)))
		remaining_hp += hp_left
		damage_by_side[side] = float(damage_by_side[side]) + maxf(0.0, start_hp - hp_left)
	var row: Dictionary = {
		"class": class_id,
		"case": str(case_data["id"]),
		"window_s": WINDOW,
		"attacks": int(battle.manual_basic_attacks) - attacks_before,
		"hits": int(battle.manual_shots_hit) - hits_before,
		"missed": int(battle.manual_shots_missed) - missed_before,
		"damage_useful": snappedf(float(battle.damage_useful) - damage_before, 0.1),
		"remaining_hp": snappedf(remaining_hp, 0.1),
		"core_lost": snappedf(initial_core - float(battle.core), 0.1),
		"out_of_range_steps": out_of_range_steps,
		"first_kill_s": snappedf(first_kill, 0.05),
		"damage_east": snappedf(float(damage_by_side["east"]), 0.1),
		"damage_west": snappedf(float(damage_by_side["west"]), 0.1)
	}
	battle.queue_free()
	return row


func _nearest_enemy(battle: Variant) -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = INF
	for enemy: Dictionary in battle.enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		var distance: float = battle.CENTER.distance_to(battle._enemy_position(enemy))
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best
