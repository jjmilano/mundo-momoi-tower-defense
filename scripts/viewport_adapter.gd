extends Node
## Match logical UI units to CSS pixels instead of shrinking a 1440 px desktop frame.
## Combat coordinates remain independent; main.gd lays out each orientation.
var elapsed := 0.0
var applying := false

func safe_insets() -> Vector4i:
	if not OS.has_feature("web"):
		return Vector4i.ZERO
	var values: Array[int] = []
	for edge in ["left", "top", "right", "bottom"]:
		var value: Variant = JavaScriptBridge.eval("parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--mm-safe-%s')) || 0" % edge, true)
		values.append(clampi(int(value) if value != null else 0, 0, 80))
	return Vector4i(values[0], values[1], values[2], values[3])

func _ready() -> void:
	get_window().min_size = Vector2i(320, 280)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size_changed.connect(_sync_size)
	_sync_size()

func _process(delta: float) -> void:
	# Mobile browser toolbars can change available height without an orientation event.
	if not OS.has_feature("web"):
		return
	elapsed += delta
	if elapsed >= 0.3:
		elapsed = 0.0
		_sync_size()

func _sync_size() -> void:
	if applying:
		return
	var dimensions := get_window().size
	if OS.has_feature("web"):
		var css_width: Variant = JavaScriptBridge.eval("Math.round(window.innerWidth)", true)
		var css_height: Variant = JavaScriptBridge.eval("Math.round(window.innerHeight)", true)
		if css_width != null and css_height != null:
			dimensions = Vector2i(int(css_width), int(css_height))
	dimensions.x = maxi(320, dimensions.x)
	dimensions.y = maxi(280, dimensions.y)
	if get_window().content_scale_size == dimensions:
		return
	applying = true
	get_window().content_scale_size = dimensions
	applying = false
