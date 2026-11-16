extends SceneTree
## Probe K1 (iteración 29): tres oráculos sobre el perfil combat_29.
## - afk: no apunta ni dispara. Debe perder siempre.
## - biggest_group: apunta al punto que alcanza a más enemigos dentro del círculo.
## - threat_priority: apunta al grupo que contiene las amenazas más urgentes.
## Simula Battle directamente (sin Main, HUD, guardado ni poderes). Determinista:
## mismas semillas, mismo dt fijo y mismas decisiones de apuntado.

const Battle = preload("res://scripts/battle.gd")
const OUTPUT_DIR: String = "res://evidence/iteracion-29/combat29"
const SCENARIO_ID: String = "iteration_20_horde"
const SCENARIO_FILE: String = "res://data/scenarios/iteration_20_horde.json"
const PROFILE_ID: String = "combat_29"
const PROFILE_FILE: String = "res://data/combat_29.json"
const CENTER: Vector2 = Vector2(450.0, 350.0)
const FIXED_DT: float = 1.0 / 60.0
const MAX_TICKS: int = 300 * 60
const SEEDS: Array[int] = [17, 42, 73]
const BASE_ROSTER: Array[String] = ["sentinel", "archer"]
const THIRD_GUARDIAN: String = "mage"
const ARMS: Array[String] = ["afk", "biggest_group", "threat_priority"]
const FOCUS_REFRESH_S: float = 0.1

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var output_path: String = _output_directory()
	if DirAccess.make_dir_recursive_absolute(output_path) != OK:
		push_error("COMBAT29 | no se pudo crear el directorio de evidencia")
		quit(2)
		return
	var runs: Array[Dictionary] = []
	for roster_size: int in [2, 3]:
		for seed: int in SEEDS:
			for arm: String in ARMS:
				var result: Dictionary = _simulate(seed, roster_size, arm)
				runs.append(result)
				if not bool(result.get("simulation_completed", false)):
					failures.append("%s seed=%d roster=%d sin terminar" % [arm, seed, roster_size])
	var acceptance: Dictionary = _acceptance(runs)
	for check: Dictionary in acceptance.get("checks", []):
		if not bool(check.get("pass", false)):
			failures.append("aceptación K1: %s (%s)" % [str(check.get("id", "?")), str(check.get("detail", ""))])
	var document: Dictionary = {
		"schema_version": 1,
		"experiment_id": "combat29-k1-acceptance",
		"scope": "Battle directo con apuntado sintético; no es una partida humana.",
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": PROFILE_ID,
		"combat_profile_file": PROFILE_FILE,
		"profile": _profile_snapshot(),
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"simulation": {"fixed_dt_s": FIXED_DT, "max_ticks": MAX_TICKS, "seeds": SEEDS.duplicate(), "roster_sizes": [2, 3], "arms": ARMS.duplicate()},
		"runs": runs,
		"summary": _summarize(runs),
		"acceptance": acceptance,
		"failures": failures
	}
	var json_path: String = output_path.path_join("combat29-%s.json" % SCENARIO_ID)
	var file: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		push_error("COMBAT29 | no se pudo escribir la evidencia")
		quit(2)
		return
	file.store_string(JSON.stringify(document, "	"))
	file.close()
	print("COMBAT29 | " + JSON.stringify({"runs": runs.size(), "failures": failures.size(), "acceptance_pass": bool(acceptance.get("pass", false)), "summary": document["summary"], "evidence": json_path}))
	for failure: String in failures:
		printerr("COMBAT29_FAIL | " + failure)
	quit(0 if failures.is_empty() and runs.size() == 18 else 1)


func _simulate(seed: int, roster_size: int, arm: String) -> Dictionary:
	var roster_data: Dictionary = _roster_for_size(roster_size)
	var run_id: String = "combat29-%s-n%d-s%d" % [arm, roster_size, seed]
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": PROFILE_ID,
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": false,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": roster_size,
		"eligible_guardian_count": roster_size,
		"seed": seed,
		"team": roster_data["team"],
		"roster": roster_data["roster"],
		"selected_guardian_instance_id": str(roster_data["roster"][0]["roster_instance_id"]),
		"talents": {"sentinel": 0, "archer": 0, "mage": 0},
		"equipment": {"sentinel": "balanced", "archer": "balanced", "mage": "balanced"},
		"tree_addons": false,
		"addon_loadout": [],
		"tree_progress_modifiers": {}
	}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	if not bool(battle.get("content_valid")):
		var errors: Array = battle.get("content_errors")
		push_error("COMBAT29 | configuración inválida %s: %s" % [run_id, str(errors)])
		battle.queue_free()
		return {"run_id": run_id, "seed": seed, "roster_size": roster_size, "arm": arm, "simulation_completed": false, "configuration_errors": errors}
	var captured_results: Array[Dictionary] = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: captured_results.append(result.duplicate(true)))
	battle.start_battle()
	var first_core_damage_s: float = -1.0
	var ticks: int = 0
	var focus_timer: float = 0.0
	var focus_point: Vector2 = CENTER
	var focus_has_target: bool = false
	while not bool(battle.get("finished")) and ticks < MAX_TICKS:
		if bool(battle.get("awaiting_choice")):
			var skipped_any: bool = false
			for _choice_guard: int in range(8):
				var progression: Variant = battle.get("progression")
				if progression == null or not is_instance_valid(progression):
					break
				var pending: Array = progression.get_state().get("pending_choices", [])
				if pending.is_empty():
					break
				var choice_id: String = str(pending[0].get("choice_id", ""))
				var skipped: Dictionary = battle.skip_run_choice(choice_id)
				if not bool(skipped.get("accepted", false)):
					break
				skipped_any = true
			if bool(battle.get("awaiting_choice")) and not skipped_any:
				break
		if arm != "afk" and bool(battle.get("running")) and not bool(battle.get("awaiting_choice")):
			focus_timer -= FIXED_DT
			if focus_timer <= 0.0:
				var focus: Dictionary = _choose_focus(battle, arm)
				focus_has_target = not focus.is_empty()
				if focus_has_target:
					focus_point = focus.get("position", CENTER)
				focus_timer = FOCUS_REFRESH_S
			battle.set_manual_aim(focus_point if focus_has_target else CENTER, focus_has_target)
		elif arm == "afk":
			battle.set_manual_aim(CENTER, false)
		battle.step(FIXED_DT)
		ticks += 1
		if first_core_damage_s < 0.0 and float(battle.get("core_damage")) > 0.0:
			first_core_damage_s = float(battle.get("elapsed"))
	var result: Dictionary = captured_results[0] if not captured_results.is_empty() else {}
	var guardian_damage: float = 0.0
	for metric: Dictionary in battle._guardian_basic_metrics_snapshot():
		guardian_damage += float(metric.get("useful_damage", 0.0))
	var guardian_attacks: int = 0
	for count: Variant in battle.get("basic_attack_counts"):
		guardian_attacks += int(count)
	var pulse_count: int = 0
	var pulse_targets: int = 0
	for event: Dictionary in battle.get("combat_events"):
		if str(event.get("type", "")) == "tree_basic_resolved":
			pulse_count += 1
			pulse_targets += int(event.get("hit_count", 0))
	var core_max: float = float(battle.get("core_max"))
	var core: float = float(battle.get("core"))
	var telemetry: Dictionary = result.get("telemetry", {})
	var row: Dictionary = {
		"run_id": run_id,
		"seed": seed,
		"roster_size": roster_size,
		"arm": arm,
		"simulation_completed": bool(battle.get("finished")) and not result.is_empty(),
		"outcome": str(result.get("outcome", "unfinished")),
		"won": bool(result.get("won", false)),
		"elapsed_s": snappedf(float(battle.get("elapsed")), 0.001),
		"ticks": ticks,
		"core_remaining_pct": snappedf(100.0 * core / maxf(1.0, core_max), 0.01),
		"first_core_damage_s": snappedf(first_core_damage_s, 0.001) if first_core_damage_s >= 0.0 else null,
		"kills": int(battle.get("kills")),
		"spawned": int(battle.get("spawned")),
		"tree_basic_damage": snappedf(float(battle.get("tree_basic_damage_real")), 0.001),
		"tree_basic_attacks": int(battle.get("tree_basic_attacks")),
		"tree_basic_pulses_with_targets": pulse_count,
		"tree_avg_targets_per_pulse": snappedf(float(pulse_targets) / float(maxi(1, pulse_count)), 0.001),
		"guardian_basic_damage": snappedf(guardian_damage, 0.001),
		"guardian_basic_attacks": guardian_attacks,
		"tree_emergency_uses": int(battle.get("tree_emergency_uses")),
		"abilities_used": int(battle.get("abilities_used")),
		"empty_seconds": float(telemetry.get("empty_seconds", -1.0)),
		"starvation_seconds": float(telemetry.get("starvation_seconds", -1.0))
	}
	battle.queue_free()
	return row


func _choose_focus(battle: Variant, arm: String) -> Dictionary:
	var profile: Dictionary = battle.call("_tree_basic_definition")
	var attack_range: float = float(profile.get("range", 0.0))
	var radius: float = float(profile.get("radius", 0.0))
	var damage: float = float(profile.get("damage", 0.0))
	var enemies: Array = battle.get("enemies")
	var candidates: Array[Dictionary] = []
	for candidate: Dictionary in enemies:
		if float(candidate.get("hp", 0.0)) <= 0.0:
			continue
		var center: Vector2 = battle.call("_enemy_position", candidate)
		if CENTER.distance_to(center) > attack_range:
			continue
		candidates.append({"position": center, "id": int(candidate.get("id", -1))})
	if candidates.is_empty():
		return {}
	var best: Dictionary = {}
	var best_score: float = -INF
	var best_count: int = -1
	var best_distance: float = INF
	for candidate: Dictionary in candidates:
		var center: Vector2 = candidate.get("position", CENTER)
		var score: float = 0.0
		var target_count: int = 0
		for enemy: Dictionary in enemies:
			if float(enemy.get("hp", 0.0)) <= 0.0:
				continue
			var enemy_position: Vector2 = battle.call("_enemy_position", enemy)
			if center.distance_to(enemy_position) > radius + float(enemy.get("radius", 0.0)):
				continue
			target_count += 1
			if arm == "threat_priority":
				score += _threat_weight(battle, enemy, damage)
			else:
				score += 1.0
		if arm == "biggest_group":
			score += maxf(0.0, 60.0 - CENTER.distance_to(center) * 0.1)
		var distance_to_core: float = CENTER.distance_to(center)
		var better: bool = score > best_score + 0.0001
		if is_equal_approx(score, best_score) and target_count > best_count:
			better = true
		if is_equal_approx(score, best_score) and target_count == best_count:
			better = distance_to_core < best_distance
			if is_equal_approx(distance_to_core, best_distance):
				better = int(candidate.get("id", -1)) < int(best.get("candidate_id", 2147483647))
		if better:
			best_score = score
			best_count = target_count
			best_distance = distance_to_core
			best = {"position": center, "score": score, "target_count": target_count, "candidate_id": int(candidate.get("id", -1))}
	return best


func _threat_weight(battle: Variant, enemy: Dictionary, damage: float) -> float:
	## Peso de amenaza: qué tan grave es dejar vivo a este enemigo ahora.
	var weight: float = 1.0
	var kind: String = str(enemy.get("kind", ""))
	match kind:
		"runner": weight += 1.0
		"shaman": weight += 2.0
		"brute", "elite": weight += 1.5
		_:
			if kind == str(battle.get("encounter_boss_id")): weight += 2.5
	if bool(enemy.get("elite_variant", false)):
		weight += 1.0
	var eta: float = float(battle.call("_enemy_impact_eta", enemy))
	if eta <= 3.0:
		weight += 3.0
	elif eta <= 6.0:
		weight += 1.5
	if float(enemy.get("hp", INF)) <= damage:
		weight += 0.5
	return weight


func _summarize(runs: Array[Dictionary]) -> Dictionary:
	var output: Dictionary = {}
	for roster_size: int in [2, 3]:
		output[str(roster_size)] = {}
		for arm: String in ARMS:
			var selected: Array[Dictionary] = []
			for row: Dictionary in runs:
				if int(row.get("roster_size", 0)) == roster_size and str(row.get("arm", "")) == arm:
					selected.append(row)
			var wins: int = 0
			var elapsed_total: float = 0.0
			var core_total: float = 0.0
			var min_core: float = INF
			var max_core: float = -INF
			var tree_damage: float = 0.0
			var guardian_damage: float = 0.0
			var pulses: int = 0
			var pulse_targets: float = 0.0
			for row: Dictionary in selected:
				if bool(row.get("won", false)): wins += 1
				elapsed_total += float(row.get("elapsed_s", 0.0))
				var core_pct: float = float(row.get("core_remaining_pct", 0.0))
				core_total += core_pct
				min_core = minf(min_core, core_pct)
				max_core = maxf(max_core, core_pct)
				tree_damage += float(row.get("tree_basic_damage", 0.0))
				guardian_damage += float(row.get("guardian_basic_damage", 0.0))
				pulses += int(row.get("tree_basic_pulses_with_targets", 0))
				pulse_targets += float(row.get("tree_avg_targets_per_pulse", 0.0)) * float(row.get("tree_basic_pulses_with_targets", 0))
			var count: int = maxi(1, selected.size())
			output[str(roster_size)][arm] = {
				"runs": selected.size(),
				"wins": wins,
				"wins_of_runs": "%d/%d" % [wins, selected.size()],
				"avg_elapsed_s": snappedf(elapsed_total / float(count), 0.1),
				"avg_core_remaining_pct": snappedf(core_total / float(count), 0.01),
				"min_core_remaining_pct": snappedf(min_core, 0.01) if min_core != INF else null,
				"max_core_remaining_pct": snappedf(max_core, 0.01) if max_core != -INF else null,
				"avg_tree_damage": snappedf(tree_damage / float(count), 0.1),
				"total_guardian_basic_damage": snappedf(guardian_damage, 0.001),
				"avg_targets_per_pulse": snappedf(pulse_targets / float(maxi(1, pulses)), 0.001)
			}
	return output


func _acceptance(runs: Array[Dictionary]) -> Dictionary:
	var checks: Array[Dictionary] = []
	for roster_size: int in [2, 3]:
		var afk: Array[Dictionary] = _runs_for(runs, roster_size, "afk")
		var group: Array[Dictionary] = _runs_for(runs, roster_size, "biggest_group")
		var threat: Array[Dictionary] = _runs_for(runs, roster_size, "threat_priority")
		checks.append({"id": "afk%d_loses_all" % roster_size, "pass": _wins(afk) == 0, "detail": "AFK %d: %d/%d victorias" % [roster_size, _wins(afk), afk.size()]})
		checks.append({"id": "group%d_wins_at_least_2" % roster_size, "pass": _wins(group) >= 2, "detail": "grupo más grande %d: %d/%d victorias" % [roster_size, _wins(group), group.size()]})
		checks.append({"id": "threat%d_wins_at_least_2" % roster_size, "pass": _wins(threat) >= 2, "detail": "prioriza amenazas %d: %d/%d victorias" % [roster_size, _wins(threat), threat.size()]})
	var silent: bool = true
	var hitting: bool = true
	var silent_detail: Array[String] = []
	var hitting_detail: Array[String] = []
	for row: Dictionary in runs:
		if str(row.get("arm", "")) == "afk":
			continue
		if float(row.get("guardian_basic_damage", 0.0)) > 0.0 or int(row.get("guardian_basic_attacks", 0)) > 0:
			silent = false
			silent_detail.append(str(row.get("run_id", "")))
		if int(row.get("tree_basic_attacks", 0)) <= 0:
			hitting = false
			hitting_detail.append(str(row.get("run_id", "")))
	checks.append({"id": "oracle_runs_have_silent_guardians", "pass": silent, "detail": "con básicos de guardián: %s" % str(silent_detail)})
	checks.append({"id": "oracle_runs_fire_the_circle", "pass": hitting, "detail": "sin pulsos: %s" % str(hitting_detail)})
	var group_total: int = _wins(_runs_for(runs, 2, "biggest_group")) + _wins(_runs_for(runs, 3, "biggest_group"))
	var threat_total: int = _wins(_runs_for(runs, 2, "threat_priority")) + _wins(_runs_for(runs, 3, "threat_priority"))
	var afk_total: int = _wins(_runs_for(runs, 2, "afk")) + _wins(_runs_for(runs, 3, "afk"))
	checks.append({"id": "both_oracles_win_more_than_afk", "pass": group_total > afk_total and threat_total > afk_total, "detail": "grupo %d/6, amenazas %d/6, AFK %d/6" % [group_total, threat_total, afk_total]})
	var passed: bool = true
	for check: Dictionary in checks:
		if not bool(check.get("pass", false)): passed = false
	return {"pass": passed, "checks": checks}


func _runs_for(runs: Array[Dictionary], roster_size: int, arm: String) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	for row: Dictionary in runs:
		if int(row.get("roster_size", 0)) == roster_size and str(row.get("arm", "")) == arm:
			selected.append(row)
	return selected


func _wins(runs: Array[Dictionary]) -> int:
	var wins: int = 0
	for row: Dictionary in runs:
		if bool(row.get("won", false)): wins += 1
	return wins


func _roster_for_size(roster_size: int) -> Dictionary:
	var team: Array[String] = BASE_ROSTER.duplicate()
	if roster_size >= 3:
		team.append(THIRD_GUARDIAN)
	var posts: Array[String] = ["north", "east", "south"]
	var roster: Array[Dictionary] = []
	for slot: int in range(team.size()):
		roster.append({"roster_instance_id": "combat29:%s" % team[slot], "definition_id": team[slot], "post_id": posts[slot]})
	return {"team": team, "roster": roster}


func _profile_snapshot() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_FILE))
	return parsed if parsed is Dictionary else {}


func _output_directory() -> String:
	return OUTPUT_DIR
