extends SceneTree
## Verifica el enrutamiento del viewport, no llama handlers GUI directamente.
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var marker: String = OS.get_environment("MOMOI_TEST_APPDATA").replace("\\", "/").to_lower().trim_suffix("/")
	if marker.is_empty() or not OS.get_user_data_dir().replace("\\", "/").to_lower().begins_with(marker + "/"):
		quit(2)
		return
	root.size = Vector2i(393, 844)
	DisplayServer.window_set_size(Vector2i(393, 844))
	var app: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _frames(12)
	app.audio.set_muted(true)
	app.start_run()
	await _frames(20)
	var hud: Variant = app.run_hud
	var chips: Array = hud.get("_portrait_chips")
	var roster: Array = app.battle.roster_instances
	var target_id: String = str(roster[1]["roster_instance_id"])
	var point: Vector2 = chips[1].get_global_rect().get_center()
	print("INPUT_CASE | start=", hud.get_selected_instance_id(), " target=", target_id, " viewport_point=", point)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(3)
	if str(hud.get_selected_instance_id()) != target_id:
		failures.append("el tap real por viewport no seleccionó el segundo retrato")
	var first_id: String = str(roster[0]["roster_instance_id"])
	point = chips[0].get_global_rect().get_center()
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(3)
	if str(hud.get_selected_instance_id()) != first_id:
		failures.append("el toque por viewport no seleccionó el primer retrato")
	point = chips[0].get_global_rect().get_center()
	var start := InputEventScreenTouch.new()
	start.index = 0
	start.position = point
	start.pressed = true
	Input.parse_input_event(start)
	await _frames(2)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = point + Vector2(-40, 0)
	drag.relative = Vector2(-40, 0)
	Input.parse_input_event(drag)
	await _frames(2)
	if str(hud.get_selected_instance_id()) != first_id:
		failures.append("el swipe cambió de héroe antes de soltar")
	var end := InputEventScreenTouch.new()
	end.index = 0
	end.position = drag.position
	end.pressed = false
	Input.parse_input_event(end)
	await _frames(3)
	if str(hud.get_selected_instance_id()) != target_id:
		failures.append("el swipe por viewport no cambió al segundo retrato")
	if bool(app.battle.manual_firing):
		failures.append("seleccionar desde el HUD activó disparo del árbol")
	print("RESULT | ", "PASS" if failures.is_empty() else "FAIL", " | real viewport portrait input")
	for failure: String in failures:
		print(failure)
	app.queue_free()
	await _frames(3)
	quit(0 if failures.is_empty() else 1)

func _frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame
