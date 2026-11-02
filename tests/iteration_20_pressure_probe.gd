extends SceneTree
## Comparación determinista de límites AFK y árbol activo sobre la horda histórica 16.
## Simula Battle directamente: no instancia Main, HUD, ventanas ni sistemas de guardado.

const Battle = preload("res://scripts/battle.gd")
const OUTPUT_DIR: String = "res://evidence/iteracion-20/pressure20"
const SCENARIO_FILES: Dictionary = {
	"iteration_16_horde": "res://data/scenarios/iteration_16_horde.json",
	"iteration_20_horde": "res://data/scenarios/iteration_20_horde.json"
}
const CENTER: Vector2 = Vector2(450.0, 350.0)
const FIXED_DT: float = 1.0 / 60.0
const MAX_TICKS: int = 300 * 60
const SEEDS: Array[int] = [17, 42, 73]
const BASE_ROSTER: Array[String] = ["sentinel", "archer"]
const THIRD_GUARDIAN: String = "mage"

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scenario_id: String = _requested_scenario_id()
	if not SCENARIO_FILES.has(scenario_id):
		push_error("PRESSURE20 | escenario desconocido: " + scenario_id)
		quit(2)
		return
	var output_path: String = _output_directory()
	if DirAccess.make_dir_recursive_absolute(output_path) != OK:
		push_error("PRESSURE20 | no se pudo crear el directorio de evidencia")
		quit(2)
		return
	var runs: Array[Dictionary] = []
	for roster_size: int in [2, 3]:
		for seed: int in SEEDS:
			for arm: String in ["afk", "aim_circle"]:
				var result: Dictionary = _simulate(seed, roster_size, arm, scenario_id)
				runs.append(result)
				if not bool(result.get("simulation_completed", false)):
					failures.append("%s seed=%d roster=%d" % [arm, seed, roster_size])
				_validate_run(result)
	_validate_pairs(runs)
	var document: Dictionary = {
		"schema_version": 1,
		"experiment_id": "pressure20-afk-vs-aim-circle",
		"scope": "Battle directo; no es una partida humana ni una medición de rendimiento",
		"scenario_id": scenario_id,
		"scenario_file": SCENARIO_FILES[scenario_id],
		"combat_profile_id": "tree_command_20",
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"simulation": {"fixed_dt_s": FIXED_DT, "max_ticks": MAX_TICKS, "seeds": SEEDS.duplicate(), "roster_sizes": [2, 3]},
		"arms": {
			"afk": "Básico del árbol apagado; todos los guardianes automáticos activos; sin poderes, emergencia ni activación humana.",
			"aim_circle": "Básico del árbol sostenido; cada 0,1 s elige determinísticamente el centro legal entre los enemigos vivos que maximiza la puntuación de amenazas alcanzadas; sin latencia, error de cursor ni poderes.",
			"choices": "Todas las cartas de progresión se saltean al aparecer en ambas ramas. Los premios temporales automáticos propios de la horda permanecen y se registran.",
			"loadout": "Equipo equilibrado, talentos 0, add-ons desactivados, sin snapshots de equipo, afinidades ni poderes/emergencias activados."
		},
		"runs": runs,
		"summary": _summarize(runs),
		"paired_consistency": _paired_consistency(runs),
		"seed_variance": _seed_variance(runs),
		"failures": failures
	}
	var json_path: String = output_path.path_join("pressure20-%s.json" % scenario_id)
	var file: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		push_error("PRESSURE20 | no se pudo escribir la evidencia de corrida")
		quit(2)
		return
	file.store_string(JSON.stringify(document, "\t"))
	file.close()
	print("PRESSURE20 | " + JSON.stringify({"runs": runs.size(), "failures": failures.size(), "summary": document["summary"], "evidence": json_path}))
	for failure: String in failures:
		printerr("PRESSURE20_FAIL | " + failure)
	quit(0 if failures.is_empty() and runs.size() == 12 else 1)


func _simulate(seed: int, roster_size: int, arm: String, scenario_id: String) -> Dictionary:
	var roster_data: Dictionary = _roster_for_size(roster_size)
	var run_id: String = "pressure20-%s-n%d-s%d" % [arm, roster_size, seed]
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": scenario_id,
		"scenario_file": str(SCENARIO_FILES[scenario_id]),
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
		push_error("PRESSURE20 | configuración inválida %s: %s" % [run_id, str(errors)])
		battle.queue_free()
		return {"run_id": run_id, "seed": seed, "roster_size": roster_size, "arm": arm, "simulation_completed": false, "configuration_errors": errors}
	var captured_results: Array[Dictionary] = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: captured_results.append(result.duplicate(true)))
	battle.start_battle()
	if arm == "afk":
		battle.set_manual_aim(CENTER, false)
	var max_alive: int = 0
	var max_queued: int = 0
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
					push_error("PRESSURE20 | no se pudo saltear la carta %s (%s)" % [choice_id, str(skipped)])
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
	for event: Dictionary in battle.get("combat_events"):
		if str(event.get("type", "")) == "run_choice_selected":
			selected_progression_choices.append(event.duplicate(true))
		elif str(event.get("type", "")) == "director_live_cap_changed":
			cap_changes.append(event.duplicate(true))
	var final_outcome: String = str(result.get("outcome", "unfinished"))
	var core_max: float = float(battle.get("core_max"))
	var core: float = float(battle.get("core"))
	var row: Dictionary = {
		"run_id": run_id,
		"seed": seed,
		"roster_size": roster_size,
		"scenario_id": scenario_id,
		"roster": roster_data["roster"].duplicate(true),
		"arm": arm,
		"simulation_completed": bool(battle.get("finished")) and not result.is_empty(),
		"outcome": final_outcome,
		"won": bool(result.get("won", false)),
		"elapsed_s": snappedf(float(battle.get("elapsed")), 0.001),
		"ticks": ticks,
		"core_remaining": snappedf(core, 0.001),
		"core_max": snappedf(core_max, 0.001),
		"core_remaining_pct": snappedf(100.0 * core / maxf(1.0, core_max), 0.01),
		"core_damage": snappedf(float(battle.get("core_damage")), 0.001),
		"first_core_damage_s": snappedf(first_core_damage_s, 0.001) if first_core_damage_s >= 0.0 else null,
		"kills": int(battle.get("kills")),
		"spawned": int(battle.get("spawned")),
		"max_alive_enemies": max_alive,
		"max_queued_enemies": max_queued,
		"director": result.get("director", battle.call("_director_summary")),
		"live_cap_changes": cap_changes,
		"boss_spawned": bool(battle.get("boss_spawned")),
		"boss_defeated": bool(battle.get("boss_defeated")),
		"boss_kills": int(battle.get("boss_kills")),
		"completed_chapters": battle.get("completed_wave_ids").duplicate(),
		"tree_basic_damage": snappedf(float(battle.get("tree_basic_damage_real")), 0.001),
		"tree_basic_attacks": int(battle.get("tree_basic_attacks")),
		"tree_basic_hits": int(battle.get("tree_basic_shots_hit")),
		"tree_basic_misses": int(battle.get("tree_basic_shots_missed")),
		"guardian_basic_damage": snappedf(guardian_damage, 0.001),
		"guardian_basic_metrics": guardian_metrics,
		"tree_damage_share_pct": snappedf(100.0 * float(battle.get("tree_basic_damage_real")) / maxf(0.001, float(battle.get("tree_basic_damage_real")) + guardian_damage), 0.01),
		"guardian_damage_share_pct": snappedf(100.0 * guardian_damage / maxf(0.001, float(battle.get("tree_basic_damage_real")) + guardian_damage), 0.01),
		"tree_emergency_uses": int(battle.get("tree_emergency_uses")),
		"abilities_used": int(battle.get("abilities_used")),
		"skill_uses": battle.get("skill_uses").duplicate(true),
		"choices_skipped": choices_skipped,
		"selected_progression_choices": selected_progression_choices,
		"loot_applied": int(battle.get("loot_applied")),
		"loot_skipped": int(battle.get("loot_skipped")),
		"chapter_rewards": battle.get("completed_encounter_rewards").duplicate(),
		"run_level": int(progression_state.get("run_level", 1)),
		"upgrade_ranks": progression_state.get("upgrade_ranks", {}).duplicate(true)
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
			var avg_core_pct: float = 0.0
			var avg_kills: float = 0.0
			var avg_tree_damage: float = 0.0
			var avg_guardian_damage: float = 0.0
			var avg_first_damage: float = 0.0
			var first_damage_count: int = 0
			var max_alive: int = 0
			var max_run_level: int = 1
			for row: Dictionary in selected:
				if bool(row.get("won", false)): wins += 1
				avg_core_pct += float(row.get("core_remaining_pct", 0.0))
				avg_kills += float(row.get("kills", 0))
				avg_tree_damage += float(row.get("tree_basic_damage", 0.0))
				avg_guardian_damage += float(row.get("guardian_basic_damage", 0.0))
				if row.get("first_core_damage_s") != null:
					avg_first_damage += float(row.get("first_core_damage_s"))
					first_damage_count += 1
				max_alive = maxi(max_alive, int(row.get("max_alive_enemies", 0)))
				max_run_level = maxi(max_run_level, int(row.get("run_level", 1)))
			var denominator: float = maxf(1.0, float(selected.size()))
			output[str(roster_size)][arm] = {
				"runs": selected.size(),
				"wins": wins,
				"wins_of_runs": "%d/%d" % [wins, selected.size()],
				"mean_core_remaining_pct": snappedf(avg_core_pct / denominator, 0.01),
				"mean_kills": snappedf(avg_kills / denominator, 0.01),
				"mean_tree_basic_damage": snappedf(avg_tree_damage / denominator, 0.01),
				"mean_guardian_basic_damage": snappedf(avg_guardian_damage / denominator, 0.01),
				"mean_first_core_damage_s_when_any": snappedf(avg_first_damage / maxf(1.0, float(first_damage_count)), 0.001),
				"runs_with_core_damage": first_damage_count,
				"max_live_enemies_observed": max_alive,
				"max_run_level": max_run_level
			}
	return output


func _validate_run(row: Dictionary) -> void:
	if not bool(row.get("simulation_completed", false)):
		return
	var label: String = "%s n%d s%d" % [str(row.get("arm", "")), int(row.get("roster_size", 0)), int(row.get("seed", 0))]
	if int(row.get("abilities_used", -1)) != 0:
		failures.append("%s activó una habilidad" % label)
	if int(row.get("tree_emergency_uses", -1)) != 0:
		failures.append("%s usó emergencia" % label)
	var recorded_skill_uses: Variant = row.get("skill_uses", [])
	var skill_use_total: int = 0
	if recorded_skill_uses is Array:
		for use_count: Variant in recorded_skill_uses:
			skill_use_total += int(use_count)
	elif recorded_skill_uses is Dictionary:
		for use_count: Variant in recorded_skill_uses.values():
			skill_use_total += int(use_count)
	if skill_use_total > 0:
		failures.append("%s registró poderes" % label)
	if not row.get("selected_progression_choices", []).is_empty():
		failures.append("%s seleccionó una mejora" % label)
	if float(row.get("guardian_basic_damage", 0.0)) <= 0.0:
		failures.append("%s no produjo daño automático de guardianes" % label)
	if str(row.get("arm", "")) == "afk" and float(row.get("tree_basic_damage", -1.0)) != 0.0:
		failures.append("%s disparó el básico del árbol en brazo AFK" % label)
	if str(row.get("arm", "")) == "aim_circle" and int(row.get("tree_basic_attacks", 0)) <= 0:
		failures.append("%s no disparó el básico del árbol" % label)
	if str(row.get("arm", "")) == "aim_circle" and int(row.get("tree_basic_hits", 0)) != int(row.get("tree_basic_attacks", 0)):
		failures.append("%s registró un pulso sin impacto" % label)


func _validate_pairs(runs: Array[Dictionary]) -> void:
	for roster_size: int in [2, 3]:
		for seed: int in SEEDS:
			var afk: Dictionary = _find_run(runs, roster_size, seed, "afk")
			var active: Dictionary = _find_run(runs, roster_size, seed, "aim_circle")
			if afk.is_empty() or active.is_empty():
				failures.append("falta pareja n%d s%d" % [roster_size, seed])


func _paired_consistency(runs: Array[Dictionary]) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for roster_size: int in [2, 3]:
		for seed: int in SEEDS:
			var afk: Dictionary = _find_run(runs, roster_size, seed, "afk")
			var active: Dictionary = _find_run(runs, roster_size, seed, "aim_circle")
			if afk.is_empty() or active.is_empty():
				continue
			output.append({
				"roster_size": roster_size,
				"seed": seed,
				"skipped_choice_ids_equal": _choice_ids(afk) == _choice_ids(active),
				"completed_chapters_equal": afk.get("completed_chapters", []) == active.get("completed_chapters", []),
				"automatic_loot_count_equal": int(afk.get("loot_applied", -1)) == int(active.get("loot_applied", -2))
			})
	return output


func _requested_scenario_id() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--scenario="):
			return argument.trim_prefix("--scenario=").strip_edges()
	return "iteration_16_horde"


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


func _find_run(runs: Array[Dictionary], roster_size: int, seed: int, arm: String) -> Dictionary:
	for row: Dictionary in runs:
		if int(row.get("roster_size", 0)) == roster_size and int(row.get("seed", 0)) == seed and str(row.get("arm", "")) == arm:
			return row
	return {}


func _choice_ids(row: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for choice: Dictionary in row.get("choices_skipped", []):
		ids.append(str(choice.get("choice_id", "")))
	return ids


func _seed_variance(runs: Array[Dictionary]) -> Dictionary:
	var output: Dictionary = {}
	for roster_size: int in [2, 3]:
		output[str(roster_size)] = {}
		for arm: String in ["afk", "aim_circle"]:
			var signatures: Dictionary = {}
			for row: Dictionary in runs:
				if int(row.get("roster_size", 0)) != roster_size or str(row.get("arm", "")) != arm:
					continue
				var signature: String = "%s|%s|%s|%s|%s" % [str(row.get("outcome", "")), str(row.get("core_remaining_pct", "")), str(row.get("kills", "")), str(row.get("tree_basic_damage", "")), str(row.get("guardian_basic_damage", ""))]
				signatures[signature] = true
			output[str(roster_size)][arm] = {"distinct_result_signatures": signatures.size(), "identical_across_three_seeds": signatures.size() == 1}
	return output
