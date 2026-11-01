extends SceneTree
## Captura G18 del estado cargado y el golpe real sobre la escena principal.

const EVOLUTION_ID: String = "evolution_sentinel_ward_rebuff"
const WARD_ID: String = "ability:sentinel:ward"
const VIEWPORT_SIZE: Vector2i = Vector2i(393, 844)
const CENTER: Vector2 = Vector2(450, 350)

var output_dir: String = ""
var report: Dictionary = {}
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_temp_profile(): return
	output_dir = ProjectSettings.globalize_path("res://evidence/iteracion-18")
	DirAccess.make_dir_recursive_absolute(output_dir)
	get_root().size = VIEWPORT_SIZE
	var surface: SubViewport = SubViewport.new()
	surface.size = VIEWPORT_SIZE
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(surface)
	await _frames(2)

	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		_fail("Main no se carga después de validar el perfil temporal")
		await _finish()
		return
	var app: Variant = main_scene.instantiate()
	surface.add_child(app)
	await _frames(8)
	app.audio.set_muted(true) # El fixture comprueba el combate visual, no la salida SFX.
	app.selected_team = ["archer", "mage", "sentinel"]
	app.start_run()
	await _frames(8)
	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle):
		_fail("la escena principal no inició la defensa")
		await _finish()
		return
	battle.set_process(false)
	battle.set_physics_process(false)
	var slot: int = (battle.get("team") as Array).find("sentinel")
	if slot < 0:
		_fail("el equipo real no contiene Paladín")
		await _finish()
		return
	var roster: Array = app.get("selected_roster")
	var instance_id: String = str(roster[slot].get("roster_instance_id", ""))
	app._on_run_guardian_selected(instance_id)
	var progression: Variant = battle.get("progression")
	progression._ranks["sentinel_cleave|" + instance_id] = 2
	progression._ranks["sentinel_ward_cooldown|" + instance_id] = 1
	var queued: bool = progression.request_encounter_reward("visual18:recipe", "chapter", 1)
	var choice: Dictionary = progression.get_state().get("current_choice", {})
	var option: Dictionary = _find_option(choice, EVOLUTION_ID)
	_check(queued and not option.is_empty(), "la receta real ofrece la evolución para la captura")
	if not option.is_empty():
		var result: Dictionary = battle.choose_run_upgrade(str(choice.get("choice_id", "")), str(option.get("option_id", "")))
		_check(bool(result.get("accepted", false)), "la evolución queda activa en el perfil temporal")

	var origin: Vector2 = battle._manual_attack_origin(slot)
	_spawn_at(battle, origin + Vector2.LEFT * 75.0, 3)
	var ward_index: int = -1
	for index: int in battle.cooldown_bindings.size():
		var binding: Dictionary = battle.cooldown_bindings[index]
		if int(binding.get("guardian_slot", -1)) == slot and str(binding.get("ability_id", "")) == WARD_ID:
			ward_index = index
			break
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0 # Fixture temporal: Amparo listo para demostrar la interacción.
	app._request_run_ability(instance_id, WARD_ID)
	var cast_succeeded: bool = float(battle.paladin_ward_rebuff_remaining[slot]) > 0.0 and int(battle.ability_use_counts.get(instance_id + "|" + WARD_ID, 0)) > 0
	_check(cast_succeeded, "Amparo se resuelve y carga el básico")
	battle.set_manual_aim(origin + Vector2.RIGHT * 83.0, false)
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
	await _frames(3)
	var guardian_state: Dictionary = battle.get_guardian_states()[slot]
	_check(float(guardian_state.get("ward_rebuff_remaining_s", 0.0)) > 0.0, "el anillo está listo en el estado de combate")
	_check(float(guardian_state.get("ward_rebuff_announce_remaining_s", 0.0)) > 0.0, "la etiqueta breve está activa en la captura cargada")
	var ready_path: String = output_dir.path_join("paladin-rebuff-ready-393x844.png")
	var ready_saved: bool = await _save_capture(surface, ready_path)
	_check(ready_saved, "se guarda captura de Amparo preparado en 393x844")

	for index: int in range(5):
		var angle: float = 0.68 + float(index) * 0.02
		_spawn_at(battle, origin + Vector2.from_angle(angle) * 80.0, 0)
	battle.set_manual_aim(origin + Vector2.RIGHT * 85.0, false)
	battle._manual_attack(slot)
	var slash: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if str(effect.get("kind", "")) == "slash":
			effect["life"] = float(effect.get("duration", 0.22)) * 0.45 # Congela un frame intermedio del barrido real.
			slash = effect
	_check(not slash.is_empty() and bool(slash.get("ward_rebuff", false)), "el ataque real produce el barrido reforzado")
	_check(float(battle.paladin_ward_rebuff_remaining[slot]) == 0.0, "el básico real consume la carga")
	if is_instance_valid(battle.visual):
		battle.visual._track_guardian_attack("shot", origin, slot)
		battle.visual.queue_redraw()
	battle._emit_status()
	await _frames(3)
	await RenderingServer.frame_post_draw
	var slash_path: String = output_dir.path_join("paladin-rebuff-sweep-393x844.png")
	var slash_saved: bool = await _save_capture(surface, slash_path)
	_check(slash_saved, "se guarda captura del barrido real en 393x844")
	report["ready_capture"] = ready_path
	report["slash_capture"] = slash_path
	report["viewport"] = [VIEWPORT_SIZE.x, VIEWPORT_SIZE.y]
	report["ward_cast_succeeded"] = cast_succeeded
	report["ability_input_route"] = "Main._request_run_ability"
	report["slash_half_angle"] = float(slash.get("half_angle", 0.0))
	report["slash_reach"] = Vector2(slash.get("from", Vector2.ZERO)).distance_to(Vector2(slash.get("to", Vector2.ZERO)))
	report["charge_consumed"] = is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot]))
	report["failures"] = failures
	var report_file: FileAccess = FileAccess.open(output_dir.path_join("paladin-rebuff-visual-393x844.json"), FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "\t"))
		report_file.close()
	print("G18_PALADIN_VISUAL | " + JSON.stringify(report))
	battle.queue_free()
	app.queue_free()
	await _finish()


func _spawn_at(battle: Variant, point: Vector2, sector: int) -> Dictionary:
	battle._spawn_enemy(false, "sprout", sector, -1, "iteration-18-rebuff-visual")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = point - CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["sector"] = sector
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["speed"] = 35.0
	enemy["threat_active"] = false
	return enemy


func _find_option(choice: Dictionary, upgrade_id: String) -> Dictionary:
	for option: Dictionary in choice.get("options", []):
		if str(option.get("upgrade_id", "")) == upgrade_id: return option
	return {}


func _save_capture(surface: SubViewport, path: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = surface.get_texture().get_image()
	return not image.is_empty() and image.save_png(path) == OK


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS | " + label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	failures.append(label)
	push_error("FAIL | " + label)


func _finish() -> void:
	await _frames(2)
	if failures.is_empty():
		quit(0)
	else:
		print("RESULT | FAIL | " + str(failures.size()) + " visual fixture checks")
		for failure: String in failures: print(" - " + failure)
		quit(1)


func _frames(count: int) -> void:
	for _index: int in range(count): await process_frame


func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	if marker.is_empty() or not marker.is_absolute_path():
		push_error("SEGURIDAD: se rechaza este fixture sin MOMOI_TEST_APPDATA absoluto; no se cargó Main.")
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
