extends CanvasLayer

signal cutscene_finished(transition_to_match: bool)

const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const LETTERBOX_TOP_H: float = 18.0
const LETTERBOX_BOT_H: float = 14.0
const CUTSCENE_WALK_SCALE: float = 0.54

var _top_bar: ColorRect = null
var _bot_bar: ColorRect = null
var _flash_rect: ColorRect = null
var _playing: bool = false

var _guest_appearances: Dictionary = {}
var _active_actors: Dictionary = {}       # alias -> { "node": Node2D, "visual": ProceduralCharacter, "is_temp": bool, "orig_pos": Vector2 }
var _active_props: Dictionary = {}        # prop_id -> Node2D (sahne sonunda otomatik silinen gecici prop'lar)
var _active_camera: Camera2D = null
var _orig_cam_offset: Vector2 = Vector2.ZERO
var _active_player: TownPlayer = null
var _active_ctx: Dictionary = {}
var _pending_match_transition: bool = false

func _ready() -> void:
	layer = 40
	_build_overlay_ui()

func _build_overlay_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_top_bar = ColorRect.new()
	_top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_top = -LETTERBOX_TOP_H
	_top_bar.offset_bottom = 0.0
	_top_bar.color = Color(0.02, 0.03, 0.06, 0.96)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top_bar)

	_bot_bar = ColorRect.new()
	_bot_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bot_bar.offset_top = 0.0
	_bot_bar.offset_bottom = LETTERBOX_BOT_H
	_bot_bar.color = Color(0.02, 0.03, 0.06, 0.96)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bot_bar)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash_rect)

func is_playing() -> bool:
	return _playing

# Hem yürüyen 16x16 konuk aktörler hem de 64x64 portreler için 1-1 aynı CharacterAppearance üretir!
func resolve_speaker_appearance(quest_id: String, spk_key: String, bound_npc_id: StringName = &"") -> CharacterAppearance:
	var k: String = spk_key.to_lower().strip_edges()
	if k.is_empty() or k == "narrator" or k == "system":
		return null
	if k == "player":
		return GameState.player_appearance

	if k == "teammate" or k == "bound_npc":
		var bn: NPCProfile = UniverseDB.find_npc_by_id(bound_npc_id)
		if bn == null:
			bn = UniverseDB.find_npc_by_id(&"mate_nightlife")
		if bn != null and bn.appearance != null:
			return bn.appearance

	var role_map: Dictionary = {
		"coach": &"coach_main",
		"captain": &"capt_main",
		"barista": &"barista_main",
		"journalist": &"press_main",
		"press": &"press_main",
		"agent": &"agent_main",
		"chairman": &"chairman_main",
		"shopkeeper": &"shop_owner",
		"striker": &"mate_striker",
		"cafe_host": &"cafe2_host",
		"bistro_host": &"bistro_host",
		"father": &"father_main",
		"baba": &"father_main",
		"romance_reporter": &"romance_reporter",
		"romance_musician": &"romance_musician"
	}
	if role_map.has(k):
		var found: NPCProfile = UniverseDB.find_npc_by_id(role_map[k] as StringName)
		if found != null and found.appearance != null:
			return found.appearance

	var cache_key: String = "%s:%s" % [quest_id, k]
	if _guest_appearances.has(cache_key):
		return _guest_appearances[cache_key] as CharacterAppearance

	var seed_v: int = absi(cache_key.hash()) % 999999
	var guest: CharacterAppearance = null
	if k == "lover":
		# Hikayedeki "koyu yeşil montlu adam" ile birebir eşleşen görünüm!
		guest = CharacterAppearance.create_random(Color(0.14, 0.36, 0.22, 1.0), Color(0.18, 0.20, 0.26, 1.0), seed_v, false, &"coach", true)
		guest.body_idx = 0 # coat_tint (koyu yeşil mont!)
	elif k == "wife":
		guest = CharacterAppearance.create_random(Color(0.58, 0.28, 0.44, 1.0), Color(0.20, 0.22, 0.30, 1.0), seed_v, true, &"smart", true)
	elif k == "ex_girlfriend":
		guest = CharacterAppearance.create_random(Color(0.24, 0.56, 0.68, 1.0), Color(0.22, 0.24, 0.32, 1.0), seed_v, true, &"casual", true)
	elif k == "bar_girl":
		guest = CharacterAppearance.create_random(Color(0.86, 0.36, 0.62, 1.0), Color(0.18, 0.18, 0.26, 1.0), seed_v, true, &"casual", true)
	elif k == "old_friend":
		guest = CharacterAppearance.create_random(Color(0.36, 0.42, 0.34, 1.0), Color(0.20, 0.22, 0.26, 1.0), seed_v, false, &"coach", false)
		guest.hair_idx = 0
		guest.hair_color_idx = 5
		guest.beard_idx = 2
	elif k == "vet_player":
		guest = CharacterAppearance.create_random(Color(0.16, 0.52, 0.95, 1.0), Color(0.92, 0.95, 0.98, 1.0), seed_v, false, &"kit", false)
		guest.hair_idx = 2
		guest.beard_idx = 4
	elif k == "kit_man":
		guest = CharacterAppearance.create_random(Color(0.28, 0.34, 0.44, 1.0), Color(0.18, 0.20, 0.26, 1.0), seed_v, false, &"coach", true)
		guest.hair_color_idx = 5
	elif k == "uncle":
		guest = CharacterAppearance.create_random(Color(0.42, 0.30, 0.22, 1.0), Color(0.22, 0.20, 0.24, 1.0), seed_v, false, &"coach", true)
		guest.hair_idx = 0
		guest.hair_color_idx = 5
		guest.beard_idx = 3
	elif k == "eng_lover":
		guest = CharacterAppearance.create_random(Color(0.28, 0.56, 0.78, 1.0), Color(0.20, 0.22, 0.28, 1.0), seed_v, false, &"casual", false)
		guest.hair_idx = 2
		guest.beard_idx = 0
	elif k == "eng_2":
		guest = CharacterAppearance.create_random(Color(0.68, 0.56, 0.24, 1.0), Color(0.22, 0.24, 0.30, 1.0), seed_v, false, &"casual", true)
		guest.hair_idx = 0
		guest.beard_idx = 1
	elif k == "eng_3":
		guest = CharacterAppearance.create_random(Color(0.72, 0.24, 0.26, 1.0), Color(0.18, 0.19, 0.24, 1.0), seed_v, false, &"casual", false)
		guest.hair_idx = 1
		guest.beard_idx = 2
	elif k == "eng_4":
		guest = CharacterAppearance.create_random(Color(0.34, 0.50, 0.38, 1.0), Color(0.22, 0.23, 0.28, 1.0), seed_v, false, &"casual", false)
		guest.hair_idx = 3
		guest.beard_idx = 0
	elif k == "hearse_girl":
		guest = CharacterAppearance.create_random(Color(0.16, 0.20, 0.28, 1.0), Color(0.12, 0.14, 0.18, 1.0), seed_v, true, &"smart", false)
		guest.hair_idx = 5
	elif k == "suited_1" or k == "suited_2":
		guest = CharacterAppearance.create_random(Color(0.12, 0.13, 0.17, 1.0), Color(0.09, 0.10, 0.13, 1.0), seed_v, false, &"smart", false)
		guest.hair_idx = 1 if k == "suited_1" else 0
		guest.beard_idx = 4 if k == "suited_1" else 2
	elif k == "club_pal":
		guest = CharacterAppearance.create_random(Color(0.46, 0.26, 0.68, 1.0), Color(0.16, 0.16, 0.24, 1.0), seed_v, false, &"casual", false)
		guest.hair_idx = 3
		guest.beard_idx = 1
		guest.headwear_id = &"headset"
	elif k == "shaman_uncle":
		guest = CharacterAppearance.create_random(Color(0.48, 0.24, 0.56, 1.0), Color(0.18, 0.16, 0.24, 1.0), seed_v, false, &"coach", false)
		guest.hair_idx = 3
		guest.hair_color_idx = 5
		guest.beard_idx = 5 # Uzun kir sakal
	elif k == "rock_aunty_1" or k == "rock_aunty_2":
		var aunty_top: Color = Color(0.68, 0.22, 0.34, 1.0) if k == "rock_aunty_1" else Color(0.22, 0.52, 0.58, 1.0)
		guest = CharacterAppearance.create_random(aunty_top, Color(0.20, 0.20, 0.26, 1.0), seed_v, true, &"smart", k == "rock_aunty_1")
		guest.hair_idx = 4 if k == "rock_aunty_1" else 5
		if guest.accessory_idx == 0:
			guest.accessory_idx = 5 if k == "rock_aunty_1" else 6
	elif k == "secretary":
		guest = CharacterAppearance.create_random(Color(0.24, 0.36, 0.56, 1.0), Color(0.18, 0.20, 0.26, 1.0), seed_v, true, &"uniform", false)
		guest.body_idx = 0
		guest.hair_idx = 5
		guest.accessory_idx = 6
	elif k == "doctor":
		guest = CharacterAppearance.create_random(Color(0.92, 0.96, 0.98, 1.0), Color(0.22, 0.42, 0.56, 1.0), seed_v, false, &"doctor", true)
		guest.hair_idx = 8 # Yan ayrim
		guest.beard_idx = 2
		guest.accessory_idx = 1 # Doktor altin gozluk
	elif k == "wallet_owner":
		guest = CharacterAppearance.create_random(Color(0.46, 0.36, 0.26, 1.0), Color(0.22, 0.22, 0.26, 1.0), seed_v, false, &"coach", true)
		guest.hair_idx = 0
		guest.hair_color_idx = 5
		guest.beard_idx = 3
	elif k == "nephew":
		# Fosforlu #99 antrenman yeleği + kulüp şortu — mahcup genç gurme çırak!
		guest = CharacterAppearance.create_random(Color(0.68, 0.94, 0.22, 1.0), Color(0.16, 0.34, 0.72, 1.0), seed_v, false, &"bib", false)
		guest.hair_idx = 3
		guest.beard_idx = 0
	elif k == "nephew_baker":
		var base_nep_seed: int = absi(("%s:nephew" % quest_id).hash()) % 999999
		guest = CharacterAppearance.create_random(Color(0.94, 0.94, 0.96, 1.0), Color(0.20, 0.18, 0.22, 1.0), base_nep_seed, false, &"chef", false)
		guest.body_idx = 0 # Beyaz sef onlugu (outfit_chef_white)
		guest.hair_idx = 3
		guest.beard_idx = 0
		guest.headwear_id = &"chef_hat" # Beyaz asci sapkasi
	elif k == "loan_shark" or k == "shadow_fixer":
		guest = CharacterAppearance.create_random(Color(0.11, 0.12, 0.16, 1.0), Color(0.08, 0.08, 0.11, 1.0), seed_v, false, &"suit", false)
		guest.hair_idx = 9 if k == "loan_shark" else 2 # Joleli / tras
		guest.beard_idx = 4 if k == "loan_shark" else 2
		guest.accessory_idx = 2 if k == "loan_shark" else 4 # Gunes gozlugu / yuz izi
	elif k == "tabloid_rep":
		guest = CharacterAppearance.create_random(Color(0.76, 0.26, 0.42, 1.0), Color(0.18, 0.20, 0.28, 1.0), seed_v, true, &"smart", true)
		guest.hair_idx = 4
	elif k == "herbalist":
		# Kasaba aktari ("Kudret Ozu" ureticisi): zumrut yesili yelek, gozluk ve neseli biyik
		guest = CharacterAppearance.create_random(Color(0.16, 0.56, 0.30, 1.0), Color(0.20, 0.22, 0.26, 1.0), seed_v, false, &"coach", true)
		guest.hair_idx = 2
		guest.beard_idx = 3
		guest.accessory_idx = 1
	elif k == "old_man":
		# 68 yasinda yalniz mahalle amcasi: sade toprak tonu hirka, kir sac ve kisa biyik
		guest = CharacterAppearance.create_random(Color(0.48, 0.42, 0.34, 1.0), Color(0.24, 0.24, 0.28, 1.0), seed_v, false, &"coach", false)
		guest.hair_idx = 0
		guest.hair_color_idx = 5
		guest.beard_idx = 2
		guest.accessory_idx = 0
	elif k == "old_man_groom":
		# Ayni amcanin Perde 4-5'teki lacivert damatlik hali (birebir yuz/ten tohumu!)
		var base_om_seed: int = absi(("%s:old_man" % quest_id).hash()) % 999999
		guest = CharacterAppearance.create_random(Color(0.14, 0.24, 0.46, 1.0), Color(0.10, 0.14, 0.24, 1.0), base_om_seed, false, &"suit", false)
		guest.hair_idx = 0
		guest.hair_color_idx = 5
		guest.beard_idx = 2
		guest.accessory_idx = 0
	elif k == "bride_aunty":
		# 65 yasinda neseli gelin hanim: krem/fildisi zarif ceket, kir kut sac ve altin kupe
		guest = CharacterAppearance.create_random(Color(0.92, 0.86, 0.88, 1.0), Color(0.28, 0.24, 0.30, 1.0), seed_v, true, &"smart", false)
		guest.hair_idx = 5
		guest.hair_color_idx = 5
		guest.accessory_idx = 5
	else:
		var is_fem: bool = (k.contains("wife") or k.contains("gf") or k.contains("girl") or k.contains("woman") or k.contains("sister") or k.contains("aunty"))
		var style: StringName = &"smart" if (k.contains("lawyer") or k.contains("doctor")) else &"casual"
		guest = CharacterAppearance.create_random(Color(0.45, 0.42, 0.62, 1.0), Color(0.24, 0.26, 0.34, 1.0), seed_v, is_fem, style, true)

	_guest_appearances[cache_key] = guest
	return guest

func play_street_event_cutscene(event_data: Dictionary, bot_npc: NPCProfile, ctx: Dictionary) -> void:
	if event_data.is_empty() or _playing:
		return
	_playing = true
	_pending_match_transition = false
	_active_ctx = ctx
	_active_actors.clear()
	_clear_active_props()

	var eid: String = str(event_data.get("id", "se_event"))
	var qid: String = "se_" + eid
	var ev_title: String = str(event_data.get("title", "Sokak Olayi"))
	var origin: Vector2 = ctx.get("origin", Vector2.ZERO) as Vector2
	var dlg_box: StoryDialogueBox = ctx.get("dialogue_box", null) as StoryDialogueBox

	_active_player = ctx.get("player", null) as TownPlayer
	_active_camera = ctx.get("camera", null) as Camera2D
	if _active_camera != null:
		_orig_cam_offset = _active_camera.offset

	if _active_player != null:
		_active_player.controls_locked = true
		_active_player.cutscene_controlled = true
		if origin == Vector2.ZERO:
			origin = _active_player.global_position
		_active_actors["player"] = {
			"node": _active_player,
			"visual": _active_player.char_visual,
			"is_temp": false,
			"orig_pos": _active_player.global_position
		}

	# Etkileşimdeki gerçek bot sahnede varsa doğrudan "bot" aktörü olarak bağla
	var bot_node: Node2D = ctx.get("bot_node", null) as Node2D
	var bot_vis: ProceduralCharacter = ctx.get("bot_visual", null) as ProceduralCharacter
	if bot_node != null and is_instance_valid(bot_node):
		_active_actors["bot"] = {
			"node": bot_node,
			"visual": bot_vis,
			"is_temp": false,
			"orig_pos": bot_node.global_position
		}
		if bot_npc != null and bot_npc.appearance != null:
			_guest_appearances["%s:bot" % qid] = bot_npc.appearance

	# Olay JSON'unda tanımlı ek figüranların görünümlerini hazırla (16x16 + 64x64 portre birebir!)
	var actor_names: Dictionary = {
		"player": GameState.player_name,
		"narrator": "ANLATICI",
		"bot": bot_npc.full_name if bot_npc != null else "Kasabali"
	}
	var actors_def: Dictionary = event_data.get("actors", {}) as Dictionary
	for a_key_v in actors_def.keys():
		var a_key: String = str(a_key_v)
		var ad: Dictionary = actors_def[a_key_v] as Dictionary
		actor_names[a_key] = str(ad.get("name", a_key.capitalize()))
		var is_f: bool = bool(ad.get("is_female", false))
		var sty: StringName = StringName(str(ad.get("style", "casual")))
		var top_c: Color = Color.from_string(str(ad.get("top_color", "#4c6fa8")), Color(0.30, 0.44, 0.66, 1.0))
		var bot_c: Color = Color.from_string(str(ad.get("bottom_color", "#2b2f3f")), Color(0.18, 0.20, 0.28, 1.0))
		var seed_a: int = absi((qid + ":" + a_key).hash()) % 999999
		var app: CharacterAppearance = CharacterAppearance.create_random(top_c, bot_c, seed_a, is_f, sty, bool(ad.get("glasses", false)))
		if ad.has("hair_idx"):
			app.hair_idx = clampi(int(ad["hair_idx"]), 0, CharacterAppearance.HAIR_STYLES.size() - 1)
		if ad.has("beard_idx") and not is_f:
			app.beard_idx = clampi(int(ad["beard_idx"]), 0, CharacterAppearance.BEARD_KEYS.size() - 1)
		if ad.has("hair_color_idx"):
			app.hair_color_idx = int(ad["hair_color_idx"])
		_guest_appearances["%s:%s" % [qid, a_key]] = app

	# Başlangıç figüranlarını (place / spawn) perde inmeden önce yerleştir
	var seq: Array = event_data.get("mini_cutscene", []) as Array
	var prestaged: int = 0
	for step_v in seq:
		if not (step_v is Dictionary):
			break
		var st: Dictionary = step_v as Dictionary
		var op: String = str(st.get("op", ""))
		if op == "spawn" or op == "place":
			await _execute_mini_step(st, qid, origin)
			prestaged += 1
		else:
			break

	GameState.last_street_event_day = GameState.total_days
	if not eid.is_empty():
		GameState.add_flag("se_done_" + eid)

	await _animate_letterbox(true)
	await get_tree().create_timer(0.18).timeout

	var fake_pkt: Dictionary = {
		"quest_id": qid,
		"quest_title": ev_title,
		"bound_npc_id": bot_npc.id if bot_npc != null else &""
	}

	var choices: Array = event_data.get("choices", []) as Array
	var formatted_choices: Array = []
	for ch_v in choices:
		if ch_v is Dictionary:
			var ch_d: Dictionary = (ch_v as Dictionary).duplicate(true)
			ch_d["label"] = UniverseDB.format_bot_text(str(ch_d.get("label", "Sec")), bot_npc)
			formatted_choices.append(ch_d)

	var last_say_idx: int = -1
	for idx in range(seq.size()):
		var sv: Variant = seq[idx]
		if sv is Dictionary and str((sv as Dictionary).get("op", "say")) == "say":
			last_say_idx = idx

	var picked_choice: Dictionary = {}
	var just_spoke: bool = false
	for idx in range(prestaged, seq.size()):
		if not is_inside_tree():
			break
		var st: Dictionary = seq[idx] as Dictionary
		var op: String = str(st.get("op", "say"))
		if op == "say":
			if dlg_box != null:
				_bot_bar.visible = false
				var spk_k: String = str(st.get("speaker", "bot"))
				var say_step: Dictionary = {
					"speaker_key": spk_k,
					"speaker_name": str(actor_names.get(spk_k, spk_k)),
					"mood": str(st.get("mood", "")),
					"text": UniverseDB.format_bot_text(str(st.get("text", "")), bot_npc)
				}
				var attach_ch: Array = formatted_choices if (idx == last_say_idx and not formatted_choices.is_empty()) else []
				var res: Dictionary = await dlg_box.play_cutscene_line(fake_pkt, say_step, attach_ch)
				if res.has("choice") and res["choice"] is Dictionary:
					picked_choice = res["choice"] as Dictionary
				just_spoke = true
		else:
			if dlg_box != null and dlg_box.visible:
				dlg_box.hide_cutscene_box()
			_bot_bar.visible = true
			if just_spoke:
				just_spoke = false
				await get_tree().create_timer(0.16).timeout
			await _execute_mini_step(st, qid, origin)

	if last_say_idx == -1 and not formatted_choices.is_empty() and dlg_box != null:
		_bot_bar.visible = false
		var prompt_say: Dictionary = {
			"speaker_key": "player",
			"speaker_name": GameState.player_name,
			"mood": "dusunuyor",
			"text": "..."
		}
		var res2: Dictionary = await dlg_box.play_cutscene_line(fake_pkt, prompt_say, formatted_choices)
		if res2.has("choice") and res2["choice"] is Dictionary:
			picked_choice = res2["choice"] as Dictionary

	var followup_quest_id: String = ""
	if not picked_choice.is_empty():
		if dlg_box != null and dlg_box.visible:
			dlg_box.hide_cutscene_box()
		_bot_bar.visible = true

		var eff: Variant = picked_choice.get("effects", {})
		if eff is Dictionary:
			followup_quest_id = UniverseDB.apply_street_event_effects(eff as Dictionary, bot_npc)

		var outro: Array = picked_choice.get("outro_sequence", []) as Array
		for o_v in outro:
			if not is_inside_tree():
				break
			if not (o_v is Dictionary):
				continue
			var ost: Dictionary = o_v as Dictionary
			var oop: String = str(ost.get("op", "say"))
			if oop == "say":
				if dlg_box != null:
					_bot_bar.visible = false
					var ospk: String = str(ost.get("speaker", "bot"))
					var osay: Dictionary = {
						"speaker_key": ospk,
						"speaker_name": str(actor_names.get(ospk, ospk)),
						"mood": str(ost.get("mood", "")),
						"text": UniverseDB.format_bot_text(str(ost.get("text", "")), bot_npc)
					}
					await dlg_box.play_cutscene_line(fake_pkt, osay, [])
			else:
				if dlg_box != null and dlg_box.visible:
					dlg_box.hide_cutscene_box()
				_bot_bar.visible = true
				await _execute_mini_step(ost, qid, origin)

		var out_txt: String = UniverseDB.format_bot_text(str(picked_choice.get("outcome_text", "")), bot_npc)
		if not out_txt.is_empty() and dlg_box != null and is_inside_tree():
			_bot_bar.visible = false
			var final_say: Dictionary = {
				"speaker_key": "narrator",
				"speaker_name": "SONUC",
				"mood": str(picked_choice.get("mood", "")),
				"text": out_txt
			}
			await dlg_box.play_cutscene_line(fake_pkt, final_say, [])

	if dlg_box != null:
		dlg_box.hide_cutscene_box()
	_bot_bar.visible = true

	var saved_ctx: Dictionary = _active_ctx
	await _teardown_cutscene()

	if not followup_quest_id.is_empty() and is_inside_tree():
		var pkt: Dictionary = QuestDirector.start_quest_by_id(
			followup_quest_id,
			{ "bot_name": bot_npc.full_name if bot_npc != null else "Kasabali" },
			bot_npc
		)
		if not pkt.is_empty():
			if (pkt.get("sequence", []) as Array).is_empty() and dlg_box != null:
				if saved_ctx.has("player") and saved_ctx["player"] is TownPlayer:
					(saved_ctx["player"] as TownPlayer).controls_locked = true
				dlg_box.open_quest_packet(pkt)
			else:
				play_quest_cutscene(pkt, saved_ctx)

func _resolve_mini_pos(val: Variant, origin: Vector2) -> Vector2:
	if val is Array:
		var arr: Array = val as Array
		if arr.size() >= 2:
			return origin + Vector2(float(arr[0]), float(arr[1]))
	var s: String = str(val)
	if s == "origin":
		return origin
	if s == "player" and _active_player != null and is_instance_valid(_active_player):
		return _active_player.global_position
	return _resolve_anchor(s)

func _execute_mini_step(step: Dictionary, qid: String, origin: Vector2) -> void:
	var op: String = str(step.get("op", ""))
	match op:
		"spawn_prop":
			_spawn_cutscene_prop(step)

		"despawn_prop":
			var pid: String = str(step.get("id", "prop"))
			if _active_props.has(pid):
				var pnd: Node = _active_props[pid] as Node
				if is_instance_valid(pnd):
					pnd.queue_free()
				_active_props.erase(pid)

		"spawn":
			var alias: String = str(step.get("actor", "guest"))
			var pos: Vector2 = _resolve_mini_pos(step.get("at", "origin"), origin)
			_ensure_actor(alias, qid, &"", pos)
			if step.has("face"):
				_face_actor(alias, str(step["face"]), str(step.get("toward", "")))
			if step.has("pose"):
				_pose_actor(alias, StringName(str(step["pose"])))
		"place":
			var alias: String = str(step.get("actor", "player"))
			var pos: Vector2 = _resolve_mini_pos(step.get("at", "origin"), origin)
			var a: Dictionary = _ensure_actor(alias, qid, &"", pos)
			if not a.is_empty() and is_instance_valid(a["node"] as Node):
				var nd: Node2D = a["node"] as Node2D
				nd.global_position = pos
				nd.reset_physics_interpolation()
			if step.has("face"):
				_face_actor(alias, str(step["face"]), str(step.get("toward", "")))
			if step.has("pose"):
				_pose_actor(alias, StringName(str(step["pose"])))
		"walk":
			var alias: String = str(step.get("actor", "player"))
			var target_pos: Vector2 = _resolve_mini_pos(step.get("to", "origin"), origin)
			var speed: float = float(step.get("speed", 58.0))
			if bool(step.get("wait", true)):
				await _walk_actor_to(alias, target_pos, speed, false)
			else:
				_walk_actor_to(alias, target_pos, speed, false)
		"run":
			var alias: String = str(step.get("actor", "guest"))
			var target_pos: Vector2 = _resolve_mini_pos(step.get("to", "origin"), origin)
			var speed: float = float(step.get("speed", 112.0))
			if bool(step.get("wait", true)):
				await _walk_actor_to(alias, target_pos, speed, true)
			else:
				_walk_actor_to(alias, target_pos, speed, true)
		"jump":
			var alias: String = str(step.get("actor", "guest"))
			await _hop_actor(alias, float(step.get("height", 7.0)))
		"camera":
			if _active_camera != null:
				var target_pos: Vector2 = _resolve_mini_pos(step.get("to", "origin"), origin)
				var cam_base: Vector2 = _active_camera.global_position - _active_camera.offset
				var desired_off: Vector2 = target_pos - cam_base
				var dur: float = maxf(float(step.get("dur", 0.45)), 0.35)
				var tw := create_tween()
				tw.tween_property(_active_camera, "offset", desired_off, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
				await tw.finished
		_:
			await _execute_action(step, qid, &"")

func _hop_actor(alias: String, height: float = 7.0) -> void:
	if not _active_actors.has(alias):
		return
	var entry: Dictionary = _active_actors[alias] as Dictionary
	var vis: Node2D = entry["visual"] as Node2D
	if vis == null or not is_instance_valid(vis):
		return
	var orig_y: float = vis.position.y
	var tw := create_tween()
	tw.tween_property(vis, "position:y", orig_y - height, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(vis, "position:y", orig_y, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

func play_quest_cutscene(packet: Dictionary, ctx: Dictionary) -> void:
	if packet.is_empty():
		return
	if _playing:
		return
	_playing = true
	_pending_match_transition = false
	_active_ctx = ctx
	_active_actors.clear()
	_clear_active_props()

	_active_player = ctx.get("player", null) as TownPlayer
	_active_camera = ctx.get("camera", null) as Camera2D
	if _active_camera != null:
		_orig_cam_offset = _active_camera.offset

	if _active_player != null:
		_active_player.controls_locked = true
		_active_player.cutscene_controlled = true
		_active_actors["player"] = {
			"node": _active_player,
			"visual": _active_player.char_visual,
			"is_temp": false,
			"orig_pos": _active_player.global_position
		}

	# Sahnede hali hazırda bulunan bağlı NPC'yi ve ana kadro rollerini (father, chairman, agent, coach, captain vb.) bağla!
	var bound_id: StringName = packet.get("bound_npc_id", &"") as StringName
	var scene_npcs: Array = ctx.get("npcs", []) as Array
	var id_to_aliases: Dictionary = {
		&"father_main": ["father", "baba"],
		&"chairman_main": ["chairman"],
		&"agent_main": ["agent"],
		&"coach_main": ["coach"],
		&"capt_main": ["captain"],
		&"barista_main": ["barista"],
		&"cafe2_host": ["cafe_host"],
		&"bistro_host": ["bistro_host"],
		&"old_friend_temp": ["old_friend"],
		&"eng_lover_temp": ["eng_lover"],
		&"nephew_temp": ["nephew"],
		&"nephew_bistro_npc": ["nephew_baker"],
		&"press_main": ["press", "journalist"],
		&"shop_owner": ["shopkeeper"],
		&"mate_striker": ["striker"]
	}
	for n_v in scene_npcs:
		if not (n_v is TownNPC):
			continue
		var tn: TownNPC = n_v as TownNPC
		if tn.npc_profile == null:
			continue
		var entry_tpl: Dictionary = {
			"node": tn,
			"visual": tn.get_visual(),
			"is_temp": false,
			"orig_pos": tn.global_position
		}
		if not _active_actors.has("teammate") and (tn.npc_profile.id == bound_id or (bound_id == &"" and tn.npc_profile.id == &"mate_nightlife")):
			_active_actors["teammate"] = entry_tpl.duplicate()
		if id_to_aliases.has(tn.npc_profile.id):
			for al in (id_to_aliases[tn.npc_profile.id] as Array):
				var al_s: String = str(al)
				if not _active_actors.has(al_s):
					_active_actors[al_s] = entry_tpl.duplicate()

	# İlk düğümün açılış yerleşimlerini (place / spawn) sahne geçiş perdesi açılmadan hemen önce yerleştir
	# böylece kapı/geçiş açıldığında karakterler zıplamadan masada/sahada hazır görünür!
	var prestaged_count: int = _prestage_opening_actors(packet)
	if _active_camera != null and is_instance_valid(_active_camera):
		_active_camera.reset_smoothing()

	# Sahne geçiş perdesi (SceneTransition) kapanıp açılana kadar bekle ki sinematik perdenin arkasında oynamasın!
	var tr_guard: float = 0.0
	while SceneTransition.is_transitioning() and is_inside_tree() and tr_guard < 3.0:
		tr_guard += 1.0 / maxf(float(Engine.physics_ticks_per_second), 30.0)
		await get_tree().physics_frame

	await _animate_letterbox(true)
	await get_tree().create_timer(0.35).timeout
	await _run_packet_chain(packet, prestaged_count)
	await _teardown_cutscene()

func _prestage_opening_actors(packet: Dictionary) -> int:
	var steps: Array = packet.get("sequence", []) as Array
	if steps.is_empty():
		return 0
	var qid: String = str(packet.get("quest_id", ""))
	var bound_id: StringName = packet.get("bound_npc_id", &"") as StringName
	var count: int = 0
	for step_v in steps:
		if not (step_v is Dictionary):
			break
		var step: Dictionary = step_v as Dictionary
		var op: String = str(step.get("op", ""))
		if op == "spawn_prop":
			_spawn_cutscene_prop(step)
			count += 1
		elif op == "place" or op == "spawn":
			var alias: String = str(step.get("actor", "player" if op == "place" else "guest"))
			var pos: Vector2 = _resolve_anchor(str(step.get("at", "center")))
			var a: Dictionary = _ensure_actor(alias, qid, bound_id, pos)
			if not a.is_empty() and is_instance_valid(a["node"] as Node):
				var nd: Node2D = a["node"] as Node2D
				nd.global_position = pos
				nd.reset_physics_interpolation()
			if step.has("face"):
				_face_actor(alias, str(step["face"]), str(step.get("toward", "")))
			if step.has("pose"):
				_pose_actor(alias, StringName(str(step["pose"])))
			count += 1
		else:
			break
	return count

func _run_packet_chain(start_packet: Dictionary, skip_first_steps: int = 0) -> void:
	var cur_pkt: Dictionary = start_packet
	var dlg_box: StoryDialogueBox = _active_ctx.get("dialogue_box", null) as StoryDialogueBox
	var is_first_pkt: bool = true

	while not cur_pkt.is_empty():
		var qid: String = str(cur_pkt.get("quest_id", ""))
		var bound_id: StringName = cur_pkt.get("bound_npc_id", &"") as StringName

		# Adım dizisini al (yeni 'sequence' varsa onu, yoksa geriye dönük 'dialogue' satırlarını çalıştır)
		var steps: Array = cur_pkt.get("sequence", []) as Array
		if steps.is_empty():
			for d_v in (cur_pkt.get("dialogue", []) as Array):
				if d_v is Dictionary:
					var d_item: Dictionary = (d_v as Dictionary).duplicate()
					d_item["op"] = "say"
					steps.append(d_item)

		var choices: Array = cur_pkt.get("choices", []) as Array
		var last_say_idx: int = -1
		for idx in range(steps.size()):
			var st: Dictionary = steps[idx] as Dictionary
			if str(st.get("op", "say")) == "say":
				last_say_idx = idx

		var start_idx: int = skip_first_steps if is_first_pkt else 0
		is_first_pkt = false
		var just_spoke: bool = false
		var picked_choice: Dictionary = {}
		for idx in range(start_idx, steps.size()):
			if not is_inside_tree():
				return
			var step: Dictionary = steps[idx] as Dictionary
			var op: String = str(step.get("op", "say"))
			if op == "say":
				if dlg_box != null:
					_bot_bar.visible = false
					var attach_choices: Array = choices if (idx == last_say_idx and not choices.is_empty()) else []
					var res: Dictionary = await dlg_box.play_cutscene_line(cur_pkt, step, attach_choices)
					if res.has("choice") and res["choice"] is Dictionary:
						picked_choice = res["choice"] as Dictionary
					just_spoke = true
			else:
				if dlg_box != null and dlg_box.visible:
					dlg_box.hide_cutscene_box()
				_bot_bar.visible = true
				if just_spoke:
					just_spoke = false
					await get_tree().create_timer(0.24).timeout
				await _execute_action(step, qid, bound_id)

		# Eğer diyalogsuz sadece aksiyon + seçim olan bir düğümse seçimleri göster
		if last_say_idx == -1 and not choices.is_empty() and dlg_box != null:
			_bot_bar.visible = false
			var dummy_say: Dictionary = {
				"speaker_key": "player",
				"speaker_name": GameState.player_name,
				"mood": "thinking",
				"text": "..."
			}
			var res2: Dictionary = await dlg_box.play_cutscene_line(cur_pkt, dummy_say, choices)
			if res2.has("choice") and res2["choice"] is Dictionary:
				picked_choice = res2["choice"] as Dictionary

		if dlg_box != null:
			dlg_box.hide_cutscene_box()
		_bot_bar.visible = true

		# Düğüm veya seçim efektlerini uygula ve sonraki düğüme (next) geç
		var next_id: String = ""
		if not picked_choice.is_empty():
			if picked_choice.has("effects") and picked_choice["effects"] is Dictionary:
				var eff_res: Dictionary = QuestDirector.apply_node_or_choice_effects(qid, picked_choice["effects"] as Dictionary)
				if bool(eff_res.get("transition_to_match", false)):
					_pending_match_transition = true
			var nv: Variant = picked_choice.get("next", null)
			if nv != null:
				next_id = str(nv)
		else:
			var node_eff: Variant = cur_pkt.get("effects", {})
			if node_eff is Dictionary and not (node_eff as Dictionary).is_empty():
				var eff_res2: Dictionary = QuestDirector.apply_node_or_choice_effects(qid, node_eff as Dictionary)
				if bool(eff_res2.get("transition_to_match", false)):
					_pending_match_transition = true
			if bool(cur_pkt.get("is_ending", false)):
				QuestDirector.mark_quest_finished(qid)
			var nv2: Variant = cur_pkt.get("next", null)
			if nv2 != null:
				next_id = str(nv2)

		if not next_id.is_empty():
			cur_pkt = QuestDirector.get_next_node_packet(qid, next_id)
		else:
			cur_pkt = {}

func _execute_action(step: Dictionary, quest_id: String, bound_id: StringName) -> void:
	var op: String = str(step.get("op", ""))
	match op:
		"spawn_prop":
			_spawn_cutscene_prop(step)

		"despawn_prop":
			var pid: String = str(step.get("id", "prop"))
			if _active_props.has(pid):
				var pnd: Node = _active_props[pid] as Node
				if is_instance_valid(pnd):
					pnd.queue_free()
				_active_props.erase(pid)

		"spawn":
			var alias: String = str(step.get("actor", "guest"))
			var pos: Vector2 = _resolve_anchor(str(step.get("at", "center")))
			_ensure_actor(alias, quest_id, bound_id, pos)
			if step.has("face"):
				_face_actor(alias, str(step["face"]), str(step.get("toward", "")))
			if step.has("pose"):
				_pose_actor(alias, StringName(str(step["pose"])))

		"place":
			var alias: String = str(step.get("actor", "player"))
			var pos: Vector2 = _resolve_anchor(str(step.get("at", "center")))
			var a: Dictionary = _ensure_actor(alias, quest_id, bound_id, pos)
			if not a.is_empty() and is_instance_valid(a["node"] as Node):
				var nd: Node2D = a["node"] as Node2D
				nd.global_position = pos
				nd.reset_physics_interpolation()
				if alias == "player" and _active_camera != null and is_instance_valid(_active_camera):
					_active_camera.reset_smoothing()
			if step.has("face"):
				_face_actor(alias, str(step["face"]), str(step.get("toward", "")))
			if step.has("pose"):
				_pose_actor(alias, StringName(str(step["pose"])))

		"walk":
			var alias: String = str(step.get("actor", "player"))
			var target_pos: Vector2 = _resolve_anchor(str(step.get("to", "center")))
			var speed: float = float(step.get("speed", 56.0))
			var should_wait: bool = bool(step.get("wait", true))
			if should_wait:
				await _walk_actor_to(alias, target_pos, speed)
				await get_tree().create_timer(0.18).timeout
			else:
				_walk_actor_to(alias, target_pos, speed)

		"run":
			var alias: String = str(step.get("actor", "guest"))
			var target_pos: Vector2 = _resolve_anchor(str(step.get("to", "center")))
			var speed: float = float(step.get("speed", 112.0))
			if bool(step.get("wait", true)):
				await _walk_actor_to(alias, target_pos, speed, true)
			else:
				_walk_actor_to(alias, target_pos, speed, true)

		"jump":
			var alias: String = str(step.get("actor", "player"))
			await _hop_actor(alias, float(step.get("height", 7.0)))

		"face":
			_face_actor(str(step.get("actor", "player")), str(step.get("dir", "")), str(step.get("toward", "")))

		"pose":
			_pose_actor(str(step.get("actor", "player")), StringName(str(step.get("pose", "idle"))))
			await get_tree().create_timer(0.16).timeout

		"emote":
			var alias: String = str(step.get("actor", "player"))
			var kind: String = str(step.get("kind", "!"))
			var dur: float = maxf(float(step.get("dur", 1.0)), 0.95)
			if _active_actors.has(alias):
				var nd: Node2D = _active_actors[alias]["node"] as Node2D
				if is_instance_valid(nd):
					EmoteBubble.spawn_on(nd, kind, dur)
			if bool(step.get("wait", true)):
				await get_tree().create_timer(clampf(dur * 0.85, 0.72, 1.05)).timeout

		"wait":
			var sec: float = clampf(float(step.get("sec", 0.45)) * 1.35, 0.25, 3.2)
			await get_tree().create_timer(sec).timeout

		"sfx":
			_play_cutscene_sfx(str(step.get("name", "click")))

		"flash":
			await _play_screen_flash(
				str(step.get("color", "white")),
				float(step.get("in", 0.12)),
				float(step.get("hold", 0.16)),
				float(step.get("out", 0.32))
			)

		"shake":
			await _play_camera_shake(float(step.get("amp", 6.5)), float(step.get("dur", 0.42)))

		"camera":
			if _active_camera != null:
				var target_pos: Vector2 = _resolve_anchor(str(step.get("to", "center")))
				var cam_base: Vector2 = _active_camera.global_position - _active_camera.offset
				var desired_off: Vector2 = target_pos - cam_base
				var dur: float = maxf(float(step.get("dur", 0.6)) * 1.45, 0.70)
				var tw := create_tween()
				tw.tween_property(_active_camera, "offset", desired_off, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
				await tw.finished

		"camera_reset":
			if _active_camera != null:
				var dur: float = maxf(float(step.get("dur", 0.5)) * 1.4, 0.62)
				var tw := create_tween()
				tw.tween_property(_active_camera, "offset", _orig_cam_offset, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
				await tw.finished

		"despawn":
			var alias: String = str(step.get("actor", ""))
			if _active_actors.has(alias):
				var info: Dictionary = _active_actors[alias] as Dictionary
				if bool(info.get("is_temp", false)):
					var nd: Node = info["node"] as Node
					if is_instance_valid(nd):
						nd.queue_free()
					_active_actors.erase(alias)
				else:
					var nd2: Node2D = info["node"] as Node2D
					if is_instance_valid(nd2):
						nd2.visible = false

func _clear_active_props() -> void:
	for pid in _active_props.keys():
		var pnd: Node = _active_props[pid] as Node
		if is_instance_valid(pnd):
			pnd.queue_free()
	_active_props.clear()

func _spawn_cutscene_prop(step: Dictionary) -> void:
	var pid: String = str(step.get("id", "prop"))
	var tex_path: String = str(step.get("tex", ""))
	if tex_path.is_empty() or not ResourceLoader.exists(tex_path):
		return
	var parent_root: Node2D = _active_ctx.get("actors_root", null) as Node2D
	if parent_root == null:
		return
	if _active_props.has(pid):
		var old_nd: Node = _active_props[pid] as Node
		if is_instance_valid(old_nd):
			old_nd.queue_free()
		_active_props.erase(pid)

	var pos: Vector2 = _resolve_anchor(str(step.get("at", "center")))
	var off_v: Variant = step.get("offset", null)
	if off_v is Array and (off_v as Array).size() >= 2:
		pos += Vector2(float((off_v as Array)[0]), float((off_v as Array)[1]))

	var holder := Node2D.new()
	holder.name = "CutsceneProp_" + pid
	if step.has("z_index"):
		holder.z_as_relative = false
		holder.z_index = int(step["z_index"])
	parent_root.add_child(holder)
	holder.global_position = pos
	holder.reset_physics_interpolation()

	var tex: Texture2D = load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.flip_h = bool(step.get("flip_h", false))
	var sc_v: Variant = step.get("scale", 1.0)
	var sc_vec := Vector2.ONE
	if sc_v is Array and (sc_v as Array).size() >= 2:
		sc_vec = Vector2(float((sc_v as Array)[0]), float((sc_v as Array)[1]))
	elif sc_v is float or sc_v is int:
		var sf: float = float(sc_v)
		sc_vec = Vector2(sf, sf)
	spr.scale = sc_vec
	if tex != null:
		var th: float = float(tex.get_height()) * sc_vec.y
		spr.offset = Vector2(0.0, -th * 0.25)
		if bool(step.get("shadow", true)):
			var tw: float = float(tex.get_width()) * sc_vec.x
			var sh := ColorRect.new()
			sh.size = Vector2(maxf(tw * 0.86, 8.0), 4.0)
			sh.position = Vector2(-sh.size.x * 0.5, th * 0.22)
			sh.color = Color(0.03, 0.04, 0.08, 0.36)
			sh.z_index = -1
			sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(sh)
	holder.add_child(spr)
	_active_props[pid] = holder

func _ensure_actor(alias: String, quest_id: String, bound_id: StringName, pos: Vector2) -> Dictionary:
	if _active_actors.has(alias):
		var existing: Dictionary = _active_actors[alias] as Dictionary
		var nd: Node2D = existing["node"] as Node2D
		if is_instance_valid(nd):
			nd.visible = true
			return existing

	var parent_root: Node2D = _active_ctx.get("actors_root", null) as Node2D
	if parent_root == null:
		return {}

	var holder := Node2D.new()
	holder.name = "CutsceneActor_" + alias
	holder.global_position = pos
	parent_root.add_child(holder)

	var vis: ProceduralCharacter = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	holder.add_child(vis)
	var app: CharacterAppearance = resolve_speaker_appearance(quest_id, alias, bound_id)
	if app != null:
		vis.apply_appearance(app)
	vis.update_locomotion(Vector2.ZERO, Vector2.DOWN, 0.0, 0.0)

	var entry: Dictionary = {
		"node": holder,
		"visual": vis,
		"is_temp": true,
		"orig_pos": pos
	}
	_active_actors[alias] = entry
	return entry

func _walk_actor_to(alias: String, target_pos: Vector2, speed: float, is_sprint: bool = false) -> void:
	if not _active_actors.has(alias):
		return
	var entry: Dictionary = _active_actors[alias] as Dictionary
	var nd: Node2D = entry["node"] as Node2D
	var vis: ProceduralCharacter = entry["visual"] as ProceduralCharacter
	if not is_instance_valid(nd):
		return

	if vis != null:
		vis.set_pose(&"idle")

	# Sabit 60Hz fizik karesi ile yürüt — yüksek Hz / sınırsız FPS monitörlerde asla hızlanmaz!
	var spd: float = clampf(speed, 72.0, 145.0) if is_sprint else clampf(speed * CUTSCENE_WALK_SCALE, 22.0, 44.0)
	var tick_dt: float = 1.0 / maxf(float(Engine.physics_ticks_per_second), 30.0)
	var guard: float = 0.0
	var last_dir: Vector2 = Vector2.DOWN
	while is_instance_valid(nd) and guard < 16.0:
		await get_tree().physics_frame
		if not is_instance_valid(nd):
			return
		guard += tick_dt
		var diff: Vector2 = target_pos - nd.global_position
		var dist: float = diff.length()
		if dist <= 1.2:
			nd.global_position = target_pos
			break
		var dir: Vector2 = diff / dist
		last_dir = dir
		var step_len: float = minf(spd * tick_dt, dist)
		nd.global_position += dir * step_len
		if vis != null and is_instance_valid(vis):
			vis.update_locomotion(dir * spd, dir, tick_dt, 0.0)

	if vis != null and is_instance_valid(vis):
		vis.update_locomotion(Vector2.ZERO, last_dir, 0.0, 0.0)
		if nd is TownPlayer:
			(nd as TownPlayer).facing_dir = last_dir

func _face_actor(alias: String, dir_str: String, toward_alias: String) -> void:
	if not _active_actors.has(alias):
		return
	var entry: Dictionary = _active_actors[alias] as Dictionary
	var nd: Node2D = entry["node"] as Node2D
	var vis: ProceduralCharacter = entry["visual"] as ProceduralCharacter
	if not is_instance_valid(nd) or vis == null:
		return

	var d: Vector2 = Vector2.ZERO
	if not toward_alias.is_empty() and _active_actors.has(toward_alias):
		var t_nd: Node2D = _active_actors[toward_alias]["node"] as Node2D
		if is_instance_valid(t_nd):
			d = (t_nd.global_position - nd.global_position).normalized()
	else:
		match dir_str.to_lower():
			"up", "north": d = Vector2.UP
			"down", "south": d = Vector2.DOWN
			"left", "west": d = Vector2.LEFT
			"right", "east": d = Vector2.RIGHT

	if d != Vector2.ZERO:
		vis.face_direction(d)
		if nd is TownPlayer:
			(nd as TownPlayer).facing_dir = d

func _pose_actor(alias: String, pose: StringName) -> void:
	if not _active_actors.has(alias):
		return
	var vis: ProceduralCharacter = _active_actors[alias]["visual"] as ProceduralCharacter
	if vis != null and is_instance_valid(vis):
		vis.set_pose(pose)

func _resolve_anchor(anchor_name: String) -> Vector2:
	var anchors: Dictionary = _active_ctx.get("anchors", {}) as Dictionary
	if anchors.has(anchor_name):
		return anchors[anchor_name] as Vector2
	if _active_player != null and is_instance_valid(_active_player):
		return _active_player.global_position
	return Vector2.ZERO

func _play_cutscene_sfx(sfx_name: String) -> void:
	match sfx_name.to_lower():
		"door": SoundFX.play_door()
		"knock": SoundFX.play_knock()
		"notification", "ping": SoundFX.play_notification()
		"whistle": SoundFX.play_whistle()
		"camera", "shutter": SoundFX.play_click()
		"confirm": SoundFX.play_confirm()
		"error": SoundFX.play_error()
		_: SoundFX.play_click()

func _play_camera_shake(amp: float, dur: float) -> void:
	if _active_camera == null or not is_instance_valid(_active_camera):
		await get_tree().create_timer(clampf(dur, 0.12, 1.2)).timeout
		return
	var base_off: Vector2 = _active_camera.offset
	var steps_n: int = maxi(int(round(dur / 0.05)), 4)
	var tw := create_tween()
	for i in range(steps_n):
		var decay: float = 1.0 - float(i) / float(steps_n)
		var jitter := Vector2(randf_range(-amp, amp) * decay, randf_range(-amp, amp) * decay)
		tw.tween_property(_active_camera, "offset", base_off + jitter, 0.045)
	tw.tween_property(_active_camera, "offset", base_off, 0.05)
	await tw.finished

func _play_screen_flash(col_name: String, t_in: float, t_hold: float, t_out: float) -> void:
	var c: Color = Color(1.0, 1.0, 1.0, 1.0)
	match col_name.to_lower():
		"black": c = Color(0.02, 0.03, 0.06, 1.0)
		"warm": c = Color(1.0, 0.96, 0.84, 1.0)
	_flash_rect.color = Color(c.r, c.g, c.b, 0.0)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.95 if col_name != "black" else 1.0, maxf(t_in, 0.05))
	tw.tween_interval(maxf(t_hold, 0.05))
	tw.tween_property(_flash_rect, "color:a", 0.0, maxf(t_out, 0.08))
	await tw.finished

func _animate_letterbox(show_bars: bool) -> void:
	_bot_bar.visible = true
	var tw := create_tween()
	if show_bars:
		tw.tween_property(_top_bar, "offset_top", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_top_bar, "offset_bottom", LETTERBOX_TOP_H, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_bot_bar, "offset_top", -LETTERBOX_BOT_H, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_bot_bar, "offset_bottom", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(_top_bar, "offset_top", -LETTERBOX_TOP_H, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_top_bar, "offset_bottom", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_bot_bar, "offset_top", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_bot_bar, "offset_bottom", LETTERBOX_BOT_H, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

func _teardown_cutscene() -> void:
	if _active_camera != null and is_instance_valid(_active_camera) and _active_camera.offset != _orig_cam_offset:
		var tw := create_tween()
		tw.tween_property(_active_camera, "offset", _orig_cam_offset, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished

	for alias in _active_actors.keys():
		var info: Dictionary = _active_actors[alias] as Dictionary
		var nd: Node2D = info["node"] as Node2D
		var vis: ProceduralCharacter = info["visual"] as ProceduralCharacter
		if bool(info.get("is_temp", false)):
			if is_instance_valid(nd):
				nd.queue_free()
		else:
			if is_instance_valid(nd):
				nd.visible = true
				if alias != "player" and alias != "bot":
					nd.global_position = info["orig_pos"] as Vector2
			if vis != null and is_instance_valid(vis):
				vis.set_pose(&"idle")

	_active_actors.clear()
	_clear_active_props()
	await _animate_letterbox(false)

	if _active_player != null and is_instance_valid(_active_player):
		_active_player.cutscene_controlled = false
		_active_player.controls_locked = false

	var go_match: bool = _pending_match_transition
	var next_interior: StringName = GameState.pending_interior_transfer
	var next_zone: StringName = GameState.pending_zone_transfer
	GameState.pending_interior_transfer = &""
	GameState.pending_zone_transfer = &""
	_active_ctx = {}
	_active_player = null
	_active_camera = null
	_playing = false
	cutscene_finished.emit(go_match)
	if not go_match and next_interior != &"":
		GameState.current_interior_id = next_interior
		SceneTransition.change_scene("res://scenes/world/building_interior.tscn", "eyelids", 0.34)
	elif not go_match and next_zone != &"":
		GameState.current_zone_id = next_zone
		GameState.pending_town_spawn = &""
		SceneTransition.change_scene("res://scenes/world/starter_town.tscn", "eyelids", 0.34)
