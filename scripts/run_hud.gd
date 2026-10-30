class_name RunHUD
extends Control
## HUD desacoplado para una incursión. Seleccionar un retrato solo cambia foco;
## los poderes se solicitan desde sus propios controles o con 1/2.

signal guardian_selected(instance_id: String)
signal ability_requested(instance_id: String, ability_id: String)
signal emergency_requested
signal pause_requested
signal menu_requested

const MAX_VISIBLE_ROSTER := 6
const LONG_PRESS_SECONDS := 0.48
const CLICK_DRAG_TOLERANCE := 13.0

const INK := Color("f3e8cc")
const MUTED := Color("c9c0a5")
const GOLD := Color("d9b36e")
static var _portrait_mask: ShaderMaterial

@export_file("*.gd") var portrait_script_path := "res://scripts/hero_portrait.gd"
@export_file("*.gd") var ability_icon_script_path := "res://scripts/skill_icon.gd"
@export var portrait_texture_paths: Dictionary = {
	"archer": "res://assets/iteration14/portraits/archer.png",
	"mage": "res://assets/iteration14/portraits/mage.png",
	"sentinel": "res://assets/iteration14/portraits/sentinel.png"
}

var _roster: Array[Dictionary] = []
var _unit_defs: Dictionary = {}
var _status: Dictionary = {}
var _selected_instance_id := ""
var _safe_insets := Vector4i.ZERO

var _top_bar: PanelContainer
var _manual_hint_panel: PanelContainer
var _manual_hint_label: Label
var _manual_tree_control := false
var _bottom_panel: PanelContainer
var _top_margin: MarginContainer
var _top_row: HBoxContainer
var _tree_group: VBoxContainer
var _top_controls: HBoxContainer
var _emergency_stack: VBoxContainer
var _tree_label: Label
var _tree_bar: ProgressBar
var _wave_label: Label
var _xp_label: Label
var _xp_bar: ProgressBar
var _emergency_button: Button
var _emergency_label: Label
var _pause_button: Button
var _menu_button: Button
var _roster_scroll: ScrollContainer
var _roster_list: HBoxContainer
var _bottom_stack: VBoxContainer
var _bottom_row: HBoxContainer
var _portrait_separator: VSeparator
var _power_group: VBoxContainer
var _mobile_landscape_layout := false
var _stacked_portrait_layout := false
var _ability_heading: Label
var _ability_hint: Label
var _ability_list: HBoxContainer
var _mobile_roster_row: HBoxContainer
var _mobile_power_row: HBoxContainer
var _ability_controls: Array[Control] = []
var _ability_surfaces: Array = []
var _ability_cooldown_labels: Array[Label] = []
var _ability_ids: Array[String] = []
var _current_abilities: Array[Dictionary] = []
var _portrait_chips: Array[Control] = []
var _portrait_badges: Array = []
var _portrait_status_labels: Array[Label] = []
var _info_popup: PanelContainer
var _info_title: Label
var _info_description: Label

var _pressed_portrait: Control
var _portrait_press_id := ""
var _portrait_press_position := Vector2.ZERO
var _pressed_ability: Control
var _pressed_ability_index := -1
var _ability_press_position := Vector2.ZERO
var _ability_press_elapsed := 0.0
var _ability_dragged := false
var _long_press_shown := false
var _ignore_mouse_until_msec := 0


class PortraitBadge extends Control:
	var selected := false
	var accent := Color("e2b96f")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 2.0
		if radius <= 1.0:
			return
		draw_circle(center + Vector2(0, 2), radius, Color("0b1510", 0.85))
		draw_circle(center, radius - 2, Color("33271f"))
		draw_arc(center, radius - 1, 0, TAU, 64, Color("7b5834"), 3.0, true)
		draw_arc(center, radius - 4, -PI * 0.92, PI * 0.38, 40, Color("f2d58d", 0.82), 1.5, true)
		if selected:
			draw_arc(center, radius + 0.5, -PI * 0.52, PI * 1.48, 64, accent, 3.2, true)
		# Dos brotes pequeños distinguen el marco artesanal sin tapar el retrato.
		var leaf := center + Vector2(radius * 0.60, -radius * 0.69)
		draw_circle(leaf, 3.0, Color("9daf70"))
		draw_line(leaf + Vector2(-2, 1), leaf + Vector2(3, -1), Color("d8d098"), 1.0, true)


class AbilitySurface extends Control:
	var cooldown_ratio := 0.0
	var enabled := true
	var accent := Color("e1bf78")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - 2.0
		if radius <= 1.0:
			return
		draw_circle(center + Vector2(0, 2), radius, Color("090f0c", 0.85))
		draw_circle(center, radius - 2, Color("382a1d", 0.98))
		draw_arc(center, radius - 1, 0, TAU, 64, Color("a8783c"), 2.5, true)
		draw_arc(center, radius - 4, -PI * 0.92, PI * 0.34, 40, Color("f0d48b", 0.88), 1.2, true)
		if cooldown_ratio > 0.0:
			draw_circle(center, radius - 5, Color("08100d", 0.58))
			draw_arc(center, radius - 2, -PI * 0.5, -PI * 0.5 + TAU * clampf(cooldown_ratio, 0.0, 1.0), 48, Color("d7a957"), 3.0, true)
		if not enabled:
			draw_arc(center, radius - 1, 0, TAU, 64, Color("6b6659", 0.75), 2.0, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_refresh_ui()
	resized.connect(_layout_for_size)
	set_process(true)
	set_process_unhandled_key_input(true)
	_layout_for_size()


func configure(roster: Array, unit_defs: Dictionary) -> void:
	_roster = _normalize_roster(roster)
	_unit_defs = unit_defs.duplicate(true)
	if not _selected_instance_id.is_empty() and not _contains_roster_id(_selected_instance_id):
		_selected_instance_id = ""
	_ensure_selection()
	if is_node_ready():
		_rebuild_roster()
		_refresh_ui()


func update_state(status: Dictionary) -> void:
	_status = status.duplicate(true)
	var state_roster: Variant = _status.get("roster_instances", _status.get("roster", null))
	if state_roster is Array:
		var normalized := _normalize_roster(state_roster)
		if normalized != _roster:
			_roster = normalized
			if not _contains_roster_id(_selected_instance_id):
				_selected_instance_id = ""
			_ensure_selection()
			_rebuild_roster()
	var requested_selection := str(_status.get("selected_instance_id", _status.get("selected_roster_instance_id", "")))
	if not requested_selection.is_empty() and _contains_roster_id(requested_selection):
		_selected_instance_id = requested_selection
	_ensure_selection()
	_refresh_ui()


func set_safe_insets(insets: Vector4i) -> void:
	_safe_insets = insets
	if is_node_ready():
		_layout_for_size()


func set_manual_tree_control(enabled: bool) -> void:
	_manual_tree_control = enabled
	if is_instance_valid(_manual_hint_panel):
		_manual_hint_panel.visible = enabled
	if is_node_ready():
		_layout_for_size()


func get_selected_instance_id() -> String:
	return _selected_instance_id


func _build_ui() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "RunStatusRail"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_theme_stylebox_override("panel", _panel_style(Color("17251e", 0.90), Color("a07b49", 0.76), 17, 1))
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_left = 12.0
	_top_bar.offset_right = -12.0
	_top_bar.offset_top = 12.0
	_top_bar.offset_bottom = 92.0
	add_child(_top_bar)

	_manual_hint_panel = PanelContainer.new()
	_manual_hint_panel.name = "ManualAimHint"
	_manual_hint_panel.visible = false
	_manual_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_manual_hint_panel.add_theme_stylebox_override("panel", _panel_style(Color("17251e", 0.82), Color("a07b49", 0.66), 12, 1))
	add_child(_manual_hint_panel)
	var hint_margin := MarginContainer.new()
	hint_margin.add_theme_constant_override("margin_left", 12)
	hint_margin.add_theme_constant_override("margin_right", 12)
	hint_margin.add_theme_constant_override("margin_top", 5)
	hint_margin.add_theme_constant_override("margin_bottom", 5)
	_manual_hint_panel.add_child(hint_margin)
	_manual_hint_label = _label("Toca o arrastra en la arena para apuntar. Disparo automático. Desliza retratos para cambiar.", 12, INK)
	_manual_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_manual_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_manual_hint_label.max_lines_visible = 2
	hint_margin.add_child(_manual_hint_label)

	_top_margin = MarginContainer.new()
	_top_margin.add_theme_constant_override("margin_left", 12)
	_top_margin.add_theme_constant_override("margin_right", 10)
	_top_margin.add_theme_constant_override("margin_top", 7)
	_top_margin.add_theme_constant_override("margin_bottom", 7)
	_top_bar.add_child(_top_margin)
	_top_row = HBoxContainer.new()
	_top_row.add_theme_constant_override("separation", 10)
	_top_margin.add_child(_top_row)

	_tree_group = VBoxContainer.new()
	_tree_group.custom_minimum_size.x = 88.0
	_tree_group.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tree_group.add_theme_constant_override("separation", 3)
	_top_row.add_child(_tree_group)
	_tree_label = _label("ÁRBOL · --%", 12, MUTED)
	_tree_group.add_child(_tree_label)
	_tree_bar = _progress_bar(Color("88c58c"), 8.0)
	_tree_group.add_child(_tree_bar)

	var summary := VBoxContainer.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_theme_constant_override("separation", 2)
	_top_row.add_child(summary)
	_wave_label = _label("OLEADA --/--", 15, INK)
	_wave_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.add_child(_wave_label)
	_xp_label = _label("Nivel 1 · XP 0/--", 12, MUTED)
	_xp_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.add_child(_xp_label)
	_xp_bar = _progress_bar(Color("e2bd70"), 7.0)
	summary.add_child(_xp_bar)

	var controls := HBoxContainer.new()
	_top_controls = controls
	controls.add_theme_constant_override("separation", 5)
	controls.size_flags_horizontal = Control.SIZE_SHRINK_END
	_top_row.add_child(controls)
	_emergency_stack = VBoxContainer.new()
	_emergency_stack.add_theme_constant_override("separation", 0)
	controls.add_child(_emergency_stack)
	_emergency_button = _round_button("R", "Emergencia del árbol · R")
	_emergency_button.pressed.connect(_on_emergency_pressed)
	_emergency_stack.add_child(_emergency_button)
	_emergency_label = _label("EMERG.", 10, MUTED)
	_emergency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emergency_stack.add_child(_emergency_label)
	_pause_button = _round_button("II", "Pausar o reanudar · Esc / P / Espacio")
	_pause_button.pressed.connect(_on_pause_pressed)
	controls.add_child(_pause_button)
	_menu_button = _round_button("...", "Opciones · volver al equipo")
	_menu_button.pressed.connect(_on_menu_pressed)
	controls.add_child(_menu_button)

	_bottom_panel = PanelContainer.new()
	_bottom_panel.name = "GuardianAndPowersRail"
	_bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_panel.add_theme_stylebox_override("panel", _panel_style(Color("211c16", 0.92), Color("a07b49", 0.80), 21, 1))
	_bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_panel.offset_left = 12.0
	_bottom_panel.offset_right = -12.0
	_bottom_panel.offset_top = -112.0
	_bottom_panel.offset_bottom = -8.0
	add_child(_bottom_panel)

	var bottom_margin := MarginContainer.new()
	bottom_margin.add_theme_constant_override("margin_left", 10)
	bottom_margin.add_theme_constant_override("margin_right", 10)
	bottom_margin.add_theme_constant_override("margin_top", 7)
	bottom_margin.add_theme_constant_override("margin_bottom", 6)
	_bottom_panel.add_child(bottom_margin)
	_bottom_stack = VBoxContainer.new()
	_bottom_stack.add_theme_constant_override("separation", 2)
	bottom_margin.add_child(_bottom_stack)
	_bottom_row = HBoxContainer.new()
	_bottom_row.add_theme_constant_override("separation", 8)
	_bottom_stack.add_child(_bottom_row)
	_mobile_roster_row = HBoxContainer.new()
	_mobile_roster_row.name = "PortraitRosterRow"
	_mobile_roster_row.custom_minimum_size.y = 64.0
	_bottom_stack.add_child(_mobile_roster_row)
	_mobile_power_row = HBoxContainer.new()
	_mobile_power_row.name = "PortraitPowersRow"
	_mobile_power_row.add_theme_constant_override("separation", 8)
	_mobile_power_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_mobile_power_row.custom_minimum_size.y = 64.0
	_bottom_stack.add_child(_mobile_power_row)
	_mobile_roster_row.hide()
	_mobile_power_row.hide()

	_roster_scroll = ScrollContainer.new()
	_roster_scroll.name = "GuardianPortraits"
	_roster_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_roster_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_scroll.custom_minimum_size = Vector2(76, 82)
	_roster_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_scroll.size_flags_stretch_ratio = 1.0
	_bottom_row.add_child(_roster_scroll)
	_roster_list = HBoxContainer.new()
	_roster_list.add_theme_constant_override("separation", 4)
	_roster_scroll.add_child(_roster_list)

	_portrait_separator = VSeparator.new()
	_portrait_separator.add_theme_stylebox_override("separator", _line_style(Color("937246", 0.65)))
	_portrait_separator.custom_minimum_size.x = 1.0
	_bottom_row.add_child(_portrait_separator)

	_power_group = VBoxContainer.new()
	_power_group.custom_minimum_size.x = 142.0
	_power_group.size_flags_horizontal = Control.SIZE_SHRINK_END
	_power_group.add_theme_constant_override("separation", 1)
	_bottom_row.add_child(_power_group)
	_ability_heading = _label("PODERES · GUARDIÁN", 12, GOLD)
	_ability_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_group.add_child(_ability_heading)
	_ability_list = HBoxContainer.new()
	_ability_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_ability_list.add_theme_constant_override("separation", 5)
	_power_group.add_child(_ability_list)
	_ability_hint = _label("1 / 2 · mantener para ver", 10, MUTED)
	_ability_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_group.add_child(_ability_hint)

	_info_popup = PanelContainer.new()
	_info_popup.name = "AbilityInformation"
	_info_popup.visible = false
	_info_popup.z_index = 30
	_info_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_popup.add_theme_stylebox_override("panel", _panel_style(Color("18251e", 0.98), Color("dab56f"), 14, 2))
	var popup_margin := MarginContainer.new()
	popup_margin.add_theme_constant_override("margin_left", 12)
	popup_margin.add_theme_constant_override("margin_right", 12)
	popup_margin.add_theme_constant_override("margin_top", 9)
	popup_margin.add_theme_constant_override("margin_bottom", 9)
	_info_popup.add_child(popup_margin)
	var popup_column := VBoxContainer.new()
	popup_column.add_theme_constant_override("separation", 4)
	popup_margin.add_child(popup_column)
	_info_title = _label("Poder", 16, GOLD)
	_info_description = _label("", 14, INK)
	_info_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup_column.add_child(_info_title)
	popup_column.add_child(_info_description)
	add_child(_info_popup)

	_rebuild_roster()


func _layout_for_size() -> void:
	if not is_instance_valid(_bottom_panel):
		return
	var vertical_phone := size.x < 580.0 and size.y > size.x
	var compact_landscape := size.x < 900.0 and size.y <= size.x
	if compact_landscape != _mobile_landscape_layout or vertical_phone != _stacked_portrait_layout:
		if _mobile_landscape_layout:
			_set_mobile_landscape_layout(false)
		if _stacked_portrait_layout:
			_set_mobile_portrait_layout(false)
		if compact_landscape:
			_set_mobile_landscape_layout(true)
		elif vertical_phone:
			_set_mobile_portrait_layout(true)
		_rebuild_roster()
	var bottom_height := 84.0 if compact_landscape else (140.0 if vertical_phone else 116.0)
	_bottom_panel.offset_top = -(bottom_height + 8.0) - float(_safe_insets.w)
	_bottom_panel.offset_bottom = -8.0 - float(_safe_insets.w)
	_bottom_panel.offset_left = 12.0 + float(_safe_insets.x)
	_bottom_panel.offset_right = -12.0 - float(_safe_insets.z)
	_top_bar.offset_left = 12.0 + float(_safe_insets.x)
	_top_bar.offset_right = -12.0 - float(_safe_insets.z)
	_top_bar.offset_top = (8.0 if compact_landscape else 12.0) + float(_safe_insets.y)
	_top_bar.offset_bottom = (64.0 if compact_landscape else 92.0) + float(_safe_insets.y)
	if is_instance_valid(_manual_hint_panel):
		var hint_width := minf(560.0, maxf(0.0, size.x - 24.0 - float(_safe_insets.x + _safe_insets.z)))
		var hint_top := (64.0 if compact_landscape else 92.0) + float(_safe_insets.y) + 4.0
		_manual_hint_panel.anchor_left = 0.5
		_manual_hint_panel.anchor_right = 0.5
		_manual_hint_panel.anchor_top = 0.0
		_manual_hint_panel.anchor_bottom = 0.0
		_manual_hint_panel.offset_left = -hint_width * 0.5
		_manual_hint_panel.offset_right = hint_width * 0.5
		_manual_hint_panel.offset_top = hint_top
		_manual_hint_panel.offset_bottom = hint_top + 56.0
		_manual_hint_panel.visible = _manual_tree_control
	if is_instance_valid(_roster_scroll):
		_roster_scroll.custom_minimum_size.y = 64.0 if _stacked_portrait_layout else (62.0 if _compact_dock_layout() else 76.0)
	var narrow_header := size.x < 380.0
	if is_instance_valid(_top_margin):
		_top_margin.add_theme_constant_override("margin_top", 3 if compact_landscape else 7)
		_top_margin.add_theme_constant_override("margin_bottom", 3 if compact_landscape else 7)
		_top_margin.add_theme_constant_override("margin_left", 6 if narrow_header else (8 if compact_landscape else 12))
		_top_margin.add_theme_constant_override("margin_right", 6 if narrow_header else (8 if compact_landscape else 10))
	if is_instance_valid(_top_row):
		_top_row.add_theme_constant_override("separation", 6 if narrow_header else (8 if compact_landscape else 10))
	if is_instance_valid(_tree_group):
		_tree_group.custom_minimum_size.x = 72.0 if narrow_header else 88.0
	if is_instance_valid(_top_controls):
		_top_controls.add_theme_constant_override("separation", 3 if narrow_header else 5)
	var bottom_margin := _bottom_panel.get_child(0) as MarginContainer
	if bottom_margin != null:
		bottom_margin.add_theme_constant_override("margin_top", 4 if _compact_dock_layout() else 7)
		bottom_margin.add_theme_constant_override("margin_bottom", 4 if _compact_dock_layout() else 6)
		bottom_margin.add_theme_constant_override("margin_left", 8 if _compact_dock_layout() else 10)
		bottom_margin.add_theme_constant_override("margin_right", 8 if _compact_dock_layout() else 10)
	if is_instance_valid(_info_popup) and _info_popup.visible:
		_place_info_popup()
	_refresh_ui()


func _set_mobile_landscape_layout(enabled: bool) -> void:
	_mobile_landscape_layout = enabled
	if enabled:
		if _emergency_stack.get_parent() == _top_controls:
			_top_controls.remove_child(_emergency_stack)
			_bottom_row.add_child(_emergency_stack)
		if _portrait_separator.get_parent() == _bottom_row:
			_bottom_row.remove_child(_portrait_separator)
		_power_group.custom_minimum_size.x = 128.0
		_power_group.size_flags_horizontal = Control.SIZE_SHRINK_END
		_ability_heading.hide()
		_ability_hint.hide()
		_emergency_button.text = "SOS"
	else:
		if _emergency_stack.get_parent() == _bottom_row:
			_bottom_row.remove_child(_emergency_stack)
			_top_controls.add_child(_emergency_stack)
			_top_controls.move_child(_emergency_stack, 0)
		if _portrait_separator.get_parent() != _bottom_row:
			_bottom_row.add_child(_portrait_separator)
			_bottom_row.move_child(_portrait_separator, 1)
		_power_group.custom_minimum_size.x = 142.0
		_power_group.size_flags_horizontal = Control.SIZE_SHRINK_END
		_ability_heading.show()
		_ability_hint.show()
		_emergency_button.text = "R"
	if not _current_abilities.is_empty():
		_rebuild_ability_controls(_current_abilities)


func _set_mobile_portrait_layout(enabled: bool) -> void:
	_stacked_portrait_layout = enabled
	if enabled:
		if _roster_scroll.get_parent() == _bottom_row:
			_bottom_row.remove_child(_roster_scroll)
			_mobile_roster_row.add_child(_roster_scroll)
		if _portrait_separator.get_parent() == _bottom_row:
			_bottom_row.remove_child(_portrait_separator)
		if _power_group.get_parent() == _bottom_row:
			_bottom_row.remove_child(_power_group)
			_mobile_power_row.add_child(_power_group)
		if _emergency_stack.get_parent() == _top_controls:
			_top_controls.remove_child(_emergency_stack)
			_mobile_power_row.add_child(_emergency_stack)
		_bottom_row.hide()
		_mobile_roster_row.show()
		_mobile_power_row.show()
		_power_group.custom_minimum_size.x = 144.0
		_power_group.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_ability_heading.hide()
		_ability_hint.hide()
	else:
		if _emergency_stack.get_parent() == _mobile_power_row:
			_mobile_power_row.remove_child(_emergency_stack)
			_top_controls.add_child(_emergency_stack)
			_top_controls.move_child(_emergency_stack, 0)
		if _roster_scroll.get_parent() == _mobile_roster_row:
			_mobile_roster_row.remove_child(_roster_scroll)
			_bottom_row.add_child(_roster_scroll)
		if _power_group.get_parent() == _mobile_power_row:
			_mobile_power_row.remove_child(_power_group)
			_bottom_row.add_child(_portrait_separator)
			_bottom_row.add_child(_power_group)
		_bottom_row.show()
		_mobile_roster_row.hide()
		_mobile_power_row.hide()
		_power_group.custom_minimum_size.x = 142.0
		_power_group.size_flags_horizontal = Control.SIZE_SHRINK_END
		_ability_heading.show()
		_ability_hint.show()
	if not _current_abilities.is_empty():
		_rebuild_ability_controls(_current_abilities)


func _compact_dock_layout() -> bool:
	return _mobile_landscape_layout or _stacked_portrait_layout


func _refresh_ui() -> void:
	if not is_instance_valid(_top_bar):
		return
	_ensure_selection()
	var tree_health := _tree_health_fraction()
	var narrow_header := size.x < 380.0
	_tree_label.text = ("ÁRBOL %d%%" if narrow_header else "ÁRBOL · %d%%") % roundi(tree_health * 100.0)
	_tree_label.add_theme_font_size_override("font_size", 11 if narrow_header else 12)
	_tree_bar.value = tree_health * 100.0
	_tree_bar.add_theme_stylebox_override("fill", _meter_fill(Color("d77d66") if tree_health < 0.3 else Color("88c58c")))
	var wave := int(_status.get("wave_index", _status.get("wave", 0)))
	var wave_total := int(_status.get("wave_total", _status.get("total_waves", 0)))
	var wave_name := str(_status.get("wave_name", "")) if size.x >= 430.0 else ""
	var wave_text := "%s/%s" % ["--" if wave <= 0 else str(wave), "--" if wave_total <= 0 else str(wave_total)]
	_wave_label.text = ("OLA " + wave_text if narrow_header else "OLEADA " + wave_text) + (" · " + wave_name if not wave_name.is_empty() else "")
	_wave_label.add_theme_font_size_override("font_size", 13 if narrow_header else 15)
	var run_level := _progress_value(["run_level", "level"], 1)
	var xp_current := _progress_value(["xp_current"], 0)
	var xp_to_next := _progress_value(["xp_to_next"], 0)
	if xp_to_next > 0:
		_xp_label.text = ("N%d · XP %d/%d" if narrow_header else "Equipo · N%d · XP %d/%d") % [run_level, xp_current, xp_to_next]
		_xp_bar.value = clampf(float(xp_current) / float(xp_to_next), 0.0, 1.0) * 100.0
		_xp_bar.visible = true
	else:
		var total_xp := _progress_value(["xp_total"], 0)
		_xp_label.text = ("N%d · XP %d" if narrow_header else "Equipo · N%d · XP %d") % [run_level, total_xp]
		_xp_bar.value = 0.0
		_xp_bar.visible = false
	_xp_label.add_theme_font_size_override("font_size", 11 if narrow_header else 12)
	var emergency_ready := _emergency_ready()
	_emergency_button.disabled = not emergency_ready or not _combat_input_enabled()
	_emergency_button.text = "SOS" if _mobile_landscape_layout else "R"
	_emergency_button.modulate = Color.WHITE if emergency_ready else Color(0.75, 0.72, 0.64, 0.78)
	_emergency_button.tooltip_text = "Emergencia del árbol · R" if emergency_ready else "Emergencia en enfriamiento"
	var emergency_cooldown := maxf(0.0, float(_status.get("tree_emergency_cooldown", _status.get("emergency_cooldown", 0.0))))
	_emergency_label.text = "LISTA" if emergency_ready else ("%ds" % ceili(emergency_cooldown) if emergency_cooldown > 0.01 else "CARGA")
	_emergency_label.add_theme_color_override("font_color", GOLD if emergency_ready else MUTED)
	_pause_button.text = "GO" if bool(_status.get("paused", false)) else "II"
	var choice_pending := bool(_status.get("awaiting_choice", false))
	_pause_button.disabled = choice_pending
	_pause_button.tooltip_text = "Elige una carta para continuar" if choice_pending else ("Reanudar · Esc / P / Espacio" if bool(_status.get("paused", false)) else "Pausar · Esc / P / Espacio")
	_update_portrait_selection()
	_update_abilities()


func _update_portrait_selection() -> void:
	for index in range(_portrait_chips.size()):
		var chip := _portrait_chips[index]
		if index >= _roster.size():
			continue
		var chosen := _roster_id(_roster[index]) == _selected_instance_id
		if index < _portrait_badges.size():
			_portrait_badges[index].selected = chosen
			_portrait_badges[index].queue_redraw()
		var title := chip.get_node_or_null("PortraitName") as Label
		if title != null:
			title.add_theme_color_override("font_color", GOLD if chosen else MUTED)
			if chosen:
				title.text = _unit_name(_roster[index])
		if index < _portrait_status_labels.size():
			var line := _guardian_compact_status(_roster[index])
			_portrait_status_labels[index].text = str(line.get("text", ""))
			_portrait_status_labels[index].add_theme_color_override("font_color", line.get("color", MUTED))


func _guardian_compact_status(entry: Dictionary) -> Dictionary:
	var instance_id := _roster_id(entry)
	var guardian: Dictionary = {}
	var states: Variant = _status.get("guardian_states", _status.get("guardians", []))
	if states is Array:
		for raw: Variant in states:
			if raw is Dictionary and str(raw.get("roster_instance_id", "")) == instance_id:
				guardian = raw
				break
	var post_names: Dictionary = {"north": "N", "east": "E", "south": "S", "west": "O"}
	var post_id := str(guardian.get("post_id", entry.get("post_id", "")))
	var place := str(post_names.get(post_id, ""))
	var state := str(guardian.get("state", ""))
	var state_labels: Dictionary = {
		"GUARD": "GUARDA",
		"ACQUIRE": "BUSCA",
		"APPROACH": "AVANZA",
		"ENGAGE": "COMBATE",
		"RETURN": "VUELVE",
		"STALLED": "DETENIDO",
		"GUARD_BROKEN": "SIN GUARDIA"
	}
	var color: Color = GOLD if state in ["ENGAGE", "ACQUIRE", "APPROACH"] else (Color("e98c75") if state in ["STALLED", "GUARD_BROKEN"] else MUTED)
	var label := str(state_labels.get(state, "LISTO" if not bool(_status.get("running", false)) else "PUESTO"))
	return {"text": (place + " · " if not place.is_empty() else "") + label, "color": color}


func _update_abilities() -> void:
	var next_abilities := _abilities_for_selected()
	var next_ids: Array[String] = []
	for ability in next_abilities:
		next_ids.append(str(ability.get("ability_id", "")))
	if next_ids != _ability_ids:
		_rebuild_ability_controls(next_abilities)
	_current_abilities = next_abilities
	var selected := _selected_roster_entry()
	_ability_heading.text = "PODERES · %s" % (_unit_name(selected) if not selected.is_empty() else "SIN GUARDIÁN")
	for index in range(_ability_controls.size()):
		if index >= _current_abilities.size():
			_ability_controls[index].visible = false
			continue
		var ability := _current_abilities[index]
		_ability_controls[index].visible = true
		var remaining := maxf(0.0, float(ability.get("cooldown_remaining", 0.0)))
		var total := maxf(0.01, float(ability.get("cooldown_total", ability.get("cooldown", 0.01))))
		var usable := _combat_input_enabled() and bool(ability.get("ready", remaining <= 0.01)) and bool(ability.get("valid", true)) and remaining <= 0.01 and not str(ability.get("ability_id", "")).is_empty()
		_ability_surfaces[index].cooldown_ratio = remaining / total
		_ability_surfaces[index].enabled = usable
		_ability_surfaces[index].queue_redraw()
		_ability_cooldown_labels[index].text = "%ds" % ceili(remaining) if remaining > 0.01 else ""
		var tooltip := str(ability.get("description", ""))
		if not bool(ability.get("valid", true)):
			tooltip += "\nAhora no hay un objetivo válido."
		_ability_controls[index].tooltip_text = tooltip
		_ability_controls[index].modulate = Color.WHITE if usable or remaining > 0.01 else Color(0.78, 0.74, 0.66, 0.82)
	if _current_abilities.is_empty():
		_ability_hint.text = "Sin poderes disponibles"
	else:
		_ability_hint.text = "1 / 2 · mantener para ver"


func _rebuild_ability_controls(abilities: Array[Dictionary]) -> void:
	for child in _ability_list.get_children():
		child.queue_free()
	_ability_controls.clear()
	_ability_surfaces.clear()
	_ability_cooldown_labels.clear()
	_ability_ids.clear()
	var icon_script: Script = load(ability_icon_script_path) as Script if ResourceLoader.exists(ability_icon_script_path) else null
	for index in range(mini(2, abilities.size())):
		var ability := abilities[index]
		var ability_id := str(ability.get("ability_id", ""))
		_ability_ids.append(ability_id)
		var interaction := Control.new()
		interaction.name = "AbilityControl%d" % index
		interaction.custom_minimum_size = Vector2(64, 64) if _stacked_portrait_layout else (Vector2(58, 64) if _compact_dock_layout() else Vector2(62, 74))
		interaction.mouse_filter = Control.MOUSE_FILTER_PASS
		interaction.gui_input.connect(_on_ability_gui_input.bind(interaction, index))
		_ability_list.add_child(interaction)
		_ability_controls.append(interaction)

		var surface := AbilitySurface.new()
		var surface_size := 48.0 if _compact_dock_layout() else 52.0
		surface.position = Vector2((interaction.custom_minimum_size.x - surface_size) * 0.5, 0)
		surface.size = Vector2(surface_size, surface_size)
		surface.accent = _unit_color(_selected_roster_entry())
		interaction.add_child(surface)
		_ability_surfaces.append(surface)

		if icon_script != null:
			var icon := icon_script.new() as Control
			icon.set("kind", str(ability.get("kind", "burst")))
			icon.set("tint", Color("f0d8a0"))
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon_size := 32.0 if _compact_dock_layout() else 36.0
			icon.position = Vector2((surface_size - icon_size) * 0.5, (surface_size - icon_size) * 0.5)
			icon.size = Vector2(icon_size, icon_size)
			surface.add_child(icon)

		var cooldown_label := _label("", 12, INK)
		cooldown_label.name = "CooldownLabel"
		cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cooldown_label.position = Vector2((interaction.custom_minimum_size.x - surface_size) * 0.5 + 3, 11)
		cooldown_label.size = Vector2(surface_size - 6, 25)
		cooldown_label.add_theme_color_override("font_shadow_color", Color("0a100c", 0.95))
		cooldown_label.add_theme_constant_override("shadow_offset_x", 1)
		cooldown_label.add_theme_constant_override("shadow_offset_y", 1)
		interaction.add_child(cooldown_label)
		_ability_cooldown_labels.append(cooldown_label)

		var ability_name := _compact_ability_name(ability) if _stacked_portrait_layout else str(ability.get("name", "Poder"))
		var name_label := _label(ability_name, 14 if _stacked_portrait_layout else (10 if _compact_dock_layout() else 11), MUTED)
		name_label.name = "AbilityName"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.position = Vector2.ZERO
		name_label.size = Vector2(interaction.custom_minimum_size.x, 17 if _stacked_portrait_layout else 16)
		name_label.position.y = surface_size if not _stacked_portrait_layout else 47.0
		interaction.add_child(name_label)


func _compact_ability_name(ability: Dictionary) -> String:
	var explicit_short := str(ability.get("short_name", ""))
	if not explicit_short.is_empty():
		return explicit_short
	match str(ability.get("name", "Poder")):
		"Tiro penetrante":
			return "Penetra"
		"Estallido":
			return "Estalla"
		_:
			return str(ability.get("name", "Poder"))


func _rebuild_roster() -> void:
	if not is_instance_valid(_roster_list):
		return
	for child in _roster_list.get_children():
		child.queue_free()
	_portrait_chips.clear()
	_portrait_badges.clear()
	_portrait_status_labels.clear()
	var portrait_script: Script = load(portrait_script_path) as Script if ResourceLoader.exists(portrait_script_path) else null
	for entry in _roster:
		var instance_id := _roster_id(entry)
		if instance_id.is_empty():
			continue
		var chip := Control.new()
		chip.name = "Guardian_" + instance_id.validate_node_name()
		chip.custom_minimum_size = Vector2(64, 64) if _stacked_portrait_layout else (Vector2(58, 62) if _compact_dock_layout() else Vector2(68, 82))
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.gui_input.connect(_on_portrait_gui_input.bind(chip, instance_id))
		_roster_list.add_child(chip)
		_portrait_chips.append(chip)

		var badge := PortraitBadge.new()
		var portrait_size := 48.0 if _compact_dock_layout() else 54.0
		badge.position = Vector2((chip.custom_minimum_size.x - portrait_size) * 0.5, 0)
		badge.size = Vector2(portrait_size, portrait_size)
		badge.accent = _unit_color(entry)
		chip.add_child(badge)
		_portrait_badges.append(badge)
		var definition_id := _definition_id(entry)
		var texture_path := str(portrait_texture_paths.get(definition_id, ""))
		var portrait_texture: Texture2D = load(texture_path) as Texture2D if not texture_path.is_empty() and ResourceLoader.exists(texture_path) else null
		if portrait_texture != null:
			var image := TextureRect.new()
			image.name = "GuardianPortrait"
			image.texture = portrait_texture
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			image.position = Vector2((portrait_size - (portrait_size - 10.0)) * 0.5, 5)
			image.size = Vector2(portrait_size - 10.0, portrait_size - 10.0)
			image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			image.material = _circle_mask_material()
			badge.add_child(image)
		elif portrait_script != null:
			var portrait := portrait_script.new() as Control
			portrait.name = "GuardianPortrait"
			if portrait.has_method("set_hero"):
				portrait.call("set_hero", definition_id)
			portrait.position = Vector2(7, 4)
			portrait.size = Vector2(portrait_size - 14.0, portrait_size - 12.0)
			portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait.material = _circle_mask_material()
			badge.add_child(portrait)

		var name_label := _label(_unit_name(entry), 13 if _stacked_portrait_layout else (9 if _compact_dock_layout() else 10), MUTED)
		name_label.name = "PortraitName"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.position = Vector2(0, 48 if _compact_dock_layout() else 54)
		name_label.size = Vector2(chip.custom_minimum_size.x, 16 if _stacked_portrait_layout else (12 if _compact_dock_layout() else 13))
		chip.add_child(name_label)
		var status_label := _label("", 9, MUTED)
		status_label.name = "PortraitStatus"
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		status_label.position = Vector2(0, 67)
		status_label.size = Vector2(68, 11)
		status_label.visible = not _compact_dock_layout()
		chip.add_child(status_label)
		_portrait_status_labels.append(status_label)
	_update_portrait_selection()


func _on_portrait_gui_input(event: InputEvent, chip: Control, instance_id: String) -> void:
	if event is InputEventScreenTouch:
		_ignore_mouse_until_msec = Time.get_ticks_msec() + 300
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_pressed_portrait = chip
			_portrait_press_id = instance_id
			_portrait_press_position = _local_pointer_position(chip, touch.position)
			chip.accept_event()
			return
		if _pressed_portrait == chip:
			var released_at := _local_pointer_position(chip, touch.position)
			_finish_portrait_gesture(released_at, instance_id)
			chip.accept_event()
			_clear_portrait_press()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or Time.get_ticks_msec() < _ignore_mouse_until_msec:
			return
		if mouse.pressed:
			_pressed_portrait = chip
			_portrait_press_id = instance_id
			_portrait_press_position = _local_pointer_position(chip, mouse.position)
			chip.accept_event()
			return
		if _pressed_portrait == chip:
			var released_at := _local_pointer_position(chip, mouse.position)
			_finish_portrait_gesture(released_at, instance_id)
			chip.accept_event()
			_clear_portrait_press()
		return


func _finish_portrait_gesture(released_at: Vector2, instance_id: String) -> void:
	if _portrait_press_id != instance_id:
		return
	var travel := released_at - _portrait_press_position
	if travel.length() <= CLICK_DRAG_TOLERANCE:
		_select_guardian(instance_id)
	elif absf(travel.x) > absf(travel.y):
		_select_relative(-1 if travel.x > 0.0 else 1)


func _on_ability_gui_input(event: InputEvent, control: Control, ability_index: int) -> void:
	if event is InputEventScreenTouch:
		_ignore_mouse_until_msec = Time.get_ticks_msec() + 300
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_ability_press(control, ability_index, _local_pointer_position(control, touch.position))
			return
		if _pressed_ability == control:
			_finish_ability_press(control, _local_pointer_position(control, touch.position))
			control.accept_event()
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or Time.get_ticks_msec() < _ignore_mouse_until_msec:
			return
		if mouse.pressed:
			_begin_ability_press(control, ability_index, _local_pointer_position(control, mouse.position))
			return
		if _pressed_ability == control:
			_finish_ability_press(control, _local_pointer_position(control, mouse.position))
			control.accept_event()
		return
	if event is InputEventScreenDrag and _pressed_ability == control:
		var drag := event as InputEventScreenDrag
		if _local_pointer_position(control, drag.position).distance_to(_ability_press_position) > CLICK_DRAG_TOLERANCE:
			_ability_dragged = true
	elif event is InputEventMouseMotion and _pressed_ability == control:
		var motion := event as InputEventMouseMotion
		if _local_pointer_position(control, motion.position).distance_to(_ability_press_position) > CLICK_DRAG_TOLERANCE:
			_ability_dragged = true


func _begin_ability_press(control: Control, ability_index: int, at: Vector2) -> void:
	_pressed_ability = control
	_pressed_ability_index = ability_index
	_ability_press_position = at
	_ability_press_elapsed = 0.0
	_ability_dragged = false
	_long_press_shown = false
	_info_popup.visible = false


func _finish_ability_press(control: Control, at: Vector2) -> void:
	var should_request := not _long_press_shown and not _ability_dragged and at.distance_to(_ability_press_position) <= CLICK_DRAG_TOLERANCE
	var index := _pressed_ability_index
	_clear_ability_press()
	if should_request:
		_request_ability(index)


func _process(delta: float) -> void:
	if _pressed_ability != null and is_instance_valid(_pressed_ability) and not _ability_dragged:
		_ability_press_elapsed += delta
		if _ability_press_elapsed >= LONG_PRESS_SECONDS and not _long_press_shown:
			_long_press_shown = true
			_show_ability_info(_pressed_ability_index)
	if is_instance_valid(_info_popup) and _info_popup.visible:
		_place_info_popup()
	_refresh_cooldown_layers()


func _refresh_cooldown_layers() -> void:
	if _current_abilities.is_empty():
		return
	for index in range(mini(_current_abilities.size(), _ability_surfaces.size())):
		var cooldown_state := _cooldown_record(str(_current_abilities[index].get("ability_id", "")), _selected_instance_id)
		if cooldown_state.is_empty():
			continue
		var cooldown := maxf(0.0, float(cooldown_state.get("cooldown_remaining", 0.0)))
		var total := maxf(0.01, float(cooldown_state.get("cooldown_max", _current_abilities[index].get("cooldown_total", _current_abilities[index].get("cooldown", 0.01)))))
		_current_abilities[index]["cooldown_remaining"] = cooldown
		_current_abilities[index]["cooldown_total"] = total
		_current_abilities[index]["ready"] = bool(cooldown_state.get("ready", cooldown <= 0.01))
		_current_abilities[index]["valid"] = bool(cooldown_state.get("valid", true))
		_ability_surfaces[index].cooldown_ratio = cooldown / total
		_ability_surfaces[index].enabled = cooldown <= 0.01 and bool(cooldown_state.get("ready", cooldown <= 0.01)) and bool(cooldown_state.get("valid", true)) and _combat_input_enabled()
		_ability_surfaces[index].queue_redraw()
		_ability_cooldown_labels[index].text = "%ds" % ceili(cooldown) if cooldown > 0.01 else ""


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := (event as InputEventKey).keycode
	match key:
		KEY_Q:
			_select_relative(-1)
			get_viewport().set_input_as_handled()
		KEY_E:
			_select_relative(1)
			get_viewport().set_input_as_handled()
		KEY_1:
			_request_ability(0)
			get_viewport().set_input_as_handled()
		KEY_2:
			_request_ability(1)
			get_viewport().set_input_as_handled()
		KEY_R:
			_on_emergency_pressed()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE, KEY_P, KEY_SPACE:
			_on_pause_pressed()
			get_viewport().set_input_as_handled()


func _select_guardian(instance_id: String) -> void:
	if instance_id.is_empty() or not _contains_roster_id(instance_id):
		return
	_selected_instance_id = instance_id
	_info_popup.visible = false
	_refresh_ui()
	guardian_selected.emit(instance_id)


func _select_relative(direction: int) -> void:
	if _roster.is_empty():
		return
	var index := 0
	for i in range(_roster.size()):
		if _roster_id(_roster[i]) == _selected_instance_id:
			index = i
			break
	index = posmod(index + direction, _roster.size())
	_select_guardian(_roster_id(_roster[index]))


func _request_ability(index: int) -> void:
	if index < 0 or index >= _current_abilities.size() or _selected_instance_id.is_empty() or not _combat_input_enabled():
		return
	var ability := _current_abilities[index]
	if float(ability.get("cooldown_remaining", 0.0)) > 0.01 or not bool(ability.get("ready", true)) or not bool(ability.get("valid", true)):
		return
	var ability_id := str(ability.get("ability_id", ""))
	if ability_id.is_empty():
		return
	ability_requested.emit(_selected_instance_id, ability_id)


func _show_ability_info(index: int) -> void:
	if index < 0 or index >= _current_abilities.size():
		return
	var ability := _current_abilities[index]
	_info_title.text = str(ability.get("name", "Poder"))
	var text := str(ability.get("description", "Descripción no disponible."))
	var remaining := float(ability.get("cooldown_remaining", 0.0))
	if remaining > 0.01:
		text += "\nEnfriamiento: %d s." % ceili(remaining)
	_info_description.text = text
	_info_popup.visible = true
	_info_popup.custom_minimum_size = Vector2(minf(280.0, size.x - 24.0), 0.0)
	_place_info_popup()


func _place_info_popup() -> void:
	if not is_instance_valid(_info_popup):
		return
	var popup_width := clampf(_info_popup.custom_minimum_size.x, 220.0, maxf(220.0, size.x - 24.0))
	_info_popup.size.x = popup_width
	_info_popup.reset_size()
	var preferred_x := (_pressed_ability.global_position.x if is_instance_valid(_pressed_ability) else size.x * 0.5) - popup_width * 0.5
	_info_popup.position = Vector2(clampf(preferred_x, 12.0, maxf(12.0, size.x - popup_width - 12.0)), maxf(100.0, size.y - 212.0))


func _on_emergency_pressed() -> void:
	if _emergency_ready() and _combat_input_enabled():
		emergency_requested.emit()


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()


func _abilities_for_selected() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var entry := _selected_roster_entry()
	if entry.is_empty():
		return result
	var definition_id := _definition_id(entry)
	var definition: Dictionary = _unit_definition(definition_id)
	var skills: Array = definition.get("skills", [])
	var limit := mini(2, skills.size())
	for index in range(limit):
		var raw: Variant = skills[index]
		if not raw is Dictionary:
			continue
		var ability: Dictionary = raw.duplicate(true)
		var ability_id := str(ability.get("ability_id", ability.get("id", "")))
		ability["ability_id"] = ability_id
		ability["name"] = str(ability.get("name", "Poder %d" % (index + 1)))
		ability["description"] = str(ability.get("description", "Descripción no disponible."))
		var cooldown_state := _cooldown_record(ability_id, _selected_instance_id)
		var cooldown_total := maxf(0.01, float(cooldown_state.get("cooldown_max", ability.get("cooldown", 0.01))))
		var cooldown := maxf(0.0, float(cooldown_state.get("cooldown_remaining", 0.0)))
		ability["cooldown_total"] = cooldown_total
		ability["cooldown_remaining"] = cooldown
		ability["ready"] = bool(cooldown_state.get("ready", cooldown <= 0.01))
		ability["valid"] = bool(cooldown_state.get("valid", true))
		result.append(ability)
	return result


func _cooldown_record(ability_id: String, instance_id: String) -> Dictionary:
	var cooldown_map: Variant = _status.get("ability_cooldowns", {})
	if cooldown_map is Dictionary:
		var per_instance: Variant = cooldown_map.get(instance_id, {})
		if per_instance is Dictionary and per_instance.has(ability_id):
			var raw_record: Variant = per_instance[ability_id]
			if raw_record is Dictionary:
				return raw_record
			return {"cooldown_remaining": maxf(0.0, float(raw_record))}
		if cooldown_map.has("%s|%s" % [instance_id, ability_id]):
			var flat_record: Variant = cooldown_map["%s|%s" % [instance_id, ability_id]]
			if flat_record is Dictionary:
				return flat_record
			return {"cooldown_remaining": maxf(0.0, float(flat_record))}
	var bindings: Variant = _status.get("cooldown_bindings", [])
	var cooldowns: Variant = _status.get("cooldowns", [])
	var guardian_slot := _roster_index(instance_id)
	if bindings is Array and cooldowns is Array:
		for index in range(mini(bindings.size(), cooldowns.size())):
			var binding: Variant = bindings[index]
			if not binding is Dictionary:
				continue
			var binding_instance := str(binding.get("roster_instance_id", ""))
			var binding_slot := int(binding.get("guardian_slot", binding.get("slot", -1)))
			if str(binding.get("ability_id", "")) == ability_id and (binding_instance == instance_id or binding_slot == guardian_slot):
				var cooldown_index := int(binding.get("cooldown_index", index))
				if cooldown_index >= 0 and cooldown_index < cooldowns.size():
					var maxima: Variant = _status.get("cooldown_max", [])
					var total := float(maxima[cooldown_index]) if maxima is Array and cooldown_index < maxima.size() else 0.0
					var remaining := maxf(0.0, float(cooldowns[cooldown_index]))
					return {"cooldown_remaining": remaining, "cooldown_max": total, "ready": remaining <= 0.01}
	var states: Variant = _status.get("guardian_states", _status.get("guardians", []))
	if states is Array:
		for guardian: Variant in states:
			if not guardian is Dictionary:
				continue
			if str(guardian.get("roster_instance_id", "")) == instance_id and str(guardian.get("signature_ability_id", "")) == ability_id:
				return {"cooldown_remaining": maxf(0.0, float(guardian.get("signature_cooldown", 0.0))), "cooldown_max": float(guardian.get("signature_cooldown_max", 0.0)), "ready": bool(guardian.get("signature_ready", false))}
	var roster_entry := _selected_roster_entry() if instance_id == _selected_instance_id else _roster_entry(instance_id)
	var local_cooldowns: Variant = roster_entry.get("cooldowns", roster_entry.get("ability_cooldowns", {}))
	if local_cooldowns is Dictionary and local_cooldowns.has(ability_id):
		var local_record: Variant = local_cooldowns[ability_id]
		if local_record is Dictionary:
			return local_record
		return {"cooldown_remaining": maxf(0.0, float(local_record))}
	return {}


func _combat_input_enabled() -> bool:
	return bool(_status.get("running", true)) and not bool(_status.get("paused", false)) and not bool(_status.get("awaiting_choice", false)) and not bool(_status.get("finished", false))


func _emergency_ready() -> bool:
	if _status.has("tree_emergency_ready"):
		return bool(_status.get("tree_emergency_ready", false))
	if _status.has("emergency_available"):
		return bool(_status.get("emergency_available", false))
	return false


func _tree_health_fraction() -> float:
	if _status.has("core"):
		var current := float(_status.get("core", 0.0))
		if current > 1.0:
			var maximum := maxf(1.0, float(_status.get("core_max", 1.0)))
			return clampf(current / maximum, 0.0, 1.0)
		return clampf(current, 0.0, 1.0)
	if _status.has("tree_health"):
		var health := float(_status.get("tree_health", 0.0))
		return clampf(health / maxf(1.0, float(_status.get("tree_health_max", 1.0))), 0.0, 1.0)
	return 1.0


func _progress_value(keys: Array[String], fallback: int) -> int:
	for key in keys:
		if _status.has(key):
			return int(_status[key])
	for state_key in ["progression_state", "progression"]:
		var progression: Variant = _status.get(state_key, {})
		if progression is Dictionary:
			for key in keys:
				if progression.has(key):
					return int(progression[key])
	return fallback


func _normalize_roster(raw_roster: Array) -> Array[Dictionary]:
	var normalized: Array[Dictionary] = []
	for raw: Variant in raw_roster:
		if normalized.size() >= MAX_VISIBLE_ROSTER:
			break
		if raw is Dictionary and not _roster_id(raw).is_empty():
			normalized.append(raw.duplicate(true))
	return normalized


func _roster_id(entry: Dictionary) -> String:
	return str(entry.get("roster_instance_id", entry.get("instance_id", "")))


func _definition_id(entry: Dictionary) -> String:
	return str(entry.get("definition_id", entry.get("unit", entry.get("hero_id", ""))))


func _unit_definition(definition_id: String) -> Dictionary:
	var direct: Variant = _unit_defs.get(definition_id, {})
	if direct is Dictionary:
		return direct
	var nested: Variant = _unit_defs.get("units", {})
	if nested is Dictionary and nested.get(definition_id, {}) is Dictionary:
		return nested[definition_id]
	return {}


func _unit_name(entry: Dictionary) -> String:
	var definition := _unit_definition(_definition_id(entry))
	return str(entry.get("name", definition.get("name", _definition_id(entry))))


func _unit_color(entry: Dictionary) -> Color:
	var definition := _unit_definition(_definition_id(entry))
	var value := str(entry.get("color", definition.get("color", "e1bf78")))
	return Color(value)


func _selected_roster_entry() -> Dictionary:
	return _roster_entry(_selected_instance_id)


func _roster_entry(instance_id: String) -> Dictionary:
	for entry: Dictionary in _roster:
		if _roster_id(entry) == instance_id:
			return entry
	return {}


func _roster_index(instance_id: String) -> int:
	for index in range(_roster.size()):
		if _roster_id(_roster[index]) == instance_id:
			return index
	return -1


func _contains_roster_id(instance_id: String) -> bool:
	return _roster_index(instance_id) >= 0


func _ensure_selection() -> void:
	if _contains_roster_id(_selected_instance_id):
		return
	_selected_instance_id = _roster_id(_roster[0]) if not _roster.is_empty() else ""


func _clear_portrait_press() -> void:
	_pressed_portrait = null
	_portrait_press_id = ""
	_portrait_press_position = Vector2.ZERO


func _clear_ability_press() -> void:
	_pressed_ability = null
	_pressed_ability_index = -1
	_ability_press_position = Vector2.ZERO
	_ability_press_elapsed = 0.0
	_ability_dragged = false
	_long_press_shown = false


func _local_pointer_position(control: Control, viewport_position: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas().affine_inverse() * viewport_position


func _circle_mask_material() -> ShaderMaterial:
	if _portrait_mask != null:
		return _portrait_mask
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() {\n vec2 p = UV - vec2(0.5);\n if (length(p) > 0.5) { discard; }\n COLOR = texture(TEXTURE, UV) * COLOR;\n}"
	_portrait_mask = ShaderMaterial.new()
	_portrait_mask.shader = shader
	return _portrait_mask


func _label(text: String, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _round_button(text: String, description: String) -> Button:
	var result := Button.new()
	result.text = text
	result.tooltip_text = description
	result.custom_minimum_size = Vector2(48, 48)
	result.add_theme_font_size_override("font_size", 17)
	result.add_theme_color_override("font_color", INK)
	result.add_theme_color_override("font_hover_color", Color.WHITE)
	result.add_theme_color_override("font_pressed_color", Color("fff0bf"))
	result.add_theme_stylebox_override("normal", _panel_style(Color("503a25", 0.94), Color("c39a5d"), 24, 1))
	result.add_theme_stylebox_override("hover", _panel_style(Color("60452a", 0.98), Color("f0d28b"), 24, 2))
	result.add_theme_stylebox_override("pressed", _panel_style(Color("2c3427", 0.98), Color("d6b46e"), 24, 2))
	result.add_theme_stylebox_override("disabled", _panel_style(Color("282b24", 0.76), Color("77664b", 0.56), 24, 1))
	return result


func _progress_bar(fill_color: Color, height: float) -> ProgressBar:
	var result := ProgressBar.new()
	result.min_value = 0.0
	result.max_value = 100.0
	result.value = 0.0
	result.show_percentage = false
	result.custom_minimum_size = Vector2(0, height)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_stylebox_override("background", _meter_track())
	result.add_theme_stylebox_override("fill", _meter_fill(fill_color))
	return result


func _meter_track() -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = Color("09130f", 0.86)
	result.set_border_width_all(1)
	result.border_color = Color("725a38", 0.72)
	result.set_corner_radius_all(6)
	return result


func _meter_fill(color: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_border_width_all(0)
	result.set_corner_radius_all(5)
	return result


func _line_style(color: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	return result


func _panel_style(background: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = background
	result.border_color = border
	result.set_border_width_all(border_width)
	result.set_corner_radius_all(radius)
	result.shadow_color = Color("06100c", 0.40)
	result.shadow_size = 5
	return result
