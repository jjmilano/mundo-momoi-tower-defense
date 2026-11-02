extends SceneTree

const MainApp = preload("res://scripts/main.gd")
const RunHUD = preload("res://scripts/run_hud.gd")


class FakeBattle extends RefCounted:
	var status: Dictionary = {}
	var paused := false
	var reduced_motion := false
	var controlled_guardian := ""
	var last_ability: Array[String] = []
	var emergency_calls := 0

	func get_status() -> Dictionary:
		var copy := status.duplicate(true)
		copy["paused"] = paused
		return copy

	func set_paused(value: bool) -> void:
		paused = value

	func set_controlled_guardian(instance_id: String) -> void:
		controlled_guardian = instance_id

	func set_selected_guardian(instance_id: String) -> bool:
		controlled_guardian = instance_id
		return true

	func cast_instance_ability(instance_id: String, ability_id: String) -> void:
		last_ability = [instance_id, ability_id]

	func cast_tree_emergency() -> void:
		emergency_calls += 1

	func set_reduced_motion(value: bool) -> void:
		reduced_motion = value


class FakeAudio extends RefCounted:
	var muted := false

	func set_muted(value: bool) -> void:
		muted = value

	func play_cue(_cue: String) -> void:
		pass


class FakeViewportAdapter extends Node:
	func safe_insets() -> Vector4i:
		return Vector4i(8, 24, 8, 16)


var checks := 0
var failures: Array[String] = []
var host: Control
var stage: Control
var main: Node
var hud: Control
var fake_battle: FakeBattle
var units: Dictionary = {}
var roster: Array[Dictionary] = [
	{"roster_instance_id": "ui_archer", "definition_id": "archer"},
	{"roster_instance_id": "ui_mage", "definition_id": "mage"},
	{"roster_instance_id": "ui_sentinel", "definition_id": "sentinel"}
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


func _run() -> void:
	print("=== Iteración 16 · integración visual de HUD ===")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	_check(parsed is Dictionary, "carga las definiciones reales de guardianes para el HUD")
	if not parsed is Dictionary:
		quit(1)
		return
	units = parsed
	_build_fixture()
	await process_frame
	await process_frame
	_test_run_hud_signals_and_pause()
	await _test_responsive_layouts()
	main.queue_free()
	host.queue_free()
	await process_frame
	if failures.is_empty():
		print("RESULT | PASS | %d focused checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure in failures:
			print(" - " + failure)
		quit(1)


func _build_fixture() -> void:
	host = Control.new()
	host.name = "HUDIntegrationFixture"
	host.position = Vector2.ZERO
	host.size = Vector2(1440.0, 900.0)
	root.add_child(host)
	stage = Control.new()
	stage.name = "DefenderStageFixture"
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(stage)

	main = Control.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(main)
	main.set_script(MainApp)
	main.set("screen", "battle")
	main.set("run_id", "ui-hud-test")
	main.set("selected_roster", roster.duplicate(true))
	main.set("selected_team", ["archer", "mage", "sentinel"])
	main.set("run_hud_selected_instance_id", "ui_archer")
	main.set("unit_info", units)
	var content := VBoxContainer.new()
	main.set("content", content)
	main.add_child(content)
	var adapter := FakeViewportAdapter.new()
	main.set("viewport_adapter", adapter)
	main.add_child(adapter)
	main.set("audio", FakeAudio.new())
	fake_battle = FakeBattle.new()
	fake_battle.status = _status_fixture()
	main.set("battle", fake_battle)

	main.call("_install_run_progression_ui", stage)
	main.call("_sync_run_selected_guardian")
	hud = main.get("run_hud") as Control
	main.call("_on_status", fake_battle.get_status())


func _status_fixture() -> Dictionary:
	return {
		"running": true,
		"paused": false,
		"awaiting_choice": false,
		"finished": false,
		"core": 0.84,
		"wave_index": 1,
		"wave_total": 3,
		"ritual_remaining": 120.0,
		"run_level": 1,
		"xp_current": 0,
		"xp_to_next": 100,
		"tree_emergency_ready": true,
		"roster_instances": roster.duplicate(true),
		"ability_cooldowns": {}
	}


func _test_run_hud_signals_and_pause() -> void:
	_check(is_instance_valid(hud), "main instancia el RunHUD para el flujo Defender")
	_check(not is_instance_valid(main.get("pause_button")), "Defender no instala el botón de pausa legado")
	_check(fake_battle.controlled_guardian == "ui_archer", "el guardián inicial del HUD sincroniza el control de combate")
	_check(float(hud.get("_hint_timer")) > 0.0 and bool(hud.get("_manual_enabled")), "el HUD activa la ayuda breve de apuntado al comenzar")

	var mage_chip := hud.find_child("Guardian_ui_mage", true, false) as Control
	if mage_chip != null:
		var portrait_point := mage_chip.get_global_rect().get_center()
		var portrait_press := InputEventMouseButton.new()
		portrait_press.button_index = MOUSE_BUTTON_LEFT
		portrait_press.pressed = true
		portrait_press.position = portrait_point
		var portrait_release := InputEventMouseButton.new()
		portrait_release.button_index = MOUSE_BUTTON_LEFT
		portrait_release.pressed = false
		portrait_release.position = portrait_point
		mage_chip.emit_signal("gui_input", portrait_press)
		mage_chip.emit_signal("gui_input", portrait_release)
	_check(str(main.get("run_hud_selected_instance_id")) == "ui_mage" and fake_battle.controlled_guardian == "ui_mage", "seleccionar un retrato actualiza main y Battle por ID estable")

	var controls: Array = hud.get("_ability_controls")
	_check(controls.size() == 2, "el HUD muestra sólo los dos poderes del guardián enfocado")
	if not controls.is_empty():
		var ability_control := controls[0] as Control
		var point := ability_control.get_global_rect().get_center()
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = point
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		release.position = point
		ability_control.emit_signal("gui_input", press)
		ability_control.emit_signal("gui_input", release)
		_check(fake_battle.last_ability.size() == 2 and fake_battle.last_ability[0] == "ui_mage" and fake_battle.last_ability[1] == "ability:mage:roots", "el toque de poder llega a Battle con instancia y habilidad correctas")
		var previous_request := fake_battle.last_ability.duplicate()
		fake_battle.status["ability_cooldowns"] = {"ui_mage": {"ability:mage:roots": {"cooldown_remaining": 5.0, "cooldown_max": 16.0, "ready": false}}}
		main.call("_on_status", fake_battle.get_status())
		ability_control.emit_signal("gui_input", press)
		ability_control.emit_signal("gui_input", release)
		_check(fake_battle.last_ability == previous_request, "un poder en recarga no se vuelve a enviar a Battle")
		fake_battle.status["ability_cooldowns"] = {}
		main.call("_on_status", fake_battle.get_status())

	var next_guardian := InputEventKey.new()
	next_guardian.keycode = KEY_E
	next_guardian.pressed = true
	hud.call("_unhandled_key_input", next_guardian)
	_check(str(main.get("run_hud_selected_instance_id")) == "ui_sentinel" and fake_battle.controlled_guardian == "ui_sentinel", "Q/E cambia el héroe activo y mantiene sincronizado Battle")

	var emergency := hud.get("_emergency_button") as Button
	if emergency != null:
		emergency.emit_signal("pressed")
	_check(fake_battle.emergency_calls == 1, "el control separado de emergencia llega una vez a Battle")
	var pause := hud.get("_pause_button") as Button
	_check(pause != null and pause.custom_minimum_size.x >= 48.0 and pause.custom_minimum_size.y >= 48.0, "la pausa mantiene un control táctil mínimo de 48 px")
	if pause != null:
		pause.emit_signal("pressed")
	_check(bool(main.get("paused")) and fake_battle.paused and (main.get("run_pause_overlay") as Control).visible, "el único control visible de pausa abre el overlay y congela Battle")
	_check(_find_button_by_text(main.get("run_pause_overlay") as Node, "Seguir defendiendo") != null, "el overlay permite reanudar la defensa")
	_check(_find_button_by_text(main.get("run_pause_overlay") as Node, "Cómo jugar") != null and _find_button_by_text(main.get("run_pause_overlay") as Node, "Abandonar defensa") != null, "la pausa reúne ayuda y abandono en el mismo menú")
	var build_button := _find_button_by_text(main.get("run_pause_overlay") as Node, "Ver mejoras de esta defensa")
	_check(build_button != null, "la pausa permite consultar la build")
	if build_button != null:
		build_button.emit_signal("pressed")
		_check((main.get("run_pause_build_panel") as Control).visible, "la lista de mejoras se despliega sin reanudar combate")
		build_button.emit_signal("pressed")
		_check(not (main.get("run_pause_build_panel") as Control).visible, "la lista de mejoras se puede cerrar")
	var sound_button := _find_button_by_prefix(main.get("run_pause_overlay") as Node, "Sonido:")
	if sound_button != null:
		sound_button.emit_signal("pressed")
	_check(bool(main.get("muted")) and str(sound_button.text) == "Sonido: no", "la opción de sonido refleja el estado actualizado")
	var motion_button := _find_button_by_prefix(main.get("run_pause_overlay") as Node, "Movimiento:")
	if motion_button != null:
		motion_button.emit_signal("pressed")
	_check(bool(main.get("reduced_motion")) and fake_battle.reduced_motion, "la opción de movimiento reducido se aplica al combate")
	var resume_button := _find_button_by_text(main.get("run_pause_overlay") as Node, "Seguir defendiendo")
	if resume_button != null:
		resume_button.emit_signal("pressed")
	_check(not bool(main.get("paused")) and not fake_battle.paused and not (main.get("run_pause_overlay") as Control).visible, "reanudar oculta el panel y vuelve a habilitar Battle")

	fake_battle.status["awaiting_choice"] = true
	main.call("_on_status", fake_battle.get_status())
	_check(pause != null and pause.disabled, "no se puede abrir la pausa mientras hay una mejora pendiente")
	fake_battle.status["awaiting_choice"] = false


func _test_responsive_layouts() -> void:
	var insets := Vector4i(8, 24, 8, 16)
	hud.call("set_safe_insets", insets)
	var fixtures: Array[Dictionary] = [
		{"size": Vector2(320.0, 568.0), "height": 70.0, "layout": "vertical"},
		{"size": Vector2(393.0, 844.0), "height": 70.0, "layout": "vertical"},
		{"size": Vector2(844.0, 393.0), "height": 64.0, "layout": "landscape"},
		{"size": Vector2(1440.0, 900.0), "height": 82.0, "layout": "desktop"}
	]
	for fixture in fixtures:
		host.size = fixture["size"]
		hud.call("_layout_for_size")
		await process_frame
		await process_frame
		var expected_layout := str(fixture["layout"])
		var expected_height := float(fixture["height"])
		var panel := hud.get("_bottom_panel") as Control
		var panel_rect := panel.get_global_rect()
		var host_rect := host.get_global_rect()
		_check(is_equal_approx(float(panel.custom_minimum_size.y), expected_height), "%s usa la altura de HUD acordada" % expected_layout)
		_check(panel_rect.position.x >= host_rect.position.x - 1.0 and panel_rect.end.x <= host_rect.end.x + 1.0, "%s mantiene el grupo inferior dentro del viewport" % expected_layout)
		_check(panel_rect.position.y >= host_rect.position.y - 1.0 and panel_rect.end.y <= host_rect.end.y + 1.0, "%s respeta el área inferior segura" % expected_layout)
		var emergency := hud.get("_emergency_button") as Button
		_check(emergency != null and emergency.custom_minimum_size.x >= 48.0 and emergency.custom_minimum_size.y >= 48.0, "%s mantiene el área táctil de emergencia" % expected_layout)
		var controls: Array = hud.get("_ability_controls")
		for control: Control in controls:
			_check(control.custom_minimum_size.x >= 48.0 and control.custom_minimum_size.y >= 48.0, "%s mantiene cada poder en tamaño táctil" % expected_layout)
		_check(is_equal_approx(float(panel.offset_bottom), -(8.0 + float(insets.w))), "%s incorpora el safe inset inferior" % expected_layout)


func _find_button_by_text(node: Node, value: String) -> Button:
	if node == null:
		return null
	if node is Button and str((node as Button).text) == value:
		return node as Button
	for child in node.get_children():
		var match := _find_button_by_text(child, value)
		if match != null:
			return match
	return null


func _find_button_by_prefix(node: Node, value: String) -> Button:
	if node == null:
		return null
	if node is Button and str((node as Button).text).begins_with(value):
		return node as Button
	for child in node.get_children():
		var match := _find_button_by_prefix(child, value)
		if match != null:
			return match
	return null
