class_name TrainingGround
extends Node2D

@onready var player: TownPlayer = $TownPlayer
@onready var player_camera: Camera2D = $TownPlayer/Camera2D
@onready var npcs_root: Node2D = $NPCs
@onready var info_label: Label = %TrainingInfoLabel
@onready var prompt_label: Label = %TrainingPromptLabel
@onready var toast_label: Label = %TrainingToastLabel
@onready var dialogue_box: StoryDialogueBox = $TrainingHUD/Root/StoryDialogueBox
@onready var sleep_overlay: SleepTransitionOverlay = $TrainingHUD/Root/SleepTransitionOverlay

var _spawned_npcs: Array[TownNPC] = []
var _active_target_type: StringName = &""
var _active_npc: TownNPC = null
var _toast_tween: Tween = null
var _daylight_mod: CanvasModulate = null
var _weather_overlay: WeatherOverlay = null
var _world_shadow: WorldShadow = null
var _interact_bubble: InteractBubble = null
var _journal_modal: QuestJournalModal = null
var _corner_flags: Array[Sprite2D] = []
var _flag_anim_t: float = 0.0

const BUS_RETURN_POS: Vector2 = Vector2(-175.0, 10.0)
const PITCH_DRILL_POS: Vector2 = Vector2(72.0, -8.0)
const MINI_GOAL_POS: Vector2 = Vector2(182.0, 0.0)
const TOWN_SCENE_PATH: String = "res://scenes/world/starter_town.tscn"
const TRAINING_DECK_PATH: String = "res://scenes/minigames/training_deck_scene.tscn"
const CONE_TEX_PATH: String = "res://assets/sprites/match/training_cone.png"
const DUMMY_TEX_PATH: String = "res://assets/sprites/match/freekick_dummy.png"
const MINI_GOAL_TEX_PATH: String = "res://assets/sprites/match/mini_goal.png"
const CORNER_FLAG_TEX_PATH: String = "res://assets/sprites/match/corner_flag.png"
const BALL_TEX_PATH: String = "res://assets/sprites/match/soccer_ball_spin.png"
const STRETCHER_TEX_PATH: String = "res://assets/sprites/props/story/pitch_stretcher.png"
const MEDKIT_TEX_PATH: String = "res://assets/sprites/props/story/medkit_bag.png"
const FLOUR_BOOK_TEX_PATH: String = "res://assets/sprites/props/story/flour_notebook.png"
const TACTICS_BOOK_TEX_PATH: String = "res://assets/sprites/props/story/book_tactics.png"

func _ready() -> void:
	Engine.time_scale = 1.0
	MusicManager.play_track(&"town", 0.6)
	if has_node("TrainingHUD"):
		($TrainingHUD as CanvasLayer).layer = 5
	_setup_training_depth_and_shadows()
	_daylight_mod = CanvasModulate.new()
	add_child(_daylight_mod)
	_daylight_mod.color = GameState.get_daylight_tint()
	_weather_overlay = WeatherOverlay.new()
	add_child(_weather_overlay)
	var pitch_rect := Rect2(-260.0, -150.0, 520.0, 300.0)
	var pitch_fireflies: Array[Vector2] = [Vector2(-115.0, -52.0), Vector2(95.0, -52.0), Vector2(0.0, 58.0)]
	var pitch_beams: Array[Vector2] = [Vector2(36.0, -24.0), Vector2(-120.0, -16.0)]
	_weather_overlay.configure(GameState.get_today_weather(), GameState.current_time_minutes, pitch_rect, pitch_fireflies, pitch_beams)
	var today_wx: String = GameState.get_today_weather()
	if today_wx == "rain":
		SoundFX.set_ambience(&"rain", -15.5)
	elif today_wx == "windy":
		SoundFX.set_ambience(&"wind", -16.5)
	else:
		SoundFX.stop_ambience()
	player.surface_resolver = func(p: Vector2) -> StringName:
		return &"stone" if p.x < -136.0 else &"grass"
	if _world_shadow != null:
		_world_shadow.update_sun(GameState.current_time_minutes)
	_spawn_training_squad()
	dialogue_box.finished.connect(_on_dialogue_finished)
	CutsceneDirector.cutscene_finished.connect(_on_dialogue_finished)
	sleep_overlay.sleep_finished.connect(_on_sleep_finished)
	_journal_modal = QuestJournalModal.new()
	$TrainingHUD/Root.add_child(_journal_modal)
	_journal_modal.closed.connect(_on_journal_closed)
	GameState.time_changed.connect(_on_time_changed)
	GameState.passed_out_at_night.connect(_on_passed_out_at_night)
	_refresh_header()

	# Eğer Antrenman Tesisleri çıkışında tetiklenecek bir hikaye (örn. Aldatan Eş Perde 2!) varsa sinematik olarak aç!
	var pkt: Dictionary = QuestDirector.check_location_trigger("training_ground_exit", false)
	if not pkt.is_empty():
		player.controls_locked = true
		call_deferred("_start_cutscene", pkt)

func _exit_tree() -> void:
	if CutsceneDirector.cutscene_finished.is_connected(_on_dialogue_finished):
		CutsceneDirector.cutscene_finished.disconnect(_on_dialogue_finished)
	if GameState.time_changed.is_connected(_on_time_changed):
		GameState.time_changed.disconnect(_on_time_changed)
	if GameState.passed_out_at_night.is_connected(_on_passed_out_at_night):
		GameState.passed_out_at_night.disconnect(_on_passed_out_at_night)

func _start_cutscene(pkt: Dictionary) -> void:
	if not is_inside_tree():
		return
	CutsceneDirector.play_quest_cutscene(pkt, get_cutscene_context())

func get_cutscene_context() -> Dictionary:
	return {
		"player": player,
		"camera": player_camera,
		"actors_root": npcs_root,
		"dialogue_box": dialogue_box,
		"npcs": _spawned_npcs,
		"anchors": {
			"center": Vector2(-40.0, 0.0),
			"train_mate_start": Vector2(-24.0, -10.0),
			"train_mate_walk": Vector2(-100.0, 8.0),
			"train_player_start": Vector2(22.0, -4.0),
			"train_player_catch": Vector2(-78.0, 8.0),
			"train_bus_exit": Vector2(-168.0, 10.0),
			"train_coach": Vector2(18.0, -34.0),
			"train_capt": Vector2(30.0, -26.0),
			"train_player": Vector2(18.0, -6.0),
			"uk_p_warm": Vector2(-84.0, 22.0),
			"uk_eng1": Vector2(-56.0, 18.0),
			"uk_eng2": Vector2(-46.0, 32.0),
			"uk_eng3": Vector2(-62.0, 42.0),
			"uk_eng4": Vector2(-34.0, 22.0),
			"uk_aunty1": Vector2(-108.0, -28.0),
			"uk_aunty2": Vector2(-88.0, -32.0),
			"uk_shaman_side": Vector2(-68.0, -30.0),
			"uk_pitch_cam": Vector2(-64.0, 14.0),
			"by_nephew_bench": Vector2(-104.0, -52.0),
			"by_chair_spot": Vector2(-58.0, -52.0),
			"by_chair_exit": Vector2(-168.0, -24.0),
			"by_coach_spot": Vector2(-28.0, -48.0),
			"by_capt_spot": Vector2(-10.0, -44.0),
			"by_coach_pitch": Vector2(18.0, -56.0),
			"by_capt_pitch": Vector2(118.0, -58.0),
			"by_player_start": Vector2(-70.0, -18.0),
			"by_player_bench": Vector2(-84.0, -48.0),
			"by_cam": Vector2(-72.0, -42.0)
		}
	}

func _setup_training_depth_and_shadows() -> void:
	y_sort_enabled = true
	npcs_root.y_sort_enabled = true
	if has_node("PerimeterTrees"):
		($PerimeterTrees as Node2D).y_sort_enabled = true

	# Düz saha/çim/çizgi katmanlarını Y-Sort alt katmanına al
	for bg_name in [
		"BgOuter", "OuterGrassTex", "BusParking", "BusCurb", "GrassField",
		"PitchStripe1", "PitchStripe2", "PitchStripe3", "PitchStripe4",
		"PitchBorder", "CenterLine", "PenaltyBox", "DrillConeArea", "MiniGoal", "GoalFrame"
	]:
		if has_node(bg_name):
			var n: CanvasItem = get_node(bg_name) as CanvasItem
			if n != null:
				n.z_as_relative = false
				n.z_index = -8 if bg_name in ["BgOuter", "OuterGrassTex", "BusParking", "BusCurb"] else -6

	for lbl_name in ["BusLbl", "DrillLbl", "MiniGoalLbl"]:
		if has_node(lbl_name):
			var ln: CanvasItem = get_node(lbl_name) as CanvasItem
			if ln != null:
				ln.visible = false

	_world_shadow = WorldShadow.new()
	add_child(_world_shadow)
	_interact_bubble = InteractBubble.new()
	add_child(_interact_bubble)

	# Çevre ağaçları (aktif haritanın çoklu ağaç paleti + rüzgârda salınım + dinamik güneş gölgesi + kök hizalı Y-Sort)
	var tree_palette: PackedStringArray = WorldZoneBuilder.get_tree_palette(GameState.current_map_id)
	var tree_textures: Array[Texture2D] = []
	for tp in tree_palette:
		if ResourceLoader.exists(tp):
			var lt: Texture2D = load(tp) as Texture2D
			if lt != null:
				tree_textures.append(lt)
	var wind_sh: Shader = load("res://assets/shaders/wind_sway.gdshader") as Shader if ResourceLoader.exists("res://assets/shaders/wind_sway.gdshader") else null
	var wx_id: String = GameState.get_today_weather()
	var w_str: float = 2.15 if wx_id == "windy" else (1.65 if wx_id == "rain" else 1.1)
	var w_spd: float = 2.8 if wx_id == "windy" else (2.2 if wx_id == "rain" else 1.55)
	if has_node("PerimeterTrees"):
		var t_i: int = 0
		for c in ($PerimeterTrees as Node2D).get_children():
			if c is Sprite2D:
				var ts: Sprite2D = c as Sprite2D
				if not tree_textures.is_empty():
					ts.texture = tree_textures[t_i % tree_textures.size()]
					ts.flip_h = ((t_i % 2) == 1)
				var t_tex: Texture2D = ts.texture
				if t_tex != null:
					var tw: float = float(t_tex.get_width())
					var th: float = float(t_tex.get_height())
					var base_p: Vector2 = ts.position + Vector2(0.0, 12.0)
					ts.position = base_p
					ts.centered = false
					ts.offset = Vector2(-tw * 0.5, -th + 4.0)
					if wind_sh != null:
						var wmat := ShaderMaterial.new()
						wmat.shader = wind_sh
						wmat.set_shader_parameter("phase", fmod(float(t_i) * 1.29 + base_p.x * 0.02, TAU))
						wmat.set_shader_parameter("strength", w_str)
						wmat.set_shader_parameter("speed", w_spd)
						ts.material = wmat
					_world_shadow.add_silhouette(t_tex, base_p + Vector2(0.0, 3.0), clampf(tw * 0.34, 7.0, 12.0), 4.0, 1.0)
					t_i += 1

	# Otobüs Durağı, Takım Otobüsü ve Kenar Bankları gölgeleri + Y-Sort hizası
	if has_node("BusStopShelter"):
		var sh: Sprite2D = $BusStopShelter as Sprite2D
		var sp: Vector2 = sh.position
		sh.position = sp + Vector2(0.0, 14.0)
		sh.offset = Vector2(0.0, -14.0)
		_world_shadow.add_silhouette(sh.texture, sp + Vector2(0.0, 14.0), 18.0, 5.0, 0.85)
	if has_node("BusVisual"):
		var bv: Sprite2D = $BusVisual as Sprite2D
		var bp: Vector2 = bv.position
		bv.position = bp + Vector2(0.0, 10.0)
		bv.offset = Vector2(0.0, -10.0)
		_world_shadow.add_silhouette(bv.texture, bp + Vector2(0.0, 15.0), 30.0, 5.5, 1.05)
	for b_name in ["SidelineBench1", "SidelineBench2"]:
		if has_node(b_name):
			var bs: Sprite2D = get_node(b_name) as Sprite2D
			var bpos: Vector2 = bs.position
			bs.position = bpos + Vector2(0.0, 4.0)
			bs.offset = Vector2(0.0, -4.0)
			_world_shadow.add_silhouette(bs.texture, bpos + Vector2(0.0, 5.0), 16.5, 4.0, 2.15, 3.5)

	_spawn_training_pitch_props()

func _spawn_training_pitch_props() -> void:
	_corner_flags.clear()
	# 1. Antrenman Kukaları (oyuncu boyuna orantılı ölçek + fiziksel çarpışma!)
	if ResourceLoader.exists(CONE_TEX_PATH):
		var cone_tex: Texture2D = load(CONE_TEX_PATH) as Texture2D
		if cone_tex != null:
			if has_node("DrillConeArea"):
				($DrillConeArea as CanvasItem).visible = false
			var cone_spots: Array[Vector2] = [
				Vector2(52.0, -26.0), Vector2(92.0, -26.0),
				Vector2(52.0, 10.0), Vector2(92.0, 10.0),
				Vector2(72.0, -16.0), Vector2(72.0, 2.0)
			]
			var cone_idx: int = 0
			for cp in cone_spots:
				var cbody := StaticBody2D.new()
				cbody.name = "TrainingCone_%d" % cone_idx
				cbody.position = cp + Vector2(0.0, 4.0)
				var spr := Sprite2D.new()
				spr.texture = cone_tex
				spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				spr.scale = Vector2(0.56, 0.56)
				spr.offset = Vector2(0.0, -5.0)
				cbody.add_child(spr)
				var ccol := CollisionShape2D.new()
				var csh := CircleShape2D.new()
				csh.radius = 3.6
				ccol.shape = csh
				ccol.position = Vector2(0.0, -1.0)
				cbody.add_child(ccol)
				npcs_root.add_child(cbody)
				if _world_shadow != null:
					_world_shadow.add_silhouette(cone_tex, cp + Vector2(0.0, 4.5), 3.4, 1.4, 1.25)
				cone_idx += 1

	# 2. Sarı Serbest Vuruş Baraj Mankenleri (3'lü antrenman duvarı + çarpışma)
	if ResourceLoader.exists(DUMMY_TEX_PATH):
		var dummy_tex: Texture2D = load(DUMMY_TEX_PATH) as Texture2D
		if dummy_tex != null:
			var dummy_idx: int = 0
			for dp in [Vector2(138.0, -14.0), Vector2(138.0, 0.0), Vector2(138.0, 14.0)]:
				var dbody := StaticBody2D.new()
				dbody.name = "FreekickDummy_%d" % dummy_idx
				dbody.position = dp + Vector2(0.0, 10.0)
				var dspr := Sprite2D.new()
				dspr.texture = dummy_tex
				dspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				dspr.offset = Vector2(0.0, -10.0)
				dbody.add_child(dspr)
				var dcol := CollisionShape2D.new()
				var dsh := RectangleShape2D.new()
				dsh.size = Vector2(10.0, 6.0)
				dcol.shape = dsh
				dcol.position = Vector2(0.0, -2.0)
				dbody.add_child(dcol)
				npcs_root.add_child(dbody)
				if _world_shadow != null:
					_world_shadow.add_silhouette(dummy_tex, dp + Vector2(0.0, 11.0), 6.5, 2.5, 1.15)
				dummy_idx += 1

	# 3. El Çizimi Mini Antrenman Kalesi (placeholder MiniGoal + GoalFrame yerine)
	if ResourceLoader.exists(MINI_GOAL_TEX_PATH):
		var goal_tex: Texture2D = load(MINI_GOAL_TEX_PATH) as Texture2D
		if goal_tex != null:
			if has_node("MiniGoal"):
				($MiniGoal as CanvasItem).visible = false
			if has_node("GoalFrame"):
				($GoalFrame as CanvasItem).visible = false
			var gspr := Sprite2D.new()
			gspr.texture = goal_tex
			gspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			gspr.centered = false
			var gw: float = float(goal_tex.get_width())
			var gh: float = float(goal_tex.get_height())
			var g_anchor := Vector2(204.0, gh * 0.5)
			gspr.position = g_anchor
			gspr.offset = Vector2(0.0, -gh)
			npcs_root.add_child(gspr)
			if _world_shadow != null:
				_world_shadow.add_silhouette(goal_tex, Vector2(204.0 + gw * 0.5, gh * 0.5), clampf(gw * 0.44, 10.0, 18.0), 4.0, 0.85)

	# 4. Saha Köşe Bayrakları (3 kare animasyonlu!)
	if ResourceLoader.exists(CORNER_FLAG_TEX_PATH):
		var flag_tex: Texture2D = load(CORNER_FLAG_TEX_PATH) as Texture2D
		if flag_tex != null:
			var fc: int = 3 if flag_tex.get_width() >= 48 else 1
			for fp in [Vector2(-115.0, -95.0), Vector2(205.0, -95.0), Vector2(205.0, 95.0), Vector2(-115.0, 95.0)]:
				var fspr := Sprite2D.new()
				fspr.texture = flag_tex
				fspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				fspr.hframes = fc
				fspr.frame = 0
				fspr.centered = false
				fspr.offset = Vector2(-3.5, -20.0)
				fspr.position = fp
				npcs_root.add_child(fspr)
				_corner_flags.append(fspr)

	# 5. İdman sahasında duran gerçek futbol topları (gerçekçi ölçek + fiziksel çarpışma!)
	if ResourceLoader.exists(BALL_TEX_PATH):
		var btex: Texture2D = load(BALL_TEX_PATH) as Texture2D
		if btex != null:
			var bfc: int = 4 if btex.get_width() >= btex.get_height() * 4 else 1
			var ball_idx: int = 0
			for bp in [Vector2(166.0, 0.0), Vector2(72.0, -8.0)]:
				var bbody := StaticBody2D.new()
				bbody.name = "TrainingBall_%d" % ball_idx
				bbody.position = bp + Vector2(0.0, 3.0)
				var bspr := Sprite2D.new()
				bspr.texture = btex
				bspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				bspr.hframes = bfc
				bspr.frame = 0
				bspr.scale = Vector2(0.58, 0.58)
				bspr.offset = Vector2(0.0, -4.0)
				bbody.add_child(bspr)
				var bcol := CollisionShape2D.new()
				var bsh := CircleShape2D.new()
				bsh.radius = 3.8
				bcol.shape = bsh
				bcol.position = Vector2(0.0, -1.0)
				bbody.add_child(bcol)
				npcs_root.add_child(bbody)
				ball_idx += 1

	# 6. Saha Kenarı Sağlık & Hikaye Objeleri (Sedye + Sağlık Çantası + Taktik & Unlu Tarif Defteri!)
	if ResourceLoader.exists(STRETCHER_TEX_PATH):
		var st_tex: Texture2D = load(STRETCHER_TEX_PATH) as Texture2D
		if st_tex != null:
			var st_spr := Sprite2D.new()
			st_spr.texture = st_tex
			st_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			st_spr.position = Vector2(-106.0, -96.0)
			npcs_root.add_child(st_spr)
			if _world_shadow != null:
				_world_shadow.add_silhouette(st_tex, Vector2(-106.0, -92.0), 14.0, 3.0, 1.0)
	if ResourceLoader.exists(MEDKIT_TEX_PATH):
		var mk_tex: Texture2D = load(MEDKIT_TEX_PATH) as Texture2D
		if mk_tex != null:
			var mk_spr := Sprite2D.new()
			mk_spr.texture = mk_tex
			mk_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			mk_spr.position = Vector2(-84.0, -98.0)
			npcs_root.add_child(mk_spr)
			if _world_shadow != null:
				_world_shadow.add_silhouette(mk_tex, Vector2(-84.0, -94.0), 6.0, 2.0, 1.2)
	if ResourceLoader.exists(TACTICS_BOOK_TEX_PATH):
		var tb_tex: Texture2D = load(TACTICS_BOOK_TEX_PATH) as Texture2D
		if tb_tex != null:
			var tb_spr := Sprite2D.new()
			tb_spr.texture = tb_tex
			tb_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tb_spr.position = Vector2(-36.0, -104.0)
			tb_spr.z_index = 2
			add_child(tb_spr)
	if ResourceLoader.exists(FLOUR_BOOK_TEX_PATH) and not GameState.has_flag("nephew_free_croissant"):
		if QuestDirector.has_available_trigger_at("training_ground_nephew") or GameState.has_flag("by_act1_done"):
			var fb_tex: Texture2D = load(FLOUR_BOOK_TEX_PATH) as Texture2D
			if fb_tex != null:
				var fb_spr := Sprite2D.new()
				fb_spr.texture = fb_tex
				fb_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				fb_spr.position = Vector2(-72.0, -104.0)
				fb_spr.z_index = 2
				add_child(fb_spr)

func _spawn_training_squad() -> void:
	var spots: Dictionary = {
		&"coach_main": Vector2(18.0, -56.0),
		&"capt_main": Vector2(118.0, -58.0),
		&"mate_nightlife": Vector2(-58.0, -48.0),
		&"mate_striker": Vector2(120.0, 58.0),
		&"mate_mid": Vector2(20.0, 52.0)
	}
	for npc_prof in UniverseDB.npcs:
		if not spots.has(npc_prof.id):
			continue
		var actor := TownNPC.new()
		npcs_root.add_child(actor)
		actor.setup(npc_prof, spots[npc_prof.id] as Vector2)
		_spawned_npcs.append(actor)

	# Baskanin Yegeni (Perde 1): Hafta 3+ kenar bankinda #99 fosforlu yelekli yegen [!]
	if QuestDirector.has_available_trigger_at("training_ground_nephew"):
		var nep_prof := NPCProfile.new()
		nep_prof.id = &"nephew_temp"
		nep_prof.full_name = "#99 Yeni Transfer"
		nep_prof.age = 20
		nep_prof.shirt_number = 99
		nep_prof.temperament = &"introverted"
		nep_prof.interest = &"family"
		nep_prof.philosophy = &"loyal"
		nep_prof.role = &"teammate"
		nep_prof.is_football_world = true
		nep_prof.affection = 50.0
		nep_prof.pitch_trust = 35.0
		nep_prof.appearance = CutsceneDirector.resolve_speaker_appearance("sq_baskanin_yegeni_01", "nephew")
		var nep_actor := TownNPC.new()
		npcs_root.add_child(nep_actor)
		nep_actor.setup(nep_prof, Vector2(-104.0, -52.0))
		nep_actor.set_quest_badge_visible(true)
		_spawned_npcs.append(nep_actor)

func _refresh_header() -> void:
	var inj_tag: String = (" | [SAKAT:%dG]" % GameState.injured_days_left) if GameState.is_injured() else ""
	info_label.text = "[%s] %s | E:%%%d | STR:%d%% | FRM:%s | %s%s" % [
		GameState.get_time_string(), GameState.get_day_label(), roundi(GameState.current_stamina), roundi(GameState.stress), GameState.get_form_arrow(), GameState.get_squad_role_label(), inj_tag
	]

func _on_time_changed(m: int) -> void:
	_refresh_header()
	if _daylight_mod != null:
		_daylight_mod.color = GameState.get_daylight_tint()
	if _weather_overlay != null:
		_weather_overlay.update_time_of_day(m)
	if _world_shadow != null:
		_world_shadow.update_sun(m)

func _on_passed_out_at_night() -> void:
	if not is_inside_tree():
		return
	player.controls_locked = true
	sleep_overlay.trigger_sleep(true)

func _on_sleep_finished(summary_msg: String) -> void:
	player.controls_locked = false
	var primary_home: StringName = GameState.get_primary_home_id()
	GameState.current_interior_id = primary_home
	GameState.current_zone_id = GameState.get_zone_for_building(primary_home)
	GameState.last_match_summary = summary_msg
	SceneTransition.change_scene("res://scenes/world/building_interior.tscn", "eyelids", 0.28)

func _process(delta: float) -> void:
	if not _corner_flags.is_empty():
		_flag_anim_t += delta
		for i in range(_corner_flags.size()):
			var fl: Sprite2D = _corner_flags[i]
			if is_instance_valid(fl) and fl.hframes > 1:
				fl.frame = int(_flag_anim_t * 5.2 + float(i) * 0.7) % fl.hframes
	GameState.tick_clock(delta, player.controls_locked or CutsceneDirector.is_playing())
	if player.controls_locked or CutsceneDirector.is_playing():
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()
		return

	_active_target_type = &""
	_active_npc = null

	if player.global_position.distance_to(BUS_RETURN_POS) <= 32.0:
		_active_target_type = &"bus_return"
		prompt_label.visible = true
		prompt_label.text = "[E] Kasaba Otobusune Bin (Merkeze Don)"
		if _interact_bubble != null:
			_interact_bubble.show_at(BUS_RETURN_POS + Vector2(0.0, -24.0))
		return

	if player.global_position.distance_to(MINI_GOAL_POS) <= 34.0:
		_active_target_type = &"shoot_deck"
		prompt_label.visible = true
		if GameState.is_injured():
			prompt_label.text = "[E] SAKATSIN (%d Gun) — Sut Idmani Kapali" % GameState.injured_days_left
		else:
			prompt_label.text = "[E] Bugunun Ozel Sut Destesi Yapildi" if GameState.extra_shoot_done_today else "[E] Ozel Serbest Vurus & Bitiricilik Destesi (2 Kart)"
		if _interact_bubble != null:
			_interact_bubble.show_at(MINI_GOAL_POS + Vector2(0.0, -22.0))
		return

	if player.global_position.distance_to(PITCH_DRILL_POS) <= 34.0:
		_active_target_type = &"team_deck"
		prompt_label.visible = true
		if GameState.is_injured():
			prompt_label.text = "[E] SAKATSIN (%d Gun) — Takim Idmani Kapali" % GameState.injured_days_left
		elif not GameState.is_training_day():
			prompt_label.text = "[E] Takim Idman Destesi (Yalnizca Pzt / Sal / Per)"
		else:
			prompt_label.text = "[E] Bugunun Takim Idmanini Tamamladin" if GameState.trained_today else "[E] Takim Antrenman Destesini Baslat (3 Kart)"
		if _interact_bubble != null:
			_interact_bubble.show_at(PITCH_DRILL_POS + Vector2(0.0, -22.0))
		return

	var best_d: float = 30.0
	for n in _spawned_npcs:
		var d: float = player.global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			_active_target_type = &"npc"
			_active_npc = n

	if _active_target_type == &"npc" and _active_npc != null:
		prompt_label.visible = true
		prompt_label.text = "[E] Konus: %s" % _active_npc.npc_profile.full_name
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_npc.global_position + Vector2(0.0, -24.0))
	else:
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()

func _unhandled_input(event: InputEvent) -> void:
	if player.controls_locked or CutsceneDirector.is_playing():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo() and not ke.ctrl_pressed:
			if ke.physical_keycode == KEY_G or ke.physical_keycode == KEY_J:
				if _journal_modal != null:
					get_viewport().set_input_as_handled()
					player.controls_locked = true
					_journal_modal.open_journal()
					return
	if event.is_action_pressed("interact"):
		if _active_target_type == &"bus_return":
			GameState.current_zone_id = &"club_campus"
			GameState.pending_town_spawn = &"bus_stop"
			SceneTransition.change_scene(TOWN_SCENE_PATH, "chevron_wipe", 0.26)
		elif _active_target_type == &"team_deck":
			_start_team_training_deck()
		elif _active_target_type == &"shoot_deck":
			_start_shooting_deck()
		elif _active_target_type == &"npc" and _active_npc != null:
			player.controls_locked = true
			if _active_npc.npc_profile != null and _active_npc.npc_profile.id == &"nephew_temp" and QuestDirector.has_available_trigger_at("training_ground_nephew"):
				var by_pkt: Dictionary = QuestDirector.check_location_trigger("training_ground_nephew", false)
				if not by_pkt.is_empty():
					_active_npc.npc_profile.full_name = "#99 %s" % QuestDirector.get_cast_var("sq_baskanin_yegeni_01", "nephew_name", "Yegen")
					_active_npc.set_quest_badge_visible(false)
					call_deferred("_start_cutscene", by_pkt)
					return
			dialogue_box.open_daily_chat(_active_npc.npc_profile)

func _start_team_training_deck() -> void:
	if GameState.is_injured():
		SoundFX.play_error()
		_show_toast("Sakatsin (%d gun kaldi)! Iyilesmeden takim idmanina cikamazsin." % GameState.injured_days_left, Color(1.0, 0.45, 0.38, 1.0))
		return
	if not GameState.is_training_day():
		_show_toast("Bugun serbest gun! Resmi takim idmani Pzt/Sal/Per gunleri. Sagdaki kalede ozel sut destesi cekebilirsin!", Color(0.95, 0.85, 0.45, 1.0))
		return
	if GameState.trained_today:
		_show_toast("Bugun takim idmanini yaptin! Istersen sagdaki kalede ozel serbest vurus destesi cek.", Color(0.95, 0.85, 0.45, 1.0))
		return
	if GameState.current_stamina < 15.0:
		_show_toast("Cok yorgunsun! Kasabaya donup dinlenmen gerekiyor.", Color(1.0, 0.45, 0.38, 1.0))
		return
	GameState.training_deck_mode = &"team"
	SceneTransition.change_scene(TRAINING_DECK_PATH, "dither_fade", 0.24)

func _start_shooting_deck() -> void:
	if GameState.is_injured():
		SoundFX.play_error()
		_show_toast("Sakatsin (%d gun kaldi)! Bilegin sargiliyken sut calisamazsin." % GameState.injured_days_left, Color(1.0, 0.45, 0.38, 1.0))
		return
	if GameState.extra_shoot_done_today:
		_show_toast("Bugun ozel serbest vurus & bitiricilik destesini tamamladin!", Color(0.95, 0.85, 0.45, 1.0))
		return
	if GameState.current_stamina < 12.0:
		_show_toast("Ozel sut destesi icin en az %12 Stamina gerekli.", Color(1.0, 0.45, 0.38, 1.0))
		return
	GameState.training_deck_mode = &"shooting"
	SceneTransition.change_scene(TRAINING_DECK_PATH, "dither_fade", 0.24)

func _on_journal_closed() -> void:
	player.controls_locked = false
	_refresh_header()

func _on_dialogue_finished(to_match: bool) -> void:
	player.controls_locked = false
	_refresh_header()
	if to_match:
		SceneTransition.change_scene("res://scenes/match/match_prototype.tscn", "chevron_wipe", 0.28)

func _show_toast(msg: String, col: Color) -> void:
	toast_label.text = msg
	toast_label.modulate = col
	toast_label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)
