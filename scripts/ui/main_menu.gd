class_name MainMenu
extends Control

const TOWN_SCENE_PATH: String = "res://scenes/world/starter_town.tscn"
const PROLOGUE_SCENE_PATH: String = "res://scenes/ui/opening_prologue.tscn"
const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const TITLE_FONT: FontFile = preload("res://assets/fonts/Gridwright-Arcade-Shadow.ttf")
const GAME_LOGO_PATH: String = "res://assets/sprites/ui/game_logo.png"
const PARALLAX_ROOT: String = "res://assets/sprites/parallax/"
const PARALLAX_THEMES: Array[Dictionary] = [
	{
		"id": "meadow_day",
		"label": "Cayir (Gunduz)",
		"layers": [
			{ "file": "01_sky.png", "speed": 0.0 },
			{ "file": "02_clouds.png", "speed": 5.0 },
			{ "file": "03_mountains.png", "speed": 9.0 },
			{ "file": "04_far_hills.png", "speed": 15.0 },
			{ "file": "05_hills.png", "speed": 24.0 },
			{ "file": "06_grass.png", "speed": 38.0 }
		]
	},
	{
		"id": "meadow_sunset",
		"label": "Cayir (Gunbatimi)",
		"layers": [
			{ "file": "01_sky.png", "speed": 0.0 },
			{ "file": "02_clouds.png", "speed": 5.0 },
			{ "file": "03_mountains.png", "speed": 9.0 },
			{ "file": "04_far_hills.png", "speed": 15.0 },
			{ "file": "05_hills.png", "speed": 24.0 },
			{ "file": "06_grass.png", "speed": 38.0 }
		]
	},
	{
		"id": "city_sunset",
		"label": "Sehir (Gunbatimi)",
		"layers": [
			{ "file": "01_sky.png", "speed": 0.0 },
			{ "file": "02_clouds.png", "speed": 5.0 },
			{ "file": "03_far_skyline.png", "speed": 10.0 },
			{ "file": "04_buildings.png", "speed": 18.0 },
			{ "file": "05_rooftops.png", "speed": 28.0 },
			{ "file": "06_rooftop.png", "speed": 42.0 }
		]
	},
	{
		"id": "city_night",
		"label": "Sehir (Gece)",
		"layers": [
			{ "file": "01_sky_sheet.png", "speed": 0.0, "frames": 4 },
			{ "file": "02_clouds.png", "speed": 4.0 },
			{ "file": "03_far_skyline.png", "speed": 9.0 },
			{ "file": "04_buildings.png", "speed": 16.0 },
			{ "file": "05_rooftops.png", "speed": 26.0 },
			{ "file": "06_rooftop.png", "speed": 38.0 }
		]
	}
]
const START_FREE_POINTS: int = 15

const STAT_META: Array[Dictionary] = [
	{ "key": "speed", "label": "Hiz" },
	{ "key": "dribbling", "label": "Calim" },
	{ "key": "passing", "label": "Pas" },
	{ "key": "shooting", "label": "Sut" },
	{ "key": "curve", "label": "Falso" },
	{ "key": "physical", "label": "Fizik" }
]

@onready var parallax_bg: Control = %ParallaxBg
@onready var center_card: PanelContainer = $CenterCard
@onready var top_title_row: HBoxContainer = $CenterCard/VBox/TopTitleRow
@onready var name_input: LineEdit = %NameInput
@onready var rand_btn: Button = %RandNameBtn
@onready var pos_cam_btn: Button = %PosCAMBtn
@onready var pos_st_btn: Button = %PosSTBtn
@onready var pos_wing_btn: Button = %PosWINGBtn
@onready var preview_holder: Node2D = %PreviewHolder
@onready var menu_portrait: CharacterPortrait = %MenuPortrait
@onready var appearance_box: VBoxContainer = %AppearanceBox
@onready var points_label: Label = %PointsLeftLabel
@onready var stats_alloc_box: VBoxContainer = %StatsAllocBox
@onready var start_new_btn: Button = %StartNewBtn
@onready var continue_btn: Button = %ContinueBtn

var _selected_pos: FootballerStats.Position = FootballerStats.Position.CAM
var _custom_app: CharacterAppearance = null
var _preview_char: ProceduralCharacter = null
var _points_left: int = START_FREE_POINTS
var _bonus_stats: Dictionary = {}
var _base_stats: Dictionary = {}
var _stat_val_labels: Dictionary = {}
var _app_val_labels: Dictionary = {}
var _parallax_nodes: Array[Dictionary] = []
var _parallax_theme_idx: int = 3 # Varsayilan acilis temasi: Sehir (Gece) — AFTER HOURS FC logosuyla tam uyum!
var _sky_anim_t: float = 0.0
var _title_overlay: Control = null
var _splash_continue_btn: Button = null
var _theme_cycle_btn: Button = null

func _ready() -> void:
	Engine.time_scale = 1.0
	SoundFX.stop_ambience()
	MusicManager.play_track(&"title", 0.5)
	_build_parallax_background()
	_build_title_splash_overlay()
	PixelUITheme.apply_modern_panel(center_card, "panel", Vector4(8.0, 7.0, 8.0, 7.0))
	PixelUITheme.apply_primary_button(start_new_btn, Vector4(6.0, 3.0, 6.0, 3.0))
	PixelUITheme.apply_secondary_button(continue_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_secondary_button(rand_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_pixel_line_edit(name_input, Vector4(4.0, 2.0, 4.0, 2.0))
	for pb in [pos_cam_btn, pos_st_btn, pos_wing_btn]:
		PixelUITheme.apply_secondary_button(pb, Vector4(5.0, 2.0, 5.0, 2.0))
	_custom_app = CharacterAppearance.create_random(Color(0.14, 0.84, 0.98, 1.0), Color(0.95, 0.97, 1.0, 1.0), -1, false, &"kit", false)
	_preview_char = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_preview_char.scale = Vector2(1.5, 1.5)
	preview_holder.add_child(_preview_char)

	name_input.text = NameGenerator.generate_male_name("TR", false)
	rand_btn.pressed.connect(_on_randomize_all)
	pos_cam_btn.pressed.connect(func() -> void: _select_pos(FootballerStats.Position.CAM))
	pos_st_btn.pressed.connect(func() -> void: _select_pos(FootballerStats.Position.ST))
	pos_wing_btn.pressed.connect(func() -> void: _select_pos(FootballerStats.Position.WING))
	start_new_btn.pressed.connect(_on_start_new)
	continue_btn.pressed.connect(_on_continue)

	_build_appearance_controls()
	_build_stat_controls()
	_select_pos(FootballerStats.Position.CAM)
	_refresh_appearance_ui()
	_refresh_save_button()

	# Açılışta tüm 6 katmanlı canlı parallax manzarasını sergileyen Title ekranı görünür!
	center_card.visible = false
	_title_overlay.visible = true
	_focus_primary_splash_button()

func _build_title_splash_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)
	# CreditsBar en üstte kalsın diye CenterCard'dan hemen önceye al
	move_child(_title_overlay, center_card.get_index())

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.offset_left = -124.0
	vbox.offset_top = -80.0
	vbox.offset_right = 124.0
	vbox.offset_bottom = 78.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 3)
	_title_overlay.add_child(vbox)

	if ResourceLoader.exists(GAME_LOGO_PATH):
		var logo_tex: Texture2D = load(GAME_LOGO_PATH) as Texture2D
		if logo_tex != null:
			var logo_rect := TextureRect.new()
			logo_rect.texture = logo_tex
			logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			logo_rect.custom_minimum_size = Vector2(float(logo_tex.get_width()), float(logo_tex.get_height()))
			logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(logo_rect)
	else:
		var logo := Label.new()
		logo.text = "AFTER HOURS FC"
		logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		logo.add_theme_font_override("font", TITLE_FONT)
		logo.add_theme_font_size_override("font_size", 13)
		logo.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36, 1.0))
		logo.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.14, 0.96))
		logo.add_theme_constant_override("outline_size", 4)
		vbox.add_child(logo)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 5.0)
	vbox.add_child(spacer)

	var btn_box := VBoxContainer.new()
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_box.custom_minimum_size = Vector2(156.0, 0.0)
	btn_box.add_theme_constant_override("separation", 4)
	vbox.add_child(btn_box)

	_splash_continue_btn = Button.new()
	_splash_continue_btn.visible = false
	_splash_continue_btn.add_theme_font_size_override("font_size", 6)
	PixelUITheme.apply_primary_button(_splash_continue_btn, Vector4(8.0, 4.0, 8.0, 4.0))
	_splash_continue_btn.pressed.connect(_on_continue)
	btn_box.add_child(_splash_continue_btn)

	var new_career_btn := Button.new()
	new_career_btn.name = "SplashNewCareerBtn"
	new_career_btn.text = "YENI KARIYER OLUSTUR"
	new_career_btn.focus_mode = Control.FOCUS_ALL
	new_career_btn.add_theme_font_size_override("font_size", 6)
	PixelUITheme.apply_secondary_button(new_career_btn, Vector4(8.0, 4.0, 8.0, 4.0))
	new_career_btn.pressed.connect(_on_open_creator)
	btn_box.add_child(new_career_btn)

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 4)
	btn_box.add_child(util_row)

	var settings_btn := Button.new()
	settings_btn.name = "SplashSettingsBtn"
	settings_btn.text = "AYARLAR"
	settings_btn.focus_mode = Control.FOCUS_ALL
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(settings_btn, Vector4(6.0, 3.0, 6.0, 3.0))
	settings_btn.pressed.connect(_on_open_settings)
	util_row.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.name = "SplashQuitBtn"
	quit_btn.text = "CIKIS"
	quit_btn.focus_mode = Control.FOCUS_ALL
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(quit_btn, Vector4(6.0, 3.0, 6.0, 3.0))
	quit_btn.pressed.connect(_on_quit_pressed)
	util_row.add_child(quit_btn)

	# Sağ üstte canlı parallax tema değiştirici
	_theme_cycle_btn = Button.new()
	_theme_cycle_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_theme_cycle_btn.offset_left = -84.0
	_theme_cycle_btn.offset_top = 4.0
	_theme_cycle_btn.offset_right = -4.0
	_theme_cycle_btn.offset_bottom = 17.0
	_theme_cycle_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(_theme_cycle_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	_theme_cycle_btn.pressed.connect(_on_cycle_parallax_theme)
	_title_overlay.add_child(_theme_cycle_btn)
	_refresh_theme_btn_label()

	# Karakter oluşturucu üstüne '< GERI' butonu ekle
	var back_btn := Button.new()
	back_btn.text = "< GERI"
	back_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(back_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	back_btn.pressed.connect(_on_back_to_splash)
	top_title_row.add_child(back_btn)
	top_title_row.move_child(back_btn, 0)

func _on_open_creator() -> void:
	SoundFX.play_click()
	_title_overlay.visible = false
	center_card.visible = true

func _on_back_to_splash() -> void:
	SoundFX.play_click()
	center_card.visible = false
	_title_overlay.visible = true
	_focus_primary_splash_button()

func _focus_primary_splash_button() -> void:
	if _splash_continue_btn != null and _splash_continue_btn.visible:
		_splash_continue_btn.grab_focus()
		return
	var new_btn: Node = _title_overlay.find_child("SplashNewCareerBtn", true, false) if _title_overlay != null else null
	if new_btn is Control:
		(new_btn as Control).grab_focus()

func _on_open_settings() -> void:
	SoundFX.play_click()
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("open_settings_only"):
		sm.call("open_settings_only")

func _on_quit_pressed() -> void:
	SoundFX.play_click()
	get_tree().quit()

func _on_cycle_parallax_theme() -> void:
	SoundFX.play_click()
	_parallax_theme_idx = (_parallax_theme_idx + 1) % PARALLAX_THEMES.size()
	_build_parallax_background()
	_refresh_theme_btn_label()

func _refresh_theme_btn_label() -> void:
	if _theme_cycle_btn != null:
		var t: Dictionary = PARALLAX_THEMES[_parallax_theme_idx]
		_theme_cycle_btn.text = str(t["label"])

func _build_parallax_background() -> void:
	for c in parallax_bg.get_children():
		c.queue_free()
	_parallax_nodes.clear()
	var theme_d: Dictionary = PARALLAX_THEMES[_parallax_theme_idx]
	var dir_path: String = PARALLAX_ROOT + str(theme_d["id"]) + "/"
	for layer_v in (theme_d["layers"] as Array):
		var layer: Dictionary = layer_v as Dictionary
		var path: String = dir_path + str(layer["file"])
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex == null:
			continue
		var frames: int = int(layer.get("frames", 1))
		var tr := TextureRect.new()
		var atlas: AtlasTexture = null
		if frames > 1:
			atlas = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(0.0, 0.0, 640.0, 180.0)
			tr.texture = atlas
			tr.stretch_mode = TextureRect.STRETCH_KEEP
			tr.size = Vector2(640.0, 180.0)
		else:
			tr.texture = tex
			tr.stretch_mode = TextureRect.STRETCH_TILE
			tr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			tr.size = Vector2(1280.0, 180.0)
		tr.position = Vector2.ZERO
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parallax_bg.add_child(tr)
		_parallax_nodes.append({
			"node": tr,
			"speed": float(layer["speed"]),
			"offset": 0.0,
			"atlas": atlas,
			"frames": frames
		})

func _process(delta: float) -> void:
	_sky_anim_t += delta
	for entry in _parallax_nodes:
		var frames: int = int(entry.get("frames", 1))
		if frames > 1 and entry.get("atlas") != null:
			var at: AtlasTexture = entry["atlas"] as AtlasTexture
			var f_idx: int = int(_sky_anim_t * 3.0) % frames
			at.region = Rect2(0.0, float(f_idx) * 180.0, 640.0, 180.0)
		var spd: float = float(entry["speed"])
		if spd <= 0.0:
			continue
		var off: float = fmod(float(entry["offset"]) + spd * delta, 640.0)
		entry["offset"] = off
		var tr: TextureRect = entry["node"] as TextureRect
		tr.position.x = -off

func _build_appearance_controls() -> void:
	var rows: Array[Dictionary] = [
		{ "key": "skin_color_idx", "label": "Ten", "max": CharacterAppearance.SKIN_LABELS.size() },
		{ "key": "hair_idx", "label": "Sac", "max": CharacterAppearance.HAIR_STYLE_LABELS.size() },
		{ "key": "hair_color_idx", "label": "Sac R.", "max": CharacterAppearance.HAIR_COLOR_LABELS.size() },
		{ "key": "beard_idx", "label": "Sakal", "max": CharacterAppearance.BEARD_LABELS.size() },
		{ "key": "eye_color_idx", "label": "Goz", "max": CharacterAppearance.EYE_COLOR_LABELS.size() },
		{ "key": "accessory_idx", "label": "Akses.", "max": CharacterAppearance.ACCESSORY_LABELS.size() }
	]
	for r in rows:
		var k: String = str(r["key"])
		var max_cnt: int = int(r["max"])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 2)

		var lbl := Label.new()
		lbl.custom_minimum_size = Vector2(34.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.text = str(r["label"])
		h.add_child(lbl)

		var b_prev := Button.new()
		b_prev.text = "<"
		b_prev.custom_minimum_size = Vector2(12.0, 10.0)
		b_prev.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_compact_pixel_button(b_prev, Vector4(3.0, 1.0, 3.0, 1.0))
		b_prev.pressed.connect(_step_appearance.bind(k, -1, max_cnt))
		h.add_child(b_prev)

		var v_lbl := Label.new()
		v_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_lbl.clip_text = true
		v_lbl.add_theme_font_size_override("font_size", 5)
		v_lbl.text = "-"
		h.add_child(v_lbl)
		_app_val_labels[k] = v_lbl

		var b_next := Button.new()
		b_next.text = ">"
		b_next.custom_minimum_size = Vector2(12.0, 10.0)
		b_next.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_compact_pixel_button(b_next, Vector4(3.0, 1.0, 3.0, 1.0))
		b_next.pressed.connect(_step_appearance.bind(k, 1, max_cnt))
		h.add_child(b_next)

		appearance_box.add_child(h)

func _build_stat_controls() -> void:
	for sm in STAT_META:
		var k: String = str(sm["key"])
		_bonus_stats[k] = 0
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.text = str(sm["label"])
		h.add_child(lbl)

		var b_min := Button.new()
		b_min.text = "-"
		b_min.custom_minimum_size = Vector2(13.0, 10.0)
		b_min.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_compact_pixel_button(b_min, Vector4(4.0, 1.0, 4.0, 1.0))
		b_min.pressed.connect(_adjust_stat.bind(k, -1))
		h.add_child(b_min)

		var v_lbl := Label.new()
		v_lbl.custom_minimum_size = Vector2(30.0, 0.0)
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_lbl.add_theme_font_size_override("font_size", 5)
		v_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42, 1.0))
		h.add_child(v_lbl)
		_stat_val_labels[k] = v_lbl

		var b_plus := Button.new()
		b_plus.text = "+"
		b_plus.custom_minimum_size = Vector2(13.0, 10.0)
		b_plus.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_compact_pixel_button(b_plus, Vector4(4.0, 1.0, 4.0, 1.0))
		b_plus.pressed.connect(_adjust_stat.bind(k, 1))
		h.add_child(b_plus)

		stats_alloc_box.add_child(h)

func _step_appearance(field: String, delta: int, max_cnt: int) -> void:
	SoundFX.play_click()
	var cur: int = int(_custom_app.get(field))
	var nxt: int = (cur + delta + max_cnt) % max_cnt
	_custom_app.set(field, nxt)
	_refresh_appearance_ui()

func _refresh_appearance_ui() -> void:
	if _preview_char != null and _custom_app != null:
		_preview_char.apply_appearance(_custom_app)
	if menu_portrait != null and _custom_app != null:
		menu_portrait.apply_appearance(_custom_app)
		menu_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 0.55)
	var label_maps: Dictionary = {
		"skin_color_idx": CharacterAppearance.SKIN_LABELS,
		"hair_idx": CharacterAppearance.HAIR_STYLE_LABELS,
		"hair_color_idx": CharacterAppearance.HAIR_COLOR_LABELS,
		"beard_idx": CharacterAppearance.BEARD_LABELS,
		"eye_color_idx": CharacterAppearance.EYE_COLOR_LABELS,
		"accessory_idx": CharacterAppearance.ACCESSORY_LABELS
	}
	for k in _app_val_labels.keys():
		var lbl: Label = _app_val_labels[k] as Label
		var arr: PackedStringArray = label_maps.get(str(k), PackedStringArray())
		var idx: int = int(_custom_app.get(str(k)))
		lbl.text = arr[clampi(idx, 0, arr.size() - 1)] if not arr.is_empty() else str(idx + 1)

func _select_pos(pos: FootballerStats.Position) -> void:
	SoundFX.play_click()
	_selected_pos = pos
	pos_cam_btn.modulate = Color(1.0, 0.92, 0.35, 1.0) if pos == FootballerStats.Position.CAM else Color(0.72, 0.78, 0.86, 1.0)
	pos_st_btn.modulate = Color(1.0, 0.92, 0.35, 1.0) if pos == FootballerStats.Position.ST else Color(0.72, 0.78, 0.86, 1.0)
	pos_wing_btn.modulate = Color(1.0, 0.92, 0.35, 1.0) if pos == FootballerStats.Position.WING else Color(0.72, 0.78, 0.86, 1.0)

	match pos:
		FootballerStats.Position.ST:
			_base_stats = { "speed": 76, "dribbling": 72, "passing": 68, "shooting": 82, "curve": 74, "physical": 64 }
		FootballerStats.Position.WING:
			_base_stats = { "speed": 84, "dribbling": 82, "passing": 72, "shooting": 74, "curve": 78, "physical": 60 }
		_:
			_base_stats = { "speed": 74, "dribbling": 78, "passing": 80, "shooting": 76, "curve": 80, "physical": 62 }

	_refresh_stat_ui()

func _adjust_stat(key: String, delta: int) -> void:
	var cur_b: int = int(_bonus_stats.get(key, 0))
	if delta > 0 and _points_left <= 0:
		return
	if delta < 0 and cur_b <= 0:
		return
	if int(_base_stats.get(key, 70)) + cur_b + delta > 95:
		return
	SoundFX.play_click()
	_bonus_stats[key] = cur_b + delta
	_points_left -= delta
	_refresh_stat_ui()

func _refresh_stat_ui() -> void:
	if _points_left > 0:
		points_label.text = "RPG Puan Dagilimi (Kalan: %d — Hepsini Dagit!)" % _points_left
		points_label.modulate = Color(1.0, 0.84, 0.34, 1.0)
		start_new_btn.disabled = true
		start_new_btn.text = "ONCE %d PUANI DAGIT" % _points_left
	else:
		points_label.text = "RPG Puan Dagilimi (Tamamlandi!)"
		points_label.modulate = Color(0.45, 1.0, 0.58, 1.0)
		start_new_btn.disabled = false
		start_new_btn.text = "KARIYERE BASLA!"
	for sm in STAT_META:
		var k: String = str(sm["key"])
		var base_v: int = int(_base_stats.get(k, 70))
		var b_v: int = int(_bonus_stats.get(k, 0))
		var lbl: Label = _stat_val_labels[k] as Label
		lbl.text = "%d%s" % [base_v + b_v, ("(+%d)" % b_v) if b_v > 0 else ""]

func _on_randomize_all() -> void:
	SoundFX.play_click()
	NameGenerator.reset_used_names()
	name_input.text = NameGenerator.generate_male_name("TR", false)
	_custom_app = CharacterAppearance.create_random(Color(0.14, 0.84, 0.98, 1.0), Color(0.95, 0.97, 1.0, 1.0))
	_refresh_appearance_ui()

func _refresh_save_button() -> void:
	if SaveManager.has_save():
		var meta: Dictionary = SaveManager.get_save_metadata()
		if not meta.is_empty():
			var txt: String = "DEVAM ET: %s (%s S%d)" % [
				str(meta.get("player_name", "Oyuncu")),
				str(meta.get("current_club_name", "Kulup")),
				int(meta.get("season", 1))
			]
			continue_btn.visible = true
			continue_btn.text = txt
			if _splash_continue_btn != null:
				_splash_continue_btn.visible = true
				_splash_continue_btn.text = txt
			return
	continue_btn.visible = false
	if _splash_continue_btn != null:
		_splash_continue_btn.visible = false

func _on_start_new() -> void:
	if _points_left > 0:
		SoundFX.play_error()
		points_label.modulate = Color(1.0, 0.38, 0.32, 1.0)
		return
	SoundFX.play_whistle()
	var chosen: String = name_input.text.strip_edges()
	GameState.start_new_career(chosen, _selected_pos, _custom_app, _bonus_stats)
	GameState.current_interior_id = &"home"
	SceneTransition.change_scene(PROLOGUE_SCENE_PATH, "circles_centre", 0.28)

func _on_continue() -> void:
	SoundFX.play_click()
	if GameState.load_from_disk():
		SceneTransition.change_scene(TOWN_SCENE_PATH, "circles_centre", 0.28)
