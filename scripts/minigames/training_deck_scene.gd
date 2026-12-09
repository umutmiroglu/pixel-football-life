class_name TrainingDeckScene
extends Control

const DECK_PATH: String = "res://data/json/training_deck.json"
const CARDS_ART_DIR: String = "res://assets/sprites/cards/"
const CARD_UI_DIR: String = "res://assets/sprites/card_ui/"
const CARD_FRAMES_DIR: String = "res://assets/sprites/card_ui/frames/"
const CARD_FX_DIR: String = "res://assets/sprites/card_ui/fx/"
const GLOW_PLAYABLE_PATH: String = "res://assets/sprites/card_ui/fx/glow_playable.png"
const GLOW_SELECTED_PATH: String = "res://assets/sprites/card_ui/fx/glow_selected.png"
const GLOW_TARGET_PATH: String = "res://assets/sprites/card_ui/fx/glow_target.png"
const PARALLAX_ROOT: String = "res://assets/sprites/parallax/"
const TRAINING_GROUND_PATH: String = "res://scenes/world/training_ground.tscn"

@onready var top_info_label: Label = %DeckTopInfoLabel
@onready var stam_info_label: Label = %DeckStamLabel
@onready var card_panel: PanelContainer = %CardPanel
@onready var left_card_slot: Control = %LeftCardSlot
@onready var deck_card_visual: Control = %LeftDeckCard
@onready var frame_glow_rect: TextureRect = %CardGlowRect
@onready var frame_card_rect: TextureRect = %CardFrameRect
@onready var cat_label: Label = %CardCategoryLabel
@onready var title_label: Label = %CardTitleLabel
@onready var art_rect: TextureRect = %CardArtRect
@onready var desc_label: Label = %CardDescLabel
@onready var _swipe_stamp_lbl: Label = %SwipeStampLabel
@onready var choices_box: VBoxContainer = %CardChoicesBox
@onready var next_btn: Button = %CardNextBtn

var _session_cards: Array[Dictionary] = []
var _current_idx: int = 0
var _session_xp_total: int = 0
var _session_notes: PackedStringArray = PackedStringArray()
var _is_shooting_mode: bool = false
var _session_finished: bool = false
var _awaiting_choice: bool = false
var _is_animating_swipe: bool = false
var _parallax_nodes: Array[Dictionary] = []
var _sky_anim_t: float = 0.0

# Choice of Life / Reigns 4 canlı üst gösterge barı + yalnızca sol kart görselinde eğim/sürükleme durumu
var _meters_bar: PanelContainer = null
var _meter_bars: Dictionary = {}
var _meter_dots: Dictionary = {}
var _base_visual_pos: Vector2 = Vector2.ZERO
var _active_choices: Array[Dictionary] = []
var _choice_buttons: Array[Button] = []
var _focused_choice_idx: int = -1
var _dragging_card: bool = false
var _drag_start_x: float = 0.0
var _drag_dx: float = 0.0
var _card_fx_rect: TextureRect = null
var _card_fx_add_mat: CanvasItemMaterial = null
var _card_fx_frames: Array[Texture2D] = []
var _card_fx_t: float = 0.0
var _card_fx_fps: float = 22.0
var _card_fx_hide_early: bool = false
var _card_fx_hide_all: bool = false
var _card_fx_kind: StringName = &""
var _current_card_is_curse: bool = false
var _current_card_rarity: String = "common"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	MusicManager.play_track(&"arcade", 0.5)
	_build_parallax_backdrop()
	_build_reigns_hud()
	_setup_card_fx_overlay()
	_is_shooting_mode = (GameState.training_deck_mode == &"shooting")
	next_btn.pressed.connect(_on_next_pressed)
	PixelUITheme.apply_primary_button(next_btn, Vector4(6.0, 2.0, 6.0, 2.0))
	_build_session_deck()
	call_deferred("_init_card_layout_and_start")

func _setup_card_fx_overlay() -> void:
	frame_card_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_glow_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_card_fx_add_mat = CanvasItemMaterial.new()
	_card_fx_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_card_fx_rect = TextureRect.new()
	_card_fx_rect.name = "CardFxOverlay"
	_card_fx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_fx_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_fx_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_fx_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_card_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_fx_rect.visible = false
	deck_card_visual.add_child(_card_fx_rect)

func _set_glow_visual(glow_path: String, tint: Color) -> void:
	if frame_glow_rect == null:
		return
	if ResourceLoader.exists(glow_path):
		frame_glow_rect.texture = load(glow_path) as Texture2D
	frame_glow_rect.modulate = tint

func _play_card_fx(kind: StringName, tint: Color = Color.WHITE) -> void:
	if _card_fx_rect == null:
		return
	var prefix: String = ""
	var fps: float = 22.0
	var hide_early: bool = false
	var hide_all: bool = false
	var use_add: bool = false
	match kind:
		&"draw_flip":
			prefix = "card_draw_flip_"
			fps = 24.0
			hide_early = true
		&"exhaust":
			prefix = "card_exhaust_"
			fps = 20.0
			hide_all = true
		_:
			prefix = "card_play_"
			fps = 22.0
			use_add = true
	var frames: Array[Texture2D] = []
	for i in range(1, 7):
		var p: String = "%s%s%02d.png" % [CARD_FX_DIR, prefix, i]
		if ResourceLoader.exists(p):
			var tex: Texture2D = load(p) as Texture2D
			if tex != null:
				frames.append(tex)
	if frames.is_empty():
		_stop_card_fx()
		return
	_card_fx_kind = kind
	_card_fx_frames = frames
	_card_fx_t = 0.0
	_card_fx_fps = fps
	_card_fx_hide_early = hide_early
	_card_fx_hide_all = hide_all
	_card_fx_rect.material = _card_fx_add_mat if use_add else null
	_card_fx_rect.texture = frames[0]
	_card_fx_rect.modulate = tint
	_card_fx_rect.visible = true
	if hide_early or hide_all:
		frame_card_rect.visible = false
		art_rect.visible = false
	else:
		frame_card_rect.visible = true
		art_rect.visible = true

func _stop_card_fx() -> void:
	_card_fx_frames.clear()
	_card_fx_kind = &""
	_card_fx_hide_early = false
	_card_fx_hide_all = false
	if _card_fx_rect != null:
		_card_fx_rect.visible = false
		_card_fx_rect.material = null
	if frame_card_rect != null:
		frame_card_rect.visible = true
	if art_rect != null:
		art_rect.visible = true

func _init_card_layout_and_start() -> void:
	card_panel.rotation = 0.0
	card_panel.offset_left = -148.0
	card_panel.offset_right = 148.0
	card_panel.offset_top = -52.0
	card_panel.offset_bottom = 84.0
	_base_visual_pos = (left_card_slot.size - deck_card_visual.size) * 0.5
	deck_card_visual.position = _base_visual_pos
	deck_card_visual.pivot_offset = deck_card_visual.size * 0.5
	_show_current_card()

func _build_reigns_hud() -> void:
	# 4 Canlı Choice of Life Barı (Enerji, Form, Hoca, Stres) — TopBar'ın hemen altında!
	_meters_bar = PanelContainer.new()
	PixelUITheme.apply_inset_panel(_meters_bar, Vector4(6.0, 2.0, 6.0, 2.0))
	_meters_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_meters_bar.offset_top = 18.0
	_meters_bar.offset_bottom = 34.0
	_meters_bar.offset_left = 10.0
	_meters_bar.offset_right = -10.0
	add_child(_meters_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_meters_bar.add_child(hb)

	var defs: Array[Dictionary] = [
		{ "key": "energy", "label": "ENR", "col": Color(0.36, 0.96, 0.54, 1.0) },
		{ "key": "form", "label": "FRM", "col": Color(1.0, 0.86, 0.34, 1.0) },
		{ "key": "trust", "label": "HOCA", "col": Color(0.45, 0.86, 1.0, 1.0) },
		{ "key": "stress", "label": "STR", "col": Color(1.0, 0.42, 0.36, 1.0) }
	]
	for d in defs:
		var k: String = str(d["key"])
		var col: Color = d["col"] as Color
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		hb.add_child(cell)

		var dot := Label.new()
		dot.text = "•"
		dot.add_theme_font_size_override("font_size", 6)
		dot.add_theme_color_override("font_color", Color(1.0, 0.94, 0.36, 1.0))
		dot.modulate.a = 0.0
		cell.add_child(dot)
		_meter_dots[k] = dot

		var lbl := Label.new()
		lbl.text = str(d["label"])
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", col)
		cell.add_child(lbl)

		var pb := ProgressBar.new()
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.custom_minimum_size = Vector2(24.0, 6.0)
		pb.show_percentage = false
		pb.max_value = 100.0
		PixelUITheme.apply_pixel_progress_bar(pb, col)
		cell.add_child(pb)
		_meter_bars[k] = pb

	_swipe_stamp_lbl.visible = false
	_refresh_reigns_meters(false)

func _refresh_reigns_meters(animate: bool = true) -> void:
	var vals: Dictionary = {
		"energy": clampf(GameState.current_stamina, 0.0, 100.0),
		"form": clampf(GameState.match_sharpness, 0.0, 100.0),
		"trust": clampf(GameState.manager_trust, 0.0, 100.0),
		"stress": clampf(GameState.stress, 0.0, 100.0)
	}
	for k in vals.keys():
		var pb: ProgressBar = _meter_bars.get(k) as ProgressBar
		if pb == null:
			continue
		var target_v: float = float(vals[k])
		if animate:
			var tw := create_tween()
			tw.tween_property(pb, "value", target_v, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			pb.value = target_v

func _update_preview_dots_for_choice(choice_idx: int) -> void:
	for k in _meter_dots.keys():
		var dot: Label = _meter_dots[k] as Label
		if dot != null:
			dot.modulate.a = 0.0
	if choice_idx < 0 or choice_idx >= _active_choices.size():
		return
	var ch: Dictionary = _active_choices[choice_idx]
	var neff: Dictionary = ch.get("normal_effects", {}) as Dictionary
	var ceff: Dictionary = ch.get("crit_effects", {}) as Dictionary
	var has_energy: bool = neff.has("stamina_delta") or ceff.has("stamina_delta")
	var has_trust: bool = neff.has("coach_trust_delta") or ceff.has("coach_trust_delta") or neff.has("team_trust_delta") or ceff.has("team_trust_delta")
	var has_form: bool = neff.has("xp") or ceff.has("xp") or ch.has("check_stat")
	var has_stress: bool = neff.has("stress_delta") or ceff.has("stress_delta") or bool(ch.get("risk_stress", false))
	if has_energy and _meter_dots.has("energy"):
		(_meter_dots["energy"] as Label).modulate.a = 1.0
	if has_form and _meter_dots.has("form"):
		(_meter_dots["form"] as Label).modulate.a = 1.0
	if has_trust and _meter_dots.has("trust"):
		(_meter_dots["trust"] as Label).modulate.a = 1.0
	if has_stress and _meter_dots.has("stress"):
		(_meter_dots["stress"] as Label).modulate.a = 1.0

func _build_parallax_backdrop() -> void:
	_parallax_nodes.clear()
	var arch: Dictionary = GameState.get_current_world_archetype()
	var is_city: bool = (str(arch.get("archetype_tier", "town")) == "city")
	var mins: int = GameState.current_time_minutes
	var theme_folder: String = "meadow_day"
	var layers: Array[Dictionary] = []
	if is_city:
		if mins >= 19 * 60 + 30:
			theme_folder = "city_night"
			layers = [
				{ "file": "01_sky_sheet.png", "speed": 0.0, "frames": 4 },
				{ "file": "02_clouds.png", "speed": 3.0 },
				{ "file": "03_far_skyline.png", "speed": 6.0 },
				{ "file": "04_buildings.png", "speed": 11.0 },
				{ "file": "05_rooftops.png", "speed": 17.0 },
				{ "file": "06_rooftop.png", "speed": 24.0 }
			]
		else:
			theme_folder = "city_sunset"
			layers = [
				{ "file": "01_sky.png", "speed": 0.0 },
				{ "file": "02_clouds.png", "speed": 3.5 },
				{ "file": "03_far_skyline.png", "speed": 6.5 },
				{ "file": "04_buildings.png", "speed": 12.0 },
				{ "file": "05_rooftops.png", "speed": 18.0 },
				{ "file": "06_rooftop.png", "speed": 26.0 }
			]
	else:
		theme_folder = "meadow_sunset" if mins >= 16 * 60 + 30 else "meadow_day"
		layers = [
			{ "file": "01_sky.png", "speed": 0.0 },
			{ "file": "02_clouds.png", "speed": 3.5 },
			{ "file": "03_mountains.png", "speed": 6.5 },
			{ "file": "04_far_hills.png", "speed": 11.0 },
			{ "file": "05_hills.png", "speed": 17.0 },
			{ "file": "06_grass.png", "speed": 25.0 }
		]

	var holder := Control.new()
	holder.clip_contents = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	move_child(holder, 0)
	if has_node("BgPitch"):
		($BgPitch as Control).visible = false

	var dir_path: String = PARALLAX_ROOT + theme_folder + "/"
	for layer in layers:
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
		holder.add_child(tr)
		_parallax_nodes.append({
			"node": tr,
			"speed": float(layer["speed"]),
			"offset": 0.0,
			"atlas": atlas,
			"frames": frames
		})

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.12, 0.24)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(dim)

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

	# Choice of Life / Reigns canlı kart eğim fiziği — YALNIZCA sol kart görseli eğilir, metin/seçenek paneli hep düz kalır!
	card_panel.rotation = 0.0
	if not _card_fx_frames.is_empty() and _card_fx_rect != null:
		_card_fx_t += delta
		var fx_idx: int = int(floor(_card_fx_t * _card_fx_fps))
		if fx_idx >= _card_fx_frames.size():
			_stop_card_fx()
		else:
			_card_fx_rect.texture = _card_fx_frames[fx_idx]
			if _card_fx_hide_early and fx_idx >= 3:
				frame_card_rect.visible = true
				art_rect.visible = true
	if _awaiting_choice and not _is_animating_swipe:
		var target_dx: float = 0.0
		var target_dy: float = 0.0
		var target_rot: float = 0.0
		if _dragging_card:
			target_dx = clampf(_drag_dx * 0.25, -10.0, 10.0)
			target_rot = clampf(_drag_dx * 0.0032, -0.14, 0.14)
		elif _focused_choice_idx == 0:
			target_dx = -4.0
			target_rot = -0.075
		elif _focused_choice_idx == 1:
			target_dx = 4.0
			target_rot = 0.075
		elif _focused_choice_idx >= 2:
			target_dy = -3.0
			target_rot = 0.0
		deck_card_visual.pivot_offset = deck_card_visual.size * 0.5
		deck_card_visual.position = deck_card_visual.position.lerp(_base_visual_pos + Vector2(target_dx, target_dy), minf(delta * 14.0, 1.0))
		deck_card_visual.rotation = lerpf(deck_card_visual.rotation, target_rot, minf(delta * 14.0, 1.0))

func _build_session_deck() -> void:
	_session_cards.clear()
	_session_notes.clear()
	_session_xp_total = 0
	if not FileAccess.file_exists(DECK_PATH):
		push_error("TrainingDeckScene missing JSON: " + DECK_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DECK_PATH))
	if not (parsed is Dictionary):
		return

	var all_cards: Array[Dictionary] = []
	for item in (parsed as Dictionary).get("cards", []):
		if item is Dictionary:
			all_cards.append(item as Dictionary)

	var is_hangover: bool = GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")
	var target_count: int = 3 if _is_shooting_mode else 4
	var pool: Array[Dictionary] = []

	for c in all_cards:
		var req_h: bool = bool(c.get("requires_hangover", false))
		var d_tag: String = str(c.get("deck", "team"))
		if req_h:
			if (not _is_shooting_mode) and is_hangover:
				_session_cards.append(c)
			continue
		if _is_shooting_mode and (d_tag == "shooting" or d_tag == "both"):
			pool.append(c)
		elif (not _is_shooting_mode) and (d_tag == "team" or d_tag == "both"):
			pool.append(c)

	pool.shuffle()
	for c in pool:
		if _session_cards.size() >= target_count:
			break
		_session_cards.append(c)

static func resolve_card_type(card: Dictionary) -> String:
	if bool(card.get("requires_hangover", false)):
		return "curse"
	var cat: String = str(card.get("category", "")).to_upper()
	if cat.contains("VURUS") or cat.contains("BITIR") or cat.contains("CIFT") or cat.contains("SUT"):
		return "attack"
	if cat.contains("FIZIK") or cat.contains("KONDISYON"):
		return "power"
	return "skill"

static func resolve_card_rarity(card: Dictionary) -> String:
	var explicit: String = str(card.get("rarity", "")).to_lower()
	if explicit in ["common", "uncommon", "rare", "epic", "legendary"]:
		return explicit
	if bool(card.get("requires_hangover", false)):
		return "epic"
	var cid: String = str(card.get("id", ""))
	if cid in ["card_scrimmage_final", "card_freekick_far", "card_volley_cross"]:
		return "legendary"
	if cid in ["card_freekick_wall", "card_gk_one_on_one", "card_tactical_rondo", "card_sprint_ladder"]:
		return "epic"
	var max_crit_xp: int = 0
	var max_thresh: int = 0
	var has_check: bool = false
	for ch_v in (card.get("choices", []) as Array):
		if not (ch_v is Dictionary):
			continue
		var ch: Dictionary = ch_v as Dictionary
		if not str(ch.get("check_stat", "")).is_empty():
			has_check = true
		max_thresh = maxi(max_thresh, int(ch.get("check_threshold", 0)))
		var ceff: Dictionary = ch.get("crit_effects", {}) as Dictionary
		max_crit_xp = maxi(max_crit_xp, int(ceff.get("xp", 0)))
	if max_crit_xp >= 34 or max_thresh >= 78:
		return "legendary"
	if max_crit_xp >= 32 or max_thresh >= 75:
		return "epic"
	if has_check:
		return "rare"
	return "uncommon"

static func get_rarity_badge(rarity: String, is_curse: bool = false) -> Dictionary:
	if is_curse:
		return { "label": "KRIZ", "color": Color(1.0, 0.42, 0.40, 1.0) }
	match rarity:
		"legendary":
			return { "label": "EFSANEVI", "color": Color(1.0, 0.86, 0.30, 1.0) }
		"epic":
			return { "label": "EPIK", "color": Color(0.84, 0.56, 1.0, 1.0) }
		"rare":
			return { "label": "NADIR", "color": Color(0.45, 0.90, 1.0, 1.0) }
		"uncommon":
			return { "label": "OZEL", "color": Color(0.48, 0.96, 0.64, 1.0) }
		_:
			return { "label": "STANDART", "color": Color(0.82, 0.90, 0.98, 1.0) }

static func resolve_card_frame_path(card: Dictionary, upgraded: bool = false) -> String:
	var ctype: String = resolve_card_type(card)
	var rarity: String = resolve_card_rarity(card)
	var plus_suffix: String = "_plus" if upgraded else ""
	var primary: String = "%scard_%s_%s%s.png" % [CARD_FRAMES_DIR, ctype, rarity, plus_suffix]
	if ResourceLoader.exists(primary):
		return primary
	var base_path: String = "%scard_%s_%s.png" % [CARD_FRAMES_DIR, ctype, rarity]
	if ResourceLoader.exists(base_path):
		return base_path
	if ctype == "curse":
		return CARD_UI_DIR + "card_curse_common.png"
	if ctype == "attack":
		return CARD_UI_DIR + "card_attack_rare.png"
	if ctype == "power":
		return CARD_UI_DIR + "card_power_common.png"
	return CARD_UI_DIR + "card_skill_common.png"

func _pick_card_frame_path(card: Dictionary, upgraded: bool = false) -> String:
	return resolve_card_frame_path(card, upgraded)

func _show_current_card() -> void:
	_refresh_top_bar()
	_refresh_reigns_meters(true)
	if _current_idx >= _session_cards.size():
		_show_session_summary()
		return

	var card: Dictionary = _session_cards[_current_idx]
	next_btn.visible = false
	_awaiting_choice = true
	_is_animating_swipe = false
	_dragging_card = false
	_drag_dx = 0.0
	_focused_choice_idx = -1
	_active_choices.clear()
	_choice_buttons.clear()
	if _swipe_stamp_lbl != null:
		_swipe_stamp_lbl.visible = false

	var is_curse: bool = bool(card.get("requires_hangover", false))
	var rarity: String = resolve_card_rarity(card)
	_current_card_is_curse = is_curse
	_current_card_rarity = rarity
	var badge_info: Dictionary = get_rarity_badge(rarity, is_curse)
	var rarity_tag: String = str(badge_info.get("label", ""))
	cat_label.text = "[ %s · %s ]  (A / D)" % [rarity_tag, str(card.get("category", "ANTRENMAN"))]
	cat_label.modulate = Color.WHITE
	cat_label.add_theme_color_override("font_color", badge_info.get("color", Color(0.55, 0.94, 1.0, 1.0)) as Color)
	title_label.text = str(card.get("title", "Idman Karti"))
	desc_label.text = str(card.get("description", ""))
	desc_label.modulate = Color(0.92, 0.96, 1.0, 1.0)

	var frame_path: String = _pick_card_frame_path(card, false)
	if ResourceLoader.exists(frame_path):
		frame_card_rect.texture = load(frame_path) as Texture2D
	if is_curse:
		_set_glow_visual(GLOW_TARGET_PATH, Color(1.0, 1.0, 1.0, 0.92))
	elif rarity == "legendary":
		_set_glow_visual(GLOW_SELECTED_PATH, Color(1.0, 0.98, 0.85, 0.95))
	elif rarity == "epic":
		_set_glow_visual(GLOW_PLAYABLE_PATH, Color(0.88, 0.65, 1.0, 0.90))
	else:
		_set_glow_visual(GLOW_PLAYABLE_PATH, Color(1.0, 1.0, 1.0, 0.84))

	var art_name: String = str(card.get("art", "card_default.png"))
	var art_path: String = CARDS_ART_DIR + art_name
	if not ResourceLoader.exists(art_path):
		art_path = CARDS_ART_DIR + "card_default.png"
	if ResourceLoader.exists(art_path):
		art_rect.texture = load(art_path) as Texture2D

	_clear_choices()
	var choices: Array = card.get("choices", [])
	var prefixes: Array[String] = ["[<- A] ", "[D ->] ", "[S / 3] "]
	for i in range(choices.size()):
		var ch_v: Variant = choices[i]
		if ch_v is Dictionary:
			var ch: Dictionary = ch_v as Dictionary
			var idx: int = _active_choices.size()
			_active_choices.append(ch)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 5)
			var pref: String = prefixes[idx] if idx < prefixes.size() else ("%d) " % (idx + 1))
			# KATI KURAL: Seceneklerde asla parantez ici stat/odul spoileri yok!
			btn.text = pref + str(ch.get("label", "..."))
			PixelUITheme.apply_secondary_button(btn, Vector4(8.0, 2.0, 8.0, 2.0))
			btn.pressed.connect(_commit_choice_with_swipe.bind(idx))
			btn.mouse_entered.connect(_preview_choice_lean.bind(idx))
			btn.focus_entered.connect(_preview_choice_lean.bind(idx))
			choices_box.add_child(btn)
			_choice_buttons.append(btn)

	_animate_card_entrance()
	if not _choice_buttons.is_empty():
		_preview_choice_lean(0)

func _preview_choice_lean(idx: int) -> void:
	if not _awaiting_choice or _is_animating_swipe:
		return
	if idx < 0 or idx >= _active_choices.size():
		return
	_focused_choice_idx = idx
	_update_preview_dots_for_choice(idx)
	for i in range(_choice_buttons.size()):
		var b: Button = _choice_buttons[i]
		if i == idx:
			b.modulate = Color(1.0, 0.96, 0.70, 1.0)
		else:
			b.modulate = Color(0.84, 0.88, 0.95, 0.92)
	if _swipe_stamp_lbl != null:
		_swipe_stamp_lbl.visible = true
		if idx == 0:
			_swipe_stamp_lbl.text = "<< SOL KARAR (ONAY: SPACE / TIKLA)"
			_swipe_stamp_lbl.modulate = Color(0.45, 0.96, 0.82, 1.0)
			_set_glow_visual(GLOW_TARGET_PATH if _current_card_is_curse else GLOW_PLAYABLE_PATH, Color(1.0, 1.0, 1.0, 0.92))
		elif idx == 1:
			_swipe_stamp_lbl.text = "SAG KARAR (ONAY: SPACE / TIKLA) >>"
			_swipe_stamp_lbl.modulate = Color(1.0, 0.88, 0.36, 1.0)
			_set_glow_visual(GLOW_SELECTED_PATH, Color(1.0, 1.0, 1.0, 0.94))
		else:
			_swipe_stamp_lbl.text = "^ ALTERNATIF HAMLE (ONAY: SPACE / TIKLA) ^"
			_swipe_stamp_lbl.modulate = Color(0.76, 0.66, 1.0, 1.0)
			_set_glow_visual(GLOW_TARGET_PATH, Color(0.92, 0.72, 1.0, 0.92))

func _animate_card_entrance(play_flip_fx: bool = true) -> void:
	SoundFX.play_card()
	card_panel.rotation = 0.0
	deck_card_visual.pivot_offset = deck_card_visual.size * 0.5
	deck_card_visual.position = _base_visual_pos + Vector2(0.0, 10.0)
	deck_card_visual.rotation = 0.0
	deck_card_visual.scale = Vector2(0.88, 0.88)
	deck_card_visual.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(deck_card_visual, "position", _base_visual_pos, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(deck_card_visual, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(deck_card_visual, "modulate:a", 1.0, 0.16)
	if play_flip_fx:
		_play_card_fx(&"draw_flip", Color.WHITE)

func _commit_choice_with_swipe(idx: int) -> void:
	if not _awaiting_choice or _is_animating_swipe:
		return
	if idx < 0 or idx >= _active_choices.size():
		return
	var choice: Dictionary = _active_choices[idx]
	_awaiting_choice = false
	_is_animating_swipe = true
	_dragging_card = false
	_update_preview_dots_for_choice(-1)
	if _swipe_stamp_lbl != null:
		_swipe_stamp_lbl.visible = false
	SoundFX.play_card()
	if _current_card_is_curse:
		_play_card_fx(&"exhaust", Color(1.0, 0.92, 0.86, 0.95))
	else:
		_play_card_fx(&"play", Color(1.0, 0.96, 0.82, 0.86))

	# Choice of Life / Reigns fırlatma animasyonu — yalnızca sol kart görseli fırlar!
	var fling_x: float = -34.0 if idx == 0 else (34.0 if idx == 1 else 0.0)
	var fling_y: float = -24.0 if idx >= 2 else 5.0
	var fling_rot: float = -0.26 if idx == 0 else (0.26 if idx == 1 else 0.0)
	var out_tw := create_tween().set_parallel(true)
	out_tw.tween_property(deck_card_visual, "position", _base_visual_pos + Vector2(fling_x, fling_y), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	out_tw.tween_property(deck_card_visual, "rotation", fling_rot, 0.17)
	out_tw.tween_property(deck_card_visual, "modulate:a", 0.15, 0.16)
	await out_tw.finished
	if not is_inside_tree():
		return

	_is_animating_swipe = false
	deck_card_visual.position = _base_visual_pos
	deck_card_visual.rotation = 0.0
	deck_card_visual.modulate.a = 1.0
	_on_choice_picked(choice)

func _input(event: InputEvent) -> void:
	if _is_animating_swipe:
		return
	if _awaiting_choice and not _active_choices.is_empty():
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and card_panel.get_global_rect().has_point(mb.position):
					_dragging_card = true
					_drag_start_x = mb.position.x
					_drag_dx = 0.0
				elif not mb.pressed and _dragging_card:
					_dragging_card = false
					if _drag_dx <= -26.0 and _active_choices.size() >= 1:
						_commit_choice_with_swipe(0)
					elif _drag_dx >= 26.0 and _active_choices.size() >= 2:
						_commit_choice_with_swipe(1)
					_drag_dx = 0.0
		elif event is InputEventMouseMotion and _dragging_card:
			var mm := event as InputEventMouseMotion
			_drag_dx = mm.position.x - _drag_start_x
			if _drag_dx < -10.0:
				_preview_choice_lean(0)
			elif _drag_dx > 10.0 and _active_choices.size() >= 2:
				_preview_choice_lean(1)
		elif event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.is_echo():
				if ke.physical_keycode == KEY_A or ke.physical_keycode == KEY_LEFT or ke.physical_keycode == KEY_1:
					get_viewport().set_input_as_handled()
					if _focused_choice_idx == 0:
						_commit_choice_with_swipe(0)
					else:
						SoundFX.play_click()
						_preview_choice_lean(0)
					return
				if (ke.physical_keycode == KEY_D or ke.physical_keycode == KEY_RIGHT or ke.physical_keycode == KEY_2) and _active_choices.size() >= 2:
					get_viewport().set_input_as_handled()
					if _focused_choice_idx == 1:
						_commit_choice_with_swipe(1)
					else:
						SoundFX.play_click()
						_preview_choice_lean(1)
					return
				if (ke.physical_keycode == KEY_S or ke.physical_keycode == KEY_DOWN or ke.physical_keycode == KEY_3) and _active_choices.size() >= 3:
					get_viewport().set_input_as_handled()
					if _focused_choice_idx == 2:
						_commit_choice_with_swipe(2)
					else:
						SoundFX.play_click()
						_preview_choice_lean(2)
					return
				if ke.physical_keycode == KEY_SPACE or ke.physical_keycode == KEY_ENTER or ke.physical_keycode == KEY_E:
					if _focused_choice_idx >= 0:
						get_viewport().set_input_as_handled()
						_commit_choice_with_swipe(_focused_choice_idx)
						return
	elif next_btn.visible and event is InputEventKey:
		var ke2 := event as InputEventKey
		if ke2.pressed and not ke2.is_echo():
			if ke2.physical_keycode == KEY_SPACE or ke2.physical_keycode == KEY_ENTER or ke2.physical_keycode == KEY_E:
				get_viewport().set_input_as_handled()
				_on_next_pressed()

func _on_choice_picked(choice: Dictionary) -> void:
	_clear_choices()
	var is_crit: bool = false
	var check_stat: String = str(choice.get("check_stat", ""))
	var has_check: bool = (not check_stat.is_empty()) and choice.has("crit_effects")
	if has_check:
		var stat_val: int = _get_player_stat(check_stat)
		var thresh: int = int(choice.get("check_threshold", 75))
		var chance: float = clampf(0.40 + float(stat_val - thresh) * 0.035, 0.22, 0.88)
		is_crit = (randf() < chance)

	var eff: Dictionary = choice.get("crit_effects", {}) if is_crit else choice.get("normal_effects", {})
	var result_text: String = str(choice.get("crit_text", "")) if is_crit else str(choice.get("normal_text", ""))
	if result_text.is_empty():
		result_text = str(choice.get("normal_text", "Antrenman tamamlandi."))

	var step_notes: PackedStringArray = _apply_effects(eff, check_stat, is_crit)
	for sn in step_notes:
		_session_notes.append(sn)

	if is_crit:
		SoundFX.play_level_up()
		if _current_idx >= 0 and _current_idx < _session_cards.size():
			var up_path: String = _pick_card_frame_path(_session_cards[_current_idx], true)
			if ResourceLoader.exists(up_path):
				frame_card_rect.texture = load(up_path) as Texture2D
		_set_glow_visual(GLOW_SELECTED_PATH, Color(1.0, 1.0, 1.0, 1.0))
	else:
		SoundFX.play_confirm()
		_set_glow_visual(GLOW_PLAYABLE_PATH, Color(1.0, 1.0, 1.0, 0.90))

	var badge: String = "★ KRITIK BASARI! ★\n" if is_crit else ""
	desc_label.modulate = Color(1.0, 0.92, 0.35, 1.0) if is_crit else Color(0.65, 0.98, 0.72, 1.0)
	var note_suffix: String = ("\n\n[" + " | ".join(step_notes) + "]") if not step_notes.is_empty() else ""
	desc_label.text = badge + result_text + note_suffix

	_refresh_top_bar()
	_refresh_reigns_meters(true)
	next_btn.visible = true
	next_btn.text = "Sonraki Kart -> [Space]" if (_current_idx + 1 < _session_cards.size()) else "Seans Ozetini Gor [Space]"
	next_btn.grab_focus()
	_animate_card_entrance(false)
	if is_crit:
		_play_card_fx(&"play", Color(1.0, 0.94, 0.56, 0.90))

func _apply_effects(eff: Dictionary, check_stat: String = "", is_crit: bool = false) -> PackedStringArray:
	var notes := PackedStringArray()
	if eff.has("xp"):
		var xp_gain: int = int(eff["xp"])
		if xp_gain > 0:
			_session_xp_total += xp_gain
			GameState.add_career_xp(xp_gain)
			notes.append("+%d XP" % xp_gain)
	if not check_stat.is_empty():
		var skyrim_msg: String = GameState.add_skill_usage_xp(check_stat, 24.0 if is_crit else 13.0)
		if not skyrim_msg.is_empty():
			notes.append(skyrim_msg)
	if eff.has("stat"):
		var n1: String = GameState.add_stat_delta(str(eff["stat"]), int(eff.get("stat_delta", 0)))
		if not n1.is_empty():
			notes.append(n1)
	if eff.has("stamina_delta"):
		GameState.modify_stamina(float(eff["stamina_delta"]))
	if eff.has("stress_delta"):
		GameState.modify_stress(float(eff["stress_delta"]))
	if eff.has("coach_trust_delta"):
		var cd: float = float(eff["coach_trust_delta"])
		GameState.manager_trust = clampf(GameState.manager_trust + cd, 0.0, 100.0)
		var coach_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
		if coach_npc != null:
			coach_npc.pitch_trust = clampf(coach_npc.pitch_trust + cd, 0.0, 100.0)
			UniverseDB.relationships_changed.emit()
		if absf(cd) >= 1.0:
			notes.append("Hoca Guveni %+d" % roundi(cd))
	if eff.has("team_trust_delta"):
		var td: float = float(eff["team_trust_delta"])
		for npc in UniverseDB.npcs:
			if npc.role == &"teammate" or npc.role == &"captain":
				npc.pitch_trust = clampf(npc.pitch_trust + td, 0.0, 100.0)
		UniverseDB.relationships_changed.emit()
		if absf(td) >= 1.0:
			notes.append("Takim Guveni %+d" % roundi(td))
	GameState.player_resources_changed.emit()
	return notes

func _get_player_stat(stat_name: String) -> int:
	if GameState.player_stats == null:
		return 70
	match stat_name:
		"speed": return GameState.player_stats.speed
		"dribbling": return GameState.player_stats.dribbling
		"passing": return GameState.player_stats.passing
		"vision": return GameState.player_stats.vision
		"positioning": return GameState.player_stats.positioning
		"shooting": return GameState.player_stats.shooting
		"curve": return GameState.player_stats.curve
		"physical": return GameState.player_stats.physical
		"stamina": return GameState.player_stats.stamina
		_: return 70

func _show_session_summary() -> void:
	_session_finished = true
	_awaiting_choice = false
	var hours_spent: int = 2
	if _is_shooting_mode:
		GameState.extra_shoot_done_today = true
		GameState.advance_time_minutes(120)
		GameState.modify_sharpness(3.0)
		GameState.modify_stress(3.0)
	else:
		GameState.trained_today = true
		var before_mins: int = GameState.current_time_minutes
		var advance_mins: int = maxi(18 * 60 - before_mins, 120) if before_mins < 18 * 60 else 120
		advance_mins = mini(advance_mins, 8 * 60)
		hours_spent = maxi(roundi(float(advance_mins) / 60.0), 2)
		GameState.advance_time_minutes(advance_mins)
		GameState.modify_sharpness(7.5)
		GameState.manager_trust = clampf(GameState.manager_trust + 3.0, 0.0, 100.0)
		GameState.modify_stress(6.0)
	GameState.player_resources_changed.emit()
	_refresh_reigns_meters(true)
	MusicManager.play_jingle(&"item_get")

	_clear_choices()
	cat_label.text = "[ SEANS TAMAMLANDI (+%d SAAT) ]" % hours_spent
	cat_label.modulate = Color.WHITE
	cat_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34, 1.0))
	title_label.text = "OZEL SERBEST VURUS OZETI" if _is_shooting_mode else "GUNUN IDMAN OZETI"
	var sum_frame: String = CARD_FRAMES_DIR + "card_power_legendary_plus.png"
	if ResourceLoader.exists(sum_frame):
		frame_card_rect.texture = load(sum_frame) as Texture2D
	_set_glow_visual(GLOW_SELECTED_PATH, Color(1.0, 1.0, 1.0, 1.0))
	var level_hint: String = "\n\n★ Yeterli XP doldu! Gece uyudugunda +%d RPG puani dagitacaksin! ★" % GameState.free_stat_points if GameState.free_stat_points > 0 else ""
	desc_label.modulate = Color(0.92, 0.96, 1.0, 1.0)
	var drill_bonus: String = "Form +3 | Stres +3" if _is_shooting_mode else "Form +7.5 | Hoca Guveni +3 | Stres +6"
	desc_label.text = (
		"Harika calistin %s! (+%d saat gecti, Saat: %s)\n\n"
		+ "Kazanilan Toplam XP: +%d XP  (%s)\n"
		+ "Enerji: %%%d | Form: %s | Stres: %%%d | Guven: %%%d%s"
	) % [
		GameState.player_name, hours_spent, GameState.get_time_string(),
		_session_xp_total, drill_bonus,
		roundi(GameState.current_stamina), GameState.get_form_arrow(), roundi(GameState.stress), roundi(GameState.manager_trust), level_hint
	]

	next_btn.visible = true
	next_btn.text = "Antrenman Tesisleri'ne Don [Space]"
	next_btn.grab_focus()
	_animate_card_entrance(false)
	_play_card_fx(&"play", Color(1.0, 0.94, 0.56, 0.88))

func _on_next_pressed() -> void:
	if _session_finished:
		SoundFX.play_confirm()
		SceneTransition.change_scene(TRAINING_GROUND_PATH, "dither_fade", 0.24)
		return
	_current_idx += 1
	_show_current_card()

func _refresh_top_bar() -> void:
	var mode_txt: String = "SERBEST VURUS DESTESI" if _is_shooting_mode else "TAKIM ANTRENMANI"
	var card_num: int = mini(_current_idx + 1, maxi(_session_cards.size(), 1))
	top_info_label.text = "%s  |  KART %d / %d" % [mode_txt, card_num, maxi(_session_cards.size(), 1)]
	stam_info_label.text = "Saat %s | STAM: %%%d" % [GameState.get_time_string(), roundi(GameState.current_stamina)]

func _clear_choices() -> void:
	_choice_buttons.clear()
	for c in choices_box.get_children():
		c.queue_free()
