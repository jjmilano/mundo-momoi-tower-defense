extends Control
## UI, navegación y coordinación. Las reglas del combate viven en battle.gd.

const ProfileStore = preload("res://scripts/profile_store.gd")
const TreePreview = preload("res://scripts/tree_preview.gd")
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
var rush_buttons: Array[Button] = []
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
var intermission_overlay: Control
var transition_tween: Tween

func _ready() -> void:
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	unit_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	profile = ProfileStore.new("user://preview_profile.json" if capture else "user://profile.json")
	if capture:
		profile.data = profile.default_profile()
	selected_team = profile.data["team"].duplicate()
	formation.merge(profile.data.get("formation", {}), true)
	get_window().title = "Mundo Momoi — Prototipo 02"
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
	if is_instance_valid(intermission_overlay):
		intermission_overlay.queue_free()
		intermission_overlay = null
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	battle = null
	hub_world = null
	skill_buttons.clear()
	rush_buttons.clear()
	ring_bars.clear()
	sector_buttons.clear()
	skill_meters.clear()

func _refresh_wallet() -> void:
	balance_label.text = "✦  %d  LUZ" % int(profile.data["light"])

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
	heading.add_child(_label("Tu refugio entre incursiones. Prepara a quienes van a defenderlo.", 16, MUTED))
	title.add_child(_button("Cómo jugar", _show_help))
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	var tree_box: VBoxContainer = _panel(body)
	tree_box.add_child(_label("EL SANTUARIO    /    TRES ANILLOS, UN CORAZÓN", 12, MINT))
	var garden: Control = Control.new()
	garden.clip_contents = true
	garden.custom_minimum_size = Vector2(460, 330)
	garden.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree_box.add_child(garden)
	hub_world = load("res://scripts/battle.gd").new()
	garden.add_child(hub_world)
	hub_world.setup({"team": selected_team.duplicate(), "seed": 44, "upgrades": int(profile.data["upgrades"]), "defender_sectors": _formation_array()})
	hub_world.set_process(false)
	hub_world.set_reduced_motion(reduced_motion)
	hub_world.visual.preview_mode = true
	hub_world.set_process_unhandled_input(false)
	garden.resized.connect(_resize_hub.bind(garden))
	_resize_hub.call_deferred(garden)
	var stats: HBoxContainer = HBoxContainer.new()
	tree_box.add_child(stats)
	for pair: Array in [["TRES ANILLOS", "Una última línea de defensa"], ["%d VICTORIAS" % int(profile.data["victories"]), "%d incursiones completadas" % int(profile.data["attempts"])]]:
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 5)
		stats.add_child(col)
		col.add_child(_label(str(pair[0]), 14, INK))
		col.add_child(_label(str(pair[1]), 12, MUTED))
	var roster: VBoxContainer = _panel(body, 390)
	roster.add_child(_label("ELIGE A TUS GUARDIANES", 12, MINT))
	roster.add_child(_paragraph("Hasta 2 personajes · presupuesto de 7 puntos. Los puntos preparan tu equipo; la luz se conserva entre partidas.", 14))
	var points: int = 0
	for unit: Variant in selected_team:
		points += int(unit_info[str(unit)]["cost"])
	roster.add_child(_label("%d / 7 PUNTOS   ·   %d / 2 POSICIONES" % [points, selected_team.size()], 14, GOLD))
	var roster_scroll: ScrollContainer = ScrollContainer.new()
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roster.add_child(roster_scroll)
	var roster_cards: VBoxContainer = VBoxContainer.new()
	roster_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.add_child(roster_cards)
	for unit_id: String in ["archer", "mage", "sentinel"]:
		if unit_id not in profile.data["unlocked"]:
			continue
		var info: Dictionary = unit_info[unit_id]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("e8e9d7") if unit_id in selected_team else PANEL, MINT if unit_id in selected_team else BORDER, 7, 12))
		roster_cards.add_child(card)
		var stack: VBoxContainer = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 6)
		card.add_child(stack)
		stack.add_child(_label("%s   /   %d PT" % [info["name"], int(info["cost"])], 19, INK))
		stack.add_child(_paragraph(str(info["description"]), 13))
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
		var chosen: bool = unit_id in selected_team
		stack.add_child(_button("✓ En el equipo · quitar" if chosen else "Agregar al equipo", _toggle_unit.bind(unit_id)))
	var start: Button = _button("COMENZAR INCURSIÓN  →", start_run, true)
	start.disabled = selected_team.is_empty()
	roster.add_child(start)
	var actions: HBoxContainer = HBoxContainer.new()
	content.add_child(actions)
	var recruit: Button = _button("Reclutar Custodio  ·  25 luz", purchase_recruit)
	recruit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruit.disabled = "sentinel" in profile.data["unlocked"] or int(profile.data["light"]) < 25
	if "sentinel" in profile.data["unlocked"]:
		recruit.text = "Custodio reclutado  ✓"
	actions.add_child(recruit)
	var upgrades: int = int(profile.data["upgrades"])
	var improve: Button = _button("Fortificar árbol  ·  20 luz  (%d/2)" % upgrades, purchase_upgrade)
	improve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	improve.disabled = upgrades >= 2 or int(profile.data["light"]) < 20
	if upgrades >= 2:
		improve.text = "Fortificación completa  ✓"
	actions.add_child(improve)
	_refresh_wallet()
	set_notice(message if not message.is_empty() else "Tres oleadas se acercan al santuario. Tus ataques son automáticos; tus poderes, la diferencia.  ·  Arte de prueba.")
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
		set_notice("Un anillo cayó. Las amenazas avanzan hacia la siguiente defensa: revisa el sector con mayor presión.")
	elif kind == "wave":
		set_notice("Nueva oleada: observa las entradas y reserva los poderes para los grupos más peligrosos.")

func _show_intermission(next_wave: int) -> void:
	if screen != "battle" or not is_instance_valid(battle):
		return
	intermission_overlay = Control.new()
	intermission_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intermission_overlay.z_index = 50
	add_child(intermission_overlay)
	var veil: ColorRect = ColorRect.new()
	veil.color = Color(0.07, 0.13, 0.10, 0.88)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intermission_overlay.add_child(veil)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intermission_overlay.add_child(center)
	var card: VBoxContainer = _panel(center, 780)
	card.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_child(_label("EL BOSQUE TE DA UN RESPIRO", 12, MINT))
	card.add_child(_label("Prepara la oleada %d" % next_wave, 30))
	var status: Dictionary = battle.get_status()
	var kind_names: Dictionary = {"sprout": "brotes", "runner": "corredores", "brute": "brutos", "shaman": "chamanes que curan"}
	var kind_labels: PackedStringArray = []
	for kind: Variant in status.get("composition", []):
		var label: String = str(kind_names.get(str(kind), str(kind)))
		if label not in kind_labels:
			kind_labels.append(label)
	var entries: PackedStringArray = []
	for entry: Variant in status.get("entries", []):
		var direction: String = ["norte", "este", "sur", "oeste"][int(entry)]
		if direction not in entries:
			entries.append(direction)
	card.add_child(_paragraph("Se acercan %s desde %s." % [", ".join(kind_labels), ", ".join(entries)], 16, INK))
	card.add_child(_paragraph("Elige una bendición gratuita. Solo dura esta incursión; los poderes vuelven listos.", 14))
	var choices: Array = [
		["focus", "Ramas afiladas", "+15 % de daño en ataques y poderes durante esta incursión."],
		["haste", "Viento favorable", "Los poderes recargan un 15 % más rápido durante esta incursión."],
		["roots", "Savia nueva", "Repara 30 % de vida a los anillos vivos y 20 % al cristal."]
	]
	for choice: Array in choices:
		var button: Button = _button(str(choice[1]) + "\n" + str(choice[2]), _choose_blessing.bind(str(choice[0])))
		button.custom_minimum_size.y = 68
		button.add_theme_font_size_override("font_size", 16)
		card.add_child(button)
	card.add_child(_button("Terminar la incursión y volver al hub · sin premio", show_hub.bind("Incursión abandonada, sin recompensa.")))

func _choose_blessing(choice: String) -> void:
	if not is_instance_valid(battle) or not battle.choose_blessing(choice):
		return
	if is_instance_valid(intermission_overlay):
		intermission_overlay.queue_free()
		intermission_overlay = null
	set_notice("Bendición elegida. La siguiente oleada comenzará en unos segundos.")

func _toggle_unit(unit_id: String) -> void:
	var next_team: Array = selected_team.duplicate()
	if unit_id in next_team:
		next_team.erase(unit_id)
	else:
		next_team.append(unit_id)
	var points: int = 0
	for entry: Variant in next_team:
		points += int(unit_info[str(entry)]["cost"])
	if next_team.size() > 2 or points > 7:
		set_notice("Esta build supera los 7 puntos o las 2 posiciones. Quita primero un personaje.")
		return
	selected_team = next_team
	show_hub()

func purchase_recruit() -> void:
	if profile.recruit("sentinel", 25):
		show_hub("Custodio reclutado. Puedes combinarlo con el Vigía dentro del presupuesto.")
	else:
		set_notice(profile.last_error if not profile.last_error.is_empty() else "No se pudo reclutar: revisa tu luz y tus personajes.")

func purchase_upgrade() -> void:
	if profile.buy_upgrade(20):
		show_hub("Fortificación mejorada: +15 % de vida base por nivel en el árbol y los anillos.")
	else:
		set_notice(profile.last_error if not profile.last_error.is_empty() else "No se pudo mejorar: revisa tu luz o el nivel máximo.")

func start_run() -> void:
	if selected_team.is_empty() or not profile.set_team(selected_team, formation):
		set_notice(profile.last_error if not profile.last_error.is_empty() else "Elige un equipo válido para comenzar.")
		return
	_clear_screen()
	screen = "battle"
	paused = false
	speed = 1.0
	run_id = "%d-%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec(), randi()]
	var bar: HBoxContainer = HBoxContainer.new()
	content.add_child(bar)
	wave_label = _label("OLEADA 1 / 3", 26)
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
	battle.connect("intermission_started", _show_intermission)
	var side: VBoxContainer = _panel(body, 330)
	side.add_theme_constant_override("separation", 5)
	enemy_label = _label("0 amenazas activas", 15, MUTED)
	side.add_child(enemy_label)
	objective_label = _label("Defiende el cristal", 12, MUTED)
	side.add_child(objective_label)
	wave_meter = _meter(side)
	for ring_name: String in ["Anillo exterior", "Anillo medio", "Anillo interior"]:
		side.add_child(_label(ring_name, 12, MUTED))
		var meter: ProgressBar = _meter(side)
		ring_bars.append(meter)
	side.add_child(_label("ÁRBOL / CRISTAL", 12, GOLD))
	core_bar = _meter(side)
	core_bar.add_theme_stylebox_override("fill", _box(GOLD, Color.TRANSPARENT, 4, 0))
	side.add_child(_label("SECTOR DE TUS PODERES", 12, MUTED))
	var sectors: GridContainer = GridContainer.new()
	sectors.columns = 2
	sectors.add_theme_constant_override("h_separation", 8)
	sectors.add_theme_constant_override("v_separation", 8)
	side.add_child(sectors)
	for i: int in range(4):
		var sector: Button = _button(["↑ Norte", "→ Este", "↓ Sur", "← Oeste"][i], _select_sector.bind(i))
		sector.custom_minimum_size.y = 40
		sector.add_theme_font_size_override("font_size", 13)
		sector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sectors.add_child(sector)
		sector_buttons.append(sector)
	for slot: int in range(selected_team.size()):
		var unit_id: String = str(selected_team[slot])
		var skill: Button = _button("", activate_skill.bind(slot))
		skill.custom_minimum_size.y = 40
		skill.add_theme_font_size_override("font_size", 14)
		side.add_child(skill)
		skill_buttons.append(skill)
		var skill_meter: ProgressBar = _meter(side)
		skill_meter.custom_minimum_size.y = 4
		skill_meter.add_theme_stylebox_override("fill", _box(Color(str(unit_info[unit_id]["color"])).darkened(0.3), Color.TRANSPARENT, 2, 0))
		skill_meters.append(skill_meter)
		var rush: Button = _button("Recargar ahora · 5 luz", accelerate_skill.bind(slot))
		rush.add_theme_font_size_override("font_size", 12)
		rush.custom_minimum_size.y = 28
		side.add_child(rush)
		rush_buttons.append(rush)
		if unit_id == "sentinel":
			skill.tooltip_text = "Repara 45 de vida al anillo vivo más dañado o al cristal. No depende del sector."
	_spacer(side)
	side.add_child(_paragraph("1 / 2  Poderes\nFlechas o clic en la arena  Sector\nEspacio  Pausa", 12))
	battle.setup({"team": selected_team.duplicate(), "seed": 7 if "--capture" in OS.get_cmdline_user_args() else int(Time.get_ticks_msec()), "upgrades": int(profile.data["upgrades"]), "defender_sectors": _formation_array()})
	battle.set_reduced_motion(reduced_motion)
	battle.start_battle()
	_resize_battle.call_deferred(stage)
	set_notice("Las defensas atacan solas. Elige un sector y usa tus poderes en el momento justo. Ganar no requiere gastar luz.")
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
	wave_label.text = "OLEADA %d / %d" % [int(status.get("wave", 1)), int(status.get("wave_total", 3))]
	var elapsed: int = int(status.get("elapsed", 0.0))
	timer_label.text = "%02d:%02d  ·  ×%d" % [elapsed / 60, elapsed % 60, int(speed)]
	var enemy_count: int = int(status.get("enemies", 0))
	enemy_label.text = "1 amenaza activa" if enemy_count == 1 else "%d amenazas activas" % enemy_count
	objective_label.text = "%s\n%d enemigos por detener" % [str(status.get("wave_name", "")), int(status.get("wave_remaining", 0))]
	wave_meter.value = float(status.get("wave_progress", 0))
	var rings: Array = status.get("rings", [1.0, 1.0, 1.0])
	for i: int in range(mini(ring_bars.size(), rings.size())):
		ring_bars[i].value = float(rings[i])
	core_bar.value = float(status.get("core", 1.0))
	var cooldowns: Array = status.get("cooldowns", [])
	var maximums: Array = status.get("cooldown_max", [])
	var waiting: bool = bool(status.get("awaiting_choice", false))
	for i: int in range(skill_buttons.size()):
		var cd: float = float(cooldowns[i]) if i < cooldowns.size() else 0.0
		var unit_id: String = str(selected_team[i])
		var power_name: String = str(unit_info[unit_id].get("ability_name", unit_info[unit_id]["name"]))
		skill_buttons[i].text = "[%d] %s  ·  %s" % [i + 1, power_name, "LISTO" if cd <= 0 else "%.1f s" % cd]
		skill_buttons[i].tooltip_text = str(unit_info[unit_id].get("ability_description", unit_info[unit_id]["description"]))
		skill_buttons[i].disabled = paused or waiting or cd > 0.0
		skill_meters[i].value = 1.0 - cd / maxf(0.1, float(maximums[i])) if i < maximums.size() else 1.0
		rush_buttons[i].disabled = paused or waiting or cd <= 0.0 or int(profile.data["light"]) < 5
	var threats: Array = status.get("threats", [0, 0, 0, 0])
	for i: int in range(sector_buttons.size()):
		var selected: bool = i == int(status.get("sector", 0))
		sector_buttons[i].text = "%s  ·  %d" % [["↑ Norte", "→ Este", "↓ Sur", "← Oeste"][i], int(threats[i])]
		sector_buttons[i].add_theme_stylebox_override("normal", _box(Color("cad8b8") if selected else Color("e5e6d5"), MINT if selected else BORDER, 7, 10))
		sector_buttons[i].tooltip_text = "%d amenazas en este sector. Los poderes ofensivos afectan al sector elegido." % int(threats[i])

func _select_sector(sector: int) -> void:
	if is_instance_valid(battle):
		battle.select_sector(sector)

func activate_skill(slot: int) -> bool:
	if paused or not is_instance_valid(battle):
		return false
	var activated: bool = battle.cast_ability(slot)
	if activated:
		set_notice("Poder activado. La recarga se completa sola; acelerar cuesta luz persistente.")
	return activated

func accelerate_skill(slot: int) -> bool:
	if paused or not is_instance_valid(battle):
		return false
	var status: Dictionary = battle.get_status()
	if not bool(status.get("running", false)) or bool(status.get("awaiting_choice", false)):
		return false
	var cooldowns: Array = status.get("cooldowns", [])
	if slot < 0 or slot >= cooldowns.size() or float(cooldowns[slot]) <= 0:
		return false
	if not profile.spend(5):
		set_notice(profile.last_error if not profile.last_error.is_empty() else "Necesitas 5 de luz. También puedes esperar la recarga normal.")
		return false
	battle.reduce_cooldown(slot)
	_refresh_wallet()
	set_notice("Recarga acelerada: −5 luz. El poder ya está disponible.")
	_on_status(battle.get_status())
	return true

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
	dialog.dialog_text = "Esta incursión termina sin recompensa. La luz que ya gastaste sigue gastada."
	dialog.ok_button_text = "Volver al hub"
	dialog.cancel_button_text = "Seguir defendiendo"
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		show_hub("Incursión abandonada, sin recompensa. Puedes preparar otra build.")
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
	var reward: int = 20 if bool(result.get("won", false)) else 0
	var recorded: bool = profile.record_result(run_id, bool(result.get("won", false)), reward)
	show_result(result, recorded)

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
	card.add_child(_paragraph("Tus decisiones protegieron el cristal durante las tres oleadas." if won else "Revisa tu equipo y guarda los poderes para cuando se acumulen las amenazas.", 16))
	var elapsed: int = int(result.get("elapsed", 0.0))
	card.add_child(_label("%d enemigos vencidos    ·    %02d:%02d de defensa" % [int(result.get("kills", 0)), elapsed / 60, elapsed % 60], 18))
	card.add_child(_label("%d poderes usados   ·   %d bajas con poderes   ·   %d %% de cristal" % [int(result.get("abilities_used", 0)), int(result.get("skill_kills", 0)), int(float(result.get("core", 1.0)) * 100.0)], 15, MINT))
	card.add_child(_label("+20 LUZ  ·  Recompensa guardada" if won and recorded else ("Sin premio de luz por derrota" if recorded else "Progreso pendiente: no se pudo guardar"), 19, GOLD))
	card.add_child(_button("VOLVER A MI ÁRBOL  →", show_hub, true))
	card.add_child(_paragraph("Prueba otra combinación o vuelve a defender sin gastar luz en recargas. El arte y el balance siguen en desarrollo.", 13))
	_refresh_wallet()
	set_notice("Resultado guardado en este equipo." if recorded else profile.last_error)
	_reveal_screen()

func _show_help() -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = "Primera incursión · cómo jugar"
	dialog.dialog_text = "PREPARA\nElige hasta 2 guardianes con 7 puntos y asígnales una posición fija.\nPriorizan a los enemigos de ese sector, pero pueden disparar a otros.\n\nDEFIENDE\nLos ataques normales son automáticos. Flechas o clic: sector de poderes.\n1 y 2: activar poderes. Espacio: pausa táctica. Velocidad: ×1 / ×2.\nLos brotes atacan en grupo; los corredores llegan rápido; los brutos resisten;\nlos chamanes curan a sus aliados cercanos: ¡priorízalos!\nEl Tejedor daña y ralentiza un sector durante 4 segundos.\nLos enemigos rompen los anillos de fuera hacia dentro y después el cristal.\n\nENTRE OLEADAS\nElige daño, recargas más rápidas o reparación. La bendición es gratuita\ny dura solo esta incursión. Los poderes vuelven listos.\n\nLUZ Y PROGRESO\nVictoria: +20 luz. Derrota o abandono: sin premio. Recargar normalmente es gratis.\nAcelerar un poder cuesta 5 de luz persistente. Reclutar Custodio: 25.\nFortificar: 20 (+15 % vida/nivel, máximo 2). Progreso guardado en este equipo."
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
	var captured_intermission: bool = false
	for step: int in range(15000):
		if screen != "battle":
			break
		if battle.awaiting_choice:
			if not captured_intermission:
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(folder.path_join("intermission.png"))
				captured_intermission = true
			_choose_blessing("focus")
		if step % 30 == 0:
			for slot: int in range(selected_team.size()):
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

