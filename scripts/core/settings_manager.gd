extends Node

signal settings_changed()
signal pause_menu_toggled(is_open: bool)

const SETTINGS_PATH: String = "user://settings.cfg"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const COZY_SETTINGS_ICON_PATH: String = "res://assets/sprites/icons/ui_cozy/settings.png"
const COZY_SOUND_ICON_PATH: String = "res://assets/sprites/icons/ui_cozy/sound.png"
const DISPLAY_MODES: PackedStringArray = ["windowed", "borderless", "fullscreen"]
const TEXT_SPEEDS: PackedStringArray = ["slow", "normal", "fast", "instant"]
const DUCK_TARGET_DB: float = -10.5
const DUCK_TWEEN_SECS: float = 0.22

const BUS_DEFS: Array[Dictionary] = [
	{ "key": "master", "bus": &"Master", "label": "Genel", "default": 1.0 },
	{ "key": "music", "bus": &"Music", "label": "Muzik", "default": 0.80 },
	{ "key": "sfx", "bus": &"SFX", "label": "Efekt", "default": 0.90 },
	{ "key": "ambience", "bus": &"Ambience", "label": "Ortam", "default": 0.75 },
	{ "key": "ui", "bus": &"UI", "label": "Arayuz", "default": 0.85 }
]

const BLOCKING_MODAL_CLASSES: PackedStringArray = [
	"StoryDialogueBox",
	"PCHubModal",
	"QuestJournalModal",
	"TownMapModal",
	"SeasonEndModal",
	"NegotiationModal",
	"CrisisEventModal",
	"InnerVoiceModal",
	"TrainingEventModal",
	"CardsMinigameModal",
	"SleepTransitionOverlay",
	"PhoneModal",
	"SideJobMinigameModal"
]

var volumes: Dictionary = {}
var display_mode: String = "windowed"
var text_speed: String = "normal"
var screen_shake_enabled: bool = true

var _duck_reasons: Dictionary = {}
var _duck_tween: Tween = null
var _inner_voice_lpf_idx: int = -1
var _inner_voice_active: bool = false
var _menu_open: bool = false
var _settings_only_mode: bool = false
var _showing_settings: bool = false

var _overlay_layer: CanvasLayer = null
var _backdrop: ColorRect = null
var _pause_card: PanelContainer = null
var _settings_card: PanelContainer = null
var _pause_resume_btn: Button = null
var _pause_save_label: Label = null
var _settings_first_control: Control = null
var _settings_back_btn: Button = null
var _slider_map: Dictionary = {}
var _pct_label_map: Dictionary = {}
var _display_btn: Button = null
var _text_speed_btn: Button = null
var _shake_btn: Button = null
var _suppress_slider_sfx: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PixelUITheme.get_crisp_ui_font()
	_reset_values_to_defaults()
	load_settings(SETTINGS_PATH)
	apply_all_settings()
	_build_overlay_ui()

func _exit_tree() -> void:
	PixelUITheme.clear_cache()
	CharacterPortrait.clear_cache()
	ProceduralCharacter.clear_cache()
	PixelVFX.clear_cache()

func _reset_values_to_defaults() -> void:
	volumes.clear()
	for bd in BUS_DEFS:
		volumes[str(bd["key"])] = float(bd["default"])
	display_mode = "windowed"
	text_speed = "normal"
	screen_shake_enabled = true

func reset_to_defaults(persist: bool = true) -> void:
	_reset_values_to_defaults()
	apply_all_settings()
	_sync_settings_ui()
	if persist:
		save_settings(SETTINGS_PATH)
	settings_changed.emit()

func load_settings(path: String = SETTINGS_PATH) -> bool:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(path)
	if err != OK:
		return false
	for bd in BUS_DEFS:
		var k: String = str(bd["key"])
		var def_v: float = float(bd["default"])
		volumes[k] = clampf(float(cfg.get_value("audio", k, def_v)), 0.0, 1.0)
	var loaded_disp: String = str(cfg.get_value("video", "display_mode", "windowed"))
	display_mode = loaded_disp if loaded_disp in DISPLAY_MODES else "windowed"
	var loaded_spd: String = str(cfg.get_value("gameplay", "text_speed", "normal"))
	text_speed = loaded_spd if loaded_spd in TEXT_SPEEDS else "normal"
	screen_shake_enabled = bool(cfg.get_value("gameplay", "screen_shake", true))
	return true

func save_settings(path: String = SETTINGS_PATH) -> bool:
	var cfg := ConfigFile.new()
	for bd in BUS_DEFS:
		var k: String = str(bd["key"])
		cfg.set_value("audio", k, clampf(float(volumes.get(k, float(bd["default"]))), 0.0, 1.0))
	cfg.set_value("video", "display_mode", display_mode)
	cfg.set_value("gameplay", "text_speed", text_speed)
	cfg.set_value("gameplay", "screen_shake", screen_shake_enabled)
	return cfg.save(path) == OK

func apply_all_settings() -> void:
	for bd in BUS_DEFS:
		var k: String = str(bd["key"])
		var bus_name: StringName = bd["bus"] as StringName
		apply_bus_volume(bus_name, float(volumes.get(k, float(bd["default"]))))
	apply_display_mode()

func apply_bus_volume(bus_name: StringName, slider01: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var gain: float = clampf(slider01, 0.0, 1.0)
	var should_mute: bool = gain <= 0.001
	AudioServer.set_bus_mute(idx, should_mute)
	if not should_mute:
		# Karesel eğri: algısal olarak 0..1 sürgü boyunca dengeli ses değişimi sağlar.
		AudioServer.set_bus_volume_linear(idx, gain * gain)

func set_volume(key: String, slider01: float, persist: bool = true) -> void:
	var clamped: float = clampf(slider01, 0.0, 1.0)
	volumes[key] = clamped
	for bd in BUS_DEFS:
		if str(bd["key"]) == key:
			apply_bus_volume(bd["bus"] as StringName, clamped)
			break
	if persist:
		save_settings(SETTINGS_PATH)
	settings_changed.emit()

func get_volume(key: String) -> float:
	for bd in BUS_DEFS:
		if str(bd["key"]) == key:
			return clampf(float(volumes.get(key, float(bd["default"]))), 0.0, 1.0)
	return 1.0

func set_music_duck(reason: StringName, active: bool, instant: bool = false) -> void:
	if active:
		_duck_reasons[reason] = true
	else:
		_duck_reasons.erase(reason)
	var idx: int = AudioServer.get_bus_index(&"MusicDuck")
	if idx == -1:
		return
	var target_db: float = DUCK_TARGET_DB if not _duck_reasons.is_empty() else 0.0
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	if instant or not is_inside_tree():
		AudioServer.set_bus_volume_db(idx, target_db)
		return
	var from_db: float = AudioServer.get_bus_volume_db(idx)
	if is_equal_approx(from_db, target_db):
		return
	_duck_tween = create_tween()
	_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.tween_method(
		func(db: float) -> void:
			var bi: int = AudioServer.get_bus_index(&"MusicDuck")
			if bi != -1:
				AudioServer.set_bus_volume_db(bi, db),
		from_db,
		target_db,
		DUCK_TWEEN_SECS
	)

func clear_all_music_ducks(instant: bool = false) -> void:
	_duck_reasons.clear()
	set_music_duck(&"__clear__", false, instant)

func is_music_ducked() -> bool:
	return not _duck_reasons.is_empty()

func set_inner_voice_atmosphere(active: bool) -> void:
	_inner_voice_active = active
	var idx: int = AudioServer.get_bus_index(&"MusicDuck")
	if idx != -1:
		if _inner_voice_lpf_idx == -1:
			var lpf := AudioEffectLowPassFilter.new()
			lpf.cutoff_hz = 540.0
			lpf.resonance = 0.35
			AudioServer.add_bus_effect(idx, lpf)
			_inner_voice_lpf_idx = AudioServer.get_bus_effect_count(idx) - 1
		if _inner_voice_lpf_idx >= 0 and _inner_voice_lpf_idx < AudioServer.get_bus_effect_count(idx):
			AudioServer.set_bus_effect_enabled(idx, _inner_voice_lpf_idx, active)
	set_music_duck(&"inner_voice", active)

func is_inner_voice_atmosphere_active() -> bool:
	return _inner_voice_active

func get_typewriter_cps() -> float:
	match text_speed:
		"slow":
			return 20.0
		"fast":
			return 54.0
		"instant":
			return 0.0
		_:
			return 30.0

func apply_display_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match display_mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(Vector2i(1280, 720))

func get_display_mode_label() -> String:
	match display_mode:
		"fullscreen":
			return "Tam Ekran"
		"borderless":
			return "Cercevesiz"
		_:
			return "Pencere (1280x720)"

func get_text_speed_label() -> String:
	match text_speed:
		"slow":
			return "Yavas"
		"fast":
			return "Hizli"
		"instant":
			return "Aninda"
		_:
			return "Normal"

func is_menu_open() -> bool:
	return _menu_open

func open_pause_menu() -> void:
	if _overlay_layer == null:
		_build_overlay_ui()
	_menu_open = true
	_settings_only_mode = false
	_showing_settings = false
	get_tree().paused = true
	_overlay_layer.visible = true
	_pause_card.visible = true
	_settings_card.visible = false
	_refresh_pause_save_summary()
	_sync_settings_ui()
	if _pause_resume_btn != null:
		_pause_resume_btn.grab_focus()
	pause_menu_toggled.emit(true)

func open_settings_only() -> void:
	if _overlay_layer == null:
		_build_overlay_ui()
	_menu_open = true
	_settings_only_mode = true
	_showing_settings = true
	_overlay_layer.visible = true
	_pause_card.visible = false
	_settings_card.visible = true
	_sync_settings_ui()
	if _settings_back_btn != null:
		_settings_back_btn.text = "KAPAT"
	if _settings_first_control != null:
		_settings_first_control.grab_focus()
	pause_menu_toggled.emit(true)

func close_menu() -> void:
	if not _menu_open:
		return
	save_settings(SETTINGS_PATH)
	_menu_open = false
	_showing_settings = false
	var was_pause: bool = not _settings_only_mode
	_settings_only_mode = false
	if _overlay_layer != null:
		_overlay_layer.visible = false
	if was_pause:
		get_tree().paused = false
	pause_menu_toggled.emit(false)

func get_overlay_root() -> Control:
	return _backdrop

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _menu_open:
		get_viewport().set_input_as_handled()
		var sfx: Node = get_node_or_null("/root/SoundFX")
		if sfx != null and sfx.has_method("play_click"):
			sfx.call("play_click")
		if _showing_settings and not _settings_only_mode:
			_show_pause_card()
		else:
			close_menu()
		return
	var cs: Node = get_tree().current_scene
	if cs == null or cs is MainMenu:
		return
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit:
		focus_owner.release_focus()
		get_viewport().set_input_as_handled()
		return
	if _has_blocking_gameplay_overlay(cs):
		return
	get_viewport().set_input_as_handled()
	var sfx_open: Node = get_node_or_null("/root/SoundFX")
	if sfx_open != null and sfx_open.has_method("play_click"):
		sfx_open.call("play_click")
	open_pause_menu()

func _has_blocking_gameplay_overlay(scene_root: Node) -> bool:
	var cd: Node = get_node_or_null("/root/CutsceneDirector")
	if cd != null and cd.has_method("is_playing") and bool(cd.call("is_playing")):
		return true
	var stack: Array[Node] = [scene_root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		if cur is Control:
			var ctrl := cur as Control
			if ctrl.visible:
				var scr: Script = ctrl.get_script() as Script
				if scr != null:
					var gname: String = str(scr.get_global_name())
					if gname in BLOCKING_MODAL_CLASSES:
						return true
		for ch in cur.get_children():
			stack.append(ch)
	return false

func _build_overlay_ui() -> void:
	if _overlay_layer != null:
		return
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "PauseSettingsLayer"
	_overlay_layer.layer = 95
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay_layer.visible = false
	add_child(_overlay_layer)

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.05, 0.09, 0.72)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_layer.add_child(_backdrop)

	_build_pause_card()
	_build_settings_card()

func _build_pause_card() -> void:
	_pause_card = PanelContainer.new()
	_pause_card.name = "PauseCard"
	_pause_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_card.offset_left = -88.0
	_pause_card.offset_top = -64.0
	_pause_card.offset_right = 88.0
	_pause_card.offset_bottom = 64.0
	PixelUITheme.apply_modern_panel(_pause_card, "panel", Vector4(8.0, 6.0, 8.0, 6.0))
	_backdrop.add_child(_pause_card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	_pause_card.add_child(vbox)

	var title := Label.new()
	title.text = "OYUN DURAKLATILDI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 7)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	vbox.add_child(title)

	_pause_resume_btn = _make_menu_button("DEVAM ET", true)
	_pause_resume_btn.pressed.connect(func() -> void:
		_play_ui_click()
		close_menu()
	)
	vbox.add_child(_pause_resume_btn)

	var settings_btn := _make_menu_button("AYARLAR", false)
	settings_btn.pressed.connect(func() -> void:
		_play_ui_click()
		_show_settings_card()
	)
	vbox.add_child(settings_btn)

	var main_menu_btn := _make_menu_button("ANA MENUYE DON", false)
	main_menu_btn.pressed.connect(_on_return_to_main_menu)
	vbox.add_child(main_menu_btn)

	var quit_btn := _make_menu_button("OYUNDAN CIK", false)
	quit_btn.pressed.connect(_on_quit_game)
	vbox.add_child(quit_btn)

	_pause_save_label = Label.new()
	_pause_save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_save_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_save_label.add_theme_font_size_override("font_size", 5)
	_pause_save_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94, 0.92))
	_pause_save_label.text = "Otomatik Kayit: Hazir"
	vbox.add_child(_pause_save_label)

func _build_settings_card() -> void:
	_settings_card = PanelContainer.new()
	_settings_card.name = "SettingsCard"
	_settings_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_card.offset_left = -148.0
	_settings_card.offset_top = -78.0
	_settings_card.offset_right = 148.0
	_settings_card.offset_bottom = 78.0
	_settings_card.visible = false
	PixelUITheme.apply_modern_panel(_settings_card, "panel", Vector4(7.0, 5.0, 7.0, 5.0))
	_backdrop.add_child(_settings_card)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 4)
	_settings_card.add_child(root_vbox)

	var title_row := HBoxContainer.new()
	title_row.name = "SettingsHeaderRow"
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 4)
	root_vbox.add_child(title_row)

	if ResourceLoader.exists(COZY_SETTINGS_ICON_PATH):
		var set_ic := TextureRect.new()
		set_ic.name = "SettingsHeaderIcon"
		set_ic.texture = load(COZY_SETTINGS_ICON_PATH) as Texture2D
		set_ic.custom_minimum_size = Vector2(11.0, 11.0)
		set_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		set_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		set_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		set_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(set_ic)

	var title := Label.new()
	title.text = "AYARLAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 7)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45, 1.0))
	title_row.add_child(title)

	# 2 kolonlu duzen: 320x180 ekranda en alt butonlar dahil %100 sigar!
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	root_vbox.add_child(cols)

	# Sol Kolon: 5 Ses Bus Surgusu
	var audio_col := VBoxContainer.new()
	audio_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_col.size_flags_stretch_ratio = 1.25
	audio_col.add_theme_constant_override("separation", 2)
	cols.add_child(audio_col)

	var audio_hdr_row := HBoxContainer.new()
	audio_hdr_row.name = "AudioHeaderRow"
	audio_hdr_row.add_theme_constant_override("separation", 3)
	audio_col.add_child(audio_hdr_row)

	if ResourceLoader.exists(COZY_SOUND_ICON_PATH):
		var snd_ic := TextureRect.new()
		snd_ic.name = "AudioHeaderIcon"
		snd_ic.texture = load(COZY_SOUND_ICON_PATH) as Texture2D
		snd_ic.custom_minimum_size = Vector2(9.0, 9.0)
		snd_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		snd_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		snd_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		snd_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		snd_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		audio_hdr_row.add_child(snd_ic)

	var audio_hdr := Label.new()
	audio_hdr.text = "SES SEVIYELERI"
	audio_hdr.add_theme_font_size_override("font_size", 5)
	audio_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0, 0.95))
	audio_hdr_row.add_child(audio_hdr)

	_slider_map.clear()
	_pct_label_map.clear()
	for bd in BUS_DEFS:
		var k: String = str(bd["key"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		audio_col.add_child(row)

		var lbl := Label.new()
		lbl.text = str(bd["label"])
		lbl.custom_minimum_size = Vector2(36.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.focus_mode = Control.FOCUS_ALL
		sl.custom_minimum_size = Vector2(68.0, 10.0)
		PixelUITheme.apply_pixel_slider(sl)
		sl.value_changed.connect(_on_volume_slider_changed.bind(k))
		row.add_child(sl)
		_slider_map[k] = sl
		if _settings_first_control == null:
			_settings_first_control = sl

		var pct := Label.new()
		pct.custom_minimum_size = Vector2(24.0, 0.0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct.add_theme_font_size_override("font_size", 5)
		pct.add_theme_color_override("font_color", Color(0.68, 0.94, 0.78, 1.0))
		row.add_child(pct)
		_pct_label_map[k] = pct

	# Sag Kolon: Goruntu & Oynanis
	var game_col := VBoxContainer.new()
	game_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_col.size_flags_stretch_ratio = 0.95
	game_col.add_theme_constant_override("separation", 3)
	cols.add_child(game_col)

	var game_hdr := Label.new()
	game_hdr.text = "GORUNTU & OYNANIS"
	game_hdr.add_theme_font_size_override("font_size", 5)
	game_hdr.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0, 0.95))
	game_col.add_child(game_hdr)

	var disp_lbl := Label.new()
	disp_lbl.text = "Ekran Modu"
	disp_lbl.add_theme_font_size_override("font_size", 5)
	disp_lbl.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96, 0.95))
	game_col.add_child(disp_lbl)
	_display_btn = _make_compact_button("")
	_display_btn.custom_minimum_size = Vector2(0.0, 12.0)
	_display_btn.pressed.connect(_on_cycle_display_mode)
	game_col.add_child(_display_btn)

	var spd_lbl := Label.new()
	spd_lbl.text = "Metin Hizi"
	spd_lbl.add_theme_font_size_override("font_size", 5)
	spd_lbl.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96, 0.95))
	game_col.add_child(spd_lbl)
	_text_speed_btn = _make_compact_button("")
	_text_speed_btn.custom_minimum_size = Vector2(0.0, 12.0)
	_text_speed_btn.pressed.connect(_on_cycle_text_speed)
	game_col.add_child(_text_speed_btn)

	var shk_lbl := Label.new()
	shk_lbl.text = "Sarsinti"
	shk_lbl.add_theme_font_size_override("font_size", 5)
	shk_lbl.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96, 0.95))
	game_col.add_child(shk_lbl)
	_shake_btn = _make_compact_button("")
	_shake_btn.custom_minimum_size = Vector2(0.0, 12.0)
	_shake_btn.pressed.connect(_on_toggle_screen_shake)
	game_col.add_child(_shake_btn)

	# Alt Buton Satiri (tam gorunur!)
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(foot_row)

	var reset_btn := _make_compact_button("VARSAYILAN")
	reset_btn.name = "SettingsResetBtn"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(func() -> void:
		_play_ui_click()
		reset_to_defaults(true)
	)
	foot_row.add_child(reset_btn)

	_settings_back_btn = _make_compact_button("GERI")
	_settings_back_btn.name = "SettingsBackBtn"
	_settings_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_primary_button(_settings_back_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	_settings_back_btn.pressed.connect(func() -> void:
		_play_ui_click()
		save_settings(SETTINGS_PATH)
		if _settings_only_mode:
			close_menu()
		else:
			_show_pause_card()
	)
	foot_row.add_child(_settings_back_btn)

func _make_menu_button(txt: String, is_primary: bool) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 6)
	if is_primary:
		PixelUITheme.apply_primary_button(btn, Vector4(6.0, 3.0, 6.0, 3.0))
	else:
		PixelUITheme.apply_secondary_button(btn, Vector4(6.0, 3.0, 6.0, 3.0))
	return btn

func _make_compact_button(txt: String) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(btn, Vector4(4.0, 2.0, 4.0, 2.0))
	return btn

func _show_pause_card() -> void:
	_showing_settings = false
	_settings_card.visible = false
	_pause_card.visible = true
	_refresh_pause_save_summary()
	if _pause_resume_btn != null:
		_pause_resume_btn.grab_focus()

func _show_settings_card() -> void:
	_showing_settings = true
	_pause_card.visible = false
	_settings_card.visible = true
	if _settings_back_btn != null:
		_settings_back_btn.text = "KAPAT" if _settings_only_mode else "GERI"
	_sync_settings_ui()
	if _settings_first_control != null:
		_settings_first_control.grab_focus()

func _sync_settings_ui() -> void:
	_suppress_slider_sfx = true
	for bd in BUS_DEFS:
		var k: String = str(bd["key"])
		var v: float = get_volume(k)
		if _slider_map.has(k):
			(_slider_map[k] as HSlider).value = v
		if _pct_label_map.has(k):
			(_pct_label_map[k] as Label).text = "%d%%" % roundi(v * 100.0)
	if _display_btn != null:
		_display_btn.text = get_display_mode_label()
	if _text_speed_btn != null:
		_text_speed_btn.text = get_text_speed_label()
	if _shake_btn != null:
		_shake_btn.text = "Acik" if screen_shake_enabled else "Kapali"
	_suppress_slider_sfx = false

func _refresh_pause_save_summary() -> void:
	if _pause_save_label == null:
		return
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		var s_num: int = int(gs.get("season"))
		var w_num: int = int(gs.get("week"))
		var club: String = str(gs.get("current_club_name"))
		var cash_v: int = int(gs.get("cash"))
		_pause_save_label.text = "Kariyer: S%d H%d • %s • %d TL" % [s_num, w_num, club, cash_v]
	else:
		_pause_save_label.text = "Otomatik Kayit: Gece Uykusunda"

func _on_volume_slider_changed(new_val: float, key: String) -> void:
	set_volume(key, new_val, false)
	if _pct_label_map.has(key):
		(_pct_label_map[key] as Label).text = "%d%%" % roundi(clampf(new_val, 0.0, 1.0) * 100.0)
	if not _suppress_slider_sfx and (key == "ui" or key == "sfx" or key == "master"):
		_play_ui_click()

func _on_cycle_display_mode() -> void:
	_play_ui_click()
	var idx: int = DISPLAY_MODES.find(display_mode)
	display_mode = DISPLAY_MODES[(idx + 1) % DISPLAY_MODES.size()]
	apply_display_mode()
	save_settings(SETTINGS_PATH)
	_sync_settings_ui()
	settings_changed.emit()

func _on_cycle_text_speed() -> void:
	_play_ui_click()
	var idx: int = TEXT_SPEEDS.find(text_speed)
	text_speed = TEXT_SPEEDS[(idx + 1) % TEXT_SPEEDS.size()]
	save_settings(SETTINGS_PATH)
	_sync_settings_ui()
	settings_changed.emit()

func _on_toggle_screen_shake() -> void:
	_play_ui_click()
	screen_shake_enabled = not screen_shake_enabled
	save_settings(SETTINGS_PATH)
	_sync_settings_ui()
	settings_changed.emit()

func _on_return_to_main_menu() -> void:
	_play_ui_click()
	save_settings(SETTINGS_PATH)
	_menu_open = false
	_showing_settings = false
	_settings_only_mode = false
	if _overlay_layer != null:
		_overlay_layer.visible = false
	get_tree().paused = false
	clear_all_music_ducks(true)
	var sfx: Node = get_node_or_null("/root/SoundFX")
	if sfx != null and sfx.has_method("stop_ambience"):
		sfx.call("stop_ambience")
	var st: Node = get_node_or_null("/root/SceneTransition")
	if st != null and st.has_method("change_scene"):
		st.call("change_scene", MAIN_MENU_SCENE_PATH, "circles_centre", 0.25)
	else:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)

func _on_quit_game() -> void:
	_play_ui_click()
	save_settings(SETTINGS_PATH)
	get_tree().paused = false
	get_tree().quit()

func _play_ui_click() -> void:
	var sfx: Node = get_node_or_null("/root/SoundFX")
	if sfx != null and sfx.has_method("play_click"):
		sfx.call("play_click")
