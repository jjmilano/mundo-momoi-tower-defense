extends SceneTree
## Iteración 23 · F6: i18n ES/EN (núcleo, catálogos y persistencia del idioma).
##
## El español es la fuente. El inglés se instala como Translation en el
## TranslationServer, así los Controls con auto-traducción se dibujan traducidos
## sin cambiar su texto crudo. Los textos dinámicos se traducen a través de L10n.

const L10nScript = preload("res://scripts/l10n.gd")
const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")

var checks: int = 0
var failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_l10n_core()
	_test_catalogs()
	_test_hub_language_setting()
	var isolated: bool = not OS.get_environment("MOMOI_TEST_APPDATA").is_empty()
	if isolated:
		_test_main_language()
	else:
		print("SKIP | grupo Main: falta MOMOI_TEST_APPDATA")
	# Dejar el servidor en español para no contaminar el resto de la corrida.
	L10nScript.install("es")
	print("RESULT | %s | %d iteration 23 i18n checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _clean(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(absolute + suffix)


func _test_l10n_core() -> void:
	_check(str(L10nScript.default_language()) == "es", "idioma fuente por defecto: español")
	var supported: Array[String] = L10nScript.supported_languages()
	_check(supported.size() == 2 and supported[0] == "es" and supported[1] == "en", "se soportan es y en")
	_check(bool(L10nScript.is_supported("en")), "is_supported acepta en")
	_check(not bool(L10nScript.is_supported("fr")), "is_supported rechaza fr")
	_check(str(L10nScript.normalize("EN")) == "en", "normalize acepta EN")
	_check(str(L10nScript.normalize("es-419")) == "es", "normalize acepta es-419")
	_check(str(L10nScript.normalize("fr")) == "es", "normalize cae al español con idiomas no soportados")
	_check(str(L10nScript.normalize("")) == "es", "normalize de vacío cae al español")
	_check(str(L10nScript.language_name("en")) == "English", "language_name en")
	_check(str(L10nScript.language_name("es")) == "Español", "language_name es")
	_check(str(L10nScript.active_language()) == "es", "el idioma activo arranca en español")
	_check(str(L10nScript.content("items16", "senda_weapon_archer", "name", "Fuente")) == "Fuente", "content() cae a la fuente sin inglés activo aunque el SO no sea español")

	_check(str(L10nScript.install("en")) == "en", "install devuelve en")
	_check(TranslationServer.get_locale().begins_with("en"), "install fija el locale global en inglés")
	_check(str(TranslationServer.translate("Defender")) == "Defend", "TranslationServer traduce Defender")
	_check(str(TranslationServer.translate("Volver al refugio")) == "Back to the refuge", "TranslationServer traduce Volver al refugio")
	_check(str(L10nScript.t("Defender")) == "Defend", "t() traduce mensajes de UI")
	_check(str(L10nScript.t("Este mensaje no existe")) == "Este mensaje no existe", "t() cae a la fuente si falta la traducción")

	_check(str(L10nScript.install("es")) == "es", "install devuelve es")
	_check(not TranslationServer.get_locale().begins_with("en"), "install fija el locale global en español")
	_check(str(L10nScript.t("Defender")) == "Defender", "en español t() devuelve la fuente")
	_check(str(TranslationServer.translate("Defender")) == "Defender", "volver a español retira la traducción estática")

	_check(bool(ProjectSettings.get_setting("internationalization/rendering/root_node_auto_translate", false)), "la auto-traducción del árbol está activa")
	# Sin idioma inglés activo, el contenido no traduce y cae a la fuente.
	_check(str(L10nScript.content("items16", "senda_weapon_archer", "name", "Espada fuente")) == "Espada fuente", "content() cae a la fuente sin inglés activo")


func _test_catalogs() -> void:
	_check(bool(L10nScript.load_catalogs(true)), "carga de catálogos correcta")
	_check(bool(L10nScript.ui_catalog_valid()), "catálogo de UI válido")
	_check(bool(L10nScript.content_catalog_valid()), "catálogo de contenido válido")
	_check(int(L10nScript.ui_message_count()) >= 30, "el catálogo de UI tiene al menos 30 mensajes")
	L10nScript.install("en")
	_check(str(L10nScript.content("items16", "__pieza_inexistente__", "name", "Fuente")) == "Fuente", "content() cae a la fuente para ids desconocidos")
	_check(L10nScript.content_entry("items16", "__pieza_inexistente__").is_empty(), "content_entry devuelve {} para ids desconocidos")
	# Un campo traducible del contenido puede no existir todavía: la fuente manda.
	_check(str(L10nScript.content("items16", "senda_weapon_archer", "name", "Espada fuente")) is String, "content() siempre devuelve texto")
	L10nScript.install("es")


func _test_hub_language_setting() -> void:
	var path: String = "user://iteration_23_i18n_store.json"
	_clean(path)
	var store: RefCounted = ExpeditionStoreScript.new(path)
	_check(str(store.call("hub_settings").get("language", "")) == "es", "el hub arranca en español")
	_check(bool(store.call("set_hub_setting", "language", "en")), "set_hub_setting acepta en")
	_check(not bool(store.call("set_hub_setting", "language", "fr")), "set_hub_setting rechaza fr")
	_check(not bool(store.call("set_hub_setting", "language", 7)), "set_hub_setting rechaza un idioma que no es texto")
	var reloaded: RefCounted = ExpeditionStoreScript.new(path)
	_check(str(reloaded.call("hub_settings").get("language", "")) == "en", "el idioma persiste en disco")
	_check(int(reloaded.call("hub_state").get("version", -1)) == 1, "el hub conserva su versión")

	# Un hub guardado sin la clave language sigue siendo válido y recibe español.
	var legacy: RefCounted = ExpeditionStoreScript.new(path)
	legacy.data["hub"]["settings"].erase("language")
	_check(bool(legacy.call("_commit", legacy.data)), "un hub sin language sigue siendo válido")
	var legacy_reload: RefCounted = ExpeditionStoreScript.new(path)
	_check(str(legacy_reload.call("hub_settings").get("language", "")) == "es", "un hub antiguo recibe idioma por defecto")

	# El idioma viaja con el progreso exportado.
	var payload: Dictionary = legacy_reload.call("export_payload")
	var other: RefCounted = ExpeditionStoreScript.new("user://iteration_23_i18n_store_b.json")
	_check(bool(other.call("import_payload", payload)), "el progreso con idioma se importa")
	_check(str(other.call("hub_settings").get("language", "")) == "es", "el idioma importado se conserva")
	_check(bool(other.call("set_hub_setting", "language", "en")), "el hub importado acepta cambiar a en")
	_clean("user://iteration_23_i18n_store.json")
	_clean("user://iteration_23_i18n_store_b.json")


func _test_main_language() -> void:
	var expedition_path: String = "user://expedition_profile.json"
	var lab_path: String = "user://lab_profile.json"
	for path: String in [expedition_path, lab_path, "user://preview_expedition_profile.json", "user://preview_lab_profile.json"]:
		_clean(path)

	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	var main: Node = scene
	_check(main.has_method("_cycle_language"), "Main expone _cycle_language")
	_check(str(main.get("language")) == "es", "Main arranca en español")
	_check(str(main.call("_language_menu_text")) == "Idioma: Español", "el menú muestra el idioma actual")

	main.call("_cycle_language")
	_check(str(main.get("language")) == "en", "_cycle_language cambia a inglés")
	_check(TranslationServer.get_locale().begins_with("en"), "Main instala el idioma en el servidor")
	_check(str(main.tr("Defender")) == "Defend", "los textos de la UI se traducen vía auto-traducción")
	_check(str(main.call("_language_menu_text")) == "Language: English", "el menú refleja el cambio de idioma")
	var reload: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(str(reload.call("hub_settings").get("language", "")) == "en", "el idioma de Main persiste en el refugio")
	_check(not bool(reload.call("set_hub_setting", "language", "de")), "el guardado del refugio sigue rechazando idiomas no soportados")

	main.call("_cycle_language")
	_check(str(main.get("language")) == "es", "_cycle_language vuelve a español")
	_check(not TranslationServer.get_locale().begins_with("en"), "volver a español retira la traducción activa")
	_check(str(main.tr("Defender")) == "Defender", "los textos de la UI vuelven a español")

	# Exportar en inglés e importar re-aplica el idioma del archivo.
	main.call("_cycle_language")
	var payload: Dictionary = main.call("build_progress_payload")
	_check(bool(main.call("validate_progress_payload", payload)), "el payload de progreso con idioma es válido")
	var export_path: String = ProjectSettings.globalize_path("user://iteration_23_i18n_progress.json")
	if FileAccess.file_exists(export_path):
		DirAccess.remove_absolute(export_path)
	var export_response: Dictionary = main.call("export_progress_to", export_path)
	_check(bool(export_response.get("accepted", false)), "el progreso con idioma se exporta")
	main.call("_cycle_language")  # vuelve a español
	_check(str(main.get("language")) == "es", "el estado previo a importar es español")
	var import_response: Dictionary = main.call("import_progress_from", export_path)
	_check(bool(import_response.get("accepted", false)), "el progreso con idioma se importa en Main")
	_check(str(main.get("language")) == "en", "importar re-aplica el idioma del progreso")
	_check(TranslationServer.get_locale().begins_with("en"), "importar re-instala la traducción")

	DirAccess.remove_absolute(export_path)
	root.remove_child(scene)
	scene.free()
	for path: String in [expedition_path, lab_path, "user://preview_expedition_profile.json", "user://preview_lab_profile.json"]:
		_clean(path)
