extends SceneTree
## Iteración 24 · W1: lint de i18n ES/EN (catálogo de UI, textos estáticos y contenido).
##
## El español es la fuente. Todo Control con auto-traducción se dibuja en inglés si
## su texto crudo existe como clave en data/locale/ui_en.json; los textos dinámicos
## pasan por L10n.t() y el contenido de datos por L10n.content()/content_field().
##
## Este lint es estático: lee los scripts de UI como texto y comprueba que ningún
## literal visible quede sin entrada EN. No instancia la escena Main (no necesita
## perfil aislado); el resto de la cobertura runtime vive en las suites de la
## iteración 23. Las exclusiones y la política están documentadas en
## docs/ITERACION_24_I18N.md.
##
## Reporte accionable: variable de entorno MOMOI_I18N_LINT_REPORT con una ruta de
## archivo (por defecto user://i18n_lint_report.json). Si hay faltantes, el test
## termina con código 1 y el reporte lista archivo:línea de cada uno.

const L10nScript = preload("res://scripts/l10n.gd")

const UI_CATALOG_PATH: String = "res://data/locale/ui_en.json"
const CONTENT_CATALOG_PATH: String = "res://data/locale/content_en.json"
const REPORT_ENV: String = "MOMOI_I18N_LINT_REPORT"
const DEFAULT_REPORT_PATH: String = "user://i18n_lint_report.json"

const SCANNED_SCRIPTS: Array[String] = [
	"res://scripts/main.gd",
	"res://scripts/refuge_ui.gd",
	"res://scripts/run_hud.gd",
	"res://scripts/battle_view.gd",
	"res://scripts/upgrade_choice_panel.gd",
	"res://scripts/combat_onboarding.gd",
]

## Constructores/funciones cuyo primer argumento de texto se pinta tal cual.
const TEXT_BUILDERS: Array[String] = [
	"_label",
	"_paragraph",
	"_button",
	"_action_button",
	"_compact_button",
	"_round_button",
	"set_notice",
	"show_banner",
	"show_hub",
	"_refresh_hub",
	"_intent_caption",
]

## Textos sin letras que son visibles y correctos en ambos idiomas.
const NEUTRAL_ALLOWLIST: Array[String] = ["F", "R", "SOS", "II", ">", "?", "<", "E", "S", "N", "O", "W", "+", "✓"]

## Traducciones intencionalmente idénticas al español (préstamos, siglas, formatos).
const IDENTICAL_ALLOWLIST: Array[String] = [
	" · %ds",
	"%s %d/6%s",
	"%s · %s",
	"%s · +%d » +%d",
	"%s · R%d · %s%s\n%s",
	"3 × R%d » %s R%d",
	"Compatible",
	"Final",
	"Final · ×%d",
	"Guardian",
	"II",
	"Items",
	"Kit %d",
	"MUNDO MOMOI",
	"Mundo Momoi",
	"R%d",
	"Ritual",
]

const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const TALENT_IDS: Dictionary = {
	"archer": ["precision", "volley"],
	"mage": ["roots", "burst"],
	"sentinel": ["shield", "repair"],
}
const CONTENT_SECTIONS: Array[String] = [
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

var checks: int = 0
var failures: int = 0

var _messages: Dictionary = {}
var _report: Dictionary = {}

var _builder_re: RegEx
var _draw_re: RegEx
var _assign_re: RegEx
var _var_string_re: RegEx
var _t_re: RegEx
var _identifier_re: RegEx
var _camel_re: RegEx
var _nontext_word_re: RegEx
var _extension_re: RegEx
var _specs_re: RegEx
var _draw_call_re: RegEx
var _text_key_re: RegEx
var _t_call_re: RegEx
var _comparison_re: RegEx

var _visible_scanned: int = 0
var _visible_candidates: int = 0
var _visible_missing: Dictionary = {}
var _drawn_windows: int = 0
var _drawn_missing: Array[String] = []
var _t_scanned: int = 0
var _t_missing: Array[String] = []
var _t_identical: Array[String] = []
var _content_checked: int = 0
var _content_missing: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_compile_patterns()
	L10nScript.load_catalogs(true)
	_test_ui_catalog_shape()
	_test_t_literals()
	_test_visible_literals()
	_test_drawn_text_translated()
	_test_content_coverage()
	# Dejar el servidor en español para no contaminar el resto de la corrida.
	L10nScript.install("es")
	_write_report()
	print("RESULT | %s | %d iteration 24 i18n lint checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _compile_patterns() -> void:
	_builder_re = _compile("\\b(?:" + "|".join(PackedStringArray(TEXT_BUILDERS)) + ")\\(\\s*\"")
	_draw_re = _compile("\\bdraw_string\\([^\"\\n)]*\"")
	_assign_re = _compile("\\.(?:text|tooltip_text)\\s*=")
	_var_string_re = _compile("\\bvar\\s+\\w+\\s*:\\s*String\\s*=")
	_t_re = _compile("\\bt\\(\\s*\"")
	_identifier_re = _compile("^[a-z0-9_:./\\-]+$")
	_camel_re = _compile("[a-z][A-Z]")
	_nontext_word_re = _compile("\\b(?:func|var|match|void|shader_type|canvas_item)\\b")
	_extension_re = _compile("\\.[a-z]{2,4}$")
	# Sin el flag de espacio: un «%» literal seguido de una palabra («20% daño») no
	# debe confundirse con un especificador de formato.
	_specs_re = _compile("%[-+0#]*[0-9]*(?:\\.[0-9]+)?[sdifxXc%]")
	_draw_call_re = _compile("\\bdraw_string\\(")
	_text_key_re = _compile("\"text\"\\s*:")
	_t_call_re = _compile("L10nScript\\.(?:t|content|content_field)\\([^)]*\\)")
	_comparison_re = _compile("(?:==|!=)\\s*\"[^\"]*\"")


func _compile(pattern: String) -> RegEx:
	var regex := RegEx.new()
	var error: int = regex.compile(pattern)
	if error != OK:
		push_error("lint i18n: patrón inválido: " + pattern)
	return regex


# ---------------------------------------------------------------------------
# A. Catálogo de UI: forma, salud y paridad de formato.
# ---------------------------------------------------------------------------

func _test_ui_catalog_shape() -> void:
	var catalog: Dictionary = _read_json(UI_CATALOG_PATH)
	var messages_value: Variant = catalog.get("messages", {})
	if messages_value is Dictionary:
		_messages = messages_value
	_report["ui"] = {
		"catalog": UI_CATALOG_PATH,
		"messages": _messages.size(),
	}
	_check(not catalog.is_empty(), "ui_en.json existe y es JSON válido")
	_check(str(catalog.get("locale", "")) == "en", "el catálogo de UI declara locale en")
	_check(int(catalog.get("schema_version", 0)) == 1, "el catálogo de UI declara schema_version 1")
	_check(str(catalog.get("source_locale", "")) == "es", "el catálogo de UI declara source_locale es")
	_check(not _messages.is_empty(), "el catálogo de UI tiene mensajes")
	_check(bool(L10nScript.ui_catalog_valid()), "L10n considera válido el catálogo de UI")
	_check(int(L10nScript.ui_message_count()) == _messages.size(), "L10n cuenta los mismos mensajes que el JSON")
	_check(_messages.size() >= 600, "el catálogo de UI cubre al menos 600 mensajes (%d)" % _messages.size())

	var empty_entries: Array[String] = []
	var spanish_values: Array[String] = []
	var format_mismatches: Array[String] = []
	var identical_unexpected: Array[String] = []
	for key_value: Variant in _messages.keys():
		var source: String = str(key_value)
		var target: String = str(_messages[key_value])
		if source.strip_edges().is_empty() or target.strip_edges().is_empty():
			empty_entries.append(source)
		if _has_spanish_diacritic(target):
			spanish_values.append(source)
		if _specs(source) != _specs(target):
			format_mismatches.append(source)
		if source == target and not (source in IDENTICAL_ALLOWLIST):
			identical_unexpected.append(source)
	empty_entries.sort()
	spanish_values.sort()
	format_mismatches.sort()
	identical_unexpected.sort()
	_report["ui"]["empty_entries"] = empty_entries
	_report["ui"]["spanish_diacritics"] = spanish_values
	_report["ui"]["format_mismatches"] = format_mismatches
	_report["ui"]["identical_unexpected"] = identical_unexpected
	_check(empty_entries.is_empty(), "no hay claves ni valores vacíos en el catálogo de UI")
	_check(spanish_values.is_empty(), "ningún valor EN conserva diacríticos españoles")
	_check(format_mismatches.is_empty(), "los especificadores de formato coinciden entre fuente y traducción")
	_check(identical_unexpected.is_empty(), "las traducciones idénticas están en la allowlist documentada")


# ---------------------------------------------------------------------------
# B. Literales dinámicos: todo L10n.t("...") debe estar catalogado.
# ---------------------------------------------------------------------------

func _test_t_literals() -> void:
	for path: String in SCANNED_SCRIPTS:
		var source: String = _strip_comments(_read_text(path))
		if source.is_empty():
			continue
		for match_value: RegExMatch in _t_re.search_all(source):
			var literal: Dictionary = _read_literal(source, match_value.get_end() - 1)
			if literal.is_empty():
				continue
			var text: String = str(literal.get("text", ""))
			_t_scanned += 1
			if not _messages.has(text):
				_t_missing.append("%s:%d %s" % [_short_path(path), _line_of(source, match_value.get_start()), text])
			elif str(_messages[text]) == text and not (text in IDENTICAL_ALLOWLIST):
				_t_identical.append(text)
	_t_missing.sort()
	_t_identical.sort()
	_report["t_literals"] = {
		"scanned": _t_scanned,
		"missing": _t_missing,
		"identical_unexpected": _t_identical,
	}
	print("INFO | L10n.t(): %d literales revisados en %d scripts" % [_t_scanned, SCANNED_SCRIPTS.size()])
	_check(_t_scanned > 100, "el escáner encontró literales de L10n.t() en los scripts de UI (%d)" % _t_scanned)
	_check(_t_missing.is_empty(), "todo literal de L10n.t() tiene entrada EN")
	_check(_t_identical.is_empty(), "ningún literal de L10n.t() traduce a sí mismo fuera de la allowlist")


# ---------------------------------------------------------------------------
# C. Textos estáticos visibles: constructores, .text/.tooltip_text y var String.
# ---------------------------------------------------------------------------

func _test_visible_literals() -> void:
	for path: String in SCANNED_SCRIPTS:
		var source: String = _strip_comments(_read_text(path))
		if source.is_empty():
			continue
		_scan_builders(path, source)
		_scan_assignments(path, source)
	var missing: Array[Dictionary] = []
	var missing_keys: Array = _visible_missing.keys()
	missing_keys.sort()
	for text_value: Variant in missing_keys:
		var locations: Array = _visible_missing[text_value]
		missing.append({"text": str(text_value), "locations": locations})
	_report["visible_literals"] = {
		"scanned": _visible_scanned,
		"candidates": _visible_candidates,
		"missing": missing,
	}
	print("INFO | textos visibles: %d literales revisados, %d candidatos a traducir" % [_visible_scanned, _visible_candidates])
	_check(_visible_scanned > 500, "el escáner revisó los literales de los constructores de texto (%d)" % _visible_scanned)
	_check(_visible_candidates > 0, "el escáner reconoció textos visibles que requieren traducción (%d)" % _visible_candidates)
	_check(missing.is_empty(), "todo texto estático visible tiene entrada EN (%d candidatos)" % _visible_candidates)


# ---------------------------------------------------------------------------
# D. Texto dibujado a mano: draw_string y etiquetas {"text": ...} no pasan por
# la auto-traducción de Controls; toda cadena visible debe ir por L10n.t().
# ---------------------------------------------------------------------------

func _test_drawn_text_translated() -> void:
	for path: String in SCANNED_SCRIPTS:
		var source: String = _strip_comments(_read_text(path))
		if source.is_empty():
			continue
		var lines: PackedStringArray = source.split("\n")
		for index: int in range(lines.size()):
			var line: String = lines[index]
			for match_value: RegExMatch in _draw_call_re.search_all(line):
				_check_drawn_window(path, index + 1, line.substr(match_value.get_end()))
			for match_value: RegExMatch in _text_key_re.search_all(line):
				var window: String = line.substr(match_value.get_end())
				var color_at: int = window.find(", \"color\"")
				if color_at >= 0:
					window = window.substr(0, color_at)
				_check_drawn_window(path, index + 1, window)
	_report["drawn_literals"] = {"windows": _drawn_windows, "missing": _drawn_missing}
	print("INFO | texto dibujado: %d ventanas revisadas" % _drawn_windows)
	_check(_drawn_windows > 15, "el escáner revisó draw_string() y etiquetas text (%d)" % _drawn_windows)
	_check(_drawn_missing.is_empty(), "todo texto dibujado pasa por L10n.t()")


func _check_drawn_window(path: String, line_number: int, raw_window: String) -> void:
	_drawn_windows += 1
	var window: String = _t_call_re.sub(raw_window, "", true)
	window = _comparison_re.sub(window, "", true)
	for literal: Dictionary in _extract_literals(window, 0):
		var text: String = str(literal.get("text", ""))
		if _is_visible_text(text):
			_drawn_missing.append("%s:%d %s" % [_short_path(path), line_number, text])


func _scan_builders(path: String, source: String) -> void:
	for match_value: RegExMatch in _builder_re.search_all(source):
		var literal: Dictionary = _read_literal(source, match_value.get_end() - 1)
		if literal.is_empty():
			continue
		_register_literal(path, source, literal)
	for match_value: RegExMatch in _draw_re.search_all(source):
		var literal: Dictionary = _read_literal(source, match_value.get_end() - 1)
		if literal.is_empty():
			continue
		_register_literal(path, source, literal)


func _scan_assignments(path: String, source: String) -> void:
	for match_value: RegExMatch in _assign_re.search_all(source):
		_register_fragment(path, source, match_value.get_end())
	for match_value: RegExMatch in _var_string_re.search_all(source):
		_register_fragment(path, source, match_value.get_end())


func _register_fragment(path: String, source: String, start: int) -> void:
	var line_end: int = source.find("\n", start)
	if line_end < 0:
		line_end = source.length()
	var fragment: String = source.substr(start, line_end - start)
	for literal: Dictionary in _extract_literals(fragment, start):
		_register_literal(path, source, literal)


func _register_literal(path: String, source: String, literal: Dictionary) -> void:
	_visible_scanned += 1
	var text: String = str(literal.get("text", ""))
	if text.is_empty():
		return
	var end: int = int(literal.get("end", 0))
	if _followed_by_concat(source, end):
		return
	if not _is_visible_text(text):
		return
	_visible_candidates += 1
	if _messages.has(text):
		return
	var location: String = "%s:%d" % [_short_path(path), _line_of(source, int(literal.get("pos", 0)))]
	if not _visible_missing.has(text):
		_visible_missing[text] = []
	_visible_missing[text].append(location)


## Una comilla seguida de '+' es un fragmento concatenado: no es una clave estable.
func _followed_by_concat(source: String, end: int) -> bool:
	var index: int = end
	while index < source.length() and index < end + 8:
		var character: String = source[index]
		if character == " " or character == "\t" or character == "\r" or character == "\n":
			index += 1
			continue
		return character == "+"
	return false


## Clasifica un literal como texto de jugador visible que debe estar catalogado.
func _is_visible_text(text: String) -> bool:
	if _is_neutral(text):
		return false
	if _nontext_word_re.search(text) != null:
		return false
	for token: String in ["{", "}", ";", "res://", "::", "(", ")"]:
		if text.contains(token):
			return false
	if not text.contains(" ") and _extension_re.search(text) != null:
		return false
	if not text.contains(" ") and text.contains(":"):
		return false
	if _identifier_re.search(text) != null:
		return false
	if not text.contains(" ") and _camel_re.search(text) != null:
		return false
	return true


## Textos sin letras, identificadores, nombres de nodo y unidades/teclas.
func _is_neutral(text: String) -> bool:
	if text in NEUTRAL_ALLOWLIST:
		return true
	var stripped: String = _strip_specs(text)
	if not _has_letters(stripped):
		return true
	if _identifier_re.search(stripped) != null:
		return true
	var letters: String = ""
	for index: int in range(stripped.length()):
		if _is_letter(stripped.unicode_at(index)):
			letters += stripped[index]
	if letters.length() <= 2:
		var only_units: bool = true
		for index: int in range(letters.length()):
			if not "smhxRFESWQNO".contains(letters[index]):
				only_units = false
		if only_units:
			return true
	return false


func _strip_specs(text: String) -> String:
	return _specs_re.sub(text, "", true)


func _specs(text: String) -> Array[String]:
	var found: Array[String] = []
	for match_value: RegExMatch in _specs_re.search_all(text):
		found.append(match_value.get_string())
	found.sort()
	return found


func _has_letters(text: String) -> bool:
	for index: int in range(text.length()):
		if _is_letter(text.unicode_at(index)):
			return true
	return false


## Letras latinas (incluye acentos y ñ); excluye × y ÷, que son símbolos.
func _is_letter(code: int) -> bool:
	if code >= 65 and code <= 90:
		return true
	if code >= 97 and code <= 122:
		return true
	if code >= 0xC0 and code <= 0x17F and code != 0xD7 and code != 0xF7:
		return true
	return false


func _has_spanish_diacritic(text: String) -> bool:
	const SPANISH_DIACRITICS: Array[int] = [0xA1, 0xBF, 0xC1, 0xC9, 0xCD, 0xD1, 0xD3, 0xDA, 0xDC, 0xE1, 0xE9, 0xED, 0xF1, 0xF3, 0xFA, 0xFC]
	for index: int in range(text.length()):
		if text.unicode_at(index) in SPANISH_DIACRITICS:
			return true
	return false


# ---------------------------------------------------------------------------
# E. Contenido: todo campo cubierto por content_en.json sigue cubierto.
# ---------------------------------------------------------------------------

func _test_content_coverage() -> void:
	var catalog: Dictionary = _read_json(CONTENT_CATALOG_PATH)
	_check(not catalog.is_empty(), "content_en.json existe y es JSON válido")
	_check(str(catalog.get("locale", "")) == "en", "el catálogo de contenido declara locale en")
	_check(int(catalog.get("schema_version", 0)) == 1, "el catálogo de contenido declara schema_version 1")
	_check(str(catalog.get("source_locale", "")) == "es", "el catálogo de contenido declara source_locale es")
	_check(bool(L10nScript.content_catalog_valid()), "L10n considera válido el catálogo de contenido")
	_check(int(L10nScript.content_entry_count()) == CONTENT_SECTIONS.size(), "el catálogo de contenido conserva sus %d secciones" % CONTENT_SECTIONS.size())
	var entries_value: Variant = catalog.get("entries", {})
	var entries: Dictionary = entries_value if entries_value is Dictionary else {}
	var absent: Array[String] = []
	for section: String in CONTENT_SECTIONS:
		if not entries.has(section):
			absent.append(section)
	_check(absent.is_empty(), "las secciones esperadas del catálogo de contenido están presentes")

	L10nScript.install("en")
	_check(str(L10nScript.content("items16", "__pieza_inexistente__", "name", "Fuente")) == "Fuente", "content() cae a la fuente para ids desconocidos")
	_check(L10nScript.content_entry("items16", "__pieza_inexistente__").is_empty(), "content_entry devuelve {} para ids desconocidos")

	_content_items16()
	_content_gems()
	_content_units()
	_content_enemies()
	_content_run_upgrades()
	_content_tree_progress()
	_content_equipment()
	_content_forge_reforge()
	_content_waves()
	_content_chapters()

	_content_missing.sort()
	_report["content"] = {
		"fields_checked": _content_checked,
		"missing": _content_missing,
	}
	_check(_content_checked > 100, "el lint revisó los campos de contenido (%d)" % _content_checked)
	_check(_content_missing.is_empty(), "todo campo de contenido cubierto sigue traducido (%d campos)" % _content_checked)

	L10nScript.install("es")
	_check(str(L10nScript.content("units", "archer", "name", "Vigía")) == "Vigía", "en español el contenido cae a la fuente")
	_check(str(L10nScript.content_field("units", "archer", "skills", "ability:archer:volley", "Disparo")) == "Disparo", "en español el contenido anidado cae a la fuente")


func _content_items16() -> void:
	var start: int = _content_missing.size()
	var items: Dictionary = _read_json(ITEMS_PATH)
	for definition_value: Variant in items.get("definitions", []):
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		var id: String = str(definition.get("id", ""))
		_expect_content("items16", id, "name", str(definition.get("name", "")))
		_expect_content("items16", id, "description", str(definition.get("description", "")))
	for family_value: Variant in items.get("families", []):
		if not family_value is Dictionary:
			continue
		var family: Dictionary = family_value
		var id: String = str(family.get("id", ""))
		_expect_content("items16_families", id, "name", str(family.get("name", "")))
		for threshold_value: Variant in family.get("thresholds", []):
			if not threshold_value is Dictionary:
				continue
			var threshold: Dictionary = threshold_value
			var pieces: String = str(int(threshold.get("pieces", 0)))
			_expect_content_field("items16_families", id, "labels", pieces, str(threshold.get("label", "")))
			_expect_content_field("items16_families", id, "descriptions", pieces, str(threshold.get("description", "")))
	for preset_value: Variant in items.get("legacy_presets", []):
		if not preset_value is Dictionary:
			continue
		var preset: Dictionary = preset_value
		_expect_content("items16_legacy_presets", str(preset.get("id", "")), "name", str(preset.get("name", "")))
	_section_check("items16", start, "ítems: definiciones, familias y presets traducidos")


func _content_gems() -> void:
	var start: int = _content_missing.size()
	var gems: Dictionary = _read_json(GEMS_PATH)
	for definition_value: Variant in gems.get("definitions", []):
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		var id: String = str(definition.get("id", ""))
		_expect_content("gems", id, "name", str(definition.get("name", "")))
		_expect_content("gems", id, "description", str(definition.get("description", "")))
	for family_value: Variant in gems.get("families", []):
		if not family_value is Dictionary:
			continue
		var family: Dictionary = family_value
		_expect_content("gems_families", str(family.get("id", "")), "name", str(family.get("name", "")))
	_section_check("gems", start, "gemas: definiciones y familias traducidas")


func _content_units() -> void:
	var start: int = _content_missing.size()
	var units: Dictionary = _read_json(UNITS_PATH)
	for hero: String in HEROES:
		var hero_value: Variant = units.get(hero, null)
		if not hero_value is Dictionary:
			continue
		var unit: Dictionary = hero_value
		for field: String in ["name", "tag", "description", "ability_name", "ability_description"]:
			_expect_content("units", hero, field, str(unit.get(field, "")))
		for skill_value: Variant in unit.get("skills", []):
			if not skill_value is Dictionary:
				continue
			var skill: Dictionary = skill_value
			var ability_id: String = str(skill.get("ability_id", ""))
			_expect_content_field("units", hero, "skills", ability_id, str(skill.get("name", "")))
			_expect_content_field("units", hero, "skill_descriptions", ability_id, str(skill.get("description", "")))
		var talent_ids: Array = TALENT_IDS.get(hero, [])
		for talent_value: Variant in unit.get("talents", []):
			if not talent_value is Dictionary:
				continue
			var talent: Dictionary = talent_value
			var talent_id: String = str(talent.get("id", ""))
			if talent_id.is_empty():
				# Los talentos no guardan id en los datos: el orden define su id.
				var index: int = _talent_index(unit, talent)
				talent_id = str(talent_ids[index]) if index >= 0 and index < talent_ids.size() else ""
			if talent_id.is_empty():
				continue
			_expect_content_field("units", hero, "talents", talent_id, str(talent.get("name", "")))
			_expect_content_field("units", hero, "talent_descriptions", talent_id, str(talent.get("description", "")))
	for addon_value: Variant in units.get("addons", []):
		if not addon_value is Dictionary:
			continue
		var addon: Dictionary = addon_value
		var id: String = str(addon.get("id", ""))
		_expect_content("units_addons", id, "name", str(addon.get("name", "")))
		_expect_content("units_addons", id, "description", str(addon.get("description", "")))
	_section_check("units", start, "héroes, poderes, talentos y añadidos traducidos")


func _talent_index(unit: Dictionary, talent: Dictionary) -> int:
	var talents: Array = unit.get("talents", [])
	for index: int in range(talents.size()):
		if talents[index] is Dictionary and str(talents[index].get("name", "")) == str(talent.get("name", "")):
			return index
	return -1


func _content_enemies() -> void:
	var start: int = _content_missing.size()
	var enemies: Dictionary = _read_json(ENEMIES_PATH)
	for enemy_value: Variant in enemies.get("enemies", []):
		if not enemy_value is Dictionary:
			continue
		var enemy: Dictionary = enemy_value
		var id: String = str(enemy.get("id", ""))
		_expect_content("enemies", id, "name", str(enemy.get("name", "")))
		_expect_content("enemies", id, "role", str(enemy.get("role", "")))
		for attack_value: Variant in enemy.get("attacks", []):
			if not attack_value is Dictionary:
				continue
			var attack: Dictionary = attack_value
			_expect_content_field("enemies", id, "attacks", str(attack.get("id", "")), str(attack.get("name", "")))
	_section_check("enemies", start, "enemigos y ataques de jefe traducidos")


func _content_run_upgrades() -> void:
	var start: int = _content_missing.size()
	var upgrades: Dictionary = _read_json(UPGRADES_PATH)
	for group: String in ["upgrades", "evolutions", "fallbacks"]:
		for entry_value: Variant in upgrades.get(group, []):
			if not entry_value is Dictionary:
				continue
			var entry: Dictionary = entry_value
			var id: String = str(entry.get("id", ""))
			_expect_content("run_upgrades", id, "name", str(entry.get("name", "")))
			_expect_content("run_upgrades", id, "effect_text", str(entry.get("effect_text", "")))
	_section_check("run_upgrades", start, "mejoras, evoluciones y respaldos de run traducidos")


func _content_tree_progress() -> void:
	var start: int = _content_missing.size()
	var tree: Dictionary = _read_json(TREE_PATH)
	for branch_value: Variant in tree.get("branches", []):
		if not branch_value is Dictionary:
			continue
		var branch: Dictionary = branch_value
		var id: String = str(branch.get("id", ""))
		_expect_content("tree_progress16", id, "name", str(branch.get("name", "")))
		_expect_content("tree_progress16", id, "description", str(branch.get("description", "")))
	_section_check("tree_progress16", start, "ramas del árbol traducidas")


func _content_equipment() -> void:
	var start: int = _content_missing.size()
	var equipment: Dictionary = _read_json(EQUIPMENT_PATH)
	for preset: String in ["balanced", "swift", "focus"]:
		var preset_value: Variant = equipment.get(preset, null)
		if not preset_value is Dictionary:
			continue
		var data: Dictionary = preset_value
		_expect_content("equipment", preset, "name", str(data.get("name", "")))
		_expect_content("equipment", preset, "description", str(data.get("description", "")))
	_section_check("equipment", start, "equipos preparados traducidos")


func _content_forge_reforge() -> void:
	var start: int = _content_missing.size()
	var forge: Dictionary = _read_json(FORGE_PATH)
	var reforge_value: Variant = forge.get("reforge", {})
	var reforge: Dictionary = reforge_value if reforge_value is Dictionary else {}
	for option_value: Variant in reforge.get("options", []):
		if not option_value is Dictionary:
			continue
		var option: Dictionary = option_value
		var id: String = str(option.get("id", ""))
		_expect_content("forge_reforge", id, "label", str(option.get("label", "")))
		_expect_content("forge_reforge", id, "description", str(option.get("description", "")))
	_section_check("forge_reforge", start, "opciones de re-forja traducidas")


func _content_waves() -> void:
	var start: int = _content_missing.size()
	var waves: Dictionary = _read_json(WAVES_PATH)
	for wave_value: Variant in waves.get("waves", []):
		if not wave_value is Dictionary:
			continue
		var wave: Dictionary = wave_value
		_expect_content("waves", str(wave.get("id", "")), "name", str(wave.get("name", "")))
	_section_check("waves", start, "oleadas traducidas")


func _content_chapters() -> void:
	var start: int = _content_missing.size()
	var balance: Dictionary = _read_json(CHAPTERS_PATH)
	var chapters: Array = balance.get("chapters", [])
	for index: int in range(chapters.size()):
		if not chapters[index] is Dictionary:
			continue
		var chapter: Dictionary = chapters[index]
		_expect_content("chapters", str(index + 1), "name", str(chapter.get("name", "")))
	_section_check("chapters", start, "capítulos de balance traducidos")


func _expect_content(kind: String, id: String, field: String, source: String) -> void:
	_content_checked += 1
	var translated: String = str(L10nScript.content(kind, id, field, source))
	if translated.is_empty() or translated == source:
		_content_missing.append("%s/%s.%s" % [kind, id, field])


func _expect_content_field(kind: String, id: String, field: String, nested_id: String, source: String) -> void:
	_content_checked += 1
	var translated: String = str(L10nScript.content_field(kind, id, field, nested_id, source))
	if translated.is_empty() or translated == source:
		_content_missing.append("%s/%s.%s.%s" % [kind, id, field, nested_id])


func _section_check(topic: String, start: int, label: String) -> void:
	var missing: Array = _content_missing.slice(start)
	_check(missing.is_empty(), label)
	if not missing.is_empty():
		for entry_value: Variant in missing:
			print("  FALTA | contenido %s" % str(entry_value))


# ---------------------------------------------------------------------------
# Reporte y utilidades.
# ---------------------------------------------------------------------------

func _write_report() -> void:
	var path: String = OS.get_environment(REPORT_ENV)
	if path.strip_edges().is_empty():
		path = DEFAULT_REPORT_PATH
	elif not path.contains("://") and not path.is_absolute_path():
		path = "res://" + path
	var directory: String = path.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	_report["generated_at"] = Time.get_datetime_string_from_system()
	_report["tool"] = "iteration_24_i18n_lint"
	_report["scanned_scripts"] = SCANNED_SCRIPTS
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	var written: bool = file != null
	_check(written, "el reporte accionable se escribe en disco")
	# El reporte incluye el resultado final, contándose a sí mismo.
	_report["checks"] = checks
	_report["failures"] = failures
	_report["status"] = "PASS" if failures == 0 else "FAIL"
	if written:
		file.store_string(JSON.stringify(_report, "  ") + "\n")
		file.close()
		print("REPORT | " + path)
	else:
		push_error("lint i18n: no se pudo escribir el reporte en " + path)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		push_error("lint i18n: falta el script " + path)
		return ""
	return FileAccess.get_file_as_string(path)


## Quita comentarios conservando saltos de línea y el contenido de los strings.
func _strip_comments(source: String) -> String:
	var output: String = ""
	var index: int = 0
	var in_string: bool = false
	var quote: String = ""
	while index < source.length():
		var character: String = source[index]
		if in_string:
			output += character
			if character == "\\" and index + 1 < source.length():
				output += source[index + 1]
				index += 2
				continue
			if character == quote:
				in_string = false
			index += 1
			continue
		if character == "\"" or character == "'":
			in_string = true
			quote = character
			output += character
			index += 1
			continue
		if character == "#":
			while index < source.length() and source[index] != "\n":
				index += 1
			continue
		output += character
		index += 1
	return output


## Lee un literal de string desde la comilla inicial; devuelve text/end.
func _read_literal(source: String, quote_pos: int) -> Dictionary:
	if quote_pos < 0 or quote_pos >= source.length() or source[quote_pos] != "\"":
		return {}
	var output: String = ""
	var index: int = quote_pos + 1
	while index < source.length():
		var character: String = source[index]
		if character == "\\":
			index += 1
			if index >= source.length():
				return {}
			var escaped: String = source[index]
			match escaped:
				"n":
					output += "\n"
				"t":
					output += "\t"
				"r":
					output += "\r"
				"\"":
					output += "\""
				"'":
					output += "'"
				"\\":
					output += "\\"
				"u":
					if index + 4 < source.length():
						output += String.chr(source.substr(index + 1, 4).hex_to_int())
						index += 4
					else:
						return {}
				_:
					output += escaped
			index += 1
			continue
		if character == "\"":
			return {"text": output, "end": index + 1}
		output += character
		index += 1
	return {}


func _extract_literals(fragment: String, base_pos: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var index: int = 0
	while index < fragment.length():
		if fragment[index] != "\"":
			index += 1
			continue
		var literal: Dictionary = _read_literal(fragment, index)
		if literal.is_empty():
			break
		found.append({
			"text": str(literal.get("text", "")),
			"pos": base_pos + index,
			"end": base_pos + int(literal.get("end", index + 1)),
		})
		index = int(literal.get("end", index + 1))
	return found


func _line_of(source: String, position: int) -> int:
	return source.substr(0, clampi(position, 0, source.length())).count("\n") + 1


func _short_path(path: String) -> String:
	return path.trim_prefix("res://")
