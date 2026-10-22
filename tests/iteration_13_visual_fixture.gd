extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const Battle = preload("res://scripts/battle.gd")

var fixture_count: int = 4
var viewport_size: Vector2i = Vector2i(393, 844)
var output_path: String = ""

func _initialize() -> void:
	call_deferred("_run")

func _option(name: String, fallback: String) -> String:
	var prefix: String = "--%s=" % name
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return fallback

func _run() -> void:
	fixture_count = clampi(int(_option("count", "4")), 2, 6)
	var dimensions: PackedStringArray = _option("size", "393x844").split("x")
	if dimensions.size() == 2:
		viewport_size = Vector2i(maxi(1, int(dimensions[0])), maxi(1, int(dimensions[1])))
	output_path = _option("output", "evidence/iteracion-13/fixture-n%d-%dx%d.png" % [fixture_count, viewport_size.x, viewport_size.y])
	if not output_path.is_absolute_path():
		output_path = ProjectSettings.globalize_path("res://" + output_path)

	var window: Window = get_root()
	window.size = viewport_size
	var render_viewport: SubViewport = SubViewport.new()
	render_viewport.size = viewport_size
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(render_viewport)
	await process_frame
	await process_frame

	var app: Variant = MAIN_SCENE.instantiate()
	render_viewport.add_child(app)
	await process_frame
	await process_frame
	if not is_instance_valid(app) or app.content == null:
		push_error("El shell principal no quedó listo para el fixture visual.")
		quit(1)
		return

	var roster: Array[Dictionary] = _fixture_roster(fixture_count)
	var team: Array = []
	for entry: Dictionary in roster:
		team.append(str(entry["definition_id"]))
	var profile_id: String = "mobile-fixture-pending" if fixture_count == 4 else "desktop-fixture-pending"
	var battle: Variant = Battle.new()
	app.add_child(battle)
	await process_frame
	battle.setup({
		"run_id": "visual-fixture-n%d" % fixture_count,
		"scenario_file": "res://data/scenarios/iteration_13.json",
		"team": team,
		"seed": 42,
		"defense_mode": "tree",
		"deployment_mode": "assigned_posts",
		"assigned_movement_enabled": true,
		"guardian_capacity": fixture_count,
		"eligible_guardian_count": fixture_count,
		"runtime_profile_id": profile_id,
		"laboratory_fixture": true,
		"roster": roster
	})
	if not battle.content_valid:
		push_error("Battle rechazó el fixture N=%d: %s" % [fixture_count, "; ".join(battle.content_errors)])
		quit(1)
		return
	battle.start_battle()
	# Add a real enemy to make the field status/rendering observable, then freeze the simulation for capture.
	battle._spawn_enemy(false, "brute", 1, 1)
	var enemy: Dictionary = battle.enemies[-1]
	enemy["distance"] = 215.0
	var enemy_two: Dictionary = {}
	if fixture_count >= 6:
		battle._spawn_enemy(false, "sprout", 3, 1)
		enemy_two = battle.enemies[-1]
		enemy_two["distance"] = 225.0
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
	app.remove_child(battle)

	app._clear_screen()
	app.global_header.hide()
	app.screen = "battle"
	app.deployment_mode = "assigned_posts"
	app.training_deployment_mode = "assigned_posts"
	app.defense_mode = "tree"
	app.runtime_profile_id = profile_id
	app.guardian_capacity = fixture_count
	app.selected_team = team.duplicate()
	app.selected_roster = roster.duplicate(true)
	app.selected_slot = 0
	app.paused = false
	app.loot_pause_active = false
	app.reduced_motion = true
	app._build_battle_ui(battle)
	await process_frame
	await process_frame
	await process_frame
	battle.set_process(false)
	battle.set_physics_process(false)
	app._on_status(battle.get_status())
	await process_frame
	await RenderingServer.frame_post_draw

	var image: Image = render_viewport.get_texture().get_image()
	if image.is_empty():
		push_error("La ventana devolvió una imagen vacía para el fixture visual.")
		quit(1)
		return
	var save_error: Error = image.save_png(output_path)
	if save_error != OK:
		push_error("No se pudo guardar %s (error %d)." % [output_path, save_error])
		quit(1)
		return

	var button_targets: Array[Dictionary] = []
	var button_rows: Array[float] = []
	var buttons_inside_viewport: bool = true
	var all_buttons_visible: bool = true
	for button: Button in app.roster_signature_buttons:
		var rect: Rect2 = button.get_global_rect()
		var row_center: float = snappedf(rect.get_center().y, 1.0)
		if not button_rows.any(func(existing: float) -> bool: return absf(existing - row_center) <= 1.0):
			button_rows.append(row_center)
		var inside_viewport: bool = rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= viewport_size.x and rect.end.y <= viewport_size.y
		buttons_inside_viewport = buttons_inside_viewport and inside_viewport
		all_buttons_visible = all_buttons_visible and button.is_visible_in_tree()
		button_targets.append({
			"id": button.name,
			"x": snappedf(rect.position.x, 0.1),
			"y": snappedf(rect.position.y, 0.1),
			"width": snappedf(rect.size.x, 0.1),
			"height": snappedf(rect.size.y, 0.1),
			"meets_44px": rect.size.x >= 44.0 and rect.size.y >= 44.0,
			"visible_in_tree": button.is_visible_in_tree(),
			"inside_viewport": inside_viewport
		})
	var scroll_info: Dictionary = {}
	var signature_scroll: ScrollContainer
	if not app.roster_signature_buttons.is_empty():
		var ancestor: Node = app.roster_signature_buttons[0].get_parent()
		while ancestor != null:
			if ancestor is ScrollContainer:
				signature_scroll = ancestor as ScrollContainer
				break
			ancestor = ancestor.get_parent()
	if signature_scroll != null:
		var rect: Rect2 = signature_scroll.get_global_rect()
		scroll_info = {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y, "horizontal_value": signature_scroll.scroll_horizontal, "horizontal_max": signature_scroll.get_h_scroll_bar().max_value}
	var emergency_target: Dictionary = {}
	if is_instance_valid(app.emergency_button):
		var emergency_rect: Rect2 = app.emergency_button.get_global_rect()
		emergency_target = {
			"text": app.emergency_button.text,
			"x": snappedf(emergency_rect.position.x, 0.1),
			"y": snappedf(emergency_rect.position.y, 0.1),
			"width": snappedf(emergency_rect.size.x, 0.1),
			"height": snappedf(emergency_rect.size.y, 0.1),
			"meets_44px": emergency_rect.size.x >= 44.0 and emergency_rect.size.y >= 44.0,
			"visible_in_tree": app.emergency_button.is_visible_in_tree(),
			"inside_viewport": emergency_rect.position.x >= 0.0 and emergency_rect.position.y >= 0.0 and emergency_rect.end.x <= viewport_size.x and emergency_rect.end.y <= viewport_size.y
		}
	var report: Dictionary = {
		"fixture_source": "test-only: tests/iteration_13_visual_fixture.gd",
		"fixture_count": fixture_count,
		"laboratory_fixture": true,
		"scenario_id": battle.get_status().get("scenario_id", ""),
		"runtime_profile_id": profile_id,
		"deployment_mode": battle.deployment_mode,
		"content_valid": battle.content_valid,
		"content_version": battle.content_version,
		"requested_viewport": [viewport_size.x, viewport_size.y],
		"captured_image": [image.get_width(), image.get_height()],
		"guardian_status_count": battle.get_status().get("guardians", []).size(),
		"enemy_status_count": battle.get_status().get("enemies", -1),
		"portrait_signature_targets": button_targets,
		"layout_checks": {
			"signature_button_count": button_targets.size(),
			"signature_row_count": button_rows.size(),
			"signature_row_centers_y": button_rows,
			"all_targets_meet_44px": button_targets.all(func(target: Dictionary) -> bool: return bool(target["meets_44px"])),
			"all_buttons_visible_in_tree": all_buttons_visible,
			"all_buttons_inside_viewport": buttons_inside_viewport
		},
		"emergency_target": emergency_target,
		"scroll_viewport": scroll_info,
		"capture_path": output_path
	}
	var report_path: String = output_path.get_basename() + ".json"
	if signature_scroll != null and signature_scroll.get_h_scroll_bar().max_value > 0.0:
		signature_scroll.scroll_horizontal = int(signature_scroll.get_h_scroll_bar().max_value)
		await process_frame
		await RenderingServer.frame_post_draw
		var end_image: Image = render_viewport.get_texture().get_image()
		var end_path: String = output_path.get_basename() + "-scroll-end.png"
		end_image.save_png(end_path)
		report["scroll_end_capture"] = end_path
		report["scroll_end_value"] = signature_scroll.scroll_horizontal
	var report_file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "\t"))
		report_file.close()
	print("VISUAL_FIXTURE | " + JSON.stringify(report))
	quit(0)

func _fixture_roster(count: int) -> Array[Dictionary]:
	var definitions: Array[String] = ["archer", "mage", "sentinel"]
	var posts: Array[String] = ["north", "east", "south", "west"]
	var roster: Array[Dictionary] = []
	for index: int in range(count):
		var definition_id: String = definitions[index % definitions.size()]
		roster.append({
			"roster_instance_id": "visual:n%d:g%02d" % [count, index + 1],
			"definition_id": definition_id,
			"post_id": posts[index % posts.size()]
		})
	return roster
