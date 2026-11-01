extends SceneTree
## G05 del plan 17: contrajuego de enemigos y jefe. Controla el escenario para
## separar aviso, impacto, interrupción y resistencia sin depender del director.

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
	_test_runner_pressure()
	_test_brute_interrupt()
	_test_shaman_interrupt()
	_test_boss_patterns()
	_test_boss_control_resistance()
	_test_boss_death_and_freeze()
	if failures.is_empty():
		print("RESULT | PASS | %d enemy checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _battle() -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": "g05-enemies",
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": ["archer", "mage"],
		"roster": [
			{"roster_instance_id": "g05:archer", "definition_id": "archer"},
			{"roster_instance_id": "g05:mage", "definition_id": "mage"}
		]
	})
	battle.start_battle()
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	return battle


func _spawn(battle: Variant, kind: String, distance: float = 40.0, angle: float = 0.0) -> Dictionary:
	battle._spawn_enemy(false, kind, 0, -1)
	var enemy: Dictionary = battle.enemies[-1]
	enemy["distance"] = distance
	enemy["angle"] = angle
	enemy["heal_timer"] = 999.0
	return enemy


func _step_enemy(battle: Variant, enemy: Dictionary, seconds: float) -> void:
	var steps: int = int(round(seconds / (1.0 / 60.0)))
	for index: int in range(steps):
		if float(enemy.get("hp", 0.0)) > 0.0:
			battle._update_enemy(enemy, 1.0 / 60.0)


func _test_runner_pressure() -> void:
	var battle: Variant = _battle()
	var runner: Dictionary = _spawn(battle, "runner", 315.0)
	var sprout: Dictionary = _spawn(battle, "sprout", 315.0, 0.2)
	_step_enemy(battle, runner, 1.0)
	_step_enemy(battle, sprout, 1.0)
	_check(float(runner["distance"]) < float(sprout["distance"]) - 5.0, "el Corredor gana terreno más rápido que el Brote")
	_check(float(runner["distance"]) < 315.0 and float(sprout["distance"]) < 315.0, "ambos avanzan hacia el árbol")
	battle.queue_free()


func _test_brute_interrupt() -> void:
	var battle: Variant = _battle()
	var brute: Dictionary = _spawn(battle, "brute")
	var core_before: float = float(battle.core)
	_step_enemy(battle, brute, 0.1)
	_check(str(brute.get("action", "")) == "windup" and bool(brute.get("threat_active", false)), "el Demoledor anuncia su golpe")
	_step_enemy(battle, brute, 2.2)
	_check(float(battle.core) < core_before, "el golpe anunciado daña al árbol si no se corta")
	var battle_two: Variant = _battle()
	var brute_two: Dictionary = _spawn(battle_two, "brute")
	var core_two: float = float(battle_two.core)
	_step_enemy(battle_two, brute_two, 0.1)
	battle_two._interrupt(brute_two, 1.0, "test")
	_step_enemy(battle_two, brute_two, 2.2)
	_check(is_equal_approx(float(battle_two.core), core_two), "interrumpir el Demoledor evita el impacto")
	_check(float(brute_two.get("exposed_time", 0.0)) > 0.0 and int(battle_two.interrupts_confirmed) == 1, "la interrupción lo expone y queda registrada")
	battle.queue_free()
	battle_two.queue_free()


func _test_shaman_interrupt() -> void:
	var battle: Variant = _battle()
	var shaman: Dictionary = _spawn(battle, "shaman")
	var ally: Dictionary = _spawn(battle, "sprout", 90.0, 0.1)
	ally["hp"] = 10.0
	shaman["heal_timer"] = 0.0
	_step_enemy(battle, shaman, 0.1)
	_check(str(shaman.get("action", "")) == "heal", "el Chamán anuncia una canalización de curación")
	_step_enemy(battle, shaman, 2.2)
	_check(float(ally["hp"]) > 10.0, "la canalización completada cura a un aliado")
	var battle_two: Variant = _battle()
	var shaman_two: Dictionary = _spawn(battle_two, "shaman")
	var ally_two: Dictionary = _spawn(battle_two, "sprout", 90.0, 0.1)
	ally_two["hp"] = 10.0
	shaman_two["heal_timer"] = 0.0
	_step_enemy(battle_two, shaman_two, 0.1)
	battle_two._interrupt(shaman_two, 1.0, "test")
	_step_enemy(battle_two, shaman_two, 2.2)
	_check(is_equal_approx(float(ally_two["hp"]), 10.0), "interrumpir al Chamán cancela la curación")
	battle.queue_free()
	battle_two.queue_free()


func _test_boss_patterns() -> void:
	var battle: Variant = _battle()
	var boss: Dictionary = _spawn(battle, "boss")
	_step_enemy(battle, boss, 0.1)
	var first_pattern: String = str(boss.get("attack_pattern_id", ""))
	_check(first_pattern == "raiz_martillo", "el jefe empieza con Golpe de raíz")
	_step_enemy(battle, boss, 2.0)
	_step_enemy(battle, boss, 2.2)
	var second_pattern: String = str(boss.get("attack_pattern_id", ""))
	_check(second_pattern == "pulso_de_copa", "el segundo ataque del jefe es Pulso de copa")
	var telegraphs: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == "boss_telegraph":
			telegraphs += 1
	_check(telegraphs >= 2, "cada patrón del jefe emite su aviso")
	battle.queue_free()


func _test_boss_control_resistance() -> void:
	var battle: Variant = _battle()
	var boss: Dictionary = _spawn(battle, "boss")
	var durations: Array[float] = []
	for attempt: int in range(3):
		_step_enemy(battle, boss, 0.1)
		if not bool(boss.get("threat_active", false)):
			_step_enemy(battle, boss, 2.2)
		battle._interrupt(boss, 2.0, "test")
		durations.append(float(boss.get("stun_time", 0.0)))
		_step_enemy(battle, boss, 2.2)
	_check(durations[1] < durations[0] and durations[2] <= durations[1], "la resistencia del jefe reduce aturdimientos repetidos")
	var resisted: bool = false
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == "boss_control_resisted":
			resisted = true
	_check(resisted, "la resistencia del jefe queda registrada")
	boss["control_reset_timer"] = 0.05
	_step_enemy(battle, boss, 0.2)
	_check(int(boss.get("control_stacks", -1)) == 0, "la resistencia del jefe expira tras el descanso")
	battle.queue_free()


func _test_boss_death_and_freeze() -> void:
	var battle: Variant = _battle()
	var boss: Dictionary = _spawn(battle, "boss")
	_step_enemy(battle, boss, 0.1)
	var core_before: float = float(battle.core)
	boss["hp"] = 0.0
	_step_enemy(battle, boss, 2.2)
	_check(is_equal_approx(float(battle.core), core_before), "matar al jefe durante el aviso cancela su impacto")
	battle._remove_dead()
	_check(bool(battle.boss_defeated), "la muerte del jefe se registra")
	battle._finish(true)
	var elapsed_before: float = float(battle.elapsed)
	var kills_before: int = int(battle.kills)
	battle.step(1.0)
	_check(is_equal_approx(float(battle.elapsed), elapsed_before) and int(battle.kills) == kills_before, "el resultado congela tiempo y bajas")
	battle.queue_free()
