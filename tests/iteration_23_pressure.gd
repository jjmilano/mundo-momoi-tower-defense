extends SceneTree
## Aceptación F1 (iteración 23): presión del director, escalado por capítulo,
## élites variantes y presupuesto por rol sobre la horda 20.
## Simula Battle directamente: no instancia Main, HUD, ventanas ni guardado.
## No mide rendimiento real (p95); eso queda para la captura/benchmark de F5.

const Battle = preload("res://scripts/battle.gd")
const OUTPUT_DIR: String = "res://evidence/iteracion-23/pressure23"
const SCENARIO_ID: String = "iteration_20_horde"
const SCENARIO_FILE: String = "res://data/scenarios/iteration_20_horde.json"
const CENTER: Vector2 = Vector2(450.0, 350.0)
const FIXED_DT: float = 1.0 / 60.0
const MAX_TICKS: int = 300 * 60
const SEEDS: Array[int] = [17, 42, 73]
const BASE_ROSTER: Array[String] = ["sentinel", "archer"]
const THIRD_GUARDIAN: String = "mage"
# Iteración 24 (W5): objetivo de ritmo. No relaja los gates F1; añade uno nuevo.
const EMPTY_SECONDS_OBJECTIVE: float = 20.0
const PACING_SAMPLE_INTERVAL: float = 1.0

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var output_path: String = _output_directory()
	if DirAccess.make_dir_recursive_absolute(output_path) != OK:
		push_error("PRESSURE23 | no se pudo crear el directorio de evidencia")
		quit(2)
		return
	var runs: Array[Dictionary] = []
	for roster_size: int in [2, 3]:
		for seed: int in SEEDS:
			for arm: String in ["afk", "aim_circle"]:
				var result: Dictionary = _simulate(seed, roster_size, arm)
				runs.append(result)
				if not bool(result.get("simulation_completed", false)):
					failures.append("%s seed=%d roster=%d" % [arm, seed, roster_size])
				_validate_run(result)
	var acceptance: Dictionary = _acceptance(runs)
	for check: Dictionary in acceptance.get("checks", []):
		if not bool(check.get("pass", false)):
			failures.append("aceptación F1: %s (%s)" % [str(check.get("id", "?")), str(check.get("detail", ""))])
	var document: Dictionary = {
		"schema_version": 1,
		"experiment_id": "pressure23-f1-acceptance",
		"scope": "Battle directo; no es una partida humana. Sin poderes, latencia ni error de cursor.",
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": "tree_command_20",
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"simulation": {"fixed_dt_s": FIXED_DT, "max_ticks": MAX_TICKS, "seeds": SEEDS.duplicate(), "roster_sizes": [2, 3]},
		"pacing_objective": {
			"empty_seconds_target_s": EMPTY_SECONDS_OBJECTIVE,
			"sample_interval_s": PACING_SAMPLE_INTERVAL,
			"note": "Objetivo de ritmo de iteración 24 (W5), aditivo: no modifica los gates F1."
		},
		"runs": runs,
		"summary": _summarize(runs),
		"acceptance": acceptance,
		"failures": failures
	}
	var json_path: String = output_path.path_join("pressure23-%s.json" % SCENARIO_ID)
	var file: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		push_error("PRESSURE23 | no se pudo escribir la evidencia")
		quit(2)
		return
	file.store_string(JSON.stringify(document, "\t"))
	file.close()
	print("PRESSURE23 | " + JSON.stringify({"runs": runs.size(), "failures": failures.size(), "acceptance_pass": bool(acceptance.get("pass", false)), "summary": document["summary"], "evidence": json_path}))
	for failure: String in failures:
		printerr("PRESSURE23_FAIL | " + failure)
	quit(0 if failures.is_empty() and runs.size() == 12 else 1)


func _simulate(seed: int, roster_size: int, arm: String) -> Dictionary:
	var roster_data: Dictionary = _roster_for_size(roster_size)
	var run_id: String = "pressure23-%s-n%d-s%d" % [arm, roster_size, seed]
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": true,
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
		push_error("PRESSURE23 | configuración inválida %s: %s" % [run_id, str(errors)])
		battle.queue_free()
		return {"run_id": run_id, "seed": seed, "roster_size": roster_size, "arm": arm, "simulation_completed": false, "configuration_errors": errors}
	var captured_results: Array[Dictionary] = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: captured_results.append(result.duplicate(true)))
	battle.start_battle()
	if arm == "afk":
		battle.set_manual_aim(CENTER, false)
	var max_alive: int = 0
	var max_queued: int = 0
	var pacing_samples: Array[Dictionary] = []
	var pacing_empty_windows: Array[Dictionary] = []
	var pacing_sample_timer: float = 0.0
	var empty_last: float = 0.0
	var empty_window_start: float = -1.0
	var empty_window_end: float = -1.0
	var empty_window_opened_at: float = 0.0
	var first_core_damage_s: float = -1.0
	var choices_skipped: Array[Dictionary] = []
	var ticks: int = 0
	var no_progress_guard: int = 0
	var focus_update_timer: float = 0.0
	var focus_point: Vector2 = CENTER
	var focus_has_target: bool = false
	while not bool(battle.get("finished")) and ticks < MAX_TICKS:
		if bool(battle.get("awaiting_choice")):
			var skipped_any: bool = false
			for _choice_guard: int in range(8):
				var progression: Variant = battle.get("progression")
				if progression == null or not is_instance_valid(progression):
					break
				var progression_state: Dictionary = progression.get_state()
				var pending: Array = progression_state.get("pending_choices", [])
				if pending.is_empty():
					break
				var choice_id: String = str(pending[0].get("choice_id", ""))
				var skipped: Dictionary = battle.skip_run_choice(choice_id)
				if not bool(skipped.get("accepted", false)):
					push_error("PRESSURE23 | no se pudo saltear la carta %s (%s)" % [choice_id, str(skipped)])
					no_progress_guard += 1
					break
				choices_skipped.append({"time_s": snappedf(float(battle.get("elapsed")), 0.001), "choice_id": choice_id})
				skipped_any = true
			if bool(battle.get("awaiting_choice")) and not skipped_any:
				no_progress_guard += 1
				if no_progress_guard > 2:
					break
			else:
				no_progress_guard = 0
		if arm == "aim_circle" and bool(battle.get("running")) and not bool(battle.get("awaiting_choice")):
			focus_update_timer -= FIXED_DT
			if focus_update_timer <= 0.0:
				var focus: Dictionary = _best_focus_center(battle)
				focus_has_target = not focus.is_empty()
				if focus_has_target:
					focus_point = focus.get("position", CENTER)
				focus_update_timer = 0.1
			else:
				focus_update_timer = maxf(0.0, focus_update_timer)
			battle.set_manual_aim(focus_point if focus_has_target else CENTER, focus_has_target)
		elif arm == "afk":
			battle.set_manual_aim(CENTER, false)
		battle.step(FIXED_DT)
		ticks += 1
		if first_core_damage_s < 0.0 and float(battle.get("core_damage")) > 0.0:
			first_core_damage_s = float(battle.get("elapsed"))
		var alive_now: int = 0
		for enemy: Dictionary in battle.get("enemies"):
			if float(enemy.get("hp", 0.0)) > 0.0:
				alive_now += 1
		max_alive = maxi(max_alive, alive_now)
		max_queued = maxi(max_queued, int(battle.get("run_spawn_queue").size()))
		# Iteración 24 (W5): evidencia de huecos de presión (aditiva, no altera la simulación).
		var empty_now: float = float(battle.get("empty_seconds"))
		if empty_now > empty_last + 0.000001:
			if empty_window_start < 0.0:
				empty_window_start = float(battle.get("elapsed"))
				empty_window_opened_at = empty_last
			empty_last = empty_now
			empty_window_end = float(battle.get("elapsed"))
		elif empty_window_start >= 0.0:
			pacing_empty_windows.append({
				"start_s": snappedf(empty_window_start, 0.01),
				"end_s": snappedf(empty_window_end, 0.01),
				"duration_s": snappedf(empty_last - empty_window_opened_at, 0.01)
			})
			empty_window_start = -1.0
		pacing_sample_timer -= FIXED_DT
		if pacing_sample_timer <= 0.0:
			pacing_sample_timer += PACING_SAMPLE_INTERVAL
			pacing_samples.append({
				"t_s": snappedf(float(battle.get("elapsed")), 0.01),
				"alive": alive_now,
				"queued": int(battle.get("run_spawn_queue").size()),
				"empty_s": snappedf(empty_now, 0.01),
				"starvation_s": snappedf(float(battle.get("starvation_seconds")), 0.01)
			})
	if empty_window_start >= 0.0:
		pacing_empty_windows.append({
			"start_s": snappedf(empty_window_start, 0.01),
			"end_s": snappedf(empty_window_end, 0.01),
			"duration_s": snappedf(empty_last - empty_window_opened_at, 0.01)
		})
		empty_window_start = -1.0
	var result: Dictionary = captured_results[0] if not captured_results.is_empty() else {}
	var guardian_metrics: Array[Dictionary] = battle._guardian_basic_metrics_snapshot()
	var guardian_damage: float = 0.0
	for metric: Dictionary in guardian_metrics:
		guardian_damage += float(metric.get("useful_damage", 0.0))
	var progression_state: Dictionary = {}
	if battle.get("progression") != null and is_instance_valid(battle.get("progression")):
		progression_state = battle.get("progression").get_state()
	var selected_progression_choices: Array[Dictionary] = []
	var cap_changes: Array[Dictionary] = []
	var pacing_events: Array[Dictionary] = []
	for event: Dictionary in battle.get("combat_events"):
		var event_type: String = str(event.get("type", ""))
		if event_type == "run_choice_selected":
			selected_progression_choices.append(event.duplicate(true))
		elif event_type == "director_live_cap_changed":
			cap_changes.append(event.duplicate(true))
		elif event_type in ["director_event", "run_chapter_started", "boss_spawned", "director_deferred", "director_role_deferred"]:
			pacing_events.append(event.duplicate(true))
	var core_max: float = float(battle.get("core_max"))
	var core: float = float(battle.get("core"))
	var telemetry: Dictionary = result.get("telemetry", {})
	var director: Dictionary = result.get("director", battle.call("_director_summary"))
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
		"core_damage_pct": snappedf(100.0 * (1.0 - core / maxf(1.0, core_max)), 0.01),
		"first_core_damage_s": snappedf(first_core_damage_s, 0.001) if first_core_damage_s >= 0.0 else null,
		"kills": int(battle.get("kills")),
		"spawned": int(battle.get("spawned")),
		"max_alive_enemies": max_alive,
		"max_queued_enemies": max_queued,
		"live_cap_changes": cap_changes,
		"boss_spawned": bool(battle.get("boss_spawned")),
		"boss_defeated": bool(battle.get("boss_defeated")),
		"completed_chapters": battle.get("completed_wave_ids").duplicate(),
		"tree_basic_damage": snappedf(float(battle.get("tree_basic_damage_real")), 0.001),
		"tree_basic_attacks": int(battle.get("tree_basic_attacks")),
		"tree_basic_hits": int(battle.get("tree_basic_shots_hit")),
		"guardian_basic_damage": snappedf(guardian_damage, 0.001),
		"tree_emergency_uses": int(battle.get("tree_emergency_uses")),
		"abilities_used": int(battle.get("abilities_used")),
		"choices_skipped": choices_skipped,
		"selected_progression_choices": selected_progression_choices,
		"loot_applied": int(battle.get("loot_applied")),
		"balance_available": bool(battle.get("balance_available")),
		"balance_errors": battle.get("balance_errors").duplicate(),
		"director": director,
		"telemetry": telemetry,
		"elite_variants_spawned": int(telemetry.get("elite_variants_spawned", result.get("elite_variants_spawned", 0))),
		"elite_kills": int(telemetry.get("elite_kills", result.get("elite_kills", 0))),
		"empty_seconds": float(telemetry.get("empty_seconds", -1.0)),
		"starvation_seconds": float(telemetry.get("starvation_seconds", -1.0)),
		"role_deferred_total": int(telemetry.get("role_deferred_total", 0)),
		"pacing": {
			"samples": pacing_samples,
			"empty_windows": pacing_empty_windows,
			"events": pacing_events,
			"empty_seconds_objective_s": EMPTY_SECONDS_OBJECTIVE,
			"meets_empty_objective": float(telemetry.get("empty_seconds", -1.0)) >= 0.0 and float(telemetry.get("empty_seconds", -1.0)) <= EMPTY_SECONDS_OBJECTIVE
		},
		"run_level": int(progression_state.get("run_level", 1))
	}
	battle.queue_free()
	return row


func _roster_for_size(roster_size: int) -> Dictionary:
	var team: Array[String] = BASE_ROSTER.duplicate()
	if roster_size >= 3:
		team.append(THIRD_GUARDIAN)
	var posts: Array[String] = ["north", "east", "south"]
	var roster: Array[Dictionary] = []
	for slot: int in range(team.size()):
		roster.append({"roster_instance_id": "pressure:%s" % team[slot], "definition_id": team[slot], "post_id": posts[slot]})
	return {"team": team, "roster": roster}


func _best_focus_center(battle: Variant) -> Dictionary:
	var profile: Dictionary = battle.call("_tree_basic_definition")
	var attack_range: float = float(profile.get("range", 0.0))
	var radius: float = float(profile.get("radius", 45.0))
	var best: Dictionary = {}
	var best_score: float = -INF
	var best_count: int = -1
	var best_candidate_id: int = 2147483647
	for candidate: Dictionary in battle.get("enemies"):
		if float(candidate.get("hp", 0.0)) <= 0.0:
			continue
		var center: Vector2 = battle.call("_enemy_position", candidate)
		if CENTER.distance_to(center) > attack_range:
			continue
		var score: float = 0.0
		var target_count: int = 0
		for enemy: Dictionary in battle.get("enemies"):
			if float(enemy.get("hp", 0.0)) <= 0.0:
				continue
			var enemy_position: Vector2 = battle.call("_enemy_position", enemy)
			if center.distance_to(enemy_position) > radius + float(enemy.get("radius", 0.0)):
				continue
			target_count += 1
			var target_class: int = int(battle.call("_tree_command_target_class", enemy))
			var eta: float = float(battle.call("_enemy_impact_eta", enemy))
			var kind: String = str(enemy.get("kind", ""))
			score += 80.0 + float(2 - target_class) * 120.0
			score += maxf(0.0, 3.0 - eta) * 18.0
			if kind == "runner": score += 20.0
			elif kind == "shaman": score += 28.0
			elif kind in ["brute", "elite"] or kind == str(battle.get("encounter_boss_id")): score += 18.0
			if bool(enemy.get("elite_variant", false)): score += 16.0
			if float(enemy.get("hp", INF)) <= float(profile.get("damage", 0.0)):
				score += 12.0
		var candidate_id: int = int(candidate.get("id", 2147483647))
		var better: bool = score > best_score + 0.0001
		if is_equal_approx(score, best_score) and target_count > best_count:
			better = true
		if is_equal_approx(score, best_score) and target_count == best_count and candidate_id < best_candidate_id:
			better = true
		if better:
			best_score = score
			best_count = target_count
			best_candidate_id = candidate_id
			best = {"position": center, "score": score, "target_count": target_count, "candidate_id": candidate_id}
	return best


func _summarize(runs: Array[Dictionary]) -> Dictionary:
	var output: Dictionary = {}
	for roster_size: int in [2, 3]:
		output[str(roster_size)] = {}
		for arm: String in ["afk", "aim_circle"]:
			var selected: Array[Dictionary] = []
			for row: Dictionary in runs:
				if int(row.get("roster_size", 0)) == roster_size and str(row.get("arm", "")) == arm:
					selected.append(row)
			var wins: int = 0
			var max_core_damage_pct: float = 0.0
			var max_empty_seconds: float = 0.0
			var max_starvation_seconds: float = 0.0
			var elite_total: int = 0
			var deferred_total: int = 0
			var first_damage: float = -1.0
			for row: Dictionary in selected:
				if bool(row.get("won", false)):
					wins += 1
				max_core_damage_pct = maxf(max_core_damage_pct, float(row.get("core_damage_pct", 0.0)))
				max_empty_seconds = maxf(max_empty_seconds, float(row.get("empty_seconds", 0.0)))
				max_starvation_seconds = maxf(max_starvation_seconds, float(row.get("starvation_seconds", 0.0)))
				elite_total += int(row.get("elite_variants_spawned", 0))
				deferred_total += int(row.get("role_deferred_total", 0))
				if row.get("first_core_damage_s") != null:
					var value: float = float(row.get("first_core_damage_s"))
					first_damage = value if first_damage < 0.0 else minf(first_damage, value)
			output[str(roster_size)][arm] = {
				"runs": selected.size(),
				"wins": wins,
				"wins_of_runs": "%d/%d" % [wins, selected.size()],
				"max_core_damage_pct": snappedf(max_core_damage_pct, 0.01),
				"max_empty_seconds": snappedf(max_empty_seconds, 0.1),
				"empty_meets_objective": max_empty_seconds <= EMPTY_SECONDS_OBJECTIVE,
				"max_starvation_seconds": snappedf(max_starvation_seconds, 0.1),
				"earliest_first_core_damage_s": snappedf(first_damage, 0.001) if first_damage >= 0.0 else null,
				"elite_variants_spawned_total": elite_total,
				"role_deferred_total": deferred_total
			}
	return output


func _acceptance(runs: Array[Dictionary]) -> Dictionary:
	var checks: Array[Dictionary] = []
	var afk3: Array[Dictionary] = _runs_for(runs, 3, "afk")
	var aim3: Array[Dictionary] = _runs_for(runs, 3, "aim_circle")
	var aim2: Array[Dictionary] = _runs_for(runs, 2, "aim_circle")
	var afk3_wins: int = _wins(afk3)
	var afk3_max_damage: float = _max_core_damage(afk3)
	var aim3_wins: int = _wins(aim3)
	var aim2_wins: int = _wins(aim2)
	checks.append({"id": "afk3_wins_le_1_of_3", "pass": afk3_wins <= 1, "detail": "%d/3 victorias" % afk3_wins})
	checks.append({"id": "afk3_core_damage_le_60pct", "pass": afk3_wins == 0 or afk3_max_damage <= 60.0, "detail": "victorias AFK n3: %d; máx daño al núcleo %.2f %% (solo aplica si gana)" % [afk3_wins, afk3_max_damage]})
	checks.append({"id": "aim3_wins_2_or_3", "pass": aim3_wins >= 2, "detail": "%d/3 victorias" % aim3_wins})
	checks.append({"id": "aim2_wins_at_least_1", "pass": aim2_wins >= 1, "detail": "%d/3 victorias" % aim2_wins})
	var first_damage_ok: bool = true
	var first_damage_detail: Array[String] = []
	for row: Dictionary in aim3 + aim2:
		if row.get("first_core_damage_s") == null:
			continue
		var value: float = float(row.get("first_core_damage_s"))
		if value < 60.0:
			first_damage_ok = false
			first_damage_detail.append("%s=%0.1fs" % [str(row.get("run_id", "")), value])
	checks.append({"id": "first_tree_damage_ge_60s", "pass": first_damage_ok, "detail": "tempranos: %s" % str(first_damage_detail)})
	var starvation_ok: bool = true
	var starvation_detail: Array[String] = []
	for row: Dictionary in runs:
		var starvation_value: float = float(row.get("starvation_seconds", -1.0))
		if starvation_value < 0.0:
			starvation_ok = false
			starvation_detail.append("%s sin telemetría" % str(row.get("run_id", "")))
		elif starvation_value > 5.0:
			starvation_ok = false
			starvation_detail.append("%s=%0.1fs" % [str(row.get("run_id", "")), starvation_value])
	checks.append({"id": "starvation_seconds_le_5s", "pass": starvation_ok, "detail": "excedidos: %s" % str(starvation_detail)})
	var balance_ok: bool = true
	var balance_detail: Array[String] = []
	for row: Dictionary in runs:
		if not bool(row.get("balance_available", false)):
			balance_ok = false
			balance_detail.append(str(row.get("run_id", "")))
	checks.append({"id": "balance_loaded", "pass": balance_ok, "detail": "sin balance: %s" % str(balance_detail)})
	var elite_total: int = 0
	for row: Dictionary in runs:
		elite_total += int(row.get("elite_variants_spawned", 0))
	checks.append({"id": "elite_variants_seen", "pass": elite_total > 0, "detail": "%d élites variantes" % elite_total})
	var empty_ok: bool = true
	var empty_detail: Array[String] = []
	var empty_meeting_runs: int = 0
	for row: Dictionary in runs:
		var empty_value: float = float(row.get("empty_seconds", -1.0))
		if empty_value >= 0.0 and empty_value <= EMPTY_SECONDS_OBJECTIVE:
			empty_meeting_runs += 1
		else:
			empty_ok = false
			empty_detail.append("%s=%0.1fs" % [str(row.get("run_id", "")), empty_value])
	checks.append({"id": "empty_seconds_le_objective", "pass": empty_ok, "detail": "%d/%d carreras ≤ %0.0fs; fuera: %s" % [empty_meeting_runs, runs.size(), EMPTY_SECONDS_OBJECTIVE, str(empty_detail)]})
	var passed: bool = true
	for check: Dictionary in checks:
		if not bool(check.get("pass", false)):
			passed = false
	return {"pass": passed, "checks": checks}


func _runs_for(runs: Array[Dictionary], roster_size: int, arm: String) -> Array[Dictionary]:
	var selected: Array[Dictionary] = []
	for row: Dictionary in runs:
		if int(row.get("roster_size", 0)) == roster_size and str(row.get("arm", "")) == arm:
			selected.append(row)
	return selected


func _wins(runs: Array[Dictionary]) -> int:
	var count: int = 0
	for row: Dictionary in runs:
		if bool(row.get("won", false)):
			count += 1
	return count


func _max_core_damage(runs: Array[Dictionary]) -> float:
	var maximum: float = 0.0
	for row: Dictionary in runs:
		maximum = maxf(maximum, float(row.get("core_damage_pct", 0.0)))
	return maximum


func _validate_run(row: Dictionary) -> void:
	if not bool(row.get("simulation_completed", false)):
		return
	var label: String = "%s n%d s%d" % [str(row.get("arm", "")), int(row.get("roster_size", 0)), int(row.get("seed", 0))]
	if int(row.get("abilities_used", -1)) != 0:
		failures.append("%s activó una habilidad" % label)
	if int(row.get("tree_emergency_uses", -1)) != 0:
		failures.append("%s usó emergencia" % label)
	if not row.get("selected_progression_choices", []).is_empty():
		failures.append("%s seleccionó una mejora" % label)
	if float(row.get("guardian_basic_damage", 0.0)) <= 0.0:
		failures.append("%s no produjo daño automático de guardianes" % label)
	if str(row.get("arm", "")) == "afk" and float(row.get("tree_basic_damage", -1.0)) != 0.0:
		failures.append("%s disparó el básico del árbol en brazo AFK" % label)
	if str(row.get("arm", "")) == "aim_circle" and int(row.get("tree_basic_attacks", 0)) <= 0:
		failures.append("%s no disparó el básico del árbol" % label)


func _output_directory() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--output-dir="):
			continue
		var requested: String = argument.trim_prefix("--output-dir=").strip_edges().trim_prefix("\"").trim_suffix("\"")
		if requested.begins_with("res://"):
			return ProjectSettings.globalize_path(requested)
		if requested.is_absolute_path():
			return requested.simplify_path()
		return ProjectSettings.globalize_path("res://" + requested.trim_prefix("/"))
	return ProjectSettings.globalize_path(OUTPUT_DIR)
