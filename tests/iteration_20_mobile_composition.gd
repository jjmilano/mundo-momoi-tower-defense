extends SceneTree
## Capturas y geometría portrait para Main/Defender UI20.
## Exige APPDATA temporal antes de instanciar la escena.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const OUTPUT_DIR: String = "res://evidence/iteracion-20/mobile-layout/after"
const CENTER: Vector2 = Vector2(450, 350)
const CRITICAL_RADIUS: float = 340.0
const AIM_POINT: Vector2 = Vector2(610, 310)

var checks: int = 0
var failures: Array[String] = []
var output_path: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_isolated_appdata():
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--capture") and not args.has("--capture-hold"):
		push_error("SEGURIDAD: --capture requiere --capture-hold para desactivar la captura automática de Main.")
		quit(2)
		return
	output_path = _output_directory(OS.get_cmdline_user_args())
	DirAccess.make_dir_recursive_absolute(output_path)
	var window_size: Vector2i = Vector2i(393, 844)
	DisplayServer.window_set_size(window_size)
	get_root().size = window_size
	await _frames(2)

	var app: Variant = MAIN_SCENE.instantiate()
	get_root().add_child(app)
	await _frames(8)
	if not is_instance_valid(app):
		_fail("Main se instancia tras validar el perfil temporal")
		await _finish()
		return
	app.audio.set_muted(true)
	app.call("start_run")
	await _frames(45)
	var battle: Variant = app.get("battle")
	_check(is_instance_valid(battle) and bool(battle.get("content_valid")), "Main inicia Defender con contenido válido")
	if not is_instance_valid(battle) or not bool(battle.get("content_valid")):
		app.queue_free()
		await _finish()
		return
	_check(str(battle.get("combat_profile_id")) == "tree_command_20", "la escena usa tree_command_20")
	_check(str(battle.get("active_scenario_id")) == "iteration_20_horde", "la prueba refleja la nueva horda UI20")
	# Avanza la simulación hasta el primer evento de la horda para capturar el HUD
	# sobre una arena poblada. No simula ni representa una partida humana.
	battle.call("step", 7.2)
	await _frames(140)

	var captures: Array[String] = []
	var enemy_counts_at_capture: Array[int] = []
	for target_size: Vector2i in [Vector2i(320, 568), Vector2i(393, 844), Vector2i(1440, 900)]:
		DisplayServer.window_set_size(target_size)
		get_root().size = target_size
		await _frames(16)
		battle = app.get("battle")
		var arena: Control = app.get("arena_camera") as Control
		var hud: Control = app.get("run_hud") as Control
		_check(is_instance_valid(arena) and is_instance_valid(hud), "Main conserva cámara y HUD a %dx%d" % [target_size.x, target_size.y])
		if not is_instance_valid(arena) or not is_instance_valid(hud):
			continue
		if target_size.y > target_size.x:
			_check(str(battle.get("combat_profile_id")) == "tree_command_20" and float(arena.get("zoom_ratio")) >= target_size.x / 720.0 - 0.002, "el portrait prioriza el área crítica a %dx%d" % [target_size.x, target_size.y])
			var critical_bounds: Rect2 = Rect2(Vector2.ZERO, arena.size).grow(-4.0)
			var portrait_roster: Array = battle.get("roster_instances")
			for slot: int in range(portrait_roster.size()):
				var anchor: Vector2 = battle.call("_slot_position", slot)
				var anchor_screen: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(anchor)
				_check(critical_bounds.has_point(anchor_screen), "el anclaje guardian %d queda visible a %dx%d" % [slot, target_size.x, target_size.y])
			for side_index: int in range(4):
				var angle: float = -PI * 0.5 + float(side_index) * PI * 0.5
				var critical_world_point: Vector2 = CENTER + Vector2.from_angle(angle) * CRITICAL_RADIUS
				var screen_point: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(critical_world_point)
				_check(critical_bounds.has_point(screen_point), "el frente %d y su margen quedan dentro del portrait %dx%d" % [side_index, target_size.x, target_size.y])
			var bottom_panel: Control = hud.get("_bottom_panel") as Control
			_check(is_instance_valid(bottom_panel) and bottom_panel.size.y <= 84.0, "el HUD portrait compacto no tapa área de arena (%.1f px)" % (bottom_panel.size.y if is_instance_valid(bottom_panel) else -1.0))
			var hint_panel: Control = hud.get("_manual_hint_panel") as Control
			_check(is_instance_valid(hint_panel) and hint_panel.size.y <= 46.0, "la ayuda portrait ocupa una franja breve de hasta dos líneas")
			var battle_view: Variant = battle.get("visual")
			var terrain_texture: Variant = battle_view.get("terrain_texture") if is_instance_valid(battle_view) else null
			_check(is_instance_valid(terrain_texture), "el fondo usa la textura real del santuario")
			var aim_screen_point: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(AIM_POINT)
			_send_mouse_motion(arena, aim_screen_point)
			battle.call("_emit_status")
			await _frames(3)
			var preview: Dictionary = battle.call("get_tree_aim_preview")
			_check(Vector2(preview.get("requested_position", Vector2.ZERO)).distance_to(AIM_POINT) < 0.1 and not bool(battle.get("manual_firing")), "la retícula conserva coordenadas de mundo y no dispara al mover el cursor")
			_check(str(preview.get("attack_kind", "")) == "focus_circle" and is_equal_approx(float(preview.get("radius", 0.0)), 45.0), "la retícula portrait usa el radio real del foco circular")
			_check(Vector2(preview.get("range_origin", Vector2.ZERO)).is_equal_approx(CENTER), "el alcance del foco se mide desde el centro del árbol")
			var aim_radius_edge: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(AIM_POINT + Vector2(45.0, 0.0))
			_check(absf(aim_radius_edge.distance_to(aim_screen_point) - 45.0 * float(arena.get("zoom_ratio"))) < 0.1, "el radio de 45 se conserva como círculo en pantalla portrait")
		var live_enemies: Array = battle.get("enemies")
		enemy_counts_at_capture.append(live_enemies.size())
		var capture_file: String = output_path.path_join("battle-main-%dx%d.png" % [target_size.x, target_size.y])
		if await _capture_window(capture_file):
			captures.append(capture_file.get_file())
			_check(true, "captura nativa a %dx%d" % [target_size.x, target_size.y])
		else:
			_check(false, "captura nativa a %dx%d" % [target_size.x, target_size.y])
	var minimum_live_enemies: int = 999999
	for enemy_count: int in enemy_counts_at_capture:
		minimum_live_enemies = mini(minimum_live_enemies, enemy_count)
	_check(not enemy_counts_at_capture.is_empty() and minimum_live_enemies >= 8, "las capturas muestran al menos ocho enemigos vivos del escenario")

	# Validación táctil a tamaño real tras el recorrido de capturas.
	DisplayServer.window_set_size(Vector2i(393, 844))
	get_root().size = Vector2i(393, 844)
	await _frames(16)
	battle = app.get("battle")
	var phone_arena: Control = app.get("arena_camera") as Control
	var phone_hud: Control = app.get("run_hud") as Control
	var roster: Array = battle.get("roster_instances")
	if is_instance_valid(phone_arena) and roster.size() > 1:
		var aim_before: Vector2 = battle.get("manual_aim_world_position")
		var firing_before: bool = bool(battle.get("manual_firing"))
		var target_id: String = str(roster[1].get("roster_instance_id", ""))
		var guardian_anchor: Vector2 = battle.call("_slot_position", 1)
		var tap_point: Vector2 = phone_arena.get_global_transform().affine_inverse() * battle.to_global(guardian_anchor)
		_send_mouse_button(phone_arena, tap_point, true)
		_send_mouse_button(phone_arena, tap_point, false)
		_check(str(battle.get_status().get("selected_guardian_instance_id", "")) == target_id, "el toque portrait selecciona el anclaje visible")
		_check(battle.get("manual_aim_world_position") == aim_before and bool(battle.get("manual_firing")) == firing_before, "el toque portrait conserva alcance, retícula y estado de disparo")
		_check(str(phone_hud.call("get_selected_instance_id")) == target_id, "la selección táctil sincroniza los poderes")
	else:
		_check(false, "Main conserva guardianes seleccionables al tamaño portrait real")

	var manifest: Dictionary = {
		"fixture": "Main/Defender UI20 con primer evento de horda; evidencia controlada, no partida humana",
		"appdata_isolated": true,
		"profile_id": str(battle.get("combat_profile_id")),
		"scenario_id": str(battle.get("active_scenario_id")),
		"critical_bounds_radius_world": CRITICAL_RADIUS,
		"capture_sizes": ["320x568", "393x844", "1440x900"],
		"live_enemies_at_capture": enemy_counts_at_capture,
		"captures": captures,
		"checks": checks,
		"failures": failures
	}
	var manifest_file: FileAccess = FileAccess.open(output_path.path_join("mobile-composition-manifest.json"), FileAccess.WRITE)
	if manifest_file != null:
		manifest_file.store_string(JSON.stringify(manifest, "\t"))
		manifest_file.close()
	else:
		_fail("se guarda el manifiesto de composición portrait")
	app.queue_free()
	await _finish()


func _require_isolated_appdata() -> bool:
	var expected: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	var actual: String = OS.get_environment("APPDATA").strip_edges()
	if expected.is_empty() or actual.is_empty() or not expected.is_absolute_path():
		push_error("SEGURIDAD: falta MOMOI_TEST_APPDATA absoluto; no se instanció Main.")
		quit(2)
		return false
	var expected_normalized: String = _normalize_path(expected)
	var actual_normalized: String = _normalize_path(actual)
	var user_data_normalized: String = _normalize_path(OS.get_user_data_dir())
	if expected_normalized != actual_normalized or not user_data_normalized.begins_with(expected_normalized + "/"):
		push_error("SEGURIDAD: APPDATA o user:// queda fuera del perfil UI20; no se instanció Main. APPDATA=%s user://=%s" % [actual, OS.get_user_data_dir()])
		quit(2)
		return false
	print("TEMP_PROFILE | " + OS.get_user_data_dir())
	return true


func _normalize_path(path: String) -> String:
	var normalized: String = path.replace("\\", "/").simplify_path().trim_suffix("/")
	return normalized.to_lower() if OS.get_name() == "Windows" else normalized


func _output_directory(args: PackedStringArray) -> String:
	var requested_path: String = ""
	for index: int in range(args.size()):
		var argument: String = str(args[index])
		if argument.begins_with("--output-dir="):
			requested_path = argument.trim_prefix("--output-dir=").strip_edges().trim_prefix("\"").trim_suffix("\"")
			break
		if argument == "--output-dir" and index + 1 < args.size():
			requested_path = str(args[index + 1]).strip_edges().trim_prefix("\"").trim_suffix("\"")
			break
	if requested_path.is_empty():
		return ProjectSettings.globalize_path(OUTPUT_DIR)
	if requested_path.begins_with("res://"):
		return ProjectSettings.globalize_path(requested_path)
	if requested_path.is_absolute_path():
		return requested_path.simplify_path()
	return ProjectSettings.globalize_path("res://" + requested_path.trim_prefix("/"))


func _send_mouse_button(arena: Control, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	arena.call("_gui_input", event)


func _send_mouse_motion(arena: Control, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	arena.call("_gui_input", event)


func _capture_window(path: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = get_root().get_texture().get_image()
	return not image.is_empty() and image.save_png(path) == OK


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	failures.append(label)
	push_error("FAIL | " + label)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _finish() -> void:
	await _frames(2)
	if failures.is_empty():
		print("RESULT | PASS | %d mobile composition checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d mobile composition checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)
