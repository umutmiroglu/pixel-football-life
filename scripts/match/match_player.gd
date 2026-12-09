class_name MatchPlayer
extends CharacterBody2D

signal aim_mode_changed(is_aiming: bool)
signal shot_metrics_changed(power_ratio: float, spin_ratio: float, is_charging: bool, is_lob: bool)
signal power_bar_updated(active: bool, val: float, sweet_center: float, sweet_width: float, is_pass_mode: bool)
signal nss_ball_updated(active: bool, center_vp: Vector2, reticle: Vector2, safe_rad: float, pressure_ratio: float, locked_pwr: float, pwr_grade: String)
signal nss_stage_changed(in_ball_contact: bool)
signal volley_prompt_updated(active: bool, ratio: float)
signal strike_quality_reported(quality: StringName)
signal foul_drawn(fouler: AIFootballer, foul_pos: Vector2, is_penalty: bool)
signal celebration_emote_triggered(kind: StringName, world_pos: Vector2)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal stamina_depleted()
signal action_executed(kind: StringName, direction: Vector2, power_ratio: float, spin_ratio: float, target_mate: Node2D)
signal feint_executed(beat_defender: bool, is_perfect_timing: bool, defender: AIFootballer)
signal defensive_tackle_succeeded(victim: AIFootballer)
signal pass_called()

enum StrikeStage {
	NONE,
	PES_CHARGE,    # Akan oyunda klasik PES ayak altı güç barı (A=Şut, S=Kısa Pas, W=Ara Pası, D=Orta/Uzun)
	POWER_OSC,     # Duran topta (Frikik/Korner/Penaltı) salınan tatlı nokta güç barı!
	BALL_CONTACT   # Duran topta Büyük Piksel-Art NSS Topu üzerinde falso/aşırtma noktası seçimi!
}

enum PesAction {
	NONE,
	SHOOT,
	PASS_SHORT,
	PASS_THROUGH,
	CROSS_LONG
}

const SWEET_CENTER: float = 0.74
const FEINT_COOLDOWN_MAX: float = 1.15

@export var stats: FootballerStats = FootballerStats.new()
@export var pickup_radius: float = 15.5

@onready var aim_line: Line2D = $AimLine
@onready var pass_preview_line: Line2D = $PassPreviewLine
@onready var facing_indicator: Polygon2D = $FacingIndicator
@onready var turn_ring: Line2D = $TurnRing
@onready var number_label: Label = $NumberLabel
@onready var char_visual: ProceduralCharacter = $ProceduralCharacter

var appearance: CharacterAppearance = null
var home_position: Vector2 = Vector2(-20.0, 0.0)
var ball: SoccerBall = null
var teammates: Array[AIFootballer] = []
var opponents: Array[AIFootballer] = []

var is_manual_control: bool = false
var is_set_piece_mode: bool = false
var is_penalty_mode: bool = false
var facing_dir: Vector2 = Vector2.RIGHT
var is_aim_mode: bool = false
var is_charging_shot: bool = false
var is_lob_mode: bool = false
var is_on_fire: bool = false
var shot_power_ratio: float = 0.0
var shot_spin_ratio: float = 0.0
var strike_stage: StrikeStage = StrikeStage.NONE

# PES 2021 Ağır Oyun & Güç Barı Durumları
var _active_pes_action: PesAction = PesAction.NONE
var _pes_power: float = 0.0
var _pes_bar_bg: Line2D = null
var _pes_bar_fill: Line2D = null
var _is_sprinting: bool = false

# Duran Top Büyük NSS Topu Durumları
var _set_piece_aim_angle: float = 0.0
var _power_osc_dir: float = 1.0
var _locked_aim_dir: Vector2 = Vector2.RIGHT
var _locked_power_ratio: float = 0.74
var _locked_power_grade: String = "IYI"
var _nss_reticle: Vector2 = Vector2.ZERO
var _nss_ball_center: Vector2 = Vector2(256.0, 106.0)
var _using_mouse_set_piece: bool = false

# Vole / Kafa + Çalım + Top Kapma
var _volley_timer: float = 0.0
var _volley_max_timer: float = 0.38
var _volley_expired_for_ball: bool = false
var _volley_ring: Line2D = null
var _fire_ring: Line2D = null
var _fire_pulse_t: float = 0.0
var _selected_teammate: AIFootballer = null
var _selected_lane_safety: int = 0
var _def_lunge_timer: float = 0.0
var _def_lunge_dir: Vector2 = Vector2.RIGHT

var max_stamina: float = 100.0
var current_stamina: float = 100.0
var effort_drain_mult: float = 1.0
var effort_speed_mult: float = 1.0
var match_stress: float = 28.0
var sharpness_speed_mult: float = 1.0
var tape_study_active: bool = false
var equipped_boots: StringName = &""
var _stress_pulse_t: float = 0.0
var _nss_contact_timer: float = 0.0
var _nss_contact_limit: float = 0.0
var _stamina_depleted_emitted: bool = false
var _stamina_emit_accum: float = 0.0

var _feint_fake_timer: float = 0.0
var _feint_burst_timer: float = 0.0
var _feint_cooldown: float = 0.0
var _feint_fake_dir: Vector2 = Vector2.RIGHT
var _feint_cut_dir: Vector2 = Vector2.RIGHT
var _feint_trail: Line2D = null
var _feint_ring_fx: Line2D = null
var _feint_cd_bar: Line2D = null
var _through_marker: Line2D = null
var _press_lock_line: Line2D = null
var _scale_tween: Tween = null

# Etkileşimli PES Gol Sevinci Durumları (A=Kayma, X=Siuu/Zıplama, D=Tribüne Selam!)
var _celebrating: bool = false
var _celebrate_is_scorer: bool = false
var _celebrate_target: Node2D = null
var _celebrate_corner: Vector2 = Vector2(436.0, 200.0)
var _celebrate_t: float = 0.0
var _celebrate_user_moved: bool = false
var _celebrate_auto_slid: bool = false
var _celebrate_move_kind: StringName = &"" # &"" | &"slide" | &"siuu" | &"heart"
var _celebrate_move_timer: float = 0.0
var _celebrate_jump_y: float = 0.0
var _celebrate_jump_vy: float = 0.0
var _slide_trail_pts: PackedVector2Array = PackedVector2Array()
var _pending_feint_press: bool = false
var _pending_tackle_press: bool = false
var _pending_celebrate_emote: StringName = &""
var _c_hold_timer: float = 0.0
var _c_used_for_shot: bool = false
var _press_bump_accum: float = 0.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 3
	add_to_group("player")
	add_to_group("footballers")
	add_to_group("team_0")
	aim_line.top_level = true
	aim_line.visible = false
	pass_preview_line.top_level = true
	pass_preview_line.visible = false
	turn_ring.visible = false

	if number_label != null:
		number_label.pivot_offset = number_label.size * 0.5
		_update_number_label_pose()

	if appearance == null:
		appearance = CharacterAppearance.create_random(Color(0.14, 0.84, 0.98, 1.0), Color(0.95, 0.97, 1.0, 1.0), 1010)
	if char_visual != null:
		char_visual.apply_appearance(appearance)

	_feint_trail = Line2D.new()
	_feint_trail.top_level = true
	_feint_trail.width = 4.0
	_feint_trail.default_color = Color(0.55, 0.98, 1.0, 0.72)
	_feint_trail.visible = false
	add_child(_feint_trail)

	_feint_ring_fx = Line2D.new()
	_feint_ring_fx.top_level = true
	_feint_ring_fx.width = 1.8
	_feint_ring_fx.default_color = Color(0.4, 1.0, 0.85, 0.85)
	_feint_ring_fx.visible = false
	add_child(_feint_ring_fx)

	_feint_cd_bar = Line2D.new()
	_feint_cd_bar.width = 1.8
	_feint_cd_bar.default_color = Color(0.35, 0.95, 1.0, 0.85)
	add_child(_feint_cd_bar)

	# Klasik PES Ayak Altı Güç Barı (Yeşil -> Sarı -> Kırmızı!)
	_pes_bar_bg = Line2D.new()
	_pes_bar_bg.width = 3.6
	_pes_bar_bg.default_color = Color(0.05, 0.08, 0.12, 0.88)
	_pes_bar_bg.z_index = 9
	_pes_bar_bg.visible = false
	add_child(_pes_bar_bg)

	_pes_bar_fill = Line2D.new()
	_pes_bar_fill.width = 2.4
	_pes_bar_fill.default_color = Color(0.28, 0.96, 0.45, 0.98)
	_pes_bar_fill.z_index = 10
	_pes_bar_fill.visible = false
	add_child(_pes_bar_fill)

	_through_marker = Line2D.new()
	_through_marker.top_level = true
	_through_marker.width = 1.6
	_through_marker.default_color = Color(0.35, 1.0, 0.65, 0.82)
	_through_marker.visible = false
	add_child(_through_marker)

	_press_lock_line = Line2D.new()
	_press_lock_line.top_level = true
	_press_lock_line.width = 1.5
	_press_lock_line.default_color = Color(1.0, 0.68, 0.24, 0.68)
	_press_lock_line.visible = false
	add_child(_press_lock_line)

	_volley_ring = Line2D.new()
	_volley_ring.width = 2.0
	_volley_ring.default_color = Color(1.0, 0.88, 0.22, 0.92)
	_volley_ring.visible = false
	add_child(_volley_ring)

	_fire_ring = Line2D.new()
	_fire_ring.width = 2.2
	_fire_ring.default_color = Color(1.0, 0.48, 0.14, 0.88)
	_fire_ring.visible = false
	add_child(_fire_ring)

func setup_match_context(
	target_ball: SoccerBall,
	home_pos: Vector2,
	p_stats: FootballerStats,
	p_teammates: Array[AIFootballer],
	p_opponents: Array[AIFootballer]
) -> void:
	ball = target_ball
	home_position = home_pos
	stats = p_stats
	teammates = p_teammates
	opponents = p_opponents
	global_position = home_position
	_update_shirt_number_for_position()
	reset_physics_interpolation()
	if not ball.owner_changed.is_connected(_on_ball_owner_changed):
		ball.owner_changed.connect(_on_ball_owner_changed)

func randomize_appearance() -> void:
	appearance = CharacterAppearance.create_random(Color(0.14, 0.84, 0.98, 1.0), Color(0.95, 0.97, 1.0, 1.0))
	if char_visual != null:
		char_visual.apply_appearance(appearance)

func clear_scenario_references() -> void:
	_clear_teammate_highlight()
	_celebrate_target = null
	teammates.clear()
	opponents.clear()
	if pass_preview_line != null:
		pass_preview_line.visible = false
	if _press_lock_line != null:
		_press_lock_line.visible = false

func _update_shirt_number_for_position() -> void:
	if number_label == null or stats == null:
		return
	number_label.text = str(ScenarioGenerator.get_player_shirt_number(stats))

func set_match_stamina(start_val: float, max_val: float = 100.0) -> void:
	max_stamina = clampf(max_val, 30.0, 100.0)
	current_stamina = clampf(start_val, 0.0, max_stamina)
	_stamina_depleted_emitted = (current_stamina <= 0.0)
	stamina_changed.emit(current_stamina, max_stamina)

func set_effort_multipliers(drain_mult: float, speed_mult: float) -> void:
	effort_drain_mult = drain_mult
	effort_speed_mult = speed_mult

func set_match_mental_state(stress_val: float, sharp_mult: float, tape_bonus: bool) -> void:
	match_stress = clampf(stress_val, 0.0, 100.0)
	sharpness_speed_mult = clampf(sharp_mult, 0.90, 1.08)
	tape_study_active = tape_bonus

func set_equipped_boots(boot_id: StringName) -> void:
	equipped_boots = boot_id

func _get_boot_shot_speed_mult() -> float:
	return 1.12 if equipped_boots == &"boots_power" else 1.0

func _get_boot_curve_mult() -> float:
	return 1.22 if equipped_boots == &"boots_curve" else 1.0

func _get_effective_nss_safe_radius() -> float:
	var base_r: float = stats.get_nss_safe_radius(is_on_fire)
	if equipped_boots == &"boots_curve":
		base_r += 0.10
	return clampf(base_r, 0.64, 0.94)

func _get_stress_overdrive() -> float:
	return clampf((match_stress - 60.0) / 40.0, 0.0, 1.0)

func _get_stress_bar_speed_mult() -> float:
	return lerpf(1.0, 1.35, _get_stress_overdrive())

func _get_effective_sweet_width() -> float:
	var sw: float = stats.get_sweet_spot_width(get_fatigue_multiplier(), is_on_fire)
	if equipped_boots == &"boots_power":
		sw += 0.04
	if match_stress >= 20.0 and match_stress <= 45.0:
		sw += 0.03
	elif match_stress >= 60.0:
		sw -= lerpf(0.02, 0.06, _get_stress_overdrive())
	return clampf(sw, 0.08, 0.36)

func _get_stress_reticle_tremor() -> Vector2:
	if match_stress < 60.0:
		return Vector2.ZERO
	var amp: float = lerpf(0.045, 0.135, _get_stress_overdrive())
	return Vector2(sin(_stress_pulse_t * 9.5) * amp, cos(_stress_pulse_t * 13.0) * amp * 0.85)

func set_on_fire(active: bool) -> void:
	is_on_fire = active
	if _fire_ring != null:
		_fire_ring.visible = active

func start_goal_celebration(is_scorer: bool, scorer_target: Node2D = null) -> void:
	_celebrating = true
	_celebrate_is_scorer = is_scorer
	_celebrate_target = scorer_target
	_celebrate_t = 0.0
	_celebrate_user_moved = false
	_celebrate_auto_slid = false
	_celebrate_move_kind = &""
	_celebrate_move_timer = 0.0
	_celebrate_jump_y = 0.0
	_celebrate_jump_vy = 0.0
	_slide_trail_pts.clear()
	_pending_celebrate_emote = &""
	_pending_feint_press = false
	_pending_tackle_press = false
	_active_pes_action = PesAction.NONE
	_hide_pes_under_bar()
	_cancel_shot_and_aim()
	collision_mask = 0 # Gol sevincinde direk/ag/duvar veya oyunculara takilmasin!
	var corner_x: float = clampf(global_position.x + 68.0, 265.0, 392.0)
	var corner_y: float = 178.0 if global_position.y >= 0.0 else -178.0
	_celebrate_corner = Vector2(corner_x, corner_y)
	_play_squash_pop(Vector2(1.22, 0.82))

func stop_goal_celebration() -> void:
	_celebrating = false
	_celebrate_target = null
	_celebrate_t = 0.0
	_celebrate_move_kind = &""
	_celebrate_move_timer = 0.0
	_celebrate_jump_y = 0.0
	_celebrate_jump_vy = 0.0
	_slide_trail_pts.clear()
	_pending_celebrate_emote = &""
	_pending_feint_press = false
	collision_mask = 3
	scale = Vector2.ONE
	if char_visual != null:
		char_visual.position = Vector2.ZERO
	if _feint_trail != null:
		_feint_trail.visible = false

func is_in_nss_ball_contact() -> bool:
	return strike_stage == StrikeStage.BALL_CONTACT

func get_aim_look_vector() -> Vector2:
	if is_set_piece_mode:
		return Vector2.from_angle(_set_piece_aim_angle) * 56.0
	return facing_dir * 42.0

func drain_sim_stamina(amount: float) -> void:
	if _stamina_depleted_emitted:
		return
	var actual: float = amount * stats.get_stamina_drain_multiplier() * effort_drain_mult
	current_stamina = maxf(current_stamina - actual, 0.0)
	stamina_changed.emit(current_stamina, max_stamina)
	if current_stamina <= 0.0 and not _stamina_depleted_emitted:
		_stamina_depleted_emitted = true
		stamina_depleted.emit()

func get_fatigue_multiplier() -> float:
	var ratio: float = current_stamina / 100.0
	if ratio >= 0.40:
		return 1.0
	return lerpf(0.72, 1.0, clampf(ratio / 0.40, 0.0, 1.0))

func get_fatigue_aim_jitter_rad() -> float:
	var ratio: float = current_stamina / 100.0
	if ratio >= 0.40:
		return 0.0
	return lerpf(0.11, 0.0, clampf(ratio / 0.40, 0.0, 1.0))

func set_manual_control(enabled: bool) -> void:
	is_manual_control = enabled
	turn_ring.visible = enabled
	_feint_cd_bar.visible = enabled
	if not enabled:
		_clear_teammate_highlight()
		_cancel_shot_and_aim()

func has_ball() -> bool:
	return ball != null and is_instance_valid(ball.holder) and ball.holder == self

func is_in_opponent_penalty_box() -> bool:
	return global_position.x >= 355.0 and absf(global_position.y) <= 112.0

func configure_set_piece(enabled: bool, start_lob: bool = false, penalty_only: bool = false) -> void:
	is_set_piece_mode = enabled
	is_penalty_mode = penalty_only
	is_lob_mode = start_lob
	_using_mouse_set_piece = false
	var to_goal: Vector2 = (Vector2(TacticsHelper.PITCH_HALF_W, 0.0) - global_position).normalized()
	if to_goal.length_squared() < 0.01:
		to_goal = Vector2.RIGHT
	_set_piece_aim_angle = to_goal.angle()
	facing_dir = to_goal
	shot_metrics_changed.emit(shot_power_ratio, shot_spin_ratio, is_charging_shot, is_lob_mode)

func reset_to_home() -> void:
	global_position = home_position
	velocity = Vector2.ZERO
	_feint_fake_timer = 0.0
	_feint_burst_timer = 0.0
	_feint_cooldown = 0.0
	_def_lunge_timer = 0.0
	is_set_piece_mode = false
	is_penalty_mode = false
	is_lob_mode = false
	_active_pes_action = PesAction.NONE
	_pes_power = 0.0
	_pending_tackle_press = false
	_pending_feint_press = false
	_c_hold_timer = 0.0
	_c_used_for_shot = false
	_press_bump_accum = 0.0
	stop_goal_celebration()
	if _press_lock_line != null:
		_press_lock_line.visible = false
	if _feint_trail != null:
		_feint_trail.visible = false
	if _feint_ring_fx != null:
		_feint_ring_fx.visible = false
	_hide_pes_under_bar()
	_cancel_shot_and_aim()
	_clear_teammate_highlight()
	reset_physics_interpolation()

func _get_pes_world_move_input() -> Vector2:
	# Ok tuşları + Gamepad Sol Analog / D-Pad -> Aktif kamera açısına tam uyumlu dünya hareketi!
	var screen_in: Vector2 = Input.get_vector("pes_move_left", "pes_move_right", "pes_move_up", "pes_move_down")
	if screen_in == Vector2.ZERO:
		return Vector2.ZERO
	return screen_in.rotated(MatchCamera.active_camera_rotation)

func _unhandled_input(event: InputEvent) -> void:
	if is_set_piece_mode and event is InputEventMouseMotion:
		_using_mouse_set_piece = true

func _process(delta: float) -> void:
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	if number_label != null:
		_update_number_label_pose()

	if is_on_fire and _fire_ring != null:
		_fire_pulse_t += real_dt * 11.0
		var fr: float = 13.5 + sin(_fire_pulse_t) * 1.5
		var f_pts := PackedVector2Array()
		for i in 17:
			var ang: float = (float(i) / 16.0) * TAU
			f_pts.append(Vector2(cos(ang), sin(ang)) * fr)
		_fire_ring.points = f_pts
		_fire_ring.default_color = Color(1.0, 0.44 + absf(sin(_fire_pulse_t * 0.7)) * 0.34, 0.12, 0.88)
		_fire_ring.visible = is_manual_control

	if _feint_fake_timer > 0.0:
		_feint_fake_timer = maxf(_feint_fake_timer - real_dt, 0.0)
		if _feint_fake_timer <= 0.0:
			_trigger_feint_phase_2_cut()

	if _feint_burst_timer > 0.0:
		_feint_burst_timer = maxf(_feint_burst_timer - real_dt, 0.0)
		var alpha: float = clampf(_feint_burst_timer / 0.26, 0.0, 1.0)
		if _feint_trail != null and not _celebrating:
			_feint_trail.default_color.a = alpha * 0.72
			if _feint_burst_timer <= 0.0:
				_feint_trail.visible = false
		if _feint_ring_fx != null:
			_feint_ring_fx.default_color.a = alpha * 0.85
			if _feint_burst_timer <= 0.0:
				_feint_ring_fx.visible = false

	if _feint_cooldown > 0.0:
		_feint_cooldown = maxf(_feint_cooldown - real_dt, 0.0)
	if _def_lunge_timer > 0.0:
		_def_lunge_timer = maxf(_def_lunge_timer - real_dt, 0.0)
		if _feint_ring_fx != null:
			_feint_ring_fx.default_color.a = clampf(_def_lunge_timer / 0.24, 0.0, 1.0) * 0.85
			if _def_lunge_timer <= 0.0:
				_feint_ring_fx.visible = false

	_update_feint_cd_bar()

	if _celebrating and _celebrate_is_scorer and _celebrate_move_kind == &"":
		if Input.is_action_just_pressed("pes_shoot"):
			_pending_celebrate_emote = &"slide"
		elif Input.is_action_just_pressed("pes_pass_short"):
			_pending_celebrate_emote = &"siuu"
		elif Input.is_action_just_pressed("pes_cross_long"):
			_pending_celebrate_emote = &"heart"

	if is_manual_control:
		if has_ball():
			_pending_tackle_press = false
			if _press_lock_line != null:
				_press_lock_line.visible = false
			_clear_volley_prompt()
			if is_set_piece_mode:
				# Duran toplarda (Frikik / Korner / Penaltı) sakin NSS Topu akışı!
				_c_hold_timer = 0.0
				_c_used_for_shot = false
				_set_aim_mode(true)
				_handle_set_piece_nss_controls(real_dt)
			else:
				# C basılı + A = Falsolu Plase Şut; C tek kısa bas-bırak = Vücut Çalımı (asla istem dışı çalım yapmaz!)
				if Input.is_action_pressed("pes_finesse_feint"):
					_c_hold_timer += real_dt
					if _active_pes_action == PesAction.SHOOT or Input.is_action_pressed("pes_shoot"):
						_c_used_for_shot = true
				elif Input.is_action_just_released("pes_finesse_feint"):
					if not _c_used_for_shot and _c_hold_timer <= 0.30 and _active_pes_action == PesAction.NONE:
						_pending_feint_press = true
					_c_hold_timer = 0.0
					_c_used_for_shot = false
				else:
					_c_hold_timer = 0.0
					_c_used_for_shot = false
				# Akan oyunda kesintisiz, ağır ve oturaklı PES 2021 kontrolleri!
				_set_aim_mode(false)
				_handle_open_play_pes_controls(real_dt)
		else:
			_c_hold_timer = 0.0
			_c_used_for_shot = false
			_pending_feint_press = false
			if is_aim_mode or is_charging_shot or strike_stage != StrikeStage.NONE:
				_cancel_shot_and_aim()
			_hide_pes_under_bar()
			_clear_teammate_highlight()
			pass_preview_line.visible = false
			_process_volley_opportunity(real_dt)
			if _is_teammate_in_possession():
				# Takım arkadaşımızdayken X, Q veya SPACE ile pas iste!
				if Input.is_action_just_pressed("pes_pass_short") or Input.is_action_just_pressed("pes_chip_mod") or Input.is_action_just_pressed("call_for_pass"):
					_request_pass_from_teammates()
			elif _volley_timer <= 0.0:
				# Savunmada / sahipsiz topta A = Müdahale (Top Kapma Hamlesi)!
				if Input.is_action_just_pressed("pes_shoot"):
					_pending_tackle_press = true
	else:
		_clear_volley_prompt()
		_hide_pes_under_bar()
		if _press_lock_line != null:
			_press_lock_line.visible = false
		if is_aim_mode or is_charging_shot or strike_stage != StrikeStage.NONE:
			_cancel_shot_and_aim()

	_update_visual_facing()
	if char_visual != null:
		if _celebrating and _celebrate_move_kind == &"slide":
			# Diz üstü kayarken bacak yürüme animasyonunu durdur!
			char_visual.update_locomotion(Vector2.ZERO, facing_dir, delta, MatchCamera.active_camera_rotation)
		else:
			char_visual.update_locomotion(velocity, facing_dir, delta, MatchCamera.active_camera_rotation)

func _physics_process(delta: float) -> void:
	if ball == null:
		return

	if _celebrating:
		_run_interactive_goal_celebration(delta)
		return

	if is_manual_control:
		_run_pes_heavy_movement(delta)

	_check_ball_pickup()

# ==============================================================================
# 1. ETKİLEŞİMLİ PES GOL SEVİNCİ (Oklarla Koş, A=Kayma, S=Siuu, D=Tribüne Selam!)
# ==============================================================================
func _run_interactive_goal_celebration(delta: float) -> void:
	var real_dt: float = clampf(delta / maxf(Engine.time_scale, 0.01), 0.0, 0.05)
	_celebrate_t += real_dt

	# Dikey zıplama fiziği (Siuu / sevinç sıçrayışı)
	if _celebrate_jump_y < 0.0 or _celebrate_jump_vy < 0.0:
		_celebrate_jump_vy += 320.0 * real_dt
		_celebrate_jump_y += _celebrate_jump_vy * real_dt
		if _celebrate_jump_y >= 0.0:
			_celebrate_jump_y = 0.0
			_celebrate_jump_vy = 0.0
	if char_visual != null:
		var up_axis: Vector2 = Vector2(0.0, -1.0).rotated(MatchCamera.active_camera_rotation)
		char_visual.position = up_axis * (-_celebrate_jump_y)

	if _celebrate_move_timer > 0.0:
		_celebrate_move_timer = maxf(_celebrate_move_timer - real_dt, 0.0)
		if _celebrate_move_timer <= 0.0:
			_celebrate_move_kind = &""
			scale = Vector2.ONE

	if _celebrate_is_scorer:
		# A=Diz Üstü Kayma, X=Siuu Zıplaması, D=Tribüne Selam/Kalp!
		if _celebrate_move_kind == &"":
			if _pending_celebrate_emote == &"slide" or Input.is_action_just_pressed("pes_shoot"):
				_pending_celebrate_emote = &""
				_celebrate_auto_slid = true
				_start_celebrate_slide()
			elif _pending_celebrate_emote == &"siuu" or Input.is_action_just_pressed("pes_pass_short"):
				_pending_celebrate_emote = &""
				_celebrate_auto_slid = true
				_start_celebrate_siuu()
			elif _pending_celebrate_emote == &"heart" or Input.is_action_just_pressed("pes_cross_long"):
				_pending_celebrate_emote = &""
				_celebrate_auto_slid = true
				_start_celebrate_heart()

		if _celebrate_move_kind == &"slide":
			var slide_rat: float = clampf(_celebrate_move_timer / 0.95, 0.0, 1.0)
			velocity = facing_dir * (108.0 * slide_rat * slide_rat)
			scale = Vector2(1.22, 0.78)
			if _feint_trail != null:
				_slide_trail_pts.append(global_position + Vector2(0.0, 4.0))
				if _slide_trail_pts.size() > 20:
					_slide_trail_pts.remove_at(0)
				_feint_trail.points = _slide_trail_pts
				_feint_trail.width = 4.0
				_feint_trail.default_color = Color(0.78, 0.96, 0.58, 0.65)
				_feint_trail.visible = (_slide_trail_pts.size() >= 2)
		else:
			var user_in: Vector2 = _get_pes_world_move_input()
			if user_in != Vector2.ZERO:
				_celebrate_user_moved = true
				facing_dir = facing_dir.slerp(user_in.normalized(), clampf(10.0 * real_dt, 0.0, 1.0)).normalized()
				velocity = user_in.normalized() * 112.0
			elif not _celebrate_user_moved:
				# Dokunmazsan otomatik koseye dogru kosup tek sefer diz ustu kayar!
				var to_c: Vector2 = _celebrate_corner - global_position
				if not _celebrate_auto_slid and _celebrate_t < 0.85 and to_c.length() > 26.0:
					facing_dir = to_c.normalized()
					velocity = facing_dir * 116.0
				elif not _celebrate_auto_slid and (_celebrate_t >= 0.85 or to_c.length() <= 26.0):
					_celebrate_auto_slid = true
					_start_celebrate_slide()
				else:
					velocity = velocity.move_toward(Vector2.ZERO, 420.0 * real_dt)
			else:
				velocity = velocity.move_toward(Vector2.ZERO, 480.0 * real_dt)
	else:
		# Asist / takım arkadaşının golünde golcüye koşup zıpla!
		var goal_spot: Vector2 = _celebrate_target.global_position if is_instance_valid(_celebrate_target) else _celebrate_corner
		var to_sc: Vector2 = goal_spot - global_position
		if to_sc.length() > 22.0:
			facing_dir = to_sc.normalized()
			velocity = facing_dir * 112.0
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 480.0 * real_dt)
			if _celebrate_jump_y == 0.0 and randf() < 0.06:
				_celebrate_jump_vy = -95.0
	# Hit-stop time_scale'den etkilenmeden puruzsuz ve saha sinirlari icinde hareket et!
	global_position += velocity * real_dt
	global_position.x = clampf(global_position.x, -420.0, 415.0)
	global_position.y = clampf(global_position.y, -218.0, 218.0)

func _start_celebrate_slide() -> void:
	_celebrate_move_kind = &"slide"
	_celebrate_move_timer = 0.95
	_slide_trail_pts.clear()
	celebration_emote_triggered.emit(&"slide", global_position)

func _start_celebrate_siuu() -> void:
	_celebrate_move_kind = &"siuu"
	_celebrate_move_timer = 0.75
	_celebrate_jump_vy = -132.0
	_play_squash_pop(Vector2(0.82, 1.32))
	celebration_emote_triggered.emit(&"siuu", global_position)

func _start_celebrate_heart() -> void:
	_celebrate_move_kind = &"heart"
	_celebrate_move_timer = 0.72
	_celebrate_jump_vy = -85.0
	_play_squash_pop(Vector2(1.22, 1.18))
	celebration_emote_triggered.emit(&"heart", global_position)

# ==============================================================================
# 2. PES 2021 AĞIR & OTURAKLI HAREKET FİZİĞİ (Oklar + E Hız + C Çalım + Savunma: X Rakibe Git, A Müdahale)
# ==============================================================================
func _run_pes_heavy_movement(delta: float) -> void:
	if is_set_piece_mode and has_ball():
		velocity = Vector2.ZERO
		if _press_lock_line != null:
			_press_lock_line.visible = false
		return

	var input_dir: Vector2 = _get_pes_world_move_input()
	_is_sprinting = Input.is_action_pressed("pes_sprint") and current_stamina > 4.0

	# Hücumda C tek bas-bırak -> Vücut Çalımı!
	if _pending_feint_press and has_ball():
		_pending_feint_press = false
		if _active_pes_action == PesAction.NONE and _feint_cooldown <= 0.0 and current_stamina >= 6.0:
			_start_two_stage_feint(input_dir)
	else:
		_pending_feint_press = false

	# Savunmada A -> Müdahale (Top Kapma Hamlesi)!
	if _pending_tackle_press and not has_ball():
		_pending_tackle_press = false
		if _feint_cooldown <= 0.0 and current_stamina >= 4.0:
			_trigger_defensive_lunge(input_dir)
	else:
		_pending_tackle_press = false

	# Savunmada X basılı tut -> Rakibe Doğru Gider (Klasik PES Otomatik Pres / Takip)!
	var is_pes_pressing: bool = false
	var effective_dir: Vector2 = input_dir
	if not has_ball() and Input.is_action_pressed("pes_pass_short") and (_is_opponent_in_possession() or not is_instance_valid(ball.holder)):
		is_pes_pressing = true
		var chase_pt: Vector2 = ball.global_position
		if is_instance_valid(ball.holder) and ball.holder is AIFootballer:
			var opp_c := ball.holder as AIFootballer
			chase_pt = ball.global_position + opp_c.velocity * 0.14
		var to_target: Vector2 = chase_pt - global_position
		if to_target.length() > 5.0:
			var auto_dir: Vector2 = to_target.normalized()
			effective_dir = (auto_dir * 0.76 + input_dir.normalized() * 0.24).normalized() if input_dir != Vector2.ZERO else auto_dir
		if _press_lock_line != null:
			_press_lock_line.points = PackedVector2Array([global_position, ball.global_position])
			_press_lock_line.default_color = Color(1.0, 0.42, 0.24, 0.80) if _is_sprinting else Color(1.0, 0.78, 0.28, 0.65)
			_press_lock_line.visible = true
		# Dibine kadar baskı yaparsan omuz omuza topu sökebilirsin (A müdahale çok daha hızlı söker!)
		if _is_opponent_in_possession() and global_position.distance_to(ball.global_position) <= 15.0:
			_press_bump_accum += delta
			if _press_bump_accum >= 0.24:
				_press_bump_accum = 0.0
				_try_steal_from_opponent_carrier(16.5)
		else:
			_press_bump_accum = 0.0
	else:
		_press_bump_accum = 0.0
		if _press_lock_line != null:
			_press_lock_line.visible = false

	var fatigue_mult: float = get_fatigue_multiplier()
	var jockey_factor: float = 1.0
	if has_ball() and _feint_burst_timer <= 0.0:
		var nearest_opp_dist: float = _distance_to_nearest_field_opponent()
		if nearest_opp_dist < 24.0:
			jockey_factor = lerpf(0.74, 1.0, clampf((nearest_opp_dist - 12.0) / 12.0, 0.0, 1.0))

	if _def_lunge_timer > 0.0 and not has_ball():
		var lunge_spd: float = stats.get_move_speed() * 1.54 * fatigue_mult
		velocity = velocity.move_toward(_def_lunge_dir * lunge_spd, 1950.0 * delta)
		facing_dir = _def_lunge_dir
		_try_steal_from_opponent_carrier(29.0)
	elif _feint_fake_timer > 0.0:
		velocity = velocity.move_toward(_feint_fake_dir * 38.0, 900.0 * delta)
		facing_dir = _feint_fake_dir
	elif _feint_burst_timer > 0.0:
		var burst_spd: float = stats.get_dribble_speed() * 1.48 * fatigue_mult
		velocity = velocity.move_toward(_feint_cut_dir * burst_spd, 1650.0 * delta)
		facing_dir = _feint_cut_dir
		if has_ball():
			ball.update_dribble_facing(_feint_cut_dir)
	elif effective_dir != Vector2.ZERO:
		# PES 2021 Ağırlık Hissi: Hız (E) basılıyken daha ağır dönüş + yüksek hız; bırakınca sıkı yakın kontrol!
		var turn_rate: float = 5.6 if _is_sprinting else (12.5 if is_pes_pressing else 11.2)
		facing_dir = facing_dir.slerp(effective_dir.normalized(), clampf(turn_rate * delta, 0.0, 1.0)).normalized()
		if has_ball():
			ball.update_dribble_facing(facing_dir)

		var base_spd: float = 0.0
		if has_ball():
			var finesse_close: float = 0.86 if Input.is_action_pressed("pes_finesse_feint") else 1.0
			base_spd = stats.get_dribble_speed() * (1.14 if _is_sprinting else 0.82) * finesse_close
		else:
			var press_boost: float = 1.08 if is_pes_pressing else 1.0
			base_spd = stats.get_move_speed() * (1.20 if _is_sprinting else 0.88) * press_boost
		if _is_sprinting and equipped_boots == &"boots_carbon":
			base_spd *= 1.10
		base_spd *= jockey_factor * fatigue_mult * effort_speed_mult * sharpness_speed_mult

		# Gerçekçi vücut ataleti: ani yön değişiminde ağırlık hissedilir!
		var pes_accel: float = (340.0 if _is_sprinting else (540.0 if is_pes_pressing else 470.0)) * jockey_factor
		if velocity.length() > 15.0 and effective_dir.dot(velocity.normalized()) < -0.25:
			pes_accel *= 0.85
		velocity = velocity.move_toward(effective_dir.normalized() * base_spd, pes_accel * delta)

		var drain_rate: float = 1.95 if _is_sprinting else (0.95 if is_pes_pressing else 0.65)
		if _is_sprinting and equipped_boots == &"boots_carbon":
			drain_rate *= 0.75
		current_stamina = maxf(current_stamina - drain_rate * stats.get_stamina_drain_multiplier() * effort_drain_mult * delta, 0.0)
		if current_stamina <= 0.0 and not _stamina_depleted_emitted:
			_stamina_depleted_emitted = true
			stamina_changed.emit(current_stamina, max_stamina)
			stamina_depleted.emit()
	else:
		# PES 2021 yumuşak frenleme (buzda kaymayan ama hafif ağırlıklı duruş)
		velocity = velocity.move_toward(Vector2.ZERO, 490.0 * delta)

	_stamina_emit_accum += delta
	if _stamina_emit_accum >= 0.08:
		_stamina_emit_accum = 0.0
		stamina_changed.emit(current_stamina, max_stamina)

	move_and_slide()

# ==============================================================================
# 3. AKAN OYUNDA KLASİK PES TUŞLARI (A=Şut, S=Pas, W=Ara Pası, D=Orta, Q+A=Aşırtma, C+A=Plase)
# ==============================================================================
func _handle_open_play_pes_controls(real_dt: float) -> void:
	var move_dir: Vector2 = _get_pes_world_move_input()
	var aim_dir: Vector2 = move_dir.normalized() if move_dir.length() > 0.15 else facing_dir
	_update_selected_teammate(aim_dir)

	if _active_pes_action != PesAction.NONE:
		var charge_spd: float = (1.48 if _active_pes_action == PesAction.SHOOT else 1.55) * _get_stress_bar_speed_mult()
		_pes_power = clampf(_pes_power + charge_spd * real_dt, 0.16, 1.0)
		_draw_pes_under_bar(_pes_power, _active_pes_action)
		_update_open_play_pass_preview()
		shot_metrics_changed.emit(_pes_power, 0.0, true, _active_pes_action == PesAction.CROSS_LONG or Input.is_action_pressed("pes_chip_mod"))

		var still_held: bool = false
		match _active_pes_action:
			PesAction.SHOOT:
				still_held = Input.is_action_pressed("pes_shoot")
			PesAction.PASS_SHORT:
				still_held = Input.is_action_pressed("pes_pass_short")
			PesAction.PASS_THROUGH:
				still_held = Input.is_action_pressed("pes_pass_through")
			PesAction.CROSS_LONG:
				still_held = Input.is_action_pressed("pes_cross_long")

		if not still_held or _pes_power >= 1.0:
			var act: PesAction = _active_pes_action
			var pwr: float = _pes_power
			_active_pes_action = PesAction.NONE
			_pes_power = 0.0
			strike_stage = StrikeStage.NONE
			is_charging_shot = false
			_hide_pes_under_bar()
			_execute_pes_open_play_action(act, aim_dir, pwr)
		return

	# Yeni PES aksiyonu başlatma
	if Input.is_action_just_pressed("pes_shoot"):
		_begin_pes_charge(PesAction.SHOOT)
	elif Input.is_action_just_pressed("pes_pass_short"):
		_begin_pes_charge(PesAction.PASS_SHORT)
	elif Input.is_action_just_pressed("pes_pass_through"):
		_begin_pes_charge(PesAction.PASS_THROUGH)
	elif Input.is_action_just_pressed("pes_cross_long"):
		_begin_pes_charge(PesAction.CROSS_LONG)

	# Yönündeki seçili takım arkadaşının pas koridorunu ince göster
	_update_open_play_pass_preview()

func _begin_pes_charge(act: PesAction) -> void:
	_active_pes_action = act
	_pes_power = 0.18
	strike_stage = StrikeStage.PES_CHARGE
	is_charging_shot = (act == PesAction.SHOOT)
	_draw_pes_under_bar(_pes_power, act)

func _execute_pes_open_play_action(act: PesAction, aim_dir: Vector2, pwr: float) -> void:
	if act == PesAction.SHOOT:
		_execute_pes_shot(aim_dir, pwr)
		return

	var is_through: bool = (act == PesAction.PASS_THROUGH)
	var is_lofted: bool = (act == PesAction.CROSS_LONG)
	var target_mate: AIFootballer = _pick_pes_pass_target(aim_dir, pwr, is_through, is_lofted)

	var target_pos: Vector2 = ball.global_position + aim_dir * lerpf(90.0, 320.0, pwr)
	if target_mate != null:
		if is_through:
			target_pos = _compute_through_pass_spot(target_mate, pwr)
		elif is_lofted:
			target_pos = target_mate.global_position + target_mate.velocity * 0.34 + Vector2(18.0, 0.0)
		else:
			target_pos = target_mate.global_position + target_mate.velocity * 0.16

	target_pos.x = clampf(target_pos.x, -TacticsHelper.PITCH_HALF_W + 18.0, TacticsHelper.PITCH_HALF_W - 22.0)
	target_pos.y = clampf(target_pos.y, -TacticsHelper.PITCH_HALF_H + 18.0, TacticsHelper.PITCH_HALF_H - 18.0)

	var err_rad: float = stats.get_pass_error_radians() * 0.55 + get_fatigue_aim_jitter_rad() * 0.45
	if is_on_fire:
		err_rad *= 0.40
	var to_t: Vector2 = target_pos - ball.global_position
	var dist: float = to_t.length()
	var dir: Vector2 = to_t.normalized() if dist > 1.0 else aim_dir
	if err_rad > 0.002:
		dir = dir.rotated(randf_range(-err_rad, err_rad))

	var spin_val: float = _compute_smart_pass_curl(ball.global_position, target_pos) * stats.get_max_spin()
	var loft_z: float = clampf(dist * 0.34, 78.0, 128.0) if is_lofted else 0.0
	var drag_used: float = ball.air_drag if is_lofted else ball.ground_friction
	var end_v: float = 82.0 if is_through else 66.0
	var exact_spd: float = sqrt(2.0 * drag_used * dist + end_v * end_v) * get_fatigue_multiplier()
	var launch_spd: float = clampf(exact_spd, 160.0, 385.0) if not is_lofted else clampf(exact_spd * 0.90, 155.0, 295.0)

	var kind: StringName = &"pass_lob" if is_lofted else (&"pass_through" if is_through else &"pass_direct")
	if target_mate != null:
		target_mate.assign_incoming_pass(target_pos)

	_cleanup_after_kick()
	ball.kick(self, 0, dir, launch_spd, spin_val, kind, loft_z)
	_play_squash_pop(Vector2(1.18, 0.86))
	action_executed.emit(kind, dir, pwr, spin_val / maxf(stats.get_max_spin(), 0.1), target_mate)

func _execute_pes_shot(aim_dir: Vector2, pwr: float) -> void:
	# Klasik PES Şut: Ok tuşlarıyla köşeye nişan al (↑ üst köşe, ↓ alt köşe), Q+A=Aşırtma, C+A=Falsolu Plase!
	var is_chip: bool = Input.is_action_pressed("pes_chip_mod")
	var is_finesse: bool = Input.is_action_pressed("pes_finesse_feint")
	var goal_x: float = TacticsHelper.PITCH_HALF_W

	# Kullanıcının ok tuşlarına göre kale ağzı hedefi (↑=-36 üst köşe, ↓=+36 alt köşe, nötr=uzak köşe)
	var steer_in: Vector2 = _get_pes_world_move_input()
	var target_y: float = clampf(-global_position.y * 0.25, -24.0, 24.0)
	if absf(steer_in.y) > 0.18:
		target_y = clampf(steer_in.y * 40.0, -40.0, 40.0)
	elif absf(aim_dir.y) > 0.18:
		target_y = clampf(aim_dir.y * 36.0, -38.0, 38.0)

	var goal_pt := Vector2(goal_x, target_y)
	var shot_dir: Vector2 = (goal_pt - ball.global_position).normalized()
	if steer_in.x < -0.5:
		shot_dir = aim_dir # Oyuncu kasıtlı geriye vurduysa kendi yönünü koru

	var fatigue_mult: float = get_fatigue_multiplier()
	var max_kick: float = stats.get_max_kick_speed() * fatigue_mult * _get_boot_shot_speed_mult()
	var launch_spd: float = lerpf(210.0, max_kick, clampf(pwr, 0.20, 1.0))
	var loft_z: float = 0.0
	var spin_val: float = 0.0
	var quality_tag: StringName = &"good"

	if is_chip:
		# Q + A: Klasik PES Aşırtma (Kalecinin üstünden süzülür!)
		loft_z = lerpf(104.0, 146.0, pwr)
		launch_spd = lerpf(162.0, 260.0, pwr) * fatigue_mult
	elif is_finesse:
		# C + A: Klasik PES Falso / Plase Şut (Uzak direğe kavisli!)
		launch_spd *= 0.89
		var curl_sign: float = -1.0 if target_y < global_position.y else 1.0
		spin_val = curl_sign * stats.get_max_spin() * (0.95 if is_on_fire else 0.84) * _get_boot_curve_mult()
		# Kavisin kaleye dönmesi için başlangıç açısını dışa aç!
		shot_dir = shot_dir.rotated(-curl_sign * (0.20 if equipped_boots == &"boots_curve" else 0.17))
		quality_tag = &"perfect"
	elif pwr >= (0.74 - _get_effective_sweet_width() * 0.68) and pwr <= (0.74 + _get_effective_sweet_width() * 0.68):
		# İdeal PES bar dilimi -> Zımba gibi isabetli vuruş!
		launch_spd *= (1.12 if is_on_fire else 1.06)
		quality_tag = &"perfect"
	elif pwr > 0.93:
		# Barı sonuna kadar taşırırsan PES'teki gibi top havalanıp sapabilir!
		loft_z = 78.0
		shot_dir = shot_dir.rotated(randf_range(-0.18, 0.18))
		quality_tag = &"overhit"

	var jitter: float = get_fatigue_aim_jitter_rad() * (0.4 if is_finesse else 0.75)
	if jitter > 0.002:
		shot_dir = shot_dir.rotated(randf_range(-jitter, jitter))

	var kick_kind: StringName = &"shot_lob" if is_chip else &"shot"
	_cleanup_after_kick()
	if equipped_boots == &"boots_power" and pwr >= 0.62:
		ball.set_boot_trail_tint(Color(1.0, 0.34, 0.14, 0.90))
	elif equipped_boots == &"boots_curve" and (is_finesse or absf(spin_val) > 0.25):
		ball.set_boot_trail_tint(Color(0.24, 0.68, 1.0, 0.92))
	elif equipped_boots == &"boots_carbon":
		ball.set_boot_trail_tint(Color(1.0, 0.88, 0.30, 0.86))
	ball.kick(self, 0, shot_dir, launch_spd, spin_val, kick_kind, loft_z)
	_play_squash_pop(Vector2(1.30, 0.74))
	if quality_tag != &"good":
		strike_quality_reported.emit(quality_tag)
	action_executed.emit(kick_kind, shot_dir, pwr, spin_val / maxf(stats.get_max_spin(), 0.1), null)

func _pick_pes_pass_target(aim_dir: Vector2, pwr: float, is_through: bool, is_lofted: bool) -> AIFootballer:
	var ideal_dist: float = lerpf(85.0, 340.0, pwr)
	var best: AIFootballer = null
	var best_score: float = -99999.0
	var max_range: float = stats.get_vision_pass_lane_range() + (125.0 if is_lofted else 45.0)
	var is_wing_cross_zone: bool = (is_lofted and global_position.x >= 165.0 and absf(global_position.y) >= 85.0)
	var is_midfield_switch: bool = (is_lofted and global_position.x < 165.0)

	for mate in teammates:
		if not is_instance_valid(mate) or mate.role == TacticsHelper.Role.GK:
			continue
		var to_m: Vector2 = mate.global_position - global_position
		var dist: float = to_m.length()
		if dist < 18.0 or dist > max_range:
			continue
		var align: float = aim_dir.dot(to_m / dist)
		if align < (0.05 if is_wing_cross_zone else 0.20):
			continue
		var dist_fit: float = -absf(dist - ideal_dist) * 0.30
		var fwd_bonus: float = 34.0 if (is_through and mate.global_position.x > global_position.x + 22.0) else 0.0
		var box_bonus: float = 95.0 if (is_wing_cross_zone and mate.global_position.x >= 285.0 and absf(mate.global_position.y) <= 125.0) else 0.0
		var switch_bonus: float = 42.0 if (is_midfield_switch and signf(mate.global_position.y) != signf(global_position.y) and dist >= 135.0) else 0.0
		var safety_pen: float = 0.0
		if not is_lofted and ball != null:
			var lane_tier: int = _evaluate_pass_lane_safety(ball.global_position, mate.global_position, false)
			if lane_tier == 2:
				safety_pen = -36.0
		var score: float = align * 165.0 + dist_fit + fwd_bonus + box_bonus + switch_bonus + safety_pen
		if score > best_score:
			best_score = score
			best = mate

	# Kısa pas (X) orta sahada boşa gitmesin: ana konide kimse yoksa en yakın uygun orta saha arkadaşını bul!
	if best == null and not is_lofted:
		var fb_best: float = -99999.0
		for mate in teammates:
			if not is_instance_valid(mate) or mate.role == TacticsHelper.Role.GK:
				continue
			var to_m: Vector2 = mate.global_position - global_position
			var dist: float = to_m.length()
			if dist < 18.0 or dist > 185.0:
				continue
			var align: float = aim_dir.dot(to_m / dist)
			if align < -0.25:
				continue
			var sc: float = align * 110.0 - dist * 0.35
			if sc > fb_best:
				fb_best = sc
				best = mate
	return best

func _draw_pes_under_bar(ratio: float, act: PesAction) -> void:
	if _pes_bar_bg == null or _pes_bar_fill == null:
		return
	var half_w: float = 11.0
	var down_off: Vector2 = Vector2(0.0, 12.0).rotated(MatchCamera.active_camera_rotation)
	var right_ax: Vector2 = Vector2(1.0, 0.0).rotated(MatchCamera.active_camera_rotation)
	var p0: Vector2 = down_off - right_ax * half_w
	var p1: Vector2 = down_off + right_ax * half_w
	_pes_bar_bg.points = PackedVector2Array([p0, p1])
	_pes_bar_bg.visible = true

	var fill_end: Vector2 = p0.lerp(p1, clampf(ratio, 0.05, 1.0))
	_pes_bar_fill.points = PackedVector2Array([p0, fill_end])
	if act == PesAction.CROSS_LONG:
		_pes_bar_fill.default_color = Color(0.35, 0.90, 1.0, 0.98)
	elif act == PesAction.PASS_THROUGH:
		_pes_bar_fill.default_color = Color(0.35, 1.0, 0.72, 0.98)
	elif act == PesAction.PASS_SHORT:
		_pes_bar_fill.default_color = Color(0.45, 0.96, 0.55, 0.98)
	else:
		# Klasik PES şut barı rengi: yeşil -> altın -> kırmızı!
		if ratio < 0.58:
			_pes_bar_fill.default_color = Color(0.28, 0.96, 0.44, 0.98)
		elif ratio < 0.88:
			_pes_bar_fill.default_color = Color(1.0, 0.84, 0.22, 0.98)
		else:
			_pes_bar_fill.default_color = Color(1.0, 0.28, 0.22, 0.98)
	_pes_bar_fill.visible = true

func _hide_pes_under_bar() -> void:
	if _pes_bar_bg != null:
		_pes_bar_bg.visible = false
	if _pes_bar_fill != null:
		_pes_bar_fill.visible = false

# ==============================================================================
# 4. DURAN TOPLARDA (FRİKİK / KORNER / PENALTI) BÜYÜK PİKSEL-ART NSS TOPU!
# ==============================================================================
func _handle_set_piece_nss_controls(real_dt: float) -> void:
	if strike_stage == StrikeStage.BALL_CONTACT:
		_handle_nss_ball_contact_stage(real_dt)
		return

	# Aşama 0 / 1: Ok tuşları (← →) veya Gamepad Analog veya Fareyle yön ayarla!
	var steer_lr: float = Input.get_axis("pes_move_left", "pes_move_right")
	if absf(steer_lr) > 0.12:
		_using_mouse_set_piece = false
		_set_piece_aim_angle += steer_lr * 1.15 * real_dt
	elif _using_mouse_set_piece:
		var to_m: Vector2 = get_global_mouse_position() - global_position
		if to_m.length_squared() > 9.0:
			_set_piece_aim_angle = to_m.angle()

	var aim_dir: Vector2 = Vector2.from_angle(_set_piece_aim_angle)
	facing_dir = aim_dir
	ball.update_dribble_facing(aim_dir)

	var trigger_pressed: bool = Input.is_action_just_pressed("pes_shoot") or Input.is_action_just_pressed("shoot")
	var trigger_held: bool = Input.is_action_pressed("pes_shoot") or Input.is_action_pressed("shoot")

	if strike_stage == StrikeStage.POWER_OSC:
		var bar_spd: float = stats.get_power_bar_speed() * _get_stress_bar_speed_mult()
		shot_power_ratio += _power_osc_dir * bar_spd * real_dt
		if shot_power_ratio >= 1.0:
			shot_power_ratio = 1.0
			_power_osc_dir = -1.0
		elif shot_power_ratio <= 0.12:
			shot_power_ratio = 0.12
			_power_osc_dir = 1.0
		var sw: float = _get_effective_sweet_width()
		power_bar_updated.emit(true, shot_power_ratio, SWEET_CENTER, sw, false)
		shot_metrics_changed.emit(shot_power_ratio, shot_spin_ratio, true, is_lob_mode)
		if not trigger_held:
			_enter_nss_ball_contact_stage(aim_dir)
			return
	elif trigger_pressed:
		strike_stage = StrikeStage.POWER_OSC
		is_charging_shot = true
		shot_power_ratio = 0.16
		_power_osc_dir = 1.0
		var sw2: float = _get_effective_sweet_width()
		power_bar_updated.emit(true, shot_power_ratio, SWEET_CENTER, sw2, false)

	_update_set_piece_trajectory_visual(aim_dir)

func _enter_nss_ball_contact_stage(locked_dir: Vector2) -> void:
	strike_stage = StrikeStage.BALL_CONTACT
	is_charging_shot = true
	_locked_aim_dir = locked_dir.normalized()
	_locked_power_ratio = clampf(shot_power_ratio, 0.16, 1.0)
	var sw: float = _get_effective_sweet_width()
	var sw_min: float = SWEET_CENTER - sw * 0.5
	var sw_max: float = SWEET_CENTER + sw * 0.5
	if _locked_power_ratio >= sw_min and _locked_power_ratio <= sw_max:
		_locked_power_grade = "MUKEMMEL"
	elif _locked_power_ratio > sw_max:
		_locked_power_grade = "TASIRDI"
	elif _locked_power_ratio < 0.30:
		_locked_power_grade = "CILIZ"
	else:
		_locked_power_grade = "IYI"

	power_bar_updated.emit(false, 0.0, SWEET_CENTER, sw, false)
	_nss_ball_center = Vector2(256.0, 106.0)
	_nss_reticle = Vector2(0.0, 0.42) if is_lob_mode else Vector2.ZERO
	_nss_contact_timer = 0.0
	_nss_contact_limit = lerpf(3.4, 2.2, _get_stress_overdrive()) if match_stress >= 60.0 else 0.0
	if _nss_contact_limit > 0.0 and equipped_boots == &"boots_carbon":
		_nss_contact_limit *= 1.22
	SoundFX.play_confirm()
	nss_stage_changed.emit(true)
	var safe_r: float = _get_effective_nss_safe_radius()
	var disp_ret: Vector2 = (_nss_reticle + _get_stress_reticle_tremor()).limit_length(1.04)
	var press_r: float = 1.0 if _nss_contact_limit > 0.0 else -1.0
	nss_ball_updated.emit(true, _nss_ball_center, disp_ret, safe_r, press_r, _locked_power_ratio, _locked_power_grade)
	_update_set_piece_trajectory_visual(_locked_aim_dir)

func _handle_nss_ball_contact_stage(real_dt: float) -> void:
	facing_dir = _locked_aim_dir
	ball.update_dribble_facing(_locked_aim_dir)
	_stress_pulse_t += real_dt

	if not is_penalty_mode and (Input.is_action_just_pressed("pes_cross_long") or Input.is_action_just_pressed("ui_cancel")):
		_cancel_shot_and_aim()
		return

	# Ok Tuşları / Gamepad Analog ile büyük NSS topu üstünde milimetrik nokta seçimi (+ isteğe bağlı fare!)
	var move_ret: Vector2 = Input.get_vector("pes_move_left", "pes_move_right", "pes_move_up", "pes_move_down")
	if move_ret.length() > 0.12:
		_using_mouse_set_piece = false
		_nss_reticle = (_nss_reticle + move_ret * 1.65 * real_dt).limit_length(1.04)
	elif _using_mouse_set_piece:
		var cur_vp: Vector2 = get_viewport().get_mouse_position()
		_nss_reticle = ((cur_vp - _nss_ball_center) / NSSStrikeWidget.BALL_RADIUS).limit_length(1.04)

	var disp_ret: Vector2 = (_nss_reticle + _get_stress_reticle_tremor()).limit_length(1.04)
	shot_spin_ratio = clampf(-disp_ret.x * 1.15, -1.0, 1.0)
	var loft_ratio: float = clampf((disp_ret.y - 0.15) / 0.80, 0.0, 1.0)
	is_lob_mode = loft_ratio > 0.10
	shot_metrics_changed.emit(_locked_power_ratio, shot_spin_ratio, true, is_lob_mode)

	var press_ratio: float = -1.0
	if _nss_contact_limit > 0.0:
		_nss_contact_timer += real_dt
		press_ratio = clampf(1.0 - (_nss_contact_timer / _nss_contact_limit), 0.0, 1.0)
		if _nss_contact_timer >= _nss_contact_limit:
			_execute_nss_set_piece_strike(disp_ret)
			return

	var safe_r: float = _get_effective_nss_safe_radius()
	nss_ball_updated.emit(true, _nss_ball_center, disp_ret, safe_r, press_ratio, _locked_power_ratio, _locked_power_grade)
	_update_set_piece_trajectory_visual(_locked_aim_dir)

	if Input.is_action_just_pressed("pes_shoot") or Input.is_action_just_pressed("shoot"):
		_execute_nss_set_piece_strike(disp_ret)

func _execute_nss_set_piece_strike(effective_reticle: Vector2 = Vector2.INF) -> void:
	var final_power: float = clampf(_locked_power_ratio, 0.16, 1.0)
	var ret: Vector2 = _nss_reticle if effective_reticle == Vector2.INF else effective_reticle
	var safe_r: float = _get_effective_nss_safe_radius()
	var is_red_rim: bool = ret.length() > safe_r
	var is_overhit: bool = (_locked_power_grade == "TASIRDI")
	var is_perfect: bool = (_locked_power_grade == "MUKEMMEL") and not is_red_rim

	var final_spin_ratio: float = clampf(-ret.x * 1.15, -1.0, 1.0)
	var loft_ratio: float = clampf((ret.y - 0.15) / 0.80, 0.0, 1.0)
	var fatigue_mult: float = get_fatigue_multiplier()
	var launch_spd: float = lerpf(175.0, stats.get_max_kick_speed() * fatigue_mult * _get_boot_shot_speed_mult(), final_power)
	var loft_z: float = 0.0
	if loft_ratio > 0.10:
		loft_z = lerpf(64.0, 146.0, loft_ratio) * clampf(final_power + 0.26, 0.55, 1.15)
		launch_spd *= lerpf(1.0, 0.78, loft_ratio)

	var actual_spin: float = final_spin_ratio * stats.get_max_spin() * _get_boot_curve_mult()
	var angle_err: float = randf_range(-get_fatigue_aim_jitter_rad(), get_fatigue_aim_jitter_rad())
	var quality_tag: StringName = &"good"

	if is_red_rim:
		quality_tag = &"shank"
		launch_spd *= 0.65
		angle_err += (1.0 if ret.x < 0.0 else -1.0) * 0.22
	elif is_overhit:
		quality_tag = &"overhit"
		loft_z = maxf(loft_z + 40.0, 92.0)
		angle_err += randf_range(-0.18, 0.18)
	elif is_perfect:
		quality_tag = &"perfect"
		launch_spd *= (1.14 if is_on_fire else 1.09)
		angle_err *= 0.20

	var final_dir: Vector2 = _locked_aim_dir.rotated(angle_err)
	var was_lob: bool = loft_z > 32.0
	var kick_kind: StringName = &"shot_lob" if was_lob else &"shot"

	_cleanup_after_kick()
	if equipped_boots == &"boots_power":
		ball.set_boot_trail_tint(Color(1.0, 0.34, 0.14, 0.92))
	elif equipped_boots == &"boots_curve" and absf(final_spin_ratio) > 0.18:
		ball.set_boot_trail_tint(Color(0.24, 0.68, 1.0, 0.94))
	elif equipped_boots == &"boots_carbon":
		ball.set_boot_trail_tint(Color(1.0, 0.88, 0.30, 0.88))
	ball.kick(self, 0, final_dir, launch_spd, actual_spin, kick_kind, loft_z)
	_play_squash_pop(Vector2(1.34, 0.72) if is_perfect else Vector2(1.24, 0.78))
	if quality_tag != &"good":
		strike_quality_reported.emit(quality_tag)
	action_executed.emit(kick_kind, final_dir, final_power, final_spin_ratio, null)

# ==============================================================================
# 5. TEK DOKUNUŞ VOLE/KAFA, ÇALIM, TOP KAPMA VE YARDIMCILAR
# ==============================================================================
func _process_volley_opportunity(real_dt: float) -> void:
	if ball == null or is_instance_valid(ball.holder):
		_volley_expired_for_ball = false
		_clear_volley_prompt()
		return
	var dist_to_b: float = global_position.distance_to(ball.global_position)
	var is_teammate_cross: bool = (
		not _volley_expired_for_ball
		and ball.last_touch_team == 0
		and ball.last_touch_node != self
		and ball.height_z > 2.0
		and dist_to_b <= 54.0
	)
	if is_teammate_cross:
		if _volley_timer <= 0.0:
			_volley_max_timer = stats.get_volley_window_sec() + 0.14
			_volley_timer = _volley_max_timer
		else:
			_volley_timer = maxf(_volley_timer - real_dt, 0.0)
			if _volley_timer <= 0.0:
				_volley_expired_for_ball = true
				_clear_volley_prompt()
				return
		var ratio: float = clampf(_volley_timer / maxf(_volley_max_timer, 0.05), 0.0, 1.0)
		volley_prompt_updated.emit(true, ratio)
		if _volley_ring != null:
			var vr: float = lerpf(11.0, 25.0, ratio)
			var pts := PackedVector2Array()
			for i in 17:
				var a: float = (float(i) / 16.0) * TAU
				pts.append(Vector2(cos(a), sin(a)) * vr)
			_volley_ring.points = pts
			_volley_ring.visible = true
		if Input.is_action_just_pressed("pes_shoot") or Input.is_action_just_pressed("pes_pass_short"):
			_volley_expired_for_ball = true
			_execute_one_touch_volley()
	else:
		_clear_volley_prompt()

func _clear_volley_prompt() -> void:
	if _volley_timer > 0.0 or (_volley_ring != null and _volley_ring.visible):
		_volley_timer = 0.0
		if _volley_ring != null:
			_volley_ring.visible = false
		volley_prompt_updated.emit(false, 0.0)

func _execute_one_touch_volley() -> void:
	_clear_volley_prompt()
	var steer_in: Vector2 = _get_pes_world_move_input()
	var target_y: float = clampf(steer_in.y * 36.0, -36.0, 36.0) if absf(steer_in.y) > 0.15 else clampf(-global_position.y * 0.25, -24.0, 24.0)
	var final_dir: Vector2 = (Vector2(TacticsHelper.PITCH_HALF_W, target_y) - global_position).normalized()
	facing_dir = final_dir
	var spd: float = stats.get_max_kick_speed() * get_fatigue_multiplier() * _get_boot_shot_speed_mult() * (1.14 if is_on_fire else 1.08)
	ball.global_position = global_position + final_dir * 8.0
	ball.reset_physics_interpolation()
	if equipped_boots == &"boots_power":
		ball.set_boot_trail_tint(Color(1.0, 0.34, 0.14, 0.92))
	ball.kick(self, 0, final_dir, spd, 0.0, &"volley", 24.0)
	_play_squash_pop(Vector2(1.38, 0.68))
	strike_quality_reported.emit(&"volley")
	action_executed.emit(&"volley", final_dir, 0.96, 0.0, null)

func _start_two_stage_feint(input_dir: Vector2) -> void:
	current_stamina = maxf(current_stamina - 1.6 * stats.get_stamina_drain_multiplier() * effort_drain_mult, 0.0)
	stamina_changed.emit(current_stamina, max_stamina)
	if current_stamina <= 0.0 and not _stamina_depleted_emitted:
		_stamina_depleted_emitted = true
		stamina_depleted.emit()

	var chosen_dir: Vector2 = input_dir.normalized() if input_dir.length_squared() > 0.05 else facing_dir
	var nearest_opp: AIFootballer = _find_nearest_opponent_within(56.0)
	if nearest_opp != null and velocity.length() > 14.0 and chosen_dir.dot(velocity.normalized()) > 0.80:
		var to_opp: Vector2 = (nearest_opp.global_position - global_position).normalized()
		var cross_z: float = velocity.normalized().cross(to_opp)
		var cut_angle: float = -0.88 if cross_z > 0.0 else 0.88
		chosen_dir = velocity.normalized().rotated(cut_angle)

	_feint_cut_dir = chosen_dir
	var fake_sign: float = -1.0 if facing_dir.cross(_feint_cut_dir) >= 0.0 else 1.0
	_feint_fake_dir = facing_dir.rotated(fake_sign * 1.1).normalized()
	_feint_fake_timer = 0.065
	_feint_cooldown = stats.get_feint_cooldown_sec()
	_play_squash_pop(Vector2(0.86, 1.18))

func _trigger_feint_phase_2_cut() -> void:
	if not has_ball():
		return
	_feint_burst_timer = 0.24
	var start_pos: Vector2 = global_position
	ball.trigger_feint_touch(_feint_cut_dir)
	var feint_mult: float = 1.60 if equipped_boots == &"boots_carbon" else 1.48
	velocity = _feint_cut_dir * (stats.get_dribble_speed() * feint_mult * get_fatigue_multiplier())
	_play_squash_pop(Vector2(1.28, 0.76))

	if _feint_trail != null:
		_feint_trail.points = PackedVector2Array([start_pos, start_pos + _feint_cut_dir * 26.0])
		_feint_trail.default_color = Color(1.0, 0.86, 0.30, 0.86) if equipped_boots == &"boots_carbon" else Color(0.55, 0.98, 1.0, 0.72)
		_feint_trail.visible = true

	if _feint_ring_fx != null:
		var ring_pts := PackedVector2Array()
		for i in 17:
			var ang: float = (float(i) / 16.0) * TAU
			ring_pts.append(start_pos + Vector2(cos(ang), sin(ang)) * 13.0)
		_feint_ring_fx.points = ring_pts
		_feint_ring_fx.default_color = Color(0.4, 1.0, 0.85, 0.85)
		_feint_ring_fx.visible = true

	var nearest_opp: AIFootballer = _find_nearest_opponent_within(54.0)
	var beat_opp: AIFootballer = null
	var is_perfect: bool = false
	if nearest_opp != null and nearest_opp.role != TacticsHelper.Role.GK:
		var to_opp: Vector2 = (nearest_opp.global_position - global_position).normalized()
		var cutting_away: bool = _feint_cut_dir.dot(to_opp) < 0.48
		var in_windup: bool = (nearest_opp.current_state == AIFootballer.AIState.TACKLE_WINDUP)
		var opp_committing: bool = in_windup or nearest_opp.velocity.length() > 24.0
		if cutting_away and opp_committing:
			var timing_bonus: float = 18.0 if in_windup else 6.0
			var skill_check: float = float(stats.dribbling) * get_fatigue_multiplier() + timing_bonus + randf_range(-6.0, 14.0)
			if skill_check >= float(nearest_opp.stats.tackling) * 0.78:
				nearest_opp.trigger_ankle_break(nearest_opp.velocity if nearest_opp.velocity.length() > 10.0 else -to_opp)
				beat_opp = nearest_opp
				is_perfect = in_windup or global_position.distance_to(nearest_opp.global_position) <= 34.0
				if global_position.x >= 70.0 and (in_windup or global_position.distance_to(nearest_opp.global_position) <= 29.0):
					var foul_chance: float = clampf(0.20 + float(stats.dribbling) / 420.0, 0.20, 0.38)
					if randf() < foul_chance:
						foul_drawn.emit(nearest_opp, global_position, is_in_opponent_penalty_box())
						return
	feint_executed.emit(beat_opp != null, is_perfect, beat_opp)

func _trigger_defensive_lunge(input_dir: Vector2) -> void:
	current_stamina = maxf(current_stamina - 1.3 * stats.get_stamina_drain_multiplier() * effort_drain_mult, 0.0)
	stamina_changed.emit(current_stamina, max_stamina)
	if current_stamina <= 0.0 and not _stamina_depleted_emitted:
		_stamina_depleted_emitted = true
		stamina_depleted.emit()
	var to_ball: Vector2 = ball.global_position - global_position
	var lunge_dir: Vector2 = to_ball.normalized() if to_ball.length_squared() > 4.0 else facing_dir
	# Top yakınsa (<= 78px) A müdahalesi akıllıca topa/rakibe kilitlenir; uzaktaysa ok yönüne atılır!
	if to_ball.length() > 78.0 and input_dir.length_squared() > 0.05:
		lunge_dir = input_dir.normalized()
	_def_lunge_dir = lunge_dir
	_def_lunge_timer = 0.24
	_feint_cooldown = 0.68
	_play_squash_pop(Vector2(1.26, 0.78))
	if _feint_ring_fx != null:
		var ring_pts := PackedVector2Array()
		for i in 17:
			var ang: float = (float(i) / 16.0) * TAU
			ring_pts.append(global_position + Vector2(cos(ang), sin(ang)) * 14.0)
		_feint_ring_fx.points = ring_pts
		_feint_ring_fx.default_color = Color(0.35, 0.96, 1.0, 0.90)
		_feint_ring_fx.visible = true
	_try_steal_from_opponent_carrier(29.0)

func _try_steal_from_opponent_carrier(reach: float = 29.0) -> void:
	if ball == null or has_ball():
		return
	if is_instance_valid(ball.holder) and ball.holder is AIFootballer:
		var opp := ball.holder as AIFootballer
		if opp.team_id == 1 and opp.role != TacticsHelper.Role.GK:
			if global_position.distance_to(ball.global_position) <= reach:
				opp.trigger_dispossessed()
				var push_dir: Vector2 = (global_position - opp.global_position).normalized()
				if push_dir.length_squared() < 0.01:
					push_dir = Vector2.RIGHT
				ball.knock_loose(self, 0, push_dir, 40.0)
				ball.claim(self, 0, Vector2.RIGHT, false)
				_def_lunge_timer = 0.0
				defensive_tackle_succeeded.emit(opp)

func _check_ball_pickup() -> void:
	if ball == null or has_ball():
		return
	if ball.can_be_claimed_by(self, false):
		var eff_rad: float = pickup_radius
		if ball.last_touch_team == 1:
			eff_rad = 24.5 if _def_lunge_timer > 0.0 else 19.5
		if global_position.distance_to(ball.global_position) <= eff_rad:
			ball.claim(self, 0, facing_dir, false)
			shot_metrics_changed.emit(shot_power_ratio, shot_spin_ratio, is_charging_shot, is_lob_mode)

func _update_feint_cd_bar() -> void:
	if _feint_cd_bar == null or not is_manual_control:
		return
	var max_cd: float = maxf(stats.get_feint_cooldown_sec(), 0.2)
	var ready_ratio: float = 1.0 - clampf(_feint_cooldown / max_cd, 0.0, 1.0)
	var up_ax: Vector2 = Vector2(0.0, -1.0).rotated(MatchCamera.active_camera_rotation)
	var left_ax: Vector2 = Vector2(-1.0, 0.0).rotated(MatchCamera.active_camera_rotation)
	var half_len: float = 6.0 * ready_ratio
	var c_pt: Vector2 = left_ax * 11.0
	_feint_cd_bar.points = PackedVector2Array([c_pt - up_ax * half_len, c_pt + up_ax * half_len])
	_feint_cd_bar.default_color = Color(0.35, 1.0, 0.75, 0.85) if ready_ratio >= 0.99 else Color(0.75, 0.8, 0.85, 0.40)

func _compute_through_pass_spot(target_mate: AIFootballer, pwr: float = 0.6) -> Vector2:
	var run_dir: Vector2 = target_mate.velocity.normalized() if target_mate.velocity.length() > 14.0 else (target_mate.scenario_run_target - target_mate.global_position).normalized()
	if run_dir.length_squared() < 0.01:
		run_dir = Vector2.RIGHT
	var dist_to_mate: float = global_position.distance_to(target_mate.global_position)
	var lead_dist: float = clampf(dist_to_mate * 0.26 + lerpf(24.0, 62.0, pwr), 34.0, 82.0)
	var pt: Vector2 = target_mate.global_position + run_dir * lead_dist
	pt.x = clampf(pt.x, -TacticsHelper.PITCH_HALF_W + 26.0, TacticsHelper.PITCH_HALF_W - 34.0)
	pt.y = clampf(pt.y, -TacticsHelper.PITCH_HALF_H + 26.0, TacticsHelper.PITCH_HALF_H - 26.0)
	return pt

func _compute_smart_pass_curl(from_pos: Vector2, to_pos: Vector2) -> float:
	var seg: Vector2 = to_pos - from_pos
	var seg_len_sq: float = seg.length_squared()
	if seg_len_sq < 400.0:
		return 0.0
	var seg_dir: Vector2 = seg.normalized()
	for opp in opponents:
		if not is_instance_valid(opp) or opp.role == TacticsHelper.Role.GK:
			continue
		var t: float = clampf((opp.global_position - from_pos).dot(seg) / seg_len_sq, 0.0, 1.0)
		if t <= 0.12 or t >= 0.88:
			continue
		var closest: Vector2 = from_pos + seg * t
		if opp.global_position.distance_to(closest) < 22.0:
			var side: float = seg_dir.cross(opp.global_position - from_pos)
			return 0.34 if side > 0.0 else -0.34
	return 0.0

func _evaluate_pass_lane_safety(from_pos: Vector2, to_pos: Vector2, lofted: bool) -> int:
	var seg: Vector2 = to_pos - from_pos
	var seg_len_sq: float = seg.length_squared()
	if seg_len_sq < 225.0:
		return 0
	var min_dist: float = 9999.0
	for opp in opponents:
		if not is_instance_valid(opp) or opp.role == TacticsHelper.Role.GK:
			continue
		var t: float = clampf((opp.global_position - from_pos).dot(seg) / seg_len_sq, 0.0, 1.0)
		if lofted:
			if t < 0.76:
				continue
			min_dist = minf(min_dist, opp.global_position.distance_to(to_pos))
		else:
			if t <= 0.10 or t >= 0.94:
				continue
			var closest: Vector2 = from_pos + seg * t
			min_dist = minf(min_dist, opp.global_position.distance_to(closest))
	if lofted:
		return 1 if min_dist < 22.0 else 0
	if min_dist < 14.0:
		return 2
	if min_dist < 26.0:
		return 1
	return 0

func _lane_color(safety_tier: int, alpha: float) -> Color:
	if safety_tier == 0:
		return Color(0.32, 1.0, 0.58, alpha)
	if safety_tier == 1:
		return Color(1.0, 0.84, 0.24, alpha)
	return Color(1.0, 0.34, 0.30, alpha)

func _update_selected_teammate(aim_dir: Vector2) -> void:
	var best_mate: AIFootballer = null
	var best_score: float = -99999.0
	var vision_range: float = stats.get_vision_pass_lane_range() + (38.0 if tape_study_active else 0.0)
	for mate in teammates:
		if not is_instance_valid(mate) or mate.role == TacticsHelper.Role.GK:
			continue
		var to_mate: Vector2 = mate.global_position - global_position
		var dist: float = to_mate.length()
		if dist < 18.0 or dist > vision_range:
			continue
		var alignment: float = aim_dir.dot(to_mate / dist)
		if alignment < 0.25:
			continue
		var score: float = alignment * 165.0 - dist * 0.06
		if score > best_score:
			best_score = score
			best_mate = mate

	var lane_tier: int = 0
	if best_mate != null and ball != null:
		lane_tier = _evaluate_pass_lane_safety(ball.global_position, best_mate.global_position, false)

	if best_mate != _selected_teammate:
		_clear_teammate_highlight()
		_selected_teammate = best_mate
		_selected_lane_safety = lane_tier
		if _selected_teammate != null:
			_selected_teammate.set_pass_highlighted(true, lane_tier)
	elif _selected_teammate != null and lane_tier != _selected_lane_safety:
		_selected_lane_safety = lane_tier
		_selected_teammate.set_pass_highlighted(true, lane_tier)

func _clear_teammate_highlight() -> void:
	if is_instance_valid(_selected_teammate):
		_selected_teammate.set_pass_highlighted(false)
	_selected_teammate = null
	if _through_marker != null:
		_through_marker.visible = false

func _update_open_play_pass_preview() -> void:
	aim_line.visible = false
	if is_instance_valid(_selected_teammate) and not is_set_piece_mode:
		pass_preview_line.visible = true
		var show_spot: Vector2 = _selected_teammate.global_position
		if _active_pes_action == PesAction.PASS_THROUGH:
			show_spot = _compute_through_pass_spot(_selected_teammate, _pes_power)
			pass_preview_line.default_color = Color(0.35, 1.0, 0.72, 0.56)
		elif _active_pes_action == PesAction.CROSS_LONG:
			show_spot = _selected_teammate.global_position + _selected_teammate.velocity * 0.34 + Vector2(18.0, 0.0)
			pass_preview_line.default_color = Color(0.35, 0.90, 1.0, 0.58)
		else:
			pass_preview_line.default_color = _lane_color(_selected_lane_safety, 0.62 if tape_study_active else 0.36)
		pass_preview_line.width = 2.0 if tape_study_active else 1.4
		pass_preview_line.points = PackedVector2Array([ball.global_position, show_spot])
		if _through_marker != null:
			if _active_pes_action == PesAction.PASS_THROUGH or _active_pes_action == PesAction.CROSS_LONG:
				var m_pts := PackedVector2Array()
				for i in 13:
					var a: float = (float(i) / 12.0) * TAU
					m_pts.append(show_spot + Vector2(cos(a), sin(a)) * 8.5)
				_through_marker.points = m_pts
				_through_marker.default_color = Color(0.35, 0.90, 1.0, 0.88) if _active_pes_action == PesAction.CROSS_LONG else Color(0.35, 1.0, 0.65, 0.88)
				_through_marker.visible = true
			else:
				_through_marker.visible = false
	else:
		pass_preview_line.visible = false
		if _through_marker != null:
			_through_marker.visible = false

func _update_set_piece_trajectory_visual(aim_dir: Vector2) -> void:
	pass_preview_line.visible = false
	aim_line.visible = true
	var preview_power: float = _locked_power_ratio if strike_stage == StrikeStage.BALL_CONTACT else (shot_power_ratio if strike_stage == StrikeStage.POWER_OSC else 0.68)
	var loft_rat: float = clampf((_nss_reticle.y - 0.15) / 0.80, 0.0, 1.0) if strike_stage == StrikeStage.BALL_CONTACT else (0.55 if is_lob_mode else 0.0)
	var preview_loft: float = lerpf(64.0, 146.0, loft_rat) * clampf(preview_power + 0.25, 0.55, 1.15) if loft_rat > 0.10 else 0.0
	var preview_speed: float = lerpf(175.0, stats.get_max_kick_speed() * get_fatigue_multiplier() * _get_boot_shot_speed_mult(), preview_power)
	if loft_rat > 0.10:
		preview_speed *= lerpf(1.0, 0.78, loft_rat)
	var preview_spin: float = shot_spin_ratio * stats.get_max_spin() * _get_boot_curve_mult()

	aim_line.points = SoccerBall.simulate_trajectory(
		ball.global_position, aim_dir, preview_speed, preview_spin,
		ball.ground_friction, ball.spin_decay, ball.magnus_strength,
		32, 0.030, preview_loft, ball.gravity_z, ball.air_drag, ball.wind_vector
	)
	if strike_stage == StrikeStage.BALL_CONTACT and _nss_reticle.length() > _get_effective_nss_safe_radius():
		aim_line.default_color = Color(1.0, 0.28, 0.25, 0.92)
	elif loft_rat > 0.10:
		aim_line.default_color = Color(0.42, 0.96, 1.0, 0.92)
	else:
		aim_line.default_color = Color(1.0, 0.92, 0.3, 0.85).lerp(Color(1.0, 0.30, 0.20, 0.95), preview_power)

func _request_pass_from_teammates() -> void:
	if is_instance_valid(ball.holder) and ball.holder is AIFootballer:
		var carrier := ball.holder as AIFootballer
		if carrier.team_id == 0:
			carrier.receive_pass_call_boost()
			_play_squash_pop(Vector2(1.16, 1.16))
			pass_called.emit()

func has_open_teammate() -> bool:
	for mate in teammates:
		if not is_instance_valid(mate) or mate.role == TacticsHelper.Role.GK:
			continue
		if global_position.distance_to(mate.global_position) < 260.0 and mate.global_position.x > global_position.x - 20.0:
			return true
	return false

func _distance_to_nearest_field_opponent() -> float:
	var best: float = 9999.0
	for opp in opponents:
		if not is_instance_valid(opp) or opp.role == TacticsHelper.Role.GK:
			continue
		var d: float = global_position.distance_to(opp.global_position)
		if d < best:
			best = d
	return best

func _find_nearest_opponent_within(radius: float) -> AIFootballer:
	var best: AIFootballer = null
	var best_d: float = radius
	for opp in opponents:
		if not is_instance_valid(opp):
			continue
		var d: float = global_position.distance_to(opp.global_position)
		if d < best_d:
			best_d = d
			best = opp
	return best

func _set_aim_mode(enabled: bool) -> void:
	if is_aim_mode == enabled:
		return
	is_aim_mode = enabled
	if not is_aim_mode:
		aim_line.visible = false
	aim_mode_changed.emit(is_aim_mode)

func _cleanup_after_kick() -> void:
	var was_nss: bool = (strike_stage == StrikeStage.BALL_CONTACT)
	strike_stage = StrikeStage.NONE
	_active_pes_action = PesAction.NONE
	_pes_power = 0.0
	is_charging_shot = false
	is_lob_mode = false
	is_set_piece_mode = false
	is_penalty_mode = false
	shot_power_ratio = 0.0
	shot_spin_ratio = 0.0
	_nss_reticle = Vector2.ZERO
	_hide_pes_under_bar()
	_set_aim_mode(false)
	aim_line.visible = false
	pass_preview_line.visible = false
	_clear_teammate_highlight()
	power_bar_updated.emit(false, 0.0, SWEET_CENTER, 0.18, false)
	nss_ball_updated.emit(false, _nss_ball_center, Vector2.ZERO, 0.80, -1.0, 0.0, "")
	if was_nss:
		nss_stage_changed.emit(false)
	shot_metrics_changed.emit(0.0, 0.0, false, false)

func _cancel_shot_and_aim() -> void:
	var was_nss: bool = (strike_stage == StrikeStage.BALL_CONTACT)
	strike_stage = StrikeStage.NONE
	_active_pes_action = PesAction.NONE
	_pes_power = 0.0
	is_charging_shot = false
	shot_power_ratio = 0.0
	shot_spin_ratio = 0.0
	_nss_reticle = Vector2.ZERO
	_hide_pes_under_bar()
	if not is_set_piece_mode:
		is_lob_mode = false
		_set_aim_mode(false)
		aim_line.visible = false
	pass_preview_line.visible = false
	if _through_marker != null:
		_through_marker.visible = false
	power_bar_updated.emit(false, 0.0, SWEET_CENTER, 0.18, false)
	nss_ball_updated.emit(false, _nss_ball_center, Vector2.ZERO, 0.80, -1.0, 0.0, "")
	if was_nss:
		nss_stage_changed.emit(false)
	shot_metrics_changed.emit(0.0, 0.0, false, false)

func _on_ball_owner_changed(new_owner: Node2D, _prev_owner: Node2D) -> void:
	_volley_expired_for_ball = false
	if new_owner != self and (is_aim_mode or is_charging_shot or strike_stage != StrikeStage.NONE):
		_cancel_shot_and_aim()

func _play_squash_pop(target_scale: Vector2) -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	scale = target_scale
	_scale_tween = create_tween()
	_scale_tween.set_ignore_time_scale(true)
	_scale_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _is_opponent_in_possession() -> bool:
	return ball != null and is_instance_valid(ball.holder) and ball.holder is AIFootballer and (ball.holder as AIFootballer).team_id == 1

func _is_teammate_in_possession() -> bool:
	return ball != null and is_instance_valid(ball.holder) and ball.holder is AIFootballer and (ball.holder as AIFootballer).team_id == 0

func _update_number_label_pose() -> void:
	if number_label == null:
		return
	var rot: float = MatchCamera.active_camera_rotation
	number_label.rotation = rot
	if absf(rot) < 0.1:
		number_label.position = Vector2(-8.0, -21.0)
	else:
		number_label.position = Vector2(12.0, -7.0)

func _update_visual_facing() -> void:
	if facing_indicator != null and facing_dir.length_squared() > 0.001:
		facing_indicator.rotation = facing_dir.angle()
