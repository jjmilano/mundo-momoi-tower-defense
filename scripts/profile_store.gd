extends RefCounted
## Un único dueño de la moneda y el progreso. No guarda estados de enemigos.

const SCHEMA_VERSION: int = 1
const STARTING_LIGHT: int = 30
var save_path: String = "user://profile.json"
var data: Dictionary = {}
var last_error: String = ""

func _init(path: String = "user://profile.json") -> void:
	save_path = path
	data = default_profile()
	load_profile()

func default_profile() -> Dictionary:
	return {"version": SCHEMA_VERSION, "light": STARTING_LIGHT, "unlocked": ["archer", "mage"], "team": ["archer", "mage"], "completed_runs": [], "victories": 0, "attempts": 0, "upgrades": 0}

func load_profile() -> bool:
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".bak"):
		return true
	for candidate: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file: FileAccess = FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var parser: JSON = JSON.new()
		var parse_error: Error = parser.parse(file.get_as_text())
		file.close()
		if parse_error == OK and parser.data is Dictionary and valid_profile(parser.data):
			data = parser.data
			last_error = "Se recuperó la copia de seguridad." if candidate.ends_with(".bak") else ""
			return true
	last_error = "No se pudo leer el progreso. Se inició un perfil temporal; conservamos el archivo original."
	return false

func valid_profile(value: Dictionary) -> bool:
	if int(value.get("version", -1)) != SCHEMA_VERSION:
		return false
	if not value.get("light") is float and not value.get("light") is int:
		return false
	if int(value["light"]) < 0 or not value.get("unlocked") is Array or not value.get("team") is Array or not value.get("completed_runs") is Array:
		return false
	var known: Array = ["archer", "mage", "sentinel"]
	for unit: Variant in value["unlocked"]:
		if str(unit) not in known:
			return false
	var checked_team: Array = []
	for unit: Variant in value["team"]:
		if str(unit) not in value["unlocked"] or str(unit) in checked_team:
			return false
		checked_team.append(str(unit))
	return int(value.get("upgrades", 0)) >= 0

func save_profile() -> bool:
	var temporary: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo guardar el progreso."
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	file.close()
	var target: String = ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		var backup_error: Error = DirAccess.copy_absolute(target, target + ".bak")
		if backup_error != OK:
			last_error = "No se pudo crear la copia del progreso; no aplicamos el cambio."
			return false
	var error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), target)
	if error != OK:
		last_error = "No se pudo reemplazar el progreso guardado."
		return false
	last_error = ""
	return true

func commit(next_data: Dictionary) -> bool:
	var previous: Dictionary = data.duplicate(true)
	data = next_data
	if save_profile():
		return true
	data = previous
	return false

func spend(amount: int) -> bool:
	if amount <= 0 or int(data["light"]) < amount:
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - amount
	return commit(next)

func recruit(unit_id: String, cost: int) -> bool:
	if unit_id != "sentinel" or unit_id in data["unlocked"] or cost <= 0 or int(data["light"]) < cost:
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - cost
	next["unlocked"].append(unit_id)
	return commit(next)

func buy_upgrade(cost: int) -> bool:
	if int(data["upgrades"]) >= 2 or cost <= 0 or int(data["light"]) < cost:
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - cost
	next["upgrades"] = int(next["upgrades"]) + 1
	return commit(next)

func set_team(team: Array, formation: Dictionary = {}) -> bool:
	if team.is_empty() or team.size() > 2:
		return false
	var total: int = 0
	var seen: Array = []
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	for entry: Variant in team:
		var unit_id: String = str(entry)
		if unit_id not in data["unlocked"] or unit_id in seen:
			return false
		total += int(definitions.get(unit_id, {}).get("cost", 999))
		seen.append(unit_id)
	if total > 7:
		return false
	var next: Dictionary = data.duplicate(true)
	next["team"] = team.duplicate()
	for unit_id: Variant in formation:
		if str(unit_id) not in definitions or int(formation[unit_id]) < 0 or int(formation[unit_id]) > 3:
			return false
	if not formation.is_empty():
		next["formation"] = formation.duplicate()
	return commit(next)

func record_result(run_id: String, won: bool, reward: int) -> bool:
	if run_id.is_empty() or run_id in data["completed_runs"]:
		return false
	var next: Dictionary = data.duplicate(true)
	next["completed_runs"].append(run_id)
	next["attempts"] = int(next["attempts"]) + 1
	next["victories"] = int(next["victories"]) + (1 if won else 0)
	next["light"] = int(next["light"]) + maxi(0, reward)
	return commit(next)
