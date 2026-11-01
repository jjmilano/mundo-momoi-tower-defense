extends SceneTree
## R1 de la revisión 17: reproducir si una build legal con interrupción por
## ataque básico (familia Amparo 2/2) impide que el jefe complete ataques.
## Incluye una ablación controlada sin ventana de respuesta para comparar.

const Battle = preload("res://scripts/battle.gd")
const ItemInventoryScript = preload("res://scripts/item_inventory.gd")

const STEP: float = 1.0 / 60.0
const WINDOW_S: float = 20.0
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "r1:sentinel", "definition_id": "sentinel"},
	{"roster_instance_id": "r1:archer", "definition_id": "archer"}
]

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
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items16.json"))
	_check(catalog is Dictionary, "carga el catálogo de equipo")
	if not catalog is Dictionary:
		quit(1)
		return
	var inventory: Variant = ItemInventoryScript.new(catalog)
	var loot: Dictionary = inventory.add_loot("r1-amparo", {"run_id": "r1-amparo-run", "items": [{"definition_id": "amparo_weapon_sentinel"}, {"definition_id": "amparo_bond_all"}]})
	_check(bool(loot.get("accepted", false)), "crea el set legal Amparo")
	_check(bool(inventory.equip("sentinel", "weapon", "reward:r1-amparo:0", "r1-eq-1").get("accepted", false)), "equipa el arma Amparo del Paladín")
	_check(bool(inventory.equip("sentinel", "bond", "reward:r1-amparo:1", "r1-eq-2").get("accepted", false)), "equipa el vínculo Amparo del Paladín")
	var snapshot: Dictionary = inventory.build_run_snapshot(ROSTER)
	var with_window: Dictionary = _run_scenario(snapshot, false)
	var without_window: Dictionary = _run_scenario(snapshot, true)
	var report: Dictionary = {
		"window_s": WINDOW_S,
		"with_window": with_window,
		"without_window": without_window
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence/iteracion-17/r1"))
	var file: FileAccess = FileAccess.open("res://evidence/iteracion-17/r1/boss-lock.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("BOSS_LOCK | " + JSON.stringify(report))
	_check(bool(with_window.get("interrupt_enabled", false)), "el básico del Paladín puede interrumpir preparaciones")
	_check(int(with_window.get("started", 0)) > 0, "el jefe inicia ataques durante la ventana")
	_check(int(with_window.get("impacts", 0)) > 0, "con ventana, el jefe completa al menos un ataque")
	_check(int(with_window.get("tree_hits", 0)) > 0, "con ventana, un ataque completado llega al árbol")
	_check(int(without_window.get("impacts", 0)) == 0, "sin ventana de respuesta se reproduce el bloqueo (0 impactos)")
	_check(int(without_window.get("interrupted", 0)) > 0, "la ablación confirma que los básicos cancelan sin ventana")
	_finish()


func _run_scenario(snapshot: Dictionary, force_no_window: bool) -> Dictionary:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	var config: Dictionary = {
		"run_id": "r1-boss-lock-%s" % ("nowindow" if force_no_window else "window"),
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 2,
		"eligible_guardian_count": 2,
		"seed": 42,
		"team": ["sentinel", "archer"],
		"roster": ROSTER.duplicate(true)
	}
	config.merge(snapshot, true)
	battle.setup(config)
	if not bool(battle.content_valid):
		battle.free()
		return {"error": battle.content_errors}
	battle.start_battle()
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	battle.run_progression_enabled = false
	battle.progression = null
	var interrupt_enabled: bool = bool(battle._combat_effect_value(0, "basic", "interrupt_windup", false))
	battle._spawn_enemy(false, "boss", 0, -1)
	var boss: Dictionary = battle.enemies[-1]
	boss["distance"] = 40.0
	boss["angle"] = 0.0
	battle.set_controlled_guardian("r1:sentinel")
	var steps: int = int(WINDOW_S / STEP)
	for step_index: int in range(steps):
		if float(boss.get("hp", 0.0)) <= 0.0:
			break
		if force_no_window:
			# Ablación: simula el contrato anterior sin ventana tras un básico.
			boss["basic_interrupt_immunity"] = 0.0
		battle.set_manual_aim(battle._enemy_position(boss), true)
		battle.step(STEP)
	var started: int = _count(battle, "boss_telegraph")
	var interrupted: int = 0
	var impacts: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) != "threat_resolved" or str(event.get("action", "")) != "windup":
			continue
		var outcome: String = str(event.get("outcome", ""))
		if outcome == "interrupted":
			interrupted += 1
		elif outcome == "impact":
			impacts += 1
	var report: Dictionary = {
		"interrupt_enabled": interrupt_enabled,
		"started": started,
		"interrupted": interrupted,
		"impacts": impacts,
		"tree_hits": _count(battle, "tree_hit"),
		"manual_attacks": int(battle.manual_basic_attacks),
		"manual_hits": int(battle.manual_shots_hit),
		"boss_hp": snappedf(float(boss.get("hp", 0.0)), 0.1),
		"boss_action": str(boss.get("action", ""))
	}
	battle.free()
	return report


func _count(battle: Variant, event_type: String) -> int:
	var total: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type:
			total += 1
	return total


func _finish() -> void:
	if failures.is_empty():
		print("RESULT | PASS | %d boss-lock checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)
