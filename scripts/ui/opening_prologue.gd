extends Control

const INTERIOR_SCENE_PATH: String = "res://scenes/world/building_interior.tscn"
const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const TITLE_FONT: FontFile = preload("res://assets/fonts/Gridwright-5x7.ttf")

const TRANSITION_SHADER_PATH: String = "res://assets/shaders/transition_mask.gdshader"
const TRANSITION_MASKS_DIR: String = "res://assets/sprites/transitions/"

const PITCH_GRASS_PATH: String = "res://assets/sprites/props/pitch_grass_tile.png"
const BENCH_TEX_PATH: String = "res://assets/sprites/props/locker_bench.png"
const CONE_TEX_PATH: String = "res://assets/sprites/match/training_cone.png"
const BALL_TEX_PATH: String = "res://assets/sprites/match/soccer_ball_spin.png"
const CLUBHOUSE_BG_PATH: String = "res://assets/sprites/interiors/clubhouse_bg.png"
const NEG_DESK_PATH: String = "res://assets/sprites/props/negotiation_desk.png"
const CONTRACT_FOLDER_PATH: String = "res://assets/sprites/props/story/contract_folder.png"
const HOME_BG_PATH: String = "res://assets/sprites/interiors/home_bg.png"
const BED_TEX_PATH: String = "res://assets/sprites/props/bed.png"
const PC_DESK_PATH: String = "res://assets/sprites/props/pc_desk.png"
const VANITY_TEX_PATH: String = "res://assets/sprites/sprint3/home/vanity.png"

const MAIL_ENVELOPE_PATH: String = "res://assets/sprites/icons/hud/mail.png"
const PAPER_SHEET_PATH: String = "res://assets/sprites/ui/cozy/paper/panel_inset.png"

const VIGNETTE_PATH: String = "res://assets/sprites/lights/vignette_320x180.png"
const GODRAY_PATH: String = "res://assets/sprites/lights/godrays_soft_256.png"
const LAMP_GLOW_PATH: String = "res://assets/sprites/lights/glow_lamp_128.png"
const MOON_GLOW_PATH: String = "res://assets/sprites/lights/glow_moon_128.png"
const BLINDS_PATH: String = "res://assets/sprites/lights/window_blinds_256.png"

const TYPE_CPS_DEFAULT: float = 34.0
const STAGE_RECT := Rect2(0.0, 20.0, 320.0, 114.0)

var _stage_viewport: SubViewportContainer = null
var _stage_vp: SubViewport = null
var _stage_root: Node2D = null
var _stage_cam: Camera2D = null
var _stage_scenes: Array[Node2D] = []

var _rain_overlay: Control = null
var _vignette_rect: TextureRect = null
var _lightning_rect: ColorRect = null
var _fade_rect: ColorRect = null
var _fade_mat: ShaderMaterial = null
var _mask_cache: Dictionary[String, Texture2D] = {}

var _top_bar: ColorRect = null
var _scene_tag_label: Label = null
var _skip_btn: Button = null

var _narration_panel: Control = null
var _narration_label: Label = null
var _continue_btn: Button = null

# Dokunsal An 1: Kırmızı mühürlü zarf katmanı
var _envelope_overlay: Control = null
var _envelope_dim: ColorRect = null
var _envelope_holder: Control = null
var _envelope_glow: TextureRect = null
var _envelope_icon: TextureRect = null
var _envelope_title_lbl: Label = null
var _envelope_prompt_lbl: Label = null

# Dokunsal An 2: Kulüp armalı Madde 14'lü sözleşme belgesi + imza & damga
var _contract_overlay: Control = null
var _contract_dim: ColorRect = null
var _contract_sheet: NinePatchRect = null
var _contract_sheet_base_pos: Vector2 = Vector2.ZERO
var _contract_clause_labels: Array[Label] = []
var _contract_sig_row: HBoxContainer = null
var _contract_sig_value_lbl: Label = null
var _contract_sign_prompt_lbl: Label = null
var _contract_stamp: PanelContainer = null

# Perde 1 Bölüm Kartı
var _act_card_overlay: Control = null
var _act_rule_line: ColorRect = null
var _act_kicker_label: Label = null
var _act_title_label: Label = null
var _act_sub_label: Label = null

# Sahne 1 aktör ve efekt referansları
var _train_player: ProceduralCharacter = null
var _train_coach: ProceduralCharacter = null
var _train_ball: Sprite2D = null
var _rain_ripples: Array[Dictionary] = []

# Sahne 2 aktör ve efekt referansları
var _sign_chair: ProceduralCharacter = null
var _sign_player: ProceduralCharacter = null
var _sign_folder: Sprite2D = null
var _sign_lamp: Sprite2D = null

# Sahne 3 aktör ve efekt referansları
var _studio_player: ProceduralCharacter = null
var _studio_sunbeams: Array[Sprite2D] = []
var _studio_dust: Sprite2D = null
var _dust_frames: Array[Texture2D] = []

var _beats: Array[Dictionary] = []
var _beat_idx: int = -1
var _active_scene_idx: int = -1
var _beat_t: float = 0.0
var _anim_t: float = 0.0
var _step_sfx_cd: float = 0.0
var _lightning_fired: bool = false
var _breath_emote_fired: bool = false
var _sign_emote_fired: bool = false

# Dokunsal sözleşme akış durumları
var _envelope_ready: bool = false
var _envelope_breaking: bool = false
var _contract_clauses_done: bool = false
var _contract_signing: bool = false
var _contract_signed: bool = false

var _typing: bool = false
var _type_full: String = ""
var _type_chars: float = 0.0
var _type_last_blip: int = -4
var _auto_advance_enabled: bool = true
var _auto_advance_wait: float = -1.0
var _transitioning: bool = false
var _finishing: bool = false

var _cut_tween: Tween = null
var _cam_tween: Tween = null
var _actor_tween: Tween = null
var _card_tween: Tween = null
var _doc_tween: Tween = null
var _rain_drops: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	Engine.time_scale = 1.0
	SoundFX.stop_ambience()
	MusicManager.play_track(&"title", 0.8)

	_build_beats()
	_build_rain_particles()
	_build_ui()
	_build_dioramas()
	_enter_beat(0, true)

func _exit_tree() -> void:
	SoundFX.stop_ambience()

func _build_beats() -> void:
	var club: String = GameState.current_club_name if not GameState.current_club_name.is_empty() else "Kasaba Spor"
	var chair_npc: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
	var chair_name: String = chair_npc.full_name.split(" (")[0] if chair_npc != null else "Baskan"
	var wage: int = GameState.weekly_wage
	var living: int = GameState.weekly_living_cost

	_beats = [
		{
			"scene": 0,
			"mode": "film",
			"mask": "dither_fade",
			"tag": "ALTYAPI  ·  IKI SEZON BOYUNCA",
			"text": "Iki sezon altyapi. Yirtik krampon, soguk dus, bitmeyen yedek kulubesi.",
			"ambience": &"rain",
			"hold": 3.2
		},
		{
			"scene": 0,
			"mode": "film",
			"mask": "dither_fade",
			"tag": "ALTYAPI  ·  IKI SEZON BOYUNCA",
			"text": "Herkes 'seneye' dedi. Yine de her sabah altida o camura ciktin.",
			"ambience": &"rain",
			"hold": 3.4
		},
		{
			"scene": 1,
			"mode": "film",
			"mask": "doors_horizontal",
			"tag": "DUN AKSAM  ·  KULUP BINASI",
			"text": "Dun aksam %s ile ilk profesyonel imzani atmak icin odaya cagrildin." % club,
			"ambience": &"",
			"hold": 3.1
		},
		{
			"scene": 1,
			"mode": "envelope",
			"mask": "doors_horizontal",
			"tag": "DUN AKSAM  ·  SOZLESME ZARFI",
			"text": "Baskan %s elini sikti, cok sicak gulumsedi ve muhurlu zarfi onune itti." % chair_name,
			"ambience": &"",
			"hold": -1.0
		},
		{
			"scene": 1,
			"mode": "contract",
			"mask": "doors_horizontal",
			"tag": "DUN AKSAM  ·  ILK SOZLESME",
			"text": "Haftalik %d TL maas — ve yedek kulubesi. Maddeleri oku, imzani at." % wage,
			"ambience": &"",
			"hold": -1.0
		},
		{
			"scene": 2,
			"mode": "film",
			"mask": "eyelids",
			"tag": "BUGUN  ·  08:00  ·  1+0 STUDYO",
			"text": "Yeni esofman. Haftalik %d TL kira ve faturalar. Damlatan bir kombi." % living,
			"ambience": &"",
			"hold": 3.5
		},
		{
			"scene": 2,
			"mode": "card",
			"mask": "eyelids",
			"tag": "",
			"text": "",
			"ambience": &"",
			"hold": 4.2
		}
	]

func _build_rain_particles() -> void:
	_rain_drops.clear()
	_rain_ripples.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 47209
	for i in range(56):
		_rain_drops.append({
			"x": rng.randf_range(0.0, 320.0),
			"y": rng.randf_range(STAGE_RECT.position.y, STAGE_RECT.end.y),
			"spd": rng.randf_range(115.0, 170.0),
			"len": rng.randf_range(6.0, 11.0),
			"alpha": rng.randf_range(0.22, 0.48)
		})
	for j in range(14):
		_rain_ripples.append({
			"x": rng.randf_range(12.0, 308.0),
			"y": rng.randf_range(STAGE_RECT.position.y + 34.0, STAGE_RECT.end.y - 6.0),
			"t": rng.randf_range(0.0, 1.0),
			"spd": rng.randf_range(1.1, 1.9)
		})

func _make_empty_flat_style(bg: Color = Color(0.0, 0.0, 0.0, 0.0), border: Color = Color(0.0, 0.0, 0.0, 0.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1 if border.a > 0.01 else 0)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	return sb

func _style_subtle_cinema_button(btn: Button, normal_col: Color, hover_col: Color) -> void:
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	if ui_font != null:
		btn.add_theme_font_override("font", ui_font)
	btn.add_theme_font_size_override("font_size", 5)
	btn.add_theme_stylebox_override("normal", _make_empty_flat_style())
	btn.add_theme_stylebox_override("hover", _make_empty_flat_style(Color(1.0, 1.0, 1.0, 0.04)))
	btn.add_theme_stylebox_override("focus", _make_empty_flat_style())
	btn.add_theme_stylebox_override("pressed", _make_empty_flat_style(Color(1.0, 1.0, 1.0, 0.08)))
	btn.add_theme_color_override("font_color", normal_col)
	btn.add_theme_color_override("font_hover_color", hover_col)
	btn.add_theme_color_override("font_focus_color", hover_col)
	btn.add_theme_color_override("font_pressed_color", hover_col)

func _build_ui() -> void:
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()

	var void_bg := ColorRect.new()
	void_bg.name = "VoidBg"
	void_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	void_bg.color = Color(0.015, 0.02, 0.035, 1.0)
	void_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(void_bg)

	# Sinemaskop 2D sahne penceresi (y: 20..134, tam genişlik 320px!)
	_stage_viewport = SubViewportContainer.new()
	_stage_viewport.name = "StageViewport"
	_stage_viewport.stretch = true
	_stage_viewport.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_viewport.anchor_left = 0.0
	_stage_viewport.anchor_right = 1.0
	_stage_viewport.anchor_top = 0.0
	_stage_viewport.anchor_bottom = 0.0
	_stage_viewport.offset_left = 0.0
	_stage_viewport.offset_right = 0.0
	_stage_viewport.offset_top = STAGE_RECT.position.y
	_stage_viewport.offset_bottom = STAGE_RECT.end.y
	add_child(_stage_viewport)

	_stage_vp = SubViewport.new()
	_stage_vp.size = Vector2i(int(STAGE_RECT.size.x), int(STAGE_RECT.size.y))
	_stage_vp.transparent_bg = false
	_stage_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_stage_viewport.add_child(_stage_vp)

	_stage_root = Node2D.new()
	_stage_root.name = "DioramasRoot"
	_stage_vp.add_child(_stage_root)

	_stage_cam = Camera2D.new()
	_stage_cam.name = "CinemaCamera"
	_stage_cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_stage_cam.enabled = true
	_stage_cam.position = Vector2.ZERO
	_stage_cam.zoom = Vector2(1.36, 1.36)
	_stage_vp.add_child(_stage_cam)

	# Yağmur & zemin sıçrama katmanı (yalnızca Sahne 1'de aktif)
	_rain_overlay = Control.new()
	_rain_overlay.name = "RainOverlay"
	_rain_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rain_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_overlay.draw.connect(_on_rain_draw)
	add_child(_rain_overlay)

	# Sinema merceği vinyeti
	_vignette_rect = TextureRect.new()
	_vignette_rect.name = "CinemaVignette"
	_vignette_rect.anchor_left = 0.0
	_vignette_rect.anchor_right = 1.0
	_vignette_rect.anchor_top = 0.0
	_vignette_rect.anchor_bottom = 0.0
	_vignette_rect.offset_top = STAGE_RECT.position.y
	_vignette_rect.offset_bottom = STAGE_RECT.end.y
	_vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VIGNETTE_PATH):
		_vignette_rect.texture = load(VIGNETTE_PATH) as Texture2D
	_vignette_rect.modulate = Color(1.0, 1.0, 1.0, 0.72)
	add_child(_vignette_rect)

	# Şimşek / mühür parlaması katmanı
	_lightning_rect = ColorRect.new()
	_lightning_rect.name = "CinemaFlash"
	_lightning_rect.anchor_left = 0.0
	_lightning_rect.anchor_right = 1.0
	_lightning_rect.anchor_top = 0.0
	_lightning_rect.anchor_bottom = 0.0
	_lightning_rect.offset_top = STAGE_RECT.position.y
	_lightning_rect.offset_bottom = STAGE_RECT.end.y
	_lightning_rect.color = Color(0.86, 0.94, 1.0, 0.0)
	_lightning_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lightning_rect)

	# Dokunsal An 1 & 2 katmanları (mühürlü zarf + açılan sözleşme sayfası)
	_build_envelope_overlay(ui_font)
	_build_contract_overlay(ui_font)

	# Üst sinema letterbox şeridi (y: 0..20)
	_top_bar = ColorRect.new()
	_top_bar.name = "TopBar"
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_top = 0.0
	_top_bar.offset_bottom = STAGE_RECT.position.y
	_top_bar.color = Color(0.015, 0.02, 0.035, 1.0)
	add_child(_top_bar)

	var top_h := HBoxContainer.new()
	top_h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_h.offset_left = 10.0
	top_h.offset_right = -8.0
	top_h.offset_top = 2.0
	top_h.offset_bottom = -2.0
	top_h.add_theme_constant_override("separation", 6)
	_top_bar.add_child(top_h)

	_scene_tag_label = Label.new()
	_scene_tag_label.name = "SceneTagLabel"
	_scene_tag_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scene_tag_label.clip_text = true
	_scene_tag_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if ui_font != null:
		_scene_tag_label.add_theme_font_override("font", ui_font)
	_scene_tag_label.add_theme_font_size_override("font_size", 5)
	_scene_tag_label.add_theme_color_override("font_color", Color(0.62, 0.70, 0.80, 0.78))
	top_h.add_child(_scene_tag_label)

	_skip_btn = Button.new()
	_skip_btn.name = "SkipBtn"
	_skip_btn.text = "ESC · Gec"
	_skip_btn.focus_mode = Control.FOCUS_ALL
	_style_subtle_cinema_button(_skip_btn, Color(0.56, 0.64, 0.74, 0.74), Color(0.95, 0.90, 0.62, 1.0))
	_skip_btn.pressed.connect(_finish_prologue)
	top_h.add_child(_skip_btn)

	# Alt sinema letterbox + çerçevesiz film altyazısı (y: 134..180)
	var bot_bg := ColorRect.new()
	bot_bg.name = "BotBg"
	bot_bg.anchor_left = 0.0
	bot_bg.anchor_right = 1.0
	bot_bg.anchor_top = 1.0
	bot_bg.anchor_bottom = 1.0
	bot_bg.offset_top = -46.0
	bot_bg.offset_bottom = 0.0
	bot_bg.color = Color(0.015, 0.02, 0.035, 1.0)
	bot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_bg)

	_narration_panel = Control.new()
	_narration_panel.name = "NarrationPanel"
	_narration_panel.anchor_left = 0.0
	_narration_panel.anchor_right = 1.0
	_narration_panel.anchor_top = 1.0
	_narration_panel.anchor_bottom = 1.0
	_narration_panel.offset_left = 14.0
	_narration_panel.offset_right = -14.0
	_narration_panel.offset_top = -44.0
	_narration_panel.offset_bottom = -3.0
	add_child(_narration_panel)

	_narration_label = Label.new()
	_narration_label.name = "NarrationLabel"
	_narration_label.anchor_left = 0.0
	_narration_label.anchor_right = 1.0
	_narration_label.anchor_top = 0.0
	_narration_label.anchor_bottom = 1.0
	_narration_label.offset_left = 4.0
	_narration_label.offset_right = -4.0
	_narration_label.offset_top = 3.0
	_narration_label.offset_bottom = -11.0
	_narration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ui_font != null:
		_narration_label.add_theme_font_override("font", ui_font)
	_narration_label.add_theme_font_size_override("font_size", 6)
	_narration_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99, 0.96))
	_narration_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_narration_label.add_theme_constant_override("shadow_offset_x", 1)
	_narration_label.add_theme_constant_override("shadow_offset_y", 1)
	_narration_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narration_panel.add_child(_narration_label)

	_continue_btn = Button.new()
	_continue_btn.name = "ContinueBtn"
	_continue_btn.text = ">>"
	_continue_btn.focus_mode = Control.FOCUS_ALL
	_continue_btn.anchor_left = 1.0
	_continue_btn.anchor_right = 1.0
	_continue_btn.anchor_top = 1.0
	_continue_btn.anchor_bottom = 1.0
	_continue_btn.offset_left = -36.0
	_continue_btn.offset_right = 0.0
	_continue_btn.offset_top = -12.0
	_continue_btn.offset_bottom = 0.0
	_style_subtle_cinema_button(_continue_btn, Color(0.86, 0.78, 0.44, 0.80), Color(1.0, 0.92, 0.56, 1.0))
	_continue_btn.pressed.connect(_handle_primary_action)
	_narration_panel.add_child(_continue_btn)

	# Perde 1 sinematik başlık kartı
	_act_card_overlay = Control.new()
	_act_card_overlay.name = "ActCardOverlay"
	_act_card_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_act_card_overlay.visible = false
	_act_card_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_act_card_overlay)

	var card_dim := ColorRect.new()
	card_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_dim.offset_top = STAGE_RECT.position.y
	card_dim.offset_bottom = -46.0
	card_dim.color = Color(0.015, 0.025, 0.045, 0.82)
	card_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_card_overlay.add_child(card_dim)

	var card_v := VBoxContainer.new()
	card_v.anchor_left = 0.0
	card_v.anchor_right = 1.0
	card_v.anchor_top = 0.0
	card_v.anchor_bottom = 0.0
	card_v.offset_left = 20.0
	card_v.offset_right = -20.0
	card_v.offset_top = 34.0
	card_v.offset_bottom = 120.0
	card_v.alignment = BoxContainer.ALIGNMENT_CENTER
	card_v.add_theme_constant_override("separation", 4)
	_act_card_overlay.add_child(card_v)

	_act_kicker_label = Label.new()
	_act_kicker_label.text = "PERDE 1  ·  KASABA"
	_act_kicker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ui_font != null:
		_act_kicker_label.add_theme_font_override("font", ui_font)
	_act_kicker_label.add_theme_font_size_override("font_size", 5)
	_act_kicker_label.add_theme_color_override("font_color", Color(0.66, 0.82, 0.96, 0.90))
	card_v.add_child(_act_kicker_label)

	_act_title_label = Label.new()
	_act_title_label.text = "CAMURLU SAHA VE ILK CATLAGIN SESI"
	_act_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_act_title_label.add_theme_font_override("font", TITLE_FONT)
	_act_title_label.add_theme_font_size_override("font_size", 8)
	_act_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44, 1.0))
	_act_title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.98))
	_act_title_label.add_theme_constant_override("outline_size", 2)
	card_v.add_child(_act_title_label)

	var rule_holder := Control.new()
	rule_holder.custom_minimum_size = Vector2(140.0, 2.0)
	rule_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_v.add_child(rule_holder)

	_act_rule_line = ColorRect.new()
	_act_rule_line.position = Vector2(0.0, 0.0)
	_act_rule_line.size = Vector2(140.0, 1.0)
	_act_rule_line.pivot_offset = Vector2(70.0, 0.5)
	_act_rule_line.color = Color(0.96, 0.84, 0.42, 0.82)
	rule_holder.add_child(_act_rule_line)

	_act_sub_label = Label.new()
	_act_sub_label.text = "1. Hafta · Carsamba, 08:00 · %s" % GameState.current_club_name
	_act_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ui_font != null:
		_act_sub_label.add_theme_font_override("font", ui_font)
	_act_sub_label.add_theme_font_size_override("font_size", 5)
	_act_sub_label.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94, 0.88))
	card_v.add_child(_act_sub_label)

	# Sahne geçişleri için maske shader'lı kararma perdesi (dither_fade / doors_horizontal / eyelids)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "StageFade"
	_fade_rect.anchor_left = 0.0
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_top = 0.0
	_fade_rect.anchor_bottom = 0.0
	_fade_rect.offset_top = STAGE_RECT.position.y
	_fade_rect.offset_bottom = STAGE_RECT.end.y
	_fade_rect.color = Color.WHITE
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TRANSITION_SHADER_PATH):
		_fade_mat = ShaderMaterial.new()
		_fade_mat.shader = load(TRANSITION_SHADER_PATH) as Shader
		_fade_mat.set_shader_parameter("fill_color", Color(0.015, 0.02, 0.035, 1.0))
		_fade_mat.set_shader_parameter("smoothness", 0.08)
		_fade_mat.set_shader_parameter("invert", false)
		_fade_mat.set_shader_parameter("progress", 1.0)
		_fade_rect.material = _fade_mat
	else:
		_fade_rect.color = Color(0.015, 0.02, 0.035, 1.0)
	add_child(_fade_rect)

	_continue_btn.grab_focus()

func _build_envelope_overlay(ui_font: Font) -> void:
	_envelope_overlay = Control.new()
	_envelope_overlay.name = "EnvelopeOverlay"
	_envelope_overlay.anchor_left = 0.0
	_envelope_overlay.anchor_right = 1.0
	_envelope_overlay.anchor_top = 0.0
	_envelope_overlay.anchor_bottom = 0.0
	_envelope_overlay.offset_top = STAGE_RECT.position.y
	_envelope_overlay.offset_bottom = STAGE_RECT.end.y
	_envelope_overlay.visible = false
	_envelope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_envelope_overlay)

	_envelope_dim = ColorRect.new()
	_envelope_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_envelope_dim.color = Color(0.02, 0.025, 0.04, 0.56)
	_envelope_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_envelope_overlay.add_child(_envelope_dim)

	_envelope_holder = Control.new()
	_envelope_holder.name = "EnvelopeHolder"
	_envelope_holder.size = Vector2(180.0, 90.0)
	_envelope_holder.position = Vector2(70.0, 12.0)
	_envelope_holder.pivot_offset = Vector2(90.0, 45.0)
	_envelope_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_envelope_overlay.add_child(_envelope_holder)

	_envelope_glow = TextureRect.new()
	_envelope_glow.position = Vector2(46.0, -4.0)
	_envelope_glow.size = Vector2(88.0, 88.0)
	_envelope_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_envelope_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_envelope_glow.material = _make_additive_mat()
	_envelope_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(LAMP_GLOW_PATH):
		_envelope_glow.texture = load(LAMP_GLOW_PATH) as Texture2D
	_envelope_glow.modulate = Color(1.0, 0.80, 0.42, 0.44)
	_envelope_holder.add_child(_envelope_glow)

	_envelope_icon = TextureRect.new()
	_envelope_icon.name = "SealedEnvelopeSprite"
	_envelope_icon.position = Vector2(66.0, 14.0)
	_envelope_icon.size = Vector2(48.0, 48.0)
	_envelope_icon.pivot_offset = Vector2(24.0, 24.0)
	_envelope_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_envelope_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_envelope_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(MAIL_ENVELOPE_PATH):
		_envelope_icon.texture = load(MAIL_ENVELOPE_PATH) as Texture2D
	_envelope_holder.add_child(_envelope_icon)

	_envelope_title_lbl = Label.new()
	_envelope_title_lbl.position = Vector2(0.0, 62.0)
	_envelope_title_lbl.size = Vector2(180.0, 11.0)
	_envelope_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_envelope_title_lbl.text = "%s  ·  SOZLESME ZARFI" % GameState.current_club_name.to_upper()
	if ui_font != null:
		_envelope_title_lbl.add_theme_font_override("font", ui_font)
	_envelope_title_lbl.add_theme_font_size_override("font_size", 5)
	_envelope_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82, 0.96))
	_envelope_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_envelope_title_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_envelope_title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_envelope_holder.add_child(_envelope_title_lbl)

	_envelope_prompt_lbl = Label.new()
	_envelope_prompt_lbl.name = "EnvelopePromptLabel"
	_envelope_prompt_lbl.position = Vector2(0.0, 74.0)
	_envelope_prompt_lbl.size = Vector2(180.0, 12.0)
	_envelope_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_envelope_prompt_lbl.text = "[E / Bosluk / Tik]  Kirmizi Muhru Kir"
	if ui_font != null:
		_envelope_prompt_lbl.add_theme_font_override("font", ui_font)
	_envelope_prompt_lbl.add_theme_font_size_override("font_size", 5)
	_envelope_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	_envelope_prompt_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_envelope_prompt_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_envelope_prompt_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_envelope_holder.add_child(_envelope_prompt_lbl)

func _build_contract_overlay(ui_font: Font) -> void:
	_contract_overlay = Control.new()
	_contract_overlay.name = "ContractOverlay"
	_contract_overlay.anchor_left = 0.0
	_contract_overlay.anchor_right = 1.0
	_contract_overlay.anchor_top = 0.0
	_contract_overlay.anchor_bottom = 0.0
	_contract_overlay.offset_top = STAGE_RECT.position.y
	_contract_overlay.offset_bottom = STAGE_RECT.end.y
	_contract_overlay.visible = false
	_contract_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_contract_overlay)

	_contract_dim = ColorRect.new()
	_contract_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_contract_dim.color = Color(0.015, 0.02, 0.035, 0.68)
	_contract_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_overlay.add_child(_contract_dim)

	# Köşesi kıvrık krem piksel-art sözleşme sayfası (panel_inset.png 48x48)
	_contract_sheet = NinePatchRect.new()
	_contract_sheet.name = "ContractSheet"
	_contract_sheet.size = Vector2(236.0, 106.0)
	_contract_sheet_base_pos = Vector2(42.0, 4.0)
	_contract_sheet.position = _contract_sheet_base_pos
	_contract_sheet.pivot_offset = Vector2(118.0, 53.0)
	_contract_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_contract_sheet.patch_margin_left = 10
	_contract_sheet.patch_margin_top = 10
	_contract_sheet.patch_margin_right = 12
	_contract_sheet.patch_margin_bottom = 12
	if ResourceLoader.exists(PAPER_SHEET_PATH):
		_contract_sheet.texture = load(PAPER_SHEET_PATH) as Texture2D
	_contract_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_overlay.add_child(_contract_sheet)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contract_sheet.add_child(pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(vb)

	# Üst başlık: kulübün gerçek piksel arması + kulüp adı
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 5)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hdr)

	var crest_info: Dictionary = GameState.get_club_crest_info(GameState.current_club_name)
	var crest_path: String = str(crest_info.get("path", ""))
	var crest_col: Color = crest_info.get("color", Color(0.20, 0.45, 0.85, 1.0)) as Color
	var crest_rect := TextureRect.new()
	crest_rect.name = "ClubCrest"
	crest_rect.custom_minimum_size = Vector2(16.0, 16.0)
	crest_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crest_rect.modulate = crest_col
	if not crest_path.is_empty() and ResourceLoader.exists(crest_path):
		crest_rect.texture = load(crest_path) as Texture2D
	hdr.add_child(crest_rect)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 0)
	hdr.add_child(title_v)

	var club_lbl := Label.new()
	club_lbl.text = GameState.current_club_name.to_upper()
	club_lbl.clip_text = true
	club_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	club_lbl.add_theme_font_override("font", TITLE_FONT)
	club_lbl.add_theme_font_size_override("font_size", 6)
	club_lbl.add_theme_color_override("font_color", Color(0.11, 0.14, 0.22, 1.0))
	title_v.add_child(club_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "PROFESYONEL FUTBOLCU SOZLESMESI"
	if ui_font != null:
		sub_lbl.add_theme_font_override("font", ui_font)
	sub_lbl.add_theme_font_size_override("font_size", 4)
	sub_lbl.add_theme_color_override("font_color", Color(0.36, 0.34, 0.30, 0.92))
	title_v.add_child(sub_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = Color(0.26, 0.22, 0.18, 0.45)
	vb.add_child(sep)

	# 4 Sözleşme Maddesi (satır satır belirir)
	var pos_code: String = GameState.player_stats.get_position_code() if GameState.player_stats != null else "CAM"
	var clauses: Array[Dictionary] = [
		{
			"text": "Oyuncu: %s (%d)  ·  Mevki: %s" % [GameState.player_name, GameState.player_age, pos_code],
			"color": Color(0.14, 0.15, 0.20, 1.0)
		},
		{
			"text": "Sure: 1 Sezon  ·  Kadro Rolu: Yedek",
			"color": Color(0.14, 0.15, 0.20, 1.0)
		},
		{
			"text": "Haftalik Maas: %d TL  ·  Gol Primi: %d TL" % [GameState.weekly_wage, GameState.goal_bonus],
			"color": Color(0.12, 0.26, 0.18, 1.0)
		},
		{
			"text": "*Md.14: Performans dususunde kulup tek tarafli fesih hakkini sakli tutar.",
			"color": Color(0.56, 0.14, 0.16, 0.95)
		}
	]
	_contract_clause_labels.clear()
	for ci in range(clauses.size()):
		var cl := Label.new()
		cl.name = "Clause_%d" % ci
		cl.text = str(clauses[ci]["text"])
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if ui_font != null:
			cl.add_theme_font_override("font", ui_font)
		cl.add_theme_font_size_override("font_size", 5)
		cl.add_theme_color_override("font_color", clauses[ci]["color"] as Color)
		cl.modulate.a = 0.0
		vb.add_child(cl)
		_contract_clause_labels.append(cl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	var sig_sep := ColorRect.new()
	sig_sep.custom_minimum_size = Vector2(0.0, 1.0)
	sig_sep.color = Color(0.26, 0.22, 0.18, 0.30)
	vb.add_child(sig_sep)

	# Alt imza satırı
	_contract_sig_row = HBoxContainer.new()
	_contract_sig_row.add_theme_constant_override("separation", 4)
	_contract_sig_row.modulate.a = 0.0
	vb.add_child(_contract_sig_row)

	var sig_prefix := Label.new()
	sig_prefix.text = "IMZA:"
	if ui_font != null:
		sig_prefix.add_theme_font_override("font", ui_font)
	sig_prefix.add_theme_font_size_override("font_size", 5)
	sig_prefix.add_theme_color_override("font_color", Color(0.24, 0.22, 0.20, 0.92))
	_contract_sig_row.add_child(sig_prefix)

	_contract_sig_value_lbl = Label.new()
	_contract_sig_value_lbl.name = "SignatureValueLabel"
	_contract_sig_value_lbl.text = GameState.player_name
	_contract_sig_value_lbl.visible_characters = 0
	_contract_sig_value_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ui_font != null:
		_contract_sig_value_lbl.add_theme_font_override("font", ui_font)
	_contract_sig_value_lbl.add_theme_font_size_override("font_size", 6)
	_contract_sig_value_lbl.add_theme_color_override("font_color", Color(0.08, 0.18, 0.44, 1.0))
	_contract_sig_row.add_child(_contract_sig_value_lbl)

	_contract_sign_prompt_lbl = Label.new()
	_contract_sign_prompt_lbl.name = "SignPromptLabel"
	_contract_sign_prompt_lbl.text = "[E / Tik] Imzala"
	if ui_font != null:
		_contract_sign_prompt_lbl.add_theme_font_override("font", ui_font)
	_contract_sign_prompt_lbl.add_theme_font_size_override("font_size", 5)
	_contract_sign_prompt_lbl.add_theme_color_override("font_color", Color(0.68, 0.16, 0.18, 1.0))
	_contract_sig_row.add_child(_contract_sign_prompt_lbl)

	# Kırmızı-altın açılı IMZALANDI damgası (imza anında kağıda iner!)
	_contract_stamp = PanelContainer.new()
	_contract_stamp.name = "SignedStamp"
	_contract_stamp.visible = false
	_contract_stamp.position = Vector2(146.0, 68.0)
	_contract_stamp.size = Vector2(74.0, 18.0)
	_contract_stamp.pivot_offset = Vector2(37.0, 9.0)
	_contract_stamp.rotation = deg_to_rad(-7.0)
	var st_sb := StyleBoxFlat.new()
	st_sb.bg_color = Color(0.68, 0.12, 0.14, 0.12)
	st_sb.border_color = Color(0.68, 0.12, 0.14, 0.94)
	st_sb.set_border_width_all(1)
	st_sb.set_corner_radius_all(0)
	st_sb.content_margin_left = 4.0
	st_sb.content_margin_right = 4.0
	st_sb.content_margin_top = 1.0
	st_sb.content_margin_bottom = 1.0
	_contract_stamp.add_theme_stylebox_override("panel", st_sb)
	_contract_sheet.add_child(_contract_stamp)

	var st_lbl := Label.new()
	st_lbl.text = "IMZALANDI"
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_override("font", TITLE_FONT)
	st_lbl.add_theme_font_size_override("font_size", 6)
	st_lbl.add_theme_color_override("font_color", Color(0.68, 0.12, 0.14, 0.96))
	_contract_stamp.add_child(st_lbl)

func _make_additive_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

func _get_transition_mask(mask_name: String) -> Texture2D:
	if _mask_cache.has(mask_name):
		return _mask_cache[mask_name]
	var p: String = TRANSITION_MASKS_DIR + mask_name + ".png"
	if ResourceLoader.exists(p):
		var tex: Texture2D = load(p) as Texture2D
		if tex != null:
			_mask_cache[mask_name] = tex
			return tex
	return null

func _set_fade_progress(val: float) -> void:
	if _fade_mat != null:
		_fade_mat.set_shader_parameter("progress", clampf(val, 0.0, 1.0))
	elif _fade_rect != null:
		_fade_rect.color.a = clampf(val, 0.0, 1.0)

func _configure_fade_mask(mask_name: String, opening: bool) -> void:
	if _fade_mat == null:
		return
	var tex: Texture2D = _get_transition_mask(mask_name)
	if tex != null:
		_fade_mat.set_shader_parameter("mask_pixel", tex)
	var smooth: float = 0.06 if mask_name == "dither_fade" else 0.10
	_fade_mat.set_shader_parameter("smoothness", smooth)
	if opening:
		var keep_center_open: bool = (mask_name == "doors_horizontal" or mask_name == "eyelids")
		_fade_mat.set_shader_parameter("invert", not keep_center_open)
	else:
		_fade_mat.set_shader_parameter("invert", false)

func _build_dioramas() -> void:
	_stage_scenes.clear()
	_stage_scenes.append(_build_stage_rain_training())
	_stage_scenes.append(_build_stage_club_signing())
	_stage_scenes.append(_build_stage_studio_morning())
	for sc in _stage_scenes:
		sc.visible = false
		_stage_root.add_child(sc)

func _build_stage_rain_training() -> Node2D:
	var root := Node2D.new()
	root.name = "Stage1Rain"
	root.y_sort_enabled = true

	var sky := ColorRect.new()
	sky.position = Vector2(-240.0, -90.0)
	sky.size = Vector2(480.0, 62.0)
	sky.color = Color(0.06, 0.10, 0.16, 1.0)
	sky.z_index = -6
	root.add_child(sky)

	if ResourceLoader.exists(PITCH_GRASS_PATH):
		var grass := TextureRect.new()
		grass.texture = load(PITCH_GRASS_PATH) as Texture2D
		grass.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		grass.stretch_mode = TextureRect.STRETCH_TILE
		grass.position = Vector2(-240.0, -34.0)
		grass.size = Vector2(480.0, 128.0)
		grass.modulate = Color(0.50, 0.62, 0.68, 1.0)
		grass.z_index = -5
		root.add_child(grass)

	for sx in [-200.0, -120.0, -40.0, 40.0, 120.0, 200.0]:
		var stripe := ColorRect.new()
		stripe.position = Vector2(sx, -34.0)
		stripe.size = Vector2(40.0, 128.0)
		stripe.color = Color(1.0, 1.0, 1.0, 0.035)
		stripe.z_index = -4
		root.add_child(stripe)

	var touchline := Line2D.new()
	touchline.points = PackedVector2Array([Vector2(-240.0, -30.0), Vector2(240.0, -30.0)])
	touchline.width = 1.5
	touchline.default_color = Color(0.84, 0.90, 0.94, 0.56)
	touchline.z_index = -3
	root.add_child(touchline)

	for mp in [
		Rect2(-46.0, 14.0, 22.0, 7.0),
		Rect2(-12.0, 6.0, 18.0, 6.0),
		Rect2(24.0, 18.0, 24.0, 7.0)
	]:
		var mud := ColorRect.new()
		mud.position = mp.position
		mud.size = mp.size
		mud.color = Color(0.18, 0.14, 0.09, 0.24)
		mud.z_index = -3
		root.add_child(mud)

	if ResourceLoader.exists(BENCH_TEX_PATH):
		var bench_tex: Texture2D = load(BENCH_TEX_PATH) as Texture2D
		for bx in [-88.0, -44.0]:
			var b := Sprite2D.new()
			b.texture = bench_tex
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.position = Vector2(bx, -36.0)
			b.modulate = Color(0.72, 0.80, 0.90, 1.0)
			root.add_child(b)

	_train_coach = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_train_coach.position = Vector2(-22.0, -32.0)
	_train_coach.modulate = Color(0.76, 0.84, 0.94, 0.94)
	root.add_child(_train_coach)
	var coach_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
	if coach_npc != null and coach_npc.appearance != null:
		_train_coach.apply_appearance(coach_npc.appearance)
	_train_coach.face_direction(Vector2.DOWN)

	if ResourceLoader.exists(CONE_TEX_PATH):
		var cone_tex: Texture2D = load(CONE_TEX_PATH) as Texture2D
		for cp in [Vector2(-46.0, 18.0), Vector2(4.0, 8.0), Vector2(54.0, 18.0)]:
			var c := Sprite2D.new()
			c.texture = cone_tex
			c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			c.position = cp
			c.scale = Vector2(0.56, 0.56)
			root.add_child(c)

	if ResourceLoader.exists(BALL_TEX_PATH):
		_train_ball = Sprite2D.new()
		_train_ball.texture = load(BALL_TEX_PATH) as Texture2D
		_train_ball.hframes = 4
		_train_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_train_ball.scale = Vector2(0.62, 0.62)
		_train_ball.position = Vector2(-58.0, 28.0)
		root.add_child(_train_ball)

	_train_player = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_train_player.position = Vector2(-72.0, 25.0)
	root.add_child(_train_player)
	if GameState.player_appearance != null:
		_train_player.apply_appearance(GameState.player_appearance)
	_train_player.face_direction(Vector2.RIGHT)

	if ResourceLoader.exists(MOON_GLOW_PATH):
		var add_m := _make_additive_mat()
		var fl := Sprite2D.new()
		fl.texture = load(MOON_GLOW_PATH) as Texture2D
		fl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fl.material = add_m
		fl.position = Vector2(68.0, -54.0)
		fl.scale = Vector2(1.8, 1.3)
		fl.modulate = Color(0.55, 0.78, 1.0, 0.16)
		fl.z_index = 8
		root.add_child(fl)

	var cool_tint := ColorRect.new()
	cool_tint.position = Vector2(-240.0, -90.0)
	cool_tint.size = Vector2(480.0, 184.0)
	cool_tint.color = Color(0.06, 0.13, 0.24, 0.28)
	cool_tint.z_index = 9
	root.add_child(cool_tint)
	return root

func _build_stage_club_signing() -> Node2D:
	var root := Node2D.new()
	root.name = "Stage2Sign"
	root.y_sort_enabled = true

	if ResourceLoader.exists(CLUBHOUSE_BG_PATH):
		var bg := Sprite2D.new()
		bg.texture = load(CLUBHOUSE_BG_PATH) as Texture2D
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg.region_enabled = true
		bg.region_rect = Rect2(224.0, 8.0, 224.0, 144.0)
		bg.position = Vector2.ZERO
		bg.modulate = Color(0.76, 0.72, 0.68, 1.0)
		bg.z_index = -5
		root.add_child(bg)

	_sign_chair = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_sign_chair.position = Vector2(0.0, -20.0)
	root.add_child(_sign_chair)
	var chair_npc: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
	if chair_npc != null and chair_npc.appearance != null:
		_sign_chair.apply_appearance(chair_npc.appearance)
	_sign_chair.face_direction(Vector2.DOWN)

	if ResourceLoader.exists(NEG_DESK_PATH):
		var desk := Sprite2D.new()
		desk.texture = load(NEG_DESK_PATH) as Texture2D
		desk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		desk.position = Vector2(0.0, -6.0)
		root.add_child(desk)

	if ResourceLoader.exists(CONTRACT_FOLDER_PATH):
		_sign_folder = Sprite2D.new()
		_sign_folder.texture = load(CONTRACT_FOLDER_PATH) as Texture2D
		_sign_folder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sign_folder.scale = Vector2(0.60, 0.60)
		_sign_folder.position = Vector2(0.0, -10.0)
		_sign_folder.z_index = 2
		root.add_child(_sign_folder)

	_sign_player = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_sign_player.position = Vector2(0.0, 34.0)
	root.add_child(_sign_player)
	if GameState.player_appearance != null:
		_sign_player.apply_appearance(GameState.player_appearance)
	_sign_player.face_direction(Vector2.UP)

	var add_m := _make_additive_mat()
	if ResourceLoader.exists(LAMP_GLOW_PATH):
		_sign_lamp = Sprite2D.new()
		_sign_lamp.texture = load(LAMP_GLOW_PATH) as Texture2D
		_sign_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sign_lamp.material = add_m
		_sign_lamp.position = Vector2(0.0, -8.0)
		_sign_lamp.scale = Vector2(1.15, 0.90)
		_sign_lamp.modulate = Color(1.0, 0.80, 0.46, 0.30)
		_sign_lamp.z_index = 7
		root.add_child(_sign_lamp)

	if ResourceLoader.exists(BLINDS_PATH):
		var blinds := Sprite2D.new()
		blinds.texture = load(BLINDS_PATH) as Texture2D
		blinds.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		blinds.material = add_m
		blinds.position = Vector2(16.0, -6.0)
		blinds.scale = Vector2(0.90, 0.56)
		blinds.modulate = Color(1.0, 0.84, 0.54, 0.10)
		blinds.z_index = 8
		root.add_child(blinds)

	var noir_tint := ColorRect.new()
	noir_tint.position = Vector2(-140.0, -90.0)
	noir_tint.size = Vector2(280.0, 180.0)
	noir_tint.color = Color(0.09, 0.06, 0.03, 0.22)
	noir_tint.z_index = 9
	root.add_child(noir_tint)
	return root

func _build_stage_studio_morning() -> Node2D:
	var root := Node2D.new()
	root.name = "Stage3Studio"
	root.y_sort_enabled = true

	if ResourceLoader.exists(HOME_BG_PATH):
		var bg := Sprite2D.new()
		bg.texture = load(HOME_BG_PATH) as Texture2D
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg.position = Vector2.ZERO
		bg.z_index = -5
		root.add_child(bg)

	if ResourceLoader.exists(BED_TEX_PATH):
		var bed := Sprite2D.new()
		bed.texture = load(BED_TEX_PATH) as Texture2D
		bed.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bed.position = Vector2(-69.0, -22.0)
		root.add_child(bed)

	if ResourceLoader.exists(PC_DESK_PATH):
		var desk := Sprite2D.new()
		desk.texture = load(PC_DESK_PATH) as Texture2D
		desk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		desk.position = Vector2(-23.0, -26.0)
		root.add_child(desk)

	if ResourceLoader.exists(VANITY_TEX_PATH):
		var vanity := Sprite2D.new()
		vanity.texture = load(VANITY_TEX_PATH) as Texture2D
		vanity.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vanity.position = Vector2(73.0, -35.0)
		root.add_child(vanity)

	_studio_player = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_studio_player.position = Vector2(-46.0, 4.0)
	root.add_child(_studio_player)
	if GameState.player_appearance != null:
		_studio_player.apply_appearance(GameState.player_appearance)
	_studio_player.face_direction(Vector2.RIGHT)

	_studio_sunbeams.clear()
	if ResourceLoader.exists(GODRAY_PATH):
		var beam_tex: Texture2D = load(GODRAY_PATH) as Texture2D
		var add_m := _make_additive_mat()
		for wx in [-54.0, 12.0]:
			var sb := Sprite2D.new()
			sb.texture = beam_tex
			sb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sb.material = add_m
			sb.position = Vector2(wx, -16.0)
			sb.scale = Vector2(0.32, 0.36)
			sb.modulate = Color(1.0, 0.94, 0.74, 0.22)
			sb.z_index = 7
			root.add_child(sb)
			_studio_sunbeams.append(sb)

	_dust_frames.clear()
	for i in range(16):
		var dp: String = "res://assets/sprites/weather/dust_motes/dust_motes_%02d.png" % i
		if ResourceLoader.exists(dp):
			var dt: Texture2D = load(dp) as Texture2D
			if dt != null:
				_dust_frames.append(dt)
	if not _dust_frames.is_empty():
		_studio_dust = Sprite2D.new()
		_studio_dust.texture = _dust_frames[0]
		_studio_dust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_studio_dust.position = Vector2(-12.0, -4.0)
		_studio_dust.modulate = Color(1.0, 0.96, 0.80, 0.55)
		_studio_dust.z_index = 8
		root.add_child(_studio_dust)

	var warm_tint := ColorRect.new()
	warm_tint.position = Vector2(-120.0, -84.0)
	warm_tint.size = Vector2(240.0, 168.0)
	warm_tint.color = Color(1.0, 0.88, 0.62, 0.08)
	warm_tint.z_index = 9
	root.add_child(warm_tint)
	return root

func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()

func _get_active_type_cps() -> float:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("get_typewriter_cps"):
		var v: float = float(sm.call("get_typewriter_cps"))
		return 0.0 if v <= 0.0 else v * 0.86
	return TYPE_CPS_DEFAULT

func _enter_beat(idx: int, animate_cut: bool = true) -> void:
	if idx < 0 or idx >= _beats.size():
		_finish_prologue()
		return

	var beat: Dictionary = _beats[idx]
	var next_scene_idx: int = int(beat.get("scene", 0))
	var mask_name: String = str(beat.get("mask", "dither_fade"))
	var scene_changed: bool = (next_scene_idx != _active_scene_idx)

	if animate_cut and scene_changed and _active_scene_idx != -1:
		_transitioning = true
		_auto_advance_wait = -1.0
		_kill_tween(_cut_tween)
		_configure_fade_mask(mask_name, false)
		_fade_rect.visible = true
		_set_fade_progress(0.0)
		_cut_tween = create_tween()
		_cut_tween.tween_method(_set_fade_progress, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_cut_tween.tween_interval(0.14)
		_cut_tween.tween_callback(_apply_beat_now.bind(idx, true))
		return

	_apply_beat_now(idx, animate_cut or _active_scene_idx == -1)

func _apply_beat_now(idx: int, fade_in_scene: bool) -> void:
	if not is_inside_tree():
		return
	_transitioning = false
	_beat_idx = idx
	_beat_t = 0.0
	_auto_advance_wait = -1.0

	var beat: Dictionary = _beats[idx]
	var sc_idx: int = int(beat.get("scene", 0))
	var mode: String = str(beat.get("mode", "film"))
	var mask_name: String = str(beat.get("mask", "dither_fade"))
	var scene_changed: bool = (sc_idx != _active_scene_idx)

	_scene_tag_label.text = str(beat.get("tag", ""))

	# Önceki dokunsal katmanları temizle
	_envelope_overlay.visible = (mode == "envelope")
	_contract_overlay.visible = (mode == "contract")
	_act_card_overlay.visible = (mode == "card")
	_envelope_ready = false
	_envelope_breaking = false
	_contract_clauses_done = false
	_contract_signing = false
	_contract_signed = false

	if scene_changed:
		_active_scene_idx = sc_idx
		for i in range(_stage_scenes.size()):
			_stage_scenes[i].visible = (i == sc_idx)
		_rain_overlay.visible = (sc_idx == 0)

		var amb: StringName = beat.get("ambience", &"") as StringName
		if amb == &"rain":
			SoundFX.set_ambience(&"rain", -15.0)
		else:
			SoundFX.stop_ambience()
		if sc_idx == 1:
			SoundFX.play_door()

		if fade_in_scene and _fade_rect != null:
			_kill_tween(_cut_tween)
			_configure_fade_mask(mask_name, true)
			_fade_rect.visible = true
			_set_fade_progress(1.0)
			_cut_tween = create_tween()
			_cut_tween.tween_method(_set_fade_progress, 1.0, 0.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_cut_tween.tween_callback(func() -> void:
				if is_instance_valid(_fade_rect):
					_fade_rect.visible = false
			)
		elif _fade_rect != null:
			_set_fade_progress(0.0)
			_fade_rect.visible = false

	_stage_choreograph_beat(idx)

	if mode == "card":
		_typing = false
		_type_full = ""
		_narration_label.text = ""
		_narration_label.visible_characters = -1
		_continue_btn.text = "1+0 Odaya Gir >>"
		_continue_btn.offset_left = -86.0
		_continue_btn.modulate.a = 0.92
		_play_act_card_reveal(fade_in_scene)
		SoundFX.play_whistle()
		if _auto_advance_enabled:
			_auto_advance_wait = float(beat.get("hold", 4.2))
		return

	if mode == "envelope":
		_continue_btn.text = "Muhru Kir >>"
		_continue_btn.offset_left = -64.0
		_continue_btn.modulate.a = 0.0
		_reveal_sealed_envelope(fade_in_scene)
	elif mode == "contract":
		_continue_btn.text = "Imzala >>"
		_continue_btn.offset_left = -52.0
		_continue_btn.modulate.a = 0.0
		_reveal_contract_document(fade_in_scene)
	else:
		_continue_btn.text = ">>"
		_continue_btn.offset_left = -28.0
		_continue_btn.modulate.a = 0.0

	_type_full = str(beat.get("text", ""))
	_narration_label.text = _type_full
	_narration_label.modulate.a = 0.0
	var sub_tw := create_tween()
	sub_tw.tween_property(_narration_label, "modulate:a", 1.0, 0.24)

	var cps: float = _get_active_type_cps()
	if cps <= 0.0:
		_finish_typewriter()
	else:
		_typing = true
		_type_chars = 0.0
		_type_last_blip = -4
		_narration_label.visible_characters = 0

func _reveal_sealed_envelope(animated: bool) -> void:
	_kill_tween(_doc_tween)
	_envelope_overlay.visible = true
	_envelope_holder.position = Vector2(70.0, 12.0)
	_envelope_holder.modulate.a = 1.0
	if not animated:
		_envelope_dim.modulate.a = 1.0
		_envelope_holder.scale = Vector2.ONE
		_envelope_prompt_lbl.modulate.a = 1.0
		_envelope_ready = true
		return

	_envelope_dim.modulate.a = 0.0
	_envelope_holder.scale = Vector2(0.32, 0.32)
	_envelope_holder.position = Vector2(70.0, 32.0)
	_envelope_prompt_lbl.modulate.a = 0.0
	SoundFX.play_card()

	_doc_tween = create_tween()
	_doc_tween.set_parallel(true)
	_doc_tween.tween_property(_envelope_dim, "modulate:a", 1.0, 0.32)
	_doc_tween.tween_property(_envelope_holder, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_doc_tween.tween_property(_envelope_holder, "position", Vector2(70.0, 12.0), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_doc_tween.chain().tween_property(_envelope_prompt_lbl, "modulate:a", 1.0, 0.24)
	_doc_tween.tween_callback(func() -> void:
		_envelope_ready = true
	)

func _break_wax_seal() -> void:
	if _envelope_breaking:
		return
	_envelope_breaking = true
	_envelope_ready = false
	SoundFX.play_card()
	if _lightning_rect != null:
		_lightning_rect.color = Color(1.0, 0.86, 0.56, 0.24)
		var ftw := create_tween()
		ftw.tween_property(_lightning_rect, "color:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_kill_tween(_doc_tween)
	_doc_tween = create_tween().set_parallel(true)
	_doc_tween.tween_property(_envelope_holder, "scale", Vector2(1.22, 1.22), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_doc_tween.tween_property(_envelope_holder, "modulate:a", 0.0, 0.24)
	_doc_tween.chain().tween_callback(func() -> void:
		_enter_beat(_beat_idx + 1, false)
	)

func _reveal_contract_document(animated: bool) -> void:
	_kill_tween(_doc_tween)
	_contract_overlay.visible = true
	_contract_sheet.position = _contract_sheet_base_pos
	_contract_stamp.visible = false
	_contract_stamp.scale = Vector2.ONE
	_contract_sig_value_lbl.visible_characters = 0
	_contract_sign_prompt_lbl.visible = true

	if not animated:
		_contract_dim.modulate.a = 1.0
		_contract_sheet.scale = Vector2.ONE
		for cl in _contract_clause_labels:
			cl.modulate.a = 1.0
		_contract_sig_row.modulate.a = 1.0
		_contract_clauses_done = true
		return

	_contract_dim.modulate.a = 0.0
	_contract_sheet.scale = Vector2(0.82, 0.68)
	for cl in _contract_clause_labels:
		cl.modulate.a = 0.0
	_contract_sig_row.modulate.a = 0.0

	_doc_tween = create_tween()
	_doc_tween.set_parallel(true)
	_doc_tween.tween_property(_contract_dim, "modulate:a", 1.0, 0.22)
	_doc_tween.tween_property(_contract_sheet, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for cl in _contract_clause_labels:
		_doc_tween.chain().tween_interval(0.24)
		_doc_tween.tween_callback(func() -> void:
			SoundFX.play_type_blip()
		)
		_doc_tween.tween_property(cl, "modulate:a", 1.0, 0.20)
	_doc_tween.chain().tween_interval(0.18)
	_doc_tween.tween_property(_contract_sig_row, "modulate:a", 1.0, 0.22)
	_doc_tween.tween_callback(func() -> void:
		_contract_clauses_done = true
	)

func _fast_forward_contract_clauses() -> void:
	_kill_tween(_doc_tween)
	_contract_dim.modulate.a = 1.0
	_contract_sheet.scale = Vector2.ONE
	for cl in _contract_clause_labels:
		cl.modulate.a = 1.0
	_contract_sig_row.modulate.a = 1.0
	_contract_clauses_done = true

func _sign_contract_sequence() -> void:
	if _contract_signing or _contract_signed:
		return
	_contract_signing = true
	_contract_sign_prompt_lbl.visible = false
	_continue_btn.modulate.a = 0.0
	_kill_tween(_doc_tween)

	var name_len: int = maxi(_contract_sig_value_lbl.text.length(), 1)
	_doc_tween = create_tween()
	_doc_tween.tween_method(func(v: float) -> void:
		var ch_count: int = clampi(int(round(v)), 0, name_len)
		if ch_count != _contract_sig_value_lbl.visible_characters:
			_contract_sig_value_lbl.visible_characters = ch_count
			SoundFX.play_type_blip()
	, 0.0, float(name_len), 0.34)
	_doc_tween.tween_interval(0.14)
	_doc_tween.tween_callback(_slam_contract_stamp)
	_doc_tween.tween_interval(1.15)
	_doc_tween.tween_callback(func() -> void:
		_enter_beat(_beat_idx + 1, true)
	)

func _slam_contract_stamp() -> void:
	if not is_inside_tree():
		return
	_contract_signed = true
	_contract_sig_value_lbl.visible_characters = -1
	_contract_sign_prompt_lbl.visible = false
	_contract_stamp.visible = true
	_contract_stamp.scale = Vector2(2.15, 2.15)
	_contract_stamp.modulate.a = 0.0
	SoundFX.play_confirm()
	_narration_label.text = "Imzani attin."
	_narration_label.visible_characters = -1
	_typing = false

	var stw := create_tween().set_parallel(true)
	stw.tween_property(_contract_stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	stw.tween_property(_contract_stamp, "modulate:a", 1.0, 0.12)

	# Damga vurulunca belge üzerinde 2.5px tok mikro sarsıntı
	var shk := create_tween()
	shk.tween_property(_contract_sheet, "position", _contract_sheet_base_pos + Vector2(-2.5, 1.5), 0.04)
	shk.tween_property(_contract_sheet, "position", _contract_sheet_base_pos + Vector2(2.0, -1.5), 0.04)
	shk.tween_property(_contract_sheet, "position", _contract_sheet_base_pos + Vector2(-1.0, 1.0), 0.04)
	shk.tween_property(_contract_sheet, "position", _contract_sheet_base_pos, 0.05)

	if _lightning_rect != null:
		_lightning_rect.color = Color(1.0, 0.90, 0.56, 0.18)
		var ftw := create_tween()
		ftw.tween_property(_lightning_rect, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _stage_choreograph_beat(idx: int) -> void:
	_kill_tween(_cam_tween)
	_kill_tween(_actor_tween)

	match idx:
		0:
			_lightning_fired = false
			_breath_emote_fired = false
			_step_sfx_cd = 0.22
			if _train_player != null:
				_train_player.set_breath_exertion(0.4)
				_train_player.position = Vector2(-64.0, 25.0)
				_train_player.face_direction(Vector2.RIGHT)
			if _stage_cam != null:
				_stage_cam.position = Vector2(-24.0, -4.0)
				_stage_cam.zoom = Vector2(1.36, 1.36)
				_cam_tween = create_tween().set_parallel(true)
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.42, 1.42), 4.6).set_trans(Tween.TRANS_SINE)

		1:
			_breath_emote_fired = false
			if _train_player != null:
				_train_player.set_breath_exertion(1.0)
				_train_player.face_direction(Vector2.DOWN)
				_train_player.set_pose(&"idle")
			if _stage_cam != null:
				var target_x: float = clampf(_train_player.position.x if _train_player != null else 0.0, -34.0, 34.0)
				_cam_tween = create_tween().set_parallel(true)
				_cam_tween.tween_property(_stage_cam, "position", Vector2(target_x, 0.0), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.50, 1.50), 3.6).set_trans(Tween.TRANS_SINE)

		2:
			_sign_emote_fired = false
			if _sign_folder != null:
				_sign_folder.position = Vector2(0.0, -12.0)
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 36.0)
				_sign_player.face_direction(Vector2.UP)
				_actor_tween = create_tween()
				_actor_tween.tween_property(_sign_player, "position", Vector2(0.0, 15.0), 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, 10.0)
				_stage_cam.zoom = Vector2(1.48, 1.48)
				_cam_tween = create_tween().set_parallel(true)
				_cam_tween.tween_property(_stage_cam, "position", Vector2(0.0, -4.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.52, 1.52), 3.2).set_trans(Tween.TRANS_SINE)

		3:
			# Başkan dosyayı öne iter ve (!) gülümserken mühürlü zarf yükselir
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 15.0)
				_sign_player.face_direction(Vector2.UP)
			if _sign_folder != null:
				_actor_tween = create_tween()
				_actor_tween.tween_property(_sign_folder, "position:y", -8.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if not _sign_emote_fired and is_instance_valid(_sign_chair):
				_sign_emote_fired = true
				EmoteBubble.spawn_on(_sign_chair, "!", 1.2)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -4.0)
				_stage_cam.zoom = Vector2(1.52, 1.52)
				_cam_tween = create_tween().set_parallel(true)
				_cam_tween.tween_property(_stage_cam, "position", Vector2(0.0, -8.0), 2.2).set_trans(Tween.TRANS_SINE)
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.58, 1.58), 2.2).set_trans(Tween.TRANS_SINE)

		4:
			# Açılmış sözleşme belgesinin arkasında loş ofis sabit kalır
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 15.0)
				_sign_player.face_direction(Vector2.UP)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -8.0)
				_stage_cam.zoom = Vector2(1.58, 1.58)

		5:
			if _studio_player != null:
				_studio_player.position = Vector2(-46.0, 4.0)
				_studio_player.face_direction(Vector2.RIGHT)
				_actor_tween = create_tween()
				_actor_tween.tween_property(_studio_player, "position", Vector2(-6.0, 10.0), 1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				_actor_tween.tween_callback(func() -> void:
					if is_instance_valid(_studio_player):
						_studio_player.face_direction(Vector2.DOWN)
						_studio_player.set_pose(&"idle")
				)
			if _stage_cam != null:
				_stage_cam.position = Vector2(-12.0, -8.0)
				_stage_cam.zoom = Vector2(1.58, 1.58)
				_cam_tween = create_tween().set_parallel(true)
				_cam_tween.tween_property(_stage_cam, "position", Vector2(0.0, -4.0), 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.64, 1.64), 3.8).set_trans(Tween.TRANS_SINE)

		6:
			if _studio_player != null:
				_studio_player.position = Vector2(-6.0, 10.0)
				_studio_player.face_direction(Vector2.DOWN)
				_studio_player.set_pose(&"idle")
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -4.0)
				_stage_cam.zoom = Vector2(1.62, 1.62)
				_cam_tween = create_tween()
				_cam_tween.tween_property(_stage_cam, "zoom", Vector2(1.68, 1.68), 4.2).set_trans(Tween.TRANS_SINE)

func _trigger_storm_lightning() -> void:
	if _lightning_rect == null:
		return
	_lightning_rect.color = Color(0.84, 0.94, 1.0, 0.42)
	var tw := create_tween()
	tw.tween_property(_lightning_rect, "color:a", 0.06, 0.09)
	tw.tween_property(_lightning_rect, "color:a", 0.28, 0.06)
	tw.tween_property(_lightning_rect, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _play_act_card_reveal(animated: bool) -> void:
	_kill_tween(_card_tween)
	if not animated:
		_act_card_overlay.modulate.a = 1.0
		_act_rule_line.scale.x = 1.0
		return
	_act_card_overlay.modulate.a = 0.0
	_act_rule_line.scale.x = 0.0
	_card_tween = create_tween().set_parallel(true)
	_card_tween.tween_property(_act_card_overlay, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_card_tween.tween_property(_act_rule_line, "scale:x", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _finish_typewriter() -> void:
	_typing = false
	_narration_label.visible_characters = -1
	if _auto_advance_enabled and _beat_idx >= 0 and _beat_idx < _beats.size():
		var hold_s: float = float(_beats[_beat_idx].get("hold", -1.0))
		if hold_s > 0.0:
			_auto_advance_wait = hold_s

func _handle_primary_action() -> void:
	if _finishing or _transitioning:
		return
	if _beat_idx < 0 or _beat_idx >= _beats.size():
		return

	var mode: String = str(_beats[_beat_idx].get("mode", "film"))

	# Dokunsal An 1: Kırmızı mühürlü zarfı kır
	if mode == "envelope":
		if _envelope_breaking:
			return
		if _typing:
			_finish_typewriter()
			if not _envelope_ready:
				return
		if _envelope_ready:
			_break_wax_seal()
		return

	# Dokunsal An 2: Sözleşme maddelerini aç / imzala
	if mode == "contract":
		if _contract_signing or _contract_signed:
			return
		if _typing or not _contract_clauses_done:
			_finish_typewriter()
			_fast_forward_contract_clauses()
			return
		_sign_contract_sequence()
		return

	# Normal sinema & bölüm kartı akışı
	if _typing:
		_finish_typewriter()
		return
	_auto_advance_wait = -1.0
	SoundFX.play_text_advance()
	_enter_beat(_beat_idx + 1, true)

func _finish_prologue() -> void:
	if _finishing:
		return
	_finishing = true
	_auto_advance_wait = -1.0
	_kill_tween(_cut_tween)
	_kill_tween(_cam_tween)
	_kill_tween(_actor_tween)
	_kill_tween(_card_tween)
	_kill_tween(_doc_tween)
	SoundFX.stop_ambience()
	SoundFX.play_confirm()
	GameState.add_flag("intro_prologue_seen")
	GameState.current_zone_id = &"residential"
	GameState.current_interior_id = &"home"
	GameState.pending_town_spawn = &"home"
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "dither_fade", 0.34)

func _unhandled_input(event: InputEvent) -> void:
	if _finishing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish_prologue()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_handle_primary_action()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _skip_btn != null and _skip_btn.get_global_rect().has_point(mb.position):
				return
			get_viewport().set_input_as_handled()
			_handle_primary_action()

func _process(delta: float) -> void:
	_anim_t += delta
	_beat_t += delta

	var mode: String = str(_beats[_beat_idx].get("mode", "film")) if (_beat_idx >= 0 and _beat_idx < _beats.size()) else "film"

	if _typing:
		var cps: float = _get_active_type_cps()
		if cps <= 0.0:
			_finish_typewriter()
		else:
			_type_chars += cps * delta
			var shown: int = mini(int(_type_chars), _type_full.length())
			_narration_label.visible_characters = shown
			if shown - _type_last_blip >= 4:
				_type_last_blip = shown
				SoundFX.play_type_blip()
			if shown >= _type_full.length():
				_finish_typewriter()
	elif mode == "film":
		_continue_btn.modulate.a = 0.45 + 0.45 * (0.5 + 0.5 * sin(_anim_t * 3.8))
	elif mode == "envelope" and _envelope_ready and not _envelope_breaking:
		_continue_btn.modulate.a = 0.55 + 0.40 * (0.5 + 0.5 * sin(_anim_t * 4.2))
	elif mode == "contract" and _contract_clauses_done and not _contract_signing and not _contract_signed:
		_continue_btn.modulate.a = 0.55 + 0.40 * (0.5 + 0.5 * sin(_anim_t * 4.2))

	# Dokunsal zarf ve imza nefesi
	if mode == "envelope" and _envelope_ready and not _envelope_breaking:
		_envelope_icon.position.y = 14.0 + sin(_anim_t * 2.6) * 1.8
		_envelope_glow.modulate.a = 0.38 + 0.14 * sin(_anim_t * 3.0)
		_envelope_prompt_lbl.modulate.a = 0.68 + 0.32 * (0.5 + 0.5 * sin(_anim_t * 4.2))
	elif mode == "contract" and _contract_clauses_done and not _contract_signing and not _contract_signed:
		_contract_sign_prompt_lbl.modulate.a = 0.58 + 0.42 * (0.5 + 0.5 * sin(_anim_t * 4.4))

	# Hibrit oto-akış: yalnızca pasif sahneler (hold > 0) otomatik ilerler; zarf ve imza oyuncuyu bekler
	if _auto_advance_enabled and not _typing and not _transitioning and not _finishing and _auto_advance_wait > 0.0:
		_auto_advance_wait -= delta
		if _auto_advance_wait <= 0.0:
			_enter_beat(_beat_idx + 1, true)

	# Sahne 1: yağmurlu idman koreografisi + kamera takibi + yağmur halkaları
	if _active_scene_idx == 0:
		if _beat_idx == 0 and _train_player != null:
			var prev_x: float = _train_player.position.x
			var phase: float = _beat_t * 1.05 - 0.9
			var px: float = sin(phase) * 64.0
			var vx: float = (px - prev_x) / maxf(delta, 0.001)
			var py: float = 25.0 + sin(phase * 2.0) * 4.0
			_train_player.position = Vector2(px, py)
			var dir := Vector2(1.0 if vx >= 0.0 else -1.0, 0.0)
			_train_player.update_locomotion(Vector2(vx, 0.0), dir, delta)
			if _train_ball != null:
				_train_ball.position = Vector2(px + dir.x * 10.0, py + 4.0)
				_train_ball.frame = int(_anim_t * 10.0) % 4
			if _stage_cam != null:
				_stage_cam.position.x = lerpf(_stage_cam.position.x, clampf(px * 0.45, -36.0, 36.0), minf(delta * 2.4, 1.0))
			_step_sfx_cd -= delta
			if _step_sfx_cd <= 0.0:
				_step_sfx_cd = 0.34
				SoundFX.play_footstep(&"grass", true)
			if not _lightning_fired and _beat_t >= 1.35:
				_lightning_fired = true
				_trigger_storm_lightning()
		elif _beat_idx == 1 and _train_player != null:
			if not _breath_emote_fired and _beat_t >= 0.45:
				_breath_emote_fired = true
				EmoteBubble.spawn_on(_train_player, "...", 1.6)
			if _train_ball != null:
				_train_ball.position = _train_player.position + Vector2(11.0, 5.0)

		for d in _rain_drops:
			d["y"] = float(d["y"]) + float(d["spd"]) * delta
			d["x"] = float(d["x"]) - float(d["spd"]) * 0.24 * delta
			if float(d["y"]) > STAGE_RECT.end.y:
				d["y"] = STAGE_RECT.position.y - 4.0
				d["x"] = fposmod(float(d["x"]) + 68.0, 320.0)
		for rp in _rain_ripples:
			rp["t"] = float(rp["t"]) + float(rp["spd"]) * delta
			if float(rp["t"]) >= 1.0:
				rp["t"] = 0.0
				rp["x"] = fposmod(float(rp["x"]) + 73.0, 296.0) + 12.0
		if _rain_overlay != null:
			_rain_overlay.queue_redraw()

	# Sahne 2: yürüyüş adım animasyonu + sıcak masa ışığı nefesi
	elif _active_scene_idx == 1:
		if _beat_idx == 2 and _sign_player != null and _actor_tween != null and _actor_tween.is_valid():
			_sign_player.update_locomotion(Vector2(0.0, -28.0), Vector2.UP, delta)
		elif _sign_player != null:
			_sign_player.set_pose(&"idle")
		if _sign_lamp != null:
			_sign_lamp.modulate.a = 0.27 + 0.05 * sin(_anim_t * 2.2)

	# Sahne 3: sabah yürüyüşü + güneş huzmesi & toz zerreleri
	elif _active_scene_idx == 2:
		if _beat_idx == 5 and _studio_player != null and _actor_tween != null and _actor_tween.is_valid():
			_studio_player.update_locomotion(Vector2(28.0, 4.0), Vector2.RIGHT, delta)
		for sb in _studio_sunbeams:
			sb.modulate.a = 0.19 + 0.05 * sin(_anim_t * 1.4)
		if _studio_dust != null and not _dust_frames.is_empty():
			_studio_dust.texture = _dust_frames[int(_anim_t * 6.0) % _dust_frames.size()]

func _on_rain_draw() -> void:
	if _active_scene_idx != 0:
		return
	for d in _rain_drops:
		var x0: float = float(d["x"])
		var y0: float = float(d["y"])
		var ln: float = float(d["len"])
		var a: float = float(d["alpha"])
		_rain_overlay.draw_line(
			Vector2(x0, y0),
			Vector2(x0 - ln * 0.24, y0 + ln),
			Color(0.76, 0.88, 1.0, a),
			1.0
		)
	for rp in _rain_ripples:
		var t: float = float(rp["t"])
		var r: float = 1.0 + t * 3.2
		var a: float = (1.0 - t) * 0.34
		var c := Vector2(float(rp["x"]), float(rp["y"]))
		_rain_overlay.draw_arc(c, r, 0.0, TAU, 10, Color(0.78, 0.90, 1.0, a), 1.0)

# Headless/GPU test yardımcıları
func debug_jump_to_beat(idx: int) -> void:
	_auto_advance_enabled = false
	_kill_tween(_cut_tween)
	_kill_tween(_cam_tween)
	_kill_tween(_actor_tween)
	_kill_tween(_card_tween)
	_kill_tween(_doc_tween)
	_apply_beat_now(clampi(idx, 0, _beats.size() - 1), false)
	_kill_tween(_cam_tween)
	_kill_tween(_actor_tween)
	_kill_tween(_card_tween)
	_kill_tween(_doc_tween)
	if _fade_rect != null:
		_set_fade_progress(0.0)
		_fade_rect.visible = false
	if _narration_label != null:
		_narration_label.modulate.a = 1.0
	_finish_typewriter()

	match _beat_idx:
		0:
			if _train_player != null:
				_train_player.position = Vector2(12.0, 25.0)
				_train_player.face_direction(Vector2.RIGHT)
			if _train_ball != null:
				_train_ball.position = Vector2(22.0, 29.0)
			if _stage_cam != null:
				_stage_cam.position = Vector2(4.0, -4.0)
				_stage_cam.zoom = Vector2(1.40, 1.40)
		1:
			if _train_player != null:
				_train_player.position = Vector2(4.0, 25.0)
				_train_player.face_direction(Vector2.DOWN)
			if _stage_cam != null:
				_stage_cam.position = Vector2(4.0, 0.0)
				_stage_cam.zoom = Vector2(1.48, 1.48)
		2:
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 22.0)
				_sign_player.face_direction(Vector2.UP)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, 0.0)
				_stage_cam.zoom = Vector2(1.50, 1.50)
		3:
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 15.0)
				_sign_player.face_direction(Vector2.UP)
			if _sign_folder != null:
				_sign_folder.position = Vector2(0.0, -8.0)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -8.0)
				_stage_cam.zoom = Vector2(1.58, 1.58)
			_reveal_sealed_envelope(false)
		4:
			if _sign_player != null:
				_sign_player.position = Vector2(0.0, 15.0)
				_sign_player.face_direction(Vector2.UP)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -8.0)
				_stage_cam.zoom = Vector2(1.58, 1.58)
			_reveal_contract_document(false)
		5:
			if _studio_player != null:
				_studio_player.position = Vector2(-6.0, 10.0)
				_studio_player.face_direction(Vector2.DOWN)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -4.0)
				_stage_cam.zoom = Vector2(1.62, 1.62)
		6:
			if _studio_player != null:
				_studio_player.position = Vector2(-6.0, 10.0)
				_studio_player.face_direction(Vector2.DOWN)
			if _stage_cam != null:
				_stage_cam.position = Vector2(0.0, -4.0)
				_stage_cam.zoom = Vector2(1.66, 1.66)
			_play_act_card_reveal(false)

func debug_preview_contract_signed() -> void:
	debug_jump_to_beat(4)
	_contract_signed = true
	_contract_sig_value_lbl.visible_characters = -1
	_contract_sign_prompt_lbl.visible = false
	_contract_stamp.visible = true
	_contract_stamp.scale = Vector2.ONE
	_contract_stamp.modulate.a = 1.0
	_narration_label.text = "Imzani attin."
	_narration_label.visible_characters = -1

func debug_preview_mask(mask_name: String, progress_val: float, opening: bool = true) -> void:
	if _fade_rect != null:
		_configure_fade_mask(mask_name, opening)
		_fade_rect.visible = true
		_set_fade_progress(progress_val)
