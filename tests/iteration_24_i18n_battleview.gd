extends SceneTree
## Iteración 24 · i18n de battle_view (draw_string y nombres de datos).
##
## `battle_view.gd` dibuja texto con `draw_string`, que no pasa por la
## auto-traducción de Godot. Este test cubre las fuentes nuevas: cardinales de
## sector/muro, captions de combate y nombres de jefe/patrón que vienen de
## `data/enemies.json`, además de que los catálogos las contengan.

const L10nScript = preload("res://scripts/l10n.gd")
const BattleViewScript = preload("res://scripts/battle_view.gd")
const UI_CATALOG_PATH: String = "res://data/locale/ui_en.json"
const CONTENT_CATALOG_PATH: String = "res://data/locale/content_en.json"
const BATTLE_VIEW_PATH: String = "res://scripts/battle_view.gd"

var checks: int = 0
var failures: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_english_labels()
	_test_spanish_fallback()
	_test_feedback_labels()
	_test_catalog_sources()
	_test_battle_view_wiring()
	L10nScript.install("es")
	print("RESULT | %s | %d iteration 24 i18n battle_view checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS | " + label)
	else:
		failures += 1
		print("FAIL | " + label)


func _test_english_labels() -> void:
	L10nScript.install("en")
	var view: Variant = BattleViewScript.new()
	_check(str(view._cardinal_label(0)) == "N", "en: el sector norte se dibuja N")
	_check(str(view._cardinal_label(1)) == "E", "en: el sector este se dibuja E")
	_check(str(view._cardinal_label(2)) == "S", "en: el sector sur se dibuja S")
	_check(str(view._cardinal_label(3)) == "W", "en: el sector oeste se dibuja W, no O")
	_check(str(view._wall_caption(3, false)) == "W BREACH", "en: el muro oeste caído dice W BREACH")
	_check(str(view._wall_caption(3, true)) == "W", "en: el muro oeste intacto no agrega BREACH")
	_check(str(view._wall_caption(0, false)) == "N BREACH", "en: el muro norte caído dice N BREACH")
	_check(L10nScript.t(" BRECHA") == " BREACH", "en: BRECHA se traduce a BREACH")
	_check(L10nScript.t("CURA") == "HEAL", "en: CURA se traduce a HEAL")
	_check(L10nScript.t("GOLPE") == "STRIKE", "en: GOLPE se traduce a STRIKE")
	_check(L10nScript.t("GOLPE DE ÉLITE") == "ELITE STRIKE", "en: GOLPE DE ÉLITE se traduce a ELITE STRIKE")
	_check(L10nScript.t("RECHAZO LISTO") == "WARD READY", "en: RECHAZO LISTO se traduce a WARD READY")
	_check(L10nScript.content("enemies", "boss", "name", "Guardián de la Raíz") == "Root Guardian", "en: el nombre del jefe sale del catálogo de contenido")
	_check(L10nScript.content("enemies", "boss_autumn", "name", "Ciervo de Ceniza") == "Ash Stag", "en: el jefe de otoño también traduce su nombre")
	_check(L10nScript.content_field("enemies", "boss", "attacks", "raiz_martillo", "Golpe de raíz") == "Root Strike", "en: el patrón raiz_martillo se traduce")
	_check(L10nScript.content_field("enemies", "boss", "attacks", "pulso_de_copa", "Golpe de raíz") == "Canopy Pulse", "en: el patrón pulso_de_copa se traduce")
	view.free()


func _test_spanish_fallback() -> void:
	L10nScript.install("es")
	var view: Variant = BattleViewScript.new()
	_check(str(view._cardinal_label(3)) == "O", "es: el sector oeste se dibuja O")
	_check(str(view._wall_caption(3, false)) == "O BRECHA", "es: el muro oeste caído dice O BRECHA")
	_check(L10nScript.t("CURA") == "CURA", "es: CURA no se altera")
	_check(L10nScript.t("GOLPE") == "GOLPE", "es: GOLPE no se altera")
	_check(L10nScript.t("RECHAZO LISTO") == "RECHAZO LISTO", "es: RECHAZO LISTO no se altera")
	_check(L10nScript.content("enemies", "boss", "name", "Guardián de la Raíz") == "Guardián de la Raíz", "es: el nombre del jefe cae a la fuente")
	_check(L10nScript.content_field("enemies", "boss", "attacks", "raiz_martillo", "Golpe de raíz") == "Golpe de raíz", "es: el patrón del jefe cae a la fuente")
	view.free()


func _test_feedback_labels() -> void:
	L10nScript.install("en")
	var view: Variant = BattleViewScript.new()
	view.world = {"sector": 0}
	var expected: Dictionary = {
		"guard_break": "RETREAT",
		"guard_return": "GUARD READY",
		"combo": "COMBO!",
		"interrupt": "CUT",
		"boss_phase": "BOSS · PHASE 2",
		"resist": "RESISTS · CONTROL REDUCED",
		"boss_defeated": "BOSS DEFEATED",
		"loot": "TEMPORARY LOOT · COLLECTED",
	}
	for kind: String in expected.keys():
		view.labels.clear()
		view._feedback(kind, Vector2.ZERO, 0.0, Color.WHITE)
		var drawn: String = str(view.labels[-1].get("text", "")) if not view.labels.is_empty() else "<sin etiqueta>"
		_check(drawn == str(expected[kind]), "en: _feedback(%s) dibuja «%s»" % [kind, expected[kind]])
	view.free()
	L10nScript.install("es")
	var spanish_view: Variant = BattleViewScript.new()
	spanish_view.world = {"sector": 0}
	spanish_view._feedback("guard_break", Vector2.ZERO, 0.0, Color.WHITE)
	_check(str(spanish_view.labels[-1].get("text", "")) == "RETIRADA", "es: _feedback(guard_break) conserva RETIRADA")
	spanish_view.labels.clear()
	spanish_view._feedback("loot", Vector2.ZERO, 0.0, Color.WHITE)
	_check(str(spanish_view.labels[-1].get("text", "")) == "BOTÍN TEMPORAL · RECOGIDO", "es: _feedback(loot) conserva el texto fuente")
	spanish_view.free()


func _test_catalog_sources() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(UI_CATALOG_PATH))
	_check(parsed is Dictionary, "ui_en.json sigue siendo JSON válido")
	var messages: Dictionary = (parsed as Dictionary).get("messages", {}) if parsed is Dictionary else {}
	_check(messages.has(" BRECHA") and str(messages.get(" BRECHA", "")) == " BREACH", "catálogo: fuente BRECHA presente")
	_check(messages.has("CURA") and str(messages.get("CURA", "")) == "HEAL", "catálogo: fuente CURA presente")
	_check(messages.has("GOLPE") and str(messages.get("GOLPE", "")) == "STRIKE", "catálogo: fuente GOLPE presente")
	_check(messages.has("GOLPE DE ÉLITE") and str(messages.get("GOLPE DE ÉLITE", "")) == "ELITE STRIKE", "catálogo: fuente GOLPE DE ÉLITE presente")
	_check(messages.has("RECHAZO LISTO") and str(messages.get("RECHAZO LISTO", "")) == "WARD READY", "catálogo: fuente RECHAZO LISTO presente")
	_check(messages.has("RETIRADA") and str(messages.get("RETIRADA", "")) == "RETREAT", "catálogo: fuente RETIRADA presente")
	_check(messages.has("GUARDIA LISTA") and str(messages.get("GUARDIA LISTA", "")) == "GUARD READY", "catálogo: fuente GUARDIA LISTA presente")
	_check(messages.has("¡COMBO!") and str(messages.get("¡COMBO!", "")) == "COMBO!", "catálogo: fuente ¡COMBO! presente")
	_check(messages.has("CORTADO") and str(messages.get("CORTADO", "")) == "CUT", "catálogo: fuente CORTADO presente")
	_check(messages.has("JEFE · FASE 2") and str(messages.get("JEFE · FASE 2", "")) == "BOSS · PHASE 2", "catálogo: fase de jefe presente")
	_check(messages.has("RESISTE · CONTROL REDUCIDO") and str(messages.get("RESISTE · CONTROL REDUCIDO", "")) == "RESISTS · CONTROL REDUCED", "catálogo: aviso de resistencia presente")
	_check(messages.has("JEFE DERROTADO") and str(messages.get("JEFE DERROTADO", "")) == "BOSS DEFEATED", "catálogo: jefe derrotado presente")
	_check(messages.has("BOTÍN TEMPORAL · RECOGIDO") and str(messages.get("BOTÍN TEMPORAL · RECOGIDO", "")) == "TEMPORARY LOOT · COLLECTED", "catálogo: botín temporal presente")
	_check(messages.has("FUERA DE ALCANCE") and str(messages.get("FUERA DE ALCANCE", "")) == "OUT OF RANGE", "catálogo: aviso de fuera de alcance presente")
	_check(str(messages.get("O", "")) == "W", "catálogo: el cardinal O se traduce a W")
	_check(not messages.has("N"), "catálogo: N no tiene traducción forzada (es idéntico en inglés)")
	_check(not messages.has("E") and not messages.has("S"), "catálogo: E y S tampoco tienen traducción forzada")
	var content_parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_CATALOG_PATH))
	_check(content_parsed is Dictionary, "content_en.json sigue siendo JSON válido")
	var entries: Dictionary = (content_parsed as Dictionary).get("entries", {}) if content_parsed is Dictionary else {}
	var enemies: Dictionary = entries.get("enemies", {}) if entries.get("enemies", {}) is Dictionary else {}
	var boss: Dictionary = enemies.get("boss", {}) if enemies.get("boss", {}) is Dictionary else {}
	var attacks: Dictionary = boss.get("attacks", {}) if boss.get("attacks", {}) is Dictionary else {}
	_check(str(boss.get("name", "")) == "Root Guardian", "catálogo de contenido: enemies.boss.name")
	_check(str(attacks.get("raiz_martillo", "")) == "Root Strike", "catálogo de contenido: boss.attacks.raiz_martillo")
	_check(str(attacks.get("pulso_de_copa", "")) == "Canopy Pulse", "catálogo de contenido: boss.attacks.pulso_de_copa")


func _test_battle_view_wiring() -> void:
	var source: String = FileAccess.get_file_as_string(BATTLE_VIEW_PATH)
	_check(source.contains("_intent_caption(L10nScript.t(\"RECHAZO LISTO\")"), "battle_view: RECHAZO LISTO pasa por L10n.t")
	_check(source.contains("_cardinal_label(i)"), "battle_view: los sectores usan el cardinal traducido")
	_check(source.contains("_wall_caption(index, alive)"), "battle_view: los muros usan el caption traducido")
	_check(source.contains("L10nScript.content_field(\"enemies\", kind, \"attacks\", pattern_id, pattern_name)"), "battle_view: el caption del jefe usa content_field")
	_check(source.contains("L10nScript.content(\"enemies\", str(enemy.get(\"kind\", \"\")), \"name\", boss_name)"), "battle_view: el nombre del jefe usa content")
	_check(not source.contains("_intent_caption(\"RECHAZO LISTO\""), "battle_view: no queda el literal crudo de RECHAZO LISTO")
	_check(not source.contains("var caption: String = \"CURA\""), "battle_view: no quedan los literales crudos de CURA/GOLPE")
	_check(not source.contains("caption = \"GOLPE DE ÉLITE\""), "battle_view: no queda el literal crudo de GOLPE DE ÉLITE")
	_check(source.contains("L10nScript.t(\"JEFE · FASE 2\")"), "battle_view: la fase de jefe pasa por L10n.t")
	_check(source.contains("L10nScript.t(\"RESISTE · CONTROL REDUCIDO\")"), "battle_view: el aviso de resistencia pasa por L10n.t")
	_check(source.contains("L10nScript.t(\"JEFE DERROTADO\")"), "battle_view: la derrota del jefe pasa por L10n.t")
	_check(source.contains("L10nScript.t(\"BOTÍN TEMPORAL · RECOGIDO\")"), "battle_view: el botín temporal pasa por L10n.t")
	_check(source.contains("L10nScript.t(\"RETIRADA\")") and source.contains("L10nScript.t(\"GUARDIA LISTA\")"), "battle_view: retirada y guardia lista pasan por L10n.t")
	_check(source.contains("L10nScript.t(\"¡COMBO!\")") and source.contains("L10nScript.t(\"CORTADO\")"), "battle_view: combo y corte pasan por L10n.t")
	_check(source.contains("L10nScript.t(\"FUERA DE ALCANCE\")"), "battle_view: el aviso de fuera de alcance pasa por L10n.t")
	_check(not source.contains("\"text\": \"RETIRADA\""), "battle_view: la etiqueta de retirada ya no es un literal crudo")
