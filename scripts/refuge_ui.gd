extends RefCounted
## Presentación del refugio superpuesta al claro. El mundo y la cámara los aporta main.gd.

const SkillIcon = preload("res://scripts/skill_icon.gd")
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const ITEM_SLOTS: Array[String] = ["weapon", "bond"]
const SLOT_NAMES: Dictionary = {"weapon": "Arma", "bond": "Vínculo"}
const SANCTUARY_NAMES: Dictionary = {"glade": "Claro del Guardián", "autumn": "Bosque otoñal"}
const ADDON_IDS: Array[String] = ["thorn", "frost", "empty"]
const HERO_NAMES: Dictionary = {"archer": "Vigía", "mage": "Tejedor", "sentinel": "Paladín"}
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
var _settings_menu: PopupMenu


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
	var preview_roster: Array = _app._roster_for_run() if _app.has_method("_roster_for_run") else []
	var tree_command20: bool = _is_tree_command20_experience()
	var first_instance_id: String = str(preview_roster[0].get("roster_instance_id", "")) if not preview_roster.is_empty() else ""
	preview.setup({"run_id": "refuge-preview", "team": _app.selected_team.duplicate(), "seed": 42, "talents": _app.talents.duplicate(), "equipment": _app.equipment.duplicate(), "defense_mode": "tree", "combat_profile_id": "tree_command_20" if tree_command20 else "", "tree_addons": false if tree_command20 else bool(_read("tree_addons", true)), "addon_loadout": [] if tree_command20 else _read("addon_loadout", []), "manual_tree_control": true, "guardian_auto_attacks_enabled": tree_command20, "selected_guardian_instance_id": first_instance_id, "scenario_id": "iteration_20_horde" if tree_command20 else "iteration_16_horde", "scenario_file": "res://data/scenarios/iteration_20_horde.json" if tree_command20 else "res://data/scenarios/iteration_16_horde.json", "runtime_profile_id": "squad14", "guardian_capacity": maxi(2, preview_roster.size()), "eligible_guardian_count": maxi(preview_roster.size(), _app.get_eligible_guardian_count() if _app.has_method("get_eligible_guardian_count") else preview_roster.size()), "roster": preview_roster})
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
	for entry: Array in [["tree", "Árbol"], ["team", "Guardianes"], ["armory", "Equipo"], ["collection", "Colección"]]:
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

func _information_panel_width(viewport_x: float, page: String) -> float:
	if page == "armory" and viewport_x >= 1100.0:
		return minf(560.0, viewport_x * 0.45)
	return minf(368.0, maxf(0.0, viewport_x - 32.0))


func _build_information_panel(viewport: Vector2) -> void:
	var outer: PanelContainer = PanelContainer.new()
	outer.name = "RefugeInformationPanel"
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	outer.custom_minimum_size.x = 0.0
	outer.clip_contents = true
	outer.add_theme_stylebox_override("panel", _frame_style(WOOD, BRASS, 12, 8))
	_root.add_child(outer)
	if _mobile_sheet:
		var page: String = str(_read("hub_page", "tree"))
		var editing_loadout: bool = page in ["team", "armory"]
		var top_anchor: float = 0.20 if page == "armory" else (0.23 if editing_loadout else 0.58)
		_place(outer, 0.0, top_anchor, 1.0, 1.0, 8.0, 0.0, -8.0, -8.0)
	else:
		var panel_width: float = _information_panel_width(viewport.x, str(_read("hub_page", "tree")))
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
		_: _build_tree_page()
	_add_settings()
	var defend: Button = _action_button("Defender", _invoke.bind("start_run", []), "primary")
	defend.custom_minimum_size.y = 52
	defend.disabled = not _can_defend()
	if defend.disabled:
		defend.tooltip_text = "Prepara dos o tres guardianes y asegúrate de que el guardado esté disponible."
	panel_layout.add_child(defend)


func _build_tree_page() -> void:
	_page_heading("Árbol", "El centro del claro está listo. Prepara el equipo y sal a defender.")
	var wins: int = int(_expedition_data().get("victories", 0))
	_body.add_child(_paragraph("%d defensa%s ganada%s." % [wins, "" if wins == 1 else "s", "" if wins == 1 else "s"], 14, MUTED))
	var objective: String = _next_objective_text()
	if not objective.is_empty():
		_body.add_child(_paragraph(objective, 12, MOSS_DARK))
	_build_sanctuary_selector()
	_add_divider(_body)
	_build_tree_upgrades()
	_add_divider(_body)
	_body.add_child(_label("Equipo preparado", 18, INK))
	_body.add_child(_paragraph(_team_summary(), 15, MOSS_DARK))
	_body.add_child(_action_button("Cambiar guardianes", _open_page.bind("team"), "secondary"))
	_body.add_child(_action_button("Revisar equipo", _open_page.bind("armory"), "quiet"))
	_add_divider(_body)
	if not _is_tree_command20_experience():
		_build_addon_slots()


func _is_tree_command20_experience() -> bool:
	return str(_read("combat_profile_id", "")) == "tree_command_20"


func _next_objective_text() -> String:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		return ""
	var sanctuary: Dictionary = expedition.call("get_sanctuary_state") if expedition.has_method("get_sanctuary_state") else {}
	var unlocked: Variant = sanctuary.get("unlocked_ids", ["glade"])
	if not unlocked is Array or "autumn" not in unlocked:
		return "Próximo objetivo: vence al Guardián de la Raíz para abrir el bosque otoñal."
	for branch_id: String in ["vitalidad", "precision", "renuevo"]:
		var offer: Dictionary = expedition.call("preview_tree_upgrade", branch_id)
		if bool(offer.get("ok", false)) and bool(offer.get("affordable", false)):
			return "Próximo objetivo: %s (%d luz) en Raíces del árbol." % [str(offer.get("name", "mejora permanente")), int(offer.get("cost", 0))]
	return "Próximo objetivo: reúne luz para la siguiente mejora permanente."


func _build_tree_upgrades() -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("preview_tree_upgrade"):
		return
	_body.add_child(_label("Raíces del árbol", 18, INK))
	_body.add_child(_paragraph("Mejoras permanentes para tus próximas defensas.", 13, MUTED))
	var state: Dictionary = expedition.call("tree_progress_state")
	var ranks: Dictionary = state.get("ranks", {})
	for branch: Array in [["vitalidad", "Raíces vitales", "+5% de vida del árbol"], ["precision", "Savia despierta", "+3% de daño básico"], ["renuevo", "Ciclo de renuevo", "−3% de recarga de habilidades"]]:
		var branch_id: String = branch[0]
		var rank: int = int(ranks.get(branch_id, 0))
		var offer: Dictionary = expedition.call("preview_tree_upgrade", branch_id)
		var price: String = "%d luz" % int(offer.get("cost", 0)) if bool(offer.get("ok", false)) else "Máximo"
		var button: Button = _action_button("%s · %d/3\n%s por rango · %s" % [branch[1], rank, branch[2], price], _purchase_tree_upgrade.bind(branch_id), "secondary")
		button.disabled = _is_read_only() or not bool(offer.get("ok", false)) or not bool(offer.get("affordable", false))
		_body.add_child(button)


func _purchase_tree_upgrade(branch_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_refresh_hub("No se pudo abrir el progreso del árbol.")
		return
	var result: Dictionary = expedition.call("purchase_tree_upgrade", branch_id, _new_inventory_transaction_id("tree-upgrade"))
	if not bool(result.get("accepted", false)):
		_refresh_hub("No se pudo guardar la mejora: %s." % str(result.get("reason", "error")))
		return
	_refresh_hub("La raíz creció al rango %d. Te quedan %d de luz." % [int(result.get("rank", 0)), int(result.get("total_light", 0))])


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
			{"id": "glade", "title": "Claro del Guardián", "description": "Defiende el claro y su árbol central.", "unlocked": "glade" in unlocked, "completed": "glade" in completed, "selected": selected_id == "glade"},
			{"id": "autumn", "title": "Bosque otoñal", "description": "Se abre al vencer en el Claro del Guardián.", "unlocked": "autumn" in unlocked, "completed": "autumn" in completed, "selected": selected_id == "autumn"}
		]
	_add_divider(_body)
	_body.add_child(_label("Santuarios", 17, INK))
	_body.add_child(_paragraph("Cada santuario conserva su avance. La victoria en el claro abre el bosque otoñal.", 12, MUTED))
	for option_value: Variant in options:
		if not option_value is Dictionary:
			continue
		var option: Dictionary = option_value
		var sanctuary_id: String = str(option.get("id", ""))
		var is_unlocked: bool = bool(option.get("unlocked", false))
		var is_selected: bool = bool(option.get("selected", false))
		var is_completed: bool = bool(option.get("completed", false))
		var title: String = str(option.get("title", SANCTUARY_NAMES.get(sanctuary_id, sanctuary_id)))
		var state_note: String = " · Completado" if is_completed else (" · Seleccionado" if is_selected else "")
		var button: Button = _action_button(("Jugar: " if is_unlocked else "Bloqueado: ") + title + state_note, _select_sanctuary.bind(sanctuary_id), "selected" if is_selected else "quiet")
		button.disabled = not is_unlocked or is_selected or _is_read_only()
		_body.add_child(button)
		var description: String = str(option.get("description", ""))
		if not description.is_empty():
			_body.add_child(_paragraph(description, 11, MUTED))
		if not is_unlocked:
			_body.add_child(_paragraph("Gana una defensa en el Claro del Guardián para desbloquearlo.", 11, MUTED))


func _build_collection_page() -> void:
	var expedition: Variant = _read("expedition")
	_page_heading("Colección", "Registro permanente de piezas descubiertas. Vender una pieza no borra su descubrimiento.")
	if not is_instance_valid(expedition) or not expedition.has_method("collection_state"):
		_body.add_child(_paragraph("No se pudo leer la colección.", 13, ERROR_INK))
		return
	var collection: Dictionary = expedition.call("collection_state")
	_body.add_child(_label("%d de %d piezas" % [int(collection.get("discovered_count", 0)), int(collection.get("total_count", 0))], 17, MOSS_DARK))
	for milestone: Array in [["3", 5], ["6", 10], ["9", 15], ["12", 20]]:
		var milestone_id: String = milestone[0]
		var claimed: bool = milestone_id in collection.get("claimed_milestones", [])
		var unlocked: bool = int(collection.get("discovered_count", 0)) >= int(milestone_id)
		var status: String = "Reclamado" if claimed else ("Reclamar" if unlocked else "Por descubrir")
		var milestone_button: Button = _action_button("%s · %s piezas · %d luz" % [status, milestone_id, milestone[1]], _claim_collection_milestone.bind(milestone_id), "secondary")
		milestone_button.disabled = claimed or not unlocked or _is_read_only()
		_body.add_child(milestone_button)
	_add_divider(_body)
	var entries: Variant = collection.get("items", [])
	if not entries is Array or entries.is_empty():
		_body.add_child(_paragraph("Todavía no hay piezas en el catálogo.", 13, MUTED))
		return
	for entry_value: Variant in entries:
		if not entry_value is Dictionary:
			continue
		var definition: Dictionary = entry_value.get("definition", {})
		var discovered: bool = bool(entry_value.get("discovered", false))
		var item_name: String = str(definition.get("name", "Pieza")) if discovered else "Pieza por descubrir"
		var slot_name: String = str(SLOT_NAMES.get(str(definition.get("slot", "")), "Equipo"))
		var status: String = "Descubierta" if discovered else "Sin descubrir"
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _frame_style(PAPER_LIGHT if discovered else PAPER_SHADE, Color("c7bd9d"), 6, 7))
		var content: VBoxContainer = VBoxContainer.new()
		content.add_theme_constant_override("separation", 1)
		row.add_child(content)
		content.add_child(_label("%s · %s" % [item_name, status], 13, MOSS_DARK if discovered else MUTED))
		if discovered:
			content.add_child(_paragraph("%s · %s" % [slot_name, str(definition.get("description", ""))], 11, MUTED))
		else:
			content.add_child(_paragraph("%s · La ficha aparecerá cuando la encuentres." % slot_name, 11, MUTED))
		_body.add_child(row)


func _claim_collection_milestone(milestone_id: String) -> void:
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition): return
	var result: Dictionary = expedition.call("claim_collection_milestone", milestone_id)
	_refresh_hub("Colección: +%d luz." % int(result.get("light", 0)) if bool(result.get("accepted", false)) else "No se pudo reclamar el premio de colección.")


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
	identity.add_child(_paragraph(_hero_equipment_summary(hero_id), 11, BRASS))
	var team: Array = _team()
	var in_team: bool = hero_id in team
	var team_action: Button = _action_button("Quitar del equipo" if in_team else "Añadir al equipo", _invoke.bind("_toggle_unit", [hero_id]), "secondary" if in_team else "primary")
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
		var state_text: String = "Disponible" if member_index < 0 else "En el equipo"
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
	_body.add_child(_label("Equipo preparado · %d/%d" % [team.size(), capacity], 17, INK))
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
	_body.add_theme_constant_override("separation", 5)
	if not _mobile_sheet:
		_page_heading("Equipo", "")
	var hero_id: String = _valid_hero(str(_read("inspected_hero", "archer")))
	_build_armory_hero_select(hero_id)
	var slot_id: String = _selected_item_slot(hero_id)
	var slot_row: HBoxContainer = HBoxContainer.new()
	slot_row.add_theme_constant_override("separation", 8)
	_body.add_child(slot_row)
	for candidate_slot: String in ITEM_SLOTS:
		var active: bool = slot_id == candidate_slot
		slot_row.add_child(_action_button(str(SLOT_NAMES[candidate_slot]), _select_item_slot.bind(hero_id, candidate_slot), "tab_active" if active else "tab"))

	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition):
		_body.add_child(_paragraph("No se pudo abrir el inventario de equipo.", 13, ERROR_INK))
		return
	var current_id: String = str(expedition.call("equipped_instance_id", hero_id, slot_id))
	var equipped_locations: Dictionary = _equipped_item_locations(expedition)
	var filter_mode: String = _armory_filter_mode()
	var sort_mode: String = _armory_sort_mode()
	_build_armory_controls(hero_id, slot_id, filter_mode, sort_mode)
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

	var inspector_expanded: bool = bool(_app.get_meta("refuge_armory_inspector_expanded", false))
	var selection_header: HBoxContainer = HBoxContainer.new()
	selection_header.add_theme_constant_override("separation", 6)
	_body.add_child(selection_header)
	var pieces_label: Label = _label("Piezas · %d" % entries.size(), 15, INK)
	pieces_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_header.add_child(pieces_label)
	var inspector_button: Button = _action_button("Ocultar" if inspector_expanded else "Comparar", _toggle_armory_inspector, "tab")
	inspector_button.disabled = selected_id.is_empty()
	selection_header.add_child(inspector_button)
	if inspector_expanded and not selected_id.is_empty():
		_build_armory_item_inspector(hero_id, slot_id, selected_id, current_id, expedition, equipped_locations)

	if entries.is_empty():
		_body.add_child(_paragraph("No hay piezas en este filtro. Cambia de ranura o de filtro.", 13, MUTED))
	else:
		_build_armory_grid(entries, hero_id, slot_id, selected_id, current_id, equipped_locations)

	if selected_id.is_empty():
		_add_divider(_body)
		_build_gem_section(hero_id)
		_restore_armory_scroll()
		return
	var selected_entry: Dictionary = expedition.call("item_instance", selected_id)
	var selected_definition: Dictionary = expedition.call("item_definition", str(selected_entry.get("definition_id", "")))
	var compatible_heroes: Array = selected_definition.get("compatible_heroes", [])
	if hero_id not in compatible_heroes:
		_restore_armory_scroll()
		return
	var comparison: Dictionary = expedition.call("compare_item", hero_id, slot_id, selected_id, _team())
	if not bool(comparison.get("accepted", false)):
		_restore_armory_scroll()
		return
	if not inspector_expanded:
		_restore_armory_scroll()
		return
	_add_divider(_body)
	_build_gem_section(hero_id)
	_add_divider(_body)
	_build_forge_section(expedition, selected_id, selected_entry, selected_definition)
	_restore_armory_scroll()


func _build_armory_item_inspector(hero_id: String, slot_id: String, selected_id: String, current_id: String, expedition: Variant, equipped_locations: Dictionary) -> void:
	var selected_entry: Dictionary = expedition.call("item_instance", selected_id)
	var selected_definition: Dictionary = expedition.call("item_definition", str(selected_entry.get("definition_id", "")))
	var compatible_heroes: Array = selected_definition.get("compatible_heroes", [])
	if hero_id not in compatible_heroes:
		_build_incompatible_item_inspector(hero_id, selected_id, selected_entry, selected_definition, current_id, equipped_locations)
		return
	var comparison: Dictionary = expedition.call("compare_item", hero_id, slot_id, selected_id, _team())
	if not bool(comparison.get("accepted", false)):
		if str(comparison.get("reason", "")) == "already_equipped":
			var owner_id: String = str(comparison.get("equipped_hero_id", ""))
			var owner_name: String = str(_hero_info(owner_id).get("name", HERO_NAMES.get(owner_id, owner_id)))
			var owner_slot: String = str(SLOT_NAMES.get(str(comparison.get("equipped_slot_id", "")), "ranura"))
			_body.add_child(_paragraph("Esta pieza ya está en uso por %s, en %s. Retírala allí para poder equiparla aquí." % [owner_name, owner_slot.to_lower()], 12, MUTED))
		else:
			_body.add_child(_paragraph("No se pudo comparar esta pieza.", 12, ERROR_INK))
		return
	var current_entry: Dictionary = comparison.get("current", {}).get("definition", {})
	var selected_effect: String = _item_effect_text(selected_definition.get("effect", {}))
	var current_effect: String = _item_effect_text(current_entry.get("effect", {}))
	_add_divider(_body)
	_body.add_child(_label("Comparación", 15, INK))
	_body.add_child(_paragraph("Ahora: %s" % (current_effect if not str(comparison.get("current", {}).get("instance", {}).get("instance_id", "")).is_empty() else "Sin pieza"), 12, MUTED))
	_body.add_child(_paragraph("Con esta pieza: %s" % selected_effect, 13, MOSS_DARK))
	var affinity_before: Dictionary = comparison.get("affinity_before", {})
	var affinity_after: Dictionary = comparison.get("affinity_after", {})
	_body.add_child(_paragraph("Afinidad del equipo · ahora: %s" % _affinity_summary(affinity_before), 11, MUTED))
	_body.add_child(_paragraph("Al equipar: %s" % _affinity_summary(affinity_after), 11, MOSS_DARK))
	var definition_description: String = "Esta arma conserva su efecto para que la migración no cambie tu preparación." if bool(selected_definition.get("legacy", false)) else str(selected_definition.get("description", ""))
	if not definition_description.is_empty():
		_body.add_child(_paragraph(definition_description, 12, MUTED))

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	_body.add_child(action_row)
	if selected_id == current_id:
		var equipped_button: Button = _action_button("Ya equipado", Callable(), "selected")
		equipped_button.disabled = true
		action_row.add_child(equipped_button)
		var remove_button: Button = _action_button("Retirar", _unequip_item.bind(hero_id, slot_id, selected_id), "quiet")
		remove_button.disabled = _is_read_only()
		action_row.add_child(remove_button)
	else:
		var equip_button: Button = _action_button("Equipar", _equip_armory_item.bind(hero_id, slot_id, selected_id), "primary")
		equip_button.disabled = _is_read_only()
		action_row.add_child(equip_button)
	var is_sellable: bool = bool(selected_definition.get("sellable", true))
	if selected_id != current_id and is_sellable:
		var sell_button: Button = _action_button("Vender · %d luz" % (int(selected_definition.get("sell_value", 0)) * int(selected_entry.get("rank", 1))), _confirm_sell_item.bind(selected_id, selected_definition), "quiet")
		sell_button.disabled = _is_read_only()
		action_row.add_child(sell_button)
	elif not is_sellable:
		_body.add_child(_paragraph("Esta pieza se conserva y no se puede vender.", 11, MUTED))


func _toggle_armory_inspector() -> void:
	_app.set_meta("refuge_armory_scroll", _armory_scroll_position())
	_app.set_meta("refuge_armory_inspector_expanded", not bool(_app.get_meta("refuge_armory_inspector_expanded", false)))
	_refresh_hub()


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


func _build_armory_controls(hero_id: String, slot_id: String, filter_mode: String, sort_mode: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_body.add_child(row)
	var filter_button: Button = _action_button("Compatibles" if filter_mode == "hero" else "Escuadrón", _toggle_armory_filter, "tab_active" if filter_mode == "squad" else "tab")
	filter_button.custom_minimum_size.y = 46
	filter_button.tooltip_text = "Piezas del guardián inspeccionado o de todo el escuadrón desplegado."
	row.add_child(filter_button)
	var sort_button: Button = _action_button("Reciente" if sort_mode == "recent" else "Compatible", _toggle_armory_sort, "tab")
	sort_button.custom_minimum_size.y = 46
	sort_button.tooltip_text = "Reciente usa el orden de adquisición del inventario; Compatible prioriza la clase y el rango."
	row.add_child(sort_button)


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
	var panel_width: float = (width - 16.0) if _mobile_sheet else _information_panel_width(width, "armory")
	return _armory_columns_for_width(panel_width - 54.0)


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
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for entry: Dictionary in entries:
		grid.add_child(_make_armory_card(entry, hero_id, slot_id, selected_id, current_id, equipped_locations))


func _make_armory_card(entry: Dictionary, hero_id: String, slot_id: String, selected_id: String, current_id: String, equipped_locations: Dictionary) -> Button:
	var instance: Dictionary = entry.get("instance", {})
	var definition: Dictionary = entry.get("definition", {})
	var instance_id: String = str(instance.get("instance_id", ""))
	var equipped: bool = instance_id == current_id
	var location: Dictionary = equipped_locations.get(instance_id, {})
	var suffix: String = ""
	if equipped:
		suffix = " · En uso"
	elif not location.is_empty():
		var owner_id: String = str(location.get("hero_id", ""))
		suffix = " · " + str(_hero_info(owner_id).get("name", HERO_NAMES.get(owner_id, owner_id)))
	if not bool(entry.get("compatible", true)):
		suffix += " · Otra clase"
	var kind: String = "selected" if instance_id == selected_id else ("secondary" if equipped else "quiet")
	var card: Button = _action_button("", _select_armory_item.bind(hero_id, slot_id, instance_id), kind)
	card.name = "ArmoryItem_" + instance_id.validate_node_name()
	card.custom_minimum_size = Vector2(0, 62)
	card.clip_contents = true
	card.tooltip_text = str(definition.get("description", ""))
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	card.add_child(margin)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	margin.add_child(row)
	var icon: Control = load("res://scripts/skill_icon.gd").new()
	icon.set("kind", _armory_icon_kind(definition, slot_id))
	icon.set("tint", MOSS_DARK if equipped else BRASS)
	icon.custom_minimum_size = Vector2(26, 26)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 0)
	row.add_child(stack)
	var title: Label = _label(_visible_item_name(definition), 13, INK)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(title)
	var meta: String = "R%d · %s%s" % [int(instance.get("rank", 1)), _affinity_name(str(definition.get("affinity", ""))), suffix]
	var meta_label: Label = _label(meta, 10, MUTED)
	meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(meta_label)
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


func _build_incompatible_item_inspector(hero_id: String, selected_id: String, selected_entry: Dictionary, selected_definition: Dictionary, current_id: String, equipped_locations: Dictionary) -> void:
	var hero_name: String = str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id)))
	_add_divider(_body)
	_body.add_child(_label("Pieza del escuadrón", 15, INK))
	_body.add_child(_paragraph("%s no puede usar esta pieza. Cambia de guardián para compararla." % hero_name, 12, MUTED))
	var location: Dictionary = equipped_locations.get(selected_id, {})
	if not location.is_empty():
		var owner_id: String = str(location.get("hero_id", ""))
		var owner_name: String = str(_hero_info(owner_id).get("name", HERO_NAMES.get(owner_id, owner_id)))
		_body.add_child(_paragraph("Ahora la lleva %s." % owner_name, 11, MUTED))
	if selected_id != current_id and bool(selected_definition.get("sellable", true)) and not _is_read_only():
		_body.add_child(_action_button("Vender · %d luz" % (int(selected_definition.get("sell_value", 0)) * int(selected_entry.get("rank", 1))), _confirm_sell_item.bind(selected_id, selected_definition), "quiet"))


func _build_gem_section(hero_id: String) -> void:
	_body.add_child(_label("Gemas", 17, INK))
	_body.add_child(_paragraph("Cada guardián tiene una ranura. Puedes cambiar o retirar la gema; siempre vuelve al inventario.", 12, MUTED))
	var expedition: Variant = _read("expedition")
	if not is_instance_valid(expedition) or not expedition.has_method("available_gems"):
		_body.add_child(_paragraph("No se pudo cargar el inventario de gemas.", 12, ERROR_INK))
		return
	var gems: Array = expedition.call("available_gems")
	var current_gem: Dictionary = expedition.call("socketed_gem", hero_id) if expedition.has_method("socketed_gem") else {}
	if current_gem.is_empty():
		_body.add_child(_paragraph("Ranura vacía para %s." % str(_hero_info(hero_id).get("name", HERO_NAMES.get(hero_id, hero_id))), 12, MUTED))
	else:
		var current_instance: Dictionary = current_gem.get("instance", {})
		var current_definition: Dictionary = current_gem.get("definition", {})
		_body.add_child(_paragraph("Engastada: %s · Rango %d · %s" % [str(current_definition.get("name", "Gema")), int(current_instance.get("rank", 1)), _item_effect_text(current_gem.get("effect", {}))], 12, MOSS_DARK))
		var unsocket_key: String = "refuge_gem_unsocket_transaction_%s_%s" % [hero_id, str(current_instance.get("instance_id", "")).sha256_text()]
		var unsocket_transaction_id: String = str(_app.get_meta(unsocket_key, ""))
		if unsocket_transaction_id.is_empty():
			unsocket_transaction_id = _new_inventory_transaction_id("gem-unsocket")
			_app.set_meta(unsocket_key, unsocket_transaction_id)
		var remove_button: Button = _action_button("Retirar y conservar gema", _confirm_gem_unsocket.bind(hero_id, unsocket_transaction_id), "quiet")
		remove_button.disabled = _is_read_only()
		_body.add_child(remove_button)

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
		var status: String = "· Engastada en %s" % str(_hero_info(socketed_hero).get("name", HERO_NAMES.get(socketed_hero, socketed_hero))) if not socketed_hero.is_empty() else "· En inventario"
		var button: Button = _action_button("%s · Rango %d %s\n%s" % [str(definition.get("name", "Gema")), int(instance.get("rank", 1)), status, _item_effect_text(entry.get("effect", {}))], _select_gem_candidate.bind(hero_id, gem_id), "selected" if gem_id == selected_id else "quiet")
		button.custom_minimum_size.y = 60
		button.disabled = _is_read_only() or not socketed_hero.is_empty()
		button.tooltip_text = str(definition.get("description", ""))
		_body.add_child(button)
	if not selected_available and not selected_id.is_empty():
		_app.set_meta(selected_key, "")
		selected_id = ""
	if selected_id.is_empty() and gems.is_empty():
		_body.add_child(_paragraph("Aún no tienes gemas. El primer resultado de defensa entrega tres gemas de Filo para probar el engaste y la fusión.", 12, MUTED))
	elif selected_available:
		var preview: Dictionary = expedition.call("preview_gem_socket", hero_id, selected_id)
		if bool(preview.get("accepted", false)):
			var preview_gem: Dictionary = preview.get("gem", {})
			var preview_instance: Dictionary = preview_gem.get("instance", {})
			var preview_definition: Dictionary = preview_gem.get("definition", {})
			_body.add_child(_paragraph("Vista previa: %s · Rango %d · %s" % [str(preview_definition.get("name", "Gema")), int(preview_instance.get("rank", 1)), _item_effect_text(preview_gem.get("effect", {}))], 12, MOSS_DARK))
			if not current_gem.is_empty():
				_body.add_child(_paragraph("La gema actual volverá al inventario al confirmar.", 11, MUTED))
			var socket_tx_key: String = "refuge_gem_socket_transaction_%s_%s" % [hero_id, selected_id.sha256_text()]
			var socket_transaction_id: String = str(_app.get_meta(socket_tx_key, ""))
			if socket_transaction_id.is_empty():
				socket_transaction_id = _new_inventory_transaction_id("gem-socket")
				_app.set_meta(socket_tx_key, socket_transaction_id)
			var socket_button: Button = _action_button("Confirmar engaste", _confirm_gem_socket.bind(hero_id, selected_id, socket_transaction_id), "primary")
			socket_button.disabled = _is_read_only()
			_body.add_child(socket_button)
		else:
			_body.add_child(_paragraph("No se puede engastar esta gema en este momento.", 11, ERROR_INK))

	_add_divider(_body)
	_build_gem_fusion_section(expedition, gems)


func _build_gem_fusion_section(expedition: Variant, gems: Array) -> void:
	_body.add_child(_label("Fusionar gemas", 15, INK))
	_body.add_child(_paragraph("Elige tres gemas de la misma familia y rango. Se consumen al confirmar; el resultado y el costo aparecen antes.", 11, MUTED))
	var selected_value: Variant = _app.get_meta("refuge_fusion_gem_ids", [])
	var selected_ids: Array = selected_value.duplicate() if selected_value is Array else []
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
		var action: String = "Elegida · %d/3" % selected_ids.size() if picked else "Elegir para fusionar · %d/3" % selected_ids.size()
		var status: String = "· Engastada" if not socketed_hero.is_empty() else ""
		var gem_button: Button = _action_button("%s · Rango %d %s\n%s" % [str(definition.get("name", "Gema")), int(instance.get("rank", 1)), status, action], _toggle_fusion_gem.bind(gem_id), "selected" if picked else "quiet")
		gem_button.custom_minimum_size.y = 58
		gem_button.disabled = _is_read_only() or not socketed_hero.is_empty() or (selected_ids.size() >= 3 and not picked)
		_body.add_child(gem_button)
	if selected_ids.size() < 3:
		_body.add_child(_paragraph("Seleccionadas: %d/3." % selected_ids.size(), 11, MUTED))
		return
	var transaction_key: String = "refuge_fusion_transaction_id"
	var transaction_id: String = str(_app.get_meta(transaction_key, ""))
	if transaction_id.is_empty():
		transaction_id = _new_inventory_transaction_id("gem-fusion")
		_app.set_meta(transaction_key, transaction_id)
	var preview: Dictionary = expedition.call("preview_gem_fusion", selected_ids, transaction_id)
	if not bool(preview.get("accepted", false)):
		_body.add_child(_paragraph("La selección no se puede fusionar. Elige tres gemas idénticas sin engastar.", 11, ERROR_INK))
		return
	var materials: Array = preview.get("materials", [])
	var result_gem: Dictionary = preview.get("resulting_gem", {})
	var result_instance: Dictionary = result_gem.get("instance", {})
	var result_definition: Dictionary = result_gem.get("definition", {})
	_body.add_child(_paragraph("Vista previa: %d gemas rango %d se convierten en %s rango %d. Costo: %d luz · Saldo: %d." % [materials.size(), int(materials[0].get("rank", 1)), str(result_definition.get("name", "Gema")), int(result_instance.get("rank", 1)), int(preview.get("cost_light", 0)), int(preview.get("total_light", 0))], 12, MOSS_DARK if bool(preview.get("can_afford", false)) else ERROR_INK))
	var fuse_button: Button = _action_button("Confirmar fusión", _confirm_gem_fusion.bind(selected_ids.duplicate(), transaction_id), "primary")
	fuse_button.disabled = _is_read_only() or not bool(preview.get("ready_to_confirm", false))
	_body.add_child(fuse_button)


func _build_forge_section(expedition: Variant, instance_id: String, instance: Dictionary, definition: Dictionary) -> void:
	_body.add_child(_label("Forja", 17, INK))
	_body.add_child(_paragraph("Mejorar aumenta un efecto hasta +3. Reforjar reemplaza un atributo secundario por una de dos opciones visibles.", 12, MUTED))
	var upgrade_preview: Dictionary = expedition.call("preview_item_upgrade", instance_id)
	if bool(upgrade_preview.get("accepted", false)):
		var current_level: int = int(upgrade_preview.get("current_level", 0))
		var next_level: int = int(upgrade_preview.get("next_level", current_level))
		_body.add_child(_paragraph("Mejorar %s · +%d a +%d\nAhora: %s\nDespués: %s\nCosto: %d luz · Saldo: %d" % [str(definition.get("name", "Pieza")), current_level, next_level, _item_effect_text(upgrade_preview.get("current_effect", {})), _item_effect_text(upgrade_preview.get("resulting_effect", {})), int(upgrade_preview.get("cost_light", 0)), int(upgrade_preview.get("total_light", _light_total()))], 12, MOSS_DARK if bool(upgrade_preview.get("can_afford", false)) else ERROR_INK))
		var upgrade_tx_key: String = "refuge_upgrade_transaction_%s_%d" % [instance_id.sha256_text(), next_level]
		var upgrade_transaction_id: String = str(_app.get_meta(upgrade_tx_key, ""))
		if upgrade_transaction_id.is_empty():
			upgrade_transaction_id = _new_inventory_transaction_id("item-upgrade")
			_app.set_meta(upgrade_tx_key, upgrade_transaction_id)
		var upgrade_button: Button = _action_button("Confirmar mejora · %d luz" % int(upgrade_preview.get("cost_light", 0)), _confirm_item_upgrade.bind(instance_id, next_level, upgrade_transaction_id), "primary")
		upgrade_button.disabled = _is_read_only() or not bool(upgrade_preview.get("ready_to_confirm", false))
		_body.add_child(upgrade_button)
	else:
		_body.add_child(_paragraph(_forge_reason_text(str(upgrade_preview.get("reason", "")), str(expedition.get("last_error"))), 11, MUTED))
	var affixes: Variant = instance.get("affixes", [])
	if not affixes is Array or affixes.is_empty():
		_body.add_child(_paragraph("Esta pieza no tiene atributos secundarios para reforjar.", 11, MUTED))
		return
	for affix_index: int in range(affixes.size()):
		var reforge_key: String = "refuge_reforge_option_%s_%d" % [instance_id.sha256_text(), affix_index]
		var option_id: String = str(_app.get_meta(reforge_key, ""))
		var preview: Dictionary = expedition.call("preview_item_reforge", instance_id, affix_index, option_id)
		if not bool(preview.get("accepted", false)):
			_body.add_child(_paragraph(_forge_reason_text(str(preview.get("reason", "")), str(expedition.get("last_error"))), 11, MUTED))
			continue
		var current_affix: Dictionary = preview.get("current_affix", {})
		_body.add_child(_label("Reforjar · %s" % str(current_affix.get("label", "Atributo %d" % (affix_index + 1))), 13, INK))
		_body.add_child(_paragraph("Actual: %s" % _item_effect_text(current_affix.get("effect", {})), 11, MUTED))
		for option_value: Variant in preview.get("options", []):
			if not option_value is Dictionary:
				continue
			var option: Dictionary = option_value
			var option_key: String = str(option.get("id", ""))
			var option_button: Button = _action_button("%s\n%s" % [str(option.get("label", "Opción")), str(option.get("description", ""))], _select_reforge_option.bind(instance_id, affix_index, option_key), "selected" if option_key == option_id else "quiet")
			option_button.custom_minimum_size.y = 58
			option_button.disabled = _is_read_only()
			_body.add_child(option_button)
		if not option_id.is_empty() and not preview.get("selected_option", {}).is_empty():
			var chosen_option: Dictionary = preview.get("selected_option", {})
			_body.add_child(_paragraph("Vista previa: %s · %s\nCosto: %d luz · Saldo: %d" % [str(chosen_option.get("label", "Opción")), _item_effect_text(chosen_option.get("effect", {})), int(preview.get("cost_light", 0)), int(preview.get("total_light", _light_total()))], 12, MOSS_DARK if bool(preview.get("can_afford", false)) else ERROR_INK))
			var reforge_tx_key: String = "refuge_reforge_transaction_%s_%d" % [instance_id.sha256_text(), affix_index]
			var reforge_transaction_id: String = str(_app.get_meta(reforge_tx_key, ""))
			if reforge_transaction_id.is_empty():
				reforge_transaction_id = _new_inventory_transaction_id("item-reforge")
				_app.set_meta(reforge_tx_key, reforge_transaction_id)
			var reforge_button: Button = _action_button("Confirmar reforja · %d luz" % int(preview.get("cost_light", 0)), _confirm_item_reforge.bind(instance_id, affix_index, option_id, reforge_transaction_id), "primary")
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
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var label: Label = _label("Guardián", 14, MUTED)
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
	_settings_menu = PopupMenu.new()
	_settings_menu.add_check_item("Sonido", 0)
	_settings_menu.add_check_item("Reducir movimiento", 1)
	_settings_menu.add_separator()
	_settings_menu.add_item("Cómo jugar", 2)
	_settings_menu.id_pressed.connect(_on_settings_menu_action)
	_root.add_child(_settings_menu)
	var settings: Button = _action_button("Ajustes", Callable(), "quiet")
	settings.pressed.connect(func() -> void:
		_settings_menu.set_item_checked(0, not bool(_read("muted", false)))
		_settings_menu.set_item_checked(1, bool(_read("reduced_motion", false)))
		var rect: Rect2 = settings.get_global_rect()
		_settings_menu.popup(Rect2i(Vector2i(rect.position), Vector2i(maxi(180, roundi(rect.size.x)), 1)))
	)
	_body.add_child(settings)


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
		return "Arma conservada"
	return str(definition.get("name", "Pieza de equipo"))


func _affinity_name(affinity: String) -> String:
	match affinity:
		"senda": return "Senda"
		"raiz": return "Raíz"
		"amparo": return "Amparo"
		_: return "Sin afinidad"


func _rarity_name(rarity: String) -> String:
	match rarity:
		"common": return "Común"
		"uncommon": return "Poco común"
		"rare": return "Rara"
		"epic": return "Épica"
		"legacy": return "Conservada"
		_: return "Pieza"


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
		return "Conserva fuerza ×%0.2f y ritmo ×%0.2f" % [float(value.get("damage_multiplier", 1.0)), 1.0 / maxf(float(value.get("interval_multiplier", 1.0)), 0.01)]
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
		"damage": return "Ataque básico: %s daño" % amount
		"range": return "Alcance básico: %s" % amount
		"splash_radius": return "Radio de impacto: %s" % amount
		"pierce_targets": return "Atraviesa %s objetivo(s) adicional(es)" % amount
		"radius": return "Radio del poder: %s" % amount
		"duration": return "Duración del poder: %s s" % amount
		"barrier": return "Barrera del árbol: %s" % amount
		"interrupt_windup": return "Puede interrumpir una preparación enemiga"
		_: return "Efecto: %s" % stat.replace("_", " ")


func _affinity_summary(state: Dictionary) -> String:
	var counts: Dictionary = state.get("counts", {})
	var tiers: Dictionary = state.get("tiers", {})
	var labels: Array[String] = []
	for affinity: String in ["senda", "raiz", "amparo"]:
		var active_tiers: Array = tiers.get(affinity, [])
		var tier_note: String = " · efectos 2/4 activos" if 4 in active_tiers else (" · efecto activo" if 2 in active_tiers else "")
		labels.append("%s %d piezas%s" % [_affinity_name(affinity), int(counts.get(affinity, 0)), tier_note])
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
	_refresh_hub("Engastaste %s · Rango %d." % [str(definition.get("name", "la gema")), int(gem.get("instance", {}).get("rank", 1))])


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
	_refresh_hub("Retiraste %s · Rango %d. La gema vuelve al inventario." % [str(gem.get("definition", {}).get("name", "la gema")), int(gem.get("instance", {}).get("rank", 1))])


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
	_refresh_hub("Fusión completada: %s · Rango %d. Saldo: %d luz." % [str(result_definition.get("name", "Gema")), int(result_instance.get("rank", 1)), int(response.get("total_light", _light_total()))])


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
	_refresh_hub("Pieza mejorada a +%d. Saldo: %d luz." % [next_level, int(response.get("total_light", _light_total()))])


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
	_refresh_hub("Atributo reforjado: %s. Saldo: %d luz." % [str(response.get("selected_option", {}).get("label", "opción elegida")), int(response.get("total_light", _light_total()))])


func _confirm_sell_item(instance_id: String, definition: Dictionary) -> void:
	if _is_read_only() or instance_id.is_empty() or not bool(definition.get("sellable", true)):
		return
	var instance: Dictionary = _read("expedition").call("item_instance", instance_id)
	var amount: int = int(definition.get("sell_value", 0)) * int(instance.get("rank", 1))
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Vender pieza"
	dialog.dialog_text = "¿Vender %s por %d luz? La venta no se puede deshacer." % [_visible_item_name(definition), amount]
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
