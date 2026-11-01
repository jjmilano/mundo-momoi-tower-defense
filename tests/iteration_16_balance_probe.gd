extends SceneTree
## Diagnostic policies compare pressure, not human skill or fun.
const Battle = preload("res://scripts/battle.gd")
const STEP := 0.05

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var rows: Array[Dictionary] = []
	for scenario: String in ["iteration_16_horde", "iteration_16_autumn"]:
		for policy: String in ["idle", "nearest", "delayed_1s", "mage", "paladin", "reachable_mage", "reachable_paladin"]:
			var densities: Array = ["baseline"] if policy.begins_with("reachable_") else ["baseline", "plus_one", "double"]
			for density: String in densities:
				rows.append(_simulate(scenario, policy, density))
	print("BALANCE16 | " + JSON.stringify(rows))
	quit(0)

func _simulate(scenario: String, policy: String, density: String) -> Dictionary:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	# Keep roster and positions identical: compare which guardian is controlled.
	var team: Array = ["archer", "mage", "sentinel"]
	var roster: Array = [{"roster_instance_id": "probe:archer", "definition_id": "archer"}, {"roster_instance_id": "probe:mage", "definition_id": "mage"}, {"roster_instance_id": "probe:sentinel", "definition_id": "sentinel"}]
	battle.setup({"run_id": "probe-" + scenario + "-" + policy, "scenario_id": scenario, "scenario_file": "res://data/scenarios/%s.json" % scenario, "manual_tree_control": true, "defense_mode": "tree", "runtime_profile_id": "squad14", "guardian_capacity": team.size(), "eligible_guardian_count": team.size(), "seed": 42, "team": team, "roster": roster})
	if not battle.content_valid:
		return {"scenario": scenario, "error": battle.content_errors}
	if density != "baseline":
		for event: Dictionary in battle.encounter_schedule:
			var enemies: Array = event.get("enemies", [])
			for enemy_id: Variant in enemies.duplicate():
				if str(enemy_id) in ["sprout", "runner"]:
					enemies.append(enemy_id)
					if density == "plus_one": break
	battle.start_battle()
	var slot := 0
	if policy in ["mage", "reachable_mage"]: slot = 1
	if policy in ["paladin", "reachable_paladin"]: slot = 2
	battle.set_controlled_guardian(str(roster[slot].get("roster_instance_id", "")))
	var maximum_alive := 0
	var choices := 0
	for frame in range(int(220.0 / STEP)):
		if battle.finished: break
		if battle.awaiting_choice:
			var choice: Dictionary = battle.progression.get_state().get("current_choice", {})
			var options: Array = choice.get("options", [])
			if options.is_empty(): break
			battle.choose_run_upgrade(str(choice.get("choice_id", "")), str(options[0].get("option_id", "")))
			choices += 1
			continue
		maximum_alive = maxi(maximum_alive, battle.enemies.size())
		if policy != "idle" and not battle.enemies.is_empty():
			var nearest: Dictionary = battle.enemies[0]
			var origin: Vector2 = battle._manual_attack_origin(slot)
			var reach: float = battle._basic_attack_range(slot)
			if policy.begins_with("reachable_"):
				nearest = {}
			for enemy: Dictionary in battle.enemies:
				if policy.begins_with("reachable_") and origin.distance_to(battle._enemy_position(enemy)) > reach: continue
				if nearest.is_empty() or float(enemy.get("distance", INF)) < float(nearest.get("distance", INF)): nearest = enemy
			if not nearest.is_empty() and (policy != "delayed_1s" or frame % 20 == 0):
				battle.set_manual_aim(battle._enemy_position(nearest), true)
			if frame % 10 == 0:
				battle.cast_ability(slot * 2)
				battle.cast_ability(slot * 2 + 1)
				battle.cast_tree_emergency()
		battle.step(STEP)
	var result := {"scenario": scenario, "policy": policy, "density": density, "seconds": snappedf(battle.elapsed, 0.1), "finished": battle.finished, "core": snappedf(battle.core / maxf(1.0, battle.core_max), 0.01), "kills": battle.kills, "spawned": battle.spawned, "maximum_alive": maximum_alive, "choices": choices, "boss_defeated": battle.boss_defeated}
	battle.queue_free()
	return result
