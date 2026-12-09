class_name MatchDirector
extends Node2D

signal match_state_changed(new_state: MatchState)
signal commentary_logged(minute_str: String, text: String, highlight_color: Color)
signal score_changed(home_goals: int, away_goals: int)

enum MatchState {
	SIMULATION,   # Katman 1: FM 2D Maç Merkezi (Veri + Taktik Radar + Canlı Spiker)
	PLAYER_TURN,  # Katman 2: Özenle Kurgulanmış Taktik Senaryo (Dur-Seç-Vur + Vücutla Saklama + Çalım)
	RESOLVE,      # Senaryo Sonucu İzleme (1.4s -> FM Simülasyonuna Dönüş)
	FULL_TIME     # 90. Dakika Maç Sonu Raporu
}

enum EffortMode {
	ECO,     # %50 enerji tüketimi, dengeli tempo
	NORMAL,  # %100 standart enerji ve pozisyon sıklığı
	HIGH     # %145 enerji tüketimi, +%6 hız, +%28 pozisyon sıklığı
}

@export var aim_time_scale: float = 0.015
@export var active_play_time_scale: float = 0.88
@export var nss_contact_time_scale: float = 0.010
@export var time_transition_rate: float = 18.0

@onready var pitch_world: Node2D = $PitchWorld
@onready var footballers_root: Node2D = $PitchWorld/Footballers
@onready var player: MatchPlayer = $PitchWorld/Footballers/Player
@onready var ball: SoccerBall = $PitchWorld/Ball
@onready var camera: MatchCamera = $MatchCamera
@onready var hud: MatchHUD = $MatchHUD
@onready var fm_overlay: FMSimOverlay = $MatchHUD/RootControl/FMSimOverlay
@onready var social_panel: SocialPanel = $MatchHUD/RootControl/SocialPanel
@onready var evaluator: MatchEvaluator = $MatchEvaluator
@onready var home_goal_area: Area2D = $PitchWorld/HomeGoalArea
@onready var away_goal_area: Area2D = $PitchWorld/AwayGoalArea

var current_state: MatchState = MatchState.SIMULATION
var sim_speed_multiplier: float = 1.0
var match_minute: int = 0
var _sim_minute_accum: float = 0.0
var _sim_cooldown_minutes: int = 0

var home_goals: int = 0
var away_goals: int = 0
var home_shots: int = 0
var away_shots: int = 0
var home_possession: int = 52
var _opp_marking_level: int = 64
var _start_stamina_level: int = 100

var user_stats: FootballerStats = null
var active_mates: Array[AIFootballer] = []
var active_opponents: Array[AIFootballer] = []
var active_roster: Array[CharacterBody2D] = []

var _target_time_scale: float = 1.0
var _in_hit_stop: bool = false
var _hit_stop_id: int = 0
var _resolve_timer: float = 0.0
var _loose_ball_far_timer: float = 0.0
var _entry_read_timer: float = 0.0
var _home_club_name: String = "Kasaba Spor"
var _away_club_name: String = "Anadolu FK"

var _scenario_goal_scored: bool = false
var _scenario_outcome_locked: bool = false
var _scenario_post_hit_logged: bool = false
var _scenario_post_hit_cd: float = 0.0
var _scenario_post_hit_recent_t: float = 0.0
var _is_clutch_scenario: bool = false
var _last_scenario_title: String = ""
var _current_scenario_type: ScenarioGenerator.ScenarioType = ScenarioGenerator.ScenarioType.MIDFIELD_TRIANGLE
var _current_scenario_cat: ScenarioGenerator.ScenarioCategory = ScenarioGenerator.ScenarioCategory.FINAL_THIRD
var _current_objective_hint: String = ""
var _last_scenario_type: int = -1
var _attack_momentum: int = 0
var _build_up_success_timer: float = -1.0
var _scenario_pass_chain: int = 0
var _defensive_press_active: bool = false
var _defensive_press_timer: float = 0.0
var _gegenpress_used: bool = false
var _is_set_piece_waiting_kick: bool = false
var _opening_pass_in_flight: bool = false
var _nss_ball_contact_active: bool = false
var _volley_hang_active: bool = false
var _shot_live_timer: float = 0.0
var _goal_celebrate_target: Node2D = null
var _goal_cam_switch_timer: float = -1.0
var _goal_celebrate_elapsed: float = 0.0
var _effort_mode: int = EffortMode.NORMAL
var _player_subbed_off: bool = false
var _subbed_off_minute: int = 0
var _squad_role: StringName = &"starter"
var _started_on_bench: bool = false
var _bench_waiting_sub_in: bool = false
var _tape_bonus_active: bool = false
const BENCH_SUB_IN_MINUTE: int = 64
var _low_stamina_warned: bool = false
var _halftime_done: bool = false
var _halftime_paused: bool = false
var _tutorial_paused: bool = false
var _offside_flagged_attackers: Array[Node2D] = []
var _offside_pass_team: int = -1
var _offside_called_this_scenario: bool = false
var _action_streak: int = 0
var _coach_order_id: StringName = &""
var _coach_order_progress: int = 0
var _coach_order_target: int = 1
var _coach_order_done: bool = false
var _coach_order_issued: bool = false
var _social_paused: bool = false
var _stadium_visuals: MatchStadiumVisuals = null
var _is_halisaha_mode: bool = false
var _halisaha_round: int = 0
const HALISAHA_MAX_ROUNDS: int = 3
var _nephew_fake_injury_mode: bool = false
var _nephew_pitch_test_mode: bool = false
var _nephew_event_done: bool = false
var _nephew_scenario_active: bool = false
var _nephew_actor: AIFootballer = null
var _nephew_passed_to: bool = false
var _nephew_display_name: String = "Yegen"
var _loan_shark_fix_mode: bool = false
var _loan_shark_event_done: bool = false
var _loan_shark_penalty_active: bool = false
var _absurd_day_mode: bool = false
var _absurd_day_event_done: bool = false
var _absurd_day_scenario_active: bool = false

const VFX_KICK_DUST: String = "res://assets/sprites/vfx/dust_nature.png"
const VFX_SHOT_WAVE: String = "res://assets/sprites/vfx/shockwave_sand.png"
const VFX_SHOT_FIRE: String = "res://assets/sprites/vfx/shockwave_fire.png"
const VFX_SHOT_STEEL: String = "res://assets/sprites/vfx/shockwave_steel.png"
const VFX_POST_SPARK: String = "res://assets/sprites/vfx/hit_fire.png"
const VFX_GOAL_SPARKLE: String = "res://assets/sprites/vfx/sparkle_holy.png"
const VFX_SPARKLE_STEEL: String = "res://assets/sprites/vfx/sparkle_steel.png"
const VFX_RAIN_SPLASH: String = "res://assets/sprites/vfx/splash_ice.png"
const VFX_TURF_SPLASH: String = "res://assets/sprites/vfx/splash_nature.png"
const VFX_FEINT_DUST: String = "res://assets/sprites/vfx/dust_smoke.png"

var _is_rainy_match: bool = false
var _rain_splash_accum: float = 0.0

const SIM_EVENTS_NEUTRAL: PackedStringArray = [
	"Orta sahada dengeli mucadele suruyor.",
	"{home} geriden sabirli paslarla cikiyor.",
	"{away} orta blokta pas kanallarini kapatiyor.",
	"Kanattan yapilan orta savunmadan sekip uzaklasti.",
	"Iki takim da oyunu kanatlara acmaya calisiyor.",
	"On libero sert bir mudahaleyle atagi kesti."
]

func _ready() -> void:
	SoundFX.set_ambience(&"crowd", -21.0)
	MusicManager.play_track(&"battle", 0.5)
	_is_halisaha_mode = bool(GameState.pending_match_modifiers.get("halisaha_mode", false))
	_nephew_fake_injury_mode = bool(GameState.pending_match_modifiers.get("nephew_fake_injury", false))
	_nephew_pitch_test_mode = bool(GameState.pending_match_modifiers.get("nephew_pitch_test", false))
	_nephew_display_name = QuestDirector.get_cast_var("sq_baskanin_yegeni_01", "nephew_name", "Yegen")
	_loan_shark_fix_mode = bool(GameState.pending_match_modifiers.get("loan_shark_fix_penalty", false))
	_absurd_day_mode = bool(GameState.pending_match_modifiers.get("absurd_day_82", false))
	if _is_halisaha_mode:
		_home_club_name = "Mahalle 7'lisi"
		_away_club_name = "Sanayi Halisaha"
		_opp_marking_level = 70
	else:
		_home_club_name = GameState.current_club_name
		_away_club_name = GameState.next_opponent_name
	user_stats = GameState.get_effective_match_stats()
	_start_stamina_level = roundi(GameState.current_stamina)
	evaluator.manager_trust = GameState.manager_trust
	_setup_stadium_visuals()
	_wire_signals()
	_start_new_match()

func _exit_tree() -> void:
	SoundFX.stop_ambience()
	if UniverseDB != null and UniverseDB.relationships_changed.is_connected(_sync_universe_to_match):
		UniverseDB.relationships_changed.disconnect(_sync_universe_to_match)
	_clear_scenario_actors()

func _setup_stadium_visuals() -> void:
	_stadium_visuals = MatchStadiumVisuals.new()
	_stadium_visuals.name = "StadiumVisuals"
	pitch_world.add_child(_stadium_visuals)
	_stadium_visuals.setup_stadium(
		pitch_world,
		Color(0.18, 0.56, 0.96, 1.0),
		Color(0.90, 0.24, 0.24, 1.0)
	)

static func pick_shot_vfx_path(kind: StringName, power_ratio: float, spin_ratio: float, on_fire: bool = false) -> String:
	if on_fire or kind == &"volley" or power_ratio >= 0.72:
		return VFX_SHOT_FIRE
	if absf(spin_ratio) >= 0.25 or kind == &"shot_lob":
		return VFX_SHOT_STEEL
	return VFX_SHOT_WAVE

func set_match_rainy(rainy: bool) -> void:
	_is_rainy_match = rainy
	_rain_splash_accum = 0.0
	if ball != null:
		ball.set_wet_pitch(rainy)

func _spawn_pitch_vfx(
	sheet_path: String,
	hframes: int,
	fps: float,
	world_pos: Vector2,
	sc: float,
	tint: Color,
	z_ord: int
) -> PixelVFX:
	var fx: PixelVFX = PixelVFX.spawn_one_shot(
		pitch_world,
		sheet_path,
		hframes,
		fps,
		world_pos,
		Vector2(sc, sc),
		tint,
		z_ord
	)
	if fx != null:
		fx.rotation = MatchCamera.active_camera_rotation
	return fx

func _wire_signals() -> void:
	ball.owner_changed.connect(_on_ball_owner_changed)
	ball.kicked.connect(_on_ball_kicked_offside_check)
	ball.post_hit.connect(_on_ball_post_hit)
	ball.out_of_bounds.connect(_on_ball_out_of_bounds)
	ball.pass_completed.connect(_on_ball_pass_completed)
	ball.pass_intercepted.connect(_on_ball_pass_intercepted)
	ball.gk_parried.connect(_on_ball_gk_parried)

	player.aim_mode_changed.connect(_on_player_aim_mode_changed)
	player.shot_metrics_changed.connect(hud.on_shot_metrics_changed)
	player.power_bar_updated.connect(hud.on_power_bar_updated)
	player.nss_ball_updated.connect(hud.on_nss_ball_updated)
	player.nss_stage_changed.connect(_on_player_nss_stage_changed)
	player.volley_prompt_updated.connect(hud.on_volley_prompt_updated)
	player.volley_prompt_updated.connect(_on_player_volley_prompt)
	player.strike_quality_reported.connect(_on_player_strike_quality)
	player.foul_drawn.connect(_on_player_foul_drawn)
	player.celebration_emote_triggered.connect(_on_player_celebration_emote)
	player.stamina_changed.connect(_on_player_stamina_changed)
	player.stamina_depleted.connect(_on_player_stamina_depleted)
	player.action_executed.connect(_on_player_action_executed)
	player.feint_executed.connect(_on_player_feint_executed)
	player.defensive_tackle_succeeded.connect(_on_player_defensive_tackle)
	player.pass_called.connect(_on_player_pass_called)

	home_goal_area.body_entered.connect(_on_goal_entered.bind(1))
	away_goal_area.body_entered.connect(_on_goal_entered.bind(0))

	evaluator.ratings_updated.connect(_on_ratings_updated)
	evaluator.coach_feedback_emitted.connect(_on_coach_feedback)
	evaluator.style_praise_triggered.connect(_on_style_praise)

	commentary_logged.connect(hud.on_commentary_logged)
	score_changed.connect(hud.on_score_changed)

	hud.debug_stat_changed.connect(_on_debug_stat_changed)
	hud.debug_style_cycle_requested.connect(_on_debug_style_cycle)
	hud.debug_position_cycle_requested.connect(_on_debug_position_cycle)
	hud.debug_appearance_randomize_requested.connect(_on_debug_appearance_randomize)
	hud.tutorial_closed.connect(_on_match_tutorial_closed)

	fm_overlay.speed_selected.connect(_set_sim_speed)
	fm_overlay.effort_mode_selected.connect(_set_effort_mode)
	fm_overlay.halftime_choice_selected.connect(_on_halftime_choice_selected)
	fm_overlay.halftime_tactic_selected.connect(_on_halftime_tactic_selected)
	fm_overlay.restart_match_requested.connect(_return_to_starter_town)
	fm_overlay.trigger_now_requested.connect(_force_trigger_scenario)
	fm_overlay.social_panel_requested.connect(_on_open_social_panel)
	social_panel.closed.connect(_on_close_social_panel)

	UniverseDB.relationships_changed.connect(_sync_universe_to_match)

func _start_new_match() -> void:
	match_minute = 1
	_sim_minute_accum = 0.0
	_sim_cooldown_minutes = 3
	home_goals = 0
	away_goals = 0
	home_shots = 0
	away_shots = 0
	home_possession = 52
	_scenario_goal_scored = false
	_scenario_outcome_locked = false
	_scenario_post_hit_logged = false
	_scenario_post_hit_cd = 0.0
	_scenario_post_hit_recent_t = 0.0
	_offside_called_this_scenario = false
	_clear_offside_state()
	_last_scenario_type = -1
	_attack_momentum = 0
	_build_up_success_timer = -1.0
	_defensive_press_active = false
	_defensive_press_timer = 0.0
	_is_set_piece_waiting_kick = false
	_opening_pass_in_flight = false
	_nss_ball_contact_active = false
	_player_subbed_off = false
	_subbed_off_minute = 0
	_low_stamina_warned = false
	_halftime_done = false
	_halftime_paused = false
	_tutorial_paused = false
	_action_streak = 0
	_coach_order_id = &""
	_coach_order_progress = 0
	_coach_order_target = 1
	_coach_order_done = false
	_coach_order_issued = false
	_nephew_event_done = false
	_nephew_scenario_active = false
	_nephew_actor = null
	_nephew_passed_to = false
	_loan_shark_event_done = false
	_loan_shark_penalty_active = false
	_absurd_day_event_done = false
	_absurd_day_scenario_active = false
	set_match_rainy(GameState.get_today_weather() == "rain")
	if _absurd_day_mode:
		GameState.story_flags.erase("absurd_day_82_triggered")
	if _loan_shark_fix_mode:
		GameState.story_flags.erase("ls_outcome_defied_and_scored")
		GameState.story_flags.erase("ls_outcome_threw_penalty")
	if _nephew_fake_injury_mode or _nephew_pitch_test_mode:
		GameState.story_flags.erase("by_outcome_passed_nephew")
		GameState.story_flags.erase("by_outcome_shot_goal")
		GameState.story_flags.erase("by_outcome_shot_missed")
		GameState.story_flags.erase("by_outcome_faked_injury")
	player.set_on_fire(false)
	hud.on_streak_updated(0, false)
	hud.on_coach_order_updated("", false)
	hud.on_wind_updated(false, Vector2.ZERO)

	_clear_scenario_actors()
	evaluator.reset_match()
	evaluator.manager_trust = GameState.manager_trust
	user_stats.team_trust = UniverseDB.get_average_team_pitch_trust()
	# Eğer yan görev (Aldatan Eş ihanet sonu gibi) pas modifiyeri bıraktıysa team_trust'a yansıt!
	if GameState.pending_match_modifiers.has("teammate_pass_bias_override"):
		user_stats.team_trust = mini(user_stats.team_trust, 20)
	var effective_start_stam: int = mini(_start_stamina_level, 62) if (GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")) else _start_stamina_level
	var sharp_mult: float = lerpf(0.90, 1.08, clampf((GameState.match_sharpness - 20.0) / 80.0, 0.0, 1.0))
	var late_pen: float = float(GameState.late_night_penalty_match) * 6.0
	if not _is_halisaha_mode:
		effective_start_stam = clampi(roundi(float(effective_start_stam) * clampf(sharp_mult, 0.90, 1.04) - late_pen), 42, 100)

	_squad_role = &"starter" if (_is_halisaha_mode or _nephew_pitch_test_mode or _loan_shark_fix_mode or _absurd_day_mode) else GameState.get_squad_role()
	_started_on_bench = (_squad_role == &"bench")
	_bench_waiting_sub_in = _started_on_bench
	_tape_bonus_active = (not _is_halisaha_mode) and GameState.tape_study_bonus_match
	if _tape_bonus_active:
		_sim_cooldown_minutes = 1

	fm_overlay.set_subbed_off_mode(false)
	fm_overlay.set_bench_waiting_mode(_bench_waiting_sub_in, BENCH_SUB_IN_MINUTE)
	_set_effort_mode(EffortMode.NORMAL, false)
	player.set_match_mental_state(GameState.stress, sharp_mult, _tape_bonus_active)
	player.set_equipped_boots(GameState.equipped_boots)
	if GameState.player_appearance != null:
		var match_app: CharacterAppearance = GameState.player_appearance.with_kit_colors(GameState.player_appearance.primary_color, GameState.player_appearance.secondary_color)
		match_app.boot_tint_override = GameState.get_boot_tint_color()
		player.appearance = match_app
		if player.char_visual != null:
			player.char_visual.apply_appearance(match_app)
	player.set_match_stamina(float(effective_start_stam), 100.0)
	fm_overlay.clear_feed()
	if _is_halisaha_mode:
		_halisaha_round = 0
		match_minute = 75
		home_goals = 2
		away_goals = 2
		score_changed.emit(home_goals, away_goals)
		hud.sync_debug_values(user_stats.positioning, user_stats.team_trust, _opp_marking_level, effective_start_stam, evaluator.get_style_name(), user_stats.get_position_code())
		_push_feed("GECE HALISAHA (2-2)! 3 solo hucumda en az 1 gol atip bu maci tek basina kopar!", "#ffe65c")
		_sync_fm_header()
		call_deferred("_launch_halisaha_round")
		return
	score_changed.emit(home_goals, away_goals)
	hud.sync_debug_values(user_stats.positioning, user_stats.team_trust, _opp_marking_level, effective_start_stam, evaluator.get_style_name(), user_stats.get_position_code())
	_enter_state(MatchState.SIMULATION)
	_push_feed("Baslama dudugu caldi! 11v11 mac [%s] taktigiyle basladi." % GameState.get_tactic_display_name().to_upper(), "#9be0ff")
	if GameState.equipped_boots != &"":
		_push_feed("Aktif Krampon: %s (%s)" % [GameState.get_boot_display_name(), GameState.get_boot_short_perk()], "#7ce8ff")
	if _bench_waiting_sub_in:
		_push_feed("YEDEK KULUBESINDESIN! Hoca seni %d. dakikada oyuna almayi planliyor — son bolumde formayi kap!" % BENCH_SUB_IN_MINUTE, "#ffe65c")
	elif _squad_role == &"captain":
		_push_feed("KAPTANLIK PAZUBANDI SENDE! Duran toplarda oncelik ve devre arasi kaptan konusmasi acik!", "#ffe65c")
	elif GameState.emergency_starter_match:
		_push_feed("ACIL ILK 11 FIRSATI! As 10 numara sakat — bugun kendini kanitlayip formayi kalici kap!", "#5cff7a")
	if _tape_bonus_active:
		_push_feed("RAKIP KASET ANALIZI AKTIF! Savunma bosluklarini ezberledin — erken pozisyon ve net pas gorusu!", "#66e8ff")
	_sync_fm_header()
	# Ilk macta oyuncu sahaya cikmadan once kisa Mac Rehberi (Tutorial) ac!
	if not GameState.has_flag("match_tutorial_seen"):
		GameState.add_flag("match_tutorial_seen")
		_tutorial_paused = true
		hud.show_match_tutorial()

func _process(delta: float) -> void:
	# 1. Zaman Ölçeği Yumuşak Geçişi
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	if _scenario_post_hit_cd > 0.0:
		_scenario_post_hit_cd = maxf(_scenario_post_hit_cd - real_dt, 0.0)
	if _scenario_post_hit_recent_t > 0.0:
		_scenario_post_hit_recent_t = maxf(_scenario_post_hit_recent_t - real_dt, 0.0)
	if not _in_hit_stop:
		var t: float = 1.0 - exp(-time_transition_rate * real_dt)
		Engine.time_scale = lerpf(Engine.time_scale, _target_time_scale, t)

	# 2. Durum Makinesi Akışı
	if _is_rainy_match and (current_state == MatchState.PLAYER_TURN or current_state == MatchState.RESOLVE):
		_rain_splash_accum += delta
		if _rain_splash_accum >= 0.28:
			_rain_splash_accum = 0.0
			var focus_p: Vector2 = camera.global_position if camera != null else ball.global_position
			var drop_pos := Vector2(
				clampf(focus_p.x + randf_range(-145.0, 145.0), -TacticsHelper.PITCH_HALF_W + 18.0, TacticsHelper.PITCH_HALF_W - 18.0),
				clampf(focus_p.y + randf_range(-80.0, 80.0), -TacticsHelper.PITCH_HALF_H + 18.0, TacticsHelper.PITCH_HALF_H - 18.0)
			)
			_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 15.0, drop_pos, randf_range(0.28, 0.42), Color(0.82, 0.94, 1.0, 0.48), 2)

	match current_state:
		MatchState.SIMULATION:
			_tick_fm_simulation(delta)
		MatchState.PLAYER_TURN:
			_tick_scenario_turn(delta)
		MatchState.RESOLVE:
			if _scenario_goal_scored:
				_goal_celebrate_elapsed += real_dt
				if _goal_cam_switch_timer > 0.0:
					_goal_cam_switch_timer -= real_dt
					if _goal_cam_switch_timer <= 0.0 and is_instance_valid(_goal_celebrate_target):
						camera.set_goal_celebration_target(_goal_celebrate_target)
						_spawn_pitch_vfx(VFX_GOAL_SPARKLE, 8, 14.0, _goal_celebrate_target.global_position, 0.62, Color(1.0, 0.92, 0.36, 0.95), 10)
				# Yalnızca SPACE veya ENTER ile sevinç geçilir (A/X/D tuşları etkileşimli gol sevinci içindir!)
				if _goal_celebrate_elapsed >= 0.55 and (Input.is_action_just_pressed("call_for_pass") or Input.is_action_just_pressed("ui_accept")):
					_resolve_timer = 0.0
			_resolve_timer -= real_dt if _scenario_goal_scored else delta
			if _resolve_timer <= 0.0:
				_return_to_fm_simulation()

func _tick_fm_simulation(delta: float) -> void:
	if _social_paused or _halftime_paused or _tutorial_paused:
		return
	# Daha seri 2D FM temposu (0.56s taban); yedek kulübesinde 6x hızlı akar!
	var active_speed: float = 6.0 if (_player_subbed_off or _bench_waiting_sub_in) else sim_speed_multiplier
	var seconds_per_match_min: float = 0.56 / active_speed
	_sim_minute_accum += delta
	if _sim_minute_accum < seconds_per_match_min:
		return
	_sim_minute_accum -= seconds_per_match_min

	match_minute += 1
	if not _player_subbed_off and not _bench_waiting_sub_in:
		player.drain_sim_stamina(0.42)
	if _bench_waiting_sub_in and match_minute >= BENCH_SUB_IN_MINUTE:
		_bench_waiting_sub_in = false
		fm_overlay.set_bench_waiting_mode(false)
		fm_overlay.update_stamina(player.current_stamina, player.max_stamina)
		SoundFX.play_whistle()
		_sim_cooldown_minutes = 1
		_attack_momentum = 1
		if GameState.has_flag("act1_bench_injury_sub_pending") and not GameState.has_flag("act1_bench_injury_sub_done"):
			GameState.add_flag("act1_bench_injury_sub_done")
			GameState.emergency_starter_match = true
			SoundFX.play_crowd_gasp()
			_push_feed("SOK SAKATLIK! As 10 numara islak zeminde bilegini burkup yerde kaldi! Hoca sana donup bagiriyor: 'ISIN %s, HEMEN OYUNA GIRIYORSUN!'" % GameState.player_name, "#ff6b57")
		else:
			_push_feed("OYUNA GIRIYORSUN! Hoca seni sahaya surdu — kalan dakikalarda formayi kap!", "#4dff88")
		_sync_fm_header()
	if match_minute == 45 and not _halftime_done:
		_halftime_done = true
		_halftime_paused = true
		SoundFX.play_whistle()
		_sync_fm_header()
		_push_feed("Ilk yari sona erdi! Soyunma odasina gidiliyor...", "#ffe65c")
		fm_overlay.show_halftime_talk(home_goals, away_goals, evaluator.match_rating, player.current_stamina, evaluator.get_style_name(), _player_subbed_off, _squad_role == &"captain", _bench_waiting_sub_in)
		return
	if match_minute >= 90:
		match_minute = 90
		_sync_fm_header()
		_finish_match()
		return

	if _nephew_fake_injury_mode and not _nephew_event_done and match_minute >= 15:
		_nephew_event_done = true
		SoundFX.play_whistle()
		SoundFX.play_crowd_gasp()
		GameState.add_flag("by_outcome_faked_injury")
		_push_feed("SOK SAKATLIK! Top orta yuvarlaktayken #99 %s bir anda feryat figan arka adalesini tutup cime yigildi! Saglik ekibi sedyeyle sahada!" % _nephew_display_name, "#ffd84d")
		_sync_fm_header()

	if _nephew_pitch_test_mode and not _nephew_event_done and not _player_subbed_off and not _bench_waiting_sub_in and match_minute >= 62:
		_nephew_event_done = true
		_nephew_scenario_active = true
		_nephew_passed_to = false
		var n_data: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_nephew_test_scenario(_nephew_display_name, match_minute)
		_launch_interactive_scenario(n_data)
		return

	if _loan_shark_fix_mode and not _loan_shark_event_done and not _player_subbed_off and not _bench_waiting_sub_in and match_minute >= 72:
		_loan_shark_event_done = true
		_loan_shark_penalty_active = true
		var ls_data: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_loan_shark_penalty_scenario()
		_launch_interactive_scenario(ls_data)
		return

	if _absurd_day_mode and not _absurd_day_event_done and not _player_subbed_off and not _bench_waiting_sub_in and match_minute >= 82:
		_absurd_day_event_done = true
		_absurd_day_scenario_active = true
		var ab_data: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_absurd_day_scenario()
		_launch_interactive_scenario(ab_data)
		return

	# 52.-62. dakikalar arası canlı Hoca Görevi ver!
	if not _coach_order_issued and not _player_subbed_off and not _bench_waiting_sub_in and match_minute >= 54:
		_issue_mid_match_coach_order()

	# Topla oynama yüzdesini hafifçe dalgalandır
	home_possession = clampi(home_possession + randi_range(-2, 2), 38, 66)
	_sync_fm_header()

	if _sim_cooldown_minutes > 0:
		_sim_cooldown_minutes -= 1

	# 1. NSS+ Pozisyon Tetikleyici: Efor moduna göre pozisyon sıklığı değişir; oyundan çıktıysan veya yedekteysen tetiklenmez!
	if not _player_subbed_off and not _bench_waiting_sub_in and _sim_cooldown_minutes <= 0:
		var pos_factor: float = float(user_stats.positioning) / 100.0
		var trust_factor: float = float(user_stats.team_trust) / 100.0
		var mark_penalty: float = float(_opp_marking_level) / 100.0
		var mom_bonus: float = 0.12 if _attack_momentum > 0 else 0.0
		var tape_bonus: float = 0.05 if _tape_bonus_active else 0.0
		var tactic_chance_mult: float = 1.18 if GameState.active_match_tactic == &"high_press" else (0.85 if GameState.active_match_tactic == &"park_bus" else 1.0)
		var effort_chance_mult: float = 0.78 if _effort_mode == EffortMode.ECO else (1.28 if _effort_mode == EffortMode.HIGH else 1.0)
		var chance: float = clampf((0.10 + pos_factor * 0.10 + trust_factor * 0.08 - mark_penalty * 0.03 + mom_bonus + tape_bonus) * effort_chance_mult * tactic_chance_mult, 0.07, 0.45)
		if randf() < chance:
			_launch_interactive_scenario()
			return

	# 2. Arka Plan 11v11 Maç Olayları (Rakip/Takım Şutları, Goller, Spiker)
	var event_roll: float = randf()
	var away_goal_prob: float = 0.17 if GameState.active_match_tactic == &"park_bus" else (0.31 if GameState.active_match_tactic == &"high_press" else 0.26)
	var home_goal_prob: float = 0.28 if GameState.active_match_tactic == &"counter" else (0.16 if GameState.active_match_tactic == &"park_bus" else 0.22)
	if event_roll < 0.032:
		away_shots += 1
		if randf() < away_goal_prob:
			away_goals += 1
			score_changed.emit(home_goals, away_goals)
			_push_feed("GOL! %s kontra atakta aglari sarsti! (%d - %d)" % [_away_club_name, home_goals, away_goals], "#ff6659")
		else:
			_push_feed("%s kaleyi yokladi, kalecimiz gole izin vermedi!" % _away_club_name, "#ffb86c")
		_sync_fm_header()
	elif event_roll < 0.062:
		home_shots += 1
		if randf() < home_goal_prob:
			home_goals += 1
			SoundFX.play_crowd_roar()
			score_changed.emit(home_goals, away_goals)
			_push_feed("GOOOL! %s harika bir organizasyonla aglari sarsti! (%d - %d)" % [_home_club_name, home_goals, away_goals], "#5cff7a")
		else:
			_push_feed("%s tehlikeli bir sut cikardi, top az farkla aut!" % _home_club_name, "#8be9fd")
		_sync_fm_header()
	elif event_roll < 0.28:
		var msg: String = SIM_EVENTS_NEUTRAL[randi() % SIM_EVENTS_NEUTRAL.size()]
		msg = msg.replace("{home}", _home_club_name).replace("{away}", _away_club_name)
		_push_feed(msg, "#cbd6e2")

func _tick_scenario_turn(delta: float) -> void:
	if _scenario_goal_scored or _scenario_outcome_locked:
		return

	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	camera.aim_look_vec = player.get_aim_look_vector()

	# Büyük NSS topu aşamasında zaman ultra-odaklı (0.025x) kalır!
	if _nss_ball_contact_active:
		_target_time_scale = nss_contact_time_scale
		return

	# Vole/kafa penceresi açıldığında kısa sinematik yavaş çekim (0.28x)!
	if _volley_hang_active:
		_target_time_scale = 0.28
		return

	# Şut sonrası top havadayken oyuncu koşmaya devam edebilir (seken topu takip!), 2.6sn içinde bir şey olmazsa kapanır
	if _shot_live_timer > 0.0:
		if is_instance_valid(ball.holder) and ball.holder == player:
			_shot_live_timer = 0.0
			camera.ball_follow_blend = 0.32
		else:
			_shot_live_timer -= delta
			if _shot_live_timer <= 0.0 and not is_instance_valid(ball.holder):
				camera.ball_follow_blend = 0.32
				_scenario_outcome_locked = true
				_enter_state(MatchState.RESOLVE, 0.65)
				return

	# Senaryo başlangıcında kısa 0.55sn "Sahayı Oku" sakin girişi; ilk ok tuşuyla hemen tam PES akışına geçer!
	if _entry_read_timer > 0.0 and not _is_set_piece_waiting_kick:
		_entry_read_timer = maxf(_entry_read_timer - real_dt, 0.0)
		var move_in: Vector2 = Input.get_vector("pes_move_left", "pes_move_right", "pes_move_up", "pes_move_down")
		if move_in != Vector2.ZERO or Input.is_action_just_pressed("pes_pass_short") or Input.is_action_just_pressed("pes_pass_through") or Input.is_action_just_pressed("pes_shoot") or Input.is_action_just_pressed("pes_cross_long"):
			_entry_read_timer = 0.0
			Engine.time_scale = maxf(Engine.time_scale, 0.65)
		if _entry_read_timer > 0.0:
			_target_time_scale = 0.22
		else:
			_target_time_scale = active_play_time_scale

	# Savunma / Pres (DEFENSIVE_PRESS) zamanlayıcısı
	if _defensive_press_active:
		_defensive_press_timer -= delta
		if _defensive_press_timer <= 0.0:
			_defensive_press_active = false
			_scenario_outcome_locked = true
			_log_commentary("Rakip baskidan cikti, mac akisina donuluyor.", Color(0.82, 0.88, 0.95, 1.0))
			_enter_state(MatchState.RESOLVE, 0.85)
			return

	# 1. Top rakibin net kontrolüne geçtiyse -> Yakındaysak 2.2sn Gegenpress (X Rakibe Git + A Müdahale) şansı ver!
	if not _defensive_press_active and _get_ball_holder_team() == 1:
		var holder_ai: AIFootballer = ball.holder as AIFootballer if (is_instance_valid(ball.holder) and ball.holder is AIFootballer) else null
		var can_gegenpress: bool = (
			not _gegenpress_used
			and holder_ai != null
			and holder_ai.role != TacticsHelper.Role.GK
			and player.global_position.distance_to(ball.global_position) <= 155.0
		)
		if can_gegenpress:
			_gegenpress_used = true
			_defensive_press_active = true
			_defensive_press_timer = 2.2
			hud.show_banner("PRES! [X] RAKIBE GIT | [A] MUDAHALE!", Color(1.0, 0.72, 0.24, 1.0), 0.90)
			_log_commentary("Top rakipte! [X] basili tutarak rakibe git, [A] ile mudahale et!", Color(1.0, 0.78, 0.34, 1.0))
			hud.on_match_state_changed("PRES", true, false, "SAVUNMA! [X] Basili: Rakibe Git (+[E] Hiz) | [A] Mudahale!")
		else:
			_scenario_outcome_locked = true
			_log_commentary("Rakip topu kontrol etti! Pozisyon sona erdi.", Color(1.0, 0.5, 0.42, 1.0))
			_enter_state(MatchState.RESOLVE, 1.05)
			return

	# 2. Top sahipsiz şekilde tüm oyuncularımızdan çok uzaklaştıysa (> 245 px ve yavaşsa) -> Simülasyona dön!
	if not is_instance_valid(ball.holder) and not _is_set_piece_waiting_kick:
		var min_team_dist: float = _min_home_distance_to_ball()
		if min_team_dist > 245.0 or (min_team_dist > 145.0 and ball.velocity.length() < 28.0):
			_loose_ball_far_timer += delta
			if _loose_ball_far_timer >= 0.95:
				_scenario_outcome_locked = true
				_log_commentary("Top sahipsiz alana uzaklasti, mac akisina donuluyor.", Color(0.82, 0.88, 0.95, 1.0))
				_enter_state(MatchState.RESOLVE, 0.85)
		else:
			_loose_ball_far_timer = 0.0
	else:
		_loose_ball_far_timer = 0.0

func _min_home_distance_to_ball() -> float:
	var best: float = player.global_position.distance_to(ball.global_position)
	for mate in active_mates:
		if is_instance_valid(mate):
			best = minf(best, mate.global_position.distance_to(ball.global_position))
	return best

func _force_trigger_scenario() -> void:
	if current_state == MatchState.SIMULATION and not _player_subbed_off and not _bench_waiting_sub_in and not _halftime_paused:
		_launch_interactive_scenario()

func _launch_halisaha_round() -> void:
	match_minute = 76 + _halisaha_round * 5
	_sync_fm_header()
	var h_data: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_halisaha_solo_scenario(_halisaha_round)
	_launch_interactive_scenario(h_data)

func _launch_interactive_scenario(custom_data: ScenarioGenerator.ScenarioData = null) -> void:
	var data: ScenarioGenerator.ScenarioData = custom_data
	if data == null:
		var force_cat: int = -1
		if _attack_momentum > 0:
			_attack_momentum -= 1
			var mr: float = randf()
			if mr < 0.72:
				force_cat = int(ScenarioGenerator.ScenarioCategory.FINAL_THIRD)
			elif mr < 0.88:
				force_cat = int(ScenarioGenerator.ScenarioCategory.SET_PIECE)
		elif _squad_role == &"captain" and randf() < 0.24:
			force_cat = int(ScenarioGenerator.ScenarioCategory.SET_PIECE)
		data = ScenarioGenerator.generate_scenario(user_stats, _opp_marking_level, -1, _last_scenario_type, force_cat)
	# Tum standart ve ozel hikaye senaryolarinda takim ici forma numarasi benzersizligini garanti et
	ScenarioGenerator.ensure_unique_shirt_numbers(data, ScenarioGenerator.get_player_shirt_number(user_stats))
	_sync_fm_header()
	_last_scenario_title = data.title
	_current_scenario_type = data.type
	_current_scenario_cat = data.category
	_current_objective_hint = data.objective_hint
	_last_scenario_type = int(data.type)
	_scenario_goal_scored = false
	_scenario_outcome_locked = false
	_scenario_post_hit_logged = false
	_scenario_post_hit_cd = 0.0
	_scenario_post_hit_recent_t = 0.0
	_offside_called_this_scenario = false
	_clear_offside_state()
	_build_up_success_timer = -1.0
	_scenario_pass_chain = 0
	_defensive_press_active = false
	_defensive_press_timer = 0.0
	_gegenpress_used = false
	_is_set_piece_waiting_kick = data.is_set_piece
	_opening_pass_in_flight = false
	_sim_cooldown_minutes = randi_range(3, 5)

	_clear_scenario_actors()

	# Senaryodaki seçilmiş oyuncuları (sıfır kalabalık, saf taktik!) yerleştir
	for spawn in data.actors:
		var ai := AIFootballer.new()
		ai.name = "Scen_%d_%s_%d" % [spawn.team_id, spawn.label, spawn.number]
		footballers_root.add_child(ai)
		var ai_stats: FootballerStats = _make_scenario_stats(spawn.team_id, spawn.role)
		ai.configure_scenario_actor(spawn, ai_stats, ball, player)
		if data.is_set_piece:
			ai.set_piece_frozen = true
			if data.type == ScenarioGenerator.ScenarioType.PENALTY_KICK and spawn.role == TacticsHelper.Role.GK:
				ai.is_penalty_gk = true
		if spawn.team_id == 0:
			active_mates.append(ai)
			ai.pass_sent.connect(_on_ai_pass_sent)
			ai.shot_fired.connect(_on_ai_shot_fired)
		else:
			active_opponents.append(ai)
			ai.tackle_attempted.connect(_on_opponent_tackle_attempted)
		active_roster.append(ai)

	_nephew_actor = null
	if _nephew_scenario_active:
		for m_ai in active_mates:
			if m_ai.shirt_number == 99:
				m_ai.is_nephew_shin_tapin = true
				_nephew_actor = m_ai
				break

	active_roster.append(player)
	player.setup_match_context(ball, data.player_pos, user_stats, active_mates, active_opponents)
	player.reset_to_home()
	player.facing_dir = data.start_facing

	for ai in active_mates:
		ai.set_roster_reference(active_roster)
	for ai in active_opponents:
		ai.set_roster_reference(active_roster)

	ball.reset_to(data.ball_start_pos)
	if data.opponent_carrier_index >= 0 and data.opponent_carrier_index < active_opponents.size():
		# Pres / Pas Arası / Kontra Durdurma: Top rakip oyuncuda başlar!
		var opp_carrier: AIFootballer = active_opponents[data.opponent_carrier_index]
		ball.claim(opp_carrier, 1, Vector2.LEFT, false)
		if data.opponent_pass_target_index >= 0 and data.opponent_pass_target_index < active_opponents.size():
			var pass_delay: float = 1.65 if data.type == ScenarioGenerator.ScenarioType.DEFENSIVE_COUNTER_STOP else 1.15
			opp_carrier.assign_scripted_opp_pass(active_opponents[data.opponent_pass_target_index], pass_delay)
		_defensive_press_active = true
		_defensive_press_timer = 5.2 if data.type == ScenarioGenerator.ScenarioType.DEFENSIVE_COUNTER_STOP else 4.4
	elif data.passer_index >= 0 and data.passer_index < active_mates.size():
		var passer: AIFootballer = active_mates[data.passer_index]
		var to_player_dir: Vector2 = (player.global_position - passer.global_position).normalized()
		if to_player_dir == Vector2.ZERO:
			to_player_dir = Vector2.RIGHT
		ball.global_position = passer.global_position + to_player_dir * 10.0
		ball.reset_physics_interpolation()
		if data.opening_pass_loft_z > 0.0:
			ball.pass_to(passer, 0, player.global_position + Vector2(18.0, 0.0), 0.0, &"ai_cross", 165.0, 235.0, data.opening_pass_loft_z)
		else:
			ball.pass_to(passer, 0, player.global_position, 0.0, &"ai_pass", 240.0, 315.0)
		_opening_pass_in_flight = true
	else:
		ball.claim(player, 0, data.start_facing, false)
		if data.is_set_piece:
			player.configure_set_piece(true, data.default_lob_mode, data.type == ScenarioGenerator.ScenarioType.PENALTY_KICK)
			ball.global_position = data.ball_start_pos
			ball.reset_physics_interpolation()

	# Akan oyunda Klasik PES Yatay TV Kamerası (Soldan -> Sağa!); Duran toplarda Kale Arkası NSS Açısı!
	var look_off := Vector2(48.0, 0.0)
	var f_zoom: float = 0.72
	var a_zoom: float = 0.84
	var use_behind_goal: bool = data.is_set_piece
	if data.type == ScenarioGenerator.ScenarioType.CORNER_KICK:
		var sy: float = 1.0 if data.player_pos.y >= 0.0 else -1.0
		look_off = Vector2(-46.0, -96.0 * sy)
		f_zoom = 0.72
		a_zoom = 0.76
	elif data.type == ScenarioGenerator.ScenarioType.PENALTY_KICK:
		look_off = Vector2(36.0, 0.0)
		f_zoom = 0.96
		a_zoom = 1.02
	elif data.type == ScenarioGenerator.ScenarioType.FREE_KICK_EDGE:
		look_off = Vector2(56.0, 0.0)
		f_zoom = 0.78
		a_zoom = 0.88
	elif data.category == ScenarioGenerator.ScenarioCategory.BUILD_UP:
		look_off = Vector2(54.0, 0.0)
		f_zoom = 0.66
		a_zoom = 0.74
	elif data.category == ScenarioGenerator.ScenarioCategory.DEFENSIVE_PRESS:
		look_off = Vector2(36.0, 0.0)
		f_zoom = 0.72
		a_zoom = 0.78
	camera.setup_targets(player, ball, look_off, f_zoom, a_zoom, user_stats.get_vision_zoom_multiplier(), use_behind_goal)
	_roll_scenario_wind(data.is_set_piece and data.type != ScenarioGenerator.ScenarioType.PENALTY_KICK)

	_is_clutch_scenario = (match_minute >= 70 and absi(home_goals - away_goals) <= 1 and (data.category == ScenarioGenerator.ScenarioCategory.FINAL_THIRD or data.category == ScenarioGenerator.ScenarioCategory.SET_PIECE))
	var banner_title: String = ("KIRILMA ANI (%d') — %s" % [match_minute, data.title]) if _is_clutch_scenario else data.title
	var feed_title: String = ("KIRILMA ANI — %s" % data.title) if _is_clutch_scenario else data.title
	var banner_col: Color = Color(1.0, 0.9, 0.25, 1.0)
	var feed_hex: String = "#ffe65c"
	if _is_clutch_scenario:
		banner_col = Color(1.0, 0.72, 0.22, 1.0)
		feed_hex = "#ffbe3b"
	elif data.category == ScenarioGenerator.ScenarioCategory.BUILD_UP:
		banner_col = Color(0.38, 0.98, 0.68, 1.0)
		feed_hex = "#66ffaa"
	elif data.category == ScenarioGenerator.ScenarioCategory.DEFENSIVE_PRESS:
		banner_col = Color(0.32, 0.92, 1.0, 1.0)
		feed_hex = "#58e8ff"
	elif data.category == ScenarioGenerator.ScenarioCategory.SET_PIECE:
		banner_col = Color(1.0, 0.86, 0.24, 1.0)
		feed_hex = "#ffd84d"

	_push_feed("POZISYON: %s" % feed_title, feed_hex)
	_enter_state(MatchState.PLAYER_TURN, 1.4, data.turn_time_limit)
	camera.add_trauma(0.24 if _is_clutch_scenario else 0.14)
	hud.show_banner(banner_title, banner_col, 1.05 if _is_clutch_scenario else 0.85)
	_log_commentary(data.intro_commentary, banner_col)

func _return_to_fm_simulation() -> void:
	if _nephew_scenario_active:
		_nephew_scenario_active = false
		_nephew_actor = null
		if not GameState.has_flag("by_outcome_passed_nephew") and not GameState.has_flag("by_outcome_shot_goal"):
			if _nephew_passed_to:
				GameState.add_flag("by_outcome_passed_nephew")
			else:
				GameState.add_flag("by_outcome_shot_missed")
				_push_feed("Pas vermeyip kendin vurdun ama top aglarla bulusmadi! Hem hoca hem baskan kenarda ofkeli...", "#ff7666")
	if _loan_shark_penalty_active:
		_loan_shark_penalty_active = false
		if not GameState.has_flag("ls_outcome_defied_and_scored"):
			GameState.add_flag("ls_outcome_threw_penalty")
			_push_feed("Penalti kacti... Tribundeki siyah takim elbiseli adam basini sallayip telefonunu kapatti.", "#ff7666")
	if _absurd_day_scenario_active:
		_trigger_absurd_day_catastrophe()
	_clear_scenario_actors()
	if _is_halisaha_mode:
		_halisaha_round += 1
		if home_goals > away_goals or _halisaha_round >= HALISAHA_MAX_ROUNDS:
			_finish_halisaha_match()
		else:
			_launch_halisaha_round()
		return
	_enter_state(MatchState.SIMULATION)
	_sync_fm_header()

func _finish_halisaha_match() -> void:
	SoundFX.play_whistle()
	_clear_scenario_actors()
	var won: bool = home_goals > away_goals
	if not won:
		away_goals += 1
	score_changed.emit(home_goals, away_goals)
	GameState.pending_match_modifiers.erase("halisaha_mode")
	GameState.story_flags.erase("uk_match1_won")
	GameState.story_flags.erase("uk_match1_lost")
	GameState.add_flag("uk_match1_won" if won else "uk_match1_lost")
	GameState.modify_stamina(-16.0)
	GameState.advance_time_minutes(90)
	GameState.current_zone_id = &"club_campus"
	GameState.pending_town_spawn = &"bus_stop"
	_enter_state(MatchState.FULL_TIME)
	var header_line: String = "HALISAHA ZAFERI!" if won else "HALISAHA YENILGISI!"
	var note_line: String = (
		"Defanstan alip tek basina maci kopardin! Muhendisler sahanin ortasinda zipliyor."
		if won else
		"Uc pozisyonda da savunmayi asamadik, son saniye kontrasinda gol yedik! Soyunma odasi gergin..."
	)
	var summary: String = (
		"%s\n%s %d - %d %s\n\n"
		+ "%s\n\n"
		+ "(Bu gizli halisaha maci resmi lig puan durumunu etkilemez.)"
	) % [header_line, _home_club_name, home_goals, away_goals, _away_club_name, note_line]
	fm_overlay.show_full_time(summary)

func _finish_match() -> void:
	if _nephew_fake_injury_mode and not GameState.has_flag("by_outcome_faked_injury"):
		GameState.add_flag("by_outcome_faked_injury")
	if _nephew_pitch_test_mode and not GameState.has_flag("by_outcome_passed_nephew") and not GameState.has_flag("by_outcome_shot_goal") and not GameState.has_flag("by_outcome_shot_missed"):
		GameState.add_flag("by_outcome_shot_missed")
	if _loan_shark_fix_mode and not GameState.has_flag("ls_outcome_defied_and_scored") and not GameState.has_flag("ls_outcome_threw_penalty"):
		GameState.add_flag("ls_outcome_threw_penalty")
	if _absurd_day_mode and not GameState.has_flag("absurd_day_82_triggered"):
		away_goals = maxi(away_goals + 1, home_goals + 1)
		GameState.add_flag("absurd_day_82_triggered")
	SoundFX.play_whistle()
	GameState.advance_time_minutes(180)
	_clear_scenario_actors()
	GameState.record_match_result(
		home_goals,
		away_goals,
		evaluator.match_rating,
		evaluator.manager_trust,
		evaluator.goals_scored,
		evaluator.assists_made,
		evaluator.key_passes,
		evaluator.dribbles_won,
		player.current_stamina
	)
	_enter_state(MatchState.FULL_TIME)
	var report: Dictionary = GameState.last_match_report.duplicate(true)
	report["passes_completed"] = evaluator.passes_completed
	report["interceptions"] = evaluator.interceptions
	report["turnovers"] = evaluator.turnovers
	report["style_name"] = evaluator.get_style_name()
	report["subbed_off_minute"] = _subbed_off_minute if _player_subbed_off else 0
	if bool(report.get("is_player_mvp", false)):
		MusicManager.play_jingle(&"victory")
	fm_overlay.show_full_time_report(report)

func _return_to_starter_town() -> void:
	Engine.time_scale = 1.0
	SoundFX.stop_ambience()
	if not GameState.pending_post_match_return.is_empty() and str(GameState.pending_post_match_return.get("scene", "")) == "locker_room":
		SceneTransition.change_scene("res://scenes/world/locker_room.tscn", "diamonds_diagonal", 0.30)
		return
	SceneTransition.change_scene("res://scenes/world/starter_town.tscn", "diamonds_diagonal", 0.30)

func _clear_scenario_actors() -> void:
	_goal_celebrate_target = null
	_nephew_actor = null
	_clear_offside_state()
	if is_instance_valid(ball):
		ball.clear_actor_references()
	if is_instance_valid(player):
		player.clear_scenario_references()
	for ai in active_mates:
		if is_instance_valid(ai):
			ai.queue_free()
	for ai in active_opponents:
		if is_instance_valid(ai):
			ai.queue_free()
	active_mates.clear()
	active_opponents.clear()
	active_roster.clear()

func _make_scenario_stats(team_id: int, role: TacticsHelper.Role) -> FootballerStats:
	if role == TacticsHelper.Role.GK:
		return FootballerStats.create_preset(74, 45, 65, 65, 78, 45, 45, 72, 76, 30)
	if team_id == 0:
		if _is_halisaha_mode:
			return FootballerStats.create_preset(52, 40, 34, 34, 42, 34, 30, 35, 35, 45)
		return FootballerStats.create_preset(74, 70, 74, 76, 76, 76, 70, 58, 56, 65)
	# Rakip savunmacılar debug panelindeki _opp_marking_level değerini kullanır
	return FootballerStats.create_preset(66, 56, 64, 62, 62, 55, 50, _opp_marking_level, _opp_marking_level, 50)

func _enter_state(new_state: MatchState, custom_resolve_time: float = 1.4, custom_turn_time: float = 9.0) -> void:
	current_state = new_state
	match current_state:
		MatchState.SIMULATION:
			_opening_pass_in_flight = false
			_nss_ball_contact_active = false
			_goal_celebrate_target = null
			_goal_cam_switch_timer = -1.0
			player.stop_goal_celebration()
			hud.on_goal_broadcast_updated(false)
			pitch_world.visible = false
			pitch_world.process_mode = Node.PROCESS_MODE_DISABLED
			fm_overlay.visible = true
			player.set_manual_control(false)
			_target_time_scale = 1.0
			Engine.time_scale = 1.0
			hud.set_action_hud_visible(false)

		MatchState.PLAYER_TURN:
			_nss_ball_contact_active = false
			_volley_hang_active = false
			_shot_live_timer = 0.0
			_goal_celebrate_target = null
			_goal_cam_switch_timer = -1.0
			player.stop_goal_celebration()
			hud.on_goal_broadcast_updated(false)
			camera.ball_follow_blend = 0.32
			fm_overlay.visible = false
			get_viewport().gui_release_focus()
			pitch_world.visible = true
			pitch_world.process_mode = Node.PROCESS_MODE_INHERIT
			_loose_ball_far_timer = 0.0
			# Açılış pası havadayken normal oyun hızında oyuncunun ayağına gelsin; top ayağa ulaşınca kısa 0.50sn sakin okuma!
			if _opening_pass_in_flight:
				_entry_read_timer = 0.0
			elif _is_set_piece_waiting_kick:
				_entry_read_timer = 0.0
			elif _defensive_press_active:
				_entry_read_timer = 0.45
			else:
				_entry_read_timer = 0.55
			player.set_manual_control(true)
			_target_time_scale = aim_time_scale if _is_set_piece_waiting_kick else (0.22 if _entry_read_timer > 0.0 else active_play_time_scale)
			Engine.time_scale = _target_time_scale
			camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM if _is_set_piece_waiting_kick else MatchCamera.CameraMode.PLAYER_FOLLOW)
			hud.set_action_hud_visible(true)
			hud.on_match_state_changed("SIRA SENDE", true, player.has_ball(), _current_objective_hint)

		MatchState.RESOLVE:
			_opening_pass_in_flight = false
			_nss_ball_contact_active = false
			get_viewport().gui_release_focus()
			player.set_manual_control(false)
			_target_time_scale = 0.92 if _scenario_goal_scored else 1.0
			_resolve_timer = custom_resolve_time
			if not _scenario_goal_scored:
				camera.set_camera_mode(MatchCamera.CameraMode.RESOLVE_BALL)
			hud.on_match_state_changed("GOL SEVINCI!" if _scenario_goal_scored else "POZISYON SONUCU", false, false)

		MatchState.FULL_TIME:
			_opening_pass_in_flight = false
			_nss_ball_contact_active = false
			pitch_world.visible = false
			pitch_world.process_mode = Node.PROCESS_MODE_DISABLED
			fm_overlay.visible = true
			player.set_manual_control(false)
			_target_time_scale = 1.0
			Engine.time_scale = 1.0
			hud.set_action_hud_visible(false)

	match_state_changed.emit(current_state)

func _unhandled_input(event: InputEvent) -> void:
	if hud != null and hud.is_tutorial_open():
		if event is InputEventKey:
			var tk := event as InputEventKey
			if tk.pressed and not tk.is_echo():
				if tk.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_H]:
					hud.hide_match_tutorial()
					get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_debug"):
		hud.toggle_debug_panel()
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo():
			if ke.physical_keycode == KEY_H and current_state != MatchState.FULL_TIME and not _halftime_paused and not _social_paused:
				_tutorial_paused = true
				if current_state == MatchState.PLAYER_TURN:
					pitch_world.process_mode = Node.PROCESS_MODE_DISABLED
				hud.show_match_tutorial()
				get_viewport().set_input_as_handled()
				return
			if ke.physical_keycode == KEY_1:
				_set_sim_speed(1.0)
			elif ke.physical_keycode == KEY_2:
				_set_sim_speed(2.0)
			elif ke.physical_keycode == KEY_3:
				_set_sim_speed(4.0)
			elif ke.physical_keycode == KEY_V and not _player_subbed_off and not _bench_waiting_sub_in and current_state != MatchState.FULL_TIME:
				_set_effort_mode((_effort_mode + 1) % 3, true)
			elif ke.physical_keycode == KEY_R and current_state != MatchState.SIMULATION:
				_return_to_fm_simulation()

func _on_match_tutorial_closed() -> void:
	_tutorial_paused = false
	if current_state == MatchState.PLAYER_TURN or current_state == MatchState.RESOLVE:
		pitch_world.process_mode = Node.PROCESS_MODE_INHERIT

func _set_sim_speed(mult: float) -> void:
	sim_speed_multiplier = mult
	_sync_fm_header()

func _set_effort_mode(mode_idx: int, announce: bool = true) -> void:
	if _player_subbed_off and announce:
		return
	_effort_mode = clampi(mode_idx, 0, 2)
	var drain_mult: float = 1.0
	var speed_mult: float = 1.0
	var mode_label: String = "NORMAL (%100 Enerji)"
	var mode_hex: String = "#ffe066"
	var mode_col: Color = Color(1.0, 0.88, 0.40, 1.0)
	if _effort_mode == EffortMode.ECO:
		drain_mult = 0.50
		speed_mult = 0.94
		mode_label = "EKONOMIK (%50 Enerji Tasarrufu)"
		mode_hex = "#66f0aa"
		mode_col = Color(0.45, 0.96, 0.72, 1.0)
	elif _effort_mode == EffortMode.HIGH:
		drain_mult = 1.45
		speed_mult = 1.06
		mode_label = "YUKSEK EFOR (%145 Enerji, ++Pozisyon)"
		mode_hex = "#ff7b61"
		mode_col = Color(1.0, 0.48, 0.36, 1.0)
	player.set_effort_multipliers(drain_mult, speed_mult)
	fm_overlay.update_effort_mode(_effort_mode)
	hud.on_effort_mode_changed(_effort_mode)
	if announce:
		SoundFX.play_confirm()
		_push_feed("Efor modu degisti: %s" % mode_label, mode_hex)
		if current_state == MatchState.PLAYER_TURN:
			_log_commentary("Efor Modu: %s" % mode_label, mode_col)

func _sync_fm_header() -> void:
	fm_overlay.update_header(match_minute, sim_speed_multiplier, home_goals, away_goals, home_possession, home_shots, away_shots, _home_club_name, _away_club_name)
	hud.on_clock_updated(match_minute, sim_speed_multiplier)

func _clear_offside_state() -> void:
	_offside_flagged_attackers.clear()
	_offside_pass_team = -1

func _on_ball_kicked_offside_check(kicker: Node2D, _dir: Vector2, _spd: float, _spin: float, kick_kind: StringName) -> void:
	_clear_offside_state()
	if current_state == MatchState.SIMULATION or current_state == MatchState.FULL_TIME or _offside_called_this_scenario:
		return
	# Korner, penalti ve uzaklastirmada ofsayt olmaz!
	if _current_scenario_type == ScenarioGenerator.ScenarioType.CORNER_KICK or _current_scenario_type == ScenarioGenerator.ScenarioType.PENALTY_KICK:
		return
	if kick_kind == &"ai_clear":
		return
	var is_pass_like: bool = (
		kick_kind == &"pass_direct"
		or kick_kind == &"pass_through"
		or kick_kind == &"pass_lob"
		or kick_kind == &"ai_pass"
		or kick_kind == &"ai_cross"
	)
	if not is_pass_like or not is_instance_valid(kicker):
		return
	var att_team: int = 0 if kicker == player else ((kicker as AIFootballer).team_id if kicker is AIFootballer else -1)
	if att_team < 0:
		return
	var def_xs: Array[float] = []
	for actor in active_roster:
		if not is_instance_valid(actor):
			continue
		var t_id: int = 0 if actor == player else ((actor as AIFootballer).team_id if actor is AIFootballer else -1)
		if t_id != att_team and t_id >= 0:
			def_xs.append(actor.global_position.x)
	if def_xs.is_empty():
		return
	var bx: float = ball.global_position.x
	for actor in active_roster:
		if not is_instance_valid(actor) or actor == kicker:
			continue
		var t_id2: int = 0 if actor == player else ((actor as AIFootballer).team_id if actor is AIFootballer else -1)
		if t_id2 == att_team:
			if TacticsHelper.is_position_offside(att_team, actor.global_position.x, bx, def_xs, 5.0):
				_offside_flagged_attackers.append(actor)
	if not _offside_flagged_attackers.is_empty():
		_offside_pass_team = att_team

func _trigger_offside_call(offender: Node2D) -> void:
	if _offside_called_this_scenario or _scenario_outcome_locked or _scenario_goal_scored:
		return
	_offside_called_this_scenario = true
	_scenario_outcome_locked = true
	_clear_offside_state()
	SoundFX.play_whistle()
	ball.reset_to(ball.global_position)
	camera.add_trauma(0.22)
	var is_user_off: bool = (offender == player)
	if is_user_off:
		evaluator.record_turnover(false)
		_reset_action_streak()
	hud.show_banner("OFSAYT! (YARDIMCI HAKEM BAYRAGI)", Color(1.0, 0.72, 0.18, 1.0), 1.25)
	var msg: String = "BAYRAK KALKTI! Ofsayt pozisyonunda yakalandin — endirekt serbest vurus!" if is_user_off else "BAYRAK KALKTI! Takim arkadasin ofsayta dustu!"
	_log_commentary(msg, Color(1.0, 0.78, 0.25, 1.0))
	_push_feed("Ofsayt bayragi kalkti, atak kesildi.", "#f59e0b")
	if current_state == MatchState.PLAYER_TURN or current_state == MatchState.RESOLVE:
		_enter_state(MatchState.RESOLVE, 1.15)

func _on_ball_owner_changed(new_owner: Node2D, _prev_owner: Node2D) -> void:
	if is_instance_valid(new_owner) and not _offside_flagged_attackers.is_empty():
		if _offside_flagged_attackers.has(new_owner):
			_trigger_offside_call(new_owner)
			return
		var owner_team: int = 0 if new_owner == player else ((new_owner as AIFootballer).team_id if new_owner is AIFootballer else -1)
		if owner_team != _offside_pass_team:
			_clear_offside_state()
	if current_state == MatchState.RESOLVE:
		if is_instance_valid(new_owner) and new_owner is AIFootballer and (new_owner as AIFootballer).team_id == 0:
			_resolve_timer = maxf(_resolve_timer, 1.65)
		return
	if current_state != MatchState.PLAYER_TURN:
		return
	if new_owner == player:
		if _opening_pass_in_flight:
			_opening_pass_in_flight = false
			_entry_read_timer = 0.45
			_target_time_scale = 0.22
		if _defensive_press_active:
			_handle_player_ball_win("TOP KAPILDI! KONTRAYA CIK!")
		hud.on_match_state_changed("SIRA SENDE", true, true, _current_objective_hint if _is_set_piece_waiting_kick else "")
	elif is_instance_valid(new_owner):
		_opening_pass_in_flight = false
		if _nephew_scenario_active and is_instance_valid(_nephew_actor) and new_owner == _nephew_actor:
			_nephew_passed_to = true
		if _defensive_press_active:
			hud.on_match_state_changed("PRES", true, false, _current_objective_hint)
		else:
			hud.on_match_state_changed("VER-KAC SEKANSI", true, false)
	elif _defensive_press_active:
		hud.on_match_state_changed("PRES", true, false, _current_objective_hint)
	else:
		hud.on_match_state_changed("VER-KAC SEKANSI", true, false)

func _unfreeze_set_piece_actors() -> void:
	if not _is_set_piece_waiting_kick:
		return
	_is_set_piece_waiting_kick = false
	for a in active_roster:
		if is_instance_valid(a) and a is AIFootballer:
			(a as AIFootballer).set_piece_frozen = false

func _handle_player_ball_win(banner_txt: String) -> void:
	if not _defensive_press_active:
		return
	_defensive_press_active = false
	_attack_momentum = 1
	evaluator.record_interception()
	_add_action_streak(1)
	_advance_coach_order(&"steal")
	SoundFX.play_confirm()
	_spawn_pitch_vfx(VFX_GOAL_SPARKLE, 8, 15.0, player.global_position, 0.50, Color(0.32, 0.96, 1.0, 0.90), 8)
	camera.add_trauma(0.30)
	camera.punch_zoom(0.08)
	_trigger_hit_stop(0.048, 0.05)
	hud.show_banner(banner_txt, Color(0.30, 0.96, 1.0, 1.0), 0.95)
	_log_commentary("Harika mudahale! Top sende — simdi ileri kosan arkadaslarini gor!", Color(0.32, 0.98, 1.0, 1.0))
	_push_feed("Rakibin pasini kesip topu kaptin! (+0.36 Puan)", "#58e8ff")

func _on_player_defensive_tackle(_victim: AIFootballer) -> void:
	_handle_player_ball_win("MUTHIS TOP KAPMA! KONTRA!")

func _on_player_aim_mode_changed(is_aiming: bool) -> void:
	if current_state != MatchState.PLAYER_TURN:
		return
	if _nss_ball_contact_active:
		_target_time_scale = nss_contact_time_scale
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM)
		return
	if is_aiming or _entry_read_timer > 0.0:
		_target_time_scale = aim_time_scale
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM)
	else:
		_target_time_scale = active_play_time_scale
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_FOLLOW)

func _on_player_nss_stage_changed(in_ball_contact: bool) -> void:
	_nss_ball_contact_active = in_ball_contact
	if current_state != MatchState.PLAYER_TURN:
		return
	if in_ball_contact:
		_entry_read_timer = 0.0
		_target_time_scale = nss_contact_time_scale
		Engine.time_scale = nss_contact_time_scale
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM)
	else:
		_target_time_scale = aim_time_scale if player.is_aim_mode else active_play_time_scale

func _on_player_volley_prompt(active: bool, _ratio: float) -> void:
	_volley_hang_active = active
	if not active and current_state == MatchState.PLAYER_TURN and not _nss_ball_contact_active:
		_target_time_scale = aim_time_scale if player.is_aim_mode else active_play_time_scale

func _on_player_strike_quality(quality: StringName) -> void:
	match quality:
		&"perfect":
			hud.show_banner("MUKEMMEL TEMAS!", Color(0.32, 1.0, 0.56, 1.0), 0.70)
		&"volley":
			hud.show_banner("MUTHIS VOLE / KAFA!", Color(1.0, 0.88, 0.24, 1.0), 0.95)
			_add_action_streak(1)
		&"overhit":
			hud.show_banner("GUCU TASIRDIN!", Color(1.0, 0.44, 0.30, 1.0), 0.72)
		&"shank":
			hud.show_banner("KOTU TEMAS! (KENAR)", Color(1.0, 0.34, 0.30, 1.0), 0.75)
		&"pressured":
			hud.show_banner("BASKI ALTINDA ISKA!", Color(1.0, 0.32, 0.30, 1.0), 0.80)

func _on_player_foul_drawn(fouler: AIFootballer, foul_pos: Vector2, is_penalty: bool) -> void:
	if current_state != MatchState.PLAYER_TURN or _scenario_goal_scored:
		return
	SoundFX.play_whistle()
	_add_action_streak(1)
	_nss_ball_contact_active = false
	_entry_read_timer = 0.0
	camera.add_trauma(0.42)
	camera.punch_zoom(0.08)

	var clamped_pos := Vector2(clampf(foul_pos.x, 80.0, 420.0), clampf(foul_pos.y, -180.0, 180.0))
	var foul_num: int = fouler.shirt_number if is_instance_valid(fouler) else 4

	if is_penalty:
		_current_scenario_type = ScenarioGenerator.ScenarioType.PENALTY_KICK
		_current_scenario_cat = ScenarioGenerator.ScenarioCategory.SET_PIECE
		_is_set_piece_waiting_kick = true
		player.global_position = Vector2(362.0, 0.0)
		player.facing_dir = Vector2.RIGHT
		player.reset_physics_interpolation()
		ball.reset_to(Vector2(372.0, 0.0))
		ball.claim(player, 0, Vector2.RIGHT, false)
		ball.global_position = Vector2(372.0, 0.0)
		ball.reset_physics_interpolation()
		player.configure_set_piece(true, false, true)
		for opp in active_opponents:
			if not is_instance_valid(opp):
				continue
			opp.set_piece_frozen = true
			if opp.role == TacticsHelper.Role.GK:
				opp.is_penalty_gk = true
				opp.global_position = Vector2(470.0, 0.0)
				opp.home_position = Vector2(470.0, 0.0)
			else:
				opp.global_position = Vector2(minf(opp.global_position.x, 322.0), opp.global_position.y)
			opp.reset_physics_interpolation()
		for mate in active_mates:
			if is_instance_valid(mate):
				mate.set_piece_frozen = true
				mate.global_position = Vector2(minf(mate.global_position.x, 326.0), mate.global_position.y)
				mate.reset_physics_interpolation()
		_roll_scenario_wind(false)
		camera.setup_targets(player, ball, Vector2(36.0, 0.0), 0.96, 1.02, user_stats.get_vision_zoom_multiplier(), true)
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM)
		hud.show_banner("PENALTI KAZANDIN! (SARI KART #%d)" % foul_num, Color(1.0, 0.88, 0.20, 1.0), 1.35)
		_log_commentary("Ceza sahasinda indirildin! Hakem beyaz noktayi gosterdi — NSS Penaltisi!", Color(1.0, 0.90, 0.25, 1.0))
		_push_feed("Calim aninda penalti kazandin! (#%d Sari Kart)" % foul_num, "#ffe65c")
	else:
		_current_scenario_type = ScenarioGenerator.ScenarioType.FREE_KICK_EDGE
		_current_scenario_cat = ScenarioGenerator.ScenarioCategory.SET_PIECE
		_is_set_piece_waiting_kick = true
		var to_goal: Vector2 = (Vector2(TacticsHelper.PITCH_HALF_W, 0.0) - clamped_pos).normalized()
		var perp := Vector2(-to_goal.y, to_goal.x)
		player.global_position = clamped_pos - to_goal * 9.0
		player.facing_dir = to_goal
		player.reset_physics_interpolation()
		ball.reset_to(clamped_pos)
		ball.claim(player, 0, to_goal, false)
		ball.global_position = clamped_pos
		ball.reset_physics_interpolation()
		player.configure_set_piece(true, false, false)

		# Baraj kurulumu (2 rakip savunmacı 68px öne baraj kurar; faul yapan dahil diğerleri topun önünden çekilir!)
		var wall_count: int = 0
		var back_idx: int = 0
		for opp in active_opponents:
			if not is_instance_valid(opp):
				continue
			opp.set_piece_frozen = true
			if opp.role == TacticsHelper.Role.GK:
				opp.global_position = Vector2(464.0, clampf(clamped_pos.y * 0.16, -20.0, 20.0))
				opp.home_position = opp.global_position
				opp.reset_physics_interpolation()
			elif wall_count < 2:
				var side_off: float = -10.0 if wall_count == 0 else 10.0
				opp.global_position = clamped_pos + to_goal * 68.0 + perp * side_off
				opp.reset_physics_interpolation()
				wall_count += 1
			else:
				var mark_x: float = clampf(clamped_pos.x + 95.0, 320.0, 422.0)
				var mark_y: float = -65.0 + float(back_idx) * 58.0
				opp.global_position = Vector2(mark_x, clampf(mark_y, -150.0, 150.0))
				opp.reset_physics_interpolation()
				back_idx += 1
		for mate in active_mates:
			if is_instance_valid(mate):
				mate.set_piece_frozen = true
				if mate.global_position.distance_to(clamped_pos) < 38.0:
					mate.global_position = clamped_pos + Vector2(64.0, -54.0)
					mate.reset_physics_interpolation()
		_roll_scenario_wind(true)
		camera.setup_targets(player, ball, Vector2(56.0, 0.0), 0.78, 0.88, user_stats.get_vision_zoom_multiplier(), true)
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_AIM)
		hud.show_banner("FAUL! SARI KART (#%d) -> NSS FRIKIGI!" % foul_num, Color(1.0, 0.86, 0.22, 1.0), 1.30)
		_log_commentary("Sert mudahale! #%d sari kart gordu — barajin ustunden NSS frikigi!" % foul_num, Color(1.0, 0.88, 0.30, 1.0))
		_push_feed("Harika calimla tehlikeli noktadan frikik kazandin! (#%d Sari Kart)" % foul_num, "#ffd84d")

	_target_time_scale = aim_time_scale
	Engine.time_scale = aim_time_scale
	hud.on_match_state_changed("DURAN TOP", true, true, "Oklar:Nisan | [A] Salinan Guc -> Buyuk NSS Topundan Falso/Asirtma!")

func _on_player_action_executed(
	kind: StringName,
	_direction: Vector2,
	power_ratio: float,
	spin_ratio: float,
	target_mate: Node2D
) -> void:
	_unfreeze_set_piece_actors()
	if _absurd_day_scenario_active:
		_trigger_absurd_day_catastrophe()
		_enter_state(MatchState.RESOLVE, 1.65)
		return
	_spawn_pitch_vfx(VFX_KICK_DUST, 6, 16.0, ball.global_position, 0.48, Color(0.84, 0.96, 0.78, 0.82), 2)
	if _is_rainy_match:
		_spawn_pitch_vfx(VFX_TURF_SPLASH, 8, 18.0, ball.global_position, 0.50, Color(0.76, 1.0, 0.84, 0.82), 3)
	var is_long_pass_nss: bool = ((kind == &"shot" or kind == &"shot_lob") and target_mate != null and player.global_position.x < 245.0)
	if (kind == &"shot" or kind == &"shot_lob" or kind == &"volley") and not is_long_pass_nss:
		_entry_read_timer = 0.0
		_volley_hang_active = false
		home_shots += 1
		var dist_to_goal: float = player.global_position.distance_to(Vector2(TacticsHelper.PITCH_HALF_W, 0.0))
		evaluator.record_shot(dist_to_goal, absf(spin_ratio), player.has_open_teammate())
		GameState.add_skill_usage_xp("shooting", 12.0 + power_ratio * 10.0)
		if absf(spin_ratio) >= 0.25:
			GameState.add_skill_usage_xp("curve", 16.0 + absf(spin_ratio) * 18.0)
		var trauma_amt: float = lerpf(0.45, 0.88, power_ratio)
		var freeze_dur: float = lerpf(0.050, 0.095, power_ratio)
		SoundFX.play_kick()
		camera.add_trauma(trauma_amt)
		if power_ratio >= 0.35 or kind == &"volley" or absf(spin_ratio) >= 0.25 or _action_streak >= 3:
			var wave_sc: float = lerpf(0.50, 0.86, power_ratio)
			var wave_path: String = pick_shot_vfx_path(kind, power_ratio, spin_ratio, _action_streak >= 3)
			var wave_tint: Color = Color(1.0, 0.94, 0.82, 0.94) if wave_path == VFX_SHOT_FIRE else (Color(0.76, 0.96, 1.0, 0.92) if wave_path == VFX_SHOT_STEEL else Color(1.0, 0.90, 0.45, 0.88))
			_spawn_pitch_vfx(wave_path, 6, 18.0, ball.global_position, wave_sc, wave_tint, 4)
		if absf(spin_ratio) >= 0.25 or kind == &"shot_lob" or kind == &"volley" or _action_streak >= 3:
			var sp_tint: Color = Color(0.68, 0.96, 1.0, 0.92) if absf(spin_ratio) >= 0.25 else Color(1.0, 0.94, 0.62, 0.92)
			_spawn_pitch_vfx(VFX_SPARKLE_STEEL, 8, 17.0, ball.global_position, 0.56, sp_tint, 5)
		if _is_rainy_match:
			_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 18.0, ball.global_position, 0.66, Color(0.86, 0.97, 1.0, 0.92), 4)
		_trigger_hit_stop(freeze_dur, 0.025)
		var shot_msg: String = "MUTHIS TEK DOKUNUS VOLE! Top fuze gibi kaleye gidiyor!" if kind == &"volley" else ("Klas bir asirtma denemesi! Kalecinin ustunden suzuluyor!" if kind == &"shot_lob" else "Sert bir vurus cikti! Top kaleye gidiyor!")
		_log_commentary(shot_msg, Color(1.0, 0.72, 0.3, 1.0))
		# Şut sonrası oyuncuyu dondurma! Seken top / direk karambolü için sahada koşmaya devam et!
		_shot_live_timer = 2.8 if (_current_scenario_type == ScenarioGenerator.ScenarioType.CORNER_KICK) else 2.4
		_target_time_scale = active_play_time_scale
		camera.ball_follow_blend = 0.58
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_FOLLOW)
		hud.on_match_state_changed("SUT TAKIBI", true, false, "Seken top veya direk donusu icin ceza sahasina kos!")
		if power_ratio >= 0.42:
			camera.punch_zoom(lerpf(0.04, 0.09, power_ratio))
	else:
		SoundFX.play_kick()
		_entry_read_timer = 0.0
		camera.add_trauma(0.18)
		_trigger_hit_stop(0.024, 0.12)
		camera.set_camera_mode(MatchCamera.CameraMode.PLAYER_FOLLOW)
		_target_time_scale = active_play_time_scale
		var mate_num: String = ("#%d" % (target_mate as AIFootballer).shirt_number) if (is_instance_valid(target_mate) and target_mate is AIFootballer) else "bos alana"
		var p_label: String = "Havadan uzun pas" if (kind == &"pass_lob" or kind == &"shot_lob") else ("Ara pasi" if kind == &"pass_through" else "Kisa pas")
		_log_commentary("%s %s yonune gonderildi — ileri kosup [X/Q] ile geri iste!" % [p_label, mate_num], Color(0.55, 0.9, 1.0, 1.0))

func _on_player_feint_executed(beat_defender: bool, is_perfect_timing: bool, _defender: AIFootballer) -> void:
	if beat_defender:
		evaluator.record_dribble_burst_success()
		_add_action_streak(1)
		_spawn_pitch_vfx(VFX_FEINT_DUST, 6, 18.0, player.global_position, 0.50, Color(0.76, 0.98, 1.0, 0.78), 2)
		if _is_rainy_match:
			_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 18.0, player.global_position, 0.46, Color(0.84, 0.96, 1.0, 0.82), 3)
		if is_perfect_timing:
			camera.add_trauma(0.36)
			camera.punch_zoom(0.10)
			_trigger_hit_stop(0.052, 0.05)
			hud.show_banner("MUKEMMEL CALIM!", Color(0.28, 1.0, 0.95, 1.0), 0.65)
			_log_commentary("Zamanlama kusursuz! Savunmacinin bileklerini kirdi!", Color(0.32, 1.0, 0.82, 1.0))
			_push_feed("Mukemmel calimla rakibini oyundan dusurdun!", "#56f0ff")
		else:
			camera.add_trauma(0.24)
			_trigger_hit_stop(0.032, 0.07)
			hud.show_banner("CALIM!", Color(0.45, 0.95, 1.0, 1.0), 0.5)
			_log_commentary("Bilek hareketiyle rakibinden siyrildi!", Color(0.45, 0.98, 0.85, 1.0))
	else:
		camera.add_trauma(0.10)

func _on_player_pass_called() -> void:
	_log_commentary("Elini kaldirdi, pas istiyor!", Color(0.8, 0.92, 1.0, 1.0))

func _on_ball_pass_completed(passer: Node2D, receiver: Node2D, kick_kind: StringName, dist: float, is_forward: bool) -> void:
	if passer == player and receiver != player:
		if _nephew_scenario_active and is_instance_valid(_nephew_actor) and receiver == _nephew_actor:
			_nephew_passed_to = true
		# 1. Orta sahadan üst üste pas zinciri (Tiki-Taka!)
		_scenario_pass_chain += 1
		var is_bu: bool = (_current_scenario_cat == ScenarioGenerator.ScenarioCategory.BUILD_UP)
		evaluator.record_pass_completed(kick_kind == &"pass_through", dist, is_forward, is_bu)
		_add_action_streak(1)
		_advance_coach_order(&"pass")
		_attack_momentum = 1
		SoundFX.play_confirm()
		_spawn_pitch_vfx(VFX_GOAL_SPARKLE, 8, 16.0, receiver.global_position, 0.42, Color(0.35, 1.0, 0.62, 0.85), 6)
		var msg: String = "Inanilmaz ara pasi adrese teslim! Atak devam ediyor!" if kick_kind == &"pass_through" else ("Ters kanada harika uzun pas! Ileri kos!" if ((kick_kind == &"pass_lob" or kick_kind == &"shot_lob") and dist >= 165.0) else "Isabetli pas! Ceza sahasina kos, [X/Q] ile geri iste!")
		_log_commentary(msg, Color(0.45, 1.0, 0.55, 1.0))
		if current_state == MatchState.PLAYER_TURN:
			var b_txt: String = ("TIKI-TAKA SERISI! (x%d PAS)" % _scenario_pass_chain) if _scenario_pass_chain >= 2 else "HARIKA PAS! ATAK SURUYOR!"
			hud.show_banner(b_txt, Color(0.35, 1.0, 0.65, 1.0), 0.72)
	elif passer != player and _defensive_press_active:
		_defensive_press_timer = minf(_defensive_press_timer, 0.90)

func _on_ball_pass_intercepted(passer: Node2D, interceptor: Node2D) -> void:
	if _scenario_outcome_locked or _scenario_goal_scored:
		return
	if interceptor == player:
		_handle_player_ball_win("PAS ARASI! KONTRAYA CIK!")
		return
	if passer == player:
		evaluator.record_turnover(true)
		_reset_action_streak()
		camera.add_trauma(0.32)
		_log_commentary("Rakip savunma pas arasina girdi!", Color(1.0, 0.42, 0.35, 1.0))
		_push_feed("Pasin savunma tarafindan kesildi.", "#ff6b6b")
		if current_state == MatchState.PLAYER_TURN and player.global_position.distance_to(ball.global_position) <= 155.0 and not _gegenpress_used:
			_gegenpress_used = true
			_defensive_press_active = true
			_defensive_press_timer = 2.2
			hud.show_banner("TOP KAPILDI! [X] PRES + [A] MUDAHALE!", Color(1.0, 0.52, 0.30, 1.0), 0.90)
			hud.on_match_state_changed("PRES", true, false, "SAVUNMA! [X] Basili: Rakibe Git | [A] Mudahale!")
		elif current_state == MatchState.PLAYER_TURN:
			_scenario_outcome_locked = true
			_enter_state(MatchState.RESOLVE, 1.05)

func _on_opponent_tackle_attempted(_defender: AIFootballer, target: Node2D, succeeded: bool) -> void:
	if _scenario_outcome_locked or _scenario_goal_scored:
		return
	if target == player and succeeded:
		evaluator.record_turnover(false)
		_reset_action_streak()
		camera.add_trauma(0.45)
		_trigger_hit_stop(0.05, 0.04)
		hud.show_banner("TOP KAYBI", Color(1.0, 0.35, 0.3, 1.0), 0.65)
		_log_commentary("Sert mudahale! Savunma topu ayagindan soktu.", Color(1.0, 0.4, 0.35, 1.0))
		_push_feed("Ikili mucadelede topu kaybettin.", "#ff6b6b")
		if current_state == MatchState.PLAYER_TURN:
			_scenario_outcome_locked = true
			_enter_state(MatchState.RESOLVE, 1.10)

func _on_ai_pass_sent(_passer: AIFootballer, _target: Node2D, _team_id: int) -> void:
	pass

func _on_ai_shot_fired(shooter: AIFootballer, team_id: int) -> void:
	if team_id == 0:
		home_shots += 1
		SoundFX.play_kick()
		_spawn_pitch_vfx(VFX_KICK_DUST, 6, 16.0, ball.global_position, 0.45, Color(0.84, 0.96, 0.78, 0.78), 2)
		if _nephew_scenario_active and is_instance_valid(_nephew_actor) and shooter == _nephew_actor:
			_log_commentary("#99 %s toptan kacarken top kaval kemigine carpti — KOSEYE GIDIYOR!!" % _nephew_display_name, Color(1.0, 0.90, 0.28, 1.0))
		elif is_instance_valid(shooter):
			_log_commentary("Takim arkadasin #%d kaleye sert vurdu!" % shooter.shirt_number, Color(1.0, 0.82, 0.38, 1.0))
		if current_state == MatchState.RESOLVE:
			_resolve_timer = maxf(_resolve_timer, 1.65)
		camera.set_camera_mode(MatchCamera.CameraMode.RESOLVE_BALL)

func _on_ball_gk_parried(_gk_node: Node2D, rebound_pos: Vector2) -> void:
	if _scenario_goal_scored or _scenario_outcome_locked or current_state == MatchState.SIMULATION or current_state == MatchState.FULL_TIME:
		return
	SoundFX.play_kick()
	SoundFX.play_crowd_gasp()
	_spawn_pitch_vfx(VFX_SHOT_STEEL, 6, 18.0, rebound_pos, 0.56, Color(0.74, 0.96, 1.0, 0.94), 8)
	_spawn_pitch_vfx(VFX_SPARKLE_STEEL, 8, 17.0, rebound_pos, 0.50, Color(0.88, 0.97, 1.0, 0.90), 9)
	if _is_rainy_match:
		_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 18.0, rebound_pos, 0.56, Color(0.84, 0.96, 1.0, 0.86), 8)
	camera.add_trauma(0.36)
	# Kaleciden seken top! Süreyi uzat, oyuncu zaten canlı koşuyor!
	_shot_live_timer = maxf(_shot_live_timer, 3.0)
	camera.ball_follow_blend = 0.42
	hud.show_banner("KALECIDEN SEKTI! TAMAMLA!", Color(1.0, 0.86, 0.24, 1.0), 0.95)
	_log_commentary("Kaleci sert sutu celdi! Seken top ceza sahasinda — kos ve tamamla!", Color(1.0, 0.88, 0.32, 1.0))

func _on_ball_post_hit(impact_speed: float) -> void:
	if _scenario_goal_scored or _scenario_outcome_locked or current_state == MatchState.SIMULATION or current_state == MatchState.FULL_TIME:
		return
	if impact_speed <= 120.0 or _scenario_post_hit_cd > 0.0:
		return
	_scenario_post_hit_cd = 0.65
	_scenario_post_hit_recent_t = 1.25
	SoundFX.play_post()
	SoundFX.play_crowd_gasp()
	_spawn_pitch_vfx(VFX_POST_SPARK, 6, 18.0, ball.global_position, 0.56, Color(1.0, 0.94, 0.62, 0.95), 10)
	camera.add_trauma(clampf(impact_speed / 450.0, 0.25, 0.6))
	if not _scenario_post_hit_logged:
		_scenario_post_hit_logged = true
		_log_commentary("DIREKTEN DONDU! Top oyunda!", Color(1.0, 0.82, 0.25, 1.0))
		_push_feed("Inanilmaz an! Sutun direkten dondu!", "#ffda57")
	if ball.global_position.x < TacticsHelper.PITCH_HALF_W - 1.0:
		_shot_live_timer = maxf(_shot_live_timer, 3.0)
		camera.ball_follow_blend = 0.42
		hud.show_banner("DIREKTEN DONDU! TAMAMLA!", Color(1.0, 0.84, 0.22, 1.0), 0.95)

func _on_ball_out_of_bounds(kind: StringName, _exit_pos: Vector2, _last_team: int) -> void:
	if current_state == MatchState.SIMULATION or current_state == MatchState.FULL_TIME or _scenario_goal_scored or _scenario_outcome_locked:
		return
	_scenario_outcome_locked = true
	var msg: String = "Top disari cikti! (%s)" % String(kind).to_upper()
	_log_commentary(msg, Color(0.85, 0.9, 0.96, 1.0))
	_push_feed("Pozisyon aut/tac ile sonuclandi.", "#cbd6e2")
	_enter_state(MatchState.RESOLVE, 0.95)

func _on_goal_entered(body: Node2D, scoring_team: int) -> void:
	if body != ball or _scenario_goal_scored or _scenario_outcome_locked or current_state == MatchState.SIMULATION or current_state == MatchState.FULL_TIME:
		return
	_scenario_goal_scored = true
	_scenario_outcome_locked = true
	hud.clear_banner()
	var was_post_in_goal: bool = (_scenario_post_hit_logged and _scenario_post_hit_recent_t > 0.0)
	if was_post_in_goal:
		fm_overlay.remove_recent_feed_matching("%02d'" % match_minute, "direkten dondu")

	var by_user: bool = (scoring_team == 0 and ball.last_touch_node == player)
	var assisted_by_user: bool = (scoring_team == 0 and not by_user and (ball.last_passer_node == player or ball.prev_passer_node == player))
	var scorer_node: Node2D = player
	if scoring_team == 0 and not by_user and is_instance_valid(ball.last_touch_node):
		scorer_node = ball.last_touch_node
	elif scoring_team == 1 and is_instance_valid(ball.last_touch_node):
		scorer_node = ball.last_touch_node

	if _stadium_visuals != null:
		_stadium_visuals.trigger_goal_celebration(scoring_team, scorer_node.global_position)
	var goal_wave_path: String = VFX_SHOT_FIRE if scoring_team == 0 else VFX_SHOT_STEEL
	var goal_wave_tint: Color = Color(1.0, 0.92, 0.72, 0.96) if scoring_team == 0 else Color(0.84, 0.92, 1.0, 0.92)
	_spawn_pitch_vfx(goal_wave_path, 6, 16.0, ball.global_position, 0.94, goal_wave_tint, 9)
	_spawn_pitch_vfx(VFX_GOAL_SPARKLE, 8, 14.0, ball.global_position, 0.82, Color(1.0, 0.94, 0.42, 0.96), 10)
	_spawn_pitch_vfx(VFX_SPARKLE_STEEL, 8, 15.0, ball.global_position + Vector2(-8.0, -24.0), 0.64, Color(0.72, 0.96, 1.0, 0.92), 10)
	_spawn_pitch_vfx(VFX_SPARKLE_STEEL, 8, 15.0, ball.global_position + Vector2(-8.0, 24.0), 0.64, Color(1.0, 0.96, 0.74, 0.92), 10)
	if _is_rainy_match:
		_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 16.0, ball.global_position, 0.76, Color(0.86, 0.97, 1.0, 0.90), 9)

	var bc_headline: String = "GOOOOOOOL!!"
	var bc_subline: String = ""
	if scoring_team == 0:
		SoundFX.play_goal()
		SoundFX.play_crowd_roar()
		home_goals += 1
		if by_user:
			evaluator.record_goal(true)
			_add_action_streak(2)
			_advance_coach_order(&"goal")
			var stadium_note: String = " STADYUM YIKILIYOR!" if GameState.current_club_tier == "city" else ""
			if _nephew_scenario_active:
				GameState.add_flag("by_outcome_shot_goal")
				_log_commentary("GOOOOL! %s pas vermedi — Baskanin gozleri onunde tavana asti!" % GameState.player_name, Color(0.3, 1.0, 0.45, 1.0))
				_push_feed("GOOOOL! #99'a pas vermeyip kendi sutunla aglari yirttin! Tribunler ayakta! (%d - %d)" % [home_goals, away_goals], "#4dff79")
			elif _loan_shark_penalty_active:
				GameState.add_flag("ls_outcome_defied_and_scored")
				_log_commentary("GOOOOL! %s karanlik anlasmaya boyun egmedi — penaltiyi tavana asti!" % GameState.player_name, Color(0.3, 1.0, 0.45, 1.0))
				_push_feed("GOOOOL! Anlasmayi cigneyip penaltiyi kaleye gomdun! Tribundeki siyah takim elbiseli adam ofkeyle ayaga kalkti! (%d - %d)" % [home_goals, away_goals], "#4dff79")
			else:
				if was_post_in_goal:
					_log_commentary("GOOOOL! %s topu direkten iceri gonderdi!%s" % [GameState.player_name, stadium_note], Color(0.3, 1.0, 0.45, 1.0))
					_push_feed("GOOOOL! Top direge carpip aglarla bulustu! (%d - %d)" % [home_goals, away_goals], "#4dff79")
				else:
					_log_commentary("GOOOOL! %s aglari yirtti!%s" % [GameState.player_name, stadium_note], Color(0.3, 1.0, 0.45, 1.0))
					_push_feed("GOOOOL! Harika bir vurusla aglari sarstin! (%d - %d)" % [home_goals, away_goals], "#4dff79")
			bc_headline = "KIRILMA ANI GOLU!!" if _is_clutch_scenario else "GOOOOOOOL!!"
			bc_subline = "%s  -  %d'   |   [OKLAR] Kos  [A] Kay  [X] Siuu  [D] Selam" % [GameState.player_name.to_upper(), match_minute]
		elif assisted_by_user or (_nephew_scenario_active and (_nephew_passed_to or (is_instance_valid(_nephew_actor) and scorer_node == _nephew_actor))):
			evaluator.record_assist()
			_add_action_streak(2)
			_advance_coach_order(&"assist")
			if _nephew_scenario_active:
				GameState.add_flag("by_outcome_passed_nephew")
				_log_commentary("GOOOOL! #99 %s kaval kemigiyle aglari buldu — inanilmaz tesaduf!" % _nephew_display_name, Color(1.0, 0.90, 0.28, 1.0))
				_push_feed("GOOOOL! #99 %s kaval kemiginden seken topla gol atti! Baskan tribunde ayakta! (%d - %d)" % [_nephew_display_name, home_goals, away_goals], "#ffe65c")
				bc_headline = "GOOOOOOOL!! (KAVAL KEMIGI!)"
				bc_subline = "#99 %s  -  %d'  (ASIST: %s)" % [_nephew_display_name.to_upper(), match_minute, GameState.player_name.to_upper()]
			else:
				_log_commentary("GOOOOL! Harika asistinle takim arkadasin bitirdi!", Color(0.3, 1.0, 0.65, 1.0))
				_push_feed("GOOOOL! Altin degerinde asistinle gol geldi! (%d - %d)" % [home_goals, away_goals], "#4dffb8")
				bc_headline = "GOOOOOOOL!! (ASIST!)"
				bc_subline = "ASIST: %s  -  %d'" % [GameState.player_name.to_upper(), match_minute]
		else:
			evaluator.record_goal(false)
			_log_commentary("GOOOOL! Mavi takim gol buldu!", Color(0.35, 0.95, 0.55, 1.0))
			bc_subline = "%s  -  %d'" % [_home_club_name.to_upper(), match_minute]
		if _is_clutch_scenario and (by_user or assisted_by_user):
			GameState.add_career_xp(35)
		# Gol Sevinci Koreografisini Başlat: Golcü köşe bayrağına koşup kayar, takım arkadaşları sarılır!
		player.start_goal_celebration(by_user, scorer_node)
		for mate in active_mates:
			if is_instance_valid(mate):
				mate.start_goal_celebration(scorer_node, true)
		for opp in active_opponents:
			if is_instance_valid(opp):
				opp.start_goal_celebration(scorer_node, false)
	else:
		SoundFX.play_crowd_gasp()
		away_goals += 1
		bc_headline = "RAKIP GOLU"
		bc_subline = "%s  -  %d'" % [_away_club_name.to_upper(), match_minute]
		for mate in active_mates:
			if is_instance_valid(mate):
				mate.start_goal_celebration(scorer_node, false)
		for opp in active_opponents:
			if is_instance_valid(opp):
				opp.start_goal_celebration(scorer_node, true)

	score_changed.emit(home_goals, away_goals)
	_sync_fm_header()
	var bc_score: String = "%s  %d - %d  %s   |   [SPACE] Gec" % [_home_club_name.to_upper(), home_goals, away_goals, _away_club_name.to_upper()]
	hud.on_goal_broadcast_updated(true, bc_headline, bc_subline, bc_score, scoring_team == 0)

	# Stadyum / Kulüp seviyesine göre Premier League gol kamerası sarsıntısı + 0.38sn sonra golcüye yakın plan!
	camera.trigger_goal_camera_shake(GameState.current_club_tier, GameState.fan_reputation, _is_clutch_scenario, scoring_team == 0)
	_goal_celebrate_target = scorer_node
	_goal_cam_switch_timer = 0.38 if scoring_team == 0 else -1.0
	_goal_celebrate_elapsed = 0.0
	_trigger_hit_stop(0.10, 0.05)
	_enter_state(MatchState.RESOLVE, 2.95 if scoring_team == 0 else 1.75)

func _on_player_celebration_emote(kind: StringName, world_pos: Vector2) -> void:
	match kind:
		&"slide":
			_spawn_pitch_vfx(VFX_KICK_DUST, 6, 16.0, world_pos, 0.56, Color(0.84, 0.96, 0.72, 0.90), 8)
			if _is_rainy_match:
				_spawn_pitch_vfx(VFX_RAIN_SPLASH, 8, 17.0, world_pos, 0.70, Color(0.84, 0.96, 1.0, 0.92), 9)
				_spawn_pitch_vfx(VFX_TURF_SPLASH, 8, 16.0, world_pos, 0.58, Color(0.72, 1.0, 0.82, 0.85), 8)
			camera.punch_zoom(0.06)
			_log_commentary("Kose bayragina efsane DIZ USTU KAYMA!", Color(0.38, 1.0, 0.58, 1.0))
		&"siuu":
			SoundFX.play_crowd_roar()
			_spawn_pitch_vfx(VFX_SHOT_FIRE, 6, 17.0, world_pos, 0.82, Color(1.0, 0.92, 0.70, 0.96), 9)
			_spawn_pitch_vfx(VFX_SPARKLE_STEEL, 8, 16.0, world_pos, 0.66, Color(1.0, 0.95, 0.72, 0.92), 10)
			camera.add_trauma(0.32)
			camera.punch_zoom(0.10)
			_log_commentary("SIUUU!! Stadyum ayakta inliyor!", Color(1.0, 0.90, 0.25, 1.0))
		&"heart":
			SoundFX.play_crowd_roar()
			_spawn_pitch_vfx(VFX_GOAL_SPARKLE, 8, 15.0, world_pos, 0.70, Color(1.0, 0.45, 0.65, 0.96), 9)
			camera.punch_zoom(0.06)
			_log_commentary("Tribunlere kalp ve selam gonderdi!", Color(1.0, 0.58, 0.76, 1.0))

func _roll_scenario_wind(is_set_piece_wind: bool) -> void:
	# Duran toplarda belirgin NSS rüzgarı, akan oyunda daha hafif rüzgar!
	var strength: float = randf_range(12.0, 38.0) if is_set_piece_wind else (randf_range(6.0, 20.0) if randf() < 0.60 else 0.0)
	var ang: float = randf_range(0.0, TAU)
	ball.wind_vector = Vector2(cos(ang), sin(ang)) * strength
	hud.on_wind_updated(true, ball.wind_vector)

func _add_action_streak(delta_amt: int) -> void:
	var was_fire: bool = (_action_streak >= 3)
	_action_streak = mini(_action_streak + delta_amt, 9)
	var now_fire: bool = (_action_streak >= 3)
	player.set_on_fire(now_fire)
	hud.on_streak_updated(_action_streak, now_fire)
	if now_fire and not was_fire:
		SoundFX.play_confirm()
		hud.show_banner("ALEV ALDI! (+TATLI NOKTA & ISABET)", Color(1.0, 0.56, 0.16, 1.0), 1.10)
		_push_feed("ALEV ALDIN! (x3 Seri) — Vurus tatli noktasi buyudu!", "#ff9638")

func _reset_action_streak() -> void:
	if _action_streak > 0:
		_action_streak = 0
		player.set_on_fire(false)
		hud.on_streak_updated(0, false)

func _issue_mid_match_coach_order() -> void:
	_coach_order_issued = true
	_coach_order_done = false
	_coach_order_progress = 0
	if home_goals < away_goals:
		_coach_order_id = &"goal_or_assist"
		_coach_order_target = 1
		_push_feed("HOCA GOREVI (%d'): 'Gerideyiz! Bir gol veya asist uret, maci cevir!'" % match_minute, "#ffe65c")
	elif home_goals == away_goals:
		_coach_order_id = &"passes_2"
		_coach_order_target = 2
		_push_feed("HOCA GOREVI (%d'): 'Orta sahayi eline al — 2 isabetli pasla oyunu ac!'" % match_minute, "#ffe65c")
	else:
		_coach_order_id = &"steal_or_goal"
		_coach_order_target = 1
		_push_feed("HOCA GOREVI (%d'): 'Skoru koru! Bir top kap veya fisi cekecek gol/asist yap!'" % match_minute, "#ffe65c")
	_sync_coach_order_hud()

func _advance_coach_order(event_kind: StringName) -> void:
	if not _coach_order_issued or _coach_order_done:
		return
	var matched: bool = false
	if _coach_order_id == &"goal_or_assist" and (event_kind == &"goal" or event_kind == &"assist"):
		matched = true
	elif _coach_order_id == &"passes_2" and event_kind == &"pass":
		matched = true
	elif _coach_order_id == &"steal_or_goal" and (event_kind == &"steal" or event_kind == &"goal" or event_kind == &"assist"):
		matched = true
	if not matched:
		return
	_coach_order_progress += 1
	if _coach_order_progress >= _coach_order_target:
		_coach_order_done = true
		evaluator.record_coach_order_completed()
		GameState.add_career_xp(25)
		SoundFX.play_confirm()
		hud.show_banner("HOCA GOREVI TAMAM! (+25 XP)", Color(0.35, 1.0, 0.58, 1.0), 1.25)
		_push_feed("Hoca gorevini tamamladin! (+%12 Guven, +25 XP)", "#4dff88")
	_sync_coach_order_hud()

func _sync_coach_order_hud() -> void:
	if not _coach_order_issued:
		hud.on_coach_order_updated("", false)
		return
	var label: String = ""
	if _coach_order_id == &"goal_or_assist":
		label = "HOCA: Gol/Asist (%d/%d)" % [_coach_order_progress, _coach_order_target]
	elif _coach_order_id == &"passes_2":
		label = "HOCA: Isabetli Pas (%d/%d)" % [_coach_order_progress, _coach_order_target]
	else:
		label = "HOCA: Top Kap/Gol (%d/%d)" % [_coach_order_progress, _coach_order_target]
	if _coach_order_done:
		label = "HOCA GOREVI TAMAM!"
	hud.on_coach_order_updated(label, _coach_order_done)

func _on_style_praise(banner_title: String, detail_msg: String) -> void:
	if current_state == MatchState.PLAYER_TURN or current_state == MatchState.RESOLVE:
		hud.show_banner(banner_title, Color(0.42, 0.96, 1.0, 1.0), 0.95)
	_push_feed(detail_msg, "#66e8ff")

func _on_halftime_choice_selected(choice_idx: int) -> void:
	if not _halftime_paused:
		return
	_halftime_paused = false
	match choice_idx:
		0:
			if _bench_waiting_sub_in:
				_push_feed("Devre arasi: Kenarda isiniyorsun — %d. dakikada sahaya gireceksin!" % BENCH_SUB_IN_MINUTE, "#ffe65c")
			else:
				if not _player_subbed_off:
					var next_stam: float = minf(player.current_stamina + 22.0, 100.0)
					player.set_match_stamina(next_stam, 100.0)
					if next_stam > 20.0:
						_low_stamina_warned = false
				_push_feed("Devre arasi: Nefes topladin ve su ictin! (+%22 Enerji)", "#66f0aa")
		1:
			if not _player_subbed_off:
				var next_stam_1: float = minf(player.current_stamina + 6.0, 100.0)
				player.set_match_stamina(next_stam_1, 100.0)
				_set_effort_mode(EffortMode.HIGH, false)
			_attack_momentum = 1
			_sim_cooldown_minutes = 1
			_push_feed("Devre arasi: 2. yariya yuksek baskiyla cikiyorsun! (+%6 Enerji, +Momentum)", "#ff9e59")
		2:
			if not _player_subbed_off and not _bench_waiting_sub_in:
				var next_stam_2: float = minf(player.current_stamina + 6.0, 100.0)
				player.set_match_stamina(next_stam_2, 100.0)
			user_stats.team_trust = mini(user_stats.team_trust + 8, 100)
			_add_action_streak(1)
			_push_feed("Devre arasi: Soyunma odasini atesledin! (+%6 Enerji, +8 Itibar, +1 Seri)", "#66d9ff")
		3:
			if not _player_subbed_off and not _bench_waiting_sub_in:
				var next_stam_3: float = minf(player.current_stamina + 12.0, 100.0)
				player.set_match_stamina(next_stam_3, 100.0)
			user_stats.team_trust = mini(user_stats.team_trust + 12, 100)
			evaluator.manager_trust = clampf(evaluator.manager_trust + 3.0, 0.0, 100.0)
			GameState.modify_stress(-6.0)
			_attack_momentum = 1
			_add_action_streak(1)
			_push_feed("KAPTAN KONUSMASI! Soyunma odasi ayaga kalkti! (+12 Enerji, +12 Takim Guveni, +Momentum, Stres -6)", "#ffe65c")
	SoundFX.play_whistle()
	match_minute = 46
	_sync_fm_header()
	_push_feed("Ikinci yari [%s] taktigiyle basladi!" % GameState.get_tactic_display_name().to_upper(), "#9be0ff")

func _on_halftime_tactic_selected(tactic_id: StringName) -> void:
	GameState.active_match_tactic = tactic_id
	_push_feed("Hoca 2. yari taktigini guncelledi: %s" % GameState.get_tactic_display_name(tactic_id), "#66e8ff")

func _on_player_stamina_changed(cur: float, max_val: float) -> void:
	hud.on_stamina_changed(cur, max_val)
	fm_overlay.update_stamina(cur, max_val)
	if cur <= 18.0 and cur > 0.0 and not _low_stamina_warned and not _player_subbed_off:
		_low_stamina_warned = true
		_push_feed("Hoca kenardan bagiriyor: 'Nefesin tukendi! [V] ile EKO moda al yoksa seni oyundan alacagim!'", "#ff9e59")
		if current_state == MatchState.PLAYER_TURN:
			_log_commentary("Enerjin kritik seviyede! [V] ile EKO moda gecebilirsin!", Color(1.0, 0.56, 0.30, 1.0))

func _trigger_absurd_day_catastrophe() -> void:
	if not _absurd_day_scenario_active:
		return
	_absurd_day_scenario_active = false
	GameState.add_flag("absurd_day_82_triggered")
	SoundFX.play_whistle()
	camera.add_trauma(0.68)
	_spawn_pitch_vfx(VFX_FEINT_DUST, 6, 16.0, ball.global_position, 0.85, Color(0.58, 0.44, 0.30, 0.92), 4)
	ball.holder = null
	ball.velocity = Vector2(-135.0, 92.0)
	away_goals = maxi(away_goals + 1, home_goals + 1)
	away_shots += 1
	score_changed.emit(home_goals, away_goals)
	hud.show_banner("82' BOZUK CIM + HAKSIZ DUDUK! RAKIP KONTRADAN ATTI!", Color(1.0, 0.36, 0.28, 1.0), 1.55)
	_log_commentary("INANILMAZ TALIHSIZLIK! Tam vururken cimin kalkmasiyla dengen bozuldu, hakem ustune aleyhine faul caldi ve hizli baslayan topta golu yedik!", Color(1.0, 0.42, 0.34, 1.0))
	_push_feed("SACMA GUN: Bozuk cim topu sektirdi + hakem haksiz faul caldi -> Rakip hizli kullanip golu atti! (%d - %d)" % [home_goals, away_goals], "#ff6b6b")

func _on_player_stamina_depleted() -> void:
	if _is_halisaha_mode or (_nephew_pitch_test_mode and not _nephew_event_done) or (_loan_shark_fix_mode and not _loan_shark_event_done) or (_absurd_day_mode and not _absurd_day_event_done):
		player.set_match_stamina(14.0, 100.0)
		return
	if _player_subbed_off or current_state == MatchState.FULL_TIME:
		return
	_player_subbed_off = true
	_subbed_off_minute = match_minute
	_opening_pass_in_flight = false
	SoundFX.play_whistle()
	fm_overlay.set_subbed_off_mode(true, match_minute)
	_push_feed("OYUNCU DEGISIKLIGI (%d')! Enerjin tukendi, hoca seni oyundan aldi! Kalan dakikalari kulubeden izliyorsun..." % match_minute, "#ff5c5c")
	hud.show_banner("OYUNDAN CIKARILDIN! (%d' - YORGUNLUK)" % match_minute, Color(1.0, 0.34, 0.30, 1.0), 1.55)
	_log_commentary("Nefesin tamamen tukendi! Teknik direktor degisiklik isareti yapti!", Color(1.0, 0.38, 0.32, 1.0))
	if current_state == MatchState.PLAYER_TURN:
		_entry_read_timer = 0.0
		_build_up_success_timer = -1.0
		_defensive_press_active = false
		_enter_state(MatchState.RESOLVE, 1.35)
	else:
		_sync_fm_header()

func _on_ratings_updated(match_rating: float, manager_trust: float, style_name: String) -> void:
	hud.on_ratings_updated(match_rating, manager_trust, style_name)
	fm_overlay.update_ratings(match_rating, manager_trust, style_name)

func _on_coach_feedback(message: String, is_positive: bool) -> void:
	var col: Color = Color(0.45, 1.0, 0.65, 1.0) if is_positive else Color(1.0, 0.42, 0.35, 1.0)
	_log_commentary(message, col)
	_push_feed(message, "#66ff99" if is_positive else "#ff7666")

func _on_debug_stat_changed(stat_key: StringName, new_value: int) -> void:
	match stat_key:
		&"positioning":
			user_stats.positioning = new_value
		&"team_trust":
			user_stats.team_trust = new_value
		&"opp_marking":
			_opp_marking_level = new_value
			for opp in active_opponents:
				if is_instance_valid(opp):
					opp.stats.marking = new_value
					opp.stats.tackling = new_value
		&"start_stamina":
			_start_stamina_level = new_value
			player.set_match_stamina(float(new_value), 100.0)

func _on_debug_style_cycle() -> void:
	var next_idx: int = (int(evaluator.current_style) + 1) % 3
	evaluator.set_manager_style(next_idx as MatchEvaluator.ManagerStyle)

func _on_debug_position_cycle() -> void:
	var next_p: int = (int(user_stats.position) + 1) % 3
	user_stats.position = next_p as FootballerStats.Position
	hud.sync_debug_values(user_stats.positioning, user_stats.team_trust, _opp_marking_level, _start_stamina_level, evaluator.get_style_name(), user_stats.get_position_code())
	_push_feed("Mevki degisti: %s (Senaryolar buna gore secilecek!)" % user_stats.get_position_code(), "#ffe65c")

func _on_debug_appearance_randomize() -> void:
	player.randomize_appearance()
	_log_commentary("Yeni 5 katmanli karakter gorunumu uygulandi!", Color(0.55, 0.95, 1.0, 1.0))

func _on_open_social_panel() -> void:
	_social_paused = true
	social_panel.open_panel()

func _on_close_social_panel() -> void:
	_social_paused = false
	_sync_universe_to_match()

func _sync_universe_to_match() -> void:
	if user_stats == null:
		return
	var avg_trust: int = UniverseDB.get_average_team_pitch_trust()
	user_stats.team_trust = avg_trust
	hud.sync_debug_values(user_stats.positioning, user_stats.team_trust, _opp_marking_level, roundi(player.current_stamina), evaluator.get_style_name(), user_stats.get_position_code())

func _trigger_hit_stop(duration: float, slow_scale: float) -> void:
	_hit_stop_id += 1
	var my_id: int = _hit_stop_id
	_in_hit_stop = true
	Engine.time_scale = slow_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if not is_inside_tree():
		return
	if my_id == _hit_stop_id:
		_in_hit_stop = false
		Engine.time_scale = _target_time_scale

func _get_ball_holder_team() -> int:
	if not is_instance_valid(ball.holder):
		return -1
	if ball.holder == player:
		return 0
	if ball.holder is AIFootballer:
		return (ball.holder as AIFootballer).team_id
	return -1

func _log_commentary(text: String, color: Color) -> void:
	commentary_logged.emit("%02d'" % match_minute, text, color)

func _push_feed(text: String, hex_color: String) -> void:
	fm_overlay.append_feed("%02d'" % match_minute, text, hex_color)
