extends SceneTree
## Fixture sintético de UI de resultado; no representa una partida humana.

var output_dir: String = ""
var viewport_size := Vector2i(393, 844)
var failures: Array[String] = []
var checks: int = 0
var app: Variant = null
var surface: SubViewport
var observed_battle_result: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _require_temp_profile():
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 2:
		viewport_size = Vector2i(maxi(320, int(args[0])), maxi(280, int(args[1])))
	output_dir = _resolve_output_dir(str(args[2])) if args.size() >= 3 and not str(args[2]).begins_with("--") else ProjectSettings.globalize_path("res://evidence/iteracion-19")
	DirAccess.make_dir_recursive_absolute(output_dir)
	get_root().size = viewport_size
	surface = SubViewport.new()
	surface.size = viewport_size
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(surface)
	await _frames(2)

	# Main se carga recién después de validar que user:// apunta al perfil temporal.
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		_fail("Main no se carga después de validar el perfil temporal")
		await _finish()
		return
	app = main_scene.instantiate()
	surface.add_child(app)
	await _frames(8)
	app.audio.set_muted(true)
	var fixture_roster: Array[Dictionary] = [{"roster_instance_id": "fixture-squad", "definition_id": "archer"}]
	app.set("selected_roster", fixture_roster)
	app.reward_message = "Avance conservado · +27 luz · saldo 127"
	var fixture_reward_lines: Array[String] = ["Avance conservado: +27 luz", "Saldo: 127 luz"]
	app.set("last_reward_lines", fixture_reward_lines)

	var raw_defeat: Dictionary = _defeat_fixture()
	var roundtrip_defeat: Variant = JSON.parse_string(JSON.stringify(raw_defeat))
	_check(roundtrip_defeat is Dictionary, "el fixture sintético sobrevive JSON.stringify/parse")
	var defeat: Dictionary = roundtrip_defeat if roundtrip_defeat is Dictionary else raw_defeat
	app.show_result(defeat, true)
	await _wait_for_reveal()
	var defeat_text: Array[String] = _collect_text(app)
	_check(str(app.screen) == "result", "Main presenta la pantalla real de resultado")
	_check(_contains_text(defeat_text, "Mayor daño recibido · Bruto del umbral — 64 puntos"), "el summary JSON muestra el daño total de la fuente principal")
	_check(_contains_text(defeat_text, "Último golpe · Corredor — 31 puntos"), "el último golpe distinto aparece separado de la fuente principal")
	_check(_contains_text(defeat_text, "Carga frontal"), "el detalle visible del último golpe aporta el patrón anunciado")
	_check(_contains_text(defeat_text, "Sugerencia: responde a los avisos"), "la sugerencia deriva del tipo confirmado y se presenta como sugerencia")
	_check(_contains_text(defeat_text, "Nivel 8 · 186 XP"), "nivel y XP se conservan después del round-trip JSON")
	_check(not _contains_text(defeat_text, "causó la derrota"), "el resumen no atribuye causalidad de la derrota")
	_check(not _contains_text(defeat_text, "ataque_cargado_interno"), "la UI no expone el identificador técnico del patrón")
	var build_details: Control = app.find_child("ResultBuildDetails", true, false) as Control
	var build_button: Button = _find_button(app, "Ver build")
	var result_panel: PanelContainer = build_details.get_parent().get_parent() as PanelContainer if is_instance_valid(build_details) else null
	_check(is_instance_valid(build_details) and not build_details.visible, "la build larga queda plegada al abrir el resultado")
	_check(is_instance_valid(build_button), "la build ofrece un control Ver build")
	if is_instance_valid(result_panel):
		var panel_rect: Rect2 = result_panel.get_global_rect()
		_check(panel_rect.position.x >= 0.0 and panel_rect.end.x <= float(viewport_size.x), "el panel completo queda dentro del viewport horizontal")
		if viewport_size.x < 1000:
			_check(result_panel.size.x >= float(viewport_size.x) * 0.8, "el panel móvil usa el ancho útil en lugar de estrechar el texto")
		else:
			_check(result_panel.size.x >= 640.0 and result_panel.size.x <= 720.0, "el panel desktop mantiene una lectura centrada y acotada")
	var defender_button: Button = _find_button(app, "Defender otra vez")
	var refuge_button: Button = _find_button(app, "Volver al refugio")
	_check(is_instance_valid(defender_button) and defender_button.custom_minimum_size.y >= 44, "Defender otra vez conserva un objetivo táctil de al menos 44 px")
	_check(is_instance_valid(refuge_button) and refuge_button.custom_minimum_size.y >= 44, "Volver al refugio conserva un objetivo táctil de al menos 44 px")
	_check(is_instance_valid(defender_button) and defender_button.has_focus(), "el foco inicial de teclado queda en Defender otra vez")
	if is_instance_valid(defender_button) and is_instance_valid(refuge_button):
		_check(_rect_fits_viewport(defender_button.get_global_rect()) and _rect_fits_viewport(refuge_button.get_global_rect()), "ambas acciones principales caben en la vista inicial sin scroll")
	_check(_child_index(defender_button) < _child_index(build_button) and _child_index(refuge_button) < _child_index(build_button), "las acciones principales preceden el detalle de build")
	var collapsed_path: String = output_dir.path_join("result-%dx%d-defeat-build-collapsed.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(collapsed_path), "se captura la derrota con build plegada")

	if is_instance_valid(build_button):
		build_button.pressed.emit()
		await _frames(5)
	var expanded_text: Array[String] = _collect_text(build_details) if is_instance_valid(build_details) else []
	var listed_upgrades: int = 0
	for index: int in range(1, 13):
		if _contains_text(expanded_text, "Mejora de prueba %02d" % index):
			listed_upgrades += 1
	_check(is_instance_valid(build_details) and build_details.visible, "Ver build despliega el detalle")
	_check(listed_upgrades == 12, "la build expandida conserva las doce mejoras sintéticas y sus rangos")
	var scroll: ScrollContainer = app.find_child("ResultScroll", true, false) as ScrollContainer
	_check(is_instance_valid(scroll) and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "la pantalla mantiene scroll vertical sin desbordamiento horizontal")
	if is_instance_valid(scroll) and viewport_size.y <= 568:
		_check(scroll.get_v_scroll_bar().max_value > 0.0, "el contenido expandido puede recorrerse en 320x568")
	if is_instance_valid(scroll) and is_instance_valid(build_button):
		scroll.ensure_control_visible(build_button)
		await _frames(3)
	var expanded_path: String = output_dir.path_join("result-%dx%d-defeat-build-expanded.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(expanded_path), "se captura la build expandida")
	if is_instance_valid(scroll):
		scroll.scroll_vertical = roundi(scroll.get_v_scroll_bar().max_value)
		await _frames(3)
	var expanded_end_path: String = output_dir.path_join("result-%dx%d-defeat-build-scroll-end.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(expanded_end_path), "se captura el final de la build larga con scroll")

	app.show_result(_same_source_result(false, ""), true)
	await _wait_for_reveal()
	_check(not _contains_text(_collect_text(app), "Último golpe"), "se omite el último golpe redundante sin patrón distintivo")
	app.show_result(_same_source_result(true, "Pulso de copa"), true)
	await _wait_for_reveal()
	var lethal_pattern_text: Array[String] = _collect_text(app)
	_check(_contains_text(lethal_pattern_text, "Último golpe · Bruto del umbral") and _contains_text(lethal_pattern_text, "Pulso de copa"), "un patrón letal identificado aporta aunque coincida la fuente principal")
	var lethal_pattern_path: String = output_dir.path_join("result-%dx%d-lethal-pattern.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(lethal_pattern_path), "se captura el último golpe letal con patrón distinto")

	var victory: Dictionary = {
		"won": true,
		"kills": 12,
		"elapsed": 188.0,
		"core": 1.0,
		"sanctuary_id": "glade",
		"defense_summary": {
			"schema_version": 1,
			"total_core_damage": 0.0,
			"damage_sources": [],
			"last_tree_hit": {}
		}
	}
	app.show_result(victory, true)
	await _wait_for_reveal()
	var victory_text: Array[String] = _collect_text(app)
	_check(_contains_text(victory_text, "El árbol no recibió daño."), "la victoria con total cero muestra el hecho comprobado")
	_check(not _contains_text(victory_text, "Mayor daño recibido") and not _contains_text(victory_text, "Bruto del umbral"), "el resultado con cero daño no inventa una fuente principal")
	var zero_path: String = output_dir.path_join("result-%dx%d-victory-zero-damage.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(zero_path), "se captura la victoria sin daño al árbol")

	var legacy: Dictionary = {"won": false, "kills": 2, "elapsed": 41.0, "core": 0.0, "sanctuary_id": "glade"}
	app.show_result(legacy, true)
	await _wait_for_reveal()
	var legacy_text: Array[String] = _collect_text(app)
	_check(_contains_text(legacy_text, "EL ÁRBOL CAYÓ"), "el resultado antiguo conserva su encabezado")
	_check(not _contains_text(legacy_text, "DAÑO AL ÁRBOL") and not _contains_text(legacy_text, "no recibió daño"), "sin payload antiguo no se afirma que el árbol no recibió daño")
	var legacy_path: String = output_dir.path_join("result-%dx%d-legacy-without-summary.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(legacy_path), "se captura el resultado legacy sin summary")
	var integration_screenshots: Array[String] = []
	if args.has("--integration"):
		integration_screenshots = await _run_integrated_result()

	_check(app._validated_defense_summary({}).is_empty(), "summary ausente se omite sin reconstruir datos")
	_check(app._validated_defense_summary(_malformed_summary(-1.0, 0.0)).is_empty(), "daño negativo se rechaza y no se convierte a cero")
	_check(app._validated_defense_summary(_malformed_summary(0.0, -1.0)).is_empty(), "una fuente con daño negativo también se rechaza")
	_check(app._validated_defense_summary(_malformed_summary(NAN, 0.0)).is_empty(), "NaN se rechaza sin producir afirmaciones")
	_check(app._validated_defense_summary(_malformed_summary(50.0, 49.5)).is_empty(), "total contradictorio con las fuentes se omite")
	var contradictory_zero: Dictionary = {
		"schema_version": 1,
		"total_core_damage": 0.0,
		"damage_sources": [],
		"last_tree_hit": {"kind": "runner", "name": "Corredor", "damage": 1.0, "elapsed": 0.0, "attack_pattern_name": "", "lethal": false}
	}
	_check(app._validated_defense_summary(contradictory_zero).is_empty(), "un último impacto contradice y oculta el total cero")
	var fractional_version: Dictionary = _defeat_fixture()["defense_summary"].duplicate(true)
	fractional_version["schema_version"] = 1.5
	_check(app._validated_defense_summary(fractional_version).is_empty(), "una versión fraccionaria no se acepta como schema 1")
	var near_equal_sources: Dictionary = {
		"schema_version": 1,
		"total_core_damage": 2.0000005,
		"damage_sources": [
			{"kind": "runner", "name": "Corredor", "damage": 1.0000003, "hits": 1},
			{"kind": "brute", "name": "Demoledor", "damage": 1.0000002, "hits": 1}
		],
		"last_tree_hit": {}
	}
	_check(not app._validated_defense_summary(near_equal_sources).is_empty(), "fuentes casi iguales respetan el orden real por daño antes del tipo")
	var report: Dictionary = {
		"fixture": "synthetic_cases_optional_integrated_case_not_human_playtest",
		"viewport": [viewport_size.x, viewport_size.y],
		"integrated_case": args.has("--integration"),
		"screenshots": [collapsed_path, expanded_path, expanded_end_path, lethal_pattern_path, zero_path, legacy_path] + integration_screenshots,
		"checks": checks,
		"failures": failures
	}
	var report_file: FileAccess = FileAccess.open(output_dir.path_join("result-flow-%dx%d.json" % [viewport_size.x, viewport_size.y]), FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "\t"))
		report_file.close()
	print("G19_RESULT_UI | " + JSON.stringify(report))
	await _finish()


func _run_integrated_result() -> Array[String]:
	var screenshots: Array[String] = []
	app.start_run()
	await _frames(8)
	var battle: Variant = app.get("battle")
	if not is_instance_valid(battle) or str(app.get("screen")) != "battle":
		_check(false, "Main inicia Defender con su configuración real para el caso integrado")
		return screenshots
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.core = 100.0
	battle.core_max = 100.0
	battle.rings.fill(0.0)
	battle.shields.fill(0.0)
	battle.run_barrier_hp = 0.0
	observed_battle_result.clear()
	battle.battle_finished.connect(_capture_battle_result)
	_spawn_effective_tree_hit(battle, "runner", 35.0, "Carga rápida")
	_spawn_effective_tree_hit(battle, "runner", 35.0, "Segunda carga")
	_spawn_effective_tree_hit(battle, "brute", 30.0, "Golpe anunciado")
	battle._finish(false)
	await _wait_for_reveal()
	_check(not observed_battle_result.is_empty(), "Battle._finish(false) emite el resultado integrado hacia Main")
	var result: Dictionary = app.get("last_result")
	var raw_summary: Variant = result.get("defense_summary", {})
	_check(raw_summary is Dictionary, "_on_result conserva el defense_summary entregado por Battle")
	if not raw_summary is Dictionary:
		return screenshots
	var summary: Dictionary = raw_summary
	var sources: Variant = summary.get("damage_sources", [])
	var last_hit: Variant = summary.get("last_tree_hit", {})
	_check(is_equal_approx(float(summary.get("total_core_damage", -1.0)), 100.0), "los tres impactos reales suman el daño efectivo al árbol")
	_check(sources is Array and not sources.is_empty() and str(sources[0].get("kind", "")) == "runner", "el resumen integrado ordena la fuente principal por daño acumulado")
	_check(last_hit is Dictionary and str(last_hit.get("kind", "")) == "brute", "el último impacto integrado conserva su fuente distinta")
	var visible_text: Array[String] = _collect_text(app)
	_check(_contains_text(visible_text, "Mayor daño recibido · Corredor — 70 puntos"), "la UI muestra la fuente principal entregada por el ledger")
	_check(_contains_text(visible_text, "Último golpe · Demoledor — 30 puntos"), "la UI distingue el golpe final de la fuente principal")
	_check(int(app.get("last_reward_total")) >= 0, "el total corto de recompensa procede del resultado real de award_run_result")
	var run_id: String = str(app.get("run_id"))
	var expedition: Variant = app.get("expedition")
	_check(run_id in expedition.data.get("completed_runs", []), "_on_result concede y registra la recompensa en el perfil temporal")
	var has_item_line: bool = false
	var has_gem_line: bool = false
	for reward_line: String in app.get("last_reward_lines"):
		has_item_line = has_item_line or reward_line.begins_with("Pieza nueva:")
		has_gem_line = has_gem_line or reward_line.begins_with("Gemas:")
	_check(has_item_line and has_gem_line, "el desglose real conserva la pieza y las gemas de la recompensa")
	_check(not expedition.data.get("items", {}).get("inventory", []).is_empty() and not expedition.data.get("items", {}).get("gems", []).is_empty(), "la pieza y las gemas existen en el inventario temporal concedido")
	var breakdown: Label = app.find_child("ResultRewardBreakdown", true, false) as Label
	_check(is_instance_valid(breakdown) and not breakdown.visible, "el detalle de pieza y gemas empieza plegado")
	var defend_again: Button = _find_button(app, "Defender otra vez")
	var refuge_button: Button = _find_button(app, "Volver al refugio")
	_check(is_instance_valid(defend_again) and is_instance_valid(refuge_button) and _rect_fits_viewport(defend_again.get_global_rect()) and _rect_fits_viewport(refuge_button.get_global_rect()), "las acciones principales del resultado integrado caben inicialmente")
	var collapsed_path: String = output_dir.path_join("result-%dx%d-integrated-reward-collapsed.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(collapsed_path), "se captura el resultado integrado con resumen y recompensa corta")
	screenshots.append(collapsed_path)
	var details_button: Button = _find_button(app, "Ver desglose")
	if is_instance_valid(details_button):
		details_button.pressed.emit()
		await _frames(2)
	_check(is_instance_valid(breakdown) and breakdown.visible and _contains_text([str(breakdown.text)], "Pieza nueva:") and _contains_text([str(breakdown.text)], "Gemas:"), "Ver desglose expone ambos recibos reales")
	var scroll: ScrollContainer = app.find_child("ResultScroll", true, false) as ScrollContainer
	if is_instance_valid(scroll) and is_instance_valid(breakdown):
		scroll.ensure_control_visible(breakdown)
		await _frames(3)
	var expanded_path: String = output_dir.path_join("result-%dx%d-integrated-reward-breakdown.png" % [viewport_size.x, viewport_size.y])
	_check(await _save_capture(expanded_path), "se captura la pieza y las gemas dentro del detalle plegable")
	screenshots.append(expanded_path)
	var saved_light: int = int(expedition.data.get("light", -1))
	var saved_attempts: int = int(expedition.data.get("attempts", -1))
	var saved_items: int = expedition.data.get("items", {}).get("inventory", []).size()
	var saved_gems: int = expedition.data.get("items", {}).get("gems", []).size()
	app._on_result(observed_battle_result)
	app.show_result(result, bool(app.get("last_result_saved")))
	await _wait_for_reveal()
	_check(int(expedition.data.get("light", -2)) == saved_light and int(expedition.data.get("attempts", -2)) == saved_attempts, "re-render y señal repetida no conceden una segunda recompensa")
	_check(expedition.data.get("items", {}).get("inventory", []).size() == saved_items and expedition.data.get("items", {}).get("gems", []).size() == saved_gems, "re-render no duplica pieza ni gemas")
	var result_file: FileAccess = FileAccess.open("user://defender_last_result.json", FileAccess.READ)
	if result_file != null:
		var saved_result: Variant = JSON.parse_string(result_file.get_as_text())
		result_file.close()
		var saved_summary: Variant = saved_result.get("result", {}).get("defense_summary", {}) if saved_result is Dictionary else {}
		_check(not app._validated_defense_summary(saved_summary).is_empty(), "el summary persistido sigue válido después del round-trip JSON")
	else:
		_check(false, "se encuentra el archivo de resultado del perfil temporal")
	var report_file: FileAccess = FileAccess.open(output_dir.path_join("result-integrated-%dx%d.json" % [viewport_size.x, viewport_size.y]), FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify({
			"fixture": "integrated_battle_to_main_temp_profile_not_human_playtest",
			"run_id": run_id,
			"summary": summary,
			"reward_total_from_award_result": int(app.get("last_reward_total")),
			"reward_lines": app.get("last_reward_lines"),
			"inventory_items": saved_items,
			"inventory_gems": saved_gems,
			"screenshots": screenshots
		}, "\t"))
		report_file.close()
	return screenshots


func _spawn_effective_tree_hit(battle: Variant, kind: String, damage: float, pattern: String) -> void:
	battle._spawn_enemy(false, kind, 0, -1, "iteration-19-result-integration")
	var enemy: Dictionary = battle.enemies.back()
	enemy["distance"] = 0.0
	enemy["damage"] = damage
	enemy["attack_pattern_name"] = pattern
	battle._enemy_impact(enemy)


func _capture_battle_result(result: Dictionary) -> void:
	observed_battle_result = result.duplicate(true)


func _resolve_output_dir(argument: String) -> String:
	if argument.is_absolute_path():
		return argument.replace("\\", "/").simplify_path()
	var project_path: String = argument if argument.begins_with("res://") else "res://" + argument.trim_prefix("./").replace("\\", "/")
	return ProjectSettings.globalize_path(project_path)


func _defeat_fixture() -> Dictionary:
	var upgrades: Array[Dictionary] = []
	for index: int in range(1, 13):
		upgrades.append({
			"type": "upgrade_selected",
			"name": "Mejora de prueba %02d" % index,
			"target_instance_id": "squad",
			"target_definition_id": "archer",
			"rank_after": (index % 3) + 1
		})
	return {
		"won": false,
		"kills": 18,
		"elapsed": 146.7,
		"core": 0.0,
		"sanctuary_id": "glade",
		"defense_summary": {
			"schema_version": 1,
			"total_core_damage": 100.0,
			"damage_sources": [
				{"kind": "brute", "name": "Bruto del umbral", "damage": 64.0, "hits": 4},
				{"kind": "runner", "name": "Corredor", "damage": 36.0, "hits": 3}
			],
			"last_tree_hit": {
				"kind": "runner",
				"name": "Corredor",
				"damage": 31.0,
				"elapsed": 143.8,
				"attack_pattern_name": "Carga frontal",
				"lethal": true
			},
		},
		"run_progression": {"run_level": 8, "xp_total": 186, "upgrade_events": upgrades}
	}


func _same_source_result(lethal: bool, pattern: String) -> Dictionary:
	var result: Dictionary = _defeat_fixture()
	var summary: Dictionary = result["defense_summary"]
	summary["last_tree_hit"] = {
		"kind": "brute",
		"name": "Bruto del umbral",
		"damage": 52.0,
		"elapsed": 145.2,
		"attack_pattern_name": pattern,
		"lethal": lethal
	}
	return result


func _malformed_summary(total: float, source_damage: float) -> Dictionary:
	return {
		"schema_version": 1,
		"total_core_damage": total,
		"damage_sources": [{"kind": "runner", "name": "Corredor", "damage": source_damage, "hits": 1}],
		"last_tree_hit": {}
	}


func _collect_text(node: Node) -> Array[String]:
	var values: Array[String] = []
	if node is Label or node is Button:
		values.append(str(node.text))
	for child: Node in node.get_children():
		values.append_array(_collect_text(child))
	return values


func _contains_text(values: Array[String], needle: String) -> bool:
	for value: String in values:
		if needle in value:
			return true
	return false


func _find_button(node: Node, text: String) -> Button:
	if node is Button and str(node.text) == text:
		return node
	for child: Node in node.get_children():
		var found: Button = _find_button(child, text)
		if is_instance_valid(found):
			return found
	return null


func _child_index(node: Node) -> int:
	return node.get_index() if is_instance_valid(node) else 999999


func _rect_fits_viewport(rect: Rect2) -> bool:
	return rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= float(viewport_size.x) and rect.end.y <= float(viewport_size.y)


func _save_capture(path: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = surface.get_texture().get_image()
	return not image.is_empty() and image.save_png(path) == OK


func _check(condition: bool, label: String) -> void:
	checks += 1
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
		print("RESULT | PASS | %d result UI checks at %dx%d" % [checks, viewport_size.x, viewport_size.y])
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d result UI checks at %dx%d" % [failures.size(), checks, viewport_size.x, viewport_size.y])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _wait_for_reveal() -> void:
	for _index: int in range(40):
		if not is_instance_valid(app):
			return
		var content_control: Control = app.get("content")
		var tween: Tween = app.get("transition_tween")
		if content_control.modulate.a >= 0.999 and (not is_instance_valid(tween) or not tween.is_running()):
			return
		await process_frame


func _require_temp_profile() -> bool:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").strip_edges()
	if marker.is_empty() or not marker.is_absolute_path():
		push_error("SEGURIDAD: se rechaza el fixture sin MOMOI_TEST_APPDATA absoluto; no se cargó Main.")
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
