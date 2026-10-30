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
var training_deployment_mode: String = "legacy_static"
var training_scenario_duration: String = "quick"
var deployment_mode: String = "legacy_static"
var runtime_profile_id: String = "legacy-reference"
var guardian_capacity: int = 2
var selected_roster: Array[Dictionary] = []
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
var loot_skip_button: Button
var shown_loot_id: int = -1
var run_hud: Control
var run_choice_panel: Control
var run_hud_selected_instance_id: String = ""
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
	gear_defs = JSON.parse_string(FileAccess.get_file_as_string("res://data/equipment.json"))
	expedition = load("res://scripts/expedition_store.gd").new("user://preview_expedition_profile.json" if capture else "user://expedition_profile.json")
	equipment.merge(expedition.data.get("equipment", {}), true)
	profile = ProfileStore.new("user://preview_lab_profile.json" if capture else "user://lab_profile.json")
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
	training_deployment_mode = str(profile.data.get("training_deployment_mode", ProfileStore.DEFAULT_TRAINING_MODE))
	if training_deployment_mode not in ["legacy_static", "assigned_posts"]:
		training_deployment_mode = ProfileStore.DEFAULT_TRAINING_MODE
	training_scenario_duration = str(profile.data.get("training_scenario_duration", ProfileStore.DEFAULT_TRAINING_DURATION))
	if training_scenario_duration not in ProfileStore.TRAINING_DURATIONS:
		training_scenario_duration = ProfileStore.DEFAULT_TRAINING_DURATION
	if selected_team.is_empty() or selected_team.size() > ProfileStore.KNOWN_DEFINITIONS.size():
		selected_team = ["archer", "mage"]
	formation.merge(profile.data.get("formation", {}), true)
	talents.merge(profile.data.get("talents", {}), true)
	defense_mode = "tree" if str(profile.data.get("defense_mode", "tree")) == "tree" else "wall"
	if training_deployment_mode == "assigned_posts":
		defense_mode = "tree"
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
	popup.add_item("Cómo jugar", 4)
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
	loot_pause_active = false
	objective_label = null
	opportunity_label = null
	tree_attack_label = null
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


func _runtime_profile(profile_id: String = "") -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime_profiles.json"))
	if not parsed is Dictionary:
		return {"profile_id": "legacy-reference", "max_deployed_guardians": 2, "fixture_only": false}
	var requested_id: String = profile_id if not profile_id.is_empty() else str(parsed.get("default_profile_id", "legacy-reference"))
	for entry: Variant in parsed.get("profiles", []):
		if entry is Dictionary and str(entry.get("profile_id", "")) == requested_id:
			if bool(entry.get("fixture_only", false)) and not ("--synthetic-roster-fixture" in OS.get_cmdline_user_args()):
				break
			return entry
	for entry: Variant in parsed.get("profiles", []):
		if entry is Dictionary and str(entry.get("profile_id", "")) == str(parsed.get("default_profile_id", "legacy-reference")):
			return entry
	return {"profile_id": "legacy-reference", "max_deployed_guardians": 2, "fixture_only": false}


func _safe_post_capacity() -> int:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/formations.json"))
	if not parsed is Dictionary:
		return 4
	var total: int = 0
	for post: Variant in parsed.get("posts", []):
		if not post is Dictionary:
			continue
		var subposts: Variant = post.get("subposts", [])
		total += subposts.size() if subposts is Array else 1
	return total


func _runtime_profile_for_mode(mode: String) -> Dictionary:
	return _runtime_profile("squad14" if mode == "assigned_posts" else "legacy-reference")


func _scenario_file(duration: String, guardian_count: int) -> String:
	var safe_duration: String = duration if duration in ProfileStore.TRAINING_DURATIONS else ProfileStore.DEFAULT_TRAINING_DURATION
	var safe_count: int = clampi(guardian_count, 2, 3)
	return "res://data/scenarios/iteration_14_%s_%d.json" % [safe_duration, safe_count]


func _is_iteration14_training() -> bool:
	return deployment_mode == "assigned_posts" and not expedition_run and runtime_profile_id == "squad14"


func _guardian_capacity_for(mode: String, requested_profile_id: String = "") -> int:
	var resolved_profile_id: String = requested_profile_id if not requested_profile_id.is_empty() else ("squad14" if mode == "assigned_posts" else "legacy-reference")
	var runtime: Dictionary = _runtime_profile(resolved_profile_id)
	var runtime_max: int = maxi(1, int(runtime.get("max_deployed_guardians", 2)))
	var scenario_capacity: int = runtime_max
	var scenario_path: String = _scenario_file(training_scenario_duration, 3)
	if mode == "assigned_posts" and resolved_profile_id == "squad14" and FileAccess.file_exists(scenario_path):
		var scenario: Variant = JSON.parse_string(FileAccess.get_file_as_string(scenario_path))
		if scenario is Dictionary and scenario.has("guardian_capacity"):
			scenario_capacity = maxi(1, int(scenario.get("guardian_capacity", runtime_max)))
	var eligible_count: int = int(profile.data.get("roster_instances", []).size()) if profile.data.get("roster_instances", []) is Array else 0
	if eligible_count <= 0:
		return 0
	return mini(scenario_capacity, mini(runtime_max, mini(_safe_post_capacity(), eligible_count)))


func get_guardian_capacity() -> int:
	var profile_id: String = str(_runtime_profile_for_mode(training_deployment_mode).get("profile_id", "legacy-reference"))
	return _guardian_capacity_for(training_deployment_mode, profile_id)


func get_eligible_guardian_count() -> int:
	var instances: Variant = profile.data.get("roster_instances", [])
	return instances.size() if instances is Array else 0


func _post_id_for_sector(sector: int) -> String:
	return ["north", "east", "south", "west"][clampi(sector, 0, 3)]


func _roster_for_run() -> Array[Dictionary]:
	var roster: Array[Dictionary] = profile.active_roster_for(selected_team, formation)
	var sectors: Array = _formation_array()
	for index: int in range(roster.size()):
		var definition_id: String = str(roster[index].get("definition_id", ""))
		var fallback_sector: int = int(sectors[index]) if index < sectors.size() else index % 4
		roster[index]["post_id"] = _post_id_for_sector(int(formation.get(definition_id, fallback_sector)))
		roster[index]["signature_ability_id"] = str(unit_info.get(definition_id, {}).get("signature_ability_id", profile.signature_for(definition_id)))
	return roster


func _persist_roster_configuration() -> bool:
	if selected_team.is_empty() or profile.read_only:
		return true
	var previous_profile: Dictionary = profile.data.duplicate(true)
	profile.data["formation"] = formation.duplicate()
	var roster: Array[Dictionary] = _roster_for_run()
	var runtime: Dictionary = _runtime_profile_for_mode(training_deployment_mode)
	var profile_id: String = str(runtime.get("profile_id", "legacy-reference"))
	var runtime_max: int = int(runtime.get("max_deployed_guardians", 2))
	var cost_limit: int = int(runtime.get("max_roster_cost", 7))
	if profile.set_active_roster(roster, _guardian_capacity_for(training_deployment_mode, profile_id), runtime_max, cost_limit):
		return true
	profile.data = previous_profile
	return false


func _set_training_deployment_mode(mode: String) -> void:
	if mode not in ["legacy_static", "assigned_posts"]:
		return
	var previous_mode: String = training_deployment_mode
	training_deployment_mode = mode
	if not profile.read_only and not profile.set_training_deployment_mode(mode):
		training_deployment_mode = previous_mode
		set_notice(profile.last_error)
		return
	if mode == "assigned_posts":
		defense_mode = "tree"
	show_hub("Modo de entrenamiento: %s." % ("Defensa activa" if mode == "assigned_posts" else "Guardia automática"))


func _set_training_scenario_duration(duration: String) -> void:
	if duration not in ProfileStore.TRAINING_DURATIONS:
		return
	var previous_duration: String = training_scenario_duration
	training_scenario_duration = duration
	if not profile.read_only and not profile.set_training_scenario_duration(duration):
		training_scenario_duration = previous_duration
		set_notice(profile.last_error)
		return
	show_hub("Ritual experimental: oleadas de %s segundos." % ("60" if duration == "quick" else "180"))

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
	var previous_sector: int = int(formation.get(unit_id, 0))
	formation[unit_id] = sector
	if not _persist_roster_configuration():
		formation[unit_id] = previous_sector
		set_notice("No se guardó el puesto. " + profile.last_error)
		return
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
	var previous_team: Array = selected_team.duplicate()
	if unit_id in next_team:
		next_team.erase(unit_id)
	else:
		next_team.append(unit_id)
	var capacity: int = _guardian_capacity_for(training_deployment_mode)
	if next_team.size() > capacity:
		set_notice("La formación admite %d guardian%s con los puestos y el perfil actuales." % [capacity, "es" if capacity != 1 else ""])
		return
	selected_team = next_team
	if not _persist_roster_configuration():
		selected_team = previous_team
		set_notice("No se guardó el roster. " + profile.last_error)
		return
	show_hub()

func start_run() -> void:
	deployment_mode = "legacy_static" if expedition_run else training_deployment_mode
	runtime_profile_id = str(_runtime_profile_for_mode(deployment_mode).get("profile_id", "legacy-reference"))
	guardian_capacity = _guardian_capacity_for(deployment_mode, runtime_profile_id)
	var valid_roster_size: bool = selected_team.size() == 2 if deployment_mode == "legacy_static" else selected_team.size() >= 2 and selected_team.size() <= guardian_capacity
	if not valid_roster_size or selected_team.size() > guardian_capacity:
		set_notice("Prepara %s hasta %d guardianes antes de defender el santuario." % ["dos guardianes para la comparación estática" if deployment_mode == "legacy_static" else "un escuadrón dentro de su capacidad", guardian_capacity])
		return
	if expedition_run:
		if selected_team.size() != 2:
			set_notice("La incursión conserva su pareja de dos guardianes.")
			return
		for hero_id: String in selected_team:
			if equipment.get(hero_id, "balanced") not in expedition.data.get("owned", ["balanced"]):
				set_notice("Compra ese equipo en la armería o elige Entrenamiento para probarlo gratis.")
				return
	selected_roster = _roster_for_run()
	if selected_roster.size() != selected_team.size():
		set_notice("No pude resolver todas las instancias del roster. Se conservó el perfil y no inició la partida.")
		return
	var previous_profile: Dictionary = profile.data.duplicate(true)
	profile.data["team"] = selected_team.duplicate()
	profile.data["formation"] = formation.duplicate()
	profile.data["talents"] = talents.duplicate()
	profile.data["defense_mode"] = defense_mode
	profile.data["mobile_defenders"] = mobile_defenders
	profile.data["tree_addons"] = tree_addons
	profile.data["addon_loadout"] = addon_loadout.duplicate()
	if not expedition_run:
		profile.data["training_deployment_mode"] = training_deployment_mode
		profile.data["training_scenario_duration"] = training_scenario_duration
	if not profile.read_only:
		var runtime: Dictionary = _runtime_profile(runtime_profile_id)
		var runtime_max: int = int(runtime.get("max_deployed_guardians", 2))
		var cost_limit: int = int(runtime.get("max_roster_cost", 7))
		if not profile.set_active_roster(selected_roster, guardian_capacity, runtime_max, cost_limit):
			profile.data = previous_profile
			set_notice("El roster excede puestos, integrantes, perfil de ejecución o coste %d. %s" % [cost_limit, profile.last_error])
			return
	else:
		# A protected save may still run a free training session with in-memory state.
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
	run_seed = int(_command_line_seed_option().get("value", 42))
	run_id = "%d-%d" % [Time.get_ticks_usec(), randi()]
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
	var top: HBoxContainer = HBoxContainer.new()
	content.add_child(top)
	wave_label = _label("Ritual", 17 if compact else 20)
	wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_label.custom_minimum_size.x = 64 if _narrow_portrait() else (92 if compact and portrait else 0)
	wave_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(wave_label)
	timer_label = _label("02:00", 14 if compact else 18, GOLD)
	top.add_child(timer_label)
	top.add_theme_constant_override("separation", 2 if _narrow_portrait() else (3 if compact and portrait else (5 if compact else 10)))
	if compact:
		pause_button = null
	else:
		pause_button = _compact_button("Pausar", _toggle_pause)
		top.add_child(pause_button)
	top.add_child(_menu_button(true))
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
	overlay.add_theme_constant_override("margin_top", 62)
	var bottom_margin: int = 198 if portrait else (58 if compact else 120)
	if deployment_mode == "assigned_posts":
		bottom_margin = 110
	overlay.add_theme_constant_override("margin_bottom", bottom_margin)
	if compact and not portrait and deployment_mode != "assigned_posts":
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
	heart.custom_minimum_size.x = 68 if _narrow_portrait() else (80 if compact else 174)
	if _narrow_portrait():
		heart.size_flags_horizontal = Control.SIZE_SHRINK_END
	heart.add_theme_constant_override("separation", 3)
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heart_title: HBoxContainer = HBoxContainer.new()
	heart_title.add_theme_constant_override("separation", 2 if _narrow_portrait() else 6)
	heart_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heart.add_child(heart_title)
	heart_title.add_child(_label("ÁRBOL" if defense_mode == "tree" else ("CRISTAL" if compact else "CORAZÓN"), 12 if compact else 11, Color("f5e8bf")))
	core_health_label = _label("100%", 12 if compact else 13, GOLD)
	core_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	core_health_label.size_flags_horizontal = Control.SIZE_SHRINK_END if _narrow_portrait() else Control.SIZE_EXPAND_FILL
	core_health_label.custom_minimum_size.x = 30 if _narrow_portrait() else 0
	heart_title.add_child(core_health_label)
	if defense_mode != "tree":
		defense_row.add_child(heart)
	core_bar = _meter(heart)
	core_bar.custom_minimum_size.y = 7
	if _narrow_portrait():
		core_bar.custom_minimum_size.x = 64
	if defense_mode == "tree":
		top.add_child(heart)
		top.move_child(heart, 2)
		hud.remove_child(defense_row)
		defense_row.queue_free()
	opportunity_label = _paragraph("", 12 if compact else 13, Color("f3d894"))
	opportunity_label.max_lines_visible = 2
	opportunity_label.add_theme_color_override("font_shadow_color", Color("101b26"))
	opportunity_label.add_theme_constant_override("shadow_offset_y", 2)
	opportunity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(opportunity_label)
	objective_label = _paragraph("", 12 if compact else 13, Color("f5e8bf"))
	objective_label.max_lines_visible = 1
	objective_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	objective_label.add_theme_color_override("font_shadow_color", Color("101b26"))
	objective_label.add_theme_constant_override("shadow_offset_x", 1)
	objective_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(objective_label)
	tree_attack_label = _paragraph("", 12 if compact else 13, GOLD)
	tree_attack_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tree_attack_label)
	var dock_panel: PanelContainer = PanelContainer.new()
	dock_panel.add_theme_stylebox_override("panel", _box(PANEL, BORDER, 7, 8 if compact else 12))
	if compact and not portrait and deployment_mode != "assigned_posts":
		dock_panel.custom_minimum_size.x = 220
		dock_panel.size_flags_horizontal = Control.SIZE_FILL
		dock_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		arena_parent.add_child(dock_panel)
	else:
		content.add_child(dock_panel)
	if deployment_mode == "assigned_posts" and not _is_iteration14_training():
		_build_assigned_signature_dock(dock_panel)
		_append_emergency(top)
	elif _is_iteration14_training():
		# Iteration 14 owns its own focus, powers, emergency and pause controls.
		pass
	elif portrait:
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
	if _is_iteration14_training():
		# La HUD nueva ocupa el stage completo; quitamos el overlay de objetivos legado
		# para que no tape el mapa ni comparta estados visuales con la batalla.
		arena.remove_child(overlay)
		overlay.queue_free()
	_compose_battle_overlay(arena, top, dock_panel)
	if not reuse:
		var battle_config: Dictionary = {"run_id": run_id, "team": selected_team.duplicate(), "seed": run_seed, "talents": talents.duplicate(), "defender_sectors": _formation_array(), "equipment": equipment.duplicate(), "defense_mode": defense_mode, "mobile_defenders": mobile_defenders, "tree_addons": tree_addons, "addon_loadout": addon_loadout.duplicate(), "deployment_mode": deployment_mode, "guardian_capacity": guardian_capacity, "eligible_guardian_count": get_eligible_guardian_count(), "runtime_profile_id": runtime_profile_id, "roster": selected_roster.duplicate(true)}
		battle_config["manual_tree_control"] = _is_iteration14_training()
		if _is_iteration14_training():
			battle_config["scenario_file"] = _scenario_file(training_scenario_duration, 2)
		var capture_mode: bool = "--capture" in OS.get_cmdline_user_args()
		var seed_option: Dictionary = _command_line_seed_option()
		if capture_mode and not seed_option.get("provided", false):
			battle_config.erase("seed")
		if capture_mode:
			battle_config["diagnostic_scenario_id"] = "learning_14" if _is_iteration14_training() else ("learning_13" if deployment_mode == "assigned_posts" else "learning")
		battle.setup(battle_config)
		if not battle.content_valid:
			var content_message: String = "No se pudo iniciar el combate: " + "; ".join(battle.content_errors)
			show_hub(content_message)
			return
		run_seed = int(battle.combat_seed)
		battle.set_reduced_motion(reduced_motion)
	_sync_run_controlled_guardian()
	if not reuse:
		battle.start_battle()
	_resize_battle.call_deferred(arena)
	if deployment_mode != "assigned_posts":
		_update_selected_hero()
	_on_status(battle.get_status())
	set_notice("Toca o arrastra sobre la arena para apuntar; el disparo es automático. Desliza retratos para cambiar. 1/2: poderes · Q/E: foco." if _is_iteration14_training() else ("Cada retrato activa su firma; 1–9 son accesos directos." if deployment_mode == "assigned_posts" else ("Activa tus poderes en el momento justo. Toca el retrato para cambiar de aliado." if compact else "Elige CUÁNDO activar cada poder: el objetivo se selecciona automáticamente. 1–4: poderes · Q/E: cambiar aliado · Espacio: pausa.")))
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
		if _is_iteration14_training() and element != arena:
			element.queue_free()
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
	if _is_iteration14_training():
		_install_run_progression_ui(stage)
		arena.fit_world.call_deferred()
		return
	var safe: Vector4i = viewport_adapter.safe_insets()
	var bar: PanelContainer = PanelContainer.new()
	var header_style: StyleBoxFlat = _box(Color(0.10, 0.15, 0.11, 0.88), Color("a7976b"), 16, 6)
	header_style.content_margin_left = 10
	header_style.content_margin_right = 10
	header_style.content_margin_top = 3
	header_style.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", header_style)
	stage.add_child(bar)
	var usable_width: float = maxf(0.0, get_viewport_rect().size.x - float(safe.x + safe.z) - 16.0)
	var header_width: float = minf(usable_width, 920.0 if not compact else usable_width)
	var header_bias: float = float(safe.x - safe.z) * 0.5
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.offset_left = -header_width * 0.5 + header_bias
	bar.offset_right = header_width * 0.5 + header_bias
	bar.offset_top = 8 + safe.y
	bar.add_child(top)
	stage.add_child(dock)
	if deployment_mode == "assigned_posts":
		var safe_width: float = maxf(0.0, get_viewport_rect().size.x - float(safe.x + safe.z) - 16.0)
		var portrait_width: float = 68.0 if compact and selected_roster.size() <= 4 else (60.0 if compact else (78.0 if selected_roster.size() <= 4 else 66.0))
		var desired_width: float = float(selected_roster.size()) * portrait_width + maxf(0.0, float(selected_roster.size() - 1)) * 6.0 + 22.0
		var dock_width: float = minf(desired_width, safe_width)
		var center_bias: float = float(safe.x - safe.z) * 0.5
		if compact and not portrait:
			dock.anchor_left = 0
			dock.anchor_right = 0
			dock.offset_left = 8 + safe.x
			dock.offset_right = 8 + safe.x + dock_width
		else:
			dock.anchor_left = 0.5
			dock.anchor_right = 0.5
		dock.anchor_top = 1
		dock.anchor_bottom = 1
		var dock_height: float = 108.0
		if compact and portrait and selected_roster.size() > 4:
			var dock_rows: int = ceili(float(selected_roster.size()) / 3.0)
			dock_height = 12.0 + float(dock_rows) * 103.0
		if not (compact and not portrait):
			dock.offset_left = -dock_width * 0.5 + center_bias
			dock.offset_right = dock_width * 0.5 + center_bias
		dock.offset_top = -dock_height - safe.w
		dock.offset_bottom = -8 - safe.w
	elif compact and not portrait:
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
	var dock_style: StyleBoxFlat = _box(Color(0.10, 0.15, 0.11, 0.90), Color("a7976b"), 16 if deployment_mode == "assigned_posts" else 7, 7)
	if deployment_mode == "assigned_posts":
		dock_style.content_margin_left = 8
		dock_style.content_margin_right = 8
		dock_style.content_margin_top = 5
		dock_style.content_margin_bottom = 5
	dock.add_theme_stylebox_override("panel", dock_style)
	_build_loot_panel(stage)
	arena.fit_world.call_deferred()


func _install_run_progression_ui(stage: Control) -> void:
	var hud_script: Script = load("res://scripts/run_hud.gd")
	run_hud = hud_script.new() as Control
	run_hud.name = "RunHUD"
	run_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(run_hud)
	run_hud.call("set_safe_insets", viewport_adapter.safe_insets())
	run_hud.call("configure", selected_roster, unit_info)
	run_hud.call("set_manual_tree_control", _is_iteration14_training())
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
	loot_label.text = "Botín · " + str(drop.name) + " · asigna u omite"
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
		action.tooltip_text = "%s · %s · firma" % [str(definition.get("name", definition_id)), str(skill.get("name", "Habilidad"))]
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
		"APPROACH": return "→"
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
	set_notice("La firma recarga por %.1f s." % cooldown if cooldown > 0.0 else "No hay un objetivo útil para esa firma; no gastaste la recarga.")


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
		var cooldown_text: String = ("LISTO" if ready else "SIN BLANCO") if cooldown <= 0.0 else "%ds" % ceili(cooldown)
		var short_post: String = {"north": "N", "east": "E", "south": "S", "west": "O"}.get(post_id, str(post_names.get(post_id, post_id)))
		var hero_short_name: String = hero_name
		roster_signature_details[index].text = "%s · %s" % [hero_short_name, short_post]
		roster_signature_labels[index].text = cooldown_text
		roster_signature_badges[index].text = _guardian_state_marker(state)
		var badge_tint: Color = GOLD if state in ["GUARD", "ENGAGE"] else (Color("e08063") if state in ["STALLED", "GUARD_BROKEN"] else MINT)
		roster_signature_badges[index].add_theme_color_override("font_color", badge_tint)
		roster_signature_buttons[index].disabled = paused or bool(status.get("paused", false)) or not bool(status.get("running", false))
		roster_signature_buttons[index].tooltip_text = "%s · %s\nPuesto %s · %s\n%s%s" % [hero_name, str(skill.get("name", "Firma")), str(post_names.get(post_id, post_id)), _guardian_state_label(state), "Blanco #%d. " % target_id if target_id >= 0 else "Sin blanco fijado. ", "Lista para activar." if ready else ("Recarga: %.1f s." % cooldown if cooldown > 0.0 else "El objetivo automático todavía no es útil.")]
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


func _on_run_guardian_selected(instance_id: String) -> void:
	if _roster_index_for_id(instance_id) < 0:
		return
	run_hud_selected_instance_id = instance_id
	_sync_run_controlled_guardian()


func _sync_run_controlled_guardian() -> void:
	if not _is_iteration14_training() or not is_instance_valid(battle) or not battle.has_method("set_controlled_guardian"):
		return
	if _roster_index_for_id(run_hud_selected_instance_id) < 0 and not selected_roster.is_empty():
		run_hud_selected_instance_id = str(selected_roster[0].get("roster_instance_id", ""))
	if not run_hud_selected_instance_id.is_empty():
		battle.call("set_controlled_guardian", run_hud_selected_instance_id)


func _request_run_ability(instance_id: String, ability_id: String) -> void:
	if not _is_iteration14_training() or not is_instance_valid(battle) or not battle.has_method("cast_instance_ability"):
		return
	battle.call("cast_instance_ability", instance_id, ability_id)
	_on_status(battle.get_status())


func _choose_run_upgrade(choice_id: String, option_id: String) -> void:
	if not _is_iteration14_training() or not is_instance_valid(battle) or not battle.has_method("choose_run_upgrade"):
		return
	var response: Variant = battle.call("choose_run_upgrade", choice_id, option_id)
	if response is Dictionary and not bool(response.get("accepted", false)):
		return
	if response is Dictionary and response.get("event", {}) is Dictionary:
		_record_run_upgrade_event(response["event"])
	_on_status(battle.get_status())


func _skip_run_choice(choice_id: String) -> void:
	if not _is_iteration14_training() or not is_instance_valid(battle) or not battle.has_method("skip_run_choice"):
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
		run_hud.call("update_state", composed_status)
	if is_instance_valid(run_choice_panel):
		var choice: Variant = progression.get("current_choice", status.get("current_choice", {}))
		if not choice is Dictionary:
			choice = {}
		run_choice_panel.call("update_choice", choice, {"roster_instances": selected_roster, "unit_defs": unit_info})

func _on_status(status: Dictionary) -> void:
	if screen != "battle":
		return
	last_status = status
	if _is_iteration14_training():
		_update_run_progression_ui(status)
		return
	if deployment_mode != "assigned_posts" and is_instance_valid(dock_role) and selected_slot < selected_team.size() and str(selected_team[selected_slot]) == "sentinel":
		dock_role.text = "Guardia recuperándose" if bool(status.get("paladin_retreat", false)) else "Guardia %d %% · retiene %d/2" % [roundi(float(status.get("paladin_guard", 120)) / maxf(1.0, float(status.get("paladin_guard_max", 120))) * 100.0), int(status.get("blocked_enemies", 0))]
	var wave_name: String = str(status.get("wave_name", "Ritual"))
	var wave_index: int = int(status.get("wave", 1))
	var wave_total: int = int(status.get("wave_total", 3))
	wave_label.tooltip_text = "%s · Oleada %d/%d" % [wave_name, wave_index, wave_total]
	if _narrow_portrait():
		wave_label.text = "Ola %d/%d" % [wave_index, wave_total]
	else:
		wave_label.text = "Oleada %d/%d" % [wave_index, wave_total] if compact else "%s · %d/%d" % [wave_name, wave_index, wave_total]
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
		timer_label.text = "Final" if compact else "Final · ×%d" % int(speed)
	var next_sector: int = int(status.get("next_sector", -1))
	var next_kind: String = str(status.get("next_kind", ""))
	var kind_names: Dictionary = {"sprout": "Brote", "runner": "Corredor", "brute": "Demoledor", "shaman": "Chamán"}
	var priority_threat: Dictionary = status.get("priority_threat", {})
	var opportunity: String = str(status.get("opportunity", ""))
	if not priority_threat.is_empty():
		if str(priority_threat.get("action", "")) == "heal":
			objective_label.text = ("Chamán cura · %.1f s · corta" % float(priority_threat.get("remaining_s", 0.0))) if compact else ("Chamán · cura en %.1f s · interrumpe" % float(priority_threat.get("remaining_s", 0.0)))
		else:
			var counter: String = "corta / Amparo" if "sentinel" in selected_team else "interrumpe"
			objective_label.text = ("Demoledor · %.1f s · corta" % float(priority_threat.get("remaining_s", 0.0))) if compact else ("Demoledor · golpe en %.1f s · %s" % [float(priority_threat.get("remaining_s", 0.0)), counter])
	elif opportunity.begins_with("Demoledor expuesto"):
		objective_label.text = opportunity
	elif next_sector >= 0 and next_sector < 4 and not next_kind.is_empty():
		var upcoming: Dictionary = status.get("next_encounter", {})
		var next_label: String = str(upcoming.get("label", kind_names.get(next_kind, next_kind)))
		var sector_label: String = ["Norte", "Este", "Sur", "Oeste"][next_sector]
		objective_label.text = ("%s · %.0f s · %s" % [next_label, float(status.get("next_spawn", 0)), sector_label]) if compact else ("Próximo: %s · %.0f s · %s" % [next_label, float(status.get("next_spawn", 0)), sector_label])
	else:
		objective_label.text = ("Amenazas · %d" % int(status.get("enemies", 0))) if compact else ("Elimina las %d amenazas restantes" % int(status.get("enemies", 0)))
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
	if _is_iteration14_training() and is_instance_valid(battle):
		_update_run_progression_ui(battle.get_status())
	last_result = result.duplicate(true)
	if _is_iteration14_training():
		last_result["run_progression"] = run_progression_summary.duplicate(true)
	var combat_record: Dictionary = battle.get_combat_record(result) if is_instance_valid(battle) and battle.has_method("get_combat_record") else {}
	var log_saved: bool = not combat_record.is_empty() and profile.record_combat_log(run_id, combat_record)
	var result_path: String = "user://preview_lab_last_result.json" if "--capture" in OS.get_cmdline_user_args() else "user://lab_last_result.json"
	var result_file: FileAccess = FileAccess.open(result_path, FileAccess.WRITE)
	var result_saved: bool = result_file != null
	if result_saved:
		result_file.store_string(JSON.stringify({"team": selected_team.duplicate(), "roster": selected_roster.duplicate(true), "deployment_mode": deployment_mode, "runtime_profile_id": runtime_profile_id, "guardian_capacity": guardian_capacity, "formation": formation.duplicate(), "talents": talents.duplicate(), "equipment": equipment.duplicate(), "expedition": expedition_run, "defense_mode": defense_mode, "seed": run_seed, "combat_log_saved": log_saved, "combat_log_schema_version": int(combat_record.get("schema_version", ProfileStore.COMBAT_LOG_SCHEMA_VERSION)), "result": last_result.duplicate(true)}, "\t"))
		result_file.flush()
		result_saved = result_file.get_error() == OK
		result_file.close()
	show_result(last_result, result_saved and log_saved)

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
	var run_progression: Variant = result.get("run_progression", {})
	if run_progression is Dictionary and not run_progression.is_empty():
		var level: int = int(run_progression.get("run_level", 1))
		var xp: int = int(run_progression.get("xp_total", 0))
		card.add_child(_paragraph("Incursión 14 · Nivel %d · %d XP compartidos" % [level, xp], 16, GOLD))
		var events: Variant = run_progression.get("upgrade_events", [])
		var skipped: int = 0
		var listed: int = 0
		if events is Array:
			for raw_event: Variant in events:
				if not raw_event is Dictionary:
					continue
				var event: Dictionary = raw_event
				if str(event.get("type", "")) == "choice_skipped":
					skipped += 1
					continue
				var rank_after: int = int(event.get("rank_after", 0))
				var rank_text: String = " · rango %d" % rank_after if rank_after > 0 else ""
				card.add_child(_paragraph("%s → %s%s" % [str(event.get("name", event.get("upgrade_id", "Mejora"))), _run_event_recipient_name(event), rank_text], 14, INK))
				listed += 1
		if listed == 0:
			card.add_child(_paragraph("No se eligieron mejoras en esta incursión.", 14, MUTED))
		if skipped > 0:
			card.add_child(_paragraph("Elecciones omitidas: %d" % skipped, 13, MUTED))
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
	var assigned_posts: bool = deployment_mode == "assigned_posts"
	if _is_iteration14_training():
		dialog.dialog_text = "DEFENSA ACTIVA\nToca o arrastra sobre la arena para apuntar. El guardián enfocado dispara automáticamente al último punto. Desliza los retratos o usa Q/E para cambiar; elegir un retrato solo cambia el foco.\n\nPODERES\nUsa 1 o 2 para las habilidades del guardián enfocado. Mantén un poder para leer su efecto; soltarlo no lo activa.\n\nPROGRESIÓN\nLa experiencia es compartida. Al aparecer una carta, la batalla pausa hasta elegir una mejora u omitirla. Las cartas indican destinatario, efecto y alcance.\n\nEMERGENCIA Y PAUSA\nR o el botón SOS activa el poder del árbol. Esc/P/Espacio pausa o reanuda cuando no hay una elección pendiente. El botón ⋯ permite volver al equipo tras confirmar. Tres oleadas; el ritmo sigue en ajuste."
	elif assigned_posts:
		dialog.dialog_text = "PREPARA TU DEFENSA\nElige dos guardianes y asigna a cada uno un puesto: norte, este, sur u oeste. Se mueven dentro de una zona acotada y atacan solos.\n\nELIGE EL MOMENTO\nCada retrato activa la firma de ese guardián; el objetivo se elige automáticamente. 1-9: firmas asignadas.\n\nEMERGENCIA DEL ÁRBOL\nBotón SOS o R: empuja e interrumpe a los enemigos cercanos. Una carga inicial y otra al limpiar la segunda oleada; máximo dos usos y 45 s de recarga. No consume sin enemigos cercanos. Centrar o F: volver al árbol. Pausa y opciones: Menú.\n\nBOTÍN\nAl limpiar las dos primeras oleadas puedes asignar una mejora temporal a un guardián o brote, u omitirla. No cuesta luz. Entrenar es gratis y no da recompensas. Incursión: 15 luz por victoria; derrota: 2 por oleada completada. Progreso local."
	else:
		dialog.dialog_text = "PREPARA TU DEFENSA\nElige dos guardianes, talentos, equipo y dos brotes separados.\nLos guardianes conservan su sector y atacan solos.\n\nELIGE EL MOMENTO\nActiva sus poderes; el objetivo se elige automáticamente.\n1–4: poderes. Q/E o retrato: cambiar aliado. Espacio: pausa.\n\nEMERGENCIA DEL ÁRBOL\nBotón Árbol o R: empuja e interrumpe a los enemigos cercanos.\nUna carga inicial y otra al limpiar la segunda oleada; máximo\ndos usos y 45 s de recarga. No consume sin enemigos cercanos.\nArrastra / WASD: cámara. Centrar o F: volver al árbol.\n\nBOTÍN\nAl limpiar las dos primeras oleadas puedes asignar una mejora\ntemporal a un guardián o brote, u omitirla. No cuesta luz.\nEntrenar es gratis y no da recompensas. Incursión: 15 luz por\nvictoria; derrota: 2 por oleada completada. Progreso local."

	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	if compact:
		if _is_iteration14_training():
			dialog.dialog_text = "Toca o arrastra sobre la arena para apuntar; el guardián dispara automáticamente al último punto. Desliza los retratos o usa Q/E para cambiar. 1/2 activa sus poderes; mantenlos para leerlos sin lanzarlos. R usa el SOS; Esc/P/Espacio pausa. Las cartas de progreso pausan la batalla hasta elegir u omitir. El botón ⋯ vuelve al equipo tras confirmar."
		elif assigned_posts:
			dialog.dialog_text = "Derrota las tres fases y elimina sus refuerzos; el árbol debe seguir vivo.\n\nEn Guardianes asigna Norte, Este, Sur u Oeste. Los ataques normales son automáticos y cada retrato activa la firma de ese guardián; usa 1–9 como atajos.\n\nEl botón SOS o R interrumpe amenazas cercanas. Centrar o F vuelve al árbol; en Menú puedes pausar o volver al equipo.\n\nAnticipa golpes, interrumpe curaciones y combina habilidades. El botín entre oleadas se puede asignar o descartar."
		else:
			dialog.dialog_text = "Derrota tres oleadas y elimina sus últimos refuerzos. El reloj no concede la victoria: el árbol debe seguir vivo.\n\nAtaques normales automáticos. Tú activas los poderes; el juego elige su objetivo.\n\nToca el retrato del compañero o desliza el principal para cambiar de guardián.\n\nLos brotes del árbol disparan solos dentro de su zona. La emergencia del árbol tiene como máximo dos usos. El Paladín protege el núcleo y recupera su guardia sin abandonar su puesto.\n\nAnticipa golpes, interrumpe curaciones y combina raíces con estallido. En Menú puedes pausar o volver al equipo."
		dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dialog.popup_centered(Vector2i(mini(500, int(get_viewport_rect().size.x) - 24), mini(560, int(get_viewport_rect().size.y) - 24)))
	else:
		dialog.popup_centered(Vector2i(810, 620))

func _input(event: InputEvent) -> void:
	if screen != "battle" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if _is_iteration14_training():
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
