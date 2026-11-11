extends SceneTree
const Progression = preload("res://scripts/run_progression.gd")
const DATA_PATH: String = "res://data/run_upgrades.json"

var level_costs: Array[int] = []


func _initialize() -> void:
	call_deferred("_run")


func _load_level_costs() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		return false
	var progression: Dictionary = (parsed as Dictionary).get("progression", {})
	var values: Variant = progression.get("xp_costs_to_next_level", [])
	if not values is Array:
		return false
	level_costs.clear()
	for value: Variant in values:
		if (not value is int and not value is float) or int(value) <= 0:
			return false
		level_costs.append(int(value))
	return not level_costs.is_empty()


func _run() -> void:
	if not _load_level_costs():
		printerr("FAIL | level costs")
		quit(1)
		return
	var observed := false
	for seed_value: int in range(512):
		var progression: Variant = Progression.new()
		if not progression.configure([{"roster_instance_id": "hero-archer", "definition_id": "archer"}], [], seed_value):
			printerr("FAIL | progression configuration")
			quit(1)
			return
		for level_index: int in range(level_costs.size()):
			progression.gain_xp("enemy-%d" % level_index, level_costs[level_index])
			var choice: Dictionary = progression.get_state().get("current_choice", {})
			var selected: Dictionary = {}
			for option: Dictionary in choice.get("options", []):
				if str(option.get("upgrade_id", "")) == "evolution_archer_triple_volley":
					selected = option
					break
			for candidate_id: String in ["archer_branch", "archer_volley_radius"]:
				if not selected.is_empty(): break
				for option: Dictionary in choice.get("options", []):
					if str(option.get("upgrade_id", "")) == candidate_id:
						selected = option
						break
			if selected.is_empty():
				progression.skip_choice(str(choice.get("choice_id", "")))
			else:
				var response: Dictionary = progression.choose_upgrade(str(choice.get("choice_id", "")), str(selected.get("option_id", "")))
				if str(selected.get("upgrade_id", "")) == "evolution_archer_triple_volley":
					observed = bool(response.get("accepted", false)) and progression.get_modifiers("hero-archer").has("volley_evolution") and str(choice.get("source", "")) == "level_up"
					break
		if observed: break
	print("RESULT | %s | evolution becomes selectable at level-up after recipe" % ("PASS" if observed else "FAIL"))
	quit(0 if observed else 1)
