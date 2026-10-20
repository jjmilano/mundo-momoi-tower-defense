extends Node2D

signal battle_finished(result: Dictionary)
signal status_changed(status: Dictionary)
signal feedback(kind: String, position: Vector2, amount: float, tint: Color)
signal intermission_started(next_wave: int)

const CENTER: Vector2 = Vector2(450, 350)
const RADII: Array[float] = [100.0, 175.0, 245.0]
const SECTOR_NAMES: Array[String] = ["NORTE", "ESTE", "SUR", "OESTE"]
var enemy_defs: Dictionary = {}
var unit_defs: Dictionary = {}
var wave_defs: Dictionary = {}
var team: Array[String] = []
var enemies: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var rings: Array[float] = [190.0, 240.0, 290.0]
var ring_max: Array[float] = [190.0, 240.0, 290.0]
var core: float = 240.0
var core_max: float = 240.0
var cooldowns: Array[float] = []
var cooldown_max: Array[float] = []
var attack_timers: Array[float] = []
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
var defender_sectors: Array[int] = []
var awaiting_choice: bool = false
var damage_multiplier: float = 1.0
var cooldown_multiplier: float = 1.0
var blessings: Array[String] = []

func _ready() -> void:
	visual = load("res://scripts/battle_view.gd").new()
	add_child(visual)
	visual.setup(self)
	visual.set_reduced_motion(reduced_motion)

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if is_instance_valid(visual):
		visual.set_reduced_motion(value)

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}

func setup(config: Dictionary) -> void:
	enemy_defs = _load_json("res://data/enemies.json")
	unit_defs = _load_json("res://data/units.json")
	wave_defs = _load_json("res://data/waves.json")
	team.clear()
	var requested: Array = config.get("team", ["archer", "mage"])
	for item: Variant in requested:
		var key: String = str(item)
		if unit_defs.has(key) and team.size() < 3:
			team.append(key)
	rng.seed = int(config.get("seed", 42))
	enemies.clear()
	effects.clear()
	cooldowns.clear()
	cooldown_max.clear()
	attack_timers.clear()
	for key: String in team:
		var definition: Dictionary = unit_defs[key]
		cooldowns.append(0.0)
		cooldown_max.append(float(definition.get("cooldown", 12.0)))
		attack_timers.append(0.2)
	defender_sectors.clear()
	var formation: Array = config.get("defender_sectors", [])
	for slot: int in range(team.size()):
		defender_sectors.append(clampi(int(formation[slot]), 0, 3) if slot < formation.size() else slot * 2)
	var health: Array = wave_defs.get("ring_health", [190, 240, 290])
	var health_multiplier: float = 1.0 + 0.15 * clampi(int(config.get("upgrades", 0)), 0, 2)
	for index: int in range(3):
		ring_max[index] = float(health[index]) * health_multiplier
		rings[index] = ring_max[index]
	core_max = float(wave_defs.get("core_health", 240)) * health_multiplier
	core = core_max
	running = false
	paused = false
	finished = false
	elapsed = 0.0
	wave = 0
	spawned = 0
	kills = 0
	sector = 0
	spawn_timer = 3.0
	abilities_used = 0
	skill_kills = 0
	impact_timer = 0.0
	wave_banner_timer = 0.0
	awaiting_choice = false
	damage_multiplier = 1.0
	cooldown_multiplier = 1.0
	blessings.clear()
	_emit_status()
	queue_redraw()

func start_battle() -> void:
	if finished or running:
		return
	running = true
	wave = 1
	wave_banner_timer = 2.5
	feedback.emit("wave", CENTER, 1.0, Color("e7b76d"))
	var waves: Array = wave_defs.get("waves", [])
	if not waves.is_empty():
		var definition: Dictionary = waves[0]
		spawn_timer = float(definition.get("delay", 3))
	_emit_status()

func set_paused(value: bool) -> void:
	paused = value
	_emit_status()
	queue_redraw()

func set_time_scale(value: float) -> void:
	time_scale = clampf(value, 0.25, 4.0)

func select_sector(value: int) -> void:
	sector = clampi(value, 0, 3)
	_emit_status()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			var point: Vector2 = get_local_mouse_position()
			if point.x >= 0 and point.x <= 900 and point.y >= 35 and point.y <= 680:
				var offset: Vector2 = point - CENTER
				select_sector(posmod(int(floor((offset.angle() + PI / 4.0) / (PI / 2.0))) + 1, 4))

func _process(delta: float) -> void:
	if not running or paused or awaiting_choice:
		return
	var dt: float = delta * time_scale
	elapsed += dt
	impact_timer -= dt
	wave_banner_timer = maxf(0.0, wave_banner_timer - dt)
	var previous_rings: Array[float] = rings.duplicate()
	for index: int in range(cooldowns.size()):
		cooldowns[index] = maxf(0.0, cooldowns[index] - dt)
		attack_timers[index] -= dt
		if attack_timers[index] <= 0:
			_auto_attack(index)
			var definition: Dictionary = unit_defs[team[index]]
			attack_timers[index] = float(definition.get("interval", 1))
	_advance_waves(dt)
	if awaiting_choice or finished:
		return
	var target_radius: float = 38.0
	var target_ring: int = -1
	for index: int in range(2, -1, -1):
		if rings[index] > 0:
			target_ring = index
			target_radius = RADII[index]
			break
	for enemy: Dictionary in enemies:
		enemy["hit"] = maxf(0.0, float(enemy.get("hit", 0.0)) - dt)
		enemy["slow_time"] = maxf(0.0, float(enemy.get("slow_time", 0.0)) - dt)
		var radius: float = float(enemy["distance"])
		if radius > target_radius + 12:
			var slow: float = 0.45 if float(enemy["slow_time"]) > 0.0 else 1.0
			enemy["distance"] = maxf(target_radius + 12, radius - float(enemy["speed"]) * slow * dt)
		else:
			var damage: float = float(enemy["damage"]) * dt
			if target_ring >= 0:
				rings[target_ring] = maxf(0, rings[target_ring] - damage)
			else:
				core = maxf(0, core - damage)
			if impact_timer <= 0.0:
				feedback.emit("wall_hit", _enemy_position(enemy), damage, Color("d09b6d"))
				impact_timer = 0.4
		if str(enemy.get("kind", "")) == "shaman":
			enemy["heal_timer"] = float(enemy.get("heal_timer", 2.0)) - dt
			if float(enemy["heal_timer"]) <= 0.0:
				enemy["heal_timer"] = 2.0
				for ally: Dictionary in enemies:
					if ally == enemy or float(ally["hp"]) >= float(ally["max_hp"]):
						continue
					if _enemy_position(enemy).distance_to(_enemy_position(ally)) <= 85.0:
						ally["hp"] = minf(float(ally["max_hp"]), float(ally["hp"]) + 8.0)
						feedback.emit("heal", _enemy_position(ally), 8.0, Color("d6a3c8"))
	for index: int in range(3):
		if previous_rings[index] > 0.0 and rings[index] <= 0.0:
			feedback.emit("ring", CENTER + Vector2(0, RADII[index]), float(index), Color("d9c193"))
	for effect: Dictionary in effects:
		effect["life"] = float(effect["life"]) - dt
	effects = effects.filter(func(effect: Dictionary) -> bool: return float(effect["life"]) > 0)
	if core <= 0:
		_finish(false)
	status_timer -= dt
	if status_timer <= 0:
		status_timer = 0.1
		_emit_status()
	queue_redraw()

func _advance_waves(dt: float) -> void:
	if awaiting_choice:
		return
	var waves: Array = wave_defs.get("waves", [])
	if wave < 1 or wave > waves.size():
		return
	var definition: Dictionary = waves[wave - 1]
	spawn_timer -= dt
	if spawned < int(definition.get("count", 12)) and spawn_timer <= 0:
		spawned += 1
		var composition: Array = definition.get("composition", [])
		var spawn_sectors: Array = definition.get("sectors", [])
		var kind: String = str(composition[(spawned - 1) % composition.size()]) if not composition.is_empty() else ""
		var entry: int = int(spawn_sectors[(spawned - 1) % spawn_sectors.size()]) if not spawn_sectors.is_empty() else -1
		_spawn_enemy(spawned % int(definition.get("brute_every", 5)) == 0, kind, entry)
		spawn_timer += float(definition.get("interval", 2.0))
	if spawned >= int(definition.get("count", 12)) and enemies.is_empty():
		if wave == waves.size():
			_finish(true)
		else:
			wave += 1
			spawned = 0
			var next_wave: Dictionary = waves[wave - 1]
			spawn_timer = float(next_wave.get("delay", 8))
			awaiting_choice = true
			_emit_status()
			intermission_started.emit(wave)

func choose_blessing(choice: String) -> bool:
	if not awaiting_choice or choice not in ["roots", "focus", "haste"]:
		return false
	match choice:
		"roots":
			for index: int in range(3):
				if rings[index] > 0:
					rings[index] = minf(ring_max[index], rings[index] + ring_max[index] * 0.30)
			core = minf(core_max, core + core_max * 0.20)
		"focus": damage_multiplier *= 1.15
		"haste": cooldown_multiplier *= 0.85
	blessings.append(choice)
	awaiting_choice = false
	for slot: int in range(cooldowns.size()):
		cooldowns[slot] = 0.0
	wave_banner_timer = 2.5
	feedback.emit("wave", CENTER, float(wave), Color("e7b76d"))
	_emit_status()
	return true

func _spawn_enemy(brute: bool, chosen_kind: String = "", entry: int = -1) -> void:
	var kind: String = chosen_kind if enemy_defs.has(chosen_kind) else ("brute" if brute else "sprout")
	var definition: Dictionary = enemy_defs.get(kind, {})
	var enemy_sector: int = entry if entry >= 0 and entry < 4 else rng.randi_range(0, 3)
	var angle: float = float(enemy_sector) * PI / 2.0 - PI / 2.0 + rng.randf_range(-0.5, 0.5)
	enemies.append({"angle": angle, "sector": enemy_sector, "distance": 310.0, "hp": float(definition.get("health", 34)), "max_hp": float(definition.get("health", 34)), "speed": float(definition.get("speed", 25)), "damage": float(definition.get("damage", 3)), "radius": float(definition.get("radius", 10)), "color": Color(str(definition.get("color", "b97585")))})
	enemies[-1]["kind"] = kind
	enemies[-1]["hit"] = 0.0
	enemies[-1]["slow_time"] = 0.0

func _enemy_position(enemy: Dictionary) -> Vector2:
	return CENTER + Vector2.from_angle(float(enemy["angle"])) * float(enemy["distance"])

func _slot_position(slot: int) -> Vector2:
	var assigned: int = defender_sectors[slot] if slot < defender_sectors.size() else slot * 2
	var angle: float = float(assigned) * PI / 2.0 - PI / 2.0
	if defender_sectors.count(assigned) > 1:
		angle += -0.25 if slot == 0 else 0.25
	return CENTER + Vector2.from_angle(angle) * 78.0

func _auto_attack(slot: int) -> void:
	var definition: Dictionary = unit_defs[team[slot]]
	var nearest: int = -1
	var distance: float = INF
	var max_range: float = float(definition.get("range", 340))
	for index: int in range(enemies.size()):
		var current: float = _slot_position(slot).distance_to(_enemy_position(enemies[index]))
		var assigned: int = defender_sectors[slot] if slot < defender_sectors.size() else 0
		var priority: float = current - (80.0 if int(enemies[index]["sector"]) == assigned else 0.0)
		if current <= max_range and priority < distance:
			distance = priority
			nearest = index
	if nearest < 0:
		return
	var target: Vector2 = _enemy_position(enemies[nearest])
	var splash: float = float(definition.get("splash", 0))
	for index: int in range(enemies.size()):
		if index == nearest or (splash > 0 and target.distance_to(_enemy_position(enemies[index])) < splash):
			_deal_damage(enemies[index], float(definition.get("damage", 15)) * damage_multiplier, Color(str(definition.get("color", "ffffff"))))
	var is_magic: bool = team[slot] == "mage"
	effects.append({"from": _slot_position(slot), "to": target, "life": 0.28, "duration": 0.28, "kind": "magic" if is_magic else "arrow", "color": Color(str(definition.get("color", "ffffff"))), "splash": splash})
	feedback.emit("magic" if is_magic else "shot", _slot_position(slot), float(slot), Color(str(definition.get("color", "ffffff"))))
	_remove_dead()

func _deal_damage(enemy: Dictionary, damage: float, tint: Color) -> void:
	enemy["hp"] = float(enemy["hp"]) - damage
	enemy["hit"] = 0.12
	feedback.emit("hit", _enemy_position(enemy), damage, tint)

func _remove_dead() -> void:
	for index: int in range(enemies.size() - 1, -1, -1):
		if float(enemies[index]["hp"]) <= 0:
			feedback.emit("death", _enemy_position(enemies[index]), 0.0, enemies[index]["color"])
			enemies.remove_at(index)
			kills += 1

func cast_ability(slot: int) -> bool:
	if not running or paused or awaiting_choice or slot < 0 or slot >= team.size() or cooldowns[slot] > 0:
		return false
	var definition: Dictionary = unit_defs[team[slot]]
	if team[slot] == "sentinel":
		var damaged_ring: int = -1
		var missing_health: float = 0.0
		for index: int in range(rings.size()):
			var missing: float = ring_max[index] - rings[index]
			if rings[index] > 0.0 and missing > missing_health:
				damaged_ring = index
				missing_health = missing
		var heal: float = float(definition.get("ability_heal", 45))
		if damaged_ring >= 0:
			rings[damaged_ring] = minf(ring_max[damaged_ring], rings[damaged_ring] + heal)
		elif core < core_max:
			core = minf(core_max, core + heal)
		else:
			return false
		cooldowns[slot] = cooldown_max[slot] * cooldown_multiplier
		abilities_used += 1
		feedback.emit("heal", CENTER, heal, Color("a7d593"))
		effects.append({"from": CENTER, "to": CENTER, "life": 0.5, "color": Color("83e4c8"), "splash": 95.0})
		_emit_status()
		queue_redraw()
		return true
	var kills_before: int = kills
	for enemy: Dictionary in enemies:
		if int(enemy["sector"]) == sector:
			_deal_damage(enemy, float(definition.get("ability_damage", 65)) * damage_multiplier, Color(str(definition.get("color", "ffffff"))))
			if team[slot] == "mage":
				enemy["slow_time"] = 4.0
			effects.append({"from": CENTER, "to": _enemy_position(enemy), "life": 0.4, "duration": 0.4, "kind": "skill", "color": Color(str(definition.get("color", "ffffff"))), "splash": 35.0})
	cooldowns[slot] = cooldown_max[slot] * cooldown_multiplier
	abilities_used += 1
	feedback.emit("skill", CENTER + Vector2.from_angle(float(sector) * PI / 2.0 - PI / 2.0) * 180.0, float(slot), Color(str(definition.get("color", "ffffff"))))
	_remove_dead()
	skill_kills += kills - kills_before
	_emit_status()
	queue_redraw()
	return true

func reduce_cooldown(slot: int) -> bool:
	if not running or paused or awaiting_choice or slot < 0 or slot >= cooldowns.size() or cooldowns[slot] <= 0:
		return false
	cooldowns[slot] = 0.0
	_emit_status()
	return true

func get_status() -> Dictionary:
	var fractions: Array[float] = []
	for index: int in range(2, -1, -1):
		fractions.append(rings[index] / ring_max[index])
	var waves: Array = wave_defs.get("waves", [])
	var threats: Array[int] = [0, 0, 0, 0]
	for enemy: Dictionary in enemies:
		threats[int(enemy["sector"]) % 4] += 1
	var count: int = int(waves[wave - 1].get("count", 1)) if wave > 0 and wave <= waves.size() else 1
	var completed: int = maxi(0, spawned - enemies.size())
	var next_definition: Dictionary = waves[wave - 1] if wave > 0 and wave <= waves.size() else {}
	return {"wave": wave, "wave_total": waves.size(), "wave_name": str(next_definition.get("name", "")), "enemies": enemies.size(), "rings": fractions, "core": core / core_max, "elapsed": elapsed, "sector": sector, "cooldowns": cooldowns.duplicate(), "cooldown_max": cooldown_max.duplicate(), "running": running, "paused": paused, "threats": threats, "wave_progress": clampf(float(completed) / count, 0, 1), "wave_remaining": maxi(0, count - spawned) + enemies.size(), "next_spawn": maxf(0.0, spawn_timer), "wave_banner": wave_banner_timer, "abilities_used": abilities_used, "skill_kills": skill_kills, "awaiting_choice": awaiting_choice, "composition": next_definition.get("composition", []), "entries": next_definition.get("sectors", []), "blessings": blessings.duplicate()}

func _emit_status() -> void:
	status_changed.emit(get_status())

func _finish(won: bool) -> void:
	if finished:
		return
	finished = true
	running = false
	_emit_status()
	feedback.emit("win" if won else "lose", CENTER, 0.0, Color("e7b76d"))
	battle_finished.emit({"won": won, "kills": kills, "elapsed": elapsed, "waves": wave, "reward": 20 if won else 0, "abilities_used": abilities_used, "skill_kills": skill_kills, "core": core / core_max, "blessings": blessings.duplicate()})
	queue_redraw()

func debug_win() -> void:
	_finish(true)

func debug_lose() -> void:
	core = 0
	_finish(false)


