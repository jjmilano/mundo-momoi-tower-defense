extends SceneTree
## Iteración 23 (F0 de KDR): capa de datos de balance, clamps y RNG por stream.
## Solo usa res://data/balance y un espacio aislado user://; no toca perfiles reales.

const BalanceDB = preload("res://scripts/data/balance_db.gd")
const RngStreams = preload("res://scripts/data/rng_streams.gd")

var checks: int = 0
var failures: Array[String] = []
var fixture_dir: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String, detail: String = "") -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		var message: String = label if detail.is_empty() else "%s | %s" % [label, detail]
		failures.append(message)
		push_error("FAIL | " + message)


func _run() -> void:
	fixture_dir = "user://iteration_23_balance_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_dir))
	_test_real_files()
	_test_missing_and_invalid_files()
	_test_invalid_values()
	_test_rng_streams()
	_cleanup_fixture()
	if failures.is_empty():
		print("RESULT | PASS | %d iteration 23 balance checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_real_files() -> void:
	var db: Variant = BalanceDB.new()
	_check(db.load_all(), "data/balance/stats.json y chapters.json cargan sin errores", "; ".join(db.errors))
	_check(db.is_loaded(), "BalanceDB queda listo para consultas después de cargar")
	var stats_root: Dictionary = db.data.get("stats", {})
	_check(int(stats_root.get("schema_version", -1)) == 1, "stats.json declara schema_version 1")
	var chapters_root: Dictionary = db.data.get("chapters", {})
	_check(int(chapters_root.get("schema_version", -1)) == 1, "chapters.json declara schema_version 1")
	_check(db.chapter_rows().size() == 3, "hay 3 capítulos de tuning")
	_check(is_equal_approx(db.chapter_value(1, "hp_mult", -1.0), 1.0), "capítulo 1 conserva hp_mult 1.0")
	_check(is_equal_approx(db.chapter_value(2, "hp_mult", -1.0), 1.55), "capítulo 2 aplica hp_mult 1.55")
	_check(is_equal_approx(db.chapter_value(3, "hp_mult", -1.0), 2.4), "capítulo 3 aplica hp_mult 2.4")
	_check(db.live_cap(1) == 18 and db.live_cap(2) == 25 and db.live_cap(3) == 40, "los topes vivos son 18/25/40")
	_check(db.chapter_row(99).is_empty(), "un capítulo desconocido devuelve fila vacía")
	_check(is_equal_approx(db.clamp_value("attack_interval_s", 0.1), 0.35), "intervalo de ataque se fija al mínimo 0.35 s")
	_check(is_equal_approx(db.clamp_value("attack_interval_s", 5.0), 2.0), "intervalo de ataque se fija al máximo 2.0 s")
	_check(is_equal_approx(db.clamp_value("attack_interval_s", 1.0), 1.0), "un intervalo dentro de rango no se altera")
	_check(is_equal_approx(db.clamp_value("splash_radius", 5.0), 20.0), "splash respeta mínimo 20")
	_check(is_equal_approx(db.clamp_value("splash_radius", 500.0), 120.0), "splash respeta máximo 120")
	_check(is_equal_approx(db.clamp_value("range", 10.0), 60.0), "alcance respeta mínimo 60")
	_check(is_equal_approx(db.clamp_value("range", 999.0), 320.0), "alcance respeta máximo 320")
	_check(is_equal_approx(db.clamp_value("clave_inexistente", 7.0), 7.0), "un clamp desconocido no rompe: devuelve el valor")
	_check(db.crit_enabled(), "el crítico queda habilitado como opción de incursión (R9)")
	var chances: Array[float] = db.crit_chance_bounds()
	_check(chances.size() == 2 and is_equal_approx(chances[0], 0.0) and is_equal_approx(chances[1], 0.25), "el rango de crítico es [0.0, 0.25]")
	_check(is_equal_approx(db.clamp_crit_chance(0.9), 0.25), "el crítico se recorta a 0.25")
	_check(is_equal_approx(db.crit_multiplier(), 1.75), "el multiplicador de crítico es 1.75")
	_check(is_equal_approx(db.damage_bonus_max_pct(), 200.0), "el bonus de daño se limita a +200 %")
	_check(db.item_level_max() == 12, "el nivel máximo de ítem es 12")
	_check(is_equal_approx(db.item_level_gain(), 0.22), "el nivel de ítem gana 0.22 por nivel")
	_check(is_equal_approx(db.stat("no_existe", "nada", "campo", 3.5), 3.5), "stat() devuelve el fallback si la ruta no existe")


func _test_missing_and_invalid_files() -> void:
	var missing: Variant = BalanceDB.new(fixture_dir)
	_check(not missing.load_all(), "un directorio sin JSON se rechaza")
	var missing_text: String = "; ".join(missing.errors)
	_check(missing_text.contains("falta el archivo"), "el error de archivo faltante es legible", missing_text)

	_write_json("stats.json", FileAccess.get_file_as_string("res://data/balance/stats.json"))
	_write_text("chapters.json", "{ \"schema_version\": 1, \"chapters\": [")
	var broken: Variant = BalanceDB.new(fixture_dir)
	_check(not broken.load_all(), "un JSON truncado se rechaza")
	var broken_text: String = "; ".join(broken.errors)
	_check(broken_text.contains("chapters.json") and broken_text.contains("JSON inválido"), "el error de JSON inválido nombra archivo y causa", broken_text)


func _test_invalid_values() -> void:
	_write_json("stats.json", FileAccess.get_file_as_string("res://data/balance/stats.json"))
	_write_text("chapters.json", "{\"schema_version\": 1, \"chapters\": [{\"chapter\": 1, \"name\": \"x\", \"hp_mult\": 0.2, \"damage_mult\": 1.0, \"speed_mult\": 1.0, \"live_cap\": 18, \"role_budget\": {\"swarm\": 11, \"threat\": 4, \"front\": 2, \"support\": 1}}]}")
	var bad_chapter: Variant = BalanceDB.new(fixture_dir)
	_check(not bad_chapter.load_all(), "un hp_mult fuera de rango se rechaza")
	var bad_chapter_text: String = "; ".join(bad_chapter.errors)
	_check(bad_chapter_text.contains("hp_mult"), "el error de rango nombra la clave hp_mult", bad_chapter_text)

	_write_text("stats.json", "{\"schema_version\": 1, \"hero\": {\"damage_base\": [19, 16, 30], \"damage_bonus_max_pct\": 200.0, \"clamps\": {\"attack_interval_s\": [2.0, 0.35], \"splash_radius\": [20.0, 120.0], \"range\": [60.0, 320.0]}}, \"crit\": {\"enabled\": false, \"chance_range\": [0.0, 0.25], \"multiplier\": 1.75}, \"tree\": {\"core_hp_reference\": 600.0}}")
	var bad_stats: Variant = BalanceDB.new(fixture_dir)
	_check(not bad_stats.load_all(), "un clamp desordenado (min > max) se rechaza")
	var bad_stats_text: String = "; ".join(bad_stats.errors)
	_check(bad_stats_text.contains("attack_interval_s"), "el error de clamp nombra la clave attack_interval_s", bad_stats_text)


func _test_rng_streams() -> void:
	var first: Variant = RngStreams.new(42)
	var second: Variant = RngStreams.new(42)
	var first_values: Array[float] = []
	var second_values: Array[float] = []
	for index: int in range(3):
		first_values.append(first.stream("loot").randf())
		second_values.append(second.stream("loot").randf())
	_check(first_values == second_values, "dos RngStreams con el mismo seed producen la misma secuencia (loot)")
	_check(RngStreams.stream_seed(42, "loot") == RngStreams.stream_seed(42, "loot"), "stream_seed es estable para seed y nombre")
	_check(RngStreams.stream_seed(42, "loot") != RngStreams.stream_seed(42, "run"), "stream_seed separa loot de run")
	_check(RngStreams.stream_seed(42, "loot") != RngStreams.stream_seed(43, "loot"), "stream_seed cambia con el seed de run")
	var different_name: float = RngStreams.new(42).stream("ui").randf()
	_check(different_name != first_values[0], "el stream ui no replica la secuencia de loot")
	var other_seed: float = RngStreams.new(43).stream("loot").randf()
	_check(other_seed != first_values[0], "un seed distinto produce otra secuencia de loot")
	first.reset(42)
	_check(is_equal_approx(first.stream("loot").randf(), first_values[0]), "reset(seed) reinicia el stream a la misma secuencia")
	var seeds_positive: bool = true
	for name: String in RngStreams.STREAM_NAMES:
		if RngStreams.stream_seed(42, name) < 0:
			seeds_positive = false
	_check(seeds_positive, "los seeds derivados son enteros no negativos")


func _write_text(file_name: String, text: String) -> void:
	var file: FileAccess = FileAccess.open("%s/%s" % [fixture_dir, file_name], FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _write_json(file_name: String, text: String) -> void:
	_write_text(file_name, text)


func _cleanup_fixture() -> void:
	var directory: DirAccess = DirAccess.open(fixture_dir)
	if directory == null:
		return
	for file_name: String in directory.get_files():
		directory.remove(file_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_dir))
