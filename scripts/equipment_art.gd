extends Control
## Emblema vectorial provisional que traduce tipo de arma y cadencia del equipo.

const OUTLINE: Color = Color("493923")
const METAL: Color = Color("b88943")
const LIGHT_GEAR: Color = Color("4e7b69")
const FOCUS_GEAR: Color = Color("995b43")
const BACKING: Color = Color("d3c28f")
const PAPER: Color = Color("f2e8cb")

var hero_id: String = "archer":
	set(value):
		hero_id = value if value in ["archer", "mage", "sentinel"] else "archer"
		queue_redraw()

var gear_id: String = "balanced":
	set(value):
		gear_id = value if value in ["balanced", "swift", "focus"] else "balanced"
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(118, 142)
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var diameter: float = minf(size.x, size.y) * 0.86
	var center: Vector2 = size * 0.5
	draw_circle(center + Vector2(0.0, 2.0), diameter * 0.47, Color(0.12, 0.11, 0.07, 0.18))
	draw_circle(center, diameter * 0.47, BACKING)
	draw_arc(center, diameter * 0.47, 0.0, TAU, 48, METAL, 2.0, true)

	match hero_id:
		"mage":
			_draw_staff(center, diameter)
		"sentinel":
			var blade_base: Vector2 = center + Vector2(diameter * 0.20, diameter * 0.26)
			var blade_tip: Vector2 = center + Vector2(diameter * 0.34, -diameter * 0.39)
			draw_line(blade_base, blade_tip, OUTLINE, diameter * 0.13, true)
			draw_line(blade_base, blade_tip, Color("d6dfd2"), diameter * (0.09 if gear_id == "focus" else 0.055), true)
			var crossguard: Vector2 = blade_base.lerp(blade_tip, 0.22)
			draw_line(crossguard + Vector2(-diameter * 0.12, 0), crossguard + Vector2(diameter * 0.12, 0), METAL, 3, true)
			_draw_shield(center - Vector2(diameter * 0.09, 0), diameter * 0.85)
		_:
			_draw_bow(center, diameter)
	_draw_gear_mark(center, diameter)


func _draw_bow(center: Vector2, diameter: float) -> void:
	var radius: float = diameter * 0.31
	var bow_center: Vector2 = center + Vector2(6.0, 0.0)
	draw_arc(bow_center, radius, deg_to_rad(-72.0), deg_to_rad(72.0), 24, OUTLINE, 8.0, true)
	draw_arc(bow_center, radius, deg_to_rad(-72.0), deg_to_rad(72.0), 24, METAL, 3.2, true)
	var top: Vector2 = bow_center + Vector2(cos(deg_to_rad(-72.0)), sin(deg_to_rad(-72.0))) * radius
	var bottom: Vector2 = bow_center + Vector2(cos(deg_to_rad(72.0)), sin(deg_to_rad(72.0))) * radius
	draw_line(top, bottom, PAPER, 2.0, true)
	draw_line(center + Vector2(-diameter * 0.3, 0.0), center + Vector2(diameter * 0.27, 0.0), OUTLINE, 4.0, true)
	draw_line(center + Vector2(diameter * 0.27, 0.0), center + Vector2(diameter * 0.17, -diameter * 0.07), OUTLINE, 3.0, true)
	draw_line(center + Vector2(diameter * 0.27, 0.0), center + Vector2(diameter * 0.17, diameter * 0.07), OUTLINE, 3.0, true)


func _draw_staff(center: Vector2, diameter: float) -> void:
	var start: Vector2 = center + Vector2(-diameter * 0.24, diameter * 0.34)
	var finish: Vector2 = center + Vector2(diameter * 0.2, -diameter * 0.3)
	draw_line(start + Vector2(2.0, 2.0), finish + Vector2(2.0, 2.0), Color(0.12, 0.11, 0.07, 0.25), 11.0, true)
	draw_line(start, finish, OUTLINE, 9.0, true)
	draw_line(start, finish, METAL, 3.5, true)
	var gem: Vector2 = finish + Vector2(diameter * 0.035, -diameter * 0.055)
	draw_circle(gem, diameter * 0.105, OUTLINE)
	draw_circle(gem, diameter * 0.073, Color("8d6fc1"))
	draw_circle(gem + Vector2(-2.0, -2.0), diameter * 0.027, PAPER)
	draw_arc(gem, diameter * 0.14, deg_to_rad(205.0), deg_to_rad(330.0), 12, METAL, 3.0, true)


func _draw_shield(center: Vector2, diameter: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -diameter * 0.35),
		center + Vector2(diameter * 0.27, -diameter * 0.25),
		center + Vector2(diameter * 0.23, diameter * 0.1),
		center + Vector2(0.0, diameter * 0.36),
		center + Vector2(-diameter * 0.23, diameter * 0.1),
		center + Vector2(-diameter * 0.27, -diameter * 0.25)
	])
	draw_colored_polygon(points, OUTLINE)
	var inset: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		inset.append(center + (point - center) * 0.82)
	draw_colored_polygon(inset, Color("aab58a"))
	var stripe: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -diameter * 0.23),
		center + Vector2(diameter * 0.11, -diameter * 0.16),
		center + Vector2(0.0, diameter * 0.25),
		center + Vector2(-diameter * 0.11, -diameter * 0.16),
		center + Vector2(0.0, -diameter * 0.23)
	])
	draw_polyline(stripe, METAL, 3.0, true)
	draw_circle(center, diameter * 0.045, PAPER)


func _draw_gear_mark(center: Vector2, diameter: float) -> void:
	var accent: Color = METAL
	match gear_id:
		"swift":
			accent = LIGHT_GEAR
			for trail: int in range(2):
				var y: float = center.y + (float(trail) - 0.5) * diameter * 0.12
				draw_line(Vector2(center.x - diameter * 0.38, y), Vector2(center.x - diameter * 0.2, y), accent, 3.0, true)
		"focus":
			accent = FOCUS_GEAR
			draw_circle(center + Vector2(diameter * 0.31, diameter * 0.28), diameter * 0.105, PAPER)
			draw_circle(center + Vector2(diameter * 0.31, diameter * 0.28), diameter * 0.072, accent)
		_:
			draw_circle(center + Vector2(-diameter * 0.31, diameter * 0.28), diameter * 0.062, accent)

