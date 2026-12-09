class_name SoccerBall
extends CharacterBody2D

signal owner_changed(new_owner: Node2D, previous_owner: Node2D)
signal kicked(kicker: Node2D, direction: Vector2, speed: float, spin: float, kick_kind: StringName)
signal post_hit(impact_speed: float)
signal out_of_bounds(kind: StringName, exit_pos: Vector2, last_team: int)
signal pass_completed(passer: Node2D, receiver: Node2D, kick_kind: StringName, distance: float, is_forward: bool)
signal pass_intercepted(passer: Node2D, interceptor: Node2D)
signal gk_parried(gk_node: Node2D, rebound_pos: Vector2)

@export var ground_friction: float = 210.0
@export var air_drag: float = 48.0
@export var spin_decay: float = 2.4
@export var magnus_strength: float = 3.1
@export var post_bounciness: float = 0.78
@export var gravity_z: float = 210.0
@export var ground_bounce_z: float = 0.45

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var ball_visual: Polygon2D = $BallPolygon

var holder: Node2D = null
var last_touch_node: Node2D = null
var last_touch_team: int = -1
var last_passer_node: Node2D = null
var last_passer_team: int = -1
var prev_passer_node: Node2D = null
var last_kick_kind: StringName = &""
var last_kick_origin: Vector2 = Vector2.ZERO
var last_kick_had_pending_eval: bool = false

# 2.5D Yükseklik Fiziği (Aşırtma / Havadan Orta & Ayrı Zemin Gölgesi)
var height_z: float = 0.0
var vel_z: float = 0.0
var wind_vector: Vector2 = Vector2.ZERO # Dünya ekseninde rüzgar kuvveti (px/s^2) — havada & uzun şutlarda topu saptırır!

var spin: float = 0.0
var _dribble_facing: Vector2 = Vector2.RIGHT
var _dribble_pulse: float = 0.0
var _pickup_cooldown: float = 0.0
var _ignore_claimer: Node2D = null
var _gk_shield_timer: float = 0.0
var _out_reported: bool = false
var _feint_push_timer: float = 0.0
var _shadow_poly: Polygon2D = null
var _trail_line: Line2D = null
var _trail_points: PackedVector2Array = PackedVector2Array()
var _trail_sample_accum: float = 0.0
var _boot_trail_tint: Color = Color(0.0, 0.0, 0.0, 0.0)

const MAX_TRAIL_POINTS: int = 13
const BALL_SPRITE_PATH: String = "res://assets/sprites/match/soccer_ball_spin.png"
const VFX_WET_SPLASH: String = "res://assets/sprites/vfx/splash_ice.png"
const VFX_TURF_SPLASH: String = "res://assets/sprites/vfx/splash_nature.png"
const VFX_GROUND_DUST: String = "res://assets/sprites/vfx/dust_nature.png"

var _ball_sprite: Sprite2D = null
var _spin_frame_accum: float = 0.0
var is_wet_pitch: bool = false
var _wet_spray_cd: float = 0.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	_create_ground_shadow()
	_setup_ball_visual()
	_create_motion_trail()

func _setup_ball_visual() -> void:
	if ResourceLoader.exists(BALL_SPRITE_PATH):
		var tex: Texture2D = load(BALL_SPRITE_PATH) as Texture2D
		if tex != null:
			_ball_sprite = Sprite2D.new()
			_ball_sprite.name = "BallSprite"
			_ball_sprite.texture = tex
			_ball_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_ball_sprite.hframes = 4 if tex.get_width() >= tex.get_height() * 4 else 1
			_ball_sprite.frame = 0
			_ball_sprite.z_index = 1
			add_child(_ball_sprite)
			if ball_visual != null:
				ball_visual.visible = false
			return
	_create_ball_pattern()

func _get_ball_visual_offset() -> Vector2:
	if _ball_sprite != null:
		return _ball_sprite.position
	if ball_visual != null:
		return ball_visual.position
	return Vector2.ZERO

func _advance_ball_spin(delta: float, speed_val: float, spin_val: float) -> void:
	if _ball_sprite != null:
		if _ball_sprite.hframes > 1:
			var step: float = (speed_val * 0.08 + absf(spin_val) * 14.0) * delta
			var dir_sign: float = -1.0 if (velocity.x < -4.0 or spin_val < -0.25) else 1.0
			_spin_frame_accum += step * dir_sign
			_ball_sprite.frame = posmod(int(floor(_spin_frame_accum)), _ball_sprite.hframes)
	elif ball_visual != null:
		ball_visual.rotation += (speed_val * 0.095 + spin_val * 14.0) * delta

func _create_ground_shadow() -> void:
	_shadow_poly = Polygon2D.new()
	_shadow_poly.name = "BallShadow"
	_shadow_poly.color = Color(0.0, 0.0, 0.0, 0.42)
	_shadow_poly.z_index = -1
	# Elips zemin gölgesi (GDD 5.1 standartları)
	_shadow_poly.polygon = PackedVector2Array([
		Vector2(0, -3.5), Vector2(2.4, -2.5), Vector2(3.2, 0), Vector2(2.4, 2.5),
		Vector2(0, 3.5), Vector2(-2.4, 2.5), Vector2(-3.2, 0), Vector2(-2.4, -2.5)
	])
	add_child(_shadow_poly)

func _create_ball_pattern() -> void:
	if ball_visual == null:
		return
	# Topun dönüşünü ve falsosunu gözle okunur yapan klasik siyah beşgen yama + parlama
	var patch := Polygon2D.new()
	patch.name = "SpinPatch"
	patch.color = Color(0.14, 0.16, 0.22, 0.92)
	patch.polygon = PackedVector2Array([
		Vector2(0.0, -2.0), Vector2(1.9, -0.6), Vector2(1.2, 1.6),
		Vector2(-1.2, 1.6), Vector2(-1.9, -0.6)
	])
	patch.position = Vector2(0.6, 0.3)
	ball_visual.add_child(patch)

	var dot := Polygon2D.new()
	dot.name = "SpinAccent"
	dot.color = Color(0.18, 0.20, 0.28, 0.78)
	dot.polygon = PackedVector2Array([
		Vector2(-1.1, -0.9), Vector2(1.1, -0.9), Vector2(1.1, 0.9), Vector2(-1.1, 0.9)
	])
	dot.position = Vector2(-2.1, -1.8)
	ball_visual.add_child(dot)

func _create_motion_trail() -> void:
	_trail_line = Line2D.new()
	_trail_line.name = "BallMotionTrail"
	_trail_line.top_level = true
	_trail_line.z_as_relative = false
	_trail_line.z_index = 2
	_trail_line.width = 4.4
	_trail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_trail_line.joint_mode = Line2D.LINE_JOINT_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.12))
	curve.add_point(Vector2(1.0, 1.0))
	_trail_line.width_curve = curve
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.set_offset(1, 1.0)
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.85))
	_trail_line.gradient = grad
	_trail_line.visible = false
	add_child(_trail_line)

func set_boot_trail_tint(col: Color) -> void:
	_boot_trail_tint = col

func set_wet_pitch(wet: bool) -> void:
	is_wet_pitch = wet
	_wet_spray_cd = 0.0

func _spawn_ball_vfx(
	sheet_path: String,
	hframes: int,
	fps: float,
	sc: float,
	tint: Color,
	z_ord: int,
	drift: Vector2 = Vector2.ZERO
) -> PixelVFX:
	var p_node: Node = get_parent()
	if p_node == null or not is_instance_valid(p_node) or not is_visible_in_tree():
		return null
	var fx: PixelVFX = PixelVFX.spawn_one_shot(
		p_node,
		sheet_path,
		hframes,
		fps,
		global_position,
		Vector2(sc, sc),
		tint,
		z_ord,
		drift
	)
	if fx != null:
		fx.rotation = MatchCamera.active_camera_rotation
	return fx

func _clear_trail() -> void:
	_trail_points.clear()
	_trail_sample_accum = 0.0
	_boot_trail_tint = Color(0.0, 0.0, 0.0, 0.0)
	if _trail_line != null:
		_trail_line.clear_points()
		_trail_line.visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_clear_trail()

func _update_motion_trail(delta: float, speed: float) -> void:
	if _trail_line == null:
		return
	if not is_visible_in_tree():
		_trail_line.visible = false
		return

	var visual_pos: Vector2 = global_position + _get_ball_visual_offset()
	var is_shot_active: bool = (not is_instance_valid(holder) and speed > 92.0)

	if is_shot_active:
		_trail_sample_accum += delta
		if _trail_points.is_empty() or _trail_sample_accum >= 0.014:
			_trail_sample_accum = 0.0
			_trail_points.append(visual_pos)
			while _trail_points.size() > MAX_TRAIL_POINTS:
				_trail_points.remove_at(0)
		else:
			_trail_points[_trail_points.size() - 1] = visual_pos

		# Renk: Özel krampon izi > Güçlü şut altın alev > falsolu şut camgöbeği > hızlı pas temiz beyaz!
		var base_col: Color = Color(0.95, 0.98, 1.0, 0.48)
		var is_shot_kind: bool = (last_kick_kind == &"shot" or last_kick_kind == &"shot_lob" or last_kick_kind == &"volley")
		if is_shot_kind and _boot_trail_tint.a > 0.05 and speed > 145.0:
			base_col = _boot_trail_tint
		elif is_shot_kind and speed > 175.0:
			base_col = Color(1.0, 0.84, 0.28, 0.82) if absf(spin) <= 0.36 else Color(0.32, 0.96, 1.0, 0.84)
		elif absf(spin) > 0.32:
			base_col = Color(0.32, 0.95, 1.0, 0.72)
		elif speed > 265.0:
			base_col = Color(1.0, 0.86, 0.34, 0.78)

		_trail_line.default_color = base_col
		_trail_line.width = lerpf(3.2, 5.4, clampf((speed - 95.0) / 260.0, 0.0, 1.0))
		_trail_line.z_index = 3 if height_z > 4.0 else 2
		_trail_line.points = _trail_points
		_trail_line.visible = (_trail_points.size() >= 2)
	else:
		if _trail_points.size() > 0:
			_trail_points.remove_at(0)
			if _trail_points.size() >= 2:
				_trail_line.points = _trail_points
				_trail_line.visible = true
			else:
				_clear_trail()

func is_airborne_high() -> bool:
	# Top 8.5 birimin üstündeyken yerdeki savunmacılar kesemez (Aşırtma / Orta!)
	return height_z > 8.5

func is_airborne_over_gk() -> bool:
	# Kaleci uzanma yüksekliği daha fazladır; gerçekçi aşırtma yüksekliği
	return height_z > 13.5

func _physics_process(delta: float) -> void:
	if _pickup_cooldown > 0.0:
		_pickup_cooldown = maxf(_pickup_cooldown - delta, 0.0)
		if _pickup_cooldown <= 0.0:
			_ignore_claimer = null

	if _gk_shield_timer > 0.0:
		_gk_shield_timer = maxf(_gk_shield_timer - delta, 0.0)

	if _feint_push_timer > 0.0:
		_feint_push_timer = maxf(_feint_push_timer - delta, 0.0)
	if _wet_spray_cd > 0.0:
		_wet_spray_cd = maxf(_wet_spray_cd - delta, 0.0)

	if is_instance_valid(holder):
		if not collision_shape.disabled:
			collision_shape.disabled = true
		height_z = 0.0
		vel_z = 0.0
		_update_dribble_physics(delta)
		_advance_ball_spin(delta, velocity.length(), 0.0)
		_update_height_visuals()
		_update_motion_trail(delta, 0.0)
		_check_out_of_bounds()
		return

	if collision_shape.disabled:
		collision_shape.disabled = false

	# 2.5D Dikey Yükseklik Entegrasyonu (Aşırtma / Sekme)
	if height_z > 0.0 or vel_z > 0.0:
		vel_z -= gravity_z * delta
		height_z += vel_z * delta
		if height_z <= 0.0:
			height_z = 0.0
			if absf(vel_z) > 26.0:
				vel_z = -vel_z * ground_bounce_z
				velocity *= 0.86
				if is_wet_pitch:
					_spawn_ball_vfx(VFX_WET_SPLASH, 8, 18.0, 0.58, Color(0.84, 0.96, 1.0, 0.88), 3)
					_spawn_ball_vfx(VFX_TURF_SPLASH, 8, 16.0, 0.42, Color(0.76, 1.0, 0.82, 0.72), 2)
				else:
					_spawn_ball_vfx(VFX_GROUND_DUST, 6, 16.0, 0.36, Color(0.86, 0.96, 0.78, 0.65), 2)
			else:
				vel_z = 0.0

	var current_speed: float = velocity.length()
	if current_speed > 0.5:
		if absf(spin) > 0.01:
			velocity = velocity.rotated(spin * magnus_strength * delta)
		# Rüzgar etkisi: Havadayken tam güçle, yerden sert uzun vuruşlarda hafifçe saptırır!
		if wind_vector.length_squared() > 0.25:
			var wind_mult: float = 1.0 if height_z > 1.5 else (0.28 if current_speed > 170.0 else 0.0)
			if wind_mult > 0.0:
				velocity += wind_vector * wind_mult * delta
		# Havadayken sürtünme çok daha azdır (gerçekçi aşırtma süzülüşü!)
		var active_drag: float = air_drag if height_z > 0.5 else ground_friction
		velocity = velocity.move_toward(Vector2.ZERO, active_drag * delta)
		spin = move_toward(spin, 0.0, spin_decay * delta)

		_advance_ball_spin(delta, current_speed, spin)
		if is_wet_pitch and height_z <= 1.0 and current_speed > 130.0 and _wet_spray_cd <= 0.0:
			_wet_spray_cd = 0.095
			var sp_sc: float = lerpf(0.32, 0.54, clampf((current_speed - 130.0) / 220.0, 0.0, 1.0))
			_spawn_ball_vfx(VFX_WET_SPLASH, 8, 20.0, sp_sc, Color(0.84, 0.96, 1.0, 0.76), 2, -velocity.normalized() * 14.0)

		var collision: KinematicCollision2D = move_and_collide(velocity * delta)
		if collision != null:
			var normal: Vector2 = collision.get_normal()
			var col_obj: Object = collision.get_collider()
			var is_net_wall: bool = (col_obj is Node and ("GoalBack" in (col_obj as Node).name or "GoalSide" in (col_obj as Node).name))
			if is_net_wall:
				velocity = velocity.bounce(normal) * 0.25
				spin *= 0.20
			else:
				velocity = velocity.bounce(normal) * post_bounciness
				spin *= 0.45
				post_hit.emit(current_speed)
	else:
		velocity = Vector2.ZERO
		spin = 0.0

	_update_height_visuals()
	_update_motion_trail(delta, velocity.length())
	_check_out_of_bounds()

func _update_height_visuals() -> void:
	# Dinamik kamera açısına göre topun ekran YUKARI yönünde süzülüşü (Yatayda -Y, Duran top kale arkasında +X!)
	var h_ratio: float = clampf(height_z / 34.0, 0.0, 1.0)
	var up_dir: Vector2 = Vector2(0.0, -1.0).rotated(MatchCamera.active_camera_rotation)
	var offset_pos: Vector2 = up_dir * (height_z * 0.46)
	var s: float = lerpf(1.0, 1.65, h_ratio)
	var z_val: int = 4 if height_z > 4.0 else 1
	if _ball_sprite != null:
		_ball_sprite.position = offset_pos
		_ball_sprite.scale = Vector2(s, s)
		_ball_sprite.z_index = z_val
	elif ball_visual != null:
		ball_visual.position = offset_pos
		ball_visual.scale = Vector2(s, s)
		ball_visual.z_index = z_val

	if _shadow_poly != null:
		var sh_scale: float = lerpf(1.0, 0.55, h_ratio)
		_shadow_poly.scale = Vector2(sh_scale, sh_scale)
		_shadow_poly.color.a = lerpf(0.42, 0.18, h_ratio)

func _update_dribble_physics(delta: float) -> void:
	var carrier_vel: Vector2 = Vector2.ZERO
	if is_instance_valid(holder) and holder is CharacterBody2D:
		carrier_vel = (holder as CharacterBody2D).velocity

	var carrier_speed: float = carrier_vel.length()
	var move_dir: Vector2 = carrier_vel.normalized() if carrier_speed > 8.0 else _dribble_facing
	if carrier_speed > 10.0:
		_dribble_facing = _dribble_facing.slerp(move_dir, clampf(12.0 * delta, 0.0, 1.0)).normalized()
		_dribble_pulse += delta * (carrier_speed * 0.14)
	else:
		_dribble_pulse = 0.0

	var speed_ratio: float = clampf(carrier_speed / 120.0, 0.0, 1.0)
	var touch_wave: float = absf(sin(_dribble_pulse)) * 5.2 * speed_ratio
	var feint_extra: float = 8.0 if _feint_push_timer > 0.0 else 0.0
	var desired_dist: float = lerpf(9.5, 13.5, speed_ratio) + touch_wave + feint_extra

	var target_pos: Vector2 = holder.global_position + _dribble_facing * desired_dist
	var follow_rate: float = lerpf(18.0, 13.5, speed_ratio)
	var t: float = 1.0 - exp(-follow_rate * delta)
	global_position = global_position.lerp(target_pos, t)
	velocity = carrier_vel
	spin = 0.0

func _check_out_of_bounds() -> void:
	if _out_reported:
		return
	var x: float = global_position.x
	var y: float = global_position.y
	var half_w: float = TacticsHelper.PITCH_HALF_W
	var half_h: float = TacticsHelper.PITCH_HALF_H
	var goal_h: float = TacticsHelper.GOAL_HALF_H

	if absf(y) > half_h + 4.0:
		_out_reported = true
		var prev_holder: Node2D = holder if is_instance_valid(holder) else null
		holder = null
		owner_changed.emit(null, prev_holder)
		out_of_bounds.emit(&"throw_in", Vector2(clampf(x, -half_w + 18.0, half_w - 18.0), signf(y) * (half_h - 6.0)), last_touch_team)
		return

	if absf(x) > half_w + 4.0 and absf(y) > goal_h + 2.0:
		_out_reported = true
		var prev_holder: Node2D = holder if is_instance_valid(holder) else null
		holder = null
		owner_changed.emit(null, prev_holder)
		var side_team: int = 0 if x < 0.0 else 1
		var kind: StringName = &"corner" if last_touch_team == side_team else &"goal_kick"
		out_of_bounds.emit(kind, global_position, last_touch_team)

func clear_actor_references() -> void:
	holder = null
	last_touch_node = null
	last_touch_team = -1
	last_passer_node = null
	last_passer_team = -1
	prev_passer_node = null
	_ignore_claimer = null
	last_kick_had_pending_eval = false

func trigger_feint_touch(feint_dir: Vector2) -> void:
	if feint_dir.length_squared() > 0.01:
		_dribble_facing = feint_dir.normalized()
	_feint_push_timer = 0.22
	if is_instance_valid(holder):
		global_position = holder.global_position + _dribble_facing * 15.0

func is_gk_shielded() -> bool:
	return _gk_shield_timer > 0.0

func can_be_claimed_by(candidate: Node2D, is_goalkeeper: bool = false) -> bool:
	if _out_reported:
		return false
	if is_instance_valid(holder):
		return false
	if is_goalkeeper:
		if is_airborne_over_gk():
			return false
	else:
		if is_airborne_high():
			return false
	if _pickup_cooldown > 0.0 and is_instance_valid(_ignore_claimer) and candidate == _ignore_claimer:
		return false
	return true

func claim(new_holder: Node2D, team_id: int, initial_facing: Vector2, is_goalkeeper: bool = false) -> void:
	if not is_instance_valid(new_holder) or holder == new_holder or _out_reported:
		return
	var prev_holder: Node2D = holder if is_instance_valid(holder) else null

	if is_instance_valid(last_passer_node) and new_holder != last_passer_node and team_id == last_passer_team:
		prev_passer_node = last_passer_node
	elif team_id != last_passer_team:
		prev_passer_node = null

	if last_kick_had_pending_eval and is_instance_valid(last_passer_node) and new_holder != last_passer_node:
		last_kick_had_pending_eval = false
		if team_id == last_passer_team:
			var dist: float = last_kick_origin.distance_to(new_holder.global_position)
			var is_fwd: bool = (new_holder.global_position.x - last_kick_origin.x) > 12.0 if team_id == 0 else (new_holder.global_position.x - last_kick_origin.x) < -12.0
			pass_completed.emit(last_passer_node, new_holder, last_kick_kind, dist, is_fwd)
		else:
			pass_intercepted.emit(last_passer_node, new_holder)

	holder = new_holder
	height_z = 0.0
	vel_z = 0.0
	last_touch_node = new_holder
	last_touch_team = team_id
	if is_goalkeeper:
		_gk_shield_timer = 0.65
	if initial_facing.length_squared() > 0.01:
		_dribble_facing = initial_facing.normalized()
	velocity = Vector2.ZERO
	spin = 0.0
	_clear_trail()
	owner_changed.emit(holder, prev_holder)

func update_dribble_facing(facing: Vector2) -> void:
	if facing.length_squared() > 0.01:
		_dribble_facing = facing.normalized()

func kick(
	kicker: Node2D,
	kicker_team: int,
	direction: Vector2,
	launch_speed: float,
	curve_spin: float,
	kick_kind: StringName = &"shot",
	loft_velocity_z: float = 0.0
) -> void:
	var prev_holder: Node2D = holder if is_instance_valid(holder) else null
	holder = null
	_gk_shield_timer = 0.0
	_ignore_claimer = kicker
	_pickup_cooldown = 0.28
	last_touch_node = kicker
	last_touch_team = kicker_team
	last_passer_node = kicker
	last_passer_team = kicker_team
	last_kick_kind = kick_kind
	last_kick_origin = global_position
	last_kick_had_pending_eval = (kick_kind == &"pass_direct" or kick_kind == &"pass_through" or kick_kind == &"ai_pass" or kick_kind == &"pass_lob" or kick_kind == &"ai_cross")

	var dir_norm: Vector2 = direction.normalized() if direction.length_squared() > 0.001 else _dribble_facing
	if is_instance_valid(kicker):
		global_position = kicker.global_position + dir_norm * 12.0
		reset_physics_interpolation()
	_clear_trail()
	velocity = dir_norm * launch_speed
	spin = curve_spin
	height_z = 1.0 if loft_velocity_z > 0.0 else 0.0
	vel_z = loft_velocity_z
	if is_wet_pitch:
		_spawn_ball_vfx(VFX_WET_SPLASH, 8, 18.0, 0.52, Color(0.86, 0.96, 1.0, 0.85), 3)
	owner_changed.emit(null, prev_holder)
	kicked.emit(kicker, dir_norm, launch_speed, curve_spin, kick_kind)

func pass_to(
	passer: Node2D,
	passer_team: int,
	target_pos: Vector2,
	curve_spin: float = 0.0,
	kick_kind: StringName = &"pass_direct",
	min_spd: float = 175.0,
	max_spd: float = 340.0,
	loft_z: float = 0.0
) -> void:
	var to_target: Vector2 = target_pos - global_position
	var dist: float = to_target.length()
	var drag_used: float = air_drag if loft_z > 0.0 else ground_friction
	var needed_speed: float = sqrt(2.0 * drag_used * dist + 72.0 * 72.0)
	var final_speed: float = clampf(needed_speed, min_spd, max_spd)
	var dir: Vector2 = to_target.normalized() if dist > 1.0 else _dribble_facing
	kick(passer, passer_team, dir, final_speed, curve_spin, kick_kind, loft_z)

func parry_rebound(gk_node: Node2D, gk_team: int, out_dir: Vector2, rebound_speed: float = 138.0) -> void:
	# Kaleci sert şutu çeldi: top kontrol edilmeden ceza sahasına seker (karambol / dönen top fırsatı!)
	var prev_holder: Node2D = holder if is_instance_valid(holder) else null
	holder = null
	_gk_shield_timer = 0.0
	_ignore_claimer = gk_node
	_pickup_cooldown = 0.42
	last_touch_node = gk_node
	last_touch_team = gk_team
	last_kick_kind = &"rebound"
	last_kick_had_pending_eval = false
	height_z = 5.0
	vel_z = 56.0
	var dir_norm: Vector2 = out_dir.normalized() if out_dir.length_squared() > 0.001 else Vector2.LEFT
	velocity = dir_norm * rebound_speed
	spin = randf_range(-0.35, 0.35)
	owner_changed.emit(null, prev_holder)
	gk_parried.emit(gk_node, global_position)

func knock_loose(tackler: Node2D, tackler_team: int, push_dir: Vector2, impulse_speed: float = 140.0) -> void:
	var prev_holder: Node2D = holder if is_instance_valid(holder) else null
	holder = null
	_gk_shield_timer = 0.0
	_ignore_claimer = prev_holder
	_pickup_cooldown = 0.55
	last_touch_node = tackler
	last_touch_team = tackler_team
	last_kick_had_pending_eval = false
	height_z = 0.0
	vel_z = 0.0
	var dir_norm: Vector2 = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector2.LEFT
	velocity = dir_norm * impulse_speed
	spin = 0.0
	owner_changed.emit(null, prev_holder)

func reset_to(pos: Vector2) -> void:
	var prev_holder: Node2D = holder if is_instance_valid(holder) else null
	holder = null
	_out_reported = false
	_gk_shield_timer = 0.0
	_ignore_claimer = null
	_pickup_cooldown = 0.18
	last_touch_node = null
	last_touch_team = -1
	last_passer_node = null
	last_passer_team = -1
	prev_passer_node = null
	last_kick_had_pending_eval = false
	height_z = 0.0
	vel_z = 0.0
	velocity = Vector2.ZERO
	spin = 0.0
	global_position = pos
	_clear_trail()
	_update_height_visuals()
	reset_physics_interpolation()
	owner_changed.emit(null, prev_holder)

static func simulate_trajectory(
	start_pos: Vector2,
	direction: Vector2,
	launch_speed: float,
	curve_spin: float,
	friction_val: float,
	spin_decay_val: float,
	magnus_val: float,
	steps: int = 30,
	step_dt: float = 0.032,
	loft_z: float = 0.0,
	grav_z: float = 210.0,
	air_drag_val: float = 48.0,
	wind_vec: Vector2 = Vector2.ZERO
) -> PackedVector2Array:
	var points := PackedVector2Array()
	var pos: Vector2 = start_pos
	var vel: Vector2 = direction.normalized() * launch_speed
	var s: float = curve_spin
	var hz: float = 1.0 if loft_z > 0.0 else 0.0
	var vz: float = loft_z
	points.append(pos)
	for _i in steps:
		if vel.length() <= 2.0:
			break
		if hz > 0.0 or vz > 0.0:
			vz -= grav_z * step_dt
			hz += vz * step_dt
			if hz <= 0.0:
				hz = 0.0
				vz = -vz * 0.45 if absf(vz) > 26.0 else 0.0
		if absf(s) > 0.01:
			vel = vel.rotated(s * magnus_val * step_dt)
		if wind_vec.length_squared() > 0.25:
			var wm: float = 1.0 if hz > 1.5 else (0.28 if vel.length() > 170.0 else 0.0)
			if wm > 0.0:
				vel += wind_vec * wm * step_dt
		var d_val: float = air_drag_val if hz > 0.5 else friction_val
		vel = vel.move_toward(Vector2.ZERO, d_val * step_dt)
		s = move_toward(s, 0.0, spin_decay_val * step_dt)
		pos += vel * step_dt
		# Havadan çizgiyi aktif kamera açısının yukarı yönüne göre kavisli göster
		var up_axis: Vector2 = Vector2(0.0, -1.0).rotated(MatchCamera.active_camera_rotation)
		points.append(pos + up_axis * (hz * 0.46))
	return points
