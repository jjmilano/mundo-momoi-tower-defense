extends SceneTree
## G03 del plan 17: roles del director, tregua, cola diferida y reanudación sin tormenta.

const Battle = preload("res://scripts/battle.gd")

var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _run() -> void:
	_test_scenario_metadata()
	_test_truce_and_resume()
	_test_deferral()
	_test_director_log()
	if failures.is_empty():
		print("RESULT | PASS | %d director checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _make_battle(scenario_id: String, capacity: int = 2) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	var team: Array = ["archer", "mage"] if capacity == 2 else ["archer", "mage", "sentinel"]
	var roster: Array[Dictionary] = []
	for definition_id: String in team:
		roster.append({"roster_instance_id": "g03:%s" % definition_id, "definition_id": definition_id})
	battle.setup({
		"run_id": "g03-%s" % scenario_id,
		"scenario_id": scenario_id,
		"scenario_file": "res://data/scenarios/%s.json" % scenario_id,
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": capacity,
		"eligible_guardian_count": capacity,
		"seed": 42,
		"team": team,
		"roster": roster
	})
	return battle


func _test_scenario_metadata() -> void:
	var horde: Variant = _make_battle("iteration_16_horde")
	var autumn: Variant = _make_battle("iteration_16_autumn")
	_check(bool(horde.content_valid), "el escenario del claro valida con roles de director")
	_check(bool(autumn.content_valid), "el escenario de otoño valida con roles de director")
	var horde_roles: Dictionary = _role_counts(horde)
	var autumn_roles: Dictionary = _role_counts(autumn)
	_check(int(horde_roles.get("swarm", 0)) > 0 and int(horde_roles.get("threat", 0)) > 0 and int(horde_roles.get("front", 0)) > 0, "el claro combina enjambre, amenaza y frente")
	_check(int(horde_roles.get("truce", 0)) == 1 and int(autumn_roles.get("truce", 0)) == 1, "ambos santuarios incluyen una tregua")
	_check(int(autumn_roles.get("front", 0)) > int(horde_roles.get("front", 0)), "otoño acumula más frentes resistentes que el claro")
	var autumn_front_kinds: Dictionary = _front_kinds(autumn)
	_check(int(autumn_front_kinds.get("brute", 0)) > 0, "otoño incluye Demoledores en sus frentes")
	_check(_truce_has_no_enemies(horde) and _truce_has_no_enemies(autumn), "la tregua no declara enemigos")
	horde.queue_free()
	autumn.queue_free()


func _role_counts(battle: Variant) -> Dictionary:
	var counts: Dictionary = {}
	for event: Dictionary in battle.encounter_schedule:
		var role: String = str(event.get("role", "swarm"))
		counts[role] = int(counts.get(role, 0)) + 1
	return counts


func _front_kinds(battle: Variant) -> Dictionary:
	var counts: Dictionary = {}
	for event: Dictionary in battle.encounter_schedule:
		if str(event.get("role", "")) != "front":
			continue
		for kind: Variant in event.get("enemies", []):
			counts[str(kind)] = int(counts.get(str(kind), 0)) + 1
	return counts


func _truce_has_no_enemies(battle: Variant) -> bool:
	for event: Dictionary in battle.encounter_schedule:
		if str(event.get("role", "")) == "truce" and not (event.get("enemies", []) as Array).is_empty():
			return false
	return true


func _test_truce_and_resume() -> void:
	var battle: Variant = _make_battle("iteration_16_horde")
	_check(bool(battle.content_valid), "el claro carga para la prueba de tregua")
	battle.start_battle()
	var truce_index: int = -1
	for index: int in range(battle.encounter_schedule.size()):
		if str(battle.encounter_schedule[index].get("role", "")) == "truce":
			truce_index = index
			break
	_check(truce_index >= 0, "el director encuentra la tregua en el calendario")
	if truce_index < 0:
		battle.queue_free()
		return
	var truce_event: Dictionary = battle.encounter_schedule[truce_index]
	battle.run_wave_elapsed = float(truce_event.get("at", 98.0))
	battle.run_wave_index = int(truce_event.get("wave_id", 2))
	battle.encounter_cursor = truce_index
	battle.run_spawn_queue.clear()
	battle._advance_continuous_encounter()
	_check(float(battle.run_truce_remaining) > 0.0, "la tregua activa su ventana")
	var spawned_before: int = int(battle.spawned)
	battle.run_spawn_queue.append({"kind": "sprout", "sector": 0, "wave_id": 2, "event_id": "probe", "angle_offset": 0.0})
	battle._drain_run_spawn_queue()
	_check(int(battle.spawned) == spawned_before, "la tregua no deja entrar refuerzos")
	battle.run_truce_remaining = 0.0
	battle.run_spawn_cooldown = 0.0
	# Reanudar con una cola llena no debe descargar todo en un frame.
	battle.run_spawn_queue.clear()
	for index: int in range(10):
		battle.run_spawn_queue.append({"kind": "sprout", "sector": 0, "wave_id": 2, "event_id": "probe", "angle_offset": 0.0})
	var spawned_start: int = int(battle.spawned)
	var steps: int = 20
	for step_index: int in range(steps):
		battle.run_spawn_cooldown = maxf(0.0, float(battle.run_spawn_cooldown) - 0.05)
		battle._drain_run_spawn_queue()
	var spawned_after: int = int(battle.spawned)
	_check(spawned_after - spawned_start <= 8, "reanudar no descarga toda la cola en un frame (%d en 1 s)" % (spawned_after - spawned_start))
	battle.queue_free()


func _test_deferral() -> void:
	var battle: Variant = _make_battle("iteration_16_horde")
	battle.start_battle()
	battle.encounter_schedule.clear()
	battle.encounter_schedule.append({"id": "defer-probe", "at": 0.0, "sector": 0, "enemies": ["sprout", "sprout", "sprout"], "role": "swarm", "pressure": 2, "wave_id": 1})
	battle.encounter_cursor = 0
	battle.spawn_queue_limit = 2
	battle.run_spawn_queue.clear()
	battle.run_spawn_queue.append({"kind": "sprout", "sector": 0, "wave_id": 1, "event_id": "filler", "angle_offset": 0.0})
	battle.run_spawn_queue.append({"kind": "sprout", "sector": 0, "wave_id": 1, "event_id": "filler", "angle_offset": 0.0})
	battle.run_wave_elapsed = 0.0
	battle._advance_continuous_encounter()
	_check(int(battle.encounter_cursor) == 0 and int(battle.run_deferred_total) == 1, "un evento que no cabe se difiere entero")
	_check(_has_event(battle, "director_deferred"), "el diferido queda registrado")
	battle.run_spawn_queue.clear()
	battle.spawn_queue_limit = 5
	battle.run_wave_elapsed = 0.5
	battle._advance_continuous_encounter()
	_check(int(battle.encounter_cursor) == 1, "el evento diferido entra al liberar la cola")
	battle.encounter_schedule.clear()
	battle.encounter_schedule.append({"id": "discard-probe", "at": 0.0, "sector": 0, "enemies": ["sprout", "sprout", "sprout"], "role": "swarm", "pressure": 2, "wave_id": 1})
	battle.encounter_cursor = 0
	battle.spawn_queue_limit = 1
	battle.run_spawn_queue.clear()
	battle.run_spawn_queue.append({"kind": "sprout", "sector": 0, "wave_id": 1, "event_id": "filler", "angle_offset": 0.0})
	battle.run_max_defer_s = 0.01
	battle.run_deferred_events["discard-probe"] = 0.0
	battle.run_wave_elapsed = 5.0
	battle._advance_continuous_encounter()
	_check(int(battle.encounter_cursor) == 1 and int(battle.run_discarded_total) == 1, "un diferido que excede el límite se descarta y avanza")
	_check(_has_event(battle, "director_discarded"), "el descarte queda registrado")
	battle.queue_free()


func _test_director_log() -> void:
	var battle: Variant = _make_battle("iteration_16_horde")
	battle.start_battle()
	for step_index: int in range(400):
		if bool(battle.finished):
			break
		if bool(battle.get("awaiting_choice")):
			var choice_payload: Variant = battle.get_status().get("current_choice", {})
			var choice_id: String = str(choice_payload.get("choice_id", "")) if choice_payload is Dictionary else ""
			if not choice_id.is_empty():
				battle.skip_run_choice(choice_id)
			continue
		var target: Dictionary = {}
		for enemy: Dictionary in battle.enemies:
			if float(enemy.get("hp", 0.0)) > 0.0:
				target = enemy
				break
		if not target.is_empty():
			battle.set_manual_aim(battle._enemy_position(target), true)
		battle.step(0.05)
	var roles_seen: Dictionary = {}
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == "director_event":
			roles_seen[str(event.get("role", ""))] = true
	_check(not roles_seen.is_empty(), "el registro de combate conserva los eventos del director")
	_check(roles_seen.has("swarm"), "el registro identifica enjambres")
	battle.queue_free()


func _has_event(battle: Variant, event_type: String) -> bool:
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type:
			return true
	return false
