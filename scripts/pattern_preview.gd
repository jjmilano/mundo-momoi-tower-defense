class_name PatternPreview
extends Control
## Demostración del patrón de ataque con el alcance y la forma reales de la
## definición. No aplica daño ni decide objetivos; sólo ayuda a leer el rol.

var unit_id: String = "archer"
var attack_kind: String = "ranged"
var attack_range: float = 270.0
var splash_radius: float = 0.0
var tint: Color = Color("83e4c8")
var reduced_motion: bool = false
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 96)
	resized.connect(queue_redraw)


func configure(definition: Dictionary, id: String = "") -> void:
	unit_id = id if not id.is_empty() else str(definition.get("_unit_id", "archer"))
	attack_kind = str(definition.get("attack_kind", "ranged"))
	attack_range = maxf(1.0, float(definition.get("range", 270.0)))
	splash_radius = maxf(0.0, float(definition.get("splash", 0.0)))
	tint = Color(str(definition.get("color", "83e4c8")))
	queue_redraw()


func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	_clock = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if reduced_motion:
		return
	_clock = fmod(_clock + delta, 4.0)
	queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	var origin := Vector2(22.0, size.y * 0.58)
	var available: float = maxf(20.0, size.x - 44.0)
	var scale: float = available / maxf(1.0, attack_range)
	var reach: float = attack_range * scale
	draw_circle(origin, 5.0, Color(tint, 0.9), true, -1, true)
	draw_arc(origin, reach, -0.9, 0.9, 48, Color(tint, 0.35), 1.5, true)
	draw_line(origin, origin + Vector2(reach, 0), Color(tint, 0.18), 1.0, true)
	var phase: float = 0.5 if reduced_motion else 0.5 + 0.5 * sin(_clock * PI)
	match attack_kind:
		"melee":
			var half_angle: float = minf(PI * 0.48, 0.62 + atan2(splash_radius, attack_range))
			var wedge := PackedVector2Array([origin])
			for index: int in range(25):
				var angle: float = -half_angle + (half_angle * 2.0) * float(index) / 24.0
				wedge.append(origin + Vector2.from_angle(angle) * reach)
			draw_colored_polygon(wedge, Color(tint, 0.14))
			draw_arc(origin, reach, -half_angle, half_angle, 32, Color(tint, 0.8), 2.0, true)
			var sweep: float = -half_angle + (half_angle * 2.0) * phase
			draw_line(origin, origin + Vector2.from_angle(sweep) * reach, Color(tint, 0.95), 2.0, true)
		"mage":
			var impact: Vector2 = origin + Vector2(reach * 0.72, 0)
			draw_circle(impact, splash_radius * scale, Color(tint, 0.12), true, -1, true)
			draw_arc(impact, splash_radius * scale, 0, TAU, 36, Color(tint, 0.8), 1.8, true)
			var orb: Vector2 = origin.lerp(impact, phase)
			draw_circle(orb, 4.0, Color(tint, 0.95), true, -1, true)
		_:
			var impact: Vector2 = origin + Vector2(reach, 0)
			draw_line(origin + Vector2(0, -7), impact + Vector2(0, -7), Color(tint, 0.2), 1.0, true)
			draw_line(origin + Vector2(0, 7), impact + Vector2(0, 7), Color(tint, 0.2), 1.0, true)
			var shot: Vector2 = origin.lerp(impact, phase)
			draw_line(shot, shot - Vector2(10, 0), Color(tint, 0.95), 2.0, true)
			draw_circle(impact, 4.0, Color(tint, 0.75), true, -1, true)
