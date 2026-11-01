extends SceneTree
## Sonda de seguridad del guardado para la iteración 16. Trabaja sólo sobre
## fixtures temporales en `user://` y no toca perfiles reales ni de versión futura.
##
## Cubre casos que no estaban en `iteration_16_flow_migration`: diario de
## recompensa dañado, restos de escritura interrumpida, respaldo de la versión
## anterior tras cada guardado y rechazo de identificadores de partida inseguros.

const ProfileStore = preload("res://scripts/profile_store.gd")
const ExpeditionStore = preload("res://scripts/expedition_store.gd")

var checks: int = 0
var failures: Array[String] = []
var fixture_dir: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _write_text(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	return error == OK


func _write_json(path: String, value: Dictionary) -> bool:
	return _write_text(path, JSON.stringify(value, "\t"))


func _read_json(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}


func _run() -> void:
	fixture_dir = "user://iteration_16_save_safety_%d" % Time.get_ticks_usec()
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	_check(DirAccess.make_dir_recursive_absolute(absolute_dir) == OK, "crea un directorio de fixtures aislado")
	_test_damaged_pending_journal()
	_test_pending_journal_without_result()
	_test_stale_temporary_file()
	_test_backup_holds_previous_version()
	_test_unsafe_run_id()
	_test_negative_light_is_rejected()
	_remove_fixture_files()
	if failures.is_empty():
		print("RESULT | PASS | %d safety checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_damaged_pending_journal() -> void:
	# Un diario ilegible no puede convertirse en un bloqueo permanente de recompensas.
	var path: String = fixture_dir.path_join("damaged-pending.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-damaged.json"))
	_check(_write_json(path, builder.default_profile()), "prepara un guardado válido para el diario dañado")
	_check(_write_text(path + ".pending_reward.json", "{roto"), "simula un diario de recompensa ilegible")
	var store: Variant = ExpeditionStore.new(path)
	var loaded: bool = store.load_profile()
	_check(loaded and not bool(store.get("read_only")), "un diario dañado no bloquea el guardado principal")
	var quarantined: bool = false
	for file_name: String in DirAccess.get_files_at(fixture_dir):
		if file_name.begins_with("damaged-pending.json.pending_reward.json.corrupt-"):
			quarantined = true
	_check(quarantined, "el diario ilegible se conserva apartado en lugar de borrarse")
	_check(not FileAccess.file_exists(path + ".pending_reward.json"), "el diario ilegible deja de bloquear el siguiente premio")
	var awarded: Dictionary = store.award_run_result("after-damaged-journal", {"won": false, "elapsed": 60})
	_check(bool(awarded.get("accepted", false)), "una recompensa posterior se registra tras apartar el diario ilegible")


func _test_pending_journal_without_result() -> void:
	var path: String = fixture_dir.path_join("empty-pending.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-empty.json"))
	_check(_write_json(path, builder.default_profile()), "prepara un guardado válido para el diario incompleto")
	_check(_write_json(path + ".pending_reward.json", {"run_id": "sin-resultado"}), "simula un diario sin resultado utilizable")
	var store: Variant = ExpeditionStore.new(path)
	_check(store.load_profile() and not bool(store.get("read_only")), "un diario incompleto no bloquea el guardado principal")
	var awarded: Dictionary = store.award_run_result("after-empty-journal", {"won": true})
	_check(bool(awarded.get("accepted", false)), "el diario incompleto se aparta y la recompensa sigue su curso")


func _test_stale_temporary_file() -> void:
	var path: String = fixture_dir.path_join("stale-tmp.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-stale.json"))
	var profile: Dictionary = builder.default_profile()
	profile["light"] = 41
	_check(_write_json(path, profile), "prepara un guardado válido junto a un temporal viejo")
	_check(_write_text(path + ".tmp", "{interrumpido"), "simula un temporal de escritura interrumpida")
	var store: Variant = ExpeditionStore.new(path)
	_check(store.load_profile() and int(store.data.get("light", 0)) == 41, "el temporal viejo no sustituye al guardado válido")
	_check(not bool(store.get("read_only")), "el temporal viejo no deja el guardado en solo lectura")


func _test_backup_holds_previous_version() -> void:
	var path: String = fixture_dir.path_join("backup-version.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-backup.json"))
	_check(_write_json(path, builder.default_profile()), "prepara un guardado para comprobar el respaldo")
	var store: Variant = ExpeditionStore.new(path)
	var first: Dictionary = store.award_run_result("backup-first", {"won": false, "elapsed": 60})
	_check(bool(first.get("accepted", false)) and FileAccess.file_exists(path + ".bak"), "el primer premio crea el respaldo del guardado anterior")
	var backup_light: int = int(_read_json(path + ".bak").get("light", -1))
	_check(backup_light == ExpeditionStore.STARTING_LIGHT, "el respaldo conserva el saldo previo, no el nuevo")
	var second: Dictionary = store.award_run_result("backup-second", {"won": false, "elapsed": 120})
	_check(bool(second.get("accepted", false)) and int(_read_json(path + ".bak").get("light", -1)) == int(first.get("total_light", -2)), "el respaldo avanza una versión por guardado")


func _test_unsafe_run_id() -> void:
	var path: String = fixture_dir.path_join("unsafe-run.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-unsafe.json"))
	_check(_write_json(path, builder.default_profile()), "prepara un guardado para identificadores inseguros")
	var store: Variant = ExpeditionStore.new(path)
	var before: Dictionary = store.data.duplicate(true)
	for unsafe_id: String in ["../escape", "con espacio", "a/b", "", ".."]:
		var response: Dictionary = store.award_run_result(unsafe_id, {"won": true})
		_check(not bool(response.get("accepted", false)), "rechaza el identificador de partida inseguro '%s'" % unsafe_id)
	_check(store.data == before, "un identificador inseguro no altera el progreso")


func _test_negative_light_is_rejected() -> void:
	var path: String = fixture_dir.path_join("negative-light.json")
	var builder: Variant = ExpeditionStore.new(fixture_dir.path_join("unused-negative.json"))
	var broken: Dictionary = builder.default_profile()
	broken["light"] = -5
	_check(_write_json(path, broken), "prepara un guardado con saldo negativo")
	var store: Variant = ExpeditionStore.new(path)
	_check(not store.load_profile() and bool(store.get("read_only")), "un saldo negativo se trata como guardado ilegible")
	var bytes_before: String = FileAccess.get_file_as_string(path)
	var response: Dictionary = store.award_run_result("negative-light-run", {"won": true})
	_check(not bool(response.get("accepted", false)) and FileAccess.get_file_as_string(path) == bytes_before, "el guardado ilegible permanece intacto")


func _remove_fixture_files() -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	if not DirAccess.dir_exists_absolute(absolute_dir):
		return
	for file_name: String in DirAccess.get_files_at(fixture_dir):
		DirAccess.remove_absolute(absolute_dir.path_join(file_name))
	DirAccess.remove_absolute(absolute_dir)
