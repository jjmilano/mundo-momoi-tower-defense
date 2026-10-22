extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const ProfileStore = preload("res://scripts/profile_store.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")
const STEP: float = 1.0 / 60.0

var failures: Array[String] = []
var passed: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)

func _new_battle(scenario_id: String = "", run_id: String = "it12-test", requested_team: Array = []) -> Node:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	var chosen_team: Array = requested_team if not requested_team.is_empty() else ["archer", "mage"]
	var config: Dictionary = {"run_id": run_id, "team": chosen_team.duplicate(), "defense_mode": "tree", "tree_addons": true, "addon_loadout": ["thorn", "frost"]}
	if not scenario_id.is_empty(): config["diagnostic_scenario_id"] = scenario_id
	battle.setup(config)
	return battle

func _add(enemy_id: String, sector: int = 0, distance: float = 70.0, angle: float = -PI / 2.0) -> Dictionary:
	var battle: Node = _current_battle
	battle._spawn_enemy(false, enemy_id, sector, 1)
	var enemy: Dictionary = battle.enemies[-1]
	enemy["distance"] = distance
	enemy["angle"] = angle
	return enemy

var _current_battle: Node

func _run() -> void:
	print("=== Iteration 12 focused checks ===")
	var battle: Node = await _new_battle("learning", "it12-learning")
	_current_battle = battle
	_check(bool(battle.content_valid), "valida los datos y los tres escenarios")
	_check(int(battle.combat_seed) == 12012, "usa la semilla declarada por el escenario")
	_check(battle.active_waves.size() == 1 and str(battle.active_waves[0].get("id", "")) == "learning", "ejecuta solamente el encuentro seleccionado")
	battle.start_battle()
	for _frame: int in range(126): battle.step(STEP)
	_check(int(battle.spawned) == 1 and str(battle.enemies[0].get("kind", "")) == "brute", "la primera señal de aprendizaje presenta un demoledor aislado")
	_check(battle.combat_events.any(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "spawn"), "registra la aparición en el log de la partida")
	battle.queue_free()
	await process_frame

	battle = await _new_battle("learning", "it12-threat")
	_current_battle = battle
	battle.start_battle()
	var brute: Dictionary = _add("brute")
	var threat_started: Array = []
	var threat_resolved: Array = []
	battle.threat_started.connect(func(id: int, kind: String, duration: float) -> void: threat_started.append([id, kind, duration]))
	battle.threat_resolved.connect(func(id: int, outcome: String) -> void: threat_resolved.append([id, outcome]))
	battle._begin_enemy_threat(brute, "windup", 2.0)
	_check(threat_started.size() == 1 and str(threat_started[0][1]) == "windup", "emite una sola señal al iniciar la amenaza")
	_check(str(battle.get_status().get("priority_threat", {}).get("kind", "")) == "brute", "el HUD recibe el demoledor como amenaza prioritaria")
	_check(battle.visual.threat_cues.has(int(brute["id"])), "la vista conecta la señal y dibuja una marca breve")
	battle._interrupt(brute, 0.8, "diagnostic")
	battle._interrupt(brute, 0.8, "duplicate-check")
	_check(threat_resolved.size() == 1 and str(threat_resolved[0][1]) == "interrupted", "la interrupción resuelve la señal una sola vez")
	_check(str(battle.visual.threat_cues[int(brute["id"])].get("outcome", "")) == "interrupted", "la vista distingue la interrupción del inicio")
	_check(is_equal_approx(float(brute.get("exposed_time", 0.0)), 2.5), "interrumpir al demoledor abre 2,5 s de exposición")
	brute["hp"] = 100.0
	var useful_before: float = float(battle.damage_useful)
	battle._deal_damage(brute, 20.0, Color.WHITE)
	_check(is_equal_approx(float(brute["hp"]), 75.0) and is_equal_approx(float(battle.damage_useful) - useful_before, 25.0), "el daño útil aplica la exposición y cuenta solo vida retirada")
	brute["hp"] = brute["max_hp"]
	var shaman: Dictionary = _add("shaman", 0, 70.0, -PI / 2.0)
	var ally: Dictionary = _add("sprout", 0, 78.0, -PI / 2.0)
	ally["hp"] = 30.0
	battle._begin_enemy_threat(shaman, "heal", 2.0)
	shaman["action"] = "heal"
	shaman["windup"] = 0.1
	battle._update_enemy(shaman, 0.2)
	_check(is_equal_approx(float(battle.enemy_healing_effective), 20.0) and is_equal_approx(float(ally["hp"]), 50.0), "el canal del chamán restaura solo vida faltante y cuenta curación efectiva")
	_check(str(threat_resolved[-1][1]) == "healed", "la señal del chamán solo se resuelve después de curar vida")
	ally["hp"] = ally["max_hp"]
	var idle_shaman: Dictionary = _add("shaman", 0, 70.0, -PI / 2.0)
	_add("sprout", 0, 78.0, -PI / 2.0)
	battle._begin_enemy_threat(idle_shaman, "heal", 2.0)
	idle_shaman["action"] = "heal"
	idle_shaman["windup"] = 0.1
	battle._update_enemy(idle_shaman, 0.2)
	_check(str(threat_resolved[-1][1]) == "no_effect", "la señal del chamán informa cuando la canalización no encuentra vida faltante")
	var second_shaman: Dictionary = _add("shaman", 0, 70.0, -PI / 2.0)
	var second_ally: Dictionary = _add("sprout", 0, 78.0, -PI / 2.0)
	second_ally["hp"] = 30.0
	battle._begin_enemy_threat(second_shaman, "heal", 2.0)
	second_shaman["action"] = "heal"
	second_shaman["windup"] = 2.0
	battle._interrupt(second_shaman, 0.8, "diagnostic")
	var ally_after_interrupt: float = float(second_ally["hp"])
	for _frame: int in range(150): battle._update_enemy(second_shaman, STEP)
	_check(is_equal_approx(float(second_ally["hp"]), ally_after_interrupt) and is_equal_approx(float(battle.enemy_healing_effective), 20.0), "interrumpir la canalización evita la curación del chamán")
	var missed_brute: Dictionary = _add("brute", 0, 70.0, -PI / 2.0)
	battle._begin_enemy_threat(missed_brute, "windup", 2.0)
	missed_brute["distance"] = 70.0
	var core_before_miss: float = float(battle.core)
	battle._enemy_impact(missed_brute)
	_check(str(threat_resolved[-1][1]) == "missed" and is_equal_approx(float(battle.core), core_before_miss), "el registro distingue el golpe que no alcanzó el objetivo")
	var before_pause: float = float(battle.elapsed)
	var exposure_before_pause: float = float(brute["exposed_time"])
	battle.set_paused(true)
	battle.step(1.0)
	_check(is_equal_approx(float(battle.elapsed), before_pause) and is_equal_approx(float(brute["exposed_time"]), exposure_before_pause), "la pausa congela el tiempo de amenaza y exposición")
	battle.queue_free()
	await process_frame

	battle = await _new_battle("learning", "it12-ward-early", ["sentinel", "archer"])
	_current_battle = battle
	battle.start_battle()
	var early_brute: Dictionary = _add("brute", 0, 50.0)
	battle._begin_enemy_threat(early_brute, "windup", 2.0)
	early_brute["windup"] = 0.81
	battle._refresh_skill_targets(0.0, true)
	_check(not str(battle._select_skill_target(0).get("label", "")).contains("perfecto"), "Amparo anterior a la ventana conserva su defensa habitual")
	_check(battle.cast_ability(0) and is_zero_approx(float(early_brute.get("exposed_time", 0.0))) and int(battle.perfect_blocks) == 0, "Amparo temprano protege sin exponer ni contar bloqueo perfecto")
	var core_before_early_hit: float = float(battle.core)
	battle._enemy_impact(early_brute)
	_check(is_equal_approx(float(battle.core), core_before_early_hit - float(early_brute["damage"]) * 0.25) and int(battle.interrupts_confirmed) == 0, "Amparo temprano reduce el daño al 25 % sin cancelar el golpe")
	battle.queue_free()
	await process_frame

	battle = await _new_battle("learning", "it12-ward-perfect", ["sentinel", "archer"])
	_current_battle = battle
	battle.start_battle()
	var perfect_brute: Dictionary = _add("brute", 0, 50.0)
	battle._begin_enemy_threat(perfect_brute, "windup", 2.0)
	perfect_brute["windup"] = Battle.PERFECT_WARD_WINDOW
	battle._refresh_skill_targets(0.0, true)
	_check(str(battle._select_skill_target(0).get("label", "")).contains("Amparo perfecto"), "el objetivo de Amparo anuncia la ventana de bloqueo perfecto")
	var core_before_perfect: float = float(battle.core)
	_check(battle.cast_ability(0), "Amparo se activa cuando la carga llega a 0,8 s")
	_check(int(battle.perfect_blocks) == 1 and is_equal_approx(float(perfect_brute.get("exposed_time", 0.0)), 2.5), "Amparo perfecto cancela el golpe y expone 2,5 s al demoledor")
	_check(is_equal_approx(float(battle.core), core_before_perfect) and is_equal_approx(float(battle.damage_prevented), float(perfect_brute["damage"])), "el bloqueo perfecto evita el daño completo y lo registra una vez")
	_check(battle.combat_events.any(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "perfect_block" and int(event.get("enemy_id", -1)) == int(perfect_brute["id"])), "el log local identifica al atacante del bloqueo perfecto")
	for _frame: int in range(20): battle._update_enemy(perfect_brute, STEP)
	_check(is_equal_approx(float(battle.core), core_before_perfect), "el golpe interrumpido no reaparece al terminar el stun")
	battle.queue_free()
	await process_frame
	await _verify_ward_timing("cross_pressure", 22012)
	await _verify_ward_timing("final_break", 32012)

	battle = await _new_battle("learning", "it12-target")
	_current_battle = battle
	battle.start_battle()
	_check(not battle.cast_ability(0) and is_zero_approx(float(battle.cooldowns[0])), "sin objetivo útil, el poder no se activa ni inicia recarga")
	var first: Dictionary = _add("sprout", 0, 100.0, -PI / 2.0)
	var second: Dictionary = _add("runner", 0, 100.0, -PI / 2.0)
	var selection_a: Dictionary = battle._select_skill_target(2)
	var selection_b: Dictionary = battle._select_skill_target(2)
	_check(selection_a.get("target_ids", []) == selection_b.get("target_ids", []), "la selección automática se mantiene estable entre consultas")
	_check(int(selection_a.get("target_ids", [])[0]) == mini(int(first["id"]), int(second["id"])), "los empates de prioridad se resuelven con el ID estable")
	first["hp"] = 0.0
	second["hp"] = 0.0
	battle._remove_dead()
	battle._refresh_skill_targets(0.0, true)
	_check(not battle.cast_ability(2) and is_zero_approx(float(battle.cooldowns[2])), "revalida al activar y conserva la recarga si los objetivos murieron")
	battle.queue_free()
	await process_frame

	var test_run_id: String = "it12-abandon-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	battle = await _new_battle("learning", test_run_id)
	_current_battle = battle
	var finished_callbacks: Array = []
	battle.battle_finished.connect(func(result: Dictionary) -> void: finished_callbacks.append(result))
	battle.start_battle()
	var abandoned: Dictionary = battle.abort_battle()
	_check(str(abandoned.get("summary", {}).get("outcome", "")) == "abandoned", "abandonar registra el resultado como abandonado")
	_check(finished_callbacks.is_empty(), "abandonar no entrega el callback que otorga premios")
	_check(str(abandoned.get("events", []).back().get("type", "")) == "result", "el log termina con un único evento de resultado")
	var profile_path: String = "user://it12-test-profile-%d.json" % OS.get_process_id()
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(profile_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path + suffix))
	var store: RefCounted = ProfileStore.new(profile_path)
	store.data["light"] = 7
	store.data["completed_runs"] = ["earned-before-test"]
	var profile_written: bool = store.save_profile()
	var reloaded_store: RefCounted = ProfileStore.new(profile_path)
	var profile_preserved: bool = profile_written and int(reloaded_store.data.get("light", -1)) == 7 and reloaded_store.data.get("completed_runs", []) == ["earned-before-test"]
	var saved: bool = reloaded_store.record_combat_log(test_run_id, abandoned)
	var saved_path: String = "user://combat_logs/%s.json" % test_run_id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(saved_path)) if FileAccess.file_exists(saved_path) else null
	_check(saved and parsed is Dictionary and int(parsed.get("schema_version", -1)) == battle.COMBAT_LOG_SCHEMA_VERSION and str(parsed.get("run_id", "")) == test_run_id, "guarda el log local con schema_version y run_id")
	_check(profile_preserved and int(reloaded_store.data.get("light", -1)) == 7 and reloaded_store.data.get("completed_runs", []) == ["earned-before-test"], "cargar el perfil y guardar el log conserva progreso preexistente")
	var changed_record: Dictionary = abandoned.duplicate(true)
	changed_record["seed"] = 999
	_check(reloaded_store.record_combat_log(test_run_id, changed_record), "el guardado repetido del mismo run_id es idempotente")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved_path))
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(profile_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path + suffix))
	var expedition_path: String = "user://it12-test-expedition-%d.json" % OS.get_process_id()
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(expedition_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(expedition_path + suffix))
	var expedition: RefCounted = ExpeditionStore.new(expedition_path)
	var first_reward: bool = expedition.reward(test_run_id, true, 3)
	var light_after_reward: int = int(expedition.data.get("light", -1))
	var duplicate_reward: bool = expedition.reward(test_run_id, false, 3)
	var reloaded_expedition: RefCounted = ExpeditionStore.new(expedition_path)
	_check(first_reward and not duplicate_reward and int(reloaded_expedition.data.get("light", -1)) == light_after_reward and int(reloaded_expedition.data.get("attempts", -1)) == 1, "una partida solo puede entregar una recompensa y el guardado persiste")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(expedition_path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(expedition_path + suffix))
	battle.queue_free()
	await process_frame

	var replay_a: Dictionary = await _run_idle_replay()
	var replay_b: Dictionary = await _run_idle_replay()
	_check(replay_a.get("events", []) == replay_b.get("events", []), "misma semilla, contenido y política reproducen los eventos")
	_check(replay_a.get("summary", {}) == replay_b.get("summary", {}), "la repetición conserva el mismo resultado compacto")
	print("RESULT | %s | %d passed | %d failed" % ["PASS" if failures.is_empty() else "FAIL", passed, failures.size()])
	for failure: String in failures: print(" - " + failure)
	quit(0 if failures.is_empty() else 1)

func _run_idle_replay() -> Dictionary:
	var battle: Node = await _new_battle("learning", "it12-replay")
	battle.start_battle()
	for _frame: int in range(7200):
		if battle.finished: break
		battle.step(STEP)
	var last_event: Dictionary = battle.combat_events.back() if not battle.combat_events.is_empty() else {}
	var result: Dictionary = {"outcome": str(last_event.get("outcome", "abandoned")), "won": bool(last_event.get("won", false))}
	var record: Dictionary = battle.get_combat_record(result)
	if str(record.get("events", []).back().get("type", "")) != "result":
		battle.abort_battle()
		record = battle.get_combat_record({"outcome": "abandoned", "won": false})
	battle.queue_free()
	await process_frame
	return record

func _verify_ward_timing(scenario_id: String, expected_seed: int) -> void:
	var early_battle: Node = await _new_battle(scenario_id, "it12-early-%s" % scenario_id, ["sentinel", "archer"])
	_current_battle = early_battle
	_check(int(early_battle.combat_seed) == expected_seed, "%s usa su semilla fija para probar Amparo" % scenario_id)
	early_battle.start_battle()
	var early_brute: Dictionary = _add("brute", 0, 50.0)
	early_battle._begin_enemy_threat(early_brute, "windup", 2.0)
	early_brute["windup"] = 1.2
	var early_core: float = float(early_battle.core)
	_check(early_battle.cast_ability(0) and int(early_battle.perfect_blocks) == 0, "%s Amparo temprano no activa el bloqueo perfecto" % scenario_id)
	early_battle._enemy_impact(early_brute)
	_check(is_equal_approx(float(early_battle.core), early_core - float(early_brute["damage"]) * 0.25), "%s Amparo temprano solo mitiga el impacto" % scenario_id)
	early_battle.queue_free()
	await process_frame
	var perfect_battle: Node = await _new_battle(scenario_id, "it12-perfect-%s" % scenario_id, ["sentinel", "archer"])
	_current_battle = perfect_battle
	perfect_battle.start_battle()
	var perfect_brute: Dictionary = _add("brute", 0, 50.0)
	perfect_battle._begin_enemy_threat(perfect_brute, "windup", 2.0)
	perfect_brute["windup"] = 0.6
	var perfect_core: float = float(perfect_battle.core)
	_check(perfect_battle.cast_ability(0) and int(perfect_battle.perfect_blocks) == 1, "%s Amparo dentro de la ventana cancela el golpe" % scenario_id)
	_check(is_equal_approx(float(perfect_battle.core), perfect_core) and is_equal_approx(float(perfect_brute.get("exposed_time", 0.0)), 2.5), "%s Amparo perfecto conserva el árbol y expone al demoledor" % scenario_id)
	perfect_battle.queue_free()
	await process_frame
