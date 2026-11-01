extends SceneTree
## G09 del plan 17: rutas y límites de audio. No certifica mezcla percibida:
## la escucha real sigue pendiente.

const AudioScript = preload("res://scripts/game_audio.gd")
const MainApp = preload("res://scripts/main.gd")

var checks: int = 0
var failures: Array[String] = []


class FakeAudio extends RefCounted:
	var cues: Array[String] = []
	func play_cue(kind: String) -> void:
		cues.append(kind)


class FakeHud extends Control:
	var banners: Array[String] = []
	func show_banner(text: String, _seconds: float = 2.2) -> void:
		banners.append(text)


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
	var audio: Node = AudioScript.new()
	root.add_child(audio)
	await process_frame
	var sounds: Dictionary = audio.get("_sounds")
	var required: Array[String] = ["shot", "hit", "miss", "wall_hit", "choice", "evolution", "boss", "win", "lose", "warning", "interrupt"]
	var missing: Array[String] = []
	for cue: String in required:
		if not sounds.has(cue):
			missing.append(cue)
	_check(missing.is_empty(), "el audio declara disparo, impacto, fallo, árbol, elección, evolución y jefe")
	_check((audio.get("_voices") as Array).size() == 8, "el audio limita las voces simultáneas a ocho")
	var plays_before: int = int(audio.get("played_count"))
	audio.call("play_cue", "miss")
	audio.call("play_cue", "miss")
	_check(int(audio.get("played_count")) == plays_before + 1, "un fallo repetido se limita para no saturar")
	audio.call("play_cue", "shot")
	for index: int in range(8):
		audio.call("play_cue", "shot")
	_check(int(audio.get("played_count")) <= plays_before + 2, "los disparos seguidos comparten ventana de repetición")
	audio.call("set_muted", true)
	var muted_before: int = int(audio.get("played_count"))
	audio.call("play_cue", "hit")
	_check(bool(audio.call("is_muted")) and int(audio.get("played_count")) == muted_before, "silenciar detiene la reproducción de efectos")
	audio.call("set_muted", false)
	_test_feedback_mapping()
	audio.queue_free()
	if failures.is_empty():
		print("RESULT | PASS | %d audio checks" % checks)
		quit(0)
	else:
		print("RESULT | FAIL | %d/%d checks" % [failures.size(), checks])
		for failure: String in failures:
			print(" - " + failure)
		quit(1)


func _test_feedback_mapping() -> void:
	var app: Variant = MainApp.new()
	var fake_audio: FakeAudio = FakeAudio.new()
	app.set("audio", fake_audio)
	app.set("unit_info", {})
	app.call("_on_game_feedback", "evolution", Vector2.ZERO, 1.0, Color.WHITE)
	app.call("_on_game_feedback", "boss_telegraph", Vector2.ZERO, 1.0, Color.WHITE)
	app.call("_on_game_feedback", "guard_hit", Vector2.ZERO, 1.0, Color.WHITE)
	app.call("_on_game_feedback", "miss", Vector2.ZERO, 0.0, Color.WHITE)
	_check(fake_audio.cues.has("evolution") and fake_audio.cues.has("boss") and fake_audio.cues.has("wall_hit") and fake_audio.cues.has("miss"), "el feedback de combate enruta evolución, jefe, árbol y fallo")
	var fake_hud: FakeHud = FakeHud.new()
	app.set("run_hud", fake_hud)
	app.call("_on_evolution_unlocked", "Descarga triple")
	_check(fake_hud.banners.size() == 1 and fake_hud.banners[0].contains("Descarga triple"), "la evolución anuncia su nombre en la banda del HUD")
	app.free()
	fake_hud.queue_free()
