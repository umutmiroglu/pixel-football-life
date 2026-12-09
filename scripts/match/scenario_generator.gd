class_name ScenarioGenerator
extends RefCounted

enum ScenarioCategory {
	BUILD_UP,        # Orta saha oyun kurma, baskidan cikis, ters kanat, ver-kac (NSS kalbi!)
	DEFENSIVE_PRESS, # Pas arasi, onde baski & top kapip kontraya cikma!
	FINAL_THIRD,     # Kontra, yay onu, kanat 1v1, ceza sahasi, kaleciyle karsi karsiya
	SET_PIECE        # Serbest vurus, korner, penalti (statik duran top nisan!)
}

enum ScenarioType {
	# 1. BUILD_UP (Orta Saha & Pas Kurulumu)
	MIDFIELD_TRIANGLE,
	MIDFIELD_TEMPO_SWITCH,
	DEEP_PLAYMAKER_LAUNCH,
	CENTRAL_ONE_TWO_BREAK,
	PRESS_ESCAPE,
	FLANK_SWITCH,
	ONE_TWO_WALL,
	# 2. DEFENSIVE_PRESS (Savunma, Pres & Pas Arası)
	MIDFIELD_INTERCEPT,
	HIGH_PRESS_TRAP,
	DEFENSIVE_COUNTER_STOP,
	# 3. FINAL_THIRD (Hücum, Orta & Bitiricilik)
	COUNTER_THROUGH,
	PLAYMAKER_POCKET,
	WING_ONE_VS_ONE,
	BOX_FINISH,
	ONE_ON_ONE_GK,
	LATE_BOX_ARRIVAL,
	BYLINE_CUTBACK,
	BACK_TO_GOAL_HOLDUP,
	FAR_POST_CROSS_VOLLEY,
	# 4. SET_PIECE (Duran Toplar)
	FREE_KICK_EDGE,
	CORNER_KICK,
	PENALTY_KICK
}

class ActorSpawn:
	var team_id: int
	var number: int
	var label: String
	var role: TacticsHelper.Role
	var pos: Vector2
	var run_target: Vector2

	func _init(
		p_team: int,
		p_num: int,
		p_label: String,
		p_role: TacticsHelper.Role,
		p_pos: Vector2,
		p_run_target: Vector2
	) -> void:
		team_id = p_team
		number = p_num
		label = p_label
		role = p_role
		pos = p_pos
		run_target = p_run_target

class ScenarioData:
	var type: ScenarioType = ScenarioType.MIDFIELD_TRIANGLE
	var category: ScenarioCategory = ScenarioCategory.FINAL_THIRD
	var title: String = ""
	var intro_commentary: String = ""
	var objective_hint: String = ""
	var player_pos: Vector2 = Vector2.ZERO
	var ball_start_pos: Vector2 = Vector2.ZERO
	var start_facing: Vector2 = Vector2.RIGHT
	var passer_index: int = -1
	var opponent_carrier_index: int = -1
	var opponent_pass_target_index: int = -1
	var is_set_piece: bool = false
	var default_lob_mode: bool = false
	var opening_pass_loft_z: float = 0.0
	var actors: Array[ActorSpawn] = []
	var turn_time_limit: float = 12.0

static func get_player_shirt_number(player_stats: FootballerStats) -> int:
	if player_stats == null:
		return 10
	match player_stats.position:
		FootballerStats.Position.ST:
			return 9
		FootballerStats.Position.WING:
			return 11
		_:
			return 10

static func ensure_unique_shirt_numbers(data: ScenarioData, player_shirt_num: int) -> void:
	if data == null:
		return
	var used_home: Dictionary = {}
	var used_away: Dictionary = {}
	if player_shirt_num > 0:
		used_home[player_shirt_num] = true

	# Hikaye ozel numaralarini (#99 Yegen) oncelikle rezerve et
	for actor in data.actors:
		if actor != null and actor.team_id == 0 and actor.number == 99:
			used_home[99] = true

	var pools: Dictionary = {
		TacticsHelper.Role.GK: [1, 12, 23, 30],
		TacticsHelper.Role.DEF: [2, 3, 4, 5, 12, 13, 15, 22, 24, 26],
		TacticsHelper.Role.MID: [8, 6, 14, 16, 18, 20, 21, 22, 10, 25],
		TacticsHelper.Role.FWD: [7, 17, 19, 20, 21, 14, 18, 23, 9, 11]
	}

	var home_remaps: Dictionary = {}
	for actor in data.actors:
		if actor == null:
			continue
		var used: Dictionary = used_home if actor.team_id == 0 else used_away
		if actor.team_id == 0 and actor.number == 99:
			continue
		if used.has(actor.number):
			var old_num: int = actor.number
			var picked: int = -1
			var role_pool: Array = pools.get(actor.role, [7, 8, 14, 17, 18, 19, 20, 21, 22, 23]) as Array
			for cand_v in role_pool:
				var cand: int = int(cand_v)
				if not used.has(cand):
					picked = cand
					break
			if picked == -1:
				for n in range(2, 99):
					if not used.has(n):
						picked = n
						break
			actor.number = picked
			if actor.team_id == 0 and not home_remaps.has(old_num):
				home_remaps[old_num] = picked
		used[actor.number] = true

	for old_n_v in home_remaps.keys():
		var old_n: int = int(old_n_v)
		var new_n: int = int(home_remaps[old_n_v])
		var old_word: String = "%d numara" % old_n
		var new_word: String = "%d numara" % new_n
		data.objective_hint = data.objective_hint.replace(old_word, new_word)
		data.intro_commentary = data.intro_commentary.replace(old_word, new_word)
		data.intro_commentary = data.intro_commentary.replace("%d'a " % old_n, "%d'a " % new_n)
		data.intro_commentary = data.intro_commentary.replace("%d'e " % old_n, "%d'e " % new_n)

static func generate_scenario(
	player_stats: FootballerStats,
	opp_marking: int,
	preferred_type: int = -1,
	last_type: int = -1,
	force_category: int = -1
) -> ScenarioData:
	var s_type: ScenarioType
	if preferred_type >= 0 and preferred_type <= int(ScenarioType.PENALTY_KICK):
		s_type = preferred_type as ScenarioType
	else:
		s_type = _pick_weighted_scenario(player_stats, last_type, force_category)

	# Eski darlik yerine daha nefes alabilir taktik mesafeler
	var tightness: float = lerpf(32.0, -4.0, float(opp_marking) / 100.0)
	var flip_y: float = -1.0 if randf() < 0.5 else 1.0
	var result: ScenarioData = null

	match s_type:
		ScenarioType.MIDFIELD_TRIANGLE:
			result = _build_midfield_triangle(tightness, flip_y)
		ScenarioType.MIDFIELD_TEMPO_SWITCH:
			result = _build_midfield_tempo_switch(tightness, flip_y)
		ScenarioType.DEEP_PLAYMAKER_LAUNCH:
			result = _build_deep_playmaker_launch(tightness, flip_y)
		ScenarioType.CENTRAL_ONE_TWO_BREAK:
			result = _build_central_one_two_break(tightness, flip_y)
		ScenarioType.PRESS_ESCAPE:
			result = _build_press_escape(tightness, flip_y)
		ScenarioType.FLANK_SWITCH:
			result = _build_flank_switch(tightness, flip_y)
		ScenarioType.ONE_TWO_WALL:
			result = _build_one_two_wall(tightness, flip_y)
		ScenarioType.MIDFIELD_INTERCEPT:
			result = _build_midfield_intercept(tightness, flip_y)
		ScenarioType.HIGH_PRESS_TRAP:
			result = _build_high_press_trap(tightness, flip_y)
		ScenarioType.DEFENSIVE_COUNTER_STOP:
			result = _build_defensive_counter_stop(tightness, flip_y)
		ScenarioType.COUNTER_THROUGH:
			result = _build_counter_through(tightness, flip_y)
		ScenarioType.PLAYMAKER_POCKET:
			result = _build_playmaker_pocket(tightness, flip_y)
		ScenarioType.WING_ONE_VS_ONE:
			result = _build_wing_1v1(tightness, flip_y)
		ScenarioType.BOX_FINISH:
			result = _build_box_finish(tightness, flip_y)
		ScenarioType.ONE_ON_ONE_GK:
			result = _build_one_on_one_gk(tightness, flip_y)
		ScenarioType.LATE_BOX_ARRIVAL:
			result = _build_late_box_arrival(tightness, flip_y)
		ScenarioType.BYLINE_CUTBACK:
			result = _build_byline_cutback(tightness, flip_y)
		ScenarioType.BACK_TO_GOAL_HOLDUP:
			result = _build_back_to_goal_holdup(tightness, flip_y)
		ScenarioType.FAR_POST_CROSS_VOLLEY:
			result = _build_far_post_cross_volley(tightness, flip_y)
		ScenarioType.FREE_KICK_EDGE:
			result = _build_free_kick_edge(flip_y)
		ScenarioType.CORNER_KICK:
			result = _build_corner_kick(flip_y)
		ScenarioType.PENALTY_KICK:
			result = _build_penalty_kick()
		_:
			result = _build_midfield_triangle(tightness, flip_y)

	ensure_unique_shirt_numbers(result, get_player_shirt_number(player_stats))
	return result

static func _pick_weighted_scenario(
	player_stats: FootballerStats,
	last_type: int,
	force_category: int
) -> ScenarioType:
	var chosen_cat: ScenarioCategory
	if force_category >= 0 and force_category <= int(ScenarioCategory.SET_PIECE):
		chosen_cat = force_category as ScenarioCategory
	else:
		# PES + Orta Saha Dengeli Maç Ritmi: %38 Kurulum/Orta Saha, %16 Savunma/Pres, %35 Hücum, %11 Duran Top
		var r: float = randf()
		if r < 0.38:
			chosen_cat = ScenarioCategory.BUILD_UP
		elif r < 0.54:
			chosen_cat = ScenarioCategory.DEFENSIVE_PRESS
		elif r < 0.89:
			chosen_cat = ScenarioCategory.FINAL_THIRD
		else:
			chosen_cat = ScenarioCategory.SET_PIECE

	var pool: Array[ScenarioType] = []
	var high_pos: bool = player_stats.positioning >= 70

	match chosen_cat:
		ScenarioCategory.BUILD_UP:
			match player_stats.position:
				FootballerStats.Position.ST:
					pool = [
						ScenarioType.ONE_TWO_WALL, ScenarioType.ONE_TWO_WALL,
						ScenarioType.CENTRAL_ONE_TWO_BREAK, ScenarioType.CENTRAL_ONE_TWO_BREAK,
						ScenarioType.MIDFIELD_TRIANGLE,
						ScenarioType.MIDFIELD_TEMPO_SWITCH,
						ScenarioType.PRESS_ESCAPE
					]
				FootballerStats.Position.WING:
					pool = [
						ScenarioType.FLANK_SWITCH, ScenarioType.FLANK_SWITCH,
						ScenarioType.MIDFIELD_TEMPO_SWITCH,
						ScenarioType.ONE_TWO_WALL,
						ScenarioType.DEEP_PLAYMAKER_LAUNCH,
						ScenarioType.PRESS_ESCAPE
					]
				_: # CAM
					pool = [
						ScenarioType.MIDFIELD_TRIANGLE, ScenarioType.MIDFIELD_TEMPO_SWITCH,
						ScenarioType.DEEP_PLAYMAKER_LAUNCH, ScenarioType.CENTRAL_ONE_TWO_BREAK,
						ScenarioType.PRESS_ESCAPE,
						ScenarioType.FLANK_SWITCH,
						ScenarioType.ONE_TWO_WALL
					]

		ScenarioCategory.DEFENSIVE_PRESS:
			match player_stats.position:
				FootballerStats.Position.ST:
					pool = [ScenarioType.HIGH_PRESS_TRAP, ScenarioType.HIGH_PRESS_TRAP, ScenarioType.DEFENSIVE_COUNTER_STOP, ScenarioType.MIDFIELD_INTERCEPT]
				_:
					pool = [ScenarioType.DEFENSIVE_COUNTER_STOP, ScenarioType.DEFENSIVE_COUNTER_STOP, ScenarioType.MIDFIELD_INTERCEPT, ScenarioType.HIGH_PRESS_TRAP]

		ScenarioCategory.SET_PIECE:
			pool = [
				ScenarioType.FREE_KICK_EDGE, ScenarioType.FREE_KICK_EDGE,
				ScenarioType.CORNER_KICK, ScenarioType.CORNER_KICK,
				ScenarioType.PENALTY_KICK
			]

		_: # FINAL_THIRD
			match player_stats.position:
				FootballerStats.Position.ST:
					pool = [
						ScenarioType.BOX_FINISH, ScenarioType.BOX_FINISH,
						ScenarioType.FAR_POST_CROSS_VOLLEY, ScenarioType.FAR_POST_CROSS_VOLLEY,
						ScenarioType.ONE_ON_ONE_GK, ScenarioType.ONE_ON_ONE_GK,
						ScenarioType.BACK_TO_GOAL_HOLDUP,
						ScenarioType.COUNTER_THROUGH
					]
					if high_pos:
						pool.append(ScenarioType.FAR_POST_CROSS_VOLLEY)
				FootballerStats.Position.WING:
					pool = [
						ScenarioType.WING_ONE_VS_ONE, ScenarioType.WING_ONE_VS_ONE,
						ScenarioType.BYLINE_CUTBACK, ScenarioType.BYLINE_CUTBACK,
						ScenarioType.FAR_POST_CROSS_VOLLEY,
						ScenarioType.COUNTER_THROUGH,
						ScenarioType.ONE_ON_ONE_GK
					]
					if high_pos:
						pool.append(ScenarioType.BYLINE_CUTBACK)
				_: # CAM
					pool = [
						ScenarioType.PLAYMAKER_POCKET, ScenarioType.PLAYMAKER_POCKET,
						ScenarioType.LATE_BOX_ARRIVAL, ScenarioType.LATE_BOX_ARRIVAL,
						ScenarioType.FAR_POST_CROSS_VOLLEY,
						ScenarioType.COUNTER_THROUGH,
						ScenarioType.BOX_FINISH
					]
					if high_pos:
						pool.append(ScenarioType.LATE_BOX_ARRIVAL)

	# Aynı senaryonun art arda tekrar etmesini önle
	var filtered: Array[ScenarioType] = []
	for t in pool:
		if int(t) != last_type:
			filtered.append(t)
	if filtered.is_empty():
		return pool[randi() % pool.size()]
	return filtered[randi() % filtered.size()]

# ==============================================================================
# 1. BUILD_UP SENARYOLARI (Orta Saha Pas Üçgeni, Baskıdan Çıkış, Kanat Değişimi, Ver-Kaç)
# ==============================================================================
static func _build_midfield_triangle(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.MIDFIELD_TRIANGLE
	d.category = ScenarioCategory.BUILD_UP
	d.title = "ORTA SAHADA OYUN KUR"
	d.objective_hint = "Oklarla yon ver -> [X] Kisa Pas, [W] Ara Pasi veya [D] Uzun Orta!"
	d.intro_commentary = "Orta yuvarlakta top sende! [X] pas ucgeniyle takimi ileri tasi!"
	d.player_pos = Vector2(-18.0, 18.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(-118.0, 38.0 * flip_y)

	# Takım arkadaşları: #6 pasör, #8 yakın orta saha, #7 açık kanat, #9 ileride koşan santrfor
	d.actors.append(ActorSpawn.new(0, 6, "DOS", TacticsHelper.Role.MID, Vector2(-126.0, 42.0 * flip_y), Vector2(-62.0, 48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(54.0, -76.0 * flip_y), Vector2(162.0, -64.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(88.0, 134.0 * flip_y), Vector2(236.0, 114.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(182.0, -14.0 * flip_y), Vector2(328.0, -24.0 * flip_y)))

	# Rakipler: Gerçekçi orta blok & yüksek savunma çizgisi (kale dibine gömülmez!)
	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(74.0 - tightness * 0.25, 22.0 * flip_y), Vector2(64.0, 14.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 8, "MO", TacticsHelper.Role.MID, Vector2(112.0, -48.0 * flip_y), Vector2(118.0, -54.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(198.0, -10.0 * flip_y), Vector2(210.0, -8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(188.0, 128.0 * flip_y), Vector2(204.0, 118.0 * flip_y)))
	return d

static func _build_midfield_tempo_switch(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.MIDFIELD_TEMPO_SWITCH
	d.category = ScenarioCategory.BUILD_UP
	d.title = "ORTA SAHA PAS TRAFIGI!"
	d.objective_hint = "Tiki-taka zamani! [X] ile paslas, [E] kosup [X/Q] geri iste, [W] ile del!"
	d.intro_commentary = "Orta sahada 4 farkli pas acin var! [X] ile ritmi belirle, boslugu bul!"
	d.player_pos = Vector2(-46.0, 6.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 6, "DOS", TacticsHelper.Role.MID, Vector2(-128.0, -58.0 * flip_y), Vector2(-64.0, -52.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(36.0, 74.0 * flip_y), Vector2(142.0, 60.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 2, "BEK", TacticsHelper.Role.DEF, Vector2(-14.0, -148.0 * flip_y), Vector2(154.0, -138.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(118.0, -116.0 * flip_y), Vector2(292.0, -88.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(168.0, 16.0 * flip_y), Vector2(344.0, 6.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(48.0 - tightness * 0.25, 12.0 * flip_y), Vector2(40.0, 8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 8, "MO", TacticsHelper.Role.MID, Vector2(68.0, -68.0 * flip_y), Vector2(78.0, -64.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(194.0, -24.0 * flip_y), Vector2(214.0, -20.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(198.0, 52.0 * flip_y), Vector2(220.0, 44.0 * flip_y)))
	return d

static func _build_deep_playmaker_launch(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.DEEP_PLAYMAKER_LAUNCH
	d.category = ScenarioCategory.BUILD_UP
	d.title = "DERIN OYUN KURUCU!"
	d.objective_hint = "Savunma onde! [D] Uzun Diyagonal, [W] Ara Pasi veya [X] Kisa Pas!"
	d.intro_commentary = "Kendi yari sahandan tum sahayi goruyorsun! [D] uzun pas veya [W] ara pasi!"
	d.player_pos = Vector2(-132.0, 22.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(-232.0, 6.0 * flip_y)

	d.actors.append(ActorSpawn.new(0, 4, "STP", TacticsHelper.Role.DEF, Vector2(-242.0, 4.0 * flip_y), Vector2(-188.0, 14.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(-28.0, -62.0 * flip_y), Vector2(88.0, -48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(44.0, 146.0 * flip_y), Vector2(274.0, 122.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "SLK", TacticsHelper.Role.FWD, Vector2(68.0, -144.0 * flip_y), Vector2(298.0, -112.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(124.0, 10.0 * flip_y), Vector2(332.0, -8.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(448.0, 0.0), Vector2(448.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 10, "OOS", TacticsHelper.Role.MID, Vector2(-42.0 - tightness * 0.20, 32.0 * flip_y), Vector2(-62.0, 26.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(36.0, -16.0 * flip_y), Vector2(42.0, -18.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(148.0, -18.0 * flip_y), Vector2(168.0, -16.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(154.0, 56.0 * flip_y), Vector2(174.0, 48.0 * flip_y)))
	return d

static func _build_central_one_two_break(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.CENTRAL_ONE_TWO_BREAK
	d.category = ScenarioCategory.BUILD_UP
	d.title = "MERKEZDE VER-KAC!"
	d.objective_hint = "[X] Duvar Pasi birak, [E] ile stoperlerin arasina dal, [X/Q] geri iste!"
	d.intro_commentary = "Merkezde ucgen kuruldu! [X] ile ver-kac yapip stoperlerin arasina siz!"
	d.player_pos = Vector2(34.0, 26.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(118.0, -34.0 * flip_y), Vector2(214.0, -36.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(164.0, 56.0 * flip_y), Vector2(332.0, 36.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "SLK", TacticsHelper.Role.FWD, Vector2(138.0, -132.0 * flip_y), Vector2(346.0, -88.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(114.0 - tightness * 0.25, 28.0 * flip_y), Vector2(118.0, 24.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(216.0, -28.0 * flip_y), Vector2(244.0, -24.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(220.0, 52.0 * flip_y), Vector2(248.0, 44.0 * flip_y)))
	return d

static func _build_press_escape(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.PRESS_ESCAPE
	d.category = ScenarioCategory.BUILD_UP
	d.title = "BASKIDAN CIKIS!"
	d.objective_hint = "Rakip pres yapiyor! [X] Kisa Pas veya [C] Calimla cik, [E] Hiz!"
	d.intro_commentary = "Kendi yari sahanda sikistin! Sakin kal, baskiyi [X] tek pasla kir!"
	d.player_pos = Vector2(-92.0, 26.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(-12.0, -82.0 * flip_y), Vector2(96.0, -70.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 2, "BEK", TacticsHelper.Role.DEF, Vector2(-108.0, 144.0 * flip_y), Vector2(18.0, 148.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(74.0, -138.0 * flip_y), Vector2(236.0, -110.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(128.0, 22.0 * flip_y), Vector2(276.0, 12.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 9, "SNT", TacticsHelper.Role.FWD, Vector2(-14.0 - tightness * 0.25, 16.0 * flip_y), Vector2(-36.0, 22.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 10, "OOS", TacticsHelper.Role.MID, Vector2(-28.0, 98.0 * flip_y), Vector2(-32.0, 74.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(64.0, -34.0 * flip_y), Vector2(84.0, -40.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(158.0, 18.0 * flip_y), Vector2(174.0, 12.0 * flip_y)))
	return d

static func _build_flank_switch(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.FLANK_SWITCH
	d.category = ScenarioCategory.BUILD_UP
	d.title = "TERS KANADA OYUN AC!"
	d.objective_hint = "Karsi kanat bombos! [D] Havadan Uzun Pas veya merkeze [X] Pas!"
	d.intro_commentary = "Bu kanat kalabalik — ters kanattaki arkadasin boslukta, [D] ile cevir!"
	d.player_pos = Vector2(22.0, 148.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(8.0, -6.0 * flip_y)
	d.start_facing = Vector2(0.75, -0.66 * flip_y).normalized()
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(118.0, -148.0 * flip_y), Vector2(298.0, -132.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(78.0, 14.0 * flip_y), Vector2(188.0, -8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(212.0, -28.0 * flip_y), Vector2(364.0, -16.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(104.0 - tightness * 0.25, 142.0 * flip_y), Vector2(92.0, 144.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(118.0, 72.0 * flip_y), Vector2(132.0, 54.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(210.0, 24.0 * flip_y), Vector2(228.0, 8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(216.0, -64.0 * flip_y), Vector2(236.0, -76.0 * flip_y)))
	return d

static func _build_one_two_wall(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.ONE_TWO_WALL
	d.category = ScenarioCategory.BUILD_UP
	d.title = "VER-KAC DUVAR PASI!"
	d.objective_hint = "[X] Pas ver, [E] Hizla ileri kos ve [X/Q] ile geri iste!"
	d.intro_commentary = "Savunmayi ver-kac ile delme zamani! [X] pasi birak, bosluga kos!"
	d.player_pos = Vector2(98.0, 32.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(184.0, -24.0 * flip_y), Vector2(276.0, -32.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(166.0, 118.0 * flip_y), Vector2(332.0, 84.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(58.0, -82.0 * flip_y), Vector2(174.0, -66.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(174.0 - tightness * 0.25, 34.0 * flip_y), Vector2(186.0, 30.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(246.0, -14.0 * flip_y), Vector2(268.0, -16.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(254.0, 62.0 * flip_y), Vector2(276.0, 48.0 * flip_y)))
	return d

# ==============================================================================
# 2. DEFENSIVE_PRESS SENARYOLARI (Savunma: [X] Rakibe Git, [A] Müdahale, [E] Hız!)
# ==============================================================================
static func _build_midfield_intercept(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.MIDFIELD_INTERCEPT
	d.category = ScenarioCategory.DEFENSIVE_PRESS
	d.title = "PAS ARASI & PRES!"
	d.objective_hint = "SAVUNMA! [X] Basili: Rakibe Git (+[E] Hiz) | [A] Mudahale!"
	d.intro_commentary = "Rakip orta sahada pas hazirliginda! [X] ile yapis, [A] ile topu sok!"
	d.player_pos = Vector2(-18.0, 8.0 * flip_y)
	d.ball_start_pos = Vector2(54.0, 56.0 * flip_y)
	d.start_facing = Vector2(0.75, 0.66 * flip_y).normalized()
	d.passer_index = -1
	# active_opponents indices: 0=GK, 1=carrier(#6), 2=pass target(#8), 3=STP(#4), 4=STP(#5)
	d.opponent_carrier_index = 1
	d.opponent_pass_target_index = 2

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(138.0, -34.0 * flip_y), Vector2(372.0, -28.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(82.0, 118.0 * flip_y), Vector2(334.0, 82.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(-78.0, -56.0 * flip_y), Vector2(118.0, -48.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(56.0, 58.0 * flip_y), Vector2(20.0, 48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 8, "MO", TacticsHelper.Role.MID, Vector2(36.0 + tightness * 0.15, -88.0 * flip_y), Vector2(-24.0, -78.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(204.0, -18.0 * flip_y), Vector2(228.0, -12.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(216.0, 62.0 * flip_y), Vector2(242.0, 44.0 * flip_y)))
	return d

static func _build_high_press_trap(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.HIGH_PRESS_TRAP
	d.category = ScenarioCategory.DEFENSIVE_PRESS
	d.title = "ONDE BASKI TUZAGI!"
	d.objective_hint = "[X] + [E] ile stopere yapis, [A] ile topu kap ve kaleye in!"
	d.intro_commentary = "Rakip stoper baski altinda! [X] ile ustune git, [A] ile mudahale et!"
	d.player_pos = Vector2(212.0, 6.0 * flip_y)
	d.ball_start_pos = Vector2(284.0, 56.0 * flip_y)
	d.start_facing = Vector2(0.75, 0.66 * flip_y).normalized()
	d.passer_index = -1
	d.opponent_carrier_index = 1
	d.opponent_pass_target_index = 2

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(248.0, -96.0 * flip_y), Vector2(396.0, -48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(186.0, 128.0 * flip_y), Vector2(368.0, 78.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(286.0, 58.0 * flip_y), Vector2(252.0, 44.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(272.0 + tightness * 0.15, -72.0 * flip_y), Vector2(236.0, -58.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(318.0, 146.0 * flip_y), Vector2(342.0, 118.0 * flip_y)))
	return d

static func _build_defensive_counter_stop(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.DEFENSIVE_COUNTER_STOP
	d.category = ScenarioCategory.DEFENSIVE_PRESS
	d.title = "KONTRADA GERI DONUS!"
	d.objective_hint = "[X] + [E] ile rakibe yetis, [A] ile topu kesip [W] kontraya cik!"
	d.intro_commentary = "Rakip 10 numara hizla geliyor! [X] basili tutarak takip et, [A] ile kes!"
	d.player_pos = Vector2(-38.0, -24.0 * flip_y)
	d.ball_start_pos = Vector2(48.0, 28.0 * flip_y)
	d.start_facing = Vector2(0.82, 0.56 * flip_y).normalized()
	d.passer_index = -1
	d.opponent_carrier_index = 1
	d.opponent_pass_target_index = 2

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(158.0, -48.0 * flip_y), Vector2(382.0, -28.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(108.0, 126.0 * flip_y), Vector2(344.0, 86.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(-120.0, 48.0 * flip_y), Vector2(64.0, 34.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 10, "OOS", TacticsHelper.Role.MID, Vector2(52.0, 30.0 * flip_y), Vector2(-130.0, 18.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 9, "SNT", TacticsHelper.Role.FWD, Vector2(-18.0 + tightness * 0.15, 118.0 * flip_y), Vector2(-175.0, 86.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(218.0, -12.0 * flip_y), Vector2(246.0, -8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(224.0, 62.0 * flip_y), Vector2(252.0, 48.0 * flip_y)))
	return d

# ==============================================================================
# 3. FINAL_THIRD SENARYOLARI (Hücum, Çalım, Ara Pası & Bitiricilik)
# ==============================================================================
static func _build_counter_through(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.COUNTER_THROUGH
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "HIZLI KONTRA! (3v2)"
	d.objective_hint = "9 numara kosuyor! [W] Ara Pasi, [X] Pas veya [A] Sut!"
	d.intro_commentary = "9 numara sol bosluga kosuyor! [W] Ara Pasi, [X] Pas veya [A] Sut!"
	d.player_pos = Vector2(95.0, 22.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(154.0, -94.0 * flip_y), Vector2(405.0, -52.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(130.0, 126.0 * flip_y), Vector2(388.0, 86.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(18.0, -25.0 * flip_y), Vector2(228.0, -12.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(454.0, 0.0), Vector2(454.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(248.0 - tightness * 0.25, -18.0 * flip_y), Vector2(296.0, -14.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(268.0 - tightness * 0.25, 68.0 * flip_y), Vector2(312.0, 48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(4.0 + tightness * 0.20, 64.0 * flip_y), Vector2(148.0, 38.0 * flip_y)))
	return d

static func _build_playmaker_pocket(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.PLAYMAKER_POCKET
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "YAY ONUNDE OYUN KUR!"
	d.objective_hint = "Onun acik! [W] Ara Pasi, [D] Kanat Ortasi veya [C+A] Falso Sut!"
	d.intro_commentary = "Onun acik! Kanatlara [X] pas, 9'a [W] ara pasi veya [D] havadan orta!"
	d.player_pos = Vector2(198.0, 14.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(118.0, 46.0 * flip_y)

	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(110.0, 48.0 * flip_y), Vector2(168.0, 42.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(304.0, -58.0 * flip_y), Vector2(414.0, -34.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(246.0, 128.0 * flip_y), Vector2(394.0, 82.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "SLK", TacticsHelper.Role.FWD, Vector2(242.0, -124.0 * flip_y), Vector2(388.0, -82.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(328.0, -24.0 * flip_y), Vector2(354.0, -20.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(334.0, 42.0 * flip_y), Vector2(358.0, 38.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(292.0 - tightness * 0.30, -8.0 * flip_y), Vector2(288.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(318.0, 128.0 * flip_y), Vector2(352.0, 96.0 * flip_y)))
	return d

static func _build_wing_1v1(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.WING_ONE_VS_ONE
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "KANATTA BIRE BIR!"
	d.objective_hint = "[C] ile iceri kir veya [D] Havadan Orta ile ceza sahasini bul!"
	d.intro_commentary = "Karsinda tek bek var! [C] ile iceri kir veya [D] ile havadan orta kes!"
	d.player_pos = Vector2(232.0, 168.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(308.0, 14.0 * flip_y), Vector2(422.0, 12.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(288.0, -96.0 * flip_y), Vector2(412.0, -54.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(185.0, 68.0 * flip_y), Vector2(305.0, 56.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(456.0, 14.0 * flip_y), Vector2(456.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(338.0 - tightness * 0.30, 148.0 * flip_y), Vector2(354.0, 126.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(382.0, 26.0 * flip_y), Vector2(412.0, 20.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(378.0, -48.0 * flip_y), Vector2(412.0, -35.0 * flip_y)))
	return d

static func _build_box_finish(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.BOX_FINISH
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "CEZA SAHASINDA ALTIN FIRSAT!"
	d.objective_hint = "Oklarla kose sec -> [A] Sut, [C+A] Falso veya [X] Arka Direk Pasi!"
	d.intro_commentary = "Top ayagina geliyor! [C+A] falsolu vurus ya da arka direkteki 9'a [X] pas!"
	d.player_pos = Vector2(315.0, 48.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(230.0, 108.0 * flip_y)

	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(224.0, 112.0 * flip_y), Vector2(298.0, 95.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(346.0, -68.0 * flip_y), Vector2(424.0, -40.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 12.0 * flip_y), Vector2(444.0, 10.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(404.0 - tightness * 0.25, 18.0 * flip_y), Vector2(412.0, 16.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(382.0, -50.0 * flip_y), Vector2(408.0, -34.0 * flip_y)))
	return d

static func _build_one_on_one_gk(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.ONE_ON_ONE_GK
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "KALECIYLE KARSI KARSIYA!"
	d.objective_hint = "Kaleci one cikiyor! [Q+A] Asirtma veya [C+A] Koseye Plase!"
	d.intro_commentary = "Savunma arkasina siktin! Kaleci aciliyor — [Q+A] Asirtma veya [C+A] koseye plase!"
	d.player_pos = Vector2(275.0, 18.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(220.0, -108.0 * flip_y), Vector2(395.0, -54.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(145.0, 62.0 * flip_y), Vector2(290.0, 42.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(422.0, 8.0 * flip_y), Vector2(412.0, 8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(208.0 + tightness * 0.25, -24.0 * flip_y), Vector2(354.0, -10.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(216.0 + tightness * 0.25, 56.0 * flip_y), Vector2(358.0, 32.0 * flip_y)))
	return d

static func _build_late_box_arrival(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.LATE_BOX_ARRIVAL
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "IKINCI DALGA SIZMASI!"
	d.objective_hint = "Top yay ustune cikiyor! Gelisine [A] Sut veya [C+A] Plase!"
	d.intro_commentary = "Kanat oyuncun cizgiden yay ustune cikardi! Gelisine falso veya tek pas!"
	# Kanat oyuncusundan yay ustune %100 acik, savunmasiz temiz geri pas kanali!
	d.player_pos = Vector2(268.0, 14.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(334.0, 124.0 * flip_y)
	d.start_facing = Vector2.RIGHT

	d.actors.append(ActorSpawn.new(0, 7, "KNT", TacticsHelper.Role.FWD, Vector2(342.0, 132.0 * flip_y), Vector2(382.0, 108.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(366.0, -48.0 * flip_y), Vector2(422.0, -24.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "SLK", TacticsHelper.Role.FWD, Vector2(304.0, -122.0 * flip_y), Vector2(396.0, -72.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(456.0, 10.0 * flip_y), Vector2(456.0, 0.0)))
	# Rakipler pas kanalinin DISINDA (sol-on ve kale hizasinda) — pasin ayagina ulasmasini engellemez!
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(374.0, 26.0 * flip_y), Vector2(388.0, 16.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(372.0, -42.0 * flip_y), Vector2(392.0, -32.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "DOS", TacticsHelper.Role.MID, Vector2(326.0 - tightness * 0.20, -64.0 * flip_y), Vector2(314.0, -24.0 * flip_y)))
	return d

static func _build_byline_cutback(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.BYLINE_CUTBACK
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "CIZGIYE IN & ORTA KES!"
	d.objective_hint = "Penalti noktasina [X] yerden pas veya [D] havadan orta kes!"
	d.intro_commentary = "Son cizgidesin! Penalti noktasina [X] yerden pas veya [D] havadan orta kes!"
	d.player_pos = Vector2(388.0, 162.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(6.0, -6.0 * flip_y)
	d.passer_index = -1

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(375.0, 20.0 * flip_y), Vector2(425.0, 8.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 10, "OOS", TacticsHelper.Role.MID, Vector2(318.0, -14.0 * flip_y), Vector2(378.0, -6.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(342.0, -112.0 * flip_y), Vector2(418.0, -56.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(458.0, 24.0 * flip_y), Vector2(456.0, 10.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(420.0, 118.0 * flip_y), Vector2(412.0, 128.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(406.0 - tightness * 0.2, 22.0 * flip_y), Vector2(418.0, 12.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(398.0, -44.0 * flip_y), Vector2(414.0, -34.0 * flip_y)))
	return d

static func _build_back_to_goal_holdup(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.BACK_TO_GOAL_HOLDUP
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "SIRTI DONUK PIVOT!"
	d.objective_hint = "Topu sakla, [C] ile don ya da kanattaki kosucuya [W] ara pasi birak!"
	d.intro_commentary = "Stoper sirtinda! Topu sakla, [C] ile don ya da kanattaki kosucuya [W] ara pasi birak!"
	d.player_pos = Vector2(288.0, 10.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(180.0, 16.0 * flip_y)

	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(172.0, 18.0 * flip_y), Vector2(262.0, 16.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(240.0, 118.0 * flip_y), Vector2(408.0, 68.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "SLK", TacticsHelper.Role.FWD, Vector2(240.0, -118.0 * flip_y), Vector2(408.0, -68.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(455.0, 0.0), Vector2(455.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(346.0 - tightness * 0.20, 12.0 * flip_y), Vector2(362.0, 10.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(368.0, -48.0 * flip_y), Vector2(394.0, -32.0 * flip_y)))
	return d

static func _build_far_post_cross_volley(tightness: float, flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.FAR_POST_CROSS_VOLLEY
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "ARKA DIREK ORTASI (VOLE)!"
	d.objective_hint = "Kanattan orta geliyor! Top inerken [A] ile Tek Dokunus Vole / Kafa!"
	d.intro_commentary = "7 numara cizgiden harika kesti! Zamanlamayi tuttur ve [A] ile voleyi yapistir!"
	d.player_pos = Vector2(356.0, -34.0 * flip_y)
	d.passer_index = 0
	d.ball_start_pos = Vector2(318.0, 152.0 * flip_y)
	d.opening_pass_loft_z = 90.0
	d.start_facing = Vector2.RIGHT

	d.actors.append(ActorSpawn.new(0, 7, "SGK", TacticsHelper.Role.FWD, Vector2(314.0, 158.0 * flip_y), Vector2(362.0, 134.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(384.0, 42.0 * flip_y), Vector2(426.0, 26.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(276.0, 10.0 * flip_y), Vector2(334.0, 6.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(458.0, 18.0 * flip_y), Vector2(456.0, 4.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(394.0 - tightness * 0.15, 24.0 * flip_y), Vector2(414.0, 14.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(384.0, -76.0 * flip_y), Vector2(406.0, -58.0 * flip_y)))
	return d

# ==============================================================================
# 4. SET_PIECE SENARYOLARI (Serbest Vuruş, Korner & Penaltı — Statik Nişan!)
# ==============================================================================
static func _build_free_kick_edge(flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.FREE_KICK_EDGE
	d.category = ScenarioCategory.SET_PIECE
	d.title = "TEHLIKELI SERBEST VURUS!"
	d.objective_hint = "FRIKIK! Oklarla Nisan -> [A] Guc Kilitle -> Buyuk NSS Topundan Falso Sec!"
	d.intro_commentary = "Baraj kuruldu! Oklarla nisan al, [A] ile gucu kilitle ve Buyuk NSS Topundan falso ver!"
	d.player_pos = Vector2(292.0, 44.0 * flip_y)
	d.ball_start_pos = d.player_pos + Vector2(10.0, -4.0 * flip_y)
	d.start_facing = Vector2(480.0 - d.player_pos.x, -d.player_pos.y).normalized()
	d.passer_index = -1
	d.is_set_piece = true

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(362.0, -56.0 * flip_y), Vector2(422.0, -28.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(342.0, 110.0 * flip_y), Vector2(414.0, 62.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(460.0, -18.0 * flip_y), Vector2(460.0, -14.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "BRJ", TacticsHelper.Role.DEF, Vector2(356.0, 26.0 * flip_y), Vector2(356.0, 26.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "BRJ", TacticsHelper.Role.DEF, Vector2(358.0, 42.0 * flip_y), Vector2(358.0, 42.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 6, "BRJ", TacticsHelper.Role.MID, Vector2(354.0, 10.0 * flip_y), Vector2(354.0, 10.0 * flip_y)))
	return d

static func _build_corner_kick(flip_y: float) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.CORNER_KICK
	d.category = ScenarioCategory.SET_PIECE
	d.title = "KOSE VURUSU (KORNER)!"
	d.objective_hint = "KORNER! Oklarla Nisan -> [A] Guc Kilitle -> Topun Alt/Yanini Sec!"
	d.intro_commentary = "Kose bayragindasin! On veya arka direkteki arkadasina falsolu orta kes!"
	d.player_pos = Vector2(458.0, 248.0 * flip_y)
	d.ball_start_pos = Vector2(466.0, 242.0 * flip_y)
	d.start_facing = Vector2(-0.55, -0.84 * flip_y).normalized()
	d.passer_index = -1
	d.is_set_piece = true
	d.default_lob_mode = true

	# Ön direk, penaltı noktası ve arka direğe koşacak 3 kafa oyuncusu!
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(368.0, 42.0 * flip_y), Vector2(422.0, 22.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 4, "STP", TacticsHelper.Role.DEF, Vector2(358.0, -34.0 * flip_y), Vector2(416.0, -18.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(364.0, -96.0 * flip_y), Vector2(420.0, -48.0 * flip_y)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(316.0, 74.0 * flip_y), Vector2(342.0, 32.0 * flip_y)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(464.0, 8.0 * flip_y), Vector2(460.0, 4.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(412.0, 36.0 * flip_y), Vector2(428.0, 26.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(408.0, -28.0 * flip_y), Vector2(424.0, -22.0 * flip_y)))
	d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(436.0, 76.0 * flip_y), Vector2(442.0, 56.0 * flip_y)))
	return d

static func _build_penalty_kick() -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.PENALTY_KICK
	d.category = ScenarioCategory.SET_PIECE
	d.title = "PENALTI! GOZLER SENDE!"
	d.objective_hint = "PENALTI! Oklarla Kose Sec -> [A] Guc Kilitle -> Buyuk NSS Topuna Vur!"
	d.intro_commentary = "Hakem beyaz noktayi gosterdi! Stadyum nefesini tuttu — topun basindasin!"
	d.player_pos = Vector2(386.0, 0.0)
	d.ball_start_pos = Vector2(396.0, 0.0)
	d.start_facing = Vector2.RIGHT
	d.passer_index = -1
	d.is_set_piece = true

	# Ceza sahası dışında bekleyen oyuncular (gerçek penaltı kuralı!)
	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(332.0, -58.0), Vector2(386.0, -34.0)))
	d.actors.append(ActorSpawn.new(0, 11, "KNT", TacticsHelper.Role.FWD, Vector2(332.0, 58.0), Vector2(386.0, 34.0)))

	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(470.0, 0.0), Vector2(470.0, 0.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(334.0, -28.0), Vector2(386.0, -18.0)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(334.0, 28.0), Vector2(386.0, 18.0)))
	return d

# ==============================================================================
# 5. OZEL HIKAYE MODU: ZOR SOLO HALISAHA (Ufak Kacamak — Defanstan Alip Git!)
# ==============================================================================
static func build_halisaha_solo_scenario(round_idx: int) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.WING_ONE_VS_ONE
	d.category = ScenarioCategory.FINAL_THIRD
	d.passer_index = -1
	d.is_set_piece = false
	d.turn_time_limit = 16.0
	var flip_y: float = -1.0 if (round_idx % 2 == 1) else 1.0

	match round_idx:
		0:
			d.title = "HALISAHA (1/3) — DEFANSTAN ALIP GIT!"
			d.objective_hint = "SOLO HALISAHA (2-2)! Arkadaslarin pas atamiyor — [E] Hiz + [C] Calim + [A] Sut ile tek basina gol at!"
			d.intro_commentary = "Kendi yari sahandan topu soktun! Muhendisler izliyor — kaleye kadar kendin tasi!"
			d.player_pos = Vector2(-112.0, 18.0 * flip_y)
			d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
			# Komik derecede ise yaramaz muhendis takim arkadaslari
			d.actors.append(ActorSpawn.new(0, 7, "MUH", TacticsHelper.Role.MID, Vector2(-168.0, -124.0 * flip_y), Vector2(-132.0, -138.0 * flip_y)))
			d.actors.append(ActorSpawn.new(0, 9, "MUH", TacticsHelper.Role.FWD, Vector2(12.0, 152.0 * flip_y), Vector2(68.0, 166.0 * flip_y)))
			# Sanayi halisaha sert savunmacilari + kaleci
			d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(456.0, 0.0), Vector2(456.0, 0.0)))
			d.actors.append(ActorSpawn.new(1, 6, "ORT", TacticsHelper.Role.MID, Vector2(-10.0, 14.0 * flip_y), Vector2(-18.0, 10.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(148.0, -22.0 * flip_y), Vector2(158.0, -16.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(286.0, 26.0 * flip_y), Vector2(298.0, 18.0 * flip_y)))
		1:
			d.title = "HALISAHA (2/3) — TAKIM TACA ATIYOR!"
			d.objective_hint = "SOLO HALISAHA! Ikinci sansin — orta cizgiden yarip [C] Calimla stoperleri gec!"
			d.intro_commentary = "Arkadasin topu az kalsin taca atiyordu, zor yetistin! Simdi tek basina yar!"
			d.player_pos = Vector2(-84.0, -48.0 * flip_y)
			d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
			d.actors.append(ActorSpawn.new(0, 8, "MUH", TacticsHelper.Role.MID, Vector2(-156.0, 118.0 * flip_y), Vector2(-120.0, 134.0 * flip_y)))
			d.actors.append(ActorSpawn.new(0, 11, "MUH", TacticsHelper.Role.FWD, Vector2(72.0, -158.0 * flip_y), Vector2(118.0, -164.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(456.0, 0.0), Vector2(456.0, 0.0)))
			d.actors.append(ActorSpawn.new(1, 6, "ORT", TacticsHelper.Role.MID, Vector2(24.0, -34.0 * flip_y), Vector2(14.0, -28.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 2, "BEK", TacticsHelper.Role.DEF, Vector2(174.0, -64.0 * flip_y), Vector2(186.0, -44.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(296.0, 18.0 * flip_y), Vector2(312.0, 12.0 * flip_y)))
		_:
			d.title = "HALISAHA (3/3) — SON DAKIKA HUCUMU!"
			d.objective_hint = "SON SANSIN! Bu atakta gol atarsan kazanirsiniz, kacirirsan maglubiyet!"
			d.intro_commentary = "Son dakika! Ya simdi tek basina bu maci alirsin ya da soyunma odasinda kiyamet kopar!"
			d.player_pos = Vector2(-56.0, 12.0 * flip_y)
			d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
			d.actors.append(ActorSpawn.new(0, 7, "MUH", TacticsHelper.Role.MID, Vector2(-148.0, -108.0 * flip_y), Vector2(-118.0, -124.0 * flip_y)))
			d.actors.append(ActorSpawn.new(0, 9, "MUH", TacticsHelper.Role.FWD, Vector2(110.0, 158.0 * flip_y), Vector2(144.0, 164.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(456.0, 0.0), Vector2(456.0, 0.0)))
			d.actors.append(ActorSpawn.new(1, 6, "ORT", TacticsHelper.Role.MID, Vector2(56.0, 8.0 * flip_y), Vector2(48.0, 4.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(194.0, -30.0 * flip_y), Vector2(208.0, -22.0 * flip_y)))
			d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(310.0, 26.0 * flip_y), Vector2(322.0, 18.0 * flip_y)))
	return d

# ==============================================================================
# 6. OZEL HIKAYE POZISYONU: BASKANIN YEGENI (#99 — 65. DAKIKA KARAR ANI!)
# ==============================================================================
static func build_nephew_test_scenario(nephew_name: String, minute: int = 62) -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.ONE_ON_ONE_GK
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "%d' — BASKANIN YEGENI (#99 %s)!" % [minute, nephew_name.to_upper()]
	d.objective_hint = "KARAR SENDE! [X] #99 %s'e Pas At (Baskanin Istegi)  |  [A] veya [C+A] Kendin Vur!" % nephew_name
	d.intro_commentary = "Kaleciyle karsi karsiyasin! Yanda #99 %s panikle el sallayarak bombos kosuyor — pas mi, kendi sutun mu?" % nephew_name
	d.player_pos = Vector2(294.0, -32.0)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.start_facing = Vector2.RIGHT
	d.passer_index = -1
	d.is_set_piece = false
	d.turn_time_limit = 14.0

	# #99 Yegen (index 0 in active_mates!) sag kulvarda bombos!
	d.actors.append(ActorSpawn.new(0, 99, "YGN", TacticsHelper.Role.FWD, Vector2(342.0, 54.0), Vector2(408.0, 38.0)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(174.0, -76.0), Vector2(256.0, -58.0)))

	# Kaleci yakin diregi kapatiyor; iki stoper arkadan yetismeye calisiyor
	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(448.0, -22.0), Vector2(442.0, -20.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(218.0, -18.0), Vector2(332.0, -12.0)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(212.0, 62.0), Vector2(328.0, 44.0)))
	return d

# ==============================================================================
# 7. OZEL HIKAYE POZISYONU: TEFECI SIKE PENALTISI (72. DAKIKA KARAR ANI!)
# ==============================================================================
static func build_loan_shark_penalty_scenario() -> ScenarioData:
	var d: ScenarioData = _build_penalty_kick()
	d.title = "72' — KIRILMA PENALTISI (BORC ANLASMASI!)"
	d.objective_hint = "KARAR SENDE! Penaltiyi AT (Anlasmayi Boz)  |  Bilerek DISARI / KENARA Vur (Borcun Silinsin!)"
	d.intro_commentary = "Hakem beyaz noktayi gosterdi! Tribunde siyah takim elbiseli adam sana bakiyor... Gol mu, bilerek kacirmak mi?"
	d.turn_time_limit = 16.0
	return d

# ==============================================================================
# 8. OZEL HIKAYE POZISYONU: SEHIR PERDE 2 — "TEK BIR SACMA GUN" (82. DAKIKA!)
# ==============================================================================
static func build_absurd_day_scenario() -> ScenarioData:
	var d := ScenarioData.new()
	d.type = ScenarioType.ONE_ON_ONE_GK
	d.category = ScenarioCategory.FINAL_THIRD
	d.title = "82' — MACI KOPARMA FIRSATI!"
	d.objective_hint = "Ceza yayindasin, onunde bosluk var! Vurusunu yap ve maci bitir!"
	d.intro_commentary = "82. dakika! Butun stadyum ayakta — tek bir temiz vurus maci koparacak!"
	d.player_pos = Vector2(302.0, -14.0)
	d.ball_start_pos = d.player_pos + Vector2(10.0, 0.0)
	d.start_facing = Vector2.RIGHT
	d.passer_index = -1
	d.is_set_piece = false
	d.turn_time_limit = 12.0

	d.actors.append(ActorSpawn.new(0, 9, "SNT", TacticsHelper.Role.FWD, Vector2(344.0, 56.0), Vector2(404.0, 40.0)))
	d.actors.append(ActorSpawn.new(0, 8, "MO", TacticsHelper.Role.MID, Vector2(190.0, -64.0), Vector2(262.0, -48.0)))
	d.actors.append(ActorSpawn.new(1, 1, "KL", TacticsHelper.Role.GK, Vector2(452.0, -8.0), Vector2(446.0, -6.0)))
	d.actors.append(ActorSpawn.new(1, 4, "STP", TacticsHelper.Role.DEF, Vector2(246.0, -28.0), Vector2(338.0, -14.0)))
	d.actors.append(ActorSpawn.new(1, 5, "STP", TacticsHelper.Role.DEF, Vector2(238.0, 48.0), Vector2(334.0, 28.0)))
	return d
