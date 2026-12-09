class_name TownZoneSpawner
extends RefCounted

const TRAFFIC_LIGHT_PATHS: PackedStringArray = [
	"res://assets/sprites/props/town_modern/anim/traffic_light_f1.png",
	"res://assets/sprites/props/town_modern/anim/traffic_light_f2.png",
	"res://assets/sprites/props/town_modern/anim/traffic_light_f3.png"
]
const PIGEON_LEFT_PATHS: PackedStringArray = [
	"res://assets/sprites/props/town_modern/anim/pigeon_left_f1.png",
	"res://assets/sprites/props/town_modern/anim/pigeon_left_f2.png"
]
const PIGEON_RIGHT_PATHS: PackedStringArray = [
	"res://assets/sprites/props/town_modern/anim/pigeon_right_f1.png",
	"res://assets/sprites/props/town_modern/anim/pigeon_right_f2.png"
]
const WATER_DUCK_TEX_PATH: String = "res://assets/sprites/props/meins_export/sprite_0009.png"
const ANIMAL_SHADOW_PATH: String = "res://assets/sprites/animals/shadow_small.png"

# Kasaba bolge binalari, canli cevre proplari, tabelalar, hayvanlar, NPC'ler, siviller ve arka sokak sahne kurucusu
static func build_zone_buildings_and_doors(host: Variant) -> void:
	host._zone_markers.clear()
	host._door_spawn_points.clear()

	# 1. Etkilesimli binalar (tumu dogru guney cephe kapili)
	for bd_v in (host._zone_spec.get("buildings", []) as Array):
		var bd: Dictionary = bd_v as Dictionary
		host._place_building(
			bd["id"] as StringName,
			str(bd["title"]),
			str(bd["tex"]),
			bd["pos"] as Vector2,
			bd["col_size"] as Vector2,
			bd["door_pos"] as Vector2,
			bd["spawn_pos"] as Vector2,
			str(bd["prompt"])
		)
		var bid_ext: StringName = bd["id"] as StringName
		if bid_ext == &"hospital":
			var bpos_h: Vector2 = bd["pos"] as Vector2
			var h_bg := ColorRect.new()
			h_bg.position = bpos_h + Vector2(-9.0, -14.0)
			h_bg.size = Vector2(18.0, 14.0)
			h_bg.color = Color(0.95, 0.97, 1.0, 0.95)
			h_bg.z_index = 4
			host.buildings_root.add_child(h_bg)
			var hc_v := ColorRect.new()
			hc_v.position = Vector2(7.0, 2.0)
			hc_v.size = Vector2(4.0, 10.0)
			hc_v.color = Color(0.90, 0.16, 0.20, 1.0)
			h_bg.add_child(hc_v)
			var hc_h := ColorRect.new()
			hc_h.position = Vector2(4.0, 5.0)
			hc_h.size = Vector2(10.0, 4.0)
			hc_h.color = Color(0.90, 0.16, 0.20, 1.0)
			h_bg.add_child(hc_h)
		elif bid_ext == &"halisaha_arena":
			var bpos_a: Vector2 = bd["pos"] as Vector2
			var b_tex_p: String = str(bd["tex"])
			var b_tex: Texture2D = load(b_tex_p) as Texture2D if ResourceLoader.exists(b_tex_p) else null
			var bh_a: float = float(b_tex.get_height()) if b_tex != null else 80.0
			var sign_center := Vector2(bpos_a.x + 6.0, bpos_a.y - bh_a * 0.5 + 34.0)
			var sign_root := Node2D.new()
			sign_root.name = "HalisahaSign"
			sign_root.position = sign_center
			sign_root.z_index = 4
			host.buildings_root.add_child(sign_root)
			if ResourceLoader.exists("res://assets/sprites/props/halisaha_sign.png"):
				var sign_spr := Sprite2D.new()
				sign_spr.texture = load("res://assets/sprites/props/halisaha_sign.png") as Texture2D
				sign_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				sign_root.add_child(sign_spr)
			var a_lbl := Label.new()
			a_lbl.text = "HALISAHA"
			a_lbl.position = Vector2(-26.0, -8.5)
			a_lbl.size = Vector2(52.0, 12.0)
			a_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			a_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			a_lbl.add_theme_font_size_override("font_size", 6)
			a_lbl.add_theme_color_override("font_color", Color(0.93, 1.0, 0.76, 1.0))
			a_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.13, 0.07, 1.0))
			a_lbl.add_theme_constant_override("outline_size", 2)
			sign_root.add_child(a_lbl)

	# 2. Sehir haritalarinda arka plan apartman / rezidans bloklari
	for db_v in (host._zone_spec.get("decor_buildings", []) as Array):
		var db: Dictionary = db_v as Dictionary
		var tex_p: String = str(db["tex"])
		if not ResourceLoader.exists(tex_p):
			continue
		var tex: Texture2D = load(tex_p) as Texture2D
		var bw: float = float(tex.get_width()) if tex != null else 96.0
		var bh: float = float(tex.get_height()) if tex != null else 96.0
		var cpos: Vector2 = db["pos"] as Vector2
		var base_pos := Vector2(cpos.x, cpos.y + bh * 0.5)
		var body := StaticBody2D.new()
		body.position = base_pos
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.offset = Vector2(0.0, -bh * 0.5)
		body.add_child(spr)
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = db["col_size"] as Vector2
		col.shape = sh
		col.position = Vector2(0.0, -bh * 0.5)
		body.add_child(col)
		host.buildings_root.add_child(body)
		if host._world_shadow != null:
			host._world_shadow.add_building(base_pos, bw, bh)

	# 3. Otobus / Stadyum Ekspres Duragi (club_campus bolgesinde)
	var bus_d: Dictionary = host._zone_spec.get("bus_stop", {}) as Dictionary
	if not bus_d.is_empty():
		var shelter_tex: Texture2D = load("res://assets/sprites/props/bus_stop.png") as Texture2D
		var s_pos: Vector2 = bus_d["shelter_pos"] as Vector2
		var shelter_body := StaticBody2D.new()
		shelter_body.position = s_pos + Vector2(0.0, 14.0)
		var shelter_spr := Sprite2D.new()
		shelter_spr.texture = shelter_tex
		shelter_spr.offset = Vector2(0.0, -14.0)
		shelter_body.add_child(shelter_spr)
		var shelter_col := CollisionShape2D.new()
		var shelter_sh := RectangleShape2D.new()
		shelter_sh.size = Vector2(32.0, 12.0)
		shelter_col.shape = shelter_sh
		shelter_col.position = Vector2(0.0, -10.0)
		shelter_body.add_child(shelter_col)
		host.buildings_root.add_child(shelter_body)
		if host._world_shadow != null and shelter_tex != null:
			host._world_shadow.add_silhouette(shelter_tex, s_pos + Vector2(0.0, 14.0), 18.0, 5.0, 0.85)

		var b_pos: Vector2 = bus_d["bus_pos"] as Vector2
		var bus_tex: Texture2D = load("res://assets/sprites/props/bus_vehicle.png") as Texture2D
		var bus_body := StaticBody2D.new()
		bus_body.position = b_pos + Vector2(0.0, 10.0)
		var bus_spr := Sprite2D.new()
		bus_spr.texture = bus_tex
		bus_spr.offset = Vector2(0.0, -10.0)
		bus_body.add_child(bus_spr)
		var bus_col := CollisionShape2D.new()
		var bus_sh := RectangleShape2D.new()
		bus_sh.size = Vector2(58.0, 24.0)
		bus_col.shape = bus_sh
		bus_col.position = Vector2(0.0, -10.0)
		bus_body.add_child(bus_col)
		host.buildings_root.add_child(bus_body)
		if host._world_shadow != null and bus_tex != null:
			host._world_shadow.add_silhouette(bus_tex, b_pos + Vector2(0.0, 15.0), 30.0, 5.5, 1.05)

		host._register_zone(&"bus_stop", bus_d["zone_pos"] as Vector2, 30.0, "[E] Otobus Duragi (Stadyum / Antrenman Tesisleri)")
		host._door_spawn_points[&"bus_stop"] = bus_d["spawn_pos"] as Vector2

	# 4. Ozel dis mekan noktalari
	for sz_v in (host._zone_spec.get("special_zones", []) as Array):
		var sz: Dictionary = sz_v as Dictionary
		var zid: StringName = sz["id"] as StringName
		host._register_zone(zid, sz["pos"] as Vector2, float(sz["radius"]), str(sz["prompt"]))

	# 4b. Sahildeki Kayip Cuzdan fiziksel harita ogesi (Hafta 5+)
	if GameState.current_zone_id == &"waterfront" and QuestDirector.has_available_trigger_at("waterfront_wallet"):
		var w_pos := Vector2(56.0, 26.0)
		var wallet_node := Node2D.new()
		wallet_node.position = w_pos
		wallet_node.z_index = 2
		var w_glow := ColorRect.new()
		w_glow.position = Vector2(-6.0, -4.0)
		w_glow.size = Vector2(12.0, 8.0)
		w_glow.color = Color(1.0, 0.88, 0.32, 0.42)
		wallet_node.add_child(w_glow)
		var w_body := ColorRect.new()
		w_body.position = Vector2(-4.0, -3.0)
		w_body.size = Vector2(8.0, 6.0)
		w_body.color = Color(0.46, 0.26, 0.14, 1.0)
		wallet_node.add_child(w_body)
		var w_clasp := ColorRect.new()
		w_clasp.position = Vector2(1.0, -1.0)
		w_clasp.size = Vector2(2.0, 2.0)
		w_clasp.color = Color(0.98, 0.84, 0.34, 1.0)
		wallet_node.add_child(w_clasp)
		host.buildings_root.add_child(wallet_node)
		host._wallet_pickup_node = wallet_node
		host._register_zone(&"waterfront_wallet", w_pos, 26.0, "[E] Yerdeki Kayip Cuzdani Incele [!]")

	# 5. Giris/cikis spawn sozlugu
	var sp_dict: Dictionary = host._zone_spec.get("spawns", {}) as Dictionary
	for k in sp_dict.keys():
		host._door_spawn_points[k] = sp_dict[k]

static func spawn_living_zone_props(host: Variant) -> void:
	# 1. Animasyonlu Meydan Cesmesi
	host._fountain_frames.clear()
	host._fountain_sprite = null
	if bool(host._zone_spec.get("has_fountain", false)):
		for i in range(1, 4):
			var fp: String = "res://assets/sprites/props/fountain_f%d.png" % i
			if ResourceLoader.exists(fp):
				host._fountain_frames.append(load(fp) as Texture2D)
		if not host._fountain_frames.is_empty():
			var f_pos: Vector2 = host._zone_spec["fountain_pos"] as Vector2
			var f_body := StaticBody2D.new()
			f_body.position = f_pos + Vector2(0.0, 8.0)
			var fspr := Sprite2D.new()
			fspr.texture = host._fountain_frames[0]
			fspr.offset = Vector2(0.0, -8.0)
			f_body.add_child(fspr)
			host._fountain_sprite = fspr
			var f_col := CollisionShape2D.new()
			var f_sh := RectangleShape2D.new()
			f_sh.size = Vector2(24.0, 20.0)
			f_col.shape = f_sh
			f_col.position = Vector2(0.0, -8.0)
			f_body.add_child(f_col)
			host.buildings_root.add_child(f_body)
			if host._world_shadow != null:
				host._world_shadow.add_silhouette(host._fountain_frames[0], f_pos + Vector2(0.0, 15.0), 16.0, 5.0, 1.05)

	# 2. Tam boy park banklari
	if ResourceLoader.exists("res://assets/sprites/props/park_bench.png"):
		var bench_tex: Texture2D = load("res://assets/sprites/props/park_bench.png") as Texture2D
		var bench_sh := RectangleShape2D.new()
		bench_sh.size = Vector2(28.0, 10.0)
		for bpos_v in (host._zone_spec.get("benches", []) as Array):
			var bpos: Vector2 = bpos_v as Vector2
			var b_body := StaticBody2D.new()
			b_body.position = bpos + Vector2(0.0, 4.0)
			var b_spr := Sprite2D.new()
			b_spr.texture = bench_tex
			b_spr.offset = Vector2(0.0, -4.0)
			b_body.add_child(b_spr)
			var b_col := CollisionShape2D.new()
			b_col.shape = bench_sh
			b_col.position = Vector2(0.0, -4.0)
			b_body.add_child(b_col)
			host.buildings_root.add_child(b_body)
			if host._world_shadow != null and bench_tex != null:
				host._world_shadow.add_silhouette(bench_tex, bpos + Vector2(0.0, 5.0), 16.5, 4.0, 2.15, 3.5)

	# 3. Ekstra cevre proplari (statik, ince taban carpisma, su/zemin ustu carpisma-siz dekor destegi)
	for ep_v in (host._zone_spec.get("extra_props", []) as Array):
		var ep: Dictionary = ep_v as Dictionary
		var tp: String = str(ep["tex"])
		if not ResourceLoader.exists(tp):
			continue
		var p_tex: Texture2D = load(tp) as Texture2D
		if p_tex == null:
			continue
		var p_pos: Vector2 = ep["pos"] as Vector2
		var p_scale: Vector2 = ep.get("scale", Vector2.ONE) as Vector2
		var pw: float = float(p_tex.get_width()) * p_scale.x
		var ph: float = float(p_tex.get_height()) * p_scale.y
		var cs: Vector2 = ep.get("col_size", Vector2.ZERO) as Vector2
		var no_shadow: bool = bool(ep.get("no_shadow", false))
		var foot_col: bool = bool(ep.get("foot_col", false))
		var has_z: bool = ep.has("z_index")

		if cs.x <= 0.0 or cs.y <= 0.0:
			var d_spr := Sprite2D.new()
			d_spr.texture = p_tex
			d_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			d_spr.position = p_pos
			d_spr.scale = p_scale
			if has_z:
				d_spr.z_as_relative = false
				d_spr.z_index = int(ep["z_index"])
			host.buildings_root.add_child(d_spr)
			if not no_shadow and host._world_shadow != null:
				var low_stretch_d: float = 2.0 if ph <= 20.0 else 1.2
				host._world_shadow.add_silhouette(p_tex, p_pos + Vector2(0.0, ph * 0.36), clampf(pw * 0.48, 6.0, 16.5), 4.0, low_stretch_d, 3.0)
			continue

		var p_body := StaticBody2D.new()
		var p_spr := Sprite2D.new()
		p_spr.texture = p_tex
		p_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p_spr.scale = p_scale
		var p_col := CollisionShape2D.new()
		var p_sh := RectangleShape2D.new()
		p_sh.size = cs
		p_col.shape = p_sh

		if foot_col:
			p_body.position = p_pos + Vector2(0.0, 4.0)
			p_spr.offset = Vector2(0.0, -float(p_tex.get_height()) * 0.5 + 2.0)
			p_col.position = Vector2(0.0, -2.0)
		else:
			p_body.position = p_pos + Vector2(0.0, ph * 0.35)
			p_spr.offset = Vector2(0.0, -float(p_tex.get_height()) * 0.35)
			p_col.position = Vector2(0.0, -ph * 0.35)

		if has_z:
			p_body.z_as_relative = false
			p_body.z_index = int(ep["z_index"])
		p_body.add_child(p_spr)
		p_body.add_child(p_col)
		host.buildings_root.add_child(p_body)

		if not no_shadow and host._world_shadow != null:
			if foot_col:
				host._world_shadow.add_silhouette(p_tex, p_pos + Vector2(0.0, 5.0), 4.5, 2.0, 1.05)
			else:
				var low_stretch: float = 2.0 if ph <= 20.0 else 1.2
				host._world_shadow.add_silhouette(p_tex, p_pos + Vector2(0.0, ph * 0.36), clampf(pw * 0.48, 6.0, 16.5), 4.0, low_stretch, 3.0)

	# 4. Evin onundeki kirmizi spor araba (residential)
	if bool(host._zone_spec.get("has_car_spot", false)) and GameState.has_item(&"sport_coupe") and ResourceLoader.exists("res://assets/sprites/props/car_red_right.png"):
		var cpos: Vector2 = host._zone_spec["car_spot"] as Vector2
		var car_tex: Texture2D = load("res://assets/sprites/props/car_red_right.png") as Texture2D
		var car_body := StaticBody2D.new()
		car_body.position = cpos + Vector2(0.0, 4.0)
		var car_spr := Sprite2D.new()
		car_spr.texture = car_tex
		car_spr.offset = Vector2(0.0, -4.0)
		car_body.add_child(car_spr)
		var car_col := CollisionShape2D.new()
		var car_sh := RectangleShape2D.new()
		car_sh.size = Vector2(28.0, 12.0)
		car_col.shape = car_sh
		car_col.position = Vector2(0.0, -4.0)
		car_body.add_child(car_col)
		host.buildings_root.add_child(car_body)
		if host._world_shadow != null and car_tex != null:
			host._world_shadow.add_silhouette(car_tex, cpos + Vector2(0.0, 6.0), 17.0, 4.5, 1.95, 3.0)

	# 5. Gece/Gunduz Sokak Lambalari + Yumusak 2D Isiklar + Kapi Isiklari + Neon Pariltilar
	host._lamp_day_tex = load("res://assets/sprites/props/street_lamp_day.png") as Texture2D
	host._lamp_night_tex = load("res://assets/sprites/props/street_lamp_night.png") as Texture2D
	host._lamp_sprites.clear()
	host._lamp_lights.clear()
	host._door_lights.clear()
	host._lamp_glows.clear()
	host._night_neon_glows.clear()

	var light_tex: Texture2D = load("res://assets/sprites/lights/radial_soft_128.png") as Texture2D
	var halo_tex: Texture2D = load("res://assets/sprites/lights/radial_halo_64.png") as Texture2D
	var pool_tex: Texture2D = load("res://assets/sprites/lights/pool_128x64.png") as Texture2D

	var halo_mat := CanvasItemMaterial.new()
	halo_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	halo_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var lamp_sh := RectangleShape2D.new()
	lamp_sh.size = Vector2(8.0, 7.0)
	for lpos_v in (host._zone_spec.get("lamps", []) as Array):
		var lpos: Vector2 = lpos_v as Vector2
		var l_body := StaticBody2D.new()
		l_body.position = lpos + Vector2(0.0, 4.0)
		var ls := Sprite2D.new()
		ls.offset = Vector2(0.0, -14.0)
		l_body.add_child(ls)
		var l_col := CollisionShape2D.new()
		l_col.shape = lamp_sh
		l_col.position = Vector2(0.0, -2.0)
		l_body.add_child(l_col)
		host.buildings_root.add_child(l_body)
		host._lamp_sprites.append(ls)
		if host._world_shadow != null and host._lamp_day_tex != null:
			host._world_shadow.add_silhouette(host._lamp_day_tex, lpos + Vector2(0.0, 5.0), 4.5, 2.0, 1.05)

		var pl := PointLight2D.new()
		pl.texture = light_tex
		pl.position = Vector2(2.0, -8.0)
		pl.color = Color(1.0, 0.86, 0.54, 1.0)
		pl.energy = 0.85
		pl.texture_scale = 1.15
		pl.blend_mode = Light2D.BLEND_MODE_ADD
		pl.enabled = false
		ls.add_child(pl)
		host._lamp_lights.append(pl)

		var gl := Sprite2D.new()
		gl.texture = halo_tex
		gl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		gl.material = halo_mat
		gl.position = Vector2(2.0, -24.0)
		gl.scale = Vector2(0.42, 0.42)
		gl.modulate = Color(1.0, 0.90, 0.56, 0.36)
		gl.z_index = 6
		gl.visible = false
		ls.add_child(gl)
		host._lamp_glows.append(gl)

	if pool_tex != null:
		for bd_v in (host._zone_spec.get("buildings", []) as Array):
			var bd: Dictionary = bd_v as Dictionary
			var bid: StringName = bd["id"] as StringName
			var dpl := PointLight2D.new()
			dpl.texture = pool_tex
			dpl.position = bd["door_pos"] as Vector2
			dpl.color = Color(1.0, 0.36, 0.78, 1.0) if bid == &"nightclub" else Color(1.0, 0.85, 0.56, 1.0)
			dpl.energy = 0.58 if bid == &"nightclub" else 0.46
			dpl.texture_scale = 0.62
			dpl.blend_mode = Light2D.BLEND_MODE_ADD
			dpl.enabled = false
			host.buildings_root.add_child(dpl)
			host._door_lights.append(dpl)

	for ng_v in (host._zone_spec.get("neon_glows", []) as Array):
		var nd: Dictionary = ng_v as Dictionary
		var np: String = str(nd["tex"])
		if not ResourceLoader.exists(np):
			continue
		var ng := Sprite2D.new()
		ng.texture = load(np) as Texture2D
		ng.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ng.material = halo_mat
		ng.position = nd["pos"] as Vector2
		ng.scale = Vector2(0.65, 0.55)
		ng.modulate = nd["col"] as Color
		ng.z_index = 6
		ng.visible = false
		host.buildings_root.add_child(ng)
		host._night_neon_glows.append(ng)

	# 5b. Animasyonlu Sehir Trafik Isiklari (Yalnizca is_city haritalarinda)
	host._traffic_lights.clear()
	var tl_specs: Array = host._zone_spec.get("traffic_lights", []) as Array
	if not tl_specs.is_empty():
		var tl_frames: Array[Texture2D] = []
		for tp_s in TRAFFIC_LIGHT_PATHS:
			if ResourceLoader.exists(tp_s):
				var t_loaded: Texture2D = load(tp_s) as Texture2D
				if t_loaded != null:
					tl_frames.append(t_loaded)
		if tl_frames.size() >= 3:
			var tl_sh := RectangleShape2D.new()
			tl_sh.size = Vector2(6.0, 5.0)
			for tl_v in tl_specs:
				var tld: Dictionary = tl_v as Dictionary
				var tpos: Vector2 = tld["pos"] as Vector2
				var phase: float = float(tld.get("phase", 0.0))
				var info: Dictionary = get_traffic_light_phase_info(phase)
				var f_idx: int = int(info["index"])

				var tl_body := StaticBody2D.new()
				tl_body.position = tpos + Vector2(0.0, 4.0)
				var tl_spr := Sprite2D.new()
				tl_spr.texture = tl_frames[f_idx]
				tl_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tl_spr.offset = Vector2(0.0, -14.0)
				tl_body.add_child(tl_spr)

				var tl_col := CollisionShape2D.new()
				tl_col.shape = tl_sh
				tl_col.position = Vector2(0.0, -2.0)
				tl_body.add_child(tl_col)

				var tl_halo: Sprite2D = null
				if halo_tex != null:
					tl_halo = Sprite2D.new()
					tl_halo.texture = halo_tex
					tl_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
					tl_halo.material = halo_mat
					tl_halo.position = Vector2(0.0, float(info["halo_y"]))
					tl_halo.scale = Vector2(0.46, 0.46)
					tl_halo.modulate = info["color"] as Color
					tl_halo.z_index = 6
					tl_halo.visible = false
					tl_spr.add_child(tl_halo)

				var tl_light: PointLight2D = null
				if light_tex != null:
					tl_light = PointLight2D.new()
					tl_light.texture = light_tex
					tl_light.position = Vector2(0.0, float(info["halo_y"]) + 4.0)
					var lc: Color = info["color"] as Color
					tl_light.color = Color(lc.r, lc.g, lc.b, 1.0)
					tl_light.energy = 0.52
					tl_light.texture_scale = 0.44
					tl_light.blend_mode = Light2D.BLEND_MODE_ADD
					tl_light.enabled = false
					tl_spr.add_child(tl_light)

				host.buildings_root.add_child(tl_body)
				if host._world_shadow != null:
					host._world_shadow.add_silhouette(tl_frames[0], tpos + Vector2(0.0, 5.0), 4.5, 2.0, 1.05)

				host._traffic_lights.append({
					"sprite": tl_spr,
					"halo": tl_halo,
					"light": tl_light,
					"frames": tl_frames,
					"t": phase,
					"last_idx": f_idx
				})

	# 5c. Yuzen Meins Piksel Ordekleri (beach / river / marina)
	host._water_ducks.clear()
	var duck_specs: Array = host._zone_spec.get("water_ducks", []) as Array
	if not duck_specs.is_empty() and ResourceLoader.exists(WATER_DUCK_TEX_PATH):
		var duck_tex: Texture2D = load(WATER_DUCK_TEX_PATH) as Texture2D
		if duck_tex != null:
			for wd_v in duck_specs:
				var wd: Dictionary = wd_v as Dictionary
				var dpos: Vector2 = wd["pos"] as Vector2
				var dir_x: float = float(wd.get("dir", 1.0))
				var sc_f: float = float(wd.get("scale", 0.62))

				var d_root := Node2D.new()
				d_root.position = dpos
				d_root.z_as_relative = false
				d_root.z_index = -4

				var ripple := Polygon2D.new()
				var r_pts := PackedVector2Array()
				for ri in 12:
					var ang: float = TAU * float(ri) / 12.0
					r_pts.append(Vector2(cos(ang) * 7.5, sin(ang) * 2.6))
				ripple.polygon = r_pts
				ripple.position = Vector2(0.0, 5.0)
				ripple.color = Color(0.84, 0.96, 1.0, 0.34)
				d_root.add_child(ripple)

				var d_spr := Sprite2D.new()
				d_spr.texture = duck_tex
				d_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				d_spr.scale = Vector2(sc_f, sc_f)
				d_spr.flip_h = (dir_x > 0.0)
				d_root.add_child(d_spr)

				host.buildings_root.add_child(d_root)
				host._water_ducks.append({
					"root": d_root,
					"sprite": d_spr,
					"ripple": ripple,
					"base_y": dpos.y,
					"min_x": float(wd.get("min_x", dpos.x - 32.0)),
					"max_x": float(wd.get("max_x", dpos.x + 32.0)),
					"speed": float(wd.get("speed", 10.5)),
					"dir": dir_x,
					"t": randf_range(0.0, TAU)
				})

	host._sync_daylight_color()

static func spawn_exit_signposts(host: Variant) -> void:
	host._exit_badges.clear()
	var sign_tex: Texture2D = load("res://assets/sprites/props/signpost.png") as Texture2D if ResourceLoader.exists("res://assets/sprites/props/signpost.png") else null
	var sign_sh := RectangleShape2D.new()
	sign_sh.size = Vector2(8.0, 6.0)
	for ex in host._zone_exits:
		var spos: Vector2 = ex["sign_pos"] as Vector2
		if sign_tex != null:
			var s_body := StaticBody2D.new()
			s_body.position = spos + Vector2(0.0, 5.0)
			var spr := Sprite2D.new()
			spr.texture = sign_tex
			spr.offset = Vector2(0.0, -5.0)
			s_body.add_child(spr)
			var s_col := CollisionShape2D.new()
			s_col.shape = sign_sh
			s_col.position = Vector2(0.0, -1.0)
			s_body.add_child(s_col)
			host.buildings_root.add_child(s_body)
			if host._world_shadow != null:
				host._world_shadow.add_silhouette(sign_tex, spos + Vector2(0.0, 6.0), 4.5, 2.0, 0.95)

		var board := PanelContainer.new()
		board.name = "SignBoard"
		board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.z_as_relative = false
		board.z_index = 12
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.58, 0.41, 0.23, 0.98)
		sb.border_color = Color(0.18, 0.11, 0.06, 1.0)
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 2
		sb.set_corner_radius_all(0)
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		board.add_theme_stylebox_override("panel", sb)

		var lbl := Label.new()
		lbl.text = str(ex["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.08, 0.04, 1.0))
		lbl.add_theme_constant_override("outline_size", 1)
		board.add_child(lbl)
		host.buildings_root.add_child(board)

		# Ahsap levha boyutunu metne gore hesaplayip dogrudan tabela direginin basina ortala
		var board_sz: Vector2 = board.get_combined_minimum_size()
		board.size = board_sz
		board.position = spos + Vector2(-roundf(board_sz.x * 0.5), -roundf(board_sz.y * 0.5) - 3.0)

		host._ensure_marker_textures()
		var q_badge: Sprite2D = host._create_world_marker(host._marker_quest_tex, spos + Vector2(0.0, -18.0), 13)
		host.buildings_root.add_child(q_badge)

		host._exit_badges.append({
			"badge": q_badge,
			"base_y": q_badge.position.y,
			"watch_zones": ex.get("watch_zones", [])
		})

static func spawn_zone_animals(host: Variant) -> void:
	host._spawned_animals.clear()
	for d_v in (host._zone_spec.get("animals", []) as Array):
		var d: Dictionary = d_v as Dictionary
		var a := TownAnimal.new()
		host.npcs_root.add_child(a)
		a.setup(str(d["name"]), d["species"] as StringName, str(d["sheet"]), d["pos"] as Vector2, float(d["rad"]))
		host._spawned_animals.append(a)

	# Canli Meydan Guvercin Mini-Surusu (pigeon_left/right_f1..2)
	host._ambient_pigeons.clear()
	var pg_specs: Array = host._zone_spec.get("pigeons", []) as Array
	if pg_specs.is_empty():
		return
	var left_frames: Array[Texture2D] = []
	var right_frames: Array[Texture2D] = []
	for lp in PIGEON_LEFT_PATHS:
		if ResourceLoader.exists(lp):
			var lt: Texture2D = load(lp) as Texture2D
			if lt != null:
				left_frames.append(lt)
	for rp in PIGEON_RIGHT_PATHS:
		if ResourceLoader.exists(rp):
			var rt: Texture2D = load(rp) as Texture2D
			if rt != null:
				right_frames.append(rt)
	if left_frames.size() < 2 or right_frames.size() < 2:
		return
	var sh_tex: Texture2D = load(ANIMAL_SHADOW_PATH) as Texture2D if ResourceLoader.exists(ANIMAL_SHADOW_PATH) else null
	for idx in range(pg_specs.size()):
		var pg: Dictionary = pg_specs[idx] as Dictionary
		var ppos: Vector2 = pg["pos"] as Vector2
		var fr: bool = bool(pg.get("facing_right", (idx % 2) == 0))
		var p_root := Node2D.new()
		p_root.position = ppos
		host.npcs_root.add_child(p_root)

		var p_shadow: Sprite2D = null
		if sh_tex != null:
			p_shadow = Sprite2D.new()
			p_shadow.texture = sh_tex
			p_shadow.position = Vector2(0.0, 2.0)
			p_shadow.modulate = Color(1.0, 1.0, 1.0, 0.48)
			p_root.add_child(p_shadow)

		var p_spr := Sprite2D.new()
		p_spr.texture = right_frames[0] if fr else left_frames[0]
		p_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p_spr.offset = Vector2(0.0, -5.0)
		p_root.add_child(p_spr)

		host._ambient_pigeons.append({
			"root": p_root,
			"sprite": p_spr,
			"shadow": p_shadow,
			"left_frames": left_frames,
			"right_frames": right_frames,
			"home_pos": ppos,
			"rad": float(pg.get("rad", 14.0)),
			"facing_right": fr,
			"state": "peck" if (idx % 2 == 0) else "idle",
			"state_t": randf_range(0.9, 2.2),
			"anim_t": float(idx) * 0.65,
			"move_dir": Vector2.ZERO,
			"alt": 0.0,
			"flight_target": ppos,
			"returning": false
		})

static func get_traffic_light_phase_info(cycle_t: float) -> Dictionary:
	const PERIOD: float = 10.6
	var t_mod: float = fposmod(cycle_t, PERIOD)
	if t_mod < 4.5:
		return { "index": 0, "color": Color(1.0, 0.28, 0.22, 0.62), "halo_y": -24.0 }
	if t_mod < 9.0:
		return { "index": 1, "color": Color(0.24, 1.0, 0.48, 0.60), "halo_y": -16.0 }
	return { "index": 2, "color": Color(1.0, 0.85, 0.22, 0.62), "halo_y": -20.0 }

static func sync_night_prop_lights(host: Variant, is_night: bool) -> void:
	for tl_v in (host._traffic_lights as Array):
		var tl: Dictionary = tl_v as Dictionary
		var info: Dictionary = get_traffic_light_phase_info(float(tl.get("t", 0.0)))
		var base_col: Color = info["color"] as Color
		var halo: Sprite2D = tl.get("halo") as Sprite2D
		if halo != null and is_instance_valid(halo):
			halo.visible = is_night
			halo.position.y = float(info["halo_y"])
			halo.modulate = base_col
		var tl_light: PointLight2D = tl.get("light") as PointLight2D
		if tl_light != null and is_instance_valid(tl_light):
			tl_light.enabled = is_night
			tl_light.position.y = float(info["halo_y"]) + 4.0
			tl_light.color = Color(base_col.r, base_col.g, base_col.b, 1.0)

static func update_living_props(host: Variant, delta: float) -> void:
	var is_night: bool = (GameState.current_time_minutes >= 19 * 60 + 30)

	# 1. Trafik isiklari (Kirmizi -> Yesil -> Sari + gece renkli halo & PointLight2D)
	for tl_v in (host._traffic_lights as Array):
		var tl: Dictionary = tl_v as Dictionary
		var spr: Sprite2D = tl.get("sprite") as Sprite2D
		if spr == null or not is_instance_valid(spr):
			continue
		var nt: float = float(tl["t"]) + delta
		tl["t"] = nt
		var info: Dictionary = get_traffic_light_phase_info(nt)
		var f_idx: int = int(info["index"])
		var base_col: Color = info["color"] as Color
		var frames: Array = tl["frames"] as Array
		if f_idx != int(tl["last_idx"]) and f_idx < frames.size():
			tl["last_idx"] = f_idx
			spr.texture = frames[f_idx] as Texture2D
		var halo: Sprite2D = tl.get("halo") as Sprite2D
		if halo != null and is_instance_valid(halo):
			halo.visible = is_night
			if is_night:
				halo.position.y = float(info["halo_y"])
				halo.modulate = Color(base_col.r, base_col.g, base_col.b, base_col.a + sin(nt * 3.4) * 0.06)
		var tl_light: PointLight2D = tl.get("light") as PointLight2D
		if tl_light != null and is_instance_valid(tl_light):
			tl_light.enabled = is_night
			if is_night:
				tl_light.position.y = float(info["halo_y"]) + 4.0
				tl_light.color = Color(base_col.r, base_col.g, base_col.b, 1.0)
				tl_light.energy = 0.50 + sin(nt * 3.4) * 0.05

	# 2. Suda suzulen Meins piksel ordekleri
	for wd_v in (host._water_ducks as Array):
		var wd: Dictionary = wd_v as Dictionary
		var d_root: Node2D = wd.get("root") as Node2D
		var d_spr: Sprite2D = wd.get("sprite") as Sprite2D
		if d_root == null or not is_instance_valid(d_root) or d_spr == null or not is_instance_valid(d_spr):
			continue
		var dt_acc: float = float(wd["t"]) + delta
		wd["t"] = dt_acc
		var dir_x: float = float(wd["dir"])
		var nx: float = d_root.position.x + dir_x * float(wd["speed"]) * delta
		if nx >= float(wd["max_x"]):
			nx = float(wd["max_x"])
			dir_x = -1.0
		elif nx <= float(wd["min_x"]):
			nx = float(wd["min_x"])
			dir_x = 1.0
		wd["dir"] = dir_x
		d_spr.flip_h = (dir_x > 0.0)
		d_root.position.x = nx
		d_root.position.y = float(wd["base_y"]) + sin(dt_acc * 2.4) * 1.15
		var ripple: Polygon2D = wd.get("ripple") as Polygon2D
		if ripple != null and is_instance_valid(ripple):
			var rsc: float = 0.92 + 0.14 * (0.5 + 0.5 * sin(dt_acc * 3.1))
			ripple.scale = Vector2(rsc, rsc)

	# 3. Canli meydan guvercin surusu (gagala + kisa gezinti + yaklasinca pir diye havalanip don)
	var has_player: bool = (host.player != null and is_instance_valid(host.player) and not CutsceneDirector.is_playing())
	var p_world: Vector2 = (host.player as Node2D).global_position if has_player else Vector2(9999.0, 9999.0)
	var bounds: Rect2 = WorldZoneBuilder.ZONE_RECT.grow(-18.0)

	for pg_v in (host._ambient_pigeons as Array):
		var pg: Dictionary = pg_v as Dictionary
		var root_n: Node2D = pg.get("root") as Node2D
		var spr_n: Sprite2D = pg.get("sprite") as Sprite2D
		if root_n == null or not is_instance_valid(root_n) or spr_n == null or not is_instance_valid(spr_n):
			continue
		var sh_n: Sprite2D = pg.get("shadow") as Sprite2D
		var state: String = str(pg["state"])
		var home_pos: Vector2 = pg["home_pos"] as Vector2
		pg["anim_t"] = float(pg["anim_t"]) + delta
		var anim_t: float = float(pg["anim_t"])

		if state != "flight" and has_player and root_n.global_position.distance_to(p_world) < 30.0:
			state = "flight"
			pg["state"] = state
			pg["returning"] = false
			var away: Vector2 = (root_n.global_position - p_world).normalized()
			if away.length_squared() < 0.05:
				away = Vector2(1.0, -0.5).normalized()
			var tgt: Vector2 = home_pos + away * 54.0
			tgt.x = clampf(tgt.x, bounds.position.x, bounds.end.x)
			tgt.y = clampf(tgt.y, bounds.position.y, bounds.end.y)
			pg["flight_target"] = tgt
			pg["move_dir"] = away
			pg["facing_right"] = (away.x >= 0.0)
			pg["state_t"] = 2.1

		if state == "flight":
			var alt: float = float(pg["alt"])
			if not bool(pg["returning"]):
				alt = move_toward(alt, 24.0, 54.0 * delta)
				var diff: Vector2 = (pg["flight_target"] as Vector2) - root_n.position
				if diff.length() > 3.5:
					var mdir: Vector2 = diff.normalized()
					root_n.position += mdir * 66.0 * delta
					pg["facing_right"] = (mdir.x >= 0.0)
				pg["state_t"] = float(pg["state_t"]) - delta
				if float(pg["state_t"]) <= 0.0:
					if not has_player or p_world.distance_to(home_pos) >= 52.0:
						pg["returning"] = true
					else:
						pg["state_t"] = 1.0
			else:
				var back: Vector2 = home_pos - root_n.position
				var dist: float = back.length()
				if dist > 3.5:
					var bdir: Vector2 = back / dist
					root_n.position += bdir * 52.0 * delta
					pg["facing_right"] = (bdir.x >= 0.0)
					alt = lerpf(0.0, 24.0, clampf(dist / 48.0, 0.0, 1.0))
				else:
					root_n.position = home_pos
					alt = 0.0
					state = "peck"
					pg["state"] = state
					pg["state_t"] = randf_range(1.2, 2.4)
			pg["alt"] = alt
			spr_n.position.y = -alt
			if sh_n != null and is_instance_valid(sh_n):
				var sc_sh: float = clampf(1.0 - alt / 40.0, 0.35, 1.0)
				sh_n.scale = Vector2(sc_sh, sc_sh)
				sh_n.modulate.a = 0.48 * sc_sh
		else:
			pg["state_t"] = float(pg["state_t"]) - delta
			if float(pg["state_t"]) <= 0.0:
				var roll: float = randf()
				if roll < 0.44:
					state = "peck"
					pg["state_t"] = randf_range(1.1, 2.2)
					pg["move_dir"] = Vector2.ZERO
				elif roll < 0.78:
					state = "walk"
					pg["state_t"] = randf_range(0.9, 1.8)
					var r_lim: float = float(pg["rad"])
					var wtgt: Vector2 = home_pos + Vector2(randf_range(-r_lim, r_lim), randf_range(-r_lim, r_lim))
					var wdir: Vector2 = (wtgt - root_n.position).normalized()
					if wdir.length_squared() < 0.01:
						wdir = Vector2.RIGHT
					pg["move_dir"] = wdir
					pg["facing_right"] = (wdir.x >= 0.0)
				else:
					state = "idle"
					pg["state_t"] = randf_range(1.0, 2.2)
					pg["move_dir"] = Vector2.ZERO
					if randf() < 0.45:
						pg["facing_right"] = not bool(pg["facing_right"])
				pg["state"] = state

			if state == "walk":
				var mv: Vector2 = pg["move_dir"] as Vector2
				root_n.position += mv * 18.0 * delta
				if root_n.position.distance_to(home_pos) > float(pg["rad"]):
					mv = (home_pos - root_n.position).normalized()
					pg["move_dir"] = mv
					pg["facing_right"] = (mv.x >= 0.0)
				spr_n.position.y = -absf(sin(anim_t * 9.0)) * 1.4
			else:
				spr_n.position.y = 0.0
			if sh_n != null and is_instance_valid(sh_n):
				sh_n.scale = Vector2.ONE
				sh_n.modulate.a = 0.48

		var frames_dir: Array = (pg["right_frames"] as Array) if bool(pg["facing_right"]) else (pg["left_frames"] as Array)
		var f_i: int = 0
		if state == "flight":
			f_i = int(anim_t * 12.0) % 2
		elif state == "peck":
			f_i = int(anim_t * 4.5) % 2
		elif state == "walk":
			f_i = int(anim_t * 6.0) % 2
		spr_n.texture = frames_dir[f_i] as Texture2D

static func spawn_zone_npcs(host: Variant) -> void:
	host._spawned_npcs.clear()
	for n_v in (host._zone_spec.get("npcs", []) as Array):
		var nd: Dictionary = n_v as Dictionary
		var prof: NPCProfile = UniverseDB.find_npc_by_id(nd["id"] as StringName)
		if prof == null:
			continue
		var actor := TownNPC.new()
		host.npcs_root.add_child(actor)
		actor.setup(prof, nd["pos"] as Vector2)
		host._spawned_npcs.append(actor)

	if GameState.current_zone_id == &"waterfront":
		var has_old_friend_q: bool = QuestDirector.has_available_trigger_at("waterfront_old_friend")
		if has_old_friend_q:
			var of_prof := NPCProfile.new()
			of_prof.id = &"old_friend_temp"
			of_prof.full_name = QuestDirector.get_cast_var("arc_baba_01", "old_friend_name", "Eski 8 Numara")
			of_prof.age = 52
			of_prof.temperament = &"calm"
			of_prof.interest = &"tactics"
			of_prof.philosophy = &"stoic"
			of_prof.role = &"elder"
			of_prof.is_football_world = false
			of_prof.appearance = CutsceneDirector.resolve_speaker_appearance("arc_baba_01", "old_friend")
			var of_actor := TownNPC.new()
			host.npcs_root.add_child(of_actor)
			of_actor.setup(of_prof, Vector2(-84.0, 16.0))
			of_actor.set_quest_badge_visible(true)
			host._spawned_npcs.append(of_actor)
		else:
			var baba_hidden: bool = GameState.has_flag("baba_hiding_phase") or GameState.has_flag("baba_forever_broken")
			var has_wf_baba_q: bool = QuestDirector.has_available_trigger_at("waterfront_baba")
			if (not baba_hidden and GameState.current_time_minutes >= 18 * 60) or has_wf_baba_q:
				var f_prof: NPCProfile = UniverseDB.ensure_father(GameState.current_country_code)
				if f_prof != null:
					var f_actor := TownNPC.new()
					host.npcs_root.add_child(f_actor)
					f_actor.setup(f_prof, Vector2(-84.0, 16.0))
					f_actor.set_quest_badge_visible(has_wf_baba_q)
					host._spawned_npcs.append(f_actor)
		if QuestDirector.has_available_trigger_at("waterfront_uk"):
			var uk_prof := NPCProfile.new()
			uk_prof.id = &"eng_lover_temp"
			uk_prof.full_name = QuestDirector.get_cast_var("sq_ufak_kacamak_01", "eng_lover_name", "Muhendis")
			uk_prof.age = 21
			uk_prof.temperament = &"warm"
			uk_prof.interest = &"football"
			uk_prof.philosophy = &"optimist"
			uk_prof.role = &"student"
			uk_prof.is_football_world = false
			uk_prof.appearance = CutsceneDirector.resolve_speaker_appearance("sq_ufak_kacamak_01", "eng_lover")
			var uk_actor := TownNPC.new()
			host.npcs_root.add_child(uk_actor)
			uk_actor.setup(uk_prof, Vector2(-46.0, 18.0))
			uk_actor.set_quest_badge_visible(true)
			host._spawned_npcs.append(uk_actor)
		if QuestDirector.has_available_trigger_at("waterfront_barista"):
			var ba_prof: NPCProfile = UniverseDB.find_npc_by_id(&"barista_main")
			if ba_prof != null:
				var ba_actor := TownNPC.new()
				host.npcs_root.add_child(ba_actor)
				ba_actor.setup(ba_prof, Vector2(12.0, 22.0))
				ba_actor.set_quest_badge_visible(true)
				host._spawned_npcs.append(ba_actor)
		if GameState.current_time_minutes >= 16 * 60 and GameState.current_time_minutes < 22 * 60:
			var mus_prof: NPCProfile = UniverseDB.find_npc_by_id(&"romance_musician")
			if mus_prof != null:
				var mus_actor := TownNPC.new()
				host.npcs_root.add_child(mus_actor)
				mus_actor.setup(mus_prof, Vector2(96.0, 22.0))
				host._spawned_npcs.append(mus_actor)

static func spawn_zone_civilians(host: Variant) -> void:
	host._spawned_civilians.clear()
	var is_late_night: bool = (GameState.current_time_minutes >= 22 * 60 or GameState.current_time_minutes < 6 * 60)
	var is_city: bool = GameState.current_map_id.begins_with("city_")
	var base_seed: int = absi(GameState.current_map_id.hash() + String(GameState.current_zone_id).hash() + GameState.total_days * 37)
	var routes: Array[Dictionary] = []

	match GameState.current_zone_id:
		&"residential":
			routes.append({ "pts": [Vector2(-212.0, 10.0), Vector2(188.0, 10.0)], "spd": 21.0, "end": false })
			routes.append({ "pts": [Vector2(-190.0, 138.0), Vector2(190.0, 138.0)], "spd": 22.0, "end": true })
			if not is_late_night:
				routes.append({ "pts": [Vector2(18.0, 16.0), Vector2(18.0, 134.0)], "spd": 20.0, "end": false })
		&"north_avenue":
			routes.append({ "pts": [Vector2(-196.0, 10.0), Vector2(196.0, 10.0)], "spd": 22.0, "end": false })
			routes.append({ "pts": [Vector2(-184.0, 138.0), Vector2(184.0, 138.0)], "spd": 23.0, "end": true })
			if not is_late_night:
				routes.append({ "pts": [Vector2(-18.0, 18.0), Vector2(-18.0, 130.0)], "spd": 21.0, "end": false })
		&"square":
			routes.append({ "pts": [Vector2(-212.0, 32.0), Vector2(212.0, 32.0)], "spd": 24.0, "end": false })
			routes.append({ "pts": [Vector2(-164.0, 86.0), Vector2(168.0, 86.0)], "spd": 22.0, "end": true })
			routes.append({ "pts": [Vector2(-38.0, 26.0), Vector2(-38.0, 128.0)], "spd": 25.0, "end": false })
			if not is_late_night:
				routes.append({ "pts": [Vector2(42.0, 28.0), Vector2(204.0, 28.0)], "spd": 23.0, "end": true })
				routes.append({ "pts": [Vector2(-196.0, 74.0), Vector2(-56.0, 74.0)], "spd": 21.0, "end": false })
		&"club_campus":
			routes.append({ "pts": [Vector2(-190.0, 44.0), Vector2(46.0, 44.0)], "spd": 23.0, "end": false })
			routes.append({ "pts": [Vector2(-168.0, 122.0), Vector2(88.0, 122.0)], "spd": 24.0, "end": true })
			if not is_late_night:
				routes.append({ "pts": [Vector2(-132.0, 32.0), Vector2(72.0, 32.0)], "spd": 22.0, "end": false })
		&"waterfront":
			routes.append({ "pts": [Vector2(-178.0, 12.0), Vector2(182.0, 12.0)], "spd": 22.0, "end": false })
			routes.append({ "pts": [Vector2(-120.0, 24.0), Vector2(146.0, 24.0)], "spd": 25.0, "end": true })
			routes.append({ "pts": [Vector2(62.0, 16.0), Vector2(198.0, 16.0)], "spd": 23.0, "end": false })
			if not is_late_night or is_city:
				routes.append({ "pts": [Vector2(-164.0, 34.0), Vector2(-24.0, 34.0)], "spd": 21.0, "end": true })

	var live_ctx: Dictionary = UniverseDB.build_live_world_context(host._today_weather)
	var has_street_quest: bool = QuestDirector.has_available_trigger_at("street_encounter")
	var assigned_special: bool = false
	var used_event_ids: PackedStringArray = PackedStringArray()

	for i in range(routes.size()):
		var rd: Dictionary = routes[i]
		var pts_typed: Array[Vector2] = []
		for pv in (rd["pts"] as Array):
			pts_typed.append(pv as Vector2)
		var civ_seed: int = base_seed + i * 193
		var prof: NPCProfile = UniverseDB.create_procedural_bot_profile(civ_seed)
		var civ := TownCivilian.new()
		host.npcs_root.add_child(civ)
		civ.setup(pts_typed, civ_seed, float(rd["spd"]), bool(rd["end"]), prof)

		if not assigned_special:
			if has_street_quest:
				civ.set_quest_hook(true)
				assigned_special = true
			elif UniverseDB.can_spawn_daily_street_event() and (absi(civ_seed + i * 41) % 100) < 16:
				var ev: Dictionary = UniverseDB.pick_street_event_for_bot(
					prof,
					String(GameState.current_zone_id),
					live_ctx,
					used_event_ids
				)
				if not ev.is_empty():
					civ.set_street_event(ev)
					used_event_ids.append(str(ev.get("id", "")))
					assigned_special = true

		host._spawned_civilians.append(civ)

static func setup_waterfront_alley_ambush(host: Variant) -> void:
	host._clear_alley_previews()
	host._alley_event_data = {}
	host._alley_event_triggered = false
	if GameState.current_zone_id != &"waterfront":
		return
	if GameState.current_time_minutes < 18 * 60:
		return
	if QuestDirector.has_available_trigger_at("cafe_back_alley"):
		return
	if GameState.has_flag("se_done_se_cafe_alley_lovers"):
		return
	if not UniverseDB.can_spawn_daily_street_event():
		return
	var ev: Dictionary = UniverseDB.get_street_event_by_id("se_cafe_alley_lovers")
	if ev.is_empty():
		return
	host._alley_event_data = ev
	var origin := Vector2(-214.0, -28.0)
	var specs: Array[Dictionary] = [
		{ "key": "girl", "pos": origin + Vector2(-12.0, -16.0), "face": Vector2.RIGHT, "is_f": true, "hair_idx": 4, "top": Color.from_string("#d65a7a", Color(0.84, 0.35, 0.48, 1.0)), "bot": Color.from_string("#2a2d3d", Color(0.16, 0.18, 0.24, 1.0)) },
		{ "key": "boy", "pos": origin + Vector2(6.0, -16.0), "face": Vector2.LEFT, "is_f": false, "hair_idx": 1, "top": Color.from_string("#3c6eb4", Color(0.24, 0.43, 0.70, 1.0)), "bot": Color.from_string("#262a36", Color(0.15, 0.16, 0.21, 1.0)) }
	]
	for sp in specs:
		var holder := Node2D.new()
		holder.position = sp["pos"] as Vector2
		host.npcs_root.add_child(holder)
		var vis: ProceduralCharacter = host.PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
		holder.add_child(vis)
		var seed_a: int = absi(("se_se_cafe_alley_lovers:" + str(sp["key"])).hash()) % 999999
		var app: CharacterAppearance = CharacterAppearance.create_random(sp["top"] as Color, sp["bot"] as Color, seed_a, bool(sp["is_f"]), &"casual", false)
		app.hair_idx = int(sp["hair_idx"])
		if not bool(sp["is_f"]):
			app.beard_idx = 0
		vis.apply_appearance(app)
		vis.face_direction(sp["face"] as Vector2)
		host._alley_preview_nodes.append(holder)
