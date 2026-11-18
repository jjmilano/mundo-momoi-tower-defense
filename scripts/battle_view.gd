extends Node2D
## Perfiles cuyo ataque principal es el círculo del árbol (K1 iteración 29).
const TREE_CONTROL_PROFILE_IDS: Array[String] = ["tree_command_20", "combat_29"]

const L10nScript = preload("res://scripts/l10n.gd")

const MANUAL_MELEE_HALF_ANGLE: float = 0.62
const ATTACK_CUE_DURATION: float = 0.28
const ATTACK_WINDUP_WINDOW: float = 0.18
## Layered sanctuary presentation with procedural cues. Gameplay belongs to Battle.
const CENTER := Vector2(450, 350)
const RADII := [175.0]
const WALL_RADIUS := 175.0
var sprite_catalog: Dictionary = {}
var sprite_textures: Dictionary = {}
var world: Variant
var reduced_motion := false
var high_contrast := false
var preview_mode := false
var clock := 0.0
var decoration: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var labels: Array[Dictionary] = []
var pulses: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var shake := 0.0
var visual_rng := RandomNumberGenerator.new()
var field_size := Vector2(900, 690)
var terrain_texture: Texture2D
var oak_texture: Texture2D
var sanctuary_base_texture: Texture2D
var painted_art: bool = false
var painted_textures: Dictionary = {}
var painted_regions: Dictionary = {}
var xp_motes: Array[Dictionary] = []
var terrain_sprite: Sprite2D
var oak_sprite: Sprite2D
var forest_material: ShaderMaterial
var oak_material: ShaderMaterial
var hover_skill_index := -1
var threat_cues: Dictionary = {}
var core_flash := 0.0
var previous_core := -1.0
var hero_motion: Dictionary = {}
var hero_motion_direction: Dictionary = {}
var guardian_visual_states: Array[Dictionary] = []
var guardians_by_slot: Dictionary = {}
var guardians_by_id: Dictionary = {}
var guardian_trails: Dictionary = {}
var guardian_previous_by_id: Dictionary = {}
var guardian_attack_cues: Dictionary = {}
var guardian_hit_reactions: Dictionary = {}
var signature_target_cues: Dictionary = {}
var impact_marks: Array[Dictionary] = []
var attack_impact_cues: Dictionary = {}
var latest_status: Dictionary = {}

func set_preview_skill(index: int) -> void:
	hover_skill_index = index
	queue_redraw()

func setup(battle_node: Node2D) -> void:
	world = battle_node
	if not world.threat_started.is_connected(_on_threat_started): world.threat_started.connect(_on_threat_started)
	if not world.threat_resolved.is_connected(_on_threat_resolved): world.threat_resolved.connect(_on_threat_resolved)
	if world.has_signal("guardian_state_changed") and not world.is_connected("guardian_state_changed", _on_guardian_state_changed):
		world.connect("guardian_state_changed", _on_guardian_state_changed)
	if world.has_signal("guardian_target_changed") and not world.is_connected("guardian_target_changed", _on_guardian_target_changed):
		world.connect("guardian_target_changed", _on_guardian_target_changed)
	if world.has_signal("signature_cast") and not world.is_connected("signature_cast", _on_signature_cast):
		world.connect("signature_cast", _on_signature_cast)
	if world.has_signal("status_changed") and not world.is_connected("status_changed", _on_world_status_changed):
		world.connect("status_changed", _on_world_status_changed)
	if ResourceLoader.exists("res://assets/maps/clearwood-08.png"):
		terrain_texture = load("res://assets/maps/clearwood-08.png")
	if ResourceLoader.exists("res://assets/maps/heart-oak-08.png"):
		oak_texture = load("res://assets/maps/heart-oak-08.png")
	_load_painted_art()
	_build_shader_sprites()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if painted_art else CanvasItem.TEXTURE_FILTER_NEAREST
	_load_sprites()
	visual_rng.seed = 44
	decoration.clear()
	for i in range(230):
		var p := Vector2(visual_rng.randf_range(22, 878), visual_rng.randf_range(38, 660))
		var d := p - CENTER
		var path := minf(absf(d.x), absf(d.y)) < 23.0
		decoration.append({"p": p, "size": visual_rng.randf_range(2, 9), "type": visual_rng.randi_range(0, 4), "shade": visual_rng.randf(), "path": path})
	if world.has_signal("feedback") and not world.is_connected("feedback", _feedback):
		world.connect("feedback", _feedback)
	_refresh_guardian_states(world.get_status() if world.has_method("get_status") else {})
	queue_redraw()

func _load_painted_art() -> void:
	var terrain_path: String = "res://assets/iteration14/terrain/santuario-cuatro-accesos.png"
	if not ResourceLoader.exists(terrain_path): return
	painted_art = true
	terrain_texture = load(terrain_path)
	var tree_path: String = "res://assets/iteration14/props/arbol-sagrado-ambar.png"
	if ResourceLoader.exists(tree_path): oak_texture = load(tree_path)
	for path: String in ["res://assets/iteration14/props/recinto-rombo-cuatro-accesos-v3.png"]:
		if ResourceLoader.exists(path):
			sanctuary_base_texture = load(path)
			break
	var actor_paths: Dictionary = {
		"sentinel": "heroes/paladin-combate.png", "archer": "heroes/vigia.png", "mage": "heroes/tejedor.png",
		"sprout": "enemies/sprout.png", "runner": "enemies/runner.png", "brute": "enemies/brute.png", "shaman": "enemies/shaman.png"
	}
	for key: String in actor_paths:
		var path: String = "res://assets/iteration14/" + str(actor_paths[key])
		if not ResourceLoader.exists(path): continue
		var texture: Texture2D = load(path)
		painted_textures[key] = texture
		# Trim transparent canvas at rendering time; source pixels remain untouched.
		var source: Image = texture.get_image()
		painted_regions[key] = Rect2(source.get_used_rect()) if source != null else Rect2(Vector2.ZERO, texture.get_size())
	var autumn_boss_path := "res://assets/iteration16/enemies/ciervo-ceniza.png"
	if ResourceLoader.exists(autumn_boss_path):
		var boss_texture: Texture2D = load(autumn_boss_path)
		painted_textures["boss_autumn"] = boss_texture
		var boss_image: Image = boss_texture.get_image()
		painted_regions["boss_autumn"] = Rect2(boss_image.get_used_rect()) if boss_image != null else Rect2(Vector2.ZERO, boss_texture.get_size())

func set_encounter_terrain(encounter: String) -> void:
	var path := "res://assets/iteration16/terrain/santuario-otonio.png" if encounter == "iteration_16_autumn" else "res://assets/iteration14/terrain/santuario-cuatro-accesos.png"
	if not ResourceLoader.exists(path):
		return
	terrain_texture = load(path)
	if is_instance_valid(terrain_sprite):
		terrain_sprite.texture = terrain_texture
		terrain_sprite.scale = Vector2.ONE * (1600.0 / terrain_texture.get_width())
	queue_redraw()

func _draw_painted_actor(key: String, feet: Vector2, height: float, identity: String = "", tint: Color = Color.WHITE, outline: bool = false, visual_scale: Vector2 = Vector2.ONE, visual_offset: Vector2 = Vector2.ZERO) -> bool:
	if not painted_textures.has(key): return false
	var texture: Texture2D = painted_textures[key]
	var region: Rect2 = painted_regions[key]
	if region.size.y <= 0: return false
	var actor_size: Vector2 = region.size * (height / region.size.y) * visual_scale
	var offset: Vector2 = visual_offset
	if not reduced_motion and guardian_attack_cues.has(identity):
		var cue: Dictionary = guardian_attack_cues[identity]
		var duration: float = maxf(0.01, float(cue.get("duration", ATTACK_CUE_DURATION)))
		var progress: float = 1.0 - clampf(float(cue.get("life", 0.0)) / duration, 0.0, 1.0)
		var draw_back: float = -2.0 * smoothstep(0.0, 0.2, progress) if progress < 0.2 else 0.0
		var release: float = 0.0
		if progress >= 0.2 and progress < 0.62:
			release = lerpf(-2.0, 1.0, smoothstep(0.2, 0.62, progress))
		elif progress >= 0.62:
			release = lerpf(1.0, 0.0, smoothstep(0.62, 1.0, progress))
		var reach: float = 5.5 if key == "sentinel" else (4.2 if key == "archer" else 3.4)
		var pose: float = (draw_back if progress < 0.2 else release) * reach
		offset = Vector2(cue.get("direction", Vector2.RIGHT)) * pose
	if not identity.is_empty():
		draw_arc(feet + Vector2(0, 3), 19, 0, TAU, 24, Color("e5d6a7", 0.7), 1.5, true)
	var destination: Rect2 = Rect2(feet + offset - Vector2(actor_size.x * 0.5, actor_size.y), actor_size)
	if outline:
		# Silueta oscura para separar al guardián activo de la copa del árbol sin
		# mover su origen de ataque ni cambiar hitboxes.
		var step: float = 1.7 * _ui_scale()
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			draw_texture_rect_region(texture, Rect2(destination.position + direction.normalized() * step, destination.size), region, Color(0.04, 0.09, 0.07, 0.9))
	draw_texture_rect_region(texture, destination, region, tint)
	return true

func _build_shader_sprites() -> void:
	if terrain_texture != null and not is_instance_valid(terrain_sprite):
		terrain_sprite = Sprite2D.new()
		terrain_sprite.texture = terrain_texture
		terrain_sprite.position = CENTER
		terrain_sprite.scale = Vector2.ONE * (1600.0 / terrain_texture.get_width()) if painted_art else Vector2(1600, 1600) / terrain_texture.get_size()
		terrain_sprite.show_behind_parent = true
		forest_material = ShaderMaterial.new()
		forest_material.shader = load("res://assets/shaders/forest_light.gdshader")
		terrain_sprite.material = forest_material
		add_child(terrain_sprite)
	if oak_texture != null and not painted_art and not is_instance_valid(oak_sprite):
		oak_sprite = Sprite2D.new()
		oak_sprite.texture = oak_texture
		oak_sprite.position = CENTER + Vector2(0, -62.5)
		oak_sprite.scale = Vector2(190, 175) / oak_texture.get_size()
		oak_sprite.show_behind_parent = true
		oak_material = ShaderMaterial.new()
		oak_material.shader = load("res://assets/shaders/heart_oak.gdshader")
		oak_sprite.material = oak_material
		add_child(oak_sprite)

func _refresh_guardian_states(status: Dictionary = {}) -> void:
	guardian_visual_states.clear()
	guardians_by_slot.clear()
	guardians_by_id.clear()
	if world == null:
		latest_status.clear()
		return
	latest_status = status if not status.is_empty() else (world.get_status() if world.has_method("get_status") else {})
	var raw_states: Variant = latest_status.get("guardians", latest_status.get("guardian_states", []))
	if not raw_states is Array and world.has_method("get_guardian_states"):
		raw_states = world.get_guardian_states()
	if raw_states is Array:
		for index: int in range(raw_states.size()):
			if not raw_states[index] is Dictionary:
				continue
			var guardian: Dictionary = raw_states[index]
			var slot: int = int(guardian.get("slot", index))
			var identity: String = _guardian_identity(guardian, slot)
			guardian["_visual_identity"] = identity
			guardian_visual_states.append(guardian)
			guardians_by_slot[slot] = guardian
			guardians_by_id[identity] = guardian

func _guardian_for_slot(slot: int) -> Dictionary:
	return guardians_by_slot.get(slot, {})

func _guardian_identity(guardian: Dictionary, slot: int) -> String:
	var identity: String = str(guardian.get("roster_instance_id", ""))
	return identity if not identity.is_empty() else "slot:%d" % slot

func _guardian_position(slot: int, guardian: Dictionary) -> Vector2:
	if world != null and slot >= 0 and world.has_method("_slot_position"):
		return world._slot_position(slot)
	var value: Variant = guardian.get("position", null)
	if value is Vector2:
		return value
	return CENTER

func _guardian_anchor(slot: int, guardian: Dictionary) -> Vector2:
	if world != null and slot >= 0 and world.has_method("_home_position"):
		return world._home_position(slot)
	var value: Variant = guardian.get("anchor", null)
	if value is Vector2:
		return value
	return _guardian_position(slot, guardian)

func _enemy_by_id(enemy_id: int) -> Dictionary:
	if world == null or enemy_id < 0:
		return {}
	for enemy: Dictionary in world.enemies:
		if int(enemy.get("id", -1)) == enemy_id and float(enemy.get("hp", 0.0)) > 0.0:
			return enemy
	return {}

func _enemy_world_position(enemy: Dictionary) -> Vector2:
	return CENTER + Vector2.from_angle(float(enemy.get("angle", 0.0))) * float(enemy.get("distance", 0.0))

func _guardian_state_color(state: String) -> Color:
	match state:
		"ACQUIRE": return Color("c8cf91")
		"APPROACH": return Color("d6be78")
		"ENGAGE": return Color("d59b70")
		"RETURN": return Color("9cc7b4")
		"STALLED": return Color("e7a47c")
		"GUARD_BROKEN": return Color("dfb476")
		_: return Color("c4d0a2")

func _draw_guardian_anchors() -> void:
	for guardian: Dictionary in guardian_visual_states:
		var slot: int = int(guardian.get("slot", -1))
		var anchor: Vector2 = _guardian_anchor(slot, guardian)
		var position_now: Vector2 = _guardian_position(slot, guardian)
		var displaced: bool = position_now.distance_to(anchor) > 13.0
		var tint: Color = Color("dfc98a", 0.72 if displaced else 0.38)
		_ellipse(anchor + Vector2(0, 4), Vector2(15, 6), Color(0.08, 0.14, 0.1, 0.48))
		draw_arc(anchor, 13, 0, TAU, 20, tint, 1.6, true)
		for angle: float in [0.0, PI / 2.0, PI, PI * 1.5]:
			var direction: Vector2 = Vector2.from_angle(angle)
			draw_line(anchor + direction * 8, anchor + direction * 13, tint, 1.5, true)
		_poly([anchor + Vector2(0, -4), anchor + Vector2(4, 0), anchor + Vector2(0, 4), anchor + Vector2(-4, 0)], Color("a88c57", 0.8 if displaced else 0.5))

## Sólo señal visual: en combat_29 los guardianes no atacan, canalizan hacia el Árbol.
## El daño lo sigue calculando battle.gd; este trazo no participa del combate.
func _channels_to_tree() -> bool:
	if world == null:
		return false
	if str(world.get("combat_profile_id")) != "combat_29":
		return false
	return not bool(latest_status.get("guardian_auto_attacks_enabled", false))

func _draw_guardian_channels() -> void:
	if not _channels_to_tree():
		return
	var phase: float = 0.0 if reduced_motion else float(Time.get_ticks_msec() % 2400) / 2400.0
	var breathe: float = 0.5 + 0.5 * sin(phase * TAU)
	var focus: Vector2 = CENTER + Vector2(0, -10)
	for guardian: Dictionary in guardian_visual_states:
		var slot: int = int(guardian.get("slot", -1))
		var position_now: Vector2 = _guardian_position(slot, guardian)
		var origin: Vector2 = position_now + Vector2(0, -6)
		var alpha: float = 0.20 + 0.14 * breathe
		draw_line(origin, focus, Color(0.27, 0.42, 0.22, alpha * 0.9), 2.1, true)
		draw_line(origin, focus, Color(0.86, 0.97, 0.72, alpha), 0.9, true)
		var spark: Vector2 = origin.lerp(focus, 0.5 + 0.5 * breathe)
		draw_circle(spark, 2.2, Color(0.92, 1.0, 0.78, alpha + 0.30))

func _draw_guardian_trails() -> void:
	if reduced_motion:
		return
	for identity: Variant in guardian_trails.keys():
		var trail: Array = guardian_trails[identity]
		var newest: Dictionary = {}
		for segment: Dictionary in trail:
			var alpha: float = clampf(float(segment.get("life", 0.0)) / 0.38, 0.0, 1.0)
			var tint: Color = Color("dfc27b", alpha * 0.36) if str(segment.get("state", "")) == "APPROACH" else Color("a8d0bb", alpha * 0.36)
			draw_line(segment.from, segment.to, tint, 2.8, true)
			newest = segment
		if not newest.is_empty():
			var end_point: Vector2 = newest.to
			var direction: Vector2 = (newest.to - newest.from).normalized()
			if direction.length_squared() > 0.0:
				var head: Vector2 = end_point - direction * 7.0
				var side: Vector2 = direction.orthogonal() * 4.0
				var alpha: float = clampf(float(newest.life) / 0.38, 0.0, 1.0)
				var color: Color = Color("e1ca8e", alpha * 0.72) if str(newest.state) == "APPROACH" else Color("a8d0bb", alpha * 0.72)
				_poly([end_point, head + side, head - side], color)

func _draw_guardian_state_overlay(guardian: Dictionary, position_now: Vector2, identity: String) -> void:
	var state: String = str(guardian.get("state", "GUARD"))
	var tint: Color = _guardian_state_color(state)
	var icon: Vector2 = position_now + Vector2(0, -48)
	var direction: Vector2 = hero_motion_direction.get(identity, Vector2.UP)
	var rebuff_remaining: float = float(guardian.get("ward_rebuff_remaining_s", 0.0))
	if rebuff_remaining > 0.0:
		var rebuff_duration: float = maxf(0.1, float(guardian.get("ward_rebuff_duration_s", 4.0)))
		var rebuff_progress: float = clampf(rebuff_remaining / rebuff_duration, 0.0, 1.0)
		var rebuff_center: Vector2 = position_now + Vector2(0, -12)
		draw_arc(rebuff_center, 29.0, 0.0, TAU, 28, Color("f3d68c", 0.28), 1.4, true)
		draw_arc(rebuff_center, 29.0, -PI * 0.5, -PI * 0.5 + TAU * rebuff_progress, 28, Color("ffe7a1", 0.92), 2.1, true)
		if float(guardian.get("ward_rebuff_announce_remaining_s", 0.0)) > 0.0:
			_intent_caption(L10nScript.t("RECHAZO LISTO"), position_now + Vector2(0, -61), Color("ffe7a1"))
	match state:
		"ACQUIRE":
			draw_arc(icon, 8, -PI * 0.75, PI * 0.75, 12, tint, 2, true)
			draw_arc(icon, 13, -PI * 0.48, PI * 0.48, 12, Color(tint, 0.6), 1.5, true)
			draw_circle(icon + Vector2(0, -9), 2, tint, true, -1, true)
		"APPROACH":
			if float(hero_motion.get(identity, 0.0)) > 0.05:
				var tip: Vector2 = position_now + direction * 18.0 + Vector2(0, -9)
				var side: Vector2 = direction.orthogonal() * 5.0
				draw_line(position_now + Vector2(0, -9), tip - direction * 5.0, tint, 2.5, true)
				_poly([tip, tip - direction * 8.0 + side, tip - direction * 8.0 - side], tint)
		"ENGAGE":
			draw_line(icon + Vector2(-6, -6), icon + Vector2(6, 6), tint, 2.5, true)
			draw_line(icon + Vector2(6, -6), icon + Vector2(-6, 6), tint, 2.5, true)
			draw_circle(icon + Vector2(-7, -7), 2, tint, true, -1, true)
			draw_circle(icon + Vector2(7, 7), 2, tint, true, -1, true)
		"RETURN":
			draw_arc(icon, 10, -PI * 0.92, PI * 0.56, 18, tint, 2, true)
			var arrow: Vector2 = icon + Vector2(-8, 5)
			_poly([arrow, arrow + Vector2(8, -1), arrow + Vector2(3, 6)], tint)
		"STALLED":
			draw_line(icon + Vector2(-8, -7), icon + Vector2(-2, -2), tint, 2.5, true)
			draw_line(icon + Vector2(2, 2), icon + Vector2(8, 7), tint, 2.5, true)
			draw_line(icon + Vector2(-2, 8), icon + Vector2(3, 3), tint, 2.5, true)
			draw_line(icon + Vector2(3, -3), icon + Vector2(8, -8), tint, 2.5, true)
			draw_string(ThemeDB.fallback_font, icon + Vector2(-4, 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)
		"GUARD_BROKEN":
			if float(hero_motion.get(identity, 0.0)) > 0.05:
				var tip: Vector2 = position_now + direction * 17.0 + Vector2(0, -9)
				var side: Vector2 = direction.orthogonal() * 4.5
				draw_line(position_now + Vector2(0, -9), tip - direction * 5.0, Color("a8d0bb"), 2.2, true)
				_poly([tip, tip - direction * 8.0 + side, tip - direction * 8.0 - side], Color("a8d0bb"))
			_poly([icon + Vector2(-9, -8), icon + Vector2(8, -8), icon + Vector2(7, 4), icon, icon + Vector2(-7, 4)], Color(tint, 0.2))
			draw_polyline(PackedVector2Array([icon + Vector2(-9, -8), icon + Vector2(8, -8), icon + Vector2(7, 4), icon, icon + Vector2(-7, 4), icon + Vector2(-9, -8)]), tint, 2, true)
			draw_line(icon + Vector2(1, -7), icon + Vector2(-2, -2), Color("314138"), 2)
			draw_line(icon + Vector2(-2, -2), icon + Vector2(2, 2), Color("314138"), 2)
	var target_threat: Dictionary = guardian.get("target_threat", {})
	if bool(target_threat.get("active", false)):
		var alert: Vector2 = position_now + Vector2(16, -39)
		var alert_size: float = 10.0 if high_contrast else 7.0
		if high_contrast:
			_poly([alert + Vector2(0, -alert_size - 2), alert + Vector2(alert_size + 2, 0), alert + Vector2(0, alert_size + 2), alert + Vector2(-alert_size - 2, 0)], Color("0d0b08", 0.95))
		_poly([alert + Vector2(0, -alert_size), alert + Vector2(alert_size, 0), alert + Vector2(0, alert_size), alert + Vector2(-alert_size, 0)], Color("ffb78c") if high_contrast else Color("df9274"))
		draw_string(ThemeDB.fallback_font, alert + Vector2(-3.5 if high_contrast else -3, 4.5 if high_contrast else 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if high_contrast else 12, Color("0d0b08") if high_contrast else Color("263a32"))
	var attack: Dictionary = guardian_attack_cues.get(identity, {})
	if not attack.is_empty():
		var duration: float = maxf(0.01, float(attack.get("duration", ATTACK_CUE_DURATION)))
		var progress: float = 0.0 if reduced_motion else 1.0 - clampf(float(attack.life) / duration, 0.0, 1.0)
		var attack_direction: Vector2 = attack.get("direction", Vector2.RIGHT)
		var angle: float = attack_direction.angle()
		var opacity: float = 0.42 if reduced_motion else clampf(float(attack.life) / duration, 0.0, 1.0)
		var unit_id: String = str(attack.get("unit", ""))
		var ui: float = _ui_scale()
		if unit_id == "sentinel":
			var recovery: float = 1.0 - absf(progress * 2.0 - 1.0)
			var sword: Vector2 = position_now + Vector2(0, -20) + attack_direction * (12.0 + recovery * 4.0)
			draw_line(sword - attack_direction.orthogonal() * 6.0, sword + attack_direction * 8.0, Color("fff0c1", opacity * 0.9), 2.4 * ui, true)
			draw_arc(position_now + Vector2(0, -12), 21.0, angle - 0.58 + progress * 0.12, angle + 0.12 + progress * 0.58, 18, Color("f7df9e", opacity), 2.8 * ui, true)
		elif unit_id == "mage":
			var hand: Vector2 = position_now + Vector2(17, -27) + attack_direction * 5.0
			draw_circle(hand, (4.0 + progress * 2.0) * ui, Color("c9b8ff", opacity * 0.3), true, -1, true)
			draw_arc(hand, (7.0 + progress * 2.0) * ui, 0, TAU, 16, Color("e7ddff", opacity * 0.86), 1.4 * ui, true)
		else:
			var hand: Vector2 = position_now + Vector2(12, -12) + attack_direction * 9.0
			var draw_amount: float = 1.0 - absf(progress * 2.0 - 1.0)
			draw_line(hand - attack_direction * 10.0, hand + attack_direction * (4.0 + draw_amount * 5.0), Color("f4d994", opacity * 0.85), 1.8 * ui, true)
			draw_arc(hand, (4.0 + progress * 2.0) * ui, 0, TAU, 14, Color("fff0bd", opacity), 1.3 * ui, true)


func _guardian_windup_progress(guardian: Dictionary, active: bool) -> float:
	if reduced_motion or world == null or world.paused or bool(world.get("awaiting_choice")) or not bool(world.get("running")):
		return 0.0
	var firing: bool
	if bool(world.get("manual_tree_control")):
		firing = bool(latest_status.get("guardian_auto_attacks_enabled", false)) and str(guardian.get("state", "")) == "ENGAGE"
	else:
		firing = bool(world.get("manual_firing")) if active else str(guardian.get("state", "")) == "ENGAGE"
	if not firing:
		return 0.0
	var timer: float = float(guardian.get("attack_timer", 0.0))
	if timer <= 0.0 or timer >= ATTACK_WINDUP_WINDOW:
		return 0.0
	return clampf(1.0 - timer / ATTACK_WINDUP_WINDOW, 0.0, 1.0)


func _draw_guardian_windup(unit_id: String, position_now: Vector2, direction: Vector2, charge: float) -> void:
	if charge <= 0.0:
		return
	var tint: Color = Color("83e4c8") if unit_id == "archer" else (Color("c0acf2") if unit_id == "mage" else Color("e7b76d"))
	var ui: float = _ui_scale()
	var alpha: float = 0.22 + charge * 0.48
	var rim: float = 1.0
	var width_mul: float = 1.0
	if high_contrast:
		tint = tint.lightened(0.25)
		alpha = 0.72 + charge * 0.28
		rim = 1.28
		width_mul = 2.0
	if unit_id == "archer":
		var hand: Vector2 = position_now + Vector2(12, -16)
		if high_contrast:
			draw_arc(hand, 10.0 * ui * rim, direction.angle() - 0.46, direction.angle() + 0.46, 16, Color("0d0b08", 0.9), 1.6 * ui * width_mul + 2.0, true)
		draw_arc(hand, 10.0 * ui * rim, direction.angle() - 0.46, direction.angle() + 0.46, 16, Color(tint, alpha), 1.6 * ui * width_mul, true)
		draw_line(hand - direction.orthogonal() * 5.0 * ui, hand + direction * 10.0 * ui, Color("f5f0d7", alpha), 1.4 * ui * width_mul, true)
	elif unit_id == "mage":
		var focus: Vector2 = position_now + Vector2(17, -32)
		draw_circle(focus, (3.0 + charge * 2.0) * ui * rim, Color(tint, alpha * (0.7 if high_contrast else 0.45)), true, -1, true)
		if high_contrast:
			draw_arc(focus, (5.0 + charge * 3.0) * ui * rim, 0.0, TAU * charge, 20, Color("0d0b08", 0.9), 1.6 * ui * width_mul + 2.0, true)
		draw_arc(focus, (5.0 + charge * 3.0) * ui * rim, 0.0, TAU * charge, 20, Color(tint, alpha), 1.6 * ui * width_mul, true)
	else:
		var blade: Vector2 = position_now + Vector2(15, -20)
		if high_contrast:
			draw_arc(blade, (8.0 + charge * 5.0) * ui * rim, direction.angle() - 0.55, direction.angle() - 0.08, 12, Color("0d0b08", 0.9), 2.0 * ui * width_mul + 2.0, true)
		draw_arc(blade, (8.0 + charge * 5.0) * ui * rim, direction.angle() - 0.55, direction.angle() - 0.08, 12, Color(tint, alpha), 2.0 * ui * width_mul, true)

func _draw_guardian_target_cues() -> void:
	for guardian: Dictionary in guardian_visual_states:
		var state: String = str(guardian.get("state", "GUARD"))
		if state not in ["APPROACH", "ENGAGE", "STALLED"]:
			continue
		var target: Dictionary = _enemy_by_id(int(guardian.get("target_id", -1)))
		if target.is_empty():
			continue
		var slot: int = int(guardian.get("slot", -1))
		var line_start: Vector2 = _guardian_position(slot, guardian) + Vector2(0, -8)
		var line_end: Vector2 = _enemy_world_position(target) + Vector2(0, -5)
		var color: Color = Color("e1a17c", 0.34) if state == "STALLED" else (Color("dfc27b", 0.2) if state == "APPROACH" else Color("e4ad7f", 0.32))
		_draw_dashed_line(line_start, line_end, color, 1.6, 9.0, 7.0)
		var radius: float = 15.0
		for direction: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var corner: Vector2 = line_end + direction * radius
			draw_line(corner, corner + Vector2(-direction.x * 6.0, 0), Color(color, 0.9), 2.0, true)
			draw_line(corner, corner + Vector2(0, -direction.y * 6.0), Color(color, 0.9), 2.0, true)

func _draw_dashed_line(start_point: Vector2, end_point: Vector2, color: Color, width: float, dash_length: float, gap_length: float) -> void:
	var distance: float = start_point.distance_to(end_point)
	if distance <= 0.1:
		return
	var direction: Vector2 = (end_point - start_point) / distance
	var cursor: float = 0.0
	while cursor < distance:
		var stop: float = minf(distance, cursor + dash_length)
		draw_line(start_point + direction * cursor, start_point + direction * stop, color, width, true)
		cursor = stop + gap_length

func _ui_scale() -> float:
	# La cámara aleja el campo en pantallas estrechas. Las señales de interfaz que
	# viven dentro del mundo se compensan para no quedar por debajo de la lectura.
	var world_scale: float = absf(world.scale.x) if world != null else 1.0
	return clampf(1.0 / maxf(0.01, world_scale), 1.0, 3.0)

func _readable_font_size(base: float, minimum_on_screen: float = 11.0) -> int:
	return maxi(1, roundi(maxf(base, minimum_on_screen * _ui_scale())))

func _draw_signature_target_cues() -> void:
	for raw_id: Variant in signature_target_cues.keys():
		var target_id: int = int(raw_id)
		var enemy: Dictionary = _enemy_by_id(target_id)
		if enemy.is_empty():
			continue
		var cue: Dictionary = signature_target_cues[raw_id]
		var progress: float = 0.0 if reduced_motion else 1.0 - float(cue.life) / 0.48
		var opacity: float = 1.0 if reduced_motion else clampf(float(cue.life) / 0.48, 0.0, 1.0)
		var point: Vector2 = _enemy_world_position(enemy) + Vector2(0, -4)
		draw_arc(point, 10.0 + progress * 20.0, 0, TAU, 32, Color("f2d481", opacity), 2.5, true)
		for ray: int in range(4):
			var direction: Vector2 = Vector2.from_angle(ray * PI / 2 + PI / 4)
			draw_line(point + direction * 16.0, point + direction * (22.0 + progress * 4.0), Color("fff0bb", opacity * 0.8), 1.7, true)

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	shake = 0.0
	if reduced_motion:
		flashes.clear()
		guardian_hit_reactions.clear()
	queue_redraw()


## Alto contraste: refuerza telegrafías, avisos y marcadores de amenaza. Es puramente visual:
## no cambia daño, cadencias, radios ni tiempos de combate.
func set_high_contrast(value: bool) -> void:
	if high_contrast == value:
		return
	high_contrast = value
	queue_redraw()

func _process(delta: float) -> void:
	if world == null:
		return
	if not world.paused and not bool(world.get("awaiting_choice")):
		var dt: float = delta * float(world.time_scale)
		clock += dt
		for slot: int in range(world.team.size()):
			var state: Dictionary = _guardian_for_slot(slot)
			var identity: String = _guardian_identity(state, slot)
			var at: Vector2 = _guardian_position(slot, state)
			var before: Vector2 = guardian_previous_by_id.get(identity, at)
			var displacement: Vector2 = at - before
			var state_name: String = str(state.get("state", "GUARD"))
			var moving: bool = state_name in ["APPROACH", "RETURN", "GUARD_BROKEN"]
			hero_motion[identity] = lerpf(float(hero_motion.get(identity, 0.0)), 1.0 if displacement.length() > 0.1 else 0.0, minf(1.0, dt * 12.0))
			if displacement.length() > 0.5:
				hero_motion_direction[identity] = displacement.normalized()
			if moving and displacement.length() >= 1.2 and not reduced_motion:
				var trail: Array = guardian_trails.get(identity, [])
				trail.append({"from": before, "to": at, "life": 0.38, "state": state_name})
				while trail.size() > 18: trail.pop_front()
				guardian_trails[identity] = trail
			guardian_previous_by_id[identity] = at
		for id: Variant in guardian_trails.keys():
			var trail_items: Array = guardian_trails[id]
			for item: Dictionary in trail_items: item.life = float(item.life) - dt
			for index: int in range(trail_items.size() - 1, -1, -1):
				if float(trail_items[index].life) <= 0.0: trail_items.remove_at(index)
			if trail_items.is_empty(): guardian_trails.erase(id)
			else: guardian_trails[id] = trail_items
		core_flash = maxf(0.0, core_flash - dt)
		for mote: Dictionary in xp_motes:
			mote["life"] = float(mote["life"]) - dt
		for mote_index: int in range(xp_motes.size() - 1, -1, -1):
			if float(xp_motes[mote_index]["life"]) <= 0: xp_motes.remove_at(mote_index)
		if previous_core >= 0.0 and float(world.core) < previous_core:
			core_flash = 0.32
		previous_core = float(world.core)
		shake = maxf(0, shake - dt * 18)
		for pool in [particles, labels, pulses, flashes, impact_marks]:
			for item: Dictionary in pool:
				item.life -= dt
				if item.has("velocity") and not reduced_motion:
					item.p += item.velocity * dt
			for i in range(pool.size() - 1, -1, -1):
				if pool[i].life <= 0:
					pool.remove_at(i)
		for cue_key: Variant in attack_impact_cues.keys():
			var impact_cue: Dictionary = attack_impact_cues[cue_key]
			impact_cue.life = maxf(0.0, float(impact_cue.get("life", 0.0)) - dt)
			if float(impact_cue.life) <= 0.0:
				attack_impact_cues.erase(cue_key)
		for raw_id: Variant in threat_cues.keys():
			var cue: Dictionary = threat_cues[raw_id]
			cue["life"] = float(cue.get("life", 0.0)) - dt
			if float(cue["life"]) <= 0.0: threat_cues.erase(raw_id)
			else: threat_cues[raw_id] = cue
		for cue_id: Variant in guardian_attack_cues.keys():
			var attack_cue: Dictionary = guardian_attack_cues[cue_id]
			attack_cue["life"] = maxf(0.0, float(attack_cue.get("life", 0.0)) - dt)
			if float(attack_cue["life"]) <= 0.0: guardian_attack_cues.erase(cue_id)
			else: guardian_attack_cues[cue_id] = attack_cue
		for reaction_id: Variant in guardian_hit_reactions.keys():
			var reaction: Dictionary = guardian_hit_reactions[reaction_id]
			reaction["life"] = maxf(0.0, float(reaction.get("life", 0.0)) - dt)
			if float(reaction["life"]) <= 0.0: guardian_hit_reactions.erase(reaction_id)
			else: guardian_hit_reactions[reaction_id] = reaction
		for target_id: Variant in signature_target_cues.keys():
			var signature_cue: Dictionary = signature_target_cues[target_id]
			signature_cue["life"] = maxf(0.0, float(signature_cue.get("life", 0.0)) - dt)
			if float(signature_cue["life"]) <= 0.0: signature_target_cues.erase(target_id)
			else: signature_target_cues[target_id] = signature_cue
	if forest_material != null:
		forest_material.set_shader_parameter("phase_time", clock)
		forest_material.set_shader_parameter("motion_amount", 0.0 if reduced_motion else 1.0)
	if oak_material != null:
		oak_material.set_shader_parameter("phase_time", clock)
		oak_material.set_shader_parameter("motion_amount", 0.0 if reduced_motion else 1.0)
		oak_material.set_shader_parameter("health", clampf(float(world.core) / maxf(1.0, float(world.core_max)), 0, 1))
		oak_material.set_shader_parameter("hurt", clampf(core_flash * 3.0, 0, 1))
	position = Vector2.ZERO if reduced_motion else Vector2(sin(clock * 83), cos(clock * 71)) * shake
	queue_redraw()

func _on_threat_started(enemy_id: int, kind: String, _duration: float) -> void:
	threat_cues[enemy_id] = {"life": 0.45, "kind": kind, "outcome": "started"}
	queue_redraw()

func _on_threat_resolved(enemy_id: int, outcome: String) -> void:
	threat_cues[enemy_id] = {"life": 0.35, "kind": "", "outcome": outcome}
	queue_redraw()

func _on_guardian_state_changed(roster_instance_id: Variant, _from_state: String, to_state: String) -> void:
	var identity: String = str(roster_instance_id)
	var guardian: Dictionary = guardians_by_id.get(identity, {})
	if not guardian.is_empty(): guardian["state"] = to_state
	var slot: int = int(guardian.get("slot", -1))
	var point: Vector2 = _guardian_position(slot, guardian) if slot >= 0 else CENTER
	if not reduced_motion:
		var tint: Color = _guardian_state_color(to_state)
		pulses.append({"p": point, "life": 0.32, "color": tint, "kind": "guardian_state", "radius": 26, "sector": 0})
	queue_redraw()

func _on_guardian_target_changed(roster_instance_id: Variant, target_id: int) -> void:
	var guardian: Dictionary = guardians_by_id.get(str(roster_instance_id), {})
	if not guardian.is_empty(): guardian["target_id"] = target_id
	var slot: int = int(guardian.get("slot", -1))
	var point: Vector2 = _guardian_position(slot, guardian) if slot >= 0 else CENTER
	var target: Dictionary = _enemy_by_id(target_id)
	var target_point: Vector2 = _enemy_world_position(target) if not target.is_empty() else point
	if not reduced_motion:
		pulses.append({"p": target_point, "life": 0.38, "color": Color("d6be78"), "kind": "target_lock", "radius": 18, "sector": 0})
	queue_redraw()

func _on_signature_cast(roster_instance_id: Variant, ability_id: String, target_ids: Array) -> void:
	var guardian: Dictionary = guardians_by_id.get(str(roster_instance_id), {})
	var slot: int = int(guardian.get("slot", -1))
	var origin: Vector2 = _guardian_position(slot, guardian) if slot >= 0 else CENTER
	for raw_id: Variant in target_ids:
		var target_id: int = int(raw_id)
		var enemy: Dictionary = _enemy_by_id(target_id)
		if enemy.is_empty():
			continue
		signature_target_cues[target_id] = {"life": 0.48, "ability_id": ability_id, "origin": origin}
	queue_redraw()

func _on_world_status_changed(status: Dictionary) -> void:
	_refresh_guardian_states(status)
	queue_redraw()


func _track_guardian_attack(kind: String, origin: Vector2, slot: int) -> void:
	if slot < 0 or slot >= world.team.size():
		return
	var guardian: Dictionary = _guardian_for_slot(slot)
	if guardian.is_empty():
		return
	var slot_origin: Vector2 = _guardian_position(slot, guardian)
	var manual_origin: Vector2 = Vector2(world.call("_manual_attack_origin", slot)) if world.has_method("_manual_attack_origin") else slot_origin
	var matches_slot: bool = slot_origin.distance_to(origin) <= 2.0
	var matches_manual: bool = manual_origin.distance_to(origin) <= 2.0
	if not matches_slot and not matches_manual:
		return
	var identity: String = _guardian_identity(guardian, slot)
	var target: Vector2 = origin + Vector2.RIGHT
	var effect_half_angle: float = -1.0
	for effect: Dictionary in world.effects:
		var effect_origin: Vector2 = effect.get("from", origin)
		if effect_origin.distance_to(origin) <= 2.0:
			target = effect.get("to", target)
			if effect.has("half_angle"):
				effect_half_angle = float(effect.get("half_angle", -1.0))
			break
	var melee_half_angle: float = MANUAL_MELEE_HALF_ANGLE
	if world.has_method("_basic_melee_half_angle"):
		melee_half_angle = float(world.call("_basic_melee_half_angle", slot))
	if effect_half_angle >= 0.0:
		melee_half_angle = effect_half_angle
	guardian_attack_cues[identity] = {
		"life": ATTACK_CUE_DURATION,
		"duration": ATTACK_CUE_DURATION,
		"kind": kind,
		"unit": str(world.team[slot]),
		"direction": (target - origin).normalized(),
		"origin": origin,
		"reach": origin.distance_to(target),
		"half_angle": melee_half_angle
	}


func _record_guardian_hit_reaction(point: Vector2) -> void:
	var nearest_slot: int = -1
	var nearest_distance: float = INF
	for slot: int in range(world.team.size()):
		var guardian: Dictionary = _guardian_for_slot(slot)
		var distance: float = _guardian_position(slot, guardian).distance_to(point)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_slot = slot
	if nearest_slot < 0 or nearest_distance > 72.0:
		return
	var guardian: Dictionary = _guardian_for_slot(nearest_slot)
	var origin: Vector2 = _guardian_position(nearest_slot, guardian)
	var incoming: Vector2 = Vector2.UP
	var nearest_enemy_distance: float = 96.0
	for enemy: Dictionary in world.enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		var enemy_offset: Vector2 = _enemy_world_position(enemy) - origin
		if enemy_offset.length() <= nearest_enemy_distance:
			nearest_enemy_distance = enemy_offset.length()
			incoming = enemy_offset.normalized() if not enemy_offset.is_zero_approx() else Vector2.UP
	var identity: String = _guardian_identity(guardian, nearest_slot)
	guardian_hit_reactions[identity] = {
		"life": 0.24,
		"duration": 0.24,
		"direction": incoming.normalized() if not incoming.is_zero_approx() else Vector2.UP
	}


func _attack_unit_for_tint(tint: Color) -> String:
	if world == null:
		return ""
	var raw_units: Variant = world.get("unit_defs")
	if not raw_units is Dictionary:
		return ""
	for unit_id: String in ["archer", "mage", "sentinel"]:
		var definition: Dictionary = raw_units.get(unit_id, {})
		if Color(str(definition.get("color", "000000"))).to_html() == tint.to_html():
			return unit_id
	return ""


func _impact_source(family: String, point: Vector2, tint: Color) -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = INF
	if world == null:
		return best
	for effect: Dictionary in world.effects:
		var slot: int = int(effect.get("source_slot", -1))
		if slot < 0 or slot >= world.team.size() or str(world.team[slot]) != family:
			continue
		var effect_color: Color = effect.get("color", Color.WHITE)
		if effect_color.to_html() != tint.to_html():
			continue
		var center: Vector2 = effect.get("to", point)
		var radius: float = maxf(float(effect.get("manual_splash", 0.0)), float(effect.get("splash", 0.0)))
		var distance: float = center.distance_to(point)
		if family == "mage" and radius > 0.0 and distance > radius + 32.0:
			continue
		if family != "mage" and distance > 54.0:
			continue
		if distance < best_distance:
			best_distance = distance
			var origin: Vector2 = effect.get("from", center)
			best = {
				"center": center,
				"radius": radius,
				"direction": (center - origin).normalized(),
				"source_slot": slot,
				"key": "%s:%d:%d:%d:%d" % [family, roundi(origin.x), roundi(origin.y), roundi(center.x), roundi(center.y)]
			}
	return best


func _record_attack_impact(kind: String, point: Vector2, tint: Color) -> void:
	var family: String = _attack_unit_for_tint(tint)
	var source: Dictionary = _impact_source(family, point, tint)
	if family == "mage":
		var radius: float = float(source.get("radius", 0.0))
		if radius > 0.0:
			var center: Vector2 = source.get("center", point)
			var key: String = str(source.get("key", "mage:%d:%d" % [roundi(center.x), roundi(center.y)]))
			if not attack_impact_cues.has(key) and attack_impact_cues.size() >= 8:
				attack_impact_cues.erase(attack_impact_cues.keys()[0])
			attack_impact_cues[key] = {"p": center, "life": 0.36, "duration": 0.36, "radius": radius, "color": tint}
			return
	if impact_marks.size() >= 24:
		impact_marks.pop_front()
	impact_marks.append({
		"p": point,
		"life": 0.28,
		"color": tint,
		"family": family,
		"direction": source.get("direction", _attacker_direction(family, point)),
		"hit": kind == "hit"
	})


func _attacker_direction(family: String, point: Vector2) -> Vector2:
	var nearest_direction: Vector2 = Vector2.RIGHT
	var nearest_distance: float = INF
	for slot: int in range(world.team.size()):
		if str(world.team[slot]) != family:
			continue
		var origin: Vector2 = _guardian_position(slot, _guardian_for_slot(slot))
		var distance: float = origin.distance_to(point)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_direction = origin.direction_to(point)
	return nearest_direction if not nearest_direction.is_zero_approx() else Vector2.RIGHT

func _feedback(kind: String, point: Vector2, amount: float, tint: Color) -> void:
	var encounter_toast: String = ""
	match kind:
		"boss_warning": encounter_toast = L10nScript.t("JEFE · %.0f s") % maxf(1.0, amount)
		"elite_warning": encounter_toast = L10nScript.t("ÉLITE · %.0f s") % maxf(1.0, amount)
		"threat_warning": encounter_toast = L10nScript.t("AMENAZA · %.0f s") % maxf(1.0, amount)
		"truce": encounter_toast = L10nScript.t("LA HORDA SE REPLIEGA · %.0f s") % maxf(1.0, amount)
		"boss_telegraph": encounter_toast = L10nScript.t("JEFE · ") + (L10nScript.t("PULSO DE COPA") if amount >= 2.2 else L10nScript.t("GOLPE DE RAÍZ"))
		"boss_phase": encounter_toast = L10nScript.t("JEFE · FASE 2")
		"resist": encounter_toast = L10nScript.t("RESISTE · CONTROL REDUCIDO")
		"boss_defeated": encounter_toast = L10nScript.t("JEFE DERROTADO")
		"loot": encounter_toast = L10nScript.t("BOTÍN TEMPORAL · RECOGIDO")
	if not encounter_toast.is_empty():
		if labels.size() >= 32:
			labels.pop_front()
		labels.append({"p": point + Vector2(-62, -38), "velocity": Vector2(0, -12), "life": 1.25, "text": encounter_toast, "color": tint})
		if kind in ["boss_warning", "elite_warning", "boss_telegraph", "boss_phase", "boss_defeated"]:
			pulses.append({"p": point, "life": 0.65, "color": tint, "kind": kind, "radius": 58.0 if kind.begins_with("boss") else 42.0, "sector": int(world.sector)})
	if kind == "xp":
		if xp_motes.size() < 60:
			xp_motes.append({"from": point, "life": 0.65})
		return
	if kind == "upgrade":
		pulses.append({"p": CENTER, "life": 0.8, "color": Color("edce7f"), "kind": "defense", "radius": 55, "sector": 0})
	if kind in ["shot", "magic"]:
		_track_guardian_attack(kind, point, roundi(amount))
	if kind in ["guard_break", "guard_return"]:
		labels.append({"p": point + Vector2(-28, -50), "velocity": Vector2(0, -10), "life": 1.0, "text": L10nScript.t("RETIRADA") if kind == "guard_break" else L10nScript.t("GUARDIA LISTA"), "color": Color("e5c27d")})
	if kind == "guard_hit":
		if not reduced_motion:
			_record_guardian_hit_reaction(point)
		pulses.append({"p": point, "life": 0.3, "color": Color("b9dcd6"), "kind": "defense", "radius": 20, "sector": 0})
	if kind in ["interrupt", "combo"]:
		if labels.size() >= 32:
			labels.pop_front()
		labels.append({"p": point + Vector2(-35, -63), "velocity": Vector2(0, -15), "life": 0.85, "text": L10nScript.t("¡COMBO!") if kind == "combo" else L10nScript.t("CORTADO"), "color": Color("f5d98c") if kind == "combo" else Color("dce2bb")})
		pulses.append({"p": point, "life": 0.7, "color": tint, "kind": kind, "radius": 45, "sector": int(world.sector)})
	if kind == "wall_hit":
		var angle: float = (point - CENTER).angle()
		var side: int = posmod(int(floor((angle + PI / 4) / (PI / 2))) + 1, 4)
		var shields: Variant = world.get("shields")
		if shields is Array and side < shields.size() and float(shields[side]) > 0:
			pulses.append({"p": point, "life": 0.7, "color": Color("aad7dc"), "kind": "defense", "radius": 28, "sector": side})
	if pulses.size() > 16:
		pulses.pop_front()
	if kind == "hit":
		if not reduced_motion:
			flashes.append({"p": point, "life": 0.16})
		_record_attack_impact(kind, point, tint)
	if kind == "miss":
		_record_attack_impact(kind, point, tint)
	if kind in ["hit", "heal"] and labels.size() < 8:
		var crowded: bool = false
		for label: Dictionary in labels:
			if Vector2(label.p).distance_to(point + Vector2(-9, -22)) < 32.0: crowded = true
		if not crowded or kind == "heal":
			labels.append({"p": point + Vector2(-9, -22), "velocity": Vector2(0, -24), "life": 0.65, "text": ("+" if kind == "heal" else "") + str(int(amount)), "color": tint})
	if kind in ["skill", "ring", "wave", "heal", "win", "lose"]:
		var pulse_point: Vector2 = CENTER + Vector2.from_angle(int(amount) * PI / 2 - PI / 2) * WALL_RADIUS if kind == "ring" else point
		pulses.append({"p": pulse_point, "life": 0.7, "color": tint, "kind": kind, "radius": 65 if kind == "ring" else amount, "sector": int(world.sector)})
		if pulses.size() > 12:
			pulses.pop_front()
	if kind in ["death", "ring", "skill", "win", "lose"]:
		for i in range(12 if kind != "ring" else 28):
			if particles.size() >= 160:
				break
			particles.append({"p": point, "velocity": Vector2.from_angle(visual_rng.randf() * TAU) * visual_rng.randf_range(12, 85), "life": visual_rng.randf_range(0.3, 0.8), "color": tint, "size": visual_rng.randf_range(1.5, 4)})
	if kind in ["ring", "lose"] and not reduced_motion:
		shake = 1.5

func _poly(points: Array, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), tint)

func _ellipse(p: Vector2, size: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		points.append(p + Vector2(cos(i * TAU / 24), sin(i * TAU / 24)) * size)
	draw_colored_polygon(points, tint)

func _draw() -> void:
	if world == null:
		return
	_draw_ground_tiles()
	if terrain_texture == null:
		_draw_border_groves()
	for item in decoration:
		if painted_art: break
		var p: Vector2 = item.p
		var d := p - CENTER
		var radius := d.length()
		var near_wall := false
		for ring_radius: float in RADII:
			if absf(radius - ring_radius) < 25:
				near_wall = true
		if near_wall or minf(absf(d.x), absf(d.y)) < 30 or radius < 78:
			continue
		if radius < 265 and float(item.shade) > 0.025:
			continue
		if radius >= 265 and float(item.shade) > 0.16:
			continue
		var shade: float = item.shade
		if int(item.type) == 2 and radius > 270:
			_pixel_oval(p + Vector2(2, 3), Vector2(9, 4), Color("293d30"))
			draw_rect(Rect2(p.round() - Vector2(6, 4), Vector2(12, 6)), Color("707860"))
			draw_rect(Rect2(p.round() - Vector2(3, 6), Vector2(7, 3)), Color("94967a"))
		elif int(item.type) in [0, 1, 3]:
			draw_rect(Rect2(p.round(), Vector2(2, 5)), Color("697a4b"))
			draw_rect(Rect2(p.round() + Vector2(4, -3), Vector2(2, 6)), Color("82905b"))
			if shade < 0.08:
				draw_rect(Rect2(p.round() + Vector2(3, -5), Vector2(3, 3)), Color("c5b67d"))
	if not preview_mode and not bool(world.get("manual_tree_control")):
		_draw_sector()
	if str(world.get("defense_mode")) != "tree":
		for wall_sector in range(4):
			_draw_wall(wall_sector)
	_draw_shields()
	if painted_art and sanctuary_base_texture != null and not bool(world.get("manual_tree_control")):
		draw_texture_rect(sanctuary_base_texture, Rect2(CENTER - Vector2(230, 153), Vector2(460, 306)), false)
	_draw_tree()
	_draw_tree_addons()
	_draw_guardian_anchors()
	_draw_guardian_channels()
	_draw_guardian_trails()
	for slot in range(world.team.size()):
		_draw_hero(slot)
	var ordered: Array = world.enemies.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return sin(float(a.angle)) * float(a.distance) < sin(float(b.angle)) * float(b.distance))
	for enemy: Dictionary in ordered:
		_draw_enemy(enemy)
	_draw_effects()
	_draw_guardian_target_cues()
	_draw_signature_target_cues()
	# Prioridad de lectura: decoración y números por debajo de la retícula y el área efectiva.
	for mote: Dictionary in xp_motes:
		var progress: float = clampf(1.0 - float(mote["life"]) / 0.65, 0.0, 1.0)
		var origin: Vector2 = mote["from"]
		var destination: Vector2 = CENTER + Vector2(0, -45)
		var at: Vector2 = destination if reduced_motion else origin.lerp(destination, progress * progress)
		draw_circle(at, 3, Color("f4dfa0", 1.0 - progress * 0.6), true, -1, true)
	for item in particles:
		draw_circle(item.p, float(item.size), Color(item.color, minf(1, float(item.life) * 3)), true, -1, true)
	for item in labels:
		var font_size: int = _readable_font_size(18.0 if str(item.text) in [L10nScript.t("¡COMBO!"), L10nScript.t("CORTADO")] else 16.0, 11.0)
		draw_string(ThemeDB.fallback_font, item.p + Vector2(1, 2), item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("17281f"))
		draw_string(ThemeDB.fallback_font, item.p, item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(item.color, minf(1, item.life * 3)))
	_draw_manual_control_overlay()
	_draw_target_preview()

# L10n: draw_string no pasa por la auto-traducción de Godot; los rótulos
# visibles se resuelven con L10nScript.t() usando una única fuente por índice.
func _cardinal_label(index: int) -> String:
	var names: Array[String] = ["N", "E", "S", "O"]
	return L10nScript.t(names[index])

func _wall_caption(index: int, alive: bool) -> String:
	return _cardinal_label(index) + (L10nScript.t(" BRECHA") if not alive else "")

func _draw_sector() -> void:
	var counts: Array = latest_status.get("threats", [0, 0, 0, 0])
	var priority: Dictionary = latest_status.get("priority_threat", {})
	for i in range(4):
		var p := CENTER + Vector2.from_angle(i * PI / 2 - PI / 2) * 303
		var count: int = int(counts[i]) if i < counts.size() else 0
		var urgent: bool = int(priority.get("sector", -1)) == i
		var tint := Color("e4c07d") if urgent else (Color("d4d6b7") if count > 0 else Color("9ca993"))
		var pulse: float = 1.0 if reduced_motion else 0.84 + sin(clock * 5.0) * 0.12
		draw_circle(p, 19, Color("1b302a", 0.88), true, -1, true)
		draw_arc(p, 18, 0, TAU, 24, Color(tint, pulse if urgent else 0.64), 2.0 if urgent else 1.2, true)
		_poly([p + Vector2(0, -7), p + Vector2(5, 0), p + Vector2(0, 7), p + Vector2(-5, 0)], tint.darkened(0.25))
		draw_string(ThemeDB.fallback_font, p + Vector2(-5, 5), _cardinal_label(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)
		if count > 0:
			draw_circle(p + Vector2(0, 23), 9, Color("263d31"), true, -1, true)
			draw_string(ThemeDB.fallback_font, p + Vector2(-4, 27), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f0e3bd"))
		if urgent:
			var alert := p + Vector2(15, -15)
			_poly([alert + Vector2(0, -7), alert + Vector2(7, 0), alert + Vector2(0, 7), alert + Vector2(-7, 0)], Color("dc9371"))
			draw_line(alert + Vector2(0, -3), alert + Vector2(0, 1), Color("2d382f"), 2)
			draw_circle(alert + Vector2(0, 4), 1, Color("2d382f"), true, -1, true)

func _sector_start(index: int) -> float:
	return index * PI / 2 - PI * 0.75

func _draw_wall(index: int) -> void:
	# One physical wall, four independently damaged fronts (N/E/S/W).
	var alive: bool = float(world.rings[index]) > 0
	var fraction: float = clampf(float(world.rings[index]) / maxf(1, float(world.ring_max[index])), 0, 1)
	var first: float = _sector_start(index)
	var middle: float = first + PI / 4
	var base := Color("889086")
	var cap := Color("b8c0ab")
	# Dashed red inner edge marks a genuine breach; the other fronts stay intact.
	if not alive:
		for dash in range(8):
			var a: float = first + 0.06 + dash * (PI / 2 - 0.12) / 8
			draw_arc(CENTER, WALL_RADIUS - 14, a, a + 0.10, 6, Color("d79874"), 2, true)
	for pass_index in range(2):
		for brick in range(24):
			var angle: float = first + 0.025 + (brick + 0.5) / 24 * (PI / 2 - 0.05)
			var p: Vector2 = (CENTER + Vector2.from_angle(angle) * WALL_RADIUS).snapped(Vector2(2, 2))
			if not alive:
				if pass_index == 1 and brick % 3 == 0:
					draw_rect(Rect2(p + Vector2(-6, 1), Vector2(11, 5)), Color("60674f"))
					draw_rect(Rect2(p + Vector2(5, -3), Vector2(5, 4)), Color("7b7d64"))
				continue
			if pass_index == 0:
				draw_rect(Rect2(p + Vector2(-6, 3), Vector2(21, 14)), Color(0.08, 0.14, 0.1, 0.36))
				continue
			var tint: Color = base.darkened((1 - fraction) * 0.3 + float(brick % 5 == 0) * 0.055)
			draw_rect(Rect2(p - Vector2(9, 7), Vector2(18, 15)), Color("3e5142"))
			draw_rect(Rect2(p - Vector2(8, 7), Vector2(16, 12)), tint)
			draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 3)), cap.darkened((1 - fraction) * 0.25))
			if fraction < 0.6 and brick % 4 == 0:
				draw_line(p + Vector2(-2, -4), p + Vector2(2, 2), Color("435245"), 2)
				draw_line(p + Vector2(2, 2), p + Vector2(-2, 6), Color("435245"), 2)
	# Pillars at boundaries make the independent quarter walls legible.
	for edge in [first + 0.02, first + PI / 2 - 0.02]:
		var pillar: Vector2 = (CENTER + Vector2.from_angle(edge) * WALL_RADIUS).round()
		draw_rect(Rect2(pillar + Vector2(-7, -9), Vector2(14, 20)), Color("4e6150") if alive else Color("58634c"))
		if alive:
			draw_rect(Rect2(pillar + Vector2(-8, -12), Vector2(16, 6)), Color("c2c4ab"))
	if not preview_mode:
		var marker: Vector2 = (CENTER + Vector2.from_angle(middle) * (WALL_RADIUS - 30)).round()
		var caption: String = _wall_caption(index, alive)
		var tint: Color = Color("e7b08b") if not alive else Color("d5d6ad")
		draw_string(ThemeDB.fallback_font, marker + Vector2(-8 if alive else -30, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)

func _draw_shields() -> void:
	if preview_mode:
		return
	var shields: Variant = world.get("shields")
	if not shields is Array:
		return
	var shield_radius: float = 65.0 if str(world.get("defense_mode")) == "tree" else WALL_RADIUS + 18.0
	for index in range(mini(4, shields.size())):
		var remaining: float = float(shields[index])
		if remaining <= 0:
			continue
		var first: float = _sector_start(index) + 0.045
		var end: float = first + PI / 2 - 0.09
		var opacity: float = 0.85 if reduced_motion else 0.68 + sin(clock * 5) * 0.12
		draw_arc(CENTER, shield_radius, first, end, 36, Color(0.56, 0.82, 0.84, opacity), 5, true)
		draw_arc(CENTER, shield_radius + 5, first, end, 36, Color(0.77, 0.94, 0.88, opacity * 0.5), 1, true)
		var p: Vector2 = CENTER + Vector2.from_angle(first + (end - first) / 2) * (shield_radius + 21)
		_poly([p + Vector2(-8, -10), p + Vector2(8, -10), p + Vector2(8, 0), p + Vector2(0, 9), p + Vector2(-8, 0)], Color("a4d2cf"))
		draw_line(p + Vector2(0, -7), p + Vector2(0, 4), Color("426b67"), 2)
		draw_string(ThemeDB.fallback_font, p + Vector2(-10, 25), "%.1f" % remaining, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("d5e9d4"))

func _draw_tree() -> void:
	var health: float = clampf(float(world.core) / maxf(1.0, float(world.core_max)), 0, 1)
	if oak_texture != null:
		if painted_art:
			var tree_size: Vector2 = Vector2(174, 174 * oak_texture.get_height() / float(oak_texture.get_width()))
			var tree_tint: Color = Color.WHITE.lerp(Color("9f7760"), (1.0 - health) * 0.5)
			if core_flash > 0: tree_tint = Color("ffb987")
			var sway: float = 0.0 if reduced_motion else sin(clock * 1.1) * 0.6
			draw_texture_rect(oak_texture, Rect2(CENTER + Vector2(-tree_size.x / 2 + sway, -tree_size.y + 25), tree_size), false, tree_tint)
			return
		_pixel_oval(CENTER + Vector2(2, 18), Vector2(72, 23), Color(0.08, 0.14, 0.05, 0.4))
		var tint: Color = Color.WHITE.lerp(Color("b7aa85"), (1.0 - health) * 0.65)
		if core_flash > 0:
			tint = Color("ffd4ad")
		if not is_instance_valid(oak_sprite):
			draw_texture_rect(oak_texture, Rect2(CENTER + Vector2(-95, -150), Vector2(190, 175)), false, tint)
		return
	_pixel_oval(CENTER + Vector2(7, 14), Vector2(76, 30), Color(0.06, 0.15, 0.1, 0.4))
	_pixel_oval(CENTER + Vector2(-1, 9), Vector2(55, 25), Color("677457"))
	for stone in range(8):
		var at: Vector2 = CENTER + Vector2(cos(stone * TAU / 8) * 52, sin(stone * TAU / 8) * 24 + 8)
		draw_rect(Rect2(at.snapped(Vector2(2, 2)) - Vector2(7, 3), Vector2(14, 6)), Color("87927a"))
		draw_rect(Rect2(at.snapped(Vector2(2, 2)) - Vector2(6, 3), Vector2(12, 2)), Color("b4b99a"))
	for index in range(7):
		var angle: float = index * TAU / 7
		var end: Vector2 = CENTER + Vector2(cos(angle) * 48, sin(angle) * 21 + 12)
		draw_line(CENTER + Vector2(0, -9), end.round(), Color("65543a"), 9)
		draw_line(CENTER + Vector2(-1, -12), end.round() - Vector2(1, 2), Color("a08957"), 3)
	_poly([CENTER + Vector2(-21, 17), CENTER + Vector2(-14, -38), CENTER + Vector2(-33, -70), CENTER + Vector2(-12, -57), CENTER + Vector2(1, -87), CENTER + Vector2(15, -53), CENTER + Vector2(29, -69), CENTER + Vector2(16, -36), CENTER + Vector2(20, 10), CENTER + Vector2(31, 22), CENTER + Vector2(3, 17)], Color("654f36"))
	_poly([CENTER + Vector2(-10, -55), CENTER + Vector2(0, -69), CENTER + Vector2(8, -36), CENTER + Vector2(6, 12), CENTER + Vector2(-5, 8)], Color("b0955e"))
	draw_line(CENTER + Vector2(11, -47), CENTER + Vector2(12, 5), Color("886b43"), 4)
	draw_line(CENTER + Vector2(-10, -23), CENTER + Vector2(-10, 6), Color("493e2e"), 3)
	var sway: float = 0.0 if reduced_motion else roundf(sin(clock * 1.1) * 0.8)
	_draw_crown(CENTER + Vector2(sway, -85), 1.25, false, health)
	var gem: Vector2 = CENTER + Vector2(0, -15)
	var gem_tint: Color = Color("c59467").lerp(Color("f1cf72"), health)
	if core_flash > 0:
		gem_tint = Color("f5b3a0")
		_pixel_oval(gem, Vector2(32, 25), Color(0.92, 0.43, 0.31, core_flash * 0.65))
	else:
		_pixel_oval(gem, Vector2(25, 22), Color(0.95, 0.79, 0.37, 0.1 + health * 0.09))
	_poly([gem + Vector2(0, -22), gem + Vector2(13, -5), gem + Vector2(8, 14), gem + Vector2(0, 22), gem + Vector2(-12, 6), gem + Vector2(-13, -6)], gem_tint)
	_poly([gem + Vector2(0, -22), gem + Vector2(1, 16), gem + Vector2(-12, 6), gem + Vector2(-13, -6)], gem_tint.lightened(0.26))
	draw_rect(Rect2(gem + Vector2(2, -9), Vector2(5, 12)), Color("fff0bb").lerp(gem_tint, 1 - health))
	if health < 0.5:
		draw_line(gem + Vector2(1, -11), gem + Vector2(-4, -2), Color("705644"), 2)
		draw_line(gem + Vector2(-4, -2), gem + Vector2(3, 7), Color("705644"), 2)
func _draw_tree_addons() -> void:
	if not bool(world.get("tree_addons")) or not world.has_method("get_addon_positions"):
		return
	var positions: Array = world.get_addon_positions()
	for index: int in range(positions.size()):
		var loadout: Array = world.get("addon_loadout")
		var kind: String = str(loadout[index]) if index < loadout.size() else "thorn"
		if kind == "empty": continue
		var p: Vector2 = positions[index]
		var haste: Array = world.get("addon_haste_timers")
		var splash: Array = world.get("addon_splash_shots")
		if (index < haste.size() and float(haste[index]) > 0) or (index < splash.size() and int(splash[index]) > 0):
			draw_arc(p, 18, 0, TAU, 24, Color("e8cf87"), 2, true)
		var direction: Vector2 = Vector2.UP if index == 0 else Vector2.DOWN
		_ellipse(p + Vector2(0, 5), Vector2(14, 6), Color(0.12, 0.17, 0.07, 0.5))
		_poly([p + Vector2(-13, 0), p + Vector2(-21, -10), p + Vector2(-7, -8), p, p + Vector2(9, -9), p + Vector2(21, -7), p + Vector2(12, 2)], Color("537c45"))
		draw_circle(p, 11, Color("354c2f"))
		draw_circle(p + Vector2(-2, -2), 8, Color("92d0da") if kind == "frost" else Color("a6ae65"))
		draw_line(p, p + direction * 19, Color("ddbe79"), 7, true)
		draw_circle(p + direction * 19, 4, Color("6b6239"))

func _draw_hero(slot: int) -> void:
	var key: String = world.team[slot]
	var guardian: Dictionary = _guardian_for_slot(slot)
	var identity: String = _guardian_identity(guardian, slot)
	var base: Vector2 = _guardian_position(slot, guardian)
	var selected_id: String = str(latest_status.get("selected_guardian_instance_id", ""))
	var active: bool = bool(world.get("manual_tree_control")) and not selected_id.is_empty() and identity == selected_id
	var boosts: Array = world.get("hero_damage_boost_timers")
	if slot < boosts.size() and float(boosts[slot]) > 0:
		draw_arc(base, 25, 0, TAU, 24, Color("e8cf87"), 2, true)
	var movement: float = float(hero_motion.get(identity, 0.0))
	var stride: float = 0.0 if reduced_motion else sin(clock * 9.0 + slot) * movement * 2.5
	if float(guardian.get("guard_max", 0)) > 0:
		var fraction: float = float(guardian.get("guard", 0)) / float(guardian.get("guard_max", 1))
		draw_rect(Rect2(base + Vector2(-19, 16), Vector2(38, 5)), Color("28352c"))
		draw_rect(Rect2(base + Vector2(-18, 17), Vector2(36 * fraction, 3)), Color("b6d6d3") if fraction > 0.3 else Color("d9a25e"))
		if str(guardian.get("state", "")) == "GUARD_BROKEN" or bool(guardian.get("retreating", false)):
			var remaining: float = float(guardian.get("retreat_timer", guardian.get("retreat_remaining", 0.0)))
			draw_string(ThemeDB.fallback_font, base + Vector2(-22, 34), " %.0f s" % ceilf(remaining), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ead7a5"))
		elif int(guardian.get("blocked_enemies", 0)) > 0:
			draw_arc(base, 24, -PI * 0.9, -PI * 0.1, 16, Color("d9c184"), 2, true)
	var bob := 0.0 if reduced_motion else sin(clock * 2.4 + slot * 2) * 0.5 + absf(stride) * 0.4
	_ellipse(base + Vector2(2, 7), Vector2(16, 6), Color(0.06, 0.13, 0.09, 0.55))
	var p := base + Vector2(0, roundf(bob))
	var windup: float = _guardian_windup_progress(guardian, active)
	var aim_direction: Vector2 = _guardian_attack_direction(guardian, base, active)
	var visual_scale: Vector2 = Vector2.ONE
	var visual_offset: Vector2 = Vector2.ZERO
	var danger_amount: float = _guardian_danger_amount(guardian)
	var hit_reaction: Dictionary = guardian_hit_reactions.get(identity, {})
	var hit_duration: float = maxf(0.01, float(hit_reaction.get("duration", 0.24)))
	var hit_strength: float = clampf(float(hit_reaction.get("life", 0.0)) / hit_duration, 0.0, 1.0)
	if not reduced_motion:
		var breath: float = sin(clock * 2.55 + float(slot) * 1.85)
		visual_scale = Vector2(1.0 + breath * 0.008, 1.0 + breath * 0.014)
		visual_offset -= aim_direction.normalized() * (1.6 * windup)
		visual_scale.y += 0.012 * windup
		visual_scale.y -= 0.02 * danger_amount
		visual_offset.y += danger_amount * (1.2 + sin(clock * 11.0 + float(slot)) * 0.65)
		if hit_strength > 0.0:
			var incoming: Vector2 = hit_reaction.get("direction", Vector2.UP)
			visual_offset -= incoming * 3.4 * hit_strength
			visual_scale.x += 0.014 * hit_strength
			visual_scale.y -= 0.012 * hit_strength
	if painted_art and _draw_painted_actor(key, p, 67.0, identity, Color.WHITE, active, visual_scale, visual_offset):
		_draw_guardian_hit_outline(base, hit_strength)
		if active:
			_draw_manual_selection_ring(base)
		_draw_guardian_windup(key, base, aim_direction, windup)
		_draw_guardian_state_overlay(guardian, base, identity)
		return
	var vector_attack_offset: Vector2 = Vector2.ZERO
	if not reduced_motion:
		var attack_cue: Dictionary = guardian_attack_cues.get(identity, {})
		if not attack_cue.is_empty():
			var cue_duration: float = maxf(0.01, float(attack_cue.get("duration", ATTACK_CUE_DURATION)))
			var cue_progress: float = 1.0 - clampf(float(attack_cue.get("life", 0.0)) / cue_duration, 0.0, 1.0)
			var recoil: float = -2.6 * smoothstep(0.0, 0.22, cue_progress) if cue_progress < 0.22 else lerpf(-2.6, 0.9, smoothstep(0.22, 1.0, cue_progress))
			vector_attack_offset = Vector2(attack_cue.get("direction", aim_direction)) * recoil
	var body_scale: Vector2 = Vector2(1.14 * visual_scale.x, 1.14 * visual_scale.y)
	draw_set_transform(p + visual_offset + vector_attack_offset, 0, body_scale)
	p = Vector2.ZERO
	draw_arc(Vector2(0, 3), 19, 0, TAU, 20, Color("d2c397"), 2, true)
	_poly([Vector2(-13, 8), Vector2(-17, -7), Vector2(-11, -26), Vector2(-8, -34), Vector2(6, -35), Vector2(13, -25), Vector2(17, 7)], Color("26392f"))
	draw_line(p + Vector2(-5, 1), p + Vector2(-6, 9 + stride), Color("382f27"), 5, true)
	draw_line(p + Vector2(5, 1), p + Vector2(7, 9 - stride), Color("382f27"), 5, true)
	if key == "archer":
		_poly([p + Vector2(-7, -20), p + Vector2(-14, 4), p + Vector2(8, 6), p + Vector2(6, -17)], Color("456951"))
		_poly([p + Vector2(-5, -16), p + Vector2(6, -15), p + Vector2(8, 1), p + Vector2(-6, 1)], Color("ae8055"))
		draw_circle(p + Vector2(0, -21), 6, Color("e5caa0"), true, -1, true)
		_poly([p + Vector2(-8, -24), p + Vector2(0, -32), p + Vector2(8, -24)], Color("62835e"))
		draw_arc(p + Vector2(12, -11), 13, -PI / 2, PI / 2, 18, Color("d4b77c"), 2.5, true)
		draw_line(p + Vector2(12, -24), p + Vector2(12, 2), Color("e8d5a2"), 0.8, true)
		draw_line(p + Vector2(6, -12), p + Vector2(26, -12), Color("ece1b3"), 1.5, true)
	elif key == "mage":
		_poly([p + Vector2(-7, -19), p + Vector2(-13, 7), p + Vector2(13, 7), p + Vector2(6, -19)], Color("77759b"))
		draw_line(p + Vector2(0, -13), p + Vector2(2, 5), Color("b7a1bf"), 2, true)
		draw_circle(p + Vector2(0, -23), 6, Color("e8cfad"), true, -1, true)
		_poly([p + Vector2(-9, -24), p + Vector2(-10, -34), p + Vector2(-4, -39), p + Vector2(5, -38), p + Vector2(10, -31), p + Vector2(9, -15), p + Vector2(5, -18), p + Vector2(4, -29), p + Vector2(-1, -26), p + Vector2(-5, -30), p + Vector2(-7, -18)], Color("b5a4ce"))
		draw_rect(Rect2(p + Vector2(-4, -36), Vector2(8, 3)), Color("d5c8e6"))
		_poly([p + Vector2(0, -9), p + Vector2(4, -3), p + Vector2(0, 3), p + Vector2(-4, -3)], Color("9ad6d4"))
		draw_line(p + Vector2(17, 6), p + Vector2(17, -31), Color("b4a174"), 3, true)
		draw_circle(p + Vector2(17, -34), 7, Color(0.61, 0.81, 0.84, 0.15), true, -1, true)
		_poly([p + Vector2(17, -41), p + Vector2(21, -34), p + Vector2(17, -28), p + Vector2(13, -34)], Color("b9e1db"))
	else:
		_poly([p + Vector2(-8, -21), p + Vector2(-10, 4), p + Vector2(10, 4), p + Vector2(8, -21)], Color("bba574"))
		draw_circle(p + Vector2(0, -24), 7, Color("dcc48a"), true, -1, true)
		draw_line(p + Vector2(-4, -24), p + Vector2(5, -24), Color("36483d"), 2, true)
		_poly([p + Vector2(-17, -17), p + Vector2(-5, -17), p + Vector2(-5, -4), p + Vector2(-11, 3), p + Vector2(-18, -4)], Color("53788b"))
		draw_line(p + Vector2(-11, -14), p + Vector2(-11, -2), Color("d6ca8c"), 2, true)
		draw_rect(Rect2(p + Vector2(-5, -29), Vector2(10, 3)), Color("53788b"))
		# Paladin: readable sword, shield and a small consecration seal.
		draw_line(p + Vector2(14, 5), p + Vector2(14, -3), Color("66513d"), 3, true)
		draw_line(p + Vector2(9, -4), p + Vector2(19, -4), Color("dec18a"), 3, true)
		_poly([p + Vector2(12, -5), p + Vector2(12, -23), p + Vector2(14, -29), p + Vector2(17, -23), p + Vector2(16, -5)], Color("dde6de"))
		draw_line(p + Vector2(14, -24), p + Vector2(14, -6), Color("a9c9c7"), 1, true)

	var blink_phase: float = fposmod(clock + float(slot) * 1.85 + 0.8, 4.8)
	var blinking: bool = not reduced_motion and blink_phase < 0.12
	if blinking:
		draw_line(p + Vector2(-4, -22), p + Vector2(-1, -22), Color("26392f"), 1.5, true)
		draw_line(p + Vector2(2, -22), p + Vector2(5, -22), Color("26392f"), 1.5, true)
	else:
		draw_rect(Rect2(p + Vector2(-3, -23), Vector2(2, 2)), Color("26392f"))
		draw_rect(Rect2(p + Vector2(3, -23), Vector2(2, 2)), Color("26392f"))
	draw_set_transform(Vector2.ZERO)
	_draw_guardian_hit_outline(base, hit_strength)
	if active:
		_draw_manual_selection_ring(base)
	_draw_guardian_windup(key, base, aim_direction, windup)
	_draw_guardian_state_overlay(guardian, base, identity)


func _guardian_attack_direction(guardian: Dictionary, base: Vector2, active: bool) -> Vector2:
	var target: Vector2 = base + hero_motion_direction.get(_guardian_identity(guardian, int(guardian.get("slot", -1))), Vector2.UP)
	var enemy: Dictionary = _enemy_by_id(int(guardian.get("target_id", -1)))
	if not enemy.is_empty():
		target = _enemy_world_position(enemy)
	var direction: Vector2 = base.direction_to(target)
	return direction if not direction.is_zero_approx() else Vector2.UP


func _guardian_danger_amount(guardian: Dictionary) -> float:
	var state: String = str(guardian.get("state", ""))
	var target_threat: Variant = guardian.get("target_threat", {})
	if bool(target_threat.get("active", false)) or state in ["STALLED", "GUARD_BROKEN"]:
		return 1.0
	var guard_max: float = float(guardian.get("guard_max", 0.0))
	if guard_max <= 0.0:
		return 0.0
	var guard_fraction: float = clampf(float(guardian.get("guard", guard_max)) / guard_max, 0.0, 1.0)
	return clampf((0.30 - guard_fraction) / 0.30, 0.0, 1.0)


func _draw_guardian_hit_outline(base: Vector2, strength: float) -> void:
	if strength <= 0.05:
		return
	draw_arc(base + Vector2(0, -14), 22.0, -PI * 0.92, PI * 0.92, 24, Color("f2dfb2", 0.58 * strength), 1.4, true)

func _draw_enemy(enemy: Dictionary) -> void:
	var p := CENTER + Vector2.from_angle(float(enemy.angle)) * float(enemy.distance)
	var blocker: int = int(enemy.get("blocked_by", -1))
	if blocker >= 0 and blocker < world.team.size():
		draw_line(p + Vector2(0, 5), _guardian_position(blocker, _guardian_for_slot(blocker)) + Vector2(0, 5), Color(0.83, 0.75, 0.43, 0.45), 2, true)
		_ellipse(p + Vector2(0, 7), Vector2(18, 7), Color(0.83, 0.75, 0.43, 0.3))
	var enemy_key: String = str(enemy.get("kind", "brute" if float(enemy.get("radius", 0.0)) > 12.0 else "sprout"))
	var is_boss: bool = enemy_key == str(world.get("encounter_boss_id")) and bool(world.get("continuous_encounter"))
	var brute: bool = enemy_key in ["brute", "elite"] or is_boss or float(enemy.get("radius", 0.0)) > 12.0
	var size := 2.0 if is_boss else (1.4 if brute else 1.0)
	_ellipse(p + Vector2(2, 6), Vector2(14, 6) * size, Color(0.05, 0.11, 0.07, 0.62))
	var acting: bool = str(enemy.get("action", "move")) != "move"
	var stride := 0.0 if reduced_motion or acting else sin(clock * 10 + float(enemy.angle) * 5) * 3
	_draw_enemy_intent(enemy, p, brute)
	if brute and not is_boss and str(enemy.get("action", "move")) == "windup":
		_draw_brute_weapon(enemy, p)
	var tint: Color = Color("ce8c4e") if str(enemy.get("kind", "")) == "runner" else enemy.color
	if float(enemy.get("hit", 0.0)) > 0:
		tint = Color("fff2c8")
	if float(enemy.get("slow_time", 0.0)) > 0:
		_ellipse(p + Vector2(0, 4), Vector2(18, 8) * size, Color(0.53, 0.76, 0.74, 0.17))
		for root_index in range(3):
			var root_start := p + Vector2(-12 + root_index * 10, 6)
			draw_line(root_start, root_start + Vector2(-4, -9), Color("8fbcb1"), 1.5, true)
			draw_line(root_start + Vector2(-4, -9), root_start + Vector2(2, -13), Color("8fbcb1"), 1.5, true)
	for flash in flashes:
		if p.distance_to(flash.p) < 18:
			tint = Color("fff2c8")
	if painted_art and _draw_painted_actor(enemy_key, p + Vector2(0, stride * 0.3), 82.0 if is_boss else (62.0 if brute else 43.0), "", Color("ffe2be") if float(enemy.get("hit", 0.0)) > 0 else Color.WHITE):
		_draw_enemy_health(enemy, p, brute)
		_draw_enemy_cues(enemy, p)
		return
	if _outlined_sprite(enemy_key, p + Vector2(0, roundf(stride * 0.3)), Vector2(74, 74) if is_boss else (Vector2(54, 54) if brute else Vector2(40, 40)), Color(1.7, 1.7, 1.5) if float(enemy.get("hit", 0.0)) > 0 else Color.WHITE):
		_draw_enemy_health(enemy, p, brute)
		_draw_enemy_cues(enemy, p)
		return
	for sign_value in [-1, 1]:
		var leg := p + Vector2(sign_value * 7 * size, 0)
		draw_line(leg, leg + Vector2(sign_value * 7, 6 + stride * sign_value), Color("414234"), 3 if brute else 2, true)
	if is_boss:
		# Silueta de tronco y copa propia: el boss no hereda la figura pequeña del Demoledor.
		var boss_phase: int = int(enemy.get("boss_phase", 1))
		var phase_tint: Color = Color("b89bd0") if boss_phase >= 2 else Color("9b7bb4")
		_ellipse(p + Vector2(0, 7), Vector2(25, 11), Color("252e2b", 0.78))
		for root_index in range(4):
			var root_side: float = float(root_index - 1.5)
			var root_start: Vector2 = p + Vector2(root_side * 7.0, 1)
			var root_end: Vector2 = p + Vector2(root_side * 18.0, 13)
			draw_line(root_start, root_end, Color("493d4a"), 7, true)
			draw_line(root_start + Vector2(-1, -1), root_end + Vector2(-1, -1), Color("806b79"), 3, true)
		_poly([p + Vector2(-20, -28), p + Vector2(-17, 3), p + Vector2(17, 3), p + Vector2(20, -28), p + Vector2(11, -43), p + Vector2(-11, -43)], Color("514457"))
		_poly([p + Vector2(-13, -29), p + Vector2(-11, 0), p + Vector2(11, 0), p + Vector2(13, -29), p + Vector2(8, -37), p + Vector2(-8, -37)], phase_tint.darkened(0.18))
		_poly([p + Vector2(-23, -37), p + Vector2(-20, -52), p + Vector2(-10, -44), p + Vector2(-6, -58), p + Vector2(0, -46), p + Vector2(9, -59), p + Vector2(13, -44), p + Vector2(24, -53), p + Vector2(20, -34)], Color("6b8a5a") if boss_phase == 1 else Color("a082ae"))
		for eye_side in [-1, 1]:
			draw_circle(p + Vector2(float(eye_side) * 7.0, -25), 3.4, Color("f4d28a") if boss_phase == 1 else Color("eea8da"), true, -1, true)
		draw_line(p + Vector2(-9, -15), p + Vector2(9, -15), Color("302d36"), 3, true)
	elif enemy_key == "elite":
		_poly([p + Vector2(-18, -18), p + Vector2(-15, 6), p + Vector2(14, 6), p + Vector2(19, -16), p + Vector2(6, -27), p + Vector2(-8, -25)], tint.darkened(0.23))
		_poly([p + Vector2(-13, -17), p + Vector2(0, -24), p + Vector2(13, -17), p + Vector2(9, -2), p + Vector2(-9, -2)], Color("ba8d9e"))
		_poly([p + Vector2(-14, -25), p + Vector2(-22, -38), p + Vector2(-6, -30)], Color("d5c5a1"))
		_poly([p + Vector2(8, -30), p + Vector2(23, -39), p + Vector2(16, -24)], Color("d5c5a1"))
		draw_circle(p + Vector2(4, -15), 2.4, Color("f5d28b"), true, -1, true)
	elif enemy_key == "shaman":
		_poly([p + Vector2(-8, -19), p + Vector2(-13, 6), p + Vector2(13, 6), p + Vector2(7, -19)], Color("886b96"))
		draw_rect(Rect2(p + Vector2(-6, -23), Vector2(12, 11)), Color("59415f"))
		draw_line(p + Vector2(15, 5), p + Vector2(15, -27), Color("c2a478"), 3)
		draw_rect(Rect2(p + Vector2(12, -31), Vector2(6, 6)), Color("d9a9e4"))
	elif brute:
		_poly([p + Vector2(-17, -15), p + Vector2(-13, 4), p + Vector2(12, 5), p + Vector2(18, -13), p + Vector2(7, -23), p + Vector2(-7, -23)], tint.darkened(0.22))
		_poly([p + Vector2(-12, -15), p + Vector2(0, -20), p + Vector2(12, -15), p + Vector2(8, -1), p + Vector2(-8, -1)], Color("7c7c70"))
		draw_line(p + Vector2(0, -19), p + Vector2(0, -2), Color("b3ad8d"), 2, true)
		_poly([p + Vector2(-13, -20), p + Vector2(-20, -31), p + Vector2(-6, -23)], Color("c4bc91"))
		_poly([p + Vector2(7, -23), p + Vector2(20, -31), p + Vector2(14, -18)], Color("c4bc91"))
		_ellipse(p + Vector2(0, -19), Vector2(8, 6), tint)
	else:
		_ellipse(p + Vector2(0, -7), Vector2(10, 9), tint.darkened(0.18))
		_poly([p + Vector2(-8, -12), p + Vector2(-4, -21), p + Vector2(0, -15), p + Vector2(7, -23), p + Vector2(8, -10)], Color("82935a"))
		draw_line(p + Vector2(0, -11), p + Vector2(0, -2), tint.lightened(0.22), 2, true)
	for sign_value in [-1, 1]:
		draw_circle(p + Vector2(sign_value * 3.5, -12 if brute else -9), 1.7, Color("f0d49a"), true, -1, true)
	_draw_enemy_health(enemy, p, brute)
	_draw_enemy_cues(enemy, p)

func _draw_enemy_cues(enemy: Dictionary, p: Vector2) -> void:
	var enemy_id: int = int(enemy.get("id", -1))
	if threat_cues.has(enemy_id):
		var cue: Dictionary = threat_cues[enemy_id]
		var outcome: String = str(cue.get("outcome", ""))
		var tint: Color = Color("e7bd79") if outcome == "started" else (Color("b8d8a1") if outcome in ["interrupted", "healed"] else Color("da8b73"))
		var cue_width: float = 4.0 if high_contrast else 3.0
		if high_contrast:
			draw_arc(p + Vector2(0, 3), 24, -PI * 0.9, -PI * 0.1, 28, Color("0d0b08", 0.94), cue_width + 2.5, true)
		draw_arc(p + Vector2(0, 3), 24, -PI * 0.9, -PI * 0.1, 28, Color(tint, 1.0 if high_contrast else 0.85), cue_width, true)
	if float(enemy.get("exposed_time", 0.0)) > 0.0:
		var max_duration: float = maxf(0.01, float(enemy.get("exposed_duration", 2.5)))
		var remaining: float = clampf(float(enemy["exposed_time"]) / max_duration, 0.0, 1.0)
		if high_contrast:
			draw_arc(p + Vector2(0, 4), 26, 0, TAU, 36, Color("0d0b08", 0.94), 6.0, true)
		draw_arc(p + Vector2(0, 4), 26, 0, TAU, 36, Color("27362d", 0.88), 2, true)
		draw_arc(p + Vector2(0, 4), 26, -PI / 2, -PI / 2 + TAU * remaining, 36, Color("ffe08a") if high_contrast else Color("f0d689"), 4.0 if high_contrast else 3, true)

func _intent_caption(text: String, point: Vector2, tint: Color) -> void:
	var font_size: int = _readable_font_size(17.0, 11.0)
	if high_contrast:
		font_size = maxi(font_size, 13)
		tint = tint.lightened(0.28)
	var width: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var height: float = float(font_size) + (7.0 if high_contrast else 5.0)
	var box: Rect2 = Rect2(point + Vector2(-width / 2 - 5, -height + 5), Vector2(width + 10, height))
	draw_rect(box, Color(0.02, 0.035, 0.03, 0.97) if high_contrast else Color(0.10, 0.17, 0.15, 0.88))
	if high_contrast:
		draw_rect(box, Color(tint, 0.86), false, 1.5)
	draw_string(ThemeDB.fallback_font, point + Vector2(-width / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _draw_brute_weapon(enemy: Dictionary, p: Vector2) -> void:
	var progress: float = clampf(1 - float(enemy.get("windup", 0)) / maxf(0.01, float(enemy.get("action_duration", 2))), 0, 1)
	var lift: float = 12 + progress * 26
	var grip: Vector2 = p + Vector2(14, -12)
	var head: Vector2 = p + Vector2(21 - progress * 10, -24 - lift)
	draw_line(grip + Vector2(1, 1), head + Vector2(1, 1), Color("354335"), 6)
	draw_line(grip, head, Color("a17c4c"), 3)
	draw_rect(Rect2(head - Vector2(12, 5), Vector2(24, 11)), Color("414d44"))
	draw_rect(Rect2(head - Vector2(10, 5), Vector2(20, 7)), Color("a4a48b"))
	draw_rect(Rect2(head - Vector2(7, 5), Vector2(14, 2)), Color("d0c3a1"))

func _draw_enemy_intent(enemy: Dictionary, p: Vector2, brute: bool) -> void:
	var action: String = str(enemy.get("action", "move"))
	var windup: float = float(enemy.get("windup", 0.0))
	var duration: float = maxf(0.01, float(enemy.get("action_duration", 1.0)))
	var stunned: bool = float(enemy.get("stun_time", 0.0)) > 0
	var kind: String = str(enemy.get("kind", "sprout"))
	if kind == "runner" and action == "move" and not stunned:
		var outward: Vector2 = (p - CENTER).normalized()
		for trail in range(3):
			var tip: Vector2 = p + outward * (17 + trail * 9)
			var width: float = 5 - trail
			_poly([tip - outward * 4, tip + outward * 3 + outward.orthogonal() * width, tip + outward * 3 - outward.orthogonal() * width], Color(0.89, 0.70, 0.43, 0.5 - trail * 0.12))
	if stunned:
		for star in range(2):
			var at: Vector2 = p + Vector2(-8 + star * 16, -42 + star * 4)
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), Color("ead18b"), 2)
			draw_line(at - Vector2(0, 3), at + Vector2(0, 3), Color("ead18b"), 2)
		return
	if action not in ["windup", "heal"] or windup <= 0:
		return
	var progress: float = clampf(1 - windup / duration, 0, 1)
	var healer: bool = action == "heal"
	var is_boss: bool = kind == str(world.get("encounter_boss_id")) and bool(world.get("continuous_encounter"))
	var tint: Color = Color("abd7b8") if healer else (Color("c5a5df").lerp(Color("f18eac"), progress) if is_boss else (Color("f0ad71").lerp(Color("ee8066"), progress) if brute else Color("d4b985")))
	if healer:
		# Range and links mirror the actual radius; healthy/dead allies are excluded.
		if high_contrast:
			draw_arc(p, 105, 0, TAU, 64, Color("0d0b08", 0.9), 3.5, true)
			draw_arc(p, 105, 0, TAU, 64, Color(tint, 0.88), 2.5, true)
		else:
			draw_arc(p, 105, 0, TAU, 64, Color(tint, 0.24), 1, true)
		for ally: Dictionary in world.enemies:
			if ally.get("id", -1) == enemy.get("id", -2) or float(ally.get("hp", 0)) <= 0 or float(ally.get("hp", 0)) >= float(ally.get("max_hp", 1)):
				continue
			var target: Vector2 = CENTER + Vector2.from_angle(float(ally.angle)) * float(ally.distance)
			if p.distance_to(target) <= 105:
				draw_line(p, target, Color(tint, 0.85) if high_contrast else Color(tint, 0.35 + progress * 0.25), 2.2 if high_contrast else 1.5, true)
				draw_arc(target, 17, 0, TAU, 20, Color(tint, 0.95) if high_contrast else Color(tint, 0.55), 2 if high_contrast else 1, true)
		var sigil: Vector2 = p + Vector2(0, 4)
		_poly([sigil + Vector2(0, -15), sigil + Vector2(16, 0), sigil + Vector2(0, 13), sigil + Vector2(-16, 0)], Color(tint, 0.3) if high_contrast else Color(tint, 0.13))
		draw_arc(sigil, 20, 0, TAU, 6, Color(tint, 1.0) if high_contrast else Color(tint, 0.75), 3 if high_contrast else 2, true)
		draw_line(sigil - Vector2(8, 0), sigil + Vector2(8, 0), tint, 2)
		draw_line(sigil - Vector2(0, 8), sigil + Vector2(0, 8), tint, 2)
	elif brute:
		var inward: Vector2 = (CENTER - p).normalized()
		var impact: Vector2 = p + inward * 29
		var sideways: Vector2 = inward.orthogonal() * 24
		_poly([p + sideways * 0.25, impact + inward * 12 + sideways, impact + inward * 12 - sideways, p - sideways * 0.25], Color(tint, 0.28 + progress * 0.3) if high_contrast else Color(tint, 0.10 + progress * 0.15))
		if high_contrast:
			draw_line(impact + sideways, impact - sideways, Color("0d0b08", 0.92), 6 + progress * 2, true)
		draw_line(impact + sideways, impact - sideways, Color(tint, 1.0) if high_contrast else Color(tint, 0.6 + progress * 0.35), (3 + progress * 2) if high_contrast else (2 + progress * 2), true)
		for crack in [-1, 1]:
			draw_line(impact + sideways * crack, impact + sideways * crack + inward * 10, tint.lightened(0.3) if high_contrast else tint, 3 if high_contrast else 2, true)
	else:
		if high_contrast:
			_ellipse(p + Vector2(0, 3), Vector2(19, 9), Color("0d0b08", 0.9))
		_ellipse(p + Vector2(0, 3), Vector2(16, 7), Color(tint, 0.5) if high_contrast else Color(tint, 0.16))
	var top: Vector2 = p + Vector2(0, -148 if is_boss else (-88 if brute else -64))
	var bar_width: float = 68.0 if is_boss else 38.0
	var bar_height: float = (9.0 if is_boss else 8.0) if high_contrast else (7.0 if is_boss else 6.0)
	var fill_height: float = (4.0 if is_boss else 3.0) if high_contrast else (3.0 if is_boss else 2.0)
	if high_contrast:
		draw_rect(Rect2(top + Vector2(-bar_width * 0.5 - 1, -1), Vector2(bar_width + 2, bar_height + 2)), Color("0d0b08", 0.94))
	draw_rect(Rect2(top + Vector2(-bar_width * 0.5, 0), Vector2(bar_width, bar_height)), Color("121b17") if high_contrast else Color("27372e"))
	draw_rect(Rect2(top + Vector2(-bar_width * 0.5 + 2, 2), Vector2((bar_width - 4) * progress, fill_height)), Color(tint.lightened(0.22)) if high_contrast else tint)
	if healer or brute:
		var caption_point: Vector2 = top + Vector2(0, -7)
		var from_tree: Vector2 = p - CENTER
		if from_tree.length() < 160.0:
			var away_from_tree: Vector2 = from_tree.normalized() if from_tree.length() > 0.01 else Vector2.DOWN
			caption_point = p + away_from_tree * (86.0 if brute else 70.0) + Vector2(0, -6)
		var caption: String = L10nScript.t("CURA") if healer else L10nScript.t("GOLPE")
		if is_boss:
			var pattern_id: String = str(enemy.get("attack_pattern_id", ""))
			var pattern_name: String = str(enemy.get("attack_pattern_name", L10nScript.t("Golpe de raíz")))
			caption = L10nScript.content_field("enemies", kind, "attacks", pattern_id, pattern_name).to_upper()
		elif kind == "elite":
			caption = L10nScript.t("GOLPE DE ÉLITE")
		_intent_caption(caption, caption_point, tint)

func _draw_enemy_health(enemy: Dictionary, p: Vector2, brute: bool) -> void:
	var is_boss: bool = str(enemy.get("kind", "")) == str(world.get("encounter_boss_id")) and bool(world.get("continuous_encounter"))
	if is_boss or float(enemy.hp) < float(enemy.max_hp):
		var ratio: float = clampf(maxf(0.0, float(enemy.hp)) / maxf(1.0, float(enemy.max_hp)), 0.0, 1.0)
		var y: float = -103.0 if is_boss else (-62.0 if brute else -47.0)
		var width: float = 76.0 if is_boss else 30.0
		draw_line(p + Vector2(-width * 0.5, y), p + Vector2(width * 0.5, y), Color("1d322c"), 8 if is_boss else 7, true)
		draw_line(p + Vector2(-width * 0.5 + 1, y), p + Vector2(-width * 0.5 + 1 + (width - 2) * ratio, y), Color("c9a9dd") if is_boss else Color("e9ad84"), 5 if is_boss else 4, true)
		if is_boss:
			var definitions: Variant = world.get("enemy_defs")
			var boss_definition: Dictionary = definitions.get(str(enemy.get("kind", "")), {}) if definitions is Dictionary else {}
			var boss_name: String = str(boss_definition.get("name", "Guardián de la Raíz"))
			boss_name = L10nScript.content("enemies", str(enemy.get("kind", "")), "name", boss_name)
			var name_size: int = _readable_font_size(13.0, 11.0)
			var hp_size: int = _readable_font_size(12.0, 10.0)
			draw_string(ThemeDB.fallback_font, p + Vector2(-44, y - 18), boss_name, HORIZONTAL_ALIGNMENT_LEFT, 90, name_size, Color("f0e2c1"))
			var hp_text: String = "%d / %d" % [roundi(maxf(0.0, float(enemy.hp))), roundi(float(enemy.max_hp))]
			draw_string(ThemeDB.fallback_font, p + Vector2(-27, y + 18), hp_text, HORIZONTAL_ALIGNMENT_LEFT, 70, hp_size, Color("e4d7c7"))

static func _slash_sweep_angles(angle: float, half_angle: float, progress: float) -> Vector2:
	var half: float = maxf(0.0, half_angle)
	var t: float = clampf(progress, 0.0, 1.0)
	var span: float = lerpf(minf(0.16, half * 2.0), half * 2.0, smoothstep(0.0, 1.0, t))
	var center_min: float = angle - half + span * 0.5
	var center_max: float = angle + half - span * 0.5
	var center: float = lerpf(center_min, center_max, smoothstep(0.0, 1.0, t))
	return Vector2(maxf(angle - half, center - span * 0.5), minf(angle + half, center + span * 0.5))

func _draw_effects() -> void:
	for effect: Dictionary in world.effects:
		var duration: float = float(effect.get("duration", 0.18 if float(effect.life) <= 0.18 else 0.4))
		var progress: float = clampf(1.0 - float(effect.life) / maxf(0.01, duration), 0.0, 1.0)
		if bool(effect.get("manual_projectile", false)):
			progress = clampf(float(effect.get("manual_travelled", 0.0)) / maxf(1.0, float(effect.get("manual_distance", 1.0))), 0.0, 1.0)
		if str(effect.get("kind", "")) == "pulse":
			var pulse_center: Vector2 = effect.get("position", effect.get("to", Vector2.ZERO))
			var pulse_radius: float = maxf(1.0, float(effect.get("radius", 45.0)))
			var pulse_opacity: float = 1.0 - progress
			var pulse_front: float = pulse_radius * lerpf(0.28, 1.0, smoothstep(0.0, 1.0, progress))
			var pulse_tint: Color = effect.get("color", Color("e3b15b"))
			draw_circle(pulse_center, pulse_front, Color(pulse_tint, pulse_opacity * 0.13), true, -1, true)
			draw_arc(pulse_center, pulse_front, 0.0, TAU, 48, Color(pulse_tint, pulse_opacity * 0.94), 2.5 * _ui_scale(), true)
			draw_arc(pulse_center, pulse_radius, 0.0, TAU, 48, Color(pulse_tint, pulse_opacity * 0.42), 1.4 * _ui_scale(), true)
			continue
		var start: Vector2 = effect.from
		var target: Vector2 = effect.to
		var p := start.lerp(target, progress)
		var tint: Color = effect.color
		var direction := (target - start).normalized()
		var family: String = _effect_unit(effect)
		if str(effect.get("kind", "")) == "slash":
			var angle: float = direction.angle()
			var cue: Dictionary = _attack_cue_at_origin(start)
			var half_angle: float = clampf(float(effect.get("half_angle", cue.get("half_angle", MANUAL_MELEE_HALF_ANGLE))), 0.0, PI * 0.48)
			var reach: float = start.distance_to(target)
			var sweep_progress: float = 0.5 if reduced_motion else smoothstep(0.0, 1.0, progress)
			var sweep_angles: Vector2 = _slash_sweep_angles(angle, half_angle, sweep_progress)
			var sweep_start: float = sweep_angles.x
			var sweep_end: float = sweep_angles.y
			var opacity: float = 0.38 if reduced_motion else maxf(0.0, 1.0 - progress * 0.72)
			if high_contrast:
				opacity = maxf(opacity, 0.82)
			var origin: Vector2 = start
			var radius: float = reach * (0.7 + progress * 0.3)
			var full_wedge := PackedVector2Array([origin])
			for segment: int in range(13):
				var a: float = lerpf(angle - half_angle, angle + half_angle, float(segment) / 12.0)
				full_wedge.append(origin + Vector2.from_angle(a) * reach)
			var ui_scale: float = _ui_scale()
			draw_colored_polygon(full_wedge, Color(tint, opacity * (0.2 if high_contrast else 0.1)))
			draw_arc(origin, reach, angle - half_angle, angle + half_angle, 24, Color(tint, 0.88 if high_contrast else opacity * 0.34), (2.6 if high_contrast else 1.55) * ui_scale, true)
			if high_contrast:
				draw_arc(origin, radius * 0.98, sweep_start - 0.03, sweep_end + 0.03, 20, Color("0d0b08", 0.9), 6.5 * ui_scale, true)
			draw_arc(origin, radius, sweep_start, sweep_end, 20, Color(tint, 1.0 if high_contrast else opacity), (5.0 if high_contrast else 3.4) * ui_scale, true)
			draw_arc(origin, radius * 0.86, sweep_start + 0.05, sweep_end - 0.05, 18, Color("fff6dc", 1.0) if high_contrast else Color("fff1c7", opacity * 0.72), (2.4 if high_contrast else 1.35) * ui_scale, true)
			if bool(effect.get("ward_rebuff", false)):
				for boundary_angle: float in [angle - half_angle, angle + half_angle]:
					var edge: Vector2 = origin + Vector2.from_angle(boundary_angle) * reach
					draw_line(origin + Vector2.from_angle(boundary_angle) * reach * 0.84, edge, Color("fff1c7", opacity * 0.85), 2.0 * _ui_scale(), true)
			continue
		# Sector powers resolve instantly; show their impact at the target immediately.
		# Only normal attacks travel and apply damage on arrival.
		if str(effect.get("kind", "")) == "skill":
			var opacity: float = 1.0 - progress
			draw_circle(target, 8 + progress * 18, Color(tint, opacity * 0.22), true, -1, true)
			draw_arc(target, 6 + progress * 22, 0, TAU, 24, Color(tint, opacity), 2, true)
			draw_line(target + Vector2(-7, -7) * opacity, target + Vector2(7, 7) * opacity, Color(tint, opacity), 2, true)
			continue
		if family == "mage" or str(effect.get("kind", "")) == "magic" or (not effect.has("kind") and float(effect.get("splash", 0)) > 0):
			var ui: float = _ui_scale()
			var trail_start: Vector2 = start.lerp(target, maxf(0.0, progress - 0.16))
			draw_line(trail_start, p, Color(tint, 0.48), 2.2 * ui, true)
			draw_circle(p, 8.0 * ui, Color(tint, 0.16), true, -1, true)
			draw_circle(p, 3.6 * ui, tint, true, -1, true)
			draw_arc(p, 6.4 * ui, 0.0, TAU, 16, Color("f2eaff", 0.88), 1.2 * ui, true)
			for mote: int in range(2):
				var tail_point: Vector2 = p - direction * (7.0 + float(mote) * 5.0) * ui + direction.orthogonal() * (float(mote) * 2.5 - 1.0) * ui
				draw_circle(tail_point, 1.5 * ui, Color(tint, 0.72 - float(mote) * 0.18), true, -1, true)
		elif family == "archer":
			var ui: float = _ui_scale()
			var side: Vector2 = direction.orthogonal()
			var tail: Vector2 = p - direction * 13.0 * ui
			var tip: Vector2 = p + direction * 5.0 * ui
			draw_line(tail, tip, Color(tint, 0.48), 4.0 * ui, true)
			draw_line(tail, tip, Color("fff0cf"), 1.65 * ui, true)
			_poly([tip + direction * 3.5 * ui, p + side * 2.7 * ui, p - side * 2.7 * ui], tint.lightened(0.35))
			draw_line(tail - direction * 1.0 * ui + side * 2.2 * ui, tail + direction * 4.0 * ui, Color(tint, 0.8), 1.2 * ui, true)
			draw_line(tail - direction * 1.0 * ui - side * 2.2 * ui, tail + direction * 4.0 * ui, Color(tint, 0.8), 1.2 * ui, true)
			if int(effect.get("manual_hits_remaining", 1)) > 1:
				draw_line(tail - direction * 6.0 * ui + side * 3.0 * ui, tail - direction * 1.5 * ui, Color(tint, 0.38), 1.0 * ui, true)
		else:
			var ui: float = _ui_scale()
			draw_line(p - direction * 17.0 * ui, p, tint, 2.0 * ui, true)
			_poly([p + direction * 4.0 * ui, p - direction * 4.0 * ui + direction.orthogonal() * 3.0 * ui, p - direction * 4.0 * ui - direction.orthogonal() * 3.0 * ui], tint.lightened(0.3))
	for pulse in pulses:
		var progress := 1 - float(pulse.life) / 0.7
		var radius: float = minf(315, maxf(35, float(pulse.radius)))
		if pulse.kind == "interrupt":
			var split: float = 5 + progress * 17
			for sign_value in [-1, 1]:
				var at: Vector2 = pulse.p + Vector2(sign_value * split, -17)
				draw_arc(at, 11, -PI / 2 if sign_value > 0 else PI / 2, PI / 2 if sign_value > 0 else PI * 1.5, 12, Color("e7d9a3", 1 - progress), 2, true)
				draw_line(at + Vector2(0, -12), at + Vector2(sign_value * 6, -3), Color("e7d9a3", 1 - progress), 2, true)
			continue
		if pulse.kind == "combo":
			draw_arc(pulse.p, 12 + progress * 45, 0, TAU, 32, Color("edca79", 1 - progress), 3, true)
			for ray in range(8):
				var direction: Vector2 = Vector2.from_angle(ray * TAU / 8)
				draw_line(pulse.p + direction * (12 + progress * 22), pulse.p + direction * (25 + progress * 32), Color("f4df9f", 1 - progress), 3, true)
			continue
		if pulse.kind == "defense":
			var at: Vector2 = pulse.p
			var edge: float = 10 + progress * 13
			_poly([at + Vector2(-edge, -edge), at + Vector2(edge, -edge), at + Vector2(edge, 0), at + Vector2(0, edge), at + Vector2(-edge, 0)], Color(0.58, 0.82, 0.87, (1 - progress) * 0.3))
			draw_arc(at, 10 + progress * 29, 0, TAU, 24, Color(0.96, 0.78, 0.43, 1 - progress), 2, true)
			continue
		if pulse.kind == "skill":
			draw_arc(pulse.p, 12 + progress * 75, 0, TAU, 48, Color(pulse.color, (1 - progress) * 0.7), 4, true)
		else:
			draw_arc(pulse.p, maxf(2, radius * progress), 0, TAU, 48, Color(pulse.color, (1 - progress) * 0.65), 2, true)
	for mark: Dictionary in impact_marks:
		var age: float = 0.0 if reduced_motion else 1.0 - clampf(float(mark.life) / 0.28, 0.0, 1.0)
		var point: Vector2 = mark.p
		var opacity: float = 1.0 if reduced_motion else clampf(float(mark.life) / 0.28, 0.0, 1.0)
		if high_contrast:
			opacity = maxf(opacity, 0.85)
		var tint: Color = Color(mark.color, opacity).lightened(0.2) if high_contrast else Color(mark.color, opacity)
		var ui: float = _ui_scale()
		var mark_width: float = 1.7 if high_contrast else 1.0
		var direction: Vector2 = mark.get("direction", Vector2.RIGHT)
		var radius: float = (5.0 + age * 6.0) * ui
		if not bool(mark.get("hit", true)):
			draw_arc(point, radius, 0, TAU, 16, Color(tint, 0.95) if high_contrast else Color(tint, 0.6), 1.4 * ui * mark_width, true)
			continue
		if str(mark.get("family", "")) == "archer":
			var side: Vector2 = direction.orthogonal()
			draw_line(point - direction * radius, point + direction * radius, tint, 2.0 * ui * mark_width, true)
			draw_line(point - side * radius * 0.72, point + side * radius * 0.72, Color(tint, 0.95) if high_contrast else Color(tint, 0.72), 1.25 * ui * mark_width, true)
		elif str(mark.get("family", "")) == "sentinel":
			var slash_direction: Vector2 = direction.rotated(-0.35)
			draw_line(point - slash_direction * radius, point + slash_direction * radius, tint, 2.5 * ui * mark_width, true)
			draw_line(point - slash_direction.orthogonal() * radius * 0.6, point + slash_direction.orthogonal() * radius * 0.6, Color(tint, 0.95) if high_contrast else Color(tint, 0.65), 1.2 * ui * mark_width, true)
		else:
			draw_arc(point, radius, 0, TAU, 20, tint, 2.0 * ui * mark_width, true)
			for ray: int in range(4):
				var ray_direction: Vector2 = Vector2.from_angle(ray * PI / 2 + PI / 4)
				draw_line(point + ray_direction * (radius + 1.0 * ui), point + ray_direction * (radius + 4.0 * ui), tint, 1.4 * ui * mark_width, true)
	_draw_attack_impact_cues()


func _effect_unit(effect: Dictionary) -> String:
	var slot: int = int(effect.get("source_slot", -1))
	if slot >= 0 and slot < world.team.size():
		return str(world.team[slot])
	return ""


func _attack_cue_at_origin(origin: Vector2) -> Dictionary:
	for slot: int in range(world.team.size()):
		var guardian: Dictionary = _guardian_for_slot(slot)
		var identity: String = _guardian_identity(guardian, slot)
		var cue: Dictionary = guardian_attack_cues.get(identity, {})
		if not cue.is_empty() and Vector2(cue.get("origin", Vector2.INF)).distance_to(origin) <= 2.0:
			return cue
	return {}


func _draw_attack_impact_cues() -> void:
	for key: Variant in attack_impact_cues.keys():
		var cue: Dictionary = attack_impact_cues[key]
		var duration: float = maxf(0.01, float(cue.get("duration", 0.36)))
		var age: float = 0.5 if reduced_motion else 1.0 - clampf(float(cue.life) / duration, 0.0, 1.0)
		var opacity: float = 0.36 if reduced_motion else clampf(float(cue.life) / duration, 0.0, 1.0)
		var center: Vector2 = cue.p
		var radius: float = maxf(8.0, float(cue.radius))
		var drawn_radius: float = radius * (0.94 + age * 0.06)
		var tint: Color = cue.color
		if high_contrast:
			tint = tint.lightened(0.25)
			opacity = maxf(opacity, 0.86)
		draw_circle(center, drawn_radius * 0.34, Color(tint, opacity * (0.2 if high_contrast else 0.08)), true, -1, true)
		if high_contrast:
			draw_arc(center, drawn_radius * 0.97, 0.0, TAU, 48, Color("0d0b08", 0.9), 5.0 * _ui_scale(), true)
		draw_arc(center, drawn_radius, 0.0, TAU, 48, Color(tint, 1.0 if high_contrast else opacity * 0.76), (4.4 if high_contrast else 2.4) * _ui_scale(), true)
		draw_arc(center, drawn_radius * 0.72, 0.0, TAU, 36, Color("fff8e6") if high_contrast else Color("efe8ff", opacity * 0.48), (2.2 if high_contrast else 1.25) * _ui_scale(), true)



func _load_sprites() -> void:
	var catalog_path := "res://assets/sprite_catalog.json"
	if not FileAccess.file_exists(catalog_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(catalog_path))
	if not parsed is Dictionary:
		return
	sprite_catalog = parsed.get("sprites", parsed)
	for key: String in sprite_catalog:
		if not sprite_catalog[key] is Dictionary:
			continue
		var path: String = str(sprite_catalog[key].get("path", ""))
		if path.is_empty() or sprite_textures.has(path):
			continue
		if ResourceLoader.exists(path):
			var texture: Resource = load(path)
			if texture is Texture2D:
				sprite_textures[path] = texture
		elif FileAccess.file_exists(path):
			var source_image := Image.load_from_file(path)
			if source_image != null and not source_image.is_empty():
				sprite_textures[path] = ImageTexture.create_from_image(source_image)

func _outlined_sprite(key: String, feet: Vector2, sprite_size: Vector2, modulation: Color = Color.WHITE) -> bool:
	if not sprite_catalog.has(key):
		return false
	for edge: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		_sprite(key, feet + edge, sprite_size, Color("253b31"))
	return _sprite(key, feet, sprite_size, modulation)

func _sprite(key: String, feet: Vector2, size: Vector2, modulation: Color = Color.WHITE) -> bool:
	if not sprite_catalog.has(key) or not sprite_catalog[key] is Dictionary:
		return false
	var entry: Dictionary = sprite_catalog[key]
	var path: String = str(entry.get("path", ""))
	if not sprite_textures.has(path):
		return false
	var texture: Texture2D = sprite_textures[path]
	var region := Rect2(Vector2.ZERO, texture.get_size())
	var rect: Array = entry.get("rect", [])
	if rect.size() == 4:
		region = Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))
	var destination := Rect2((feet - Vector2(size.x / 2, size.y)).round(), size)
	draw_texture_rect_region(texture, destination, region, modulation, false, true)
	return true

func _draw_ground_tiles() -> void:
	var manual_arena: bool = bool(world.get("manual_tree_control"))
	if manual_arena:
		_draw_manual_tree_backdrop()
	if terrain_texture != null:
		if painted_art:
			if is_instance_valid(terrain_sprite): return
			var map_size: Vector2 = terrain_texture.get_size() * (1600.0 / terrain_texture.get_width())
			draw_texture_rect(terrain_texture, Rect2(CENTER - map_size * 0.5, map_size), false)
			return
		if not is_instance_valid(terrain_sprite):
			draw_texture_rect(terrain_texture, Rect2(CENTER - Vector2(800, 800), Vector2(1600, 1600)), false)
		return
	# The field extends to the stage edges; the combat coordinates remain stable.
	var bounds := Rect2(CENTER - field_size / 2 - Vector2(20, 20), field_size + Vector2(40, 40))
	draw_rect(bounds, Color("203b37"))
	for patch in range(20):
		var p := Vector2(bounds.position.x + fmod(patch * 179.0, bounds.size.x), bounds.position.y + fmod(patch * 113.0, bounds.size.y))
		_pixel_oval(p, Vector2(85 + patch % 4 * 15, 45), Color("294b40") if patch % 2 == 0 else Color("315344"))
	if field_size.x > 1100 and not manual_arena:
		_draw_sanctuary_edges()
	if manual_arena:
		# Suelo despejado y piedras aisladas: los cuatro frentes quedan abiertos y sin una falsa barrera.
		_pixel_oval(CENTER + Vector2(-8, 12), Vector2(266, 220), Color("4f6850"))
		_pixel_oval(CENTER + Vector2(9, 3), Vector2(230, 192), Color("758565"))
		for stone_index in range(26):
			var angle: float = float(stone_index) * 2.39996
			var radius: float = 128.0 + float(stone_index % 5) * 24.0
			var stone: Vector2 = CENTER + Vector2(cos(angle) * radius, sin(angle) * radius * 0.8)
			var stone_size: Vector2 = Vector2(13 + stone_index % 4 * 3, 6 + stone_index % 3 * 2)
			_pixel_oval(stone + Vector2(1, 3), stone_size, Color("465b48"))
			_pixel_oval(stone, stone_size * 0.72, Color("89886c"))
	else:
		_pixel_oval(CENTER + Vector2(-6, 10), Vector2(302, 285), Color("4f6850"))
		_pixel_oval(CENTER + Vector2(7, 4), Vector2(274, 258), Color("83916a"))
		_pixel_oval(CENTER + Vector2(-4, 2), Vector2(260, 245), Color("bca983"))
		_pixel_oval(CENTER, Vector2(163, 154), Color("aaa681"))
		_pixel_oval(CENTER, Vector2(112, 103), Color("91a17c"))
		for side in range(4):
			var direction := Vector2.from_angle(side * PI / 2 - PI / 2)
			for step in range(10):
				var distance := 38 + step * 32
				var p := CENTER + direction * distance
				var width := 19 + (step % 3) * 3
				var size := Vector2(width * 2, 32) if side % 2 == 0 else Vector2(32, width * 2)
				draw_rect(Rect2((p - size / 2 - Vector2(3, 3)).round(), size + Vector2(6, 6)), Color("b6a17c"))
				draw_rect(Rect2((p - size / 2).round(), size), Color("cab48d"))
				if step % 3 == 0:
					draw_rect(Rect2(p.round() + Vector2(-5, 4), Vector2(9, 2)), Color("b2a17a"))
	# Moss spreads in irregular patches beyond the defensive clearing.
	for item in decoration:
		var p: Vector2 = item.p
		if (p - CENTER).length() > 280 and int(item.type) == 4:
			_pixel_oval(p, Vector2(18 + float(item.size), 9 + float(item.size)), Color("4a693f"))
	# Warm lamplight and old stone give the sanctuary a material identity.
	for side in range(4):
		var p := CENTER + Vector2.from_angle(side * PI / 2 + PI / 4) * 254
		_pixel_oval(p + Vector2(0, 9), Vector2(24, 10), Color("69765b"))
		draw_rect(Rect2(p - Vector2(6, 19), Vector2(12, 26)), Color("536c63"))
		draw_rect(Rect2(p - Vector2(8, 21), Vector2(16, 5)), Color("a9b6a0"))
		for halo in range(4, 0, -1):
			draw_circle(p - Vector2(0, 24), halo * 8, Color(1.0, 0.77, 0.35, 0.025), true, -1, true)
		draw_circle(p - Vector2(0, 24), 4, Color("ffe0a0"), true, -1, true)
	for flower in range(36):
		var a := flower * 2.39996
		var p := CENTER + Vector2(cos(a), sin(a)) * (277 + flower % 6 * 7)
		if minf(absf(p.x - CENTER.x), absf(p.y - CENTER.y)) < 48:
			continue
		draw_rect(Rect2(p, Vector2(2, 4)), Color("6b9171"))
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 2)), Color("c3b3ce") if flower % 3 == 0 else Color("e8c586"))

func _draw_manual_tree_backdrop() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if not preview_mode and str(world.get("combat_profile_id")) in TREE_CONTROL_PROFILE_IDS and viewport_size.x < 700.0 and viewport_size.y > viewport_size.x:
		# ArenaCamera pinta el fondo recortado; dejar transparentes los márgenes del mapa.
		return
	var bounds := Rect2(CENTER - field_size * 0.5, field_size)
	var map_size: Vector2 = terrain_texture.get_size() * (1600.0 / terrain_texture.get_width()) if painted_art and terrain_texture != null else Vector2(1600, 1600)
	var map_bounds := Rect2(CENTER - map_size * 0.5, map_size)
	var forest_tint := Color("203b37")
	var top_height: float = maxf(0.0, map_bounds.position.y - bounds.position.y)
	var bottom_start: float = maxf(bounds.position.y, map_bounds.end.y)
	var bottom_height: float = maxf(0.0, bounds.end.y - bottom_start)
	var middle_start: float = maxf(bounds.position.y, map_bounds.position.y)
	var middle_end: float = minf(bounds.end.y, map_bounds.end.y)
	var middle_height: float = maxf(0.0, middle_end - middle_start)
	if top_height > 0.0:
		draw_rect(Rect2(bounds.position, Vector2(bounds.size.x, top_height)), forest_tint)
	if bottom_height > 0.0:
		draw_rect(Rect2(Vector2(bounds.position.x, bottom_start), Vector2(bounds.size.x, bottom_height)), forest_tint)
	if middle_height > 0.0 and map_bounds.position.x > bounds.position.x:
		draw_rect(Rect2(Vector2(bounds.position.x, middle_start), Vector2(map_bounds.position.x - bounds.position.x, middle_height)), forest_tint)
	if middle_height > 0.0 and map_bounds.end.x < bounds.end.x:
		draw_rect(Rect2(Vector2(map_bounds.end.x, middle_start), Vector2(bounds.end.x - map_bounds.end.x, middle_height)), forest_tint)

func _pixel_oval(p: Vector2, radius: Vector2, tint: Color) -> void:
	var unit := 4.0
	var row := -radius.y
	while row < radius.y:
		var normalized := (row + unit / 2) / radius.y
		var width := floorf(sqrt(maxf(0, 1 - normalized * normalized)) * radius.x / unit) * unit
		if width > 0:
			draw_rect(Rect2((p + Vector2(-width, row)).snapped(Vector2(2, 2)), Vector2(width * 2, unit)), tint)
		row += unit

func _draw_crown(p: Vector2, scale_value: float, dark: bool, vitality: float = 1.0) -> void:
	var lobes := [Vector3(-31, 0, 23), Vector3(28, 1, 25), Vector3(-14, -23, 26), Vector3(15, -24, 25), Vector3(0, 9, 26), Vector3(-37, -15, 18), Vector3(36, -15, 18)]
	var colors := [Color("42633d"), Color("547544"), Color("759653"), Color("89a15b"), Color("63894b"), Color("557e47"), Color("6f914d")]
	for i in range(lobes.size()):
		var lobe: Vector3 = lobes[i]
		var c := p + Vector2(lobe.x, lobe.y) * scale_value
		var r := Vector2(lobe.z, lobe.z * 0.72) * scale_value
		_pixel_oval(c + Vector2(3, 7) * scale_value, r + Vector2(2, 2), Color("293f2d"))
		var tint: Color = colors[i].darkened(0.17) if dark else Color("797255").lerp(colors[i], 0.35 + vitality * 0.65)
		_pixel_oval(c, r, tint)
		_pixel_oval(c + Vector2(-5, -6) * scale_value, r * Vector2(0.58, 0.38), tint.lightened(0.09))
		for leaf in range(2):
			var leaf_p := c + Vector2(-9 + leaf * 8, -2 + (leaf % 2) * 5) * scale_value
			draw_rect(Rect2(leaf_p.snapped(Vector2(2, 2)), Vector2(4, 2) * maxf(1, scale_value)), tint.lightened(0.13))

func _draw_border_groves() -> void:
	# Clustered woodland frames all four approaches while leaving cardinal lanes open.
	var groves := [Vector2(56, 111), Vector2(106, 72), Vector2(166, 66), Vector2(227, 54), Vector2(294, 52), Vector2(611, 54), Vector2(681, 60), Vector2(743, 78), Vector2(816, 92), Vector2(859, 140), Vector2(66, 194), Vector2(58, 267), Vector2(65, 453), Vector2(70, 523), Vector2(107, 586), Vector2(169, 628), Vector2(242, 640), Vector2(310, 648), Vector2(596, 645), Vector2(670, 638), Vector2(737, 608), Vector2(812, 579), Vector2(851, 521), Vector2(846, 450), Vector2(848, 264), Vector2(850, 195)]
	for i in range(groves.size()):
		var p: Vector2 = groves[i]
		p.x = clampf(p.x, 64, 836)
		p.y = clampf(p.y, 96, 650)
		var scale_value := 0.63 + float(i % 3) * 0.1
		_pixel_oval(p + Vector2(9, 12), Vector2(43, 20) * scale_value, Color(0.07, 0.14, 0.09, 0.35))
		draw_rect(Rect2(p + Vector2(-4, -24), Vector2(8, 29)), Color("6a5a3c"))
		_draw_crown(p + Vector2(0, -20), scale_value, true)
	var outer := field_size.x / 2
	for side in [-1, 1]:
		var x := 370.0
		while x < outer + 60:
			# A natural canopy, with an open lake and ruins between the edges.
			for row in [0, 5]:
				var p := CENTER + Vector2(side * x + sin(x * 0.03) * 14, -292 + row * 114 + cos(x * 0.05) * 14)
				_draw_crown(p, 1.05 + fmod(x, 3) * 0.06, true)
			if x > outer - 110:
				for row in range(1, 5):
					var p := CENTER + Vector2(side * x + sin(row * 2.1) * 20, -300 + row * 116)
					_draw_crown(p, 1.05, true)
			x += 78

func _draw_sanctuary_edges() -> void:
	var extent := field_size.x * 0.5
	var lake := CENTER + Vector2(-lerpf(390, extent - 130, 0.55), 8)
	_pixel_oval(lake + Vector2(0, 12), Vector2(130, 183), Color("5d775c"))
	_pixel_oval(lake, Vector2(118, 171), Color("395f61"))
	_pixel_oval(lake + Vector2(-5, 2), Vector2(102, 156), Color("2d5b69"))
	_pixel_oval(lake + Vector2(-7, 6), Vector2(81, 138), Color("315b73"))
	for ripple in range(14):
		var p := lake + Vector2(sin(ripple * 4.2) * 67, -135 + ripple * 21)
		var drift := 0.0 if reduced_motion else sin(clock * 0.8 + ripple) * 2
		draw_line(p + Vector2(drift, 0), p + Vector2(10 + ripple % 4 * 5 + drift, 0), Color("6a9299"), 2)
	for leaf in range(7):
		var p := lake + Vector2(cos(leaf * 3.4) * 86, sin(leaf * 3.4) * 131)
		_pixel_oval(p, Vector2(8, 4), Color("729169"))
		if leaf % 3 == 0:
			draw_circle(p + Vector2(2, -3), 2, Color("dbc3bc"))
	var shrine := CENTER + Vector2(lerpf(390, extent - 130, 0.55), 22)
	_pixel_oval(shrine, Vector2(129, 155), Color("4f6656"))
	for stone in range(9):
		var a := stone * TAU / 9
		var p := shrine + Vector2(cos(a) * 87, sin(a) * 118)
		draw_rect(Rect2(p - Vector2(15, 8), Vector2(30, 16)), Color("354f4a"))
		draw_rect(Rect2(p - Vector2(13, 10), Vector2(26, 13)), Color("7f8e7d"))
		draw_line(p - Vector2(10, 9), p + Vector2(9, -9), Color("b6bca1"), 2)
	for side in [-1, 1]:
		var p := shrine + Vector2(side * 52, -16)
		draw_rect(Rect2(p - Vector2(13, 80), Vector2(26, 90)), Color("354e49"))
		draw_rect(Rect2(p - Vector2(11, 80), Vector2(21, 86)), Color("788b7c"))
		draw_rect(Rect2(p - Vector2(11, 80), Vector2(6, 86)), Color("9da894"))
		draw_rect(Rect2(p - Vector2(17, 85), Vector2(34, 10)), Color("b5bda4"))
		draw_line(p + Vector2(-6, -52), p + Vector2(4, -43), Color("405c50"), 3)
	_pixel_oval(shrine + Vector2(0, -12), Vector2(33, 18), Color("8a9983"))
	_poly([shrine + Vector2(0, -60), shrine + Vector2(13, -35), shrine + Vector2(0, -12), shrine + Vector2(-13, -35)], Color("82babc"))
	_poly([shrine + Vector2(0, -60), shrine + Vector2(0, -12), shrine + Vector2(-13, -35)], Color("bad8c9"))

func _draw_manual_selection_ring(base: Vector2) -> void:
	var tint: Color = Color("b9d8c0")
	_ellipse(base + Vector2(0, 8), Vector2(29, 12), Color(tint, 0.12))
	draw_arc(base + Vector2(0, 6), 29, 0.1, TAU - 0.1, 40, Color(tint, 0.95), 2.5, true)
	for side: int in range(4):
		var direction: Vector2 = Vector2.from_angle(side * PI / 2.0 + PI / 4.0)
		draw_line(base + Vector2(0, 6) + direction * 31, base + Vector2(0, 6) + direction * 37, tint, 2, true)

func _draw_manual_control_overlay() -> void:
	if not bool(world.get("manual_tree_control")) or not world.has_method("get_tree_aim_preview"):
		return
	var preview: Dictionary = world.call("get_tree_aim_preview")
	if preview.is_empty():
		return
	var attack_origin: Vector2 = preview.get("origin", CENTER + Vector2(0, -36))
	var range_origin: Vector2 = preview.get("range_origin", CENTER)
	var attack_range: float = maxf(1.0, float(preview.get("range", 300.0)))
	var in_range: bool = bool(preview.get("in_range", false))
	var valid: bool = bool(preview.get("valid", false))
	var tint: Color = Color("e3b15b")
	# Indicadores de lectura, no hitboxes: el árbol conserva su origen y rango propios.
	var ui: float = _ui_scale()
	var origin_ring: float = 9.0 * ui
	draw_circle(attack_origin, origin_ring, Color(tint, 0.16), true, -1, true)
	draw_arc(attack_origin, origin_ring, 0, TAU, 24, Color(tint, 0.92), 1.8 * ui, true)
	_poly([attack_origin + Vector2(0, -4.5 * ui), attack_origin + Vector2(4.5 * ui, 0), attack_origin + Vector2(0, 4.5 * ui), attack_origin + Vector2(-4.5 * ui, 0)], Color(tint, 0.95))
	draw_arc(range_origin, attack_range, 0, TAU, 64, Color(tint, 0.18), 1.2 * ui, true)
	if not valid:
		return
	var requested: Vector2 = preview.get("requested_position", world.get("manual_aim_world_position"))
	if str(preview.get("attack_kind", "")) == "focus_circle":
		var focus_radius: float = maxf(1.0, float(preview.get("radius", 45.0)))
		var focus_color: Color = tint if in_range else Color("ff9e88")
		# La retícula representa el área de foco del árbol, no una trayectoria.
		draw_circle(requested, focus_radius, Color(focus_color, 0.10), true, -1, true)
		draw_arc(requested, focus_radius, 0.0, TAU, 64, Color(focus_color, 0.94), 2.4 * ui, true)
		draw_arc(requested, focus_radius * 0.88, 0.0, TAU, 48, Color(focus_color, 0.4), 1.1 * ui, true)
		draw_circle(requested, 2.4 * ui, Color(focus_color, 0.96), true, -1, true)
		if not in_range:
			_draw_aim_warning(requested, ui)
		return
	var endpoint: Vector2 = preview.get("resolved_position", requested)
	draw_dashed_line(attack_origin, endpoint, Color(tint, 0.72), 2.0 * ui, 10.0 * ui, 8.0 * ui)
	if not in_range:
		draw_dashed_line(endpoint, requested, Color("e98576", 0.72), 2.0 * ui, 7.0 * ui, 6.0 * ui)
	# Punto pedido siempre visible; si está fuera de alcance queda separado del impacto posible.
	var reticle_color: Color = tint if in_range else Color("ff9e88")
	var reticle_radius: float = 9.0 * ui
	var reticle_gap: float = 7.0 * ui
	var reticle_tip: float = 15.0 * ui
	draw_circle(requested, reticle_radius, Color(reticle_color, 0.12), true, -1, true)
	draw_arc(requested, 10.0 * ui, 0, TAU, 32, reticle_color, 2.0 * ui, true)
	draw_line(requested - Vector2(reticle_tip, 0), requested - Vector2(reticle_gap, 0), reticle_color, 2.0 * ui, true)
	draw_line(requested + Vector2(reticle_gap, 0), requested + Vector2(reticle_tip, 0), reticle_color, 2.0 * ui, true)
	draw_line(requested - Vector2(0, reticle_tip), requested - Vector2(0, reticle_gap), reticle_color, 2.0 * ui, true)
	draw_line(requested + Vector2(0, reticle_gap), requested + Vector2(0, reticle_tip), reticle_color, 2.0 * ui, true)
	if not in_range:
		draw_arc(endpoint, 7.0 * ui, 0, TAU, 24, Color("f2c376"), 2.0 * ui, true)
		_draw_aim_warning(requested, ui)

func _draw_aim_warning(requested: Vector2, ui: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var font_size: int = _readable_font_size(13.0, 12.0)
	var text: String = L10nScript.t("FUERA DE ALCANCE")
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var padding: float = 4.0 * ui
	var offset_x: float = 14.0 * ui
	# El aviso no debe salirse del borde cuando se apunta cerca de un extremo.
	var screen_scale: float = absf(world.scale.x) if world != null else 1.0
	var screen_point: Vector2 = get_global_transform() * requested
	var box_screen_width: float = (text_size.x + padding * 2.0) * screen_scale
	var flip: bool = screen_point.x + offset_x * screen_scale + box_screen_width > get_viewport_rect().size.x
	var baseline: Vector2 = requested + Vector2(-(text_size.x + offset_x) if flip else offset_x, -10.0 * ui)
	var box := Rect2(
		baseline + Vector2(-padding, -float(font.get_ascent(font_size)) - padding),
		Vector2(text_size.x + padding * 2.0, float(font_size) + padding * 2.0)
	)
	draw_rect(box, Color(0.10, 0.08, 0.06, 0.82), true)
	draw_rect(box, Color("c98a6d", 0.55), false, maxf(1.0, ui))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ffd0aa"))

func _draw_target_preview() -> void:
	if hover_skill_index < 0 or preview_mode:
		return
	var targets: Array = latest_status.get("skill_targets", [])
	if hover_skill_index >= targets.size() or not targets[hover_skill_index].get("valid", false):
		return
	var target: Dictionary = targets[hover_skill_index]
	var p: Vector2 = target.get("position", CENTER)
	var radius: float = maxf(25, float(target.get("radius", 35)))
	var tint := Color("ffe5aa")
	draw_circle(p, radius, Color(tint, 0.10), true, -1, true)
	draw_arc(p, radius, 0, TAU, 64, Color(tint, 0.8), 2, true)
	for side in range(4):
		var d := Vector2.from_angle(side * PI / 2)
		draw_line(p + d * (radius - 5), p + d * (radius + 8), tint, 2, true)

func _draw_pixel_equipment(key: String, p: Vector2) -> void:
	# Equipment remains readable even at the original 16 px character scale.
	if key == "archer":
		draw_rect(Rect2(p + Vector2(17, -30), Vector2(3, 23)), Color("6e4a2f"))
		draw_rect(Rect2(p + Vector2(20, -25), Vector2(3, 13)), Color("c4a265"))
		draw_line(p + Vector2(16, -30), p + Vector2(16, -7), Color("e5d2a2"), 1)
		draw_rect(Rect2(p + Vector2(7, -20), Vector2(21, 2)), Color("e8dcb0"))
	elif key == "mage":
		draw_rect(Rect2(p + Vector2(18, -27), Vector2(3, 28)), Color("967453"))
		draw_rect(Rect2(p + Vector2(15, -32), Vector2(9, 7)), Color("8ed4d0"))
		draw_rect(Rect2(p + Vector2(18, -35), Vector2(3, 3)), Color("d7f2d7"))
	elif key == "sentinel":
		draw_rect(Rect2(p + Vector2(-22, -23), Vector2(14, 17)), Color("384d47"))
		draw_rect(Rect2(p + Vector2(-20, -21), Vector2(10, 13)), Color("8da993"))
		draw_rect(Rect2(p + Vector2(-16, -19), Vector2(2, 10)), Color("e0cd8a"))


