class_name MatchStadiumVisuals
extends Node2D

const GRASS_TILE_PATH: String = "res://assets/sprites/props/pitch_grass_tile.png"
const LIGHT_RADIAL_PATH: String = "res://assets/sprites/lights/radial_soft_128.png"
const LIGHT_CONE_PATH: String = "res://assets/sprites/lights/cone_spot60_128.png"
const CORNER_FLAG_PATH: String = "res://assets/sprites/match/corner_flag.png"

var _is_city: bool = false
var _home_col: Color = Color(0.18, 0.56, 0.96, 1.0)
var _away_col: Color = Color(0.90, 0.24, 0.24, 1.0)

var _fans: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []
var _corner_flag_sprites: Array[Sprite2D] = []
var _celebration_timer: float = 0.0
var _away_net_ripple: float = 0.0
var _home_net_ripple: float = 0.0
var _anim_t: float = 0.0

var _crowd_layer: Node2D = null
var _net_layer: Node2D = null
var _confetti_layer: Node2D = null

func setup_stadium(pitch_world: Node2D, home_col: Color, away_col: Color) -> void:
	_is_city = (GameState.current_club_tier == "city") or GameState.current_map_id.begins_with("city_")
	_home_col = home_col
	_away_col = away_col

	# 1. Eski düz ColorRect çimi en alta (-10) çek, beyaz saha çizgilerini dokulu çimin üstüne (-6) taşı!
	var pitch_node: Node2D = pitch_world.get_node_or_null("Pitch") as Node2D
	if pitch_node != null:
		pitch_node.z_as_relative = false
		pitch_node.z_index = -10
		for line_name in ["CenterLine", "CenterCircle", "LeftPenaltyBox", "RightPenaltyBox"]:
			var ln: CanvasItem = pitch_node.get_node_or_null(line_name) as CanvasItem
			if ln != null:
				ln.z_as_relative = false
				ln.z_index = -6
		for n_name in ["HomeGoalNet", "AwayGoalNet"]:
			var g_n: CanvasItem = pitch_node.get_node_or_null(n_name) as CanvasItem
			if g_n != null:
				g_n.visible = false
		var outer: ColorRect = pitch_node.get_node_or_null("OuterGrass") as ColorRect
		if outer != null:
			outer.offset_left = -680.0
			outer.offset_top = -440.0
			outer.offset_right = 680.0
			outer.offset_bottom = 440.0
			outer.color = Color(0.08, 0.14, 0.10, 1.0) if _is_city else Color(0.09, 0.20, 0.12, 1.0)

	# Statik beyaz kale arka bloğunu gizle (çarpışma şekilleri aynen kalır, dalgalanan ağ çizimi temiz görünür!)
	var walls_node: Node2D = pitch_world.get_node_or_null("Walls") as Node2D
	if walls_node != null:
		for back_name in ["LeftGoalBack/ColorRect", "RightGoalBack/ColorRect"]:
			var b_rect: CanvasItem = walls_node.get_node_or_null(back_name) as CanvasItem
			if b_rect != null:
				b_rect.visible = false

	_build_textured_pitch()
	_build_stadium_architecture()
	_build_fans_data()
	_build_floodlights()
	_build_corner_flags()

	_crowd_layer = _StadiumDrawer.new()
	_crowd_layer.z_as_relative = false
	_crowd_layer.z_index = -3
	(_crowd_layer as _StadiumDrawer).draw_cb = _draw_crowd_and_flags
	add_child(_crowd_layer)

	_net_layer = _StadiumDrawer.new()
	_net_layer.z_as_relative = false
	_net_layer.z_index = 6
	(_net_layer as _StadiumDrawer).draw_cb = _draw_goal_nets
	add_child(_net_layer)

	_confetti_layer = _StadiumDrawer.new()
	_confetti_layer.z_as_relative = false
	_confetti_layer.z_index = 18
	(_confetti_layer as _StadiumDrawer).draw_cb = _draw_confetti
	add_child(_confetti_layer)

func trigger_goal_celebration(scoring_team: int, scorer_pos: Vector2 = Vector2(465.0, 0.0)) -> void:
	_celebration_timer = 3.4
	if scoring_team == 0:
		_away_net_ripple = 1.0
	else:
		_home_net_ripple = 1.0

	# Gol atılan kale çevresi + golcünün etrafında yoğun piksel konfeti patlaması!
	var burst_x: float = 472.0 if scoring_team == 0 else -472.0
	var cols: Array[Color] = [
		_home_col.lightened(0.25) if scoring_team == 0 else _away_col.lightened(0.25),
		Color(1.0, 0.90, 0.24, 1.0),
		Color(0.98, 0.98, 1.0, 1.0),
		Color(0.32, 0.96, 0.62, 1.0),
		Color(1.0, 0.56, 0.20, 1.0)
	]
	for _i in range(60):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(40.0, 155.0)
		_confetti.append({
			"pos": Vector2(burst_x + randf_range(-28.0, 28.0), randf_range(-78.0, 78.0)),
			"vel": Vector2(cos(ang) * spd - (38.0 if scoring_team == 0 else -38.0), sin(ang) * spd),
			"col": cols[randi() % cols.size()],
			"life": randf_range(1.6, 3.1),
			"phase": randf_range(0.0, TAU),
			"sz": Vector2(randf_range(2.6, 4.4), randf_range(1.8, 3.2))
		})
	# Golcünün ve sevinç köşesinin üstüne ikinci büyük konfeti yağmuru!
	for _j in range(48):
		var ang2: float = randf_range(0.0, TAU)
		var spd2: float = randf_range(26.0, 118.0)
		_confetti.append({
			"pos": scorer_pos + Vector2(randf_range(-42.0, 42.0), randf_range(-52.0, 52.0)),
			"vel": Vector2(cos(ang2) * spd2, sin(ang2) * spd2),
			"col": cols[randi() % cols.size()],
			"life": randf_range(1.8, 3.2),
			"phase": randf_range(0.0, TAU),
			"sz": Vector2(randf_range(2.4, 4.2), randf_range(1.8, 3.0))
		})

func _build_textured_pitch() -> void:
	var grass_tex: Texture2D = load(GRASS_TILE_PATH) as Texture2D if ResourceLoader.exists(GRASS_TILE_PATH) else null
	if grass_tex != null:
		var turf := TextureRect.new()
		turf.texture = grass_tex
		turf.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		turf.stretch_mode = TextureRect.STRETCH_TILE
		turf.position = Vector2(-484.0, -274.0)
		turf.size = Vector2(968.0, 548.0)
		turf.modulate = Color(0.76, 0.94, 0.78, 0.44)
		turf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		turf.z_as_relative = false
		turf.z_index = -8
		add_child(turf)

	# Ek profesyonel saha çizgileri: 6-pas kutuları, penaltı noktaları, yaylar ve köşe çeyrek daireleri
	var markings := _StadiumDrawer.new()
	markings.z_as_relative = false
	markings.z_index = -6
	markings.draw_cb = _draw_extra_pitch_markings
	add_child(markings)

func _build_stadium_architecture() -> void:
	var arch := _StadiumDrawer.new()
	arch.z_as_relative = false
	arch.z_index = -5
	arch.draw_cb = _draw_stands_and_boards
	add_child(arch)

func _build_fans_data() -> void:
	_fans.clear()
	var skin_tones: Array[Color] = [
		Color(0.95, 0.80, 0.68, 1.0),
		Color(0.88, 0.70, 0.56, 1.0),
		Color(0.72, 0.54, 0.40, 1.0),
		Color(0.48, 0.34, 0.25, 1.0)
	]
	var fan_cols: Array[Color] = [
		_home_col, _home_col.lightened(0.22), _away_col,
		Color(0.95, 0.86, 0.28, 1.0), Color(0.92, 0.94, 0.98, 1.0), Color(0.32, 0.36, 0.46, 1.0)
	]
	var rows_count: int = 4 if _is_city else 2

	# 1. Rakip kale arkası (Kuzey Tribünü, +X = ekran üstü — her atakta doğrudan görünür!)
	for r in range(rows_count):
		var rx: float = 556.0 + float(r) * 14.0
		for y_step in range(-248, 250, 14):
			if randf() < (0.14 if _is_city else 0.30):
				continue
			_fans.append({
				"pos": Vector2(rx + randf_range(-1.5, 1.5), float(y_step) + randf_range(-2.5, 2.5)),
				"shirt": fan_cols[randi() % fan_cols.size()],
				"skin": skin_tones[randi() % skin_tones.size()],
				"phase": randf_range(0.0, TAU),
				"jump_dir": Vector2(-1.0, 0.0) # +X ekran üstü olduğu için -X aşağı, +X yukarı zıplar!
			})

	# 2. Bizim kale arkası (Güney Tribünü, -X)
	for r in range(maxi(rows_count - 1, 1)):
		var rx2: float = -556.0 - float(r) * 14.0
		for y_step in range(-230, 232, 18):
			if randf() < 0.32:
				continue
			_fans.append({
				"pos": Vector2(rx2 + randf_range(-1.5, 1.5), float(y_step) + randf_range(-2.5, 2.5)),
				"shirt": _home_col if randf() < 0.65 else fan_cols[randi() % fan_cols.size()],
				"skin": skin_tones[randi() % skin_tones.size()],
				"phase": randf_range(0.0, TAU),
				"jump_dir": Vector2(1.0, 0.0)
			})

	# 3. Yan Tribünler (Sağ -Y ve Sol +Y taç çizgisi boyunca)
	for side in [-1.0, 1.0]:
		for r in range(rows_count):
			var ry: float = side * (308.0 + float(r) * 14.0)
			for x_step in range(-430, 432, 16):
				if randf() < (0.18 if _is_city else 0.34):
					continue
				_fans.append({
					"pos": Vector2(float(x_step) + randf_range(-2.5, 2.5), ry + randf_range(-1.5, 1.5)),
					"shirt": fan_cols[randi() % fan_cols.size()],
					"skin": skin_tones[randi() % skin_tones.size()],
					"phase": randf_range(0.0, TAU),
					"jump_dir": Vector2(1.0, 0.0)
				})

func _build_floodlights() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var radial_tex: Texture2D = load(LIGHT_RADIAL_PATH) as Texture2D if ResourceLoader.exists(LIGHT_RADIAL_PATH) else null
	var cone_tex: Texture2D = load(LIGHT_CONE_PATH) as Texture2D if ResourceLoader.exists(LIGHT_CONE_PATH) else null

	var corners: Array[Vector2] = [
		Vector2(528.0, -304.0),
		Vector2(528.0, 304.0),
		Vector2(-528.0, -304.0),
		Vector2(-528.0, 304.0)
	]
	for cp in corners:
		if radial_tex != null:
			var lamp := Sprite2D.new()
			lamp.texture = radial_tex
			lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			lamp.material = add_mat
			lamp.position = cp
			lamp.scale = Vector2(1.3, 1.3) if _is_city else Vector2(0.85, 0.85)
			lamp.modulate = Color(1.0, 0.96, 0.84, 0.26 if _is_city else 0.16)
			lamp.z_as_relative = false
			lamp.z_index = 14
			add_child(lamp)
		if cone_tex != null:
			var beam := Sprite2D.new()
			beam.texture = cone_tex
			beam.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			beam.material = add_mat
			beam.position = cp
			var to_center: Vector2 = (-cp).normalized()
			beam.rotation = to_center.angle() - PI * 0.5
			beam.scale = Vector2(2.6, 3.2) if _is_city else Vector2(1.8, 2.2)
			beam.modulate = Color(1.0, 0.97, 0.86, 0.11 if _is_city else 0.07)
			beam.z_as_relative = false
			beam.z_index = 13
			add_child(beam)

func _build_corner_flags() -> void:
	_corner_flag_sprites.clear()
	if not ResourceLoader.exists(CORNER_FLAG_PATH):
		return
	var flag_tex: Texture2D = load(CORNER_FLAG_PATH) as Texture2D
	if flag_tex == null:
		return
	var frame_count: int = 3 if flag_tex.get_width() >= 48 else 1
	var corners: Array[Vector2] = [
		Vector2(-480.0, -270.0),
		Vector2(480.0, -270.0),
		Vector2(480.0, 270.0),
		Vector2(-480.0, 270.0)
	]
	for cp in corners:
		var spr := Sprite2D.new()
		spr.texture = flag_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.hframes = frame_count
		spr.frame = 0
		spr.centered = false
		spr.offset = Vector2(-3.5, -20.0)
		spr.position = cp
		spr.z_as_relative = false
		spr.z_index = 4
		add_child(spr)
		_corner_flag_sprites.append(spr)

func _process(delta: float) -> void:
	var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
	_anim_t += real_dt

	for i in range(_corner_flag_sprites.size()):
		var fl: Sprite2D = _corner_flag_sprites[i]
		if is_instance_valid(fl):
			fl.rotation = MatchCamera.active_camera_rotation
			if fl.hframes > 1:
				fl.frame = int(_anim_t * 5.2 + float(i) * 0.7) % fl.hframes

	if _celebration_timer > 0.0:
		_celebration_timer = maxf(_celebration_timer - real_dt, 0.0)
	if _away_net_ripple > 0.0:
		_away_net_ripple = maxf(_away_net_ripple - real_dt * 0.72, 0.0)
	if _home_net_ripple > 0.0:
		_home_net_ripple = maxf(_home_net_ripple - real_dt * 0.72, 0.0)

	for i in range(_confetti.size() - 1, -1, -1):
		var c: Dictionary = _confetti[i]
		c["life"] = float(c["life"]) - real_dt
		if float(c["life"]) <= 0.0:
			_confetti.remove_at(i)
			continue
		var vel: Vector2 = (c["vel"] as Vector2) * exp(-1.6 * real_dt)
		vel += Vector2(-18.0, sin(_anim_t * 7.0 + float(c["phase"])) * 14.0) * real_dt
		c["vel"] = vel
		c["pos"] = (c["pos"] as Vector2) + vel * real_dt

	if _crowd_layer != null:
		_crowd_layer.queue_redraw()
	if _net_layer != null:
		_net_layer.queue_redraw()
	if _confetti_layer != null and (not _confetti.is_empty() or _celebration_timer > 0.0):
		_confetti_layer.queue_redraw()

func _draw_extra_pitch_markings(c: CanvasItem) -> void:
	var line_col := Color(0.94, 0.98, 0.94, 0.62)
	# 6-pas (kale alanı) kutuları
	c.draw_rect(Rect2(-480.0, -56.0, 48.0, 112.0), line_col, false, 1.8)
	c.draw_rect(Rect2(432.0, -56.0, 48.0, 112.0), line_col, false, 1.8)
	# Penaltı noktaları & santra noktası
	c.draw_circle(Vector2.ZERO, 3.0, line_col)
	c.draw_circle(Vector2(-396.0, 0.0), 2.4, line_col)
	c.draw_circle(Vector2(396.0, 0.0), 2.4, line_col)
	# Penaltı yayları (D-yayları)
	c.draw_arc(Vector2(-396.0, 0.0), 50.0, -0.64, 0.64, 16, line_col, 1.8)
	c.draw_arc(Vector2(396.0, 0.0), 50.0, PI - 0.64, PI + 0.64, 16, line_col, 1.8)
	# 4 Köşe bayrak yayları
	c.draw_arc(Vector2(-480.0, -270.0), 12.0, 0.0, PI * 0.5, 8, line_col, 1.6)
	c.draw_arc(Vector2(480.0, -270.0), 12.0, PI * 0.5, PI, 8, line_col, 1.6)
	c.draw_arc(Vector2(480.0, 270.0), 12.0, PI, PI * 1.5, 8, line_col, 1.6)
	c.draw_arc(Vector2(-480.0, 270.0), 12.0, PI * 1.5, TAU, 8, line_col, 1.6)

func _draw_stands_and_boards(c: CanvasItem) -> void:
	# Stadyum çevresi koşu/beton yürüyüş bandı
	c.draw_rect(Rect2(-546.0, -298.0, 1092.0, 596.0), Color(0.18, 0.24, 0.22, 0.72), false, 24.0)

	var stand_base: Color = Color(0.20, 0.23, 0.30, 1.0) if _is_city else Color(0.32, 0.24, 0.18, 1.0)
	var step_col: Color = Color(0.28, 0.32, 0.40, 1.0) if _is_city else Color(0.44, 0.33, 0.24, 1.0)
	var rail_col: Color = Color(0.76, 0.80, 0.88, 0.85) if _is_city else Color(0.68, 0.56, 0.42, 0.85)
	var depth: float = 68.0 if _is_city else 38.0

	# Kuzey (+X) & Güney (-X) Tribünleri
	c.draw_rect(Rect2(546.0, -278.0, depth, 556.0), stand_base, true)
	c.draw_rect(Rect2(-546.0 - depth, -278.0, depth, 556.0), stand_base, true)
	for step_i in range(4 if _is_city else 2):
		var dx: float = float(step_i) * 14.0
		c.draw_rect(Rect2(552.0 + dx, -272.0, 10.0, 544.0), step_col, true)
		c.draw_rect(Rect2(-562.0 - dx, -272.0, 10.0, 544.0), step_col, true)
	c.draw_line(Vector2(546.0, -278.0), Vector2(546.0, 278.0), rail_col, 2.0)
	c.draw_line(Vector2(-546.0, -278.0), Vector2(-546.0, 278.0), rail_col, 2.0)

	# Sağ (-Y) & Sol (+Y) Yan Tribünler
	c.draw_rect(Rect2(-468.0, -298.0 - depth, 936.0, depth), stand_base, true)
	c.draw_rect(Rect2(-468.0, 298.0, 936.0, depth), stand_base, true)
	for step_i in range(4 if _is_city else 2):
		var dy: float = float(step_i) * 14.0
		c.draw_rect(Rect2(-460.0, -310.0 - dy, 920.0, 10.0), step_col, true)
		c.draw_rect(Rect2(-460.0, 300.0 + dy, 920.0, 10.0), step_col, true)
	c.draw_line(Vector2(-468.0, -298.0), Vector2(468.0, -298.0), rail_col, 2.0)
	c.draw_line(Vector2(-468.0, 298.0), Vector2(468.0, 298.0), rail_col, 2.0)

	# Saha Kenarı Reklam Panoları (Ev/Deplasman & Kasaba Sponsorları)
	var board_cols: Array[Color] = [
		_home_col,
		Color(0.92, 0.72, 0.16, 1.0),
		Color(0.16, 0.62, 0.44, 1.0),
		Color(0.84, 0.24, 0.42, 1.0)
	]
	# Rakip kale arkası reklam panoları (+X)
	for i in range(4):
		var by_top: float = -260.0 + float(i) * 50.0
		var by_bot: float = 64.0 + float(i) * 50.0
		c.draw_rect(Rect2(528.0, by_top, 6.0, 44.0), board_cols[i % board_cols.size()], true)
		c.draw_rect(Rect2(528.0, by_top, 6.0, 44.0), Color(0.95, 0.96, 1.0, 0.55), false, 1.0)
		c.draw_rect(Rect2(528.0, by_bot, 6.0, 44.0), board_cols[(i + 2) % board_cols.size()], true)
		c.draw_rect(Rect2(528.0, by_bot, 6.0, 44.0), Color(0.95, 0.96, 1.0, 0.55), false, 1.0)
	# Yan çizgi reklam panoları
	for i in range(14):
		var bx: float = -448.0 + float(i) * 64.0
		if absf(bx + 28.0) < 76.0:
			continue # Yedek kulübesi açıklığı!
		c.draw_rect(Rect2(bx, -288.0, 56.0, 6.0), board_cols[i % board_cols.size()], true)
		c.draw_rect(Rect2(bx, 282.0, 56.0, 6.0), board_cols[(i + 1) % board_cols.size()], true)

	# Ev Sahibi & Deplasman Yedek Kulübeleri (-Y kenarı, orta saha hizası)
	c.draw_rect(Rect2(-68.0, -292.0, 52.0, 12.0), Color(0.14, 0.22, 0.36, 0.95), true)
	c.draw_rect(Rect2(-68.0, -292.0, 52.0, 12.0), _home_col, false, 1.5)
	c.draw_rect(Rect2(16.0, -292.0, 52.0, 12.0), Color(0.28, 0.16, 0.18, 0.95), true)
	c.draw_rect(Rect2(16.0, -292.0, 52.0, 12.0), _away_col, false, 1.5)

	# 4 Köşe Projektör Kulesi kaidesi
	for cp in [Vector2(528.0, -304.0), Vector2(528.0, 304.0), Vector2(-528.0, -304.0), Vector2(-528.0, 304.0)]:
		c.draw_circle(cp, 8.0, Color(0.22, 0.26, 0.34, 1.0))
		c.draw_circle(cp, 4.5, Color(1.0, 0.98, 0.88, 0.95))

func _draw_crowd_and_flags(c: CanvasItem) -> void:
	var is_party: bool = (_celebration_timer > 0.0)
	var up_dir: Vector2 = Vector2(0.0, -1.0).rotated(MatchCamera.active_camera_rotation)
	var right_dir: Vector2 = Vector2(1.0, 0.0).rotated(MatchCamera.active_camera_rotation)
	var is_horiz: bool = absf(MatchCamera.active_camera_rotation) < 0.1
	for f in _fans:
		var base_p: Vector2 = f["pos"] as Vector2
		var ph: float = float(f["phase"])
		var hop: float = 0.0
		if is_party:
			hop = absf(sin(_anim_t * 14.0 + ph)) * 4.5
		else:
			hop = sin(_anim_t * 2.8 + ph) * 0.8
		var p: Vector2 = base_p + up_dir * hop
		if is_horiz:
			c.draw_rect(Rect2(base_p.x - 3.0, base_p.y + 1.5, 6.0, 3.0), Color(0.05, 0.07, 0.10, 0.45), true)
			c.draw_rect(Rect2(p.x - 3.0, p.y - 2.5, 6.0, 5.0), f["shirt"] as Color, true)
			c.draw_rect(Rect2(p.x - 2.0, p.y - 5.5, 4.0, 3.2), f["skin"] as Color, true)
		else:
			c.draw_rect(Rect2(base_p.x - 4.0, base_p.y - 3.0, 4.0, 6.0), Color(0.05, 0.07, 0.10, 0.45), true)
			c.draw_rect(Rect2(p.x - 2.5, p.y - 3.0, 5.0, 6.0), f["shirt"] as Color, true)
			c.draw_rect(Rect2(p.x + 1.5, p.y - 2.0, 3.2, 4.0), f["skin"] as Color, true)

	# 4 Köşe bayrağı (sprite yüklü değilse eski prosedürel flama yedek olarak çizilir)
	if _corner_flag_sprites.is_empty():
		var wave: float = sin(_anim_t * 5.2) * 2.4
		for cp in [Vector2(-480.0, -270.0), Vector2(480.0, -270.0), Vector2(480.0, 270.0), Vector2(-480.0, 270.0)]:
			c.draw_line(cp, cp + up_dir * 9.0, Color(0.95, 0.95, 0.98, 0.95), 1.4)
			var tri := PackedVector2Array([
				cp + up_dir * 9.0,
				cp + up_dir * 4.5,
				cp + up_dir * 6.8 + right_dir * (6.0 + wave)
			])
			c.draw_colored_polygon(tri, Color(1.0, 0.82, 0.18, 0.95))

func _draw_goal_nets(c: CanvasItem) -> void:
	_draw_single_net(c, true, _home_net_ripple)
	_draw_single_net(c, false, _away_net_ripple)

func _draw_single_net(c: CanvasItem, is_home_left: bool, ripple: float) -> void:
	var x_front: float = -480.0 if is_home_left else 480.0
	var x_back_base: float = -516.0 if is_home_left else 516.0
	var dir_s: float = -1.0 if is_home_left else 1.0
	var bulge: float = 0.0
	if ripple > 0.01:
		bulge = sin(_anim_t * 28.0) * ripple * 7.5 * dir_s
	var x_back: float = x_back_base + bulge

	# Yarı saydam ağ zemini
	var net_fill := Color(0.92, 0.96, 1.0, 0.16 + ripple * 0.14)
	var poly := PackedVector2Array([
		Vector2(x_front, -46.0),
		Vector2(x_back, -48.0),
		Vector2(x_back, 48.0),
		Vector2(x_front, 46.0)
	])
	c.draw_colored_polygon(poly, net_fill)

	# Çapraz piksel ağ örgüsü (yatay + dikey ızgara)
	var mesh_col := Color(0.92, 0.96, 1.0, 0.44)
	for i in range(1, 5):
		var t: float = float(i) / 5.0
		var xm: float = lerpf(x_front, x_back, t)
		c.draw_line(Vector2(xm, -46.0 - t * 2.0), Vector2(xm, 46.0 + t * 2.0), mesh_col, 1.0)
	for j in range(-40, 42, 10):
		var y_curve: float = float(j) + (bulge * 0.18 if absf(float(j)) < 32.0 else 0.0)
		c.draw_line(Vector2(x_front, float(j)), Vector2(x_back, y_curve), mesh_col, 1.0)

	# Kale üst ve yan direk çerçevesi
	var bar_col := Color(0.98, 0.99, 1.0, 0.96)
	c.draw_line(Vector2(x_front, -46.0), Vector2(x_back, -48.0), bar_col, 2.2)
	c.draw_line(Vector2(x_front, 46.0), Vector2(x_back, 48.0), bar_col, 2.2)
	c.draw_line(Vector2(x_back, -48.0), Vector2(x_back, 48.0), bar_col, 2.4)

func _draw_confetti(c: CanvasItem) -> void:
	for cf in _confetti:
		var p: Vector2 = cf["pos"] as Vector2
		var sz: Vector2 = cf["sz"] as Vector2
		var col: Color = cf["col"] as Color
		col.a = clampf(float(cf["life"]) * 0.9, 0.0, 1.0)
		var spin_w: float = maxf(1.0, absf(sin(_anim_t * 11.0 + float(cf["phase"]))) * sz.x)
		c.draw_rect(Rect2(p - Vector2(spin_w * 0.5, sz.y * 0.5), Vector2(spin_w, sz.y)), col, true)

class _StadiumDrawer extends Node2D:
	var draw_cb: Callable = Callable()
	func _draw() -> void:
		if draw_cb.is_valid():
			draw_cb.call(self)
