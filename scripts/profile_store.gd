extends RefCounted
## Roster y registros locales. La moneda y las recompensas pertenecen a ExpeditionStore.

const SCHEMA_VERSION: int = 3
const LEGACY_SCHEMA_VERSION: int = 1
const PREVIOUS_SCHEMA_VERSION: int = 2
const COMBAT_LOG_SCHEMA_VERSION: int = 2
const LEGACY_COMBAT_LOG_SCHEMA_VERSION: int = 1
const KNOWN_DEFINITIONS: Array[String] = ["archer", "mage", "sentinel"]
const POST_IDS: Array[String] = ["north", "east", "south", "west"]
# These values are read only to validate saves made by the previous product.
const DEPLOYMENT_MODES: Array[String] = ["legacy_static", "assigned_posts"]
const TRAINING_DURATIONS: Array[String] = ["quick", "long"]
const MAX_ROSTER_SIZE: int = 3
const MAX_SAFE_INTEGER: int = 9007199254740991
const DEFAULT_FORMATION: Dictionary = {"archer": 0, "mage": 2, "sentinel": 1}
const LEGACY_SIGNATURES: Dictionary = {
	"archer": "ability:archer:volley",
	"mage": "ability:mage:roots",
	"sentinel": "ability:sentinel:ward"
}
var save_path: String = "user://profile.json"
var data: Dictionary = {}
var last_error: String = ""
var read_only: bool = false
var migration_pending: bool = false
var migration_source_path: String = ""
var migration_payload: Dictionary = {}
var _recovered_backup: bool = false

func _init(path: String = "user://profile.json") -> void:
	save_path = path
	data = default_profile()
	load_profile()

func default_profile() -> Dictionary:
	var result: Dictionary = {"version": SCHEMA_VERSION, "unlocked": ["archer", "mage"], "team": ["archer", "mage"], "upgrades": 0, "formation": DEFAULT_FORMATION.duplicate(), "roster_instances": [], "active_roster": []}
	for definition_id: String in result["unlocked"]:
		result["roster_instances"].append(_make_instance(definition_id))
	result["active_roster"] = _make_active_roster(result["team"], result["formation"], result["roster_instances"])
	return result

func load_profile() -> bool:
	read_only = false
	migration_pending = false
	migration_source_path = ""
	migration_payload.clear()
	_recovered_backup = false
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
		if parse_error == OK and parser.data is Dictionary:
			var version: int = int(parser.data.get("version", -1))
			if version > SCHEMA_VERSION:
				# A newer profile is not a corrupt save: do not fall back to an older backup.
				read_only = true
				last_error = "Este progreso pertenece a una versión más nueva. Se abrió en solo lectura y se conservó intacto."
				return false
			if not valid_profile(parser.data):
				continue
			data = _migrate_profile(parser.data)
			migration_pending = version < SCHEMA_VERSION
			migration_source_path = candidate if migration_pending else ""
			migration_payload = parser.data.duplicate(true) if migration_pending else {}
			_recovered_backup = candidate == save_path + ".bak"
			last_error = "Se recuperó la copia de seguridad." if candidate.ends_with(".bak") else ""
			return true
	read_only = true
	last_error = "No se pudo leer el progreso. Se inició un perfil temporal; conservamos el archivo original."
	return false

func valid_profile(value: Dictionary) -> bool:
	var version: int = int(value.get("version", -1))
	if version not in [LEGACY_SCHEMA_VERSION, PREVIOUS_SCHEMA_VERSION, SCHEMA_VERSION]:
		return false
	if not value.get("unlocked") is Array or not value.get("team") is Array:
		return false
	if version < SCHEMA_VERSION:
		if not value.get("light") is float and not value.get("light") is int:
			return false
		if int(value["light"]) < 0 or not value.get("completed_runs") is Array:
			return false
	var checked_unlocked: Array[String] = []
	for unit: Variant in value["unlocked"]:
		if str(unit) not in KNOWN_DEFINITIONS or str(unit) in checked_unlocked:
			return false
		checked_unlocked.append(str(unit))
	var checked_team: Array = []
	for unit: Variant in value["team"]:
		if str(unit) not in value["unlocked"] or str(unit) in checked_team:
			return false
		checked_team.append(str(unit))
	if int(value.get("upgrades", 0)) < 0:
		return false
	if version == LEGACY_SCHEMA_VERSION:
		return true
	if not value.get("roster_instances") is Array or not value.get("active_roster") is Array:
		return false
	if version == PREVIOUS_SCHEMA_VERSION and str(value.get("training_deployment_mode", "legacy_static")) not in DEPLOYMENT_MODES:
		return false
	if version == PREVIOUS_SCHEMA_VERSION and value.has("training_scenario_duration") and str(value.get("training_scenario_duration", "")) not in TRAINING_DURATIONS:
		return false
	if version == SCHEMA_VERSION and (value.has("light") or value.has("completed_runs") or value.has("victories") or value.has("attempts") or value.has("training_deployment_mode") or value.has("training_scenario_duration") or value.has("defense_mode")):
		return false
	var instances: Dictionary = {}
	for instance: Variant in value["roster_instances"]:
		if not instance is Dictionary:
			return false
		var instance_id: String = str(instance.get("roster_instance_id", ""))
		var definition_id: String = str(instance.get("definition_id", ""))
		if instance_id.is_empty() or definition_id not in value["unlocked"] or instances.has(instance_id):
			return false
		instances[instance_id] = definition_id
	var active_ids: Array[String] = []
	var projection: Array[String] = []
	for deployment: Variant in value["active_roster"]:
		if not deployment is Dictionary:
			return false
		var instance_id: String = str(deployment.get("roster_instance_id", ""))
		var definition_id: String = str(deployment.get("definition_id", ""))
		var signature_id: String = str(deployment.get("signature_ability_id", ""))
		if not instances.has(instance_id) or str(instances[instance_id]) != definition_id or definition_id not in KNOWN_DEFINITIONS:
			return false
		if str(deployment.get("post_id", "")) not in POST_IDS or instance_id in active_ids:
			return false
		if not signature_id.is_empty() and signature_id != signature_for(definition_id):
			return false
		active_ids.append(instance_id)
		projection.append(definition_id)
	return active_ids.size() == checked_team.size() and projection == checked_team


func _migrate_profile(value: Dictionary) -> Dictionary:
	var migrated: Dictionary = value.duplicate(true)
	if int(migrated.get("version", -1)) == SCHEMA_VERSION:
		return migrated
	var old_version: int = int(migrated.get("version", -1))
	migrated["version"] = SCHEMA_VERSION
	# Safe internal placement is regenerated; old directional preferences are no longer used.
	migrated["formation"] = DEFAULT_FORMATION.duplicate()
	var instances: Array = []
	if old_version == LEGACY_SCHEMA_VERSION:
		for definition_value: Variant in migrated.get("unlocked", []):
			var definition_id: String = str(definition_value)
			instances.append(_make_instance(definition_id))
		migrated["roster_instances"] = instances
		migrated["active_roster"] = _make_active_roster(migrated.get("team", []), migrated["formation"], instances)
	else:
		instances = migrated.get("roster_instances", []).duplicate(true)
		var normalized_roster: Array[Dictionary] = []
		var old_roster: Array = migrated.get("active_roster", [])
		for index: int in range(old_roster.size()):
			var old_entry: Dictionary = old_roster[index].duplicate(true)
			old_entry["post_id"] = _post_for_sector(index % POST_IDS.size())
			normalized_roster.append(old_entry)
		migrated["roster_instances"] = instances
		migrated["active_roster"] = normalized_roster
	# The old currency, modes and outcomes are imported by ExpeditionStore before this save is committed.
	for retired_key: String in ["light", "completed_runs", "victories", "attempts", "training_deployment_mode", "training_scenario_duration", "defense_mode", "mobile_defenders"]:
		migrated.erase(retired_key)
	return migrated


func _unit_catalog() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	return parsed if parsed is Dictionary else {}


func signature_for(definition_id: String) -> String:
	var definition: Dictionary = _unit_catalog().get(definition_id, {})
	var signature_id: String = str(definition.get("signature_ability_id", ""))
	if not signature_id.is_empty():
		return signature_id
	return str(LEGACY_SIGNATURES.get(definition_id, ""))


func _make_instance(definition_id: String) -> Dictionary:
	return {"roster_instance_id": "legacy:" + definition_id, "definition_id": definition_id, "signature_ability_id": signature_for(definition_id)}


func _post_for_sector(sector: int) -> String:
	return POST_IDS[clampi(sector, 0, POST_IDS.size() - 1)]


func _make_active_roster(team: Array, formation: Dictionary, instances: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in range(team.size()):
		var definition_id: String = str(team[index])
		var instance: Dictionary = {}
		for candidate: Variant in instances:
			if candidate is Dictionary and str(candidate.get("definition_id", "")) == definition_id:
				instance = candidate
				break
		if instance.is_empty():
			instance = _make_instance(definition_id)
			instances.append(instance)
		var fallback_sector: int = [0, 2, 1][index % 3]
		var sector: int = int(formation.get(definition_id, fallback_sector))
		result.append({"roster_instance_id": str(instance["roster_instance_id"]), "definition_id": definition_id, "post_id": _post_for_sector(sector), "signature_ability_id": signature_for(definition_id)})
	return result


func get_instance_for_definition(definition_id: String) -> Dictionary:
	for instance: Variant in data.get("roster_instances", []):
		if instance is Dictionary and str(instance.get("definition_id", "")) == definition_id:
			return instance.duplicate(true)
	return {}


func ensure_roster_instances() -> bool:
	var instances: Array = data.get("roster_instances", []).duplicate(true)
	var changed: bool = false
	for definition_value: Variant in data.get("unlocked", []):
		var definition_id: String = str(definition_value)
		if get_instance_for_definition(definition_id).is_empty():
			instances.append(_make_instance(definition_id))
			changed = true
	if changed:
		data["roster_instances"] = instances
	return changed


func ensure_iteration14_squad_guardian() -> bool:
	var unlocked_value: Variant = data.get("unlocked", [])
	var instances_value: Variant = data.get("roster_instances", [])
	if not unlocked_value is Array or not instances_value is Array:
		return false
	var next: Dictionary = data.duplicate(true)
	var unlocked: Array = next["unlocked"].duplicate()
	var instances: Array = next["roster_instances"].duplicate(true)
	var changed: bool = false
	if "sentinel" not in unlocked:
		unlocked.append("sentinel")
		changed = true
	var has_sentinel_instance: bool = instances.any(func(entry: Variant) -> bool: return entry is Dictionary and str(entry.get("definition_id", "")) == "sentinel")
	if not has_sentinel_instance:
		instances.append(_make_instance("sentinel"))
		changed = true
	if not changed:
		return true
	next["unlocked"] = unlocked
	next["roster_instances"] = instances
	if read_only:
		# Keep the protected save untouched; this session can still run the free lab.
		data = next
		return true
	return commit(next)


func active_roster_for(team: Array, formation: Dictionary = {}) -> Array[Dictionary]:
	var instances: Variant = data.get("roster_instances", [])
	var copy: Array = instances.duplicate(true) if instances is Array else []
	return _make_active_roster(team, formation, copy)


func validate_capacity(capacity: int, _available_posts: int, eligible_instances: int, runtime_max: int) -> bool:
	# The old post count is accepted only as an internal adapter argument. It no longer constrains a Defender run.
	return capacity > 0 and capacity <= MAX_ROSTER_SIZE and capacity <= eligible_instances and capacity <= runtime_max


func set_active_roster(roster: Array, capacity: int, runtime_max: int = MAX_ROSTER_SIZE, _cost_limit: int = MAX_SAFE_INTEGER) -> bool:
	var inventory: Array = data.get("roster_instances", [])
	if roster.size() < 2 or roster.size() > capacity or not validate_capacity(capacity, MAX_ROSTER_SIZE, inventory.size(), runtime_max):
		return false
	var known_instances: Dictionary = {}
	for instance: Variant in inventory:
		if instance is Dictionary:
			known_instances[str(instance.get("roster_instance_id", ""))] = instance
	var ids: Array[String] = []
	var projection: Array[String] = []
	var normalized: Array[Dictionary] = []
	for index: int in range(roster.size()):
		var value: Variant = roster[index]
		if not value is Dictionary:
			return false
		var entry: Dictionary = value
		var instance_id: String = str(entry.get("roster_instance_id", ""))
		var definition_id: String = str(entry.get("definition_id", ""))
		# post_id remains a compatibility field for older battle adapters; it is assigned automatically.
		var post_id: String = POST_IDS[index % POST_IDS.size()]
		if instance_id in ids or not known_instances.has(instance_id) or str(known_instances[instance_id].get("definition_id", "")) != definition_id:
			return false
		if definition_id not in data.get("unlocked", []):
			return false
		var signature_id: String = str(entry.get("signature_ability_id", signature_for(definition_id)))
		if signature_id != signature_for(definition_id):
			return false
		ids.append(instance_id)
		projection.append(definition_id)
		normalized.append({"roster_instance_id": instance_id, "definition_id": definition_id, "post_id": post_id, "signature_ability_id": signature_id})
	var next: Dictionary = data.duplicate(true)
	next["active_roster"] = normalized
	next["team"] = projection
	return commit(next)


func save_profile() -> bool:
	if read_only:
		last_error = "El progreso está protegido en solo lectura; no se reemplazó el archivo original."
		return false
	if int(data.get("version", -1)) < SCHEMA_VERSION:
		data = _migrate_profile(data)
	if not valid_profile(data):
		last_error = "El perfil actual no cumple el esquema; no se escribió ningún cambio."
		return false
	var temporary: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo guardar el progreso."
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		last_error = "No se pudo completar el archivo temporal del progreso."
		return false
	var target: String = ProjectSettings.globalize_path(save_path)
	if migration_pending and not migration_source_path.is_empty():
		var old_version: int = int(migration_payload.get("version", LEGACY_SCHEMA_VERSION))
		var legacy_backup: String = save_path + ".legacy-v%d" % old_version
		if not FileAccess.file_exists(legacy_backup):
			var preserve_error: Error = DirAccess.copy_absolute(ProjectSettings.globalize_path(migration_source_path), ProjectSettings.globalize_path(legacy_backup))
			if preserve_error != OK:
				last_error = "No se pudo preservar el perfil anterior; se canceló la migración guardada."
				return false
	if FileAccess.file_exists(save_path):
		var current_file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
		if current_file != null:
			var current_parser: JSON = JSON.new()
			var current_parse_error: Error = current_parser.parse(current_file.get_as_text())
			current_file.close()
			var current_data: Variant = current_parser.data if current_parse_error == OK else null
			if current_data is Dictionary and int(current_data.get("version", -1)) < SCHEMA_VERSION:
				var legacy_backup: String = save_path + ".legacy-v%d" % int(current_data.get("version", LEGACY_SCHEMA_VERSION))
				if not FileAccess.file_exists(legacy_backup):
					var legacy_error: Error = DirAccess.copy_absolute(target, ProjectSettings.globalize_path(legacy_backup))
					if legacy_error != OK:
						last_error = "No se pudo preservar el perfil anterior; se canceló la migración guardada."
						return false
		var backup_is_migration_source: bool = migration_pending and migration_source_path == save_path + ".bak"
		if _recovered_backup or backup_is_migration_source:
			var corrupt_path: String = target + ".corrupt-" + str(Time.get_ticks_usec())
			var corrupt_error: Error = DirAccess.copy_absolute(target, corrupt_path)
			if corrupt_error != OK:
				last_error = "No se pudo preservar el archivo actual; se canceló la migración guardada."
				return false
		else:
			var backup_error: Error = DirAccess.copy_absolute(target, target + ".bak")
			if backup_error != OK:
				last_error = "No se pudo crear la copia del progreso; no aplicamos el cambio."
				return false
	var error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), target)
	if error != OK:
		last_error = "No se pudo reemplazar el progreso guardado."
		return false
	migration_pending = false
	migration_source_path = ""
	migration_payload.clear()
	_recovered_backup = false
	last_error = ""
	return true

func commit(next_data: Dictionary) -> bool:
	var previous: Dictionary = data.duplicate(true)
	data = next_data
	if save_profile():
		return true
	data = previous
	return false


func export_payload() -> Dictionary:
	return {"format": "momoi-profile", "format_version": 1, "data": data.duplicate(true)}


func validate_payload(payload: Variant) -> bool:
	if not payload is Dictionary:
		return false
	if str((payload as Dictionary).get("format", "")) != "momoi-profile" or int((payload as Dictionary).get("format_version", -1)) != 1:
		return false
	var incoming: Variant = (payload as Dictionary).get("data", null)
	if not incoming is Dictionary:
		return false
	if int((incoming as Dictionary).get("version", -1)) != SCHEMA_VERSION:
		return false
	return valid_profile(incoming)


func import_payload(payload: Variant) -> bool:
	if not validate_payload(payload):
		last_error = "El perfil importado no es válido o usa otro esquema."
		return false
	return commit(((payload as Dictionary)["data"] as Dictionary).duplicate(true))

func spend(amount: int) -> bool:
	last_error = "La luz se administra en la tienda de expedición."
	return false

func recruit(unit_id: String, cost: int) -> bool:
	last_error = "Los guardianes no se compran desde el perfil de equipo."
	return false

func buy_upgrade(cost: int) -> bool:
	last_error = "Las mejoras permanentes aún no están disponibles en este corte."
	return false

func set_team(team: Array, formation: Dictionary = {}) -> bool:
	if team.size() < 2 or team.size() > MAX_ROSTER_SIZE:
		return false
	var seen: Array = []
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
	for entry: Variant in team:
		var unit_id: String = str(entry)
		if unit_id not in data["unlocked"] or unit_id in seen:
			return false
		seen.append(unit_id)
	for unit_id: Variant in formation:
		if str(unit_id) not in definitions or int(formation[unit_id]) < 0 or int(formation[unit_id]) > 3:
			return false
	var next: Dictionary = data.duplicate(true)
	var next_formation: Dictionary = formation.duplicate() if not formation.is_empty() else next.get("formation", {"archer": 0, "mage": 2, "sentinel": 1}).duplicate()
	var instances: Array = next.get("roster_instances", []).duplicate(true)
	for unit_value: Variant in next["unlocked"]:
		var unit_id: String = str(unit_value)
		if not instances.any(func(entry: Dictionary) -> bool: return str(entry.get("definition_id", "")) == unit_id):
			instances.append(_make_instance(unit_id))
	var active: Array[Dictionary] = _make_active_roster(team, next_formation, instances)
	var normalized: Array[Dictionary] = []
	for entry: Dictionary in active:
		normalized.append(entry)
	next["roster_instances"] = instances
	next["active_roster"] = normalized
	next["team"] = team.duplicate()
	next["formation"] = next_formation
	return commit(next)

func record_result(_run_id: String, _won: bool, _reward: int) -> bool:
	last_error = "El resultado y la recompensa se registran en ExpeditionStore."
	return false

func record_combat_log(run_id: String, record: Dictionary) -> bool:
	var safe_run_id: String = run_id.validate_filename()
	if run_id.is_empty() or safe_run_id != run_id or str(record.get("run_id", "")) != run_id:
		last_error = "El identificador de la partida no es válido."
		return false
	if int(record.get("schema_version", -1)) not in [LEGACY_COMBAT_LOG_SCHEMA_VERSION, COMBAT_LOG_SCHEMA_VERSION] or not record.get("events", []) is Array or not record.get("summary", {}) is Dictionary:
		last_error = "El registro de combate no cumple su esquema."
		return false
	var log_directory: String = "user://combat_logs"
	var absolute_directory: String = ProjectSettings.globalize_path(log_directory)
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		last_error = "No se pudo crear el registro local de partidas."
		return false
	var target_path: String = log_directory.path_join(safe_run_id + ".json")
	if FileAccess.file_exists(target_path):
		var existing_file: FileAccess = FileAccess.open(target_path, FileAccess.READ)
		if existing_file != null:
			var parsed: Variant = JSON.parse_string(existing_file.get_as_text())
			existing_file.close()
			if parsed is Dictionary and str(parsed.get("run_id", "")) == run_id and int(parsed.get("schema_version", -1)) == int(record.get("schema_version", -1)):
				last_error = ""
				return true
		last_error = "Ya existe un registro local con contenido inválido; no se reemplazó."
		return false
	var temporary_path: String = target_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo escribir el registro local de combate."
		return false
	file.store_string(JSON.stringify(record, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		last_error = "No se pudo completar el registro local de combate."
		return false
	var rename_error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(target_path))
	if rename_error != OK:
		last_error = "No se pudo finalizar el registro local de combate."
		return false
	last_error = ""
	return true
