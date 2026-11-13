extends SceneTree
## Iteración 27 · Registro de defensas.
## Contratos de ExpeditionStore (historial v1, tope 10, validación y migración) y
## sección «Últimas defensas» en el Códice con Main real (perfil aislado).
## Comando:
##   MOMOI_TEST_APPDATA=<temp> APPDATA=<temp> godot --headless --path . --script res://tests/iteration_27_history.gd

const StoreScript = preload("res://scripts/expedition_store.gd")
const STORE_PATH: String = "user://iteration_27_history_store.json"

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


func _clean_store(path: String) -> void:
	var global_file: String = ProjectSettings.globalize_path(path)
	for suffix: String in ["", ".bak", ".tmp", ".pending_reward.json"]:
		DirAccess.remove_absolute(global_file + suffix)


func _payload(run_id: String, won: bool, completed: Array, elapsed: float, kills: int, difficulty_id: String, sanctuary_id: String = "glade") -> Dictionary:
	return {
		"run_id": run_id,
		"won": won,
		"elapsed": elapsed,
		"kills": kills,
		"completed_chapter_numbers": completed,
		"difficulty": {"id": difficulty_id},
		"sanctuary_id": sanctuary_id
	}


func _run() -> void:
	_test_store_history()
	await _test_history_ui()
	print("RESULT | %s | %d iteration 27 history checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)


# --- A. Contratos del historial en ExpeditionStore -------------------------

func _test_store_history() -> void:
	_clean_store(STORE_PATH)
	var store: Variant = StoreScript.new(STORE_PATH)
	_check(int(store.data.get("version", 0)) == 4, "perfil nuevo usa schema 4")
	_check(store.data.get("history") is Array, "perfil nuevo incluye la clave history")
	var initial: Variant = store.run_history()
	_check(initial is Array and (initial as Array).is_empty(), "historial vacío al inicio")

	var first: Dictionary = store.award_run_result("iter27-run-1", _payload("iter27-run-1", false, [1, 2], 151.4, 96, "asedio"))
	_check(bool(first.get("accepted", false)), "derrota registrada y recompensada")
	var history: Array = store.run_history()
	_check(history.size() == 1, "historial con una entrada")
	var entry: Dictionary = history[0] if not history.is_empty() else {}
	_check(str(entry.get("run_id", "")) == "iter27-run-1", "la entrada guarda el run_id")
	_check(entry.get("won") is bool and not bool(entry.get("won", true)), "la entrada guarda la derrota")
	_check(str(entry.get("difficulty", "")) == "asedio", "la entrada guarda la dificultad")
	_check(int(entry.get("chapter", 0)) == 3, "derrota registra el capítulo alcanzado (3)")
	_check(int(entry.get("kills", 0)) == 96, "la entrada guarda las amenazas vencidas")
	_check(absf(float(entry.get("elapsed_s", 0.0)) - 151.4) <= 0.05, "la entrada guarda el tiempo")
	_check(int(entry.get("light", -1)) >= 0, "la entrada guarda la luz concedida")
	_check(int(entry.get("at", 0)) > 1_600_000_000, "la entrada guarda la fecha unix")
	_check(str(entry.get("sanctuary_id", "")) == "glade", "la entrada guarda el santuario")

	var duplicate: Dictionary = store.award_run_result("iter27-run-1", _payload("iter27-run-1", true, [1, 2, 3], 200.0, 162, "marcha"))
	_check(not bool(duplicate.get("accepted", true)), "una recompensa duplicada no se registra")
	_check((store.run_history() as Array).size() == 1, "el duplicado no agranda el historial")

	var win: Dictionary = store.award_run_result("iter27-run-2", _payload("iter27-run-2", true, [1, 2, 3], 200.2, 162, "marcha"))
	_check(bool(win.get("accepted", false)), "victoria registrada")
	var after_win: Array = store.run_history()
	_check(after_win.size() == 2, "el historial suma la victoria")
	if after_win.size() == 2:
		_check(str(after_win[0].get("run_id", "")) == "iter27-run-2", "la entrada más reciente queda primero")
		_check(int(after_win[0].get("chapter", 0)) == 3, "la victoria registra el capítulo 3 completado")

	for index: int in range(3, 13):
		var run_id: String = "iter27-run-%d" % index
		store.award_run_result(run_id, _payload(run_id, index % 2 == 0, [1], 60.0 + float(index), 10 + index, "calma"))
	var capped: Array = store.run_history()
	_check(capped.size() == 10, "el historial se limita a 10 entradas")
	if capped.size() == 10:
		_check(str(capped[0].get("run_id", "")) == "iter27-run-12", "el tope conserva la más reciente")
		_check(str(capped[9].get("run_id", "")) == "iter27-run-3", "el tope descarta la más vieja")

	var reloaded: Variant = StoreScript.new(STORE_PATH)
	var persisted: Array = reloaded.run_history()
	_check(persisted.size() == 10, "el historial persiste en el JSON")
	if not persisted.is_empty():
		_check(str(persisted[0].get("run_id", "")) == "iter27-run-12", "la persistencia conserva el orden")

	var base: Dictionary = reloaded.data.duplicate(true)
	var bad_difficulty: Array = (base["history"] as Array).duplicate(true)
	bad_difficulty[0]["difficulty"] = "imposible"
	var invalid_difficulty: Dictionary = base.duplicate(true)
	invalid_difficulty["history"] = bad_difficulty
	_check(not reloaded.valid_profile(invalid_difficulty), "valid_profile rechaza dificultad inválida en el historial")

	var missing_chapter: Array = (base["history"] as Array).duplicate(true)
	missing_chapter[0].erase("chapter")
	var invalid_missing: Dictionary = base.duplicate(true)
	invalid_missing["history"] = missing_chapter
	_check(not reloaded.valid_profile(invalid_missing), "valid_profile rechaza entradas sin capítulo")

	var bad_chapter: Array = (base["history"] as Array).duplicate(true)
	bad_chapter[0]["chapter"] = 9
	var invalid_chapter: Dictionary = base.duplicate(true)
	invalid_chapter["history"] = bad_chapter
	_check(not reloaded.valid_profile(invalid_chapter), "valid_profile rechaza capítulos fuera de rango")

	var not_array: Dictionary = base.duplicate(true)
	not_array["history"] = {}
	_check(not reloaded.valid_profile(not_array), "valid_profile rechaza history que no es lista")

	var too_many: Array = []
	for index: int in range(0, 11):
		var copy: Dictionary = (base["history"] as Array)[0].duplicate(true)
		copy["run_id"] = "iter27-extra-%d" % index
		too_many.append(copy)
	var invalid_long: Dictionary = base.duplicate(true)
	invalid_long["history"] = too_many
	_check(not reloaded.valid_profile(invalid_long), "valid_profile rechaza más de 10 entradas")

	_clean_store(STORE_PATH)
	var legacy: Dictionary = base.duplicate(true)
	legacy.erase("history")
	var legacy_file: FileAccess = FileAccess.open(STORE_PATH, FileAccess.WRITE)
	_check(legacy_file != null, "se puede escribir un perfil legado sin history")
	if legacy_file != null:
		legacy_file.store_string(JSON.stringify(legacy, "\t"))
		legacy_file.close()
	var migrated: Variant = StoreScript.new(STORE_PATH)
	_check(not bool(migrated.read_only), "un perfil sin history carga sin modo de solo lectura")
	_check(migrated.data.get("history") is Array, "la migración rellena la clave history")
	_check((migrated.run_history() as Array).is_empty(), "la migración deja el historial vacío")
	_clean_store(STORE_PATH)


# --- B. Sección del Códice con Main real (perfil aislado) ------------------

func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	return not marker.is_empty() and OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/")


func _test_history_ui() -> void:
	if not _require_temp_profile():
		print("SKIP | UI del historial: falta MOMOI_TEST_APPDATA/APPDATA temporal")
		return
	for file_name: String in ["expedition_profile.json", "lab_profile.json"]:
		var global_file: String = ProjectSettings.globalize_path("user://" + file_name)
		for suffix: String in ["", ".bak", ".pending_reward.json"]:
			DirAccess.remove_absolute(global_file + suffix)
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	var first: Dictionary = app.expedition.award_run_result("iter27-ui-1", _payload("iter27-ui-1", false, [1], 75.0, 40, "marcha"))
	_check(bool(first.get("accepted", false)), "UI: la app registra la primera defensa")
	var second: Dictionary = app.expedition.award_run_result("iter27-ui-2", _payload("iter27-ui-2", true, [1, 2, 3], 200.0, 150, "asedio"))
	_check(bool(second.get("accepted", false)), "UI: la app registra la segunda defensa")
	root.size = Vector2i(393, 844)
	await _frames(6)
	app.show_hub()
	await _frames(10)
	app._open_hub_page("collection")
	await _frames(12)
	var section: Node = app.find_child("RefugeHistorySection", true, false)
	_check(section != null, "el Códice muestra la sección de últimas defensas")
	var rows: Array = app.find_children("RefugeHistoryRow_*", "Label", true, false)
	_check(rows.size() == 2, "el Códice lista las dos defensas")
	var joined: String = ""
	for row_node: Node in rows:
		joined += (row_node as Label).text + "\n"
	_check(joined.contains("Victoria"), "la fila de victoria usa el idioma activo")
	_check(joined.contains("Derrota"), "la fila de derrota usa el idioma activo")
	_check(joined.contains("Capítulo 3"), "la fila muestra el capítulo alcanzado")
	_check(joined.contains("03:20"), "la fila muestra el tiempo de la victoria")
	_check(joined.contains("+15 luz") or joined.contains("+2 luz"), "la fila muestra la luz concedida")

	app._cycle_language()
	await _frames(10)
	app._open_hub_page("collection")
	await _frames(12)
	var english_found: bool = false
	for label: Node in app.find_children("", "Label", true, false):
		if (label as Label).text.contains("RECENT DEFENSES"):
			english_found = true
	_check(english_found, "en inglés el historial se titula RECENT DEFENSES")
	var english_rows: Array = app.find_children("RefugeHistoryRow_*", "Label", true, false)
	var english_joined: String = ""
	for row_node: Node in english_rows:
		english_joined += (row_node as Label).text + "\n"
	_check(english_joined.contains("Victory") and english_joined.contains("Chapter 3"), "las filas también se traducen al inglés")
	app._cycle_language()
	await _frames(10)

	var defender: Button = app.find_child("RefugeDefender", true, false) as Button
	if defender != null:
		_check(Rect2(Vector2.ZERO, Vector2(393, 844)).encloses(defender.get_global_rect()), "el historial no desplaza al Defender fuera de pantalla")
	await _frames(2)
	root.remove_child(app)
	app.free()
