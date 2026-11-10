extends SceneTree
## Iteración 23 · F5: ajustes persistentes, audio con volumen, exportar/importar progreso.

const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")
const ProfileStoreScript = preload("res://scripts/profile_store.gd")
const GameAudioScript = preload("res://scripts/game_audio.gd")

var checks: int = 0
var failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_expedition_settings()
	_test_export_import_stores()
	_test_audio()
	var isolated: bool = not OS.get_environment("MOMOI_TEST_APPDATA").is_empty()
	if isolated:
		_test_main()
	else:
		print("SKIP | grupo Main: falta MOMOI_TEST_APPDATA")
	print("RESULT | %s | %d iteration 23 settings checks" % ["PASS" if failures == 0 else "FAIL", checks])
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
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute)
	if FileAccess.file_exists(path + ".bak"):
		DirAccess.remove_absolute(absolute + ".bak")
	if FileAccess.file_exists(path + ".tmp"):
		DirAccess.remove_absolute(absolute + ".tmp")


func _test_expedition_settings() -> void:
	var path: String = "user://iteration_23_settings_store.json"
	_clean(path)
	var store: RefCounted = ExpeditionStoreScript.new(path)
	var defaults: Dictionary = store.call("hub_settings")
	_check(bool(defaults.get("muted", true)) == false, "ajustes por defecto: sonido activo")
	_check(bool(defaults.get("reduced_motion", true)) == false, "ajustes por defecto: movimiento completo")
	_check(int(defaults.get("sfx_volume", -1)) == 80, "ajustes por defecto: volumen 80")

	_check(bool(store.call("set_hub_setting", "muted", true)), "set_hub_setting acepta muted")
	_check(bool(store.call("set_hub_setting", "sfx_volume", 40)), "set_hub_setting acepta volumen 40")
	_check(not bool(store.call("set_hub_setting", "sfx_volume", 140)), "volumen 140 rechazado")
	_check(not bool(store.call("set_hub_setting", "sfx_volume", "40")), "volumen de texto rechazado")
	_check(not bool(store.call("set_hub_setting", "unknown", true)), "ajuste desconocido rechazado")
	_check(not bool(store.call("set_hub_setting", "reduced_motion", 1)), "reduced_motion no booleano rechazado")

	var reloaded: RefCounted = ExpeditionStoreScript.new(path)
	var saved: Dictionary = reloaded.call("hub_settings")
	_check(bool(saved.get("muted", false)) == true, "muted persiste en disco")
	_check(int(saved.get("sfx_volume", -1)) == 40, "volumen 40 persiste en disco")
	_check(int(reloaded.call("hub_state").get("version", -1)) == 1, "el hub conserva versión 1")

	# Un guardado antiguo sin la clave settings sigue siendo válido y recibe defaults.
	var legacy: RefCounted = ExpeditionStoreScript.new(path)
	legacy.data["hub"].erase("settings")
	_check(bool(legacy.call("_commit", legacy.data)), "guardado sin settings sigue siendo válido")
	var legacy_reload: RefCounted = ExpeditionStoreScript.new(path)
	_check(int(legacy_reload.call("hub_settings").get("sfx_volume", -1)) == 80, "hub antiguo recibe settings por defecto")

	# Dificultad y ajustes conviven.
	_check(bool(legacy_reload.call("set_difficulty", "asedio")), "set_difficulty sigue funcionando")
	_check(str(legacy_reload.call("hub_state").get("difficulty", "")) == "asedio", "dificultad y ajustes persisten juntos")
	_check(int(legacy_reload.call("hub_settings").get("sfx_volume", -1)) == 80, "dificultad no borra ajustes")
	_clean(path)


func _test_export_import_stores() -> void:
	var path_a: String = "user://iteration_23_settings_a.json"
	var path_b: String = "user://iteration_23_settings_b.json"
	_clean(path_a)
	_clean(path_b)
	var store_a: RefCounted = ExpeditionStoreScript.new(path_a)
	store_a.call("set_difficulty", "asedio")
	store_a.call("set_hub_setting", "sfx_volume", 60)
	store_a.call("set_hub_hint", "hub_tips_v1", true)
	var payload: Dictionary = store_a.call("export_payload")
	_check(str(payload.get("format", "")) == "momoi-expedition", "export_payload usa formato momoi-expedition")
	_check(bool(store_a.call("validate_payload", payload)), "payload de expedición válido")
	var store_b: RefCounted = ExpeditionStoreScript.new(path_b)
	_check(bool(store_b.call("import_payload", payload)), "import_payload acepta el progreso")
	var imported: Dictionary = store_b.call("hub_state")
	_check(str(imported.get("difficulty", "")) == "asedio", "la dificultad importada se conserva")
	_check(int(store_b.call("hub_settings").get("sfx_volume", -1)) == 60, "el volumen importado se conserva")
	_check(bool(store_b.call("hub_state").get("hints", {}).get("hub_tips_v1", false)), "los hints importados se conservan")
	_check(not bool(store_b.call("validate_payload", {"format": "otro", "format_version": 1})), "formato ajeno rechazado")
	_check(not bool(store_b.call("validate_payload", {"format": "momoi-expedition", "format_version": 9, "data": {}})), "versión futura rechazada")
	var broken: Dictionary = payload.duplicate(true)
	broken["data"]["light"] = -5
	_check(not bool(store_b.call("import_payload", broken)), "expedición con luz negativa rechazada")

	var profile_a: RefCounted = ProfileStoreScript.new("user://iteration_23_settings_profile_a.json")
	var profile_payload: Dictionary = profile_a.call("export_payload")
	_check(str(profile_payload.get("format", "")) == "momoi-profile", "export_payload usa formato momoi-profile")
	_check(bool(profile_a.call("validate_payload", profile_payload)), "payload de perfil válido")
	_clean("user://iteration_23_settings_profile_a.json")
	_clean("user://iteration_23_settings_profile_b.json")
	_clean(path_a)
	_clean(path_b)


func _test_audio() -> void:
	var audio: Node = GameAudioScript.new()
	root.add_child(audio)
	_check(int(audio.call("sfx_volume")) == 80, "audio arranca en 80")
	audio.call("set_sfx_volume", 0)
	audio.call("play_cue", "ui")
	_check(int(audio.get("played_count")) == 0, "volumen 0 no reproduce efectos")
	audio.call("set_sfx_volume", 40)
	_check(int(audio.call("sfx_volume")) == 40, "set_sfx_volume aplica 40")
	audio.call("play_cue", "ui")
	_check(int(audio.get("played_count")) == 1, "volumen 40 reproduce efectos")
	audio.call("set_muted", true)
	audio.call("play_cue", "hit")
	_check(int(audio.get("played_count")) == 1, "mute detiene la reproducción")
	audio.call("set_muted", false)
	var voices: Array = audio.get("_voices")
	_check(voices.size() == 8, "el audio mantiene 8 voces")
	if not voices.is_empty():
		var expected: float = -15.0 + linear_to_db(0.4)
		_check(is_equal_approx(float((voices[0] as AudioStreamPlayer).volume_db), expected), "el volumen se aplica a las voces")
	audio.call("set_sfx_volume", 140)
	_check(int(audio.call("sfx_volume")) == 100, "volumen fuera de rango se recorta a 100")
	root.remove_child(audio)
	audio.free()


func _test_main() -> void:
	var expedition_path: String = "user://expedition_profile.json"
	var lab_path: String = "user://lab_profile.json"
	var preview_expedition: String = "user://preview_expedition_profile.json"
	var preview_lab: String = "user://preview_lab_profile.json"
	for path: String in [expedition_path, lab_path, preview_expedition, preview_lab]:
		_clean(path)

	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	var main: Node = scene
	_check(main.has_method("_set_sfx_volume"), "Main expone _set_sfx_volume")
	main.call("_set_sfx_volume", 30)
	_check(int(main.get("sfx_volume")) == 30, "_set_sfx_volume cambia el valor")
	var reload: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(int(reload.call("hub_settings").get("sfx_volume", -1)) == 30, "el volumen de Main persiste en el refugio")

	var muted_before: bool = bool(main.get("muted"))
	main.call("_toggle_sound")
	_check(bool(main.get("muted")) != muted_before, "_toggle_sound alterna")
	var reload_after_sound: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(bool(reload_after_sound.call("hub_settings").get("muted", not bool(main.get("muted")))) == bool(main.get("muted")), "el sonido persiste")

	var motion_before: bool = bool(main.get("reduced_motion"))
	main.call("_toggle_motion")
	_check(bool(main.get("reduced_motion")) != motion_before, "_toggle_motion alterna")
	var reload_after_motion: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(bool(reload_after_motion.call("hub_settings").get("reduced_motion", not bool(main.get("reduced_motion")))) == bool(main.get("reduced_motion")), "el movimiento persiste")

	var expedition_before_export: Variant = main.get("expedition")
	expedition_before_export.call("set_difficulty", "asedio")
	var payload: Dictionary = main.call("build_progress_payload")
	_check(str(payload.get("format", "")) == "momoi-progress", "Main genera formato momoi-progress")
	_check(bool(main.call("validate_progress_payload", payload)), "Main valida su propio payload")
	_check(not bool(main.call("validate_progress_payload", {"format": "momoi-progress"})), "Main rechaza payload incompleto")

	var export_path: String = ProjectSettings.globalize_path("user://iteration_23_settings_export.json")
	if FileAccess.file_exists(export_path):
		DirAccess.remove_absolute(export_path)
	var export_response: Dictionary = main.call("export_progress_to", export_path)
	_check(bool(export_response.get("accepted", false)), "export_progress_to escribe el archivo")
	_check(FileAccess.file_exists(export_path), "el archivo exportado existe")
	var read_back: Variant = JSON.parse_string(FileAccess.get_file_as_string(export_path))
	_check(read_back is Dictionary and bool(main.call("validate_progress_payload", read_back)), "el archivo exportado se puede validar")

	# Cambiar el estado y restaurarlo desde el archivo.
	var expedition: Variant = main.get("expedition")
	expedition.call("set_difficulty", "calma")
	var import_response: Dictionary = main.call("import_progress_from", export_path)
	_check(bool(import_response.get("accepted", false)), "import_progress_from acepta el archivo")
	_check(str(expedition.call("hub_state").get("difficulty", "")) == "asedio", "la importación restaura la dificultad anterior")
	_check(int(expedition.call("hub_settings").get("sfx_volume", -1)) == 30, "la importación restaura el volumen")

	DirAccess.remove_absolute(export_path)
	root.remove_child(scene)
	scene.free()
	for path: String in [expedition_path, lab_path, preview_expedition, preview_lab]:
		_clean(path)
