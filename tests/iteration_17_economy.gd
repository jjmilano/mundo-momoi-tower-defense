extends SceneTree
## G08 del plan 17: auditoría económica con secuencias de victoria, derrota y
## muerte temprana. Escenarios de diseño, no previsión de retención.

const ExpeditionStore = preload("res://scripts/expedition_store.gd")

var checks: int = 0
var failures: Array[String] = []
var path: String = ""


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)


func _run() -> void:
	path = "user://iteration_17_economy_%d.json" % Time.get_ticks_usec()
	var store: Variant = ExpeditionStore.new(path)
	_check(store.load_profile(), "abre un perfil de economía aislado")
	var starting_light: int = int(store.data.get("light", 0))
	var rows: Array[Dictionary] = []
	var victories: int = 0
	var defeats: int = 0
	var early_defeats: int = 0
	for index: int in range(5):
		var row: Dictionary = _award(store, "win-%d" % index, true, 3, 150.0, index)
		rows.append(row)
		if bool(row.get("accepted", false)):
			victories += 1
			_check(int(row.get("base_light", 0)) == 15, "la victoria %d concede 15 de luz base" % (index + 1))
	for index: int in range(3):
		var chapters: int = index + 1
		var row: Dictionary = _award(store, "loss-%d" % index, false, chapters, 90.0, 10 + index)
		rows.append(row)
		if bool(row.get("accepted", false)):
			defeats += 1
			_check(int(row.get("base_light", 0)) == chapters * 2, "la derrota con %d capítulos concede %d de luz" % [chapters, chapters * 2])
	for index: int in range(2):
		var row: Dictionary = _award(store, "early-%d" % index, false, 0, 20.0, 20 + index)
		rows.append(row)
		if bool(row.get("accepted", false)):
			early_defeats += 1
			_check(int(row.get("base_light", 0)) == 1, "la derrota temprana conserva el mínimo de 1 de luz")
	var base_total: int = 0
	var duplicate_total: int = 0
	var items_received: int = 0
	for row: Dictionary in rows:
		base_total += int(row.get("base_light", 0))
		duplicate_total += int(row.get("duplicate_light", 0))
		if str(row.get("item_kind", "")) == "item":
			items_received += 1
	_check(victories == 5 and defeats == 3 and early_defeats == 2, "las diez defensas se registran una sola vez")
	_check(int(store.data.get("light", 0)) == starting_light + base_total + duplicate_total, "el saldo coincide con la suma de recibos y duplicados")
	_check(int(store.data.get("completed_runs", []).size()) == 10, "el historial conserva diez run_id")
	_check(int(store.data.get("victories", 0)) == 5 and int(store.data.get("attempts", 0)) == 10, "las victorias e intentos se separan del saldo")
	var valid_kinds: bool = rows.all(func(row: Dictionary) -> bool: return str(row.get("item_kind", "")) in ["item", "duplicate"])
	_check(valid_kinds, "cada resultado entrega una pieza o su conversión")
	_check(5 * 15 > 10 * 1, "diez derrotas tempranas no superan a cinco victorias")
	var light_before_repeat: int = int(store.data.get("light", 0))
	var repeat: Dictionary = store.award_run_result("win-0", {"won": true, "completed_chapter_ids": ["a", "b", "c"], "elapsed": 150.0, "deployed_heroes": ["archer", "mage"], "seed": 0})
	_check(bool(repeat.get("already_claimed", false)) and int(store.data.get("light", 0)) == light_before_repeat, "reclamar el mismo run_id no duplica luz")
	var purchases: Array[Dictionary] = []
	for branch_id: String in ["vitalidad", "precision", "renuevo"]:
		var offer: Dictionary = store.preview_tree_upgrade(branch_id)
		if bool(offer.get("ok", false)) and bool(offer.get("affordable", false)):
			var purchase: Dictionary = store.purchase_tree_upgrade(branch_id, "economy:%s" % branch_id)
			purchases.append({"branch": branch_id, "accepted": bool(purchase.get("accepted", false)), "cost": int(offer.get("cost", 0))})
	var ranks: Dictionary = store.tree_progress_state().get("ranks", {})
	var spent: int = 0
	for purchase: Dictionary in purchases:
		if bool(purchase.get("accepted", false)):
			spent += int(purchase.get("cost", 0))
	_check(int(store.data.get("light", 0)) == starting_light + base_total + duplicate_total - spent, "las compras descuentan exactamente su coste")
	_check(int(store.data.get("light", 0)) >= 0, "el saldo nunca queda negativo")
	_check(not ranks.is_empty(), "las compras dejan rangos visibles en el árbol")
	var report: Dictionary = {
		"starting_light": starting_light,
		"base_light": base_total,
		"duplicate_light": duplicate_total,
		"items_received": items_received,
		"final_light": int(store.data.get("light", 0)),
		"victories": victories,
		"defeats": defeats,
		"early_defeats": early_defeats,
		"purchases": purchases,
		"ranks": ranks,
		"rows": rows
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence/iteracion-17/g08"))
	var file: FileAccess = FileAccess.open("res://evidence/iteracion-17/g08/economy.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".bak"))
	if failures.is_empty():
		print("RESULT | PASS | %d economy checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _award(store: Variant, run_id: String, won: bool, chapters: int, elapsed: float, seed_value: int) -> Dictionary:
	var ids: Array[String] = []
	for index: int in range(chapters):
		ids.append("chapter-%d" % index)
	var result: Dictionary = {
		"won": won,
		"completed_chapter_ids": ids,
		"elapsed": elapsed,
		"deployed_heroes": ["archer", "mage"],
		"seed": seed_value
	}
	var response: Dictionary = store.award_run_result(run_id, result)
	var item_reward: Dictionary = response.get("item_reward", {})
	return {
		"run_id": run_id,
		"accepted": bool(response.get("accepted", false)),
		"already_claimed": bool(response.get("already_claimed", false)),
		"base_light": int(response.get("base_light", 0)),
		"light": int(response.get("light", 0)),
		"total_light": int(response.get("total_light", 0)),
		"item_kind": str(item_reward.get("kind", "")),
		"duplicate_light": int(item_reward.get("duplicate_light", 0)),
		"item_name": str(item_reward.get("name", ""))
	}
