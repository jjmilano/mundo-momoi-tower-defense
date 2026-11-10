extends Node
## Efectos breves sintetizados en memoria; no requiere archivos de audio.

const SAMPLE_RATE: int = 22050
const VOICE_COUNT: int = 8
const PLAYER_VOLUME_DB: float = -15.0

var _muted: bool = false
var _sounds: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _last_limited_play: Dictionary = {}
var played_count: int = 0
var _volume_percent: int = 80


func _ready() -> void:
	_build_all_sounds()
	for index in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "SFXVoice%d" % index
		player.volume_db = PLAYER_VOLUME_DB
		add_child(player)
		_voices.append(player)
	_apply_volume()


func set_muted(muted: bool) -> void:
	_muted = muted
	if _muted:
		for player in _voices:
			player.stop()


func is_muted() -> bool:
	return _muted


func set_sfx_volume(percent: int) -> void:
	_volume_percent = clampi(percent, 0, 100)
	_apply_volume()


func sfx_volume() -> int:
	return _volume_percent


func _apply_volume() -> void:
	var linear: float = float(_volume_percent) / 100.0
	var gain: float = PLAYER_VOLUME_DB + linear_to_db(maxf(linear, 0.001))
	for player: AudioStreamPlayer in _voices:
		if is_instance_valid(player):
			player.volume_db = gain


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_voices.clear()
	_sounds.clear()


func play_cue(kind: String) -> void:
	if _muted or _volume_percent <= 0 or not _sounds.has(kind) or _voices.is_empty():
		return

	if kind in ["shot", "hit", "miss", "warning", "wall_hit", "combo"]:
		var now: int = Time.get_ticks_msec()
		var minimum_gap: int = 800 if kind == "miss" else (75 if kind == "shot" else (300 if kind in ["warning", "combo"] else 95))
		var previous: int = int(_last_limited_play.get(kind, -minimum_gap))
		if now - previous < minimum_gap:
			return
		_last_limited_play[kind] = now

	var player: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	player.stop()
	player.stream = _sounds[kind]
	player.play()
	played_count += 1


func _build_all_sounds() -> void:
	_sounds = {
		"shot": _build_sound([
			_note(0.0, 0.085, 760.0, 570.0, 0.18, 0.035, [1.0, 0.28, 0.08]),
		]),
		"magic": _build_sound([
			_note(0.0, 0.15, 510.0, 760.0, 0.15, 0.13, [1.0, 0.38, 0.12]),
			_note(0.075, 0.19, 1040.0, 820.0, 0.09, 0.17, [1.0, 0.25]),
		]),
		"hit": _build_sound([
			_note(0.0, 0.052, 205.0, 155.0, 0.17, 0.026, [1.0, 0.16]),
		]),
		"miss": _build_sound([
			_note(0.0, 0.05, 340.0, 235.0, 0.035, 0.025, [1.0, 0.12]),
		]),
		"death": _build_sound([
			_note(0.0, 0.13, 390.0, 145.0, 0.15, 0.12, [1.0, 0.24]),
		]),
		"skill": _build_sound([
			_note(0.0, 0.22, 390.0, 430.0, 0.12, 0.2, [1.0, 0.35]),
			_note(0.0, 0.25, 490.0, 520.0, 0.10, 0.22, [1.0, 0.28]),
			_note(0.035, 0.29, 585.0, 700.0, 0.095, 0.26, [1.0, 0.25]),
			_note(0.12, 0.19, 1175.0, 980.0, 0.055, 0.17, [1.0, 0.2]),
		]),
		"ring": _build_sound([
			_note(0.0, 0.105, 118.0, 74.0, 0.22, 0.095, [1.0, 0.22, 0.08]),
			_note(0.0, 0.026, 940.0, 360.0, 0.075, 0.018, [1.0, 0.15]),
		]),
		"wave": _build_sound([
			_note(0.0, 0.20, 330.0, 330.0, 0.15, 0.18, [1.0, 0.24]),
			_note(0.22, 0.27, 440.0, 440.0, 0.16, 0.24, [1.0, 0.23]),
	]),
		"win": _build_sound([
			_note(0.0, 0.19, 523.25, 523.25, 0.12, 0.17, [1.0, 0.2]),
			_note(0.16, 0.19, 659.25, 659.25, 0.12, 0.17, [1.0, 0.2]),
			_note(0.32, 0.34, 783.99, 783.99, 0.14, 0.30, [1.0, 0.22]),
		]),
		"lose": _build_sound([
			_note(0.0, 0.18, 440.0, 360.0, 0.13, 0.16, [1.0, 0.18]),
			_note(0.17, 0.20, 349.23, 285.0, 0.12, 0.18, [1.0, 0.18]),
			_note(0.36, 0.30, 261.63, 190.0, 0.13, 0.27, [1.0, 0.2]),
		]),
		"ui": _build_sound([
			_note(0.0, 0.038, 880.0, 720.0, 0.10, 0.022, [1.0, 0.18]),
		]),
		"volley": _build_sound([
			_note(0.0, 0.07, 950.0, 370.0, 0.18, 0.04, [1.0, 0.32, 0.15]),
			_note(0.045, 0.09, 1100.0, 460.0, 0.14, 0.05, [1.0, 0.25]),
			_note(0.085, 0.08, 1300.0, 520.0, 0.12, 0.04, [1.0, 0.2]),
		]),
		"piercing": _build_sound([
			_note(0.0, 0.12, 1550.0, 210.0, 0.2, 0.07, [1.0, 0.25, 0.1]),
			_note(0.09, 0.08, 180.0, 105.0, 0.17, 0.05, [1.0, 0.2]),
		]),
		"roots": _build_sound([
			_note(0.0, 0.2, 130.0, 310.0, 0.19, 0.12, [1.0, 0.34, 0.18]),
			_note(0.07, 0.21, 260.0, 540.0, 0.12, 0.12, [1.0, 0.3]),
		]),
		"burst": _build_sound([
			_note(0.0, 0.1, 90.0, 60.0, 0.24, 0.08, [1.0, 0.44, 0.25]),
			_note(0.01, 0.25, 480.0, 140.0, 0.15, 0.14, [1.0, 0.27]),
		]),
		"ward": _build_sound([
			_note(0.0, 0.28, 392.0, 392.0, 0.12, 0.2, [1.0, 0.2]),
			_note(0.0, 0.32, 587.0, 587.0, 0.1, 0.23, [1.0, 0.16]),
			_note(0.06, 0.35, 784.0, 830.0, 0.08, 0.26, [1.0, 0.12]),
		]),
		"mend": _build_sound([
			_note(0.0, 0.19, 523.0, 523.0, 0.1, 0.17, [1.0, 0.16]),
			_note(0.09, 0.22, 659.0, 659.0, 0.1, 0.19, [1.0, 0.15]),
			_note(0.18, 0.26, 784.0, 784.0, 0.09, 0.24, [1.0, 0.12]),
		]),
		"warning": _build_sound([
			_note(0.0, 0.09, 240.0, 300.0, 0.12, 0.06, [1.0, 0.2]),
			_note(0.12, 0.12, 340.0, 390.0, 0.12, 0.08, [1.0, 0.16]),
		]),
		"interrupt": _build_sound([
			_note(0.0, 0.08, 1200.0, 350.0, 0.16, 0.05, [1.0, 0.4, 0.13]),
			_note(0.04, 0.11, 1750.0, 640.0, 0.1, 0.06, [1.0, 0.2]),
		]),
		"combo": _build_sound([
			_note(0.0, 0.13, 660.0, 990.0, 0.1, 0.08, [1.0, 0.2]),
			_note(0.05, 0.17, 990.0, 1320.0, 0.08, 0.12, [1.0, 0.16]),
		]),
		"wall_hit": _build_sound([
			_note(0.0, 0.09, 100.0, 65.0, 0.22, 0.055, [1.0, 0.4, 0.21]),
			_note(0.0, 0.025, 580.0, 180.0, 0.08, 0.018, [1.0, 0.2]),
		]),
		"choice": _build_sound([
			_note(0.0, 0.12, 660.0, 660.0, 0.10, 0.10, [1.0, 0.2]),
			_note(0.10, 0.16, 990.0, 990.0, 0.09, 0.14, [1.0, 0.18]),
		]),
		"evolution": _build_sound([
			_note(0.0, 0.16, 523.25, 523.25, 0.11, 0.14, [1.0, 0.2]),
			_note(0.12, 0.18, 783.99, 783.99, 0.11, 0.16, [1.0, 0.18]),
			_note(0.24, 0.26, 1046.5, 1046.5, 0.12, 0.22, [1.0, 0.16]),
		]),
		"boss": _build_sound([
			_note(0.0, 0.22, 110.0, 82.0, 0.18, 0.12, [1.0, 0.35, 0.2]),
			_note(0.14, 0.26, 146.83, 110.0, 0.14, 0.16, [1.0, 0.25]),
		]),
	}


func _note(start: float, duration: float, frequency: float, end_frequency: float,
		amplitude: float, decay: float, harmonics: Array) -> Dictionary:
	return {
		"start": start,
		"duration": duration,
		"frequency": frequency,
		"end_frequency": end_frequency,
		"amplitude": amplitude,
		"decay": decay,
		"harmonics": harmonics,
	}


func _build_sound(notes: Array) -> AudioStreamWAV:
	var total_duration: float = 0.0
	for event in notes:
		total_duration = maxf(total_duration, float(event["start"]) + float(event["duration"]))
	var sample_count: int = maxi(1, int(ceil(total_duration * SAMPLE_RATE)))
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)

	for sample_index in range(sample_count):
		var time_seconds: float = float(sample_index) / SAMPLE_RATE
		var value: float = 0.0
		for event in notes:
			var local_time: float = time_seconds - float(event["start"])
			var duration: float = float(event["duration"])
			if local_time < 0.0 or local_time >= duration:
				continue
			var attack: float = minf(1.0, local_time / 0.006)
			var envelope: float = attack * exp(-local_time / float(event["decay"]))
			var progress: float = local_time / duration
			var frequency: float = lerpf(float(event["frequency"]), float(event["end_frequency"]), progress)
			var harmonics: Array = event["harmonics"]
			for harmonic_index in range(harmonics.size()):
				var harmonic_number: int = harmonic_index + 1
				var phase: float = TAU * frequency * float(harmonic_number) * local_time
				value += sin(phase) * float(harmonics[harmonic_index]) * float(event["amplitude"]) * envelope
		value = clampf(value, -0.92, 0.92)
		samples.encode_s16(sample_index * 2, int(value * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream
