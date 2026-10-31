extends SceneTree

const Battle = preload("res://scripts/battle.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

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


func _run() -> void:
	print("=== Iteración 16C · snapshot de equipo en combate ===")
	var catalog_value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	_check(catalog_value is Dictionary, "carga el catálogo de objetos 16")
	if not catalog_value is Dictionary:
		quit(1)
		return
	var catalog: Dictionary = catalog_value
	_test_senda_snapshot_and_projectiles(catalog)
	_test_root_affinity_and_death_spread(catalog)
	_test_amparo_role_scope_and_barrier(catalog)
	_test_legacy_snapshot_preserves_equipment(catalog)
	if failures.is_empty():
		print("RESULT | PASS | %d checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _roster() -> Array[Dictionary]:
	return [
		{"roster_instance_id": "test:archer", "definition_id": "archer"},
		{"roster_instance_id": "test:mage", "definition_id": "mage"},
		{"roster_instance_id": "test:sentinel", "definition_id": "sentinel"}
	]


func _base_config(run_id: String, snapshot: Dictionary) -> Dictionary:
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 20261030,
		"team": ["archer", "mage", "sentinel"],
		"roster": _roster(),
		"equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"}
	}
	config.merge(snapshot, true)
	return config


func _new_battle(run_id: String, snapshot: Dictionary) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.setup(_base_config(run_id, snapshot))
	return battle


func _inventory_with_loot(catalog: Dictionary, reward_id: String, items: Array[Dictionary]) -> Variant:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var result: Dictionary = inventory.add_loot(reward_id, {"run_id": "run:" + reward_id, "items": items})
	_check(bool(result.get("accepted", false)), "el inventario crea el set de prueba %s" % reward_id)
	return inventory


func _equip(inventory: Variant, hero_id: String, slot: String, instance_id: String, transaction_id: String) -> void:
	var result: Dictionary = inventory.equip(hero_id, slot, instance_id, transaction_id)
	_check(bool(result.get("accepted", false)), "equipa %s de %s" % [slot, hero_id])


func _set_enemy_position(battle: Variant, enemy: Dictionary, point: Vector2) -> void:
	var offset: Vector2 = point - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()


func _senda_inventory(catalog: Dictionary) -> Variant:
	var inventory: Variant = _inventory_with_loot(catalog, "senda-kit", [
		{"definition_id": "senda_bond_all"},
		{"definition_id": "senda_bond_all"},
		{"definition_id": "senda_weapon_mage"}
	])
	_equip(inventory, "archer", "bond", "reward:senda-kit:0", "senda-equip-archer-bond")
	_equip(inventory, "mage", "bond", "reward:senda-kit:1", "senda-equip-mage-bond")
	_equip(inventory, "mage", "weapon", "reward:senda-kit:2", "senda-equip-mage-weapon")
	return inventory


func _root_inventory(catalog: Dictionary) -> Variant:
	var inventory: Variant = _inventory_with_loot(catalog, "raiz-kit", [
		{"definition_id": "raiz_weapon_archer"},
		{"definition_id": "raiz_bond_all"},
		{"definition_id": "raiz_bond_all"}
	])
	_equip(inventory, "archer", "weapon", "reward:raiz-kit:0", "raiz-equip-archer-weapon")
	_equip(inventory, "archer", "bond", "reward:raiz-kit:1", "raiz-equip-archer-bond")
	_equip(inventory, "mage", "bond", "reward:raiz-kit:2", "raiz-equip-mage-bond")
	return inventory


func _amparo_inventory(catalog: Dictionary) -> Variant:
	var inventory: Variant = _inventory_with_loot(catalog, "amparo-kit", [
		{"definition_id": "amparo_bond_all"},
		{"definition_id": "amparo_weapon_archer"},
		{"definition_id": "amparo_weapon_mage"}
	])
	_equip(inventory, "sentinel", "bond", "reward:amparo-kit:0", "amparo-equip-sentinel-bond")
	_equip(inventory, "archer", "weapon", "reward:amparo-kit:1", "amparo-equip-archer-weapon")
	_equip(inventory, "mage", "weapon", "reward:amparo-kit:2", "amparo-equip-mage-weapon")
	return inventory


func _test_senda_snapshot_and_projectiles(catalog: Dictionary) -> void:
	var inventory: Variant = _senda_inventory(catalog)
	var snapshot: Dictionary = inventory.build_run_snapshot(_roster())
	var affinities: Dictionary = snapshot.get("affinity_modifiers", {})
	_check(int(affinities.get("counts", {}).get("senda", 0)) == 4 and affinities.get("tiers", {}).get("senda", []) == [2, 4], "el snapshot activa Senda 2/4 con cuatro piezas del roster")
	_check((affinities.get("effects", []) as Array).size() == 2, "las dos conductas Senda llegan ya resueltas a Battle")
	var battle: Variant = _new_battle("items-senda", snapshot)
	_check(battle.content_valid, "el RunConfig con snapshot Senda carga el piloto")
	_check(is_equal_approx(battle._basic_damage(0), 21.0), "el arma propia suma daño básico al Vigía")
	_check(is_equal_approx(battle._basic_attack_range(0), 282.0), "el vínculo propio amplía el rango del Vigía y el preview")
	_check(int(battle._combat_effect_value(0, "basic", "pierce_targets", 0)) == 1, "la afinidad agrega una penetración al proyectil")
	var origin: Vector2 = battle._manual_attack_origin(0)
	var first_point: Vector2 = origin + Vector2.RIGHT * 80.0
	var second_point: Vector2 = origin + Vector2.RIGHT * 130.0
	battle._spawn_enemy(false, "sprout", 1, 1, "senda-first")
	battle._spawn_enemy(false, "sprout", 1, 1, "senda-second")
	var first: Dictionary = battle.enemies[-2]
	var second: Dictionary = battle.enemies[-1]
	_set_enemy_position(battle, first, first_point)
	_set_enemy_position(battle, second, second_point)
	first["hp"] = 200.0
	second["hp"] = 200.0
	battle.set_manual_aim(origin + Vector2.RIGHT * 200.0, false)
	battle._manual_attack(0)
	battle._update_effects(0.4)
	_check(float(first.get("hp", 200.0)) < 200.0 and float(second.get("hp", 200.0)) < 200.0, "un básico manual atraviesa y daña dos blancos alineados")
	_check(battle.manual_shots_hit == 1, "el proyectil perforante cuenta como un disparo, no como dos")
	var before_branch_effects: int = battle.effects.size()
	battle._manual_attack(0)
	battle._manual_attack(0)
	battle._manual_attack(0)
	var new_manual_projectiles: int = 0
	for effect: Dictionary in battle.effects.slice(before_branch_effects):
		if bool(effect.get("manual_projectile", false)): new_manual_projectiles += 1
	_check(new_manual_projectiles == 4, "el tercer ataque genera una rama lateral junto a los tres proyectiles principales")
	var status: Dictionary = battle.get_status()
	_check(int(status.get("affinity_modifiers", {}).get("counts", {}).get("senda", 0)) == 4 and status.get("equipment_effects", {}).has("test:archer"), "status expone afinidades y efectos por guardián sin el catálogo entero")
	var damage_before_mutation: float = battle._basic_damage(0)
	snapshot["item_loadouts"]["test:archer"]["weapon"]["definition"]["effect"]["value"] = 999
	_check(is_equal_approx(battle._basic_damage(0), damage_before_mutation), "Battle conserva una copia congelada del snapshot recibido")
	battle.queue_free()


func _test_root_affinity_and_death_spread(catalog: Dictionary) -> void:
	var inventory: Variant = _root_inventory(catalog)
	var snapshot: Dictionary = inventory.build_run_snapshot(_roster())
	var affinities: Dictionary = snapshot.get("affinity_modifiers", {})
	_check(int(affinities.get("counts", {}).get("raiz", 0)) == 4 and affinities.get("tiers", {}).get("raiz", []) == [2, 4], "el snapshot activa ambos umbrales de Raíz")
	var battle: Variant = _new_battle("items-raiz", snapshot)
	var origin: Vector2 = battle._manual_attack_origin(0)
	battle._spawn_enemy(false, "sprout", 1, 1, "raiz-hit")
	battle._spawn_enemy(false, "sprout", 1, 1, "raiz-nearby")
	var rooted: Dictionary = battle.enemies[-2]
	var nearby: Dictionary = battle.enemies[-1]
	_set_enemy_position(battle, rooted, origin + Vector2.RIGHT * 80.0)
	_set_enemy_position(battle, nearby, origin + Vector2.RIGHT * 120.0)
	rooted["hp"] = 200.0
	nearby["hp"] = 200.0
	battle.set_manual_aim(origin + Vector2.RIGHT * 180.0, false)
	battle._manual_attack(0)
	battle._update_effects(0.3)
	_check(float(rooted.get("rooted_time", 0.0)) >= 0.59 and float(rooted.get("slow_time", 0.0)) >= 0.59, "Raíz 2 aplica control breve al impacto básico")
	rooted["hp"] = 0.0
	battle._remove_dead()
	_check(float(nearby.get("rooted_time", 0.0)) >= 0.59 and float(nearby.get("slow_time", 0.0)) >= 0.59, "Raíz 4 transmite la raíz a un enemigo próximo al morir")
	_check(bool(nearby.get("root_spread_inherited", false)), "la raíz propagada queda marcada para evitar cadenas")
	var spread_event_found: bool = false
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == "roots_death_slow": spread_event_found = true
	_check(spread_event_found, "el registro identifica el efecto de muerte de Raíz")
	battle.queue_free()


func _test_amparo_role_scope_and_barrier(catalog: Dictionary) -> void:
	var inventory: Variant = _amparo_inventory(catalog)
	var snapshot: Dictionary = inventory.build_run_snapshot(_roster())
	var affinities: Dictionary = snapshot.get("affinity_modifiers", {})
	_check(int(affinities.get("counts", {}).get("amparo", 0)) == 4, "el snapshot activa Amparo 2/4 a partir de todos los guardianes desplegados")
	var battle: Variant = _new_battle("items-amparo", snapshot)
	_check(is_equal_approx(float(battle._ability_effect_value(2, "ability:sentinel:ward", "duration", 4.0)), 4.4), "el arma de Amparo extiende el ward del Paladín en 0,4 s")
	_check(is_equal_approx(float(battle._combat_effect_value_for_squad("tree", "barrier", 0.0)), 12.0), "el vínculo Amparo agrega 12 puntos a barreras del árbol")
	battle._spawn_enemy(false, "boss", 3, 3, "amparo-windup")
	var boss: Dictionary = battle.enemies.back()
	boss["hp"] = 650.0
	boss["max_hp"] = 650.0
	boss["action"] = "windup"
	boss["windup"] = 1.2
	boss["threat_active"] = true
	boss["threat_kind"] = "attack"
	var archer_origin: Vector2 = battle._manual_attack_origin(0)
	_set_enemy_position(battle, boss, archer_origin + Vector2.RIGHT * 100.0)
	battle.set_manual_aim(archer_origin + Vector2.RIGHT * 100.0, false)
	battle._manual_attack(0)
	battle._update_effects(0.25)
	_check(str(boss.get("action", "")) == "windup" and battle.interrupts_confirmed == 0, "Amparo 2 reserva la interrupción de básico al Paladín")
	var sentinel_origin: Vector2 = battle._manual_attack_origin(2)
	_set_enemy_position(battle, boss, sentinel_origin + Vector2.RIGHT * 70.0)
	boss["action"] = "windup"
	boss["windup"] = 1.2
	boss["stun_time"] = 0.0
	boss["threat_active"] = true
	battle.set_controlled_guardian("test:sentinel")
	battle.set_manual_aim(sentinel_origin + Vector2.RIGHT * 70.0, false)
	battle._manual_attack(2)
	_check(str(boss.get("action", "")) == "recover" and battle.interrupts_confirmed == 1, "el básico del Paladín interrumpe una preparación activa")
	_check(is_equal_approx(battle.run_barrier_hp, 30.0) and is_equal_approx(battle.run_barrier_remaining, 4.0), "la interrupción confirmada concede 18 de barrera más el vínculo de 12")
	var status: Dictionary = battle.get_status()
	_check(float(status.get("affinity_barrier_cooldown_remaining", 0.0)) == 12.0, "el estado publica el enfriamiento de la barrera de Amparo")
	battle.queue_free()


func _test_legacy_snapshot_preserves_equipment(catalog: Dictionary) -> void:
	var inventory: Variant = ItemInventoryScript.new(catalog, {})
	var migration: Dictionary = inventory.import_legacy_equipment({"archer": "swift", "mage": "focus", "sentinel": "balanced"}, ["balanced", "swift", "focus"], "iter16-legacy")
	_check(bool(migration.get("accepted", false)), "la migración convierte presets históricos a instancias")
	var snapshot: Dictionary = inventory.build_run_snapshot(_roster())
	var battle: Variant = _new_battle("items-legacy-presets", snapshot)
	_check(is_equal_approx(battle._equipment_modifier(0, "damage_multiplier"), 0.8) and is_equal_approx(battle._equipment_modifier(1, "damage_multiplier"), 1.4), "Battle consume el preset migrado desde el objeto y no lo duplica con equipment legacy")
	_check(int(battle._combat_effect_value(0, "basic", "pierce_targets", 0)) == 0, "una carga legacy sin afinidad no activa sinergias nuevas")
	battle.queue_free()
