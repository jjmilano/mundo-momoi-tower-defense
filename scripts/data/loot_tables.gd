extends RefCounted
## Tabla de botín, calidad y nivel de pieza para Mundo Momoi (F2).
##
## Los datos viven en `data/balance/loot_tables.json`. Este servicio es puro
## (RefCounted, sin autoload) para poder usarse desde el guardado, el refugio y
## los tests headless. La selección de la definición concreta sigue viviendo en
## ExpeditionStore; aquí solo se resuelven probabilidades, nivel y valor de venta.

const DEFAULT_DIR: String = "res://data/balance"
const FILE_NAME: String = "loot_tables.json"
const RARITY_IDS: Array[String] = ["common", "uncommon", "rare", "unique"]
const REQUIRED_SOURCES: Array[String] = ["normal", "elite", "boss"]

var data: Dictionary = {}
var errors: Array[String] = []
var loaded: bool = false
var _directory: String = DEFAULT_DIR


func _init(directory: String = DEFAULT_DIR) -> void:
	_directory = directory


func load_all() -> bool:
	data = {}
	errors = []
	loaded = false
	var path: String = _directory.path_join(FILE_NAME)
	if not FileAccess.file_exists(path):
		errors.append("Falta el archivo %s." % path)
		return false
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if not parsed is Dictionary:
		errors.append("%s no contiene un objeto JSON válido." % path)
		return false
	data = parsed
	errors = validate()
	loaded = errors.is_empty()
	return loaded


func validate() -> Array[String]:
	var found: Array[String] = []
	if not _is_integer(data.get("schema_version")) or int(data.get("schema_version")) != 1:
		found.append("schema_version debe ser 1.")
	var item_level: Variant = data.get("item_level")
	if not item_level is Dictionary:
		found.append("Falta el bloque item_level.")
	else:
		var level: Dictionary = item_level
		if not _is_integer(level.get("min")) or int(level.get("min")) < 1:
			found.append("item_level.min debe ser un entero >= 1.")
		if not _is_integer(level.get("max")) or int(level.get("max")) < 1:
			found.append("item_level.max debe ser un entero >= 1.")
		if _is_integer(level.get("min")) and _is_integer(level.get("max")) and int(level.get("min")) > int(level.get("max")):
			found.append("item_level.min no puede superar item_level.max.")
		if not _is_number(level.get("stat_gain_per_level")) or float(level.get("stat_gain_per_level")) < 0.0:
			found.append("item_level.stat_gain_per_level debe ser >= 0.")
	var run_drops: Variant = data.get("run_drops")
	if not run_drops is Dictionary:
		found.append("Falta el bloque run_drops.")
	else:
		var drops: Dictionary = run_drops
		if not _is_number(drops.get("reference_duration_s")) or float(drops.get("reference_duration_s")) <= 0.0:
			found.append("run_drops.reference_duration_s debe ser > 0.")
		if not _is_integer(drops.get("min_drops")) or not _is_integer(drops.get("max_drops")):
			found.append("run_drops.min_drops y max_drops deben ser enteros.")
		elif int(drops.get("min_drops")) < 0 or int(drops.get("min_drops")) > int(drops.get("max_drops")):
			found.append("run_drops.min_drops no puede superar max_drops.")
	var rarities: Variant = data.get("rarities")
	if not rarities is Dictionary:
		found.append("Falta el bloque rarities.")
	else:
		for rarity_id: String in RARITY_IDS:
			var profile: Variant = rarities.get(rarity_id)
			if not profile is Dictionary:
				found.append("Falta la rareza %s." % rarity_id)
				continue
			if not _is_number(profile.get("quality")) or float(profile.get("quality")) <= 0.0:
				found.append("rarities.%s.quality debe ser > 0." % rarity_id)
			if not _is_integer(profile.get("sell_base")) or int(profile.get("sell_base")) < 0:
				found.append("rarities.%s.sell_base debe ser un entero >= 0." % rarity_id)
			if not _is_integer(profile.get("affix_count")) or int(profile.get("affix_count")) < 0:
				found.append("rarities.%s.affix_count debe ser un entero >= 0." % rarity_id)
	var sources: Variant = data.get("sources")
	if not sources is Dictionary:
		found.append("Falta el bloque sources.")
	else:
		for source_id: String in REQUIRED_SOURCES:
			var weights: Variant = sources.get(source_id)
			if not weights is Dictionary:
				found.append("Falta la fuente %s." % source_id)
				continue
			var total: int = 0
			var has_weight: bool = false
			for rarity_id: String in RARITY_IDS:
				if weights.has(rarity_id):
					has_weight = true
					if not _is_integer(weights[rarity_id]) or int(weights[rarity_id]) < 0:
						found.append("sources.%s.%s debe ser un entero >= 0." % [source_id, rarity_id])
						continue
					total += int(weights[rarity_id])
			if not has_weight:
				found.append("sources.%s no declara ninguna rareza." % source_id)
			elif total <= 0:
				found.append("sources.%s no puede tener peso total cero." % source_id)
	var deal: Variant = data.get("market_deal")
	if not deal is Dictionary:
		found.append("Falta el bloque market_deal.")
	else:
		if not _is_integer(deal.get("every_restocks")) or int(deal.get("every_restocks")) < 2:
			found.append("market_deal.every_restocks debe ser un entero >= 2.")
		if not _is_integer(deal.get("discount_percent")) or int(deal.get("discount_percent")) <= 0 or int(deal.get("discount_percent")) >= 100:
			found.append("market_deal.discount_percent debe estar entre 1 y 99.")
	return found


func rarity_ids() -> Array[String]:
	return RARITY_IDS.duplicate()


func item_level_min() -> int:
	return int(data.get("item_level", {}).get("min", 1))


func item_level_max() -> int:
	return int(data.get("item_level", {}).get("max", 12))


func stat_gain_per_level() -> float:
	return float(data.get("item_level", {}).get("stat_gain_per_level", 0.0))


func radius_gain_per_level() -> float:
	return float(data.get("item_level", {}).get("radius_gain_per_level", 0.0))


func rarity_profile(rarity: String) -> Dictionary:
	var rarities: Variant = data.get("rarities", {})
	if rarities is Dictionary and rarities.get(rarity) is Dictionary:
		return rarities[rarity].duplicate(true)
	return {}


func rarity_quality(rarity: String) -> float:
	return float(rarity_profile(rarity).get("quality", 1.0))


func rarity_sell_base(rarity: String) -> int:
	return int(rarity_profile(rarity).get("sell_base", 0))


func source_weights(source: String) -> Dictionary:
	var sources: Variant = data.get("sources", {})
	if sources is Dictionary and sources.get(source) is Dictionary:
		return sources[source].duplicate(true)
	return {}


func total_weight(source: String) -> int:
	var weights: Dictionary = source_weights(source)
	var total: int = 0
	for rarity_id: String in RARITY_IDS:
		if weights.has(rarity_id) and _is_integer(weights[rarity_id]):
			total += int(weights[rarity_id])
	return total


func roll_rarity(source: String, rng: RandomNumberGenerator) -> String:
	var weights: Dictionary = source_weights(source)
	var total: int = total_weight(source)
	if total <= 0:
		return "common"
	var roll: int = rng.randi_range(0, total - 1)
	var accumulated: int = 0
	for rarity_id: String in RARITY_IDS:
		if not weights.has(rarity_id):
			continue
		accumulated += int(weights[rarity_id])
		if roll < accumulated:
			return rarity_id
	return RARITY_IDS[RARITY_IDS.size() - 1]


func item_level_for(chapter_index: int, rng: RandomNumberGenerator) -> int:
	var chapter: int = clampi(chapter_index, 1, 3)
	var base: int = 1 + (chapter - 1) * 3
	var jitter: int = rng.randi_range(0, 2)
	return clampi(base + jitter, item_level_min(), item_level_max())


func stat_multiplier(rarity: String, item_level: int) -> float:
	var level: int = clampi(item_level, item_level_min(), item_level_max())
	return rarity_quality(rarity) * (1.0 + float(level - 1) * stat_gain_per_level())


func sell_value(rarity: String, item_level: int, rank: int) -> int:
	var level: int = clampi(item_level, item_level_min(), item_level_max())
	var rank_value: int = maxi(rank, 1)
	var base: int = rarity_sell_base(rarity) + level
	if base < 0 or rank_value > 2147483647 / maxi(base, 1):
		return 2147483647
	return base * rank_value


func drops_for_run(elapsed_seconds: float) -> int:
	var run_drops: Dictionary = data.get("run_drops", {})
	var reference: float = maxf(float(run_drops.get("reference_duration_s", 180.0)), 1.0)
	var minimum: int = int(run_drops.get("min_drops", 0))
	var maximum: int = maxi(int(run_drops.get("max_drops", 0)), minimum)
	var progress: float = clampf(elapsed_seconds / reference, 0.0, 1.0)
	var count: int = roundi(progress * float(maximum))
	return clampi(count, minimum, maximum)


func market_deal_every_restocks() -> int:
	return int(data.get("market_deal", {}).get("every_restocks", 3))


func market_deal_discount_percent() -> int:
	return int(data.get("market_deal", {}).get("discount_percent", 50))


func market_deal_active(cycle: int) -> bool:
	var every: int = market_deal_every_restocks()
	return cycle > 0 and every > 0 and cycle % every == 0


func deal_price(base_price: int) -> int:
	var discount: int = clampi(market_deal_discount_percent(), 1, 99)
	var discounted: int = int(floor(float(base_price) * float(100 - discount) / 100.0))
	return maxi(1, discounted)


func _is_integer(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		return is_finite(value) and floor(value) == value
	return false


func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
