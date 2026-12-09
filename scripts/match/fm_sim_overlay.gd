class_name FMSimOverlay
extends Control

signal speed_selected(mult: float)
signal effort_mode_selected(mode_idx: int)
signal halftime_choice_selected(choice_idx: int)
signal halftime_tactic_selected(tactic_id: StringName)
signal restart_match_requested()
signal trigger_now_requested()
signal social_panel_requested()

const HEART_ICON_PATH: String = "res://assets/sprites/icons/hud/heart_full.png"
const STAR_ICON_PATH: String = "res://assets/sprites/icons/hud/star.png"

@onready var sim_clock_label: Label = %SimClockLabel
@onready var sim_score_label: Label = %SimScoreLabel
@onready var sim_stats_label: Label = %SimStatsLabel
@onready var sim_rating_label: Label = %SimRatingLabel
@onready var sim_stamina_label: Label = %SimStaminaLabel
@onready var sim_coach_label: Label = %SimCoachLabel
@onready var feed_label: RichTextLabel = %FeedLabel
@onready var radar_canvas: Control = %RadarCanvas
@onready var speed_1_btn: Button = %Speed1Btn
@onready var speed_2_btn: Button = %Speed2Btn
@onready var speed_4_btn: Button = %Speed4Btn
@onready var trigger_btn: Button = %TriggerBtn
@onready var social_btn: Button = %SocialBtn

@onready var full_time_panel: PanelContainer = %FullTimePanel
@onready var ft_summary_label: Label = %FTSummaryLabel
@onready var new_match_btn: Button = %NewMatchBtn

# FM 2D Taktik Radarının görsel simülasyonu — top daima oyuncunun ayağına tam oturur!
var _radar_ball: Vector2 = Vector2(0.40, 0.50)
var _radar_possession_team: int = 0
var _radar_holder_idx: int = 6
var _radar_pass_from_pos: Vector2 = Vector2(0.40, 0.50)
var _radar_pass_progress: float = 1.0 # < 1.0 iken top havada/pas halinde hedef oyuncunun canlı ayağına gider
var _radar_pass_speed: float = 2.6
var _radar_hold_timer: float = 0.65

var _radar_home_dots: PackedVector2Array = PackedVector2Array()
var _radar_away_dots: PackedVector2Array = PackedVector2Array()
var _base_home: PackedVector2Array = PackedVector2Array()
var _base_away: PackedVector2Array = PackedVector2Array()
var _radar_user_idx: int = 7
var _feed_lines: PackedStringArray = PackedStringArray()
var _heart_icon: TextureRect = null
var _effort_btns: Array[Button] = []
var _current_effort_idx: int = 1
var _is_subbed_off: bool = false
var _is_bench_waiting: bool = false
var _bench_sub_in_min: int = 64
var _heart_pulse_t: float = 0.0
var _last_stam_pct: int = 100
var _halftime_panel: PanelContainer = null
var _halftime_summary_lbl: Label = null
var _halftime_tactic_desc_lbl: Label = null
var _halftime_tactic_btns: Dictionary = {}
var _halftime_btns: Array[Button] = []
var _ft_card_root: VBoxContainer = null
var _ft_score_lbl: Label = null
var _ft_home_crest: TextureRect = null
var _ft_away_crest: TextureRect = null
var _ft_mvp_panel: PanelContainer = null
var _ft_mvp_star: TextureRect = null
var _ft_mvp_lbl: Label = null
var _ft_left_rtl: RichTextLabel = null
var _ft_right_rtl: RichTextLabel = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var main_margin: Control = get_node_or_null("MainMargin") as Control
	if main_margin != null:
		main_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		main_margin.clip_contents = true
	_init_radar_formations()
	_build_heart_and_effort_ui()
	_build_halftime_modal()
	_build_full_time_card()
	_apply_modern_skin()
	radar_canvas.draw.connect(_on_radar_draw)
	for b in [speed_1_btn, speed_2_btn, speed_4_btn, trigger_btn, social_btn]:
		b.focus_mode = Control.FOCUS_NONE
	speed_1_btn.pressed.connect(func() -> void: speed_selected.emit(1.0))
	speed_2_btn.pressed.connect(func() -> void: speed_selected.emit(2.0))
	speed_4_btn.pressed.connect(func() -> void: speed_selected.emit(4.0))
	trigger_btn.pressed.connect(func() -> void: trigger_now_requested.emit())
	social_btn.pressed.connect(func() -> void: social_panel_requested.emit())
	new_match_btn.pressed.connect(func() -> void: restart_match_requested.emit())
	full_time_panel.visible = false

static func format_controls_hint(is_debug: bool = OS.is_debug_build()) -> String:
	return "[V] Efor | [H] Rehber | [TAB] Test" if is_debug else "[V] Efor | [H] Rehber"

static func _apply_fm_pixel_button(btn: Button, is_primary: bool, cm: Vector4 = Vector4(4.0, 2.0, 4.0, 2.0)) -> void:
	if btn == null:
		return
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.14, 0.45, 0.24, 0.98) if is_primary else Color(0.11, 0.17, 0.27, 0.98)
	norm.border_color = Color(0.44, 0.86, 0.52, 0.96) if is_primary else Color(0.35, 0.54, 0.76, 0.94)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(0)
	norm.content_margin_left = cm.x
	norm.content_margin_top = cm.y
	norm.content_margin_right = cm.z
	norm.content_margin_bottom = cm.w

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.19, 0.55, 0.30, 1.0) if is_primary else Color(0.17, 0.27, 0.42, 1.0)
	hov.border_color = Color(1.0, 0.88, 0.38, 1.0)

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = Color(0.10, 0.32, 0.18, 1.0) if is_primary else Color(0.07, 0.12, 0.20, 1.0)
	prs.border_color = Color(1.0, 0.94, 0.58, 1.0)

	var dis := norm.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.09, 0.13, 0.19, 0.84)
	dis.border_color = Color(0.22, 0.30, 0.42, 0.68)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", PixelUITheme.BTN_TEXT_LIGHT if is_primary else PixelUITheme.INK_DARK)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.84, 1.0) if is_primary else PixelUITheme.BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_focus_color", PixelUITheme.BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", PixelUITheme.BTN_TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.54, 0.64, 0.82))
	btn.add_theme_constant_override("outline_size", 0)

func _build_heart_and_effort_ui() -> void:
	var heart_tex: Texture2D = load(HEART_ICON_PATH) as Texture2D if ResourceLoader.exists(HEART_ICON_PATH) else null
	# 1. Skor satırında STAM etiketinin hemen soluna kalp ikonu + skorun iki yanına kulüp armaları ekle!
	var row1: HBoxContainer = sim_stamina_label.get_parent() as HBoxContainer
	if row1 != null and heart_tex != null:
		_heart_icon = TextureRect.new()
		_heart_icon.texture = heart_tex
		_heart_icon.custom_minimum_size = Vector2(9.0, 9.0)
		_heart_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_heart_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_heart_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row1.add_child(_heart_icon)
		row1.move_child(_heart_icon, sim_stamina_label.get_index())

	var score_row: HBoxContainer = sim_score_label.get_parent() as HBoxContainer
	if score_row != null:
		score_row.add_theme_constant_override("separation", 3)
		sim_score_label.clip_text = true
		sim_score_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sim_stats_label.clip_text = true
		sim_stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var hc: Dictionary = GameState.get_club_crest_info(GameState.current_club_name)
		var hp: String = str(hc.get("path", ""))
		if ResourceLoader.exists(hp):
			var h_ic := TextureRect.new()
			h_ic.texture = load(hp) as Texture2D
			h_ic.self_modulate = hc.get("color", Color.WHITE) as Color
			h_ic.custom_minimum_size = Vector2(10.0, 10.0)
			h_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			h_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			h_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			score_row.add_child(h_ic)
			score_row.move_child(h_ic, sim_score_label.get_index())
		var ac: Dictionary = GameState.get_club_crest_info(GameState.next_opponent_name)
		var ap: String = str(ac.get("path", ""))
		if ResourceLoader.exists(ap):
			var a_ic := TextureRect.new()
			a_ic.texture = load(ap) as Texture2D
			a_ic.self_modulate = ac.get("color", Color.WHITE) as Color
			a_ic.custom_minimum_size = Vector2(10.0, 10.0)
			a_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			a_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			a_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			a_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			score_row.add_child(a_ic)
			score_row.move_child(a_ic, sim_score_label.get_index() + 1)

	# 2. Alt kontrol çubuğuna NSS tarzı Efor / Enerji Tasarrufu seçicisi ekle (Eko / Nor / Yuk)!
	var ctrl_row: HBoxContainer = speed_1_btn.get_parent() as HBoxContainer
	if ctrl_row != null:
		ctrl_row.add_theme_constant_override("separation", 2)
		trigger_btn.text = "Pozisyon"
		social_btn.text = "Soyunma"
		var sep_box := HBoxContainer.new()
		sep_box.add_theme_constant_override("separation", 1)
		if heart_tex != null:
			var ef_ic := TextureRect.new()
			ef_ic.texture = heart_tex
			ef_ic.custom_minimum_size = Vector2(8.0, 8.0)
			ef_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ef_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ef_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sep_box.add_child(ef_ic)

		_effort_btns.clear()
		var labels: PackedStringArray = ["Eko", "Nor", "Yuk"]
		for i in range(3):
			var b := Button.new()
			b.text = labels[i]
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 5)
			b.tooltip_text = "Efor Modu: Eko (%50 enerji), Nor (%100), Yuk (%145 — daha cok pozisyon)"
			var cap_i: int = i
			b.pressed.connect(func() -> void: effort_mode_selected.emit(cap_i))
			sep_box.add_child(b)
			_effort_btns.append(b)
		ctrl_row.add_child(sep_box)
		ctrl_row.move_child(sep_box, trigger_btn.get_index())
		# Sağdaki ipucu etiketi: release derlemesinde [TAB] Test gizlenir, 320px genişliğe güvenle sığar
		for tb in [speed_1_btn, speed_2_btn, speed_4_btn, trigger_btn, social_btn]:
			tb.add_theme_font_size_override("font_size", 5)
		var hint_lbl: Label = ctrl_row.get_node_or_null("HintLbl") as Label
		if hint_lbl != null:
			hint_lbl.text = format_controls_hint()
			hint_lbl.add_theme_font_size_override("font_size", 5)
			hint_lbl.clip_text = true
			hint_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	update_effort_mode(1)

func update_effort_mode(mode_idx: int) -> void:
	_current_effort_idx = clampi(mode_idx, 0, 2)
	for i in range(_effort_btns.size()):
		_apply_fm_pixel_button(_effort_btns[i], i == _current_effort_idx, Vector4(4.0, 2.0, 4.0, 2.0))

func set_subbed_off_mode(subbed: bool, sub_min: int = 0) -> void:
	_is_subbed_off = subbed
	trigger_btn.disabled = subbed or _is_bench_waiting
	for b in _effort_btns:
		b.disabled = subbed or _is_bench_waiting
	if subbed:
		sim_stamina_label.text = "CIKTI (%d')" % sub_min
		sim_stamina_label.modulate = Color(1.0, 0.36, 0.32, 1.0)
		if _heart_icon != null:
			_heart_icon.modulate = Color(0.45, 0.45, 0.50, 0.65)
	elif not _is_bench_waiting:
		if _heart_icon != null:
			_heart_icon.modulate = Color.WHITE

func set_bench_waiting_mode(waiting: bool, sub_in_min: int = 64) -> void:
	_is_bench_waiting = waiting
	_bench_sub_in_min = sub_in_min
	trigger_btn.disabled = waiting or _is_subbed_off
	for b in _effort_btns:
		b.disabled = waiting or _is_subbed_off
	if waiting:
		sim_stamina_label.text = "YEDEK (%d')" % sub_in_min
		sim_stamina_label.modulate = Color(1.0, 0.86, 0.36, 1.0)
		if _heart_icon != null:
			_heart_icon.modulate = Color(0.75, 0.85, 0.95, 0.72)
	elif not _is_subbed_off:
		if _heart_icon != null:
			_heart_icon.modulate = Color.WHITE

func _apply_modern_skin() -> void:
	PixelUITheme.apply_modern_panel(full_time_panel, "panel", Vector4(8.0, 7.0, 8.0, 7.0))
	PixelUITheme.apply_primary_button(new_match_btn, Vector4(8.0, 3.0, 8.0, 3.0))
	_apply_fm_pixel_button(trigger_btn, true, Vector4(5.0, 2.0, 5.0, 2.0))
	for b in [speed_1_btn, speed_2_btn, speed_4_btn, social_btn]:
		_apply_fm_pixel_button(b, false, Vector4(4.0, 2.0, 4.0, 2.0))
	for p_path in ["MainMargin/MainVBox/ScoreboardBox", "MainMargin/MainVBox/BodySplit/RadarBox", "MainMargin/MainVBox/BodySplit/FeedBox"]:
		var pnl: PanelContainer = get_node_or_null(p_path) as PanelContainer
		if pnl != null:
			PixelUITheme.apply_inset_panel(pnl, Vector4(5.0, 4.0, 5.0, 4.0))

func _init_radar_formations() -> void:
	_base_home = PackedVector2Array([
		Vector2(0.06, 0.50),
		Vector2(0.22, 0.18), Vector2(0.20, 0.40), Vector2(0.20, 0.60), Vector2(0.22, 0.82),
		Vector2(0.38, 0.35), Vector2(0.40, 0.65),
		Vector2(0.54, 0.50), # 10 Numara (Bizim karakter)
		Vector2(0.64, 0.20), Vector2(0.64, 0.80), Vector2(0.72, 0.50)
	])
	_base_away = PackedVector2Array([
		Vector2(0.94, 0.50),
		Vector2(0.78, 0.18), Vector2(0.80, 0.40), Vector2(0.80, 0.60), Vector2(0.78, 0.82),
		Vector2(0.60, 0.18), Vector2(0.62, 0.40), Vector2(0.62, 0.60), Vector2(0.60, 0.82),
		Vector2(0.45, 0.38), Vector2(0.45, 0.62)
	])
	_radar_home_dots = _base_home.duplicate()
	_radar_away_dots = _base_away.duplicate()
	_radar_ball = _get_holder_foot_pos()

func _process(delta: float) -> void:
	if not visible or full_time_panel.visible or (_halftime_panel != null and _halftime_panel.visible):
		return
	if _heart_icon != null and not _is_subbed_off:
		if _last_stam_pct <= 22:
			_heart_pulse_t += delta * 8.5
			var s_p: float = 0.85 + absf(sin(_heart_pulse_t)) * 0.32
			_heart_icon.modulate = Color(1.0, 0.25, 0.25, clampf(s_p, 0.5, 1.0))
		elif _last_stam_pct <= 45:
			_heart_icon.modulate = Color(1.0, 0.80, 0.32, 1.0)
		else:
			_heart_icon.modulate = Color.WHITE

	# 1. Önce oyuncuları akıcı biçimde blok halinde hareket ettir
	var shift_x: float = (_radar_ball.x - 0.5) * 0.24
	var shift_y: float = (_radar_ball.y - 0.5) * 0.16
	var t_now: float = Time.get_ticks_msec() * 0.0018

	for i in range(1, _radar_home_dots.size()):
		var jitter := Vector2(sin(t_now + i * 1.7) * 0.022, cos(t_now * 0.8 + i * 2.1) * 0.026)
		var target_h := Vector2(clampf(_base_home[i].x + shift_x + jitter.x, 0.10, 0.90), clampf(_base_home[i].y + shift_y + jitter.y, 0.08, 0.92))
		_radar_home_dots[i] = _radar_home_dots[i].lerp(target_h, clampf(delta * 3.2, 0.0, 1.0))

	for i in range(1, _radar_away_dots.size()):
		var jitter_a := Vector2(cos(t_now + i * 1.3) * 0.022, sin(t_now * 0.9 + i * 1.9) * 0.026)
		var target_a := Vector2(clampf(_base_away[i].x + shift_x + jitter_a.x, 0.10, 0.90), clampf(_base_away[i].y + shift_y + jitter_a.y, 0.08, 0.92))
		_radar_away_dots[i] = _radar_away_dots[i].lerp(target_a, clampf(delta * 3.2, 0.0, 1.0))

	# 2. Top ya aktif oyuncunun tam ayağında taşınır ya da alıcının canlı ayağına doğru pas gider!
	var target_foot: Vector2 = _get_holder_foot_pos()
	if _radar_pass_progress < 1.0:
		_radar_pass_progress = minf(_radar_pass_progress + delta * _radar_pass_speed, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - _radar_pass_progress, 2.0)
		_radar_ball = _radar_pass_from_pos.lerp(target_foot, ease_t)
	else:
		# Top tam oyuncunun ayağında!
		_radar_ball = target_foot
		_radar_hold_timer -= delta
		if _radar_hold_timer <= 0.0:
			_start_next_radar_pass()

	radar_canvas.queue_redraw()

func _start_next_radar_pass() -> void:
	_radar_pass_from_pos = _radar_ball
	_radar_pass_progress = 0.0
	_radar_hold_timer = randf_range(0.40, 0.85)

	# %22 ihtimalle top el değiştirir (rakip kapar), %78 aynı takım paslaşır
	if randf() < 0.22:
		_radar_possession_team = 1 - _radar_possession_team
		var new_dots: PackedVector2Array = _radar_home_dots if _radar_possession_team == 0 else _radar_away_dots
		_radar_holder_idx = _find_nearest_dot(new_dots, _radar_ball, -1)
	else:
		var dots: PackedVector2Array = _radar_home_dots if _radar_possession_team == 0 else _radar_away_dots
		var next_idx: int = randi_range(1, dots.size() - 1)
		if next_idx == _radar_holder_idx:
			next_idx = ((next_idx) % (dots.size() - 1)) + 1
		_radar_holder_idx = next_idx

	var dist: float = _radar_pass_from_pos.distance_to(_get_holder_foot_pos())
	_radar_pass_speed = clampf(0.45 / maxf(dist, 0.12), 1.8, 3.8)

func _get_holder_foot_pos() -> Vector2:
	var dots: PackedVector2Array = _radar_home_dots if _radar_possession_team == 0 else _radar_away_dots
	var idx: int = clampi(_radar_holder_idx, 0, dots.size() - 1)
	var foot_offset := Vector2(0.014 if _radar_possession_team == 0 else -0.014, 0.0)
	return dots[idx] + foot_offset

func _find_nearest_dot(dots: PackedVector2Array, pos: Vector2, exclude_idx: int) -> int:
	var best_i: int = 1
	var best_d: float = 999.0
	for i in range(1, dots.size()):
		if i == exclude_idx:
			continue
		var d: float = dots[i].distance_to(pos)
		if d < best_d:
			best_d = d
			best_i = i
	return best_i

func _on_radar_draw() -> void:
	var sz: Vector2 = radar_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# Çim zemin ve şeritler
	radar_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.11, 0.31, 0.17, 1.0), true)
	for s in 6:
		if s % 2 == 0:
			var sx: float = sz.x * (float(s) / 6.0)
			radar_canvas.draw_rect(Rect2(Vector2(sx, 0.0), Vector2(sz.x / 6.0, sz.y)), Color(0.13, 0.35, 0.19, 1.0), true)

	# Saha çizgileri
	var lc := Color(0.88, 0.96, 0.88, 0.55)
	radar_canvas.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), lc, false, 1.2)
	radar_canvas.draw_line(Vector2(sz.x * 0.5, 2), Vector2(sz.x * 0.5, sz.y - 2), lc, 1.2)
	radar_canvas.draw_arc(sz * 0.5, sz.y * 0.18, 0.0, TAU, 24, lc, 1.2)
	radar_canvas.draw_rect(Rect2(Vector2(2, sz.y * 0.25), Vector2(sz.x * 0.14, sz.y * 0.5)), lc, false, 1.2)
	radar_canvas.draw_rect(Rect2(Vector2(sz.x * 0.86 - 2, sz.y * 0.25), Vector2(sz.x * 0.14, sz.y * 0.5)), lc, false, 1.2)

	# Pas havadayken şeffaf pas izi çiz
	if _radar_pass_progress < 1.0:
		var from_px := Vector2(_radar_pass_from_pos.x * sz.x, _radar_pass_from_pos.y * sz.y)
		var ball_px := Vector2(_radar_ball.x * sz.x, _radar_ball.y * sz.y)
		radar_canvas.draw_line(from_px, ball_px, Color(1.0, 1.0, 0.85, 0.42), 1.0)

	# 11 Ev Sahibi Oyuncu (Mavi)
	for i in _radar_home_dots.size():
		var pt := Vector2(_radar_home_dots[i].x * sz.x, _radar_home_dots[i].y * sz.y)
		if i == _radar_user_idx and not _is_subbed_off and not _is_bench_waiting:
			radar_canvas.draw_circle(pt, 4.6, Color(1.0, 0.9, 0.2, 0.9))
			radar_canvas.draw_circle(pt, 3.0, Color(0.18, 0.88, 1.0, 1.0))
		elif i == 0:
			radar_canvas.draw_circle(pt, 2.8, Color(0.95, 0.82, 0.2, 1.0))
		else:
			radar_canvas.draw_circle(pt, 2.8, Color(0.22, 0.58, 1.0, 1.0))
		# Top bu oyuncunun ayağındaysa ince beyaz kontrol halkası
		if _radar_possession_team == 0 and i == _radar_holder_idx and _radar_pass_progress >= 1.0:
			radar_canvas.draw_arc(pt, 4.4, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.8), 0.9)

	# 11 Deplasman Oyuncusu (Kırmızı)
	for i in _radar_away_dots.size():
		var pt_a := Vector2(_radar_away_dots[i].x * sz.x, _radar_away_dots[i].y * sz.y)
		var c_a := Color(0.95, 0.55, 0.15, 1.0) if i == 0 else Color(0.92, 0.26, 0.28, 1.0)
		radar_canvas.draw_circle(pt_a, 2.8, c_a)
		if _radar_possession_team == 1 and i == _radar_holder_idx and _radar_pass_progress >= 1.0:
			radar_canvas.draw_arc(pt_a, 4.4, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.8), 0.9)

	# Top (oyuncunun tam ayağında veya havada)
	var bp := Vector2(_radar_ball.x * sz.x, _radar_ball.y * sz.y)
	radar_canvas.draw_circle(bp, 2.2, Color(1.0, 1.0, 0.92, 1.0))

func update_header(minute: int, sim_speed: float, home_g: int, away_g: int, possession_pct: int, home_shots: int, away_shots: int, home_name: String = "EV SAHIBI", away_name: String = "DEPLASMAN") -> void:
	sim_clock_label.text = ("%02d' [YEDEK]" % minute) if (_is_subbed_off or _is_bench_waiting) else ("%02d' [%.0fx]" % [minute, sim_speed])
	sim_score_label.text = "%s %d - %d %s" % [home_name, home_g, away_g, away_name]
	sim_stats_label.text = "Topa Sahip: %%%d - %%%d  |  Sut: %d - %d" % [possession_pct, 100 - possession_pct, home_shots, away_shots]

func update_ratings(match_rating: float, manager_trust: float, style_name: String) -> void:
	sim_rating_label.text = "PUAN: %.1f" % match_rating
	sim_coach_label.text = "HOCA (%s): %%%d" % [style_name, roundi(manager_trust)]

func update_stamina(current_stam: float, _max_stam: float) -> void:
	if _is_subbed_off or _is_bench_waiting:
		return
	var pct: int = roundi(current_stam)
	_last_stam_pct = pct
	sim_stamina_label.text = "%%%d" % pct
	if pct >= 50:
		sim_stamina_label.modulate = Color(0.35, 0.96, 0.5, 1.0)
	elif pct >= 25:
		sim_stamina_label.modulate = Color(1.0, 0.85, 0.28, 1.0)
	else:
		sim_stamina_label.modulate = Color(1.0, 0.32, 0.28, 1.0)

func append_feed(minute_str: String, text: String, hex_color: String = "#dce8f5") -> void:
	_feed_lines.append("[color=%s][b]%s[/b] %s[/color]" % [hex_color, minute_str, text])
	if _feed_lines.size() > 14:
		_feed_lines = _feed_lines.slice(_feed_lines.size() - 14)
	feed_label.text = "\n".join(_feed_lines)

func remove_recent_feed_matching(minute_str: String, needle: String) -> bool:
	for i in range(_feed_lines.size() - 1, -1, -1):
		var line: String = _feed_lines[i]
		if minute_str in line and needle in line:
			_feed_lines.remove_at(i)
			feed_label.text = "\n".join(_feed_lines)
			return true
	return false

func clear_feed() -> void:
	_feed_lines.clear()
	feed_label.text = ""
	full_time_panel.visible = false
	if _halftime_panel != null:
		_halftime_panel.visible = false

func _build_halftime_modal() -> void:
	_halftime_panel = PanelContainer.new()
	_halftime_panel.name = "HalftimePanel"
	_halftime_panel.visible = false
	PixelUITheme.apply_modern_panel(_halftime_panel, "panel", Vector4(7.0, 5.0, 7.0, 5.0))
	add_child(_halftime_panel)
	_halftime_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_halftime_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_halftime_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_halftime_panel.offset_left = -142.0
	_halftime_panel.offset_top = -72.0
	_halftime_panel.offset_right = 142.0
	_halftime_panel.offset_bottom = 72.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	_halftime_panel.add_child(vb)

	var title := Label.new()
	title.text = "45' DEVRE ARASI — SOYUNMA ODASI & TAKTIK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34, 1.0))
	vb.add_child(title)

	var speech_panel := PanelContainer.new()
	speech_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(speech_panel, Vector4(5.0, 3.0, 5.0, 3.0))
	vb.add_child(speech_panel)

	_halftime_summary_lbl = Label.new()
	_halftime_summary_lbl.text = ""
	_halftime_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_halftime_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_halftime_summary_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_halftime_summary_lbl.add_theme_font_size_override("font_size", 5)
	_halftime_summary_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.99, 1.0))
	speech_panel.add_child(_halftime_summary_lbl)

	var tac_hdr := Label.new()
	tac_hdr.text = "2. YARI TAKTIGI:"
	tac_hdr.add_theme_font_size_override("font_size", 5)
	tac_hdr.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0, 1.0))
	vb.add_child(tac_hdr)

	var tac_row := HBoxContainer.new()
	tac_row.add_theme_constant_override("separation", 3)
	vb.add_child(tac_row)

	_halftime_tactic_btns.clear()
	for tid in [&"balanced", &"high_press", &"counter", &"park_bus"]:
		var tb := Button.new()
		tb.text = GameState.get_tactic_display_name(tid)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 5)
		var cap_tid: StringName = tid
		tb.pressed.connect(func() -> void:
			SoundFX.play_click()
			GameState.active_match_tactic = cap_tid
			_sync_halftime_tactic_ui()
			halftime_tactic_selected.emit(cap_tid)
		)
		tac_row.add_child(tb)
		_halftime_tactic_btns[tid] = tb

	_halftime_tactic_desc_lbl = Label.new()
	_halftime_tactic_desc_lbl.add_theme_font_size_override("font_size", 5)
	_halftime_tactic_desc_lbl.add_theme_color_override("font_color", Color(0.74, 0.96, 0.78, 1.0))
	_halftime_tactic_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_halftime_tactic_desc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 3)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btn_row)

	var labels: PackedStringArray = [
		"Nefes (+%22)",
		"Baski (+Mom)",
		"Atesle (+Itibar)",
		"Kaptan Konusmasi!"
	]
	_halftime_btns.clear()
	for i in range(4):
		var b := Button.new()
		b.text = labels[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 5)
		if i == 0 or i == 3:
			_apply_fm_pixel_button(b, true, Vector4(4.0, 2.0, 4.0, 2.0))
		else:
			_apply_fm_pixel_button(b, false, Vector4(4.0, 2.0, 4.0, 2.0))
		if i == 3:
			b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36, 1.0))
			b.visible = false
		var cap_i: int = i
		b.pressed.connect(func() -> void:
			_halftime_panel.visible = false
			halftime_choice_selected.emit(cap_i)
		)
		btn_row.add_child(b)
		_halftime_btns.append(b)

func _sync_halftime_tactic_ui() -> void:
	for tid_v in _halftime_tactic_btns.keys():
		var tid: StringName = tid_v as StringName
		var tb: Button = _halftime_tactic_btns[tid] as Button
		if tb == null:
			continue
		if GameState.active_match_tactic == tid:
			_apply_fm_pixel_button(tb, true, Vector4(4.0, 2.0, 4.0, 2.0))
			tb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42, 1.0))
		else:
			_apply_fm_pixel_button(tb, false, Vector4(4.0, 2.0, 4.0, 2.0))
			tb.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
	if _halftime_tactic_desc_lbl != null:
		_halftime_tactic_desc_lbl.text = GameState.get_tactic_description(GameState.active_match_tactic)

func show_halftime_talk(home_g: int, away_g: int, rating: float, stamina_val: float, style_name: String, subbed_off: bool, is_captain: bool = false, bench_waiting: bool = false) -> void:
	if _halftime_panel == null:
		halftime_choice_selected.emit(0)
		return
	var coach_line: String = UniverseDB.generate_coach_talk({
		"phase": "halftime",
		"opponent": GameState.next_opponent_name,
		"coach_style": style_name,
		"tactic": GameState.get_tactic_display_name(),
		"tactic_id": GameState.active_match_tactic,
		"home_goals": home_g,
		"away_goals": away_g,
		"match_rating": rating,
		"stamina": roundi(stamina_val),
		"manager_trust": GameState.manager_trust,
		"subbed_off": subbed_off,
		"bench_waiting": bench_waiting,
		"bench_sub_in_min": _bench_sub_in_min,
		"is_captain": is_captain
	})
	var stats_foot: String = "Ilk Yari Puanin: %.1f  |  Enerji: %%%d  |  Tarz: %s" % [rating, roundi(stamina_val), style_name]
	_halftime_summary_lbl.text = "Hoca: \"%s\"\n%s" % [coach_line, stats_foot]
	_sync_halftime_tactic_ui()
	if _halftime_btns.size() >= 4:
		var locked_bench: bool = subbed_off or bench_waiting
		_halftime_btns[0].text = ("Isinmaya Gec (%d')" % _bench_sub_in_min) if bench_waiting else ("2. Yariya Gec" if subbed_off else "Nefes (+%22)")
		_halftime_btns[1].visible = not locked_bench
		_halftime_btns[2].visible = not locked_bench
		_halftime_btns[3].visible = is_captain and not locked_bench
		_halftime_btns[0].grab_focus()
	_halftime_panel.visible = true

func _build_full_time_card() -> void:
	full_time_panel.offset_left = -146.0
	full_time_panel.offset_top = -78.0
	full_time_panel.offset_right = 146.0
	full_time_panel.offset_bottom = 78.0
	var ft_vbox: VBoxContainer = ft_summary_label.get_parent() as VBoxContainer
	if ft_vbox == null:
		return
	ft_vbox.add_theme_constant_override("separation", 3)

	_ft_card_root = VBoxContainer.new()
	_ft_card_root.name = "FTCardRoot"
	_ft_card_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ft_card_root.add_theme_constant_override("separation", 3)
	_ft_card_root.visible = false
	ft_vbox.add_child(_ft_card_root)
	ft_vbox.move_child(_ft_card_root, ft_summary_label.get_index())

	# 1. Skor Bandı (Armalar + Skor)
	var score_bar := HBoxContainer.new()
	score_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	score_bar.add_theme_constant_override("separation", 5)
	_ft_card_root.add_child(score_bar)

	_ft_home_crest = TextureRect.new()
	_ft_home_crest.custom_minimum_size = Vector2(12.0, 12.0)
	_ft_home_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ft_home_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ft_home_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	score_bar.add_child(_ft_home_crest)

	_ft_score_lbl = Label.new()
	_ft_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ft_score_lbl.add_theme_font_size_override("font_size", 7)
	_ft_score_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	score_bar.add_child(_ft_score_lbl)

	_ft_away_crest = TextureRect.new()
	_ft_away_crest.custom_minimum_size = Vector2(12.0, 12.0)
	_ft_away_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ft_away_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ft_away_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	score_bar.add_child(_ft_away_crest)

	# 2. Maçın Adamı (MVP) Rozet Bandı
	_ft_mvp_panel = PanelContainer.new()
	PixelUITheme.apply_inset_panel(_ft_mvp_panel, Vector4(4.0, 2.0, 4.0, 2.0))
	_ft_card_root.add_child(_ft_mvp_panel)

	var mvp_hb := HBoxContainer.new()
	mvp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mvp_hb.add_theme_constant_override("separation", 4)
	_ft_mvp_panel.add_child(mvp_hb)

	_ft_mvp_star = TextureRect.new()
	_ft_mvp_star.custom_minimum_size = Vector2(10.0, 10.0)
	_ft_mvp_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ft_mvp_star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ft_mvp_star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(STAR_ICON_PATH):
		_ft_mvp_star.texture = load(STAR_ICON_PATH) as Texture2D
	mvp_hb.add_child(_ft_mvp_star)

	_ft_mvp_lbl = Label.new()
	_ft_mvp_lbl.add_theme_font_size_override("font_size", 5)
	_ft_mvp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mvp_hb.add_child(_ft_mvp_lbl)

	# 3. 2 Sütunlu Maç Karnesi (Sol: Saha İçi | Sağ: Kariyer & Kaynak)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 4)
	_ft_card_root.add_child(cols)

	var left_box := PanelContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(left_box, Vector4(4.0, 3.0, 4.0, 3.0))
	cols.add_child(left_box)

	_ft_left_rtl = RichTextLabel.new()
	_ft_left_rtl.bbcode_enabled = true
	_ft_left_rtl.scroll_active = false
	_ft_left_rtl.fit_content = false
	_ft_left_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ft_left_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ft_left_rtl.add_theme_font_size_override("normal_font_size", 5)
	_ft_left_rtl.add_theme_font_size_override("bold_font_size", 5)
	left_box.add_child(_ft_left_rtl)

	var right_box := PanelContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(right_box, Vector4(4.0, 3.0, 4.0, 3.0))
	cols.add_child(right_box)

	_ft_right_rtl = RichTextLabel.new()
	_ft_right_rtl.bbcode_enabled = true
	_ft_right_rtl.scroll_active = false
	_ft_right_rtl.fit_content = false
	_ft_right_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ft_right_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ft_right_rtl.add_theme_font_size_override("normal_font_size", 5)
	_ft_right_rtl.add_theme_font_size_override("bold_font_size", 5)
	right_box.add_child(_ft_right_rtl)

func show_full_time(summary_text: String) -> void:
	if _ft_card_root != null:
		_ft_card_root.visible = false
	ft_summary_label.visible = true
	ft_summary_label.text = summary_text
	full_time_panel.visible = true

func show_full_time_report(report: Dictionary) -> void:
	if _ft_card_root == null:
		show_full_time(GameState.last_match_summary)
		return
	ft_summary_label.visible = false
	_ft_card_root.visible = true

	var home_club: String = str(report.get("home_club", GameState.current_club_name))
	var away_club: String = str(report.get("away_club", "Rakip"))
	var hg: int = int(report.get("home_goals", 0))
	var ag: int = int(report.get("away_goals", 0))
	_ft_score_lbl.text = "%s  %d - %d  %s" % [home_club, hg, ag, away_club]

	var hc: Dictionary = GameState.get_club_crest_info(home_club)
	var hp: String = str(hc.get("path", ""))
	if ResourceLoader.exists(hp):
		_ft_home_crest.texture = load(hp) as Texture2D
		_ft_home_crest.self_modulate = hc.get("color", Color.WHITE) as Color
	var ac: Dictionary = GameState.get_club_crest_info(away_club)
	var ap: String = str(ac.get("path", ""))
	if ResourceLoader.exists(ap):
		_ft_away_crest.texture = load(ap) as Texture2D
		_ft_away_crest.self_modulate = ac.get("color", Color.WHITE) as Color

	var is_mvp: bool = bool(report.get("is_player_mvp", false))
	var mvp_name: String = str(report.get("mvp_name", ""))
	var mvp_club: String = str(report.get("mvp_club", ""))
	var mvp_rat: float = float(report.get("mvp_rating", 7.0))
	var mvp_bonus: int = int(report.get("mvp_bonus", 0))
	var mvp_cnt: int = int(report.get("season_mvp_count", GameState.season_mvp_count))
	if is_mvp:
		_ft_mvp_lbl.text = "MACIN ADAMI: SEN! (%.1f)  +%d TL  [Sezon MVP: %d]" % [mvp_rat, mvp_bonus, mvp_cnt]
		_ft_mvp_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30, 1.0))
		_ft_mvp_star.modulate = Color(1.0, 0.92, 0.25, 1.0)
	else:
		_ft_mvp_lbl.text = "MACIN ADAMI: %s (%s • %.1f)" % [mvp_name, mvp_club, mvp_rat]
		_ft_mvp_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96, 1.0))
		_ft_mvp_star.modulate = Color(0.70, 0.78, 0.88, 0.85)

	var rat: float = float(report.get("rating", 6.5))
	var rat_hex: String = "#ffe44d" if rat >= 8.0 else ("#5cff7a" if rat >= 7.0 else ("#7ce8ff" if rat >= 6.0 else "#ff6b6b"))
	var sub_min: int = int(report.get("subbed_off_minute", 0))
	var sub_txt: String = ("\n[color=#ff8a65]Cikti: %d' (Yorgun)[/color]" % sub_min) if sub_min > 0 else ""
	_ft_left_rtl.text = (
		"[color=#ffe66d][b]SAHA ICI KARNEN[/b][/color]\n"
		+ "Puan: [color=%s][b]%.1f / 10[/b][/color]\n"
		+ "Gol: [b]%d[/b]  |  Asist: [b]%d[/b]\n"
		+ "Pas: [b]%d[/b]  |  Kilit Pas: [b]%d[/b]\n"
		+ "Calim: [b]%d[/b]  |  Kapma: [b]%d[/b]\n"
		+ "Top Kaybi: %d\n"
		+ "[color=#7ce8ff]Krampon: %s[/color]%s"
	) % [
		rat_hex, rat,
		int(report.get("goals", 0)), int(report.get("assists", 0)),
		int(report.get("passes_completed", 0)), int(report.get("key_passes", 0)),
		int(report.get("dribbles", 0)), int(report.get("interceptions", 0)),
		int(report.get("turnovers", 0)),
		str(report.get("equipped_boots", "Standart")),
		sub_txt
	]

	var cash_tot: int = int(report.get("cash_total", 0))
	var trust_d: int = int(report.get("trust_delta", 0))
	var new_trust: int = int(report.get("new_trust", roundi(GameState.manager_trust)))
	var role_lbl: String = str(report.get("squad_role", GameState.get_squad_role_label()))
	var sharp_d: int = int(report.get("sharp_delta", 0))
	var stress_d: int = int(report.get("stress_delta", 0))
	var xp_val: int = int(report.get("xp_earned", 0))
	var growth_arr: Array = report.get("growth_notes", []) as Array
	var growth_txt: String = ", ".join(PackedStringArray(growth_arr)) if not growth_arr.is_empty() else "Saha tecrubesi"
	var t_col: String = "#5cff7a" if trust_d >= 0 else "#ff6b6b"
	var s_col: String = "#5cff7a" if stress_d <= 0 else "#ff8a65"
	_ft_right_rtl.text = (
		"[color=#7ce8ff][b]KARIYER & KAYNAK[/b][/color]\n"
		+ "Prim: [color=#5cff7a][b]+%d TL[/b][/color]\n"
		+ "Hoca: [color=%s]%%%d (%+d)[/color] [%s]\n"
		+ "Form: [b]%s[/b] (%+d) | Stres: [color=%s]%+d[/color]\n"
		+ "XP: [color=#ffe66d]+%d XP[/color] (Sv.%d)\n"
		+ "[color=#8ff5a8]Gelisim: %s[/color]"
	) % [
		cash_tot,
		t_col, new_trust, trust_d, role_lbl,
		str(report.get("form_arrow", GameState.get_form_arrow())), sharp_d, s_col, stress_d,
		xp_val, GameState.career_level,
		growth_txt
	]

	new_match_btn.text = "SEZON SONUNA GEC" if GameState.season_completed_pending else "KASABAYA DON"
	full_time_panel.visible = true
	new_match_btn.grab_focus()
