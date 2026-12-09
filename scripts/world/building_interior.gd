class_name BuildingInterior
extends Node2D

const TOWN_SCENE_PATH: String = "res://scenes/world/starter_town.tscn"
const CARDS_SCENE_PATH: String = "res://scenes/minigames/cafe_cards_scene.tscn"
const MATCH_SCENE_PATH: String = "res://scenes/match/match_prototype.tscn"
const COLLIDERS_JSON_PATH: String = "res://data/json/interior_colliders.json"

const EXIT_POS: Vector2 = Vector2(0.0, 56.0)
static var _colliders_cache: Dictionary = {}

@onready var floor_rect: ColorRect = $FloorRect
@onready var wall_rect: ColorRect = $BackWallRect
@onready var custom_bg_sprite: Sprite2D = $CustomInteriorBg
@onready var props_root: Node2D = $Props
@onready var npcs_root: Node2D = $NPCs
@onready var player: TownPlayer = $TownPlayer
@onready var player_camera: Camera2D = $TownPlayer/Camera2D

@onready var header_label: Label = %InteriorHeaderLabel
@onready var prompt_label: Label = %InteriorPromptLabel
@onready var toast_label: Label = %InteriorToastLabel
@onready var dialogue_box: StoryDialogueBox = $HUD/Root/StoryDialogueBox
@onready var pc_modal: PCHubModal = $HUD/Root/PCHubModal
@onready var negotiation_modal: NegotiationModal = $HUD/Root/NegotiationModal
@onready var sleep_overlay: SleepTransitionOverlay = $HUD/Root/SleepTransitionOverlay

var _interior_id: StringName = &"home"
var _active_room_scene: Node2D = null
var _exit_pos: Vector2 = EXIT_POS
var _room_bounds: Rect2 = Rect2(-112.0, -78.0, 224.0, 144.0)
var _room_zones: Array[Dictionary] = []
var _knock_doors: Array[Dictionary] = []
var _last_zone_label: String = ""
var _pending_home_reload: bool = false
var _home_pc_anchor: Vector2 = Vector2(68.0, -8.0)
var _home_center_anchor: Vector2 = Vector2(0.0, 10.0)
var _home_mirror_stand_pos: Vector2 = Vector2(158.0, -29.0)
var _home_cook_pos: Vector2 = Vector2(-24.0, 26.0)
var _home_eat_pos: Vector2 = Vector2(-24.0, 36.0)
var _home_tv_pos: Vector2 = Vector2(2.0, -32.0)
var _mirror_cam_zoomed: bool = false
var _mirror_ritual_just_brushed: bool = false
var _stations: Array[Dictionary] = []
var _spawned_npcs: Array[TownNPC] = []
var _active_type: StringName = &""
var _active_station: Dictionary = {}
var _active_npc: TownNPC = null
var _toast_tween: Tween = null
var _club_lights: Array[Sprite2D] = []
var _club_light_t: float = 0.0
var _anim_fixtures: Array[Dictionary] = []
var _anim_t: float = 0.0
var _shower_running_timer: float = 0.0
var _day_sunbeams: Array[Sprite2D] = []
var _evening_glows: Array[Sprite2D] = []
var _dust_sprite: Sprite2D = null
var _dust_frames: Array[Texture2D] = []
var _interior_modulate: CanvasModulate = null
var _interact_bubble: InteractBubble = null
var _map_modal: TownMapModal = null
var _journal_modal: QuestJournalModal = null
var _phone_modal: PhoneModal = null
var _side_job_modal: SideJobMinigameModal = null
var _landlord_modal: PanelContainer = null
var _inner_voice_modal: InnerVoiceModal = null
var _pending_sleep_after_mirror: bool = false
var _return_to_town_after_gala: bool = false
var _bg_is_night: bool = false
var _prop_shadow_tex: Texture2D = null
var _ambient_bark_global_cd: float = 1.0
var _club_bar_modal: PanelContainer = null
var _club_drinks_tonight: int = 0
var _interior_hint_bar: ColorRect = null
var _interior_hint_label: Label = null
var _first_exit_reminded: bool = false

func _ready() -> void:
	Engine.time_scale = 1.0
	_interior_id = GameState.current_interior_id

	y_sort_enabled = true
	props_root.y_sort_enabled = true
	npcs_root.y_sort_enabled = true
	for bg_name in ["OuterVoid", "FloorRect", "BackWallRect", "CustomInteriorBg", "ExitMat", "ExitLbl"]:
		if has_node(bg_name):
			var bg_n: CanvasItem = get_node(bg_name) as CanvasItem
			if bg_n != null:
				bg_n.z_as_relative = false
				bg_n.z_index = -5
	# Prototip çıkış etiketi ve düz dikdörtgen yerine çizilmiş ahşap eşik + InteractBubble kullan
	if has_node("ExitLbl"):
		($ExitLbl as CanvasItem).visible = false
	if has_node("ExitMat"):
		($ExitMat as CanvasItem).visible = false

	_prop_shadow_tex = _build_prop_shadow_tex()
	_interior_modulate = CanvasModulate.new()
	add_child(_interior_modulate)
	_interact_bubble = InteractBubble.new()
	add_child(_interact_bubble)

	dialogue_box.finished.connect(_on_dialogue_finished)
	CutsceneDirector.cutscene_finished.connect(_on_dialogue_finished)
	pc_modal.closed.connect(_on_modal_closed)
	pc_modal.quest_packet_triggered.connect(_on_pc_quest_triggered)
	pc_modal.home_upgraded.connect(_on_home_upgraded)
	negotiation_modal.closed.connect(_on_negotiation_closed)
	sleep_overlay.sleep_finished.connect(_on_sleep_finished)
	_map_modal = TownMapModal.new()
	$HUD/Root.add_child(_map_modal)
	_map_modal.closed.connect(_on_modal_closed)
	_journal_modal = QuestJournalModal.new()
	$HUD/Root.add_child(_journal_modal)
	_journal_modal.closed.connect(_on_modal_closed)
	_phone_modal = PhoneModal.new()
	$HUD/Root.add_child(_phone_modal)
	_phone_modal.closed.connect(_on_modal_closed)
	_side_job_modal = SideJobMinigameModal.new()
	$HUD/Root.add_child(_side_job_modal)
	_side_job_modal.finished.connect(_on_side_job_minigame_finished)
	_inner_voice_modal = InnerVoiceModal.new()
	$HUD/Root.add_child(_inner_voice_modal)
	_inner_voice_modal.closed.connect(_on_inner_voice_closed)
	_build_interior_hint_bar()
	GameState.time_changed.connect(_on_time_changed)
	GameState.passed_out_at_night.connect(_on_passed_out_at_night)
	GameState.pc_inbox_updated.connect(_refresh_header)

	UniverseDB.clear_transient_bots()
	_build_interior(_interior_id)
	_spawn_interior_lighting(_interior_id)
	_sync_interior_time_atmosphere()
	_configure_interior_audio_and_steam(_interior_id)
	_refresh_header()
	if _interior_id == &"nightclub":
		MusicManager.play_track(&"night", 0.6)
	elif _interior_id == &"bistro_cafe":
		MusicManager.play_track(&"bistro", 0.6)
	elif _interior_id == &"sport_shop" or _interior_id == &"clubhouse":
		MusicManager.play_track(&"shop", 0.6)
	else:
		MusicManager.play_town_for_time(GameState.current_time_minutes)

	# Sezon Sonu Ödül Galası (Şehir: Resmi Basın Galası | Kasaba: İlk 3 veya Kupa varsa Kulüp Kutlaması!)
	if GameState.pending_season_gala and (_interior_id == &"press_center" or _interior_id == &"clubhouse"):
		GameState.pending_season_gala = false
		_return_to_town_after_gala = true
		MusicManager.play_jingle(&"victory")
		var gala_pkt: Dictionary = _build_season_gala_packet(GameState.evaluate_season_awards())
		if not gala_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", gala_pkt)
			return

	# İçeri girer girmez bu mekanda tetiklenecek bir yan hikaye (örn. cafe_interior / nightclub_interior) varsa Stardew tarzı sinematik başlat!
	var trigger_key: String = _get_quest_trigger_key(_interior_id)
	if not trigger_key.is_empty():
		var pkt: Dictionary = QuestDirector.check_location_trigger(trigger_key, false)
		if not pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", pkt)
			return

	# Evdeyken ilk açılışta Baba'nın doğal kira sözleşmesi & yaşam sohbeti (sıkıcı tutorial yerine!)
	if _is_home_id(_interior_id):
		if GameState.total_days <= 2 and not GameState.has_flag("father_lease_intro_done"):
			GameState.add_flag("father_lease_intro_done")
			player.controls_locked = true
			call_deferred("_run_father_lease_opening")
			return
		elif GameState.has_overdue_rent() and not GameState.landlord_knocked_today:
			GameState.landlord_knocked_today = true
			player.controls_locked = true
			call_deferred("_run_landlord_door_knock")
			return

	# "Hastayım" bahanesiyle kamusal bir mekana girdiyse yakalanma riski!
	if not _is_home_id(_interior_id) and GameState.fake_sick_excuse_today and not GameState.excuse_caught_today and not GameState.trained_today:
		var high_risk: float = 0.22 if (_interior_id in [&"clubhouse", &"press_center", &"nightclub"]) else 0.08
		var v_label: String = _get_interior_display_name(_interior_id)
		var caught_d: Dictionary = GameState.check_and_trigger_fake_sick_catch(high_risk, v_label)
		if bool(caught_d.get("caught", false)):
			SoundFX.play_error()
			_refresh_header()
			_show_toast(str(caught_d.get("message", "YAKALANDIN!")), Color(1.0, 0.34, 0.28, 1.0))

func _exit_tree() -> void:
	if CutsceneDirector.cutscene_finished.is_connected(_on_dialogue_finished):
		CutsceneDirector.cutscene_finished.disconnect(_on_dialogue_finished)
	if GameState.time_changed.is_connected(_on_time_changed):
		GameState.time_changed.disconnect(_on_time_changed)
	if GameState.passed_out_at_night.is_connected(_on_passed_out_at_night):
		GameState.passed_out_at_night.disconnect(_on_passed_out_at_night)
	if GameState.pc_inbox_updated.is_connected(_refresh_header):
		GameState.pc_inbox_updated.disconnect(_refresh_header)

func _start_cutscene(pkt: Dictionary) -> void:
	if not is_inside_tree():
		return
	CutsceneDirector.play_quest_cutscene(pkt, get_cutscene_context())

func get_cutscene_context() -> Dictionary:
	var anchors: Dictionary = {
		"door": _exit_pos + Vector2(0.0, -6.0),
		"center": _home_center_anchor,
		"pc_chair": _home_pc_anchor,
		"table_left": Vector2(-33.0, 15.0),
		"table_right": Vector2(-11.0, 15.0),
		"table_lover": Vector2(-8.0, 26.0),
		"side_table": Vector2(65.0, 15.0),
		"side_walk": Vector2(36.0, 30.0),
		"back_corridor": Vector2(-88.0, -14.0),
		"back_corridor_player": Vector2(-68.0, -14.0),
		"club_corner": Vector2(77.0, 7.0),
		"club_girls": Vector2(-68.0, 15.0),
		"club_player_girls": Vector2(-34.0, 14.0),
		"club_player_watch": Vector2(-10.0, 28.0),
		"club_restroom": Vector2(92.0, -34.0),
		"club_bar": Vector2(-4.0, -8.0),
		"club_ex_spawn": Vector2(-46.0, -24.0),
		"club_ex_wait": Vector2(-24.0, -8.0),
		"club_center": Vector2(18.0, -8.0),
		"bench_left": Vector2(-16.0, 28.0),
		"bench_right": Vector2(8.0, 28.0),
		"kahve_baba": Vector2(142.0, -8.0),
		"kahve_player": Vector2(166.0, 4.0),
		"kahve_entry": Vector2(126.0, 14.0),
		"kahve_photo": Vector2(194.0, -22.0),
		"kahve_host_spot": Vector2(148.0, 4.0),
		"kahve_cam": Vector2(154.0, -4.0),
		"home_door_in": _exit_pos + Vector2(0.0, -16.0),
		"home_baba": _home_center_anchor + Vector2(-14.0, 4.0),
		"home_player": _home_center_anchor + Vector2(14.0, 4.0),
		"ofis_baskan": Vector2(180.0, -20.0),
		"ofis_agent": Vector2(268.0, -14.0),
		"ofis_player": Vector2(224.0, 12.0),
		"ofis_door": Vector2(116.0, 22.0),
		"ofis_cam": Vector2(220.0, -6.0),
		"lobi_player": Vector2(24.0, 22.0),
		"lobi_baba": Vector2(-18.0, 22.0),
		"lobi_door": Vector2(0.0, 56.0),
		"lobi_cam": Vector2(4.0, 16.0),
		"card_player": Vector2(22.0, -10.0),
		"card_uncle": Vector2(74.0, -10.0),
		"card_cam": Vector2(48.0, -10.0),
		"flat_door": Vector2(-4.0, 44.0),
		"flat_player": Vector2(-28.0, 20.0),
		"flat_center": Vector2(4.0, 6.0),
		"flat_bedroom_door": Vector2(96.0, 12.0),
		"flat_eng1": Vector2(24.0, -6.0),
		"flat_eng1_clean_a": Vector2(-58.0, 14.0),
		"flat_eng1_clean_b": Vector2(58.0, -10.0),
		"flat_eng2": Vector2(48.0, 16.0),
		"flat_eng3": Vector2(24.0, 26.0),
		"flat_eng4": Vector2(-2.0, 26.0),
		"flat_girl": Vector2(-48.0, -12.0),
		"flat_mafia1": Vector2(-18.0, 36.0),
		"flat_mafia2": Vector2(12.0, 36.0),
		"flat_cam": Vector2(0.0, 8.0),
		"club_uk_door": Vector2(0.0, 44.0),
		"club_uk_pal": Vector2(-16.0, -12.0),
		"club_uk_player": Vector2(-4.0, 14.0),
		"club_uk_eng1": Vector2(-34.0, 22.0),
		"club_uk_eng2": Vector2(28.0, 22.0),
		"club_uk_eng3": Vector2(-56.0, 28.0),
		"club_uk_eng4": Vector2(50.0, 28.0),
		"club_uk_aunty1": Vector2(-62.0, 4.0),
		"club_uk_aunty2": Vector2(44.0, 2.0),
		"club_uk_shaman": Vector2(76.0, -24.0),
		"club_uk_toilet_p": Vector2(92.0, -34.0),
		"club_uk_toilet_s": Vector2(76.0, -34.0),
		"club_uk_corner_eng2": Vector2(58.0, -14.0),
		"club_uk_corner_p": Vector2(36.0, -14.0),
		"club_uk_cam": Vector2(0.0, 6.0),
		"home_uk_player": _home_center_anchor + Vector2(-16.0, 4.0),
		"home_uk_eng1": _home_center_anchor + Vector2(12.0, 8.0),
		"home_uk_eng2": _home_center_anchor + Vector2(30.0, 12.0),
		"home_uk_door": _exit_pos + Vector2(0.0, -14.0),
		"bistro_door": _exit_pos + Vector2(0.0, -14.0),
		"bistro_player": Vector2(4.0, 8.0),
		"bistro_nephew": Vector2(26.0, -16.0),
		"bistro_host": Vector2(-46.0, -16.0),
		"bistro_cam": Vector2(0.0, -6.0),
		"cafe_counter_barista": Vector2(-46.0, -16.0),
		"cafe_quiet_barista": Vector2(40.0, 14.0),
		"cafe_quiet_player": Vector2(68.0, 14.0),
		"cafe_snapper": Vector2(6.0, 38.0),
		"cafe_quiet_cam": Vector2(46.0, 8.0),
		"hosp_door": Vector2(0.0, 44.0),
		"hosp_bed": Vector2(166.0, -14.0),
		"hosp_player": Vector2(166.0, 6.0),
		"hosp_doctor": Vector2(138.0, -6.0),
		"hosp_cam": Vector2(154.0, -4.0),
		"halisaha_door": Vector2(0.0, 56.0),
		"halisaha_center": Vector2(0.0, 2.0),
		"halisaha_player": Vector2(-36.0, 6.0),
		"halisaha_cam": Vector2(0.0, 2.0),
		"uk_p_warm": Vector2(-34.0, 6.0),
		"uk_eng1": Vector2(8.0, 2.0),
		"uk_eng2": Vector2(28.0, 16.0),
		"uk_eng3": Vector2(12.0, 26.0),
		"uk_eng4": Vector2(44.0, 4.0),
		"uk_aunty1": Vector2(-58.0, -24.0),
		"uk_aunty2": Vector2(-36.0, -26.0),
		"uk_shaman_side": Vector2(-12.0, -26.0),
		"uk_pitch_cam": Vector2(0.0, 2.0)
	}
	if _active_room_scene != null and is_instance_valid(_active_room_scene):
		var scene_markers: Dictionary = InteriorSceneLoader.collect_scene_markers(_active_room_scene)
		for mk in scene_markers.keys():
			anchors[mk] = scene_markers[mk]
	return {
		"player": player,
		"camera": player_camera,
		"actors_root": npcs_root,
		"dialogue_box": dialogue_box,
		"npcs": _spawned_npcs,
		"anchors": anchors
	}

func _get_quest_trigger_key(bid: StringName) -> String:
	if _is_home_id(bid):
		return "home_interior"
	if bid == &"friend_home_1" and QuestDirector.has_available_trigger_at("student_flat"):
		return "student_flat"
	match bid:
		&"gol_cafe": return "cafe_interior"
		&"nightclub": return "nightclub_interior"
		_: return String(bid)

func _add_wall_box(walls_root: Node2D, center: Vector2, sz: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = sz
	col.shape = sh
	body.add_child(col)
	walls_root.add_child(body)

func _add_station_only(pos: Vector2, action_id: StringName, prompt_txt: String, rad: float = 24.0) -> void:
	_stations.append({
		"pos": pos,
		"radius": rad,
		"action": action_id,
		"prompt": prompt_txt
	})

static func _get_baked_colliders_db() -> Dictionary:
	if not _colliders_cache.is_empty():
		return _colliders_cache
	if FileAccess.file_exists(COLLIDERS_JSON_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COLLIDERS_JSON_PATH))
		if parsed is Dictionary:
			_colliders_cache = parsed as Dictionary
	return _colliders_cache

func _spawn_baked_furniture_colliders(walls_root: Node2D, room_key: String, wx0: float, wy0: float) -> void:
	var db: Dictionary = _get_baked_colliders_db()
	var boxes: Array = db.get(room_key, []) as Array
	for b_v in boxes:
		if not (b_v is Dictionary):
			continue
		var b: Dictionary = b_v as Dictionary
		var cx: float = wx0 + float(b.get("cx", 0.0))
		var cy: float = wy0 + float(b.get("cy", 0.0))
		var bw: float = float(b.get("w", 12.0))
		var bh: float = float(b.get("h", 10.0))
		_add_wall_box(walls_root, Vector2(cx, cy), Vector2(bw, bh))

func _add_knock_door(
	div_wx: float,
	door_wy0: float,
	door_wy1: float,
	prompt_txt: String,
	reply_txt: String,
	door_style: StringName = &"office"
) -> void:
	var door_h: float = maxf(door_wy1 - door_wy0, 24.0)
	var center_y: float = (door_wy0 + door_wy1) * 0.5
	var blocker := StaticBody2D.new()
	blocker.position = Vector2(div_wx, center_y)
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14.0, door_h)
	col.shape = sh
	blocker.add_child(col)

	# Kapı görseli (ofis ahşap kapı, stüdyo ON AIR kapısı veya VIP kadife şerit!)
	var vis := Node2D.new()
	vis.z_as_relative = false
	vis.z_index = 2
	var frame := ColorRect.new()
	frame.position = Vector2(-5.0, -door_h * 0.5)
	frame.size = Vector2(10.0, door_h)
	var panel := ColorRect.new()
	panel.position = Vector2(-3.0, -door_h * 0.5 + 2.0)
	panel.size = Vector2(6.0, door_h - 4.0)
	var accent := ColorRect.new()

	match door_style:
		&"studio":
			frame.color = Color(0.14, 0.17, 0.24, 1.0)
			panel.color = Color(0.24, 0.30, 0.42, 1.0)
			accent.position = Vector2(-3.0, -door_h * 0.5 + 4.0)
			accent.size = Vector2(6.0, 4.0)
			accent.color = Color(1.0, 0.22, 0.22, 1.0) # Kirmizi ON AIR isigi!
		&"vip":
			frame.color = Color(0.24, 0.12, 0.32, 0.92)
			panel.color = Color(0.86, 0.18, 0.52, 0.95)
			accent.position = Vector2(-4.0, -2.0)
			accent.size = Vector2(8.0, 4.0)
			accent.color = Color(0.98, 0.84, 0.32, 1.0) # Altin VIP toka!
		_:
			frame.color = Color(0.24, 0.16, 0.10, 1.0)
			panel.color = Color(0.54, 0.36, 0.22, 1.0)
			accent.position = Vector2(-2.0, -2.0)
			accent.size = Vector2(2.0, 4.0)
			accent.color = Color(0.96, 0.82, 0.36, 1.0) # Pirinc kapi kolu!

	vis.add_child(frame)
	vis.add_child(panel)
	vis.add_child(accent)
	blocker.add_child(vis)

	var walls_root: Node2D = get_node_or_null("Walls") as Node2D
	if walls_root != null:
		walls_root.add_child(blocker)
	else:
		add_child(blocker)

	var idx: int = _knock_doors.size()
	var act_id := StringName("knock_door_%d" % idx)
	_knock_doors.append({
		"action": act_id,
		"blocker": blocker,
		"col": col,
		"vis": vis,
		"reply": reply_txt,
		"opened": false
	})
	_add_station_only(Vector2(div_wx - 12.0, center_y), act_id, prompt_txt, 26.0)

func _trigger_knock_door(act_id: StringName) -> void:
	for d in _knock_doors:
		if d["action"] as StringName != act_id or bool(d["opened"]):
			continue
		d["opened"] = true
		player.controls_locked = true
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()
		prompt_label.visible = false
		SoundFX.play_knock()
		_show_toast("*Tak, tak, tak...*", Color(0.95, 0.90, 0.72, 1.0))
		await get_tree().create_timer(0.62).timeout
		if not is_inside_tree():
			return
		SoundFX.play_door()
		_show_toast(str(d["reply"]), Color(0.55, 0.96, 0.78, 1.0))
		var col: CollisionShape2D = d["col"] as CollisionShape2D
		if is_instance_valid(col):
			col.disabled = true
		var vis: Node2D = d["vis"] as Node2D
		if is_instance_valid(vis):
			var tw: Tween = create_tween()
			tw.set_parallel(true)
			tw.tween_property(vis, "position:y", -18.0, 0.28)
			tw.tween_property(vis, "modulate:a", 0.0, 0.28)
		# Kapı istasyonunu listeden kaldır ki bir daha sormasın
		for i in range(_stations.size() - 1, -1, -1):
			if StringName(str(_stations[i]["action"])) == act_id:
				_stations.remove_at(i)
		await get_tree().create_timer(0.22).timeout
		if not is_inside_tree():
			return
		player.controls_locked = false
		return

func _apply_room_layout(
	w: float,
	h: float,
	wx0: float,
	wy0: float,
	door_cx: float,
	dividers: Array,
	zones: Array,
	spawn_baked_colliders: bool = true
) -> void:
	_room_bounds = Rect2(wx0, wy0, w, h)
	_room_zones.clear()
	for zv in zones:
		if zv is Dictionary:
			_room_zones.append(zv as Dictionary)
	_exit_pos = Vector2(wx0 + door_cx, wy0 + h - 10.0)
	player.position = _exit_pos + Vector2(0.0, -18.0)

	if has_node("OuterVoid"):
		var ov: ColorRect = $OuterVoid as ColorRect
		ov.offset_left = -720.0
		ov.offset_top = -420.0
		ov.offset_right = 720.0
		ov.offset_bottom = 420.0

	floor_rect.offset_left = wx0
	floor_rect.offset_top = wy0 + 16.0
	floor_rect.offset_right = wx0 + w
	floor_rect.offset_bottom = wy0 + h
	wall_rect.offset_left = wx0
	wall_rect.offset_top = wy0
	wall_rect.offset_right = wx0 + w
	wall_rect.offset_bottom = wy0 + 32.0
	custom_bg_sprite.position = Vector2(wx0 + w * 0.5, wy0 + h * 0.5)

	var walls_root: Node2D = get_node_or_null("Walls") as Node2D
	if walls_root != null:
		for ch in walls_root.get_children():
			walls_root.remove_child(ch)
			ch.queue_free()
		_add_wall_box(walls_root, Vector2(wx0 + w * 0.5, wy0 + 24.0), Vector2(w + 24.0, 14.0))
		_add_wall_box(walls_root, Vector2(wx0 + w * 0.5, wy0 + h + 3.0), Vector2(w + 24.0, 14.0))
		_add_wall_box(walls_root, Vector2(wx0 - 4.0, wy0 + h * 0.5), Vector2(14.0, h + 24.0))
		_add_wall_box(walls_root, Vector2(wx0 + w + 4.0, wy0 + h * 0.5), Vector2(14.0, h + 24.0))
		for dv_v in dividers:
			if not (dv_v is Dictionary):
				continue
			var dv: Dictionary = dv_v as Dictionary
			var div_wx: float = wx0 + float(dv["px"])
			var dy0: float = float(dv["door_y0"])
			var dy1: float = float(dv["door_y1"])
			var h_top: float = maxf(dy0 - 28.0, 4.0)
			_add_wall_box(walls_root, Vector2(div_wx, wy0 + 28.0 + h_top * 0.5), Vector2(11.0, h_top))
			var h_bot: float = maxf(h - dy1, 4.0)
			_add_wall_box(walls_root, Vector2(div_wx, wy0 + dy1 + h_bot * 0.5), Vector2(11.0, h_bot))
		# Arka plandaki tüm koltuk, masa, dolap, küvet, lavabo, bitki ve tezgâhlara piksel-tam çarpışma!
		if spawn_baked_colliders:
			_spawn_baked_furniture_colliders(walls_root, _get_bg_base_name(_interior_id), wx0, wy0)

	if player_camera != null:
		var pad_x: float = maxf(24.0, (320.0 - w) * 0.5)
		var pad_y: float = maxf(24.0, (180.0 - h) * 0.5)
		player_camera.limit_left = int(floor(wx0 - pad_x))
		player_camera.limit_right = int(ceil(wx0 + w + pad_x))
		player_camera.limit_top = int(floor(wy0 - pad_y))
		player_camera.limit_bottom = int(ceil(wy0 + h + pad_y))
		player_camera.reset_smoothing()

func _is_home_id(bid: StringName) -> bool:
	return bid == &"home" or bid == &"home_apt" or bid == &"home_garden" or bid == &"home_villa"

func _get_home_tier_for_id(bid: StringName) -> int:
	if bid == &"home_villa":
		return 3
	if bid == &"home_garden":
		return 2
	if bid == &"home_apt":
		return 1
	return 0

func _build_interior(bid: StringName) -> void:
	_stations.clear()
	_spawned_npcs.clear()
	_anim_fixtures.clear()
	_room_zones.clear()
	_knock_doors.clear()
	if _active_room_scene != null and is_instance_valid(_active_room_scene):
		_active_room_scene.queue_free()
		_active_room_scene = null
	if InteriorSceneLoader.has_room_scene(bid):
		_bg_is_night = _is_night_time()
		_active_room_scene = InteriorSceneLoader.load_room_scene(self, bid, _bg_is_night)
		if _active_room_scene != null:
			return
	_load_interior_bg(bid, _is_night_time())
	InteriorRoomLayouts.build_interior(self, bid)

func _is_night_time() -> bool:
	return _interior_id == &"nightclub" or GameState.current_time_minutes >= 18 * 60 + 30 or GameState.current_time_minutes < 6 * 60

func _get_bg_base_name(bid: StringName) -> String:
	match bid:
		&"home": return "home"
		&"home_apt": return "home_t1"
		&"home_garden": return "home_garden"
		&"home_villa": return "home_t2"
		&"friend_home_1", &"friend_home_2", &"friend_home_3", &"friend_home_4": return "friend_home"
		_: return String(bid)

func _load_interior_bg(bid: StringName, is_night: bool) -> void:
	_bg_is_night = is_night
	if _active_room_scene != null and is_instance_valid(_active_room_scene):
		InteriorSceneLoader.sync_room_background(_active_room_scene, is_night)
		return
	var base_name: String = _get_bg_base_name(bid)
	var night_path: String = "res://assets/sprites/interiors/%s_bg_night.png" % base_name
	var day_path: String = "res://assets/sprites/interiors/%s_bg.png" % base_name
	var chosen: String = night_path if (is_night and ResourceLoader.exists(night_path)) else day_path
	if ResourceLoader.exists(chosen):
		custom_bg_sprite.texture = load(chosen) as Texture2D
		custom_bg_sprite.visible = true
		floor_rect.visible = false
		wall_rect.visible = false
	else:
		custom_bg_sprite.visible = false
		floor_rect.visible = true
		wall_rect.visible = true

func _add_anim_fixture(prefix: String, frame_count: int, pos: Vector2, fps: float, z_ord: int = 0, spr_offset: Vector2 = Vector2.ZERO, add_col: bool = true) -> void:
	var frames: Array[Texture2D] = []
	for i in range(1, frame_count + 1):
		var p: String = "res://assets/sprites/interiors/anim/%s_f%d.png" % [prefix, i]
		if ResourceLoader.exists(p):
			var t: Texture2D = load(p) as Texture2D
			if t != null:
				frames.append(t)
	if frames.is_empty():
		return
	var spr := Sprite2D.new()
	spr.texture = frames[0]
	spr.offset = spr_offset
	if z_ord != 0:
		spr.position = pos
		spr.z_as_relative = false
		spr.z_index = z_ord
		add_child(spr)
	elif add_col:
		var body := StaticBody2D.new()
		body.position = pos
		body.add_child(spr)
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(12.0, 10.0)
		col.shape = sh
		col.position = Vector2(0.0, 2.0)
		body.add_child(col)
		props_root.add_child(body)
	else:
		spr.position = pos
		props_root.add_child(spr)
	if prefix == "shower":
		spr.visible = false
	_anim_fixtures.append({ "sprite": spr, "frames": frames, "fps": fps, "prefix": prefix })

static func _build_prop_shadow_tex() -> ImageTexture:
	var w: int = 24
	var h: int = 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx: float = (w - 1) * 0.5
	var cy: float = (h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var dx: float = (float(x) - cx) / (cx * 0.92)
			var dy: float = (float(y) - cy) / (cy * 0.85)
			var d: float = sqrt(dx * dx + dy * dy)
			if d < 1.0:
				var a: float = clampf((1.0 - d * d) * 0.34, 0.0, 0.34)
				img.set_pixel(x, y, Color(0.06, 0.08, 0.14, a))
	return ImageTexture.create_from_image(img)

func _attach_prop_shadow(parent_node: Node2D, col_size: Vector2) -> void:
	if _prop_shadow_tex == null:
		return
	var sh := Sprite2D.new()
	sh.texture = _prop_shadow_tex
	sh.position = Vector2(0.0, col_size.y * 0.45)
	sh.scale = Vector2(maxf(col_size.x / 20.0, 1.0), maxf(col_size.y / 14.0, 0.7))
	sh.z_as_relative = false
	sh.z_index = -3
	parent_node.add_child(sh)

func _add_prop(tex_path: String, pos: Vector2, action_id: StringName, prompt_txt: String, col_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	_attach_prop_shadow(body, col_size)
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	body.add_child(spr)

	var col := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = col_size
	col.shape = rect_shape
	body.add_child(col)
	props_root.add_child(body)

	_stations.append({
		"pos": pos,
		"radius": maxf(col_size.x, col_size.y) * 0.5 + 16.0,
		"action": action_id,
		"prompt": prompt_txt
	})

func _add_story_prop(tex_path: String, pos: Vector2, z_ord: int = 1, parent_to_props: bool = true, prop_scale: Vector2 = Vector2.ONE) -> Sprite2D:
	if not ResourceLoader.exists(tex_path):
		return null
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.scale = InteriorPropCatalog.resolve_story_scale(tex_path, prop_scale)
	if z_ord != 0:
		spr.z_as_relative = false
		spr.z_index = z_ord
	if parent_to_props:
		props_root.add_child(spr)
	else:
		add_child(spr)
	return spr

func _add_s3_prop(
	rel_path: String,
	pos: Vector2,
	action_id: StringName = &"",
	prompt_txt: String = "",
	col_size: Vector2 = Vector2.ZERO,
	z_ord: int = 0,
	prop_scale: Vector2 = Vector2.ONE
) -> Node2D:
	var full_p: String = "res://assets/sprites/sprint3/%s" % rel_path
	if not ResourceLoader.exists(full_p):
		return null
	var tex: Texture2D = load(full_p) as Texture2D
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = InteriorPropCatalog.resolve_s3_scale(rel_path, prop_scale)
	var out_node: Node2D = spr
	if col_size.x > 0.0 and col_size.y > 0.0:
		var body := StaticBody2D.new()
		body.position = pos
		_attach_prop_shadow(body, col_size)
		body.add_child(spr)
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = col_size
		col.shape = sh
		col.position = Vector2(0.0, 2.0)
		body.add_child(col)
		props_root.add_child(body)
		out_node = body
	else:
		spr.position = pos
		if z_ord != 0:
			spr.z_as_relative = false
			spr.z_index = z_ord
		props_root.add_child(spr)
	if action_id != &"":
		var rad: float = maxf(maxf(col_size.x, col_size.y) * 0.5 + 16.0, 24.0)
		_stations.append({
			"pos": pos,
			"radius": rad,
			"action": action_id,
			"prompt": prompt_txt
		})
	return out_node

func _add_s3_floor_decal(rel_path: String, pos: Vector2, alpha: float = 0.92, prop_scale: Vector2 = Vector2.ONE) -> Sprite2D:
	var full_p: String = "res://assets/sprites/sprint3/%s" % rel_path
	if not ResourceLoader.exists(full_p):
		return null
	var tex: Texture2D = load(full_p) as Texture2D
	if tex == null:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.scale = InteriorPropCatalog.resolve_s3_scale(rel_path, prop_scale)
	spr.modulate.a = alpha
	spr.z_as_relative = false
	spr.z_index = -4
	add_child(spr)
	return spr

func _add_s3_anim(
	rel_prefix: String,
	frame_count: int,
	pos: Vector2,
	fps: float,
	z_ord: int = 0,
	add_col: bool = false,
	tag: String = ""
) -> Sprite2D:
	var frames: Array[Texture2D] = []
	for i in range(1, frame_count + 1):
		var p: String = "res://assets/sprites/sprint3/%s_f%d.png" % [rel_prefix, i]
		if ResourceLoader.exists(p):
			var t: Texture2D = load(p) as Texture2D
			if t != null:
				frames.append(t)
	if frames.is_empty():
		return null
	var spr := Sprite2D.new()
	spr.texture = frames[0]
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = InteriorPropCatalog.resolve_s3_scale(rel_prefix, Vector2.ONE)
	if z_ord != 0:
		spr.position = pos
		spr.z_as_relative = false
		spr.z_index = z_ord
		add_child(spr)
	elif add_col:
		var body := StaticBody2D.new()
		body.position = pos
		_attach_prop_shadow(body, Vector2(18.0, 12.0))
		body.add_child(spr)
		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(18.0, 12.0)
		col.shape = sh
		col.position = Vector2(0.0, 2.0)
		body.add_child(col)
		props_root.add_child(body)
	else:
		spr.position = pos
		props_root.add_child(spr)
	_anim_fixtures.append({ "sprite": spr, "frames": frames, "fps": fps, "prefix": tag })
	return spr

func _add_table_group(center: Vector2, seats: int, is_pub: bool = false, drink_rel: String = "") -> void:
	var tbl_rel: String = "cafe/table_long.png" if (seats >= 4 and is_pub) else ("cafe/table_round.png" if is_pub else "cafe/cafe_table.png")
	var ch_pfx: String = "cafe/wood_chair" if is_pub else "home/chair"
	# Ust sandalye (3 veya 4 kisilik masada)
	if seats >= 3:
		_add_s3_prop("%s_down.png" % ch_pfx, center + Vector2(0.0, -15.0), &"", "", Vector2(8.0, 6.0))
	# Sol ve sag sandalyeler (2, 3 veya 4 kisilik masada)
	_add_s3_prop("%s_right.png" % ch_pfx, center + Vector2(-17.0, 0.0), &"", "", Vector2(7.0, 8.0))
	_add_s3_prop("%s_left.png" % ch_pfx, center + Vector2(17.0, 0.0), &"", "", Vector2(7.0, 8.0))
	# Masa kendisi (sandalyeler ve iki fincanla orantili olcek InteriorPropCatalog uzerinden uygulanir)
	_add_s3_prop(tbl_rel, center, &"", "", Vector2(20.0, 13.0))
	# Alt sandalye (4 kisilik masada)
	if seats >= 4:
		_add_s3_prop("%s_up.png" % ch_pfx, center + Vector2(0.0, 15.0), &"", "", Vector2(8.0, 6.0))
	# Masa ustu icecek/fincan ikonu (iki fincan masa yuzeyine tasmasiz sigacak olcek ve ofset)
	if not drink_rel.is_empty():
		var cup_sc := Vector2(0.24, 0.24)
		if seats >= 3:
			_add_s3_prop(drink_rel, center + Vector2(-4.0, -3.5), &"", "", Vector2.ZERO, 3, cup_sc)
			_add_s3_prop(drink_rel, center + Vector2(4.0, -3.0), &"", "", Vector2.ZERO, 3, cup_sc)
		else:
			_add_s3_prop(drink_rel, center + Vector2(0.0, -3.5), &"", "", Vector2.ZERO, 3, cup_sc)

func _build_restroom_corner(pos: Vector2, label_txt: String, is_dark_club: bool = false) -> void:
	# Kapali fayansli gercek WC kabini: zemin, paravan duvar, kapi acikligi, lavabo, klozet ve [E] istasyonu!
	var wc_rect := Rect2(pos.x - 19.0, pos.y - 22.0, 38.0, 44.0)
	InteriorPropCatalog.build_restroom_enclosure(self, wc_rect, is_dark_club)
	_add_s3_prop("home/vanity.png", pos + Vector2(-9.0, -5.0), &"", "", Vector2(10.0, 10.0))
	_add_s3_prop("home/toilet.png", pos + Vector2(9.0, -5.0), &"", "", Vector2(10.0, 10.0))
	_add_station_only(pos + Vector2(0.0, 14.0), &"use_restroom", "[E] %s — Elini Yuzunu Yika & Tazelen" % label_txt, 24.0)

func _spawn_home_story_props(pc_pos: Vector2, bed_pos: Vector2, sink_ledge_pos: Vector2) -> void:
	# 1. Zorunlu Gece Banyo Rutini: Dis fircasi bardagi & macun tupu lavabo ustunde (ince piksel olcek!)
	_add_story_prop("res://assets/sprites/props/story/toothbrush_mug.png", sink_ledge_pos, 1, true, Vector2(0.36, 0.36))
	# 2. Ufak Kaçamak hatırası: Koli bantlı teneke halısaha kupası masanda kalıcı durur!
	if GameState.has_flag("uk_ending_injured"):
		_add_story_prop("res://assets/sprites/props/story/tin_trophy_taped.png", pc_pos + Vector2(14.0, -9.0), 2, true, Vector2(0.42, 0.42))
	# 3. Gizli prim zarfı (Başkanın Yeğeni Dal A veya Baba Arkı uzlaşması)
	if GameState.has_flag("nephew_chairman_favor") or GameState.has_flag("baba_took_compromise"):
		_add_story_prop("res://assets/sprites/props/story/cash_envelope.png", pc_pos + Vector2(-14.0, -7.0), 2, true, Vector2(0.55, 0.55))
	# 4. Sakatsan yatağının yanında spor sağlık çantası!
	if GameState.is_injured():
		_add_story_prop("res://assets/sprites/props/story/medkit_bag.png", bed_pos + Vector2(20.0, 6.0), 1, true, Vector2(0.68, 0.68))

func _spawn_home_earned_trophies(shelf_pos: Vector2, pc_pos: Vector2, has_shelf: bool) -> void:
	if GameState.earned_trophies.is_empty():
		return
	var unique_ids: Array[String] = []
	for t_v in GameState.earned_trophies:
		var tid: String = str((t_v as Dictionary).get("id", ""))
		if not tid.is_empty() and not (tid in unique_ids):
			unique_ids.append(tid)
	if unique_ids.is_empty():
		return
	if has_shelf:
		var offsets: Array[Vector2] = [
			Vector2(-7.0, -9.0), Vector2(0.0, -10.0), Vector2(7.0, -9.0),
			Vector2(-4.0, -2.0), Vector2(4.0, -2.0)
		]
		for i in range(mini(unique_ids.size(), offsets.size())):
			var path: String = "res://assets/sprites/props/story/%s.png" % unique_ids[i]
			_add_story_prop(path, shelf_pos + offsets[i], 3, true, Vector2(0.42, 0.42))
	else:
		var desk_spots: Array[Vector2] = [pc_pos + Vector2(-16.0, -9.0), pc_pos + Vector2(16.0, -9.0)]
		for i in range(mini(unique_ids.size(), desk_spots.size())):
			var path2: String = "res://assets/sprites/props/story/%s.png" % unique_ids[i]
			_add_story_prop(path2, desk_spots[i], 3, true, Vector2(0.45, 0.45))
		_add_station_only(pc_pos + Vector2(-20.0, 8.0), &"view_trophies", "[E] Kazandigin Kupalari Incele (%d)" % GameState.earned_trophies.size(), 22.0)

func _add_decor_table(tex_path: String, pos: Vector2, col_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	_attach_prop_shadow(body, col_size)
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	body.add_child(spr)
	var col := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = col_size
	col.shape = rect_shape
	body.add_child(col)
	props_root.add_child(body)

func _spawn_npc(npc_id: StringName, pos: Vector2) -> void:
	var prof: NPCProfile = UniverseDB.find_npc_by_id(npc_id)
	if prof == null:
		return
	var actor := TownNPC.new()
	npcs_root.add_child(actor)
	actor.setup(prof, pos)
	_spawned_npcs.append(actor)

func _extract_first_name_token(full_name: String) -> String:
	var cleaned: String = full_name.strip_edges()
	var paren_idx: int = cleaned.find(" (")
	if paren_idx >= 0:
		cleaned = cleaned.substr(0, paren_idx).strip_edges()
	var parts: PackedStringArray = cleaned.split(" ", false)
	return parts[0].to_lower() if not parts.is_empty() else ""

func _spawn_interior_regular(
	seed_offset: int,
	pos: Vector2,
	role_override: StringName = &"regular",
	allow_event: bool = true
) -> void:
	var used_firsts: Dictionary = {}
	for existing in _spawned_npcs:
		if is_instance_valid(existing) and existing.npc_profile != null:
			var tok: String = _extract_first_name_token(existing.npc_profile.full_name)
			if not tok.is_empty():
				used_firsts[tok] = true
	var base_seed: int = absi(String(_interior_id).hash() + GameState.total_days * 53 + seed_offset * 197)
	var reg_seed: int = base_seed
	var prof: NPCProfile = null
	for attempt in range(16):
		var cand_seed: int = base_seed + attempt * 997
		var cand_prof: NPCProfile = UniverseDB.create_procedural_bot_profile(cand_seed, role_override)
		var cand_tok: String = _extract_first_name_token(cand_prof.full_name)
		if not used_firsts.has(cand_tok):
			reg_seed = cand_seed
			prof = cand_prof
			break
		if prof == null:
			reg_seed = cand_seed
			prof = cand_prof
	var actor := TownNPC.new()
	npcs_root.add_child(actor)
	actor.setup(prof, pos)
	if allow_event and UniverseDB.can_spawn_daily_street_event() and (absi(reg_seed) % 100) < 14:
		var ctx: Dictionary = UniverseDB.build_live_world_context("clear")
		var ev: Dictionary = UniverseDB.pick_street_event_for_bot(prof, String(_interior_id), ctx)
		if not ev.is_empty():
			actor.set_street_event(ev)
	_spawned_npcs.append(actor)

func _spawn_interior_lighting(bid: StringName) -> void:
	InteriorAtmosphere.spawn_lighting(self, bid)

func _sync_interior_time_atmosphere() -> void:
	InteriorAtmosphere.sync_time_atmosphere(self)

func _configure_interior_audio_and_steam(bid: StringName) -> void:
	InteriorAtmosphere.configure_audio_and_steam(self, player, bid)

func _get_current_room_label() -> String:
	var px: float = player.global_position.x
	for z in _room_zones:
		if px >= float(z["x0"]) and px <= float(z["x1"]):
			return str(z["name"])
	return ""

func _refresh_header() -> void:
	var title: String = _get_building_title(_interior_id)
	var sub: String = _get_current_room_label()
	_last_zone_label = sub
	var full_title: String = ("%s: %s" % [title, sub]) if not sub.is_empty() else title
	var inj_tag: String = (" [SAKAT:%dG]" % GameState.injured_days_left) if GameState.is_injured() else ""
	var debt_tag: String = (" [BORC:%d]" % GameState.debt) if GameState.debt > 0 else ""
	var tel_tag: String = (" | [P] Tel(%d!)" % GameState.unread_messages_count) if GameState.unread_messages_count > 0 else " | [P] Tel"
	header_label.text = "%s | [%s] %d TL%s | E:%%%d STR:%d%% FRM:%s%s%s" % [
		full_title, GameState.get_time_string(), GameState.cash, debt_tag, roundi(GameState.current_stamina), roundi(GameState.stress), GameState.get_form_arrow(), inj_tag, tel_tag
	]
	_refresh_interior_hint_bar()

func _get_interior_display_name(bid: StringName) -> String:
	return _get_building_title(bid)

func _get_building_title(bid: StringName) -> String:
	match bid:
		&"home": return "SENIN EVIN"
		&"home_apt": return "MODERN 2+1 DAIRE"
		&"home_garden": return "BAHCELI MUSTAKIL EV"
		&"home_villa": return "LUKS VILLA"
		&"real_estate": return "EMLAK OFISI"
		&"bistro_cafe": return "BULVAR BISTRO & KAFE"
		&"friend_home_1": return "OGRENCI EVI (DAGINIK)"
		&"friend_home_2": return "KAPTANIN ELIT EVI"
		&"friend_home_3": return "SANTRFORUN MODERN EVI"
		&"friend_home_4": return "ORTA SAHA ARKADASININ EVI"
		&"clubhouse": return "KULUP EVI"
		&"press_center": return "BASIN MERKEZI"
		&"gol_cafe": return "GOL KAFE"
		&"nightclub": return "NEON CLUB"
		&"sport_shop": return "SPOR MAGAZASI"
		&"corner_cafe": return "THE PITCH & PINT PUB" if GameState.current_country_code != "TR" else "KOSE KAHVE"
		&"hospital": return "SEHIR HASTANESI"
		&"halisaha_arena": return "GECE HALISAHA ARENA"
		_: return "IC MEKAN"

func _process(delta: float) -> void:
	_anim_t += delta
	if _shower_running_timer > 0.0:
		_shower_running_timer = maxf(_shower_running_timer - delta, 0.0)
	for fx in _anim_fixtures:
		var fspr: Sprite2D = fx["sprite"] as Sprite2D
		var fframes: Array = fx["frames"] as Array
		if is_instance_valid(fspr) and not fframes.is_empty():
			if str(fx.get("prefix", "")) == "shower":
				fspr.visible = (_shower_running_timer > 0.0)
				if not fspr.visible:
					continue
			var idx: int = int(floor(_anim_t * float(fx["fps"]))) % fframes.size()
			fspr.texture = fframes[idx] as Texture2D
	if _dust_sprite != null and is_instance_valid(_dust_sprite) and _dust_sprite.visible and not _dust_frames.is_empty():
		_dust_sprite.texture = _dust_frames[int(floor(_anim_t * 5.0)) % _dust_frames.size()]
	if (_interior_id == &"corner_cafe" or _interior_id == &"home_villa") and not _evening_glows.is_empty() and is_instance_valid(_evening_glows[0]):
		_evening_glows[0].modulate.a = (0.30 if _bg_is_night else 0.18) + sin(_anim_t * 9.5) * 0.04
	if not _club_lights.is_empty():
		_club_light_t += delta
		for i in range(_club_lights.size()):
			var spr: Sprite2D = _club_lights[i]
			if not is_instance_valid(spr):
				continue
			if i >= 4:
				var base_rot: float = 0.72 if i == 4 else (PI - 0.72)
				spr.rotation = base_rot + sin(_club_light_t * 1.9 + float(i) * 1.4) * 0.22
			spr.modulate.a = (0.24 if i < 4 else 0.15) + sin(_club_light_t * 3.2 + float(i) * 1.8) * 0.05
	var cur_sub: String = _get_current_room_label()
	if cur_sub != _last_zone_label:
		_refresh_header()
	GameState.tick_clock(delta, player.controls_locked or CutsceneDirector.is_playing())
	if player.controls_locked or CutsceneDirector.is_playing():
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()
		return

	_active_type = &""
	_active_station = {}
	_active_npc = null

	if player.global_position.distance_to(_exit_pos) <= 24.0:
		_active_type = &"exit"
		prompt_label.visible = true
		prompt_label.text = "[E] Kapidan Kasabaya Cik"
		if _interact_bubble != null:
			_interact_bubble.show_at(_exit_pos + Vector2(0.0, -14.0))
		return

	var best_d: float = 9999.0
	for n in _spawned_npcs:
		var d: float = player.global_position.distance_to(n.global_position)
		if d <= 26.0 and d < best_d:
			best_d = d
			_active_type = &"npc"
			_active_npc = n

	for st in _stations:
		var d: float = player.global_position.distance_to(st["pos"] as Vector2)
		if d <= float(st["radius"]) and d < best_d:
			best_d = d
			_active_type = &"station"
			_active_station = st
			_active_npc = null

	if _ambient_bark_global_cd > 0.0:
		_ambient_bark_global_cd = maxf(_ambient_bark_global_cd - delta, 0.0)
	else:
		_update_interior_regular_barks()

	if _active_type == &"npc" and _active_npc != null:
		prompt_label.visible = true
		if not _active_npc.street_event.is_empty():
			prompt_label.text = "[E] Olay: %s [?]" % _active_npc.npc_profile.full_name
		elif _interior_id == &"nightclub" and _active_npc.npc_profile.is_procedural_bot():
			prompt_label.text = "[E] Sohbet: %s  |  [F] Icki Ismarla (120 TL)" % _active_npc.npc_profile.full_name
		elif _active_npc.npc_profile.is_procedural_bot():
			prompt_label.text = "[E] Konus: %s (%s)" % [_active_npc.npc_profile.full_name, UniverseDB.get_tag_label("role", _active_npc.npc_profile.role)]
		else:
			prompt_label.text = "[E] Konus: %s" % _active_npc.npc_profile.full_name
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_npc.global_position + Vector2(0.0, -24.0))
	elif _active_type == &"station" and not _active_station.is_empty():
		prompt_label.visible = true
		var st_act: StringName = StringName(str(_active_station["action"]))
		if st_act == &"home_mirror":
			if GameState.total_days == 1 and GameState.current_time_minutes < 20 * 60 and not GameState.has_flag("intro_mirror_checked"):
				prompt_label.text = "[E] Aynaya Bak (Ilk Sabah)"
			else:
				prompt_label.text = "[E] Aynaya Bak ([IC SES])" if GameState.brushed_teeth_today else "[E] Dislerini Fircala & Uykuya Hazirlan (Ayna)"
		elif st_act == &"home_bed":
			prompt_label.text = str(_active_station["prompt"]) if GameState.brushed_teeth_today else "[E] Yatak (Once Banyo Aynasinda Dislerini Fircala!)"
		elif st_act == &"buy_pastry" and GameState.has_flag("nephew_free_croissant"):
			prompt_label.text = "[E] Yegenin Ikrami: Kruvasan & Espresso (UCRETSIZ -> +24 Stamina)"
		else:
			prompt_label.text = str(_active_station["prompt"])
		if _interact_bubble != null:
			_interact_bubble.show_at((_active_station["pos"] as Vector2) + Vector2(0.0, -18.0))
	else:
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()

func _unhandled_input(event: InputEvent) -> void:
	if _club_bar_modal != null and _club_bar_modal.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_club_bar_modal()
			get_viewport().set_input_as_handled()
		return
	if _landlord_modal != null and _landlord_modal.visible:
		return
	if player.controls_locked or CutsceneDirector.is_playing():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo() and not ke.ctrl_pressed:
			if ke.physical_keycode == KEY_F and _interior_id == &"nightclub" and _active_type == &"npc" and _active_npc != null and _active_npc.npc_profile != null and _active_npc.npc_profile.is_procedural_bot():
				_buy_drink_for_club_npc(_active_npc)
				get_viewport().set_input_as_handled()
				return
			if ke.physical_keycode == KEY_M or ke.physical_keycode == KEY_TAB:
				if get_viewport().gui_get_focus_owner() is LineEdit:
					return
				if _map_modal != null:
					get_viewport().set_input_as_handled()
					player.controls_locked = true
					_map_modal.open_map(GameState.get_zone_for_building(_interior_id), Vector2.ZERO, _interior_id)
					return
			if ke.physical_keycode == KEY_G or ke.physical_keycode == KEY_J:
				if get_viewport().gui_get_focus_owner() is LineEdit:
					return
				if _journal_modal != null:
					get_viewport().set_input_as_handled()
					player.controls_locked = true
					_journal_modal.open_journal()
					return
			if ke.physical_keycode == KEY_P:
				if get_viewport().gui_get_focus_owner() is LineEdit:
					return
				if _phone_modal != null:
					get_viewport().set_input_as_handled()
					player.controls_locked = true
					_phone_modal.open_phone()
					return
	if event.is_action_pressed("interact"):
		if _active_type == &"exit":
			if _should_soft_remind_before_first_exit():
				_first_exit_reminded = true
				SoundFX.play_notification()
				_show_toast(_get_first_exit_reminder_text(), Color(1.0, 0.88, 0.42, 1.0))
				return
			if _is_home_id(_interior_id) and GameState.total_days == 1 and not GameState.has_flag("intro_left_home"):
				GameState.add_flag("intro_left_home")
			SoundFX.play_door()
			GameState.current_zone_id = GameState.get_zone_for_building(_interior_id)
			GameState.pending_town_spawn = _interior_id
			SceneTransition.change_scene(TOWN_SCENE_PATH, "doors_horizontal", 0.22)
		elif _active_type == &"npc" and _active_npc != null:
			player.controls_locked = true
			if not _active_npc.street_event.is_empty():
				var ev_copy: Dictionary = _active_npc.street_event.duplicate(true)
				_active_npc.clear_street_event()
				if not (ev_copy.get("mini_cutscene", []) as Array).is_empty():
					var ctx: Dictionary = get_cutscene_context()
					ctx["origin"] = _active_npc.global_position
					ctx["bot_node"] = _active_npc
					ctx["bot_visual"] = _active_npc.get_visual()
					CutsceneDirector.play_street_event_cutscene(ev_copy, _active_npc.npc_profile, ctx)
				else:
					dialogue_box.open_street_event(_active_npc.npc_profile, ev_copy)
			else:
				dialogue_box.open_daily_chat(_active_npc.npc_profile)
		elif _active_type == &"station" and not _active_station.is_empty():
			_execute_station(StringName(str(_active_station["action"])))

func _update_interior_regular_barks() -> void:
	for n in _spawned_npcs:
		if not is_instance_valid(n) or n.npc_profile == null:
			continue
		if not n.npc_profile.is_procedural_bot() or not n.can_show_bark():
			continue
		if player.global_position.distance_to(n.global_position) > 54.0:
			continue
		var txt: String = ""
		if not n.street_event.is_empty():
			txt = UniverseDB.format_bot_text(str(n.street_event.get("bark_hook", "Hey, bir saniye!")), n.npc_profile)
		else:
			if randf() > 0.20:
				n.snooze_bark(20.0)
				continue
			txt = UniverseDB.pick_street_bark(n.npc_profile, UniverseDB.build_live_world_context("clear"))
		if not txt.is_empty():
			n.show_bark(txt, 4.8, 30.0)
			_ambient_bark_global_cd = 9.0
			return

func _execute_station(action_id: StringName) -> void:
	if String(action_id).begins_with("knock_door_"):
		_trigger_knock_door(action_id)
		return
	match action_id:
		&"open_real_estate":
			player.controls_locked = true
			pc_modal.open_real_estate_shop()

		&"home_bed":
			if GameState.current_time_minutes < 20 * 60:
				SoundFX.play_error()
				_show_toast("Gunduz uyuyamazsin! Saat 20:00'den sonra dislerini fircalayip uyuyabilirsin.", Color(1.0, 0.84, 0.42, 1.0))
				return
			if not GameState.brushed_teeth_today:
				SoundFX.play_error()
				_show_toast("Uyumadan once banyoda aynanin karsisinda dislerini fircalamalisin! ([G] Gunluk Gorev)", Color(1.0, 0.84, 0.42, 1.0))
				return
			player.controls_locked = true
			sleep_overlay.trigger_sleep(false)

		&"home_mirror":
			if GameState.total_days == 1 and GameState.current_time_minutes < 20 * 60 and not GameState.has_flag("intro_mirror_checked"):
				_run_first_morning_mirror_sequence()
				return
			if GameState.current_time_minutes < 20 * 60:
				SoundFX.play_error()
				_show_toast("Gece dis fircalama rutini saat 20:00'den sonra yatmadan once yapilir!", Color(0.85, 0.92, 1.0, 1.0))
				return
			_run_mirror_brush_sequence()

		&"home_shower":
			if GameState.showered_today:
				_show_toast("Bugun zaten dus aldin, tertemiz ve hazirsin!", Color(0.65, 0.90, 1.0, 1.0))
				return
			GameState.showered_today = true
			_shower_running_timer = 2.6
			var ht: int = _get_home_tier_for_id(_interior_id)
			var gain: float = 22.0 if ht == 3 else (18.0 if ht == 2 else (16.0 if ht == 1 else 12.0))
			GameState.modify_stamina(gain)
			if ht == 3:
				GameState.clear_status(&"Hangover")
				GameState.clear_status(&"HangoverActive")
			SoundFX.play_confirm()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/splash_ice.png", 8, 14.0, player.global_position + Vector2(0.0, -12.0), Vector2(0.50, 0.50), Color(0.62, 0.92, 1.0, 0.90), 20)
			_refresh_header()
			var msg: String = "Spa banyoda yenilendin! (+%d Stamina)" % int(gain) if ht == 3 else "Sicak bir dus alip tazelendin! (+%d Stamina)" % int(gain)
			_show_toast(msg, Color(0.55, 0.94, 1.0, 1.0))

		&"cook_athlete_meal":
			if GameState.cooked_meal_today:
				_show_toast("Bugun sporcu ogununu pisirip yedin bile — yarin sabah etkisini hissedeceksin.", Color(0.75, 0.96, 0.78, 1.0))
				return
			if GameState.cash < 60:
				SoundFX.play_error()
				_show_toast("Sporcu ogunu malzemeleri icin 60 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			_run_cooking_sequence()

		&"watch_home_tv":
			_run_watch_home_tv()

		&"use_restroom":
			SoundFX.play_confirm()
			GameState.modify_stamina(4.0)
			GameState.modify_stress(-3.0)
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/splash_ice.png", 8, 14.0, player.global_position + Vector2(0.0, -12.0), Vector2(0.38, 0.38), Color(0.62, 0.92, 1.0, 0.85), 20)
			_refresh_header()
			_show_toast("Lavaboda yuzunu yikayip biraz ferahladin! (+4 Enerji, Stres -3)", Color(0.62, 0.94, 1.0, 1.0))

		&"club_notice":
			player.controls_locked = true
			pc_modal.open_pc_to_tab(&"league")

		&"press_headlines":
			player.controls_locked = true
			pc_modal.open_pc_to_tab(&"league")

		&"vip_champagne":
			if GameState.cash < 260:
				_show_toast("VIP loca sampanya servisi 260 TL.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-260)
			GameState.modify_stamina(-10.0)
			GameState.fan_reputation = clampf(GameState.fan_reputation + 4.0, 0.0, 100.0)
			GameState.media_reputation = clampf(GameState.media_reputation + 2.0, 0.0, 100.0)
			SoundFX.play_cash()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.55, 0.55), Color(1.0, 0.85, 0.40, 0.94), 20)
			_refresh_header()
			_show_toast("VIP locada sise actirdin! Gece hayati gundemindesin. (+4 Taraftar, +2 Medya)", Color(1.0, 0.68, 0.94, 1.0))

		&"cafe_magazine":
			if GameState.read_cafe_mag_today:
				_show_toast("Bugunku futbol dergisini bastan sona okudun bile.", Color(0.95, 0.88, 0.56, 1.0))
				return
			GameState.read_cafe_mag_today = true
			GameState.modify_stamina(5.0)
			SoundFX.play_text_advance()
			_refresh_header()
			_show_toast("Kis bahcesinde taktik dergisi okuyup kafa dinledin! (+5 Stamina)", Color(0.68, 0.98, 0.76, 1.0))

		&"energy_drink":
			if GameState.cash < 40:
				_show_toast("Enerji icecegi icin 40 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-40)
			GameState.modify_stamina(15.0)
			SoundFX.play_cash()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 15.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.45, 0.45), Color(0.45, 0.98, 0.86, 0.92), 20)
			_refresh_header()
			_show_toast("Soguk sporcu icecegi ictin! (+15 Stamina)", Color(0.48, 0.96, 1.0, 1.0))

		&"watch_match_tv":
			var rank: int = GameState.get_player_league_rank()
			_show_toast("TV OZET: %s su an ligde %d. sirada! Siradaki rakip: %s." % [GameState.current_club_name, rank, GameState.next_opponent_name], Color(1.0, 0.90, 0.46, 1.0))

		&"inspect_vintage_photo":
			SoundFX.play_text_advance()
			if GameState.has_flag("baba_arc_completed"):
				_show_toast("25 yil onceki sepya takim fotografi... Babanin eski 8 numarayla yan yana durdugu o kare hala cam gibi.", Color(0.98, 0.88, 0.64, 1.0))
			else:
				_show_toast("Duvarda 25 yillik soluk bir takim fotografi asili. Arka sirada babanin gencligine benzeyen biri gulumsuyor...", Color(0.95, 0.86, 0.66, 1.0))

		&"play_console":
			if GameState.played_console_today:
				_show_toast("Bugun yeterince oyun oynadin, biraz dinlen veya sahaya cik!", Color(0.95, 0.85, 0.45, 1.0))
				return
			GameState.played_console_today = true
			GameState.modify_stamina(8.0)
			_refresh_header()
			_show_toast("Retro konsolda 2 mac atip stres attin! (+8 Stamina)", Color(0.55, 1.0, 0.72, 1.0))

		&"home_workout":
			if GameState.current_stamina < 14.0:
				_show_toast("Evde idman icin en az %14 Stamina gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_stamina(-10.0)
			var note: String = GameState.add_stat_delta("physical", 1)
			_refresh_header()
			_show_toast("Ev spor kosesinde ter attin! (%s)" % note, Color(0.52, 1.0, 0.65, 1.0))

		&"view_trophies":
			if not GameState.earned_trophies.is_empty():
				var t_names := PackedStringArray()
				for tr in GameState.earned_trophies:
					t_names.append("S%d %s" % [int(tr.get("season", 1)), str(tr.get("title", "Kupa"))])
				_show_toast("Kupa Koleksiyonun (%d): %s" % [GameState.earned_trophies.size(), ", ".join(t_names)], Color(1.0, 0.90, 0.36, 1.0))
			player.controls_locked = true
			pc_modal.open_pc_to_tab(&"rpg")

		&"cozy_barista_coffee":
			if GameState.cozy_coffee_today:
				_show_toast("Bugun bu masada sessiz kahve molani zaten yaptin.", Color(0.95, 0.85, 0.45, 1.0))
				return
			GameState.cozy_coffee_today = true
			GameState.modify_stress(-12.0)
			GameState.modify_stamina(16.0)
			GameState.advance_time_minutes(30)
			var b_npc: NPCProfile = UniverseDB.find_npc_by_id(&"barista_main")
			if b_npc != null:
				b_npc.modify_affection(3.0)
				UniverseDB.relationships_changed.emit()
			SoundFX.play_confirm()
			_refresh_header()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.48, 0.48), Color(0.65, 0.98, 0.86, 0.92), 20)
			_show_toast("Tek kelime futbol konusmadan sessizce kahve ictiniz. (+30 dk | Stres -12, +16 Enerji)", Color(0.65, 0.98, 0.86, 1.0))

		&"home_pc":
			if _is_home_id(_interior_id) and GameState.total_days == 1 and not GameState.has_flag("intro_pc_checked"):
				GameState.add_flag("intro_pc_checked")
				_refresh_interior_hint_bar()
			player.controls_locked = true
			pc_modal.open_pc()

		&"negotiation":
			player.controls_locked = true
			negotiation_modal.open_negotiation()

		&"open_shop":
			player.controls_locked = true
			pc_modal.open_physical_sport_shop()

		&"side_job_cafe":
			_start_interior_side_job(&"cafe_barista")

		&"side_job_shop":
			_start_interior_side_job(&"shop_stock")

		&"play_cards":
			var card_pkt: Dictionary = QuestDirector.check_location_trigger("cafe_card_table", false)
			if not card_pkt.is_empty():
				player.controls_locked = true
				call_deferred("_start_cutscene", card_pkt)
				return
			SceneTransition.change_scene(CARDS_SCENE_PATH, "dither_fade", 0.24)

		&"training_clash":
			if not GameState.has_active_training_clash_at(_interior_id):
				SoundFX.play_error()
				_show_toast("Bu firsatin saati (10:00-17:00) gecti veya tamamlandi!", Color(1.0, 0.72, 0.36, 1.0))
				return
			var catch_extra: float = float(GameState.active_training_clash.get("catch_bonus", 0.15))
			var v_lbl: String = _get_interior_display_name(_interior_id)
			var clash_msg: String = GameState.complete_training_clash()
			SoundFX.play_cash()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.55, 0.55), Color(1.0, 0.90, 0.36, 0.94), 20)
			for i in range(_stations.size() - 1, -1, -1):
				if (_stations[i].get("action", &"") as StringName) == &"training_clash":
					_stations.remove_at(i)
			_refresh_header()
			_show_toast(clash_msg, Color(0.55, 1.0, 0.68, 1.0))
			if GameState.fake_sick_excuse_today and not GameState.excuse_caught_today:
				var caught_c: Dictionary = GameState.check_and_trigger_fake_sick_catch(catch_extra, v_lbl)
				if bool(caught_c.get("caught", false)):
					SoundFX.play_error()
					_refresh_header()
					_show_toast(str(caught_c.get("message", "YAKALANDIN!")), Color(1.0, 0.34, 0.28, 1.0))

		&"buy_coffee":
			var echo_c: Dictionary = GameState.get_echo_treat_info()
			var is_echo_free_c: bool = bool(echo_c.get("free", false))
			if not is_echo_free_c:
				if GameState.cash < 50:
					_show_toast("Kahve icin yeterli nakit yok (50 TL).", Color(1.0, 0.45, 0.38, 1.0))
					return
				GameState.modify_cash(-50)
				SoundFX.play_cash()
			else:
				GameState.echo_free_treat_used = true
				GameState.modify_stress(-6.0)
				SoundFX.play_confirm()
			GameState.modify_stamina(20.0)
			if bool(echo_c.get("active", false)) and not is_echo_free_c:
				GameState.modify_stress(-4.0)
			_refresh_header()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.45, 0.45), Color(1.0, 0.92, 0.60, 0.92), 20)
			if is_echo_free_c:
				_show_toast(str(echo_c.get("greeting", "Bu kahve benden!")) + " (UCRETSIZ · Stres -6)", Color(1.0, 0.92, 0.42, 1.0))
			elif bool(echo_c.get("active", false)):
				_show_toast(str(echo_c.get("greeting", "Afiyet olsun!")) + " (Stres -4)", Color(0.95, 0.85, 0.45, 1.0))
			else:
				_show_toast("Gol Kafe'de sicak kahve ictin, biraz toparlandin.", Color(0.95, 0.85, 0.45, 1.0))

		&"buy_pastry":
			var is_free_bistro: bool = GameState.has_flag("nephew_free_croissant")
			var echo_b: Dictionary = GameState.get_echo_treat_info()
			var is_echo_free_b: bool = (not is_free_bistro) and bool(echo_b.get("free", false))
			if not is_free_bistro and not is_echo_free_b:
				if GameState.cash < 65:
					_show_toast("Espresso & kruvasan icin 65 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
					return
				GameState.modify_cash(-65)
				SoundFX.play_cash()
			else:
				if is_echo_free_b:
					GameState.echo_free_treat_used = true
					GameState.modify_stress(-6.0)
				SoundFX.play_confirm()
			GameState.modify_stamina(24.0)
			_refresh_header()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.48, 0.48), Color(1.0, 0.86, 0.56, 0.92), 20)
			if is_free_bistro:
				var nn: String = QuestDirector.get_cast_var("sq_baskanin_yegeni_01", "nephew_name", "Yegen")
				_show_toast("%s firindan sicacik kruvasan ve espresso ikram etti! (UCRETSIZ -> +24 Stamina)" % nn, Color(1.0, 0.92, 0.54, 1.0))
			elif is_echo_free_b:
				_show_toast(str(echo_b.get("greeting", "Bu ikram bizden!")) + " (UCRETSIZ · Stres -6)", Color(1.0, 0.92, 0.42, 1.0))
			else:
				_show_toast("Bulvar Bistro'da taze kruvasan ve espresso ile enerjin tavan yapti! (+24 Stamina)", Color(1.0, 0.88, 0.52, 1.0))

		&"buy_tea":
			var is_pub_drink: bool = (GameState.current_country_code != "TR")
			var drink_cost: int = 55 if is_pub_drink else 35
			var echo_t: Dictionary = GameState.get_echo_treat_info()
			var is_echo_free_t: bool = bool(echo_t.get("free", false))
			if not is_echo_free_t:
				if GameState.cash < drink_cost:
					_show_toast("Icecek icin yeterli nakit yok (%d TL)." % drink_cost, Color(1.0, 0.45, 0.38, 1.0))
					return
				GameState.modify_cash(-drink_cost)
				SoundFX.play_cash()
			else:
				GameState.echo_free_treat_used = true
				GameState.modify_stress(-6.0)
				SoundFX.play_confirm()
			GameState.modify_stamina(16.0)
			if is_pub_drink:
				GameState.modify_stress(-6.0)
			if bool(echo_t.get("active", false)) and not is_echo_free_t:
				GameState.modify_stress(-4.0)
			_refresh_header()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.45, 0.45), Color(0.75, 1.0, 0.72, 0.92), 20)
			if is_echo_free_t:
				_show_toast(str(echo_t.get("greeting", "Bu icecek benden!")) + " (UCRETSIZ · Stres -6)", Color(1.0, 0.92, 0.42, 1.0))
			elif is_pub_drink:
				_show_toast("The Pitch & Pint Pub'da soguk bir pint ictin! (+16 Enerji, Stres -6)", Color(1.0, 0.86, 0.46, 1.0))
			elif bool(echo_t.get("active", false)):
				_show_toast(str(echo_t.get("greeting", "Afiyet olsun!")) + " (Stres -4)", Color(0.72, 0.96, 0.72, 1.0))
			else:
				_show_toast("Kose Kahve'de tavsan kani cay ictin!", Color(0.72, 0.96, 0.72, 1.0))

		&"open_club_bar":
			_open_club_bar_modal()

		&"club_dance":
			_run_club_dance_sequence()

		&"hospital_physio":
			if GameState.is_injured():
				if GameState.hospital_treated_today:
					_show_toast("Bugunku fizik tedavi seansini tamamladin — yarin tekrar gel!", Color(0.75, 0.92, 1.0, 1.0))
					return
				if GameState.cash < 250:
					SoundFX.play_error()
					_show_toast("Ozel fizik tedavi seansi icin 250 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
					return
				GameState.hospital_treated_today = true
				GameState.modify_cash(-250)
				GameState.injured_days_left = maxi(GameState.injured_days_left - 1, 0)
				if GameState.injured_days_left <= 0:
					GameState.clear_status(&"Injured")
				GameState.modify_stamina(18.0)
				GameState.modify_stress(-6.0)
				GameState.advance_time_minutes(60)
				SoundFX.play_confirm()
				PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.55, 0.55), Color(0.45, 1.0, 0.72, 0.95), 20)
				_refresh_header()
				if GameState.injured_days_left <= 0:
					_show_toast("MUKEMMEL! Fizik tedavi ile tamamen iyilestin — sahaya donmeye hazirsin!", Color(0.45, 1.0, 0.65, 1.0))
				else:
					_show_toast("Fizik tedavi uygulandi! Sakatlik suresi 1 gun kisaldi (Kalan: %d gun)." % GameState.injured_days_left, Color(0.55, 0.96, 1.0, 1.0))
			else:
				if GameState.hospital_treated_today:
					_show_toast("Bugun saglik kontrolu & masaj seansini yaptin, turp gibisin!", Color(0.68, 0.96, 0.82, 1.0))
					return
				if GameState.cash < 110:
					SoundFX.play_error()
					_show_toast("Sporcu masaji & check-up icin 110 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
					return
				GameState.hospital_treated_today = true
				GameState.modify_cash(-110)
				GameState.modify_stamina(35.0)
				GameState.modify_stress(-10.0)
				GameState.advance_time_minutes(45)
				SoundFX.play_confirm()
				PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.50, 0.50), Color(0.55, 0.96, 1.0, 0.92), 20)
				_refresh_header()
				_show_toast("Spor hekimi masaji & vitamin destegi tamam! (+35 Enerji, Stres -10)", Color(0.55, 0.98, 0.80, 1.0))

		&"halisaha_play_match":
			if GameState.is_injured():
				SoundFX.play_error()
				_show_toast("Sakatsin (%d gun)! Doktor izni olmadan halisaha macina cikamazsin." % GameState.injured_days_left, Color(1.0, 0.42, 0.34, 1.0))
				return
			if GameState.halisaha_played_today:
				_show_toast("Bugun halisaha macini yaptin — bacaklarini yarin ki idmana/maca sakla!", Color(0.95, 0.88, 0.50, 1.0))
				return
			if GameState.current_stamina < 24.0:
				SoundFX.play_error()
				_show_toast("Halisaha maci icin en az %24 Enerji gerekli!", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.halisaha_played_today = true
			GameState.advance_time_minutes(60)
			GameState.pending_match_modifiers["halisaha_mode"] = true
			SoundFX.play_whistle()
			SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)

		&"halisaha_solo_drill":
			if GameState.is_injured():
				SoundFX.play_error()
				_show_toast("Sakatken saha drili yapamazsin — Hastanede fizik tedavi ol!", Color(1.0, 0.42, 0.34, 1.0))
				return
			if GameState.current_stamina < 16.0:
				SoundFX.play_error()
				_show_toast("Serbest sut & calim calismasi icin en az %16 Enerji gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_stamina(-14.0)
			GameState.modify_sharpness(3.5)
			GameState.advance_time_minutes(35)
			var up_s: String = GameState.add_skill_usage_xp("shooting", 28.0)
			var up_d: String = GameState.add_skill_usage_xp("dribbling", 24.0)
			var up_c: String = GameState.add_skill_usage_xp("curve", 22.0)
			SoundFX.play_kick()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.46, 0.46), Color(0.45, 1.0, 0.58, 0.92), 20)
			_refresh_header()
			var up_notes: PackedStringArray = PackedStringArray()
			for u in [up_s, up_d, up_c]:
				if not u.is_empty():
					up_notes.append(u)
			var extra_up: String = (" | GELISIM: " + ", ".join(up_notes)) if not up_notes.is_empty() else " (+Sut/Calim/Falso Ustalik XP)"
			_show_toast("Halisaha hunilerinde siki calistin! (Form +3.5, -14 Enerji%s)" % extra_up, Color(0.52, 1.0, 0.68, 1.0))

		&"party_night":
			if GameState.cash < 150:
				_show_toast("Gece kulubu eglencesi 150 TL.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-150)
			GameState.modify_stamina(-22.0)
			GameState.modify_stress(-30.0)
			GameState.modify_sharpness(-6.0)
			GameState.advance_time_minutes(150)
			GameState.add_status(&"Hangover")
			GameState.fan_reputation = clampf(GameState.fan_reputation + 2.0, 0.0, 100.0)
			_refresh_header()
			_show_toast("Neon Club'da kafa dagittin! (+2.5 saat | Stres -30, Form -6, Aksamdan Kalma)", Color(1.0, 0.6, 0.85, 1.0))

		&"interview":
			if GameState.interviewed_today:
				_show_toast("Bugun basin roportajini zaten verdin!", Color(0.95, 0.85, 0.45, 1.0))
				return
			GameState.interviewed_today = true
			GameState.media_reputation = clampf(GameState.media_reputation + 5.0, 0.0, 100.0)
			GameState.fan_reputation = clampf(GameState.fan_reputation + 2.0, 0.0, 100.0)
			GameState.add_pc_news(
				"OZEL ROPORTAJ: %s Hedeflerini Anlatti!" % GameState.player_name,
				"%s formasiyla iddiali aciklamalar yapan %s, taraftarlardan tam destek aldi." % [GameState.current_club_name, GameState.player_name]
			)
			_refresh_header()
			_show_toast("Basin roportaji yayinlandi! Medya itibarin artti.", Color(0.62, 0.92, 1.0, 1.0))

func _on_pc_quest_triggered(pkt: Dictionary) -> void:
	pc_modal.visible = false
	player.controls_locked = true
	call_deferred("_start_cutscene", pkt)

func _run_cooking_sequence() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false
	GameState.cooked_meal_today = true
	GameState.nutrition_buff_next_day = true
	GameState.modify_cash(-60)
	SoundFX.play_click()

	# Faz 1: Ocakta tava & yukselen buhar animasyonu!
	var pan_spr: Sprite2D = _add_s3_anim("food/pan", 4, _home_cook_pos + Vector2(0.0, -5.0), 6.5, 14, false, "temp_cook")
	var steam_spr: Sprite2D = _add_s3_anim("food/steam", 4, _home_cook_pos + Vector2(0.0, -15.0), 5.5, 15, false, "temp_cook")
	_show_toast("Ocakta sicak sporcu ogunu pisiriliyor... (Izgara tavuk, pilav, sebze)", Color(1.0, 0.88, 0.46, 1.0))
	await get_tree().create_timer(1.15).timeout
	if not is_inside_tree():
		return

	# Faz 2: Tabaga alip masada yeme animasyonu!
	if is_instance_valid(pan_spr):
		pan_spr.queue_free()
	var plate_spr: Sprite2D = _add_s3_prop("food/plate.png", _home_eat_pos + Vector2(0.0, -4.0), &"", "", Vector2.ZERO, 14) as Sprite2D
	if is_instance_valid(steam_spr):
		steam_spr.position = _home_eat_pos + Vector2(0.0, -13.0)
	SoundFX.play_confirm()
	var pop_tw: Tween = create_tween()
	pop_tw.tween_property(player, "scale", Vector2(1.10, 0.92), 0.14)
	pop_tw.tween_property(player, "scale", Vector2.ONE, 0.16)
	_show_toast("Tabagina aldin — sicacik sporcu ogununu yiyorsun...", Color(0.68, 0.98, 0.72, 1.0))
	await get_tree().create_timer(1.05).timeout
	if not is_inside_tree():
		return

	if is_instance_valid(plate_spr):
		plate_spr.queue_free()
	if is_instance_valid(steam_spr):
		steam_spr.queue_free()
	GameState.modify_stamina(14.0)
	GameState.modify_sharpness(5.0)
	GameState.modify_stress(-5.0)
	GameState.advance_time_minutes(45)
	PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.48, 0.48), Color(0.58, 1.0, 0.68, 0.92), 20)
	_refresh_header()
	_show_toast("Afiyet olsun! Sporcu ogununu bitirdin (+45 dk | Form +5, Enerji +14, Stres -5)", Color(0.52, 1.0, 0.68, 1.0))
	player.controls_locked = false

func _run_watch_home_tv() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false
	SoundFX.play_text_advance()
	var rank: int = GameState.get_player_league_rank()
	var tv_glow := Sprite2D.new()
	var g_tex: Texture2D = load("res://assets/sprites/lights/glow_cyan_128.png") as Texture2D
	if g_tex != null:
		var add_m := CanvasItemMaterial.new()
		add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		tv_glow.texture = g_tex
		tv_glow.material = add_m
		tv_glow.position = _home_tv_pos + Vector2(0.0, 4.0)
		tv_glow.scale = Vector2(0.55, 0.45)
		tv_glow.modulate = Color(0.55, 0.88, 1.0, 0.32)
		tv_glow.z_as_relative = false
		tv_glow.z_index = 14
		add_child(tv_glow)
	_show_toast("Spor kanalini actin — haftanin mac ozetleri basliyor...", Color(0.65, 0.92, 1.0, 1.0))
	await get_tree().create_timer(0.95).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(tv_glow):
		tv_glow.queue_free()
	var headline: String = "%s ligde %d. sirada — siradaki rakip %s." % [GameState.current_club_name, rank, GameState.next_opponent_name]
	if GameState.career_total_goals > 0 and GameState.media_reputation >= 55.0:
		headline = "SPOR TV: '%s (%s) bu sezon %d gole ulasti!' — Siradaki mac: %s" % [GameState.player_name, GameState.current_club_name, GameState.season_goals, GameState.next_opponent_name]
	if not GameState.watched_tv_today:
		GameState.watched_tv_today = true
		GameState.modify_stress(-8.0)
		GameState.modify_stamina(4.0)
		GameState.advance_time_minutes(25)
		SoundFX.play_confirm()
		_refresh_header()
		_show_toast("TV KEYFI (+25 dk | Stres -8, Enerji +4): %s" % headline, Color(0.60, 0.96, 1.0, 1.0))
	else:
		_show_toast("SPOR BULTENI: %s" % headline, Color(0.95, 0.90, 0.56, 1.0))
	player.controls_locked = false

func _open_club_bar_modal() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false
	if _club_bar_modal == null:
		var hud_root: Control = get_node_or_null("HUD/Root") as Control
		if hud_root == null:
			player.controls_locked = false
			return
		_club_bar_modal = InteriorActivities.build_club_bar_modal(hud_root, _execute_club_bar_order, _close_club_bar_modal)
	_club_bar_modal.visible = true
	SoundFX.play_click()

func _close_club_bar_modal() -> void:
	if _club_bar_modal != null:
		_club_bar_modal.visible = false
	player.controls_locked = false
	SoundFX.play_click()

func _execute_club_bar_order(order_id: StringName) -> void:
	match order_id:
		&"soda":
			if GameState.cash < 35:
				SoundFX.play_error()
				_show_toast("Yetersiz nakit (35 TL).", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-35)
			GameState.modify_stamina(6.0)
			GameState.modify_stress(-4.0)
			GameState.advance_time_minutes(15)
			SoundFX.play_cash()
			_show_toast("Bardan buz gibi soda aldin — kafa ayik, ortam harika! (+6 Enerji, Stres -4)", Color(0.55, 0.96, 1.0, 1.0))
		&"beer":
			if GameState.cash < 95:
				SoundFX.play_error()
				_show_toast("Yetersiz nakit (95 TL).", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-95)
			GameState.modify_stamina(-4.0)
			GameState.modify_stress(-12.0)
			GameState.advance_time_minutes(30)
			_club_drinks_tonight += 1
			if _club_drinks_tonight >= 3:
				GameState.add_status(&"Hangover")
			SoundFX.play_cash()
			_show_toast("Barda bir bira yuvarladin! (Stres -12, +30 dk)", Color(1.0, 0.84, 0.42, 1.0))
		&"cocktail":
			if GameState.cash < 160:
				SoundFX.play_error()
				_show_toast("Yetersiz nakit (160 TL).", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-160)
			GameState.modify_stamina(-8.0)
			GameState.modify_stress(-20.0)
			GameState.fan_reputation = clampf(GameState.fan_reputation + 2.0, 0.0, 100.0)
			GameState.advance_time_minutes(45)
			_club_drinks_tonight += 2
			if _club_drinks_tonight >= 3:
				GameState.add_status(&"Hangover")
			SoundFX.play_cash()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.48, 0.48), Color(1.0, 0.56, 0.90, 0.92), 20)
			_show_toast("Neon imzali kokteyl ictin! (+2 Taraftar, Stres -20, +45 dk)", Color(1.0, 0.62, 0.92, 1.0))
		&"round":
			if GameState.cash < 220:
				SoundFX.play_error()
				_show_toast("Masa ismarlamak icin 220 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-220)
			GameState.modify_stress(-16.0)
			GameState.fan_reputation = clampf(GameState.fan_reputation + 4.0, 0.0, 100.0)
			GameState.media_reputation = clampf(GameState.media_reputation + 2.0, 0.0, 100.0)
			GameState.advance_time_minutes(35)
			for n in _spawned_npcs:
				if is_instance_valid(n) and n.npc_profile != null:
					n.npc_profile.modify_affection(4.0)
					if randf() < 0.55:
						n.show_bark("Serefe %s! Harika hareket!" % GameState.player_name, 3.0, 10.0)
			SoundFX.play_cash()
			PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, player.global_position + Vector2(0.0, -14.0), Vector2(0.58, 0.58), Color(1.0, 0.88, 0.38, 0.95), 20)
			_show_toast("Kulupte masalara icki ismarladin — herkes seni konusuyor! (+4 Taraftar, +2 Medya)", Color(1.0, 0.72, 0.96, 1.0))
		&"party":
			if GameState.cash < 260:
				SoundFX.play_error()
				_show_toast("Gece boyu parti icin 260 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-260)
			GameState.modify_stamina(-20.0)
			GameState.modify_stress(-30.0)
			GameState.modify_sharpness(-5.0)
			GameState.advance_time_minutes(120)
			GameState.add_status(&"Hangover")
			GameState.fan_reputation = clampf(GameState.fan_reputation + 3.0, 0.0, 100.0)
			SoundFX.play_cash()
			_show_toast("Sabaha kadar eglendin! (+2 saat | Stres -30, Form -5, Aksamdan Kalma)", Color(1.0, 0.60, 0.88, 1.0))
	_refresh_header()
	_close_club_bar_modal()

func _run_club_dance_sequence() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false
	SoundFX.play_confirm()
	_show_toast("Ritim yukseldikce dans pistinde cosuyorsun!", Color(1.0, 0.52, 0.92, 1.0))
	for step_i in range(4):
		if not is_inside_tree():
			return
		var tw: Tween = create_tween()
		tw.tween_property(player, "scale", Vector2(0.90, 1.14) if step_i % 2 == 0 else Vector2(1.12, 0.92), 0.16)
		tw.tween_property(player, "scale", Vector2.ONE, 0.16)
		for n in _spawned_npcs:
			if is_instance_valid(n) and n.global_position.distance_to(Vector2(0.0, 20.0)) < 78.0:
				var ntw: Tween = create_tween()
				ntw.tween_property(n, "scale", Vector2(0.92, 1.12), 0.15)
				ntw.tween_property(n, "scale", Vector2.ONE, 0.15)
		PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 16.0, player.global_position + Vector2(randf_range(-16.0, 16.0), -14.0), Vector2(0.45, 0.45), Color(1.0, 0.45, 0.90, 0.90), 20)
		await get_tree().create_timer(0.36).timeout
	if not is_inside_tree():
		return
	GameState.advance_time_minutes(30)
	GameState.modify_stamina(-8.0)
	if not GameState.club_danced_today:
		GameState.club_danced_today = true
		GameState.modify_stress(-14.0)
		GameState.fan_reputation = clampf(GameState.fan_reputation + 2.0, 0.0, 100.0)
		_show_toast("Pistte harika dans ettin! (+30 dk | Stres -14, +2 Taraftar, -8 Enerji)", Color(0.72, 1.0, 0.88, 1.0))
	else:
		GameState.modify_stress(-5.0)
		_show_toast("Ritimle biraz daha ter attin! (+30 dk | Stres -5, -8 Enerji)", Color(0.82, 0.90, 1.0, 1.0))
	_refresh_header()
	player.controls_locked = false

func _buy_drink_for_club_npc(target_npc: TownNPC) -> void:
	if GameState.cash < 120:
		SoundFX.play_error()
		_show_toast("Icki ismarlamak icin 120 TL gerekli.", Color(1.0, 0.45, 0.38, 1.0))
		return
	GameState.modify_cash(-120)
	GameState.modify_stress(-8.0)
	GameState.advance_time_minutes(20)
	GameState.fan_reputation = clampf(GameState.fan_reputation + 1.5, 0.0, 100.0)
	SoundFX.play_cash()
	var prof: NPCProfile = target_npc.npc_profile
	prof.modify_affection(10.0)
	var reaction_bark: String = UniverseDB.generate_nightclub_drink_reaction(prof, { "venue_type": &"nightclub" })
	target_npc.show_bark(reaction_bark, 4.2, 6.0)
	PixelVFX.spawn_one_shot(self, "res://assets/sprites/vfx/sparkle_holy.png", 8, 14.0, target_npc.global_position + Vector2(0.0, -18.0), Vector2(0.50, 0.50), Color(1.0, 0.55, 0.78, 0.95), 20)
	_refresh_header()
	_show_toast("%s adli kisiye icki ismarladin! (-120 TL, Stres -8, Iliski +10)" % prof.full_name, Color(1.0, 0.68, 0.90, 1.0))

func _on_dialogue_finished(to_match: bool) -> void:
	if not UniverseDB.can_spawn_daily_street_event():
		for n in _spawned_npcs:
			if is_instance_valid(n) and not n.street_event.is_empty():
				n.clear_street_event()
	if _return_to_town_after_gala:
		_return_to_town_after_gala = false
		SceneTransition.change_scene(TOWN_SCENE_PATH, "diamonds_diagonal", 0.30)
		return
	player.controls_locked = false
	_refresh_header()
	if to_match:
		if GameState.is_injured():
			SoundFX.play_error()
			_show_toast("Sakatsin (%d gun)! Iyilesmeden maca cikamazsin." % GameState.injured_days_left, Color(1.0, 0.42, 0.34, 1.0))
			return
		SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)

func _build_season_gala_packet(awards: Dictionary) -> Dictionary:
	return InteriorActivities.build_season_gala_packet(awards)

func _on_home_upgraded() -> void:
	if _is_home_id(_interior_id):
		_pending_home_reload = true

func _on_modal_closed() -> void:
	player.controls_locked = false
	if _pending_home_reload and _is_home_id(_interior_id):
		_pending_home_reload = false
		SceneTransition.reload_scene("diamonds_diagonal", 0.28)
		return
	_refresh_header()

func _run_mirror_brush_sequence() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false

	# Oyuncuyu banyo lavabosunun tam önüne geçirip aynaya (yukarı) döndür!
	var move_tw := create_tween()
	move_tw.tween_property(player, "global_position", _home_mirror_stand_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await move_tw.finished
	if not is_inside_tree():
		return
	player.facing_dir = Vector2.UP
	if player.char_visual != null:
		player.char_visual.face_direction(Vector2.UP)
		player.char_visual.set_pose(&"idle")

	# Kamerayı banyo aynasına yumuşakça yakınlaştır (oyuncu üst yarıda net görünür!)
	if player_camera != null:
		_mirror_cam_zoomed = true
		var cam_tw := create_tween().set_parallel(true)
		cam_tw.tween_property(player_camera, "zoom", Vector2(1.30, 1.30), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		cam_tw.tween_property(player_camera, "offset", Vector2(0.0, 16.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await cam_tw.finished
		if not is_inside_tree():
			return

	var already_brushed: bool = GameState.brushed_teeth_today
	if not already_brushed:
		# ~1.4 saniyelik taktil diş fırçalama animasyonu (köpük + hafif ritmik hareket + ses)
		_mirror_ritual_just_brushed = true
		EmoteBubble.spawn_on(player, "...", 1.3)
		for beat in range(3):
			if not is_inside_tree():
				return
			SoundFX.play_click()
			if beat == 0 or beat == 2:
				PixelVFX.spawn_one_shot(
					self,
					"res://assets/sprites/vfx/splash_ice.png",
					8,
					16.0,
					_home_mirror_stand_pos + Vector2(0.0, -14.0),
					Vector2(0.32, 0.32),
					Color(0.76, 0.96, 1.0, 0.82),
					20
				)
			if player.char_visual != null:
				var bob := create_tween()
				bob.tween_property(player.char_visual, "position:x", 1.2 if (beat % 2 == 0) else -1.2, 0.14)
				bob.tween_property(player.char_visual, "position:x", 0.0, 0.14)
				await bob.finished
			await get_tree().create_timer(0.14).timeout
		if not is_inside_tree():
			return

		GameState.brushed_teeth_today = true
		GameState.save_to_disk()
		_refresh_header()

		# Sadece bazı geceler (kırılma anı, maç sonu, hangover veya nadir sakin gece) [IC SES] canlanır!
		var refl: Dictionary = UniverseDB.pick_mirror_brush_reflection()
		if not refl.is_empty() and _inner_voice_modal != null:
			_pending_sleep_after_mirror = false
			_inner_voice_modal.open_reflection(refl, true)
			return

		# Normal sakin gecede iç ses çıkmadan ferahlayarak biter ve yatağı açar
		SoundFX.play_confirm()
		await _restore_mirror_camera()
		if not is_inside_tree():
			return
		_mirror_ritual_just_brushed = false
		player.controls_locked = false
		_show_toast("Dislerini fircaladin! Uykuya hazirsin — artik yatagina gecebilirsin.", Color(0.58, 0.96, 0.88, 1.0))
		return

	# Gün içinde tekrar aynaya bakmak isterse manuel yansıma aç
	_mirror_ritual_just_brushed = false
	if _inner_voice_modal != null:
		_pending_sleep_after_mirror = false
		var m_refl: Dictionary = UniverseDB.pick_inner_voice_reflection(false)
		_inner_voice_modal.open_reflection(m_refl, false)
	else:
		await _restore_mirror_camera()
		player.controls_locked = false

func _restore_mirror_camera() -> void:
	if _mirror_cam_zoomed and player_camera != null and is_instance_valid(player_camera):
		_mirror_cam_zoomed = false
		var cam_back := create_tween().set_parallel(true)
		cam_back.tween_property(player_camera, "zoom", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		cam_back.tween_property(player_camera, "offset", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await cam_back.finished

func _on_inner_voice_closed(_chosen_flag: String) -> void:
	await _restore_mirror_camera()
	if not is_inside_tree():
		return
	if _pending_sleep_after_mirror:
		_pending_sleep_after_mirror = false
		sleep_overlay.trigger_sleep(false)
		return
	player.controls_locked = false
	_refresh_header()
	if _mirror_ritual_just_brushed:
		_mirror_ritual_just_brushed = false
		_show_toast("Dislerini fircaladin! Uykuya hazirsin — artik yatagina gecebilirsin.", Color(0.58, 0.96, 0.88, 1.0))

func _on_time_changed(_m: int) -> void:
	_refresh_header()
	_sync_interior_time_atmosphere()

func _on_passed_out_at_night() -> void:
	if not is_inside_tree():
		return
	GameState.last_pass_out_location = _interior_id
	player.controls_locked = true
	sleep_overlay.trigger_sleep(true)

func _on_sleep_finished(summary_msg: String) -> void:
	player.controls_locked = false
	if not _is_home_id(_interior_id):
		GameState.current_interior_id = GameState.get_primary_home_id()
		SceneTransition.reload_scene("eyelids", 0.26)
		return
	_refresh_header()
	_show_toast(summary_msg, Color(0.55, 0.95, 1.0, 1.0))

func _on_negotiation_closed(did_transfer: bool) -> void:
	player.controls_locked = false
	if did_transfer:
		GameState.last_match_summary = "FLAS TRANSFER! Yeni Kulup: %s (%s) — Tum kadro & lig yenilendi!" % [GameState.current_club_name, GameState.current_country_code]
		GameState.current_zone_id = &"residential"
		GameState.pending_town_spawn = &"home"
		SceneTransition.change_scene(TOWN_SCENE_PATH, "diamonds_diagonal", 0.30)
		return
	_refresh_header()

func _build_interior_hint_bar() -> void:
	var hud_root: Control = get_node_or_null("HUD/Root") as Control
	if hud_root == null:
		return
	_interior_hint_bar = ColorRect.new()
	_interior_hint_bar.name = "InteriorHintBar"
	_interior_hint_bar.anchor_left = 0.0
	_interior_hint_bar.anchor_right = 1.0
	_interior_hint_bar.anchor_top = 0.0
	_interior_hint_bar.anchor_bottom = 0.0
	_interior_hint_bar.offset_left = 0.0
	_interior_hint_bar.offset_right = 0.0
	_interior_hint_bar.offset_top = 18.0
	_interior_hint_bar.offset_bottom = 29.0
	_interior_hint_bar.color = Color(0.05, 0.08, 0.14, 0.86)
	_interior_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interior_hint_bar.visible = false
	hud_root.add_child(_interior_hint_bar)
	hud_root.move_child(_interior_hint_bar, mini(1, hud_root.get_child_count() - 1))

	_interior_hint_label = Label.new()
	_interior_hint_label.name = "InteriorHintLabel"
	_interior_hint_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_interior_hint_label.offset_left = 8.0
	_interior_hint_label.offset_right = -8.0
	_interior_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interior_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interior_hint_label.clip_text = true
	_interior_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	if ui_font != null:
		_interior_hint_label.add_theme_font_override("font", ui_font)
	_interior_hint_label.add_theme_font_size_override("font_size", 5)
	_interior_hint_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40, 1.0))
	_interior_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interior_hint_bar.add_child(_interior_hint_label)

func _refresh_interior_hint_bar() -> void:
	if _interior_hint_bar == null or _interior_hint_label == null:
		return
	var hint_txt: String = ""
	if _is_home_id(_interior_id) and GameState.has_flag("father_lease_intro_done") and not CutsceneDirector.is_playing() and (player == null or not player.controls_locked):
		hint_txt = QuestDirector.get_onboarding_hint(true)
	_interior_hint_bar.visible = not hint_txt.is_empty()
	_interior_hint_label.text = hint_txt
	if toast_label != null:
		toast_label.offset_top = 31.0 if _interior_hint_bar.visible else 24.0
		toast_label.offset_bottom = 47.0 if _interior_hint_bar.visible else 40.0

func _should_soft_remind_before_first_exit() -> bool:
	if not _is_home_id(_interior_id):
		return false
	if GameState.total_days != 1 or not GameState.has_flag("father_lease_intro_done"):
		return false
	if GameState.has_flag("intro_left_home") or _first_exit_reminded:
		return false
	return (not GameState.has_flag("intro_pc_checked")) or (not GameState.has_flag("intro_mirror_checked"))

func _get_first_exit_reminder_text() -> String:
	var need_pc: bool = not GameState.has_flag("intro_pc_checked")
	var need_mirror: bool = not GameState.has_flag("intro_mirror_checked")
	if need_pc and need_mirror:
		return "Cikmadan once PC'deki kulup mesajina ve banyo aynasina goz atabilirsin. (Cikmak icin tekrar [E])"
	if need_pc:
		return "Cikmadan once masadaki PC'den kulup mesajini okuyabilirsin. (Cikmak icin tekrar [E])"
	return "Cikmadan once banyodaki aynaya kisa bir goz atabilirsin. (Cikmak icin tekrar [E])"

func _run_first_morning_mirror_sequence() -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false

	var move_tw := create_tween()
	move_tw.tween_property(player, "global_position", _home_mirror_stand_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await move_tw.finished
	if not is_inside_tree():
		return
	player.facing_dir = Vector2.UP
	if player.char_visual != null:
		player.char_visual.face_direction(Vector2.UP)
		player.char_visual.set_pose(&"idle")

	if player_camera != null:
		_mirror_cam_zoomed = true
		var cam_tw := create_tween().set_parallel(true)
		cam_tw.tween_property(player_camera, "zoom", Vector2(1.30, 1.30), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		cam_tw.tween_property(player_camera, "offset", Vector2(0.0, 16.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await cam_tw.finished
		if not is_inside_tree():
			return

	SoundFX.play_confirm()
	PixelVFX.spawn_one_shot(
		self,
		"res://assets/sprites/vfx/splash_ice.png",
		8,
		15.0,
		_home_mirror_stand_pos + Vector2(0.0, -14.0),
		Vector2(0.34, 0.34),
		Color(0.76, 0.96, 1.0, 0.85),
		20
	)
	GameState.add_flag("intro_mirror_checked")
	_refresh_interior_hint_bar()

	var fm_raw: Variant = UniverseDB.inner_voice_data.get("first_morning", {})
	var fm_entry: Dictionary = (fm_raw as Dictionary).duplicate(true) if (fm_raw is Dictionary and not (fm_raw as Dictionary).is_empty()) else {
		"id": "iv_first_morning_mirror",
		"title": "ILK SABAH",
		"once": true,
		"mood": "sakin",
		"lines": [
			"Yeni esofman. 1+0 oda. Yedek kulubesi.",
			"Simdilik sadece top oynamak istiyorsun {player} — bu yuzu unutma."
		],
		"choices": []
	}
	_mirror_ritual_just_brushed = false
	_pending_sleep_after_mirror = false
	if _inner_voice_modal != null:
		_inner_voice_modal.open_reflection(fm_entry, false)
	else:
		await _restore_mirror_camera()
		player.controls_locked = false

func _run_father_lease_opening() -> void:
	if not is_inside_tree():
		return
	UniverseDB.ensure_father(GameState.current_country_code)
	var extra_vars: Dictionary = {
		"weekly_wage": str(GameState.weekly_wage),
		"weekly_living_cost": str(GameState.weekly_living_cost)
	}
	var pkt: Dictionary = QuestDirector.start_quest_by_id("intro_first_morning", extra_vars)
	if not pkt.is_empty():
		if _interior_hint_bar != null:
			_interior_hint_bar.visible = false
		CutsceneDirector.play_quest_cutscene(pkt, get_cutscene_context())
		return
	SoundFX.play_confirm()
	dialogue_box.open_quest_packet(InteriorActivities.build_father_lease_packet())

func _run_landlord_door_knock() -> void:
	if not is_inside_tree():
		return
	SoundFX.play_knock()
	_show_toast("*TAK! TAK! TAK!* Kapi caliniyor...", Color(1.0, 0.72, 0.36, 1.0))
	await get_tree().create_timer(0.68).timeout
	if not is_inside_tree():
		return

	var rent_amt: int = 180
	for b in GameState.pending_bills:
		if str(b.get("id", "")) == "rent" and not bool(b.get("paid", false)):
			rent_amt = int(b.get("amount", rent_amt))
			break

	var hud_root: Control = get_node_or_null("HUD/Root") as Control
	if hud_root == null:
		player.controls_locked = false
		return
	if _landlord_modal != null and is_instance_valid(_landlord_modal):
		_landlord_modal.queue_free()
	_landlord_modal = InteriorActivities.build_landlord_modal(hud_root, rent_amt, _resolve_landlord_choice)

func _resolve_landlord_choice(choice_id: StringName, rent_amt: int) -> void:
	if _landlord_modal != null and is_instance_valid(_landlord_modal):
		_landlord_modal.visible = false
		_landlord_modal.queue_free()
		_landlord_modal = null
	match choice_id:
		&"pay":
			var res: Dictionary = GameState.pay_bill("rent")
			if bool(res.get("ok", false)):
				SoundFX.play_cash()
				_show_toast("Ev sahibi: \"Eyvallah oglum, hayirli maclar!\" (Kira odendi)", Color(0.55, 1.0, 0.68, 1.0))
			else:
				SoundFX.play_error()
				_show_toast(str(res.get("message", "Nakit yetersiz!")), Color(1.0, 0.45, 0.38, 1.0))
		&"delay":
			GameState.modify_stress(6.0)
			SoundFX.play_door()
			_show_toast("Ev sahibi homurdanarak gitti: \"Iki gun sonra yine kapindayim!\" (Stres +6)", Color(1.0, 0.78, 0.38, 1.0))
		&"debt":
			for b in GameState.pending_bills:
				if str(b.get("id", "")) == "rent":
					b["paid"] = true
					break
			GameState.debt += rent_amt
			GameState.modify_stress(4.0)
			GameState.player_resources_changed.emit()
			GameState.save_to_disk()
			SoundFX.play_door()
			_show_toast("Kira borca yazildi (+%d TL Borc, Stres +4). Ev sahibi defteri kapatip cikti." % rent_amt, Color(1.0, 0.68, 0.42, 1.0))
	_refresh_header()
	player.controls_locked = false

func _start_interior_side_job(job_id: StringName) -> void:
	var chk: Dictionary = GameState.validate_side_job_start(job_id)
	if not bool(chk.get("ok", false)):
		SoundFX.play_error()
		_show_toast(str(chk.get("message", "Vardiya baslatilamadi.")), chk.get("color", Color(1.0, 0.78, 0.36, 1.0)) as Color)
		return
	player.controls_locked = true
	if _side_job_modal != null:
		_side_job_modal.start_job(job_id)

func _on_side_job_minigame_finished(job_id: StringName, performance_ratio: float, score: int, max_score: int) -> void:
	var res: Dictionary = GameState.complete_side_job_shift(job_id, performance_ratio, score, max_score)
	SoundFX.play_cash()
	player.controls_locked = false
	_refresh_header()
	_show_toast(str(res.get("message", "Vardiya tamamlandi!")), Color(0.55, 1.0, 0.68, 1.0))

func _show_toast(msg: String, col: Color) -> void:
	_toast_tween = WorldUIHelpers.show_toast(self, toast_label, _toast_tween, msg, col)
