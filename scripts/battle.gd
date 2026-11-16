extends Node2D

const L10nScript = preload("res://scripts/l10n.gd")

signal battle_finished(result: Dictionary)
signal status_changed(status: Dictionary)
signal feedback(kind: String, position: Vector2, amount: float, tint: Color)
signal threat_started(enemy_id: int, kind: String, duration: float)
signal threat_resolved(enemy_id: int, outcome: String)
signal guardian_state_changed(roster_instance_id: String, from_state: String, to_state: String)
signal guardian_target_changed(roster_instance_id: String, target_id: int)
signal signature_cast(roster_instance_id: String, ability_id: String, target_ids: Array)
signal evolution_unlocked(evolution_name: String)
signal intermission_started(next_wave: int) # Retained for older callers; ritual has no intermission.

const CENTER: Vector2 = Vector2(450, 350)
const RADII: Array[float] = [100.0, 175.0, 245.0]
const RING_RADIUS: float = 175.0
const SECTOR_NAMES: Array[String] = ["NORTE", "ESTE", "SUR", "OESTE"]
const TREE_EMERGENCY_RADIUS: float = 315.0
const TREE_EMERGENCY_DAMAGE: float = 20.0
const TREE_EMERGENCY_PUSH: float = 55.0
const TREE_EMERGENCY_STUN: float = 2.0
const TREE_EMERGENCY_COOLDOWN: float = 45.0
const TREE_EMERGENCY_MAX_USES: int = 2
const TREE_EMERGENCY_MAX_CHARGES: int = 2
const ADDON_RADIUS: float = 75.0
const ADDON_RANGE: float = 220.0
const ADDON_SLOT_COUNT: int = 2
const ADDON_SPARK_SPLASH_RADIUS: float = 45.0
const ADDON_SPARK_SHOTS: int = 3
const ADDON_INITIAL_DELAYS: Array[float] = [0.3, 1.1]
const ADDON_RNG_SEED_OFFSET: int = 104729
const MOBILE_MOVE_SPEED: float = 145.0
const MOBILE_HOME_LEASH: float = 100.0
const MOBILE_THREAT_RADIUS: float = 360.0
const MOBILE_TREE_CLEARANCE: float = 70.0
const MOBILE_SLOT_OFFSET: float = 18.0
const PALADIN_BLOCK_RADIUS: float = 62.0
const PALADIN_BLOCK_RELEASE_RADIUS: float = 86.0
const PALADIN_STATIC_BLOCK_RADIUS: float = 60.0
const PALADIN_STATIC_BLOCK_RELEASE_RADIUS: float = 80.0
const PALADIN_MAX_BLOCKS: int = 2
const PALADIN_GUARD_MAX: float = 120.0
const PALADIN_RETREAT_DURATION: float = 6.0
const PALADIN_STANDOFF: float = 52.0
const RANGED_STANDOFF_FACTOR: float = 0.58
const BRUTE_EXPOSED_DURATION: float = 2.5
const BRUTE_EXPOSED_DAMAGE_MULTIPLIER: float = 1.25
const COMBAT_LOG_SCHEMA_VERSION: int = 1
const RUNTIME_VERSION: String = "16.0-pilot"
## Versión del contrato status/result del combate (F0). Las claves solo se agregan.
const CONTRACT_VERSION: int = 1
const MANUAL_TREE_RING_RADIUS: float = 88.0
const MANUAL_PALADIN_RADIUS: float = 50.0
const MANUAL_PROJECTILE_SPEED: float = 650.0
const MANUAL_PROJECTILE_RADIUS: float = 7.0
const MANUAL_MELEE_HALF_ANGLE: float = 0.62
const TREE_COMMAND_PROFILE_ID: String = "tree_command_20"
const TREE_COMMAND_PROFILE_PATH: String = "res://data/tree_command_20.json"
## K1 (iteración 29): perfil opt-in donde el círculo del árbol es la única fuente de
## golpe del escuadrón. Los guardianes conservan formación, poderes y retirada, pero no
## disparan básicos propios; el daño y el radio del círculo compensan ese DPS.
const COMBAT_29_PROFILE_ID: String = "combat_29"
const COMBAT_29_PROFILE_PATH: String = "res://data/combat_29.json"
const TREE_CONTROL_PROFILE_IDS: Array[String] = [TREE_COMMAND_PROFILE_ID, COMBAT_29_PROFILE_ID]
## W5 (iteración 24): ritmo de llegada de la horda continua. Las unidades de un mismo
## evento entran escalonadas desde el borde del claro para sostener la presión sin
## alterar daño, vida ni velocidad de los enemigos.
const PACING_STAGGER_INTERVAL_S: float = 1.1
const PACING_STAGGER_MAX_S: float = 12.0
const PACING_MAX_SPAWN_DISTANCE: float = 560.0
const PACING_BASE_SPAWN_DISTANCE: float = 315.0
const PERFECT_WARD_WINDOW: float = 0.8
const GUARDIAN_STATES: Array[String] = ["GUARD", "ACQUIRE", "APPROACH", "ENGAGE", "STALLED", "RETURN", "GUARD_BROKEN"]
const GUARDIAN_TARGET_LOCK: float = 0.6
const GUARDIAN_STALL_THRESHOLD: float = 0.6
const GUARDIAN_STALL_MIN_PROGRESS: float = 2.0
const GUARDIAN_INACCESSIBLE_DURATION: float = 1.5
const GUARDIAN_DETOUR_DISTANCE: float = 46.0
const DEFAULT_GUARDIAN_POSTS: Array[String] = ["north", "east", "south", "west"]
const RunProgression = preload("res://scripts/run_progression.gd")
const BalanceDBScript = preload("res://scripts/data/balance_db.gd")
var enemy_defs: Dictionary = {}
var unit_defs: Dictionary = {}
var equipment_defs: Dictionary = {}
var wave_defs: Dictionary = {}
var formation_defs: Dictionary = {}
var runtime_profile_defs: Dictionary = {}
var legacy_ability_slots: Dictionary = {}
var runtime_profile_id: String = "legacy-reference"
var deployment_mode: String = "legacy_static"
var assigned_movement_enabled: bool = true
var guardian_capacity: int = 2
var roster_instances: Array[Dictionary] = []
var cooldown_bindings: Array[Dictionary] = []
var guardian_motion: Array[Dictionary] = []
var active_waves: Array = []
var content_errors: Array[String] = []
var content_valid: bool = false
var diagnostic_scenario_id: String = ""
var active_scenario_id: String = "campaign"
var content_version: String = ""
var continuous_encounter: bool = false
var encounter_duration_s: float = 0.0
var encounter_id: String = ""
var encounter_boss_id: String = ""
var boss_spawned: bool = false
var boss_defeated: bool = false
var boss_kills: int = 0
var spawn_queue_limit: int = 0
var completed_encounter_rewards: Array[String] = []
var encounter_warnings: Dictionary = {}
var combat_run_id: String = ""
var combat_seed: int = 42
var combat_events: Array[Dictionary] = []
var combat_loadout: Dictionary = {}
var team: Array[String] = []
var enemies: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var defender_positions: Array[Vector2] = []
var mobile_target_ids: Array[int] = []
var guardian_guard: Array[float] = []
var guardian_retreat_timers: Array[float] = []
var guardian_block_ids: Array = []
var mobile_defenders: bool = false
var manual_tree_control: bool = false
var controlled_guardian_instance_id: String = ""
## W5: telemetría aditiva de cambios de guardián controlado (solo se agrega al status).
var guardian_switches: int = 0
var manual_aim_world_position: Vector2 = CENTER
var manual_aim_last_direction: Vector2 = Vector2.UP
var manual_aim_valid: bool = false
var manual_firing: bool = false
var manual_basic_attacks: int = 0
var manual_shots_hit: int = 0
var manual_shots_missed: int = 0
var combat_profile_id: String = ""
var combat_profile_data: Dictionary = {}
var tree_basic_attack_timer: float = 0.0
var tree_basic_attacks: int = 0
var tree_basic_shots_hit: int = 0
var tree_basic_shots_missed: int = 0
var tree_basic_damage_real: float = 0.0
var guardian_basic_damage_real: Array[float] = []
var tree_addons: bool = false
var addon_loadout: Array[String] = ["thorn", "thorn"]
var rings: Array[float] = [180.0, 180.0, 180.0, 180.0]
var ring_max: Array[float] = [180.0, 180.0, 180.0, 180.0]
var shields: Array[float] = [0.0, 0.0, 0.0, 0.0]
var damage_by_sector: Array[float] = [0.0, 0.0, 0.0, 0.0]
var core: float = 240.0
var core_max: float = 240.0
var defense_mode: String = "wall"
var cooldowns: Array[float] = []
var cooldown_max: Array[float] = []
var attack_timers: Array[float] = []
var defender_sectors: Array[int] = []
var talents: Dictionary = {}
var equipment: Dictionary = {}
var item_loadouts: Dictionary = {}
var item_definitions: Dictionary = {}
var affinity_modifiers: Dictionary = {}
var affinity_effects: Array[Dictionary] = []
var dominion_pierce_hits: int = 0
var dominion_root_applications: int = 0
var dominion_barrier_grants: int = 0
var item_effects_by_instance: Dictionary = {}
var tree_progress_modifiers: Dictionary = {}
var affinity_barrier_cooldown_remaining: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var running: bool = false
var paused: bool = false
var finished: bool = false
var time_scale: float = 1.0
var sector: int = 0
var elapsed: float = 0.0
var wave: int = 0
var spawned: int = 0
var kills: int = 0
var spawn_timer: float = 3.0
var status_timer: float = 0.0
var visual: Variant = null
var reduced_motion: bool = false
var high_contrast: bool = false
var abilities_used: int = 0
var skill_kills: int = 0
var impact_timer: float = 0.0
var wave_banner_timer: float = 0.0
var awaiting_choice: bool = false
var damage_multiplier: float = 1.0
var cooldown_multiplier: float = 1.0
var blessings: Array[String] = []
var ritual_duration: float = 180.0
var next_enemy_id: int = 1
var phase_spawned: int = 0
var accumulator: float = 0.0
var damage_prevented: float = 0.0
var healing_real: float = 0.0
var healing_effective: float = 0.0
var enemy_healing_effective: float = 0.0
var damage_useful: float = 0.0
var perfect_blocks: int = 0
var core_damage: float = 0.0
var _defense_damage_sources: Dictionary = {}
var _last_tree_hit: Dictionary = {}
var skill_uses: Array[int] = [0, 0, 0, 0]
var ability_use_counts: Dictionary = {}
var simulation_tick: int = 0
var phase_duration: float = 40.0
var encounter_schedule: Array[Dictionary] = []
var encounter_cursor: int = 0
var interrupts_confirmed: int = 0
var crit_rolls: int = 0
var crit_hits: int = 0
var crit_damage_real: float = 0.0
var combo_hits: int = 0
var tree_cooldown: float = 0.0
var tree_shots: int = 0
var tree_damage_real: float = 0.0
var addon_timers: Array[float] = []
var addon_haste_timers: Array[float] = []
var addon_splash_shots: Array[int] = []
var addon_shots: int = 0
var addon_damage_real: float = 0.0
var addon_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var tree_emergency_charges: int = 1
var tree_emergency_uses: int = 0
var tree_emergency_cooldown: float = 0.0
var completed_waves: int = 0
var completed_wave_ids: Array[int] = []
var wave_event_totals: Array[int] = []
var wave_events_spawned: Array[int] = []
var pending_loot: Array[Dictionary] = []
var loot_applied: int = 0
var loot_skipped: int = 0
var hero_damage_boost_timers: Array[float] = []
var skill_target_cache: Array[Dictionary] = []
var skill_target_locks: Array[float] = []
var run_progression_enabled: bool = false
var progression: Variant = null
var run_wave_index: int = 1
var run_wave_elapsed: float = 0.0
var run_wave_cleared: bool = false
var run_live_enemy_cap: int = 60
var spawn_queue_overflow_policy: String = "drop_after_timeout"
var run_spawn_queue: Array[Dictionary] = []
var run_spawn_queue_peak: int = 0
var run_truce_remaining: float = 0.0
var run_spawn_cooldown: float = 0.0
var run_spawn_interval: float = 0.12
var run_deferred_events: Dictionary = {}
var run_deferred_total: int = 0
var run_discarded_total: int = 0
var run_spawn_suppressed_total: int = 0
var run_max_deferred_s: float = 0.0
var run_max_defer_s: float = 8.0
var run_barrier_hp: float = 0.0
var run_barrier_remaining: float = 0.0
var basic_attack_counts: Array[int] = []
var addon_attack_counts: Array[int] = []
var paladin_ward_rebuff_remaining: Array[float] = []
var paladin_ward_rebuff_announce_remaining: Array[float] = []

var balance_db: Variant = null
var balance_available: bool = false
var balance_chapters: Array[Dictionary] = []
var balance_errors: Array[String] = []
var peak_alive: int = 0
var empty_seconds: float = 0.0
var starvation_seconds: float = 0.0
var longest_empty_streak_s: float = 0.0
var first_tree_damage_s: float = -1.0
var elite_variants_spawned: int = 0
var elite_variant_kills: int = 0
var role_deferred_total: int = 0
var _role_deferred_events: Dictionary = {}
var _elite_variant_events: Dictionary = {}
var _empty_streak_s: float = 0.0
var difficulty_id: String = "marcha"
var difficulty_hp_mult: float = 1.0
var difficulty_damage_mult: float = 1.0
var difficulty_elite_bonus: float = 0.0

func _ready() -> void:
	visual = load("res://scripts/battle_view.gd").new()
	add_child(visual)
	visual.setup(self)
	visual.set_reduced_motion(reduced_motion)
	visual.set_high_contrast(high_contrast)

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if is_instance_valid(visual): visual.set_reduced_motion(value)


func set_high_contrast(value: bool) -> void:
	high_contrast = value
	if is_instance_valid(visual): visual.set_high_contrast(value)

func _load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

static func is_tree_control_profile_id(profile_id: String) -> bool:
	## Perfiles cuyo ataque principal es el círculo del árbol; comparten cámara,
	## formación, apuntado posicional y política de objetivos.
	return TREE_CONTROL_PROFILE_IDS.has(profile_id)

static func tree_control_profile_path(profile_id: String) -> String:
	match profile_id:
		TREE_COMMAND_PROFILE_ID: return TREE_COMMAND_PROFILE_PATH
		COMBAT_29_PROFILE_ID: return COMBAT_29_PROFILE_PATH
	return ""

func _is_number_value(value: Variant) -> bool:
	return value is int or value is float

func _is_integer_value(value: Variant) -> bool:
	return _is_number_value(value) and is_equal_approx(float(value), float(int(value)))

func _vector_from_data(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if not value is Array or value.size() < 2 or not _is_number_value(value[0]) or not _is_number_value(value[1]): return fallback
	return Vector2(float(value[0]), float(value[1]))

func _ability_by_id(definition_id: String, ability_id: String) -> Dictionary:
	var definition: Dictionary = unit_defs.get(definition_id, {})
	for raw_skill: Variant in definition.get("skills", []):
		if raw_skill is Dictionary and str(raw_skill.get("ability_id", "")) == ability_id: return raw_skill
	return {}

func _legacy_ability_id(definition_id: String, ordinal: int) -> String:
	var slots: Dictionary = legacy_ability_slots.get("slots", {})
	var mapped: Variant = slots.get(definition_id, [])
	if mapped is Array and ordinal >= 0 and ordinal < mapped.size(): return str(mapped[ordinal])
	return ""

func _formation_position(post_id: String, subpost_index: int = 0) -> Vector2:
	var posts: Dictionary = formation_defs.get("post_lookup", {})
	var post: Dictionary = posts.get(post_id, {})
	if post.is_empty(): return CENTER
	var anchor: Vector2 = _vector_from_data(post.get("anchor", []), CENTER)
	var radial: Vector2 = (anchor - CENTER).normalized()
	if radial.is_zero_approx(): radial = Vector2.UP
	var tangent: Vector2 = radial.orthogonal()
	var subposts: Array = post.get("subposts", [])
	var index: int = posmod(subpost_index, maxi(1, subposts.size()))
	var offset: float = float(subposts[index].get("tangent_offset", 0.0)) if index < subposts.size() else 0.0
	return anchor + tangent * offset

func _formation_sector(post_id: String) -> int:
	var post: Dictionary = formation_defs.get("post_lookup", {}).get(post_id, {})
	return int(post.get("sector", -1))

func _formation_subpost_count() -> int:
	var total: int = 0
	for post: Dictionary in formation_defs.get("posts", []): total += post.get("subposts", []).size()
	return total

func _build_formation_lookup() -> void:
	var lookup: Dictionary = {}
	for raw_post: Variant in formation_defs.get("posts", []):
		if raw_post is Dictionary:
			var post: Dictionary = raw_post.duplicate(true)
			lookup[str(post.get("post_id", ""))] = post
	formation_defs["post_lookup"] = lookup

func _post_subindex_for_slot(slot: int) -> int:
	if slot < 0 or slot >= roster_instances.size(): return 0
	var post_id: String = str(roster_instances[slot].get("post_id", ""))
	var subindex: int = 0
	for previous_slot: int in range(slot):
		if str(roster_instances[previous_slot].get("post_id", "")) == post_id: subindex += 1
	return subindex

func _validate_content() -> Array[String]:
	var errors: Array[String] = []
	if not combat_profile_id.is_empty():
		if not is_tree_control_profile_id(combat_profile_id):
			errors.append("Perfil de combate desconocido: %s." % combat_profile_id)
		elif combat_profile_data.is_empty():
			errors.append("No se pudo cargar el perfil %s." % combat_profile_id)
		else:
			var profile: Dictionary = combat_profile_data
			var tree_attack: Variant = profile.get("tree_basic_attack", {})
			var guardian_basics: Variant = profile.get("guardian_basics", {})
			var formation: Variant = profile.get("guardian_formation", {})
			var targeting: Variant = profile.get("targeting", {})
			if int(profile.get("schema_version", -1)) != 1 or str(profile.get("profile_id", "")) != combat_profile_id:
				errors.append("El perfil de combate tiene versión o ID inválidos.")
			if not tree_attack is Dictionary or str(tree_attack.get("attack_id", "")) != "attack:tree:basic":
				errors.append("El básico del árbol no tiene un attack_id estable.")
			else:
				for field: String in ["damage", "interval_s", "range", "radius"]:
					if not _is_number_value(tree_attack.get(field)) or float(tree_attack[field]) <= 0.0:
						errors.append("El básico del árbol requiere %s positivo." % field)
				if str(tree_attack.get("attack_kind", "")) != "focus_circle":
					errors.append("El básico del árbol debe usar focus_circle.")
				var offset: Variant = tree_attack.get("origin_offset", [])
				if not offset is Array or offset.size() < 2 or not _is_number_value(offset[0]) or not _is_number_value(offset[1]):
					errors.append("El origen del básico del árbol requiere un offset 2D válido.")
			if not guardian_basics is Dictionary or not _is_number_value(guardian_basics.get("damage_multiplier")) or float(guardian_basics.get("damage_multiplier", 0.0)) <= 0.0 or not _is_number_value(guardian_basics.get("interval_multiplier")) or float(guardian_basics.get("interval_multiplier", 0.0)) <= 0.0:
				errors.append("Los multiplicadores iniciales de básicos guardianes deben ser positivos.")
			if guardian_basics is Dictionary and (not _is_integer_value(guardian_basics.get("mage_max_targets")) or int(guardian_basics.get("mage_max_targets", 0)) < 1):
				errors.append("El límite de blancos del básico de área del Tejedor debe ser un entero positivo.")
			if guardian_basics is Dictionary and guardian_basics.has("auto_attacks") and not guardian_basics.get("auto_attacks") is bool:
				errors.append("El flag de básicos automáticos de guardianes debe ser booleano.")
			if combat_profile_id == COMBAT_29_PROFILE_ID and (not guardian_basics is Dictionary or guardian_basics.get("auto_attacks", true) != false):
				errors.append("El perfil combat_29 requiere guardianes sin básico automático.")
			if not formation is Dictionary or str(formation.get("formation_id", "")) != "tree_guardian_ring_v1" or not _is_number_value(formation.get("radius")) or float(formation.get("radius", 0.0)) <= 0.0 or not _is_number_value(formation.get("minimum_separation")) or float(formation.get("minimum_separation", 0.0)) <= 0.0:
				errors.append("La formación fija de guardianes es inválida.")
			if not targeting is Dictionary or str(targeting.get("policy_id", "")) != "target:tree_command_threat_weighted_v1" or not _is_number_value(targeting.get("target_lock_s")) or float(targeting.get("target_lock_s", 0.0)) < 0.0:
				errors.append("La política de objetivos del perfil es inválida.")
	if enemy_defs.is_empty(): errors.append("No hay definiciones de enemigos.")
	var ability_ids: Dictionary = {}
	for definition_id: Variant in unit_defs.keys():
		if str(definition_id) == "addons": continue
		var unit: Variant = unit_defs[definition_id]
		if not unit is Dictionary:
			errors.append("Unidad %s: definición inválida." % str(definition_id))
			continue
		var skills: Variant = unit.get("skills", [])
		if not skills is Array or skills.size() != 2:
			errors.append("Unidad %s: debe conservar dos habilidades legacy." % str(definition_id))
			continue
		for skill: Variant in skills:
			if not skill is Dictionary:
				errors.append("Unidad %s: habilidad inválida." % str(definition_id))
				continue
			var ability_id: String = str(skill.get("ability_id", ""))
			if not ability_id.begins_with("ability:%s:" % str(definition_id)) or ability_ids.has(ability_id):
				errors.append("Unidad %s: ability_id ausente, duplicado o sin namespace." % str(definition_id))
			else:
				ability_ids[ability_id] = true
		var signature_id: String = str(unit.get("signature_ability_id", ""))
		var signature_found: bool = false
		for skill: Variant in skills:
			if skill is Dictionary and str(skill.get("ability_id", "")) == signature_id: signature_found = true
		if not signature_found: errors.append("Unidad %s: signature_ability_id no apunta a una habilidad propia." % str(definition_id))
	var legacy_slots: Variant = legacy_ability_slots.get("slots", {})
	if not legacy_slots is Dictionary:
		errors.append("Falta el adaptador de ordinales legacy.")
	else:
		for definition_id: Variant in unit_defs.keys():
			if str(definition_id) == "addons": continue
			var mapped: Variant = legacy_slots.get(str(definition_id), [])
			if not mapped is Array or mapped.size() != 2:
				errors.append("Unidad %s: el adaptador legacy debe tener dos IDs." % str(definition_id))
				continue
			for mapped_id: Variant in mapped:
				if not _ability_by_id(str(definition_id), str(mapped_id)).is_empty(): continue
				errors.append("Unidad %s: el adaptador legacy apunta a una habilidad inexistente." % str(definition_id))
	if formation_defs.is_empty() or not formation_defs.get("posts", []) is Array or formation_defs.get("posts", []).is_empty():
		errors.append("No hay puestos de formación válidos.")
	else:
		var arena: Dictionary = formation_defs.get("arena", {})
		var bounds: Variant = arena.get("ground_bounds", [])
		var center: Vector2 = _vector_from_data(arena.get("center", []), CENTER)
		var clearance: float = float(arena.get("tree_clearance", MOBILE_TREE_CLEARANCE))
		var minimum_separation: float = float(arena.get("minimum_separation", 0.0))
		var footprint_radius: Variant = arena.get("footprint_radius")
		var positions: Array[Vector2] = []
		var seen_post_ids: Dictionary = {}
		var bounds_valid: bool = bounds is Array and bounds.size() >= 4
		var footprint_valid: bool = _is_number_value(footprint_radius) and float(footprint_radius) > 0.0 and minimum_separation >= float(footprint_radius) * 2.0
		if not bounds_valid or minimum_separation <= 0.0:
			errors.append("La arena debe definir límites y separación positiva.")
		if not footprint_valid:
			errors.append("La separación mínima debe cubrir dos radios del footprint.")
		if bounds_valid and minimum_separation > 0.0 and footprint_valid:
			for post: Variant in formation_defs.get("posts", []):
				if not post is Dictionary: continue
				var post_id: String = str(post.get("post_id", ""))
				var post_sector: Variant = post.get("sector")
				var post_leash: Variant = post.get("leash_radius")
				if post_id.is_empty() or seen_post_ids.has(post_id):
					errors.append("Los puestos requieren post_id único y no vacío.")
				else:
					seen_post_ids[post_id] = true
				if not _is_integer_value(post_sector) or int(post_sector) < 0 or int(post_sector) > 3:
					errors.append("Puesto %s: sector inválido." % post_id)
				if not _is_number_value(post_leash) or float(post_leash) <= 0.0:
					errors.append("Puesto %s: leash_radius debe ser positivo." % post_id)
				var anchor: Vector2 = _vector_from_data(post.get("anchor", []), Vector2(-1.0, -1.0))
				var radial: Vector2 = (anchor - center).normalized()
				if radial.is_zero_approx(): radial = Vector2.UP
				var subposts: Variant = post.get("subposts", [])
				if not subposts is Array or subposts.is_empty():
					errors.append("Puesto %s: faltan subpuestos." % str(post.get("post_id", "")))
					continue
				var seen_subpost_ids: Dictionary = {}
				for subpost: Variant in subposts:
					if not subpost is Dictionary: continue
					var subpost_id: String = str(subpost.get("subpost_id", ""))
					var tangent_offset: Variant = subpost.get("tangent_offset")
					if subpost_id.is_empty() or seen_subpost_ids.has(subpost_id):
						errors.append("Puesto %s: subpost_id vacío o duplicado." % post_id)
					else:
						seen_subpost_ids[subpost_id] = true
					if not _is_number_value(tangent_offset):
						errors.append("Subpuesto %s: tangent_offset debe ser numérico." % subpost_id)
						continue
					var point: Vector2 = anchor + radial.orthogonal() * float(tangent_offset)
					if point.x < float(bounds[0]) or point.y < float(bounds[1]) or point.x > float(bounds[2]) or point.y > float(bounds[3]):
						errors.append("Subpuesto %s: queda fuera del suelo." % str(subpost.get("subpost_id", "")))
					if point.distance_to(center) < clearance:
						errors.append("Subpuesto %s: invade el núcleo del árbol." % str(subpost.get("subpost_id", "")))
					for other: Vector2 in positions:
						if point.distance_to(other) < minimum_separation:
							errors.append("Los subpuestos no respetan la separación mínima.")
							break
					positions.append(point)
	var profiles: Variant = runtime_profile_defs.get("profiles", [])
	if not profiles is Array or profiles.is_empty():
		errors.append("No hay perfiles de runtime para validar capacidad.")
	var profile_ids: Dictionary = {}
	if profiles is Array:
		for profile: Variant in profiles:
			if not profile is Dictionary: continue
			var profile_id: String = str(profile.get("profile_id", ""))
			var limit: Variant = profile.get("max_deployed_guardians")
			if profile_id.is_empty() or profile_ids.has(profile_id) or not _is_integer_value(limit) or int(limit) <= 0:
				errors.append("Perfil de runtime con ID o capacidad inválidos.")
			else: profile_ids[profile_id] = true
	for enemy_id: Variant in enemy_defs.keys():
		var definition: Variant = enemy_defs[enemy_id]
		if not definition is Dictionary:
			errors.append("Enemigo %s: definición inválida." % str(enemy_id))
			continue
		for field: String in ["health", "speed", "damage", "windup", "recovery"]:
			var value: Variant = definition.get(field)
			if not value is int and not value is float:
				errors.append("Enemigo %s: falta %s numérico." % [str(enemy_id), field])
			elif field == "health" and float(value) <= 0.0 or field != "health" and float(value) < 0.0:
				errors.append("Enemigo %s: %s fuera de rango." % [str(enemy_id), field])
	var raw_waves: Variant = wave_defs.get("waves", [])
	if not raw_waves is Array or raw_waves.is_empty():
		errors.append("El calendario debe definir al menos una fase.")
		return errors
	var raw_duration: Variant = wave_defs.get("phase_duration", 0)
	if not raw_duration is int and not raw_duration is float or float(raw_duration) <= 0.0:
		errors.append("La duración de fase debe ser positiva.")
	var encounter_event_ids: Dictionary = {}
	var continuous: bool = bool(wave_defs.get("continuous_encounter", false))
	for phase_index: int in range(raw_waves.size()):
		var phase: Variant = raw_waves[phase_index]
		if not phase is Dictionary:
			errors.append("Fase %d: definición inválida." % (phase_index + 1))
			continue
		var events: Variant = phase.get("events", [])
		if not events is Array or events.is_empty():
			errors.append("Fase %d: falta un calendario de encuentros." % (phase_index + 1))
			continue
		var previous_event_at: float = -INF
		for event_index: int in range(events.size()):
			var event: Variant = events[event_index]
			if not event is Dictionary:
				errors.append("Fase %d, encuentro %d: definición inválida." % [phase_index + 1, event_index + 1])
				continue
			var at_value: Variant = event.get("at")
			var sector_value: Variant = event.get("sector")
			var kinds: Variant = event.get("enemies", [])
			if not _is_number_value(at_value) or float(at_value) < 0.0 or float(at_value) >= float(raw_duration):
				errors.append("Fase %d, encuentro %d: instante fuera de la fase." % [phase_index + 1, event_index + 1])
			elif float(at_value) < previous_event_at:
				errors.append("Fase %d: los encuentros están fuera de orden." % (phase_index + 1))
			else:
				previous_event_at = float(at_value)
			var encounter_event_id: String = str(event.get("id", ""))
			if continuous and encounter_event_id.is_empty():
				errors.append("Fase %d, encuentro %d: falta un ID estable." % [phase_index + 1, event_index + 1])
			elif not encounter_event_id.is_empty():
				if encounter_event_ids.has(encounter_event_id):
					errors.append("ID de encuentro duplicado: %s." % encounter_event_id)
				encounter_event_ids[encounter_event_id] = true
			if not _is_integer_value(sector_value) or int(sector_value) < 0 or int(sector_value) > 3:
				errors.append("Fase %d, encuentro %d: sector inválido." % [phase_index + 1, event_index + 1])
			var event_role: String = str(event.get("role", "swarm"))
			if event_role not in ["swarm", "front", "threat", "truce"]:
				errors.append("Fase %d, encuentro %d: rol de director inválido." % [phase_index + 1, event_index + 1])
			if event_role == "truce":
				if float(event.get("duration_s", 0.0)) <= 0.0:
					errors.append("Fase %d, encuentro %d: la tregua no declara duración." % [phase_index + 1, event_index + 1])
			elif not kinds is Array or kinds.is_empty():
				errors.append("Fase %d, encuentro %d: falta una lista de enemigos." % [phase_index + 1, event_index + 1])
			elif kinds is Array:
				for kind: Variant in kinds:
					if not enemy_defs.has(str(kind)): errors.append("Enemigo desconocido %s en fase %d." % [str(kind), phase_index + 1])
	if continuous:
		var duration_value: Variant = wave_defs.get("duration_s", 0)
		var queue_limit_value: Variant = wave_defs.get("spawn_queue_limit", 0)
		var overflow_policy: String = str(wave_defs.get("spawn_queue_overflow_policy", "drop_after_timeout"))
		var defer_timeout_value: Variant = wave_defs.get("max_event_defer_s", 8.0)
		var boss_id: String = str(wave_defs.get("boss_id", ""))
		if not bool(wave_defs.get("run_progression", false)):
			errors.append("El encuentro continuo debe usar progresión de partida.")
		if not _is_number_value(duration_value) or not is_equal_approx(float(duration_value), float(raw_duration) * float(raw_waves.size())):
			errors.append("La duración total debe coincidir con las fases del encuentro.")
		if not _is_integer_value(queue_limit_value) or int(queue_limit_value) < 1:
			errors.append("spawn_queue_limit debe ser un entero positivo.")
		if overflow_policy not in ["drop_after_timeout", "defer_entire_event"]:
			errors.append("spawn_queue_overflow_policy no es reconocido.")
		if not _is_number_value(defer_timeout_value) or float(defer_timeout_value) < 0.0:
			errors.append("max_event_defer_s debe ser numérico y no negativo.")
		if boss_id.is_empty() or not enemy_defs.has(boss_id):
			errors.append("El encuentro continuo debe referir un jefe existente.")
		var boss_event_count: int = 0
		for phase_index: int in range(raw_waves.size()):
			var phase: Variant = raw_waves[phase_index]
			if not phase is Dictionary:
				continue
			if phase.has("live_enemy_cap"):
				var chapter_cap: Variant = phase.get("live_enemy_cap")
				if not _is_integer_value(chapter_cap) or int(chapter_cap) < 1:
					errors.append("El capítulo %d declara live_enemy_cap inválido." % (phase_index + 1))
			for raw_event: Variant in phase.get("events", []):
				if not raw_event is Dictionary:
					continue
				var event_kinds: Variant = raw_event.get("enemies", [])
				if overflow_policy == "defer_entire_event" and event_kinds is Array and _is_integer_value(queue_limit_value) and event_kinds.size() > int(queue_limit_value):
					errors.append("El evento %s excede spawn_queue_limit y no podría entrar entero." % str(raw_event.get("id", "")))
				if event_kinds is Array and boss_id in event_kinds:
					boss_event_count += 1
					if phase_index != raw_waves.size() - 1:
						errors.append("El jefe debe aparecer en el último capítulo.")
		if boss_event_count != 1:
			errors.append("El calendario debe incluir al jefe exactamente una vez.")
	var scenario_ids: Array[String] = []
	var scenarios: Variant = wave_defs.get("diagnostic_scenarios", [])
	if not scenarios is Array:
		errors.append("Los escenarios diagnósticos deben ser una lista.")
	else:
		for scenario: Variant in scenarios:
			if not scenario is Dictionary:
				errors.append("Escenario diagnóstico inválido.")
				continue
			var scenario_id: String = str(scenario.get("id", ""))
			var wave_index: int = int(scenario.get("wave_index", -1))
			if scenario_id.is_empty() or scenario_id in scenario_ids or wave_index < 0 or wave_index >= raw_waves.size() or not _is_integer_value(scenario.get("seed")):
				errors.append("Escenario diagnóstico con identificador, fase o semilla inválidos.")
			scenario_ids.append(scenario_id)
	return errors

func _configuration_error(message: String) -> void:
	content_valid = false
	content_errors.append(message)
	push_error(message)

func _configure_roster(config: Dictionary) -> bool:
	deployment_mode = str(config.get("deployment_mode", config.get("mode", "legacy_static")))
	if deployment_mode not in ["legacy_static", "assigned_posts"]:
		_configuration_error("Modo de despliegue inválido: %s." % deployment_mode)
		return false
	runtime_profile_id = str(config.get("runtime_profile_id", runtime_profile_defs.get("default_profile_id", "legacy-reference")))
	var profiles_by_id: Dictionary = {}
	for profile: Dictionary in runtime_profile_defs.get("profiles", []): profiles_by_id[str(profile.get("profile_id", ""))] = profile
	if not profiles_by_id.has(runtime_profile_id):
		_configuration_error("No existe el perfil de runtime %s." % runtime_profile_id)
		return false
	var runtime_profile: Dictionary = profiles_by_id[runtime_profile_id]
	var laboratory_fixture: bool = bool(config.get("laboratory_fixture", false))
	if bool(runtime_profile.get("fixture_only", false)) and not laboratory_fixture:
		_configuration_error("El perfil %s solo admite fixtures de laboratorio." % runtime_profile_id)
		return false
	roster_instances.clear()
	var raw_roster: Variant = config.get("roster", null)
	var raw_team: Variant = config.get("team", ["archer", "mage"])
	var raw_sectors: Variant = config.get("defender_sectors", [])
	if raw_roster is Array:
		for raw_entry: Variant in raw_roster:
			if not raw_entry is Dictionary:
				_configuration_error("La lista roster contiene una entrada inválida.")
				return false
			var entry: Dictionary = raw_entry.duplicate(true)
			var definition_id: String = str(entry.get("definition_id", ""))
			var instance_id: String = str(entry.get("roster_instance_id", ""))
			var post_id: String = str(entry.get("post_id", ""))
			if not unit_defs.has(definition_id) or definition_id == "addons" or instance_id.is_empty():
				_configuration_error("El roster contiene una definición o roster_instance_id inválido.")
				return false
			if deployment_mode == "assigned_posts" and not formation_defs.get("post_lookup", {}).has(post_id):
				_configuration_error("El guardián %s refiere un post_id inexistente." % instance_id)
				return false
			if not entry.has("post_id"):
				var fallback_sector: int = int(entry.get("sector", raw_sectors[roster_instances.size()] if raw_sectors is Array and roster_instances.size() < raw_sectors.size() else roster_instances.size() * 2))
				post_id = DEFAULT_GUARDIAN_POSTS[posmod(fallback_sector, DEFAULT_GUARDIAN_POSTS.size())]
				entry["post_id"] = post_id
			if not entry.has("signature_ability_id"):
				entry["signature_ability_id"] = str(unit_defs[definition_id].get("signature_ability_id", ""))
			if _ability_by_id(definition_id, str(entry["signature_ability_id"])).is_empty():
				_configuration_error("El guardián %s refiere una firma ajena o inexistente." % instance_id)
				return false
			entry["definition_id"] = definition_id
			entry["roster_instance_id"] = instance_id
			entry["post_id"] = post_id
			entry["combat_entity_id"] = roster_instances.size() + 1
			roster_instances.append(entry)
	else:
		if not raw_team is Array:
			_configuration_error("El roster legacy debe ser una lista.")
			return false
		var max_team_size: int = raw_team.size() if deployment_mode == "assigned_posts" else 2
		for entry_index: int in range(mini(raw_team.size(), max_team_size)):
			var definition_id: String = str(raw_team[entry_index])
			if not unit_defs.has(definition_id) or definition_id == "addons": continue
			var assigned_sector: int = int(raw_sectors[entry_index]) if raw_sectors is Array and entry_index < raw_sectors.size() else entry_index * 2
			var post_id: String = DEFAULT_GUARDIAN_POSTS[posmod(assigned_sector, DEFAULT_GUARDIAN_POSTS.size())]
			roster_instances.append({"roster_instance_id": "legacy:%s" % definition_id, "definition_id": definition_id, "post_id": post_id, "signature_ability_id": str(unit_defs[definition_id].get("signature_ability_id", "")), "combat_entity_id": roster_instances.size() + 1})
		if roster_instances.is_empty():
			for definition_id: String in ["archer", "mage"]:
				roster_instances.append({"roster_instance_id": "legacy:%s" % definition_id, "definition_id": definition_id, "post_id": DEFAULT_GUARDIAN_POSTS[roster_instances.size()], "signature_ability_id": str(unit_defs[definition_id].get("signature_ability_id", "")), "combat_entity_id": roster_instances.size() + 1})
	if deployment_mode == "assigned_posts":
		var post_counts: Dictionary = {}
		for entry: Dictionary in roster_instances:
			var post_id: String = str(entry.get("post_id", ""))
			post_counts[post_id] = int(post_counts.get(post_id, 0)) + 1
			var post: Dictionary = formation_defs.get("post_lookup", {}).get(post_id, {})
			var subposts: Variant = post.get("subposts", [])
			if not subposts is Array or int(post_counts[post_id]) > subposts.size():
				_configuration_error("El puesto %s no tiene subpuestos suficientes para el roster." % post_id)
				return false
	var seen_instances: Dictionary = {}
	var seen_definitions: Dictionary = {}
	for entry: Dictionary in roster_instances:
		var instance_id: String = str(entry["roster_instance_id"])
		var definition_id: String = str(entry["definition_id"])
		if seen_instances.has(instance_id):
			_configuration_error("roster_instance_id duplicado: %s." % instance_id)
			return false
		seen_instances[instance_id] = true
		if seen_definitions.has(definition_id) and not laboratory_fixture:
			_configuration_error("No se permiten copias de una definición fuera de un fixture de laboratorio.")
			return false
		seen_definitions[definition_id] = true
	var capacity_value: Variant = config.get("guardian_capacity", roster_instances.size())
	if not _is_integer_value(capacity_value) or int(capacity_value) <= 0:
		_configuration_error("guardian_capacity debe ser un entero positivo.")
		return false
	guardian_capacity = int(capacity_value)
	var eligible_value: Variant = config.get("eligible_guardian_count", roster_instances.size())
	if not _is_integer_value(eligible_value) or int(eligible_value) < roster_instances.size():
		_configuration_error("eligible_guardian_count no puede ser menor que el roster desplegado.")
		return false
	if roster_instances.size() > guardian_capacity:
		_configuration_error("El roster desplegado supera guardian_capacity.")
		return false
	if guardian_capacity > _formation_subpost_count():
		_configuration_error("guardian_capacity supera la cantidad de subpuestos seguros.")
		return false
	if guardian_capacity > int(runtime_profile.get("max_deployed_guardians", 0)):
		_configuration_error("guardian_capacity supera el límite declarado por el perfil de runtime.")
		return false
	if guardian_capacity > int(eligible_value):
		_configuration_error("guardian_capacity supera la cantidad de guardianes elegibles.")
		return false
	if laboratory_fixture and not bool(runtime_profile.get("fixture_only", false)) and roster_instances.size() > 2:
		_configuration_error("Las copias sintéticas requieren un perfil explícito de fixture.")
		return false
	return true

func setup(config: Dictionary) -> void:
	_defense_damage_sources.clear()
	_last_tree_hit.clear()
	run_progression_enabled = false
	progression = null
	combat_profile_id = str(config.get("combat_profile_id", "")).strip_edges()
	combat_profile_data = _load_json(tree_control_profile_path(combat_profile_id)) if is_tree_control_profile_id(combat_profile_id) else {}
	item_loadouts.clear()
	item_definitions.clear()
	affinity_modifiers.clear()
	affinity_effects.clear()
	dominion_pierce_hits = 0
	dominion_root_applications = 0
	dominion_barrier_grants = 0
	item_effects_by_instance.clear()
	affinity_barrier_cooldown_remaining = 0.0
	enemy_defs = _load_json("res://data/enemies.json")
	unit_defs = _load_json("res://data/units.json")
	equipment_defs = _load_json("res://data/equipment.json")
	wave_defs = _load_json("res://data/waves.json")
	_localize_content_defs()
	var scenario_file: String = str(config.get("scenario_file", ""))
	if not scenario_file.is_empty():
		wave_defs = _load_json(scenario_file)
	formation_defs = _load_json("res://data/formations.json")
	runtime_profile_defs = _load_json("res://data/runtime_profiles.json")
	legacy_ability_slots = _load_json("res://data/legacy_ability_slots.json")
	_build_formation_lookup()
	manual_tree_control = bool(config.get("manual_tree_control", false))
	continuous_encounter = bool(wave_defs.get("continuous_encounter", false))
	content_errors = _validate_content()
	if is_tree_control_profile_id(combat_profile_id) and not manual_tree_control:
		content_errors.append("El perfil %s requiere apuntado manual del árbol." % combat_profile_id)
	if continuous_encounter and not manual_tree_control:
		content_errors.append("El encuentro continuo 16 requiere apuntado manual del árbol.")
	content_valid = content_errors.is_empty()
	if not content_valid:
		push_error("Contenido de combate inválido: " + "; ".join(content_errors))
		return
	content_version = str(wave_defs.get("content_version", "unknown"))
	run_progression_enabled = bool(wave_defs.get("run_progression", false))
	_balance_init()
	_apply_difficulty(str(config.get("difficulty", "marcha")))
	combat_run_id = str(config.get("run_id", ""))
	encounter_id = str(wave_defs.get("scenario_id", config.get("scenario_id", "campaign")))
	if is_instance_valid(visual) and visual.has_method("set_encounter_terrain"):
		visual.set_encounter_terrain(encounter_id)
	encounter_duration_s = maxf(0.0, float(wave_defs.get("duration_s", 0.0)))
	encounter_boss_id = str(wave_defs.get("boss_id", ""))
	spawn_queue_limit = maxi(0, int(wave_defs.get("spawn_queue_limit", 0)))
	spawn_queue_overflow_policy = str(wave_defs.get("spawn_queue_overflow_policy", "drop_after_timeout"))
	run_max_defer_s = maxf(0.0, float(wave_defs.get("max_event_defer_s", 8.0)))
	var raw_phases: Array = wave_defs.get("waves", []).duplicate(true)
	active_waves = raw_phases
	diagnostic_scenario_id = str(config.get("diagnostic_scenario_id", ""))
	active_scenario_id = str(config.get("scenario_id", wave_defs.get("scenario_id", "campaign")))
	var scenario_seed: int = 42
	if not diagnostic_scenario_id.is_empty():
		var scenario_found: bool = false
		for scenario: Dictionary in wave_defs.get("diagnostic_scenarios", []):
			if str(scenario.get("id", "")) != diagnostic_scenario_id: continue
			var selected_wave: int = int(scenario.get("wave_index", -1))
			if selected_wave >= 0 and selected_wave < raw_phases.size():
				active_waves = [raw_phases[selected_wave].duplicate(true)]
				scenario_seed = int(scenario.get("seed", scenario_seed))
				scenario_found = true
			break
		if not scenario_found:
			content_valid = false
			content_errors.append("No existe el escenario diagnóstico %s." % diagnostic_scenario_id)
			push_error(content_errors[-1])
			return
	defense_mode = "tree" if manual_tree_control or str(config.get("defense_mode", "wall")) == "tree" else "wall"
	mobile_defenders = false if manual_tree_control else bool(config.get("mobile_defenders", false))
	assigned_movement_enabled = false if manual_tree_control else bool(config.get("assigned_movement_enabled", true))
	controlled_guardian_instance_id = ""
	guardian_switches = 0
	manual_aim_world_position = CENTER
	manual_aim_last_direction = Vector2.UP
	manual_aim_valid = false
	manual_firing = false
	manual_basic_attacks = 0
	manual_shots_hit = 0
	manual_shots_missed = 0
	tree_basic_attack_timer = 0.0
	tree_basic_attacks = 0
	tree_basic_shots_hit = 0
	tree_basic_shots_missed = 0
	tree_basic_damage_real = 0.0
	tree_addons = bool(config.get("tree_addons", false)) and not _is_tree_command_profile()
	addon_loadout.clear()
	if not _is_tree_command_profile():
		var addon_definitions: Dictionary = unit_defs.get("addons", {})
		var requested_addons: Variant = config.get("addon_loadout", ["thorn", "thorn"])
		for index: int in range(ADDON_SLOT_COUNT):
			var requested_addon: String = str(requested_addons[index]) if requested_addons is Array and index < requested_addons.size() else "thorn"
			addon_loadout.append(requested_addon if addon_definitions.has(requested_addon) else "empty")
	team.clear()
	if not _configure_roster(config): return
	for entry: Dictionary in roster_instances: team.append(str(entry["definition_id"]))
	if not roster_instances.is_empty():
		controlled_guardian_instance_id = str(roster_instances[0].get("roster_instance_id", ""))
	talents.clear()
	var requested_talents: Dictionary = config.get("talents", config.get("talent_choices", {}))
	for key: String in team:
		var choice: Variant = requested_talents.get(key, 0)
		talents[key] = clampi(int(choice), 0, 1) if str(choice).is_valid_int() else (1 if str(choice) in ["volley", "burst", "repair"] else 0)
	equipment.clear()
	var requested_equipment: Variant = config.get("equipment", {})
	for key: String in team:
		var gear_id: String = str(requested_equipment.get(key, "balanced")) if requested_equipment is Dictionary else "balanced"
		equipment[key] = gear_id if equipment_defs.has(gear_id) else "balanced"
	_configure_item_snapshot(config)
	combat_seed = int(config.get("seed", scenario_seed))
	rng.seed = combat_seed
	enemies.clear()
	effects.clear()
	cooldowns.clear()
	cooldown_max.clear()
	attack_timers.clear()
	defender_sectors.clear()
	mobile_target_ids.clear()
	guardian_guard.clear()
	guardian_retreat_timers.clear()
	guardian_block_ids.clear()
	hero_damage_boost_timers.clear()
	cooldown_bindings.clear()
	guardian_motion.clear()
	basic_attack_counts.clear()
	guardian_basic_damage_real.clear()
	paladin_ward_rebuff_remaining.clear()
	paladin_ward_rebuff_announce_remaining.clear()
	skill_uses.clear()
	ability_use_counts.clear()
	var movement_enabled: bool = deployment_mode == "assigned_posts" and not manual_tree_control
	for slot: int in range(team.size()):
		attack_timers.append(0.2)
		basic_attack_counts.append(0)
		guardian_basic_damage_real.append(0.0)
		paladin_ward_rebuff_remaining.append(0.0)
		paladin_ward_rebuff_announce_remaining.append(0.0)
		var roster_entry: Dictionary = roster_instances[slot]
		var post_id: String = str(roster_entry.get("post_id", DEFAULT_GUARDIAN_POSTS[posmod(slot * 2, 4)]))
		defender_sectors.append(_formation_sector(post_id))
		mobile_target_ids.append(-1)
		hero_damage_boost_timers.append(0.0)
		guardian_guard.append(PALADIN_GUARD_MAX if team[slot] == "sentinel" else 0.0)
		guardian_retreat_timers.append(0.0)
		guardian_block_ids.append([-1, -1])
		guardian_motion.append({"state": "GUARD", "target_id": -1, "target_lock": 0.0, "stalled_elapsed": 0.0, "last_position": Vector2.ZERO, "detour_side": 0, "inaccessible": {}, "distance_travelled": 0.0, "time_outside_post": 0.0, "max_distance_from_post": 0.0, "progress_since_event": 0.0, "target_acquisitions": 0, "retargets": 0, "target_releases": 0, "arrivals": 0, "returns": 0, "stalls": 0, "inaccessible_targets": 0, "last_measure_position": Vector2.ZERO})
		var bound_ability_ids: Array[String] = []
		if deployment_mode == "assigned_posts":
			if run_progression_enabled:
				for raw_skill: Variant in unit_defs[team[slot]].get("skills", []):
					if raw_skill is Dictionary:
						bound_ability_ids.append(str(raw_skill.get("ability_id", "")))
			else:
				bound_ability_ids.append(str(roster_entry.get("signature_ability_id", "")))
		else:
			bound_ability_ids.append_array([_legacy_ability_id(team[slot], 0), _legacy_ability_id(team[slot], 1)])
		for ability_id: String in bound_ability_ids:
			var skill: Dictionary = _ability_by_id(team[slot], ability_id)
			if skill.is_empty():
				_configuration_error("No se pudo resolver %s para %s." % [ability_id, team[slot]])
				return
			cooldowns.append(0.0)
			cooldown_max.append(float(skill.get("cooldown", 0.0)))
			skill_uses.append(0)
			var binding_index: int = cooldown_bindings.size()
			cooldown_bindings.append({"guardian_slot": slot, "roster_instance_id": str(roster_entry["roster_instance_id"]), "ability_id": ability_id, "skill_ordinal": unit_defs[team[slot]]["skills"].find(skill)})
			ability_use_counts["%s|%s" % [str(roster_entry["roster_instance_id"]), ability_id]] = 0
	defender_positions.clear()
	for slot: int in range(team.size()):
		defender_positions.append(_formation_position(str(roster_instances[slot].get("post_id", "")), _post_subindex_for_slot(slot)) if movement_enabled else _home_position(slot))
		guardian_motion[slot]["last_position"] = defender_positions[slot]
		guardian_motion[slot]["last_measure_position"] = defender_positions[slot]
	addon_rng.seed = combat_seed + ADDON_RNG_SEED_OFFSET
	addon_timers.clear()
	addon_haste_timers.clear()
	addon_splash_shots.clear()
	addon_attack_counts.clear()
	for index: int in range(ADDON_SLOT_COUNT):
		addon_timers.append(ADDON_INITIAL_DELAYS[index] if index < ADDON_INITIAL_DELAYS.size() else 0.0)
		addon_haste_timers.append(0.0)
		addon_splash_shots.append(0)
		addon_attack_counts.append(0)
	addon_shots = 0
	addon_damage_real = 0.0
	for index: int in range(4):
		ring_max[index] = 180.0 if defense_mode == "tree" else float(wave_defs.get("sector_health", 180))
		rings[index] = ring_max[index] if defense_mode == "wall" else 0.0
		shields[index] = 0.0
		damage_by_sector[index] = 0.0
	core_max = maxf(1.0, float(_combat_effect_value_for_squad("tree", "max_hp", float(wave_defs.get("core_health", 600.0 if defense_mode == "tree" else 240.0)))) * clampf(float(tree_progress_modifiers.get("core_health_multiplier", 1.0)), 1.0, 2.0))
	core = core_max
	phase_duration = maxf(1.0, float(wave_defs.get("phase_duration", 40)))
	var first_chapter: Dictionary = active_waves[0] if not active_waves.is_empty() else {}
	run_live_enemy_cap = maxi(1, int(first_chapter.get("live_enemy_cap", wave_defs.get("live_enemy_cap", 60))))
	ritual_duration = encounter_duration_s if continuous_encounter else phase_duration * float(active_waves.size())
	encounter_schedule.clear()
	wave_event_totals.clear()
	wave_events_spawned.clear()
	var phases: Array = active_waves
	for phase_index: int in range(phases.size()):
		var phase_events: Array = phases[phase_index].get("events", [])
		wave_event_totals.append(phase_events.size())
		wave_events_spawned.append(0)
		for event: Dictionary in phase_events:
			var scheduled: Dictionary = event.duplicate(true)
			scheduled["at"] = phase_index * phase_duration + float(event["at"]) if continuous_encounter or not run_progression_enabled else float(event["at"])
			scheduled["wave_id"] = phase_index + 1
			encounter_schedule.append(scheduled)
	if run_progression_enabled:
		encounter_schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a.get("wave_id", 0)) != int(b.get("wave_id", 0)):
				return int(a.get("wave_id", 0)) < int(b.get("wave_id", 0))
			return float(a.get("at", 0.0)) < float(b.get("at", 0.0)))
	else:
		encounter_schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	encounter_cursor = 0
	interrupts_confirmed = 0
	perfect_blocks = 0
	combo_hits = 0
	tree_cooldown = 0.0
	tree_shots = 0
	tree_damage_real = 0.0
	tree_emergency_charges = 1
	tree_emergency_uses = 0
	tree_emergency_cooldown = 0.0
	completed_waves = 0
	completed_wave_ids.clear()
	run_wave_index = 1
	run_wave_elapsed = 0.0
	run_wave_cleared = false
	run_spawn_queue.clear()
	run_spawn_queue_peak = 0
	run_truce_remaining = 0.0
	run_spawn_cooldown = 0.0
	run_deferred_events.clear()
	run_deferred_total = 0
	run_discarded_total = 0
	run_spawn_suppressed_total = 0
	run_max_deferred_s = 0.0
	boss_spawned = false
	boss_defeated = false
	boss_kills = 0
	completed_encounter_rewards.clear()
	encounter_warnings.clear()
	run_barrier_hp = 0.0
	run_barrier_remaining = 0.0
	pending_loot.clear()
	loot_applied = 0
	loot_skipped = 0
	running = false
	paused = false
	finished = false
	elapsed = 0.0
	wave = 0
	spawned = 0
	phase_spawned = 0
	kills = 0
	sector = 0
	spawn_timer = 3.0
	abilities_used = 0
	skill_kills = 0
	impact_timer = 0.0
	wave_banner_timer = 0.0
	awaiting_choice = false
	accumulator = 0.0
	next_enemy_id = 1
	damage_prevented = 0.0
	healing_real = 0.0
	healing_effective = 0.0
	enemy_healing_effective = 0.0
	damage_useful = 0.0
	core_damage = 0.0
	for index: int in range(skill_uses.size()): skill_uses[index] = 0
	blessings.clear()
	combat_events.clear()
	ability_use_counts.clear()
	for binding: Dictionary in cooldown_bindings:
		ability_use_counts["%s|%s" % [str(binding["roster_instance_id"]), str(binding["ability_id"])]] = 0
	simulation_tick = 0
	combat_loadout = {"team": team.duplicate(), "defender_sectors": defender_sectors.duplicate(), "deployment_mode": deployment_mode, "assigned_movement_enabled": assigned_movement_enabled, "runtime_profile_id": runtime_profile_id, "combat_profile_id": combat_profile_id, "guardian_capacity": guardian_capacity, "roster": roster_instances.duplicate(true), "talents": talents.duplicate(true), "equipment": equipment.duplicate(true), "item_loadouts": item_loadouts.duplicate(true), "item_definitions": item_definitions.duplicate(true), "affinity_modifiers": affinity_modifiers.duplicate(true), "defense_mode": defense_mode, "manual_tree_control": manual_tree_control, "tree_addons": tree_addons, "addon_loadout": addon_loadout.duplicate()}
	progression = null
	if run_progression_enabled:
		progression = RunProgression.new()
		var progression_roster: Array = []
		for entry: Dictionary in roster_instances:
			progression_roster.append({"roster_instance_id": str(entry.get("roster_instance_id", "")), "definition_id": str(entry.get("definition_id", ""))})
		var progression_addons: Array = []
		if tree_addons:
			for addon_slot: int in range(addon_loadout.size()):
				var addon_id: String = addon_loadout[addon_slot]
				if addon_id in ["thorn", "frost"]:
					progression_addons.append({"addon_instance_id": _progression_addon_id(addon_slot), "addon_id": addon_id})
		if not progression.configure(progression_roster, progression_addons, combat_seed):
			_configuration_error("No se pudo iniciar progresión de partida: %s" % str(progression.last_error))
			progression = null
			return
		_sync_progression_combat_context()
	skill_target_cache.clear()
	skill_target_locks.clear()
	for skill_index: int in range(cooldowns.size()):
		skill_target_cache.append({})
		skill_target_locks.append(0.0)
	_refresh_skill_targets(0.0, true)
	_emit_status()

func start_battle() -> void:
	if finished or running or not content_valid: return
	running = true
	wave = 1
	wave_banner_timer = 2.5
	_record_event("battle_started", {"scenario_id": _scenario_name(), "runtime_version": RUNTIME_VERSION, "experiment_id": _experiment_id()})
	feedback.emit("wave", CENTER, 1.0, Color("e7b76d"))
	_emit_status()

func _record_event(event_type: String, details: Dictionary = {}) -> void:
	var event: Dictionary = {"time_s": snappedf(elapsed, 0.001), "tick": simulation_tick, "type": event_type}
	event.merge(details, true)
	combat_events.append(event)


func _director_summary() -> Dictionary:
	return {
		"live_enemy_cap": run_live_enemy_cap,
		"spawn_queue_limit": spawn_queue_limit,
		"spawn_queue_overflow_policy": spawn_queue_overflow_policy,
		"spawn_queue_current": run_spawn_queue.size(),
		"spawn_queue_peak": run_spawn_queue_peak,
		"deferred_events": run_deferred_total,
		"discarded_events": run_discarded_total,
		"suppressed_enemies": run_spawn_suppressed_total,
		"max_deferred_s": snappedf(run_max_deferred_s, 0.1),
		"peak_alive": peak_alive,
		"empty_seconds": snappedf(empty_seconds, 0.1),
		"starvation_seconds": snappedf(starvation_seconds, 0.1),
		"longest_empty_streak_s": snappedf(longest_empty_streak_s, 0.1),
		"first_tree_damage_s": snappedf(first_tree_damage_s, 0.1),
		"elite_variants_spawned": elite_variants_spawned,
		"elite_variant_kills": elite_variant_kills,
		"role_deferred_total": role_deferred_total
	}

func _scenario_name() -> String:
	return diagnostic_scenario_id if not diagnostic_scenario_id.is_empty() else active_scenario_id

func _completed_chapter_ids() -> Array[String]:
	var ids: Array[String] = []
	for chapter_number: int in completed_wave_ids:
		var chapter_index: int = chapter_number - 1
		var chapter: Dictionary = active_waves[chapter_index] if chapter_index >= 0 and chapter_index < active_waves.size() else {}
		ids.append(str(chapter.get("chapter_id", "chapter_%02d" % chapter_number)))
	return ids

func _experiment_id() -> String:
	if is_tree_control_profile_id(combat_profile_id): return combat_profile_id
	if manual_tree_control: return "manual_tree_control"
	return "assigned_posts" if deployment_mode == "assigned_posts" else "legacy_static"

func _is_tree_command_profile() -> bool:
	return is_tree_control_profile_id(combat_profile_id)

func _guardian_auto_attacks_enabled() -> bool:
	var guardian_basics: Variant = combat_profile_data.get("guardian_basics", {})
	if not guardian_basics is Dictionary: return true
	return bool(guardian_basics.get("auto_attacks", true))

func _tree_basic_definition() -> Dictionary:
	var value: Variant = combat_profile_data.get("tree_basic_attack", {})
	return value if value is Dictionary else {}

func _tree_basic_origin() -> Vector2:
	var definition: Dictionary = _tree_basic_definition()
	return CENTER + _vector_from_data(definition.get("origin_offset", [0.0, -36.0]), Vector2(0.0, -36.0))

func _tree_targeting_definition() -> Dictionary:
	var value: Variant = combat_profile_data.get("targeting", {})
	return value if value is Dictionary else {}

func get_combat_record(result: Dictionary = {}) -> Dictionary:
	var outcome: String = str(result.get("outcome", "victory" if bool(result.get("won", false)) else "defeat"))
	var record: Dictionary = {
		"schema_version": 2 if deployment_mode == "assigned_posts" else COMBAT_LOG_SCHEMA_VERSION,
		"run_id": combat_run_id,
		"seed": combat_seed,
		"scenario_id": _scenario_name(),
		"content_version": content_version,
		"loadout": combat_loadout.duplicate(true),
		"events": combat_events.duplicate(true),
		"summary": {
			"outcome": outcome,
			"won": bool(result.get("won", false)),
			"kills": kills,
			"spawned": spawned,
			"elapsed_s": snappedf(elapsed, 0.001),
			"useful_damage": snappedf(damage_useful, 0.001),
			"effective_healing": snappedf(healing_effective, 0.001),
			"enemy_healing_effective": snappedf(enemy_healing_effective, 0.001),
			"damage_prevented": snappedf(damage_prevented, 0.001),
			"interruptions": interrupts_confirmed,
			"perfect_blocks": perfect_blocks,
			"abilities_used": abilities_used,
			"tree_emergency_uses": tree_emergency_uses,
			"manual_basic_attacks": manual_basic_attacks,
			"manual_shots_hit": manual_shots_hit,
			"manual_shots_missed": manual_shots_missed,
			"tree_basic_attacks": tree_basic_attacks,
			"tree_basic_shots_hit": tree_basic_shots_hit,
			"tree_basic_shots_missed": tree_basic_shots_missed,
			"tree_basic_damage_real": snappedf(tree_basic_damage_real, 0.001),
			"encounter_id": encounter_id,
			"boss_spawned": boss_spawned,
			"boss_defeated": boss_defeated,
			"boss_kills": boss_kills,
			"chapter_rewards": completed_encounter_rewards.duplicate(),
			"affinity_counts": affinity_modifiers.get("counts", {}).duplicate(true) if affinity_modifiers.get("counts", {}) is Dictionary else {},
			"affinity_tiers": affinity_modifiers.get("tiers", {}).duplicate(true) if affinity_modifiers.get("tiers", {}) is Dictionary else {},
			"dominion_pierce_hits": dominion_pierce_hits,
			"dominion_root_applications": dominion_root_applications,
			"dominion_barrier_grants": dominion_barrier_grants,
			"loot_consumed": loot_applied + loot_skipped,
			"loot_skipped": loot_skipped,
			"core_remaining": snappedf(core, 0.001)
		}
	}
	if run_progression_enabled and progression != null:
		_sync_progression_combat_context()
		var progression_state: Dictionary = progression.get_state()
		record["progression_state"] = progression_state
		record["summary"]["run_level"] = int(progression_state.get("run_level", 1))
		record["summary"]["xp_total"] = int(progression_state.get("xp_total", 0))
		record["summary"]["upgrade_ranks"] = progression_state.get("upgrade_ranks", {})
	record["runtime_version"] = RUNTIME_VERSION
	record["experiment_id"] = _experiment_id()
	if deployment_mode == "assigned_posts": record["guardian_metrics"] = _guardian_metrics_snapshot()
	if _is_tree_command_profile(): record["guardian_basic_metrics"] = _guardian_basic_metrics_snapshot()
	record["director"] = _director_summary()
	return record

func _guardian_basic_metrics_snapshot() -> Array[Dictionary]:
	var metrics: Array[Dictionary] = []
	for slot: int in range(roster_instances.size()):
		metrics.append({"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "definition_id": team[slot], "attacks": basic_attack_counts[slot] if slot < basic_attack_counts.size() else 0, "useful_damage": snappedf(guardian_basic_damage_real[slot], 0.001) if slot < guardian_basic_damage_real.size() else 0.0})
	return metrics

func _guardian_metrics_snapshot() -> Array[Dictionary]:
	var metrics: Array[Dictionary] = []
	for slot: int in range(roster_instances.size()):
		var motion: Dictionary = guardian_motion[slot] if slot < guardian_motion.size() else {}
		metrics.append({"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "combat_entity_id": int(roster_instances[slot].get("combat_entity_id", slot + 1)), "definition_id": str(roster_instances[slot].get("definition_id", "")), "post_id": str(roster_instances[slot].get("post_id", "")), "distance_travelled": snappedf(float(motion.get("distance_travelled", 0.0)), 0.01), "time_outside_post_s": snappedf(float(motion.get("time_outside_post", 0.0)), 0.01), "max_distance_from_post": snappedf(float(motion.get("max_distance_from_post", 0.0)), 0.01), "target_acquisitions": int(motion.get("target_acquisitions", 0)), "retargets": int(motion.get("retargets", 0)), "target_releases": int(motion.get("target_releases", 0)), "arrivals": int(motion.get("arrivals", 0)), "returns": int(motion.get("returns", 0)), "stalls": int(motion.get("stalls", 0)), "inaccessible_targets": int(motion.get("inaccessible_targets", 0))})
	return metrics

func abort_battle() -> Dictionary:
	if finished: return get_combat_record({"outcome": "abandoned", "won": false})
	for enemy: Dictionary in enemies:
		_resolve_enemy_threat(enemy, "abandoned")
	running = false
	paused = false
	finished = true
	_clear_paladin_ward_rebuff_state()
	_record_event("result", {"outcome": "abandoned", "won": false})
	_emit_status()
	return get_combat_record({"outcome": "abandoned", "won": false})

func set_paused(value: bool) -> void:
	paused = value
	if value:
		manual_firing = false
	_emit_status()

func set_time_scale(value: float) -> void:
	time_scale = clampf(value, 0.25, 4.0)

func select_sector(value: int) -> void:
	sector = clampi(value, 0, 3)
	_emit_status()

func set_controlled_guardian(instance_id: String) -> bool:
	return set_selected_guardian(instance_id)

func set_selected_guardian(instance_id: String) -> bool:
	if instance_id.is_empty(): return false
	var found: bool = false
	for entry: Dictionary in roster_instances:
		if str(entry.get("roster_instance_id", "")) == instance_id:
			found = true
			break
	if not found: return false
	if controlled_guardian_instance_id == instance_id: return true
	controlled_guardian_instance_id = instance_id
	guardian_switches += 1
	_record_event("guardian_selected" if _is_tree_command_profile() else "manual_guardian_selected", {"roster_instance_id": instance_id})
	if is_instance_valid(visual) and visual is CanvasItem: visual.queue_redraw()
	_emit_status()
	return true

func set_manual_aim(world_position: Vector2, firing: bool) -> void:
	if not manual_tree_control:
		return
	if not is_finite(world_position.x) or not is_finite(world_position.y):
		return
	var selected_slot: int = _controlled_guardian_slot()
	var direction_origin: Vector2 = _tree_basic_origin() if _is_tree_command_profile() else (_manual_attack_origin(selected_slot) if selected_slot >= 0 else CENTER)
	var new_direction: Vector2 = direction_origin.direction_to(world_position)
	if not new_direction.is_zero_approx():
		manual_aim_last_direction = new_direction
	manual_aim_world_position = world_position
	manual_aim_valid = true
	manual_firing = firing and running and not paused and not awaiting_choice and not finished
	if is_instance_valid(visual) and visual is CanvasItem: visual.queue_redraw()

func _controlled_guardian_slot() -> int:
	for slot: int in range(roster_instances.size()):
		if str(roster_instances[slot].get("roster_instance_id", "")) == controlled_guardian_instance_id:
			return slot
	return -1

func tree_attack_at(_world_position: Vector2) -> bool:
	# Compatibility shim for the old arena click. Emergency attacks now use the dedicated UI action.
	return cast_tree_emergency()

func cast_tree_emergency() -> bool:
	if not running or paused or awaiting_choice or finished or defense_mode != "tree": return false
	if tree_emergency_charges <= 0 or tree_emergency_uses >= TREE_EMERGENCY_MAX_USES or tree_emergency_cooldown > 0.0: return false
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) > 0.0 and CENTER.distance_to(_enemy_position(enemy)) <= TREE_EMERGENCY_RADIUS:
			targets.append(enemy)
	if targets.is_empty(): return false
	var actual_damage: float = 0.0
	var tint: Color = Color("b9dba7")
	for enemy: Dictionary in targets:
		var hp_before: float = float(enemy["hp"])
		_deal_damage(enemy, TREE_EMERGENCY_DAMAGE, tint)
		actual_damage += hp_before - float(enemy["hp"])
		if float(enemy["hp"]) > 0.0:
			enemy["distance"] = minf(370.0, float(enemy["distance"]) + TREE_EMERGENCY_PUSH)
			_interrupt(enemy, TREE_EMERGENCY_STUN, "tree_emergency")
	_remove_dead()
	tree_damage_real += actual_damage
	tree_emergency_charges -= 1
	tree_emergency_uses += 1
	_record_event("emergency", {"uses": tree_emergency_uses, "targets": targets.size(), "useful_damage": snappedf(actual_damage, 0.001)})
	tree_emergency_cooldown = TREE_EMERGENCY_COOLDOWN
	tree_cooldown = tree_emergency_cooldown
	tree_shots += 1
	feedback.emit("skill", CENTER, TREE_EMERGENCY_RADIUS, tint)
	_emit_status()
	return true

func get_addon_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	positions.append(CENTER + Vector2(0.0, -ADDON_RADIUS))
	positions.append(CENTER + Vector2(0.0, ADDON_RADIUS))
	return positions

func _update_tree_addons(dt: float) -> void:
	if not tree_addons: return
	for index: int in range(addon_timers.size()):
		var definition: Dictionary = _addon_definition(index)
		var haste_multiplier: float = 1.2 if addon_haste_timers[index] > 0.0 else 1.0
		addon_haste_timers[index] = maxf(0.0, addon_haste_timers[index] - dt)
		if definition.is_empty() or str(definition.get("id", "")) == "empty": continue
		addon_timers[index] = maxf(0.0, addon_timers[index] - dt * haste_multiplier)
		if addon_timers[index] <= 0.0 and _auto_addon_attack(index): addon_timers[index] = float(definition.get("interval", 1.8))

func _addon_definition(index: int) -> Dictionary:
	if index < 0 or index >= addon_loadout.size(): return {}
	var definitions: Dictionary = unit_defs.get("addons", {})
	var addon_id: String = addon_loadout[index]
	if addon_id == "empty": return {}
	var definition: Dictionary = definitions.get(addon_id, {})
	if definition.is_empty(): return {}
	var resolved: Dictionary = definition.duplicate()
	resolved["id"] = addon_id
	return resolved

func _progression_addon_id(index: int) -> String:
	if index < 0 or index >= addon_loadout.size(): return ""
	return "addon:%d:%s" % [index, addon_loadout[index]]

func _progression_modifiers(instance_id: String) -> Dictionary:
	if not run_progression_enabled or progression == null: return {}
	return progression.get_modifiers(instance_id)

func _configure_item_snapshot(config: Dictionary) -> void:
	var raw_loadouts: Variant = config.get("item_loadouts", {})
	var raw_definitions: Variant = config.get("item_definitions", {})
	var raw_affinities: Variant = config.get("affinity_modifiers", {})
	var raw_gems: Variant = config.get("gem_loadouts", {})
	var raw_tree_progress: Variant = config.get("tree_progress_modifiers", {})
	tree_progress_modifiers = raw_tree_progress.duplicate(true) if raw_tree_progress is Dictionary else {}
	item_loadouts = raw_loadouts.duplicate(true) if raw_loadouts is Dictionary else {}
	item_definitions = raw_definitions.duplicate(true) if raw_definitions is Dictionary else {}
	affinity_modifiers = raw_affinities.duplicate(true) if raw_affinities is Dictionary else {}
	var raw_affinity_effects: Variant = affinity_modifiers.get("effects", [])
	if raw_affinity_effects is Array:
		for raw_entry: Variant in raw_affinity_effects:
			if not raw_entry is Dictionary: continue
			var wrapped: Dictionary = raw_entry
			var raw_effect: Variant = wrapped.get("effect", wrapped)
			if not raw_effect is Dictionary or raw_effect.is_empty(): continue
			var effect: Dictionary = raw_effect.duplicate(true)
			if wrapped.has("family_id"): effect["family_id"] = str(wrapped.get("family_id", ""))
			if wrapped.has("threshold"): effect["threshold"] = int(wrapped.get("threshold", 0))
			if wrapped.has("hero_id"): effect["hero_id"] = str(wrapped.get("hero_id", ""))
			affinity_effects.append(effect)
	for roster_entry: Dictionary in roster_instances:
		var instance_id: String = str(roster_entry.get("roster_instance_id", ""))
		var effects_for_guardian: Array[Dictionary] = []
		var raw_loadout: Variant = item_loadouts.get(instance_id, {})
		if raw_loadout is Dictionary:
			for slot_name: String in ["weapon", "bond"]:
				var raw_piece: Variant = raw_loadout.get(slot_name, {})
				if not raw_piece is Dictionary: continue
				var piece: Dictionary = raw_piece
				var raw_instance: Variant = piece.get("instance", {})
				var instance: Dictionary = raw_instance if raw_instance is Dictionary else {}
				var raw_definition: Variant = piece.get("definition", {})
				var definition: Dictionary = raw_definition if raw_definition is Dictionary else {}
				if definition.is_empty():
					var definition_id: String = str(instance.get("definition_id", ""))
					var catalog_definition: Variant = item_definitions.get(definition_id, {})
					if catalog_definition is Dictionary: definition = catalog_definition
				if definition.is_empty(): continue
				_append_item_effects(effects_for_guardian, definition.get("effect", definition.get("effects", [])), slot_name, str(definition.get("id", instance.get("definition_id", ""))))
				var raw_affixes: Variant = instance.get("affixes", [])
				if raw_affixes is Array:
					for affix: Variant in raw_affixes:
						if affix is Dictionary:
							_append_item_effects(effects_for_guardian, affix.get("effect", {}), slot_name, str(affix.get("id", "affix")))
		if raw_gems is Dictionary:
			var gem: Variant = raw_gems.get(str(roster_entry.get("definition_id", "")), {})
			if gem is Dictionary:
				_append_item_effects(effects_for_guardian, gem.get("effect", {}), "gem", str(gem.get("instance", {}).get("definition_id", "")))
		item_effects_by_instance[instance_id] = effects_for_guardian

func _append_item_effects(target: Array[Dictionary], raw_effects: Variant, item_slot: String, definition_id: String) -> void:
	if raw_effects is Array:
		for raw_effect: Variant in raw_effects:
			if not raw_effect is Dictionary: continue
			var effect: Dictionary = raw_effect.duplicate(true)
			effect["source_kind"] = "item"
			effect["item_slot"] = item_slot
			effect["definition_id"] = definition_id
			target.append(effect)
	elif raw_effects is Dictionary and not raw_effects.is_empty():
		if raw_effects.has("effects") and raw_effects["effects"] is Array:
			_append_item_effects(target, raw_effects["effects"], item_slot, definition_id)
		else:
			var effect: Dictionary = raw_effects.duplicate(true)
			effect["source_kind"] = "item"
			effect["item_slot"] = item_slot
			effect["definition_id"] = definition_id
			target.append(effect)

func _combat_effects_for_slot(slot: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if slot >= 0 and slot < roster_instances.size():
		var instance_id: String = str(roster_instances[slot].get("roster_instance_id", ""))
		var raw_item_effects: Variant = item_effects_by_instance.get(instance_id, [])
		if raw_item_effects is Array:
			for effect: Variant in raw_item_effects:
				if effect is Dictionary: result.append(effect.duplicate(true))
	for effect: Dictionary in affinity_effects:
		result.append(effect.duplicate(true))
	return result

func _equipment_effects_status() -> Dictionary:
	var result: Dictionary = {}
	for slot: int in range(roster_instances.size()):
		var instance_id: String = str(roster_instances[slot].get("roster_instance_id", ""))
		var effects: Variant = item_effects_by_instance.get(instance_id, [])
		result[instance_id] = {"hero_id": team[slot], "effects": effects.duplicate(true) if effects is Array else []}
	return result

func _resolve_effect_value(effects: Array[Dictionary], target: String, stat: String, default_value: Variant, ability_id: String = "", hero_id: String = "") -> Variant:
	var resolved: Variant = default_value
	for effect: Dictionary in effects:
		if str(effect.get("target", "")) != target or str(effect.get("stat", "")) != stat: continue
		if target == "skill" and not str(effect.get("ability_id", "")).is_empty() and str(effect.get("ability_id", "")) != ability_id: continue
		if not str(effect.get("hero_id", "")).is_empty() and str(effect.get("hero_id", "")) != hero_id: continue
		var value: Variant = effect.get("value", null)
		match str(effect.get("operation", "set")):
			"add":
				if _is_number_value(resolved) and _is_number_value(value): resolved = float(resolved) + float(value)
			"multiply":
				if _is_number_value(resolved) and _is_number_value(value): resolved = float(resolved) * float(value)
			"enable": resolved = bool(value)
			"set": resolved = value.duplicate(true) if value is Dictionary or value is Array else value
	return resolved

func _combat_effect_value(slot: int, target: String, stat: String, default_value: Variant, ability_id: String = "") -> Variant:
	var hero_id: String = team[slot] if slot >= 0 and slot < team.size() else ""
	return _resolve_effect_value(_combat_effects_for_slot(slot), target, stat, default_value, ability_id, hero_id)

func _combat_effect_value_for_squad(target: String, stat: String, default_value: Variant) -> Variant:
	var effects: Array[Dictionary] = []
	for roster_entry: Dictionary in roster_instances:
		var instance_id: String = str(roster_entry.get("roster_instance_id", ""))
		var raw_item_effects: Variant = item_effects_by_instance.get(instance_id, [])
		if raw_item_effects is Array:
			for effect: Variant in raw_item_effects:
				if effect is Dictionary: effects.append(effect.duplicate(true))
	for effect: Dictionary in affinity_effects: effects.append(effect.duplicate(true))
	return _resolve_effect_value(effects, target, stat, default_value)

func _ability_effect_value(slot: int, ability_id: String, stat: String, default_value: Variant) -> Variant:
	return _combat_effect_value(slot, "skill", stat, default_value, ability_id)

func _crit_enabled() -> bool:
	return balance_db != null and bool(balance_db.crit_enabled())


func _crit_chance_cap() -> float:
	if balance_db == null:
		return 0.25
	var bounds: Array[float] = balance_db.crit_chance_bounds()
	return clampf(bounds[1] if bounds.size() == 2 else 0.25, 0.0, 1.0)


func _crit_multiplier() -> float:
	if balance_db == null:
		return 1.75
	return maxf(1.0, float(balance_db.crit_multiplier()))


func _basic_crit_chance() -> float:
	if not _crit_enabled() or not run_progression_enabled or progression == null:
		return 0.0
	var modifiers: Dictionary = progression.get_modifiers("squad")
	return clampf(float(modifiers.get("crit_chance", 0.0)), 0.0, _crit_chance_cap())


func _roll_basic_crit(chance: float) -> bool:
	if chance <= 0.0:
		return false
	crit_rolls += 1
	return rng.randf() < chance


func _crit_damage(damage: float, critical: bool) -> float:
	if not critical:
		return damage
	var multiplied: float = damage * _crit_multiplier()
	crit_hits += 1
	crit_damage_real += maxf(0.0, multiplied - damage)
	return multiplied


func _crit_status() -> Dictionary:
	return {
		"enabled": _crit_enabled(),
		"chance": _basic_crit_chance(),
		"multiplier": _crit_multiplier(),
		"rolls": crit_rolls,
		"crits": crit_hits,
		"extra_damage": crit_damage_real
	}


func _basic_damage(slot: int) -> float:
	if slot < 0 or slot >= team.size(): return 0.0
	var base_damage: float = float(unit_defs.get(team[slot], {}).get("damage", 0.0))
	var damage: float = float(_combat_effect_value(slot, "basic", "damage", base_damage))
	if _is_tree_command_profile():
		var guardian_basics: Dictionary = combat_profile_data.get("guardian_basics", {})
		damage *= maxf(0.01, float(guardian_basics.get("damage_multiplier", 1.0)))
	return maxf(0.0, damage)

func _basic_attack_range(slot: int) -> float:
	if slot < 0 or slot >= team.size(): return 1.0
	var base_range: float = float(unit_defs.get(team[slot], {}).get("range", 180.0))
	return maxf(1.0, float(_combat_effect_value(slot, "basic", "range", base_range)))

func _basic_melee_half_angle(slot: int, base_angle: float = MANUAL_MELEE_HALF_ANGLE) -> float:
	return minf(PI * 0.48, base_angle + atan2(_basic_splash_radius(slot), _basic_attack_range(slot)))

func _paladin_ward_rebuff_effect(slot: int) -> Dictionary:
	if not run_progression_enabled or slot < 0 or slot >= team.size() or team[slot] != "sentinel": return {}
	var effect: Variant = _progression_modifiers_for_slot(slot).get("sentinel_ward_rebuff", {})
	return effect if effect is Dictionary else {}

func _update_paladin_ward_rebuff_timers(dt: float) -> void:
	for slot: int in range(paladin_ward_rebuff_remaining.size()):
		paladin_ward_rebuff_remaining[slot] = maxf(0.0, paladin_ward_rebuff_remaining[slot] - dt)
		paladin_ward_rebuff_announce_remaining[slot] = maxf(0.0, paladin_ward_rebuff_announce_remaining[slot] - dt)
		if paladin_ward_rebuff_remaining[slot] <= 0.0:
			paladin_ward_rebuff_announce_remaining[slot] = 0.0

func _clear_paladin_ward_rebuff_state() -> void:
	for slot: int in range(paladin_ward_rebuff_remaining.size()):
		paladin_ward_rebuff_remaining[slot] = 0.0
		paladin_ward_rebuff_announce_remaining[slot] = 0.0

func _arm_paladin_ward_rebuff(slot: int) -> void:
	var effect: Dictionary = _paladin_ward_rebuff_effect(slot)
	if effect.is_empty() or slot >= paladin_ward_rebuff_remaining.size(): return
	if paladin_ward_rebuff_remaining[slot] > 0.0: return # No second charge or timer refresh.
	var duration: float = maxf(0.1, float(effect.get("charge_duration_s", 4.0)))
	paladin_ward_rebuff_remaining[slot] = duration
	paladin_ward_rebuff_announce_remaining[slot] = minf(duration, maxf(0.1, float(effect.get("announce_duration_s", 0.9))))
	var roster_id: String = str(roster_instances[slot].get("roster_instance_id", ""))
	_record_event("paladin_ward_rebuff_armed", {"roster_instance_id": roster_id, "duration_s": duration})

func _consume_paladin_ward_rebuff(slot: int) -> Dictionary:
	if slot < 0 or slot >= paladin_ward_rebuff_remaining.size() or paladin_ward_rebuff_remaining[slot] <= 0.0: return {}
	var effect: Dictionary = _paladin_ward_rebuff_effect(slot)
	if effect.is_empty():
		paladin_ward_rebuff_remaining[slot] = 0.0
		paladin_ward_rebuff_announce_remaining[slot] = 0.0
		return {}
	paladin_ward_rebuff_remaining[slot] = 0.0
	paladin_ward_rebuff_announce_remaining[slot] = 0.0
	var roster_id: String = str(roster_instances[slot].get("roster_instance_id", ""))
	_record_event("paladin_ward_rebuff_consumed", {"roster_instance_id": roster_id})
	return effect.duplicate(true)

func _basic_splash_radius(slot: int) -> float:
	if slot < 0 or slot >= team.size(): return 0.0
	var base_splash: float = float(unit_defs.get(team[slot], {}).get("splash", 0.0))
	base_splash = maxf(0.0, float(_combat_effect_value(slot, "basic", "splash_radius", base_splash)))
	if run_progression_enabled and team[slot] == "mage":
		base_splash *= float(_progression_modifiers_for_slot(slot).get("splash_radius_multiplier", 1.0))
	return base_splash

func _progression_modifiers_for_slot(slot: int) -> Dictionary:
	if slot < 0 or slot >= roster_instances.size(): return {}
	return _progression_modifiers(str(roster_instances[slot].get("roster_instance_id", "")))

func _progression_modifiers_for_addon(slot: int) -> Dictionary:
	return _progression_modifiers(_progression_addon_id(slot))

func _paladin_guard_max(slot: int) -> float:
	if slot < 0 or slot >= team.size() or team[slot] != "sentinel": return 0.0
	var modifiers: Dictionary = _progression_modifiers_for_slot(slot)
	return PALADIN_GUARD_MAX * float(modifiers.get("guard_multiplier", 1.0))

func _effective_cooldown_max(index: int) -> float:
	if index < 0 or index >= cooldown_max.size(): return 0.0
	var base_max: float = cooldown_max[index] * clampf(float(tree_progress_modifiers.get("ability_cooldown_multiplier", 1.0)), 0.5, 1.0)
	if not run_progression_enabled: return base_max
	var binding: Dictionary = _binding_for_cooldown_index(index)
	var slot: int = int(binding.get("guardian_slot", -1))
	var skill: Dictionary = _ability_by_id(team[slot], str(binding.get("ability_id", ""))) if slot >= 0 and slot < team.size() else {}
	if str(skill.get("kind", "")) != "ward": return base_max
	var modifiers: Dictionary = _progression_modifiers_for_slot(slot)
	var multiplier: float = clampf(float(modifiers.get("ward_cooldown_multiplier", 1.0)), 0.65, 1.0)
	return base_max * multiplier

func _basic_attack_interval(slot: int) -> float:
	if slot < 0 or slot >= team.size(): return 0.3
	var base_interval: float = float(unit_defs[team[slot]]["interval"])
	var interval: float = float(_combat_effect_value(slot, "basic", "interval_s", base_interval)) * _equipment_modifier(slot, "interval_multiplier")
	if run_progression_enabled:
		var team_modifiers: Dictionary = _progression_modifiers("squad")
		interval *= float(team_modifiers.get("basic_interval_multiplier", 1.0))
	if _is_tree_command_profile():
		var guardian_basics: Dictionary = combat_profile_data.get("guardian_basics", {})
		interval *= maxf(0.01, float(guardian_basics.get("interval_multiplier", 1.0)))
	return maxf(0.3, interval)

func _auto_addon_attack(index: int) -> bool:
	var positions: Array[Vector2] = get_addon_positions()
	var definition: Dictionary = _addon_definition(index)
	if index < 0 or index >= positions.size() or definition.is_empty(): return false
	var pod_position: Vector2 = positions[index]
	var forward: Vector2 = pod_position - CENTER
	var candidates: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var enemy_position: Vector2 = _enemy_position(enemy)
		if forward.dot(enemy_position - CENTER) < 0.0: continue
		if pod_position.distance_to(enemy_position) > float(definition.get("range", ADDON_RANGE)): continue
		candidates.append(enemy)
	if candidates.is_empty(): return false
	var target: Dictionary = candidates[addon_rng.randi_range(0, candidates.size() - 1)]
	var target_position: Vector2 = _enemy_position(target)
	var duration: float = maxf(0.12, pod_position.distance_to(target_position) / 650.0)
	var tint: Color = Color("b9dba7")
	var splash: float = ADDON_SPARK_SPLASH_RADIUS if addon_splash_shots[index] > 0 else 0.0
	var modifiers: Dictionary = _progression_modifiers_for_addon(index)
	var shot_damage: float = float(definition.get("damage", 0.0))
	var shot_interval: int = int(modifiers.get("every_n_shots", 0))
	addon_attack_counts[index] += 1
	if shot_interval > 0 and addon_attack_counts[index] % shot_interval == 0:
		shot_damage *= 1.0 + float(modifiers.get("every_third_shot_bonus_damage_ratio", 0.0))
		_record_event("run_addon_bonus_shot", {"addon_id": str(definition.get("id", "")), "addon_slot": index, "enemy_id": int(target.get("id", -1)), "bonus_ratio": float(modifiers.get("every_third_shot_bonus_damage_ratio", 0.0))})
	var slow_duration: float = float(definition.get("slow_duration", 0.0)) + float(modifiers.get("slow_duration_bonus_s", 0.0))
	effects.append({"from": pod_position, "to": target_position, "life": duration, "duration": duration, "kind": "magic", "color": tint, "splash": splash, "target_id": int(target["id"]), "damage": shot_damage, "origin": "addon", "addon_id": str(definition.get("id", "")), "slow_duration": slow_duration, "slow_factor": float(definition.get("slow_factor", 1.0))})
	if addon_splash_shots[index] > 0: addon_splash_shots[index] -= 1
	addon_shots += 1
	feedback.emit("magic", pod_position, float(index), tint)
	return true

func _unhandled_input(_event: InputEvent) -> void:
	pass # Powers select their own targets; arena clicks are not commands.

func _process(delta: float) -> void:
	if not running or paused or awaiting_choice: return
	accumulator += minf(delta, 0.25) * time_scale
	while accumulator >= 1.0 / 60.0 and running:
		step(1.0 / 60.0)
		accumulator -= 1.0 / 60.0

func step(dt: float) -> void:
	if not running or paused or finished or awaiting_choice: return
	simulation_tick += 1
	elapsed += dt
	if run_progression_enabled:
		run_wave_elapsed += dt
		run_barrier_remaining = maxf(0.0, run_barrier_remaining - dt)
		if run_barrier_remaining <= 0.0: run_barrier_hp = 0.0
	run_truce_remaining = maxf(0.0, run_truce_remaining - dt)
	run_spawn_cooldown = maxf(0.0, run_spawn_cooldown - dt)
	affinity_barrier_cooldown_remaining = maxf(0.0, affinity_barrier_cooldown_remaining - dt)
	wave_banner_timer = maxf(0.0, wave_banner_timer - dt)
	for index: int in range(4): shields[index] = maxf(0.0, shields[index] - dt)
	for index: int in range(cooldowns.size()): cooldowns[index] = maxf(0.0, cooldowns[index] - dt)
	tree_emergency_cooldown = maxf(0.0, tree_emergency_cooldown - dt)
	tree_cooldown = tree_emergency_cooldown
	for index: int in range(hero_damage_boost_timers.size()):
		hero_damage_boost_timers[index] = maxf(0.0, hero_damage_boost_timers[index] - dt)
	_update_paladin_ward_rebuff_timers(dt)
	_advance_waves(dt)
	_update_guardian_timers(dt)
	_update_mobile_defenders(dt)
	_measure_assigned_guardian_progress(dt)
	_update_guardian_blocks()
	_update_tree_addons(dt)
	_update_basic_attacks(dt)
	_update_effects(dt)
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) > 0.0: _update_enemy(enemy, dt)
	_remove_dead()
	_record_director_telemetry(dt)
	_refresh_skill_targets(dt)
	_update_completed_waves()
	_sync_progression_pause()
	if core <= 0.0: _finish(false)
	elif continuous_encounter:
		if boss_defeated and not awaiting_choice:
			_finish(true)
	elif run_progression_enabled:
		_resolve_run_intermission()
	elif encounter_cursor >= encounter_schedule.size() and enemies.is_empty(): _finish(true)
	if not running or finished: return
	status_timer -= dt
	if status_timer <= 0.0:
		status_timer = 0.1
		_emit_status()

func _advance_waves(_dt: float) -> void:
	if run_progression_enabled:
		if continuous_encounter:
			_advance_continuous_encounter()
		else:
			_advance_run_waves()
		return
	var phases: Array = active_waves
	if phases.is_empty(): return
	var phase: int = mini(phases.size(), int(elapsed / phase_duration) + 1)
	if phase != wave:
		wave = phase
		phase_spawned = 0
		wave_banner_timer = 2.5
		feedback.emit("wave", CENTER, float(wave), Color("e7b76d"))
	while encounter_cursor < encounter_schedule.size() and elapsed >= float(encounter_schedule[encounter_cursor]["at"]):
		var event: Dictionary = encounter_schedule[encounter_cursor]
		var kinds: Array = event["enemies"]
		var event_wave: int = int(event.get("wave_id", wave))
		for member: int in range(kinds.size()):
			_spawn_enemy(false, str(kinds[member]), int(event["sector"]), event_wave)
			# Wider packs may need multiple area skills; angular spacing contracts near the tree.
			enemies[-1]["angle"] = int(event["sector"]) * PI / 2.0 - PI / 2.0 + (member - (kinds.size() - 1) * 0.5) * 0.075
			spawned += 1
		phase_spawned += 1
		if event_wave > 0 and event_wave <= wave_events_spawned.size(): wave_events_spawned[event_wave - 1] += 1
		encounter_cursor += 1
	spawn_timer = maxf(0.0, float(encounter_schedule[encounter_cursor]["at"]) - elapsed) if encounter_cursor < encounter_schedule.size() else 0.0

func _advance_run_waves() -> void:
	if run_wave_cleared or run_wave_index > active_waves.size(): return
	wave = run_wave_index
	while encounter_cursor < encounter_schedule.size():
		var event: Dictionary = encounter_schedule[encounter_cursor]
		var event_wave: int = int(event.get("wave_id", 0))
		if event_wave < run_wave_index:
			encounter_cursor += 1
			continue
		if event_wave > run_wave_index or run_wave_elapsed < float(event.get("at", 0.0)):
			break
		var kinds: Array = event.get("enemies", [])
		for member: int in range(kinds.size()):
			run_spawn_queue.append({"kind": str(kinds[member]), "sector": int(event.get("sector", 0)), "wave_id": event_wave, "role": str(event.get("role", "")), "elite_variant": false, "angle_offset": (member - (kinds.size() - 1) * 0.5) * 0.075})
		phase_spawned += 1
		if event_wave > 0 and event_wave <= wave_events_spawned.size(): wave_events_spawned[event_wave - 1] += 1
		encounter_cursor += 1
	_drain_run_spawn_queue()
	if encounter_cursor < encounter_schedule.size() and int(encounter_schedule[encounter_cursor].get("wave_id", 0)) == run_wave_index:
		spawn_timer = maxf(0.0, float(encounter_schedule[encounter_cursor].get("at", run_wave_elapsed)) - run_wave_elapsed)
	else:
		spawn_timer = 0.0


func _apply_chapter_live_enemy_cap(chapter_index: int) -> void:
	if chapter_index < 1 or chapter_index > active_waves.size():
		return
	var chapter: Dictionary = active_waves[chapter_index - 1]
	var requested_cap: int = maxi(1, int(chapter.get("live_enemy_cap", wave_defs.get("live_enemy_cap", 60))))
	var balance_cap: int = _chapter_live_cap(chapter_index) if balance_available else -1
	if balance_cap > 0:
		requested_cap = balance_cap
	if requested_cap == run_live_enemy_cap:
		return
	var previous_cap: int = run_live_enemy_cap
	run_live_enemy_cap = requested_cap
	_record_event("director_live_cap_changed", {"chapter": chapter_index, "chapter_id": str(chapter.get("chapter_id", "")), "previous_cap": previous_cap, "live_enemy_cap": run_live_enemy_cap})


func _advance_continuous_encounter() -> void:
	if not run_progression_enabled or active_waves.is_empty():
		return
	var target_chapter: int = clampi(int(floor(run_wave_elapsed / phase_duration)) + 1, 1, active_waves.size())
	while run_wave_index < target_chapter:
		_complete_continuous_chapter(run_wave_index)
		run_wave_index += 1
		wave = run_wave_index
		phase_spawned = 0
		wave_banner_timer = 1.8
		_apply_chapter_live_enemy_cap(run_wave_index)
		feedback.emit("wave", CENTER, float(wave), Color("b5d28f"))
		_record_event("run_chapter_started", {"chapter": run_wave_index, "chapter_id": str(active_waves[run_wave_index - 1].get("chapter_id", ""))})
		_refresh_skill_targets(0.0, true)
	while encounter_cursor < encounter_schedule.size():
		var event: Dictionary = encounter_schedule[encounter_cursor]
		var event_time: float = float(event.get("at", 0.0))
		var warning_s: float = maxf(0.0, float(event.get("warning_s", 0.0)))
		var event_id: String = str(event.get("id", ""))
		if warning_s > 0.0 and not encounter_warnings.has(event_id) and run_wave_elapsed >= event_time - warning_s:
			_emit_encounter_warning(event, event_time)
		if run_wave_elapsed + 0.0001 < event_time:
			break
		var role: String = str(event.get("role", "swarm"))
		if role == "truce":
			var truce_duration: float = maxf(1.0, float(event.get("duration_s", 4.0)))
			run_truce_remaining = maxf(run_truce_remaining, truce_duration)
			_record_event("director_truce", {"event_id": event_id, "duration_s": truce_duration, "chapter": run_wave_index})
			feedback.emit("truce", CENTER, truce_duration, Color("cfe0b5"))
			encounter_cursor += 1
			continue
		var kinds: Array = event.get("enemies", [])
		var boss_member: bool = encounter_boss_id in kinds
		var available: int = spawn_queue_limit - run_spawn_queue.size()
		var must_defer_entire_event: bool = kinds.size() > available and (not boss_member or spawn_queue_overflow_policy == "defer_entire_event")
		if must_defer_entire_event:
			# No se parte un evento para llenar huecos: se difiere entero y se conserva su composición.
			var first_deferred: float = float(run_deferred_events.get(event_id, run_wave_elapsed))
			run_deferred_events[event_id] = first_deferred
			var deferred_s: float = maxf(0.0, run_wave_elapsed - first_deferred)
			var may_discard: bool = spawn_queue_overflow_policy != "defer_entire_event" and deferred_s > run_max_defer_s
			if may_discard:
				run_discarded_total += 1
				_record_event("director_discarded", {"event_id": event_id, "role": role, "deferred_s": snappedf(deferred_s, 0.1), "chapter": run_wave_index, "policy": spawn_queue_overflow_policy})
				encounter_cursor += 1
				run_deferred_events.erase(event_id)
				continue
			if not bool(event.get("_deferred_logged", false)):
				event["_deferred_logged"] = true
				run_deferred_total += 1
				_record_event("director_deferred", {"event_id": event_id, "role": role, "queued": run_spawn_queue.size(), "limit": spawn_queue_limit, "chapter": run_wave_index, "policy": spawn_queue_overflow_policy})
			break
		var deferred_s: float = maxf(0.0, run_wave_elapsed - float(run_deferred_events.get(event_id, run_wave_elapsed))) if run_deferred_events.has(event_id) else 0.0
		run_max_deferred_s = maxf(run_max_deferred_s, deferred_s)
		run_deferred_events.erase(event_id)
		_record_event("director_event", {"event_id": event_id, "role": role, "pressure": int(event.get("pressure", 1)), "priority": str(event.get("priority", "")), "response_s": float(event.get("response_s", 0.0)), "chapter": run_wave_index, "at_s": snappedf(run_wave_elapsed, 0.1), "deferred_s": snappedf(deferred_s, 0.1), "enemies": kinds.duplicate()})
		var elite_member: int = -1
		if not boss_member:
			elite_member = _pick_elite_variant_member(run_wave_index, kinds, event_id)
		for member: int in range(kinds.size()):
			var enemy_kind: String = str(kinds[member])
			var queued: Dictionary = {"kind": enemy_kind, "sector": int(event.get("sector", 0)), "wave_id": int(event.get("wave_id", run_wave_index)), "event_id": event_id, "role": role, "elite_variant": member == elite_member, "angle_offset": (member - (kinds.size() - 1) * 0.5) * 0.075, "pacing_seq": member}
			if spawn_queue_overflow_policy != "defer_entire_event" and run_spawn_queue.size() >= spawn_queue_limit and enemy_kind == encounter_boss_id:
				for queue_index: int in range(run_spawn_queue.size() - 1, -1, -1):
					if str(run_spawn_queue[queue_index].get("kind", "")) == encounter_boss_id:
						break
					var displaced: Dictionary = run_spawn_queue[queue_index]
					run_spawn_queue.remove_at(queue_index)
					run_spawn_suppressed_total += 1
					_record_event("spawn_suppressed", {"event_id": str(displaced.get("event_id", "")), "kind": str(displaced.get("kind", "")), "reason": "boss_priority"})
					break
			if run_spawn_queue.size() < spawn_queue_limit:
				run_spawn_queue.append(queued)
				run_spawn_queue_peak = maxi(run_spawn_queue_peak, run_spawn_queue.size())
			else:
				run_spawn_suppressed_total += 1
				_record_event("spawn_suppressed", {"event_id": event_id, "kind": enemy_kind, "reason": "queue_limit"})
		phase_spawned += 1
		if int(event.get("wave_id", 0)) > 0 and int(event.get("wave_id", 0)) <= wave_events_spawned.size():
			wave_events_spawned[int(event.get("wave_id", 0)) - 1] += 1
		encounter_cursor += 1
	_drain_run_spawn_queue()
	if encounter_cursor < encounter_schedule.size():
		spawn_timer = maxf(0.0, float(encounter_schedule[encounter_cursor].get("at", run_wave_elapsed)) - run_wave_elapsed)
	else:
		spawn_timer = 0.0


func _emit_encounter_warning(event: Dictionary, event_time: float) -> void:
	var event_id: String = str(event.get("id", ""))
	if event_id.is_empty() or encounter_warnings.has(event_id):
		return
	encounter_warnings[event_id] = true
	var kinds: Array = event.get("enemies", [])
	var warning_kind: String = "encounter_warning"
	var tint: Color = Color("e4c07d")
	if encounter_boss_id in kinds:
		warning_kind = "boss_warning"
		tint = Color("d7b5ef")
	elif "elite" in kinds:
		warning_kind = "elite_warning"
		tint = Color("efbd79")
	elif "shaman" in kinds or "brute" in kinds:
		warning_kind = "threat_warning"
		tint = Color("e7a26f")
	var side: int = clampi(int(event.get("sector", 0)), 0, 3)
	var position: Vector2 = CENTER + Vector2.from_angle(side * PI / 2.0 - PI / 2.0) * 285.0
	feedback.emit(warning_kind, position, maxf(0.0, event_time - run_wave_elapsed), tint)
	_record_event("encounter_warning", {"event_id": event_id, "enemy_kinds": kinds.duplicate(), "role": str(event.get("role", "swarm")), "priority": str(event.get("priority", "")), "at_s": event_time, "warning_s": float(event.get("warning_s", 0.0))})


func _complete_continuous_chapter(chapter_index: int) -> void:
	if chapter_index < 1 or chapter_index > active_waves.size() or chapter_index in completed_wave_ids:
		return
	var chapter: Dictionary = active_waves[chapter_index - 1]
	var chapter_id: String = str(chapter.get("chapter_id", "chapter_%02d" % chapter_index))
	completed_wave_ids.append(chapter_index)
	completed_wave_ids.sort()
	completed_waves = completed_wave_ids.size()
	_record_event("run_chapter_completed", {"chapter": chapter_index, "chapter_id": chapter_id, "elapsed_s": snappedf(run_wave_elapsed, 0.001)})
	var loot_kind: String = str(chapter.get("loot_kind", ""))
	if not loot_kind.is_empty():
		_apply_temporary_chapter_loot(chapter_index, chapter_id, loot_kind)
	if bool(chapter.get("choice_reward", false)) and progression != null:
		var reward_id: String = "chapter:%s:%s" % [encounter_id, chapter_id]
		if progression.request_encounter_reward(reward_id, "chapter", chapter_index):
			completed_encounter_rewards.append(reward_id)
			_record_event("chapter_reward_queued", {"encounter_id": reward_id, "chapter": chapter_index})


func _apply_temporary_chapter_loot(chapter_index: int, chapter_id: String, loot_kind: String) -> void:
	var drop_id: int = 1000 + chapter_index
	for drop: Dictionary in pending_loot:
		if int(drop.get("id", -1)) == drop_id:
			return
	var label: String = "Brote de vigor" if loot_kind == "ward" else "Chispa de savia"
	var description: String = "Potencia durante unos segundos al guardián asignado." if loot_kind == "ward" else "Acelera los poderes o refuerza el siguiente ataque del guardián."
	pending_loot.append({"id": drop_id, "kind": loot_kind, "name": label, "description": description, "encounter_id": "chapter:%s:%s" % [encounter_id, chapter_id]})
	var preferred_slot: int = _controlled_guardian_slot()
	if loot_kind == "ward" and preferred_slot >= 0 and team[preferred_slot] == "sentinel":
		for slot: int in range(team.size()):
			if team[slot] != "sentinel":
				preferred_slot = slot
				break
	if preferred_slot < 0 and not team.is_empty():
		preferred_slot = 0
	if preferred_slot >= 0 and apply_battle_loot(drop_id, "hero", preferred_slot):
		feedback.emit("loot", _slot_position(preferred_slot), float(chapter_index), Color("dce7a8"))
		return
	if not apply_battle_loot(drop_id, "skip", -1):
		pending_loot.erase(pending_loot.back())

func _drain_run_spawn_queue() -> void:
	if run_truce_remaining > 0.0:
		return
	var spawned_now: int = 0
	var attempts: int = run_spawn_queue.size()
	while not run_spawn_queue.is_empty() and enemies.size() < run_live_enemy_cap and spawned_now < 2 and run_spawn_cooldown <= 0.0 and attempts > 0:
		attempts -= 1
		var entry: Dictionary = run_spawn_queue.pop_front()
		var role: String = str(entry.get("role", ""))
		var entry_wave: int = int(entry.get("wave_id", run_wave_index))
		if run_progression_enabled and continuous_encounter and role in BalanceDBScript.ROLE_KEYS:
			var role_cap: int = _chapter_role_cap(entry_wave, role)
			var role_alive: int = _alive_role_count(role)
			if role_alive >= role_cap:
				run_spawn_queue.append(entry)
				if not bool(entry.get("role_deferred", false)):
					entry["role_deferred"] = true
					role_deferred_total += 1
					var deferred_event_id: String = str(entry.get("event_id", ""))
					if not _role_deferred_events.has(deferred_event_id):
						_role_deferred_events[deferred_event_id] = true
						_record_event("director_role_deferred", {"event_id": deferred_event_id, "role": role, "cap": role_cap, "alive": role_alive, "chapter": entry_wave})
				continue
		_spawn_enemy(false, str(entry.get("kind", "sprout")), int(entry.get("sector", 0)), entry_wave, str(entry.get("event_id", "")), bool(entry.get("elite_variant", false)), role)
		enemies[-1]["angle"] = int(entry.get("sector", 0)) * PI / 2.0 - PI / 2.0 + float(entry.get("angle_offset", 0.0))
		var pacing_seq: int = int(entry.get("pacing_seq", 0))
		if pacing_seq > 0:
			# Llegada escalonada: la unidad espera más lejos del claro y camina hasta el
			# borde de ataque; conserva hp/daño/velocidad y reparte la presión en el tiempo.
			var pacing_delay: float = minf(PACING_STAGGER_MAX_S, float(pacing_seq) * PACING_STAGGER_INTERVAL_S)
			var pacing_speed: float = maxf(1.0, float(enemies[-1].get("speed", 1.0)))
			enemies[-1]["distance"] = minf(PACING_MAX_SPAWN_DISTANCE, PACING_BASE_SPAWN_DISTANCE + pacing_delay * pacing_speed)
		spawned += 1
		spawned_now += 1
		run_spawn_cooldown = run_spawn_interval


func _update_completed_waves() -> void:
	if run_progression_enabled:
		if continuous_encounter:
			_update_completed_continuous_encounter()
		else:
			_update_completed_run_wave()
		return
	for index: int in range(wave_event_totals.size()):
		var wave_id: int = index + 1
		if wave_id in completed_wave_ids or wave_event_totals[index] <= 0 or wave_events_spawned[index] < wave_event_totals[index]: continue
		var living_for_wave: bool = false
		for enemy: Dictionary in enemies:
			if int(enemy.get("wave_id", -1)) == wave_id and float(enemy["hp"]) > 0.0:
				living_for_wave = true
				break
		if living_for_wave: continue
		completed_wave_ids.append(wave_id)
		completed_wave_ids.sort()
		completed_waves = completed_wave_ids.size()
		if diagnostic_scenario_id.is_empty() and wave_id == 2 and tree_emergency_uses < TREE_EMERGENCY_MAX_USES:
			tree_emergency_charges = mini(TREE_EMERGENCY_MAX_CHARGES, tree_emergency_charges + 1)
		if diagnostic_scenario_id.is_empty() and wave_id <= 2: _grant_wave_loot(wave_id)


func _update_completed_continuous_encounter() -> void:
	if continuous_encounter and boss_defeated:
		_complete_continuous_chapter(active_waves.size())

func _update_completed_run_wave() -> void:
	if run_wave_cleared or run_wave_index < 1 or run_wave_index > active_waves.size(): return
	if run_wave_elapsed < phase_duration: return
	if not run_spawn_queue.is_empty(): return
	if encounter_cursor < encounter_schedule.size() and int(encounter_schedule[encounter_cursor].get("wave_id", 0)) == run_wave_index: return
	for enemy: Dictionary in enemies:
		if int(enemy.get("wave_id", -1)) == run_wave_index and float(enemy.get("hp", 0.0)) > 0.0:
			return
	run_wave_cleared = true
	if run_wave_index not in completed_wave_ids:
		completed_wave_ids.append(run_wave_index)
		completed_wave_ids.sort()
		completed_waves = completed_wave_ids.size()
		_record_event("run_wave_cleared", {"wave": run_wave_index, "elapsed_s": snappedf(run_wave_elapsed, 0.001)})
		if diagnostic_scenario_id.is_empty() and run_wave_index == 2 and tree_emergency_uses < TREE_EMERGENCY_MAX_USES:
			tree_emergency_charges = mini(TREE_EMERGENCY_MAX_CHARGES, tree_emergency_charges + 1)
		if run_wave_index < active_waves.size() and progression != null:
			progression.request_wave_reward(run_wave_index)
	_sync_progression_pause()
	_resolve_run_intermission()

func _resolve_run_intermission() -> void:
	if not run_progression_enabled or finished: return
	if core <= 0.0:
		_finish(false)
		return
	if not run_wave_cleared or awaiting_choice: return
	if run_wave_index >= active_waves.size():
		_finish(true)
		return
	run_wave_index += 1
	wave = run_wave_index
	run_wave_elapsed = 0.0
	run_wave_cleared = false
	phase_spawned = 0
	wave_banner_timer = 2.5
	feedback.emit("wave", CENTER, float(wave), Color("e7b76d"))
	_record_event("run_wave_started", {"wave": wave})
	_refresh_skill_targets(0.0, true)
	_emit_status()

func _sync_progression_pause() -> void:
	var was_awaiting_choice: bool = awaiting_choice
	if not run_progression_enabled or progression == null:
		awaiting_choice = false
		return
	_sync_progression_combat_context()
	var progression_state: Dictionary = progression.get_state()
	var pending: Variant = progression_state.get("pending_choices", [])
	awaiting_choice = pending is Array and not pending.is_empty()
	if manual_tree_control and awaiting_choice:
		manual_firing = false
	if awaiting_choice and not was_awaiting_choice:
		_emit_status()

func _sync_progression_combat_context() -> void:
	if not run_progression_enabled or progression == null:
		return
	progression.set_combat_context({"core": core, "core_max": core_max, "barrier_hp": run_barrier_hp, "barrier_remaining": run_barrier_remaining})

func _grant_wave_loot(wave_id: int) -> void:
	for drop: Dictionary in pending_loot:
		if int(drop.get("id", -1)) == wave_id: return
	var loot_kind: String = "ward" if wave_id == 1 else "spark"
	var label: String = "Bendición de guardia" if loot_kind == "ward" else "Chispa del árbol"
	var description: String = "Potencia temporalmente a un héroe o brote." if loot_kind == "ward" else "Reduce enfriamientos o da área a tres disparos de un brote."
	pending_loot.append({"id": wave_id, "kind": loot_kind, "name": label, "description": description})

func apply_battle_loot(drop_id: int, target_kind: String, target_slot: int) -> bool:
	if not running or finished: return false
	var drop_index: int = -1
	for index: int in range(pending_loot.size()):
		if int(pending_loot[index].get("id", -1)) == drop_id:
			drop_index = index
			break
	if drop_index < 0: return false
	var drop: Dictionary = pending_loot[drop_index]
	var loot_kind: String = str(drop.get("kind", ""))
	if target_kind == "skip":
		pending_loot.remove_at(drop_index)
		loot_skipped += 1
		_record_event("loot_skipped", {"drop_id": drop_id, "encounter_id": str(drop.get("encounter_id", "")), "loot_kind": loot_kind})
		_emit_status()
		return true
	var applied: bool = false
	if target_kind == "hero":
		if target_slot < 0 or target_slot >= team.size(): return false
		if loot_kind == "ward":
			if team[target_slot] == "sentinel":
				var guard_maximum: float = _paladin_guard_max(target_slot)
				if not _guardian_is_retreating(target_slot) and guardian_guard[target_slot] < guard_maximum:
					var restored: float = minf(40.0, guard_maximum - guardian_guard[target_slot])
					guardian_guard[target_slot] += restored
					healing_real += restored
					healing_effective += restored
					feedback.emit("heal", _slot_position(target_slot), restored, Color(str(unit_defs[team[target_slot]]["color"])))
				else:
					hero_damage_boost_timers[target_slot] = maxf(hero_damage_boost_timers[target_slot], 12.0)
					feedback.emit("skill", _slot_position(target_slot), 38.0, Color(str(unit_defs[team[target_slot]]["color"])))
			else:
				hero_damage_boost_timers[target_slot] = maxf(hero_damage_boost_timers[target_slot], 12.0)
				feedback.emit("skill", _slot_position(target_slot), 38.0, Color(str(unit_defs[team[target_slot]]["color"])))
			applied = true
		elif loot_kind == "spark":
			var hero_skill_indices: Array[int] = _cooldown_indices_for_guardian(target_slot)
			var has_cooldown: bool = false
			for skill_index: int in hero_skill_indices:
				if cooldowns[skill_index] > 0.0:
					has_cooldown = true
			if has_cooldown:
				for skill_index: int in hero_skill_indices: cooldowns[skill_index] *= 0.75
			else:
				hero_damage_boost_timers[target_slot] = maxf(hero_damage_boost_timers[target_slot], 6.0)
			feedback.emit("skill", _slot_position(target_slot), 38.0, Color(str(unit_defs[team[target_slot]]["color"])))
			applied = true
	elif target_kind == "addon":
		if not tree_addons or target_slot < 0 or target_slot >= addon_loadout.size() or _addon_definition(target_slot).is_empty(): return false
		if loot_kind == "ward":
			addon_haste_timers[target_slot] = maxf(addon_haste_timers[target_slot], 12.0)
			feedback.emit("skill", get_addon_positions()[target_slot], 34.0, Color("b9dba7"))
			applied = true
		elif loot_kind == "spark":
			addon_splash_shots[target_slot] = ADDON_SPARK_SHOTS
			feedback.emit("skill", get_addon_positions()[target_slot], 34.0, Color("b9dba7"))
			applied = true
	if not applied: return false
	pending_loot.remove_at(drop_index)
	loot_applied += 1
	_record_event("loot_consumed", {"drop_id": drop_id, "encounter_id": str(drop.get("encounter_id", "")), "loot_kind": loot_kind, "target_kind": target_kind, "target_slot": target_slot})
	_emit_status()
	return true

func _get_active_loot_buffs() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	if run_barrier_hp > 0.0 and run_barrier_remaining > 0.0:
		active.append({"kind": "run_barrier", "target_kind": "tree", "amount": run_barrier_hp, "remaining": run_barrier_remaining})
	for slot: int in range(hero_damage_boost_timers.size()):
		if hero_damage_boost_timers[slot] > 0.0:
			active.append({"kind": "ward", "target_kind": "hero", "target_slot": slot, "remaining": hero_damage_boost_timers[slot]})
	for slot: int in range(addon_haste_timers.size()):
		if addon_haste_timers[slot] > 0.0:
			active.append({"kind": "ward", "target_kind": "addon", "target_slot": slot, "remaining": addon_haste_timers[slot]})
		if addon_splash_shots[slot] > 0:
			active.append({"kind": "spark", "target_kind": "addon", "target_slot": slot, "shots_remaining": addon_splash_shots[slot]})
	return active

func _tree_emergency_has_targets() -> bool:
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) > 0.0 and CENTER.distance_to(_enemy_position(enemy)) <= TREE_EMERGENCY_RADIUS: return true
	return false

func _tree_emergency_is_ready() -> bool:
	return running and not paused and not awaiting_choice and not finished and defense_mode == "tree" and tree_emergency_charges > 0 and tree_emergency_uses < TREE_EMERGENCY_MAX_USES and tree_emergency_cooldown <= 0.0 and _tree_emergency_has_targets()

func choose_blessing(_choice: String) -> bool: return false
func reduce_cooldown(_index: int) -> bool: return false

func _spawn_enemy(brute: bool, chosen_kind: String = "", entry: int = -1, wave_id: int = -1, encounter_event_id: String = "", elite_variant: bool = false, role: String = "") -> void:
	var kind: String = chosen_kind if enemy_defs.has(chosen_kind) else ("brute" if brute else "sprout")
	var definition: Dictionary = enemy_defs[kind]
	var entry_sector: int = entry if entry >= 0 and entry < 4 else rng.randi_range(0, 3)
	var chapter_number: int = wave_id
	var scales_applied: bool = run_progression_enabled and continuous_encounter and chapter_number >= 1 and chapter_number <= active_waves.size() and kind != encounter_boss_id
	var max_hp: float = float(definition["health"])
	var damage_value: float = float(definition["damage"])
	var speed_value: float = float(definition["speed"])
	var radius_value: float = float(definition["radius"])
	if scales_applied:
		max_hp *= _chapter_scale_value(chapter_number, "hp_mult", 1.0) * difficulty_hp_mult
		damage_value *= _chapter_scale_value(chapter_number, "damage_mult", 1.0) * difficulty_damage_mult
		speed_value *= _chapter_scale_value(chapter_number, "speed_mult", 1.0)
	var xp_mult: float = 1.0
	if elite_variant:
		var elite_rules: Dictionary = _elite_variant_rules(chapter_number)
		max_hp *= float(elite_rules.get("hp_mult", 2.2))
		damage_value *= float(elite_rules.get("damage_mult", 1.2))
		speed_value *= float(elite_rules.get("speed_mult", 0.92))
		radius_value *= float(elite_rules.get("radius_mult", 1.18))
		xp_mult = float(elite_rules.get("xp_mult", 2.0))
		elite_variants_spawned += 1
		_record_event("elite_variant_spawned", {"enemy_id": next_enemy_id, "kind": kind, "chapter": chapter_number, "event_id": encounter_event_id, "max_hp": snappedf(max_hp, 0.1)})
	enemies.append({"id": next_enemy_id, "wave_id": wave_id, "encounter_event_id": encounter_event_id, "kind": kind, "chapter": chapter_number, "role": role, "elite_variant": elite_variant, "xp_mult": xp_mult, "sector": entry_sector, "angle": float(entry_sector) * PI / 2.0 - PI / 2.0 + rng.randf_range(-0.44, 0.44), "distance": 315.0, "hp": max_hp, "max_hp": max_hp, "speed": speed_value, "damage": damage_value, "radius": radius_value, "color": Color(str(definition["color"])), "hit": 0.0, "slow_time": 0.0, "slow_factor": 1.0, "rooted_time": 0.0, "rooted_by_instance_id": "", "stun_time": 0.0, "marked": 0.0, "exposed_time": 0.0, "exposed_duration": float(definition.get("exposed_duration", BRUTE_EXPOSED_DURATION)), "exposed_source": "", "action": "move", "windup": 0.0, "action_duration": 1.0, "recover": 0.0, "attack_recovery": float(definition.get("recovery", 0.0)), "boss_phase": 1, "boss_attack_index": 0, "control_stacks": 0, "control_resistance": 0.0, "control_reset_timer": 0.0, "basic_interrupt_immunity": 0.0, "attack_pattern_id": "", "attack_pattern_name": "", "heal_timer": float(definition.get("heal_interval", 6.0)), "threat_active": false, "threat_kind": "", "blocked_by": -1, "block_index": -1})
	if kind == encounter_boss_id:
		boss_spawned = true
		_record_event("boss_spawned", {"enemy_id": next_enemy_id, "kind": kind, "event_id": encounter_event_id, "chapter": wave_id})
	_record_event("spawn", {"enemy_id": next_enemy_id, "kind": kind, "sector": entry_sector, "wave": wave_id, "chapter": chapter_number, "role": role, "elite_variant": elite_variant, "event_id": encounter_event_id})
	next_enemy_id += 1


func _enemy_position(enemy: Dictionary) -> Vector2:
	return CENTER + Vector2.from_angle(float(enemy["angle"])) * float(enemy["distance"])

func _home_position(slot: int) -> Vector2:
	if manual_tree_control:
		if slot < 0 or team.is_empty(): return CENTER
		if _is_tree_command_profile():
			var formation: Dictionary = combat_profile_data.get("guardian_formation", {})
			var radius: float = maxf(1.0, float(formation.get("radius", 132.0)))
			var minimum_separation: float = maxf(1.0, float(formation.get("minimum_separation", 196.0)))
			if team.size() > 1:
				var half_step: float = sin(PI / float(team.size()))
				if half_step > 0.001: radius = maxf(radius, minimum_separation / (2.0 * half_step))
			var start_angle: float = float(formation.get("start_angle_rad", -PI / 2.0))
			var angle: float = start_angle + TAU * float(slot) / float(team.size())
			return CENTER + Vector2.from_angle(angle) * radius
		var angle: float = -PI / 2.0 + TAU * float(slot) / float(team.size())
		var radius: float = MANUAL_PALADIN_RADIUS if team[slot] == "sentinel" else MANUAL_TREE_RING_RADIUS
		return CENTER + Vector2.from_angle(angle) * radius
	if deployment_mode == "assigned_posts" and slot >= 0 and slot < roster_instances.size():
		return _formation_position(str(roster_instances[slot].get("post_id", "")), _post_subindex_for_slot(slot))
	if defense_mode == "tree" and not mobile_defenders:
		return CENTER + (Vector2(-35.0, -12.0) if slot == 0 else Vector2(35.0, -12.0))
	var assigned: int = defender_sectors[slot] if slot < defender_sectors.size() else slot * 2
	var angle: float = float(assigned) * PI / 2.0 - PI / 2.0
	if defender_sectors.count(assigned) > 1: angle += -0.25 if slot == 0 else 0.25
	# Inner-ring stations keep defenders clear of the tree crown and make formation matter.
	return CENTER + Vector2.from_angle(angle) * 145.0

func _slot_position(slot: int) -> Vector2:
	if (mobile_defenders or deployment_mode == "assigned_posts") and slot >= 0 and slot < defender_positions.size(): return defender_positions[slot]
	return _home_position(slot)


func _manual_attack_origin(slot: int) -> Vector2:
	if slot < 0 or slot >= team.size():
		return CENTER
	var definition: Dictionary = unit_defs.get(team[slot], {})
	var offset: Vector2 = _vector_from_data(definition.get("attack_origin_offset", [0.0, -20.0]), Vector2(0.0, -20.0))
	return _slot_position(slot) + offset


func get_tree_aim_preview() -> Dictionary:
	var definition: Dictionary = _tree_basic_definition()
	if definition.is_empty(): return {}
	var origin: Vector2 = _tree_basic_origin()
	var range_origin: Vector2 = CENTER
	var requested: Vector2 = manual_aim_world_position
	var offset: Vector2 = requested - range_origin
	var distance: float = offset.length()
	var direction: Vector2 = manual_aim_last_direction if offset.is_zero_approx() else offset.normalized()
	var attack_range: float = maxf(1.0, float(definition.get("range", 1.0)))
	var resolved: Vector2 = range_origin + direction * minf(distance, attack_range)
	var valid_point: bool = is_finite(requested.x) and is_finite(requested.y)
	return {
		"attack_id": str(definition.get("attack_id", "attack:tree:basic")),
		"attack_kind": str(definition.get("attack_kind", "focus_circle")),
		"origin": origin,
		"range_origin": range_origin,
		"requested_position": requested,
		"resolved_position": resolved,
		"direction": direction,
		"distance": distance,
		"range": attack_range,
		"radius": maxf(0.0, float(definition.get("radius", 45.0))),
		"damage": float(definition.get("damage", 0.0)),
		"interval_s": float(definition.get("interval_s", 0.0)),
		"valid": manual_aim_valid and valid_point,
		"in_range": manual_aim_valid and valid_point and distance <= attack_range
	}


func get_manual_aim_preview(slot: int = -1) -> Dictionary:
	if _is_tree_command_profile():
		return get_tree_aim_preview()
	if slot < 0:
		slot = _controlled_guardian_slot()
	if slot < 0 or slot >= team.size():
		return {}
	var origin: Vector2 = _manual_attack_origin(slot)
	var requested: Vector2 = manual_aim_world_position
	var offset: Vector2 = requested - origin
	var distance: float = offset.length()
	var direction: Vector2 = manual_aim_last_direction if offset.is_zero_approx() else offset.normalized()
	var definition: Dictionary = unit_defs.get(team[slot], {})
	var attack_range: float = _basic_attack_range(slot)
	var effective: Vector2 = origin + direction * minf(distance, attack_range)
	var attack_kind: String = str(definition.get("attack_kind", "ranged"))
	var splash: float = _basic_splash_radius(slot)
	var melee_half_angle: float = _basic_melee_half_angle(slot)
	if attack_kind == "melee" and slot < paladin_ward_rebuff_remaining.size() and paladin_ward_rebuff_remaining[slot] > 0.0:
		var rebuff_effect: Dictionary = _paladin_ward_rebuff_effect(slot)
		melee_half_angle = minf(PI * 0.48, melee_half_angle + clampf(float(rebuff_effect.get("sweep_half_angle_bonus_rad", 0.0)), 0.0, 0.35))
	return {
		"slot": slot,
		"origin": origin,
		"requested": requested,
		"effective": effective,
		"direction": direction,
		"distance": distance,
		"range": attack_range,
		"in_range": manual_aim_valid and distance > 1.0 and distance <= attack_range,
		"valid": manual_aim_valid,
		"attack_kind": attack_kind,
		"splash_radius": splash,
		"melee_half_angle": melee_half_angle,
		"unit_id": team[slot]
	}

func _closest_mobile_threat(slot: int) -> Dictionary:
	var home: Vector2 = _home_position(slot)
	var origin: Vector2 = _slot_position(slot)
	var assigned: int = defender_sectors[slot] if slot < defender_sectors.size() else slot * 2
	if _guardian_is_retreating(slot): return {}
	if team[slot] == "sentinel" and slot < guardian_block_ids.size():
		for raw_id: Variant in guardian_block_ids[slot]:
			var locked: Dictionary = _find_enemy_by_id(int(raw_id))
			if not locked.is_empty() and float(locked["hp"]) > 0.0: return locked
	if slot < mobile_target_ids.size():
		var remembered: Dictionary = _find_enemy_by_id(mobile_target_ids[slot])
		if not remembered.is_empty() and float(remembered["hp"]) > 0.0 and home.distance_to(_enemy_position(remembered)) <= MOBILE_THREAT_RADIUS:
			return remembered
		mobile_target_ids[slot] = -1
	var nearest: Dictionary = {}
	var priority: float = INF
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var enemy_position: Vector2 = _enemy_position(enemy)
		if home.distance_to(enemy_position) > MOBILE_THREAT_RADIUS: continue
		var rank: float = origin.distance_to(enemy_position) - _enemy_threat(enemy) * 0.18 - (18.0 if int(enemy["sector"]) == assigned else 0.0)
		if rank < priority:
			priority = rank
			nearest = enemy
	if not nearest.is_empty() and slot < mobile_target_ids.size(): mobile_target_ids[slot] = int(nearest["id"])
	return nearest

func _clamp_mobile_position(slot: int, position: Vector2) -> Vector2:
	var home: Vector2 = _home_position(slot)
	var leash: float = float(unit_defs[team[slot]].get("mobile_leash", MOBILE_HOME_LEASH))
	var home_offset: Vector2 = position - home
	if home_offset.length() > leash:
		position = home + home_offset.normalized() * leash
	var radial: Vector2 = position - CENTER
	if radial.length() < MOBILE_TREE_CLEARANCE:
		if radial.is_zero_approx(): radial = home - CENTER
		var safe_position: Vector2 = CENTER + radial.normalized() * MOBILE_TREE_CLEARANCE
		position = safe_position if safe_position.distance_to(home) <= leash else home
	return position

func _update_mobile_defenders(dt: float) -> void:
	if manual_tree_control:
		for slot: int in range(team.size()):
			_set_guardian_target(slot, -1)
			_set_guardian_state(slot, "GUARD")
		return
	if deployment_mode == "assigned_posts":
		_update_assigned_guardians(dt)
		return
	if not mobile_defenders: return
	for slot: int in range(team.size()):
		if slot >= defender_positions.size(): continue
		var home: Vector2 = _home_position(slot)
		var destination: Vector2 = home
		var target: Dictionary = _closest_mobile_threat(slot)
		if not target.is_empty() and not _guardian_is_retreating(slot):
			var enemy_position: Vector2 = _enemy_position(target)
			var approach: Vector2 = (enemy_position - CENTER).normalized()
			if approach.is_zero_approx(): approach = Vector2.RIGHT
			var lateral: Vector2 = approach.orthogonal() * (-MOBILE_SLOT_OFFSET if slot == 0 else MOBILE_SLOT_OFFSET)
			var unit_range: float = float(unit_defs[team[slot]].get("range", 180.0))
			var standoff: float = PALADIN_STANDOFF if str(unit_defs[team[slot]].get("attack_kind", "ranged")) == "melee" else clampf(unit_range * RANGED_STANDOFF_FACTOR, 105.0, 170.0)
			destination = enemy_position - approach * standoff + lateral
		destination = _clamp_mobile_position(slot, destination)
		var moved_position: Vector2 = defender_positions[slot].move_toward(destination, MOBILE_MOVE_SPEED * dt)
		defender_positions[slot] = _clamp_mobile_position(slot, moved_position)

func _measure_assigned_guardian_progress(dt: float) -> void:
	if deployment_mode != "assigned_posts": return
	for slot: int in range(team.size()):
		var motion: Dictionary = guardian_motion[slot]
		var position: Vector2 = defender_positions[slot]
		var previous: Vector2 = motion.get("last_measure_position", position)
		var moved: float = previous.distance_to(position)
		var cumulative: float = float(motion.get("distance_travelled", 0.0)) + moved
		var progress_since_event: float = float(motion.get("progress_since_event", 0.0)) + moved
		motion["distance_travelled"] = cumulative
		motion["progress_since_event"] = progress_since_event
		motion["last_measure_position"] = position
		var from_post: float = position.distance_to(_home_position(slot))
		motion["max_distance_from_post"] = maxf(float(motion.get("max_distance_from_post", 0.0)), from_post)
		if from_post > 2.0: motion["time_outside_post"] = float(motion.get("time_outside_post", 0.0)) + dt
		if progress_since_event >= 40.0:
			_record_event("guardian_progress", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "post_id": str(roster_instances[slot].get("post_id", "")), "target_id": int(motion.get("target_id", -1)), "position": [position.x, position.y], "distance_from_post": snappedf(from_post, 0.01), "distance_travelled": snappedf(cumulative, 0.01)})
			motion["progress_since_event"] = 0.0

func _guardian_state(slot: int) -> String:
	return str(guardian_motion[slot].get("state", "GUARD")) if slot >= 0 and slot < guardian_motion.size() else "GUARD"

func _set_guardian_state(slot: int, new_state: String) -> void:
	if slot < 0 or slot >= guardian_motion.size() or new_state not in GUARDIAN_STATES: return
	var old_state: String = str(guardian_motion[slot].get("state", "GUARD"))
	if old_state == new_state: return
	guardian_motion[slot]["state"] = new_state
	guardian_motion[slot]["state_elapsed"] = 0.0
	if deployment_mode == "assigned_posts":
		if new_state == "STALLED": guardian_motion[slot]["stalls"] = int(guardian_motion[slot].get("stalls", 0)) + 1
		if new_state == "ENGAGE": guardian_motion[slot]["arrivals"] = int(guardian_motion[slot].get("arrivals", 0)) + 1
		if old_state == "RETURN" and new_state == "GUARD": guardian_motion[slot]["returns"] = int(guardian_motion[slot].get("returns", 0)) + 1
	guardian_state_changed.emit(str(roster_instances[slot].get("roster_instance_id", "")), old_state, new_state)
	_record_event("guardian_state_changed", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "combat_entity_id": int(roster_instances[slot].get("combat_entity_id", -1)), "post_id": str(roster_instances[slot].get("post_id", "")), "from_state": old_state, "to_state": new_state, "target_id": int(guardian_motion[slot].get("target_id", -1))})
	if deployment_mode == "assigned_posts" and new_state == "ENGAGE":
		var position: Vector2 = _slot_position(slot)
		_record_event("guardian_arrived", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "post_id": str(roster_instances[slot].get("post_id", "")), "target_id": int(guardian_motion[slot].get("target_id", -1)), "position": [position.x, position.y]})
	elif deployment_mode == "assigned_posts" and old_state == "RETURN" and new_state == "GUARD":
		var returned_position: Vector2 = _slot_position(slot)
		_record_event("guardian_returned", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "post_id": str(roster_instances[slot].get("post_id", "")), "position": [returned_position.x, returned_position.y], "distance_travelled": snappedf(float(guardian_motion[slot].get("distance_travelled", 0.0)), 0.01)})

func _set_guardian_target(slot: int, enemy_id: int) -> void:
	if slot < 0 or slot >= guardian_motion.size(): return
	var old_id: int = int(guardian_motion[slot].get("target_id", -1))
	if old_id == enemy_id: return
	guardian_motion[slot]["target_id"] = enemy_id
	var target_lock: float = GUARDIAN_TARGET_LOCK
	if _is_tree_command_profile():
		target_lock = maxf(0.0, float(_tree_targeting_definition().get("target_lock_s", GUARDIAN_TARGET_LOCK)))
	guardian_motion[slot]["target_lock"] = target_lock if enemy_id >= 0 else 0.0
	guardian_motion[slot]["stalled_elapsed"] = 0.0
	guardian_motion[slot]["detour_waypoint"] = Vector2.ZERO
	if deployment_mode == "assigned_posts":
		if enemy_id >= 0:
			if old_id < 0: guardian_motion[slot]["target_acquisitions"] = int(guardian_motion[slot].get("target_acquisitions", 0)) + 1
			else: guardian_motion[slot]["retargets"] = int(guardian_motion[slot].get("retargets", 0)) + 1
		else: guardian_motion[slot]["target_releases"] = int(guardian_motion[slot].get("target_releases", 0)) + 1
	mobile_target_ids[slot] = enemy_id
	guardian_target_changed.emit(str(roster_instances[slot].get("roster_instance_id", "")), enemy_id)
	_record_event("guardian_target_changed", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "combat_entity_id": int(roster_instances[slot].get("combat_entity_id", -1)), "post_id": str(roster_instances[slot].get("post_id", "")), "from_target_id": old_id, "target_id": enemy_id})

func _assigned_attack_position(slot: int, enemy: Dictionary) -> Vector2:
	var origin: Vector2 = CENTER
	var direction: Vector2 = _enemy_position(enemy) - origin
	if direction.is_zero_approx(): direction = _home_position(slot) - origin
	direction = direction.normalized()
	var definition: Dictionary = unit_defs[team[slot]]
	var unit_range: float = float(definition.get("range", 180.0))
	var standoff: float = PALADIN_STANDOFF if str(definition.get("attack_kind", "ranged")) == "melee" else clampf(unit_range * RANGED_STANDOFF_FACTOR, 105.0, 170.0)
	return _clamp_assigned_position(slot, _enemy_position(enemy) - direction * standoff)

func _clamp_assigned_position(slot: int, position: Vector2) -> Vector2:
	var home: Vector2 = _home_position(slot)
	var leash: float = _assigned_leash(slot)
	var offset: Vector2 = position - home
	if offset.length() > leash: position = home + offset.normalized() * leash
	var arena: Dictionary = formation_defs.get("arena", {})
	var center: Vector2 = _vector_from_data(arena.get("center", []), CENTER)
	var radial: Vector2 = position - center
	var clearance: float = float(arena.get("tree_clearance", MOBILE_TREE_CLEARANCE))
	if radial.length() < clearance:
		if radial.is_zero_approx(): radial = home - center
		position = center + radial.normalized() * clearance
		offset = position - home
		if offset.length() > leash: position = home
	var bounds: Array = arena.get("ground_bounds", [])
	if bounds.size() >= 4:
		position.x = clampf(position.x, float(bounds[0]), float(bounds[2]))
		position.y = clampf(position.y, float(bounds[1]), float(bounds[3]))
	return position

func _assigned_leash(slot: int) -> float:
	var definition: Dictionary = unit_defs[team[slot]]
	var unit_leash: float = float(definition.get("mobile_leash", MOBILE_HOME_LEASH))
	var post_id: String = str(roster_instances[slot].get("post_id", ""))
	var post: Dictionary = formation_defs.get("post_lookup", {}).get(post_id, {})
	return minf(unit_leash, float(post.get("leash_radius", unit_leash)))

func _segment_respects_tree_clearance(from_position: Vector2, to_position: Vector2) -> bool:
	var arena: Dictionary = formation_defs.get("arena", {})
	var center: Vector2 = _vector_from_data(arena.get("center", []), CENTER)
	var delta: Vector2 = to_position - from_position
	var closest: Vector2 = from_position
	if delta.length_squared() > 0.0001:
		var amount: float = clampf((center - from_position).dot(delta) / delta.length_squared(), 0.0, 1.0)
		closest = from_position + delta * amount
	return closest.distance_to(center) >= float(arena.get("tree_clearance", MOBILE_TREE_CLEARANCE)) - 0.01

func _enemy_impact_eta(enemy: Dictionary) -> float:
	var action: String = str(enemy.get("action", ""))
	if action in ["windup", "heal"] and bool(enemy.get("threat_active", false)):
		return maxf(0.0, float(enemy.get("windup", 0.0)))
	var side: int = int(enemy.get("sector", 0))
	var radius: float = RING_RADIUS if rings[side] > 0.0 else 38.0
	var travel: float = maxf(0.0, float(enemy.get("distance", 0.0)) - radius - 12.0) / maxf(1.0, float(enemy.get("speed", 1.0)))
	return travel + float(enemy_defs.get(str(enemy.get("kind", "")), {}).get("windup", 0.0))

func _assigned_target_class(slot: int, enemy: Dictionary) -> int:
	var threatening_action: bool = (str(enemy.get("kind", "")) == "brute" and str(enemy.get("action", "")) == "windup") or (str(enemy.get("kind", "")) == "shaman" and str(enemy.get("action", "")) == "heal")
	if not threatening_action: return 2
	var travel_time: float = _slot_position(slot).distance_to(_assigned_attack_position(slot, enemy)) / MOBILE_MOVE_SPEED
	if _enemy_impact_eta(enemy) <= travel_time + GUARDIAN_TARGET_LOCK: return 0
	return 1 if bool(enemy.get("threat_active", false)) else 2

func _assigned_target_is_valid(slot: int, enemy: Dictionary) -> bool:
	if enemy.is_empty() or float(enemy.get("hp", 0.0)) <= 0.0: return false
	if _home_position(slot).distance_to(_enemy_position(enemy)) > MOBILE_THREAT_RADIUS: return false
	var enemy_id: int = int(enemy.get("id", -1))
	if float(guardian_motion[slot].get("inaccessible", {}).get(enemy_id, 0.0)) > 0.0: return false
	var target_position: Vector2 = _assigned_attack_position(slot, enemy)
	var leash: float = _assigned_leash(slot)
	return _home_position(slot).distance_to(target_position) <= leash + 0.01

func _choose_assigned_target(slot: int) -> Dictionary:
	var best: Dictionary = {}
	var best_class: int = 2147483647
	var best_cost: float = INF
	var best_sector_penalty: float = INF
	var best_id: int = 2147483647
	var assigned_sector: int = defender_sectors[slot]
	for enemy: Dictionary in enemies:
		if not _assigned_target_is_valid(slot, enemy): continue
		var priority_class: int = _assigned_target_class(slot, enemy)
		var travel: float = _slot_position(slot).distance_to(_assigned_attack_position(slot, enemy))
		var sector_penalty: float = 0.0 if int(enemy.get("sector", -1)) == assigned_sector else 18.0
		var enemy_id: int = int(enemy.get("id", -1))
		var better: bool = priority_class < best_class
		if priority_class == best_class and travel + sector_penalty < best_cost + best_sector_penalty - 0.001: better = true
		if priority_class == best_class and is_equal_approx(travel + sector_penalty, best_cost + best_sector_penalty) and enemy_id < best_id: better = true
		if better:
			best = enemy
			best_class = priority_class
			best_cost = travel
			best_sector_penalty = sector_penalty
			best_id = enemy_id
	return best

func _assigned_candidate_should_replace(slot: int, current: Dictionary, candidate: Dictionary) -> bool:
	if candidate.is_empty(): return false
	if current.is_empty(): return true
	var current_class: int = _assigned_target_class(slot, current)
	var candidate_class: int = _assigned_target_class(slot, candidate)
	if candidate_class != current_class: return candidate_class < current_class
	var current_cost: float = _slot_position(slot).distance_to(_assigned_attack_position(slot, current)) + (0.0 if int(current.get("sector", -1)) == defender_sectors[slot] else 18.0)
	var candidate_cost: float = _slot_position(slot).distance_to(_assigned_attack_position(slot, candidate)) + (0.0 if int(candidate.get("sector", -1)) == defender_sectors[slot] else 18.0)
	return candidate_cost < current_cost - 22.0

func _find_assigned_detour(slot: int, from_position: Vector2, destination: Vector2) -> Vector2:
	var motion: Dictionary = guardian_motion[slot]
	if bool(motion.get("route_reject_all_test", false)): return Vector2.ZERO
	var direction: Vector2 = destination - from_position
	if direction.is_zero_approx(): return Vector2.ZERO
	var center: Vector2 = _vector_from_data(formation_defs.get("arena", {}).get("center", []), CENTER)
	var current_radial: Vector2 = from_position - center
	var target_radial: Vector2 = destination - center
	var radius: float = maxf(float(formation_defs.get("arena", {}).get("tree_clearance", MOBILE_TREE_CLEARANCE)) + 40.0, maxf(current_radial.length(), target_radial.length()))
	var base_angle: float = current_radial.angle()
	for side: int in [1, -1]:
		var point: Vector2 = center + Vector2.from_angle(base_angle + float(side) * PI / 3.0) * radius
		point = _clamp_assigned_position(slot, point)
		if not _segment_respects_tree_clearance(from_position, point): continue
		if not _segment_respects_tree_clearance(point, destination): continue
		if point.distance_to(_home_position(slot)) > _assigned_leash(slot) + 0.01: continue
		return point
	return Vector2.ZERO

func _assigned_unreachable(slot: int, enemy_id: int) -> void:
	var inaccessible: Dictionary = guardian_motion[slot].get("inaccessible", {})
	inaccessible[enemy_id] = GUARDIAN_INACCESSIBLE_DURATION
	guardian_motion[slot]["inaccessible"] = inaccessible
	guardian_motion[slot]["inaccessible_targets"] = int(guardian_motion[slot].get("inaccessible_targets", 0)) + 1
	_record_event("guardian_target_inaccessible", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "enemy_id": enemy_id, "duration_s": GUARDIAN_INACCESSIBLE_DURATION})
	_set_guardian_target(slot, -1)
	_set_guardian_state(slot, "RETURN")

func _move_assigned_guardian(slot: int, destination: Vector2, dt: float) -> void:
	var current: Vector2 = defender_positions[slot]
	var requested: Vector2 = _clamp_assigned_position(slot, destination)
	var saved_waypoint: Vector2 = guardian_motion[slot].get("detour_waypoint", Vector2.ZERO)
	if not saved_waypoint.is_zero_approx():
		if current.distance_to(saved_waypoint) > 3.0: requested = saved_waypoint
		else:
			guardian_motion[slot]["detour_waypoint"] = Vector2.ZERO
			_set_guardian_state(slot, "APPROACH" if int(guardian_motion[slot].get("target_id", -1)) >= 0 else "RETURN")
	if bool(guardian_motion[slot].get("route_reject_all_test", false)):
		requested = current
	var next_waypoint: Vector2 = requested
	if not _segment_respects_tree_clearance(current, requested):
		_set_guardian_state(slot, "STALLED")
		var detour: Vector2 = _find_assigned_detour(slot, current, requested)
		if detour.is_zero_approx():
			var target_id: int = int(guardian_motion[slot].get("target_id", -1))
			if target_id >= 0: _assigned_unreachable(slot, target_id)
			return
		guardian_motion[slot]["detour_side"] = 1 if detour.distance_to(_home_position(slot)) < _home_position(slot).distance_to(requested) else -1
		guardian_motion[slot]["detour_waypoint"] = detour
		next_waypoint = detour
	var moved: Vector2 = current.move_toward(next_waypoint, MOBILE_MOVE_SPEED * dt)
	if not _segment_respects_tree_clearance(current, moved): moved = current
	defender_positions[slot] = _clamp_assigned_position(slot, moved)
	var progress: float = current.distance_to(defender_positions[slot])
	if progress >= GUARDIAN_STALL_MIN_PROGRESS:
		guardian_motion[slot]["stalled_elapsed"] = 0.0
		guardian_motion[slot]["last_position"] = defender_positions[slot]
		if _guardian_state(slot) == "STALLED" and guardian_motion[slot].get("detour_waypoint", Vector2.ZERO).is_zero_approx():
			_set_guardian_state(slot, "APPROACH" if int(guardian_motion[slot].get("target_id", -1)) >= 0 else "RETURN")
	else:
		guardian_motion[slot]["stalled_elapsed"] = float(guardian_motion[slot].get("stalled_elapsed", 0.0)) + dt
		if float(guardian_motion[slot]["stalled_elapsed"]) >= GUARDIAN_STALL_THRESHOLD and _guardian_state(slot) != "STALLED":
			_set_guardian_state(slot, "STALLED")
	if defender_positions[slot].distance_to(next_waypoint) <= 2.0 and not saved_waypoint.is_zero_approx(): guardian_motion[slot]["detour_waypoint"] = Vector2.ZERO

func _update_assigned_guardians(dt: float) -> void:
	for slot: int in range(team.size()):
		var motion: Dictionary = guardian_motion[slot]
		motion["state_elapsed"] = float(motion.get("state_elapsed", 0.0)) + dt
		motion["target_lock"] = maxf(0.0, float(motion.get("target_lock", 0.0)) - dt)
		var inaccessible: Dictionary = motion.get("inaccessible", {})
		for raw_id: Variant in inaccessible.keys():
			inaccessible[raw_id] = maxf(0.0, float(inaccessible[raw_id]) - dt)
			if float(inaccessible[raw_id]) <= 0.0: inaccessible.erase(raw_id)
		motion["inaccessible"] = inaccessible
		var home: Vector2 = _home_position(slot)
		if _guardian_is_retreating(slot):
			_set_guardian_target(slot, -1)
			_set_guardian_state(slot, "GUARD_BROKEN")
			if assigned_movement_enabled: _move_assigned_guardian(slot, home, dt)
			continue
		if _guardian_state(slot) == "GUARD_BROKEN":
			_set_guardian_state(slot, "ACQUIRE")
		var current_target: Dictionary = _find_enemy_by_id(int(motion.get("target_id", -1)))
		if not _assigned_target_is_valid(slot, current_target):
			if not current_target.is_empty() or int(motion.get("target_id", -1)) >= 0: _set_guardian_target(slot, -1)
			current_target = {}
		if current_target.is_empty() or _guardian_state(slot) == "GUARD" or (float(motion.get("target_lock", 0.0)) <= 0.0 and not current_target.is_empty()):
			var candidate: Dictionary = _choose_assigned_target(slot)
			if _assigned_candidate_should_replace(slot, current_target, candidate):
				current_target = candidate
				_set_guardian_target(slot, int(candidate.get("id", -1)))
				_set_guardian_state(slot, "ACQUIRE")
				continue
			elif current_target.is_empty():
				_set_guardian_target(slot, -1)
				_set_guardian_state(slot, "RETURN" if defender_positions[slot].distance_to(home) > 2.0 else "GUARD")
			elif _guardian_state(slot) in ["GUARD", "ACQUIRE"]:
				_set_guardian_state(slot, "APPROACH")
		elif _guardian_state(slot) == "ACQUIRE":
			_set_guardian_state(slot, "APPROACH")
		if _guardian_state(slot) == "RETURN":
			var local_target: Dictionary = _choose_assigned_target(slot)
			if not local_target.is_empty():
				_set_guardian_target(slot, int(local_target["id"]))
				_set_guardian_state(slot, "APPROACH")
			else:
				if assigned_movement_enabled: _move_assigned_guardian(slot, home, dt)
				if defender_positions[slot].distance_to(home) <= 2.0: _set_guardian_state(slot, "GUARD")
				continue
		if _guardian_state(slot) == "STALLED":
			var target_id: int = int(motion.get("target_id", -1))
			var stalled_target: Dictionary = _find_enemy_by_id(target_id)
			var stalled_destination: Vector2 = home if stalled_target.is_empty() else _assigned_attack_position(slot, stalled_target)
			if bool(motion.get("route_reject_all_test", false)):
				motion["detour_attempts"] = int(motion.get("detour_attempts", 0)) + 2
				if float(motion.get("stalled_elapsed", 0.0)) >= GUARDIAN_STALL_THRESHOLD:
					if target_id >= 0: _assigned_unreachable(slot, target_id)
					else: _set_guardian_state(slot, "RETURN")
				continue
			_move_assigned_guardian(slot, stalled_destination, dt)
			continue
		if not current_target.is_empty():
			var target_position: Vector2 = _enemy_position(current_target)
			if defender_positions[slot].distance_to(target_position) <= float(unit_defs[team[slot]].get("range", 180.0)):
				_set_guardian_state(slot, "ENGAGE")
			else:
				_set_guardian_state(slot, "APPROACH")
				if assigned_movement_enabled: _move_assigned_guardian(slot, _assigned_attack_position(slot, current_target), dt)
		else:
			_set_guardian_state(slot, "RETURN" if defender_positions[slot].distance_to(home) > 2.0 else "GUARD")
			if _guardian_state(slot) == "RETURN" and assigned_movement_enabled: _move_assigned_guardian(slot, home, dt)

func _find_enemy_by_id(enemy_id: int) -> Dictionary:
	if enemy_id < 0: return {}
	for enemy: Dictionary in enemies:
		if int(enemy["id"]) == enemy_id and float(enemy["hp"]) > 0.0: return enemy
	return {}

func _guardian_is_retreating(slot: int) -> bool:
	return slot >= 0 and slot < guardian_retreat_timers.size() and guardian_retreat_timers[slot] > 0.0

func _set_enemy_block(enemy: Dictionary, guardian_slot: int, block_index: int) -> void:
	enemy["blocked_by"] = guardian_slot
	enemy["block_index"] = block_index

func _clear_guardian_blocks(slot: int) -> void:
	if slot < 0 or slot >= guardian_block_ids.size(): return
	for enemy: Dictionary in enemies:
		if int(enemy.get("blocked_by", -1)) == slot: _set_enemy_block(enemy, -1, -1)
	guardian_block_ids[slot] = [-1, -1]

func _begin_guardian_retreat(slot: int) -> void:
	if slot < 0 or slot >= guardian_guard.size() or team[slot] != "sentinel": return
	guardian_guard[slot] = 0.0
	guardian_retreat_timers[slot] = PALADIN_RETREAT_DURATION
	_clear_guardian_blocks(slot)
	if deployment_mode == "assigned_posts":
		_set_guardian_target(slot, -1)
		_set_guardian_state(slot, "GUARD_BROKEN")
	feedback.emit("guard_break", _slot_position(slot), PALADIN_RETREAT_DURATION, Color(str(unit_defs[team[slot]]["color"])))

func _update_guardian_timers(dt: float) -> void:
	for slot: int in range(team.size()):
		if team[slot] != "sentinel" or not _guardian_is_retreating(slot): continue
		guardian_retreat_timers[slot] = maxf(0.0, guardian_retreat_timers[slot] - dt)
		if guardian_retreat_timers[slot] <= 0.0:
			guardian_guard[slot] = _paladin_guard_max(slot)
			feedback.emit("guard_return", _slot_position(slot), _paladin_guard_max(slot), Color(str(unit_defs[team[slot]]["color"])))

func _update_guardian_blocks() -> void:
	for slot: int in range(team.size()):
		if team[slot] != "sentinel": continue
		var block_radius: float = PALADIN_STATIC_BLOCK_RADIUS if defense_mode == "tree" and not mobile_defenders else PALADIN_BLOCK_RADIUS
		var release_radius: float = PALADIN_STATIC_BLOCK_RELEASE_RADIUS if defense_mode == "tree" and not mobile_defenders else PALADIN_BLOCK_RELEASE_RADIUS
		if _guardian_is_retreating(slot) or guardian_guard[slot] <= 0.0:
			_clear_guardian_blocks(slot)
			continue
		var retained: Array[int] = [-1, -1]
		for block_index: int in range(mini(PALADIN_MAX_BLOCKS, guardian_block_ids[slot].size())):
			var enemy: Dictionary = _find_enemy_by_id(int(guardian_block_ids[slot][block_index]))
			if enemy.is_empty(): continue
			var current_owner: int = int(enemy.get("blocked_by", -1))
			if current_owner >= 0 and current_owner != slot: continue
			if _slot_position(slot).distance_to(_enemy_position(enemy)) > release_radius:
				_set_enemy_block(enemy, -1, -1)
				continue
			retained[block_index] = int(enemy["id"])
			_set_enemy_block(enemy, slot, block_index)
		guardian_block_ids[slot] = retained
		for block_index: int in range(PALADIN_MAX_BLOCKS):
			if retained[block_index] >= 0: continue
			var candidate: Dictionary = {}
			var best_rank: float = INF
			for enemy: Dictionary in enemies:
				if float(enemy["hp"]) <= 0.0 or int(enemy.get("blocked_by", -1)) >= 0: continue
				var distance_to_guardian: float = _slot_position(slot).distance_to(_enemy_position(enemy))
				if distance_to_guardian > block_radius: continue
				var rank: float = distance_to_guardian - _enemy_threat(enemy) * 0.08
				if rank < best_rank:
					best_rank = rank
					candidate = enemy
			if candidate.is_empty(): continue
			retained[block_index] = int(candidate["id"])
			_set_enemy_block(candidate, slot, block_index)
		guardian_block_ids[slot] = retained

func _healable_allies(healer: Dictionary) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var radius: float = float(enemy_defs["shaman"].get("heal_radius", 105.0))
	for ally: Dictionary in enemies:
		if int(ally["id"]) == int(healer["id"]) or float(ally["hp"]) <= 0.0 or float(ally["hp"]) >= float(ally["max_hp"]): continue
		if _enemy_position(healer).distance_to(_enemy_position(ally)) <= radius: targets.append(ally)
	return targets

func _update_enemy(enemy: Dictionary, dt: float) -> void:
	for key: String in ["hit", "slow_time", "rooted_time", "stun_time", "marked", "exposed_time"]: enemy[key] = maxf(0.0, float(enemy.get(key, 0.0)) - dt)
	if float(enemy.get("control_reset_timer", 0.0)) > 0.0:
		enemy["control_reset_timer"] = maxf(0.0, float(enemy["control_reset_timer"]) - dt)
		if float(enemy["control_reset_timer"]) <= 0.0:
			enemy["control_stacks"] = 0
			enemy["control_resistance"] = 0.0
	enemy["basic_interrupt_immunity"] = maxf(0.0, float(enemy.get("basic_interrupt_immunity", 0.0)) - dt)
	if str(enemy.get("kind", "")) == encounter_boss_id and int(enemy.get("boss_phase", 1)) == 1:
		var boss_definition: Dictionary = enemy_defs.get(encounter_boss_id, {})
		var phase_threshold: float = clampf(float(boss_definition.get("phase_two_health_ratio", 0.5)), 0.05, 0.95)
		if float(enemy.get("hp", 0.0)) / maxf(1.0, float(enemy.get("max_hp", 1.0))) <= phase_threshold:
			enemy["boss_phase"] = 2
			enemy["speed"] = float(enemy.get("speed", 0.0)) * maxf(1.0, float(boss_definition.get("phase_two_speed_multiplier", 1.2)))
			enemy["damage"] = float(enemy.get("damage", 0.0)) * maxf(1.0, float(boss_definition.get("phase_two_damage_multiplier", 1.15)))
			# El cambio de fase cancela la acción pendiente: no se hereda un golpe de la fase anterior.
			if bool(enemy.get("threat_active", false)) or str(enemy.get("action", "")) in ["windup", "heal"]:
				_resolve_enemy_threat(enemy, "cancelled_phase")
				enemy["action"] = "recover"
				enemy["recover"] = 0.8
				enemy["windup"] = 0.0
				_record_event("boss_action_cancelled", {"enemy_id": int(enemy.get("id", -1)), "reason": "phase_change"})
			_record_event("boss_phase_changed", {"enemy_id": int(enemy.get("id", -1)), "phase": 2, "hp_ratio": float(enemy.get("hp", 0.0)) / maxf(1.0, float(enemy.get("max_hp", 1.0)))})
			feedback.emit("boss_phase", _enemy_position(enemy), 2.0, Color("d9b6e8"))
	if float(enemy["slow_time"]) <= 0.0: enemy["slow_factor"] = 1.0
	if str(enemy["kind"]) == "shaman": enemy["heal_timer"] = maxf(0.0, float(enemy["heal_timer"]) - dt)
	if float(enemy["stun_time"]) > 0.0: return
	if str(enemy["action"]) == "recover":
		enemy["recover"] = float(enemy["recover"]) - dt
		if float(enemy["recover"]) <= 0.0: enemy["action"] = "move"
		return
	var definition: Dictionary = enemy_defs[str(enemy["kind"])]
	if str(enemy["action"]) in ["windup", "heal"]:
		enemy["windup"] = float(enemy["windup"]) - dt
		if float(enemy["windup"]) <= 0.0:
			if str(enemy["action"]) == "heal":
				var healing_before: float = enemy_healing_effective
				for ally: Dictionary in _healable_allies(enemy):
					var actual_heal: float = minf(float(ally["max_hp"]) - float(ally["hp"]), float(definition.get("heal_amount", 20.0)))
					ally["hp"] = float(ally["hp"]) + actual_heal
					enemy_healing_effective += actual_heal
					feedback.emit("heal", _enemy_position(ally), actual_heal, Color("d6a3c8"))
				_resolve_enemy_threat(enemy, "healed" if enemy_healing_effective > healing_before else "no_effect")
			else: _enemy_impact(enemy)
			enemy["action"] = "recover"
			enemy["recover"] = float(enemy.get("attack_recovery", definition["recovery"]))
		return
	if str(enemy["kind"]) == "shaman":
		if float(enemy["heal_timer"]) <= 0.0 and not _healable_allies(enemy).is_empty():
			enemy["heal_timer"] = float(definition.get("heal_interval", 6.0))
			_begin_enemy_threat(enemy, "heal", float(definition.get("heal_windup", 2.0)))
			feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("d6a3c8"))
			return
	if int(enemy.get("blocked_by", -1)) >= 0:
		_begin_enemy_threat(enemy, "windup", float(definition["windup"]))
		if str(enemy["kind"]) == "brute": feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("e4ab68"))
		return
	var target_radius: float = RING_RADIUS if rings[int(enemy["sector"])] > 0.0 else 38.0
	if float(enemy["distance"]) > target_radius + 12.0:
		var slow: float = float(enemy.get("slow_factor", 0.45)) if float(enemy["slow_time"]) > 0.0 else 1.0
		enemy["distance"] = maxf(target_radius + 12.0, float(enemy["distance"]) - float(enemy["speed"]) * slow * dt)
	else:
		if str(enemy.get("kind", "")) == encounter_boss_id:
			_begin_boss_attack(enemy, definition)
		else:
			_begin_enemy_threat(enemy, "windup", float(definition["windup"]))
			if str(enemy["kind"]) in ["brute", "elite"]: feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("e4ab68"))


func _begin_boss_attack(enemy: Dictionary, definition: Dictionary) -> void:
	var attacks: Variant = definition.get("attacks", [])
	if not attacks is Array or attacks.is_empty():
		_begin_enemy_threat(enemy, "windup", float(definition.get("windup", 1.8)))
		return
	var attack_index: int = posmod(int(enemy.get("boss_attack_index", 0)), attacks.size())
	var pattern: Dictionary = attacks[attack_index]
	var phase_multiplier: float = maxf(1.0, float(definition.get("phase_two_damage_multiplier", 1.15))) if int(enemy.get("boss_phase", 1)) >= 2 else 1.0
	enemy["attack_pattern_id"] = str(pattern.get("id", "boss_attack_%d" % attack_index))
	enemy["attack_pattern_name"] = str(pattern.get("name", L10nScript.t("Golpe anunciado")))
	enemy["damage"] = float(pattern.get("damage", definition.get("damage", 48.0))) * phase_multiplier
	enemy["attack_recovery"] = float(pattern.get("recovery", definition.get("recovery", 2.0)))
	enemy["boss_attack_index"] = attack_index + 1
	var windup: float = maxf(0.1, float(pattern.get("windup", definition.get("windup", 1.8))))
	_begin_enemy_threat(enemy, "windup", windup)
	var tint: Color = Color(str(pattern.get("color", definition.get("color", "8b72b5"))))
	feedback.emit("boss_telegraph", _enemy_position(enemy), windup, tint)
	_record_event("boss_telegraph", {"enemy_id": int(enemy.get("id", -1)), "pattern_id": str(enemy["attack_pattern_id"]), "pattern_name": str(enemy["attack_pattern_name"]), "phase": int(enemy.get("boss_phase", 1)), "windup_s": windup, "damage": float(enemy["damage"])})

func _begin_enemy_threat(enemy: Dictionary, action: String, duration: float) -> void:
	if bool(enemy.get("threat_active", false)):
		return
	enemy["action"] = action
	enemy["windup"] = maxf(0.0, duration)
	enemy["action_duration"] = maxf(0.01, duration)
	enemy["threat_active"] = true
	enemy["threat_kind"] = action
	var enemy_id: int = int(enemy.get("id", -1))
	var kind: String = str(enemy.get("kind", "unknown"))
	threat_started.emit(enemy_id, action, maxf(0.0, duration))
	_record_event("threat_started", {"enemy_id": enemy_id, "kind": kind, "action": action, "duration_s": snappedf(duration, 0.001)})

func _resolve_enemy_threat(enemy: Dictionary, outcome: String) -> void:
	if not bool(enemy.get("threat_active", false)):
		return
	enemy["threat_active"] = false
	var enemy_id: int = int(enemy.get("id", -1))
	threat_resolved.emit(enemy_id, outcome)
	_record_event("threat_resolved", {"enemy_id": enemy_id, "kind": str(enemy.get("kind", "unknown")), "action": str(enemy.get("threat_kind", "")), "outcome": outcome})

func _enemy_display_name(kind: String) -> String:
	var definition: Variant = enemy_defs.get(kind, {})
	if definition is Dictionary:
		var name: String = str(definition.get("name", "")).strip_edges()
		if not name.is_empty(): return name
	return "Enemigo"

func _enemy_impact(enemy: Dictionary) -> void:
	var side: int = int(enemy["sector"])
	var blocked_by: int = int(enemy.get("blocked_by", -1))
	if blocked_by >= 0:
		if blocked_by < team.size() and team[blocked_by] == "sentinel" and not _guardian_is_retreating(blocked_by) and guardian_guard[blocked_by] > 0.0:
			_resolve_enemy_threat(enemy, "guarded")
			var raw_guard_damage: float = float(enemy["damage"])
			var warded_guard_damage: float = raw_guard_damage * (0.25 if shields[side] > 0.0 else 1.0)
			var guard_before: float = guardian_guard[blocked_by]
			var applied_guard_damage: float = minf(guard_before, warded_guard_damage)
			guardian_guard[blocked_by] = maxf(0.0, guard_before - warded_guard_damage)
			damage_prevented += maxf(0.0, minf(raw_guard_damage, guard_before) - applied_guard_damage)
			feedback.emit("guard_hit", _slot_position(blocked_by), applied_guard_damage, Color(str(unit_defs[team[blocked_by]]["color"])))
			if guardian_guard[blocked_by] <= 0.0: _begin_guardian_retreat(blocked_by)
			return
		_set_enemy_block(enemy, -1, -1)
	var target_radius: float = RING_RADIUS if rings[side] > 0.0 else 38.0
	if float(enemy["distance"]) > target_radius + 14.0:
		_resolve_enemy_threat(enemy, "missed")
		return
	_resolve_enemy_threat(enemy, "impact")
	var raw_damage: float = float(enemy["damage"])
	var damage: float = raw_damage * (0.25 if shields[side] > 0.0 else 1.0)
	var health_before: float = rings[side] if rings[side] > 0.0 else core
	damage_prevented += minf(raw_damage, health_before) - minf(damage, health_before)
	if rings[side] > 0.0:
		var before: float = rings[side]
		rings[side] = maxf(0.0, rings[side] - damage)
		damage_by_sector[side] += before - rings[side]
		if rings[side] <= 0.0: feedback.emit("ring", _enemy_position(enemy), float(side), Color("d9c193"))
		_record_event("wall_hit", {"enemy_id": int(enemy["id"]), "sector": side, "damage": snappedf(before - rings[side], 0.001)})
	else:
		var barrier_absorbed: float = 0.0
		if run_progression_enabled and run_barrier_hp > 0.0:
			barrier_absorbed = minf(run_barrier_hp, damage)
			run_barrier_hp = maxf(0.0, run_barrier_hp - barrier_absorbed)
			damage = maxf(0.0, damage - barrier_absorbed)
			damage_prevented += barrier_absorbed
			var dominion_floor: float = _affinity_barrier_floor()
			if dominion_floor > 0.0 and _any_guardian_guarding():
				run_barrier_hp = maxf(run_barrier_hp, dominion_floor)
			if run_barrier_hp <= 0.0: run_barrier_remaining = 0.0
		var before: float = core
		core = maxf(0.0, core - damage)
		var actual: float = before - core
		damage_by_sector[side] += actual
		core_damage += actual
		if actual > 0.0 and first_tree_damage_s < 0.0: first_tree_damage_s = elapsed
		var enemy_kind: String = str(enemy.get("kind", "unknown"))
		var enemy_name: String = (L10nScript.t("Élite · ") + _enemy_display_name(enemy_kind)) if bool(enemy.get("elite_variant", false)) else _enemy_display_name(enemy_kind)
		if actual > 0.0:
			var source: Dictionary = _defense_damage_sources.get(enemy_kind, {})
			if source.is_empty(): source = {"kind": enemy_kind, "name": enemy_name, "damage": 0.0, "hits": 0}
			source["damage"] = float(source.get("damage", 0.0)) + actual
			source["hits"] = int(source.get("hits", 0)) + 1
			_defense_damage_sources[enemy_kind] = source
			_last_tree_hit = {
				"kind": enemy_kind,
				"name": enemy_name,
				"damage": actual,
				"elapsed": elapsed,
				"attack_pattern_name": str(enemy.get("attack_pattern_name", "")),
				"lethal": before > 0.0 and core <= 0.0
			}
		_record_event("tree_hit" if defense_mode == "tree" else "core_hit", {"enemy_id": int(enemy["id"]), "kind": enemy_kind, "name": enemy_name, "sector": side, "damage": snappedf(actual, 0.001), "barrier_absorbed": snappedf(barrier_absorbed, 0.001), "attack_pattern_id": str(enemy.get("attack_pattern_id", "")), "attack_pattern_name": str(enemy.get("attack_pattern_name", ""))})
	feedback.emit("wall_hit", _enemy_position(enemy), damage, Color("d09b6d"))

func _equipment_modifier(slot: int, modifier: String) -> float:
	# A frozen item snapshot replaces the legacy preset for this guardian.
	if slot < 0 or slot >= roster_instances.size(): return 1.0
	var instance_id: String = str(roster_instances[slot].get("roster_instance_id", ""))
	if item_loadouts.has(instance_id):
		var legacy_preset: Variant = _combat_effect_value(slot, "basic", "legacy_preset", {})
		if legacy_preset is Dictionary: return maxf(0.01, float(legacy_preset.get(modifier, 1.0)))
		return 1.0
	var gear: Dictionary = equipment_defs.get(str(equipment.get(team[slot], "balanced")), {})
	return maxf(0.01, float(gear.get(modifier, 1.0)))

func _tree_command_target_class(enemy: Dictionary) -> int:
	if bool(enemy.get("threat_active", false)) and str(enemy.get("threat_kind", enemy.get("action", ""))) in ["windup", "heal"]:
		return 0
	if bool(enemy.get("elite_variant", false)) and _enemy_impact_eta(enemy) <= 4.0:
		return 1
	var policy: Dictionary = _tree_targeting_definition()
	return 1 if _enemy_impact_eta(enemy) <= float(policy.get("urgent_eta_s", 3.0)) else 2

func _tree_command_target_in_range(slot: int, enemy: Dictionary) -> bool:
	if slot < 0 or slot >= team.size() or enemy.is_empty() or float(enemy.get("hp", 0.0)) <= 0.0:
		return false
	var origin: Vector2 = _manual_attack_origin(slot)
	var target_distance: float = origin.distance_to(_enemy_position(enemy))
	var physical_reach: float = _basic_attack_range(slot)
	if team[slot] == "sentinel": physical_reach += float(enemy.get("radius", 0.0))
	return target_distance <= physical_reach

func _tree_command_target_score(slot: int, enemy: Dictionary) -> float:
	var target_position: Vector2 = _enemy_position(enemy)
	var origin: Vector2 = _manual_attack_origin(slot)
	var distance: float = origin.distance_to(target_position)
	var priority_class: int = _tree_command_target_class(enemy)
	var score: float = float(2 - priority_class) * 1000.0
	var policy: Dictionary = _tree_targeting_definition()
	var eta: float = _enemy_impact_eta(enemy)
	score += maxf(0.0, float(policy.get("urgent_eta_s", 3.0)) - eta) * 8.0
	var kind: String = str(enemy.get("kind", ""))
	if kind == "runner": score += 20.0
	elif kind == "shaman": score += 14.0
	elif kind in ["brute", "elite", encounter_boss_id]: score += 8.0
	if bool(enemy.get("elite_variant", false)): score += 12.0
	if float(enemy.get("hp", INF)) <= _basic_damage(slot) * 1.25:
		score += 6.0
	score -= distance * 0.08
	if team[slot] == "sentinel":
		# The Paladin covers the inner ring first and never walks away from the tree.
		score += clampf((250.0 - float(enemy.get("distance", 0.0))) * 0.12, 0.0, 24.0)
		var direction: Vector2 = origin.direction_to(target_position)
		var half_angle: float = _basic_melee_half_angle(slot, PI / 4.0)
		var nearby: int = 0
		for candidate: Dictionary in enemies:
			if int(candidate.get("id", -1)) == int(enemy.get("id", -2)) or float(candidate.get("hp", 0.0)) <= 0.0:
				continue
			var offset: Vector2 = _enemy_position(candidate) - origin
			if offset.length() <= _basic_attack_range(slot) + float(candidate.get("radius", 0.0)) and not offset.is_zero_approx() and direction.dot(offset.normalized()) >= cos(half_angle):
				nearby += 1
		score += float(nearby) * 12.0
	elif team[slot] == "mage":
		var splash: float = _basic_splash_radius(slot)
		if splash > 0.0:
			var grouped: int = 0
			for candidate: Dictionary in enemies:
				if float(candidate.get("hp", 0.0)) <= 0.0:
					continue
				if target_position.distance_to(_enemy_position(candidate)) <= splash + float(candidate.get("radius", 0.0)):
					grouped += 1
			score += float(maxi(0, grouped - 1)) * 18.0
	var ally_targets: int = 0
	if priority_class == 2:
		for other_slot: int in range(guardian_motion.size()):
			if other_slot != slot and int(guardian_motion[other_slot].get("target_id", -1)) == int(enemy.get("id", -2)):
				ally_targets += 1
	score -= float(ally_targets) * float(policy.get("ally_focus_penalty", 14.0))
	return score

func _choose_tree_command_target(slot: int) -> Dictionary:
	if slot < 0 or slot >= team.size(): return {}
	var best: Dictionary = {}
	var best_score: float = -INF
	var best_id: int = 2147483647
	for enemy: Dictionary in enemies:
		if not _tree_command_target_in_range(slot, enemy):
			continue
		var score: float = _tree_command_target_score(slot, enemy)
		var enemy_id: int = int(enemy.get("id", -1))
		if score > best_score + 0.0001 or (is_equal_approx(score, best_score) and enemy_id < best_id):
			best = enemy
			best_score = score
			best_id = enemy_id
	var current_id: int = int(guardian_motion[slot].get("target_id", -1)) if slot < guardian_motion.size() else -1
	var current: Dictionary = _find_enemy_by_id(current_id)
	var lock_remaining: float = float(guardian_motion[slot].get("target_lock", 0.0)) if slot < guardian_motion.size() else 0.0
	if not current.is_empty() and _tree_command_target_in_range(slot, current) and lock_remaining > 0.0:
		if best.is_empty() or _tree_command_target_class(current) <= _tree_command_target_class(best):
			return current
	return best

func _hero_damage_multiplier(slot: int) -> float:
	var multiplier: float = (1.2 if slot >= 0 and slot < hero_damage_boost_timers.size() and hero_damage_boost_timers[slot] > 0.0 else 1.0) * clampf(float(tree_progress_modifiers.get("basic_damage_multiplier", 1.0)), 1.0, 2.0)
	var modifiers: Dictionary = _progression_modifiers_for_slot(slot)
	if run_progression_enabled and slot >= 0 and slot < team.size() and team[slot] == "archer":
		multiplier *= float(modifiers.get("basic_damage_multiplier", 1.0))
	elif run_progression_enabled and slot >= 0 and slot < team.size() and team[slot] == "sentinel":
		multiplier *= float(modifiers.get("basic_damage_multiplier", 1.0))
	return multiplier

func _update_basic_attacks(dt: float) -> void:
	if _is_tree_command_profile():
		var guardians_attack: bool = _guardian_auto_attacks_enabled()
		for slot: int in range(team.size()):
			attack_timers[slot] = maxf(0.0, attack_timers[slot] - dt)
			if not guardians_attack or attack_timers[slot] > 0.0 or _guardian_is_retreating(slot):
				continue
			var attacks_before: int = basic_attack_counts[slot]
			_auto_attack(slot)
			if basic_attack_counts[slot] > attacks_before:
				attack_timers[slot] = _basic_attack_interval(slot)
		tree_basic_attack_timer = maxf(0.0, tree_basic_attack_timer - dt)
		if manual_firing and manual_aim_valid and tree_basic_attack_timer <= 0.0 and bool(get_tree_aim_preview().get("in_range", false)):
			if _tree_basic_attack():
				tree_basic_attack_timer = maxf(0.3, float(_tree_basic_definition().get("interval_s", 0.7)))
		return
	if not manual_tree_control:
		for slot: int in range(team.size()):
			attack_timers[slot] -= dt
			if attack_timers[slot] <= 0.0:
				if not _guardian_is_retreating(slot): _auto_attack(slot)
				attack_timers[slot] += _basic_attack_interval(slot)
		return
	var controlled_slot: int = _controlled_guardian_slot()
	for slot: int in range(team.size()):
		attack_timers[slot] = maxf(0.0, attack_timers[slot] - dt)
	if controlled_slot >= 0 and manual_firing and not _guardian_is_retreating(controlled_slot) and attack_timers[controlled_slot] <= 0.0:
		var preview: Dictionary = get_manual_aim_preview(controlled_slot)
		if bool(preview.get("in_range", false)):
			_manual_attack(controlled_slot)
			attack_timers[controlled_slot] = _basic_attack_interval(controlled_slot)


func _tree_basic_attack() -> bool:
	if not _is_tree_command_profile() or not manual_firing or not manual_aim_valid:
		return false
	var definition: Dictionary = _tree_basic_definition()
	var preview: Dictionary = get_tree_aim_preview()
	if definition.is_empty() or not bool(preview.get("in_range", false)):
		return false
	var focus_center: Vector2 = preview.get("requested_position", CENTER)
	var focus_radius: float = maxf(0.0, float(definition.get("radius", 45.0)))
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if focus_center.distance_to(_enemy_position(enemy)) <= focus_radius + float(enemy.get("radius", 0.0)):
			targets.append(enemy)
	if targets.is_empty():
		return false
	var tint: Color = Color(str(definition.get("color", "d9e8a5")))
	var crit_chance: float = _basic_crit_chance()
	var critical: bool = _roll_basic_crit(crit_chance)
	var damage_multiplier: float = clampf(float(tree_progress_modifiers.get("basic_damage_multiplier", 1.0)), 1.0, 2.0)
	var damage: float = maxf(0.0, float(definition.get("damage", 0.0)) * damage_multiplier)
	var target_ids: Array[int] = []
	for enemy: Dictionary in targets:
		var hp_before: float = float(enemy.get("hp", 0.0))
		var marked_multiplier: float = 1.25 if float(enemy.get("marked", 0.0)) > 0.0 else 1.0
		_apply_basic_hit_effects(enemy, -1)
		_deal_damage(enemy, _crit_damage(damage * marked_multiplier, critical), tint, -1)
		tree_basic_damage_real += maxf(0.0, hp_before - float(enemy.get("hp", 0.0)))
		target_ids.append(int(enemy.get("id", -1)))
	var attack_id: String = str(definition.get("attack_id", "attack:tree:basic"))
	effects.append({
		"from": _tree_basic_origin(),
		"to": focus_center,
		"position": focus_center,
		"life": 0.28,
		"duration": 0.28,
		"kind": "pulse",
		"color": tint,
		"radius": focus_radius,
		"tree_basic_attack": true,
		"target_ids": target_ids.duplicate(),
		"source_slot": -1,
		"attack_id": attack_id
	})
	manual_basic_attacks += 1
	manual_shots_hit += 1
	tree_basic_attacks += 1
	tree_basic_shots_hit += 1
	_record_event("tree_basic_fired", {"source_id": "tree", "attack_id": attack_id, "target_position": focus_center, "radius": focus_radius, "damage": damage, "crit": critical, "crit_multiplier": _crit_multiplier() if critical else 1.0, "target_ids": target_ids.duplicate()})
	_record_event("tree_basic_resolved", {"source_id": "tree", "attack_id": attack_id, "target_position": focus_center, "radius": focus_radius, "hit": true, "hit_count": target_ids.size(), "crit": critical, "target_ids": target_ids.duplicate()})
	feedback.emit("tree_focus", focus_center, focus_radius, tint)
	return true

func _manual_attack(slot: int) -> void:
	if slot < 0 or slot >= team.size() or not manual_aim_valid:
		return
	var preview: Dictionary = get_manual_aim_preview(slot)
	if not bool(preview.get("in_range", false)):
		return
	var origin: Vector2 = preview.get("origin", _manual_attack_origin(slot))
	var direction: Vector2 = preview.get("direction", manual_aim_last_direction)
	if direction.is_zero_approx():
		direction = manual_aim_last_direction
	if float(preview.get("distance", 0.0)) <= 1.0:
		return
	var definition: Dictionary = unit_defs.get(team[slot], {})
	if definition.is_empty():
		return
	manual_basic_attacks += 1
	basic_attack_counts[slot] += 1
	if str(definition.get("attack_kind", "ranged")) == "melee":
		var ward_rebuff: Dictionary = _consume_paladin_ward_rebuff(slot)
		_manual_melee_attack(slot, origin, direction, definition, ward_rebuff)
		var melee_damage: float = _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot)
		_maybe_fire_affinity_branch(slot, origin, direction, _basic_attack_range(slot), melee_damage, Color(str(definition.get("color", "e7b76d"))), true, {})
		return
	var distance: float = float(preview.get("distance", 0.0))
	if distance <= 1.0:
		return
	var tint: Color = Color(str(definition.get("color", "83e4c8")))
	var damage: float = _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot)
	var splash: float = float(preview.get("splash_radius", 0.0))
	_spawn_manual_projectile(slot, origin, direction, distance, damage, tint, splash, team[slot] == "mage", false)
	if run_progression_enabled and team[slot] == "archer":
		var branch: Dictionary = _progression_modifiers_for_slot(slot)
		var branch_interval: int = int(branch.get("branch_every_n_basic_attacks", 0))
		if branch_interval > 0 and basic_attack_counts[slot] % branch_interval == 0:
			var branch_direction: Vector2 = direction.rotated(0.11 if basic_attack_counts[slot] % 2 == 0 else -0.11)
			_spawn_manual_projectile(slot, origin, branch_direction, distance, damage * float(branch.get("branch_extra_damage_ratio", 0.0)), tint, 0.0, false, true)
			_record_event("run_branch_shot", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "target_position": manual_aim_world_position, "damage_ratio": float(branch.get("branch_extra_damage_ratio", 0.0)), "secondary_projectile": true})
	_maybe_fire_affinity_branch(slot, origin, direction, distance, damage, tint, true, {})
	feedback.emit("magic" if team[slot] == "mage" else "shot", origin, float(slot), tint)

func _spawn_manual_projectile(slot: int, origin: Vector2, direction: Vector2, distance: float, damage: float, tint: Color, splash: float, impact_zone: bool, secondary: bool) -> void:
	var endpoint: Vector2 = origin + direction.normalized() * distance
	var duration: float = maxf(0.08, distance / MANUAL_PROJECTILE_SPEED)
	var kind: String = "magic" if team[slot] == "mage" else "arrow"
	var pierce_targets: int = maxi(0, int(_combat_effect_value(slot, "basic", "pierce_targets", 0))) if not impact_zone else 0
	var dominion_pierce: Variant = _combat_effect_value(slot, "basic", "dominion_pierce", {})
	var dominion_pierce_active: bool = false
	var dominion_pierce_ratio: float = 1.0
	if dominion_pierce is Dictionary and not dominion_pierce.is_empty() and slot >= 0 and slot < basic_attack_counts.size():
		var dominion_every: int = int(dominion_pierce.get("every_nth", 0))
		if dominion_every > 0 and basic_attack_counts[slot] % dominion_every == 0:
			pierce_targets = maxi(pierce_targets, maxi(0, int(dominion_pierce.get("max_targets", 3)) - 1))
			dominion_pierce_active = true
			dominion_pierce_ratio = clampf(float(dominion_pierce.get("damage_ratio", 0.6)), 0.0, 1.0)
	effects.append({"from": origin, "to": endpoint, "life": duration, "duration": duration, "kind": kind, "color": tint, "manual_projectile": true, "manual_direction": direction.normalized(), "manual_distance": distance, "manual_travelled": 0.0, "manual_damage": damage, "manual_radius": MANUAL_PROJECTILE_RADIUS, "manual_splash": splash, "manual_impact_zone": impact_zone, "manual_secondary": secondary, "manual_hits_remaining": 1 + pierce_targets, "manual_hit_count": 0, "manual_hit_enemy_ids": [], "source_slot": slot})
	var projectile_effect: Dictionary = effects[effects.size() - 1]
	if not secondary:
		projectile_effect["manual_crit"] = _roll_basic_crit(_basic_crit_chance())
	if dominion_pierce_active:
		projectile_effect["manual_dominion_pierce"] = true
		projectile_effect["manual_pierce_ratio"] = dominion_pierce_ratio
	var dominion_root: Variant = _combat_effect_value(slot, "basic", "dominion_root_splash", {})
	if dominion_root is Dictionary and not dominion_root.is_empty():
		projectile_effect["manual_dominion_root"] = true
		projectile_effect["manual_root_duration"] = maxf(0.0, float(dominion_root.get("root_duration_s", 0.35)))
	_record_event("manual_shot_fired", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "unit": team[slot], "target_position": endpoint, "secondary_projectile": secondary, "impact_zone": impact_zone})

func _maybe_fire_affinity_branch(slot: int, origin: Vector2, direction: Vector2, distance: float, damage: float, tint: Color, manual: bool, primary: Dictionary) -> void:
	var raw_settings: Variant = _combat_effect_value(slot, "basic", "every_nth_branch_shot", {})
	if not raw_settings is Dictionary or raw_settings.is_empty() or slot < 0 or slot >= basic_attack_counts.size(): return
	var settings: Dictionary = raw_settings
	var interval: int = int(settings.get("interval", 0))
	if interval <= 0 or basic_attack_counts[slot] % interval != 0: return
	var ratio: float = maxf(0.0, float(settings.get("damage_ratio", 0.0)))
	if ratio <= 0.0: return
	if manual:
		var branch_direction: Vector2 = direction.rotated(0.14 if basic_attack_counts[slot] % 2 == 0 else -0.14)
		_spawn_manual_projectile(slot, origin, branch_direction, distance, damage * ratio, tint, 0.0, false, true)
		_record_event("affinity_branch_shot", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "damage_ratio": ratio, "secondary_projectile": true, "manual": true})
		return
	if primary.is_empty(): return
	var secondary: Dictionary = _nearest_branch_target(slot, primary)
	if int(secondary.get("id", -1)) == int(primary.get("id", -2)): return
	var secondary_position: Vector2 = _enemy_position(secondary)
	var duration: float = maxf(0.12, origin.distance_to(secondary_position) / MANUAL_PROJECTILE_SPEED)
	effects.append({"from": origin, "to": secondary_position, "life": duration, "duration": duration, "kind": "arrow", "color": tint, "splash": 0.0, "target_id": int(secondary.get("id", -1)), "damage": damage * ratio, "source_slot": slot, "secondary_projectile": true, "basic_attack": true})
	_record_event("affinity_branch_shot", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "target_id": int(secondary.get("id", -1)), "damage_ratio": ratio, "secondary_projectile": true, "manual": false})

func _manual_melee_attack(slot: int, origin: Vector2, direction: Vector2, definition: Dictionary, ward_rebuff: Dictionary = {}) -> void:
	var reach: float = _basic_attack_range(slot)
	var angle_bonus: float = clampf(float(ward_rebuff.get("sweep_half_angle_bonus_rad", 0.0)), 0.0, 0.35)
	var half_angle: float = minf(PI * 0.48, _basic_melee_half_angle(slot) + angle_bonus)
	var candidates: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0: continue
		var offset: Vector2 = _enemy_position(enemy) - origin
		if offset.length() > reach + float(enemy.get("radius", 0.0)) or offset.is_zero_approx(): continue
		if direction.dot(offset.normalized()) < cos(half_angle): continue
		candidates.append(enemy)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return origin.distance_to(_enemy_position(a)) < origin.distance_to(_enemy_position(b)))
	var max_targets: int = int(definition.get("cleave_targets", 1))
	if run_progression_enabled:
		max_targets += int(_progression_modifiers_for_slot(slot).get("cleave_targets_bonus", 0))
	var hit_count: int = 0
	var tint: Color = Color(str(definition.get("color", "e7b76d")))
	var damage: float = _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot)
	var critical: bool = _roll_basic_crit(_basic_crit_chance())
	var pushed_enemy_ids: Array[int] = []
	var push_distance: float = maxf(0.0, float(ward_rebuff.get("push_distance", 0.0)))
	for enemy: Dictionary in candidates:
		var marked_multiplier: float = 1.25 if float(enemy.get("marked", 0.0)) > 0.0 else 1.0
		_apply_basic_hit_effects(enemy, slot)
		_deal_damage(enemy, _crit_damage(damage * marked_multiplier, critical), tint, slot)
		if not ward_rebuff.is_empty() and push_distance > 0.0 and float(enemy.get("hp", 0.0)) > 0.0 and _is_common_enemy(enemy):
			_push_enemy_outward(enemy, push_distance)
			pushed_enemy_ids.append(int(enemy.get("id", -1)))
		hit_count += 1
		if hit_count >= max_targets: break
	var slash_tint: Color = tint.lightened(0.2) if not ward_rebuff.is_empty() else tint
	effects.append({"from": origin, "to": origin + direction * reach, "life": 0.22, "duration": 0.22, "kind": "slash", "color": slash_tint, "half_angle": half_angle, "ward_rebuff": not ward_rebuff.is_empty()})
	manual_shots_hit += 1 if hit_count > 0 else 0
	manual_shots_missed += 1 if hit_count == 0 else 0
	if hit_count == 0 and not enemies.is_empty(): feedback.emit("miss", origin + direction * reach, 0.0, tint)
	_record_event("manual_melee_resolved", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "direction": direction, "hit_count": hit_count, "range": reach, "half_angle": half_angle, "ward_rebuff": not ward_rebuff.is_empty(), "pushed_enemy_ids": pushed_enemy_ids})
	feedback.emit("shot", origin, float(slot), tint)

func _is_boss_enemy(enemy: Dictionary) -> bool:
	var kind: String = str(enemy.get("kind", ""))
	var definition: Dictionary = enemy_defs.get(kind, {})
	return kind == encounter_boss_id or definition.has("attacks")

func _is_common_enemy(enemy: Dictionary) -> bool:
	return not _is_boss_enemy(enemy) and str(enemy.get("kind", "")) != "elite"

func _push_enemy_outward(enemy: Dictionary, distance_delta: float) -> void:
	enemy["distance"] = minf(325.0, float(enemy.get("distance", 0.0)) + maxf(0.0, distance_delta))

func _auto_attack(slot: int) -> void:
	var definition: Dictionary = unit_defs[team[slot]]
	var nearest: Dictionary = {}
	var tree_command: bool = _is_tree_command_profile()
	var origin: Vector2 = _manual_attack_origin(slot) if tree_command else _slot_position(slot)
	if tree_command:
		nearest = _choose_tree_command_target(slot)
		if nearest.is_empty():
			_set_guardian_target(slot, -1)
			_set_guardian_state(slot, "GUARD")
			return
		_set_guardian_target(slot, int(nearest.get("id", -1)))
		_set_guardian_state(slot, "ENGAGE")
	elif deployment_mode == "assigned_posts":
		# Autonomous targeting owns the current target until its lock ends or the
		# state machine releases it; do not let attack cadence silently retarget.
		var locked_target: Dictionary = _find_enemy_by_id(int(guardian_motion[slot].get("target_id", -1)))
		if not locked_target.is_empty() and _assigned_target_is_valid(slot, locked_target):
			var locked_distance: float = origin.distance_to(_enemy_position(locked_target))
			if locked_distance <= _basic_attack_range(slot): nearest = locked_target
	else:
		var priority: float = INF
		for enemy: Dictionary in enemies:
			if float(enemy["hp"]) <= 0.0: continue
			var distance: float = origin.distance_to(_enemy_position(enemy))
			var focus_bonus: float = 55.0 if slot < mobile_target_ids.size() and int(enemy["id"]) == mobile_target_ids[slot] else 0.0
			var rank: float = distance - focus_bonus - (24.0 if int(enemy["sector"]) == defender_sectors[slot] else 0.0)
			if distance <= _basic_attack_range(slot) and rank < priority:
				priority = rank
				nearest = enemy
	if nearest.is_empty(): return
	basic_attack_counts[slot] += 1
	if tree_command:
		_record_event("guardian_basic_fired", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "definition_id": team[slot], "target_id": int(nearest.get("id", -1)), "attack_kind": str(definition.get("attack_kind", "ranged"))})
	if str(definition.get("attack_kind", "ranged")) == "melee":
		var forward: Vector2 = origin.direction_to(_enemy_position(nearest))
		var tint: Color = Color(str(definition["color"]))
		var hit_count: int = 0
		var targets: Array[Dictionary] = [nearest]
		for enemy: Dictionary in enemies:
			if int(enemy["id"]) != int(nearest["id"]): targets.append(enemy)
		if tree_command:
			targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var distance_a: float = origin.distance_to(_enemy_position(a))
				var distance_b: float = origin.distance_to(_enemy_position(b))
				if not is_equal_approx(distance_a, distance_b): return distance_a < distance_b
				return int(a.get("id", -1)) < int(b.get("id", -1)))
		var cleave_targets: int = int(definition.get("cleave_targets", 1))
		if run_progression_enabled and team[slot] == "sentinel":
			cleave_targets += int(_progression_modifiers_for_slot(slot).get("cleave_targets_bonus", 0))
		var ward_rebuff: Dictionary = _consume_paladin_ward_rebuff(slot) if tree_command and team[slot] == "sentinel" else {}
		var angle_bonus: float = clampf(float(ward_rebuff.get("sweep_half_angle_bonus_rad", 0.0)), 0.0, 0.35)
		var melee_half_angle: float = minf(PI * 0.48, _basic_melee_half_angle(slot, PI / 4.0) + angle_bonus)
		var push_distance: float = maxf(0.0, float(ward_rebuff.get("push_distance", 0.0)))
		var critical: bool = _roll_basic_crit(_basic_crit_chance())
		for enemy: Dictionary in targets:
			if float(enemy["hp"]) <= 0.0: continue
			var offset: Vector2 = _enemy_position(enemy) - origin
			var physical_reach: float = _basic_attack_range(slot) + (float(enemy.get("radius", 0.0)) if tree_command else 0.0)
			if offset.length() > physical_reach or offset.is_zero_approx() or forward.dot(offset.normalized()) < cos(melee_half_angle): continue
			var damage: float = _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot)
			_apply_basic_hit_effects(enemy, slot)
			var hp_before: float = float(enemy["hp"])
			_deal_damage(enemy, _crit_damage(damage * (1.25 if float(enemy["marked"]) > 0.0 else 1.0), critical), tint, slot)
			_record_guardian_basic_damage(slot, hp_before - float(enemy["hp"]))
			if push_distance > 0.0 and _is_common_enemy(enemy): _push_enemy_outward(enemy, push_distance)
			hit_count += 1
			if hit_count >= cleave_targets: break
		effects.append({"from": origin, "to": _enemy_position(nearest), "life": 0.22, "duration": 0.22, "kind": "slash", "color": tint, "half_angle": melee_half_angle, "ward_rebuff": not ward_rebuff.is_empty()})
		_maybe_fire_affinity_branch(slot, origin, forward, _basic_attack_range(slot), _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot), tint, false, nearest)
		feedback.emit("shot", origin, float(slot), tint)
		return
	var critical: bool = _roll_basic_crit(_basic_crit_chance())
	var duration: float = maxf(0.12, origin.distance_to(_enemy_position(nearest)) / MANUAL_PROJECTILE_SPEED)
	var kind: String = "magic" if team[slot] == "mage" else "arrow"
	var splash: float = _basic_splash_radius(slot)
	var basic_effect: Dictionary = {"from": origin, "to": _enemy_position(nearest), "life": duration, "duration": duration, "kind": kind, "color": Color(str(definition["color"])), "splash": splash, "target_id": int(nearest["id"]), "damage": _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot), "source_slot": slot, "basic_attack": true, "crit": critical}
	if tree_command and team[slot] == "mage":
		var guardian_basics: Dictionary = combat_profile_data.get("guardian_basics", {})
		basic_effect["basic_target_limit"] = maxi(1, int(guardian_basics.get("mage_max_targets", 4)))
	effects.append(basic_effect)
	if run_progression_enabled and team[slot] == "archer":
		var branch: Dictionary = _progression_modifiers_for_slot(slot)
		var branch_interval: int = int(branch.get("branch_every_n_basic_attacks", 0))
		if branch_interval > 0 and basic_attack_counts[slot] % branch_interval == 0:
			var secondary: Dictionary = _nearest_branch_target(slot, nearest)
			var extra_duration: float = maxf(0.12, origin.distance_to(_enemy_position(secondary)) / MANUAL_PROJECTILE_SPEED)
			effects.append({"from": origin, "to": _enemy_position(secondary), "life": extra_duration, "duration": extra_duration, "kind": "arrow", "color": Color(str(definition["color"])), "splash": 0.0, "target_id": int(secondary.get("id", nearest.get("id", -1))), "damage": float(definition["damage"]) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot) * float(branch.get("branch_extra_damage_ratio", 0.0)), "source_slot": slot, "secondary_projectile": true})
			_record_event("run_branch_shot", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "target_id": int(secondary.get("id", -1)), "damage_ratio": float(branch.get("branch_extra_damage_ratio", 0.0)), "secondary_projectile": true})
	_maybe_fire_affinity_branch(slot, origin, origin.direction_to(_enemy_position(nearest)), origin.distance_to(_enemy_position(nearest)), _basic_damage(slot) * _equipment_modifier(slot, "damage_multiplier") * _hero_damage_multiplier(slot), Color(str(definition["color"])), false, nearest)
	feedback.emit("magic" if kind == "magic" else "shot", origin, float(slot), Color(str(definition["color"])))

func _nearest_branch_target(slot: int, primary: Dictionary) -> Dictionary:
	var best: Dictionary = primary
	var best_distance: float = INF
	var origin: Vector2 = _manual_attack_origin(slot) if _is_tree_command_profile() else _slot_position(slot)
	for enemy: Dictionary in enemies:
		if int(enemy.get("id", -1)) == int(primary.get("id", -1)) or float(enemy.get("hp", 0.0)) <= 0.0: continue
		var distance: float = origin.distance_to(_enemy_position(enemy))
		if distance > _basic_attack_range(slot): continue
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best

func _apply_basic_hit_effects(enemy: Dictionary, slot: int) -> void:
	if float(enemy.get("hp", 0.0)) <= 0.0 or slot < 0 or slot >= roster_instances.size(): return
	var raw_root: Variant = _combat_effect_value(slot, "basic", "root_on_hit", {})
	if raw_root is Dictionary and not raw_root.is_empty():
		var root_duration: float = maxf(0.0, float(raw_root.get("duration_s", 0.6)))
		if root_duration > 0.0:
			enemy["rooted_time"] = maxf(float(enemy.get("rooted_time", 0.0)), root_duration)
			enemy["rooted_by_instance_id"] = str(roster_instances[slot].get("roster_instance_id", ""))
			enemy["root_spread_inherited"] = false
			enemy["slow_time"] = maxf(float(enemy.get("slow_time", 0.0)), root_duration)
			enemy["slow_factor"] = minf(float(enemy.get("slow_factor", 1.0)), 0.45)
	var raw_interrupt: Variant = _combat_effect_value(slot, "basic", "interrupt_windup", false)
	if not bool(raw_interrupt): return
	if str(enemy.get("action", "")) not in ["windup", "heal"] or float(enemy.get("windup", 0.0)) <= 0.0: return
	var interrupt_duration: float = 0.25
	if raw_interrupt is Dictionary: interrupt_duration = maxf(0.0, float(raw_interrupt.get("duration_s", interrupt_duration)))
	_interrupt(enemy, interrupt_duration, "amparo_basic")

func _update_effects(dt: float) -> void:
	for effect: Dictionary in effects:
		effect["life"] = float(effect["life"]) - dt
		if bool(effect.get("manual_projectile", false)):
			_update_manual_projectile(effect, dt)
			continue
		if not effect.has("target_id"): continue
		var target: Dictionary = {}
		for enemy: Dictionary in enemies:
			if int(enemy["id"]) == int(effect["target_id"]) and float(enemy["hp"]) > 0.0:
				target = enemy
				break
		if target.is_empty():
			effect["life"] = 0.0
			continue
		effect["to"] = _enemy_position(target)
		if float(effect["life"]) <= 0.0:
			var impact: Vector2 = effect["to"]
			var impact_targets: Array[Dictionary] = []
			for enemy: Dictionary in enemies:
				if float(enemy.get("hp", 0.0)) <= 0.0:
					continue
				if int(enemy["id"]) == int(target["id"]) or (float(effect["splash"]) > 0.0 and impact.distance_to(_enemy_position(enemy)) <= float(effect["splash"])):
					impact_targets.append(enemy)
			var target_limit: int = int(effect.get("basic_target_limit", 0))
			if target_limit > 0 and impact_targets.size() > target_limit:
				impact_targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					var distance_a: float = impact.distance_to(_enemy_position(a))
					var distance_b: float = impact.distance_to(_enemy_position(b))
					if not is_equal_approx(distance_a, distance_b): return distance_a < distance_b
					return int(a.get("id", -1)) < int(b.get("id", -1)))
				impact_targets.resize(target_limit)
			var resolved_target_ids: Array[int] = []
			for impact_enemy: Dictionary in impact_targets:
				var enemy: Dictionary = impact_enemy
				resolved_target_ids.append(int(enemy["id"]))
				var hp_before: float = float(enemy["hp"])
				var impact_damage: float = float(effect["damage"]) * (1.25 if float(enemy["marked"]) > 0.0 else 1.0)
				if bool(effect.get("basic_attack", false)): impact_damage = _crit_damage(impact_damage, bool(effect.get("crit", false)))
				if bool(effect.get("basic_attack", false)): _apply_basic_hit_effects(enemy, int(effect.get("source_slot", -1)))
				_deal_damage(enemy, impact_damage, effect["color"], int(effect.get("source_slot", -1)))
				if bool(effect.get("basic_attack", false)):
					_record_guardian_basic_damage(int(effect.get("source_slot", -1)), hp_before - float(enemy["hp"]))
				if str(effect.get("origin", "")) == "tree":
					tree_damage_real += maxf(0.0, hp_before - float(enemy["hp"]))
				elif str(effect.get("origin", "")) == "addon":
					addon_damage_real += maxf(0.0, hp_before - float(enemy["hp"]))
					if float(enemy["hp"]) > 0.0 and float(effect.get("slow_duration", 0.0)) > 0.0:
						enemy["slow_time"] = maxf(float(enemy["slow_time"]), float(effect["slow_duration"]))
						enemy["slow_factor"] = minf(float(enemy.get("slow_factor", 1.0)), float(effect.get("slow_factor", 1.0)))
			if target_limit > 0:
				effect["basic_hit_target_ids"] = resolved_target_ids.duplicate()
				var source_slot: int = int(effect.get("source_slot", -1))
				var source_id: String = str(roster_instances[source_slot].get("roster_instance_id", "")) if source_slot >= 0 and source_slot < roster_instances.size() else ""
				_record_event("guardian_basic_resolved", {"roster_instance_id": source_id, "definition_id": team[source_slot] if source_slot >= 0 and source_slot < team.size() else "", "target_id": int(effect.get("target_id", -1)), "target_ids": resolved_target_ids.duplicate(), "hit_count": resolved_target_ids.size(), "target_limit": target_limit, "impact_position": impact, "splash_radius": float(effect.get("splash", 0.0))})
	effects = effects.filter(func(effect: Dictionary) -> bool: return float(effect["life"]) > 0.0)
	_remove_dead()

func _update_manual_projectile(effect: Dictionary, dt: float) -> void:
	var total_distance: float = maxf(0.0, float(effect.get("manual_distance", 0.0)))
	var travelled: float = float(effect.get("manual_travelled", 0.0))
	var direction: Vector2 = effect.get("manual_direction", Vector2.RIGHT)
	var projectile_speed: float = maxf(1.0, float(effect.get("manual_projectile_speed", MANUAL_PROJECTILE_SPEED)))
	var next_travelled: float = minf(total_distance, travelled + projectile_speed * dt)
	var from_position: Vector2 = effect.get("from", CENTER) + direction * travelled
	var to_position: Vector2 = effect.get("from", CENTER) + direction * next_travelled
	effect["manual_travelled"] = next_travelled
	if bool(effect.get("manual_impact_zone", false)):
		if next_travelled >= total_distance:
			_resolve_manual_projectile_impact(effect, to_position, -1)
			_finish_manual_projectile(effect)
			effect["life"] = 0.0
		return
	var segment: Vector2 = to_position - from_position
	var segment_length_squared: float = segment.length_squared()
	var contacts: Array[Dictionary] = []
	var hit_enemy_ids: Array = effect.get("manual_hit_enemy_ids", [])
	for enemy: Dictionary in enemies:
		var enemy_id: int = int(enemy.get("id", -1))
		if float(enemy.get("hp", 0.0)) <= 0.0 or enemy_id in hit_enemy_ids: continue
		var enemy_position: Vector2 = _enemy_position(enemy)
		var along: float = 0.0 if segment_length_squared <= 0.0001 else clampf((enemy_position - from_position).dot(segment) / segment_length_squared, 0.0, 1.0)
		var closest: Vector2 = from_position + segment * along
		var collision_radius: float = float(effect.get("manual_radius", MANUAL_PROJECTILE_RADIUS)) + float(enemy.get("radius", 0.0))
		if closest.distance_squared_to(enemy_position) <= collision_radius * collision_radius:
			contacts.append({"enemy_id": enemy_id, "position": closest, "along": along})
	contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("along", 0.0)) < float(b.get("along", 0.0)))
	for contact: Dictionary in contacts:
		if int(effect.get("manual_hits_remaining", 1)) <= 0: break
		var contact_enemy_id: int = int(contact.get("enemy_id", -1))
		var resolved_enemy_ids: Array = effect.get("manual_hit_enemy_ids", [])
		if contact_enemy_id in resolved_enemy_ids: continue
		_resolve_manual_projectile_impact(effect, contact.get("position", to_position), contact_enemy_id)
		effect["manual_hits_remaining"] = int(effect.get("manual_hits_remaining", 1)) - 1
	if int(effect.get("manual_hits_remaining", 1)) <= 0 or next_travelled >= total_distance:
		_finish_manual_projectile(effect)
		effect["life"] = 0.0

func _resolve_manual_projectile_impact(effect: Dictionary, impact: Vector2, direct_enemy_id: int) -> void:
	var source_slot: int = int(effect.get("source_slot", -1))
	var splash: float = maxf(0.0, float(effect.get("manual_splash", 0.0)))
	var hit_enemy_ids: Array = effect.get("manual_hit_enemy_ids", [])
	var critical: bool = bool(effect.get("manual_crit", false))
	var hits: int = 0
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0: continue
		var enemy_id: int = int(enemy.get("id", -1))
		if enemy_id in hit_enemy_ids: continue
		var in_direct_hit: bool = enemy_id == direct_enemy_id
		var in_impact_zone: bool = bool(effect.get("manual_impact_zone", false)) and impact.distance_to(_enemy_position(enemy)) <= splash + float(enemy.get("radius", 0.0))
		var in_splash: bool = splash > 0.0 and impact.distance_to(_enemy_position(enemy)) <= splash + float(enemy.get("radius", 0.0))
		if not in_direct_hit and not in_impact_zone and not in_splash: continue
		var marked_multiplier: float = 1.25 if float(enemy.get("marked", 0.0)) > 0.0 else 1.0
		var pierce_multiplier: float = 1.0
		if bool(effect.get("manual_dominion_pierce", false)) and int(effect.get("manual_hit_count", 0)) > 0:
			pierce_multiplier = clampf(float(effect.get("manual_pierce_ratio", 1.0)), 0.0, 1.0)
		var hp_before: float = float(enemy.get("hp", 0.0))
		_apply_basic_hit_effects(enemy, source_slot)
		if pierce_multiplier < 1.0:
			dominion_pierce_hits += 1
		_deal_damage(enemy, _crit_damage(float(effect.get("manual_damage", 0.0)) * marked_multiplier * pierce_multiplier, critical), effect.get("color", Color.WHITE), source_slot)
		if bool(effect.get("manual_dominion_root", false)) and (in_splash or in_impact_zone):
			var dominion_root_duration: float = maxf(0.0, float(effect.get("manual_root_duration", 0.0)))
			if dominion_root_duration > 0.0 and float(enemy.get("hp", 0.0)) > 0.0:
				enemy["rooted_time"] = maxf(float(enemy.get("rooted_time", 0.0)), dominion_root_duration)
				enemy["slow_time"] = maxf(float(enemy.get("slow_time", 0.0)), dominion_root_duration)
				enemy["slow_factor"] = minf(float(enemy.get("slow_factor", 1.0)), 0.45)
				dominion_root_applications += 1
		if bool(effect.get("tree_basic_attack", false)):
			tree_basic_damage_real += maxf(0.0, hp_before - float(enemy.get("hp", 0.0)))
		hit_enemy_ids.append(enemy_id)
		hits += 1
	effect["manual_hit_enemy_ids"] = hit_enemy_ids
	effect["manual_hit_count"] = int(effect.get("manual_hit_count", 0)) + hits

func _finish_manual_projectile(effect: Dictionary) -> void:
	if bool(effect.get("manual_projectile_resolved", false)): return
	effect["manual_projectile_resolved"] = true
	var source_slot: int = int(effect.get("source_slot", -1))
	var source_id: String = str(roster_instances[source_slot].get("roster_instance_id", "")) if source_slot >= 0 and source_slot < roster_instances.size() else ""
	var hit_count: int = int(effect.get("manual_hit_count", 0))
	var is_tree_basic: bool = bool(effect.get("tree_basic_attack", false))
	if hit_count > 0: manual_shots_hit += 1
	else:
		manual_shots_missed += 1
		if not enemies.is_empty() and not bool(effect.get("manual_secondary", false)):
			feedback.emit("miss", effect.get("to", CENTER), 0.0, effect.get("color", Color.WHITE))
	if is_tree_basic:
		if hit_count > 0: tree_basic_shots_hit += 1
		else: tree_basic_shots_missed += 1
		_record_event("tree_basic_resolved", {"source_id": "tree", "attack_id": str(effect.get("attack_id", "attack:tree:basic")), "target_position": effect.get("to", CENTER), "hit": hit_count > 0, "hit_count": hit_count, "target_ids": effect.get("manual_hit_enemy_ids", []).duplicate()})
	else:
		_record_event("manual_shot_resolved", {"roster_instance_id": source_id, "target_position": effect.get("to", CENTER), "target_id": -1, "hit": hit_count > 0, "hit_count": hit_count, "crit": bool(effect.get("manual_crit", false)), "target_ids": effect.get("manual_hit_enemy_ids", []).duplicate(), "secondary_projectile": bool(effect.get("manual_secondary", false)), "impact_zone": bool(effect.get("manual_impact_zone", false)), "pierced": hit_count > 1})

func _deal_damage(enemy: Dictionary, damage: float, tint: Color, source_slot: int = -1) -> void:
	if float(enemy["hp"]) <= 0.0: return
	if run_progression_enabled and source_slot >= 0 and source_slot < team.size() and team[source_slot] == "mage" and float(enemy.get("slow_time", 0.0)) > 0.0:
		damage *= float(_progression_modifiers_for_slot(source_slot).get("slow_target_damage_multiplier", 1.0))
	var exposed_multiplier: float = 1.0
	var enemy_kind: String = str(enemy.get("kind", ""))
	if enemy_kind in ["brute", "elite", encounter_boss_id] and float(enemy.get("exposed_time", 0.0)) > 0.0:
		exposed_multiplier = float(enemy_defs.get(enemy_kind, {}).get("exposed_damage_multiplier", BRUTE_EXPOSED_DAMAGE_MULTIPLIER))
	var actual_damage: float = damage * exposed_multiplier
	var hp_before: float = float(enemy["hp"])
	enemy["hp"] = maxf(0.0, hp_before - actual_damage)
	damage_useful += hp_before - float(enemy["hp"])
	enemy["hit"] = 0.12
	feedback.emit("hit", _enemy_position(enemy), hp_before - float(enemy["hp"]), tint)

func _record_guardian_basic_damage(slot: int, amount: float) -> void:
	if not _is_tree_command_profile() or slot < 0 or slot >= guardian_basic_damage_real.size(): return
	guardian_basic_damage_real[slot] += maxf(0.0, amount)

func _interrupt(enemy: Dictionary, duration: float, source: String = "control") -> void:
	if float(enemy["hp"]) <= 0.0: return
	var is_boss: bool = str(enemy.get("kind", "")) == encounter_boss_id
	var basic_interrupt: bool = source == "amparo_basic"
	if is_boss and basic_interrupt and float(enemy.get("basic_interrupt_immunity", 0.0)) > 0.0:
		# Una interrupción oportuna sigue cortando el ataque actual, pero el jefe
		# conserva una ventana para iniciar y completar el siguiente.
		_record_event("interruption", {"enemy_id": int(enemy.get("id", -1)), "kind": str(enemy.get("kind", "unknown")), "source": source, "confirmed": false, "reason": "boss_interrupt_window"})
		return
	var confirmed: bool = str(enemy["action"]) in ["windup", "heal"] and float(enemy["windup"]) > 0.0 and float(enemy["stun_time"]) <= 0.0
	if confirmed: _resolve_enemy_threat(enemy, "interrupted")
	enemy["action"] = "recover"
	enemy["recover"] = 0.8 if (confirmed and is_boss and basic_interrupt) else (2.0 if confirmed else 0.7)
	enemy["windup"] = 0.0
	if confirmed and is_boss and basic_interrupt:
		var boss_window: float = maxf(0.5, float(enemy_defs.get(encounter_boss_id, {}).get("basic_interrupt_window_s", 2.6)))
		enemy["basic_interrupt_immunity"] = boss_window
		_record_event("boss_basic_interrupt_window", {"enemy_id": int(enemy.get("id", -1)), "window_s": snappedf(boss_window, 0.01)})
	var applied_duration: float = duration
	if str(enemy.get("kind", "")) == encounter_boss_id:
		# Resistencia progresiva y expirable: evita cancelar al jefe para siempre sin volverlo inmune.
		var boss_definition: Dictionary = enemy_defs.get(encounter_boss_id, {})
		var base_resistance: float = clampf(float(boss_definition.get("control_resistance", 0.35)), 0.0, 0.9)
		var max_resistance: float = clampf(float(boss_definition.get("control_resistance_max", 0.75)), base_resistance, 0.95)
		var step: float = maxf(0.0, float(boss_definition.get("control_resistance_step", 0.2)))
		var stacks: int = int(enemy.get("control_stacks", 0))
		var resistance: float = minf(max_resistance, base_resistance + step * float(stacks))
		applied_duration = maxf(0.15, duration * (1.0 - resistance))
		enemy["control_stacks"] = stacks + 1
		enemy["control_resistance"] = resistance
		enemy["control_reset_timer"] = maxf(1.0, float(boss_definition.get("control_resistance_reset_s", 5.0)))
		_record_event("boss_control_resisted", {"enemy_id": int(enemy.get("id", -1)), "stacks": stacks + 1, "resistance": snappedf(resistance, 0.01), "duration_s": snappedf(applied_duration, 0.01)})
		feedback.emit("resist", _enemy_position(enemy), resistance, Color("d9b6e8"))
	enemy["stun_time"] = applied_duration
	if confirmed:
		interrupts_confirmed += 1
		_record_event("interruption", {"enemy_id": int(enemy.get("id", -1)), "kind": str(enemy.get("kind", "unknown")), "source": source, "confirmed": true})
		if str(enemy.get("kind", "")) in ["brute", "elite"] or str(enemy.get("kind", "")) == encounter_boss_id:
			var exposed_definition: Dictionary = enemy_defs.get(str(enemy.get("kind", "")), {})
			var exposure_duration: float = float(exposed_definition.get("exposed_duration", BRUTE_EXPOSED_DURATION))
			enemy["exposed_time"] = exposure_duration
			enemy["exposed_duration"] = exposure_duration
			enemy["exposed_source"] = source
			_record_event("exposed", {"enemy_id": int(enemy.get("id", -1)), "kind": str(enemy.get("kind", "")), "duration_s": exposure_duration, "damage_multiplier": float(exposed_definition.get("exposed_damage_multiplier", BRUTE_EXPOSED_DAMAGE_MULTIPLIER))})
		feedback.emit("interrupt", _enemy_position(enemy), duration, Color("ead8a5"))
		_apply_affinity_tree_barrier()
	else:
		_record_event("interruption", {"enemy_id": int(enemy.get("id", -1)), "kind": str(enemy.get("kind", "unknown")), "source": source, "confirmed": false})

func _apply_affinity_tree_barrier() -> void:
	if not run_progression_enabled or affinity_barrier_cooldown_remaining > 0.0 or roster_instances.is_empty(): return
	var effect: Variant = _combat_effect_value(0, "interrupt", "tree_barrier", {})
	if not effect is Dictionary or effect.is_empty(): return
	var amount: float = maxf(0.0, float(effect.get("amount", 0.0))) + float(_combat_effect_value_for_squad("tree", "barrier", 0.0))
	var dominion: Dictionary = _affinity_dominion_effect("dominion_barrier")
	if not dominion.is_empty():
		amount *= maxf(1.0, float(dominion.get("barrier_multiplier", 1.0)))
	if amount <= 0.0: return
	var duration: float = maxf(0.1, float(effect.get("duration_s", 4.0)))
	var cooldown: float = maxf(0.1, float(effect.get("cooldown_s", 12.0)))
	run_barrier_hp = maxf(run_barrier_hp, amount)
	if not dominion.is_empty() and _any_guardian_guarding():
		run_barrier_hp = maxf(run_barrier_hp, maxf(0.0, float(dominion.get("barrier_floor", 0.0))))
	run_barrier_remaining = maxf(run_barrier_remaining, duration)
	affinity_barrier_cooldown_remaining = cooldown
	if not dominion.is_empty():
		dominion_barrier_grants += 1
	feedback.emit("skill", CENTER, run_barrier_hp, Color("9ed5b1"))
	_record_event("affinity_tree_barrier", {"barrier_hp": snappedf(run_barrier_hp, 0.001), "remaining_s": snappedf(run_barrier_remaining, 0.001), "cooldown_s": cooldown})

func _affinity_dominion_effect(stat: String) -> Dictionary:
	for effect: Dictionary in affinity_effects:
		if int(effect.get("threshold", 0)) < 6: continue
		if str(effect.get("stat", "")) != stat: continue
		var value: Variant = effect.get("value", {})
		if value is Dictionary: return value
	return {}

func _affinity_barrier_floor() -> float:
	var dominion: Dictionary = _affinity_dominion_effect("dominion_barrier")
	if dominion.is_empty(): return 0.0
	return maxf(0.0, float(dominion.get("barrier_floor", 0.0)))

func _any_guardian_guarding() -> bool:
	for slot: int in range(roster_instances.size()):
		if slot >= team.size() or team[slot] != "sentinel": continue
		if slot >= guardian_guard.size() or guardian_guard[slot] <= 0.0: continue
		if _guardian_is_retreating(slot): continue
		return true
	return false

func _remove_dead() -> void:
	for index: int in range(enemies.size() - 1, -1, -1):
		if float(enemies[index]["hp"]) <= 0.0:
			var dead_enemy: Dictionary = enemies[index]
			_resolve_enemy_threat(dead_enemy, "killed")
			var dead_id: int = int(enemies[index]["id"])
			var death_position: Vector2 = _enemy_position(dead_enemy)
			if run_progression_enabled and progression != null:
				var xp_amount: int = int(round(float(_xp_for_enemy_kind(str(dead_enemy.get("kind", "")))) * float(dead_enemy.get("xp_mult", 1.0))))
				if progression.gain_xp(dead_id, xp_amount):
					feedback.emit("xp", death_position, float(xp_amount), Color("d9df8c"))
					_record_event("run_xp_gained", {"enemy_id": dead_id, "kind": str(dead_enemy.get("kind", "")), "amount": xp_amount})
			_trigger_roots_death_slow(dead_enemy, death_position)
			feedback.emit("death", death_position, 0.0, enemies[index]["color"])
			enemies.remove_at(index)
			for slot: int in range(mobile_target_ids.size()):
				if mobile_target_ids[slot] != dead_id: continue
				mobile_target_ids[slot] = -1
				if slot >= guardian_motion.size(): continue
				guardian_motion[slot]["target_id"] = -1
				guardian_motion[slot]["target_lock"] = 0.0
				guardian_motion[slot]["stalled_elapsed"] = 0.0
				if deployment_mode == "assigned_posts":
					guardian_target_changed.emit(str(roster_instances[slot].get("roster_instance_id", "")), -1)
					_record_event("guardian_target_changed", {"roster_instance_id": str(roster_instances[slot].get("roster_instance_id", "")), "combat_entity_id": int(roster_instances[slot].get("combat_entity_id", -1)), "post_id": str(roster_instances[slot].get("post_id", "")), "from_target_id": dead_id, "target_id": -1, "reason": "enemy_dead"})
					_set_guardian_state(slot, "ACQUIRE")
			for slot: int in range(guardian_block_ids.size()):
				for block_index: int in range(guardian_block_ids[slot].size()):
					if int(guardian_block_ids[slot][block_index]) == dead_id: guardian_block_ids[slot][block_index] = -1
			kills += 1
			if bool(dead_enemy.get("elite_variant", false)): elite_variant_kills += 1
			if continuous_encounter and str(dead_enemy.get("kind", "")) == encounter_boss_id:
				boss_defeated = true
				boss_kills += 1
				_complete_continuous_chapter(int(dead_enemy.get("wave_id", run_wave_index)))
				_record_event("boss_defeated", {"enemy_id": dead_id, "encounter_id": encounter_id, "time_s": snappedf(elapsed, 0.001), "chapter": int(dead_enemy.get("wave_id", run_wave_index))})
				feedback.emit("boss_defeated", death_position, 1.0, Color("e7d38e"))

func _xp_for_enemy_kind(enemy_kind: String) -> int:
	if enemy_kind == encounter_boss_id and continuous_encounter:
		return 0
	match enemy_kind:
		"sprout": return 1
		"runner": return 2
		"brute": return 5
		"shaman": return 4
		"elite": return 8
		_: return 0

func _trigger_roots_death_slow(dead_enemy: Dictionary, death_position: Vector2) -> void:
	if float(dead_enemy.get("rooted_time", 0.0)) <= 0.0 or bool(dead_enemy.get("root_spread_inherited", false)): return
	var source_id: String = str(dead_enemy.get("rooted_by_instance_id", ""))
	var source_slot: int = -1
	for slot: int in range(roster_instances.size()):
		if str(roster_instances[slot].get("roster_instance_id", "")) == source_id:
			source_slot = slot
			break
	var modifiers: Dictionary = _progression_modifiers(source_id)
	var evolution: Dictionary = modifiers.get("roots_death_slow", {})
	var raw_spread: Variant = _combat_effect_value(source_slot, "enemy_death", "root_spread", {})
	var spread: Dictionary = raw_spread if raw_spread is Dictionary else {}
	if evolution.is_empty() and spread.is_empty(): return
	var radius: float = float(spread.get("radius", evolution.get("radius", 60.0)))
	var max_targets: int = maxi(1, int(spread.get("max_targets", 1)))
	var duration: float = float(spread.get("root_duration_s", spread.get("duration_s", evolution.get("duration_s", 2.0))))
	var recursive: bool = bool(spread.get("recursive", false))
	var candidates: Array[Dictionary] = []
	for candidate: Dictionary in enemies:
		if int(candidate.get("id", -1)) == int(dead_enemy.get("id", -1)) or float(candidate.get("hp", 0.0)) <= 0.0: continue
		var distance: float = death_position.distance_to(_enemy_position(candidate))
		if distance > radius: continue
		candidates.append({"enemy": candidate, "distance": distance})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a.get("distance", 0.0)), float(b.get("distance", 0.0))): return float(a.get("distance", 0.0)) < float(b.get("distance", 0.0))
		return int(a.get("enemy", {}).get("id", -1)) < int(b.get("enemy", {}).get("id", -1)))
	var affected_ids: Array[int] = []
	for candidate_record: Dictionary in candidates:
		if affected_ids.size() >= max_targets: break
		var candidate: Dictionary = candidate_record.get("enemy", {})
		candidate["slow_time"] = maxf(float(candidate.get("slow_time", 0.0)), duration)
		candidate["slow_factor"] = minf(float(candidate.get("slow_factor", 1.0)), 0.45)
		if not spread.is_empty() and duration > 0.0:
			candidate["rooted_time"] = maxf(float(candidate.get("rooted_time", 0.0)), duration)
			candidate["rooted_by_instance_id"] = source_id
			candidate["root_spread_inherited"] = not recursive
		affected_ids.append(int(candidate.get("id", -1)))
	if affected_ids.is_empty(): return
	_record_event("roots_death_slow", {"source_instance_id": source_id, "from_enemy_id": int(dead_enemy.get("id", -1)), "target_enemy_ids": affected_ids, "duration_s": duration, "radius": radius, "recursive": recursive})

func _enemy_threat(enemy: Dictionary) -> float:
	var active: bool = float(enemy.get("stun_time", 0.0)) <= 0.0
	var action_bonus: float = 0.0
	if active and str(enemy["action"]) == "heal": action_bonus = 150.0
	elif active and str(enemy["action"]) == "windup": action_bonus = 120.0
	var breach_bonus: float = 65.0 if rings[int(enemy["sector"])] <= 0.0 else 0.0
	return action_bonus + breach_bonus + maxf(0.0, 315.0 - float(enemy["distance"])) * 0.55 + float(enemy["hp"]) * 0.15

func _cooldown_indices_for_guardian(slot: int) -> Array[int]:
	var result: Array[int] = []
	for index: int in range(cooldown_bindings.size()):
		if int(cooldown_bindings[index].get("guardian_slot", -1)) == slot: result.append(index)
	return result

func _binding_for_cooldown_index(index: int) -> Dictionary:
	return cooldown_bindings[index] if index >= 0 and index < cooldown_bindings.size() else {}

func _select_skill_target(index: int) -> Dictionary:
	var selection: Dictionary = {"kind": "", "position": CENTER, "label": "Sin objetivo útil", "valid": false, "radius": 0.0, "sector": -1, "target_ids": []}
	var binding: Dictionary = _binding_for_cooldown_index(index)
	if binding.is_empty(): return selection
	var slot: int = int(binding["guardian_slot"])
	var skill: Dictionary = _ability_by_id(team[slot], str(binding["ability_id"]))
	var kind: String = str(skill["kind"])
	var modifiers: Dictionary = _progression_modifiers_for_slot(slot)
	var volley_evolution: Dictionary = modifiers.get("volley_evolution", {})
	var area_radius: float = 75.0
	if run_progression_enabled and kind == "volley":
		area_radius *= float(modifiers.get("volley_radius_multiplier", 1.0))
	area_radius = float(_ability_effect_value(slot, str(binding.get("ability_id", "")), "radius", area_radius))
	selection["kind"] = kind
	if kind == "mend":
		if core < core_max:
			selection.merge({"position": CENTER, "label": L10nScript.t("Árbol herido") if defense_mode == "tree" else L10nScript.t("Cristal herido"), "valid": true}, true)
			return selection
		var paladin_slot: int = team.find("sentinel")
		if paladin_slot >= 0 and not _guardian_is_retreating(paladin_slot) and guardian_guard[paladin_slot] < _paladin_guard_max(paladin_slot):
			selection.merge({"position": _slot_position(paladin_slot), "label": L10nScript.t("Guardia del paladín"), "valid": true, "guardian_slot": paladin_slot}, true)
			return selection
		var most_missing: float = 0.0
		for side: int in range(4):
			var missing: float = ring_max[side] - rings[side]
			if rings[side] > 0.0 and missing > most_missing:
				most_missing = missing
				selection.merge({"sector": side, "position": CENTER + Vector2.from_angle(side * PI / 2.0 - PI / 2.0) * RING_RADIUS, "label": L10nScript.t("Muralla más dañada"), "valid": true}, true)
		return selection
	if kind == "ward":
		var pressure: Array[float] = [0.0, 0.0, 0.0, 0.0]
		var ability_duration: float = float(_ability_effect_value(slot, str(binding.get("ability_id", "")), "duration", float(skill["duration"])))
		var duration: float = ability_duration + (2.0 if int(talents.get(team[slot], 0)) == 0 else 0.0)
		for enemy: Dictionary in enemies:
			if float(enemy["hp"]) <= 0.0 or str(enemy["action"]) == "heal": continue
			var side: int = int(enemy["sector"])
			if shields[side] > 0.5: continue
			var blocked: bool = int(enemy.get("blocked_by", -1)) >= 0
			var eta: float = 0.0
			if blocked:
				var next_windup: float = float(enemy["windup"]) if str(enemy["action"]) == "windup" else float(enemy_defs[str(enemy["kind"])]["windup"])
				var recovery: float = float(enemy["recover"]) if str(enemy["action"]) == "recover" else 0.0
				eta = next_windup + recovery + float(enemy["stun_time"])
			else:
				var target_radius: float = RING_RADIUS if rings[side] > 0.0 else 38.0
				var speed: float = float(enemy["speed"]) * (0.45 if float(enemy["slow_time"]) > 0.0 else 1.0)
				var travel: float = maxf(0.0, float(enemy["distance"]) - target_radius - 12.0) / maxf(1.0, speed)
				var windup: float = float(enemy["windup"]) if str(enemy["action"]) == "windup" else float(enemy_defs[str(enemy["kind"])]["windup"])
				var sector_recovery: float = float(enemy["recover"]) if str(enemy["action"]) == "recover" else 0.0
				eta = travel + windup + sector_recovery + float(enemy["stun_time"])
			if eta <= duration:
				pressure[side] += float(enemy["damage"]) / (0.5 + eta) * (1.5 if rings[side] <= 0.0 else 1.0)
		var highest: float = 0.0
		var highest_sector: int = -1
		for side: int in range(4):
			if pressure[side] > highest:
				highest = pressure[side]
				highest_sector = side
		if highest_sector >= 0:
			selection.merge({"sector": highest_sector, "position": CENTER + Vector2.from_angle(highest_sector * PI / 2.0 - PI / 2.0) * (RING_RADIUS if rings[highest_sector] > 0.0 else 38.0), "label": L10nScript.t("Impacto inminente"), "valid": true}, true)
			var perfect_target: Dictionary = _perfect_ward_target(highest_sector)
			if not perfect_target.is_empty():
				selection["label"] = L10nScript.t("Golpe listo · Amparo perfecto")
				selection["perfect_enemy_id"] = int(perfect_target["id"])
		return selection
	var best_score: float = -INF
	var best_id: int = 2147483647
	for candidate: Dictionary in enemies:
		if float(candidate["hp"]) <= 0.0: continue
		var point: Vector2 = _enemy_position(candidate)
		var ids: Array[int] = []
		var score: float = 0.0
		if kind == "piercing":
			ids.append(int(candidate["id"]))
			score = _enemy_threat(candidate) + maxf(0.0, 315.0 - float(candidate["distance"])) * 0.02
		else:
			for enemy: Dictionary in enemies:
				if float(enemy["hp"]) <= 0.0 or point.distance_to(_enemy_position(enemy)) > area_radius: continue
				ids.append(int(enemy["id"]))
				var useful_damage: float = minf(float(enemy["hp"]), float(skill.get("damage", 0.0)) * (1.6 if kind == "burst" and float(enemy["slow_time"]) > 0.0 else 1.0))
				if run_progression_enabled and team[slot] == "mage" and float(enemy.get("slow_time", 0.0)) > 0.0:
					useful_damage *= float(modifiers.get("slow_target_damage_multiplier", 1.0))
				score += useful_damage + _enemy_threat(enemy) * (0.5 if kind == "roots" else 0.08)
				if kind == "roots" and float(enemy["slow_time"]) <= 0.0: score += 15.0
				score += maxf(0.0, 315.0 - float(enemy["distance"])) * 0.02
		if kind == "volley" and not volley_evolution.is_empty():
			var projectile_limit: int = int(volley_evolution.get("max_projectiles", 3))
			while ids.size() > projectile_limit:
				var farthest_index: int = 0
				var farthest_distance: float = -1.0
				for ids_index: int in range(ids.size()):
					var current_enemy: Dictionary = _find_enemy_by_id(ids[ids_index])
					var current_distance: float = point.distance_to(_enemy_position(current_enemy)) if not current_enemy.is_empty() else INF
					if current_distance > farthest_distance:
						farthest_distance = current_distance
						farthest_index = ids_index
				ids.remove_at(farthest_index)
		var candidate_id: int = int(candidate["id"])
		if score > best_score + 0.0001 or (is_equal_approx(score, best_score) and candidate_id < best_id):
			best_score = score
			best_id = candidate_id
			var label: String = L10nScript.t("%s · amenaza prioritaria") % str(enemy_defs[str(candidate["kind"])].get("name", candidate["kind"])) if kind == "piercing" else (L10nScript.t("1 enemigo") if ids.size() == 1 else L10nScript.t("%d enemigos agrupados") % ids.size())
			if kind in ["roots", "piercing"]:
				for affected: Dictionary in enemies:
					if int(affected["id"]) not in ids or float(affected["hp"]) <= 0.0 or float(affected["stun_time"]) > 0.0: continue
					if str(affected["action"]) == "heal":
						label = L10nScript.t("Chamán canaliza · interrumpe")
						break
					if str(affected["action"]) == "windup" and str(affected["kind"]) == "brute": label = L10nScript.t("Demoledor prepara golpe · corta o protege")
			selection.merge({"position": point, "label": label, "valid": true, "radius": 0.0 if kind == "piercing" else area_radius, "target_ids": ids}, true)
	return selection

func _selection_is_still_valid(selection: Dictionary) -> bool:
	if not bool(selection.get("valid", false)):
		return false
	var target_ids: Variant = selection.get("target_ids", [])
	if target_ids is Array and not target_ids.is_empty():
		for target_id: Variant in target_ids:
			for enemy: Dictionary in enemies:
				if int(enemy.get("id", -1)) == int(target_id) and float(enemy.get("hp", 0.0)) > 0.0:
					return true
		return false
	if str(selection.get("kind", "")) == "mend":
		var guardian_slot: int = int(selection.get("guardian_slot", -1))
		var sector: int = int(selection.get("sector", -1))
		if guardian_slot >= 0:
			return guardian_slot < guardian_guard.size() and not _guardian_is_retreating(guardian_slot) and guardian_guard[guardian_slot] < _paladin_guard_max(guardian_slot)
		if sector >= 0:
			return sector < rings.size() and rings[sector] > 0.0 and rings[sector] < ring_max[sector]
		return core < core_max
	if str(selection.get("kind", "")) == "ward":
		var side: int = int(selection.get("sector", -1))
		return side >= 0 and side < shields.size() and shields[side] <= 0.5
	return true

func _perfect_ward_target(side: int) -> Dictionary:
	var best: Dictionary = {}
	var best_remaining: float = INF
	var best_id: int = 2147483647
	for enemy: Dictionary in enemies:
		if int(enemy.get("sector", -1)) != side or float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if str(enemy.get("kind", "")) != "brute" or str(enemy.get("action", "")) != "windup" or not bool(enemy.get("threat_active", false)):
			continue
		var remaining: float = float(enemy.get("windup", INF))
		var enemy_id: int = int(enemy.get("id", -1))
		if remaining < 0.0 or remaining > PERFECT_WARD_WINDOW:
			continue
		if remaining < best_remaining - 0.0001 or (is_equal_approx(remaining, best_remaining) and enemy_id < best_id):
			best = enemy
			best_remaining = remaining
			best_id = enemy_id
	return best

func _refresh_skill_targets(dt: float, force: bool = false) -> void:
	if skill_target_cache.size() != cooldowns.size():
		skill_target_cache.clear()
		skill_target_locks.clear()
		for index: int in range(cooldowns.size()):
			skill_target_cache.append({})
			skill_target_locks.append(0.0)
	for index: int in range(cooldowns.size()):
		skill_target_locks[index] = maxf(0.0, skill_target_locks[index] - dt)
		var current: Dictionary = skill_target_cache[index]
		if force or skill_target_locks[index] <= 0.0 or not _selection_is_still_valid(current):
			skill_target_cache[index] = _select_skill_target(index)
			skill_target_locks[index] = 0.15

func _status_skill_target(index: int) -> Dictionary:
	# Status is emitted often and must agree with the existing short-lived target cache.
	# Casting still recomputes its selection, so a vanished target never receives damage.
	if index >= 0 and index < skill_target_cache.size():
		var cached: Dictionary = skill_target_cache[index]
		if _selection_is_still_valid(cached): return cached
	return _select_skill_target(index)

func cast_ability(index: int) -> bool:
	if deployment_mode != "legacy_static": return false
	return _cast_bound_ability(index)

func cast_signature(roster_instance_id: String) -> bool:
	if deployment_mode != "assigned_posts" or not running or paused or awaiting_choice or finished: return false
	for slot: int in range(roster_instances.size()):
		if str(roster_instances[slot].get("roster_instance_id", "")) != roster_instance_id: continue
		var ability_id: String = str(roster_instances[slot].get("signature_ability_id", ""))
		for index: int in _cooldown_indices_for_guardian(slot):
			if str(cooldown_bindings[index].get("ability_id", "")) == ability_id: return _cast_bound_ability(index)
		return false
	return false

func cast_instance_ability(roster_instance_id: String, ability_id: String) -> bool:
	var defender_manual_progression: bool = deployment_mode == "legacy_static" and manual_tree_control and run_progression_enabled
	if not run_progression_enabled or (deployment_mode != "assigned_posts" and not defender_manual_progression) or not running or paused or awaiting_choice or finished:
		return false
	for slot: int in range(roster_instances.size()):
		if str(roster_instances[slot].get("roster_instance_id", "")) != roster_instance_id: continue
		for index: int in _cooldown_indices_for_guardian(slot):
			if str(cooldown_bindings[index].get("ability_id", "")) == ability_id:
				return _cast_bound_ability(index)
	return false

func choose_run_upgrade(choice_id: String, option_id: String) -> Dictionary:
	if not run_progression_enabled or progression == null or not running or finished:
		return {"accepted": false, "reason": "progression_unavailable", "event": {}}
	_sync_progression_combat_context()
	var result: Dictionary = progression.choose_upgrade(choice_id, option_id)
	if not bool(result.get("accepted", false)):
		_sync_progression_pause()
		_resolve_run_intermission()
		_emit_status()
		return result
	var event: Dictionary = result.get("event", {})
	_apply_run_choice_event(event)
	_record_event("run_choice_selected", event)
	feedback.emit("upgrade", CENTER, 1.0, Color("e6c36b"))
	if str(event.get("type", "")) == "evolution_selected":
		evolution_unlocked.emit(str(event.get("name", L10nScript.t("Evolución"))))
		feedback.emit("evolution", CENTER, 1.0, Color("e6c36b"))
	_sync_progression_pause()
	_refresh_skill_targets(0.0, true)
	_resolve_run_intermission()
	_emit_status()
	return result

func skip_run_choice(choice_id: String) -> Dictionary:
	if not run_progression_enabled or progression == null or not running or finished:
		return {"accepted": false, "reason": "progression_unavailable", "event": {}}
	_sync_progression_combat_context()
	var result: Dictionary = progression.skip_choice(choice_id)
	if not bool(result.get("accepted", false)):
		_sync_progression_pause()
		_resolve_run_intermission()
		_emit_status()
		return result
	_record_event("run_choice_skipped", result.get("event", {}))
	_sync_progression_pause()
	_resolve_run_intermission()
	_emit_status()
	return result

func _apply_run_choice_event(event: Dictionary) -> void:
	if str(event.get("type", "")) == "upgrade_selected" and str(event.get("upgrade_id", "")) == "sentinel_ward_cooldown":
		var instance_id: String = str(event.get("target_instance_id", ""))
		var rank_after: int = int(event.get("rank_after", 1))
		var old_multiplier: float = clampf(1.0 - 0.1 * float(maxi(0, rank_after - 1)), 0.65, 1.0)
		var new_multiplier: float = clampf(1.0 - 0.1 * float(rank_after), 0.65, 1.0)
		for index: int in range(cooldown_bindings.size()):
			var binding: Dictionary = cooldown_bindings[index]
			if str(binding.get("roster_instance_id", "")) != instance_id: continue
			var slot: int = int(binding.get("guardian_slot", -1))
			if slot < 0 or slot >= team.size() or index >= cooldowns.size(): continue
			var skill: Dictionary = _ability_by_id(team[slot], str(binding.get("ability_id", "")))
			if str(skill.get("kind", "")) != "ward": continue
			var previous_cooldown: float = cooldowns[index]
			cooldowns[index] = previous_cooldown * new_multiplier / old_multiplier
			_record_event("run_ward_cooldown_reduced", {"roster_instance_id": instance_id, "ability_id": str(binding.get("ability_id", "")), "rank_after": rank_after, "remaining_before_s": snappedf(previous_cooldown, 0.001), "remaining_after_s": snappedf(cooldowns[index], 0.001)})
			break
		return
	if str(event.get("type", "")) != "fallback_selected": return
	var effect: Dictionary = event.get("effect", {})
	var effect_id: String = str(effect.get("effect_id", ""))
	if effect_id == "heal_percent_max":
		var healed: float = minf(core_max - core, core_max * float(effect.get("amount_ratio", 0.1)))
		core += healed
		_sync_progression_combat_context()
		healing_real += healed
		healing_effective += healed
		feedback.emit("heal", CENTER, healed, Color("b9dba7"))
		_record_event("run_fallback_heal", {"healed": snappedf(healed, 0.001), "core": snappedf(core, 0.001), "target_instance_id": str(event.get("target_instance_id", "tree"))})
	elif effect_id == "barrier":
		var amount: float = core_max * float(effect.get("amount_ratio", 0.1)) + float(_combat_effect_value_for_squad("tree", "barrier", 0.0))
		run_barrier_hp = maxf(run_barrier_hp, amount)
		run_barrier_remaining = maxf(run_barrier_remaining, float(effect.get("duration_s", 10.0)))
		feedback.emit("skill", CENTER, run_barrier_hp, Color("9ed5b1"))
		_record_event("run_fallback_barrier", {"target_instance_id": str(event.get("target_instance_id", "tree")), "barrier_hp": snappedf(run_barrier_hp, 0.001), "remaining_s": snappedf(run_barrier_remaining, 0.001), "stackable": false})

func _cast_bound_ability(index: int) -> bool:
	var binding: Dictionary = _binding_for_cooldown_index(index)
	if not running or paused or awaiting_choice or finished or binding.is_empty() or cooldowns[index] > 0.0: return false
	var slot: int = int(binding["guardian_slot"])
	var ability_id: String = str(binding["ability_id"])
	var skill: Dictionary = _ability_by_id(team[slot], ability_id)
	if skill.is_empty(): return false
	var kind: String = str(skill["kind"])
	var talent: int = int(talents.get(team[slot], 0))
	var tint: Color = Color(str(unit_defs[team[slot]]["color"]))
	var selection: Dictionary = _select_skill_target(index)
	if not bool(selection["valid"]): return false
	var target_sector: int = int(selection["sector"])
	var perfect_ward_target: Dictionary = _perfect_ward_target(target_sector) if kind == "ward" else {}
	var guardian_slot: int = int(selection.get("guardian_slot", -1))
	var target_position: Vector2 = selection["position"]
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if int(enemy["id"]) in selection["target_ids"] and float(enemy["hp"]) > 0.0: targets.append(enemy)
	var modifiers: Dictionary = _progression_modifiers_for_slot(slot)
	var volley_evolution: Dictionary = modifiers.get("volley_evolution", {})
	if run_progression_enabled and kind == "volley" and not volley_evolution.is_empty():
		var max_projectiles: int = int(volley_evolution.get("max_projectiles", 3))
		while targets.size() > max_projectiles: targets.pop_back()
	if kind == "mend":
		var actual_heal: float = 0.0
		if guardian_slot >= 0:
			var guard_maximum: float = _paladin_guard_max(guardian_slot)
			var guardian_repair: float = float(skill["heal"]) * (1.5 if talent == 1 and guardian_guard[guardian_slot] < guard_maximum * 0.5 else 1.0)
			actual_heal = minf(guard_maximum - guardian_guard[guardian_slot], guardian_repair)
			guardian_guard[guardian_slot] += actual_heal
		elif target_sector < 0:
			var emergency_tree_repair: float = 1.5 if defense_mode == "tree" and talent == 1 and core < core_max * 0.5 else 1.0
			actual_heal = minf(core_max - core, float(skill["heal"]) * emergency_tree_repair)
			core += actual_heal
		else:
			var repair: float = float(skill["heal"]) * (1.5 if talent == 1 and rings[target_sector] < ring_max[target_sector] * 0.5 else 1.0)
			actual_heal = minf(ring_max[target_sector] - rings[target_sector], repair)
			rings[target_sector] += actual_heal
		healing_real += actual_heal
		healing_effective += actual_heal
		feedback.emit("heal", target_position, actual_heal, tint)
	elif kind == "ward":
		var ability_duration: float = float(_ability_effect_value(slot, ability_id, "duration", float(skill["duration"])))
		shields[target_sector] = ability_duration + (2.0 if talent == 0 else 0.0)
		if team[slot] == "sentinel": _arm_paladin_ward_rebuff(slot)
		if not perfect_ward_target.is_empty():
			var perfect_enemy_id: int = int(perfect_ward_target["id"])
			var prevented_damage: float = float(perfect_ward_target.get("damage", 0.0))
			_interrupt(perfect_ward_target, 0.8, "perfect_ward")
			damage_prevented += prevented_damage
			perfect_blocks += 1
			_record_event("perfect_block", {"enemy_id": perfect_enemy_id, "window_s": PERFECT_WARD_WINDOW, "damage_prevented": snappedf(prevented_damage, 0.001), "exposure_s": BRUTE_EXPOSED_DURATION})
	else:
		var before: int = kills
		for enemy: Dictionary in targets:
			var damage: float = float(skill.get("damage", 0))
			if kind == "burst" and float(enemy["slow_time"]) > 0.0:
				var bonus_real: float = minf(float(enemy["hp"]), damage * 1.6) - minf(float(enemy["hp"]), damage)
				damage *= 1.6
				if bonus_real > 0.0:
					combo_hits += 1
					feedback.emit("combo", _enemy_position(enemy), bonus_real, tint)
			if kind == "volley" and run_progression_enabled and not volley_evolution.is_empty():
				damage *= float(volley_evolution.get("projectile_damage_ratio", 0.4))
			_deal_damage(enemy, damage, tint, slot)
			if kind == "roots":
				var ability_duration: float = float(_ability_effect_value(slot, ability_id, "duration", float(skill["duration"])))
				var roots_duration: float = ability_duration + (2.0 if talent == 0 else 0.0)
				if run_progression_enabled:
					roots_duration += float(modifiers.get("roots_duration_bonus_s", 0.0))
					enemy["rooted_by_instance_id"] = str(roster_instances[slot].get("roster_instance_id", ""))
					enemy["rooted_time"] = roots_duration
				enemy["slow_time"] = roots_duration
				enemy["slow_factor"] = 0.45
				_interrupt(enemy, 0.35, "roots")
			if kind == "piercing" and talent == 0:
				var piercing_duration: float = float(_ability_effect_value(slot, ability_id, "duration", 0.8))
				_interrupt(enemy, piercing_duration, "piercing")
			if kind == "volley" and talent == 1: enemy["marked"] = 6.0
			if kind == "burst" and talent == 1:
				_push_enemy_outward(enemy, 24.0)
				_interrupt(enemy, 0.25, "burst")
			effects.append({"from": _slot_position(slot), "to": _enemy_position(enemy), "life": 0.35, "duration": 0.35, "kind": "skill", "color": tint, "splash": 28.0})
		_remove_dead()
		skill_kills += kills - before
	cooldowns[index] = _effective_cooldown_max(index)
	abilities_used += 1
	skill_uses[index] += 1
	var logged_target_ids: Array = selection.get("target_ids", []).duplicate()
	var roster_instance_id: String = str(roster_instances[slot].get("roster_instance_id", "legacy:%s" % team[slot]))
	_record_event("ability_used", {"ability_id": ability_id, "roster_instance_id": roster_instance_id, "unit": team[slot], "slot": index, "target_ids": logged_target_ids, "target_sector": target_sector, "perfect_block_enemy_id": int(perfect_ward_target.get("id", -1)), "target_valid": bool(selection.get("valid", false))})
	ability_use_counts["%s|%s" % [roster_instance_id, ability_id]] = int(ability_use_counts.get("%s|%s" % [roster_instance_id, ability_id], 0)) + 1
	_refresh_skill_targets(0.0, true)
	feedback.emit("skill", target_position, float(index), tint)
	if deployment_mode == "assigned_posts": signature_cast.emit(roster_instance_id, ability_id, logged_target_ids)
	_emit_status()
	return true

func get_guardian_states() -> Array[Dictionary]:
	var states: Array[Dictionary] = []
	for slot: int in range(team.size()):
		var is_paladin: bool = team[slot] == "sentinel"
		var blocked_ids: Array[int] = []
		if is_paladin and slot < guardian_block_ids.size():
			for raw_id: Variant in guardian_block_ids[slot]:
				if int(raw_id) >= 0: blocked_ids.append(int(raw_id))
		var guard_hp: float = guardian_guard[slot] if is_paladin and slot < guardian_guard.size() else 0.0
		var retreat_remaining: float = guardian_retreat_timers[slot] if is_paladin and slot < guardian_retreat_timers.size() else 0.0
		var entry: Dictionary = roster_instances[slot] if slot < roster_instances.size() else {}
		var signature_id: String = str(entry.get("signature_ability_id", ""))
		var signature_index: int = -1
		for index: int in _cooldown_indices_for_guardian(slot):
			if str(cooldown_bindings[index].get("ability_id", "")) == signature_id:
				signature_index = index
				break
		var signature_cooldown: float = cooldowns[signature_index] if signature_index >= 0 else 0.0
		var signature_max: float = _effective_cooldown_max(signature_index) if signature_index >= 0 else 0.0
		var signature_target_valid: bool = bool(_status_skill_target(signature_index).get("valid", false)) if signature_index >= 0 else false
		var target_id: int = int(guardian_motion[slot].get("target_id", -1)) if slot < guardian_motion.size() else -1
		var target: Dictionary = _find_enemy_by_id(target_id)
		var target_threat: Dictionary = {"active": false, "kind": "", "remaining_s": 0.0}
		if not target.is_empty():
			target_threat = {"active": bool(target.get("threat_active", false)), "kind": str(target.get("threat_kind", "")), "remaining_s": maxf(0.0, float(target.get("windup", 0.0)))}
		var attack_timer: float = maxf(0.0, float(attack_timers[slot])) if slot < attack_timers.size() else 0.0
		var attack_interval: float = _basic_attack_interval(slot)
		var current_state: String = _guardian_state(slot)
		var rebuff_effect: Dictionary = _paladin_ward_rebuff_effect(slot)
		var rebuff_duration: float = float(rebuff_effect.get("charge_duration_s", 4.0)) if not rebuff_effect.is_empty() else 0.0
		var rebuff_remaining: float = paladin_ward_rebuff_remaining[slot] if slot < paladin_ward_rebuff_remaining.size() else 0.0
		var rebuff_announce: float = paladin_ward_rebuff_announce_remaining[slot] if slot < paladin_ward_rebuff_announce_remaining.size() else 0.0
		var selected: bool = str(entry.get("roster_instance_id", "")) == controlled_guardian_instance_id
		var guardian_state: Dictionary = {"slot": slot, "roster_instance_id": str(entry.get("roster_instance_id", "legacy:%s" % team[slot])), "combat_entity_id": int(entry.get("combat_entity_id", slot + 1)), "definition_id": team[slot], "unit": team[slot], "controlled": selected, "selected": selected, "post_id": str(entry.get("post_id", "")), "sector": defender_sectors[slot], "state": current_state, "state_elapsed": float(guardian_motion[slot].get("state_elapsed", 0.0)) if slot < guardian_motion.size() else 0.0, "position": _slot_position(slot), "anchor": _home_position(slot), "target_id": target_id, "target_threat": target_threat, "signature_ability_id": signature_id, "signature_cooldown": signature_cooldown, "signature_cooldown_max": signature_max, "signature_ready": running and not paused and not awaiting_choice and signature_cooldown <= 0.0 and signature_target_valid and not _guardian_is_retreating(slot), "attack_timer": attack_timer, "attack_interval": attack_interval, "attack_phase": "READY" if attack_timer <= 0.0 else "COOLDOWN", "basic_attack_count": basic_attack_counts[slot] if slot < basic_attack_counts.size() else 0, "basic_damage_real": snappedf(guardian_basic_damage_real[slot], 0.001) if slot < guardian_basic_damage_real.size() else 0.0, "guard": guard_hp, "guard_max": _paladin_guard_max(slot) if is_paladin else 0.0, "retreating": retreat_remaining > 0.0, "retreat_timer": retreat_remaining, "retreat_remaining": retreat_remaining, "blocked_enemies": blocked_ids.size(), "blocked_enemy_ids": blocked_ids}
		guardian_state.merge({"ward_rebuff_remaining_s": rebuff_remaining, "ward_rebuff_duration_s": rebuff_duration, "ward_rebuff_announce_remaining_s": rebuff_announce}, true)
		states.append(guardian_state)
	return states

func _priority_threat_status() -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -INF
	var best_id: int = 2147483647
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0 or not bool(enemy.get("threat_active", false)):
			continue
		var kind: String = str(enemy.get("kind", ""))
		var action: String = str(enemy.get("threat_kind", enemy.get("action", "")))
		if not (kind in ["brute", "elite", encounter_boss_id] and action == "windup") and not (kind == "shaman" and action == "heal"):
			continue
		var base_priority: float = 34.0 if kind == encounter_boss_id else (30.0 if action == "heal" else (28.0 if kind == "elite" else (25.0 if kind == "brute" else 10.0)))
		var remaining: float = maxf(0.0, float(enemy.get("windup", 0.0)))
		var score: float = base_priority + 1.0 / (0.1 + remaining)
		var enemy_id: int = int(enemy.get("id", -1))
		if score > best_score + 0.0001 or (is_equal_approx(score, best_score) and enemy_id < best_id):
			best_score = score
			best_id = enemy_id
			best = {"enemy_id": enemy_id, "kind": kind, "action": action, "remaining_s": remaining, "sector": int(enemy.get("sector", -1)), "position": _enemy_position(enemy)}
	return best

func get_status() -> Dictionary:
	var progression_state: Dictionary = {}
	if run_progression_enabled and progression != null:
		_sync_progression_combat_context()
		progression_state = progression.get_state()
		var pending_choices: Variant = progression_state.get("pending_choices", [])
		awaiting_choice = pending_choices is Array and not pending_choices.is_empty()
	var skill_targets: Array[Dictionary] = []
	for index: int in range(cooldowns.size()):
		if index < skill_target_cache.size(): skill_targets.append(skill_target_cache[index].duplicate(true))
		else: skill_targets.append(_select_skill_target(index))
	var fractions: Array[float] = []
	for index: int in range(4): fractions.append(rings[index] / ring_max[index])
	var threats: Array[int] = [0, 0, 0, 0]
	for enemy: Dictionary in enemies: threats[int(enemy["sector"])] += 1
	var phases: Array = active_waves
	var definition: Dictionary = phases[clampi(wave - 1, 0, phases.size() - 1)] if not phases.is_empty() else {}
	var next_kind: String = ""
	var next_sector: int = -1
	var next_encounter: Dictionary = {}
	var next_encounter_alert: String = L10nScript.t("Últimas amenazas · completa el ritual")
	if run_progression_enabled and not run_spawn_queue.is_empty():
		next_encounter_alert = L10nScript.t("%d enemigos esperan sitio") % run_spawn_queue.size()
	elif run_progression_enabled and run_wave_cleared:
		next_encounter_alert = L10nScript.t("Elección de oleada") if awaiting_choice else L10nScript.t("Preparando la siguiente oleada")
	elif encounter_cursor < encounter_schedule.size() and (continuous_encounter or not run_progression_enabled or int(encounter_schedule[encounter_cursor].get("wave_id", 0)) == run_wave_index):
		var upcoming: Dictionary = encounter_schedule[encounter_cursor]
		var kinds: Array = upcoming.get("enemies", [])
		next_kind = str(kinds[0]) if not kinds.is_empty() else ""
		next_sector = int(upcoming.get("sector", 0))
		var label: String = L10nScript.t("Grupo de %d enemigos") % kinds.size()
		if encounter_boss_id in kinds: label = str(enemy_defs.get(encounter_boss_id, {}).get("name", "Jefe"))
		elif "elite" in kinds: label = L10nScript.t("Élite anunciado")
		elif "shaman" in kinds: label = L10nScript.t("Chamán con escolta")
		elif "brute" in kinds: label = L10nScript.t("Demoledor con escolta")
		var spawn_clock: float = run_wave_elapsed if run_progression_enabled else elapsed
		var spawn_in: float = maxf(0.0, float(upcoming.get("at", spawn_clock)) - spawn_clock)
		next_encounter_alert = L10nScript.t("%s en %d s") % [label, ceili(spawn_in)]
		next_encounter = {"at": upcoming.get("at", 0.0), "in": spawn_in, "sector": next_sector, "enemies": kinds.duplicate(), "count": kinds.size(), "label": label}
	var opportunity: String = L10nScript.t("Reserva poderes para la próxima amenaza")
	var priority_threat: Dictionary = _priority_threat_status()
	var cleanup_phase: bool = encounter_cursor >= encounter_schedule.size()
	if continuous_encounter:
		cleanup_phase = false
	elif run_progression_enabled:
		var run_schedule_drained: bool = encounter_cursor >= encounter_schedule.size()
		if not run_schedule_drained:
			run_schedule_drained = int(encounter_schedule[encounter_cursor].get("wave_id", 0)) > run_wave_index
		cleanup_phase = run_spawn_queue.is_empty() and run_schedule_drained
	var urgent_time: float = INF
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0 or float(enemy["stun_time"]) > 0.0: continue
		if str(enemy["action"]) == "heal" and float(enemy["windup"]) < urgent_time:
			urgent_time = float(enemy["windup"])
			opportunity = L10nScript.t("Chamán canaliza · interrumpe")
		elif str(enemy["kind"]) in ["brute", "elite", encounter_boss_id] and str(enemy["action"]) == "windup" and float(enemy["windup"]) < urgent_time:
			urgent_time = float(enemy["windup"])
			opportunity = str(enemy.get("attack_pattern_name", L10nScript.t("Golpe anunciado"))) + " · corta o protege" if str(enemy.get("kind", "")) == encounter_boss_id else L10nScript.t("Demoledor prepara golpe · corta o protege")
	if urgent_time == INF:
		for enemy: Dictionary in enemies:
			if str(enemy.get("kind", "")) in ["brute", "elite", encounter_boss_id] and float(enemy.get("exposed_time", 0.0)) > 0.0:
				opportunity = (L10nScript.t("Jefe expuesto") if str(enemy.get("kind", "")) == encounter_boss_id else L10nScript.t("Demoledor expuesto")) + " · %.1f s" % float(enemy["exposed_time"])
				break
	if urgent_time == INF and opportunity == "Reserva poderes para la próxima amenaza":
		for target: Dictionary in skill_targets:
			if target["kind"] in ["volley", "roots", "burst"] and target["target_ids"].size() >= 3:
				opportunity = L10nScript.t("Grupo de %d · combina control y daño de área") % target["target_ids"].size()
				break
	var pending_loot_status: Array[Dictionary] = []
	for drop: Dictionary in pending_loot: pending_loot_status.append(drop.duplicate())
	var status: Dictionary = {"contract_version": CONTRACT_VERSION, "wave": wave, "wave_index": run_wave_index if run_progression_enabled else wave, "wave_total": phases.size(), "completed_waves": completed_waves, "completed_wave_ids": completed_wave_ids.duplicate(), "wave_name": str(definition.get("name", L10nScript.t("Preparación"))), "scenario_id": _scenario_name(), "content_version": content_version, "runtime_version": RUNTIME_VERSION, "seed": combat_seed, "content_valid": content_valid, "enemies": enemies.size(), "rings": fractions, "shields": shields.duplicate(), "core": core / core_max, "defense_mode": defense_mode, "deployment_mode": deployment_mode, "assigned_movement_enabled": assigned_movement_enabled, "guardian_capacity": guardian_capacity, "runtime_profile_id": runtime_profile_id, "simulation_tick": simulation_tick, "elapsed": elapsed, "sector": sector, "cooldowns": cooldowns.duplicate(), "cooldown_max": cooldown_max.duplicate(), "running": running, "paused": paused or awaiting_choice, "threats": threats, "priority_threat": priority_threat, "wave_progress": minf(1.0, run_wave_elapsed / phase_duration) if run_progression_enabled else fmod(elapsed, phase_duration) / phase_duration, "wave_remaining": enemies.size(), "next_spawn": maxf(0.0, spawn_timer), "wave_banner": wave_banner_timer, "abilities_used": abilities_used, "skill_kills": skill_kills, "awaiting_choice": awaiting_choice, "composition": definition.get("composition", []), "entries": definition.get("sectors", []), "blessings": [], "ritual_progress": clampf(((run_wave_index - 1) + minf(1.0, run_wave_elapsed / phase_duration)) / maxf(1.0, float(phases.size())), 0.0, 1.0) if run_progression_enabled else clampf(elapsed / ritual_duration, 0.0, 1.0), "ritual_remaining": maxf(0.0, phase_duration - run_wave_elapsed) if run_progression_enabled else maxf(0.0, ritual_duration - elapsed), "damage_by_sector": damage_by_sector.duplicate(), "next_kind": next_kind, "next_sector": next_sector, "skill_targets": skill_targets, "next_encounter": next_encounter, "next_encounter_alert": next_encounter_alert, "opportunity": opportunity, "interrupts_confirmed": interrupts_confirmed, "combo_hits": combo_hits, "tree_cooldown": tree_emergency_cooldown, "tree_cooldown_max": TREE_EMERGENCY_COOLDOWN, "tree_shots": tree_shots, "tree_damage_real": tree_damage_real, "tree_emergency_charges": tree_emergency_charges, "tree_emergency_max_charges": TREE_EMERGENCY_MAX_CHARGES, "tree_emergency_uses": tree_emergency_uses, "tree_emergency_cooldown": tree_emergency_cooldown, "tree_emergency_ready": _tree_emergency_is_ready(), "cleanup_phase": cleanup_phase, "total_spawned": spawned, "spawned_remaining": enemies.size(), "encounters_remaining": encounter_schedule.size() - encounter_cursor, "queued_spawns": run_spawn_queue.size(), "mobile_defenders": mobile_defenders, "defender_positions": defender_positions.duplicate(), "tree_addons": tree_addons, "addons_active": tree_addons, "addon_loadout": addon_loadout.duplicate(), "addon_positions": get_addon_positions(), "addon_cooldowns": addon_timers.duplicate(), "addon_shots": addon_shots, "addon_damage_real": addon_damage_real, "pending_loot": pending_loot_status, "active_buffs": _get_active_loot_buffs(), "loot_applied": loot_applied, "loot_skipped": loot_skipped, "run_progression_enabled": run_progression_enabled, "roster_instances": roster_instances.duplicate(true), "ability_cooldowns": _get_ability_cooldowns()}
	status["director"] = _director_summary()
	status["balance"] = _balance_status()
	status["difficulty"] = _difficulty_status()
	status["director_telemetry"] = _telemetry_summary()
	status["elite_alive"] = _elite_variant_alive_count()
	status["role_pressure"] = _role_pressure_status()
	status["crit"] = _crit_status()
	status["high_contrast"] = high_contrast
	if continuous_encounter:
		var chapter_elapsed: float = clampf(run_wave_elapsed - float(run_wave_index - 1) * phase_duration, 0.0, phase_duration)
		var chapter_fraction: float = chapter_elapsed / phase_duration
		var current_chapter: Dictionary = active_waves[clampi(run_wave_index - 1, 0, active_waves.size() - 1)] if not active_waves.is_empty() else {}
		var boss_state: Dictionary = {}
		for enemy: Dictionary in enemies:
			if str(enemy.get("kind", "")) == encounter_boss_id and float(enemy.get("hp", 0.0)) > 0.0:
				boss_state = enemy
				break
		var aim_preview: Dictionary = get_manual_aim_preview()
		status["continuous_encounter"] = true
		status["encounter_id"] = encounter_id
		status["duration_s"] = encounter_duration_s
		status["chapter_index"] = run_wave_index
		status["chapter_id"] = str(current_chapter.get("chapter_id", ""))
		status["chapter_elapsed"] = chapter_elapsed
		status["chapter_progress"] = chapter_fraction
		status["encounter_phase"] = "victory" if boss_defeated else ("boss" if not boss_state.is_empty() else "chapter")
		status["encounter_progress"] = clampf(run_wave_elapsed / maxf(1.0, encounter_duration_s), 0.0, 1.0)
		status["boss_present"] = not boss_state.is_empty()
		status["boss_id"] = encounter_boss_id
		status["boss_hp"] = float(boss_state.get("hp", 0.0))
		status["boss_hp_max"] = float(boss_state.get("max_hp", 0.0))
		status["boss_hp_ratio"] = float(boss_state.get("hp", 0.0)) / maxf(1.0, float(boss_state.get("max_hp", 1.0))) if not boss_state.is_empty() else 0.0
		status["boss_phase"] = int(boss_state.get("boss_phase", 0))
		status["boss_control_resistance"] = float(boss_state.get("control_resistance", 0.0))
		status["boss_control_stacks"] = int(boss_state.get("control_stacks", 0))
		status["boss_defeated"] = boss_defeated
		status["boss_kills"] = boss_kills
		status["chapter_rewards"] = completed_encounter_rewards.duplicate()
		status["completed_chapter_ids"] = _completed_chapter_ids()
		status["completed_chapter_numbers"] = completed_wave_ids.duplicate()
		status["next_encounter_alert"] = L10nScript.t("Guardián derrotado") if boss_defeated else (L10nScript.t("Guardián de la Raíz · %d%%") % roundi(float(status["boss_hp_ratio"]) * 100.0) if not boss_state.is_empty() else (L10nScript.t("El guardián se acerca · mantén el foco") if run_wave_elapsed >= encounter_duration_s and run_spawn_queue.is_empty() else next_encounter_alert))
		status["wave_progress"] = chapter_fraction
		status["ritual_progress"] = clampf(run_wave_elapsed / maxf(1.0, encounter_duration_s), 0.0, 1.0)
		status["ritual_remaining"] = maxf(0.0, encounter_duration_s - run_wave_elapsed)
		status["wave_name"] = str(current_chapter.get("name", "Defensa"))
		status["aim_requested"] = aim_preview.get("requested", manual_aim_world_position)
		status["aim_effective"] = aim_preview.get("effective", manual_aim_world_position)
		status["manual_attack_origin"] = aim_preview.get("origin", CENTER)
		status["manual_aim_direction"] = aim_preview.get("direction", manual_aim_last_direction)
		status["manual_aim_range"] = float(aim_preview.get("range", 0.0))
		status["manual_aim_attack_kind"] = str(aim_preview.get("attack_kind", ""))
		status["manual_aim_splash_radius"] = float(aim_preview.get("splash_radius", 0.0))
		status["manual_aim_in_range"] = bool(aim_preview.get("in_range", false))
		status["manual_aim_out_of_range"] = bool(manual_aim_valid and not bool(aim_preview.get("in_range", false)))
		status["aim_in_range"] = bool(aim_preview.get("in_range", false))
		status["aim_out_of_range"] = bool(manual_aim_valid and not bool(aim_preview.get("in_range", false)))
	status["runtime_version"] = RUNTIME_VERSION
	status["experiment_id"] = _experiment_id()
	status["combat_profile_id"] = combat_profile_id
	status["guardian_auto_attacks_enabled"] = _is_tree_command_profile() and _guardian_auto_attacks_enabled()
	status["manual_tree_control"] = manual_tree_control
	status["controlled_guardian_instance_id"] = controlled_guardian_instance_id
	status["selected_guardian_instance_id"] = controlled_guardian_instance_id
	status["guardian_switches"] = guardian_switches
	status["skill_uses"] = skill_uses.duplicate()
	status["emergency_uses"] = tree_emergency_uses
	status["manual_aim_world_position"] = manual_aim_world_position
	status["manual_aim_valid"] = manual_aim_valid
	status["manual_firing"] = manual_firing
	status["manual_basic_attacks"] = manual_basic_attacks
	status["manual_shots_hit"] = manual_shots_hit
	status["manual_shots_missed"] = manual_shots_missed
	status["tree_basic_attack_id"] = str(_tree_basic_definition().get("attack_id", "")) if _is_tree_command_profile() else ""
	status["tree_basic_attack_timer"] = tree_basic_attack_timer
	status["tree_basic_attacks"] = tree_basic_attacks
	status["tree_basic_shots_hit"] = tree_basic_shots_hit
	status["tree_basic_shots_missed"] = tree_basic_shots_missed
	status["tree_basic_damage_real"] = snappedf(tree_basic_damage_real, 0.001)
	if _is_tree_command_profile():
		var aim_preview: Dictionary = get_tree_aim_preview()
		status["tree_aim_preview"] = aim_preview
		status["tree_aim_requested_position"] = aim_preview.get("requested_position", manual_aim_world_position)
		status["tree_aim_resolved_position"] = aim_preview.get("resolved_position", manual_aim_world_position)
		status["tree_aim_valid"] = bool(aim_preview.get("valid", false))
		status["tree_aim_in_range"] = bool(aim_preview.get("in_range", false))
		status["tree_basic_attack_range"] = float(aim_preview.get("range", 0.0))
	status["awaiting_choice"] = awaiting_choice
	status["paused"] = paused or awaiting_choice
	status["progression_state"] = progression_state
	status["run_barrier_hp"] = run_barrier_hp
	status["run_barrier_remaining"] = run_barrier_remaining
	status["affinity_barrier_cooldown_remaining"] = affinity_barrier_cooldown_remaining
	status["affinity_modifiers"] = affinity_modifiers.duplicate(true)
	status["equipment_effects"] = _equipment_effects_status()
	status["run_level"] = int(progression_state.get("run_level", 0))
	status["xp_total"] = int(progression_state.get("xp_total", 0))
	status["xp_current"] = int(progression_state.get("xp_current", 0))
	status["xp_to_next"] = int(progression_state.get("xp_to_next", 0))
	status["current_choice"] = progression_state.get("current_choice", {})
	var guardian_states: Array[Dictionary] = get_guardian_states()
	var paladin_guard: float = 0.0
	var paladin_guard_max: float = 0.0
	var paladin_retreat: bool = false
	var blocked_enemies: int = 0
	for guardian: Dictionary in guardian_states:
		blocked_enemies += int(guardian["blocked_enemies"])
		if str(guardian["unit"]) == "sentinel":
			paladin_guard = float(guardian["guard"])
			paladin_guard_max = float(guardian["guard_max"])
			paladin_retreat = bool(guardian["retreating"])
	status.merge({"paladin_guard": paladin_guard, "paladin_guard_max": paladin_guard_max, "paladin_retreat": paladin_retreat, "blocked_enemies": blocked_enemies, "guardian_states": guardian_states, "guardians": guardian_states}, true)
	return status

func _get_ability_cooldowns() -> Dictionary:
	var result: Dictionary = {}
	for index: int in range(cooldown_bindings.size()):
		var binding: Dictionary = cooldown_bindings[index]
		var instance_id: String = str(binding.get("roster_instance_id", ""))
		var ability_id: String = str(binding.get("ability_id", ""))
		var slot: int = int(binding.get("guardian_slot", -1))
		var target: Dictionary = _status_skill_target(index)
		var remaining: float = cooldowns[index] if index < cooldowns.size() else 0.0
		var maximum: float = _effective_cooldown_max(index)
		var valid: bool = bool(target.get("valid", false)) and slot >= 0 and not _guardian_is_retreating(slot)
		if not result.has(instance_id): result[instance_id] = {}
		var abilities: Dictionary = result[instance_id]
		abilities[ability_id] = {"cooldown_remaining": remaining, "cooldown_max": maximum, "ready": running and not paused and not awaiting_choice and not finished and remaining <= 0.0 and valid, "valid": valid}
		result[instance_id] = abilities
	return result

func _emit_status() -> void: status_changed.emit(get_status())

func _defense_summary_snapshot() -> Dictionary:
	var damage_sources: Array[Dictionary] = []
	for raw_kind: Variant in _defense_damage_sources.keys():
		var source: Variant = _defense_damage_sources[raw_kind]
		if source is Dictionary: damage_sources.append(source.duplicate(true))
	damage_sources.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var damage_a: float = float(a.get("damage", 0.0))
		var damage_b: float = float(b.get("damage", 0.0))
		if damage_a != damage_b: return damage_a > damage_b
		return str(a.get("kind", "")) < str(b.get("kind", ""))
	)
	return {
		"schema_version": 1,
		"total_core_damage": core_damage,
		"damage_sources": damage_sources,
		"last_tree_hit": _last_tree_hit.duplicate(true)
	}

func _finish(won: bool) -> void:
	if finished: return
	manual_firing = false
	if run_progression_enabled and not won and progression != null:
		_sync_progression_combat_context()
		while true:
			var state: Dictionary = progression.get_state()
			var pending: Array = state.get("pending_choices", [])
			if pending.is_empty(): break
			var pending_id: String = str(pending[0].get("choice_id", ""))
			if not bool(progression.skip_choice(pending_id).get("accepted", false)): break
		awaiting_choice = false
		run_spawn_queue.clear()
	_clear_paladin_ward_rebuff_state()
	finished = true
	running = false
	for enemy: Dictionary in enemies:
		_resolve_enemy_threat(enemy, "battle_end")
	_record_event("result", {"outcome": "victory" if won else "defeat", "won": won})
	_emit_status()
	feedback.emit("win" if won else "lose", CENTER, 0.0, Color("e7b76d"))
	var drops_earned: int = loot_applied if continuous_encounter else 0
	if not continuous_encounter:
		for completed_wave_id: int in completed_wave_ids:
			if completed_wave_id <= 2: drops_earned += 1
	var result: Dictionary = {"won": won, "outcome": "victory" if won else "defeat", "run_id": combat_run_id, "seed": combat_seed, "scenario_id": diagnostic_scenario_id if not diagnostic_scenario_id.is_empty() else "campaign", "content_version": content_version, "kills": kills, "elapsed": elapsed, "waves": wave, "completed_waves": completed_waves, "completed_wave_ids": completed_wave_ids.duplicate(), "drops_earned": drops_earned, "loot_applied": loot_applied, "loot_skipped": loot_skipped, "pending_loot": pending_loot.duplicate(true), "tree_emergency_uses": tree_emergency_uses, "reward": 0, "abilities_used": abilities_used, "skill_kills": skill_kills, "core": core / core_max, "defense_mode": defense_mode, "mobile_defenders": mobile_defenders, "tree_addons": tree_addons, "addon_loadout": addon_loadout.duplicate(), "blessings": [], "damage_by_sector": damage_by_sector.duplicate(), "talents": talents.duplicate(), "equipment": equipment.duplicate(), "damage_useful": damage_useful, "damage_prevented": damage_prevented, "healing_real": healing_real, "healing_effective": healing_effective, "enemy_healing_effective": enemy_healing_effective, "core_damage": core_damage, "skill_uses": skill_uses.duplicate(), "interrupts_confirmed": interrupts_confirmed, "combo_hits": combo_hits, "tree_shots": tree_shots, "tree_damage_real": tree_damage_real, "addon_shots": addon_shots, "addon_damage_real": addon_damage_real, "run_progression_enabled": run_progression_enabled}
	result["defense_summary"] = _defense_summary_snapshot()
	result["item_loadouts"] = item_loadouts.duplicate(true)
	result["affinity_modifiers"] = affinity_modifiers.duplicate(true)
	result["equipment_effects"] = _equipment_effects_status()
	if run_progression_enabled and progression != null:
		_sync_progression_combat_context()
		result["progression_state"] = progression.get_state()
	result["scenario_id"] = _scenario_name()
	result["runtime_version"] = RUNTIME_VERSION
	result["contract_version"] = CONTRACT_VERSION
	result["experiment_id"] = _experiment_id()
	result["encounter_id"] = encounter_id
	result["encounter_duration_s"] = encounter_duration_s
	result["boss_spawned"] = boss_spawned
	result["boss_defeated"] = boss_defeated
	result["boss_kills"] = boss_kills
	result["chapter_rewards"] = completed_encounter_rewards.duplicate()
	result["completed_chapter_ids"] = _completed_chapter_ids()
	result["completed_chapter_numbers"] = completed_wave_ids.duplicate()
	result["victory_condition"] = "boss_defeated" if won and continuous_encounter else ("tree_destroyed" if not won and continuous_encounter else "legacy")
	result["perfect_blocks"] = perfect_blocks
	result["director"] = _director_summary()
	result["elite_variants_spawned"] = elite_variants_spawned
	result["elite_kills"] = elite_variant_kills
	result["balance_available"] = balance_available
	result["difficulty"] = _difficulty_status()
	result["telemetry"] = _telemetry_summary()
	result["crit"] = _crit_status()
	battle_finished.emit(result)

func debug_win() -> void: _finish(true)
func debug_lose() -> void:
	core = 0.0
	_finish(false)


func _balance_init() -> void:
	balance_db = null
	balance_available = false
	balance_chapters.clear()
	balance_errors.clear()
	peak_alive = 0
	empty_seconds = 0.0
	starvation_seconds = 0.0
	longest_empty_streak_s = 0.0
	first_tree_damage_s = -1.0
	elite_variants_spawned = 0
	elite_variant_kills = 0
	role_deferred_total = 0
	_role_deferred_events.clear()
	_elite_variant_events.clear()
	_empty_streak_s = 0.0
	var db: Variant = BalanceDBScript.new()
	if db == null:
		balance_errors.append("BalanceDB no disponible.")
		return
	if not bool(db.load_all()):
		var load_errors: Variant = db.errors
		if load_errors is Array:
			for message: Variant in load_errors:
				balance_errors.append(str(message))
		return
	balance_db = db
	var rows: Variant = db.chapter_rows()
	if rows is Array:
		for row: Variant in rows:
			if row is Dictionary:
				balance_chapters.append(row as Dictionary)
	balance_available = not balance_chapters.is_empty()
	if not balance_available:
		balance_errors.append("Sin filas de capítulo utilizables en %s." % BalanceDBScript.DEFAULT_DIR)


func _balance_chapter_row(chapter_number: int) -> Dictionary:
	for row: Dictionary in balance_chapters:
		if int(row.get("chapter", 0)) == chapter_number:
			return row
	return {}


func _chapter_scale_value(chapter_number: int, field: String, fallback: float = 1.0) -> float:
	var row: Dictionary = _balance_chapter_row(chapter_number)
	var value: Variant = row.get(field, fallback)
	if value is int or value is float:
		return float(value)
	return fallback


func _chapter_live_cap(chapter_number: int) -> int:
	var row: Dictionary = _balance_chapter_row(chapter_number)
	var value: Variant = row.get("live_cap", -1)
	if value is int or value is float:
		return int(value)
	return -1


func _chapter_role_cap(chapter_number: int, role: String) -> int:
	var row: Dictionary = _balance_chapter_row(chapter_number)
	var budget: Variant = row.get("role_budget", {})
	if budget is Dictionary and (budget as Dictionary).has(role):
		var value: Variant = (budget as Dictionary)[role]
		if value is int or value is float:
			return maxi(0, int(value))
	return 999


func _elite_variant_rules(chapter_number: int) -> Dictionary:
	var row: Dictionary = _balance_chapter_row(chapter_number)
	var rules: Variant = row.get("elite_variant", {})
	if rules is Dictionary:
		return rules as Dictionary
	return {}


func _pick_elite_variant_member(chapter_number: int, kinds: Array, event_id: String) -> int:
	if not run_progression_enabled or not continuous_encounter or not balance_available:
		return -1
	var rules: Dictionary = _elite_variant_rules(chapter_number)
	if not bool(rules.get("enabled", false)):
		return -1
	if _elite_variant_alive_count() >= int(rules.get("max_alive", 1)):
		return -1
	var elite_chance: float = clampf(float(rules.get("chance", 0.0)) + difficulty_elite_bonus, 0.0, 1.0)
	if rng.randf() >= elite_chance:
		return -1
	var candidates: Array[int] = []
	for index: int in range(kinds.size()):
		var candidate_kind: String = str(kinds[index])
		if candidate_kind == encounter_boss_id or candidate_kind in ["shaman", "elite"]:
			continue
		candidates.append(index)
	if candidates.is_empty():
		return -1
	var chosen_member: int = candidates[rng.randi_range(0, candidates.size() - 1)]
	_elite_variant_events[event_id] = chosen_member
	_record_event("elite_variant_queued", {"event_id": event_id, "member": chosen_member, "kind": str(kinds[chosen_member]), "chapter": chapter_number})
	return chosen_member


func _alive_role_count(role: String) -> int:
	var count: int = 0
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) > 0.0 and str(enemy.get("role", "")) == role:
			count += 1
	return count


func _elite_variant_alive_count() -> int:
	var count: int = 0
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) > 0.0 and bool(enemy.get("elite_variant", false)):
			count += 1
	return count


func _record_director_telemetry(dt: float) -> void:
	if not run_progression_enabled or not continuous_encounter:
		return
	peak_alive = maxi(peak_alive, enemies.size())
	var schedule_drained: bool = encounter_cursor >= encounter_schedule.size()
	var gap: bool = running and not paused and not finished and not awaiting_choice and run_truce_remaining <= 0.0 and enemies.is_empty() and run_spawn_queue.is_empty() and not schedule_drained
	if gap:
		empty_seconds += dt
		_empty_streak_s += dt
		longest_empty_streak_s = maxf(longest_empty_streak_s, _empty_streak_s)
	else:
		_empty_streak_s = 0.0
	if running and not finished and not awaiting_choice and enemies.is_empty() and not run_spawn_queue.is_empty():
		starvation_seconds += dt


func _telemetry_summary() -> Dictionary:
	return {
		"peak_alive": peak_alive,
		"empty_seconds": snappedf(empty_seconds, 0.1),
		"starvation_seconds": snappedf(starvation_seconds, 0.1),
		"longest_empty_streak_s": snappedf(longest_empty_streak_s, 0.1),
		"first_tree_damage_s": snappedf(first_tree_damage_s, 0.1),
		"elite_variants_spawned": elite_variants_spawned,
		"elite_kills": elite_variant_kills,
		"role_deferred_total": role_deferred_total,
		"live_enemy_cap": run_live_enemy_cap
	}


func _role_pressure_status() -> Dictionary:
	var result: Dictionary = {}
	for role: String in BalanceDBScript.ROLE_KEYS:
		result[role] = {"alive": _alive_role_count(role), "cap": _chapter_role_cap(run_wave_index, role)}
	return result


func _balance_status() -> Dictionary:
	var rows: Array[Dictionary] = []
	for row: Dictionary in balance_chapters:
		var budget: Variant = row.get("role_budget", {})
		var elite_rules: Variant = row.get("elite_variant", {})
		rows.append({
			"chapter": int(row.get("chapter", 0)),
			"name": str(row.get("name", "")),
			"hp_mult": float(row.get("hp_mult", 1.0)),
			"damage_mult": float(row.get("damage_mult", 1.0)),
			"speed_mult": float(row.get("speed_mult", 1.0)),
			"live_cap": int(row.get("live_cap", 0)),
			"role_budget": (budget as Dictionary).duplicate() if budget is Dictionary else {},
			"elite_variant": (elite_rules as Dictionary).duplicate() if elite_rules is Dictionary else {}
		})
	return {"available": balance_available, "directory": BalanceDBScript.DEFAULT_DIR, "chapters": rows, "errors": balance_errors.duplicate()}


func _difficulty_status() -> Dictionary:
	return {"id": difficulty_id, "enemy_hp_mult": difficulty_hp_mult, "enemy_damage_mult": difficulty_damage_mult, "elite_chance_bonus": difficulty_elite_bonus}


func _apply_difficulty(requested: String) -> void:
	difficulty_id = requested if requested in ["calma", "marcha", "asedio"] else "marcha"
	difficulty_hp_mult = 1.0
	difficulty_damage_mult = 1.0
	difficulty_elite_bonus = 0.0
	if not balance_available:
		return
	var row: Variant = balance_db.call("difficulty_row", difficulty_id)
	if not row is Dictionary:
		return
	var row_dict: Dictionary = row
	difficulty_hp_mult = maxf(0.5, float(row_dict.get("enemy_hp_mult", 1.0)))
	difficulty_damage_mult = maxf(0.5, float(row_dict.get("enemy_damage_mult", 1.0)))
	difficulty_elite_bonus = clampf(float(row_dict.get("elite_chance_bonus", 0.0)), 0.0, 0.5)


func _localize_content_defs() -> void:
	if enemy_defs is Dictionary:
		for kind: String in enemy_defs.keys():
			var enemy: Variant = enemy_defs[kind]
			if enemy is Dictionary:
				enemy["name"] = L10nScript.content("enemies", kind, "name", str(enemy.get("name", "")))
				enemy["role"] = L10nScript.content("enemies", kind, "role", str(enemy.get("role", "")))
	if equipment_defs is Dictionary:
		for equipment_id: String in equipment_defs.keys():
			var gear: Variant = equipment_defs[equipment_id]
			if gear is Dictionary:
				gear["name"] = L10nScript.content("equipment", equipment_id, "name", str(gear.get("name", "")))
				gear["description"] = L10nScript.content("equipment", equipment_id, "description", str(gear.get("description", "")))
	if unit_defs is Dictionary:
		for hero_id: String in unit_defs.keys():
			var unit: Variant = unit_defs[hero_id]
			if unit is Dictionary and unit.has("name"):
				unit["name"] = L10nScript.content("units", hero_id, "name", str(unit.get("name", "")))
				unit["tag"] = L10nScript.content("units", hero_id, "tag", str(unit.get("tag", "")))
				unit["description"] = L10nScript.content("units", hero_id, "description", str(unit.get("description", "")))
	if wave_defs is Dictionary:
		var scenarios: Variant = wave_defs.get("diagnostic_scenarios", [])
		if scenarios is Array:
			for scenario: Variant in scenarios:
				if scenario is Dictionary:
					var wave_id: String = str(scenario.get("id", ""))
					scenario["name"] = L10nScript.content("waves", wave_id, "name", str(scenario.get("name", "")))