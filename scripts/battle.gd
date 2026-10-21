extends Node2D

signal battle_finished(result: Dictionary)
signal status_changed(status: Dictionary)
signal feedback(kind: String, position: Vector2, amount: float, tint: Color)
signal intermission_started(next_wave: int) # Retained for older callers; ritual has no intermission.

const CENTER: Vector2 = Vector2(450, 350)
const RADII: Array[float] = [100.0, 175.0, 245.0]
const RING_RADIUS: float = 175.0
const SECTOR_NAMES: Array[String] = ["NORTE", "ESTE", "SUR", "OESTE"]
const TREE_ATTACK_TARGET_RADIUS: float = 65.0
const TREE_ATTACK_COOLDOWN_MAX: float = 1.8
const TREE_ATTACK_DAMAGE: float = 16.0
const TREE_ATTACK_PUSH: float = 14.0
const TREE_ATTACK_INTERRUPT: float = 0.35
const ADDON_RADIUS: float = 75.0
const ADDON_RANGE: float = 220.0
const ADDON_DAMAGE: float = 10.0
const ADDON_COOLDOWN: float = 1.8
const ADDON_INITIAL_DELAYS: Array[float] = [0.3, 1.1]
const ADDON_RNG_SEED_OFFSET: int = 104729
const MOBILE_MOVE_SPEED: float = 145.0
const MOBILE_HOME_LEASH: float = 100.0
const MOBILE_THREAT_RADIUS: float = 360.0
const MOBILE_TREE_CLEARANCE: float = 70.0
const MOBILE_SLOT_OFFSET: float = 18.0
const PALADIN_BLOCK_RADIUS: float = 62.0
const PALADIN_BLOCK_RELEASE_RADIUS: float = 86.0
const PALADIN_MAX_BLOCKS: int = 2
const PALADIN_GUARD_MAX: float = 120.0
const PALADIN_RETREAT_DURATION: float = 6.0
const PALADIN_STANDOFF: float = 52.0
const RANGED_STANDOFF_FACTOR: float = 0.58
var enemy_defs: Dictionary = {}
var unit_defs: Dictionary = {}
var equipment_defs: Dictionary = {}
var wave_defs: Dictionary = {}
var team: Array[String] = []
var enemies: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var defender_positions: Array[Vector2] = []
var mobile_target_ids: Array[int] = []
var guardian_guard: Array[float] = []
var guardian_retreat_timers: Array[float] = []
var guardian_block_ids: Array = []
var mobile_defenders: bool = false
var tree_addons: bool = false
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
var core_damage: float = 0.0
var skill_uses: Array[int] = [0, 0, 0, 0]
var phase_duration: float = 40.0
var encounter_schedule: Array[Dictionary] = []
var encounter_cursor: int = 0
var interrupts_confirmed: int = 0
var combo_hits: int = 0
var tree_cooldown: float = 0.0
var tree_shots: int = 0
var tree_damage_real: float = 0.0
var addon_timers: Array[float] = []
var addon_shots: int = 0
var addon_damage_real: float = 0.0
var addon_rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	visual = load("res://scripts/battle_view.gd").new()
	add_child(visual)
	visual.setup(self)
	visual.set_reduced_motion(reduced_motion)

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if is_instance_valid(visual): visual.set_reduced_motion(value)

func _load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func setup(config: Dictionary) -> void:
	enemy_defs = _load_json("res://data/enemies.json")
	unit_defs = _load_json("res://data/units.json")
	equipment_defs = _load_json("res://data/equipment.json")
	wave_defs = _load_json("res://data/waves.json")
	defense_mode = "tree" if str(config.get("defense_mode", "wall")) == "tree" else "wall"
	mobile_defenders = bool(config.get("mobile_defenders", false))
	tree_addons = bool(config.get("tree_addons", false))
	team.clear()
	for entry: Variant in config.get("team", ["archer", "mage"]):
		var key: String = str(entry)
		if unit_defs.has(key) and key not in team and team.size() < 2: team.append(key)
	for key: String in ["archer", "mage", "sentinel"]:
		if team.size() < 2 and key not in team: team.append(key)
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
	rng.seed = int(config.get("seed", 42))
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
	var formation: Array = config.get("defender_sectors", [])
	for slot: int in range(team.size()):
		attack_timers.append(0.2)
		defender_sectors.append(clampi(int(formation[slot]), 0, 3) if slot < formation.size() else slot * 2)
		mobile_target_ids.append(-1)
		guardian_guard.append(PALADIN_GUARD_MAX if team[slot] == "sentinel" else 0.0)
		guardian_retreat_timers.append(0.0)
		guardian_block_ids.append([-1, -1])
		for skill: Dictionary in unit_defs[team[slot]]["skills"]:
			cooldowns.append(0.0)
			cooldown_max.append(float(skill["cooldown"]))
	defender_positions.clear()
	for slot: int in range(team.size()): defender_positions.append(_home_position(slot))
	addon_rng.seed = int(config.get("seed", 42)) + ADDON_RNG_SEED_OFFSET
	addon_timers.clear()
	for delay: float in ADDON_INITIAL_DELAYS: addon_timers.append(delay)
	addon_shots = 0
	addon_damage_real = 0.0
	for index: int in range(4):
		ring_max[index] = 180.0 if defense_mode == "tree" else float(wave_defs.get("sector_health", 180))
		rings[index] = ring_max[index] if defense_mode == "wall" else 0.0
		shields[index] = 0.0
		damage_by_sector[index] = 0.0
	core_max = 600.0 if defense_mode == "tree" else float(wave_defs.get("core_health", 240))
	core = core_max
	ritual_duration = float(wave_defs.get("ritual_duration", 180))
	phase_duration = maxf(1.0, float(wave_defs.get("phase_duration", 40)))
	encounter_schedule.clear()
	var phases: Array = wave_defs.get("waves", [])
	for phase_index: int in range(phases.size()):
		for event: Dictionary in phases[phase_index].get("events", []):
			var scheduled: Dictionary = event.duplicate(true)
			scheduled["at"] = phase_index * phase_duration + float(event["at"])
			encounter_schedule.append(scheduled)
	encounter_schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	encounter_cursor = 0
	interrupts_confirmed = 0
	combo_hits = 0
	tree_cooldown = 0.0
	tree_shots = 0
	tree_damage_real = 0.0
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
	core_damage = 0.0
	skill_uses = [0, 0, 0, 0]
	blessings.clear()
	_emit_status()

func start_battle() -> void:
	if finished or running: return
	running = true
	wave = 1
	wave_banner_timer = 2.5
	feedback.emit("wave", CENTER, 1.0, Color("e7b76d"))
	_emit_status()

func set_paused(value: bool) -> void:
	paused = value
	_emit_status()

func set_time_scale(value: float) -> void:
	time_scale = clampf(value, 0.25, 4.0)

func select_sector(value: int) -> void:
	sector = clampi(value, 0, 3)
	_emit_status()

func tree_attack_at(world_position: Vector2) -> bool:
	if not running or paused or finished or tree_cooldown > 0.0: return false
	var target: Dictionary = {}
	var nearest_distance: float = TREE_ATTACK_TARGET_RADIUS
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var distance_to_click: float = world_position.distance_to(_enemy_position(enemy))
		if distance_to_click <= nearest_distance:
			nearest_distance = distance_to_click
			target = enemy
	if target.is_empty(): return false
	var tint: Color = Color("b9dba7")
	var target_position: Vector2 = _enemy_position(target)
	var duration: float = maxf(0.12, CENTER.distance_to(target_position) / 650.0)
	effects.append({"from": CENTER, "to": target_position, "life": duration, "duration": duration, "kind": "magic", "color": tint, "splash": 0.0, "target_id": int(target["id"]), "damage": TREE_ATTACK_DAMAGE, "push": TREE_ATTACK_PUSH, "interrupt": TREE_ATTACK_INTERRUPT, "origin": "tree"})
	tree_cooldown = TREE_ATTACK_COOLDOWN_MAX
	tree_shots += 1
	feedback.emit("magic", CENTER, 0.0, tint)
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
		addon_timers[index] = maxf(0.0, addon_timers[index] - dt)
		if addon_timers[index] <= 0.0 and _auto_addon_attack(index): addon_timers[index] = ADDON_COOLDOWN

func _auto_addon_attack(index: int) -> bool:
	var positions: Array[Vector2] = get_addon_positions()
	if index < 0 or index >= positions.size(): return false
	var pod_position: Vector2 = positions[index]
	var forward: Vector2 = pod_position - CENTER
	var candidates: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var enemy_position: Vector2 = _enemy_position(enemy)
		if forward.dot(enemy_position - CENTER) < 0.0: continue
		if pod_position.distance_to(enemy_position) > ADDON_RANGE: continue
		candidates.append(enemy)
	if candidates.is_empty(): return false
	var target: Dictionary = candidates[addon_rng.randi_range(0, candidates.size() - 1)]
	var target_position: Vector2 = _enemy_position(target)
	var duration: float = maxf(0.12, pod_position.distance_to(target_position) / 650.0)
	var tint: Color = Color("b9dba7")
	effects.append({"from": pod_position, "to": target_position, "life": duration, "duration": duration, "kind": "magic", "color": tint, "splash": 0.0, "target_id": int(target["id"]), "damage": ADDON_DAMAGE, "origin": "addon"})
	addon_shots += 1
	feedback.emit("magic", pod_position, float(index), tint)
	return true

func _unhandled_input(_event: InputEvent) -> void:
	pass # Powers select their own targets; arena clicks are not commands.

func _process(delta: float) -> void:
	if not running or paused: return
	accumulator += minf(delta, 0.25) * time_scale
	while accumulator >= 1.0 / 60.0 and running:
		step(1.0 / 60.0)
		accumulator -= 1.0 / 60.0

func step(dt: float) -> void:
	if not running or paused or finished: return
	elapsed += dt
	wave_banner_timer = maxf(0.0, wave_banner_timer - dt)
	for index: int in range(4): shields[index] = maxf(0.0, shields[index] - dt)
	for index: int in range(cooldowns.size()): cooldowns[index] = maxf(0.0, cooldowns[index] - dt)
	tree_cooldown = maxf(0.0, tree_cooldown - dt)
	_advance_waves(dt)
	_update_guardian_timers(dt)
	_update_mobile_defenders(dt)
	_update_guardian_blocks()
	_update_tree_addons(dt)
	for slot: int in range(team.size()):
		attack_timers[slot] -= dt
		if attack_timers[slot] <= 0.0:
			if not _guardian_is_retreating(slot): _auto_attack(slot)
			attack_timers[slot] += float(unit_defs[team[slot]]["interval"]) * _equipment_modifier(slot, "interval_multiplier")
	_update_effects(dt)
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) > 0.0: _update_enemy(enemy, dt)
	_remove_dead()
	if core <= 0.0: _finish(false)
	elif encounter_cursor >= encounter_schedule.size() and enemies.is_empty(): _finish(true)
	status_timer -= dt
	if status_timer <= 0.0:
		status_timer = 0.1
		_emit_status()

func _advance_waves(_dt: float) -> void:
	var phases: Array = wave_defs.get("waves", [])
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
		for member: int in range(kinds.size()):
			_spawn_enemy(false, str(kinds[member]), int(event["sector"]))
			# Wider packs may need multiple area skills; angular spacing contracts near the tree.
			enemies[-1]["angle"] = int(event["sector"]) * PI / 2.0 - PI / 2.0 + (member - (kinds.size() - 1) * 0.5) * 0.075
			spawned += 1
		phase_spawned += 1
		encounter_cursor += 1
	spawn_timer = maxf(0.0, float(encounter_schedule[encounter_cursor]["at"]) - elapsed) if encounter_cursor < encounter_schedule.size() else 0.0

func choose_blessing(_choice: String) -> bool: return false
func reduce_cooldown(_index: int) -> bool: return false

func _spawn_enemy(brute: bool, chosen_kind: String = "", entry: int = -1) -> void:
	var kind: String = chosen_kind if enemy_defs.has(chosen_kind) else ("brute" if brute else "sprout")
	var definition: Dictionary = enemy_defs[kind]
	var entry_sector: int = entry if entry >= 0 and entry < 4 else rng.randi_range(0, 3)
	enemies.append({"id": next_enemy_id, "kind": kind, "sector": entry_sector, "angle": float(entry_sector) * PI / 2.0 - PI / 2.0 + rng.randf_range(-0.44, 0.44), "distance": 315.0, "hp": float(definition["health"]), "max_hp": float(definition["health"]), "speed": float(definition["speed"]), "damage": float(definition["damage"]), "radius": float(definition["radius"]), "color": Color(str(definition["color"])), "hit": 0.0, "slow_time": 0.0, "stun_time": 0.0, "marked": 0.0, "action": "move", "windup": 0.0, "action_duration": 1.0, "recover": 0.0, "heal_timer": 6.0, "blocked_by": -1, "block_index": -1})
	next_enemy_id += 1

func _enemy_position(enemy: Dictionary) -> Vector2:
	return CENTER + Vector2.from_angle(float(enemy["angle"])) * float(enemy["distance"])

func _home_position(slot: int) -> Vector2:
	var assigned: int = defender_sectors[slot] if slot < defender_sectors.size() else slot * 2
	var angle: float = float(assigned) * PI / 2.0 - PI / 2.0
	if defender_sectors.count(assigned) > 1: angle += -0.25 if slot == 0 else 0.25
	# Inner-ring stations keep defenders clear of the tree crown and make formation matter.
	return CENTER + Vector2.from_angle(angle) * 145.0

func _slot_position(slot: int) -> Vector2:
	if mobile_defenders and slot >= 0 and slot < defender_positions.size(): return defender_positions[slot]
	return _home_position(slot)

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
	feedback.emit("guard_break", _slot_position(slot), PALADIN_RETREAT_DURATION, Color(str(unit_defs[team[slot]]["color"])))

func _update_guardian_timers(dt: float) -> void:
	for slot: int in range(team.size()):
		if team[slot] != "sentinel" or not _guardian_is_retreating(slot): continue
		guardian_retreat_timers[slot] = maxf(0.0, guardian_retreat_timers[slot] - dt)
		if guardian_retreat_timers[slot] <= 0.0:
			guardian_guard[slot] = PALADIN_GUARD_MAX
			feedback.emit("guard_return", _slot_position(slot), PALADIN_GUARD_MAX, Color(str(unit_defs[team[slot]]["color"])))

func _update_guardian_blocks() -> void:
	for slot: int in range(team.size()):
		if team[slot] != "sentinel": continue
		if _guardian_is_retreating(slot) or guardian_guard[slot] <= 0.0:
			_clear_guardian_blocks(slot)
			continue
		var retained: Array[int] = [-1, -1]
		for block_index: int in range(mini(PALADIN_MAX_BLOCKS, guardian_block_ids[slot].size())):
			var enemy: Dictionary = _find_enemy_by_id(int(guardian_block_ids[slot][block_index]))
			if enemy.is_empty(): continue
			var current_owner: int = int(enemy.get("blocked_by", -1))
			if current_owner >= 0 and current_owner != slot: continue
			if _slot_position(slot).distance_to(_enemy_position(enemy)) > PALADIN_BLOCK_RELEASE_RADIUS:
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
				if distance_to_guardian > PALADIN_BLOCK_RADIUS: continue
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
	for key: String in ["hit", "slow_time", "stun_time", "marked"]: enemy[key] = maxf(0.0, float(enemy[key]) - dt)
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
				for ally: Dictionary in _healable_allies(enemy):
					var actual_heal: float = minf(float(ally["max_hp"]) - float(ally["hp"]), float(definition.get("heal_amount", 20.0)))
					ally["hp"] = float(ally["hp"]) + actual_heal
					feedback.emit("heal", _enemy_position(ally), actual_heal, Color("d6a3c8"))
			else: _enemy_impact(enemy)
			enemy["action"] = "recover"
			enemy["recover"] = float(definition["recovery"])
		return
	if str(enemy["kind"]) == "shaman":
		if float(enemy["heal_timer"]) <= 0.0 and not _healable_allies(enemy).is_empty():
			enemy["heal_timer"] = float(definition.get("heal_interval", 6.0))
			enemy["action"] = "heal"
			enemy["windup"] = float(definition.get("heal_windup", 2.0))
			enemy["action_duration"] = float(enemy["windup"])
			feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("d6a3c8"))
			return
	if int(enemy.get("blocked_by", -1)) >= 0:
		enemy["action"] = "windup"
		enemy["windup"] = float(definition["windup"])
		enemy["action_duration"] = float(definition["windup"])
		if str(enemy["kind"]) == "brute": feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("e4ab68"))
		return
	var target_radius: float = RING_RADIUS if rings[int(enemy["sector"])] > 0.0 else 38.0
	if float(enemy["distance"]) > target_radius + 12.0:
		var slow: float = 0.45 if float(enemy["slow_time"]) > 0.0 else 1.0
		enemy["distance"] = maxf(target_radius + 12.0, float(enemy["distance"]) - float(enemy["speed"]) * slow * dt)
	else:
		enemy["action"] = "windup"
		enemy["windup"] = float(definition["windup"])
		enemy["action_duration"] = float(definition["windup"])
		if str(enemy["kind"]) == "brute": feedback.emit("warning", _enemy_position(enemy), float(enemy["windup"]), Color("e4ab68"))

func _enemy_impact(enemy: Dictionary) -> void:
	var side: int = int(enemy["sector"])
	var blocked_by: int = int(enemy.get("blocked_by", -1))
	if blocked_by >= 0:
		if blocked_by < team.size() and team[blocked_by] == "sentinel" and not _guardian_is_retreating(blocked_by) and guardian_guard[blocked_by] > 0.0:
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
	if float(enemy["distance"]) > target_radius + 14.0: return
	var raw_damage: float = float(enemy["damage"])
	var damage: float = raw_damage * (0.25 if shields[side] > 0.0 else 1.0)
	var health_before: float = rings[side] if rings[side] > 0.0 else core
	damage_prevented += minf(raw_damage, health_before) - minf(damage, health_before)
	if rings[side] > 0.0:
		var before: float = rings[side]
		rings[side] = maxf(0.0, rings[side] - damage)
		damage_by_sector[side] += before - rings[side]
		if rings[side] <= 0.0: feedback.emit("ring", _enemy_position(enemy), float(side), Color("d9c193"))
	else:
		var before: float = core
		core = maxf(0.0, core - damage)
		var actual: float = before - core
		damage_by_sector[side] += actual
		core_damage += actual
	feedback.emit("wall_hit", _enemy_position(enemy), damage, Color("d09b6d"))

func _equipment_modifier(slot: int, modifier: String) -> float:
	# Keep unit data immutable: only normal-attack damage and cadence use gear.
	var gear: Dictionary = equipment_defs.get(str(equipment.get(team[slot], "balanced")), {})
	return maxf(0.01, float(gear.get(modifier, 1.0)))

func _auto_attack(slot: int) -> void:
	var definition: Dictionary = unit_defs[team[slot]]
	var nearest: Dictionary = {}
	var priority: float = INF
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0: continue
		var distance: float = _slot_position(slot).distance_to(_enemy_position(enemy))
		var focus_bonus: float = 55.0 if slot < mobile_target_ids.size() and int(enemy["id"]) == mobile_target_ids[slot] else 0.0
		var rank: float = distance - focus_bonus - (24.0 if int(enemy["sector"]) == defender_sectors[slot] else 0.0)
		if distance <= float(definition["range"]) and rank < priority:
			priority = rank
			nearest = enemy
	if nearest.is_empty(): return
	if str(definition.get("attack_kind", "ranged")) == "melee":
		var origin: Vector2 = _slot_position(slot)
		var forward: Vector2 = origin.direction_to(_enemy_position(nearest))
		var tint: Color = Color(str(definition["color"]))
		var hit_count: int = 0
		var targets: Array[Dictionary] = [nearest]
		for enemy: Dictionary in enemies:
			if int(enemy["id"]) != int(nearest["id"]): targets.append(enemy)
		for enemy: Dictionary in targets:
			if float(enemy["hp"]) <= 0.0: continue
			var offset: Vector2 = _enemy_position(enemy) - origin
			if offset.length() > float(definition["range"]) or forward.dot(offset.normalized()) < 0.707: continue
			var damage: float = float(definition["damage"]) * _equipment_modifier(slot, "damage_multiplier")
			_deal_damage(enemy, damage * (1.25 if float(enemy["marked"]) > 0.0 else 1.0), tint)
			hit_count += 1
			if hit_count >= int(definition.get("cleave_targets", 1)): break
		effects.append({"from": origin, "to": _enemy_position(nearest), "life": 0.22, "duration": 0.22, "kind": "slash", "color": tint})
		feedback.emit("shot", origin, float(slot), tint)
		return
	var duration: float = maxf(0.12, _slot_position(slot).distance_to(_enemy_position(nearest)) / 650.0)
	var kind: String = "magic" if team[slot] == "mage" else "arrow"
	effects.append({"from": _slot_position(slot), "to": _enemy_position(nearest), "life": duration, "duration": duration, "kind": kind, "color": Color(str(definition["color"])), "splash": float(definition.get("splash", 0)), "target_id": int(nearest["id"]), "damage": float(definition["damage"]) * _equipment_modifier(slot, "damage_multiplier")})
	feedback.emit("magic" if kind == "magic" else "shot", _slot_position(slot), float(slot), Color(str(definition["color"])))

func _update_effects(dt: float) -> void:
	for effect: Dictionary in effects:
		effect["life"] = float(effect["life"]) - dt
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
			for enemy: Dictionary in enemies:
				if int(enemy["id"]) == int(target["id"]) or (float(effect["splash"]) > 0.0 and impact.distance_to(_enemy_position(enemy)) <= float(effect["splash"])):
					var hp_before: float = float(enemy["hp"])
					var impact_damage: float = float(effect["damage"]) * (1.25 if float(enemy["marked"]) > 0.0 else 1.0)
					_deal_damage(enemy, impact_damage, effect["color"])
					if str(effect.get("origin", "")) == "tree":
						tree_damage_real += maxf(0.0, hp_before - float(enemy["hp"]))
						if float(enemy["hp"]) > 0.0:
							enemy["distance"] = minf(330.0, float(enemy["distance"]) + float(effect.get("push", TREE_ATTACK_PUSH)))
							_interrupt(enemy, float(effect.get("interrupt", TREE_ATTACK_INTERRUPT)))
					elif str(effect.get("origin", "")) == "addon":
						addon_damage_real += maxf(0.0, hp_before - float(enemy["hp"]))
	effects = effects.filter(func(effect: Dictionary) -> bool: return float(effect["life"]) > 0.0)
	_remove_dead()

func _deal_damage(enemy: Dictionary, damage: float, tint: Color) -> void:
	if float(enemy["hp"]) <= 0.0: return
	enemy["hp"] = maxf(0.0, float(enemy["hp"]) - damage)
	enemy["hit"] = 0.12
	feedback.emit("hit", _enemy_position(enemy), damage, tint)

func _interrupt(enemy: Dictionary, duration: float) -> void:
	if float(enemy["hp"]) <= 0.0: return
	var confirmed: bool = str(enemy["action"]) in ["windup", "heal"] and float(enemy["windup"]) > 0.0 and float(enemy["stun_time"]) <= 0.0
	enemy["action"] = "recover"
	enemy["recover"] = 2.0 if confirmed else 0.7
	enemy["windup"] = 0.0
	enemy["stun_time"] = duration
	if confirmed:
		interrupts_confirmed += 1
		feedback.emit("interrupt", _enemy_position(enemy), duration, Color("ead8a5"))

func _remove_dead() -> void:
	for index: int in range(enemies.size() - 1, -1, -1):
		if float(enemies[index]["hp"]) <= 0.0:
			var dead_id: int = int(enemies[index]["id"])
			feedback.emit("death", _enemy_position(enemies[index]), 0.0, enemies[index]["color"])
			enemies.remove_at(index)
			for slot: int in range(guardian_block_ids.size()):
				for block_index: int in range(guardian_block_ids[slot].size()):
					if int(guardian_block_ids[slot][block_index]) == dead_id: guardian_block_ids[slot][block_index] = -1
			kills += 1

func _enemy_threat(enemy: Dictionary) -> float:
	var active: bool = float(enemy.get("stun_time", 0.0)) <= 0.0
	var action_bonus: float = 0.0
	if active and str(enemy["action"]) == "heal": action_bonus = 150.0
	elif active and str(enemy["action"]) == "windup": action_bonus = 120.0
	var breach_bonus: float = 65.0 if rings[int(enemy["sector"])] <= 0.0 else 0.0
	return action_bonus + breach_bonus + maxf(0.0, 315.0 - float(enemy["distance"])) * 0.55 + float(enemy["hp"]) * 0.15

func _select_skill_target(index: int) -> Dictionary:
	var selection: Dictionary = {"kind": "", "position": CENTER, "label": "Sin objetivo útil", "valid": false, "radius": 0.0, "sector": -1, "target_ids": []}
	if index < 0 or index >= cooldowns.size(): return selection
	var slot: int = index / 2
	var skill: Dictionary = unit_defs[team[slot]]["skills"][index % 2]
	var kind: String = str(skill["kind"])
	selection["kind"] = kind
	if kind == "mend":
		if core < core_max:
			selection.merge({"position": CENTER, "label": "Árbol herido" if defense_mode == "tree" else "Cristal herido", "valid": true}, true)
			return selection
		var paladin_slot: int = team.find("sentinel")
		if paladin_slot >= 0 and not _guardian_is_retreating(paladin_slot) and guardian_guard[paladin_slot] < PALADIN_GUARD_MAX:
			selection.merge({"position": _slot_position(paladin_slot), "label": "Guardia del paladín", "valid": true, "guardian_slot": paladin_slot}, true)
			return selection
		var most_missing: float = 0.0
		for side: int in range(4):
			var missing: float = ring_max[side] - rings[side]
			if rings[side] > 0.0 and missing > most_missing:
				most_missing = missing
				selection.merge({"sector": side, "position": CENTER + Vector2.from_angle(side * PI / 2.0 - PI / 2.0) * RING_RADIUS, "label": "Muralla más dañada", "valid": true}, true)
		return selection
	if kind == "ward":
		var pressure: Array[float] = [0.0, 0.0, 0.0, 0.0]
		var duration: float = float(skill["duration"]) + (2.0 if int(talents.get(team[slot], 0)) == 0 else 0.0)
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
		for side: int in range(4):
			if pressure[side] > highest:
				highest = pressure[side]
				selection.merge({"sector": side, "position": CENTER + Vector2.from_angle(side * PI / 2.0 - PI / 2.0) * (RING_RADIUS if rings[side] > 0.0 else 38.0), "label": "Impacto inminente", "valid": true}, true)
		return selection
	var best_score: float = -INF
	for candidate: Dictionary in enemies:
		if float(candidate["hp"]) <= 0.0: continue
		var point: Vector2 = _enemy_position(candidate)
		var ids: Array[int] = []
		var score: float = 0.0
		if kind == "piercing":
			ids.append(int(candidate["id"]))
			score = _enemy_threat(candidate)
		else:
			for enemy: Dictionary in enemies:
				if float(enemy["hp"]) <= 0.0 or point.distance_to(_enemy_position(enemy)) > 75.0: continue
				ids.append(int(enemy["id"]))
				var useful_damage: float = minf(float(enemy["hp"]), float(skill.get("damage", 0.0)) * (1.6 if kind == "burst" and float(enemy["slow_time"]) > 0.0 else 1.0))
				score += useful_damage + _enemy_threat(enemy) * (0.5 if kind == "roots" else 0.08)
				if kind == "roots" and float(enemy["slow_time"]) <= 0.0: score += 15.0
		if score > best_score:
			best_score = score
			var label: String = "%s · amenaza prioritaria" % str(enemy_defs[str(candidate["kind"])].get("name", candidate["kind"])) if kind == "piercing" else ("1 enemigo" if ids.size() == 1 else "%d enemigos agrupados" % ids.size())
			if kind in ["roots", "piercing"]:
				for affected: Dictionary in enemies:
					if int(affected["id"]) not in ids or float(affected["hp"]) <= 0.0 or float(affected["stun_time"]) > 0.0: continue
					if str(affected["action"]) == "heal":
						label = "Chamán canaliza · interrumpe"
						break
					if str(affected["action"]) == "windup" and str(affected["kind"]) == "brute": label = "Demoledor prepara golpe · corta o protege"
			selection.merge({"position": point, "label": label, "valid": true, "radius": 0.0 if kind == "piercing" else 75.0, "target_ids": ids}, true)
	return selection

func cast_ability(index: int) -> bool:
	if not running or paused or finished or index < 0 or index >= cooldowns.size() or cooldowns[index] > 0.0: return false
	var slot: int = index / 2
	var skill: Dictionary = unit_defs[team[slot]]["skills"][index % 2]
	var kind: String = str(skill["kind"])
	var talent: int = int(talents.get(team[slot], 0))
	var tint: Color = Color(str(unit_defs[team[slot]]["color"]))
	var selection: Dictionary = _select_skill_target(index)
	if not bool(selection["valid"]): return false
	var target_sector: int = int(selection["sector"])
	var guardian_slot: int = int(selection.get("guardian_slot", -1))
	var target_position: Vector2 = selection["position"]
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in enemies:
		if int(enemy["id"]) in selection["target_ids"] and float(enemy["hp"]) > 0.0: targets.append(enemy)
	if kind == "mend":
		var actual_heal: float = 0.0
		if guardian_slot >= 0:
			var guardian_repair: float = float(skill["heal"]) * (1.5 if talent == 1 and guardian_guard[guardian_slot] < PALADIN_GUARD_MAX * 0.5 else 1.0)
			actual_heal = minf(PALADIN_GUARD_MAX - guardian_guard[guardian_slot], guardian_repair)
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
		feedback.emit("heal", target_position, actual_heal, tint)
	elif kind == "ward":
		shields[target_sector] = float(skill["duration"]) + (2.0 if talent == 0 else 0.0)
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
			_deal_damage(enemy, damage, tint)
			if kind == "roots":
				enemy["slow_time"] = float(skill["duration"]) + (2.0 if talent == 0 else 0.0)
				_interrupt(enemy, 0.35)
			if kind == "piercing" and talent == 0: _interrupt(enemy, 0.8)
			if kind == "volley" and talent == 1: enemy["marked"] = 6.0
			if kind == "burst" and talent == 1:
				enemy["distance"] = minf(325.0, float(enemy["distance"]) + 24.0)
				_interrupt(enemy, 0.25)
			effects.append({"from": _slot_position(slot), "to": _enemy_position(enemy), "life": 0.35, "duration": 0.35, "kind": "skill", "color": tint, "splash": 28.0})
		_remove_dead()
		skill_kills += kills - before
	cooldowns[index] = cooldown_max[index]
	abilities_used += 1
	skill_uses[index] += 1
	feedback.emit("skill", target_position, float(index), tint)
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
		states.append({"slot": slot, "unit": team[slot], "position": _slot_position(slot), "guard": guard_hp, "guard_max": PALADIN_GUARD_MAX if is_paladin else 0.0, "retreating": retreat_remaining > 0.0, "retreat_remaining": retreat_remaining, "blocked_enemies": blocked_ids.size(), "blocked_enemy_ids": blocked_ids})
	return states

func get_status() -> Dictionary:
	var skill_targets: Array[Dictionary] = []
	for index: int in range(cooldowns.size()): skill_targets.append(_select_skill_target(index))
	var fractions: Array[float] = []
	for index: int in range(4): fractions.append(rings[index] / ring_max[index])
	var threats: Array[int] = [0, 0, 0, 0]
	for enemy: Dictionary in enemies: threats[int(enemy["sector"])] += 1
	var phases: Array = wave_defs.get("waves", [])
	var definition: Dictionary = phases[clampi(wave - 1, 0, phases.size() - 1)] if not phases.is_empty() else {}
	var next_kind: String = ""
	var next_sector: int = -1
	var next_encounter: Dictionary = {}
	var next_encounter_alert: String = "Últimas amenazas · completa el ritual"
	if encounter_cursor < encounter_schedule.size():
		var upcoming: Dictionary = encounter_schedule[encounter_cursor]
		var kinds: Array = upcoming["enemies"]
		next_kind = str(kinds[0]) if not kinds.is_empty() else ""
		next_sector = int(upcoming["sector"])
		var label: String = "Grupo de %d enemigos" % kinds.size()
		if "shaman" in kinds: label = "Chamán con escolta"
		elif "brute" in kinds: label = "Demoledor con escolta"
		next_encounter_alert = "%s en %d s" % [label, ceili(maxf(0.0, float(upcoming["at"]) - elapsed))]
		next_encounter = {"at": upcoming["at"], "in": maxf(0.0, float(upcoming["at"]) - elapsed), "sector": next_sector, "enemies": kinds.duplicate(), "count": kinds.size(), "label": label}
	var opportunity: String = "Reserva poderes para la próxima amenaza"
	var cleanup_phase: bool = encounter_cursor >= encounter_schedule.size()
	var urgent_time: float = INF
	for enemy: Dictionary in enemies:
		if float(enemy["hp"]) <= 0.0 or float(enemy["stun_time"]) > 0.0: continue
		if str(enemy["action"]) == "heal" and float(enemy["windup"]) < urgent_time:
			urgent_time = float(enemy["windup"])
			opportunity = "Chamán canaliza · interrumpe"
		elif str(enemy["kind"]) == "brute" and str(enemy["action"]) == "windup" and float(enemy["windup"]) < urgent_time:
			urgent_time = float(enemy["windup"])
			opportunity = "Demoledor prepara golpe · corta o protege"
	if urgent_time == INF:
		for target: Dictionary in skill_targets:
			if target["kind"] in ["volley", "roots", "burst"] and target["target_ids"].size() >= 3:
				opportunity = "Grupo de %d · combina control y daño de área" % target["target_ids"].size()
				break
	var status: Dictionary = {"wave": wave, "wave_total": phases.size(), "wave_name": str(definition.get("name", "Preparación")), "enemies": enemies.size(), "rings": fractions, "shields": shields.duplicate(), "core": core / core_max, "defense_mode": defense_mode, "elapsed": elapsed, "sector": sector, "cooldowns": cooldowns.duplicate(), "cooldown_max": cooldown_max.duplicate(), "running": running, "paused": paused, "threats": threats, "wave_progress": fmod(elapsed, phase_duration) / phase_duration, "wave_remaining": enemies.size(), "next_spawn": maxf(0.0, spawn_timer), "wave_banner": wave_banner_timer, "abilities_used": abilities_used, "skill_kills": skill_kills, "awaiting_choice": false, "composition": definition.get("composition", []), "entries": definition.get("sectors", []), "blessings": [], "ritual_progress": clampf(elapsed / ritual_duration, 0.0, 1.0), "ritual_remaining": maxf(0.0, ritual_duration - elapsed), "damage_by_sector": damage_by_sector.duplicate(), "next_kind": next_kind, "next_sector": next_sector, "skill_targets": skill_targets, "next_encounter": next_encounter, "next_encounter_alert": next_encounter_alert, "opportunity": opportunity, "interrupts_confirmed": interrupts_confirmed, "combo_hits": combo_hits, "tree_cooldown": tree_cooldown, "tree_cooldown_max": TREE_ATTACK_COOLDOWN_MAX, "tree_shots": tree_shots, "tree_damage_real": tree_damage_real, "cleanup_phase": cleanup_phase, "total_spawned": spawned, "spawned_remaining": enemies.size(), "encounters_remaining": encounter_schedule.size() - encounter_cursor, "mobile_defenders": mobile_defenders, "defender_positions": defender_positions.duplicate(), "tree_addons": tree_addons, "addons_active": tree_addons, "addon_positions": get_addon_positions(), "addon_cooldowns": addon_timers.duplicate(), "addon_shots": addon_shots, "addon_damage_real": addon_damage_real}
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
	status.merge({"paladin_guard": paladin_guard, "paladin_guard_max": paladin_guard_max, "paladin_retreat": paladin_retreat, "blocked_enemies": blocked_enemies, "guardian_states": guardian_states}, true)
	return status

func _emit_status() -> void: status_changed.emit(get_status())

func _finish(won: bool) -> void:
	if finished: return
	finished = true
	running = false
	_emit_status()
	feedback.emit("win" if won else "lose", CENTER, 0.0, Color("e7b76d"))
	battle_finished.emit({"won": won, "kills": kills, "elapsed": elapsed, "waves": wave, "reward": 0, "abilities_used": abilities_used, "skill_kills": skill_kills, "core": core / core_max, "defense_mode": defense_mode, "mobile_defenders": mobile_defenders, "tree_addons": tree_addons, "blessings": [], "damage_by_sector": damage_by_sector.duplicate(), "talents": talents.duplicate(), "equipment": equipment.duplicate(), "damage_prevented": damage_prevented, "healing_real": healing_real, "core_damage": core_damage, "skill_uses": skill_uses.duplicate(), "interrupts_confirmed": interrupts_confirmed, "combo_hits": combo_hits, "tree_shots": tree_shots, "tree_damage_real": tree_damage_real, "addon_shots": addon_shots, "addon_damage_real": addon_damage_real})

func debug_win() -> void: _finish(true)
func debug_lose() -> void:
	core = 0.0
	_finish(false)
