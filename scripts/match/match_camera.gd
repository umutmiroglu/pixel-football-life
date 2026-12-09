class_name MatchCamera
extends Camera2D

enum CameraMode {
	SIM_WIDE,
	PLAYER_FOLLOW,
	PLAYER_AIM,
	RESOLVE_BALL,
	GOAL_CELEBRATION
}

const HORIZONTAL_TV_ROTATION: float = 0.0      # Klasik PES 2021 Yatay Yayın Kamerası (Soldan -> Sağa hücum!)
const BEHIND_GOAL_ROTATION: float = PI * 0.5   # +90° Duran Top (Frikik / Penaltı) Kale Arkası Açısı!
static var active_camera_rotation: float = 0.0

@export var decay: float = 1.65
@export var max_offset: Vector2 = Vector2(10.0, 7.0)
@export var max_roll: float = 0.045

var primary_target: Node2D = null
var ball_target: Node2D = null
var celebration_target: Node2D = null
var current_mode: CameraMode = CameraMode.PLAYER_FOLLOW
var _base_rotation: float = HORIZONTAL_TV_ROTATION

var trauma: float = 0.0
var _noise_time: float = 0.0
var _zoom_tween: Tween = null
var _target_zoom: Vector2 = Vector2(0.80, 0.80)
var _follow_pos: Vector2 = Vector2.ZERO
var custom_look_offset: Vector2 = Vector2(56.0, 0.0)
var follow_zoom_override: float = 0.80
var aim_zoom_override: float = 0.94
var vision_zoom_mult: float = 1.0
var aim_look_vec: Vector2 = Vector2.ZERO
var ball_follow_blend: float = 0.32

# Premier League Stadyum Gol Sarsıntısı (Büyük takımlarda / dolu statta tribün kamerası sallanması!)
var _pl_shake_timer: float = 0.0
var _pl_shake_duration: float = 0.0
var _pl_shake_amp: float = 0.0
var _pl_shake_freq: float = 20.0
var _pl_shake_phase: float = 0.0

func _ready() -> void:
	ignore_rotation = false
	_base_rotation = HORIZONTAL_TV_ROTATION
	active_camera_rotation = _base_rotation
	rotation = _base_rotation
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()

func setup_targets(p_player: Node2D, p_ball: Node2D, look_offset: Vector2 = Vector2(46.0, 0.0), f_zoom: float = 0.72, a_zoom: float = 0.84, vis_mult: float = 1.0, use_behind_goal: bool = false) -> void:
	primary_target = p_player
	ball_target = p_ball
	custom_look_offset = look_offset
	follow_zoom_override = f_zoom
	aim_zoom_override = a_zoom
	vision_zoom_mult = clampf(vis_mult, 0.76, 1.10)
	_base_rotation = BEHIND_GOAL_ROTATION if use_behind_goal else HORIZONTAL_TV_ROTATION
	active_camera_rotation = _base_rotation
	rotation = _base_rotation
	if primary_target != null:
		_follow_pos = primary_target.global_position + custom_look_offset
		global_position = _follow_pos

func set_camera_mode(mode: CameraMode) -> void:
	current_mode = mode
	var eff_f: float = clampf(follow_zoom_override * vision_zoom_mult, 0.56, 1.05)
	var eff_a: float = clampf(aim_zoom_override * lerpf(1.0, vision_zoom_mult, 0.72), 0.64, 1.12)
	var target_zoom: Vector2 = Vector2(eff_f, eff_f)
	var duration: float = 0.30

	match mode:
		CameraMode.SIM_WIDE:
			target_zoom = Vector2(0.46, 0.46)
			duration = 0.45
		CameraMode.PLAYER_FOLLOW:
			target_zoom = Vector2(eff_f, eff_f)
			duration = 0.28
		CameraMode.PLAYER_AIM:
			target_zoom = Vector2(eff_a, eff_a)
			duration = 0.22
		CameraMode.RESOLVE_BALL:
			var eff_r: float = clampf(0.74 * lerpf(1.0, vision_zoom_mult, 0.55), 0.58, 0.90)
			target_zoom = Vector2(eff_r, eff_r)
			duration = 0.26
		CameraMode.GOAL_CELEBRATION:
			target_zoom = Vector2(1.02, 1.02)
			duration = 0.45

	_target_zoom = target_zoom
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.set_ignore_time_scale(true)
	_zoom_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(self, "zoom", target_zoom, duration)

func punch_zoom(boost: float = 0.09) -> void:
	# Mükemmel çalım, sert şut veya golde kısa sinematik zoom darbesi
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	zoom = _target_zoom + Vector2(boost, boost)
	_zoom_tween = create_tween()
	_zoom_tween.set_ignore_time_scale(true)
	_zoom_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(self, "zoom", _target_zoom, 0.26)

func set_goal_celebration_target(target: Node2D) -> void:
	celebration_target = target
	# Penalti / frikik arkasindaki +90 derece aciyi sevincte duz yayin acisina dondur!
	_base_rotation = HORIZONTAL_TV_ROTATION
	active_camera_rotation = HORIZONTAL_TV_ROTATION
	set_camera_mode(CameraMode.GOAL_CELEBRATION)

func _is_shake_enabled() -> bool:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null:
		return bool(sm.get("screen_shake_enabled"))
	return true

func add_trauma(amount: float) -> void:
	if not _is_shake_enabled():
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)

func trigger_goal_camera_shake(club_tier: String, fan_rep: float, is_clutch: bool, is_home_goal: bool) -> void:
	if not _is_shake_enabled():
		return
	# Küçük kasaba stadında tatlı sevinç; büyük takım/şehir stadında meşhur Premier League tribün kamerası sarsıntısı!
	var intensity: float = 0.28
	if club_tier == "city":
		intensity = 0.88
	elif fan_rep >= 68.0:
		intensity = 0.62
	if is_clutch:
		intensity = minf(intensity + 0.28, 1.15)
	if not is_home_goal:
		intensity *= 0.42

	add_trauma(clampf(0.28 + intensity * 0.34, 0.22, 0.68))
	if intensity >= 0.52:
		_pl_shake_duration = lerpf(0.55, 0.95, clampf((intensity - 0.50) / 0.65, 0.0, 1.0))
		_pl_shake_timer = _pl_shake_duration
		_pl_shake_amp = lerpf(2.8, 6.2, clampf((intensity - 0.50) / 0.65, 0.0, 1.0))
		_pl_shake_freq = lerpf(16.0, 21.0, clampf(intensity, 0.0, 1.0))
		_pl_shake_phase = 0.0
		punch_zoom(lerpf(0.05, 0.09, clampf(intensity, 0.0, 1.0)))
	else:
		punch_zoom(0.05 if is_home_goal else 0.025)

func _physics_process(delta: float) -> void:
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	var desired: Vector2 = _follow_pos

	match current_mode:
		CameraMode.SIM_WIDE:
			if is_instance_valid(ball_target):
				desired = ball_target.global_position * 0.65
		CameraMode.PLAYER_FOLLOW:
			if is_instance_valid(primary_target) and is_instance_valid(ball_target):
				var focus: Vector2 = primary_target.global_position.lerp(ball_target.global_position, clampf(ball_follow_blend, 0.25, 0.72))
				desired = focus + custom_look_offset
		CameraMode.PLAYER_AIM:
			if is_instance_valid(primary_target):
				var look_delta: Vector2 = aim_look_vec.limit_length(62.0) if aim_look_vec.length_squared() > 1.0 else (get_global_mouse_position() - primary_target.global_position).limit_length(55.0)
				desired = primary_target.global_position + custom_look_offset * 0.85 + look_delta * 0.42
		CameraMode.RESOLVE_BALL:
			if is_instance_valid(ball_target):
				desired = ball_target.global_position + Vector2(22.0, 0.0)
		CameraMode.GOAL_CELEBRATION:
			if is_instance_valid(celebration_target):
				desired = celebration_target.global_position + Vector2(8.0, 0.0)
			elif is_instance_valid(primary_target):
				desired = primary_target.global_position
			desired.x = clampf(desired.x, -340.0, 340.0)
			desired.y = clampf(desired.y, -165.0, 165.0)

	var follow_rate: float = 6.0 if current_mode == CameraMode.SIM_WIDE else (7.2 if current_mode == CameraMode.GOAL_CELEBRATION else 9.0)
	var t: float = 1.0 - exp(-follow_rate * real_dt)
	_follow_pos = _follow_pos.lerp(desired, t)
	global_position = _follow_pos

func _process(delta: float) -> void:
	if trauma <= 0.0 and _pl_shake_timer <= 0.0:
		offset = Vector2.ZERO
		rotation = _base_rotation
		return
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	var total_off := Vector2.ZERO
	var total_roll: float = 0.0

	if trauma > 0.0:
		trauma = maxf(trauma - decay * real_dt, 0.0)
		var shake: float = trauma * trauma
		_noise_time += real_dt * 34.0
		total_off += Vector2(
			max_offset.x * shake * sin(_noise_time * 1.7),
			max_offset.y * shake * sin(_noise_time * 2.3)
		)
		total_roll += max_roll * shake * sin(_noise_time * 1.1)

	if _pl_shake_timer > 0.0:
		_pl_shake_timer = maxf(_pl_shake_timer - real_dt, 0.0)
		var env: float = clampf(_pl_shake_timer / maxf(_pl_shake_duration, 0.01), 0.0, 1.0)
		env = env * env
		_pl_shake_phase += real_dt * _pl_shake_freq
		# Premier League tribün kamerası sarsıntısı: ekran dikeyinde ağır zıplama!
		var up_axis: Vector2 = Vector2(0.0, -1.0).rotated(_base_rotation)
		var right_axis: Vector2 = Vector2(1.0, 0.0).rotated(_base_rotation)
		total_off += up_axis * (sin(_pl_shake_phase * 2.15) * _pl_shake_amp * env)
		total_off += right_axis * (cos(_pl_shake_phase * 1.45) * (_pl_shake_amp * 0.40) * env)
		total_roll += sin(_pl_shake_phase * 1.3) * 0.012 * env

	offset = total_off
	rotation = _base_rotation + total_roll
	if trauma <= 0.0 and _pl_shake_timer <= 0.0:
		offset = Vector2.ZERO
		rotation = _base_rotation
