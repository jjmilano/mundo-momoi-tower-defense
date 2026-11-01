extends SceneTree
## Comprueba el resumen del daño real recibido por el núcleo del árbol.

const BATTLE_CONFIG: Dictionary = {
	"defense_mode": "tree",
	"team": ["sentinel", "archer"],
	"seed": 42
}

var checks: int = 0
var failures: Array[String] = []
var emitted_results: Array[Dictionary] = []
var battle_script: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	battle_script = load("res://scripts/battle.gd") as GDScript
	if battle_script == null:
		_check(false, "el script de Battle compila")
		quit(1)
		return
	var battle_probe: Variant = battle_script.new()
	_check(battle_probe != null, "el script de Battle compila")
	if battle_probe == null:
		quit(1)
		return
	battle_probe.free()
	var battle: Variant = _new_battle("iteration-19-damage-summary")
	if battle != null:
		_test_ignored_damage_paths(battle)
		_test_real_core_damage(battle)
		_test_finish_snapshot_and_setup_reset(battle)
		_test_abort_has_no_result_reward(battle)
		battle.queue_free()

	if failures.is_empty():
		print("RESULT | PASS | %d damage summary checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d damage summary checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _new_battle(run_id: String) -> Variant:
	var battle: Variant = battle_script.new()
	root.add_child(battle)
	battle.set_process(false)
	var config: Dictionary = BATTLE_CONFIG.duplicate(true)
	config["run_id"] = run_id
	battle.setup(config)
	_check(bool(battle.content_valid), "Battle.new carga la configuración real sin instanciar Main")
	if not bool(battle.content_valid):
		battle.queue_free()
		return null
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	return battle


func _test_ignored_damage_paths(battle: Variant) -> void:
	var damage_before: float = float(battle.core_damage)
	battle.rings[0] = 5.0
	var wall_hit: Dictionary = _spawn_impact(battle, "runner", 0, 100.0)
	battle._enemy_impact(wall_hit)
	_check(is_zero_approx(float(battle.core_damage) - damage_before), "el daño al muro no entra al resumen del núcleo")
	_check(is_zero_approx(float(battle.rings[0])), "el fixture confirma que el golpe sí consumió vida del muro")

	battle.rings[0] = 0.0
	battle.guardian_guard[0] = 100.0
	var guarded_hit: Dictionary = _spawn_impact(battle, "brute", 0)
	guarded_hit["blocked_by"] = 0
	battle._enemy_impact(guarded_hit)
	_check(is_equal_approx(float(battle.guardian_guard[0]), 62.0), "el golpe bloqueado reduce la guardia del Paladín")
	_check(is_zero_approx(float(battle.core_damage) - damage_before), "el golpe absorbido por guardia no se atribuye al árbol")

	var missed_hit: Dictionary = _spawn_impact(battle, "sprout", 0, 53.0)
	battle._enemy_impact(missed_hit)
	_check(is_zero_approx(float(battle.core_damage) - damage_before), "un golpe que pierde contacto no suma daño")

	battle.run_progression_enabled = true
	battle.run_barrier_hp = 6.0
	battle.run_barrier_remaining = 5.0
	var absorbed_hit: Dictionary = _spawn_impact(battle, "runner", 0)
	battle._enemy_impact(absorbed_hit)
	var absorbed_event: Dictionary = _last_event(battle, "tree_hit")
	_check(is_zero_approx(float(absorbed_event.get("damage", -1.0))), "el evento registra cero daño al núcleo tras absorber la barrera completa")
	_check(str(absorbed_event.get("kind", "")) == "runner" and str(absorbed_event.get("name", "")) == "Corredor", "tree_hit conserva kind y nombre resuelto para trazabilidad")
	var empty_summary: Dictionary = battle._defense_summary_snapshot()
	_check(float(empty_summary.get("total_core_damage", -1.0)) == 0.0 and (empty_summary.get("damage_sources", []) as Array).is_empty(), "muro, guardia, miss y barrera total dejan el ledger vacío")
	_check((empty_summary.get("last_tree_hit", {}) as Dictionary).is_empty(), "sin daño real no existe último golpe del árbol")
	battle.run_progression_enabled = false
	battle.run_barrier_hp = 0.0
	battle.run_barrier_remaining = 0.0


func _test_real_core_damage(battle: Variant) -> void:
	battle.rings.fill(0.0)
	battle.shields.fill(0.0)
	battle.core = battle.core_max
	for _index: int in range(3):
		battle._enemy_impact(_spawn_impact(battle, "sprout", 0))
	for _index: int in range(4):
		battle._enemy_impact(_spawn_impact(battle, "runner", 0))
	battle._enemy_impact(_spawn_impact(battle, "brute", 0))

	var tied_summary: Dictionary = battle._defense_summary_snapshot()
	var tied_sources: Array = tied_summary.get("damage_sources", [])
	_check(is_equal_approx(float(tied_summary.get("total_core_damage", 0.0)), 86.0), "el resumen acumula daño real de tres tipos enemigos")
	_check(tied_sources.size() == 3 and str(tied_sources[0].get("kind", "")) == "brute", "ordena por daño descendente")
	_check(tied_sources.size() == 3 and str(tied_sources[1].get("kind", "")) == "runner" and str(tied_sources[2].get("kind", "")) == "sprout", "desempata por kind en orden estable")
	_check(tied_sources.size() == 3 and float(tied_sources[1].get("damage", 0.0)) == 24.0 and float(tied_sources[2].get("damage", 0.0)) == 24.0, "el desempate conserva ambas fuentes con daño igual")
	_check(tied_sources.size() == 3 and int(tied_sources[0].get("hits", 0)) == 1 and str(tied_sources[0].get("name", "")) == "Demoledor", "cada fuente incluye nombre y cantidad real de golpes")

	var detached_summary: Dictionary = battle._defense_summary_snapshot()
	var detached_sources: Array = detached_summary.get("damage_sources", [])
	var detached_top: Dictionary = detached_sources[0]
	detached_top["damage"] = -999.0
	detached_sources[0] = detached_top
	detached_summary["damage_sources"] = detached_sources
	var summary_after_detached_mutation: Dictionary = battle._defense_summary_snapshot()
	_check(is_equal_approx(float((summary_after_detached_mutation.get("damage_sources", []) as Array)[0].get("damage", 0.0)), 38.0), "un snapshot de lectura no comparte diccionarios con el ledger")

	var core_before_heal: float = float(battle.core)
	var damage_before_heal: float = float(battle.core_damage)
	battle._apply_run_choice_event({"type": "fallback_selected", "effect": {"effect_id": "heal_percent_max", "amount_ratio": 0.1}})
	_check(float(battle.core) > core_before_heal and is_equal_approx(float(battle.core_damage), damage_before_heal), "la cura real restaura núcleo sin restar daño acumulado")

	battle.shields[0] = 1.0
	battle._enemy_impact(_spawn_impact(battle, "sprout", 0))
	battle.shields[0] = 0.0
	var warded_summary: Dictionary = battle._defense_summary_snapshot()
	var warded_sources: Array = warded_summary.get("damage_sources", [])
	var sprout_source: Dictionary = _source_by_kind(warded_sources, "sprout")
	_check(is_equal_approx(float(sprout_source.get("damage", 0.0)), 26.0) and int(sprout_source.get("hits", 0)) == 4, "la mitigación de Amparo suma sólo los dos puntos que llegaron al núcleo")

	battle.core = 2.0
	battle.elapsed = 12.345
	var lethal_hit: Dictionary = _spawn_impact(battle, "shaman", 0)
	lethal_hit["attack_pattern_name"] = "Bramido de prueba"
	battle._enemy_impact(lethal_hit)
	var after_lethal: Dictionary = battle._defense_summary_snapshot()
	var sources_after_lethal: Array = after_lethal.get("damage_sources", [])
	var shaman_source: Dictionary = _source_by_kind(sources_after_lethal, "shaman")
	var last_hit: Dictionary = after_lethal.get("last_tree_hit", {})
	_check(is_zero_approx(float(battle.core)) and float(shaman_source.get("damage", 0.0)) == 2.0, "el overkill cuenta sólo los dos HP restantes del árbol")
	_check(str(last_hit.get("kind", "")) == "shaman" and str(last_hit.get("name", "")) == "Chamán" and float(last_hit.get("damage", 0.0)) == 2.0, "el último golpe conserva el tipo, nombre y daño efectivo")
	_check(is_equal_approx(float(last_hit.get("elapsed", -1.0)), 12.345) and str(last_hit.get("attack_pattern_name", "")) == "Bramido de prueba" and bool(last_hit.get("lethal", false)), "el último impacto registra tiempo, patrón y carácter letal")
	_check(str(sources_after_lethal[0].get("kind", "")) == "brute" and str(last_hit.get("kind", "")) != str(sources_after_lethal[0].get("kind", "")), "el último golpe no se presenta como fuente principal")
	_check(is_equal_approx(float(after_lethal.get("total_core_damage", 0.0)), float(battle.core_damage)), "el total del resumen coincide con core_damage aunque el árbol fue curado")

	var zero_after_death: Dictionary = _spawn_impact(battle, "brute", 0)
	battle._enemy_impact(zero_after_death)
	var after_zero: Dictionary = battle._defense_summary_snapshot()
	_check(is_equal_approx(float(after_zero.get("total_core_damage", 0.0)), float(after_lethal.get("total_core_damage", 0.0))), "un impacto posterior con cero HP no agrega daño solicitado")
	_check(bool(after_zero.get("last_tree_hit", {}).get("lethal", false)) and str(after_zero.get("last_tree_hit", {}).get("kind", "")) == "shaman", "un impacto sin daño no reemplaza el último golpe efectivo letal")


func _test_finish_snapshot_and_setup_reset(battle: Variant) -> void:
	var live_summary: Dictionary = battle._defense_summary_snapshot()
	var expected_total: float = float(live_summary.get("total_core_damage", 0.0))
	var expected_last: Dictionary = live_summary.get("last_tree_hit", {}).duplicate(true)
	battle.enemies.clear() # La presentación no debe necesitar el target al cerrar.
	emitted_results.clear()
	battle.battle_finished.connect(_capture_result)
	battle.debug_win()
	_check(emitted_results.size() == 1, "_finish emite un único resultado")
	if emitted_results.is_empty(): return
	var result: Dictionary = emitted_results[0]
	var summary: Dictionary = result.get("defense_summary", {})
	_check(int(summary.get("schema_version", 0)) == 1, "el resultado incluye defense_summary v1")
	_check(is_equal_approx(float(summary.get("total_core_damage", -1.0)), expected_total) and is_equal_approx(float(result.get("core_damage", -2.0)), expected_total), "el payload final conserva el total y coincide con core_damage")
	_check(summary.get("last_tree_hit", {}) == expected_last, "el cierre resuelve los nombres aunque los enemigos ya no estén vivos en la escena")
	_check(summary.keys().size() == 4 and summary.has("damage_sources") and summary.has("last_tree_hit"), "defense_summary respeta las cuatro claves del contrato")
	var finished_sources: Array = summary.get("damage_sources", [])
	var first_source: Dictionary = finished_sources[0]
	var first_source_keys: Array = first_source.keys()
	first_source_keys.sort()
	_check(first_source_keys == ["damage", "hits", "kind", "name"], "cada fuente contiene sólo las cuatro claves acordadas")
	var last_keys: Array = (summary.get("last_tree_hit", {}) as Dictionary).keys()
	last_keys.sort()
	_check(last_keys == ["attack_pattern_name", "damage", "elapsed", "kind", "lethal", "name"], "el último golpe contiene sólo las seis claves acordadas")
	_check(typeof(summary.get("total_core_damage")) == TYPE_FLOAT and typeof(first_source.get("damage")) == TYPE_FLOAT and typeof(first_source.get("hits")) == TYPE_INT and typeof(expected_last.get("lethal")) == TYPE_BOOL, "el contrato conserva los tipos de dato requeridos")

	battle.debug_lose()
	_check(emitted_results.size() == 1, "una llamada duplicada a _finish no vuelve a emitir ni a acumular")

	var result_sources: Array = summary.get("damage_sources", [])
	var result_top: Dictionary = result_sources[0]
	var original_top_damage: float = float(result_top.get("damage", 0.0))
	result_top["damage"] = -123.0
	result_sources[0] = result_top
	summary["damage_sources"] = result_sources
	var ledger_after_result_mutation: Dictionary = battle._defense_summary_snapshot()
	_check(is_equal_approx(float((ledger_after_result_mutation.get("damage_sources", []) as Array)[0].get("damage", 0.0)), original_top_damage), "mutar el resultado emitido no altera el ledger")

	battle.setup({"run_id": "iteration-19-re-setup", "defense_mode": "tree", "team": ["sentinel", "archer"], "seed": 77})
	var reset_summary: Dictionary = battle._defense_summary_snapshot()
	_check(bool(battle.content_valid) and float(reset_summary.get("total_core_damage", -1.0)) == 0.0 and (reset_summary.get("damage_sources", []) as Array).is_empty(), "setup reinicia el ledger para una defensa nueva")
	_check((reset_summary.get("last_tree_hit", {}) as Dictionary).is_empty(), "setup también limpia el último impacto")
	_check(is_equal_approx(float(summary.get("total_core_damage", -1.0)), expected_total) and summary.get("last_tree_hit", {}) == expected_last, "el resultado emitido permanece congelado tras reconfigurar Battle")
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	battle._enemy_impact(_spawn_impact(battle, "sprout", 0))
	var second_run_summary: Dictionary = battle._defense_summary_snapshot()
	_check(float(second_run_summary.get("total_core_damage", 0.0)) == 8.0 and (second_run_summary.get("damage_sources", []) as Array).size() == 1, "la segunda defensa agrega desde cero")
	var fallback_hit: Dictionary = _spawn_impact(battle, "runner", 0)
	fallback_hit["kind"] = "unknown_iteration19"
	battle._enemy_impact(fallback_hit)
	var fallback_summary: Dictionary = battle._defense_summary_snapshot()
	_check(str(_source_by_kind(fallback_summary.get("damage_sources", []), "unknown_iteration19").get("name", "")) == "Enemigo", "una definición sin nombre usa el fallback Enemigo")
	battle.enemies.clear()


func _test_abort_has_no_result_reward(battle: Variant) -> void:
	var record: Dictionary = battle.abort_battle()
	var record_summary: Dictionary = record.get("summary", {})
	_check(str(record_summary.get("outcome", "")) == "abandoned", "abortar conserva el resultado de combate abandonado")
	_check(not record.has("reward") and not record.has("drops_earned") and (record_summary.get("chapter_rewards", []) as Array).is_empty(), "abortar no emite un premio ni cierra un resultado recompensable")
	_check(emitted_results.size() == 1, "abortar no emite battle_finished")


func _spawn_impact(battle: Variant, kind: String, side: int, distance: float = 38.0) -> Dictionary:
	battle._spawn_enemy(kind == "brute", kind, side, -1, "iteration-19-impact")
	var enemy: Dictionary = battle.enemies.back()
	enemy["sector"] = side
	enemy["distance"] = distance
	enemy["attack_pattern_name"] = ""
	return enemy


func _source_by_kind(sources: Array, kind: String) -> Dictionary:
	for source: Variant in sources:
		if source is Dictionary and str(source.get("kind", "")) == kind:
			return source
	return {}


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	for index: int in range(battle.combat_events.size() - 1, -1, -1):
		var event: Dictionary = battle.combat_events[index]
		if str(event.get("type", "")) == event_type:
			return event
	return {}


func _capture_result(result: Dictionary) -> void:
	emitted_results.append(result)
