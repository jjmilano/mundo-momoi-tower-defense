extends SceneTree
## Iteración 26 · R11: onboarding de tres pasos la primera vez que se pulsa Defender.
## Cubre contrato estático, persistencia en hub.hints, export/import y la UI real
## con Main y perfil aislado (320x568 y 393x844). Comando:
##   MOMOI_TEST_APPDATA=<temp> APPDATA=<temp> godot --headless --path . --script res://tests/iteration_26_onboarding.gd

const StoreScript = preload("res://scripts/expedition_store.gd")
const OnboardingScript = preload("res://scripts/combat_onboarding.gd")
const L10nScript = preload("res://scripts/l10n.gd")
const STORE_PATH: String = "user://iteration_26_onboarding_store.json"
const IMPORTED_PATH: String = "user://iteration_26_onboarding_imported.json"
const ATTEMPTS_PATH: String = "user://iteration_26_onboarding_attempts.json"
const PROFILE_FILES: Array[String] = ["expedition_profile.json", "lab_profile.json"]
const STEP_TEXTS: Dictionary = {
	"Primera defensa": "First defense",
	"Apunta con el ratón o el dedo: el árbol dispara donde tocas.": "Aim with the mouse or your finger: the tree shoots where you touch.",
	"Los guardianes atacan solos. Tú eliges a quién darle los poderes.": "Guardians attack on their own. You choose who gets the powers.",
	"Pausa con Esc o con el botón de menú cuando quieras.": "Pause with Esc or the menu button whenever you want.",
	"Siguiente": "Next",
	"Entendido": "Got it",
}

var failures: Array[String] = []
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_contract()
	_test_store_persistence()
	_test_catalog()
	await _test_ui()
	print("RESULT | %s | %d iteration 26 onboarding checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS | " if ok else "FAIL | ") + label)
	if not ok:
		failures.append(label)


func _frames(count: int = 5) -> void:
	for index: int in range(count):
		await process_frame


func _click_at(point: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)


func _click(button: Button) -> void:
	await _click_at(button.get_global_rect().get_center())


func _remove_file(path: String) -> void:
	var global_path: String = ProjectSettings.globalize_path(path)
	DirAccess.remove_absolute(global_path)
	DirAccess.remove_absolute(global_path + ".bak")


func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		push_error("ONBOARD26 | se requiere MOMOI_TEST_APPDATA y APPDATA apuntando al mismo perfil temporal")
		return false
	return true


# --- A. Contrato del onboarding -------------------------------------------

func _test_contract() -> void:
	_check(OnboardingScript.HINT_KEY == "combat_onboarding_v1", "clave de hint estable")
	_check(int(OnboardingScript.STEP_COUNT) == 3, "tres pasos declarados")
	_check(OnboardingScript.should_show_for(false, 0), "se muestra si nunca jugó ni descartó")
	_check(not OnboardingScript.should_show_for(true, 0), "no se muestra tras descartarlo")
	_check(not OnboardingScript.should_show_for(false, 1), "no se muestra a quien ya completó una incursión")
	_check(not OnboardingScript.should_show_for(true, 9), "no se muestra si ya jugó y lo descartó")
	_check(not OnboardingScript.should_show(null), "sin store no se muestra")


# --- B. Persistencia en ExpeditionStore y export/import -------------------

func _test_store_persistence() -> void:
	for path: String in [STORE_PATH, IMPORTED_PATH, ATTEMPTS_PATH]:
		_remove_file(path)
	var store: Variant = StoreScript.new(STORE_PATH)
	_check(OnboardingScript.should_show(store), "el perfil nuevo dispara la guía")
	_check(store.set_hub_hint(OnboardingScript.HINT_KEY, true), "el descarte se guarda como hint")
	_check(not OnboardingScript.should_show(store), "tras descartarlo no vuelve a mostrarse")
	var reloaded: Variant = StoreScript.new(STORE_PATH)
	_check(bool(reloaded.hub_state().get("hints", {}).get(OnboardingScript.HINT_KEY, false)), "el hint persiste en JSON")
	_check(not OnboardingScript.should_show(reloaded), "el perfil recargado conserva el descarte")
	var payload: Dictionary = reloaded.export_payload()
	var imported: Variant = StoreScript.new(IMPORTED_PATH)
	_check(imported.import_payload(payload), "el progreso exportado se importa")
	_check(not OnboardingScript.should_show(imported), "tras importar/exportar la guía no reaparece")
	var attempts_store: Variant = StoreScript.new(ATTEMPTS_PATH)
	attempts_store.data["attempts"] = 2
	_check(not OnboardingScript.should_show(attempts_store), "un perfil con intentos completados no ve la guía")
	for path: String in [STORE_PATH, IMPORTED_PATH, ATTEMPTS_PATH]:
		_remove_file(path)


# --- C. Catálogo ES/EN -----------------------------------------------------

func _test_catalog() -> void:
	_check(L10nScript.load_catalogs(), "catálogos de localización cargados")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/locale/ui_en.json"))
	var messages: Dictionary = {}
	if parsed is Dictionary:
		messages = (parsed as Dictionary).get("messages", {})
	for source: String in STEP_TEXTS.keys():
		_check(messages.has(source), "el catálogo EN cubre: " + source)
		_check(str(messages.get(source, "")) == str(STEP_TEXTS[source]), "traducción EN correcta: " + source)
	var previous: String = L10nScript.active_language()
	L10nScript.install("en")
	for source: String in STEP_TEXTS.keys():
		_check(L10nScript.t(source) == str(STEP_TEXTS[source]), "L10n.t traduce a EN: " + source)
	L10nScript.install("es")
	_check(L10nScript.t("Primera defensa") == "Primera defensa", "L10n.t respeta el español fuente")
	L10nScript.install(previous)


# --- D. UI real con Main ---------------------------------------------------

func _delete_profiles() -> void:
	for file_name: String in PROFILE_FILES:
		_remove_file("user://" + file_name)


func _new_app() -> Variant:
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	root.size = Vector2i(320, 568)
	await _frames(10)
	app.show_hub()
	await _frames(10)
	return app


func _press_defender(app: Variant) -> void:
	app.selected_team = ["sentinel", "archer"]
	var defender: Button = app.find_child("RefugeDefender", true, false) as Button
	_check(defender != null, "Defender identificable en el hub")
	if defender != null:
		await _click(defender)
	await _frames(20)


func _test_ui() -> void:
	if not _require_temp_profile():
		quit(2)
		return
	_delete_profiles()
	var app: Variant = await _new_app()
	var build_view := Rect2(Vector2.ZERO, Vector2(320, 568))
	_check(app.screen == "hub", "el refugio es la pantalla inicial")
	await _press_defender(app)
	_check(app.screen == "battle", "Defender inicia la primera defensa")
	var onboarding: Control = app.combat_onboarding
	_check(is_instance_valid(onboarding), "la guía aparece la primera vez que se pulsa Defender")
	if is_instance_valid(onboarding):
		_check(onboarding.visible, "la guía es visible al entrar en combate")
		var status: Dictionary = onboarding.call("get_status")
		_check(int(status.get("steps", 0)) == 3, "la guía declara tres pasos")
		_check(int(status.get("current_step", -1)) == 0, "empieza en el primer paso")
		_check(int(status.get("visible_steps", 0)) == 1, "solo hay un paso visible a la vez")
		_check(str(status.get("text", "")).begins_with("Apunta con el ratón o el dedo"), "el primer paso enseña a apuntar")
		var panel: Control = app.find_child("CombatOnboardingPanel", true, false) as Control
		_check(panel != null, "la tarjeta del onboarding está en el árbol")
		if panel != null:
			var panel_rect: Rect2 = panel.get_global_rect()
			_check(build_view.encloses(panel_rect), "la tarjeta cabe en 320x568")
			_check(not panel_rect.has_point(Vector2(160, 284)), "la tarjeta no tapa el centro del árbol")
			_check(panel_rect.position.y > 284.0, "la tarjeta queda bajo el árbol en retrato")
		var counter: Label = app.find_child("CombatOnboardingCounter", true, false) as Label
		_check(counter != null and counter.text == "1/3", "el contador empieza en 1/3")
		# La guía no bloquea el combate: un clic en la arena sigue llegando al árbol.
		_check(not bool(app.battle.get("manual_aim_valid")), "la mira arranca sin fijar")
		await _click_at(Vector2(160, 284))
		_check(bool(app.battle.get("manual_aim_valid")), "un clic en la arena apunta el árbol con la guía visible")
		_check(bool(app.battle.get("running")), "el combate sigue en marcha con la guía visible")
		_check(is_instance_valid(app.combat_onboarding), "la guía no se descarta sola al tocar la arena")
		var next_button: Button = app.find_child("CombatOnboardingNext", true, false) as Button
		_check(next_button != null, "el botón Siguiente existe")
		if next_button != null:
			await _click(next_button)
			status = app.combat_onboarding.call("get_status")
			_check(int(status.get("current_step", -1)) == 1, "Siguiente avanza al paso 2")
			_check(str(status.get("text", "")).begins_with("Los guardianes atacan solos"), "el paso 2 explica los guardianes")
			_check(counter.text == "2/3", "el contador pasa a 2/3")
			await _click(next_button)
			status = app.combat_onboarding.call("get_status")
			_check(int(status.get("current_step", -1)) == 2, "Siguiente avanza al paso 3")
			_check(str(status.get("text", "")).begins_with("Pausa con Esc"), "el paso 3 explica la pausa")
			_check(counter.text == "3/3", "el contador llega a 3/3")
			_check(not next_button.visible, "en el último paso solo queda Entendido")
		# Rotación: la tarjeta se recoloca y sigue sin tapar el árbol.
		root.size = Vector2i(393, 844)
		await _frames(20)
		onboarding = app.combat_onboarding
		_check(is_instance_valid(onboarding) and onboarding.visible, "la guía sobrevive a la rotación")
		panel = app.find_child("CombatOnboardingPanel", true, false) as Control
		if panel != null:
			_check(Rect2(Vector2.ZERO, Vector2(393, 844)).encloses(panel.get_global_rect()), "la tarjeta cabe en 393x844")
		var done: Button = app.find_child("CombatOnboardingDismiss", true, false) as Button
		_check(done != null, "el botón Entendido existe")
		if done != null:
			await _click(done)
			await _frames(12)
		_check(app.combat_onboarding == null, "Entendido retira la guía de la escena")
		_check(app.find_child("CombatOnboarding", true, false) == null, "la guía no deja nodos huérfanos")
		_check(bool(app.combat_onboarding_suppressed), "la sesión recuerda el descarte")
		_check(bool(app.expedition.hub_state().get("hints", {}).get(OnboardingScript.HINT_KEY, false)), "Entendido persiste el hint en el perfil")
		_check(not OnboardingScript.should_show(app.expedition), "el perfil ya no pide la guía")
	# Segunda defensa en la misma sesión: no reaparece.
	app.show_hub()
	await _frames(15)
	await _press_defender(app)
	_check(app.screen == "battle", "la segunda defensa arranca")
	_check(app.find_child("CombatOnboarding", true, false) == null, "la guía no reaparece en la segunda defensa")
	# Import/export: un perfil nuevo la ve, pero al importar el progreso deja de verla.
	var payload: Dictionary = app.expedition.export_payload()
	app.queue_free()
	await _frames(10)
	_delete_profiles()
	var fresh: Variant = await _new_app()
	await _press_defender(fresh)
	_check(fresh.find_child("CombatOnboarding", true, false) != null, "un perfil limpio vuelve a ver la guía")
	_check(fresh.expedition.import_payload(payload), "el progreso exportado se importa desde la UI")
	_check(not OnboardingScript.should_show(fresh.expedition), "tras importar, el perfil no pide la guía")
	fresh.show_hub()
	await _frames(15)
	await _press_defender(fresh)
	_check(fresh.find_child("CombatOnboarding", true, false) == null, "tras importar/exportar la guía no reaparece")
	fresh.queue_free()
	await _frames(5)
	_delete_profiles()
