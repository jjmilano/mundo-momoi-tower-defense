extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const STEP: float = 1.0 / 60.0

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

func _new_battle(config: Dictionary) -> Node:
	var battle: Node = Battle.new()
	root.add_child(battle)
	await process_frame
	battle.setup(config)
	return battle

func _spawn(battle: Node, kind: String, angle: float, distance: float, hp: float = 1000.0) -> Dictionary:
	battle._spawn_enemy(kind == "brute", kind, 0, 1)
	var enemy: Dictionary = battle.enemies[-1]
	enemy["angle"] = angle
	enemy["distance"] = distance
	enemy["hp"] = hp
	enemy["max_hp"] = hp
	return enemy

func _actual_roster(first: String = "sentinel", second: String = "archer") -> Array[Dictionary]:
	return [
		{"roster_instance_id": "run:%s" % first, "definition_id": first, "post_id": "north"},
		{"roster_instance_id": "run:%s" % second, "definition_id": second, "post_id": "south"}
	]

func _fixture_roster(count: int) -> Array[Dictionary]:
	var definitions: Array[String] = ["archer", "mage", "sentinel"]
	var posts: Array[String] = ["north", "east", "south", "west"]
	var result: Array[Dictionary] = []
	for index: int in range(count):
		var definition_id: String = definitions[index % definitions.size()]
		result.append({"roster_instance_id": "fixture:g%02d" % (index + 1), "definition_id": definition_id, "post_id": posts[index % posts.size()]})
	return result

func _config_assigned(roster: Array[Dictionary], capacity: int, fixture: bool = false) -> Dictionary:
	var config: Dictionary = {
		"deployment_mode": "assigned_posts",
		"defense_mode": "tree",
		"roster": roster,
		"guardian_capacity": capacity,
		"eligible_guardian_count": capacity,
		"assigned_movement_enabled": true
	}
	if fixture:
		config["laboratory_fixture"] = true
		config["runtime_profile_id"] = "desktop-fixture-pending"
	return config

func _run() -> void:
	print("=== Iteration 13 combat checks ===")
	await _test_legacy_compatibility()
	await _test_signature_ids()
	await _test_capacity_and_formations()
	await _test_assigned_movement_and_retarget()
	await _test_assigned_static_comparison()
	await _test_stalled_recovery()
	if failures.is_empty():
		print("RESULT | PASS | %d focused checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures: print(" - " + failure)
		quit(1)

func _test_legacy_compatibility() -> void:
	var battle: Node = await _new_battle({"defense_mode": "tree", "team": ["archer", "mage"]})
	_check(bool(battle.content_valid), "carga las definiciones, los puestos y la tabla de IDs")
	_check(str(battle.deployment_mode) == "legacy_static" and battle.team == ["archer", "mage"], "legacy_static sigue siendo el modo por defecto")
	_check(battle.cooldowns.size() == 4 and battle.skill_uses.size() == 4, "legacy conserva sus dos habilidades por cada guardián")
	var first: Dictionary = _spawn(battle, "sprout", -PI / 2.0, 92.0, 200.0)
	_spawn(battle, "sprout", -PI / 2.0 + 0.03, 95.0, 200.0)
	_spawn(battle, "sprout", -PI / 2.0 - 0.03, 97.0, 200.0)
	battle.unit_defs["archer"]["skills"].reverse()
	battle.start_battle()
	_check(battle.cast_ability(0), "cast_ability(flat_index) sigue activando la habilidad legacy")
	_check(str(battle.combat_events.back().get("ability_id", "")) == "ability:archer:volley", "el índice legacy resuelve su ID aunque se reordene skills")
	_check(float(first["hp"]) < 200.0 and int(battle.skill_uses[0]) == 1, "Descarga aplica el objetivo y mantiene su estadística de uso")
	battle.queue_free()
	await process_frame

func _test_signature_ids() -> void:
	var roster: Array[Dictionary] = _actual_roster("archer", "mage")
	var battle: Node = await _new_battle(_config_assigned(roster, 2))
	_check(bool(battle.content_valid) and str(battle.deployment_mode) == "assigned_posts", "acepta roster explícito con IDs de instancia y puesto")
	_check(battle.cooldowns.size() == 2 and battle.get_status().get("guardians", []).size() == 2, "v13 mantiene una recarga firma por instancia")
	battle.start_battle()
	var a: Dictionary = _spawn(battle, "sprout", -PI / 2.0, 280.0, 200.0)
	_spawn(battle, "sprout", -PI / 2.0 + 0.03, 282.0, 200.0)
	_spawn(battle, "sprout", -PI / 2.0 - 0.03, 284.0, 200.0)
	battle.unit_defs["archer"]["skills"].reverse()
	var signal_rows: Array = []
	battle.signature_cast.connect(func(instance_id: String, ability_id: String, target_ids: Array) -> void: signal_rows.append([instance_id, ability_id, target_ids.size()]))
	_check(battle.cast_signature("run:archer"), "cast_signature activa directamente la instancia por ID")
	_check(str(battle.combat_events.back().get("ability_id", "")) == "ability:archer:volley", "la firma conserva identidad al reordenar los datos de skills")
	_check(signal_rows.size() == 1 and str(signal_rows[0][0]) == "run:archer" and int(signal_rows[0][2]) >= 3, "emite un evento de firma ligado a la instancia y sus objetivos")
	_check(float(a["hp"]) < 200.0 and not battle.cast_ability(1), "el cast firma daña y el adaptador de ordinal queda cerrado en v13")
	var cooldown_before: float = float(battle.cooldowns[0])
	_check(not battle.cast_signature("run:desconocido") and is_equal_approx(float(battle.cooldowns[0]), cooldown_before), "una instancia desconocida no consume recarga")
	battle.queue_free()
	await process_frame

	var no_target: Node = await _new_battle(_config_assigned(_actual_roster("archer", "mage"), 2))
	no_target.start_battle()
	_check(not no_target.cast_signature("run:archer") and is_zero_approx(float(no_target.cooldowns[0])), "una firma sin objetivo útil no consume recarga")
	var legacy_record: Dictionary = no_target.get_combat_record()
	_check(int(legacy_record.get("schema_version", -1)) == 2, "el log v13 se versiona por separado del log legacy")
	no_target.queue_free()
	await process_frame

func _test_capacity_and_formations() -> void:
	for capacity: int in [2, 3, 4, 6]:
		var battle: Node = await _new_battle(_config_assigned(_fixture_roster(capacity), capacity, true))
		_check(bool(battle.content_valid), "fixture sintético N=%d pasa la validación de contenido y runtime" % capacity)
		_check(battle.team.size() == capacity and int(battle.guardian_capacity) == capacity and battle.cooldowns.size() == capacity, "N=%d produce una firma activa por instancia" % capacity)
		_check(battle.get_status().get("guardians", []).size() == capacity, "N=%d expone todos los guardianes por ID" % capacity)
		var seen_ids: Dictionary = {}
		for guardian: Dictionary in battle.get_status().get("guardians", []):
			var guardian_id: String = str(guardian.get("roster_instance_id", ""))
			_check(not guardian_id.is_empty() and not seen_ids.has(guardian_id), "N=%d no repite roster_instance_id" % capacity)
			seen_ids[guardian_id] = true
		var states: Array = battle.get_status().get("guardians", [])
		if capacity >= 5:
			var north_positions: Array[Vector2] = []
			for guardian: Dictionary in states:
				if str(guardian.get("post_id", "")) == "north": north_positions.append(guardian["anchor"])
			_check(north_positions.size() == 2 and north_positions[0].distance_to(north_positions[1]) >= 28.0, "N=%d separa subpuestos repetidos" % capacity)
		battle.queue_free()
		await process_frame
	var invalid_float: Node = await _new_battle({"deployment_mode": "assigned_posts", "roster": _actual_roster(), "guardian_capacity": 2.5, "eligible_guardian_count": 2})
	_check(not bool(invalid_float.content_valid), "rechaza guardian_capacity no entero")
	invalid_float.queue_free()
	await process_frame
	var invalid_eligible: Node = await _new_battle({"deployment_mode": "assigned_posts", "runtime_profile_id": "desktop-fixture-pending", "laboratory_fixture": true, "roster": _actual_roster(), "guardian_capacity": 3, "eligible_guardian_count": 2})
	_check(not bool(invalid_eligible.content_valid), "rechaza capacidad mayor al roster elegible")
	invalid_eligible.queue_free()
	await process_frame
	var invalid_profile: Node = await _new_battle({"deployment_mode": "assigned_posts", "runtime_profile_id": "desktop-fixture-pending", "laboratory_fixture": true, "roster": _fixture_roster(6), "guardian_capacity": 7, "eligible_guardian_count": 7})
	_check(not bool(invalid_profile.content_valid), "rechaza capacidad mayor al perfil de runtime")
	invalid_profile.queue_free()
	await process_frame
	var overbooked_posts: Array[Dictionary] = _fixture_roster(4)
	for entry: Dictionary in overbooked_posts: entry["post_id"] = "north"
	var invalid_posts: Node = await _new_battle(_config_assigned(overbooked_posts, 4, true))
	_check(not bool(invalid_posts.content_valid), "rechaza más guardianes en un puesto que sus subpuestos seguros")
	invalid_posts.queue_free()
	await process_frame

func _test_assigned_movement_and_retarget() -> void:
	var battle: Node = await _new_battle(_config_assigned(_actual_roster(), 2))
	_check(bool(battle.content_valid), "el modo assigned_posts prepara la batalla")
	battle.start_battle()
	var brute: Dictionary = _spawn(battle, "brute", -PI / 2.0, 290.0, 1200.0)
	battle.step(STEP)
	_check(str(battle.get_status().get("guardians", [])[0].get("state", "")) == "ACQUIRE", "la adquisición es un estado visible antes de acercarse")
	var initial: Vector2 = battle.defender_positions[0]
	var previous: Vector2 = initial
	var route_clear: bool = true
	var leash_safe: bool = true
	var tree_clear: bool = true
	for _tick: int in range(36):
		battle.step(STEP)
		var current: Vector2 = battle.defender_positions[0]
		route_clear = route_clear and battle._segment_respects_tree_clearance(previous, current)
		leash_safe = leash_safe and current.distance_to(battle._home_position(0)) <= float(battle.unit_defs["sentinel"]["mobile_leash"]) + 0.01
		tree_clear = tree_clear and current.distance_to(battle.CENTER) >= 70.0
		previous = current
	_check(route_clear, "el desplazamiento mantiene cada segmento fuera del núcleo")
	_check(leash_safe, "el guardián respeta su leash en todos los pasos")
	_check(tree_clear, "el guardián conserva despeje del árbol en todos los pasos")
	var guardian: Dictionary = battle.get_status().get("guardians", [])[0]
	_check(battle.defender_positions[0].distance_to(initial) > 20.0, "el paladín se mueve para interceptar una amenaza local")
	_check(str(guardian.get("state", "")) in ["ENGAGE", "APPROACH"], "el HUD recibe la fase activa del paladín")
	_check(int(guardian.get("target_id", -1)) == int(brute["id"]) and str(guardian.get("post_id", "")) == "north", "el blanco y el puesto pertenecen a la instancia correcta")
	_check(guardian.has("attack_timer") and guardian.has("attack_interval") and guardian.has("target_threat"), "el estado expone temporizador, cadencia y amenaza del blanco")
	var combat_record: Dictionary = battle.get_combat_record()
	var guardian_metrics: Array = combat_record.get("guardian_metrics", [])
	_check(guardian_metrics.size() == 2 and float(guardian_metrics[0].get("distance_travelled", 0.0)) > 20.0 and float(guardian_metrics[0].get("time_outside_post_s", 0.0)) > 0.0, "el log registra recorrido y tiempo fuera del puesto por instancia")
	_check(battle.combat_events.any(func(event: Dictionary) -> bool: return str(event.get("type", "")) in ["guardian_progress", "guardian_arrived"]), "el historial registra progreso o llegada de la ruta")
	var competing: Dictionary = _spawn(battle, "shaman", -PI / 2.0, 285.0, 1200.0)
	competing["action"] = "heal"
	competing["threat_active"] = true
	competing["threat_kind"] = "heal"
	competing["windup"] = 0.05
	battle.guardian_motion[0]["target_lock"] = Battle.GUARDIAN_TARGET_LOCK
	for _tick: int in range(12): battle.step(STEP)
	_check(int(battle.guardian_motion[0].get("target_id", -1)) == int(brute["id"]), "la ventana de 0,6 s evita cambiar de blanco por fotograma")
	brute["angle"] = PI / 2.0
	brute["distance"] = 315.0
	for _tick: int in range(2): battle.step(STEP)
	_check(int(battle.guardian_motion[0].get("target_id", -1)) != int(brute["id"]), "un blanco que sale del radio/leash se libera inmediatamente")
	brute["hp"] = 0.0
	battle._remove_dead()
	_check(not battle.mobile_target_ids.has(int(brute["id"])), "la muerte elimina una asignación de blanco persistida")
	_check(battle.combat_events.any(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "guardian_target_changed" and str(event.get("reason", "")) == "enemy_dead"), "el log distingue la liberación por muerte")
	_check(not battle._segment_respects_tree_clearance(Vector2(450, 205), Vector2(450, 495)), "el validador rechaza un trayecto que atraviesa el árbol")
	battle.queue_free()
	await process_frame

func _test_stalled_recovery() -> void:
	var battle: Node = await _new_battle(_config_assigned(_actual_roster(), 2))
	battle.start_battle()
	var brute: Dictionary = _spawn(battle, "brute", -PI / 2.0, 290.0, 1200.0)
	battle.guardian_motion[0]["route_reject_all_test"] = true
	for _tick: int in range(55): battle.step(STEP)
	var motion: Dictionary = battle.guardian_motion[0]
	_check(int(motion.get("detour_attempts", 0)) >= 2, "STALLED prueba los dos desvíos deterministas")
	_check(int(motion.get("target_id", -1)) == -1 and float(motion.get("inaccessible", {}).get(int(brute["id"]), 0.0)) > 0.0, "ambos desvíos fallidos liberan y ponen en cuarentena el blanco 1,5 s")
	_check(battle.combat_events.any(func(event: Dictionary) -> bool: return str(event.get("type", "")) == "guardian_target_inaccessible"), "la recuperación queda registrada en el log")
	var home: Vector2 = battle._home_position(0)
	battle.guardian_motion[0]["route_reject_all_test"] = false
	battle.guardian_motion[0]["state"] = "RETURN"
	battle.defender_positions[0] = home + Vector2(35.0, 0.0)
	battle.guardian_guard[0] = 1.0
	battle._begin_guardian_retreat(0)
	for _tick: int in range(30): battle.step(STEP)
	_check(battle.defender_positions[0].distance_to(home) < 35.0, "la guardia rota vuelve hacia su ancla")
	for _tick: int in range(360): battle.step(STEP)
	_check(is_equal_approx(float(battle.guardian_guard[0]), float(Battle.PALADIN_GUARD_MAX)), "la guardia del paladín se repone tras seis segundos")
	battle.queue_free()
	await process_frame

func _test_assigned_static_comparison() -> void:
	var config: Dictionary = _config_assigned(_actual_roster(), 2)
	config["assigned_movement_enabled"] = false
	var battle: Node = await _new_battle(config)
	battle.start_battle()
	var anchor: Vector2 = battle._home_position(0)
	var brute: Dictionary = _spawn(battle, "brute", -PI / 2.0, 290.0, 1200.0)
	for _tick: int in range(4): battle.step(STEP)
	var guardian: Dictionary = battle.get_status().get("guardians", [])[0]
	_check(bool(battle.content_valid) and str(battle.deployment_mode) == "assigned_posts", "la variante estática conserva la misma configuración de puestos")
	_check(battle.defender_positions[0].is_equal_approx(anchor) and int(guardian.get("target_id", -1)) == int(brute.get("id", -2)), "el control estático retiene su blanco sin desplazarse")
	_check(str(guardian.get("state", "")) in ["APPROACH", "ENGAGE"], "el control estático conserva estados y autoataque local")
	battle.queue_free()
	await process_frame
