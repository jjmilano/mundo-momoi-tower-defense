extends SceneTree
## Iteración 23 · F4: estado del refugio (dificultad, kits, hints), dificultades en
## BalanceDB y en Battle, y navegación/resultados del hub con loot.
## Simula datos y batalla sin Main para los contratos; con Main real (perfil aislado)
## para la UI. Comando:
##   MOMOI_TEST_APPDATA=<temp> APPDATA=<temp> godot --headless --path . --script res://tests/iteration_23_hub.gd

const StoreScript = preload("res://scripts/expedition_store.gd")
const BalanceDBScript = preload("res://scripts/data/balance_db.gd")
const Battle = preload("res://scripts/battle.gd")
const STORE_PATH: String = "user://iteration_23_hub_store.json"
const SCENARIO_ID: String = "iteration_20_horde"
const SCENARIO_FILE: String = "res://data/scenarios/iteration_20_horde.json"
const CENTER: Vector2 = Vector2(450.0, 350.0)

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
	_test_hub_state()
	_test_difficulty_data()
	_test_battle_difficulty()
	await _test_hub_ui()
	print("RESULT | %s | %d iteration 23 hub checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)


# --- A. Estado del hub en ExpeditionStore ----------------------------------

func _test_hub_state() -> void:
	var store_global: String = ProjectSettings.globalize_path(STORE_PATH)
	DirAccess.remove_absolute(store_global)
	DirAccess.remove_absolute(store_global + ".bak")
	var store: Variant = StoreScript.new(STORE_PATH)
	_check(int(store.data.get("version", 0)) == 4, "perfil migrado a schema 4")
	var hub: Dictionary = store.hub_state()
	_check(int(hub.get("version", 0)) == 1, "hub state versión 1")
	_check(str(hub.get("difficulty", "")) == "marcha", "dificultad por defecto marcha")
	_check(hub.get("hints", {}) is Dictionary and (hub.get("hints", {}) as Dictionary).is_empty(), "hints vacíos al inicio")
	_check(hub.get("kits", []) is Array, "kits es lista")
	_check(store.set_difficulty("asedio"), "set_difficulty asedio aceptado")
	_check(str(store.hub_state().get("difficulty", "")) == "asedio", "asedio persiste en memoria")
	_check(not store.set_difficulty("imposible"), "dificultad desconocida rechazada")
	_check(str(store.hub_state().get("difficulty", "")) == "asedio", "rechazo conserva asedio")
	var reloaded: Variant = StoreScript.new(STORE_PATH)
	_check(str(reloaded.hub_state().get("difficulty", "")) == "asedio", "asedio persiste en JSON")
	_check(reloaded.set_hub_hint("hub_tips_v1", true), "hint aceptado")
	_check(bool(reloaded.hub_state().get("hints", {}).get("hub_tips_v1", false)), "hint persistido")
	var saved: Dictionary = reloaded.save_kit(1, ["sentinel", "archer"])
	_check(bool(saved.get("accepted", false)), "save_kit slot 1 aceptado")
	var kit: Dictionary = reloaded.kit(1)
	_check(kit.get("team", []) == ["sentinel", "archer"], "kit guarda equipo en orden")
	_check(kit.get("equipment", {}) is Dictionary, "kit guarda foto de equipo")
	_check(reloaded.save_kit(3, ["archer", "mage"]).get("accepted", false), "save_kit slot 3 aceptado")
	_check(reloaded.save_kit(4, ["archer", "mage"]).get("accepted", false) == false, "save_kit slot 4 rechazado")
	_check(reloaded.save_kit(2, ["archer"]).get("accepted", false) == false, "kit con un guardián rechazado")
	var reloaded_again: Variant = StoreScript.new(STORE_PATH)
	_check(reloaded_again.kit(3).get("team", []) == ["archer", "mage"], "kit 3 persiste en JSON")
	_check(reloaded_again.set_difficulty("calma"), "set_difficulty calma aceptado")
	_check(str(reloaded_again.hub_state().get("difficulty", "")) == "calma", "calma persistida")
	DirAccess.remove_absolute(store_global)
	DirAccess.remove_absolute(store_global + ".bak")


# --- B. Dificultades en BalanceDB ------------------------------------------

func _test_difficulty_data() -> void:
	var db: Variant = BalanceDBScript.new()
	_check(db.load_all(), "BalanceDB carga stats/chapters")
	_check(db.is_loaded() and db.validate().is_empty(), "BalanceDB válida sin errores")
	_check(db.difficulty_ids() == ["calma", "marcha", "asedio"], "tres dificultades declaradas")
	_check(is_equal_approx(float(db.difficulty_value("calma", "enemy_hp_mult", -1.0)), 0.85), "calma hp 0.85")
	_check(is_equal_approx(float(db.difficulty_value("marcha", "enemy_hp_mult", -1.0)), 1.0), "marcha hp 1.0")
	_check(is_equal_approx(float(db.difficulty_value("asedio", "enemy_damage_mult", -1.0)), 1.15), "asedio daño 1.15")
	_check(is_equal_approx(float(db.difficulty_value("asedio", "elite_chance_bonus", -1.0)), 0.10), "asedio bonus de élite 0.10")
	_check(db.difficulty_row("inexistente").is_empty(), "dificultad inexistente devuelve {}")
	var original: Variant = db.data["stats"]["difficulties"]["asedio"]["enemy_hp_mult"]
	db.data["stats"]["difficulties"]["asedio"]["enemy_hp_mult"] = 5.0
	var errors: Array = db.validate()
	var mentions_difficulty: bool = false
	for error_value: Variant in errors:
		if str(error_value).contains("difficulties.asedio"):
			mentions_difficulty = true
	_check(mentions_difficulty, "hp de dificultad fuera de rango se rechaza con ruta")
	db.data["stats"]["difficulties"]["asedio"]["enemy_hp_mult"] = original
	_check(db.validate().is_empty(), "restaurar deja la base válida")


# --- C. Dificultad dentro de Battle ----------------------------------------

func _battle_config(seed: int, difficulty_id: String) -> Dictionary:
	return {
		"run_id": "hub23-%s-%d" % [difficulty_id, seed],
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": true,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": seed,
		"team": ["sentinel", "archer"],
		"roster": [
			{"roster_instance_id": "hub23:sentinel", "definition_id": "sentinel", "post_id": "north"},
			{"roster_instance_id": "hub23:archer", "definition_id": "archer", "post_id": "east"}
		],
		"selected_guardian_instance_id": "hub23:sentinel",
		"talents": {"sentinel": 0, "archer": 0, "mage": 0},
		"equipment": {"sentinel": "balanced", "archer": "balanced", "mage": "balanced"},
		"tree_addons": false,
		"addon_loadout": [],
		"tree_progress_modifiers": {},
		"difficulty": difficulty_id
	}


func _first_enemy_hp(difficulty_id: String) -> float:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(_battle_config(42, difficulty_id))
	if not bool(battle.get("content_valid")):
		battle.queue_free()
		return -1.0
	battle.start_battle()
	battle.call("_spawn_enemy", false, "sprout", -1, 1)
	var enemies: Array = battle.get("enemies")
	var hp: float = -1.0
	if not enemies.is_empty():
		hp = float(enemies[enemies.size() - 1].get("max_hp", -1.0))
	var status: Dictionary = battle.get_status()
	_check(str(status.get("difficulty", {}).get("id", "")) == difficulty_id, "status expone dificultad %s" % difficulty_id)
	battle.queue_free()
	return hp


func _test_battle_difficulty() -> void:
	var calma: float = _first_enemy_hp("calma")
	var marcha: float = _first_enemy_hp("marcha")
	var asedio: float = _first_enemy_hp("asedio")
	_check(calma > 0.0 and marcha > 0.0 and asedio > 0.0, "tres batallas de prueba generaron enemigo")
	_check(calma < marcha, "calma reduce hp de capítulo (%.2f < %.2f)" % [calma, marcha])
	_check(asedio > marcha, "asedio aumenta hp de capítulo (%.2f > %.2f)" % [asedio, marcha])
	_check(is_equal_approx(calma / marcha, 0.85), "ratio calma/marcha = 0.85")
	_check(is_equal_approx(asedio / marcha, 1.15), "ratio asedio/marcha = 1.15")


# --- D. UI real del hub (Main con perfil aislado) --------------------------

func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		push_error("HUB23 | se requiere MOMOI_TEST_APPDATA y APPDATA apuntando al mismo perfil temporal")
		return false
	return true


func _test_hub_ui() -> void:
	if not _require_temp_profile():
		quit(2)
		return
	for file_name: String in ["expedition_profile.json", "lab_profile.json"]:
		var global_file: String = ProjectSettings.globalize_path("user://" + file_name)
		DirAccess.remove_absolute(global_file)
		DirAccess.remove_absolute(global_file + ".bak")
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	root.size = Vector2i(320, 568)
	await _frames(8)
	app.show_hub()
	await _frames(12)
	var ui: Node = app.find_child("RefugeUI", true, false)
	_check(ui != null, "hub construido en 320x568")
	_check(app.screen == "hub", "hub es la pantalla activa")
	var build_view: Rect2 = Rect2(Vector2.ZERO, Vector2(320, 568))
	var chips: Array[Button] = []
	for difficulty_id: String in ["calma", "marcha", "asedio"]:
		var chip: Button = app.find_child("RefugeDifficulty_" + difficulty_id, true, false) as Button
		chips.append(chip)
		_check(chip != null, "chip de dificultad %s existe" % difficulty_id)
	_check(chips[0] != null and chips[1] != null and chips[2] != null, "tres chips de dificultad presentes")
	if chips[1] != null:
		_check(chips[0].disabled and chips[1].disabled and chips[2].disabled, "dificultad cerrada sin victorias (0/) ")
	var hint: Control = app.find_child("RefugeHomeHint", true, false) as Control
	_check(hint != null, "consejo del refugio visible la primera vez")
	var hint_button: Button = app.find_child("RefugeHintDismiss", true, false) as Button
	_check(hint_button != null, "consejo tiene botón Entendido")
	root.size = Vector2i(393, 844)
	await _frames(8)
	var medium_view: Rect2 = Rect2(Vector2.ZERO, Vector2(393, 844))
	chips.clear()
	for difficulty_id: String in ["calma", "marcha", "asedio"]:
		var medium_chip: Button = app.find_child("RefugeDifficulty_" + difficulty_id, true, false) as Button
		chips.append(medium_chip)
		if medium_chip != null:
			_check(medium_view.encloses(medium_chip.get_global_rect()), "chip %s dentro de 393x844" % difficulty_id)
	hint = app.find_child("RefugeHomeHint", true, false) as Control
	hint_button = app.find_child("RefugeHintDismiss", true, false) as Button
	if hint_button != null:
		_check(Rect2(Vector2.ZERO, Vector2(393, 844)).encloses(hint_button.get_global_rect()), "Entendido dentro de 393x844")
		await _click(hint_button)
		await _frames(10)
	_check(bool(app.expedition.hub_state().get("hints", {}).get("hub_tips_v1", false)), "Entendido persiste el hint")
	_check(app.find_child("RefugeHomeHint", true, false) == null, "consejo no reaparece tras persistir")
	root.size = Vector2i(320, 568)
	await _frames(8)
	var defender: Button = app.find_child("RefugeDefender", true, false) as Button
	_check(defender != null, "Defender identificable en 320x568")
	if defender != null:
		_check(build_view.encloses(defender.get_global_rect()), "Defender dentro de 320x568")
		_check(defender.focus_mode != Control.FOCUS_NONE, "Defender acepta foco de teclado")
	# Back lógico: armería -> tree con Escape.
	app._open_hub_page("armory")
	await _frames(8)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await _frames(8)
	_check(str(app.hub_page) == "tree", "Escape vuelve de armería a la página principal")
	# Kits guardados.
	app.selected_team = ["sentinel", "archer"]
	app._save_kit(1)
	await _frames(8)
	var kit: Dictionary = app.expedition.kit(1)
	_check(kit.get("team", []) == ["sentinel", "archer"], "guardar kit desde el hub conserva el equipo")
	app._open_hub_page("team")
	await _frames(8)
	var save_kit_button: Button = app.find_child("RefugeKitSave_1", true, false) as Button
	var use_kit_button: Button = app.find_child("RefugeKitUse_1", true, false) as Button
	_check(save_kit_button != null and use_kit_button != null, "página de guardianes muestra kits guardados")
	if use_kit_button != null:
		_check(not use_kit_button.disabled, "kit guardado se puede usar")
	# Dificultad y config de batalla.
	app._set_difficulty("asedio")
	await _frames(8)
	_check(str(app.expedition.hub_state().get("difficulty", "")) == "asedio", "elegir asedio persiste en el hub")
	var battle_config: Dictionary = app.call("_battle_config_for_run")
	_check(str(battle_config.get("difficulty", "")) == "asedio", "config de batalla lleva difficulty=asedio")
	app._set_difficulty("marcha")
	await _frames(6)
	# Resultado con botín y acceso a chatarra.
	var drops: Array[Dictionary] = [{"name": "Anillo de prueba", "rarity": "rare", "item_level": 3, "sell_value": 7}]
	app.last_loot_drops = drops
	var reward_lines: Array[String] = ["Victoria · +15 luz"]
	app.last_reward_lines = reward_lines
	app.last_reward_total = 15
	app.reward_message = "Victoria · +15 luz"
	app.show_result({"won": false, "kills": 7, "elapsed": 75.0, "core": 0.0, "sanctuary_id": app.active_sanctuary_id}, true)
	await _frames(10)
	var review: Button = app.find_child("ResultReviewJunk", true, false) as Button
	_check(review != null, "resultado con botín muestra Revisar chatarra")
	var loot_line_found: bool = false
	for label: Node in app.find_children("", "Label", true, false):
		if (label as Label).text.contains("Anillo de prueba"):
			loot_line_found = true
	_check(loot_line_found, "resultado lista el botín con nombre")
	if review != null:
		await _click(review)
		await _frames(12)
		_check(str(app.hub_page) == "armory", "Revisar chatarra abre la armería")
		_check(app.find_child("RefugeUI", true, false) != null, "armería reconstruida tras el resultado")
		var preview: Variant = app.get_meta("refuge_junk_preview", null)
		_check(preview is Dictionary, "armería prepara preview de chatarra desde el resultado")
	# Defender desde el hub inicia la defensa (1 clic).
	app._open_hub_page("tree")
	await _frames(8)
	var defender_again: Button = app.find_child("RefugeDefender", true, false) as Button
	_check(defender_again != null, "Defender disponible al volver al hub")
	if defender_again != null:
		app.selected_team = ["sentinel", "archer"]
		await _click(defender_again)
		await _frames(15)
		_check(app.screen == "battle", "Defender lleva a combate con un clic")
		_check(is_instance_valid(app.battle) and bool(app.battle.get("content_valid")), "batalla iniciada válida")
