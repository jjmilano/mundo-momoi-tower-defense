extends SceneTree
## Recorrido funcional real con perfil aislado; no acredita uso humano.
var failures: Array[String] = []
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS | " if ok else "FAIL | ") + label)
	if not ok:
		failures.append(label)

func _frames(count: int = 5) -> void:
	for index: int in range(count):
		await process_frame

func _buttons(node: Node) -> Array[Button]:
	var result: Array[Button] = []
	for child: Node in node.get_children():
		if child is Button:
			result.append(child)
		result.append_array(_buttons(child))
	return result

func _click(button: Button) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)

func _run() -> void:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		quit(2)
		return
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	for dimensions: Vector2i in [Vector2i(393, 844), Vector2i(1440, 900)]:
		root.size = dimensions
		await _frames(6)
		for page: String in ["tree", "team", "armory", "collection", "growth"]:
			app._open_hub_page(page)
			await _frames(8)
			var ui: Node = app.find_child("RefugeUI", true, false)
			_check(ui != null, "%s %s construye refugio" % [dimensions, page])
			if ui == null:
				continue
			var defenders: Array[Button] = []
			for button: Button in _buttons(ui):
				if button.text == "Defender":
					defenders.append(button)
			_check(defenders.size() == 1, "%s %s tiene un único Defender" % [dimensions, page])
			if defenders.size() == 1:
				var rect: Rect2 = defenders[0].get_global_rect()
				_check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(rect), "%s %s Defender dentro de pantalla" % [dimensions, page])
			if page == "tree":
				var buys: int = 0
				for button: Button in _buttons(ui):
					if button.text.contains("por rango"):
						buys += 1
				_check(buys == 0, "inicio no mezcla compra de mejoras con preparación")
		app._open_hub_page("tree")
		await _frames(6)
		var nav: Button = app.find_child("RefugeNav_growth", true, false) as Button
		_check(nav != null, "navegación identificable con entrada de mejoras")
		if nav != null:
			await _click(nav)
			_check(app.hub_page == "growth", "clic real abre mejoras en %s" % dimensions)
		app._open_hub_page("armory")
		await _frames(6)
		for mode: String in ["gems", "forge", "equipment"]:
			var tab: Button = app.find_child("RefugeArmoryMode_" + mode, true, false) as Button
			_check(tab != null, "%s subnav %s disponible" % [dimensions, mode])
			if tab != null:
				await _click(tab)
				_check(str(app.get_meta("refuge_armory_mode", "equipment")) == mode, "clic real cambia a %s en %s" % [mode, dimensions])
	var before: Dictionary = app.expedition.tree_progress_state().duplicate(true)
	var light_before: int = int(app.expedition.data.get("light", 0))
	var offer: Dictionary = app.expedition.preview_tree_upgrade("vitalidad")
	app._open_hub_page("growth")
	await _frames(6)
	var ui_script: Variant = load("res://scripts/refuge_ui.gd").new()
	ui_script.set("_app", app)
	var purchase: Button = app.find_child("RefugeUpgrade_vitalidad", true, false) as Button
	_check(purchase != null, "mejora tiene botón identificable")
	if purchase != null:
		await _click(purchase)
	await _frames(8)
	var after: Dictionary = app.expedition.tree_progress_state()
	_check(int(after.get("ranks", {}).get("vitalidad", 0)) == int(before.get("ranks", {}).get("vitalidad", 0)) + 1, "compra conserva incremento de rango")
	_check(int(app.expedition.data.get("light", 0)) == light_before - int(offer.get("cost", 0)), "compra conserva coste exacto")
	var reloaded: Variant = load("res://scripts/expedition_store.gd").new(app.expedition.save_path)
	var persisted: Dictionary = reloaded.tree_progress_state()
	_check(int(persisted.get("ranks", {}).get("vitalidad", 0)) == int(after.get("ranks", {}).get("vitalidad", 0)) and persisted.get("receipts", {}).keys() == after.get("receipts", {}).keys() and int(reloaded.data.light) == int(app.expedition.data.light), "rango, recibo y saldo persisten al leer archivo JSON")
	var state: Dictionary = app.expedition.data.duplicate(true)
	state["light"] = 0
	app.expedition._commit(state)
	var ranks_before: Dictionary = app.expedition.tree_progress_state().duplicate(true)
	ui_script.call("_purchase_tree_upgrade", "precision")
	await _frames(6)
	_check(app.expedition.tree_progress_state() == ranks_before and int(app.expedition.data.light) == 0, "fondos insuficientes no gastan ni agregan rango")
	app._open_hub_page("tree")
	await _frames(5)
	app.start_run()
	await _frames(15)
	_check(is_instance_valid(app.battle), "Defender conserva entrada al combate")
	print("RESULT | %s | %d checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)
