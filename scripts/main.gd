extends Control
## UI, navegación y coordinación. Las reglas del combate viven en battle.gd.

const ProfileStore = preload("res://scripts/profile_store.gd")
const L10nScript = preload("res://scripts/l10n.gd")
const CombatOnboardingScript = preload("res://scripts/combat_onboarding.gd")
const INK: Color = Color("f2ecd9")
const MUTED: Color = Color("c2b59b")
const MINT: Color = Color("8fb69c")
const GOLD: Color = Color("dec18a")
const PANEL: Color = Color("302d27")
const BORDER: Color = Color("706449")
const SANCTUARY_ORDER := ["glade", "autumn"]
const SANCTUARY_CATALOG: Dictionary = {
	"glade": {
		"id": "glade",
		"title": "Santuario del Claro",
		"modifier": "Horda del claro",
		"description": "Tres capítulos con frentes alternados y el Guardián de la Raíz.",
		"boss_name": "Guardián de la Raíz",
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json"
	},
	"autumn": {
		"id": "autumn",
		"title": "Santuario de Otoño",
		"modifier": "Senderos cruzados",
		"description": "Rutas de ataque cruzadas y el Ciervo de Ceniza.",
		"boss_name": "Ciervo de Ceniza",
		"scenario_id": "iteration_16_autumn",
		"scenario_file": "res://data/scenarios/iteration_16_autumn.json"
	}
}
var unit_info: Dictionary = {}
var unit_info_source: Dictionary = {}
var expedition: RefCounted
var equipment: Dictionary = {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
var hub_page: String = "tree"
var reward_message: String = ""
var selected_sanctuary_id: String = "glade"
var active_sanctuary_id: String = "glade"
var defense_mode: String = "tree"
var deployment_mode: String = "defender"
var runtime_profile_id: String = "squad14"
const TREE_CONTROL_PROFILE_IDS: Array[String] = ["tree_command_20", "combat_29"]
var combat_profile_id: String = "tree_command_20"
var guardian_capacity: int = 2
var selected_roster: Array[Dictionary] = []
var arena_camera: Control
var tree_attack_label: Label
var hub_message: String = ""
var hub_ui: RefCounted
var tree_addons: bool = true
var addon_loadout: Array = ["thorn", "thorn"]
var emergency_button: Button
var loot_panel: PanelContainer
var loot_label: Label
var loot_target_buttons: Array[Button] = []
var loot_skip_button: Button
var shown_loot_id: int = -1
var run_hud: Control
var run_choice_panel: Control
var combat_onboarding: Control
var combat_onboarding_suppressed: bool = false
var run_pause_overlay: Control
var run_pause_sound_button: Button
var run_pause_motion_button: Button
var run_pause_contrast_button: Button
var run_pause_build_panel: Control
var run_pause_build_content: VBoxContainer
var run_pause_build_button: Button
var run_pause_menu_scroll: ScrollContainer
var run_pause_menu_panel: PanelContainer
var run_hud_selected_instance_id: String = ""
var run_choice_announced_id: String = ""
var run_item_snapshot: Dictionary = {}
var run_upgrade_events: Array[Dictionary] = []
var run_upgrade_event_keys: Dictionary = {}
var run_progression_summary: Dictionary = {}

var profile: RefCounted
var selected_team: Array = []
var battle: Variant = null
var run_id: String = ""
var run_seed: int = 42
var screen: String = "hub"
var paused: bool = false
var loot_pause_active: bool = false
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
var core_health_label: Label
var skill_buttons: Array[Button] = []
var sector_buttons: Array[Button] = []
var pause_button: Button
var last_status: Dictionary = {}
var last_result: Dictionary = {}
var last_result_saved: bool = false
var last_reward_lines: Array[String] = []
var last_reward_total: int = -1
var last_loot_drops: Array[Dictionary] = []
var audio: Variant = null
var hub_world: Variant = null
var muted: bool = false
var reduced_motion: bool = false
var high_contrast: bool = false
var sfx_volume: int = 80
var experimental_combat_29: bool = false
var language: String = "es"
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
var roster_signature_buttons: Array[Button] = []
var roster_signature_labels: Array[Label] = []
var roster_signature_badges: Array[Label] = []
var roster_signature_meters: Array[ProgressBar] = []
var roster_signature_icons: Array[Control] = []
var roster_signature_ids: Array[String] = []
var roster_signature_details: Array[Label] = []
var talents: Dictionary = {"archer": "precision", "mage": "roots", "sentinel": "shield"}
const TALENT_OPTIONS: Dictionary = {
	"archer": [["precision", "Precisión"], ["volley", "Descarga"]],
	"mage": [["roots", "Raíces persistentes"], ["burst", "Estallido intenso"]],
	"sentinel": [["shield", "Amparo firme"], ["repair", "Savia restauradora"]]
}

func _ready() -> void:
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	var seed_option: Dictionary = _command_line_seed_option()
	unit_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	unit_info_source = unit_info.duplicate(true)
	expedition = load("res://scripts/expedition_store.gd").new("user://preview_expedition_profile.json" if capture else "user://expedition_profile.json")
	if expedition.has_method("finalize_migration") and bool(expedition.get("migration_pending")):
		if not expedition.finalize_migration():
			set_meta("expedition_migration_error", str(expedition.get("last_error")))
	_sync_sanctuary_selection()
	# Battle's old preset adapter stays neutral. The actual combat snapshot is item based.
	equipment = {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
	profile = ProfileStore.new("user://preview_lab_profile.json" if capture else "user://lab_profile.json")
	if not capture and profile.migration_pending and not profile.migration_payload.is_empty():
		var source_version: int = int(profile.migration_payload.get("version", ProfileStore.LEGACY_SCHEMA_VERSION))
		var source_id: String = "profile:%s:v%d" % [profile.save_path, source_version]
		if expedition.migrate_legacy_profile(source_id, profile.migration_payload):
			if not profile.save_profile():
				profile.read_only = true
				profile.last_error = "La copia anterior sigue protegida: " + profile.last_error
		else:
			profile.read_only = true
			profile.last_error = "No se completó la importación de progreso. " + expedition.last_error
	if capture:
		profile.data = profile.default_profile()
	run_seed = int(seed_option.get("value", 42))
	selected_team = profile.data["team"].duplicate()
	if capture:
		selected_team = ["sentinel", "archer"]
		profile.data["unlocked"] = ["archer", "mage", "sentinel"]
	else:
		profile.ensure_iteration14_squad_guardian()
	profile.ensure_roster_instances()
	if selected_team.is_empty() or selected_team.size() > ProfileStore.KNOWN_DEFINITIONS.size():
		selected_team = ["archer", "mage"]
	formation.merge(profile.data.get("formation", {}), true)
	talents.merge(profile.data.get("talents", {}), true)
	defense_mode = "tree"
	var stored_addons: Variant = profile.data.get("addon_loadout", ["thorn", "thorn"])
	if stored_addons is Array and stored_addons.size() == 2:
		for slot: int in range(2):
			addon_loadout[slot] = str(stored_addons[slot]) if str(stored_addons[slot]) in ["thorn", "frost", "empty"] else "thorn"
	tree_addons = bool(profile.data.get("tree_addons", true))
	get_window().title = str(ProjectSettings.get_setting("application/config/name", "Mundo Momoi"))
	RenderingServer.set_default_clear_color(Color("0c1728"))
	audio = load("res://scripts/game_audio.gd").new()
	add_child(audio)
	var hub_settings: Dictionary = expedition.hub_settings()
	muted = bool(hub_settings.get("muted", false))
	reduced_motion = bool(hub_settings.get("reduced_motion", false))
	high_contrast = bool(hub_settings.get("high_contrast", false))
	sfx_volume = int(hub_settings.get("sfx_volume", 80))
	experimental_combat_29 = bool(hub_settings.get("experimental_combat_29", false))
	language = L10nScript.normalize(str(hub_settings.get("language", "es")))
	_apply_combat_profile_choice()
	L10nScript.install(language)
	_localize_content()
	if capture:
		muted = true
	audio.set_muted(muted)
	audio.set_sfx_volume(sfx_volume)
	viewport_adapter = load("res://scripts/viewport_adapter.gd").new()
	add_child(viewport_adapter)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches", true)):
		reduced_motion = true
	_detect_layout()
	_build_theme()
	_build_shell()
	var startup_message: String = profile.last_error
	if startup_message.is_empty() and bool(expedition.get("read_only")):
		startup_message = str(expedition.get("last_error"))
	if startup_message.is_empty() and has_meta("expedition_migration_error"):
		startup_message = str(get_meta("expedition_migration_error"))
	show_hub(startup_message)
	get_viewport().size_changed.connect(_queue_layout_refresh)
	if capture and not ("--capture-hold" in OS.get_cmdline_user_args()):
		# `--capture-hold` conserva los perfiles de captura pero deja el recorrido en manos
		# de un fixture externo, que decide qué estados fotografiar.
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
	_resize_pause_menu()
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
	balance_label = _label("DEFENSA DEL ÁRBOL", 11, GOLD)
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
	button.custom_minimum_size = Vector2(54 if _narrow_portrait() else 62, 44)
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
		if compact:
			popup.add_item("Reanudar" if paused else "Pausar", 0)
		popup.add_item("Velocidad ×1" if speed > 1 else "Velocidad ×2", 1)
	popup.add_item("Sonido: no" if muted else "Sonido: sí", 2)
	popup.add_item("Movimiento: mínimo" if reduced_motion else "Movimiento: suave", 3)
	popup.add_check_item("Alto contraste", 11)
	popup.set_item_checked(popup.get_item_index(11), high_contrast)
	popup.add_item("Volumen: %d%%" % sfx_volume, 7)
	popup.add_item("Cómo jugar", 4)
	if not in_battle:
		popup.add_separator()
		popup.add_item("Exportar progreso…", 8)
		popup.add_item("Importar progreso…", 9)
		popup.add_item(_language_menu_text(), 10)
	if in_battle:
		popup.add_separator()
		popup.add_item("Centrar arena", 6)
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
		6:
			if is_instance_valid(arena_camera): arena_camera.center_view()
		7: _cycle_sfx_volume()
		8: _export_progress_dialog()
		9: _import_progress_dialog()
		10: _cycle_language()
		11: _toggle_high_contrast()

func _narrow_portrait() -> bool:
	return compact and portrait and get_viewport_rect().size.x < 380.0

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
		button.add_theme_color_override("font_pressed_color", Color("132136"))
		button.add_theme_color_override("font_focus_color", Color("132136"))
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
	combat_onboarding = null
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
	dock_name = null
	dock_role = null
	companion_name = null
	roster_signature_buttons.clear()
	roster_signature_labels.clear()
	roster_signature_badges.clear()
	roster_signature_meters.clear()
	roster_signature_icons.clear()
	roster_signature_ids.clear()
	roster_signature_details.clear()
	emergency_button = null
	loot_panel = null
	loot_label = null
	run_hud = null
	run_choice_panel = null
	run_pause_overlay = null
	run_pause_sound_button = null
	run_pause_motion_button = null
	run_pause_build_panel = null
	run_pause_build_content = null
	run_pause_build_button = null
	run_pause_menu_scroll = null
	run_pause_menu_panel = null
	loot_pause_active = false
	objective_label = null
	opportunity_label = null
	tree_attack_label = null
	skill_buttons.clear()
	ring_bars.clear()
	sector_buttons.clear()
	skill_meters.clear()

func _refresh_wallet() -> void:
	balance_label.text = L10nScript.t("%d LUZ") % int(expedition.data.get("light", 0))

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

func _begin_mode(_is_expedition: bool = false) -> void:
	# Internal adapter for old callers; the player has one route: Defender.
	start_run()


func _sanctuary_definition(sanctuary_id: String = "") -> Dictionary:
	var requested_id: String = sanctuary_id if not sanctuary_id.is_empty() else active_sanctuary_id
	var raw: Variant = SANCTUARY_CATALOG.get(requested_id, SANCTUARY_CATALOG["glade"])
	return raw.duplicate(true) if raw is Dictionary else {}


func _sanctuary_state() -> Dictionary:
	if expedition != null and expedition.has_method("get_sanctuary_state"):
		var raw: Variant = expedition.call("get_sanctuary_state")
		if raw is Dictionary:
			return raw.duplicate(true)
	return {"selected_id": "glade", "unlocked_ids": ["glade"], "completed_ids": []}


func _sync_sanctuary_selection() -> void:
	var state: Dictionary = _sanctuary_state()
	var unlocked: Variant = state.get("unlocked_ids", ["glade"])
	var requested_id: String = str(state.get("selected_id", selected_sanctuary_id))
	if not SANCTUARY_CATALOG.has(requested_id) or not unlocked is Array or requested_id not in unlocked:
		requested_id = "glade"
	selected_sanctuary_id = requested_id
	active_sanctuary_id = requested_id


func get_sanctuary_options() -> Array[Dictionary]:
	var state: Dictionary = _sanctuary_state()
	var unlocked: Variant = state.get("unlocked_ids", ["glade"])
	var completed: Variant = state.get("completed_ids", [])
	var selected_id: String = str(state.get("selected_id", selected_sanctuary_id))
	if not SANCTUARY_CATALOG.has(selected_id) or not unlocked is Array or selected_id not in unlocked:
		selected_id = "glade"
	selected_sanctuary_id = selected_id
	var options: Array[Dictionary] = []
	for sanctuary_id: String in SANCTUARY_ORDER:
		var option: Dictionary = _sanctuary_definition(sanctuary_id)
		var is_unlocked: bool = unlocked is Array and sanctuary_id in unlocked
		option["unlocked"] = is_unlocked
		option["completed"] = completed is Array and sanctuary_id in completed
		option["selected"] = sanctuary_id == selected_id
		option["locked_reason"] = "Vence al Guardián de la Raíz para desbloquearlo." if not is_unlocked else ""
		options.append(option)
	return options


func select_sanctuary(sanctuary_id: String) -> bool:
	if not SANCTUARY_CATALOG.has(sanctuary_id) or expedition == null or not expedition.has_method("select_sanctuary"):
		return false
	if not bool(expedition.call("select_sanctuary", sanctuary_id)):
		if is_instance_valid(notice_label):
			set_notice("Ese santuario todavía no está disponible.")
		return false
	selected_sanctuary_id = sanctuary_id
	if screen == "hub":
		var title: String = str(_sanctuary_definition(sanctuary_id).get("title", "Santuario"))
		show_hub(L10nScript.t("Santuario seleccionado: %s.") % title)
	return true


func _scenario_file() -> String:
	return str(_sanctuary_definition().get("scenario_file", "res://data/scenarios/iteration_16_horde.json"))


func _is_defender_run() -> bool:
	# Legacy UI/input branches call this adapter; only the unified Defender run can enter combat.
	return screen == "battle" and not run_id.is_empty()


func _guardian_capacity_for(_mode: String = "", _requested_profile_id: String = "") -> int:
	return mini(ProfileStore.MAX_ROSTER_SIZE, get_eligible_guardian_count())


func get_guardian_capacity() -> int:
	return _guardian_capacity_for()


func get_eligible_guardian_count() -> int:
	if profile == null:
		return selected_roster.size()
	var instances: Variant = profile.data.get("roster_instances", [])
	return instances.size() if instances is Array else 0


func _post_id_for_sector(sector: int) -> String:
	return ["north", "east", "south", "west"][clampi(sector, 0, 3)]


func _roster_for_run() -> Array[Dictionary]:
	var roster: Array[Dictionary] = profile.active_roster_for(selected_team, {})
	for index: int in range(roster.size()):
		var definition_id: String = str(roster[index].get("definition_id", ""))
		# Compatibility data for the old battle adapter; positions are assigned automatically.
		roster[index]["post_id"] = _post_id_for_sector(index)
		roster[index]["signature_ability_id"] = str(unit_info.get(definition_id, {}).get("signature_ability_id", profile.signature_for(definition_id)))
	return roster


func _persist_roster_configuration() -> bool:
	if selected_team.is_empty() or profile.read_only:
		return true
	var roster: Array[Dictionary] = _roster_for_run()
	return profile.set_active_roster(roster, get_guardian_capacity(), ProfileStore.MAX_ROSTER_SIZE)

func _set_addon(slot: int, kind: String) -> void:
	if slot < 0 or slot >= 2 or kind not in ["thorn", "frost", "empty"]: return
	addon_loadout[slot] = kind
	show_hub("El apoyo del árbol está preparado.")

func _inventory_transaction_id(kind: String) -> String:
	return "%s:%d:%d" % [kind, Time.get_ticks_usec(), randi()]

func _equip_item(hero_id: String, slot_id: String, instance_id: String) -> void:
	var response: Dictionary = expedition.equip_item(hero_id, slot_id, instance_id, _inventory_transaction_id("equip"))
	if not bool(response.get("accepted", false)):
		show_hub(str(expedition.get("last_error")))
		return
	inspected_hero = hero_id
	show_hub("Pieza equipada. El cambio se aplicará en la próxima defensa.")

func _sell_item(instance_id: String) -> void:
	var response: Dictionary = expedition.sell_item(instance_id, _inventory_transaction_id("sell"))
	if not bool(response.get("accepted", false)):
		show_hub(str(expedition.get("last_error")))
		return
	show_hub(L10nScript.t("Pieza vendida · +%d luz.") % int(response.get("proceeds", 0)))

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

func _set_talent(index: int, unit_id: String) -> void:
	talents[unit_id] = str(TALENT_OPTIONS[unit_id][index][0])
	var hero_talents: Array = unit_info[unit_id].get("talents", [])
	var talent_name: String = str(hero_talents[index].get("name", TALENT_OPTIONS[unit_id][index][1])) if index < hero_talents.size() else str(TALENT_OPTIONS[unit_id][index][1])
	show_hub(L10nScript.t("Talento elegido: %s. Compara su efecto en la próxima defensa.") % talent_name)

func _toggle_sound() -> void:
	muted = not muted
	audio.set_muted(muted)
	if is_instance_valid(sound_button):
		sound_button.text = "Sonido: no" if muted else "Sonido: sí"
	if is_instance_valid(run_pause_sound_button):
		run_pause_sound_button.text = "Sonido: no" if muted else "Sonido: sí"
	_persist_hub_settings()

func _toggle_motion() -> void:
	if transition_tween != null and transition_tween.is_running():
		transition_tween.kill()
	reduced_motion = not reduced_motion
	if portrait_tween != null and portrait_tween.is_running():
		portrait_tween.kill()
	if is_instance_valid(dock_portrait):
		dock_portrait.modulate = Color.WHITE
	if is_instance_valid(motion_button):
		motion_button.text = "Movimiento: mínimo" if reduced_motion else "Movimiento: suave"
	if is_instance_valid(run_pause_motion_button):
		run_pause_motion_button.text = "Movimiento: mínimo" if reduced_motion else "Movimiento: suave"
	for world: Variant in [battle, hub_world]:
		if is_instance_valid(world):
			world.set_reduced_motion(reduced_motion)
	content.modulate = Color.WHITE
	_persist_hub_settings()

func _toggle_high_contrast() -> void:
	high_contrast = not high_contrast
	if is_instance_valid(run_pause_contrast_button):
		run_pause_contrast_button.text = "Contraste: alto" if high_contrast else "Contraste: normal"
	for world: Variant in [battle]:
		if is_instance_valid(world):
			world.set_high_contrast(high_contrast)
	_persist_hub_settings()

func _toggle_experimental_combat_29() -> void:
	experimental_combat_29 = not experimental_combat_29
	_apply_combat_profile_choice()
	_persist_hub_settings()
	set_notice(L10nScript.t("Combate experimental 29: %s") % L10nScript.t("activado" if experimental_combat_29 else "desactivado"))


## El interruptor del refugio decide qué perfil de combate arranca la próxima defensa.
## combat_29 sólo cambia el ataque del árbol; el resto del guardado sigue intacto.
func _apply_combat_profile_choice() -> void:
	combat_profile_id = "combat_29" if experimental_combat_29 else "tree_command_20"


func _persist_hub_settings() -> void:
	if expedition == null or not expedition.has_method("set_hub_setting"):
		return
	expedition.set_hub_setting("muted", muted)
	expedition.set_hub_setting("reduced_motion", reduced_motion)
	expedition.set_hub_setting("high_contrast", high_contrast)
	expedition.set_hub_setting("sfx_volume", sfx_volume)
	expedition.set_hub_setting("language", language)
	expedition.set_hub_setting("experimental_combat_29", experimental_combat_29)


func _cycle_sfx_volume() -> void:
	_set_sfx_volume((sfx_volume + 10) % 110)


func _set_sfx_volume(value: int) -> void:
	sfx_volume = clampi(value, 0, 100)
	if is_instance_valid(audio):
		audio.set_sfx_volume(sfx_volume)
	_persist_hub_settings()
	set_notice(L10nScript.t("Volumen de efectos: %d%%") % sfx_volume)


func _language_menu_text() -> String:
	return L10nScript.t("Idioma: %s") % L10nScript.language_name(language)


func _cycle_language() -> void:
	language = "en" if language == "es" else "es"
	L10nScript.install(language)
	_localize_content()
	_persist_hub_settings()
	if screen == "hub":
		show_hub()
	else:
		set_notice(L10nScript.t("Idioma aplicado: %s. Se verá completo al volver al refugio.") % L10nScript.language_name(language))


func build_progress_payload() -> Dictionary:
	return {"format": "momoi-progress", "format_version": 1, "exported_at": int(Time.get_unix_time_from_system()), "expedition": expedition.export_payload(), "profile": profile.export_payload()}


func export_progress_to(path: String) -> Dictionary:
	if path.strip_edges().is_empty():
		return {"accepted": false, "reason": "Ruta vacía."}
	var payload: Dictionary = build_progress_payload()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"accepted": false, "reason": "No se pudo escribir el archivo."}
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return {"accepted": false, "reason": "No se pudo completar el archivo."}
	return {"accepted": true, "path": path}


func validate_progress_payload(payload: Variant) -> bool:
	if not payload is Dictionary:
		return false
	if str((payload as Dictionary).get("format", "")) != "momoi-progress" or int((payload as Dictionary).get("format_version", -1)) != 1:
		return false
	if not expedition.validate_payload((payload as Dictionary).get("expedition", null)):
		return false
	return profile.validate_payload((payload as Dictionary).get("profile", null))


func import_progress_from(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"accepted": false, "reason": "El archivo no existe."}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not validate_progress_payload(parsed):
		return {"accepted": false, "reason": "El archivo no es un progreso Momoi válido."}
	var payload: Dictionary = parsed
	if not expedition.import_payload(payload.get("expedition", null)):
		return {"accepted": false, "reason": expedition.last_error}
	if not profile.import_payload(payload.get("profile", null)):
		return {"accepted": false, "reason": profile.last_error}
	selected_team = profile.data["team"].duplicate()
	_sync_sanctuary_selection()
	var imported_hub: Dictionary = expedition.hub_settings()
	muted = bool(imported_hub.get("muted", muted))
	reduced_motion = bool(imported_hub.get("reduced_motion", reduced_motion))
	high_contrast = bool(imported_hub.get("high_contrast", high_contrast))
	sfx_volume = int(imported_hub.get("sfx_volume", sfx_volume))
	language = L10nScript.normalize(str(imported_hub.get("language", language)))
	L10nScript.install(language)
	_localize_content()
	if is_instance_valid(audio):
		audio.set_muted(muted)
		audio.set_sfx_volume(sfx_volume)
	return {"accepted": true, "path": path}


func _export_progress_dialog() -> void:
	if OS.has_feature("web"):
		set_notice("La exportación de progreso está disponible en la versión de escritorio.")
		return
	var dialog: FileDialog = FileDialog.new()
	dialog.title = "Exportar progreso"
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json;Progreso de Mundo Momoi"])
	dialog.current_file = "momoi-progreso.json"
	dialog.file_selected.connect(_on_export_file_selected)
	add_child(dialog)
	dialog.popup_centered_ratio(0.6)


func _on_export_file_selected(path: String) -> void:
	var response: Dictionary = export_progress_to(path)
	set_notice("Progreso exportado." if bool(response.get("accepted", false)) else "No se exportó el progreso: " + str(response.get("reason", "")))


func _import_progress_dialog() -> void:
	if OS.has_feature("web"):
		set_notice("La importación de progreso está disponible en la versión de escritorio.")
		return
	var dialog: FileDialog = FileDialog.new()
	dialog.title = "Importar progreso"
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json;Progreso de Mundo Momoi"])
	dialog.file_selected.connect(_on_import_file_selected)
	add_child(dialog)
	dialog.popup_centered_ratio(0.6)


func _on_import_file_selected(path: String) -> void:
	var response: Dictionary = import_progress_from(path)
	if bool(response.get("accepted", false)):
		show_hub("Progreso importado. Revisa el refugio antes de defender.")
	else:
		set_notice("No se importó el progreso: " + str(response.get("reason", "")))


func _on_evolution_unlocked(evolution_name: String) -> void:
	if is_instance_valid(run_hud) and run_hud.has_method("show_banner"):
		run_hud.call("show_banner", "Evolución · " + evolution_name, 2.2)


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
	elif kind in ["boss_warning", "boss_telegraph", "boss_phase"]:
		cue = "boss"
	elif kind == "boss_defeated":
		cue = "win"
	elif kind == "evolution":
		cue = "evolution"
	audio.play_cue(cue)
	if kind == "ring":
		set_notice("Una muralla cayó. El cristal queda expuesto en ese frente.")
	elif kind == "wave":
		set_notice("Nueva fase: observa los encuentros y reserva tus poderes para una ventana útil.")

func _toggle_unit(unit_id: String) -> void:
	var next_team: Array = selected_team.duplicate()
	var previous_team: Array = selected_team.duplicate()
	if unit_id in next_team:
		next_team.erase(unit_id)
	else:
		next_team.append(unit_id)
	var capacity: int = get_guardian_capacity()
	if unit_id in next_team and next_team.size() < 2:
		set_notice("Defender requiere al menos dos guardianes preparados.")
		return
	if next_team.size() > capacity:
		set_notice(L10nScript.t("Puedes preparar hasta %d guardian%s.") % [capacity, "es" if capacity != 1 else ""])
		return
	selected_team = next_team
	if not _persist_roster_configuration():
		selected_team = previous_team
		set_notice("No se guardó el roster. " + profile.last_error)
		return
	show_hub()

func start_run() -> void:
	_sync_sanctuary_selection()
	deployment_mode = "defender"
	runtime_profile_id = "squad14"
	defense_mode = "tree"
	guardian_capacity = get_guardian_capacity()
	if selected_team.size() < 2 or selected_team.size() > guardian_capacity:
		set_notice("Prepara dos o tres guardianes antes de Defender.")
		return
	selected_roster = _roster_for_run()
	if selected_roster.size() != selected_team.size():
		set_notice("No pude resolver todas las instancias del roster. Se conservó el perfil y no inició la partida.")
		return
	var previous_profile: Dictionary = profile.data.duplicate(true)
	profile.data["team"] = selected_team.duplicate()
	profile.data["talents"] = talents.duplicate()
	profile.data["tree_addons"] = tree_addons
	profile.data["addon_loadout"] = addon_loadout.duplicate()
	if not profile.read_only:
		if not profile.set_active_roster(selected_roster, guardian_capacity, ProfileStore.MAX_ROSTER_SIZE):
			profile.data = previous_profile
			set_notice("No se pudo guardar el equipo preparado. " + profile.last_error)
			return
	else:
		# A protected save can still play from in-memory configuration without replacing its source.
		profile.data["active_roster"] = selected_roster.duplicate(true)
	_clear_screen()
	global_header.hide()
	screen = "battle"
	paused = false
	loot_pause_active = false
	speed = 1.0
	selected_slot = 0
	run_hud_selected_instance_id = str(selected_roster[0].get("roster_instance_id", "")) if not selected_roster.is_empty() else ""
	run_upgrade_events.clear()
	run_upgrade_event_keys.clear()
	run_progression_summary.clear()
	run_choice_announced_id = ""
	combat_onboarding_suppressed = false
	var seed_option: Dictionary = _command_line_seed_option()
	var capture_mode: bool = "--capture" in OS.get_cmdline_user_args()
	run_seed = int(seed_option.get("value", 42)) if bool(seed_option.get("provided", false)) or capture_mode else randi()
	run_id = "%d-%d" % [Time.get_ticks_usec(), randi()]
	run_item_snapshot = expedition.build_run_snapshot(selected_roster) if expedition.has_method("build_run_snapshot") else {}
	_build_battle_ui()

func _command_line_seed_option() -> Dictionary:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(args.size()):
		var argument: String = str(args[index])
		var value: String = ""
		if argument.begins_with("--seed="):
			value = argument.trim_prefix("--seed=")
		elif argument == "--seed" and index + 1 < args.size():
			value = str(args[index + 1])
		if not value.is_empty():
			if value.is_valid_int():
				return {"provided": true, "value": int(value)}
			return {"provided": false, "value": 42}
	return {"provided": false, "value": 42}

func _build_battle_ui(existing_battle: Variant = null) -> void:
	_set_full_bleed(true)
	notice_label.hide()
	global_header.hide()
	var reuse: bool = is_instance_valid(existing_battle)
	var stage: Control = Control.new()
	stage.name = "DefenderStage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(stage)
	var arena: Control = load("res://scripts/arena_camera.gd").new()
	arena.name = "ArenaCamera"
	arena_camera = arena
	arena.clip_contents = true
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arena.custom_minimum_size.y = 240 if portrait else (0 if compact else 280)
	stage.add_child(arena)
	arena.connect("guardian_selected", _on_arena_guardian_selected)
	battle = existing_battle if reuse else load("res://scripts/battle.gd").new()
	arena.add_child(battle)
	arena.bind_world(battle, true)
	arena.resized.connect(_resize_battle.bind(arena))
	if not reuse:
		battle.connect("status_changed", _on_status)
		battle.connect("battle_finished", _on_result)
		battle.connect("feedback", _on_game_feedback)
		battle.connect("evolution_unlocked", _on_evolution_unlocked)
		battle.setup(_battle_config_for_run())
		if not battle.content_valid:
			show_hub(L10nScript.t("No se pudo iniciar la defensa: ") + "; ".join(battle.content_errors))
			return
		run_seed = int(battle.combat_seed)
		battle.set_reduced_motion(reduced_motion)
		battle.set_high_contrast(high_contrast)
	_install_run_progression_ui(stage)
	_install_combat_onboarding(stage)
	_sync_run_selected_guardian()
	if not reuse:
		battle.start_battle()
	_resize_battle.call_deferred(arena)
	_on_status(battle.get_status())
	_reveal_screen()

func _battle_config_for_run() -> Dictionary:
	var sanctuary: Dictionary = _sanctuary_definition(active_sanctuary_id)
	var config: Dictionary = {
		"run_id": run_id,
		"sanctuary_id": active_sanctuary_id,
		"team": selected_team.duplicate(),
		"seed": run_seed,
		"talents": talents.duplicate(),
		"equipment": equipment.duplicate(),
		"defense_mode": "tree",
		"combat_profile_id": combat_profile_id,
		"tree_addons": false,
		"addon_loadout": [],
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": combat_profile_id == "tree_command_20",
		"selected_guardian_instance_id": str(selected_roster[0].get("roster_instance_id", "")) if not selected_roster.is_empty() else "",
		"scenario_id": "iteration_20_horde" if combat_profile_id in TREE_CONTROL_PROFILE_IDS else str(sanctuary.get("scenario_id", "iteration_16_horde")),
		"scenario_file": "res://data/scenarios/iteration_20_horde.json" if combat_profile_id in TREE_CONTROL_PROFILE_IDS else _scenario_file(),
		"runtime_profile_id": "squad14",
		"guardian_capacity": maxi(2, selected_roster.size()),
		"eligible_guardian_count": maxi(selected_roster.size(), get_eligible_guardian_count()),
		"tree_progress_modifiers": run_item_snapshot.get("tree_progress_modifiers", {}),
		"roster": selected_roster.duplicate(true),
		"difficulty": str(expedition.call("hub_state").get("difficulty", "marcha")) if is_instance_valid(expedition) and expedition.has_method("hub_state") else "marcha"
	}
	config.merge(run_item_snapshot.duplicate(true), true)
	# Iteration 20 ignores legacy sprout loadouts for this run without rewriting the save.
	config["combat_profile_id"] = combat_profile_id
	config["tree_addons"] = false
	config["addon_loadout"] = []
	return config

func _set_full_bleed(enabled: bool) -> void:
	var inset: int = 0 if enabled else (10 if compact else 20)
	for edge: String in ["left", "right", "top", "bottom"]:
		shell_margin.add_theme_constant_override("margin_" + edge, inset)
	shell.add_theme_constant_override("separation", 0 if enabled else 8)
	content.add_theme_constant_override("separation", 0 if enabled else 10)

func _install_run_progression_ui(stage: Control) -> void:
	var hud_script: Script = load("res://scripts/run_hud.gd")
	run_hud = hud_script.new() as Control
	run_hud.name = "RunHUD"
	run_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(run_hud)
	run_hud.call("set_safe_insets", viewport_adapter.safe_insets())
	run_hud.call("configure", selected_roster, unit_info)
	run_hud.call("set_manual_tree_control", _is_defender_run())
	run_hud.connect("guardian_selected", _on_run_guardian_selected)
	run_hud.connect("ability_requested", _request_run_ability)
	run_hud.connect("emergency_requested", _cast_emergency)
	run_hud.connect("pause_requested", _toggle_pause)
	run_hud.connect("menu_requested", _ask_abandon)
	var panel_script: Script = load("res://scripts/upgrade_choice_panel.gd")
	run_choice_panel = panel_script.new() as Control
	run_choice_panel.name = "RunUpgradeChoicePanel"
	run_choice_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	run_choice_panel.z_index = 40
	stage.add_child(run_choice_panel)
	run_choice_panel.connect("choose", _choose_run_upgrade)
	run_choice_panel.connect("skip", _skip_run_choice)
	run_choice_panel.call("update_choice", {}, {"roster_instances": selected_roster, "unit_defs": unit_info})
	_build_run_pause_overlay(stage)


func _install_combat_onboarding(stage: Control) -> void:
	combat_onboarding = null
	if combat_onboarding_suppressed:
		return
	if not CombatOnboardingScript.should_show(expedition):
		return
	combat_onboarding = CombatOnboardingScript.new() as Control
	combat_onboarding.name = "CombatOnboarding"
	combat_onboarding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	combat_onboarding.call("set_bottom_reserve", CombatOnboardingScript.BOTTOM_RESERVE)
	if is_instance_valid(viewport_adapter) and viewport_adapter.has_method("safe_insets"):
		combat_onboarding.call("set_safe_insets", viewport_adapter.safe_insets())
	stage.add_child(combat_onboarding)
	combat_onboarding.connect("dismissed", _on_combat_onboarding_dismissed)


func _on_combat_onboarding_dismissed() -> void:
	combat_onboarding_suppressed = true
	combat_onboarding = null
	if is_instance_valid(expedition) and expedition.has_method("set_hub_hint"):
		expedition.set_hub_hint(CombatOnboardingScript.HINT_KEY, true)


func _build_run_pause_overlay(stage: Control) -> void:
	run_pause_overlay = Control.new()
	run_pause_overlay.name = "RunPauseMenu"
	run_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	run_pause_overlay.z_index = 70
	run_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	run_pause_overlay.hide()
	stage.add_child(run_pause_overlay)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.035, 0.76)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	run_pause_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run_pause_overlay.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	run_pause_menu_panel = panel
	panel.custom_minimum_size.x = minf(360.0, maxf(280.0, get_viewport_rect().size.x - 32.0))
	panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 12, 18))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var menu_scroll := ScrollContainer.new()
	run_pause_menu_scroll = menu_scroll
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(menu_scroll)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	menu_scroll.add_child(stack)
	_resize_pause_menu()
	stack.add_child(_label("En pausa", 25, INK))
	stack.add_child(_paragraph("El combate y las recargas están detenidos.", 14, MUTED))
	stack.add_child(_button("Seguir defendiendo", _resume_from_pause, true))
	run_pause_sound_button = _button("Sonido: no" if muted else "Sonido: sí", _toggle_sound)
	stack.add_child(run_pause_sound_button)
	run_pause_motion_button = _button("Movimiento: mínimo" if reduced_motion else "Movimiento: suave", _toggle_motion)
	stack.add_child(run_pause_motion_button)
	run_pause_contrast_button = _button("Contraste: alto" if high_contrast else "Contraste: normal", _toggle_high_contrast)
	stack.add_child(run_pause_contrast_button)
	run_pause_build_button = _button("Ver mejoras de esta defensa", _toggle_pause_build)
	stack.add_child(run_pause_build_button)
	var build_scroll := ScrollContainer.new()
	build_scroll.name = "PauseBuildScroll"
	build_scroll.custom_minimum_size = Vector2(0, 100)
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(build_scroll)
	run_pause_build_panel = build_scroll
	run_pause_build_content = VBoxContainer.new()
	run_pause_build_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_scroll.add_child(run_pause_build_content)
	build_scroll.hide()
	stack.add_child(_button("Cómo jugar", _show_help))
	stack.add_child(_button("Abandonar defensa", _ask_abandon))
	if paused:
		run_pause_overlay.show()


func _resize_pause_menu() -> void:
	var dimensions: Vector2 = get_viewport_rect().size
	if is_instance_valid(run_pause_menu_panel):
		run_pause_menu_panel.custom_minimum_size.x = minf(360.0, maxf(200.0, dimensions.x - 32.0))
	if is_instance_valid(run_pause_menu_scroll):
		run_pause_menu_scroll.custom_minimum_size.y = minf(440.0, maxf(160.0, dimensions.y - 36.0))


func _toggle_pause_build() -> void:
	if not is_instance_valid(run_pause_build_panel) or not is_instance_valid(run_pause_build_content): return
	var opening: bool = not run_pause_build_panel.visible
	for child: Node in run_pause_build_content.get_children():
		run_pause_build_content.remove_child(child)
		child.queue_free()
	if opening:
		var count: int = 0
		for event: Dictionary in run_upgrade_events:
			if str(event.get("type", "")) == "choice_skipped": continue
			var rank: int = int(event.get("rank_after", 0))
			var rank_text: String = L10nScript.t(" · rango %d") % rank if rank > 0 else ""
			run_pause_build_content.add_child(_paragraph("%s · %s%s" % [str(event.get("name", event.get("upgrade_id", "Mejora"))), _run_event_recipient_name(event), rank_text], 13, INK))
			count += 1
		if count == 0:
			run_pause_build_content.add_child(_paragraph("Todavía no elegiste mejoras en esta defensa.", 13, MUTED))
	run_pause_build_panel.visible = opening
	run_pause_build_button.text = "Ocultar mejoras" if opening else "Ver mejoras de esta defensa"


func _resume_from_pause() -> void:
	if not is_instance_valid(battle):
		return
	paused = false
	if is_instance_valid(run_pause_overlay):
		run_pause_overlay.hide()
	battle.set_paused(loot_pause_active)
	_on_status(battle.get_status())

func _append_emergency(parent: Node) -> void:
	var assigned_posts: bool = deployment_mode == "assigned_posts"
	var emergency_text: String = "SOS" if _narrow_portrait() else ("Emerg." if assigned_posts else "Árbol 1")
	emergency_button = _compact_button(emergency_text, _cast_emergency)
	var emergency_width: float = 44.0 if _narrow_portrait() else ((76.0 if compact else 96.0) if assigned_posts else 78.0)
	emergency_button.custom_minimum_size = Vector2(emergency_width, 44)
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
	for target_index: int in range(selected_team.size() + 2):
		var is_hero: bool = target_index < selected_team.size()
		var target_slot: int = target_index if is_hero else target_index - selected_team.size()
		var label: String = str(unit_info[str(selected_team[target_slot])]["name"]) if is_hero else ("Brote N" if target_slot == 0 else "Brote S")
		var button := _compact_button(label, _assign_loot.bind("hero" if is_hero else "addon", target_slot))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12)
		choices.add_child(button)
		loot_target_buttons.append(button)
	loot_skip_button = _compact_button("Omitir botín", _skip_loot)
	loot_skip_button.custom_minimum_size.y = 44
	stack.add_child(loot_skip_button)
	loot_panel.hide()

func _assign_loot(kind: String, slot: int) -> void:
	if (paused and not loot_pause_active) or not is_instance_valid(battle): return
	if not battle.apply_battle_loot(shown_loot_id, kind, slot): return
	_on_status(battle.get_status())

func _skip_loot() -> void:
	if (paused and not loot_pause_active) or not is_instance_valid(battle): return
	if not battle.apply_battle_loot(shown_loot_id, "skip", -1): return
	_on_status(battle.get_status())

func _update_loot_panel(status: Dictionary) -> void:
	if not is_instance_valid(loot_panel): return
	var drops: Array = status.get("pending_loot", [])
	if not drops.is_empty() and not loot_pause_active:
		loot_pause_active = true
		if not bool(status.get("paused", false)) and is_instance_valid(battle):
			battle.set_paused(true)
	elif drops.is_empty() and loot_pause_active:
		loot_pause_active = false
		if is_instance_valid(battle):
			battle.set_paused(paused)
	loot_panel.visible = not drops.is_empty()
	if is_instance_valid(loot_skip_button):
		loot_skip_button.disabled = (paused and not loot_pause_active) or drops.is_empty()
	if drops.is_empty(): return
	var drop: Dictionary = drops[0]
	shown_loot_id = int(drop.id)
	loot_label.text = L10nScript.t("Botín · ") + str(drop.name) + L10nScript.t(" · asigna u omite")
	loot_label.tooltip_text = str(drop.description)
	for target_index: int in range(loot_target_buttons.size()):
		var is_hero: bool = target_index < selected_team.size()
		var target_slot: int = target_index if is_hero else target_index - selected_team.size()
		var hero_id: String = str(selected_team[target_slot]) if is_hero else ""
		var invalid_target: bool = not is_hero and (not tree_addons or str(addon_loadout[target_slot]) == "empty")
		if is_hero and str(drop.kind) == "ward" and hero_id == "sentinel":
			invalid_target = bool(status.get("paladin_retreat", false)) or float(status.get("paladin_guard", 0)) >= float(status.get("paladin_guard_max", 120))
		if is_hero and str(drop.kind) == "spark":
			if deployment_mode == "assigned_posts":
				var instance_id: String = str(selected_roster[target_slot].get("roster_instance_id", "")) if target_slot < selected_roster.size() else ""
				invalid_target = float(_guardian_status(instance_id, status).get("signature_cooldown", 0.0)) <= 0.0
			else:
				var cds: Array = status.get("cooldowns", [])
				invalid_target = cds.size() < target_slot * 2 + 2 or (float(cds[target_slot * 2]) <= 0 and float(cds[target_slot * 2 + 1]) <= 0)
		loot_target_buttons[target_index].disabled = (paused and not loot_pause_active) or invalid_target
		var explanation: String = "Daño normal +20% durante 12 s" if is_hero else "Cadencia +20% durante 12 s"
		if is_hero and hero_id == "sentinel": explanation = "Restaura hasta 40 de guardia; requiere guardia incompleta y activa"
		if str(drop.kind) == "spark": explanation = "Reduce la recarga de firma" if is_hero and deployment_mode == "assigned_posts" else ("Reduce 25% las recargas restantes" if is_hero else "Próximos 3 disparos con área")
		loot_target_buttons[target_index].tooltip_text = explanation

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


func _build_assigned_signature_dock(panel: PanelContainer) -> void:
	roster_signature_buttons.clear()
	roster_signature_labels.clear()
	roster_signature_badges.clear()
	roster_signature_meters.clear()
	roster_signature_icons.clear()
	roster_signature_ids.clear()
	roster_signature_details.clear()
	var multi_row: bool = compact and portrait and selected_roster.size() > 4
	var tile_width: float = 68.0 if compact and selected_roster.size() <= 4 else (60.0 if compact else (78.0 if selected_roster.size() <= 4 else 66.0))
	var row: Control
	if multi_row:
		var safe: Vector4i = viewport_adapter.safe_insets()
		var available: float = get_viewport_rect().size.x - float(safe.x + safe.z) - 44.0
		tile_width = maxf(44.0, available / 3.0)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.add_child(grid)
		row = grid
	else:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scroll.custom_minimum_size.y = 92
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		panel.add_child(scroll)
		var signature_row: HBoxContainer = HBoxContainer.new()
		signature_row.add_theme_constant_override("separation", 6)
		signature_row.alignment = BoxContainer.ALIGNMENT_CENTER
		signature_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		signature_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scroll.add_child(signature_row)
		row = signature_row
	for entry: Dictionary in selected_roster:
		var instance_id: String = str(entry.get("roster_instance_id", ""))
		var definition_id: String = str(entry.get("definition_id", ""))
		var definition: Dictionary = unit_info.get(definition_id, {})
		var signature_id: String = str(entry.get("signature_ability_id", definition.get("signature_ability_id", "")))
		var skill: Dictionary = _skill_by_id(definition_id, signature_id)
		var kind: String = str(skill.get("kind", ""))
		var tile: VBoxContainer = VBoxContainer.new()
		tile.custom_minimum_size.x = tile_width
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL if multi_row else Control.SIZE_SHRINK_CENTER
		tile.add_theme_constant_override("separation", 1)
		row.add_child(tile)
		var action: Button = Button.new()
		action.name = "Signature_" + instance_id.validate_node_name()
		var action_height: float = 64.0 if multi_row else (66.0 if compact else 70.0)
		action.custom_minimum_size = Vector2(tile_width, action_height)
		action.focus_mode = Control.FOCUS_ALL
		action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		action.tooltip_text = L10nScript.t("%s · %s · firma") % [str(definition.get("name", definition_id)), str(skill.get("name", "Habilidad"))]
		action.add_theme_stylebox_override("normal", _box(Color("26382e"), Color("81734c"), 14, 2))
		action.add_theme_stylebox_override("hover", _box(Color("3b543b"), GOLD, 14, 2))
		action.add_theme_stylebox_override("pressed", _box(Color("1b2e25"), GOLD, 14, 2))
		action.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), GOLD, 14, 0))
		action.pressed.connect(_activate_signature.bind(instance_id))
		action.button_down.connect(_preview_signature.bind(instance_id))
		action.mouse_exited.connect(_cancel_signature_preview)
		action.focus_entered.connect(_preview_signature.bind(instance_id))
		action.focus_exited.connect(_cancel_signature_preview)
		tile.add_child(action)
		var face_size: Vector2 = Vector2(tile_width - 10.0, action_height - 8.0)
		var face: Control = _portrait(definition_id, face_size)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.anchor_left = 0.5
		face.anchor_right = 0.5
		face.anchor_top = 0.5
		face.anchor_bottom = 0.5
		face.offset_left = -face_size.x * 0.5
		face.offset_right = face_size.x * 0.5
		face.offset_top = -face_size.y * 0.5
		face.offset_bottom = face_size.y * 0.5
		action.add_child(face)
		var icon: Control = load("res://scripts/skill_icon.gd").new()
		icon.kind = kind
		icon.tint = GOLD
		icon.custom_minimum_size = Vector2(22, 22)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.anchor_left = 1.0
		icon.anchor_right = 1.0
		icon.anchor_top = 1.0
		icon.anchor_bottom = 1.0
		icon.offset_left = -25
		icon.offset_right = -3
		icon.offset_top = -25
		icon.offset_bottom = -3
		action.add_child(icon)
		var badge: Label = _label("F", 12, GOLD)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.custom_minimum_size = Vector2(18, 18)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.anchor_left = 0.0
		badge.anchor_right = 0.0
		badge.anchor_top = 0.0
		badge.anchor_bottom = 0.0
		badge.offset_left = 2
		badge.offset_right = 20
		badge.offset_top = 2
		badge.offset_bottom = 20
		action.add_child(badge)
		var detail: Label = _label("", 12, INK)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		detail.custom_minimum_size.x = tile_width
		tile.add_child(detail)
		var ready: Label = _label("LISTO", 12, GOLD)
		ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ready.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tile.add_child(ready)
		var meter: ProgressBar = _meter(tile)
		meter.custom_minimum_size.y = 3
		roster_signature_buttons.append(action)
		roster_signature_labels.append(ready)
		roster_signature_badges.append(badge)
		roster_signature_meters.append(meter)
		roster_signature_icons.append(icon)
		roster_signature_ids.append(instance_id)
		roster_signature_details.append(detail)


func _skill_by_id(definition_id: String, ability_id: String) -> Dictionary:
	var definition: Dictionary = unit_info.get(definition_id, {})
	for skill: Variant in definition.get("skills", []):
		if skill is Dictionary and str(skill.get("ability_id", "")) == ability_id:
			return skill
	return {}


func _guardian_state_marker(state: String) -> String:
	match state:
		"GUARD": return "P"
		"ACQUIRE": return "?"
		"APPROACH": return "»"
		"ENGAGE": return "C"
		"RETURN": return "↩"
		"STALLED": return "!"
		"GUARD_BROKEN": return "×"
		_: return "·"


func _guardian_state_label(state: String) -> String:
	match state:
		"GUARD": return "Protege su puesto"
		"ACQUIRE": return "Busca una amenaza local"
		"APPROACH": return "Se aproxima al blanco"
		"ENGAGE": return "En combate"
		"RETURN": return "Regresa a su ancla"
		"STALLED": return "Movimiento detenido"
		"GUARD_BROKEN": return "Guardia rota · recuperándose"
		_: return "Estado desconocido"


func _activate_signature(instance_id: String) -> void:
	if paused or not is_instance_valid(battle) or deployment_mode != "assigned_posts":
		return
	if not battle.has_method("cast_signature"):
		set_notice("Esta batalla no expone firmas por instancia; no se activó ningún poder.")
		return
	if bool(battle.call("cast_signature", instance_id)):
		set_notice("Firma activada. El guardián eligió su objetivo automáticamente.")
		return
	var guardian: Dictionary = _guardian_status(instance_id, battle.get_status())
	var cooldown: float = float(guardian.get("signature_cooldown", 0.0))
	set_notice(L10nScript.t("La firma recarga por %.1f s.") % cooldown if cooldown > 0.0 else L10nScript.t("No hay un objetivo útil para esa firma; no gastaste la recarga."))


func _preview_signature(instance_id: String) -> void:
	if not is_instance_valid(battle) or not is_instance_valid(battle.visual):
		return
	if battle.visual.has_method("set_preview_signature"):
		battle.visual.call("set_preview_signature", instance_id)
		return
	var index: int = roster_signature_ids.find(instance_id)
	if battle.visual.has_method("set_preview_skill"):
		battle.visual.set_preview_skill(index * 2 if index >= 0 else -1)


func _cancel_signature_preview() -> void:
	if not is_instance_valid(battle) or not is_instance_valid(battle.visual):
		return
	if battle.visual.has_method("set_preview_signature"):
		battle.visual.call("set_preview_signature", "")
	elif battle.visual.has_method("set_preview_skill"):
		battle.visual.set_preview_skill(-1)


func _guardian_status(instance_id: String, status: Dictionary) -> Dictionary:
	for guardian: Variant in status.get("guardians", []):
		if guardian is Dictionary and str(guardian.get("roster_instance_id", "")) == instance_id:
			return guardian
	for guardian: Variant in status.get("guardian_states", []):
		if guardian is Dictionary and str(guardian.get("roster_instance_id", "")) == instance_id:
			return guardian
	return {}


func _update_assigned_signature_hud(status: Dictionary) -> void:
	var post_names: Dictionary = {"north": "Norte", "east": "Este", "south": "Sur", "west": "Oeste"}
	for index: int in range(roster_signature_buttons.size()):
		var instance_id: String = roster_signature_ids[index]
		var entry: Dictionary = selected_roster[index] if index < selected_roster.size() else {}
		var guardian: Dictionary = _guardian_status(instance_id, status)
		var state: String = str(guardian.get("state", "GUARD"))
		var definition_id: String = str(entry.get("definition_id", ""))
		var hero_name: String = str(unit_info.get(definition_id, {}).get("name", definition_id))
		var skill: Dictionary = _skill_by_id(definition_id, str(entry.get("signature_ability_id", "")))
		var cooldown: float = float(guardian.get("signature_cooldown", 0.0))
		var maximum: float = maxf(0.1, float(guardian.get("signature_cooldown_max", skill.get("cooldown", 1.0))))
		var ready: bool = bool(guardian.get("signature_ready", cooldown <= 0.0))
		var target_id: int = int(guardian.get("target_id", -1))
		var post_id: String = str(entry.get("post_id", guardian.get("post_id", "")))
		var cooldown_text: String = ("LISTO" if ready else L10nScript.t("SIN BLANCO")) if cooldown <= 0.0 else "%ds" % ceili(cooldown)
		var short_post: String = {"north": "N", "east": "E", "south": "S", "west": "O"}.get(post_id, str(post_names.get(post_id, post_id)))
		var hero_short_name: String = hero_name
		roster_signature_details[index].text = L10nScript.t("%s · %s") % [hero_short_name, short_post]
		roster_signature_labels[index].text = cooldown_text
		roster_signature_badges[index].text = _guardian_state_marker(state)
		var badge_tint: Color = GOLD if state in ["GUARD", "ENGAGE"] else (Color("e08063") if state in ["STALLED", "GUARD_BROKEN"] else MINT)
		roster_signature_badges[index].add_theme_color_override("font_color", badge_tint)
		roster_signature_buttons[index].disabled = paused or bool(status.get("paused", false)) or not bool(status.get("running", false))
		roster_signature_buttons[index].tooltip_text = L10nScript.t("%s · %s\nPuesto %s · %s\n%s%s") % [hero_name, str(skill.get("name", "Firma")), str(post_names.get(post_id, post_id)), _guardian_state_label(state), L10nScript.t("Blanco #%d. ") % target_id if target_id >= 0 else L10nScript.t("Sin blanco fijado. "), L10nScript.t("Lista para activar.") if ready else (L10nScript.t("Recarga: %.1f s.") % cooldown if cooldown > 0.0 else L10nScript.t("El objetivo automático todavía no es útil."))]
		roster_signature_labels[index].add_theme_color_override("font_color", GOLD if ready else MUTED)
		roster_signature_meters[index].max_value = maximum
		roster_signature_meters[index].value = clampf(maximum - cooldown, 0.0, maximum)
		roster_signature_icons[index].tint = GOLD if ready else MUTED
		roster_signature_icons[index].queue_redraw()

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
	if selected_team.is_empty() or not is_instance_valid(dock_name) or not is_instance_valid(companion_name):
		return
	var hero_id: String = str(selected_team[selected_slot])
	if is_instance_valid(dock_portrait):
		dock_portrait.set_hero(hero_id)
	dock_name.text = str(unit_info[hero_id]["name"])
	dock_role.text = str(unit_info[hero_id]["tag"])
	var companion_id: String = str(selected_team[1 - selected_slot])
	if is_instance_valid(companion_portrait):
		companion_portrait.set_hero(companion_id)
	companion_name.text = str(unit_info[companion_id]["name"]) + "  >"
	companion_portrait.tooltip_text = L10nScript.t("Ver poderes de ") + str(unit_info[companion_id]["name"])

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


func _on_run_guardian_selected(instance_id: String) -> void:
	if _roster_index_for_id(instance_id) < 0:
		return
	run_hud_selected_instance_id = instance_id
	_sync_run_selected_guardian()


func _sync_run_selected_guardian() -> void:
	if not _is_defender_run() or not is_instance_valid(battle) or not battle.has_method("set_selected_guardian"):
		return
	if _roster_index_for_id(run_hud_selected_instance_id) < 0 and not selected_roster.is_empty():
		run_hud_selected_instance_id = str(selected_roster[0].get("roster_instance_id", ""))
	if not run_hud_selected_instance_id.is_empty():
		battle.call("set_selected_guardian", run_hud_selected_instance_id)
		_on_status(battle.get_status())


func _on_arena_guardian_selected(instance_id: String) -> void:
	if not _is_defender_run() or _roster_index_for_id(instance_id) < 0 or not is_instance_valid(run_hud):
		return
	if run_hud.has_method("select_guardian"):
		run_hud.call("select_guardian", instance_id)


func _request_run_ability(instance_id: String, ability_id: String) -> void:
	if not _is_defender_run() or not is_instance_valid(battle) or not battle.has_method("cast_instance_ability"):
		return
	battle.call("cast_instance_ability", instance_id, ability_id)
	_on_status(battle.get_status())


func _choose_run_upgrade(choice_id: String, option_id: String) -> void:
	if not _is_defender_run() or not is_instance_valid(battle) or not battle.has_method("choose_run_upgrade"):
		return
	var response: Variant = battle.call("choose_run_upgrade", choice_id, option_id)
	if response is Dictionary and not bool(response.get("accepted", false)):
		return
	if response is Dictionary and response.get("event", {}) is Dictionary:
		_record_run_upgrade_event(response["event"])
	_on_status(battle.get_status())


func _skip_run_choice(choice_id: String) -> void:
	if not _is_defender_run() or not is_instance_valid(battle) or not battle.has_method("skip_run_choice"):
		return
	var response: Variant = battle.call("skip_run_choice", choice_id)
	if response is Dictionary and not bool(response.get("accepted", false)):
		return
	if response is Dictionary and response.get("event", {}) is Dictionary:
		_record_run_upgrade_event(response["event"])
	_on_status(battle.get_status())


func _roster_index_for_id(instance_id: String) -> int:
	for index: int in range(selected_roster.size()):
		if str(selected_roster[index].get("roster_instance_id", "")) == instance_id:
			return index
	return -1


func _record_run_upgrade_event(event: Dictionary) -> void:
	var event_type: String = str(event.get("type", ""))
	if event_type not in ["upgrade_selected", "evolution_selected", "fallback_selected", "choice_skipped"]:
		return
	var key: String = "%s|%s|%s|%s" % [
		str(event.get("choice_id", "")),
		event_type,
		str(event.get("upgrade_id", "")),
		str(event.get("target_instance_id", ""))
	]
	if run_upgrade_event_keys.has(key):
		return
	run_upgrade_event_keys[key] = true
	run_upgrade_events.append(event.duplicate(true))


func _update_run_progression_ui(status: Dictionary) -> void:
	var progression: Variant = status.get("progression_state", status.get("progression", {}))
	if not progression is Dictionary:
		progression = {}
	for event: Variant in progression.get("event_log", []):
		if event is Dictionary:
			_record_run_upgrade_event(event)
	run_progression_summary = {
		"run_level": int(status.get("run_level", progression.get("run_level", progression.get("level", 1)))),
		"xp_total": int(status.get("xp_total", progression.get("xp_total", 0))),
		"upgrade_events": run_upgrade_events.duplicate(true)
	}
	if is_instance_valid(run_hud):
		var composed_status: Dictionary = status.duplicate(true)
		composed_status["roster_instances"] = selected_roster.duplicate(true)
		if not run_hud_selected_instance_id.is_empty():
			composed_status["selected_instance_id"] = run_hud_selected_instance_id
			composed_status["selected_guardian_instance_id"] = run_hud_selected_instance_id
		run_hud.call("update_state", composed_status)
	if is_instance_valid(run_choice_panel):
		var choice: Variant = progression.get("current_choice", status.get("current_choice", {}))
		if not choice is Dictionary:
			choice = {}
		var choice_id: String = str((choice as Dictionary).get("choice_id", ""))
		var has_choice: bool = not (choice as Dictionary).is_empty() and not choice_id.is_empty()
		run_choice_panel.call("update_choice", choice, {"roster_instances": selected_roster, "unit_defs": unit_info})
		# Un ticket nuevo puede materializarse sin cerrar el panel (subidas consecutivas):
		# la cue se ata al choice_id, no a la visibilidad, y suena una vez por ticket.
		if has_choice and choice_id != run_choice_announced_id:
			if is_instance_valid(audio):
				audio.play_cue("choice")
			run_choice_announced_id = choice_id
		elif not has_choice:
			run_choice_announced_id = ""

func _on_status(status: Dictionary) -> void:
	if screen != "battle":
		return
	last_status = status
	if _is_defender_run():
		_update_run_progression_ui(status)
		return
	if deployment_mode != "assigned_posts" and is_instance_valid(dock_role) and selected_slot < selected_team.size() and str(selected_team[selected_slot]) == "sentinel":
		dock_role.text = L10nScript.t("Guardia recuperándose") if bool(status.get("paladin_retreat", false)) else L10nScript.t("Guardia %d %% · retiene %d/2") % [roundi(float(status.get("paladin_guard", 120)) / maxf(1.0, float(status.get("paladin_guard_max", 120))) * 100.0), int(status.get("blocked_enemies", 0))]
	var wave_name: String = str(status.get("wave_name", "Ritual"))
	var wave_index: int = int(status.get("wave", 1))
	var wave_total: int = int(status.get("wave_total", 3))
	wave_label.tooltip_text = L10nScript.t("%s · Oleada %d/%d") % [wave_name, wave_index, wave_total]
	if _narrow_portrait():
		wave_label.text = L10nScript.t("Ola %d/%d") % [wave_index, wave_total]
	else:
		wave_label.text = L10nScript.t("Oleada %d/%d") % [wave_index, wave_total] if compact else "%s · %d/%d" % [wave_name, wave_index, wave_total]
	if is_instance_valid(tree_attack_label):
		tree_attack_label.text = ""
		tree_attack_label.hide()
		var buffs: Array = status.get("active_buffs", [])
		if not buffs.is_empty():
			var buff: Dictionary = buffs[0]
			var target_name: String = str(unit_info[str(selected_team[int(buff.target_slot)])]["name"]) if str(buff.target_kind) == "hero" else ("Brote N" if int(buff.target_slot) == 0 else "Brote S")
			tree_attack_label.text = L10nScript.t("Botín activo · ") + target_name + (L10nScript.t(" · %ds") % ceili(float(buff.remaining)) if buff.has("remaining") else L10nScript.t(" · %d disparos") % int(buff.get("shots_remaining", 0)))
			tree_attack_label.show()
	if is_instance_valid(emergency_button):
		var charges: int = int(status.get("tree_emergency_charges", 0))
		var cooldown: float = float(status.get("tree_emergency_cooldown", 0))
		if _narrow_portrait():
			emergency_button.text = "SOS"
		else:
			var emergency_name: String = "Emerg." if deployment_mode == "assigned_posts" else "Árbol"
			emergency_button.text = "%s %d/2" % [emergency_name, charges] if cooldown <= 0 else "%s %ds" % [emergency_name, ceili(cooldown)]
		emergency_button.disabled = paused or not bool(status.get("tree_emergency_ready", false))
	_update_loot_panel(status)
	var remaining: int = ceili(float(status.get("ritual_remaining", 120)))
	timer_label.text = "%02d:%02d" % [remaining / 60, remaining % 60] if compact else "%02d:%02d  ·  ×%d" % [remaining / 60, remaining % 60, int(speed)]
	if bool(status.get("cleanup_phase", false)):
		timer_label.text = "Final" if compact else L10nScript.t("Final · ×%d") % int(speed)
	var next_sector: int = int(status.get("next_sector", -1))
	var next_kind: String = str(status.get("next_kind", ""))
	var kind_names: Dictionary = {"sprout": "Brote", "runner": "Corredor", "brute": "Demoledor", "shaman": "Chamán"}
	var priority_threat: Dictionary = status.get("priority_threat", {})
	var opportunity: String = str(status.get("opportunity", ""))
	if not priority_threat.is_empty():
		if str(priority_threat.get("action", "")) == "heal":
			objective_label.text = (L10nScript.t("Chamán cura · %.1f s · corta") % float(priority_threat.get("remaining_s", 0.0))) if compact else (L10nScript.t("Chamán · cura en %.1f s · interrumpe") % float(priority_threat.get("remaining_s", 0.0)))
		else:
			var counter: String = "corta / Amparo" if "sentinel" in selected_team else "interrumpe"
			objective_label.text = (L10nScript.t("Demoledor · %.1f s · corta") % float(priority_threat.get("remaining_s", 0.0))) if compact else (L10nScript.t("Demoledor · golpe en %.1f s · %s") % [float(priority_threat.get("remaining_s", 0.0)), counter])
	elif opportunity.begins_with("Demoledor expuesto"):
		objective_label.text = opportunity
	elif next_sector >= 0 and next_sector < 4 and not next_kind.is_empty():
		var upcoming: Dictionary = status.get("next_encounter", {})
		var next_label: String = str(upcoming.get("label", kind_names.get(next_kind, next_kind)))
		var sector_label: String = ["Norte", "Este", "Sur", "Oeste"][next_sector]
		objective_label.text = ("%s · %.0f s · %s" % [next_label, float(status.get("next_spawn", 0)), sector_label]) if compact else (L10nScript.t("Próximo: %s · %.0f s · %s") % [next_label, float(status.get("next_spawn", 0)), sector_label])
	else:
		objective_label.text = (L10nScript.t("Amenazas · %d") % int(status.get("enemies", 0))) if compact else (L10nScript.t("Elimina las %d amenazas restantes") % int(status.get("enemies", 0)))
	opportunity_label.hide()
	var rings: Array = status.get("rings", [1.0, 1.0, 1.0, 1.0])
	for i: int in range(mini(ring_bars.size(), rings.size())):
		ring_bars[i].value = float(rings[i])
	var core_fraction: float = float(status.get("core", 1.0))
	core_bar.value = core_fraction
	if is_instance_valid(core_health_label):
		core_health_label.text = "%d%%" % roundi(core_fraction * 100.0)
	if deployment_mode == "assigned_posts":
		_update_assigned_signature_hud(status)
		return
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
		var ready_text: String = ("LISTO" if valid else L10nScript.t("Sin blanco")) if cd <= 0 else "%.1f s" % cd
		var target_text: String = str(target.get("label", "Sin objetivo útil"))
		var name_text: String = str(definition.get("name", "Poder"))
		var disabled: bool = paused or cd > 0 or not bool(status.get("running", false))
		var tooltip: String = L10nScript.t("%s: %s\n%s · Objetivo: %s") % [str(unit_info[hero_id]["name"]), str(definition.get("description", "")), L10nScript.t("Recarga lista") if cd <= 0 else "Recargando", target_text]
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
			set_notice(L10nScript.t("Ese poder está recargando: faltan %.1f segundos.") % float(cooldowns[slot]))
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
	if _is_defender_run():
		paused = not paused
		if is_instance_valid(run_pause_overlay):
			run_pause_overlay.visible = paused
		battle.set_paused(paused or loot_pause_active)
		_on_status(battle.get_status())
		return
	paused = not paused
	battle.set_paused(paused or loot_pause_active)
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
	dialog.title = "Abandonar defensa"
	dialog.dialog_text = "La partida terminará sin recompensa. El progreso ya obtenido en intentos anteriores queda guardado."
	dialog.ok_button_text = "Volver al refugio"
	dialog.cancel_button_text = "Seguir defendiendo"
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		var abandoned_record: Dictionary = battle.abort_battle() if is_instance_valid(battle) and battle.has_method("abort_battle") else {}
		var log_saved: bool = not abandoned_record.is_empty() and profile.record_combat_log(run_id, abandoned_record)
		processed_runs[run_id] = true
		show_hub("Defensa interrumpida sin recompensa. " + ("Registro local guardado." if log_saved else "No se pudo guardar el registro local."))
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
	last_reward_total = -1
	var sanctuary: Dictionary = _sanctuary_definition(active_sanctuary_id)
	var scenario_id: String = str(sanctuary.get("scenario_id", "iteration_16_horde"))
	var award_payload: Dictionary = result.duplicate(true)
	award_payload["deployed_heroes"] = selected_team.duplicate()
	award_payload["sanctuary_id"] = active_sanctuary_id
	award_payload["scenario_id"] = scenario_id
	var reward_result: Dictionary = expedition.award_run_result(run_id, award_payload)
	last_reward_lines.clear()
	last_loot_drops.clear()
	if bool(reward_result.get("accepted", false)):
		var raw_reward_total: Variant = reward_result.get("light")
		if _is_integer_number(raw_reward_total) and int(raw_reward_total) >= 0:
			last_reward_total = int(raw_reward_total)
		var item_reward: Dictionary = reward_result.get("item_reward", {})
		var item_message: String = ""
		if str(item_reward.get("kind", "")) == "item":
			item_message = L10nScript.t(" · Pieza nueva: %s.") % str(item_reward.get("name", "Equipo"))
			last_reward_lines.append("Pieza nueva: " + str(item_reward.get("name", "Equipo")))
		elif str(item_reward.get("kind", "")) == "duplicate":
			item_message = L10nScript.t(" · La pieza repetida se convirtió en %d luz.") % int(item_reward.get("duplicate_light", 0))
			last_reward_lines.append(L10nScript.t("Pieza repetida convertida: +%d luz") % int(item_reward.get("duplicate_light", 0)))
		var loot_drops: Variant = reward_result.get("loot_drops", [])
		if loot_drops is Array:
			for drop_value: Variant in loot_drops:
				if not drop_value is Dictionary:
					continue
				var drop: Dictionary = (drop_value as Dictionary).duplicate(true)
				last_loot_drops.append(drop)
				last_reward_lines.append(L10nScript.t("Botín: %s · %s · nivel %d") % [str(drop.get("name", "Pieza")), _rarity_label(str(drop.get("rarity", "common"))), int(drop.get("item_level", 1))])
		var gem_message: String = _gem_reward_message(reward_result.get("gem_reward", {}))
		var base_light: int = int(reward_result.get("base_light", reward_result.get("light", 0)))
		last_reward_lines.insert(0, ("Victoria" if bool(result.get("won", false)) else L10nScript.t("Avance conservado")) + L10nScript.t(": +%d luz") % base_light)
		if not gem_message.is_empty():
			last_reward_lines.append("Gemas: " + gem_message.trim_prefix(" · "))
		if not str(reward_result.get("newly_unlocked_sanctuary_id", "")).is_empty():
			last_reward_lines.append(L10nScript.t("Santuario desbloqueado: ") + str(_sanctuary_definition(str(reward_result.get("newly_unlocked_sanctuary_id", ""))).get("title", L10nScript.t("Otoño"))))
		last_reward_lines.append(L10nScript.t("Saldo: %d luz") % int(reward_result.get("total_light", expedition.data.get("light", 0))))
		reward_message = L10nScript.t("%s · +%d luz · saldo %d%s%s") % ["Victoria" if bool(result.get("won", false)) else L10nScript.t("Avance conservado"), int(reward_result.get("light", 0)), int(reward_result.get("total_light", expedition.data.get("light", 0))), item_message, gem_message]
	elif bool(reward_result.get("already_claimed", false)):
		reward_message = "La recompensa de esta partida ya estaba registrada." + _gem_reward_message(reward_result.get("gem_reward", {}))
	else:
		reward_message = L10nScript.t("La partida se guardó, pero no se pudo confirmar la recompensa: ") + expedition.last_error
	if _is_defender_run() and is_instance_valid(battle):
		_update_run_progression_ui(battle.get_status())
	last_result = result.duplicate(true)
	last_result["sanctuary_id"] = active_sanctuary_id
	last_result["scenario_id"] = scenario_id
	if _is_defender_run():
		last_result["run_progression"] = run_progression_summary.duplicate(true)
	var combat_record: Dictionary = battle.get_combat_record(result) if is_instance_valid(battle) and battle.has_method("get_combat_record") else {}
	var log_saved: bool = not combat_record.is_empty() and profile.record_combat_log(run_id, combat_record)
	var result_path: String = "user://preview_defender_last_result.json" if "--capture" in OS.get_cmdline_user_args() else "user://defender_last_result.json"
	var result_file: FileAccess = FileAccess.open(result_path, FileAccess.WRITE)
	var result_saved: bool = result_file != null
	if result_saved:
		result_file.store_string(JSON.stringify({"run_id": run_id, "sanctuary_id": active_sanctuary_id, "scenario_id": scenario_id, "team": selected_team.duplicate(), "roster": selected_roster.duplicate(true), "talents": talents.duplicate(), "equipment": equipment.duplicate(), "item_snapshot": run_item_snapshot.duplicate(true), "seed": run_seed, "combat_log_saved": log_saved, "combat_log_schema_version": int(combat_record.get("schema_version", ProfileStore.COMBAT_LOG_SCHEMA_VERSION)), "result": last_result.duplicate(true)}, "\t"))
		result_file.flush()
		result_saved = result_file.get_error() == OK
		result_file.close()
	show_result(last_result, result_saved and log_saved)


func _gem_reward_message(raw: Variant) -> String:
	if not raw is Dictionary or raw.is_empty():
		return ""
	var count: int = int(raw.get("count", 0))
	var gem_name: String = str(raw.get("name", "")).strip_edges()
	if count <= 0 or gem_name.is_empty():
		return ""
	return " · %d × %s" % [count, gem_name]

func show_result(result: Dictionary, recorded: bool) -> void:
	last_result_saved = recorded
	_clear_screen()
	_set_full_bleed(true)
	notice_label.hide()
	global_header.hide()
	screen = "result"
	var stage := Control.new()
	stage.name = "ResultStage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	content.add_child(stage)
	var background := TextureRect.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var is_autumn: bool = str(result.get("sanctuary_id", active_sanctuary_id)) == "autumn"
	var background_path: String = "res://assets/iteration16/terrain/santuario-otonio.png" if is_autumn else "res://assets/iteration14/terrain/santuario-cuatro-accesos.png"
	if ResourceLoader.exists(background_path): background.texture = load(background_path)
	stage.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.08, 0.065, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var holder := ScrollContainer.new()
	holder.name = "ResultScroll"
	holder.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe: Vector4i = viewport_adapter.safe_insets() if is_instance_valid(viewport_adapter) and viewport_adapter.has_method("safe_insets") else Vector4i.ZERO
	holder.offset_left = float(12 + safe.x)
	holder.offset_top = float(12 + safe.y)
	holder.offset_right = float(-12 - safe.z)
	holder.offset_bottom = float(-12 - safe.w)
	var card: VBoxContainer
	if compact:
		card = _panel(holder, 0)
	else:
		var frame := CenterContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_child(frame)
		card = _panel(frame, 680)
	card.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(card.get_parent() as PanelContainer).add_theme_stylebox_override("panel", _box(PANEL, BORDER, 14, 14 if compact else 22))
	var won: bool = bool(result.get("won", false))
	var sanctuary_title: String = str(_sanctuary_definition(str(result.get("sanctuary_id", active_sanctuary_id))).get("title", "Santuario"))
	card.add_child(_label("DEFENSA COMPLETADA" if won else "EL ÁRBOL CAYÓ", 13, MINT if won else GOLD))
	card.add_child(_paragraph((L10nScript.t("%s resistió.") % sanctuary_title) if won else sanctuary_title, 19 if compact else 28, INK))
	var elapsed: int = int(result.get("elapsed", 0.0))
	card.add_child(_paragraph(L10nScript.t("%d amenazas vencidas · %02d:%02d · árbol al %d%%") % [int(result.get("kills", 0)), elapsed / 60, elapsed % 60, roundi(float(result.get("core", 1.0)) * 100.0)], 14 if compact else 17, MINT))
	_add_result_defense_summary(card, result)
	var run_progression: Variant = result.get("run_progression", {})
	var concise_reward: String = reward_message
	if last_reward_total >= 0:
		concise_reward = ("Victoria" if won else L10nScript.t("Avance conservado")) + L10nScript.t(" · +%d luz") % last_reward_total
	card.add_child(_paragraph(concise_reward, 15 if compact else 16, GOLD))
	if not last_loot_drops.is_empty():
		card.add_child(_label("BOTÍN DE LA DEFENSA", 12, GOLD))
		for drop: Dictionary in last_loot_drops:
			card.add_child(_paragraph(L10nScript.t("%s · %s · nivel %d · venta %d luz") % [str(drop.get("name", "Pieza")), _rarity_label(str(drop.get("rarity", "common"))), int(drop.get("item_level", 1)), int(drop.get("sell_value", 0))], 13, INK))
		var review_loot: Button = _button("Revisar chatarra", _open_junk_from_result)
		review_loot.name = "ResultReviewJunk"
		card.add_child(review_loot)
	if not recorded:
		card.add_child(_paragraph("No se pudo guardar el registro completo de esta defensa.", 13, GOLD))
	var defend_again: Button = _button("Defender otra vez", start_run, true)
	card.add_child(defend_again)
	card.add_child(_button("Volver al refugio", show_hub))
	if not last_reward_lines.is_empty():
		var breakdown: Label = _paragraph("\n".join(last_reward_lines), 13, MUTED)
		breakdown.name = "ResultRewardBreakdown"
		breakdown.visible = false
		var toggle: Button = _button("Ver desglose", func() -> void: pass)
		toggle.pressed.connect(_toggle_reward_breakdown.bind(breakdown, toggle))
		card.add_child(toggle)
		card.add_child(breakdown)
	if run_progression is Dictionary and not run_progression.is_empty():
		_add_result_build(card, run_progression)
	_refresh_wallet()
	set_notice("Resultado y registro de combate guardados." if recorded else "No se pudo guardar el registro completo; la recompensa se procesa por separado.")
	notice_label.hide()
	_reveal_screen()
	defend_again.grab_focus()


func _add_result_defense_summary(card: VBoxContainer, result: Dictionary) -> void:
	var summary: Dictionary = _validated_defense_summary(result.get("defense_summary"))
	if summary.is_empty():
		return
	var damage_section := VBoxContainer.new()
	damage_section.add_theme_constant_override("separation", 3)
	damage_section.add_child(_label("DAÑO AL ÁRBOL", 12, GOLD))
	var total: float = float(summary["total"])
	if total <= 0.0:
		damage_section.add_child(_paragraph("El árbol no recibió daño.", 15, MINT))
		card.add_child(damage_section)
		return
	var source: Dictionary = summary["top"]
	var kind: String = str(source.get("kind", "")).strip_edges().to_lower()
	var source_name: String = _result_source_name(source)
	damage_section.add_child(_paragraph(L10nScript.t("Mayor daño recibido · %s — %s puntos") % [source_name, _format_result_damage(float(source.get("damage", 0.0)))], 15, INK))
	var last_hit: Dictionary = summary.get("last", {})
	var last_pattern: String = str(last_hit.get("attack_pattern_name", "")).strip_edges()
	var distinct_last_source: bool = not last_hit.is_empty() and _result_source_identity(source) != _result_source_identity(last_hit)
	var lethal_pattern: bool = not last_hit.is_empty() and bool(last_hit.get("lethal", false)) and not last_pattern.is_empty()
	if distinct_last_source or lethal_pattern:
		var last_name: String = _result_source_name(last_hit)
		var elapsed: int = maxi(0, floori(float(last_hit.get("elapsed", 0.0))))
		var last_line: String = L10nScript.t("Último golpe · %s — %s puntos · %02d:%02d") % [last_name, _format_result_damage(float(last_hit.get("damage", 0.0))), elapsed / 60, elapsed % 60]
		if lethal_pattern:
			last_line += " · " + last_pattern
		damage_section.add_child(_paragraph(last_line, 13, MUTED))
	var suggestion: String = _result_damage_suggestion(kind)
	if not suggestion.is_empty():
		damage_section.add_child(_paragraph(L10nScript.t("Sugerencia: ") + suggestion, 13, MINT))
	card.add_child(damage_section)


func _validated_defense_summary(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var data: Dictionary = raw
	if not _is_integer_number(data.get("schema_version")) or int(data.get("schema_version", -1)) != 1:
		return {}
	if not data.has("last_tree_hit") or not data.get("last_tree_hit") is Dictionary:
		return {}
	var raw_total: Variant = data.get("total_core_damage")
	if not _is_nonnegative_finite_number(raw_total):
		return {}
	var total: float = float(raw_total)
	var raw_sources: Variant = data.get("damage_sources")
	if not raw_sources is Array:
		return {}
	var sources: Array = raw_sources
	var source_damage_sum: float = 0.0
	var previous_damage: float = INF
	var previous_kind: String = ""
	for raw_source: Variant in sources:
		if not raw_source is Dictionary:
			return {}
		var source: Dictionary = raw_source
		if typeof(source.get("kind")) != TYPE_STRING or typeof(source.get("name")) != TYPE_STRING:
			return {}
		var kind: String = str(source.get("kind", "")).strip_edges()
		var name: String = str(source.get("name", "")).strip_edges()
		var source_damage: Variant = source.get("damage")
		var raw_hits: Variant = source.get("hits")
		if (kind.is_empty() and name.is_empty()) or not _is_nonnegative_finite_number(source_damage):
			return {}
		if not _is_integer_number(raw_hits) or int(raw_hits) < 1:
			return {}
		var damage: float = float(source_damage)
		if damage > previous_damage:
			return {}
		if damage == previous_damage and not previous_kind.is_empty() and kind < previous_kind:
			return {}
		previous_damage = damage
		previous_kind = kind
		source_damage_sum += damage
	if total > 0.0 and sources.is_empty():
		return {}
	if absf(source_damage_sum - total) > 0.01:
		return {}
	var raw_last_hit: Dictionary = data["last_tree_hit"]
	var last_hit: Dictionary = _validated_last_tree_hit(raw_last_hit)
	if total <= 0.0 and not raw_last_hit.is_empty() and last_hit.is_empty():
		return {}
	if total <= 0.0 and not last_hit.is_empty() and float(last_hit.get("damage", 0.0)) > 0.0:
		return {}
	return {
		"total": total,
		"top": sources[0] if total > 0.0 and not sources.is_empty() else {},
		"last": last_hit
	}


func _validated_last_tree_hit(raw: Variant) -> Dictionary:
	if not raw is Dictionary or raw.is_empty():
		return {}
	var hit: Dictionary = raw
	if typeof(hit.get("kind")) != TYPE_STRING or typeof(hit.get("name")) != TYPE_STRING:
		return {}
	var kind: String = str(hit.get("kind", "")).strip_edges()
	var name: String = str(hit.get("name", "")).strip_edges()
	var damage: Variant = hit.get("damage")
	var elapsed: Variant = hit.get("elapsed")
	var pattern: Variant = hit.get("attack_pattern_name", "")
	if (kind.is_empty() and name.is_empty()) or not _is_nonnegative_finite_number(damage) or not _is_nonnegative_finite_number(elapsed):
		return {}
	if not pattern is String or typeof(hit.get("lethal")) != TYPE_BOOL:
		return {}
	return hit


func _is_nonnegative_finite_number(value: Variant) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var number: float = float(value)
	return is_finite(number) and number >= 0.0


func _is_integer_number(value: Variant) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var number: float = float(value)
	return is_finite(number) and number == roundf(number)


func _result_source_identity(source: Dictionary) -> String:
	return str(source.get("kind", "")).strip_edges().to_lower() + "|" + _result_source_name(source).to_lower()


func _result_source_name(source: Dictionary) -> String:
	var name: String = str(source.get("name", "")).strip_edges()
	if not name.is_empty():
		return name
	match str(source.get("kind", "")).strip_edges().to_lower():
		"runner": return "Corredor"
		"brute": return "Demoledor"
		"elite": return "Élite"
		"boss": return "Jefe"
		"shaman": return "Chamán"
	return "Amenaza"


func _result_damage_suggestion(kind: String) -> String:
	match kind:
		"runner": return "prioriza las entradas rápidas."
		"brute", "elite", "boss": return "responde a los avisos y usa protección o interrupción cuando puedas."
		"shaman": return "interrumpe su canalización cuando se anuncie."
	return ""


func _format_result_damage(damage: float) -> String:
	if damage == roundf(damage):
		return str(roundi(damage))
	var formatted: String = String.num(damage, 3)
	while formatted.ends_with("0"):
		formatted = formatted.trim_suffix("0")
	if formatted.ends_with("."):
		formatted = formatted.trim_suffix(".")
	return formatted


func _add_result_build(card: VBoxContainer, progression: Dictionary) -> void:
	var details := VBoxContainer.new()
	details.name = "ResultBuildDetails"
	details.add_theme_constant_override("separation", 3)
	details.visible = false
	var fold_state: Dictionary = {"body": details, "button": null, "expanded": false, "open_text": "Ver build", "close_text": "Ocultar build"}
	var toggle: Button = _button("Ver build", _toggle_result_fold.bind(fold_state))
	fold_state["button"] = toggle
	card.add_child(toggle)
	card.add_child(details)
	if _is_integer_number(progression.get("run_level")) and _is_integer_number(progression.get("xp_total")):
		details.add_child(_paragraph(L10nScript.t("Nivel %d · %d XP") % [int(progression["run_level"]), int(progression["xp_total"])], 15, GOLD))
	else:
		details.add_child(_paragraph("Nivel y XP no registrados en este resultado.", 14, MUTED))
	var raw_events: Variant = progression.get("upgrade_events", [])
	if not raw_events is Array:
		details.add_child(_paragraph("No se puede mostrar la lista de mejoras de este resultado.", 14, MUTED))
		return
	var skipped: int = 0
	var listed: int = 0
	for raw_event: Variant in raw_events:
		if not raw_event is Dictionary:
			continue
		var event: Dictionary = raw_event
		var event_type: String = str(event.get("type", ""))
		if event_type == "choice_skipped":
			skipped += 1
			continue
		if event_type not in ["upgrade_selected", "evolution_selected", "fallback_selected"]:
			continue
		var upgrade_name: String = str(event.get("name", "")).strip_edges()
		if upgrade_name.is_empty():
			upgrade_name = "Mejora"
		var rank_text: String = ""
		if _is_integer_number(event.get("rank_after")) and int(event.get("rank_after", 0)) > 0:
			rank_text = " · rango %d" % int(event["rank_after"])
		details.add_child(_paragraph("%s · %s%s" % [upgrade_name, _run_event_recipient_name(event), rank_text], 14, INK))
		listed += 1
	if listed == 0:
		details.add_child(_paragraph("No se eligieron mejoras en esta defensa.", 14, MUTED))
	if skipped > 0:
		details.add_child(_paragraph(L10nScript.t("Elecciones omitidas: %d") % skipped, 13, MUTED))


func _toggle_result_fold(state: Dictionary) -> void:
	if not state.get("body") is Control or not state.get("button") is Button:
		return
	var body: Control = state["body"]
	var button: Button = state["button"]
	var expanded: bool = not bool(state.get("expanded", false))
	state["expanded"] = expanded
	body.visible = expanded
	button.text = str(state.get("close_text", "Ocultar")) if expanded else str(state.get("open_text", "Ver"))


func _toggle_reward_breakdown(breakdown: Label, button: Button) -> void:
	breakdown.visible = not breakdown.visible
	button.text = "Ocultar desglose" if breakdown.visible else "Ver desglose"


func _run_event_recipient_name(event: Dictionary) -> String:
	var scope: String = str(event.get("recipient_scope", ""))
	if scope == "tree":
		return "Árbol"
	if scope == "squad" or str(event.get("target_instance_id", "")) == "squad":
		return "Escuadrón"
	var instance_id: String = str(event.get("target_instance_id", ""))
	for entry: Dictionary in selected_roster:
		if str(entry.get("roster_instance_id", "")) == instance_id:
			var definition_id: String = str(entry.get("definition_id", ""))
			return str(unit_info.get(definition_id, {}).get("name", definition_id))
	var definition: String = str(event.get("target_definition_id", ""))
	return str(unit_info.get(definition, {}).get("name", definition)) if not definition.is_empty() else "Guardián"

func _show_help() -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.title = "Cómo jugar"
	if screen == "battle":
		dialog.dialog_text = "APUNTAR Y GUARDIANES\nMueve el cursor o toca/arrastra para apuntar el básico del árbol. Los básicos de todos los guardianes atacan solos. Toca un guardián en la arena o un retrato, o usa Q/E, para elegir quién recibe tus poderes; esa elección no detiene los demás ataques.\n\nPODERES Y MEJORAS\nUsa 1 o 2 para activar los poderes del guardián elegido. La experiencia es compartida. Cuando aparezca una carta, el combate se detiene hasta elegir una mejora u omitirla.\n\nEMERGENCIA DEL ÁRBOL\nR activa el empuje de emergencia, separado del básico apuntado del árbol.\n\nPAUSA\nLa pausa detiene combate y recargas. Desde ahí puedes ajustar sonido y movimiento, volver a esta ayuda o abandonar la defensa."
	else:
		dialog.dialog_text = "PREPARA EL EQUIPO\nElige dos o tres guardianes y revisa qué equipo lleva cada uno. El árbol es el centro que debes proteger.\n\nDURANTE LA DEFENSA\nOrienta el básico del árbol con cursor o dedo; los guardianes atacan solos. Seleccionar un guardián cambia sus poderes. La emergencia del árbol se activa aparte con R.\n\nMEJORAS Y RECOMPENSA\nAl subir de nivel, el combate se pausa para que elijas una mejora. Al ganar o caer, el resultado explica lo ocurrido y guarda la recompensa que corresponda."

	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	if compact:
		dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.popup_centered(Vector2i(mini(500, int(get_viewport_rect().size.x) - 24), mini(560, int(get_viewport_rect().size.y) - 24)))
	else:
		dialog.popup_centered(Vector2i(810, 620))

func _input(event: InputEvent) -> void:
	if screen == "hub" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != KEY_ESCAPE and not event.is_action_pressed("ui_cancel"):
			return
		if is_instance_valid(hub_ui) and hub_ui.has_method("on_back_requested"):
			if bool(hub_ui.call("on_back_requested")):
				get_viewport().set_input_as_handled()
		return
	if screen != "battle" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if _is_defender_run():
		return
	if is_instance_valid(battle) and bool(battle.get_status().get("awaiting_choice", false)):
		return
	if deployment_mode == "assigned_posts":
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var roster_index: int = int(event.keycode - KEY_1)
			if roster_index < roster_signature_ids.size():
				_activate_signature(roster_signature_ids[roster_index])
				get_viewport().set_input_as_handled()
				return
		match event.keycode:
			KEY_R: _cast_emergency()
			KEY_F, KEY_HOME:
				if is_instance_valid(arena_camera): arena_camera.center_view()
			KEY_SPACE: _toggle_pause()
			_: return
		get_viewport().set_input_as_handled()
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

func _capture_aim_at_threat() -> void:
	# Política automática sólo para la captura técnica: elige un guardián que
	# alcance la amenaza más cercana al árbol. No representa a una persona.
	if not is_instance_valid(battle) or not bool(battle.get("manual_tree_control")):
		return
	if not is_instance_valid(run_hud) or selected_roster.is_empty():
		return
	var best_instance: String = ""
	var best_point: Vector2 = Vector2.ZERO
	var best_distance: float = INF
	for entry: Dictionary in selected_roster:
		var instance_id: String = str(entry.get("roster_instance_id", ""))
		if not battle.set_selected_guardian(instance_id):
			continue
		for enemy: Dictionary in battle.enemies:
			if float(enemy.get("hp", 0.0)) <= 0.0:
				continue
			var point: Vector2 = battle._enemy_position(enemy)
			var distance: float = battle.CENTER.distance_to(point)
			if distance >= best_distance:
				continue
			battle.set_manual_aim(point, false)
			var preview: Dictionary = battle.get_tree_aim_preview() if battle.has_method("get_tree_aim_preview") else battle.get_manual_aim_preview()
			if bool(preview.get("in_range", false)):
				best_instance = instance_id
				best_point = point
				best_distance = distance
	if best_instance.is_empty():
		return
	if best_instance != run_hud_selected_instance_id:
		run_hud_selected_instance_id = best_instance
		_sync_run_selected_guardian()
	battle.set_manual_aim(best_point, true)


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
	for step: int in range(20000):
		if screen != "battle":
			break
		if bool(battle.get("awaiting_choice")):
			# La captura no tiene jugador: omite la carta para llegar al resultado
			# en vez de congelar la simulación en la primera subida de nivel.
			var choice_status: Dictionary = battle.get_status()
			var choice_payload: Variant = choice_status.get("current_choice", {})
			var choice_id: String = str(choice_payload.get("choice_id", "")) if choice_payload is Dictionary else ""
			if not choice_id.is_empty():
				battle.skip_run_choice(choice_id)
			else:
				battle._sync_progression_pause()
			continue
		_capture_aim_at_threat()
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


func _rarity_label(rarity: String) -> String:
	match rarity:
		"uncommon": return "poco común"
		"rare": return "rara"
		"unique": return "única"
		_: return "común"


func _open_junk_from_result() -> void:
	hub_page = "armory"
	set_meta("refuge_armory_mode", "equipment")
	set_meta("refuge_open_junk", true)
	show_hub("Revisa la chatarra segura: solo se venderán duplicados comunes o poco comunes.")


func _difficulty_label(difficulty_id: String) -> String:
	match difficulty_id:
		"calma": return "Calma"
		"asedio": return "Asedio"
		_: return "Marcha"


func _set_difficulty(difficulty_id: String) -> void:
	if not is_instance_valid(expedition) or not expedition.has_method("set_difficulty"):
		return
	if bool(expedition.call("set_difficulty", difficulty_id)):
		show_hub(L10nScript.t("Dificultad: %s.") % _difficulty_label(difficulty_id))
	else:
		show_hub(str(expedition.get("last_error")))


func _dismiss_hub_hint(key: String) -> void:
	if is_instance_valid(expedition) and expedition.has_method("set_hub_hint"):
		expedition.call("set_hub_hint", key, true)
	show_hub()


func _save_kit(slot: int) -> void:
	if not is_instance_valid(expedition) or not expedition.has_method("save_kit"):
		return
	var result: Dictionary = expedition.call("save_kit", slot, selected_team)
	if bool(result.get("accepted", false)):
		show_hub(L10nScript.t("Kit %d guardado.") % slot)
	else:
		show_hub(str(expedition.get("last_error")))


func _apply_kit(slot: int) -> void:
	if not is_instance_valid(expedition) or not expedition.has_method("kit"):
		return
	var kit: Dictionary = expedition.call("kit", slot)
	if kit.is_empty():
		show_hub("Ese kit todavía está vacío.")
		return
	var team: Array = []
	for hero_value: Variant in kit.get("team", []):
		var hero: String = str(hero_value)
		if hero in ["archer", "mage", "sentinel"] and hero not in team:
			team.append(hero)
	if team.size() < 2:
		show_hub("El kit guardado no tiene guardianes suficientes.")
		return
	var equipment_snapshot: Variant = kit.get("equipment", {})
	var applied: int = 0
	if equipment_snapshot is Dictionary:
		for hero_value: Variant in (equipment_snapshot as Dictionary).keys():
			var hero: String = str(hero_value)
			var slots: Variant = (equipment_snapshot as Dictionary)[hero_value]
			if not slots is Dictionary:
				continue
			for slot_id: String in ["weapon", "bond"]:
				var instance_id: String = str((slots as Dictionary).get(slot_id, ""))
				if instance_id.is_empty():
					continue
				var response: Dictionary = expedition.call("equip_item", hero, slot_id, instance_id, _inventory_transaction_id("kit"))
				if bool(response.get("accepted", false)):
					applied += 1
	selected_team = team
	show_hub(L10nScript.t("Kit %d aplicado · %d piezas.") % [slot, applied])


func _localize_content() -> void:
	if not unit_info_source is Dictionary or unit_info_source.is_empty():
		return
	unit_info = unit_info_source.duplicate(true)
	for hero_id: String in unit_info.keys():
		var unit: Variant = unit_info[hero_id]
		if not unit is Dictionary:
			continue
		unit["name"] = L10nScript.content("units", hero_id, "name", str(unit.get("name", "")))
		unit["tag"] = L10nScript.content("units", hero_id, "tag", str(unit.get("tag", "")))
		unit["description"] = L10nScript.content("units", hero_id, "description", str(unit.get("description", "")))
		unit["ability_name"] = L10nScript.content("units", hero_id, "ability_name", str(unit.get("ability_name", "")))
		unit["ability_description"] = L10nScript.content("units", hero_id, "ability_description", str(unit.get("ability_description", "")))
		var skills: Variant = unit.get("skills", [])
		if skills is Array:
			for skill: Variant in skills:
				if not skill is Dictionary:
					continue
				var ability_id: String = str(skill.get("ability_id", ""))
				if ability_id.is_empty():
					continue
				skill["name"] = L10nScript.content_field("units", hero_id, "skills", ability_id, str(skill.get("name", "")))
				skill["description"] = L10nScript.content_field("units", hero_id, "skill_descriptions", ability_id, str(skill.get("description", "")))
		var talents: Variant = unit.get("talents", [])
		var options: Array = TALENT_OPTIONS.get(hero_id, [])
		if talents is Array:
			for index: int in range(talents.size()):
				var talent: Variant = talents[index]
				if not talent is Dictionary or index >= options.size():
					continue
				var talent_id: String = str(options[index][0])
				talent["name"] = L10nScript.content_field("units", hero_id, "talents", talent_id, str(talent.get("name", "")))
				talent["description"] = L10nScript.content_field("units", hero_id, "talent_descriptions", talent_id, str(talent.get("description", "")))
	var addons: Variant = unit_info.get("addons", {})
	if addons is Dictionary:
		for addon_id: String in addons.keys():
			var addon: Variant = addons[addon_id]
			if addon is Dictionary:
				addon["name"] = L10nScript.content("units_addons", addon_id, "name", str(addon.get("name", "")))
				addon["description"] = L10nScript.content("units_addons", addon_id, "description", str(addon.get("description", "")))