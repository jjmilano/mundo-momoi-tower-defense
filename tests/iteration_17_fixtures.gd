extends SceneTree
## G00 del plan 17: genera un juego de perfiles de fixture reproducible y comprueba
## que cada uno se abre con el estado esperado. Escribe sólo en
## `evidence/iteracion-17/fixtures/` (archivos de prueba, sin datos personales).

const ProfileStore = preload("res://scripts/profile_store.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

const FIXTURE_DIR: String = "res://evidence/iteracion-17/fixtures"

var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _absolute(file_name: String) -> String:
	return ProjectSettings.globalize_path(FIXTURE_DIR.path_join(file_name))


func _write_json(file_name: String, value: Dictionary) -> bool:
	var path: String = _absolute(file_name)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(value, "\t"))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	return error == OK


func _read_json(file_name: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(_absolute(file_name), FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}


func _copy_fixture(source_name: String, target_name: String) -> bool:
	var source: FileAccess = FileAccess.open(_absolute(source_name), FileAccess.READ)
	if source == null:
		return false
	var text: String = source.get_as_text()
	source.close()
	var target: FileAccess = FileAccess.open(_absolute(target_name), FileAccess.WRITE)
	if target == null:
		return false
	target.store_string(text)
	target.flush()
	var error: Error = target.get_error()
	target.close()
	return error == OK


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE_DIR))
	var manifest: Dictionary = {}
	_test_initial(manifest)
	_test_duplicates(manifest)
	_test_advanced(manifest)
	_test_legacy(manifest)
	_test_future(manifest)
	var manifest_file: FileAccess = FileAccess.open(_absolute("manifest.json"), FileAccess.WRITE)
	if manifest_file != null:
		manifest_file.store_string(JSON.stringify({"generated_by": "tests/iteration_17_fixtures.gd", "fixtures": manifest}, "\t"))
		manifest_file.close()
	if failures.is_empty():
		print("RESULT | PASS | %d fixture checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_initial(manifest: Dictionary) -> void:
	var profile_builder: Variant = ProfileStore.new(_absolute("unused-initial-profile.json"))
	var expedition_builder: Variant = ExpeditionStore.new(_absolute("unused-initial-expedition.json"))
	_check(_write_json("initial-profile.json", profile_builder.default_profile()), "escribe el perfil inicial v3")
	_check(_write_json("initial-expedition.json", expedition_builder.default_profile()), "escribe la expedición inicial v3")
	var profile: Variant = ProfileStore.new(_absolute("initial-profile.json"))
	var expedition: Variant = ExpeditionStore.new(_absolute("initial-expedition.json"))
	_check(profile.load_profile() and not bool(profile.get("read_only")), "el perfil inicial abre sin protección")
	_check(expedition.load_profile() and not bool(expedition.get("read_only")), "la expedición inicial abre sin protección")
	_check((profile.data.get("roster_instances", []) as Array).size() == 2, "el perfil inicial trae dos guardianes")
	_check(int(expedition.data.get("light", 0)) == ExpeditionStore.STARTING_LIGHT, "la expedición inicial conserva el saldo base")
	manifest["initial"] = {"profile": "initial-profile.json", "expedition": "initial-expedition.json", "expected": {"light": ExpeditionStore.STARTING_LIGHT, "roster": 2}}


func _test_duplicates(manifest: Dictionary) -> void:
	var builder: Variant = ExpeditionStore.new(_absolute("unused-duplicates.json"))
	var base: Dictionary = builder.default_profile()
	var model: RefCounted = ItemInventoryScript.new(builder.item_catalog, base.get("items", {}))
	var definitions: Array = builder.item_catalog.get("definitions", [])
	var owned_ids: Dictionary = {}
	for instance: Variant in base.get("items", {}).get("inventory", []):
		if instance is Dictionary:
			owned_ids[str(instance.get("definition_id", ""))] = true
	var definition_id: String = ""
	for entry: Variant in definitions:
		if entry is Dictionary and not owned_ids.has(str(entry.get("id", ""))):
			definition_id = str(entry.get("id", ""))
			break
	if definition_id.is_empty() and not definitions.is_empty():
		definition_id = str(definitions[0].get("id", ""))
	for index: int in range(2):
		var loot: Dictionary = model.call("add_loot", "fixture:duplicate:%d" % index, {"run_id": "fixture-duplicate-%d" % index, "items": [{"definition_id": definition_id, "rank": 1, "affixes": []}]})
		_check(bool(loot.get("accepted", false)), "añade la pieza duplicada %d" % (index + 1))
	base["items"] = model.call("export_state")
	base["light"] = 40
	_check(_write_json("duplicates-expedition.json", base), "escribe la expedición con piezas duplicadas")
	var store: Variant = ExpeditionStore.new(_absolute("duplicates-expedition.json"))
	_check(store.load_profile() and not bool(store.get("read_only")), "la expedición con duplicados abre sin protección")
	var instances: Array = store.data.get("items", {}).get("inventory", [])
	var matching: int = 0
	for instance: Variant in instances:
		if instance is Dictionary and str(instance.get("definition_id", "")) == definition_id:
			matching += 1
	_check(matching == 2, "conserva las dos piezas idénticas en el inventario")
	_check(int(store.data.get("light", 0)) == 40, "el fixture de duplicados conserva su saldo")
	manifest["duplicates"] = {"expedition": "duplicates-expedition.json", "expected": {"definition_id": definition_id, "copies": 2, "light": 40}}


func _test_advanced(manifest: Dictionary) -> void:
	var builder: Variant = ExpeditionStore.new(_absolute("unused-advanced.json"))
	var profile: Dictionary = builder.default_profile()
	profile["light"] = 500
	profile["attempts"] = 6
	profile["victories"] = 3
	_check(_write_json("advanced-expedition.json", profile), "escribe la expedición avanzada")
	var store: Variant = ExpeditionStore.new(_absolute("advanced-expedition.json"))
	_check(store.load_profile(), "la expedición avanzada abre")
	var first: Dictionary = store.purchase_tree_upgrade("vitalidad", "fixture:tree:vitalidad:1")
	var second: Dictionary = store.purchase_tree_upgrade("precision", "fixture:tree:precision:1")
	_check(bool(first.get("accepted", false)) and bool(second.get("accepted", false)), "compra dos nodos del árbol en el fixture")
	var reloaded: Variant = ExpeditionStore.new(_absolute("advanced-expedition.json"))
	_check(reloaded.load_profile(), "la expedición avanzada vuelve a abrir")
	var ranks: Dictionary = reloaded.tree_progress_state().get("ranks", {})
	_check(int(ranks.get("vitalidad", 0)) == 1 and int(ranks.get("precision", 0)) == 1, "los rangos comprados persisten")
	_check(int(reloaded.data.get("light", 0)) == 490, "el saldo avanzado descuenta los dos nodos")
	manifest["advanced"] = {"expedition": "advanced-expedition.json", "expected": {"light": 490, "ranks": {"vitalidad": 1, "precision": 1}}}


func _test_legacy(manifest: Dictionary) -> void:
	var profile_builder: Variant = ProfileStore.new(_absolute("unused-legacy-profile.json"))
	var legacy_profile: Dictionary = profile_builder.default_profile()
	legacy_profile["version"] = ProfileStore.LEGACY_SCHEMA_VERSION
	legacy_profile["light"] = 18
	legacy_profile["completed_runs"] = ["legacy-run"]
	legacy_profile["attempts"] = 1
	legacy_profile["victories"] = 0
	_check(_write_json("legacy-profile.json", legacy_profile), "escribe un perfil schema 1")
	var legacy_expedition: Dictionary = {
		"version": ExpeditionStore.LEGACY_SCHEMA_VERSION,
		"light": 18,
		"owned": ["balanced"],
		"equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"},
		"completed_runs": ["legacy-run"],
		"attempts": 1,
		"victories": 0
	}
	_check(_write_json("legacy-expedition.json", legacy_expedition), "escribe una expedición schema 1")
	# La migración trabaja sobre copias: los fixtures schema 1 quedan reutilizables.
	_check(_copy_fixture("legacy-profile.json", "legacy-profile-working.json"), "duplica el perfil schema 1 para migrarlo")
	_check(_copy_fixture("legacy-expedition.json", "legacy-expedition-working.json"), "duplica la expedición schema 1 para migrarla")
	var profile: Variant = ProfileStore.new(_absolute("legacy-profile-working.json"))
	_check(profile.load_profile() and bool(profile.get("migration_pending")), "el perfil schema 1 queda pendiente de migración")
	_check(profile.save_profile(), "el perfil schema 1 se guarda en schema 3")
	_check(FileAccess.file_exists(_absolute("legacy-profile-working.json.legacy-v1")), "la migración conserva el archivo schema 1")
	var expedition: Variant = ExpeditionStore.new(_absolute("legacy-expedition-working.json"))
	_check(expedition.load_profile() and bool(expedition.get("migration_pending")), "la expedición schema 1 queda pendiente de migración")
	_check(expedition.finalize_migration(), "la expedición schema 1 se guarda en schema 3")
	_check(FileAccess.file_exists(_absolute("legacy-expedition-working.json.legacy-v1")), "la expedición conserva el archivo schema 1")
	_check(int(_read_json("legacy-profile.json").get("version", -1)) == ProfileStore.LEGACY_SCHEMA_VERSION, "el fixture schema 1 original no se sobrescribe")
	_check(int(_read_json("legacy-expedition.json").get("version", -1)) == ExpeditionStore.LEGACY_SCHEMA_VERSION, "la expedición schema 1 original no se sobrescribe")
	manifest["legacy"] = {"profile": "legacy-profile.json", "expedition": "legacy-expedition.json", "expected": {"migrated_from": 1, "working_copies": ["legacy-profile-working.json", "legacy-expedition-working.json"], "archives": [".legacy-v1"]}}


func _test_future(manifest: Dictionary) -> void:
	var future_profile: Dictionary = {"version": ProfileStore.SCHEMA_VERSION + 4, "unlocked": ["archer"], "team": ["archer"]}
	var future_expedition: Dictionary = {"version": ExpeditionStore.SCHEMA_VERSION + 4, "light": 99}
	_check(_write_json("future-profile.json", future_profile), "escribe un perfil de versión futura")
	_check(_write_json("future-expedition.json", future_expedition), "escribe una expedición de versión futura")
	var profile_bytes: String = FileAccess.get_file_as_string(_absolute("future-profile.json"))
	var expedition_bytes: String = FileAccess.get_file_as_string(_absolute("future-expedition.json"))
	var profile: Variant = ProfileStore.new(_absolute("future-profile.json"))
	var expedition: Variant = ExpeditionStore.new(_absolute("future-expedition.json"))
	_check(not profile.load_profile() and bool(profile.get("read_only")), "el perfil futuro queda en solo lectura")
	_check(not expedition.load_profile() and bool(expedition.get("read_only")), "la expedición futura queda en solo lectura")
	_check(not profile.save_profile() and FileAccess.get_file_as_string(_absolute("future-profile.json")) == profile_bytes, "el perfil futuro no se reescribe")
	_check(not expedition.reward("future-run", true) and FileAccess.get_file_as_string(_absolute("future-expedition.json")) == expedition_bytes, "la expedición futura no se reescribe")
	manifest["future"] = {"profile": "future-profile.json", "expedition": "future-expedition.json", "expected": {"read_only": true, "version": ProfileStore.SCHEMA_VERSION + 4}}
