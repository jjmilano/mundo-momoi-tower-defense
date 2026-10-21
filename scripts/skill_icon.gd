extends Control
## Original, functional power glyphs. Cooldown and input stay in the HUD.
var kind: String = "volley":
	set(value):
		kind = value
		queue_redraw()
var tint: Color = Color("f0d8a0"):
	set(value):
		tint = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _line(points: Array) -> void:
	draw_polyline(PackedVector2Array(points), tint, 2.2, true)

func _arrow(start: Vector2, end: Vector2) -> void:
	draw_line(start, end, tint, 2.2, true)
	var backward := (start - end).normalized()
	_line([end + backward.rotated(0.6) * 7, end, end + backward.rotated(-0.6) * 7])

func _draw() -> void:
	var ratio := minf(size.x, size.y) / 40.0
	if ratio <= 0:
		return
	draw_set_transform((size - Vector2.ONE * ratio * 40) * 0.5, 0, Vector2.ONE * ratio)
	match kind:
		"volley":
			_arrow(Vector2(6, 33), Vector2(14, 12))
			_arrow(Vector2(19, 33), Vector2(22, 6))
			_arrow(Vector2(30, 33), Vector2(34, 13))
		"piercing":
			draw_arc(Vector2(19, 22), 11, -PI * 0.8, PI * 0.5, 24, Color(tint, 0.45), 1.6, true)
			_arrow(Vector2(7, 34), Vector2(33, 6))
			_line([Vector2(22, 4), Vector2(22, 10), Vector2(16, 10)])
		"roots":
			_line([Vector2(20, 6), Vector2(20, 20), Vector2(12, 27), Vector2(9, 36)])
			_line([Vector2(20, 19), Vector2(29, 27), Vector2(32, 35)])
			_line([Vector2(20, 20), Vector2(20, 36)])
			_line([Vector2(14, 25), Vector2(6, 24), Vector2(4, 17)])
			_line([Vector2(26, 25), Vector2(34, 22), Vector2(35, 15)])
		"burst":
			var star := PackedVector2Array()
			for i in range(16):
				star.append(Vector2(20, 20) + Vector2.from_angle(i * TAU / 16 - PI / 2) * (17.0 if i % 2 == 0 else 7.0))
			draw_colored_polygon(star, Color(tint, 0.18))
			star.append(star[0])
			draw_polyline(star, tint, 1.8, true)
			draw_circle(Vector2(20, 20), 3, tint, true, -1, true)
		"ward":
			_line([Vector2(20, 4), Vector2(34, 10), Vector2(32, 26), Vector2(20, 36), Vector2(8, 26), Vector2(6, 10), Vector2(20, 4)])
			_line([Vector2(20, 11), Vector2(20, 29)])
			_line([Vector2(12, 19), Vector2(28, 19)])
		"mend":
			_line([Vector2(7, 33), Vector2(20, 20), Vector2(30, 8)])
			_line([Vector2(16, 23), Vector2(10, 13), Vector2(5, 11), Vector2(6, 22), Vector2(16, 23)])
			_line([Vector2(20, 20), Vector2(21, 9), Vector2(33, 4), Vector2(32, 16), Vector2(20, 20)])
			_line([Vector2(25, 29), Vector2(35, 29)])
			_line([Vector2(30, 24), Vector2(30, 34)])
	draw_set_transform(Vector2.ZERO)
