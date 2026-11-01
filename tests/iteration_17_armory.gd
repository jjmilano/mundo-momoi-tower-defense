extends SceneTree
## G07 del plan 17: armería navegable con 100 piezas, selección/equipado y
## demostración de patrón con los valores reales de las definiciones.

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
	fixture_dir = "user://iteration_17_armory_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_dir))
	_test_hundred_pieces()
	_test_pattern_preview()
	_remove_fixture_files()
	if failures.is_empty():
		print("RESULT | PASS | %d armory checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_hundred_pieces() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("armory.json"))
	var model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var items: Array = []
	for index: int in range(100):
		items.append({"definition_id": "senda_bond_all", "rank": 1, "affixes": []})
	var loot: Dictionary = model.call("add_loot", "bulk-100", {"run_id": "bulk-run", "items": items})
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
	var ui: RefCounted = RefugeUI.new()
	ui.set("_app", app)
	var body: VBoxContainer = VBoxContainer.new()
	root.add_child(body)
	ui.set("_body", body)
	ui.call("_build_armory_page")
	_check(_tree_contains_text(body, "Piezas compatibles"), "la armería abre con el inventario grande")
	var piece_buttons: int = _count_piece_buttons(body)
	_check(piece_buttons >= 50, "la lista muestra al menos 50 piezas compatibles (%d)" % piece_buttons)
	_check(_tree_contains_text(body, "Comparación"), "la armería muestra la comparación contextual")
	app.set_meta("refuge_item_candidate_archer_bond", "reward:bulk-100:0")
	ui.call("_build_armory_page")
	_check(_tree_contains_text(body, "Equipar") and _tree_contains_text(body, "Ahora:"), "seleccionar una pieza muestra el inspector y la acción de equipar")
	var equip: Dictionary = store.equip_item("archer", "bond", "reward:bulk-100:0", "armory-equip-1")
	_check(bool(equip.get("accepted", false)), "la pieza seleccionada se equipa")
	ui.call("_build_armory_page")
	_check(_tree_contains_text(body, "En uso"), "la pieza equipada queda marcada tras reconstruir la vista")
	var light_before: int = int(store.data.get("light", 0))
	var sale: Dictionary = store.sell_item("reward:bulk-100:1", "armory-sale-1")
	_check(bool(sale.get("accepted", false)) and int(store.data.get("light", 0)) > light_before, "vender una pieza no equipada acredita luz")
	var reloaded: Variant = ExpeditionStore.new(fixture_dir.path_join("armory.json"))
	_check(int(reloaded.data.get("light", 0)) == int(store.data.get("light", 0)) and reloaded.item_instance("reward:bulk-100:1").is_empty(), "la venta y el equipado persisten al recargar")
	_check(int(ui.call("_capacity")) == int(app.get_guardian_capacity()), "la capacidad mostrada viene del perfil, no de un tres fijo")
	body.queue_free()
	app.free()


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


func _count_piece_buttons(node: Node) -> int:
	var total: int = 0
	if node is Button and str(node.text).contains("Rango"):
		total += 1
	for child: Node in node.get_children():
		total += _count_piece_buttons(child)
	return total


func _tree_contains_text(node: Node, needle: String) -> bool:
	if node is Button and str(node.text).contains(needle):
		return true
	if node is Label and str(node.text).contains(needle):
		return true
	for child: Node in node.get_children():
		if _tree_contains_text(child, needle):
			return true
	return false


func _remove_fixture_files() -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return
	for file_name: String in DirAccess.get_files_at(fixture_dir):
		DirAccess.remove_absolute(absolute_dir.path_join(file_name))
	DirAccess.remove_absolute(absolute_dir)
