extends RefCounted
## Localizacion en tiempo de ejecucion para Mundo Momoi.
##
## El espanol es el idioma fuente: los textos literales del juego viven en el
## codigo y en los datos. El ingles se publica como dos catalogos:
##   * data/locale/ui_en.json      -> mensaje fuente (es) : traduccion (en)
##   * data/locale/content_en.json -> entradas de datos por tipo/id/campo
##
## Los textos estaticos de la UI se traducen solos: al instalar la traduccion
## "en", TranslationServer la aplica a cada Control con auto-traduccion (el
## proyecto deja el nodo raiz en auto-traduccion). Los textos dinamicos que se
## arman con formatos deben pasar por `L10n.t(fuente) % args`, y los textos que
## vienen de datos por `L10n.content(tipo, id, campo, valor_es)`.
##
## No es autoload: los tests corren con `--script` y los singletons de proyecto
## no se inicializan ahi. Se usa por preload:
##     const L10nScript = preload("res://scripts/l10n.gd")

const SUPPORTED_LANGUAGES: Array[String] = ["es", "en"]
const DEFAULT_LANGUAGE: String = "es"
const UI_CATALOG_PATH: String = "res://data/locale/ui_en.json"
const CONTENT_CATALOG_PATH: String = "res://data/locale/content_en.json"
const CATALOG_SCHEMA_VERSION: int = 1

static var _ui_messages: Dictionary = {}
static var _content_entries: Dictionary = {}
static var _catalogs_loaded: bool = false
static var _ui_catalog_valid: bool = false
static var _content_catalog_valid: bool = false
static var _translation: Translation = null
static var _translation_installed: bool = false
static var _active_language: String = "es"
static var _last_error: String = ""


static func default_language() -> String:
	return DEFAULT_LANGUAGE


static func supported_languages() -> Array[String]:
	return SUPPORTED_LANGUAGES.duplicate()


static func is_supported(language_code: String) -> bool:
	return language_code in SUPPORTED_LANGUAGES


static func normalize(language_code: String) -> String:
	var trimmed: String = str(language_code).strip_edges().to_lower()
	if trimmed.begins_with("en"):
		return "en"
	if trimmed.begins_with("es"):
		return "es"
	return DEFAULT_LANGUAGE


static func last_error() -> String:
	return _last_error


static func load_catalogs(force: bool = false) -> bool:
	if _catalogs_loaded and not force:
		return _ui_catalog_valid
	_catalogs_loaded = true
	_last_error = ""
	_ui_messages = {}
	_content_entries = {}
	_ui_catalog_valid = false
	_content_catalog_valid = false
	var ui_parsed: Variant = _read_json(UI_CATALOG_PATH)
	if ui_parsed is Dictionary:
		var messages: Variant = (ui_parsed as Dictionary).get("messages", null)
		if messages is Dictionary:
			_ui_messages = (messages as Dictionary).duplicate(true)
			_ui_catalog_valid = not _ui_messages.is_empty()
		else:
			_last_error = "El catalogo de UI no tiene 'messages'."
	else:
		_last_error = "No se pudo leer el catalogo de UI en %s." % UI_CATALOG_PATH
	var content_parsed: Variant = _read_json(CONTENT_CATALOG_PATH)
	if content_parsed is Dictionary:
		var entries: Variant = (content_parsed as Dictionary).get("entries", null)
		if entries is Dictionary:
			_content_entries = (entries as Dictionary).duplicate(true)
			_content_catalog_valid = true
		else:
			_last_error = (_last_error + " " if not _last_error.is_empty() else "") + "El catalogo de contenido no tiene 'entries'."
	return _ui_catalog_valid


static func ui_catalog_valid() -> bool:
	load_catalogs()
	return _ui_catalog_valid


static func content_catalog_valid() -> bool:
	load_catalogs()
	return _content_catalog_valid


static func ui_message_count() -> int:
	load_catalogs()
	return _ui_messages.size()


static func content_entry_count() -> int:
	load_catalogs()
	return _content_entries.size()


## Instala la traduccion del idioma pedido y fija el locale global.
## Devuelve el idioma que quedo activo.
static func install(language_code: String) -> String:
	var language: String = normalize(language_code)
	_active_language = language
	load_catalogs()
	if language == "en":
		if _translation == null:
			_translation = _build_translation(_ui_messages)
		if _translation != null and not _translation_installed:
			TranslationServer.add_translation(_translation)
			_translation_installed = true
		TranslationServer.set_locale("en")
	else:
		if _translation != null and _translation_installed:
			TranslationServer.remove_translation(_translation)
			_translation_installed = false
		TranslationServer.set_locale("es")
	return language


## Texto dinamico compuesto (formatos, concatenaciones): la fuente es el texto
## en espanol que debe existir en el catalogo de UI. Si no hay traduccion
## devuelve la fuente, igual que `tr()`.
static func t(source: String) -> String:
	if _active_language != "en":
		return source
	return TranslationServer.translate(source)


## Nombre propio de un idioma, siempre en su propio idioma (no se traduce).
static func language_name(language_code: String) -> String:
	match normalize(language_code):
		"en":
			return "English"
		_:
			return "Español"


## Idioma activo elegido por el juego (no depende del locale del sistema).
static func active_language() -> String:
	return _active_language


## Entrada de contenido en ingles (o {}). `kind` es la seccion del catalogo:
## items16, gems, units, enemies, run_upgrades, tree_progress16, upgrades...
static func content_entry(kind: String, id: String) -> Dictionary:
	load_catalogs()
	if _active_language != "en":
		return {}
	var section: Variant = _content_entries.get(kind, null)
	if not section is Dictionary:
		return {}
	var entry: Variant = (section as Dictionary).get(id, null)
	return (entry as Dictionary).duplicate(true) if entry is Dictionary else {}


## Campo traducido de una entrada de datos; cae con elegancia al valor fuente.
static func content(kind: String, id: String, field: String, source_value: String) -> String:
	var entry: Dictionary = content_entry(kind, id)
	if entry.is_empty():
		return source_value
	var translated: Variant = entry.get(field, null)
	return str(translated) if translated is String and not str(translated).is_empty() else source_value


## Campo traducido dentro de una entrada anidada (talento, habilidad, afijo...).
static func content_field(kind: String, id: String, field: String, nested_id: String, source_value: String) -> String:
	var entry: Dictionary = content_entry(kind, id)
	if entry.is_empty():
		return source_value
	var nested: Variant = entry.get(field, null)
	if not nested is Dictionary:
		return source_value
	var translated: Variant = (nested as Dictionary).get(nested_id, null)
	return str(translated) if translated is String and not str(translated).is_empty() else source_value


static func _build_translation(messages: Dictionary) -> Translation:
	if messages.is_empty():
		return null
	var translation: Translation = Translation.new()
	translation.locale = "en"
	for source: Variant in messages.keys():
		if not source is String or str(source).is_empty():
			continue
		var translated: Variant = messages[source]
		if translated is String:
			translation.add_message(str(source), str(translated))
	return translation


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var raw: String = FileAccess.get_file_as_string(path)
	if raw.strip_edges().is_empty():
		return null
	return JSON.parse_string(raw)
