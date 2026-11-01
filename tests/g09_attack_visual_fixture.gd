extends SceneTree
## Fixture G09 de ataque manual. Usa la escena, el Battle y los enemigos reales;
## inmoviliza el estado después de resolver un lanzamiento para fotografiarlo.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const CENTER: Vector2 = Vector2(450, 350)

var viewport_size: Vector2i = Vector2i(393, 844)
var output_dir: String = ""
var tag: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _option(name: String, fallback: String) -> String:
	var prefix: String = "--%s=" % name
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return fallback


func _run() -> void:
	var dimensions: PackedStringArray = _option("size", "393x844").split("x")
	if dimensions.size() == 2:
		viewport_size = Vector2i(maxi(1, int(dimensions[0])), maxi(1, int(dimensions[1])))
	tag = _option("tag", "g09-%s-%dx%d" % [_option("unit", "archer"), viewport_size.x, viewport_size.y])
	output_dir = _option("output", "evidence/iteracion-17/g09-luna")
	if not output_dir.is_absolute_path():
		output_dir = ProjectSettings.globalize_path("res://" + output_dir)
	DirAccess.make_dir_recursive_absolute(output_dir)
	get_root().size = viewport_size
	var surface: SubViewport = SubViewport.new()
	surface.size = viewport_size
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(surface)
	await _frames(2)
	var app: Variant = MAIN_SCENE.instantiate()
	surface.add_child(app)
	await _frames(8)
	app.selected_team = ["archer", "mage", "sentinel"]
	app.start_run()
	await _frames(8)
	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle):
		push_error("No se pudo iniciar la defensa para el fixture G09.")
		quit(1)
		return
	battle.set_process(false)
	battle.set_physics_process(false)
	var reduced_motion: bool = _option("reduced-motion", "false").to_lower() in ["1", "true", "yes"]
	if reduced_motion:
		battle.set_reduced_motion(true)
	var unit_id: String = _option("unit", "archer")
	var slot: int = (battle.get("team") as Array).find(unit_id)
	if slot < 0:
		push_error("Unidad no presente en el fixture: " + unit_id)
		quit(1)
		return
	var roster: Array = app.get("selected_roster")
	if slot < roster.size():
		app._on_run_guardian_selected(str(roster[slot].get("roster_instance_id", "")))
	var origin: Vector2 = battle._manual_attack_origin(slot)
	var forward: Vector2 = Vector2.RIGHT.rotated(0.08)
	battle.set_manual_aim(origin + forward * 40.0, true)
	var initial_preview: Dictionary = battle.get_manual_aim_preview(slot)
	var attack_range: float = maxf(40.0, float(initial_preview.get("range", 180.0)))
	var requested_distance: float = minf(150.0, attack_range * (0.64 if unit_id == "sentinel" else 0.74))
	var aim: Vector2 = origin + forward * requested_distance
	var aim_preview: Dictionary = battle.get_manual_aim_preview(slot)
	# El primer preview se toma con el centro temporal; fijar el objetivo ahora
	# respeta el mismo origen real y sólo configura input de la escena de evidencia.
	battle.set_manual_aim(aim, true)
	aim_preview = battle.get_manual_aim_preview(slot)
	if not bool(aim_preview.get("in_range", false)):
		var safe_distance: float = maxf(18.0, float(aim_preview.get("range", attack_range)) * 0.58)
		aim = origin + forward * safe_distance
		battle.set_manual_aim(aim, true)
		aim_preview = battle.get_manual_aim_preview(slot)
	var target_count: int = 5
	for index: int in range(target_count):
		var kind: String = "brute" if index == 4 else ("runner" if index == 3 else "sprout")
		var offset: Vector2 = Vector2.ZERO
		if index == 1:
			offset = forward.orthogonal() * 17.0
		elif index == 2:
			offset = -forward.orthogonal() * 20.0
		elif index == 3:
			offset = forward * 32.0
		elif index == 4:
			offset = Vector2(-170.0, -145.0)
		var enemy_point: Vector2 = aim + offset
		battle._spawn_enemy(false, kind, index % 4, 1)
		var enemy: Dictionary = battle.enemies[-1]
		var from_center: Vector2 = enemy_point - CENTER
		enemy["angle"] = from_center.angle()
		enemy["distance"] = from_center.length()
		if kind == "brute":
			battle._begin_enemy_threat(enemy, "windup", 0.9)
	var hp_before: Array[float] = []
	for enemy: Dictionary in battle.enemies:
		hp_before.append(float(enemy.get("hp", 0.0)))
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
	await _frames(3)
	var preview: Dictionary = battle.get_manual_aim_preview(slot)
	if not bool(preview.get("in_range", false)):
		push_error("El fixture no pudo fijar un objetivo dentro del alcance.")
		quit(1)
		return
	var visual: Node2D = battle.get("visual") as Node2D
	var windup_path: String = ""
	var windup_visible: bool = false
	if not reduced_motion and is_instance_valid(visual):
		var attack_timers: Array = battle.get("attack_timers")
		attack_timers[slot] = 0.09
		battle.set("attack_timers", attack_timers)
		battle._emit_status()
		await _frames(2)
		var windup_state: Dictionary = visual.call("_guardian_for_slot", slot)
		windup_visible = float(visual.call("_guardian_windup_progress", windup_state, true)) > 0.0
		var windup_image: Image = surface.get_texture().get_image()
		windup_path = output_dir.path_join("windup-%s.png" % tag)
		var windup_error: Error = windup_image.save_png(windup_path)
		if windup_error != OK:
			push_error("No se pudo guardar la captura de anticipación G09: %d" % windup_error)
			quit(1)
			return
		attack_timers[slot] = 0.0
		battle.set("attack_timers", attack_timers)
		battle._emit_status()
		await _frames(1)
	battle.call("_manual_attack", slot)
	var selected_id: String = str(battle.get("controlled_guardian_instance_id"))
	var attack_cues: Dictionary = visual.get("guardian_attack_cues") if is_instance_valid(visual) else {}
	var captured_cue: Dictionary = attack_cues.get(selected_id, {})
	var cue_captured: bool = not captured_cue.is_empty()
	var cue_life_during_pause: float = float(captured_cue.get("life", -1.0))
	battle.set("paused", true)
	await _frames(3)
	attack_cues = visual.get("guardian_attack_cues") if is_instance_valid(visual) else {}
	captured_cue = attack_cues.get(selected_id, {})
	var pause_freezes_cue: bool = cue_captured and is_equal_approx(float(captured_cue.get("life", -2.0)), cue_life_during_pause)
	battle.set("paused", false)
	# Congelar la vista mantiene visible la escena real para capturarla; los pasos
	# de vuelo/impacto posteriores usan los métodos reales del proyectil.
	if is_instance_valid(visual):
		visual.set_process(false)
		visual.set_physics_process(false)
		visual.queue_redraw()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = surface.get_texture().get_image()
	if image.is_empty():
		push_error("La captura G09 quedó vacía.")
		quit(1)
		return
	var image_path: String = output_dir.path_join("combat-%s.png" % tag)
	var save_error: Error = image.save_png(image_path)
	if save_error != OK:
		push_error("No se pudo guardar la captura G09: %d" % save_error)
		quit(1)
		return
	var flight_path: String = ""
	var manual_projectile: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if not bool(effect.get("manual_projectile", false)):
			continue
		manual_projectile = effect
		var travel_s: float = maxf(0.08, float(effect.get("manual_distance", 0.0)) / 650.0)
		var flight_s: float = travel_s * 0.45
		battle.call("_update_manual_projectile", effect, flight_s)
		if is_instance_valid(visual):
			visual.queue_redraw()
		await _frames(2)
		await RenderingServer.frame_post_draw
		var flight_image: Image = surface.get_texture().get_image()
		flight_path = output_dir.path_join("flight-%s.png" % tag)
		var flight_error: Error = flight_image.save_png(flight_path)
		if flight_error != OK:
			push_error("No se pudo guardar la captura de vuelo G09: %d" % flight_error)
			quit(1)
			return
		battle.call("_update_manual_projectile", effect, travel_s - flight_s + 0.03)
		break
	if is_instance_valid(visual):
		visual.queue_redraw()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var impact_image: Image = surface.get_texture().get_image()
	var impact_path: String = output_dir.path_join("impact-%s.png" % tag)
	var impact_error: Error = impact_image.save_png(impact_path)
	if impact_error != OK:
		push_error("No se pudo guardar la captura de impacto G09: %d" % impact_error)
		quit(1)
		return
	var hp_after: Array[float] = []
	for enemy: Dictionary in battle.enemies:
		hp_after.append(float(enemy.get("hp", 0.0)))
	var damaged_count: int = 0
	for index: int in range(mini(hp_before.size(), hp_after.size())):
		if hp_after[index] < hp_before[index]:
			damaged_count += 1
	var impact_cues: Dictionary = visual.get("attack_impact_cues") if is_instance_valid(visual) else {}
	var expected_hits: int = 2 if unit_id == "mage" else 1
	var failures: Array[String] = []
	if not cue_captured:
		failures.append("el ataque manual no produjo cue visual para el guardián activo")
	if not pause_freezes_cue:
		failures.append("el cue de ataque avanzó mientras la defensa estaba pausada")
	if not reduced_motion and not windup_visible:
		failures.append("la cuenta regresiva del ataque no produjo una anticipación visual")
	if damaged_count < expected_hits:
		failures.append("el impacto real no aplicó daño al objetivo esperado")
	if unit_id == "mage" and impact_cues.size() != 1:
		failures.append("el impacto de área no se consolidó en una sola señal visible")
	var reduced_motion_stays_centered: bool = not reduced_motion or (is_instance_valid(visual) and Vector2(visual.position).is_zero_approx() and float(visual.get("shake")) <= 0.0)
	if not reduced_motion_stays_centered:
		failures.append("movimiento reducido dejó sacudida activa")
	var effects: Array[Dictionary] = []
	for effect: Dictionary in battle.effects:
		effects.append({
			"kind": str(effect.get("kind", "")),
			"from": [float(effect.get("from", Vector2.ZERO).x), float(effect.get("from", Vector2.ZERO).y)],
			"to": [float(effect.get("to", Vector2.ZERO).x), float(effect.get("to", Vector2.ZERO).y)],
			"splash": float(effect.get("manual_splash", effect.get("splash", 0.0))),
			"impact_zone": bool(effect.get("manual_impact_zone", false))
		})
	var report: Dictionary = {
		"fixture": "tests/g09_attack_visual_fixture.gd",
		"tag": tag,
		"unit": unit_id,
		"viewport": [viewport_size.x, viewport_size.y],
		"in_range": bool(preview.get("in_range", false)),
		"attack_kind": str(preview.get("attack_kind", "")),
		"splash_radius": float(preview.get("splash_radius", 0.0)),
		"attack_cue_captured": cue_captured,
		"windup_precedes_attack": windup_visible,
		"pause_freezes_attack_cue": pause_freezes_cue,
		"reduced_motion": reduced_motion,
		"reduced_motion_stays_centered": reduced_motion_stays_centered,
		"hp_before": hp_before,
		"hp_after": hp_after,
		"damaged_enemy_count": damaged_count,
		"area_impact_cue_count": impact_cues.size(),
		"effects": effects,
		"windup_capture": windup_path,
		"capture": image_path,
		"flight_capture": flight_path,
		"impact_capture": impact_path,
		"failures": failures
	}
	var report_file: FileAccess = FileAccess.open(output_dir.path_join("combat-%s.json" % tag), FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "\t"))
		report_file.close()
	print("G09_VISUAL | " + JSON.stringify(report))
	quit(1 if not failures.is_empty() else 0)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame
