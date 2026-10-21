extends Control
## Cámara de presentación. Las posiciones del combate permanecen en su mundo.
const CENTER := Vector2(450, 350)
var world: Node2D
var interactive: bool = true
var pan := Vector2.ZERO
var zoom_ratio: float = 1.0
var pressed: bool = false
var dragged: bool = false
var press_point := Vector2.ZERO
var last_point := Vector2.ZERO

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS if interactive else Control.CURSOR_DRAG
	resized.connect(fit_world)

func bind_world(value: Node2D, allow_attack: bool = true) -> void:
	world = value
	interactive = allow_attack
	fit_world.call_deferred()

func fit_world() -> void:
	if not is_instance_valid(world) or size.x < 1 or size.y < 1:
		return
	var portrait_view: bool = size.x < 700 and size.y > size.x
	zoom_ratio = maxf(size.x / (680.0 if portrait_view else 1100.0), size.y / (1600.0 if portrait_view else 760.0))
	zoom_ratio = maxf(0.35, zoom_ratio)
	world.scale = Vector2.ONE * zoom_ratio
	world.position = size * 0.5 - (CENTER + pan) * zoom_ratio
	if is_instance_valid(world.get("visual")):
		world.visual.field_size = size / zoom_ratio + Vector2(450, 450)
		world.visual.queue_redraw()
	queue_redraw()

func center_view() -> void:
	pan = Vector2.ZERO
	fit_world()

func _process(delta: float) -> void:
	if not is_instance_valid(world):
		return
	if interactive:
		var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if direction.length_squared() > 0:
			pan += direction.normalized() * 200.0 * delta
			_limit_pan()
			fit_world()
	queue_redraw()

func _limit_pan() -> void:
	pan.x = clampf(pan.x, -165, 165)
	pan.y = clampf(pan.y, -120, 120)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pressed = false
		dragged = false

func _gui_input(event: InputEvent) -> void:
	# Godot emula ratón desde el toque: procesar un solo flujo evita doble ataque.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed = true
			dragged = false
			press_point = event.position
			last_point = event.position
		else:
			if pressed and not dragged and interactive and is_instance_valid(world) and world.has_method("tree_attack_at"):
				var world_point: Vector2 = world.get_global_transform().affine_inverse() * get_global_transform() * event.position
				world.tree_attack_at(world_point)
			pressed = false
		accept_event()
	elif event is InputEventMouseMotion and pressed:
		if event.position.distance_to(press_point) > 12.0:
			dragged = true
		if dragged:
			pan -= (event.position - last_point) / zoom_ratio
			_limit_pan()
			fit_world()
		last_point = event.position
		accept_event()

func _draw() -> void:
	if not interactive or not is_instance_valid(world):
		return
	var counts: Array[int] = [0, 0, 0, 0]
	var vertical: bool = size.x < 700 and size.y > size.x
	var side_dock: bool = size.x < 1000 and not vertical
	var bottom_reserve: float = 194.0 if vertical else (45.0 if side_dock else 126.0)
	var right_edge: float = size.x - (254.0 if side_dock else 30.0)
	var visible_field := Rect2(Vector2(12, 90), Vector2(right_edge - 12, maxf(20, size.y - bottom_reserve - 90)))
	for enemy: Dictionary in world.enemies:
		if float(enemy["hp"]) <= 0:
			continue
		var point: Vector2 = world._enemy_position(enemy) * zoom_ratio + world.position
		if not visible_field.has_point(point):
			counts[int(enemy["sector"]) ] += 1
	for side: int in range(4):
		if counts[side] == 0:
			continue
		var position_at_edge: Vector2 = [Vector2(right_edge / 2, 96), Vector2(right_edge, (90 + size.y - bottom_reserve) / 2), Vector2(right_edge / 2, size.y - bottom_reserve), Vector2(30, (90 + size.y - bottom_reserve) / 2)][side]
		draw_circle(position_at_edge, 18, Color("342a20"))
		draw_arc(position_at_edge, 18, 0, TAU, 24, Color("e5bb73"), 2, true)
		var direction: Vector2 = Vector2.from_angle(side * PI / 2 - PI / 2)
		var tip: Vector2 = position_at_edge + direction * 28
		draw_colored_polygon(PackedVector2Array([tip, tip - direction * 7 + direction.orthogonal() * 5, tip - direction * 7 - direction.orthogonal() * 5]), Color("e5bb73"))
		draw_string(ThemeDB.fallback_font, position_at_edge + Vector2(-5, 6), str(counts[side]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("fff0cb"))
