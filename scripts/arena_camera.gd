extends Control
## Perfiles cuyo ataque principal es el círculo del árbol (K1 iteración 29).
const TREE_CONTROL_PROFILE_IDS: Array[String] = ["tree_command_20", "combat_29"]
## Cámara de presentación. Las posiciones del combate permanecen en su mundo.
const CENTER := Vector2(450, 350)
const PORTRAIT_CRITICAL_EXTENT := 720.0
const GUARDIAN_SELECT_RADIUS := 34.0
const GESTURE_THRESHOLD := 13.0
signal guardian_selected(instance_id: String)
var world: Node2D
var interactive: bool = true
var pan := Vector2.ZERO
var zoom_ratio: float = 1.0
var pressed: bool = false
var dragged: bool = false
var press_point := Vector2.ZERO
var last_point := Vector2.ZERO
var pending_guardian_id := ""

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	resized.connect(fit_world)

func bind_world(value: Node2D, allow_attack: bool = true) -> void:
	world = value
	interactive = allow_attack
	fit_world.call_deferred()

func fit_world() -> void:
	if not is_instance_valid(world) or size.x < 1 or size.y < 1:
		return
	if _manual_tree_control_enabled():
		pan = Vector2.ZERO
	var portrait_view: bool = size.x < 700 and size.y > size.x
	var visual_node: Variant = world.get("visual")
	if _manual_tree_control_enabled():
		if portrait_view and str(world.get("combat_profile_id")) in TREE_CONTROL_PROFILE_IDS:
			# El límite de 720 unidades incluye el spawn radial y margen para el radio enemigo.
			zoom_ratio = minf(size.x / PORTRAIT_CRITICAL_EXTENT, size.y / PORTRAIT_CRITICAL_EXTENT)
		else:
			# En horizontal se mantienen las cuatro entradas completas.
			zoom_ratio = minf(size.x / 900.0, size.y / 760.0)
	else:
		zoom_ratio = maxf(size.x / (680.0 if portrait_view else 1100.0), size.y / (1600.0 if portrait_view else 760.0))
	if not _manual_tree_control_enabled() and is_instance_valid(visual_node) and bool(visual_node.get("painted_art")):
		# Cover the viewport with the same world proportions; portrait crops and pans.
		zoom_ratio = maxf(zoom_ratio, size.y / 1000.0)
	zoom_ratio = maxf(0.35, zoom_ratio)
	if is_instance_valid(visual_node) and bool(visual_node.get("painted_art")):
		var painted_texture: Texture2D = visual_node.get("terrain_texture")
		if painted_texture != null:
			var map_extent: Vector2 = painted_texture.get_size() * (1600.0 / painted_texture.get_width())
			var available: Vector2 = (map_extent - size / zoom_ratio) * 0.5
			pan.x = clampf(pan.x, -maxf(0, available.x), maxf(0, available.x))
			pan.y = clampf(pan.y, -maxf(0, available.y), maxf(0, available.y))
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
	if interactive and not _manual_tree_control_enabled():
		var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if direction.length_squared() > 0:
			pan += direction.normalized() * 200.0 * delta
			_limit_pan()
			fit_world()
	queue_redraw()

func _limit_pan() -> void:
	if _manual_tree_control_enabled():
		pan = Vector2.ZERO
		return
	pan.x = clampf(pan.x, -165, 165)
	pan.y = clampf(pan.y, -120, 120)

func _manual_tree_control_enabled() -> bool:
	return is_instance_valid(world) and bool(world.get("manual_tree_control"))

func _set_manual_aim_from_view(view_position: Vector2, firing: bool) -> void:
	if not _manual_tree_control_enabled() or not world.has_method("set_manual_aim"):
		return
	# El punto de entrada está en coordenadas locales del viewport; convertirlo una vez
	# al espacio del mundo conserva el foco al cambiar zoom o tamaño de ventana.
	var canvas_point: Vector2 = get_global_transform() * view_position
	var world_point: Vector2 = world.to_local(canvas_point)
	world.set_manual_aim(world_point, firing)


func _guardian_at_view_position(view_position: Vector2) -> String:
	if not is_instance_valid(world) or not world.has_method("_slot_position"):
		return ""
	var roster: Variant = world.get("roster_instances")
	if not roster is Array:
		return ""
	var world_point: Vector2 = world.to_local(get_global_transform() * view_position)
	var selected_id := ""
	var nearest_distance: float = GUARDIAN_SELECT_RADIUS
	for slot: int in range(roster.size()):
		if not roster[slot] is Dictionary:
			continue
		var instance_id: String = str(roster[slot].get("roster_instance_id", ""))
		if instance_id.is_empty():
			continue
		var anchor_value: Variant = world.call("_slot_position", slot)
		if not anchor_value is Vector2:
			continue
		var distance: float = world_point.distance_to(anchor_value)
		if distance <= nearest_distance:
			nearest_distance = distance
			selected_id = instance_id
	return selected_id

func _notification(what: int) -> void:
	# Android/iOS informan pausa de aplicación; escritorio puede informar además
	# pérdida de foco de ventana. Ambos casos comparten la misma limpieza.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		cancel_active_pointer()


func cancel_active_pointer() -> void:
	# No deja un botón virtual ni un disparo "sostenido" que se reanude solo al
	# volver: el siguiente gesto debe empezar con una pulsación nueva.
	if _manual_tree_control_enabled() and world.has_method("set_manual_aim"):
		world.set_manual_aim(world.get("manual_aim_world_position"), false)
	pressed = false
	dragged = false
	pending_guardian_id = ""
	last_point = Vector2.ZERO

func _gui_input(event: InputEvent) -> void:
	# Godot emula ratón desde el toque: procesar un solo flujo evita doble ataque.
	if _manual_tree_control_enabled():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed = true
				dragged = false
				press_point = event.position
				last_point = event.position
				pending_guardian_id = _guardian_at_view_position(event.position)
				if pending_guardian_id.is_empty():
					_set_manual_aim_from_view(event.position, true)
			else:
				# Un mouse-up sin pulsación previa (por ejemplo, tras perder el
				# foco a mitad de gesto) no debe reanudar el disparo ni apuntar.
				if not pressed:
					pending_guardian_id = ""
					dragged = false
					return
				pressed = false
				if not pending_guardian_id.is_empty() and event.position.distance_to(press_point) <= GESTURE_THRESHOLD:
					# Selecting a model changes only the power recipient; it preserves the tree aim.
					guardian_selected.emit(pending_guardian_id)
				else:
					# An arena tap sets a lasting tree aim; the basic keeps its own cadence.
					_set_manual_aim_from_view(event.position, true)
				pending_guardian_id = ""
			accept_event()
		elif event is InputEventMouseMotion:
			if pressed:
				if not dragged and event.position.distance_to(press_point) > GESTURE_THRESHOLD:
					dragged = true
					pending_guardian_id = ""
				if dragged:
					_set_manual_aim_from_view(event.position, true)
			else:
				_set_manual_aim_from_view(event.position, bool(world.get("manual_firing")))
			last_point = event.position
			accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed = true
			dragged = false
			press_point = event.position
			last_point = event.position
		else:
			# The tree emergency has a dedicated button; a map tap must never waste a rare charge.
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
	# El combate manual ya representa cada enemigo y su frente dentro del campo.
	# Los marcadores cardinales de fuera de cuadro se reservan al modo heredado.
	if _manual_tree_control_enabled():
		_draw_mobile_terrain_backdrop()
		_draw_arena_frame()
		return
	var counts: Array[int] = [0, 0, 0, 0]
	var vertical: bool = size.x < 700 and size.y > size.x
	var compact_run: bool = bool(world.get("run_progression_enabled"))
	var side_dock: bool = size.x < 1000 and not vertical and not compact_run
	var bottom_reserve: float = (154.0 if vertical else 98.0) if compact_run else (194.0 if vertical else (45.0 if side_dock else 126.0))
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


func _draw_arena_frame() -> void:
	# El sombreado fino funde el recorte de fondo sin tapar los frentes del mundo.
	var band: float = minf(size.y * 0.24, 150.0)
	if band <= 1.0:
		return
	var steps: int = 10
	var slice: float = band / float(steps) + 1.0
	for index: int in range(steps):
		var t: float = float(index) / float(steps)
		var alpha: float = 0.28 * (1.0 - t)
		draw_rect(Rect2(0.0, t * band, size.x, slice), Color(0.05, 0.10, 0.08, alpha))
		draw_rect(Rect2(0.0, size.y - (t + 1.0 / float(steps)) * band, size.x, slice), Color(0.05, 0.10, 0.08, alpha))


func _draw_mobile_terrain_backdrop() -> void:
	if not (str(world.get("combat_profile_id")) in TREE_CONTROL_PROFILE_IDS) or not (size.x < 700 and size.y > size.x):
		return
	var visual_node: Variant = world.get("visual")
	if not is_instance_valid(visual_node):
		return
	var texture: Texture2D = visual_node.get("terrain_texture")
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
		return
	var texture_size: Vector2 = texture.get_size()
	var viewport_aspect: float = size.x / maxf(1.0, size.y)
	var source: Rect2 = Rect2(Vector2.ZERO, texture_size)
	if texture_size.x / texture_size.y > viewport_aspect:
		source.size.x = texture_size.y * viewport_aspect
		source.position.x = (texture_size.x - source.size.x) * 0.5
	else:
		source.size.y = texture_size.x / viewport_aspect
		source.position.y = (texture_size.y - source.size.y) * 0.5
	var destination: Rect2 = Rect2(Vector2.ZERO, size)
	draw_texture_rect_region(texture, destination, source)
	draw_rect(destination, Color(0.04, 0.08, 0.06, 0.32))
