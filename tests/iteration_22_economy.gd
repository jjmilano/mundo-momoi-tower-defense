extends SceneTree
## Iteración 22: chatarra segura y mercado finito. Solo usa perfiles user:// aislados.

const ExpeditionStore = preload("res://scripts/expedition_store.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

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


func _run() -> void:
	fixture_dir = "user://iteration_22_economy_%d" % Time.get_ticks_usec()
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	_check(DirAccess.make_dir_recursive_absolute(absolute_dir) == OK, "crea un espacio aislado para los perfiles")
	_test_old_save_defaults_and_market()
	_test_safe_grouped_sale()
	_test_stale_sale_and_failed_commit()
	_test_market_purchase_and_refresh()
	_test_failed_market_commit()
	_remove_fixture_files()
	if failures.is_empty():
		print("RESULT | PASS | %d economy22 checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_old_save_defaults_and_market() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("old-profile.json"))
	var offers: Array[Dictionary] = store.market_offers()
	var defaults: Dictionary = store.default_profile()
	defaults.erase("market")
	var migrated: Dictionary = store.call("_migrate_profile", defaults)
	_check(offers.size() == 4 and store.data.get("market", {}).get("cycle", -1) == 0, "un perfil nuevo parte con cuatro ofertas y ciclo inicial")
	_check(store.valid_profile(defaults) and migrated.has("market") and migrated["market"]["offer_definition_ids"].size() == 4, "un guardado de schema vigente sin mercado pasa y recibe valores por defecto")
	var first_ids: Array[String] = []
	for offer: Dictionary in offers:
		first_ids.append(str(offer.get("offer_id", "")))
		var definition: Dictionary = offer.get("definition", {})
		var sale_value: int = int(definition.get("sell_value", 0)) * int(offer.get("rank", 1))
		_check(int(offer.get("price", 0)) >= sale_value * 3, "el precio de %s es al menos tres veces su valor de venta" % str(offer.get("name", "pieza")))
		_check(str(definition.get("rarity", "")) in ["common", "uncommon"] and not bool(definition.get("starter", false)), "la oferta no incluye equipo de rareza alta ni starters")
	var before_state: Dictionary = store.data.duplicate(true)
	_check(store.market_offers() == offers and store.data == before_state, "consultar el mercado es determinista y no muta el perfil")
	_check(first_ids.size() == 4 and not first_ids.has(""), "cada oferta tiene un ID estable")


func _test_safe_grouped_sale() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("junk-sale.json"))
	var affix: Dictionary = {"id": "fixture-spark", "effect": {"target": "basic", "stat": "damage", "operation": "add", "value": 1}}
	var item_entries: Array[Dictionary] = [
		{"definition_id": "senda_bond_all"}, {"definition_id": "senda_bond_all"},
		{"definition_id": "amparo_weapon_archer"}, {"definition_id": "amparo_weapon_archer"},
		{"definition_id": "senda_weapon_mage", "rank": 1}, {"definition_id": "senda_weapon_mage", "rank": 2},
		{"definition_id": "raiz_bond_all"},
		{"definition_id": "raiz_weapon_sentinel"}, {"definition_id": "raiz_weapon_sentinel"},
		{"definition_id": "raiz_weapon_archer", "affixes": [affix]}, {"definition_id": "raiz_weapon_archer", "affixes": [affix]},
		{"definition_id": "amparo_bond_all"}, {"definition_id": "amparo_bond_all"},
		{"definition_id": "amparo_weapon_mage", "rank": 1}, {"definition_id": "amparo_weapon_mage", "rank": 2},
		{"definition_id": "senda_weapon_sentinel"}, {"definition_id": "senda_weapon_sentinel"}
	]
	var model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var grant: Dictionary = model.call("add_loot", "junk-fixture", {"run_id": "junk-fixture-run", "items": item_entries})
	_check(bool(grant.get("accepted", false)), "crea grupos de duplicados y piezas de control")
	var item_state: Dictionary = model.call("export_state")
	_set_item_property(item_state, "reward:junk-fixture:3", "favorite", true)
	_set_item_property(item_state, "reward:junk-fixture:5", "forge_level", 1)
	_set_item_property(item_state, "reward:junk-fixture:12", "socketed_gem", "gem:fixture")
	_set_item_property(item_state, "reward:junk-fixture:13", "forge_level", 2)
	_set_item_property(item_state, "reward:junk-fixture:14", "forge_level", 1)
	_set_item_property(item_state, "reward:junk-fixture:16", "protected", true)
	_check(bool(model.call("import_state", item_state).get("accepted", false)), "el modelo acepta flags de protección y niveles de mejora aditivos")
	var equipped: Dictionary = model.call("equip", "sentinel", "weapon", "reward:junk-fixture:7", "fixture-equip")
	_check(bool(equipped.get("accepted", false)), "prepara una copia equipada como protección")
	var fixture_profile: Dictionary = store.data.duplicate(true)
	fixture_profile["items"] = model.call("export_state")
	_check(store.call("_commit", fixture_profile), "guarda el inventario de prueba")
	var preview: Dictionary = store.preview_junk_sale()
	var ids: Array = preview.get("ids", [])
	_check(bool(preview.get("accepted", false)) and ids.size() == 5, "el preview solo reúne duplicados comunes sencillos con una alternativa retenida")
	_check(_has_id(ids, "reward:junk-fixture:0") and _has_id(ids, "reward:junk-fixture:2") and _has_id(ids, "reward:junk-fixture:4") and _has_id(ids, "reward:junk-fixture:8") and _has_id(ids, "reward:junk-fixture:15"), "se pueden vender copias con alternativa equipada, favorita o protegida")
	_check(not _has_id(ids, "reward:junk-fixture:1") and not _has_id(ids, "reward:junk-fixture:3") and not _has_id(ids, "reward:junk-fixture:5"), "se conserva la mejor copia y nunca se vende la favorita")
	_check(not _has_id(ids, "reward:junk-fixture:6") and not _has_id(ids, "reward:junk-fixture:7") and not _has_id(ids, "reward:junk-fixture:9") and not _has_id(ids, "reward:junk-fixture:10"), "no se venden piezas únicas, equipadas ni con efectos de afijo")
	_check(not _has_id(ids, "reward:junk-fixture:11") and not _has_id(ids, "reward:junk-fixture:12") and not _has_id(ids, "reward:junk-fixture:13") and not _has_id(ids, "reward:junk-fixture:14") and not _has_id(ids, "reward:junk-fixture:16"), "no se venden piezas sin alternativa, socketed, protegidas ni con mejoras incomparables")
	_check(int(preview.get("proceeds", 0)) == 11, "el preview calcula el total de venta sin redondeos")
	var balance_before: int = int(store.data.get("light", 0))
	var sale_ids: Array[String] = []
	for value: Variant in ids:
		sale_ids.append(str(value))
	var sale: Dictionary = store.sell_junk_items(sale_ids, "junk-batch-1")
	var after_sale: Dictionary = store.data.duplicate(true)
	_check(bool(sale.get("accepted", false)) and int(sale.get("proceeds", 0)) == 11 and int(sale.get("total_light", 0)) == balance_before + 11, "la venta agrupada acredita un solo total")
	_check((store.data["items"]["inventory"] as Array).size() == (fixture_profile["items"]["inventory"] as Array).size() - 5, "el lote elimina todas sus piezas de forma atómica")
	var replay: Dictionary = store.sell_junk_items(sale_ids, "junk-batch-1")
	_check(bool(replay.get("accepted", false)) and bool(replay.get("duplicate", false)) and int(replay.get("total_light", 0)) == int(after_sale["light"]) and store.data == after_sale, "repetir el recibo devuelve el resultado antes de volver a buscar la propiedad")
	var conflict_ids: Array[String] = sale_ids.duplicate()
	conflict_ids.append("otro-id")
	var conflict: Dictionary = store.sell_junk_items(conflict_ids, "junk-batch-1")
	_check(not bool(conflict.get("accepted", false)) and str(conflict.get("reason", "")) == "transaction_conflict" and store.data == after_sale, "reutilizar el recibo con otra selección se rechaza sin cambios")

	var rare_store: Variant = ExpeditionStore.new(fixture_dir.path_join("rare-junk.json"))
	for index: int in range(rare_store.item_catalog["definitions"].size()):
		if str(rare_store.item_catalog["definitions"][index].get("id", "")) == "senda_bond_all":
			rare_store.item_catalog["definitions"][index]["rarity"] = "rare"
	var rare_model: RefCounted = ItemInventoryScript.new(rare_store.item_catalog, rare_store.data["items"])
	var rare_grant: Dictionary = rare_model.call("add_loot", "rare-fixture", {"run_id": "rare-fixture-run", "items": [{"definition_id": "senda_bond_all"}, {"definition_id": "senda_bond_all"}]})
	_check(bool(rare_grant.get("accepted", false)), "crea una pareja de control de rareza alta")
	rare_store.data["items"] = rare_model.call("export_state")
	_check(rare_store.preview_junk_sale().get("ids", []).is_empty(), "una rareza alta nunca entra en la lista de chatarra")


func _test_stale_sale_and_failed_commit() -> void:
	var stale_store: Variant = ExpeditionStore.new(fixture_dir.path_join("stale-sale.json"))
	_check(_add_loot(stale_store, "stale-fixture", [{"definition_id": "senda_bond_all"}, {"definition_id": "senda_bond_all"}]), "prepara una venta para probar el estado obsoleto")
	var stale_preview: Dictionary = stale_store.preview_junk_sale()
	var stale_ids: Array[String] = []
	for id: Variant in stale_preview.get("ids", []):
		stale_ids.append(str(id))
	var changed: Dictionary = stale_store.data.duplicate(true)
	_set_item_property(changed["items"], stale_ids[0], "favorite", true)
	_check(stale_store.call("_commit", changed), "guarda un cambio de protección entre preview y confirmación")
	var stale_sale: Dictionary = stale_store.sell_junk_items(stale_ids, "stale-sale-tx")
	_check(not bool(stale_sale.get("accepted", false)) and str(stale_sale.get("reason", "")) == "item_not_sellable" and stale_store.item_instance(stale_ids[0]).has("favorite"), "se revalida la selección y se conserva una pieza protegida después del preview")

	var fail_path: String = fixture_dir.path_join("missing").path_join("blocked-sale.json")
	var failed_store: Variant = ExpeditionStore.new(fail_path)
	var failed_model: RefCounted = ItemInventoryScript.new(failed_store.item_catalog, failed_store.data["items"])
	var failed_grant: Dictionary = failed_model.call("add_loot", "failed-sale-fixture", {"run_id": "failed-sale-run", "items": [{"definition_id": "senda_bond_all"}, {"definition_id": "senda_bond_all"}]})
	_check(bool(failed_grant.get("accepted", false)), "prepara duplicados para un commit fallido")
	failed_store.data["items"] = failed_model.call("export_state")
	var before_failure: Dictionary = failed_store.data.duplicate(true)
	var failed_preview: Dictionary = failed_store.preview_junk_sale()
	var failed_ids: Array[String] = []
	for id: Variant in failed_preview.get("ids", []):
		failed_ids.append(str(id))
	var failed_sale: Dictionary = failed_store.sell_junk_items(failed_ids, "failed-sale-tx")
	_check(not bool(failed_sale.get("accepted", false)) and str(failed_sale.get("reason", "")) == "save_failed", "un error de guardado rechaza el lote")
	_check(failed_store.data == before_failure and failed_store.item_instance(failed_ids[0]).size() > 0, "el lote fallido no cambia luz, inventario ni recibos en memoria")


func _test_market_purchase_and_refresh() -> void:
	var store: Variant = ExpeditionStore.new(fixture_dir.path_join("market.json"))
	var offers: Array[Dictionary] = store.market_offers()
	var first: Dictionary = offers[0]
	var first_offer_id: String = str(first.get("offer_id", ""))
	var purchase_balance_before: int = int(store.data.get("light", 0))
	var purchase: Dictionary = store.purchase_market_offer(first_offer_id, "market-purchase-1")
	_check(bool(purchase.get("accepted", false)) and not bool(purchase.get("duplicate", true)), "la oferta disponible se compra una vez")
	_check(int(purchase.get("total_light", -1)) == purchase_balance_before - int(first.get("price", 0)) and store.item_instance(str(purchase.get("instance_id", ""))).size() > 0, "la compra descuenta el precio y agrega la pieza al mismo guardado")
	var purchase_state: Dictionary = store.data.duplicate(true)
	var purchase_replay: Dictionary = store.purchase_market_offer(first_offer_id, "market-purchase-1")
	_check(bool(purchase_replay.get("accepted", false)) and bool(purchase_replay.get("duplicate", false)) and store.data == purchase_state, "repetir la compra devuelve el recibo sin descontar ni duplicar")
	var reused_tx: Dictionary = store.purchase_market_offer(str(offers[1].get("offer_id", "")), "market-purchase-1")
	_check(not bool(reused_tx.get("accepted", false)) and str(reused_tx.get("reason", "")) == "transaction_conflict", "una transacción de compra no se reutiliza con otra oferta")
	var same_offer: Dictionary = store.purchase_market_offer(first_offer_id, "market-purchase-2")
	_check(not bool(same_offer.get("accepted", false)) and str(same_offer.get("reason", "")) == "offer_already_purchased", "cada oferta solo puede comprarse una vez por ciclo")
	_check(bool(store.market_offers()[0].get("purchased", false)), "el estado comprado aparece en la lectura del mercado")
	var locked_refresh: Dictionary = store.refresh_market("market-refresh-locked")
	_check(not bool(locked_refresh.get("accepted", false)) and str(locked_refresh.get("reason", "")) == "requires_completed_defense", "sin una nueva defensa el mercado no puede renovarse")

	var result: Dictionary = {"won": true, "completed_waves": 3, "deployed_heroes": ["archer", "mage"], "seed": 22, "sanctuary_id": "glade"}
	var awarded: Dictionary = store.award_run_result("market-run-1", result)
	_check(bool(awarded.get("accepted", false)) and int(store.data["market"].get("refresh_credits", -1)) == 1, "una defensa nueva y guardada concede exactamente un refresh")
	var run_repeat: Dictionary = store.award_run_result("market-run-1", result)
	_check(not bool(run_repeat.get("accepted", false)) and bool(run_repeat.get("already_claimed", false)) and int(store.data["market"].get("refresh_credits", -1)) == 1, "repetir la misma defensa no regala otro refresh")
	var before_refresh: Array[Dictionary] = store.market_offers()
	var refresh: Dictionary = store.refresh_market("market-refresh-1")
	var after_refresh: Array[Dictionary] = store.market_offers()
	_check(bool(refresh.get("accepted", false)) and not bool(refresh.get("duplicate", true)) and after_refresh[0].get("offer_id") != before_refresh[0].get("offer_id"), "un crédito rota determinísticamente las cuatro ofertas")
	_check(int(store.data["market"].get("refresh_credits", -1)) == 0 and after_refresh.all(func(offer: Dictionary) -> bool: return not bool(offer.get("purchased", false))), "el refresh consume un crédito y reinicia las compras del ciclo")
	var refresh_state: Dictionary = store.data.duplicate(true)
	var refresh_replay: Dictionary = store.refresh_market("market-refresh-1")
	_check(bool(refresh_replay.get("accepted", false)) and bool(refresh_replay.get("duplicate", false)) and store.data == refresh_state, "repetir el refresh no consume un crédito adicional")
	var still_locked: Dictionary = store.refresh_market("market-refresh-2")
	_check(not bool(still_locked.get("accepted", false)) and str(still_locked.get("reason", "")) == "requires_completed_defense", "no hay reroll libre después de consumir el crédito")
	var reloaded: Variant = ExpeditionStore.new(fixture_dir.path_join("market.json"))
	_check(reloaded.market_offers() == after_refresh, "las cuatro ofertas y sus precios persisten al recargar")
	var persisted_market: Dictionary = reloaded.data.get("market", {})
	_check(persisted_market.get("transactions", {}).has("market-purchase-1") and persisted_market.get("transactions", {}).has("market-refresh-1") and int(persisted_market.get("cycle", -1)) == 1 and int(persisted_market.get("refresh_credits", -1)) == 0, "compras, refresh y recibos persisten al recargar")
	_check(int(reloaded.data.get("light", -1)) == int(refresh_state.get("light", -2)) and reloaded.item_instance(str(purchase.get("instance_id", ""))).size() > 0, "el saldo y la pieza comprada persisten al recargar")

	var poor: Variant = ExpeditionStore.new(fixture_dir.path_join("poor-market.json"))
	var poor_state: Dictionary = poor.data.duplicate(true)
	poor.data["light"] = 0
	var poor_before: Dictionary = poor.data.duplicate(true)
	var poor_purchase: Dictionary = poor.purchase_market_offer(str(poor.market_offers()[0].get("offer_id", "")), "poor-purchase")
	_check(not bool(poor_purchase.get("accepted", false)) and str(poor_purchase.get("reason", "")) == "insufficient_light" and poor.data == poor_before and poor_before != poor_state, "fondos insuficientes rechazan la compra sin consumir la oferta")

	var second_award: Dictionary = store.award_run_result("market-run-2", {"won": false, "completed_waves": 1, "deployed_heroes": ["archer", "mage"], "seed": 23, "sanctuary_id": "glade"})
	var second_refresh: Dictionary = store.refresh_market("market-refresh-3")
	_check(bool(second_award.get("accepted", false)) and bool(second_refresh.get("accepted", false)) and int(store.data["market"].get("refresh_credits", -1)) == 0, "cada defensa nueva habilita solo su propio refresh")


func _test_failed_market_commit() -> void:
	var path: String = fixture_dir.path_join("missing").path_join("blocked-market.json")
	var store: Variant = ExpeditionStore.new(path)
	var before: Dictionary = store.data.duplicate(true)
	var offer: Dictionary = store.market_offers()[0]
	var purchase: Dictionary = store.purchase_market_offer(str(offer.get("offer_id", "")), "failed-market-purchase")
	_check(not bool(purchase.get("accepted", false)) and str(purchase.get("reason", "")) == "save_failed", "una compra sin commit se revierte")
	_check(store.data == before and store.item_inventory_state() == before["items"], "el rollback de mercado conserva saldo, piezas y oferta")


func _add_loot(store: Variant, reward_id: String, entries: Array[Dictionary]) -> bool:
	var model: RefCounted = ItemInventoryScript.new(store.item_catalog, store.data.get("items", {}))
	var result: Dictionary = model.call("add_loot", reward_id, {"run_id": reward_id + "-run", "items": entries})
	if not bool(result.get("accepted", false)):
		return false
	var next: Dictionary = store.data.duplicate(true)
	next["items"] = model.call("export_state")
	return bool(store.call("_commit", next))


func _has_id(ids: Array, expected: String) -> bool:
	for id: Variant in ids:
		if str(id) == expected:
			return true
	return false


func _set_item_property(state: Dictionary, instance_id: String, key: String, value: Variant) -> void:
	var inventory: Array = state.get("inventory", [])
	for index: int in range(inventory.size()):
		if str(inventory[index].get("instance_id", "")) == instance_id:
			var changed: Dictionary = inventory[index].duplicate(true)
			changed[key] = value
			inventory[index] = changed
			state["inventory"] = inventory
			return


func _remove_fixture_files() -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(fixture_dir)
	for file_name: String in DirAccess.get_files_at(absolute_dir):
		DirAccess.remove_absolute(absolute_dir.path_join(file_name))
	DirAccess.remove_absolute(absolute_dir)
