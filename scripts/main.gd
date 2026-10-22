extends Control
## UI, navegación y coordinación. Las reglas del combate viven en battle.gd.

const ProfileStore = preload("res://scripts/profile_store.gd")
const INK: Color = Color("f2ecd9")
const MUTED: Color = Color("c2b59b")
const MINT: Color = Color("8fb69c")
const GOLD: Color = Color("dec18a")
const PANEL: Color = Color("302d27")
const BORDER: Color = Color("706449")
var unit_info: Dictionary = {}
var expedition: RefCounted
var gear_defs: Dictionary = {}
var equipment: Dictionary = {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
var hub_page: String = "tree"
var expedition_run: bool = false
var reward_message: String = ""
var defense_mode: String = "tree"
var arena_camera: Control
var tree_attack_label: Label
var hub_message: String = ""
var hub_ui: RefCounted
var mobile_defenders: bool = false
var tree_addons: bool = true
var addon_loadout: Array = ["thorn", "thorn"]
var emergency_button: Button
var loot_panel: PanelContainer
var loot_label: Label
var loot_target_buttons: Array[Button] = []
var shown_loot_id: int = -1

var profile: RefCounted
var selected_team: Array = []
var battle: Variant = null
var run_id: String = ""
var run_seed: int = 42
var screen: String = "hub"
var paused: bool = false
var speed: float = 1.0
var processed_runs: Dictionary = {}
var compact: bool = false
var portrait: bool = false
var layout_key: String = ""
var layout_pending: bool = false
var viewport_adapter: Node
var shell_margin: MarginContainer
var shell: VBoxContainer
var global_header: HBoxContainer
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
var last_result_saved: bool = false
var audio: Variant = null
var hub_world: Variant = null
var muted: bool = false
var reduced_motion: bool = false
var sound_button: Button
var motion_button: Button
var objective_label: Label
var wave_meter: ProgressBar
var skill_meters: Array[ProgressBar] = []
var inspected_hero: String = "archer"
var selected_slot: int = 0
var dock_portrait: Variant = null
var dock_name: Label
var dock_role: Label
var main_skill_buttons: Array[Button] = []
var main_skill_labels: Array[Label] = []
var main_skill_meters: Array[ProgressBar] = []
var companion_buttons: Array[Button] = []
var companion_labels: Array[Label] = []
var companion_icons: Array[Control] = []
var companion_portrait: Variant = null
var companion_name: Label
var main_skill_icons: Array[Control] = []
var main_skill_targets: Array[Label] = []
var opportunity_label: Label
var swipe_start: Vector2 = Vector2.ZERO
var portrait_tween: Tween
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
	gear_defs = JSON.parse_string(FileAccess.get_file_as_string("res://data/equipment.json"))
	expedition = load("res://scripts/expedition_store.gd").new("user://preview_expedition_profile.json" if capture else "user://expedition_profile.json")
	equipment.merge(expedition.data.get("equipment", {}), true)
	profile = ProfileStore.new("user://preview_lab_profile.json" if capture else "user://lab_profile.json")
	if capture:
		profile.data = profile.default_profile()
	selected_team = profile.data["team"].duplicate()
	if capture:
		selected_team = ["sentinel", "archer"]
	profile.data["unlocked"] = ["archer", "mage", "sentinel"]
	profile.data["upgrades"] = 0
	if selected_team.size() != 2:
		selected_team = ["archer", "mage"]
	formation.merge(profile.data.get("formation", {}), true)
	talents.merge(profile.data.get("talents", {}), true)
	defense_mode = "tree" if str(profile.data.get("defense_mode", "tree")) == "tree" else "wall"
	mobile_defenders = "--mobile-lab" in OS.get_cmdline_user_args()
	var stored_addons: Variant = profile.data.get("addon_loadout", ["thorn", "thorn"])
	if stored_addons is Array and stored_addons.size() == 2:
		for slot: int in range(2):
			addon_loadout[slot] = str(stored_addons[slot]) if str(stored_addons[slot]) in ["thorn", "frost", "empty"] else "thorn"
	tree_addons = bool(profile.data.get("tree_addons", true))
	get_window().title = str(ProjectSettings.get_setting("application/config/name", "Mundo Momoi"))
	RenderingServer.set_default_clear_color(Color("0c1728"))
	audio = load("res://scripts/game_audio.gd").new()
	add_child(audio)
	if capture:
		muted = true
		audio.set_muted(true)
	viewport_adapter = load("res://scripts/viewport_adapter.gd").new()
	add_child(viewport_adapter)
	if OS.has_feature("web"):
		reduced_motion = bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches", true))
	_detect_layout()
	_build_theme()
	_build_shell()
	show_hub()
	get_viewport().size_changed.connect(_queue_layout_refresh)
	if not profile.last_error.is_empty():
		set_notice(profile.last_error)
	if capture:
		_capture_previews()

func _detect_layout() -> void:
	var dimensions: Vector2 = get_viewport_rect().size
	compact = dimensions.x < 1000.0
	portrait = dimensions.x < 760.0 and dimensions.y > dimensions.x
	layout_key = "portrait" if portrait else ("compact" if compact else "desktop")

func _queue_layout_refresh() -> void:
	if layout_pending:
		return
	layout_pending = true
	_refresh_layout.call_deferred()

func _refresh_layout() -> void:
	layout_pending = false
	var old_key: String = layout_key
	_detect_layout()
	if old_key == layout_key or not is_instance_valid(shell_margin):
		return
	var old_screen: String = screen
	var old_notice: String = notice_label.text
	var saved_battle: Variant = battle
	var saved_pan: Vector2 = arena_camera.pan if is_instance_valid(arena_camera) else Vector2.ZERO
	var was_processing: bool = false
	if old_screen == "battle" and is_instance_valid(saved_battle):
		was_processing = saved_battle.is_processing()
		saved_battle.set_process(false)
		saved_battle.get_parent().remove_child(saved_battle)
	_clear_screen()
	remove_child(shell_margin)
	shell_margin.queue_free()
	_build_shell()
	if old_screen == "battle" and is_instance_valid(saved_battle):
		screen = "battle"
		_build_battle_ui(saved_battle)
		arena_camera.pan = saved_pan
		arena_camera.fit_world.call_deferred()
		saved_battle.set_process(was_processing)
	elif old_screen == "result":
		show_result(last_result, last_result_saved)
	else:
		show_hub()
	set_notice(old_notice)

func _build_theme() -> void:
	var skin: Theme = Theme.new()
	var body_font: Font = load("res://assets/fonts/atkinson/AtkinsonHyperlegible-Regular.ttf")
	skin.default_font = body_font
	skin.default_font_size = 15
	skin.set_color("font_color", "Label", INK)
	skin.set_color("font_color", "Button", INK)
	skin.set_color("font_hover_color", "Button", GOLD)
	skin.set_color("font_disabled_color", "Button", Color("8291a6"))
	skin.set_constant("separation", "VBoxContainer", 10)
	skin.set_constant("separation", "HBoxContainer", 14)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		skin.set_stylebox(state, "Button", _box(Color("4c4935") if state in ["hover", "pressed"] else PANEL, GOLD if state == "hover" else BORDER, 5, 10))
	skin.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), GOLD, 5, 0))
	skin.set_stylebox("background", "ProgressBar", _box(Color("0c1728"), Color.TRANSPARENT, 2, 0))
	skin.set_stylebox("fill", "ProgressBar", _box(GOLD, Color.TRANSPARENT, 2, 0))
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
	shell_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var insets: Vector4i = viewport_adapter.safe_insets() if is_instance_valid(viewport_adapter) and viewport_adapter.has_method("safe_insets") else Vector4i.ZERO
	var base: int = 10 if compact else 20
	margin.add_theme_constant_override("margin_left", base + insets.x)
	margin.add_theme_constant_override("margin_top", base + insets.y)
	margin.add_theme_constant_override("margin_right", base + insets.z)
	margin.add_theme_constant_override("margin_bottom", base + insets.w)
	add_child(margin)
	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 8)
	margin.add_child(shell)
	var header: HBoxContainer = HBoxContainer.new()
	global_header = header
	shell.add_child(header)
	var logo: Label = _label("Mundo Momoi", 22 if compact else 26)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(logo)
	balance_label = _label("LABORATORIO DE COMBATE", 11, GOLD)
	header.add_child(balance_label)
	sound_button = _compact_button("Sonido: no" if muted else "Sonido: sí", _toggle_sound)
	header.add_child(sound_button)
	motion_button = _compact_button("Movimiento: suave", _toggle_motion)
	header.add_child(motion_button)
	if compact:
		balance_label.hide()
		sound_button.hide()
		motion_button.hide()
		header.add_child(_menu_button(false))
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(content)
	notice_label = _paragraph("", 14 if compact else 12, MUTED)
	notice_label.custom_minimum_size.y = 18
	notice_label.max_lines_visible = 2
	shell.add_child(notice_label)

func _menu_button(in_battle: bool) -> MenuButton:
	var button: MenuButton = MenuButton.new()
	button.text = "Menú"
	button.flat = false
	button.custom_minimum_size = Vector2(62, 44)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", _box(PANEL, GOLD, 5, 7))
	button.add_theme_stylebox_override("hover", _box(Color("21334c"), GOLD, 5, 7))
	button.add_theme_stylebox_override("pressed", _box(Color("21334c"), GOLD, 5, 7))
	var popup: PopupMenu = button.get_popup()
	popup.about_to_popup.connect(_populate_menu.bind(popup, in_battle))
	popup.id_pressed.connect(_menu_action)
	_populate_menu(popup, in_battle)
	return button

func _populate_menu(popup: PopupMenu, in_battle: bool) -> void:
	popup.clear()
	if in_battle:
		popup.add_item("Reanudar" if paused else "Pausar", 0)
		popup.add_item("Velocidad ×1" if speed > 1 else "Velocidad ×2", 1)
	popup.add_item("Sonido: no" if muted else "Sonido: sí", 2)
	popup.add_item("Movimiento: mínimo" if reduced_motion else "Movimiento: suave", 3)
	popup.add_item("Cómo jugar", 4)
	if in_battle:
		popup.add_separator()
		popup.add_item("Volver al equipo", 5)
	popup.add_theme_constant_override("v_separation", 16)
	popup.add_theme_font_size_override("font_size", 17)

func _menu_action(id: int) -> void:
	match id:
		0: _toggle_pause()
		1: _toggle_speed()
		2: _toggle_sound()
		3: _toggle_motion()
		4: _show_help()
		5: _ask_abandon()

func _compact_button(text: String, callback: Callable) -> Button:
	var button: Button = _button(text, callback)
	button.custom_minimum_size.y = 44 if compact else 32
	button.add_theme_font_size_override("font_size", 14 if compact else 12)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _box(PANEL, GOLD if state == "hover" else BORDER, 5, 6))
	return button

func _portrait(hero_id: String, dimensions: Vector2) -> Control:
	var portrait: Control = load("res://scripts/hero_portrait.gd").new()
	portrait.hero_id = hero_id
	portrait.custom_minimum_size = dimensions
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return portrait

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
		button.add_theme_color_override("font_color", Color("132136"))
		button.add_theme_color_override("font_hover_color", Color("132136"))
		button.add_theme_stylebox_override("normal", _box(GOLD, GOLD, 5, 12))
		button.add_theme_stylebox_override("hover", _box(Color("ebd3a7"), GOLD, 5, 12))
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
	if portrait_tween != null and portrait_tween.is_running():
		portrait_tween.kill()
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	battle = null
	hub_world = null
	main_skill_buttons.clear()
	main_skill_labels.clear()
	main_skill_meters.clear()
	companion_buttons.clear()
	companion_labels.clear()
	companion_icons.clear()
	main_skill_icons.clear()
	main_skill_targets.clear()
	companion_portrait = null
	dock_portrait = null
	skill_buttons.clear()
	ring_bars.clear()
	sector_buttons.clear()
	skill_meters.clear()

func _refresh_wallet() -> void:
	balance_label.text = "%d LUZ" % int(expedition.data.get("light", 0))

func set_notice(message: String) -> void:
	notice_label.text = message
	notice_label.visible = screen not in ["hub", "battle"] and not message.is_empty()

func show_hub(message: String = "") -> void:
	_clear_screen()
	hub_message = message
	_set_full_bleed(true)
	global_header.hide()
	notice_label.hide()
	screen = "hub"
	paused = false
	hub_ui = load("res://scripts/refuge_ui.gd").new()
	hub_ui.build(self)
	set_notice(message)
	notice_label.hide()
	return

func _open_hub_page(page: String) -> void:
	hub_page = page
	show_hub()

func _begin_mode(is_expedition: bool) -> void:
	expedition_run = is_expedition
	start_run()

func _toggle_defense_feature(feature: String) -> void:
	if feature == "mobile":
		mobile_defenders = not mobile_defenders
	elif feature == "addons":
		tree_addons = not tree_addons
	show_hub("Compara una sola opción por partida para notar su efecto.")

func _set_addon(slot: int, kind: String) -> void:
	if slot < 0 or slot >= 2 or kind not in ["thorn", "frost", "empty"]: return
	addon_loadout[slot] = kind
	show_hub("Add-on preparado. Los espacios de guardianes permanecen separados.")

func _show_encounter_brief() -> void:
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/waves.json"))
	var enemies_info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json"))
	var text: String = "El árbol está en el centro. Las cuatro entradas permanecen activas.\nLas posiciones dan prioridad a un frente, no impiden atacar otros.\n\n"
	var directions: Array[String] = ["norte", "este", "sur", "oeste"]
	for phase_index: int in range(definitions.get("waves", []).size()):
		var phase: Dictionary = definitions["waves"][phase_index]
		text += "FASE %d · %s\n" % [phase_index + 1, str(phase.get("name", "Presión creciente"))]
		for event: Dictionary in phase.get("events", []):
			var names: Array[String] = []
			for enemy_id: String in event.get("enemies", []):
				names.append(str(enemies_info.get(enemy_id, {}).get("name", enemy_id)))
			text += "%02d s · %s · %s\n" % [int(event.get("at", 0)) + phase_index * int(definitions.get("phase_duration", 40)), directions[clampi(int(event.get("sector", 0)), 0, 3)], ", ".join(names)]
		text += "\n"
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = "Reconocimiento · mismo ritual en ambos modos"
	add_child(dialog)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(minf(520, get_viewport_rect().size.x - 70), minf(450, get_viewport_rect().size.y - 170))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	scroll.add_child(_paragraph(text, 16))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func _buy_gear(gear_id: String) -> void:
	var success: bool = expedition.purchase_gear(gear_id)
	show_hub("Equipo desbloqueado para todos. Elige a quién equiparlo." if success else expedition.last_error)

func _equip_gear(gear_id: String) -> void:
	if gear_id in expedition.data["owned"]:
		if not expedition.equip(inspected_hero, gear_id):
			show_hub(expedition.last_error)
			return
	equipment[inspected_hero] = gear_id
	show_hub("%s usa %s.%s" % [unit_info[inspected_hero]["name"], gear_defs[gear_id]["name"], " Solo entrenamiento hasta desbloquearlo." if gear_id not in expedition.data["owned"] else ""])

func _inspect_input(event: InputEvent, hero_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_inspect_hero(hero_id)

func _inspect_hero(hero_id: String) -> void:
	inspected_hero = hero_id
	show_hub()

func _show_power_info(power: Dictionary) -> void:
	set_notice("%s: %s" % [str(power.get("name", "Poder")), str(power.get("description", ""))])

func _resize_hub(stage: Control) -> void:
	if not is_instance_valid(hub_world):
		return
	var ratio: float = maxf(stage.size.x / 1150.0, stage.size.y / 900.0)
	hub_world.scale = Vector2.ONE * ratio
	hub_world.position = stage.size * Vector2(0.5 if portrait else 0.63, 0.31 if portrait else 0.45) - Vector2(450, 350) * ratio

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
	if portrait_tween != null and portrait_tween.is_running():
		portrait_tween.kill()
	if is_instance_valid(dock_portrait):
		dock_portrait.modulate = Color.WHITE
	motion_button.text = "Movimiento: mínimo" if reduced_motion else "Movimiento: suave"
	for world: Variant in [battle, hub_world]:
		if is_instance_valid(world):
			world.set_reduced_motion(reduced_motion)
	content.modulate = Color.WHITE

func _on_game_feedback(kind: String, _point: Vector2, amount: float, _tint: Color) -> void:
	var cue: String = kind
	if kind == "skill":
		var index: int = int(amount)
		if index >= 0 and index < selected_team.size() * 2:
			var powers: Array = unit_info[str(selected_team[index / 2])].get("skills", [])
			if index % 2 < powers.size():
				cue = str(powers[index % 2].get("kind", "skill"))
	elif kind == "heal":
		cue = "mend"
	elif kind == "guard_hit":
		cue = "wall_hit"
	elif kind == "guard_break":
		cue = "warning"
	elif kind == "guard_return":
		cue = "ward"
	audio.play_cue(cue)
	if kind == "ring":
		set_notice("Una muralla cayó. El cristal queda expuesto en ese frente.")
	elif kind == "wave":
		set_notice("Nueva fase: observa los encuentros y reserva tus poderes para una ventana útil.")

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
		set_notice("Elige dos guardianes para defender el santuario.")
		return
	if expedition_run:
		for hero_id: String in selected_team:
			if equipment.get(hero_id, "balanced") not in expedition.data.get("owned", ["balanced"]):
				set_notice("Compra ese equipo en la armería o elige Entrenamiento para probarlo gratis.")
				return
	profile.data["team"] = selected_team.duplicate()
	profile.data["formation"] = formation.duplicate()
	profile.data["talents"] = talents.duplicate()
	profile.data["defense_mode"] = defense_mode
	profile.data["mobile_defenders"] = mobile_defenders
	profile.data["tree_addons"] = tree_addons
	profile.data["addon_loadout"] = addon_loadout.duplicate()
	profile.save_profile()
	_clear_screen()
	global_header.hide()
	screen = "battle"
	paused = false
	speed = 1.0
	selected_slot = 0
	run_seed = 7 if "--capture" in OS.get_cmdline_user_args() else 42
	run_id = "%d-%d" % [Time.get_ticks_usec(), randi()]
	_build_battle_ui()

func _build_battle_ui(existing_battle: Variant = null) -> void:
	_set_full_bleed(true)
	notice_label.hide()
	global_header.hide()
	var reuse: bool = is_instance_valid(existing_battle)
	var top: HBoxContainer = HBoxContainer.new()
	content.add_child(top)
	wave_label = _label("Ritual", 17 if compact else 20)
	wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(wave_label)
	timer_label = _label("02:00", 18 if compact else 20, GOLD)
	top.add_child(timer_label)
	if compact:
		top.add_child(_menu_button(true))
		pause_button = null
	else:
		top.add_child(_compact_button("×1 / ×2", _toggle_speed))
		top.add_child(_compact_button("Sonido", _toggle_sound))
		top.add_child(_compact_button("Movimiento", _toggle_motion))
		pause_button = _compact_button("Pausar", _toggle_pause)
		top.add_child(pause_button)
		top.add_child(_compact_button("Volver", _ask_abandon))
	var arena_parent: Node = content
	if compact and not portrait:
		var landscape_body: HBoxContainer = HBoxContainer.new()
		landscape_body.add_theme_constant_override("separation", 8)
		landscape_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(landscape_body)
		arena_parent = landscape_body
	var arena: Control = load("res://scripts/arena_camera.gd").new()
	arena_camera = arena
	arena.clip_contents = true
	arena.custom_minimum_size.y = 240 if portrait else (0 if compact else 280)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_parent.add_child(arena)
	battle = existing_battle if reuse else load("res://scripts/battle.gd").new()
	arena.add_child(battle)
	arena.bind_world(battle, true)
	arena.resized.connect(_resize_battle.bind(arena))
	if not reuse:
		battle.connect("status_changed", _on_status)
		battle.connect("battle_finished", _on_result)
		battle.connect("feedback", _on_game_feedback)
	var overlay: MarginContainer = MarginContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge: String in ["left", "right", "top", "bottom"]:
		overlay.add_theme_constant_override("margin_" + edge, 6 if compact else 12)
	overlay.add_theme_constant_override("margin_top", 64)
	overlay.add_theme_constant_override("margin_bottom", 198 if portrait else (58 if compact else 120))
	if compact and not portrait:
		overlay.add_theme_constant_override("margin_right", 244)
	arena.add_child(overlay)
	var hud: VBoxContainer = VBoxContainer.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(hud)
	var defense_row: HBoxContainer = HBoxContainer.new()
	defense_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defense_row.add_theme_constant_override("separation", 6 if compact else 14)
	hud.add_child(defense_row)
	if defense_mode == "wall":
		for sector: String in ["NORTE", "ESTE", "SUR", "OESTE"]:
			var stack: VBoxContainer = VBoxContainer.new()
			stack.add_theme_constant_override("separation", 3)
			stack.custom_minimum_size.x = 40 if portrait else (56 if compact else 84)
			stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
			defense_row.add_child(stack)
			stack.add_child(_label(sector.left(1) if portrait else sector, 12 if compact else 10, Color("f5e8bf")))
			ring_bars.append(_meter(stack))
	var flexible: Control = Control.new()
	flexible.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flexible.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defense_row.add_child(flexible)
	var heart: VBoxContainer = VBoxContainer.new()
	heart.custom_minimum_size.x = 84 if compact else 140
	heart.add_theme_constant_override("separation", 3)
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defense_row.add_child(heart)
	heart.add_child(_label("VIDA DEL ÁRBOL" if defense_mode == "tree" else ("CRISTAL" if compact else "CORAZÓN DEL ÁRBOL"), 12 if compact else 10, Color("f5e8bf")))
	core_bar = _meter(heart)
	_spacer(hud)
	opportunity_label = _paragraph("", 15 if compact else 15, Color("f3d894"))
	opportunity_label.max_lines_visible = 2
	opportunity_label.add_theme_color_override("font_shadow_color", Color("101b26"))
	opportunity_label.add_theme_constant_override("shadow_offset_y", 2)
	opportunity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(opportunity_label)
	objective_label = _paragraph("", 14 if compact else 13, Color("f5e8bf"))
	objective_label.max_lines_visible = 1
	objective_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	objective_label.add_theme_color_override("font_shadow_color", Color("101b26"))
	objective_label.add_theme_constant_override("shadow_offset_x", 1)
	objective_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(objective_label)
	tree_attack_label = _paragraph("", 14, GOLD)
	tree_attack_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tree_attack_label)
	var dock_panel: PanelContainer = PanelContainer.new()
	dock_panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 7, 8 if compact else 12))
	if compact and not portrait:
		dock_panel.custom_minimum_size.x = 220
		dock_panel.size_flags_horizontal = Control.SIZE_FILL
		dock_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		arena_parent.add_child(dock_panel)
	else:
		content.add_child(dock_panel)
	if portrait:
		_build_portrait_dock(dock_panel)
	elif compact:
		_build_landscape_dock(dock_panel)
	else:
		var dock: HBoxContainer = HBoxContainer.new()
		dock.add_theme_constant_override("separation", 14)
		dock_panel.add_child(dock)
		dock.add_child(_compact_button("‹", _change_hero.bind(-1)))
		dock_portrait = _portrait(str(selected_team[0]), Vector2(48, 60))
		dock_portrait.size_flags_horizontal = Control.SIZE_FILL
		dock_portrait.gui_input.connect(_dock_input)
		dock.add_child(dock_portrait)
		dock_portrait.mouse_filter = Control.MOUSE_FILTER_STOP
		var identity: VBoxContainer = VBoxContainer.new()
		identity.custom_minimum_size.x = 118
		identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dock.add_child(identity)
		dock_name = _label("", 25)
		identity.add_child(dock_name)
		dock_role = _label("", 10, MINT)
		identity.add_child(dock_role)
		identity.add_child(_label("Q / E · cambiar aliado", 11, MUTED))
		for ability: int in range(2):
			var power_stack: VBoxContainer = VBoxContainer.new()
			power_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			power_stack.add_theme_constant_override("separation", 5)
			dock.add_child(power_stack)
			var power: Button = _button("", _activate_selected.bind(ability), true)
			power.custom_minimum_size = Vector2(176, 56)
			power.add_theme_font_size_override("font_size", 15)
			power.mouse_entered.connect(_preview_selected.bind(ability))
			power.mouse_exited.connect(_preview_skill.bind(-1))
			power.focus_entered.connect(_preview_selected.bind(ability))
			power.focus_exited.connect(_preview_skill.bind(-1))
			power_stack.add_child(power)
			main_skill_buttons.append(power)
			var visuals: Array = _power_contents(power, 38, 15)
			main_skill_icons.append(visuals[0])
			main_skill_labels.append(visuals[1])
			main_skill_targets.append(visuals[2])
			main_skill_meters.append(_meter(power_stack))
		dock.add_child(_compact_button("›", _change_hero.bind(1)))
		var companion: HBoxContainer = HBoxContainer.new()
		companion.custom_minimum_size.x = 218
		companion.add_theme_constant_override("separation", 8)
		companion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dock.add_child(companion)
		companion_portrait = _portrait(str(selected_team[1]), Vector2(45, 52))
		companion_portrait.size_flags_horizontal = Control.SIZE_FILL
		companion_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		companion_portrait.gui_input.connect(_companion_input)
		companion.add_child(companion_portrait)
		companion_portrait.mouse_filter = Control.MOUSE_FILTER_STOP
		companion_portrait.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var companion_stack: VBoxContainer = VBoxContainer.new()
		companion_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		companion_stack.add_theme_constant_override("separation", 3)
		companion.add_child(companion_stack)
		companion_name = _label("", 13, INK)
		companion_stack.add_child(companion_name)
		for ability: int in range(2):
			var quick: Button = _compact_button("", _activate_companion.bind(ability))
			quick.custom_minimum_size.y = 32
			quick.mouse_entered.connect(_preview_companion.bind(ability))
			quick.mouse_exited.connect(_preview_skill.bind(-1))
			quick.focus_entered.connect(_preview_companion.bind(ability))
			quick.focus_exited.connect(_preview_skill.bind(-1))
			companion_stack.add_child(quick)
			companion_buttons.append(quick)
			var visuals: Array = _power_contents(quick, 20, 11)
			companion_icons.append(visuals[0])
			companion_labels.append(visuals[1])
			visuals[2].hide()
		_append_emergency(dock)
	_compose_battle_overlay(arena, top, dock_panel)
	if not reuse:
		var battle_config: Dictionary = {"run_id": run_id, "team": selected_team.duplicate(), "seed": run_seed, "talents": talents.duplicate(), "defender_sectors": _formation_array(), "equipment": equipment.duplicate(), "defense_mode": defense_mode, "mobile_defenders": mobile_defenders, "tree_addons": tree_addons, "addon_loadout": addon_loadout.duplicate()}
		if "--capture" in OS.get_cmdline_user_args():
			battle_config["diagnostic_scenario_id"] = "learning"
		battle.setup(battle_config)
		if not battle.content_valid:
			var content_message: String = "No se pudo iniciar el combate: " + "; ".join(battle.content_errors)
			show_hub(content_message)
			return
		battle.set_reduced_motion(reduced_motion)
		battle.start_battle()
	_resize_battle.call_deferred(arena)
	_update_selected_hero()
	_on_status(battle.get_status())
	set_notice("Activa tus poderes en el momento justo. Toca el retrato para cambiar de aliado." if compact else "Elige CUÁNDO activar cada poder: el objetivo se selecciona automáticamente. 1–4: poderes · Q/E: cambiar aliado · Espacio: pausa.")
	notice_label.hide()
	_reveal_screen()

func _set_full_bleed(enabled: bool) -> void:
	var inset: int = 0 if enabled else (10 if compact else 20)
	for edge: String in ["left", "right", "top", "bottom"]:
		shell_margin.add_theme_constant_override("margin_" + edge, inset)
	shell.add_theme_constant_override("separation", 0 if enabled else 8)
	content.add_theme_constant_override("separation", 0 if enabled else 10)

func _compose_battle_overlay(arena: Control, top: HBoxContainer, dock: PanelContainer) -> void:
	for element: Control in [arena, top, dock]:
		element.get_parent().remove_child(element)
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var stage: Control = Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(stage)
	stage.add_child(arena)
	arena.custom_minimum_size = Vector2.ZERO
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe: Vector4i = viewport_adapter.safe_insets()
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _box(Color(0.12, 0.14, 0.11, 0.94), BORDER, 6, 8))
	stage.add_child(bar)
	bar.anchor_right = 1
	bar.offset_left = 8 + safe.x
	bar.offset_right = -8 - safe.z
	bar.offset_top = 8 + safe.y
	bar.add_child(top)
	top.add_child(_compact_button("Centrar", func() -> void: arena.center_view()))
	stage.add_child(dock)
	if compact and not portrait:
		dock.anchor_left = 1
		dock.anchor_right = 1
		dock.anchor_bottom = 1
		dock.offset_left = -234 - safe.z
		dock.offset_right = -8 - safe.z
		dock.offset_top = 70 + safe.y
		dock.offset_bottom = -8 - safe.w
	else:
		dock.anchor_right = 1
		dock.anchor_top = 1
		dock.anchor_bottom = 1
		dock.offset_left = 8 + safe.x
		dock.offset_right = -8 - safe.z
		dock.offset_top = -(176 if portrait else 108) - safe.w
		dock.offset_bottom = -8 - safe.w
	dock.add_theme_stylebox_override("panel", _box(Color(0.16, 0.17, 0.12, 0.97), Color("a7976b"), 7, 8))
	_build_loot_panel(stage)
	arena.fit_world.call_deferred()

func _append_emergency(parent: Node) -> void:
	emergency_button = _compact_button("Árbol 1", _cast_emergency)
	emergency_button.custom_minimum_size = Vector2(78, 44)
	emergency_button.tooltip_text = "Emergencia [R]: empuja y aturde amenazas cercanas. Una carga inicial; otra al limpiar la oleada 2. Máximo dos usos. Recarga: 45 s."
	parent.add_child(emergency_button)

func _cast_emergency() -> void:
	if screen == "battle" and not paused and is_instance_valid(battle):
		battle.cast_tree_emergency()

func _build_loot_panel(stage: Control) -> void:
	loot_target_buttons.clear()
	shown_loot_id = -1
	loot_panel = PanelContainer.new()
	loot_panel.add_theme_stylebox_override("panel", _box(Color(0.16, 0.18, 0.13, 0.97), GOLD, 7, 8))
	stage.add_child(loot_panel)
	loot_panel.anchor_left = 0 if portrait else 1
	loot_panel.anchor_right = 1
	loot_panel.offset_left = 12 if portrait else -404
	loot_panel.offset_right = -12
	loot_panel.offset_top = 88
	if compact and not portrait:
		loot_panel.anchor_left = 0
		loot_panel.anchor_right = 0
		loot_panel.offset_left = 12
		loot_panel.offset_right = 412
	var stack := VBoxContainer.new()
	loot_panel.add_child(stack)
	loot_label = _label("", 14, GOLD)
	stack.add_child(loot_label)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 4)
	stack.add_child(choices)
	for slot: int in range(4):
		var label: String = str(unit_info[str(selected_team[slot])]["name"]) if slot < 2 else ("Brote N" if slot == 2 else "Brote S")
		var button := _compact_button(label, _assign_loot.bind("hero" if slot < 2 else "addon", slot % 2))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12)
		choices.add_child(button)
		loot_target_buttons.append(button)
	loot_panel.hide()

func _assign_loot(kind: String, slot: int) -> void:
	if paused or not is_instance_valid(battle): return
	battle.apply_battle_loot(shown_loot_id, kind, slot)
	_on_status(battle.get_status())

func _update_loot_panel(status: Dictionary) -> void:
	if not is_instance_valid(loot_panel): return
	var drops: Array = status.get("pending_loot", [])
	loot_panel.visible = not drops.is_empty()
	if drops.is_empty(): return
	var drop: Dictionary = drops[0]
	shown_loot_id = int(drop.id)
	loot_label.text = "Botín · " + str(drop.name) + " · elige destino"
	loot_label.tooltip_text = str(drop.description)
	for slot: int in range(4):
		var invalid_target: bool = slot >= 2 and (not tree_addons or str(addon_loadout[slot % 2]) == "empty")
		if slot < 2 and str(drop.kind) == "ward" and str(selected_team[slot]) == "sentinel":
			invalid_target = bool(status.get("paladin_retreat", false)) or float(status.get("paladin_guard", 0)) >= float(status.get("paladin_guard_max", 120))
		if slot < 2 and str(drop.kind) == "spark":
			var cds: Array = status.get("cooldowns", [])
			invalid_target = cds.size() < slot * 2 + 2 or (float(cds[slot * 2]) <= 0 and float(cds[slot * 2 + 1]) <= 0)
		loot_target_buttons[slot].disabled = paused or invalid_target
		var explanation: String = "Daño normal +20% durante 12 s" if slot < 2 else "Cadencia +20% durante 12 s"
		if slot < 2 and str(selected_team[slot]) == "sentinel": explanation = "Restaura hasta 40 de guardia; requiere guardia incompleta y activa"
		if str(drop.kind) == "spark": explanation = "Reduce 25% las recargas restantes" if slot < 2 else "Próximos 3 disparos con área"
		loot_target_buttons[slot].tooltip_text = explanation

func _append_main_power(parent: Node, ability: int, icon_size: int, height: int) -> void:
	var stack: VBoxContainer = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 3)
	parent.add_child(stack)
	var power: Button = _button("", _activate_selected.bind(ability), true)
	power.custom_minimum_size = Vector2(0, height)
	power.mouse_entered.connect(_preview_selected.bind(ability))
	power.mouse_exited.connect(_preview_skill.bind(-1))
	power.button_down.connect(_preview_selected.bind(ability))
	power.focus_entered.connect(_preview_selected.bind(ability))
	power.focus_exited.connect(_preview_skill.bind(-1))
	stack.add_child(power)
	main_skill_buttons.append(power)
	var visuals: Array = _power_contents(power, icon_size, 14)
	main_skill_icons.append(visuals[0])
	main_skill_labels.append(visuals[1])
	main_skill_targets.append(visuals[2])
	main_skill_meters.append(_meter(stack))

func _append_companion_power(parent: Node, ability: int, height: int = 44) -> void:
	var power: Button = _compact_button("", _activate_companion.bind(ability))
	power.custom_minimum_size = Vector2(0, height)
	power.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	power.mouse_entered.connect(_preview_companion.bind(ability))
	power.mouse_exited.connect(_preview_skill.bind(-1))
	power.button_down.connect(_preview_companion.bind(ability))
	power.focus_entered.connect(_preview_companion.bind(ability))
	power.focus_exited.connect(_preview_skill.bind(-1))
	parent.add_child(power)
	companion_buttons.append(power)
	var visuals: Array = _power_contents(power, 20, 12)
	companion_icons.append(visuals[0])
	companion_labels.append(visuals[1])
	visuals[2].hide()

func _make_dock_portrait(parent: Node, dimensions: Vector2) -> void:
	dock_portrait = _portrait(str(selected_team[selected_slot]), dimensions)
	dock_portrait.size_flags_horizontal = Control.SIZE_FILL
	dock_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dock_portrait.gui_input.connect(_dock_input)
	parent.add_child(dock_portrait)
	dock_portrait.mouse_filter = Control.MOUSE_FILTER_STOP

func _make_companion_portrait(parent: Node, dimensions: Vector2) -> void:
	companion_portrait = _portrait(str(selected_team[1 - selected_slot]), dimensions)
	companion_portrait.size_flags_horizontal = Control.SIZE_FILL
	companion_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	companion_portrait.gui_input.connect(_companion_input)
	parent.add_child(companion_portrait)
	companion_portrait.mouse_filter = Control.MOUSE_FILTER_STOP
	companion_portrait.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _build_portrait_dock(panel: PanelContainer) -> void:
	var dock: VBoxContainer = VBoxContainer.new()
	dock.add_theme_constant_override("separation", 6)
	panel.add_child(dock)
	var identity_row: HBoxContainer = HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 8)
	dock.add_child(identity_row)
	_make_dock_portrait(identity_row, Vector2(36, 40))
	var identity: VBoxContainer = VBoxContainer.new()
	identity.add_theme_constant_override("separation", 2)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity_row.add_child(identity)
	dock_name = _label("", 17)
	identity.add_child(dock_name)
	dock_role = _label("", 10, MINT)
	identity.add_child(dock_role)
	_make_companion_portrait(identity_row, Vector2(32, 40))
	companion_name = _label("", 12, MUTED)
	companion_name.custom_minimum_size.x = 62
	companion_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity_row.add_child(companion_name)
	companion_name.hide()
	_append_emergency(identity_row)
	var main_row: HBoxContainer = HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 6)
	dock.add_child(main_row)
	for ability: int in range(2):
		_append_main_power(main_row, ability, 22, 52)
	var companion_row: HBoxContainer = HBoxContainer.new()
	companion_row.add_theme_constant_override("separation", 6)
	dock.add_child(companion_row)
	for ability: int in range(2):
		_append_companion_power(companion_row, ability)

func _build_landscape_dock(panel: PanelContainer) -> void:
	var dock: VBoxContainer = VBoxContainer.new()
	dock.add_theme_constant_override("separation", 6)
	panel.add_child(dock)
	var identity: HBoxContainer = HBoxContainer.new()
	identity.add_theme_constant_override("separation", 6)
	dock.add_child(identity)
	_make_dock_portrait(identity, Vector2(48, 52))
	var name_stack: VBoxContainer = VBoxContainer.new()
	name_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_stack.add_theme_constant_override("separation", 2)
	identity.add_child(name_stack)
	dock_name = _label("", 16)
	name_stack.add_child(dock_name)
	dock_role = _label("", 10)
	name_stack.add_child(dock_role)
	dock_role.hide()
	_make_companion_portrait(identity, Vector2(45, 52))
	companion_name = _label("", 11, MUTED)
	name_stack.add_child(companion_name)
	companion_name.hide()
	for ability: int in range(2):
		_append_main_power(dock, ability, 24, 54)
	_spacer(dock)
	var powers: HBoxContainer = HBoxContainer.new()
	powers.add_theme_constant_override("separation", 4)
	dock.add_child(powers)
	for ability: int in range(2):
		_append_companion_power(powers, ability, 44)
	_append_emergency(dock)

func _power_contents(button: Button, icon_size: int, font_size: int) -> Array:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 6)
	button.add_child(margin)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var icon: Control = load("res://scripts/skill_icon.gd").new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var name_label: Label = _label("", font_size)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var target_label: Label = _label("", 11)
	target_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	target_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(target_label)
	return [icon, name_label, target_label]

func _activate_companion(ability: int) -> void:
	activate_skill((1 - selected_slot) * 2 + ability)

func _preview_companion(ability: int) -> void:
	_preview_skill((1 - selected_slot) * 2 + ability)

func _companion_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_change_hero(1)

func _activate_selected(ability: int) -> void:
	activate_skill(selected_slot * 2 + ability)

func _preview_selected(ability: int) -> void:
	_preview_skill(selected_slot * 2 + ability)

func _preview_skill(index: int) -> void:
	if is_instance_valid(battle) and is_instance_valid(battle.visual) and battle.visual.has_method("set_preview_skill"):
		battle.visual.set_preview_skill(index)

func _change_hero(direction: int) -> void:
	if selected_team.size() < 2 or screen != "battle":
		return
	selected_slot = posmod(selected_slot + direction, selected_team.size())
	_preview_skill(-1)
	_update_selected_hero()
	if not reduced_motion and is_instance_valid(dock_portrait):
		if portrait_tween != null and portrait_tween.is_running():
			portrait_tween.kill()
		dock_portrait.modulate.a = 0.3
		portrait_tween = create_tween()
		portrait_tween.tween_property(dock_portrait, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(battle):
		_on_status(battle.get_status())

func _update_selected_hero() -> void:
	var hero_id: String = str(selected_team[selected_slot])
	if is_instance_valid(dock_portrait):
		dock_portrait.set_hero(hero_id)
	dock_name.text = str(unit_info[hero_id]["name"])
	dock_role.text = str(unit_info[hero_id]["tag"])
	var companion_id: String = str(selected_team[1 - selected_slot])
	if is_instance_valid(companion_portrait):
		companion_portrait.set_hero(companion_id)
	companion_name.text = str(unit_info[companion_id]["name"]) + "  >"
	companion_portrait.tooltip_text = "Ver poderes de " + str(unit_info[companion_id]["name"])

func _dock_input(event: InputEvent) -> void:
	# Godot emulates the same mouse stream for touch. Handling both would double-switch.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			swipe_start = event.position
		else:
			_change_hero(-1 if event.position.x - swipe_start.x > 45 else 1)

func _meter(parent: Node) -> ProgressBar:
	var meter: ProgressBar = ProgressBar.new()
	meter.custom_minimum_size.y = 4
	meter.max_value = 1.0
	meter.value = 1.0
	meter.show_percentage = false
	parent.add_child(meter)
	return meter

func _resize_battle(stage: Control) -> void:
	if stage.has_method("fit_world"):
		stage.fit_world()
		return
	if not is_instance_valid(battle) or stage.size.y <= 0 or stage.size.x <= 0:
		return
	# Frame the defensive clearing more closely; arrivals enter from the canopy.
	var ratio: float = minf(stage.size.x / 690.0, stage.size.y / 630.0)
	battle.scale = Vector2.ONE * ratio
	battle.position = stage.size * 0.5 - Vector2(450, 350) * ratio
	if is_instance_valid(battle.visual):
		battle.visual.field_size = stage.size / ratio
		battle.visual.queue_redraw()

func _on_status(status: Dictionary) -> void:
	if screen != "battle":
		return
	last_status = status
	if is_instance_valid(dock_role) and selected_slot < selected_team.size() and str(selected_team[selected_slot]) == "sentinel":
		dock_role.text = "Guardia recuperándose" if bool(status.get("paladin_retreat", false)) else "Guardia %d %% · retiene %d/2" % [roundi(float(status.get("paladin_guard", 120)) / maxf(1.0, float(status.get("paladin_guard_max", 120))) * 100.0), int(status.get("blocked_enemies", 0))]
	wave_label.text = "%s · %d/%d" % [str(status.get("wave_name", "Ritual")), int(status.get("wave", 1)), int(status.get("wave_total", 3))]
	if is_instance_valid(tree_attack_label):
		tree_attack_label.text = ""
		tree_attack_label.hide()
		var buffs: Array = status.get("active_buffs", [])
		if not buffs.is_empty():
			var buff: Dictionary = buffs[0]
			var target_name: String = str(unit_info[str(selected_team[int(buff.target_slot)])]["name"]) if str(buff.target_kind) == "hero" else ("Brote N" if int(buff.target_slot) == 0 else "Brote S")
			tree_attack_label.text = "Botín activo · " + target_name + (" · %ds" % ceili(float(buff.remaining)) if buff.has("remaining") else " · %d disparos" % int(buff.get("shots_remaining", 0)))
			tree_attack_label.show()
	if is_instance_valid(emergency_button):
		var charges: int = int(status.get("tree_emergency_charges", 0))
		var cooldown: float = float(status.get("tree_emergency_cooldown", 0))
		emergency_button.text = "Árbol · %d/2" % charges if cooldown <= 0 else "Árbol · %ds" % ceili(cooldown)
		emergency_button.disabled = paused or not bool(status.get("tree_emergency_ready", false))
	_update_loot_panel(status)
	var remaining: int = ceili(float(status.get("ritual_remaining", 120)))
	timer_label.text = "%02d:%02d  ·  ×%d" % [remaining / 60, remaining % 60, int(speed)]
	if bool(status.get("cleanup_phase", false)):
		timer_label.text = "Final · ×%d" % int(speed)
	var next_sector: int = int(status.get("next_sector", -1))
	var next_kind: String = str(status.get("next_kind", ""))
	var kind_names: Dictionary = {"sprout": "Brote", "runner": "Corredor", "brute": "Demoledor", "shaman": "Chamán"}
	var priority_threat: Dictionary = status.get("priority_threat", {})
	var opportunity: String = str(status.get("opportunity", ""))
	if not priority_threat.is_empty():
		if str(priority_threat.get("action", "")) == "heal":
			objective_label.text = "Chamán · cura en %.1f s · interrumpe" % float(priority_threat.get("remaining_s", 0.0))
		else:
			var counter: String = "corta / Amparo" if "sentinel" in selected_team else "interrumpe"
			objective_label.text = "Demoledor · golpe en %.1f s · %s" % [float(priority_threat.get("remaining_s", 0.0)), counter]
	elif opportunity.begins_with("Demoledor expuesto"):
		objective_label.text = opportunity
	elif next_sector >= 0 and next_sector < 4 and not next_kind.is_empty():
		var upcoming: Dictionary = status.get("next_encounter", {})
		var next_label: String = str(upcoming.get("label", kind_names.get(next_kind, next_kind)))
		objective_label.text = "Próximo: %s · %.0f s · %s" % [next_label, float(status.get("next_spawn", 0)), ["Norte", "Este", "Sur", "Oeste"][next_sector]]
	else:
		objective_label.text = "Elimina las %d amenazas restantes" % int(status.get("enemies", 0))
	opportunity_label.hide()
	var rings: Array = status.get("rings", [1.0, 1.0, 1.0, 1.0])
	for i: int in range(mini(ring_bars.size(), rings.size())):
		ring_bars[i].value = float(rings[i])
	core_bar.value = float(status.get("core", 1.0))
	var cooldowns: Array = status.get("cooldowns", [])
	var maximums: Array = status.get("cooldown_max", [])
	var targets: Array = status.get("skill_targets", [])
	for index: int in range(4):
		var hero_id: String = str(selected_team[index / 2])
		var powers: Array = unit_info[hero_id].get("skills", [])
		var definition: Dictionary = powers[index % 2] if index % 2 < powers.size() else {}
		var cd: float = float(cooldowns[index]) if index < cooldowns.size() else 0.0
		var target: Dictionary = targets[index] if index < targets.size() else {}
		var valid: bool = bool(target.get("valid", false))
		var ready_text: String = ("LISTO" if valid else "Sin blanco") if cd <= 0 else "%.1f s" % cd
		var target_text: String = str(target.get("label", "Sin objetivo útil"))
		var name_text: String = str(definition.get("name", "Poder"))
		var disabled: bool = paused or cd > 0 or not bool(status.get("running", false))
		var tooltip: String = "%s: %s\n%s · Objetivo: %s" % [str(unit_info[hero_id]["name"]), str(definition.get("description", "")), "Recarga lista" if cd <= 0 else "Recargando", target_text]
		if index / 2 == selected_slot:
			var ability: int = index % 2
			main_skill_labels[ability].text = "[%d] %s\n%s" % [index + 1, name_text, ready_text]
			main_skill_targets[ability].text = target_text if valid else ""
			main_skill_targets[ability].visible = false
			main_skill_buttons[ability].tooltip_text = tooltip
			main_skill_buttons[ability].disabled = disabled
			var actionable: bool = valid and not disabled
			var tint: Color = GOLD if actionable else (MUTED if disabled else INK)
			main_skill_buttons[ability].add_theme_stylebox_override("normal", _box(Color("345840") if actionable else PANEL, GOLD if actionable else BORDER, 5, 8))
			main_skill_buttons[ability].add_theme_stylebox_override("hover", _box(Color("40664a") if actionable else PANEL.lightened(0.08), GOLD, 5, 8))
			main_skill_buttons[ability].add_theme_stylebox_override("pressed", _box(Color("294632") if actionable else PANEL, GOLD, 5, 8))
			main_skill_labels[ability].add_theme_color_override("font_color", tint)
			main_skill_targets[ability].add_theme_color_override("font_color", tint)
			main_skill_icons[ability].kind = str(definition.get("kind", ""))
			main_skill_icons[ability].tint = tint
			main_skill_icons[ability].queue_redraw()
			main_skill_meters[ability].value = 1.0 - cd / maxf(0.1, float(maximums[index])) if index < maximums.size() else 1.0
		else:
			var ability: int = index % 2
			companion_labels[ability].text = ("[%d] %s\n%s" if compact else "[%d] %s · %s") % [index + 1, name_text, ready_text]
			companion_buttons[ability].tooltip_text = tooltip
			companion_buttons[ability].disabled = disabled
			companion_labels[ability].add_theme_color_override("font_color", MUTED if disabled else INK)
			companion_icons[ability].kind = str(definition.get("kind", ""))
			companion_icons[ability].tint = MUTED if disabled else GOLD
			companion_icons[ability].queue_redraw()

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
				set_notice("No hay vida que restaurar en el cristal ni en las murallas vivas. No gastaste la recarga; una muralla caída no puede repararse.")
			else:
				set_notice("No hay un objetivo útil para ese poder. Espera una amenaza; no gastaste la recarga.")
	return activated

func _toggle_pause() -> void:
	if not is_instance_valid(battle):
		return
	if bool(battle.get_status().get("awaiting_choice", false)):
		return
	paused = not paused
	battle.set_paused(paused)
	if is_instance_valid(pause_button):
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
		var abandoned_record: Dictionary = battle.abort_battle() if is_instance_valid(battle) and battle.has_method("abort_battle") else {}
		var log_saved: bool = not abandoned_record.is_empty() and profile.record_combat_log(run_id, abandoned_record)
		processed_runs[run_id] = true
		show_hub("Ritual interrumpido sin recompensa. " + ("Registro local guardado." if log_saved else "No se pudo guardar el registro local."))
		dialog.queue_free())
	dialog.canceled.connect(func() -> void:
		if not was_paused and is_instance_valid(battle):
			_toggle_pause()
		dialog.queue_free())
	if compact:
		dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.popup_centered(Vector2i(mini(480, int(get_viewport_rect().size.x) - 24), 180))
	else:
		dialog.popup_centered()

func _on_result(result: Dictionary) -> void:
	if run_id in processed_runs or screen != "battle":
		return
	processed_runs[run_id] = true
	reward_message = "Entrenamiento gratuito: sin gasto ni recompensas."
	if expedition_run:
		var rewarded: bool = expedition.reward(run_id, bool(result.get("won", false)), int(result.get("completed_waves", 0)))
		reward_message = ("Victoria: +15 luz. Saldo: %d." % int(expedition.data.get("light", 0)) if bool(result.get("won", false)) else "Botín por avance: +%d luz (%d oleadas completas)." % [expedition.reward_amount_for(false, int(result.get("completed_waves", 0))), int(result.get("completed_waves", 0))]) if rewarded else "No se pudo guardar la recompensa: " + expedition.last_error
	last_result = result.duplicate(true)
	var combat_record: Dictionary = battle.get_combat_record(result) if is_instance_valid(battle) and battle.has_method("get_combat_record") else {}
	var log_saved: bool = not combat_record.is_empty() and profile.record_combat_log(run_id, combat_record)
	var result_path: String = "user://preview_lab_last_result.json" if "--capture" in OS.get_cmdline_user_args() else "user://lab_last_result.json"
	var result_file: FileAccess = FileAccess.open(result_path, FileAccess.WRITE)
	var result_saved: bool = result_file != null
	if result_saved:
		result_file.store_string(JSON.stringify({"team": selected_team.duplicate(), "formation": formation.duplicate(), "talents": talents.duplicate(), "equipment": equipment.duplicate(), "expedition": expedition_run, "defense_mode": defense_mode, "seed": run_seed, "combat_log_saved": log_saved, "combat_log_schema_version": ProfileStore.COMBAT_LOG_SCHEMA_VERSION, "result": result.duplicate(true)}, "\t"))
		result_file.flush()
		result_saved = result_file.get_error() == OK
		result_file.close()
	show_result(result, result_saved and log_saved)

func show_result(result: Dictionary, recorded: bool) -> void:
	last_result_saved = recorded
	_clear_screen()
	_set_full_bleed(false)
	notice_label.show()
	global_header.show()
	screen = "result"
	var holder: Control
	if compact:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		holder = scroll
	else:
		holder = CenterContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(holder)
	var card: VBoxContainer = _panel(holder, 0 if compact else 680)
	card.get_parent().size_flags_vertical = Control.SIZE_FILL if compact else Control.SIZE_SHRINK_CENTER
	var won: bool = bool(result.get("won", false))
	card.add_child(_label("INCURSIÓN COMPLETADA" if won else "EL ÁRBOL CAYÓ", 13, MINT if won else GOLD))
	card.add_child(_paragraph("El bosque resiste." if won else "Una nueva build. Otro intento.", 26 if compact else 32, INK))
	card.add_child(_paragraph("Derrotaste las tres oleadas y sus últimos refuerzos." if won else "Revisa tu equipo y guarda los poderes para cuando se acumulen las amenazas.", 16))
	var elapsed: int = int(result.get("elapsed", 0.0))
	card.add_child(_paragraph("%d enemigos vencidos    ·    %02d:%02d de defensa" % [int(result.get("kills", 0)), elapsed / 60, elapsed % 60], 18))
	card.add_child(_paragraph("%d poderes usados   ·   %d bajas con poderes   ·   %d %% de cristal" % [int(result.get("abilities_used", 0)), int(result.get("skill_kills", 0)), int(float(result.get("core", 1.0)) * 100.0)], 15, MINT))
	var sector_damage: Array = result.get("damage_by_sector", [])
	if sector_damage.size() == 4:
		card.add_child(_paragraph("Daño recibido por frente · Norte %d · Este %d · Sur %d · Oeste %d" % [roundi(float(sector_damage[0])), roundi(float(sector_damage[1])), roundi(float(sector_damage[2])), roundi(float(sector_damage[3]))], 14, INK))
	if result.has("damage_prevented") or result.has("healing_effective"):
		card.add_child(_paragraph("Daño útil: %d · Vida efectiva: %d · Daño evitado: %d" % [roundi(float(result.get("damage_useful", 0))), roundi(float(result.get("healing_effective", 0))), roundi(float(result.get("damage_prevented", 0)))], 14, MINT))
	card.add_child(_paragraph("Interrupciones efectivas: %d · Amparos perfectos: %d · Combos: %d" % [int(result.get("interrupts_confirmed", 0)), int(result.get("perfect_blocks", 0)), int(result.get("combo_hits", 0))], 14, MINT))
	card.add_child(_paragraph("Emergencia del árbol: %d usos · %d de daño real" % [int(result.get("tree_shots", 0)), roundi(float(result.get("tree_damage_real", 0)))], 14, MINT))
	card.add_child(_paragraph("Brotes defensores: %d disparos · %d de daño real" % [int(result.get("addon_shots", 0)), roundi(float(result.get("addon_damage_real", 0)))], 14, MINT))
	card.add_child(_paragraph(reward_message, 16, GOLD))
	card.add_child(_paragraph("Defensa: solo árbol (experimental)" if str(result.get("defense_mode", "wall")) == "tree" else "Defensa: anillo por sectores", 14, MUTED))
	card.add_child(_button("REINTENTAR CON ESTA BUILD", start_run, true))
	card.add_child(_button("VOLVER A MI ÁRBOL  >", show_hub, true))
	card.add_child(_paragraph("Prueba otro talento o pareja de guardianes. Cada poder debería cambiar una decisión durante la defensa. Arte, nombres y balance provisionales.", 13))
	_refresh_wallet()
	set_notice("Última prueba guardada en este equipo. Semilla fija: %d; puedes comparar builds." % run_seed if recorded else "Prueba terminada. No se pudo guardar el último resultado; puedes seguir jugando.")
	_reveal_screen()

func _show_help() -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = "Primera incursión · cómo jugar"
	dialog.dialog_text = "PREPARA TU DEFENSA\nElige dos guardianes, talentos, equipo y dos brotes separados.\nLos guardianes permanecen dentro del árbol y atacan solos.\n\nELIGE EL MOMENTO\nActiva sus poderes; el objetivo se elige automáticamente.\n1–4: poderes. Q/E o retrato: cambiar aliado. Espacio: pausa.\n\nEMERGENCIA DEL ÁRBOL\nBotón Árbol o R: empuja e interrumpe a los enemigos cercanos.\nUna carga inicial y otra al limpiar la segunda oleada; máximo\ndos usos y 45 s de recarga. No consume sin enemigos cercanos.\nArrastra / WASD: cámara. Centrar o F: volver al árbol.\n\nBOTÍN\nAl limpiar las dos primeras oleadas puedes asignar una mejora\ntemporal a un guardián o brote. No cuesta luz.\nEntrenar es gratis y no da recompensas. Incursión: 15 luz por\nvictoria; derrota: 2 por oleada completada. Progreso local."

	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	if compact:
		dialog.dialog_text = "Derrota tres oleadas y elimina sus últimos refuerzos. El reloj no concede la victoria: el árbol debe seguir vivo.\n\nAtaques normales automáticos. Tú activas los poderes; el juego elige su objetivo.\n\nToca el retrato del compañero o desliza el principal para cambiar de guardián.\n\nLos brotes del árbol disparan solos dentro de su zona. La emergencia del árbol tiene como máximo dos usos. El Paladín protege el núcleo y recupera su guardia sin abandonar su puesto.\n\nAnticipa golpes, interrumpe curaciones y combina raíces con estallido. En Menú puedes pausar o volver al equipo."
		dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.popup_centered(Vector2i(mini(500, int(get_viewport_rect().size.x) - 24), mini(560, int(get_viewport_rect().size.y) - 24)))
	else:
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
		KEY_Q: _change_hero(-1)
		KEY_E: _change_hero(1)
		KEY_R: _cast_emergency()
		KEY_F, KEY_HOME:
			if is_instance_valid(arena_camera): arena_camera.center_view()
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
	if is_instance_valid(battle):
		battle.set_process(false)
	for frame: int in range(3):
		await get_tree().process_frame
	if not is_instance_valid(battle) or not is_instance_valid(battle.visual):
		push_error("No se pudo conservar la batalla para la captura visual.")
		get_tree().quit(1)
		return
	battle.set_process(false)
	battle._spawn_enemy(false, "brute", 0, 1)
	var capture_brute: Dictionary = battle.enemies[-1]
	capture_brute["distance"] = 50.0
	battle._begin_enemy_threat(capture_brute, "windup", 0.6)
	battle._refresh_skill_targets(0.0, true)
	battle._emit_status()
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
