extends Control
class_name MomoiTreePreview

## Geometric placeholder for the central tree, crystal, defenses, and defenders.
## The artwork is intentionally drawn in code so it can be replaced later.

@export var compact: bool = false

const DESIGN_SIZE := Vector2(560.0, 400.0)
const GRID_COLOR := Color("#182536")
const INK := Color("#101925")
const NAVY := Color("#182536")
const MINT := Color("#83e4c8")
const GOLD := Color("#e7b76d")
const PALE := Color("#dce5ec")

var _team: Array = ["defender_a", "defender_b"]


func set_team(team: Array) -> void:
	_team = team.duplicate()
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return

	var scale_factor: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	if scale_factor <= 0.0:
		return
	var center: Vector2 = size / 2.0
	_draw_grid(scale_factor)
	_draw_defense_rings(center, scale_factor)
	_draw_defenders(center, scale_factor)
	_draw_tree(center, scale_factor)
	_draw_labels(center, scale_factor)


func _draw_grid(scale_factor: float) -> void:
	var spacing: float = 36.0 * scale_factor
	if spacing < 10.0:
		return
	var grid_color: Color = GRID_COLOR
	grid_color.a = 0.4
	var x: float = fposmod(size.x * 0.5, spacing)
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid_color, 1.0)
		x += spacing
	var y: float = fposmod(size.y * 0.5, spacing)
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1.0)
		y += spacing


func _draw_defense_rings(center: Vector2, s: float) -> void:
	var ring_center: Vector2 = center + Vector2(0.0, 30.0 * s)
	# A quiet ground plate anchors the three defensive layers.
	var plate := _ellipse_points(ring_center, 216.0 * s, 74.0 * s, 72)
	var plate_color: Color = INK
	plate_color.a = 0.38
	draw_colored_polygon(plate, plate_color)

	for ring_index in range(3):
		var rx: float = (204.0 - ring_index * 48.0) * s
		var ry: float = (67.0 - ring_index * 15.0) * s
		var points := _ellipse_points(ring_center, rx, ry, 72)
		var ring_color: Color = MINT if ring_index == 0 else PALE
		ring_color.a = 0.48 if ring_index == 0 else 0.32
		draw_polyline(_closed(points), ring_color, maxf(1.0, 1.5 * s), true)
		# Small warm segments distinguish the ring gates without implying finished art.
		for gate_angle in [-PI * 0.82, -PI * 0.18, PI * 0.5]:
			var gate_center := ring_center + Vector2(cos(gate_angle) * rx, sin(gate_angle) * ry)
			var gate_color: Color = GOLD
			gate_color.a = 0.72
			draw_circle(gate_center, maxf(2.0, 3.2 * s), gate_color)


func _draw_defenders(center: Vector2, s: float) -> void:
	var slots: Array[Vector2] = [
		Vector2(-156.0, 21.0), Vector2(156.0, 21.0),
		Vector2(-102.0, 59.0), Vector2(102.0, 59.0),
		Vector2(0.0, 84.0), Vector2(-58.0, -12.0), Vector2(58.0, -12.0),
	]
	var marker_count: int = mini(_team.size(), slots.size())
	for i in range(marker_count):
		var point: Vector2 = center + slots[i] * s
		_draw_defender_marker(point, s, i % 2 == 0)


func _draw_defender_marker(point: Vector2, s: float, mint_tone: bool) -> void:
	var color: Color = MINT if mint_tone else GOLD
	var radius: float = maxf(6.0, 8.0 * s)
	var shadow: Color = INK
	shadow.a = 0.9
	draw_circle(point + Vector2(0.0, 2.0 * s), radius + maxf(1.0, 2.0 * s), shadow)
	var diamond := PackedVector2Array([
		point + Vector2(0.0, -radius),
		point + Vector2(radius * 0.82, 0.0),
		point + Vector2(0.0, radius),
		point + Vector2(-radius * 0.82, 0.0),
	])
	draw_colored_polygon(diamond, color)
	var inner := PackedVector2Array([
		point + Vector2(0.0, -radius * 0.42),
		point + Vector2(radius * 0.35, 0.0),
		point + Vector2(0.0, radius * 0.42),
		point + Vector2(-radius * 0.35, 0.0),
	])
	draw_colored_polygon(inner, NAVY)


func _draw_tree(center: Vector2, s: float) -> void:
	# Trunk and roots sit behind the faceted canopy.
	var trunk := _points(center, s, [
		Vector2(-12, -14), Vector2(12, -14), Vector2(16, 39), Vector2(33, 57),
		Vector2(11, 52), Vector2(0, 71), Vector2(-12, 53), Vector2(-33, 59), Vector2(-16, 38),
	])
	draw_colored_polygon(trunk, GOLD.darkened(0.28))
	draw_polyline(_closed(trunk), GOLD.darkened(0.05), maxf(1.0, 1.5 * s), true)

	var root_lines := [
		[Vector2(0, 47), Vector2(-25, 66), Vector2(-46, 68)],
		[Vector2(2, 49), Vector2(24, 67), Vector2(48, 68)],
		[Vector2(0, 54), Vector2(-4, 78)],
	]
	for root in root_lines:
		var root_points := _points(center, s, root)
		var root_color: Color = GOLD
		root_color.a = 0.72
		draw_polyline(root_points, root_color, maxf(1.0, 2.0 * s), false)

	var crown := _points(center, s, [
		Vector2(0, -137), Vector2(-18, -103), Vector2(-54, -88), Vector2(-36, -70),
		Vector2(-76, -49), Vector2(-48, -31), Vector2(-66, -9), Vector2(-34, 2),
		Vector2(0, 8), Vector2(35, 1), Vector2(67, -11), Vector2(47, -32),
		Vector2(78, -50), Vector2(38, -72), Vector2(57, -89), Vector2(19, -104),
	])
	draw_colored_polygon(crown, MINT.darkened(0.36))
	draw_polyline(_closed(crown), MINT, maxf(1.0, 1.8 * s), true)

	# Facets keep the silhouette readable while remaining unmistakably provisional.
	var left_facet := _points(center, s, [
		Vector2(0, -129), Vector2(-18, -74), Vector2(-54, -48), Vector2(-27, -31),
		Vector2(-40, -10), Vector2(0, 4),
	])
	var facet_color: Color = PALE
	facet_color.a = 0.2
	draw_colored_polygon(left_facet, facet_color)

	# The crystal marks the root and the reason the city is defended.
	var crystal_center: Vector2 = center + Vector2(0.0, 72.0 * s)
	var glow: Color = MINT
	glow.a = 0.1
	draw_circle(crystal_center, 24.0 * s, glow)
	glow.a = 0.16
	draw_circle(crystal_center, 15.0 * s, glow)
	var crystal := PackedVector2Array([
		crystal_center + Vector2(0.0, -12.0 * s),
		crystal_center + Vector2(10.0 * s, 0.0),
		crystal_center + Vector2(0.0, 15.0 * s),
		crystal_center + Vector2(-10.0 * s, 0.0),
	])
	draw_colored_polygon(crystal, MINT)
	draw_polyline(_closed(crystal), PALE, maxf(1.0, 1.0 * s), true)


func _draw_labels(center: Vector2, s: float) -> void:
	if compact:
		return
	var font: Font = get_theme_default_font()
	if font == null:
		return
	var font_size: int = maxi(8, roundi(10.0 * s))
	var label_color: Color = PALE
	label_color.a = 0.78
	draw_string(font, center + Vector2(-42.0 * s, -165.0 * s), "PROTOTIPO", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, label_color)
	var sub_color: Color = MINT
	sub_color.a = 0.86
	draw_string(font, center + Vector2(-43.0 * s, 111.0 * s), "ÁRBOL CENTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, sub_color)


func _ellipse_points(center: Vector2, radius_x: float, radius_y: float, steps: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(steps):
		var angle: float = TAU * float(i) / float(steps)
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


func _points(center: Vector2, s: float, coordinates: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for coordinate in coordinates:
		points.append(center + Vector2(coordinate) * s)
	return points


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var closed_points := points.duplicate()
	if not closed_points.is_empty():
		closed_points.append(closed_points[0])
	return closed_points
