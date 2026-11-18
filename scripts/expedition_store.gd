extends RefCounted

const L10nScript = preload("res://scripts/l10n.gd")
## Fuente única de luz, equipo, historial y recompensas persistentes.
## Las migraciones guardan recibos y conservan intactos sus archivos de origen.

const ItemInventoryScript = preload("res://scripts/item_inventory.gd")
const Forge16Script = preload("res://scripts/forge16.gd")
const TreeProgressionScript = preload("res://scripts/tree_progression16.gd")
const LootTablesScript = preload("res://scripts/data/loot_tables.gd")
const SCHEMA_VERSION: int = 4
const ITEMS_SCHEMA_VERSION: int = 3
const LEGACY_SCHEMA_VERSION: int = 1
const PREVIOUS_SCHEMA_VERSION: int = 2
const LOOT_STATE_VERSION: int = 1
const STARTING_LIGHT: int = 30
const VICTORY_LIGHT: int = 15
const MAX_SAFE_INTEGER: int = 9007199254740991
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const SANCTUARY_IDS: Array[String] = ["glade", "autumn"]
const DEFAULT_SANCTUARY_ID: String = "glade"
const COLLECTION_MILESTONES := {"3": 5, "6": 10, "9": 15, "12": 20}
const RUN_ID_MAX_LENGTH: int = 96
const MARKET_STATE_VERSION: int = 1
const MARKET_OFFER_COUNT: int = 4
const MARKET_MIN_PRICE: int = 6
const MARKET_DEAL_EVERY_CYCLES: int = 3
const MARKET_DEAL_DISCOUNT_PERCENT: int = 50
const HUB_STATE_VERSION: int = 1
const DIFFICULTIES: Array[String] = ["calma", "marcha", "asedio"]
const DIFFICULTY_DEFAULT: String = "marcha"
const KIT_SLOT_COUNT: int = 3
const HISTORY_LIMIT: int = 10
const HUB_SETTINGS_DEFAULTS: Dictionary = {"muted": false, "reduced_motion": false, "high_contrast": false, "sfx_volume": 80, "language": "es", "experimental_combat_29": false}

var save_path: String
var data: Dictionary = {}
var item_catalog: Dictionary = {}
var gem_catalog: Dictionary = {}
var forge_recipe_catalog: Dictionary = {}
var forge_catalog_valid: bool = false
var last_error: String = ""
var read_only: bool = false
var migration_pending: bool = false
var migration_source_path: String = ""
var _recovered_backup: bool = false

func _init(path: String = "user://expedition_profile.json") -> void:
	save_path = path
	var parsed_catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	item_catalog = parsed_catalog if parsed_catalog is Dictionary else {}
	var parsed_gems: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/gems.json"))
	gem_catalog = parsed_gems if parsed_gems is Dictionary else {}
	var parsed_recipes: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/forge_recipes.json"))
	forge_recipe_catalog = parsed_recipes if parsed_recipes is Dictionary else {}
	var forge_engine: RefCounted = _new_forge_engine()
	forge_catalog_valid = bool(forge_engine.get("catalog_valid"))
	data = default_profile()
	load_profile()

func default_profile() -> Dictionary:
	var item_model: RefCounted = _new_item_inventory()
	var item_state: Dictionary = item_model.call("export_state")
	return {
		"version": SCHEMA_VERSION,
		"light": STARTING_LIGHT,
		"items": item_state,
		"completed_runs": [],
		"history": [],
		"attempts": 0,
		"victories": 0,
		"migration_sources": [],
		"legacy_progress": [],
		"sanctuary_progress": _default_sanctuary_progress(),
		"tree_progress": {"ranks": {}, "receipts": {}},
		"collection": _collection_for_items(item_state),
		"market": _default_market_state(),
		"loot": _default_loot_state(),
		"hub": _default_hub_state()
	}


func _default_loot_state() -> Dictionary:
	return {"version": LOOT_STATE_VERSION, "drops_awarded": 0}


func _default_hub_state() -> Dictionary:
	return {"version": HUB_STATE_VERSION, "difficulty": DIFFICULTY_DEFAULT, "hints": {}, "kits": [], "settings": HUB_SETTINGS_DEFAULTS.duplicate(true)}


func _valid_hub_state(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var hub: Dictionary = value
	if not _is_integer(hub.get("version")) or int(hub["version"]) != HUB_STATE_VERSION:
		return false
	if str(hub.get("difficulty", "")) not in DIFFICULTIES:
		return false
	var hints: Variant = hub.get("hints", {})
	if not hints is Dictionary:
		return false
	for key: Variant in (hints as Dictionary).keys():
		if not key is String or not (hints as Dictionary)[key] is bool:
			return false
	var kits: Variant = hub.get("kits", [])
	if not kits is Array or (kits as Array).size() > KIT_SLOT_COUNT:
		return false
	for entry: Variant in kits:
		if entry is Dictionary and not (entry as Dictionary).is_empty():
			if not (entry as Dictionary).get("team") is Array:
				return false
			if not (entry as Dictionary).get("equipment") is Dictionary:
				return false
	if hub.has("settings"):
		var settings: Variant = hub.get("settings")
		if not settings is Dictionary:
			return false
		for key: Variant in (settings as Dictionary).keys():
			if not HUB_SETTINGS_DEFAULTS.has(key):
				return false
			var example: Variant = HUB_SETTINGS_DEFAULTS[key]
			if typeof(example) == TYPE_BOOL and not (settings as Dictionary)[key] is bool:
				return false
			if typeof(example) == TYPE_INT:
				if not _is_integer((settings as Dictionary)[key]):
					return false
				var volume: int = int((settings as Dictionary)[key])
				if volume < 0 or volume > 100:
					return false
			if typeof(example) == TYPE_STRING:
				if not (settings as Dictionary)[key] is String or str((settings as Dictionary)[key]) not in ["es", "en"]:
					return false
	return true

func _default_sanctuary_progress() -> Dictionary:
	return {"selected_id": DEFAULT_SANCTUARY_ID, "unlocked_ids": [DEFAULT_SANCTUARY_ID], "completed_ids": []}


func _valid_loot_state(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var loot: Dictionary = value
	if not _is_integer(loot.get("version")) or int(loot["version"]) != LOOT_STATE_VERSION:
		return false
	if not _is_integer(loot.get("drops_awarded")):
		return false
	return true

func _known_item_definition_ids() -> Dictionary:
	var known: Dictionary = {}
	for definition: Variant in item_catalog.get("definitions", []):
		if definition is Dictionary:
			var definition_id: String = str(definition.get("id", ""))
			if not definition_id.is_empty():
				known[definition_id] = true
	return known

func _collection_for_items(item_state: Dictionary) -> Dictionary:
	var discovered: Array[String] = []
	var known: Dictionary = _known_item_definition_ids()
	for instance: Variant in item_state.get("inventory", []):
		if not instance is Dictionary:
			continue
		var definition_id: String = str(instance.get("definition_id", ""))
		if known.has(definition_id) and definition_id not in discovered:
			discovered.append(definition_id)
	return {"discovered_item_ids": discovered}


func _market_definition_ids_for_cycle(cycle: int) -> Array[String]:
	var eligible: Array[Dictionary] = []
	for value: Variant in item_catalog.get("definitions", []):
		if not value is Dictionary:
			continue
		var definition: Dictionary = value
		var rarity: String = str(definition.get("rarity", ""))
		var sell_value: int = int(definition.get("sell_value", 0))
		var rank: int = int(definition.get("rank_base", 1))
		if rarity not in ["common", "uncommon"] or bool(definition.get("starter", false)) or not bool(definition.get("sellable", true)):
			continue
		if sell_value <= 0 or rank <= 0 or sell_value > MAX_SAFE_INTEGER / rank / 3:
			continue
		if str(definition.get("id", "")).is_empty():
			continue
		eligible.append(definition)
	eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	var result: Array[String] = []
	if eligible.size() < MARKET_OFFER_COUNT:
		return result
	var start: int = posmod(cycle * MARKET_OFFER_COUNT, eligible.size())
	for offset: int in range(MARKET_OFFER_COUNT):
		result.append(str(eligible[posmod(start + offset, eligible.size())].get("id", "")))
	return result


func _default_market_state() -> Dictionary:
	return {
		"version": MARKET_STATE_VERSION,
		"cycle": 0,
		"offer_definition_ids": _market_definition_ids_for_cycle(0),
		"purchased_offer_ids": [],
		"refresh_credits": 0,
		"transactions": {}
	}


func _market_offer_id(cycle: int, definition_id: String) -> String:
	return "market:%d:%s" % [cycle, definition_id]


func _market_state_valid(value: Variant, profile: Dictionary = {}) -> bool:
	if not value is Dictionary:
		return false
	var market: Dictionary = value
	if not _is_integer(market.get("version")) or int(market["version"]) != MARKET_STATE_VERSION:
		return false
	if not _is_integer(market.get("cycle")) or not market.get("offer_definition_ids") is Array:
		return false
	var cycle: int = int(market["cycle"])
	if market["offer_definition_ids"] != _market_definition_ids_for_cycle(cycle) or market["offer_definition_ids"].size() != MARKET_OFFER_COUNT:
		return false
	var current_offer_ids: Dictionary = {}
	for definition_id: String in market["offer_definition_ids"]:
		current_offer_ids[_market_offer_id(cycle, definition_id)] = true
	var purchased: Variant = market.get("purchased_offer_ids")
	if not purchased is Array:
		return false
	var seen_purchases: Dictionary = {}
	for offer_id: Variant in purchased:
		if not offer_id is String or not current_offer_ids.has(str(offer_id)) or seen_purchases.has(offer_id):
			return false
		seen_purchases[offer_id] = true
	if not _is_integer(market.get("refresh_credits")) or not market.get("transactions") is Dictionary:
		return false
	if not profile.is_empty() and int(market["refresh_credits"]) > int(profile.get("attempts", 0)):
		return false
	for tx_id: Variant in market["transactions"].keys():
		if not tx_id is String or str(tx_id).strip_edges().is_empty():
			return false
		var receipt: Variant = market["transactions"][tx_id]
		if not receipt is Dictionary or str(receipt.get("kind", "")) not in ["purchase", "refresh"] or not receipt.get("fingerprint") is String or not receipt.get("result") is Dictionary:
			return false
	return true


func _market_state() -> Dictionary:
	var value: Variant = data.get("market")
	return value.duplicate(true) if value is Dictionary else _default_market_state()


func _market_definition(definition_id: String) -> Dictionary:
	for value: Variant in item_catalog.get("definitions", []):
		if value is Dictionary and str(value.get("id", "")) == definition_id:
			var copy: Dictionary = value.duplicate(true)
			copy["name"] = L10nScript.content("items16", definition_id, "name", str(copy.get("name", "")))
			copy["description"] = L10nScript.content("items16", definition_id, "description", str(copy.get("description", "")))
			return copy
	return {}


func _market_deal_price(base_price: int) -> int:
	var discount: int = clampi(MARKET_DEAL_DISCOUNT_PERCENT, 1, 99)
	var discounted: int = int(floor(float(base_price) * float(100 - discount) / 100.0))
	return maxi(1, discounted)


func _market_price(definition: Dictionary, rank: int) -> int:
	if definition.is_empty() or rank < 1:
		return -1
	var sale_value: int = int(definition.get("sell_value", 0)) * rank
	if sale_value <= 0 or sale_value > MAX_SAFE_INTEGER / 3:
		return -1
	return maxi(MARKET_MIN_PRICE, sale_value * 3)


func market_offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var market: Dictionary = _market_state()
	if not _market_state_valid(market, data) or not market["offer_definition_ids"] is Array:
		return offers
	var purchased: Dictionary = {}
	for offer_id: Variant in market["purchased_offer_ids"]:
		purchased[str(offer_id)] = true
	var cycle: int = int(market["cycle"])
	var deal_active: bool = cycle > 0 and MARKET_DEAL_EVERY_CYCLES > 0 and cycle % MARKET_DEAL_EVERY_CYCLES == 0
	var definition_ids: Array = market["offer_definition_ids"]
	for index: int in range(definition_ids.size()):
		var definition_id: String = str(definition_ids[index])
		var definition: Dictionary = _market_definition(definition_id)
		var rank: int = int(definition.get("rank_base", 1))
		var base_price: int = _market_price(definition, rank)
		if definition.is_empty() or base_price < 0:
			return []
		var is_deal: bool = deal_active and index == 0
		var price: int = _market_deal_price(base_price) if is_deal else base_price
		var offer_id: String = _market_offer_id(cycle, definition_id)
		offers.append({
			"offer_id": offer_id,
			"definition_id": definition_id,
			"name": str(definition.get("name", "Pieza")),
			"price": price,
			"base_price": base_price,
			"deal": is_deal,
			"rank": rank,
			"purchased": purchased.has(offer_id),
			"affordable": int(data.get("light", 0)) >= price,
			"definition": definition
		})
	return offers


func _market_transaction_fingerprint(request: Dictionary) -> String:
	var keys: Array = request.keys()
	keys.sort()
	var canonical: Dictionary = {}
	for key: Variant in keys:
		canonical[str(key)] = request[key]
	return JSON.stringify(canonical)


func _market_replay(market: Dictionary, tx_id: String, kind: String, fingerprint: String) -> Dictionary:
	if tx_id.is_empty():
		return {"accepted": false, "duplicate": false, "changed": false, "reason": "invalid_transaction_id"}
	var transactions: Dictionary = market.get("transactions", {})
	if not transactions.has(tx_id):
		return {}
	var receipt: Dictionary = transactions[tx_id]
	if str(receipt.get("kind", "")) != kind or str(receipt.get("fingerprint", "")) != fingerprint:
		return {"accepted": false, "duplicate": false, "changed": false, "reason": "transaction_conflict"}
	var result: Dictionary = receipt.get("result", {}).duplicate(true)
	result["accepted"] = true
	result["duplicate"] = true
	result["changed"] = false
	result["reason"] = ""
	if result.has("total_light"):
		result["total_light"] = int(data.get("light", 0))
	return result


func _record_market_transaction(market: Dictionary, tx_id: String, kind: String, fingerprint: String, result: Dictionary) -> void:
	market["transactions"][tx_id] = {"kind": kind, "fingerprint": fingerprint, "result": result.duplicate(true)}

func _new_item_inventory(initial_state: Variant = null) -> RefCounted:
	return ItemInventoryScript.new(item_catalog, initial_state)

func _item_state_valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var model: RefCounted = _new_item_inventory(value)
	return bool(model.get("catalog_valid")) and str(model.get("last_error")).is_empty() and model.call("export_state") == value

func _is_integer(value: Variant) -> bool:
	if value is int:
		return value >= 0 and value <= MAX_SAFE_INTEGER
	if value is float:
		return is_finite(value) and value >= 0.0 and value <= float(MAX_SAFE_INTEGER) and floor(value) == value
	return false

func valid_profile(value: Dictionary) -> bool:
	if not _is_integer(value.get("version")) or int(value["version"]) not in [LEGACY_SCHEMA_VERSION, PREVIOUS_SCHEMA_VERSION, ITEMS_SCHEMA_VERSION, SCHEMA_VERSION]:
		return false
	for key: String in ["light", "attempts", "victories"]:
		if not _is_integer(value.get(key)):
			return false
	if int(value["victories"]) > int(value["attempts"]):
		return false
	if not value.get("completed_runs") is Array:
		return false
	var seen_runs: Dictionary = {}
	for run_id: Variant in value["completed_runs"]:
		if not run_id is String or run_id.strip_edges().is_empty() or seen_runs.has(run_id):
			return false
		seen_runs[run_id] = true
	if value.has("history") and not _valid_history(value.get("history")):
		return false
	var version: int = int(value["version"])
	if version < ITEMS_SCHEMA_VERSION:
		if not value.get("owned") is Array or not value.get("equipment") is Dictionary:
			return false
		var owned: Array = value["owned"]
		var legacy_presets: Dictionary = item_catalog.get("legacy_presets", {})
		var seen_gear: Dictionary = {}
		for gear: Variant in owned:
			if not gear is String or not legacy_presets.has(gear) or seen_gear.has(gear):
				return false
			seen_gear[gear] = true
		if not seen_gear.has("balanced"):
			return false
		var legacy_equipment: Dictionary = value["equipment"]
		if legacy_equipment.size() != HEROES.size():
			return false
		for hero: String in HEROES:
			if not legacy_equipment.get(hero) is String or not seen_gear.has(legacy_equipment[hero]):
				return false
		if version == LEGACY_SCHEMA_VERSION and int(value["attempts"]) != seen_runs.size():
			return false
	else:
		if value.has("owned") or value.has("equipment") or not _item_state_valid(value.get("items")):
			return false
	if int(value["attempts"]) < seen_runs.size():
		return false
	if version >= SCHEMA_VERSION and not _valid_loot_state(value.get("loot")):
		return false
	if value.has("sanctuary_progress") and not _valid_sanctuary_progress(value.get("sanctuary_progress")):
		return false
	if value.has("collection") and not _valid_collection(value.get("collection")):
		return false
	if value.has("tree_progress"):
		var tree: Variant = value["tree_progress"]
		if not tree is Dictionary or not tree.get("receipts") is Dictionary or not TreeProgressionScript.new().validate_ranks(tree.get("ranks", {})):
			return false
	if value.has("market") and not _market_state_valid(value.get("market"), value):
		return false
	if value.has("hub") and not _valid_hub_state(value.get("hub")):
		return false
	if version >= PREVIOUS_SCHEMA_VERSION:
		if not _valid_migration_records(value):
			return false
	return true

func _valid_sanctuary_progress(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var selected_id: String = str(value.get("selected_id", ""))
	var unlocked: Variant = value.get("unlocked_ids", [])
	var completed: Variant = value.get("completed_ids", [])
	if selected_id not in SANCTUARY_IDS or not unlocked is Array or not completed is Array:
		return false
	var unlocked_seen: Dictionary = {}
	for sanctuary_value: Variant in unlocked:
		if not sanctuary_value is String or sanctuary_value not in SANCTUARY_IDS or unlocked_seen.has(sanctuary_value):
			return false
		unlocked_seen[sanctuary_value] = true
	if not unlocked_seen.has(DEFAULT_SANCTUARY_ID) or not unlocked_seen.has(selected_id):
		return false
	var completed_seen: Dictionary = {}
	for sanctuary_value: Variant in completed:
		if not sanctuary_value is String or not unlocked_seen.has(sanctuary_value) or completed_seen.has(sanctuary_value):
			return false
		completed_seen[sanctuary_value] = true
	return true

func _valid_collection(value: Variant) -> bool:
	if not value is Dictionary or not value.get("discovered_item_ids", []) is Array:
		return false
	var claimed: Variant = value.get("claimed_milestones", [])
	if not claimed is Array:
		return false
	var claimed_seen: Dictionary = {}
	for milestone: Variant in claimed:
		if not milestone is String or not COLLECTION_MILESTONES.has(milestone) or claimed_seen.has(milestone):
			return false
		claimed_seen[milestone] = true
	var known: Dictionary = _known_item_definition_ids()
	var seen: Dictionary = {}
	for definition_value: Variant in value["discovered_item_ids"]:
		if not definition_value is String or not known.has(definition_value) or seen.has(definition_value):
			return false
		seen[definition_value] = true
	return true

func _valid_migration_records(value: Dictionary) -> bool:
	if not value.get("migration_sources") is Array or not value.get("legacy_progress") is Array:
		return false
	var receipts: Dictionary = {}
	for source: Variant in value["migration_sources"]:
		if not source is String or str(source).strip_edges().is_empty() or receipts.has(source):
			return false
		receipts[source] = true
	var source_records: Dictionary = {}
	for record: Variant in value["legacy_progress"]:
		if not record is Dictionary:
			return false
		var source_id: String = str(record.get("source_id", ""))
		if source_id.is_empty() or not receipts.has(source_id) or source_records.has(source_id):
			return false
		for key: String in ["light", "attempts", "victories"]:
			if not _is_integer(record.get(key)):
				return false
		if int(record["victories"]) > int(record["attempts"]) or not record.get("completed_runs", []) is Array:
			return false
		source_records[source_id] = true
	return true

func _valid_history(value: Variant) -> bool:
	if not value is Array:
		return false
	var history: Array = value
	if history.size() > HISTORY_LIMIT:
		return false
	var seen: Dictionary = {}
	for entry_value: Variant in history:
		if not entry_value is Dictionary:
			return false
		var entry: Dictionary = entry_value
		var run_id: Variant = entry.get("run_id")
		if not run_id is String or not _valid_run_id(run_id) or seen.has(run_id):
			return false
		seen[run_id] = true
		if not entry.get("won") is bool:
			return false
		if str(entry.get("difficulty", "")) not in DIFFICULTIES:
			return false
		if not entry.get("sanctuary_id") is String or str(entry.get("sanctuary_id")) not in SANCTUARY_IDS:
			return false
		if not _is_integer(entry.get("chapter")) or int(entry.get("chapter")) < 1 or int(entry.get("chapter")) > 3:
			return false
		if not _is_integer(entry.get("kills")) or not _is_integer(entry.get("light")) or not _is_integer(entry.get("at")):
			return false
		var elapsed_value: Variant = entry.get("elapsed_s")
		if not (elapsed_value is int or elapsed_value is float):
			return false
		var elapsed: float = float(elapsed_value)
		if not is_finite(elapsed) or elapsed < 0.0 or elapsed > float(MAX_SAFE_INTEGER):
			return false
	return true


func _migrate_profile(value: Dictionary) -> Dictionary:
	var migrated: Dictionary = value.duplicate(true)
	var old_version: int = int(migrated.get("version", -1))
	if old_version < ITEMS_SCHEMA_VERSION:
		var item_model: RefCounted = _new_item_inventory(ItemInventoryScript.new(item_catalog).call("create_empty_state"))
		var item_migration: Dictionary = item_model.call("import_legacy_equipment", migrated.get("equipment", {}), migrated.get("owned", []), "expedition:v%d" % old_version)
		if not bool(item_migration.get("accepted", false)):
			return {}
		migrated["items"] = item_model.call("export_state")
		migrated.erase("owned")
		migrated.erase("equipment")
		migrated["sanctuary_progress"] = _default_sanctuary_progress()
		migrated["collection"] = _collection_for_items(migrated.get("items", {}))
		if old_version == LEGACY_SCHEMA_VERSION:
			migrated["migration_sources"] = []
			migrated["legacy_progress"] = []
	if not migrated.has("sanctuary_progress"):
		migrated["sanctuary_progress"] = _default_sanctuary_progress()
	if not migrated.has("collection"):
		migrated["collection"] = _collection_for_items(migrated.get("items", {}))
	if not migrated.has("market"):
		migrated["market"] = _default_market_state()
	if not migrated.has("tree_progress"):
		migrated["tree_progress"] = {"ranks": {}, "receipts": {}}
	if not migrated.has("loot"):
		migrated["loot"] = _default_loot_state()
	if not migrated.has("hub") or not _valid_hub_state(migrated.get("hub")):
		migrated["hub"] = _default_hub_state()
	else:
		migrated["hub"] = _normalize_hub_state((migrated["hub"] as Dictionary).duplicate(true))
	if not migrated.get("history") is Array or not _valid_history(migrated.get("history")):
		migrated["history"] = []
	migrated["version"] = SCHEMA_VERSION
	return migrated

func load_profile() -> bool:
	read_only = false
	migration_pending = false
	migration_source_path = ""
	_recovered_backup = false
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".bak"):
		last_error = ""
		_recover_pending_reward()
		return true
	for candidate: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var file: FileAccess = FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var parser: JSON = JSON.new()
		var parse_error: Error = parser.parse(file.get_as_text())
		file.close()
		if parse_error != OK or not parser.data is Dictionary:
			continue
		var version: int = int(parser.data.get("version", -1))
		if version > SCHEMA_VERSION:
			# A future save is protected; an older backup must not replace it.
			read_only = true
			last_error = "Este progreso pertenece a una versión más nueva. Se conservó intacto en solo lectura."
			return false
		if not valid_profile(parser.data):
			continue
		var migrated_data: Dictionary = _migrate_profile(parser.data)
		if migrated_data.is_empty() or not valid_profile(migrated_data):
			read_only = true
			last_error = "No se pudo adaptar el equipo anterior. Conservamos los archivos; el refugio se abrió protegido."
			return false
		data = migrated_data
		migration_pending = version < SCHEMA_VERSION
		migration_source_path = candidate if migration_pending else ""
		_recovered_backup = candidate == save_path + ".bak"
		last_error = "Se recuperó la copia de seguridad de la expedición." if _recovered_backup else ""
		_recover_pending_reward()
		return true
	read_only = true
	last_error = "No se pudo leer la expedición. Conservamos los archivos; las compras y recompensas están suspendidas."
	return false

func finalize_migration() -> bool:
	if not migration_pending:
		return true
	return _commit(data.duplicate(true))

func _pending_reward_path() -> String:
	return save_path + ".pending_reward.json"

func _write_pending_reward(run_id: String, result: Dictionary) -> bool:
	var pending_path: String = _pending_reward_path()
	if FileAccess.file_exists(pending_path):
		var existing_file: FileAccess = FileAccess.open(pending_path, FileAccess.READ)
		if existing_file != null:
			var existing: Variant = JSON.parse_string(existing_file.get_as_text())
			existing_file.close()
			if existing is Dictionary and str(existing.get("run_id", "")) == run_id:
				if existing.get("result", {}) == result:
					return true
				last_error = "La recompensa pendiente de esta partida no coincide con el resultado actual; se conservó la primera copia."
				return false
			if not _pending_payload_usable(existing):
				# Un diario dañado no puede bloquear todas las recompensas futuras.
				if not _quarantine_pending_reward("dañada"):
					return false
			else:
				last_error = "Hay otra recompensa pendiente; no se reemplazó."
				return false
	var temporary_path: String = pending_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo proteger la recompensa antes de guardarla."
		return false
	file.store_string(JSON.stringify({"run_id": run_id, "result": result}, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		last_error = "No se pudo completar la copia de la recompensa pendiente."
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(pending_path)) != OK:
		last_error = "No se pudo registrar la recompensa pendiente."
		return false
	return true

func _pending_payload_usable(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var pending: Dictionary = value
	if str(pending.get("run_id", "")).is_empty():
		return false
	return pending.get("result", null) is Dictionary

func _quarantine_pending_reward(reason: String) -> bool:
	var pending_path: String = _pending_reward_path()
	if not FileAccess.file_exists(pending_path):
		return true
	var quarantine_path: String = pending_path + ".corrupt-" + str(Time.get_ticks_usec())
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(pending_path), ProjectSettings.globalize_path(quarantine_path)) != OK:
		last_error = "No se pudo apartar una recompensa pendiente %s; se conservó sin aplicar." % reason
		return false
	last_error = "Se apartó una recompensa pendiente %s; el archivo quedó conservado sin aplicarse." % reason
	return true

func _clear_pending_reward(expected_run_id: String = "") -> void:
	var pending_path: String = _pending_reward_path()
	if not FileAccess.file_exists(pending_path):
		return
	var file: FileAccess = FileAccess.open(pending_path, FileAccess.READ)
	if file == null:
		return
	var pending: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not pending is Dictionary:
		return
	if not expected_run_id.is_empty() and str(pending.get("run_id", "")) != expected_run_id:
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pending_path))

func _recover_pending_reward() -> bool:
	var pending_path: String = _pending_reward_path()
	if not FileAccess.file_exists(pending_path):
		return true
	var file: FileAccess = FileAccess.open(pending_path, FileAccess.READ)
	if file == null:
		last_error = "Hay una recompensa pendiente que no se pudo leer; el archivo se conservó."
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not _pending_payload_usable(parsed):
		# Se conserva el archivo apartado: no se puede aplicar, pero tampoco debe
		# impedir que las siguientes partidas guarden su recompensa.
		_quarantine_pending_reward("dañada")
		return false
	var run_id: String = str(parsed.get("run_id", ""))
	var response: Dictionary = award_run_result(run_id, parsed.get("result", {}))
	if bool(response.get("accepted", false)) or bool(response.get("already_claimed", false)):
		_clear_pending_reward(run_id)
		last_error = ""
		return true
	return false

func _commit(next_data: Dictionary) -> bool:
	if read_only:
		last_error = "El progreso está protegido por un error de lectura; no aplicamos cambios."
		return false
	if not valid_profile(next_data):
		last_error = "El cambio de expedición no es válido."
		return false
	var temporary: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo guardar la expedición; no aplicamos el cambio."
		return false
	file.store_string(JSON.stringify(next_data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		last_error = "No se pudo completar el guardado; no aplicamos el cambio."
		return false
	var target: String = ProjectSettings.globalize_path(save_path)
	if migration_pending and not migration_source_path.is_empty():
		var old_version: int = LEGACY_SCHEMA_VERSION
		var source_file: FileAccess = FileAccess.open(migration_source_path, FileAccess.READ)
		if source_file != null:
			var source_data: Variant = JSON.parse_string(source_file.get_as_text())
			source_file.close()
			if source_data is Dictionary:
				old_version = int(source_data.get("version", LEGACY_SCHEMA_VERSION))
		var archive_path: String = save_path + ".legacy-v%d" % old_version
		if not FileAccess.file_exists(archive_path):
			var archive_error: Error = DirAccess.copy_absolute(ProjectSettings.globalize_path(migration_source_path), ProjectSettings.globalize_path(archive_path))
			if archive_error != OK:
				last_error = "No se pudo preservar el perfil anterior; se canceló la migración guardada."
				return false
	if FileAccess.file_exists(save_path):
		var backup_path: String = target + ".corrupt-" + str(Time.get_ticks_usec()) if _recovered_backup else target + ".bak"
		if DirAccess.copy_absolute(target, backup_path) != OK:
			last_error = "No se pudo preservar el progreso anterior; no aplicamos el cambio."
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), target) != OK:
		last_error = "No se pudo reemplazar el progreso; no aplicamos el cambio."
		return false
	data = next_data.duplicate(true)
	migration_pending = false
	migration_source_path = ""
	_recovered_backup = false
	last_error = ""
	return true

func migrate_legacy_profile(source_id: String, source_profile: Dictionary) -> bool:
	if source_id.strip_edges().is_empty():
		last_error = "La fuente de migración no tiene identificador."
		return false
	if source_id in data.get("migration_sources", []):
		last_error = ""
		return true
	if read_only:
		last_error = "La expedición está en solo lectura; se conservó el perfil anterior sin importarlo."
		return false
	var source_light: int = int(source_profile.get("light", 0))
	var source_attempts: int = int(source_profile.get("attempts", 0))
	var source_victories: int = int(source_profile.get("victories", 0))
	var raw_runs: Variant = source_profile.get("completed_runs", [])
	if source_light < 0 or source_attempts < 0 or source_victories < 0 or source_victories > source_attempts or not raw_runs is Array:
		last_error = "El progreso anterior no cumple el contrato de migración."
		return false
	if int(data["light"]) > MAX_SAFE_INTEGER - source_light:
		last_error = "El saldo combinado superaría el límite de guardado; no se importó."
		return false
	var source_runs: Array[String] = []
	for raw_id: Variant in raw_runs:
		var run_id: String = str(raw_id).strip_edges()
		if run_id.is_empty():
			continue
		if run_id not in source_runs:
			source_runs.append(run_id)
	var next: Dictionary = data.duplicate(true)
	var completed: Array = next["completed_runs"].duplicate()
	var overlap_count: int = 0
	var added_runs: int = 0
	for run_id: String in source_runs:
		if run_id in completed:
			overlap_count += 1
		else:
			completed.append(run_id)
			added_runs += 1
	var source_attempts_total: int = maxi(source_attempts, source_runs.size())
	var unattributed_attempts: int = maxi(0, source_attempts_total - source_runs.size())
	var added_attempts: int = added_runs + unattributed_attempts
	var added_victories: int = maxi(0, source_victories - mini(source_victories, overlap_count))
	if int(next["attempts"]) > MAX_SAFE_INTEGER - added_attempts or int(next["victories"]) > MAX_SAFE_INTEGER - added_victories:
		last_error = "El historial combinado superaría el límite de guardado; no se importó."
		return false
	next["light"] = int(next["light"]) + source_light
	next["completed_runs"] = completed
	next["attempts"] = int(next["attempts"]) + added_attempts
	next["victories"] = mini(int(next["attempts"]), int(next["victories"]) + added_victories)
	next["migration_sources"].append(source_id)
	next["legacy_progress"].append({
		"source_id": source_id,
		"light": source_light,
		"attempts": source_attempts_total,
		"victories": source_victories,
		"completed_runs": source_runs.duplicate()
	})
	return _commit(next)

func item_inventory_state() -> Dictionary:
	return data.get("items", {}).duplicate(true)

func gem_inventory() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw_gems: Variant = data.get("items", {}).get("gems", [])
	if not raw_gems is Array:
		return result
	for gem: Variant in raw_gems:
		if gem is Dictionary:
			result.append(gem.duplicate(true))
	return result

func available_gems() -> Array[Dictionary]:
	if not forge_catalog_valid:
		return []
	var inventory: RefCounted = _new_item_inventory(data.get("items", {}))
	var forge: RefCounted = _new_forge_engine()
	return forge.call("list_gems", inventory)

func gem_definitions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw_definitions: Variant = gem_catalog.get("definitions", [])
	if not raw_definitions is Array:
		return result
	for definition: Variant in raw_definitions:
		if definition is Dictionary:
			var copy: Dictionary = definition.duplicate(true)
			var gem_id: String = str(copy.get("id", ""))
			copy["name"] = L10nScript.content("gems", gem_id, "name", str(copy.get("name", "")))
			copy["description"] = L10nScript.content("gems", gem_id, "description", str(copy.get("description", "")))
			result.append(copy)
	return result

func gem_definition(definition_id: String) -> Dictionary:
	for definition: Dictionary in gem_definitions():
		if str(definition.get("id", "")) == definition_id:
			return definition
	return {}

func socketed_gem_instance_id(hero_id: String) -> String:
	var sockets: Variant = data.get("items", {}).get("gem_sockets", {})
	if not sockets is Dictionary:
		return ""
	return str(sockets.get(hero_id, ""))

func socketed_gem(hero_id: String) -> Dictionary:
	var instance_id: String = socketed_gem_instance_id(hero_id)
	if instance_id.is_empty():
		return {}
	for gem: Dictionary in gem_inventory():
		if str(gem.get("instance_id", "")) == instance_id:
			var definition: Dictionary = gem_definition(str(gem.get("definition_id", "")))
			return {"instance": gem, "definition": definition} if not definition.is_empty() else {}
	return {}

func _new_forge_engine() -> RefCounted:
	return Forge16Script.new(gem_catalog, forge_recipe_catalog)

func _forge_unavailable() -> Dictionary:
	return {"accepted": false, "reason": "catalog_unavailable", "changed": false}

func _forge_preview(method: String, arguments: Array) -> Dictionary:
	if not forge_catalog_valid:
		last_error = "La forja no está disponible; tu inventario se conservó intacto."
		return _forge_unavailable()
	var inventory: RefCounted = _new_item_inventory(data.get("items", {}))
	var forge: RefCounted = _new_forge_engine()
	var raw_response: Variant = forge.callv(method, [inventory] + arguments)
	if not raw_response is Dictionary:
		last_error = "No se pudo preparar la vista previa de la forja."
		return {"accepted": false, "reason": "invalid_preview", "changed": false}
	var response: Dictionary = raw_response
	if not bool(response.get("accepted", false)):
		last_error = _forge_error_message(str(response.get("reason", "invalid_action")))
	else:
		last_error = ""
		if response.has("cost_light"):
			var can_afford: bool = int(data.get("light", 0)) >= int(response.get("cost_light", 0))
			response["can_afford"] = can_afford
			if str(response.get("action", "")) == "fusion":
				response["ready_to_confirm"] = can_afford
		response["total_light"] = int(data.get("light", 0))
	return response

func _forge_transaction(method: String, arguments: Array) -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se aplicó la acción de forja."
		return {"accepted": false, "reason": "read_only", "changed": false}
	if not forge_catalog_valid:
		last_error = "La forja no está disponible; tu inventario se conservó intacto."
		return _forge_unavailable()
	var inventory: RefCounted = _new_item_inventory(data.get("items", {}))
	var forge: RefCounted = _new_forge_engine()
	var raw_response: Variant = forge.callv(method, [inventory] + arguments)
	if not raw_response is Dictionary:
		last_error = "No se pudo preparar la acción de forja."
		return {"accepted": false, "reason": "invalid_action", "changed": false}
	var response: Dictionary = raw_response
	if not bool(response.get("accepted", false)):
		last_error = _forge_error_message(str(response.get("reason", "invalid_action")))
		return response
	if bool(response.get("duplicate", false)):
		last_error = ""
		response["total_light"] = int(data["light"])
		return response
	var light_delta_value: Variant = response.get("light_delta", 0)
	if not (light_delta_value is int or light_delta_value is float) or not is_finite(float(light_delta_value)) or floor(float(light_delta_value)) != float(light_delta_value):
		last_error = "La forja devolvió un costo inválido; no se guardó ningún cambio."
		return {"accepted": false, "reason": "invalid_cost", "changed": false}
	var light_delta: int = int(light_delta_value)
	var old_light: int = int(data["light"])
	if light_delta < 0 and old_light < -light_delta:
		last_error = "No tienes suficiente luz; no se aplicó ningún cambio."
		return {"accepted": false, "reason": "insufficient_light", "changed": false}
	if light_delta > 0 and old_light > MAX_SAFE_INTEGER - light_delta:
		last_error = "El saldo alcanzó su límite; no se aplicó ningún cambio."
		return {"accepted": false, "reason": "light_limit", "changed": false}
	var next: Dictionary = data.duplicate(true)
	next["items"] = inventory.call("export_state")
	next["light"] = old_light + light_delta
	if not _commit(next):
		response["accepted"] = false
		response["reason"] = "save_failed"
		response["changed"] = false
		return response
	last_error = ""
	response["total_light"] = int(data["light"])
	return response

func _forge_error_message(reason: String) -> String:
	match reason:
		"gem_not_owned", "item_not_owned": return "Esa gema o pieza ya no está en el inventario."
		"invalid_gem_selection", "fusion_requires_three_gems": return "Elige tres gemas compatibles para fusionar."
		"gems_must_match": return "La fusión requiere gemas de la misma familia y rango."
		"gem_at_max_rank", "max_upgrade_level": return "La pieza ya alcanzó el nivel máximo."
		"gem_equipped": return "Retira la gema del guardián antes de fusionarla."
		"gem_already_socketed": return "Retira la gema del otro guardián antes de engastarla aquí."
		"socket_empty": return "No hay una gema engastada en este guardián."
		"invalid_socket": return "No se reconoce este guardián o ranura de gema."
		"invalid_reforge_option", "no_reforgeable_affix", "invalid_reforge_options": return "Elige una alternativa disponible para reforjar."
		"insufficient_light": return "No tienes suficiente luz para esta acción."
		"transaction_conflict": return "Esta acción ya se registró con otros datos."
		"transaction_id", "invalid_transaction_id": return "No se pudo identificar esta acción."
		"legacy_item": return "El equipo legado se conserva, pero no se puede alterar en la forja."
		"invalid_catalog", "invalid_gem_state": return "No se pudo validar el catálogo de forja o las gemas."
		"unsupported_primary_effect": return "Esta pieza no tiene un efecto compatible con la mejora."
		_: return "No se pudo aplicar la acción de forja."

func preview_gem_fusion(gem_ids: Array, transaction_id: String = "") -> Dictionary:
	return _forge_preview("preview_fusion", [gem_ids, transaction_id])

func fuse_gems(gem_ids: Array, transaction_id: String) -> Dictionary:
	return _forge_transaction("fuse_gems", [gem_ids, transaction_id])

func preview_gem_socket(hero_id: String, gem_id: String) -> Dictionary:
	return _forge_preview("preview_socket", [hero_id, gem_id])

func socket_gem(hero_id: String, gem_id: String, transaction_id: String) -> Dictionary:
	return _forge_transaction("socket_gem", [hero_id, gem_id, transaction_id])

func preview_gem_unsocket(hero_id: String) -> Dictionary:
	return _forge_preview("preview_unsocket", [hero_id])

func unsocket_gem(hero_id: String, transaction_id: String) -> Dictionary:
	return _forge_transaction("unsocket_gem", [hero_id, transaction_id])

func preview_item_upgrade(instance_id: String) -> Dictionary:
	return _forge_preview("preview_upgrade", [instance_id, int(data.get("light", 0))])

func upgrade_item(instance_id: String, transaction_id: String) -> Dictionary:
	return _forge_transaction("upgrade_item", [instance_id, int(data.get("light", 0)), transaction_id])

func preview_item_reforge(instance_id: String, affix_index: int, option_id: String = "") -> Dictionary:
	return _forge_preview("preview_reforge", [instance_id, affix_index, int(data.get("light", 0)), option_id])

func reforge_item(instance_id: String, affix_index: int, option_id: String, transaction_id: String) -> Dictionary:
	return _forge_transaction("reforge_item", [instance_id, affix_index, option_id, int(data.get("light", 0)), transaction_id])

func item_definition(definition_id: String) -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var definition: Dictionary = model.call("get_definition", definition_id)
	if not definition.is_empty():
		definition["name"] = L10nScript.content("items16", definition_id, "name", str(definition.get("name", "")))
		definition["description"] = L10nScript.content("items16", definition_id, "description", str(definition.get("description", "")))
	return definition

func item_instance(instance_id: String) -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	return model.call("get_instance", instance_id)

func equipped_instance_id(hero_id: String, slot_id: String) -> String:
	var items: Dictionary = data.get("items", {})
	var equipment: Dictionary = items.get("equipment", {})
	var hero_equipment: Dictionary = equipment.get(hero_id, {})
	return str(hero_equipment.get(slot_id, ""))

func available_items(hero_id: String, slot_id: String) -> Array[Dictionary]:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var items: Array[Dictionary] = []
	for instance: Variant in data.get("items", {}).get("inventory", []):
		if not instance is Dictionary:
			continue
		var definition: Dictionary = model.call("get_definition", str(instance.get("definition_id", "")))
		if definition.is_empty() or str(definition.get("slot", "")) != slot_id or hero_id not in definition.get("compatible_heroes", []):
			continue
		var definition_id: String = str(instance.get("definition_id", ""))
		definition["name"] = L10nScript.content("items16", definition_id, "name", str(definition.get("name", "")))
		definition["description"] = L10nScript.content("items16", definition_id, "description", str(definition.get("description", "")))
		items.append({"instance": instance.duplicate(true), "definition": definition})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_name: String = str(a.get("definition", {}).get("name", ""))
		var b_name: String = str(b.get("definition", {}).get("name", ""))
		return a_name.naturalnocasecmp_to(b_name) < 0
	)
	return items

func compare_item(hero_id: String, slot_id: String, instance_id: String, deployed_hero_ids: Array = HEROES) -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	return model.call("compare", hero_id, slot_id, instance_id, deployed_hero_ids)

func item_affinity_state(deployed_hero_ids: Array = HEROES) -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	return model.call("resolve_affinities", deployed_hero_ids)

func affinity_tier(family_id: String, count: int) -> int:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	return int(model.call("affinity_tier", family_id, count))


func build_run_snapshot(roster: Array) -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var snapshot: Dictionary = model.call("build_run_snapshot", roster)
	if snapshot.is_empty():
		last_error = str(model.get("last_error"))
		if last_error.is_empty():
			last_error = "No se pudo leer el equipo preparado."
		return snapshot
	var tree_state: Dictionary = data.get("tree_progress", {"ranks": {}, "receipts": {}})
	snapshot["tree_progress_modifiers"] = TreeProgressionScript.new().modifiers(tree_state.get("ranks", {}))
	var raw_gems: Variant = data.get("items", {}).get("gems", [])
	if not forge_catalog_valid:
		if raw_gems is Array and not raw_gems.is_empty():
			last_error = "No se pudo cargar el catálogo de gemas; conserva tu inventario y revisa la instalación."
			return {}
		snapshot["gem_loadouts"] = {}
		snapshot["gem_definitions"] = {}
		last_error = ""
		return snapshot
	var forge: RefCounted = _new_forge_engine()
	var gem_snapshot_value: Variant = forge.call("build_gem_snapshot", model)
	if not gem_snapshot_value is Dictionary:
		last_error = "No se pudo fotografiar las gemas preparadas."
		return {}
	var gem_snapshot: Dictionary = gem_snapshot_value
	snapshot["gem_loadouts"] = gem_snapshot.get("gem_loadouts", {})
	snapshot["gem_definitions"] = gem_snapshot.get("gem_definitions", {})
	var upgraded_snapshot: Variant = forge.call("apply_upgrades_to_snapshot", snapshot)
	if not upgraded_snapshot is Dictionary:
		last_error = "No se pudo resolver la mejora de las piezas preparadas."
		return {}
	snapshot = upgraded_snapshot
	last_error = ""
	return snapshot

func tree_progress_state() -> Dictionary:
	return data.get("tree_progress", {"ranks": {}, "receipts": {}}).duplicate(true)

func preview_tree_upgrade(branch_id: String) -> Dictionary:
	return TreeProgressionScript.new().preview(tree_progress_state().get("ranks", {}), branch_id, int(data.get("light", 0)))

func purchase_tree_upgrade(branch_id: String, transaction_id: String) -> Dictionary:
	if read_only or transaction_id.is_empty(): return {"accepted": false, "reason": "read_only_or_invalid_transaction"}
	var tree: Dictionary = tree_progress_state()
	var receipts: Dictionary = tree.get("receipts", {})
	if receipts.has(transaction_id):
		var prior: Variant = receipts[transaction_id]
		if not prior is Dictionary or str(prior.get("branch_id", "")) != branch_id: return {"accepted": false, "reason": "transaction_conflict"}
		return {"accepted": true, "duplicate": true, "branch_id": branch_id, "rank": int(prior.get("rank", 0)), "total_light": int(data.get("light", 0))}
	var result: Dictionary = TreeProgressionScript.new().purchase(tree.get("ranks", {}), branch_id, int(data.get("light", 0)))
	if not bool(result.get("ok", false)): return {"accepted": false, "reason": result.get("reason", "invalid_state")}
	var next: Dictionary = data.duplicate(true)
	tree["ranks"] = result.ranks
	receipts[transaction_id] = {"branch_id": branch_id, "rank": int(result.rank)}
	tree["receipts"] = receipts
	next["tree_progress"] = tree
	next["light"] = int(data.light) + int(result.light_delta)
	if not _commit(next): return {"accepted": false, "reason": "save_failed"}
	return {"accepted": true, "duplicate": false, "branch_id": branch_id, "rank": int(result.rank), "total_light": int(data.light)}

func equip_item(hero_id: String, slot_id: String, instance_id: String, transaction_id: String) -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se cambió el equipo."
		return {"accepted": false, "reason": "read_only"}
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var response: Dictionary = model.call("equip", hero_id, slot_id, instance_id, transaction_id)
	if not bool(response.get("accepted", false)):
		last_error = _item_error_message(str(response.get("reason", "invalid_item")))
		return response
	if bool(response.get("duplicate", false)):
		last_error = ""
		return response
	var next: Dictionary = data.duplicate(true)
	next["items"] = model.call("export_state")
	if not _commit(next):
		response["accepted"] = false
		response["reason"] = "save_failed"
		return response
	return response

func unequip_item(hero_id: String, slot_id: String, transaction_id: String) -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se cambió el equipo."
		return {"accepted": false, "reason": "read_only"}
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var response: Dictionary = model.call("unequip", hero_id, slot_id, transaction_id)
	if not bool(response.get("accepted", false)):
		last_error = _item_error_message(str(response.get("reason", "invalid_item")))
		return response
	if bool(response.get("duplicate", false)):
		last_error = ""
		return response
	var next: Dictionary = data.duplicate(true)
	next["items"] = model.call("export_state")
	if not _commit(next):
		response["accepted"] = false
		response["reason"] = "save_failed"
		return response
	response["total_light"] = int(data["light"])
	return response

func preview_junk_sale() -> Dictionary:
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var response: Variant = model.call("preview_junk_sale")
	if not response is Dictionary:
		last_error = "No se pudo revisar el inventario para la venta segura."
		return {"accepted": false, "ids": [], "items": [], "proceeds": 0, "reason": "invalid_preview"}
	last_error = "" if bool(response.get("accepted", false)) else _item_error_message(str(response.get("reason", "invalid_item")))
	return response


func sell_junk_items(instance_ids: Array, transaction_id: String) -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se vendió ninguna pieza."
		return {"accepted": false, "duplicate": false, "proceeds": 0, "total_light": int(data.get("light", 0)), "reason": "read_only"}
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var raw_response: Variant = model.call("sell_junk_items", instance_ids, transaction_id)
	if not raw_response is Dictionary:
		last_error = "No se pudo validar la venta segura."
		return {"accepted": false, "duplicate": false, "proceeds": 0, "total_light": int(data.get("light", 0)), "reason": "invalid_sale"}
	var response: Dictionary = raw_response
	if not bool(response.get("accepted", false)):
		response["duplicate"] = bool(response.get("duplicate", false))
		response["proceeds"] = int(response.get("proceeds", 0))
		response["total_light"] = int(data.get("light", 0))
		last_error = _item_error_message(str(response.get("reason", "invalid_item")))
		return response
	if bool(response.get("duplicate", false)):
		last_error = ""
		response["total_light"] = int(data["light"])
		return response
	var proceeds: int = int(response.get("proceeds", 0))
	if int(data["light"]) > MAX_SAFE_INTEGER - proceeds:
		last_error = "El saldo alcanzó su límite; no se vendió ninguna pieza."
		return {"accepted": false, "duplicate": false, "proceeds": 0, "total_light": int(data.get("light", 0)), "reason": "light_limit"}
	var next: Dictionary = data.duplicate(true)
	next["items"] = model.call("export_state")
	next["light"] = int(next["light"]) + proceeds
	if not _commit(next):
		response["accepted"] = false
		response["duplicate"] = false
		response["reason"] = "save_failed"
		response["changed"] = false
		response["total_light"] = int(data.get("light", 0))
		return response
	last_error = ""
	response["total_light"] = int(data["light"])
	return response


func sell_item(instance_id: String, transaction_id: String) -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se vendió la pieza."
		return {"accepted": false, "reason": "read_only"}
	var model: RefCounted = _new_item_inventory(data.get("items", {}))
	var response: Dictionary = model.call("sell", instance_id, transaction_id)
	if not bool(response.get("accepted", false)):
		last_error = _item_error_message(str(response.get("reason", "invalid_item")))
		return response
	if bool(response.get("duplicate", false)):
		last_error = ""
		response["total_light"] = int(data["light"])
		return response
	var proceeds: int = int(response.get("proceeds", 0))
	if int(data["light"]) > MAX_SAFE_INTEGER - proceeds:
		last_error = "El saldo alcanzó su límite; no se vendió la pieza."
		return {"accepted": false, "reason": "light_limit"}
	var next: Dictionary = data.duplicate(true)
	next["items"] = model.call("export_state")
	next["light"] = int(next["light"]) + proceeds
	if not _commit(next):
		response["accepted"] = false
		response["reason"] = "save_failed"
		return response
	last_error = ""
	response["total_light"] = int(data["light"])
	return response


func purchase_market_offer(offer_id: String, transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	if read_only:
		last_error = "El guardado está protegido; no se compró la oferta."
		return {"accepted": false, "duplicate": false, "total_light": int(data.get("light", 0)), "reason": "read_only"}
	var market: Dictionary = _market_state()
	if not _market_state_valid(market, data):
		last_error = "No se pudo validar el mercado guardado."
		return {"accepted": false, "duplicate": false, "total_light": int(data.get("light", 0)), "reason": "invalid_market"}
	var fingerprint: String = _market_transaction_fingerprint({"offer_id": offer_id})
	var replay: Dictionary = _market_replay(market, tx_id, "purchase", fingerprint)
	if not replay.is_empty():
		replay["duplicate"] = bool(replay.get("duplicate", false))
		replay["total_light"] = int(data.get("light", 0))
		last_error = "" if bool(replay.get("accepted", false)) else "La transacción de mercado ya se usó con otros datos."
		return replay
	var offer: Dictionary = {}
	for current_offer: Dictionary in market_offers():
		if str(current_offer.get("offer_id", "")) == offer_id:
			offer = current_offer
			break
	if offer.is_empty():
		last_error = "Esa oferta ya no está disponible."
		return {"accepted": false, "duplicate": false, "total_light": int(data.get("light", 0)), "reason": "offer_unavailable"}
	if bool(offer.get("purchased", false)):
		last_error = "Esa oferta ya fue comprada en este ciclo."
		return {"accepted": false, "duplicate": false, "total_light": int(data.get("light", 0)), "reason": "offer_already_purchased"}
	var price: int = int(offer.get("price", -1))
	if price < 0 or price > MAX_SAFE_INTEGER:
		last_error = "El precio guardado no es válido."
		return {"accepted": false, "duplicate": false, "total_light": int(data.get("light", 0)), "reason": "invalid_price"}
	var old_light: int = int(data.get("light", 0))
	if old_light < price:
		last_error = "No tienes suficiente luz para esa pieza."
		return {"accepted": false, "duplicate": false, "total_light": old_light, "reason": "insufficient_light"}
	var definition_id: String = str(offer.get("definition_id", ""))
	var definition: Dictionary = _market_definition(definition_id)
	var rank: int = int(offer.get("rank", 0))
	if definition.is_empty() or rank < 1:
		last_error = "El catálogo del mercado no se pudo validar."
		return {"accepted": false, "duplicate": false, "total_light": old_light, "reason": "invalid_catalog"}
	var reward_id: String = "market_offer:%s" % offer_id
	var item_model: RefCounted = _new_item_inventory(data.get("items", {}))
	var item_state: Dictionary = item_model.call("export_state")
	if item_state.get("claimed_rewards", {}).has(reward_id):
		last_error = "El recibo de la pieza ya existe; el mercado quedó protegido."
		return {"accepted": false, "duplicate": false, "total_light": old_light, "reason": "market_item_conflict"}
	var grant: Dictionary = item_model.call("add_loot", reward_id, {
		"run_id": "market-cycle-%d" % int(market.get("cycle", 0)),
		"items": [{"definition_id": definition_id, "rank": rank, "affixes": []}]
	})
	if not bool(grant.get("accepted", false)):
		last_error = _item_error_message(str(grant.get("reason", "invalid_reward")))
		return {"accepted": false, "duplicate": false, "total_light": old_light, "reason": "item_grant_failed"}
	var instance_ids: Array = grant.get("instance_ids", [])
	if instance_ids.is_empty():
		last_error = "No se confirmó la instancia de la pieza; no se descontó la luz."
		return {"accepted": false, "duplicate": false, "total_light": old_light, "reason": "item_grant_failed"}
	var next: Dictionary = data.duplicate(true)
	next["items"] = item_model.call("export_state")
	next["light"] = old_light - price
	var next_market: Dictionary = market.duplicate(true)
	next_market["purchased_offer_ids"].append(offer_id)
	var response: Dictionary = {
		"accepted": true,
		"duplicate": false,
		"changed": true,
		"reason": "",
		"offer_id": offer_id,
		"definition_id": definition_id,
		"instance_id": str(instance_ids[0]),
		"price": price,
		"total_light": int(next["light"])
	}
	_record_market_transaction(next_market, tx_id, "purchase", fingerprint, response)
	next["market"] = next_market
	var collection: Dictionary = next.get("collection", _collection_for_items(next["items"])).duplicate(true)
	var discovered: Array = collection.get("discovered_item_ids", []).duplicate()
	if definition_id not in discovered:
		discovered.append(definition_id)
	collection["discovered_item_ids"] = discovered
	next["collection"] = collection
	if not _commit(next):
		response["accepted"] = false
		response["duplicate"] = false
		response["changed"] = false
		response["reason"] = "save_failed"
		response["total_light"] = old_light
		return response
	last_error = ""
	response["total_light"] = int(data["light"])
	return response


func refresh_market(transaction_id: String) -> Dictionary:
	var tx_id: String = transaction_id.strip_edges()
	if read_only:
		last_error = "El guardado está protegido; el mercado no se actualizó."
		return {"accepted": false, "duplicate": false, "reason": "read_only"}
	var market: Dictionary = _market_state()
	if not _market_state_valid(market, data):
		last_error = "No se pudo validar el mercado guardado."
		return {"accepted": false, "duplicate": false, "reason": "invalid_market"}
	var fingerprint: String = _market_transaction_fingerprint({"action": "refresh"})
	var replay: Dictionary = _market_replay(market, tx_id, "refresh", fingerprint)
	if not replay.is_empty():
		last_error = "" if bool(replay.get("accepted", false)) else "La transacción de mercado ya se usó con otros datos."
		return replay
	if int(market.get("refresh_credits", 0)) <= 0:
		last_error = "El mercado se renueva después de completar una nueva defensa."
		return {"accepted": false, "duplicate": false, "reason": "requires_completed_defense"}
	var cycle: int = int(market.get("cycle", 0))
	if cycle >= MAX_SAFE_INTEGER:
		last_error = "El ciclo del mercado alcanzó el límite del guardado."
		return {"accepted": false, "duplicate": false, "reason": "market_cycle_limit"}
	var next_market: Dictionary = market.duplicate(true)
	next_market["cycle"] = cycle + 1
	next_market["offer_definition_ids"] = _market_definition_ids_for_cycle(cycle + 1)
	next_market["purchased_offer_ids"] = []
	next_market["refresh_credits"] = int(market.get("refresh_credits", 0)) - 1
	var response: Dictionary = {"accepted": true, "duplicate": false, "changed": true, "reason": "", "cycle": cycle + 1}
	_record_market_transaction(next_market, tx_id, "refresh", fingerprint, response)
	var next: Dictionary = data.duplicate(true)
	next["market"] = next_market
	if not _commit(next):
		response["accepted"] = false
		response["duplicate"] = false
		response["changed"] = false
		response["reason"] = "save_failed"
		return response
	last_error = ""
	return response

func _item_error_message(reason: String) -> String:
	match reason:
		"not_owned": return "Esa pieza ya no está en el inventario."
		"incompatible_slot": return "Esa pieza no corresponde a esta ranura."
		"incompatible_hero": return "Esa pieza no es compatible con este guardián."
		"already_equipped": return "Esa pieza ya está equipada en otro lugar."
		"item_equipped": return "Primero equipa otra pieza en ese lugar."
		"item_not_sellable": return "Esa pieza está protegida o tiene efectos que la excluyen de la chatarra."
		"not_safe_duplicate": return "Solo se venden copias comunes equivalentes si queda otra pieza igual o mejor."
		"invalid_selection": return "La selección de chatarra no es válida."
		"transaction_conflict": return "La acción ya se procesó con otros datos."
		"transaction_id": return "No se pudo identificar esta acción."
		_: return "No se pudo aplicar el cambio de equipo."

func spend_light(amount: int) -> bool:
	if amount <= 0 or int(data["light"]) < amount:
		last_error = "No tienes suficiente luz o el importe no es válido."
		return false
	var next: Dictionary = data.duplicate(true)
	next["light"] = int(next["light"]) - amount
	return _commit(next)

func reward_amount_for(won: bool, completed_waves: int = 0) -> int:
	return VICTORY_LIGHT if won else clampi(maxi(1, completed_waves) * 2, 1, VICTORY_LIGHT - 1)

func get_sanctuary_state() -> Dictionary:
	var state: Variant = data.get("sanctuary_progress", _default_sanctuary_progress())
	return state.duplicate(true) if state is Dictionary else _default_sanctuary_progress()

func select_sanctuary(sanctuary_id: String) -> bool:
	if read_only:
		last_error = "El guardado está protegido; no se cambió el santuario."
		return false
	var progress: Dictionary = get_sanctuary_state()
	if sanctuary_id not in SANCTUARY_IDS or sanctuary_id not in progress.get("unlocked_ids", []):
		last_error = "Ese santuario todavía está bloqueado."
		return false
	if str(progress.get("selected_id", "")) == sanctuary_id:
		last_error = ""
		return true
	var next: Dictionary = data.duplicate(true)
	progress["selected_id"] = sanctuary_id
	next["sanctuary_progress"] = progress
	return _commit(next)


func _normalize_hub_state(hub: Dictionary) -> Dictionary:
	var normalized: Dictionary = hub.duplicate(true)
	var settings: Dictionary = HUB_SETTINGS_DEFAULTS.duplicate(true)
	var raw_settings: Variant = normalized.get("settings", null)
	if raw_settings is Dictionary:
		for key: Variant in (raw_settings as Dictionary).keys():
			if key in HUB_SETTINGS_DEFAULTS:
				settings[key] = (raw_settings as Dictionary)[key]
	normalized["settings"] = settings
	return normalized


func hub_state() -> Dictionary:
	var raw: Variant = data.get("hub", null)
	if not _valid_hub_state(raw):
		return _default_hub_state()
	return _normalize_hub_state((raw as Dictionary).duplicate(true))


func set_difficulty(difficulty_id: String) -> bool:
	if read_only:
		last_error = "El guardado está protegido; no se cambió la dificultad."
		return false
	if difficulty_id not in DIFFICULTIES:
		last_error = "Dificultad desconocida."
		return false
	var hub: Dictionary = hub_state()
	if str(hub.get("difficulty", "")) == difficulty_id:
		last_error = ""
		return true
	hub["difficulty"] = difficulty_id
	var next: Dictionary = data.duplicate(true)
	next["hub"] = hub
	return _commit(next)


func set_hub_hint(key: String, seen: bool = true) -> bool:
	if read_only or key.strip_edges().is_empty():
		return false
	var hub: Dictionary = hub_state()
	var hints: Dictionary = hub.get("hints", {})
	hints[key] = seen
	hub["hints"] = hints
	var next: Dictionary = data.duplicate(true)
	next["hub"] = hub
	return _commit(next)


func save_kit(slot: int, team: Array, kit_name: String = "") -> Dictionary:
	if read_only:
		last_error = "El guardado está protegido; no se guardó el kit."
		return {"accepted": false, "reason": "read_only"}
	if slot < 1 or slot > KIT_SLOT_COUNT:
		last_error = "El espacio de kit no existe."
		return {"accepted": false, "reason": "invalid_slot"}
	var clean_team: Array[String] = []
	for hero_value: Variant in team:
		var hero: String = str(hero_value)
		if hero in HEROES and hero not in clean_team:
			clean_team.append(hero)
	if clean_team.size() < 2:
		last_error = "El kit necesita al menos dos guardianes."
		return {"accepted": false, "reason": "invalid_team"}
	var raw_equipment: Variant = data.get("items", {}).get("equipment", {})
	var equipment_snapshot: Dictionary = {}
	for hero: String in clean_team:
		if raw_equipment is Dictionary and (raw_equipment as Dictionary).get(hero) is Dictionary:
			equipment_snapshot[hero] = ((raw_equipment as Dictionary)[hero] as Dictionary).duplicate(true)
	var kit: Dictionary = {"name": kit_name if not kit_name.strip_edges().is_empty() else "Kit %d" % slot, "team": clean_team, "equipment": equipment_snapshot}
	var hub: Dictionary = hub_state()
	var kits: Array = hub.get("kits", [])
	while kits.size() < KIT_SLOT_COUNT:
		kits.append({})
	kits[slot - 1] = kit
	hub["kits"] = kits
	var next: Dictionary = data.duplicate(true)
	next["hub"] = hub
	if not _commit(next):
		return {"accepted": false, "reason": "save_failed"}
	return {"accepted": true, "kit": kit.duplicate(true)}


func kit(slot: int) -> Dictionary:
	if slot < 1 or slot > KIT_SLOT_COUNT:
		return {}
	var hub: Dictionary = hub_state()
	var kits: Variant = hub.get("kits", [])
	if not kits is Array or slot - 1 >= (kits as Array).size():
		return {}
	var entry: Variant = (kits as Array)[slot - 1]
	return (entry as Dictionary).duplicate(true) if entry is Dictionary else {}


func hub_settings() -> Dictionary:
	var hub: Dictionary = hub_state()
	var settings: Variant = hub.get("settings", null)
	return (settings as Dictionary).duplicate(true) if settings is Dictionary else HUB_SETTINGS_DEFAULTS.duplicate(true)


func set_hub_setting(key: String, value: Variant) -> bool:
	if read_only:
		last_error = "El guardado está protegido; no se cambió el ajuste."
		return false
	if not HUB_SETTINGS_DEFAULTS.has(key):
		last_error = "Ajuste desconocido."
		return false
	var example: Variant = HUB_SETTINGS_DEFAULTS[key]
	if typeof(example) == TYPE_BOOL and not value is bool:
		last_error = "El ajuste necesita verdadero o falso."
		return false
	if typeof(example) == TYPE_INT and (not _is_integer(value) or int(value) < 0 or int(value) > 100):
		last_error = "El volumen necesita un entero entre 0 y 100."
		return false
	if typeof(example) == TYPE_STRING and (not value is String or str(value) not in ["es", "en"]):
		last_error = "El idioma necesita ser es o en."
		return false
	var hub: Dictionary = hub_state()
	var settings: Dictionary = hub.get("settings", HUB_SETTINGS_DEFAULTS.duplicate(true))
	settings[key] = value
	hub["settings"] = settings
	var next: Dictionary = data.duplicate(true)
	next["hub"] = hub
	return _commit(next)


func export_payload() -> Dictionary:
	return {"format": "momoi-expedition", "format_version": 1, "data": data.duplicate(true)}


func validate_payload(payload: Variant) -> bool:
	if not payload is Dictionary:
		return false
	if str((payload as Dictionary).get("format", "")) != "momoi-expedition" or int((payload as Dictionary).get("format_version", -1)) != 1:
		return false
	var incoming: Variant = (payload as Dictionary).get("data", null)
	if not incoming is Dictionary:
		return false
	return int((incoming as Dictionary).get("version", -1)) == SCHEMA_VERSION and valid_profile(incoming)


func import_payload(payload: Variant) -> bool:
	if not validate_payload(payload):
		last_error = "El progreso importado no es válido o usa otro esquema."
		return false
	return _commit(((payload as Dictionary)["data"] as Dictionary).duplicate(true))

func collection_state() -> Dictionary:
	var collection: Variant = data.get("collection", _collection_for_items(data.get("items", {})))
	var raw_discovered: Variant = collection.get("discovered_item_ids", []) if collection is Dictionary else []
	var discovered: Array[String] = []
	if raw_discovered is Array:
		for definition_id: Variant in raw_discovered:
			if definition_id is String and definition_id not in discovered:
				discovered.append(definition_id)
	var entries: Array[Dictionary] = []
	for definition_value: Variant in item_catalog.get("definitions", []):
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		entries.append({"definition": definition.duplicate(true), "discovered": str(definition.get("id", "")) in discovered})
	return {"discovered_item_ids": discovered, "discovered_count": discovered.size(), "total_count": entries.size(), "items": entries, "claimed_milestones": collection.get("claimed_milestones", []).duplicate()}

func claim_collection_milestone(milestone_id: String) -> Dictionary:
	if read_only or not COLLECTION_MILESTONES.has(milestone_id):
		return {"accepted": false, "reason": "unavailable"}
	var collection: Dictionary = data.get("collection", _collection_for_items(data.get("items", {}))).duplicate(true)
	var claimed: Array = collection.get("claimed_milestones", []).duplicate()
	if milestone_id in claimed:
		return {"accepted": true, "duplicate": true, "total_light": int(data.light)}
	if collection.get("discovered_item_ids", []).size() < int(milestone_id):
		return {"accepted": false, "reason": "not_unlocked"}
	var reward: int = int(COLLECTION_MILESTONES[milestone_id])
	if int(data.light) > MAX_SAFE_INTEGER - reward:
		return {"accepted": false, "reason": "balance_limit"}
	var next: Dictionary = data.duplicate(true)
	claimed.append(milestone_id)
	collection["claimed_milestones"] = claimed
	next["collection"] = collection
	next["light"] = int(data.light) + reward
	if not _commit(next): return {"accepted": false, "reason": "save_failed"}
	return {"accepted": true, "duplicate": false, "light": reward, "total_light": int(data.light)}

func _starter_gem_reward_summary(grant: Dictionary) -> Dictionary:
	var granted: Variant = grant.get("granted_gems", [])
	if not granted is Array or granted.is_empty():
		return {}
	var first: Dictionary = granted[0] if granted[0] is Dictionary else {}
	var instance: Dictionary = first.get("instance", {})
	var definition: Dictionary = first.get("definition", {})
	if instance.is_empty() or definition.is_empty():
		return {}
	return {
		"reward_id": "starter-gems",
		"definition_id": str(definition.get("id", "")),
		"name": str(definition.get("name", "Gema")),
		"rank": int(instance.get("rank", 1)),
		"count": granted.size(),
		"gems": granted.duplicate(true),
		"message": "Recibiste %d %s de rango %d." % [granted.size(), str(definition.get("name", "gema")), int(instance.get("rank", 1))]
	}

func _starter_gem_reward_for_run(run_id: String) -> Dictionary:
	var transactions: Variant = data.get("items", {}).get("transactions", {})
	if not transactions is Dictionary:
		return {}
	var receipt: Variant = transactions.get("milestone:starter-gems", {})
	if not receipt is Dictionary:
		return {}
	var result: Variant = receipt.get("result", {})
	if not result is Dictionary or str(result.get("run_id", "")) != run_id:
		return {}
	return _starter_gem_reward_summary(result)

func reward_amount_for_result(result: Dictionary) -> int:
	if bool(result.get("won", false)):
		return VICTORY_LIGHT
	var chapters: int = maxi(int(result.get("completed_chapters", 0)), int(result.get("completed_waves", 0)))
	var completed_ids: Variant = result.get("completed_chapter_ids", [])
	if completed_ids is Array:
		chapters = maxi(chapters, completed_ids.size())
	if chapters > 0:
		return clampi(chapters * 2, 1, VICTORY_LIGHT - 1)
	return clampi(int(float(result.get("elapsed", 0.0)) / 60.0), 1, VICTORY_LIGHT - 1)

func _run_item_reward(run_id: String, result: Dictionary, model: RefCounted) -> Dictionary:
	var definitions: Array = item_catalog.get("definitions", [])
	var owned_definitions: Dictionary = {}
	for instance: Variant in data.get("items", {}).get("inventory", []):
		if instance is Dictionary:
			owned_definitions[str(instance.get("definition_id", ""))] = true
	var deployed: Array = result.get("deployed_heroes", [])
	var allowed_heroes: Dictionary = {}
	for hero_value: Variant in deployed:
		var hero_id: String = str(hero_value)
		if hero_id in HEROES:
			allowed_heroes[hero_id] = true
	var drop_source: String = "chapter_1_boss" if bool(result.get("won", false)) and bool(result.get("boss_defeated", false)) else "chapter_1_elite"
	var preferred: Array[Dictionary] = []
	var fallback: Array[Dictionary] = []
	for definition_value: Variant in definitions:
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		var compatible: bool = allowed_heroes.is_empty()
		for hero_value: Variant in definition.get("compatible_heroes", []):
			if allowed_heroes.has(hero_value):
				compatible = true
				break
		if not compatible:
			continue
		fallback.append(definition)
		if str(definition.get("drop_source", "")) == drop_source:
			preferred.append(definition)
	var pool: Array[Dictionary] = []
	for definition: Dictionary in preferred:
		if not owned_definitions.has(str(definition.get("id", ""))):
			pool.append(definition)
	if pool.is_empty():
		for definition: Dictionary in fallback:
			if not owned_definitions.has(str(definition.get("id", ""))):
				pool.append(definition)
	var selected: Dictionary = {}
	var duplicate_light: int = 0
	var reward_id: String = "run:%s:item" % run_id
	var loot_payload: Dictionary = {"run_id": run_id, "items": []}
	var reward_kind: String = "duplicate"
	if not pool.is_empty():
		var seed_value: int = int(result.get("seed", 0))
		var choice_index: int = posmod(hash(run_id) + seed_value, pool.size())
		selected = pool[choice_index]
		loot_payload["items"] = [{"definition_id": str(selected["id"]), "rank": int(selected.get("rank_base", 1)), "affixes": []}]
		reward_kind = "item"
	else:
		if preferred.is_empty():
			fallback.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
			selected = fallback[0] if not fallback.is_empty() else {}
		else:
			preferred.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
			selected = preferred[0]
		if selected.is_empty():
			last_error = "No hay piezas compatibles para registrar el avance de esta partida."
			return {"accepted": false}
		duplicate_light = int(selected.get("sell_value", 0)) * int(selected.get("rank_base", 1))
	var extra_drops: Array[Dictionary] = []
	if reward_kind == "item" and bool(result.get("won", false)):
		extra_drops = _roll_extra_loot(run_id, result, definitions, owned_definitions, allowed_heroes, loot_payload)
	var loot_result: Dictionary = model.call("add_loot", reward_id, loot_payload)
	if not bool(loot_result.get("accepted", false)):
		last_error = _item_error_message(str(loot_result.get("reason", "invalid_reward")))
		return {"accepted": false}
	var instance_ids: Array = loot_result.get("instance_ids", [])
	for index: int in range(extra_drops.size()):
		var instance_index: int = index + 1
		if instance_index < instance_ids.size():
			extra_drops[index]["instance_id"] = str(instance_ids[instance_index])
	var primary_instance_id: String = str(instance_ids[0]) if reward_kind == "item" and not instance_ids.is_empty() else ""
	var loot_source: String = str(extra_drops[0].get("loot_source", "")) if not extra_drops.is_empty() else ""
	return {
		"accepted": true,
		"reward_id": reward_id,
		"kind": reward_kind,
		"definition_id": str(selected.get("id", "")),
		"name": str(selected.get("name", "")),
		"description": str(selected.get("description", "")),
		"affinity": str(selected.get("affinity", "")),
		"slot": str(selected.get("slot", "")),
		"instance_id": primary_instance_id,
		"duplicate_light": duplicate_light,
		"already_claimed": bool(loot_result.get("already_claimed", false)),
		"loot_source": loot_source,
		"loot_drop_count": loot_payload.get("items", []).size(),
		"loot_drops": extra_drops
	}

func _roll_extra_loot(run_id: String, result: Dictionary, definitions: Array, owned_definitions: Dictionary, allowed_heroes: Dictionary, loot_payload: Dictionary) -> Array[Dictionary]:
	var drops: Array[Dictionary] = []
	var loot_db: RefCounted = LootTablesScript.new()
	if not bool(loot_db.call("load_all")):
		return drops
	var won: bool = bool(result.get("won", false))
	var boss_defeated: bool = bool(result.get("boss_defeated", false))
	var source: String = "boss" if won and boss_defeated else ("elite" if won else "normal")
	var chapter: int = 3 if boss_defeated else clampi(1 + maxi(int(result.get("completed_chapters", 0)), int(result.get("completed_waves", 0))), 1, 3)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = absi(int(hash("loot:%s:%d" % [run_id, int(result.get("seed", 0))])))
	var rarity: String = str(loot_db.call("roll_rarity", source, rng))
	var item_level: int = int(loot_db.call("item_level_for", chapter, rng))
	var candidates: Array[Dictionary] = []
	for definition_value: Variant in definitions:
		if not definition_value is Dictionary:
			continue
		var definition: Dictionary = definition_value
		if owned_definitions.has(str(definition.get("id", ""))):
			continue
		var compatible: bool = allowed_heroes.is_empty()
		for hero_value: Variant in definition.get("compatible_heroes", []):
			if allowed_heroes.has(hero_value):
				compatible = true
				break
		if compatible:
			candidates.append(definition)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	if candidates.is_empty():
		return drops
	var pick: int = rng.randi_range(0, candidates.size() - 1)
	var chosen: Dictionary = candidates[pick]
	var rank: int = int(chosen.get("rank_base", 1))
	var sale_value: int = int(loot_db.call("sell_value", rarity, item_level, rank))
	loot_payload["items"].append({
		"definition_id": str(chosen.get("id", "")),
		"rank": rank,
		"affixes": [],
		"rarity": rarity,
		"item_level": item_level,
		"sell_value": sale_value
	})
	drops.append({
		"definition_id": str(chosen.get("id", "")),
		"name": str(chosen.get("name", "")),
		"rarity": rarity,
		"item_level": item_level,
		"sell_value": sale_value,
		"rank": rank,
		"instance_id": "",
		"loot_source": source
	})
	return drops


func _valid_run_id(run_id: String) -> bool:
	if run_id.is_empty() or run_id.length() > RUN_ID_MAX_LENGTH:
		return false
	for index: int in range(run_id.length()):
		var code: int = run_id.unicode_at(index)
		var is_digit: bool = code >= 48 and code <= 57
		var is_upper: bool = code >= 65 and code <= 90
		var is_lower: bool = code >= 97 and code <= 122
		var is_separator: bool = code == 95 or code == 45 or code == 46
		if not (is_digit or is_upper or is_lower or is_separator):
			return false
	# Un identificador no puede empezar por punto: "." y ".." no son partidas.
	return run_id.unicode_at(0) != 46

func award_run_result(run_id: String, result: Dictionary) -> Dictionary:
	if not _valid_run_id(run_id):
		last_error = "La partida no tiene un identificador válido."
		return {"accepted": false, "already_claimed": false}
	if read_only:
		last_error = "El guardado está protegido; no se registró la recompensa."
		return {"accepted": false, "already_claimed": false}
	if run_id in data.get("completed_runs", []):
		last_error = "La recompensa de esta partida ya fue registrada."
		_clear_pending_reward(run_id)
		return {"accepted": false, "already_claimed": true, "light": 0, "total_light": int(data.get("light", 0)), "item_reward": {}, "gem_reward": _starter_gem_reward_for_run(run_id)}
	var sanctuary_progress: Dictionary = get_sanctuary_state()
	var sanctuary_id: String = str(result.get("sanctuary_id", sanctuary_progress.get("selected_id", DEFAULT_SANCTUARY_ID)))
	if sanctuary_id not in SANCTUARY_IDS or sanctuary_id not in sanctuary_progress.get("unlocked_ids", []):
		last_error = "La partida informa un santuario que no está desbloqueado; no se registró la recompensa."
		return {"accepted": false, "already_claimed": false}
	var next: Dictionary = data.duplicate(true)
	var item_model: RefCounted = _new_item_inventory(next.get("items", {}))
	var item_reward: Dictionary = _run_item_reward(run_id, result, item_model)
	if not bool(item_reward.get("accepted", false)):
		return {"accepted": false, "already_claimed": false}
	var gem_reward: Dictionary = {}
	var model_state: Dictionary = item_model.call("export_state")
	var claimed_gem_rewards: Variant = model_state.get("claimed_rewards", {})
	if not claimed_gem_rewards is Dictionary:
		last_error = "No se pudo leer el recibo de gemas; la recompensa quedó protegida."
		return {"accepted": false, "already_claimed": false}
	if not claimed_gem_rewards.has("gem_reward:starter-gems"):
		if not forge_catalog_valid:
			last_error = "No se pudo cargar la forja; se conservó la recompensa pendiente sin aplicar cambios."
			return {"accepted": false, "already_claimed": false}
		var forge: RefCounted = _new_forge_engine()
		var starter_entries: Array[Dictionary] = [
			{"definition_id": "gema_filo", "rank": 1},
			{"definition_id": "gema_filo", "rank": 1},
			{"definition_id": "gema_filo", "rank": 1}
		]
		var gem_grant_value: Variant = forge.call("grant_gems", item_model, "starter-gems", run_id, starter_entries, "milestone:starter-gems")
		if not gem_grant_value is Dictionary or not bool(gem_grant_value.get("accepted", false)):
			last_error = _forge_error_message(str(gem_grant_value.get("reason", "invalid_gem_reward"))) if gem_grant_value is Dictionary else "No se pudo acreditar el paquete inicial de gemas."
			return {"accepted": false, "already_claimed": false}
		gem_reward = _starter_gem_reward_summary(gem_grant_value)
	var base_light: int = reward_amount_for_result(result)
	var reward_amount: int = base_light + int(item_reward.get("duplicate_light", 0))
	if int(data["attempts"]) >= MAX_SAFE_INTEGER or int(data["light"]) > MAX_SAFE_INTEGER - reward_amount:
		last_error = "El progreso alcanzó su límite de guardado."
		return {"accepted": false, "already_claimed": false}
	var next_market: Dictionary = _market_state()
	if not _market_state_valid(next_market, data) or int(next_market.get("refresh_credits", 0)) >= MAX_SAFE_INTEGER:
		last_error = "No se pudo validar el crédito del mercado; la defensa quedó sin aplicar."
		return {"accepted": false, "already_claimed": false}
	next_market["refresh_credits"] = int(next_market.get("refresh_credits", 0)) + 1
	next["market"] = next_market
	var recorded_result: Dictionary = result.duplicate(true)
	if not _write_pending_reward(run_id, recorded_result):
		return {"accepted": false, "already_claimed": false}
	next["completed_runs"].append(run_id)
	next["attempts"] = int(next["attempts"]) + 1
	var won: bool = bool(result.get("won", false))
	next["victories"] = int(next["victories"]) + (1 if won else 0)
	next["light"] = int(next["light"]) + reward_amount
	next["items"] = item_model.call("export_state")
	var next_sanctuary_progress: Dictionary = sanctuary_progress.duplicate(true)
	var completed_sanctuaries: Array = next_sanctuary_progress.get("completed_ids", []).duplicate()
	var unlocked_sanctuaries: Array = next_sanctuary_progress.get("unlocked_ids", []).duplicate()
	var newly_unlocked_sanctuary_id: String = ""
	if won and sanctuary_id not in completed_sanctuaries:
		completed_sanctuaries.append(sanctuary_id)
	if won and sanctuary_id == DEFAULT_SANCTUARY_ID and "autumn" not in unlocked_sanctuaries:
		unlocked_sanctuaries.append("autumn")
		newly_unlocked_sanctuary_id = "autumn"
	next_sanctuary_progress["completed_ids"] = completed_sanctuaries
	next_sanctuary_progress["unlocked_ids"] = unlocked_sanctuaries
	next["sanctuary_progress"] = next_sanctuary_progress
	var next_collection: Dictionary = next.get("collection", _collection_for_items(next["items"])).duplicate(true)
	var discovered_item_ids: Array = next_collection.get("discovered_item_ids", []).duplicate()
	var known_definitions: Dictionary = _known_item_definition_ids()
	var reward_definition_id: String = str(item_reward.get("definition_id", ""))
	if known_definitions.has(reward_definition_id) and reward_definition_id not in discovered_item_ids:
		discovered_item_ids.append(reward_definition_id)
	for drop_value: Variant in item_reward.get("loot_drops", []):
		if not drop_value is Dictionary:
			continue
		var drop_definition_id: String = str(drop_value.get("definition_id", ""))
		if known_definitions.has(drop_definition_id) and drop_definition_id not in discovered_item_ids:
			discovered_item_ids.append(drop_definition_id)
	next_collection["discovered_item_ids"] = discovered_item_ids
	next["collection"] = next_collection
	var next_loot: Dictionary = next.get("loot", _default_loot_state()).duplicate(true)
	next_loot["drops_awarded"] = int(next_loot.get("drops_awarded", 0)) + int(item_reward.get("loot_drop_count", 0))
	next["loot"] = next_loot
	var history_entry: Dictionary = _history_entry_from_result(run_id, result, sanctuary_id, reward_amount)
	if not history_entry.is_empty():
		var next_history: Array = next.get("history", [])
		if not next_history is Array:
			next_history = []
		next_history.push_front(history_entry)
		if next_history.size() > HISTORY_LIMIT:
			next_history.resize(HISTORY_LIMIT)
		next["history"] = next_history
	if not _commit(next):
		return {"accepted": false, "already_claimed": false}
	_clear_pending_reward(run_id)
	last_error = ""
	return {"accepted": true, "already_claimed": false, "light": reward_amount, "base_light": base_light, "total_light": int(data["light"]), "item_reward": item_reward, "gem_reward": gem_reward, "sanctuary_id": sanctuary_id, "newly_unlocked_sanctuary_id": newly_unlocked_sanctuary_id}

func reward(run_id: String, won: bool, completed_waves: int = 0) -> bool:
	var response: Dictionary = award_run_result(run_id, {"won": won, "completed_waves": completed_waves})
	return bool(response.get("accepted", false))


func run_history() -> Array:
	var history_value: Variant = data.get("history", [])
	if not history_value is Array:
		return []
	var entries: Array = []
	for entry_value: Variant in history_value:
		if entry_value is Dictionary:
			entries.append((entry_value as Dictionary).duplicate(true))
	return entries


func _history_entry_from_result(run_id: String, result: Dictionary, sanctuary_id: String, light: int) -> Dictionary:
	var difficulty_id: String = DIFFICULTY_DEFAULT
	var difficulty_value: Variant = result.get("difficulty")
	if difficulty_value is Dictionary:
		var candidate: String = str((difficulty_value as Dictionary).get("id", DIFFICULTY_DEFAULT))
		if candidate in DIFFICULTIES:
			difficulty_id = candidate
	var completed_count: int = 0
	var completed_value: Variant = result.get("completed_chapter_numbers", [])
	if completed_value is Array:
		completed_count = (completed_value as Array).size()
	elif completed_value is int or completed_value is float:
		completed_count = maxi(0, int(completed_value))
	var won: bool = bool(result.get("won", false))
	var chapter: int = clampi(completed_count if won else completed_count + 1, 1, 3)
	var elapsed: float = 0.0
	var elapsed_value: Variant = result.get("elapsed")
	if elapsed_value is int or elapsed_value is float:
		elapsed = maxf(0.0, float(elapsed_value))
	var kills: int = 0
	var kills_value: Variant = result.get("kills")
	if kills_value is int or kills_value is float:
		kills = maxi(0, int(kills_value))
	return {
		"run_id": run_id,
		"won": won,
		"sanctuary_id": sanctuary_id,
		"difficulty": difficulty_id,
		"chapter": chapter,
		"elapsed_s": snappedf(elapsed, 0.01),
		"kills": kills,
		"light": maxi(0, light),
		"at": int(Time.get_unix_time_from_system())
	}
