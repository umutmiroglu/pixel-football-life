class_name InteriorSceneLoader
extends RefCounted

# Hibrit ic mekan sahne yukleyicisi (DAG uyumlu: BuildingInterior tipini hard-type etmez).
# Kayitli .tscn sahnesi olan odalari editorde duzenlenebilir dugum agacindan kurar;
# donusturulmemis diger odalar mevcut InteriorRoomLayouts akisina dokunmadan devam eder.

const ROOM_SCENE_PATHS: Dictionary = {
	&"home": "res://scenes/world/interiors/home_studio.tscn",
	&"home_apt": "res://scenes/world/interiors/home_apt.tscn",
	&"home_garden": "res://scenes/world/interiors/home_garden.tscn",
	&"home_villa": "res://scenes/world/interiors/home_villa.tscn",
	&"corner_cafe": "res://scenes/world/interiors/corner_cafe.tscn",
	&"gol_cafe": "res://scenes/world/interiors/gol_cafe.tscn",
	&"bistro_cafe": "res://scenes/world/interiors/bistro_cafe.tscn",
	&"nightclub": "res://scenes/world/interiors/nightclub.tscn",
	&"sport_shop": "res://scenes/world/interiors/sport_shop.tscn",
	&"clubhouse": "res://scenes/world/interiors/clubhouse.tscn",
	&"press_center": "res://scenes/world/interiors/press_center.tscn",
	&"real_estate": "res://scenes/world/interiors/real_estate.tscn",
	&"friend_home_1": "res://scenes/world/interiors/student_house.tscn",
	&"friend_home_2": "res://scenes/world/interiors/teammate_house.tscn",
	&"friend_home_3": "res://scenes/world/interiors/teammate_house.tscn",
	&"friend_home_4": "res://scenes/world/interiors/teammate_house.tscn",
	&"hospital": "res://scenes/world/interiors/hospital.tscn",
	&"halisaha_arena": "res://scenes/world/interiors/halisaha_arena.tscn",
}

static func has_room_scene(bid: StringName) -> bool:
	if not ROOM_SCENE_PATHS.has(bid):
		return false
	return ResourceLoader.exists(str(ROOM_SCENE_PATHS[bid]))

static func get_room_scene_path(bid: StringName) -> String:
	return str(ROOM_SCENE_PATHS.get(bid, ""))

static func load_room_scene(host: Node2D, bid: StringName, is_night: bool) -> Node2D:
	var scene_path: String = get_room_scene_path(bid)
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return null
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		push_error("InteriorSceneLoader: Sahne yuklenemedi: %s" % scene_path)
		return null

	var room_node: Node2D = packed.instantiate() as Node2D
	if room_node == null:
		return null
	room_node.name = "ActiveRoomScene"
	room_node.y_sort_enabled = true

	var active_variant: StringName = _resolve_room_variant(bid)

	# 1. Kosullu / varyant dugumlerini agaca eklemeden once temizle (fizik/ObjectDB sizintisi olmadan)
	_filter_conditional_nodes(room_node, active_variant)

	# 2. Oda sinirlari, duvarlar, kamera limitleri ve interior_colliders.json gomulu carpismalarini uygula
	var room_sz: Vector2 = room_node.get("room_size") as Vector2
	var room_orig: Vector2 = room_node.get("room_origin") as Vector2
	var door_cx: float = float(room_node.get("door_center_x"))
	var raw_divs: Array = room_node.get("dividers") as Array
	var raw_zones: Array = room_node.get("zones") as Array
	var resolved_zones: Array = _resolve_zones_for_room(bid, raw_zones, active_variant)
	var use_baked: bool = bool(room_node.get("use_baked_colliders"))
	host.call(
		"_apply_room_layout",
		room_sz.x,
		room_sz.y,
		room_orig.x,
		room_orig.y,
		door_cx,
		raw_divs,
		resolved_zones,
		use_baked
	)
	var extra_walls: Array = room_node.get("extra_walls") as Array
	var walls_root: Node2D = host.get_node_or_null("Walls") as Node2D
	if walls_root != null and extra_walls != null:
		for ew_v in extra_walls:
			if ew_v is Dictionary:
				var ew: Dictionary = ew_v as Dictionary
				var c: Vector2 = ew.get("center", Vector2.ZERO) as Vector2
				var s: Vector2 = ew.get("size", Vector2(16.0, 14.0)) as Vector2
				host.call("_add_wall_box", walls_root, c, s)
	var k_doors: Variant = room_node.get("knock_doors")
	if k_doors is Array:
		for kd_v in (k_doors as Array):
			if kd_v is Dictionary:
				var kd: Dictionary = kd_v as Dictionary
				host.call(
					"_add_knock_door",
					float(kd.get("div_wx", 0.0)),
					float(kd.get("door_wy0", -16.0)),
					float(kd.get("door_wy1", 34.0)),
					str(kd.get("prompt", "")),
					str(kd.get("reply", "")),
					StringName(str(kd.get("style", "office")))
				)

	# 3. Kabuk arkaplanini gizle, sahneyi ekle ve gunduz/gece arkaplanini senkronize et
	for shell_bg in ["FloorRect", "BackWallRect", "CustomInteriorBg"]:
		var n_bg: CanvasItem = host.get_node_or_null(shell_bg) as CanvasItem
		if n_bg != null:
			n_bg.visible = false
	host.add_child(room_node)
	sync_room_background(room_node, is_night)

	# 4. Props grubuna golge ve animasyonlu fixture kaydi bagla
	var props_group: Node2D = room_node.get_node_or_null("Props") as Node2D
	if props_group != null:
		props_group.y_sort_enabled = true
		_attach_shadows_recursive(host, props_group)
	_register_anim_fixtures_recursive(host, room_node)

	# 5. Marker2D noktalarini oku ve BuildingInterior ozel konumlarini senkronize et
	var markers: Dictionary = collect_scene_markers(room_node)
	_sync_host_markers(host, bid, markers)

	# 6. Interactables dugumlerini _exit_pos ve _stations listesine kaydet
	_register_interactables(host, room_node, bid, active_variant)

	# 7. Oda dinamik icerigi (hikaye proplari, kupalar, NPC'ler)
	_spawn_dynamic_room_content(host, bid, markers)

	return room_node

static func sync_room_background(room_node: Node2D, is_night: bool) -> void:
	if room_node == null or not is_instance_valid(room_node):
		return
	var bg_spr: Sprite2D = room_node.get_node_or_null("Visuals/RoomBackground") as Sprite2D
	if bg_spr == null:
		return
	var day_tex: Texture2D = room_node.get("day_bg_texture") as Texture2D
	var night_tex: Texture2D = room_node.get("night_bg_texture") as Texture2D
	if is_night and night_tex != null:
		bg_spr.texture = night_tex
	elif day_tex != null:
		bg_spr.texture = day_tex

static func collect_scene_markers(room_node: Node2D) -> Dictionary:
	var result: Dictionary = {}
	if room_node == null or not is_instance_valid(room_node):
		return result
	var markers_root: Node = room_node.get_node_or_null("Markers")
	if markers_root == null:
		return result
	_collect_markers_recursive(markers_root, result)
	return result

static func _collect_markers_recursive(parent: Node, out: Dictionary) -> void:
	for ch in parent.get_children():
		if ch is Marker2D:
			var m := ch as Marker2D
			out[String(m.name)] = m.global_position if m.is_inside_tree() else m.position
		if ch.get_child_count() > 0:
			_collect_markers_recursive(ch, out)

static func _resolve_room_variant(bid: StringName) -> StringName:
	if bid == &"corner_cafe":
		return &"pub" if GameState.current_country_code != "TR" else &"tr"
	if bid == &"gol_cafe":
		return &"romance" if (GameState.romance_status == &"dating" or GameState.romance_status == &"moved_together") else &"default"
	if bid == &"friend_home_2":
		return &"captain"
	if bid == &"friend_home_3" or bid == &"friend_home_4":
		return &"teammate"
	return &""

static func _resolve_zones_for_room(bid: StringName, raw_zones: Array, active_variant: StringName) -> Array:
	var out: Array = []
	var bid_name_key: String = "%s_name" % String(bid)
	for zv in raw_zones:
		if not (zv is Dictionary):
			continue
		var z: Dictionary = (zv as Dictionary).duplicate(true)
		if bid == &"corner_cafe" and active_variant == &"pub" and z.has("pub_name"):
			z["name"] = str(z["pub_name"])
		elif z.has(bid_name_key):
			z["name"] = str(z[bid_name_key])
		out.append(z)
	return out

static func _node_passes_conditions(node: Node, active_variant: StringName) -> bool:
	var req_item: StringName = &""
	var forb_item: StringName = &""
	var req_flag: String = ""
	var forb_flag: String = ""
	var req_trophy: String = ""
	var v_tag: StringName = &""

	if node is InteriorInteractable:
		var inter := node as InteriorInteractable
		req_item = inter.required_item
		forb_item = inter.forbidden_item
		v_tag = inter.variant_tag
	else:
		if node.has_meta("required_item"):
			req_item = StringName(str(node.get_meta("required_item")))
		if node.has_meta("forbidden_item"):
			forb_item = StringName(str(node.get_meta("forbidden_item")))
		if node.has_meta("variant_tag"):
			v_tag = StringName(str(node.get_meta("variant_tag")))
	if node.has_meta("required_flag"):
		req_flag = str(node.get_meta("required_flag"))
	if node.has_meta("forbidden_flag"):
		forb_flag = str(node.get_meta("forbidden_flag"))
	if node.has_meta("required_trophy"):
		req_trophy = str(node.get_meta("required_trophy"))

	if req_item != &"" and not GameState.has_item(req_item):
		return false
	if forb_item != &"" and GameState.has_item(forb_item):
		return false
	if not req_flag.is_empty() and not GameState.has_flag(req_flag):
		return false
	if not forb_flag.is_empty() and GameState.has_flag(forb_flag):
		return false
	if not req_trophy.is_empty() and int(GameState.get_trophy_counts().get(req_trophy, 0)) <= 0:
		return false
	if v_tag != &"" and active_variant != &"" and v_tag != active_variant:
		return false
	return true

static func _filter_conditional_nodes(parent: Node, active_variant: StringName) -> void:
	var children: Array[Node] = parent.get_children()
	for ch in children:
		if not _node_passes_conditions(ch, active_variant):
			parent.remove_child(ch)
			ch.free()
			continue
		# Editorde ust uste binmesin diye gizlenmis aktif varyant/kosul dugumlerini gorunur yap
		if ch is CanvasItem and (ch.has_meta("required_item") or ch.has_meta("required_flag") or ch.has_meta("required_trophy") or ch.has_meta("variant_tag")):
			(ch as CanvasItem).visible = true
		if ch.get_child_count() > 0:
			_filter_conditional_nodes(ch, active_variant)

static func _attach_shadows_recursive(host: Node2D, parent: Node) -> void:
	for ch in parent.get_children():
		if ch is StaticBody2D:
			var body := ch as StaticBody2D
			if not bool(body.get_meta("no_shadow", false)) and body.get_node_or_null("PropShadow") == null:
				var col: CollisionShape2D = body.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col != null and col.shape is RectangleShape2D:
					host.call("_attach_prop_shadow", body, (col.shape as RectangleShape2D).size)
		elif ch.get_child_count() > 0:
			_attach_shadows_recursive(host, ch)

const ANIM_SOURCE_DIRS: Dictionary = {
	"interiors": "res://assets/sprites/interiors/anim/",
	"sprint3": "res://assets/sprites/sprint3/",
	"pixel16": "res://assets/sprites/pixel16/",
	"office_home": "res://assets/sprites/props/office_home/anim/",
	"food_extra": "res://assets/sprites/props/food_extra/anim/",
	"town_modern": "res://assets/sprites/props/town_modern/anim/",
	"lights": "res://assets/sprites/lights/anim/",
}

static func resolve_anim_frame_path(src: String, prefix: String, frame_idx: int) -> String:
	if prefix.begins_with("res://"):
		return "%s_f%d.png" % [prefix, frame_idx]
	var base_dir: String = str(ANIM_SOURCE_DIRS.get(src, "res://assets/sprites/interiors/anim/"))
	return "%s%s_f%d.png" % [base_dir, prefix, frame_idx]

static func _register_anim_fixtures_recursive(host: Node2D, parent: Node) -> void:
	var fixtures: Array = host.get("_anim_fixtures") as Array
	for ch in parent.get_children():
		if ch is Sprite2D:
			var spr := ch as Sprite2D
			if spr.has_meta("anim_prefix"):
				var prefix: String = str(spr.get_meta("anim_prefix"))
				var frame_count: int = int(spr.get_meta("anim_frames", 2))
				var fps: float = float(spr.get_meta("anim_fps", 2.0))
				var src: String = str(spr.get_meta("anim_source", "interiors"))
				var tag: String = str(spr.get_meta("anim_tag", prefix))
				var frames: Array[Texture2D] = []
				for i in range(1, frame_count + 1):
					var p: String = resolve_anim_frame_path(src, prefix, i)
					if ResourceLoader.exists(p):
						var t: Texture2D = load(p) as Texture2D
						if t != null:
							frames.append(t)
				if not frames.is_empty():
					spr.texture = frames[0]
					if tag == "shower":
						spr.visible = false
					fixtures.append({ "sprite": spr, "frames": frames, "fps": fps, "prefix": tag })
			elif spr.has_meta("anim_strip_frames") and spr.texture != null:
				var strip_count: int = maxi(int(spr.get_meta("anim_strip_frames", 1)), 1)
				var strip_fps: float = float(spr.get_meta("anim_fps", 4.0))
				var strip_tag: String = str(spr.get_meta("anim_tag", spr.name))
				var base_tex: Texture2D = spr.texture
				var tex_w: int = base_tex.get_width()
				var tex_h: int = base_tex.get_height()
				if strip_count > 1 and tex_w >= strip_count and tex_h > 0:
					var fw: float = float(tex_w) / float(strip_count)
					var strip_frames: Array[Texture2D] = []
					for i in range(strip_count):
						var atlas := AtlasTexture.new()
						atlas.atlas = base_tex
						atlas.region = Rect2(fw * float(i), 0.0, fw, float(tex_h))
						strip_frames.append(atlas)
					spr.hframes = 1
					spr.frame = 0
					spr.texture = strip_frames[0]
					fixtures.append({ "sprite": spr, "frames": strip_frames, "fps": strip_fps, "prefix": strip_tag })
		if ch.get_child_count() > 0:
			_register_anim_fixtures_recursive(host, ch)

static func _sync_host_markers(host: Node2D, bid: StringName, markers: Dictionary) -> void:
	if markers.has("center"):
		host.set("_home_center_anchor", markers["center"] as Vector2)
	if markers.has("pc_chair"):
		host.set("_home_pc_anchor", markers["pc_chair"] as Vector2)
	if markers.has("home_mirror_stand"):
		host.set("_home_mirror_stand_pos", markers["home_mirror_stand"] as Vector2)
	if markers.has("home_cook_pos"):
		host.set("_home_cook_pos", markers["home_cook_pos"] as Vector2)
	if markers.has("home_eat_pos"):
		host.set("_home_eat_pos", markers["home_eat_pos"] as Vector2)
	if markers.has("home_tv_pos"):
		host.set("_home_tv_pos", markers["home_tv_pos"] as Vector2)
	if markers.has("player_spawn"):
		var pl: Node2D = host.get("player") as Node2D
		if pl != null:
			pl.position = markers["player_spawn"] as Vector2
	elif bid == &"home":
		pass

static func _register_interactables(host: Node2D, room_node: Node2D, bid: StringName, active_variant: StringName) -> void:
	var inter_root: Node = room_node.get_node_or_null("Interactables")
	if inter_root == null:
		return
	for ch in inter_root.get_children():
		if not (ch is InteriorInteractable):
			continue
		var inter := ch as InteriorInteractable
		var pos: Vector2 = inter.get_effective_position()
		if inter.action_id == &"exit":
			host.set("_exit_pos", pos)
			continue
		if inter.action_id == &"":
			continue
		var prompt: String = _resolve_dynamic_prompt(bid, inter.action_id, inter.prompt_text, active_variant)
		host.call("_add_station_only", pos, inter.action_id, prompt, inter.get_effective_radius())

static func _resolve_dynamic_prompt(bid: StringName, action_id: StringName, default_prompt: String, active_variant: StringName) -> String:
	if bid == &"corner_cafe":
		var is_pub: bool = (active_variant == &"pub")
		if action_id == &"buy_tea":
			var echo_tea: Dictionary = GameState.get_echo_treat_info()
			if is_pub:
				return "[E] Pub Ikrami: Pint Bira & Atistirmalik (%s)" % str(echo_tea.get("tag", "UCRETSIZ")) if bool(echo_tea.get("free", false)) else "[E] Pub Tezgahindan Icecek Al (55 TL)"
			return "[E] Sicak Cay Ic (%s)" % str(echo_tea.get("tag", "UCRETSIZ")) if bool(echo_tea.get("free", false)) else "[E] Sicak Cay Ic (35 TL)"
		if action_id == &"play_cards":
			return "[E] 21 Iskambil Masasina Otur! [!] HIKAYE!" if QuestDirector.has_available_trigger_at("cafe_card_table") else "[E] 21 Iskambil Masasina Otur!"
		if action_id == &"use_restroom":
			var label_txt: String = "Pub WC" if is_pub else "Kahve WC"
			return "[E] %s — Elini Yuzunu Yika & Tazelen" % label_txt
	elif bid == &"gol_cafe":
		if action_id == &"buy_coffee":
			var echo_coffee: Dictionary = GameState.get_echo_treat_info()
			return "[E] Sicak Kahve Ic (%s)" % str(echo_coffee.get("tag", "UCRETSIZ")) if bool(echo_coffee.get("free", false)) else "[E] Sicak Kahve Ic (50 TL)"
	elif bid == &"bistro_cafe":
		if action_id == &"buy_pastry":
			if GameState.has_flag("nephew_free_croissant"):
				return "[E] Yegenin Ikrami: Kruvasan & Espresso (UCRETSIZ -> +24 Stamina)"
			var echo_bistro: Dictionary = GameState.get_echo_treat_info()
			return "[E] Espresso & Kruvasan (%s)" % str(echo_bistro.get("tag", "UCRETSIZ")) if bool(echo_bistro.get("free", false)) else "[E] Espresso & Kruvasan Al (65 TL -> +24 Stamina)"
	return default_prompt

static func _spawn_dynamic_room_content(host: Node2D, bid: StringName, markers: Dictionary) -> void:
	match bid:
		&"home", &"home_apt", &"home_garden", &"home_villa":
			if GameState.romance_status == &"moved_together" and GameState.get_primary_home_id() == bid:
				host.call("_spawn_npc", &"barista_main", markers.get("npc_partner_spawn", Vector2(30.0, 12.0)) as Vector2)
			var pc_pos: Vector2 = markers.get("story_pc_anchor", Vector2(68.0, -28.0)) as Vector2
			var bed_pos: Vector2 = markers.get("story_bed_anchor", Vector2(-68.0, -28.0)) as Vector2
			var sink_pos: Vector2 = markers.get("story_sink_ledge", Vector2(148.0, -44.0)) as Vector2
			var shelf_pos: Vector2 = markers.get("story_trophy_shelf", Vector2(96.0, -28.0)) as Vector2
			host.call("_spawn_home_story_props", pc_pos, bed_pos, sink_pos)
			host.call("_spawn_home_earned_trophies", shelf_pos, pc_pos, GameState.has_item(&"home_trophy_shelf"))

		&"corner_cafe":
			host.call("_spawn_npc", &"cafe2_host", markers.get("npc_cafe2_host", Vector2(-62.0, -12.0)) as Vector2)
			var baba_hidden: bool = GameState.has_flag("baba_hiding_phase") or GameState.has_flag("baba_forever_broken")
			if not baba_hidden and (GameState.current_time_minutes < 18 * 60 or QuestDirector.has_available_trigger_at("corner_cafe")):
				UniverseDB.ensure_father(GameState.current_country_code)
				host.call("_spawn_npc", &"father_main", markers.get("npc_father_main", Vector2(142.0, -8.0)) as Vector2)
			var kahve_role: StringName = &"elder" if (GameState.total_days % 5 == 0) else &"local"
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(-38.0, 20.0)) as Vector2, kahve_role, true)
			host.call("_spawn_interior_regular", 2, markers.get("npc_regular_2", Vector2(18.0, 26.0)) as Vector2, &"fan", false)
			host.call("_spawn_interior_regular", 3, markers.get("npc_regular_3", Vector2(204.0, 16.0)) as Vector2, &"regular", false)

		&"gol_cafe":
			if GameState.has_active_training_clash_at(&"gol_cafe"):
				var cl_g: Dictionary = GameState.active_training_clash
				host.call(
					"_add_station_only",
					markers.get("training_clash_spot", Vector2(22.0, -8.0)) as Vector2,
					&"training_clash",
					"[E] [!] IDMAN SAATI FIRSATI: %s (+4 Saat | +%d TL)" % [str(cl_g.get("short_title", "Turnuva")), int(cl_g.get("cash_reward", 180))],
					30.0
				)
			host.call("_spawn_npc", &"barista_main", markers.get("npc_barista_main", Vector2(-46.0, -16.0)) as Vector2)
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(-84.0, 12.0)) as Vector2, &"student", true)
			host.call("_spawn_interior_regular", 2, markers.get("npc_regular_2", Vector2(78.0, -6.0)) as Vector2, &"regular", false)
			host.call("_spawn_interior_regular", 3, markers.get("npc_regular_3", Vector2(146.0, -14.0)) as Vector2, &"fan", true)
			host.call("_spawn_interior_regular", 4, markers.get("npc_regular_4", Vector2(204.0, 24.0)) as Vector2, &"local", false)

		&"bistro_cafe":
			if GameState.has_active_training_clash_at(&"bistro_cafe"):
				var cl_b: Dictionary = GameState.active_training_clash
				host.call(
					"_add_station_only",
					markers.get("training_clash_spot", Vector2(18.0, 12.0)) as Vector2,
					&"training_clash",
					"[E] [!] IDMAN SAATI FIRSATI: %s (+4 Saat | Scout Kredisi!)" % str(cl_b.get("short_title", "Scout Yemegi")),
					30.0
				)
			if GameState.has_flag("nephew_free_croissant"):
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
				if npcs_root != null:
					npcs_root.add_child(nep_actor)
					nep_actor.setup(nep_prof, markers.get("npc_nephew_baker", Vector2(28.0, -16.0)) as Vector2)
					(host.get("_spawned_npcs") as Array).append(nep_actor)
			UniverseDB.ensure_bistro_host(GameState.current_country_code)
			host.call("_spawn_npc", &"bistro_host", markers.get("npc_bistro_host", Vector2(-56.0, -16.0)) as Vector2)
			if GameState.current_time_minutes >= 15 * 60:
				host.call("_spawn_npc", &"romance_reporter", markers.get("npc_romance_reporter", Vector2(182.0, 10.0)) as Vector2)
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(164.0, 14.0)) as Vector2, &"regular", true)
			host.call("_spawn_interior_regular", 2, markers.get("npc_regular_2", Vector2(234.0, -10.0)) as Vector2, &"local", false)

		&"nightclub":
			host.call("_spawn_npc", &"mate_nightlife", markers.get("npc_mate_nightlife", Vector2(78.0, 14.0)) as Vector2)
			host.call("_spawn_npc", &"romance_musician", markers.get("npc_romance_musician", Vector2(-52.0, -10.0)) as Vector2)
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(-84.0, 16.0)) as Vector2, &"regular", true)
			host.call("_spawn_interior_regular", 2, markers.get("npc_regular_2", Vector2(-44.0, 14.0)) as Vector2, &"fan", false)
			host.call("_spawn_interior_regular", 3, markers.get("npc_regular_3", Vector2(38.0, 20.0)) as Vector2, &"student", true)
			host.call("_spawn_interior_regular", 4, markers.get("npc_regular_4", Vector2(-24.0, 32.0)) as Vector2, &"local", false)
			host.call("_spawn_interior_regular", 5, markers.get("npc_regular_5", Vector2(46.0, -4.0)) as Vector2, &"regular", false)
			host.call("_spawn_interior_regular", 6, markers.get("npc_regular_6", Vector2(158.0, 16.0)) as Vector2, &"fan", false)
			host.call("_spawn_interior_regular", 7, markers.get("npc_regular_7", Vector2(226.0, 18.0)) as Vector2, &"regular", true)
			host.call("_spawn_interior_regular", 8, markers.get("npc_regular_8", Vector2(282.0, 12.0)) as Vector2, &"fan", false)

		&"sport_shop":
			host.call("_spawn_npc", &"shop_owner", markers.get("npc_shop_owner", Vector2(46.0, -14.0)) as Vector2)
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(148.0, -14.0)) as Vector2, &"fan", false)

		&"clubhouse":
			UniverseDB.ensure_club_secretary(GameState.current_country_code)
			host.call("_spawn_npc", &"club_secretary", markers.get("npc_club_secretary", Vector2(26.0, -20.0)) as Vector2)
			host.call("_spawn_npc", &"chairman_main", markers.get("npc_chairman_main", Vector2(180.0, -20.0)) as Vector2)
			host.call("_spawn_npc", &"agent_main", markers.get("npc_agent_main", Vector2(274.0, -16.0)) as Vector2)

		&"press_center":
			if GameState.has_active_training_clash_at(&"press_center"):
				var cl_p: Dictionary = GameState.active_training_clash
				host.call(
					"_add_station_only",
					markers.get("training_clash_spot", Vector2(18.0, 2.0)) as Vector2,
					&"training_clash",
					"[E] [!] IDMAN SAATI FIRSATI: %s (+4.5 Saat | +%d TL)" % [str(cl_p.get("short_title", "Cekim")), int(cl_p.get("cash_reward", 420))],
					30.0
				)
			host.call("_spawn_npc", &"press_main", markers.get("npc_press_main", Vector2(270.0, -16.0)) as Vector2)
			if GameState.current_time_minutes < 17 * 60:
				host.call("_spawn_npc", &"romance_reporter", markers.get("npc_romance_reporter", Vector2(-6.0, 6.0)) as Vector2)
			host.call("_spawn_interior_regular", 1, markers.get("npc_regular_1", Vector2(42.0, 10.0)) as Vector2, &"local", true)

		&"real_estate":
			UniverseDB.ensure_realtor(GameState.current_country_code)
			host.call("_spawn_npc", &"realtor_main", markers.get("npc_realtor_main", Vector2(26.0, -20.0)) as Vector2)

		&"friend_home_1":
			host.call("_spawn_npc", &"mate_nightlife", markers.get("npc_mate_nightlife", Vector2(18.0, -12.0)) as Vector2)

		&"friend_home_2", &"friend_home_3", &"friend_home_4":
			var host_id: StringName = &"capt_main"
			if bid == &"friend_home_3":
				host_id = &"mate_striker"
			elif bid == &"friend_home_4":
				host_id = &"mate_mid"
			host.call("_spawn_npc", host_id, markers.get("npc_teammate_host", Vector2(18.0, -10.0)) as Vector2)

		&"hospital":
			host.call("_spawn_interior_regular", 101, markers.get("npc_regular_101", Vector2(136.0, -8.0)) as Vector2, &"elder", false)
			host.call("_spawn_interior_regular", 102, markers.get("npc_regular_102", Vector2(-34.0, -12.0)) as Vector2, &"regular", false)
			host.call("_spawn_interior_regular", 103, markers.get("npc_regular_103", Vector2(44.0, 10.0)) as Vector2, &"local", false)

		&"halisaha_arena":
			host.call("_spawn_interior_regular", 201, markers.get("npc_regular_201", Vector2(-62.0, -24.0)) as Vector2, &"fan", false)
			host.call("_spawn_interior_regular", 202, markers.get("npc_regular_202", Vector2(58.0, -18.0)) as Vector2, &"student", false)
			host.call("_spawn_interior_regular", 203, markers.get("npc_regular_203", Vector2(96.0, 26.0)) as Vector2, &"local", false)
			host.call("_spawn_interior_regular", 204, markers.get("npc_regular_204", Vector2(-142.0, -8.0)) as Vector2, &"fan", false)
