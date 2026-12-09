class_name TownTileMapBuilder
extends Node2D

const TILESET_TEX_PATH: String = "res://assets/tilesets/town_tiles_16x16.png"
const WIND_SHADER_PATH: String = "res://assets/shaders/wind_sway.gdshader"

var ground_layer: TileMapLayer = null
var decor_layer: TileMapLayer = null
var _trees_root: Node2D = null
var _water_blockers_root: Node2D = null
var _decor_blockers_root: Node2D = null
var _shore_foam_root: Node2D = null

var _water_cells: Array[Vector2i] = []
var _water_set: Dictionary = {}
var _water_anim_t: float = 0.0
var _water_last_frame: int = 0
var _tree_materials: Array[ShaderMaterial] = []
var _foam_sprites: Array[Dictionary] = []
var _fish_sprites: Array[Dictionary] = []
var _wind_shader: Shader = null
var _foam_tex: Texture2D = null
var _fish_shadow_tex: Texture2D = null

func _ready() -> void:
	_init_layers()

func _init_layers() -> void:
	if ground_layer != null:
		return
	y_sort_enabled = true
	var tex: Texture2D = load(TILESET_TEX_PATH) as Texture2D
	if tex == null:
		push_error("TownTileMapBuilder failed to load tileset texture: " + TILESET_TEX_PATH)
		return

	if ResourceLoader.exists(WIND_SHADER_PATH):
		_wind_shader = load(WIND_SHADER_PATH) as Shader
	_foam_tex = _build_shore_foam_tex()
	if ResourceLoader.exists("res://assets/sprites/props/fish_shadows_16.png"):
		_fish_shadow_tex = load("res://assets/sprites/props/fish_shadows_16.png") as Texture2D

	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(16, 16)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(16, 16)
	tile_set.add_source(atlas, 0)

	# 8x8 Genişletilmiş 128x128 Atlas (64 karo)
	for row in 8:
		for col in 8:
			atlas.create_tile(Vector2i(col, row))

	ground_layer = TileMapLayer.new()
	ground_layer.name = "GroundLayer"
	ground_layer.tile_set = tile_set
	ground_layer.z_index = -10
	add_child(ground_layer)

	_shore_foam_root = Node2D.new()
	_shore_foam_root.name = "ShoreFoam"
	_shore_foam_root.z_as_relative = false
	_shore_foam_root.z_index = -9
	add_child(_shore_foam_root)

	decor_layer = TileMapLayer.new()
	decor_layer.name = "DecorLayer"
	decor_layer.tile_set = tile_set
	decor_layer.z_index = -4
	add_child(decor_layer)

	_trees_root = Node2D.new()
	_trees_root.name = "ZoneTrees"
	_trees_root.y_sort_enabled = true
	add_child(_trees_root)

	_water_blockers_root = Node2D.new()
	_water_blockers_root.name = "WaterBlockers"
	add_child(_water_blockers_root)

	_decor_blockers_root = Node2D.new()
	_decor_blockers_root.name = "DecorBlockers"
	add_child(_decor_blockers_root)

func build_for_zone(map_id: String, zone_id: StringName, spec: Dictionary, shadow_mgr: WorldShadow = null) -> void:
	_init_layers()
	if ground_layer == null:
		return

	_water_cells = WorldZoneBuilder.paint_zone_tiles(ground_layer, decor_layer, map_id, zone_id)
	_water_set.clear()
	for wc in _water_cells:
		_water_set[wc] = true
	_water_anim_t = 0.0
	_water_last_frame = 0
	_tree_materials.clear()
	_foam_sprites.clear()
	_fish_sprites.clear()

	for c in _trees_root.get_children():
		_trees_root.remove_child(c)
		c.queue_free()
	for wb in _water_blockers_root.get_children():
		_water_blockers_root.remove_child(wb)
		wb.queue_free()
	for db in _decor_blockers_root.get_children():
		_decor_blockers_root.remove_child(db)
		db.queue_free()
	for fm in _shore_foam_root.get_children():
		_shore_foam_root.remove_child(fm)
		fm.queue_free()

	# Su kıyısı köpüğü: kuzey komşusu kara/kumsal/rıhtım olan her su karosuna canlı kıyı dalgası ekle!
	if _foam_tex != null and not _water_cells.is_empty():
		for cell in _water_cells:
			var north_cell := Vector2i(cell.x, cell.y - 1)
			if not _water_set.has(north_cell):
				var f_spr := Sprite2D.new()
				f_spr.texture = _foam_tex
				f_spr.centered = false
				var base_p := Vector2(float(cell.x) * 16.0, float(cell.y) * 16.0)
				f_spr.position = base_p
				f_spr.modulate = Color(0.92, 0.98, 1.0, 0.56)
				_shore_foam_root.add_child(f_spr)
				_foam_sprites.append({
					"sprite": f_spr,
					"base_y": base_p.y,
					"phase": float(cell.x) * 0.55
				})

	# Su altı canlı balık gölgeleri (Kordon / Nehir / Marina sularında sakin süzülme!)
	if _fish_shadow_tex != null and _water_cells.size() >= 12:
		var deep_rows: Dictionary = {}
		for wc in _water_cells:
			if _water_set.has(Vector2i(wc.x, wc.y - 1)):
				var row_arr: Array = deep_rows.get(wc.y, []) as Array
				row_arr.append(wc.x)
				deep_rows[wc.y] = row_arr
		var row_keys: Array = deep_rows.keys()
		row_keys.sort()
		var fish_count: int = 0
		for ry_v in row_keys:
			if fish_count >= 4:
				break
			var xs: Array = deep_rows[ry_v] as Array
			xs.sort()
			if xs.size() < 6:
				continue
			var min_wx: float = float(int(xs[1])) * 16.0 + 8.0
			var max_wx: float = float(int(xs[xs.size() - 2])) * 16.0 + 8.0
			if max_wx - min_wx < 48.0:
				continue
			var fish_spr := Sprite2D.new()
			fish_spr.texture = _fish_shadow_tex
			fish_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var start_x: float = lerpf(min_wx, max_wx, 0.20 + float(fish_count) * 0.22)
			var base_wy: float = float(int(ry_v)) * 16.0 + 8.0
			fish_spr.position = Vector2(start_x, base_wy)
			fish_spr.modulate = Color(0.08, 0.22, 0.34, 0.42)
			var dir_x: float = 1.0 if (fish_count % 2 == 0) else -1.0
			fish_spr.flip_h = (dir_x < 0.0)
			_shore_foam_root.add_child(fish_spr)
			_fish_sprites.append({
				"sprite": fish_spr,
				"min_x": min_wx,
				"max_x": max_wx,
				"base_y": base_wy,
				"dir": dir_x,
				"speed": 9.0 + float(fish_count) * 2.5,
				"phase": float(fish_count) * 1.7
			})
			fish_count += 1

	var tree_paths_raw: Variant = spec.get("tree_palette", PackedStringArray())
	var tree_textures: Array[Texture2D] = []
	if tree_paths_raw is PackedStringArray:
		for tp in (tree_paths_raw as PackedStringArray):
			if ResourceLoader.exists(tp):
				var loaded_t: Texture2D = load(tp) as Texture2D
				if loaded_t != null:
					tree_textures.append(loaded_t)
	elif tree_paths_raw is Array:
		for tp_v in (tree_paths_raw as Array):
			var tp_s: String = str(tp_v)
			if ResourceLoader.exists(tp_s):
				var loaded_t2: Texture2D = load(tp_s) as Texture2D
				if loaded_t2 != null:
					tree_textures.append(loaded_t2)
	if tree_textures.is_empty():
		var fallback_tp: String = str(spec.get("tree_tex", "res://assets/sprites/props/tree_oak.png"))
		if ResourceLoader.exists(fallback_tp):
			var fb_tex: Texture2D = load(fallback_tp) as Texture2D
			if fb_tex != null:
				tree_textures.append(fb_tex)

	if not tree_textures.is_empty():
		var trunk_shape := RectangleShape2D.new()
		trunk_shape.size = Vector2(12.0, 10.0)
		var t_idx: int = 0
		for pos_v in (spec.get("trees", []) as Array):
			var pos: Vector2 = pos_v as Vector2
			var pick_i: int = absi(int(pos.x * 13.0) + int(pos.y * 29.0) + t_idx * 7) % tree_textures.size()
			var t_tex: Texture2D = tree_textures[pick_i]
			var tw: float = float(t_tex.get_width())
			var th: float = float(t_tex.get_height())
			var body := StaticBody2D.new()
			body.position = pos
			var spr := Sprite2D.new()
			spr.texture = t_tex
			spr.centered = false
			spr.flip_h = ((absi(int(pos.x) + t_idx) % 2) == 1)
			spr.offset = Vector2(-tw * 0.5, -th + 6.0)
			if _wind_shader != null:
				var mat := ShaderMaterial.new()
				mat.shader = _wind_shader
				mat.set_shader_parameter("phase", fmod(float(t_idx) * 1.37 + pos.x * 0.03, TAU))
				mat.set_shader_parameter("strength", 1.1)
				mat.set_shader_parameter("speed", 1.6)
				spr.material = mat
				_tree_materials.append(mat)
			body.add_child(spr)

			var col := CollisionShape2D.new()
			col.shape = trunk_shape
			col.position = Vector2(0.0, 1.0)
			body.add_child(col)
			_trees_root.add_child(body)

			if shadow_mgr != null:
				shadow_mgr.add_silhouette(t_tex, pos + Vector2(0.0, 5.0), clampf(tw * 0.34, 7.0, 12.0), 4.0, 1.0)
			t_idx += 1

	# Su / Deniz / Nehir çarpışma engelleri (iskele ve köprüler açık kalır!)
	for r_v in (spec.get("water_blockers", []) as Array):
		var r: Rect2 = r_v as Rect2
		var body := StaticBody2D.new()
		body.position = r.get_center()
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		col.shape = sh
		body.add_child(col)
		_water_blockers_root.add_child(body)

	# Dekor katmanındaki fiziksel engeller (çit, çalı, saksı, posta kutusu, çöp kutusu, yangın musluğu, korkuluk!)
	for cell in decor_layer.get_used_cells():
		var atlas_c: Vector2i = decor_layer.get_cell_atlas_coords(cell)
		var col_sz: Vector2 = Vector2.ZERO
		if atlas_c == WorldZoneBuilder.T_FENCE_WOOD or atlas_c == WorldZoneBuilder.T_HEDGE or atlas_c == WorldZoneBuilder.T_RAILING:
			col_sz = Vector2(14.0, 10.0)
		elif atlas_c == WorldZoneBuilder.T_BUSH or atlas_c == WorldZoneBuilder.T_BUSH_FLOWER or atlas_c == WorldZoneBuilder.T_PLANTER_SHRUB or atlas_c == WorldZoneBuilder.T_PLANTER_FL:
			col_sz = Vector2(12.0, 10.0)
		elif atlas_c == WorldZoneBuilder.T_MAILBOX or atlas_c == WorldZoneBuilder.T_TRASH_CAN or atlas_c == WorldZoneBuilder.T_HYDRANT:
			col_sz = Vector2(9.0, 9.0)
		if col_sz != Vector2.ZERO:
			var d_body := StaticBody2D.new()
			d_body.position = Vector2(float(cell.x) * 16.0 + 8.0, float(cell.y) * 16.0 + 10.0)
			var d_col := CollisionShape2D.new()
			var d_sh := RectangleShape2D.new()
			d_sh.size = col_sz
			d_col.shape = d_sh
			d_body.add_child(d_col)
			_decor_blockers_root.add_child(d_body)

func set_wind_for_weather(weather_id: String) -> void:
	var str_val: float = 1.05
	var spd_val: float = 1.55
	match weather_id:
		"windy":
			str_val = 2.15
			spd_val = 2.85
		"rain":
			str_val = 1.65
			spd_val = 2.25
	for mat in _tree_materials:
		if is_instance_valid(mat):
			mat.set_shader_parameter("strength", str_val)
			mat.set_shader_parameter("speed", spd_val)

func has_water() -> bool:
	return not _water_cells.is_empty()

func is_water_at(world_pos: Vector2) -> bool:
	if _water_set.is_empty() or ground_layer == null:
		return false
	var cell: Vector2i = ground_layer.local_to_map(ground_layer.to_local(world_pos))
	return _water_set.has(cell)

func get_surface_at(world_pos: Vector2) -> StringName:
	if ground_layer == null:
		return &"stone"
	var cell: Vector2i = ground_layer.local_to_map(ground_layer.to_local(world_pos))
	var ac: Vector2i = ground_layer.get_cell_atlas_coords(cell)
	if ac == WorldZoneBuilder.T_PLANKS_1 or ac == WorldZoneBuilder.T_PLANKS_2:
		return &"wood"
	if ac in [
		WorldZoneBuilder.T_SAND_1,
		WorldZoneBuilder.T_SAND_PEBBLE,
		WorldZoneBuilder.T_SAND_3,
		WorldZoneBuilder.T_DIRT,
		WorldZoneBuilder.T_DIRT_2
	]:
		return &"sand"
	if ac in [
		WorldZoneBuilder.T_GRASS_1,
		WorldZoneBuilder.T_GRASS_TUFT,
		WorldZoneBuilder.T_GRASS_FLOWER_Y,
		WorldZoneBuilder.T_GRASS_3,
		WorldZoneBuilder.T_GRASS_4,
		WorldZoneBuilder.T_AUTUMN_1,
		WorldZoneBuilder.T_GRASS_FLOWER_B,
		WorldZoneBuilder.T_GRASS_FLOWER_R
	]:
		return &"grass"
	return &"stone"

static func _build_shore_foam_tex() -> ImageTexture:
	var img := Image.create(16, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var bright := Color(0.92, 0.98, 1.0, 0.85)
	var mid := Color(0.76, 0.93, 1.0, 0.52)
	for x in range(16):
		var y0: int = 0 if ((x % 4) in [0, 1]) else 1
		img.set_pixel(x, y0, bright)
		if y0 + 1 < 4 and (x % 3 != 0):
			img.set_pixel(x, y0 + 1, mid)
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	if _water_cells.is_empty() or ground_layer == null:
		return
	_water_anim_t += delta

	for fm in _foam_sprites:
		var fs: Sprite2D = fm["sprite"] as Sprite2D
		if is_instance_valid(fs):
			var ph: float = float(fm["phase"])
			fs.position.y = float(fm["base_y"]) + sin(_water_anim_t * 2.4 + ph) * 1.15
			fs.modulate.a = 0.42 + 0.24 * (0.5 + 0.5 * sin(_water_anim_t * 2.4 + ph + 0.8))

	for fi in _fish_sprites:
		var fspr: Sprite2D = fi["sprite"] as Sprite2D
		if is_instance_valid(fspr):
			var dir_f: float = float(fi["dir"])
			var nx: float = fspr.position.x + dir_f * float(fi["speed"]) * delta
			if nx >= float(fi["max_x"]):
				nx = float(fi["max_x"])
				fi["dir"] = -1.0
				fspr.flip_h = true
			elif nx <= float(fi["min_x"]):
				nx = float(fi["min_x"])
				fi["dir"] = 1.0
				fspr.flip_h = false
			fspr.position.x = nx
			fspr.position.y = float(fi["base_y"]) + sin(_water_anim_t * 1.8 + float(fi["phase"])) * 2.2

	var f_idx: int = int(_water_anim_t * 2.5) % 4
	if f_idx == _water_last_frame:
		return
	_water_last_frame = f_idx
	var tile_coords := Vector2i(2 + f_idx, 4)
	for cell in _water_cells:
		ground_layer.set_cell(cell, 0, tile_coords)
