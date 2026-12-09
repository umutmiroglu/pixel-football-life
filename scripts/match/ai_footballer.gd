class_name AIFootballer
extends CharacterBody2D

signal tackle_attempted(defender: AIFootballer, target: Node2D, succeeded: bool)
signal shot_fired(shooter: AIFootballer, team_id: int)
signal pass_sent(passer: AIFootballer, target: Node2D, team_id: int)

enum AIState {
	POSITIONING,
	RECEIVE_PASS,   # Kendisine atılan pasın/ara pasının düşeceği noktaya %118 depar atar!
	CARRY_BALL,
	JOCKEY_CONTAIN,
	PRESS_CARRIER,
	CHASE_BALL,
	TACKLE_WINDUP,
	ANKLE_BROKEN,
	RECOVER
}

var team_id: int = 0
var shirt_number: int = 1
var slot_label: String = "MO"
var role: TacticsHelper.Role = TacticsHelper.Role.MID
var home_position: Vector2 = Vector2.ZERO
var scenario_run_target: Vector2 = Vector2.ZERO
var stats: FootballerStats = FootballerStats.new()

var ball_ref: SoccerBall = null
var all_footballers: Array[CharacterBody2D] = []
var user_player: MatchPlayer = null

var current_state: AIState = AIState.POSITIONING
var facing_dir: Vector2 = Vector2.RIGHT
var _decision_timer: float = 0.0
var _windup_timer: float = 0.0
var _recover_timer: float = 0.0
var _ankle_slide_dir: Vector2 = Vector2.ZERO
var _tackle_target: Node2D = null
var _is_highlighted: bool = false
var _highlight_tier: int = 0
var _pass_call_boost: float = 0.0
var _receive_target_pos: Vector2 = Vector2.ZERO
var _receive_timer: float = 0.0
var set_piece_frozen: bool = false
var is_penalty_gk: bool = false
var is_nephew_shin_tapin: bool = false
var _gk_sway_t: float = 0.0
var _scripted_pass_target: AIFootballer = null
var _scripted_pass_timer: float = 0.0
var _scripted_pass_done: bool = false
var _celebration_mode: int = 0 # 0=normal, 1=winner mobbing/celebrating, 2=dejected loser
var _celebration_target: Node2D = null
var _celebration_t: float = 0.0
var _celebration_corner: Vector2 = Vector2(436.0, 200.0)

const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")

var _char_visual: ProceduralCharacter = null
var _highlight_ring: Line2D = null
var _open_ring: Line2D = null
var _telegraph_ring: Line2D = null
var _stun_ring: Line2D = null
var _run_arrow: Line2D = null
var _opp_pass_cue: Line2D = null
var _number_label: Label = null

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 3
	add_to_group("footballers")
	_build_visuals()

func configure_scenario_actor(
	p_spawn: ScenarioGenerator.ActorSpawn,
	p_stats: FootballerStats,
	p_ball: SoccerBall,
	p_user: MatchPlayer
) -> void:
	team_id = p_spawn.team_id
	shirt_number = p_spawn.number
	slot_label = p_spawn.label
	role = p_spawn.role
	home_position = p_spawn.pos
	scenario_run_target = p_spawn.run_target
	stats = p_stats
	ball_ref = p_ball
	user_player = p_user
	global_position = p_spawn.pos
	facing_dir = Vector2.RIGHT if team_id == 0 else Vector2.LEFT
	add_to_group("team_%d" % team_id)
	_apply_team_colors()
	reset_physics_interpolation()

func set_roster_reference(roster: Array[CharacterBody2D]) -> void:
	all_footballers = roster

func set_pass_highlighted(enabled: bool, safety_tier: int = 0) -> void:
	_is_highlighted = enabled
	_highlight_tier = safety_tier
	if _highlight_ring != null:
		_highlight_ring.visible = enabled
		if safety_tier == 0:
			_highlight_ring.default_color = Color(0.32, 1.0, 0.58, 0.96)
		elif safety_tier == 1:
			_highlight_ring.default_color = Color(1.0, 0.84, 0.24, 0.96)
		else:
			_highlight_ring.default_color = Color(1.0, 0.34, 0.30, 0.96)

func assign_scripted_opp_pass(target_mate: AIFootballer, delay_sec: float = 1.05) -> void:
	_scripted_pass_target = target_mate
	_scripted_pass_timer = delay_sec
	_scripted_pass_done = false

func trigger_dispossessed() -> void:
	current_state = AIState.RECOVER
	_recover_timer = 0.85
	_scripted_pass_target = null
	_scripted_pass_timer = 0.0
	_tackle_target = null
	_set_telegraph_visible(false)
	if _opp_pass_cue != null:
		_opp_pass_cue.visible = false

func assign_incoming_pass(intercept_spot: Vector2) -> void:
	# Oyuncu bize X veya C ile pas attı! Anında topun buluşma noktasına depara kalk!
	_receive_target_pos = intercept_spot
	_receive_timer = 2.6
	current_state = AIState.RECEIVE_PASS

func receive_pass_call_boost() -> void:
	_pass_call_boost = 2.5

func start_goal_celebration(scorer: Node2D, is_winner_team: bool) -> void:
	_celebration_mode = 1 if is_winner_team else 2
	_celebration_target = scorer
	_celebration_t = randf_range(0.0, 0.3)
	var cx: float = clampf(global_position.x + 65.0, 260.0, 390.0) if team_id == 0 else clampf(global_position.x - 65.0, -390.0, -260.0)
	_celebration_corner = Vector2(cx, 178.0 if global_position.y >= 0.0 else -178.0)
	collision_mask = 0 # Gol sevincinde duvar/direk veya oyunculara takilmasin!
	_set_telegraph_visible(false)
	_set_stun_visible(false)
	if _opp_pass_cue != null:
		_opp_pass_cue.visible = false

func stop_goal_celebration() -> void:
	_celebration_mode = 0
	_celebration_target = null
	collision_mask = 3
	scale = Vector2.ONE

func trigger_ankle_break(old_momentum_dir: Vector2) -> void:
	if role == TacticsHelper.Role.GK:
		return
	current_state = AIState.ANKLE_BROKEN
	_recover_timer = 0.78
	_ankle_slide_dir = old_momentum_dir.normalized() if old_momentum_dir.length_squared() > 0.01 else facing_dir
	_tackle_target = null
	_set_telegraph_visible(false)
	_set_stun_visible(true)

func _physics_process(delta: float) -> void:
	if ball_ref == null:
		return

	if _pass_call_boost > 0.0:
		_pass_call_boost = maxf(_pass_call_boost - delta, 0.0)

	_update_fsm(delta)
	if _celebration_mode == 0:
		_check_ball_interaction()
	_update_run_arrow()
	_update_open_ring()
	if _char_visual != null:
		_char_visual.update_locomotion(velocity, facing_dir, delta, MatchCamera.active_camera_rotation)
	if _number_label != null:
		var rot: float = MatchCamera.active_camera_rotation
		_number_label.rotation = rot
		_number_label.position = Vector2(-8.0, -21.0) if absf(rot) < 0.1 else Vector2(12.0, -7.0)

func _update_fsm(delta: float) -> void:
	var accel: float = 720.0
	var move_spd: float = stats.get_move_speed()

	# Gol Sevinci Koreografisi: Kazanan takım golcüye koşup etrafında zıplar, kaybedenler yıkılır!
	if _celebration_mode != 0:
		var real_dt_c: float = clampf(delta / maxf(Engine.time_scale, 0.01), 0.0, 0.05)
		_celebration_t += real_dt_c
		if _celebration_mode == 1:
			if _celebration_target == self:
				var to_c: Vector2 = _celebration_corner - global_position
				if _celebration_t < 1.1 and to_c.length() > 26.0:
					facing_dir = to_c.normalized()
					velocity = velocity.move_toward(facing_dir * (move_spd * 1.32), accel * 1.4 * real_dt_c)
				else:
					velocity = velocity.move_toward(Vector2.ZERO, accel * real_dt_c)
				var bounce_s: float = 1.0 + absf(sin(_celebration_t * 14.0)) * 0.18
				scale = Vector2(1.0 / sqrt(bounce_s), bounce_s)
			else:
				var tgt_p: Vector2 = _celebration_target.global_position if is_instance_valid(_celebration_target) else _celebration_corner
				var to_sc: Vector2 = tgt_p - global_position
				if to_sc.length() > 24.0:
					facing_dir = to_sc.normalized()
					velocity = velocity.move_toward(facing_dir * (move_spd * 1.28), accel * 1.3 * real_dt_c)
				else:
					velocity = velocity.move_toward(Vector2.ZERO, accel * real_dt_c)
					var bounce_m: float = 1.0 + absf(sin(_celebration_t * 13.0)) * 0.16
					scale = Vector2(1.0 / sqrt(bounce_m), bounce_m)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, accel * 0.6 * real_dt_c)
			scale = Vector2(1.04, 0.90)
		global_position += velocity * real_dt_c
		global_position.x = clampf(global_position.x, -420.0, 415.0)
		global_position.y = clampf(global_position.y, -218.0, 218.0)
		return

	# Duran toplarda (Serbest Vurus / Korner / Penalti) vurus yapilana kadar sabit pozisyon al!
	if set_piece_frozen:
		if _opp_pass_cue != null:
			_opp_pass_cue.visible = false
		if role == TacticsHelper.Role.GK and is_penalty_gk:
			var real_dt_gk: float = delta / maxf(Engine.time_scale, 0.002)
			_gk_sway_t += real_dt_gk
			var sway_y: float = sin(_gk_sway_t * 3.2) * 9.5
			var target_gk := Vector2(home_position.x, clampf(sway_y, -26.0, 26.0))
			global_position = global_position.lerp(target_gk, clampf(real_dt_gk * 6.5, 0.0, 1.0))
			facing_dir = Vector2.LEFT
			velocity = Vector2.ZERO
		else:
			velocity = Vector2.ZERO
			if is_instance_valid(ball_ref):
				var to_b: Vector2 = ball_ref.global_position - global_position
				if to_b.length_squared() > 4.0:
					facing_dir = to_b.normalized()
		return

	if ball_ref.is_gk_shielded() and ball_ref.holder != self and role != TacticsHelper.Role.GK:
		var holder_node: Node2D = ball_ref.holder
		if is_instance_valid(holder_node):
			var away_from_gk: Vector2 = global_position - holder_node.global_position
			if away_from_gk.length() < 38.0:
				var push_dir: Vector2 = away_from_gk.normalized() if away_from_gk.length() > 0.1 else Vector2(-1.0, 0.0)
				_apply_steered_velocity(push_dir, move_spd * 0.85, accel, delta)
				return

	if current_state == AIState.ANKLE_BROKEN:
		_recover_timer -= delta
		velocity = velocity.move_toward(_ankle_slide_dir * 28.0, accel * 0.60 * delta)
		move_and_slide()
		if _recover_timer <= 0.0:
			_set_stun_visible(false)
			current_state = AIState.POSITIONING
		return

	if current_state == AIState.RECOVER:
		_recover_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
		move_and_slide()
		if _recover_timer <= 0.0:
			current_state = AIState.POSITIONING
		return

	if current_state == AIState.TACKLE_WINDUP:
		var real_dt_w: float = delta / maxf(Engine.time_scale, 0.0001)
		var target_aiming_still: bool = (is_instance_valid(user_player) and _tackle_target == user_player and user_player.is_aim_mode and user_player.has_ball())
		# Dibine girdiyse oyuncu durup nişan alsa bile makul gerçek sürede müdahale tamamlanır!
		var tick_w: float = maxf(delta, real_dt_w * 0.55) if target_aiming_still else delta
		_windup_timer -= tick_w
		_set_telegraph_visible(true)
		if is_instance_valid(_tackle_target):
			var aim_pt: Vector2 = ball_ref.global_position if ball_ref.holder == _tackle_target else _tackle_target.global_position
			var lunge_dir: Vector2 = (aim_pt - global_position).normalized()
			facing_dir = lunge_dir
			if target_aiming_still and Engine.time_scale < 0.05:
				# Oyun durmuşken bile dibindeki savunmacı gerçek zamanlı adımla topa uzanır!
				global_position += lunge_dir * (move_spd * 0.48 * tick_w)
			else:
				var slow_comp: float = clampf(tick_w / maxf(delta, 0.0001), 1.0, 2.8) if target_aiming_still else 1.0
				var lunge_spd: float = move_spd * (1.20 if target_aiming_still else 1.05) * slow_comp
				velocity = velocity.move_toward(lunge_dir * lunge_spd, accel * 2.0 * tick_w)
				move_and_slide()
		if _windup_timer <= 0.0:
			_execute_tackle_resolution(false)
		return

	_set_telegraph_visible(false)
	_set_stun_visible(false)

	# 1. Top bizdeyse: Sür, oyuncumuz pas isterse / boştaysa ver-kaç yap, kaleyle %100 karşı karşıyaysa bitir!
	if ball_ref.holder == self:
		_receive_timer = 0.0
		current_state = AIState.CARRY_BALL
		_run_carry_ball(delta, accel)
		return

	# 2. Kendisine atılan pası/ara pasını karşılama deparı!
	if current_state == AIState.RECEIVE_PASS:
		_receive_timer -= delta
		if ball_ref.holder != null or _receive_timer <= 0.0:
			current_state = AIState.POSITIONING
		else:
			# Top yaklaştıysa doğrudan topun kendisine, hala uzaktaysa buluşma noktasına %122 depar at
			var chase_pt: Vector2 = ball_ref.global_position if global_position.distance_to(ball_ref.global_position) < 62.0 else _receive_target_pos.lerp(ball_ref.global_position, 0.35)
			var to_spot: Vector2 = chase_pt - global_position
			if to_spot.length() > 4.0:
				_apply_steered_velocity(to_spot.normalized(), move_spd * 1.22, accel * 1.4, delta)
			else:
				velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
				move_and_slide()
			return

	var ball_team: int = _get_holder_team()
	var dist_to_ball: float = global_position.distance_to(ball_ref.global_position)

	if role == TacticsHelper.Role.GK:
		_run_goalkeeper(delta, move_spd, accel, dist_to_ball)
		return

	if ball_ref.holder == null and _is_closest_teammate_to_ball() and dist_to_ball < 240.0:
		current_state = AIState.CHASE_BALL
		var seek_dir: Vector2 = (ball_ref.global_position - global_position).normalized()
		_apply_steered_velocity(seek_dir, move_spd * 1.06, accel, delta)
		return

	# 3. GERÇEKÇİ SAVUNMA: Yalnızca en yakın 1 rakip kademeli baskı/jockey yapar
	if ball_team != -1 and ball_team != team_id and not ball_ref.is_gk_shielded() and _is_primary_presser(dist_to_ball):
		var carrier_node: Node2D = ball_ref.holder
		if is_instance_valid(user_player) and carrier_node == user_player and user_player.is_in_nss_ball_contact():
			# Büyük NSS topu aşamasında baskı süresi halkası devrededir — savunmacı tehditkâr bekler!
			velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
			move_and_slide()
			return
		var dist_to_actual_ball: float = global_position.distance_to(ball_ref.global_position)
		var is_shielded_behind: bool = _is_carrier_shielding_ball(carrier_node)
		var player_stopped_aiming: bool = (is_instance_valid(user_player) and carrier_node == user_player and user_player.is_aim_mode and user_player.velocity.length() < 10.0)

		# Durduğunda dibimize kadar gelmişse (<= 13.5px) gerçekten topu kapabilsin!
		if (not is_shielded_behind) or (player_stopped_aiming and dist_to_actual_ball <= 13.5):
			if dist_to_actual_ball <= (13.0 if player_stopped_aiming else 11.0):
				_tackle_target = carrier_node
				_execute_tackle_resolution(true)
				return
			if dist_to_actual_ball <= 21.5:
				current_state = AIState.TACKLE_WINDUP
				_tackle_target = carrier_node
				_windup_timer = 0.28
				_set_telegraph_visible(true)
				return

		var own_goal: Vector2 = Vector2(-TacticsHelper.PITCH_HALF_W, 0.0) if team_id == 0 else Vector2(TacticsHelper.PITCH_HALF_W, 0.0)
		var goal_side: Vector2 = (own_goal - carrier_node.global_position).normalized()
		var press_target: Vector2 = ball_ref.global_position + goal_side * (12.0 if player_stopped_aiming else 16.0)
		if is_shielded_behind and not player_stopped_aiming:
			var side_sign: float = 1.0 if global_position.y >= carrier_node.global_position.y else -1.0
			press_target = ball_ref.global_position + Vector2(goal_side.x * 20.0, side_sign * 18.0)

		# Oyuncu durup nişan alıyorken uzaktaki rakip iyice yavaşlar; dibine girince (<= 22px) yaklaşır!
		var jockey_speed: float = move_spd * (0.74 if dist_to_actual_ball > 34.0 else 0.86)
		if player_stopped_aiming and dist_to_actual_ball > 22.0:
			jockey_speed *= 0.42
		current_state = AIState.JOCKEY_CONTAIN if dist_to_actual_ball > 34.0 else AIState.PRESS_CARRIER
		_apply_steered_velocity((press_target - global_position).normalized(), jockey_speed, accel, delta)
		return

	# 4. Akıllı Topsuz Hareket (Takım arkadaşları markajdan kaçar; rakip savunma dinamik çizgi tutar!)
	current_state = AIState.POSITIONING
	var smart_target: Vector2 = _compute_smart_teammate_target() if team_id == 0 else _compute_smart_opponent_target()
	var to_target: Vector2 = smart_target - global_position
	if to_target.length() > 7.0:
		var spd_factor: float = clampf(to_target.length() / 44.0, 0.48, 0.96 if team_id == 0 else 0.78)
		if team_id == 1 and is_instance_valid(user_player) and user_player.is_aim_mode and user_player.has_ball():
			spd_factor *= 0.45
		_apply_steered_velocity(to_target.normalized(), move_spd * spd_factor, accel, delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
		move_and_slide()

func _compute_smart_teammate_target() -> Vector2:
	var tgt: Vector2 = scenario_run_target
	var ball_x: float = ball_ref.global_position.x
	var dist_to_base: float = global_position.distance_to(scenario_run_target)

	# 1. Temel koşu hedefine ulaştıysa donup kalma — boş alana / pas üçgenine dinamik sark!
	var active_tactic: StringName = GameState.active_match_tactic if GameState != null else &"balanced"
	if dist_to_base < 24.0:
		if role == TacticsHelper.Role.FWD:
			var tac_fwd_off: float = 28.0 if active_tactic == &"high_press" else (34.0 if active_tactic == &"counter" else (-26.0 if active_tactic == &"park_bus" else 0.0))
			var push_x: float = clampf(maxf(scenario_run_target.x + 38.0 + tac_fwd_off, ball_x + 115.0 + tac_fwd_off * 0.5), 140.0, 434.0)
			tgt = Vector2(push_x, clampf(scenario_run_target.y * 0.84, -165.0, 165.0))
		elif role == TacticsHelper.Role.MID:
			# Orta saha oyuncusu top orta sahadayken yakın pas üçgeni kurar, hücumda ikinci dalga desteği verir!
			var tac_mid_off: float = 24.0 if active_tactic == &"high_press" else (-18.0 if active_tactic == &"counter" else (-30.0 if active_tactic == &"park_bus" else 0.0))
			var support_off: float = 48.0 if (ball_x < 120.0 and shirt_number != 6) else (-44.0 if shirt_number == 6 else 56.0)
			var support_x: float = clampf(ball_x + support_off + tac_mid_off, -220.0, 350.0)
			tgt = Vector2(support_x, scenario_run_target.y)
		elif role == TacticsHelper.Role.DEF and team_id == 0:
			# Bindirme yapan bek oyuncusu kenardan orta sahaya destek verir!
			var tac_def_off: float = 26.0 if active_tactic == &"high_press" else (-32.0 if active_tactic == &"park_bus" else (-16.0 if active_tactic == &"counter" else 0.0))
			var overlap_x: float = clampf(ball_x + 72.0 + tac_def_off, -170.0, 330.0)
			tgt = Vector2(overlap_x, scenario_run_target.y)

	# 2. Markajdan Kaçış: 54px içindeki rakip savunmacılardan açık çime sıyrıl!
	var peel := Vector2.ZERO
	for other in all_footballers:
		if not is_instance_valid(other) or _get_node_team(other) != 1:
			continue
		if other is AIFootballer and (other as AIFootballer).role == TacticsHelper.Role.GK:
			continue
		var diff: Vector2 = tgt - other.global_position
		var d: float = diff.length()
		if d > 0.5 and d < 54.0:
			peel += (diff / d) * ((54.0 - d) * 0.65)
	tgt += peel

	tgt.x = clampf(tgt.x, -TacticsHelper.PITCH_HALF_W + 34.0, TacticsHelper.PITCH_HALF_W - 38.0)
	tgt.y = clampf(tgt.y, -TacticsHelper.PITCH_HALF_H + 26.0, TacticsHelper.PITCH_HALF_H - 26.0)
	return tgt

func _compute_smart_opponent_target() -> Vector2:
	# Pres senaryosunda pas hedefi olan rakip kendi belirlenen koridoruna sadık kalır
	if _scripted_pass_target != null and not _scripted_pass_done:
		return scenario_run_target

	var ball_x: float = ball_ref.global_position.x
	var ball_y: float = ball_ref.global_position.y

	# Gerçekçi Dinamik Savunma Çizgisi: Top orta sahadayken kale dibine gömülmez!
	if role == TacticsHelper.Role.DEF:
		var line_x: float = clampf(ball_x + 115.0, 148.0, 412.0)
		# Hücum eden en öndeki mavi forvet çok sarkıyorsa çizgiyi hafifçe kademeli tut (ofsayt/kademe dengesi)
		var deepest_att_x: float = ball_x
		for other in all_footballers:
			if is_instance_valid(other) and _get_node_team(other) == 0:
				deepest_att_x = maxf(deepest_att_x, other.global_position.x)
		if deepest_att_x > line_x + 18.0:
			line_x = clampf(lerpf(line_x, deepest_att_x + 22.0, 0.55), 150.0, 416.0)
		var lane_y: float = clampf(lerpf(scenario_run_target.y, ball_y * 0.62, 0.30), -TacticsHelper.PITCH_HALF_H + 30.0, TacticsHelper.PITCH_HALF_H - 30.0)
		return Vector2(line_x, lane_y)

	if role == TacticsHelper.Role.MID:
		var mid_x: float = clampf(ball_x + 54.0, 32.0, 342.0)
		var mid_y: float = clampf(lerpf(scenario_run_target.y, ball_y * 0.55, 0.35), -TacticsHelper.PITCH_HALF_H + 34.0, TacticsHelper.PITCH_HALF_H - 34.0)
		return Vector2(mid_x, mid_y)

	return scenario_run_target

func _is_carrier_shielding_ball(carrier_node: Node2D) -> bool:
	if not is_instance_valid(carrier_node):
		return false
	var dist_def_to_ball: float = global_position.distance_to(ball_ref.global_position)
	var dist_def_to_body: float = global_position.distance_to(carrier_node.global_position)
	var carrier_facing: Vector2 = Vector2.RIGHT
	if carrier_node is MatchPlayer:
		carrier_facing = (carrier_node as MatchPlayer).facing_dir
	elif carrier_node is AIFootballer:
		carrier_facing = (carrier_node as AIFootballer).facing_dir

	var carrier_to_def: Vector2 = (global_position - carrier_node.global_position).normalized()
	var def_is_behind: bool = carrier_facing.dot(carrier_to_def) < 0.08
	return def_is_behind and (dist_def_to_ball > dist_def_to_body - 1.5)

func _run_goalkeeper(delta: float, move_spd: float, accel: float, dist_to_ball: float) -> void:
	if ball_ref.holder == null and dist_to_ball < 72.0 and absf(ball_ref.global_position.x - home_position.x) < 90.0:
		var seek_dir: Vector2 = (ball_ref.global_position - global_position).normalized()
		_apply_steered_velocity(seek_dir, move_spd * 1.12, accel * 1.35, delta)
		return
	var gk_tactic: StringName = GameState.active_match_tactic if (team_id == 0 and GameState != null) else &"balanced"
	var anchor: Vector2 = TacticsHelper.compute_tactical_anchor(
		home_position,
		role,
		team_id,
		ball_ref.global_position,
		false,
		gk_tactic
	)
	var to_anchor: Vector2 = anchor - global_position
	if to_anchor.length() > 3.0:
		_apply_steered_velocity(to_anchor.normalized(), move_spd * 1.12, accel * 1.3, delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, accel * delta)
		move_and_slide()

func _run_carry_ball(delta: float, accel: float) -> void:
	# Pres / Pas Arası senaryosunda rakip top taşıyıcısı okunabilir bir pas niyeti gösterir ve pası atar!
	if team_id == 1 and not _scripted_pass_done and is_instance_valid(_scripted_pass_target):
		_scripted_pass_timer -= delta
		var to_mate: Vector2 = _scripted_pass_target.global_position - global_position
		if to_mate.length_squared() > 4.0:
			facing_dir = to_mate.normalized()
			ball_ref.update_dribble_facing(facing_dir)
		var drift_dir: Vector2 = (scenario_run_target - global_position).normalized() if global_position.distance_to(scenario_run_target) > 8.0 else Vector2.LEFT
		_apply_steered_velocity(drift_dir, stats.get_dribble_speed() * 0.42, accel, delta)
		if _opp_pass_cue != null:
			_opp_pass_cue.visible = (_scripted_pass_timer <= 0.65)
			_opp_pass_cue.points = PackedVector2Array([global_position, _scripted_pass_target.global_position])
		if _scripted_pass_timer <= 0.0:
			_scripted_pass_done = true
			if _opp_pass_cue != null:
				_opp_pass_cue.visible = false
			var aim_pt: Vector2 = _scripted_pass_target.global_position + _scripted_pass_target.velocity * 0.16
			_scripted_pass_target.assign_incoming_pass(aim_pt)
			ball_ref.pass_to(self, team_id, aim_pt, 0.0, &"ai_pass", 155.0, 210.0)
			pass_sent.emit(self, _scripted_pass_target, team_id)
		return

	if _opp_pass_cue != null:
		_opp_pass_cue.visible = false

	var attack_goal: Vector2 = Vector2(TacticsHelper.PITCH_HALF_W, 0.0) if team_id == 0 else Vector2(-TacticsHelper.PITCH_HALF_W, 0.0)
	var to_goal: Vector2 = attack_goal - global_position
	var dist_to_goal: float = to_goal.length()
	var carry_dir: Vector2 = to_goal.normalized()
	var in_finish_zone: bool = (team_id == 0 and (dist_to_goal < 165.0 or (global_position.x >= 336.0 and absf(global_position.y) <= 122.0)))

	# Takım arkadaşımız topu sürerken üstüne gelen rakipten yan açıyla kaçınır!
	if team_id == 0 and role != TacticsHelper.Role.GK:
		var evade := Vector2.ZERO
		for other in all_footballers:
			if not is_instance_valid(other) or _get_node_team(other) != 1:
				continue
			if other is AIFootballer and (other as AIFootballer).role == TacticsHelper.Role.GK:
				continue
			var d_vec: Vector2 = global_position - other.global_position
			var d_len: float = d_vec.length()
			if d_len > 1.0 and d_len < 48.0:
				evade += (d_vec / d_len) * ((48.0 - d_len) / 48.0)
		if evade.length_squared() > 0.01:
			carry_dir = (carry_dir + evade * 0.75).normalized()

	if _decision_timer <= 0.0:
		if is_nephew_shin_tapin and team_id == 0:
			_decision_timer = 0.14
		elif role == TacticsHelper.Role.GK:
			# Kaleci topu alinca oyalanmadan hizlica uzun degaj / uzaklastirma yapar!
			_decision_timer = 0.20 if team_id == 1 else 0.34
		elif team_id == 1:
			# Rakip oyuncular savunma bolgesinde veya baski altinda oyalanmadan direkt uzaklastirir!
			var opp_under_pressure: bool = _is_pressed_by_opponent(95.0)
			if global_position.x > 60.0 or opp_under_pressure:
				_decision_timer = 0.14
			else:
				_decision_timer = 0.28
		elif in_finish_zone:
			_decision_timer = randf_range(0.18, 0.34)
		elif team_id == 0 and global_position.x < 210.0:
			# Orta sahada tiki-taka ritmi: topu ayağında fazla gevelemeden hızlı pas çıkar!
			_decision_timer = randf_range(0.45, 0.78)
		else:
			_decision_timer = randf_range(0.70, 1.10)

	# Oyuncu X / Q / SPACE ile pas istediyse anında geri oyna!
	if team_id == 0 and _pass_call_boost > 0.0:
		_decision_timer = minf(_decision_timer, 0.10)

	_decision_timer -= delta

	var dribble_spd: float = stats.get_dribble_speed() * (0.20 if role == TacticsHelper.Role.GK else 0.92)
	facing_dir = carry_dir
	ball_ref.update_dribble_facing(facing_dir)
	_apply_steered_velocity(carry_dir, dribble_spd, accel, delta)

	if _decision_timer <= 0.0:
		# 0. Baskanin Yegeni (#99): top kaval kemiginden sekip kalecinin ters kosesine yuvarlanir!
		if is_nephew_shin_tapin and team_id == 0:
			var gk_y0: float = _find_opp_gk_y()
			var open_y: float = (TacticsHelper.GOAL_HALF_H - 12.0) if gk_y0 <= 0.0 else (-TacticsHelper.GOAL_HALF_H + 12.0)
			var shin_dir: Vector2 = (Vector2(attack_goal.x + 12.0, open_y) - global_position).normalized()
			ball_ref.kick(self, team_id, shin_dir, 460.0, 0.12, &"ai_shot")
			shot_fired.emit(self, team_id)
			_decision_timer = 0.0
			return

		# 1. Ceza sahasındaysa ve oyuncu pas istemediyse kalecinin TERS köşesine bitir!
		if in_finish_zone and _pass_call_boost <= 0.0:
			var gk_y: float = _find_opp_gk_y()
			var aim_y: float = (-TacticsHelper.GOAL_HALF_H + 11.0) if gk_y >= 0.0 else (TacticsHelper.GOAL_HALF_H - 11.0)
			aim_y += randf_range(-5.0, 5.0)
			var shot_dir: Vector2 = (Vector2(attack_goal.x, aim_y) - global_position).normalized()
			var shot_spd: float = stats.get_max_kick_speed() * randf_range(0.88, 1.04)
			ball_ref.kick(self, team_id, shot_dir, shot_spd, randf_range(-0.26, 0.26), &"ai_shot")
			shot_fired.emit(self, team_id)
			_decision_timer = 0.0
			return

		# 2. Akıllı pas seçimi: Oyuncu pas istediyse veya kanalı açıksa oyuncumuza; kanattan ceza sahasına havadan orta (VOLE/KAFA fırsatı)!
		if team_id == 0 and is_instance_valid(user_player):
			var player_lead: Vector2 = user_player.global_position + user_player.velocity * 0.28
			var player_clear: bool = _is_pass_lane_open(global_position, player_lead)
			var pass_target_node: Node2D = user_player
			var pass_spot: Vector2 = player_lead
			var is_wing_cross: bool = (absf(global_position.y) >= 82.0 and global_position.x >= 265.0 and user_player.is_in_opponent_penalty_box())
			if _pass_call_boost <= 0.0 and not player_clear and not is_wing_cross:
				var alt_mate: AIFootballer = _find_best_open_forward_mate()
				if alt_mate != null:
					pass_target_node = alt_mate
					pass_spot = alt_mate.global_position + alt_mate.velocity * 0.22
					alt_mate.assign_incoming_pass(pass_spot)
			if is_wing_cross and pass_target_node == user_player:
				ball_ref.pass_to(self, team_id, pass_spot, 0.0, &"ai_cross", 165.0, 235.0, 88.0)
			else:
				ball_ref.pass_to(self, team_id, pass_spot, 0.0, &"ai_pass", 185.0, 295.0)
			pass_sent.emit(self, pass_target_node, team_id)
			_pass_call_boost = 0.0
		else:
			# Rakip kaleci ve savunmaci: topu tehlike bolgesinden direkt guclu havadan uzaklastirir!
			var clear_y: float = randf_range(-0.34, 0.34) if role == TacticsHelper.Role.GK else randf_range(-0.44, 0.44)
			var clear_dir: Vector2 = Vector2(-1.0 if team_id == 1 else 1.0, clear_y).normalized()
			var clear_spd: float = 465.0 if role == TacticsHelper.Role.GK else 425.0
			var clear_loft: float = 128.0 if role == TacticsHelper.Role.GK else 96.0
			SoundFX.play_kick()
			ball_ref.kick(self, team_id, clear_dir, clear_spd, 0.0, &"ai_clear", clear_loft)
		_decision_timer = 0.0

func _is_pressed_by_opponent(radius: float) -> bool:
	for other in all_footballers:
		if not is_instance_valid(other) or _get_node_team(other) == team_id:
			continue
		if global_position.distance_to(other.global_position) <= radius:
			return true
	return false

func _find_opp_gk_y() -> float:
	for other in all_footballers:
		if is_instance_valid(other) and other is AIFootballer:
			var oa := other as AIFootballer
			if oa.team_id != team_id and oa.role == TacticsHelper.Role.GK:
				return oa.global_position.y
	return 0.0

func _is_pass_lane_open(from_p: Vector2, to_p: Vector2) -> bool:
	var seg: Vector2 = to_p - from_p
	var len_sq: float = seg.length_squared()
	if len_sq < 100.0:
		return true
	for other in all_footballers:
		if not is_instance_valid(other) or _get_node_team(other) == team_id:
			continue
		var t: float = clampf((other.global_position - from_p).dot(seg) / len_sq, 0.0, 1.0)
		if t > 0.12 and t < 0.90:
			var closest: Vector2 = from_p + seg * t
			if other.global_position.distance_to(closest) < 17.0:
				return false
	return true

func _find_best_open_forward_mate() -> AIFootballer:
	var best: AIFootballer = null
	var best_x: float = global_position.x - 10.0
	for other in all_footballers:
		if other == self or not is_instance_valid(other) or not (other is AIFootballer):
			continue
		var oa := other as AIFootballer
		if oa.team_id != team_id or oa.role == TacticsHelper.Role.GK:
			continue
		if oa.global_position.x > best_x and _is_pass_lane_open(global_position, oa.global_position):
			best_x = oa.global_position.x
			best = oa
	return best

func _execute_tackle_resolution(is_point_blank: bool) -> void:
	_set_telegraph_visible(false)
	var succeeded: bool = false

	if is_instance_valid(_tackle_target) and ball_ref.holder == _tackle_target:
		var dist_ball: float = global_position.distance_to(ball_ref.global_position)
		var stationary_aim_vuln: bool = (
			is_instance_valid(user_player)
			and _tackle_target == user_player
			and user_player.is_aim_mode
			and user_player.velocity.length() < 10.0
			and dist_ball <= 18.5
		)
		if (not _is_carrier_shielding_ball(_tackle_target)) or stationary_aim_vuln:
			if dist_ball <= (20.5 if stationary_aim_vuln else 19.5):
				var running_into_def: bool = false
				if _tackle_target is CharacterBody2D:
					var c_vel: Vector2 = (_tackle_target as CharacterBody2D).velocity
					if c_vel.length() > 15.0:
						var to_def: Vector2 = (global_position - _tackle_target.global_position).normalized()
						if c_vel.normalized().dot(to_def) > 0.42:
							running_into_def = true

				var target_stats: FootballerStats = _get_node_stats(_tackle_target)
				var defender_bonus: float = (26.0 if is_point_blank else 6.0) + (24.0 if running_into_def else 0.0) + (34.0 if stationary_aim_vuln else 0.0)
				var attack_roll: float = float(stats.tackling) + defender_bonus + randf_range(-8.0, 12.0)
				var defend_roll: float = float(target_stats.dribbling) * 0.74 + randf_range(-10.0, 10.0)

				if attack_roll >= defend_roll:
					succeeded = true
					var push_dir: Vector2 = (ball_ref.global_position - global_position).normalized()
					ball_ref.knock_loose(self, team_id, push_dir, 120.0)
					if randf() < (0.85 if stationary_aim_vuln else 0.62):
						ball_ref.claim(self, team_id, push_dir, role == TacticsHelper.Role.GK)

	tackle_attempted.emit(self, _tackle_target, succeeded)
	_tackle_target = null
	current_state = AIState.RECOVER
	_recover_timer = 0.35 if succeeded else 0.75

func _check_ball_interaction() -> void:
	if current_state == AIState.RECOVER or current_state == AIState.TACKLE_WINDUP or current_state == AIState.ANKLE_BROKEN:
		return
	if is_instance_valid(ball_ref.holder):
		return

	var dist: float = global_position.distance_to(ball_ref.global_position)
	var ball_speed: float = ball_ref.velocity.length()
	var control_radius: float = 21.0 if role == TacticsHelper.Role.GK else (17.5 if current_state == AIState.RECEIVE_PASS else 14.0)

	if dist <= control_radius and ball_ref.can_be_claimed_by(self, role == TacticsHelper.Role.GK):
		if role == TacticsHelper.Role.GK and ball_ref.last_touch_team != team_id and ball_speed >= 205.0:
			# Sert şutlarda kaleci topu tutamayıp ceza sahasına çeler -> SEKEN TOP / KARAMBOL fırsatı!
			var parry_prob: float = clampf((ball_speed - 185.0) / 260.0, 0.26, 0.56)
			if randf() < parry_prob:
				var out_x: float = -1.0 if team_id == 1 else 1.0
				var out_y: float = randf_range(-0.62, 0.62)
				ball_ref.parry_rebound(self, team_id, Vector2(out_x, out_y), randf_range(112.0, 165.0))
				current_state = AIState.RECOVER
				_recover_timer = 0.42
				return
		if ball_speed > 245.0 and role != TacticsHelper.Role.GK and ball_ref.last_touch_team != team_id:
			var intercept_chance: float = clampf((float(stats.marking) + float(stats.tackling)) / 240.0, 0.18, 0.68)
			if randf() > intercept_chance:
				return
		ball_ref.claim(self, team_id, facing_dir, role == TacticsHelper.Role.GK)
		_decision_timer = 0.0

func _apply_steered_velocity(seek_dir: Vector2, speed: float, accel: float, delta: float) -> void:
	var separation: Vector2 = Vector2.ZERO
	for other in all_footballers:
		if other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		var dist: float = diff.length()
		if dist > 0.01 and dist < 24.0:
			separation += (diff / dist) * ((24.0 - dist) / 24.0)

	var combined: Vector2 = (seek_dir + separation * 0.65).normalized()
	facing_dir = facing_dir.slerp(combined, clampf(10.0 * delta, 0.0, 1.0)).normalized()
	velocity = velocity.move_toward(combined * speed, accel * delta)
	move_and_slide()

func _is_primary_presser(dist_to_ball: float) -> bool:
	var press_range: float = lerpf(135.0, 210.0, float(stats.marking) / 100.0)
	if dist_to_ball > press_range:
		return false
	for other in all_footballers:
		if other == self or not is_instance_valid(other) or _get_node_team(other) != team_id:
			continue
		if other is AIFootballer:
			var other_ai := other as AIFootballer
			if other_ai.role == TacticsHelper.Role.GK or other_ai.current_state == AIState.ANKLE_BROKEN:
				continue
		if other.global_position.distance_to(ball_ref.global_position) < dist_to_ball:
			return false
	return true

func _is_closest_teammate_to_ball() -> bool:
	var my_dist: float = global_position.distance_to(ball_ref.global_position)
	for other in all_footballers:
		if other == self or not is_instance_valid(other) or _get_node_team(other) != team_id:
			continue
		if other is AIFootballer and (other as AIFootballer).role == TacticsHelper.Role.GK:
			continue
		if other.global_position.distance_to(ball_ref.global_position) < my_dist:
			return false
	return true

func _update_open_ring() -> void:
	if _open_ring == null:
		return
	if team_id != 0 or role == TacticsHelper.Role.GK or _is_highlighted or ball_ref == null or ball_ref.holder == self:
		_open_ring.visible = false
		return
	if not is_instance_valid(user_player) or not user_player.has_ball():
		_open_ring.visible = false
		return
	var nearest_opp: float = 9999.0
	for other in all_footballers:
		if not is_instance_valid(other) or _get_node_team(other) != 1:
			continue
		nearest_opp = minf(nearest_opp, global_position.distance_to(other.global_position))
	_open_ring.visible = (nearest_opp >= 34.0)

func _update_run_arrow() -> void:
	if _run_arrow == null:
		return
	if team_id == 0 and ball_ref.holder != self and velocity.length() > 14.0:
		_run_arrow.visible = true
		var dir: Vector2 = velocity.normalized()
		var tip: Vector2 = dir * 22.0
		var left_wing: Vector2 = tip - dir * 5.0 + dir.orthogonal() * 3.5
		var right_wing: Vector2 = tip - dir * 5.0 - dir.orthogonal() * 3.5
		_run_arrow.points = PackedVector2Array([dir * 8.0, tip, left_wing, tip, right_wing])
	else:
		_run_arrow.visible = false

func _get_holder_team() -> int:
	if not is_instance_valid(ball_ref.holder):
		return -1
	return _get_node_team(ball_ref.holder)

func _get_node_team(node: Node2D) -> int:
	if not is_instance_valid(node):
		return -1
	if node is MatchPlayer:
		return 0
	if node is AIFootballer:
		return (node as AIFootballer).team_id
	return -1

func _get_node_stats(node: Node2D) -> FootballerStats:
	if not is_instance_valid(node):
		return FootballerStats.new()
	if node is MatchPlayer:
		return (node as MatchPlayer).stats
	if node is AIFootballer:
		return (node as AIFootballer).stats
	return FootballerStats.new()

func _build_visuals() -> void:
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 6.5
	col.shape = shape
	add_child(col)

	_run_arrow = Line2D.new()
	_run_arrow.width = 1.4
	_run_arrow.default_color = Color(0.45, 0.95, 1.0, 0.52)
	_run_arrow.visible = false
	add_child(_run_arrow)

	_char_visual = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	add_child(_char_visual)

	_open_ring = _create_circle_line(9.5, Color(0.32, 0.96, 0.64, 0.42), 1.3)
	_open_ring.visible = false
	add_child(_open_ring)

	_highlight_ring = _create_circle_line(11.0, Color(1.0, 0.95, 0.25, 0.95), 2.0)
	_highlight_ring.visible = false
	add_child(_highlight_ring)

	_opp_pass_cue = Line2D.new()
	_opp_pass_cue.top_level = true
	_opp_pass_cue.width = 1.6
	_opp_pass_cue.default_color = Color(1.0, 0.36, 0.30, 0.58)
	_opp_pass_cue.visible = false
	add_child(_opp_pass_cue)

	_telegraph_ring = _create_circle_line(11.5, Color(1.0, 0.25, 0.2, 0.95), 2.0)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_stun_ring = _create_circle_line(12.0, Color(0.35, 0.95, 1.0, 0.95), 2.0)
	_stun_ring.visible = false
	add_child(_stun_ring)

	# Aktif kameraya göre forma numarası karakterin hemen üstünde dik okunsun
	_number_label = Label.new()
	_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number_label.position = Vector2(-8.0, -21.0)
	_number_label.size = Vector2(16.0, 14.0)
	_number_label.pivot_offset = Vector2(8.0, 7.0)
	_number_label.rotation = MatchCamera.active_camera_rotation
	_number_label.add_theme_font_size_override("font_size", 6)
	add_child(_number_label)

func _create_circle_line(radius: float, col: Color, w: float) -> Line2D:
	var line := Line2D.new()
	line.width = w
	line.default_color = col
	var pts := PackedVector2Array()
	for i in 17:
		var ang: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(ang), sin(ang)) * radius)
	line.points = pts
	return line

func _apply_team_colors() -> void:
	if _char_visual != null:
		var kit_primary: Color
		var kit_secondary: Color
		if role == TacticsHelper.Role.GK:
			kit_primary = Color(0.95, 0.80, 0.16, 1.0) if team_id == 0 else Color(0.95, 0.52, 0.14, 1.0)
			kit_secondary = Color(0.16, 0.18, 0.22, 1.0)
		elif team_id == 0:
			kit_primary = Color(0.16, 0.52, 0.95, 1.0)
			kit_secondary = Color(0.92, 0.95, 0.98, 1.0)
		else:
			kit_primary = Color(0.90, 0.22, 0.25, 1.0)
			kit_secondary = Color(0.16, 0.16, 0.20, 1.0)
		# Deterministik seed: aynı forma numaralı oyuncu aynı 5 katmanlı yüze/saça/sakala sahip!
		var seed_id: int = team_id * 1000 + shirt_number * 37 + int(role) * 7
		var app: CharacterAppearance = CharacterAppearance.create_random(kit_primary, kit_secondary, seed_id)
		_char_visual.apply_appearance(app)
	if _number_label != null:
		_number_label.text = str(shirt_number)

func _set_telegraph_visible(vis: bool) -> void:
	if _telegraph_ring != null:
		_telegraph_ring.visible = vis

func _set_stun_visible(vis: bool) -> void:
	if _stun_ring != null:
		_stun_ring.visible = vis
