extends SceneTree
## G02 del plan 17: escenarios completos con semillas fijas y políticas explícitas.
## Diagnóstico de presión, no tasa de victoria humana.

const Battle = preload("res://scripts/battle.gd")
const STEP: float = 0.05
const MAX_SECONDS: float = 200.0
const SEEDS: Array[int] = [42, 7319, 20261020, 7, 99]
const POLICIES: Array[String] = ["idle", "nearest", "delayed_1s", "switch_reachable"]
const TEAMS: Array[Array] = [["archer", "mage"], ["archer", "mage", "sentinel"]]
const SCENARIOS: Array[String] = ["iteration_16_horde", "iteration_16_autumn"]

var rows: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for scenario: String in SCENARIOS:
		for team: Array in TEAMS:
			for policy: String in POLICIES:
				for seed_value: int in SEEDS:
					rows.append(_simulate(scenario, team, policy, seed_value))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence/iteracion-17/g02"))
	var file: FileAccess = FileAccess.open("res://evidence/iteracion-17/g02/full-scenarios.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"step": STEP, "seeds": SEEDS, "rows": rows}, "\t"))
		file.close()
	print("FULL_SCENARIOS | " + JSON.stringify(rows))
	quit(0)


func _simulate(scenario: String, team: Array, policy: String, seed_value: int) -> Dictionary:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	var roster: Array[Dictionary] = []
	for definition_id: String in team:
		roster.append({"roster_instance_id": "g02:%s" % definition_id, "definition_id": definition_id})
	battle.setup({
		"run_id": "g02-%s-%s-%d" % [scenario, policy, seed_value],
		"scenario_id": scenario,
		"scenario_file": "res://data/scenarios/%s.json" % scenario,
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": team.size(),
		"eligible_guardian_count": team.size(),
		"seed": seed_value,
		"team": team,
		"roster": roster
	})
	if not battle.content_valid:
		battle.queue_free()
		return {"scenario": scenario, "team": team, "policy": policy, "seed": seed_value, "error": battle.content_errors}
	battle.start_battle()
	var aim_timer: float = 0.0
	var switch_timer: float = 0.0
	var maximum_alive: int = 0
	var steps: int = int(MAX_SECONDS / STEP)
	for step_index: int in range(steps):
		if bool(battle.finished):
			break
		maximum_alive = maxi(maximum_alive, (battle.enemies as Array).size())
		if bool(battle.get("awaiting_choice")):
			var choice_payload: Variant = battle.get_status().get("current_choice", {})
			var choice_id: String = str(choice_payload.get("choice_id", "")) if choice_payload is Dictionary else ""
			var options: Array = choice_payload.get("options", []) if choice_payload is Dictionary else []
			if not choice_id.is_empty() and not options.is_empty():
				battle.choose_run_upgrade(choice_id, str((options[0] as Dictionary).get("option_id", "")))
			elif not choice_id.is_empty():
				battle.skip_run_choice(choice_id)
			else:
				battle._sync_progression_pause()
			continue
		aim_timer += STEP
		switch_timer += STEP
		match policy:
			"nearest":
				_aim_nearest(battle)
			"delayed_1s":
				if aim_timer >= 1.0:
					aim_timer = 0.0
					_aim_nearest(battle)
			"switch_reachable":
				if switch_timer >= 0.5:
					switch_timer = 0.0
					_aim_reachable(battle)
		if policy != "idle" and step_index % 10 == 0:
			var slot: int = battle._controlled_guardian_slot()
			if slot >= 0:
				battle.cast_ability(slot * 2)
				battle.cast_ability(slot * 2 + 1)
			battle.cast_tree_emergency()
		battle.step(STEP)
	var row: Dictionary = {
		"scenario": scenario,
		"team": team,
		"policy": policy,
		"seed": seed_value,
		"won": bool(battle.finished) and bool(battle.get("boss_defeated")),
		"finished": bool(battle.finished),
		"core": snappedf(float(battle.core) / maxf(1.0, float(battle.core_max)), 0.01),
		"kills": int(battle.kills),
		"elapsed": snappedf(float(battle.elapsed), 0.1),
		"maximum_alive": maximum_alive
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


func _aim_nearest(battle: Variant) -> void:
	var target: Dictionary = _nearest_enemy(battle)
	if target.is_empty():
		return
	battle.set_manual_aim(battle._enemy_position(target), true)


func _aim_reachable(battle: Variant) -> void:
	var nearest: Dictionary = _nearest_enemy(battle)
	if nearest.is_empty():
		return
	var nearest_point: Vector2 = battle._enemy_position(nearest)
	var best_id: String = ""
	var best_point: Vector2 = Vector2.ZERO
	for entry: Dictionary in battle.roster_instances:
		var instance_id: String = str(entry.get("roster_instance_id", ""))
		if not battle.set_controlled_guardian(instance_id):
			continue
		battle.set_manual_aim(nearest_point, false)
		if bool(battle.get_manual_aim_preview().get("in_range", false)):
			best_id = instance_id
			best_point = nearest_point
			break
	if best_id.is_empty():
		# Ningún guardián alcanza la amenaza más cercana: apuntar al más cercano alcanzable.
		for entry: Dictionary in battle.roster_instances:
			var instance_id: String = str(entry.get("roster_instance_id", ""))
			if not battle.set_controlled_guardian(instance_id):
				continue
			for enemy: Dictionary in battle.enemies:
				if float(enemy.get("hp", 0.0)) <= 0.0:
					continue
				var point: Vector2 = battle._enemy_position(enemy)
				battle.set_manual_aim(point, false)
				if bool(battle.get_manual_aim_preview().get("in_range", false)):
					best_id = instance_id
					best_point = point
					break
			if not best_id.is_empty():
				break
	if best_id.is_empty():
		return
	battle.set_controlled_guardian(best_id)
	battle.set_manual_aim(best_point, true)
