class_name LockerRoom
extends Node2D

@onready var player: TownPlayer = $TownPlayer
@onready var room_camera: Camera2D = $Camera2D
@onready var npcs_root: Node2D = $NPCs
@onready var info_label: Label = %LockerInfoLabel
@onready var prompt_label: Label = %LockerPromptLabel
@onready var dialogue_box: StoryDialogueBox = $LockerHUD/Root/StoryDialogueBox

var _spawned_npcs: Array[TownNPC] = []
var _active_target_type: StringName = &""
var _active_npc: TownNPC = null
var _anim_fixtures: Array[Dictionary] = []
var _anim_t: float = 0.0
var _tunnel_glow: Sprite2D = null
var _interact_bubble: InteractBubble = null
var _boot_bag_sprite: Sprite2D = null
var _boot_modal: PanelContainer = null
var _boot_list_box: VBoxContainer = null
var _boot_status_lbl: Label = null
var _coach_brief_modal: PanelContainer = null
var _coach_speech_lbl: Label = null
var _coach_tactic_desc_lbl: Label = null
var _coach_tactic_btns: Dictionary = {}
var _pre_match_brief_shown: bool = false

const TUNNEL_POS: Vector2 = Vector2(118.0, 0.0)
const EXIT_TOWN_POS: Vector2 = Vector2(-118.0, 0.0)
const BOOT_BAG_POS: Vector2 = Vector2(44.0, -44.0)
const MATCH_SCENE_PATH: String = "res://scenes/match/match_prototype.tscn"
const TOWN_SCENE_PATH: String = "res://scenes/world/starter_town.tscn"

func _ready() -> void:
	Engine.time_scale = 1.0
	MusicManager.play_track(&"battle", 0.6)
	y_sort_enabled = true
	npcs_root.y_sort_enabled = true
	player.default_surface = &"stone"
	player.enable_foot_dust = false
	SoundFX.stop_ambience()
	_setup_locker_visuals()
	_build_boot_modal()
	_build_coach_brief_modal()
	_interact_bubble = InteractBubble.new()
	add_child(_interact_bubble)
	_spawn_squad_npcs()
	dialogue_box.finished.connect(_on_dialogue_finished)
	CutsceneDirector.cutscene_finished.connect(_on_dialogue_finished)
	_refresh_locker_header()

	# 1. Maç sonu soyunma odası hesaplaşması (örn. Başkanın Yeğeni Perde 3!) varsa doğrudan aç!
	if not GameState.pending_post_match_return.is_empty():
		var pmr: Dictionary = GameState.pending_post_match_return.duplicate()
		GameState.pending_post_match_return.clear()
		var post_pkt: Dictionary = QuestDirector.get_next_node_packet(str(pmr.get("quest_id", "")), str(pmr.get("node_id", "")))
		if not post_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", post_pkt)
			return

	# 2. Maç öncesi soyunma odası hikaye sahnesi (örn. Aldatan Eş Act 7 / Başkanın Yeğeni Perde 2!) varsa aç!
	if not GameState.match_played_today:
		var pre_match_pkt: Dictionary = QuestDirector.check_location_trigger("locker_room_pre_match", false)
		if not pre_match_pkt.is_empty():
			player.controls_locked = true
			call_deferred("_start_cutscene", pre_match_pkt)
		elif not GameState.is_injured():
			# Hikaye sahnesi yoksa mac oncesi Hoca Taktik Toplantisi otomatik acilir!
			call_deferred("_open_coach_brief_modal")

func _setup_locker_visuals() -> void:
	_anim_fixtures.clear()
	if has_node("RoomBg"):
		var rbg: CanvasItem = $RoomBg as CanvasItem
		rbg.z_as_relative = false
		rbg.z_index = -10

	var bg_path: String = "res://assets/sprites/interiors/locker_room_bg.png"
	if ResourceLoader.exists(bg_path):
		for proto_name in [
			"RoomWallFrame", "TopWallPanel", "LockerFloor", "CenterCarpet", "TunnelCarpet",
			"TacticsFrame", "TacticsBoard", "TacticsLines", "TacticsMidLine",
			"ExitDoorFrame", "ExitDoorVisual", "ExitLbl", "TunnelFrame", "TunnelVisual", "TunnelLbl"
		]:
			if has_node(proto_name):
				var pn: CanvasItem = get_node(proto_name) as CanvasItem
				if pn != null:
					pn.visible = false

		var bg_spr := Sprite2D.new()
		bg_spr.texture = load(bg_path) as Texture2D
		bg_spr.position = Vector2(0.0, -6.0)
		bg_spr.z_as_relative = false
		bg_spr.z_index = -5
		add_child(bg_spr)

	# Üst/alt soyunma banklarını yeni fayans duvarla hizala
	for b_name in ["BenchTopL1", "BenchTopL2", "BenchTopR1", "BenchTopR2"]:
		if has_node(b_name):
			var bs: Sprite2D = get_node(b_name) as Sprite2D
			bs.position.y = -58.0

	# Animasyonlu soyunma odası eşyaları (duvar saati + su sebili)
	_add_locker_anim("wall_clock", 4, Vector2(36.0, -65.0), 1.5, -2)
	_add_locker_anim("water_cooler", 3, Vector2(-108.0, -34.0), 2.5, 0)

	# Revir & Taktik köşesi el çizimi hikaye objeleri (Sedye + Sağlık Çantası + Taktik Defteri)
	_add_locker_prop("res://assets/sprites/props/story/pitch_stretcher.png", Vector2(-94.0, 44.0), 0)
	_add_locker_prop("res://assets/sprites/props/story/medkit_bag.png", Vector2(-70.0, 46.0), 0)
	_add_locker_prop("res://assets/sprites/props/story/book_tactics.png", Vector2(22.0, -58.0), 1)

	# Oyuncunun kendi bankındaki Krampon Çantası (aktif krampon simgesiyle!)
	_boot_bag_sprite = Sprite2D.new()
	_boot_bag_sprite.position = Vector2(44.0, -56.0)
	_boot_bag_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boot_bag_sprite.z_as_relative = false
	_boot_bag_sprite.z_index = 2
	add_child(_boot_bag_sprite)
	_refresh_boot_bag_visual()

	# Stadyum tünelinden vuran projektör/çim ışığı + tavan atmosfer parıltısı
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var glow_tex: Texture2D = load("res://assets/sprites/lights/glow_lamp_128.png") as Texture2D
	if glow_tex != null:
		var ceil_g := Sprite2D.new()
		ceil_g.texture = glow_tex
		ceil_g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ceil_g.material = add_mat
		ceil_g.position = Vector2(0.0, -10.0)
		ceil_g.scale = Vector2(1.4, 1.0)
		ceil_g.modulate = Color(0.92, 0.96, 1.0, 0.14)
		ceil_g.z_as_relative = false
		ceil_g.z_index = 5
		add_child(ceil_g)

		_tunnel_glow = Sprite2D.new()
		_tunnel_glow.texture = glow_tex
		_tunnel_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_tunnel_glow.material = add_mat
		_tunnel_glow.position = Vector2(126.0, 0.0)
		_tunnel_glow.scale = Vector2(0.85, 0.95)
		_tunnel_glow.modulate = Color(0.38, 1.0, 0.56, 0.24)
		_tunnel_glow.z_as_relative = false
		_tunnel_glow.z_index = 6
		add_child(_tunnel_glow)

func _add_locker_prop(tex_path: String, pos: Vector2, z_ord: int = 0) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	if z_ord != 0:
		spr.z_as_relative = false
		spr.z_index = z_ord
	add_child(spr)

func _add_locker_anim(prefix: String, frame_count: int, pos: Vector2, fps: float, z_ord: int) -> void:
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
	spr.position = pos
	if z_ord != 0:
		spr.z_as_relative = false
		spr.z_index = z_ord
	add_child(spr)
	_anim_fixtures.append({ "sprite": spr, "frames": frames, "fps": fps })

func _exit_tree() -> void:
	if CutsceneDirector.cutscene_finished.is_connected(_on_dialogue_finished):
		CutsceneDirector.cutscene_finished.disconnect(_on_dialogue_finished)

func _start_cutscene(pkt: Dictionary) -> void:
	if not is_inside_tree():
		return
	CutsceneDirector.play_quest_cutscene(pkt, get_cutscene_context())

func get_cutscene_context() -> Dictionary:
	return {
		"player": player,
		"camera": room_camera,
		"actors_root": npcs_root,
		"dialogue_box": dialogue_box,
		"npcs": _spawned_npcs,
		"anchors": {
			"center": Vector2(0.0, 0.0),
			"bench_player": Vector2(44.0, -56.5),
			"bench_mate_start": Vector2(92.0, -40.0),
			"bench_mate_near": Vector2(60.0, -56.5),
			"bench_mate_far": Vector2(86.0, -56.5),
			"tunnel_exit": Vector2(118.0, 0.0),
			"tunnel_exit_2": Vector2(102.0, 10.0),
			"locker_vet": Vector2(42.0, -18.0),
			"locker_player": Vector2(8.0, -14.0),
			"locker_capt": Vector2(-46.0, -24.0),
			"locker_door": Vector2(-118.0, 0.0),
			"locker_baba": Vector2(-76.0, -4.0),
			"by_chair_start": Vector2(-104.0, -4.0),
			"by_chair_talk": Vector2(-52.0, -8.0),
			"by_chair_exit": Vector2(-116.0, 4.0),
			"by_player_corner": Vector2(-28.0, -8.0),
			"by_nephew_bench": Vector2(44.0, -50.0),
			"by_nephew_rush": Vector2(-6.0, -10.0),
			"by_capt_walk_in": Vector2(56.0, -8.0),
			"by_capt_pass_out": Vector2(-110.0, 14.0),
			"by_coach_pass_out": Vector2(-110.0, -18.0),
			"by_capt_cheer": Vector2(-6.0, -10.0),
			"by_cam_corner": Vector2(-24.0, -12.0),
			"by_cam_center": Vector2(0.0, -12.0)
		}
	}

func _spawn_squad_npcs() -> void:
	var seats: Dictionary = {
		&"coach_main": Vector2(0.0, -56.0),
		&"capt_main": Vector2(-62.0, -48.0),
		&"mate_nightlife": Vector2(60.0, -48.0),
		&"mate_striker": Vector2(-55.0, 48.0),
		&"mate_mid": Vector2(55.0, 48.0)
	}
	for npc_prof in UniverseDB.npcs:
		if not seats.has(npc_prof.id):
			continue
		var actor := TownNPC.new()
		npcs_root.add_child(actor)
		actor.setup(npc_prof, seats[npc_prof.id] as Vector2)
		_spawned_npcs.append(actor)

func _process(delta: float) -> void:
	_anim_t += delta
	for fx in _anim_fixtures:
		var fspr: Sprite2D = fx["sprite"] as Sprite2D
		var fframes: Array = fx["frames"] as Array
		if is_instance_valid(fspr) and not fframes.is_empty():
			fspr.texture = fframes[int(floor(_anim_t * float(fx["fps"]))) % fframes.size()] as Texture2D
	if _tunnel_glow != null and is_instance_valid(_tunnel_glow):
		_tunnel_glow.modulate.a = 0.22 + sin(_anim_t * 2.4) * 0.05

	if player.controls_locked or CutsceneDirector.is_playing():
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()
		return

	_active_target_type = &""
	_active_npc = null

	if player.global_position.distance_to(TUNNEL_POS) <= 30.0:
		_active_target_type = &"tunnel"
		prompt_label.visible = true
		prompt_label.text = "[E] Bugunun Maci Tamamlandi — Soldaki Kapidan Kasabaya Don" if GameState.match_played_today else "[E] TUNELDEN SAHAYA CIK (MACI BASLAT!)"
		if _interact_bubble != null:
			_interact_bubble.show_at(TUNNEL_POS + Vector2(-4.0, -22.0))
		return

	if player.global_position.distance_to(EXIT_TOWN_POS) <= 30.0:
		_active_target_type = &"exit_town"
		prompt_label.visible = true
		prompt_label.text = "[E] Kasabaya Geri Don"
		if _interact_bubble != null:
			_interact_bubble.show_at(EXIT_TOWN_POS + Vector2(4.0, -22.0))
		return

	if player.global_position.distance_to(BOOT_BAG_POS) <= 26.0:
		_active_target_type = &"boot_bag"
		prompt_label.visible = true
		prompt_label.text = "[E] Krampon Cantasi (Aktif: %s)" % GameState.get_boot_display_name()
		if _interact_bubble != null:
			_interact_bubble.show_at(BOOT_BAG_POS + Vector2(0.0, -24.0))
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
		prompt_label.text = "[E] Mac Oncesi Konus: %s" % _active_npc.npc_profile.full_name
		if _interact_bubble != null:
			_interact_bubble.show_at(_active_npc.global_position + Vector2(0.0, -24.0))
	else:
		prompt_label.visible = false
		if _interact_bubble != null:
			_interact_bubble.hide_bubble()

func _unhandled_input(event: InputEvent) -> void:
	if _coach_brief_modal != null and _coach_brief_modal.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_coach_brief_modal()
		return
	if _boot_modal != null and _boot_modal.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_boot_modal()
		return
	if player.controls_locked or CutsceneDirector.is_playing():
		return
	if event.is_action_pressed("interact"):
		if _active_target_type == &"tunnel":
			if GameState.match_played_today or GameState.is_injured():
				SoundFX.play_error()
				if GameState.is_injured():
					info_label.text = "SAKATSIN (%d Gun) — Doktor izni olmadan sahaya cikamazsin!" % GameState.injured_days_left
				return
			SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)
		elif _active_target_type == &"exit_town":
			GameState.current_zone_id = &"club_campus"
			GameState.pending_town_spawn = &"bus_stop"
			SceneTransition.change_scene(TOWN_SCENE_PATH, "chevron_wipe", 0.26)
		elif _active_target_type == &"boot_bag":
			_open_boot_modal()
		elif _active_target_type == &"npc" and _active_npc != null:
			if _active_npc.npc_profile != null and _active_npc.npc_profile.id == &"coach_main" and not GameState.match_played_today:
				_open_coach_brief_modal()
			else:
				player.controls_locked = true
				dialogue_box.open_daily_chat(_active_npc.npc_profile)

func _refresh_locker_header() -> void:
	info_label.text = "%s SOYUNMA ODASI | Rakip: %s | Taktik: %s" % [
		GameState.current_club_name, GameState.next_opponent_name, GameState.get_tactic_display_name()
	]

func _boot_icon_path(boot_id: StringName) -> String:
	match boot_id:
		&"boots_power": return "res://assets/sprites/icons/shop/boots_power.png"
		&"boots_curve": return "res://assets/sprites/icons/shop/boots_curve.png"
		&"boots_carbon": return "res://assets/sprites/icons/shop/boots_carbon.png"
		_: return "res://assets/sprites/icons/shop/boots_power.png"

func _refresh_boot_bag_visual() -> void:
	if _boot_bag_sprite == null:
		return
	var tex_path: String = _boot_icon_path(GameState.equipped_boots)
	if ResourceLoader.exists(tex_path):
		_boot_bag_sprite.texture = load(tex_path) as Texture2D
		_boot_bag_sprite.scale = Vector2(0.85, 0.85)
		_boot_bag_sprite.modulate = Color.WHITE if GameState.equipped_boots != &"" else Color(0.75, 0.78, 0.85, 0.85)
	if player != null and player.char_visual != null and GameState.player_appearance != null:
		player.char_visual.apply_appearance(GameState.player_appearance)

func _build_boot_modal() -> void:
	var hud_root: Control = get_node_or_null("LockerHUD/Root") as Control
	if hud_root == null:
		return
	_boot_modal = PanelContainer.new()
	_boot_modal.name = "LockerBootModal"
	_boot_modal.visible = false
	PixelUITheme.apply_modern_panel(_boot_modal, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	hud_root.add_child(_boot_modal)
	_boot_modal.set_anchors_preset(Control.PRESET_CENTER)
	_boot_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boot_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_boot_modal.offset_left = -126.0
	_boot_modal.offset_top = -66.0
	_boot_modal.offset_right = 126.0
	_boot_modal.offset_bottom = 66.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_boot_modal.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "KRAMPON CANTASI — MAC ONCESI SECIM"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Kapat"
	close_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(close_btn, Vector4(4.0, 1.0, 4.0, 1.0))
	close_btn.pressed.connect(_close_boot_modal)
	hdr.add_child(close_btn)

	_boot_status_lbl = Label.new()
	_boot_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boot_status_lbl.add_theme_font_size_override("font_size", 5)
	_boot_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0, 1.0))
	vb.add_child(_boot_status_lbl)

	_boot_list_box = VBoxContainer.new()
	_boot_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_boot_list_box.add_theme_constant_override("separation", 3)
	vb.add_child(_boot_list_box)

func _open_boot_modal() -> void:
	if _boot_modal == null:
		return
	player.controls_locked = true
	SoundFX.play_click()
	_rebuild_boot_modal_rows()
	_boot_modal.visible = true

func _close_boot_modal() -> void:
	if _boot_modal != null:
		_boot_modal.visible = false
	player.controls_locked = false
	SoundFX.play_click()

func _rebuild_boot_modal_rows() -> void:
	if _boot_list_box == null:
		return
	for c in _boot_list_box.get_children():
		c.queue_free()
	var owned: Array[StringName] = GameState.get_owned_boots()
	if owned.is_empty():
		_boot_status_lbl.text = "Henuz ozel kramponin yok! Spor Magazasi veya Ev PC'sinden Keskin Vurus, Falso Ustasi ya da Hafif Karbon krampon alabilirsin."
		return
	_boot_status_lbl.text = "Aktif: %s — %s" % [GameState.get_boot_display_name(), GameState.get_boot_short_perk()]
	var choices: Array[StringName] = owned.duplicate()
	choices.append(&"")
	for bid in choices:
		var row_card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(row_card, "shop_row", Vector4(4.0, 2.0, 4.0, 2.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row_card.add_child(row)

		var icon_p: String = _boot_icon_path(bid)
		if ResourceLoader.exists(icon_p):
			var ico := TextureRect.new()
			ico.custom_minimum_size = Vector2(14.0, 14.0)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = load(icon_p) as Texture2D
			if bid == &"":
				ico.modulate = Color(0.65, 0.68, 0.74, 0.85)
			row.add_child(ico)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		lbl.text = "%s — %s" % [GameState.get_boot_display_name(bid), GameState.get_boot_short_perk(bid)]
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(48.0, 0.0)
		btn.add_theme_font_size_override("font_size", 5)
		var is_active: bool = (GameState.equipped_boots == bid)
		if is_active:
			btn.text = "AKTIF"
			btn.disabled = true
			PixelUITheme.apply_primary_button(btn, Vector4(3.0, 1.0, 3.0, 1.0))
			btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42, 1.0))
		else:
			btn.text = "GIY"
			PixelUITheme.apply_secondary_button(btn, Vector4(3.0, 1.0, 3.0, 1.0))
			var cap_bid: StringName = bid
			btn.pressed.connect(func() -> void:
				GameState.equip_boots(cap_bid)
				_refresh_boot_bag_visual()
				_refresh_locker_header()
				_rebuild_boot_modal_rows()
			)
		row.add_child(btn)
		_boot_list_box.add_child(row_card)

func _on_dialogue_finished(transition_to_match: bool) -> void:
	player.controls_locked = false
	_refresh_locker_header()
	if transition_to_match:
		if GameState.is_injured():
			SoundFX.play_error()
			info_label.text = "SAKATSIN (%d Gun) — Maci tribunden izlemelisin!" % GameState.injured_days_left
			return
		SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)

func _build_coach_brief_modal() -> void:
	var hud_root: Control = get_node_or_null("LockerHUD/Root") as Control
	if hud_root == null:
		return
	_coach_brief_modal = PanelContainer.new()
	_coach_brief_modal.name = "PreMatchCoachModal"
	_coach_brief_modal.visible = false
	PixelUITheme.apply_modern_panel(_coach_brief_modal, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	hud_root.add_child(_coach_brief_modal)
	_coach_brief_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_coach_brief_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_coach_brief_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_coach_brief_modal.offset_left = -144.0
	_coach_brief_modal.offset_top = -72.0
	_coach_brief_modal.offset_right = 144.0
	_coach_brief_modal.offset_bottom = 72.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_coach_brief_modal.add_child(vb)

	var title := Label.new()
	title.text = "MAC ONCESI TAKTIK TAHTASI — HOCA KONUSMASI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 6)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	vb.add_child(title)

	var speech_box := PanelContainer.new()
	speech_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(speech_box, Vector4(5.0, 4.0, 5.0, 4.0))
	vb.add_child(speech_box)

	_coach_speech_lbl = Label.new()
	_coach_speech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_speech_lbl.add_theme_font_size_override("font_size", 5)
	_coach_speech_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	speech_box.add_child(_coach_speech_lbl)

	var tac_hdr := Label.new()
	tac_hdr.text = "SAHA ICI TAKTIK SECIMI:"
	tac_hdr.add_theme_font_size_override("font_size", 5)
	tac_hdr.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0, 1.0))
	vb.add_child(tac_hdr)

	var tac_row := HBoxContainer.new()
	tac_row.add_theme_constant_override("separation", 3)
	vb.add_child(tac_row)

	_coach_tactic_btns.clear()
	var tactics: Array[StringName] = [&"balanced", &"high_press", &"counter", &"park_bus"]
	for tid in tactics:
		var tb := Button.new()
		tb.text = GameState.get_tactic_display_name(tid)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 5)
		var cap_tid: StringName = tid
		tb.pressed.connect(func() -> void:
			SoundFX.play_click()
			GameState.active_match_tactic = cap_tid
			_sync_coach_brief_tactic_ui()
			_refresh_locker_header()
		)
		tac_row.add_child(tb)
		_coach_tactic_btns[tid] = tb

	_coach_tactic_desc_lbl = Label.new()
	_coach_tactic_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_tactic_desc_lbl.add_theme_font_size_override("font_size", 5)
	_coach_tactic_desc_lbl.add_theme_color_override("font_color", Color(0.74, 0.96, 0.78, 1.0))
	vb.add_child(_coach_tactic_desc_lbl)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	vb.add_child(foot)

	var stay_btn := Button.new()
	stay_btn.text = "Soyunma Odasinda Kal"
	stay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(stay_btn, Vector4(4.0, 2.0, 4.0, 2.0))
	stay_btn.pressed.connect(_close_coach_brief_modal)
	foot.add_child(stay_btn)

	var kickoff_btn := Button.new()
	kickoff_btn.text = "Taktigi Onayla & Sahaya Cik!"
	kickoff_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kickoff_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_primary_button(kickoff_btn, Vector4(4.0, 2.0, 4.0, 2.0))
	kickoff_btn.pressed.connect(func() -> void:
		_close_coach_brief_modal()
		if GameState.match_played_today or GameState.is_injured():
			SoundFX.play_error()
			return
		SoundFX.play_confirm()
		SceneTransition.change_scene(MATCH_SCENE_PATH, "diamonds_diagonal", 0.28)
	)
	foot.add_child(kickoff_btn)

func _open_coach_brief_modal() -> void:
	if _coach_brief_modal == null or not is_inside_tree():
		return
	_pre_match_brief_shown = true
	player.controls_locked = true
	_sync_coach_brief_tactic_ui()
	var coach_name: String = "Teknik Direktor"
	var coach_prof: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
	if coach_prof != null:
		coach_name = coach_prof.full_name
	var speech: String = UniverseDB.generate_coach_talk({
		"phase": "pre_match",
		"opponent": GameState.next_opponent_name,
		"tactic": GameState.get_tactic_display_name(),
		"tactic_id": GameState.active_match_tactic,
		"squad_role": GameState.get_squad_role(),
		"manager_trust": GameState.manager_trust
	})
	_coach_speech_lbl.text = "%s: \"%s\"" % [coach_name, speech]
	_coach_brief_modal.visible = true
	SoundFX.play_click()

func _close_coach_brief_modal() -> void:
	if _coach_brief_modal != null:
		_coach_brief_modal.visible = false
	player.controls_locked = false
	_refresh_locker_header()

func _sync_coach_brief_tactic_ui() -> void:
	for tid_v in _coach_tactic_btns.keys():
		var tid: StringName = tid_v as StringName
		var btn: Button = _coach_tactic_btns[tid] as Button
		if btn == null:
			continue
		if GameState.active_match_tactic == tid:
			PixelUITheme.apply_primary_button(btn, Vector4(3.0, 2.0, 3.0, 2.0))
			btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42, 1.0))
		else:
			PixelUITheme.apply_secondary_button(btn, Vector4(3.0, 2.0, 3.0, 2.0))
			btn.remove_theme_color_override("font_color")
	if _coach_tactic_desc_lbl != null:
		_coach_tactic_desc_lbl.text = GameState.get_tactic_description(GameState.active_match_tactic)
