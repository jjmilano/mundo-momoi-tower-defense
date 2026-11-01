extends SceneTree
## Hipótesis de evolución del Paladín: ward prepara un único básico de rechazo.

const Battle = preload("res://scripts/battle.gd")
const Progression = preload("res://scripts/run_progression.gd")
const BattleView = preload("res://scripts/battle_view.gd")
const EVOLUTION_ID: String = "evolution_sentinel_ward_rebuff"
const WARD_ID: String = "ability:sentinel:ward"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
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
	_test_recipe_and_recipients()
	_test_visual_geometry()
	var lifecycle: Variant = _new_evolved_battle("iter18-lifecycle")
	if lifecycle != null:
		_test_charge_lifecycle(lifecycle)
		lifecycle.queue_free()
	var combat: Variant = _new_evolved_battle("iter18-combat")
	if combat != null:
		_test_rebuff_combat(combat)
		combat.queue_free()
	var displaced: Variant = _new_evolved_battle("iter18-displaced-windup")
	if displaced != null:
		_test_displaced_windup(displaced)
		displaced.queue_free()
	var baseline: Variant = _new_battle("iter18-baseline")
	if baseline != null:
		_test_baseline_and_finish_cleanup(baseline)
		baseline.queue_free()
	var cleanup: Variant = _new_evolved_battle("iter18-cleanup")
	if cleanup != null:
		_test_pending_charge_cleanup(cleanup)
		cleanup.queue_free()
	if failures.is_empty():
		print("RESULT | PASS | %d paladin rebuff checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d paladin rebuff checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_recipe_and_recipients() -> void:
	var progression: Variant = Progression.new()
	_check(progression.configure(ROSTER, [], 42), "configura la progresión con Paladín")
	progression._ranks["sentinel_cleave|test:sentinel"] = 2
	progression.request_encounter_reward("recipe:cleave-only", "chapter", 1)
	var partial_choice: Dictionary = progression.get_state().get("current_choice", {})
	_check(_find_option(partial_choice, EVOLUTION_ID).is_empty(), "la receta incompleta no ofrece Amparo de rechazo")
	progression.skip_choice(str(partial_choice.get("choice_id", "")))
	progression._ranks["sentinel_ward_cooldown|test:sentinel"] = 1
	progression.request_encounter_reward("recipe:complete", "chapter", 2)
	var choice: Dictionary = progression.get_state().get("current_choice", {})
	var option: Dictionary = _find_option(choice, EVOLUTION_ID)
	_check(not option.is_empty(), "cleave 2 + ward cooldown 1 hace elegible la evolución")
	if not option.is_empty():
		var response: Dictionary = progression.choose_upgrade(str(choice.get("choice_id", "")), str(option.get("option_id", "")))
		_check(bool(response.get("accepted", false)), "la evolución se selecciona en el ticket")
		var modifiers: Dictionary = progression.get_modifiers("test:sentinel")
		_check(float(modifiers.get("sentinel_ward_rebuff", {}).get("charge_duration_s", 0.0)) == 4.0, "la progresión entrega la carga temporal al Paladín")
		_check(progression.get_modifiers("test:mage").get("sentinel_ward_rebuff", {}).is_empty(), "la evolución no se filtra a otra instancia")
		progression.request_encounter_reward("recipe:already-owned", "chapter", 3)
		var next_choice: Dictionary = progression.get_state().get("current_choice", {})
		_check(_find_option(next_choice, EVOLUTION_ID).is_empty(), "la evolución elegida no vuelve a ofrecerse")
		progression.skip_choice(str(next_choice.get("choice_id", "")))
	var absent: Variant = Progression.new()
	absent.configure([{"roster_instance_id": "only:archer", "definition_id": "archer"}], [], 7)
	absent._ranks["sentinel_cleave|missing:sentinel"] = 2
	absent._ranks["sentinel_ward_cooldown|missing:sentinel"] = 1
	absent.request_encounter_reward("recipe:absent", "chapter", 1)
	var absent_choice: Dictionary = absent.get_state().get("current_choice", {})
	_check(_find_option(absent_choice, EVOLUTION_ID).is_empty(), "un Paladín ausente no recibe ni muestra su evolución")


func _test_charge_lifecycle(battle: Variant) -> void:
	var slot: int = 2
	var instance_id: String = "test:sentinel"
	var origin: Vector2 = battle._manual_attack_origin(slot)
	battle.enemies.clear()
	var ward_index: int = _ward_index(battle, slot)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	_check(not battle.cast_instance_ability(instance_id, WARD_ID), "Amparo sin sector válido no se considera casteado")
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "un casteo fallido no arma la carga")

	_spawn_at(battle, "sprout", 3, origin + Vector2.LEFT * 75.0)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	_check(battle.cast_instance_ability(instance_id, WARD_ID), "Amparo exitoso arma el rechazo")
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), 4.0), "la carga dura cuatro segundos de simulación")
	var state: Dictionary = battle.get_guardian_states()[slot]
	_check(float(state.get("ward_rebuff_announce_remaining_s", 0.0)) > 0.0, "el estado del Paladín anuncia brevemente la carga")
	battle.visual._refresh_guardian_states(battle.get_status())
	var visual_state: Dictionary = battle.visual.guardians_by_slot.get(slot, {})
	_check(float(visual_state.get("ward_rebuff_remaining_s", 0.0)) > 0.0 and float(visual_state.get("ward_rebuff_announce_remaining_s", 0.0)) > 0.0, "el visor recibe el anillo y la etiqueta de preparación")

	battle.step(1.0)
	var remaining_before_recast: float = float(battle.paladin_ward_rebuff_remaining[slot])
	for side: int in range(battle.shields.size()): battle.shields[side] = 0.0
	_spawn_at(battle, "sprout", 2, origin + Vector2.LEFT * 90.0)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0 # Simula un segundo casteo disponible durante la carga.
	_check(battle.cast_instance_ability(instance_id, WARD_ID), "un segundo Amparo válido puede resolverse durante la carga")
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), remaining_before_recast), "el segundo casteo no acumula ni refresca la carga")

	var shots_before: int = int(battle.manual_basic_attacks)
	battle.set_manual_aim(origin + Vector2.RIGHT * 130.0, false)
	battle._manual_attack(slot)
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), remaining_before_recast), "un intento fuera de alcance no consume una carga válida")
	_check(int(battle.manual_basic_attacks) == shots_before, "fuera de alcance no registra un básico")

	var misses_before: int = int(battle.manual_shots_missed)
	battle.set_manual_aim(origin + Vector2.RIGHT * 80.0, false)
	battle._manual_attack(slot)
	_check(battle.manual_shots_missed == misses_before + 1, "el siguiente básico válido puede fallar por trayectoria")
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "un básico válido consume la carga aunque no alcance blancos")
	_check(int(battle.manual_shots_hit) == 0, "el básico fallido no selecciona un objetivo alternativo")

	for side: int in range(battle.shields.size()): battle.shields[side] = 0.0
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	battle.enemies.clear()
	_spawn_at(battle, "sprout", 3, origin + Vector2.LEFT * 75.0)
	_check(battle.cast_instance_ability(instance_id, WARD_ID), "Amparo vuelve a armar tras consumir la carga")
	var charged_remaining: float = float(battle.paladin_ward_rebuff_remaining[slot])
	battle.set_paused(true)
	battle.step(0.75)
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), charged_remaining), "la pausa congela la carga")
	battle.set_paused(false)
	var ticket_added: bool = battle.progression.request_encounter_reward("rebuff:pause-card", "chapter", 2)
	battle._sync_progression_pause()
	var ticket: Dictionary = battle.progression.get_state().get("current_choice", {})
	_check(ticket_added and bool(battle.get("awaiting_choice")), "la recompensa abre la pausa de carta")
	battle.step(0.75)
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), charged_remaining), "la carta también congela la carga")
	battle.skip_run_choice(str(ticket.get("choice_id", "")))
	battle.step(1.0)
	_check(is_equal_approx(float(battle.paladin_ward_rebuff_remaining[slot]), charged_remaining - 1.0), "el temporizador continúa con tiempo de simulación")
	battle.step(charged_remaining)
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "la carga expira y deja de estar preparada")
	state = battle.get_guardian_states()[slot]
	_check(is_zero_approx(float(state.get("ward_rebuff_remaining_s", 0.0))), "el estado visual se apaga al expirar")


func _test_rebuff_combat(battle: Variant) -> void:
	var slot: int = 2
	var instance_id: String = "test:sentinel"
	var origin: Vector2 = battle._manual_attack_origin(slot)
	var base_range: float = float(battle._basic_attack_range(slot))
	var base_angle: float = float(battle._basic_melee_half_angle(slot))
	var base_damage: float = float(battle._basic_damage(slot) * battle._equipment_modifier(slot, "damage_multiplier") * battle._hero_damage_multiplier(slot))
	var trigger: Dictionary = _spawn_at(battle, "sprout", 3, origin + Vector2.LEFT * 75.0)
	var ward_index: int = _ward_index(battle, slot)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	_check(battle.cast_instance_ability(instance_id, WARD_ID), "el ensayo de combate usa un casteo real exitoso")
	var trigger_hp: float = float(trigger.get("hp", 0.0))

	var boss: Dictionary = _spawn_at(battle, "boss", 1, origin + Vector2.from_angle(0.05) * 50.0)
	boss["action"] = "windup"
	boss["windup"] = 1.0
	boss["threat_active"] = true
	boss["threat_kind"] = "windup"
	var common: Array[Dictionary] = []
	for index: int in range(5):
		common.append(_spawn_at(battle, "sprout", 0, origin + Vector2.from_angle(0.68 + float(index) * 0.02) * 80.0))
	var outside_cone: Dictionary = _spawn_at(battle, "runner", 0, origin + Vector2.from_angle(0.9) * 72.0)
	var outside_range: Dictionary = _spawn_at(battle, "sprout", 0, origin + Vector2.RIGHT * 118.0)
	var boss_distance_before: float = float(boss.get("distance", 0.0))
	var expected_cap: int = int(battle.unit_defs["sentinel"].get("cleave_targets", 1)) + int(battle._progression_modifiers_for_slot(slot).get("cleave_targets_bonus", 0))
	var preview: Dictionary = battle.get_manual_aim_preview(slot)
	_check(is_equal_approx(float(preview.get("range", 0.0)), base_range) and is_equal_approx(base_range, 105.0), "el preview conserva el alcance melee de 105")
	_check(is_equal_approx(float(preview.get("melee_half_angle", 0.0)), base_angle + 0.15), "el preview preparado muestra el cono reforzado")
	_check(is_equal_approx(base_damage, 30.0), "la receta no aumenta el daño básico")
	battle.set_manual_aim(origin + Vector2.RIGHT * 85.0, false)
	battle._manual_attack(slot)
	var slash: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if str(effect.get("kind", "")) == "slash": slash = effect
	_check(not slash.is_empty() and bool(slash.get("ward_rebuff", false)), "el básico real crea el barrido reforzado")
	_check(is_equal_approx(float(slash.get("half_angle", 0.0)), base_angle + 0.15), "el barrido conserva el ángulo reforzado tras consumir la carga")
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "el barrido consume la carga")
	_check(is_equal_approx(float(battle._basic_attack_range(slot)), base_range), "la evolución no cambia el alcance del combate")
	_check(is_equal_approx(float(battle._basic_damage(slot) * battle._equipment_modifier(slot, "damage_multiplier") * battle._hero_damage_multiplier(slot)), base_damage), "el daño real del combate sigue igual")

	var event: Dictionary = _last_event(battle, "manual_melee_resolved")
	_check(int(event.get("hit_count", 0)) == expected_cap and expected_cap == 5, "el básico respeta el cap actual de cinco objetivos")
	_check(float(boss.get("hp", 0.0)) == 650.0 - base_damage, "el jefe recibe sólo el daño básico una vez")
	_check(is_equal_approx(float(boss.get("distance", 0.0)), boss_distance_before), "la evolución no desplaza al jefe")
	_check(str(boss.get("action", "")) == "windup" and int(battle.interrupts_confirmed) == 0, "la evolución no añade interrupción al jefe")
	_check(is_equal_approx(float(trigger.get("hp", 0.0)), trigger_hp), "el blanco fuera del arco no recibe daño de rebote")
	_check(float(outside_cone.get("hp", 0.0)) == 28.0, "el blanco fuera del cono reforzado conserva la vida")
	_check(float(outside_range.get("hp", 0.0)) == 46.0, "el blanco fuera del alcance no recibe daño")
	var common_hit_count: int = 0
	var common_push_count: int = 0
	for enemy: Dictionary in common:
		var hp_after: float = float(enemy.get("hp", 0.0))
		if hp_after < 46.0:
			common_hit_count += 1
			_check(is_equal_approx(hp_after, 46.0 - base_damage), "cada enemigo común recibe sólo un daño básico")
			_check(is_equal_approx(float(enemy.get("distance", 0.0)), float(enemy.get("initial_distance", 0.0)) + 18.0), "el empuje común añade 18 unidades radiales")
			if int(enemy.get("id", -1)) in (event.get("pushed_enemy_ids", []) as Array): common_push_count += 1
	_check(common_hit_count == expected_cap - 1, "el jefe comparte el cap con los blancos comunes dentro del arco")
	_check(common_push_count == common_hit_count, "sólo los comunes que sobreviven al golpe reciben empuje")
	_check((event.get("pushed_enemy_ids", []) as Array).size() == common_push_count, "el recibo no registra empuje adicional a otros blancos")
	battle.visual._refresh_guardian_states(battle.get_status())
	battle.visual._track_guardian_attack("shot", origin, slot)
	var cue: Dictionary = battle.visual.guardian_attack_cues.get(instance_id, {})
	_check(is_equal_approx(float(cue.get("half_angle", 0.0)), float(slash.get("half_angle", 0.0))), "el cue animado usa el ángulo real almacenado del golpe")
	_check(battle.progression.get_modifiers("test:mage").get("sentinel_ward_rebuff", {}).is_empty(), "el modificador permanece ligado al Paladín")
	_check(Vector2(slash.get("from", Vector2.ZERO)).is_equal_approx(origin) and Vector2(slash.get("to", Vector2.ZERO)).is_equal_approx(origin + Vector2.RIGHT * base_range), "el barrido visual conserva origen y alcance reales del golpe")


func _test_visual_geometry() -> void:
	var center_angle: float = 1.23
	var half_angle: float = 0.77
	for progress: float in [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0]:
		var bounds: Vector2 = BattleView._slash_sweep_angles(center_angle, half_angle, progress)
		_check(bounds.x >= center_angle - half_angle - 0.00001 and bounds.y <= center_angle + half_angle + 0.00001, "el barrido visible queda dentro del cono real en t=%.2f" % progress)
		_check(bounds.x <= bounds.y, "el trazo del barrido conserva extremos ordenados en t=%.2f" % progress)
	var final_bounds: Vector2 = BattleView._slash_sweep_angles(center_angle, half_angle, 1.0)
	_check(is_equal_approx(final_bounds.x, center_angle - half_angle) and is_equal_approx(final_bounds.y, center_angle + half_angle), "el barrido termina en los extremos del arco real")


func _test_displaced_windup(battle: Variant) -> void:
	var slot: int = 2
	var instance_id: String = "test:sentinel"
	var side: int = 2
	battle.rings[side] = 0.0
	var origin: Vector2 = battle._manual_attack_origin(slot)
	var radial_angle: float = (origin - battle.CENTER).angle()
	var contact_radius: float = 38.0
	var enemy_point: Vector2 = battle.CENTER + Vector2.from_angle(radial_angle) * (contact_radius + 13.0)
	var enemy: Dictionary = _spawn_at(battle, "sprout", side, enemy_point)
	enemy["angle"] = radial_angle
	enemy["distance"] = contact_radius + 13.0
	enemy["initial_distance"] = contact_radius + 13.0
	enemy["speed"] = 0.0
	enemy["action"] = "windup"
	enemy["windup"] = 0.7
	enemy["action_duration"] = 0.7
	enemy["threat_active"] = true
	enemy["threat_kind"] = "windup"
	enemy["blocked_by"] = -1
	var ward_index: int = _ward_index(battle, slot)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	_check(battle.cast_instance_ability(instance_id, WARD_ID), "Amparo puede cargarse ante un golpe común en contacto")
	var target_radius: float = float(enemy["distance"])
	battle.set_manual_aim(enemy_point, false)
	battle._manual_attack(slot)
	_check(is_equal_approx(float(enemy["distance"]), target_radius + 18.0), "el rechazo desplaza radialmente al común durante su preparación")
	_check(str(enemy["action"]) == "windup" and bool(enemy["threat_active"]), "el empuje no concede aturdimiento ni añade una interrupción")
	var ring_before_impact: float = float(battle.rings[side])
	battle._update_enemy(enemy, 1.0)
	var resolved: Dictionary = _last_event(battle, "threat_resolved")
	_check(str(resolved.get("outcome", "")) == "missed", "el contacto perdido usa la resolución existente de golpe fallido")
	_check(is_equal_approx(float(battle.rings[side]), ring_before_impact) and is_equal_approx(float(battle.core), float(battle.core_max)), "un golpe desplazado no daña anillo ni árbol desde fuera de contacto")
	_check(str(enemy["action"]) == "recover" and is_zero_approx(float(enemy["stun_time"])) and is_zero_approx(float(enemy["exposed_time"])), "el enemigo conserva la recuperación normal sin stun ni exposición")


func _test_baseline_and_finish_cleanup(battle: Variant) -> void:
	var slot: int = 2
	var origin: Vector2 = battle._manual_attack_origin(slot)
	var baseline_angle: float = float(battle._basic_melee_half_angle(slot))
	var enemy: Dictionary = _spawn_at(battle, "sprout", 0, origin + Vector2.RIGHT * 70.0)
	battle.set_manual_aim(origin + Vector2.RIGHT * 80.0, false)
	battle._manual_attack(slot)
	var slash: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if str(effect.get("kind", "")) == "slash": slash = effect
	_check(is_equal_approx(float(slash.get("half_angle", 0.0)), baseline_angle), "un Paladín sin evolución conserva su arco base")
	_check(not bool(slash.get("ward_rebuff", false)) and is_equal_approx(float(enemy.get("hp", 0.0)), 16.0), "un básico sin carga no activa rechazo ni añade daño")


func _test_pending_charge_cleanup(battle: Variant) -> void:
	var slot: int = 2
	battle._arm_paladin_ward_rebuff(slot)
	_check(float(battle.paladin_ward_rebuff_remaining[slot]) > 0.0, "el fixture puede crear estado temporal para probar cierre")
	battle.debug_win()
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "el final de la defensa limpia cualquier carga pendiente")
	_check(is_zero_approx(float(battle.get_guardian_states()[slot].get("ward_rebuff_remaining_s", 0.0))), "el resultado no deja el anillo preparado visible")


func _new_evolved_battle(run_id: String) -> Variant:
	var battle: Variant = _new_battle(run_id)
	if battle == null: return null
	var progression: Variant = battle.progression
	progression._ranks["sentinel_cleave|test:sentinel"] = 2
	progression._ranks["sentinel_ward_cooldown|test:sentinel"] = 1
	var queued: bool = progression.request_encounter_reward(run_id + ":recipe", "chapter", 1)
	var choice: Dictionary = progression.get_state().get("current_choice", {})
	var option: Dictionary = _find_option(choice, EVOLUTION_ID)
	_check(queued and not option.is_empty(), "el runtime prepara la evolución por su receta")
	if not option.is_empty():
		var selected: Dictionary = battle.choose_run_upgrade(str(choice.get("choice_id", "")), str(option.get("option_id", "")))
		_check(bool(selected.get("accepted", false)), "el runtime selecciona Amparo de rechazo")
	_check(battle.set_controlled_guardian("test:sentinel"), "el runtime controla el Paladín por ID de instancia")
	return battle


func _new_battle(run_id: String) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": run_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"deployment_mode": "assigned_posts",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true)
	})
	_check(bool(battle.content_valid), "el runtime de prueba carga el encuentro")
	if not bool(battle.content_valid):
		battle.queue_free()
		return null
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	battle.spawn_timer = 999.0
	battle.run_spawn_cooldown = 999.0
	return battle


func _spawn_at(battle: Variant, kind: String, sector: int, point: Vector2) -> Dictionary:
	battle._spawn_enemy(false, kind, sector, -1, "iteration-18-rebuff")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = point - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["initial_distance"] = offset.length()
	enemy["sector"] = sector
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["speed"] = 35.0
	enemy["threat_active"] = false
	return enemy


func _ward_index(battle: Variant, slot: int) -> int:
	for index: int in battle.cooldown_bindings.size():
		var binding: Dictionary = battle.cooldown_bindings[index]
		if int(binding.get("guardian_slot", -1)) == slot and str(binding.get("ability_id", "")) == WARD_ID:
			return index
	return -1


func _find_option(choice: Dictionary, upgrade_id: String) -> Dictionary:
	for option: Dictionary in choice.get("options", []):
		if str(option.get("upgrade_id", "")) == upgrade_id:
			return option
	return {}


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	for index: int in range(battle.combat_events.size() - 1, -1, -1):
		var event: Dictionary = battle.combat_events[index]
		if str(event.get("type", "")) == event_type:
			return event
	return {}
