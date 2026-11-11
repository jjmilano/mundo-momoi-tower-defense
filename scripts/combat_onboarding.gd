extends Control
class_name CombatOnboarding
## Iteración 26 · R11: guía de tres pasos la primera vez que se pulsa Defender.
## No bloquea el combate (la raíz ignora el ratón), se descarta con «Entendido»
## y el descarte se persiste como hint del hub (`combat_onboarding_v1`).

signal dismissed

const HINT_KEY: String = "combat_onboarding_v1"
const STEP_COUNT: int = 3
const BOTTOM_RESERVE: float = 92.0

const INK: Color = Color("f3e8cc")
const MUTED: Color = Color("c2b59b")
const GOLD: Color = Color("dec18a")
const PANEL: Color = Color("17251e")
const BORDER: Color = Color("a07b49")

var current_step: int = 0
var dismissed_flag: bool = false

var _panel: PanelContainer
var _counter: Label
var _steps: Array[Label] = []
var _next_button: Button
var _insets: Vector4i = Vector4i.ZERO
var _reserve: float = BOTTOM_RESERVE
var _built: bool = false


static func should_show_for(hint_seen: bool, attempts: int) -> bool:
	## Solo la primera defensa: nunca ha completado una incursión ni ha descartado la guía.
	return not hint_seen and attempts <= 0


static func should_show(store: Object) -> bool:
	if store == null or not is_instance_valid(store):
		return false
	var hints: Dictionary = {}
	if store.has_method("hub_state"):
		var state: Variant = store.call("hub_state")
		if state is Dictionary and (state as Dictionary).get("hints") is Dictionary:
			hints = (state as Dictionary)["hints"]
	var attempts: int = 0
	var data: Variant = store.get("data")
	if data is Dictionary:
		attempts = int((data as Dictionary).get("attempts", 0))
	return should_show_for(bool(hints.get(HINT_KEY, false)), attempts)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 35
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_fit)
	_fit()


func set_safe_insets(insets: Vector4i) -> void:
	_insets = insets
	if _built:
		_fit()


func set_bottom_reserve(value: float) -> void:
	_reserve = maxf(0.0, value)
	if _built:
		_fit()


func get_status() -> Dictionary:
	var visible_steps: int = 0
	for step: Label in _steps:
		if step.visible:
			visible_steps += 1
	return {
		"hint_key": HINT_KEY,
		"steps": STEP_COUNT,
		"current_step": current_step,
		"visible_steps": visible_steps,
		"visible": visible,
		"dismissed": dismissed_flag,
		"text": _steps[current_step].text if current_step < _steps.size() else "",
	}


func advance() -> bool:
	if dismissed_flag or current_step >= STEP_COUNT - 1:
		return false
	current_step += 1
	_refresh()
	return true


func dismiss() -> void:
	if dismissed_flag:
		return
	dismissed_flag = true
	visible = false
	dismissed.emit()
	queue_free()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "CombatOnboardingPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _panel_style())
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 11)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 7)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)
	var title: Label = _label("Primera defensa", 15, INK)
	title.name = "CombatOnboardingTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_counter = _label("1/3", 11, MUTED)
	_counter.name = "CombatOnboardingCounter"
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_counter)
	var step_one: Label = _label("Apunta con el ratón o el dedo: el árbol dispara donde tocas.", 12, INK)
	step_one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(step_one)
	_steps.append(step_one)
	var step_two: Label = _label("Los guardianes atacan solos. Tú eliges a quién darle los poderes.", 12, INK)
	step_two.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_two.visible = false
	column.add_child(step_two)
	_steps.append(step_two)
	var step_three: Label = _label("Pausa con Esc o con el botón de menú cuando quieras.", 12, INK)
	step_three.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step_three.visible = false
	column.add_child(step_three)
	_steps.append(step_three)
	var buttons := HBoxContainer.new()
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	var done: Button = _button("Entendido", false)
	done.name = "CombatOnboardingDismiss"
	done.pressed.connect(dismiss)
	buttons.add_child(done)
	_next_button = _button("Siguiente", true)
	_next_button.name = "CombatOnboardingNext"
	_next_button.pressed.connect(advance)
	buttons.add_child(_next_button)
	_built = true


func _refresh() -> void:
	for index: int in range(_steps.size()):
		_steps[index].visible = index == current_step
	_counter.text = "%d/%d" % [current_step + 1, STEP_COUNT]
	_next_button.visible = current_step < STEP_COUNT - 1


func _fit() -> void:
	if not _built or _panel == null:
		return
	var viewport_size: Vector2 = size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = get_viewport_rect().size
	var landscape: bool = viewport_size.x > viewport_size.y
	var width: float = 0.0
	if landscape:
		width = clampf(viewport_size.x * 0.42, 240.0, 320.0)
		width = minf(width, maxf(240.0, viewport_size.x - 24.0 - float(_insets.x)))
		_panel.anchor_left = 0.0
		_panel.anchor_right = 0.0
		_panel.offset_left = 12.0 + float(_insets.x)
		_panel.offset_right = _panel.offset_left + width
	else:
		width = clampf(viewport_size.x - 24.0 - float(_insets.x) - float(_insets.z), 240.0, 420.0)
		_panel.anchor_left = 0.5
		_panel.anchor_right = 0.5
		_panel.offset_left = -width * 0.5
		_panel.offset_right = width * 0.5
	_panel.offset_top = -(_reserve + float(_insets.w))
	_panel.offset_bottom = -(_reserve + float(_insets.w))


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL, 0.94)
	style.border_color = Color(BORDER, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 10
	return style


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, 34.0)
	button.add_theme_font_size_override("font_size", 12)
	var normal := StyleBoxFlat.new()
	normal.set_corner_radius_all(9)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	normal.content_margin_top = 5.0
	normal.content_margin_bottom = 5.0
	normal.bg_color = GOLD if primary else Color(PANEL, 0.95)
	normal.border_color = Color(BORDER, 0.75)
	normal.set_border_width_all(0 if primary else 1)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("efd7a6") if primary else Color("2b251d")
	button.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("c9ab72") if primary else Color("1c1813")
	button.add_theme_stylebox_override("pressed", pressed)
	var focus: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus.border_color = Color("f3e8cc")
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	var text_color: Color = Color("211c16") if primary else INK
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)
	button.add_theme_color_override("font_disabled_color", Color(MUTED, 0.6))
	return button
