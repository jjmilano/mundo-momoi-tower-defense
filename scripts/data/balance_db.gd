class_name BalanceDB
extends RefCounted
## Capa de datos de tuning de Momoi (F0 de la aplicación de KDR).
##
## RefCounted puro: debe funcionar en tests `--headless --script`, donde los autoloads
## no se inicializan. Las escenas pueden usar una fachada/autoload opcional; la
## simulación recibe el balance inyectado y nunca lee autoloads.
##
## Contrato: JSON manda. `load_all()` carga y valida; `errors` explica con ruta y clave
## qué falló. Los consumidores usan los accesores con fallback explícito, así un JSON
## incompleto degrada a los valores actuales del juego en vez de romper una run.

const SCHEMA_VERSION: int = 1
const DEFAULT_DIR: String = "res://data/balance"
const FILES: Dictionary = {
	"stats": "stats.json",
	"chapters": "chapters.json",
}
const CLAMP_KEYS: Array[String] = ["attack_interval_s", "splash_radius", "range"]
const ROLE_KEYS: Array[String] = ["swarm", "threat", "front", "support"]
const DIFFICULTY_IDS: Array[String] = ["calma", "marcha", "asedio"]

var base_dir: String = DEFAULT_DIR
var data: Dictionary = {}
var errors: Array[String] = []


func _init(directory: String = DEFAULT_DIR) -> void:
	base_dir = directory


## Carga todos los archivos declarados en FILES y valida el esquema.
## Devuelve true solo si no hubo errores de lectura ni de validación.
func load_all() -> bool:
	errors.clear()
	data.clear()
	for key: String in FILES.keys():
		var path: String = _path(key)
		if not FileAccess.file_exists(path):
			errors.append("%s: falta el archivo" % path)
			continue
		var text: String = FileAccess.get_file_as_string(path)
		if text.strip_edges().is_empty():
			errors.append("%s: archivo vacío" % path)
			continue
		var parsed: Variant = JSON.parse_string(text)
		if not (parsed is Dictionary):
			errors.append("%s: JSON inválido (la raíz debe ser un objeto)" % path)
			continue
		data[key] = parsed
	if not errors.is_empty():
		return false
	var details: Array[String] = validate()
	errors.append_array(details)
	return errors.is_empty()


## Valida los datos ya cargados. No lee archivos: sirve para tests y para revalidar.
func validate() -> Array[String]:
	var found: Array[String] = []
	if data.has("stats"):
		_validate_stats(found)
	if data.has("chapters"):
		_validate_chapters(found)
	if found.is_empty() and data.is_empty():
		found.append("sin datos de balance cargados")
	return found


func is_loaded() -> bool:
	return data.has("stats") and data.has("chapters") and errors.is_empty()


# --- Accesores de estadísticas -------------------------------------------------

## Valor numérico de una fila de stats.json, con fallback si falta la ruta.
func stat(section: String, id: String, field: String, fallback: float) -> float:
	var root: Variant = data.get(section, {})
	if not (root is Dictionary):
		return fallback
	var row: Variant = (root as Dictionary).get(id, {})
	if not (row is Dictionary):
		return fallback
	var value: Variant = (row as Dictionary).get(field, fallback)
	return float(value) if _is_number(value) else fallback


## Límites [min, max] de un clamp de héroe, o [] si el archivo no los define.
func hero_clamp_bounds(key: String) -> Array[float]:
	var bounds: Array[float] = []
	var hero: Variant = _stats_root().get("hero", {})
	if not (hero is Dictionary):
		return bounds
	var clamps: Variant = (hero as Dictionary).get("clamps", {})
	if not (clamps is Dictionary):
		return bounds
	var pair: Variant = (clamps as Dictionary).get(key, null)
	return _pair_to_bounds(pair)


## Aplica el clamp del stat indicado; si no existe, devuelve el valor sin tocar.
func clamp_value(key: String, value: float) -> float:
	var bounds: Array[float] = hero_clamp_bounds(key)
	if bounds.size() != 2:
		return value
	return clampf(value, bounds[0], bounds[1])


func crit_enabled() -> bool:
	var crit: Variant = _stats_root().get("crit", {})
	return bool((crit as Dictionary).get("enabled", false)) if crit is Dictionary else false


func crit_chance_bounds() -> Array[float]:
	var crit: Variant = _stats_root().get("crit", {})
	if not (crit is Dictionary):
		return []
	return _pair_to_bounds((crit as Dictionary).get("chance_range", null))


func clamp_crit_chance(value: float) -> float:
	var bounds: Array[float] = crit_chance_bounds()
	if bounds.size() != 2:
		return clampf(value, 0.0, 1.0)
	return clampf(value, bounds[0], bounds[1])


func crit_multiplier() -> float:
	return stat_value("crit", "multiplier", 1.75)


func damage_bonus_max_pct() -> float:
	var hero: Variant = _stats_root().get("hero", {})
	return float((hero as Dictionary).get("damage_bonus_max_pct", 200.0)) if hero is Dictionary else 200.0


func item_level_max() -> int:
	var items: Variant = _stats_root().get("items", {})
	if not (items is Dictionary):
		return 12
	var value: Variant = (items as Dictionary).get("level_max", 12)
	return int(value) if _is_number(value) else 12


func item_level_gain() -> float:
	var items: Variant = _stats_root().get("items", {})
	if not (items is Dictionary):
		return 0.22
	var value: Variant = (items as Dictionary).get("level_gain_per_level", 0.22)
	return float(value) if _is_number(value) else 0.22


## Dificultades declaradas (calma/marcha/asedio), en orden estable.
func difficulty_ids() -> Array[String]:
	return DIFFICULTY_IDS.duplicate()


## Fila de dificultad, o {} si el JSON no la define (el juego cae a marcha).
func difficulty_row(difficulty_id: String) -> Dictionary:
	var difficulties: Variant = _stats_root().get("difficulties", {})
	if not (difficulties is Dictionary):
		return {}
	var row: Variant = (difficulties as Dictionary).get(difficulty_id, {})
	return (row as Dictionary).duplicate(true) if row is Dictionary else {}


func difficulty_value(difficulty_id: String, field: String, fallback: float) -> float:
	var row: Dictionary = difficulty_row(difficulty_id)
	var value: Variant = row.get(field, fallback)
	return float(value) if _is_number(value) else fallback


# --- Accesores de capítulos ----------------------------------------------------

func chapter_rows() -> Array[Dictionary]:
	var rows_out: Array[Dictionary] = []
	var root: Dictionary = _dict(data.get("chapters", {}))
	var rows: Variant = root.get("chapters", [])
	if rows is Array:
		for row: Variant in rows:
			if row is Dictionary:
				rows_out.append(row)
	return rows_out


## Fila del capítulo 1-based; {} si no existe.
func chapter_row(chapter_number: int) -> Dictionary:
	for row: Dictionary in chapter_rows():
		if int(row.get("chapter", 0)) == chapter_number:
			return row
	return {}


func chapter_value(chapter_number: int, field: String, fallback: float) -> float:
	var row: Dictionary = chapter_row(chapter_number)
	var value: Variant = row.get(field, fallback)
	return float(value) if _is_number(value) else fallback


func live_cap(chapter_number: int) -> int:
	var row: Dictionary = chapter_row(chapter_number)
	var value: Variant = row.get("live_cap", -1)
	return int(value) if _is_number(value) else -1


# --- Validación ----------------------------------------------------------------

func _validate_stats(found: Array[String]) -> void:
	var path: String = _path("stats")
	var root: Dictionary = _dict(data.get("stats", {}))
	if _as_int(root.get("schema_version")) != SCHEMA_VERSION:
		found.append("%s: schema_version debe ser %d" % [path, SCHEMA_VERSION])
	var hero: Variant = root.get("hero", null)
	if not (hero is Dictionary):
		found.append("%s: falta hero (objeto)" % path)
	else:
		_validate_hero(path, hero, found)
	var crit: Variant = root.get("crit", null)
	if not (crit is Dictionary):
		found.append("%s: falta crit (objeto)" % path)
	else:
		_validate_crit(path, crit, found)
	var items: Variant = root.get("items", null)
	if items is Dictionary:
		_validate_items(path, items, found)
	var tree: Variant = root.get("tree", null)
	if tree is Dictionary:
		var core_hp: Variant = (tree as Dictionary).get("core_hp_reference", null)
		if not _is_number(core_hp) or float(core_hp) <= 0.0:
			found.append("%s: tree.core_hp_reference debe ser un número > 0" % path)
	_validate_difficulties(path, root.get("difficulties", null), found)


func _validate_hero(path: String, hero: Variant, found: Array[String]) -> void:
	var hero_dict: Dictionary = hero
	var damage_base: Variant = hero_dict.get("damage_base", null)
	if not (damage_base is Array) or (damage_base as Array).size() != 3 or not _all_positive(damage_base):
		found.append("%s: hero.damage_base debe ser un arreglo de 3 números positivos" % path)
	var clamps: Variant = hero_dict.get("clamps", null)
	if not (clamps is Dictionary):
		found.append("%s: falta hero.clamps (objeto)" % path)
	else:
		for key: String in CLAMP_KEYS:
			_validate_pair(path, "hero.clamps.%s" % key, (clamps as Dictionary).get(key, null), found, true)
	var bonus: Variant = hero_dict.get("damage_bonus_max_pct", null)
	if not _is_number(bonus) or float(bonus) < 0.0:
		found.append("%s: hero.damage_bonus_max_pct debe ser un número >= 0" % path)


func _validate_crit(path: String, crit: Variant, found: Array[String]) -> void:
	var crit_dict: Dictionary = crit
	if typeof(crit_dict.get("enabled", null)) != TYPE_BOOL:
		found.append("%s: crit.enabled debe ser booleano" % path)
	if not _validate_pair(path, "crit.chance_range", crit_dict.get("chance_range", null), found, false):
		return
	var chances: Array = crit_dict.get("chance_range", [])
	if float(chances[1]) > 1.0:
		found.append("%s: crit.chance_range max no puede superar 1.0" % path)
	var multiplier: Variant = crit_dict.get("multiplier", null)
	if not _is_number(multiplier) or float(multiplier) < 1.0 or float(multiplier) > 2.5:
		found.append("%s: crit.multiplier debe estar en [1.0, 2.5]" % path)


func _validate_items(path: String, items: Variant, found: Array[String]) -> void:
	var items_dict: Dictionary = items
	var level_min: Variant = items_dict.get("level_min", null)
	var level_max: Variant = items_dict.get("level_max", null)
	if not _is_number(level_min) or int(level_min) < 1:
		found.append("%s: items.level_min debe ser un entero >= 1" % path)
	if not _is_number(level_max) or int(level_max) < 1:
		found.append("%s: items.level_max debe ser un entero >= 1" % path)
	elif _is_number(level_min) and int(level_max) < int(level_min):
		found.append("%s: items.level_max no puede ser menor que level_min" % path)
	for key: String in ["level_gain_per_level", "range_gain_per_level"]:
		var gain: Variant = items_dict.get(key, null)
		if not _is_number(gain) or float(gain) < 0.0:
			found.append("%s: items.%s debe ser un número >= 0" % [path, key])


func _validate_chapters(found: Array[String]) -> void:
	var path: String = _path("chapters")
	var root: Dictionary = _dict(data.get("chapters", {}))
	if _as_int(root.get("schema_version")) != SCHEMA_VERSION:
		found.append("%s: schema_version debe ser %d" % [path, SCHEMA_VERSION])
	var rows: Variant = root.get("chapters", null)
	if not (rows is Array) or (rows as Array).is_empty():
		found.append("%s: chapters debe ser un arreglo no vacío" % path)
		return
	var previous_chapter: int = 0
	for index: int in range((rows as Array).size()):
		var row: Variant = (rows as Array)[index]
		var label: String = "chapters[%d]" % index
		if not (row is Dictionary):
			found.append("%s: %s debe ser un objeto" % [path, label])
			continue
		var row_dict: Dictionary = row
		var chapter_number: Variant = row_dict.get("chapter", null)
		if not _is_number(chapter_number) or int(chapter_number) <= previous_chapter:
			found.append("%s: %s.chapter debe ser un entero creciente (1-based)" % [path, label])
			continue
		previous_chapter = int(chapter_number)
		_validate_multiplier(path, label, "hp_mult", row_dict.get("hp_mult", null), found)
		_validate_multiplier(path, label, "damage_mult", row_dict.get("damage_mult", null), found)
		_validate_speed(path, label, row_dict.get("speed_mult", null), found)
		var live_cap_value: Variant = row_dict.get("live_cap", null)
		if not _is_number(live_cap_value) or int(live_cap_value) < 1 or int(live_cap_value) > 200:
			found.append("%s: %s.live_cap debe ser un entero en [1, 200]" % [path, label])
			continue
		var cap: int = int(live_cap_value)
		var budget: Variant = row_dict.get("role_budget", null)
		if not (budget is Dictionary):
			found.append("%s: %s.role_budget debe ser un objeto" % [path, label])
			continue
		for role: String in ROLE_KEYS:
			var amount: Variant = (budget as Dictionary).get(role, null)
			if not _is_number(amount) or int(amount) < 0:
				found.append("%s: %s.role_budget.%s debe ser un entero >= 0" % [path, label, role])
			elif int(amount) > cap:
				found.append("%s: %s.role_budget.%s (%d) supera live_cap (%d)" % [path, label, role, int(amount), cap])


func _validate_multiplier(path: String, label: String, field: String, value: Variant, found: Array[String]) -> void:
	if not _is_number(value) or float(value) < 1.0 or float(value) > 10.0:
		found.append("%s: %s.%s debe ser un número en [1.0, 10.0]" % [path, label, field])


func _validate_speed(path: String, label: String, value: Variant, found: Array[String]) -> void:
	if not _is_number(value) or float(value) < 0.5 or float(value) > 3.0:
		found.append("%s: %s.speed_mult debe ser un número en [0.5, 3.0]" % [path, label])


## Valida un par [min, max]; devuelve true si el par es numérico y está ordenado.
func _validate_pair(path: String, label: String, value: Variant, found: Array[String], require_positive: bool) -> bool:
	if not (value is Array) or (value as Array).size() != 2:
		found.append("%s: %s debe ser [min, max]" % [path, label])
		return false
	var pair: Array = value
	if not _is_number(pair[0]) or not _is_number(pair[1]):
		found.append("%s: %s debe contener dos números" % [path, label])
		return false
	var low: float = float(pair[0])
	var high: float = float(pair[1])
	if require_positive and low <= 0.0:
		found.append("%s: %s min debe ser > 0" % [path, label])
		return false
	if high < low:
		found.append("%s: %s inválido (min <= max)" % [path, label])
		return false
	return true


func _validate_difficulties(path: String, value: Variant, found: Array[String]) -> void:
	if not (value is Dictionary):
		found.append("%s: falta difficulties (objeto)" % path)
		return
	var difficulties: Dictionary = value
	for difficulty_id: String in DIFFICULTY_IDS:
		var row: Variant = difficulties.get(difficulty_id, null)
		if not (row is Dictionary):
			found.append("%s: falta difficulties.%s (objeto)" % [path, difficulty_id])
			continue
		var row_dict: Dictionary = row
		for field: String in ["enemy_hp_mult", "enemy_damage_mult"]:
			var stat_value: Variant = row_dict.get(field, null)
			if not _is_number(stat_value) or float(stat_value) < 0.5 or float(stat_value) > 2.0:
				found.append("%s: difficulties.%s.%s debe ser un número en [0.5, 2.0]" % [path, difficulty_id, field])
		var bonus: Variant = row_dict.get("elite_chance_bonus", null)
		if not _is_number(bonus) or float(bonus) < 0.0 or float(bonus) > 0.5:
			found.append("%s: difficulties.%s.elite_chance_bonus debe ser un número en [0.0, 0.5]" % [path, difficulty_id])


# --- Utilidades internas -------------------------------------------------------

func _path(key: String) -> String:
	return "%s/%s" % [base_dir, str(FILES[key])]


func _stats_root() -> Dictionary:
	return _dict(data.get("stats", {}))


func stat_value(section: String, field: String, fallback: float) -> float:
	var root: Dictionary = _dict(data.get(section, {}))
	var value: Variant = root.get(field, fallback)
	return float(value) if _is_number(value) else fallback


func _pair_to_bounds(value: Variant) -> Array[float]:
	var bounds: Array[float] = []
	if not (value is Array) or (value as Array).size() != 2:
		return bounds
	var pair: Array = value
	if not _is_number(pair[0]) or not _is_number(pair[1]):
		return bounds
	if float(pair[1]) < float(pair[0]):
		return bounds
	bounds.append(float(pair[0]))
	bounds.append(float(pair[1]))
	return bounds


func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


static func _as_int(value: Variant) -> int:
	return int(value) if _is_number(value) else -1


static func _all_positive(values: Array) -> bool:
	for value: Variant in values:
		if not _is_number(value) or float(value) <= 0.0:
			return false
	return true
