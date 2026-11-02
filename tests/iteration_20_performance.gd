extends SceneTree
## Medición nativa de la ruta Defender con Main, ArenaCamera, BattleView y RunHUD.
## No usar --headless: el resultado depende del render y la ventana reales de esta PC.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SIZES: Array[Vector2i] = [Vector2i(1440, 900), Vector2i(393, 844)]
const ENEMY_COUNTS: Array[int] = [18, 25, 40, 60]
const WARMUP_FRAMES: int = 60
const SAMPLES: int = 240

var rows: Array[Dictionary] = []
var problems: Array[String] = []
var output_dir: String = ""
var appdata_isolated: bool = false
var user_data_isolated: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	output_dir = _output_directory()
	DirAccess.make_dir_recursive_absolute(output_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	# APPDATA debe cambiarse en el proceso padre antes de iniciar Godot. Este
	# control se ejecuta antes de instanciar Main, que inicializa los perfiles.
	# Se acepta el marcador absoluto MOMOI_TEST_APPDATA o, por compatibilidad con
	# la línea base 19, el directorio appdata-native cuando no hay marcador.
	var appdata: String = OS.get_environment("APPDATA")
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	var expected_appdata: String = ProjectSettings.globalize_path("res://evidence/iteracion-20/appdata-native")
	if not marker.is_empty() and marker.is_absolute_path():
		expected_appdata = marker.simplify_path()
	appdata_isolated = _normalized_path(appdata) == _normalized_path(expected_appdata)
	user_data_isolated = OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(expected_appdata.replace("\\", "/").to_lower() + "/")
	if OS.get_name() == "Windows" and not appdata_isolated:
		problems.append("APPDATA no apunta al perfil aislado esperado: %s" % appdata)
	if not appdata.is_empty() and not user_data_isolated:
		problems.append("user:// no resuelve dentro del APPDATA aislado: %s" % OS.get_user_data_dir())
	if not OS.get_cmdline_user_args().has("--capture") or not OS.get_cmdline_user_args().has("--capture-hold"):
		problems.append("La ejecución requiere --capture y --capture-hold para no usar el perfil normal.")
	if DisplayServer.get_name() == "headless":
		problems.append("DisplayServer es headless; esta prueba requiere render nativo.")
	if not problems.is_empty():
		_finish()
		return

	for size: Vector2i in SIZES:
		for count: int in ENEMY_COUNTS:
			var row: Dictionary = await _measure(size, count)
			if row.is_empty():
				problems.append("No se pudo medir %dx%d con %d enemigos." % [size.x, size.y, count])
			else:
				rows.append(row)

	_finish()


func _measure(size: Vector2i, enemy_count: int) -> Dictionary:
	DisplayServer.window_set_size(size)
	get_root().size = size
	await _frames(3)

	var app: Control = MAIN_SCENE.instantiate() as Control
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(app)
	await _frames(8)
	app.call("start_run")
	await _frames(8)

	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle) or not bool(battle.get("content_valid")):
		push_error("Main no inició la defensa real: %s" % str(app.get("screen")))
		app.queue_free()
		await _frames(2)
		return {}
	if str(app.get("screen")) != "battle" or not is_instance_valid(app.get("run_hud")):
		push_error("La ruta Defender no montó su HUD real.")
		app.queue_free()
		await _frames(2)
		return {}

	# Se desactiva el calendario normal para aislar una densidad repetible. Los
	# actores siguen siendo enemigos creados por Battle y se actualizan/dibujan.
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	for index: int in range(enemy_count):
		var sector: int = index % 4
		var lane: int = int(index / 4)
		var lane_count: int = ceili(float(enemy_count) / 4.0)
		var lane_offset: float = (float(lane) - float(lane_count - 1) * 0.5) * 0.045
		battle._spawn_enemy(false, "sprout", sector, -1)
		var enemy: Dictionary = battle.enemies[-1]
		enemy["angle"] = -PI / 2.0 + float(sector) * TAU / 4.0 + lane_offset
		enemy["distance"] = 120.0 + float(index % 8) * 22.0

	var target: Dictionary = battle.enemies[0]
	battle.set_manual_aim(battle._enemy_position(target), true)
	battle._emit_status()
	await _frames(WARMUP_FRAMES)
	await RenderingServer.frame_post_draw

	var wall_samples: Array[float] = []
	var draw_calls_max: int = 0
	var live_enemies_min: int = enemy_count
	var effects_max: int = 0
	var projectiles_max: int = 0
	var tree_attacks_start: int = int(battle.tree_basic_attacks)
	var tree_hits_start: int = int(battle.tree_basic_shots_hit)
	var abilities_start: int = int(battle.abilities_used)
	var ability_counts_start: Dictionary = (battle.ability_use_counts as Dictionary).duplicate(true)
	var requested_ability: String = ""
	var abilities_accepted: Array[String] = []
	var previous_usec: int = Time.get_ticks_usec()
	for sample_index: int in range(SAMPLES):
		# Al menos un pulso del círculo y una habilidad auténticos durante la
		# ventana medida; el resto corre por la cadencia de producción.
		if sample_index == 0:
			var roster: Array = battle.get("roster_instances")
			if not roster.is_empty():
				var first_guardian: Dictionary = roster[0]
				requested_ability = "%s|%s" % [str(first_guardian.get("roster_instance_id", "")), str(first_guardian.get("signature_ability_id", ""))]
				app.call("_request_run_ability", str(first_guardian.get("roster_instance_id", "")), str(first_guardian.get("signature_ability_id", "")))
				abilities_accepted = _accepted_abilities(battle, ability_counts_start)
		if sample_index == 30:
			var focus_target: Dictionary = {}
			for enemy: Dictionary in battle.enemies:
				if float(enemy.get("hp", 0.0)) > 0.0:
					focus_target = enemy
					break
			if not focus_target.is_empty():
				battle.set_manual_aim(battle._enemy_position(focus_target), true)
				battle._tree_basic_attack()

		await RenderingServer.frame_post_draw
		var now_usec: int = Time.get_ticks_usec()
		wall_samples.append(float(now_usec - previous_usec) / 1000.0)
		previous_usec = now_usec
		draw_calls_max = maxi(draw_calls_max, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		effects_max = maxi(effects_max, (battle.effects as Array).size())
		var active_projectiles: int = 0
		var alive: int = 0
		for effect: Dictionary in battle.effects:
			if bool(effect.get("manual_projectile", false)) or str(effect.get("kind", "")) in ["arrow", "magic", "skill"]:
				active_projectiles += 1
		projectiles_max = maxi(projectiles_max, active_projectiles)
		for enemy: Dictionary in battle.enemies:
			if float(enemy.get("hp", 0.0)) > 0.0:
				alive += 1
		live_enemies_min = mini(live_enemies_min, alive)

	# Las capturas se toman fuera de la ventana medida; corresponden a la ventana
	# raíz del juego, no a un SubViewport de fixture.
	if enemy_count in [18, 60]:
		var live_target: Dictionary = {}
		for enemy: Dictionary in battle.enemies:
			if float(enemy.get("hp", 0.0)) > 0.0:
				live_target = enemy
				break
		if not live_target.is_empty():
			battle.set_manual_aim(battle._enemy_position(live_target), true)
			battle._tree_basic_attack()
			await _frames(2)
			await RenderingServer.frame_post_draw
			var screenshot: Image = get_root().get_texture().get_image()
			if screenshot.is_empty():
				problems.append("La ventana nativa no produjo captura %dx%d/%d." % [size.x, size.y, enemy_count])
			else:
				var screenshot_path: String = output_dir.path_join("fixture-carga-%dx%d-%d-enemigos.png" % [size.x, size.y, enemy_count])
				var save_error: Error = screenshot.save_png(screenshot_path)
				if save_error != OK:
					problems.append("No se guardó %s (Error %d)." % [screenshot_path, save_error])

	var row: Dictionary = {
		"window": [size.x, size.y],
		"viewport": [int(get_root().size.x), int(get_root().size.y)],
		"enemies_requested": enemy_count,
		"enemies_alive_min": live_enemies_min,
		"wall_p50_ms": _percentile(wall_samples, 0.50),
		"wall_p95_ms": _percentile(wall_samples, 0.95),
		"wall_max_ms": _percentile(wall_samples, 1.0),
		"draw_calls_max": draw_calls_max,
		"active_effects_max": effects_max,
		"projectile_effects_max": projectiles_max,
		"tree_basic_attacks_window": int(battle.tree_basic_attacks) - tree_attacks_start,
		"tree_basic_hits_window": int(battle.tree_basic_shots_hit) - tree_hits_start,
		"abilities_requested": requested_ability,
		"abilities_accepted": abilities_accepted.duplicate(),
		"abilities_used_window": int(battle.abilities_used) - abilities_start,
		"hud_mounted": is_instance_valid(app.get("run_hud")),
		"sample_count": wall_samples.size()
	}
	app.queue_free()
	await _frames(3)
	return row


func _finish() -> void:
	var report: Dictionary = {
		"date_local": Time.get_datetime_string_from_system(),
		"machine": {
			"os": OS.get_name(),
			"os_version": OS.get_version(),
			"processor": OS.get_processor_name(),
			"processor_count": OS.get_processor_count(),
			"video_adapter": RenderingServer.get_video_adapter_name(),
			"godot": Engine.get_version_info().get("string", ""),
			"rendering_method": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")),
			"display_server": DisplayServer.get_name(),
			"window_mode": "windowed" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED else "other",
			"vsync": "disabled",
			"max_fps": Engine.max_fps,
			"appdata_isolated": appdata_isolated,
			"user_data_isolated": user_data_isolated,
			"user_data_scope": OS.get_environment("APPDATA").replace("\\", "/")
		},
		"scope": "Main real + ArenaCamera + BattleView + RunHUD; ventana nativa en esta PC; no navegador, teléfono ni prueba de diversión",
		"method": "240 intervalos wall-clock entre RenderingServer.frame_post_draw tras 60 frames de calentamiento; VSync desactivado; ejecución gráfica nativa. El pulso forzado usa _tree_basic_attack (círculo real) y la habilidad se pide por la ruta de Main; se registra lo aceptado.",
		"fixture": "solo Brotes agrupados para aislar densidad; posiciones repartidas en cuatro frentes; actores, círculo del árbol, proyectiles y HUD de la ruta real; la densidad agrupada no reproduce la composición/ritmo normal de una oleada",
		"problems": problems,
		"rows": rows
	}
	var file: FileAccess = FileAccess.open(output_dir.path_join("frame-time.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	else:
		push_error("No se pudo escribir frame-time.json.")
		problems.append("No se pudo escribir frame-time.json.")
	print("ITERATION_20_FRAME_TIME | " + JSON.stringify(report))
	quit(1 if not problems.is_empty() or rows.size() != SIZES.size() * ENEMY_COUNTS.size() else 0)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _output_directory() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--output-dir="):
			continue
		var requested: String = argument.trim_prefix("--output-dir=").strip_edges().trim_prefix("\"").trim_suffix("\"")
		if requested.begins_with("res://"):
			return ProjectSettings.globalize_path(requested)
		if requested.is_absolute_path():
			return requested.simplify_path()
		return ProjectSettings.globalize_path("res://" + requested.trim_prefix("/"))
	return ProjectSettings.globalize_path("res://evidence/iteracion-20")


func _accepted_abilities(battle: Variant, before: Dictionary) -> Array[String]:
	var accepted: Array[String] = []
	var current: Dictionary = battle.get("ability_use_counts") as Dictionary
	for key: Variant in current.keys():
		var key_text: String = str(key)
		if int(current.get(key_text, 0)) > int(before.get(key_text, 0)):
			accepted.append(key_text)
	accepted.sort()
	return accepted


func _percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var index: int = clampi(int(round(float(sorted.size() - 1) * fraction)), 0, sorted.size() - 1)
	return snappedf(sorted[index], 0.01)


func _normalized_path(path: String) -> String:
	return path.replace("/", "\\").trim_suffix("\\").to_lower()
