class_name InteriorRoomLayouts
extends RefCounted

# Tum ic mekan oda yerlesimleri (ev seviyeleri, kafe/pub, kulup, tesisler, arkadas evleri, hastane, halisaha)
static func build_interior(host: Node2D, bid: StringName) -> void:
	match bid:
		&"home", &"home_apt", &"home_garden", &"home_villa":
			var h_tier: int = int(host.call("_get_home_tier_for_id", bid))
			if h_tier == 0:
				_build_home_tier_0(host, bid)
			elif h_tier == 1:
				_build_home_tier_1(host, bid)
			elif h_tier == 2:
				_build_home_tier_2(host, bid)
			else:
				_build_home_tier_3(host, bid)
		&"clubhouse":
			_build_clubhouse(host)
		&"press_center":
			_build_press_center(host)
		&"gol_cafe":
			_build_gol_cafe(host)
		&"nightclub":
			_build_nightclub(host)
		&"sport_shop":
			_build_sport_shop(host)
		&"corner_cafe":
			_build_corner_cafe(host)
		&"real_estate":
			_build_real_estate(host)
		&"bistro_cafe":
			_build_bistro_cafe(host)
		&"friend_home_1":
			_build_student_house(host)
		&"friend_home_2", &"friend_home_3", &"friend_home_4":
			_build_teammate_house(host, bid)
		&"hospital":
			_build_hospital(host)
		&"halisaha_arena":
			_build_halisaha_arena(host)

static func _add_home_tv(host: Node2D, tv_pos: Vector2, watch_prompt: String, console_prompt: String) -> void:
	if GameState.has_item(&"home_arcade_tv"):
		host.call("_add_prop", "res://assets/sprites/props/arcade_tv.png", tv_pos, &"play_console", console_prompt, Vector2(28.0, 18.0))
		host.call("_add_s3_anim", "home/tv", 4, tv_pos + Vector2(0.0, -1.0), 3.4, 2, false)
	else:
		host.call("_add_s3_anim", "home/tv", 4, tv_pos, 2.8, 0, true, "home_tv")
		host.call("_add_station_only", tv_pos + Vector2(0.0, 8.0), &"watch_home_tv", watch_prompt, 26.0)

static func _build_home_tier_0(host: Node2D, bid: StringName) -> void:
	host.call("_apply_room_layout",
		288.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 224.0, "door_y0": 72.0, "door_y1": 116.0 }],
		[
			{ "x0": -112.0, "x1": 112.0, "name": "1+0 Studyo Oda" },
			{ "x0": 112.0, "x1": 176.0, "name": "Banyo" }
		]
	)
	var cook_pos := Vector2(-80.0, 6.0)
	var eat_pos := Vector2(68.0, 10.0)
	var tv_pos := Vector2(2.0, -32.0)
	host.set("_home_center_anchor", Vector2(0.0, 28.0))
	host.set("_home_pc_anchor", Vector2(68.0, -13.0))
	host.set("_home_cook_pos", cook_pos)
	host.set("_home_eat_pos", eat_pos)
	host.set("_home_tv_pos", tv_pos)
	host.set("_home_mirror_stand_pos", Vector2(143.0, -27.0))

	host.call("_add_prop", "res://assets/sprites/props/bed.png", Vector2(-68.0, -28.0), &"home_bed", "[E] Yatakta Uyu (Gunu Bitir & Oto-Kaydet)", Vector2(28.0, 20.0))
	host.call("_add_prop", "res://assets/sprites/props/pc_desk.png", Vector2(68.0, -28.0), &"home_pc", "[E] Evdeki Bilgisayari Ac (PC Hub)", Vector2(28.0, 16.0))
	host.call("_add_anim_fixture", "desk_monitor", 3, Vector2(68.0, -27.5), 2.4, 0, Vector2(0.0, -4.5), false)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-13.0, -55.0), 1.5, -2, Vector2.ZERO, false)
	_add_home_tv(host, tv_pos, "[E] Televizyon Izle (Spor Haberleri & Stres -8)", "[E] Retro Konsol & TV (Stres At)")

	host.call("_add_s3_prop", "home/fridge.png", Vector2(-98.0, 2.0), &"", "", Vector2(14.0, 14.0))
	host.call("_add_s3_prop", "home/counter_hob.png", cook_pos, &"cook_athlete_meal", "[E] Ocakta Sporcu Ogunu Pisir & Ye (60 TL · +45 dk)", Vector2(16.0, 12.0))
	host.call("_add_s3_prop", "home/counter_sink.png", Vector2(-64.0, 6.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_s3_prop", "home/sofa_grey.png", Vector2(2.0, 12.0), &"", "", Vector2(24.0, 10.0))
	host.call("_add_s3_prop", "home/coffee_table.png", eat_pos, &"", "", Vector2(24.0, 10.0))
	host.call("_add_s3_prop", "home/bar_stool.png", eat_pos + Vector2(0.0, 16.0), &"", "", Vector2(10.0, 8.0))

	if GameState.has_item(&"home_gym_corner"):
		host.call("_add_prop", "res://assets/sprites/props/home_gym.png", Vector2(-64.0, 36.0), &"home_workout", "[E] Ev Spor Kosesinde Calis", Vector2(24.0, 18.0))
	if GameState.has_item(&"home_trophy_shelf"):
		host.call("_add_prop", "res://assets/sprites/props/trophy_shelf.png", Vector2(96.0, -28.0), &"view_trophies", "[E] Kupa & Madalya Dolabi", Vector2(18.0, 20.0))
	if GameState.romance_status == &"moved_together" and GameState.get_primary_home_id() == bid:
		host.call("_spawn_npc", &"barista_main", Vector2(30.0, 12.0))

	host.call("_add_anim_fixture", "shower", 3, Vector2(162.0, -42.0), 3.0, 0)
	host.call("_add_station_only", Vector2(160.0, -28.0), &"home_shower", "[E] Sicak Dus Al & Tazelen (+12 Stamina)", 26.0)
	host.call("_add_station_only", Vector2(143.0, -29.0), &"home_mirror", "[E] Aynada Dislerini Fircala & Uykuya Hazirlan", 24.0)
	host.call("_add_anim_fixture", "washer", 4, Vector2(126.0, 52.0), 2.8, 0)
	host.call("_spawn_home_story_props", Vector2(68.0, -28.0), Vector2(-68.0, -28.0), Vector2(148.0, -44.0))
	host.call("_spawn_home_earned_trophies", Vector2(96.0, -28.0), Vector2(68.0, -28.0), GameState.has_item(&"home_trophy_shelf"))

static func _build_home_tier_1(host: Node2D, bid: StringName) -> void:
	host.call("_apply_room_layout",
		448.0, 160.0, -248.0, -78.0, 248.0,
		[
			{ "px": 152.0, "door_y0": 78.0, "door_y1": 124.0 },
			{ "px": 344.0, "door_y0": 78.0, "door_y1": 124.0 }
		],
		[
			{ "x0": -248.0, "x1": -96.0, "name": "Yatak & PC Odasi" },
			{ "x0": -96.0, "x1": 96.0, "name": "Salon & Mutfak" },
			{ "x0": 96.0, "x1": 200.0, "name": "Modern Banyo" }
		]
	)
	var cook_pos := Vector2(-50.0, -34.0)
	var eat_pos := Vector2(-34.0, 12.0)
	var tv_pos := Vector2(18.0, -34.0)
	host.set("_home_center_anchor", Vector2(0.0, 16.0))
	host.set("_home_pc_anchor", Vector2(-132.0, -11.0))
	host.set("_home_cook_pos", cook_pos)
	host.set("_home_eat_pos", eat_pos)
	host.set("_home_tv_pos", tv_pos)
	host.set("_home_mirror_stand_pos", Vector2(148.0, -29.0))

	host.call("_add_prop", "res://assets/sprites/props/bed.png", Vector2(-202.0, -26.0), &"home_bed", "[E] Yatakta Uyu (Gunu Bitir & Oto-Kaydet)", Vector2(28.0, 20.0))
	host.call("_add_prop", "res://assets/sprites/props/pc_desk.png", Vector2(-132.0, -26.0), &"home_pc", "[E] Calisma Bilgisayarini Ac (PC Hub)", Vector2(28.0, 16.0))
	host.call("_add_anim_fixture", "desk_monitor", 3, Vector2(-132.0, -25.5), 2.4, 0, Vector2(0.0, -4.5), false)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-168.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	_add_home_tv(host, tv_pos, "[E] Salon TV'sini Izle (Spor Haberleri & Stres -8)", "[E] Retro Konsol & TV (Stres At)")

	host.call("_add_s3_prop", "home/sofa_grey.png", Vector2(18.0, 12.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_station_only", cook_pos, &"cook_athlete_meal", "[E] Mutfakta Sporcu Ogunu Pisir & Ye (60 TL · +45 dk)", 28.0)
	host.call("_add_s3_prop", "home/dining_table.png", eat_pos, &"", "", Vector2(18.0, 12.0))
	host.call("_add_s3_prop", "home/chair_left.png", eat_pos + Vector2(16.0, 0.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "home/chair_right.png", eat_pos + Vector2(-16.0, 0.0), &"", "", Vector2(8.0, 8.0))

	if GameState.has_item(&"home_gym_corner"):
		host.call("_add_prop", "res://assets/sprites/props/home_gym.png", Vector2(-190.0, 26.0), &"home_workout", "[E] Ev Spor Kosesinde Calis", Vector2(28.0, 20.0))
	if GameState.has_item(&"home_trophy_shelf"):
		host.call("_add_prop", "res://assets/sprites/props/trophy_shelf.png", Vector2(68.0, -20.0), &"view_trophies", "[E] Kupa & Madalya Dolabi", Vector2(24.0, 22.0))
	if GameState.romance_status == &"moved_together" and GameState.get_primary_home_id() == bid:
		host.call("_spawn_npc", &"barista_main", Vector2(12.0, 32.0))

	host.call("_add_anim_fixture", "shower", 3, Vector2(182.0, -44.0), 3.0, 0)
	host.call("_add_station_only", Vector2(182.0, -32.0), &"home_shower", "[E] Modern Dusta Tazelen (+16 Stamina)", 28.0)
	host.call("_add_s3_prop", "home/toilet.png", Vector2(118.0, 34.0), &"", "", Vector2(12.0, 12.0))
	host.call("_add_station_only", Vector2(148.0, -31.0), &"home_mirror", "[E] Aynada Dislerini Fircala & Uykuya Hazirlan", 24.0)
	host.call("_add_anim_fixture", "washer", 4, Vector2(116.0, -14.0), 2.8, 0)
	host.call("_spawn_home_story_props", Vector2(-132.0, -26.0), Vector2(-202.0, -26.0), Vector2(154.0, -46.0))
	host.call("_spawn_home_earned_trophies", Vector2(68.0, -20.0), Vector2(-132.0, -26.0), GameState.has_item(&"home_trophy_shelf"))

static func _build_home_tier_2(host: Node2D, bid: StringName) -> void:
	host.call("_apply_room_layout",
		464.0, 160.0, -232.0, -78.0, 232.0,
		[
			{ "px": 152.0, "door_y0": 78.0, "door_y1": 124.0 },
			{ "px": 352.0, "door_y0": 78.0, "door_y1": 124.0 }
		],
		[
			{ "x0": -232.0, "x1": -80.0, "name": "Yatak & PC Odasi" },
			{ "x0": -80.0, "x1": 120.0, "name": "Ahsap Salon & Mutfak" },
			{ "x0": 120.0, "x1": 232.0, "name": "Bahceli Ev Banyosu" }
		]
	)
	var cook_pos := Vector2(-34.0, -34.0)
	var eat_pos := Vector2(-26.0, 12.0)
	var tv_pos := Vector2(36.0, -34.0)
	host.set("_home_center_anchor", Vector2(16.0, 16.0))
	host.set("_home_pc_anchor", Vector2(-116.0, -11.0))
	host.set("_home_cook_pos", cook_pos)
	host.set("_home_eat_pos", eat_pos)
	host.set("_home_tv_pos", tv_pos)
	host.set("_home_mirror_stand_pos", Vector2(170.0, -29.0))

	host.call("_add_prop", "res://assets/sprites/props/bed.png", Vector2(-186.0, -26.0), &"home_bed", "[E] Yatakta Uyu (Gunu Bitir & Oto-Kaydet)", Vector2(28.0, 20.0))
	host.call("_add_prop", "res://assets/sprites/props/pc_desk.png", Vector2(-116.0, -26.0), &"home_pc", "[E] Calisma Bilgisayarini Ac (PC Hub)", Vector2(28.0, 16.0))
	host.call("_add_anim_fixture", "desk_monitor", 3, Vector2(-116.0, -25.5), 2.4, 0, Vector2(0.0, -4.5), false)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-152.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	_add_home_tv(host, tv_pos, "[E] Salon TV'sini Izle (Spor Haberleri & Stres -8)", "[E] Retro Konsol & TV (Stres At)")

	host.call("_add_s3_prop", "home/sofa_teal.png", Vector2(36.0, 12.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_s3_prop", "home/armchair_teal.png", Vector2(68.0, 10.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_station_only", cook_pos, &"cook_athlete_meal", "[E] Mutfakta Sporcu Ogunu Pisir & Ye (60 TL · +45 dk)", 28.0)
	host.call("_add_s3_prop", "home/dining_table.png", eat_pos, &"", "", Vector2(18.0, 12.0))
	host.call("_add_s3_prop", "home/chair_left.png", eat_pos + Vector2(16.0, 0.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "home/chair_right.png", eat_pos + Vector2(-16.0, 0.0), &"", "", Vector2(8.0, 8.0))

	if GameState.has_item(&"home_gym_corner"):
		host.call("_add_prop", "res://assets/sprites/props/home_gym.png", Vector2(-176.0, 28.0), &"home_workout", "[E] Ev Spor Kosesinde Calis", Vector2(28.0, 20.0))
	if GameState.has_item(&"home_trophy_shelf"):
		host.call("_add_prop", "res://assets/sprites/props/trophy_shelf.png", Vector2(76.0, -24.0), &"view_trophies", "[E] Kupa & Madalya Dolabi", Vector2(24.0, 22.0))
	if GameState.romance_status == &"moved_together" and GameState.get_primary_home_id() == bid:
		host.call("_spawn_npc", &"barista_main", Vector2(18.0, 32.0))

	host.call("_add_anim_fixture", "shower", 3, Vector2(206.0, -44.0), 3.0, 0)
	host.call("_add_station_only", Vector2(206.0, -32.0), &"home_shower", "[E] Bahceli Ev Dusunda Tazelen (+18 Stamina)", 28.0)
	host.call("_add_s3_prop", "home/toilet.png", Vector2(212.0, 4.0), &"", "", Vector2(12.0, 12.0))
	host.call("_add_station_only", Vector2(170.0, -31.0), &"home_mirror", "[E] Aynada Dislerini Fircala & Uykuya Hazirlan", 24.0)
	host.call("_add_anim_fixture", "washer", 4, Vector2(212.0, -18.0), 2.8, 0)
	host.call("_spawn_home_story_props", Vector2(-116.0, -26.0), Vector2(-186.0, -26.0), Vector2(176.0, -46.0))
	host.call("_spawn_home_earned_trophies", Vector2(76.0, -24.0), Vector2(-116.0, -26.0), GameState.has_item(&"home_trophy_shelf"))

static func _build_home_tier_3(host: Node2D, bid: StringName) -> void:
	host.call("_apply_room_layout",
		528.0, 176.0, -264.0, -86.0, 264.0,
		[
			{ "px": 168.0, "door_y0": 84.0, "door_y1": 134.0 },
			{ "px": 376.0, "door_y0": 84.0, "door_y1": 134.0 }
		],
		[
			{ "x0": -264.0, "x1": -96.0, "name": "Master Suit" },
			{ "x0": -96.0, "x1": 112.0, "name": "Somineli Salon" },
			{ "x0": 112.0, "x1": 264.0, "name": "Spa Banyo" }
		]
	)
	var cook_pos := Vector2(-50.0, -36.0)
	var eat_pos := Vector2(-46.0, 12.0)
	var tv_pos := Vector2(46.0, -34.0)
	host.set("_home_center_anchor", Vector2(0.0, 18.0))
	host.set("_home_pc_anchor", Vector2(-148.0, -19.0))
	host.set("_home_cook_pos", cook_pos)
	host.set("_home_eat_pos", eat_pos)
	host.set("_home_tv_pos", tv_pos)
	host.set("_home_mirror_stand_pos", Vector2(166.0, -37.0))

	host.call("_add_prop", "res://assets/sprites/props/bed.png", Vector2(-212.0, -34.0), &"home_bed", "[E] Master Yatakta Uyu (Gunu Bitir & Oto-Kaydet)", Vector2(28.0, 20.0))
	host.call("_add_prop", "res://assets/sprites/props/pc_desk.png", Vector2(-148.0, -34.0), &"home_pc", "[E] Pro PC & Yayin Masasi (PC Hub)", Vector2(28.0, 16.0))
	host.call("_add_anim_fixture", "desk_monitor", 3, Vector2(-148.0, -33.5), 2.4, 0, Vector2(0.0, -4.5), false)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-178.0, -66.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_add_anim_fixture", "fireplace", 4, Vector2(0.0, -62.0), 6.0, -2, Vector2.ZERO, false)
	_add_home_tv(host, tv_pos, "[E] Villa TV'sini Izle (Spor Haberleri & Stres -8)", "[E] Retro Konsol & Dev TV (Stres At)")

	host.call("_add_s3_prop", "home/sofa_teal.png", Vector2(46.0, 12.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_s3_prop", "home/armchair_teal.png", Vector2(78.0, 12.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_station_only", cook_pos, &"cook_athlete_meal", "[E] Villa Mutfaginda Sporcu Ogunu Pisir & Ye (60 TL · +45 dk)", 28.0)
	host.call("_add_s3_prop", "home/dining_table.png", eat_pos, &"", "", Vector2(18.0, 12.0))
	host.call("_add_s3_prop", "home/chair_left.png", eat_pos + Vector2(16.0, 0.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "home/chair_right.png", eat_pos + Vector2(-16.0, 0.0), &"", "", Vector2(8.0, 8.0))

	if GameState.has_item(&"home_gym_corner"):
		host.call("_add_prop", "res://assets/sprites/props/home_gym.png", Vector2(-190.0, 28.0), &"home_workout", "[E] Villa Spor Kosesinde Calis", Vector2(28.0, 20.0))
	if GameState.has_item(&"home_trophy_shelf"):
		host.call("_add_prop", "res://assets/sprites/props/trophy_shelf.png", Vector2(82.0, -18.0), &"view_trophies", "[E] Kupa & Madalya Dolabi", Vector2(24.0, 22.0))
	if GameState.romance_status == &"moved_together" and GameState.get_primary_home_id() == bid:
		host.call("_spawn_npc", &"barista_main", Vector2(-10.0, 34.0))

	host.call("_add_anim_fixture", "shower", 3, Vector2(236.0, -48.0), 3.0, 0)
	host.call("_add_station_only", Vector2(236.0, -36.0), &"home_shower", "[E] Spa & Sicak Dus Keyfi (+22 Stamina)", 30.0)
	host.call("_add_s3_prop", "home/toilet.png", Vector2(130.0, 16.0), &"", "", Vector2(12.0, 12.0))
	host.call("_add_station_only", Vector2(177.0, -37.0), &"home_mirror", "[E] Aynada Dislerini Fircala & Uykuya Hazirlan", 28.0)
	host.call("_add_anim_fixture", "washer", 4, Vector2(130.0, -22.0), 2.8, 0)
	host.call("_spawn_home_story_props", Vector2(-148.0, -34.0), Vector2(-212.0, -34.0), Vector2(182.0, -54.0))
	host.call("_spawn_home_earned_trophies", Vector2(82.0, -18.0), Vector2(-148.0, -34.0), GameState.has_item(&"home_trophy_shelf"))

static func _build_clubhouse(host: Node2D) -> void:
	host.call("_apply_room_layout",
		448.0, 160.0, -112.0, -78.0, 112.0,
		[{ "px": 224.0, "door_y0": 72.0, "door_y1": 122.0 }],
		[
			{ "x0": -112.0, "x1": 112.0, "name": "Sekreterlik & Lobi" },
			{ "x0": 112.0, "x1": 336.0, "name": "Baskan & Sozlesme Ofisi" }
		]
	)
	host.call("_add_knock_door", 112.0, -6.0, 44.0, "[E] Baskan Ofisi Kapisini Cal (Izin Iste)", "Baskan: \"Girin, kapi acik!\"", &"office")
	UniverseDB.ensure_club_secretary(GameState.current_country_code)
	host.call("_spawn_npc", &"club_secretary", Vector2(26.0, -20.0))
	host.call("_add_station_only", Vector2(-44.0, -44.0), &"club_notice", "[E] Kulup Duyuru & Fikstur Panosu", 24.0)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-4.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_add_anim_fixture", "water_cooler", 3, Vector2(-96.0, 12.0), 2.5, 0)
	host.call("_add_prop", "res://assets/sprites/props/negotiation_desk.png", Vector2(224.0, -22.0), &"negotiation", "[E] Sozlesme & Transfer Pazarlik Masasi", Vector2(52.0, 24.0))
	host.call("_add_story_prop", "res://assets/sprites/props/story/contract_folder.png", Vector2(224.0, -27.0), 2)
	if GameState.has_flag("nephew_chairman_favor"):
		host.call("_add_story_prop", "res://assets/sprites/props/story/cash_envelope.png", Vector2(246.0, -26.0), 2)
	host.call("_add_story_prop", "res://assets/sprites/props/story/trophy_gold.png", Vector2(-72.0, -44.0), 1)
	host.call("_add_story_prop", "res://assets/sprites/props/story/trophy_silver.png", Vector2(-56.0, -44.0), 1)
	var club_tc: Dictionary = GameState.get_trophy_counts()
	if int(club_tc.get("trophy_golden_ball", 0)) > 0:
		host.call("_add_story_prop", "res://assets/sprites/props/story/trophy_golden_ball.png", Vector2(-40.0, -44.0), 1)
	if int(club_tc.get("trophy_star", 0)) > 0:
		host.call("_add_story_prop", "res://assets/sprites/props/story/trophy_star.png", Vector2(-24.0, -44.0), 1)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(268.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_spawn_npc", &"chairman_main", Vector2(180.0, -20.0))
	host.call("_spawn_npc", &"agent_main", Vector2(274.0, -16.0))

static func _build_press_center(host: Node2D) -> void:
	host.call("_apply_room_layout",
		448.0, 160.0, -112.0, -78.0, 112.0,
		[{ "px": 224.0, "door_y0": 72.0, "door_y1": 122.0 }],
		[
			{ "x0": -112.0, "x1": 112.0, "name": "Fuaye & Haber Odasi" },
			{ "x0": 112.0, "x1": 336.0, "name": "Canli Yayin Studyosu" }
		]
	)
	host.call("_add_knock_door", 112.0, -6.0, 44.0, "[E] Canli Yayin Studyosu Kapisini Cal", "Yayin Yonetmeni: \"Reklam arasi, buyurun iceri!\"", &"studio")
	host.call("_add_anim_fixture", "server_rack", 3, Vector2(-96.0, -38.0), 3.4, 0)
	host.call("_add_anim_fixture", "vending_machine", 2, Vector2(92.0, 14.0), 2.2, 0)
	host.call("_add_station_only", Vector2(-36.0, -34.0), &"press_headlines", "[E] Gunun Spor Mansetlerini Oku", 26.0)
	if GameState.has_active_training_clash_at(&"press_center"):
		var cl_p: Dictionary = GameState.active_training_clash
		host.call("_add_station_only", Vector2(18.0, 2.0), &"training_clash", "[E] [!] IDMAN SAATI FIRSATI: %s (+4.5 Saat | +%d TL)" % [str(cl_p.get("short_title", "Cekim")), int(cl_p.get("cash_reward", 420))], 30.0)
	host.call("_add_prop", "res://assets/sprites/props/press_desk.png", Vector2(224.0, -22.0), &"interview", "[E] Canli Yayin Roportaji Ver (Medya Itibari)", Vector2(44.0, 20.0))
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(150.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_spawn_npc", &"press_main", Vector2(270.0, -16.0))
	if GameState.current_time_minutes < 17 * 60:
		host.call("_spawn_npc", &"romance_reporter", Vector2(-6.0, 6.0))
	host.call("_spawn_interior_regular", 1, Vector2(42.0, 10.0), &"local", true)

static func _build_gol_cafe(host: Node2D) -> void:
	host.call("_apply_room_layout",
		384.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 72.0, "door_y1": 118.0 }],
		[
			{ "x0": -112.0, "x1": 116.0, "name": "Ana Kafe Salonu" },
			{ "x0": 116.0, "x1": 226.0, "name": "Kis Bahcesi" },
			{ "x0": 226.0, "x1": 272.0, "name": "WC & Lavabo" }
		]
	)
	var echo_coffee: Dictionary = GameState.get_echo_treat_info()
	var coffee_prompt: String = "[E] Sicak Kahve Ic (%s)" % str(echo_coffee.get("tag", "UCRETSIZ")) if bool(echo_coffee.get("free", false)) else "[E] Sicak Kahve Ic (50 TL)"
	host.call("_add_prop", "res://assets/sprites/props/cafe_counter.png", Vector2(0.0, -30.0), &"buy_coffee", coffee_prompt, Vector2(60.0, 20.0))
	if GameState.has_active_training_clash_at(&"gol_cafe"):
		var cl_g: Dictionary = GameState.active_training_clash
		host.call("_add_station_only", Vector2(22.0, -8.0), &"training_clash", "[E] [!] IDMAN SAATI FIRSATI: %s (+4 Saat | +%d TL)" % [str(cl_g.get("short_title", "Turnuva")), int(cl_g.get("cash_reward", 180))], 30.0)
	host.call("_add_table_group", Vector2(-68.0, 16.0), 2, false, "food/coffee.png")
	host.call("_add_table_group", Vector2(-22.0, 16.0), 3, false, "food/coffee.png")
	host.call("_spawn_npc", &"barista_main", Vector2(-46.0, -16.0))
	if GameState.romance_status == &"dating" or GameState.romance_status == &"moved_together":
		host.call("_add_table_group", Vector2(54.0, 16.0), 2, false, "food/coffee.png")
		host.call("_add_station_only", Vector2(54.0, 16.0), &"cozy_barista_coffee", "[E] Futbol Konusulmayan Masa — Sakin Kahve Molasi (Stres -12)", 26.0)
	else:
		host.call("_add_table_group", Vector2(54.0, 16.0), 4, false, "food/coffee.png")
	host.call("_add_table_group", Vector2(170.0, -16.0), 3, false, "food/tea.png")
	host.call("_add_story_prop", "res://assets/sprites/props/story/book_open.png", Vector2(170.0, -21.0), 3)
	host.call("_add_table_group", Vector2(172.0, 28.0), 4, false, "food/coffee.png")
	host.call("_add_station_only", Vector2(132.0, -36.0), &"cafe_magazine", "[E] Taktik & Futbol Dergisi Oku (+5 Stamina)", 24.0)
	host.call("_add_station_only", Vector2(42.0, -16.0), &"side_job_cafe", "[E] Yan Is: Kafe / Barista Vardiyasi (12:00-17:00)", 24.0)
	host.call("_build_restroom_corner", Vector2(248.0, -30.0), "Kafe WC", false)
	host.call("_spawn_interior_regular", 1, Vector2(-84.0, 12.0), &"student", true)
	host.call("_spawn_interior_regular", 2, Vector2(78.0, -6.0), &"regular", false)
	host.call("_spawn_interior_regular", 3, Vector2(146.0, -14.0), &"fan", true)
	host.call("_spawn_interior_regular", 4, Vector2(204.0, 24.0), &"local", false)

static func _build_nightclub(host: Node2D) -> void:
	host.call("_apply_room_layout",
		432.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 62.0, "door_y1": 112.0 }],
		[
			{ "x0": -112.0, "x1": 74.0, "name": "DJ, Bar & Dans Pisti" },
			{ "x0": 74.0, "x1": 116.0, "name": "Kulup WC" },
			{ "x0": 116.0, "x1": 320.0, "name": "VIP Lounge" }
		]
	)
	host.call("_add_knock_door", 116.0, -16.0, 34.0, "[E] VIP Lounge Kapisini Cal / Gecis Iste", "VIP Gorevlisi: \"Buyurun hocam, locaniz hazir!\"", &"vip")
	host.call("_add_prop", "res://assets/sprites/props/bar_counter.png", Vector2(-4.0, -30.0), &"open_club_bar", "[E] Bar Tezgahi — Icki Al / Ismarla", Vector2(64.0, 20.0))
	host.call("_add_s3_prop", "food/wine_bottle.png", Vector2(-18.0, -35.0), &"", "", Vector2.ZERO, 3)
	host.call("_add_s3_prop", "food/beer.png", Vector2(2.0, -35.0), &"", "", Vector2.ZERO, 3)
	host.call("_add_s3_prop", "food/wine_glass.png", Vector2(16.0, -35.0), &"", "", Vector2.ZERO, 3)
	host.call("_add_s3_anim", "home/desk_monitor", 3, Vector2(-72.0, -32.0), 4.8, 0, true, "dj_booth")

	var dj_lbl := Label.new()
	dj_lbl.text = "DJ"
	dj_lbl.position = Vector2(-78.0, -52.0)
	dj_lbl.add_theme_font_size_override("font_size", 5)
	dj_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.90, 1.0))
	dj_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 0.96))
	dj_lbl.add_theme_constant_override("outline_size", 2)
	dj_lbl.z_as_relative = false
	dj_lbl.z_index = 4
	host.add_child(dj_lbl)

	var dance_floor := ColorRect.new()
	dance_floor.position = Vector2(-34.0, 4.0)
	dance_floor.size = Vector2(68.0, 32.0)
	dance_floor.color = Color(0.42, 0.14, 0.58, 0.28)
	dance_floor.z_as_relative = false
	dance_floor.z_index = -4
	host.add_child(dance_floor)

	host.call("_add_station_only", Vector2(0.0, 20.0), &"club_dance", "[E] Dans Pistinde Dans Et! (-14 Stres · +30 dk)", 28.0)
	host.call("_build_restroom_corner", Vector2(92.0, -30.0), "Kulup WC", true)
	var vip_tbl: String = "res://assets/sprites/props/club_vip_table.png" if ResourceLoader.exists("res://assets/sprites/props/club_vip_table.png") else "res://assets/sprites/props/card_table.png"
	host.call("_add_decor_table", vip_tbl, Vector2(66.0, 12.0), Vector2(22.0, 14.0))
	host.call("_add_decor_table", vip_tbl, Vector2(-66.0, 16.0), Vector2(22.0, 14.0))
	host.call("_add_anim_fixture", "candle_stand", 3, Vector2(-100.0, -8.0), 4.2, 0)
	host.call("_add_anim_fixture", "candle_stand", 3, Vector2(54.0, -34.0), 4.6, 0)
	host.call("_spawn_npc", &"mate_nightlife", Vector2(78.0, 14.0))
	host.call("_spawn_npc", &"romance_musician", Vector2(-52.0, -10.0))
	host.call("_add_prop", vip_tbl, Vector2(188.0, -14.0), &"vip_champagne", "[E] VIP Locada Sampanya Ismarla (260 TL)", Vector2(26.0, 14.0))
	host.call("_add_decor_table", vip_tbl, Vector2(248.0, -14.0), Vector2(26.0, 14.0))
	host.call("_add_s3_prop", "home/sofa_teal.png", Vector2(188.0, -34.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_s3_prop", "home/sofa_teal.png", Vector2(248.0, -34.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_anim_fixture", "candle_stand", 3, Vector2(136.0, -8.0), 4.4, 0)
	host.call("_add_anim_fixture", "candle_stand", 3, Vector2(302.0, -8.0), 4.0, 0)
	host.call("_spawn_interior_regular", 1, Vector2(-84.0, 16.0), &"regular", true)
	host.call("_spawn_interior_regular", 2, Vector2(-44.0, 14.0), &"fan", false)
	host.call("_spawn_interior_regular", 3, Vector2(38.0, 20.0), &"student", true)
	host.call("_spawn_interior_regular", 4, Vector2(-24.0, 32.0), &"local", false)
	host.call("_spawn_interior_regular", 5, Vector2(46.0, -4.0), &"regular", false)
	host.call("_spawn_interior_regular", 6, Vector2(158.0, 16.0), &"fan", false)
	host.call("_spawn_interior_regular", 7, Vector2(226.0, 18.0), &"regular", true)
	host.call("_spawn_interior_regular", 8, Vector2(282.0, 12.0), &"fan", false)

static func _build_sport_shop(host: Node2D) -> void:
	host.call("_apply_room_layout",
		384.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 72.0, "door_y1": 118.0 }],
		[
			{ "x0": -112.0, "x1": 116.0, "name": "On Vitrin & Kasa" },
			{ "x0": 116.0, "x1": 272.0, "name": "Krampon Deneme Alani" }
		]
	)
	host.call("_add_prop", "res://assets/sprites/props/shop_rack.png", Vector2(0.0, -28.0), &"open_shop", "[E] Krampon & Ekipman Vitrini", Vector2(44.0, 20.0))
	host.call("_spawn_npc", &"shop_owner", Vector2(46.0, -14.0))
	host.call("_add_station_only", Vector2(174.0, -24.0), &"side_job_shop", "[E] Yan Is: Spor Magazasi Depo Vardiyasi (13:00-18:00)", 26.0)
	host.call("_add_anim_fixture", "vending_machine", 2, Vector2(252.0, -14.0), 2.2, 0)
	host.call("_add_station_only", Vector2(244.0, -10.0), &"energy_drink", "[E] Sporcu Enerji Icecegi Al (40 TL -> +15 Stamina)", 26.0)
	host.call("_add_station_only", Vector2(192.0, 8.0), &"open_shop", "[E] Yapay Cimde Krampon Dene (Magaza)", 28.0)
	host.call("_spawn_interior_regular", 1, Vector2(148.0, -14.0), &"fan", false)

static func _build_corner_cafe(host: Node2D) -> void:
	var is_pub: bool = (GameState.current_country_code != "TR")
	host.call("_apply_room_layout",
		368.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 72.0, "door_y1": 118.0 }],
		[
			{ "x0": -112.0, "x1": 116.0, "name": "Pub Bari & Masalar" if is_pub else "Cay Ocagi & Kahve Masalari" },
			{ "x0": 116.0, "x1": 218.0, "name": "Mac TV & Sohbet Salonu" },
			{ "x0": 218.0, "x1": 256.0, "name": "WC" }
		]
	)
	var echo_tea: Dictionary = GameState.get_echo_treat_info()
	var drink_prompt: String = ""
	if is_pub:
		drink_prompt = "[E] Pub Ikrami: Pint Bira & Atistirmalik (%s)" % str(echo_tea.get("tag", "UCRETSIZ")) if bool(echo_tea.get("free", false)) else "[E] Pub Tezgahindan Icecek Al (55 TL)"
	else:
		drink_prompt = "[E] Sicak Cay Ic (%s)" % str(echo_tea.get("tag", "UCRETSIZ")) if bool(echo_tea.get("free", false)) else "[E] Sicak Cay Ic (35 TL)"
	host.call("_add_prop", "res://assets/sprites/props/cafe_counter.png", Vector2(-56.0, -32.0), &"buy_tea", drink_prompt, Vector2(54.0, 18.0))
	if is_pub:
		host.call("_add_s3_prop", "cafe/barrel.png", Vector2(-96.0, -34.0), &"", "", Vector2(12.0, 12.0))
		host.call("_add_s3_prop", "cafe/barrel.png", Vector2(-96.0, -18.0), &"", "", Vector2(12.0, 12.0))
		host.call("_add_s3_prop", "home/bar_stool.png", Vector2(-72.0, -14.0), &"", "", Vector2(8.0, 8.0))
		host.call("_add_s3_prop", "home/bar_stool.png", Vector2(-56.0, -14.0), &"", "", Vector2(8.0, 8.0))
		host.call("_add_s3_prop", "home/bar_stool.png", Vector2(-40.0, -14.0), &"", "", Vector2(8.0, 8.0))
		host.call("_add_s3_prop", "food/beer.png", Vector2(-56.0, -36.0), &"", "", Vector2.ZERO, 3)
		host.call("_add_s3_prop", "food/wine_bottle.png", Vector2(-42.0, -36.0), &"", "", Vector2.ZERO, 3)
	else:
		host.call("_add_s3_prop", "cafe/drinks_fridge.png", Vector2(-96.0, -34.0), &"", "", Vector2(14.0, 14.0))
		host.call("_add_s3_prop", "food/tea.png", Vector2(-42.0, -35.0), &"", "", Vector2.ZERO, 3)
	var card_prompt: String = "[E] 21 Iskambil Masasina Otur! [!] HIKAYE!" if QuestDirector.has_available_trigger_at("cafe_card_table") else "[E] 21 Iskambil Masasina Otur!"
	host.call("_add_prop", "res://assets/sprites/props/card_table.png", Vector2(64.0, -20.0), &"play_cards", card_prompt, Vector2(32.0, 20.0))
	host.call("_add_anim_fixture", "fireplace", 4, Vector2(6.0, -56.0), 6.0, -2, Vector2.ZERO, false)

	var cup_icon: String = "food/beer.png" if is_pub else "food/tea.png"
	host.call("_add_table_group", Vector2(-74.0, 24.0), 2, is_pub, cup_icon)
	host.call("_add_table_group", Vector2(-10.0, 16.0), 4, is_pub, cup_icon)
	host.call("_add_table_group", Vector2(66.0, 24.0), 3, is_pub, cup_icon)
	host.call("_add_table_group", Vector2(174.0, 18.0), 4, is_pub, cup_icon)
	host.call("_spawn_npc", &"cafe2_host", Vector2(-62.0, -12.0))
	host.call("_add_station_only", Vector2(-24.0, -16.0), &"side_job_cafe", "[E] Yan Is: Kafe / Barista Vardiyasi (12:00-17:00)", 24.0)
	host.call("_add_anim_fixture", "desk_crt", 2, Vector2(166.0, -48.0), 2.0, 0, Vector2.ZERO, false)
	host.call("_add_station_only", Vector2(166.0, -34.0), &"watch_match_tv", "[E] Kahve TV'sinden Lig & Rakip Ozetini Izle", 26.0)
	host.call("_add_story_prop", "res://assets/sprites/props/story/framed_vintage_team.png", Vector2(198.0, -58.0), -2, false)
	host.call("_add_station_only", Vector2(198.0, -38.0), &"inspect_vintage_photo", "[E] Duvardaki 25 Yillik Takim Fotografina Bak", 24.0)
	host.call("_build_restroom_corner", Vector2(236.0, -30.0), "Pub WC" if is_pub else "Kahve WC", false)

	var baba_hidden: bool = GameState.has_flag("baba_hiding_phase") or GameState.has_flag("baba_forever_broken")
	if not baba_hidden and (GameState.current_time_minutes < 18 * 60 or QuestDirector.has_available_trigger_at("corner_cafe")):
		UniverseDB.ensure_father(GameState.current_country_code)
		host.call("_spawn_npc", &"father_main", Vector2(142.0, -8.0))
	var kahve_role: StringName = &"elder" if (GameState.total_days % 5 == 0) else &"local"
	host.call("_spawn_interior_regular", 1, Vector2(-38.0, 20.0), kahve_role, true)
	host.call("_spawn_interior_regular", 2, Vector2(18.0, 26.0), &"fan", false)
	host.call("_spawn_interior_regular", 3, Vector2(204.0, 16.0), &"regular", false)

static func _build_real_estate(host: Node2D) -> void:
	host.call("_apply_room_layout",
		384.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 72.0, "door_y1": 118.0 }],
		[
			{ "x0": -112.0, "x1": 116.0, "name": "Emlak Vitrin & Satis" },
			{ "x0": 116.0, "x1": 272.0, "name": "Tapu & Proje Odasi" }
		]
	)
	host.call("_add_knock_door", 116.0, -6.0, 40.0, "[E] Tapu & Proje Odasi Kapisini Cal", "Emlakci: \"Buyurun, proje odasina gecebilirsiniz!\"", &"office")
	UniverseDB.ensure_realtor(GameState.current_country_code)
	host.call("_spawn_npc", &"realtor_main", Vector2(26.0, -20.0))
	host.call("_add_station_only", Vector2(-4.0, -18.0), &"open_real_estate", "[E] Satilik Evleri Incele & Satin Al (Emlak Katalogu)", 28.0)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(-4.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_add_anim_fixture", "water_cooler", 3, Vector2(-94.0, 6.0), 2.5, 0)
	host.call("_add_station_only", Vector2(194.0, -16.0), &"open_real_estate", "[E] Ev Maketleri & Tapu Masasi (Emlak)", 28.0)

static func _build_bistro_cafe(host: Node2D) -> void:
	host.call("_apply_room_layout",
		384.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 228.0, "door_y0": 72.0, "door_y1": 118.0 }],
		[
			{ "x0": -112.0, "x1": 116.0, "name": "Espresso & Pastane Bari" },
			{ "x0": 116.0, "x1": 272.0, "name": "Sakin Bistro Salonu" }
		]
	)
	var has_nephew_bistro: bool = GameState.has_flag("nephew_free_croissant")
	var echo_bistro: Dictionary = GameState.get_echo_treat_info()
	var pastry_prompt: String = "[E] Yegenin Ikrami: Kruvasan & Espresso (UCRETSIZ -> +24 Stamina)" if has_nephew_bistro else (
		"[E] Espresso & Kruvasan (%s)" % str(echo_bistro.get("tag", "UCRETSIZ")) if bool(echo_bistro.get("free", false)) else "[E] Espresso & Kruvasan Al (65 TL -> +24 Stamina)"
	)
	host.call("_add_prop", "res://assets/sprites/props/cafe_counter.png", Vector2(-10.0, -30.0), &"buy_pastry", pastry_prompt, Vector2(60.0, 20.0))
	if GameState.has_active_training_clash_at(&"bistro_cafe"):
		var cl_b: Dictionary = GameState.active_training_clash
		host.call("_add_station_only", Vector2(18.0, 12.0), &"training_clash", "[E] [!] IDMAN SAATI FIRSATI: %s (+4 Saat | Scout Kredisi!)" % str(cl_b.get("short_title", "Scout Yemegi")), 30.0)
	host.call("_add_story_prop", "res://assets/sprites/props/story/bakery_tray_croissant.png", Vector2(-24.0, -35.0), 2)
	if has_nephew_bistro:
		host.call("_add_story_prop", "res://assets/sprites/props/story/bakery_tray_croissant.png", Vector2(2.0, -35.0), 2)
		host.call("_add_story_prop", "res://assets/sprites/props/story/flour_notebook.png", Vector2(18.0, -33.0), 2)
		var nep_prof := NPCProfile.new()
		nep_prof.id = &"nephew_bistro_npc"
		nep_prof.full_name = "%s (Kruvasan Ustasi)" % QuestDirector.get_cast_var("sq_baskanin_yegeni_01", "nephew_name", "Yegen")
		nep_prof.age = 20
		nep_prof.temperament = &"cheerful"
		nep_prof.interest = &"family"
		nep_prof.philosophy = &"loyal"
		nep_prof.role = &"shopkeeper"
		nep_prof.is_football_world = false
		nep_prof.affection = 88.0
		nep_prof.appearance = CutsceneDirector.resolve_speaker_appearance("sq_baskanin_yegeni_01", "nephew_baker")
		var nep_actor := TownNPC.new()
		var npcs_root: Node2D = host.get("npcs_root") as Node2D
		npcs_root.add_child(nep_actor)
		nep_actor.setup(nep_prof, Vector2(28.0, -16.0))
		(host.get("_spawned_npcs") as Array).append(nep_actor)
	var bistro_tbl: String = "res://assets/sprites/props/cafe_table_cozy.png" if ResourceLoader.exists("res://assets/sprites/props/cafe_table_cozy.png") else "res://assets/sprites/props/card_table.png"
	host.call("_add_decor_table", bistro_tbl, Vector2(-24.0, 16.0), Vector2(26.0, 14.0))
	host.call("_add_decor_table", bistro_tbl, Vector2(56.0, 16.0), Vector2(26.0, 14.0))
	UniverseDB.ensure_bistro_host(GameState.current_country_code)
	host.call("_spawn_npc", &"bistro_host", Vector2(-56.0, -16.0))
	if GameState.current_time_minutes >= 15 * 60:
		host.call("_spawn_npc", &"romance_reporter", Vector2(182.0, 10.0))
	host.call("_add_decor_table", bistro_tbl, Vector2(198.0, -14.0), Vector2(26.0, 14.0))
	host.call("_add_story_prop", "res://assets/sprites/props/story/book_open.png", Vector2(198.0, -19.0), 2)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(196.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_add_station_only", Vector2(138.0, -24.0), &"cafe_magazine", "[E] Bulvar Dergisi & Spor Gazetesi Oku (+5 Stamina)", 24.0)
	host.call("_spawn_interior_regular", 1, Vector2(164.0, 14.0), &"regular", true)
	host.call("_spawn_interior_regular", 2, Vector2(234.0, -10.0), &"local", false)

static func _build_student_house(host: Node2D) -> void:
	host.call("_apply_room_layout",
		336.0, 144.0, -112.0, -78.0, 108.0,
		[{ "px": 216.0, "door_y0": 72.0, "door_y1": 116.0 }],
		[
			{ "x0": -112.0, "x1": 104.0, "name": "Daginik Ogrenci Salonu" },
			{ "x0": 104.0, "x1": 224.0, "name": "Daginik Yatak Odasi" }
		]
	)
	host.call("_spawn_npc", &"mate_nightlife", Vector2(18.0, -12.0))
	host.call("_add_s3_anim", "home/tv", 4, Vector2(-12.0, -38.0), 3.2, 0, true, "friend_tv")
	host.call("_add_station_only", Vector2(-12.0, -26.0), &"watch_match_tv", "[E] Dagilmis Salondaki TV'den Mac Ozeti Izle", 24.0)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(44.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	host.call("_add_s3_floor_decal", "mess/stain_1.png", Vector2(-62.0, 4.0), 0.92)
	host.call("_add_s3_floor_decal", "mess/stain_2.png", Vector2(40.0, 18.0), 0.90)
	host.call("_add_s3_floor_decal", "mess/stain_3.png", Vector2(-12.0, 30.0), 0.88)
	host.call("_add_s3_floor_decal", "mess/papers_1.png", Vector2(-42.0, 26.0), 0.95)
	host.call("_add_s3_floor_decal", "mess/papers_2.png", Vector2(68.0, 4.0), 0.95)
	host.call("_add_s3_floor_decal", "mess/puddle_1.png", Vector2(132.0, 18.0), 0.88)
	host.call("_add_s3_floor_decal", "mess/broken_glass.png", Vector2(168.0, 32.0), 0.92)
	host.call("_add_s3_prop", "home/boxes.png", Vector2(62.0, -30.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_s3_prop", "home/boxes.png", Vector2(124.0, 32.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_s3_prop", "mess/chair_toppled.png", Vector2(-68.0, 22.0), &"", "", Vector2(12.0, 10.0))
	host.call("_add_s3_prop", "mess/mop_bucket.png", Vector2(72.0, -10.0), &"", "", Vector2(12.0, 10.0))
	host.call("_add_s3_prop", "home/beanbag.png", Vector2(-44.0, -18.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_s3_prop", "food/soda_can.png", Vector2(-36.0, -4.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "food/plate.png", Vector2(46.0, 24.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "food/soda_can.png", Vector2(58.0, 26.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "home/desk_laptop.png", Vector2(156.0, -30.0), &"", "", Vector2(20.0, 14.0))
	host.call("_add_s3_prop", "home/books_pile.png", Vector2(196.0, 20.0), &"", "", Vector2(10.0, 10.0))

static func _build_teammate_house(host: Node2D, bid: StringName) -> void:
	var room_style_name: String = "Kaptanin Elit Salonu" if bid == &"friend_home_2" else ("Santrforun Modern Dairesi" if bid == &"friend_home_3" else "Orta Sahanin Studyosu")
	host.call("_apply_room_layout",
		336.0, 144.0, -112.0, -78.0, 108.0,
		[{ "px": 216.0, "door_y0": 72.0, "door_y1": 116.0 }],
		[
			{ "x0": -112.0, "x1": 104.0, "name": room_style_name },
			{ "x0": 104.0, "x1": 224.0, "name": "Yatak & Dinlenme Odasi" }
		]
	)
	var host_id: StringName = &"capt_main"
	if bid == &"friend_home_3":
		host_id = &"mate_striker"
	elif bid == &"friend_home_4":
		host_id = &"mate_mid"
	host.call("_spawn_npc", host_id, Vector2(18.0, -10.0))
	host.call("_add_s3_anim", "home/tv", 4, Vector2(-12.0, -38.0), 3.0, 0, true, "friend_tv")
	host.call("_add_station_only", Vector2(-12.0, -26.0), &"watch_match_tv", "[E] Arkadasinin TV'sinden Mac Ozeti Izle", 24.0)
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(44.0, -58.0), 1.5, -2, Vector2.ZERO, false)
	var sofa_tex: String = "home/sofa_teal.png" if bid == &"friend_home_2" else "home/sofa_grey.png"
	host.call("_add_s3_prop", sofa_tex, Vector2(-12.0, 14.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_s3_prop", "home/coffee_table.png", Vector2(-12.0, -2.0), &"", "", Vector2(14.0, 10.0))
	host.call("_add_s3_prop", "home/armchair_teal.png", Vector2(68.0, 16.0), &"", "", Vector2(14.0, 12.0))

static func _build_hospital(host: Node2D) -> void:
	host.call("_apply_room_layout",
		384.0, 144.0, -112.0, -78.0, 112.0,
		[{ "px": 212.0, "door_y0": 68.0, "door_y1": 116.0 }],
		[
			{ "x0": -112.0, "x1": 100.0, "name": "Acil Kabul & Bekleme" },
			{ "x0": 100.0, "x1": 272.0, "name": "Ortopedi & Fizik Tedavi" }
		]
	)
	var floor_rect: ColorRect = host.get("floor_rect") as ColorRect
	var wall_rect: ColorRect = host.get("wall_rect") as ColorRect
	floor_rect.visible = true
	floor_rect.color = Color(0.84, 0.90, 0.92, 1.0)
	wall_rect.visible = true
	wall_rect.color = Color(0.70, 0.80, 0.84, 1.0)
	InteriorPropCatalog.build_hospital_architecture(host, -112.0, -78.0, 384.0, 144.0, 100.0)

	host.call("_add_s3_prop", "hospital/nurse_station.png", Vector2(-34.0, -32.0), &"", "", Vector2(28.0, 16.0))
	host.call("_add_s3_prop", "hospital/wheelchair.png", Vector2(-88.0, 20.0), &"", "", Vector2(14.0, 14.0))
	host.call("_add_s3_prop", "home/sofa_grey.png", Vector2(42.0, 24.0), &"", "", Vector2(24.0, 12.0))
	host.call("_add_s3_prop", "home/plant_small.png", Vector2(-96.0, -34.0), &"", "", Vector2(10.0, 10.0))
	host.call("_add_anim_fixture", "wall_clock", 4, Vector2(20.0, -58.0), 1.5, -2, Vector2.ZERO, false)

	for r_c in [Rect2(-37.0, -64.0, 6.0, 16.0), Rect2(-42.0, -59.0, 16.0, 6.0)]:
		var cr := ColorRect.new()
		cr.position = r_c.position
		cr.size = r_c.size
		cr.color = Color(0.88, 0.18, 0.22, 1.0)
		cr.z_as_relative = false
		cr.z_index = -3
		host.add_child(cr)

	host.call("_add_s3_prop", "hospital/hosp_bed.png", Vector2(166.0, -24.0), &"hospital_physio", "[E] Fizik Tedavi & Doktor Muayenesi (Sakatlik -1G: 250 TL / Check-up: 110 TL)", Vector2(24.0, 20.0))
	host.call("_add_s3_prop", "hospital/iv_stand.png", Vector2(186.0, -28.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "hospital/bedside_table.png", Vector2(142.0, -32.0), &"", "", Vector2(12.0, 10.0))
	host.call("_add_s3_prop", "hospital/privacy_screen.png", Vector2(210.0, -26.0), &"", "", Vector2(14.0, 16.0))
	host.call("_add_s3_prop", "hospital/hosp_bed.png", Vector2(242.0, -24.0), &"", "", Vector2(24.0, 20.0))
	host.call("_add_s3_prop", "hospital/iv_stand.png", Vector2(260.0, -28.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "hospital/med_cabinet.png", Vector2(124.0, 28.0), &"", "", Vector2(14.0, 12.0))
	host.call("_add_s3_prop", "hospital/med_trolley.png", Vector2(154.0, 28.0), &"", "", Vector2(14.0, 10.0))
	host.call("_add_s3_prop", "hospital/oxygen_tank.png", Vector2(190.0, 28.0), &"", "", Vector2(10.0, 10.0))
	host.call("_add_s3_prop", "hospital/med_sink.png", Vector2(244.0, 28.0), &"", "", Vector2(14.0, 12.0))
	host.call("_spawn_interior_regular", 101, Vector2(136.0, -8.0), &"elder", false)
	host.call("_spawn_interior_regular", 102, Vector2(-34.0, -12.0), &"regular", false)
	host.call("_spawn_interior_regular", 103, Vector2(44.0, 10.0), &"local", false)

static func _build_halisaha_arena(host: Node2D) -> void:
	host.call("_apply_room_layout",
		432.0, 160.0, -216.0, -80.0, 216.0,
		[],
		[{ "x0": -216.0, "x1": 216.0, "name": "Halisaha Yapay Cim Saha" }]
	)
	var floor_rect: ColorRect = host.get("floor_rect") as ColorRect
	var wall_rect: ColorRect = host.get("wall_rect") as ColorRect
	floor_rect.visible = true
	floor_rect.color = Color(0.14, 0.48, 0.22, 1.0)
	wall_rect.visible = true
	wall_rect.color = Color(0.12, 0.18, 0.24, 1.0)

	for s_idx in range(8):
		if s_idx % 2 == 0:
			var stripe := ColorRect.new()
			stripe.position = Vector2(-216.0 + float(s_idx) * 54.0, -52.0)
			stripe.size = Vector2(54.0, 132.0)
			stripe.color = Color(0.17, 0.54, 0.25, 1.0)
			stripe.z_as_relative = false
			stripe.z_index = -4
			host.add_child(stripe)

	var pitch_lines := Line2D.new()
	pitch_lines.width = 1.6
	pitch_lines.default_color = Color(0.95, 0.98, 0.95, 0.82)
	pitch_lines.points = PackedVector2Array([
		Vector2(-192.0, -44.0), Vector2(192.0, -44.0),
		Vector2(192.0, 62.0), Vector2(-192.0, 62.0), Vector2(-192.0, -44.0)
	])
	pitch_lines.z_as_relative = false
	pitch_lines.z_index = -3
	host.add_child(pitch_lines)

	var mid_line := Line2D.new()
	mid_line.width = 1.6
	mid_line.default_color = Color(0.95, 0.98, 0.95, 0.82)
	mid_line.points = PackedVector2Array([Vector2(0.0, -44.0), Vector2(0.0, 62.0)])
	mid_line.z_as_relative = false
	mid_line.z_index = -3
	host.add_child(mid_line)

	var circle_line := Line2D.new()
	circle_line.width = 1.5
	circle_line.default_color = Color(0.95, 0.98, 0.95, 0.80)
	var c_pts := PackedVector2Array()
	for ci in range(25):
		var ang: float = (float(ci) / 24.0) * TAU
		c_pts.append(Vector2(cos(ang) * 24.0, 9.0 + sin(ang) * 20.0))
	circle_line.points = c_pts
	circle_line.z_as_relative = false
	circle_line.z_index = -3
	host.add_child(circle_line)

	host.call("_add_s3_prop", "town/floodlight_lamp.png", Vector2(-196.0, -64.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "town/floodlight_lamp.png", Vector2(0.0, -64.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "town/floodlight_lamp.png", Vector2(196.0, -64.0), &"", "", Vector2.ZERO, 2)
	host.call("_add_s3_prop", "town/bench_down.png", Vector2(-92.0, -52.0), &"", "", Vector2(22.0, 10.0))
	host.call("_add_s3_prop", "town/bench_down.png", Vector2(92.0, -52.0), &"", "", Vector2(22.0, 10.0))
	host.call("_add_s3_prop", "town/cone.png", Vector2(-112.0, 32.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "town/cone.png", Vector2(-94.0, 44.0), &"", "", Vector2(8.0, 8.0))
	host.call("_add_s3_prop", "town/cone.png", Vector2(-130.0, 44.0), &"", "", Vector2(8.0, 8.0))

	for gx in [-196.0, 190.0]:
		var goal_box := ColorRect.new()
		goal_box.position = Vector2(gx, -14.0)
		goal_box.size = Vector2(6.0, 46.0)
		goal_box.color = Color(0.92, 0.96, 0.98, 0.78)
		goal_box.z_as_relative = false
		goal_box.z_index = -2
		host.add_child(goal_box)

	if ResourceLoader.exists("res://assets/sprites/ball_pixel.png"):
		host.call("_add_prop", "res://assets/sprites/ball_pixel.png", Vector2(0.0, 9.0), &"halisaha_play_match", "[E] Halisaha Macina Cik! (3 Solo Hucum -> +XP & Prim)", Vector2(12.0, 12.0))
	else:
		host.call("_add_station_only", Vector2(0.0, 9.0), &"halisaha_play_match", "[E] Halisaha Macina Cik! (3 Solo Hucum -> +XP & Prim)", 28.0)
	host.call("_add_station_only", Vector2(-112.0, 38.0), &"halisaha_solo_drill", "[E] Hunilerde Sut & Calim Calis (-14 Enerji -> +Skyrim Beceri XP)", 26.0)
	host.call("_spawn_interior_regular", 201, Vector2(-62.0, -24.0), &"fan", false)
	host.call("_spawn_interior_regular", 202, Vector2(58.0, -18.0), &"student", false)
	host.call("_spawn_interior_regular", 203, Vector2(96.0, 26.0), &"local", false)
	host.call("_spawn_interior_regular", 204, Vector2(-142.0, -8.0), &"fan", false)
