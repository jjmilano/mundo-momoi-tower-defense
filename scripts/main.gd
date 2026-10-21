extends Control
## UI, navegación y coordinación. Las reglas del combate viven en battle.gd.

const ProfileStore = preload("res://scripts/profile_store.gd")
const INK: Color = Color("303b2f")
const MUTED: Color = Color("737b68")
const MINT: Color = Color("41694e")
const GOLD: Color = Color("8c6833")
const PANEL: Color = Color("f4efdf")
const BORDER: Color = Color("c8cbb6")
var unit_info: Dictionary = {}

var profile: RefCounted
var selected_team: Array = []
var battle: Variant = null
var run_id: String = ""
var run_seed: int = 42
var screen: String = "hub"
var paused: bool = false
var speed: float = 1.0
var processed_runs: Dictionary = {}
var shell: VBoxContainer
var content: VBoxContainer
var balance_label: Label
var notice_label: Label
var wave_label: Label
var timer_label: Label
var enemy_label: Label
var ring_bars: Array[ProgressBar] = []
var core_bar: ProgressBar
var skill_buttons: Array[Button] = []
var sector_buttons: Array[Button] = []
var pause_button: Button
var last_status: Dictionary = {}
var last_result: Dictionary = {}
var audio: Variant = null
var hub_world: Variant = null
var muted: bool = false
var reduced_motion: bool = false
var sound_button: Button
var motion_button: Button
var objective_label: Label
var wave_meter: ProgressBar
var skill_meters: Array[ProgressBar] = []
var formation: Dictionary = {"archer": 0, "mage": 2, "sentinel": 1}
var transition_tween: Tween
var talents: Dictionary = {"archer": "precision", "mage": "roots", "sentinel": "shield"}
const TALENT_OPTIONS: Dictionary = {
	"archer": [["precision", "Precisión"], ["volley", "Descarga"]],
	"mage": [["roots", "Raíces persistentes"], ["burst", "Estallido intenso"]],
	"sentinel": [["shield", "Amparo firme"], ["repair", "Savia restauradora"]]
}

func _ready() -> void:
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	unit_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	profile = ProfileStore.new("user://preview_lab_profile.json" if capture else "user://lab_profile.json")
	if capture:
		profile.data = profile.default_profile()
	selected_team = profile.data["team"].duplicate()
	profile.data["unlocked"] = ["archer", "mage", "sentinel"]
	profile.data["upgrades"] = 0
	if selected_team.size() != 2:
		selected_team = ["archer", "mage"]
	formation.merge(profile.data.get("formation", {}), true)
	talents.merge(profile.data.get("talents", {}), true)
	get_window().title = "Mundo Momoi — Laboratorio de combate"
	RenderingServer.set_default_clear_color(Color("e8e2d2"))
	audio = load("res://scripts/game_audio.gd").new()
	add_child(audio)
	if capture:
		muted = true
		audio.set_muted(true)
	_build_theme()
	_build_shell()
	show_hub()
	if not profile.last_error.is_empty():
		set_notice(profile.last_error)
	if capture:
		_capture_previews()

func _build_theme() -> void:
	var skin: Theme = Theme.new()
	var body_font: SystemFont = SystemFont.new()
	body_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans"])
	skin.default_font = body_font
	skin.default_font_size = 16
	skin.set_color("font_color", "Label", INK)
	skin.set_color("font_color", "Button", INK)
	skin.set_color("font_hover_color", "Button", MINT)
	skin.set_color("font_disabled_color", "Button", Color("9b9d8d"))
	skin.set_constant("h_separation", "HBoxContainer", 18)
	skin.set_constant("separation", "VBoxContainer", 14)
	skin.set_stylebox("normal", "Button", _box(Color("e5e6d5"), BORDER, 7, 12))
	skin.set_stylebox("hover", "Button", _box(Color("d7dfc5"), MINT, 7, 12))
	skin.set_stylebox("pressed", "Button", _box(Color("c4d3b4"), MINT, 7, 12))
	skin.set_stylebox("disabled", "Button", _box(Color("ece8dc"), Color("d3d4c2"), 7, 12))
	skin.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), MINT, 10, 0))
	skin.set_stylebox("background", "ProgressBar", _box(Color("d8dac9"), Color.TRANSPARENT, 4, 0))
	skin.set_stylebox("fill", "ProgressBar", _box(MINT, Color.TRANSPARENT, 4, 0))
	theme = skin

func _box(color: Color, border: Color, radius: int = 14, padding: int = 22) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func _build_shell() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 18)
	margin.add_child(shell)
	var header: HBoxContainer = HBoxContainer.new()
	shell.add_child(header)
	var brand: VBoxContainer = VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 3)
	header.add_child(brand)
	var logo: Label = _label("Mundo Momoi", 29, INK)
	var display_font: SystemFont = SystemFont.new()
	display_font.font_names = PackedStringArray(["Georgia", "serif"])
	logo.add_theme_font_override("font", display_font)
	if ResourceLoader.exists("res://assets/fonts/PixelifySans.ttf"):
		logo.add_theme_font_override("font", load("res://assets/fonts/PixelifySans.ttf"))
	brand.add_child(logo)
	brand.add_child(_label("EL CORAZÓN DEL BOSQUE", 11, MUTED))
	sound_button = _button("Sonido: no" if muted else "Sonido: sí", _toggle_sound)
	sound_button.add_theme_font_size_override("font_size", 12)
	header.add_child(sound_button)
	motion_button = _button("Movimiento: suave", _toggle_motion)
	motion_button.add_theme_font_size_override("font_size", 12)
	header.add_child(motion_button)
	var wallet: PanelContainer = PanelContainer.new()
	wallet.add_theme_stylebox_override("panel", _box(Color("e7d8ac"), Color("b4a473"), 7, 14))
	header.add_child(wallet)
	balance_label = _label("", 19, GOLD)
	wallet.add_child(balance_label)
	content = VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(content)
	notice_label = _label("", 13, MUTED)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_label.custom_minimum_size.y = 32
	shell.add_child(notice_label)
	_refresh_wallet()

func _label(text: String, font_size: int = 16, color: Color = INK) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size >= 24 and ResourceLoader.exists("res://assets/fonts/PixelifySans.ttf"):
		label.add_theme_font_override("font", load("res://assets/fonts/PixelifySans.ttf"))
	return label

func _paragraph(text: String, font_size: int = 15, color: Color = MUTED) -> Label:
	var label: Label = _label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(text: String, callback: Callable, primary: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func() -> void:
		if is_instance_valid(audio):
			audio.play_cue("ui"))
	if primary:
		button.add_theme_color_override("font_color", Color("f8f0da"))
		button.add_theme_color_override("font_hover_color", Color("fff4d7"))
		button.add_theme_stylebox_override("normal", _box(MINT, MINT, 10, 14))
		button.add_theme_stylebox_override("hover", _box(Color("527d58"), MINT, 10, 14))
	button.pressed.connect(callback)
	return button

func _panel(parent: Node, width: float = 0.0) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if width == 0 else Control.SIZE_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = width
	parent.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	return box

func _spacer(parent: Node) -> void:
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spacer)

func _clear_screen() -> void:
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	battle = null
	hub_world = null
	skill_buttons.clear()
	ring_bars.clear()
	sector_buttons.clear()
	skill_meters.clear()

func _refresh_wallet() -> void:
	balance_label.text = "LABORATORIO ABIERTO"

func set_notice(message: String) -> void:
	notice_label.text = message

func show_hub(message: String = "") -> void:
	_clear_screen()
	screen = "hub"
	paused = false
	var title: HBoxContainer = HBoxContainer.new()
	content.add_child(title)
	var heading: VBoxContainer = VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(heading)
	heading.add_child(_label("El claro del guardián", 32))
	heading.add_child(_label("Prueba combinaciones, protege el ritual y encuentra tu forma de defender.", 16, MUTED))
	title.add_child(_button("Cómo jugar", _show_help))
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var tree_box: VBoxContainer = _panel(body)
	tree_box.add_child(_label("EL SANTUARIO    /    CUATRO FRENTES, UN CORAZÓN", 12, MINT))
	var garden: Control = Control.new()
	garden.clip_contents = true
	garden.custom_minimum_size = Vector2(460, 330)
	garden.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree_box.add_child(garden)
	hub_world = load("res://scripts/battle.gd").new()
	garden.add_child(hub_world)
	hub_world.setup({"team": selected_team.duplicate(), "seed": 44, "talents": talents.duplicate(), "defender_sectors": _formation_array()})
	hub_world.set_process(false)
	hub_world.set_reduced_motion(reduced_motion)
	hub_world.visual.preview_mode = true
	hub_world.set_process_unhandled_input(false)
	garden.resized.connect(_resize_hub.bind(garden))
	_resize_hub.call_deferred(garden)
	var stats: HBoxContainer = HBoxContainer.new()
	tree_box.add_child(stats)
	for pair: Array in [["UN ANILLO · CUATRO SECTORES", "Cada frente resiste por separado"], ["RITUAL DE 3 MINUTOS", "Sobrevive hasta completar el ritual"]]:
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 5)
		stats.add_child(col)
		col.add_child(_label(str(pair[0]), 14, INK))
		col.add_child(_label(str(pair[1]), 12, MUTED))
	var roster: VBoxContainer = _panel(body, 390)
	roster.add_child(_label("ELIGE A TUS GUARDIANES", 12, MINT))
	roster.add_child(_paragraph("Elige 2 de los 3 guardianes y un talento para cada uno. Todo está disponible: compara builds sin compras ni niveles.", 14))
	roster.add_child(_label("%d / 2 GUARDIANES   ·   4 PODERES" % selected_team.size(), 14, GOLD))
	var roster_scroll: ScrollContainer = ScrollContainer.new()
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roster.add_child(roster_scroll)
	var roster_cards: VBoxContainer = VBoxContainer.new()
	roster_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.add_child(roster_cards)
	for unit_id: String in ["archer", "mage", "sentinel"]:
		var info: Dictionary = unit_info[unit_id]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("e8e9d7") if unit_id in selected_team else PANEL, MINT if unit_id in selected_team else BORDER, 7, 12))
		roster_cards.add_child(card)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 6)
		card.add_child(stack)
		stack.add_child(_label(str(info["name"]), 19, INK))
		stack.add_child(_paragraph(str(info["description"]), 13))
		var hero_skills: Array = info.get("skills", [])
		for hero_skill: Dictionary in hero_skills:
			stack.add_child(_paragraph("%s · %s" % [str(hero_skill.get("name", "Poder")), str(hero_skill.get("description", ""))], 12))
		var placement: HBoxContainer = HBoxContainer.new()
		placement.add_theme_constant_override("separation", 10)
		stack.add_child(placement)
		placement.add_child(_label("Posición fija", 12, MUTED))
		var position_select: OptionButton = OptionButton.new()
		position_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for direction: String in ["Norte", "Este", "Sur", "Oeste"]:
			position_select.add_item(direction)
		position_select.select(int(formation.get(unit_id, 0)))
		position_select.item_selected.connect(_set_formation.bind(unit_id))
		placement.add_child(position_select)
		var talent_select: OptionButton = OptionButton.new()
		talent_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var options: Array = TALENT_OPTIONS[unit_id]
		var hero_talents: Array = info.get("talents", [])
		for option_index: int in range(options.size()):
			var talent_name: String = str(hero_talents[option_index].get("name", options[option_index][1])) if option_index < hero_talents.size() else str(options[option_index][1])
			talent_select.add_item("Talento: " + talent_name)
		var chosen_talent: int = 0
		for option_index: int in range(options.size()):
			if str(options[option_index][0]) == str(talents.get(unit_id, options[0][0])):
				talent_select.select(option_index)
				chosen_talent = option_index
		talent_select.item_selected.connect(_set_talent.bind(unit_id))
		stack.add_child(talent_select)
		if chosen_talent < hero_talents.size():
			stack.add_child(_paragraph(str(hero_talents[chosen_talent].get("description", "")), 12, MINT))
		var chosen: bool = unit_id in selected_team
		stack.add_child(_button("En el equipo · quitar" if chosen else "Agregar al equipo", _toggle_unit.bind(unit_id)))
	var start: Button = _button("COMENZAR INCURSIÓN  >", start_run, true)
	start.disabled = selected_team.size() != 2
	roster.add_child(start)
	_refresh_wallet()
	set_notice(message if not message.is_empty() else "Laboratorio: ataque automático, dos poderes por guardián y recargas por tiempo. Tu progreso anterior se conserva aparte. · Arte y nombres provisionales.")
	_reveal_screen()

func _resize_hub(stage: Control) -> void:
	if not is_instance_valid(hub_world):
		return
	var ratio: float = minf(stage.size.x / 850.0, stage.size.y / 590.0)
	hub_world.scale = Vector2.ONE * ratio
	hub_world.position = stage.size * 0.5 - Vector2(450, 350) * ratio

func _reveal_screen() -> void:
	if transition_tween != null and transition_tween.is_running():
		transition_tween.kill()
	if reduced_motion:
		content.modulate = Color.WHITE
		return
	content.modulate.a = 0.0
	transition_tween = create_tween()
	transition_tween.tween_property(content, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

func _formation_array() -> Array:
	var values: Array = []
	for unit_id: Variant in selected_team:
		values.append(int(formation.get(str(unit_id), 0)))
	return values

func _set_formation(sector: int, unit_id: String) -> void:
	formation[unit_id] = sector
	show_hub("%s defenderá desde el %s y priorizará las amenazas de ese sector." % [unit_info[unit_id]["name"], ["norte", "este", "sur", "oeste"][sector]])

func _set_talent(index: int, unit_id: String) -> void:
	talents[unit_id] = str(TALENT_OPTIONS[unit_id][index][0])
	var hero_talents: Array = unit_info[unit_id].get("talents", [])
	var talent_name: String = str(hero_talents[index].get("name", TALENT_OPTIONS[unit_id][index][1])) if index < hero_talents.size() else str(TALENT_OPTIONS[unit_id][index][1])
	show_hub("Talento elegido: %s. Compara su efecto en la próxima incursión." % talent_name)

func _toggle_sound() -> void:
	muted = not muted
	audio.set_muted(muted)
	sound_button.text = "Sonido: no" if muted else "Sonido: sí"

func _toggle_motion() -> void:
	if transition_tween != null and transition_tween.is_running():
		transition_tween.kill()
	reduced_motion = not reduced_motion
	motion_button.text = "Movimiento: mínimo" if reduced_motion else "Movimiento: suave"
	for world: Variant in [battle, hub_world]:
		if is_instance_valid(world):
			world.set_reduced_motion(reduced_motion)
	content.modulate = Color.WHITE

func _on_game_feedback(kind: String, _point: Vector2, _amount: float, _tint: Color) -> void:
	var cue: String = "hit" if kind == "wall_hit" else kind
	if kind == "heal":
		cue = "magic"
	audio.play_cue(cue)
	if kind == "ring":
		set_notice("Una muralla cayó. El cristal queda expuesto en ese sector: concentra allí tus defensas.")
	elif kind == "wave":
		set_notice("Nueva oleada: observa las entradas y reserva los poderes para los grupos más peligrosos.")

func _toggle_unit(unit_id: String) -> void:
	var next_team: Array = selected_team.duplicate()
	if unit_id in next_team:
		next_team.erase(unit_id)
	else:
		next_team.append(unit_id)
	if next_team.size() > 2:
		set_notice("Elige dos guardianes: quita uno para probar otra pareja.")
		return
	selected_team = next_team
	show_hub()

func start_run() -> void:
	if selected_team.size() != 2:
		set_notice(profile.last_error if not profile.last_error.is_empty() else "Elige un equipo válido para comenzar.")
		return
	profile.data["team"] = selected_team.duplicate()
	profile.data["formation"] = formation.duplicate()
	profile.data["talents"] = talents.duplicate()
	if not profile.save_profile():
		set_notice("Puedes jugar; no se pudo guardar la selección de laboratorio.")
	_clear_screen()
	screen = "battle"
	paused = false
	speed = 1.0
	run_id = "%d-%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec(), randi()]
	run_seed = 7 if "--capture" in OS.get_cmdline_user_args() else 42
	var bar: HBoxContainer = HBoxContainer.new()
	content.add_child(bar)
	wave_label = _label("RITUAL · FASE 1 / 3", 26)
	wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(wave_label)
	timer_label = _label("00:00", 20, MUTED)
	bar.add_child(timer_label)
	bar.add_child(_button("Velocidad ×1 / ×2", _toggle_speed))
	pause_button = _button("Pausar [espacio]", _toggle_pause)
	bar.add_child(pause_button)
	bar.add_child(_button("Salir al hub", _ask_abandon))
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var arena_panel: PanelContainer = PanelContainer.new()
	arena_panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 14, 0))
	arena_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(arena_panel)
	var stage: Control = Control.new()
	stage.custom_minimum_size = Vector2(700, 500)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena_panel.add_child(stage)
	battle = load("res://scripts/battle.gd").new()
	stage.add_child(battle)
	stage.resized.connect(_resize_battle.bind(stage))
	battle.connect("status_changed", _on_status)
	battle.connect("battle_finished", _on_result)
	battle.connect("feedback", _on_game_feedback)
	var side: VBoxContainer = _panel(body, 330)
	side.get_parent().add_theme_stylebox_override("panel", _box(PANEL, BORDER, 14, 6))
	side.add_theme_constant_override("separation", 2)
	enemy_label = _label("0 amenazas activas", 13, MUTED)
	side.add_child(enemy_label)
	objective_label = _paragraph("Defiende el cristal", 12, MUTED)
	side.add_child(objective_label)
	wave_meter = _meter(side)
	for ring_name: String in ["Muralla norte", "Muralla este", "Muralla sur", "Muralla oeste"]:
		var health_row: HBoxContainer = HBoxContainer.new()
		health_row.add_theme_constant_override("separation", 8)
		side.add_child(health_row)
		var health_name: Label = _label(ring_name, 12, MUTED)
		health_name.custom_minimum_size.x = 100
		health_row.add_child(health_name)
		var meter: ProgressBar = _meter(health_row)
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ring_bars.append(meter)
	side.add_child(_label("ÁRBOL / CRISTAL", 12, GOLD))
	core_bar = _meter(side)
	core_bar.add_theme_stylebox_override("fill", _box(GOLD, Color.TRANSPARENT, 4, 0))
	side.add_child(_label("SECTOR DE TUS PODERES", 12, MUTED))
	var sectors: GridContainer = GridContainer.new()
	sectors.columns = 2
	sectors.add_theme_constant_override("h_separation", 8)
	sectors.add_theme_constant_override("v_separation", 4)
	side.add_child(sectors)
	for i: int in range(4):
		var sector: Button = _button(["Norte", "Este", "Sur", "Oeste"][i], _select_sector.bind(i))
		sector.custom_minimum_size.y = 28
		sector.add_theme_font_size_override("font_size", 12)
		sector.add_theme_stylebox_override("normal", _box(Color("e5e6d5"), BORDER, 7, 5))
		sector.add_theme_stylebox_override("hover", _box(Color("d7dfc5"), MINT, 7, 5))
		sector.add_theme_stylebox_override("pressed", _box(Color("c4d3b4"), MINT, 7, 5))
		sector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sectors.add_child(sector)
		sector_buttons.append(sector)
	for slot: int in range(selected_team.size()):
		var unit_id: String = str(selected_team[slot])
		for ability: int in range(2):
			var flat_index: int = slot * 2 + ability
			var skill: Button = _button("", activate_skill.bind(flat_index))
			skill.custom_minimum_size.y = 30
			skill.add_theme_font_size_override("font_size", 12)
			for state: String in ["normal", "hover", "pressed", "disabled"]:
				skill.add_theme_stylebox_override(state, _box(Color("e5e6d5") if state != "disabled" else Color("ece8dc"), BORDER, 7, 5))
			side.add_child(skill)
			skill_buttons.append(skill)
			var skill_meter: ProgressBar = _meter(side)
			skill_meter.custom_minimum_size.y = 4
			skill_meter.add_theme_stylebox_override("fill", _box(Color(str(unit_info[unit_id]["color"])).darkened(0.3), Color.TRANSPARENT, 2, 0))
			skill_meters.append(skill_meter)
	_spacer(side)
	battle.setup({"team": selected_team.duplicate(), "seed": run_seed, "talents": talents.duplicate(), "defender_sectors": _formation_array()})
	battle.set_reduced_motion(reduced_motion)
	battle.start_battle()
	_resize_battle.call_deferred(stage)
	set_notice("1–4: poderes · Flechas o clic: sector · Espacio: pausa. Ataques automáticos; resiste hasta completar el ritual.")
	_reveal_screen()

func _meter(parent: Node) -> ProgressBar:
	var meter: ProgressBar = ProgressBar.new()
	meter.custom_minimum_size.y = 8
	meter.max_value = 1.0
	meter.value = 1.0
	meter.show_percentage = false
	parent.add_child(meter)
	return meter

func _resize_battle(stage: Control) -> void:
	if not is_instance_valid(battle):
		return
	var ratio: float = minf(stage.size.x / 900.0, stage.size.y / 690.0)
	battle.scale = Vector2.ONE * ratio
	battle.position = (stage.size - Vector2(900, 690) * ratio) * 0.5

func _on_status(status: Dictionary) -> void:
	if screen != "battle":
		return
	last_status = status
	wave_label.text = "RITUAL · FASE %d / %d" % [int(status.get("wave", 1)), int(status.get("wave_total", 3))]
	var elapsed: int = int(status.get("elapsed", 0.0))
	var remaining: int = ceili(float(status.get("ritual_remaining", maxf(0, 180 - elapsed))))
	timer_label.text = "%02d:%02d restantes  ·  ×%d" % [remaining / 60, remaining % 60, int(speed)]
	var enemy_count: int = int(status.get("enemies", 0))
	enemy_label.text = "1 amenaza activa" if enemy_count == 1 else "%d amenazas activas" % enemy_count
	var next_sector: int = int(status.get("next_sector", -1))
	var kind_names: Dictionary = {"sprout": "brote", "runner": "corredor", "brute": "bruto", "shaman": "chamán"}
	var next_kind: String = str(status.get("next_kind", ""))
	var next_entry: String = "Ritual en curso · protege el cristal"
	if next_sector >= 0 and next_sector < 4 and not next_kind.is_empty():
		next_entry = "En %.1f s: %s · %s" % [float(status.get("next_spawn", 0)), str(kind_names.get(next_kind, next_kind)), ["Norte", "Este", "Sur", "Oeste"][next_sector]]
	objective_label.text = "%s\n%s" % [str(status.get("wave_name", "")), next_entry]
	wave_meter.value = float(status.get("ritual_progress", 0))
	var rings: Array = status.get("rings", [1.0, 1.0, 1.0, 1.0])
	for i: int in range(mini(ring_bars.size(), rings.size())):
		ring_bars[i].value = float(rings[i])
	core_bar.value = float(status.get("core", 1.0))
	var cooldowns: Array = status.get("cooldowns", [])
	var maximums: Array = status.get("cooldown_max", [])
	var waiting: bool = bool(status.get("awaiting_choice", false))
	for i: int in range(skill_buttons.size()):
		var cd: float = float(cooldowns[i]) if i < cooldowns.size() else 0.0
		var unit_id: String = str(selected_team[i / 2])
		var skills: Array = unit_info[unit_id].get("skills", [])
		var definition: Dictionary = skills[i % 2] if i % 2 < skills.size() else {}
		var power_name: String = str(definition.get("name", "Poder %d" % (i % 2 + 1)))
		skill_buttons[i].text = "[%d] %s  ·  %s" % [i + 1, power_name, "LISTO" if cd <= 0 else "%.1f s" % cd]
		skill_buttons[i].tooltip_text = "%s · %s" % [str(unit_info[unit_id]["name"]), str(definition.get("description", "Actúa sobre el sector elegido."))]
		skill_buttons[i].disabled = paused or waiting or cd > 0.0
		skill_meters[i].value = 1.0 - cd / maxf(0.1, float(maximums[i])) if i < maximums.size() else 1.0
	var threats: Array = status.get("threats", [0, 0, 0, 0])
	for i: int in range(sector_buttons.size()):
		var selected: bool = i == int(status.get("sector", 0))
		sector_buttons[i].text = "%s  ·  %d" % [["Norte", "Este", "Sur", "Oeste"][i], int(threats[i])]
		sector_buttons[i].add_theme_stylebox_override("normal", _box(Color("cad8b8") if selected else Color("e5e6d5"), MINT if selected else BORDER, 7, 5))
		sector_buttons[i].tooltip_text = "%d amenazas en este sector. Los poderes ofensivos afectan al sector elegido." % int(threats[i])

func _select_sector(sector: int) -> void:
	if is_instance_valid(battle):
		battle.select_sector(sector)

func activate_skill(slot: int) -> bool:
	if paused or not is_instance_valid(battle):
		return false
	var activated: bool = battle.cast_ability(slot)
	if activated:
		set_notice("Poder activado. La recarga avanza automáticamente con el combate.")
	else:
		var status: Dictionary = battle.get_status()
		var cooldowns: Array = status.get("cooldowns", [])
		if slot >= 0 and slot < cooldowns.size() and float(cooldowns[slot]) > 0.0:
			set_notice("Ese poder está recargando: faltan %.1f segundos." % float(cooldowns[slot]))
		elif slot >= 0 and slot < selected_team.size() * 2 and bool(status.get("running", false)):
			var skills: Array = unit_info[str(selected_team[slot / 2])].get("skills", [])
			var kind: String = str(skills[slot % 2].get("kind", "")) if slot % 2 < skills.size() else ""
			if kind == "mend":
				set_notice("No hay daño reparable en esta muralla ni en el cristal. No gastaste la recarga; una muralla caída no puede repararse.")
			else:
				set_notice("No hay enemigos en el sector elegido. Cambia de frente; no gastaste la recarga.")
	return activated

func _toggle_pause() -> void:
	if not is_instance_valid(battle):
		return
	if bool(battle.get_status().get("awaiting_choice", false)):
		return
	paused = not paused
	battle.set_paused(paused)
	pause_button.text = "Reanudar [espacio]" if paused else "Pausar [espacio]"
	_on_status(battle.get_status())
	set_notice("EN PAUSA · El combate y las recargas están detenidos." if paused else "Defensa reanudada.")

func _toggle_speed() -> void:
	if is_instance_valid(battle):
		speed = 2.0 if speed == 1.0 else 1.0
		battle.set_time_scale(speed)
		_on_status(battle.get_status())

func _ask_abandon() -> void:
	if not is_instance_valid(battle):
		return
	var was_paused: bool = paused
	if not paused:
		_toggle_pause()
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Volver al árbol"
	dialog.dialog_text = "El ritual se interrumpirá. Podrás cambiar guardianes y talentos sin coste."
	dialog.ok_button_text = "Volver al hub"
	dialog.cancel_button_text = "Seguir defendiendo"
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		show_hub("Ritual interrumpido. Puedes preparar otra build.")
		dialog.queue_free())
	dialog.canceled.connect(func() -> void:
		if not was_paused and is_instance_valid(battle):
			_toggle_pause()
		dialog.queue_free())
	dialog.popup_centered()

func _on_result(result: Dictionary) -> void:
	if run_id in processed_runs or screen != "battle":
		return
	processed_runs[run_id] = true
	last_result = result.duplicate(true)
	var result_path: String = "user://preview_lab_last_result.json" if "--capture" in OS.get_cmdline_user_args() else "user://lab_last_result.json"
	var result_file: FileAccess = FileAccess.open(result_path, FileAccess.WRITE)
	var result_saved: bool = result_file != null
	if result_saved:
		result_file.store_string(JSON.stringify({"team": selected_team.duplicate(), "formation": formation.duplicate(), "talents": talents.duplicate(), "seed": run_seed, "result": result.duplicate(true)}, "\t"))
		result_file.flush()
		result_saved = result_file.get_error() == OK
		result_file.close()
	show_result(result, result_saved)

func show_result(result: Dictionary, recorded: bool) -> void:
	_clear_screen()
	screen = "result"
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(center)
	var card: VBoxContainer = _panel(center, 680)
	card.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var won: bool = bool(result.get("won", false))
	card.add_child(_label("INCURSIÓN COMPLETADA" if won else "EL ÁRBOL CAYÓ", 13, MINT if won else GOLD))
	card.add_child(_label("El bosque resiste." if won else "Una nueva build. Otro intento.", 32))
	card.add_child(_paragraph("Tus decisiones protegieron el cristal hasta completar el ritual." if won else "Revisa tu equipo y guarda los poderes para cuando se acumulen las amenazas.", 16))
	var elapsed: int = int(result.get("elapsed", 0.0))
	card.add_child(_label("%d enemigos vencidos    ·    %02d:%02d de defensa" % [int(result.get("kills", 0)), elapsed / 60, elapsed % 60], 18))
	card.add_child(_label("%d poderes usados   ·   %d bajas con poderes   ·   %d %% de cristal" % [int(result.get("abilities_used", 0)), int(result.get("skill_kills", 0)), int(float(result.get("core", 1.0)) * 100.0)], 15, MINT))
	var sector_damage: Array = result.get("damage_by_sector", [])
	if sector_damage.size() == 4:
		card.add_child(_paragraph("Daño recibido por frente · Norte %d · Este %d · Sur %d · Oeste %d" % [roundi(float(sector_damage[0])), roundi(float(sector_damage[1])), roundi(float(sector_damage[2])), roundi(float(sector_damage[3]))], 14, INK))
	if result.has("damage_prevented") or result.has("healing_real"):
		card.add_child(_paragraph("Daño evitado con Amparo: %d · Vida restaurada: %d" % [roundi(float(result.get("damage_prevented", 0))), roundi(float(result.get("healing_real", 0)))], 14, MINT))
	card.add_child(_label("Laboratorio · sin recompensas ni gasto persistente", 17, GOLD))
	card.add_child(_button("REINTENTAR CON ESTA BUILD", start_run, true))
	card.add_child(_button("VOLVER A MI ÁRBOL  >", show_hub, true))
	card.add_child(_paragraph("Prueba otro talento o pareja de guardianes. Cada poder debería cambiar una decisión durante la defensa. Arte, nombres y balance provisionales.", 13))
	_refresh_wallet()
	set_notice("Última prueba guardada en este equipo. Semilla fija: %d; puedes comparar builds." % run_seed if recorded else "Prueba terminada. No se pudo guardar el último resultado; puedes seguir jugando.")
	_reveal_screen()

func _show_help() -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = "Primera incursión · cómo jugar"
	dialog.dialog_text = "PREPARA\nElige exactamente 2 de los 3 guardianes y un talento para cada uno.\nAsigna su posición: priorizan ese frente, aunque pueden atacar a otros.\nTodos están disponibles: no hay presupuesto, compras ni niveles.\n\nDEFIENDE\nProtege el cristal durante 3 minutos mientras se completa el ritual.\nUn anillo tiene cuatro murallas independientes: norte, este, sur y oeste.\nSi una muralla cae, los enemigos de ese frente pueden alcanzar el cristal.\nLos ataques normales son automáticos. Cada guardián tiene 2 poderes.\nElige un sector con las flechas o clic y activa poderes con 1, 2, 3 o 4.\nEspacio: pausa. Velocidad: ×1 / ×2. Recargas por tiempo, sin moneda.\n\nLEE LAS AMENAZAS\nLos corredores llegan rápido; los brutos resisten; los chamanes curan.\nObserva los avisos de fase y los efectos para elegir el momento del poder.\n\nEXPERIMENTA\nReintenta con otra pareja o talento para comparar. Esta es una prueba\nde combate: no modifica ni recompensa el progreso del prototipo anterior."

	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(810, 620))

func _input(event: InputEvent) -> void:
	if screen != "battle" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_instance_valid(battle) and bool(battle.get_status().get("awaiting_choice", false)):
		return
	match event.keycode:
		KEY_1: activate_skill(0)
		KEY_2: activate_skill(1)
		KEY_3: activate_skill(2)
		KEY_4: activate_skill(3)
		KEY_UP: _select_sector(0)
		KEY_RIGHT: _select_sector(1)
		KEY_DOWN: _select_sector(2)
		KEY_LEFT: _select_sector(3)
		KEY_SPACE: _toggle_pause()
		_: return
	get_viewport().set_input_as_handled()

func _capture_previews() -> void:
	var folder: String = ProjectSettings.globalize_path("res://artifacts")
	DirAccess.make_dir_recursive_absolute(folder)
	for frame: int in range(12):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("hub.png"))
	start_run()
	battle.set_process(false)
	for step: int in range(5400):
		battle._process(1.0 / 60.0)
		battle.visual._process(1.0 / 60.0)
		if battle.enemies.size() >= 3 and battle.elapsed > 15.0:
			break
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("battle.png"))
	for step: int in range(15000):
		if screen != "battle":
			break
		if step % 30 == 0:
			for slot: int in range(selected_team.size() * 2):
				var counts: Array[int] = [0, 0, 0, 0]
				for enemy: Dictionary in battle.enemies:
					counts[int(enemy["sector"])] += 1
				var most: int = 0
				for sector: int in range(1, 4):
					if counts[sector] > counts[most]:
						most = sector
				if counts[most] >= 2:
					battle.select_sector(most)
					battle.cast_ability(slot)
		battle._process(1.0 / 60.0)
		if screen == "battle":
			battle.visual._process(1.0 / 60.0)
	print("CAPTURE_RESULT ", last_result)
	for frame: int in range(30):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("result.png"))
	get_tree().quit()


