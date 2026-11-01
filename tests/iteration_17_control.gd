extends SceneTree
## G01 del plan 17: ayuda por acciones aprendidas, pulsación larga de retrato,
## pérdida de foco y estabilidad de geometría/recargas al cambiar de guardián.

const RunHUD = preload("res://scripts/run_hud.gd")
const Battle = preload("res://scripts/battle.gd")
const MainApp = preload("res://scripts/main.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")

var checks: int = 0
var failures: Array[String] = []
var units: Dictionary = {}
var roster: Array[Dictionary] = [
	{"roster_instance_id": "g01_archer", "definition_id": "archer"},
	{"roster_instance_id": "g01_mage", "definition_id": "mage"},
	{"roster_instance_id": "g01_sentinel", "definition_id": "sentinel"}
]


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _status(aim_valid: bool, selected_id: String) -> Dictionary:
	return {
		"wave_index": 1,
		"wave_total": 3,
		"ritual_remaining": 120.0,
		"run_level": 1,
		"xp_current": 0,
		"xp_to_next": 100,
		"tree_emergency_ready": true,
		"tree_emergency_charges": 1,
		"manual_aim_valid": aim_valid,
		"roster_instances": roster.duplicate(true),
		"selected_instance_id": selected_id,
		"ability_cooldowns": {}
	}


func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	_check(parsed is Dictionary, "carga las definiciones reales de guardianes")
	if not parsed is Dictionary:
		quit(1)
		return
	units = parsed
	var host := Control.new()
	host.size = Vector2(393, 844)
	root.add_child(host)
	var hud: Control = RunHUD.new()
	host.add_child(hud)
	hud.configure(roster, units)
	hud.set_manual_tree_control(true)
	await process_frame
	await process_frame
	_test_learned_hints(hud)
	_test_portrait_long_press(hud)
	_test_focus_out(hud)
	await _test_hud_cycles()
	_test_battle_geometry()
	_test_three_guardian_config()
	host.free()
	await process_frame
	if failures.is_empty():
		print("RESULT | PASS | %d control checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_learned_hints(hud: Control) -> void:
	hud.update_state(_status(false, "g01_archer"))
	_check(int(hud.get("_hint_stage")) == 0 and float(hud.get("_hint_timer")) > 0.0, "la primera pista pide apuntar")
	hud.update_state(_status(true, "g01_archer"))
	_check(bool(hud.get("_learned_aim")) and int(hud.get("_hint_stage")) == 1, "el primer apuntado aprende y pasa a la pista de cambio")
	_check(float(hud.get("_hint_timer")) > 0.0, "la pista de cambio se muestra una vez")
	hud.update_state(_status(true, "g01_mage"))
	_check(bool(hud.get("_learned_switch")) and int(hud.get("_hint_stage")) == 2, "el primer cambio aprende y cierra la ayuda")
	_check(not (hud.get("_manual_hint_panel") as Control).visible, "la ayuda se oculta tras aprender ambas acciones")
	hud.set_manual_tree_control(true)
	_check(int(hud.get("_hint_stage")) == 2 and float(hud.get("_hint_timer")) <= 0.0, "reabrir la defensa no repite el tutorial aprendido")


func _test_portrait_long_press(hud: Control) -> void:
	hud.update_state(_status(true, "g01_archer"))
	var chip := hud.find_child("Guardian_g01_mage", true, false) as Control
	_check(chip != null, "el retrato del guardián de reserva existe")
	if chip == null:
		return
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = chip.get_global_rect().get_center()
	hud.call("_on_portrait_gui_input", press, chip, "g01_mage")
	_check(is_instance_valid(hud.get("_pressed_portrait")), "la pulsación del retrato queda registrada")
	hud.call("_process", 0.6)
	_check(bool(hud.get("_portrait_long_press_shown")), "mantener pulsado abre la ficha breve")
	_check(str(hud.get("_selected_instance_id")) == "g01_archer", "la pulsación larga no cambia de guardián")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = chip.get_global_rect().get_center()
	hud.call("_on_portrait_gui_input", release, chip, "g01_mage")
	_check(str(hud.get("_selected_instance_id")) == "g01_archer", "soltar tras la pulsación larga tampoco selecciona")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = chip.get_global_rect().get_center()
	hud.call("_on_portrait_gui_input", tap, chip, "g01_mage")
	var tap_release := InputEventMouseButton.new()
	tap_release.button_index = MOUSE_BUTTON_LEFT
	tap_release.pressed = false
	tap_release.position = chip.get_global_rect().get_center()
	hud.call("_on_portrait_gui_input", tap_release, chip, "g01_mage")
	_check(str(hud.get("_selected_instance_id")) == "g01_mage", "un toque corto sí cambia de guardián")


func _test_focus_out(hud: Control) -> void:
	var chip := hud.find_child("Guardian_g01_sentinel", true, false) as Control
	if chip == null:
		return
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = chip.get_global_rect().get_center()
	hud.call("_on_portrait_gui_input", press, chip, "g01_sentinel")
	_check(is_instance_valid(hud.get("_pressed_portrait")), "hay un gesto de retrato en curso")
	hud.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(not is_instance_valid(hud.get("_pressed_portrait")), "perder el foco cancela el gesto de retrato")


func _test_hud_cycles() -> void:
	for cycle: int in range(3):
		var host := Control.new()
		host.size = Vector2(393, 844) if cycle % 2 == 0 else Vector2(844, 393)
		root.add_child(host)
		var hud: Control = RunHUD.new()
		host.add_child(hud)
		hud.configure(roster, units)
		hud.set_manual_tree_control(true)
		await process_frame
		hud.size = Vector2(844, 393) if cycle % 2 == 0 else Vector2(393, 844)
		hud.call("_layout_for_size")
		await process_frame
		var separator: Variant = hud.get("_portrait_separator")
		_check(is_instance_valid(separator) and separator.get_parent() != null, "el separador del HUD sigue en el árbol en el ciclo %d" % (cycle + 1))
		host.free()


func _test_battle_geometry() -> void:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": "g01-geometry",
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": roster.duplicate(true)
	})
	_check(bool(battle.content_valid), "el escenario de combate carga para la prueba de geometría")
	battle.start_battle()
	var origins: Array[Vector2] = []
	for slot: int in range(3):
		origins.append(battle._manual_attack_origin(slot))
	battle.attack_timers[1] = 0.37
	var first_switch: bool = battle.set_controlled_guardian("g01_mage")
	var origins_after: Array[Vector2] = []
	for slot: int in range(3):
		origins_after.append(battle._manual_attack_origin(slot))
	_check(first_switch and origins == origins_after, "cambiar de guardián no mueve el origen de ataque")
	_check(is_equal_approx(float(battle.attack_timers[1]), 0.37), "cambiar de guardián conserva la recarga de reserva")
	battle.set_manual_aim(battle.CENTER + Vector2(60, 0), true)
	_check(bool(battle.manual_firing), "apuntar dentro de alcance arma el disparo")
	battle.set_paused(true)
	_check(not bool(battle.manual_firing), "la pausa desarma el disparo")
	battle.set_paused(false)
	_check(not bool(battle.manual_firing), "reanudar no rearma el disparo sin input nuevo")
	battle.set_manual_aim(battle.CENTER + Vector2(2000, 0), true)
	var preview: Dictionary = battle.get_manual_aim_preview()
	_check(not bool(preview.get("in_range", true)), "apuntar lejos queda fuera de alcance")
	var effects_before: int = battle.effects.size()
	battle._update_basic_attacks(0.5)
	_check(battle.effects.size() == effects_before, "fuera de alcance no se crea un ataque")
	battle.free()


func _test_three_guardian_config() -> void:
	# Regresión del bloqueo que impedía iniciar Defender con tres guardianes.
	var path: String = "user://iteration_17_control_%d.json" % Time.get_ticks_usec()
	var expedition: Variant = ExpeditionStore.new(path)
	var run_roster: Array[Dictionary] = [
		{"roster_instance_id": "g01:archer", "definition_id": "archer"},
		{"roster_instance_id": "g01:mage", "definition_id": "mage"},
		{"roster_instance_id": "g01:sentinel", "definition_id": "sentinel"}
	]
	var app: Variant = MainApp.new()
	app.run_id = "g01-three-guardians"
	app.run_seed = 42
	app.selected_team = ["archer", "mage", "sentinel"]
	app.selected_roster = run_roster
	app.expedition = expedition
	app.run_item_snapshot = expedition.build_run_snapshot(run_roster)
	var config: Dictionary = app._battle_config_for_run()
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.setup(config)
	_check(bool(battle.content_valid), "una plantilla de tres guardianes inicia la defensa: " + str(battle.content_errors))
	_check(int(battle.guardian_capacity) == 3, "la capacidad de tres guardianes llega a Battle")
	battle.free()
	app.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".bak"))
