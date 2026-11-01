extends SceneTree
## G10 del plan 17: tiempo de frame real con render en esta PC (no FPS de
## navegador ni de teléfono). Mide 18/25/40/60 enemigos a dos resoluciones.

const Battle = preload("res://scripts/battle.gd")
const SIZES: Array[Vector2i] = [Vector2i(1440, 900), Vector2i(393, 844)]
const COUNTS: Array[int] = [18, 25, 40, 60]
const WARMUP: int = 60
const SAMPLES: int = 240

var rows: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for size: Vector2i in SIZES:
		for count: int in COUNTS:
			rows.append(await _measure(size, count))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence/iteracion-17/g10"))
	var report: Dictionary = {
		"machine": {
			"os": OS.get_name(),
			"processor": OS.get_processor_name(),
			"video_adapter": RenderingServer.get_video_adapter_name(),
			"godot": Engine.get_version_info().get("string", ""),
			"vsync": "disabled"
		},
		"scope": "rendered window + battle view on this PC; not browser or phone",
		"rows": rows
	}
	var file: FileAccess = FileAccess.open("res://evidence/iteracion-17/g10/frame-time.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("FRAME_TIME | " + JSON.stringify(rows))
	quit(0)


func _measure(size: Vector2i, count: int) -> Dictionary:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var battle: Variant = Battle.new()
	viewport.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": "frame-%dx%d-%d" % [size.x, size.y, count],
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": ["archer", "mage"],
		"roster": [
			{"roster_instance_id": "frame:archer", "definition_id": "archer"},
			{"roster_instance_id": "frame:mage", "definition_id": "mage"}
		]
	})
	battle.start_battle()
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	for index: int in range(count):
		battle._spawn_enemy(false, "sprout", index % 4, -1)
		var enemy: Dictionary = battle.enemies[-1]
		enemy["angle"] = float(index % 16) * TAU / 16.0
		enemy["distance"] = 120.0 + float(index % 8) * 22.0
	battle.set_process(true)
	for warmup: int in range(WARMUP):
		_aim(battle)
		await process_frame
	var wall_samples: Array[float] = []
	var draw_calls: int = 0
	var previous_usec: int = Time.get_ticks_usec()
	for sample_index: int in range(SAMPLES):
		_aim(battle)
		if sample_index % 20 == 0:
			battle.cast_ability(0)
			battle.cast_ability(1)
		await process_frame
		var now: int = Time.get_ticks_usec()
		wall_samples.append(float(now - previous_usec) / 1000.0)
		previous_usec = now
		draw_calls = maxi(draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var row: Dictionary = {
		"viewport": [size.x, size.y],
		"enemies": count,
		"alive_end": (battle.enemies as Array).size(),
		"wall_p50_ms": _percentile(wall_samples, 0.50),
		"wall_p95_ms": _percentile(wall_samples, 0.95),
		"wall_max_ms": _percentile(wall_samples, 1.0),
		"draw_calls_max": draw_calls
	}
	viewport.queue_free()
	return row


func _aim(battle: Variant) -> void:
	var target: Dictionary = {}
	for enemy: Dictionary in battle.enemies:
		if float(enemy.get("hp", 0.0)) > 0.0:
			target = enemy
			break
	if not target.is_empty():
		battle.set_manual_aim(battle._enemy_position(target), true)


func _percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var index: int = clampi(int(round(float(sorted.size() - 1) * fraction)), 0, sorted.size() - 1)
	return snappedf(sorted[index], 0.01)
