extends RefCounted
## Presentación del refugio superpuesta al claro. El mundo y la cámara los aporta main.gd.

const EquipmentArt = preload("res://scripts/equipment_art.gd")
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const GEAR_IDS: Array[String] = ["balanced", "swift", "focus"]
const SECTORS: Array[String] = ["Norte", "Este", "Sur", "Oeste"]
const HERO_NAMES: Dictionary = {"archer": "Vigía", "mage": "Tejedor", "sentinel": "Paladín"}
const GEAR_TABS: Dictionary = {"balanced": "Equilibrado", "swift": "Ligero", "focus": "Contundente"}
const TALENT_IDS: Dictionary = {"archer": ["precision", "volley"], "mage": ["roots", "burst"], "sentinel": ["shield", "repair"]}

const INK: Color = Color("302d23")
const MUTED: Color = Color("5d5848")
const PAPER: Color = Color("e8dab4")
const PAPER_LIGHT: Color = Color("f2e8cb")
const PAPER_SHADE: Color = Color("d9c99e")
const WOOD: Color = Color("352a1e")
const WOOD_LIGHT: Color = Color("493923")
const GOLD: Color = Color("d7b663")
const BRASS: Color = Color("8c713b")
const MOSS: Color = Color("3f633f")
const MOSS_DARK: Color = Color("294832")
const ERROR_INK: Color = Color("873d2f")

var _app: Control
var _root: Control
var _body: VBoxContainer
var _mobile_sheet: bool = false


func build(app: Control) -> void:
	_app = app
	var content_value: Variant = app.get("content")
	if not content_value is Control:
		return
	var content: Control = content_value
	var viewport: Vector2 = app.get_viewport_rect().size
	_mobile_sheet = bool(_read("portrait", false))

	# The map remains the full-screen surface; these legacy shell rows no longer take space.
	var header: Variant = _read("global_header")
	if is_instance_valid(header):
		header.hide()
	var notice: Variant = _read("notice_label")
	if is_instance_valid(notice):
		notice.hide()
	content.add_theme_constant_override("separation", 0)

	_root = Control.new()
	_root.name = "RefugeUI"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.z_index = 100
	_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_root)
	var map_stage: Control = Control.new()
	map_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_stage.clip_contents = true
	_root.add_child(map_stage)
	map_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var preview = load("res://scripts/battle.gd").new()
	_app.hub_world = preview
	map_stage.add_child(preview)
	preview.setup({"team": _app.selected_team.duplicate(), "talents": _app.talents.duplicate(), "defender_sectors": _app._formation_array(), "equipment": _app.equipment.duplicate(), "defense_mode": _app.defense_mode, "mobile_defenders": _app.mobile_defenders, "tree_addons": _app.tree_addons})
	preview.visual.preview_mode = true
	preview.set_reduced_motion(_app.reduced_motion)
	map_stage.resized.connect(_app._resize_hub.bind(map_stage))
	_app._resize_hub.call_deferred(map_stage)
	_build_top_bar(viewport)
	_build_information_panel(viewport)


func _build_top_bar(viewport: Vector2) -> void:
	var title_panel: PanelContainer = PanelContainer.new()
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 9, 4 if _mobile_sheet else 8))
	_root.add_child(title_panel)
	var title_stack: VBoxContainer = VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 0)
	title_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(title_stack)
	title_stack.add_child(_label("Refugio del claro", 16 if _mobile_sheet else 20, PAPER_LIGHT))
	title_stack.add_child(_label("MUNDO MOMOI", 10, GOLD))

	if _mobile_sheet:
		var title_width: float = clampf(viewport.x - 176.0, 106.0, 178.0)
		_place(title_panel, 0.0, 0.0, 0.0, 0.0, 10.0, 60.0, 10.0 + title_width, 104.0)
	else:
		_place(title_panel, 0.0, 0.0, 0.0, 0.0, 16.0, 10.0, 244.0, 68.0)

	var nav_panel: PanelContainer = PanelContainer.new()
	nav_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	nav_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 10, 2))
	_root.add_child(nav_panel)
	var nav: HBoxContainer = HBoxContainer.new()
	nav.add_theme_constant_override("separation", 5)
	nav_panel.add_child(nav)
	for entry: Array in [["tree", "Mi árbol"], ["team", "Guardianes"], ["armory", "Armería"]]:
		var page_id: String = str(entry[0])
		var active: bool = str(_read("hub_page", "tree")) == page_id
		var tab: Button = _action_button(str(entry[1]), _open_page.bind(page_id), "nav_active" if active else "nav")
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(0, 44)
		tab.add_theme_font_size_override("font_size", 12 if _mobile_sheet else 14)
		nav.add_child(tab)
	if _mobile_sheet:
		_place(nav_panel, 0.0, 0.0, 1.0, 0.0, 10.0, 10.0, -10.0, 58.0)
	else:
		var nav_width: float = minf(440.0, viewport.x - 500.0)
		_place(nav_panel, 0.5, 0.0, 0.5, 0.0, -nav_width * 0.5, 12.0, nav_width * 0.5, 62.0)

	var wallet_panel: PanelContainer = PanelContainer.new()
	wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 9, 4 if _mobile_sheet else 7))
	_root.add_child(wallet_panel)
	var wallet_stack: VBoxContainer = VBoxContainer.new()
	wallet_stack.add_theme_constant_override("separation", 0)
	wallet_stack.add_child(_label("%d luz" % _light_total(), 17, GOLD))
	wallet_stack.add_child(_label("DISPONIBLE", 9, PAPER_LIGHT))
	wallet_panel.add_child(wallet_stack)
	if _mobile_sheet:
		_place(wallet_panel, 1.0, 0.0, 1.0, 0.0, -158.0, 60.0, -62.0, 104.0)
	else:
		_place(wallet_panel, 1.0, 0.0, 1.0, 0.0, -210.0, 10.0, -86.0, 68.0)

	var help_button: Button = _action_button("Ayuda", _invoke.bind("_show_help", []), "nav")
	help_button.tooltip_text = "Cómo jugar"
	help_button.custom_minimum_size = Vector2(64.0, 44.0)
	help_button.add_theme_font_size_override("font_size", 12)
	_root.add_child(help_button)
	if _mobile_sheet:
		help_button.custom_minimum_size.x = 46.0
		_place(help_button, 1.0, 0.0, 1.0, 0.0, -56.0, 60.0, -10.0, 104.0)
	else:
		_place(help_button, 1.0, 0.0, 1.0, 0.0, -78.0, 12.0, -10.0, 66.0)


func _build_information_panel(viewport: Vector2) -> void:
	var outer: PanelContainer = PanelContainer.new()
	outer.name = "RefugeInformationPanel"
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	outer.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 12, 8))
	_root.add_child(outer)
	if _mobile_sheet:
		_place(outer, 0.0, 0.58, 1.0, 1.0, 8.0, 0.0, -8.0, -8.0)
	else:
		var panel_width: float = minf(368.0, maxf(316.0, viewport.x * 0.30))
		_place(outer, 0.0, 0.0, 0.0, 1.0, 16.0, 82.0, 16.0 + panel_width, -14.0)

	var paper: PanelContainer = PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.add_theme_stylebox_override("panel", _frame_style(PAPER, Color("ad9865"), 8, 13))
	outer.add_child(paper)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel_layout: VBoxContainer = VBoxContainer.new()
	panel_layout.add_theme_constant_override("separation", 7)
	paper.add_child(panel_layout)
	panel_layout.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 9)
	scroll.add_child(_body)
	if _mobile_sheet:
		var sticky_play: Button = _action_button("Entrenar · " + _mode_name(str(_read("defense_mode", "tree"))), _invoke.bind("_begin_mode", [false]), "primary")
		sticky_play.custom_minimum_size.y = 46
		sticky_play.disabled = _team().size() != 2
		panel_layout.add_child(sticky_play)

	var message: String = str(_read("hub_message", ""))
	if not message.is_empty():
		var status: Label = _paragraph(message, 14, ERROR_INK if _looks_like_error(message) else MOSS_DARK)
		status.max_lines_visible = 2
		status.tooltip_text = message
		_body.add_child(status)

	match str(_read("hub_page", "tree")):
		"team": _build_guardians_page()
		"armory": _build_armory_page()
		_: _build_tree_page()
	_add_settings()


func _build_tree_page() -> void:
	_page_heading("Mi árbol", "Elige cómo defender el claro.")
	var wins: int = int(_expedition_data().get("victories", 0))
	_body.add_child(_paragraph("%d victoria%s · el mapa conserva la pareja que preparaste." % [wins, "" if wins == 1 else "s"], 14, MUTED))
	_add_divider(_body)
	_body.add_child(_label("Modo de defensa", 18, INK))
	var modes: HBoxContainer = HBoxContainer.new()
	modes.add_theme_constant_override("separation", 7)
	_body.add_child(modes)
	var active_mode: String = str(_read("defense_mode", "tree"))
	modes.add_child(_mode_button("wall", "Anillo", "Cuatro muros y el cristal central.", active_mode == "wall"))
	modes.add_child(_mode_button("tree", "Árbol sin muros", "Un núcleo expuesto; 600 de vida provisionales.", active_mode == "tree"))
	_body.add_child(_action_button("Guardia móvil · " + ("sí" if bool(_read("mobile_defenders", true)) else "no"), _invoke.bind("_toggle_defense_feature", ["mobile"]), "quiet"))
	_body.add_child(_paragraph("Los aliados se acercan a amenazas dentro de su zona y regresan a su puesto. Sus poderes siguen eligiendo objetivo automáticamente.", 14, MUTED))
	_body.add_child(_action_button("Brotes defensores · " + ("sí" if bool(_read("tree_addons", true)) else "no"), _invoke.bind("_toggle_defense_feature", ["addons"]), "quiet"))
	_body.add_child(_paragraph("Dos brotes disparan solos a enemigos aleatorios dentro de su mitad norte o sur. No consumen luz.", 14, MUTED))
	_body.add_child(_paragraph("La incursión usa el mismo encuentro. La recompensa de 15 luz por victoria sigue en evaluación.", 14, MUTED))
	_add_divider(_body)
	_body.add_child(_label("Pareja actual", 18, INK))
	_body.add_child(_paragraph(_team_summary(), 15, MOSS_DARK))
	var training: Button = _action_button("Entrenar · %s" % _mode_name(active_mode), _invoke.bind("_begin_mode", [false]), "primary")
	training.disabled = _team().size() != 2
	if not _mobile_sheet:
		_body.add_child(training)
	else:
		training.free()
	var expedition: Variant = _read("expedition")
	var incursion: Button = _action_button("Incursión · +15 luz si ganas", _invoke.bind("_begin_mode", [true]), "secondary")
	incursion.disabled = _team().size() != 2 or (is_instance_valid(expedition) and bool(expedition.get("read_only")))
	_body.add_child(incursion)
	if _team().size() != 2:
		_body.add_child(_paragraph("Elige dos guardianes antes de entrenar o salir de incursión.", 14, MUTED))
	elif is_instance_valid(expedition) and bool(expedition.get("read_only")):
		_body.add_child(_paragraph("El guardado está protegido; puedes entrenar sin registrar una recompensa.", 14, ERROR_INK))
	_body.add_child(_action_button("Reconocer la incursión", _invoke.bind("_show_encounter_brief", []), "quiet"))


func _mode_button(mode: String, title: String, detail: String, active: bool) -> Button:
	var button: Button = Button.new()
	button.text = title + (" · activo" if active else "")
	button.custom_minimum_size = Vector2(0, 94)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	button.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var selected: bool = active or state == "pressed"
		var background: Color = Color("dbe5c5") if selected else PAPER_LIGHT
		if state == "hover":
			background = Color("e1e6c8")
		button.add_theme_stylebox_override(state, _frame_style(background, MOSS if selected else Color("b3a579"), 8, 8))
	button.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 8, 0))
	button.pressed.connect(_select_mode.bind(mode))
	var stack: VBoxContainer = VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_theme_constant_override("separation", 3)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stack)
	stack.add_child(_label(title, 16, MOSS_DARK if active else INK))
	stack.add_child(_paragraph(detail, 13, MUTED))
	if active:
		stack.add_child(_label("ACTIVO", 9, MOSS))
	return button


func _build_guardians_page() -> void:
	_page_heading("Guardianes", "Elige la pareja y prepara cada rol.")
	_build_hero_picker()
	_add_divider(_body)
	_build_team_slots()
	_add_divider(_body)
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	var info: Dictionary = _hero_info(hero_id)
	var hero_name: String = str(info.get("name", HERO_NAMES[hero_id]))
	_body.add_child(_label(hero_name, 24, INK))
	_body.add_child(_label(str(info.get("tag", "GUARDIÁN")), 11, MOSS))
	_body.add_child(_paragraph(str(info.get("description", "")), 15, MUTED))

	var in_team: bool = hero_id in _team()
	var team_action: Button = _action_button("Quitar de la pareja" if in_team else "Añadir a la pareja", _invoke.bind("_toggle_unit", [hero_id]), "secondary" if in_team else "primary")
	team_action.disabled = not in_team and _team().size() >= 2
	_body.add_child(team_action)

	_add_divider(_body)
	_body.add_child(_label("Ataque y equipo", 18, INK))
	var equipped_id: String = _equipped_id(hero_id)
	var equipped: Dictionary = _gear_info(equipped_id)
	var owned: bool = equipped_id in _owned_gear()
	var stat_line: String = _attack_line(hero_id, equipped_id)
	_body.add_child(_paragraph("%s · %s%s" % [str(equipped.get("name", "Equipo equilibrado")), stat_line, " · prueba temporal" if not owned else ""], 14, MUTED))
	_body.add_child(_action_button("Ver opciones en la Armería", _open_page.bind("armory"), "quiet"))

	_add_divider(_body)
	_body.add_child(_label("Poderes", 18, INK))
	var skills: Array = info.get("skills", [])
	for index: int in range(skills.size()):
		var skill: Dictionary = skills[index]
		_body.add_child(_label(str(skill.get("name", "Poder")) + " · %d s" % int(skill.get("cooldown", 0)), 15, INK))
		_body.add_child(_paragraph(str(skill.get("description", "")), 14, MUTED))
		if index < skills.size() - 1:
			_add_hairline(_body)

	_add_divider(_body)
	_body.add_child(_label("Talento", 18, INK))
	var talent_defs: Array = info.get("talents", [])
	var option_defs: Array = TALENT_IDS.get(hero_id, [])
	var current_talents: Variant = _read("talents", {})
	for index: int in range(talent_defs.size()):
		var talent: Dictionary = talent_defs[index]
		var option_id: String = str(option_defs[index][0]) if index < option_defs.size() else ""
		var selected: bool = current_talents is Dictionary and str(current_talents.get(hero_id, "")) == option_id
		var talent_name: String = str(talent.get("name", "Talento"))
		var talent_button: Button = _action_button(("Activo · " if selected else "Elegir · ") + talent_name, _invoke.bind("_set_talent", [index, hero_id]), "selected" if selected else "quiet")
		talent_button.tooltip_text = str(talent.get("description", ""))
		_body.add_child(talent_button)
		_body.add_child(_paragraph(str(talent.get("description", "")), 14, MOSS_DARK if selected else MUTED))

	_add_divider(_body)
	var formation_title: Label = _label("Prioridad inicial", 18, INK)
	_body.add_child(formation_title)
	var formation_row: HBoxContainer = HBoxContainer.new()
	formation_row.add_theme_constant_override("separation", 8)
	_body.add_child(formation_row)
	var formation_label: Label = _label("Frente", 14, MUTED)
	formation_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	formation_row.add_child(formation_label)
	var position_select: OptionButton = OptionButton.new()
	position_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	position_select.custom_minimum_size.y = 44
	for sector: String in SECTORS:
		position_select.add_item(sector)
	position_select.select(clampi(int(_read("formation", {}).get(hero_id, 0)), 0, SECTORS.size() - 1))
	position_select.item_selected.connect(_set_formation.bind(hero_id))
	_style_option_button(position_select)
	formation_row.add_child(position_select)

	var mode: String = str(_read("defense_mode", "tree"))
	var training: Button = _action_button("Entrenar · %s" % _mode_name(mode), _invoke.bind("_begin_mode", [false]), "primary")
	training.disabled = _team().size() != 2
	if not _mobile_sheet:
		_body.add_child(training)
	else:
		training.free()


func _build_hero_picker() -> void:
	var picker: HBoxContainer = HBoxContainer.new()
	picker.add_theme_constant_override("separation", 5)
	_body.add_child(picker)
	var inspected: String = _valid_hero(str(_read("inspected_hero", "archer")))
	for hero_id: String in HEROES:
		var info: Dictionary = _hero_info(hero_id)
		var member_index: int = _team().find(hero_id)
		var state_text: String = "Puesto %d" % (member_index + 1) if member_index >= 0 else "Disponible"
		var card: Button = Button.new()
		card.text = str(info.get("name", HERO_NAMES[hero_id]))
		card.tooltip_text = "%s · %s" % [card.text, state_text]
		card.custom_minimum_size = Vector2(0, 116)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_color_override("font_color", Color(0, 0, 0, 0))
		card.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
		var selected: bool = hero_id == inspected
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var bg: Color = Color("dce4c5") if selected else PAPER_LIGHT
			if state == "hover":
				bg = Color("e5dfbf")
			card.add_theme_stylebox_override(state, _frame_style(bg, MOSS if selected else Color("b7a981"), 7, 5))
		card.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 7, 0))
		card.pressed.connect(_inspect_hero.bind(hero_id))
		var stack: VBoxContainer = VBoxContainer.new()
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_theme_constant_override("separation", 1)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stack)
		var face: Control = _app.call("_portrait", hero_id, Vector2(70, 74))
		face.custom_minimum_size = Vector2(64, 72)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(face)
		stack.add_child(_label(str(info.get("name", HERO_NAMES[hero_id])), 13, INK))
		stack.add_child(_label(state_text, 9, MOSS if member_index >= 0 else MUTED))
		picker.add_child(card)


func _build_team_slots() -> void:
	_body.add_child(_label("Puestos de la pareja", 18, INK))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_body.add_child(row)
	var team: Array = _team()
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	for slot: int in range(2):
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 4)
		row.add_child(column)
		column.add_child(_label("PUESTO %d" % (slot + 1), 10, MUTED))
		if slot < team.size():
			var member: String = str(team[slot])
			var remove: Button = _action_button("%s · Quitar" % str(_hero_info(member).get("name", HERO_NAMES.get(member, member))), _invoke.bind("_toggle_unit", [member]), "slot")
			remove.tooltip_text = "Retirar del puesto %d" % (slot + 1)
			column.add_child(remove)
		elif slot == team.size():
			var add: Button = _action_button("Añadir %s" % str(_hero_info(hero_id).get("name", HERO_NAMES[hero_id])), _invoke.bind("_toggle_unit", [hero_id]), "quiet")
			add.disabled = hero_id in team
			add.tooltip_text = "Elige un guardián distinto arriba" if hero_id in team else "Añadir al puesto %d" % (slot + 1)
			column.add_child(add)
		else:
			var waiting: Button = _action_button("Vacante", Callable(), "quiet")
			waiting.disabled = true
			waiting.tooltip_text = "Primero completa el puesto anterior"
			column.add_child(waiting)


func _build_armory_page() -> void:
	_page_heading("Armería", "Cambia el impacto y el ritmo del ataque automático.")
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)
	var selected_gear: String = _selected_gear(hero_id)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	_body.add_child(tabs)
	for gear_id: String in GEAR_IDS:
		var active: bool = gear_id == selected_gear
		var tab: Button = _action_button(str(GEAR_TABS[gear_id]), _select_gear.bind(hero_id, gear_id), "tab_active" if active else "tab")
		tab.custom_minimum_size = Vector2(0.0, 44.0)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 11)
		tabs.add_child(tab)

	_add_divider(_body)
	var item: Dictionary = _gear_info(selected_gear)
	var hero_info: Dictionary = _hero_info(hero_id)
	var equipped: bool = _equipped_id(hero_id) == selected_gear
	var owned: bool = selected_gear in _owned_gear()
	var item_header: HBoxContainer = HBoxContainer.new()
	item_header.add_theme_constant_override("separation", 10)
	item_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(item_header)
	var illustration: Control = EquipmentArt.new()
	illustration.hero_id = hero_id
	illustration.gear_id = selected_gear
	illustration.custom_minimum_size = Vector2(118, 142)
	illustration.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	illustration.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	item_header.add_child(illustration)
	var item_intro: VBoxContainer = VBoxContainer.new()
	item_intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_intro.add_theme_constant_override("separation", 5)
	item_header.add_child(item_intro)
	item_intro.add_child(_paragraph(str(item.get("name", "Equipo")), 20, INK))
	item_intro.add_child(_label("%s · %s" % [str(hero_info.get("name", HERO_NAMES[hero_id])), "EQUIPADO" if equipped else ("DESBLOQUEADO" if owned else "SIN DESBLOQUEAR")], 10, MOSS if equipped or owned else MUTED))
	item_intro.add_child(_paragraph(str(item.get("description", "")), 14, MUTED))

	_add_divider(_body)
	_body.add_child(_label("En este guardián", 17, INK))
	_body.add_child(_paragraph(_attack_line(hero_id, selected_gear), 17, MOSS_DARK))
	_body.add_child(_paragraph("Daño por impacto e intervalo calculados desde las estadísticas base de %s y los multiplicadores de equipo. No alteran los poderes; el daño por segundo nominal no contempla alcance ni sobre-daño." % str(hero_info.get("name", HERO_NAMES[hero_id])), 13, MUTED))

	if not owned:
		var light: int = _light_total()
		var cost: int = int(item.get("cost", 0))
		var expedition: Variant = _read("expedition")
		var read_only: bool = is_instance_valid(expedition) and bool(expedition.get("read_only"))
		var buy: Button = _action_button("Desbloquear · %d luz" % cost, _invoke.bind("_buy_gear", [selected_gear]), "secondary")
		buy.disabled = cost <= 0 or light < cost or read_only
		_body.add_child(buy)
		if light < cost and not read_only:
			_body.add_child(_paragraph("Te faltan %d luz. También puedes probar este equipo gratis en entrenamiento." % (cost - light), 14, MUTED))
		elif read_only:
			_body.add_child(_paragraph("El guardado está protegido; las compras están suspendidas.", 14, ERROR_INK))
	var equip: Button = _action_button("Ya equipado" if equipped else ("Equipar en la pareja" if owned else "Probar gratis · solo en entrenamiento"), Callable() if equipped else _invoke.bind("_equip_gear", [selected_gear]), "primary" if not equipped else "quiet")
	equip.disabled = equipped or (owned and _is_read_only())
	_body.add_child(equip)
	if not owned:
		_body.add_child(_paragraph("El ensayo cambia la build local y se conserva solo para entrenamiento hasta desbloquearlo.", 13, MUTED))


func _build_armory_hero_select(hero_id: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var label: Label = _label("Preparar a", 14, MUTED)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var selector: OptionButton = OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.custom_minimum_size.y = 44
	for candidate: String in HEROES:
		selector.add_item(str(_hero_info(candidate).get("name", HERO_NAMES[candidate])))
	selector.select(HEROES.find(hero_id))
	selector.item_selected.connect(_select_armory_hero)
	_style_option_button(selector)
	row.add_child(selector)


func _add_settings() -> void:
	_add_divider(_body)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_body.add_child(row)
	var sound_text: String = "Sonido · %s" % ("no" if bool(_read("muted", false)) else "sí")
	var sound: Button = _action_button(sound_text, _toggle_sound_and_refresh, "quiet")
	sound.custom_minimum_size.y = 44
	row.add_child(sound)
	var motion_text: String = "Movimiento · %s" % ("mínimo" if bool(_read("reduced_motion", false)) else "suave")
	var motion: Button = _action_button(motion_text, _toggle_motion_and_refresh, "quiet")
	motion.custom_minimum_size.y = 44
	row.add_child(motion)


func _page_heading(title: String, subtitle: String) -> void:
	_body.add_child(_label(title, 25, INK))
	_body.add_child(_paragraph(subtitle, 15, MUTED))


func _attack_line(hero_id: String, gear_id: String) -> String:
	var info: Dictionary = _hero_info(hero_id)
	var gear: Dictionary = _gear_info(gear_id)
	var damage: float = float(info.get("damage", 0.0)) * float(gear.get("damage_multiplier", 1.0))
	var interval: float = float(info.get("interval", 1.0)) * float(gear.get("interval_multiplier", 1.0))
	var dps: float = damage / maxf(interval, 0.01)
	return "%0.1f de daño por impacto · cada %0.2f s · %0.1f daño/s nominal" % [damage, interval, dps]


func _team_summary() -> String:
	var team: Array = _team()
	if team.is_empty():
		return "Todavía no hay guardianes elegidos. Entra en Guardianes y ocupa los dos puestos."
	var descriptions: Array[String] = []
	for hero_value: Variant in team:
		var hero_id: String = str(hero_value)
		var gear: Dictionary = _gear_info(_equipped_id(hero_id))
		descriptions.append("%s · %s" % [str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id))), str(gear.get("name", "Equipo equilibrado"))])
	return " / ".join(descriptions)


func _mode_name(mode: String) -> String:
	return "Árbol sin muros" if mode == "tree" else "Anillo"


func _light_total() -> int:
	return int(_expedition_data().get("light", 0))


func _team() -> Array:
	var value: Variant = _read("selected_team", [])
	return value if value is Array else []


func _expedition_data() -> Dictionary:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return {}
	var data: Variant = expedition.get("data")
	return data if data is Dictionary else {}


func _hero_info(hero_id: String) -> Dictionary:
	var units: Variant = _read("unit_info", {})
	if units is Dictionary:
		var info: Variant = units.get(hero_id, {})
		return info if info is Dictionary else {}
	return {}


func _gear_info(gear_id: String) -> Dictionary:
	var definitions: Variant = _read("gear_defs", {})
	if definitions is Dictionary:
		var item: Variant = definitions.get(gear_id, {})
		return item if item is Dictionary else {}
	return {}


func _owned_gear() -> Array:
	var owned: Variant = _expedition_data().get("owned", [])
	return owned if owned is Array else []


func _equipped_id(hero_id: String) -> String:
	var current: Variant = _read("equipment", {})
	if current is Dictionary:
		var gear_id: String = str(current.get(hero_id, "balanced"))
		return gear_id if GEAR_IDS.has(gear_id) else "balanced"
	return "balanced"


func _selected_gear(hero_id: String) -> String:
	var key: String = "refuge_gear_tab_%s" % hero_id
	var selected: String = str(_app.get_meta(key, _equipped_id(hero_id)))
	return selected if GEAR_IDS.has(selected) else "balanced"


func _is_read_only() -> bool:
	var expedition: Variant = _read("expedition")
	return is_instance_valid(expedition) and bool(expedition.get("read_only"))


func _valid_hero(hero_id: String) -> String:
	return hero_id if HEROES.has(hero_id) else HEROES[0]


func _read(property: String, fallback: Variant = null) -> Variant:
	if not is_instance_valid(_app):
		return fallback
	var value: Variant = _app.get(property)
	return fallback if value == null else value


func _invoke(method: String, args: Array = []) -> void:
	if is_instance_valid(_app) and _app.has_method(method):
		_app.callv(method, args)


func _open_page(page: String) -> void:
	_app.set("hub_page", page)
	_refresh_hub()


func _refresh_hub(message: String = "") -> void:
	if is_instance_valid(_app) and _app.has_method("show_hub"):
		_app.call("show_hub", message)


func _inspect_hero(hero_id: String) -> void:
	_invoke("_inspect_hero", [hero_id])


func _set_formation(index: int, hero_id: String) -> void:
	_invoke("_set_formation", [index, hero_id])


func _select_mode(mode: String) -> void:
	_app.set("defense_mode", mode)
	var message: String = "Árbol sin muros · prueba experimental; puedes volver al anillo cuando quieras." if mode == "tree" else "Anillo · cuatro frentes con murallas y cristal central."
	_refresh_hub(message)


func _select_armory_hero(index: int) -> void:
	if index < 0 or index >= HEROES.size():
		return
	var hero_id: String = HEROES[index]
	_app.set("inspected_hero", hero_id)
	_refresh_hub()


func _select_gear(hero_id: String, gear_id: String) -> void:
	_app.set_meta("refuge_gear_tab_%s" % hero_id, gear_id)
	_refresh_hub()


func _toggle_sound_and_refresh() -> void:
	_invoke("_toggle_sound")
	_refresh_hub()


func _toggle_motion_and_refresh() -> void:
	_invoke("_toggle_motion")
	_refresh_hub()


func _style_option_button(button: OptionButton) -> void:
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", MOSS_DARK)
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var background: Color = PAPER_LIGHT if state != "pressed" else PAPER_SHADE
		button.add_theme_stylebox_override(state, _frame_style(background, Color("ad9865"), 7, 8))
	button.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 7, 0))
	button.get_popup().add_theme_color_override("font_color", INK)
	button.get_popup().add_theme_font_size_override("font_size", 15)


func _action_button(text: String, callback: Callable, kind: String = "quiet") -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 14)
	var bg: Color = PAPER_LIGHT
	var border: Color = Color("ad9865")
	var text_color: Color = INK
	match kind:
		"primary":
			bg = MOSS
			border = MOSS_DARK
			text_color = PAPER_LIGHT
		"secondary", "slot":
			bg = WOOD_LIGHT
			border = BRASS
			text_color = PAPER_LIGHT
		"nav":
			bg = WOOD_LIGHT
			border = BRASS
			text_color = PAPER_LIGHT
		"nav_active":
			bg = MOSS_DARK
			border = GOLD
			text_color = PAPER_LIGHT
		"tab":
			bg = PAPER_SHADE
			border = Color("ad9865")
			text_color = INK
		"tab_active", "selected":
			bg = Color("dce4c5")
			border = MOSS
			text_color = MOSS_DARK
		"quiet":
			bg = PAPER_LIGHT
			border = Color("ad9865")
			text_color = INK
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var state_bg: Color = bg
		var state_border: Color = border
		if state == "hover":
			state_bg = _hover_color(bg)
			state_border = GOLD if kind in ["primary", "secondary", "slot", "nav", "nav_active"] else MOSS
		elif state == "pressed":
			state_bg = PAPER_SHADE if kind in ["quiet", "tab"] else MOSS_DARK
		elif state == "disabled":
			state_bg = Color("c7bd9d")
			state_border = Color("aaa083")
		button.add_theme_stylebox_override(state, _frame_style(state_bg, state_border, 7, 9))
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_disabled_color", Color("5b5648"))
	button.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 7, 0))
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


func _label(text: String, font_size: int = 16, color: Color = INK) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _paragraph(text: String, font_size: int = 15, color: Color = MUTED) -> Label:
	var label: Label = _label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _add_divider(parent: Node) -> void:
	var divider: ColorRect = ColorRect.new()
	divider.color = Color("a28d5f")
	divider.custom_minimum_size.y = 1.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider)


func _add_hairline(parent: Node) -> void:
	var divider: ColorRect = ColorRect.new()
	divider.color = Color("cbbb91")
	divider.custom_minimum_size.y = 1.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider)


func _frame_style(background: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	if background == WOOD:
		style.shadow_color = Color(0.08, 0.07, 0.04, 0.28)
		style.shadow_size = 5
		style.shadow_offset = Vector2(0.0, 3.0)
	return style


func _place(control: Control, left: float, top: float, right: float, bottom: float, offset_left: float, offset_top: float, offset_right: float, offset_bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = offset_left
	control.offset_top = offset_top
	control.offset_right = offset_right
	control.offset_bottom = offset_bottom


func _hover_color(color: Color) -> Color:
	return Color(minf(color.r + 0.07, 1.0), minf(color.g + 0.07, 1.0), minf(color.b + 0.07, 1.0), color.a)


func _looks_like_error(message: String) -> bool:
	var lowered: String = message.to_lower()
	return lowered.contains("error") or lowered.contains("no se pudo") or lowered.contains("protegido") or lowered.contains("faltan") or lowered.contains("suspendid") or lowered.contains("suficiente") or lowered.contains("no tienes")
