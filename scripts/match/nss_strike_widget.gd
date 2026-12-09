class_name NSSStrikeWidget
extends Control

# Büyük Piksel-Art NSS Topu (Fare imlecinin altında veya gamepad'de sağda!) + Salınan Güç Barı + Baskı Halkası + Rüzgar + Vole + Seri

var show_power_bar: bool = false
var power_is_pass: bool = false
var power_value: float = 0.0
var sweet_center: float = 0.74
var sweet_width: float = 0.18

var show_nss_ball: bool = false
var ball_center_pos: Vector2 = Vector2(256.0, 108.0)
var ball_reticle: Vector2 = Vector2.ZERO
var ball_safe_radius: float = 0.80
var ball_pressure_ratio: float = -1.0 # < 0 -> baskısız sakin nişan; 0..1 -> daralan baskı halkası
var ball_locked_power: float = 0.75
var ball_power_grade: String = "IYI"

var show_wind: bool = false
var wind_world_vec: Vector2 = Vector2.ZERO

var volley_prompt_active: bool = false
var volley_window_ratio: float = 0.0

var on_fire_streak: int = 0
var is_on_fire: bool = false
var coach_order_text: String = ""
var coach_order_done: bool = false

var goal_broadcast_active: bool = false
var goal_headline: String = ""
var goal_subline: String = ""
var goal_scoreline: String = ""
var goal_is_home: bool = true
var goal_flash_alpha: float = 0.0
var _goal_anim_t: float = 0.0

var _pulse_t: float = 0.0
var _font: Font = null

const BALL_RADIUS: float = 18.0
const NSS_BALL_BIG_PATH: String = "res://assets/sprites/match/nss_ball_big.png"
const NSS_RETICLE_PATH: String = "res://assets/sprites/match/nss_reticle.png"

var _big_ball_tex: Texture2D = null
var _reticle_tex: Texture2D = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = get_theme_default_font()
	if _font == null:
		_font = ThemeDB.fallback_font
	if ResourceLoader.exists(NSS_BALL_BIG_PATH):
		_big_ball_tex = load(NSS_BALL_BIG_PATH) as Texture2D
	if ResourceLoader.exists(NSS_RETICLE_PATH):
		_reticle_tex = load(NSS_RETICLE_PATH) as Texture2D

func _process(delta: float) -> void:
	if not visible:
		return
	var real_dt: float = delta / maxf(Engine.time_scale, 0.002)
	_pulse_t += real_dt * 6.5
	if goal_broadcast_active:
		_goal_anim_t += real_dt
		goal_flash_alpha = maxf(goal_flash_alpha - real_dt * 2.4, 0.0)
		queue_redraw()
		return
	if show_power_bar or show_nss_ball or show_wind or volley_prompt_active or is_on_fire or not coach_order_text.is_empty():
		queue_redraw()

func set_power_bar_state(active: bool, val: float, s_center: float, s_width: float, is_pass_mode: bool = false) -> void:
	show_power_bar = active
	power_value = clampf(val, 0.0, 1.0)
	sweet_center = clampf(s_center, 0.25, 0.88)
	sweet_width = clampf(s_width, 0.08, 0.36)
	power_is_pass = is_pass_mode
	queue_redraw()

func set_nss_ball_state(
	active: bool,
	center_vp: Vector2,
	reticle: Vector2,
	safe_rad: float,
	pressure_ratio: float,
	locked_pwr: float = 0.75,
	pwr_grade: String = "IYI"
) -> void:
	show_nss_ball = active
	ball_center_pos = center_vp
	ball_reticle = reticle
	ball_safe_radius = clampf(safe_rad, 0.62, 0.96)
	ball_pressure_ratio = pressure_ratio
	ball_locked_power = locked_pwr
	ball_power_grade = pwr_grade
	queue_redraw()

func set_wind_state(active: bool, world_wind: Vector2) -> void:
	show_wind = active
	wind_world_vec = world_wind
	queue_redraw()

func set_volley_prompt(active: bool, ratio: float) -> void:
	volley_prompt_active = active
	volley_window_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()

func set_streak_state(streak: int, fire_active: bool) -> void:
	on_fire_streak = streak
	is_on_fire = fire_active
	queue_redraw()

func set_coach_order(text: String, completed: bool = false) -> void:
	coach_order_text = text
	coach_order_done = completed
	queue_redraw()

func set_goal_broadcast(active: bool, headline: String = "", subline: String = "", scoreline: String = "", is_home_goal: bool = true) -> void:
	goal_broadcast_active = active
	goal_headline = headline
	goal_subline = subline
	goal_scoreline = scoreline
	goal_is_home = is_home_goal
	if active:
		goal_flash_alpha = 0.58 if is_home_goal else 0.25
		_goal_anim_t = 0.0
	else:
		goal_flash_alpha = 0.0
	queue_redraw()

func clear_transient_widgets() -> void:
	show_power_bar = false
	show_nss_ball = false
	volley_prompt_active = false
	goal_broadcast_active = false
	goal_flash_alpha = 0.0
	queue_redraw()

func _draw() -> void:
	if _font == null:
		_font = get_theme_default_font()

	if goal_broadcast_active:
		_draw_goal_broadcast()
		return

	if show_wind:
		_draw_wind_compass()
	if is_on_fire or on_fire_streak >= 2:
		_draw_streak_badge()
	if not coach_order_text.is_empty():
		_draw_coach_order_pill()
	if volley_prompt_active:
		_draw_volley_banner()
	if show_power_bar:
		_draw_oscillating_power_bar()
	if show_nss_ball:
		_draw_nss_ball_picker()

func _draw_wind_compass() -> void:
	var mag: float = wind_world_vec.length()
	var c := Vector2(296.0, 42.0)
	var r: float = 11.0
	draw_circle(c, r + 1.5, Color(0.05, 0.08, 0.13, 0.78))
	draw_arc(c, r, 0.0, TAU, 20, Color(0.55, 0.82, 0.98, 0.68), 1.0)

	if mag < 4.0:
		draw_circle(c, 2.0, Color(0.65, 0.85, 0.95, 0.85))
		_draw_micro_text(Vector2(c.x - 13.0, c.y + r + 8.0), "SAKIN", Color(0.76, 0.88, 0.96, 0.92), 5)
		return

	var scr_dir: Vector2 = wind_world_vec.rotated(-MatchCamera.active_camera_rotation).normalized()
	var p0: Vector2 = c - scr_dir * 6.0
	var p1: Vector2 = c + scr_dir * 7.0
	var wind_col: Color = Color(0.38, 0.92, 1.0, 0.95) if mag < 24.0 else Color(1.0, 0.72, 0.30, 0.98)
	draw_line(p0, p1, wind_col, 1.8)
	var perp: Vector2 = Vector2(-scr_dir.y, scr_dir.x)
	var tip_pts := PackedVector2Array([p1 + scr_dir * 2.5, p1 - scr_dir * 2.5 + perp * 2.8, p1 - scr_dir * 2.5 - perp * 2.8])
	draw_colored_polygon(tip_pts, wind_col)

	var lvl: int = clampi(roundi(mag / 9.0), 1, 5)
	_draw_micro_text(Vector2(c.x - 14.0, c.y + r + 8.0), "RZG %d" % lvl, wind_col, 5)

func _measure_pill_width(txt: String, font_sz: int, pad_x: float, min_w: float, max_w: float) -> float:
	var txt_w: float = float(txt.length()) * 3.2
	if _font != null:
		txt_w = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	return clampf(ceilf(txt_w) + pad_x * 2.0, min_w, max_w)

func _pill_text_baseline_y(box_y: float, box_h: float, font_sz: int) -> float:
	if _font == null:
		return box_y + box_h - 3.0
	var asc: float = _font.get_ascent(font_sz)
	var desc: float = _font.get_descent(font_sz)
	return box_y + roundf((box_h + asc - desc) * 0.5)

func _draw_streak_badge() -> void:
	var bx: float = 8.0
	var by: float = 30.0
	var pulse: float = 0.82 + absf(sin(_pulse_t * 1.4)) * 0.18
	var bg_col: Color = Color(0.28, 0.08, 0.04, 0.86) if is_on_fire else Color(0.10, 0.14, 0.22, 0.82)
	var rim_col: Color = Color(1.0, 0.56, 0.16, pulse) if is_on_fire else Color(0.45, 0.90, 1.0, 0.82)
	var txt: String = "ALEV ALDI! x%d" % on_fire_streak if is_on_fire else "SERI x%d" % on_fire_streak
	var pad_x: float = 4.0
	var box_h: float = 10.0
	var box_w: float = _measure_pill_width(txt, 5, pad_x, 28.0, 88.0)
	var rect := Rect2(Vector2(bx, by), Vector2(box_w, box_h))
	draw_rect(rect, bg_col, true)
	draw_rect(rect, rim_col, false, 1.0)
	_draw_micro_text(
		Vector2(bx + pad_x, _pill_text_baseline_y(by, box_h, 5)),
		txt,
		Color(1.0, 0.86, 0.32, 1.0) if is_on_fire else Color(0.76, 0.95, 1.0, 1.0),
		5
	)

func _draw_coach_order_pill() -> void:
	var bx: float = 8.0
	var by: float = 43.0 if (is_on_fire or on_fire_streak >= 2) else 30.0
	var pad_x: float = 4.0
	var box_h: float = 10.0
	var w: float = _measure_pill_width(coach_order_text, 5, pad_x, 42.0, 184.0)
	var rect := Rect2(Vector2(bx, by), Vector2(w, box_h))
	var bg: Color = Color(0.06, 0.24, 0.14, 0.88) if coach_order_done else Color(0.08, 0.11, 0.18, 0.84)
	var rim: Color = Color(0.35, 1.0, 0.58, 0.95) if coach_order_done else Color(1.0, 0.84, 0.30, 0.85)
	draw_rect(rect, bg, true)
	draw_rect(rect, rim, false, 1.0)
	var col: Color = Color(0.55, 1.0, 0.72, 1.0) if coach_order_done else Color(1.0, 0.94, 0.70, 1.0)
	_draw_micro_text(Vector2(bx + pad_x, _pill_text_baseline_y(by, box_h, 5)), coach_order_text, col, 5)

func _draw_volley_banner() -> void:
	var cx: float = 160.0
	var cy: float = 48.0
	var pulse: float = 0.75 + absf(sin(_pulse_t * 2.2)) * 0.25
	var rect := Rect2(Vector2(cx - 58.0, cy - 9.0), Vector2(116.0, 18.0))
	draw_rect(rect, Color(0.16, 0.10, 0.02, 0.92), true)
	draw_rect(rect, Color(1.0, 0.86, 0.22, pulse), false, 1.5)
	_draw_micro_text(Vector2(cx - 42.0, cy + 1.0), "VOLE / KAFA! [A]", Color(1.0, 0.94, 0.42, 1.0), 5)
	var bar_w: float = 108.0 * volley_window_ratio
	draw_rect(Rect2(Vector2(cx - 54.0, cy + 4.5), Vector2(bar_w, 2.5)), Color(1.0, 0.82, 0.20, 0.95), true)

func _draw_oscillating_power_bar() -> void:
	var bw: float = 104.0 if not power_is_pass else 84.0
	var bh: float = 9.0 if not power_is_pass else 7.0
	var bx: float = 160.0 - bw * 0.5
	var by: float = 140.0 if not power_is_pass else 143.0

	draw_rect(Rect2(Vector2(bx - 3.0, by - 11.0), Vector2(bw + 6.0, bh + 14.0)), Color(0.05, 0.07, 0.12, 0.86), true)
	draw_rect(Rect2(Vector2(bx - 3.0, by - 11.0), Vector2(bw + 6.0, bh + 14.0)), Color(0.45, 0.65, 0.88, 0.68), false, 1.0)

	var header: String = "PAS GUCU [BIRAK]" if power_is_pass else "GUCU KILITLE [A BIRAK]"
	var hdr_col: Color = Color(0.90, 0.95, 1.0, 0.96)
	if not power_is_pass:
		if GameState.stress >= 60.0:
			header = "GUC [STRES BASKISI!]"
			hdr_col = Color(1.0, 0.44, 0.36, 0.98)
		elif GameState.stress >= 20.0 and GameState.stress <= 45.0:
			header = "GUC [MAC ODAGI +]"
			hdr_col = Color(0.55, 1.0, 0.72, 0.96)
	_draw_micro_text(Vector2(bx, by - 3.0), header, hdr_col, 5)

	draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.14, 0.17, 0.24, 1.0), true)

	if power_is_pass:
		var fill_w: float = bw * power_value
		var p_col: Color = Color(0.32, 0.94, 1.0, 0.95) if power_value < 0.72 else Color(1.0, 0.84, 0.30, 0.98)
		draw_rect(Rect2(Vector2(bx, by), Vector2(fill_w, bh)), p_col, true)
		draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.85, 0.95, 1.0, 0.65), false, 1.0)
	else:
		var sw_min: float = clampf(sweet_center - sweet_width * 0.5, 0.05, 0.92)
		var sw_max: float = clampf(sweet_center + sweet_width * 0.5, sw_min + 0.06, 0.95)

		draw_rect(Rect2(Vector2(bx, by), Vector2(bw * sw_min, bh)), Color(0.84, 0.64, 0.20, 0.60), true)
		draw_rect(Rect2(Vector2(bx + bw * sw_min, by), Vector2(bw * (sw_max - sw_min), bh)), Color(0.22, 0.92, 0.44, 0.88), true)
		var mid_x: float = bx + bw * sweet_center
		draw_line(Vector2(mid_x, by), Vector2(mid_x, by + bh), Color(1.0, 0.98, 0.55, 0.95), 1.4)
		draw_rect(Rect2(Vector2(bx + bw * sw_max, by), Vector2(bw * (1.0 - sw_max), bh)), Color(0.95, 0.24, 0.22, 0.84), true)

		var nx: float = bx + bw * power_value
		draw_rect(Rect2(Vector2(nx - 1.5, by - 1.5), Vector2(3.0, bh + 3.0)), Color(1.0, 1.0, 1.0, 1.0), true)
		draw_rect(Rect2(Vector2(nx - 1.5, by - 1.5), Vector2(3.0, bh + 3.0)), Color(0.08, 0.10, 0.16, 0.95), false, 0.9)

func _draw_nss_ball_picker() -> void:
	var c: Vector2 = ball_center_pos
	var r: float = BALL_RADIUS

	# 1. Şık yarı saydam dairesel halka (sahayı kocaman siyah kutuyla kapatmaz!)
	draw_circle(c, r + 6.5, Color(0.04, 0.07, 0.12, 0.64))
	var outer_rim: Color = Color(1.0, 0.86, 0.26, 0.85) if ball_power_grade == "MUKEMMEL" else Color(0.50, 0.80, 1.0, 0.62)
	draw_arc(c, r + 6.5, 0.0, TAU, 32, outer_rim, 1.0)

	# Üst mini etiket: Kilitlenen güç
	var grade_col: Color = Color(0.35, 1.0, 0.55, 1.0) if ball_power_grade == "MUKEMMEL" else (Color(1.0, 0.36, 0.32, 1.0) if ball_power_grade == "TASIRDI" else Color(1.0, 0.88, 0.42, 1.0))
	var top_pill := Rect2(Vector2(c.x - 32.0, c.y - r - 17.0), Vector2(64.0, 10.0))
	draw_rect(top_pill, Color(0.05, 0.08, 0.13, 0.86), true)
	_draw_micro_text(Vector2(c.x - 28.0, c.y - r - 9.5), "GUC: %s" % ball_power_grade, grade_col, 5)

	# 2. Yalnızca savunmacı yakındayken daralan Dinamik Baskı Halkası
	if ball_pressure_ratio >= 0.0:
		var p_ratio: float = clampf(ball_pressure_ratio, 0.0, 1.0)
		var ring_col: Color = Color(0.30, 0.98, 0.55, 0.92)
		if p_ratio < 0.35:
			ring_col = Color(1.0, 0.24, 0.22, 0.75 + absf(sin(_pulse_t * 2.8)) * 0.25)
		elif p_ratio < 0.65:
			ring_col = Color(1.0, 0.80, 0.24, 0.94)
		draw_arc(c, r + 3.5, -PI * 0.5, -PI * 0.5 + TAU * p_ratio, 32, ring_col, 2.2)

	# 3. Büyük Piksel-Art Futbol Topu!
	var safe_px: float = r * ball_safe_radius
	if _big_ball_tex != null:
		draw_circle(c, r + 1.0, Color(0.90, 0.24, 0.22, 0.34))
		var b_sz: Vector2 = _big_ball_tex.get_size()
		draw_texture(_big_ball_tex, (c - b_sz * 0.5).round())
		draw_arc(c, safe_px, 0.0, TAU, 28, Color(1.0, 0.35, 0.30, 0.65), 1.0)
	else:
		draw_circle(c, r, Color(0.90, 0.24, 0.22, 0.94))
		draw_circle(c, safe_px, Color(0.95, 0.96, 0.93, 1.0))
		draw_circle(c + Vector2(3.5, 4.0), safe_px * 0.82, Color(0.84, 0.86, 0.84, 0.38))
		draw_circle(c + Vector2(-6.0, -6.5), safe_px * 0.32, Color(1.0, 1.0, 1.0, 0.55))

		# Klasik beşgen yamalar
		_draw_pentagon(c, 5.8, Color(0.15, 0.17, 0.24, 0.88))
		for i in 5:
			var ang: float = -PI * 0.5 + float(i) * (TAU / 5.0)
			var p_pos: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r * 0.63)
			_draw_pentagon(p_pos, 4.2, Color(0.16, 0.19, 0.26, 0.72))
			draw_line(c + Vector2(cos(ang), sin(ang)) * 5.2, p_pos - Vector2(cos(ang), sin(ang)) * 3.4, Color(0.24, 0.27, 0.34, 0.45), 1.0)

		draw_arc(c, safe_px, 0.0, TAU, 28, Color(1.0, 0.35, 0.30, 0.72), 1.0)
		draw_arc(c, r, 0.0, TAU, 32, Color(0.12, 0.15, 0.22, 1.0), 1.4)

	# Alt aşırtma yayı
	draw_arc(c, r * 0.54, PI * 0.24, PI * 0.76, 12, Color(0.22, 0.82, 1.0, 0.78), 1.4)

	# 4. Canlı Vuruş Nişangâhı
	var ret_px: Vector2 = c + ball_reticle * r
	var is_danger: bool = ball_reticle.length() > ball_safe_radius
	if _reticle_tex != null:
		var r_sz: Vector2 = _reticle_tex.get_size()
		var r_mod: Color = Color(1.0, 0.42, 0.36, 1.0) if is_danger else Color.WHITE
		if is_danger:
			var warn_r: float = 6.5 + absf(sin(_pulse_t * 2.4)) * 1.5
			draw_arc(ret_px, warn_r, 0.0, TAU, 16, Color(1.0, 0.22, 0.20, 0.72), 1.1)
		draw_texture(_reticle_tex, (ret_px - r_sz * 0.5).round(), r_mod)
	else:
		var ret_col: Color = Color(1.0, 0.22, 0.20, 1.0) if is_danger else Color(0.12, 0.98, 0.48, 1.0)
		draw_circle(ret_px, 4.0, Color(0.05, 0.07, 0.10, 0.68))
		draw_arc(ret_px, 4.0, 0.0, TAU, 16, ret_col, 1.4)
		draw_line(ret_px + Vector2(-6.0, 0.0), ret_px + Vector2(6.0, 0.0), ret_col, 1.1)
		draw_line(ret_px + Vector2(0.0, -6.0), ret_px + Vector2(0.0, 6.0), ret_col, 1.1)
		draw_circle(ret_px, 1.4, Color(1.0, 0.98, 0.55, 1.0))

	# 5. Alt anlık vuruş tipi etiketi + iptal ipucu
	var kick_desc: String = _describe_reticle(ball_reticle, is_danger)
	var desc_col: Color = Color(1.0, 0.36, 0.30, 1.0) if is_danger else Color(0.94, 0.98, 1.0, 0.98)
	var bot_pill := Rect2(Vector2(c.x - 40.0, c.y + r + 8.0), Vector2(80.0, 11.0))
	draw_rect(bot_pill, Color(0.05, 0.08, 0.13, 0.86), true)
	_draw_micro_text(Vector2(c.x - 36.0, c.y + r + 15.5), kick_desc, desc_col, 5)

func _describe_reticle(ret: Vector2, is_danger: bool) -> String:
	if is_danger:
		return "KENAR! ISKA RISKI!"
	var has_lob: bool = ret.y > 0.24
	var has_curl: bool = absf(ret.x) > 0.26
	if has_lob and has_curl:
		return "FALSOLU ASIRTMA!"
	if has_lob:
		return "ASIRTMA [VUR]"
	if ret.x < -0.26:
		return "SAGA FALSO ->"
	if ret.x > 0.26:
		return "<- SOLA FALSO"
	if ret.y < -0.25:
		return "YERDEN MERMI!"
	return "ZIMBA SUT [A]"

func _draw_pentagon(center: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 5:
		var a: float = -PI * 0.5 + float(i) * (TAU / 5.0)
		pts.append(center + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)

func _draw_goal_broadcast() -> void:
	# 1. Anlık stadyum flaş patlaması!
	if goal_flash_alpha > 0.01:
		var fl_col: Color = Color(1.0, 0.94, 0.45, goal_flash_alpha) if goal_is_home else Color(1.0, 0.28, 0.25, goal_flash_alpha)
		draw_rect(Rect2(Vector2.ZERO, Vector2(320.0, 180.0)), fl_col, true)

	# 2. Üst Yayın Gol Bandı (y = 26..64 — alt HUD barıyla ASLA çakışmaz, sahadaki sevinç koşusunu açık bırakır!)
	var slide_in: float = clampf(_goal_anim_t / 0.22, 0.0, 1.0)
	slide_in = 1.0 - pow(1.0 - slide_in, 3.0)
	var by: float = lerpf(-38.0, 26.0, slide_in)
	var pulse: float = 0.84 + absf(sin(_goal_anim_t * 9.0)) * 0.16

	var accent: Color = Color(1.0, 0.86, 0.22, pulse) if goal_is_home else Color(1.0, 0.34, 0.30, pulse)
	var team_strip: Color = Color(0.14, 0.56, 0.96, 0.95) if goal_is_home else Color(0.88, 0.24, 0.24, 0.95)

	draw_rect(Rect2(Vector2(14.0, by), Vector2(292.0, 36.0)), Color(0.05, 0.07, 0.12, 0.88), true)
	draw_rect(Rect2(Vector2(14.0, by), Vector2(6.0, 36.0)), team_strip, true)
	draw_rect(Rect2(Vector2(300.0, by), Vector2(6.0, 36.0)), team_strip, true)
	draw_rect(Rect2(Vector2(14.0, by), Vector2(292.0, 36.0)), accent, false, 1.4)

	_draw_centered_text(Vector2(160.0, by + 13.0), goal_headline, accent, 10)
	_draw_centered_text(Vector2(160.0, by + 23.0), goal_subline, Color(0.95, 0.98, 1.0, 1.0), 5)
	_draw_centered_text(Vector2(160.0, by + 32.0), goal_scoreline, Color(0.62, 0.96, 0.72, 0.96) if goal_is_home else Color(1.0, 0.76, 0.72, 0.96), 5)

func _draw_centered_text(center_pos: Vector2, txt: String, col: Color, sz: int) -> void:
	if _font == null:
		return
	var text_w: float = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(center_pos.x - text_w * 0.5, center_pos.y)
	draw_string(_font, p + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.0, 0.0, 0.0, 0.85))
	draw_string(_font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _draw_micro_text(pos: Vector2, txt: String, col: Color, sz: int = 5) -> void:
	if _font == null:
		return
	draw_string(_font, pos + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.0, 0.0, 0.0, 0.82))
	draw_string(_font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
