extends SceneTree
## G04 del plan 17: rutas de build, recetas, límites y ofertas deterministas.
## Las cifras son del catálogo actual; no se añadieron cartas nuevas.

const Progression = preload("res://scripts/run_progression.gd")
const Battle = preload("res://scripts/battle.gd")
const ChoicePanel = preload("res://scripts/upgrade_choice_panel.gd")

const ROSTER: Array[Dictionary] = [
	{"roster_instance_id": "build:archer", "definition_id": "archer"},
	{"roster_instance_id": "build:mage", "definition_id": "mage"},
	{"roster_instance_id": "build:sentinel", "definition_id": "sentinel"}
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
	_test_catalog()
	_test_route_effects()
	_test_evolution_offer()
	_test_limits_and_absentees()
	_test_ticket_burst()
	_test_determinism()
	await _test_compact_panel()
	if failures.is_empty():
		print("RESULT | PASS | %d build checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_catalog() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/run_upgrades.json"))
	_check(raw is Dictionary, "carga el catálogo de mejoras")
	if not raw is Dictionary:
		return
	var upgrades: Array = raw.get("upgrades", [])
	var evolutions: Array = raw.get("evolutions", [])
	_check(upgrades.size() >= 9, "el catálogo conserva las mejoras de las tres rutas")
	var by_owner: Dictionary = {}
	for upgrade: Dictionary in upgrades:
		var owner: String = str(upgrade.get("definition_id", upgrade.get("recipient_scope", "")))
		by_owner[owner] = int(by_owner.get(owner, 0)) + 1
	_check(int(by_owner.get("archer", 0)) >= 3 and int(by_owner.get("mage", 0)) >= 3 and int(by_owner.get("sentinel", 0)) >= 3, "Vigía, Tejedor y Paladín tienen al menos tres mejoras")
	_check(evolutions.size() >= 2, "las dos evoluciones existentes siguen declaradas")
	var archer_evolution: Dictionary = {}
	for evolution: Dictionary in evolutions:
		if str(evolution.get("id", "")) == "evolution_archer_triple_volley":
			archer_evolution = evolution
	_check(not archer_evolution.is_empty() and archer_evolution.get("requires", {}).size() == 2, "la evolución del Vigía conserva su receta de dos piezas")


func _test_route_effects() -> void:
	var battle: Variant = _battle()
	_check(bool(battle.content_valid), "el combate de prueba carga para las rutas")
	var progression: Variant = battle.progression
	var archer_base: float = float(battle._hero_damage_multiplier(0))
	progression._ranks["archer_damage|build:archer"] = 1
	_check(is_equal_approx(float(battle._hero_damage_multiplier(0)), archer_base * 1.15), "Tiro afinado aumenta el daño real del Vigía")
	var mage_splash_base: float = float(battle._basic_splash_radius(1))
	progression._ranks["mage_splash|build:mage"] = 1
	_check(is_equal_approx(float(battle._basic_splash_radius(1)), mage_splash_base * 1.2), "Área de conjuros aumenta el radio real del Tejedor")
	var sentinel_modifiers: Dictionary = progression.get_modifiers("build:sentinel")
	progression._ranks["sentinel_cleave|build:sentinel"] = 1
	sentinel_modifiers = progression.get_modifiers("build:sentinel")
	_check(int(sentinel_modifiers.get("cleave_targets_bonus", 0)) == 1, "Arco de guardia suma un objetivo al Paladín")
	progression._ranks["sentinel_impact|build:sentinel"] = 1
	var sentinel_base: float = float(battle._basic_damage(2))
	_check(float(sentinel_base) > 0.0 and float(progression.get_modifiers("build:sentinel").get("basic_damage_multiplier", 1.0)) > 1.0, "Corte de raíz multiplica el daño del Paladín")
	battle.queue_free()


func _test_evolution_offer() -> void:
	var progression: Variant = Progression.new()
	_check(progression.configure(ROSTER, [], 42), "configura una progresión con la plantilla completa")
	progression._ranks["archer_branch|build:archer"] = 2
	progression._ranks["archer_volley_radius|build:archer"] = 1
	var queued: bool = progression.request_encounter_reward("build:evolution", "chapter", 1)
	_check(queued, "el capítulo puede pedir una carta tras completar la receta")
	var choice: Dictionary = progression.get_state().get("current_choice", {})
	var evolution_option: Dictionary = {}
	for option: Dictionary in choice.get("options", []):
		if str(option.get("upgrade_id", "")) == "evolution_archer_triple_volley":
			evolution_option = option
	_check(not evolution_option.is_empty(), "la evolución del Vigía aparece como opción elegible")
	if not evolution_option.is_empty():
		var response: Dictionary = progression.choose_upgrade(str(choice.get("choice_id", "")), str(evolution_option.get("option_id", "")))
		_check(bool(response.get("accepted", false)), "la evolución se puede elegir")
		var modifiers: Dictionary = progression.get_modifiers("build:archer")
		_check(int(modifiers.get("volley_evolution", {}).get("max_projectiles", 0)) == 3, "la evolución aplica su efecto al Vigía")
		var event: Dictionary = response.get("event", {})
		_check(str(event.get("type", "")) == "evolution_selected" and str(event.get("name", "")) == "Descarga triple", "el recibo registra la evolución por nombre")
	var battle: Variant = _battle()
	battle.start_battle()
	battle.progression._ranks["archer_branch|build:archer"] = 2
	battle.progression._ranks["archer_volley_radius|build:archer"] = 1
	battle.progression.request_encounter_reward("g04:evolution", "chapter", 1)
	var battle_choice: Dictionary = battle.get_status().get("current_choice", {})
	var battle_option: Dictionary = {}
	for option: Dictionary in battle_choice.get("options", []):
		if str(option.get("upgrade_id", "")) == "evolution_archer_triple_volley":
			battle_option = option
	var emitted: Array[String] = [""]
	battle.evolution_unlocked.connect(func(evolution_name: String) -> void: emitted[0] = evolution_name)
	if not battle_option.is_empty():
		battle.choose_run_upgrade(str(battle_choice.get("choice_id", "")), str(battle_option.get("option_id", "")))
	_check(emitted[0] == "Descarga triple", "la evolución emite su nombre para el aviso en combate")
	battle.queue_free()


func _test_limits_and_absentees() -> void:
	var capped: Variant = Progression.new()
	capped.configure(ROSTER, [], 7)
	capped._ranks["archer_damage|build:archer"] = 3
	capped.request_encounter_reward("build:cap", "chapter", 1)
	var cap_choice: Dictionary = capped.get_state().get("current_choice", {})
	var offers_capped: bool = false
	for option: Dictionary in cap_choice.get("options", []):
		if str(option.get("upgrade_id", "")) == "archer_damage":
			offers_capped = true
	_check(not offers_capped, "una mejora en rango máximo no se vuelve a ofrecer")
	var absent: Variant = Progression.new()
	absent.configure([{"roster_instance_id": "build:archer", "definition_id": "archer"}], [], 11)
	var foreign_offer: bool = false
	for level_index: int in range(40):
		absent.gain_xp("absent-%d" % level_index, 30)
		var choice: Dictionary = absent.get_state().get("current_choice", {})
		for option: Dictionary in choice.get("options", []):
			var owner: String = str(option.get("target_definition_id", ""))
			if owner in ["mage", "sentinel"]:
				foreign_offer = true
		if not choice.is_empty():
			absent.skip_choice(str(choice.get("choice_id", "")))
	_check(not foreign_offer, "un guardián ausente no recibe cartas de otra clase")


func _test_ticket_burst() -> void:
	var progression: Variant = Progression.new()
	progression.configure(ROSTER, [], 21)
	var first: bool = progression.request_encounter_reward("build:burst:1", "chapter", 1)
	var second: bool = progression.request_encounter_reward("build:burst:2", "chapter", 2)
	_check(first and second, "dos capítulos pueden encolar dos decisiones")
	var state: Dictionary = progression.get_state()
	_check((state.get("pending_choices", []) as Array).size() == 2, "las dos decisiones quedan en cola sin duplicarse")
	var first_choice: Dictionary = state.get("current_choice", {})
	var first_id: String = str(first_choice.get("choice_id", ""))
	var first_option: String = ""
	for option: Dictionary in first_choice.get("options", []):
		first_option = str(option.get("option_id", ""))
		break
	var first_response: Dictionary = progression.choose_upgrade(first_id, first_option)
	var next_choice: Dictionary = progression.get_state().get("current_choice", {})
	var next_id: String = str(next_choice.get("choice_id", ""))
	_check(bool(first_response.get("accepted", false)) and not next_id.is_empty() and next_id != first_id, "la segunda decisión conserva su propio ID tras elegir la primera")
	var duplicate: Dictionary = progression.choose_upgrade(first_id, first_option)
	_check(not bool(duplicate.get("accepted", false)), "una decisión ya resuelta no se aplica dos veces")


func _test_determinism() -> void:
	var first: Variant = Progression.new()
	var second: Variant = Progression.new()
	first.configure(ROSTER, [], 31415)
	second.configure(ROSTER, [], 31415)
	first.gain_xp("det", 10)
	second.gain_xp("det", 10)
	var first_ids: Array[String] = []
	var second_ids: Array[String] = []
	for option: Dictionary in first.get_state().get("current_choice", {}).get("options", []):
		first_ids.append(str(option.get("upgrade_id", "")))
	for option: Dictionary in second.get_state().get("current_choice", {}).get("options", []):
		second_ids.append(str(option.get("upgrade_id", "")))
	_check(first_ids == second_ids and not first_ids.is_empty(), "la misma semilla produce la misma oferta sin depender del render")


func _test_compact_panel() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(320, 568)
	root.add_child(viewport)
	var panel: Control = ChoicePanel.new()
	viewport.add_child(panel)
	await process_frame
	await process_frame
	panel.call("update_choice", {
		"choice_id": "compact",
		"options": [
			{"option_id": "a", "name": "Arco de guardia", "recipient_name": "Paladín", "effect_text": "+1 objetivo adicional en el golpe en arco por rango.", "rank": 0, "max_rank": 2, "upgrade_id": "sentinel_cleave", "target_instance_id": "build:sentinel"},
			{"option_id": "b", "name": "Pulso de descarga", "recipient_name": "Vigía", "effect_text": "+20% al radio de Descarga por rango.", "rank": 0, "max_rank": 2, "upgrade_id": "archer_volley_radius", "target_instance_id": "build:archer"},
			{"option_id": "c", "name": "Corte de raíz", "recipient_name": "Paladín", "effect_text": "+12% de daño básico del Paladín por rango.", "rank": 0, "max_rank": 3, "upgrade_id": "sentinel_impact", "target_instance_id": "build:sentinel"}
		]
	}, {"roster_instances": ROSTER, "unit_defs": {}})
	await process_frame
	await process_frame
	var scroller: ScrollContainer = panel.get("_cards_scroller")
	var needs_scroll: bool = scroller.get_v_scroll_bar().max_value > scroller.size.y + 1.0
	_check(not needs_scroll, "las tres cartas caben a 320×568 sin desplazamiento")
	var reach_visible: bool = false
	for child: Node in scroller.find_children("*", "Label", true, false):
		if child.name == "ChoiceReach" and (child as Label).visible:
			reach_visible = true
	_check(not reach_visible, "el alcance redundante se oculta en la vista compacta")
	viewport.queue_free()


func _battle() -> Variant:
	var battle: Variant = Battle.new()
	root.add_child(battle)
	battle.set_process(false)
	battle.setup({
		"run_id": "g04-routes",
		"scenario_id": "iteration_16_horde",
		"scenario_file": "res://data/scenarios/iteration_16_horde.json",
		"manual_tree_control": true,
		"defense_mode": "tree",
		"runtime_profile_id": "squad14",
		"guardian_capacity": 3,
		"eligible_guardian_count": 3,
		"seed": 42,
		"team": ["archer", "mage", "sentinel"],
		"roster": ROSTER.duplicate(true)
	})
	return battle
