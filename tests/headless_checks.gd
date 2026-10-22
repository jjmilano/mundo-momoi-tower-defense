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

func _send_key(keycode: Key) -> void:
	var pressed: InputEventKey = InputEventKey.new()
	pressed.keycode = keycode
	pressed.pressed = true
	Input.parse_input_event(pressed)
	await process_frame
	var released: InputEventKey = InputEventKey.new()
	released.keycode = keycode
	released.pressed = false
	Input.parse_input_event(released)
	await process_frame

func _test_loot_pause_roundtrip(app: Variant, mode_label: String) -> void:
	var active_battle: Variant = app.battle
	active_battle._grant_wave_loot(1)
	active_battle._grant_wave_loot(1)
	_check(active_battle.pending_loot.size() == 1, "%s ignores a duplicate drop for the same wave" % mode_label)
	app._on_status(active_battle.get_status())
	await process_frame
	var elapsed_before: float = float(active_battle.elapsed)
	var tick_before: int = int(active_battle.simulation_tick)
	var spawned_before: int = int(active_battle.spawned)
	var spawn_timer_before: float = float(active_battle.spawn_timer)
	var cooldown_before: float = float(active_battle.cooldowns[0])
	var timer_text_before: String = str(app.timer_label.text)
	_check(bool(app.loot_pause_active) and bool(app.loot_panel.visible) and bool(active_battle.get_status().get("paused", false)), "%s loot choice opens and pauses the battle" % mode_label)
	active_battle.step(1.0)
	app._on_status(active_battle.get_status())
	_check(is_equal_approx(float(active_battle.elapsed), elapsed_before) and int(active_battle.simulation_tick) == tick_before and int(active_battle.spawned) == spawned_before and is_equal_approx(float(active_battle.spawn_timer), spawn_timer_before) and is_equal_approx(float(active_battle.cooldowns[0]), cooldown_before) and str(app.timer_label.text) == timer_text_before, "%s loot pause freezes clock, spawns, cooldowns and timer display" % mode_label)
	var loot_applied_before: int = int(active_battle.loot_applied)
	app._assign_loot("hero", 0)
	await process_frame
	_check(active_battle.pending_loot.is_empty() and int(active_battle.loot_applied) == loot_applied_before + 1 and not bool(app.loot_pause_active) and not bool(app.loot_panel.visible) and not bool(active_battle.get_status().get("paused", true)), "%s applying loot closes the overlay and resumes combat" % mode_label)

func _test_spark_skip_with_no_valid_targets(app: Variant) -> void:
	var active_battle: Variant = app.battle
	app.tree_addons = false
	app.addon_loadout = ["empty", "empty"]
	active_battle.tree_addons = false
	active_battle.addon_loadout[0] = "empty"
	active_battle.addon_loadout[1] = "empty"
	for index: int in range(active_battle.cooldowns.size()):
		active_battle.cooldowns[index] = 0.0
	active_battle._grant_wave_loot(2)
	app._on_status(active_battle.get_status())
	await process_frame
	var every_target_disabled: bool = true
	for button: Button in app.loot_target_buttons:
		every_target_disabled = every_target_disabled and button.disabled
	_check(every_target_disabled and not app.loot_skip_button.disabled and app.loot_panel.visible and bool(app.loot_pause_active) and bool(active_battle.get_status().get("paused", false)), "spark with ready signatures and no sprouts offers skip while loot pause prevents deadlock")
	var applied_before: int = int(active_battle.loot_applied)
	var skipped_before: int = int(active_battle.loot_skipped)
	app._skip_loot()
	await process_frame
	_check(active_battle.pending_loot.is_empty() and int(active_battle.loot_applied) == applied_before and int(active_battle.loot_skipped) == skipped_before + 1 and not bool(app.loot_pause_active) and not bool(app.loot_panel.visible) and not bool(active_battle.get_status().get("paused", true)), "skipping unusable spark consumes it without effect and resumes combat")

func _test_loot_skip_legacy(app: Variant) -> void:
	var active_battle: Variant = app.battle
	active_battle._grant_wave_loot(2)
	app._on_status(active_battle.get_status())
	await process_frame
	var skipped_before: int = int(active_battle.loot_skipped)
	app._skip_loot()
	await process_frame
	_check(active_battle.pending_loot.is_empty() and int(active_battle.loot_skipped) == skipped_before + 1 and not bool(app.loot_pause_active) and not bool(app.loot_panel.visible) and not bool(active_battle.get_status().get("paused", true)), "legacy combat can skip a spark and resume without loot deadlock")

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

func _spawn_fixture_enemy(battle: Variant, kind: String, sector: int, distance: float, angle_offset: float = 0.0) -> Dictionary:
	battle._spawn_enemy(false, kind, sector, -1)
	var enemy: Dictionary = battle.enemies.back()
	enemy["distance"] = distance
	enemy["angle"] = float(sector) * PI / 2.0 - PI / 2.0 + angle_offset
	return enemy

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
	var archer_target: Dictionary = _spawn_fixture_enemy(battle, "sprout", 0, 100.0)
	archer_target["hp"] = 999.0
	archer_target["max_hp"] = 999.0
	archer_target["speed"] = 0.0
	archer_target["damage"] = 0.0
	_check(battle.cast_ability(0), "ability activates while ready")
	var cooldown_after_cast: float = float(battle.cooldowns[0])
	_check(not battle.cast_ability(0) and is_equal_approx(float(battle.cooldowns[0]), cooldown_after_cast), "cooldown prevents a second activation")
	_check(not battle.reduce_cooldown(0) and is_equal_approx(float(battle.cooldowns[0]), cooldown_after_cast), "legacy cooldown rush is disabled and does not change the timer")
	battle.cooldowns[0] = 0.0
	_check(battle.cast_ability(0), "ready ability can activate again")
	_check(not battle.cast_ability(0), "second activation after reset again starts cooldown")
	battle.free()

	var rings_battle: Variant = Battle.new()
	rings_battle.setup({"team": ["archer", "mage"], "defense_mode": "wall", "seed": 42})
	rings_battle.start_battle()
	rings_battle.rings[2] = 0.0
	var breached_enemy: Dictionary = _spawn_fixture_enemy(rings_battle, "sprout", 2, 50.0)
	breached_enemy["damage"] = 10.0
	rings_battle._begin_enemy_threat(breached_enemy, "windup", 0.5)
	var core_before_breach: float = float(rings_battle.core)
	var adjacent_ring_before: float = float(rings_battle.rings[1])
	rings_battle._enemy_impact(breached_enemy)
	_check(is_equal_approx(float(rings_battle.rings[2]), 0.0) and is_equal_approx(float(rings_battle.rings[1]), adjacent_ring_before) and is_equal_approx(float(rings_battle.core), core_before_breach - 10.0), "a breach advances into the core in the same sector without retargeting another wall")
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
	var scheduled_encounters: Array = waves_battle.encounter_schedule.duplicate(true)
	_check(not scheduled_encounters.is_empty() and int(waves_battle.get_status().get("wave_total", 0)) == waves_battle.active_waves.size(), "carga el calendario de encuentros y las fases vigentes")
	waves_battle.elapsed = waves_battle.phase_duration
	waves_battle._advance_waves(0.0)
	var first_phase_cursor: int = int(waves_battle.encounter_cursor)
	_check(int(waves_battle.wave) == 2 and first_phase_cursor > 0 and first_phase_cursor < scheduled_encounters.size(), "la primera frontera avanza por calendario y deja encuentros futuros")
	for enemy: Dictionary in waves_battle.enemies: enemy["hp"] = 0.0
	waves_battle._remove_dead()
	waves_battle._update_completed_waves()
	waves_battle.step(1.0 / 60.0)
	_check(not waves_battle.finished and int(waves_battle.encounter_cursor) < scheduled_encounters.size(), "los encuentros aún no programados impiden terminar antes de tiempo")
	_check(not waves_battle.awaiting_choice and not waves_battle.choose_blessing("focus") and waves_battle.get_status().get("blessings", []).is_empty(), "el calendario vigente no abre intermisiones ni bendiciones")
	waves_battle.elapsed = float(scheduled_encounters.back().get("at", 0.0))
	waves_battle._advance_waves(0.0)
	_check(int(waves_battle.encounter_cursor) == scheduled_encounters.size() and not waves_battle.finished, "la última entrada ocurre antes de limpiar sus enemigos")
	for enemy: Dictionary in waves_battle.enemies: enemy["hp"] = 0.0
	waves_battle._remove_dead()
	waves_battle._update_completed_waves()
	waves_battle.step(1.0 / 60.0)
	_check(waves_battle.finished and waves_battle.completed_waves == waves_battle.active_waves.size(), "termina solo después de consumir el calendario y limpiar las fases")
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
	var roots_first: Dictionary = _spawn_fixture_enemy(mage_battle, "sprout", 2, 220.0)
	var roots_second: Dictionary = _spawn_fixture_enemy(mage_battle, "sprout", 2, 220.0, 0.1)
	var roots_outside: Dictionary = _spawn_fixture_enemy(mage_battle, "sprout", 1, 220.0)
	for enemy: Dictionary in [roots_first, roots_second, roots_outside]:
		enemy["hp"] = 300.0
		enemy["max_hp"] = 300.0
		enemy["speed"] = 20.0
		enemy["damage"] = 0.0
	_check(mage_battle.cast_ability(0), "mage skill activates")
	_check(is_equal_approx(float(roots_first.slow_time), 6.0) and is_equal_approx(float(roots_second.slow_time), 6.0) and is_zero_approx(float(roots_outside.slow_time)), "mage roots controls its highest-value group without a sector-selection command")
	_check(float(roots_first.hit) > 0.0 and float(roots_second.hit) > 0.0 and is_zero_approx(float(roots_outside.hit)), "skill feedback follows the automatically selected group")
	_check(int(mage_battle.get_status().threats[2]) == 2 and int(mage_battle.get_status().threats[1]) == 1, "status reports threat counts by sector")
	mage_battle.free()

	var archer_battle: Variant = Battle.new()
	archer_battle.setup({"team": ["archer"], "seed": 29})
	archer_battle.start_battle()
	var piercing_target: Dictionary = _spawn_fixture_enemy(archer_battle, "sprout", 2, 220.0)
	var non_target: Dictionary = _spawn_fixture_enemy(archer_battle, "sprout", 1, 220.0)
	for enemy: Dictionary in [piercing_target, non_target]:
		enemy["hp"] = 300.0
		enemy["max_hp"] = 300.0
		enemy["speed"] = 20.0
		enemy["damage"] = 0.0
	# Legacy ordinal 1 is the piercing shot; it selects the leading threat automatically.
	_check(archer_battle.cast_ability(1), "archer piercing skill activates")
	_check(is_equal_approx(float(archer_battle.enemies[0].slow_time), 0.0) and is_equal_approx(float(archer_battle.enemies[1].slow_time), 0.0), "archer skill does not apply mage slow")
	_check(float(archer_battle.enemies[0].hp) < 300.0 and is_equal_approx(float(archer_battle.enemies[1].hp), 300.0), "archer skill damages only the selected sector")
	archer_battle.free()

	var slow_battle: Variant = Battle.new()
	slow_battle.setup({"team": ["mage"], "seed": 30})
	slow_battle.start_battle()
	slow_battle.attack_timers[0] = 100.0
	var slowed_enemy: Dictionary = _spawn_fixture_enemy(slow_battle, "sprout", 0, 300.0)
	slowed_enemy["slow_time"] = 2.0
	slowed_enemy["slow_factor"] = 0.45
	var distance_after_slow: float = float(slowed_enemy.distance)
	slow_battle._update_enemy(slowed_enemy, 1.0)
	var moved_distance_after_slow: float = float(slowed_enemy.distance)
	_check(is_equal_approx(moved_distance_after_slow, distance_after_slow - 9.0) and is_equal_approx(float(slowed_enemy.slow_time), 1.0), "slow reduces movement to 45 percent before expiry")
	slow_battle._update_enemy(slowed_enemy, 1.0)
	_check(is_equal_approx(float(slowed_enemy.distance), moved_distance_after_slow - 20.0) and is_zero_approx(float(slowed_enemy.slow_time)), "enemy returns to full speed when slow expires")
	slow_battle.free()

	var counter_battle: Variant = Battle.new()
	counter_battle.setup({"team": ["archer"], "seed": 31})
	counter_battle.start_battle()
	var counter_target: Dictionary = _spawn_fixture_enemy(counter_battle, "sprout", 0, 220.0)
	var counter_non_target: Dictionary = _spawn_fixture_enemy(counter_battle, "sprout", 1, 220.0)
	for enemy: Dictionary in [counter_target, counter_non_target]:
		enemy["hp"] = 20.0
		enemy["max_hp"] = 20.0
		enemy["speed"] = 0.0
		enemy["damage"] = 0.0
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
	var middle_health_before: float = float(sentinel_battle.rings[1])
	_check(sentinel_battle.cast_ability(1), "Savia activates when a living wall needs healing")
	_check(is_equal_approx(float(sentinel_battle.rings[1]), middle_health_before + 38.0), "Savia heals the most damaged living ring")
	_check(is_equal_approx(float(sentinel_battle.rings[2]), 0.0), "sentinel never revives a destroyed ring")
	sentinel_battle.cooldowns[1] = 0.0
	sentinel_battle.rings[1] = 0.0
	sentinel_battle.rings[0] = 0.0
	sentinel_battle.core -= 20.0
	_check(sentinel_battle.cast_ability(1) and is_equal_approx(float(sentinel_battle.core), float(sentinel_battle.core_max)), "Savia heals the core when no living wall remains")
	sentinel_battle.cooldowns[1] = 0.0
	sentinel_battle.core = sentinel_battle.core_max
	_check(not sentinel_battle.cast_ability(1) and is_equal_approx(float(sentinel_battle.cooldowns[1]), 0.0), "Savia cannot spend cooldown when all defenses are healthy")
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
	app.training_deployment_mode = "legacy_static"
	_check(app.profile.set_training_deployment_mode("legacy_static"), "isolates the legacy run mode in a test-only profile")
	app.selected_team = ["archer", "mage"]
	app.start_run()
	_check(str(app.screen) == "battle" and app.battle != null, "starts run and creates battle node")
	if app.battle == null:
		app.queue_free()
		return
	await _send_key(KEY_E)
	_check(int(app.selected_slot) == 1, "E changes the selected legacy guardian in the battle scene", "selected_slot=%d, mode=%s, screen=%s" % [int(app.selected_slot), str(app.deployment_mode), str(app.screen)])
	await _send_key(KEY_Q)
	_check(int(app.selected_slot) == 0, "Q returns to the first legacy guardian")
	var legacy_target: Dictionary = _spawn_fixture_enemy(app.battle, "sprout", 0, 180.0)
	legacy_target["hp"] = 300.0
	legacy_target["max_hp"] = 300.0
	legacy_target["speed"] = 0.0
	legacy_target["damage"] = 0.0
	await _send_key(KEY_1)
	_check(int(app.battle.ability_use_counts.get("legacy:archer|ability:archer:volley", 0)) == 1 and float(app.battle.cooldowns[0]) > 0.0, "1 activates the first legacy guardian power against a valid target")
	await _test_loot_pause_roundtrip(app, "legacy_static")
	await _test_loot_skip_legacy(app)
	await _send_key(KEY_SPACE)
	_check(bool(app.paused) and bool(app.battle.paused), "space shortcut pauses battle before GUI handling")
	await _send_key(KEY_SPACE)
	_check(not bool(app.paused) and not bool(app.battle.paused), "space shortcut resumes battle")
	app.show_hub()
	_check(str(app.screen) == "hub" and app.battle == null, "return to hub clears the battle reference")
	app.audio.set_muted(true)
	app.queue_free()
	await process_frame
	await process_frame

	var assigned_app: Node = packed.instantiate()
	root.add_child(assigned_app)
	await process_frame
	var assigned_profile_path: String = _new_test_path()
	assigned_app.profile = ProfileStore.new(assigned_profile_path)
	assigned_app.selected_team = ["archer", "mage"]
	assigned_app.formation = assigned_app.profile.data.get("formation", {}).duplicate(true)
	assigned_app.training_deployment_mode = "assigned_posts"
	_check(assigned_app.profile.set_training_deployment_mode("assigned_posts"), "stores assigned_posts in an isolated training profile")
	assigned_app.start_run()
	_check(str(assigned_app.screen) == "battle" and assigned_app.battle != null and str(assigned_app.battle.deployment_mode) == "assigned_posts", "starts the assigned-posts mode through the main scene")
	if assigned_app.battle != null:
		_check(bool(assigned_app.battle.content_valid) and assigned_app.roster_signature_buttons.size() == 2, "assigned scene builds one visible signature control per deployed guardian")
		var loaded_scenario_enemies: int = 0
		for phase: Dictionary in assigned_app.battle.active_waves:
			for event: Dictionary in phase.get("events", []):
				loaded_scenario_enemies += event.get("enemies", []).size()
		_check(str(assigned_app.battle.active_scenario_id) == "iteration_13_90s_two_fronts_52" and loaded_scenario_enemies == 52 and is_equal_approx(float(assigned_app.battle.ritual_duration), 90.0), "assigned run loads the promoted 52-enemy, 90-second scenario")
		var assigned_target: Dictionary = _spawn_fixture_enemy(assigned_app.battle, "sprout", 0, 180.0)
		assigned_target["hp"] = 300.0
		assigned_target["max_hp"] = 300.0
		assigned_target["speed"] = 0.0
		assigned_target["damage"] = 0.0
		await _send_key(KEY_1)
		_check(int(assigned_app.battle.ability_use_counts.get("legacy:archer|ability:archer:volley", 0)) == 1 and float(assigned_app.battle.cooldowns[0]) > 0.0, "1 activates the first assigned guardian signature by instance ID")
		await _test_loot_pause_roundtrip(assigned_app, "assigned_posts")
		await _test_spark_skip_with_no_valid_targets(assigned_app)
		await _send_key(KEY_SPACE)
		_check(bool(assigned_app.battle.paused), "Space pauses assigned-posts combat")
		await _send_key(KEY_SPACE)
		_check(not bool(assigned_app.battle.paused), "Space resumes assigned-posts combat")
	assigned_app.queue_free()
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
	var no_blessing_status: Dictionary = b.get_status()
	_check(not b.awaiting_choice and no_blessing_status.get("blessings", []).is_empty() and not b.choose_blessing("focus"), "intermission and blessing API are retired from the current calendar")
	var previous_cooldown: float = float(b.cooldowns[0])
	_check(not b.reduce_cooldown(0) and is_equal_approx(float(b.cooldowns[0]), previous_cooldown), "legacy cooldown rush cannot bypass the timed encounter flow")
	var capture_default: Variant = Battle.new()
	capture_default.setup({"team": ["archer", "mage"], "scenario_file": "res://data/scenarios/iteration_13.json", "diagnostic_scenario_id": "learning_13"})
	var capture_override: Variant = Battle.new()
	capture_override.setup({"team": ["archer", "mage"], "scenario_file": "res://data/scenarios/iteration_13.json", "diagnostic_scenario_id": "learning_13", "seed": 7319})
	_check(capture_default.content_valid and int(capture_default.combat_seed) == 42 and capture_override.content_valid and int(capture_override.combat_seed) == 7319, "capture scenario defaults to seed 42 and preserves an explicit seed override")
	capture_default.free()
	capture_override.free()
	b.setup({"team": ["archer", "mage"]})
	_check(b.blessings.is_empty() and is_equal_approx(b.damage_multiplier, 1.0) and is_equal_approx(b.cooldown_multiplier, 1.0), "run bonuses remain neutral in a new setup")
	b.start_battle()
	b.attack_timers[0] = 100.0
	b.attack_timers[1] = 100.0
	var shaman: Dictionary = _spawn_fixture_enemy(b, "shaman", 0, 210.0)
	var nearby_ally: Dictionary = _spawn_fixture_enemy(b, "sprout", 0, 210.0, 0.1)
	var distant_ally: Dictionary = _spawn_fixture_enemy(b, "sprout", 2, 210.0)
	for enemy: Dictionary in [shaman, nearby_ally, distant_ally]: enemy["speed"] = 0.0
	shaman["hp"] = 30.0
	nearby_ally["hp"] = 30.0
	distant_ally["hp"] = 30.0
	b._begin_enemy_threat(shaman, "heal", 0.01)
	b._update_enemy(shaman, 0.02)
	_check(is_equal_approx(float(shaman.hp), 30.0) and is_equal_approx(float(nearby_ally.hp), 50.0) and is_equal_approx(float(distant_ally.hp), 30.0), "shaman telegraph heals only a nearby damaged ally, not itself or a distant target")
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
