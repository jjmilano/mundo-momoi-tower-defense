extends SceneTree
## Integración de la firma del Paladín desde el contrato real de Main/ExpeditionStore.

const Battle = preload("res://scripts/battle.gd")
const EVOLUTION_ID: String = "evolution_sentinel_ward_rebuff"
const WARD_ID: String = "ability:sentinel:ward"
const CENTER: Vector2 = Vector2(450.0, 350.0)

var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_temp_profile(): return
	get_root().size = Vector2i(393, 844)
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		push_error("No se pudo cargar Main después de validar el perfil temporal.")
		quit(1)
		return
	var app: Variant = main_scene.instantiate()
	root.add_child(app)
	await _frames(4)
	app.audio.set_muted(true) # La prueba cubre la ruta de combate; el dispositivo de audio no forma parte del fixture.
	app.selected_team = ["archer", "mage", "sentinel"]
	app.start_run()
	await _frames(6)
	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle):
		_check(false, "Main inicia una defensa real")
		await _finish(app)
		return
	battle.set_process(false)
	battle.set_physics_process(false)
	_check(bool(battle.get("content_valid")), "el Battle creado por Main carga su configuración")

	var config: Dictionary = app._battle_config_for_run()
	var expedition: Variant = app.get("expedition")
	var store_snapshot: Dictionary = expedition.build_run_snapshot(app.selected_roster)
	var active_snapshot: Dictionary = app.get("run_item_snapshot")
	_check(not store_snapshot.is_empty() and not active_snapshot.is_empty(), "Main usa un snapshot no vacío del ExpeditionStore real")
	_check(config.get("tree_progress_modifiers", {}) == store_snapshot.get("tree_progress_modifiers", {}), "Main fusiona al Battle los modificadores del snapshot real")
	_check(config.get("roster", []) == app.selected_roster, "la configuración de Main conserva las instancias elegidas")
	_check(str(battle.get("deployment_mode")) == "legacy_static" and bool(battle.get("manual_tree_control")) and bool(battle.get("run_progression_enabled")), "se reproduce Defender manual con modo interno legacy_static")

	var slot: int = (battle.get("team") as Array).find("sentinel")
	if slot < 0:
		_check(false, "el roster Defender incluye al Paladín")
		await _finish(app)
		return
	var roster: Array = app.get("selected_roster")
	var instance_id: String = str(roster[slot].get("roster_instance_id", ""))
	var progression: Variant = battle.get("progression")
	progression._ranks["sentinel_cleave|" + instance_id] = 2
	progression._ranks["sentinel_ward_cooldown|" + instance_id] = 1
	var reward_added: bool = progression.request_encounter_reward("integration18:evolution", "chapter", 1)
	var choice: Dictionary = progression.get_state().get("current_choice", {})
	var option: Dictionary = _find_option(choice, EVOLUTION_ID)
	_check(reward_added and not option.is_empty(), "el runtime de Main ofrece la evolución por la receta")
	if not option.is_empty():
		var selected: Dictionary = battle.choose_run_upgrade(str(choice.get("choice_id", "")), str(option.get("option_id", "")))
		_check(bool(selected.get("accepted", false)), "Main/Battle activa la evolución elegida")

	app._on_run_guardian_selected(instance_id)
	var origin: Vector2 = battle._manual_attack_origin(slot)
	battle.enemies.clear()
	battle.run_spawn_queue.clear()
	_spawn_ward_target(battle, origin + Vector2.LEFT * 75.0, 3)
	var ward_index: int = _ward_index(battle, slot)
	_check(ward_index >= 0, "el HUD y Battle comparten el ID estable de Amparo")
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
	var target: Dictionary = battle._select_skill_target(ward_index) if ward_index >= 0 else {}
	_check(bool(target.get("valid", false)), "el fixture establece un objetivo válido para Amparo")
	app._request_run_ability(instance_id, WARD_ID)
	var use_key: String = instance_id + "|" + WARD_ID
	var charge_live: bool = slot < battle.paladin_ward_rebuff_remaining.size() and float(battle.paladin_ward_rebuff_remaining[slot]) > 0.0
	_check(charge_live, "Main._request_run_ability activa una carga desde el input Defender")
	_check(int(battle.ability_use_counts.get(use_key, 0)) == 1 and not _last_event(battle, "ability_used").is_empty(), "el casteo entra al recibo real de combate")
	_check(float(battle.get_guardian_states()[slot].get("ward_rebuff_announce_remaining_s", 0.0)) > 0.0, "la ruta HUD entrega el estado listo al visor")

	# La misma puerta debe seguir cerrada durante las pausas operativas de la partida.
	battle.paladin_ward_rebuff_remaining[slot] = 0.0
	battle.paladin_ward_rebuff_announce_remaining[slot] = 0.0
	battle.shields.fill(0.0)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	battle.set_paused(true)
	app._request_run_ability(instance_id, WARD_ID)
	_check(int(battle.ability_use_counts.get(use_key, 0)) == 1, "Main no castea desde la ruta Defender mientras está pausada")
	battle.set_paused(false)
	progression.request_encounter_reward("integration18:pause-card", "chapter", 2)
	battle._sync_progression_pause()
	_check(bool(battle.get("awaiting_choice")), "el recibo abre la pausa real de carta")
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	app._request_run_ability(instance_id, WARD_ID)
	_check(int(battle.ability_use_counts.get(use_key, 0)) == 1, "Main no castea durante una carta de progresión")
	var current_choice: Dictionary = progression.get_state().get("current_choice", {})
	battle.skip_run_choice(str(current_choice.get("choice_id", "")))
	battle.debug_win()
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	app._request_run_ability(instance_id, WARD_ID)
	_check(int(battle.ability_use_counts.get(use_key, 0)) == 1, "Main no castea después de terminar la defensa")

	var old_mode: Variant = Battle.new()
	root.add_child(old_mode)
	var old_config: Dictionary = config.duplicate(true)
	old_config["run_id"] = "integration18:legacy-no-manual"
	old_config["scenario_id"] = "iteration_14_quick_2"
	old_config["scenario_file"] = "res://data/scenarios/iteration_14_quick_2.json"
	old_config["manual_tree_control"] = false
	old_config["deployment_mode"] = "legacy_static"
	# El perfil tree_command_20 es opt-in y exige apuntado manual (COMBATE_20_DISENO):
	# una carga legacy anterior a la iteración 20 no declara perfil ni defensa de árbol.
	old_config["combat_profile_id"] = ""
	old_config["defense_mode"] = "wall"
	old_mode.setup(old_config)
	if bool(old_mode.get("content_valid")): old_mode.start_battle()
	_check(bool(old_mode.get("run_progression_enabled")) and not bool(old_mode.get("manual_tree_control")), "se prepara el control de compatibilidad legacy antiguo")
	_check(not old_mode.cast_instance_ability(instance_id, WARD_ID), "el modo legacy sin apuntado manual sigue rechazado")
	old_mode.queue_free()
	await _finish(app)


func _spawn_ward_target(battle: Variant, point: Vector2, sector: int) -> void:
	battle._spawn_enemy(false, "sprout", sector, -1, "integration18-ward-target")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = point - CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["speed"] = 120.0
	enemy["sector"] = sector
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["threat_active"] = false


func _ward_index(battle: Variant, slot: int) -> int:
	for index: int in battle.cooldown_bindings.size():
		var binding: Dictionary = battle.cooldown_bindings[index]
		if int(binding.get("guardian_slot", -1)) == slot and str(binding.get("ability_id", "")) == WARD_ID: return index
	return -1


func _find_option(choice: Dictionary, upgrade_id: String) -> Dictionary:
	for option: Dictionary in choice.get("options", []):
		if str(option.get("upgrade_id", "")) == upgrade_id: return option
	return {}


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	for index: int in range(battle.combat_events.size() - 1, -1, -1):
		var event: Dictionary = battle.combat_events[index]
		if str(event.get("type", "")) == event_type: return event
	return {}


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _finish(app: Node) -> void:
	if is_instance_valid(app): app.queue_free()
	await _frames(2)
	if failures.is_empty():
		print("RESULT | PASS | %d Defender ability route checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d Defender ability route checks" % [failures.size(), checks])
		for failure: String in failures: print(" - " + failure)
		quit(1)


func _frames(count: int) -> void:
	for _index: int in range(count): await process_frame


func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	if marker.is_empty() or not marker.is_absolute_path():
		push_error("SEGURIDAD: se rechaza este test sin MOMOI_TEST_APPDATA absoluto; no se cargó Main.")
		quit(2)
		return false
	var marker_path: String = marker.replace("\\", "/").simplify_path().trim_suffix("/")
	var user_data_path: String = OS.get_user_data_dir().replace("\\", "/").simplify_path()
	var marker_check: String = marker_path.to_lower() if OS.get_name() == "Windows" else marker_path
	var user_data_check: String = user_data_path.to_lower() if OS.get_name() == "Windows" else user_data_path
	if user_data_check != marker_check and not user_data_check.begins_with(marker_check + "/"):
		push_error("SEGURIDAD: OS.get_user_data_dir() queda fuera de MOMOI_TEST_APPDATA; no se cargó Main. user_data=%s marker=%s" % [user_data_path, marker_path])
		quit(2)
		return false
	print("TEMP_PROFILE | " + user_data_path)
	return true
