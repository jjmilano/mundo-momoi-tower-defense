extends SceneTree
## Iteración 26 · R12: ajuste persistente `high_contrast`.
## Contrato (hub.settings), validación, compatibilidad con guardados viejos,
## export/import, UI de Ajustes y de pausa, y variante activa en batalla sin
## alterar daño ni tiempos. Comando:
##   MOMOI_TEST_APPDATA=<temp> APPDATA=<temp> godot --headless --path . --script res://tests/iteration_26_contrast.gd

const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")
const L10nScript = preload("res://scripts/l10n.gd")

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_store_contract()
	_test_l10n()
	await _test_battle_ui()
	print("RESULT | %s | %d iteration 26 contrast checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _frames(count: int = 4) -> void:
	for index: int in range(count):
		await process_frame


func _clean(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(absolute + suffix)


func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		push_error("CONTRAST26 | se requiere MOMOI_TEST_APPDATA y APPDATA apuntando al mismo perfil temporal")
		return false
	return true


# --- A. Contrato del ajuste -------------------------------------------------

func _test_store_contract() -> void:
	var path: String = "user://iteration_26_contrast_store.json"
	_clean(path)
	var store: RefCounted = ExpeditionStoreScript.new(path)
	var defaults: Dictionary = store.call("hub_settings")
	_check(bool(defaults.get("high_contrast", true)) == false, "high_contrast arranca desactivado")
	_check(int(store.call("hub_state").get("version", -1)) == 1, "el hub conserva versión 1")

	_check(bool(store.call("set_hub_setting", "high_contrast", true)), "set_hub_setting acepta high_contrast true")
	_check(bool(store.call("hub_settings").get("high_contrast", false)), "high_contrast queda activo en memoria")
	_check(not bool(store.call("set_hub_setting", "high_contrast", 1)), "high_contrast entero rechazado")
	_check(not bool(store.call("set_hub_setting", "high_contrast", "true")), "high_contrast de texto rechazado")
	_check(not bool(store.call("set_hub_setting", "high_contrast2", true)), "clave desconocida rechazada")

	var reloaded: RefCounted = ExpeditionStoreScript.new(path)
	_check(bool(reloaded.call("hub_settings").get("high_contrast", false)), "high_contrast persiste en disco")

	# Un guardado previo a R12 (sin la clave) sigue siendo válido y usa el default.
	var legacy: RefCounted = ExpeditionStoreScript.new(path)
	legacy.data["hub"]["settings"].erase("high_contrast")
	_check(bool(legacy.call("_commit", legacy.data)), "guardado sin high_contrast sigue siendo válido")
	var legacy_reload: RefCounted = ExpeditionStoreScript.new(path)
	_check(bool(legacy_reload.call("hub_settings").get("high_contrast", true)) == false, "guardado viejo recibe high_contrast false")
	_check(int(legacy_reload.call("hub_settings").get("sfx_volume", -1)) == 80, "el guardado viejo conserva el resto de ajustes")

	# Exportar e importar conserva el ajuste.
	var path_b: String = "user://iteration_26_contrast_store_b.json"
	_clean(path_b)
	legacy_reload.call("set_hub_setting", "high_contrast", true)
	var payload: Dictionary = legacy_reload.call("export_payload")
	_check(str(payload.get("format", "")) == "momoi-expedition", "export_payload usa momoi-expedition")
	_check(bool(legacy_reload.call("validate_payload", payload)), "el payload con high_contrast es válido")
	var imported: RefCounted = ExpeditionStoreScript.new(path_b)
	_check(bool(imported.call("import_payload", payload)), "import_payload acepta el progreso")
	_check(bool(imported.call("hub_settings").get("high_contrast", false)), "high_contrast se conserva al importar")

	var bad: Dictionary = payload.duplicate(true)
	bad["data"]["hub"]["settings"]["high_contrast"] = "yes"
	_check(not bool(imported.call("validate_payload", bad)), "high_contrast no booleano invalida el payload")
	var old_payload: Dictionary = payload.duplicate(true)
	old_payload["data"]["hub"]["settings"].erase("high_contrast")
	_check(bool(imported.call("validate_payload", old_payload)), "payload anterior a R12 sigue siendo válido")
	_clean(path)
	_clean(path_b)


# --- B. Catálogo ES/EN -------------------------------------------------------

func _test_l10n() -> void:
	var source: String = L10nScript.active_language()
	L10nScript.install("en")
	_check(L10nScript.t("Alto contraste") == "High contrast", "catálogo EN: Alto contraste")
	_check(L10nScript.t("Contraste: alto") == "Contrast: high", "catálogo EN: Contraste: alto")
	_check(L10nScript.t("Contraste: normal") == "Contrast: normal", "catálogo EN: Contraste: normal")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/locale/ui_en.json"))
	var messages: Dictionary = {}
	if parsed is Dictionary:
		messages = parsed.get("messages", {})
	_check(messages.has("Alto contraste") and messages.has("Contraste: alto") and messages.has("Contraste: normal"), "las tres claves viven en ui_en.json")
	L10nScript.install(source)


# --- C. UI real: Ajustes, batalla y pausa -----------------------------------

func _test_battle_ui() -> void:
	if not _require_temp_profile():
		quit(2)
		return
	for file_name: String in ["expedition_profile.json", "lab_profile.json"]:
		_clean("user://" + file_name)
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	root.size = Vector2i(320, 568)
	await _frames(8)
	app.show_hub()
	await _frames(12)

	_check(bool(app.high_contrast) == false, "Main arranca con contraste normal")
	var settings: Button = app.find_child("RefugeSettings", true, false) as Button
	_check(settings != null, "Ajustes del refugio presente")
	var hub: Variant = app.get("hub_ui")
	var menu: PopupMenu = null
	if is_instance_valid(hub):
		menu = hub.get("_settings_menu") as PopupMenu
	_check(menu != null, "menú de Ajustes disponible")
	if menu == null:
		root.remove_child(app)
		app.free()
		return
	var index: int = menu.get_item_index(7)
	_check(index >= 0, "Ajustes incluye la entrada de alto contraste")
	if index < 0:
		root.remove_child(app)
		app.free()
		return
	_check(menu.is_item_checkable(index), "la entrada es un check")
	_check(menu.is_item_checked(index) == false, "la entrada arranca sin marcar")
	_check(menu.get_item_text(index) == "Alto contraste", "la entrada se rotula Alto contraste")

	menu.emit_signal("id_pressed", 7)
	await _frames(4)
	_check(bool(app.high_contrast), "el check activa high_contrast en Main")
	_check(menu.is_item_checked(menu.get_item_index(7)), "el check queda marcado")
	var persisted: RefCounted = ExpeditionStoreScript.new("user://expedition_profile.json")
	_check(bool(persisted.call("hub_settings").get("high_contrast", false)), "el check persiste en el refugio")

	# El ajuste sobrevive a reconstruir el hub.
	app.show_hub()
	await _frames(12)
	var hub2: Variant = app.get("hub_ui")
	var menu2: PopupMenu = null
	if is_instance_valid(hub2):
		menu2 = hub2.get("_settings_menu") as PopupMenu
	_check(bool(app.high_contrast), "el ajuste sobrevive a reconstruir el refugio")
	var settings2: Button = app.find_child("RefugeSettings", true, false) as Button
	if settings2 != null:
		settings2.emit_signal("pressed")
		await _frames(4)
	_check(menu2 != null and menu2.is_item_checked(menu2.get_item_index(7)), "el check sigue marcado al abrir Ajustes")
	if menu2 != null:
		menu2.hide()

	# Batalla real con el ajuste activo.
	app.selected_team = ["sentinel", "archer"]
	var defender: Button = app.find_child("RefugeDefender", true, false) as Button
	_check(defender != null, "Defender identificable")
	if defender == null:
		root.remove_child(app)
		app.free()
		return
	var point: Vector2 = defender.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)
	await _frames(20)
	_check(str(app.screen) == "battle" and is_instance_valid(app.battle), "la defensa arranca")
	if not is_instance_valid(app.battle):
		root.remove_child(app)
		app.free()
		return
	_check(bool(app.battle.content_valid), "la batalla es válida")
	_check(bool(app.battle.high_contrast), "la batalla hereda high_contrast")
	var visual: Variant = app.battle.get("visual")
	_check(is_instance_valid(visual) and bool(visual.get("high_contrast")), "la vista de batalla usa la variante de alto contraste")
	var status: Dictionary = app.battle.get_status()
	_check(bool(status.get("high_contrast", false)), "el contrato de estado expone high_contrast")

	# Congelar y comparar daño/tiempos antes y después del toggle.
	app.battle.set_paused(true)
	await _frames(4)
	var before: Dictionary = app.battle.get_status()
	app.call("_toggle_high_contrast")
	await _frames(4)
	var after: Dictionary = app.battle.get_status()
	_check(bool(app.high_contrast) == false, "el toggle apaga high_contrast")
	_check(bool(app.battle.high_contrast) == false, "la batalla recibe el apagado")
	_check(bool(visual.get("high_contrast")) == false, "la vista recibe el apagado")
	_check(bool(after.get("high_contrast", true)) == false, "el estado refleja el apagado")
	_check(is_equal_approx(float(before.get("elapsed", -1.0)), float(after.get("elapsed", -2.0))), "el toggle no altera el tiempo transcurrido")
	_check(is_equal_approx(float(before.get("core", -1.0)), float(after.get("core", -2.0))), "el toggle no altera la vida del árbol")
	_check(int(before.get("seed", -1)) == int(after.get("seed", -2)), "el toggle no altera la semilla de combate")
	_check(int(before.get("enemies", -1)) == int(after.get("enemies", -2)), "el toggle no altera los enemigos")
	_check(str(before.get("damage_by_sector", [])) == str(after.get("damage_by_sector", [1])), "el toggle no altera el daño por sector")
	_check(int(before.get("total_spawned", -1)) == int(after.get("total_spawned", -2)), "el toggle no altera los spawns")
	_check(is_equal_approx(float(before.get("tree_damage_real", -1.0)), float(after.get("tree_damage_real", -2.0))), "el toggle no altera el daño real del árbol")

	# El botón de pausa permite alternarlo en combate.
	app.battle.set_paused(false)
	app.call("_toggle_pause")
	await _frames(6)
	var button: Button = app.get("run_pause_contrast_button") as Button
	_check(button != null, "la pausa ofrece el botón de contraste")
	if button != null:
		_check(button.text == "Contraste: normal", "el botón refleja el estado apagado")
		button.emit_signal("pressed")
		await _frames(4)
		_check(bool(app.high_contrast), "el botón enciende high_contrast")
		_check(button.text == "Contraste: alto", "el botón refleja el estado encendido")
		_check(bool(app.battle.high_contrast), "la batalla vuelve a la variante de alto contraste")
		var status_on: Dictionary = app.battle.get_status()
		_check(bool(status_on.get("high_contrast", false)), "el estado vuelve a exponer high_contrast")
		_check(is_equal_approx(float(before.get("core", -1.0)), float(status_on.get("core", -2.0))), "encender de nuevo no cambia la vida del árbol")

	root.remove_child(app)
	app.free()
	for file_name: String in ["expedition_profile.json", "lab_profile.json"]:
		_clean("user://" + file_name)
