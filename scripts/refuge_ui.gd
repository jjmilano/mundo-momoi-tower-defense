extends RefCounted
## Presentación del refugio superpuesta al claro. El mundo y la cámara los aporta main.gd.

const SkillIcon = preload("res://scripts/skill_icon.gd")
const L10nScript = preload("res://scripts/l10n.gd")
const RefugeNavIcon = preload("res://scripts/refuge_nav_icon.gd")
const ITEMS_ATLAS_PATH: String = "res://assets/iteration22/ui/items-atlas.png"
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const ITEM_SLOTS: Array[String] = ["weapon", "bond"]
const SLOT_NAMES: Dictionary = {"weapon": "Arma", "bond": "Vínculo"}
const SANCTUARY_NAMES: Dictionary = {"glade": "Claro del Guardián", "autumn": "Bosque otoñal"}
const ADDON_IDS: Array[String] = ["thorn", "frost", "empty"]
const HERO_NAMES: Dictionary = {"archer": "Vigía", "mage": "Tejedor", "sentinel": "Paladín"}
const TALENT_IDS: Dictionary = {"archer": ["precision", "volley"], "mage": ["roots", "burst"], "sentinel": ["shield", "repair"]}
const ADDON_NAMES: Dictionary = {"thorn": "Espinas", "frost": "Escarcha", "empty": "Vacío"}

const INK: Color = Color("f2e8ce")
const MUTED: Color = Color("b9b4a5")
const PAPER: Color = Color("1c2429")
const PAPER_LIGHT: Color = Color("f2e8ce")
const PAPER_SHADE: Color = Color("242b31")
const WOOD: Color = Color("171d22")
const WOOD_LIGHT: Color = Color("242b31")
const SLOT_HOLE: Color = Color("11171b")
const GOLD: Color = Color("d9ae61")
const AMBER: Color = Color("e8ac55")
const BRASS: Color = Color("a97a43")
const MOSS: Color = Color("8d6c42")
const MOSS_DARK: Color = Color("d7b77d")
const ERROR_INK: Color = Color("e08a76")


class RefugeGearIcon extends Control:
	var tint: Color = Color("d7b663")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.5 - 2.0
		if radius < 4.0:
			return
		var points: Array[Vector2] = []
		for step: int in range(32):
			var tooth_step: int = step % 4
			var outer_radius: float = radius if tooth_step in [1, 2] else radius * 0.76
			points.append(center + Vector2.from_angle(-PI * 0.5 + TAU * float(step) / 32.0) * outer_radius)
		points.append(points[0])
		draw_polyline(PackedVector2Array(points), tint, 2.0, true)
		draw_circle(center, radius * 0.25, tint, false, 2.0, true)


var _app: Control
var _root: Control
var _body: VBoxContainer
var _mobile_sheet: bool = false
var _compact_landscape: bool = false
var _settings_menu: PopupMenu


func build(app: Control) -> void:
	_app = app
	var content_value: Variant = app.get("content")
	if not content_value is Control:
		return
	var content: Control = content_value
	var viewport: Vector2 = app.get_viewport_rect().size
	_mobile_sheet = bool(_read("portrait", false)) or viewport.x < 760.0
	_compact_landscape = not _mobile_sheet and viewport.y < 560.0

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
	var preview_roster: Array = _app._roster_for_run() if _app.has_method("_roster_for_run") else []
	var tree_command20: bool = _is_tree_command20_experience()
	var preview_profile_id: String = str(_read("combat_profile_id", "")) if tree_command20 else ""
	var first_instance_id: String = str(preview_roster[0].get("roster_instance_id", "")) if not preview_roster.is_empty() else ""
	preview.setup({"run_id": "refuge-preview", "team": _app.selected_team.duplicate(), "seed": 42, "talents": _app.talents.duplicate(), "equipment": _app.equipment.duplicate(), "defense_mode": "tree", "combat_profile_id": preview_profile_id, "tree_addons": false if tree_command20 else bool(_read("tree_addons", true)), "addon_loadout": [] if tree_command20 else _read("addon_loadout", []), "manual_tree_control": true, "guardian_auto_attacks_enabled": preview_profile_id == "tree_command_20", "selected_guardian_instance_id": first_instance_id, "scenario_id": "iteration_20_horde" if tree_command20 else "iteration_16_horde", "scenario_file": "res://data/scenarios/iteration_20_horde.json" if tree_command20 else "res://data/scenarios/iteration_16_horde.json", "runtime_profile_id": "squad14", "guardian_capacity": maxi(2, preview_roster.size()), "eligible_guardian_count": maxi(preview_roster.size(), _app.get_eligible_guardian_count() if _app.has_method("get_eligible_guardian_count") else preview_roster.size()), "roster": preview_roster})
	preview.visual.preview_mode = true
	preview.set_reduced_motion(_app.reduced_motion)
	map_stage.resized.connect(_app._resize_hub.bind(map_stage))
	_app._resize_hub.call_deferred(map_stage)
	_build_top_bar(viewport)
	_build_information_panel(viewport)
	_build_squad_dock(viewport)
	_add_settings()
	_apply_safe_insets()
	_focus_initial.call_deferred()


func _build_top_bar(viewport: Vector2) -> void:
	var title_panel: PanelContainer = PanelContainer.new()
	title_panel.name = "RefugeTitle"
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 8, 3 if _mobile_sheet else 6))
	_root.add_child(title_panel)
	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 7)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(title_row)
	var crest: Control = RefugeNavIcon.new()
	crest.set("kind", "tree")
	crest.set("tint", GOLD)
	crest.custom_minimum_size = Vector2(26.0, 26.0)
	title_row.add_child(crest)
	var title_stack: VBoxContainer = VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 0)
	title_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_child(_label("Refugio del claro", 16 if _mobile_sheet else 19, PAPER_LIGHT))
	title_stack.add_child(_label("MUNDO MOMOI", 9, GOLD))
	title_row.add_child(title_stack)
	if _mobile_sheet:
		_place(title_panel, 0.0, 0.0, 0.0, 0.0, 8.0, 7.0, clampf(viewport.x - 128.0, 150.0, 220.0), 51.0)
	elif _compact_landscape:
		_place(title_panel, 0.0, 0.0, 0.0, 0.0, 78.0, 8.0, 296.0, 50.0)
	else:
		_place(title_panel, 0.0, 0.0, 0.0, 0.0, 110.0, 14.0, 356.0, 70.0)

	var nav_panel: PanelContainer = PanelContainer.new()
	nav_panel.name = "RefugeNavigation"
	nav_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	nav_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 10, 2))
	_root.add_child(nav_panel)
	var nav: BoxContainer = VBoxContainer.new() if not _mobile_sheet else HBoxContainer.new()
	nav.add_theme_constant_override("separation", 4 if _compact_landscape else 6)
	nav_panel.add_child(nav)
	var nav_entries: Array = [
		["tree", "Defensa", "Preparar una defensa", "tree"],
		["team", "Héroes", "Guardianes", "team"],
		["armory", "Armería", "Equipo, gemas y forja", "armory"],
		["collection", "Códice", "Colección de piezas", "collection"],
		["growth", "Árbol", "Mejoras permanentes", "growth"]
	]
	var entry_height: float = 56.0 if _compact_landscape else (62.0 if _mobile_sheet else 74.0)
	for entry: Array in nav_entries:
		var page_id: String = str(entry[0])
		var active: bool = str(_read("hub_page", "tree")) == page_id
		var tab: Button = _action_button("", _open_page.bind(page_id), "nav_active" if active else "nav")
		tab.name = "RefugeNav_" + page_id
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not _mobile_sheet:
			tab.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tab.custom_minimum_size = Vector2(44.0, entry_height)
		tab.tooltip_text = str(entry[2])
		var icon: Control = RefugeNavIcon.new()
		icon.set("kind", str(entry[3]))
		icon.set("tint", GOLD if active else Color("d1c49f"))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_size: float = 20.0 if _compact_landscape else (22.0 if _mobile_sheet else 24.0)
		var icon_top: float = 5.0 if _compact_landscape else (6.0 if not _mobile_sheet else 3.0)
		_place(icon, 0.5, 0.0, 0.5, 0.0, -icon_size * 0.5, icon_top, icon_size * 0.5, icon_top + icon_size)
		tab.add_child(icon)
		var label: Label = _label(str(entry[1]), 11, PAPER_LIGHT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _compact_landscape:
			_place(label, 0.0, 0.0, 1.0, 0.0, 1.0, 27.0, -1.0, 47.0)
		elif _mobile_sheet:
			_place(label, 0.0, 0.0, 1.0, 0.0, 1.0, 27.0, -1.0, 55.0)
		else:
			_place(label, 0.0, 0.0, 1.0, 0.0, 1.0, 35.0, -1.0, 58.0)
		tab.add_child(label)
		nav.add_child(tab)
		if not _mobile_sheet and page_id != str(nav_entries[nav_entries.size() - 1][0]):
			var spacer: Control = Control.new()
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			nav.add_child(spacer)
	if _mobile_sheet:
		_place(nav_panel, 0.0, 1.0, 1.0, 1.0, 8.0, -82.0, -8.0, -12.0)
	elif _compact_landscape:
		_place(nav_panel, 0.0, 0.0, 0.0, 1.0, 8.0, 52.0, 72.0, -8.0)
	else:
		_place(nav_panel, 0.0, 0.0, 0.0, 1.0, 10.0, 84.0, 94.0, -104.0)

	var wallet_panel: PanelContainer = PanelContainer.new()
	wallet_panel.name = "RefugeWallet"
	wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_panel.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 9, 4 if _mobile_sheet else 7))
	_root.add_child(wallet_panel)
	var wallet_stack: VBoxContainer = VBoxContainer.new()
	wallet_stack.add_theme_constant_override("separation", 0)
	wallet_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_stack.add_child(_label(L10nScript.t("%d luz") % _light_total(), 16, GOLD))
	wallet_stack.add_child(_label("DISPONIBLE", 9, PAPER_LIGHT))
	wallet_panel.add_child(wallet_stack)
	if _mobile_sheet:
		_place(wallet_panel, 1.0, 0.0, 1.0, 0.0, -118.0, 7.0, -58.0, 51.0)
	elif _compact_landscape:
		_place(wallet_panel, 1.0, 0.0, 1.0, 0.0, -144.0, 8.0, -58.0, 50.0)
	else:
		_place(wallet_panel, 1.0, 0.0, 1.0, 0.0, -178.0, 14.0, -76.0, 70.0)

func _information_panel_width(viewport_x: float, page: String) -> float:
	if page == "armory":
		if viewport_x >= 1240.0:
			return 470.0
		if viewport_x >= 900.0:
			return minf(460.0, viewport_x * 0.44)
	return minf(390.0, maxf(0.0, viewport_x - 28.0))


func _build_information_panel(viewport: Vector2) -> void:
	var outer: PanelContainer = PanelContainer.new()
	outer.name = "RefugeInformationPanel"
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	outer.custom_minimum_size.x = 0.0
	outer.clip_contents = true
	outer.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 10, 6))
	_root.add_child(outer)
	if _mobile_sheet:
		var page: String = str(_read("hub_page", "tree"))
		var short_screen: bool = viewport.y < 680.0
		if page == "tree":
			_place(outer, 0.0, 0.22 if short_screen else 0.34, 1.0, 1.0, 8.0, 0.0, -8.0, -196.0)
		else:
			var top_anchor: float = 0.105 if short_screen and page == "armory" else (0.22 if short_screen else (0.265 if page == "armory" else 0.34))
			_place(outer, 0.0, top_anchor, 1.0, 1.0, 8.0, 0.0, -8.0, -194.0)
	elif _compact_landscape:
		var page: String = str(_read("hub_page", "tree"))
		var panel_width: float = minf(430.0, viewport.x * 0.5)
		if page == "tree":
			_place(outer, 0.0, 0.0, 0.0, 0.0, 78.0, 56.0, 78.0 + panel_width, maxf(290.0, minf(430.0, viewport.y - 96.0)))
		else:
			_place(outer, 0.0, 0.0, 0.0, 1.0, 78.0, 56.0, 78.0 + panel_width, -8.0)
	else:
		var page: String = str(_read("hub_page", "tree"))
		var panel_width: float = _information_panel_width(viewport.x, page)
		if page == "tree":
			_place(outer, 0.0, 0.0, 0.0, 0.0, 110.0, 112.0, 110.0 + panel_width, 392.0)
		else:
			_place(outer, 0.0, 0.0, 0.0, 1.0, 110.0, 96.0, 110.0 + panel_width, -116.0)

	var paper: PanelContainer = PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.custom_minimum_size.x = 0.0
	paper.clip_contents = true
	paper.add_theme_stylebox_override("panel", _frame_style(PAPER, BRASS, 8, 9))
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
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	var message: String = str(_read("hub_message", ""))
	if not message.is_empty():
		var status: Label = _paragraph(message, 14, ERROR_INK if _looks_like_error(message) else MOSS_DARK)
		status.max_lines_visible = 2
		status.tooltip_text = message
		_body.add_child(status)

	match str(_read("hub_page", "tree")):
		"team": _build_guardians_page()
		"armory": _build_armory_page()
		"collection": _build_collection_page()
		"growth": _build_growth_page()
		_: _build_tree_page()
	var tail: Control = Control.new()
	tail.custom_minimum_size = Vector2(0.0, 8.0)
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(tail)
	# Defender vive en el dock persistente inferior para mantener la acción siempre visible.


func _build_squad_dock(viewport: Vector2) -> void:
	var dock: PanelContainer = PanelContainer.new()
	dock.name = "RefugeSquadDock"
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE, BRASS, 9, 5))
	_root.add_child(dock)
	if _mobile_sheet:
		_place(dock, 0.0, 1.0, 1.0, 1.0, 8.0, -192.0, -8.0, -86.0)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 4)
		dock.add_child(stack)
		var squad: HBoxContainer = HBoxContainer.new()
		squad.add_theme_constant_override("separation", 4)
		stack.add_child(squad)
		var team: Array = _team()
		var heading: Label = _label("Escuadrón", 11, GOLD)
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		squad.add_child(heading)
		var count: Label = _label("%d/%d" % [team.size(), _capacity()], 12, PAPER_LIGHT)
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		squad.add_child(count)
		_add_squad_portraits(squad, team, 42.0, true)
		stack.add_child(_defend_button(44.0, 15))
	elif _compact_landscape:
		_place(dock, 1.0, 1.0, 1.0, 1.0, -300.0, -100.0, -8.0, -8.0)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 4)
		dock.add_child(stack)
		var squad: HBoxContainer = HBoxContainer.new()
		squad.add_theme_constant_override("separation", 4)
		stack.add_child(squad)
		var team: Array = _team()
		var heading: Label = _label(L10nScript.t("Escuadrón %d/%d") % [team.size(), _capacity()], 10, GOLD)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		squad.add_child(heading)
		_add_squad_portraits(squad, team, 34.0, true)
		stack.add_child(_defend_button(44.0, 14))
	else:
		_place(dock, 0.0, 1.0, 1.0, 1.0, 110.0, -100.0, -16.0, -14.0)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		dock.add_child(row)
		var team: Array = _team()
		var squad_heading: VBoxContainer = VBoxContainer.new()
		squad_heading.custom_minimum_size.x = 86.0
		squad_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		squad_heading.add_theme_constant_override("separation", 0)
		squad_heading.add_child(_label("ESCUADRÓN", 10, GOLD))
		squad_heading.add_child(_label("%d / %d" % [team.size(), _capacity()], 16, PAPER_LIGHT))
		squad_heading.add_child(_label("listos", 9, MUTED))
		row.add_child(squad_heading)
		_add_squad_portraits(row, team, 52.0, false)
		var spacer: Control = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		row.add_child(_defend_button(52.0, 17))


func _defend_button(height: float, font_size: int) -> Button:
	var defend: Button = _action_button("Defender", _invoke.bind("start_run", []), "primary")
	defend.name = "RefugeDefender"
	defend.custom_minimum_size = Vector2(300.0 if not _mobile_sheet and not _compact_landscape else 0.0, height)
	defend.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _mobile_sheet or _compact_landscape else Control.SIZE_SHRINK_END
	defend.add_theme_font_size_override("font_size", font_size)
	defend.disabled = not _can_defend()
	if defend.disabled:
		defend.tooltip_text = "Prepara dos o tres guardianes y asegúrate de que el guardado esté disponible."
	elif bool(_read("experimental_combat_29", false)):
		defend.tooltip_text = L10nScript.t("Comenzar la defensa: el círculo del Árbol ataca y los guardianes canalizan.")
	else:
		defend.tooltip_text = "Comenzar la defensa con el escuadrón actual."
	var glyph: Control = RefugeNavIcon.new()
	glyph.set("kind", "armory")
	glyph.set("tint", Color("2a1d0d"))
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph_size: float = 18.0
	_place(glyph, 0.0, 0.5, 0.0, 0.5, 14.0, -glyph_size * 0.5, 14.0 + glyph_size, glyph_size * 0.5)
	defend.add_child(glyph)
	return defend


func _add_squad_portraits(parent: HBoxContainer, team: Array, size: float, compact: bool) -> void:
	for member_value: Variant in team:
		var hero_id: String = _valid_hero(str(member_value))
		var info: Dictionary = _hero_info(hero_id)
		var card: Button = _action_button("", _inspect_home_guardian.bind(hero_id), "chip")
		card.name = "RefugeGuardian_" + hero_id
		card.custom_minimum_size = Vector2(size, size if compact else size + 16.0)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.tooltip_text = L10nScript.t("Editar %s") % str(info.get("name", HERO_NAMES[hero_id]))
		var portrait_size: float = size - 8.0
		var portrait: Control = _app.call("_portrait", hero_id, Vector2(portrait_size, portrait_size)) if is_instance_valid(_app) and _app.has_method("_portrait") else RefugeNavIcon.new()
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(portrait, 0.5, 0.0, 0.5, 0.0, -portrait_size * 0.5, 3.0, portrait_size * 0.5, 3.0 + portrait_size)
		card.add_child(portrait)
		if not compact:
			var name_label: Label = _label(str(info.get("name", HERO_NAMES[hero_id])), 9, INK)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.clip_text = true
			name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(name_label, 0.0, 1.0, 1.0, 1.0, 0.0, -18.0, 0.0, -1.0)
			card.add_child(name_label)
		parent.add_child(card)
	if team.size() < _capacity():
		var empty: Button = _action_button("+", _open_page.bind("team"), "chip")
		empty.name = "RefugeGuardian_add"
		empty.custom_minimum_size = Vector2(size, size if compact else size + 16.0)
		empty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		empty.tooltip_text = "Preparar otro guardián"
		empty.add_theme_font_size_override("font_size", 20)
		parent.add_child(empty)


func _build_tree_page() -> void:
	var objective: String = _home_objective_text()
	if not objective.is_empty():
		var objective_label: Label = _label(objective, 13, INK)
		objective_label.name = "RefugeObjective"
		objective_label.clip_text = true
		objective_label.tooltip_text = "Gana una defensa en el Claro del Guardián para abrir el Bosque otoñal."
		_body.add_child(objective_label)
	_build_home_hint()
	_build_difficulty_selector()
	_build_sanctuary_selector()


func _home_objective_text() -> String:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("get_sanctuary_state"):
		return ""
	var state: Dictionary = expedition.call("get_sanctuary_state")
	var unlocked: Variant = state.get("unlocked_ids", ["glade"])
	return "Vence al Guardián de la Raíz" if unlocked is Array and "autumn" not in unlocked else ""


func _build_home_team_summary() -> void:
	var team: Array = _team()
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 4)
	var squad_label: Label = _label("Escuadrón", 16, INK)
	squad_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(squad_label)
	heading.add_child(_label("%d/%d" % [team.size(), _capacity()], 12, MUTED))
	_body.add_child(heading)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for member_value: Variant in team:
		var hero_id: String = _valid_hero(str(member_value))
		var hero_info: Dictionary = _hero_info(hero_id)
		var card: Button = _action_button("", _inspect_home_guardian.bind(hero_id), "quiet")
		card.name = "RefugeGuardian_" + hero_id
		card.custom_minimum_size = Vector2(70.0, 76.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.tooltip_text = L10nScript.t("Ver %s y editar el escuadrón.") % str(hero_info.get("name", HERO_NAMES[hero_id]))
		var portrait: Control
		if is_instance_valid(_app) and _app.has_method("_portrait"):
			portrait = _app.call("_portrait", hero_id, Vector2(42.0, 47.0))
		else:
			portrait = RefugeNavIcon.new()
			portrait.set("kind", "team")
			portrait.set("tint", MOSS_DARK)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(portrait, 0.5, 0.0, 0.5, 0.0, -21.0, 2.0, 21.0, 49.0)
		card.add_child(portrait)
		var name_label: Label = _label(str(hero_info.get("name", HERO_NAMES[hero_id])), 12, INK)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(name_label, 0.0, 0.0, 1.0, 0.0, 2.0, 50.0, -2.0, 68.0)
		card.add_child(name_label)
		row.add_child(card)
	if team.is_empty():
		var empty: Label = _paragraph("Todavía no hay guardianes preparados.", 12, MUTED)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(empty)
	_body.add_child(row)


func _is_tree_command20_experience() -> bool:
	return str(_read("combat_profile_id", "")) in ["tree_command_20", "combat_29"]


func _build_tree_upgrades() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("preview_tree_upgrade"):
		return
	var state: Dictionary = expedition.call("tree_progress_state")
	var ranks: Dictionary = state.get("ranks", {})
	for branch: Array in [["vitalidad", "Raíces vitales", "+5% vida del árbol por rango", "ward", BRASS], ["precision", "Savia despierta", "+3% daño básico por rango", "volley", GOLD], ["renuevo", "Ciclo de renuevo", "−3% recarga de habilidades por rango", "mend", Color("8794a0")]]:
		var branch_id: String = branch[0]
		var rank: int = int(ranks.get(branch_id, 0))
		var offer: Dictionary = expedition.call("preview_tree_upgrade", branch_id)
		var price: String = "%d luz" % int(offer.get("cost", 0)) if bool(offer.get("ok", false)) else "Máximo"
		var button: Button = _action_button("", _purchase_tree_upgrade.bind(branch_id), "secondary")
		button.name = "RefugeUpgrade_" + branch_id
		button.custom_minimum_size.y = 72.0
		button.disabled = _is_read_only() or not bool(offer.get("ok", false)) or not bool(offer.get("affordable", false))
		button.tooltip_text = L10nScript.t("%s · Rango %d de 3 · %s · Coste: %s · Saldo: %d luz") % [L10nScript.content("tree_progress16", branch_id, "name", str(branch[1])), rank, L10nScript.content("tree_progress16", branch_id, "description", str(branch[2])), price, _light_total()]
		var contents: HBoxContainer = HBoxContainer.new()
		contents.add_theme_constant_override("separation", 8)
		contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(contents, 0.0, 0.0, 1.0, 1.0, 7.0, 5.0, -7.0, -5.0)
		var icon: Control = SkillIcon.new()
		icon.set("kind", str(branch[3]))
		icon.set("tint", branch[4])
		icon.custom_minimum_size = Vector2(30.0, 30.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contents.add_child(icon)
		var details: VBoxContainer = VBoxContainer.new()
		details.add_theme_constant_override("separation", 0)
		details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		details.add_child(_label("%s · %d/3" % [str(branch[1]), rank], 13, PAPER_LIGHT))
		details.add_child(_paragraph(str(branch[2]), 12, Color("ddd1ae")))
		contents.add_child(details)
		var price_label: Label = _label(price, 12, GOLD)
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price_label.custom_minimum_size.x = 42.0
		contents.add_child(price_label)
		button.add_child(contents)
		_body.add_child(button)


func _build_growth_page() -> void:
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 6)
	var title: Label = _label("Árbol", 18, INK)
	heading.add_child(title)
	var subtitle: Label = _label("Mejoras permanentes", 12, MUTED)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.clip_text = true
	subtitle.tooltip_text = "Mejoras permanentes para tus próximas defensas."
	heading.add_child(subtitle)
	_body.add_child(heading)
	_build_tree_upgrades()


func _purchase_tree_upgrade(branch_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir el progreso del árbol.")
		return
	var result: Dictionary = expedition.call("purchase_tree_upgrade", branch_id, _new_inventory_transaction_id("tree-upgrade"))
	if not bool(result.get("accepted", false)):
		_refresh_hub(L10nScript.t("No se pudo guardar la mejora: %s.") % str(result.get("reason", "error")))
		return
	_refresh_hub(L10nScript.t("La raíz creció al rango %d. Te quedan %d de luz.") % [int(result.get("rank", 0)), int(result.get("total_light", 0))])


func _build_sanctuary_selector() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("get_sanctuary_state"):
		return
	var state_value: Variant = expedition.call("get_sanctuary_state")
	if not state_value is Dictionary:
		return
	var options: Array = []
	if is_instance_valid(_app) and _app.has_method("get_sanctuary_options"):
		var option_value: Variant = _app.call("get_sanctuary_options")
		if option_value is Array:
			options = option_value
	if options.is_empty():
		var selected_id: String = str(state_value.get("selected_id", "glade"))
		var unlocked: Array = state_value.get("unlocked_ids", ["glade"])
		var completed: Array = state_value.get("completed_ids", [])
		options = [
			{"id": "glade", "title": "Claro del Guardián", "description": "Defiende el claro y su árbol central.", "locked_reason": "", "unlocked": "glade" in unlocked, "completed": "glade" in completed, "selected": selected_id == "glade"},
			{"id": "autumn", "title": "Bosque otoñal", "description": "Se abre al vencer en el Claro del Guardián.", "locked_reason": "Gana una defensa en el Claro del Guardián para desbloquearlo.", "unlocked": "autumn" in unlocked, "completed": "autumn" in completed, "selected": selected_id == "autumn"}
		]
	var section: HBoxContainer = HBoxContainer.new()
	section.add_theme_constant_override("separation", 4)
	var section_title: Label = _label("Santuarios", 17, INK)
	section_title.name = "RefugeSanctuariesTitle"
	section.add_child(section_title)
	_body.add_child(section)
	var grid: GridContainer = GridContainer.new()
	var sanctuary_panel_width: float = _information_panel_width(_app.get_viewport_rect().size.x, "tree") if is_instance_valid(_app) else 390.0
	grid.columns = 2 if sanctuary_panel_width >= 340.0 else 1
	var compact_cards: bool = grid.columns == 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 7)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option_value: Variant in options:
		if not option_value is Dictionary:
			continue
		var option: Dictionary = option_value
		var sanctuary_id: String = str(option.get("id", ""))
		var is_unlocked: bool = bool(option.get("unlocked", false))
		var is_selected: bool = bool(option.get("selected", false))
		var is_completed: bool = bool(option.get("completed", false))
		var title: String = str(option.get("title", SANCTUARY_NAMES.get(sanctuary_id, sanctuary_id)))
		var status_note: String = "Elegido" if is_selected else ("Superado" if is_completed else ("Abierto" if is_unlocked else "Gana en Claro"))
		var button: Button = _action_button("", _select_sanctuary.bind(sanctuary_id), "selected" if is_selected else "quiet")
		button.name = "RefugeSanctuary_" + sanctuary_id
		button.disabled = not is_unlocked or is_selected or _is_read_only()
		var description: String = str(option.get("description", ""))
		var locked_reason: String = str(option.get("locked_reason", "Gana una defensa en el Claro del Guardián para desbloquearlo."))
		button.tooltip_text = "%s. %s%s" % [title, description, " " + locked_reason if not is_unlocked else ""]
		button.custom_minimum_size = Vector2(0.0, 124.0)
		button.clip_contents = true
		var content: VBoxContainer = VBoxContainer.new()
		content.add_theme_constant_override("separation", 2)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(content, 0.0, 0.0, 1.0, 1.0, 5.0, 5.0, -5.0, -5.0)
		var art: TextureRect = TextureRect.new()
		art.custom_minimum_size = Vector2(0.0, 58.0)
		art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art_path: String = "res://assets/iteration16/terrain/santuario-otonio.png" if sanctuary_id == "autumn" else "res://assets/iteration14/terrain/santuario-cuatro-accesos.png"
		if ResourceLoader.exists(art_path):
			art.texture = load(art_path) as Texture2D
		if not is_unlocked:
			art.modulate = Color(0.62, 0.6, 0.52, 1.0)
		var name_label: Label = _label(title, 12, INK)
		name_label.name = "SanctuaryName"
		name_label.clip_text = true
		var status_label: Label = _label(status_note, 11, MOSS_DARK if is_unlocked else MUTED)
		status_label.name = "SanctuaryStatus"
		if compact_cards:
			# En una columna el texto va arriba: si el pliegue corta la tarjeta, corta la
			# imagen y nunca la línea de estado.
			content.add_child(name_label)
			content.add_child(status_label)
			content.add_child(art)
		else:
			content.add_child(art)
			content.add_child(name_label)
			content.add_child(status_label)
		button.add_child(content)
		var badge_text: String = "ELEGIDO" if is_selected else ("ABIERTO" if is_unlocked else "BLOQUEADO")
		var badge: Label = _label(badge_text, 8, GOLD if is_unlocked else MUTED)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_stylebox_override("normal", _frame_style(SLOT_HOLE, GOLD if is_selected else Color("3d3a30"), 4, 2))
		_place(badge, 1.0, 0.0, 1.0, 0.0, -70.0, 8.0, -8.0, 23.0)
		button.add_child(badge)
		grid.add_child(button)
	_body.add_child(grid)


func _inspect_home_guardian(hero_id: String) -> void:
	if not is_instance_valid(_app):
		return
	_app.set("hub_page", "team")
	if _app.has_method("_inspect_hero"):
		_app.call("_inspect_hero", hero_id)
	else:
		_app.set("inspected_hero", hero_id)
		_refresh_hub()


func _build_collection_page() -> void:
	var expedition: Variant = _read("expedition")
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	var title: Label = _label("Códice", 20, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_body.add_child(header)
	_body.add_child(_paragraph("Registro permanente de piezas. Vender una pieza no borra su descubrimiento.", 11, MUTED))
	if not is_instance_valid(expedition) or not expedition.has_method("collection_state"):
		_body.add_child(_paragraph("No se pudo leer la colección.", 13, ERROR_INK))
		return
	var collection: Dictionary = expedition.call("collection_state")
	var discovered_count: int = int(collection.get("discovered_count", 0))
	var total_count: int = int(collection.get("total_count", 0))
	var count_label: Label = _label(L10nScript.t("%d / %d piezas") % [discovered_count, total_count], 13, GOLD)
	header.add_child(count_label)

	var milestones: GridContainer = GridContainer.new()
	milestones.columns = 4
	milestones.add_theme_constant_override("h_separation", 4)
	milestones.add_theme_constant_override("v_separation", 4)
	milestones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(milestones)
	for milestone: Array in [["3", 5], ["6", 10], ["9", 15], ["12", 20]]:
		var milestone_id: String = milestone[0]
		var claimed: bool = milestone_id in collection.get("claimed_milestones", [])
		var unlocked: bool = discovered_count >= int(milestone_id)
		var status: String = "✓" if claimed else (L10nScript.t("+%d luz") % int(milestone[1]) if unlocked else L10nScript.t("%s pzs") % milestone_id)
		var milestone_button: Button = _action_button(status, _claim_collection_milestone.bind(milestone_id), "chip_active" if unlocked and not claimed else "chip")
		milestone_button.custom_minimum_size = Vector2(0.0, 44.0)
		milestone_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		milestone_button.add_theme_font_size_override("font_size", 10)
		milestone_button.disabled = claimed or not unlocked or _is_read_only()
		milestone_button.tooltip_text = L10nScript.t("%s piezas · %d luz%s") % [milestone_id, int(milestone[1]), L10nScript.t(" · ya reclamado") if claimed else (L10nScript.t(" · disponible") if unlocked else L10nScript.t(" · requiere más piezas"))]
		milestones.add_child(milestone_button)

	_add_hairline(_body)
	var entries: Variant = collection.get("items", [])
	if not entries is Array or entries.is_empty():
		_body.add_child(_paragraph("Todavía no hay piezas en el catálogo.", 13, MUTED))
		return
	var grid: GridContainer = GridContainer.new()
	grid.name = "CollectionGrid"
	grid.columns = 3 if not _mobile_sheet else (2 if _viewport_width() >= 360.0 else 1)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for entry_value: Variant in entries:
		if not entry_value is Dictionary:
			continue
		var definition: Dictionary = entry_value.get("definition", {})
		var discovered: bool = bool(entry_value.get("discovered", false))
		var tile: PanelContainer = PanelContainer.new()
		tile.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE if discovered else WOOD, BRASS if discovered else Color("3d3a30"), 7, 5))
		tile.custom_minimum_size = Vector2(0.0, 108.0)
		tile.clip_contents = true
		grid.add_child(tile)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 0)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(stack)
		if discovered:
			var icon: Control = _item_atlas_icon(definition, str(definition.get("slot", "weapon")), Vector2(56.0, 56.0))
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			stack.add_child(icon)
			var name_label: Label = _label(str(definition.get("name", "Pieza")), 9, INK)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_label.max_lines_visible = 2
			name_label.custom_minimum_size.y = 24.0
			stack.add_child(name_label)
			var meta: Label = _label("%s · %s" % [str(SLOT_NAMES.get(str(definition.get("slot", "")), "Equipo")), _affinity_name(str(definition.get("affinity", "")))], 8, BRASS)
			meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			meta.clip_text = true
			stack.add_child(meta)
		else:
			var unknown: Label = _label("?", 30, Color("5d584c"))
			unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			unknown.custom_minimum_size.y = 62.0
			stack.add_child(unknown)
			var hidden_name: Label = _label("Por descubrir", 9, MUTED)
			hidden_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hidden_name.clip_text = true
			stack.add_child(hidden_name)
			var slot_label: Label = _label(str(SLOT_NAMES.get(str(definition.get("slot", "")), "Equipo")), 8, Color("6f6656"))
			slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_label.clip_text = true
			stack.add_child(slot_label)
	_add_hairline(_body)
	_build_history_section(expedition)


func _claim_collection_milestone(milestone_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition): return
	var result: Dictionary = expedition.call("claim_collection_milestone", milestone_id)
	_refresh_hub(L10nScript.t("Colección: +%d luz.") % int(result.get("light", 0)) if bool(result.get("accepted", false)) else L10nScript.t("No se pudo reclamar el premio de colección."))


func _build_history_section(expedition: Variant) -> void:
	if not is_instance_valid(expedition) or not expedition.has_method("run_history"):
		return
	var panel: VBoxContainer = VBoxContainer.new()
	panel.name = "RefugeHistorySection"
	panel.add_theme_constant_override("separation", 4)
	_body.add_child(panel)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	var title: Label = _label(L10nScript.t("ÚLTIMAS DEFENSAS"), 13, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	panel.add_child(header)
	var history_value: Variant = expedition.call("run_history")
	var history: Array = history_value if history_value is Array else []
	if history.is_empty():
		panel.add_child(_paragraph(L10nScript.t("Aún no hay defensas registradas. Cada defensa deja una marca aquí."), 11, MUTED))
		return
	var shown: int = 0
	for entry_value: Variant in history:
		if shown >= 5:
			break
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var won: bool = bool(entry.get("won", false))
		var chapter: int = clampi(int(entry.get("chapter", 1)), 1, 3)
		var seconds: int = maxi(0, roundi(float(entry.get("elapsed_s", 0.0))))
		var light: int = maxi(0, int(entry.get("light", 0)))
		var result_text: String = L10nScript.t("Victoria") if won else L10nScript.t("Derrota")
		var row_text: String = L10nScript.t("%s · Capítulo %d · %02d:%02d · +%d luz") % [result_text, chapter, seconds / 60, seconds % 60, light]
		var row: Label = _label(row_text, 11, INK if won else MUTED)
		row.name = "RefugeHistoryRow_%d" % shown
		row.clip_text = true
		row.tooltip_text = row_text
		panel.add_child(row)
		shown += 1


func _build_guardians_page() -> void:
	_page_heading("Guardianes", "Elige quiénes defienden el árbol y revisa su estilo de ataque.")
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
	if not _is_tree_command20_experience():
		_add_divider(_body)
		_build_addon_slots()
	_add_divider(_body)
	_build_kit_presets()


func _build_hero_profile(hero_id: String, info: Dictionary) -> void:
	var profile: PanelContainer = PanelContainer.new()
	profile.add_theme_stylebox_override("panel", _frame_style(WOOD_LIGHT, BRASS, 8, 8))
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
	identity.add_child(_paragraph(_hero_equipment_summary(hero_id), 11, BRASS))
	var team: Array = _team()
	var in_team: bool = hero_id in team
	var team_action: Button = _action_button("Quitar del equipo" if in_team else "Añadir al equipo", _invoke.bind("_toggle_unit", [hero_id]), "secondary" if in_team else "primary")
	team_action.custom_minimum_size = Vector2(160.0, 44.0)
	team_action.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	team_action.add_theme_font_size_override("font_size", 11)
	team_action.disabled = not in_team and _team().size() >= _capacity()
	if team_action.disabled:
		team_action.tooltip_text = "El equipo ya tiene %d guardianes." % _capacity()
	identity.add_child(team_action)
	_maybe_reveal_selection(face, "hero", hero_id)
	_build_hero_stats(hero_id, info)
	_add_divider(_body)
	_body.add_child(_label("Demostración del patrón", 13, INK))
	var preview: Control = load("res://scripts/pattern_preview.gd").new()
	preview.custom_minimum_size = Vector2(0, 96)
	preview.call("configure", info, hero_id)
	preview.call("set_reduced_motion", bool(_read("reduced_motion", false)))
	_body.add_child(preview)
	_body.add_child(_paragraph("Alcance y forma reales del ataque. La demostración no aplica daño.", 11, MUTED))


func _build_hero_stats(hero_id: String, info: Dictionary) -> void:
	var damage: float = float(info.get("damage", 0.0))
	var interval: float = float(info.get("interval", 1.0))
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
		cell.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE, BRASS, 6, 6))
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
		var state_text: String = "Disponible" if member_index < 0 else "En el equipo"
		var card: Button = Button.new()
		card.text = ""
		card.name = "RefugeHeroPick_" + hero_id
		card.tooltip_text = "%s · %s" % [str(info.get("name", HERO_NAMES[hero_id])), state_text]
		card.custom_minimum_size = Vector2(0, 102)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_color_override("font_color", Color(0, 0, 0, 0))
		card.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
		var selected: bool = hero_id == inspected
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var bg: Color = Color("3a3024") if selected else PAPER_SHADE
			if state == "hover":
				bg = Color("343c41")
			card.add_theme_stylebox_override(state, _frame_style(bg, GOLD if selected else BRASS, 7, 4))
		card.add_theme_stylebox_override("focus", _frame_style(Color(0, 0, 0, 0), GOLD, 7, 0))
		card.pressed.connect(_inspect_hero.bind(hero_id))
		var face: Control = _app.call("_portrait", hero_id, Vector2(48, 54))
		face.custom_minimum_size = Vector2(48, 54)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(face, 0.5, 0.0, 0.5, 0.0, -24.0, 4.0, 24.0, 58.0)
		card.add_child(face)
		var picker_name: Label = _label(str(info.get("name", HERO_NAMES[hero_id])), 12, INK)
		picker_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		picker_name.clip_text = true
		picker_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(picker_name, 0.0, 0.0, 1.0, 0.0, 3.0, 58.0, -3.0, 76.0)
		card.add_child(picker_name)
		var state_label: Label = _label(state_text.to_upper(), 9, MOSS if member_index >= 0 else MUTED)
		state_label.name = "PickerState"
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state_label.clip_text = true
		state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(state_label, 0.0, 0.0, 1.0, 0.0, 3.0, 77.0, -3.0, 93.0)
		card.add_child(state_label)
		picker.add_child(card)


func _build_team_slots() -> void:
	var team: Array = _team()
	var capacity: int = _capacity()
	_body.add_child(_label(L10nScript.t("Equipo preparado · %d/%d") % [team.size(), capacity], 17, INK))
	var row: GridContainer = GridContainer.new()
	row.columns = 2 if _mobile_sheet else 3
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 6)
	_body.add_child(row)
	for slot: int in range(capacity):
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = 64
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var filled: bool = slot < team.size()
		card.add_theme_stylebox_override("panel", _frame_style(Color("3a3024") if filled else PAPER_SHADE, GOLD if filled else BRASS, 7, 6))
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
			identity.add_child(_label(str(info.get("name", HERO_NAMES.get(member, member))), 13, INK))
		else:
			var vacancy: VBoxContainer = VBoxContainer.new()
			vacancy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vacancy.add_theme_constant_override("separation", 1)
			contents.add_child(vacancy)
			vacancy.add_child(_label("Disponible", 13, MUTED))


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
		var disclosure: Button = _action_button(title + (L10nScript.t(" · Cerrar") if expanded else L10nScript.t(" · Ver")), _toggle_skill_detail.bind(hero_id, index), "quiet")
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
	_body.add_child(_label("Raíces de apoyo", 18, INK))
	_body.add_child(_paragraph("Elige qué ayuda al árbol mientras los guardianes atacan.", 12, MUTED))
	var loadout_value: Variant = _read("addon_loadout", [])
	var loadout: Array = loadout_value if loadout_value is Array else []
	var row: BoxContainer = VBoxContainer.new() if _mobile_sheet else HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_body.add_child(row)
	for slot: int in range(2):
		var side: String = "RAÍZ I" if slot == 0 else "RAÍZ II"
		var kind: String = str(loadout[slot]) if slot < loadout.size() else "empty"
		if not ADDON_IDS.has(kind):
			kind = "empty"
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE, BRASS, 7, 6))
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
			return "Hiere a las amenazas que se acercan."
		"frost":
			return "Daña y ralentiza a las amenazas."
		_:
			return "Esta raíz queda libre."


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
	_body.add_theme_constant_override("separation", 6)
	if bool(_app.get_meta("refuge_open_junk", false)):
		_app.set_meta("refuge_open_junk", false)
		_app.set_meta("refuge_armory_mode", "equipment")
		_prepare_junk_from_result()
	if not _mobile_sheet and not _compact_landscape:
		var title: Label = _label("Armería", 20, INK)
		title.tooltip_text = "Equipa y prepara a tus guardianes."
		_body.add_child(title)
	_build_armory_subnav()
	match _armory_mode():
		"gems": _build_armory_gems_page()
		"forge": _build_armory_forge_page()
		_: _build_armory_equipment_page()


func _armory_mode() -> String:
	var value: String = str(_app.get_meta("refuge_armory_mode", "equipment"))
	return value if value in ["equipment", "gems", "forge"] else "equipment"


func _build_armory_subnav() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entry: Array in [["equipment", "Equipo", "armory"], ["gems", "Gemas", "gem"], ["forge", "Forja", "forge"]]:
		var mode: String = str(entry[0])
		var button: Button = _action_button("", _set_armory_mode.bind(mode), "tab_active" if _armory_mode() == mode else "tab")
		button.name = "RefugeArmoryMode_" + mode
		button.custom_minimum_size.y = 44.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12)
		button.tooltip_text = str(entry[1])
		var content := HBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 4)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(content, 0, 0, 1, 1, 5, 2, -5, -2)
		button.add_child(content)
		var icon: Control = RefugeNavIcon.new()
		icon.set("kind", str(entry[2]))
		icon.set("tint", GOLD if _armory_mode() == mode else MUTED)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(14, 14)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(icon)
		var caption: Label = _label(str(entry[1]), 12, INK)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(caption)
		row.add_child(button)
	_body.add_child(row)


func _set_armory_mode(mode: String) -> void:
	if mode not in ["equipment", "gems", "forge"]:
		return
	if _armory_mode() == "equipment":
		_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_app.set_meta("refuge_armory_mode", mode)
	_refresh_hub()


func _build_armory_equipment_page() -> void:
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)

	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_body.add_child(_paragraph("No se pudo abrir el inventario de equipo.", 13, ERROR_INK))
		return
	var slot_id: String = _selected_item_slot(hero_id)
	var current_id: String = str(expedition.call("equipped_instance_id", hero_id, slot_id))
	var equipped_locations: Dictionary = _equipped_item_locations(expedition)
	if not _compact_armory_screen() or bool(_app.get_meta("refuge_compact_build_expanded", false)):
		_build_armory_slot_select(hero_id, slot_id, expedition, current_id, equipped_locations)

	var filter_mode: String = _armory_filter_mode()
	var sort_mode: String = _armory_sort_mode()
	var entries: Array[Dictionary] = _armory_entries(expedition, hero_id, slot_id, filter_mode, sort_mode)
	var selected_key: String = "refuge_item_candidate_%s_%s" % [hero_id, slot_id]
	var selected_id: String = str(_app.get_meta(selected_key, current_id))
	var selected_owned: bool = false
	for entry: Dictionary in entries:
		if str(entry.get("instance", {}).get("instance_id", "")) == selected_id:
			selected_owned = true
			break
	if not selected_owned:
		selected_id = current_id if _armory_entry_exists(entries, current_id) else ""
		if selected_id.is_empty():
			for entry: Dictionary in entries:
				if bool(entry.get("compatible", true)):
					selected_id = str(entry.get("instance", {}).get("instance_id", ""))
					break
		if selected_id.is_empty() and not entries.is_empty():
			selected_id = str(entries[0].get("instance", {}).get("instance_id", ""))
		_app.set_meta(selected_key, selected_id)

	var selected_compatible: bool = false
	for entry: Dictionary in entries:
		if str(entry.get("instance", {}).get("instance_id", "")) == selected_id:
			selected_compatible = bool(entry.get("compatible", true))
			break
	_build_armory_controls(hero_id, slot_id, filter_mode, sort_mode, entries.size(), selected_id, current_id, selected_compatible)

	if not selected_id.is_empty() and not _compact_armory_actions():
		_build_armory_item_inspector(hero_id, slot_id, selected_id, current_id, expedition, equipped_locations)

	if entries.is_empty():
		var empty_card: PanelContainer = PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, Color("554330"), 8, 12))
		var empty_stack: VBoxContainer = VBoxContainer.new()
		empty_stack.add_theme_constant_override("separation", 3)
		empty_card.add_child(empty_stack)
		empty_stack.add_child(_label("Ranura vacía", 14, INK))
		empty_stack.add_child(_paragraph("Consigue piezas en una defensa o revisa el mercado. Tu equipo actual no se modifica.", 11, MUTED))
		_body.add_child(empty_card)
	else:
		_build_armory_grid(entries, hero_id, slot_id, selected_id, current_id, equipped_locations)
	if not selected_id.is_empty() and _compact_armory_actions():
		_build_armory_item_inspector(hero_id, slot_id, selected_id, current_id, expedition, equipped_locations)
		var back: Button = _action_button("Volver a piezas", _reveal_armory_grid, "chip")
		back.name = "ArmoryBackToItems"
		_body.add_child(back)
	_build_armory_junk_service()
	_build_armory_market_service(expedition)
	_restore_armory_scroll()


func _build_armory_slot_select(hero_id: String, slot_id: String, expedition: Variant, current_id: String, equipped_locations: Dictionary) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	for candidate_slot: String in ITEM_SLOTS:
		var active: bool = slot_id == candidate_slot
		var card: Button = _action_button("", _select_item_slot.bind(hero_id, candidate_slot), "slot_active" if active else "slot")
		card.name = "RefugeArmorySlot_" + candidate_slot
		var card_height: float = 80.0 if _mobile_sheet else 86.0
		var icon_side: float = 50.0 if _mobile_sheet else 56.0
		var text_left: float = 8.0 + icon_side + 4.0
		card.custom_minimum_size = Vector2(0.0, card_height)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		var equipped: Dictionary = _equipped_item(hero_id, candidate_slot)
		var definition: Dictionary = equipped.get("definition", {})
		var instance: Dictionary = equipped.get("instance", {})
		var icon: Control
		if not definition.is_empty():
			icon = _item_atlas_icon(definition, candidate_slot, Vector2(icon_side, icon_side))
			card.tooltip_text = L10nScript.t("%s · rango %d") % [_visible_item_name(definition), int(instance.get("rank", 1))]
		else:
			var glyph: Control = RefugeNavIcon.new()
			glyph.set("kind", "armory" if candidate_slot == "weapon" else "gem")
			glyph.set("tint", Color("6f6656"))
			glyph.custom_minimum_size = Vector2(icon_side - 8.0, icon_side - 8.0)
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon = glyph
			card.tooltip_text = L10nScript.t("Ranura %s vacía.") % str(SLOT_NAMES[candidate_slot]).to_lower()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(icon, 0.0, 0.5, 0.0, 0.5, 8.0, -icon_side * 0.5, 8.0 + icon_side, icon_side * 0.5)
		card.add_child(icon)
		var slot_label: Label = _label(str(SLOT_NAMES[candidate_slot]).to_upper(), 9, GOLD)
		slot_label.clip_text = true
		slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(slot_label, 0.0, 0.0, 1.0, 0.0, text_left, 9.0, -6.0, 21.0)
		card.add_child(slot_label)
		var name_label: Label = _label(_visible_item_name(definition) if not definition.is_empty() else "Sin pieza", 12, INK if not definition.is_empty() else MUTED)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.clip_text = true
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(name_label, 0.0, 0.0, 1.0, 0.0, text_left, 23.0, -6.0, 42.0)
		card.add_child(name_label)
		var meta: String = "R%d · %s" % [int(instance.get("rank", 1)), _affinity_name(str(definition.get("affinity", "")))] if not definition.is_empty() else "Vacía · elige una pieza"
		var meta_label: Label = _label(meta, 10, BRASS if not definition.is_empty() else MUTED)
		meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		meta_label.clip_text = true
		meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(meta_label, 0.0, 0.0, 1.0, 0.0, text_left, 43.0, -6.0, 62.0)
		card.add_child(meta_label)
		row.add_child(card)


func _build_armory_gems_page() -> void:
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)
	_build_gem_section(hero_id)


func _build_armory_forge_page() -> void:
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)
	var slot_id: String = _selected_item_slot(hero_id)
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_body.add_child(_paragraph("No se pudo abrir la forja.", 13, ERROR_INK))
		return
	var current_id: String = str(expedition.call("equipped_instance_id", hero_id, slot_id))
	_build_armory_slot_select(hero_id, slot_id, expedition, current_id, _equipped_item_locations(expedition))
	var selected_key: String = "refuge_item_candidate_%s_%s" % [hero_id, slot_id]
	var selected_id: String = str(_app.get_meta(selected_key, ""))
	if selected_id.is_empty():
		selected_id = str(expedition.call("equipped_instance_id", hero_id, slot_id))
	if selected_id.is_empty():
		_body.add_child(_paragraph("Elige una pieza en Equipo para usar la forja.", 12, MUTED))
		_body.add_child(_action_button("Elegir pieza", _set_armory_mode.bind("equipment"), "secondary"))
		return
	var instance: Dictionary = expedition.call("item_instance", selected_id)
	if instance.is_empty():
		_body.add_child(_paragraph("La pieza elegida ya no está en el inventario.", 12, MUTED))
		_body.add_child(_action_button("Elegir otra pieza", _set_armory_mode.bind("equipment"), "secondary"))
		return
	var definition: Dictionary = expedition.call("item_definition", str(instance.get("definition_id", "")))
	if definition.is_empty():
		_body.add_child(_paragraph("No se pudo leer esta pieza.", 12, ERROR_INK))
		return
	_build_forge_section(expedition, selected_id, instance, definition)


func _build_armory_item_inspector(hero_id: String, slot_id: String, selected_id: String, current_id: String, expedition: Variant, equipped_locations: Dictionary) -> void:
	var selected_entry: Dictionary = expedition.call("item_instance", selected_id)
	var selected_definition: Dictionary = expedition.call("item_definition", str(selected_entry.get("definition_id", "")))
	var compatible_heroes: Array = selected_definition.get("compatible_heroes", [])
	if hero_id not in compatible_heroes:
		_build_incompatible_item_inspector(hero_id, selected_id, selected_entry, selected_definition, current_id, equipped_locations)
		return
	var comparison: Dictionary = expedition.call("compare_item", hero_id, slot_id, selected_id, _team())
	if not bool(comparison.get("accepted", false)):
		var reason: String = str(comparison.get("reason", ""))
		var message: String = "No se pudo comparar esta pieza."
		if reason == "already_equipped":
			var owner_id: String = str(comparison.get("equipped_hero_id", ""))
			var owner_name: String = str(_hero_info(owner_id).get("name", HERO_NAMES.get(owner_id, owner_id)))
			var owner_slot: String = str(SLOT_NAMES.get(str(comparison.get("equipped_slot_id", "")), "ranura"))
			message = L10nScript.t("En uso por %s en %s. Retírala allí para equiparla aquí.") % [owner_name, owner_slot.to_lower()]
		_body.add_child(_paragraph(message, 11, MUTED))
		return

	var selected_effect: String = _item_effect_text(selected_definition.get("effect", {}))
	var current_definition: Dictionary = comparison.get("current", {}).get("definition", {})
	var current_effect: String = _item_effect_text(current_definition.get("effect", {}))
	var current_exists: bool = not str(comparison.get("current", {}).get("instance", {}).get("instance_id", "")).is_empty()

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "ArmoryItemDetail"
	panel.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE, GOLD if selected_id != current_id else BRASS, 8, 7))
	_body.add_child(panel)
	var layout: HBoxContainer = HBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var icon: Control = _item_atlas_icon(selected_definition, slot_id, Vector2(56.0, 56.0))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(icon)

	var details: VBoxContainer = VBoxContainer.new()
	details.add_theme_constant_override("separation", 1)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.custom_minimum_size.x = 0.0
	layout.add_child(details)
	var name_label: Label = _label(_visible_item_name(selected_definition), 14, INK)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	details.add_child(name_label)
	var state: String = "En uso" if selected_id == current_id else "%s · R%d" % [_affinity_name(str(selected_definition.get("affinity", ""))), int(selected_entry.get("rank", 1))]
	if bool(selected_definition.get("legacy", false)):
		state += " · Conservada"
	details.add_child(_label(state, 9, GOLD))
	var effect_label: Label = _label(selected_effect, 11, MOSS_DARK)
	effect_label.clip_text = true
	effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	effect_label.tooltip_text = selected_effect
	details.add_child(effect_label)
	var compare_text: String = (L10nScript.t("Ahora · %s") % current_effect) if current_exists else L10nScript.t("Ranura vacía ahora")
	var compare_label: Label = _label(compare_text, 10, MUTED)
	compare_label.clip_text = true
	compare_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	compare_label.tooltip_text = compare_text
	details.add_child(compare_label)

	var actions: BoxContainer = HBoxContainer.new() if not _mobile_sheet else VBoxContainer.new()
	actions.add_theme_constant_override("separation", 5)
	if _mobile_sheet:
		actions.custom_minimum_size.x = 88.0
	else:
		actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var action_width: float = 88.0 if _mobile_sheet else 76.0
	layout.add_child(actions)
	if selected_id == current_id:
		var equipped_button: Button = _action_button("Equipado", Callable(), "selected")
		equipped_button.disabled = true
		equipped_button.custom_minimum_size = Vector2(action_width, 44.0)
		equipped_button.add_theme_font_size_override("font_size", 11)
		actions.add_child(equipped_button)
		var remove_button: Button = _action_button("Retirar", _unequip_item.bind(hero_id, slot_id, selected_id), "chip")
		remove_button.custom_minimum_size = Vector2(action_width, 44.0)
		remove_button.add_theme_font_size_override("font_size", 11)
		remove_button.disabled = _is_read_only()
		actions.add_child(remove_button)
	else:
		var equip_button: Button = _action_button("Equipar", _equip_armory_item.bind(hero_id, slot_id, selected_id), "primary")
		equip_button.custom_minimum_size = Vector2(action_width, 44.0)
		equip_button.add_theme_font_size_override("font_size", 12)
		equip_button.disabled = _is_read_only()
		actions.add_child(equip_button)
		if bool(selected_definition.get("sellable", true)):
			var sell_button: Button = _action_button(L10nScript.t("Vender %d") % (int(selected_definition.get("sell_value", 0)) * int(selected_entry.get("rank", 1))), _confirm_sell_item.bind(selected_id, selected_definition), "chip")
			sell_button.custom_minimum_size = Vector2(action_width, 44.0)
			sell_button.add_theme_font_size_override("font_size", 10)
			sell_button.tooltip_text = "Vender esta pieza por luz."
			sell_button.disabled = _is_read_only()
			actions.add_child(sell_button)


func _build_armory_junk_service() -> void:
	_add_hairline(_body)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_body.add_child(row)
	var label: Label = _label("CHATARRA SEGURA", 9, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.tooltip_text = "Solo se ofrecen duplicados comunes o poco comunes dominados por otra copia retenida. Nunca se vende equipo en uso, protegido, con gemas ni piezas raras."
	row.add_child(label)
	var review: Button = _action_button("Revisar", _preview_junk_sale, "chip")
	review.custom_minimum_size = Vector2(76.0, 44.0)
	review.size_flags_horizontal = Control.SIZE_SHRINK_END
	review.add_theme_font_size_override("font_size", 10)
	review.tooltip_text = "Ver una propuesta antes de vender cualquier duplicado."
	review.disabled = _is_read_only()
	row.add_child(review)
	var preview_value: Variant = _app.get_meta("refuge_junk_preview", {})
	if not preview_value is Dictionary or (preview_value as Dictionary).is_empty():
		return
	var preview: Dictionary = preview_value
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, BRASS, 7, 7))
	_body.add_child(panel)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	panel.add_child(stack)
	if not bool(preview.get("accepted", false)):
		stack.add_child(_paragraph("No se pudo preparar la venta segura.", 11, ERROR_INK))
	else:
		var ids: Array = preview.get("ids", [])
		var proceeds: int = int(preview.get("proceeds", 0))
		if ids.is_empty():
			stack.add_child(_label("Sin duplicados que vender", 12, INK))
			stack.add_child(_paragraph("Se conserva todo el equipo en uso, las piezas con gemas y las rarezas altas.", 10, MUTED))
		else:
			stack.add_child(_label(L10nScript.t("%d piezas · +%d luz") % [ids.size(), proceeds], 13, GOLD))
			var names: Array[String] = []
			for item_value: Variant in preview.get("items", []):
				if item_value is Dictionary:
					names.append(str(item_value.get("name", "Pieza")))
			var list: Label = _paragraph(", ".join(names), 10, MUTED)
			list.max_lines_visible = 2
			stack.add_child(list)
			stack.add_child(_paragraph("Se conserva la mejor copia y todo el equipo equipado.", 10, BRASS))
			var actions: HBoxContainer = HBoxContainer.new()
			actions.add_theme_constant_override("separation", 5)
			stack.add_child(actions)
			var confirm: Button = _action_button("Confirmar venta", _confirm_junk_sale, "primary")
			confirm.custom_minimum_size = Vector2(0.0, 44.0)
			confirm.add_theme_font_size_override("font_size", 11)
			confirm.disabled = _is_read_only()
			actions.add_child(confirm)
			var cancel: Button = _action_button("Cancelar", _cancel_junk_sale, "chip")
			cancel.custom_minimum_size = Vector2(82.0, 44.0)
			cancel.add_theme_font_size_override("font_size", 11)
			actions.add_child(cancel)
			return
	var close: Button = _action_button("Cerrar", _cancel_junk_sale, "chip")
	close.custom_minimum_size = Vector2(80.0, 44.0)
	close.add_theme_font_size_override("font_size", 11)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	stack.add_child(close)


func _preview_junk_sale() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return
	var preview: Dictionary = expedition.call("preview_junk_sale")
	_app.set_meta("refuge_junk_preview", preview)
	_app.set_meta("refuge_junk_tx", _new_inventory_transaction_id("junk-sale"))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _cancel_junk_sale() -> void:
	_app.set_meta("refuge_junk_preview", {})
	_app.set_meta("refuge_junk_tx", "")
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _confirm_junk_sale() -> void:
	var preview_value: Variant = _app.get_meta("refuge_junk_preview", {})
	var expedition: Variant = _read("expedition")
	if not preview_value is Dictionary or not is_instance_valid(expedition):
		return
	var preview: Dictionary = preview_value
	var ids: Array = preview.get("ids", [])
	if ids.is_empty():
		_cancel_junk_sale()
		return
	var transaction_id: String = str(_app.get_meta("refuge_junk_tx", ""))
	if transaction_id.is_empty():
		transaction_id = _new_inventory_transaction_id("junk-sale")
	var result: Dictionary = expedition.call("sell_junk_items", ids, transaction_id)
	_app.set_meta("refuge_junk_preview", {})
	_app.set_meta("refuge_junk_tx", "")
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	if bool(result.get("accepted", false)):
		_refresh_hub(L10nScript.t("Chatarra: +%d luz por %d piezas.") % [int(result.get("proceeds", 0)), ids.size()])
	else:
		var error: String = str(expedition.get("last_error"))
		_refresh_hub(error if not error.is_empty() else "No se pudo completar la venta segura.")


func _build_armory_market_service(expedition: Variant) -> void:
	_add_hairline(_body)
	var market_state: Variant = _expedition_data().get("market", {})
	var credits: int = int(market_state.get("refresh_credits", 0)) if market_state is Dictionary else 0
	var open: bool = bool(_app.get_meta("refuge_market_open", false))
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	_body.add_child(header)
	var label: Label = _label("MERCADO", 9, GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.tooltip_text = "Cuatro ofertas deterministas del catálogo Momoi. Compra una vez por ciclo; el refresco gratuito se gana al completar una defensa."
	header.add_child(label)
	if credits > 0:
		var refresh: Button = _action_button("Renovar · %d" % credits, _refresh_market_offers, "chip")
		refresh.custom_minimum_size = Vector2(92.0, 44.0)
		refresh.size_flags_horizontal = Control.SIZE_SHRINK_END
		refresh.add_theme_font_size_override("font_size", 10)
		refresh.tooltip_text = "Usa un crédito ganado en una defensa completada."
		refresh.disabled = _is_read_only()
		header.add_child(refresh)
	var toggle: Button = _action_button("Ocultar" if open else "Ver ofertas", _toggle_market_section, "chip")
	toggle.custom_minimum_size = Vector2(88.0, 44.0)
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
	toggle.add_theme_font_size_override("font_size", 10)
	header.add_child(toggle)
	if not open:
		return
	var offers: Array[Dictionary] = expedition.call("market_offers")
	if offers.is_empty():
		_body.add_child(_paragraph("El mercado no está disponible en este guardado.", 11, MUTED))
		return
	var grid: GridContainer = GridContainer.new()
	grid.name = "ArmoryMarketGrid"
	grid.columns = 2 if _viewport_width() >= 360.0 else 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for offer: Dictionary in offers:
		grid.add_child(_make_market_card(offer))


func _make_market_card(offer: Dictionary) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var purchased: bool = bool(offer.get("purchased", false))
	var affordable: bool = bool(offer.get("affordable", false))
	panel.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, GOLD if affordable and not purchased else Color("3d3a30"), 7, 6))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	panel.add_child(stack)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	stack.add_child(row)
	var definition: Dictionary = offer.get("definition", {})
	var icon: Control = _item_atlas_icon(definition, str(definition.get("slot", "weapon")), Vector2(40.0, 40.0))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var details: VBoxContainer = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 0)
	row.add_child(details)
	var name_label: Label = _label(str(offer.get("name", "Pieza")), 11, INK)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	details.add_child(name_label)
	details.add_child(_label(L10nScript.t("R%d · %d luz") % [int(offer.get("rank", 1)), int(offer.get("price", 0))], 10, GOLD if affordable else MUTED))
	var buy_text: String = "Comprado" if purchased else (L10nScript.t("Comprar %d") % int(offer.get("price", 0)) if affordable else L10nScript.t("Faltan %d") % maxi(int(offer.get("price", 0)) - _light_total(), 0))
	var buy: Button = _action_button(buy_text, _purchase_market_offer.bind(str(offer.get("offer_id", ""))), "chip" if (purchased or not affordable) else "primary")
	buy.custom_minimum_size = Vector2(0.0, 44.0)
	buy.add_theme_font_size_override("font_size", 10)
	buy.disabled = purchased or not affordable or _is_read_only()
	if purchased:
		buy.tooltip_text = "Compra ya registrada en este ciclo."
	elif not affordable:
		buy.tooltip_text = "Necesitas %d luz más." % maxi(int(offer.get("price", 0)) - _light_total(), 0)
	stack.add_child(buy)
	return panel


func _toggle_market_section() -> void:
	_app.set_meta("refuge_market_open", not bool(_app.get_meta("refuge_market_open", false)))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _purchase_market_offer(offer_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or offer_id.is_empty():
		return
	var result: Dictionary = expedition.call("purchase_market_offer", offer_id, _new_inventory_transaction_id("market"))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	if bool(result.get("accepted", false)):
		_refresh_hub(L10nScript.t("Compra registrada. Saldo: %d luz.") % int(result.get("total_light", _light_total())))
	else:
		var error: String = str(expedition.get("last_error"))
		_refresh_hub(error if not error.is_empty() else "No se pudo comprar la oferta.")


func _refresh_market_offers() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return
	var result: Dictionary = expedition.call("refresh_market", _new_inventory_transaction_id("market-refresh"))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	if bool(result.get("accepted", false)):
		_refresh_hub("Mercado renovado con un crédito de defensa.")
	else:
		var error: String = str(expedition.get("last_error"))
		_refresh_hub(error if not error.is_empty() else "No hay créditos para renovar el mercado.")


func _viewport_width() -> float:
	if is_instance_valid(_app):
		return _app.get_viewport_rect().size.x
	return 1440.0


func _equip_armory_item(hero_id: String, slot_id: String, instance_id: String) -> void:
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_invoke("_equip_item", [hero_id, slot_id, instance_id])


func _armory_filter_mode() -> String:
	var value: String = str(_app.get_meta("refuge_armory_filter", "hero"))
	return value if value in ["hero", "squad"] else "hero"


func _armory_sort_mode() -> String:
	var value: String = str(_app.get_meta("refuge_armory_sort", "recent"))
	return value if value in ["recent", "compatible"] else "recent"


func _toggle_armory_filter() -> void:
	_app.set_meta("refuge_armory_filter", "squad" if _armory_filter_mode() == "hero" else "hero")
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _toggle_armory_sort() -> void:
	_app.set_meta("refuge_armory_sort", "compatible" if _armory_sort_mode() == "recent" else "recent")
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _build_armory_controls(hero_id: String, slot_id: String, filter_mode: String, sort_mode: String, count: int, selected_id: String = "", current_id: String = "", selected_compatible: bool = false) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_body.add_child(row)
	var pieces_label: Label = _label(L10nScript.t("Piezas · %d") % count, 12, INK)
	pieces_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pieces_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pieces_label.clip_text = true
	pieces_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pieces_label.tooltip_text = "Piezas disponibles para la ranura elegida."
	row.add_child(pieces_label)
	var filter_button: Button = _action_button("Guardián" if filter_mode == "hero" else "Escuadrón", _toggle_armory_filter, "chip_active" if filter_mode == "squad" else "chip")
	filter_button.custom_minimum_size = Vector2(68.0, 44.0)
	filter_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	filter_button.add_theme_font_size_override("font_size", 10)
	filter_button.tooltip_text = "Piezas del guardián inspeccionado o de todo el escuadrón desplegado."
	row.add_child(filter_button)
	var sort_button: Button = _action_button("Reciente" if sort_mode == "recent" else "Compatible", _toggle_armory_sort, "chip")
	sort_button.custom_minimum_size = Vector2(66.0, 44.0)
	sort_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	sort_button.add_theme_font_size_override("font_size", 10)
	sort_button.tooltip_text = "Reciente usa el orden de adquisición del inventario; Compatible prioriza la clase y el rango."
	row.add_child(sort_button)
	if _compact_armory_actions() and not selected_id.is_empty() and (selected_id == current_id or selected_compatible):
		_build_armory_quick_action(row, hero_id, slot_id, selected_id, current_id)


func _build_armory_quick_action(row: HBoxContainer, hero_id: String, slot_id: String, selected_id: String, current_id: String) -> void:
	var equipped: bool = selected_id == current_id
	var text: String = L10nScript.t("Retirar") if equipped else L10nScript.t("Equipar")
	var callback: Callable = _unequip_item.bind(hero_id, slot_id, selected_id) if equipped else _equip_armory_item.bind(hero_id, slot_id, selected_id)
	var button: Button = _action_button(text, callback, "chip" if equipped else "primary")
	button.name = "ArmoryQuickAction"
	button.custom_minimum_size = Vector2(64.0, 44.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.add_theme_font_size_override("font_size", 10)
	button.disabled = _is_read_only()
	button.tooltip_text = L10nScript.t("Retira la pieza equipada y devuélvela al inventario.") if equipped else L10nScript.t("Equipa la pieza elegida sin desplazarte por el mosaico.")
	row.add_child(button)


func _armory_entries(expedition: Variant, hero_id: String, slot_id: String, filter_mode: String, sort_mode: String) -> Array[Dictionary]:
	var by_id: Dictionary = {}
	for entry_value: Variant in expedition.call("available_items", hero_id, slot_id):
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		entry["compatible"] = true
		by_id[str(entry.get("instance", {}).get("instance_id", ""))] = entry
	if filter_mode == "squad":
		for squad_hero: String in _armory_squad_heroes(hero_id):
			for entry_value: Variant in expedition.call("available_items", squad_hero, slot_id):
				if not entry_value is Dictionary:
					continue
				var entry: Dictionary = entry_value
				var instance_id: String = str(entry.get("instance", {}).get("instance_id", ""))
				if by_id.has(instance_id):
					continue
				entry["compatible"] = hero_id in entry.get("definition", {}).get("compatible_heroes", [])
				by_id[instance_id] = entry
		for squad_hero: String in _armory_squad_heroes(hero_id):
			var equipped_id: String = str(expedition.call("equipped_instance_id", squad_hero, slot_id))
			if equipped_id.is_empty() or by_id.has(equipped_id):
				continue
			var instance: Dictionary = expedition.call("item_instance", equipped_id)
			if instance.is_empty():
				continue
			var definition: Dictionary = expedition.call("item_definition", str(instance.get("definition_id", "")))
			by_id[equipped_id] = {"instance": instance, "definition": definition, "compatible": hero_id in definition.get("compatible_heroes", [])}
	var entries: Array[Dictionary] = []
	for value: Variant in by_id.values():
		if value is Dictionary:
			entries.append(value)
	var inventory_index: Dictionary = {}
	var inventory: Variant = _expedition_data().get("items", {}).get("inventory", [])
	if inventory is Array:
		for index: int in range(inventory.size()):
			if inventory[index] is Dictionary:
				inventory_index[str(inventory[index].get("instance_id", ""))] = index
	if sort_mode == "recent":
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_id: String = str(a.get("instance", {}).get("instance_id", ""))
			var b_id: String = str(b.get("instance", {}).get("instance_id", ""))
			var a_index: int = int(inventory_index.get(a_id, -1))
			var b_index: int = int(inventory_index.get(b_id, -1))
			if a_index != b_index:
				return a_index > b_index
			return a_id < b_id)
	else:
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_compatible: bool = bool(a.get("compatible", false))
			var b_compatible: bool = bool(b.get("compatible", false))
			if a_compatible != b_compatible:
				return a_compatible
			var a_rank: int = int(a.get("instance", {}).get("rank", 1))
			var b_rank: int = int(b.get("instance", {}).get("rank", 1))
			if a_rank != b_rank:
				return a_rank > b_rank
			var a_name: String = str(a.get("definition", {}).get("name", ""))
			var b_name: String = str(b.get("definition", {}).get("name", ""))
			var name_cmp: int = a_name.naturalnocasecmp_to(b_name)
			if name_cmp != 0:
				return name_cmp < 0
			return str(a.get("instance", {}).get("instance_id", "")) < str(b.get("instance", {}).get("instance_id", "")))
	return entries


func _armory_squad_heroes(hero_id: String) -> Array[String]:
	var result: Array[String] = []
	for member: Variant in _team():
		var member_id: String = str(member)
		if member_id in HEROES and member_id not in result:
			result.append(member_id)
	if result.is_empty() and hero_id in HEROES:
		result.append(hero_id)
	return result


func _armory_entry_exists(entries: Array[Dictionary], instance_id: String) -> bool:
	if instance_id.is_empty():
		return false
	for entry: Dictionary in entries:
		if str(entry.get("instance", {}).get("instance_id", "")) == instance_id:
			return true
	return false


func _armory_grid_columns() -> int:
	var width: float = 393.0
	if _app != null and _app.is_inside_tree():
		width = _app.get_viewport_rect().size.x
	if _compact_landscape:
		return 3
	if not _mobile_sheet:
		return 3
	if width >= 360.0:
		return 2
	return 1


func _armory_columns_for_width(width: float) -> int:
	if width < 300.0:
		return 1
	if width < 470.0:
		return 2
	return 3


func _build_armory_grid(entries: Array[Dictionary], hero_id: String, slot_id: String, selected_id: String, current_id: String, equipped_locations: Dictionary) -> void:
	var grid: GridContainer = GridContainer.new()
	grid.name = "ArmoryGrid"
	grid.columns = _armory_grid_columns()
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for entry: Dictionary in entries:
		grid.add_child(_make_armory_card(entry, hero_id, slot_id, selected_id, current_id, equipped_locations))


func _make_armory_card(entry: Dictionary, hero_id: String, slot_id: String, selected_id: String, current_id: String, equipped_locations: Dictionary) -> Button:
	var instance: Dictionary = entry.get("instance", {})
	var definition: Dictionary = entry.get("definition", {})
	var instance_id: String = str(instance.get("instance_id", ""))
	var equipped: bool = instance_id == current_id
	var compatible: bool = bool(entry.get("compatible", true))
	var location: Dictionary = equipped_locations.get(instance_id, {})
	var owner_name: String = str(_hero_info(str(location.get("hero_id", ""))).get("name", HERO_NAMES.get(str(location.get("hero_id", "")), "")))
	var suffix: String = ""
	if equipped:
		suffix = " · En uso"
	elif not location.is_empty():
		suffix = " · " + owner_name
	if not compatible:
		suffix += " · Otra clase"
	var kind: String = "selected" if instance_id == selected_id else ("secondary" if equipped else "quiet")
	var card: Button = _action_button("", _select_armory_item.bind(hero_id, slot_id, instance_id), kind)
	card.name = "ArmoryItem_" + instance_id.validate_node_name()
	card.custom_minimum_size = Vector2(0, 118)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.tooltip_text = L10nScript.t("%s · R%d · %s%s\n%s") % [_visible_item_name(definition), int(instance.get("rank", 1)), _affinity_name(str(definition.get("affinity", ""))), suffix, str(definition.get("description", ""))]
	var plinth: PanelContainer = PanelContainer.new()
	plinth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plinth.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, Color("33403f"), 7, 0))
	_place(plinth, 0.5, 0.0, 0.5, 0.0, -45.0, 5.0, 45.0, 79.0)
	card.add_child(plinth)
	var icon: Control = _item_atlas_icon(definition, slot_id, Vector2(68.0, 68.0))
	_place(icon, 0.5, 0.0, 0.5, 0.0, -34.0, 10.0, 34.0, 78.0)
	if not compatible:
		icon.modulate = Color(1.0, 1.0, 1.0, 0.55)
	card.add_child(icon)
	var rank_chip: Label = _label("R%d" % int(instance.get("rank", 1)), 9, GOLD)
	rank_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_chip.add_theme_stylebox_override("normal", _frame_style(SLOT_HOLE, Color("3d4a48"), 5, 2))
	_place(rank_chip, 1.0, 0.0, 1.0, 0.0, -36.0, 5.0, -6.0, 21.0)
	card.add_child(rank_chip)
	var title: Label = _label(_visible_item_name(definition), 11, INK if compatible else MUTED)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	_place(title, 0.0, 0.0, 1.0, 0.0, 5.0, 80.0, -5.0, 96.0)
	card.add_child(title)
	var meta: String = "%s%s" % [_affinity_name(str(definition.get("affinity", ""))), suffix]
	var meta_label: Label = _label(meta, 9, GOLD if equipped else (MUTED if not compatible else BRASS))
	meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.clip_text = true
	_place(meta_label, 0.0, 0.0, 1.0, 0.0, 5.0, 97.0, -5.0, 113.0)
	card.add_child(meta_label)
	return card


func _armory_icon_kind(definition: Dictionary, slot_id: String) -> String:
	match str(definition.get("affinity", "")):
		"senda":
			return "piercing"
		"raiz":
			return "roots"
		"amparo":
			return "ward"
		_:
			return "volley" if slot_id == "weapon" else "ward"


func _item_atlas_icon(definition: Dictionary, slot_id: String, icon_size: Vector2) -> Control:
	var icon: Control = _atlas_cell_icon(_item_atlas_index(definition, slot_id), icon_size)
	if icon != null:
		return icon
	var fallback: Control = SkillIcon.new()
	fallback.set("kind", _armory_icon_kind(definition, slot_id))
	fallback.set("tint", BRASS)
	fallback.custom_minimum_size = icon_size
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fallback


func _gem_atlas_icon(definition: Dictionary, icon_size: Vector2) -> Control:
	var family: String = str(definition.get("family", ""))
	var index: int = 8 if family != "savia" else 9
	var icon: Control = _atlas_cell_icon(index, icon_size)
	if icon != null:
		return icon
	var fallback: Control = SkillIcon.new()
	fallback.set("kind", "roots" if family == "savia" else "volley")
	fallback.set("tint", BRASS)
	fallback.custom_minimum_size = icon_size
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fallback


func _atlas_cell_icon(index: int, icon_size: Vector2) -> Control:
	if index < 0 or not ResourceLoader.exists(ITEMS_ATLAS_PATH):
		return null
	var atlas_image: Texture2D = load(ITEMS_ATLAS_PATH) as Texture2D
	if atlas_image == null:
		return null
	var cell_size: Vector2 = Vector2(float(atlas_image.get_width()) / 4.0, float(atlas_image.get_height()) / 3.0)
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = atlas_image
	atlas.region = Rect2(Vector2(float(index % 4) * cell_size.x, float(index / 4) * cell_size.y), cell_size)
	var icon: TextureRect = TextureRect.new()
	icon.texture = atlas
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _item_atlas_index(definition: Dictionary, slot_id: String) -> int:
	if slot_id == "weapon":
		var compatible_value: Variant = definition.get("compatible_heroes", [])
		var hero_id: String = str(compatible_value[0]) if compatible_value is Array and not compatible_value.is_empty() else ""
		match hero_id:
			"archer": return 0
			"mage": return 1
			"sentinel": return 2
	elif slot_id == "bond":
		match str(definition.get("affinity", "")):
			"raiz": return 4
			"senda": return 5
			"amparo": return 6
	return -1


func _build_incompatible_item_inspector(hero_id: String, selected_id: String, selected_entry: Dictionary, selected_definition: Dictionary, current_id: String, equipped_locations: Dictionary) -> void:
	var hero_name: String = str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id)))
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame_style(PAPER_SHADE, Color("554b3d"), 8, 7))
	_body.add_child(panel)
	var layout: HBoxContainer = HBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var icon: Control = _item_atlas_icon(selected_definition, str(selected_definition.get("slot", "weapon")), Vector2(48.0, 48.0))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(icon)
	var details: VBoxContainer = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 1)
	layout.add_child(details)
	details.add_child(_label(_visible_item_name(selected_definition), 13, INK))
	details.add_child(_label(L10nScript.t("%s no puede usarla · otra clase") % hero_name, 10, MUTED))
	var location: Dictionary = equipped_locations.get(selected_id, {})
	if not location.is_empty():
		var owner_id: String = str(location.get("hero_id", ""))
		details.add_child(_label(L10nScript.t("La lleva %s") % str(_hero_info(owner_id).get("name", HERO_NAMES.get(owner_id, owner_id))), 10, BRASS))
	if selected_id != current_id and bool(selected_definition.get("sellable", true)) and not _is_read_only():
		var sell_button: Button = _action_button("Vender %d" % (int(selected_definition.get("sell_value", 0)) * int(selected_entry.get("rank", 1))), _confirm_sell_item.bind(selected_id, selected_definition), "chip")
		sell_button.custom_minimum_size = Vector2(84.0, 44.0)
		sell_button.add_theme_font_size_override("font_size", 10)
		sell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		layout.add_child(sell_button)


func _build_gem_section(hero_id: String) -> void:
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	var heading_icon: Control = _atlas_cell_icon(8, Vector2(28.0, 28.0))
	if heading_icon == null:
		heading_icon = RefugeNavIcon.new()
		heading_icon.set("kind", "gem")
		heading_icon.set("tint", MOSS_DARK)
	heading_icon.custom_minimum_size = Vector2(28.0, 28.0)
	heading_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(heading_icon)
	var heading_title: Label = _label("Gemas", 16, INK)
	heading_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_title.tooltip_text = "Cada guardián tiene una ranura; puedes retirar o cambiar su gema y siempre vuelve al inventario."
	heading.add_child(heading_title)
	_body.add_child(heading)
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("available_gems"):
		_body.add_child(_paragraph("No se pudo cargar el inventario de gemas.", 11, ERROR_INK))
		return
	var gems: Array = expedition.call("available_gems")
	var current_gem: Dictionary = expedition.call("socketed_gem", hero_id) if expedition.has_method("socketed_gem") else {}
	var current_card: PanelContainer = PanelContainer.new()
	current_card.add_theme_stylebox_override("panel", _frame_style(WOOD_LIGHT, BRASS, 7, 6))
	var current_row: HBoxContainer = HBoxContainer.new()
	current_row.add_theme_constant_override("separation", 7)
	current_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	current_card.add_child(current_row)
	var socket_icon: Control = _gem_atlas_icon(current_gem.get("definition", {}) if not current_gem.is_empty() else {}, Vector2(30.0, 30.0))
	socket_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	socket_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if current_gem.is_empty():
		socket_icon.modulate = Color(1.0, 1.0, 1.0, 0.45)
	current_row.add_child(socket_icon)
	var socket_details: VBoxContainer = VBoxContainer.new()
	socket_details.add_theme_constant_override("separation", 0)
	socket_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if current_gem.is_empty():
		var hero_name: String = str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id)))
		socket_details.add_child(_label(L10nScript.t("Ranura vacía · %s") % hero_name, 12, INK))
	else:
		var current_instance: Dictionary = current_gem.get("instance", {})
		var current_definition: Dictionary = current_gem.get("definition", {})
		var current_effect: String = _item_effect_text(current_gem.get("effect", {}))
		socket_details.add_child(_label(L10nScript.t("%s · Rango %d") % [str(current_definition.get("name", "Gema")), int(current_instance.get("rank", 1))], 12, INK))
		var current_effect_label: Label = _label(current_effect, 10, MOSS_DARK)
		current_effect_label.clip_text = true
		current_effect_label.tooltip_text = current_effect
		socket_details.add_child(current_effect_label)
		var unsocket_key: String = "refuge_gem_unsocket_transaction_%s_%s" % [hero_id, str(current_instance.get("instance_id", "")).sha256_text()]
		var unsocket_transaction_id: String = str(_app.get_meta(unsocket_key, ""))
		if unsocket_transaction_id.is_empty():
			unsocket_transaction_id = _new_inventory_transaction_id("gem-unsocket")
			_app.set_meta(unsocket_key, unsocket_transaction_id)
		var remove_button: Button = _action_button("Retirar", _confirm_gem_unsocket.bind(hero_id, unsocket_transaction_id), "quiet")
		remove_button.custom_minimum_size = Vector2(68.0, 44.0)
		remove_button.tooltip_text = "Retira la gema; vuelve al inventario."
		remove_button.disabled = _is_read_only()
		current_row.add_child(remove_button)
	current_row.add_child(socket_details)
	_body.add_child(current_card)

	var selected_key: String = "refuge_gem_candidate_%s" % hero_id
	var selected_id: String = str(_app.get_meta(selected_key, ""))
	var selected_available: bool = false
	for entry_value: Variant in gems:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var instance: Dictionary = entry.get("instance", {})
		var definition: Dictionary = entry.get("definition", {})
		var gem_id: String = str(instance.get("instance_id", ""))
		var socketed_hero: String = str(entry.get("socketed_hero", ""))
		if gem_id.is_empty():
			continue
		if gem_id == selected_id and socketed_hero.is_empty():
			selected_available = true
		var status: String = L10nScript.t("Engastada en %s") % str(_hero_info(socketed_hero).get("name", HERO_NAMES.get(socketed_hero, socketed_hero))) if not socketed_hero.is_empty() else L10nScript.t("En inventario")
		var effect_text: String = _item_effect_text(entry.get("effect", {}))
		var button: Button = _action_button("", _select_gem_candidate.bind(hero_id, gem_id), "selected" if gem_id == selected_id else "quiet")
		button.custom_minimum_size.y = 56.0
		button.disabled = _is_read_only() or not socketed_hero.is_empty()
		button.tooltip_text = L10nScript.t("%s · Rango %d · %s · %s") % [str(definition.get("name", "Gema")), int(instance.get("rank", 1)), status, str(definition.get("description", effect_text))]
		var gem_row: HBoxContainer = HBoxContainer.new()
		gem_row.add_theme_constant_override("separation", 7)
		gem_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(gem_row, 0.0, 0.0, 1.0, 1.0, 7.0, 4.0, -7.0, -4.0)
		var gem_icon: Control = _gem_atlas_icon(definition, Vector2(26.0, 26.0))
		gem_icon.custom_minimum_size = Vector2(26.0, 26.0)
		gem_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gem_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if gem_id == selected_id:
			gem_icon.modulate = Color(1.08, 1.08, 1.08, 1.0)
		gem_row.add_child(gem_icon)
		var gem_details: VBoxContainer = VBoxContainer.new()
		gem_details.add_theme_constant_override("separation", 0)
		gem_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gem_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gem_details.add_child(_label("%s · R%d" % [str(definition.get("name", "Gema")), int(instance.get("rank", 1))], 12, INK))
		var compact_status: String = "En uso" if not socketed_hero.is_empty() else ("Elegida" if gem_id == selected_id else "Lista")
		var gem_meta: Label = _label("%s · %s" % [compact_status, effect_text], 11, MUTED)
		gem_meta.clip_text = true
		gem_meta.tooltip_text = "%s · %s" % [status, effect_text]
		gem_details.add_child(gem_meta)
		gem_row.add_child(gem_details)
		button.add_child(gem_row)
		_body.add_child(button)
	if not selected_available and not selected_id.is_empty():
		_app.set_meta(selected_key, "")
		selected_id = ""
	if selected_id.is_empty() and gems.is_empty():
		var empty_card: PanelContainer = PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, Color("554330"), 8, 12))
		var empty_stack: VBoxContainer = VBoxContainer.new()
		empty_stack.add_theme_constant_override("separation", 4)
		empty_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_card.add_child(empty_stack)
		var empty_art: Control = _atlas_cell_icon(8, Vector2(64.0, 64.0))
		if empty_art != null:
			empty_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			empty_art.modulate = Color(1.0, 1.0, 1.0, 0.55)
			empty_stack.add_child(empty_art)
		var empty_title: Label = _label("Sin gemas todavía", 15, INK)
		empty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_stack.add_child(empty_title)
		var empty_copy: Label = _paragraph("La primera defensa completada entrega tres gemas de Filo. Engasta una por guardián o fusiona tres iguales para subir de rango.", 11, MUTED)
		empty_copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_copy.tooltip_text = "El primer resultado de defensa entrega tres gemas de Filo para probar el engaste y la fusión."
		empty_stack.add_child(empty_copy)
		_body.add_child(empty_card)
	elif selected_available:
		var preview: Dictionary = expedition.call("preview_gem_socket", hero_id, selected_id)
		if bool(preview.get("accepted", false)):
			var preview_gem: Dictionary = preview.get("gem", {})
			var preview_instance: Dictionary = preview_gem.get("instance", {})
			var preview_definition: Dictionary = preview_gem.get("definition", {})
			var socket_preview: PanelContainer = PanelContainer.new()
			socket_preview.add_theme_stylebox_override("panel", _frame_style(Color("3a3024"), GOLD, 7, 6))
			var socket_preview_row: HBoxContainer = HBoxContainer.new()
			socket_preview_row.add_theme_constant_override("separation", 7)
			socket_preview_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			socket_preview.add_child(socket_preview_row)
			var preview_icon: Control = _gem_atlas_icon(preview_definition, Vector2(30.0, 30.0))
			preview_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			preview_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			socket_preview_row.add_child(preview_icon)
			var preview_details: VBoxContainer = VBoxContainer.new()
			preview_details.add_theme_constant_override("separation", 0)
			preview_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
			preview_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			preview_details.add_child(_label(L10nScript.t("Engastar · %s R%d") % [str(preview_definition.get("name", "Gema")), int(preview_instance.get("rank", 1))], 12, MOSS_DARK))
			var preview_effect: String = _item_effect_text(preview_gem.get("effect", {}))
			var preview_effect_label: Label = _label(preview_effect, 10, MUTED)
			preview_effect_label.clip_text = true
			preview_effect_label.tooltip_text = preview_effect
			preview_details.add_child(preview_effect_label)
			if not current_gem.is_empty():
				preview_details.add_child(_label("La actual vuelve al inventario.", 10, MUTED))
			socket_preview_row.add_child(preview_details)
			_body.add_child(socket_preview)
			var socket_tx_key: String = "refuge_gem_socket_transaction_%s_%s" % [hero_id, selected_id.sha256_text()]
			var socket_transaction_id: String = str(_app.get_meta(socket_tx_key, ""))
			if socket_transaction_id.is_empty():
				socket_transaction_id = _new_inventory_transaction_id("gem-socket")
				_app.set_meta(socket_tx_key, socket_transaction_id)
			var socket_button: Button = _action_button("Confirmar engaste", _confirm_gem_socket.bind(hero_id, selected_id, socket_transaction_id), "primary")
			socket_button.disabled = _is_read_only()
			_body.add_child(socket_button)
		else:
			var socket_error: Label = _paragraph("No se puede engastar esta gema.", 11, ERROR_INK)
			socket_error.tooltip_text = "No se puede engastar esta gema en este momento."
			_body.add_child(socket_error)

	_add_divider(_body)
	_build_gem_fusion_section(expedition, gems)


func _build_gem_fusion_section(expedition: Variant, gems: Array) -> void:
	var selected_value: Variant = _app.get_meta("refuge_fusion_gem_ids", [])
	var selected_ids: Array = selected_value.duplicate() if selected_value is Array else []
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 7)
	var icon: Control = RefugeNavIcon.new()
	icon.set("kind", "gem")
	icon.set("tint", BRASS)
	icon.custom_minimum_size = Vector2(24.0, 24.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(icon)
	var title: Label = _label("Fusionar", 15, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.tooltip_text = "Elige tres gemas de la misma familia y rango. Se consumen al confirmar; verás antes el resultado y su costo."
	heading.add_child(title)
	heading.add_child(_label("%d/3" % mini(selected_ids.size(), 3), 12, MOSS_DARK))
	_body.add_child(heading)
	var hint: Label = _label("3 iguales del mismo rango » 1 de rango superior", 11, MUTED)
	hint.tooltip_text = "Las tres gemas se consumen al confirmar. El resultado y el costo aparecen antes de aceptar."
	_body.add_child(hint)
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_theme_constant_override("separation", 5)
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for slot_index: int in range(3):
		var selected_entry: Dictionary = {}
		if slot_index < selected_ids.size():
			for entry_value: Variant in gems:
				if not entry_value is Dictionary:
					continue
				var candidate: Dictionary = entry_value
				if str(candidate.get("instance", {}).get("instance_id", "")) == str(selected_ids[slot_index]):
					selected_entry = candidate
					break
		var selected_instance: Dictionary = selected_entry.get("instance", {})
		var selected_definition: Dictionary = selected_entry.get("definition", {})
		var filled: bool = not selected_entry.is_empty()
		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.custom_minimum_size = Vector2(0.0, 54.0)
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_card.tooltip_text = "%s · Rango %d" % [str(selected_definition.get("name", "Gema")), int(selected_instance.get("rank", 1))] if filled else "Espacio de fusión vacío."
		slot_card.add_theme_stylebox_override("panel", _frame_style(WOOD_LIGHT if filled else PAPER_SHADE, BRASS, 6, 4))
		var slot_content: VBoxContainer = VBoxContainer.new()
		slot_content.add_theme_constant_override("separation", 0)
		slot_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_card.add_child(slot_content)
		var slot_icon: Control = RefugeNavIcon.new()
		slot_icon.set("kind", "gem")
		slot_icon.set("tint", BRASS if filled else MUTED)
		slot_icon.custom_minimum_size = Vector2(20.0, 20.0)
		slot_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_content.add_child(slot_icon)
		var slot_label: Label = _label("R%d" % int(selected_instance.get("rank", 1)) if filled else "Vacía", 9, INK if filled else MUTED)
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_label.clip_text = true
		slot_content.add_child(slot_label)
		slots.add_child(slot_card)
	_body.add_child(slots)
	for entry_value: Variant in gems:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var instance: Dictionary = entry.get("instance", {})
		var definition: Dictionary = entry.get("definition", {})
		var gem_id: String = str(instance.get("instance_id", ""))
		var socketed_hero: String = str(entry.get("socketed_hero", ""))
		if gem_id.is_empty():
			continue
		var picked: bool = gem_id in selected_ids
		var status: String = "Engastada" if not socketed_hero.is_empty() else (L10nScript.t("Elegida · %d/3") % selected_ids.size() if picked else "Disponible")
		var effect_text: String = _item_effect_text(entry.get("effect", {}))
		var gem_button: Button = _action_button("", _toggle_fusion_gem.bind(gem_id), "selected" if picked else "quiet")
		gem_button.custom_minimum_size.y = 56.0
		gem_button.disabled = _is_read_only() or not socketed_hero.is_empty() or (selected_ids.size() >= 3 and not picked)
		gem_button.tooltip_text = "%s · Rango %d · %s · %s" % [str(definition.get("name", "Gema")), int(instance.get("rank", 1)), status, str(definition.get("description", effect_text))]
		var contents: HBoxContainer = HBoxContainer.new()
		contents.add_theme_constant_override("separation", 7)
		contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(contents, 0.0, 0.0, 1.0, 1.0, 7.0, 4.0, -7.0, -4.0)
		var gem_icon: Control = RefugeNavIcon.new()
		gem_icon.set("kind", "gem")
		gem_icon.set("tint", BRASS if not picked else MOSS_DARK)
		gem_icon.custom_minimum_size = Vector2(24.0, 24.0)
		gem_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gem_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contents.add_child(gem_icon)
		var details: VBoxContainer = VBoxContainer.new()
		details.add_theme_constant_override("separation", 0)
		details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_child(_label("%s · R%d" % [str(definition.get("name", "Gema")), int(instance.get("rank", 1))], 12, INK))
		var compact_status: String = "En uso" if not socketed_hero.is_empty() else ("Elegida" if picked else "Lista")
		var meta: Label = _label("%s · %s" % [compact_status, effect_text], 11, MUTED)
		meta.clip_text = true
		meta.tooltip_text = "%s · %s" % [status, effect_text]
		details.add_child(meta)
		contents.add_child(details)
		gem_button.add_child(contents)
		_body.add_child(gem_button)
	if selected_ids.size() < 3:
		return
	var transaction_key: String = "refuge_fusion_transaction_id"
	var transaction_id: String = str(_app.get_meta(transaction_key, ""))
	if transaction_id.is_empty():
		transaction_id = _new_inventory_transaction_id("gem-fusion")
		_app.set_meta(transaction_key, transaction_id)
	var preview: Dictionary = expedition.call("preview_gem_fusion", selected_ids, transaction_id)
	if not bool(preview.get("accepted", false)):
		var fusion_error: Label = _paragraph("Elige tres gemas iguales sin engastar.", 11, ERROR_INK)
		fusion_error.tooltip_text = "La selección no se puede fusionar. Elige tres gemas idénticas sin engastar."
		_body.add_child(fusion_error)
		return
	var materials: Array = preview.get("materials", [])
	var result_gem: Dictionary = preview.get("resulting_gem", {})
	var result_instance: Dictionary = result_gem.get("instance", {})
	var result_definition: Dictionary = result_gem.get("definition", {})
	var fusion_preview: PanelContainer = PanelContainer.new()
	fusion_preview.add_theme_stylebox_override("panel", _frame_style(Color("3a3024") if bool(preview.get("can_afford", false)) else PAPER_SHADE, GOLD if bool(preview.get("can_afford", false)) else ERROR_INK, 7, 6))
	fusion_preview.tooltip_text = L10nScript.t("%d gemas de rango %d se convierten en %s de rango %d. Costo: %d luz · saldo: %d.") % [materials.size(), int(materials[0].get("rank", 1)), str(result_definition.get("name", "Gema")), int(result_instance.get("rank", 1)), int(preview.get("cost_light", 0)), int(preview.get("total_light", 0))]
	var fusion_details: VBoxContainer = VBoxContainer.new()
	fusion_details.add_theme_constant_override("separation", 0)
	fusion_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fusion_result_label: Label = _label(L10nScript.t("3 × R%d » %s R%d") % [int(materials[0].get("rank", 1)), str(result_definition.get("name", "Gema")), int(result_instance.get("rank", 1))], 12, MOSS_DARK)
	fusion_details.add_child(fusion_result_label)
	var fusion_effect: Label = _label(_item_effect_text(result_gem.get("effect", {})), 10, MUTED)
	fusion_effect.clip_text = true
	fusion_effect.tooltip_text = _item_effect_text(result_gem.get("effect", {}))
	fusion_details.add_child(fusion_effect)
	var fusion_cost: Label = _label(L10nScript.t("Costo: %d luz · Saldo: %d") % [int(preview.get("cost_light", 0)), int(preview.get("total_light", 0))], 11, MOSS_DARK if bool(preview.get("can_afford", false)) else ERROR_INK)
	fusion_details.add_child(fusion_cost)
	fusion_preview.add_child(fusion_details)
	_body.add_child(fusion_preview)
	var fuse_button: Button = _action_button("Confirmar fusión", _confirm_gem_fusion.bind(selected_ids.duplicate(), transaction_id), "primary")
	fuse_button.disabled = _is_read_only() or not bool(preview.get("ready_to_confirm", false))
	_body.add_child(fuse_button)


func _build_forge_section(expedition: Variant, instance_id: String, instance: Dictionary, definition: Dictionary) -> void:
	var heading: HBoxContainer = HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	var heading_icon: Control = RefugeNavIcon.new()
	heading_icon.set("kind", "forge")
	heading_icon.set("tint", BRASS)
	heading_icon.custom_minimum_size = Vector2(28.0, 28.0)
	heading_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(heading_icon)
	var heading_title: Label = _label("Forja", 16, INK)
	heading_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_title.tooltip_text = "Mejorar sube un efecto hasta +3. Reforjar cambia un atributo secundario por una de dos opciones."
	heading.add_child(heading_title)
	_body.add_child(heading)
	var upgrade_preview: Dictionary = expedition.call("preview_item_upgrade", instance_id)
	if bool(upgrade_preview.get("accepted", false)):
		var current_level: int = int(upgrade_preview.get("current_level", 0))
		var next_level: int = int(upgrade_preview.get("next_level", current_level))
		var before_text: String = _item_effect_text(upgrade_preview.get("current_effect", {}))
		var after_text: String = _item_effect_text(upgrade_preview.get("resulting_effect", {}))
		var item_heading: Label = _label(L10nScript.t("%s · +%d » +%d") % [_visible_item_name(definition), current_level, next_level], 12, INK)
		item_heading.tooltip_text = "%s · %s » %s" % [_visible_item_name(definition), before_text, after_text]
		_body.add_child(item_heading)
		var comparison: HBoxContainer = HBoxContainer.new()
		comparison.add_theme_constant_override("separation", 5)
		comparison.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var before_card: PanelContainer = PanelContainer.new()
		before_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		before_card.add_theme_stylebox_override("panel", _frame_style(WOOD_LIGHT, BRASS, 6, 5))
		var before_layout: VBoxContainer = VBoxContainer.new()
		before_layout.add_theme_constant_override("separation", 0)
		before_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		before_layout.add_child(_label("Ahora", 10, MUTED))
		var before_effect: Label = _label(before_text, 11, INK)
		before_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		before_effect.max_lines_visible = 2
		before_effect.tooltip_text = before_text
		before_layout.add_child(before_effect)
		before_card.add_child(before_layout)
		comparison.add_child(before_card)
		comparison.add_child(_label("»", 18, MOSS_DARK))
		var after_card: PanelContainer = PanelContainer.new()
		after_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		after_card.add_theme_stylebox_override("panel", _frame_style(Color("3a3024"), GOLD, 6, 5))
		var after_layout: VBoxContainer = VBoxContainer.new()
		after_layout.add_theme_constant_override("separation", 0)
		after_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		after_layout.add_child(_label("Después", 10, MOSS_DARK))
		var after_effect: Label = _label(after_text, 11, MOSS_DARK)
		after_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		after_effect.max_lines_visible = 2
		after_effect.tooltip_text = after_text
		after_layout.add_child(after_effect)
		after_card.add_child(after_layout)
		comparison.add_child(after_card)
		_body.add_child(comparison)
		var upgrade_cost: Label = _label("Costo: %d luz · Saldo: %d" % [int(upgrade_preview.get("cost_light", 0)), int(upgrade_preview.get("total_light", _light_total()))], 11, MOSS_DARK if bool(upgrade_preview.get("can_afford", false)) else ERROR_INK)
		_body.add_child(upgrade_cost)
		var upgrade_tx_key: String = "refuge_upgrade_transaction_%s_%d" % [instance_id.sha256_text(), next_level]
		var upgrade_transaction_id: String = str(_app.get_meta(upgrade_tx_key, ""))
		if upgrade_transaction_id.is_empty():
			upgrade_transaction_id = _new_inventory_transaction_id("item-upgrade")
			_app.set_meta(upgrade_tx_key, upgrade_transaction_id)
		var upgrade_button: Button = _action_button(L10nScript.t("Confirmar mejora · %d luz") % int(upgrade_preview.get("cost_light", 0)), _confirm_item_upgrade.bind(instance_id, next_level, upgrade_transaction_id), "primary")
		upgrade_button.disabled = _is_read_only() or not bool(upgrade_preview.get("ready_to_confirm", false))
		_body.add_child(upgrade_button)
	else:
		var upgrade_error: Label = _paragraph(_forge_reason_text(str(upgrade_preview.get("reason", "")), str(expedition.get("last_error"))), 11, MUTED)
		upgrade_error.tooltip_text = upgrade_error.text
		_body.add_child(upgrade_error)
	var affixes: Variant = instance.get("affixes", [])
	if not affixes is Array or affixes.is_empty():
		var no_affix: Label = _label("Sin atributos secundarios", 11, MUTED)
		no_affix.tooltip_text = "Esta pieza no tiene atributos secundarios para reforjar."
		_body.add_child(no_affix)
		return
	for affix_index: int in range(affixes.size()):
		var reforge_key: String = "refuge_reforge_option_%s_%d" % [instance_id.sha256_text(), affix_index]
		var option_id: String = str(_app.get_meta(reforge_key, ""))
		var preview: Dictionary = expedition.call("preview_item_reforge", instance_id, affix_index, option_id)
		if not bool(preview.get("accepted", false)):
			var reforge_error: Label = _paragraph(_forge_reason_text(str(preview.get("reason", "")), str(expedition.get("last_error"))), 11, MUTED)
			reforge_error.tooltip_text = reforge_error.text
			_body.add_child(reforge_error)
			continue
		var current_affix: Dictionary = preview.get("current_affix", {})
		var affix_effect: String = _item_effect_text(current_affix.get("effect", {}))
		var affix_heading: Label = _label(L10nScript.t("Reforjar · %s · %s") % [str(current_affix.get("label", L10nScript.t("Atributo %d") % (affix_index + 1))), affix_effect], 12, INK)
		affix_heading.clip_text = true
		affix_heading.tooltip_text = L10nScript.t("Actual: %s") % affix_effect
		_body.add_child(affix_heading)
		for option_value: Variant in preview.get("options", []):
			if not option_value is Dictionary:
				continue
			var option: Dictionary = option_value
			var option_key: String = str(option.get("id", ""))
			var option_description: String = str(option.get("description", _item_effect_text(option.get("effect", {}))))
			var option_button: Button = _action_button("", _select_reforge_option.bind(instance_id, affix_index, option_key), "selected" if option_key == option_id else "quiet")
			option_button.custom_minimum_size.y = 54.0
			option_button.disabled = _is_read_only()
			option_button.tooltip_text = "%s · %s" % [str(option.get("label", "Opción")), option_description]
			var option_row: HBoxContainer = HBoxContainer.new()
			option_row.add_theme_constant_override("separation", 7)
			option_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(option_row, 0.0, 0.0, 1.0, 1.0, 7.0, 4.0, -7.0, -4.0)
			var option_icon: Control = RefugeNavIcon.new()
			option_icon.set("kind", "forge")
			option_icon.set("tint", MOSS_DARK if option_key == option_id else BRASS)
			option_icon.custom_minimum_size = Vector2(22.0, 22.0)
			option_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			option_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			option_row.add_child(option_icon)
			var option_details: VBoxContainer = VBoxContainer.new()
			option_details.add_theme_constant_override("separation", 0)
			option_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
			option_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option_details.add_child(_label(str(option.get("label", "Opción")), 12, INK))
			var option_effect: Label = _label(option_description, 10, MUTED)
			option_effect.clip_text = true
			option_effect.tooltip_text = option_description
			option_details.add_child(option_effect)
			option_row.add_child(option_details)
			option_button.add_child(option_row)
			_body.add_child(option_button)
		if not option_id.is_empty() and not preview.get("selected_option", {}).is_empty():
			var chosen_option: Dictionary = preview.get("selected_option", {})
			var chosen_effect: String = _item_effect_text(chosen_option.get("effect", {}))
			var reforge_comparison: HBoxContainer = HBoxContainer.new()
			reforge_comparison.add_theme_constant_override("separation", 5)
			var reforge_before: PanelContainer = PanelContainer.new()
			reforge_before.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reforge_before.add_theme_stylebox_override("panel", _frame_style(WOOD_LIGHT, BRASS, 6, 5))
			var reforge_before_layout: VBoxContainer = VBoxContainer.new()
			reforge_before_layout.add_theme_constant_override("separation", 0)
			reforge_before_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
			reforge_before_layout.add_child(_label("Ahora", 10, MUTED))
			reforge_before_layout.add_child(_label(affix_effect, 10, INK))
			reforge_before.add_child(reforge_before_layout)
			reforge_comparison.add_child(reforge_before)
			reforge_comparison.add_child(_label("»", 18, MOSS_DARK))
			var reforge_after: PanelContainer = PanelContainer.new()
			reforge_after.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reforge_after.add_theme_stylebox_override("panel", _frame_style(Color("3a3024"), GOLD, 6, 5))
			var reforge_after_layout: VBoxContainer = VBoxContainer.new()
			reforge_after_layout.add_theme_constant_override("separation", 0)
			reforge_after_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
			reforge_after_layout.add_child(_label("Después", 10, MOSS_DARK))
			reforge_after_layout.add_child(_label(chosen_effect, 10, MOSS_DARK))
			reforge_after.add_child(reforge_after_layout)
			reforge_comparison.add_child(reforge_after)
			_body.add_child(reforge_comparison)
			_body.add_child(_label("Costo: %d luz · Saldo: %d" % [int(preview.get("cost_light", 0)), int(preview.get("total_light", _light_total()))], 11, MOSS_DARK if bool(preview.get("can_afford", false)) else ERROR_INK))
			var reforge_tx_key: String = "refuge_reforge_transaction_%s_%d" % [instance_id.sha256_text(), affix_index]
			var reforge_transaction_id: String = str(_app.get_meta(reforge_tx_key, ""))
			if reforge_transaction_id.is_empty():
				reforge_transaction_id = _new_inventory_transaction_id("item-reforge")
				_app.set_meta(reforge_tx_key, reforge_transaction_id)
			var reforge_button: Button = _action_button(L10nScript.t("Confirmar reforja · %d luz") % int(preview.get("cost_light", 0)), _confirm_item_reforge.bind(instance_id, affix_index, option_id, reforge_transaction_id), "primary")
			reforge_button.disabled = _is_read_only() or not bool(preview.get("ready_to_confirm", false))
			_body.add_child(reforge_button)


func _forge_reason_text(reason: String, fallback: String = "") -> String:
	if not fallback.is_empty():
		return fallback
	match reason:
		"max_upgrade_level": return "Esta pieza ya alcanzó la mejora máxima (+3)."
		"legacy_item": return "El equipo conservado no se puede modificar en la forja."
		"no_reforgeable_affix": return "Esta pieza no tiene un atributo secundario para reforjar."
		"invalid_reforge_options": return "No hay dos opciones válidas para este atributo."
		_: return "No hay una acción de forja disponible para esta pieza."


func _new_inventory_transaction_id(kind: String) -> String:
	if is_instance_valid(_app) and _app.has_method("_inventory_transaction_id"):
		return str(_app.call("_inventory_transaction_id", kind))
	return "%s:%d" % [kind, Time.get_ticks_usec()]


func _build_armory_hero_select(hero_id: String) -> void:
	if _compact_armory_screen():
		_build_compact_armory_header(hero_id)
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	var previous: Button = _action_button("<", _cycle_armory_hero.bind(-1), "chip")
	previous.name = "RefugeArmoryHeroPrev"
	previous.custom_minimum_size = Vector2(44.0, 78.0 if _mobile_sheet else 88.0)
	previous.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	previous.add_theme_font_size_override("font_size", 18)
	previous.tooltip_text = "Guardián anterior"
	row.add_child(previous)

	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, BRASS, 8, 2))
	frame.custom_minimum_size = Vector2(70.0 if _mobile_sheet else 80.0, 78.0 if _mobile_sheet else 90.0)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var portrait_size: Vector2 = Vector2(64.0, 74.0) if _mobile_sheet else Vector2(74.0, 84.0)
	var portrait: Control = _app.call("_portrait", hero_id, portrait_size) if is_instance_valid(_app) and _app.has_method("_portrait") else RefugeNavIcon.new()
	portrait.custom_minimum_size = portrait_size
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)

	var info: Dictionary = _hero_info(hero_id)
	var identity: VBoxContainer = VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.custom_minimum_size.x = 0.0
	identity.add_theme_constant_override("separation", 1)
	row.add_child(identity)
	var name_label: Label = _label(str(info.get("name", HERO_NAMES[hero_id])), 19, INK)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity.add_child(name_label)
	var role_label: Label = _paragraph(_hero_role_hint(hero_id), 10, MUTED)
	role_label.max_lines_visible = 2
	role_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	role_label.tooltip_text = _hero_role_hint(hero_id)
	identity.add_child(role_label)
	var metrics: HBoxContainer = HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 4)
	metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(metrics)
	var cadence: float = 60.0 / maxf(float(info.get("interval", 1.0)), 0.01)
	var metric_data: Array[Array] = [
		["IMPACTO", "%0.0f" % float(info.get("damage", 0.0))],
		["RITMO", "%0.0f" % cadence],
		["ALCANCE", "%0.0f" % float(info.get("range", 0.0))]
	]
	for metric: Array in metric_data:
		var cell: PanelContainer = PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.x = 0.0
		cell.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, Color("3d3a30"), 5, 2))
		metrics.add_child(cell)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 0)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(stack)
		var value: Label = _label(str(metric[1]), 12, INK)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.clip_text = true
		stack.add_child(value)
		var caption: Label = _label(str(metric[0]), 7, MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.clip_text = true
		stack.add_child(caption)

	var next: Button = _action_button(">", _cycle_armory_hero.bind(1), "chip")
	next.name = "RefugeArmoryHeroNext"
	next.custom_minimum_size = Vector2(44.0, 78.0 if _mobile_sheet else 88.0)
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.add_theme_font_size_override("font_size", 18)
	next.tooltip_text = "Guardián siguiente"
	row.add_child(next)


func _small_armory_screen() -> bool:
	return _mobile_sheet and is_instance_valid(_app) and _app.get_viewport_rect().size.y < 680.0


func _compact_armory_screen() -> bool:
	# Hoja corta (320x568) o paisaje compacto (844x393): la cabecera del héroe
	# y las ranuras se pliegan para que el mosaico de piezas entre en el primer frame.
	return _small_armory_screen() or _compact_landscape


func _compact_armory_actions() -> bool:
	# En cualquier hoja no escritorio la acción principal vive en la fila de
	# filtros, para que equipar/retirar no exija desplazarse por el mosaico.
	return _mobile_sheet or _compact_landscape


func _build_compact_armory_header(hero_id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_body.add_child(row)
	for step: int in [-1, 0, 1]:
		if step != 0:
			var arrow: Button = _action_button("<" if step < 0 else ">", _cycle_armory_hero.bind(step), "chip")
			arrow.name = "RefugeArmoryHeroPrev" if step < 0 else "RefugeArmoryHeroNext"
			arrow.custom_minimum_size = Vector2(44, 56)
			arrow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
			continue
		var summary: Button = _action_button("", _toggle_compact_armory_build, "quiet")
		summary.name = "ArmoryCompactBuild"
		summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		summary.custom_minimum_size = Vector2(0, 56)
		summary.tooltip_text = "Mostrar u ocultar las ranuras de equipo del guardián."
		row.add_child(summary)
		var portrait: Control = _app.call("_portrait", hero_id, Vector2(40, 48))
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(portrait, 0, 0.5, 0, 0.5, 5, -24, 45, 24)
		summary.add_child(portrait)
		var name_label: Label = _label(str(_hero_info(hero_id).get("name", HERO_NAMES[hero_id])), 13, INK)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.clip_text = true
		_place(name_label, 0, 0, 1, 0, 50, 6, -4, 26)
		summary.add_child(name_label)
		var caption: Label = _label("Cerrar equipo" if bool(_app.get_meta("refuge_compact_build_expanded", false)) else "Ver equipo", 11, GOLD)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.clip_text = true
		_place(caption, 0, 0, 1, 0, 50, 29, -4, 47)
		summary.add_child(caption)


func _toggle_compact_armory_build() -> void:
	_app.set_meta("refuge_compact_build_expanded", not bool(_app.get_meta("refuge_compact_build_expanded", false)))
	_refresh_hub()


func _cycle_armory_hero(step: int) -> void:
	var current: String = _valid_hero(str(_read("inspected_hero", "archer")))
	var index: int = HEROES.find(current)
	index = posmod(index + step, HEROES.size())
	_app.set("inspected_hero", HEROES[index])
	_refresh_hub()



func _add_settings() -> void:
	_settings_menu = PopupMenu.new()
	_settings_menu.add_check_item("Sonido", 0)
	_settings_menu.add_check_item("Reducir movimiento", 1)
	_settings_menu.add_item("Volumen: %d%%" % int(_read("sfx_volume", 80)), 3)
	_settings_menu.add_item(_language_menu_text(), 6)
	_settings_menu.add_check_item(L10nScript.t("Alto contraste"), 7)
	_settings_menu.add_check_item(L10nScript.t("Combate experimental 29"), 8)
	_settings_menu.set_item_tooltip(_settings_menu.item_count - 1, L10nScript.t("El círculo del Árbol concentra el daño y los guardianes canalizan sin atacar."))
	_settings_menu.add_separator()
	_settings_menu.add_item("Cómo jugar", 2)
	_settings_menu.add_separator()
	_settings_menu.add_item("Exportar progreso…", 4)
	_settings_menu.add_item("Importar progreso…", 5)
	_settings_menu.id_pressed.connect(_on_settings_menu_action)
	_root.add_child(_settings_menu)
	var settings: Button = _action_button("", Callable(), "quiet")
	settings.name = "RefugeSettings"
	settings.custom_minimum_size = Vector2(44.0, 44.0)
	settings.tooltip_text = "Ajustes"
	var gear: Control = RefugeGearIcon.new()
	gear.set("tint", GOLD)
	_place(gear, 0.5, 0.5, 0.5, 0.5, -12.0, -12.0, 12.0, 12.0)
	settings.add_child(gear)
	_root.add_child(settings)
	if _mobile_sheet:
		_place(settings, 1.0, 0.0, 1.0, 0.0, -52.0, 7.0, -8.0, 51.0)
	else:
		_place(settings, 1.0, 0.0, 1.0, 0.0, -60.0, 14.0, -16.0, 58.0)
	settings.pressed.connect(func() -> void:
		_settings_menu.set_item_checked(0, not bool(_read("muted", false)))
		_settings_menu.set_item_checked(1, bool(_read("reduced_motion", false)))
		_settings_menu.set_item_text(2, "Volumen: %d%%" % int(_read("sfx_volume", 80)))
		_settings_menu.set_item_text(3, _language_menu_text())
		_settings_menu.set_item_checked(4, bool(_read("high_contrast", false)))
		_settings_menu.set_item_checked(5, bool(_read("experimental_combat_29", false)))
		var rect: Rect2 = settings.get_global_rect()
		var viewport_width: float = _app.get_viewport_rect().size.x
		var popup_left: float = clampf(rect.position.x + rect.size.x - 180.0, 8.0, viewport_width - 188.0)
		_settings_menu.popup(Rect2i(Vector2i(roundi(popup_left), roundi(rect.position.y + rect.size.y)), Vector2i(180, 1)))
	)


func _on_settings_menu_action(item_id: int) -> void:
	match item_id:
		0:
			_invoke("_toggle_sound", [])
			_settings_menu.set_item_checked(0, not bool(_read("muted", false)))
		1:
			_invoke("_toggle_motion", [])
			_settings_menu.set_item_checked(1, bool(_read("reduced_motion", false)))
		2:
			_invoke("_show_help", [])
		3:
			_invoke("_cycle_sfx_volume", [])
			_settings_menu.set_item_text(2, "Volumen: %d%%" % int(_read("sfx_volume", 80)))
		4:
			_invoke("_export_progress_dialog", [])
		5:
			_invoke("_import_progress_dialog", [])
		6:
			_invoke("_cycle_language", [])
		7:
			_invoke("_toggle_high_contrast", [])
			_settings_menu.set_item_checked(4, bool(_read("high_contrast", false)))
		8:
			_invoke("_toggle_experimental_combat_29", [])
			_settings_menu.set_item_checked(5, bool(_read("experimental_combat_29", false)))


func _language_menu_text() -> String:
	return L10nScript.t("Idioma: %s") % L10nScript.language_name(str(_read("language", "es")))


func _page_heading(title: String, subtitle: String) -> void:
	var heading: Label = _label(title, 25, INK)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(heading)
	if not subtitle.is_empty():
		var subtitle_label: Label = _paragraph(subtitle, 15, MUTED)
		subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(subtitle_label)


func _hero_metric_max(metric: String) -> float:
	var maximum: float = 1.0
	for hero_id: String in HEROES:
		var hero: Dictionary = _hero_info(hero_id)
		if metric == "damage":
			maximum = maxf(maximum, float(hero.get("damage", 0.0)))
		elif metric == "cadence":
			maximum = maxf(maximum, 60.0 / maxf(float(hero.get("interval", 1.0)), 0.01))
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
	track.bg_color = Color("343a3d")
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
	for hero_value: Variant in team:
		var hero_id: String = str(hero_value)
		descriptions.append("%s · %s" % [str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id))), _hero_equipment_summary(hero_id)])
	return " · ".join(descriptions) if not descriptions.is_empty() else "Añade guardianes para preparar el equipo."


func _light_total() -> int:
	return int(_expedition_data().get("light", 0))


func _team() -> Array:
	var value: Variant = _read("selected_team", [])
	return value if value is Array else []


func _capacity() -> int:
	if is_instance_valid(_app) and _app.has_method("get_guardian_capacity"):
		return int(_app.call("get_guardian_capacity"))
	return 3


func _can_defend() -> bool:
	var count: int = _team().size()
	return count >= 2 and count <= _capacity() and not _is_read_only()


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


func _equipped_item(hero_id: String, slot_id: String) -> Dictionary:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return {}
	var instance_id: String = str(expedition.call("equipped_instance_id", hero_id, slot_id))
	if instance_id.is_empty():
		return {}
	var instance: Dictionary = expedition.call("item_instance", instance_id)
	var definition: Dictionary = expedition.call("item_definition", str(instance.get("definition_id", "")))
	return {"instance": instance, "definition": definition} if not instance.is_empty() and not definition.is_empty() else {}


func _equipped_item_locations(expedition: Variant) -> Dictionary:
	var item_state: Variant = expedition.call("item_inventory_state")
	if not item_state is Dictionary:
		return {}
	var equipment: Variant = item_state.get("equipment", {})
	if not equipment is Dictionary:
		return {}
	var locations: Dictionary = {}
	for hero_id: String in HEROES:
		var hero_equipment: Variant = equipment.get(hero_id, {})
		if not hero_equipment is Dictionary:
			continue
		for slot_id: String in ITEM_SLOTS:
			var instance_id: String = str(hero_equipment.get(slot_id, ""))
			if not instance_id.is_empty():
				locations[instance_id] = {"hero_id": hero_id, "slot_id": slot_id}
	return locations


func _hero_equipment_summary(hero_id: String) -> String:
	var weapon: Dictionary = _equipped_item(hero_id, "weapon")
	var bond: Dictionary = _equipped_item(hero_id, "bond")
	var weapon_name: String = _visible_item_name(weapon.get("definition", {})) if not weapon.is_empty() else "Sin arma"
	var bond_name: String = _visible_item_name(bond.get("definition", {})) if not bond.is_empty() else "Vínculo vacío"
	return "%s · %s" % [weapon_name, bond_name]


func _visible_item_name(definition: Dictionary) -> String:
	if bool(definition.get("legacy", false)):
		return L10nScript.t("Arma conservada")
	return str(definition.get("name", "Pieza de equipo"))


func _affinity_name(affinity: String) -> String:
	match affinity:
		"senda": return L10nScript.t("Senda")
		"raiz": return L10nScript.t("Raíz")
		"amparo": return L10nScript.t("Amparo")
		_: return L10nScript.t("Sin afinidad")


func _rarity_name(rarity: String) -> String:
	match rarity:
		"common": return L10nScript.t("Común")
		"uncommon": return L10nScript.t("Poco común")
		"rare": return L10nScript.t("Rara")
		"epic": return L10nScript.t("Épica")
		"legacy": return L10nScript.t("Conservada")
		_: return L10nScript.t("Pieza")


func _item_effect_text(effect_value: Variant) -> String:
	if effect_value is Array:
		var parts: Array[String] = []
		for effect: Variant in effect_value:
			var part: String = _item_effect_text(effect)
			if not part.is_empty():
				parts.append(part)
		return "; ".join(parts) if not parts.is_empty() else "Sin efecto visible"
	if not effect_value is Dictionary:
		return "Sin efecto visible"
	var effect: Dictionary = effect_value
	var stat: String = str(effect.get("stat", ""))
	var value: Variant = effect.get("value")
	if stat == "legacy_preset" and value is Dictionary:
		return L10nScript.t("Conserva fuerza ×%0.2f y ritmo ×%0.2f") % [float(value.get("damage_multiplier", 1.0)), 1.0 / maxf(float(value.get("interval_multiplier", 1.0)), 0.01)]
	var amount: String = str(value)
	if value is int or value is float:
		amount = "%0.2f" % float(value)
		if amount.contains("."):
			while amount.ends_with("0"):
				amount = amount.trim_suffix("0")
			amount = amount.trim_suffix(".")
		if float(value) > 0.0:
			amount = "+" + amount
	match stat:
		"damage": return L10nScript.t("Ataque básico: %s daño") % amount
		"range": return L10nScript.t("Alcance básico: %s") % amount
		"splash_radius": return L10nScript.t("Radio de impacto: %s") % amount
		"pierce_targets": return L10nScript.t("Atraviesa %s objetivo(s) adicional(es)") % amount
		"radius": return L10nScript.t("Radio del poder: %s") % amount
		"duration": return L10nScript.t("Duración del poder: %s s") % amount
		"barrier": return L10nScript.t("Barrera del árbol: %s") % amount
		"interrupt_windup": return "Puede interrumpir una preparación enemiga"
		"dominion_pierce": return "Dominio: cada tercer básico atraviesa hasta tres enemigos al 60 %"
		"dominion_root_splash": return "Dominio: el estallido del básico enraíza 0,35 s"
		"dominion_barrier": return "Dominio: barrera ×1,5 y suelo de 6 con guardián en guardia"
		_: return L10nScript.t("Efecto: %s") % stat.replace("_", " ")


func _affinity_summary(state: Dictionary) -> String:
	var counts: Dictionary = state.get("counts", {})
	var tiers: Dictionary = state.get("tiers", {})
	var labels: Array[String] = []
	for affinity: String in ["senda", "raiz", "amparo"]:
		var active_tiers: Array = tiers.get(affinity, [])
		var tier_note: String = ""
		if 6 in active_tiers:
			tier_note = " · dominio"
		elif 4 in active_tiers:
			tier_note = " · efecto ampliado"
		elif 2 in active_tiers:
			tier_note = " · efecto activo"
		labels.append(L10nScript.t("%s %d/6%s") % [_affinity_name(affinity), int(counts.get(affinity, 0)), tier_note])
	return " · ".join(labels)


func _selected_item_slot(hero_id: String) -> String:
	var slot: String = str(_app.get_meta("refuge_item_slot_%s" % hero_id, "weapon"))
	return slot if ITEM_SLOTS.has(slot) else "weapon"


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


func _select_sanctuary(sanctuary_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("select_sanctuary"):
		_refresh_hub("No se pudo guardar la selección del santuario.")
		return
	if not bool(expedition.call("select_sanctuary", sanctuary_id)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	_refresh_hub()


func _refresh_hub(message: String = "") -> void:
	if is_instance_valid(_app) and _app.has_method("show_hub"):
		_app.call("show_hub", message)


func _inspect_hero(hero_id: String) -> void:
	_invoke("_inspect_hero", [hero_id])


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


func _select_item_slot(hero_id: String, slot_id: String) -> void:
	if not ITEM_SLOTS.has(slot_id):
		return
	_app.set_meta("refuge_item_slot_%s" % hero_id, slot_id)
	_refresh_hub()


func _select_armory_item(hero_id: String, slot_id: String, instance_id: String) -> void:
	_app.set_meta("refuge_item_slot_%s" % hero_id, slot_id)
	_app.set_meta("refuge_item_candidate_%s_%s" % [hero_id, slot_id], instance_id)
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_app.set_meta("refuge_armory_reveal_detail", _compact_armory_actions())
	_refresh_hub()


func _select_gem_candidate(hero_id: String, instance_id: String) -> void:
	_app.set_meta("refuge_gem_candidate_%s" % hero_id, instance_id)
	_app.set_meta("refuge_gem_socket_transaction_%s_%s" % [hero_id, instance_id.sha256_text()], _new_inventory_transaction_id("gem-socket"))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _confirm_gem_socket(hero_id: String, instance_id: String, transaction_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir el inventario de gemas.")
		return
	var response: Dictionary = expedition.call("socket_gem", hero_id, instance_id, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	_app.set_meta("refuge_gem_candidate_%s" % hero_id, "")
	_app.set_meta("refuge_gem_socket_transaction_%s_%s" % [hero_id, instance_id.sha256_text()], "")
	var gem: Dictionary = response.get("gem", {})
	var definition: Dictionary = gem.get("definition", {})
	_refresh_hub(L10nScript.t("Engastaste %s · Rango %d.") % [str(definition.get("name", L10nScript.t("la gema"))), int(gem.get("instance", {}).get("rank", 1))])


func _confirm_gem_unsocket(hero_id: String, transaction_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir el inventario de gemas.")
		return
	var response: Dictionary = expedition.call("unsocket_gem", hero_id, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	var gem: Dictionary = response.get("gem", {})
	var instance_id: String = str(gem.get("instance", {}).get("instance_id", ""))
	_app.set_meta("refuge_gem_unsocket_transaction_%s_%s" % [hero_id, instance_id.sha256_text()], "")
	_refresh_hub(L10nScript.t("Retiraste %s · Rango %d. La gema vuelve al inventario.") % [str(gem.get("definition", {}).get("name", L10nScript.t("la gema"))), int(gem.get("instance", {}).get("rank", 1))])


func _toggle_fusion_gem(instance_id: String) -> void:
	var selected_value: Variant = _app.get_meta("refuge_fusion_gem_ids", [])
	var selected_ids: Array = selected_value.duplicate() if selected_value is Array else []
	if instance_id in selected_ids:
		selected_ids.erase(instance_id)
	elif selected_ids.size() < 3:
		selected_ids.append(instance_id)
	else:
		return
	_app.set_meta("refuge_fusion_gem_ids", selected_ids)
	_app.set_meta("refuge_fusion_transaction_id", "")
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _confirm_gem_fusion(instance_ids: Array, transaction_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir la forja.")
		return
	var response: Dictionary = expedition.call("fuse_gems", instance_ids, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	_app.set_meta("refuge_fusion_gem_ids", [])
	_app.set_meta("refuge_fusion_transaction_id", "")
	var result_gem: Dictionary = response.get("resulting_gem", {})
	var result_instance: Dictionary = result_gem.get("instance", {})
	var result_definition: Dictionary = result_gem.get("definition", {})
	_refresh_hub(L10nScript.t("Fusión completada: %s · Rango %d. Saldo: %d luz.") % [str(result_definition.get("name", "Gema")), int(result_instance.get("rank", 1)), int(response.get("total_light", _light_total()))])


func _confirm_item_upgrade(instance_id: String, next_level: int, transaction_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir la forja.")
		return
	var response: Dictionary = expedition.call("upgrade_item", instance_id, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	if int(response.get("next_level", -1)) != next_level:
		next_level = int(response.get("next_level", next_level))
	var tx_key: String = "refuge_upgrade_transaction_%s_%d" % [instance_id.sha256_text(), next_level]
	_app.set_meta(tx_key, "")
	_refresh_hub(L10nScript.t("Pieza mejorada a +%d. Saldo: %d luz.") % [next_level, int(response.get("total_light", _light_total()))])


func _select_reforge_option(instance_id: String, affix_index: int, option_id: String) -> void:
	var option_key: String = "refuge_reforge_option_%s_%d" % [instance_id.sha256_text(), affix_index]
	var transaction_key: String = "refuge_reforge_transaction_%s_%d" % [instance_id.sha256_text(), affix_index]
	_app.set_meta(option_key, option_id)
	_app.set_meta(transaction_key, _new_inventory_transaction_id("item-reforge"))
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_refresh_hub()


func _confirm_item_reforge(instance_id: String, affix_index: int, option_id: String, transaction_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir la forja.")
		return
	var response: Dictionary = expedition.call("reforge_item", instance_id, affix_index, option_id, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	_app.set_meta("refuge_reforge_option_%s_%d" % [instance_id.sha256_text(), affix_index], "")
	_app.set_meta("refuge_reforge_transaction_%s_%d" % [instance_id.sha256_text(), affix_index], "")
	_refresh_hub(L10nScript.t("Atributo reforjado: %s. Saldo: %d luz.") % [str(response.get("selected_option", {}).get("label", L10nScript.t("opción elegida"))), int(response.get("total_light", _light_total()))])


func _confirm_sell_item(instance_id: String, definition: Dictionary) -> void:
	if _is_read_only() or instance_id.is_empty() or not bool(definition.get("sellable", true)):
		return
	var instance: Dictionary = _read("expedition").call("item_instance", instance_id)
	var amount: int = int(definition.get("sell_value", 0)) * int(instance.get("rank", 1))
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Vender pieza"
	dialog.dialog_text = L10nScript.t("¿Vender %s por %d luz? La venta no se puede deshacer.") % [_visible_item_name(definition), amount]
	_root.add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
		_invoke("_sell_item", [instance_id])
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(mini(440, int(_app.get_viewport_rect().size.x) - 24), 180))


func _armory_scroll_position() -> float:
	if _body == null:
		return 0.0
	var parent: Node = _body.get_parent()
	return float(parent.scroll_vertical) if parent is ScrollContainer else 0.0


func _restore_armory_scroll() -> void:
	if _body == null or _app == null:
		return
	var parent: Node = _body.get_parent()
	if parent is ScrollContainer:
		parent.set_deferred("scroll_vertical", int(_app.get_meta("refuge_armory_scroll", 0.0)))
		if _compact_armory_actions() and bool(_app.get_meta("refuge_armory_reveal_detail", false)):
			_app.set_meta("refuge_armory_reveal_detail", false)
			_reveal_armory_detail.call_deferred()


func _reveal_armory_detail() -> void:
	# Espera el layout real: el detalle debe aparecer tras tocar una pieza,
	# incluso si el inventario contiene muchas filas.
	await _app.get_tree().process_frame
	await _app.get_tree().process_frame
	if not is_instance_valid(_body):
		return
	var scroll: ScrollContainer = _body.get_parent() as ScrollContainer
	var detail: Control = _body.find_child("ArmoryItemDetail", true, false) as Control
	if scroll != null and detail != null:
		scroll.ensure_control_visible(detail)


func _reveal_armory_grid() -> void:
	if not is_instance_valid(_body):
		return
	var scroll: ScrollContainer = _body.get_parent() as ScrollContainer
	var grid: Control = _body.find_child("ArmoryGrid", true, false) as Control
	if scroll != null and grid != null:
		scroll.scroll_vertical = maxi(0, roundi(grid.position.y))


func _unequip_item(hero_id: String, slot_id: String, instance_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if _is_read_only() or not is_instance_valid(expedition) or instance_id.is_empty():
		return
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	var transaction_id: String = ""
	if is_instance_valid(_app) and _app.has_method("_inventory_transaction_id"):
		transaction_id = str(_app.call("_inventory_transaction_id", "unequip"))
	else:
		transaction_id = "unequip:%s:%s:%d" % [hero_id, slot_id, Time.get_ticks_usec()]
	var response: Dictionary = expedition.call("unequip_item", hero_id, slot_id, transaction_id)
	if not bool(response.get("accepted", false)):
		_refresh_hub(str(expedition.get("last_error")))
		return
	_app.set("inspected_hero", hero_id)
	_app.set_meta("refuge_item_candidate_%s_%s" % [hero_id, slot_id], instance_id)
	_refresh_hub("Pieza retirada. Sigue en tu inventario y puedes equiparla en otro guardián.")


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
	button.add_theme_color_override("font_hover_color", PAPER_LIGHT)
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var background: Color = WOOD_LIGHT if state != "pressed" else PAPER_SHADE
		button.add_theme_stylebox_override(state, _frame_style(background, BRASS, 7, 8))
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
	var bg: Color = PAPER_SHADE
	var border: Color = BRASS
	var text_color: Color = INK
	var radius: int = 7
	var padding: int = 9
	match kind:
		"primary":
			bg = AMBER
			border = Color("f1c36b")
			text_color = Color("261b0e")
		"secondary", "slot":
			bg = SLOT_HOLE if kind == "slot" else WOOD_LIGHT
			border = Color("3d3a30") if kind == "slot" else BRASS
			text_color = PAPER_LIGHT
		"nav":
			bg = WOOD
			border = Color("554330")
			text_color = PAPER_LIGHT
		"nav_active":
			bg = WOOD_LIGHT
			border = GOLD
			text_color = GOLD
		"tab":
			bg = WOOD_LIGHT
			border = BRASS
			text_color = INK
		"tab_active", "selected", "slot_active":
			bg = Color("3a3024")
			border = GOLD
			text_color = PAPER_LIGHT
		"chip", "chip_active":
			bg = SLOT_HOLE
			border = Color("3d3a30") if kind == "chip" else GOLD
			text_color = INK if kind == "chip" else GOLD
			radius = 6
			padding = 6
		"quiet":
			bg = PAPER_SHADE
			border = BRASS
			text_color = INK
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var state_bg: Color = bg
		var state_border: Color = border
		if state == "hover":
			state_bg = _hover_color(bg)
			state_border = GOLD if kind in ["primary", "secondary", "slot", "slot_active", "nav", "nav_active", "tab_active", "selected", "chip", "chip_active"] else BRASS
		elif state == "pressed":
			state_bg = Color("41311d") if kind in ["primary", "nav_active", "tab_active", "selected", "slot_active", "chip_active"] else Color("303940")
		elif state == "disabled":
			state_bg = Color("292c2d")
			state_border = Color("554b3d")
		var style: StyleBoxFlat = _frame_style(state_bg, state_border, radius, padding)
		if kind in ["primary", "selected", "slot_active"] and state != "disabled":
			style.set_border_width_all(2)
		if kind == "nav_active" and state != "disabled":
			style.border_width_left = 3
			style.border_width_right = 1
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)
	button.add_theme_color_override("font_disabled_color", Color("b9b4a5"))
	var focus_style: StyleBoxFlat = _frame_style(Color(0, 0, 0, 0), GOLD, radius, 0)
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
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
	divider.color = Color("765a3a")
	divider.custom_minimum_size.y = 1.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider)


func _add_hairline(parent: Node) -> void:
	var divider: ColorRect = ColorRect.new()
	divider.color = Color("5a4936")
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


func _hub_state() -> Dictionary:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("hub_state"):
		return {}
	var value: Variant = expedition.call("hub_state")
	return value if value is Dictionary else {}


func _hub_victories() -> int:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return 0
	return int(expedition.data.get("victories", 0))


func _build_difficulty_selector() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var title: Label = _label("Dificultad", 12, GOLD)
	title.name = "RefugeDifficultyTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.tooltip_text = "Calma reduce el empuje enemigo; Asedio lo aumenta. La recompensa en luz no cambia."
	row.add_child(title)
	var hub: Dictionary = _hub_state()
	var current: String = str(hub.get("difficulty", "marcha"))
	var victories: int = _hub_victories()
	for entry: Array in [["calma", "Calma"], ["marcha", "Marcha"], ["asedio", "Asedio"]]:
		var difficulty_id: String = str(entry[0])
		var chip: Button = _action_button(str(entry[1]), _on_difficulty_pressed.bind(difficulty_id), "tab_active" if current == difficulty_id else "tab")
		chip.name = "RefugeDifficulty_" + difficulty_id
		chip.custom_minimum_size = Vector2(0.0, 40.0)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_size_override("font_size", 11)
		chip.disabled = victories < 1 or _is_read_only()
		chip.tooltip_text = "Disponible tras la primera defensa ganada." if victories < 1 else "Elige la presión de la próxima defensa."
		row.add_child(chip)
	_body.add_child(row)


func _on_difficulty_pressed(difficulty_id: String) -> void:
	if is_instance_valid(_app) and _app.has_method("_set_difficulty"):
		_app.call("_set_difficulty", difficulty_id)


func _build_home_hint() -> void:
	var hub: Dictionary = _hub_state()
	var hints_value: Variant = hub.get("hints", {})
	var hints: Dictionary = hints_value if hints_value is Dictionary else {}
	if bool(hints.get("hub_tips_v1", false)):
		return
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "RefugeHomeHint"
	panel.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, BRASS, 7, 5))
	_body.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var tip: Label = _label("CONSEJO · La dificultad se elige aquí y el botín nuevo se revisa en Armería » Equipo » Chatarra segura.", 10, INK)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.custom_minimum_size = Vector2(0.0, 40.0)
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tip)
	var dismiss: Button = _action_button("Entendido", _on_hint_dismissed.bind("hub_tips_v1"), "chip")
	dismiss.name = "RefugeHintDismiss"
	dismiss.custom_minimum_size = Vector2(84.0, 40.0)
	dismiss.size_flags_horizontal = Control.SIZE_SHRINK_END
	dismiss.add_theme_font_size_override("font_size", 10)
	row.add_child(dismiss)


func _on_hint_dismissed(key: String) -> void:
	if is_instance_valid(_app) and _app.has_method("_dismiss_hub_hint"):
		_app.call("_dismiss_hub_hint", key)


func _build_kit_presets() -> void:
	var heading: Label = _label("Kits guardados", 13, INK)
	heading.tooltip_text = "Guarda la formación y el equipo actuales para cambiarlos en un toque."
	_body.add_child(heading)
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("kit"):
		return
	for slot: int in range(1, 4):
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _frame_style(SLOT_HOLE, Color("554330"), 7, 6))
		_body.add_child(panel)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		panel.add_child(row)
		var kit_value: Variant = expedition.call("kit", slot)
		var kit: Dictionary = kit_value if kit_value is Dictionary else {}
		var summary: Array[String] = ["Kit %d" % slot]
		if not kit.is_empty():
			var names: Array[String] = []
			for hero_value: Variant in kit.get("team", []):
				names.append(str(HERO_NAMES.get(str(hero_value), str(hero_value))))
			summary.append(", ".join(names))
		else:
			summary.append("vacío")
		var caption: Label = _label(" · ".join(summary), 11, INK)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.clip_text = true
		row.add_child(caption)
		var save_button: Button = _action_button("Guardar", _on_kit_save.bind(slot), "chip")
		save_button.name = "RefugeKitSave_%d" % slot
		save_button.custom_minimum_size = Vector2(74.0, 40.0)
		save_button.add_theme_font_size_override("font_size", 10)
		save_button.disabled = _is_read_only()
		row.add_child(save_button)
		var use_button: Button = _action_button("Usar", _on_kit_use.bind(slot), "chip")
		use_button.name = "RefugeKitUse_%d" % slot
		use_button.custom_minimum_size = Vector2(60.0, 40.0)
		use_button.add_theme_font_size_override("font_size", 10)
		use_button.disabled = kit.is_empty()
		row.add_child(use_button)


func _on_kit_save(slot: int) -> void:
	if is_instance_valid(_app) and _app.has_method("_save_kit"):
		_app.call("_save_kit", slot)


func _on_kit_use(slot: int) -> void:
	if is_instance_valid(_app) and _app.has_method("_apply_kit"):
		_app.call("_apply_kit", slot)


func _prepare_junk_from_result() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("preview_junk_sale"):
		return
	var preview: Dictionary = expedition.call("preview_junk_sale")
	_app.set_meta("refuge_junk_preview", preview)
	_app.set_meta("refuge_junk_tx", _new_inventory_transaction_id("junk-sale"))
	_app.set_meta("refuge_armory_scroll", 0.0)


func on_back_requested() -> bool:
	if is_instance_valid(_settings_menu) and _settings_menu.visible:
		_settings_menu.hide()
		return true
	var page: String = str(_read("hub_page", "tree"))
	if page != "tree":
		if is_instance_valid(_app) and _app.has_method("_open_hub_page"):
			_app.call("_open_hub_page", "tree")
		return true
	return false


func _apply_safe_insets() -> void:
	var adapter: Variant = _read("viewport_adapter")
	if not is_instance_valid(adapter) or not adapter.has_method("safe_insets"):
		return
	var safe: Vector4i = adapter.call("safe_insets")
	if safe == Vector4i.ZERO:
		return
	for node_name: String in ["RefugeTitle", "RefugeWallet"]:
		var control: Control = _root.find_child(node_name, true, false) as Control
		if control != null:
			control.position += Vector2(float(safe.x), float(safe.y))
	for node_name: String in ["RefugeNavigation", "RefugeSquadDock"]:
		var control: Control = _root.find_child(node_name, true, false) as Control
		if control == null:
			continue
		control.offset_left += float(safe.x)
		control.offset_right -= float(safe.z)
		control.offset_bottom -= float(safe.w)
		if node_name == "RefugeNavigation":
			control.offset_top += float(safe.y)


func _focus_initial() -> void:
	if not is_instance_valid(_root):
		return
	var page: String = str(_read("hub_page", "tree"))
	var target: Control = _root.find_child("RefugeDefender" if page == "tree" else "RefugeNav_" + page, true, false) as Control
	if target is Button and (target as Button).disabled:
		target = _root.find_child("RefugeNav_tree", true, false) as Control
	if target != null and target.is_inside_tree() and target.is_visible_in_tree():
		target.grab_focus()
