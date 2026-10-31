extends SceneTree
## Headless simulation only. Rendering, audio, browser and phones are excluded.
const Battle = preload("res://scripts/battle.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({"run_id": "pressure-probe", "scenario_id": "iteration_16_horde", "scenario_file": "res://data/scenarios/iteration_16_horde.json", "manual_tree_control": true, "defense_mode": "tree", "runtime_profile_id": "squad14", "guardian_capacity": 2, "eligible_guardian_count": 2, "seed": 42, "team": ["archer", "mage"], "roster": [{"roster_instance_id": "probe:archer", "definition_id": "archer"}, {"roster_instance_id": "probe:mage", "definition_id": "mage"}]})
	if not battle.content_valid:
		printerr("PRESSURE16 | invalid content: " + str(battle.content_errors))
		quit(1)
		return
	battle.start_battle()
	for index: int in range(60):
		battle._spawn_enemy(false, "sprout", index % 4, 1, "pressure-probe")
	var count: int = battle.enemies.size()
	battle._refresh_skill_targets(0.0, true)
	var status_start: int = Time.get_ticks_usec()
	for _sample: int in range(100): battle.get_status()
	var status_mean: float = float(Time.get_ticks_usec() - status_start) / 100000.0
	var samples: Array[float] = []
	for frame: int in range(300):
		var before: int = Time.get_ticks_usec()
		battle.step(1.0 / 60.0)
		samples.append(float(Time.get_ticks_usec() - before) / 1000.0)
	samples.sort()
	var sum := 0.0
	for sample: float in samples: sum += sample
	print("PRESSURE16 | " + JSON.stringify({"initial_enemies": count, "frames": samples.size(), "mean_ms": snappedf(sum / samples.size(), 0.001), "p95_ms": samples[int(samples.size() * 0.95)], "max_ms": samples.back(), "status_mean_ms": snappedf(status_mean, 0.001), "scope": "headless simulation only"}))
	battle.queue_free()
	quit(0 if count == 60 else 1)
