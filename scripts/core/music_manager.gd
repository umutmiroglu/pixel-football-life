extends Node

const MUSIC_DIR: String = "res://assets/audio/music/"

const TRACK_FILES: Dictionary = {
	&"title": "title_loop.ogg",
	&"town": "town_loop.ogg",
	&"night": "night_loop.ogg",
	&"shop": "shop_loop.ogg",
	&"bistro": "bistro_loop.ogg",
	&"arcade": "arcade_loop.ogg",
	&"battle": "battle_loop.ogg"
}

const JINGLE_FILES: Dictionary = {
	&"victory": "jingle_victory.ogg",
	&"level_complete": "jingle_level_complete.ogg",
	&"inn_rest": "jingle_inn_rest.ogg",
	&"item_get": "jingle_item_get.ogg"
}

const BASE_MUSIC_DB: float = -12.0
const DUCKED_MUSIC_DB: float = -24.0

var _active_player: AudioStreamPlayer = null
var _inactive_player: AudioStreamPlayer = null
var _jingle_player: AudioStreamPlayer = null
var _current_track: StringName = &""
var _fade_tween: Tween = null
var _duck_tween: Tween = null
var _muted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_active_player = AudioStreamPlayer.new()
	_active_player.name = "MusicPlayerA"
	_active_player.bus = &"Music"
	_active_player.volume_db = BASE_MUSIC_DB
	_active_player.finished.connect(_on_track_finished.bind(_active_player))
	add_child(_active_player)

	_inactive_player = AudioStreamPlayer.new()
	_inactive_player.name = "MusicPlayerB"
	_inactive_player.bus = &"Music"
	_inactive_player.volume_db = -45.0
	_inactive_player.finished.connect(_on_track_finished.bind(_inactive_player))
	add_child(_inactive_player)

	_jingle_player = AudioStreamPlayer.new()
	_jingle_player.name = "JinglePlayer"
	_jingle_player.bus = &"SFX"
	_jingle_player.volume_db = -8.0
	_jingle_player.finished.connect(_on_jingle_finished)
	add_child(_jingle_player)

func _exit_tree() -> void:
	stop_all()

func stop_all() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	for p in [_active_player, _inactive_player, _jingle_player]:
		if p != null:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null
	_current_track = &""

func _load_ogg(filename: String, should_loop: bool) -> AudioStream:
	var path: String = MUSIC_DIR + filename
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res is AudioStreamOggVorbis:
		var ogg := (res as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = should_loop
		return ogg
	if res is AudioStream:
		return res as AudioStream
	return null

func play_track(track_id: StringName, fade_secs: float = 0.75) -> void:
	if track_id == _current_track and _active_player.playing:
		return
	if not TRACK_FILES.has(track_id):
		return
	var stream: AudioStream = _load_ogg(str(TRACK_FILES[track_id]), true)
	if stream == null:
		return

	_current_track = track_id
	var next_p: AudioStreamPlayer = _inactive_player
	var prev_p: AudioStreamPlayer = _active_player
	_active_player = next_p
	_inactive_player = prev_p

	next_p.stream = stream
	next_p.volume_db = -45.0
	if not _muted:
		next_p.play()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	var target_db: float = -45.0 if _muted else BASE_MUSIC_DB
	_fade_tween.tween_property(next_p, "volume_db", target_db, fade_secs)
	if prev_p.playing:
		_fade_tween.tween_property(prev_p, "volume_db", -45.0, fade_secs)
		_fade_tween.chain().tween_callback(prev_p.stop)

func play_town_for_time(minutes_from_midnight: int) -> void:
	if minutes_from_midnight >= 19 * 60 + 30:
		play_track(&"night", 1.2)
	else:
		play_track(&"town", 1.2)

func play_jingle(jingle_id: StringName) -> void:
	if _muted or not JINGLE_FILES.has(jingle_id):
		return
	var stream: AudioStream = _load_ogg(str(JINGLE_FILES[jingle_id]), false)
	if stream == null:
		return
	_jingle_player.stream = stream
	_jingle_player.play()
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("set_music_duck"):
		sm.call("set_music_duck", &"jingle", true)
	elif _active_player.playing:
		if _duck_tween != null and _duck_tween.is_valid():
			_duck_tween.kill()
		_duck_tween = create_tween()
		_duck_tween.tween_property(_active_player, "volume_db", DUCKED_MUSIC_DB, 0.18)

func _on_jingle_finished() -> void:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("set_music_duck"):
		sm.call("set_music_duck", &"jingle", false)
	elif not _muted and _active_player.playing:
		if _duck_tween != null and _duck_tween.is_valid():
			_duck_tween.kill()
		_duck_tween = create_tween()
		_duck_tween.tween_property(_active_player, "volume_db", BASE_MUSIC_DB, 0.45)

func _on_track_finished(p: AudioStreamPlayer) -> void:
	if p == _active_player and not _muted and p.stream != null:
		p.play()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo():
			if get_viewport().gui_get_focus_owner() is LineEdit:
				return
			# M tuşu artık Kasaba/Şehir Haritası için ayrıldı; müzik sessize alma F8 veya Ctrl+M!
			if ke.physical_keycode == KEY_F8 or (ke.physical_keycode == KEY_M and ke.ctrl_pressed):
				toggle_mute()

func is_muted() -> bool:
	return _muted

func toggle_mute() -> void:
	_muted = not _muted
	if _muted:
		_active_player.volume_db = -80.0
		_inactive_player.stop()
		_jingle_player.stop()
	else:
		_active_player.volume_db = BASE_MUSIC_DB
		if not _active_player.playing and _active_player.stream != null:
			_active_player.play()
