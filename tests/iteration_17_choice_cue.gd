extends SceneTree
## P3 de la revisión: la cue de apertura de carta debe sonar una vez por
## ticket, incluso cuando el siguiente choice_id se materializa sin cerrar el panel.

const MainApp = preload("res://scripts/main.gd")

var checks: int = 0
var failures: Array[String] = []


class FakeAudio extends RefCounted:
	var cues: Array[String] = []
	func play_cue(kind: String) -> void:
		cues.append(kind)


class FakePanel extends Control:
	var last_choice_id: String = ""
	func update_choice(choice: Dictionary, _state: Dictionary) -> void:
		last_choice_id = str(choice.get("choice_id", ""))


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
	var app: Variant = MainApp.new()
	var audio: FakeAudio = FakeAudio.new()
	var panel: FakePanel = FakePanel.new()
	app.set("audio", audio)
	app.set("run_choice_panel", panel)
	app.set("unit_info", {})
	var first: Dictionary = {"progression_state": {"current_choice": {"choice_id": "ticket-1", "options": [{"option_id": "a"}]}}}
	app.call("_update_run_progression_ui", first)
	_check(audio.cues.size() == 1 and audio.cues[-1] == "choice", "la primera carta emite una cue de apertura")
	app.call("_update_run_progression_ui", first)
	_check(audio.cues.size() == 1, "repetir el estado de la misma carta no repite la cue")
	var second: Dictionary = {"progression_state": {"current_choice": {"choice_id": "ticket-2", "options": [{"option_id": "b"}]}}}
	app.call("_update_run_progression_ui", second)
	_check(audio.cues.size() == 2, "el segundo ticket en cola emite su propia cue al materializarse")
	app.call("_update_run_progression_ui", second)
	_check(audio.cues.size() == 2, "repetir el segundo ticket no duplica la cue")
	app.call("_update_run_progression_ui", {"progression_state": {"current_choice": {}}})
	app.call("_update_run_progression_ui", {"progression_state": {"current_choice": {"choice_id": "ticket-3", "options": [{"option_id": "c"}]}}})
	_check(audio.cues.size() == 3, "cerrar y abrir otro ticket vuelve a emitir la cue")
	_check(panel.last_choice_id == "ticket-3", "el panel muestra el choice_id vigente")
	panel.free()
	app.free()
	if failures.is_empty():
		print("RESULT | PASS | %d choice-cue checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)
