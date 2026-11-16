extends SceneTree
## Contrato K1 (iteración 29): perfil combat_29 con el círculo del árbol como única
## fuente de golpe. tree_command_20 conserva sus básicos de guardianes.
## Prueba el contrato de datos y de combate; la presión se mide en iteration_29_pressure.

const Battle = preload("res://scripts/battle.gd")
const COMBAT_29: String = "combat_29"
const LEGACY: String = "tree_command_20"
const COMBAT_29_PATH: String = "res://data/combat_29.json"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
]
const EXPECTED_RADIUS: float = 85.0
const EXPECTED_DAMAGE: float = 17.0
const EXPECTED_INTERVAL_S: float = 0.6
const EXPECTED_RANGE: float = 320.0
const FIXED_DT: float = 1.0 / 60.0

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
	_test_profile_registry()
	var unknown: Variant = _new_battle("iter29-unknown", "combat_29_unknown", true, true)
	if unknown != null:
		_test_unknown_profile_rejected(unknown)
		unknown.queue_free()
	var manual: Variant = _new_battle("iter29-no-manual", COMBAT_29, false, true)
	if manual != null:
		_test_manual_control_required(manual)
		manual.queue_free()

	var circle: Variant = _new_battle("iter29-circle", COMBAT_29)
	if circle != null:
		_test_profile_loads_with_silent_guardians(circle)
		_test_circle_hits_everything_inside(circle)
		_test_guardians_stay_silent_while_the_circle_fires(circle)
		circle.queue_free()

	var legacy: Variant = _new_battle("iter29-legacy", LEGACY)
	if legacy != null:
		_test_legacy_profile_keeps_guardian_basics(legacy)
		legacy.queue_free()

	if failures.is_empty():
		print("RESULT | PASS | %d iteration 29 combat checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d iteration 29 combat checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_profile_registry() -> void:
	_check(Battle.is_tree_control_profile_id(COMBAT_29), "la familia incluye el perfil combat_29")
	_check(Battle.is_tree_control_profile_id(LEGACY), "la familia conserva el perfil tree_command_20")
	_check(not Battle.is_tree_control_profile_id("combat_30"), "un perfil ajeno no pertenece a la familia")
	_check(Battle.tree_control_profile_path(COMBAT_29) == COMBAT_29_PATH, "el perfil combat_29 tiene ruta de datos propia")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMBAT_29_PATH))
	var profile: Dictionary = parsed if parsed is Dictionary else {}
	_check(not profile.is_empty() and str(profile.get("profile_id", "")) == COMBAT_29, "el JSON declara el profile_id combat_29")
	var attack: Dictionary = profile.get("tree_basic_attack", {})
	_check(is_equal_approx(float(attack.get("radius", 0.0)), EXPECTED_RADIUS), "el círculo del perfil mide el radio declarado")
	_check(is_equal_approx(float(attack.get("damage", 0.0)), EXPECTED_DAMAGE), "el golpe del perfil usa el daño declarado")
	_check(is_equal_approx(float(attack.get("interval_s", 0.0)), EXPECTED_INTERVAL_S), "la cadencia del perfil usa el intervalo declarado")
	_check(is_equal_approx(float(attack.get("range", 0.0)), EXPECTED_RANGE), "el alcance de apuntado del perfil queda declarado")
	var guardian_basics: Dictionary = profile.get("guardian_basics", {})
	_check(guardian_basics.get("auto_attacks", true) == false, "el perfil declara guardianes sin básico automático")
	_check(is_equal_approx(float(attack.get("radius", 0.0)), EXPECTED_RADIUS) and EXPECTED_RADIUS > 45.0, "el círculo crece respecto del perfil histórico")


func _test_unknown_profile_rejected(battle: Variant) -> void:
	_check(not bool(battle.content_valid), "un profile_id desconocido invalida el combate")
	var joined: String = "; ".join(battle.content_errors)
	_check(joined.contains("Perfil de combate desconocido: combat_29_unknown"), "el error nombra el perfil desconocido")
	_check(battle.combat_profile_data.is_empty(), "un perfil desconocido no carga datos ajenos")


func _test_manual_control_required(battle: Variant) -> void:
	_check(not bool(battle.content_valid), "combat_29 exige apuntado manual del árbol")
	var joined: String = "; ".join(battle.content_errors)
	_check(joined.contains("Perfil de combate desconocido") == false, "el perfil combat_29 sí se reconoce")
	_check(joined.contains("requiere apuntado manual"), "el error de combat_29 explica que falta el apuntado manual")
	_check(joined.contains("El perfil combat_29 requiere apuntado manual del árbol."), "el perfil nuevo exige apuntado por sí mismo, no sólo por el escenario continuo")


func _test_profile_loads_with_silent_guardians(battle: Variant) -> void:
	var status: Dictionary = battle.get_status()
	_check(str(status.get("combat_profile_id", "")) == COMBAT_29, "el estado expone el perfil combat_29")
	_check(str(status.get("experiment_id", "")) == COMBAT_29, "el experiment_id identifica el perfil nuevo")
	_check(not bool(status.get("guardian_auto_attacks_enabled", true)), "el estado confirma guardianes sin básico automático")
	_check(str(status.get("tree_basic_attack_id", "")) == "attack:tree:basic", "el círculo conserva su attack_id estable")
	var preview: Dictionary = battle.get_tree_aim_preview()
	_check(is_equal_approx(float(preview.get("radius", 0.0)), EXPECTED_RADIUS), "el preview usa el radio del perfil nuevo")
	_check(is_equal_approx(float(preview.get("damage", 0.0)), EXPECTED_DAMAGE), "el preview usa el daño del perfil nuevo")
	for slot: int in range(3):
		_check(is_equal_approx(battle._slot_position(slot).distance_to(battle.CENTER), 132.0), "el guardián %d conserva su ancla del anillo" % slot)


func _test_circle_hits_everything_inside(battle: Variant) -> void:
	var focus_center: Vector2 = battle.CENTER + Vector2(140.0, -40.0)
	var sprout_radius: float = float(battle.enemy_defs["sprout"].get("radius", 0.0))
	var inside: Array[Dictionary] = []
	for index: int in range(10):
		var offset: Vector2 = Vector2.from_angle(float(index) * TAU / 10.0) * (EXPECTED_RADIUS * 0.45)
		inside.append(_spawn_at(battle, "sprout", 0, focus_center + offset))
	var boundary: Dictionary = _spawn_at(battle, "sprout", 1, focus_center + Vector2(EXPECTED_RADIUS + sprout_radius, 0.0))
	var outside: Dictionary = _spawn_at(battle, "sprout", 2, focus_center + Vector2(EXPECTED_RADIUS + sprout_radius + 12.0, 0.0))
	for slot: int in range(battle.attack_timers.size()): battle.attack_timers[slot] = 10.0
	battle.tree_basic_attack_timer = 0.0
	var health_before: Dictionary = {}
	for enemy: Dictionary in inside + [boundary, outside]:
		health_before[int(enemy.get("id", -1))] = float(enemy.get("hp", 0.0))
	battle.set_manual_aim(focus_center, true)
	battle._update_basic_attacks(0.01)
	_check(int(battle.tree_basic_attacks) == 1, "mantener el disparo produce un solo pulso")
	var all_inside_hit: bool = true
	for enemy: Dictionary in inside:
		if float(enemy.get("hp", 0.0)) >= float(health_before.get(int(enemy.get("id", -1)), 0.0)):
			all_inside_hit = false
	_check(all_inside_hit, "un pulso golpea a los diez enemigos dentro del círculo, sin tope de objetivos")
	_check(float(boundary.get("hp", 0.0)) < float(health_before.get(int(boundary.get("id", -1)), 0.0)), "el borde inclusivo suma el radio propio del enemigo")
	_check(is_equal_approx(float(outside.get("hp", 0.0)), float(health_before.get(int(outside.get("id", -1)), 0.0))), "un enemigo fuera del círculo no recibe daño")
	var resolved: Dictionary = _last_event(battle, "tree_basic_resolved")
	_check(int(resolved.get("hit_count", 0)) == 11, "el recibo del pulso cuenta los once blancos alcanzados")
	_check((resolved.get("target_ids", []) as Array).size() == 11, "el recibo conserva todos los enemigos alcanzados")
	var pulse: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if bool(effect.get("tree_basic_attack", false)):
			pulse = effect
	_check(not pulse.is_empty() and int(pulse.get("source_slot", 0)) == -1, "el pulso del círculo no pertenece a ningún guardián")
	_check(is_equal_approx(float(pulse.get("radius", 0.0)), EXPECTED_RADIUS), "el pulso dibuja el radio declarado del perfil")


func _test_guardians_stay_silent_while_the_circle_fires(battle: Variant) -> void:
	var focus_center: Vector2 = battle.CENTER + Vector2(120.0, 60.0)
	var tank: Dictionary = _spawn_at(battle, "brute", 0, focus_center)
	tank["hp"] = 5000.0
	tank["max_hp"] = 5000.0
	tank["speed"] = 0.0
	battle.set_manual_aim(focus_center, true)
	var attacks_before: int = int(battle.tree_basic_attacks)
	var steps: int = int(2.0 / FIXED_DT)
	for _step: int in range(steps):
		battle.step(FIXED_DT)
		tank["hp"] = 5000.0
	var guardian_attacks: int = 0
	var guardian_damage: float = 0.0
	for slot: int in range(battle.basic_attack_counts.size()):
		guardian_attacks += int(battle.basic_attack_counts[slot])
		guardian_damage += float(battle.guardian_basic_damage_real[slot])
	_check(guardian_attacks == 0, "los guardianes no disparan básicos propios durante dos segundos")
	_check(is_zero_approx(guardian_damage), "los guardianes no aportan daño de básico")
	_check(int(battle.tree_basic_attacks) > attacks_before + 1, "el círculo sostiene la cadencia mientras los guardianes callan")
	_check(float(battle.tree_basic_damage_real) > 0.0, "el daño útil del combate lo aporta el círculo")


func _test_legacy_profile_keeps_guardian_basics(battle: Variant) -> void:
	var status: Dictionary = battle.get_status()
	_check(bool(status.get("guardian_auto_attacks_enabled", false)), "tree_command_20 conserva básicos automáticos de guardianes")
	_check(is_equal_approx(float(battle.get_tree_aim_preview().get("radius", 0.0)), 45.0), "tree_command_20 conserva su círculo de 45")
	var origin: Vector2 = battle.CENTER + Vector2(150.0, 0.0)
	_spawn_at(battle, "elite", 0, origin)
	for slot: int in range(battle.attack_timers.size()): battle.attack_timers[slot] = 0.0
	var steps: int = int(3.0 / FIXED_DT)
	for _step: int in range(steps):
		battle.step(FIXED_DT)
	var guardian_attacks: int = 0
	var guardian_damage: float = 0.0
	for slot: int in range(battle.basic_attack_counts.size()):
		guardian_attacks += int(battle.basic_attack_counts[slot])
		guardian_damage += float(battle.guardian_basic_damage_real[slot])
	_check(guardian_attacks > 0, "tree_command_20 sigue disparando los básicos de sus guardianes")
	_check(guardian_damage > 0.0, "tree_command_20 sigue midiendo el daño de esos básicos")


func _new_battle(run_id: String, profile_id: String, manual_tree_control: bool = true, allow_invalid: bool = false) -> Variant:
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"combat_profile_id": profile_id,
		"manual_tree_control": manual_tree_control,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"archer": "focus", "mage": "swift", "sentinel": "balanced"},
		"tree_addons": false,
		"addon_loadout": []
	}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	if not bool(battle.content_valid):
		if not allow_invalid:
			_check(false, "Battle acepta la configuración aislada %s" % profile_id)
		return battle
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


func _spawn_at(battle: Variant, kind: String, side: int, position: Vector2) -> Dictionary:
	battle._spawn_enemy(false, kind, side, -1, "iteration-29-combat")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = position - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["initial_distance"] = offset.length()
	enemy["sector"] = side
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["speed"] = 35.0
	enemy["threat_active"] = false
	return enemy


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	var found: Dictionary = {}
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type:
			found = event
	return found
