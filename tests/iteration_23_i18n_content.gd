extends SceneTree
## Iteración 23 · F6: i18n ES/EN — overlay de contenido (ítems, héroes, gemas, mejoras).
##
## El catálogo data/locale/content_en.json traduce el texto de jugador que vive en
## los datos: items16 (definiciones, familias y presets heredados), gemas, héroes
## (tag, habilidades y talentos), brotes, enemigos con sus ataques de jefe, mejoras
## de run, ramas del árbol, equipos, re-forja, oleadas y capítulos de balance.
##
## Cada campo se compara contra su fuente española leída del JSON de datos. Si la
## traducción falta, L10n.content() devuelve la fuente y el check falla: el
## catálogo no puede quedar incompleto en silencio. También se valida la forma del
## catálogo (schema, locale, ids) y que no haya texto vacío ni restos en español.

const L10nScript = preload("res://scripts/l10n.gd")

const CATALOG_PATH: String = "res://data/locale/content_en.json"
const ITEMS_PATH: String = "res://data/items16.json"
const GEMS_PATH: String = "res://data/gems.json"
const UNITS_PATH: String = "res://data/units.json"
const ENEMIES_PATH: String = "res://data/enemies.json"
const UPGRADES_PATH: String = "res://data/run_upgrades.json"
const TREE_PATH: String = "res://data/tree_progress16.json"
const EQUIPMENT_PATH: String = "res://data/equipment.json"
const FORGE_PATH: String = "res://data/forge_recipes.json"
const WAVES_PATH: String = "res://data/waves.json"
const CHAPTERS_PATH: String = "res://data/balance/chapters.json"

const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const TALENT_IDS: Dictionary = {
	"archer": ["precision", "volley"],
	"mage": ["roots", "burst"],
	"sentinel": ["shield", "repair"],
}
const SECTIONS: Array[String] = [
	"items16",
	"items16_families",
	"items16_legacy_presets",
	"gems",
	"gems_families",
	"units",
	"units_addons",
	"enemies",
	"run_upgrades",
	"tree_progress16",
	"equipment",
	"forge_reforge",
	"waves",
	"chapters",
]

var checks: int = 0
var failures: int = 0
var _entries: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	L10nScript.install("es")
	L10nScript.load_catalogs(true)
	var catalog: Dictionary = _read_json(CATALOG_PATH)
	var entries_value: Variant = catalog.get("entries", {})
	if entries_value is Dictionary:
		_entries = entries_value
	_test_catalog_shape(catalog)
	_test_spanish_fallback()
	L10nScript.install("en")
	_test_items16()
	_test_gems()
	_test_units()
	_test_enemies()
	_test_run_upgrades()
	_test_tree_progress()
	_test_equipment()
	_test_forge_reforge()
	_test_waves()
	_test_chapters()
	# Dejar el servidor en español para no contaminar el resto de la corrida.
	L10nScript.install("es")
	print("RESULT | %s | %d iteration 23 i18n content checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}


func _section(kind: String) -> Dictionary:
	var value: Variant = _entries.get(kind, null)
	if value is Dictionary:
		return value
	return {}


## Comprueba que el catálogo tenga un campo de texto traducido y que L10n lo use.
func _check_field(kind: String, id: String, field: String, source_value: String, label: String) -> void:
	var entry: Dictionary = L10nScript.content_entry(kind, id)
	var value: Variant = entry.get(field, null)
	var translated: String = str(value) if value is String else ""
	var ok: bool = not translated.is_empty() and translated != source_value
	ok = ok and L10nScript.content(kind, id, field, source_value) == translated
	_check(ok, label)


## Igual que _check_field, para mapas anidados (talento, habilidad, umbral, ataque).
func _check_nested(kind: String, id: String, field: String, nested_id: String, source_value: String, label: String) -> void:
	var entry: Dictionary = L10nScript.content_entry(kind, id)
	var nested: Variant = entry.get(field, null)
	var value: Variant = null
	if nested is Dictionary:
		value = (nested as Dictionary).get(nested_id, null)
	var translated: String = str(value) if value is String else ""
	var ok: bool = not translated.is_empty() and translated != source_value
	ok = ok and L10nScript.content_field(kind, id, field, nested_id, source_value) == translated
	_check(ok, label)


func _check_keys(section_value: Variant, expected: Array, label: String) -> void:
	var actual: Array[String] = []
	if section_value is Dictionary:
		for key: Variant in (section_value as Dictionary).keys():
			actual.append(str(key))
	elif section_value is Array:
		for value: Variant in section_value as Array:
			actual.append(str(value))
	var want: Array[String] = []
	for value: Variant in expected:
		want.append(str(value))
	actual.sort()
	want.sort()
	_check(actual == want, label)


func _check_ids(section_value: Variant, expected: Array, label: String) -> void:
	_check_keys(section_value, expected, label)


func _test_catalog_shape(catalog: Dictionary) -> void:
	_check(not catalog.is_empty(), "el catálogo de contenido se puede leer como JSON")
	_check(int(catalog.get("schema_version", -1)) == 1, "el catálogo declara schema_version 1")
	_check(str(catalog.get("locale", "")) == "en", "el catálogo declara locale en")
	_check(str(catalog.get("source_locale", "")) == "es", "el catálogo declara source_locale es")
	_check(not _entries.is_empty(), "el catálogo tiene entradas de contenido")
	_check(_entries.size() == SECTIONS.size(), "el catálogo tiene %d secciones" % SECTIONS.size())
	var section_ids: Array[String] = []
	for kind: Variant in _entries.keys():
		section_ids.append(str(kind))
	_check_ids(section_ids, SECTIONS, "las secciones del catálogo son las esperadas")
	_check(L10nScript.content_catalog_valid(), "content_catalog_valid() acepta el catálogo")
	_check(int(L10nScript.content_entry_count()) == SECTIONS.size(), "content_entry_count() ve las %d secciones" % SECTIONS.size())
	var problems: Array[String] = []
	_collect_text_problems(_entries, "entries", problems)
	_check(problems.is_empty(), "el catálogo no tiene textos vacíos ni acentos españoles")
	for problem: String in problems.slice(0, 10):
		print("  · " + problem)


func _collect_text_problems(value: Variant, path: String, problems: Array[String]) -> void:
	if value is String:
		var text: String = value
		if text.strip_edges().is_empty():
			problems.append("vacío: " + path)
			return
		var lower: String = text.to_lower()
		for accent: String in ["á", "é", "í", "ó", "ú", "ñ", "¿", "¡"]:
			if lower.contains(accent):
				problems.append("acento español: " + path)
				return
	elif value is Dictionary:
		var dict: Dictionary = value
		for key: Variant in dict.keys():
			_collect_text_problems(dict[key], path + "." + str(key), problems)
	elif value is Array:
		var items: Array = value
		for index: int in items.size():
			_collect_text_problems(items[index], path + "[%d]" % index, problems)


func _test_spanish_fallback() -> void:
	_check(str(L10nScript.content("items16", "senda_weapon_archer", "name", "Arco de Senda")) == "Arco de Senda", "en español content() devuelve la fuente")
	_check(L10nScript.content_entry("items16", "senda_weapon_archer").is_empty(), "en español content_entry() está vacío")
	_check(str(L10nScript.content_field("units", "archer", "talents", "precision", "Disparo de ruptura")) == "Disparo de ruptura", "en español content_field() devuelve la fuente")


func _test_items16() -> void:
	var data: Dictionary = _read_json(ITEMS_PATH)
	_check(not data.is_empty(), "carga data/items16.json")
	var definitions: Array = data.get("definitions", [])
	var families: Array = data.get("families", [])
	var presets: Dictionary = data.get("legacy_presets", {})
	_check(definitions.size() == 12, "items16 declara 12 definiciones")
	_check(families.size() == 3, "items16 declara 3 familias")
	_check(presets.size() == 3, "items16 declara 3 presets heredados")
	var definition_ids: Array[String] = []
	for item: Variant in definitions:
		var definition: Dictionary = item
		var id: String = str(definition.get("id", ""))
		definition_ids.append(id)
		_check_field("items16", id, "name", str(definition.get("name", "")), "items16 %s: name" % id)
		_check_field("items16", id, "description", str(definition.get("description", "")), "items16 %s: description" % id)
	_check_ids(_section("items16"), definition_ids, "items16: ids de definiciones")
	var family_ids: Array[String] = []
	for item: Variant in families:
		var family: Dictionary = item
		var id: String = str(family.get("id", ""))
		family_ids.append(id)
		_check_field("items16_families", id, "name", str(family.get("name", "")), "items16 familia %s: name" % id)
		var threshold_ids: Array[String] = []
		for item_threshold: Variant in family.get("thresholds", []):
			var threshold: Dictionary = item_threshold
			var pieces: String = str(int(threshold.get("pieces", 0)))
			threshold_ids.append(pieces)
			_check_nested("items16_families", id, "labels", pieces, str(threshold.get("label", "")), "items16 familia %s: label %s piezas" % [id, pieces])
			_check_nested("items16_families", id, "descriptions", pieces, str(threshold.get("description", "")), "items16 familia %s: description %s piezas" % [id, pieces])
		var family_entry: Dictionary = L10nScript.content_entry("items16_families", id)
		_check_ids(family_entry.get("labels", {}), threshold_ids, "items16 familia %s: umbrales de labels" % id)
		_check_ids(family_entry.get("descriptions", {}), threshold_ids, "items16 familia %s: umbrales de descriptions" % id)
	_check_ids(_section("items16_families"), family_ids, "items16: ids de familias")
	var preset_ids: Array[String] = []
	for key: Variant in presets.keys():
		var preset: Dictionary = presets[key]
		preset_ids.append(str(key))
		_check_field("items16_legacy_presets", str(key), "name", str(preset.get("name", "")), "items16 preset %s: name" % str(key))
	_check_ids(_section("items16_legacy_presets"), preset_ids, "items16: ids de presets")


func _test_gems() -> void:
	var data: Dictionary = _read_json(GEMS_PATH)
	_check(not data.is_empty(), "carga data/gems.json")
	var definitions: Array = data.get("definitions", [])
	var families: Array = data.get("families", [])
	_check(definitions.size() == 3, "gems declara 3 definiciones")
	_check(families.size() == 3, "gems declara 3 familias")
	var definition_ids: Array[String] = []
	for item: Variant in definitions:
		var definition: Dictionary = item
		var id: String = str(definition.get("id", ""))
		definition_ids.append(id)
		_check_field("gems", id, "name", str(definition.get("name", "")), "gems %s: name" % id)
		_check_field("gems", id, "description", str(definition.get("description", "")), "gems %s: description" % id)
	_check_ids(_section("gems"), definition_ids, "gems: ids de definiciones")
	var family_ids: Array[String] = []
	for item: Variant in families:
		var family: Dictionary = item
		var id: String = str(family.get("id", ""))
		family_ids.append(id)
		_check_field("gems_families", id, "name", str(family.get("name", "")), "gems familia %s: name" % id)
	_check_ids(_section("gems_families"), family_ids, "gems: ids de familias")


func _test_units() -> void:
	var data: Dictionary = _read_json(UNITS_PATH)
	_check(not data.is_empty(), "carga data/units.json")
	var hero_ids: Array[String] = []
	for hero: String in HEROES:
		var unit_value: Variant = data.get(hero, null)
		_check(unit_value is Dictionary, "units declara al héroe %s" % hero)
		if not unit_value is Dictionary:
			continue
		hero_ids.append(hero)
		var unit: Dictionary = unit_value
		_check_field("units", hero, "name", str(unit.get("name", "")), "units %s: name" % hero)
		_check_field("units", hero, "tag", str(unit.get("tag", "")), "units %s: tag" % hero)
		_check_field("units", hero, "description", str(unit.get("description", "")), "units %s: description" % hero)
		_check_field("units", hero, "ability_name", str(unit.get("ability_name", "")), "units %s: ability_name" % hero)
		_check_field("units", hero, "ability_description", str(unit.get("ability_description", "")), "units %s: ability_description" % hero)
		var skill_ids: Array[String] = []
		for item: Variant in unit.get("skills", []):
			var skill: Dictionary = item
			var ability_id: String = str(skill.get("ability_id", ""))
			skill_ids.append(ability_id)
			_check_nested("units", hero, "skills", ability_id, str(skill.get("name", "")), "units %s: habilidad %s name" % [hero, ability_id])
			_check_nested("units", hero, "skill_descriptions", ability_id, str(skill.get("description", "")), "units %s: habilidad %s description" % [hero, ability_id])
		var unit_entry: Dictionary = L10nScript.content_entry("units", hero)
		_check_ids(unit_entry.get("skills", {}), skill_ids, "units %s: ids de habilidades" % hero)
		_check_ids(unit_entry.get("skill_descriptions", {}), skill_ids, "units %s: ids de descripciones de habilidades" % hero)
		var talent_ids: Array = TALENT_IDS.get(hero, [])
		var talents: Array = unit.get("talents", [])
		_check(talents.size() == talent_ids.size(), "units %s: cantidad de talentos" % hero)
		for index: int in mini(talents.size(), talent_ids.size()):
			var talent: Dictionary = talents[index]
			var talent_id: String = str(talent_ids[index])
			_check_nested("units", hero, "talents", talent_id, str(talent.get("name", "")), "units %s: talento %s name" % [hero, talent_id])
			_check_nested("units", hero, "talent_descriptions", talent_id, str(talent.get("description", "")), "units %s: talento %s description" % [hero, talent_id])
		_check_ids(unit_entry.get("talents", {}), talent_ids, "units %s: ids de talentos" % hero)
		_check_ids(unit_entry.get("talent_descriptions", {}), talent_ids, "units %s: ids de descripciones de talentos" % hero)
	_check_ids(_section("units"), hero_ids, "units: ids de héroes")
	var addons_value: Variant = data.get("addons", null)
	_check(addons_value is Dictionary, "units declara brotes (addons)")
	if addons_value is Dictionary:
		var addons: Dictionary = addons_value
		_check(addons.size() == 3, "units declara 3 brotes")
		var addon_ids: Array[String] = []
		for key: Variant in addons.keys():
			var addon: Dictionary = addons[key]
			addon_ids.append(str(key))
			_check_field("units_addons", str(key), "name", str(addon.get("name", "")), "units brote %s: name" % str(key))
			_check_field("units_addons", str(key), "description", str(addon.get("description", "")), "units brote %s: description" % str(key))
		_check_ids(_section("units_addons"), addon_ids, "units: ids de brotes")


func _test_enemies() -> void:
	var data: Dictionary = _read_json(ENEMIES_PATH)
	_check(not data.is_empty(), "carga data/enemies.json")
	_check(data.size() == 7, "enemies declara 7 enemigos")
	var enemy_ids: Array[String] = []
	for key: Variant in data.keys():
		var enemy_id: String = str(key)
		var enemy: Dictionary = data[key]
		enemy_ids.append(enemy_id)
		_check_field("enemies", enemy_id, "name", str(enemy.get("name", "")), "enemies %s: name" % enemy_id)
		_check_field("enemies", enemy_id, "role", str(enemy.get("role", "")), "enemies %s: role" % enemy_id)
		var attack_ids: Array[String] = []
		for item: Variant in enemy.get("attacks", []):
			var attack: Dictionary = item
			var attack_id: String = str(attack.get("id", ""))
			attack_ids.append(attack_id)
			_check_nested("enemies", enemy_id, "attacks", attack_id, str(attack.get("name", "")), "enemies %s: ataque %s name" % [enemy_id, attack_id])
		if not attack_ids.is_empty():
			var enemy_entry: Dictionary = L10nScript.content_entry("enemies", enemy_id)
			_check_ids(enemy_entry.get("attacks", {}), attack_ids, "enemies %s: ids de ataques" % enemy_id)
	_check_ids(_section("enemies"), enemy_ids, "enemies: ids de enemigos")


func _test_run_upgrades() -> void:
	var data: Dictionary = _read_json(UPGRADES_PATH)
	_check(not data.is_empty(), "carga data/run_upgrades.json")
	var all_ids: Array[String] = []
	for group: String in ["upgrades", "evolutions", "fallbacks"]:
		var rows: Array = data.get(group, [])
		_check(not rows.is_empty(), "run_upgrades declara %s" % group)
		for item: Variant in rows:
			var row: Dictionary = item
			var id: String = str(row.get("id", ""))
			all_ids.append(id)
			_check_field("run_upgrades", id, "name", str(row.get("name", "")), "run_upgrades %s: name" % id)
			_check_field("run_upgrades", id, "effect_text", str(row.get("effect_text", "")), "run_upgrades %s: effect_text" % id)
	_check(all_ids.size() == 18, "run_upgrades declara 18 mejoras en total")
	_check_ids(_section("run_upgrades"), all_ids, "run_upgrades: ids de mejoras")


func _test_tree_progress() -> void:
	var data: Dictionary = _read_json(TREE_PATH)
	_check(not data.is_empty(), "carga data/tree_progress16.json")
	var branches: Array = data.get("branches", [])
	_check(branches.size() == 3, "tree_progress16 declara 3 ramas")
	var branch_ids: Array[String] = []
	for item: Variant in branches:
		var branch: Dictionary = item
		var id: String = str(branch.get("id", ""))
		branch_ids.append(id)
		_check_field("tree_progress16", id, "name", str(branch.get("name", "")), "tree_progress16 %s: name" % id)
		_check_field("tree_progress16", id, "description", str(branch.get("description", "")), "tree_progress16 %s: description" % id)
	_check_ids(_section("tree_progress16"), branch_ids, "tree_progress16: ids de ramas")


func _test_equipment() -> void:
	var data: Dictionary = _read_json(EQUIPMENT_PATH)
	_check(not data.is_empty(), "carga data/equipment.json")
	_check(data.size() == 3, "equipment declara 3 equipos")
	var equipment_ids: Array[String] = []
	for key: Variant in data.keys():
		var preset: Dictionary = data[key]
		equipment_ids.append(str(key))
		_check_field("equipment", str(key), "name", str(preset.get("name", "")), "equipment %s: name" % str(key))
		_check_field("equipment", str(key), "description", str(preset.get("description", "")), "equipment %s: description" % str(key))
	_check_ids(_section("equipment"), equipment_ids, "equipment: ids de equipos")


func _test_forge_reforge() -> void:
	var data: Dictionary = _read_json(FORGE_PATH)
	_check(not data.is_empty(), "carga data/forge_recipes.json")
	var reforge_value: Variant = data.get("reforge", null)
	_check(reforge_value is Dictionary, "forge_recipes declara reforge")
	if not reforge_value is Dictionary:
		return
	var options: Array = (reforge_value as Dictionary).get("options", [])
	_check(options.size() == 3, "forge_recipes declara 3 opciones de re-forja")
	var option_ids: Array[String] = []
	for item: Variant in options:
		var option: Dictionary = item
		var id: String = str(option.get("id", ""))
		option_ids.append(id)
		_check_field("forge_reforge", id, "label", str(option.get("label", "")), "forge_reforge %s: label" % id)
		_check_field("forge_reforge", id, "description", str(option.get("description", "")), "forge_reforge %s: description" % id)
	_check_ids(_section("forge_reforge"), option_ids, "forge_reforge: ids de opciones")


func _test_waves() -> void:
	var data: Dictionary = _read_json(WAVES_PATH)
	_check(not data.is_empty(), "carga data/waves.json")
	var waves: Array = data.get("waves", [])
	_check(waves.size() == 3, "waves declara 3 oleadas")
	var wave_ids: Array[String] = []
	for item: Variant in waves:
		var wave: Dictionary = item
		var id: String = str(wave.get("id", ""))
		wave_ids.append(id)
		_check_field("waves", id, "name", str(wave.get("name", "")), "waves %s: name" % id)
	_check_ids(_section("waves"), wave_ids, "waves: ids de oleadas")


func _test_chapters() -> void:
	var data: Dictionary = _read_json(CHAPTERS_PATH)
	_check(not data.is_empty(), "carga data/balance/chapters.json")
	var chapters: Array = data.get("chapters", [])
	_check(chapters.size() == 3, "chapters declara 3 capítulos")
	var chapter_ids: Array[String] = []
	for item: Variant in chapters:
		var chapter: Dictionary = item
		var id: String = str(int(chapter.get("chapter", 0)))
		chapter_ids.append(id)
		_check_field("chapters", id, "name", str(chapter.get("name", "")), "chapters %s: name" % id)
	_check_ids(_section("chapters"), chapter_ids, "chapters: ids de capítulos")
