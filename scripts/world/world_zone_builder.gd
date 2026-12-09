class_name WorldZoneBuilder
extends RefCounted

# Standart kompakt Stardew bölge boyutu: 32x20 karo = 512x320 piksel (x: -256..256, y: -160..160)
const ZONE_RECT: Rect2 = Rect2(-256.0, -160.0, 512.0, 320.0)
const TILE_MIN_X: int = -16
const TILE_MAX_X: int = 15
const TILE_MIN_Y: int = -10
const TILE_MAX_Y: int = 9

# 8x8 Genişletilmiş Atlas Karo Sabitleri (assets/tilesets/town_tiles_16x16.png)
const T_GRASS_1 := Vector2i(0, 0)
const T_GRASS_TUFT := Vector2i(1, 0)
const T_GRASS_FLOWER_Y := Vector2i(2, 0)
const T_SIDEWALK := Vector2i(3, 0)
const T_ASPHALT := Vector2i(4, 0)
const T_ASPHALT_DASH_H := Vector2i(5, 0)
const T_PLAZA_GREY := Vector2i(6, 0)

const T_PLAZA_RED := Vector2i(2, 1)
const T_DIRT := Vector2i(3, 1)
const T_COBBLE_1 := Vector2i(4, 1)
const T_GRASS_3 := Vector2i(5, 1)
const T_GRASS_4 := Vector2i(6, 1)

const T_BUSH := Vector2i(0, 2)
const T_BUSH_FLOWER := Vector2i(1, 2)

const T_CURB_TOP := Vector2i(0, 3)     # Güney kenar bordürü (yolun üst kaldırımı)
const T_CURB_BOT := Vector2i(1, 3)     # Kuzey kenar bordürü (yolun alt kaldırımı)
const T_ZEBRA_V := Vector2i(2, 3)
const T_FLOWER_RED := Vector2i(3, 3)
const T_COBBLE_2 := Vector2i(4, 3)
const T_BUS_HATCH := Vector2i(5, 3)
const T_FLOWER_YEL := Vector2i(6, 3)
const T_PLANTER_FL := Vector2i(7, 3)

const T_SAND_1 := Vector2i(0, 4)
const T_SAND_PEBBLE := Vector2i(1, 4)
const T_WATER_F1 := Vector2i(2, 4)
const T_PLANKS_1 := Vector2i(6, 4)
const T_PLANKS_2 := Vector2i(7, 4)

const T_ASPHALT_DASH_V := Vector2i(0, 5)
const T_ZEBRA_H := Vector2i(1, 5)
const T_PLAZA_GREY_2 := Vector2i(2, 5)
const T_PLAZA_RED_2 := Vector2i(3, 5)
const T_BRICKS_1 := Vector2i(4, 5)
const T_BRICKS_2 := Vector2i(5, 5)
const T_COBBLE_3 := Vector2i(6, 5)
const T_AUTUMN_1 := Vector2i(7, 5)

const T_CURB_LEFT := Vector2i(0, 6)
const T_CURB_RIGHT := Vector2i(1, 6)
const T_QUAY_WALL := Vector2i(2, 6)
const T_PARKING_H := Vector2i(3, 6)
const T_SAND_3 := Vector2i(4, 6)
const T_GRASS_FLOWER_B := Vector2i(5, 6)
const T_GRASS_FLOWER_R := Vector2i(6, 6)
const T_DIRT_2 := Vector2i(7, 6)

const T_RAILING := Vector2i(0, 7)
const T_FENCE_WOOD := Vector2i(1, 7)
const T_HEDGE := Vector2i(2, 7)
const T_PLANTER_SHRUB := Vector2i(3, 7)
const T_MAILBOX := Vector2i(4, 7)
const T_TRASH_CAN := Vector2i(5, 7)
const T_HYDRANT := Vector2i(6, 7)
const T_MANHOLE := Vector2i(7, 7)

static func get_tree_texture_path(map_id: String) -> String:
	var meta: Dictionary = GameState.get_map_meta(map_id)
	match str(meta.get("tree_style", "oak")):
		"cypress": return "res://assets/sprites/props/tree_cypress.png"
		"pine": return "res://assets/sprites/props/tree_pine.png"
		"street_green": return "res://assets/sprites/props/tree_street_green.png"
		"street_autumn": return "res://assets/sprites/props/tree_street_autumn.png"
		_: return "res://assets/sprites/props/tree_oak.png"

static func get_tree_palette(map_id: String) -> PackedStringArray:
	var meta: Dictionary = GameState.get_map_meta(map_id)
	match str(meta.get("tree_style", "oak")):
		"cypress":
			return PackedStringArray([
				"res://assets/sprites/props/tree_cypress.png",
				"res://assets/sprites/props/tree_oak.png",
				"res://assets/sprites/props/tree_sapling.png",
				"res://assets/sprites/props/tree_street_green.png"
			])
		"pine":
			return PackedStringArray([
				"res://assets/sprites/props/tree_pine.png",
				"res://assets/sprites/props/tree_oak.png",
				"res://assets/sprites/props/tree_pine_small.png",
				"res://assets/sprites/props/tree_oak_big.png"
			])
		"street_autumn":
			return PackedStringArray([
				"res://assets/sprites/props/tree_street_autumn.png",
				"res://assets/sprites/props/tree_oak_autumn.png",
				"res://assets/sprites/props/tree_cypress_autumn.png",
				"res://assets/sprites/props/tree_street_green.png"
			])
		"street_green":
			return PackedStringArray([
				"res://assets/sprites/props/tree_street_green.png",
				"res://assets/sprites/props/tree_oak.png",
				"res://assets/sprites/props/tree_sapling.png",
				"res://assets/sprites/props/tree_blossom.png"
			])
		_:
			return PackedStringArray([
				"res://assets/sprites/props/tree_oak.png",
				"res://assets/sprites/props/tree_oak_big.png",
				"res://assets/sprites/props/tree_sapling.png",
				"res://assets/sprites/props/tree_street_green.png"
			])

static func get_building_texture_path(bid: StringName, is_city: bool) -> String:
	var pfx: String = "city_" if is_city else ""
	match bid:
		&"home": return "res://assets/sprites/buildings/%shome_ext.png" % pfx
		&"home_apt": return "res://assets/sprites/buildings/%shome_apt_ext.png" % pfx
		&"home_garden": return "res://assets/sprites/buildings/%shome_garden_ext.png" % pfx
		&"home_villa": return "res://assets/sprites/buildings/%shome_villa_ext.png" % pfx
		&"real_estate": return "res://assets/sprites/buildings/%sreal_estate_ext.png" % pfx
		&"bistro_cafe": return "res://assets/sprites/buildings/%sbistro_cafe_ext.png" % pfx
		&"friend_home_1": return "res://assets/sprites/buildings/city_decor_brick.png" if is_city else "res://assets/sprites/buildings/neighbor_home_1_ext.png"
		&"friend_home_2": return "res://assets/sprites/buildings/city_decor_concrete.png" if is_city else "res://assets/sprites/buildings/neighbor_home_2_ext.png"
		&"friend_home_3": return "res://assets/sprites/buildings/city_home_ext.png" if is_city else "res://assets/sprites/buildings/neighbor_home_1_ext.png"
		&"friend_home_4": return "res://assets/sprites/buildings/city_decor_concrete.png" if is_city else "res://assets/sprites/buildings/neighbor_home_2_ext.png"
		&"clubhouse": return "res://assets/sprites/buildings/%sclubhouse_ext.png" % pfx
		&"press_center": return "res://assets/sprites/buildings/%spress_ext.png" % pfx
		&"gol_cafe": return "res://assets/sprites/buildings/%sgol_cafe_ext.png" % pfx
		&"nightclub": return "res://assets/sprites/buildings/%snightclub_ext.png" % pfx
		&"sport_shop": return "res://assets/sprites/buildings/%ssport_shop_ext.png" % pfx
		&"corner_cafe": return "res://assets/sprites/buildings/%scorner_cafe_ext.png" % pfx
		&"hospital": return "res://assets/sprites/buildings/city_decor_concrete.png" if is_city else "res://assets/sprites/buildings/neighbor_home_2_ext.png"
		&"halisaha_arena": return "res://assets/sprites/buildings/%ssport_shop_ext.png" % pfx
		_: return "res://assets/sprites/buildings/%shome_ext.png" % pfx

static func build_zone_spec(map_id: String, zone_id: StringName) -> Dictionary:
	var meta: Dictionary = GameState.get_map_meta(map_id)
	var is_city: bool = (str(meta.get("tier", "town")) == "city")
	var wf_kind: String = str(meta.get("waterfront_kind", "beach"))
	var z_labels: Dictionary = meta.get("zone_labels", {}) as Dictionary
	var default_title: String = "KUZEY BULVARI (EMLAK, BISTRO & VILLA)" if zone_id == &"north_avenue" else "KASABA"
	var zone_title: String = str(z_labels.get(String(zone_id), default_title))
	var wf_title: String = str(z_labels.get("waterfront", "SAHIL KORDONU"))

	var spec: Dictionary = {
		"map_id": map_id,
		"zone_id": zone_id,
		"is_city": is_city,
		"waterfront_kind": wf_kind,
		"zone_title": zone_title,
		"world_rect": ZONE_RECT,
		"tree_tex": get_tree_texture_path(map_id),
		"tree_palette": get_tree_palette(map_id),
		"buildings": [],
		"decor_buildings": [],
		"bus_stop": {},
		"special_zones": [],
		"exits": [],
		"spawns": {},
		"lamps": [],
		"benches": [],
		"fountain_pos": Vector2.ZERO,
		"has_fountain": false,
		"extra_props": [],
		"traffic_lights": [],
		"pigeons": [],
		"water_ducks": [],
		"trees": [],
		"npcs": [],
		"animals": [],
		"firefly_spots": [],
		"sunbeam_spots": [],
		"water_blockers": [],
		"neon_glows": [],
		"car_spot": Vector2.ZERO,
		"has_car_spot": false,
		"anchors": {}
	}

	match zone_id:
		&"residential":
			_fill_residential_spec(spec, map_id, is_city)
		&"north_avenue":
			_fill_north_avenue_spec(spec, map_id, is_city)
		&"square":
			_fill_square_spec(spec, map_id, is_city, wf_title)
		&"club_campus":
			_fill_club_campus_spec(spec, map_id, is_city)
		&"waterfront":
			_fill_waterfront_spec(spec, map_id, is_city, wf_kind)
		_:
			_fill_square_spec(spec, map_id, is_city, wf_title)

	return spec

static func _fill_residential_spec(spec: Dictionary, _map_id: String, is_city: bool) -> void:
	var b_h: float = 96.0 if is_city else 80.0
	var top_col_h: float = 84.0 if is_city else 70.0
	var bot_col_h: float = 80.0 if is_city else 68.0
	var top_base_y: float = -50.0
	var bot_center_y: float = 76.0 if is_city else 82.0
	var home_title: String = "REZIDANS\nSTUDYON" if is_city else "SENIN EVIN"

	var owns_apt: bool = GameState.has_item(&"home_upgrade_1")
	var owns_garden: bool = GameState.has_item(&"home_upgrade_garden")
	var apt_prompt: String = "[E] Modern 2+1 Dairene Gir" if owns_apt else "[E] SATILIK: Modern 2+1 Daire (4.500 TL — Emlak Ofisi)"
	var garden_prompt: String = "[E] Bahceli Mustakil Evine Gir" if owns_garden else "[E] SATILIK: Bahceli Mustakil Ev (7.800 TL — Emlak Ofisi)"

	# Cift caddeli canli konut mahallesi: Ustte Arkadas #1, Senin Evin ve Satilik 2+1 Daire;
	# Altta (Alt Cadde uzerinde!) Kaptan'in Evi ve Satilik Bahceli Mustakil Ev!
	spec["buildings"] = [
		{
			"id": &"friend_home_1",
			"title": "TAKIM ARKADASININ\nEVI",
			"tex": get_building_texture_path(&"friend_home_1", is_city),
			"pos": Vector2(-176.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(92.0, top_col_h),
			"door_pos": Vector2(-176.0, top_base_y + 6.0),
			"spawn_pos": Vector2(-176.0, top_base_y + 20.0),
			"prompt": "[E] Takim Arkadasinin Evi (Kapiyi Cal)"
		},
		{
			"id": &"home",
			"title": home_title,
			"tex": get_building_texture_path(&"home", is_city),
			"pos": Vector2(-48.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(96.0, top_col_h),
			"door_pos": Vector2(-48.0, top_base_y + 6.0),
			"spawn_pos": Vector2(-48.0, top_base_y + 20.0),
			"prompt": "[E] Evine Gir (Yatak, PC & Banyo)"
		},
		{
			"id": &"home_apt",
			"title": "MODERN 2+1\nDAIRE",
			"tex": get_building_texture_path(&"home_apt", is_city),
			"pos": Vector2(108.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(96.0, top_col_h),
			"door_pos": Vector2(108.0, top_base_y + 6.0),
			"spawn_pos": Vector2(108.0, top_base_y + 20.0),
			"prompt": apt_prompt
		},
		{
			"id": &"friend_home_2",
			"title": "KAPTANIN\nEVI",
			"tex": get_building_texture_path(&"friend_home_2", is_city),
			"pos": Vector2(-168.0, bot_center_y),
			"col_size": Vector2(92.0, bot_col_h),
			"door_pos": Vector2(-168.0, 126.0),
			"spawn_pos": Vector2(-168.0, 140.0),
			"prompt": "[E] Kaptanin Evi (Kapiyi Cal)"
		},
		{
			"id": &"home_garden",
			"title": "BAHCELI\nMUSTAKIL EV",
			"tex": get_building_texture_path(&"home_garden", is_city),
			"pos": Vector2(168.0, bot_center_y),
			"col_size": Vector2(94.0, bot_col_h),
			"door_pos": Vector2(168.0, 126.0),
			"spawn_pos": Vector2(168.0, 140.0),
			"prompt": garden_prompt
		}
	]

	var props: Array[Dictionary] = [
		{ "tex": "res://assets/sprites/props/town_modern/bicycle_right.png", "pos": Vector2(16.0, -54.0), "col_size": Vector2(22.0, 8.0) },
		{ "tex": "res://assets/sprites/props/town_modern/mailbox.png", "pos": Vector2(-84.0, -24.0) if is_city else Vector2(164.0, -24.0), "col_size": Vector2(8.0, 6.0) }
	]
	if is_city:
		props.append({ "tex": "res://assets/sprites/props/phone_booth.png", "pos": Vector2(196.0, -64.0), "col_size": Vector2(12.0, 10.0) })
		props.append({ "tex": "res://assets/sprites/props/taxi_right.png", "pos": Vector2(-114.0, 22.0), "col_size": Vector2(28.0, 12.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(8.0, -24.0), "col_size": Vector2(6.0, 5.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/sign_road_parking.png", "pos": Vector2(66.0, -24.0), "col_size": Vector2(6.0, 5.0), "foot_col": true })
		props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(152.0, -24.0), "col_size": Vector2(24.0, 9.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(-144.0, -14.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(128.0, -14.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		spec["trees"] = [
			Vector2(-240.0, -118.0), Vector2(228.0, -118.0),
			Vector2(-96.0, 62.0), Vector2(96.0, 62.0)
		]
	else:
		props.append({ "tex": "res://assets/sprites/props/bike_rack.png", "pos": Vector2(192.0, -64.0), "col_size": Vector2(18.0, 10.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/bicycle_left.png", "pos": Vector2(-68.0, 42.0), "col_size": Vector2(22.0, 8.0) })
		props.append({ "tex": "res://assets/sprites/pixel16/nature/flowers_patch_yellow.png", "pos": Vector2(-82.0, 48.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })
		props.append({ "tex": "res://assets/sprites/pixel16/nature/flowers_patch_red.png", "pos": Vector2(82.0, 46.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })
		spec["trees"] = [
			Vector2(-240.0, -120.0), Vector2(-114.0, -126.0),
			Vector2(30.0, -124.0), Vector2(224.0, -116.0),
			Vector2(-96.0, 62.0), Vector2(96.0, 62.0)
		]
	if not owns_apt:
		props.append({ "tex": "res://assets/sprites/props/for_sale_sign.png", "pos": Vector2(170.0, -44.0), "col_size": Vector2(10.0, 8.0) })
	if not owns_garden:
		props.append({ "tex": "res://assets/sprites/props/for_sale_sign.png", "pos": Vector2(104.0, 120.0), "col_size": Vector2(10.0, 8.0) })
	spec["extra_props"] = props

	spec["has_car_spot"] = true
	spec["car_spot"] = Vector2(30.0, -28.0)
	spec["benches"] = [Vector2(-76.0, 90.0), Vector2(76.0, 90.0)]
	spec["lamps"] = [Vector2(-114.0, -24.0), Vector2(42.0, -24.0), Vector2(-92.0, 120.0), Vector2(92.0, 120.0)]
	spec["animals"] = [
		{ "name": "Sarman Kedi", "species": &"cat", "sheet": "res://assets/sprites/animals/cat_orange_tabby.png", "pos": Vector2(-68.0, 108.0), "rad": 16.0 },
		{ "name": "Dost Golden", "species": &"dog", "sheet": "res://assets/sprites/animals/dog_golden.png", "pos": Vector2(68.0, 108.0), "rad": 16.0 }
	]
	spec["exits"] = [
		{
			"dir": &"east",
			"target_zone": &"square",
			"target_entry": &"from_west",
			"rect": Rect2(230.0, -16.0, 32.0, 72.0),
			"sign_pos": Vector2(204.0, -22.0),
			"label": "MEYDAN ▶",
			"watch_zones": [&"square", &"north_avenue", &"club_campus", &"waterfront"]
		}
	]
	spec["spawns"] = {
		&"home": Vector2(-48.0, top_base_y + 20.0),
		&"home_apt": Vector2(108.0, top_base_y + 20.0),
		&"home_garden": Vector2(168.0, 140.0),
		&"friend_home_1": Vector2(-176.0, top_base_y + 20.0),
		&"friend_home_2": Vector2(-168.0, 140.0),
		&"from_east": Vector2(204.0, 8.0)
	}
	spec["firefly_spots"] = [Vector2(-114.0, -40.0), Vector2(0.0, 84.0), Vector2(40.0, -48.0)]
	spec["sunbeam_spots"] = [Vector2(-32.0, 8.0), Vector2(108.0, 134.0)]
	spec["anchors"] = {
		"home_door": Vector2(-48.0, top_base_y + 20.0),
		"yard_center": Vector2(0.0, 84.0)
	}

static func _fill_north_avenue_spec(spec: Dictionary, _map_id: String, is_city: bool) -> void:
	var b_h: float = 96.0 if is_city else 80.0
	var top_col_h: float = 84.0 if is_city else 70.0
	var bot_col_h: float = 80.0 if is_city else 68.0
	var top_base_y: float = -50.0
	var bot_center_y: float = 76.0 if is_city else 82.0

	var owns_villa: bool = GameState.has_item(&"home_upgrade_2")
	var villa_prompt: String = "[E] Luks Futbolcu Villana Gir" if owns_villa else "[E] SATILIK: Luks Futbolcu Villasi (12.500 TL — Emlak Ofisi)"

	# Ustte Emlak Ofisi, yaninda yeni Bulvar Bistro & Kafe, sagda Luks Villa;
	# Altta (Alt Cadde uzerinde!) Santrforun Evi ve Orta Saha Arkadasinin Evi!
	spec["buildings"] = [
		{
			"id": &"real_estate",
			"title": "EMLAK\nOFISI",
			"tex": get_building_texture_path(&"real_estate", is_city),
			"pos": Vector2(-178.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(104.0, top_col_h),
			"door_pos": Vector2(-178.0, top_base_y + 6.0),
			"spawn_pos": Vector2(-178.0, top_base_y + 20.0),
			"prompt": "[E] Emlak Ofisi'ne Gir (Satilik Evler)"
		},
		{
			"id": &"bistro_cafe",
			"title": "BULVAR BISTRO\n& KAFE",
			"tex": get_building_texture_path(&"bistro_cafe", is_city),
			"pos": Vector2(-24.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(94.0, top_col_h),
			"door_pos": Vector2(-24.0, top_base_y + 6.0),
			"spawn_pos": Vector2(-24.0, top_base_y + 20.0),
			"prompt": "[E] Bulvar Bistro & Kafe'ye Gir"
		},
		{
			"id": &"home_villa",
			"title": "LUKS FUTBOLCU\nVILLASI",
			"tex": get_building_texture_path(&"home_villa", is_city),
			"pos": Vector2(142.0, top_base_y - b_h * 0.5),
			"col_size": Vector2(110.0, top_col_h),
			"door_pos": Vector2(142.0, top_base_y + 6.0),
			"spawn_pos": Vector2(142.0, top_base_y + 20.0),
			"prompt": villa_prompt
		},
		{
			"id": &"friend_home_3",
			"title": "SANTRFORUN\nEVI",
			"tex": get_building_texture_path(&"friend_home_3", is_city),
			"pos": Vector2(-164.0, bot_center_y),
			"col_size": Vector2(92.0, bot_col_h),
			"door_pos": Vector2(-164.0, 126.0),
			"spawn_pos": Vector2(-164.0, 140.0),
			"prompt": "[E] Santrforun Evi (Kapiyi Cal)"
		},
		{
			"id": &"friend_home_4",
			"title": "ORTA SAHA\nARKADASININ EVI",
			"tex": get_building_texture_path(&"friend_home_4", is_city),
			"pos": Vector2(164.0, bot_center_y),
			"col_size": Vector2(92.0, bot_col_h),
			"door_pos": Vector2(164.0, 126.0),
			"spawn_pos": Vector2(164.0, 140.0),
			"prompt": "[E] Orta Saha Arkadasinin Evi (Kapiyi Cal)"
		}
	]

	var props: Array[Dictionary] = [
		{ "tex": "res://assets/sprites/props/bike_rack.png", "pos": Vector2(-98.0, -40.0), "col_size": Vector2(18.0, 10.0) },
		{ "tex": "res://assets/sprites/props/town_modern/bicycle_left.png", "pos": Vector2(42.0, -56.0), "col_size": Vector2(22.0, 8.0) },
		{ "tex": "res://assets/sprites/props/town_modern/mailbox.png", "pos": Vector2(-134.0, -24.0), "col_size": Vector2(8.0, 6.0) },
		{ "tex": "res://assets/sprites/pixel16/market/pot_outdoor_blue.png", "pos": Vector2(-64.0, -44.0), "col_size": Vector2(8.0, 6.0) },
		{ "tex": "res://assets/sprites/pixel16/market/pot_outdoor_orange.png", "pos": Vector2(94.0, -44.0), "col_size": Vector2(8.0, 6.0) }
	]
	if is_city:
		props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(-72.0, -24.0), "col_size": Vector2(6.0, 5.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(84.0, -24.0), "col_size": Vector2(6.0, 5.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(206.0, -24.0), "col_size": Vector2(24.0, 9.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(-54.0, 38.0), "col_size": Vector2(6.0, 5.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(54.0, 38.0), "col_size": Vector2(6.0, 5.0) })
		props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(-152.0, -14.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(112.0, -14.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
	if not owns_villa:
		props.append({ "tex": "res://assets/sprites/props/for_sale_sign.png", "pos": Vector2(214.0, -44.0), "col_size": Vector2(10.0, 8.0) })
	spec["extra_props"] = props

	spec["benches"] = [Vector2(-76.0, 86.0), Vector2(76.0, 86.0)]
	spec["lamps"] = [Vector2(-106.0, -24.0), Vector2(56.0, -24.0), Vector2(-88.0, 120.0), Vector2(88.0, 120.0)]
	spec["trees"] = [
		Vector2(-244.0, -118.0), Vector2(236.0, -118.0),
		Vector2(-96.0, 62.0), Vector2(96.0, 62.0)
	]
	spec["animals"] = [
		{ "name": "Bulvar Sercesi", "species": &"bird", "sheet": "res://assets/sprites/animals/sparrow.png", "pos": Vector2(74.0, 106.0), "rad": 14.0 }
	]
	spec["exits"] = [
		{
			"dir": &"south",
			"target_zone": &"square",
			"target_entry": &"from_north",
			"rect": Rect2(-44.0, 152.0, 88.0, 16.0),
			"sign_pos": Vector2(44.0, 112.0),
			"label": "▼ MEYDAN",
			"watch_zones": [&"square", &"residential", &"club_campus", &"waterfront"]
		}
	]
	spec["spawns"] = {
		&"from_south": Vector2(0.0, 112.0),
		&"real_estate": Vector2(-178.0, top_base_y + 20.0),
		&"bistro_cafe": Vector2(-24.0, top_base_y + 20.0),
		&"home_villa": Vector2(142.0, top_base_y + 20.0),
		&"friend_home_3": Vector2(-164.0, 140.0),
		&"friend_home_4": Vector2(164.0, 140.0)
	}
	spec["firefly_spots"] = [Vector2(-76.0, 84.0), Vector2(76.0, 84.0)]
	spec["sunbeam_spots"] = [Vector2(0.0, 16.0), Vector2(142.0, 8.0)]
	spec["anchors"] = {
		"avenue_center": Vector2(0.0, 12.0),
		"real_estate_door": Vector2(-178.0, top_base_y + 20.0)
	}

static func _fill_square_spec(spec: Dictionary, map_id: String, is_city: bool, wf_title: String) -> void:
	var b_h: float = 96.0 if is_city else 80.0
	var b_col_h: float = 86.0 if is_city else 72.0
	var base_y: float = -16.0

	# Ortadan Kuzey Bulvari (+Emlak & Rezidanslar) acik kalsin diye binalari dengeli yerlestir!
	spec["buildings"] = [
		{
			"id": &"press_center",
			"title": "BASIN\nMERKEZI" if is_city else "GAZETECILIK\nMERKEZI",
			"tex": get_building_texture_path(&"press_center", is_city),
			"pos": Vector2(-194.0, base_y - b_h * 0.5),
			"col_size": Vector2(92.0, b_col_h),
			"door_pos": Vector2(-194.0, base_y + 6.0),
			"spawn_pos": Vector2(-194.0, base_y + 20.0),
			"prompt": "[E] Basin Merkezi'ne Gir"
		},
		{
			"id": &"sport_shop",
			"title": "SPOR\nMEGASTORE" if is_city else "KRAMPON &\nSPOR MAGAZASI",
			"tex": get_building_texture_path(&"sport_shop", is_city),
			"pos": Vector2(-94.0, base_y - b_h * 0.5),
			"col_size": Vector2(92.0, b_col_h),
			"door_pos": Vector2(-94.0, base_y + 6.0),
			"spawn_pos": Vector2(-94.0, base_y + 20.0),
			"prompt": "[E] Spor Magazasi'na Gir"
		},
		{
			"id": &"corner_cafe",
			"title": "THE PITCH & PINT\nPUB" if GameState.current_country_code != "TR" else ("KOSE PUB\n(CAY & 21)" if is_city else "KOSE KAHVE\n(CAY & 21)"),
			"tex": get_building_texture_path(&"corner_cafe", is_city),
			"pos": Vector2(104.0, base_y - b_h * 0.5),
			"col_size": Vector2(92.0, b_col_h),
			"door_pos": Vector2(104.0, base_y + 6.0),
			"spawn_pos": Vector2(104.0, base_y + 20.0),
			"prompt": "[E] Pub'a Gir (Icecek & 21)" if GameState.current_country_code != "TR" else "[E] Kose Kahve'ye Gir"
		},
		{
			"id": &"hospital",
			"title": "SEHIR\nHASTANESI",
			"tex": get_building_texture_path(&"hospital", is_city),
			"pos": Vector2(204.0, base_y - b_h * 0.5),
			"col_size": Vector2(84.0, b_col_h),
			"door_pos": Vector2(204.0, base_y + 6.0),
			"spawn_pos": Vector2(204.0, base_y + 20.0),
			"prompt": "[E] Sehir Hastanesi'ne Gir (Tedavi & Fizik Tedavi)"
		}
	]
	spec["decor_buildings"] = []

	spec["has_fountain"] = true
	spec["fountain_pos"] = Vector2(-116.0, 114.0)
	spec["benches"] = [Vector2(-180.0, 114.0), Vector2(116.0, 112.0)]
	spec["lamps"] = [
		Vector2(-46.0, 6.0), Vector2(46.0, 6.0),
		Vector2(-68.0, 96.0), Vector2(68.0, 96.0)
	]
	spec["extra_props"] = [
		{ "tex": "res://assets/sprites/props/town_modern/newspaper_box.png", "pos": Vector2(-226.0, -8.0), "col_size": Vector2(10.0, 8.0) },
		{ "tex": "res://assets/sprites/props/newspaper_box.png", "pos": Vector2(-144.0, -8.0), "col_size": Vector2(12.0, 12.0) },
		{ "tex": "res://assets/sprites/props/shop_crates.png", "pos": Vector2(-126.0, -6.0), "col_size": Vector2(20.0, 14.0) },
		{ "tex": "res://assets/sprites/props/bike_rack.png", "pos": Vector2(160.0, -6.0), "col_size": Vector2(18.0, 10.0) }
	]
	spec["special_zones"] = [
		{
			"id": &"side_job_shop",
			"pos": Vector2(-144.0, 14.0),
			"radius": 24.0,
			"prompt": "[E] Spor Magazasi Depo Vardiyasi (+4 Saat -> +140 TL, -22 Enerji, +8 Stres)"
		}
	]
	if is_city:
		var sq_props: Array = spec["extra_props"] as Array
		sq_props.append({ "tex": "res://assets/sprites/props/phone_booth.png", "pos": Vector2(54.0, -8.0), "col_size": Vector2(12.0, 10.0) })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(-114.0, 14.0), "col_size": Vector2(6.0, 5.0) })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(140.0, 12.0), "col_size": Vector2(6.0, 5.0) })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(150.0, 102.0), "col_size": Vector2(24.0, 9.0) })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/sign_road_crossing.png", "pos": Vector2(36.0, -34.0), "col_size": Vector2(6.0, 5.0), "foot_col": true })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(-88.0, 34.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		sq_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(92.0, 34.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		if map_id == "city_metropolis" or map_id == "city_industrial":
			sq_props.append({ "tex": "res://assets/sprites/props/taxi_right.png", "pos": Vector2(168.0, 56.0), "col_size": Vector2(28.0, 12.0) })
		spec["traffic_lights"] = [
			{ "pos": Vector2(-36.0, -6.0), "phase": 0.0 },
			{ "pos": Vector2(52.0, 102.0), "phase": 4.5 }
		]
	else:
		var sq_town_props: Array = spec["extra_props"] as Array
		sq_town_props.append({ "tex": "res://assets/sprites/pixel16/nature/flowers_patch_yellow.png", "pos": Vector2(-164.0, 134.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })
		sq_town_props.append({ "tex": "res://assets/sprites/pixel16/nature/flowers_patch_pink.png", "pos": Vector2(146.0, 134.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })

	var sq_pigeons: Array[Dictionary] = [
		{ "pos": Vector2(-146.0, 108.0), "rad": 14.0, "facing_right": true },
		{ "pos": Vector2(-134.0, 134.0), "rad": 14.0, "facing_right": false },
		{ "pos": Vector2(-94.0, 132.0), "rad": 14.0, "facing_right": false }
	]
	if is_city:
		sq_pigeons.append({ "pos": Vector2(94.0, 130.0), "rad": 14.0, "facing_right": true })
	spec["pigeons"] = sq_pigeons

	spec["trees"] = [
		Vector2(-244.0, -96.0), Vector2(246.0, -96.0),
		Vector2(-228.0, 126.0), Vector2(228.0, 126.0)
	]
	if map_id == "city_boulevard":
		(spec["trees"] as Array).append_array([Vector2(-68.0, 126.0), Vector2(68.0, 126.0)])

	spec["npcs"] = [
		{ "id": &"mate_striker", "pos": Vector2(-72.0, 114.0) }
	]
	spec["animals"] = [
		{ "name": "Kasaba Sercesi", "species": &"bird", "sheet": "res://assets/sprites/animals/sparrow.png", "pos": Vector2(162.0, 118.0), "rad": 16.0 }
	]

	var wf_short: String = wf_title.split(" ")[0]
	if wf_title.length() <= 16:
		wf_short = wf_title
	else:
		wf_short = wf_title.substr(0, 15)

	spec["exits"] = [
		{
			"dir": &"north",
			"target_zone": &"north_avenue",
			"target_entry": &"from_south",
			"rect": Rect2(-44.0, -166.0, 88.0, 28.0),
			"sign_pos": Vector2(38.0, -134.0),
			"label": "▲ EMLAK & EVLER",
			"watch_zones": [&"north_avenue"]
		},
		{
			"dir": &"west",
			"target_zone": &"residential",
			"target_entry": &"from_east",
			"rect": Rect2(-262.0, 16.0, 32.0, 82.0),
			"sign_pos": Vector2(-206.0, 8.0),
			"label": "◀ MAHALLE",
			"watch_zones": [&"residential"]
		},
		{
			"dir": &"east",
			"target_zone": &"club_campus",
			"target_entry": &"from_west",
			"rect": Rect2(230.0, 16.0, 32.0, 82.0),
			"sign_pos": Vector2(192.0, 8.0),
			"label": "KULUP ▶",
			"watch_zones": [&"club_campus"]
		},
		{
			"dir": &"south",
			"target_zone": &"waterfront",
			"target_entry": &"from_north",
			"rect": Rect2(-44.0, 136.0, 88.0, 28.0),
			"sign_pos": Vector2(38.0, 120.0),
			"label": "▼ " + wf_short,
			"watch_zones": [&"waterfront"]
		}
	]
	spec["spawns"] = {
		&"from_north": Vector2(0.0, -108.0),
		&"from_west": Vector2(-196.0, 56.0),
		&"from_east": Vector2(196.0, 56.0),
		&"from_south": Vector2(0.0, 108.0),
		&"press_center": Vector2(-194.0, base_y + 20.0),
		&"sport_shop": Vector2(-94.0, base_y + 20.0),
		&"corner_cafe": Vector2(104.0, base_y + 20.0),
		&"hospital": Vector2(204.0, base_y + 20.0)
	}
	spec["firefly_spots"] = [Vector2(-116.0, 114.0), Vector2(138.0, 116.0)]
	spec["sunbeam_spots"] = [Vector2(-108.0, 92.0), Vector2(16.0, 32.0)]
	spec["anchors"] = {
		"square_center": Vector2(0.0, 56.0),
		"fountain": Vector2(-116.0, 114.0)
	}

static func _fill_club_campus_spec(spec: Dictionary, _map_id: String, is_city: bool) -> void:
	var b_h: float = 96.0 if is_city else 80.0
	var b_col_h: float = 86.0 if is_city else 72.0

	spec["buildings"] = [
		{
			"id": &"clubhouse",
			"title": "KULUP HQ\nPLAZA" if is_city else "KULUP EVI\n(MAVI LOKAL)",
			"tex": get_building_texture_path(&"clubhouse", is_city),
			"pos": Vector2(-88.0, -b_h * 0.5),
			"col_size": Vector2(120.0, b_col_h),
			"door_pos": Vector2(-88.0, 6.0),
			"spawn_pos": Vector2(-88.0, 22.0),
			"prompt": "[E] Kulup Evi'ne Gir"
		},
		{
			"id": &"halisaha_arena",
			"title": "GECE\nHALISAHA ARENA",
			"tex": get_building_texture_path(&"halisaha_arena", is_city),
			"pos": Vector2(146.0, 82.0),
			"col_size": Vector2(96.0, 66.0),
			"door_pos": Vector2(146.0, 124.0),
			"spawn_pos": Vector2(146.0, 138.0),
			"prompt": "[E] Halisaha Arena'ya Gir (Gece Maci & Sut Calismasi)"
		}
	]
	spec["bus_stop"] = {
		"shelter_pos": Vector2(72.0, -14.0),
		"bus_pos": Vector2(136.0, -10.0),
		"label_pos": Vector2(44.0, -52.0),
		"zone_pos": Vector2(92.0, 18.0),
		"spawn_pos": Vector2(86.0, 36.0),
		"title": "STADYUM EKSPRES\n(IDMAN & MAC)" if is_city else "OTOBUS DURAGI\n(STADYUM & IDMAN)"
	}
	if is_city:
		spec["decor_buildings"] = [
			{ "tex": "res://assets/sprites/buildings/city_decor_concrete.png", "pos": Vector2(204.0, -56.0), "col_size": Vector2(88.0, 86.0) }
		]
	var cc_props: Array[Dictionary] = [
		{ "tex": "res://assets/sprites/props/town_modern/road_barrier.png", "pos": Vector2(214.0, 42.0), "col_size": Vector2(26.0, 8.0) },
		{ "tex": "res://assets/sprites/props/town_modern/traffic_cone.png", "pos": Vector2(196.0, 26.0), "col_size": Vector2(8.0, 6.0) },
		{ "tex": "res://assets/sprites/props/town_modern/bicycle_right.png", "pos": Vector2(-4.0, -34.0), "col_size": Vector2(22.0, 8.0) },
		{ "tex": "res://assets/sprites/pixel16/market/water_bucket.png", "pos": Vector2(106.0, 128.0), "col_size": Vector2(8.0, 6.0) }
	]
	if is_city:
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(-42.0, 14.0), "col_size": Vector2(6.0, 5.0) })
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(-184.0, 82.0), "col_size": Vector2(24.0, 9.0) })
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(28.0, 82.0), "col_size": Vector2(6.0, 5.0) })
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/sign_road_crossing.png", "pos": Vector2(-152.0, 82.0), "col_size": Vector2(6.0, 5.0), "foot_col": true })
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(-108.0, 36.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		cc_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(16.0, 36.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
		spec["traffic_lights"] = [
			{ "pos": Vector2(-26.0, 82.0), "phase": 1.8 }
		]
	spec["extra_props"] = cc_props
	spec["benches"] = [Vector2(-96.0, 114.0), Vector2(42.0, 114.0)]
	spec["lamps"] = [Vector2(-168.0, 14.0), Vector2(-8.0, 14.0), Vector2(174.0, 14.0), Vector2(0.0, 96.0)]
	spec["trees"] = [
		Vector2(-224.0, -104.0), Vector2(-216.0, 120.0), Vector2(226.0, 120.0), Vector2(-12.0, 124.0)
	]
	spec["npcs"] = [
		{ "id": &"mate_mid", "pos": Vector2(12.0, 98.0) }
	]
	spec["exits"] = [
		{
			"dir": &"west",
			"target_zone": &"square",
			"target_entry": &"from_east",
			"rect": Rect2(-262.0, 16.0, 32.0, 82.0),
			"sign_pos": Vector2(-206.0, 8.0),
			"label": "◀ MEYDAN",
			"watch_zones": [&"square", &"residential", &"waterfront"]
		}
	]
	spec["spawns"] = {
		&"from_west": Vector2(-196.0, 56.0),
		&"clubhouse": Vector2(-88.0, 22.0),
		&"bus_stop": Vector2(86.0, 36.0),
		&"halisaha_arena": Vector2(146.0, 138.0)
	}
	spec["firefly_spots"] = [Vector2(-148.0, 114.0), Vector2(144.0, 114.0)]
	spec["sunbeam_spots"] = [Vector2(-12.0, 24.0)]
	spec["anchors"] = {
		"bus_stop": Vector2(86.0, 36.0),
		"clubhouse_door": Vector2(-88.0, 22.0)
	}

static func _fill_waterfront_spec(spec: Dictionary, _map_id: String, is_city: bool, wf_kind: String) -> void:
	var b_h: float = 96.0 if is_city else 80.0
	var b_col_h: float = 86.0 if is_city else 72.0
	var base_y: float = -24.0

	spec["buildings"] = [
		{
			"id": &"gol_cafe",
			"title": "MARINA\nGOL KAFE" if wf_kind == "marina" else ("RIHTIM\nGOL KAFE" if wf_kind == "docklands" else "GOL KAFE"),
			"tex": get_building_texture_path(&"gol_cafe", is_city),
			"pos": Vector2(-120.0, base_y - b_h * 0.5),
			"col_size": Vector2(104.0, b_col_h),
			"door_pos": Vector2(-120.0, base_y + 6.0),
			"spawn_pos": Vector2(-120.0, base_y + 20.0),
			"prompt": "[E] Gol Kafe'ye Gir"
		},
		{
			"id": &"nightclub",
			"title": "METROPOL\nNEON KULUP" if wf_kind == "neon_strip" else "NEON GECE\nKULUBU",
			"tex": get_building_texture_path(&"nightclub", is_city),
			"pos": Vector2(124.0, base_y - b_h * 0.5),
			"col_size": Vector2(120.0, b_col_h),
			"door_pos": Vector2(124.0, base_y + 6.0),
			"spawn_pos": Vector2(124.0, base_y + 20.0),
			"prompt": "[E] Neon Gece Kulubu'ne Gir"
		}
	]

	# Gol Kafe batısında kuytu Arka Sokak (Aldatan Eş Perde 3 için!)
	spec["special_zones"] = [
		{
			"id": &"cafe_back_alley",
			"pos": Vector2(-214.0, -28.0),
			"radius": 26.0,
			"prompt": "[E] Kafe Arka Sokagi",
			"ground_label": "ARKA\nSOKAK",
			"label_pos": Vector2(-244.0, -52.0)
		},
		{
			"id": &"side_job_harbor",
			"pos": Vector2(174.0, 18.0),
			"radius": 26.0,
			"prompt": "[E] Liman Kasa Vardiyasi (+4 Saat -> +160 TL, -28 Enerji, +10 Stres)"
		}
	]
	spec["extra_props"] = [
		{ "tex": "res://assets/sprites/props/dumpster.png", "pos": Vector2(-228.0, -68.0), "col_size": Vector2(16.0, 12.0) },
		{ "tex": "res://assets/sprites/props/harbor_crates.png", "pos": Vector2(186.0, 0.0), "col_size": Vector2(34.0, 16.0) }
	]

	spec["neon_glows"] = [
		{ "tex": "res://assets/sprites/lights/glow_pink_128.png", "pos": Vector2(88.0, base_y - 4.0), "col": Color(1.0, 0.40, 0.82, 0.30) },
		{ "tex": "res://assets/sprites/lights/glow_cyan_128.png", "pos": Vector2(160.0, base_y - 4.0), "col": Color(0.30, 0.92, 1.0, 0.28) }
	]
	spec["lamps"] = [Vector2(-60.0, 10.0), Vector2(56.0, 10.0), Vector2(-196.0, 10.0), Vector2(204.0, 10.0)]

	# 6 Arketipe göre alt yarı özelleşmesi!
	var wf_props: Array = spec["extra_props"] as Array
	match wf_kind:
		"beach":
			# Güneyde kumsal (y=2..4) + animasyonlu deniz (y=5..9) + babayla oturulan gerçek sahil bankı (-95, 10)!
			spec["benches"] = [Vector2(-95.0, 8.0), Vector2(-160.0, 36.0), Vector2(124.0, 18.0), Vector2(160.0, 38.0)]
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_closed.png", "pos": Vector2(48.0, 56.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/fish_bucket.png", "pos": Vector2(64.0, 62.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_water.png", "pos": Vector2(-48.0, 60.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/grass_reeds_spring.png", "pos": Vector2(-202.0, 66.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/grass_reeds_spring.png", "pos": Vector2(196.0, 66.0), "col_size": Vector2.ZERO, "z_index": -3, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(-198.0, 92.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_1.png", "pos": Vector2(-214.0, 96.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(-146.0, 86.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_2.png", "pos": Vector2(-132.0, 92.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(156.0, 88.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_1.png", "pos": Vector2(194.0, 90.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_2.png", "pos": Vector2(140.0, 94.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(210.0, 94.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(-172.0, 118.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(176.0, 126.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			spec["water_ducks"] = [
				{ "pos": Vector2(88.0, 106.0), "min_x": 52.0, "max_x": 126.0, "speed": 10.5, "dir": 1.0, "scale": 0.62 }
			]
			spec["trees"] = [Vector2(-232.0, -104.0), Vector2(232.0, -104.0), Vector2(-224.0, 44.0), Vector2(224.0, 44.0)]
			spec["animals"] = [
				{ "name": "Pamuk Kedi", "species": &"cat", "sheet": "res://assets/sprites/animals/cat_calico.png", "pos": Vector2(-92.0, 52.0), "rad": 18.0 }
			]
			# İskele hariç deniz çarpışmaları (y >= 80)
			spec["water_blockers"] = [
				Rect2(-256.0, 80.0, 224.0, 80.0),   # Sol deniz
				Rect2(32.0, 80.0, 224.0, 80.0),     # Sağ deniz
				Rect2(-32.0, 144.0, 64.0, 16.0)     # İskele ucu sınırı
			]
			spec["firefly_spots"] = [Vector2(-148.0, 44.0), Vector2(148.0, 44.0), Vector2(0.0, 96.0)]
			spec["sunbeam_spots"] = [Vector2(0.0, 56.0), Vector2(-132.0, 32.0)]

		"river":
			# Ortadan akan animasyonlu nehir (y=2..5 -> 32..96px) + 2 yürüyebilir köprü (x=-9..-7 ve x=6..8) + güney parkı!
			spec["benches"] = [Vector2(-4.0, 120.0), Vector2(-176.0, 124.0), Vector2(176.0, 124.0)]
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_water.png", "pos": Vector2(-146.0, 112.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/water_bucket.png", "pos": Vector2(150.0, 112.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_1.png", "pos": Vector2(-208.0, 52.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_2.png", "pos": Vector2(-188.0, 76.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_1.png", "pos": Vector2(184.0, 54.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_cattails_2.png", "pos": Vector2(206.0, 78.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(-74.0, 48.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(68.0, 82.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/lilypad_flower.png", "pos": Vector2(-42.0, 74.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/lilypad_flower.png", "pos": Vector2(44.0, 52.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/lilypad_pair.png", "pos": Vector2(-168.0, 62.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/lilypad_pair.png", "pos": Vector2(166.0, 68.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(0.0, 82.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			spec["water_ducks"] = [
				{ "pos": Vector2(0.0, 60.0), "min_x": -58.0, "max_x": 56.0, "speed": 11.0, "dir": -1.0, "scale": 0.62 }
			]
			spec["trees"] = [
				Vector2(-232.0, -104.0), Vector2(232.0, -104.0),
				Vector2(-224.0, 128.0), Vector2(-80.0, 132.0), Vector2(76.0, 132.0), Vector2(224.0, 128.0)
			]
			spec["animals"] = [
				{ "name": "Pamuk Kedi", "species": &"cat", "sheet": "res://assets/sprites/animals/cat_calico.png", "pos": Vector2(-12.0, 134.0), "rad": 18.0 }
			]
			# Köprüler (-144..-96 ve +96..+144) hariç nehir su çarpışmaları!
			spec["water_blockers"] = [
				Rect2(-256.0, 32.0, 112.0, 64.0),   # Sol nehir
				Rect2(-96.0, 32.0, 192.0, 64.0),    # Orta nehir
				Rect2(144.0, 32.0, 112.0, 64.0)     # Sağ nehir
			]
			spec["firefly_spots"] = [Vector2(0.0, 64.0), Vector2(-120.0, 120.0), Vector2(120.0, 120.0)]
			spec["sunbeam_spots"] = [Vector2(-120.0, 64.0), Vector2(120.0, 64.0)]

		"bazaar":
			# Tarihi taş pazar caddesi + güneyde çınaraltı parkı
			spec["benches"] = [Vector2(-116.0, 64.0), Vector2(116.0, 64.0), Vector2(0.0, 122.0)]
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/crates_tarp.png", "pos": Vector2(-196.0, 68.0), "col_size": Vector2(36.0, 14.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_closed.png", "pos": Vector2(-164.0, 72.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/crate_tomatoes.png", "pos": Vector2(172.0, 68.0), "col_size": Vector2(12.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/crate_watermelons.png", "pos": Vector2(192.0, 68.0), "col_size": Vector2(12.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/pot_outdoor_orange.png", "pos": Vector2(-42.0, 122.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/pot_outdoor_blue.png", "pos": Vector2(42.0, 122.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/bicycle_left.png", "pos": Vector2(-38.0, -20.0), "col_size": Vector2(22.0, 8.0) })
			spec["trees"] = [
				Vector2(-232.0, -104.0), Vector2(232.0, -104.0),
				Vector2(-216.0, 122.0), Vector2(-124.0, 126.0), Vector2(124.0, 126.0), Vector2(216.0, 122.0)
			]
			spec["animals"] = [
				{ "name": "Pamuk Kedi", "species": &"cat", "sheet": "res://assets/sprites/animals/cat_calico.png", "pos": Vector2(-56.0, 74.0), "rad": 18.0 }
			]
			spec["firefly_spots"] = [Vector2(-120.0, 112.0), Vector2(120.0, 112.0)]
			spec["sunbeam_spots"] = [Vector2(0.0, 48.0)]

		"docklands":
			# Tuğla liman rıhtımı + demir korkuluklar + koyu kanal suyu (y >= 80)
			spec["benches"] = [Vector2(-95.0, 8.0), Vector2(128.0, 38.0)]
			wf_props.append({ "tex": "res://assets/sprites/props/phone_booth.png", "pos": Vector2(-56.0, 14.0), "col_size": Vector2(12.0, 10.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/taxi_right.png", "pos": Vector2(188.0, 36.0), "col_size": Vector2(28.0, 12.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/crates_tarp.png", "pos": Vector2(-196.0, 52.0), "col_size": Vector2(36.0, 14.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_closed.png", "pos": Vector2(-164.0, 54.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/fish_bucket.png", "pos": Vector2(-148.0, 56.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/road_barrier.png", "pos": Vector2(224.0, 52.0), "col_size": Vector2(26.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/traffic_cone.png", "pos": Vector2(204.0, 56.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(-40.0, 52.0), "col_size": Vector2(24.0, 9.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(84.0, 52.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(-218.0, 92.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(216.0, 94.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_wide.png", "pos": Vector2(-140.0, 108.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(110.0, 118.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			spec["trees"] = [Vector2(-232.0, -104.0), Vector2(232.0, -104.0)]
			spec["water_blockers"] = [Rect2(-256.0, 72.0, 512.0, 88.0)]
			spec["firefly_spots"] = []
			spec["sunbeam_spots"] = [Vector2(0.0, 28.0)]

		"marina":
			# Mozaik Akdeniz marina kordonu + iskele (x=-2..1, y=4..7) + parlak deniz!
			spec["benches"] = [Vector2(-95.0, 8.0), Vector2(128.0, 32.0)]
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/barrel_water.png", "pos": Vector2(-54.0, 54.0), "col_size": Vector2(10.0, 8.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/market/fish_bucket.png", "pos": Vector2(54.0, 54.0), "col_size": Vector2(8.0, 6.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(-34.0, 56.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(34.0, 56.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(-146.0, 52.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(160.0, 52.0), "col_size": Vector2(24.0, 9.0) })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(-206.0, 94.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_reeds.png", "pos": Vector2(204.0, 92.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(-142.0, 114.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/pixel16/nature/water_rock_small.png", "pos": Vector2(158.0, 122.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			spec["water_ducks"] = [
				{ "pos": Vector2(-84.0, 102.0), "min_x": -124.0, "max_x": -48.0, "speed": 10.0, "dir": 1.0, "scale": 0.62 }
			]
			spec["trees"] = [Vector2(-232.0, -104.0), Vector2(232.0, -104.0), Vector2(-196.0, 36.0), Vector2(196.0, 36.0)]
			spec["animals"] = [
				{ "name": "Pamuk Kedi", "species": &"cat", "sheet": "res://assets/sprites/animals/cat_calico.png", "pos": Vector2(-84.0, 44.0), "rad": 18.0 }
			]
			spec["water_blockers"] = [
				Rect2(-256.0, 72.0, 224.0, 88.0),
				Rect2(32.0, 72.0, 224.0, 88.0),
				Rect2(-32.0, 132.0, 64.0, 28.0)
			]
			spec["firefly_spots"] = [Vector2(-128.0, 42.0), Vector2(128.0, 42.0)]
			spec["sunbeam_spots"] = [Vector2(0.0, 56.0), Vector2(120.0, 28.0)]

		"neon_strip":
			# Yoğun metropol gece hayatı caddesi + çift sıra neon ışık + şehir taksisi!
			spec["benches"] = [Vector2(-116.0, 112.0), Vector2(116.0, 112.0)]
			wf_props.append({ "tex": "res://assets/sprites/props/taxi_right.png", "pos": Vector2(-140.0, 64.0), "col_size": Vector2(28.0, 12.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/phone_booth.png", "pos": Vector2(60.0, 112.0), "col_size": Vector2(12.0, 10.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(-40.0, 102.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/bollard.png", "pos": Vector2(84.0, -4.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(-84.0, 102.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/parking_meter.png", "pos": Vector2(144.0, 102.0), "col_size": Vector2(6.0, 5.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/recycling_bins.png", "pos": Vector2(-184.0, 104.0), "col_size": Vector2(24.0, 9.0) })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/sign_road_crossing.png", "pos": Vector2(38.0, -6.0), "col_size": Vector2(6.0, 5.0), "foot_col": true })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(-88.0, 38.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			wf_props.append({ "tex": "res://assets/sprites/props/town_modern/drain.png", "pos": Vector2(88.0, 38.0), "col_size": Vector2.ZERO, "z_index": -5, "no_shadow": true })
			spec["traffic_lights"] = [
				{ "pos": Vector2(-38.0, -6.0), "phase": 0.0 },
				{ "pos": Vector2(38.0, 102.0), "phase": 4.5 }
			]
			(spec["lamps"] as Array).append_array([Vector2(-124.0, 96.0), Vector2(124.0, 96.0)])
			(spec["neon_glows"] as Array).append({ "tex": "res://assets/sprites/lights/glow_violet_128.png", "pos": Vector2(0.0, 48.0), "col": Color(0.62, 0.34, 1.0, 0.24) })
			spec["trees"] = [Vector2(-228.0, 116.0), Vector2(228.0, 116.0)]
			spec["firefly_spots"] = []
			spec["sunbeam_spots"] = [Vector2(0.0, 40.0)]

	spec["exits"] = [
		{
			"dir": &"north",
			"target_zone": &"square",
			"target_entry": &"from_south",
			"rect": Rect2(-44.0, -166.0, 88.0, 28.0),
			"sign_pos": Vector2(38.0, -138.0),
			"label": "▲ MEYDAN",
			"watch_zones": [&"square", &"residential", &"club_campus"]
		}
	]
	spec["spawns"] = {
		&"from_north": Vector2(0.0, -112.0),
		&"gol_cafe": Vector2(-120.0, base_y + 20.0),
		&"nightclub": Vector2(124.0, base_y + 20.0),
		&"cafe_back_alley": Vector2(-202.0, -14.0)
	}
	spec["anchors"] = {
		"cafe_door": Vector2(-120.0, base_y + 20.0),
		"nightclub_door": Vector2(124.0, base_y + 20.0),
		"back_alley": Vector2(-214.0, -28.0),
		"promenade_center": Vector2(0.0, 20.0)
	}

# ==============================================================================
# TILEMAP BOYAMA MOTORU (GroundLayer + DecorLayer + Animasyonlu Su Hücreleri)
# ==============================================================================
static func paint_zone_tiles(
	ground: TileMapLayer,
	decor: TileMapLayer,
	map_id: String,
	zone_id: StringName
) -> Array[Vector2i]:
	ground.clear()
	decor.clear()
	var water_cells: Array[Vector2i] = []
	var meta: Dictionary = GameState.get_map_meta(map_id)
	var is_city: bool = (str(meta.get("tier", "town")) == "city")
	var wf_kind: String = str(meta.get("waterfront_kind", "beach"))

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(map_id + "_" + String(zone_id))

	# 1. Taban Dolgu: Şehirlerde temiz kaldırım/çim park; kasabalarda canlı çim!
	for y in range(TILE_MIN_Y - 1, TILE_MAX_Y + 2):
		for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
			if is_city:
				var c_tile: Vector2i = T_PLAZA_GREY if map_id == "city_metropolis" else T_SIDEWALK
				if map_id == "city_boulevard":
					c_tile = T_PLAZA_GREY_2 if ((x + y) % 2 == 0) else T_SIDEWALK
				ground.set_cell(Vector2i(x, y), 0, c_tile)
			else:
				var r: float = rng.randf()
				var g_tile: Vector2i = T_GRASS_1
				if map_id == "town_river" and r < 0.14:
					g_tile = T_AUTUMN_1
				elif r < 0.14:
					g_tile = T_GRASS_TUFT
				elif r < 0.18:
					g_tile = T_GRASS_FLOWER_Y
				elif r < 0.21:
					g_tile = T_GRASS_FLOWER_B if map_id == "town_coastal" else T_GRASS_FLOWER_R
				elif r < 0.35:
					g_tile = T_GRASS_3
				ground.set_cell(Vector2i(x, y), 0, g_tile)

	match zone_id:
		&"residential":
			_paint_residential(ground, decor, is_city, map_id)
		&"north_avenue":
			_paint_north_avenue(ground, decor, is_city, map_id)
		&"square":
			_paint_square(ground, decor, is_city, map_id)
		&"club_campus":
			_paint_club_campus(ground, decor, is_city, map_id)
		&"waterfront":
			_paint_waterfront(ground, decor, is_city, wf_kind, water_cells)

	return water_cells

static func _paint_horizontal_road(ground: TileMapLayer, x_from: int, x_to: int, y_top: int, is_city: bool) -> void:
	for x in range(x_from, x_to + 1):
		ground.set_cell(Vector2i(x, y_top - 1), 0, T_CURB_TOP)
		ground.set_cell(Vector2i(x, y_top), 0, T_ASPHALT)
		ground.set_cell(Vector2i(x, y_top + 1), 0, T_ASPHALT_DASH_H)
		ground.set_cell(Vector2i(x, y_top + 2), 0, T_ASPHALT)
		ground.set_cell(Vector2i(x, y_top + 3), 0, T_CURB_BOT)
		if is_city and x % 9 == 0:
			ground.set_cell(Vector2i(x, y_top + 1), 0, T_ASPHALT)

static func _paint_residential(ground: TileMapLayer, decor: TileMapLayer, is_city: bool, map_id: String) -> void:
	# 1. Ust Ana Mahalle Caddesi (asfalt y = -1..1, ust/alt kaldirim borduru y = -2 ve y = 2) -> Dogu cikisina baglanir
	_paint_horizontal_road(ground, -15, TILE_MAX_X + 1, -1, is_city)
	# Ust evlerin on kaldirimi (Arkadas #1, Senin Evin, Satilik Modern 2+1 Daire)
	for y in range(-5, -2):
		for x in range(-15, 13):
			ground.set_cell(Vector2i(x, y), 0, T_SIDEWALK if is_city else T_PLAZA_GREY)
	# Araba park cebi (Senin Evin ile 2+1 Daire arasindaki bosluk: x = 0..3, y = -2)
	for x in range(0, 4):
		ground.set_cell(Vector2i(x, -2), 0, T_PARKING_H)

	# 2. Guney Alt Evler Onu Asfalt Alt Cadde (y = 7 kaldirim/bordur, y = 8 cizgili asfalt, y = 9 alt bordur)
	for x in range(-15, 15):
		ground.set_cell(Vector2i(x, 7), 0, T_CURB_TOP)
		ground.set_cell(Vector2i(x, 8), 0, T_ASPHALT_DASH_H)
		ground.set_cell(Vector2i(x, 9), 0, T_CURB_BOT)
	# Sol ve sag kenar yaya baglantilari (ust cadde <-> alt cadde dongusu!)
	for y in range(2, 8):
		ground.set_cell(Vector2i(-15, y), 0, T_SIDEWALK)
		ground.set_cell(Vector2i(14, y), 0, T_SIDEWALK)

	# 3. Orta Dikey Baglanti Caddesi + Mini Park Meydani (ust caddeden alt caddeye dogrudan yol!)
	for y in range(2, 9):
		ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
		for x in range(-2, 2):
			var c_tile: Vector2i = T_ASPHALT if is_city else (T_COBBLE_1 if map_id != "town_inland" else T_PLAZA_RED)
			ground.set_cell(Vector2i(x, y), 0, c_tile)
		ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)
	for x in range(-2, 2):
		ground.set_cell(Vector2i(x, 1), 0, T_ZEBRA_V)
		ground.set_cell(Vector2i(x, 8), 0, T_ASPHALT)

	# 4. Ev onu detaylari (kapilari ve alt caddeyi kesinlikle kapatmadan!)
	if not is_city:
		decor.set_cell(Vector2i(-15, -3), 0, T_MAILBOX)
		decor.set_cell(Vector2i(-7, -3), 0, T_MAILBOX)
		decor.set_cell(Vector2i(3, -3), 0, T_MAILBOX)
		decor.set_cell(Vector2i(-14, 7), 0, T_MAILBOX)
		decor.set_cell(Vector2i(13, 7), 0, T_MAILBOX)
		decor.set_cell(Vector2i(-4, 4), 0, T_FLOWER_RED)
		decor.set_cell(Vector2i(3, 4), 0, T_FLOWER_YEL)
		decor.set_cell(Vector2i(13, -3), 0, T_BUSH_FLOWER)
	else:
		decor.set_cell(Vector2i(-4, 4), 0, T_PLANTER_SHRUB)
		decor.set_cell(Vector2i(3, 4), 0, T_PLANTER_SHRUB)
		decor.set_cell(Vector2i(-14, -2), 0, T_TRASH_CAN)
		decor.set_cell(Vector2i(11, -2), 0, T_HYDRANT)
		decor.set_cell(Vector2i(0, 0), 0, T_MANHOLE)

static func _paint_north_avenue(ground: TileMapLayer, decor: TileMapLayer, is_city: bool, map_id: String) -> void:
	# 1. Ust Yatay Rezidans Bulvari (asfalt y = -1..1, bordurler y = -2 ve y = 2)
	_paint_horizontal_road(ground, -15, 14, -1, is_city)
	# Ust bina onu sik kaldirim (Emlak Ofisi, Bulvar Bistro & Kafe, Luks Villa)
	for y in range(-5, -2):
		for x in range(-15, 15):
			var sw: Vector2i = T_PLAZA_RED_2 if map_id == "city_boulevard" else (T_PLAZA_GREY_2 if is_city else T_PLAZA_GREY)
			ground.set_cell(Vector2i(x, y), 0, sw)

	# 2. Guney Alt Cadde — Santrforun Evi ve Orta Saha Arkadasinin Evi onunde acik asfalt yol!
	for x in range(-15, 15):
		ground.set_cell(Vector2i(x, 7), 0, T_CURB_TOP)
		ground.set_cell(Vector2i(x, 8), 0, T_ASPHALT_DASH_H)
		ground.set_cell(Vector2i(x, 9), 0, T_CURB_BOT)
	# Sol ve sag kenar yaya baglantilari (ust bulvar <-> alt cadde)
	for y in range(2, 8):
		ground.set_cell(Vector2i(-15, y), 0, T_SIDEWALK)
		ground.set_cell(Vector2i(14, y), 0, T_SIDEWALK)

	# 3. Guneye Meydan'a inen merkez bulvar (x = -2..1, y = 2..10)
	for y in range(2, TILE_MAX_Y + 2):
		if y != 8:
			ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
			ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)
		for x in range(-2, 2):
			var p_t: Vector2i = T_ASPHALT if (is_city or y == 8) else (T_PLAZA_RED_2 if map_id == "town_inland" else T_PLAZA_GREY)
			ground.set_cell(Vector2i(x, y), 0, p_t)
	for x in range(-2, 2):
		ground.set_cell(Vector2i(x, 1), 0, T_ZEBRA_V)

	# 4. Bulvar ciceklikleri, posta kutulari (kapilar ve kavsaklar tamamen acik!)
	decor.set_cell(Vector2i(-5, 3), 0, T_PLANTER_FL)
	decor.set_cell(Vector2i(4, 3), 0, T_PLANTER_FL)
	decor.set_cell(Vector2i(3, -3), 0, T_PLANTER_FL)
	decor.set_cell(Vector2i(-15, -3), 0, T_TRASH_CAN)
	decor.set_cell(Vector2i(-14, 7), 0, T_MAILBOX)
	decor.set_cell(Vector2i(13, 7), 0, T_MAILBOX)

static func _paint_square(ground: TileMapLayer, decor: TileMapLayer, is_city: bool, map_id: String) -> void:
	# Batıdan doğuya ana cadde (y = 2..4)
	_paint_horizontal_road(ground, TILE_MIN_X - 1, TILE_MAX_X + 1, 2, is_city)

	# Üst bina önü boydan boya şık kaldırım (y = -2..1)
	for y in range(-3, 2):
		for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
			var sw: Vector2i = T_PLAZA_RED_2 if map_id == "city_boulevard" else (T_PLAZA_GREY_2 if is_city else T_SIDEWALK)
			ground.set_cell(Vector2i(x, y), 0, sw)
	for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
		ground.set_cell(Vector2i(x, 1), 0, T_CURB_TOP)

	# Kuzeye çıkan Bulvar / Emlak & Rezidans yolu (x = -2..1, y = -11..1)
	for y in range(TILE_MIN_Y - 1, 2):
		ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
		for x in range(-2, 2):
			var n_t: Vector2i = T_ASPHALT if (map_id == "city_industrial" or map_id == "city_metropolis") else (T_PLAZA_RED_2 if map_id == "city_boulevard" else T_PLAZA_GREY)
			ground.set_cell(Vector2i(x, y), 0, n_t)
		ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)
	for x in range(-2, 2):
		ground.set_cell(Vector2i(x, 1), 0, T_ZEBRA_H)

	# Güneye inen Sahil / Kordon bağlantısı (x = -2..1, y = 2..10)
	if map_id == "city_industrial" or map_id == "city_metropolis":
		for y in range(2, TILE_MAX_Y + 2):
			ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
			ground.set_cell(Vector2i(-2, y), 0, T_ASPHALT)
			ground.set_cell(Vector2i(-1, y), 0, T_ASPHALT_DASH_V)
			ground.set_cell(Vector2i(0, y), 0, T_ASPHALT_DASH_V)
			ground.set_cell(Vector2i(1, y), 0, T_ASPHALT)
			ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)
		# Dörtlü kavşak yaya geçitleri
		for y in range(2, 5):
			ground.set_cell(Vector2i(-3, y), 0, T_ZEBRA_V)
			ground.set_cell(Vector2i(2, y), 0, T_ZEBRA_V)
		for x in range(-2, 2):
			ground.set_cell(Vector2i(x, 5), 0, T_ZEBRA_H)
	else:
		# Kasaba & Bulvar: taş parke / mozaik yaya geçidiyle güneye iniş
		for y in range(5, TILE_MAX_Y + 2):
			ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
			for x in range(-2, 2):
				var path_t: Vector2i = T_PLAZA_RED_2 if map_id == "city_boulevard" else (T_PLAZA_GREY if not is_city else T_PLAZA_GREY_2)
				ground.set_cell(Vector2i(x, y), 0, path_t)
			ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)
		for x in range(-2, 2):
			ground.set_cell(Vector2i(x, 3), 0, T_ZEBRA_V)

	# Sol alt Çeşme Meydanı (x = -12..-5, y = 6..9)
	for y in range(6, 9):
		for x in range(-12, -4):
			var sq_t: Vector2i = T_PLAZA_RED if map_id == "city_boulevard" else T_PLAZA_GREY
			ground.set_cell(Vector2i(x, y), 0, sq_t)

	# Sağ alt Oturma Parkı (x = 4..12, y = 6..9)
	for y in range(6, 9):
		for x in range(4, 12):
			var r_t: Vector2i = T_PLAZA_GREY_2 if is_city else T_COBBLE_1
			ground.set_cell(Vector2i(x, y), 0, r_t)

	# Çiçeklikler & şehir detayları
	for fp in [Vector2i(-12, 6), Vector2i(-5, 6), Vector2i(4, 6), Vector2i(11, 6)]:
		decor.set_cell(fp, 0, T_PLANTER_FL if is_city else T_FLOWER_RED)
	for fp2 in [Vector2i(-4, 0), Vector2i(4, 0)]:
		decor.set_cell(fp2, 0, T_PLANTER_SHRUB if is_city else T_FLOWER_YEL)
	decor.set_cell(Vector2i(-14, 1), 0, T_TRASH_CAN)
	decor.set_cell(Vector2i(13, 1), 0, T_HYDRANT if is_city else T_BUSH_FLOWER)

static func _paint_club_campus(ground: TileMapLayer, decor: TileMapLayer, is_city: bool, map_id: String) -> void:
	# Batıdan gelen ana yol + Doğu Otobüs Durağı cebi
	_paint_horizontal_road(ground, TILE_MIN_X - 1, 13, 2, is_city)

	# Kulüp Evi ön avlusu
	for y in range(-4, 2):
		for x in range(-11, 1):
			ground.set_cell(Vector2i(x, y), 0, T_PLAZA_GREY_2 if is_city else T_PLAZA_GREY)
	# Otobüs Durağı sarı taralı asfalt alanı
	for y in range(-2, 4):
		for x in range(2, 12):
			var bt: Vector2i = T_BUS_HATCH if (y == -2 or y == 3) else T_ASPHALT
			ground.set_cell(Vector2i(x, y), 0, bt)

	# Güney taraftar / dinlenme alanı
	for y in range(6, 9):
		for x in range(-9, 10):
			ground.set_cell(Vector2i(x, y), 0, T_PLAZA_RED if map_id == "city_boulevard" else T_SIDEWALK)

	for hx in range(-9, -4):
		decor.set_cell(Vector2i(hx, 6), 0, T_HEDGE)
	for hx2 in range(4, 10):
		decor.set_cell(Vector2i(hx2, 6), 0, T_HEDGE)
	decor.set_cell(Vector2i(-11, 0), 0, T_FLOWER_YEL)
	decor.set_cell(Vector2i(1, 0), 0, T_TRASH_CAN)

static func _paint_waterfront(
	ground: TileMapLayer,
	decor: TileMapLayer,
	is_city: bool,
	wf_kind: String,
	water_cells: Array[Vector2i]
) -> void:
	# Kuzey Meydan'dan gelen giriş yolu (x = -2..1, y = -10..1)
	for y in range(TILE_MIN_Y - 1, 2):
		ground.set_cell(Vector2i(-3, y), 0, T_CURB_LEFT)
		for x in range(-2, 2):
			var road_t: Vector2i = T_ASPHALT if (wf_kind == "docklands" or wf_kind == "neon_strip") else T_PLAZA_GREY
			ground.set_cell(Vector2i(x, y), 0, road_t)
		ground.set_cell(Vector2i(2, y), 0, T_CURB_RIGHT)

	# Üst teras: Gol Kafe & Gece Kulübü önü boydan boya kordon kaldırımı (y = -2..1)
	for y in range(-2, 2):
		for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
			var prom_t: Vector2i = T_PLAZA_RED_2 if wf_kind == "marina" else (T_BRICKS_1 if wf_kind == "docklands" or wf_kind == "bazaar" else T_PLAZA_GREY)
			ground.set_cell(Vector2i(x, y), 0, prom_t)

	# Sol üst Gol Kafe Arka Sokağı (koyu parke taş)
	for y in range(-6, -1):
		for x in range(-15, -11):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE_2)

	match wf_kind:
		"beach":
			# Kumsal (y = 2..4)
			for y in range(2, 5):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					var st: Vector2i = T_SAND_PEBBLE if ((x * 7 + y * 13) % 11 == 0) else (T_SAND_3 if (x + y) % 5 == 0 else T_SAND_1)
					ground.set_cell(Vector2i(x, y), 0, st)
			# Animasyonlu Deniz (y = 5..10)
			for y in range(5, TILE_MAX_Y + 2):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					ground.set_cell(Vector2i(x, y), 0, T_WATER_F1)
					water_cells.append(Vector2i(x, y))
			# Ortada yürüyebilir Ahşap İskele (x = -2..1, y = 4..8)
			for y in range(4, 9):
				for x in range(-2, 2):
					var cell := Vector2i(x, y)
					water_cells.erase(cell)
					ground.set_cell(cell, 0, T_PLANKS_1 if (x + y) % 2 == 0 else T_PLANKS_2)
			# Sahil korkuluk / çiçeklik detayları
			for x in range(-12, -3):
				if x % 3 == 0:
					decor.set_cell(Vector2i(x, 1), 0, T_PLANTER_FL)
			for x in range(4, 13):
				if x % 3 == 0:
					decor.set_cell(Vector2i(x, 1), 0, T_PLANTER_FL)

		"river":
			# Nehir suyu (y = 2..5)
			for y in range(2, 6):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					var c := Vector2i(x, y)
					ground.set_cell(c, 0, T_WATER_F1)
					water_cells.append(c)
			# İki yürüyebilir ahşap/taş köprü (x = -9..-7 ve x = 6..8)
			for bx_start in [-9, 6]:
				for y in range(1, 7):
					for x in range(bx_start, bx_start + 3):
						var bc := Vector2i(x, y)
						water_cells.erase(bc)
						ground.set_cell(bc, 0, T_PLANKS_1 if y % 2 == 0 else T_PLANKS_2)
			# Güney nehir parkı taş patika
			for x in range(-11, 12):
				ground.set_cell(Vector2i(x, 7), 0, T_DIRT_2)
			for x in [-11, -3, 3, 11]:
				decor.set_cell(Vector2i(x, 6), 0, T_BUSH_FLOWER)

		"bazaar":
			# Tarihi taş pazar caddesi (y = 2..5) + güney parkı
			for y in range(2, 6):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					var bt: Vector2i = T_PLAZA_RED if (y == 3 or y == 4) else T_COBBLE_1
					ground.set_cell(Vector2i(x, y), 0, bt)
			for x in range(-12, 13, 4):
				decor.set_cell(Vector2i(x, 2), 0, T_FLOWER_YEL)
				decor.set_cell(Vector2i(x, 6), 0, T_FENCE_WOOD)

		"docklands":
			# Tuğla & asfalt liman rıhtımı (y = 2..3), taş rıhtım duvarı + korkuluk (y = 4), koyu kanal suyu (y = 5..10)
			for y in range(2, 4):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					ground.set_cell(Vector2i(x, y), 0, T_BRICKS_2 if (x + y) % 2 == 0 else T_BRICKS_1)
			for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
				ground.set_cell(Vector2i(x, 4), 0, T_QUAY_WALL)
				decor.set_cell(Vector2i(x, 4), 0, T_RAILING)
			for y in range(5, TILE_MAX_Y + 2):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					var wc := Vector2i(x, y)
					ground.set_cell(wc, 0, T_WATER_F1)
					water_cells.append(wc)

		"marina":
			# Geniş mozaik marina kordonu (y = 2..3), taş rıhtım & korkuluk (y = 4), deniz + marina iskelesi!
			for y in range(2, 4):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					ground.set_cell(Vector2i(x, y), 0, T_PLAZA_GREY_2 if (x + y) % 2 == 0 else T_PLAZA_RED_2)
			for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
				ground.set_cell(Vector2i(x, 4), 0, T_QUAY_WALL)
				if x < -2 or x > 1:
					decor.set_cell(Vector2i(x, 4), 0, T_RAILING)
			for y in range(5, TILE_MAX_Y + 2):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					var wc := Vector2i(x, y)
					ground.set_cell(wc, 0, T_WATER_F1)
					water_cells.append(wc)
			for y in range(4, 8):
				for x in range(-2, 2):
					var pc := Vector2i(x, y)
					water_cells.erase(pc)
					ground.set_cell(pc, 0, T_PLANKS_1 if y % 2 == 0 else T_PLANKS_2)

		"neon_strip":
			# Çift şeritli metropol eğlence caddesi (y = 2..5) + güney ışıklı kaldırım (y = 6..9)
			_paint_horizontal_road(ground, TILE_MIN_X - 1, TILE_MAX_X + 1, 2, true)
			for x in range(-2, 2):
				ground.set_cell(Vector2i(x, 3), 0, T_ZEBRA_V)
			for y in range(6, TILE_MAX_Y + 2):
				for x in range(TILE_MIN_X - 1, TILE_MAX_X + 2):
					ground.set_cell(Vector2i(x, y), 0, T_PLAZA_GREY_2 if (x + y) % 2 == 0 else T_PLAZA_GREY)
			for x in [-10, -4, 4, 10]:
				decor.set_cell(Vector2i(x, 6), 0, T_PLANTER_SHRUB)
			decor.set_cell(Vector2i(0, 3), 0, T_MANHOLE)
