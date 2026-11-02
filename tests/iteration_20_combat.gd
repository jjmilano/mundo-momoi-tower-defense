extends SceneTree
## Contrato del perfil tree_command_20: básicos independientes, foco de skills y presión intacta.

const Battle = preload("res://scripts/battle.gd")
const WARD_ID: String = "ability:sentinel:ward"
const EVOLUTION_ID: String = "evolution_sentinel_ward_rebuff"
const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "test:archer", "definition_id": "archer", "post_id": "north"},
	{"roster_instance_id": "test:mage", "definition_id": "mage", "post_id": "east"},
	{"roster_instance_id": "test:sentinel", "definition_id": "sentinel", "post_id": "south"}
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
	var geometry: Variant = _new_battle("iter20-geometry")
	if geometry != null:
		_test_contract_and_geometry(geometry)
		geometry.queue_free()
	var addons: Variant = _new_battle("iter20-no-addons", false, true)
	if addons != null:
		_test_new_profile_ignores_saved_addons(addons)
		addons.queue_free()

	var tree: Variant = _new_battle("iter20-tree-basic")
	if tree != null:
		_test_tree_basic_is_independent(tree)
		tree.queue_free()

	var guardians: Variant = _new_battle("iter20-guardian-basics")
	if guardians != null:
		_test_guardians_attack_simultaneously(guardians)
		guardians.queue_free()

	var targeting: Variant = _new_battle("iter20-targeting")
	if targeting != null:
		_test_role_targeting_and_reach(targeting)
		targeting.queue_free()

	var retention: Variant = _new_battle("iter20-retention", true)
	if retention != null:
		_test_equipment_upgrades_and_record(retention)
		retention.queue_free()

	var evolution: Variant = _new_battle("iter20-evolution")
	if evolution != null:
		_test_paladin_evolution_on_auto_basic(evolution)
		evolution.queue_free()

	var timing: Variant = _new_battle("iter20-timing")
	if timing != null:
		_test_pause_card_and_finish_gates(timing)
		timing.queue_free()

	if failures.is_empty():
		print("RESULT | PASS | %d iteration 20 combat checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d iteration 20 combat checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _new_battle(run_id: String, with_equipment_snapshot: bool = false, with_legacy_addons: bool = false) -> Variant:
	var item_definition: Dictionary = {
		"id": "senda_weapon_archer",
		"effect": {"target": "basic", "stat": "damage", "operation": "add", "value": 2}
	}
	var config: Dictionary = {
		"run_id": run_id,
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"combat_profile_id": "tree_command_20",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"deployment_mode": "legacy_static",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true),
		"equipment": {"archer": "focus", "mage": "swift", "sentinel": "balanced"},
		"tree_addons": with_legacy_addons,
		"addon_loadout": ["thorn", "frost"] if with_legacy_addons else []
	}
	if with_equipment_snapshot:
		config["item_definitions"] = {"senda_weapon_archer": item_definition.duplicate(true)}
		config["item_loadouts"] = {
			"test:archer": {
				"weapon": {
					"instance": {"definition_id": "senda_weapon_archer", "rank": 1},
					"definition": item_definition.duplicate(true)
				}
			}
		}
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.setup(config)
	_check(bool(battle.content_valid), "Battle acepta la configuración aislada tree_command_20")
	if not bool(battle.content_valid):
		battle.queue_free()
		return null
	battle.start_battle()
	battle.set_process(false)
	battle.set_physics_process(false)
	battle.encounter_schedule.clear()
	battle.run_spawn_queue.clear()
	battle.enemies.clear()
	battle.effects.clear()
	battle.spawn_timer = 999.0
	battle.run_spawn_cooldown = 999.0
	return battle


func _test_contract_and_geometry(battle: Variant) -> void:
	var status: Dictionary = battle.get_status()
	_check(str(status.get("combat_profile_id", "")) == "tree_command_20", "el estado expone el ID estable del perfil")
	_check(bool(status.get("guardian_auto_attacks_enabled", false)), "el estado confirma básicos automáticos de guardianes")
	_check(str(status.get("selected_guardian_instance_id", "")) == "test:archer", "el primer guardián de la plantilla inicia seleccionado para skills")
	_check(str(battle.combat_loadout.get("combat_profile_id", "")) == "tree_command_20", "el perfil se guarda dentro de la carga de combate")
	var positions: Array[Vector2] = []
	for slot: int in range(3):
		var position: Vector2 = battle._slot_position(slot)
		positions.append(position)
		_check(is_equal_approx(position.distance_to(battle.CENTER), 132.0), "el guardián %d ocupa su ancla del anillo" % slot)
	for left: int in range(positions.size()):
		for right: int in range(left + 1, positions.size()):
			_check(positions[left].distance_to(positions[right]) >= 196.0, "las anclas %d y %d conservan separación mínima" % [left, right])
	_check(str(battle.combat_profile_data.guardian_formation.get("formation_id", "")) == "tree_guardian_ring_v1", "la geometría tiene un ID de formación propio")


func _test_new_profile_ignores_saved_addons(battle: Variant) -> void:
	_check(not bool(battle.get("tree_addons")), "el perfil nuevo desactiva add-ons aunque el save viejo los marque activos")
	_check((battle.get("addon_loadout") as Array).is_empty(), "la carga de add-ons del combate nuevo queda vacía")
	var record: Dictionary = battle.get_combat_record({"outcome": "abandoned", "won": false})
	var saved_loadout: Dictionary = record.get("loadout", {})
	_check(not bool(saved_loadout.get("tree_addons", true)) and saved_loadout.get("addon_loadout", ["unexpected"]).is_empty(), "el recibo no atribuye add-ons al combate 20")


func _test_tree_basic_is_independent(battle: Variant) -> void:
	var origin: Vector2 = battle._tree_basic_origin()
	var target: Dictionary = _spawn_at(battle, "sprout", 0, origin + Vector2(80.0, 0.0))
	for slot: int in range(battle.attack_timers.size()): battle.attack_timers[slot] = 10.0
	var requested: Vector2 = _enemy_position(battle, target)
	_check(battle.set_selected_guardian("test:sentinel"), "se puede seleccionar otro guardián para sus poderes")
	var selected_before: String = str(battle.get_status().get("selected_guardian_instance_id", ""))
	battle.set_manual_aim(requested, false)
	var preview: Dictionary = battle.get_tree_aim_preview()
	_check(bool(preview.get("valid", false)) and bool(preview.get("in_range", false)), "el árbol muestra el punto solicitado dentro de rango")
	_check(preview.get("requested_position", Vector2.ZERO).is_equal_approx(requested), "el preview conserva el objetivo pedido")
	_check(preview.get("origin", Vector2.ZERO).is_equal_approx(origin), "el básico del árbol nace desde el centro fijo")
	var tree_shots: int = int(battle.tree_basic_attacks)
	battle._update_basic_attacks(0.01)
	_check(int(battle.tree_basic_attacks) == tree_shots, "mover el cursor sin disparo solo actualiza la retícula")
	_check(str(battle.get_status().get("selected_guardian_instance_id", "")) == selected_before, "apuntar no cambia el destinatario de skills")
	battle.set_manual_aim(requested, true)
	var aim_during_fire: Vector2 = battle.manual_aim_world_position
	battle.set_selected_guardian("test:mage")
	_check(bool(battle.manual_firing) and battle.manual_aim_world_position.is_equal_approx(aim_during_fire), "cambiar de guardián durante el disparo no lo corta ni mueve la mira")
	battle._update_basic_attacks(0.01)
	_check(int(battle.tree_basic_attacks) == tree_shots + 1, "mantener el disparo lanza el básico propio del árbol")
	var tree_projectile: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if bool(effect.get("tree_basic_attack", false)):
			tree_projectile = effect
	_check(not tree_projectile.is_empty() and int(tree_projectile.get("source_slot", 0)) == -1, "el proyectil del árbol no pertenece a ningún guardián")
	_check(str(tree_projectile.get("attack_id", "")) == "attack:tree:basic", "el ataque manual conserva su ID propio")
	var health_before: float = float(target.get("hp", 0.0))
	battle._update_effects(0.25)
	_check(float(target.get("hp", 0.0)) < health_before, "el proyectil manual aplica daño al punto del cursor")
	_check(int(battle.tree_basic_shots_hit) == 1, "el resultado del básico del árbol queda medido por separado")
	_check(float(battle.tree_basic_damage_real) > 0.0, "el daño útil del árbol queda separado para evaluar su aporte")
	_check(not _last_event(battle, "tree_basic_resolved").is_empty(), "el recibo registra la resolución del básico del árbol")

	battle.set_manual_aim(origin + Vector2(500.0, 0.0), true)
	var out_of_range: Dictionary = battle.get_tree_aim_preview()
	_check(bool(out_of_range.get("valid", false)) and not bool(out_of_range.get("in_range", true)), "el objetivo fuera de alcance se identifica sin disparar")
	_check(is_equal_approx(float(out_of_range.get("resolved_position", Vector2.ZERO).distance_to(origin)), 300.0), "el preview limita solo el extremo visual a 300")
	var shots_before: int = int(battle.tree_basic_attacks)
	battle.tree_basic_attack_timer = 0.0
	battle._update_basic_attacks(0.01)
	_check(int(battle.tree_basic_attacks) == shots_before, "el extremo visual limitado no convierte un disparo fuera de rango en impacto")


func _test_guardians_attack_simultaneously(battle: Variant) -> void:
	var paladin_origin: Vector2 = battle._manual_attack_origin(2)
	var target: Dictionary = _spawn_at(battle, "sprout", 0, paladin_origin + Vector2.RIGHT * 42.0)
	for slot: int in range(battle.attack_timers.size()): battle.attack_timers[slot] = 0.0
	_check(battle.set_selected_guardian("test:mage"), "cambiar el panel seleccionado no bloquea los otros básicos")
	battle._update_basic_attacks(0.01)
	_check(int(battle.basic_attack_counts[0]) == 1, "el Vigía automático ataca mientras el Tejedor está seleccionado")
	_check(int(battle.basic_attack_counts[1]) == 1, "el Tejedor seleccionado también ejecuta su básico automático")
	_check(int(battle.basic_attack_counts[2]) == 1, "el Paladín melee autoataca desde su propio alcance físico")
	_check(_event_count(battle, "guardian_basic_fired") == 3, "el recibo registra tres básicos guardianes independientes")
	_check(float(battle.get_guardian_states()[2].get("basic_damage_real", 0.0)) > 0.0, "el aporte de daño de cada guardián queda medido por instancia")
	_check(battle._slot_position(2).is_equal_approx(battle._home_position(2)), "el Paladín no persigue al objetivo ni pierde su puesto")
	_check(float(target.get("hp", 0.0)) < float(target.get("max_hp", INF)), "el bàsico melee del Paladín resuelve daño desde su ancla")
	var status: Dictionary = battle.get_status()
	_check(str(status.get("selected_guardian_instance_id", "")) == "test:mage", "la selección de skills queda separada de los básicos")


func _test_role_targeting_and_reach(battle: Variant) -> void:
	var archer_origin: Vector2 = battle._manual_attack_origin(0)
	var nearby: Dictionary = _spawn_at(battle, "sprout", 0, archer_origin + Vector2.RIGHT * 35.0)
	var urgent: Dictionary = _spawn_at(battle, "shaman", 0, archer_origin + Vector2.LEFT * 100.0)
	urgent["action"] = "heal"
	urgent["threat_kind"] = "heal"
	urgent["threat_active"] = true
	urgent["windup"] = 1.4
	var chosen: Dictionary = battle._choose_tree_command_target(0)
	_check(int(chosen.get("id", -1)) == int(urgent.get("id", -2)), "el objetivo urgente de apoyo supera al enemigo cercano")
	_check(battle._tree_command_target_class(urgent) == 0 and battle._tree_command_target_class(nearby) == 2, "las amenazas activas tienen prioridad explícita")

	battle.enemies.clear()
	var sentinel_origin: Vector2 = battle._manual_attack_origin(2)
	var reach: float = float(battle._basic_attack_range(2))
	var inside: Dictionary = _spawn_at(battle, "sprout", 0, sentinel_origin + Vector2.RIGHT * (reach + 8.0))
	var outside: Dictionary = _spawn_at(battle, "sprout", 0, sentinel_origin + Vector2.RIGHT * (reach + 45.0))
	_check(battle._tree_command_target_in_range(2, inside), "el alcance melee incluye el radio físico del enemigo")
	_check(not battle._tree_command_target_in_range(2, outside), "el Paladín no elige blancos más allá de su alcance físico")
	_check(is_equal_approx(battle._basic_attack_range(2), 105.0), "el alcance del Paladín conserva su cifra de 105")


func _test_equipment_upgrades_and_record(battle: Variant) -> void:
	battle.progression._ranks["archer_damage|test:archer"] = 2
	battle.progression._ranks["sentinel_cleave|test:sentinel"] = 2
	_check(is_equal_approx(battle._basic_damage(0), 22.68), "el multiplicador del perfil conserva el arma por instancia y no triplica el daño")
	_check(is_equal_approx(battle._hero_damage_multiplier(0), 1.3), "la mejora del Vigía sigue asociada a su ID de instancia")
	_check(is_equal_approx(battle._basic_damage(1), 17.28), "el daño del Tejedor mantiene su cifra con el ajuste moderado")
	_check(is_equal_approx(battle._equipment_modifier(1, "damage_multiplier"), 0.8), "el equipo ligero del Tejedor se conserva")
	_check(is_equal_approx(battle._equipment_modifier(0, "damage_multiplier"), 1.0), "la carga por instancia sustituye el preset legado sin perder su efecto")
	var record: Dictionary = battle.get_combat_record({"outcome": "abandoned", "won": false})
	var loadout: Dictionary = record.get("loadout", {})
	_check(str(loadout.get("combat_profile_id", "")) == "tree_command_20", "el recibo persiste la versión del contrato")
	var saved_roster: Array = loadout.get("roster", [])
	_check(saved_roster.size() == 3 and str(saved_roster[0].get("roster_instance_id", "")) == "test:archer" and str(saved_roster[2].get("definition_id", "")) == "sentinel", "el recibo conserva los IDs y definiciones de cada guardián")
	_check(loadout.get("item_loadouts", {}).get("test:archer", {}).has("weapon"), "el recibo conserva el equipo del Vigía por instancia")
	_check(loadout.get("equipment", {}).get("mage", "") == "swift", "el recibo conserva el equipo legado por unidad")
	_check(record.get("progression_state", {}).get("upgrade_ranks", {}).get("archer_damage|test:archer", 0) == 2, "el recibo conserva la mejora por ID del Vigía")
	_check(record.get("guardian_basic_metrics", []).size() == 3 and str(record.get("guardian_basic_metrics", [])[0].get("roster_instance_id", "")) == "test:archer", "el recibo atribuye ataques y daño a cada ID de guardián")


func _test_paladin_evolution_on_auto_basic(battle: Variant) -> void:
	battle.progression._ranks["sentinel_cleave|test:sentinel"] = 2
	battle.progression._ranks["sentinel_ward_cooldown|test:sentinel"] = 1
	var queued: bool = battle.progression.request_encounter_reward("iter20:evolution", "chapter", 1)
	var choice: Dictionary = battle.progression.get_state().get("current_choice", {})
	var option: Dictionary = _find_option(choice, EVOLUTION_ID)
	_check(queued and not option.is_empty(), "la receta previa conserva elegibilidad de Amparo de rechazo")
	if option.is_empty(): return
	var selected: Dictionary = battle.choose_run_upgrade(str(choice.get("choice_id", "")), str(option.get("option_id", "")))
	_check(bool(selected.get("accepted", false)), "la evolución del Paladín se activa en el perfil nuevo")
	var slot: int = 2
	var origin: Vector2 = battle._manual_attack_origin(slot)
	var target: Dictionary = _spawn_at(battle, "sprout", 0, origin + Vector2.LEFT * 55.0)
	target["max_hp"] = 200.0
	target["hp"] = 200.0
	battle._refresh_skill_targets(0.0, true)
	var ward_index: int = _ward_index(battle, slot)
	if ward_index >= 0: battle.cooldowns[ward_index] = 0.0
	_check(battle.cast_instance_ability("test:sentinel", WARD_ID), "un poder real del Paladín arma la carga antes del autoataque")
	for attack_slot: int in range(battle.attack_timers.size()): battle.attack_timers[attack_slot] = 30.0
	battle.attack_timers[slot] = 0.0
	var distance_before: float = float(target.get("distance", 0.0))
	battle._update_basic_attacks(0.01)
	var rebuff_slash: Dictionary = {}
	for effect: Dictionary in battle.effects:
		if str(effect.get("kind", "")) == "slash" and bool(effect.get("ward_rebuff", false)):
			rebuff_slash = effect
	_check(not rebuff_slash.is_empty(), "el básico melee automático consume y conserva Amparo de rechazo")
	_check(bool(rebuff_slash.get("ward_rebuff", false)) and float(rebuff_slash.get("half_angle", 0.0)) > PI / 4.0, "el barrido automático expone su ángulo evolucionado al visor")
	_check(is_zero_approx(float(battle.paladin_ward_rebuff_remaining[slot])), "la carga se consume en el básico automático del Paladín")
	_check(float(target.get("hp", 0.0)) < 200.0 and float(target.get("distance", 0.0)) > distance_before, "Amparo daña y empuja al enemigo común desde el básico automático")


func _test_pause_card_and_finish_gates(battle: Variant) -> void:
	var origin: Vector2 = battle._tree_basic_origin()
	battle.set_manual_aim(origin + Vector2.RIGHT * 60.0, true)
	battle.tree_basic_attack_timer = 0.45
	battle.attack_timers.fill(0.6)
	var tree_timer: float = battle.tree_basic_attack_timer
	var guardian_timers: Array = battle.attack_timers.duplicate()
	battle.set_paused(true)
	battle.step(1.0)
	_check(is_equal_approx(battle.tree_basic_attack_timer, tree_timer), "pausar congela la cadencia del árbol")
	_check(battle.attack_timers == guardian_timers, "pausar congela las cadencias simultáneas de guardianes")
	battle.set_paused(false)
	battle.awaiting_choice = true
	battle.step(1.0)
	_check(is_equal_approx(battle.tree_basic_attack_timer, tree_timer) and battle.attack_timers == guardian_timers, "la carta congela ambos sistemas de básicos")
	battle.awaiting_choice = false
	var target: Dictionary = _spawn_at(battle, "sprout", 0, battle._manual_attack_origin(2) + Vector2.RIGHT * 42.0)
	battle.attack_timers.fill(0.01)
	var attacks_before_resume: int = int(battle.basic_attack_counts[2])
	battle.step(0.02)
	_check(int(battle.basic_attack_counts[2]) == attacks_before_resume + 1 and float(battle.attack_timers[2]) > 0.3, "al reanudar cada básico ejecuta como máximo un disparo sin catch-up")
	_check(float(target.get("hp", 0.0)) < float(target.get("max_hp", INF)), "el Paladín vuelve a atacar con su cadencia normal tras la carta")
	var timer_after_resume: float = float(battle.attack_timers[2])
	var tree_timer_after_resume: float = battle.tree_basic_attack_timer
	battle.finished = true
	battle.step(1.0)
	_check(is_equal_approx(battle.tree_basic_attack_timer, tree_timer_after_resume) and is_equal_approx(float(battle.attack_timers[2]), timer_after_resume), "el final de partida congela ambos sistemas de básicos")
	_check(int(battle.tree_basic_attacks) == 0, "ninguna pausa genera básicos pendientes")


func _spawn_at(battle: Variant, kind: String, side: int, position: Vector2) -> Dictionary:
	battle._spawn_enemy(false, kind, side, -1, "iteration-20-combat")
	var enemy: Dictionary = battle.enemies.back()
	var offset: Vector2 = position - battle.CENTER
	enemy["angle"] = offset.angle()
	enemy["distance"] = offset.length()
	enemy["initial_distance"] = offset.length()
	enemy["sector"] = side
	enemy["action"] = "move"
	enemy["windup"] = 0.0
	enemy["recover"] = 0.0
	enemy["speed"] = 35.0
	enemy["threat_active"] = false
	return enemy


func _enemy_position(battle: Variant, enemy: Dictionary) -> Vector2:
	return battle.CENTER + Vector2.from_angle(float(enemy.get("angle", 0.0))) * float(enemy.get("distance", 0.0))


func _ward_index(battle: Variant, slot: int) -> int:
	for index: int in range(battle.cooldown_bindings.size()):
		var binding: Dictionary = battle.cooldown_bindings[index]
		if int(binding.get("guardian_slot", -1)) == slot and str(binding.get("ability_id", "")) == WARD_ID:
			return index
	return -1


func _find_option(choice: Dictionary, upgrade_id: String) -> Dictionary:
	for raw_option: Variant in choice.get("options", []):
		if raw_option is Dictionary and str(raw_option.get("upgrade_id", "")) == upgrade_id:
			return raw_option
	return {}


func _last_event(battle: Variant, event_type: String) -> Dictionary:
	for index: int in range(battle.combat_events.size() - 1, -1, -1):
		var event: Dictionary = battle.combat_events[index]
		if str(event.get("type", "")) == event_type:
			return event
	return {}


func _event_count(battle: Variant, event_type: String) -> int:
	var count: int = 0
	for event: Dictionary in battle.combat_events:
		if str(event.get("type", "")) == event_type: count += 1
	return count
