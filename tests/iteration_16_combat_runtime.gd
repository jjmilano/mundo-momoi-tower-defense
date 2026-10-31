extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const ArenaCamera = preload("res://scripts/arena_camera.gd")

var checks: int = 0
var failures: Array[String] = []
var last_result: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _new_battle(run_id: String, scenario: String = "iteration_16_horde", extra: Dictionary = {}) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": scenario,
		"scenario_file": "res://data/scenarios/%s.json" % scenario,
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 20261030,
		"team": ["archer", "mage", "sentinel"],
		"roster": [
			{"roster_instance_id": "test:archer", "definition_id": "archer"},
			{"roster_instance_id": "test:mage", "definition_id": "mage"},
			{"roster_instance_id": "test:sentinel", "definition_id": "sentinel"}
		],
		"equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
	}
	config.merge(extra, true)
	battle.setup(config)
	return battle


func _set_enemy_position(battle: Variant, enemy: Dictionary, point: Vector2) -> void:
	var offset: Vector2 = point - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()


func _capture_result(result: Dictionary) -> void:
	last_result = result.duplicate(true)


func _run() -> void:
	print("=== Iteración 16 · runtime de combate ===")
	_test_scenario_load_and_manual_aim()
	_test_autumn_sanctuary()
	_test_persistent_bonuses()
	_test_cached_target_invalidation()
	_test_direct_attack_and_no_ai_fallback()
	_test_chapter_transition_and_temporary_loot()
	_test_defeat_and_boss_victory()
	await _test_manual_reticle_and_boss_draw()
	if failures.is_empty():
		print("RESULT | PASS | %d checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_autumn_sanctuary() -> void:
	var battle: Variant = _new_battle("iter16-autumn", "iteration_16_autumn")
	_check(bool(battle.content_valid), "el santuario otoñal carga su encuentro: " + str(battle.content_errors))
	_check(str(battle.active_scenario_id) == "iteration_16_autumn", "la defensa usa el escenario otoñal seleccionado")
	_check(ResourceLoader.exists("res://assets/iteration16/terrain/santuario-otonio.png") and ResourceLoader.exists("res://assets/iteration16/enemies/ciervo-ceniza.png"), "los recursos del bosque y del jefe están importados")
	battle.queue_free()


func _test_persistent_bonuses() -> void:
	var base: Variant = _new_battle("iter16-bonus-base")
	var modified: Variant = _new_battle("iter16-bonus-modified", "iteration_16_horde", {
		"tree_progress_modifiers": {"core_health_multiplier": 1.05, "basic_damage_multiplier": 1.03, "ability_cooldown_multiplier": 0.97},
		"gem_loadouts": {"archer": {"instance": {"definition_id": "gema_filo"}, "effect": {"target": "basic", "stat": "damage", "operation": "add", "value": 1}}}
	})
	_check(is_equal_approx(float(modified.core_max), float(base.core_max) * 1.05), "la mejora permanente aumenta la vida efectiva del árbol")
	_check(is_equal_approx(float(modified._basic_damage(0)), float(base._basic_damage(0)) + 1.0), "la gema equipada aumenta el daño básico del guardián")
	_check(is_equal_approx(float(modified._hero_damage_multiplier(0)), float(base._hero_damage_multiplier(0)) * 1.03), "la mejora permanente aumenta el multiplicador de daño")
	_check(is_equal_approx(float(modified._effective_cooldown_max(0)), float(base._effective_cooldown_max(0)) * 0.97), "la mejora permanente reduce la recarga efectiva")
	base.queue_free()
	modified.queue_free()


func _test_cached_target_invalidation() -> void:
	var battle: Variant = _new_battle("iter16-cache")
	battle.start_battle()
	battle._spawn_enemy(false, "sprout", 0, 1, "cache-test")
	var enemy: Dictionary = battle.enemies.back()
	_set_enemy_position(battle, enemy, battle.CENTER + Vector2.UP * 100.0)
	battle._refresh_skill_targets(0.0, true)
	_check(bool(battle._status_skill_target(0).get("valid", false)), "el estado reutiliza un objetivo vivo")
	enemy["hp"] = 0.0
	_check(not bool(battle._status_skill_target(0).get("valid", true)), "el estado descarta el objetivo si muere antes de actualizar la caché")
	battle.queue_free()


func _test_scenario_load_and_manual_aim() -> void:
	var battle: Variant = _new_battle("iter16-load-aim")
	_check(bool(battle.content_valid), "carga explícita del encuentro 16 y contenido válido: " + str(battle.content_errors))
	_check(str(battle.active_scenario_id) == "iteration_16_horde" and bool(battle.continuous_encounter), "activa el escenario continuo propio de tres capítulos")
	_check(bool(battle.manual_tree_control) and str(battle.defense_mode) == "tree", "apunta al árbol desde el control manual")
	_check(ArenaCamera != null, "el script de cámara manual compila dentro del runtime")
	_check(not bool(battle.get_status().get("cleanup_phase", true)), "el encuentro no entra en una fase obligatoria de limpieza")
	for side: int in range(4):
		var world_point: Vector2 = battle.CENTER + Vector2.from_angle(float(side) * PI * 0.5 - PI * 0.5) * 140.0
		battle.set_manual_aim(world_point, false)
		var preview: Dictionary = battle.get_manual_aim_preview(0)
		_check(bool(preview.get("in_range", false)), "Vigía orienta hacia el frente %d dentro del alcance" % side)
		_check(Vector2(preview.get("direction", Vector2.ZERO)).dot((world_point - Vector2(preview.get("origin", battle.CENTER))).normalized()) > 0.99, "el frente %d respeta la dirección pedida" % side)
	var sentinel_slot: int = 2
	_check(battle.set_controlled_guardian("test:sentinel"), "se puede seleccionar al Paladín por ID estable")
	var sentinel_origin: Vector2 = battle._manual_attack_origin(sentinel_slot)
	for side: int in range(4):
		var point: Vector2 = sentinel_origin + Vector2.from_angle(float(side) * PI * 0.5).normalized() * 72.0
		battle.set_manual_aim(point, false)
		_check(bool(battle.get_manual_aim_preview(sentinel_slot).get("in_range", false)), "Paladín alcanza en 360° la proximidad del árbol, frente %d" % side)
	var progression: Variant = battle.progression
	var card_id: String = "chapter:iteration_16_horde:crossing"
	_check(bool(progression.request_encounter_reward(card_id, "chapter", 2)), "el capítulo puede emitir una carta XP con ID estable")
	_check(not bool(progression.request_encounter_reward(card_id, "chapter", 2)), "un mismo ID de capítulo no duplica la carta XP")
	var current_choice: Dictionary = progression.get_state().get("current_choice", {})
	_check(str(current_choice.get("encounter_id", "")) == card_id and (current_choice.get("options", []) as Array).size() == 3, "la carta conserva su ID de capítulo y tres ofertas")
	battle.queue_free()


func _test_direct_attack_and_no_ai_fallback() -> void:
	var battle: Variant = _new_battle("iter16-aim-rules")
	var feedback_kinds: Array[String] = []
	battle.feedback.connect(func(kind: String, _point: Vector2, _amount: float, _color: Color) -> void: feedback_kinds.append(kind))
	var archer_origin: Vector2 = battle._manual_attack_origin(0)
	var enemy_point: Vector2 = archer_origin + Vector2.RIGHT * 150.0
	battle._spawn_enemy(false, "sprout", 0, 1, "test-hit")
	var enemy: Dictionary = battle.enemies.back()
	_set_enemy_position(battle, enemy, enemy_point)
	battle.set_manual_aim(enemy_point, false)
	battle._manual_attack(0)
	battle._update_effects(0.4)
	_check(float(enemy.get("hp", 46.0)) < 46.0 and int(battle.manual_shots_hit) == 1, "el básico dirigido daña al enemigo que cruza la trayectoria")
	_check(battle.manual_basic_attacks == 1, "un ataque manual incrementa el conteo una sola vez")
	var unchanged_hp: float = float(enemy.get("hp", 0.0))
	var missed_point: Vector2 = archer_origin + Vector2.DOWN * 145.0
	_set_enemy_position(battle, enemy, missed_point)
	battle.set_manual_aim(archer_origin + Vector2.RIGHT * 180.0, false)
	battle._manual_attack(0)
	battle._update_effects(0.5)
	_check(is_equal_approx(float(enemy.get("hp", -1.0)), unchanged_hp) and int(battle.manual_shots_missed) == 1, "apuntar fuera de trayectoria no habilita selección automática de objetivo")
	_check("hit" in feedback_kinds and "miss" in feedback_kinds, "impacto y fallo producen señales distintas para audio y efectos")
	var before_out_of_range: int = battle.effects.size()
	battle.set_manual_aim(archer_origin + Vector2.RIGHT * 330.0, false)
	_check(not bool(battle.get_manual_aim_preview(0).get("in_range", true)), "el preview marca el punto pedido fuera del alcance")
	battle._manual_attack(0)
	_check(battle.effects.size() == before_out_of_range and battle.manual_basic_attacks == 2, "fuera de alcance no se gasta ni crea un ataque")
	var mage_slot: int = 1
	battle.set_controlled_guardian("test:mage")
	var mage_preview: Dictionary = battle.get_manual_aim_preview(mage_slot)
	_check(float(mage_preview.get("splash_radius", 0.0)) == float(battle.unit_defs["mage"].get("splash", 0.0)), "la zona de impacto del Tejedor refleja el radio real")
	battle.queue_free()


func _test_chapter_transition_and_temporary_loot() -> void:
	var battle: Variant = _new_battle("iter16-continuity")
	battle.start_battle()
	battle._spawn_enemy(false, "brute", 1, 1, "survivor-before-chapter")
	var surviving_id: int = int(battle.enemies.back().get("id", -1))
	battle.run_wave_elapsed = 59.99
	battle.elapsed = 59.99
	battle.step(0.02)
	var status: Dictionary = battle.get_status()
	var survivor_found: bool = false
	for enemy: Dictionary in battle.enemies:
		if int(enemy.get("id", -2)) == surviving_id:
			survivor_found = true
	_check(int(status.get("chapter_index", 0)) == 2 and 1 in battle.completed_wave_ids, "el capítulo siguiente inicia al minuto sin exigir limpiar el anterior")
	_check(survivor_found, "una amenaza viva permanece entre capítulos")
	_check(int(status.get("loot_applied", 0)) == 1 and (status.get("pending_loot", []) as Array).is_empty(), "el botín de capítulo se aplica automáticamente como efecto temporal")
	_check(not bool(status.get("paused", true)) and not bool(status.get("cleanup_phase", true)), "el drop temporal no pausa ni abre limpieza")
	var record: Dictionary = battle.get_combat_record()
	_check(str(record.get("scenario_id", "")) == "iteration_16_horde" and not (record.get("events", []) as Array).is_empty(), "el registro conserva escenario y eventos de runtime")
	battle.queue_free()


func _test_defeat_and_boss_victory() -> void:
	var defeat_battle: Variant = _new_battle("iter16-defeat")
	last_result.clear()
	defeat_battle.battle_finished.connect(_capture_result)
	defeat_battle.debug_lose()
	_check(not bool(last_result.get("won", true)) and str(last_result.get("victory_condition", "")) == "tree_destroyed", "la derrota por vida del árbol produce resultado de derrota")
	_check(str(last_result.get("encounter_id", "")) == "iteration_16_horde", "la derrota mantiene el ID del encuentro para reward idempotente")
	defeat_battle.queue_free()

	var victory_battle: Variant = _new_battle("iter16-victory")
	last_result.clear()
	victory_battle.battle_finished.connect(_capture_result)
	victory_battle.start_battle()
	victory_battle.encounter_cursor = victory_battle.encounter_schedule.size()
	victory_battle.run_wave_index = 3
	victory_battle.wave = 3
	victory_battle.run_wave_elapsed = 130.0
	victory_battle.elapsed = 130.0
	victory_battle._spawn_enemy(false, "boss", 3, 3, "c3-02")
	victory_battle.enemies.back()["hp"] = 0.0
	victory_battle._remove_dead()
	victory_battle.step(1.0 / 60.0)
	_check(bool(last_result.get("won", false)) and str(last_result.get("victory_condition", "")) == "boss_defeated", "la victoria sólo se concede cuando cae el jefe")
	_check(bool(last_result.get("boss_defeated", false)) and int(last_result.get("boss_kills", 0)) == 1, "el resultado registra muerte y baja del jefe")
	_check("root_guardian" in (last_result.get("completed_chapter_ids", []) as Array) and 3 in (last_result.get("completed_chapter_numbers", []) as Array), "la victoria completa el último capítulo y registra su ID estable")
	_check(str(last_result.get("run_id", "")) == "iter16-victory", "el resultado devuelve el run_id idempotente")
	victory_battle.queue_free()

	var timer_battle: Variant = _new_battle("iter16-timer-is-not-victory")
	timer_battle.start_battle()
	timer_battle.encounter_cursor = timer_battle.encounter_schedule.size()
	timer_battle.run_wave_index = 3
	timer_battle.wave = 3
	timer_battle.run_wave_elapsed = 179.99
	timer_battle.elapsed = 179.99
	timer_battle._spawn_enemy(false, "boss", 3, 3, "c3-02")
	timer_battle.step(0.02)
	_check(not bool(timer_battle.finished) and bool(timer_battle.running) and not bool(timer_battle.boss_defeated), "llegar a 180 s con el jefe vivo no concede la victoria")
	timer_battle.queue_free()


func _test_manual_reticle_and_boss_draw() -> void:
	var battle: Variant = _new_battle("iter16-draw-smoke")
	battle.start_battle()
	battle._spawn_enemy(false, "boss", 3, 3, "c3-02")
	var boss: Dictionary = battle.enemies.back()
	boss["distance"] = 190.0
	boss["hp"] = 420.0
	boss["boss_phase"] = 2
	boss["action"] = "windup"
	boss["windup"] = 1.2
	boss["attack_pattern_name"] = "Pulso de copa"
	var archer_origin: Vector2 = battle._manual_attack_origin(0)
	battle.set_manual_aim(archer_origin + Vector2.RIGHT * 330.0, false)
	battle.visual.queue_redraw()
	await process_frame
	_check(bool(battle.get_status().get("manual_aim_out_of_range", false)), "el estado comunica el límite de alcance para la retícula")
	_check(is_instance_valid(battle.visual) and battle.visual.is_inside_tree(), "el render de la retícula y del jefe sigue activo en runtime")
	battle.queue_free()
	await process_frame
