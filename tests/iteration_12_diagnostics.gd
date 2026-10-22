extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const STEP: float = 1.0 / 60.0
const MAX_STEPS: int = 14400
const SEEDS: Array[int] = [42, 7319, 20261020]
const POLICIES: Array[String] = ["passive", "immediate", "threat_only", "responsive_mixed"]
const TEAMS: Array[Array] = [["archer", "mage"], ["sentinel", "archer"]]
const DIAGNOSTIC_SCENARIOS: Array[String] = ["learning", "cross_pressure", "final_break"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var results: Array[Dictionary] = []
	for team: Array in TEAMS:
		for seed_value: int in SEEDS:
			for policy: String in POLICIES:
				results.append(await _simulate(seed_value, policy, "", team))
	var scenarios: Array[Dictionary] = []
	for scenario_id: String in DIAGNOSTIC_SCENARIOS:
		var definition: Dictionary = _scenario_definition(scenario_id)
		if definition.is_empty():
			push_error("Scenario not found in data: " + scenario_id)
			continue
		var scenario_rows: Array[Dictionary] = []
		for team: Array in TEAMS:
			for policy: String in POLICIES:
				scenario_rows.append(await _simulate(int(definition.get("seed", 42)), policy, scenario_id, team))
		scenarios.append({"id": scenario_id, "seed": int(definition.get("seed", 42)), "results": scenario_rows})
	var report: Dictionary = {
		"dataset": "iteration_12_balance_final",
		"engine": Engine.get_version_info(),
		"content_version": "12.2",
		"calendar": {"phase_duration_s": 36, "ritual_duration_s": 108, "enemy_counts": [18, 26, 36], "total_enemies": 80},
		"seeds": SEEDS,
		"policies": POLICIES,
		"teams": TEAMS,
		"campaign_results": results,
		"diagnostic_scenarios": scenarios,
		"policy_definitions": {
			"passive": "No activa poderes.",
			"immediate": "Activa cada poder con objetivo válido apenas vuelve de recarga.",
			"threat_only": "Responde a señales con herramientas que interrumpen; no usa daño oportunista.",
			"responsive_mixed": "Conserva las interrupciones por señal y usa daño/curación oportunos cuando hay objetivo útil."
		}
	}
	var ward_timing: Array[Dictionary] = []
	for scenario_id: String in DIAGNOSTIC_SCENARIOS:
		var definition: Dictionary = _scenario_definition(scenario_id)
		var seed_value: int = int(definition.get("seed", 42))
		ward_timing.append({"scenario_id": scenario_id, "seed": seed_value, "early": await _simulate_ward_timing(scenario_id, seed_value, 1.2), "perfect": await _simulate_ward_timing(scenario_id, seed_value, 0.6)})
	report["p2_ward_timing"] = ward_timing
	var directory: String = ProjectSettings.globalize_path("res://evidence/iteracion-12")
	DirAccess.make_dir_recursive_absolute(directory)
	var file: FileAccess = FileAccess.open(directory.path_join("balance_final12.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	else:
		push_error("Could not write balance_final12.json")
	print("RESULT | COMPLETE | %d campaign runs | %d scenario groups | content %s | phase %ds | evidence: evidence/iteracion-12/balance_final12.json" % [results.size(), scenarios.size(), report["content_version"], report["calendar"]["phase_duration_s"]])
	quit()

func _scenario_definition(scenario_id: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/waves.json"))
	if not data is Dictionary: return {}
	for definition: Variant in data.get("diagnostic_scenarios", []):
		if definition is Dictionary and str(definition.get("id", "")) == scenario_id:
			return definition
	return {}

func _team_label(team: Array) -> String:
	return "archer_mage" if team == ["archer", "mage"] else "sentinel_archer"

func _threat_skill_indices(team: Array) -> Array[int]:
	var indexes: Array[int] = []
	var mage_slot: int = team.find("mage")
	var archer_slot: int = team.find("archer")
	if mage_slot >= 0: indexes.append(mage_slot * 2) # Raíces interrumpe golpe y canalización.
	if archer_slot >= 0: indexes.append(archer_slot * 2 + 1) # Tiro penetrante interrumpe.
	return indexes

func _opportunistic_skill_indices(team: Array) -> Array[int]:
	var indexes: Array[int] = []
	for slot: int in range(team.size()):
		match str(team[slot]):
			"archer": indexes.append(slot * 2) # Descarga.
			"mage": indexes.append(slot * 2 + 1) # Estallido.
			"sentinel": indexes.append(slot * 2 + 1) # Savia, solo si falta vida o guardia.
	return indexes

func _active_enemy_with_id(battle: Node, enemy_id: int) -> Dictionary:
	for enemy: Dictionary in battle.enemies:
		if int(enemy.get("id", -1)) == enemy_id and float(enemy.get("hp", 0.0)) > 0.0:
			return enemy
	return {}

func _skill_can_target(battle: Node, ability_index: int, enemy_id: int = -1) -> bool:
	var targets: Array = battle.get_status().get("skill_targets", [])
	if ability_index < 0 or ability_index >= targets.size(): return false
	var target: Dictionary = targets[ability_index]
	if not bool(target.get("valid", false)): return false
	return enemy_id < 0 or enemy_id in target.get("target_ids", [])

func _simulate(seed_value: int, policy: String, scenario_id: String = "", team: Array = ["archer", "mage"]) -> Dictionary:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	var run_suffix: String = scenario_id if not scenario_id.is_empty() else "campaign"
	var config: Dictionary = {"run_id": "diagnostic-%s-%s-%s-%s" % [_team_label(team), run_suffix, str(seed_value), policy], "team": team.duplicate(), "seed": seed_value, "defense_mode": "tree", "tree_addons": true, "addon_loadout": ["thorn", "frost"]}
	if not scenario_id.is_empty(): config["diagnostic_scenario_id"] = scenario_id
	battle.setup(config)
	var outcomes: Array[Dictionary] = []
	var pending_threats: Array[Dictionary] = []
	var responds_to_threats: bool = policy in ["threat_only", "responsive_mixed"]
	if responds_to_threats:
		battle.threat_started.connect(func(enemy_id: int, kind: String, _duration: float) -> void: pending_threats.append({"enemy_id": enemy_id, "kind": kind}))
	battle.battle_finished.connect(func(result: Dictionary) -> void: outcomes.append(result))
	battle.start_battle()
	for frame: int in range(MAX_STEPS):
		if battle.finished: break
		if policy == "immediate" and frame % 15 == 0:
			var immediate_targets: Array = battle.get_status().get("skill_targets", [])
			for index: int in range(battle.cooldowns.size()):
				if index < immediate_targets.size() and bool(immediate_targets[index].get("valid", false)):
					battle.cast_ability(index)
		elif policy == "responsive_mixed" and frame % 15 == 0:
			for ability_index: int in _opportunistic_skill_indices(team):
				if _skill_can_target(battle, ability_index): battle.cast_ability(ability_index)
		if responds_to_threats and frame % 3 == 0:
			for pending_index: int in range(pending_threats.size() - 1, -1, -1):
				var pending: Dictionary = pending_threats[pending_index]
				var enemy_id: int = int(pending.get("enemy_id", -1))
				var enemy: Dictionary = _active_enemy_with_id(battle, enemy_id)
				if enemy.is_empty() or not bool(enemy.get("threat_active", false)):
					pending_threats.remove_at(pending_index)
					continue
				var sentinel_slot: int = team.find("sentinel")
				if sentinel_slot >= 0 and str(enemy.get("kind", "")) == "brute" and str(enemy.get("action", "")) == "windup" and float(enemy.get("windup", INF)) <= Battle.PERFECT_WARD_WINDOW:
					if battle.cast_ability(sentinel_slot * 2):
						pending_threats.remove_at(pending_index)
						continue
				for ability_index: int in _threat_skill_indices(team):
					if _skill_can_target(battle, ability_index, enemy_id) and battle.cast_ability(ability_index):
						pending_threats.remove_at(pending_index)
						break
		battle.step(STEP)
	var result: Dictionary = outcomes[0] if not outcomes.is_empty() else {}
	var row: Dictionary = {"seed": seed_value, "scenario_id": scenario_id if not scenario_id.is_empty() else "campaign", "team_pair": _team_label(team), "team": team.duplicate(), "content_version": battle.content_version, "policy": policy, "outcome": str(result.get("outcome", "defeat")), "won": bool(result.get("won", false)), "elapsed_s": snappedf(float(result.get("elapsed", battle.elapsed)), 0.001), "kills": int(result.get("kills", battle.kills)), "spawned": int(battle.spawned), "core": snappedf(float(result.get("core", battle.core / maxf(1.0, battle.core_max))), 0.001), "abilities_used": int(result.get("abilities_used", battle.abilities_used)), "interrupts_confirmed": int(result.get("interrupts_confirmed", battle.interrupts_confirmed)), "perfect_blocks": int(result.get("perfect_blocks", battle.perfect_blocks)), "useful_damage": snappedf(float(result.get("damage_useful", battle.damage_useful)), 0.001), "damage_prevented": snappedf(float(result.get("damage_prevented", battle.damage_prevented)), 0.001), "effective_healing": snappedf(float(result.get("healing_effective", battle.healing_effective)), 0.001), "enemy_healing_effective": snappedf(float(result.get("enemy_healing_effective", battle.enemy_healing_effective)), 0.001), "tree_emergency_uses": int(result.get("tree_emergency_uses", battle.tree_emergency_uses)), "spawn_events": _count_events(battle, "spawn"), "threat_starts": _count_events(battle, "threat_started"), "threats_interrupted": _count_events(battle, "threat_resolved", "interrupted"), "tree_hits": _count_events(battle, "tree_hit")}
	battle.queue_free()
	await process_frame
	return row

func _count_events(battle: Node, event_type: String, outcome: String = "") -> int:
	var count: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type and (outcome.is_empty() or str(event.get("outcome", "")) == outcome):
			count += 1
	return count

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
