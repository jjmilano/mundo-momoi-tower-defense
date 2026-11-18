extends SceneTree
## Contrato K1.5 (iteración 29): el interruptor «Combate experimental 29» del refugio.
## Comprueba el ajuste aditivo del guardado, el arranque de Main con cada perfil, la
## entrada del menú de Ajustes y que la señal visual de canalización sólo exista con
## combat_29 (sin tocar daño ni cadencia). No mide presión: eso vive en iteration_29_pressure.

const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")
const Battle = preload("res://scripts/battle.gd")
const L10nScript = preload("res://scripts/l10n.gd")
const COMBAT_29: String = "combat_29"
const LEGACY: String = "tree_command_20"
const SETTING_KEY: String = "experimental_combat_29"
const MENU_LABEL: String = "Combate experimental 29"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
]

var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _clean(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(absolute + suffix)


func _run() -> void:
	_test_store_contract()
	_test_battle_contract()
	var isolated: bool = not OS.get_environment("MOMOI_TEST_APPDATA").is_empty()
	if isolated:
		_test_main_switch()
	else:
		print("SKIP | grupo Main: falta MOMOI_TEST_APPDATA")
	print("RESULT | %s | %d iteration 29 switch checks" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)


func _test_store_contract() -> void:
	var path: String = "user://iteration_29_switch_store.json"
	_clean(path)
	var store: RefCounted = ExpeditionStoreScript.new(path)
	var defaults: Dictionary = store.call("hub_settings")
	_check(defaults.has(SETTING_KEY), "el guardado declara %s" % SETTING_KEY)
	_check(bool(defaults.get(SETTING_KEY, true)) == false, "el interruptor nace apagado")
	_check(bool(store.call("set_hub_setting", SETTING_KEY, true)), "set_hub_setting acepta el interruptor en verdadero")
	_check(not bool(store.call("set_hub_setting", SETTING_KEY, 1)), "un entero no activa el interruptor")
	_check(not bool(store.call("set_hub_setting", SETTING_KEY, "true")), "un texto no activa el interruptor")
	var reloaded: RefCounted = ExpeditionStoreScript.new(path)
	_check(bool(reloaded.call("hub_settings").get(SETTING_KEY, false)), "el interruptor persiste en disco")
	_check(int(reloaded.call("hub_state").get("version", -1)) == 1, "el hub conserva su versión 1")

	# Guardado anterior a K1.5: sin la clave, se lee apagado y sigue siendo válido.
	var legacy: RefCounted = ExpeditionStoreScript.new(path)
	var legacy_hub: Dictionary = legacy.data.get("hub", {})
	var legacy_settings: Dictionary = legacy_hub.get("settings", {})
	legacy_settings.erase(SETTING_KEY)
	legacy_hub["settings"] = legacy_settings
	legacy.data["hub"] = legacy_hub
	_check(bool(legacy.call("_commit", legacy.data)), "un guardado sin el interruptor sigue siendo válido")
	var legacy_reload: RefCounted = ExpeditionStoreScript.new(path)
	_check(bool(legacy_reload.call("hub_settings").get(SETTING_KEY, true)) == false, "un guardado anterior recibe el interruptor apagado")
	_clean(path)


func _new_battle(run_id: String, profile_id: String) -> Variant:
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": "iteration_20_horde",
		"scenario_file": "res://data/scenarios/iteration_20_horde.json",
		"combat_profile_id": profile_id,
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"archer": "focus", "mage": "swift", "sentinel": "balanced"},
		"tree_addons": false,
		"addon_loadout": []
	}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.spawn_timer = 999.0
	return battle


func _test_battle_contract() -> void:
	var modern: Variant = _new_battle("iter29-switch-29", COMBAT_29)
	_check(bool(modern.content_valid), "Battle acepta combat_29 con el interruptor activo")
	var status: Dictionary = modern.get_status()
	_check(str(status.get("combat_profile_id", "")) == COMBAT_29, "el estado expone combat_29")
	_check(not bool(status.get("guardian_auto_attacks_enabled", true)), "combat_29 deja a los guardianes sin básico propio")
	var visual: Variant = modern.get("visual")
	_check(visual != null and visual.has_method("_channels_to_tree"), "la vista expone la señal de canalización")
	_check(visual == null or bool(visual.call("_channels_to_tree")), "combat_29 dibuja la canalización hacia el Árbol")
	_check(is_equal_approx(float(modern.get_tree_aim_preview().get("damage", 0.0)), 17.0), "la señal no altera el daño del círculo")
	root.remove_child(modern)
	modern.free()

	var legacy: Variant = _new_battle("iter29-switch-20", LEGACY)
	var legacy_visual: Variant = legacy.get("visual")
	_check(bool(legacy.get_status().get("guardian_auto_attacks_enabled", false)), "tree_command_20 conserva los básicos de guardianes")
	_check(legacy_visual == null or not bool(legacy_visual.call("_channels_to_tree")), "tree_command_20 no dibuja canalización")
	root.remove_child(legacy)
	legacy.free()


func _test_main_switch() -> void:
	var expedition_path: String = "user://expedition_profile.json"
	var lab_path: String = "user://lab_profile.json"
	var preview_expedition: String = "user://preview_expedition_profile.json"
	var preview_lab: String = "user://preview_lab_profile.json"
	for path: String in [expedition_path, lab_path, preview_expedition, preview_lab]:
		_clean(path)

	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	var main: Node = scene
	_check(bool(main.get(SETTING_KEY)) == false, "Main arranca con el interruptor apagado")
	_check(str(main.get("combat_profile_id")) == LEGACY, "sin interruptor, la defensa usa tree_command_20")
	var legacy_config: Dictionary = main.call("_battle_config_for_run")
	_check(str(legacy_config.get("combat_profile_id", "")) == LEGACY, "la configuración por defecto pide tree_command_20")
	_check(str(legacy_config.get("scenario_id", "")) == "iteration_20_horde", "la configuración por defecto conserva la horda de 20")

	var hub: Variant = main.get("hub_ui")
	var menu: Variant = hub.get("_settings_menu") if hub != null else null
	_check(menu != null, "el refugio construyó su menú de Ajustes")
	if menu != null:
		_check(int(menu.call("get_item_count")) >= 9, "Ajustes suma la entrada del interruptor")
		_check(str(menu.call("get_item_text", 5)) == L10nScript.t(MENU_LABEL), "la quinta entrada es «%s»" % MENU_LABEL)
		_check(menu.call("is_item_checked", 5) == false, "el interruptor se muestra apagado")
		hub.call("_on_settings_menu_action", 8)
		_check(bool(main.get(SETTING_KEY)), "el menú enciende el interruptor")
		_check(menu.call("is_item_checked", 5) == true, "el menú refleja el interruptor encendido")

	_check(str(main.get("combat_profile_id")) == COMBAT_29, "con el interruptor, la defensa usa combat_29")
	var modern_config: Dictionary = main.call("_battle_config_for_run")
	_check(str(modern_config.get("combat_profile_id", "")) == COMBAT_29, "la configuración pide combat_29")
	_check(bool(modern_config.get("guardian_auto_attacks_enabled", true)) == false, "la configuración declara guardianes sin básico")
	_check(str(modern_config.get("scenario_id", "")) == "iteration_20_horde", "combat_29 sigue usando la horda de 20")
	var reloaded: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(bool(reloaded.call("hub_settings").get(SETTING_KEY, false)), "el interruptor persiste en el guardado del refugio")

	var notice_label: Variant = main.get("notice_label")
	var notice: String = str(notice_label.text) if notice_label != null else ""
	_check(notice.contains("29"), "el aviso del cambio de perfil pasa por el canal de noticias")

	if menu != null:
		hub.call("_on_settings_menu_action", 8)
		_check(bool(main.get(SETTING_KEY)) == false, "el menú vuelve a apagar el interruptor")
		_check(str(main.get("combat_profile_id")) == LEGACY, "al apagar, la defensa vuelve a tree_command_20")
	var reloaded_off: RefCounted = ExpeditionStoreScript.new(expedition_path)
	_check(bool(reloaded_off.call("hub_settings").get(SETTING_KEY, true)) == false, "el apagado también persiste")

	# La elección sobrevive a reiniciar Main: se recrea la escena con el mismo guardado.
	main.call("_toggle_experimental_combat_29")
	root.remove_child(scene)
	scene.free()
	var restarted: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(restarted)
	_check(str(restarted.get("combat_profile_id")) == COMBAT_29, "al reabrir, Main recuerda el perfil experimental")
	root.remove_child(restarted)
	restarted.free()
	for path: String in [expedition_path, lab_path, preview_expedition, preview_lab]:
		_clean(path)
