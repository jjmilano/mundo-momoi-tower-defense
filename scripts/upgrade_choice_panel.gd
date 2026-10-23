class_name UpgradeChoicePanel
extends Control
## Panel modal reutilizable para las tres opciones de una mejora o recompensa.

signal choose(choice_id: String, option_id: String)
signal skip(choice_id: String)

const INK := Color("f5e9ca")
const MUTED := Color("d0c4a5")
const GOLD := Color("e1bd76")
const FOREST := Color("17241d", 0.98)
const ADDON_LABELS: Dictionary = {"thorn": "Espinas", "frost": "Escarcha"}

var _choice: Dictionary = {}
var _state: Dictionary = {}
var _choice_id := ""
var _choice_signature := ""
var _vertical_layout := false
var _dim: ColorRect
var _center: CenterContainer
var _panel: PanelContainer
var _panel_margin: MarginContainer
var _content: VBoxContainer
var _heading: Label
var _subheading: Label
var _cards_scroller: ScrollContainer
var _cards_container: BoxContainer
var _skip_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shell()
	_apply_layout()
	visible = not _choice.is_empty()
	resized.connect(_on_resized)


func update_choice(choice: Dictionary, state: Dictionary) -> void:
	var next_choice := choice.duplicate(true)
	var next_state := state.duplicate(true)
	var next_id := str(next_choice.get("choice_id", next_choice.get("id", "")))
	var signature := var_to_str(next_choice) + "|" + var_to_str(next_state.get("roster_instances", []))
	if next_id == _choice_id and signature == _choice_signature and _choice == next_choice:
		_state = next_state
		return
	_choice = next_choice
	_state = next_state
	_choice_id = next_id
	_choice_signature = signature
	if is_node_ready():
		visible = not _choice.is_empty()
		_rebuild_content()
		_apply_layout()


func _build_shell() -> void:
	_dim = ColorRect.new()
	_dim.color = Color("06100d", 0.72)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)

	_panel = PanelContainer.new()
	_panel.name = "ChoiceBook"
	_panel.add_theme_stylebox_override("panel", _panel_style(FOREST, Color("b08b52"), 23, 2))
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_center.add_child(_panel)

	_panel_margin = MarginContainer.new()
	_panel_margin.add_theme_constant_override("margin_left", 18)
	_panel_margin.add_theme_constant_override("margin_right", 18)
	_panel_margin.add_theme_constant_override("margin_top", 15)
	_panel_margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(_panel_margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_panel_margin.add_child(_content)

	_heading = _label("ELIGE UNA MEJORA", 23, GOLD)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(_heading)
	_subheading = _label("Una decisión para esta incursión.", 16, MUTED)
	_subheading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subheading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subheading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(_subheading)

	_cards_scroller = ScrollContainer.new()
	_cards_scroller.name = "ChoiceCardsScroll"
	_cards_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_cards_scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_scroller.mouse_filter = Control.MOUSE_FILTER_PASS
	_content.add_child(_cards_scroller)

	_skip_button = Button.new()
	_skip_button.name = "SkipChoice"
	_skip_button.text = "Omitir esta elección"
	_skip_button.custom_minimum_size.y = 48.0
	_skip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skip_button.add_theme_font_size_override("font_size", 16)
	_skip_button.add_theme_color_override("font_color", INK)
	_skip_button.add_theme_stylebox_override("normal", _button_style(Color("312b20"), Color("8c754c"), 13, 1))
	_skip_button.add_theme_stylebox_override("hover", _button_style(Color("403622"), Color("d5b573"), 13, 2))
	_skip_button.add_theme_stylebox_override("pressed", _button_style(Color("263429"), Color("d5b573"), 13, 2))
	_skip_button.pressed.connect(_skip_choice)
	_content.add_child(_skip_button)
	_rebuild_content()


func _on_resized() -> void:
	if not is_instance_valid(_panel):
		return
	var next_vertical := size.x < 780.0
	if next_vertical != _vertical_layout:
		_vertical_layout = next_vertical
		_rebuild_cards()
	_apply_layout()


func _apply_layout() -> void:
	if not is_instance_valid(_panel):
		return
	var next_vertical := size.x < 780.0
	if next_vertical != _vertical_layout:
		_vertical_layout = next_vertical
		_rebuild_cards()
	var panel_width := minf(maxf(size.x - (16.0 if _vertical_layout else 24.0), 0.0), 1040.0)
	var panel_height := minf(maxf(size.y - 16.0, 0.0), 780.0) if _vertical_layout else 356.0
	_panel.custom_minimum_size = Vector2(panel_width, panel_height)
	_panel.size = _panel.custom_minimum_size
	if is_instance_valid(_panel_margin):
		_panel_margin.add_theme_constant_override("margin_left", 10 if _vertical_layout else 18)
		_panel_margin.add_theme_constant_override("margin_right", 10 if _vertical_layout else 18)
		_panel_margin.add_theme_constant_override("margin_top", 12 if _vertical_layout else 15)
		_panel_margin.add_theme_constant_override("margin_bottom", 12 if _vertical_layout else 14)
	_heading.add_theme_font_size_override("font_size", 18 if _vertical_layout else 23)
	_subheading.add_theme_font_size_override("font_size", 14 if _vertical_layout else 16)
	_cards_scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if _vertical_layout else ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroller.custom_minimum_size = Vector2(0, 0) if _vertical_layout else Vector2(0, 238)
	if is_instance_valid(_cards_container):
		_cards_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cards_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if is_instance_valid(_cards_container):
		for raw: Variant in _cards_container.get_children():
			var card := raw as Button
			if card == null:
				continue
			card.custom_minimum_size = Vector2(0, 240) if _vertical_layout else Vector2(230, 234)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _rebuild_content() -> void:
	if not is_instance_valid(_content):
		return
	if _choice.is_empty():
		if is_instance_valid(_cards_container):
			_cards_container.queue_free()
			_cards_container = null
		return
	var source := str(_choice.get("source", ""))
	var level := int(_choice.get("level", 0))
	var wave := int(_choice.get("wave_index", 0))
	if source in ["level", "level_up", "run_level"]:
		_heading.text = "NIVEL %d · ELEGÍ UNA CARTA" % level if level > 0 else "ELIGE UNA MEJORA"
		_subheading.text = "Tres mejoras para esta incursión; elige qué potencia el escuadrón."
	elif source in ["wave", "wave_reward", "intermission"]:
		_heading.text = "RECOMPENSA DE OLEADA %d" % wave if wave > 0 else "RECOMPENSA DE OLEADA"
		_subheading.text = "Elige una mejora para seguir resistiendo junto al árbol."
	else:
		_heading.text = "ELIGE UNA MEJORA"
		_subheading.text = "Tres caminos; una decisión para esta incursión."
	_skip_button.disabled = _choice_id.is_empty()
	_rebuild_cards()


func _rebuild_cards() -> void:
	if not is_instance_valid(_cards_scroller):
		return
	if is_instance_valid(_cards_container):
		_cards_container.queue_free()
	var options: Variant = _choice.get("options", [])
	if _vertical_layout:
		var column := VBoxContainer.new()
		column.name = "ChoiceCardsVertical"
		column.add_theme_constant_override("separation", 9)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_cards_container = column
	else:
		var row := HBoxContainer.new()
		row.name = "ChoiceCardsHorizontal"
		row.add_theme_constant_override("separation", 10)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_cards_container = row
	_cards_scroller.add_child(_cards_container)
	if not options is Array:
		return
	var card_count := 0
	for raw: Variant in options:
		if raw is Dictionary:
			_cards_container.add_child(_make_choice_card(raw))
			card_count += 1
			if card_count >= 3:
				break
	_apply_layout()


func _make_choice_card(option: Dictionary) -> Button:
	var option_id := str(option.get("option_id", option.get("id", "")))
	var card := Button.new()
	card.name = "Option_" + option_id.validate_node_name()
	card.custom_minimum_size = Vector2(230, 234) if not _vertical_layout else Vector2(0, 240)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.clip_contents = true
	card.add_theme_stylebox_override("normal", _button_style(Color("30271f", 0.98), Color("977746"), 17, 1))
	card.add_theme_stylebox_override("hover", _button_style(Color("3c3324", 1.0), Color("e4bd73"), 17, 2))
	card.add_theme_stylebox_override("pressed", _button_style(Color("27362b", 1.0), Color("e4bd73"), 17, 2))
	card.add_theme_stylebox_override("focus", _button_style(Color("30271f", 0.98), Color("e4bd73"), 17, 2))
	card.pressed.connect(_choose_option.bind(_choice_id, option_id))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8 if _vertical_layout else 12)
	margin.add_theme_constant_override("margin_right", 8 if _vertical_layout else 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)
	var details := VBoxContainer.new()
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 5)
	margin.add_child(details)

	var title := _label(str(option.get("name", "Mejora")), 18, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(title)
	var recipient := _label("DESTINATARIO · " + _recipient_name(option), 16, GOLD)
	recipient.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipient.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(recipient)
	var effect_text := str(option.get("effect_text", option.get("description", "Efecto no especificado.")))
	var effect := _label("EFECTO · " + effect_text, 16 if not _vertical_layout else 15, INK)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(effect)
	var reach := _label("RANGO · " + _range_text(option), 16 if not _vertical_layout else 15, MUTED)
	reach.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reach.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(reach)
	var prompt := _label("Toca para elegir", 16, GOLD)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(prompt)
	return card


func _recipient_name(option: Dictionary) -> String:
	var explicit := str(option.get("recipient_name", option.get("target_name", "")))
	if explicit in ["Árbol", "Escuadrón"]:
		return explicit
	var instance_id := str(option.get("target_instance_id", ""))
	var definition_id := str(option.get("target_definition_id", ""))
	var scope := str(option.get("recipient_scope", "")).to_lower()
	if scope.is_empty():
		scope = str(option.get("effect_scope", "")).to_lower()
	if scope == "squad" or instance_id == "squad":
		return "Escuadrón"
	if scope == "tree" or instance_id == "tree":
		return "Árbol"
	if scope == "addon":
		var addon_id := definition_id
		if addon_id.is_empty():
			for candidate_value: Variant in ADDON_LABELS.keys():
				var candidate := str(candidate_value)
				if instance_id == candidate or instance_id.contains(":" + candidate + ":") or instance_id.ends_with(":" + candidate):
					addon_id = candidate
					break
		if ADDON_LABELS.has(addon_id):
			return str(ADDON_LABELS[addon_id])
		return explicit if not explicit.is_empty() and not explicit.begins_with("run:addon:") else "Amuleto equipado"
	if instance_id.is_empty() and definition_id.is_empty():
		return explicit if not explicit.is_empty() else "Todo el escuadrón"
	var roster: Variant = _state.get("roster_instances", _state.get("roster", []))
	if roster is Array:
		for raw: Variant in roster:
			if not raw is Dictionary:
				continue
			var entry: Dictionary = raw
			var entry_id := str(entry.get("roster_instance_id", entry.get("instance_id", "")))
			var entry_definition := str(entry.get("definition_id", entry.get("unit", "")))
			if (not instance_id.is_empty() and entry_id == instance_id) or (instance_id.is_empty() and entry_definition == definition_id):
				return _definition_name(entry_definition, entry)
		var fallback_definition := definition_id
		if fallback_definition.is_empty():
			for raw: Variant in roster:
				if raw is Dictionary and str(raw.get("roster_instance_id", raw.get("instance_id", ""))) == instance_id:
					fallback_definition = str(raw.get("definition_id", raw.get("unit", "")))
					break
		if not fallback_definition.is_empty():
			return _definition_name(fallback_definition, {})
	return explicit if not explicit.is_empty() else "Guardián asignado"


func _range_text(option: Dictionary) -> String:
	for key in ["range_text", "scope_text", "target_scope_text", "range_label"]:
		var value := str(option.get(key, ""))
		if not value.is_empty():
			return value
	var raw_range: Variant = option.get("range", null)
	if raw_range != null and str(raw_range) != "":
		return str(raw_range)
	var scope := str(option.get("recipient_scope", "")).to_lower()
	if scope.is_empty():
		scope = str(option.get("effect_scope", "")).to_lower()
	if scope in ["squad", "all_guardians", "all_units"]:
		return "Todo el escuadrón"
	if scope == "tree":
		return "Solo el árbol"
	if scope == "addon":
		return "Amuleto equipado"
	if scope == "unit" and not str(option.get("target_instance_id", "")).is_empty():
		return "Solo este guardián"
	if scope == "unit" and not str(option.get("target_definition_id", "")).is_empty():
		return "Todas las copias de ese guardián"
	if not str(option.get("target_instance_id", "")).is_empty():
		return "Solo este guardián"
	if not str(option.get("target_definition_id", "")).is_empty():
		return "Todas las copias de ese guardián"
	return "Todo el escuadrón"


func _definition_name(definition_id: String, entry: Dictionary) -> String:
	var explicit := str(entry.get("name", ""))
	if not explicit.is_empty():
		return explicit
	var definitions: Variant = _state.get("unit_defs", _state.get("units", {}))
	if definitions is Dictionary:
		var unit: Variant = definitions.get(definition_id, {})
		if unit is Dictionary and not str(unit.get("name", "")).is_empty():
			return str(unit["name"])
	return definition_id if not definition_id.is_empty() else "Guardián"


func _choose_option(choice_id: String, option_id: String) -> void:
	if choice_id.is_empty() or option_id.is_empty():
		return
	choose.emit(choice_id, option_id)


func _skip_choice() -> void:
	if _choice_id.is_empty():
		return
	skip.emit(_choice_id)


func _label(text: String, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _button_style(background: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = background
	result.border_color = border
	result.set_border_width_all(width)
	result.set_corner_radius_all(radius)
	result.shadow_color = Color("08110d", 0.48)
	result.shadow_size = 4
	return result


func _panel_style(background: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var result := _button_style(background, border, radius, width)
	result.shadow_size = 7
	return result
