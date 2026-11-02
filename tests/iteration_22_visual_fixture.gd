extends SceneTree
## Fixture visual de iteración 22. Usa Main real con un perfil temporal aislado
## y puebla el inventario con variedad del catálogo Momoi para revisar densidad.
## No forma parte del producto ni acredita aceptación humana.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

var viewport_size: Vector2i = Vector2i(393, 844)
var tag: String = "22"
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


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _run() -> void:
	var dimensions: PackedStringArray = _option("size", "393x844").split("x")
	if dimensions.size() == 2:
		viewport_size = Vector2i(maxi(1, int(dimensions[0])), maxi(1, int(dimensions[1])))
	tag = _option("tag", "%dx%d" % [viewport_size.x, viewport_size.y])
	output_dir = _option("output", "evidence/iteracion-22/visual")
	if not output_dir.is_absolute_path():
		output_dir = ProjectSettings.globalize_path("res://" + output_dir)
	DirAccess.make_dir_recursive_absolute(output_dir)

	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		push_error("El fixture exige un APPDATA temporal.")
		quit(2)
		return

	get_root().size = viewport_size
	var render_viewport: SubViewport = SubViewport.new()
	render_viewport.size = viewport_size
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(render_viewport)
	await _frames(2)

	var app: Variant = MAIN_SCENE.instantiate()
	render_viewport.add_child(app)
	await _frames(8)
	if not is_instance_valid(app):
		push_error("El shell principal no se instanció.")
		quit(1)
		return
	app.audio.set_muted(true)

	report["fixture_source"] = "test-only: tests/iteration_22_visual_fixture.gd"
	report["requested_viewport"] = [viewport_size.x, viewport_size.y]
	report["tag"] = tag
	_seed_inventory(app)
	if _option("gems", "") == "populated":
		var award: Dictionary = app.expedition.award_run_result("fixture22-gem-grant", {"won": false, "completed_waves": 1, "sanctuary_id": "glade"})
		report["test_only_gem_award"] = bool(award.get("accepted", false))
		if not bool(award.get("accepted", false)):
			problems.append("no se pudo acreditar el fixture de gemas")
	await _frames(3)

	var page: String = _option("hub-page", "armory")
	var mode: String = _option("armory-mode", "equipment")
	if mode in ["equipment", "gems", "forge"]:
		app.set_meta("refuge_armory_mode", mode)
	var filter_mode: String = _option("armory-filter", "")
	if not filter_mode.is_empty():
		app.set_meta("refuge_armory_filter", filter_mode)
	var sort_mode: String = _option("armory-sort", "")
	if not sort_mode.is_empty():
		app.set_meta("refuge_armory_sort", sort_mode)
	var slot_mode: String = _option("armory-slot", "")
	if slot_mode in ["weapon", "bond"]:
		app.set_meta("refuge_item_slot_archer", slot_mode)
	if _option("market", "") == "open":
		app.set_meta("refuge_market_open", true)
	if _option("junk", "") == "preview":
		app.set_meta("refuge_junk_preview", app.expedition.preview_junk_sale())
		app.set_meta("refuge_junk_tx", "fixture-junk-preview")
	app.call("_open_hub_page", page)
	await _frames(8)
	report["hub_page"] = str(app.get("hub_page"))
	report["armory_mode"] = mode

	if page == "armory" and mode == "equipment":
		_inspect_armory(app)
	if _option("scroll", "") == "bottom":
		var scroller: ScrollContainer = _first_scroll(app)
		if scroller != null:
			scroller.scroll_vertical = int(scroller.get_v_scroll_bar().max_value)
			await _frames(4)

	await _capture(render_viewport, _option("label", "hub"))
	_finish_fixture()


func _seed_inventory(app: Variant) -> void:
	if not is_instance_valid(app.get("expedition")):
		return
	var catalog: Dictionary = app.expedition.item_catalog
	var definitions: Array = catalog.get("definitions", [])
	if definitions.is_empty():
		return
	var inventory: RefCounted = ItemInventoryScript.new(catalog, app.expedition.data.get("items", {}))
	var entries: Array = []
	var index: int = 0
	for definition_value: Variant in definitions:
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		var definition_id: String = str(definition.get("id", ""))
		if definition_id.is_empty():
			continue
		var rank: int = 1 + (index % 2)
		entries.append({"definition_id": definition_id, "rank": rank, "affixes": []})
		if index % 3 == 0:
			entries.append({"definition_id": definition_id, "rank": rank, "affixes": []})
		index += 1
	var grant: Dictionary = inventory.call("add_loot", "opencode22-visual-%d" % Time.get_ticks_usec(), {"run_id": "opencode22-visual", "items": entries})
	if not bool(grant.get("accepted", false)):
		problems.append("no se pudo poblar el inventario temporal")
		return
	var next: Dictionary = app.expedition.data.duplicate(true)
	next["items"] = inventory.call("export_state")
	app.expedition.call("_commit", next)
	# Equipa una pieza real de cada ranura para que la cabecera muestre la build.
	var state: Dictionary = inventory.call("export_state")
	for instance_value: Variant in state.get("inventory", []):
		if not instance_value is Dictionary:
			continue
		var instance: Dictionary = instance_value
		var definition: Dictionary = inventory.call("get_definition", str(instance.get("definition_id", "")))
		if not "archer" in definition.get("compatible_heroes", []):
			continue
		var slot_id: String = str(definition.get("slot", "weapon"))
		if app.expedition.equipped_instance_id("archer", slot_id).is_empty():
			app.expedition.equip_item("archer", slot_id, str(instance.get("instance_id", "")), "fixture-equip-%s-%d" % [slot_id, Time.get_ticks_usec()])


func _inspect_armory(app: Variant) -> void:
	var grid: GridContainer = app.find_child("ArmoryGrid", true, false) as GridContainer
	if grid == null:
		problems.append("no se encontró ArmoryGrid")
		return
	report["armory_cards_total"] = grid.get_child_count()
	report["armory_grid_columns"] = grid.columns
	report["armory_visible_rows"] = _visible_armory_rows(app, grid)
	var panel: Control = app.find_child("RefugeInformationPanel", true, false) as Control
	if panel != null:
		report["panel_rect"] = [panel.get_global_rect().position.x, panel.get_global_rect().position.y, panel.get_global_rect().size.x, panel.get_global_rect().size.y]
		for control_name: String in ["RefugeArmoryHeroPrev", "RefugeArmoryHeroNext", "RefugeArmorySlot_weapon", "RefugeArmorySlot_bond"]:
			var control: Control = app.find_child(control_name, true, false) as Control
			if control != null:
				var rect: Rect2 = control.get_global_rect()
				report[control_name] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
				if not Rect2(Vector2.ZERO, Vector2(viewport_size)).encloses(rect):
					problems.append("%s sale de pantalla" % control_name)
				if rect.size.x < 28.0 or rect.size.y < 40.0:
					problems.append("%s demasiado pequeño" % control_name)
		var dock: Control = app.find_child("RefugeSquadDock", true, false) as Control
		if dock != null and panel != null:
			var panel_rect: Rect2 = panel.get_global_rect()
			var dock_rect: Rect2 = dock.get_global_rect()
			if panel_rect.intersects(dock_rect):
				problems.append("panel de contenido se solapa con el dock")
	var card: Control = null
	if grid.get_child_count() > 0:
		card = grid.get_child(0) as Control
	if card != null:
		report["armory_card_size"] = [card.get_global_rect().size.x, card.get_global_rect().size.y]
		var art_size: float = 0.0
		for node: Node in card.get_children():
			if node is TextureRect:
				art_size = maxf(art_size, (node as TextureRect).get_global_rect().size.x)
		report["armory_art_size"] = art_size
		if art_size < 60.0:
			problems.append("ilustración de objeto menor de 60 px")
	for control_name: String in ["RefugeNav_tree", "RefugeNav_armory", "RefugeDefender"]:
		var control: Control = app.find_child(control_name, true, false) as Control
		if control != null:
			var rect: Rect2 = control.get_global_rect()
			if rect.size.x < 44.0 or rect.size.y < 44.0:
				problems.append("%s menor de 44 px" % control_name)
			if not Rect2(Vector2.ZERO, Vector2(viewport_size)).encloses(rect):
				problems.append("%s fuera de pantalla" % control_name)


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
		var top: float = maxf(card_rect.position.y, scroll_rect.position.y)
		var bottom: float = minf(card_rect.end.y, visible_bottom)
		if card_rect.size.y > 0.0 and bottom - top >= card_rect.size.y * 0.9:
			visible_rows[index / grid.columns] = true
	return visible_rows.size()


func _first_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child: Node in node.get_children():
		var found: ScrollContainer = _first_scroll(child)
		if found != null:
			return found
	return null


var _capture_paths: Array[String] = []


func _capture(render_viewport: SubViewport, label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = render_viewport.get_texture().get_image()
	if image == null or image.is_empty():
		problems.append("captura vacía: %s" % label)
		return
	var path: String = output_dir.path_join("%s-%s.png" % [label, tag])
	var error: Error = image.save_png(path)
	if error != OK:
		problems.append("no se pudo guardar %s (error %d)" % [label, error])
		return
	_capture_paths.append(path)
	report["captured_sizes"] = {label: [image.get_width(), image.get_height()]}


func _finish_fixture() -> void:
	report["problems"] = problems
	report["captures"] = _capture_paths
	var report_path: String = output_dir.path_join("visual-%s.json" % tag)
	var file: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
		file.close()
	print("VISUAL22 | " + JSON.stringify(report))
	quit(0 if problems.is_empty() else 1)
