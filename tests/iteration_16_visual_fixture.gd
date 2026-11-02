extends SceneTree
## Fixture visual de iteración 16: recorre refugio, combate con apuntado manual,
## pausa, elección y resultado sobre la ruta Defender real y guarda capturas con
## nombre propio. No simula a una persona ni acredita diversión; sólo documenta
## composición y lectura del HUD en el tamaño pedido.
##
## Uso:
##   godot --path . --script tests/iteration_16_visual_fixture.gd -- \
##     --capture --capture-hold --size=393x844 --tag=mobile-393x844

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

var viewport_size: Vector2i = Vector2i(393, 844)
var tag: String = ""
var output_dir: String = ""
var report: Dictionary = {}
var problems: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _option(name: String, fallback: String) -> String:
	var prefix: String = "--%s=" % name
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return fallback


func _run() -> void:
	var dimensions: PackedStringArray = _option("size", "393x844").split("x")
	if dimensions.size() == 2:
		viewport_size = Vector2i(maxi(1, int(dimensions[0])), maxi(1, int(dimensions[1])))
	tag = _option("tag", "%dx%d" % [viewport_size.x, viewport_size.y])
	output_dir = _option("output", "evidence/iteracion-16/visual-20261031")
	if not output_dir.is_absolute_path():
		output_dir = ProjectSettings.globalize_path("res://" + output_dir)
	DirAccess.make_dir_recursive_absolute(output_dir)

	# Una captura con piezas masivas parte de un perfil de previsualización limpio
	# para que el recuento sea reproducible entre ejecuciones.
	var bulk_count: int = int(_option("armory-bulk", "0"))
	if bulk_count > 0:
		for preview_file: String in ["user://preview_expedition_profile.json", "user://preview_lab_profile.json"]:
			for candidate: String in [preview_file, preview_file + ".bak"]:
				if FileAccess.file_exists(candidate):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))

	get_root().size = viewport_size
	var render_viewport: SubViewport = SubViewport.new()
	render_viewport.size = viewport_size
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(render_viewport)
	await _frames(2)

	var app: Variant = MAIN_SCENE.instantiate()
	render_viewport.add_child(app)
	await _frames(6)
	if not is_instance_valid(app):
		push_error("El shell principal no se instanció.")
		quit(1)
		return

	report["fixture_source"] = "test-only: tests/iteration_16_visual_fixture.gd"
	report["requested_viewport"] = [viewport_size.x, viewport_size.y]
	report["tag"] = tag
	report["hub_page"] = str(app.get("hub_page"))
	if bulk_count > 0 and is_instance_valid(app.get("expedition")):
		var inventory: RefCounted = ItemInventoryScript.new(app.expedition.item_catalog, app.expedition.data.get("items", {}))
		var bulk_items: Array = []
		for index: int in range(bulk_count):
			bulk_items.append({"definition_id": "senda_bond_all", "rank": 1, "affixes": []})
		inventory.call("add_loot", "visual-bulk-%d" % Time.get_ticks_usec(), {"run_id": "visual-bulk", "items": bulk_items})
		var next: Dictionary = app.expedition.data.duplicate(true)
		next["items"] = inventory.call("export_state")
		app.expedition.call("_commit", next)
		app.set_meta("refuge_item_slot_archer", "bond")
	var inspector_option: String = _option("armory-inspector", "")
	if inspector_option == "expanded":
		app.set_meta("refuge_armory_inspector_expanded", true)
	var filter_option: String = _option("armory-filter", "")
	if not filter_option.is_empty():
		app.set_meta("refuge_armory_filter", filter_option)
	var sort_option: String = _option("armory-sort", "")
	if not sort_option.is_empty():
		app.set_meta("refuge_armory_sort", sort_option)
	var hub_page_option: String = _option("hub-page", "")
	var armory_mode_option: String = _option("armory-mode", "")
	if armory_mode_option in ["equipment", "gems", "forge"]:
		app.set_meta("refuge_armory_mode", armory_mode_option)
	if not hub_page_option.is_empty():
		app.call("_open_hub_page", hub_page_option)
		await _frames(4)
		report["hub_page"] = str(app.get("hub_page"))
	if str(report.get("hub_page", "")) == "armory":
		var grid: GridContainer = app.find_child("ArmoryGrid", true, false) as GridContainer
		if grid != null:
			report["armory_cards_total"] = grid.get_child_count()
			report["armory_grid_columns"] = grid.columns
			report["armory_visible_rows"] = _visible_armory_rows(app, grid)
		report["armory_inspector_expanded"] = bool(app.get_meta("refuge_armory_inspector_expanded", false))
	if _option("scroll", "") == "bottom":
		var scroller: ScrollContainer = _first_scroll(app)
		if scroller != null:
			scroller.scroll_vertical = int(scroller.get_v_scroll_bar().max_value)
			await _frames(3)

	await _capture(render_viewport, "hub")
	if OS.get_cmdline_user_args().has("--hub-only"):
		_finish_fixture()
		return

	# Plantilla opcional para reproducir la ocultación con 2/3 integrantes y otro orden.
	var team_option: String = _option("team", "")
	if not team_option.is_empty():
		var requested: Array = []
		for raw: String in team_option.split(","):
			if raw in ["archer", "mage", "sentinel"]:
				requested.append(raw)
		if requested.size() >= 2:
			app.selected_team = requested
			report["requested_team"] = requested

	app.start_run()
	await _frames(6)
	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle):
		push_error("No se inició la defensa para el fixture.")
		quit(1)
		return
	battle.set_process(false)
	battle.set_physics_process(false)
	report["scenario_id"] = str(battle.get("active_scenario_id"))
	report["roster"] = (battle.get("roster_instances") as Array).duplicate(true)
	report["controlled_guardian"] = str(battle.get("controlled_guardian_instance_id"))

	# Guardián activo opcional, para comparar el mismo puesto con otra clase.
	var controlled_option: String = _option("controlled", "")
	if not controlled_option.is_empty():
		for entry: Dictionary in (app.get("selected_roster") as Array):
			if str(entry.get("definition_id", "")) == controlled_option:
				app._on_run_guardian_selected(str(entry.get("roster_instance_id", "")))
				report["controlled_guardian"] = str(battle.get("controlled_guardian_instance_id"))
				break

	# Enemigos en tres frentes para que el campo y los indicadores tengan contenido real.
	_spawn_fixture_enemies(battle)
	# Apuntado hacia el frente este; la distancia se controla desde la línea de comandos.
	var aim_distance: float = float(_option("aim-distance", "190"))
	var aim_target: Vector2 = battle.CENTER + Vector2(aim_distance, 30.0 * signf(aim_distance))
	battle.set_manual_aim(aim_target, true)
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
	await _frames(4)
	await _capture(render_viewport, "battle")

	var preview: Dictionary = battle.get_manual_aim_preview()
	report["aim_preview"] = {
		"in_range": bool(preview.get("in_range", false)),
		"distance": snappedf(float(preview.get("distance", 0.0)), 0.1),
		"range": snappedf(float(preview.get("range", 0.0)), 0.1),
		"attack_kind": str(preview.get("attack_kind", "")),
		"splash_radius": snappedf(float(preview.get("splash_radius", 0.0)), 0.1)
	}

	app._toggle_pause()
	await _frames(3)
	await _capture(render_viewport, "pause")
	report["pause_visible"] = is_instance_valid(app.get("run_pause_overlay")) and bool(app.get("run_pause_overlay").visible)
	app._toggle_pause()
	await _frames(2)

	# Elección de mejora: subir XP hasta que la progresión abra una carta.
	var choice_opened: bool = false
	for attempt: int in range(24):
		if bool(battle.get("awaiting_choice")):
			choice_opened = true
			break
		var progression: Variant = battle.get("progression")
		if progression != null:
			progression.call("gain_xp", "fixture-%d" % attempt, 40)
		battle._sync_progression_pause()
		battle._emit_status()
		await _frames(2)
	if not choice_opened:
		choice_opened = bool(battle.get("awaiting_choice"))
	report["choice_opened"] = choice_opened
	if choice_opened:
		await _frames(3)
		await _capture(render_viewport, "choice")
		var choice_panel: Variant = app.get("run_choice_panel")
		report["choice_panel_visible"] = is_instance_valid(choice_panel) and bool(choice_panel.get("visible"))
		# Omitir sin rearmar el disparo: el fixture no debe provocar ataques al cerrar.
		battle.skip_run_choice(str(battle.get_status().get("current_choice", {}).get("choice_id", "")))
		await _frames(3)
		report["firing_after_choice"] = bool(battle.get("manual_firing"))
		if bool(battle.get("manual_firing")):
			problems.append("cerrar la elección dejó el disparo armado")

	# Resultado por victoria técnica del encuentro.
	battle.debug_win()
	await _frames(6)
	await _capture(render_viewport, "result")
	report["screen_after_result"] = str(app.get("screen"))
	report["result_saved"] = bool(app.get("last_result_saved"))
	report["reward_lines"] = (app.get("last_reward_lines") as Array).duplicate()
	var breakdown_button: Button = null
	for node: Node in app.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.text == "Ver desglose":
			breakdown_button = button
	if breakdown_button != null:
		breakdown_button.emit_signal("pressed")
		await _frames(2)
		report["breakdown_button_text"] = breakdown_button.text
		await _capture(render_viewport, "result-breakdown")

	# Regreso al refugio.
	app.show_hub()
	await _frames(4)
	await _capture(render_viewport, "hub-after-result")
	report["screen_after_hub"] = str(app.get("screen"))

	_finish_fixture()


var _capture_paths: Array[String] = []


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _first_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child: Node in node.get_children():
		var found: ScrollContainer = _first_scroll(child)
		if found != null:
			return found
	return null


func _visible_armory_rows(app: Node, grid: GridContainer) -> int:
	var scroller: ScrollContainer = _first_scroll(app)
	if scroller == null or grid.columns <= 0:
		return 0
	var scroll_rect: Rect2 = scroller.get_global_rect()
	var visible_bottom: float = scroll_rect.end.y
	for node: Node in app.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button != null and button.text == "Defender":
			visible_bottom = minf(visible_bottom, button.get_global_rect().position.y)
			break
	var visible_rows: Dictionary = {}
	for index: int in range(grid.get_child_count()):
		var card: Control = grid.get_child(index) as Control
		if card == null:
			continue
		var card_rect: Rect2 = card.get_global_rect()
		if card_rect.position.y >= scroll_rect.position.y and card_rect.end.y <= visible_bottom:
			visible_rows[index / grid.columns] = true
	return visible_rows.size()


func _finish_fixture() -> void:
	report["problems"] = problems
	report["captures"] = _capture_paths
	var report_path: String = output_dir.path_join("visual-%s.json" % tag)
	var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("VISUAL16 | " + JSON.stringify(report))
	quit(0)


func _capture(render_viewport: SubViewport, label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = render_viewport.get_texture().get_image()
	if image.is_empty():
		problems.append("captura vacía: %s" % label)
		return
	var path: String = output_dir.path_join("%s-%s.png" % [label, tag])
	var error: Error = image.save_png(path)
	if error != OK:
		problems.append("no se pudo guardar %s (error %d)" % [label, error])
		return
	_capture_paths.append(path)
	if not report.has("captured_sizes"):
		report["captured_sizes"] = {}
	report["captured_sizes"][label] = [image.get_width(), image.get_height()]


func _spawn_fixture_enemies(battle: Variant) -> void:
	# Amenazas visibles y separadas para comprobar retícula, barras y amenaza prioritaria.
	var setups: Array[Dictionary] = [
		{"kind": "sprout", "entry": 1, "distance": 150.0},
		{"kind": "runner", "entry": 2, "distance": 205.0},
		{"kind": "brute", "entry": 0, "distance": 120.0},
		{"kind": "sprout", "entry": 3, "distance": 175.0}
	]
	for setup: Dictionary in setups:
		battle._spawn_enemy(false, str(setup["kind"]), int(setup["entry"]), 1)
		if (battle.get("enemies") as Array).is_empty():
			continue
		var enemy: Dictionary = battle.enemies[-1]
		enemy["distance"] = float(setup["distance"])
		if str(setup["kind"]) == "brute":
			battle._begin_enemy_threat(enemy, "windup", 0.9)
