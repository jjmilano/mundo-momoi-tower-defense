extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const STEP: float = 1.0 / 60.0
const MAX_STEPS: int = 14400
const SEEDS: Array[int] = [42, 7319, 20261020]
const POLICIES: Array[String] = ["passive", "immediate", "responsive"]
const DIAGNOSTIC_SCENARIOS: Array[String] = ["learning", "cross_pressure", "final_break"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var results: Array[Dictionary] = []
	for seed_value: int in SEEDS:
		for policy: String in POLICIES:
			results.append(await _simulate(seed_value, policy))
	var scenarios: Array[Dictionary] = []
	for scenario_id: String in DIAGNOSTIC_SCENARIOS:
		var scenario_data: Dictionary = {}
		for definition: Dictionary in _scenario_definitions():
			if str(definition.get("id", "")) == scenario_id:
				scenario_data = definition
				break
		if scenario_data.is_empty():
			push_error("Scenario not found in data: " + scenario_id)
			continue
		var scenario_rows: Array[Dictionary] = []
		for policy: String in POLICIES:
			scenario_rows.append(await _simulate(int(scenario_data.get("seed", 42)), policy, scenario_id))
		scenarios.append({"id": scenario_id, "seed": int(scenario_data.get("seed", 42)), "results": scenario_rows})
	var report: Dictionary = {"dataset": "iteration_12_post_p1", "engine": Engine.get_version_info(), "seeds": SEEDS, "policies": POLICIES, "campaign_results": results, "diagnostic_scenarios": scenarios}
	var directory: String = ProjectSettings.globalize_path("res://evidence/iteracion-12")
	DirAccess.make_dir_recursive_absolute(directory)
	var file: FileAccess = FileAccess.open(directory.path_join("post_p1.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	var ward_timing: Array[Dictionary] = []
	for definition: Dictionary in _scenario_definitions():
		var scenario_id: String = str(definition.get("id", ""))
		var seed_value: int = int(definition.get("seed", 42))
		ward_timing.append({"scenario_id": scenario_id, "seed": seed_value, "early": await _simulate_ward_timing(scenario_id, seed_value, 1.2), "perfect": await _simulate_ward_timing(scenario_id, seed_value, 0.6)})
	var sentinel_campaign: Array[Dictionary] = []
	for seed_value: int in SEEDS:
		for policy: String in POLICIES:
			sentinel_campaign.append(await _simulate(seed_value, policy, "", ["sentinel", "archer"]))
	var p2_report: Dictionary = report.duplicate(true)
	p2_report["dataset"] = "iteration_12_post_p2"
	p2_report["p2_ward_timing"] = ward_timing
	p2_report["sentinel_campaign_results"] = sentinel_campaign
	var p2_file: FileAccess = FileAccess.open(directory.path_join("post_p2.json"), FileAccess.WRITE)
	if p2_file != null:
		p2_file.store_string(JSON.stringify(p2_report, "\t"))
		p2_file.close()
	print("ITERATION12_BASELINE | %s" % JSON.stringify(report))
	print("ITERATION12_P2_WARD_TIMING | %s" % JSON.stringify(ward_timing))
	quit()

func _scenario_definitions() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/waves.json"))
	return data.get("diagnostic_scenarios", []) if data is Dictionary else []

func _count_events(battle: Node, event_type: String, outcome: String = "") -> int:
	var count: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type and (outcome.is_empty() or str(event.get("outcome", "")) == outcome):
			count += 1
	return count

func _simulate(seed_value: int, policy: String, scenario_id: String = "", team: Array = ["archer", "mage"]) -> Dictionary:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	var config: Dictionary = {"run_id": "diagnostic-%s-%s-%s" % [scenario_id if not scenario_id.is_empty() else "campaign", str(seed_value), policy], "team": team.duplicate(), "seed": seed_value, "defense_mode": "tree", "tree_addons": true, "addon_loadout": ["thorn", "frost"]}
	if not scenario_id.is_empty(): config["diagnostic_scenario_id"] = scenario_id
	battle.setup(config)
	var outcomes: Array[Dictionary] = []
	var pending_threats: Array[Dictionary] = []
	if policy == "responsive":
		battle.threat_started.connect(func(enemy_id: int, kind: String, _duration: float) -> void: pending_threats.append({"enemy_id": enemy_id, "kind": kind}))
	battle.battle_finished.connect(func(result: Dictionary) -> void: outcomes.append(result))
	battle.start_battle()
	for frame: int in range(MAX_STEPS):
		if battle.finished:
			break
		if policy == "immediate" and frame % 15 == 0:
			var status: Dictionary = battle.get_status()
			var targets: Array = status.get("skill_targets", [])
			for index: int in range(battle.cooldowns.size()):
				if index < targets.size() and bool(targets[index].get("valid", false)):
					battle.cast_ability(index)
		elif policy == "responsive" and frame % 3 == 0:
			var status: Dictionary = battle.get_status()
			var targets: Array = status.get("skill_targets", [])
			for pending_index: int in range(pending_threats.size() - 1, -1, -1):
				var pending: Dictionary = pending_threats[pending_index]
				var active: bool = false
				for enemy: Dictionary in battle.enemies:
					if int(enemy.get("id", -1)) == int(pending.get("enemy_id", -2)) and bool(enemy.get("threat_active", false)):
						active = true
						break
				if not active:
					pending_threats.remove_at(pending_index)
					continue
				if "sentinel" in team:
					var perfect_window_open: bool = false
					for enemy: Dictionary in battle.enemies:
						if int(enemy.get("id", -1)) == int(pending.get("enemy_id", -2)) and str(enemy.get("kind", "")) == "brute" and str(enemy.get("action", "")) == "windup" and float(enemy.get("windup", INF)) <= Battle.PERFECT_WARD_WINDOW:
							perfect_window_open = true
							break
					if perfect_window_open and battle.cast_ability(0):
						pending_threats.remove_at(pending_index)
						continue
					continue
				for ability_index: int in [2, 1]:
					if ability_index >= targets.size(): continue
					var target: Dictionary = targets[ability_index]
					if not bool(target.get("valid", false)) or int(pending.get("enemy_id", -2)) not in target.get("target_ids", []): continue
					if battle.cast_ability(ability_index):
						pending_threats.remove_at(pending_index)
						break
			if "sentinel" in team:
				var ready_targets: Array = battle.get_status().get("skill_targets", [])
				for ability_index: int in [1, 2, 3]:
					if ability_index < ready_targets.size() and bool(ready_targets[ability_index].get("valid", false)):
						battle.cast_ability(ability_index)
		battle.step(STEP)
	var result: Dictionary = outcomes[0] if not outcomes.is_empty() else {}
	var record: Dictionary = battle.get_combat_record(result)
	var row: Dictionary = {"seed": seed_value, "scenario_id": scenario_id if not scenario_id.is_empty() else "campaign", "team": team.duplicate(), "content_version": battle.content_version, "policy": policy, "outcome": str(result.get("outcome", "defeat")), "won": bool(result.get("won", false)), "elapsed_s": snappedf(float(result.get("elapsed", battle.elapsed)), 0.001), "kills": int(result.get("kills", battle.kills)), "spawned": int(battle.spawned), "core": snappedf(float(result.get("core", battle.core / maxf(1.0, battle.core_max))), 0.001), "abilities_used": int(result.get("abilities_used", battle.abilities_used)), "interrupts_confirmed": int(result.get("interrupts_confirmed", battle.interrupts_confirmed)), "perfect_blocks": int(result.get("perfect_blocks", battle.perfect_blocks)), "useful_damage": snappedf(float(result.get("damage_useful", battle.damage_useful)), 0.001), "damage_prevented": snappedf(float(result.get("damage_prevented", battle.damage_prevented)), 0.001), "effective_healing": snappedf(float(result.get("healing_effective", battle.healing_effective)), 0.001), "enemy_healing_effective": snappedf(float(result.get("enemy_healing_effective", battle.enemy_healing_effective)), 0.001), "tree_emergency_uses": int(result.get("tree_emergency_uses", battle.tree_emergency_uses)), "spawn_events": _count_events(battle, "spawn"), "threat_starts": _count_events(battle, "threat_started"), "threats_interrupted": _count_events(battle, "threat_resolved", "interrupted"), "tree_hits": _count_events(battle, "tree_hit")}
	battle.queue_free()
	await process_frame
	return row

func _simulate_ward_timing(scenario_id: String, seed_value: int, windup_remaining: float) -> Dictionary:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	battle.setup({"run_id": "ward-%s-%d-%.1f" % [scenario_id, seed_value, windup_remaining], "team": ["sentinel", "archer"], "seed": seed_value, "defense_mode": "tree", "diagnostic_scenario_id": scenario_id})
	battle.start_battle()
	battle._spawn_enemy(false, "brute", 0, 1)
	var brute: Dictionary = battle.enemies[-1]
	brute["distance"] = 50.0
	battle._begin_enemy_threat(brute, "windup", 2.0)
	brute["windup"] = windup_remaining
	var core_before: float = float(battle.core)
	var activated: bool = battle.cast_ability(0)
	if activated and windup_remaining > Battle.PERFECT_WARD_WINDOW:
		battle._enemy_impact(brute)
	var row: Dictionary = {"seed": seed_value, "remaining_s": windup_remaining, "timing": "perfect" if windup_remaining <= Battle.PERFECT_WARD_WINDOW else "early", "ability_activated": activated, "core_damage": snappedf(core_before - float(battle.core), 0.001), "damage_prevented": snappedf(float(battle.damage_prevented), 0.001), "interruptions": int(battle.interrupts_confirmed), "perfect_blocks": int(battle.perfect_blocks), "exposure_remaining": snappedf(float(brute.get("exposed_time", 0.0)), 0.001)}
	battle.queue_free()
	await process_frame
	return row
