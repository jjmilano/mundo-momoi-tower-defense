extends SceneTree

const ProfileStore = preload("res://scripts/profile_store.gd")
const Battle = preload("res://scripts/battle.gd")
const AudioScript = preload("res://scripts/game_audio.gd")

var failures: Array[String] = []
var created_paths: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		print("PASS | ", label)
	else:
		var message: String = label if detail.is_empty() else "%s | %s" % [label, detail]
		failures.append(message)
		push_error("FAIL | " + message)

func _new_test_path() -> String:
	var path: String = "user://test-momoi-%d-%d.json" % [OS.get_process_id(), randi()]
	created_paths.append(path)
	return path

func _cleanup_test_files() -> void:
	for path: String in created_paths:
		for suffix: String in ["", ".bak", ".tmp"]:
			var candidate: String = path + suffix
			if FileAccess.file_exists(candidate):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))

func _run() -> void:
	print("=== Mundo Momoi headless checks ===")
	print("Godot: ", Engine.get_version_info().string)
	_test_profile()
	await _test_battle()
	_test_v2_systems()
	_test_balance()
	await _test_main_integration()
	# Let the audio mixer release stopped playbacks before process teardown.
	await create_timer(0.15).timeout
	_cleanup_test_files()
	if failures.is_empty():
		print("RESULT | PASS | all checks passed")
		quit(0)
	else:
		print("RESULT | FAIL | %d check(s) failed" % failures.size())
		for failure: String in failures:
			print(" - ", failure)
		quit(1)

func _test_profile() -> void:
	print("-- ProfileStore --")
	var path: String = _new_test_path()
	_check(path.begins_with("user://test-momoi-") and path != "user://profile.json", "uses a unique test-only profile path")
	var store: RefCounted = ProfileStore.new(path)
	_check(int(store.data.get("light", -1)) == 30, "starts with 30 light")
	_check(not store.spend(-1), "rejects negative spend")
	_check(not store.spend(31) and int(store.data.light) == 30, "cannot spend below zero")
	_check(store.spend(5) and int(store.data.light) == 25, "spend persists without negative light")
	_check(store.recruit("sentinel", 25), "recruits sentinel with sufficient light")
	_check(int(store.data.light) == 0 and "sentinel" in store.data.unlocked, "recruit spends exactly once")
	_check(not store.recruit("sentinel", 25) and int(store.data.light) == 0, "duplicate recruit does not spend again")

	var team_path: String = _new_test_path()
	var team_store: RefCounted = ProfileStore.new(team_path)
	_check(team_store.set_team(["archer", "mage"]), "accepts a 7-point team of 2")
	_check(not team_store.set_team(["archer", "mage", "archer"]), "rejects more than 2 team slots")
	_check(not team_store.set_team(["archer", "sentinel"]), "rejects locked sentinel before recruitment")
	_check(not team_store.set_team(["archer", "archer"]), "rejects duplicate team members")
	var recruit_path: String = _new_test_path()
	var recruit_store: RefCounted = ProfileStore.new(recruit_path)
	_check(recruit_store.recruit("sentinel", 25), "recruits sentinel with sufficient balance")
	_check(recruit_store.set_team(["archer", "sentinel"]), "accepts recruited archer and sentinel at exactly 7 points")
	_check(not recruit_store.set_team(["mage", "sentinel"]), "rejects mage and sentinel above 7 points")
	team_store.data.light = 50
	_check(team_store.save_profile(), "saves isolated test profile before upgrades")
	_check(team_store.buy_upgrade(20) and team_store.buy_upgrade(20), "allows two upgrades")
	_check(int(team_store.data.upgrades) == 2 and int(team_store.data.light) == 10, "upgrade purchases charge 20 each")
	_check(not team_store.buy_upgrade(1) and int(team_store.data.light) == 10, "upgrade limit blocks a third purchase")

	var result_path: String = _new_test_path()
	var result_store: RefCounted = ProfileStore.new(result_path)
	_check(result_store.record_result("run-idempotent", true, 20), "records a victory and reward")
	_check(not result_store.record_result("run-idempotent", true, 20), "same run result is idempotent")
	var reloaded: RefCounted = ProfileStore.new(result_path)
	_check(int(reloaded.data.light) == 50 and int(reloaded.data.attempts) == 1 and int(reloaded.data.victories) == 1, "result and reward survive reload once")

	var backup_path: String = _new_test_path()
	var backup_store: RefCounted = ProfileStore.new(backup_path)
	_check(backup_store.spend(5), "creates initial persisted state for backup test")
	_check(backup_store.spend(4), "second save creates a backup")
	var corrupt: FileAccess = FileAccess.open(backup_path, FileAccess.WRITE)
	if corrupt != null:
		corrupt.store_string("{")
		corrupt.close()
	var recovered: RefCounted = ProfileStore.new(backup_path)
	_check(int(recovered.data.light) == 25, "invalid primary profile recovers previous backup snapshot")
	_check(str(recovered.last_error).contains("copia de seguridad"), "backup recovery reports recovery state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	var missing_primary_recovery: RefCounted = ProfileStore.new(backup_path)
	_check(int(missing_primary_recovery.data.light) == 25, "missing primary recovers from an available backup")
	_check(str(missing_primary_recovery.last_error).contains("copia de seguridad"), "missing-primary recovery is reported")

func _make_battle(seed_value: int = 42) -> Variant:
	var battle: Variant = Battle.new()
	battle.setup({"team": ["archer", "mage"], "seed": seed_value})
	return battle

func _test_battle() -> void:
	print("-- Battle --")
	var battle: Variant = _make_battle()
	battle.start_battle()
	battle.set_paused(true)
	var elapsed_before: float = battle.elapsed
	var spawn_before: int = battle.spawned
	battle._process(1.0)
	_check(is_equal_approx(battle.elapsed, elapsed_before) and battle.spawned == spawn_before, "pause freezes time and waves")
	_check(not battle.cast_ability(0), "cannot activate ability while paused")
	battle.set_paused(false)
	battle.enemies.append({"angle": 0.0, "sector": 0, "distance": 100.0, "hp": 999.0, "max_hp": 999.0, "speed": 0.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE})
	_check(battle.cast_ability(0), "ability activates while ready")
	var cooldown_after_cast: float = float(battle.cooldowns[0])
	_check(not battle.cast_ability(0) and is_equal_approx(float(battle.cooldowns[0]), cooldown_after_cast), "cooldown prevents a second activation")
	_check(battle.reduce_cooldown(0), "active cooldown can be reduced")
	_check(is_equal_approx(float(battle.cooldowns[0]), 0.0), "reduced cooldown becomes ready")
	_check(not battle.reduce_cooldown(0), "ready cooldown cannot be reduced again")
	_check(battle.cast_ability(0), "ready ability can activate again")
	_check(not battle.cast_ability(0), "second activation after reset again starts cooldown")
	battle.free()

	var rings_battle: Variant = _make_battle()
	rings_battle.start_battle()
	rings_battle.wave = 0
	rings_battle.rings[2] = 0.0
	rings_battle.enemies.append({"angle": 0.0, "sector": 0, "distance": 150.0, "hp": 999.0, "max_hp": 999.0, "speed": 100.0, "damage": 10.0, "radius": 10.0, "color": Color.WHITE})
	var middle_before: float = float(rings_battle.rings[1])
	rings_battle._process(1.0)
	_check(float(rings_battle.rings[1]) < middle_before and is_equal_approx(float(rings_battle.rings[2]), 0.0), "enemy retargets the next active ring")
	rings_battle.free()

	var result_battle: Variant = _make_battle()
	var outcomes: Array[Dictionary] = []
	result_battle.battle_finished.connect(func(result: Dictionary) -> void: outcomes.append(result))
	result_battle.debug_win()
	result_battle.debug_lose()
	_check(outcomes.size() == 1 and bool(outcomes[0].won), "victory and defeat are mutually exclusive")
	result_battle.free()

	var waves_battle: Variant = _make_battle()
	waves_battle.start_battle()
	waves_battle.wave = 1
	waves_battle.spawned = 12
	waves_battle.enemies.clear()
	waves_battle._advance_waves(0.01)
	_check(not waves_battle.finished and int(waves_battle.wave) == 2, "next wave does not finish the run early")
	_check(waves_battle.awaiting_choice, "cleared wave waits for a blessing choice")
	_check(waves_battle.choose_blessing("focus"), "valid blessing resumes next wave")
	waves_battle.wave = 3
	waves_battle.spawned = 21
	waves_battle.enemies.clear()
	waves_battle._advance_waves(0.01)
	_check(not waves_battle.finished, "final wave does not finish before required spawns")
	waves_battle.spawned = 22
	waves_battle._advance_waves(0.01)
	_check(waves_battle.finished, "final wave finishes only after all spawns and enemies are cleared")
	waves_battle.free()

	var seed_a: Variant = _make_battle(89123)
	for index: int in range(8):
		seed_a._spawn_enemy(index % 2 == 0)
	var sampled_a: Array[Dictionary] = seed_a.enemies.duplicate(true)
	var seed_b: Variant = _make_battle(89123)
	for index: int in range(8):
		seed_b._spawn_enemy(index % 2 == 0)
	_check(sampled_a == seed_b.enemies, "same seed repeats enemy sectors and positions in one runtime")
	seed_a.free()
	seed_b.free()

	var mage_battle: Variant = Battle.new()
	mage_battle.setup({"team": ["mage"], "seed": 28})
	mage_battle.start_battle()
	mage_battle.wave = 0
	mage_battle.select_sector(2)
	mage_battle.enemies.append({"angle": 0.0, "sector": 2, "distance": 220.0, "hp": 300.0, "max_hp": 300.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	mage_battle.enemies.append({"angle": 1.0, "sector": 1, "distance": 220.0, "hp": 300.0, "max_hp": 300.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	_check(mage_battle.cast_ability(0), "mage skill activates")
	_check(is_equal_approx(float(mage_battle.enemies[0].slow_time), 4.0) and is_equal_approx(float(mage_battle.enemies[1].slow_time), 0.0), "mage slows enemies only in the selected sector")
	_check(float(mage_battle.enemies[0].hit) > 0.0 and is_equal_approx(float(mage_battle.enemies[1].hit), 0.0), "skill hit feedback affects selected enemies only")
	_check(int(mage_battle.get_status().threats[2]) == 1 and int(mage_battle.get_status().threats[1]) == 1, "status reports threat counts by sector")
	mage_battle.free()

	var archer_battle: Variant = Battle.new()
	archer_battle.setup({"team": ["archer"], "seed": 29})
	archer_battle.start_battle()
	archer_battle.wave = 0
	archer_battle.select_sector(2)
	archer_battle.enemies.append({"angle": 0.0, "sector": 2, "distance": 220.0, "hp": 300.0, "max_hp": 300.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	archer_battle.enemies.append({"angle": 1.0, "sector": 1, "distance": 220.0, "hp": 300.0, "max_hp": 300.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	_check(archer_battle.cast_ability(0), "archer skill activates")
	_check(is_equal_approx(float(archer_battle.enemies[0].slow_time), 0.0) and is_equal_approx(float(archer_battle.enemies[1].slow_time), 0.0), "archer skill does not apply mage slow")
	_check(float(archer_battle.enemies[0].hp) < 300.0 and is_equal_approx(float(archer_battle.enemies[1].hp), 300.0), "archer skill damages only the selected sector")
	archer_battle.free()

	var slow_battle: Variant = Battle.new()
	slow_battle.setup({"team": ["mage"], "seed": 30})
	slow_battle.start_battle()
	slow_battle.wave = 0
	slow_battle.attack_timers[0] = 100.0
	slow_battle.enemies.append({"angle": 0.0, "sector": 0, "distance": 300.0, "hp": 300.0, "max_hp": 300.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 2.0, "hit": 0.0})
	slow_battle._process(1.0)
	var distance_after_slow: float = float(slow_battle.enemies[0].distance)
	_check(is_equal_approx(distance_after_slow, 291.0) and is_equal_approx(float(slow_battle.enemies[0].slow_time), 1.0), "slow reduces movement to 45 percent before expiry")
	slow_battle._process(1.0)
	_check(is_equal_approx(float(slow_battle.enemies[0].distance), distance_after_slow - 20.0) and is_equal_approx(float(slow_battle.enemies[0].slow_time), 0.0), "enemy returns to full speed when slow expires")
	slow_battle.free()

	var counter_battle: Variant = Battle.new()
	counter_battle.setup({"team": ["archer"], "seed": 31})
	counter_battle.start_battle()
	counter_battle.wave = 0
	counter_battle.select_sector(0)
	counter_battle.enemies.append({"angle": 0.0, "sector": 0, "distance": 220.0, "hp": 50.0, "max_hp": 50.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	counter_battle.enemies.append({"angle": 1.0, "sector": 1, "distance": 220.0, "hp": 50.0, "max_hp": 50.0, "speed": 20.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE, "slow_time": 0.0, "hit": 0.0})
	_check(counter_battle.cast_ability(0), "skill kill scenario activates")
	_check(int(counter_battle.abilities_used) == 1 and int(counter_battle.skill_kills) == 1 and int(counter_battle.kills) == 1, "skill and kill counters increment exactly once")
	_check(not counter_battle.cast_ability(0) and int(counter_battle.abilities_used) == 1 and int(counter_battle.skill_kills) == 1, "cooldown retry cannot double count skill use or kills")
	counter_battle.free()

	var plain_seed: Variant = _make_battle(7319)
	var rendered_seed: Variant = Battle.new()
	root.add_child(rendered_seed)
	await process_frame
	rendered_seed.setup({"team": ["archer", "mage"], "seed": 7319})
	for index: int in range(6):
		plain_seed._spawn_enemy(index % 2 == 0)
		rendered_seed._spawn_enemy(index % 2 == 0)
	_check(plain_seed.enemies == rendered_seed.enemies, "renderer visual randomness does not alter gameplay RNG")
	plain_seed.free()
	rendered_seed.free()
	await process_frame

	var fx_battle: Variant = Battle.new()
	root.add_child(fx_battle)
	await process_frame
	var view: Variant = fx_battle.visual
	for index: int in range(40):
		fx_battle.feedback.emit("death", Vector2(index, index), 0.0, Color.WHITE)
		fx_battle.feedback.emit("wave", Vector2.ZERO, 1.0, Color.WHITE)
		fx_battle.feedback.emit("hit", Vector2.ZERO, 1.0, Color.WHITE)
	_check(view.particles.size() <= 160, "visual particle pool stays capped")
	_check(view.pulses.size() <= 12, "visual pulse pool stays capped")
	_check(view.labels.size() <= 32, "floating label pool stays capped")
	view.set_reduced_motion(true)
	fx_battle.feedback.emit("ring", Vector2.ZERO, 1.0, Color.WHITE)
	_check(bool(view.reduced_motion) and is_zero_approx(float(view.shake)), "reduced motion suppresses camera shake")
	fx_battle.free()
	await process_frame

	var audio: Node = AudioScript.new()
	root.add_child(audio)
	await process_frame
	_check(not audio._sounds.is_empty() and audio._voices.size() == 8, "procedural audio initializes voices in headless mode")
	audio.play_cue("ui")
	var any_voice_playing: bool = false
	for voice: AudioStreamPlayer in audio._voices:
		any_voice_playing = any_voice_playing or voice.is_playing()
	_check(any_voice_playing, "headless audio can play a generated cue")
	audio.set_muted(true)
	var all_voices_stopped: bool = true
	for voice: AudioStreamPlayer in audio._voices:
		all_voices_stopped = all_voices_stopped and not voice.is_playing()
	_check(audio.is_muted() and all_voices_stopped, "mute stops every active audio voice")
	audio.queue_free()
	await process_frame

	var sentinel_battle: Variant = Battle.new()
	sentinel_battle.setup({"team": ["sentinel"], "seed": 17})
	sentinel_battle.start_battle()
	sentinel_battle.rings[2] = 0.0
	sentinel_battle.rings[1] -= 60.0
	sentinel_battle.rings[0] -= 20.0
	sentinel_battle.enemies.append({"angle": 0.0, "sector": 0, "distance": 100.0, "hp": 100.0, "max_hp": 100.0, "speed": 0.0, "damage": 0.0, "radius": 10.0, "color": Color.WHITE})
	var enemy_hp_before: float = float(sentinel_battle.enemies[0].hp)
	var middle_health_before: float = float(sentinel_battle.rings[1])
	_check(sentinel_battle.cast_ability(0), "sentinel ability activates when a defense needs healing")
	_check(is_equal_approx(float(sentinel_battle.rings[1]), middle_health_before + 45.0), "sentinel heals the most damaged living ring")
	_check(is_equal_approx(float(sentinel_battle.rings[2]), 0.0), "sentinel never revives a destroyed ring")
	_check(is_equal_approx(float(sentinel_battle.enemies[0].hp), enemy_hp_before), "sentinel healing does not damage enemies in the selected sector")
	sentinel_battle.cooldowns[0] = 0.0
	sentinel_battle.rings[1] = 0.0
	sentinel_battle.rings[0] = 0.0
	sentinel_battle.core -= 20.0
	_check(sentinel_battle.cast_ability(0) and is_equal_approx(float(sentinel_battle.core), float(sentinel_battle.core_max)), "sentinel heals the core after all rings are destroyed")
	sentinel_battle.cooldowns[0] = 0.0
	sentinel_battle.core = sentinel_battle.core_max
	_check(not sentinel_battle.cast_ability(0) and is_equal_approx(float(sentinel_battle.cooldowns[0]), 0.0), "sentinel cannot spend cooldown when all defenses are healthy")
	sentinel_battle.free()

	var natural_battle: Variant = _make_battle(20261020)
	var natural_results: Array[Dictionary] = []
	natural_battle.battle_finished.connect(func(result: Dictionary) -> void: natural_results.append(result))
	natural_battle.start_battle()
	for frame: int in range(2400):
		if natural_battle.finished:
			break
		if natural_battle.awaiting_choice:
			natural_battle.choose_blessing("focus")
		natural_battle._process(0.1)
	_check(natural_battle.finished and natural_results.size() == 1, "a natural battle reaches one finite terminal result")
	_check(natural_results.is_empty() or bool(natural_results[0].has("won")), "terminal outcome is explicitly victory or defeat")
	natural_battle.free()

func _test_main_integration() -> void:
	print("-- Main integration --")
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		_check(false, "loads main scene", "main scene failed to parse or load")
		return
	var app: Node = packed.instantiate()
	root.add_child(app)
	await process_frame
	if not app.has_method("start_run"):
		_check(false, "main scene exposes run flow", "main script is unavailable")
		app.queue_free()
		return
	var isolated_path: String = _new_test_path()
	app.profile = ProfileStore.new(isolated_path)
	app.selected_team = ["archer", "mage"]
	app.start_run()
	_check(str(app.screen) == "battle" and app.battle != null, "starts run and creates battle node")
	if app.battle == null:
		app.queue_free()
		return
	var right_key: InputEventKey = InputEventKey.new()
	right_key.keycode = KEY_RIGHT
	right_key.pressed = true
	Input.parse_input_event(right_key)
	await process_frame
	_check(int(app.battle.sector) == 1, "right-arrow shortcut changes sector while battle scene is active")
	var space_key: InputEventKey = InputEventKey.new()
	space_key.keycode = KEY_SPACE
	space_key.pressed = true
	Input.parse_input_event(space_key)
	await process_frame
	_check(bool(app.paused) and bool(app.battle.paused), "space shortcut pauses battle before GUI handling")
	var resume_key: InputEventKey = InputEventKey.new()
	resume_key.keycode = KEY_SPACE
	resume_key.pressed = true
	Input.parse_input_event(resume_key)
	await process_frame
	_check(not bool(app.paused) and not bool(app.battle.paused), "space shortcut resumes battle")
	_check(app.activate_skill(0), "main activates a battle power")
	var light_before_rush: int = int(app.profile.data.light)
	app.battle.running = false
	_check(not app.accelerate_skill(0) and int(app.profile.data.light) == light_before_rush, "finished battle cannot charge for cooldown acceleration")
	app.battle.running = true
	_check(app.accelerate_skill(0), "main accelerates active cooldown")
	_check(int(app.profile.data.light) == light_before_rush - 5, "cooldown acceleration costs 5 persistent light")
	var light_when_ready: int = int(app.profile.data.light)
	_check(not app.accelerate_skill(0) and int(app.profile.data.light) == light_when_ready, "ready power cannot be accelerated or charged")
	app.battle.wave = 1
	app.battle.spawned = 12
	app.battle.enemies.clear()
	app.battle._advance_waves(0.01)
	_check(app.battle.awaiting_choice and is_instance_valid(app.intermission_overlay), "main opens intermission choice overlay after clearing wave")
	var light_before_choice: int = int(app.profile.data.light)
	_check(not app.accelerate_skill(0) and int(app.profile.data.light) == light_before_choice, "intermission cannot charge persistent light")
	app._choose_blessing("focus")
	_check(not app.battle.awaiting_choice and int(app.profile.data.light) == light_before_choice, "main blessing resumes combat without charging light")
	var run_id: String = str(app.run_id)
	app._on_result({"won": true, "kills": 0, "elapsed": 1.0, "waves": 3, "reward": 20})
	var result_light: int = int(app.profile.data.light)
	app._on_result({"won": true, "kills": 0, "elapsed": 1.0, "waves": 3, "reward": 20})
	_check(str(app.screen) == "result" and int(app.profile.data.attempts) == 1, "result callback records one run")
	_check(int(app.profile.data.light) == result_light and run_id in app.profile.data.completed_runs, "duplicate result does not duplicate reward")
	app.show_hub()
	_check(str(app.screen) == "hub" and app.battle == null, "return to hub clears the battle reference")
	app.audio.set_muted(true)
	app.queue_free()
	await process_frame
	await process_frame



func _test_v2_systems() -> void:
	print("-- V2 systems --")
	var formation_path: String = _new_test_path()
	var store: RefCounted = ProfileStore.new(formation_path)
	_check(store.set_team(["archer", "mage"], {"archer": 3, "mage": 1}), "accepts optional cardinal formation")
	var reloaded: RefCounted = ProfileStore.new(formation_path)
	_check(int(reloaded.data.get("formation", {}).get("archer", -1)) == 3 and int(reloaded.data.get("formation", {}).get("mage", -1)) == 1, "formation persists on reload")
	_check(not store.set_team(["archer", "mage"], {"archer": 4}), "rejects formation outside cardinal sectors")
	_check(not store.set_team(["archer", "mage"], {"unknown": 1}), "rejects unknown formation unit")
	var b: Variant = _make_battle()
	b.setup({"team": ["archer", "mage"], "defender_sectors": [3, 1]})
	_check(b._slot_position(0).x < b.CENTER.x and b._slot_position(1).x > b.CENTER.x, "formation changes defender positions west and east")
	b.start_battle()
	b.wave = 1
	b.spawned = 12
	b.enemies.clear()
	b.cooldowns[0] = 9.0
	b._advance_waves(0.01)
	var time_before: float = b.elapsed
	var timer_before: float = b.spawn_timer
	b._process(10.0)
	_check(b.awaiting_choice and is_equal_approx(b.elapsed, time_before) and is_equal_approx(b.spawn_timer, timer_before), "intermission freezes clock and spawn timer")
	_check(not b.cast_ability(0) and not b.reduce_cooldown(0), "intermission blocks skills and cooldown rush")
	_check(not b.choose_blessing("invalid") and b.awaiting_choice, "invalid blessing does not resume battle")
	_check(b.choose_blessing("focus") and is_equal_approx(b.damage_multiplier, 1.15) and is_zero_approx(b.cooldowns[0]), "focus grants damage and resets skills")
	_check(not b.choose_blessing("focus") and b.blessings.size() == 1 and is_equal_approx(b.damage_multiplier, 1.15), "one intermission cannot grant duplicate blessings")
	b.awaiting_choice = true
	_check(b.choose_blessing("haste") and is_equal_approx(b.cooldown_multiplier, 0.85), "haste reduces future cooldowns")
	b.cast_ability(0)
	_check(is_equal_approx(b.cooldowns[0], b.cooldown_max[0] * 0.85), "haste applies to actual skill cooldown")
	b.rings[2] = 0.0
	b.rings[1] = b.ring_max[1] - 100.0
	b.core = b.core_max - 100.0
	b.awaiting_choice = true
	b.choose_blessing("roots")
	_check(is_zero_approx(b.rings[2]) and is_equal_approx(b.rings[1], b.ring_max[1] - 28.0) and is_equal_approx(b.core, b.core_max - 52.0), "roots repairs living walls and core without reviving destroyed ring")
	b.setup({"team": ["archer", "mage"]})
	_check(b.blessings.is_empty() and is_equal_approx(b.damage_multiplier, 1.0) and is_equal_approx(b.cooldown_multiplier, 1.0), "run bonuses reset in a new setup")
	b.start_battle()
	b.wave = 0
	b.attack_timers[0] = 100.0
	b.attack_timers[1] = 100.0
	b._spawn_enemy(false, "shaman", 0)
	b._spawn_enemy(false, "sprout", 0)
	b._spawn_enemy(false, "sprout", 2)
	for e: Dictionary in b.enemies:
		e.speed = 0.0
		e.damage = 0.0
		e.hp = 20.0
	b.enemies[0].angle = 0.0
	b.enemies[1].angle = 0.1
	b.enemies[2].angle = PI
	b.enemies[0].heal_timer = 0.01
	b._process(0.1)
	_check(is_equal_approx(b.enemies[0].hp, 20.0) and is_equal_approx(b.enemies[1].hp, 28.0) and is_equal_approx(b.enemies[2].hp, 20.0), "shaman heals nearby ally only, excluding itself and distant units")
	b._spawn_enemy(false, "runner", 1)
	_check(b.enemies[-1].kind == "runner" and is_equal_approx(float(b.enemies[-1].speed), float(b.enemy_defs.runner.speed)) and float(b.enemies[-1].speed) > float(b.enemy_defs.sprout.speed) and b.enemies[-1].max_hp < b.enemies[1].max_hp, "runner uses distinct fast fragile definition")
	b.free()

func _test_balance() -> void:
	print("-- Balance samples: no persistent light spent --")
	for seed_value: int in [42, 7319, 20261020]:
		for active: bool in [false, true]:
			var b: Variant = _make_battle(seed_value)
			var results: Array[Dictionary] = []
			b.battle_finished.connect(func(result: Dictionary) -> void: results.append(result))
			b.start_battle()
			for frame: int in range(6000):
				if b.finished:
					break
				if b.awaiting_choice:
					b.choose_blessing("focus")
				if active and frame % 5 == 0:
					var counts: Array = b.get_status().threats
					var busiest: int = 0
					for sector_index: int in range(1, 4):
						if int(counts[sector_index]) > int(counts[busiest]):
							busiest = sector_index
					if int(counts[busiest]) >= 2:
						b.select_sector(busiest)
						b.cast_ability(0)
						b.cast_ability(1)
				b._process(0.1)
			_check(b.finished and results.size() == 1, "balance sample terminates seed=%d active=%s" % [seed_value, active])
			print("BALANCE | seed=%d active=%s result=%s elapsed=%.1f kills=%d skills=%d core=%.2f" % [seed_value, active, results[0].won if not results.is_empty() else false, b.elapsed, b.kills, b.abilities_used, b.core / b.core_max])
			b.free()
