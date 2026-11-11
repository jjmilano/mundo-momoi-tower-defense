extends SceneTree

## Iteración 24 · W4 — UX y accesibilidad del refugio y del HUD.
##
## Verifica, en perfil temporal aislado:
##  - layout sin recortes en 320x568, 393x844, 1440x900 y 844x393;
##  - inventario visible en el primer frame de la armería en móvil y paisaje;
##  - acción rápida de equipo (Equipar/Retirar) accesible sin scroll;
##  - santuarios en una columna a 320 y dos a 393;
##  - foco inicial de teclado y anillo de foco visible;
##  - Escape/ui_cancel y "atrás" desde cada página;
##  - inglés sin desborde básico;
##  - sin fugas de nodos al reconstruir el refugio;
##  - HUD con controles táctiles de al menos 44 px dentro de pantalla.
##
## Uso normal:
##   MOMOI_TEST_APPDATA=<perfil> APPDATA=<perfil> godot --headless --path <repo> \
##     --script res://tests/iteration_24_ux.gd
##
## Modo capturas (sin --headless):
##   ... --script res://tests/iteration_24_ux.gd -- --capture --capture-hold \
##     --capture-dir=<carpeta> --size=393x844 --lang=en --page=armory

const ItemInventoryScript := preload("res://scripts/item_inventory.gd")
const PROFILE_ENV := "MOMOI_TEST_APPDATA"

var _checks: int = 0
var _failures: PackedStringArray = []
var _problems: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_temp_profile():
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not _arg(args, "capture-dir").is_empty():
		await _capture_mode(args)
		return
	await _test_all()
	print("ITER24_UX_RESULT checks=%d failures=%d" % [_checks, _failures.size()])
	print("RESULT | %s | %d iteration 24 ux checks" % ["PASS" if _failures.is_empty() else "FAIL", _checks])
	for failure: String in _failures:
		print("  FAIL ", failure)
	for problem: String in _problems:
		print("  NOTE ", problem)
	quit(0 if _failures.is_empty() else 1)


func _require_temp_profile() -> bool:
	var expected: String = OS.get_environment(PROFILE_ENV).replace("\\", "/")
	var current: String = OS.get_user_data_dir().replace("\\", "/")
	if expected.is_empty() or not current.begins_with(expected):
		push_error("iteration_24_ux requiere %s apuntando al perfil temporal (actual: %s)" % [PROFILE_ENV, current])
		quit(2)
		return false
	return true


func _arg(args: PackedStringArray, key: String) -> String:
	var prefix: String = "--%s=" % key
	for arg: String in args:
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return ""


func _parse_size(raw: String) -> Vector2i:
	var parts: PackedStringArray = raw.split("x")
	if parts.size() != 2:
		return Vector2i(393, 844)
	return Vector2i(int(parts[0]), int(parts[1]))


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _inside_viewport(control: Control, size: Vector2i, tolerance: float = 1.0) -> bool:
	var rect: Rect2 = control.get_global_rect()
	return rect.position.x >= -tolerance and rect.position.y >= -tolerance and rect.end.x <= float(size.x) + tolerance and rect.end.y <= float(size.y) + tolerance


func _find_named(app: Node, node_name: String) -> Control:
	return app.find_child(node_name, true, false) as Control


func _panel(app: Node) -> Control:
	return _find_named(app, "RefugeInformationPanel")


func _first_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child: Node in node.get_children():
		var found: ScrollContainer = _first_scroll(child)
		if found != null:
			return found
	return null


func _visible_armory_rows(app: Node) -> int:
	var grid: GridContainer = app.find_child("ArmoryGrid", true, false) as GridContainer
	if grid == null or grid.columns <= 0:
		return 0
	var scroller: ScrollContainer = _first_scroll(_panel(app))
	if scroller == null:
		return 0
	var scroll_rect: Rect2 = scroller.get_global_rect()
	var visible_bottom: float = scroll_rect.end.y
	for node: Node in app.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button != null and button.text == "Defender":
			visible_bottom = minf(visible_bottom, button.get_global_rect().position.y)
			break
	var rows: Dictionary = {}
	for index: int in range(grid.get_child_count()):
		var card: Control = grid.get_child(index) as Control
		if card == null:
			continue
		var card_rect: Rect2 = card.get_global_rect()
		if card_rect.size.y <= 0.0:
			continue
		var top: float = maxf(card_rect.position.y, scroll_rect.position.y)
		var bottom: float = minf(card_rect.end.y, visible_bottom)
		if bottom - top >= card_rect.size.y * 0.5:
			rows[index / grid.columns] = true
	return rows.size()


func _make_app(size: Vector2i) -> Node:
	root.size = size
	var app: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(14)
	var audio: Variant = app.get("audio")
	if audio != null and audio.has_method("set_muted"):
		audio.call("set_muted", true)
	app.call("show_hub")
	await _frames(10)
	return app


func _dispose(app: Node) -> void:
	if is_instance_valid(app):
		app.queue_free()
	await _frames(6)


func _open_page(app: Node, page: String) -> void:
	app.call("_open_hub_page", page)
	await _frames(10)


func _seed_inventory(app: Node) -> void:
	var expedition: Variant = app.get("expedition")
	if expedition == null or not is_instance_valid(expedition):
		_problems.append("no se pudo sembrar el inventario: expedición inválida")
		return
	var catalog: Dictionary = expedition.get("item_catalog")
	var definitions: Array = catalog.get("definitions", [])
	if definitions.is_empty():
		_problems.append("no se pudo sembrar el inventario: catálogo vacío")
		return
	var inventory: RefCounted = ItemInventoryScript.new(catalog, expedition.get("data").get("items", {}))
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
	var grant: Dictionary = inventory.call("add_loot", "iter24-ux-%d" % Time.get_ticks_usec(), {"run_id": "iter24-ux", "items": entries})
	if not bool(grant.get("accepted", false)):
		_problems.append("no se pudo poblar el inventario temporal")
		return
	var next: Dictionary = expedition.get("data").duplicate(true)
	next["items"] = inventory.call("export_state")
	expedition.call("_commit", next)
	var state: Dictionary = inventory.call("export_state")
	for instance_value: Variant in state.get("inventory", []):
		if not instance_value is Dictionary:
			continue
		var instance: Dictionary = instance_value
		var definition: Dictionary = inventory.call("get_definition", str(instance.get("definition_id", "")))
		if not "archer" in definition.get("compatible_heroes", []):
			continue
		var slot_id: String = str(definition.get("slot", "weapon"))
		if str(expedition.call("equipped_instance_id", "archer", slot_id)).is_empty():
			expedition.call("equip_item", "archer", slot_id, str(instance.get("instance_id", "")), "iter24-ux-equip-%s-%d" % [slot_id, Time.get_ticks_usec()])


func _focus_style_ok(button: Button) -> bool:
	var style: StyleBox = button.get_theme_stylebox("focus")
	if not style is StyleBoxFlat:
		return false
	var flat: StyleBoxFlat = style as StyleBoxFlat
	return flat.border_width_left >= 2 and flat.bg_color.a <= 0.05


func _test_all() -> void:
	await _test_mobile_320()
	await _test_phone_393()
	await _test_landscape_844()
	await _test_desktop_1440()
	await _test_navigation_and_focus()
	await _test_english_layout()
	await _test_node_leaks()
	await _test_hud_320()


func _test_mobile_320() -> void:
	var size: Vector2i = Vector2i(320, 568)
	var app: Node = await _make_app(size)
	var panel: Control = _panel(app)
	_check(panel != null, "320: existe el panel de información")
	if panel != null:
		_check(_inside_viewport(panel, size), "320: el panel de información queda dentro de pantalla")
	var glade: Control = _find_named(app, "RefugeSanctuary_glade")
	_check(glade != null, "320: existe la tarjeta del santuario del claro")
	var scroll: ScrollContainer = _first_scroll(panel)
	var dock: Control = _find_named(app, "RefugeSquadDock")
	_check(panel != null and dock != null and panel.get_global_rect().end.y <= dock.get_global_rect().position.y + 1.0, "320: el panel no se esconde detrás del dock")
	if glade != null:
		var grid: GridContainer = glade.get_parent() as GridContainer
		_check(grid != null and grid.columns == 1, "320: los santuarios usan una columna")
		_check(_inside_viewport(glade, size), "320: la tarjeta del santuario no se recorta")
		var sanctuary_name: Label = glade.find_child("SanctuaryName", true, false) as Label
		var sanctuary_status: Label = glade.find_child("SanctuaryStatus", true, false) as Label
		_check(sanctuary_name != null and scroll != null and sanctuary_name.get_global_rect().end.y <= scroll.get_global_rect().end.y + 1.0, "320: el nombre del santuario queda sobre el pliegue")
		_check(sanctuary_status != null and scroll != null and sanctuary_status.get_global_rect().end.y <= scroll.get_global_rect().end.y + 1.0, "320: la línea de estado del santuario queda sobre el pliegue")
		# El estado se pinta dentro de la tarjeta: sin holgura, el panel siguiente lo tapa a medias.
		_check(sanctuary_status != null and sanctuary_status.get_global_rect().end.y <= glade.get_global_rect().end.y + 1.0, "320: la línea de estado cabe dentro de la tarjeta")
	var defender: Control = _find_named(app, "RefugeDefender")
	_check(defender != null, "320: existe el CTA Defender")
	if defender != null:
		_check(_inside_viewport(defender, size), "320: Defender queda dentro de pantalla")
		_check(defender.size.y >= 44.0, "320: Defender tiene al menos 44 px de alto")
		_check(_focus_style_ok(defender as Button), "320: el anillo de foco es visible y no tapa el estilo")
	var focus_owner: Control = root.gui_get_focus_owner()
	_check(focus_owner != null and focus_owner.name == "RefugeDefender", "320: el foco inicial va a Defender")
	for node: Node in app.find_children("RefugeNav_*", "Button", true, false):
		var nav: Control = node as Control
		if nav != null:
			_check(_inside_viewport(nav, size), "320: la entrada de navegación %s queda dentro" % nav.name)
	await _open_page(app, "team")
	var picker: Control = _find_named(app, "RefugeHeroPick_archer")
	_check(picker != null, "320 héroes: existe la tarjeta del arquero")
	if picker != null:
		var picker_state: Label = picker.find_child("PickerState", true, false) as Label
		_check(picker_state != null and picker_state.get_global_rect().end.y <= picker.get_global_rect().end.y + 1.0, "320 héroes: la línea de estado cabe dentro de la tarjeta")
	await _open_page(app, "armory")
	var quick: Control = _find_named(app, "ArmoryQuickAction")
	_check(quick != null, "320 armería: existe la acción rápida de equipo")
	if quick != null:
		_check(_inside_viewport(quick, size), "320 armería: la acción rápida queda dentro de pantalla")
		_check(quick.size.x >= 60.0 and quick.size.y >= 44.0, "320 armería: la acción rápida mide al menos 60x44")
	_check(_visible_armory_rows(app) >= 1, "320 armería: se ve una fila de inventario en el primer frame")
	var panel_armory: Control = _panel(app)
	if panel_armory != null:
		_check(_inside_viewport(panel_armory, size), "320 armería: el panel queda dentro de pantalla")
	await _dispose(app)


func _test_phone_393() -> void:
	var size: Vector2i = Vector2i(393, 844)
	var app: Node = await _make_app(size)
	var panel: Control = _panel(app)
	_check(panel != null, "393: existe el panel de información")
	if panel != null:
		_check(_inside_viewport(panel, size), "393: el panel queda dentro de pantalla")
	var hint: Control = _find_named(app, "RefugeHomeHint")
	if hint != null:
		_check(_inside_viewport(hint, size), "393: el aviso de inicio queda dentro de pantalla")
	else:
		_problems.append("393: el aviso de inicio ya se vio en este perfil (no se exige)")
	var glade: Control = _find_named(app, "RefugeSanctuary_glade")
	var autumn: Control = _find_named(app, "RefugeSanctuary_autumn")
	if glade != null and autumn != null:
		var grid: GridContainer = glade.get_parent() as GridContainer
		_check(grid != null and grid.columns == 2, "393: los santuarios usan dos columnas")
		_check(_inside_viewport(glade, size) and _inside_viewport(autumn, size), "393: las dos tarjetas de santuario caben")
	await _open_page(app, "armory")
	var quick: Control = _find_named(app, "ArmoryQuickAction")
	_check(quick != null, "393 armería: existe la acción rápida de equipo")
	if quick != null:
		_check(_inside_viewport(quick, size), "393 armería: la acción rápida queda dentro de pantalla")
	_check(_visible_armory_rows(app) >= 1, "393 armería: se ve una fila de inventario")
	var scroller: ScrollContainer = _first_scroll(_panel(app))
	_check(scroller != null, "393 armería: el panel tiene scroll")
	await _dispose(app)


func _test_landscape_844() -> void:
	var size: Vector2i = Vector2i(844, 393)
	var app: Node = await _make_app(size)
	await _open_page(app, "armory")
	var panel: Control = _panel(app)
	_check(panel != null and _inside_viewport(panel, size), "844x393 armería: el panel queda dentro de pantalla")
	var hero_prev: Control = _find_named(app, "RefugeArmoryHeroPrev")
	_check(hero_prev != null, "844x393 armería: existe el selector de héroe")
	if hero_prev != null:
		_check(hero_prev.size.y <= 70.0, "844x393 armería: cabecera de héroe compacta")
		_check(_inside_viewport(hero_prev, size), "844x393 armería: flechas de héroe dentro de pantalla")
	var quick: Control = _find_named(app, "ArmoryQuickAction")
	_check(quick != null, "844x393 armería: existe la acción rápida de equipo")
	_check(_visible_armory_rows(app) >= 1, "844x393 armería: se ve una fila de inventario")
	var dock: Control = _find_named(app, "RefugeSquadDock")
	if dock != null and panel != null:
		var overlap: Rect2 = panel.get_global_rect().intersection(dock.get_global_rect())
		_check(overlap.size.x <= 1.0 or overlap.size.y <= 1.0, "844x393 armería: la hoja no se solapa con el dock")
	await _dispose(app)


func _test_desktop_1440() -> void:
	var size: Vector2i = Vector2i(1440, 900)
	var app: Node = await _make_app(size)
	var panel: Control = _panel(app)
	_check(panel != null and _inside_viewport(panel, size), "1440: el panel queda dentro de pantalla")
	if panel != null:
		_check(panel.size.y <= 420.0, "1440: la hoja del refugio no deja un hueco vacío (alto <= 420)")
		_check(panel.size.y >= 240.0, "1440: la hoja conserva altura útil")
		_check(panel.size.x >= 385.0, "1440: el panel de información usa el ancho disponible")
		var objective_label: Label = _find_named(app, "RefugeObjective") as Label
		_check(objective_label != null and objective_label.get_theme_font_size("font_size") >= 13, "1440: el objetivo tiene jerarquía de lectura")
		var sanctuaries_title: Label = _find_named(app, "RefugeSanctuariesTitle") as Label
		_check(sanctuaries_title != null and sanctuaries_title.get_theme_font_size("font_size") >= 17, "1440: el título de santuarios encabeza la sección")
	await _open_page(app, "armory")
	var inspector: Control = _find_named(app, "ArmoryItemDetail")
	var grid: Control = _find_named(app, "ArmoryGrid")
	_check(inspector != null, "1440 armería: existe el inspector de pieza")
	if inspector != null and grid != null:
		_check(inspector.get_parent() == grid.get_parent() and inspector.get_index() < grid.get_index(), "1440 armería: el inspector va antes del mosaico")
	await _dispose(app)


func _test_navigation_and_focus() -> void:
	var size: Vector2i = Vector2i(393, 844)
	var app: Node = await _make_app(size)
	for page: String in ["team", "armory", "collection", "growth"]:
		await _open_page(app, page)
		_check(str(app.get("hub_page")) == page, "navegación: se abre la página %s" % page)
		var handled: bool = bool(app.get("hub_ui").call("on_back_requested"))
		await _frames(10)
		_check(handled, "navegación: atrás responde desde %s" % page)
		_check(str(app.get("hub_page")) == "tree", "navegación: atrás vuelve al refugio desde %s" % page)
	var handled_tree: bool = bool(app.get("hub_ui").call("on_back_requested"))
	_check(not handled_tree, "navegación: atrás no hace nada en el refugio")
	var settings_button: Control = _find_named(app, "RefugeSettings")
	_check(settings_button != null, "ajustes: existe el botón de ajustes")
	if settings_button != null:
		(settings_button as Button).pressed.emit()
		await _frames(8)
		var menu: Variant = app.get("hub_ui").get("_settings_menu")
		_check(menu != null and bool(menu.get("visible")), "ajustes: el menú se abre")
		if menu != null:
			_check(bool(app.get("hub_ui").call("on_back_requested")), "ajustes: atrás cierra el menú")
			_check(not bool(menu.get("visible")), "ajustes: el menú queda cerrado")
			_check(int(menu.call("get_item_count")) >= 7, "ajustes: el menú conserva sus entradas")
	await _open_page(app, "armory")
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await _frames(12)
	_check(str(app.get("hub_page")) == "tree", "teclado: Escape vuelve al refugio")
	await _dispose(app)


func _test_english_layout() -> void:
	var size: Vector2i = Vector2i(393, 844)
	var app: Node = await _make_app(size)
	if str(app.get("language")) != "es":
		app.call("_cycle_language")
		await _frames(12)
	app.call("_cycle_language")
	await _frames(14)
	_check(str(app.get("language")) == "en", "inglés: el idioma cambia a en")
	await _open_page(app, "armory")
	var quick: Control = _find_named(app, "ArmoryQuickAction")
	_check(quick != null, "inglés: existe la acción rápida de equipo")
	if quick != null:
		var button: Button = quick as Button
		_check(button.atr(button.text) in ["Equip", "Unequip"], "inglés: la acción rápida se traduce (%s)" % button.atr(button.text))
		_check(_inside_viewport(button, size), "inglés: la acción rápida no desborda")
	var panel: Control = _panel(app)
	_check(panel != null and _inside_viewport(panel, size), "inglés: el panel no desborda con textos largos")
	_check(_visible_armory_rows(app) >= 1, "inglés: se ve una fila de inventario")
	var grid: GridContainer = app.find_child("ArmoryGrid", true, false) as GridContainer
	if grid != null:
		for index: int in range(mini(grid.get_child_count(), 4)):
			var card: Control = grid.get_child(index) as Control
			if card != null:
				_check(_inside_viewport(card, size), "inglés: la tarjeta %d cabe en pantalla" % index)
	app.call("_cycle_language")
	await _frames(12)
	_check(str(app.get("language")) == "es", "inglés: se puede volver a español")
	await _dispose(app)


func _test_node_leaks() -> void:
	var size: Vector2i = Vector2i(393, 844)
	var app: Node = await _make_app(size)
	var baseline: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for _index: int in range(4):
		app.call("show_hub")
		app.call("_open_hub_page", "armory")
		await _frames(4)
	var after: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check(after - baseline <= 80, "fugas: reconstruir el refugio 4 veces no acumula nodos (%d -> %d)" % [baseline, after])
	await _dispose(app)
	_check(root.get_child_count() == 0, "fugas: al salir no queda UI colgada en la raíz")


func _test_hud_320() -> void:
	var size: Vector2i = Vector2i(320, 568)
	var app: Node = await _make_app(size)
	app.call("start_run")
	await _frames(30)
	var hud: Control = app.get("run_hud") as Control
	_check(hud != null, "HUD: la partida arranca con HUD")
	if hud != null:
		var pause: Button = hud.get("_pause_button") as Button
		_check(pause != null, "HUD: existe el botón de pausa")
		if pause != null:
			_check(pause.size.x >= 44.0 and pause.size.y >= 44.0, "HUD: pausa mide al menos 44x44")
			_check(_inside_viewport(pause, size), "HUD: pausa queda dentro de pantalla")
		var emergency: Button = hud.get("_emergency_button") as Button
		_check(emergency != null, "HUD: existe el botón de emergencia")
		if emergency != null:
			_check(_inside_viewport(emergency, size), "HUD: emergencia queda dentro de pantalla")
			_check(emergency.size.x >= 44.0 and emergency.size.y >= 44.0, "HUD: emergencia mide al menos 44x44")
		var controls: Array = hud.get("_ability_controls")
		_check(not controls.is_empty(), "HUD: existen controles de habilidad")
		for index: int in range(mini(controls.size(), 3)):
			var control: Control = controls[index] as Control
			if control != null:
				_check(control.size.y >= 44.0, "HUD: la habilidad %d mide al menos 44 px" % index)
				_check(_inside_viewport(control, size), "HUD: la habilidad %d queda dentro de pantalla" % index)
		var cluster: Control = _find_named(app, "GuardianPowersCluster")
		_check(cluster != null and _inside_viewport(cluster, size), "HUD: el racimo de guardianes queda dentro de pantalla")
	app.call("show_hub")
	await _frames(10)
	_check(str(app.get("hub_page")) == "tree", "HUD: se vuelve al refugio al terminar")
	await _dispose(app)


# ---------------------------------------------------------------- capturas

func _capture_mode(args: PackedStringArray) -> void:
	var capture_dir: String = _arg(args, "capture-dir")
	var size: Vector2i = _parse_size(_arg(args, "size"))
	var lang: String = _arg(args, "lang")
	if lang.is_empty():
		lang = "es"
	var page: String = _arg(args, "page")
	if page.is_empty():
		page = "tree"
	if DisplayServer.get_name() == "headless":
		push_error("el modo capturas necesita ejecutarse sin --headless")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(capture_dir)
	var app: Node = await _make_app(size)
	_seed_inventory(app)
	if lang != str(app.get("language")):
		app.call("_cycle_language")
		await _frames(14)
	app.call("show_hub")
	await _frames(12)
	if page == "settings":
		var settings_button: Control = _find_named(app, "RefugeSettings")
		if settings_button != null:
			(settings_button as Button).pressed.emit()
			await _frames(12)
	else:
		await _open_page(app, page)
		await _frames(6)
	var path: String = "%s/%s-%s-%dx%d.png" % [capture_dir, lang, page, size.x, size.y]
	var saved: bool = await _save_frame(path)
	print("ITER24_UX_CAPTURE %s ok=%s size=%dx%d page=%s lang=%s" % [path, str(saved), size.x, size.y, page, lang])
	if not saved:
		quit(1)
		return
	if str(app.get("language")) != "es":
		app.call("_cycle_language")
		await _frames(8)
	quit(0)


func _save_frame(path: String) -> bool:
	await _frames(3)
	var image: Image = get_root().get_texture().get_image()
	if image == null:
		return false
	return image.save_png(path) == OK
