extends SceneTree
## QA de interfaz 22: navegación del refugio, armería, chatarra y mercado con
## un perfil temporal aislado. Usa clics reales de ratón; no certifica mobile físico.

var failures: Array[String] = []
var checks: int = 0
var _app: Variant


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS | " if ok else "FAIL | ") + label)
	if not ok:
		failures.append(label)


func _frames(count: int = 5) -> void:
	for _index: int in range(count):
		await process_frame


func _buttons(node: Node) -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in node.get_children():
		if child is Button:
			result.append(child)
		result.append_array(_buttons(child))
	return result


func _find_button(node: Node, text: String) -> Button:
	for button: Button in _buttons(node):
		if button.text == text and button.is_visible_in_tree():
			return button
	return null


func _find_button_prefix(node: Node, prefix: String) -> Button:
	for button: Button in _buttons(node):
		if button.text.begins_with(prefix) and button.is_visible_in_tree() and not button.disabled:
			return button
	return null


func _click(button: Button) -> void:
	if button == null:
		return
	await _ensure_visible(button)
	var point: Vector2 = button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)


func _ensure_visible(button: Control) -> void:
	var scroll: ScrollContainer = _first_scroll(_ui())
	if scroll == null or not scroll.is_ancestor_of(button):
		return
	var button_rect: Rect2 = button.get_global_rect()
	var scroll_rect: Rect2 = scroll.get_global_rect()
	if button_rect.position.y < scroll_rect.position.y:
		scroll.scroll_vertical -= int(scroll_rect.position.y - button_rect.position.y) + 24
		await _frames(2)
	elif button_rect.end.y > scroll_rect.end.y:
		scroll.scroll_vertical += int(button_rect.end.y - scroll_rect.end.y) + 24
		await _frames(2)


func _scroll_to_bottom(node: Node) -> void:
	var scroll: ScrollContainer = _first_scroll(node)
	if scroll != null:
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		await _frames(3)


func _first_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child: Node in node.get_children():
		var found: ScrollContainer = _first_scroll(child)
		if found != null:
			return found
	return null


func _seed(app: Variant) -> void:
	var inventory: RefCounted = load("res://scripts/item_inventory.gd").new(app.expedition.item_catalog, app.expedition.data.get("items", {}))
	var entries: Array = [
		{"definition_id": "senda_weapon_mage", "rank": 1, "affixes": []},
		{"definition_id": "senda_weapon_mage", "rank": 1, "affixes": []},
		{"definition_id": "senda_weapon_archer", "rank": 1, "affixes": []},
		{"definition_id": "senda_bond_all", "rank": 1, "affixes": []},
		{"definition_id": "amparo_weapon_sentinel", "rank": 2, "affixes": []},
		{"definition_id": "raiz_bond_all", "rank": 1, "affixes": []}
	]
	var grant: Dictionary = inventory.call("add_loot", "opencode22-qa-%d" % Time.get_ticks_usec(), {"run_id": "opencode22-qa", "items": entries})
	_check(bool(grant.get("accepted", false)), "prepara inventario temporal variado")
	var next: Dictionary = app.expedition.data.duplicate(true)
	next["items"] = inventory.call("export_state")
	next["light"] = 200
	app.expedition.call("_commit", next)


func _ui() -> Node:
	return _app.find_child("RefugeUI", true, false)


func _inventory_size() -> int:
	var inventory: Variant = _app.expedition.data.get("items", {}).get("inventory", [])
	return inventory.size() if inventory is Array else 0


func _array_size(value: Variant) -> int:
	return value.size() if value is Array else 0


func _run() -> void:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		quit(2)
		return
	_app = load("res://scenes/main.tscn").instantiate()
	root.add_child(_app)
	await _frames(12)
	_app.audio.set_muted(true)
	_seed(_app)
	root.size = Vector2i(1440, 900)
	await _frames(6)
	_app.call("_open_hub_page", "armory")
	await _frames(8)
	var ui: Node = _app.find_child("RefugeUI", true, false)
	_check(ui != null, "armería construye el refugio")
	if ui == null:
		print("RESULT | FAIL | %d checks" % checks)
		quit(1)
		return

	# Cambio real de guardián con las flechas visibles.
	var before_hero: String = str(_app.get("inspected_hero"))
	var next_hero: Button = _app.find_child("RefugeArmoryHeroNext", true, false) as Button
	_check(next_hero != null, "flecha de guardián visible")
	if next_hero != null:
		await _click(next_hero)
		_check(str(_app.get("inspected_hero")) != before_hero, "clic real cambia de guardián")
	var previous_hero: Button = _app.find_child("RefugeArmoryHeroPrev", true, false) as Button
	if previous_hero != null:
		await _click(previous_hero)
		_check(str(_app.get("inspected_hero")) == before_hero, "flecha anterior recupera el guardián")

	# Ranuras visuales reales.
	var bond_slot: Button = _app.find_child("RefugeArmorySlot_bond", true, false) as Button
	_check(bond_slot != null, "ranura de vínculo es un control visual")
	if bond_slot != null:
		await _click(bond_slot)
		_check(str(_app.get_meta("refuge_item_slot_archer", "")) == "bond", "clic real selecciona la ranura de vínculo")
	var weapon_slot: Button = _app.find_child("RefugeArmorySlot_weapon", true, false) as Button
	if weapon_slot != null:
		await _click(weapon_slot)
		_check(str(_app.get_meta("refuge_item_slot_archer", "")) == "weapon", "vuelve a la ranura de arma")

	# Mercado: abrir, comprar una oferta y no duplicar.
	var light_before: int = int(_app.expedition.data.get("light", 0))
	var inventory_before: int = _inventory_size()
	await _scroll_to_bottom(_ui())
	var open_market: Button = _find_button(_ui(), "Ver ofertas")
	_check(open_market != null, "mercado contextual disponible en armería")
	if open_market != null:
		await _click(open_market)
		await _frames(5)
		var buy: Button = _find_button_prefix(_ui(), "Comprar")
		_check(buy != null, "oferta comprable muestra precio")
		if buy != null:
			var price: int = int(buy.text.split(" ")[1])
			await _click(buy)
			await _frames(6)
			var light_after: int = int(_app.expedition.data.get("light", 0))
			var inventory_after: int = _inventory_size()
			_check(light_after == light_before - price, "compra descuenta el precio exacto")
			_check(inventory_after == inventory_before + 1, "compra agrega exactamente una pieza")
			_check(_find_button_prefix(_ui(), "Comprar") != null or _find_button(_ui(), "Comprado") != null, "el estado del mercado se reconstruye")
			_check(_find_button(_ui(), "Comprado") != null, "la oferta comprada queda marcada")

	# Chatarra: preview, cancelación sin cambios y confirmación atómica.
	await _scroll_to_bottom(_ui())
	var inventory_count: int = _inventory_size()
	var light_snapshot: int = int(_app.expedition.data.get("light", 0))
	var review: Button = _find_button(_ui(), "Revisar")
	_check(review != null, "chatarra contextual disponible")
	if review != null:
		await _click(review)
		await _frames(5)
		var preview_value: Variant = _app.get_meta("refuge_junk_preview", {})
		var preview: Dictionary = preview_value if preview_value is Dictionary else {}
		_check(int(preview.get("proceeds", 0)) > 0 and _array_size(preview.get("ids", [])) > 0, "la propuesta muestra piezas y retorno")
		var cancel: Button = _find_button(_ui(), "Cancelar")
		_check(cancel != null, "la propuesta se puede cancelar")
		if cancel != null:
			await _click(cancel)
			await _frames(5)
			_check(int(_app.expedition.data.get("light", 0)) == light_snapshot and _inventory_size() == inventory_count, "cancelar no vende ni cambia saldo")
		await _scroll_to_bottom(_ui())
		var review_again: Button = _find_button(_ui(), "Revisar")
		await _click(review_again)
		await _frames(5)
		preview_value = _app.get_meta("refuge_junk_preview", {})
		preview = preview_value if preview_value is Dictionary else {}
		var proceeds: int = int(preview.get("proceeds", 0))
		var sold_count: int = _array_size(preview.get("ids", []))
		var confirm: Button = _find_button(_ui(), "Confirmar venta")
		_check(confirm != null, "la venta requiere confirmación explícita")
		if confirm != null:
			await _click(confirm)
			await _frames(6)
			_check(int(_app.expedition.data.get("light", 0)) == light_snapshot + proceeds, "confirmar acredita el retorno exacto")
			_check(_inventory_size() == inventory_count - sold_count, "confirmar retira solo las piezas propuestas")

	# Composición: 393, 320 y paisaje.
	for dimensions: Vector2i in [Vector2i(393, 844), Vector2i(320, 568)]:
		root.size = dimensions
		await _frames(8)
		_app.call("_open_hub_page", "armory")
		await _frames(8)
		var scroller: ScrollContainer = _first_scroll(_ui())
		if scroller != null:
			scroller.scroll_vertical = 0
			await _frames(3)
		var panel: Control = _app.find_child("RefugeInformationPanel", true, false) as Control
		var hero_next: Control = _app.find_child("RefugeArmoryHeroNext", true, false) as Control
		_check(panel != null and hero_next != null and panel.get_global_rect().encloses(hero_next.get_global_rect()), "%s cabecera dentro del panel" % dimensions)
		var grid: GridContainer = _app.find_child("ArmoryGrid", true, false) as GridContainer
		_check(grid != null and grid.columns == (2 if dimensions.x >= 360 else 1), "%s columnas de inventario correctas" % dimensions)
		var defender: Button = _app.find_child("RefugeDefender", true, false) as Button
		_check(defender != null and Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(defender.get_global_rect()), "%s Defender dentro de pantalla" % dimensions)
		if grid != null and grid.get_child_count() > 0:
			await _click(grid.get_child(0) as Button)
			await _frames(8)
			var detail: Control = _app.find_child("ArmoryItemDetail", true, false) as Control
			var detail_scroll: ScrollContainer = _first_scroll(_ui())
			_check(detail != null and detail_scroll != null and detail_scroll.get_global_rect().encloses(detail.get_global_rect()), "%s tocar pieza muestra detalle y acciones sin buscar al final" % dimensions)
			var back_to_grid: Button = _find_button(_ui(), "Volver a piezas")
			_check(back_to_grid != null, "detalle móvil ofrece volver al inventario")
			if back_to_grid != null:
				await _click(back_to_grid)
				await _frames(4)
				grid = _app.find_child("ArmoryGrid", true, false) as GridContainer
				_check(grid != null and detail_scroll.get_global_rect().intersects((grid.get_child(0) as Control).get_global_rect()), "%s volver conserva inventario accesible" % dimensions)
	root.size = Vector2i(844, 393)
	await _frames(8)
	_app.call("_open_hub_page", "armory")
	await _frames(8)
	var landscape_panel: Control = _app.find_child("RefugeInformationPanel", true, false) as Control
	var landscape_dock: Control = _app.find_child("RefugeSquadDock", true, false) as Control
	_check(landscape_panel != null and landscape_dock != null and not landscape_panel.get_global_rect().intersects(landscape_dock.get_global_rect()), "paisaje separa hoja y dock")
	var landscape_defender: Button = _app.find_child("RefugeDefender", true, false) as Button
	_check(landscape_defender != null and landscape_defender.get_global_rect().size.y >= 44.0, "paisaje conserva objetivo Defender de 44 px")

	print("RESULT | %s | %d checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)

