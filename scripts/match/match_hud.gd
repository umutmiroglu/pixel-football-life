class_name MatchHUD
extends CanvasLayer

signal sim_speed_requested(speed_mult: float)
signal debug_stat_changed(stat_key: StringName, new_value: int)
signal debug_style_cycle_requested()
signal debug_position_cycle_requested()
signal debug_appearance_randomize_requested()
signal tutorial_closed()

@onready var top_panel: ColorRect = %TopPanel
@onready var bottom_panel: ColorRect = %BottomPanel
@onready var score_label: Label = %ScoreLabel
@onready var clock_label: Label = %ClockLabel
@onready var speed_label: Label = %SpeedLabel
@onready var rating_label: Label = %RatingLabel
@onready var coach_label: Label = %CoachLabel
@onready var commentary_label: Label = %CommentaryLabel
@onready var turn_vignette: Control = %TurnVignette
@onready var bottom_action_bar: HBoxContainer = %BottomActionBar
@onready var power_bar: ProgressBar = %PowerBar
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var spin_label: Label = %SpinLabel
@onready var lob_label: Label = %LobLabel
@onready var controls_hint: Label = %ControlsHint
@onready var banner_label: Label = %BannerLabel

@onready var debug_panel: PanelContainer = %DebugPanel
@onready var pos_slider: HSlider = %PosSlider
@onready var pos_val: Label = %PosVal
@onready var trust_slider: HSlider = %TrustSlider
@onready var trust_val: Label = %TrustVal
@onready var mark_slider: HSlider = %MarkSlider
@onready var mark_val: Label = %MarkVal
@onready var stam_slider: HSlider = %StamSlider
@onready var stam_val: Label = %StamVal
@onready var style_button: Button = %StyleButton
@onready var position_button: Button = %PositionButton
@onready var appearance_button: Button = %AppearanceButton

const HEART_ICON_PATH: String = "res://assets/sprites/icons/hud/heart_full.png"
const PES_CONTROLS_HINT_BALL: String = "Oklar:Kos | X:Pas W:Ara D:Orta | A:Sut (Q+A:Asirt C+A:Falso) | C:Calim E:Hiz"
const PES_CONTROLS_HINT_OFFBALL: String = "Savunma: [X] Rakibe Git [A] Mudahale [E] Hiz | Hucum: [X/Q/Space] Pas Iste"

var _banner_tween: Tween = null
var _hud_heart_icon: TextureRect = null
var _home_crest_icon: TextureRect = null
var _away_crest_icon: TextureRect = null
var _hud_effort_lbl: Label = null
var _hud_heart_pulse_t: float = 0.0
var _hud_stam_val: float = 100.0
var nss_widget: NSSStrikeWidget = null
var _tutorial_backdrop: ColorRect = null
var _tutorial_close_btn: Button = null

func _ready() -> void:
	power_bar.min_value = 0.0
	power_bar.max_value = 100.0
	power_bar.value = 0.0
	# Yeni salınan güç barı & NSS Topu sahada çizildiği için eski çift güç/spin barını gizle!
	power_bar.visible = false
	spin_label.visible = false
	stamina_bar.min_value = 0.0
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	banner_label.modulate.a = 0.0
	turn_vignette.visible = false
	bottom_action_bar.visible = false
	debug_panel.visible = false

	# Alt aksiyon barında StaminaBar'ın soluna kalp assetini ve efor rozetini yerleştir!
	if ResourceLoader.exists(HEART_ICON_PATH):
		_hud_heart_icon = TextureRect.new()
		_hud_heart_icon.texture = load(HEART_ICON_PATH) as Texture2D
		_hud_heart_icon.custom_minimum_size = Vector2(9.0, 9.0)
		_hud_heart_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hud_heart_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hud_heart_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_hud_heart_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom_action_bar.add_child(_hud_heart_icon)
		bottom_action_bar.move_child(_hud_heart_icon, 0)

	_hud_effort_lbl = Label.new()
	_hud_effort_lbl.name = "EffortLabel"
	_hud_effort_lbl.text = "[NOR]"
	_hud_effort_lbl.add_theme_font_size_override("font_size", 5)
	_hud_effort_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.42, 1.0))
	_hud_effort_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hud_effort_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_effort_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_effort_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_action_bar.add_child(_hud_effort_lbl)
	bottom_action_bar.move_child(_hud_effort_lbl, stamina_bar.get_index() + 1)

	lob_label.add_theme_font_size_override("font_size", 5)
	lob_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lob_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lob_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 5)
	controls_hint.clip_text = true
	controls_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_apply_stamina_bar_style(Color(0.3, 0.95, 0.45, 1.0))

	# Üst skorboard'da iki takımın yanına kulüp armalarını ekle!
	_build_scoreboard_crests()

	# Büyük Piksel-Art NSS Topu + Salınan Bar + Rüzgar + Sıcak Seri + Hoca Görevi katmanı!
	var root_ctrl: Control = get_node_or_null("RootControl") as Control
	if root_ctrl != null:
		nss_widget = NSSStrikeWidget.new()
		nss_widget.name = "NSSStrikeWidget"
		nss_widget.visible = false
		root_ctrl.add_child(nss_widget)
		if banner_label != null and banner_label.get_parent() == root_ctrl:
			root_ctrl.move_child(nss_widget, banner_label.get_index())
		_build_match_tutorial_overlay(root_ctrl)

	pos_slider.value_changed.connect(_on_pos_slider_changed)
	trust_slider.value_changed.connect(_on_trust_slider_changed)
	mark_slider.value_changed.connect(_on_mark_slider_changed)
	stam_slider.value_changed.connect(_on_stam_slider_changed)
	style_button.pressed.connect(_on_style_button_pressed)
	position_button.pressed.connect(_on_position_button_pressed)
	appearance_button.pressed.connect(_on_appearance_button_pressed)

func _process(delta: float) -> void:
	if _hud_heart_icon == null or not bottom_action_bar.visible:
		return
	var real_dt: float = delta / maxf(Engine.time_scale, 0.01)
	if _hud_stam_val <= 22.0:
		_hud_heart_pulse_t += real_dt * 9.0
		_hud_heart_icon.modulate = Color(1.0, 0.24, 0.24, 0.55 + absf(sin(_hud_heart_pulse_t)) * 0.45)
	elif _hud_stam_val <= 45.0:
		_hud_heart_icon.modulate = Color(1.0, 0.80, 0.30, 1.0)
	else:
		_hud_heart_icon.modulate = Color.WHITE

func on_effort_mode_changed(mode_idx: int) -> void:
	if _hud_effort_lbl == null:
		return
	match mode_idx:
		0:
			_hud_effort_lbl.text = "[EKO]"
			_hud_effort_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.72, 1.0))
		2:
			_hud_effort_lbl.text = "[YUK]"
			_hud_effort_lbl.add_theme_color_override("font_color", Color(1.0, 0.46, 0.34, 1.0))
		_:
			_hud_effort_lbl.text = "[NOR]"
			_hud_effort_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40, 1.0))

func toggle_debug_panel() -> void:
	if not OS.is_debug_build():
		debug_panel.visible = false
		return
	debug_panel.visible = not debug_panel.visible

func set_action_hud_visible(vis: bool) -> void:
	top_panel.visible = vis
	bottom_panel.visible = vis
	if nss_widget != null:
		nss_widget.visible = vis
		if not vis:
			nss_widget.clear_transient_widgets()
	if not vis:
		turn_vignette.visible = false
		bottom_action_bar.visible = false
		clear_banner()

func clear_banner() -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	if banner_label != null:
		banner_label.modulate.a = 0.0

func on_power_bar_updated(active: bool, val: float, sweet_center: float, sweet_width: float, is_pass_mode: bool) -> void:
	if nss_widget != null:
		nss_widget.set_power_bar_state(active, val, sweet_center, sweet_width, is_pass_mode)

func on_nss_ball_updated(active: bool, center_vp: Vector2, reticle: Vector2, safe_rad: float, pressure_ratio: float, locked_pwr: float, pwr_grade: String) -> void:
	if nss_widget != null:
		nss_widget.set_nss_ball_state(active, center_vp, reticle, safe_rad, pressure_ratio, locked_pwr, pwr_grade)

func on_wind_updated(active: bool, world_wind: Vector2) -> void:
	if nss_widget != null:
		nss_widget.set_wind_state(active, world_wind)

func on_volley_prompt_updated(active: bool, ratio: float) -> void:
	if nss_widget != null:
		nss_widget.set_volley_prompt(active, ratio)

func on_streak_updated(streak: int, is_fire: bool) -> void:
	if nss_widget != null:
		nss_widget.set_streak_state(streak, is_fire)

func on_coach_order_updated(order_text: String, done: bool) -> void:
	if nss_widget != null:
		nss_widget.set_coach_order(order_text, done)

func on_goal_broadcast_updated(active: bool, headline: String = "", subline: String = "", scoreline: String = "", is_home_goal: bool = true) -> void:
	if nss_widget != null:
		nss_widget.set_goal_broadcast(active, headline, subline, scoreline, is_home_goal)

func sync_debug_values(positioning: int, trust: int, opp_marking: int, start_stamina: int, style_name: String, pos_code: String) -> void:
	pos_slider.set_value_no_signal(positioning)
	pos_val.text = str(positioning)
	trust_slider.set_value_no_signal(trust)
	trust_val.text = str(trust)
	mark_slider.set_value_no_signal(opp_marking)
	mark_val.text = str(opp_marking)
	stam_slider.set_value_no_signal(start_stamina)
	stam_val.text = str(start_stamina)
	style_button.text = "Hoca: %s" % style_name
	position_button.text = "Mevki: %s" % pos_code

func on_match_state_changed(state_name: String, is_player_turn: bool, has_ball: bool, custom_hint: String = "") -> void:
	turn_vignette.visible = is_player_turn
	bottom_action_bar.visible = is_player_turn
	if is_player_turn:
		if not custom_hint.is_empty():
			controls_hint.text = custom_hint
		elif has_ball:
			controls_hint.text = PES_CONTROLS_HINT_BALL
		else:
			controls_hint.text = PES_CONTROLS_HINT_OFFBALL
	else:
		controls_hint.text = "[1/2/3] Hiz | [H] Rehber | %s" % state_name

func on_clock_updated(minute: int, sim_speed: float) -> void:
	clock_label.text = "%02d'" % minute
	speed_label.text = "[%.0fx]" % sim_speed

func _build_scoreboard_crests() -> void:
	var header_row: HBoxContainer = score_label.get_parent() as HBoxContainer
	if header_row == null:
		return
	_home_crest_icon = TextureRect.new()
	_home_crest_icon.custom_minimum_size = Vector2(10.0, 10.0)
	_home_crest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_crest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_home_crest_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_home_crest_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_home_crest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_home_crest_icon)
	header_row.move_child(_home_crest_icon, score_label.get_index())

	_away_crest_icon = TextureRect.new()
	_away_crest_icon.custom_minimum_size = Vector2(10.0, 10.0)
	_away_crest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_away_crest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_away_crest_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_away_crest_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_away_crest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_away_crest_icon)
	header_row.move_child(_away_crest_icon, score_label.get_index() + 1)
	_refresh_scoreboard_crests()

func _refresh_scoreboard_crests() -> void:
	if _home_crest_icon != null:
		var hc: Dictionary = GameState.get_club_crest_info(GameState.current_club_name)
		var hp: String = str(hc.get("path", ""))
		if ResourceLoader.exists(hp):
			_home_crest_icon.texture = load(hp) as Texture2D
			_home_crest_icon.self_modulate = hc.get("color", Color.WHITE) as Color
			_home_crest_icon.visible = true
		else:
			_home_crest_icon.visible = false
	if _away_crest_icon != null:
		var ac: Dictionary = GameState.get_club_crest_info(GameState.next_opponent_name)
		var ap: String = str(ac.get("path", ""))
		if ResourceLoader.exists(ap):
			_away_crest_icon.texture = load(ap) as Texture2D
			_away_crest_icon.self_modulate = ac.get("color", Color.WHITE) as Color
			_away_crest_icon.visible = true
		else:
			_away_crest_icon.visible = false

func on_score_changed(home_goals: int, away_goals: int) -> void:
	score_label.text = "%s %d - %d %s" % [GameState.current_club_name, home_goals, away_goals, GameState.next_opponent_name]
	_refresh_scoreboard_crests()

func on_ratings_updated(match_rating: float, manager_trust: float, style_name: String) -> void:
	rating_label.text = "PUAN: %.1f" % match_rating
	if match_rating >= 7.5:
		rating_label.modulate = Color(0.3, 1.0, 0.45, 1.0)
	elif match_rating < 5.5:
		rating_label.modulate = Color(1.0, 0.42, 0.35, 1.0)
	else:
		rating_label.modulate = Color(1.0, 0.92, 0.55, 1.0)

	coach_label.text = "%s: %%%d" % [style_name, roundi(manager_trust)]
	style_button.text = "Hoca Tarzi: %s" % style_name
	if manager_trust >= 70.0:
		coach_label.modulate = Color(0.45, 0.92, 1.0, 1.0)
	elif manager_trust < 45.0:
		coach_label.modulate = Color(1.0, 0.38, 0.32, 1.0)
	else:
		coach_label.modulate = Color(0.92, 0.92, 0.95, 1.0)

func on_commentary_logged(minute_str: String, text: String, highlight_color: Color) -> void:
	commentary_label.text = "%s  %s" % [minute_str, text]
	commentary_label.modulate = highlight_color

func on_shot_metrics_changed(power_ratio: float, spin_ratio: float, is_charging: bool, is_lob: bool) -> void:
	power_bar.value = power_ratio * 100.0
	var spin_pct: int = roundi(spin_ratio * 100.0)
	if spin_pct < -5:
		spin_label.text = "<<%d%%" % absi(spin_pct)
		spin_label.modulate = Color(0.45, 0.85, 1.0, 1.0)
	elif spin_pct > 5:
		spin_label.text = "%d%%>>" % spin_pct
		spin_label.modulate = Color(1.0, 0.65, 0.35, 1.0)
	else:
		spin_label.text = "DUZ"
		spin_label.modulate = Color(0.85, 0.88, 0.92, 1.0)

	if is_lob:
		lob_label.text = "[HAVADAN]"
		lob_label.modulate = Color(0.4, 0.98, 1.0, 1.0)
	else:
		lob_label.text = "[YERDEN]"
		lob_label.modulate = Color(0.7, 0.78, 0.82, 0.85)

	if is_charging:
		power_bar.modulate = Color(1.0, 0.85, 0.25, 1.0).lerp(Color(1.0, 0.25, 0.2, 1.0), power_ratio)
	else:
		power_bar.modulate = Color(0.3, 0.85, 0.5, 1.0)

func _apply_stamina_bar_style(fill_col: Color) -> void:
	if stamina_bar == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.09, 0.15, 0.96)
	bg.border_color = Color(0.28, 0.38, 0.52, 0.90)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.25)
	fg.set_border_width_all(1)
	fg.set_corner_radius_all(0)
	stamina_bar.add_theme_stylebox_override("background", bg)
	stamina_bar.add_theme_stylebox_override("fill", fg)
	stamina_bar.modulate = Color.WHITE

func on_stamina_changed(cur: float, _max_val: float) -> void:
	_hud_stam_val = cur
	stamina_bar.value = cur
	if cur >= 50.0:
		_apply_stamina_bar_style(Color(0.3, 0.95, 0.45, 1.0))
	elif cur >= 25.0:
		_apply_stamina_bar_style(Color(1.0, 0.82, 0.25, 1.0))
	else:
		_apply_stamina_bar_style(Color(1.0, 0.3, 0.25, 1.0))

func show_banner(message: String, color: Color, hold_time: float = 0.85) -> void:
	banner_label.text = message
	banner_label.modulate = color
	banner_label.modulate.a = 1.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_interval(hold_time)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.30)

func _on_pos_slider_changed(val: float) -> void:
	var iv: int = roundi(val)
	pos_val.text = str(iv)
	debug_stat_changed.emit(&"positioning", iv)

func _on_trust_slider_changed(val: float) -> void:
	var iv: int = roundi(val)
	trust_val.text = str(iv)
	debug_stat_changed.emit(&"team_trust", iv)

func _on_mark_slider_changed(val: float) -> void:
	var iv: int = roundi(val)
	mark_val.text = str(iv)
	debug_stat_changed.emit(&"opp_marking", iv)

func _on_stam_slider_changed(val: float) -> void:
	var iv: int = roundi(val)
	stam_val.text = str(iv)
	debug_stat_changed.emit(&"start_stamina", iv)

func _on_style_button_pressed() -> void:
	debug_style_cycle_requested.emit()

func _on_position_button_pressed() -> void:
	debug_position_cycle_requested.emit()

func _on_appearance_button_pressed() -> void:
	debug_appearance_randomize_requested.emit()

func _build_match_tutorial_overlay(root_ctrl: Control) -> void:
	_tutorial_backdrop = ColorRect.new()
	_tutorial_backdrop.name = "MatchTutorialOverlay"
	_tutorial_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_backdrop.color = Color(0.03, 0.06, 0.11, 0.84)
	_tutorial_backdrop.visible = false
	_tutorial_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_tutorial_backdrop.z_index = 40
	root_ctrl.add_child(_tutorial_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(292.0, 148.0)
	PixelUITheme.apply_modern_panel(card, "panel", Vector4(8.0, 6.0, 8.0, 6.0))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var title := Label.new()
	title.text = "MAC REHBERI  —  SAHAYA CIKMADAN ONCE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 7)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	vb.add_child(title)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)

	var left_box := PanelContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(left_box, Vector4(5.0, 4.0, 5.0, 4.0))
	cols.add_child(left_box)
	var left_rtl := RichTextLabel.new()
	left_rtl.bbcode_enabled = true
	left_rtl.fit_content = false
	left_rtl.scroll_active = false
	left_rtl.add_theme_font_size_override("normal_font_size", 5)
	left_rtl.text = (
		"[color=#66e8ff]HAREKET & PAS[/color]\n"
		+ "[color=#ffe066][Oklar][/color] Kos / Yon\n"
		+ "[color=#ffe066][E][/color] Sprint (Hizlanma)\n"
		+ "[color=#ffe066][X][/color] Kisa Pas / Savunmada Pres\n"
		+ "[color=#ffe066][W][/color] Ara Pasi  |  [color=#ffe066][D][/color] Orta/Uzun\n"
		+ "[color=#ffe066][C][/color] Tek Tik: Calim  |  Basili: Falso\n"
		+ "[color=#88f0a4]Topsuz:[/color] [X/Q/Space] Pas Iste"
	)
	left_box.add_child(left_rtl)

	var right_box := PanelContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(right_box, Vector4(5.0, 4.0, 5.0, 4.0))
	cols.add_child(right_box)
	var right_rtl := RichTextLabel.new()
	right_rtl.bbcode_enabled = true
	right_rtl.fit_content = false
	right_rtl.scroll_active = false
	right_rtl.add_theme_font_size_override("normal_font_size", 5)
	right_rtl.text = (
		"[color=#ffcf66]SUT, OFSAYT & TAKTIK[/color]\n"
		+ "[color=#ffe066][A][/color] Sut / Savunmada Mudahale\n"
		+ "[color=#ffe066][Q+A][/color] Asirtma  |  [color=#ffe066][C+A][/color] Falsolu\n"
		+ "[color=#ff7b61]OFSAYT:[/color] Son savunmacidan\n"
		+ "once kosarsan bayrak kalkar!\n"
		+ "[color=#ffe066][V][/color] Efor  |  [color=#ffe066][1/2/3][/color] Sim Hizi\n"
		+ "[color=#ffe066][H][/color] Bu rehberi istedigin an ac"
	)
	right_box.add_child(right_rtl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(footer)

	_tutorial_close_btn = Button.new()
	_tutorial_close_btn.text = "[E / SPACE] Anladim, Maca Basla!"
	_tutorial_close_btn.add_theme_font_size_override("font_size", 6)
	PixelUITheme.apply_primary_button(_tutorial_close_btn, Vector4(8.0, 3.0, 8.0, 3.0))
	_tutorial_close_btn.pressed.connect(hide_match_tutorial)
	footer.add_child(_tutorial_close_btn)

func show_match_tutorial() -> void:
	if _tutorial_backdrop == null:
		return
	_tutorial_backdrop.visible = true
	if _tutorial_close_btn != null:
		_tutorial_close_btn.grab_focus()

func hide_match_tutorial() -> void:
	if _tutorial_backdrop == null or not _tutorial_backdrop.visible:
		return
	_tutorial_backdrop.visible = false
	SoundFX.play_confirm()
	tutorial_closed.emit()

func is_tutorial_open() -> bool:
	return _tutorial_backdrop != null and _tutorial_backdrop.visible
