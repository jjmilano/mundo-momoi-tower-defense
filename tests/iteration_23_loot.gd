extends SceneTree
## Iteración 23 (F2 de KDR): loot determinista, rarezas/niveles, schema 4 y oferta.
## Solo usa res://data/balance y un espacio aislado user://; no toca perfiles reales.

const LootTables = preload("res://scripts/data/loot_tables.gd")
const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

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
	fixture_dir = "user://iteration_23_loot_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_dir))
	_test_tables()
	_test_rarity_and_level()
	_test_market_deal()
	_test_schema_four_migration()
	_test_deterministic_rewards()
	_test_instance_metadata_and_junk()
	_test_four_runs_afford_progress()
	_cleanup_fixture()
	if failures.is_empty():
		print("RESULT | PASS | %d iteration 23 loot checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _new_store(name: String) -> RefCounted:
	return ExpeditionStoreScript.new(fixture_dir.path_join(name + ".json"))


func _test_tables() -> void:
	var tables: RefCounted = LootTables.new()
	_check(bool(tables.load_all()), "data/balance/loot_tables.json carga sin errores", "; ".join(tables.errors))
	_check(int(tables.data.get("schema_version", -1)) == 1, "loot_tables.json declara schema_version 1")
	var rarities: Dictionary = tables.data.get("rarities", {})
	_check(rarities.size() == 4, "hay 4 rarezas (common, uncommon, rare, unique)")
	_check(tables.item_level_max() == 12 and tables.item_level_min() == 1, "el nivel de pieza va de 1 a 12")
	_check(is_equal_approx(tables.stat_gain_per_level(), 0.22), "cada nivel suma 22 % de estadística")
	var normal: Dictionary = tables.source_weights("normal")
	var elite: Dictionary = tables.source_weights("elite")
	var boss: Dictionary = tables.source_weights("boss")
	_check(int(normal.get("common", 0)) == 65 and int(normal.get("uncommon", 0)) == 28 and int(normal.get("rare", 0)) == 7, "la fuente normal reparte 65/28/7")
	_check(int(elite.get("common", 0)) == 0 and int(elite.get("uncommon", 0)) == 55 and int(elite.get("rare", 0)) == 38 and int(elite.get("unique", 0)) == 7, "la fuente élite garantiza al menos poco común")
	_check(int(boss.get("rare", 0)) == 62 and int(boss.get("unique", 0)) == 18, "el jefe concentra 62/18 en raro/único")
	_check(tables.total_weight("normal") == 100 and tables.total_weight("elite") == 100 and tables.total_weight("boss") == 100, "cada fuente suma 100 de peso")
	_check(tables.drops_for_run(0.0) == 1, "una partida instantánea concede al menos 1 pieza")
	_check(tables.drops_for_run(180.0) == 2, "una partida de 180 s concede 2 piezas")
	_check(tables.drops_for_run(90.0) == 1, "una partida de 90 s concede 1 pieza")


func _test_rarity_and_level() -> void:
	var tables: RefCounted = LootTables.new()
	tables.load_all()
	var first: RandomNumberGenerator = RandomNumberGenerator.new()
	first.seed = 1234
	var second: RandomNumberGenerator = RandomNumberGenerator.new()
	second.seed = 1234
	var same_sequence: bool = true
	for index: int in range(30):
		if tables.roll_rarity("elite", first) != tables.roll_rarity("elite", second):
			same_sequence = false
			break
	_check(same_sequence, "la misma semilla produce la misma secuencia de rarezas")
	var only_elite: bool = true
	var seen: Dictionary = {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for index: int in range(200):
		var rarity: String = tables.roll_rarity("elite", rng)
		seen[rarity] = true
		if rarity == "common":
			only_elite = false
	_check(only_elite and seen.has("uncommon") and seen.has("rare"), "élite nunca da común y entrega poco común/raro")
	_check(is_equal_approx(tables.stat_multiplier("common", 1), 1.0), "calidad común base = ×1.00")
	_check(is_equal_approx(tables.stat_multiplier("uncommon", 1), 1.08), "calidad poco común = ×1.08")
	_check(is_equal_approx(tables.stat_multiplier("rare", 1), 1.16), "calidad rara = ×1.16")
	_check(is_equal_approx(tables.stat_multiplier("unique", 1), 1.25), "calidad única = ×1.25")
	_check(is_equal_approx(tables.stat_multiplier("common", 6), 2.1), "nivel 6 común multiplica por 2.10")
	_check(tables.sell_value("common", 1, 1) == 3 and tables.sell_value("unique", 1, 1) == 9, "venta = (base de rareza + nivel) × rango")
	var low: int = tables.item_level_for(1, RandomNumberGenerator.new())
	var high: int = tables.item_level_for(3, RandomNumberGenerator.new())
	_check(low >= 1 and low <= 3 and high >= 7 and high <= 9, "el nivel de pieza escala por capítulo (1→1-3, 3→7-9)", "%d / %d" % [low, high])


func _test_market_deal() -> void:
	var tables: RefCounted = LootTables.new()
	tables.load_all()
	_check(not tables.market_deal_active(0), "el primer ciclo no tiene oferta")
	_check(tables.market_deal_active(3) and tables.market_deal_active(6), "la 3.ª y 6.ª reposición tienen oferta")
	_check(not tables.market_deal_active(4), "un ciclo intermedio no tiene oferta")
	_check(tables.deal_price(60) == 30, "la oferta aplica −50 %")
	_check(tables.deal_price(3) == 1, "la oferta nunca baja de 1 de luz")
	var store: RefCounted = _new_store("deal")
	var definition_ids: Array = store.call("_market_definition_ids_for_cycle", 3)
	store.data["market"] = {
		"version": 1,
		"cycle": 3,
		"offer_definition_ids": definition_ids,
		"purchased_offer_ids": [],
		"refresh_credits": 0,
		"transactions": {}
	}
	var offers: Array = store.call("market_offers")
	_check(offers.size() == 4, "el ciclo de oferta mantiene 4 puestos")
	if offers.size() == 4:
		_check(bool(offers[0].get("deal", false)) and not bool(offers[1].get("deal", false)), "solo la primera oferta del ciclo lleva descuento")
		_check(int(offers[0].get("price", 0)) < int(offers[0].get("base_price", 0)), "el precio con oferta es menor que el de lista")
		_check(int(offers[0].get("price", 0)) == maxi(1, int(floor(float(offers[0].get("base_price", 0)) * 0.5))), "el precio con oferta es la mitad del de lista")


func _test_schema_four_migration() -> void:
	var store: RefCounted = _new_store("schema")
	var profile: Dictionary = store.data.duplicate(true)
	_check(int(profile.get("version", -1)) == 4, "un perfil nuevo nace con schema 4")
	_check(bool(store.call("valid_profile", profile)), "el perfil schema 4 es válido")
	_check(int(profile.get("loot", {}).get("version", -1)) == 1 and int(profile.get("loot", {}).get("drops_awarded", -1)) == 0, "el perfil incluye el recibo de loot")
	var old: Dictionary = profile.duplicate(true)
	old["version"] = 3
	old.erase("loot")
	_check(bool(store.call("valid_profile", old)), "un perfil schema 3 sigue siendo válido para migrar")
	var migrated: Dictionary = store.call("_migrate_profile", old)
	_check(not migrated.is_empty() and int(migrated.get("version", -1)) == 4, "migrar schema 3 sube a schema 4")
	_check(bool(store.call("valid_profile", migrated)), "el perfil migrado es válido")
	_check(int(migrated.get("loot", {}).get("version", -1)) == 1, "la migración crea el recibo de loot")
	var again: Dictionary = store.call("_migrate_profile", migrated)
	_check(again == migrated, "migrar otra vez es idempotente")
	_check(int(again.get("light", -1)) == int(profile.get("light", -2)) and int(again.get("attempts", -1)) == int(profile.get("attempts", -2)), "la migración conserva luz e intentos")
	var future: Dictionary = profile.duplicate(true)
	future["version"] = 5
	_check(not bool(store.call("valid_profile", future)), "un schema futuro (5) no se acepta como válido")


func _run_result(run_id: String, won: bool) -> Dictionary:
	return {
		"won": won,
		"completed_waves": 3,
		"completed_chapters": 3,
		"boss_defeated": won,
		"deployed_heroes": ["archer", "mage", "sentinel"],
		"seed": 1000 + run_id.length(),
		"elapsed": 180.0,
		"sanctuary_id": "glade"
	}


func _test_deterministic_rewards() -> void:
	var store_a: RefCounted = _new_store("det-a")
	var store_b: RefCounted = _new_store("det-b")
	var result: Dictionary = _run_result("f2-det-1", true)
	var first: Dictionary = store_a.call("award_run_result", "f2-det-1", result)
	var second: Dictionary = store_b.call("award_run_result", "f2-det-1", result)
	_check(bool(first.get("accepted", false)) and bool(second.get("accepted", false)), "una victoria guarda la recompensa en dos refugios aislados")
	var reward_a: Dictionary = first.get("item_reward", {})
	var reward_b: Dictionary = second.get("item_reward", {})
	_check(str(reward_a.get("kind", "")) == "item", "la primera pieza mantiene el contrato histórico (kind item)")
	_check(int(reward_a.get("loot_drop_count", 0)) == 2, "una victoria concede 2 piezas (una histórica y una con metadatos)")
	_check(int(reward_a.get("duplicate_light", 0)) == 0, "sin duplicados no hay luz extra")
	var drops_a: Array = reward_a.get("loot_drops", [])
	var drops_b: Array = reward_b.get("loot_drops", [])
	_check(drops_a.size() == 1 and drops_b.size() == 1, "la pieza con metadatos se reporta por separado")
	if drops_a.size() == 1 and drops_b.size() == 1:
		var drop_a: Dictionary = drops_a[0]
		var drop_b: Dictionary = drops_b[0]
		_check(str(drop_a.get("definition_id", "")) == str(drop_b.get("definition_id", "")), "el mismo seed elige la misma pieza")
		_check(str(drop_a.get("rarity", "")) == str(drop_b.get("rarity", "")), "el mismo seed elige la misma rareza")
		_check(int(drop_a.get("item_level", 0)) == int(drop_b.get("item_level", 0)), "el mismo seed elige el mismo nivel")
		_check(str(drop_a.get("rarity", "")) in ["common", "uncommon", "rare", "unique"], "la rareza reportada es una de las 4 válidas")
		_check(int(drop_a.get("item_level", 0)) >= 1 and int(drop_a.get("item_level", 0)) <= 12, "el nivel reportado está entre 1 y 12")
		_check(int(drop_a.get("sell_value", 0)) > 0, "la pieza con metadatos tiene valor de venta")
		_check(not str(drop_a.get("instance_id", "")).is_empty(), "la pieza con metadatos se guarda como instancia")
	_check(int(store_a.data.get("light", 0)) == 45, "la victoria suma 15 de luz a la inicial de 30", str(int(store_a.data.get("light", 0))))


func _test_instance_metadata_and_junk() -> void:
	var store: RefCounted = _new_store("junk")
	var reward: Dictionary = store.call("award_run_result", "f2-junk-run", _run_result("f2-junk-run", true))
	var drops: Array = reward.get("item_reward", {}).get("loot_drops", [])
	_check(drops.size() == 1, "la recompensa trae una pieza con metadatos para revisar")
	if drops.size() == 1:
		var instance_id: String = str(drops[0].get("instance_id", ""))
		var instance: Dictionary = {}
		for candidate: Variant in store.data.get("items", {}).get("inventory", []):
			if candidate is Dictionary and str(candidate.get("instance_id", "")) == instance_id:
				instance = candidate
		_check(not instance.is_empty(), "la instancia con metadatos existe en el inventario")
		_check(instance.has("rarity") and instance.has("item_level") and instance.has("sell_value"), "la instancia guarda rareza, nivel y valor de venta")
		_check(str(instance.get("rarity", "")) == str(drops[0].get("rarity", "")), "la instancia conserva la rareza reportada")
	var model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var add: Dictionary = model.call("add_loot", "junk-f2", {
		"run_id": "junk-f2",
		"items": [
			{"definition_id": "raiz_weapon_archer", "rank": 1, "affixes": [], "rarity": "common", "item_level": 1, "sell_value": 3},
			{"definition_id": "raiz_weapon_archer", "rank": 1, "affixes": [], "rarity": "common", "item_level": 1, "sell_value": 3},
			{"definition_id": "raiz_weapon_archer", "rank": 1, "affixes": [], "rarity": "rare", "item_level": 6, "sell_value": 11},
			{"definition_id": "raiz_weapon_archer", "rank": 1, "affixes": [], "rarity": "rare", "item_level": 6, "sell_value": 11}
		]
	})
	_check(bool(add.get("accepted", false)), "se pueden registrar piezas con metadatos para la chatarra")
	store.data["items"] = model.call("export_state")
	var preview: Dictionary = store.call("preview_junk_sale")
	var preview_ids: Array = preview.get("ids", [])
	_check(preview_ids.size() >= 1, "la chatarra propone al menos una pieza común")
	var only_common: bool = true
	for instance_id: Variant in preview_ids:
		if str(instance_id) in ["reward:junk-f2:2", "reward:junk-f2:3"]:
			only_common = false
	_check(only_common, "la chatarra nunca ofrece piezas de rareza rara")
	_check(int(preview.get("proceeds", 0)) == 3 * preview_ids.size(), "la chatarra usa el valor de venta guardado en la instancia", "proceeds %d, ids %d" % [int(preview.get("proceeds", 0)), preview_ids.size()])


func _test_four_runs_afford_progress() -> void:
	var store: RefCounted = _new_store("four-runs")
	for index: int in range(4):
		var run_id: String = "f2-run-%d" % index
		var response: Dictionary = store.call("award_run_result", run_id, _run_result(run_id, true))
		_check(bool(response.get("accepted", false)), "victoria %d registrada" % (index + 1))
	var light: int = int(store.data.get("light", 0))
	var offers: Array = store.call("market_offers")
	var first_price: int = int(offers[0].get("price", 0)) if offers.size() == 4 else -1
	_check(light >= 30 + 4 * 15, "cuatro victorias dejan al menos 90 de luz", str(light))
	_check(first_price > 0 and light >= 5 + first_price, "tras 4 partidas alcanza para 1 mejora (5) + 1 oferta de mercado", "luz %d, oferta %d" % [light, first_price])


func _cleanup_fixture() -> void:
	var absolute: String = ProjectSettings.globalize_path(fixture_dir)
	var directory: DirAccess = DirAccess.open(absolute)
	if directory != null:
		directory.list_dir_begin()
		var file_name: String = directory.get_next()
		while not file_name.is_empty():
			if directory.current_is_dir():
				directory.remove(file_name)
			else:
				directory.remove(file_name)
			file_name = directory.get_next()
		directory.list_dir_end()
	DirAccess.remove_absolute(absolute)
