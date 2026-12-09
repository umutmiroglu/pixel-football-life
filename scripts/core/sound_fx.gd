extends Node

const SAMPLE_RATE: int = 22050
const CUSTOM_SFX_DIR: String = "res://assets/audio/sfx/"
const STEPS_SFX_DIR: String = "res://assets/audio/sfx/steps/"
const BLIPS_SFX_DIR: String = "res://assets/audio/sfx/blips/"
const AMBIENCE_DIR: String = "res://assets/audio/ambience/"

var _streams: Dictionary = {}
var _step_streams: Dictionary = {} # StringName -> Array[AudioStream]
var _blip_streams: Dictionary = {} # StringName -> AudioStream
var _ambience_streams: Dictionary = {} # StringName -> AudioStream
var _player: AudioStreamPlayer = null
var _ui_player: AudioStreamPlayer = null
var _step_player: AudioStreamPlayer = null
var _blip_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _current_ambience: StringName = &""
var _ambience_tween: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "GlobalSFXPlayer"
	_player.bus = &"SFX"
	_player.volume_db = -4.0
	_player.max_polyphony = 8
	add_child(_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "UISFXPlayer"
	_ui_player.bus = &"UI"
	_ui_player.volume_db = -4.5
	_ui_player.max_polyphony = 6
	add_child(_ui_player)

	_step_player = AudioStreamPlayer.new()
	_step_player.name = "FootstepSFXPlayer"
	_step_player.bus = &"SFX"
	_step_player.volume_db = -12.5
	_step_player.max_polyphony = 4
	add_child(_step_player)

	_blip_player = AudioStreamPlayer.new()
	_blip_player.name = "VoiceBlipPlayer"
	_blip_player.bus = &"UI"
	_blip_player.volume_db = -13.5
	_blip_player.max_polyphony = 4
	add_child(_blip_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "WorldAmbiencePlayer"
	_ambience_player.bus = &"Ambience"
	_ambience_player.volume_db = -30.0
	_ambience_player.finished.connect(_on_ambience_finished)
	add_child(_ambience_player)

	_register_sfx(&"kick", _synth_kick())
	_register_sfx(&"post", _synth_tone(620.0, 290.0, 0.22, 0.35, true))
	_register_sfx(&"goal", _synth_fanfare())
	_register_sfx(&"whistle", _synth_whistle())
	_register_sfx(&"card", _synth_tone(540.0, 820.0, 0.08, 0.22, false))
	_register_sfx(&"cash", _synth_double_chime(880.0, 1320.0))
	_register_sfx(&"door", _synth_tone(210.0, 140.0, 0.11, 0.25, false))
	_register_sfx(&"knock", _synth_knock())
	_register_sfx(&"click", _synth_tone(680.0, 740.0, 0.04, 0.16, false))
	_register_sfx(&"confirm", _synth_double_chime(660.0, 880.0))
	_register_sfx(&"error", _synth_tone(260.0, 160.0, 0.14, 0.24, false))
	_register_sfx(&"level_up", _synth_double_chime(660.0, 1100.0))
	_register_sfx(&"type_blip", _synth_tone(780.0, 820.0, 0.03, 0.12, false))
	_register_sfx(&"notification", _synth_double_chime(740.0, 988.0))
	_register_sfx(&"achievement", _synth_fanfare())
	_register_sfx(&"crowd_roar", _synth_crowd_roar())
	_register_sfx(&"crowd_gasp", _synth_crowd_gasp())

	_load_footstep_bank(&"grass", "step_grass")
	_load_footstep_bank(&"stone", "step_stone")
	_load_footstep_bank(&"wood", "step_wood")
	_load_voice_blip(&"male", "blip_mid_mid.wav")
	_load_voice_blip(&"female", "blip_pip_high.wav")
	_load_voice_blip(&"gruff", "blip_gruff_low.wav")
	_load_voice_blip(&"fast", "blip_tiny_mid.wav")
	_load_voice_blip(&"advance", "text_advance.wav")
	_load_ambience(&"rain", "rain_loop_01.wav")
	_load_ambience(&"wind", "wind_loop_01.wav")
	_load_ambience(&"fire", "fire_loop_01.wav")
	_load_ambience(&"crowd", "crowd_loop_01.wav")
	if not _ambience_streams.has(&"crowd"):
		_ambience_streams[&"crowd"] = _synth_crowd_murmur()

func _exit_tree() -> void:
	stop_all()
	_streams.clear()
	_step_streams.clear()
	_blip_streams.clear()
	_ambience_streams.clear()

func stop_all() -> void:
	_current_ambience = &""
	if _ambience_tween != null and _ambience_tween.is_valid():
		_ambience_tween.kill()
	for p in [_player, _ui_player, _step_player, _blip_player, _ambience_player]:
		if p != null:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null

func _load_voice_blip(voice_key: StringName, fname: String) -> void:
	var p: String = BLIPS_SFX_DIR + fname
	if ResourceLoader.exists(p):
		var res: Resource = load(p)
		if res is AudioStream:
			_blip_streams[voice_key] = res as AudioStream

func play_voice_blip(voice_key: StringName = &"male") -> void:
	if _blip_player == null:
		return
	var k: StringName = voice_key if _blip_streams.has(voice_key) else &"male"
	if not _blip_streams.has(k):
		play_type_blip()
		return
	_blip_player.stream = _blip_streams[k] as AudioStream
	_blip_player.pitch_scale = randf_range(0.93, 1.07)
	_blip_player.volume_db = -14.0
	_blip_player.play()

func play_text_advance() -> void:
	if _blip_player != null and _blip_streams.has(&"advance"):
		_blip_player.stream = _blip_streams[&"advance"] as AudioStream
		_blip_player.pitch_scale = randf_range(0.96, 1.04)
		_blip_player.volume_db = -10.5
		_blip_player.play()
	else:
		play_click()

func _load_footstep_bank(surf: StringName, prefix: String) -> void:
	var list: Array[AudioStream] = []
	for i in range(1, 5):
		var p: String = "%s%s_%02d.wav" % [STEPS_SFX_DIR, prefix, i]
		if ResourceLoader.exists(p):
			var st: Resource = load(p)
			if st is AudioStream:
				list.append(st as AudioStream)
	if not list.is_empty():
		_step_streams[surf] = list

func _load_ambience(kind: StringName, fname: String) -> void:
	var p: String = AMBIENCE_DIR + fname
	if not ResourceLoader.exists(p):
		return
	var res: Resource = load(p)
	if res is AudioStreamWAV:
		var wav: AudioStreamWAV = (res as AudioStreamWAV).duplicate() as AudioStreamWAV
		var bytes_per_sample: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if wav.stereo:
			bytes_per_sample *= 2
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(wav.data.size() / maxi(bytes_per_sample, 1), 1)
		_ambience_streams[kind] = wav
	elif res is AudioStream:
		_ambience_streams[kind] = res as AudioStream

func play_footstep(surface: StringName, is_sprinting: bool = false) -> void:
	if _step_player == null:
		return
	var bank_key: StringName = &"grass" if surface == &"sand" else surface
	if not _step_streams.has(bank_key):
		bank_key = &"stone"
	if not _step_streams.has(bank_key):
		return
	var list: Array = _step_streams[bank_key] as Array
	if list.is_empty():
		return
	_step_player.stream = list[randi() % list.size()] as AudioStream
	var base_pitch: float = 0.88 if surface == &"sand" else (1.06 if is_sprinting else 0.98)
	_step_player.pitch_scale = base_pitch + randf_range(-0.07, 0.07)
	_step_player.volume_db = -10.5 if is_sprinting else -13.5
	_step_player.play()

func set_ambience(kind: StringName, target_db: float = -16.0) -> void:
	if _ambience_player == null:
		return
	if kind == &"" or kind == &"none" or not _ambience_streams.has(kind):
		stop_ambience()
		return
	if _current_ambience == kind and _ambience_player.playing:
		if _ambience_tween != null and _ambience_tween.is_valid():
			_ambience_tween.kill()
		_ambience_tween = create_tween()
		_ambience_tween.tween_property(_ambience_player, "volume_db", target_db, 0.45)
		return
	_current_ambience = kind
	_ambience_player.stream = _ambience_streams[kind] as AudioStream
	_ambience_player.volume_db = -32.0
	_ambience_player.play()
	if _ambience_tween != null and _ambience_tween.is_valid():
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience_player, "volume_db", target_db, 0.55)

func stop_ambience() -> void:
	_current_ambience = &""
	if _ambience_player == null or not _ambience_player.playing:
		return
	if _ambience_tween != null and _ambience_tween.is_valid():
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience_player, "volume_db", -38.0, 0.35)
	_ambience_tween.tween_callback(_ambience_player.stop)

func _on_ambience_finished() -> void:
	if _current_ambience != &"" and _ambience_player != null:
		_ambience_player.play()

func _register_sfx(sfx_name: StringName, fallback: AudioStreamWAV) -> void:
	var custom_wav: String = CUSTOM_SFX_DIR + String(sfx_name) + ".wav"
	if ResourceLoader.exists(custom_wav):
		var loaded: Resource = load(custom_wav)
		if loaded is AudioStream:
			_streams[sfx_name] = loaded
			return
	_streams[sfx_name] = fallback

func play(sfx_name: StringName, pitch_jitter: float = 0.05) -> void:
	if _player == null or not _streams.has(sfx_name):
		return
	_player.stream = _streams[sfx_name] as AudioStream
	_player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	_player.play()

func play_ui(sfx_name: StringName, pitch_jitter: float = 0.04) -> void:
	if _ui_player == null or not _streams.has(sfx_name):
		return
	_ui_player.stream = _streams[sfx_name] as AudioStream
	_ui_player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	_ui_player.play()

func play_kick() -> void: play(&"kick", 0.08)
func play_post() -> void: play(&"post", 0.05)
func play_goal() -> void: play(&"goal", 0.02)
func play_whistle() -> void: play(&"whistle", 0.02)
func play_card() -> void: play(&"card", 0.08)
func play_cash() -> void: play(&"cash", 0.03)
func play_door() -> void: play(&"door", 0.06)
func play_knock() -> void: play(&"knock", 0.04)
func play_click() -> void: play_ui(&"click", 0.05)
func play_confirm() -> void: play_ui(&"confirm", 0.03)
func play_error() -> void: play_ui(&"error", 0.04)
func play_level_up() -> void: play(&"level_up", 0.02)
func play_type_blip() -> void: play_ui(&"type_blip", 0.10)
func play_notification() -> void: play_ui(&"notification", 0.03)
func play_achievement() -> void: play(&"achievement", 0.01)
func play_crowd_roar() -> void: play(&"crowd_roar", 0.03)
func play_crowd_gasp() -> void: play(&"crowd_gasp", 0.05)

func _build_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav

func _synth_kick() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.11)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(185.0, 52.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * (1.0 - t)
		arr[i] = sin(phase) * env * 0.48
	return _build_wav(arr)

func _synth_knock() -> AudioStreamWAV:
	# 3 vuruslu dogal, tok ahsap kapi tikirtisi (oyuk govde rezonansi + eklem vurusu + hafif oda yankisi)
	var dur: float = 0.56
	var count: int = int(SAMPLE_RATE * dur)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44771
	var taps: Array[Dictionary] = [
		{ "t": 0.015, "gain": 0.88, "pitch": 1.00 },
		{ "t": 0.175, "gain": 1.00, "pitch": 1.05 },
		{ "t": 0.345, "gain": 0.92, "pitch": 0.96 }
	]
	var prev_noise: float = 0.0
	for i in count:
		var sec: float = float(i) / float(SAMPLE_RATE)
		var sample: float = 0.0
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		# Yumusak dusuk geciren gurultu filtresi (keskin dijital cizirti yerine gercek parmak/ahsap darbesi)
		prev_noise = prev_noise * 0.72 + raw_n * 0.28
		for tap in taps:
			var dt: float = sec - float(tap["t"])
			if dt >= 0.0 and dt < 0.13:
				var p: float = float(tap["pitch"])
				var g: float = float(tap["gain"])
				var f_thud: float = lerpf(124.0 * p, 74.0 * p, clampf(dt / 0.055, 0.0, 1.0))
				var env_thud: float = exp(-dt * 38.0)
				var env_body: float = exp(-dt * 24.0)
				var env_click: float = exp(-dt * 140.0)
				var thud: float = sin(TAU * f_thud * dt) * 0.62 * env_thud
				var hollow: float = (sin(TAU * 238.0 * p * dt) * 0.28 + sin(TAU * 412.0 * p * dt) * 0.14) * env_body
				var knuckle: float = prev_noise * 0.55 * env_click
				sample += (thud + hollow + knuckle) * g
		arr[i] = clampf(sample * 0.78, -0.94, 0.94)
	return _build_wav(arr)

func _synth_tone(f0: float, f1: float, dur: float, vol: float, metallic: bool) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = 1.0 - t
		var s: float = sin(phase)
		if metallic:
			s = (s + 0.45 * sin(phase * 2.7)) * 0.7
		arr[i] = s * env * vol
	return _build_wav(arr)

func _synth_double_chime(f0: float, f1: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.24)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = f0 if t < 0.45 else f1
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * 0.9
		arr[i] = sin(phase) * env * 0.28
	return _build_wav(arr)

func _synth_whistle() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.34)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var trill: float = 2750.0 + sin(t * TAU * 22.0) * 180.0
		phase += TAU * trill / float(SAMPLE_RATE)
		var env: float = minf(t * 14.0, 1.0) * (1.0 - t * 0.85)
		arr[i] = sin(phase) * env * 0.22
	return _build_wav(arr)

func _synth_fanfare() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.48)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = 523.25 if t < 0.28 else (659.25 if t < 0.56 else 783.99)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = minf(t * 20.0, 1.0) * (1.0 - maxf((t - 0.65) / 0.35, 0.0))
		arr[i] = (sin(phase) + 0.3 * sin(phase * 2.0)) * env * 0.24
	return _build_wav(arr)

func _synth_crowd_roar() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 1.45)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42107
	var lp_hi: float = 0.0
	var lp_lo: float = 0.0
	var lp_warm: float = 0.0
	var ph1: float = 0.0
	var ph2: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var n: float = rng.randf_range(-1.0, 1.0)
		lp_hi += (n - lp_hi) * 0.32
		lp_lo += (n - lp_lo) * 0.055
		lp_warm += (n - lp_warm) * 0.14
		var crowd_band: float = (lp_hi - lp_lo) * 1.45 + lp_warm * 0.45
		# Coşkulu tribün uğultusu zarfı: hızlı patlama + dalgalı tezahürat + sıcak sönüm
		var attack: float = minf(t / 0.11, 1.0)
		var decay: float = 1.0 - maxf((t - 0.42) / 0.58, 0.0)
		var swell: float = 0.88 + 0.12 * sin(t * TAU * 4.2)
		ph1 += TAU * 261.63 / float(SAMPLE_RATE)
		ph2 += TAU * 392.00 / float(SAMPLE_RATE)
		var cheer_harm: float = (sin(ph1) + 0.6 * sin(ph2)) * 0.045
		arr[i] = clampf((crowd_band + cheer_harm) * attack * decay * swell * 0.68, -0.95, 0.95)
	return _build_wav(arr)

func _synth_crowd_gasp() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.58)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90311
	var lp_hi: float = 0.0
	var lp_lo: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var n: float = rng.randf_range(-1.0, 1.0)
		# Direkten dönünce veya tehlikede aşağı kayan "OOOOOH!" tribün nefesi
		var cut_hi: float = lerpf(0.28, 0.11, t)
		var cut_lo: float = lerpf(0.08, 0.03, t)
		lp_hi += (n - lp_hi) * cut_hi
		lp_lo += (n - lp_lo) * cut_lo
		var env: float = sin(t * PI)
		arr[i] = clampf((lp_hi - lp_lo) * env * 1.25, -0.9, 0.9)
	return _build_wav(arr)

func _synth_crowd_murmur() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 2.4)
	var arr := PackedFloat32Array()
	arr.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71024
	var lp_hi: float = 0.0
	var lp_lo: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var n: float = rng.randf_range(-1.0, 1.0)
		lp_hi += (n - lp_hi) * 0.16
		lp_lo += (n - lp_lo) * 0.032
		var wave: float = 0.86 + 0.14 * sin(t * TAU)
		arr[i] = (lp_hi - lp_lo) * wave * 0.52
	# Kusursuz döngü (tıklamasız loop) için son %10 ile başı yumuşak çapraz erit
	var fade_len: int = int(float(count) * 0.10)
	for i in fade_len:
		var alpha: float = float(i) / float(fade_len)
		var tail_idx: int = count - fade_len + i
		arr[tail_idx] = lerpf(arr[tail_idx], arr[i], alpha)
	var wav: AudioStreamWAV = _build_wav(arr)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav
