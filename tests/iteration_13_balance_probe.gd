extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const STEP: float = 1.0 / 60.0
const SEED: int = 42
const TEAM: Array[String] = ["archer", "mage"]
const MAX_SECONDS: float = 120.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== Plan 13 balance probe: A/B, signature policies, and one alternate seed ===")
	var rows: Array[Dictionary] = []
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/scenarios/iteration_13_90s_two_fronts.json"))
	var softened_fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/scenarios/iteration_13_90s_two_fronts_52.json"))
	rows.append(await _simulate("legacy_static", {}, "two", SEED))
	rows.append(await _simulate("assigned_posts", {}, "two", SEED))
	rows.append(await _simulate("legacy_static", fixture, "two", SEED))
	rows.append(await _simulate("assigned_posts", fixture, "two", SEED))
	rows.append(await _simulate("assigned_posts", fixture, "none", SEED))
	rows.append(await _simulate("assigned_posts", fixture, "archer_only", SEED))
	rows.append(await _simulate("assigned_posts", fixture, "mage_only", SEED))
	rows.append(await _simulate("assigned_posts", fixture, "two", 7319))
	rows.append(await _simulate("assigned_posts", softened_fixture, "none", SEED))
	rows.append(await _simulate("assigned_posts", softened_fixture, "archer_only", SEED))
	rows.append(await _simulate("assigned_posts", softened_fixture, "mage_only", SEED))
	rows.append(await _simulate("assigned_posts", softened_fixture, "two", SEED))
	print("BALANCE_COMPARISON | " + JSON.stringify(rows))
	quit(0)

func _simulate(mode: String, fixture: Dictionary, signature_policy: String = "two", seed_value: int = SEED) -> Dictionary:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	var config: Dictionary = {
		"run_id": "plan13-balance-%s-%s-seed-%d" % [mode, signature_policy, seed_value],
		"seed": seed_value,
		"team": TEAM.duplicate(),
		"defense_mode": "tree",
		"tree_addons": true,
		"addon_loadout": ["thorn", "thorn"],
		"deployment_mode": mode
	}
	if mode == "assigned_posts":
		config["guardian_capacity"] = 2
		config["eligible_guardian_count"] = 2
		config["roster"] = [
			{"roster_instance_id": "run:archer", "definition_id": "archer", "post_id": "north"},
			{"roster_instance_id": "run:mage", "definition_id": "mage", "post_id": "south"}
		]
	battle.setup(config)
	if not fixture.is_empty():
		_set_fixture_schedule(battle, fixture)
	var results: Array[Dictionary] = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: results.append(result))
	battle.start_battle()
	var archer_cast: Dictionary = {"at_s": -1.0, "used": false}
	var mage_cast: Dictionary = {"at_s": -1.0, "used": false}
	var loot_choices: int = 0
	var completion_times: Array[float] = []
	var previous_completions: int = 0
	for frame: int in range(int(MAX_SECONDS / STEP)):
		if battle.finished: break
		var elapsed: float = float(battle.elapsed)
		if signature_policy in ["two", "archer_only"] and not bool(archer_cast["used"]) and elapsed >= 38.0 and elapsed <= 54.0 and _skill_target_valid(battle, mode, "archer"):
			var cast_ok: bool = _cast_signature(battle, mode, "archer")
			if cast_ok:
				archer_cast = {"at_s": snappedf(elapsed, 0.001), "used": true}
		if signature_policy in ["two", "mage_only"] and not bool(mage_cast["used"]) and elapsed >= 68.0 and elapsed <= 84.0 and _skill_target_valid(battle, mode, "mage"):
			var cast_ok: bool = _cast_signature(battle, mode, "mage")
			if cast_ok:
				mage_cast = {"at_s": snappedf(elapsed, 0.001), "used": true}
		battle.step(STEP)
		loot_choices += _apply_pending_loot(battle)
		while int(battle.completed_waves) > previous_completions:
			completion_times.append(snappedf(float(battle.elapsed), 0.001))
			previous_completions += 1
	var result: Dictionary = results[0] if not results.is_empty() else {}
	var row: Dictionary = {
		"mode": mode,
		"scenario_id": str(fixture.get("id", "campaign_12.2")) if not fixture.is_empty() else "campaign_12.2",
		"seed": seed_value,
		"team": TEAM.duplicate(),
		"loadout": "balanced equipment; two thorn add-ons; no purchased talents",
		"manual_policy": _manual_policy_description(signature_policy),
		"outcome": str(result.get("outcome", "unfinished")),
		"elapsed_s": snappedf(float(result.get("elapsed", battle.elapsed)), 0.001),
		"kills": int(result.get("kills", battle.kills)),
		"spawned": int(battle.spawned),
		"core_fraction": snappedf(float(result.get("core", battle.core / maxf(1.0, battle.core_max))), 0.001),
		"completed_waves": int(result.get("completed_waves", battle.completed_waves)),
		"phase_completion_times_s": completion_times,
		"abilities_used": int(result.get("abilities_used", battle.abilities_used)),
		"archer_signature": archer_cast,
		"mage_signature": mage_cast,
		"loot_choices": loot_choices,
		"damage_by_sector": result.get("damage_by_sector", battle.damage_by_sector.duplicate()),
		"content_version": str(battle.content_version),
		"config_valid": bool(battle.content_valid)
	}
	battle.queue_free()
	await process_frame
	return row

func _manual_policy_description(signature_policy: String) -> String:
	match signature_policy:
		"none": return "sin firmas; botín pendiente elegido inmediatamente"
		"archer_only": return "una Descarga de Vigía en 38-54s ante el primer blanco válido; botín inmediato"
		"mage_only": return "unas Raíces de Tejedor en 68-84s ante el primer blanco válido; botín inmediato"
		_: return "una Descarga de Vigía en 38-54s y unas Raíces de Tejedor en 68-84s, primer blanco válido; botín inmediato"

func _set_fixture_schedule(battle: Node, fixture: Dictionary) -> void:
	var phases: Array = fixture.get("phases", [])
	var duration: float = float(fixture.get("phase_duration_s", 30.0))
	battle.active_waves.clear()
	battle.encounter_schedule.clear()
	battle.wave_event_totals.clear()
	battle.wave_events_spawned.clear()
	for phase_index: int in range(phases.size()):
		var phase: Dictionary = phases[phase_index]
		battle.active_waves.append(phase.duplicate(true))
		var events: Array = phase.get("events", [])
		battle.wave_event_totals.append(events.size())
		battle.wave_events_spawned.append(0)
		for event: Dictionary in events:
			var scheduled: Dictionary = event.duplicate(true)
			scheduled["at"] = phase_index * duration + float(event.get("at", 0.0))
			scheduled["wave_id"] = phase_index + 1
			battle.encounter_schedule.append(scheduled)
	battle.phase_duration = duration
	battle.ritual_duration = duration * float(phases.size())
	battle.encounter_schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	battle.encounter_cursor = 0
	battle.spawn_timer = float(battle.encounter_schedule[0].get("at", 0.0)) if not battle.encounter_schedule.is_empty() else 0.0

func _skill_target_valid(battle: Node, mode: String, definition_id: String) -> bool:
	if mode == "assigned_posts":
		for guardian: Dictionary in battle.get_status().get("guardians", []):
			if str(guardian.get("definition_id", guardian.get("unit", ""))) == definition_id:
				return bool(guardian.get("signature_ready", false))
		return false
	var slot: int = TEAM.find(definition_id)
	var ability_index: int = slot * 2
	var targets: Array = battle.get_status().get("skill_targets", [])
	return ability_index >= 0 and ability_index < targets.size() and bool(targets[ability_index].get("valid", false))

func _cast_signature(battle: Node, mode: String, definition_id: String) -> bool:
	if mode == "assigned_posts": return battle.cast_signature("run:" + definition_id)
	var slot: int = TEAM.find(definition_id)
	return slot >= 0 and battle.cast_ability(slot * 2)

func _apply_pending_loot(battle: Node) -> int:
	var applied: int = 0
	for drop: Dictionary in battle.pending_loot.duplicate(true):
		var target_kind: String = "hero" if str(drop.get("kind", "")) == "ward" else "addon"
		var target_slot: int = 0
		if battle.apply_battle_loot(int(drop.get("id", -1)), target_kind, target_slot):
			applied += 1
	return applied
