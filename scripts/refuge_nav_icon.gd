extends Control
## Glifos propios de navegación: siluetas distintas de los poderes de combate.
var kind: String = "tree":
	set(value):
		kind = value
		queue_redraw()
var tint: Color = Color("d7b663"):
	set(value):
		tint = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _path(points: Array) -> void:
	draw_polyline(PackedVector2Array(points), tint, 2.0, true)

func _draw() -> void:
	var scale_factor: float = minf(size.x, size.y) / 40.0
	if scale_factor <= 0.0:
		return
	draw_set_transform((size - Vector2.ONE * 40.0 * scale_factor) * 0.5, 0.0, Vector2.ONE * scale_factor)
	match kind:
		"tree":
			_path([Vector2(15, 35), Vector2(18, 25), Vector2(18, 16), Vector2(22, 16), Vector2(22, 25), Vector2(26, 35)])
			for crown: Vector2 in [Vector2(13, 17), Vector2(20, 10), Vector2(27, 17)]:
				draw_circle(crown, 7.0, Color(tint, 0.22), true, -1, true)
				draw_arc(crown, 7.0, 0.0, TAU, 24, tint, 1.8, true)
		"team":
			for head: Vector2 in [Vector2(10, 14), Vector2(30, 14)]:
				draw_circle(head, 4.0, tint, false, 1.8, true)
				draw_arc(head + Vector2(0, 13), 6.0, PI, TAU, 16, tint, 1.8, true)
			draw_circle(Vector2(20, 10), 5.0, tint, false, 2.0, true)
			_path([Vector2(12, 33), Vector2(13, 24), Vector2(20, 20), Vector2(27, 24), Vector2(28, 33), Vector2(12, 33)])
		"armory":
			_path([Vector2(9, 32), Vector2(30, 7), Vector2(34, 5), Vector2(33, 11), Vector2(13, 35)])
			_path([Vector2(7, 24), Vector2(19, 34)])
			_path([Vector2(25, 19), Vector2(34, 22), Vector2(33, 31), Vector2(27, 36), Vector2(22, 32), Vector2(21, 24), Vector2(25, 19)])
		"collection":
			_path([Vector2(20, 10), Vector2(12, 6), Vector2(4, 8), Vector2(4, 32), Vector2(12, 30), Vector2(20, 34), Vector2(28, 30), Vector2(36, 32), Vector2(36, 8), Vector2(28, 6), Vector2(20, 10), Vector2(20, 34)])
			_path([Vector2(8, 14), Vector2(12, 13), Vector2(16, 15)])
			_path([Vector2(24, 15), Vector2(28, 13), Vector2(32, 14)])
		"growth":
			_path([Vector2(20, 35), Vector2(20, 19), Vector2(13, 12)])
			_path([Vector2(19, 22), Vector2(27, 14)])
			_path([Vector2(13, 17), Vector2(6, 12), Vector2(5, 5), Vector2(13, 6), Vector2(17, 13), Vector2(13, 17)])
			_path([Vector2(24, 17), Vector2(24, 8), Vector2(34, 4), Vector2(34, 13), Vector2(24, 17)])
			_path([Vector2(11, 35), Vector2(29, 35)])
		"gem":
			_path([Vector2(5, 14), Vector2(12, 5), Vector2(28, 5), Vector2(35, 14), Vector2(20, 36), Vector2(5, 14), Vector2(35, 14)])
			_path([Vector2(12, 5), Vector2(15, 14), Vector2(20, 36), Vector2(25, 14), Vector2(28, 5)])
		"forge":
			_path([Vector2(7, 22), Vector2(33, 22), Vector2(29, 28), Vector2(23, 28), Vector2(23, 33), Vector2(28, 36), Vector2(12, 36), Vector2(17, 33), Vector2(17, 28), Vector2(11, 28), Vector2(7, 22)])
			_path([Vector2(20, 19), Vector2(27, 6)])
			_path([Vector2(21, 5), Vector2(24, 2), Vector2(35, 9), Vector2(32, 13), Vector2(21, 5)])
	draw_set_transform(Vector2.ZERO)
