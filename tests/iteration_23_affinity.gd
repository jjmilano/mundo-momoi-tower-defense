extends SceneTree

# Iteracion 23 · F3: afinidades 2/4/6 y dominio de familia.
# Verifica tiers, efectos de dominio en la foto congelada, wiring de batalla
# (Senda perforante, Raiz expansiva, Amparo protector) y techo de dano total.
# Evidencia A (contratos del codigo) + B (comportamiento simulado).

const ItemInventoryScript = preload("res://scripts/item_inventory.gd")
const ExpeditionStoreScript = preload("res://scripts/expedition_store.gd")
const Battle = preload("res://scripts/battle.gd")
const SCENARIO_ID := "iteration_20_horde"
const SCENARIO_FILE := "res://data/scenarios/iteration_20_horde.json"
const CENTER := Vector2(450.0, 350.0)
const FIXED_DT := 1.0 / 60.0
const HEROES: Array[String] = ["archer", "mage", "sentinel"]
const FAMILIES: Array[String] = ["senda", "raiz", "amparo"]

var checks: int = 0
var failures: Array[String] = []
var catalog: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | ", label)
	else:
		failures.append(label)
		push_error("FAIL | " + label)

func _run() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	if not raw is Dictionary:
		_check(false, "items16.json se puede leer")
		_finish()
		return
	catalog = raw
	_test_tiers()
	_test_snapshot_effects()
	_test_store_wrapper()
	_test_senda_wiring()
	_test_raiz_wiring()
	_test_amparo_wiring()
	_test_total_damage_ceiling()
	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("RESULT | PASS | %d iteration 23 affinity checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print("  - ", failure)
		quit(1)

# --- fixtures ---------------------------------------------------------------

func _weapon_id(family: String, hero: String) -> String:
	return "%s_weapon_%s" % [family, hero]

func _bond_id(family: String) -> String:
	return "%s_bond_all" % family

func _make_inventory(family: String, pieces: int) -> Variant:
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var items: Array = []
	var plan: Array = []
	if pieces == 2:
		items = [{"definition_id": _weapon_id(family, "archer")}, {"definition_id": _bond_id(family)}]
		plan = [["archer", "weapon", 0], ["archer", "bond", 1]]
	elif pieces == 4:
		items = [
			{"definition_id": _weapon_id(family, "archer")},
			{"definition_id": _weapon_id(family, "mage")},
			{"definition_id": _bond_id(family)},
			{"definition_id": _bond_id(family)},
		]
		plan = [["archer", "weapon", 0], ["archer", "bond", 2], ["mage", "weapon", 1], ["mage", "bond", 3]]
	elif pieces == 6:
		items = [
			{"definition_id": _weapon_id(family, "archer")},
			{"definition_id": _weapon_id(family, "mage")},
			{"definition_id": _weapon_id(family, "sentinel")},
			{"definition_id": _bond_id(family)},
			{"definition_id": _bond_id(family)},
			{"definition_id": _bond_id(family)},
		]
		plan = [
			["archer", "weapon", 0], ["archer", "bond", 3],
			["mage", "weapon", 1], ["mage", "bond", 4],
			["sentinel", "weapon", 2], ["sentinel", "bond", 5],
		]
	if items.is_empty():
		return inventory
	var added: Dictionary = inventory.call("add_loot", "affinity:%s:%d" % [family, pieces], {"items": items})
	if not bool(added.get("accepted", false)):
		push_error("fixture add_loot rechazado: %s" % str(added.get("reason", "")))
		return inventory
	var instance_ids: Array = added.get("instance_ids", [])
	var equip_errors: int = 0
	for entry: Array in plan:
		var hero: String = str(entry[0])
		var slot: String = str(entry[1])
		var index: int = int(entry[2])
		var instance_id: String = str(instance_ids[index])
		var result: Dictionary = inventory.call("equip", hero, slot, instance_id, "affinity-equip:%s:%d" % [family, index])
		if not bool(result.get("accepted", false)):
			equip_errors += 1
	if equip_errors > 0:
		push_error("fixture equip fallo %d vez/veces (%s %d)" % [equip_errors, family, pieces])
	return inventory

func _roster() -> Array:
	var roster: Array = []
	for hero: String in HEROES:
		roster.append({"roster_instance_id": "affinity:%s" % hero, "definition_id": hero, "post_id": "north"})
	return roster

func _snapshot(family: String, pieces: int) -> Dictionary:
	var inventory: Variant = _make_inventory(family, pieces)
	return inventory.call("build_run_snapshot", _roster())

func _battle_config(snapshot: Dictionary, seed_value: int) -> Dictionary:
	var roster: Array = _roster()
	var team: Array = []
	for entry: Dictionary in roster:
		team.append(str(entry["definition_id"]))
	return {
		"run_id": "affinity-23-%d" % seed_value,
		"scenario_id": SCENARIO_ID,
		"scenario_file": SCENARIO_FILE,
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"guardian_auto_attacks_enabled": true,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": seed_value,
		"team": team,
		"roster": roster,
		"selected_guardian_instance_id": "affinity:sentinel",
		"talents": {"archer": 0, "mage": 0, "sentinel": 0},
		"equipment": {"archer": "balanced", "mage": "balanced", "sentinel": "balanced"},
		"tree_addons": false,
		"addon_loadout": [],
		"tree_progress_modifiers": {},
		"item_loadouts": snapshot.get("item_loadouts", {}),
		"item_definitions": snapshot.get("item_definitions", {}),
		"affinity_modifiers": snapshot.get("affinity_modifiers", {}),
	}

func _new_battle(snapshot: Dictionary, seed_value: int) -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup(_battle_config(snapshot, seed_value))
	battle.start_battle()
	return battle

# --- tiers y snapshot -------------------------------------------------------

func _expected_tier(pieces: int) -> int:
	return pieces

func _test_tiers() -> void:
	for family: String in FAMILIES:
		for pieces: int in [0, 2, 4, 6]:
			var inventory: Variant = _make_inventory(family, pieces)
			var count: int = int(inventory.call("resolve_affinities", HEROES).get("counts", {}).get(family, 0))
			if pieces == 0:
				_check(count <= 1, "%s sin piezas de botin cuenta solo el starter (%d)" % [family, count])
			else:
				_check(count >= pieces, "%s con %d piezas equipadas cuenta al menos %d (obtenido %d)" % [family, pieces, pieces, count])
			_check(int(inventory.call("affinity_tier", family, count)) == _expected_tier(pieces),
				"%s: affinity_tier(%d) == %d" % [family, count, _expected_tier(pieces)])
			_check(int(inventory.call("affinity_tier", family, 1)) == 0, "%s: 1 pieza sigue en tier 0" % family)
			_check(int(inventory.call("affinity_tier", family, 99)) == 6, "%s: mas de 6 piezas no pasa de 6" % family)

func _test_snapshot_effects() -> void:
	var expected_stat := {"senda": "dominion_pierce", "raiz": "dominion_root_splash", "amparo": "dominion_barrier"}
	for family: String in FAMILIES:
		var snapshot: Dictionary = _snapshot(family, 6)
		var affinity: Dictionary = snapshot.get("affinity_modifiers", {})
		var tiers: Dictionary = affinity.get("tiers", {})
		var family_tiers: Array = tiers.get(family, [])
		_check(6 in family_tiers, "%s: snapshot incluye tier 6" % family)
		var found_dominion: bool = false
		for effect: Dictionary in affinity.get("effects", []):
			if int(effect.get("threshold", 0)) == 6 and str(effect.get("effect", {}).get("stat", "")) == str(expected_stat[family]):
				found_dominion = true
		_check(found_dominion, "%s: efecto de dominio presente en la foto congelada" % family)
		_check(int(affinity.get("counts", {}).get(family, 0)) >= 6, "%s: counts de familia >= 6" % family)
	var baseline: Dictionary = _snapshot("senda", 0)
	var baseline_tiers: Dictionary = baseline.get("affinity_modifiers", {}).get("tiers", {})
	var any_tier: bool = false
	for key: Variant in baseline_tiers.keys():
		if not (baseline_tiers[key] as Array).is_empty():
			any_tier = true
	_check(not any_tier, "sin piezas no hay tiers activos")

func _test_store_wrapper() -> void:
	var path: String = "user://iteration_23_affinity_%d/profile.json" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var store: Variant = ExpeditionStoreScript.new(path)
	_check(int(store.call("affinity_tier", "senda", 6)) == 6, "ExpeditionStore.affinity_tier delega en el inventario")
	_check(int(store.call("affinity_tier", "raiz", 4)) == 4, "ExpeditionStore.affinity_tier reconoce 4 piezas")
	_check(int(store.call("affinity_tier", "amparo", 2)) == 2, "ExpeditionStore.affinity_tier reconoce 2 piezas")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_base_dir())

# --- wiring de batalla ------------------------------------------------------

func _test_senda_wiring() -> void:
	var battle: Variant = _new_battle(_snapshot("senda", 6), 42)
	var slot: int = 0
	battle.basic_attack_counts[slot] = 3
	battle.call("_spawn_manual_projectile", slot, CENTER, Vector2.RIGHT, 120.0, 10.0, Color.WHITE, 0.0, false, false)
	var effect: Dictionary = battle.effects[battle.effects.size() - 1]
	_check(bool(effect.get("manual_dominion_pierce", false)), "Senda 6: el tercer basico activa perforacion de dominio")
	_check(int(effect.get("manual_hits_remaining", 0)) == 3, "Senda 6: el disparo de dominio atraviesa hasta 3 objetivos")
	_check(is_equal_approx(float(effect.get("manual_pierce_ratio", 0.0)), 0.6), "Senda 6: los impactos extra pegan al 60 %")
	battle.basic_attack_counts[slot] = 1
	battle.call("_spawn_manual_projectile", slot, CENTER, Vector2.RIGHT, 120.0, 10.0, Color.WHITE, 0.0, false, false)
	var mid: Dictionary = battle.effects[battle.effects.size() - 1]
	_check(not bool(mid.get("manual_dominion_pierce", false)), "Senda 6: sin tercer basico no hay dominio")
	_check(int(mid.get("manual_hits_remaining", 0)) == 2, "Senda 6: el basico normal conserva 2 impactos (piezas 2)")
	var tier4: Variant = _new_battle(_snapshot("senda", 4), 42)
	tier4.basic_attack_counts[0] = 3
	tier4.call("_spawn_manual_projectile", 0, CENTER, Vector2.RIGHT, 120.0, 10.0, Color.WHITE, 0.0, false, false)
	var tier4_effect: Dictionary = tier4.effects[tier4.effects.size() - 1]
	_check(not bool(tier4_effect.get("manual_dominion_pierce", false)), "Senda 4: sin umbral 6 no hay dominio")
	_check(int(tier4_effect.get("manual_hits_remaining", 0)) == 2, "Senda 4: mantiene el efecto de 2 piezas")
	battle.queue_free()
	tier4.queue_free()

func _test_raiz_wiring() -> void:
	var battle: Variant = _new_battle(_snapshot("raiz", 6), 42)
	battle.enemies.clear()
	battle.call("_spawn_enemy", false, "sprout", -1, 1)
	var enemy: Dictionary = battle.enemies[0]
	enemy["distance"] = 40.0
	enemy["angle"] = 0.0
	var target: Vector2 = battle.call("_enemy_position", enemy)
	var slot: int = 0
	battle.call("_spawn_manual_projectile", slot, CENTER, Vector2.RIGHT, 120.0, 1.0, Color.WHITE, 60.0, false, false)
	var effect: Dictionary = battle.effects[battle.effects.size() - 1]
	_check(bool(effect.get("manual_dominion_root", false)), "Raiz 6: la foto marca dominio de raiz en el basico")
	battle.call("_resolve_manual_projectile_impact", effect, target, -1)
	_check(float(enemy.get("rooted_time", 0.0)) >= 0.35, "Raiz 6: el splash del dominio enraiza al menos 0,35 s")
	_check(int(battle.dominion_root_applications) >= 1, "Raiz 6: se contabiliza la aplicacion de dominio")
	_check(float(enemy.get("hp", 0.0)) > 0.0, "Raiz 6: el enemigo de prueba sobrevive para observar la raiz")
	var tier4: Variant = _new_battle(_snapshot("raiz", 4), 42)
	tier4.enemies.clear()
	tier4.call("_spawn_enemy", false, "sprout", -1, 1)
	var tier4_effect: Dictionary = {"source_slot": 0, "manual_splash": 60.0, "manual_hit_enemy_ids": [], "manual_damage": 1.0, "manual_hit_count": 0, "manual_impact_zone": false, "manual_dominion_pierce": false, "manual_dominion_root": false, "manual_root_duration": 0.0, "color": Color.WHITE}
	tier4.call("_resolve_manual_projectile_impact", tier4_effect, CENTER + Vector2(40.0, 0.0), -1)
	_check(int(tier4.dominion_root_applications) == 0, "Raiz 4: sin umbral 6 no aplica raiz de dominio")
	battle.queue_free()
	tier4.queue_free()

func _test_amparo_wiring() -> void:
	var battle: Variant = _new_battle(_snapshot("amparo", 6), 42)
	_check(bool(battle.call("_any_guardian_guarding")), "Amparo 6: el Paladin empieza en guardia")
	var effects_seen: Array = battle.get("affinity_effects")
	var dominion_seen: bool = false
	for effect: Dictionary in effects_seen:
		if str(effect.get("stat", "")) == "dominion_barrier":
			dominion_seen = true
	_check(dominion_seen, "Amparo 6: la batalla recibe el efecto dominion_barrier")
	var tree_barrier: Variant = battle.call("_combat_effect_value", 0, "interrupt", "tree_barrier", {})
	print("[F3] amparo tree_barrier=", str(tree_barrier), " dominion=", str(battle.call("_affinity_dominion_effect", "dominion_barrier")))
	battle.call("_apply_affinity_tree_barrier")
	print("[F3] amparo barrera=", str(battle.run_barrier_hp), " grants=", str(battle.dominion_barrier_grants))
	# 18 base + 3 vinculos x 12 = 54; con dominio x1,5 = 81.
	_check(is_equal_approx(float(battle.run_barrier_hp), 81.0), "Amparo 6: barrera (18 + 3x12) x 1,5 = 81")
	_check(is_equal_approx(float(battle.call("_affinity_barrier_floor")), 6.0), "Amparo 6: suelo de barrera 6")
	_check(int(battle.dominion_barrier_grants) >= 1, "Amparo 6: se contabiliza la concesion de dominio")
	_check(float(battle.run_barrier_hp) >= float(battle.call("_affinity_barrier_floor")), "Amparo 6: la barrera respeta el suelo de 6")
	var tier4: Variant = _new_battle(_snapshot("amparo", 4), 42)
	tier4.call("_apply_affinity_tree_barrier")
	# 18 base + 2 vinculos x 12 = 42, sin multiplicador de dominio.
	_check(is_equal_approx(float(tier4.run_barrier_hp), 42.0), "Amparo 4: barrera 18 + 2x12 = 42 sin dominio")
	_check(int(tier4.dominion_barrier_grants) == 0, "Amparo 4: sin umbral 6 no hay dominio")
	battle.queue_free()
	tier4.queue_free()

# --- techo de dano total ----------------------------------------------------

func _focus_point(battle: Variant) -> Vector2:
	var enemies: Array = battle.get("enemies")
	var best_enemy: Dictionary = {}
	var best_distance: float = INF
	for enemy: Dictionary in enemies:
		if float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		var position: Vector2 = battle.call("_enemy_position", enemy)
		var distance: float = position.distance_to(CENTER)
		if distance < best_distance:
			best_distance = distance
			best_enemy = enemy
	if best_enemy.is_empty():
		return CENTER
	return battle.call("_enemy_position", best_enemy)

func _simulate(snapshot: Dictionary, seed_value: int, seconds: float) -> Dictionary:
	var battle: Variant = _new_battle(snapshot, seed_value)
	var ticks: int = int(seconds / FIXED_DT)
	var aim_clock: float = 0.0
	var no_progress_guard: int = 0
	for _tick: int in range(ticks):
		if bool(battle.get("finished")):
			break
		if bool(battle.get("awaiting_choice")):
			var skipped_any: bool = false
			for _choice_guard: int in range(8):
				var progression: Variant = battle.get("progression")
				if progression == null or not is_instance_valid(progression):
					break
				var pending: Array = progression.get_state().get("pending_choices", [])
				if pending.is_empty():
					break
				var choice_id: String = str(pending[0].get("choice_id", ""))
				var skipped: Dictionary = battle.skip_run_choice(choice_id)
				if not bool(skipped.get("accepted", false)):
					break
				skipped_any = true
			if bool(battle.get("awaiting_choice")) and not skipped_any:
				no_progress_guard += 1
				if no_progress_guard > 2:
					break
			else:
				no_progress_guard = 0
		if bool(battle.get("running")) and not bool(battle.get("awaiting_choice")):
			aim_clock -= FIXED_DT
			if aim_clock <= 0.0:
				aim_clock = 0.1
				battle.set_manual_aim(_focus_point(battle), true)
		battle.step(FIXED_DT)
	var result: Dictionary = {
		"useful_damage": float(battle.get("damage_useful")),
		"kills": int(battle.get("kills")),
		"dominion_pierce_hits": int(battle.get("dominion_pierce_hits")),
		"dominion_root_applications": int(battle.get("dominion_root_applications")),
		"dominion_barrier_grants": int(battle.get("dominion_barrier_grants")),
	}
	battle.queue_free()
	return result

func _test_total_damage_ceiling() -> void:
	var before: Dictionary = _simulate(_snapshot("senda", 0), 42, 45.0)
	var mid: Dictionary = _simulate(_snapshot("senda", 4), 42, 45.0)
	var full: Dictionary = _simulate(_snapshot("senda", 6), 42, 45.0)
	print("[F3] dano util 45 s seed 42: base=%s 4p=%s 6p=%s" % [str(before["useful_damage"]), str(mid["useful_damage"]), str(full["useful_damage"])])
	_check(full["useful_damage"] <= before["useful_damage"] * 1.25 + 1.0, "Senda 6: el dano total no supera +25 % sobre el equipo base")
	_check(mid["useful_damage"] <= before["useful_damage"] * 1.25 + 1.0, "Senda 4: el dano total no supera +25 % sobre el equipo base")
	_check(full["kills"] >= 1, "Senda 6: la corrida de 45 s mata al menos un enemigo")
	# Nota: en el perfil tree_command el ataque manual lo ejecuta el arbol (slot -1),
	# por eso el rol de Senda se evidencia en el wiring determinista de arriba y no en
	# el contador de combate real; el techo de dano total se mide igual con el mismo seed.
