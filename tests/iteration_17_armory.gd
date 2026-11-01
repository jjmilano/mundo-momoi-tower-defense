extends SceneTree
## G07 del plan 17: armería con grid, filtro, orden determinista y operaciones
## reales sobre un inventario de 100 piezas. No usa perfiles reales.

const MainApp = preload("res://scripts/main.gd")
const RefugeUI = preload("res://scripts/refuge_ui.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")
const PatternPreview = preload("res://scripts/pattern_preview.gd")

var checks: int = 0
var failures: Array[String] = []
var fixture_dir: String = ""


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
	fixture_dir = "user://iteration_17_armory_grid_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_dir))
	_test_grid_and_operations()
	_test_columns()
	_test_pattern_preview()
	_remove_fixture_files()
	if failures.is_empty():
		print("RESULT | PASS | %d armory-grid checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_grid_and_operations() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("armory.json"))
	var model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var items: Array = []
	for index: int in range(100):
		items.append({"definition_id": "senda_bond_all", "rank": 1, "affixes": []})
	var loot: Dictionary = model.call("add_loot", "bulk-grid", {"run_id": "bulk-grid-run", "items": items})
	_check(bool(loot.get("accepted", false)), "el inventario acepta 100 piezas de fixture")
	var next: Dictionary = store.data.duplicate(true)
	next["items"] = model.call("export_state")
	_check(bool(store.call("_commit", next)), "el inventario de 100 piezas se guarda")
	var app: Variant = MainApp.new()
	app.expedition = store
	app.unit_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	app.inspected_hero = "archer"
	app.selected_team = ["archer", "mage"]
	app.guardian_capacity = 2
	var armory_roster: Array[Dictionary] = [
		{"roster_instance_id": "armory:archer", "definition_id": "archer"},
		{"roster_instance_id": "armory:mage", "definition_id": "mage"}
	]
	app.selected_roster = armory_roster
	app.set_meta("refuge_item_slot_archer", "bond")
	app.set_meta("refuge_armory_filter", "hero")
	app.set_meta("refuge_armory_sort", "recent")
	var ui: RefCounted = RefugeUI.new()
	ui.set("_app", app)
	var body: VBoxContainer = VBoxContainer.new()
	root.add_child(body)
	ui.set("_body", body)
	ui.call("_build_armory_page")
	_check(int(ui.call("_capacity")) == int(app.get_guardian_capacity()), "la capacidad mostrada viene del perfil, no de un número fijo")
	var grid: GridContainer = body.find_child("ArmoryGrid", true, false) as GridContainer
	_check(grid != null, "la armería construye un grid de piezas")
	if grid == null:
		body.queue_free()
		app.free()
		return
	_check(grid.get_child_count() >= 100, "el grid muestra las 100 piezas compatibles (%d)" % grid.get_child_count())
	_check(grid.columns == 2, "el grid usa dos columnas en el ancho de fixture")
	var compare_button: Button = _find_button(body, "Comparar")
	_check(compare_button != null, "la comparación se ofrece antes del grid")
	_check(compare_button != null and compare_button.custom_minimum_size.y >= 44.0, "el control de comparación conserva un blanco táctil de 44 px")
	_check(_buttons_below_min_height(body, 44.0) == 0, "todos los controles y piezas cumplen el mínimo de 44 px")
	_check(not _tree_contains_text(body, "Comparación"), "el detalle empieza plegado para dejar sitio al inventario")
	var first_recent: Button = grid.get_child(0) as Button
	_check(str(app.get_meta("refuge_item_candidate_archer_bond", "")) == "reward:bulk-grid:99", "el orden reciente empieza por la última pieza adquirida")

	app.set_meta("refuge_armory_inspector_expanded", true)
	_rebuild_armory(ui, body)
	grid = body.find_child("ArmoryGrid", true, false) as GridContainer
	var comparison_label: Node = _find_text_node(body, "Comparación")
	_check(comparison_label != null, "el inspector muestra comparación al abrirlo")
	_check(comparison_label != null and grid != null and comparison_label.get_index() < grid.get_index(), "el inspector queda antes del catálogo de 100 piezas")
	app.set_meta("refuge_armory_inspector_expanded", false)
	_rebuild_armory(ui, body)
	grid = body.find_child("ArmoryGrid", true, false) as GridContainer
	first_recent = grid.get_child(0) as Button

	app.set_meta("refuge_armory_sort", "compatible")
	_rebuild_armory(ui, body)
	grid = body.find_child("ArmoryGrid", true, false) as GridContainer
	first_recent = grid.get_child(0) as Button
	_check(first_recent != null and first_recent.name.contains("bulk-grid_0"), "el orden compatible desempata por ID de forma determinista")

	app.set_meta("refuge_item_slot_archer", "weapon")
	app.set_meta("refuge_armory_filter", "hero")
	_rebuild_armory(ui, body)
	var hero_grid: GridContainer = body.find_child("ArmoryGrid", true, false) as GridContainer
	var hero_count: int = hero_grid.get_child_count() if hero_grid != null else 0
	app.set_meta("refuge_armory_filter", "squad")
	_rebuild_armory(ui, body)
	var squad_grid: GridContainer = body.find_child("ArmoryGrid", true, false) as GridContainer
	var squad_count: int = squad_grid.get_child_count() if squad_grid != null else 0
	_check(squad_count > hero_count, "el filtro Escuadrón incorpora armas de otros guardianes (%d > %d)" % [squad_count, hero_count])
	var foreign_card: Button = null
	for child: Node in squad_grid.get_children():
		var card := child as Button
		if card != null and _tree_contains_text(card, "Otra clase"):
			foreign_card = card
	_check(foreign_card != null, "la pieza de otra clase se marca en el grid")
	if foreign_card != null:
		var mage_weapon_id: String = ""
		for entry_value: Variant in store.call("available_items", "mage", "weapon"):
			if entry_value is Dictionary:
				mage_weapon_id = str(entry_value.get("instance", {}).get("instance_id", ""))
				break
		app.set_meta("refuge_item_candidate_archer_weapon", mage_weapon_id)
		app.set_meta("refuge_armory_inspector_expanded", true)
		_rebuild_armory(ui, body)
		_check(_tree_contains_text(body, "no puede usar esta pieza"), "el inspector explica por qué no es compatible")

	app.set_meta("refuge_item_slot_archer", "bond")
	app.set_meta("refuge_armory_filter", "hero")
	app.set_meta("refuge_armory_sort", "recent")
	app.set_meta("refuge_armory_inspector_expanded", true)
	app.set_meta("refuge_item_candidate_archer_bond", "reward:bulk-grid:5")
	_rebuild_armory(ui, body)
	var equip: Dictionary = store.equip_item("archer", "bond", "reward:bulk-grid:5", "armory-grid-equip")
	_check(bool(equip.get("accepted", false)), "la pieza seleccionada se equipa")
	app.set_meta("refuge_armory_scroll", 123.0)
	_rebuild_armory(ui, body)
	_check(_tree_contains_text(body, "Ya equipado"), "el inspector refleja la pieza equipada")
	_check(float(app.get_meta("refuge_armory_scroll", -1.0)) == 123.0 and str(app.get_meta("refuge_item_candidate_archer_bond", "")) == "reward:bulk-grid:5", "el equipado conserva scroll y selección")
	var unequip: Dictionary = store.unequip_item("archer", "bond", "armory-grid-unequip")
	_check(bool(unequip.get("accepted", false)), "la pieza se retira")
	_rebuild_armory(ui, body)
	_check(not _tree_contains_text(body, "Ya equipado") and _tree_contains_text(body, "Equipar"), "el inspector vuelve a ofrecer equipar")
	_check(float(app.get_meta("refuge_armory_scroll", -1.0)) == 123.0 and str(app.get_meta("refuge_item_candidate_archer_bond", "")) == "reward:bulk-grid:5", "retirar conserva scroll y selección")

	app.set_meta("refuge_item_candidate_archer_bond", "reward:bulk-grid:1")
	_rebuild_armory(ui, body)
	var light_before: int = int(store.data.get("light", 0))
	var sale: Dictionary = store.sell_item("reward:bulk-grid:1", "armory-grid-sale")
	_check(bool(sale.get("accepted", false)) and int(store.data.get("light", 0)) == light_before + 3, "vender conserva el coste y la transacción actuales")
	_rebuild_armory(ui, body)
	var selected_after: String = str(app.get_meta("refuge_item_candidate_archer_bond", ""))
	_check(selected_after != "reward:bulk-grid:1" and store.item_instance("reward:bulk-grid:1").is_empty(), "la selección cambia a una alternativa tras vender")
	_check(not selected_after.is_empty() and store.item_instance(selected_after).size() > 0, "la alternativa seleccionada sigue siendo válida")
	_check(float(app.get_meta("refuge_armory_scroll", -1.0)) == 123.0, "vender conserva la posición del scroll")
	var reloaded: Variant = ExpeditionStore.new(fixture_dir.path_join("armory.json"))
	_check(int(reloaded.data.get("light", 0)) == int(store.data.get("light", 0)) and reloaded.item_instance("reward:bulk-grid:1").is_empty(), "la venta persiste al recargar el inventario")

	grid = body.find_child("ArmoryGrid", true, false) as GridContainer
	var focus_card: Button = grid.get_child(0) as Button
	focus_card.grab_focus()
	_check(focus_card.has_focus() and focus_card.focus_mode == Control.FOCUS_ALL, "las tarjetas del grid son enfocables por teclado")
	_check(str(app.get_meta("refuge_armory_filter", "")) == "hero" and str(app.get_meta("refuge_armory_sort", "")) == "recent", "el filtro y el orden persisten entre reconstrucciones")
	body.queue_free()
	app.free()


func _rebuild_armory(ui: RefCounted, body: VBoxContainer) -> void:
	for child: Node in body.get_children():
		body.remove_child(child)
		child.free()
	ui.call("_build_armory_page")


func _test_columns() -> void:
	var ui: RefCounted = RefugeUI.new()
	_check(int(ui.call("_armory_columns_for_width", 234.0)) == 1, "320 px usa una columna")
	_check(int(ui.call("_armory_columns_for_width", 307.0)) == 2, "393 px usa dos columnas")
	_check(int(ui.call("_armory_columns_for_width", 506.0)) == 3, "1440 px usa tres columnas")
	_check(is_equal_approx(float(ui.call("_information_panel_width", 1440.0, "armory")), 560.0), "la armería ensancha su panel en escritorio")
	_check(is_equal_approx(float(ui.call("_information_panel_width", 1440.0, "team")), 368.0), "las demás páginas conservan su ancho")


func _test_pattern_preview() -> void:
	var units: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	_check(units is Dictionary, "carga las definiciones para la demostración")
	for hero_id: String in ["archer", "mage", "sentinel"]:
		var preview: Control = PatternPreview.new()
		preview.call("configure", units[hero_id], hero_id)
		var expected_kind: String = str(units[hero_id].get("attack_kind", "ranged"))
		var expected_range: float = float(units[hero_id].get("range", 0.0))
		var expected_splash: float = float(units[hero_id].get("splash", 0.0))
		_check(str(preview.get("attack_kind")) == expected_kind and is_equal_approx(float(preview.get("attack_range")), expected_range) and is_equal_approx(float(preview.get("splash_radius")), expected_splash), "la demostración de %s usa alcance y forma reales" % hero_id)
		preview.queue_free()


func _tree_contains_text(node: Node, needle: String) -> bool:
	if node is Button and str(node.text).contains(needle):
		return true
	if node is Label and str(node.text).contains(needle):
		return true
	for child: Node in node.get_children():
		if _tree_contains_text(child, needle):
			return true
	return false


func _find_button(node: Node, text_value: String) -> Button:
	if node is Button and str(node.text) == text_value:
		return node as Button
	for child: Node in node.get_children():
		var found: Button = _find_button(child, text_value)
		if found != null:
			return found
	return null


func _find_text_node(node: Node, needle: String) -> Node:
	if node is Label and str(node.text).contains(needle):
		return node
	for child: Node in node.get_children():
		var found: Node = _find_text_node(child, needle)
		if found != null:
			return found
	return null


func _buttons_below_min_height(node: Node, minimum_height: float) -> int:
	var total: int = 0
	if node is Button and (node as Button).custom_minimum_size.y < minimum_height:
		total += 1
	for child: Node in node.get_children():
		total += _buttons_below_min_height(child, minimum_height)
	return total


func _remove_fixture_files() -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return
	for file_name: String in DirAccess.get_files_at(fixture_dir):
		DirAccess.remove_absolute(absolute_dir.path_join(file_name))
	DirAccess.remove_absolute(absolute_dir)
