extends SceneTree
## Iteración 23 · F6: i18n de la UI (catálogo completo, formatos dinámicos y contenido).
##
## El español es la fuente y queda intacto; el inglés se aplica como Translation
## del TranslationServer para los Controls con auto-traducción, y los textos
## dinámicos pasan por L10n.t(). Los nombres/descripciones de datos pasan por el
## catálogo de contenido (L10n.content / L10n.content_field).

const L10nScript = preload("res://scripts/l10n.gd")

var checks: int = 0
var failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _option("capture-dir", "").is_empty():
		await _capture_suite()
		return
	_test_catalog()
	_test_dynamic_formats()
	_test_content_catalog()
	_test_spanish_identity()
	var isolated: bool = not OS.get_environment("MOMOI_TEST_APPDATA").is_empty()
	if isolated:
		await _test_main_integration()
	else:
		print("SKIP | grupo Main: falta MOMOI_TEST_APPDATA")
	L10nScript.install("es")
	print("RESULT | %s | %d iteration 23 i18n ui checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _translate(source: String) -> String:
	return str(TranslationServer.translate(source))


func _test_catalog() -> void:
	L10nScript.install("en")
	_check(L10nScript.ui_message_count() >= 500, "el catálogo de UI cubre al menos 500 mensajes")
	var spot: Dictionary = {
		"Ajustes": "Settings",
		"Vínculo": "Bond",
		"Vacío": "Void",
		"GUARDIA LISTA": "GUARD READY",
		"¡COMBO!": "COMBO!",
		"Elegido": "Chosen",
		"Calma": "Calm",
		"Asedio": "Siege",
		"Ver desglose": "View breakdown",
		"Botín · ": "Loot · ",
		"Sin blanco": "No target",
		"JEFE · FASE 2": "BOSS · PHASE 2",
	}
	for source: String in spot.keys():
		_check(_translate(source) == str(spot[source]), "traduce «%s»" % source)


func _test_dynamic_formats() -> void:
	L10nScript.install("en")
	_check(str(L10nScript.t("Volumen: %d%%") % 80) == "Volume: 80%", "formato de volumen")
	_check(str(L10nScript.t("Vida del árbol: %d%%") % 73) == "Tree health: 73%", "formato de vida del árbol")
	_check(str(L10nScript.t("%s · Oleada %d/%d") % ["BOSS", 2, 5]) == "BOSS · Wave 2/5", "formato de oleada con jefe")
	_check(str(L10nScript.t("Oleada %d/%d") % [3, 5]) == "Wave 3/5", "formato de oleada")
	_check(str(L10nScript.t("Guardia %d %% · retiene %d/2") % [60, 1]) == "Guard 60 % · holds 1/2", "formato de guardia")
	_check(str(L10nScript.t("%d LUZ") % 12) == "12 LIGHT", "formato de luz")
	_check(str(L10nScript.t("Botín · ") + str(L10nScript.t("asigna u omite"))) != "Botín · asigna u omite", "concatenación de botín traducida")
	_check(str(L10nScript.t("Puedes preparar hasta %d guardian%s.") % [3, "s"]) == "You can prepare up to 3 guardians.", "formato de preparación")


func _test_content_catalog() -> void:
	L10nScript.install("en")
	_check(str(L10nScript.content("units", "archer", "name", "Vigía")) == "Watcher", "contenido: nombre del Vigía")
	_check(str(L10nScript.content("units", "mage", "name", "Tejedor")) == "Weaver", "contenido: nombre del Tejedor")
	_check(str(L10nScript.content_field("units", "archer", "skills", "ability:archer:volley", "Disparo")) == "Volley", "contenido: poder del Vigía")
	_check(str(L10nScript.content_field("units", "sentinel", "talents", "shield", "Amparo firme")) == "Extended Guard", "contenido: talento del Paladín")
	_check(str(L10nScript.content("enemies", "boss", "name", "Guardián de la Raíz")) == "Root Guardian", "contenido: jefe")
	_check(str(L10nScript.content("items16", "senda_weapon_archer", "name", "Arco de senda")) == "Path Bow", "contenido: arma de senda")
	_check(str(L10nScript.content("gems", "gema_filo", "name", "Gema de Filo")) == "Edge Gem", "contenido: gema de filo")
	_check(str(L10nScript.content("equipment", "balanced", "name", "Equilibrado")) == "Balanced Loadout", "contenido: preset equilibrado")
	_check(str(L10nScript.content("waves", "learning", "name", "Aprendizaje")) == "Learning to Cut", "contenido: oleada de aprendizaje")
	_check(str(L10nScript.content("units_addons", "thorn", "name", "Espinas")) == "Thorn", "contenido: añadido de espinas")
	_check(str(L10nScript.content("tree_progress16", "vitalidad", "name", "Raíces vitales")) == "Vital Roots", "contenido: rama del árbol")


func _test_spanish_identity() -> void:
	L10nScript.install("es")
	_check(str(L10nScript.t("Ajustes")) == "Ajustes", "en español t() no altera la fuente")
	_check(_translate("Defender") == "Defender", "en español la traducción estática vuelve a la fuente")
	_check(str(L10nScript.content("units", "archer", "name", "Vigía")) == "Vigía", "en español el contenido cae a la fuente")
	_check(str(L10nScript.content_field("units", "archer", "skills", "ability:archer:volley", "Disparo")) == "Disparo", "en español el contenido anidado cae a la fuente")


func _test_main_integration() -> void:
	var app: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	if str(app.get("language")) != "es":
		# El perfil de test puede conservar el idioma de una corrida de captura.
		app.call("_cycle_language")
		await process_frame
		await process_frame
	_check(str(app.get("language")) == "es", "Main arranca en español")
	var menu_button: Control = _find_button(app, "Menú")
	if menu_button != null:
		_check(str(menu_button.atr("Menú")) == "Menú", "el menú dibuja español en es")
	else:
		_check(false, "no se encontró el botón de menú")
	var units: Dictionary = app.get("unit_info")
	var archer: Dictionary = units.get("archer", {})
	_check(str(archer.get("name", "")) == "Vigía", "unit_info conserva la fuente española")
	app.call("_cycle_language")
	await process_frame
	await process_frame
	_check(str(app.get("language")) == "en", "Main cambia a inglés")
	_check(str(app.call("_language_menu_text")).contains("Language"), "el menú de ajustes muestra Language")
	if menu_button != null:
		_check(str(menu_button.atr("Menú")) == "Menu", "el menú se dibuja en inglés")
	var units_en: Dictionary = app.get("unit_info")
	var archer_en: Dictionary = units_en.get("archer", {})
	_check(str(archer_en.get("name", "")) == "Watcher", "unit_info se traduce a inglés en vivo")
	app.call("_cycle_language")
	await process_frame
	await process_frame
	var units_es: Dictionary = app.get("unit_info")
	var archer_es: Dictionary = units_es.get("archer", {})
	_check(str(archer_es.get("name", "")) == "Vigía", "unit_info vuelve al español")
	if menu_button != null:
		_check(str(menu_button.atr("Menú")) == "Menú", "el menú vuelve a dibujar español")
	app.queue_free()
	await process_frame


func _find_button(root: Node, raw_text: String) -> Control:
	for node: Node in root.find_children("*", "Button", true, false):
		var button: Control = node as Control
		if button != null and str(button.get("text")) == raw_text:
			return button
	return null


func _option(name: String, fallback: String) -> String:
	var prefix: String = "--%s=" % name
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return fallback


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _capture_suite() -> void:
	var dimensions: PackedStringArray = _option("size", "393x844").split("x")
	var viewport_size: Vector2i = Vector2i(int(dimensions[0]), int(dimensions[1]))
	var language: String = _option("lang", "es")
	var page: String = _option("page", "home")
	var mode: String = _option("armory-mode", "equipment")
	var output_dir: String = _option("capture-dir", "evidence/iteracion-23/i18n")
	if not output_dir.is_absolute_path():
		output_dir = ProjectSettings.globalize_path("res://" + output_dir)
	DirAccess.make_dir_recursive_absolute(output_dir)
	get_root().size = viewport_size
	if page == "settings":
		await _capture_settings(viewport_size, language, output_dir)
		return
	var render_viewport: SubViewport = SubViewport.new()
	render_viewport.size = viewport_size
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(render_viewport)
	await _frames(2)
	var app: Node = load("res://scenes/main.tscn").instantiate()
	render_viewport.add_child(app)
	await _frames(8)
	if str(app.get("language")) != language:
		app.call("_cycle_language")
		await _frames(4)
	app.audio.set_muted(true)
	_seed_capture_inventory(app)
	app.set_meta("refuge_armory_mode", mode)
	app.call("_open_hub_page", page)
	await _frames(10)
	var image: Image = render_viewport.get_texture().get_image()
	var file_name: String = "%s-%s-%dx%d.png" % [language, page if page != "armory" else "armory-" + mode, viewport_size.x, viewport_size.y]
	image.save_png(output_dir.path_join(file_name))
	print("CAPTURE | %s | %s | %dx%d" % [file_name, str(app.get("language")), viewport_size.x, viewport_size.y])
	if str(app.get("language")) != "es":
		app.call("_cycle_language")
		await _frames(3)
	quit(0)


func _capture_settings(viewport_size: Vector2i, language: String, output_dir: String) -> void:
	var app: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(app)
	await _frames(8)
	if str(app.get("language")) != language:
		app.call("_cycle_language")
		await _frames(4)
	app.audio.set_muted(true)
	app.call("_open_hub_page", "home")
	await _frames(8)
	var settings: Node = app.find_child("RefugeSettings", true, false)
	if settings == null:
		push_error("CAPTURE | falta RefugeSettings")
		quit(1)
		return
	(settings as Button).pressed.emit()
	await _frames(8)
	var image: Image = get_root().get_texture().get_image()
	var file_name: String = "%s-settings-%dx%d.png" % [language, viewport_size.x, viewport_size.y]
	image.save_png(output_dir.path_join(file_name))
	print("CAPTURE | %s | %s | %dx%d" % [file_name, str(app.get("language")), viewport_size.x, viewport_size.y])
	if str(app.get("language")) != "es":
		app.call("_cycle_language")
		await _frames(3)
	quit(0)


func _seed_capture_inventory(app: Node) -> void:
	var expedition: Variant = app.get("expedition")
	if not is_instance_valid(expedition):
		return
	var inventory_script: Variant = load("res://scripts/item_inventory.gd")
	var catalog: Dictionary = expedition.item_catalog
	var inventory: RefCounted = inventory_script.new(catalog, expedition.data.get("items", {}))
	var entries: Array = []
	var index: int = 0
	for definition_value: Variant in catalog.get("definitions", []):
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		entries.append({"definition_id": str(definition.get("id", "")), "rank": 1 + (index % 2), "affixes": []})
		index += 1
	if entries.is_empty():
		return
	var grant: Dictionary = inventory.call("add_loot", "i18n-capture-%d" % Time.get_ticks_usec(), {"run_id": "i18n-capture", "items": entries})
	if not bool(grant.get("accepted", false)):
		return
	var next: Dictionary = expedition.data.duplicate(true)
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
		if expedition.equipped_instance_id("archer", slot_id).is_empty():
			expedition.equip_item("archer", slot_id, str(instance.get("instance_id", "")), "i18n-equip-%s-%d" % [slot_id, Time.get_ticks_usec()])
