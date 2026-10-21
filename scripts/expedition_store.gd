extends RefCounted
## Economía experimental separada del laboratorio y del perfil antiguo.
## Toda transacción persiste antes de exponer el nuevo saldo al juego.

const SCHEMA_VERSION: int = 1
const STARTING_LIGHT: int = 30
const VICTORY_LIGHT: int = 15
const MAX_SAFE_INTEGER: int = 9007199254740991
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const GEAR_PRICES: Dictionary = {"swift": 20, "focus": 20}
const KNOWN_GEAR: Array[String] = ["balanced", "swift", "focus"]

var save_path: String
var data: Dictionary = {}
var last_error: String = ""
var read_only: bool = false
var _recovered_backup: bool = false

func _init(path: String = "user://expedition_profile.json") -> void:
	save_path = path
	data = default_profile()
	load_profile()

func default_profile() -> Dictionary:
	return {
		"version": SCHEMA_VERSION,
		"light": STARTING_LIGHT,
		"owned": ["balanced"],
		"equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"},
		"completed_runs": [],
		"attempts": 0,
		"victories": 0
	}

func _is_integer(value: Variant) -> bool:
	if value is int:
		return value >= 0 and value <= MAX_SAFE_INTEGER
	if value is float:
		return is_finite(value) and value >= 0.0 and value <= float(MAX_SAFE_INTEGER) and floor(value) == value
	return false

func valid_profile(value: Dictionary) -> bool:
	if not _is_integer(value.get("version")) or int(value["version"]) != SCHEMA_VERSION:
		return false
	for key: String in ["light", "attempts", "victories"]:
		if not _is_integer(value.get(key)):
			return false
	if int(value["victories"]) > int(value["attempts"]):
		return false
	if not value.get("owned") is Array or not value.get("equipment") is Dictionary or not value.get("completed_runs") is Array:
		return false
	var owned: Array = value["owned"]
	var seen_gear: Array = []
	for gear: Variant in owned:
		if not gear is String or gear not in KNOWN_GEAR or gear in seen_gear:
			return false
		seen_gear.append(gear)
	if "balanced" not in owned:
		return false
	var equipment: Dictionary = value["equipment"]
	if equipment.size() != HEROES.size():
		return false
	for hero: String in HEROES:
		if not equipment.get(hero) is String or equipment[hero] not in owned:
			return false
	var seen_runs: Dictionary = {}
	for run_id: Variant in value["completed_runs"]:
		if not run_id is String or run_id.strip_edges().is_empty() or seen_runs.has(run_id):
			return false
		seen_runs[run_id] = true
	return int(value["attempts"]) == seen_runs.size()

func load_profile() -> bool:
	read_only = false
	_recovered_backup = false
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".bak"):
		last_error = ""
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
			_recovered_backup = candidate == save_path + ".bak"
			last_error = "Se recuperó la copia de seguridad de la expedición." if _recovered_backup else ""
			return true
	read_only = true
	last_error = "No se pudo leer la expedición. Conservamos los archivos; las compras y recompensas están suspendidas."
	return false

func _commit(next_data: Dictionary) -> bool:
	if read_only:
		last_error = "El progreso está protegido por un error de lectura; no aplicamos cambios."
		return false
	if not valid_profile(next_data):
		last_error = "El cambio de expedición no es válido."
		return false
	var temporary: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo guardar la expedición; no aplicamos el cambio."
		return false
	file.store_string(JSON.stringify(next_data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		last_error = "No se pudo completar el guardado; no aplicamos el cambio."
		return false
	var target: String = ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		# Una recuperación nunca copia el archivo dañado sobre el respaldo sano.
		var backup_path: String = target + ".corrupt-" + str(Time.get_ticks_usec()) if _recovered_backup else target + ".bak"
		if DirAccess.copy_absolute(target, backup_path) != OK:
			last_error = "No se pudo preservar el progreso anterior; no aplicamos el cambio."
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), target) != OK:
		last_error = "No se pudo reemplazar el progreso; no aplicamos el cambio."
		return false
	data = next_data.duplicate(true)
	_recovered_backup = false
	last_error = ""
	return true

func purchase_gear(gear_id: String) -> bool:
	if not GEAR_PRICES.has(gear_id):
		last_error = "Ese equipo no está a la venta."
		return false
	if gear_id in data["owned"]:
		last_error = "Ese equipo ya está disponible para tus guardianes."
		return false
	var price: int = int(GEAR_PRICES[gear_id])
	if int(data["light"]) < price:
		last_error = "No tienes suficiente luz."
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - price
	next["owned"].append(gear_id)
	return _commit(next)

func equip(hero_id: String, gear_id: String) -> bool:
	if hero_id not in HEROES or gear_id not in data["owned"]:
		last_error = "El guardián o el equipo no están disponibles."
		return false
	if data["equipment"][hero_id] == gear_id:
		last_error = ""
		return not read_only
	var next: Dictionary = data.duplicate(true)
	next["equipment"][hero_id] = gear_id
	return _commit(next)

func spend_light(amount: int) -> bool:
	if amount <= 0 or int(data["light"]) < amount:
		last_error = "No tienes suficiente luz o el importe no es válido."
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - amount
	return _commit(next)

func reward_amount_for(won: bool, completed_waves: int = 0) -> int:
	return VICTORY_LIGHT if won else clampi(completed_waves, 0, 3) * 2

func reward(run_id: String, won: bool, completed_waves: int = 0) -> bool:
	if run_id.strip_edges().is_empty():
		last_error = "La partida no tiene un identificador válido."
		return false
	if run_id in data["completed_runs"]:
		last_error = "La recompensa de esta partida ya fue registrada."
		return false
	var reward_amount: int = reward_amount_for(won, completed_waves)
	if int(data["attempts"]) >= MAX_SAFE_INTEGER or int(data["light"]) > MAX_SAFE_INTEGER - reward_amount:
		last_error = "El progreso alcanzó su límite de guardado."
		return false
	var next: Dictionary = data.duplicate(true)
	next["completed_runs"].append(run_id)
	next["attempts"] = int(next["attempts"]) + 1
	next["victories"] = int(next["victories"]) + (1 if won else 0)
	next["light"] = int(next["light"]) + reward_amount
	return _commit(next)
