extends RefCounted
## Presentación del refugio superpuesta al claro. El mundo y la cámara los aporta main.gd.

const EquipmentArt = preload("res://scripts/equipment_art.gd")
const SkillIcon = preload("res://scripts/skill_icon.gd")
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const GEAR_IDS: Array[String] = ["balanced", "swift", "focus"]
const ADDON_IDS: Array[String] = ["thorn", "frost", "empty"]
const HERO_NAMES: Dictionary = {"archer": "Vigía", "mage": "Tejedor", "sentinel": "Paladín"}
const GEAR_TABS: Dictionary = {"balanced": "Equilibrado", "swift": "Ligero", "focus": "Contundente"}
const TALENT_IDS: Dictionary = {"archer": ["precision", "volley"], "mage": ["roots", "burst"], "sentinel": ["shield", "repair"]}
const ADDON_NAMES: Dictionary = {"thorn": "Espinas", "frost": "Escarcha", "empty": "Vacío"}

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
	_mobile_sheet = bool(_read("portrait", false)) or viewport.x < 760.0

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
	var preview_mode: String = _training_mode()
	var preview_roster: Array = _app._roster_for_run() if _app.has_method("_roster_for_run") else []
	var preview_capacity: int = _capacity()
	preview.setup({"team": _app.selected_team.duplicate(), "talents": _app.talents.duplicate(), "defender_sectors": _app._formation_array(), "equipment": _app.equipment.duplicate(), "defense_mode": _app.defense_mode, "mobile_defenders": false, "addon_loadout": _read("addon_loadout", []), "deployment_mode": preview_mode, "guardian_capacity": preview_capacity, "eligible_guardian_count": int(_app.call("get_eligible_guardian_count")) if _app.has_method("get_eligible_guardian_count") else preview_roster.size(), "runtime_profile_id": "squad14" if preview_mode == "assigned_posts" else "legacy-reference", "roster": preview_roster})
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
	outer.custom_minimum_size.x = 0.0
	outer.clip_contents = true
	outer.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 12, 8))
	_root.add_child(outer)
	if _mobile_sheet:
		var editing_loadout: bool = str(_read("hub_page", "tree")) in ["team", "armory"]
		_place(outer, 0.0, 0.23 if editing_loadout else 0.58, 1.0, 1.0, 8.0, 0.0, -8.0, -8.0)
	else:
		var panel_width: float = minf(368.0, maxf(0.0, viewport.x - 32.0))
		_place(outer, 0.0, 0.0, 0.0, 1.0, 16.0, 82.0, 16.0 + panel_width, -14.0)

	var paper: PanelContainer = PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.custom_minimum_size.x = 0.0
	paper.clip_contents = true
	paper.add_theme_stylebox_override("panel", _frame_style(PAPER, Color("ad9865"), 8, 13))
	outer.add_child(paper)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.x = 0.0
	scroll.clip_contents = true
	var panel_layout: VBoxContainer = VBoxContainer.new()
	panel_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_layout.custom_minimum_size.x = 0.0
	panel_layout.clip_contents = true
	panel_layout.add_theme_constant_override("separation", 7)
	paper.add_child(panel_layout)
	panel_layout.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.custom_minimum_size.x = 0.0
	_body.clip_contents = true
	_body.add_theme_constant_override("separation", 9)
	scroll.add_child(_body)
	if _mobile_sheet:
		var sticky_play: Button = _action_button(_training_button_label(), _invoke.bind("_begin_mode", [false]), "primary")
		sticky_play.custom_minimum_size.y = 46
		sticky_play.disabled = not _can_train()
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
	var modes: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
	modes.add_theme_constant_override("separation", 7)
	_body.add_child(modes)
	var active_training: bool = _training_mode() == "assigned_posts"
	var active_mode: String = "tree" if active_training else str(_read("defense_mode", "tree"))
	var ring_button: Button = _mode_button("wall", "Anillo", "Cuatro muros y el cristal central.", active_mode == "wall")
	ring_button.disabled = active_training
	if active_training:
		ring_button.modulate = Color(0.72, 0.72, 0.72)
		ring_button.tooltip_text = "Disponible en Guardia automática."
	modes.add_child(ring_button)
	modes.add_child(_mode_button("tree", "Árbol sin muros", "Un núcleo expuesto; 600 de vida provisionales.", active_mode == "tree"))
	if active_training:
		_body.add_child(_paragraph("En defensa activa, el árbol permanece en el centro y no hay muros.", 12, MUTED))
	_add_divider(_body)
	_body.add_child(_label("Control durante la defensa", 18, INK))
	var deployment_row: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
	deployment_row.add_theme_constant_override("separation", 6)
	_body.add_child(deployment_row)
	var deployment_mode: String = _training_mode()
	deployment_row.add_child(_deployment_mode_button("Defensa activa", "assigned_posts", "Controla al guardián elegido apuntando sobre la arena; los demás cubren sus puestos. Puedes desplegar dos o tres.", deployment_mode == "assigned_posts"))
	deployment_row.add_child(_deployment_mode_button("Guardia automática", "legacy_static", "Los dos guardianes atacan por su cuenta y eligen sus objetivos automáticamente.", deployment_mode == "legacy_static"))
	_body.add_child(_paragraph("La defensa activa sigue tu apuntado y conserva la cadencia del arma. En la guardia automática, todo el escuadrón combate por su cuenta.", 12, MUTED))
	if deployment_mode == "assigned_posts":
		_body.add_child(_label("Duración experimental por oleada", 16, INK))
		var duration_row: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
		duration_row.add_theme_constant_override("separation", 6)
		_body.add_child(duration_row)
		var duration: String = _training_duration()
		duration_row.add_child(_duration_button("60 s · ritual 3 min", "quick", duration == "quick"))
		duration_row.add_child(_duration_button("180 s · ritual 9 min", "long", duration == "long"))
		_body.add_child(_paragraph("Tres oleadas. El ritmo sigue en ajuste; estas duraciones sirven para comparar la progresión.", 12, MUTED))
	_add_divider(_body)
	_build_addon_slots()
	_add_divider(_body)
	_body.add_child(_label("Guardianes instalados", 18, INK))
	_body.add_child(_paragraph(_team_summary(), 15, MOSS_DARK))
	_body.add_child(_paragraph("Incursión: dos guardianes · +15 luz al ganar o +2 por oleada completa si pierdes.", 12, MUTED))
	var training: Button = _action_button(_training_button_label(), _invoke.bind("_begin_mode", [false]), "primary")
	training.disabled = not _can_train()
	if not _mobile_sheet:
		_body.add_child(training)
	else:
		training.free()
	var expedition: Variant = _read("expedition")
	var incursion: Button = _action_button("Incursión · equipo listo", _invoke.bind("_begin_mode", [true]), "secondary")
	incursion.disabled = not _can_expedition() or (is_instance_valid(expedition) and bool(expedition.get("read_only")))
	_body.add_child(incursion)
	if not _can_train():
		_body.add_child(_paragraph("Reúne al menos dos guardianes; el tercer puesto se habilita cuando el perfil tiene otra instancia elegible.", 14, MUTED))
	elif not _can_expedition():
		_body.add_child(_paragraph("La incursión requiere exactamente dos guardianes.", 14, MUTED))
	elif is_instance_valid(expedition) and bool(expedition.get("read_only")):
		_body.add_child(_paragraph("El guardado está protegido; puedes entrenar sin registrar una recompensa.", 14, ERROR_INK))
	_body.add_child(_action_button("Reconocer la incursión", _invoke.bind("_show_encounter_brief", []), "quiet"))


func _mode_button(mode: String, title: String, detail: String, active: bool) -> Button:
	var button: Button = Button.new()
	button.text = title + (" · activo" if active else "")
	button.custom_minimum_size = Vector2(0, 112 if _mobile_sheet else 94)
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
	var heading: Label = _label(title, 16, MOSS_DARK if active else INK)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(heading)
	var explanation: Label = _paragraph(detail, 13, MUTED)
	explanation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(explanation)
	if active:
		stack.add_child(_label("ACTIVO", 9, MOSS))
	return button


func _deployment_mode_button(title: String, mode: String, detail: String, active: bool) -> Button:
	var button: Button = _action_button(title + (" · activo" if active else ""), _invoke.bind("_set_training_deployment_mode", [mode]), "selected" if active else "quiet")
	button.custom_minimum_size = Vector2(0, 46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 11 if _mobile_sheet else 12)
	button.tooltip_text = detail
	return button


func _duration_button(title: String, duration: String, active: bool) -> Button:
	var button: Button = _action_button(title + (" · activo" if active else ""), _invoke.bind("_set_training_scenario_duration", [duration]), "selected" if active else "quiet")
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 12)
	return button


func _build_guardians_page() -> void:
	_page_heading("Guardianes", "Forma el roster y asigna sus puestos antes de salir.")
	_build_hero_picker()
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	var info: Dictionary = _hero_info(hero_id)
	_build_hero_profile(hero_id, info)
	_add_divider(_body)
	_build_team_slots()
	_add_divider(_body)
	_build_skill_cards(hero_id, info)
	_add_divider(_body)
	_build_talent_cards(hero_id, info)

	var mode: String = str(_read("defense_mode", "tree"))
	if not _mobile_sheet:
		var training: Button = _action_button(_training_button_label(), _invoke.bind("_begin_mode", [false]), "primary")
		training.disabled = not _can_train()
		_body.add_child(training)


func _build_hero_profile(hero_id: String, info: Dictionary) -> void:
	var profile: PanelContainer = PanelContainer.new()
	profile.add_theme_stylebox_override("panel", _frame_style(Color("e1d3ad"), Color("ad9865"), 8, 8))
	_body.add_child(profile)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	profile.add_child(layout)
	var identity_row: HBoxContainer = HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 10)
	layout.add_child(identity_row)
	var face: Control = _app.call("_portrait", hero_id, Vector2(84, 96))
	face.custom_minimum_size = Vector2(84, 96)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	identity_row.add_child(face)
	var identity: VBoxContainer = VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 2)
	identity_row.add_child(identity)
	identity.add_child(_label(str(info.get("name", HERO_NAMES[hero_id])), 23, INK))
	identity.add_child(_label(str(info.get("tag", "GUARDIÁN")), 10, MOSS))
	identity.add_child(_paragraph(_hero_role_hint(hero_id), 13, MUTED))
	var equipped_id: String = _equipped_id(hero_id)
	var equipped: Dictionary = _gear_info(equipped_id)
	var temporary: bool = equipped_id not in _owned_gear()
	var gear_state: String = str(equipped.get("name", "Equipo equilibrado")) + (" · PRUEBA" if temporary else " · EQUIPADO")
	identity.add_child(_label(gear_state, 9, BRASS if temporary else MOSS_DARK))
	var team: Array = _team()
	var in_team: bool = hero_id in team
	var seat: int = team.find(hero_id)
	var seat_name: String = _post_name(int(_formation().get(hero_id, 0))) if in_team else ""
	if in_team and str(_read("training_deployment_mode", "legacy_static")) != "assigned_posts":
		seat_name = "guardia %d" % (seat + 1)
	var team_action: Button = _action_button(("Quitar · " + seat_name) if in_team else "Añadir al roster", _invoke.bind("_toggle_unit", [hero_id]), "secondary" if in_team else "primary")
	team_action.disabled = not in_team and _team().size() >= _capacity()
	if team_action.disabled:
		team_action.tooltip_text = "Capacidad actual: %d. Quita a un guardián para hacerle lugar." % _capacity()
	identity.add_child(team_action)
	_maybe_reveal_selection(face, "hero", hero_id)
	_build_hero_stats(hero_id, info, equipped_id)


func _build_hero_stats(hero_id: String, info: Dictionary, gear_id: String) -> void:
	var gear: Dictionary = _gear_info(gear_id)
	var damage: float = float(info.get("damage", 0.0)) * float(gear.get("damage_multiplier", 1.0))
	var interval: float = float(info.get("interval", 1.0)) * float(gear.get("interval_multiplier", 1.0))
	var cadence: float = 60.0 / maxf(interval, 0.01)
	var reach: float = float(info.get("range", 0.0))
	var metrics: Array[Dictionary] = [
		{"label": "IMPACTO", "value": damage, "display": "%0.0f" % damage, "unit": "por golpe", "max": _hero_metric_max("damage"), "color": GOLD},
		{"label": "RITMO", "value": cadence, "display": "%0.0f" % cadence, "unit": "golpes / min", "max": _hero_metric_max("cadence"), "color": MOSS},
		{"label": "ALCANCE", "value": reach, "display": "%0.0f" % reach, "unit": "unidades", "max": _hero_metric_max("range"), "color": BRASS}
	]
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_body.add_child(row)
	for metric: Dictionary in metrics:
		var cell: PanelContainer = PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _frame_style(Color("e5dcc2"), Color("c4b58c"), 6, 6))
		row.add_child(cell)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 1)
		cell.add_child(stack)
		stack.add_child(_label(str(metric["label"]), 9, MUTED))
		stack.add_child(_label(str(metric["display"]), 18, INK))
		stack.add_child(_label(str(metric["unit"]), 9, MUTED))
		stack.add_child(_progress_meter(float(metric["value"]), float(metric["max"]), metric["color"]))


func _hero_role_hint(hero_id: String) -> String:
	match hero_id:
		"mage":
			return "Daño de área · raíces y explosión"
		"sentinel":
			return "Espada cercana · protección y cura"
		_:
			return "Precisión · grupos y amenazas resistentes"


func _maybe_reveal_selection(control: Control, kind: String, value: String) -> void:
	var meta_key: String = "refuge_last_%s_selection" % kind
	var previous: String = str(_app.get_meta(meta_key, ""))
	_app.set_meta(meta_key, value)
	if previous.is_empty() or previous == value or bool(_read("reduced_motion", false)):
		return
	control.pivot_offset = control.custom_minimum_size * 0.5
	control.scale = Vector2(0.96, 0.96)
	control.modulate.a = 0.82
	var tween: Tween = control.create_tween()
	tween.set_parallel(true)
	tween.tween_property(control, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, 0.17).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _build_hero_picker() -> void:
	var picker: HBoxContainer = HBoxContainer.new()
	picker.add_theme_constant_override("separation", 5)
	_body.add_child(picker)
	var inspected: String = _valid_hero(str(_read("inspected_hero", "archer")))
	for hero_id: String in HEROES:
		var info: Dictionary = _hero_info(hero_id)
		var member_index: int = _team().find(hero_id)
		var state_text: String = "Libre"
		if member_index >= 0:
			state_text = _post_name(int(_formation().get(hero_id, 0))) if str(_read("training_deployment_mode", "legacy_static")) == "assigned_posts" else ("Guardia %d" % (member_index + 1))
		var card: Button = Button.new()
		card.text = ""
		card.tooltip_text = "%s · %s" % [str(info.get("name", HERO_NAMES[hero_id])), state_text]
		card.custom_minimum_size = Vector2(0, 94)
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
			card.add_theme_stylebox_override(state, _frame_style(bg, MOSS if selected else Color("b7a981"), 7, 4))
		card.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 7, 0))
		card.pressed.connect(_inspect_hero.bind(hero_id))
		var stack: VBoxContainer = VBoxContainer.new()
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_theme_constant_override("separation", 1)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(stack)
		var face: Control = _app.call("_portrait", hero_id, Vector2(48, 54))
		face.custom_minimum_size = Vector2(48, 54)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(face)
		stack.add_child(_label(str(info.get("name", HERO_NAMES[hero_id])), 12, INK))
		stack.add_child(_label(state_text.to_upper(), 8, MOSS if member_index >= 0 else MUTED))
		picker.add_child(card)


func _build_team_slots() -> void:
	var team: Array = _team()
	var capacity: int = _capacity()
	var assigned_posts: bool = str(_read("training_deployment_mode", "legacy_static")) == "assigned_posts"
	var header: String = "Escuadrón · %d/%d · coste %d/11" % [team.size(), capacity, _team_cost()] if assigned_posts else "Roster · %d/2" % team.size()
	_body.add_child(_label(header, 17, INK))
	var row: GridContainer = GridContainer.new()
	row.columns = 2 if _mobile_sheet else mini(maxi(1, capacity), 3)
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 6)
	_body.add_child(row)
	for slot: int in range(capacity):
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = 64
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var filled: bool = slot < team.size()
		card.add_theme_stylebox_override("panel", _frame_style(Color("dce4c5") if filled else Color("e5dcc2"), MOSS if filled else Color("b7a981"), 7, 6))
		row.add_child(card)
		var contents: HBoxContainer = HBoxContainer.new()
		contents.add_theme_constant_override("separation", 6)
		card.add_child(contents)
		if filled:
			var member: String = str(team[slot])
			var portrait: Control = _app.call("_portrait", member, Vector2(38, 46))
			portrait.custom_minimum_size = Vector2(38, 46)
			portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			contents.add_child(portrait)
			var info: Dictionary = _hero_info(member)
			var identity: VBoxContainer = VBoxContainer.new()
			identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			identity.add_theme_constant_override("separation", 1)
			contents.add_child(identity)
			var sector: int = int(_formation().get(member, slot % 4))
			identity.add_child(_label(("PUESTO · " if assigned_posts else "SECTOR · ") + _post_name(sector).to_upper(), 9, MOSS))
			identity.add_child(_label(str(info.get("name", HERO_NAMES.get(member, member))), 13, INK))
			if assigned_posts:
				var post_selector: OptionButton = OptionButton.new()
				post_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				post_selector.clip_text = _mobile_sheet
				post_selector.custom_minimum_size.y = 40
				for post_name: String in ["Norte", "Este", "Sur", "Oeste"]:
					post_selector.add_item(post_name)
				post_selector.select(clampi(sector, 0, 3))
				post_selector.item_selected.connect(_select_post.bind(member))
				post_selector.tooltip_text = "Asigna a este guardián a un puesto antes de la incursión."
				_style_option_button(post_selector)
				identity.add_child(post_selector)
		else:
			var vacancy: VBoxContainer = VBoxContainer.new()
			vacancy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vacancy.add_theme_constant_override("separation", 1)
			contents.add_child(vacancy)
			vacancy.add_child(_label("PUESTO %d" % (slot + 1), 9, MUTED))
			vacancy.add_child(_label("Vacante", 13, MUTED))


func _build_skill_cards(hero_id: String, info: Dictionary) -> void:
	_body.add_child(_label("Habilidades", 18, INK))
	var skills: Array = info.get("skills", [])
	for index: int in range(skills.size()):
		var skill: Dictionary = skills[index]
		var description: String = str(skill.get("description", ""))
		var detail_key: String = "refuge_skill_detail_%s_%d" % [hero_id, index]
		var expanded: bool = bool(_app.get_meta(detail_key, false))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		_body.add_child(row)
		var icon: Control = load("res://scripts/skill_icon.gd").new()
		icon.kind = str(skill.get("kind", "volley"))
		icon.tint = Color(str(info.get("color", "83e4c8")))
		icon.custom_minimum_size = Vector2(36, 36)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var detail: VBoxContainer = VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_theme_constant_override("separation", 3)
		row.add_child(detail)
		var title: String = "%s · %d s" % [str(skill.get("name", "Poder")), int(skill.get("cooldown", 0))]
		var disclosure: Button = _action_button(title + (" · Cerrar" if expanded else " · Ver"), _toggle_skill_detail.bind(hero_id, index), "quiet")
		disclosure.custom_minimum_size.y = 44
		disclosure.add_theme_font_size_override("font_size", 12)
		disclosure.tooltip_text = description
		detail.add_child(disclosure)
		if expanded:
			var effect: Label = _paragraph(description, 12, MUTED)
			effect.tooltip_text = description
			detail.add_child(effect)
		if index < skills.size() - 1:
			_add_hairline(_body)


func _build_talent_cards(hero_id: String, info: Dictionary) -> void:
	_body.add_child(_label("Talento", 18, INK))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_body.add_child(row)
	var talent_defs: Array = info.get("talents", [])
	var option_defs: Array = TALENT_IDS.get(hero_id, [])
	var current_talents: Variant = _read("talents", {})
	for index: int in range(talent_defs.size()):
		var talent: Dictionary = talent_defs[index]
		var option_id: String = str(option_defs[index]) if index < option_defs.size() else ""
		var selected: bool = current_talents is Dictionary and str(current_talents.get(hero_id, "")) == option_id
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 4)
		row.add_child(column)
		var talent_name: String = str(talent.get("name", "Talento"))
		column.add_child(_label("ACTIVO" if selected else "DISPONIBLE", 9, MOSS if selected else MUTED))
		var talent_button: Button = _action_button(talent_name, _invoke.bind("_set_talent", [index, hero_id]), "selected" if selected else "quiet")
		talent_button.custom_minimum_size.y = 48
		talent_button.add_theme_font_size_override("font_size", 11)
		talent_button.tooltip_text = str(talent.get("description", ""))
		column.add_child(talent_button)
		var effect: Label = _paragraph(str(talent.get("description", "")), 12, MOSS_DARK if selected else MUTED)
		effect.max_lines_visible = 4
		effect.tooltip_text = str(talent.get("description", ""))
		column.add_child(effect)


func _build_addon_slots() -> void:
	_body.add_child(_label("Brotes del árbol", 18, INK))
	_body.add_child(_paragraph("Dos puestos independientes de los guardianes; sin costo de luz durante el prototipo.", 12, MUTED))
	var loadout_value: Variant = _read("addon_loadout", [])
	var loadout: Array = loadout_value if loadout_value is Array else []
	var row: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_body.add_child(row)
	for slot: int in range(2):
		var side: String = "NORTE" if slot == 0 else "SUR"
		var kind: String = str(loadout[slot]) if slot < loadout.size() else "empty"
		if not ADDON_IDS.has(kind):
			kind = "empty"
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _frame_style(Color("e5dcc2"), Color("c4b58c"), 7, 6))
		row.add_child(card)
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		card.add_child(column)
		column.add_child(_label(side, 9, MOSS))
		var choice_row: HBoxContainer = HBoxContainer.new()
		choice_row.add_theme_constant_override("separation", 4)
		column.add_child(choice_row)
		var icon: Control = SkillIcon.new()
		icon.kind = _addon_icon_kind(kind)
		icon.tint = _addon_icon_tint(kind)
		icon.custom_minimum_size = Vector2(30, 30)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		choice_row.add_child(icon)
		var selector: OptionButton = OptionButton.new()
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.clip_text = _mobile_sheet
		selector.custom_minimum_size.y = 42
		for addon_id: String in ADDON_IDS:
			selector.add_item(str(ADDON_NAMES[addon_id]))
		selector.select(ADDON_IDS.find(kind))
		selector.tooltip_text = _addon_effect(kind)
		selector.item_selected.connect(_select_addon.bind(slot))
		_style_option_button(selector)
		choice_row.add_child(selector)
		var effect: Label = _paragraph(_addon_effect(kind), 10, MUTED)
		effect.max_lines_visible = 1
		effect.tooltip_text = _addon_effect(kind)
		column.add_child(effect)


func _addon_effect(kind: String) -> String:
	match kind:
		"thorn":
			return "10 de daño cada 1,8 s."
		"frost":
			return "5 de daño cada 2,2 s · ralentiza 1,8 s."
		_:
			return "Sin disparo ni efecto adicional."


func _addon_icon_kind(kind: String) -> String:
	match kind:
		"thorn":
			return "roots"
		"frost":
			return "burst"
		_:
			return ""


func _addon_icon_tint(kind: String) -> Color:
	match kind:
		"thorn":
			return Color("63884c")
		"frost":
			return Color("62a8c0")
		_:
			return Color("8b8165")


func _build_armory_page() -> void:
	_page_heading("Armería", "")
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)
	var selected_gear: String = _selected_gear(hero_id)
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	_body.add_child(tabs)
	for gear_id: String in GEAR_IDS:
		var active: bool = gear_id == selected_gear
		var option: VBoxContainer = VBoxContainer.new()
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.add_theme_constant_override("separation", 2)
		tabs.add_child(option)
		_add_equipment_art(option, hero_id, gear_id, Vector2(54, 54))
		var tab: Button = _action_button(str(GEAR_TABS[gear_id]), _select_gear.bind(hero_id, gear_id), "tab_active" if active else "tab")
		tab.custom_minimum_size.y = 44
		tab.add_theme_font_size_override("font_size", 11)
		option.add_child(tab)

	var current_gear: String = _equipped_id(hero_id)
	var current: Dictionary = _gear_info(current_gear)
	var selected: Dictionary = _gear_info(selected_gear)
	var hero_info: Dictionary = _hero_info(hero_id)
	var owned: bool = selected_gear in _owned_gear()
	var item_cost: int = int(selected.get("cost", 0))
	var current_damage: float = _gear_damage(hero_info, current)
	var proposed_damage: float = _gear_damage(hero_info, selected)
	var current_cadence: float = _gear_cadence(hero_info, current)
	var proposed_cadence: float = _gear_cadence(hero_info, selected)

	_add_divider(_body)
	_body.add_child(_label("Equipo actual · selección", 16, INK))
	var comparison: HBoxContainer = HBoxContainer.new()
	comparison.add_theme_constant_override("separation", 7)
	_body.add_child(comparison)
	_build_loadout_card(comparison, hero_id, current_gear, "ACTUAL", current_gear == selected_gear, false)
	var preview_art: Control = _build_loadout_card(comparison, hero_id, selected_gear, "SELECCIÓN", current_gear == selected_gear, true)
	_maybe_reveal_selection(preview_art, "gear", "%s:%s" % [hero_id, selected_gear])

	var damage_max: float = _max_gear_damage(hero_info)
	var cadence_max: float = _max_gear_cadence(hero_info)
	_build_comparison_stat("Daño por golpe", current_damage, proposed_damage, damage_max, "%0.1f" % current_damage, "%0.1f" % proposed_damage, _percent_change(current_damage, proposed_damage))
	_build_comparison_stat("Cadencia · golpes/min", current_cadence, proposed_cadence, cadence_max, "%0.0f" % current_cadence, "%0.0f" % proposed_cadence, _percent_change(current_cadence, proposed_cadence))
	var current_dps: float = current_damage * current_cadence / 60.0
	var proposed_dps: float = proposed_damage * proposed_cadence / 60.0
	var dps_note: Label = _label("Daño/s nominal · %0.1f / %0.1f" % [current_dps, proposed_dps], 12, MUTED)
	dps_note.tooltip_text = "Cálculo de ataques automáticos; no incluye sobre-daño, alcance ni habilidades."
	_body.add_child(dps_note)

	var expedition: Variant = _read("expedition")
	var read_only: bool = is_instance_valid(expedition) and bool(expedition.get("read_only"))
	var equipped: bool = current_gear == selected_gear
	var action: Button
	if owned:
		if equipped:
			action = _action_button("Ya equipado", Callable(), "selected")
			action.disabled = true
		else:
			action = _action_button("Equipar a %s" % str(hero_info.get("name", HERO_NAMES[hero_id])), _invoke.bind("_equip_gear", [selected_gear]), "primary")
			action.disabled = read_only
			if read_only:
				action.tooltip_text = "Guardado protegido; no se puede guardar el cambio durante esta sesión."
	else:
		if equipped:
			action = _action_button("Prueba lista · Entrenar", Callable(), "selected")
			action.disabled = true
		else:
			action = _action_button("Preparar prueba gratis", _invoke.bind("_equip_gear", [selected_gear]), "primary")
	_body.add_child(action)

	if not owned:
		if read_only:
			_body.add_child(_paragraph("Guardado protegido · la prueba solo afecta a esta sesión de entrenamiento.", 11, ERROR_INK))
		elif item_cost > 0 and _light_total() >= item_cost:
			_body.add_child(_action_button("Desbloquear · %d luz" % item_cost, _invoke.bind("_buy_gear", [selected_gear]), "quiet"))
		elif item_cost > 0:
			_body.add_child(_label("Desbloqueo · %d luz (faltan %d)" % [item_cost, item_cost - _light_total()], 11, MUTED))
		_body.add_child(_paragraph("Entrenar admite pruebas gratis; la Incursión requiere dos guardianes y equipo desbloqueado.", 11, MUTED))


func _build_loadout_card(parent: Node, hero_id: String, gear_id: String, eyebrow: String, is_equipped: bool, is_proposal: bool) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _frame_style(Color("e2d7b9") if not is_proposal else Color("dce4c5"), GOLD if is_proposal else Color("ad9865"), 7, 6))
	parent.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	card.add_child(row)
	var art: Control = _add_equipment_art(row, hero_id, gear_id, Vector2(56, 68))
	var details: VBoxContainer = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_theme_constant_override("separation", 2)
	row.add_child(details)
	details.add_child(_label(eyebrow, 9, MOSS if is_proposal else MUTED))
	var gear_name: Label = _label(str(GEAR_TABS.get(gear_id, "Equipo")), 11, INK)
	gear_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gear_name.tooltip_text = str(_gear_info(gear_id).get("description", ""))
	details.add_child(gear_name)
	var status: String = "Prueba activa" if gear_id not in _owned_gear() and is_equipped else ("Prueba" if gear_id not in _owned_gear() else ("En uso" if is_equipped else "Desbloqueado"))
	details.add_child(_label(status, 9, BRASS if status == "Prueba" else MUTED))
	return art


func _build_comparison_stat(title: String, current: float, proposed: float, maximum: float, current_text: String, proposed_text: String, delta_text: String) -> void:
	var section: VBoxContainer = VBoxContainer.new()
	section.add_theme_constant_override("separation", 3)
	_body.add_child(section)
	var heading: HBoxContainer = HBoxContainer.new()
	section.add_child(heading)
	var name: Label = _label(title, 13, INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name)
	heading.add_child(_label(delta_text, 12, MOSS_DARK if delta_text == "sin cambio" else BRASS))
	var values: HBoxContainer = HBoxContainer.new()
	values.add_theme_constant_override("separation", 8)
	section.add_child(values)
	var current_stack: VBoxContainer = VBoxContainer.new()
	current_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current_stack.add_theme_constant_override("separation", 2)
	values.add_child(current_stack)
	current_stack.add_child(_label("ACTUAL · " + current_text, 10, MUTED))
	current_stack.add_child(_progress_meter(current, maximum, MOSS_DARK))
	var proposal_stack: VBoxContainer = VBoxContainer.new()
	proposal_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	proposal_stack.add_theme_constant_override("separation", 2)
	values.add_child(proposal_stack)
	proposal_stack.add_child(_label("SELECCIÓN · " + proposed_text, 10, INK))
	proposal_stack.add_child(_progress_meter(proposed, maximum, BRASS))


func _build_armory_hero_select(hero_id: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var label: Label = _label("Preparar a", 14, MUTED)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var selector: OptionButton = OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selector.clip_text = _mobile_sheet
	selector.custom_minimum_size.y = 44
	for candidate: String in HEROES:
		selector.add_item(str(_hero_info(candidate).get("name", HERO_NAMES[candidate])))
	selector.select(HEROES.find(hero_id))
	selector.item_selected.connect(_select_armory_hero)
	_style_option_button(selector)
	row.add_child(selector)


func _add_settings() -> void:
	_add_divider(_body)
	var row: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
	row.add_theme_constant_override("separation", 5 if _mobile_sheet else 7)
	_body.add_child(row)
	var sound_text: String = "Sonido · %s" % ("no" if bool(_read("muted", false)) else "sí")
	var sound: Button = _action_button(sound_text, _toggle_sound_and_refresh, "quiet")
	sound.custom_minimum_size.y = 44
	if _mobile_sheet:
		sound.clip_text = true
		sound.add_theme_font_size_override("font_size", 12)
	row.add_child(sound)
	var motion_text: String = "Movimiento · %s" % ("mínimo" if bool(_read("reduced_motion", false)) else "suave")
	var motion: Button = _action_button(motion_text, _toggle_motion_and_refresh, "quiet")
	motion.custom_minimum_size.y = 44
	if _mobile_sheet:
		motion.clip_text = true
		motion.add_theme_font_size_override("font_size", 12)
	row.add_child(motion)


func _page_heading(title: String, subtitle: String) -> void:
	var heading: Label = _label(title, 25, INK)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(heading)
	if not subtitle.is_empty():
		var subtitle_label: Label = _paragraph(subtitle, 15, MUTED)
		subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(subtitle_label)


func _add_equipment_art(parent: Node, hero_id: String, gear_id: String, dimensions: Vector2) -> Control:
	var art: Control = EquipmentArt.new()
	art.hero_id = hero_id
	art.gear_id = gear_id
	parent.add_child(art)
	# EquipmentArt has a full-size default; shrink after _ready applies it.
	art.custom_minimum_size = dimensions
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return art


func _gear_damage(hero: Dictionary, gear: Dictionary) -> float:
	return float(hero.get("damage", 0.0)) * float(gear.get("damage_multiplier", 1.0))


func _gear_cadence(hero: Dictionary, gear: Dictionary) -> float:
	var interval: float = float(hero.get("interval", 1.0)) * float(gear.get("interval_multiplier", 1.0))
	return 60.0 / maxf(interval, 0.01)


func _max_gear_damage(hero: Dictionary) -> float:
	var maximum: float = 1.0
	for gear_id: String in GEAR_IDS:
		maximum = maxf(maximum, _gear_damage(hero, _gear_info(gear_id)))
	return maximum


func _max_gear_cadence(hero: Dictionary) -> float:
	var maximum: float = 1.0
	for gear_id: String in GEAR_IDS:
		maximum = maxf(maximum, _gear_cadence(hero, _gear_info(gear_id)))
	return maximum


func _hero_metric_max(metric: String) -> float:
	var maximum: float = 1.0
	for hero_id: String in HEROES:
		var hero: Dictionary = _hero_info(hero_id)
		if metric == "damage":
			maximum = maxf(maximum, _max_gear_damage(hero))
		elif metric == "cadence":
			maximum = maxf(maximum, _max_gear_cadence(hero))
		else:
			maximum = maxf(maximum, float(hero.get(metric, 0.0)))
	return maximum


func _progress_meter(value: float, maximum: float, fill_color: Color) -> ProgressBar:
	var meter: ProgressBar = ProgressBar.new()
	meter.min_value = 0.0
	meter.max_value = maxf(maximum, 1.0)
	meter.value = clampf(value, 0.0, meter.max_value)
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(0.0, 7.0)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("cbbd98")
	track.set_border_width_all(0)
	track.set_corner_radius_all(4)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_border_width_all(0)
	fill.set_corner_radius_all(4)
	meter.add_theme_stylebox_override("background", track)
	meter.add_theme_stylebox_override("fill", fill)
	return meter


func _percent_change(current: float, proposed: float) -> String:
	if current <= 0.0:
		return "sin dato"
	var percent: int = roundi((proposed / current - 1.0) * 100.0)
	if percent == 0:
		return "sin cambio"
	var sign: String = "+" if percent > 0 else ""
	return "%s%d%%" % [sign, percent]


func _team_summary() -> String:
	var team: Array = _team()
	var descriptions: Array[String] = []
	var assigned_posts: bool = _training_mode() == "assigned_posts"
	for slot: int in range(team.size()):
		var hero_id: String = str(team[slot])
		var gear: Dictionary = _gear_info(_equipped_id(hero_id))
		var place: String = _post_name(int(_formation().get(hero_id, slot % 4))) if assigned_posts else "Guardia %d" % (slot + 1)
		descriptions.append("%s: %s · %s" % [place, str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id))), str(gear.get("name", "Equipo equilibrado"))])
	return " / ".join(descriptions) if not descriptions.is_empty() else "Sin guardianes desplegados."


func _mode_name(mode: String) -> String:
	return "Árbol sin muros" if mode == "tree" else "Anillo"


func _light_total() -> int:
	return int(_expedition_data().get("light", 0))


func _team() -> Array:
	var value: Variant = _read("selected_team", [])
	return value if value is Array else []


func _capacity() -> int:
	if is_instance_valid(_app) and _app.has_method("get_guardian_capacity"):
		return int(_app.call("get_guardian_capacity"))
	return 2


func _training_mode() -> String:
	var mode: String = str(_read("training_deployment_mode", "legacy_static"))
	return mode if mode in ["legacy_static", "assigned_posts"] else "legacy_static"


func _training_duration() -> String:
	var duration: String = str(_read("training_scenario_duration", "quick"))
	return duration if duration in ["quick", "long"] else "quick"


func _training_button_label() -> String:
	if _training_mode() == "assigned_posts":
		return "Entrenar · Defensa activa"
	return "Entrenar · Guardia automática"


func _team_cost() -> int:
	var total: int = 0
	for hero_value: Variant in _team():
		total += int(_hero_info(str(hero_value)).get("cost", 0))
	return total


func _can_train() -> bool:
	var team_size: int = _team().size()
	if _training_mode() == "legacy_static":
		return team_size == 2
	return team_size >= 2 and team_size <= _capacity()


func _can_expedition() -> bool:
	return _team().size() == 2


func _formation() -> Dictionary:
	var value: Variant = _read("formation", {})
	return value if value is Dictionary else {}


func _post_name(sector: int) -> String:
	return ["Norte", "Este", "Sur", "Oeste"][clampi(sector, 0, 3)]


func _select_post(sector: int, hero_id: String) -> void:
	_invoke("_set_formation", [sector, hero_id])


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


func _select_mode(mode: String) -> void:
	if mode == "wall" and _training_mode() == "assigned_posts":
		_app.set("defense_mode", "tree")
		_refresh_hub("La defensa activa protege un árbol fijo, sin muros.")
		return
	_app.set("defense_mode", mode)
	var message: String = "Anillo · cuatro frentes con murallas y cristal central."
	if mode == "tree":
		message = "Árbol fijo, sin muros." if _training_mode() == "assigned_posts" else "Árbol sin muros; puedes volver al anillo cuando quieras."
	_refresh_hub(message)


func _select_armory_hero(index: int) -> void:
	if index < 0 or index >= HEROES.size():
		return
	var hero_id: String = HEROES[index]
	_app.set("inspected_hero", hero_id)
	_refresh_hub()


func _select_addon(index: int, slot: int) -> void:
	if index < 0 or index >= ADDON_IDS.size():
		return
	_invoke("_set_addon", [slot, ADDON_IDS[index]])


func _select_gear(hero_id: String, gear_id: String) -> void:
	_app.set_meta("refuge_gear_tab_%s" % hero_id, gear_id)
	_refresh_hub()


func _toggle_skill_detail(hero_id: String, index: int) -> void:
	var key: String = "refuge_skill_detail_%s_%d" % [hero_id, index]
	_app.set_meta(key, not bool(_app.get_meta(key, false)))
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
	button.clip_text = _mobile_sheet
	button.custom_minimum_size.x = 0.0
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
