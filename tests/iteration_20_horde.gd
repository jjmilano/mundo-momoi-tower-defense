extends SceneTree
## Pruebas del director de presión de la horda20: límites por capítulo y cola íntegra.

const Battle = preload("res://scripts/battle.gd")
const SCENARIO_FILE: String = "res://data/scenarios/iteration_20_horde.json"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "horde20:sentinel", "definition_id": "sentinel", "post_id": "north"},
	{"roster_instance_id": "horde20:archer", "definition_id": "archer", "post_id": "east"}
]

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
	_test_schedule_and_caps()
	_test_full_schedule_spawns_all_before_boss()
	_test_queue_defers_whole_common_event()
	_test_boss_waits_without_displacing_common_enemies()
	_test_pause_and_finish_hold_spawn_backlog()
	if failures.is_empty():
		print("RESULT | PASS | %d iteration 20 horde checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d iteration 20 horde checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _new_battle(run_id: String) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup({
		"run_id": run_id,
		"scenario_id": "iteration_20_horde",
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": true,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": ["sentinel", "archer"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"sentinel": "balanced", "archer": "balanced"},
		"tree_addons": false,
		"addon_loadout": []
	})
	return battle


func _test_schedule_and_caps() -> void:
	var battle: Variant = _new_battle("iter20-horde-caps")
	_check(bool(battle.get("content_valid")), "Battle acepta la horda20 y su política de cola")
	if not bool(battle.get("content_valid")):
		push_error(str(battle.get("content_errors")))
		battle.queue_free()
		return
	var waves: Array = battle.get("active_waves")
	var expected_caps: Array[int] = [18, 25, 40]
	var expected_enemy_counts: Array[int] = [42, 54, 66]
	var all_enemy_count: int = 0
	var allowed_kinds: Array[String] = ["sprout", "runner", "shaman", "brute", "elite", "boss"]
	var only_existing_kinds: bool = true
	for index: int in range(waves.size()):
		var chapter: Dictionary = waves[index]
		var chapter_enemy_count: int = 0
		for event: Dictionary in chapter.get("events", []):
			var kinds: Array = event.get("enemies", [])
			chapter_enemy_count += kinds.size()
			if str(event.get("role", "")) != "truce":
				_check(kinds.size() >= 12 and kinds.size() <= 20 or "boss" in kinds, "el evento %s conserva un burst de 12–20 o es el jefe" % str(event.get("id", "")))
			for kind: Variant in kinds:
				if str(kind) not in allowed_kinds:
					only_existing_kinds = false
		_check(int(chapter.get("live_enemy_cap", -1)) == expected_caps[index], "el capítulo %d declara tope %d" % [index + 1, expected_caps[index]])
		_check(chapter_enemy_count == expected_enemy_counts[index], "el capítulo %d programa %d enemigos" % [index + 1, expected_enemy_counts[index]])
		all_enemy_count += chapter_enemy_count
	_check(all_enemy_count == 162, "el calendario suma 162 enemigos y no añade especies")
	_check(only_existing_kinds, "la horda reutiliza solo especies existentes")
	var schedule: Array = battle.get("encounter_schedule")
	var boss_index: int = _event_index_for_kind(battle, "boss")
	_check(boss_index == schedule.size() - 1, "el jefe queda programado al final del calendario")
	_check(not schedule.is_empty() and is_equal_approx(float(schedule.back().get("at", 0.0)), 172.0), "el jefe aparece alrededor de 172 s, después de todas las tandas")
	_check(str(waves[0].get("chapter_id", "")) == "approach" and str(waves[1].get("chapter_id", "")) == "crossing" and str(waves[2].get("chapter_id", "")) == "root_guardian", "los IDs históricos de capítulo se conservan")
	_check(str(battle.get("spawn_queue_overflow_policy")) == "defer_entire_event", "la cola conserva entero cada evento saturado")
	_check(int(battle.get("run_live_enemy_cap")) == 18, "la horda arranca con el tope del primer capítulo")
	battle.start_battle()
	battle.set("run_wave_elapsed", 60.0)
	battle.call("_advance_continuous_encounter")
	_check(int(battle.get("run_wave_index")) == 2 and int(battle.get("run_live_enemy_cap")) == 25, "al entrar al cruce el tope pasa a 25")
	battle.set("run_wave_elapsed", 120.0)
	battle.call("_advance_continuous_encounter")
	_check(int(battle.get("run_wave_index")) == 3 and int(battle.get("run_live_enemy_cap")) == 40, "al llegar a la raíz el tope pasa a 40")
	var cap_change_events: int = 0
	for event: Dictionary in battle.get("combat_events"):
		if str(event.get("type", "")) == "director_live_cap_changed":
			cap_change_events += 1
	_check(cap_change_events == 2, "el registro conserva ambos cambios de tope")
	battle.queue_free()


func _test_full_schedule_spawns_all_before_boss() -> void:
	var battle: Variant = _new_battle("iter20-horde-full-count")
	_check(bool(battle.get("content_valid")), "el calendario de alta densidad es válido")
	if not bool(battle.get("content_valid")):
		battle.queue_free()
		return
	battle.start_battle()
	var schedule: Array = battle.get("encounter_schedule")
	for event: Dictionary in schedule:
		battle.set("run_wave_elapsed", float(event.get("at", 0.0)))
		battle.call("_advance_continuous_encounter")
		_drain_queue_for_fixture(battle)
		battle.call("_advance_continuous_encounter")
		_drain_queue_for_fixture(battle)
	var boss_at: float = float(schedule.back().get("at", -1.0)) if not schedule.is_empty() else -1.0
	_check(int(battle.get("spawned")) == 162, "el director emite las 162 unidades programadas, sin perder comunes")
	_check(bool(battle.get("boss_spawned")) and boss_at >= 170.0, "el jefe se reserva para el cierre tras la última tanda")
	_check(int(battle.get("run_spawn_suppressed_total")) == 0 and int(battle.get("run_discarded_total")) == 0, "la escala alta no suprime ni descarta unidades")
	_check(int(battle.get("run_live_enemy_cap")) == 40, "la prueba de calendario termina con el tope del capítulo tres")
	battle.queue_free()


func _test_queue_defers_whole_common_event() -> void:
	var battle: Variant = _new_battle("iter20-horde-overflow-common")
	_check(bool(battle.get("content_valid")), "el fixture común usa contenido válido")
	if not bool(battle.get("content_valid")):
		battle.queue_free()
		return
	battle.start_battle()
	var event_index: int = _event_index(battle, "c3-03")
	_check(event_index >= 0, "el evento común de apoyo está en el calendario")
	if event_index < 0:
		battle.queue_free()
		return
	var event: Dictionary = battle.get("encounter_schedule")[event_index]
	var event_size: int = event.get("enemies", []).size()
	battle.set("run_wave_elapsed", float(event.get("at", 151.0)))
	battle.set("encounter_cursor", event_index)
	_fill_active_enemies(battle, 40)
	_fill_spawn_queue(battle, 40 - event_size + 1)
	battle.call("_advance_continuous_encounter")
	_check(int(battle.get("encounter_cursor")) == event_index, "el director deja pendiente el evento si no cabe completo")
	_check(battle.get("run_spawn_queue").size() == 40 - event_size + 1, "la cola conserva las unidades ya reservadas")
	_check(int(battle.get("run_deferred_total")) == 1, "el director cuenta el primer diferimiento")
	_check(int(battle.get("run_discarded_total")) == 0 and int(battle.get("run_spawn_suppressed_total")) == 0, "no descarta ni suprime enemigos comunes")
	battle.get("enemies").pop_back()
	battle.set("run_spawn_cooldown", 0.0)
	battle.call("_drain_run_spawn_queue")
	battle.call("_advance_continuous_encounter")
	var queued_event_units: int = 0
	for entry: Dictionary in battle.get("run_spawn_queue"):
		if str(entry.get("event_id", "")) == "c3-03":
			queued_event_units += 1
	_check(int(battle.get("encounter_cursor")) == event_index + 1, "el evento se consume cuando cabe completo")
	_check(queued_event_units == event_size, "el evento de apoyo conserva todas sus unidades")
	_check(int(battle.get("run_spawn_suppressed_total")) == 0, "la recuperación de espacio no pierde miembros")
	battle.queue_free()


func _test_boss_waits_without_displacing_common_enemies() -> void:
	var battle: Variant = _new_battle("iter20-horde-overflow-boss")
	_check(bool(battle.get("content_valid")), "el fixture de jefe usa contenido válido")
	if not bool(battle.get("content_valid")):
		battle.queue_free()
		return
	battle.start_battle()
	var boss_event_index: int = _event_index_for_kind(battle, "boss")
	_check(boss_event_index >= 0, "el jefe está reservado en el último capítulo")
	if boss_event_index < 0:
		battle.queue_free()
		return
	var boss_event: Dictionary = battle.get("encounter_schedule")[boss_event_index]
	battle.set("run_wave_elapsed", float(boss_event.get("at", 128.0)))
	battle.set("encounter_cursor", boss_event_index)
	_fill_active_enemies(battle, 40)
	_fill_spawn_queue(battle, 40)
	battle.call("_advance_continuous_encounter")
	_check(int(battle.get("encounter_cursor")) == boss_event_index, "el jefe visible espera espacio sin saltar su evento")
	_check(battle.get("run_spawn_queue").size() == 40, "la cola común queda intacta mientras espera el jefe")
	_check(int(battle.get("run_spawn_suppressed_total")) == 0 and int(battle.get("run_discarded_total")) == 0, "la prioridad del jefe no descarta comunes en horda20")
	battle.get("enemies").pop_back()
	battle.set("run_spawn_cooldown", 0.0)
	battle.call("_drain_run_spawn_queue")
	battle.call("_advance_continuous_encounter")
	var queued_bosses: int = 0
	for entry: Dictionary in battle.get("run_spawn_queue"):
		if str(entry.get("kind", "")) == "boss":
			queued_bosses += 1
	_check(int(battle.get("encounter_cursor")) == boss_event_index + 1 and queued_bosses == 1, "el jefe entra cuando hay un hueco sin retirar enemigos comunes")
	_check(battle.get("run_spawn_queue").size() == 40 and int(battle.get("run_spawn_suppressed_total")) == 0, "el jefe y la cola conservada caben bajo el límite explícito")
	battle.queue_free()


func _test_pause_and_finish_hold_spawn_backlog() -> void:
	var battle: Variant = _new_battle("iter20-horde-backlog-gates")
	_check(bool(battle.get("content_valid")), "el fixture de pausa usa contenido válido")
	if not bool(battle.get("content_valid")):
		battle.queue_free()
		return
	battle.start_battle()
	battle.set("run_wave_elapsed", 7.0)
	battle.call("_advance_continuous_encounter")
	var queue_before: int = battle.get("run_spawn_queue").size()
	var spawned_before: int = int(battle.get("spawned"))
	battle.set_paused(true)
	battle.step(1.0)
	_check(battle.get("run_spawn_queue").size() == queue_before and int(battle.get("spawned")) == spawned_before, "la pausa congela la cola y evita llegadas")
	battle.set_paused(false)
	battle.finished = true
	battle.running = false
	battle.step(1.0)
	_check(battle.get("run_spawn_queue").size() == queue_before and int(battle.get("spawned")) == spawned_before, "el resultado final no drena ni agrega enemigos pendientes")
	battle.queue_free()


func _fill_active_enemies(battle: Variant, count: int) -> void:
	while battle.get("enemies").size() < count:
		var index: int = battle.get("enemies").size()
		battle.call("_spawn_enemy", false, "sprout", index % 4, 1, "queue-fixture")


func _fill_spawn_queue(battle: Variant, count: int) -> void:
	var queue: Array = battle.get("run_spawn_queue")
	while queue.size() < count:
		queue.append({"kind": "sprout", "sector": 0, "wave_id": 1, "event_id": "queued-common", "angle_offset": 0.0})
	battle.set("run_spawn_queue_peak", maxi(int(battle.get("run_spawn_queue_peak")), queue.size()))


func _drain_queue_for_fixture(battle: Variant) -> void:
	var queue: Array = battle.get("run_spawn_queue")
	var attempts: int = 0
	while not queue.is_empty() and attempts < 100:
		battle.get("enemies").clear()
		battle.set("run_spawn_cooldown", 0.0)
		battle.call("_drain_run_spawn_queue")
		attempts += 1


func _event_index(battle: Variant, event_id: String) -> int:
	var schedule: Array = battle.get("encounter_schedule")
	for index: int in range(schedule.size()):
		if str(schedule[index].get("id", "")) == event_id:
			return index
	return -1


func _event_index_for_kind(battle: Variant, enemy_kind: String) -> int:
	var schedule: Array = battle.get("encounter_schedule")
	for index: int in range(schedule.size()):
		if enemy_kind in schedule[index].get("enemies", []):
			return index
	return -1
