extends SceneTree
## Pruebas de integración UI20 sobre la ruta Defender real de Main.
## Cada ejecución exige APPDATA aislado antes de instanciar Main.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const OUTPUT_DIR: String = "res://evidence/iteracion-20/ui-hud"
const AIM_POINT: Vector2 = Vector2(555, 285)

var checks: int = 0
var failures: Array[String] = []
var output_path: String = ""
var requested_instance_id: String = ""
var requested_ability_id: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_isolated_appdata():
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--capture") and not args.has("--capture-hold"):
		push_error("SEGURIDAD: --capture requiere --capture-hold para desactivar la captura automática de Main.")
		quit(2)
		return
	output_path = _output_directory(args)
	DirAccess.make_dir_recursive_absolute(output_path)
	var viewport_size: Vector2i = _requested_size()
	DisplayServer.window_set_size(viewport_size)
	get_root().size = viewport_size
	await _frames(2)

	var app: Variant = MAIN_SCENE.instantiate()
	get_root().add_child(app)
	await _frames(8)
	if not is_instance_valid(app):
		_fail("Main se instancia después de validar APPDATA")
		await _finish()
		return
	app.audio.set_muted(true)
	var hub_preview: Variant = app.get("hub_world")
	var profile_store: Variant = app.get("profile")
	var saved_tree_addons: bool = bool(app.get("tree_addons"))
	var saved_addon_loadout: Array = app.get("addon_loadout").duplicate(true)
	var persisted_tree_addons: bool = bool(profile_store.data.get("tree_addons", saved_tree_addons)) if is_instance_valid(profile_store) else saved_tree_addons
	var persisted_addon_loadout: Array = profile_store.data.get("addon_loadout", saved_addon_loadout).duplicate(true) if is_instance_valid(profile_store) else saved_addon_loadout.duplicate(true)
	_check(is_instance_valid(hub_preview) and str(hub_preview.get("combat_profile_id")) == "tree_command_20", "el preview del refugio usa tree_command_20")
	_check(is_instance_valid(hub_preview) and not bool(hub_preview.get("tree_addons")) and (hub_preview.get("addon_loadout") as Array).is_empty(), "el preview no monta los brotes heredados")
	if is_instance_valid(hub_preview) and hub_preview.team.size() > 0:
		var preview_anchor: Vector2 = hub_preview.call("_slot_position", 0)
		_check(is_equal_approx(preview_anchor.distance_to(Vector2(450, 350)), 132.0), "el preview coloca guardianes en el anillo fijo")
	else:
		_check(false, "el preview tiene roster para verificar sus anclajes")
	_check(not _tree_contains_text(app, "Raíces de apoyo"), "el refugio oculta la configuración de brotes en la experiencia 20")
	# Fija tres guardianes en el perfil temporal para ejercitar el roster estrecho
	# de portrait; no toca ningún perfil real.
	var profile_seed: Variant = app.get("profile")
	var three_guardians: Array = ["sentinel", "archer", "mage"]
	if is_instance_valid(profile_seed):
		var unlocked: Array = profile_seed.data.get("unlocked", [])
		if not unlocked.has("mage"):
			unlocked.append("mage")
		_check(bool(profile_seed.call("set_team", three_guardians)), "el perfil temporal acepta una plantilla de tres guardianes")
		app.set("selected_team", three_guardians)
	app.call("start_run")
	await _frames(10)
	var battle: Variant = app.get("battle")
	var arena: Control = app.get("arena_camera") as Control
	var hud: Control = app.get("run_hud") as Control
	_check(str(app.get("screen")) == "battle" and is_instance_valid(battle), "Main inicia Defender por la ruta real")
	_check(is_instance_valid(battle) and bool(battle.get("content_valid")), "el perfil de combate cargó su contenido")
	_check(is_instance_valid(hud) and is_instance_valid(arena), "Main montó RunHUD y ArenaCamera")
	if not is_instance_valid(battle) or not is_instance_valid(hud) or not is_instance_valid(arena):
		await _finish()
		return

	var roster: Array = battle.get("roster_instances")
	var first_id: String = str(roster[0].get("roster_instance_id", "")) if not roster.is_empty() else ""
	var initial_status: Dictionary = battle.get_status()
	_check(str(battle.get("combat_profile_id")) == "tree_command_20", "Defender usa el perfil tree_command_20")
	_check(bool(battle.get("manual_tree_control")), "el básico del árbol admite apuntado manual")
	_check(not bool(battle.get("tree_addons")) and (battle.get("addon_loadout") as Array).is_empty(), "Defender desactiva brotes sin cargar raíces heredadas")
	_check(bool(app.get("tree_addons")) == saved_tree_addons and app.get("addon_loadout") == saved_addon_loadout, "Main conserva la configuración heredada en memoria")
	var saved_profile: Variant = app.get("profile")
	_check(is_instance_valid(saved_profile) and bool(saved_profile.data.get("tree_addons", saved_tree_addons)) == persisted_tree_addons and saved_profile.data.get("addon_loadout", []).duplicate(true) == persisted_addon_loadout, "el perfil histórico conserva su configuración de brotes")
	_check(bool(initial_status.get("guardian_auto_attacks_enabled", false)), "el perfil mantiene los básicos automáticos de los guardianes")
	_check(not first_id.is_empty() and str(initial_status.get("selected_guardian_instance_id", "")) == first_id, "el primer guardián queda seleccionado al iniciar")
	_check(str(hud.call("get_selected_instance_id")) == first_id, "el HUD refleja la selección inicial de Main")

	# La primera captura conserva la ayuda inicial; después se coloca la retícula
	# con firing=false para mostrar el preview sin causar un ataque de prueba.
	var capture_paths: Array[String] = []
	for size: Vector2i in [Vector2i(320, 568), Vector2i(393, 844), Vector2i(1440, 900)]:
		DisplayServer.window_set_size(size)
		get_root().size = size
		await _frames(8)
		if size.x > 320 and not bool(battle.get("manual_aim_valid")):
			battle.call("set_manual_aim", AIM_POINT, false)
			battle.call("_emit_status")
			await _frames(3)
		var capture_file: String = output_path.path_join("battle-main-%dx%d.png" % [size.x, size.y])
		if await _capture_window(capture_file):
			capture_paths.append(capture_file.get_file())
			_check(true, "captura de Main a %dx%d" % [size.x, size.y])
		else:
			_check(false, "captura de Main a %dx%d" % [size.x, size.y])
	# Main recrea ArenaCamera y RunHUD al cambiar entre layouts; conserva Battle.
	battle = app.get("battle")
	arena = app.get("arena_camera") as Control
	hud = app.get("run_hud") as Control
	_check(is_instance_valid(battle) and is_instance_valid(hud) and is_instance_valid(arena), "Main conserva la defensa al reconstruir sus layouts")
	if not is_instance_valid(battle) or not is_instance_valid(hud) or not is_instance_valid(arena):
		app.queue_free()
		await _finish()
		return
	if not bool(battle.get("manual_aim_valid")):
		battle.call("set_manual_aim", AIM_POINT, false)

	# La selección directa consume el tap sin mover el apuntado del árbol ni lanzar poderes.
	roster = battle.get("roster_instances")
	if roster.size() >= 2:
		var second_id: String = str(roster[1].get("roster_instance_id", ""))
		var aim_before: Vector2 = battle.get("manual_aim_world_position")
		var firing_before: bool = bool(battle.get("manual_firing"))
		var tree_attacks_before: int = int(battle.get("manual_basic_attacks"))
		hud.connect("ability_requested", _on_ability_requested)
		var second_anchor: Vector2 = battle.call("_slot_position", 1)
		var second_view_point: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(second_anchor)
		_send_mouse_button(arena, second_view_point, true)
		_send_mouse_button(arena, second_view_point + Vector2(4, 2), false)
		var aim_after_tap: Vector2 = battle.get("manual_aim_world_position")
		_check(str(battle.get_status().get("selected_guardian_instance_id", "")) == second_id, "un toque sobre el anclaje selecciona ese guardián")
		_check(aim_after_tap == aim_before and bool(battle.get("manual_firing")) == firing_before, "seleccionar un muñeco preserva punto y estado de disparo del árbol")
		_check(int(battle.get("manual_basic_attacks")) == tree_attacks_before, "seleccionar un muñeco no dispara el básico del árbol")
		_check(requested_instance_id.is_empty(), "seleccionar un muñeco no solicita un poder")
		_check(str(hud.call("get_selected_instance_id")) == second_id, "la selección directa sincroniza el HUD de poderes")

		# El movimiento menor al umbral mantiene el gesto como toque; superar 13 px
		# convierte el gesto en apuntado y no roba la selección del retrato/modelo.
		var first_anchor: Vector2 = battle.call("_slot_position", 0)
		var first_view_point: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(first_anchor)
		_send_mouse_button(arena, first_view_point, true)
		_send_mouse_motion(arena, first_view_point + Vector2(8, 0))
		_send_mouse_button(arena, first_view_point + Vector2(8, 0), false)
		_check(str(battle.get_status().get("selected_guardian_instance_id", "")) == str(roster[0].get("roster_instance_id", "")), "el gesto corto sobre el guardián se conserva como selección")
		var aim_before_drag: Vector2 = battle.get("manual_aim_world_position")
		_send_mouse_button(arena, second_view_point, true)
		_send_mouse_motion(arena, second_view_point + Vector2(28, 0))
		_send_mouse_button(arena, second_view_point + Vector2(28, 0), false)
		_check(str(battle.get_status().get("selected_guardian_instance_id", "")) == str(roster[0].get("roster_instance_id", "")), "arrastrar desde un muñeco no cambia la selección")
		_check(battle.get("manual_aim_world_position") != aim_before_drag, "arrastrar desde el campo mueve el apuntado del árbol")

		# El ID de la habilidad sigue al guardián elegido, incluso si el fixture
		# habilita temporalmente el primer poder para verificar la señal de envío.
		hud.call("select_guardian", second_id)
		var second_entry: Dictionary = roster[1]
		var expected_abilities: Array = hud.call("_abilities_for_entry", second_entry)
		var actual_abilities: Array = hud.get("_current_abilities")
		var expected_ability_id: String = str(expected_abilities[0].get("ability_id", "")) if not expected_abilities.is_empty() else ""
		var displayed_ability_id: String = str(actual_abilities[0].get("ability_id", "")) if not actual_abilities.is_empty() else ""
		_check(not expected_ability_id.is_empty() and displayed_ability_id == expected_ability_id, "la ficha muestra poderes del guardián seleccionado")
		if not expected_abilities.is_empty():
			var forced_ability: Dictionary = expected_abilities[0].duplicate(true)
			forced_ability["cooldown_remaining"] = 0.0
			forced_ability["ready"] = true
			forced_ability["valid"] = true
			var forced_abilities: Array[Dictionary] = [forced_ability]
			hud.set("_current_abilities", forced_abilities)
			hud.call("_request_ability", 0)
			_check(requested_instance_id == second_id and requested_ability_id == expected_ability_id, "la solicitud de poder conserva el ID de instancia seleccionado")
	else:
		_check(false, "la ruta Defender ofrece al menos dos guardianes para verificar selección")

	# Bordes de entrada: un release huérfano y la pérdida de foco/pausa de
	# aplicación no deben reanimar el disparo del árbol.
	battle.call("set_manual_aim", AIM_POINT, false)
	var orphan_aim: Vector2 = battle.get("manual_aim_world_position")
	var orphan_attacks: int = int(battle.get("manual_basic_attacks"))
	var empty_point: Vector2 = arena.get_global_transform().affine_inverse() * battle.to_global(Vector2(760, 520))
	_send_mouse_button(arena, empty_point, false)
	_check(not bool(arena.get("pressed")), "un mouse-up huérfano no deja el gesto presionado")
	_check(battle.get("manual_aim_world_position") == orphan_aim and not bool(battle.get("manual_firing")), "un mouse-up huérfano no apunta ni reactiva el disparo")
	battle.call("step", 0.8)
	_check(int(battle.get("manual_basic_attacks")) == orphan_attacks, "un mouse-up huérfano no dispara el básico")
	_send_mouse_button(arena, empty_point, true)
	_send_mouse_motion(arena, empty_point + Vector2(24, 0))
	_check(bool(arena.get("pressed")) and bool(battle.get("manual_firing")), "el ciclo normal down→drag→up sigue apuntando")
	_send_mouse_button(arena, empty_point + Vector2(24, 0), false)
	_check(not bool(arena.get("pressed")), "el ciclo normal de pulsación se cierra al soltar")
	for notification: int in [Control.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Control.NOTIFICATION_APPLICATION_FOCUS_OUT, Control.NOTIFICATION_APPLICATION_PAUSED]:
		_send_mouse_button(arena, empty_point, true)
		_send_mouse_motion(arena, empty_point + Vector2(18, 0))
		battle.call("set_manual_aim", AIM_POINT, true)
		arena.call("_notification", notification)
		_check(not bool(arena.get("pressed")) and not bool(battle.get("manual_firing")), "la notificación %d limpia pulsación y disparo sostenido" % notification)
		_send_mouse_button(arena, empty_point, false)
		_check(not bool(battle.get("manual_firing")), "un mouse-up posterior a la notificación %d no reanima el disparo" % notification)

	# Portrait angosto: Q/E, tap y swipe dejan a la vista el retrato elegido y no
	# otorgan poderes a nadie. La simulación de entrada es programática, no física.
	DisplayServer.window_set_size(Vector2i(393, 844))
	get_root().size = Vector2i(393, 844)
	await _frames(16)
	battle = app.get("battle")
	hud = app.get("run_hud") as Control
	arena = app.get("arena_camera") as Control
	var portrait_roster: Array = battle.get("roster_instances")
	requested_instance_id = ""
	requested_ability_id = ""
	var portrait_chips: Array = hud.get("_portrait_chips") if is_instance_valid(hud) else []
	var portrait_scroll: ScrollContainer = hud.get("_roster_scroll") if is_instance_valid(hud) else null
	_check(portrait_roster.size() >= 3 and portrait_chips.size() == portrait_roster.size(), "portrait muestra tres retratos en el roster desplazable")
	if portrait_roster.size() >= 3 and portrait_chips.size() >= 3 and is_instance_valid(portrait_scroll):
		var third_id: String = str(portrait_roster[2].get("roster_instance_id", ""))
		hud.call("select_guardian", third_id)
		await _frames(3)
		_check(str(hud.call("get_selected_instance_id")) == third_id and _portrait_visible_in_scroller(portrait_chips[2], portrait_scroll), "elegir el tercer retrato lo deja a la vista")
		var reveal_capture: String = output_path.path_join("portrait-third-selected-393x844.png")
		_check(await _capture_window(reveal_capture), "captura del tercer retrato visible en portrait")
		var key_event := InputEventKey.new()
		key_event.pressed = true
		key_event.keycode = KEY_Q
		hud.call("_unhandled_key_input", key_event)
		await _frames(3)
		_check(str(hud.call("get_selected_instance_id")) == str(portrait_roster[1].get("roster_instance_id", "")) and _portrait_visible_in_scroller(portrait_chips[1], portrait_scroll), "Q cambia la selección y deja visible el retrato")
		var tap_point: Vector2 = portrait_chips[0].get_global_rect().get_center()
		_send_screen_touch(portrait_chips[0], tap_point, true)
		_send_screen_touch(hud, tap_point, false)
		await _frames(3)
		_check(str(hud.call("get_selected_instance_id")) == str(portrait_roster[0].get("roster_instance_id", "")) and _portrait_visible_in_scroller(portrait_chips[0], portrait_scroll), "el tap sobre el retrato selecciona y lo deja visible")
		var swipe_start: Vector2 = portrait_chips[0].get_global_rect().get_center()
		_send_screen_touch(portrait_chips[0], swipe_start, true)
		_send_screen_drag(hud, swipe_start + Vector2(-40, 0))
		_check(str(hud.call("get_selected_instance_id")) == str(portrait_roster[0].get("roster_instance_id", "")), "el swipe no cambia la selección durante el arrastre")
		_send_screen_touch(hud, swipe_start + Vector2(-40, 0), false)
		await _frames(3)
		_check(str(hud.call("get_selected_instance_id")) == str(portrait_roster[1].get("roster_instance_id", "")) and _portrait_visible_in_scroller(portrait_chips[1], portrait_scroll), "un swipe horizontal cambia la selección una vez al soltar y deja visible el retrato")
		var short_start: Vector2 = portrait_chips[1].get_global_rect().get_center()
		_send_screen_touch(portrait_chips[1], short_start, true)
		_send_screen_drag(hud, short_start + Vector2(20, 0))
		_send_screen_touch(hud, short_start + Vector2(20, 0), false)
		await _frames(2)
		_check(str(hud.call("get_selected_instance_id")) == str(portrait_roster[1].get("roster_instance_id", "")), "un arrastre de 20 px no selecciona ni cuenta como swipe")
		_check(requested_instance_id.is_empty(), "elegir retratos por tap, Q/E o swipe no gasta poderes")
	else:
		_check(false, "el roster portrait conserva tres fichas para probar el desplazamiento")

	# Fixture visual controlado: un básico autónomo y un bloqueo producen las
	# reacciones del personaje sin depender del tiempo de la partida.
	var battle_view: Variant = battle.get("visual")
	_check(is_instance_valid(battle_view), "Battle conecta una vista para respuestas de guardianes")
	if is_instance_valid(battle_view) and roster.size() > 1:
		battle.enemies.clear()
		battle.effects.clear()
		var attack_slot: int = 1
		var attack_origin: Vector2 = battle.call("_manual_attack_origin", attack_slot)
		var attack_target: Vector2 = attack_origin + Vector2(48, 0)
		battle.call("_spawn_enemy", false, "sprout", 0, -1, "ui20-hero-attack-reaction")
		var attack_enemy: Dictionary = battle.enemies.back()
		var attack_offset: Vector2 = attack_target - Vector2(450, 350)
		attack_enemy["angle"] = attack_offset.angle()
		attack_enemy["distance"] = attack_offset.length()
		battle.call("_auto_attack", attack_slot)
		var attack_identity: String = str(roster[attack_slot].get("roster_instance_id", ""))
		_check(battle_view.get("guardian_attack_cues").has(attack_identity), "el básico automático inicia la anticipación y el recoil del guardián atacante")
		var forced_windup: Dictionary = {"state": "ENGAGE", "attack_timer": 0.09}
		_check(float(battle_view.call("_guardian_windup_progress", forced_windup, false)) > 0.0, "la anticipación del guardián sigue su básico automático")
		var forced_danger: Dictionary = {"state": "STALLED", "guard": 100.0, "guard_max": 100.0}
		_check(is_equal_approx(float(battle_view.call("_guardian_danger_amount", forced_danger)), 1.0), "el estado de peligro produce una reacción corporal contenida")
		var guard_slot: int = battle.team.find("sentinel")
		if guard_slot >= 0:
			battle.guardian_guard[guard_slot] = float(battle.call("_paladin_guard_max", guard_slot))
			battle.call("_spawn_enemy", false, "sprout", 0, -1, "ui20-hero-hit-reaction")
			var impact_enemy: Dictionary = battle.enemies.back()
			impact_enemy["blocked_by"] = guard_slot
			var guard_impact_offset: Vector2 = (battle.call("_slot_position", guard_slot) + Vector2(20, 0)) - Vector2(450, 350)
			impact_enemy["angle"] = guard_impact_offset.angle()
			impact_enemy["distance"] = guard_impact_offset.length()
			battle.call("_enemy_impact", impact_enemy)
			var guard_visual: Dictionary = battle_view.call("_guardian_for_slot", guard_slot)
			var guard_identity: String = str(battle_view.call("_guardian_identity", guard_visual, guard_slot))
			_check(battle_view.get("guardian_hit_reactions").has(guard_identity), "el impacto bloqueado por el Paladín dispara su reacción")
		else:
			_check(false, "la plantilla incluye al Paladín para verificar reacción al impacto")
		battle_view.call("set_reduced_motion", true)
		_check(battle_view.get("guardian_hit_reactions").is_empty(), "movimiento reducido elimina el recoil de impacto")
		_check(is_zero_approx(float(battle_view.call("_guardian_windup_progress", forced_windup, false))), "movimiento reducido suprime la anticipación")
		battle_view.call("set_reduced_motion", false)
	else:
		_check(false, "la vista visual conserva dos guardianes para probar sus respuestas")

	# Pausa y carta congelan la cadencia del básico apuntado, incluido el estado firing.
	battle.call("set_paused", true)
	battle.call("set_manual_aim", AIM_POINT, true)
	var paused_attacks: int = int(battle.get("manual_basic_attacks"))
	battle.call("step", 3.0)
	_check(not bool(battle.get("manual_firing")) and int(battle.get("manual_basic_attacks")) == paused_attacks, "la pausa no dispara el básico del árbol")
	battle.call("set_paused", false)
	var progression: Variant = battle.get("progression")
	var reward_added: bool = progression.call("request_encounter_reward", "ui20-card-pause", "chapter", 1) if is_instance_valid(progression) else false
	battle.call("_sync_progression_pause")
	battle.call("set_manual_aim", AIM_POINT, true)
	var card_attacks: int = int(battle.get("manual_basic_attacks"))
	battle.call("step", 3.0)
	_check(reward_added and bool(battle.get("awaiting_choice")), "el fixture abre una carta real de progresión")
	_check(not bool(battle.get("manual_firing")) and int(battle.get("manual_basic_attacks")) == card_attacks, "la carta pendiente no dispara el básico del árbol")

	var manifest: Dictionary = {
		"fixture": "UI20 sobre Main real; no es una partida humana",
		"appdata_isolated": true,
		"capture_sizes": ["320x568", "393x844", "1440x900"],
		"captures": capture_paths,
		"profile_id": str(battle.get("combat_profile_id")),
		"selected_guardian_after_ui_checks": str(battle.get_status().get("selected_guardian_instance_id", "")),
		"checks": checks,
		"failures": failures
	}
	var manifest_file: FileAccess = FileAccess.open(output_path.path_join("ui20-manifest.json"), FileAccess.WRITE)
	if manifest_file != null:
		manifest_file.store_string(JSON.stringify(manifest, "\t"))
		manifest_file.close()
	else:
		_fail("se guarda el manifiesto de capturas UI20")
	app.queue_free()
	await _finish()


func _requested_size() -> Vector2i:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(args.size() - 1):
		if str(args[index]).is_valid_int() and str(args[index + 1]).is_valid_int():
			return Vector2i(maxi(320, int(args[index])), maxi(280, int(args[index + 1])))
	return Vector2i(1440, 900)


func _require_isolated_appdata() -> bool:
	var expected: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	var actual: String = OS.get_environment("APPDATA").strip_edges()
	if expected.is_empty() or actual.is_empty() or not expected.is_absolute_path():
		push_error("SEGURIDAD: falta MOMOI_TEST_APPDATA absoluto; no se instanció Main.")
		quit(2)
		return false
	var expected_normalized: String = _normalize_path(expected)
	var actual_normalized: String = _normalize_path(actual)
	var user_data_normalized: String = _normalize_path(OS.get_user_data_dir())
	if expected_normalized != actual_normalized or not user_data_normalized.begins_with(expected_normalized + "/"):
		push_error("SEGURIDAD: APPDATA o user:// queda fuera del perfil UI20; no se instanció Main. APPDATA=%s user://=%s" % [actual, OS.get_user_data_dir()])
		quit(2)
		return false
	print("TEMP_PROFILE | " + OS.get_user_data_dir())
	return true


func _normalize_path(path: String) -> String:
	var normalized: String = path.replace("\\", "/").simplify_path().trim_suffix("/")
	return normalized.to_lower() if OS.get_name() == "Windows" else normalized


func _output_directory(args: PackedStringArray) -> String:
	var requested_path: String = ""
	for index: int in range(args.size()):
		var argument: String = str(args[index])
		if argument.begins_with("--output-dir="):
			requested_path = argument.trim_prefix("--output-dir=").strip_edges().trim_prefix("\"").trim_suffix("\"")
			break
		if argument == "--output-dir" and index + 1 < args.size():
			requested_path = str(args[index + 1]).strip_edges().trim_prefix("\"").trim_suffix("\"")
			break
	if requested_path.is_empty():
		return ProjectSettings.globalize_path(OUTPUT_DIR)
	if requested_path.begins_with("res://"):
		return ProjectSettings.globalize_path(requested_path)
	if requested_path.is_absolute_path():
		return requested_path.simplify_path()
	return ProjectSettings.globalize_path("res://" + requested_path.trim_prefix("/"))


func _send_mouse_button(arena: Control, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	arena.call("_gui_input", event)


func _send_mouse_motion(arena: Control, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	arena.call("_gui_input", event)


func _send_screen_touch(target: Control, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = pressed
	event.position = point
	# La pulsación la reclama el retrato; el release se sigue en el HUD para no
	# perderlo si el dedo sale de la ficha durante un swipe.
	if pressed:
		event.position = target.get_global_transform_with_canvas().affine_inverse() * point
		target.emit_signal("gui_input", event)
	else:
		target.call("_input", event)


func _send_screen_drag(hud: Control, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = point
	hud.call("_input", event)


func _portrait_visible_in_scroller(chip: Control, scroller: ScrollContainer) -> bool:
	if not is_instance_valid(chip) or not is_instance_valid(scroller) or not chip.is_visible_in_tree():
		return false
	var inner: Rect2 = chip.get_global_rect()
	var outer: Rect2 = scroller.get_global_rect()
	return inner.position.x >= outer.position.x - 1.0 and inner.end.x <= outer.end.x + 1.0 and inner.position.y < outer.end.y and inner.end.y > outer.position.y


func _capture_window(path: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = get_root().get_texture().get_image()
	return not image.is_empty() and image.save_png(path) == OK


func _on_ability_requested(instance_id: String, ability_id: String) -> void:
	requested_instance_id = instance_id
	requested_ability_id = ability_id


func _tree_contains_text(node: Node, needle: String) -> bool:
	if node is Label and needle in str(node.text):
		return true
	if node is Button and needle in str(node.text):
		return true
	for child: Node in node.get_children():
		if _tree_contains_text(child, needle):
			return true
	return false


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		_fail(label)


func _fail(label: String) -> void:
	failures.append(label)
	push_error("FAIL | " + label)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _finish() -> void:
	await _frames(2)
	if failures.is_empty():
		print("RESULT | PASS | %d UI20 checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d UI20 checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)
