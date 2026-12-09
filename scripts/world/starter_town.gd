class_name StarterTown
extends Node2D

@onready var tilemap_builder: TownTileMapBuilder = $TownTileMapBuilder
@onready var player: TownPlayer = $TownPlayer
@onready var player_camera: Camera2D = $TownPlayer/Camera2D
@onready var buildings_root: Node2D = $Buildings
@onready var collisions_root: Node2D = $Collisions
@onready var npcs_root: Node2D = $NPCs
@onready var hud_weather_icon: TextureRect = %WeatherIcon
@onready var hud_status_icon: TextureRect = %StatusIcon
@onready var hud_day_label: Label = %DayLabel
@onready var hud_money_label: Label = %MoneyLabel
@onready var hud_stam_label: Label = %StamLabel
@onready var hud_quest_hint: Label = %QuestHintLabel
@onready var prompt_label: Label = %PromptLabel
@onready var toast_label: Label = %ToastLabel
@onready var dialogue_box: StoryDialogueBox = $TownHUD/Root/StoryDialogueBox
@onready var pc_modal: PCHubModal = $TownHUD/Root/PCHubModal
@onready var negotiation_modal: NegotiationModal = $TownHUD/Root/NegotiationModal
@onready var season_end_modal: SeasonEndModal = $TownHUD/Root/SeasonEndModal
@onready var crisis_modal: CrisisEventModal = $TownHUD/Root/CrisisEventModal
@onready var sleep_overlay: SleepTransitionOverlay = $TownHUD/Root/SleepTransitionOverlay
@onready var square_label: Label = $SquareLabel
@onready var alley_label: Label = $AlleyLabel

@onready var bus_modal: PanelContainer = %BusModal
@onready var bus_training_btn: Button = %BusTrainingBtn
@onready var bus_stadium_btn: Button = %BusStadiumBtn
@onready var bus_cancel_btn: Button = %BusCancelBtn

var _zone_spec: Dictionary = {}
var _zone_exits: Array[Dictionary] = []
var _exit_badges: Array[Dictionary] = []
var _zone_exit_cooldown: float = 0.35
var _zone_transitioning: bool = false

var _spawned_npcs: Array[TownNPC] = []
var _spawned_civilians: Array[TownCivilian] = []
var _spawned_animals: Array[TownAnimal] = []
var _lamp_sprites: Array[Sprite2D] = []
var _lamp_lights: Array[PointLight2D] = []
var _door_lights: Array[PointLight2D] = []
var _lamp_glows: Array[Sprite2D] = []
var _night_neon_glows: Array[Sprite2D] = []
var _traffic_lights: Array[Dictionary] = []
var _ambient_pigeons: Array[Dictionary] = []
var _water_ducks: Array[Dictionary] = []
const WATER_REFLECT_SHADER: String = "res://assets/shaders/water_reflect.gdshader"
const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const MARKER_QUEST_PATH: String = "res://assets/sprites/ui/emotes/marker_quest.png"

var _weather_overlay: WeatherOverlay = null
var _world_shadow: WorldShadow = null
var _interact_bubble: InteractBubble = null
var _water_reflection: ProceduralCharacter = null
var _map_modal: TownMapModal = null
var _journal_modal: QuestJournalModal = null
var _phone_modal: PhoneModal = null
var _side_job_modal: SideJobMinigameModal = null
var _active_side_job_zone: StringName = &""
var _wallet_pickup_node: Node2D = null
var _today_weather: String = "clear"
var _weather_icon_atlas: AtlasTexture = null
var _weather_icon_path: String = ""
var _weather_icon_frames: int = 1
var _weather_icon_frame_size: Vector2i = Vector2i(32, 32)
var _weather_icon_t: float = 0.0
var _weather_icon_frame_idx: int = -1
var _lamp_day_tex: Texture2D = null
var _lamp_night_tex: Texture2D = null
var _lamp_pulse_t: float = 0.0
var _marker_quest_tex: Texture2D = null
var _badge_anim_t: float = 0.0
var _fountain_sprite: Sprite2D = null
var _fountain_frames: Array[Texture2D] = []
var _fountain_t: float = 0.0
var _zone_markers: Dictionary = {}
var _door_spawn_points: Dictionary = {}
var _active_target_type: StringName = &""
var _active_zone_id: StringName = &""
var _active_npc: TownNPC = null
var _active_civilian: TownCivilian = null
var _talking_civilian: TownCivilian = null
var _active_animal: TownAnimal = null
var _ambient_bark_global_cd: float = 0.8
var _alley_event_data: Dictionary = {}
var _alley_preview_nodes: Array[Node2D] = []
var _alley_emote_t: float = 1.6
var _alley_event_triggered: bool = false
var _toast_tween: Tween = null
var _pending_season_advance_after_neg: bool = false
var _world_modulate: CanvasModulate = null
var _base_archetype_tint: Color = Color.WHITE

const MATCH_SCENE_PATH: String = "res://scenes/match/match_prototype.tscn"
const LOCKER_ROOM_PATH: String = "res://scenes/world/locker_room.tscn"
const TRAINING_GROUND_PATH: String = "res://scenes/world/training_ground.tscn"
const INTERIOR_SCENE_PATH: String = "res://scenes/world/building_interior.tscn"

func _ready() -> void:
	Engine.time_scale = 1.0
	MusicManager.play_town_for_time(GameState.current_time_minutes)

	# Gerçek 2D derinlik sıralaması (Y-Sort: ağaç/lamba/bank/bina/NPC arkasına geçebilme!)
	y_sort_enabled = true
	buildings_root.y_sort_enabled = true
	npcs_root.y_sort_enabled = true

	_world_shadow = WorldShadow.new()
	add_child(_world_shadow)
	_interact_bubble = InteractBubble.new()
	add_child(_interact_bubble)

	# Aktif harita ve 4 Stardew bölgesinden geçerli olanı kur!
	_zone_spec = WorldZoneBuilder.build_zone_spec(GameState.current_map_id, GameState.current_zone_id)
	if square_label != null:
		square_label.visible = false
	if alley_label != null:
		alley_label.visible = false

	tilemap_builder.build_for_zone(GameState.current_map_id, GameState.current_zone_id, _zone_spec, _world_shadow)
	_setup_camera_and_zone_walls()
	_apply_world_archetype_atmosphere()
	tilemap_builder.set_wind_for_weather(_today_weather)
	_build_zone_buildings_and_doors()
	_spawn_living_zone_props()
	_spawn_exit_signposts()
	_spawn_zone_animals()
	UniverseDB.clear_transient_bots()
	_spawn_zone_npcs()
	_spawn_zone_civilians()
	_setup_waterfront_alley_ambush()
	_setup_water_reflection()
	_place_player_at_spawn()
	player.surface_resolver = tilemap_builder.get_surface_at
	_sync_daylight_color()
	_sync_zone_ambience()

	dialogue_box.finished.connect(_on_dialogue_finished)
	CutsceneDirector.cutscene_finished.connect(_on_dialogue_finished)
	pc_modal.closed.connect(_on_modal_closed)
	pc_modal.quest_packet_triggered.connect(_on_pc_quest_triggered)
	negotiation_modal.closed.connect(_on_negotiation_closed)
	season_end_modal.negotiate_requested.connect(_on_season_end_negotiate)
	season_end_modal.next_season_requested.connect(_on_season_end_continue)
	crisis_modal.finished.connect(_on_crisis_finished)
	sleep_overlay.sleep_finished.connect(_on_sleep_finished)

	bus_modal.visible = false
	PixelUITheme.apply_modern_panel(bus_modal)
	if bus_modal.has_node("BusVBox/BusHeader"):
		(bus_modal.get_node("BusVBox/BusHeader") as Label).add_theme_color_override("font_color", PixelUITheme.INK_TITLE)
	PixelUITheme.apply_primary_button(bus_training_btn)
	PixelUITheme.apply_primary_button(bus_stadium_btn)
	PixelUITheme.apply_secondary_button(bus_cancel_btn)
	bus_training_btn.pressed.connect(_on_bus_to_training)
	bus_stadium_btn.pressed.connect(_on_bus_to_stadium)
	bus_cancel_btn.pressed.connect(_on_bus_cancel)

	_map_modal = TownMapModal.new()
	$TownHUD/Root.add_child(_map_modal)
	_map_modal.closed.connect(_on_modal_closed)
	_journal_modal = QuestJournalModal.new()
	$TownHUD/Root.add_child(_journal_modal)
	_journal_modal.closed.connect(_on_modal_closed)
	_phone_modal = PhoneModal.new()
	$TownHUD/Root.add_child(_phone_modal)
	_phone_modal.closed.connect(_on_modal_closed)
	_side_job_modal = SideJobMinigameModal.new()
	$TownHUD/Root.add_child(_side_job_modal)
	_side_job_modal.finished.connect(_on_side_job_minigame_finished)

	GameState.day_advanced.connect(_on_day_advanced)
	GameState.time_changed.connect(_on_time_changed)
	GameState.passed_out_at_night.connect(_on_passed_out_at_night)
	GameState.player_resources_changed.connect(_refresh_hud)
	GameState.status_effects_changed.connect(_refresh_hud)
	GameState.pc_inbox_updated.connect(_refresh_hud)
	QuestDirector.active_triggers_changed.connect(_refresh_zone_badges)
	QuestDirector.scheduled_event_delivered.connect(_on_scheduled_event_delivered)

	_refresh_hud()
	_refresh_zone_badges()

	if not GameState.pending_halisaha_return.is_empty():
		var hr: Dictionary = GameState.pending_halisaha_return.duplicate()
		GameState.pending_halisaha_return.clear()
		var h_pkt: Dictionary = QuestDirector.get_next_node_packet(str(hr.get("quest_id", "")), str(hr.get("node_id", "")))
		if not h_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", h_pkt)
	elif GameState.current_zone_id == &"waterfront" and QuestDirector.has_available_trigger_at("waterfront_walk"):
		var wf_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_walk", false)
		if not wf_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", wf_pkt)
	elif GameState.pending_romance_transfer_drama:
		player.controls_locked = true
		crisis_modal.open_romance_transfer_drama()
	elif GameState.season_completed_pending:
		player.controls_locked = true
		GameState.evaluate_season_awards()
		if GameState.pending_season_gala:
			GameState.current_interior_id = &"press_center" if GameState.current_club_tier == "city" else &"clubhouse"
			call_deferred("_launch_season_gala_scene")
		else:
			season_end_modal.open_season_end()
	elif not GameState.pending_crisis_tag.is_empty() and (GameState.pending_crisis_tag == "hangover" or GameState.current_zone_id == &"square" or GameState.current_zone_id == &"club_campus"):
		var c_tag: String = GameState.pending_crisis_tag
		GameState.pending_crisis_tag = ""
		player.controls_locked = true
		crisis_modal.open_crisis(c_tag)
	elif not GameState.last_match_summary.is_empty():
		_show_toast(GameState.last_match_summary, Color(0.45, 1.0, 0.65, 1.0))
		GameState.last_match_summary = ""
	elif GameState.fake_sick_excuse_today and not GameState.excuse_caught_today and not GameState.trained_today:
		var street_catch: Dictionary = GameState.check_and_trigger_fake_sick_catch(0.0, "kasaba sokaklarinda")
		if bool(street_catch.get("caught", false)):
			SoundFX.play_error()
			_refresh_hud()
			_show_toast(str(street_catch.get("message", "YAKALANDIN!")), Color(1.0, 0.34, 0.28, 1.0))
		else:
			_show_toast("Dikkat! Hocaya 'hastayim' dedin — sokakta gorunmek riskli!", Color(1.0, 0.80, 0.36, 1.0))
	elif GameState.is_echo_day() and GameState.last_match_echo == &"mvp_hero" and not GameState.echo_fan_encounter_done and (GameState.current_zone_id == &"square" or GameState.current_zone_id == &"waterfront"):
		call_deferred("_trigger_echo_mvp_fan_encounter")
	else:
		var z_title: String = str(_zone_spec.get("zone_title", "KASABA"))
		var map_lbl: String = str(GameState.get_current_map_meta().get("short_label", ""))
		_show_toast("%s  •  %s" % [z_title, map_lbl], Color(0.88, 0.96, 1.0, 1.0))

func _exit_tree() -> void:
	if CutsceneDirector.cutscene_finished.is_connected(_on_dialogue_finished):
		CutsceneDirector.cutscene_finished.disconnect(_on_dialogue_finished)
	if GameState.day_advanced.is_connected(_on_day_advanced):
		GameState.day_advanced.disconnect(_on_day_advanced)
	if GameState.time_changed.is_connected(_on_time_changed):
		GameState.time_changed.disconnect(_on_time_changed)
	if GameState.passed_out_at_night.is_connected(_on_passed_out_at_night):
		GameState.passed_out_at_night.disconnect(_on_passed_out_at_night)
	if GameState.player_resources_changed.is_connected(_refresh_hud):
		GameState.player_resources_changed.disconnect(_refresh_hud)
	if GameState.status_effects_changed.is_connected(_refresh_hud):
		GameState.status_effects_changed.disconnect(_refresh_hud)
	if GameState.pc_inbox_updated.is_connected(_refresh_hud):
		GameState.pc_inbox_updated.disconnect(_refresh_hud)
	if QuestDirector.active_triggers_changed.is_connected(_refresh_zone_badges):
		QuestDirector.active_triggers_changed.disconnect(_refresh_zone_badges)
	if QuestDirector.scheduled_event_delivered.is_connected(_on_scheduled_event_delivered):
		QuestDirector.scheduled_event_delivered.disconnect(_on_scheduled_event_delivered)

func _start_cutscene(pkt: Dictionary) -> void:
	if not is_inside_tree():
		return
	CutsceneDirector.play_quest_cutscene(pkt, get_cutscene_context())

func _launch_season_gala_scene() -> void:
	if not is_inside_tree():
		return
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "diamonds_diagonal", 0.30)

func get_cutscene_context() -> Dictionary:
	return {
		"player": player,
		"camera": player_camera,
		"actors_root": npcs_root,
		"dialogue_box": dialogue_box,
		"npcs": _spawned_npcs,
		"anchors": {
			"center": player.global_position,
			"pc_chair": player.global_position,
			"alley_wife": Vector2(-216.0, -34.0),
			"alley_entry": Vector2(-186.0, -2.0),
			"alley_player": Vector2(-196.0, -30.0),
			"alley_corner": Vector2(-176.0, 6.0),
			"alley_far_away": Vector2(-128.0, 28.0),
			"alley_stealth_peek": Vector2(-178.0, -2.0),
			"alley_lover_spawn": Vector2(-244.0, -48.0),
			"alley_lover": Vector2(-228.0, -36.0),
			"alley_cam": Vector2(-220.0, -36.0),
			"wf_baba": Vector2(-84.0, 16.0),
			"wf_player": Vector2(-106.0, 22.0),
			"wf_cam": Vector2(-94.0, 12.0),
			"wf_barista": Vector2(12.0, 22.0),
			"wf_barista_player": Vector2(-12.0, 22.0),
			"wf_barista_cam": Vector2(0.0, 14.0),
			"wf_uk_eng1": Vector2(-46.0, 18.0),
			"wf_uk_player": Vector2(-68.0, 22.0),
			"wf_uk_cam": Vector2(-56.0, 14.0),
			"uk_post_p": player.global_position,
			"uk_post_eng1": player.global_position + Vector2(24.0, -4.0),
			"uk_post_eng2": player.global_position + Vector2(36.0, 10.0),
			"uk_post_eng3": player.global_position + Vector2(20.0, 14.0),
			"uk_post_cam": player.global_position + Vector2(14.0, 2.0)
		}
	}

func _setup_camera_and_zone_walls() -> void:
	var wr: Rect2 = _zone_spec.get("world_rect", WorldZoneBuilder.ZONE_RECT) as Rect2
	if player_camera != null:
		player_camera.limit_left = int(wr.position.x)
		player_camera.limit_top = int(wr.position.y)
		player_camera.limit_right = int(wr.end.x)
		player_camera.limit_bottom = int(wr.end.y)

	for c in collisions_root.get_children():
		c.queue_free()

	_zone_exits.clear()
	for ex_v in (_zone_spec.get("exits", []) as Array):
		if ex_v is Dictionary:
			_zone_exits.append(ex_v as Dictionary)

	# Çıkış yollarını açık bırakarak 4 bölge kenarına sağlam sınır duvarları kur
	_add_segmented_edge_wall(&"north", wr.position.x, wr.end.x, wr.position.y - 8.0, true)
	_add_segmented_edge_wall(&"south", wr.position.x, wr.end.x, wr.end.y + 8.0, true)
	_add_segmented_edge_wall(&"west", wr.position.y, wr.end.y, wr.position.x - 8.0, false)
	_add_segmented_edge_wall(&"east", wr.position.y, wr.end.y, wr.end.x + 8.0, false)

func _add_segmented_edge_wall(dir_name: StringName, span_min: float, span_max: float, fixed_coord: float, is_horizontal: bool) -> void:
	var gap_min: float = 0.0
	var gap_max: float = 0.0
	var has_gap: bool = false
	for ex in _zone_exits:
		if ex.get("dir", &"") == dir_name:
			var er: Rect2 = ex["rect"] as Rect2
			gap_min = er.position.x if is_horizontal else er.position.y
			gap_max = er.end.x if is_horizontal else er.end.y
			has_gap = true
			break

	if not has_gap:
		_spawn_wall_segment(span_min, span_max, fixed_coord, is_horizontal)
	else:
		if gap_min > span_min + 2.0:
			_spawn_wall_segment(span_min, gap_min, fixed_coord, is_horizontal)
		if span_max > gap_max + 2.0:
			_spawn_wall_segment(gap_max, span_max, fixed_coord, is_horizontal)

func _spawn_wall_segment(a: float, b: float, fixed_coord: float, is_horizontal: bool) -> void:
	var length: float = maxf(b - a, 4.0)
	var mid: float = (a + b) * 0.5
	var body := StaticBody2D.new()
	body.position = Vector2(mid, fixed_coord) if is_horizontal else Vector2(fixed_coord, mid)
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(length, 16.0) if is_horizontal else Vector2(16.0, length)
	col.shape = sh
	body.add_child(col)
	collisions_root.add_child(body)

func _apply_world_archetype_atmosphere() -> void:
	var arch: Dictionary = GameState.get_current_world_archetype()
	var tint_arr: Variant = arch.get("tint", [1.0, 1.0, 1.0, 1.0])
	_base_archetype_tint = Color.WHITE
	if tint_arr is Array and (tint_arr as Array).size() >= 4:
		var a: Array = tint_arr as Array
		_base_archetype_tint = Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	_world_modulate = CanvasModulate.new()
	add_child(_world_modulate)
	_today_weather = GameState.get_today_weather()
	_weather_overlay = WeatherOverlay.new()
	add_child(_weather_overlay)
	_configure_weather()
	_sync_daylight_color()

func _configure_weather() -> void:
	if _weather_overlay == null:
		return
	var wr: Rect2 = _zone_spec.get("world_rect", WorldZoneBuilder.ZONE_RECT) as Rect2
	var ff_spots: Array[Vector2] = []
	for p in (_zone_spec.get("firefly_spots", []) as Array):
		ff_spots.append(p as Vector2)
	var sb_spots: Array[Vector2] = []
	for s in (_zone_spec.get("sunbeam_spots", []) as Array):
		sb_spots.append(s as Vector2)
	_weather_overlay.configure(_today_weather, GameState.current_time_minutes, wr, ff_spots, sb_spots)

func _sync_daylight_color() -> void:
	if _world_modulate != null:
		_world_modulate.color = _base_archetype_tint * GameState.get_daylight_tint()
	var is_night: bool = (GameState.current_time_minutes >= 19 * 60 + 30)
	var l_tex: Texture2D = _lamp_night_tex if is_night else _lamp_day_tex
	if l_tex != null:
		for ls in _lamp_sprites:
			if is_instance_valid(ls):
				ls.texture = l_tex
	for pl in _lamp_lights:
		if is_instance_valid(pl):
			pl.enabled = is_night
	for dl in _door_lights:
		if is_instance_valid(dl):
			dl.enabled = is_night
	for gl in _lamp_glows:
		if is_instance_valid(gl):
			gl.visible = is_night
	for ng in _night_neon_glows:
		if is_instance_valid(ng):
			ng.visible = is_night
	TownZoneSpawner.sync_night_prop_lights(self, is_night)
	if _weather_overlay != null:
		_weather_overlay.update_time_of_day(GameState.current_time_minutes)
	if _world_shadow != null:
		_world_shadow.update_sun(GameState.current_time_minutes)

func _on_day_advanced(_td: int, _w: int, _d: int) -> void:
	_today_weather = GameState.get_today_weather()
	_configure_weather()
	_refresh_hud()
	_sync_daylight_color()

func _on_time_changed(m: int) -> void:
	_refresh_hud()
	_sync_daylight_color()
	MusicManager.play_town_for_time(m)

func _on_passed_out_at_night() -> void:
	if not is_inside_tree():
		return
	GameState.last_pass_out_location = GameState.current_zone_id
	player.controls_locked = true
	sleep_overlay.trigger_sleep(true)

func _on_sleep_finished(summary_msg: String) -> void:
	player.controls_locked = false
	var primary_home: StringName = GameState.get_primary_home_id()
	GameState.current_interior_id = primary_home
	GameState.current_zone_id = GameState.get_zone_for_building(primary_home)
	GameState.last_match_summary = summary_msg
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "eyelids", 0.28)

func _on_crisis_finished(summary_text: String) -> void:
	player.controls_locked = false
	_refresh_hud()
	if not summary_text.is_empty():
		_show_toast(summary_text, Color(1.0, 0.85, 0.45, 1.0))

func _build_zone_buildings_and_doors() -> void:
	TownZoneSpawner.build_zone_buildings_and_doors(self)

func _spawn_living_zone_props() -> void:
	TownZoneSpawner.spawn_living_zone_props(self)

func _spawn_exit_signposts() -> void:
	TownZoneSpawner.spawn_exit_signposts(self)

func _spawn_zone_animals() -> void:
	TownZoneSpawner.spawn_zone_animals(self)

func _spawn_zone_npcs() -> void:
	TownZoneSpawner.spawn_zone_npcs(self)

func _spawn_zone_civilians() -> void:
	TownZoneSpawner.spawn_zone_civilians(self)

func _setup_waterfront_alley_ambush() -> void:
	TownZoneSpawner.setup_waterfront_alley_ambush(self)

func _clear_alley_previews() -> void:
	for nd in _alley_preview_nodes:
		if is_instance_valid(nd):
			nd.queue_free()
	_alley_preview_nodes.clear()

func _trigger_alley_mini_cutscene() -> void:
	if _alley_event_data.is_empty() or _alley_event_triggered:
		return
	_alley_event_triggered = true
	var ev_copy: Dictionary = _alley_event_data.duplicate(true)
	_alley_event_data = {}
	_clear_alley_previews()
	player.controls_locked = true
	var ctx: Dictionary = get_cutscene_context()
	ctx["origin"] = Vector2(-214.0, -28.0)
	CutsceneDirector.play_street_event_cutscene(ev_copy, null, ctx)

func _setup_water_reflection() -> void:
	if _water_reflection != null and is_instance_valid(_water_reflection):
		_water_reflection.queue_free()
	_water_reflection = null
	if not tilemap_builder.has_water():
		return
	_water_reflection = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_water_reflection.z_as_relative = false
	_water_reflection.z_index = -9
	_water_reflection.scale = Vector2(1.0, -0.82)
	_water_reflection.visible = false
	add_child(_water_reflection)
	if GameState.player_appearance != null:
		_water_reflection.apply_appearance(GameState.player_appearance)
	if _water_reflection.shadow_sprite != null:
		_water_reflection.shadow_sprite.visible = false
	if ResourceLoader.exists(WATER_REFLECT_SHADER):
		var sh: Shader = load(WATER_REFLECT_SHADER) as Shader
		var mat := ShaderMaterial.new()
		mat.shader = sh
		for sp in [
			_water_reflection.body_sprite,
			_water_reflection.shoes_sprite,
			_water_reflection.bottom_sprite,
			_water_reflection.top_sprite,
			_water_reflection.beard_sprite,
			_water_reflection.hair_sprite,
			_water_reflection.accessory_sprite
		]:
			if sp != null:
				sp.material = mat
	else:
		_water_reflection.modulate = Color(0.68, 0.86, 1.0, 0.28)

func _sync_zone_ambience() -> void:
	if _today_weather == "rain":
		SoundFX.set_ambience(&"rain", -15.5)
	elif _today_weather == "windy":
		SoundFX.set_ambience(&"wind", -16.5)
	elif tilemap_builder.has_water():
		SoundFX.set_ambience(&"wind", -20.5)
	else:
		SoundFX.stop_ambience()

func _place_building(
	bid: StringName,
	_title: String,
	tex_path: String,
	center_pos: Vector2,
	col_size: Vector2,
	door_pos: Vector2,
	spawn_pos: Vector2,
	prompt_text: String
) -> void:
	var tex: Texture2D = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
	var bw: float = float(tex.get_width()) if tex != null else col_size.x + 8.0
	var bh: float = float(tex.get_height()) if tex != null else col_size.y + 8.0
	var base_pos := Vector2(center_pos.x, center_pos.y + bh * 0.5)

	var body := StaticBody2D.new()
	body.name = "Bldg_" + String(bid)
	body.position = base_pos

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.offset = Vector2(0.0, -bh * 0.5)
	body.add_child(spr)

	var col := CollisionShape2D.new()
	var rect_sh := RectangleShape2D.new()
	rect_sh.size = col_size
	col.shape = rect_sh
	col.position = Vector2(0.0, -bh * 0.5)
	body.add_child(col)

	buildings_root.add_child(body)
	if _world_shadow != null:
		_world_shadow.add_building(base_pos, bw, bh)

	# İnce doğal kapı paspası (prototip sarı kutu yerine)
	var door_cue := ColorRect.new()
	door_cue.position = door_pos - Vector2(7.0, 2.0)
	door_cue.size = Vector2(14.0, 5.0)
	door_cue.color = Color(0.32, 0.24, 0.18, 0.45)
	door_cue.z_as_relative = false
	door_cue.z_index = -3
	buildings_root.add_child(door_cue)

	_register_zone(bid, door_pos, 26.0, prompt_text)
	_door_spawn_points[bid] = spawn_pos

func _place_player_at_spawn() -> void:
	var sp: StringName = GameState.pending_town_spawn
	if _door_spawn_points.has(sp):
		player.global_position = _door_spawn_points[sp] as Vector2
	elif _door_spawn_points.has(&"home"):
		player.global_position = _door_spawn_points[&"home"] as Vector2
	elif not _door_spawn_points.is_empty():
		var first_k: Variant = _door_spawn_points.keys()[0]
		player.global_position = _door_spawn_points[first_k] as Vector2
	else:
		player.global_position = Vector2(0.0, 56.0)
	GameState.pending_town_spawn = &"home"
	player.reset_physics_interpolation()

func _ensure_marker_textures() -> void:
	if _marker_quest_tex == null and ResourceLoader.exists(MARKER_QUEST_PATH):
		_marker_quest_tex = load(MARKER_QUEST_PATH) as Texture2D

func _create_world_marker(tex: Texture2D, world_pos: Vector2, z_idx: int) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.position = world_pos
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_as_relative = false
	spr.z_index = z_idx
	spr.visible = false
	if tex != null:
		spr.texture = tex
		spr.hframes = 2 if tex.get_width() >= tex.get_height() * 2 else 1
		spr.frame = 0
	return spr

func _register_zone(zone_id: StringName, pos: Vector2, radius: float, label_text: String) -> void:
	_ensure_marker_textures()
	var is_bus: bool = (zone_id == &"bus_stop")
	# Otobus duraginda on-profil sari otobus rozeti yerine standart altin [!] durak catisi ustunde konumlanir
	var badge_pos: Vector2 = pos + Vector2(-20.0, -51.0) if is_bus else (pos + Vector2(0.0, -20.0))
	var badge: Sprite2D = _create_world_marker(_marker_quest_tex, badge_pos, 13)
	add_child(badge)

	_zone_markers[zone_id] = {
		"pos": pos,
		"radius": radius,
		"label": label_text,
		"badge": badge,
		"badge_base_y": badge.position.y
	}

func _process(delta: float) -> void:
	_badge_anim_t += delta
	var bob_off: float = sin(_badge_anim_t * 3.8) * 1.2
	var frame_tick: int = int(_badge_anim_t * 2.6)
	for zid in _zone_markers.keys():
		var zd: Dictionary = _zone_markers[zid]
		var b_spr: Sprite2D = zd["badge"] as Sprite2D
		if b_spr != null and b_spr.visible:
			b_spr.position.y = float(zd.get("badge_base_y", b_spr.position.y)) + bob_off
			if b_spr.hframes > 1:
				b_spr.frame = frame_tick % b_spr.hframes
	for eb in _exit_badges:
		var e_spr: Sprite2D = eb["badge"] as Sprite2D
		if e_spr != null and e_spr.visible:
			e_spr.position.y = float(eb.get("base_y", e_spr.position.y)) + bob_off
			if e_spr.hframes > 1:
				e_spr.frame = frame_tick % e_spr.hframes
	if _fountain_sprite != null and not _fountain_frames.is_empty():
		_fountain_t += delta
		_fountain_sprite.texture = _fountain_frames[int(_fountain_t * 5.0) % _fountain_frames.size()]
	if _weather_icon_atlas != null and _weather_icon_frames > 1:
		_weather_icon_t += delta
		var wx_frame: int = int(_weather_icon_t * 6.5) % _weather_icon_frames
		if wx_frame != _weather_icon_frame_idx:
			_weather_icon_frame_idx = wx_frame
			_weather_icon_atlas.region = Rect2(
				float(wx_frame * _weather_icon_frame_size.x),
				0.0,
				float(_weather_icon_frame_size.x),
				float(_weather_icon_frame_size.y)
			)
	TownZoneSpawner.update_living_props(self, delta)
	if _water_reflection != null and is_instance_valid(_water_reflection):
		var found_ref: bool = false
		var best_ref_pos: Vector2 = player.global_position + Vector2(0.0, 14.0)
		var probe_offsets: Array[Vector2] = [
			Vector2(0.0, 14.0),
			Vector2(0.0, 22.0),
			Vector2(-14.0, 12.0),
			Vector2(14.0, 12.0),
			Vector2(-18.0, 16.0),
			Vector2(18.0, 16.0)
		]
		for off in probe_offsets:
			var cand: Vector2 = player.global_position + off
			if tilemap_builder.is_water_at(cand):
				best_ref_pos = cand
				found_ref = true
				break
		if found_ref:
			_water_reflection.visible = true
			_water_reflection.global_position = best_ref_pos
			_water_reflection.update_locomotion(player.velocity, player.facing_dir, delta, 0.0)
		else:
			_water_reflection.visible = false
	if GameState.current_time_minutes >= 19 * 60 + 30 and not _lamp_lights.is_empty():
		_lamp_pulse_t += delta
		var e: float = 0.84 + sin(_lamp_pulse_t * 2.2) * 0.035
		for pl in _lamp_lights:
			if is_instance_valid(pl):
				pl.energy = e
		for i in range(_night_neon_glows.size()):
			var ng: Sprite2D = _night_neon_glows[i]
			if is_instance_valid(ng):
				var phase: float = float(i) * 1.65
				ng.modulate.a = 0.25 + 0.09 * sin(_lamp_pulse_t * 2.8 + phase)

	GameState.tick_clock(delta, player.controls_locked or _zone_transitioning or CutsceneDirector.is_playing())
	if player.controls_locked or _zone_transitioning or CutsceneDirector.is_playing():
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()
		return

	if _zone_exit_cooldown > 0.0:
		_zone_exit_cooldown = maxf(_zone_exit_cooldown - delta, 0.0)
	else:
		_check_zone_exit_triggers()

	if _ambient_bark_global_cd > 0.0:
		_ambient_bark_global_cd = maxf(_ambient_bark_global_cd - delta, 0.0)

	_scan_nearest_interaction()
	_update_civilian_proximity_barks()
	_update_alley_ambush(delta)

func _update_alley_ambush(delta: float) -> void:
	if _alley_event_data.is_empty() or _alley_event_triggered:
		return
	_alley_emote_t -= delta
	if _alley_emote_t <= 0.0 and not _alley_preview_nodes.is_empty():
		_alley_emote_t = 4.6
		var target_nd: Node2D = _alley_preview_nodes[randi() % _alley_preview_nodes.size()]
		if is_instance_valid(target_nd):
			EmoteBubble.spawn_on(target_nd, "heart", 1.1)
	if player.global_position.distance_to(Vector2(-214.0, -28.0)) <= 36.0:
		_trigger_alley_mini_cutscene()

func _update_civilian_proximity_barks() -> void:
	if _ambient_bark_global_cd > 0.0 or _spawned_civilians.is_empty():
		return
	var chosen: TownCivilian = null
	var best_d: float = 58.0
	for civ in _spawned_civilians:
		if not is_instance_valid(civ) or not civ.can_show_bark():
			continue
		var d: float = player.global_position.distance_to(civ.global_position)
		if d > 58.0:
			continue
		if civ.has_special_event():
			chosen = civ
			break
		if d < best_d:
			best_d = d
			chosen = civ

	if chosen == null or chosen.npc_profile == null:
		return

	var line: String = ""
	if chosen.has_quest_hook:
		line = "Hey, bir saniye bakabilir misin?"
	elif not chosen.street_event.is_empty():
		line = UniverseDB.format_bot_text(str(chosen.street_event.get("bark_hook", "Hey, bir dakika!")), chosen.npc_profile)
	else:
		# Her geciste degil, yalnizca ara sira (~%22) dogal bir laf atsin; sessiz kalirsa bir sure bekle
		if randf() > 0.22:
			chosen.snooze_bark(18.0)
			return
		var live_ctx: Dictionary = UniverseDB.build_live_world_context(_today_weather)
		line = UniverseDB.pick_street_bark(chosen.npc_profile, live_ctx)

	if not line.is_empty():
		chosen.show_bark(line, 4.8, 26.0)
		_ambient_bark_global_cd = 8.0

func _check_zone_exit_triggers() -> void:
	for ex in _zone_exits:
		var er: Rect2 = ex["rect"] as Rect2
		if er.has_point(player.global_position):
			_zone_transitioning = true
			player.controls_locked = true
			GameState.current_zone_id = ex["target_zone"] as StringName
			GameState.pending_town_spawn = ex["target_entry"] as StringName
			SceneTransition.reload_scene("dither_fade", 0.16)
			return

func _scan_nearest_interaction() -> void:
	_active_target_type = &""
	_active_zone_id = &""
	_active_npc = null
	_active_civilian = null
	_active_animal = null
	var best_dist: float = 9999.0

	for npc_node in _spawned_npcs:
		var d: float = player.global_position.distance_to(npc_node.global_position)
		if d <= 26.0 and d < best_dist:
			best_dist = d
			_active_target_type = &"npc"
			_active_npc = npc_node
			_active_civilian = null
			_active_animal = null

	for civ in _spawned_civilians:
		if not is_instance_valid(civ) or civ.npc_profile == null:
			continue
		var d: float = player.global_position.distance_to(civ.global_position)
		if d <= 25.0 and d < best_dist:
			best_dist = d
			_active_target_type = &"civilian"
			_active_civilian = civ
			_active_npc = null
			_active_animal = null

	for animal in _spawned_animals:
		if not animal.can_pet:
			continue
		var d: float = player.global_position.distance_to(animal.global_position)
		if d <= 24.0 and d < best_dist:
			best_dist = d
			_active_target_type = &"animal"
			_active_animal = animal
			_active_npc = null
			_active_civilian = null

	for zid in _zone_markers.keys():
		var zd: Dictionary = _zone_markers[zid]
		var d: float = player.global_position.distance_to(zd["pos"] as Vector2)
		if d <= float(zd["radius"]) and d < best_dist:
			best_dist = d
			_active_target_type = &"zone"
			_active_zone_id = zid as StringName
			_active_npc = null
			_active_civilian = null
			_active_animal = null

	if _active_target_type == &"npc" and _active_npc != null:
		prompt_label.visible = true
		prompt_label.text = "[E] Konus: %s" % _active_npc.npc_profile.full_name
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_npc.global_position + Vector2(0.0, -24.0))
	elif _active_target_type == &"civilian" and _active_civilian != null:
		prompt_label.visible = true
		var civ_p: NPCProfile = _active_civilian.npc_profile
		if _active_civilian.has_quest_hook:
			prompt_label.text = "[E] Hikaye: %s [!]" % civ_p.full_name
		elif not _active_civilian.street_event.is_empty():
			prompt_label.text = "[E] Olay: %s [?]" % civ_p.full_name
		else:
			prompt_label.text = "[E] Konus: %s (%s)" % [civ_p.full_name, UniverseDB.get_tag_label("role", civ_p.role)]
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_civilian.global_position + Vector2(0.0, -24.0))
	elif _active_target_type == &"animal" and _active_animal != null:
		prompt_label.visible = true
		prompt_label.text = "[E] Sev: %s" % _active_animal.pet_name
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_animal.global_position + Vector2(0.0, -16.0))
	elif _active_target_type == &"zone":
		prompt_label.visible = true
		var zd: Dictionary = _zone_markers[_active_zone_id]
		var extra: String = ""
		if _zone_has_quest_trigger(_active_zone_id):
			extra = "  [!] HIKAYE!"
		elif _active_zone_id == &"bus_stop" and (QuestDirector.has_available_trigger_at("training_ground_exit") or QuestDirector.has_available_trigger_at("training_ground_nephew") or QuestDirector.has_available_trigger_at("locker_room_pre_match")):
			extra = "  [!] DURAKTA OLAY VAR!"
		prompt_label.text = str(zd["label"]) + extra
		if _interact_bubble != null:
			_interact_bubble.show_at((zd["pos"] as Vector2) + Vector2(0.0, -18.0))
	else:
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()

func _zone_has_quest_trigger(zid: StringName) -> bool:
	if GameState.has_active_training_clash_at(zid):
		return true
	match zid:
		&"home": return QuestDirector.has_available_trigger_at("home_pc_messages") or QuestDirector.has_available_trigger_at("home_interior")
		&"home_apt", &"home_garden", &"home_villa": return QuestDirector.has_available_trigger_at("home_interior")
		&"gol_cafe": return QuestDirector.has_available_trigger_at("cafe_interior")
		&"corner_cafe": return QuestDirector.has_available_trigger_at("corner_cafe") or QuestDirector.has_available_trigger_at("cafe_card_table")
		&"friend_home_1": return QuestDirector.has_available_trigger_at("student_flat") or QuestDirector.has_available_trigger_at("friend_home_1")
		&"nightclub": return QuestDirector.has_available_trigger_at("nightclub_interior")
		_: return QuestDirector.has_available_trigger_at(String(zid))

func _region_has_active_event(region_id: StringName) -> bool:
	match region_id:
		&"residential":
			return _zone_has_quest_trigger(&"home") or _zone_has_quest_trigger(&"home_apt") or _zone_has_quest_trigger(&"home_garden") or _zone_has_quest_trigger(&"friend_home_1") or _zone_has_quest_trigger(&"friend_home_2")
		&"north_avenue":
			return _zone_has_quest_trigger(&"real_estate") or _zone_has_quest_trigger(&"bistro_cafe") or _zone_has_quest_trigger(&"home_villa") or _zone_has_quest_trigger(&"friend_home_3") or _zone_has_quest_trigger(&"friend_home_4")
		&"square":
			return _zone_has_quest_trigger(&"press_center") or _zone_has_quest_trigger(&"sport_shop") or _zone_has_quest_trigger(&"corner_cafe") or _zone_has_quest_trigger(&"hospital")
		&"club_campus":
			return (
				_zone_has_quest_trigger(&"clubhouse")
				or _zone_has_quest_trigger(&"halisaha_arena")
				or QuestDirector.has_available_trigger_at("training_ground_exit")
				or QuestDirector.has_available_trigger_at("training_ground_nephew")
				or QuestDirector.has_available_trigger_at("locker_room_pre_match")
				or GameState.is_match_day()
				or (GameState.is_training_day() and not GameState.trained_today)
			)
		&"waterfront":
			return _zone_has_quest_trigger(&"gol_cafe") or _zone_has_quest_trigger(&"nightclub") or _zone_has_quest_trigger(&"cafe_back_alley") or QuestDirector.has_available_trigger_at("waterfront_baba") or QuestDirector.has_available_trigger_at("waterfront_barista") or QuestDirector.has_available_trigger_at("waterfront_old_friend") or QuestDirector.has_available_trigger_at("waterfront_uk") or QuestDirector.has_available_trigger_at("waterfront_walk") or QuestDirector.has_available_trigger_at("waterfront_wallet")
		_:
			return false

func _unhandled_input(event: InputEvent) -> void:
	if player.controls_locked or _zone_transitioning or CutsceneDirector.is_playing():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo() and not ke.ctrl_pressed:
			if ke.physical_keycode == KEY_M or ke.physical_keycode == KEY_TAB:
				if get_viewport().gui_get_focus_owner() is LineEdit:
					return
				if _map_modal != null:
					get_viewport().set_input_as_handled()
					player.controls_locked = true
					_map_modal.open_map(GameState.current_zone_id, player.global_position, &"")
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
		if _active_target_type == &"npc" and _active_npc != null:
			player.controls_locked = true
			if _active_npc.npc_profile.id == &"father_main" and QuestDirector.has_available_trigger_at("waterfront_baba"):
				var b_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_baba", false)
				if not b_pkt.is_empty():
					_active_npc.set_quest_badge_visible(false)
					call_deferred("_start_cutscene", b_pkt)
					return
			if _active_npc.npc_profile.id == &"old_friend_temp" and QuestDirector.has_available_trigger_at("waterfront_old_friend"):
				var of_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_old_friend", false)
				if not of_pkt.is_empty():
					_active_npc.set_quest_badge_visible(false)
					call_deferred("_start_cutscene", of_pkt)
					return
			if _active_npc.npc_profile.id == &"eng_lover_temp" and QuestDirector.has_available_trigger_at("waterfront_uk"):
				var uk_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_uk", false)
				if not uk_pkt.is_empty():
					_active_npc.set_quest_badge_visible(false)
					call_deferred("_start_cutscene", uk_pkt)
					return
			if _active_npc.npc_profile.id == &"barista_main" and QuestDirector.has_available_trigger_at("waterfront_barista"):
				var ba_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_barista", false)
				if not ba_pkt.is_empty():
					_active_npc.set_quest_badge_visible(false)
					call_deferred("_start_cutscene", ba_pkt)
					return
			dialogue_box.open_daily_chat(_active_npc.npc_profile)
		elif _active_target_type == &"civilian" and _active_civilian != null:
			_interact_with_civilian(_active_civilian)
		elif _active_target_type == &"animal" and _active_animal != null:
			SoundFX.play_confirm()
			var react: String = _active_animal.pet_reaction()
			if not GameState.petted_animal_today:
				GameState.petted_animal_today = true
				GameState.modify_stamina(3.0)
				react += " (+3 Stamina)"
			_show_toast(react, Color(1.0, 0.92, 0.55, 1.0))
		elif _active_target_type == &"zone":
			_interact_with_zone(_active_zone_id)

func _interact_with_zone(zone_id: StringName) -> void:
	if zone_id == &"bus_stop":
		_open_bus_modal()
		return

	if zone_id == &"waterfront_wallet":
		var w_pkt: Dictionary = QuestDirector.check_location_trigger("waterfront_wallet", false)
		if _wallet_pickup_node != null and is_instance_valid(_wallet_pickup_node):
			_wallet_pickup_node.queue_free()
			_wallet_pickup_node = null
		if _zone_markers.has(&"waterfront_wallet"):
			var zd_w: Dictionary = _zone_markers[&"waterfront_wallet"] as Dictionary
			var b_w: Sprite2D = zd_w.get("badge") as Sprite2D
			if b_w != null and is_instance_valid(b_w):
				b_w.queue_free()
			_zone_markers.erase(&"waterfront_wallet")
		if not w_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", w_pkt)
		return

	if zone_id == &"cafe_back_alley":
		if GameState.current_time_minutes < 18 * 60:
			_show_toast("Arka sokak gunduz sessiz ve bombos... Aksam 18:00'den sonra tekrar ugra.", Color(0.75, 0.82, 0.92, 1.0))
			return
		var quest_pkt: Dictionary = QuestDirector.check_location_trigger("cafe_back_alley", false)
		if not quest_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", quest_pkt)
			return
		if not _alley_event_data.is_empty() and not _alley_event_triggered:
			_trigger_alley_mini_cutscene()
			return
		_show_toast("Arka sokak sessiz ve los... Su an kimse yok.", Color(0.75, 0.82, 0.9, 1.0))
		return

	if zone_id == &"nightclub":
		if GameState.current_time_minutes < 20 * 60:
			SoundFX.play_error()
			_show_toast("Neon Club yalnizca geceleri (20:00 - 02:00) aciktir!", Color(1.0, 0.62, 0.82, 1.0))
			return
		if not GameState.has_item(&"club_vip_card") and not GameState.club_entry_paid_today:
			if GameState.cash < 120:
				SoundFX.play_error()
				_show_toast("Kulup giris ucreti 120 TL! (Duzenli giris icin Magazadan VIP Kulup Karti alabilirsin)", Color(1.0, 0.45, 0.38, 1.0))
				return
			GameState.modify_cash(-120)
			GameState.club_entry_paid_today = true
			SoundFX.play_cash()
			_refresh_hud()
		SoundFX.play_door()
		GameState.current_interior_id = &"nightclub"
		SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)
		return

	if zone_id == &"side_job_harbor" or zone_id == &"side_job_shop":
		_run_side_job_shift(zone_id)
		return

	if zone_id == &"home":
		SoundFX.play_door()
		GameState.current_interior_id = &"home"
		SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)
		return

	if zone_id == &"home_apt":
		if not GameState.has_item(&"home_upgrade_1"):
			SoundFX.play_error()
			_show_toast("SATILIK: Modern 2+1 Daire (4.500 TL) — Kuzey Bulvari'ndaki Emlak Ofisi'nden satin alabilirsin!", Color(1.0, 0.88, 0.42, 1.0))
			return
		SoundFX.play_door()
		GameState.current_interior_id = &"home_apt"
		SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)
		return

	if zone_id == &"home_garden":
		if not GameState.has_item(&"home_upgrade_garden"):
			SoundFX.play_error()
			_show_toast("SATILIK: Bahceli Mustakil Ev (7.800 TL) — Kuzey Bulvari'ndaki Emlak Ofisi'nden satin alabilirsin!", Color(1.0, 0.88, 0.42, 1.0))
			return
		SoundFX.play_door()
		GameState.current_interior_id = &"home_garden"
		SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)
		return

	if zone_id == &"home_villa":
		if not GameState.has_item(&"home_upgrade_2"):
			SoundFX.play_error()
			_show_toast("SATILIK: Luks Futbolcu Villasi (12.500 TL) — Emlak Ofisi'nden satin alabilirsin!", Color(1.0, 0.88, 0.42, 1.0))
			return
		SoundFX.play_door()
		GameState.current_interior_id = &"home_villa"
		SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)
		return

	if zone_id == &"friend_home_1" or zone_id == &"friend_home_2" or zone_id == &"friend_home_3" or zone_id == &"friend_home_4":
		_knock_and_enter_friend_home(zone_id)
		return

	var has_story: bool = _zone_has_quest_trigger(zone_id)
	if not has_story and zone_id != &"real_estate" and zone_id != &"hospital":
		if GameState.is_match_day() and not GameState.match_played_today:
			_show_toast("Bugun MAC GUNU! Dogudaki Kulup Duragi'ndan Stadyuma gitmelisin!", Color(1.0, 0.82, 0.32, 1.0))
			return

	SoundFX.play_door()
	GameState.current_interior_id = zone_id
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)

func _run_side_job_shift(zone_id: StringName) -> void:
	var job_id: StringName = &"harbor_crates" if zone_id == &"side_job_harbor" else &"shop_stock"
	var chk: Dictionary = GameState.validate_side_job_start(job_id)
	if not bool(chk.get("ok", false)):
		SoundFX.play_error()
		_show_toast(str(chk.get("message", "Vardiya baslatilamadi.")), chk.get("color", Color(1.0, 0.78, 0.36, 1.0)) as Color)
		return
	_active_side_job_zone = zone_id
	player.controls_locked = true
	if _side_job_modal != null:
		_side_job_modal.start_job(job_id)

func _on_side_job_minigame_finished(job_id: StringName, performance_ratio: float, score: int, max_score: int) -> void:
	var is_harbor: bool = (job_id == &"harbor_crates")
	var res: Dictionary = GameState.complete_side_job_shift(job_id, performance_ratio, score, max_score)
	SoundFX.play_cash()
	player.controls_locked = false
	_refresh_hud()
	_show_toast(str(res.get("message", "Vardiya tamamlandi!")), Color(0.55, 1.0, 0.68, 1.0))
	if bool(res.get("spotted", false)) and not GameState.has_flag("se_done_sidejob_day_%d" % GameState.total_days):
		_trigger_side_job_micro_event(is_harbor)

func _trigger_side_job_micro_event(is_harbor: bool) -> void:
	var seed_v: int = GameState.total_days * 97 + (11 if is_harbor else 29)
	var bot_p: NPCProfile = UniverseDB.create_procedural_bot_profile(seed_v, &"fan" if is_harbor else &"local")
	var micro_ev: Dictionary = {
		"id": "sidejob_day_%d" % GameState.total_days,
		"title": "Vardiya Cikisi Karsilasma",
		"intro_lines": [
			{
				"speaker": "bot",
				"mood": "sasirmis",
				"text": "Bir dakika... Sen %s'daki futbolcu {player} degil misin? Burada kasa mi tasiyorsun?" % GameState.current_club_name if is_harbor else "Hey, sen bizim takimin topcusu {player} degil misin? Depoda koli mi diziyorsun?"
			}
		],
		"choices": [
			{
				"label": "\"Ekmek parasi abi, gocunmam. Istersen fotograf cekinelim.\"",
				"mood": "mutlu",
				"effects": { "fan_reputation_delta": 4, "media_reputation_delta": -1, "stress_delta": -3 },
				"outcome_text": "Taraftar gulumseyip omzuna vurdu: 'Helal olsun, halkin icinden cocuksun!' Sosyal medyada samimi bir fotograf yayildi."
			},
			{
				"label": "Sapkayi indirip hizlica uzaklas: \"Yanlis benzettin.\"",
				"mood": "dusunuyor",
				"effects": { "stress_delta": 5, "media_reputation_delta": 1 },
				"outcome_text": "Arkani donup hizlica uzaklastin. Kimse fotograf cekemedi ama icinde garip bir sikisma kaldi."
			}
		]
	}
	player.controls_locked = true
	dialogue_box.open_street_event(bot_p, micro_ev)

func _trigger_echo_mvp_fan_encounter() -> void:
	if not is_inside_tree() or GameState.echo_fan_encounter_done or player.controls_locked:
		return
	GameState.echo_fan_encounter_done = true
	var seed_v: int = GameState.total_days * 131 + 7
	var fan_p: NPCProfile = UniverseDB.create_procedural_bot_profile(seed_v, &"fan")
	var mvp_ev: Dictionary = {
		"id": "echo_mvp_fan_%d" % GameState.total_days,
		"title": "Yanki Gunu — Macin Adami Coskusu!",
		"intro_lines": [
			{
				"speaker": "bot",
				"mood": "mutlu",
				"text": "ABI!! Dunku macta MACIN ADAMI oldun, inanilmazdin {player}! Formami imzalayip hizli bir selfie cekilebilir miyiz?"
			}
		],
		"choices": [
			{
				"label": "Gulumse, formayi imzala ve fotograf cekin!",
				"mood": "mutlu",
				"effects": {
					"fan_reputation_delta": 5,
					"media_reputation_delta": 3,
					"stress_delta": -6,
					"flags_add": ["echo_mvp_fan_signed"],
					"pc_social": {
						"author": "@KasabaTribunu",
						"tag": "#Yildizimiz",
						"text": "Dunku macin yildizi {player} Pazartesi sokakta taraftarlarla tek tek fotograf cekildi! Kasaba onu cok seviyor."
					}
				},
				"outcome_text": "Genc taraftar mutluluktan havalara uctu! Kasaba sokaklarinda alkislar arasinda yurumeye devam ettin."
			},
			{
				"label": "Kulakligi gosterip odakli kal: \"Tesekkurler ama onumuzdeki maca odaklaniyorum.\"",
				"mood": "sakin",
				"effects": {
					"sharpness_delta": 3,
					"fan_reputation_delta": -2,
					"stress_delta": -1
				},
				"outcome_text": "Basini sallayip hizlica uzaklastin. Sogukkanli profesyonelligin seni bir sonraki maca kilitledi."
			}
		]
	}
	player.controls_locked = true
	dialogue_box.open_street_event(fan_p, mvp_ev)

func _knock_and_enter_friend_home(home_id: StringName) -> void:
	player.controls_locked = true
	if _interact_bubble != null:
		_interact_bubble.hide_bubble()
	prompt_label.visible = false
	SoundFX.play_knock()
	_show_toast("*Tak, tak, tak...*", Color(0.95, 0.90, 0.72, 1.0))
	await get_tree().create_timer(0.58).timeout
	if not is_inside_tree():
		return
	var host_id: StringName = &"mate_nightlife"
	if home_id == &"friend_home_2":
		host_id = &"capt_main"
	elif home_id == &"friend_home_3":
		host_id = &"mate_striker"
	elif home_id == &"friend_home_4":
		host_id = &"mate_mid"
	var host_npc: NPCProfile = UniverseDB.find_npc_by_id(host_id)
	var host_name: String = host_npc.full_name if host_npc != null else "Arkadasin"
	if home_id == &"friend_home_1" and QuestDirector.has_available_trigger_at("student_flat"):
		var eng_n: String = QuestDirector.get_cast_var("sq_ufak_kacamak_01", "eng_lover_name", "Muhendis")
		_show_toast("%s: \"Abi hos geldin, kapi acik, cay demleniyor!\"" % eng_n, Color(0.55, 0.96, 0.78, 1.0))
	else:
		_show_toast("%s: \"Gel dostum, kapi acik!\"" % host_name, Color(0.55, 0.96, 0.78, 1.0))
	SoundFX.play_door()
	await get_tree().create_timer(0.28).timeout
	if not is_inside_tree():
		return
	GameState.current_interior_id = home_id
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "doors_horizontal", 0.22)

func _open_bus_modal() -> void:
	player.controls_locked = true
	var has_tr_quest: bool = QuestDirector.has_available_trigger_at("training_ground_exit") or QuestDirector.has_available_trigger_at("training_ground_nephew")
	var tr_badge: String = " [!]" if has_tr_quest else ""
	var st_badge: String = " [!]" if (QuestDirector.has_available_trigger_at("locker_room_pre_match") or (GameState.is_match_day() and not GameState.match_played_today)) else ""

	if GameState.is_training_day():
		if GameState.is_injured():
			bus_training_btn.disabled = not has_tr_quest
			bus_training_btn.text = "Antrenman Tesisleri (SAKATSIN: %d Gun — Idman Kapali)%s" % [GameState.injured_days_left, tr_badge]
		else:
			bus_training_btn.disabled = false
			bus_training_btn.text = ("Antrenman Tesisleri (Idman Tamamlandi — Poligon Acik)%s" if GameState.trained_today else "Kulup Antrenman Tesisleri (Bugun Idman Gunu!)%s") % tr_badge
		bus_stadium_btn.disabled = true
		bus_stadium_btn.text = "Stadyum (Yalnizca Pazar — Mac Gunu)"
	elif GameState.is_match_day():
		bus_training_btn.disabled = not has_tr_quest
		bus_training_btn.text = ("Antrenman Tesisleri (Hikaye Olayi!) [!]") if has_tr_quest else "Antrenman Tesisleri (Bugun Mac Gunu!)"
		if GameState.match_played_today:
			bus_stadium_btn.disabled = true
			bus_stadium_btn.text = "Stadyum (Bugunun Maci Tamamlandi)"
		elif GameState.is_suspended():
			bus_stadium_btn.disabled = false
			bus_stadium_btn.text = "Stadyum (KADRO DISI: %d Mac — Tribunden Izle)" % GameState.suspended_matches_left
		elif GameState.is_injured():
			bus_stadium_btn.disabled = false
			bus_stadium_btn.text = "Stadyum (SAKATSIN: %d Gun — Maci Tribunden Izle)" % GameState.injured_days_left
		else:
			bus_stadium_btn.disabled = false
			bus_stadium_btn.text = "Stadyum (Rakip: %s)%s" % [GameState.next_opponent_name, st_badge]
	else:
		if GameState.is_injured():
			bus_training_btn.disabled = not has_tr_quest
			bus_training_btn.text = ("Antrenman Tesisleri (Hikaye Olayi!) [!]") if has_tr_quest else ("Antrenman Tesisleri (SAKATSIN: %d Gun)" % GameState.injured_days_left)
		else:
			bus_training_btn.disabled = false
			bus_training_btn.text = "Antrenman Tesisleri (Bireysel Sut Poligonu)%s" % tr_badge
		var has_locker_quest: bool = QuestDirector.has_available_trigger_at("locker_room_pre_match")
		bus_stadium_btn.disabled = not has_locker_quest
		bus_stadium_btn.text = "Stadyum (Hikaye Olayi!) [!]" if has_locker_quest else "Stadyum (Yalnizca Pazar — Mac Gunu)"

	bus_modal.visible = true

func _on_bus_to_training() -> void:
	bus_modal.visible = false
	SceneTransition.change_scene(TRAINING_GROUND_PATH, "chevron_wipe", 0.24)

func _on_bus_to_stadium() -> void:
	bus_modal.visible = false
	if GameState.is_match_day() and GameState.is_suspended() and not GameState.match_played_today:
		var susp_msg: String = GameState.simulate_missed_match_while_suspended()
		player.controls_locked = false
		_refresh_hud()
		_refresh_zone_badges()
		_show_toast(susp_msg, Color(1.0, 0.48, 0.36, 1.0))
		if GameState.season_completed_pending:
			player.controls_locked = true
			GameState.evaluate_season_awards()
			if GameState.pending_season_gala:
				GameState.current_interior_id = &"press_center" if GameState.current_club_tier == "city" else &"clubhouse"
				SceneTransition.change_scene(INTERIOR_SCENE_PATH, "diamonds_diagonal", 0.30)
			else:
				season_end_modal.open_season_end()
		return
	if GameState.is_match_day() and GameState.is_injured() and not GameState.match_played_today:
		var sim_msg: String = GameState.simulate_missed_match_while_injured()
		player.controls_locked = false
		_refresh_hud()
		_refresh_zone_badges()
		_show_toast(sim_msg, Color(1.0, 0.78, 0.36, 1.0))
		if GameState.season_completed_pending:
			player.controls_locked = true
			GameState.evaluate_season_awards()
			if GameState.pending_season_gala:
				GameState.current_interior_id = &"press_center" if GameState.current_club_tier == "city" else &"clubhouse"
				SceneTransition.change_scene(INTERIOR_SCENE_PATH, "diamonds_diagonal", 0.30)
			else:
				season_end_modal.open_season_end()
		return
	SceneTransition.change_scene(LOCKER_ROOM_PATH, "diamonds_diagonal", 0.28)

func _on_bus_cancel() -> void:
	bus_modal.visible = false
	player.controls_locked = false

func _on_pc_quest_triggered(pkt: Dictionary) -> void:
	pc_modal.visible = false
	player.controls_locked = true
	call_deferred("_start_cutscene", pkt)

func _interact_with_civilian(civ: TownCivilian) -> void:
	if civ == null or civ.npc_profile == null:
		return
	_talking_civilian = civ
	_talking_civilian.set_talking(true, player.global_position)
	player.controls_locked = true

	if civ.has_quest_hook:
		var pkt: Dictionary = QuestDirector.check_location_trigger(
			"street_encounter",
			false,
			{ "bot_name": civ.npc_profile.full_name },
			civ.npc_profile
		)
		civ.clear_event_hook()
		if not pkt.is_empty():
			if (pkt.get("sequence", []) as Array).is_empty():
				dialogue_box.open_quest_packet(pkt)
			else:
				call_deferred("_start_cutscene", pkt)
			return
		dialogue_box.open_bot_chat(civ.npc_profile, _today_weather)
		return

	if not civ.street_event.is_empty():
		var ev_copy: Dictionary = civ.street_event.duplicate(true)
		civ.clear_event_hook()
		if not (ev_copy.get("mini_cutscene", []) as Array).is_empty():
			var ctx: Dictionary = get_cutscene_context()
			ctx["origin"] = civ.global_position
			ctx["bot_node"] = civ
			ctx["bot_visual"] = civ.get_visual()
			CutsceneDirector.play_street_event_cutscene(ev_copy, civ.npc_profile, ctx)
		else:
			dialogue_box.open_street_event(civ.npc_profile, ev_copy)
		return

	dialogue_box.open_bot_chat(civ.npc_profile, _today_weather)

func _on_dialogue_finished(transition_to_match: bool) -> void:
	if _talking_civilian != null and is_instance_valid(_talking_civilian):
		_talking_civilian.set_talking(false)
		_talking_civilian = null
	if not UniverseDB.can_spawn_daily_street_event():
		for civ in _spawned_civilians:
			if is_instance_valid(civ) and not civ.street_event.is_empty():
				civ.clear_event_hook()
		if not _alley_event_data.is_empty():
			_alley_event_data = {}
			_clear_alley_previews()
	player.controls_locked = false
	_refresh_hud()
	_refresh_zone_badges()
	if transition_to_match:
		if GameState.is_injured():
			SoundFX.play_error()
			_show_toast("Sakatsin (%d gun)! Doktor izni olmadan maca cikamazsin." % GameState.injured_days_left, Color(1.0, 0.42, 0.34, 1.0))
			return
		SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)

func _on_modal_closed() -> void:
	player.controls_locked = false
	_refresh_hud()
	_refresh_zone_badges()

func _on_season_end_negotiate() -> void:
	_pending_season_advance_after_neg = true
	negotiation_modal.open_negotiation()

func _on_season_end_continue() -> void:
	GameState.advance_to_next_season()
	player.controls_locked = false
	_refresh_hud()
	_refresh_zone_badges()
	_show_toast("SEZON %d BASLADI! Ilk rakip: %s" % [GameState.season, GameState.next_opponent_name], Color(0.45, 1.0, 0.65, 1.0))

func _on_negotiation_closed(did_transfer: bool) -> void:
	player.controls_locked = false
	if _pending_season_advance_after_neg:
		_pending_season_advance_after_neg = false
		GameState.advance_to_next_season()
		if did_transfer:
			var m_lbl: String = str(GameState.get_current_map_meta().get("short_label", ""))
			GameState.last_match_summary = "SEZON %d — TRANSFER: %s (%s • %s)!" % [GameState.season, GameState.current_club_name, GameState.current_country_code, m_lbl]
			SceneTransition.reload_scene("chevron_wipe", 0.28)
			return
		_refresh_hud()
		_refresh_zone_badges()
		_show_toast("SEZON %d BASLADI! (%s — Ilk rakip: %s)" % [GameState.season, GameState.current_club_name, GameState.next_opponent_name], Color(0.45, 1.0, 0.65, 1.0))
		return

	if did_transfer:
		var m_lbl2: String = str(GameState.get_current_map_meta().get("short_label", ""))
		GameState.last_match_summary = "FLAS TRANSFER! %s (%s • %s) — Yeni sehir & kadro hazir!" % [GameState.current_club_name, GameState.current_country_code, m_lbl2]
		SceneTransition.reload_scene("chevron_wipe", 0.28)
		return
	_refresh_hud()
	_refresh_zone_badges()

func _on_scheduled_event_delivered(_channel: String, title: String) -> void:
	SoundFX.play_notification()
	_show_toast("[PC BILDIRIM] %s" % title, Color(1.0, 0.9, 0.35, 1.0))

func _refresh_hud() -> void:
	var z_title: String = str(_zone_spec.get("zone_title", "KASABA"))
	hud_day_label.text = "[%s] %s | %s" % [GameState.get_time_string(), GameState.get_day_label(), z_title]
	hud_money_label.text = ("%d TL [BORC:%d]" % [GameState.cash, GameState.debt]) if GameState.debt > 0 else ("%d TL" % GameState.cash)
	hud_money_label.modulate = Color(1.0, 0.45, 0.38, 1.0) if GameState.debt > 0 else Color.WHITE
	var is_hangover: bool = (GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover"))
	var is_inj: bool = GameState.is_injured()
	var status_tag: String = ""
	if is_inj:
		status_tag += " [SAKAT:%dG]" % GameState.injured_days_left
	if GameState.is_suspended():
		status_tag += " [KADRO DISI:%dM]" % GameState.suspended_matches_left
	if GameState.excuse_caught_today:
		status_tag += " [YAKALANDIN!]"
	elif GameState.fake_sick_excuse_today:
		status_tag += " [HASTA BAHANE]"
	if is_hangover:
		status_tag += " [HANGOVER!]"
	var str_pct: int = roundi(GameState.stress)
	hud_stam_label.text = "%%%d | STR:%d%% | FRM:%s%s" % [roundi(GameState.current_stamina), str_pct, GameState.get_form_arrow(), status_tag]
	if is_inj or is_hangover or GameState.current_stamina < 40.0 or GameState.stress >= 70.0:
		hud_stam_label.modulate = Color(1.0, 0.38, 0.32, 1.0)
	elif GameState.stress >= 55.0:
		hud_stam_label.modulate = Color(1.0, 0.82, 0.36, 1.0)
	else:
		hud_stam_label.modulate = Color(0.4, 0.98, 0.52, 1.0)

	_sync_weather_hud_icon()

	if hud_status_icon != null:
		if is_inj and ResourceLoader.exists("res://assets/sprites/icons/status/debuff_injured.png"):
			hud_status_icon.texture = load("res://assets/sprites/icons/status/debuff_injured.png") as Texture2D
			hud_status_icon.visible = true
		elif is_hangover and ResourceLoader.exists("res://assets/sprites/icons/status/debuff_confusion.png"):
			hud_status_icon.texture = load("res://assets/sprites/icons/status/debuff_confusion.png") as Texture2D
			hud_status_icon.visible = true
		elif (GameState.manager_trust >= 80 or GameState.current_stamina >= 90.0) and ResourceLoader.exists("res://assets/sprites/icons/status/buff_inspired.png"):
			hud_status_icon.texture = load("res://assets/sprites/icons/status/buff_inspired.png") as Texture2D
			hud_status_icon.visible = true
		else:
			hud_status_icon.visible = false

	var q_hint: String = QuestDirector.get_active_quest_hint()
	if q_hint.is_empty():
		if GameState.is_match_day():
			if GameState.match_played_today:
				q_hint = "Bugunun maci bitti! Eve donup dinlenebilir veya kasabayi gezebilirsin."
			elif GameState.is_injured():
				q_hint = "MAC GUNU (SAKATSIN: %dG)! Duraktan Stadyum secerek maci tribunden izle!" % GameState.injured_days_left
			else:
				q_hint = "MAC GUNU! Dogudaki Kulup Duragi'ndan Stadyuma git (Rakip: %s)!" % GameState.next_opponent_name
		elif GameState.is_training_day():
			if GameState.is_injured():
				q_hint = "SAKATSIN (%d Gun)! Idmana cikamazsin — kasabayi gez veya evde dinlen." % GameState.injured_days_left
			elif GameState.is_training_clash_window_open():
				var cl_h: Dictionary = GameState.active_training_clash
				q_hint = "IDMAN vs FIRSAT! Tesisler'e git VEYA 17:00'ye kadar %s -> %s!" % [str(cl_h.get("location_label", "")), str(cl_h.get("short_title", ""))]
			else:
				q_hint = "ANTRENMAN GUNU! Dogudaki Kulup Duragi'ndan Tesisler'e git!" if not GameState.trained_today else "Idman bitti! Meydani, kordonu gezebilir veya eve donup uyuyabilirsin."
		elif QuestDirector.has_available_trigger_at("cafe_interior"):
			q_hint = "[!] Meydan'dan asagi in -> Gol Kafe'de yeni bir olay seni bekliyor!"
		else:
			var tel_tag: String = "[P] Tel(%d!)" % GameState.unread_messages_count if GameState.unread_messages_count > 0 else "[P] Tel"
			q_hint = "[%s] %s (%s) — %s | [G] Gorev | [M] Harita" % [GameState.get_squad_role_label(), GameState.current_club_name, GameState.current_country_code, tel_tag]
	elif GameState.unread_messages_count > 0:
		q_hint = "[P] Tel(%d!) | %s" % [GameState.unread_messages_count, q_hint]
	hud_quest_hint.text = q_hint

func _refresh_zone_badges() -> void:
	for zid in _zone_markers.keys():
		var zd: Dictionary = _zone_markers[zid]
		var badge: Sprite2D = zd["badge"] as Sprite2D
		if badge == null:
			continue
		if zid == &"bus_stop":
			var bus_event: bool = (
				QuestDirector.has_available_trigger_at("training_ground_exit")
				or QuestDirector.has_available_trigger_at("training_ground_nephew")
				or QuestDirector.has_available_trigger_at("locker_room_pre_match")
				or GameState.is_match_day()
				or (GameState.is_training_day() and not GameState.trained_today)
			)
			badge.visible = bus_event
		else:
			var has_q: bool = _zone_has_quest_trigger(zid as StringName)
			badge.visible = has_q

	for eb in _exit_badges:
		var q_spr: Sprite2D = eb["badge"] as Sprite2D
		if q_spr == null:
			continue
		var show_flag: bool = false
		for reg_v in (eb["watch_zones"] as Array):
			if _region_has_active_event(reg_v as StringName):
				show_flag = true
				break
		q_spr.visible = show_flag

	_refresh_hud()

func _sync_weather_hud_icon() -> void:
	if hud_weather_icon == null:
		return
	var w_icon_path: String = WeatherOverlay.get_anim_icon_path_for(_today_weather, GameState.current_time_minutes)
	if w_icon_path == _weather_icon_path and hud_weather_icon.texture != null:
		return
	if not ResourceLoader.exists(w_icon_path):
		return
	var tex: Texture2D = load(w_icon_path) as Texture2D
	if tex == null:
		return
	_weather_icon_path = w_icon_path
	hud_weather_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var th: int = tex.get_height()
	var tw: int = tex.get_width()
	if th > 0 and tw >= th * 2:
		var frames: int = maxi(int(tw / th), 1)
		_weather_icon_frames = frames
		_weather_icon_frame_size = Vector2i(th, th)
		_weather_icon_frame_idx = 0
		_weather_icon_t = 0.0
		if _weather_icon_atlas == null:
			_weather_icon_atlas = AtlasTexture.new()
			_weather_icon_atlas.filter_clip = true
		_weather_icon_atlas.atlas = tex
		_weather_icon_atlas.region = Rect2(0.0, 0.0, float(th), float(th))
		hud_weather_icon.texture = _weather_icon_atlas
	else:
		_weather_icon_atlas = null
		_weather_icon_frames = 1
		_weather_icon_frame_idx = 0
		hud_weather_icon.texture = tex

func _show_toast(msg: String, col: Color) -> void:
	_toast_tween = WorldUIHelpers.show_toast(self, toast_label, _toast_tween, msg, col)
