extends Node

const ProfileStore = preload("res://scripts/profile_store.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")
const MainApp = preload("res://scripts/main.gd")
const RefugeUI = preload("res://scripts/refuge_ui.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

class ArmoryFlowApp extends "res://scripts/main.gd":
	var confirmed_sale_calls: int = 0
	var last_sale: Dictionary = {}

	func _ready() -> void:
		pass

	func _sell_item(instance_id: String) -> void:
		confirmed_sale_calls += 1
		last_sale = expedition.sell_item(instance_id, "armory-ui-confirmed-%d" % confirmed_sale_calls)

	func show_hub(message: String = "") -> void:
		hub_message = message

var checks: int = 0
var failures: Array[String] = []
var fixture_dir: String = ""


func _ready() -> void:
	_run()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _write_json(path: String, value: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(value, "\t"))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	return error == OK


func _read_json(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}


func _remove_fixture_files() -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return
	for file_name: String in DirAccess.get_files_at(fixture_dir):
		DirAccess.remove_absolute(absolute_dir.path_join(file_name))
	DirAccess.remove_absolute(absolute_dir)


func _run() -> void:
	if not _has_isolated_user_data():
		_check(false, "APPDATA y user:// están aislados antes de cargar el flujo Main")
		get_tree().quit(2)
		return
	_check(true, "APPDATA y user:// están aislados antes de cargar el flujo Main")
	fixture_dir = "user://iteration_16_flow_migration_%d" % Time.get_ticks_usec()
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	_check(DirAccess.make_dir_recursive_absolute(absolute_dir) == OK, "crea un directorio de fixtures aislado")
	_test_single_defender_config()
	_test_profile_migration_and_rewards()
	_test_two_run_equipment_persistence()
	await _test_armory_ui_build()
	_test_pending_reward_recovery()
	_test_backup_recovery()
	_test_future_save_protection()
	_test_failed_write_is_atomic()
	_remove_fixture_files()
	if failures.is_empty():
		print("RESULT | PASS | %d focused checks" % checks)
		get_tree().quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		get_tree().quit(1)


func _test_single_defender_config() -> void:
	var app: Variant = MainApp.new()
	app.run_id = "flow-test-run"
	app.run_seed = 12345
	app.selected_team = ["archer", "mage", "sentinel"]
	app.talents = {"archer": "precision", "mage": "roots", "sentinel": "shield"}
	app.equipment = {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
	var run_roster: Array[Dictionary] = [
		{"roster_instance_id": "legacy:archer", "definition_id": "archer"},
		{"roster_instance_id": "legacy:mage", "definition_id": "mage"},
		{"roster_instance_id": "legacy:sentinel", "definition_id": "sentinel"}
	]
	app.selected_roster = run_roster
	var expedition: Variant = ExpeditionStore.new(fixture_dir.path_join("scenario-snapshot.json"))
	app.expedition = expedition
	app.run_item_snapshot = expedition.build_run_snapshot(run_roster)
	var config: Dictionary = app._battle_config_for_run()
	_check(str(config.get("scenario_id", "")) == "iteration_20_horde", "el flujo Defender usa la horda de la experiencia 20")
	_check(str(config.get("scenario_file", "")) == "res://data/scenarios/iteration_20_horde.json", "la ruta del encuentro 20 se transmite a Battle")
	_check(bool(config.get("manual_tree_control", false)) and str(config.get("defense_mode", "")) == "tree", "el combate usa apuntado manual y árbol como objetivo único")
	_check(str(config.get("run_id", "")) == "flow-test-run" and int(config.get("seed", -1)) == 12345, "la configuración conserva IDs de partida y semilla")
	_check((config.get("roster", []) as Array).size() == 3, "el equipo preparado llega completo a Battle")
	_check(config.has("item_loadouts") and config.has("item_definitions") and config.has("affinity_modifiers"), "el snapshot inmutable de piezas y afinidades llega a Battle")
	var refuge_source: String = FileAccess.get_file_as_string("res://scripts/refuge_ui.gd")
	_check(refuge_source.contains("_action_button(\"Defender\"") and not refuge_source.contains("Entrenar") and not refuge_source.contains("Incursión"), "el refugio expone una sola acción de entrada")
	app.free()


func _test_profile_migration_and_rewards() -> void:
	var legacy_exp_path: String = fixture_dir.path_join("expedition.json")
	var legacy_lab_path: String = fixture_dir.path_join("lab.json")
	var profile_builder: Variant = ProfileStore.new(fixture_dir.path_join("unused_profile.json"))
	var legacy_lab: Dictionary = profile_builder.default_profile()
	legacy_lab["version"] = ProfileStore.PREVIOUS_SCHEMA_VERSION
	legacy_lab["light"] = 41
	legacy_lab["completed_runs"] = ["lab-win", "lab-loss"]
	legacy_lab["attempts"] = 2
	legacy_lab["victories"] = 1
	legacy_lab["training_deployment_mode"] = "legacy_static"
	legacy_lab["training_scenario_duration"] = "long"
	legacy_lab["defense_mode"] = "wall"
	_check(_write_json(legacy_lab_path, legacy_lab), "escribe fixture lab v2 con saldo e historial")
	var legacy_expedition: Dictionary = {
		"version": ExpeditionStore.LEGACY_SCHEMA_VERSION,
		"light": 20,
		"owned": ["balanced", "swift"],
		"equipment": {"archer": "swift", "mage": "balanced", "sentinel": "balanced"},
		"completed_runs": ["exp-win"],
		"attempts": 1,
		"victories": 1
	}
	_check(_write_json(legacy_exp_path, legacy_expedition), "escribe fixture de expedición v1 con equipo y saldo")
	var expedition: Variant = ExpeditionStore.new(legacy_exp_path)
	_check(bool(expedition.get("migration_pending")) and expedition.finalize_migration(), "actualiza expedición v1 sin borrar el archivo anterior")
	_check(FileAccess.file_exists(legacy_exp_path + ".legacy-v1"), "conserva una copia identificable de la expedición v1")
	var migrated_items: Dictionary = expedition.data.get("items", {})
	var migrated_equipment: Dictionary = migrated_items.get("equipment", {})
	_check((migrated_items.get("inventory", []) as Array).size() == 6, "la migración transforma las dos alternativas poseídas para cada guardián")
	_check(str(migrated_equipment.get("archer", {}).get("weapon", "")) == "legacy:archer:swift" and str(migrated_equipment.get("mage", {}).get("weapon", "")) == "legacy:mage:balanced", "la migración conserva el arma exacta que llevaba cada guardián")
	var profile: Variant = ProfileStore.new(legacy_lab_path)
	_check(bool(profile.get("migration_pending")) and profile.valid_profile(profile.data), "adapta el perfil v2 al esquema vigente en memoria")
	_check(not profile.data.has("light") and not profile.data.has("training_deployment_mode") and not profile.data.has("training_scenario_duration"), "el perfil nuevo no conserva billetera ni selectores retirados")
	var source_payload: Dictionary = profile.migration_payload.duplicate(true)
	var source_id: String = "lab-profile-v2"
	_check(expedition.migrate_legacy_profile(source_id, source_payload), "importa una vez el progreso del perfil antiguo")
	_check(profile.save_profile(), "guarda el perfil nuevo después de confirmar la importación")
	_check(FileAccess.file_exists(legacy_lab_path + ".legacy-v2"), "conserva una copia identificable del perfil v2")
	_check(int(expedition.data.get("light", 0)) == 61, "consolida ambos saldos en una sola billetera")
	_check(int(expedition.data.get("attempts", 0)) == 3 and int(expedition.data.get("victories", 0)) == 2, "conserva intentos y victorias de ambos historiales")
	_check(expedition.migrate_legacy_profile(source_id, source_payload) and int(expedition.data.get("light", 0)) == 61 and int(expedition.data.get("attempts", 0)) == 3, "un segundo arranque no duplica la importación")
	var defeat: Dictionary = expedition.award_run_result("new-defeat", {"won": false, "elapsed": 90, "completed_chapter_ids": ["chapter:a", "chapter:b"], "chapter_rewards": ["chapter:a:choice"]})
	_check(bool(defeat.get("accepted", false)) and int(defeat.get("light", 0)) == 4, "una derrota conserva recompensa proporcional al avance")
	var before_duplicate: int = int(expedition.data.get("light", 0))
	var duplicate: Dictionary = expedition.award_run_result("new-defeat", {"won": false, "elapsed": 90})
	_check(bool(duplicate.get("already_claimed", false)) and int(expedition.data.get("light", 0)) == before_duplicate, "un resultado repetido no duplica luz ni intentos")
	var victory: Dictionary = expedition.award_run_result("new-victory", {"won": true, "elapsed": 180, "reward_light": 999})
	_check(bool(victory.get("accepted", false)) and int(victory.get("light", 0)) == ExpeditionStore.VICTORY_LIGHT, "la victoria registra la recompensa completa")
	_check(str(victory.get("item_reward", {}).get("kind", "")) == "item", "una victoria concede una pieza persistente además de luz")


func _test_two_run_equipment_persistence() -> void:
	var save_path: String = fixture_dir.path_join("two-run-expedition.json")
	var first_store: Variant = ExpeditionStore.new(save_path)
	var roster: Array[Dictionary] = [
		{"roster_instance_id": "two-run-archer", "definition_id": "archer"},
		{"roster_instance_id": "two-run-mage", "definition_id": "mage"}
	]
	var first_result: Dictionary = first_store.award_run_result("two-run-win", {"won": true, "boss_defeated": true, "seed": 42, "deployed_heroes": ["archer", "mage"], "elapsed": 180, "completed_chapter_ids": ["approach", "crossing", "root_guardian"]})
	_check(bool(first_result.get("accepted", false)) and str(first_result.get("item_reward", {}).get("kind", "")) == "item", "la primera partida guarda botín como instancia de inventario")
	var item_reward: Dictionary = first_result.get("item_reward", {})
	var instance_id: String = str(item_reward.get("instance_id", ""))
	var definition: Dictionary = first_store.item_definition(str(item_reward.get("definition_id", "")))
	var compatible_hero: String = ""
	for hero_value: Variant in definition.get("compatible_heroes", []):
		if hero_value in ["archer", "mage"]:
			compatible_hero = str(hero_value)
			break
	var slot_id: String = str(definition.get("slot", ""))
	var equip_result: Dictionary = first_store.equip_item(compatible_hero, slot_id, instance_id, "two-run-equip")
	_check(not instance_id.is_empty() and not compatible_hero.is_empty() and bool(equip_result.get("accepted", false)), "la pieza ganada se puede equipar al guardián compatible")
	first_store = null

	var second_store: Variant = ExpeditionStore.new(save_path)
	var app: Variant = MainApp.new()
	app.expedition = second_store
	app.run_id = "two-run-loss"
	app.run_seed = 84
	app.selected_team = ["archer", "mage"]
	app.selected_roster = roster
	app.run_item_snapshot = second_store.build_run_snapshot(roster)
	var run_config: Dictionary = app._battle_config_for_run()
	var snapshot_loadouts: Dictionary = run_config.get("item_loadouts", {})
	var loadout: Dictionary = snapshot_loadouts.get("two-run-%s" % compatible_hero, {})
	var equipped_slot: Dictionary = loadout.get(slot_id, {})
	_check(str(equipped_slot.get("instance", {}).get("instance_id", "")) == instance_id, "la segunda partida captura la pieza equipada después de recargar el guardado")
	_check(run_config.has("affinity_modifiers") and run_config.has("item_definitions"), "la segunda configuración conserva los efectos y afinidades resueltos")
	var defeat: Dictionary = second_store.award_run_result("two-run-loss", {"won": false, "seed": 84, "deployed_heroes": ["archer", "mage"], "elapsed": 120, "completed_chapter_ids": ["approach", "crossing"]})
	_check(bool(defeat.get("accepted", false)) and str(defeat.get("item_reward", {}).get("kind", "")) in ["item", "duplicate"], "una derrota también registra botín idempotente")
	var duplicate: Dictionary = second_store.award_run_result("two-run-loss", {"won": false, "seed": 84, "deployed_heroes": ["archer", "mage"], "elapsed": 120, "completed_chapter_ids": ["approach", "crossing"]})
	_check(bool(duplicate.get("already_claimed", false)), "reprocesar el segundo resultado no duplica pieza ni recompensa")
	var reloaded: Variant = ExpeditionStore.new(save_path)
	_check("two-run-win" in reloaded.data.get("completed_runs", []) and "two-run-loss" in reloaded.data.get("completed_runs", []), "el historial persiste los dos resultados")
	_check(not reloaded.item_instance(instance_id).is_empty() and reloaded.equipped_instance_id(compatible_hero, slot_id) == instance_id, "el inventario y el loadout siguen intactos tras ambos resultados")
	app.free()


func _test_armory_ui_build() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("armory-ui.json"))
	var item_model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var loot: Dictionary = item_model.call("add_loot", "armory-ui-loot", {"run_id": "armory-ui-run", "items": [{"definition_id": "senda_bond_all"}]})
	var next: Dictionary = store.data.duplicate(true)
	next["items"] = item_model.call("export_state")
	var saved_loot: bool = bool(loot.get("accepted", false)) and store.call("_commit", next)
	_check(saved_loot, "prepara una pieza no equipada para probar la armería")
	var app: Variant = ArmoryFlowApp.new()
	add_child(app)
	app.expedition = store
	app.unit_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	app.inspected_hero = "archer"
	app.selected_team = ["archer", "mage"]
	app.set_meta("refuge_item_slot_archer", "bond")
	var ui: RefCounted = RefugeUI.new()
	ui.set("_app", app)
	var dialog_root: Control = Control.new()
	add_child(dialog_root)
	ui.set("_root", dialog_root)
	var body: VBoxContainer = VBoxContainer.new()
	add_child(body)
	ui.set("_body", body)
	ui.call("_build_armory_page")
	var grid: GridContainer = body.find_child("ArmoryGrid", true, false) as GridContainer
	var compare_button: Button = _find_button(body, "Comparar")
	_check(grid != null and grid.get_child_count() == 1 and compare_button != null, "la vista inicial muestra la cuadrícula con la pieza poseída y el inspector plegado")
	_check(not _tree_contains_text(body, "Comparación") and _tree_contains_text(body, "Piezas · 1"), "la selección se resume sin desplegar el detalle")
	if compare_button != null:
		compare_button.pressed.emit()
	_check(bool(app.get_meta("refuge_armory_inspector_expanded", false)), "el control Comparar abre el inspector")
	_rebuild_armory(ui, body)
	_check(_tree_contains_text(body, "Comparación") and _tree_contains_text(body, "Ahora:") and _tree_contains_text(body, "Con esta pieza:") and _tree_contains_text(body, "Al equipar:"), "el inspector muestra comparación actual, propuesta y afinidad")
	var sell_button: Button = _find_button(body, "Vender · 3 luz")
	_check(sell_button != null, "el inspector ofrece vender la pieza seleccionada")
	_check(not _tree_contains_text(body, "Equilibrado") and not _tree_contains_text(body, "Ligero") and not _tree_contains_text(body, "Contundente"), "la vista real no presenta etiquetas de los presets retirados")
	var initial_light: int = int(store.data.get("light", 0))
	if sell_button != null:
		sell_button.pressed.emit()
	var cancel_dialog: ConfirmationDialog = _find_confirmation_dialog(dialog_root)
	_check(cancel_dialog != null and cancel_dialog.title == "Vender pieza" and cancel_dialog.dialog_text.contains("3 luz") and cancel_dialog.dialog_text.contains("no se puede deshacer"), "la venta abre una confirmación con monto y advertencia reales")
	if cancel_dialog != null:
		cancel_dialog.canceled.emit()
		await get_tree().process_frame
	_check(int(store.data.get("light", 0)) == initial_light and not store.item_instance("reward:armory-ui-loot:0").is_empty(), "cancelar conserva saldo e inventario")
	if sell_button != null:
		sell_button.pressed.emit()
	var confirm_dialog: ConfirmationDialog = _find_confirmation_dialog(dialog_root)
	_check(confirm_dialog != null, "se puede volver a abrir la confirmación tras cancelar")
	if confirm_dialog != null:
		confirm_dialog.confirmed.emit()
	_check(app.confirmed_sale_calls == 1 and bool(app.last_sale.get("accepted", false)), "confirmar dispara una sola venta de inventario")
	_check(int(store.data.get("light", 0)) == initial_light + 3 and store.item_instance("reward:armory-ui-loot:0").is_empty(), "la venta confirmada acredita luz y retira la instancia en una escritura")
	var reloaded: Variant = ExpeditionStore.new(fixture_dir.path_join("armory-ui.json"))
	_check(int(reloaded.data.get("light", 0)) == initial_light + 3 and reloaded.item_instance("reward:armory-ui-loot:0").is_empty(), "la venta confirmada persiste en el guardado local")
	body.queue_free()
	dialog_root.queue_free()
	app.queue_free()


func _rebuild_armory(ui: RefCounted, body: VBoxContainer) -> void:
	for child: Node in body.get_children():
		body.remove_child(child)
		child.free()
	ui.call("_build_armory_page")


func _find_button(node: Node, text_value: String) -> Button:
	if node is Button and str(node.text) == text_value:
		return node as Button
	for child: Node in node.get_children():
		var found: Button = _find_button(child, text_value)
		if found != null:
			return found
	return null


func _find_confirmation_dialog(node: Node) -> ConfirmationDialog:
	for child: Node in node.get_children():
		if child is ConfirmationDialog and not child.is_queued_for_deletion():
			return child as ConfirmationDialog
		var found: ConfirmationDialog = _find_confirmation_dialog(child)
		if found != null:
			return found
	return null


func _has_isolated_user_data() -> bool:
	var expected_appdata: String = OS.get_environment("MOMOI_TEST_APPDATA")
	var actual_appdata: String = OS.get_environment("APPDATA")
	if expected_appdata.is_empty() or actual_appdata.is_empty() or not expected_appdata.is_absolute_path():
		return false
	var normalized_expected: String = expected_appdata.replace("\\", "/").simplify_path().to_lower().trim_suffix("/")
	var normalized_actual: String = actual_appdata.replace("\\", "/").simplify_path().to_lower().trim_suffix("/")
	var normalized_user_data: String = OS.get_user_data_dir().replace("\\", "/").simplify_path().to_lower()
	return normalized_actual == normalized_expected and normalized_user_data.begins_with(normalized_expected + "/")


func _tree_contains_text(node: Node, needle: String) -> bool:
	if node is Button and str(node.text).contains(needle):
		return true
	if node is Label and str(node.text).contains(needle):
		return true
	for child: Node in node.get_children():
		if _tree_contains_text(child, needle):
			return true
	return false


func _test_future_save_protection() -> void:
	var future_profile_path: String = fixture_dir.path_join("future-lab.json")
	var future_profile_data: Dictionary = {"version": ProfileStore.SCHEMA_VERSION + 4}
	var profile_bytes: String = JSON.stringify(future_profile_data, "\t")
	var old_profile: Variant = ProfileStore.new(fixture_dir.path_join("unused_old.json"))
	var backup_profile: Dictionary = old_profile.default_profile()
	backup_profile["version"] = ProfileStore.PREVIOUS_SCHEMA_VERSION
	backup_profile["light"] = 30
	backup_profile["completed_runs"] = []
	backup_profile["attempts"] = 0
	backup_profile["victories"] = 0
	backup_profile["training_deployment_mode"] = "assigned_posts"
	backup_profile["training_scenario_duration"] = "quick"
	_check(_write_json(future_profile_path, future_profile_data), "escribe perfil de versión futura")
	_check(_write_json(future_profile_path + ".bak", backup_profile), "agrega respaldo antiguo para probar precedencia")
	var protected_profile: Variant = ProfileStore.new(future_profile_path)
	_check(bool(protected_profile.get("read_only")), "el perfil futuro no se sustituye por un respaldo anterior")
	_check(not protected_profile.save_profile() and FileAccess.get_file_as_string(future_profile_path) == profile_bytes, "el perfil futuro permanece byte por byte intacto")
	var future_expedition_path: String = fixture_dir.path_join("future-expedition.json")
	var future_expedition_data: Dictionary = {"version": ExpeditionStore.SCHEMA_VERSION + 4}
	var expedition_bytes: String = JSON.stringify(future_expedition_data, "\t")
	var old_expedition: Dictionary = {"version": ExpeditionStore.LEGACY_SCHEMA_VERSION, "light": 30, "owned": ["balanced"], "equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}, "completed_runs": [], "attempts": 0, "victories": 0}
	_check(_write_json(future_expedition_path, future_expedition_data), "escribe expedición de versión futura")
	_check(_write_json(future_expedition_path + ".bak", old_expedition), "agrega respaldo antiguo de expedición")
	var protected_expedition: Variant = ExpeditionStore.new(future_expedition_path)
	_check(bool(protected_expedition.get("read_only")), "la expedición futura no cae al respaldo antiguo")
	_check(not protected_expedition.reward("must-not-write", true) and FileAccess.get_file_as_string(future_expedition_path) == expedition_bytes, "la recompensa no modifica un guardado futuro protegido")


func _test_pending_reward_recovery() -> void:
	var path: String = fixture_dir.path_join("pending-reward.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-pending.json"))
	var base: Dictionary = builder.default_profile()
	var result: Dictionary = {"won": false, "elapsed": 45, "completed_chapter_ids": ["chapter:crossing"]}
	var run_id: String = "pending-defeat"
	_check(_write_json(path, base), "prepara un guardado válido previo a una recompensa")
	_check(_write_json(path + ".pending_reward.json", {"run_id": run_id, "result": result}), "registra el diario antes de simular una interrupción")
	var recovered: Variant = ExpeditionStore.new(path)
	_check(int(recovered.data.get("light", 0)) == ExpeditionStore.STARTING_LIGHT + 2 and run_id in recovered.data.get("completed_runs", []), "el siguiente inicio recupera la recompensa una sola vez")
	_check(not FileAccess.file_exists(path + ".pending_reward.json"), "el diario recuperado se limpia tras confirmar el guardado")
	var unrelated: Dictionary = {"run_id": "pending-victory", "result": {"won": true}}
	_check(_write_json(path + ".pending_reward.json", unrelated), "prepara otra recompensa pendiente")
	var duplicate: Dictionary = recovered.award_run_result(run_id, result)
	_check(bool(duplicate.get("already_claimed", false)) and FileAccess.file_exists(path + ".pending_reward.json"), "un resultado duplicado no borra el diario de otra partida")
	var before_conflict: Dictionary = recovered.data.duplicate(true)
	var conflict: Dictionary = recovered.award_run_result("pending-victory", {"won": false, "elapsed": 12})
	_check(not bool(conflict.get("accepted", false)) and recovered.data == before_conflict and _read_json(path + ".pending_reward.json") == unrelated, "un reintento distinto no altera el recibo pendiente de esa partida")
	var recovered_again: Variant = ExpeditionStore.new(path)
	_check(int(recovered_again.data.get("light", 0)) == ExpeditionStore.STARTING_LIGHT + 17 and not FileAccess.file_exists(path + ".pending_reward.json"), "la partida pendiente distinta también se recupera sin duplicar la anterior")


func _test_backup_recovery() -> void:
	var path: String = fixture_dir.path_join("recover-profile.json")
	var profile_builder: Variant = ProfileStore.new(fixture_dir.path_join("unused-recover-profile.json"))
	var backup: Dictionary = profile_builder.default_profile()
	backup["version"] = ProfileStore.PREVIOUS_SCHEMA_VERSION
	backup["light"] = 18
	backup["completed_runs"] = ["old-run"]
	backup["attempts"] = 1
	backup["victories"] = 0
	backup["training_deployment_mode"] = "legacy_static"
	backup["training_scenario_duration"] = "long"
	var corrupt_file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	var corrupt_saved: bool = corrupt_file != null
	if corrupt_file != null:
		corrupt_file.store_string("{broken")
		corrupt_file.flush()
		corrupt_file.close()
	_check(corrupt_saved and _write_json(path + ".bak", backup), "prepara un principal dañado y un respaldo v2 válido")
	var recovered: Variant = ProfileStore.new(path)
	_check(not bool(recovered.get("read_only")) and bool(recovered.get("migration_pending")) and recovered.data.has("active_roster"), "el perfil migra desde el respaldo sin usar el principal corrupto")
	_check(recovered.save_profile() and FileAccess.file_exists(path + ".legacy-v2") and FileAccess.file_exists(path + ".bak"), "la actualización conserva el respaldo legible antes de guardar el nuevo esquema")
	_check(recovered.valid_profile(_read_json(path)) and not FileAccess.get_file_as_string(path).contains("training_scenario_duration"), "el perfil recuperado se escribe en schema 3 sin selector heredado")


func _test_failed_write_is_atomic() -> void:
	var blocked_path: String = fixture_dir.path_join("missing-directory").path_join("profile.json")
	var blocked: Variant = ExpeditionStore.new(blocked_path)
	var previous: Dictionary = blocked.data.duplicate(true)
	var response: Dictionary = blocked.award_run_result("write-failure", {"won": false, "elapsed": 10})
	_check(not bool(response.get("accepted", false)) and blocked.data == previous, "un fallo de escritura conserva el estado anterior en memoria")
