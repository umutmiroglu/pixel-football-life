class_name InteriorAtmosphere
extends RefCounted

# Ic mekan aydinlatma, gunes huzmeleri, toz zerrecikleri, kulup spotlari, ortam sesi ve buhar VFX yonetimi
static func spawn_lighting(host: Node2D, bid: StringName) -> void:
	var club_lights: Array = host.get("_club_lights") as Array
	var day_sunbeams: Array = host.get("_day_sunbeams") as Array
	var evening_glows: Array = host.get("_evening_glows") as Array
	var dust_frames: Array = host.get("_dust_frames") as Array
	club_lights.clear()
	day_sunbeams.clear()
	evening_glows.clear()
	dust_frames.clear()
	host.set("_dust_sprite", null)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	if bid == &"nightclub":
		_spawn_nightclub_lights(host, add_mat, club_lights)
	else:
		_spawn_daylight_beams_and_dust(host, bid, add_mat, day_sunbeams, dust_frames)
		_spawn_warm_lamp_glows(host, bid, add_mat, evening_glows)

static func _spawn_nightclub_lights(host: Node2D, add_mat: CanvasItemMaterial, club_lights: Array) -> void:
	var pink_tex: Texture2D = load("res://assets/sprites/lights/glow_pink_128.png") as Texture2D
	var cyan_tex: Texture2D = load("res://assets/sprites/lights/glow_cyan_128.png") as Texture2D
	var cone_tex: Texture2D = load("res://assets/sprites/lights/cone_spot60_128.png") as Texture2D
	if pink_tex != null:
		for px_pos in [Vector2(-56.0, -18.0), Vector2(218.0, -16.0)]:
			var g1 := _make_light_sprite(pink_tex, add_mat, px_pos, Color(1.0, 0.35, 0.82, 0.28), 6)
			host.add_child(g1)
			club_lights.append(g1)
	if cyan_tex != null:
		for cx_pos in [Vector2(56.0, -18.0), Vector2(262.0, 12.0)]:
			var g2 := _make_light_sprite(cyan_tex, add_mat, cx_pos, Color(0.28, 0.92, 1.0, 0.26), 6)
			host.add_child(g2)
			club_lights.append(g2)
	if cone_tex != null:
		var sp1 := _make_light_sprite(cone_tex, add_mat, Vector2(-68.0, -48.0), Color(1.0, 0.32, 0.85, 0.18), 7)
		sp1.rotation = 0.72
		host.add_child(sp1)
		club_lights.append(sp1)

		var sp2 := _make_light_sprite(cone_tex, add_mat, Vector2(68.0, -48.0), Color(0.25, 0.95, 1.0, 0.18), 7)
		sp2.rotation = PI - 0.72
		host.add_child(sp2)
		club_lights.append(sp2)

static func _spawn_daylight_beams_and_dust(
	host: Node2D,
	bid: StringName,
	add_mat: CanvasItemMaterial,
	day_sunbeams: Array,
	dust_frames: Array
) -> void:
	var bounds: Rect2 = host.get("_room_bounds") as Rect2
	var is_home: bool = bool(host.call("_is_home_id", bid))
	var home_tier: int = int(host.call("_get_home_tier_for_id", bid))

	var beam_tex: Texture2D = load("res://assets/sprites/lights/godrays_soft_256.png") as Texture2D
	if beam_tex != null:
		var win_xs: Array[float] = [-52.0, 52.0]
		if is_home:
			if home_tier == 1 or home_tier == 2:
				win_xs = [-206.0, -128.0, 12.0, 76.0]
			elif home_tier == 3:
				win_xs = [-232.0, -136.0, 40.0]
		elif bid == &"clubhouse" or bid == &"press_center":
			win_xs = [-78.0, 72.0, 148.0, 294.0]
		elif bid == &"gol_cafe" or bid == &"bistro_cafe" or bid == &"sport_shop" or bid == &"real_estate":
			win_xs = [-76.0, 74.0, 150.0, 232.0]
		elif bid == &"corner_cafe" or bid in [&"friend_home_1", &"friend_home_2", &"friend_home_3", &"friend_home_4"]:
			win_xs = [-78.0, 150.0]
		for wx in win_xs:
			var sb := _make_light_sprite(beam_tex, add_mat, Vector2(wx + 12.0, bounds.position.y + 54.0), Color(1.0, 0.95, 0.78, 0.11), 6)
			sb.scale = Vector2(0.30, 0.32)
			host.add_child(sb)
			day_sunbeams.append(sb)

	for i in range(16):
		var dp: String = "res://assets/sprites/weather/dust_motes/dust_motes_%02d.png" % i
		if ResourceLoader.exists(dp):
			var dt: Texture2D = load(dp) as Texture2D
			if dt != null:
				dust_frames.append(dt)
	if not dust_frames.is_empty():
		var dust_x0: float = bounds.position.x
		var dust_x1: float = bounds.end.x
		if is_home:
			dust_x1 = 74.0 if home_tier == 0 else (92.0 if home_tier == 1 else (116.0 if home_tier == 2 else 108.0))
		var dust_spr := Sprite2D.new()
		dust_spr.texture = dust_frames[0] as Texture2D
		dust_spr.position = Vector2((dust_x0 + dust_x1) * 0.5, bounds.get_center().y)
		dust_spr.scale = Vector2(maxf((dust_x1 - dust_x0) / 160.0, 1.0), 0.92)
		dust_spr.modulate = Color(1.0, 0.96, 0.82, 0.16)
		dust_spr.z_as_relative = false
		dust_spr.z_index = 7
		host.add_child(dust_spr)
		host.set("_dust_sprite", dust_spr)

static func _spawn_warm_lamp_glows(
	host: Node2D,
	bid: StringName,
	add_mat: CanvasItemMaterial,
	evening_glows: Array
) -> void:
	var warm_tex: Texture2D = load("res://assets/sprites/lights/glow_lamp_128.png") as Texture2D
	if warm_tex == null:
		return
	var glow_spots: Array[Dictionary] = []
	match bid:
		&"home", &"home_apt", &"home_garden", &"home_villa":
			var ht: int = int(host.call("_get_home_tier_for_id", bid))
			if ht == 0:
				glow_spots = [
					{ "pos": Vector2(44.0, -34.0), "col": Color(0.58, 0.84, 1.0, 0.22), "sc": 0.62 },
					{ "pos": Vector2(-30.0, -34.0), "col": Color(1.0, 0.84, 0.52, 0.22), "sc": 0.72 },
					{ "pos": Vector2(98.0, -48.0), "col": Color(1.0, 0.92, 0.74, 0.24), "sc": 0.58 }
				]
			elif ht == 1:
				glow_spots = [
					{ "pos": Vector2(-132.0, -28.0), "col": Color(0.58, 0.84, 1.0, 0.22), "sc": 0.68 },
					{ "pos": Vector2(0.0, -10.0), "col": Color(1.0, 0.86, 0.54, 0.22), "sc": 0.94 },
					{ "pos": Vector2(144.0, -48.0), "col": Color(1.0, 0.92, 0.74, 0.24), "sc": 0.74 }
				]
			elif ht == 2:
				glow_spots = [
					{ "pos": Vector2(-116.0, -28.0), "col": Color(0.58, 0.84, 1.0, 0.22), "sc": 0.68 },
					{ "pos": Vector2(16.0, -10.0), "col": Color(1.0, 0.86, 0.52, 0.24), "sc": 0.96 },
					{ "pos": Vector2(170.0, -48.0), "col": Color(1.0, 0.92, 0.74, 0.24), "sc": 0.74 }
				]
			else:
				glow_spots = [
					{ "pos": Vector2(0.0, -52.0), "col": Color(1.0, 0.64, 0.26, 0.28), "sc": 1.08 },
					{ "pos": Vector2(-148.0, -36.0), "col": Color(0.58, 0.84, 1.0, 0.22), "sc": 0.72 },
					{ "pos": Vector2(177.0, -56.0), "col": Color(1.0, 0.92, 0.76, 0.25), "sc": 0.82 }
				]
		&"gol_cafe", &"bistro_cafe":
			glow_spots = [
				{ "pos": Vector2(0.0, -18.0), "col": Color(1.0, 0.86, 0.56, 0.18), "sc": 0.90 },
				{ "pos": Vector2(210.0, 12.0), "col": Color(1.0, 0.84, 0.50, 0.20), "sc": 0.80 }
			]
		&"corner_cafe":
			glow_spots = [
				{ "pos": Vector2(12.0, -44.0), "col": Color(1.0, 0.64, 0.26, 0.28), "sc": 0.95 },
				{ "pos": Vector2(180.0, -18.0), "col": Color(1.0, 0.84, 0.54, 0.18), "sc": 0.82 }
			]
		&"clubhouse", &"press_center":
			glow_spots = [
				{ "pos": Vector2(0.0, -16.0), "col": Color(0.92, 0.95, 1.0, 0.16), "sc": 0.95 },
				{ "pos": Vector2(224.0, -16.0), "col": Color(1.0, 0.94, 0.80, 0.18), "sc": 1.05 }
			]
		_:
			glow_spots = [
				{ "pos": Vector2(0.0, -18.0), "col": Color(0.95, 0.94, 0.86, 0.15), "sc": 0.95 },
				{ "pos": Vector2(194.0, -12.0), "col": Color(0.90, 0.96, 0.92, 0.15), "sc": 0.85 }
			]

	for gs in glow_spots:
		var base_col: Color = gs["col"] as Color
		var wg := _make_light_sprite(warm_tex, add_mat, gs["pos"] as Vector2, base_col, 5)
		var sc_f: float = float(gs["sc"])
		wg.scale = Vector2(sc_f, sc_f)
		wg.set_meta("base_alpha", base_col.a)
		host.add_child(wg)
		evening_glows.append(wg)

static func _make_light_sprite(
	tex: Texture2D,
	mat: CanvasItemMaterial,
	pos: Vector2,
	col: Color,
	z_ord: int
) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.material = mat
	spr.position = pos
	spr.modulate = col
	spr.z_as_relative = false
	spr.z_index = z_ord
	return spr

static func sync_time_atmosphere(host: Node2D) -> void:
	var bid: StringName = host.get("_interior_id") as StringName
	var m: int = GameState.current_time_minutes
	var is_night: bool = bool(host.call("_is_night_time"))
	var is_rain: bool = (GameState.get_today_weather() == "rain")
	if is_night != bool(host.get("_bg_is_night")):
		host.call("_load_interior_bg", bid, is_night)

	var mod: CanvasModulate = host.get("_interior_modulate") as CanvasModulate
	if mod != null:
		if bid == &"nightclub":
			mod.color = Color(0.72, 0.68, 0.88, 1.0)
		elif m < 6 * 60 or m >= 20 * 60:
			mod.color = Color(0.48, 0.52, 0.68, 1.0)
		elif m >= 18 * 60 + 30:
			var t_n: float = clampf(float(m - (18 * 60 + 30)) / 90.0, 0.0, 1.0)
			mod.color = Color(0.68, 0.66, 0.80, 1.0).lerp(Color(0.48, 0.52, 0.68, 1.0), t_n)
		elif m >= 16 * 60 + 30:
			var t_d: float = clampf(float(m - (16 * 60 + 30)) / 120.0, 0.0, 1.0)
			var day_base: Color = Color(0.92, 0.94, 0.98, 1.0) if is_rain else Color(0.98, 0.98, 1.0, 1.0)
			if t_d < 0.5:
				mod.color = day_base.lerp(Color(0.96, 0.86, 0.76, 1.0), t_d * 2.0)
			else:
				mod.color = Color(0.96, 0.86, 0.76, 1.0).lerp(Color(0.68, 0.66, 0.80, 1.0), (t_d - 0.5) * 2.0)
		else:
			mod.color = Color(0.92, 0.94, 0.98, 1.0) if is_rain else Color(0.98, 0.98, 1.0, 1.0)

	var sun_factor: float = 0.0
	if bid != &"nightclub" and not is_rain and m >= 6 * 60 and m < 18 * 60:
		sun_factor = 1.0 if m <= 16 * 60 + 30 else clampf(1.0 - float(m - (16 * 60 + 30)) / 90.0, 0.0, 1.0)

	var show_sun: bool = sun_factor > 0.02
	for sb_v in (host.get("_day_sunbeams") as Array):
		var sb: Sprite2D = sb_v as Sprite2D
		if is_instance_valid(sb):
			sb.visible = show_sun
			if show_sun:
				var warm_c: Color = Color(1.0, 0.95, 0.80, 1.0).lerp(Color(1.0, 0.74, 0.46, 1.0), 1.0 - sun_factor)
				sb.modulate = Color(warm_c.r, warm_c.g, warm_c.b, 0.11 * sun_factor)

	var dust_spr: Sprite2D = host.get("_dust_sprite") as Sprite2D
	if dust_spr != null and is_instance_valid(dust_spr):
		dust_spr.visible = show_sun
		if show_sun:
			dust_spr.modulate = Color(1.0, 0.96, 0.82, 0.16 * sun_factor)

	var lamp_mult: float = 0.45 if (m >= 6 * 60 and m < 16 * 60 + 30 and not is_rain) else (1.10 if (m >= 16 * 60 + 30 and m < 18 * 60 + 30) else 1.85)
	for eg_v in (host.get("_evening_glows") as Array):
		var eg: Sprite2D = eg_v as Sprite2D
		if is_instance_valid(eg):
			var base_a: float = float(eg.get_meta("base_alpha", 0.18))
			eg.modulate.a = clampf(base_a * lamp_mult, 0.06, 0.48)

static func configure_audio_and_steam(host: Node2D, player: TownPlayer, bid: StringName) -> void:
	player.enable_foot_dust = (bid == &"halisaha_arena")
	if bid == &"halisaha_arena":
		player.default_surface = &"grass"
	elif bid in [&"sport_shop", &"nightclub", &"clubhouse", &"hospital"]:
		player.default_surface = &"stone"
	else:
		player.default_surface = &"wood"

	if bid == &"corner_cafe" or bid == &"home_villa":
		SoundFX.set_ambience(&"fire", -16.0)
	elif GameState.get_today_weather() == "rain" and bid != &"nightclub":
		SoundFX.set_ambience(&"rain", -23.5)
	else:
		SoundFX.stop_ambience()

	var steam_sheet: String = "res://assets/sprites/vfx/smoke_smoke.png"
	if bid == &"gol_cafe":
		PixelVFX.spawn_loop(host, steam_sheet, 10, 6.5, Vector2(44.0, -48.0), Vector2(0.32, 0.32), Color(1.0, 0.97, 0.90, 0.28), 6)
		PixelVFX.spawn_loop(host, steam_sheet, 10, 5.8, Vector2(-22.0, 2.0), Vector2(0.24, 0.24), Color(1.0, 0.96, 0.88, 0.22), 6)
	elif bid == &"bistro_cafe":
		PixelVFX.spawn_loop(host, steam_sheet, 10, 6.4, Vector2(44.0, -48.0), Vector2(0.30, 0.30), Color(1.0, 0.96, 0.88, 0.28), 6)
		PixelVFX.spawn_loop(host, steam_sheet, 10, 5.6, Vector2(-10.0, -38.0), Vector2(0.28, 0.28), Color(1.0, 0.95, 0.84, 0.24), 6)
	elif bid == &"corner_cafe":
		PixelVFX.spawn_loop(host, steam_sheet, 10, 6.2, Vector2(-42.0, -38.0), Vector2(0.30, 0.30), Color(1.0, 0.96, 0.86, 0.26), 6)
		PixelVFX.spawn_loop(host, steam_sheet, 10, 7.2, Vector2(12.0, -64.0), Vector2(0.34, 0.34), Color(1.0, 0.88, 0.72, 0.24), 6)
	elif bid == &"home_villa":
		PixelVFX.spawn_loop(host, steam_sheet, 10, 7.0, Vector2(0.0, -72.0), Vector2(0.32, 0.32), Color(1.0, 0.88, 0.72, 0.22), 6)
