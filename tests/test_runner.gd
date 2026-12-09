# After Hours FC — Godot 4.7 Headless SceneTree Test Suite
# Calistirma:
#   godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await _run_all_tests()
	var st: Node = root.get_node_or_null("SceneTransition")
	if st != null:
		var tq: Variant = st.get("_toast_queue")
		if tq is Array:
			(tq as Array).clear()
	var mm: Node = root.get_node_or_null("MusicManager")
	if mm != null and mm.has_method("stop_all"):
		mm.call("stop_all")
	var sfx: Node = root.get_node_or_null("SoundFX")
	if sfx != null and sfx.has_method("stop_all"):
		sfx.call("stop_all")
	await create_timer(0.25).timeout
	if sfx != null and sfx.has_method("stop_all"):
		sfx.call("stop_all")
	print("========================================")
	print("AFTER HOURS FC TEST SONUCU: %d passed, %d failed" % [passed, failed])
	print("========================================")
	quit(1 if failed > 0 else 0)

func _run_all_tests() -> void:
	# Ilk karede root ve proje autoload'lari tamamen agaca baglanir
	await process_frame
	var suite: Array[String] = [
		"test_audio_buses_and_ducking",
		"test_settings_persistence",
		"test_save_manager_crash_safety_and_migration",
		"test_json_data_and_10_quests",
		"test_ui_layout_and_focus",
		"test_18_week_season_balance",
		"test_sprint2_gameplay_and_clean_llm",
		"test_sprint3_world_and_interiors",
		"test_sprint4_pc_phone_jobs_reigns",
		"test_sprint5_story_wallet_romance",
		"test_reaction_engine_archetypes_and_contexts",
		"test_paket0_match_integrity_and_rules",
		"test_paket3_ui_theme_typography_and_hud",
		"test_hybrid_interior_scenes_pilot",
		"test_hybrid_interior_paket_h1_player_homes",
		"test_hybrid_interior_paket_h2_social_and_shop",
		"test_hybrid_interior_paket_h3_club_and_office",
		"test_hybrid_interior_paket_h4_friends_and_specials",
		"test_opening_prologue_and_first_week_onboarding",
		"test_section1_ready_assets_and_editor_kits",
		"test_dalga1_npc_character_layers",
		"test_dalga2_interior_surgical_enrichment",
		"test_dalga3_exterior_town_city_enrichment",
		"test_dalga4_ui_minigames_weather_vfx",
		"test_phase2_paket_a_dynamic_cast_ui_and_timing",
		"test_phase2_quest_mucize_iksir",
		"test_phase2_quest_her_sey_iyilik_icin",
		"test_phase2_quest_kayip_prim_spor_araba",
		"test_phase2_quest_hayalet_transfer"
	]
	for t_name in suite:
		print("\n[RUN] %s" % t_name)
		var res: Variant = await call(t_name)
		if res != true:
			failed += 1
			push_error("FAIL %s: test fonksiyonu normal sekilde tamamlanmadi (calisma zamani hatasi?)" % t_name)
		else:
			print("[DONE] %s" % t_name)

func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: beklenen=true, gelen=false" % label)

func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: beklenen=%s, gelen=%s" % [label, str(expected), str(actual)])

func _cleanup_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# ---------------------------------------------------------------------------
# 1. Ses Bus Mimarisi, Karesel Surgu & Referans Sayimli Ducking
# ---------------------------------------------------------------------------
func test_audio_buses_and_ducking() -> bool:
	var expected_buses: Array[StringName] = [&"Master", &"MusicDuck", &"Music", &"SFX", &"Ambience", &"UI"]
	for b_name in expected_buses:
		assert_true(AudioServer.get_bus_index(b_name) != -1, "audio_bus_exists:%s" % String(b_name))

	var music_idx: int = AudioServer.get_bus_index(&"Music")
	var duck_idx: int = AudioServer.get_bus_index(&"MusicDuck")
	assert_eq(AudioServer.get_bus_send(music_idx), &"MusicDuck", "music_sends_to_music_duck")
	assert_eq(AudioServer.get_bus_send(duck_idx), &"Master", "music_duck_sends_to_master")

	var sm: Node = root.get_node_or_null("SettingsManager")
	assert_true(sm != null, "settings_manager_autoload_present")
	if sm == null:
		return true

	# Karesel surgu ve 0.0 mute testi (gercek ayarlari bozmadan geri aliriz)
	var prev_music: float = float(sm.call("get_volume", "music"))
	sm.call("set_volume", "music", 0.5, false)
	assert_true(not AudioServer.is_bus_mute(music_idx), "music_not_muted_at_0_5")
	assert_true(absf(AudioServer.get_bus_volume_linear(music_idx) - 0.25) < 0.02, "music_squared_curve_0_5_is_0_25")
	sm.call("set_volume", "music", 0.0, false)
	assert_true(AudioServer.is_bus_mute(music_idx), "music_muted_at_0_0")
	sm.call("set_volume", "music", prev_music, false)

	# Referans sayimli ducking (dialogue + jingle cakismasi)
	sm.call("clear_all_music_ducks", true)
	assert_eq(bool(sm.call("is_music_ducked")), false, "duck_starts_clear")
	sm.call("set_music_duck", &"dialogue", true, true)
	assert_eq(bool(sm.call("is_music_ducked")), true, "duck_active_on_dialogue")
	assert_true(AudioServer.get_bus_volume_db(duck_idx) < -8.0, "duck_bus_attenuated")
	sm.call("set_music_duck", &"jingle", true, true)
	sm.call("set_music_duck", &"jingle", false, true)
	assert_eq(bool(sm.call("is_music_ducked")), true, "duck_remains_active_until_dialogue_ends")
	sm.call("set_music_duck", &"dialogue", false, true)
	assert_eq(bool(sm.call("is_music_ducked")), false, "duck_clears_when_all_reasons_done")
	assert_true(absf(AudioServer.get_bus_volume_db(duck_idx)) < 0.1, "duck_bus_restored_to_0db")

	# MusicManager ve SoundFX player'lari Master'a basmiyor olmali
	var mm: Node = root.get_node_or_null("MusicManager")
	var sfx: Node = root.get_node_or_null("SoundFX")
	if mm != null:
		for ch in mm.get_children():
			if ch is AudioStreamPlayer:
				assert_true((ch as AudioStreamPlayer).bus != &"Master", "music_player_off_master:%s" % ch.name)
	if sfx != null:
		for ch in sfx.get_children():
			if ch is AudioStreamPlayer:
				assert_true((ch as AudioStreamPlayer).bus != &"Master", "sfx_player_off_master:%s" % ch.name)
	return true

# ---------------------------------------------------------------------------
# 2. SettingsManager Kalicilik Testi (Izole user://_test_settings.cfg)
# ---------------------------------------------------------------------------
func test_settings_persistence() -> bool:
	var sm: Node = root.get_node_or_null("SettingsManager")
	assert_true(sm != null, "settings_manager_exists")
	if sm == null:
		return true

	var tmp_cfg: String = "user://_test_settings.cfg"
	_cleanup_user_file(tmp_cfg)

	# Mevcut kullanici ayarlarini yedekle
	var backup_vols: Dictionary = (sm.get("volumes") as Dictionary).duplicate(true)
	var backup_disp: String = str(sm.get("display_mode"))
	var backup_spd: String = str(sm.get("text_speed"))
	var backup_shk: bool = bool(sm.get("screen_shake_enabled"))

	sm.call("set_volume", "sfx", 0.35, false)
	sm.set("display_mode", "borderless")
	sm.set("text_speed", "instant")
	sm.set("screen_shake_enabled", false)
	assert_eq(bool(sm.call("save_settings", tmp_cfg)), true, "settings_save_ok")

	sm.call("reset_to_defaults", false)
	assert_eq(str(sm.get("text_speed")), "normal", "settings_reset_restores_normal")
	assert_eq(bool(sm.call("load_settings", tmp_cfg)), true, "settings_load_ok")
	assert_true(absf(float(sm.call("get_volume", "sfx")) - 0.35) < 0.01, "settings_sfx_roundtrip")
	assert_eq(str(sm.get("display_mode")), "borderless", "settings_display_roundtrip")
	assert_eq(str(sm.get("text_speed")), "instant", "settings_text_speed_roundtrip")
	assert_eq(float(sm.call("get_typewriter_cps")), 0.0, "settings_instant_cps_is_0")
	assert_eq(bool(sm.get("screen_shake_enabled")), false, "settings_shake_roundtrip")

	# Eski kullanici ayarlarini geri yukle ve test dosyasini temizle
	sm.set("volumes", backup_vols)
	sm.set("display_mode", backup_disp)
	sm.set("text_speed", backup_spd)
	sm.set("screen_shake_enabled", backup_shk)
	sm.call("apply_all_settings")
	_cleanup_user_file(tmp_cfg)
	return true

# ---------------------------------------------------------------------------
# 3. SaveManager Atomik .tmp/.bak, Bozuk Kayit Kurtarma & v1->v2 Goc
# ---------------------------------------------------------------------------
func test_save_manager_crash_safety_and_migration() -> bool:
	var test_path: String = "user://_test_career_save.json"
	var bak_path: String = test_path + ".bak"
	var tmp_path: String = test_path + ".tmp"
	_cleanup_user_file(test_path)
	_cleanup_user_file(bak_path)
	_cleanup_user_file(tmp_path)

	# Kayit 1 -> primary olusur
	var save1: Dictionary = { "player_name": "Umut", "season": 1, "week": 2, "cash": 500, "current_club_name": "Kasaba Spor" }
	assert_eq(SaveManager.save_career_to_path(save1, test_path), true, "save1_write_ok")
	assert_true(FileAccess.file_exists(test_path), "save1_primary_exists")

	# Kayit 2 -> Kayit 1 .bak'a rotasyon olur, primary Kayit 2 olur
	var save2: Dictionary = { "player_name": "Umut", "season": 1, "week": 5, "cash": 1250, "current_club_name": "Kasaba Spor" }
	assert_eq(SaveManager.save_career_to_path(save2, test_path), true, "save2_write_ok")
	assert_true(FileAccess.file_exists(bak_path), "save2_created_bak")
	var loaded2: Dictionary = SaveManager.load_career_from_path(test_path)
	assert_eq(int(loaded2.get("week", 0)), 5, "save2_loaded_week_5")
	assert_eq(int(loaded2.get("schema_version", 0)), SaveManager.SAVE_SCHEMA_VERSION, "save2_schema_v2")

	# Ana dosyayi yarida kesilmis (bozuk) JSON ile boz -> .bak kurtarma devrede olmali!
	var f_corrupt := FileAccess.open(test_path, FileAccess.WRITE)
	assert_true(f_corrupt != null, "corrupt_file_open")
	if f_corrupt != null:
		f_corrupt.store_string("{\"player_name\": \"Umut\", \"week\": ")
		f_corrupt.close()
	var recovered: Dictionary = SaveManager.load_career_from_path(test_path)
	assert_eq(int(recovered.get("week", 0)), 2, "corrupt_primary_recovered_from_bak_week_2")
	assert_eq(bool(recovered.get("_recovered_from_backup", false)), true, "recovered_flag_set")

	# Eski v1 semasi -> v2 goc testi
	_cleanup_user_file(bak_path)
	var v1_json: String = JSON.stringify({
		"schema_version": 1,
		"player_name": "EskiOyuncu",
		"season": 1,
		"week": 3,
		"cash": 700
	})
	var f_v1 := FileAccess.open(test_path, FileAccess.WRITE)
	if f_v1 != null:
		f_v1.store_string(v1_json)
		f_v1.close()
	var mig: Dictionary = SaveManager.load_career_from_path(test_path)
	assert_eq(int(mig.get("schema_version", 0)), 2, "v1_migrated_to_v2")
	assert_true(mig.has("spiral_trackers") and (mig["spiral_trackers"] as Dictionary).has("clean_discipline_weeks"), "v1_mig_spiral_trackers")
	assert_true(mig.has("equipped_boots"), "v1_mig_equipped_boots")

	# Gelecek surum (v99) koruma testi -> reddedilmeli
	var f_v99 := FileAccess.open(test_path, FileAccess.WRITE)
	if f_v99 != null:
		f_v99.store_string(JSON.stringify({ "schema_version": 99, "player_name": "Gelecek", "season": 9 }))
		f_v99.close()
	var refused: Dictionary = SaveManager.load_career_from_path(test_path)
	assert_true(refused.is_empty(), "future_schema_v99_refused")

	_cleanup_user_file(test_path)
	_cleanup_user_file(bak_path)
	_cleanup_user_file(tmp_path)
	return true

# ---------------------------------------------------------------------------
# 4. Tum 10 Gorev + Cekirdek JSON Butunluk Testi
# ---------------------------------------------------------------------------
func test_json_data_and_10_quests() -> bool:
	var core_jsons: Array[String] = [
		"res://data/json/shop_items.json",
		"res://data/json/world_archetypes.json",
		"res://data/json/dialogues.json",
		"res://data/json/bot_barks.json",
		"res://data/json/inner_voice.json",
		"res://data/json/street_events.json",
		"res://data/json/crisis_events.json",
		"res://data/json/training_deck.json",
		"res://data/json/training_events.json"
	]
	for p in core_jsons:
		assert_true(FileAccess.file_exists(p), "json_exists:%s" % p.get_file())
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		assert_true(parsed is Dictionary, "json_valid_dict:%s" % p.get_file())

	var quest_dir := DirAccess.open("res://data/json/quests")
	assert_true(quest_dir != null, "quests_dir_exists")
	var quest_count: int = 0
	if quest_dir != null:
		quest_dir.list_dir_begin()
		var fname: String = quest_dir.get_next()
		while not fname.is_empty():
			if not quest_dir.current_is_dir() and fname.ends_with(".json"):
				quest_count += 1
				var qp: String = "res://data/json/quests/" + fname
				var qp_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(qp))
				assert_true(qp_data is Dictionary, "quest_valid_json:%s" % fname)
				if qp_data is Dictionary:
					var qd := qp_data as Dictionary
					assert_true(qd.has("quest_id") and qd.has("title") and qd.has("nodes"), "quest_has_core_keys:%s" % fname)
			fname = quest_dir.get_next()
		quest_dir.list_dir_end()
	assert_true(quest_count >= 10, "at_least_10_quests_loaded")
	return true

# ---------------------------------------------------------------------------
# 5. UI Yerlesim & Gamepad Focus Testi (godot-ui-control Pattern 4)
# ---------------------------------------------------------------------------
func test_ui_layout_and_focus() -> bool:
	var sizes: Array[Vector2i] = [Vector2i(320, 180), Vector2i(480, 270)]
	var menu_scene: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	assert_true(menu_scene != null, "main_menu_scene_loads")
	if menu_scene == null:
		return true

	for sz in sizes:
		var vp := SubViewport.new()
		vp.size = sz
		vp.gui_embed_subwindows = true
		root.add_child(vp)
		var ui: Control = menu_scene.instantiate() as Control
		vp.add_child(ui)
		await process_frame
		await process_frame

		var screen := Rect2(Vector2.ZERO, Vector2(sz))
		assert_true(vp.gui_get_focus_owner() != null, "main_menu_has_focus_at_%dx%d" % [sz.x, sz.y])
		for btn_name in ["SplashNewCareerBtn", "SplashSettingsBtn", "SplashQuitBtn"]:
			var b: Node = ui.find_child(btn_name, true, false)
			assert_true(b is Control, "main_menu_btn_exists:%s" % btn_name)
			if b is Control and (b as Control).is_visible_in_tree():
				var r: Rect2 = (b as Control).get_global_rect()
				assert_true(screen.encloses(r), "main_menu_%s_inside_%dx%d" % [btn_name, sz.x, sz.y])

		vp.free()
		await process_frame

	# SettingsManager katmani 320x180 icinde tasmamali ve focus almali
	var sm: Node = root.get_node_or_null("SettingsManager")
	if sm != null:
		sm.call("open_settings_only")
		await process_frame
		await process_frame
		var backdrop: Control = sm.call("get_overlay_root") as Control
		var scard: Control = backdrop.find_child("SettingsCard", true, false) as Control if backdrop != null else null
		assert_true(scard != null and scard.visible, "settings_card_visible")
		if scard != null:
			var r_card: Rect2 = scard.get_rect()
			assert_true(r_card.size.x <= 320.0 and r_card.size.y <= 180.0, "settings_card_fits_320x180")
			var screen_320 := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
			for s_btn_name in ["SettingsResetBtn", "SettingsBackBtn"]:
				var sb_node: Node = scard.find_child(s_btn_name, true, false)
				assert_true(sb_node is Control, "settings_footer_btn_exists:%s" % s_btn_name)
				if sb_node is Control:
					assert_true(screen_320.encloses((sb_node as Control).get_global_rect()), "settings_footer_inside_320x180:%s" % s_btn_name)
		assert_true(root.gui_get_focus_owner() != null, "settings_menu_has_focus")
		sm.call("close_menu")

	# Sprint 1: Inner voice atmosphere + Father outdoor/pre-match context + Expanded names pool
	if sm != null and sm.has_method("set_inner_voice_atmosphere"):
		sm.call("set_inner_voice_atmosphere", true)
		assert_eq(bool(sm.call("is_inner_voice_atmosphere_active")), true, "inner_voice_lpf_activates")
		sm.call("set_inner_voice_atmosphere", false)
		assert_eq(bool(sm.call("is_inner_voice_atmosphere_active")), false, "inner_voice_lpf_deactivates")

	var names_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/json/names.json"))
	assert_true(names_data is Dictionary, "names_json_valid")
	if names_data is Dictionary:
		var tr_d: Dictionary = ((names_data as Dictionary).get("countries", {}) as Dictionary).get("TR", {}) as Dictionary
		assert_true((tr_d.get("male_first", []) as Array).size() >= 60, "names_tr_male_expanded_60plus")
		assert_true((tr_d.get("surnames", []) as Array).size() >= 55, "names_tr_surnames_expanded_55plus")

	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var dr_script: Script = load("res://scripts/core/dialogue_runner.gd") as Script
	if gs != null and udb != null and dr_script != null:
		gs.set("career_total_matches", 0)
		var father: NPCProfile = udb.call("ensure_father", "TR") as NPCProfile
		if father != null:
			var out_chat: Dictionary = dr_script.call("build_daily_chat", father, udb.get("dialogues_data") as Dictionary, udb.get("personalities_data") as Dictionary, false, true) as Dictionary
			assert_true(not str(out_chat.get("line", "")).to_lower().contains("cay"), "father_outdoors_no_tea_line")
			var ch_arr: Array = out_chat.get("choices", []) as Array
			var has_played_choice: bool = false
			for ch_v in ch_arr:
				if str((ch_v as Dictionary).get("id", "")) == "father_pitch":
					has_played_choice = true
			assert_eq(has_played_choice, false, "father_no_played_match_choice_at_0_matches")

	# StoryDialogueBox cift-panel yerlesim, 6 secenek cakismazlik ve focus testi
	var dlg_scene: PackedScene = load("res://scenes/ui/story_dialogue_box.tscn") as PackedScene
	assert_true(dlg_scene != null, "story_dialogue_box_scene_loads")
	if dlg_scene != null:
		var dvp := SubViewport.new()
		dvp.size = Vector2i(320, 180)
		dvp.gui_embed_subwindows = true
		root.add_child(dvp)
		var dbox: Control = dlg_scene.instantiate() as Control
		dvp.add_child(dbox)
		await process_frame
		await process_frame

		var screen_d := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
		var sample_pkt: Dictionary = {
			"quest_id": "ui_test",
			"quest_title": "KAHVEHANE SOHBETI",
			"dialogue": [
				{
					"speaker_key": "father",
					"speaker_name": "Kahveci Salih Abi",
					"mood": "sicak",
					"text": "Hos geldin evlat, bugun caylar taze. Mahallede yeni is firsatlari var, hangisini konusmak istersin?"
				}
			],
			"choices": [
				{ "label": "[YAN IS] Kafe vardiyasina basvur (14:00-18:00)" },
				{ "label": "[YAN IS] Market raf dizme vardiyasi" },
				{ "label": "[ILISKI] Mahalledeki yeni arkadasin hakkinda sor" },
				{ "label": "[TANISTIRMA] Gazeteci arkadasini tanistirir misin?" },
				{ "label": "Takimdaki son durumdan bahset" },
				{ "label": "Simdilik sadece bir cay icelim" }
			]
		}
		dbox.call("open_quest_packet", sample_pkt)
		dbox.call("_finish_typewriter")
		await process_frame
		await process_frame

		var d_card: Control = dbox.find_child("DialogueCard", true, false) as Control
		var d_name: Control = dbox.find_child("NameplatePanel", true, false) as Control
		var d_title: Control = dbox.find_child("TitlePill", true, false) as Control
		var d_choice: Control = dbox.find_child("ChoicePanel", true, false) as Control
		var d_scroll: Control = dbox.find_child("TextScroll", true, false) as Control

		assert_true(d_card != null and d_card.visible, "dialogue_card_visible")
		assert_true(d_name != null and d_name.visible, "dialogue_nameplate_visible")
		assert_true(d_title != null and d_title.visible, "dialogue_title_pill_visible")
		assert_true(d_choice != null and d_choice.visible, "dialogue_choice_panel_visible_6_choices")
		if d_card != null and d_name != null and d_title != null and d_choice != null and d_scroll != null:
			var r_card: Rect2 = d_card.get_global_rect()
			var r_name: Rect2 = d_name.get_global_rect()
			var r_title: Rect2 = d_title.get_global_rect()
			var r_choice: Rect2 = d_choice.get_global_rect()
			assert_true(screen_d.encloses(r_card), "dialogue_card_inside_320x180")
			assert_true(screen_d.encloses(r_name), "dialogue_nameplate_inside_320x180")
			assert_true(screen_d.encloses(r_title), "dialogue_title_inside_320x180")
			assert_true(screen_d.encloses(r_choice), "dialogue_choice_inside_320x180")
			assert_true(not r_choice.intersects(r_card), "dialogue_choice_never_overlaps_card")
			assert_true(not r_choice.intersects(r_name), "dialogue_choice_never_overlaps_nameplate")
			assert_true(not r_name.intersects(r_title), "dialogue_nameplate_never_overlaps_title")
			assert_true(r_choice.position.y >= 18.0, "dialogue_choice_below_cutscene_letterbox")
			assert_true(d_scroll.size.y >= 32.0, "dialogue_text_scroll_uncompressed_with_choices")
		assert_true(dvp.gui_get_focus_owner() != null, "dialogue_choice_auto_focused")

		# Seceneksiz duz diyalog testi
		var plain_pkt: Dictionary = {
			"quest_id": "ui_test_plain",
			"quest_title": "BABA",
			"dialogue": [{ "speaker_key": "player", "speaker_name": "Umut", "mood": "", "text": "Tamam baba, kirayi zamaninda oderim." }],
			"choices": []
		}
		dbox.call("open_quest_packet", plain_pkt)
		dbox.call("_finish_typewriter")
		await process_frame
		var d_next: Control = dbox.find_child("NextBtn", true, false) as Control
		assert_true(d_choice != null and not d_choice.visible, "dialogue_choice_hidden_when_plain")
		assert_true(d_next != null and d_next.visible, "dialogue_next_btn_visible_when_plain")

		dvp.free()
		await process_frame
	return true

# ---------------------------------------------------------------------------
# 6. Gercek GameState Uzerinde 18 Haftalik 4 Arketip Tam Sezon Denge Testi
# ---------------------------------------------------------------------------
func test_18_week_season_balance() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "gamestate_autoload_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)

	# Arketip 1: Disiplinli Caliskan (Kasaba)
	var a1: Dictionary = _sim_live_season(gs, "town", 350, 140, 1.0, false, false, true, 7.5, 1)
	assert_eq(int(a1["debt"]), 0, "arch1_disciplined_zero_debt")
	assert_true(float(a1["trust"]) >= 70.0, "arch1_disciplined_high_trust")
	assert_true(float(a1["sharpness"]) >= 75.0, "arch1_disciplined_high_sharpness")
	assert_true(bool(a1["bought_boot"]), "arch1_disciplined_can_buy_boots")
	assert_true(bool(a1["season_done"]), "arch1_disciplined_season_completed")
	assert_true(bool(a1["captain_spiral"]), "arch1_disciplined_clean_captain_reachable")

	# Arketip 2: Gece Kusu & Kumarci (Kasaba)
	var a2: Dictionary = _sim_live_season(gs, "town", 350, 140, 0.70, true, true, false, 6.2, 0)
	assert_true(bool(a2["nightlife_spiral"]), "arch2_nightlife_triggers_nightlife_spiral")
	assert_true(bool(a2["debt_spiral"]), "arch2_nightlife_triggers_debt_spiral")
	assert_true(float(a2["max_stress"]) >= 55.0, "arch2_nightlife_feels_real_stress")

	# Arketip 3: Idman Eken Firsatici (Kasaba)
	var a3: Dictionary = _sim_live_season(gs, "town", 350, 140, 0.45, false, false, false, 6.5, 0)
	assert_true(float(a3["sharpness"]) < float(a1["sharpness"]), "arch3_skipper_lower_sharpness_than_disciplined")
	assert_true(float(a3["trust"]) < float(a1["trust"]), "arch3_skipper_lower_trust_than_disciplined")

	# Arketip 4: Sehir Ligi Yildizi (1350 TL Maas Tabani vs 1150 TL Yasam Maliyeti)
	var a4: Dictionary = _sim_live_season(gs, "city", 1350, 350, 0.95, false, false, true, 7.6, 1)
	assert_eq(int(a4["debt"]), 0, "arch4_city_star_zero_debt")
	assert_true(int(a4["cash"]) >= 1500, "arch4_city_star_healthy_end_cash")
	assert_true(bool(a4["bought_boot"]), "arch4_city_star_buys_boots")
	assert_true(bool(a4["season_done"]), "arch4_city_star_season_completed")

	gs.set("suppress_disk_save", false)
	return true

func _sim_live_season(
	gs: Node,
	tier: String,
	wage: int,
	g_bonus: int,
	attend_prob: float,
	late_nights: bool,
	take_loan_flag: bool,
	buy_boot: bool,
	avg_rating: float,
	goals_per_match: int
) -> Dictionary:
	seed(2026)
	gs.call("start_new_career", "SimTest", FootballerStats.Position.CAM)
	gs.set("current_club_tier", tier)
	gs.set("weekly_wage", wage)
	gs.set("weekly_living_cost", 1150 if tier == "city" else 280)
	gs.set("goal_bonus", g_bonus)
	if tier == "city":
		gs.set("cash", 1400)
		gs.set("manager_trust", 54.0)

	var max_stress: float = float(gs.get("stress"))
	var bought_boot: bool = false
	var target_boot: StringName = &"boots_carbon" if tier == "city" else &"boots_power"

	# 18 mac tamamlanana kadar gunleri ilerlet (max 140 gun guvenlik siniri)
	var guard_days: int = 0
	while int(gs.get("season_matches")) < 18 and guard_days < 140:
		guard_days += 1
		var dow: int = int(gs.get("day_of_week"))
		if bool(gs.call("is_training_day")):
			if randf() < attend_prob:
				gs.set("trained_today", true)
				gs.call("modify_sharpness", 7.5)
				gs.set("manager_trust", clampf(float(gs.get("manager_trust")) + 3.0, 0.0, 100.0))
				gs.call("modify_stress", 6.0)
			else:
				gs.call("modify_cash", 200)
		if late_nights and (dow == 3 or dow == 5 or dow == 6):
			gs.set("current_time_minutes", 25 * 60)
			if int(gs.get("cash")) >= 140:
				gs.call("modify_cash", -140)
			elif take_loan_flag and int(gs.get("debt")) == 0:
				gs.call("take_loan", 600, 0.20, 2)
		else:
			gs.set("current_time_minutes", 22 * 60)

		if bool(gs.call("is_match_day")):
			var cur_trust: float = float(gs.get("manager_trust"))
			var new_trust: float = clampf(cur_trust + (3.0 if avg_rating >= 7.0 else -1.0), 0.0, 100.0)
			gs.call("record_match_result", 2, 1, avg_rating, new_trust, goals_per_match, 0, 2, 2, 68.0)

		if buy_boot and not bought_boot:
			var living: int = int(gs.get("weekly_living_cost"))
			if int(gs.get("cash")) >= 1600 + living or (tier == "town" and int(gs.get("cash")) >= 900 + living):
				var res: Dictionary = gs.call("purchase_shop_item", target_boot) as Dictionary
				if bool(res.get("ok", false)):
					bought_boot = true

		gs.call("sleep_and_advance_day", false)
		var st_now: float = float(gs.get("stress"))
		var sh_now: float = float(gs.get("match_sharpness"))
		var tr_now: float = float(gs.get("manager_trust"))
		assert_true(not is_nan(st_now) and st_now >= 0.0 and st_now <= 100.0, "sim_stress_bounds")
		assert_true(not is_nan(sh_now) and sh_now >= 15.0 and sh_now <= 100.0, "sim_sharp_bounds")
		assert_true(not is_nan(tr_now) and tr_now >= 0.0 and tr_now <= 100.0, "sim_trust_bounds")
		assert_true(int(gs.get("cash")) >= 0, "sim_cash_non_negative")
		max_stress = maxf(max_stress, st_now)

	return {
		"cash": int(gs.get("cash")),
		"debt": int(gs.get("debt")),
		"stress": float(gs.get("stress")),
		"max_stress": max_stress,
		"sharpness": float(gs.get("match_sharpness")),
		"trust": float(gs.get("manager_trust")),
		"bought_boot": bought_boot,
		"season_done": bool(gs.get("season_completed_pending")),
		"captain_spiral": bool(gs.call("has_flag", "spiral_captain_threshold_hit")),
		"nightlife_spiral": bool(gs.call("has_flag", "spiral_nightlife_threshold_hit")),
		"debt_spiral": bool(gs.call("has_flag", "spiral_debt_threshold_hit"))
	}

# ---------------------------------------------------------------------------
# 7. Sprint 2 — Ofsayt, Genis RPG Stat Hissi, Skyrim + Ozel Antrenor, LLM Temizligi
# ---------------------------------------------------------------------------
func test_sprint2_gameplay_and_clean_llm() -> bool:
	# 7a. FIFA Kural 11 Ofsayt Testleri (Home team_0 -> +X hucum)
	var def_xs: Array[float] = [420.0, 260.0, 240.0, 120.0] # 2. en geri savunmaci x=260.0 (GK=420)
	var offside_line: float = TacticsHelper.compute_offside_line_x(0, 180.0, def_xs)
	assert_true(absf(offside_line - 260.0) < 0.1, "offside_line_tracks_second_last_defender")
	assert_eq(TacticsHelper.is_position_offside(0, 290.0, 180.0, def_xs, 5.0), true, "offside_ahead_of_second_last_def")
	assert_eq(TacticsHelper.is_position_offside(0, 250.0, 180.0, def_xs, 5.0), false, "onside_behind_second_last_def")
	assert_eq(TacticsHelper.is_position_offside(0, -40.0, -80.0, def_xs, 5.0), false, "onside_in_own_half")
	assert_eq(TacticsHelper.is_position_offside(0, 280.0, 310.0, def_xs, 5.0), false, "onside_behind_ball")

	# 7b. RPG Stat Hissiyati (70 vs 90 belirgin fark yaratmali!)
	var low_st := FootballerStats.create_preset(70, 70, 70, 70, 70, 70, 70, 55, 55, 70)
	var high_st := FootballerStats.create_preset(90, 90, 90, 90, 90, 90, 90, 55, 55, 70)
	assert_true(high_st.get_move_speed() - low_st.get_move_speed() >= 18.0, "rpg_move_speed_gap_felt")
	assert_true(high_st.get_max_kick_speed() - low_st.get_max_kick_speed() >= 90.0, "rpg_kick_speed_gap_felt")
	assert_true(high_st.get_max_spin() - low_st.get_max_spin() >= 0.55, "rpg_spin_gap_felt")
	assert_true(low_st.get_pass_error_radians() > high_st.get_pass_error_radians() * 2.5, "rpg_pass_accuracy_gap_felt")

	# 7c. Skyrim Kullanim XP + Ozel Antrenor Hibriti
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "sprint2_gs_present")
	if gs != null:
		gs.set("suppress_disk_save", true)
		gs.call("start_new_career", "SkyrimTest", FootballerStats.Position.CAM)
		assert_eq(bool(gs.call("has_personal_trainer")), false, "trainer_starts_false")
		# Ozel antrenor yokken seviye atlamak serbest stat puani VERMEZ!
		var free_before: int = int(gs.get("free_stat_points"))
		gs.call("add_career_xp", 200)
		assert_eq(int(gs.get("free_stat_points")), free_before, "level_up_without_trainer_gives_0_free_points")
		# Kullanim XP'si ile stat organik olarak artar
		var shoot_before: int = int((gs.get("player_stats") as FootballerStats).shooting)
		var gained_txt: String = str(gs.call("add_skill_usage_xp", "shooting", 500.0))
		assert_true(not gained_txt.is_empty(), "skyrim_usage_xp_bumps_stat")
		assert_true(int((gs.get("player_stats") as FootballerStats).shooting) > shoot_before, "skyrim_shooting_incremented")
		# Ozel Antrenor satin al -> 2x kullanim XP ve seviye atlayinca +2 serbest puan!
		gs.set("cash", 3000)
		var buy_res: Dictionary = gs.call("purchase_shop_item", &"personal_trainer") as Dictionary
		assert_eq(bool(buy_res.get("ok", false)), true, "personal_trainer_purchasable")
		assert_eq(bool(gs.call("has_personal_trainer")), true, "personal_trainer_now_owned")
		var free_pre_lvl: int = int(gs.get("free_stat_points"))
		gs.call("add_career_xp", 350)
		assert_true(int(gs.get("free_stat_points")) >= free_pre_lvl + 2, "level_up_with_trainer_gives_free_points")
		# Taktik display name helper
		gs.set("active_match_tactic", &"high_press")
		assert_eq(str(gs.call("get_tactic_display_name")), "Yuksek Pres", "tactic_display_name_high_press")
		gs.set("suppress_disk_save", false)

	# 7d. Local LLM Tam Temizlik Dogrulamasi (V1_BOARD 3.1)
	assert_eq(root.get_node_or_null("LocalLLMManager"), null, "local_llm_autoload_removed")
	assert_eq(FileAccess.file_exists("res://scripts/core/local_llm_manager.gd"), false, "local_llm_script_deleted")
	var sm: Node = root.get_node_or_null("SettingsManager")
	if sm != null:
		assert_eq("local_llm_enabled" in sm, false, "settings_manager_no_llm_flag")
	return true

# ---------------------------------------------------------------------------
# 8. Sprint 3 — Yeni Odalar (Hastane, Halisaha), Sahil Banki, Pub & Assetler
# ---------------------------------------------------------------------------
func test_sprint3_world_and_interiors() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "sprint3_gs_present")
	if gs == null:
		return true

	# 8a. Yeni kalici binalarin bolge haritalamasi
	assert_eq(gs.call("get_zone_for_building", &"hospital"), &"square", "hospital_mapped_to_square")
	assert_eq(gs.call("get_zone_for_building", &"halisaha_arena"), &"club_campus", "halisaha_mapped_to_club_campus")

	# 8b. WorldZoneBuilder icinde Hastane, Halisaha ve Sahil Baba Banki dogrulamasi
	var wzb_script: Script = load("res://scripts/world/world_zone_builder.gd") as Script
	assert_true(wzb_script != null, "wzb_loaded")
	if wzb_script != null:
		var sq_spec: Dictionary = wzb_script.call("build_zone_spec", "town_coastal", &"square") as Dictionary
		var found_hosp: bool = false
		for b_v in (sq_spec.get("buildings", []) as Array):
			if (b_v as Dictionary).get("id", &"") == &"hospital":
				found_hosp = true
		assert_eq(found_hosp, true, "square_contains_permanent_hospital")

		var cc_spec: Dictionary = wzb_script.call("build_zone_spec", "town_coastal", &"club_campus") as Dictionary
		var found_hali: bool = false
		for b_v2 in (cc_spec.get("buildings", []) as Array):
			if (b_v2 as Dictionary).get("id", &"") == &"halisaha_arena":
				found_hali = true
		assert_eq(found_hali, true, "club_campus_contains_permanent_halisaha")

		var wf_spec: Dictionary = wzb_script.call("build_zone_spec", "town_coastal", &"waterfront") as Dictionary
		var found_baba_bench: bool = false
		for bp_v in (wf_spec.get("benches", []) as Array):
			var bp: Vector2 = bp_v as Vector2
			if bp.distance_to(Vector2(-95.0, 8.0)) <= 16.0:
				found_baba_bench = true
		assert_eq(found_baba_bench, true, "waterfront_beach_has_father_bench")

	# 8c. Sprint 3 kritik Gridwright assetleri projeye eksiksiz import edildi mi?
	var required_s3_assets: PackedStringArray = PackedStringArray([
		"res://assets/sprites/sprint3/home/tv_f1.png",
		"res://assets/sprites/sprint3/home/toilet.png",
		"res://assets/sprites/sprint3/home/counter_hob.png",
		"res://assets/sprites/sprint3/food/pan_f1.png",
		"res://assets/sprites/sprint3/food/plate.png",
		"res://assets/sprites/sprint3/food/beer.png",
		"res://assets/sprites/sprint3/cafe/barrel.png",
		"res://assets/sprites/sprint3/hospital/hosp_bed.png",
		"res://assets/sprites/sprint3/hospital/iv_stand.png",
		"res://assets/sprites/sprint3/hospital/nurse_station.png",
		"res://assets/sprites/sprint3/mess/stain_1.png",
		"res://assets/sprites/sprint3/mess/papers_1.png",
		"res://assets/sprites/sprint3/town/bench_down.png",
		"res://assets/sprites/sprint3/town/floodlight_lamp.png"
	])
	for ap in required_s3_assets:
		assert_true(ResourceLoader.exists(ap), "s3_asset_exists:%s" % ap.get_file())
	return true

# ---------------------------------------------------------------------------
# 9. Sprint 4 — PC Hub, X Simulasyonu, Faturalar, Telefon, Yan Is, Kurtarici & Diyalog
# ---------------------------------------------------------------------------
func test_sprint4_pc_phone_jobs_reigns() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "sprint4_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "Test Oyuncu", FootballerStats.Position.ST)

	# 9a. Haftalik detayli faturalar (180 + 60 + 40 = 280 TL) & odeme & kesinti kontrolu
	assert_eq(int(gs.call("get_unpaid_bills_total")), 280, "town_weekly_bills_total_280")
	gs.set("cash", 500)
	var pay_r: Dictionary = gs.call("pay_bill", "rent") as Dictionary
	assert_eq(bool(pay_r.get("ok", false)), true, "pay_rent_succeeds")
	assert_eq(int(gs.get("cash")), 320, "pay_rent_deducts_180")
	assert_eq(int(gs.call("get_unpaid_bills_total")), 100, "remaining_bills_100_after_rent")
	# Gecikmis internet kesintisi & kira kontrolu
	gs.call("_increment_overdue_bills")
	assert_eq(bool(gs.call("is_internet_cut")), true, "overdue_internet_cuts_connection")
	gs.call("pay_bill", "internet")
	assert_eq(bool(gs.call("is_internet_cut")), false, "paying_internet_restores_connection")

	# 9b. Mesaj okunmamis sayaci + X begeni + Taraftar hissi
	gs.call("mark_messages_read")
	assert_eq(int(gs.get("unread_messages_count")), 0, "unread_cleared")
	gs.call("add_pc_message", "Hoca", "Idman", "Yarin 09:00 idman var.")
	assert_eq(int(gs.get("unread_messages_count")), 1, "unread_incremented_on_new_msg")
	gs.call("add_pc_social", "@Tribun", "#Mac", "Harika gol!", true)
	var posts: Array = gs.get("pc_social_posts") as Array
	assert_true(not posts.is_empty(), "social_post_added")
	if not posts.is_empty():
		var base_likes: int = int((posts[0] as Dictionary).get("likes", 0))
		gs.call("toggle_like_social_post", 0)
		assert_eq(int((posts[0] as Dictionary).get("likes", 0)), base_likes + 1, "social_like_toggles_up")
	gs.set("fan_reputation", 24.0)
	var fs_low: Dictionary = gs.call("get_fan_sentiment_info") as Dictionary
	assert_true(str(fs_low.get("label", "")).to_upper().contains("TEPKILI"), "low_fan_sentiment_detected")

	# 9c. Yan is basvurusu ve vardiya saatleri
	var apply_res: Dictionary = gs.call("apply_for_side_job", &"cafe_barista") as Dictionary
	assert_eq(bool(apply_res.get("ok", false)), true, "apply_side_job_succeeds")
	assert_eq(gs.get("active_side_job_id"), &"cafe_barista", "active_side_job_saved")
	gs.set("current_time_minutes", 13 * 60)
	assert_eq(bool(gs.call("is_within_side_job_shift", &"cafe_barista")), true, "within_cafe_shift_at_13")
	gs.set("current_time_minutes", 21 * 60)
	assert_eq(bool(gs.call("is_within_side_job_shift", &"cafe_barista")), false, "outside_cafe_shift_at_21")

	# 9d. Konuma gore 02:00 bayilma kurtaricilari
	var r_cafe: Dictionary = gs.call("resolve_pass_out_rescuer", &"corner_cafe") as Dictionary
	var r_club: Dictionary = gs.call("resolve_pass_out_rescuer", &"nightclub") as Dictionary
	var r_wf: Dictionary = gs.call("resolve_pass_out_rescuer", &"waterfront") as Dictionary
	var r_sq: Dictionary = gs.call("resolve_pass_out_rescuer", &"square") as Dictionary
	assert_eq(r_cafe.get("id", &""), &"cafe2_host", "rescuer_corner_cafe_is_kahveci")
	assert_eq(r_club.get("id", &""), &"mate_nightlife", "rescuer_nightclub_is_teammate")
	assert_eq(r_wf.get("id", &""), &"father_main", "rescuer_waterfront_is_father")
	assert_eq(r_sq.get("id", &""), &"capt_main", "rescuer_square_is_captain")

	# 9e. Kisilik bazli yan is gorulme & kurtarici diyalog tepkileri
	var dr_script: Script = load("res://scripts/core/dialogue_runner.gd") as Script
	assert_true(dr_script != null, "dialogue_runner_loaded")
	if dr_script != null:
		gs.set("pending_rescuer_reaction", false)
		gs.set("side_job_spotted_day", int(gs.get("total_days")))
		gs.set("side_job_spotted_venue", "limanda kasa tasirken")
		var p_arrogant := NPCProfile.new()
		p_arrogant.id = &"test_arr"
		p_arrogant.full_name = "Kibirli Bot"
		p_arrogant.temperament = &"arrogant"
		p_arrogant.role = &"teammate"
		var p_stoic := NPCProfile.new()
		p_stoic.id = &"test_stoic"
		p_stoic.full_name = "Stoaci Bot"
		p_stoic.temperament = &"stoic"
		p_stoic.role = &"teammate"
		var r1: Dictionary = dr_script.call("build_world_reaction_context", p_arrogant) as Dictionary
		var r2: Dictionary = dr_script.call("build_world_reaction_context", p_stoic) as Dictionary
		assert_eq(str(r1.get("kind", "")), "side_job_spotted", "arrogant_reacts_to_side_job")
		assert_eq(str(r2.get("kind", "")), "side_job_spotted", "stoic_reacts_to_side_job")
		assert_true(str(r1.get("line", "")) != str(r2.get("line", "")), "personality_changes_side_job_reaction")

		# Kurtarici hafizasi testi
		gs.set("pending_rescuer_reaction", true)
		gs.set("last_rescuer_id", &"test_stoic")
		var r3: Dictionary = dr_script.call("build_world_reaction_context", p_stoic) as Dictionary
		assert_eq(str(r3.get("kind", "")), "rescuer", "rescuer_memory_fires_for_rescuer")

	# 9f. PhoneModal & SideJobMinigameModal sahne agacinda temiz kurulup siliniyor mu?
	var pm_script: Script = load("res://scripts/ui/phone_modal.gd") as Script
	assert_true(pm_script != null, "phone_modal_script_loaded")
	if pm_script != null:
		var pm: Control = pm_script.new() as Control
		root.add_child(pm)
		await process_frame
		pm.call("open_phone", &"bills")
		assert_eq(pm.visible, true, "phone_modal_opens")
		pm.call("close_phone")
		assert_eq(pm.visible, false, "phone_modal_closes")
		pm.queue_free()

	var sj_script: Script = load("res://scripts/ui/side_job_minigame_modal.gd") as Script
	assert_true(sj_script != null, "side_job_modal_script_loaded")
	if sj_script != null:
		var sj: Control = sj_script.new() as Control
		root.add_child(sj)
		await process_frame
		sj.call("start_job", &"harbor_crates")
		assert_eq(sj.visible, true, "side_job_modal_opens")
		sj.queue_free()
	await process_frame

	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 10. Sprint 5 — 18 Hafta Tempo, Hikaye/Sinematik, Kayip Cuzdan & 3'lu Iliski
# ---------------------------------------------------------------------------
func test_sprint5_story_wallet_romance() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var qd: Node = root.get_node_or_null("QuestDirector")
	var udb: Node = root.get_node_or_null("UniverseDB")
	assert_true(gs != null and qd != null and udb != null, "sprint5_autoloads_present")
	if gs == null or qd == null or udb == null:
		return true

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "Sprint5 Test", FootballerStats.Position.CAM)
	qd.call("reset_all")

	# 10a. Kayip Cuzdan dahil 11 gorev yuklendi & haftalar 18 haftaya yayildi
	var qdefs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(qdefs.size() >= 11, "sprint5_at_least_11_quests_loaded")
	assert_true(qdefs.has("sq_kayip_cuzdan_01"), "wallet_quest_loaded")
	assert_eq(int(((qdefs["arc_baba_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 3, "baba_arc_week_3")
	assert_eq(int(((qdefs["sq_kayip_cuzdan_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 5, "wallet_quest_week_5")
	assert_eq(int(((qdefs["sq_aldatan_es_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 2, "aldatan_es_week_2")
	assert_eq(int(((qdefs["arc_barista_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 9, "barista_week_9")
	assert_eq(int(((qdefs["sq_ufak_kacamak_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 11, "ufak_kacamak_week_11")
	assert_eq(int(((qdefs["sq_baskanin_yegeni_01"] as Dictionary)["triggers"] as Dictionary)["player_conditions"]["min_weeks_at_club"]), 4, "nephew_week_4")

	# 10b. Aldatan Es post_training kilidi (antrenman bitmeden tetiklenmez!)
	var sq_map: Dictionary = qd.get("started_quests") as Dictionary
	sq_map["main_act1_01"] = { "cast_vars": {}, "bound_npc_id": "", "finished": true }
	var p_trigs: Array = qd.get("pending_triggers") as Array
	p_trigs.append({ "quest_id": "sq_aldatan_es_01", "node_id": "act2_training_confrontation", "location": "training_ground_exit", "unlock_day": 1, "min_season": 1 })
	gs.set("trained_today", false)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_exit")), false, "aldatan_es_blocked_before_training")
	gs.set("trained_today", true)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_exit")), true, "aldatan_es_ready_after_training")
	qd.call("reset_all")

	# 10c. Baba arki sekreter + odadan yuruyerek cikis, Ufak Kacamak Halisaha/Hastane/kaos
	var baba_n3: Dictionary = ((qdefs["arc_baba_01"] as Dictionary)["nodes"] as Dictionary)["act3_chairmans_offer"] as Dictionary
	assert_true(str(baba_n3).contains("secretary"), "baba_arc_has_secretary_intro")
	var baba_clean: Dictionary = ((qdefs["arc_baba_01"] as Dictionary)["nodes"] as Dictionary)["act3_lobby_clean_calm"] as Dictionary
	assert_true(str(baba_clean).contains("ofis_door"), "baba_arc_walks_out_of_office")
	var uk_brawl: Dictionary = ((qdefs["sq_ufak_kacamak_01"] as Dictionary)["nodes"] as Dictionary)["act5_brawl_outro"] as Dictionary
	assert_true(str(uk_brawl).contains("shake") and str(uk_brawl).contains("white"), "uk_brawl_has_white_flash_and_shake")
	var uk_hosp: Dictionary = ((qdefs["sq_ufak_kacamak_01"] as Dictionary)["nodes"] as Dictionary)["act7a_tin_trophy"] as Dictionary
	assert_true(str(uk_hosp).contains("hosp_bed") and str(uk_hosp).contains("doctor"), "uk_injury_moves_to_hospital_bed")
	var ae_stealth: Dictionary = ((qdefs["sq_aldatan_es_01"] as Dictionary)["nodes"] as Dictionary)["act3_alley_suspicion"] as Dictionary
	assert_true(str(ae_stealth).contains("alley_far_away") and str(ae_stealth).contains("alley_stealth_peek"), "aldatan_es_alley_stealth_choreography")

	# 10d. 3 Karakterli Karmasik Iliski Motoru (Barista, Foto Muhabiri, Muzisyen)
	var p_barista: NPCProfile = udb.call("find_npc_by_id", &"barista_main") as NPCProfile
	var p_reporter: NPCProfile = udb.call("find_npc_by_id", &"romance_reporter") as NPCProfile
	var p_musician: NPCProfile = udb.call("find_npc_by_id", &"romance_musician") as NPCProfile
	assert_true(p_barista != null and p_barista.is_romantic_partner, "romance_barista_present")
	assert_true(p_reporter != null and p_reporter.is_romantic_partner, "romance_reporter_present")
	assert_true(p_musician != null and p_musician.is_romantic_partner, "romance_musician_present")

	# Arkadas tanistirmasi
	var r_rep_pre: Dictionary = gs.call("get_romance_state", &"romance_reporter") as Dictionary
	assert_eq(bool(r_rep_pre.get("introduced", true)), false, "reporter_starts_unintroduced")
	var intro_res: String = str(gs.call("introduce_romance_partner", &"romance_reporter", "Takim Arkadasin"))
	assert_true(not intro_res.is_empty(), "friend_introduces_reporter")
	var r_rep_post: Dictionary = gs.call("get_romance_state", &"romance_reporter") as Dictionary
	assert_eq(bool(r_rep_post.get("introduced", false)), true, "reporter_now_introduced")

	# Barista ile sevgili ol -> sonra Muzisyenle bulus -> Barista kiskansin!
	gs.set("cash", 1000)
	gs.call("perform_romance_action", &"barista_main", &"date")
	gs.call("perform_romance_action", &"barista_main", &"date")
	gs.call("perform_romance_action", &"barista_main", &"date")
	var b_st: Dictionary = gs.call("get_romance_state", &"barista_main") as Dictionary
	assert_true(int(b_st.get("stage", 0)) >= 2, "barista_reaches_dating_stage")

	# Baska biriyle randevuya cik -> aktif partnerde kiskanclik dogar!
	gs.call("perform_romance_action", &"romance_musician", &"date")
	gs.call("perform_romance_action", &"romance_musician", &"date")
	var b_st_after: Dictionary = gs.call("get_romance_state", &"barista_main") as Dictionary
	assert_true(float(b_st_after.get("jealousy", 0.0)) >= 50.0, "multi_dating_triggers_jealousy")

	# Diyalog motoru kiskanclik yuzlesmesini uretiyor mu?
	var dr_script: Script = load("res://scripts/core/dialogue_runner.gd") as Script
	if dr_script != null and p_barista != null:
		var chat_j: Dictionary = dr_script.call("build_daily_chat", p_barista, udb.get("dialogues_data"), udb.get("personalities_data"), false, false) as Dictionary
		assert_eq(str(chat_j.get("reaction_kind", "")), "romance_jealousy", "dialogue_triggers_jealousy_confrontation")

	# PhoneModal Iliski sekmesi acilip kapaniyor mu?
	var pm_script: Script = load("res://scripts/ui/phone_modal.gd") as Script
	if pm_script != null:
		var pm: Control = pm_script.new() as Control
		root.add_child(pm)
		await process_frame
		pm.call("open_phone", &"romance")
		assert_eq(pm.visible, true, "phone_romance_tab_opens")
		pm.call("close_phone")
		pm.queue_free()
		await process_frame

	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 11. Kulvar 3 (3.2 & 3.3) — 0 ms Turkce Tepki Motoru: 6 Arketip x Tum Baglamlar
# ---------------------------------------------------------------------------
func _assert_clean_turkish_reaction(txt: String, label: String) -> void:
	assert_true(not txt.strip_edges().is_empty(), label + "_non_empty")
	assert_eq(txt.contains("[AI]"), false, label + "_no_ai_badge")
	assert_eq(txt.to_lower().contains("oyuncu"), false, label + "_no_third_person_oyuncu")
	for bad_sym in ["▶", "▼", "✕", "✓", "↑", "↓", "♥"]:
		assert_eq(txt.contains(bad_sym), false, label + "_no_missing_glyph")

func test_reaction_engine_archetypes_and_contexts() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	assert_true(gs != null and udb != null, "reaction_autoloads_present")
	if gs == null or udb == null:
		return true

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "Umut", FootballerStats.Position.CAM)
	udb.call("reset_reaction_history")

	# 11a. 6 Karakter Arketip Profili
	var p_stoic := NPCProfile.new()
	p_stoic.id = &"arch_stoic"
	p_stoic.full_name = "Kemal (Baba)"
	p_stoic.temperament = &"calm"
	p_stoic.interest = &"family"
	p_stoic.philosophy = &"stoic"
	p_stoic.role = &"father"
	p_stoic.is_football_world = false
	p_stoic.affection = 55.0

	var p_cheer := NPCProfile.new()
	p_cheer.id = &"arch_cheerful"
	p_cheer.full_name = "Mert"
	p_cheer.temperament = &"cheerful"
	p_cheer.interest = &"tactics"
	p_cheer.philosophy = &"loyal"
	p_cheer.role = &"teammate"
	p_cheer.is_football_world = true
	p_cheer.affection = 58.0
	p_cheer.pitch_trust = 60.0

	var p_car := NPCProfile.new()
	p_car.id = &"arch_tense_car"
	p_car.full_name = "Bora"
	p_car.temperament = &"arrogant"
	p_car.interest = &"cars"
	p_car.philosophy = &"machiavellian"
	p_car.role = &"teammate"
	p_car.is_football_world = true
	p_car.affection = 50.0
	p_car.pitch_trust = 55.0

	var p_coach := NPCProfile.new()
	p_coach.id = &"arch_coach"
	p_coach.full_name = "Yilmaz Hoca"
	p_coach.temperament = &"calm"
	p_coach.interest = &"tactics"
	p_coach.philosophy = &"perfectionist"
	p_coach.role = &"coach"
	p_coach.is_football_world = true
	p_coach.affection = 55.0
	p_coach.pitch_trust = 58.0

	var p_press := NPCProfile.new()
	p_press.id = &"arch_journalist"
	p_press.full_name = "Selin (Gazeteci)"
	p_press.temperament = &"cheerful"
	p_press.interest = &"money"
	p_press.philosophy = &"machiavellian"
	p_press.role = &"journalist"
	p_press.is_football_world = false
	p_press.affection = 52.0

	var p_club := NPCProfile.new()
	p_club.id = &"arch_club_guest"
	p_club.full_name = "Defne"
	p_club.temperament = &"cheerful"
	p_club.interest = &"nightlife"
	p_club.philosophy = &"hedonist"
	p_club.role = &"regular"
	p_club.is_football_world = false
	p_club.affection = 54.0

	var archetype_specs: Array[Dictionary] = [
		{ "npc": p_stoic, "expected": &"stoic", "extra": {} },
		{ "npc": p_cheer, "expected": &"cheerful", "extra": {} },
		{ "npc": p_car, "expected": &"tense_car", "extra": {} },
		{ "npc": p_coach, "expected": &"strict_coach", "extra": {} },
		{ "npc": p_press, "expected": &"journalist", "extra": {} },
		{ "npc": p_club, "expected": &"nightclub_guest", "extra": { "is_nightclub_guest": true, "venue_type": &"nightclub" } }
	]

	for sp in archetype_specs:
		var got_arch: StringName = DialogueReactionEngine.resolve_archetype(sp["npc"] as NPCProfile, sp["extra"] as Dictionary)
		assert_eq(got_arch, sp["expected"], "archetype_resolve_%s" % String(sp["expected"]))

	# 11b. Baglam 1 — Yan iste gorulme (tum 6 arketip!)
	gs.set("pending_rescuer_reaction", false)
	gs.set("injured_days_left", 0)
	gs.set("last_match_echo", &"")
	gs.set("fan_reputation", 55.0)
	gs.set("media_reputation", 50.0)
	gs.set("side_job_spotted_day", int(gs.get("total_days")))
	gs.set("side_job_spotted_venue", "kafede garsonluk yaparken")
	var sj_lines: Dictionary = {}
	for sp in archetype_specs:
		var arch_id: String = String(sp["expected"])
		var r: Dictionary = udb.call("generate_npc_reaction", sp["npc"], sp["extra"]) as Dictionary
		assert_eq(str(r.get("kind", "")), "side_job_spotted", "ctx_side_job_kind_%s" % arch_id)
		assert_eq(r.get("archetype", &""), sp["expected"], "ctx_side_job_arch_%s" % arch_id)
		var l: String = str(r.get("line", ""))
		_assert_clean_turkish_reaction(l, "ctx_side_job_%s" % arch_id)
		assert_true(l.contains("kafede garsonluk yaparken"), "ctx_side_job_mentions_venue_%s" % arch_id)
		assert_true(l.contains("Umut"), "ctx_side_job_mentions_player_%s" % arch_id)
		sj_lines[l] = true
	assert_eq(sj_lines.size(), 6, "ctx_side_job_all_6_archetypes_distinct")

	# 11c. Baglam 2 — Sakatlik (tum 6 arketip!)
	gs.set("side_job_spotted_day", -10)
	gs.set("side_job_spotted_venue", "")
	gs.set("injured_days_left", 4)
	var inj_lines: Dictionary = {}
	for sp in archetype_specs:
		var arch_id: String = String(sp["expected"])
		var r: Dictionary = udb.call("generate_npc_reaction", sp["npc"], sp["extra"]) as Dictionary
		assert_eq(str(r.get("kind", "")), "injured", "ctx_injured_kind_%s" % arch_id)
		var l: String = str(r.get("line", ""))
		_assert_clean_turkish_reaction(l, "ctx_injured_%s" % arch_id)
		assert_true(l.contains("4"), "ctx_injured_mentions_days_%s" % arch_id)
		inj_lines[l] = true
	assert_eq(inj_lines.size(), 6, "ctx_injured_all_6_archetypes_distinct")

	# 11d. Baglam 3 — Galibiyet yankisi (big_win + mvp_hero, tum 6 arketip!)
	gs.set("injured_days_left", 0)
	gs.set("last_match_echo", &"big_win")
	var win_lines: Dictionary = {}
	var win_by_arch: Dictionary = {}
	for sp in archetype_specs:
		var arch_id: String = String(sp["expected"])
		var r: Dictionary = udb.call("generate_npc_reaction", sp["npc"], sp["extra"]) as Dictionary
		assert_eq(str(r.get("kind", "")), "match_echo_win", "ctx_win_echo_kind_%s" % arch_id)
		var l: String = str(r.get("line", ""))
		_assert_clean_turkish_reaction(l, "ctx_win_echo_%s" % arch_id)
		win_lines[l] = true
		win_by_arch[arch_id] = l
	assert_eq(win_lines.size(), 6, "ctx_win_echo_all_6_archetypes_distinct")

	gs.set("last_match_echo", &"mvp_hero")
	var mvp_lines: Dictionary = {}
	for sp in archetype_specs:
		var arch_id: String = String(sp["expected"])
		var r: Dictionary = udb.call("generate_npc_reaction", sp["npc"], sp["extra"]) as Dictionary
		assert_eq(str(r.get("kind", "")), "match_echo_mvp", "ctx_mvp_echo_kind_%s" % arch_id)
		var l: String = str(r.get("line", ""))
		_assert_clean_turkish_reaction(l, "ctx_mvp_echo_%s" % arch_id)
		assert_true(l != str(win_by_arch.get(arch_id, "")), "ctx_mvp_differs_from_win_%s" % arch_id)
		mvp_lines[l] = true
	assert_eq(mvp_lines.size(), 6, "ctx_mvp_echo_all_6_archetypes_distinct")

	# 11e. Baglam 4 — Maglubiyet yankisi (tough_loss, tum 6 arketip!)
	gs.set("last_match_echo", &"tough_loss")
	var loss_lines: Dictionary = {}
	for sp in archetype_specs:
		var arch_id: String = String(sp["expected"])
		var r: Dictionary = udb.call("generate_npc_reaction", sp["npc"], sp["extra"]) as Dictionary
		assert_eq(str(r.get("kind", "")), "match_echo_loss", "ctx_loss_echo_kind_%s" % arch_id)
		var l: String = str(r.get("line", ""))
		_assert_clean_turkish_reaction(l, "ctx_loss_echo_%s" % arch_id)
		assert_true(l != str(win_by_arch.get(arch_id, "")), "ctx_loss_differs_from_win_%s" % arch_id)
		loss_lines[l] = true
	assert_eq(loss_lines.size(), 6, "ctx_loss_echo_all_6_archetypes_distinct")

	# 11f. Medya itibari (hostile vs spotlight/news) & Iliski duzeyi (cold vs close) & Interest x Philosophy etkisi
	gs.set("last_match_echo", &"")
	var empty_news: Array[Dictionary] = []
	gs.set("pc_news", empty_news)
	gs.set("media_reputation", 20.0)
	var r_m_low: Dictionary = udb.call("generate_npc_reaction", p_press) as Dictionary
	assert_eq(str(r_m_low.get("kind", "")), "media_crisis", "media_low_triggers_crisis")
	assert_eq(r_m_low.get("media_tier", &""), &"hostile", "media_tier_hostile")

	gs.set("media_reputation", 84.0)
	var r_m_high: Dictionary = udb.call("generate_npc_reaction", p_press) as Dictionary
	assert_eq(str(r_m_high.get("kind", "")), "media_hype", "media_high_triggers_hype")
	assert_eq(r_m_high.get("media_tier", &""), &"spotlight", "media_tier_spotlight")
	assert_true(str(r_m_low.get("line", "")) != str(r_m_high.get("line", "")), "media_rep_changes_reaction")

	gs.call("add_pc_news", "Umut Sahada Ruzgar Estirdi", "Kasaba Spor galibiyetinde basrol.")
	var r_m_news: Dictionary = udb.call("generate_npc_reaction", p_press) as Dictionary
	assert_eq(str(r_m_news.get("kind", "")), "media_news", "media_headline_triggers_news")
	assert_true(str(r_m_news.get("line", "")).contains("Umut Sahada Ruzgar Estirdi"), "media_news_quotes_headline")
	gs.set("pc_news", empty_news)

	gs.set("media_reputation", 50.0)
	p_cheer.affection = 18.0
	p_cheer.pitch_trust = 20.0
	var r_cold: Dictionary = udb.call("generate_npc_reaction", p_cheer, {}, "ambient_daily") as Dictionary
	p_cheer.affection = 88.0
	p_cheer.pitch_trust = 85.0
	var r_close: Dictionary = udb.call("generate_npc_reaction", p_cheer, {}, "ambient_daily") as Dictionary
	assert_eq(r_cold.get("relation_tier", &""), &"cold", "rel_tier_cold")
	assert_eq(r_close.get("relation_tier", &""), &"close", "rel_tier_close")
	assert_true(str(r_cold.get("line", "")) != str(r_close.get("line", "")), "relation_level_changes_reaction")

	# Interest x Philosophy kombinasyonu (ayni arketip ve ayni notr iliski duzeyinde farkli cikti!)
	var p_ip_a := NPCProfile.new()
	p_ip_a.id = &"ip_tactics_perf"
	p_ip_a.temperament = &"calm"
	p_ip_a.interest = &"tactics"
	p_ip_a.philosophy = &"perfectionist"
	p_ip_a.role = &"teammate"
	p_ip_a.affection = 50.0
	p_ip_a.pitch_trust = 50.0
	var p_ip_b := NPCProfile.new()
	p_ip_b.id = &"ip_money_mach"
	p_ip_b.temperament = &"calm"
	p_ip_b.interest = &"money"
	p_ip_b.philosophy = &"machiavellian"
	p_ip_b.role = &"teammate"
	p_ip_b.affection = 50.0
	p_ip_b.pitch_trust = 50.0
	var r_ip_a: Dictionary = udb.call("generate_npc_reaction", p_ip_a, {}, "ambient_daily") as Dictionary
	var r_ip_b: Dictionary = udb.call("generate_npc_reaction", p_ip_b, {}, "ambient_daily") as Dictionary
	assert_true(str(r_ip_a.get("line", "")) != str(r_ip_b.get("line", "")), "interest_philosophy_changes_reaction")

	# 11g. Hoca konusmalari (Mac Oncesi locker_room + Devre Arasi fm_sim_overlay)
	gs.set("next_opponent_name", "Kuzey FK")
	gs.set("active_match_tactic", &"high_press")
	var pre_cap: String = str(udb.call("generate_coach_talk", { "phase": "pre_match", "squad_role": &"captain", "manager_trust": 82.0 }))
	var pre_bench: String = str(udb.call("generate_coach_talk", { "phase": "pre_match", "squad_role": &"bench", "manager_trust": 30.0 }))
	_assert_clean_turkish_reaction(pre_cap, "coach_pre_captain")
	_assert_clean_turkish_reaction(pre_bench, "coach_pre_bench")
	assert_true(pre_cap.contains("Kuzey FK") and pre_cap != pre_bench, "coach_pre_distinct_by_role")

	var ht_lead: String = str(udb.call("generate_coach_talk", { "phase": "halftime", "home_goals": 2, "away_goals": 0, "match_rating": 8.1, "stamina": 72 }))
	var ht_trail: String = str(udb.call("generate_coach_talk", { "phase": "halftime", "home_goals": 0, "away_goals": 2, "match_rating": 5.8, "stamina": 30 }))
	var ht_bench: String = str(udb.call("generate_coach_talk", { "phase": "halftime", "home_goals": 1, "away_goals": 1, "bench_waiting": true, "bench_sub_in_min": 62 }))
	_assert_clean_turkish_reaction(ht_lead, "coach_ht_lead")
	_assert_clean_turkish_reaction(ht_trail, "coach_ht_trail")
	_assert_clean_turkish_reaction(ht_bench, "coach_ht_bench")
	assert_true(ht_lead.contains("2-0") and ht_trail.contains("0-2") and ht_bench.contains("62"), "coach_ht_score_and_sub_min")
	assert_true(ht_lead != ht_trail and ht_trail != ht_bench, "coach_ht_distinct_by_state")

	# 11h. Gece kulubu icki ikrami (building_interior) — kompakt balon ve baglam duyarliligi
	gs.set("last_match_echo", &"mvp_hero")
	var drink_mvp: String = str(udb.call("generate_nightclub_drink_reaction", p_club))
	gs.set("last_match_echo", &"tough_loss")
	var drink_loss: String = str(udb.call("generate_nightclub_drink_reaction", p_club))
	gs.set("last_match_echo", &"")
	var drink_car: String = str(udb.call("generate_nightclub_drink_reaction", p_car))
	_assert_clean_turkish_reaction(drink_mvp, "club_drink_mvp")
	_assert_clean_turkish_reaction(drink_loss, "club_drink_loss")
	_assert_clean_turkish_reaction(drink_car, "club_drink_car")
	assert_true(drink_mvp.length() <= 130 and drink_loss.length() <= 130 and drink_car.length() <= 130, "club_drink_compact_bubble")
	assert_true(drink_mvp != drink_loss and drink_loss != drink_car, "club_drink_varies_by_context_and_personality")

	# 11i. StoryDialogueBox 0 ms senkron acilis (load() ile, sifir sizinti!)
	var dbox_scene: PackedScene = load("res://scenes/ui/story_dialogue_box.tscn") as PackedScene
	assert_true(dbox_scene != null, "dbox_scene_loaded_for_reaction_test")
	if dbox_scene != null:
		var dbox: Control = dbox_scene.instantiate() as Control
		root.add_child(dbox)
		await process_frame
		gs.set("last_match_echo", &"big_win")
		dbox.call("open_daily_chat", p_press)
		var txt_lbl: Label = dbox.find_child("TextLabel", true, false) as Label
		assert_true(txt_lbl != null, "dbox_text_label_found")
		if txt_lbl != null:
			_assert_clean_turkish_reaction(txt_lbl.text, "dbox_daily_chat_0ms")
		dbox.call("open_bot_chat", p_club, "clear")
		if txt_lbl != null:
			_assert_clean_turkish_reaction(txt_lbl.text, "dbox_bot_chat_0ms")
		dbox.queue_free()
		await process_frame

	gs.set("last_match_echo", &"")
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 12. Paket 0 — Kulvar 4: Mac Crash Guvenligi, 72' Tek Sonuc Kilidi, PES Kontrol & Saat/Forma Senkronu
# ---------------------------------------------------------------------------
func test_paket0_match_integrity_and_rules() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "paket0_gamestate_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "Umut", FootballerStats.Position.WING)
	gs.call("add_flag", "match_tutorial_seen")

	# 12a. 4.1 — Stale kok match_prototype.tscn temizligi & Windows AccessKit crash korumasi
	assert_true(not FileAccess.file_exists("res://match_prototype.tscn"), "paket0_stale_root_match_scene_removed")
	assert_true(ResourceLoader.exists("res://scenes/match/match_prototype.tscn"), "paket0_canonical_match_scene_exists")
	assert_eq(int(ProjectSettings.get_setting("accessibility/general/accessibility_support", 0)), 2, "paket0_accesskit_disabled_for_win_stability")

	# 12b. 4.4 — Tum 22 senaryo x 3 mevki (CAM=10, ST=9, WING=11) + ozel senaryolarda benzersiz forma numaralari
	var positions: Array[FootballerStats.Position] = [
		FootballerStats.Position.CAM,
		FootballerStats.Position.ST,
		FootballerStats.Position.WING
	]
	for pos in positions:
		var st_stats := FootballerStats.new()
		st_stats.position = pos
		var p_num: int = ScenarioGenerator.get_player_shirt_number(st_stats)
		for st_idx in range(int(ScenarioGenerator.ScenarioType.PENALTY_KICK) + 1):
			var sd: ScenarioGenerator.ScenarioData = ScenarioGenerator.generate_scenario(st_stats, 64, st_idx)
			var seen_home: Dictionary = { p_num: true }
			var seen_away: Dictionary = {}
			var dup_found: bool = false
			for act in sd.actors:
				if act.team_id == 0:
					if seen_home.has(act.number):
						dup_found = true
					seen_home[act.number] = true
				else:
					if seen_away.has(act.number):
						dup_found = true
					seen_away[act.number] = true
			assert_true(not dup_found, "paket0_unique_jerseys_pos%d_scen%d" % [int(pos), st_idx])
			# 4.3 — Hicbir senaryo ipucunda eski WASD / Sol Tik / [A/X] celiskisi kalmamali
			var hint_low: String = sd.objective_hint.to_lower()
			assert_true(not hint_low.contains("wasd") and not hint_low.contains("sol tik") and not sd.objective_hint.contains("[A/X]"), "paket0_pes_hint_clean_scen%d" % st_idx)

		# Ozel senaryolar (halisaha 0..2, yegen #99, tefeci penalti, sacma gun)
		for hr in range(3):
			var hd: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_halisaha_solo_scenario(hr)
			ScenarioGenerator.ensure_unique_shirt_numbers(hd, p_num)
			var h_home: Dictionary = { p_num: true }
			var h_dup: bool = false
			for act in hd.actors:
				if act.team_id == 0:
					if h_home.has(act.number):
						h_dup = true
					h_home[act.number] = true
			assert_true(not h_dup, "paket0_unique_jerseys_halisaha_%d_pos%d" % [hr, int(pos)])

		var neph: ScenarioGenerator.ScenarioData = ScenarioGenerator.build_nephew_test_scenario("Berkay", 62)
		ScenarioGenerator.ensure_unique_shirt_numbers(neph, p_num)
		var has_99: bool = false
		for act in neph.actors:
			if act.team_id == 0 and act.number == 99:
				has_99 = true
		assert_true(has_99, "paket0_nephew_99_preserved_pos%d" % int(pos))

	# 12c. Canli MatchPrototype sahnesi uzerinde 4.1 cleanup + 4.2 72' tek sonuc kilidi + 4.3 HUD + 4.4 saat senkronu
	var match_scene: PackedScene = load("res://scenes/match/match_prototype.tscn") as PackedScene
	assert_true(match_scene != null, "paket0_match_scene_loaded")
	if match_scene != null:
		var md: Node2D = match_scene.instantiate() as Node2D
		root.add_child(md)
		await process_frame
		await process_frame

		var m_ball: Node2D = md.get("ball") as Node2D
		var m_player: Node2D = md.get("player") as Node2D
		var m_hud: Node = md.get("hud") as Node
		var m_fm: Control = md.get("fm_overlay") as Control
		assert_true(m_ball != null and m_player != null and m_hud != null and m_fm != null, "paket0_match_refs_valid")

		# 4.3 — HUD kontrol ipucu canli PES semasiyla birebir uyumlu
		m_hud.call("on_match_state_changed", "SIRA SENDE", true, true, "")
		var hint_lbl: Label = m_hud.get("controls_hint") as Label
		assert_true(hint_lbl != null and hint_lbl.text.contains("Oklar:Kos") and hint_lbl.text.contains("C:Calim") and hint_lbl.text.contains("E:Hiz"), "paket0_hud_pes_controls_unified")

		# 4.2 — 72. dakikada direk -> gol -> golden sonra direk/aut/ikinci gol tekrari kesinlikle engellenmeli!
		md.set("match_minute", 72)
		md.call("_launch_interactive_scenario")
		await process_frame
		var clk_lbl: Label = m_hud.get("clock_label") as Label
		var sim_clk_lbl: Label = m_fm.get("sim_clock_label") as Label
		assert_eq(clk_lbl.text, "72'", "paket0_clock_synced_on_scenario_launch")
		assert_true(sim_clk_lbl.text.begins_with("72'"), "paket0_fm_clock_synced_on_scenario_launch")

		# Sahada oyuncu + takim arkadaslari arasinda cift #11 olmadigini canli dogrula (WING = #11!)
		var mates_arr: Array = md.get("active_mates") as Array
		var mate_11_found: bool = false
		for ma in mates_arr:
			if is_instance_valid(ma) and int(ma.get("shirt_number")) == 11:
				mate_11_found = true
		assert_true(not mate_11_found, "paket0_no_duplicate_11_with_wing_player")

		var goals_before: int = int(md.get("home_goals"))
		m_ball.set("last_touch_node", m_player)
		m_ball.set("global_position", Vector2(476.0, 20.0))
		md.call("_on_ball_post_hit", 250.0)
		md.call("_on_ball_post_hit", 260.0) # Ikinci direk tekrari debounced/tekil olmali
		var feed_after_post: PackedStringArray = m_fm.get("_feed_lines") as PackedStringArray
		var post_count_before_goal: int = 0
		for fl in feed_after_post:
			if "direkten dondu" in fl:
				post_count_before_goal += 1
		assert_eq(post_count_before_goal, 1, "paket0_post_hit_logged_once_before_goal")

		# Top direkten donup hemen kaleye girdi -> eski "direkten dondu" silinip tek temiz gol satiri yazilmali!
		md.call("_on_goal_entered", m_ball, 0)
		assert_eq(int(md.get("home_goals")), goals_before + 1, "paket0_goal_counted_once")

		# Golden sonra kale agina/direge carpmasi, aut sinyali ve ikinci gol sinyali tamamen kilitli olmali!
		md.call("_on_ball_post_hit", 290.0)
		md.call("_on_ball_out_of_bounds", &"goal_kick", Vector2(510.0, 0.0), 0)
		md.call("_on_goal_entered", m_ball, 0)
		assert_eq(int(md.get("home_goals")), goals_before + 1, "paket0_no_double_goal_after_lock")

		var feed_after_goal: PackedStringArray = m_fm.get("_feed_lines") as PackedStringArray
		var post_count_after_goal: int = 0
		var aut_count_after_goal: int = 0
		var goal_post_line_found: bool = false
		for fl in feed_after_goal:
			if "72'" in fl and "direkten dondu" in fl:
				post_count_after_goal += 1
			if "72'" in fl and "aut/tac" in fl:
				aut_count_after_goal += 1
			if "72'" in fl and "direge carpip aglarla bulustu" in fl:
				goal_post_line_found = true
		assert_eq(post_count_after_goal, 0, "paket0_no_contradictory_post_hit_after_goal")
		assert_eq(aut_count_after_goal, 0, "paket0_no_out_of_bounds_after_goal_lock")
		assert_true(goal_post_line_found, "paket0_single_clean_post_in_goal_feed")

		# 4.4 — Halisaha round gecislerinde saat 75'te takili kalmamali (76', 81', 86' senkron!)
		md.set("_is_halisaha_mode", true)
		md.set("_halisaha_round", 1)
		md.call("_launch_halisaha_round")
		await process_frame
		assert_eq(int(md.get("match_minute")), 81, "paket0_halisaha_round1_minute_81")
		assert_eq(clk_lbl.text, "81'", "paket0_halisaha_hud_clock_synced_81")
		assert_true(sim_clk_lbl.text.begins_with("81'"), "paket0_halisaha_fm_clock_synced_81")

		# 4.4 — Devre arasi donusu 46' saati senkron ve cift dakika oneki yok
		md.set("_is_halisaha_mode", false)
		md.set("match_minute", 45)
		md.set("_halftime_paused", true)
		md.call("_on_halftime_choice_selected", 0)
		assert_eq(int(md.get("match_minute")), 46, "paket0_halftime_resumes_at_46")
		assert_eq(clk_lbl.text, "46'", "paket0_halftime_hud_clock_46")
		var feed_ht: PackedStringArray = m_fm.get("_feed_lines") as PackedStringArray
		var last_ht_line: String = feed_ht[feed_ht.size() - 1] if not feed_ht.is_empty() else ""
		assert_true(not last_ht_line.contains("46'[/b] 46'"), "paket0_no_duplicate_minute_prefix_in_feed")

		# 4.1 — _clear_scenario_actors() tum sarkan referanslari guvenle temizlemeli
		md.call("_clear_scenario_actors")
		assert_true(m_ball.get("holder") == null and m_ball.get("last_touch_node") == null, "paket0_ball_refs_cleared_on_cleanup")
		assert_true((m_player.get("teammates") as Array).is_empty() and (m_player.get("opponents") as Array).is_empty(), "paket0_player_refs_cleared_on_cleanup")

		md.queue_free()
		await process_frame
		await process_frame

	Engine.time_scale = 1.0
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 13. Paket 3 (Kulvar 2): Modallar, Piksel Tema, Tipografi & HUD (2.1 - 2.5)
# ---------------------------------------------------------------------------
func test_paket3_ui_theme_typography_and_hud() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var sm: Node = root.get_node_or_null("SettingsManager")
	if gs != null:
		gs.set("suppress_disk_save", true)
		gs.call("start_new_career", "Umut", FootballerStats.Position.CAM)

	# 2.4a — Paylasilan net UI fontu (Gridwright-Story + spacing_space=1 + SUBPIXEL_POSITIONING_ONE_QUARTER)
	var crisp_font: Font = PixelUITheme.get_crisp_ui_font()
	assert_true(crisp_font is FontVariation, "paket3_crisp_font_is_variation")
	if crisp_font is FontVariation:
		var fv: FontVariation = crisp_font as FontVariation
		assert_true(fv.spacing_space >= 1, "paket3_crisp_font_spacing_space_ge_1")
		var sp_sz: Vector2 = fv.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
		var fiz_sz: Vector2 = fv.get_string_size("Fizik", HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
		assert_true(sp_sz.x >= 2.0, "paket3_space_width_readable_at_5px")
		assert_true(fiz_sz.x >= 10.0, "paket3_fizik_no_dropped_glyph_at_5px")

	# 2.1 — InnerVoiceModal (Gece Aynasi) uzun baslik + 74 karakter secenekle 320x180 icinde tam ortali
	var iv_script: Script = load("res://scripts/ui/inner_voice_modal.gd") as Script
	assert_true(iv_script != null, "paket3_inner_voice_script_loads")
	if iv_script != null:
		var vp := SubViewport.new()
		vp.size = Vector2i(320, 180)
		vp.gui_embed_subwindows = true
		root.add_child(vp)
		var iv: Control = iv_script.new() as Control
		vp.add_child(iv)
		await process_frame
		await process_frame
		iv.call("open_reflection", {
			"id": "p3_iv_long",
			"title": "IKI BIN LIRALIK SESSIZLIK",
			"mood": "dusunuyor",
			"lines": ["Yenimahalle Spor kasabasinda herkes bir sey konusuyor."],
			"choices": [
				{ "label": "\"Haklisin... Kazanirken neyi kaybettigimi ilk kez bu kadar net goruyorum.\"", "reply": "Tamam." },
				{ "label": "\"Kimseye ihtiyacim yok. Kendi basima dustum, kendi basima kalkarim.\"", "reply": "Tamam." }
			]
		}, true)
		iv.call("_finish_typewriter")
		await process_frame
		await process_frame
		var iv_frame: Control = iv.get("_frame") as Control
		assert_true(iv_frame != null, "paket3_inner_voice_frame_exists")
		if iv_frame != null:
			var r_iv: Rect2 = iv_frame.get_global_rect()
			assert_true(r_iv.position.x >= 8.0 and r_iv.end.x <= 312.0, "paket3_inner_voice_horizontal_centered:%s" % str(r_iv))
			assert_true(r_iv.position.y >= 60.0 and r_iv.end.y <= 180.0, "paket3_inner_voice_vertical_onscreen:%s" % str(r_iv))
		iv.call("_close_modal")
		vp.free()
		await process_frame

	# 2.2 — TrainingDeckScene: gorsel sol kart cercevesinde, egim yalnizca sol kartta, metin/secenek paneli duz (rot=0)
	var td_scene: PackedScene = load("res://scenes/minigames/training_deck_scene.tscn") as PackedScene
	assert_true(td_scene != null, "paket3_training_deck_scene_loads")
	if td_scene != null:
		if gs != null:
			gs.set("training_deck_mode", &"shooting")
		var td_vp := SubViewport.new()
		td_vp.size = Vector2i(320, 180)
		root.add_child(td_vp)
		var td: Control = td_scene.instantiate() as Control
		td_vp.add_child(td)
		await process_frame
		await process_frame
		await process_frame
		var c_panel: Control = td.get("card_panel") as Control
		var c_visual: Control = td.get("deck_card_visual") as Control
		var c_art: Control = td.get("art_rect") as Control
		var c_desc: Control = td.get("desc_label") as Control
		var c_stamp: Control = td.get("_swipe_stamp_lbl") as Control
		assert_true(c_visual != null and c_art != null and c_art.get_parent() == c_visual, "paket3_training_art_inside_card_frame")
		td.call("_preview_choice_lean", 0)
		td.call("_process", 0.16)
		assert_true(c_panel != null and absf(c_panel.rotation) < 0.001, "paket3_training_text_panel_stays_unrotated")
		assert_true(c_visual != null and absf(c_visual.rotation) > 0.01, "paket3_training_only_card_visual_tilts")
		if c_desc != null and c_stamp != null and c_stamp.visible:
			assert_true(not c_desc.get_global_rect().intersects(c_stamp.get_global_rect()), "paket3_training_stamp_no_overlap_desc")
		td_vp.free()
		await process_frame

	# 2.3a — SettingsManager piksel slider tutamaclari ve Sarsinti buton hizasi
	if sm != null:
		sm.call("open_settings_only")
		await process_frame
		await process_frame
		var sl_map: Dictionary = sm.get("_slider_map") as Dictionary
		assert_true(sl_map.size() == 5, "paket3_settings_5_sliders")
		for k in sl_map.keys():
			var sl: HSlider = sl_map[k] as HSlider
			assert_true(sl != null and sl.get_theme_icon("grabber") is ImageTexture, "paket3_settings_pixel_slider_grabber:%s" % str(k))
		var b_disp: Button = sm.get("_display_btn") as Button
		var b_spd: Button = sm.get("_text_speed_btn") as Button
		var b_shk: Button = sm.get("_shake_btn") as Button
		if b_disp != null and b_spd != null and b_shk != null:
			var rd: Rect2 = b_disp.get_global_rect()
			var rs: Rect2 = b_shk.get_global_rect()
			assert_true(absf(rd.position.x - rs.position.x) <= 1.0 and absf(rd.size.x - rs.size.x) <= 1.0, "paket3_settings_sarsinti_aligned_with_top_buttons")
		sm.call("close_menu")

	# 2.3b — MainMenu karakter olusturma piksel LineEdit & -/+ buton kenarliklari
	var mm_scene: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	assert_true(mm_scene != null, "paket3_main_menu_loads")
	if mm_scene != null:
		var mm_vp := SubViewport.new()
		mm_vp.size = Vector2i(320, 180)
		root.add_child(mm_vp)
		var mm_ui: Control = mm_scene.instantiate() as Control
		mm_vp.add_child(mm_ui)
		await process_frame
		mm_ui.call("_on_open_creator")
		await process_frame
		await process_frame
		var ni: LineEdit = mm_ui.get("name_input") as LineEdit
		var ni_sb: StyleBox = ni.get_theme_stylebox("normal") if ni != null else null
		assert_true(ni_sb is StyleBoxFlat and (ni_sb as StyleBoxFlat).corner_radius_top_left == 0, "paket3_char_creator_pixel_line_edit")
		var sbox: VBoxContainer = mm_ui.get("stats_alloc_box") as VBoxContainer
		var stat_btns_pixel: bool = true
		var stat_btn_count: int = 0
		if sbox != null:
			for row in sbox.get_children():
				for ch in row.get_children():
					if ch is Button:
						stat_btn_count += 1
						var bsb: StyleBox = (ch as Button).get_theme_stylebox("normal")
						if not (bsb is StyleBoxFlat) or (bsb as StyleBoxFlat).corner_radius_top_left != 0:
							stat_btns_pixel = false
		assert_true(stat_btn_count == 12 and stat_btns_pixel, "paket3_char_creator_stat_buttons_pixel_border")
		mm_vp.free()
		await process_frame

	# 2.4b — StoryDialogueBox konu etiketi kesilmeden gorunmeli + QuestJournalModal font_size >= 5
	var dlg_scene: PackedScene = load("res://scenes/ui/story_dialogue_box.tscn") as PackedScene
	if dlg_scene != null:
		var d_vp := SubViewport.new()
		d_vp.size = Vector2i(320, 180)
		root.add_child(d_vp)
		var dbox: Control = dlg_scene.instantiate() as Control
		d_vp.add_child(dbox)
		await process_frame
		dbox.call("_update_title_pill", "YENI 1+0 DAIRE & KIRA SOZLESMESI")
		var t_lbl: Label = dbox.get("title_label") as Label
		assert_true(t_lbl != null and t_lbl.text == "YENI 1+0 DAIRE & KIRA SOZLESMESI", "paket3_dialogue_title_pill_not_truncated_kir")
		d_vp.free()
		await process_frame

	var qj_script: Script = load("res://scripts/ui/quest_journal_modal.gd") as Script
	if qj_script != null:
		var q_vp := SubViewport.new()
		q_vp.size = Vector2i(320, 180)
		root.add_child(q_vp)
		var qj: Control = qj_script.new() as Control
		q_vp.add_child(qj)
		await process_frame
		var f_lbl: Label = qj.get("_footer_lbl") as Label
		assert_true(f_lbl != null and f_lbl.get_theme_font_size("font_size") >= 5, "paket3_quest_journal_footer_min_5px")
		q_vp.free()
		await process_frame

	# 2.5 — StarterTown [YEDEK] sol kenar payi, [E] koyu bant ve InteractBubble kucuk olcek
	var st_scene: PackedScene = load("res://scenes/world/starter_town.tscn") as PackedScene
	var tg_scene: PackedScene = load("res://scenes/world/training_ground.tscn") as PackedScene
	if st_scene != null:
		if gs != null:
			gs.set("day_of_week", 3) # Carsamba (serbest gun -> [YEDEK] etiketi gorunur)
		var st_vp := SubViewport.new()
		st_vp.size = Vector2i(320, 180)
		root.add_child(st_vp)
		var st_node: Node2D = st_scene.instantiate() as Node2D
		st_vp.add_child(st_node)
		await process_frame
		await process_frame
		var q_hint: Label = st_node.get("hud_quest_hint") as Label
		var p_lbl: Label = st_node.get("prompt_label") as Label
		assert_true(q_hint != null and q_hint.clip_text, "paket3_town_quest_hint_clip_enabled")
		if q_hint != null:
			var qr: Rect2 = q_hint.get_global_rect()
			assert_true(qr.position.x >= 7.0 and qr.end.x <= 313.0, "paket3_town_yedek_label_padded:%s" % str(qr))
		var p_sb: StyleBox = p_lbl.get_theme_stylebox("normal") if p_lbl != null else null
		assert_true(p_sb is StyleBoxFlat and (p_sb as StyleBoxFlat).bg_color.a >= 0.65, "paket3_town_prompt_dark_band")
		st_vp.free()
		await process_frame

	if tg_scene != null:
		if gs != null:
			gs.set("last_quest_started_day", int(gs.get("total_days")))
		var tg_vp := SubViewport.new()
		tg_vp.size = Vector2i(320, 180)
		root.add_child(tg_vp)
		var tg_node: Node2D = tg_scene.instantiate() as Node2D
		tg_vp.add_child(tg_node)
		await process_frame
		var tp_lbl: Label = tg_node.get("prompt_label") as Label
		var tp_sb: StyleBox = tp_lbl.get_theme_stylebox("normal") if tp_lbl != null else null
		assert_true(tp_sb is StyleBoxFlat and (tp_sb as StyleBoxFlat).bg_color.a >= 0.65, "paket3_training_prompt_dark_band")
		tg_vp.free()
		await process_frame

	var ib_script: Script = load("res://scripts/ui/interact_bubble.gd") as Script
	if ib_script != null:
		var ib: Node2D = ib_script.new() as Node2D
		root.add_child(ib)
		await process_frame
		var kspr: Sprite2D = ib.get("_key_sprite") as Sprite2D
		var fbg: PanelContainer = ib.get("_bg") as PanelContainer
		assert_true(kspr != null and kspr.scale.x <= 0.65 and kspr.scale.y <= 0.65, "paket3_interact_bubble_sprite_scaled_down")
		assert_true(fbg != null and fbg.custom_minimum_size.x <= 12.0, "paket3_interact_bubble_fallback_compact")
		ib.queue_free()
		await process_frame

	if gs != null:
		gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 14. Hibrit Ic Mekan Pilotu (1+0 Studyo Ev + Kose Kahve .tscn & Geriye Uyumluluk)
# ---------------------------------------------------------------------------
func _collect_static_bodies_recursive(parent: Node, out: Array) -> void:
	for ch in parent.get_children():
		if ch is StaticBody2D:
			out.append(ch)
		if ch.get_child_count() > 0:
			_collect_static_bodies_recursive(ch, out)

func _station_action_set(bi: Node) -> Dictionary:
	var out: Dictionary = {}
	for st_v in (bi.get("_stations") as Array):
		if st_v is Dictionary:
			out[StringName(str((st_v as Dictionary).get("action", "")))] = str((st_v as Dictionary).get("prompt", ""))
	return out

func test_hybrid_interior_scenes_pilot() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "hybrid_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")
	gs.call("start_new_career", "PilotTest", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)

	# 14a. Iki pilot .tscn sahnesinin 4 ana dugum grubu ve prop/collider yapisi
	for scene_path in [
		"res://scenes/world/interiors/home_studio.tscn",
		"res://scenes/world/interiors/corner_cafe.tscn"
	]:
		var ps: PackedScene = load(scene_path) as PackedScene
		assert_true(ps != null, "hybrid_scene_loaded:%s" % scene_path.get_file())
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		assert_true(inst != null and inst.y_sort_enabled, "hybrid_root_ysort:%s" % scene_path.get_file())
		var g_vis: Node = inst.get_node_or_null("Visuals")
		var g_props: Node2D = inst.get_node_or_null("Props") as Node2D
		var g_markers: Node = inst.get_node_or_null("Markers")
		var g_inter: Node = inst.get_node_or_null("Interactables")
		assert_true(g_vis != null, "hybrid_has_Visuals:%s" % scene_path.get_file())
		assert_true(g_props != null and g_props.y_sort_enabled, "hybrid_has_Props_ysort:%s" % scene_path.get_file())
		assert_true(g_markers != null, "hybrid_has_Markers:%s" % scene_path.get_file())
		assert_true(g_inter != null, "hybrid_has_Interactables:%s" % scene_path.get_file())
		var bodies: Array = []
		_collect_static_bodies_recursive(g_props, bodies)
		assert_true(bodies.size() >= 10, "hybrid_props_have_static_bodies:%s:%d" % [scene_path.get_file(), bodies.size()])
		var all_have_col: bool = true
		var all_edit_grouped: bool = true
		for b_v in bodies:
			var b: StaticBody2D = b_v as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null:
				all_have_col = false
			if not bool(b.get_meta("_edit_group_", false)):
				all_edit_grouped = false
		assert_true(all_have_col, "hybrid_every_prop_body_owns_collider:%s" % scene_path.get_file())
		assert_true(all_edit_grouped, "hybrid_every_prop_body_editor_grouped:%s" % scene_path.get_file())
		var rbg: Node = inst.get_node_or_null("Visuals/RoomBackground")
		assert_true(rbg != null and bool(rbg.get_meta("_edit_lock_", false)), "hybrid_room_bg_editor_locked:%s" % scene_path.get_file())
		inst.free()

	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "hybrid_bi_scene_loaded")
	if bi_scene == null:
		gs.set("suppress_disk_save", false)
		return true

	# 14b. Home (1+0 Studyo Ev) — temel durum, markerlar, interactables, baked colliders, gece dokusu
	gs.set("current_interior_id", &"home")
	gs.set("current_country_code", "TR")
	var vp_h1 := SubViewport.new()
	vp_h1.size = Vector2i(320, 180)
	root.add_child(vp_h1)
	var bi_h1: Node2D = bi_scene.instantiate() as Node2D
	vp_h1.add_child(bi_h1)
	await process_frame
	var h1_room: Node2D = bi_h1.get("_active_room_scene") as Node2D
	assert_true(h1_room != null, "hybrid_home_loaded_as_scene")
	var h1_ctx: Dictionary = bi_h1.call("get_cutscene_context") as Dictionary
	var h1_anchors: Dictionary = h1_ctx.get("anchors", {}) as Dictionary
	for mk in ["door", "center", "pc_chair", "home_door_in", "home_baba", "home_player", "home_uk_player", "home_uk_eng1", "home_uk_eng2", "home_uk_door"]:
		assert_true(h1_anchors.has(mk), "hybrid_home_marker_present:%s" % mk)
	# Marker2D tasininca CutsceneDirector anchor'i canli guncellenmeli
	var m_baba: Marker2D = h1_room.get_node_or_null("Markers/home_baba") as Marker2D
	assert_true(m_baba != null, "hybrid_home_baba_marker_node_exists")
	if m_baba != null:
		m_baba.position = Vector2(-22.0, 40.0)
		var updated_ctx: Dictionary = bi_h1.call("get_cutscene_context") as Dictionary
		var updated_anchors: Dictionary = updated_ctx.get("anchors", {}) as Dictionary
		assert_eq(updated_anchors.get("home_baba", Vector2.ZERO), Vector2(-22.0, 40.0), "hybrid_home_marker_drag_updates_cutscene_anchor")
	var h1_acts: Dictionary = _station_action_set(bi_h1)
	for act_id in [&"home_bed", &"home_pc", &"watch_home_tv", &"cook_athlete_meal", &"home_shower", &"home_mirror"]:
		assert_true(h1_acts.has(act_id), "hybrid_home_station_present:%s" % String(act_id))
	assert_true(not h1_acts.has(&"play_console") and not h1_acts.has(&"home_workout") and not h1_acts.has(&"view_trophies"), "hybrid_home_upgrade_stations_gated")
	assert_true(h1_room.get_node_or_null("Props/HomeTV") != null and h1_room.get_node_or_null("Props/ArcadeTV") == null, "hybrid_home_default_tv_active")
	assert_eq(bi_h1.get("_exit_pos"), Vector2(0.0, 56.0), "hybrid_home_exit_pos_preserved")
	assert_eq(h1_room.get("room_size"), Vector2(208.0, 144.0), "hybrid_home_lshape_compact_208x144")
	var h1_walls: Node = bi_h1.get_node_or_null("Walls")
	assert_true(h1_walls != null and h1_walls.get_child_count() == 7, "hybrid_home_lshape_walls_count:%d" % (h1_walls.get_child_count() if h1_walls else -1))
	# Yarim boy banyo fizik testi: oyuncu alt kesik duvardan bosluga gecememeli ve kapidan salona donebilmeli
	var h1_pl: CharacterBody2D = bi_h1.get_node_or_null("TownPlayer") as CharacterBody2D
	if h1_pl != null:
		h1_pl.position = Vector2(97.0, -15.0)
		for _i in range(25):
			h1_pl.velocity = Vector2(0.0, 80.0)
			h1_pl.move_and_slide()
			await physics_frame
		assert_true(h1_pl.position.y <= 1.0, "hybrid_home_half_bath_bottom_wall_blocks_void:%s" % str(h1_pl.position))
		h1_pl.position = Vector2(97.0, -15.0)
		for _j in range(30):
			h1_pl.velocity = Vector2(-80.0, 0.0)
			h1_pl.move_and_slide()
			await physics_frame
		assert_true(h1_pl.position.x < 70.0, "hybrid_home_half_bath_doorway_passable:%s" % str(h1_pl.position))
	# linked_prop testi: Props/Bed hareket ettirilince HomeBed etkilesim konumu otomatik takip etmeli
	var bed_prop: Node2D = h1_room.get_node_or_null("Props/Bed") as Node2D
	var bed_inter: Node = h1_room.get_node_or_null("Interactables/HomeBed")
	assert_true(bed_prop != null and bed_inter != null, "hybrid_home_bed_and_interactable_exist")
	if bed_prop != null and bed_inter != null:
		bed_prop.position = Vector2(-30.0, -10.0)
		assert_eq(bed_inter.call("get_effective_position"), Vector2(-30.0, -10.0), "hybrid_interactable_follows_linked_prop")
	bi_h1.call("_load_interior_bg", &"home", true)
	var h1_bg: Sprite2D = h1_room.get_node_or_null("Visuals/RoomBackground") as Sprite2D
	assert_true(h1_bg != null and h1_bg.texture == h1_room.get("night_bg_texture"), "hybrid_home_night_bg_swaps")
	vp_h1.free()
	await process_frame

	# 14c. Home yukseltme esyalari aktifken ArcadeTV, HomeGym, TrophyShelf ve istasyonlari acilmali
	var owned: Array = gs.get("owned_items") as Array
	for item_id in [&"home_arcade_tv", &"home_gym_corner", &"home_trophy_shelf"]:
		if not (item_id in owned):
			owned.append(item_id)
	var vp_h2 := SubViewport.new()
	vp_h2.size = Vector2i(320, 180)
	root.add_child(vp_h2)
	var bi_h2: Node2D = bi_scene.instantiate() as Node2D
	vp_h2.add_child(bi_h2)
	await process_frame
	var h2_room: Node2D = bi_h2.get("_active_room_scene") as Node2D
	var h2_acts: Dictionary = _station_action_set(bi_h2)
	assert_true(h2_room != null and h2_room.get_node_or_null("Props/ArcadeTV") != null and h2_room.get_node_or_null("Props/HomeTV") == null, "hybrid_home_arcade_tv_swapped")
	assert_true(h2_room != null and h2_room.get_node_or_null("Props/HomeGym") != null and h2_room.get_node_or_null("Props/TrophyShelf") != null, "hybrid_home_upgrade_props_visible")
	assert_true(h2_acts.has(&"play_console") and h2_acts.has(&"home_workout") and h2_acts.has(&"view_trophies") and not h2_acts.has(&"watch_home_tv"), "hybrid_home_upgrade_stations_active")
	vp_h2.free()
	await process_frame

	# 14d. Corner Cafe (TR modu) — markerlar, interactables, TRProps, baked colliders
	gs.set("current_interior_id", &"corner_cafe")
	gs.set("current_country_code", "TR")
	var vp_c1 := SubViewport.new()
	vp_c1.size = Vector2i(320, 180)
	root.add_child(vp_c1)
	var bi_c1: Node2D = bi_scene.instantiate() as Node2D
	vp_c1.add_child(bi_c1)
	await process_frame
	var c1_room: Node2D = bi_c1.get("_active_room_scene") as Node2D
	assert_true(c1_room != null, "hybrid_corner_cafe_loaded_as_scene")
	assert_true(c1_room.get_node_or_null("Props/TRProps") != null and c1_room.get_node_or_null("Props/PubProps") == null, "hybrid_corner_cafe_tr_variant_active")
	var c1_ctx: Dictionary = bi_c1.call("get_cutscene_context") as Dictionary
	var c1_anchors: Dictionary = c1_ctx.get("anchors", {}) as Dictionary
	for cmk in ["door", "center", "kahve_baba", "kahve_player", "kahve_entry", "kahve_photo", "kahve_host_spot", "kahve_cam", "card_player", "card_uncle", "card_cam"]:
		assert_true(c1_anchors.has(cmk), "hybrid_corner_cafe_marker_present:%s" % cmk)
	var c1_acts: Dictionary = _station_action_set(bi_c1)
	for cact in [&"buy_tea", &"play_cards", &"side_job_cafe", &"watch_match_tv", &"inspect_vintage_photo", &"use_restroom"]:
		assert_true(c1_acts.has(cact), "hybrid_corner_cafe_station_present:%s" % String(cact))
	assert_true(str(c1_acts.get(&"buy_tea", "")).contains("Cay"), "hybrid_corner_cafe_tr_prompt")
	assert_eq(bi_c1.get("_exit_pos"), Vector2(0.0, 56.0), "hybrid_corner_cafe_exit_pos_preserved")
	var c1_walls: Node = bi_c1.get_node_or_null("Walls")
	assert_true(c1_walls != null and c1_walls.get_child_count() == 11, "hybrid_corner_cafe_walls_and_baked_colliders_count:%d" % (c1_walls.get_child_count() if c1_walls else -1))
	vp_c1.free()
	await process_frame

	# 14e. Corner Cafe (Pub modu — yurt disi)
	gs.set("current_country_code", "EN")
	var vp_c2 := SubViewport.new()
	vp_c2.size = Vector2i(320, 180)
	root.add_child(vp_c2)
	var bi_c2: Node2D = bi_scene.instantiate() as Node2D
	vp_c2.add_child(bi_c2)
	await process_frame
	var c2_room: Node2D = bi_c2.get("_active_room_scene") as Node2D
	assert_true(c2_room != null and c2_room.get_node_or_null("Props/PubProps") != null and c2_room.get_node_or_null("Props/TRProps") == null, "hybrid_corner_cafe_pub_variant_active")
	var c2_acts: Dictionary = _station_action_set(bi_c2)
	assert_true(str(c2_acts.get(&"buy_tea", "")).contains("Pub"), "hybrid_corner_cafe_pub_prompt")
	var c2_zones: Array = bi_c2.get("_room_zones") as Array
	assert_true(not c2_zones.is_empty() and str((c2_zones[0] as Dictionary).get("name", "")).contains("Pub"), "hybrid_corner_cafe_pub_zone_label")
	vp_c2.free()
	await process_frame

	# 14f. Tam kapsama + geriye uyumluluk: tum 18 ic mekan .tscn ile yuklenir; kayitsiz oda ID'si guvenle kod yoluna duser
	gs.set("current_country_code", "TR")
	var loader_script: Script = load("res://scripts/world/interior_scene_loader.gd") as Script
	assert_true(loader_script != null, "hybrid_loader_script_loaded")
	var all_converted_ids: Array[StringName] = [
		&"home", &"home_apt", &"home_garden", &"home_villa",
		&"corner_cafe", &"gol_cafe", &"bistro_cafe", &"nightclub", &"sport_shop",
		&"clubhouse", &"press_center", &"real_estate",
		&"friend_home_1", &"friend_home_2", &"friend_home_3", &"friend_home_4",
		&"hospital", &"halisaha_arena"
	]
	if loader_script != null:
		for conv_id in all_converted_ids:
			assert_true(bool(loader_script.call("has_room_scene", conv_id)), "hybrid_all_18_rooms_registered:%s" % String(conv_id))
		assert_true(not bool(loader_script.call("has_room_scene", &"__unregistered_legacy_room__")), "hybrid_unregistered_room_returns_false")
	gs.set("current_interior_id", &"__unregistered_legacy_room__")
	var vp_leg := SubViewport.new()
	vp_leg.size = Vector2i(320, 180)
	root.add_child(vp_leg)
	var bi_leg: Node2D = bi_scene.instantiate() as Node2D
	vp_leg.add_child(bi_leg)
	await process_frame
	assert_true(bi_leg.get("_active_room_scene") == null, "hybrid_legacy_fallback_leaves_active_scene_null")
	vp_leg.free()
	await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true


# ---------------------------------------------------------------------------
# 15. Hibrit Ic Mekan Paket H1 (Oyuncu Evleri: home_apt, home_garden, home_villa)
# ---------------------------------------------------------------------------
func test_hybrid_interior_paket_h1_player_homes() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "h1_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")

	var home_specs: Array[Dictionary] = [
		{
			"id": &"home_apt",
			"path": "res://scenes/world/interiors/home_apt.tscn",
			"size": Vector2(448.0, 160.0),
			"exit_pos": Vector2(0.0, 72.0),
			"spawn_pos": Vector2(0.0, 54.0),
			"min_props": 13,
			"walls_count": 23,
			"zones": ["Yatak & PC Odasi", "Salon & Mutfak", "Modern Banyo"],
			"upgrade_item": &"home_upgrade_1",
			"partner_pos": Vector2(12.0, 32.0),
			"has_fireplace": false,
			"door_left_start": Vector2(-76.0, 28.0),
			"door_left_expect_lt": -110.0,
			"door_right_start": Vector2(76.0, 14.0),
			"door_right_expect_gt": 110.0,
		},
		{
			"id": &"home_garden",
			"path": "res://scenes/world/interiors/home_garden.tscn",
			"size": Vector2(464.0, 160.0),
			"exit_pos": Vector2(0.0, 72.0),
			"spawn_pos": Vector2(0.0, 54.0),
			"min_props": 14,
			"walls_count": 23,
			"zones": ["Yatak & PC Odasi", "Ahsap Salon & Mutfak", "Bahceli Ev Banyosu"],
			"upgrade_item": &"home_upgrade_garden",
			"partner_pos": Vector2(18.0, 32.0),
			"has_fireplace": false,
			"door_left_start": Vector2(-60.0, 26.0),
			"door_left_expect_lt": -95.0,
			"door_right_start": Vector2(100.0, 24.0),
			"door_right_expect_gt": 135.0,
		},
		{
			"id": &"home_villa",
			"path": "res://scenes/world/interiors/home_villa.tscn",
			"size": Vector2(528.0, 176.0),
			"exit_pos": Vector2(0.0, 80.0),
			"spawn_pos": Vector2(0.0, 62.0),
			"min_props": 14,
			"walls_count": 26,
			"zones": ["Master Suit", "Somineli Salon", "Spa Banyo"],
			"upgrade_item": &"home_upgrade_2",
			"partner_pos": Vector2(-10.0, 34.0),
			"has_fireplace": true,
			"door_left_start": Vector2(-76.0, 28.0),
			"door_left_expect_lt": -110.0,
			"door_right_start": Vector2(92.0, 32.0),
			"door_right_expect_gt": 126.0,
		},
	]

	var required_markers: Array[String] = [
		"door", "center", "pc_chair", "home_door_in", "home_baba", "home_player",
		"home_uk_player", "home_uk_eng1", "home_uk_eng2", "home_uk_door",
		"player_spawn", "home_mirror_stand", "home_cook_pos", "home_eat_pos", "home_tv_pos",
		"npc_partner_spawn", "story_pc_anchor", "story_bed_anchor", "story_sink_ledge", "story_trophy_shelf"
	]

	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "h1_bi_scene_loaded")
	if bi_scene == null:
		gs.set("suppress_disk_save", false)
		return true

	for spec in home_specs:
		var bid: StringName = spec["id"] as StringName
		var tag: String = String(bid)
		var scene_path: String = str(spec["path"])

		# 15a. Sahne yapisal standardi (4 grup, y_sort, CollisionShape2D, _edit_group_, _edit_lock_, 20 marker)
		var ps: PackedScene = load(scene_path) as PackedScene
		assert_true(ps != null, "h1_scene_loaded:%s" % tag)
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		assert_true(inst != null and inst.y_sort_enabled, "h1_root_ysort:%s" % tag)
		var g_vis: Node = inst.get_node_or_null("Visuals")
		var g_props: Node2D = inst.get_node_or_null("Props") as Node2D
		var g_markers: Node = inst.get_node_or_null("Markers")
		var g_inter: CanvasItem = inst.get_node_or_null("Interactables") as CanvasItem
		assert_true(g_vis != null, "h1_has_Visuals:%s" % tag)
		assert_true(g_props != null and g_props.y_sort_enabled, "h1_has_Props_ysort:%s" % tag)
		assert_true(g_markers != null, "h1_has_Markers:%s" % tag)
		assert_true(g_inter != null and not g_inter.visible, "h1_has_Interactables_hidden:%s" % tag)
		var rbg: Node = inst.get_node_or_null("Visuals/RoomBackground")
		assert_true(rbg != null and bool(rbg.get_meta("_edit_lock_", false)), "h1_room_bg_locked:%s" % tag)

		var bodies: Array = []
		_collect_static_bodies_recursive(g_props, bodies)
		assert_true(bodies.size() >= int(spec["min_props"]), "h1_props_count:%s:%d" % [tag, bodies.size()])
		var all_col: bool = true
		var all_grp: bool = true
		for b_v in bodies:
			var b: StaticBody2D = b_v as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null:
				all_col = false
			if not bool(b.get_meta("_edit_group_", false)):
				all_grp = false
		assert_true(all_col, "h1_every_prop_has_collider:%s" % tag)
		assert_true(all_grp, "h1_every_prop_edit_grouped:%s" % tag)
		for mk_name in required_markers:
			var mk_node: Marker2D = g_markers.get_node_or_null(mk_name) as Marker2D
			assert_true(mk_node != null, "h1_marker_node:%s:%s" % [tag, mk_name])
		inst.free()

		# 15b. Temel calisma zamani (yukseltmesiz): markerlar, istasyonlar, baked colliders, kapi fizigi, gece dokusu
		gs.call("start_new_career", "H1Base_%s" % tag, FootballerStats.Position.CAM)
		gs.call("add_flag", "father_lease_intro_done")
		gs.set("landlord_knocked_today", true)
		gs.set("current_time_minutes", 13 * 60)
		gs.set("current_country_code", "TR")
		gs.set("current_interior_id", bid)

		var vp1 := SubViewport.new()
		vp1.size = Vector2i(320, 180)
		root.add_child(vp1)
		var bi1: Node2D = bi_scene.instantiate() as Node2D
		vp1.add_child(bi1)
		await process_frame

		var room1: Node2D = bi1.get("_active_room_scene") as Node2D
		assert_true(room1 != null, "h1_loaded_as_scene:%s" % tag)
		assert_eq(room1.get("room_size"), spec["size"], "h1_room_size:%s" % tag)
		assert_eq(bi1.get("_exit_pos"), spec["exit_pos"], "h1_exit_pos:%s" % tag)
		var pl1: CharacterBody2D = bi1.get_node_or_null("TownPlayer") as CharacterBody2D
		assert_true(pl1 != null and pl1.position == (spec["spawn_pos"] as Vector2), "h1_player_spawn:%s" % tag)

		var zones1: Array = bi1.get("_room_zones") as Array
		var exp_zones: Array = spec["zones"] as Array
		assert_eq(zones1.size(), exp_zones.size(), "h1_zones_count:%s" % tag)
		for zi in range(mini(zones1.size(), exp_zones.size())):
			assert_eq(str((zones1[zi] as Dictionary).get("name", "")), str(exp_zones[zi]), "h1_zone_name:%s:%d" % [tag, zi])

		var walls1: Node = bi1.get_node_or_null("Walls")
		assert_eq(walls1.get_child_count() if walls1 != null else -1, int(spec["walls_count"]), "h1_walls_and_baked_colliders:%s" % tag)

		var ctx1: Dictionary = bi1.call("get_cutscene_context") as Dictionary
		var anchors1: Dictionary = ctx1.get("anchors", {}) as Dictionary
		for cmk in ["door", "center", "pc_chair", "home_door_in", "home_baba", "home_player", "home_uk_player", "home_uk_eng1", "home_uk_eng2", "home_uk_door"]:
			assert_true(anchors1.has(cmk), "h1_cutscene_anchor:%s:%s" % [tag, cmk])
		var m_baba1: Marker2D = room1.get_node_or_null("Markers/home_baba") as Marker2D
		if m_baba1 != null:
			m_baba1.position = Vector2(-24.0, 36.0)
			var upd_anchors: Dictionary = (bi1.call("get_cutscene_context") as Dictionary).get("anchors", {}) as Dictionary
			assert_eq(upd_anchors.get("home_baba", Vector2.ZERO), Vector2(-24.0, 36.0), "h1_marker_drag_updates_anchor:%s" % tag)

		var acts1: Dictionary = _station_action_set(bi1)
		for act_id in [&"home_bed", &"home_pc", &"watch_home_tv", &"cook_athlete_meal", &"home_shower", &"home_mirror"]:
			assert_true(acts1.has(act_id), "h1_base_station:%s:%s" % [tag, String(act_id)])
		assert_true(not acts1.has(&"play_console") and not acts1.has(&"home_workout") and not acts1.has(&"view_trophies"), "h1_upgrade_stations_gated:%s" % tag)
		assert_true(room1.get_node_or_null("Props/HomeTV") != null and room1.get_node_or_null("Props/ArcadeTV") == null, "h1_default_tv_active:%s" % tag)

		# Animasyonlu fixture kaydi (duvar saati, monitor, TV, dus, camasir makinesi + villa sominesi)
		var anim_tags: Dictionary = {}
		for fx_v in (bi1.get("_anim_fixtures") as Array):
			if fx_v is Dictionary:
				anim_tags[str((fx_v as Dictionary).get("prefix", ""))] = true
		for exp_fx in ["wall_clock", "desk_monitor", "home_tv", "shower", "washer"]:
			assert_true(anim_tags.has(exp_fx), "h1_anim_fixture:%s:%s" % [tag, exp_fx])
		if bool(spec["has_fireplace"]):
			assert_true(anim_tags.has("fireplace"), "h1_villa_fireplace_anim_registered")

		# linked_prop takibi: Props/Bed tasininca HomeBed konumu guncellenmeli
		var bed_p: Node2D = room1.get_node_or_null("Props/Bed") as Node2D
		var bed_i: Node = room1.get_node_or_null("Interactables/HomeBed")
		if bed_p != null and bed_i != null:
			bed_p.position = Vector2(-150.0, -10.0)
			assert_eq(bed_i.call("get_effective_position"), Vector2(-150.0, -10.0), "h1_linked_prop_follows:%s" % tag)

		# Gece arka plani gecisi
		bi1.call("_load_interior_bg", bid, true)
		var bg1: Sprite2D = room1.get_node_or_null("Visuals/RoomBackground") as Sprite2D
		assert_true(bg1 != null and bg1.texture == room1.get("night_bg_texture"), "h1_night_bg_swaps:%s" % tag)

		# Bolme duvari kapilarindan gecis fizigi (yatak odasi <-> salon <-> banyo)
		if pl1 != null:
			pl1.position = spec["door_left_start"] as Vector2
			for _i in range(36):
				pl1.velocity = Vector2(-80.0, 0.0)
				pl1.move_and_slide()
				await physics_frame
			assert_true(pl1.position.x < float(spec["door_left_expect_lt"]), "h1_left_doorway_passable:%s:%s" % [tag, str(pl1.position)])
			pl1.position = spec["door_right_start"] as Vector2
			for _j in range(36):
				pl1.velocity = Vector2(80.0, 0.0)
				pl1.move_and_slide()
				await physics_frame
			assert_true(pl1.position.x > float(spec["door_right_expect_gt"]), "h1_right_doorway_passable:%s:%s" % [tag, str(pl1.position)])

		vp1.free()
		await process_frame

		# 15c. Yukseltmeli + partnerli + kupali durum (ArcadeTV, HomeGym, TrophyShelf, barista_main)
		var owned_items: Array = gs.get("owned_items") as Array
		for itm in [spec["upgrade_item"] as StringName, &"home_arcade_tv", &"home_gym_corner", &"home_trophy_shelf"]:
			if not (itm in owned_items):
				owned_items.append(itm)
		gs.set("romance_status", &"moved_together")
		var trophies: Array = gs.get("earned_trophies") as Array
		trophies.append({ "id": "trophy_gold", "season": 1, "title": "Sampiyonluk Kupasi" })

		var vp2 := SubViewport.new()
		vp2.size = Vector2i(320, 180)
		root.add_child(vp2)
		var bi2: Node2D = bi_scene.instantiate() as Node2D
		vp2.add_child(bi2)
		await process_frame

		var room2: Node2D = bi2.get("_active_room_scene") as Node2D
		var acts2: Dictionary = _station_action_set(bi2)
		assert_true(room2 != null and room2.get_node_or_null("Props/ArcadeTV") != null and room2.get_node_or_null("Props/HomeTV") == null, "h1_arcade_tv_swapped:%s" % tag)
		assert_true(room2 != null and room2.get_node_or_null("Props/HomeGym") != null and room2.get_node_or_null("Props/TrophyShelf") != null, "h1_upgrade_props_visible:%s" % tag)
		assert_true(acts2.has(&"play_console") and acts2.has(&"home_workout") and acts2.has(&"view_trophies") and not acts2.has(&"watch_home_tv"), "h1_upgrade_stations_active:%s" % tag)
		var spawned_npcs: Array = bi2.get("_spawned_npcs") as Array
		var has_partner: bool = false
		for n_v in spawned_npcs:
			var npc_node: Node2D = n_v as Node2D
			if npc_node != null and npc_node.position == (spec["partner_pos"] as Vector2):
				has_partner = true
		assert_true(has_partner, "h1_partner_spawned_at_marker:%s" % tag)

		vp2.free()
		await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true


# ---------------------------------------------------------------------------
# 16. Hibrit Ic Mekan Paket H2 (Sosyal & Magaza: gol_cafe, bistro_cafe, nightclub, sport_shop)
# ---------------------------------------------------------------------------
func test_hybrid_interior_paket_h2_social_and_shop() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "h2_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")

	var room_specs: Array[Dictionary] = [
		{
			"id": &"gol_cafe",
			"path": "res://scenes/world/interiors/gol_cafe.tscn",
			"size": Vector2(384.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"min_props": 24,
			"walls_count": 15,
			"zones": ["Ana Kafe Salonu", "Kis Bahcesi", "WC & Lavabo"],
			"required_markers": [
				"door", "center", "player_spawn",
				"table_left", "table_right", "table_lover", "side_table", "side_walk",
				"back_corridor", "back_corridor_player",
				"cafe_counter_barista", "cafe_quiet_barista", "cafe_quiet_player",
				"cafe_snapper", "cafe_quiet_cam",
				"npc_barista_main", "npc_regular_1", "npc_regular_2", "npc_regular_3", "npc_regular_4",
				"training_clash_spot"
			],
			"base_stations": [&"buy_coffee", &"cafe_magazine", &"side_job_cafe", &"use_restroom"],
			"anim_tags": [],
			"linked_prop_path": "Props/CafeCounter",
			"linked_inter_path": "Interactables/BuyCoffee",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "cafe_quiet_barista",
			"door_start": Vector2(92.0, 16.0),
			"door_expect_gt": 130.0,
			"has_knock_door": false,
		},
		{
			"id": &"bistro_cafe",
			"path": "res://scenes/world/interiors/bistro_cafe.tscn",
			"size": Vector2(384.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"min_props": 4,
			"walls_count": 13,
			"zones": ["Espresso & Pastane Bari", "Sakin Bistro Salonu"],
			"required_markers": [
				"door", "center", "player_spawn",
				"bistro_door", "bistro_player", "bistro_nephew", "bistro_host", "bistro_cam",
				"npc_bistro_host", "npc_nephew_baker", "npc_romance_reporter",
				"npc_regular_1", "npc_regular_2", "training_clash_spot"
			],
			"base_stations": [&"buy_pastry", &"cafe_magazine"],
			"anim_tags": ["wall_clock"],
			"linked_prop_path": "Props/CafeCounter",
			"linked_inter_path": "Interactables/BuyPastry",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "bistro_nephew",
			"door_start": Vector2(92.0, 14.0),
			"door_expect_gt": 130.0,
			"has_knock_door": false,
		},
		{
			"id": &"nightclub",
			"path": "res://scenes/world/interiors/nightclub.tscn",
			"size": Vector2(432.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"min_props": 14,
			"walls_count": 10,
			"zones": ["DJ, Bar & Dans Pisti", "Kulup WC", "VIP Lounge"],
			"required_markers": [
				"door", "center", "player_spawn",
				"club_corner", "club_girls", "club_player_girls", "club_player_watch",
				"club_restroom", "club_bar", "club_ex_spawn", "club_ex_wait", "club_center",
				"club_uk_door", "club_uk_pal", "club_uk_player",
				"club_uk_eng1", "club_uk_eng2", "club_uk_eng3", "club_uk_eng4",
				"club_uk_aunty1", "club_uk_aunty2", "club_uk_shaman",
				"club_uk_toilet_p", "club_uk_toilet_s", "club_uk_corner_eng2", "club_uk_corner_p", "club_uk_cam",
				"npc_mate_nightlife", "npc_romance_musician",
				"npc_regular_1", "npc_regular_2", "npc_regular_3", "npc_regular_4",
				"npc_regular_5", "npc_regular_6", "npc_regular_7", "npc_regular_8"
			],
			"base_stations": [&"open_club_bar", &"club_dance", &"use_restroom", &"vip_champagne", &"knock_door_0"],
			"anim_tags": ["dj_booth", "candle_stand"],
			"linked_prop_path": "Props/BarCounter",
			"linked_inter_path": "Interactables/OpenClubBar",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "club_corner",
			"door_start": Vector2(96.0, 8.0),
			"door_expect_gt": 130.0,
			"has_knock_door": true,
		},
		{
			"id": &"sport_shop",
			"path": "res://scenes/world/interiors/sport_shop.tscn",
			"size": Vector2(384.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"min_props": 2,
			"walls_count": 16,
			"zones": ["On Vitrin & Kasa", "Krampon Deneme Alani"],
			"required_markers": [
				"door", "center", "player_spawn", "npc_shop_owner", "npc_regular_1"
			],
			"base_stations": [&"open_shop", &"side_job_shop", &"energy_drink"],
			"anim_tags": ["vending_machine"],
			"linked_prop_path": "Props/VendingMachine",
			"linked_inter_path": "Interactables/EnergyDrink",
			"linked_offset": Vector2(-8.0, 4.0),
			"drag_marker": "npc_shop_owner",
			"door_start": Vector2(92.0, 14.0),
			"door_expect_gt": 130.0,
			"has_knock_door": false,
		},
	]

	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "h2_bi_scene_loaded")
	if bi_scene == null:
		gs.set("suppress_disk_save", false)
		return true

	for spec in room_specs:
		var bid: StringName = spec["id"] as StringName
		var tag: String = String(bid)
		var scene_path: String = str(spec["path"])

		# 16a. Sahne yapisal standardi (4 grup, y_sort, CollisionShape2D, _edit_group_, _edit_lock_, tum markerlar)
		var ps: PackedScene = load(scene_path) as PackedScene
		assert_true(ps != null, "h2_scene_loaded:%s" % tag)
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		assert_true(inst != null and inst.y_sort_enabled, "h2_root_ysort:%s" % tag)
		var g_vis: Node = inst.get_node_or_null("Visuals")
		var g_props: Node2D = inst.get_node_or_null("Props") as Node2D
		var g_markers: Node = inst.get_node_or_null("Markers")
		var g_inter: CanvasItem = inst.get_node_or_null("Interactables") as CanvasItem
		assert_true(g_vis != null, "h2_has_Visuals:%s" % tag)
		assert_true(g_props != null and g_props.y_sort_enabled, "h2_has_Props_ysort:%s" % tag)
		assert_true(g_markers != null, "h2_has_Markers:%s" % tag)
		assert_true(g_inter != null and not g_inter.visible, "h2_has_Interactables_hidden:%s" % tag)
		var rbg: Node = inst.get_node_or_null("Visuals/RoomBackground")
		assert_true(rbg != null and bool(rbg.get_meta("_edit_lock_", false)), "h2_room_bg_locked:%s" % tag)

		var bodies: Array = []
		_collect_static_bodies_recursive(g_props, bodies)
		assert_true(bodies.size() >= int(spec["min_props"]), "h2_props_count:%s:%d" % [tag, bodies.size()])
		var all_col: bool = true
		var all_grp: bool = true
		for b_v in bodies:
			var b: StaticBody2D = b_v as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null:
				all_col = false
			if not bool(b.get_meta("_edit_group_", false)):
				all_grp = false
		assert_true(all_col, "h2_every_prop_has_collider:%s" % tag)
		assert_true(all_grp, "h2_every_prop_edit_grouped:%s" % tag)
		for mk_name_v in (spec["required_markers"] as Array):
			var mk_name: String = str(mk_name_v)
			var mk_node: Marker2D = g_markers.get_node_or_null(mk_name) as Marker2D
			assert_true(mk_node != null, "h2_marker_node:%s:%s" % [tag, mk_name])
		inst.free()

		# 16b. Temel calisma zamani: bolgeler, duvar+baked colliders, istasyonlar, animasyonlar, linked_prop, canli marker, gece BG, kapi fizigi
		gs.call("start_new_career", "H2Base_%s" % tag, FootballerStats.Position.CAM)
		gs.call("add_flag", "father_lease_intro_done")
		gs.set("landlord_knocked_today", true)
		gs.set("current_time_minutes", 13 * 60)
		gs.set("current_country_code", "TR")
		gs.set("current_interior_id", bid)

		var vp1 := SubViewport.new()
		vp1.size = Vector2i(320, 180)
		root.add_child(vp1)
		var bi1: Node2D = bi_scene.instantiate() as Node2D
		vp1.add_child(bi1)
		await process_frame

		var room1: Node2D = bi1.get("_active_room_scene") as Node2D
		assert_true(room1 != null, "h2_loaded_as_scene:%s" % tag)
		assert_eq(room1.get("room_size"), spec["size"], "h2_room_size:%s" % tag)
		assert_eq(bi1.get("_exit_pos"), spec["exit_pos"], "h2_exit_pos:%s" % tag)
		var pl1: CharacterBody2D = bi1.get_node_or_null("TownPlayer") as CharacterBody2D
		assert_true(pl1 != null and pl1.position == (spec["spawn_pos"] as Vector2), "h2_player_spawn:%s" % tag)

		var zones1: Array = bi1.get("_room_zones") as Array
		var exp_zones: Array = spec["zones"] as Array
		assert_eq(zones1.size(), exp_zones.size(), "h2_zones_count:%s" % tag)
		for zi in range(mini(zones1.size(), exp_zones.size())):
			assert_eq(str((zones1[zi] as Dictionary).get("name", "")), str(exp_zones[zi]), "h2_zone_name:%s:%d" % [tag, zi])

		var walls1: Node = bi1.get_node_or_null("Walls")
		assert_eq(walls1.get_child_count() if walls1 != null else -1, int(spec["walls_count"]), "h2_walls_and_baked_colliders:%s" % tag)

		var ctx1: Dictionary = bi1.call("get_cutscene_context") as Dictionary
		var anchors1: Dictionary = ctx1.get("anchors", {}) as Dictionary
		for cmk_v in (spec["required_markers"] as Array):
			var cmk: String = str(cmk_v)
			assert_true(anchors1.has(cmk), "h2_cutscene_anchor:%s:%s" % [tag, cmk])
		var drag_mk_name: String = str(spec["drag_marker"])
		var drag_mk: Marker2D = room1.get_node_or_null("Markers/%s" % drag_mk_name) as Marker2D
		if drag_mk != null:
			drag_mk.position = Vector2(33.0, -17.0)
			var upd_anchors: Dictionary = (bi1.call("get_cutscene_context") as Dictionary).get("anchors", {}) as Dictionary
			assert_eq(upd_anchors.get(drag_mk_name, Vector2.ZERO), Vector2(33.0, -17.0), "h2_marker_drag_updates_anchor:%s" % tag)

		var acts1: Dictionary = _station_action_set(bi1)
		for act_v in (spec["base_stations"] as Array):
			var act_id: StringName = act_v as StringName
			assert_true(acts1.has(act_id), "h2_base_station:%s:%s" % [tag, String(act_id)])

		var anim_tags: Dictionary = {}
		for fx_v in (bi1.get("_anim_fixtures") as Array):
			if fx_v is Dictionary:
				anim_tags[str((fx_v as Dictionary).get("prefix", ""))] = true
		for exp_fx_v in (spec["anim_tags"] as Array):
			var exp_fx: String = str(exp_fx_v)
			assert_true(anim_tags.has(exp_fx), "h2_anim_fixture:%s:%s" % [tag, exp_fx])

		var l_prop: Node2D = room1.get_node_or_null(str(spec["linked_prop_path"])) as Node2D
		var l_inter: Node = room1.get_node_or_null(str(spec["linked_inter_path"]))
		var l_off: Vector2 = spec["linked_offset"] as Vector2
		if l_prop != null and l_inter != null:
			l_prop.position = Vector2(-12.0, -20.0)
			assert_eq(l_inter.call("get_effective_position"), Vector2(-12.0, -20.0) + l_off, "h2_linked_prop_follows:%s" % tag)

		bi1.call("_load_interior_bg", bid, true)
		var bg1: Sprite2D = room1.get_node_or_null("Visuals/RoomBackground") as Sprite2D
		assert_true(bg1 != null and bg1.texture == room1.get("night_bg_texture"), "h2_night_bg_swaps:%s" % tag)

		# Bolme duvari kapisi + nightclub VIP knock_door fizik testi
		if pl1 != null:
			if bool(spec["has_knock_door"]):
				pl1.position = spec["door_start"] as Vector2
				for _k in range(28):
					pl1.velocity = Vector2(80.0, 0.0)
					pl1.move_and_slide()
					await physics_frame
				assert_true(pl1.position.x < 112.0, "h2_nightclub_vip_door_blocks_before_knock:%s" % str(pl1.position))
				bi1.call("_trigger_knock_door", &"knock_door_0")
				await create_timer(0.95).timeout
				var post_acts: Dictionary = _station_action_set(bi1)
				assert_true(not post_acts.has(&"knock_door_0"), "h2_nightclub_vip_door_station_removed_after_open")
			pl1.position = spec["door_start"] as Vector2
			for _j in range(36):
				pl1.velocity = Vector2(80.0, 0.0)
				pl1.move_and_slide()
				await physics_frame
			assert_true(pl1.position.x > float(spec["door_expect_gt"]), "h2_doorway_passable:%s:%s" % [tag, str(pl1.position)])

		vp1.free()
		await process_frame

	# 16c. Gol Kafe kosullu dallari: varsayilan vs romantizm varyanti + training_clash + echo ikrami
	gs.call("start_new_career", "H2GolCond", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)
	gs.set("current_interior_id", &"gol_cafe")
	gs.set("romance_status", &"none")
	var vp_g0 := SubViewport.new()
	vp_g0.size = Vector2i(320, 180)
	root.add_child(vp_g0)
	var bi_g0: Node2D = bi_scene.instantiate() as Node2D
	vp_g0.add_child(bi_g0)
	await process_frame
	var g0_room: Node2D = bi_g0.get("_active_room_scene") as Node2D
	var g0_acts: Dictionary = _station_action_set(bi_g0)
	assert_true(g0_room.get_node_or_null("Props/DefaultTableGroup") != null and g0_room.get_node_or_null("Props/RomanceTableGroup") == null, "h2_gol_cafe_default_table_active")
	assert_true(not g0_acts.has(&"cozy_barista_coffee") and not g0_acts.has(&"training_clash"), "h2_gol_cafe_conditional_stations_gated")
	assert_true(str(g0_acts.get(&"buy_coffee", "")).contains("50 TL"), "h2_gol_cafe_default_coffee_price")
	assert_eq((bi_g0.get("_spawned_npcs") as Array).size(), 5, "h2_gol_cafe_npc_count_5")
	vp_g0.free()
	await process_frame

	gs.set("romance_status", &"dating")
	gs.set("day_of_week", 1)
	gs.set("last_match_echo", &"mvp_hero")
	gs.set("echo_free_treat_used", false)
	gs.set("trained_today", false)
	gs.set("active_training_clash", { "id": "test_gol", "location": "gol_cafe", "short_title": "Altyapi Turnuvasi", "cash_reward": 180, "completed": false })
	var vp_g1 := SubViewport.new()
	vp_g1.size = Vector2i(320, 180)
	root.add_child(vp_g1)
	var bi_g1: Node2D = bi_scene.instantiate() as Node2D
	vp_g1.add_child(bi_g1)
	await process_frame
	var g1_room: Node2D = bi_g1.get("_active_room_scene") as Node2D
	var g1_acts: Dictionary = _station_action_set(bi_g1)
	assert_true(g1_room.get_node_or_null("Props/RomanceTableGroup") != null and g1_room.get_node_or_null("Props/DefaultTableGroup") == null, "h2_gol_cafe_romance_table_swapped")
	assert_true(g1_acts.has(&"cozy_barista_coffee") and g1_acts.has(&"training_clash"), "h2_gol_cafe_romance_and_clash_active")
	assert_true(str(g1_acts.get(&"buy_coffee", "")).contains("MVP IKRAMI"), "h2_gol_cafe_echo_free_coffee_prompt")
	vp_g1.free()
	await process_frame

	# 16d. Bistro Kafe kosullu dallari: varsayilan (<15:00) vs yegen kruvasan + 16:00 reporter + training_clash
	gs.call("start_new_career", "H2BistroCond", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)
	gs.set("current_interior_id", &"bistro_cafe")
	var vp_b0 := SubViewport.new()
	vp_b0.size = Vector2i(320, 180)
	root.add_child(vp_b0)
	var bi_b0: Node2D = bi_scene.instantiate() as Node2D
	vp_b0.add_child(bi_b0)
	await process_frame
	var b0_room: Node2D = bi_b0.get("_active_room_scene") as Node2D
	var b0_acts: Dictionary = _station_action_set(bi_b0)
	assert_true(b0_room.get_node_or_null("Props/CafeCounter/NephewBakeryProps") == null, "h2_bistro_nephew_props_gated_by_default")
	assert_true(str(b0_acts.get(&"buy_pastry", "")).contains("65 TL"), "h2_bistro_default_pastry_price")
	assert_eq((bi_b0.get("_spawned_npcs") as Array).size(), 3, "h2_bistro_default_npc_count_3")
	vp_b0.free()
	await process_frame

	gs.call("add_flag", "nephew_free_croissant")
	gs.set("current_time_minutes", 16 * 60)
	gs.set("trained_today", false)
	gs.set("active_training_clash", { "id": "test_bistro", "location": "bistro_cafe", "short_title": "Scout Yemegi", "cash_reward": 0, "completed": false })
	var vp_b1 := SubViewport.new()
	vp_b1.size = Vector2i(320, 180)
	root.add_child(vp_b1)
	var bi_b1: Node2D = bi_scene.instantiate() as Node2D
	vp_b1.add_child(bi_b1)
	await process_frame
	var b1_room: Node2D = bi_b1.get("_active_room_scene") as Node2D
	var b1_acts: Dictionary = _station_action_set(bi_b1)
	var nep_props: CanvasItem = b1_room.get_node_or_null("Props/CafeCounter/NephewBakeryProps") as CanvasItem
	assert_true(nep_props != null and nep_props.visible, "h2_bistro_nephew_props_visible_when_flagged")
	assert_true(str(b1_acts.get(&"buy_pastry", "")).contains("Yegenin Ikrami"), "h2_bistro_nephew_free_pastry_prompt")
	assert_true(b1_acts.has(&"training_clash"), "h2_bistro_training_clash_station_active")
	assert_eq((bi_b1.get("_spawned_npcs") as Array).size(), 5, "h2_bistro_nephew_and_reporter_npc_count_5")
	vp_b1.free()
	await process_frame

	# 16e. Nightclub & Sport Shop NPC sayilari ve Sport Shop cift open_shop istasyonu
	gs.call("start_new_career", "H2ClubShop", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 21 * 60)
	gs.set("current_interior_id", &"nightclub")
	var vp_nc := SubViewport.new()
	vp_nc.size = Vector2i(320, 180)
	root.add_child(vp_nc)
	var bi_nc: Node2D = bi_scene.instantiate() as Node2D
	vp_nc.add_child(bi_nc)
	await process_frame
	assert_eq((bi_nc.get("_spawned_npcs") as Array).size(), 10, "h2_nightclub_npc_count_10")
	var nc_candles: int = 0
	for fx_v in (bi_nc.get("_anim_fixtures") as Array):
		if fx_v is Dictionary and str((fx_v as Dictionary).get("prefix", "")) == "candle_stand":
			nc_candles += 1
	assert_eq(nc_candles, 4, "h2_nightclub_4_animated_candle_stands")
	vp_nc.free()
	await process_frame

	gs.set("current_time_minutes", 13 * 60)
	gs.set("current_interior_id", &"sport_shop")
	var vp_ss := SubViewport.new()
	vp_ss.size = Vector2i(320, 180)
	root.add_child(vp_ss)
	var bi_ss: Node2D = bi_scene.instantiate() as Node2D
	vp_ss.add_child(bi_ss)
	await process_frame
	assert_eq((bi_ss.get("_spawned_npcs") as Array).size(), 2, "h2_sport_shop_npc_count_2")
	var open_shop_count: int = 0
	for st_v in (bi_ss.get("_stations") as Array):
		if st_v is Dictionary and StringName(str((st_v as Dictionary).get("action", ""))) == &"open_shop":
			open_shop_count += 1
	assert_eq(open_shop_count, 2, "h2_sport_shop_has_rack_and_turf_open_shop_stations")
	vp_ss.free()
	await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true


# ---------------------------------------------------------------------------
# 17. Hibrit Ic Mekan Paket H3 (Kulup & Ofis: clubhouse, press_center, real_estate)
# ---------------------------------------------------------------------------
func test_hybrid_interior_paket_h3_club_and_office() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "h3_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")

	var room_specs: Array[Dictionary] = [
		{
			"id": &"clubhouse",
			"path": "res://scenes/world/interiors/clubhouse.tscn",
			"size": Vector2(448.0, 160.0),
			"exit_pos": Vector2(0.0, 72.0),
			"spawn_pos": Vector2(0.0, 54.0),
			"min_props": 2,
			"walls_count": 19,
			"zones": ["Sekreterlik & Lobi", "Baskan & Sozlesme Ofisi"],
			"required_markers": [
				"door", "center", "player_spawn",
				"ofis_baskan", "ofis_agent", "ofis_player", "ofis_door", "ofis_cam",
				"lobi_player", "lobi_baba", "lobi_door", "lobi_cam",
				"npc_club_secretary", "npc_chairman_main", "npc_agent_main"
			],
			"base_stations": [&"club_notice", &"negotiation", &"knock_door_0"],
			"anim_tags": ["wall_clock", "water_cooler"],
			"linked_prop_path": "Props/NegotiationDesk",
			"linked_inter_path": "Interactables/NegotiationDesk",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "ofis_player",
			"door_start": Vector2(90.0, 19.0),
			"door_block_lt": 108.0,
			"door_expect_gt": 128.0,
		},
		{
			"id": &"press_center",
			"path": "res://scenes/world/interiors/press_center.tscn",
			"size": Vector2(448.0, 160.0),
			"exit_pos": Vector2(0.0, 72.0),
			"spawn_pos": Vector2(0.0, 54.0),
			"min_props": 3,
			"walls_count": 15,
			"zones": ["Fuaye & Haber Odasi", "Canli Yayin Studyosu"],
			"required_markers": [
				"door", "center", "player_spawn",
				"ofis_baskan", "ofis_agent", "ofis_player", "ofis_door", "ofis_cam",
				"npc_press_main", "npc_romance_reporter", "npc_regular_1", "training_clash_spot"
			],
			"base_stations": [&"press_headlines", &"interview", &"knock_door_0"],
			"anim_tags": ["wall_clock", "server_rack", "vending_machine"],
			"linked_prop_path": "Props/PressDesk",
			"linked_inter_path": "Interactables/InterviewDesk",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "ofis_cam",
			"door_start": Vector2(90.0, 32.0),
			"door_block_lt": 108.0,
			"door_expect_gt": 128.0,
		},
		{
			"id": &"real_estate",
			"path": "res://scenes/world/interiors/real_estate.tscn",
			"size": Vector2(384.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"min_props": 1,
			"walls_count": 20,
			"zones": ["Emlak Vitrin & Satis", "Tapu & Proje Odasi"],
			"required_markers": [
				"door", "center", "player_spawn", "npc_realtor_main"
			],
			"base_stations": [&"open_real_estate", &"knock_door_0"],
			"anim_tags": ["wall_clock", "water_cooler"],
			"linked_prop_path": "",
			"linked_inter_path": "",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "npc_realtor_main",
			"door_start": Vector2(94.0, 17.0),
			"door_block_lt": 112.0,
			"door_expect_gt": 132.0,
		},
	]

	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "h3_bi_scene_loaded")
	if bi_scene == null:
		gs.set("suppress_disk_save", false)
		return true

	for spec in room_specs:
		var bid: StringName = spec["id"] as StringName
		var tag: String = String(bid)
		var scene_path: String = str(spec["path"])

		# 17a. Sahne yapisal standardi (4 grup, y_sort, CollisionShape2D, _edit_group_, _edit_lock_, tum markerlar)
		var ps: PackedScene = load(scene_path) as PackedScene
		assert_true(ps != null, "h3_scene_loaded:%s" % tag)
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		assert_true(inst != null and inst.y_sort_enabled, "h3_root_ysort:%s" % tag)
		var g_vis: Node = inst.get_node_or_null("Visuals")
		var g_props: Node2D = inst.get_node_or_null("Props") as Node2D
		var g_markers: Node = inst.get_node_or_null("Markers")
		var g_inter: CanvasItem = inst.get_node_or_null("Interactables") as CanvasItem
		assert_true(g_vis != null, "h3_has_Visuals:%s" % tag)
		assert_true(g_props != null and g_props.y_sort_enabled, "h3_has_Props_ysort:%s" % tag)
		assert_true(g_markers != null, "h3_has_Markers:%s" % tag)
		assert_true(g_inter != null and not g_inter.visible, "h3_has_Interactables_hidden:%s" % tag)
		var rbg: Node = inst.get_node_or_null("Visuals/RoomBackground")
		assert_true(rbg != null and bool(rbg.get_meta("_edit_lock_", false)), "h3_room_bg_locked:%s" % tag)

		var bodies: Array = []
		_collect_static_bodies_recursive(g_props, bodies)
		assert_true(bodies.size() >= int(spec["min_props"]), "h3_props_count:%s:%d" % [tag, bodies.size()])
		var all_col: bool = true
		var all_grp: bool = true
		for b_v in bodies:
			var b: StaticBody2D = b_v as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null:
				all_col = false
			if not bool(b.get_meta("_edit_group_", false)):
				all_grp = false
		assert_true(all_col, "h3_every_prop_has_collider:%s" % tag)
		assert_true(all_grp, "h3_every_prop_edit_grouped:%s" % tag)
		for mk_name_v in (spec["required_markers"] as Array):
			var mk_name: String = str(mk_name_v)
			var mk_node: Marker2D = g_markers.get_node_or_null(mk_name) as Marker2D
			assert_true(mk_node != null, "h3_marker_node:%s:%s" % [tag, mk_name])
		inst.free()

		# 17b. Calisma zamani: bolgeler, duvar+baked colliders, istasyonlar, animasyonlar, linked_prop, canli marker, gece BG, knock_door fizigi
		gs.call("start_new_career", "H3Base_%s" % tag, FootballerStats.Position.CAM)
		gs.call("add_flag", "father_lease_intro_done")
		gs.set("landlord_knocked_today", true)
		gs.set("current_time_minutes", 13 * 60)
		gs.set("current_country_code", "TR")
		gs.set("current_interior_id", bid)

		var vp1 := SubViewport.new()
		vp1.size = Vector2i(320, 180)
		root.add_child(vp1)
		var bi1: Node2D = bi_scene.instantiate() as Node2D
		vp1.add_child(bi1)
		await process_frame

		var room1: Node2D = bi1.get("_active_room_scene") as Node2D
		assert_true(room1 != null, "h3_loaded_as_scene:%s" % tag)
		assert_eq(room1.get("room_size"), spec["size"], "h3_room_size:%s" % tag)
		assert_eq(bi1.get("_exit_pos"), spec["exit_pos"], "h3_exit_pos:%s" % tag)
		var pl1: CharacterBody2D = bi1.get_node_or_null("TownPlayer") as CharacterBody2D
		assert_true(pl1 != null and pl1.position == (spec["spawn_pos"] as Vector2), "h3_player_spawn:%s" % tag)

		var zones1: Array = bi1.get("_room_zones") as Array
		var exp_zones: Array = spec["zones"] as Array
		assert_eq(zones1.size(), exp_zones.size(), "h3_zones_count:%s" % tag)
		for zi in range(mini(zones1.size(), exp_zones.size())):
			assert_eq(str((zones1[zi] as Dictionary).get("name", "")), str(exp_zones[zi]), "h3_zone_name:%s:%d" % [tag, zi])

		var walls1: Node = bi1.get_node_or_null("Walls")
		assert_eq(walls1.get_child_count() if walls1 != null else -1, int(spec["walls_count"]), "h3_walls_and_baked_colliders:%s" % tag)

		var ctx1: Dictionary = bi1.call("get_cutscene_context") as Dictionary
		var anchors1: Dictionary = ctx1.get("anchors", {}) as Dictionary
		for cmk_v in (spec["required_markers"] as Array):
			var cmk: String = str(cmk_v)
			assert_true(anchors1.has(cmk), "h3_cutscene_anchor:%s:%s" % [tag, cmk])
		var drag_mk_name: String = str(spec["drag_marker"])
		var drag_mk: Marker2D = room1.get_node_or_null("Markers/%s" % drag_mk_name) as Marker2D
		if drag_mk != null:
			drag_mk.position = Vector2(33.0, -17.0)
			var upd_anchors: Dictionary = (bi1.call("get_cutscene_context") as Dictionary).get("anchors", {}) as Dictionary
			assert_eq(upd_anchors.get(drag_mk_name, Vector2.ZERO), Vector2(33.0, -17.0), "h3_marker_drag_updates_anchor:%s" % tag)

		var acts1: Dictionary = _station_action_set(bi1)
		for act_v in (spec["base_stations"] as Array):
			var act_id: StringName = act_v as StringName
			assert_true(acts1.has(act_id), "h3_base_station:%s:%s" % [tag, String(act_id)])

		var anim_tags: Dictionary = {}
		for fx_v in (bi1.get("_anim_fixtures") as Array):
			if fx_v is Dictionary:
				anim_tags[str((fx_v as Dictionary).get("prefix", ""))] = true
		for exp_fx_v in (spec["anim_tags"] as Array):
			var exp_fx: String = str(exp_fx_v)
			assert_true(anim_tags.has(exp_fx), "h3_anim_fixture:%s:%s" % [tag, exp_fx])

		var l_prop_path: String = str(spec["linked_prop_path"])
		if not l_prop_path.is_empty():
			var l_prop: Node2D = room1.get_node_or_null(l_prop_path) as Node2D
			var l_inter: Node = room1.get_node_or_null(str(spec["linked_inter_path"]))
			var l_off: Vector2 = spec["linked_offset"] as Vector2
			assert_true(l_prop != null and l_inter != null, "h3_linked_nodes_present:%s" % tag)
			if l_prop != null and l_inter != null:
				l_prop.position = Vector2(184.0, -18.0)
				assert_eq(l_inter.call("get_effective_position"), Vector2(184.0, -18.0) + l_off, "h3_linked_prop_follows:%s" % tag)

		bi1.call("_load_interior_bg", bid, true)
		var bg1: Sprite2D = room1.get_node_or_null("Visuals/RoomBackground") as Sprite2D
		assert_true(bg1 != null and bg1.texture == room1.get("night_bg_texture"), "h3_night_bg_swaps:%s" % tag)

		# Her 3 odada bolme duvari knock_door kilidi -> kapi calip acma -> gecis fizigi
		if pl1 != null:
			pl1.position = spec["door_start"] as Vector2
			for _k in range(28):
				pl1.velocity = Vector2(80.0, 0.0)
				pl1.move_and_slide()
				await physics_frame
			assert_true(pl1.position.x < float(spec["door_block_lt"]), "h3_knock_door_blocks_before_knock:%s:%s" % [tag, str(pl1.position)])
			bi1.call("_trigger_knock_door", &"knock_door_0")
			await create_timer(0.95).timeout
			var post_acts: Dictionary = _station_action_set(bi1)
			assert_true(not post_acts.has(&"knock_door_0"), "h3_knock_door_station_removed_after_open:%s" % tag)
			pl1.position = spec["door_start"] as Vector2
			for _j in range(36):
				pl1.velocity = Vector2(80.0, 0.0)
				pl1.move_and_slide()
				await physics_frame
			assert_true(pl1.position.x > float(spec["door_expect_gt"]), "h3_doorway_passable_after_knock:%s:%s" % [tag, str(pl1.position)])

		vp1.free()
		await process_frame

	# 17c. Clubhouse kosullu dallari: varsayilan vs nephew_chairman_favor zarfi + kazanilan kupalar + 2 saat + 3 NPC
	gs.call("start_new_career", "H3ClubCond", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)
	gs.set("current_interior_id", &"clubhouse")
	var vp_c0 := SubViewport.new()
	vp_c0.size = Vector2i(320, 180)
	root.add_child(vp_c0)
	var bi_c0: Node2D = bi_scene.instantiate() as Node2D
	vp_c0.add_child(bi_c0)
	await process_frame
	var c0_room: Node2D = bi_c0.get("_active_room_scene") as Node2D
	assert_true(c0_room.get_node_or_null("Props/NegotiationDesk/ContractFolder") != null, "h3_clubhouse_contract_folder_always_present")
	assert_true(c0_room.get_node_or_null("Props/NegotiationDesk/CashEnvelope") == null, "h3_clubhouse_cash_envelope_gated_by_default")
	assert_true(c0_room.get_node_or_null("Visuals/TrophyGold") != null and c0_room.get_node_or_null("Visuals/TrophySilver") != null, "h3_clubhouse_base_trophies_present")
	assert_true(c0_room.get_node_or_null("Visuals/TrophyGoldenBall") == null and c0_room.get_node_or_null("Visuals/TrophyStar") == null, "h3_clubhouse_earned_trophies_gated_by_default")
	assert_eq((bi_c0.get("_spawned_npcs") as Array).size(), 3, "h3_clubhouse_npc_count_3")
	var c0_clocks: int = 0
	for fx_v in (bi_c0.get("_anim_fixtures") as Array):
		if fx_v is Dictionary and str((fx_v as Dictionary).get("prefix", "")) == "wall_clock":
			c0_clocks += 1
	assert_eq(c0_clocks, 2, "h3_clubhouse_2_animated_wall_clocks")
	vp_c0.free()
	await process_frame

	gs.call("add_flag", "nephew_chairman_favor")
	var trophies_list: Array = gs.get("earned_trophies") as Array
	trophies_list.append({ "id": "trophy_golden_ball", "title": "Altin Top", "season": 1 })
	trophies_list.append({ "id": "trophy_star", "title": "Sezonun Yildizi", "season": 1 })
	var vp_c1 := SubViewport.new()
	vp_c1.size = Vector2i(320, 180)
	root.add_child(vp_c1)
	var bi_c1: Node2D = bi_scene.instantiate() as Node2D
	vp_c1.add_child(bi_c1)
	await process_frame
	var c1_room: Node2D = bi_c1.get("_active_room_scene") as Node2D
	var c1_env: CanvasItem = c1_room.get_node_or_null("Props/NegotiationDesk/CashEnvelope") as CanvasItem
	var c1_gball: CanvasItem = c1_room.get_node_or_null("Visuals/TrophyGoldenBall") as CanvasItem
	var c1_star: CanvasItem = c1_room.get_node_or_null("Visuals/TrophyStar") as CanvasItem
	assert_true(c1_env != null and c1_env.visible, "h3_clubhouse_cash_envelope_visible_when_flagged")
	assert_true(c1_gball != null and c1_gball.visible, "h3_clubhouse_golden_ball_visible_when_earned")
	assert_true(c1_star != null and c1_star.visible, "h3_clubhouse_star_trophy_visible_when_earned")
	vp_c1.free()
	await process_frame

	# 17d. Press Center kosullu dallari: <17:00 muhabir + training_clash vs >=17:00 muhabir yok
	gs.call("start_new_career", "H3PressCond", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)
	gs.set("trained_today", false)
	gs.set("active_training_clash", { "id": "test_press", "location": "press_center", "short_title": "Sponsor Cekimi", "cash_reward": 420, "completed": false })
	gs.set("current_interior_id", &"press_center")
	var vp_p0 := SubViewport.new()
	vp_p0.size = Vector2i(320, 180)
	root.add_child(vp_p0)
	var bi_p0: Node2D = bi_scene.instantiate() as Node2D
	vp_p0.add_child(bi_p0)
	await process_frame
	var p0_acts: Dictionary = _station_action_set(bi_p0)
	assert_true(p0_acts.has(&"training_clash"), "h3_press_training_clash_station_active")
	assert_true(str(p0_acts.get(&"training_clash", "")).contains("420 TL"), "h3_press_training_clash_prompt_reward")
	assert_eq((bi_p0.get("_spawned_npcs") as Array).size(), 3, "h3_press_day_npc_count_3_with_reporter")
	vp_p0.free()
	await process_frame

	gs.set("current_time_minutes", 18 * 60)
	gs.set("active_training_clash", {})
	var vp_p1 := SubViewport.new()
	vp_p1.size = Vector2i(320, 180)
	root.add_child(vp_p1)
	var bi_p1: Node2D = bi_scene.instantiate() as Node2D
	vp_p1.add_child(bi_p1)
	await process_frame
	var p1_acts: Dictionary = _station_action_set(bi_p1)
	assert_true(not p1_acts.has(&"training_clash"), "h3_press_training_clash_absent_when_cleared")
	assert_eq((bi_p1.get("_spawned_npcs") as Array).size(), 2, "h3_press_evening_npc_count_2_without_reporter")
	vp_p1.free()
	await process_frame

	# 17e. Real Estate: 1 NPC (realtor_main) ve cift open_real_estate istasyonu
	gs.call("start_new_career", "H3Realty", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 13 * 60)
	gs.set("current_interior_id", &"real_estate")
	var vp_re := SubViewport.new()
	vp_re.size = Vector2i(320, 180)
	root.add_child(vp_re)
	var bi_re: Node2D = bi_scene.instantiate() as Node2D
	vp_re.add_child(bi_re)
	await process_frame
	assert_eq((bi_re.get("_spawned_npcs") as Array).size(), 1, "h3_real_estate_npc_count_1")
	var re_shop_count: int = 0
	for st_v in (bi_re.get("_stations") as Array):
		if st_v is Dictionary and StringName(str((st_v as Dictionary).get("action", ""))) == &"open_real_estate":
			re_shop_count += 1
	assert_eq(re_shop_count, 2, "h3_real_estate_has_catalog_and_models_stations")
	vp_re.free()
	await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true


# ---------------------------------------------------------------------------
# 18. Hibrit Ic Mekan Paket H4 (Arkadas Evleri & Ozel Mekanlar: student_house, teammate_house, hospital, halisaha_arena)
# ---------------------------------------------------------------------------
func test_hybrid_interior_paket_h4_friends_and_specials() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "h4_gs_present")
	if gs == null:
		return true

	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")

	# 18a. 4 sablon sahnesinin yapisal standardi
	var template_specs: Array[Dictionary] = [
		{
			"tag": "student_house",
			"path": "res://scenes/world/interiors/student_house.tscn",
			"min_props": 8,
			"required_markers": [
				"door", "center", "player_spawn",
				"flat_door", "flat_player", "flat_center", "flat_bedroom_door",
				"flat_eng1", "flat_eng1_clean_a", "flat_eng1_clean_b",
				"flat_eng2", "flat_eng3", "flat_eng4", "flat_girl",
				"flat_mafia1", "flat_mafia2", "flat_cam",
				"npc_mate_nightlife"
			],
		},
		{
			"tag": "teammate_house",
			"path": "res://scenes/world/interiors/teammate_house.tscn",
			"min_props": 5,
			"required_markers": [
				"door", "center", "player_spawn", "npc_teammate_host"
			],
		},
		{
			"tag": "hospital",
			"path": "res://scenes/world/interiors/hospital.tscn",
			"min_props": 13,
			"required_markers": [
				"door", "center", "player_spawn",
				"hosp_door", "hosp_bed", "hosp_player", "hosp_doctor", "hosp_cam",
				"npc_regular_101", "npc_regular_102", "npc_regular_103"
			],
		},
		{
			"tag": "halisaha_arena",
			"path": "res://scenes/world/interiors/halisaha_arena.tscn",
			"min_props": 5,
			"required_markers": [
				"door", "center", "player_spawn",
				"halisaha_door", "halisaha_center", "halisaha_player", "halisaha_cam",
				"uk_p_warm", "uk_eng1", "uk_eng2", "uk_eng3", "uk_eng4",
				"uk_aunty1", "uk_aunty2", "uk_shaman_side", "uk_pitch_cam",
				"npc_regular_201", "npc_regular_202", "npc_regular_203", "npc_regular_204"
			],
		},
	]

	for tspec in template_specs:
		var t_tag: String = str(tspec["tag"])
		var ps: PackedScene = load(str(tspec["path"])) as PackedScene
		assert_true(ps != null, "h4_scene_loaded:%s" % t_tag)
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		assert_true(inst != null and inst.y_sort_enabled, "h4_root_ysort:%s" % t_tag)
		var g_vis: Node = inst.get_node_or_null("Visuals")
		var g_props: Node2D = inst.get_node_or_null("Props") as Node2D
		var g_markers: Node = inst.get_node_or_null("Markers")
		var g_inter: CanvasItem = inst.get_node_or_null("Interactables") as CanvasItem
		assert_true(g_vis != null, "h4_has_Visuals:%s" % t_tag)
		assert_true(g_props != null and g_props.y_sort_enabled, "h4_has_Props_ysort:%s" % t_tag)
		assert_true(g_markers != null, "h4_has_Markers:%s" % t_tag)
		assert_true(g_inter != null and not g_inter.visible, "h4_has_Interactables_hidden:%s" % t_tag)
		var rbg: Node = inst.get_node_or_null("Visuals/RoomBackground")
		assert_true(rbg != null and bool(rbg.get_meta("_edit_lock_", false)), "h4_room_bg_locked:%s" % t_tag)

		var bodies: Array = []
		_collect_static_bodies_recursive(g_props, bodies)
		assert_true(bodies.size() >= int(tspec["min_props"]), "h4_props_count:%s:%d" % [t_tag, bodies.size()])
		var all_col: bool = true
		var all_grp: bool = true
		for b_v in bodies:
			var b: StaticBody2D = b_v as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null:
				all_col = false
			if not bool(b.get_meta("_edit_group_", false)):
				all_grp = false
		assert_true(all_col, "h4_every_prop_has_collider:%s" % t_tag)
		assert_true(all_grp, "h4_every_prop_edit_grouped:%s" % t_tag)
		for mk_name_v in (tspec["required_markers"] as Array):
			var mk_name: String = str(mk_name_v)
			assert_true(g_markers.get_node_or_null(mk_name) is Marker2D, "h4_marker_node:%s:%s" % [t_tag, mk_name])
		inst.free()

	# 18b. 6 oda ID'sinin calisma zamani dogrulamasi (boyut, cikis, spawn, bolgeler, duvarlar, markerlar, istasyonlar, animasyon, linked_prop, kapilar)
	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "h4_bi_scene_loaded")
	if bi_scene == null:
		gs.set("suppress_disk_save", false)
		return true

	var runtime_specs: Array[Dictionary] = [
		{
			"id": &"friend_home_1",
			"size": Vector2(336.0, 144.0),
			"exit_pos": Vector2(-4.0, 56.0),
			"spawn_pos": Vector2(-4.0, 38.0),
			"walls_count": 17,
			"zones": ["Daginik Ogrenci Salonu", "Daginik Yatak Odasi"],
			"required_markers": [
				"door", "center", "player_spawn",
				"flat_door", "flat_player", "flat_center", "flat_bedroom_door",
				"flat_eng1", "flat_eng1_clean_a", "flat_eng1_clean_b",
				"flat_eng2", "flat_eng3", "flat_eng4", "flat_girl",
				"flat_mafia1", "flat_mafia2", "flat_cam", "npc_mate_nightlife"
			],
			"base_stations": [&"watch_match_tv"],
			"anim_tags": ["wall_clock", "friend_tv"],
			"linked_prop_path": "Props/FriendTV",
			"linked_inter_path": "Interactables/WatchMatchTV",
			"linked_offset": Vector2(0.0, 12.0),
			"drag_marker": "flat_player",
			"has_night_bg": true,
			"npc_count": 1,
			"door_start": Vector2(84.0, 14.0),
			"door_expect_gt": 116.0,
		},
		{
			"id": &"friend_home_2",
			"size": Vector2(336.0, 144.0),
			"exit_pos": Vector2(-4.0, 56.0),
			"spawn_pos": Vector2(-4.0, 38.0),
			"walls_count": 17,
			"zones": ["Kaptanin Elit Salonu", "Yatak & Dinlenme Odasi"],
			"required_markers": ["door", "center", "player_spawn", "npc_teammate_host"],
			"base_stations": [&"watch_match_tv"],
			"anim_tags": ["wall_clock", "friend_tv"],
			"linked_prop_path": "Props/FriendTV",
			"linked_inter_path": "Interactables/WatchMatchTV",
			"linked_offset": Vector2(0.0, 12.0),
			"drag_marker": "npc_teammate_host",
			"has_night_bg": true,
			"npc_count": 1,
			"door_start": Vector2(84.0, 14.0),
			"door_expect_gt": 116.0,
		},
		{
			"id": &"friend_home_3",
			"size": Vector2(336.0, 144.0),
			"exit_pos": Vector2(-4.0, 56.0),
			"spawn_pos": Vector2(-4.0, 38.0),
			"walls_count": 17,
			"zones": ["Santrforun Modern Dairesi", "Yatak & Dinlenme Odasi"],
			"required_markers": ["door", "center", "player_spawn", "npc_teammate_host"],
			"base_stations": [&"watch_match_tv"],
			"anim_tags": ["wall_clock", "friend_tv"],
			"linked_prop_path": "Props/FriendTV",
			"linked_inter_path": "Interactables/WatchMatchTV",
			"linked_offset": Vector2(0.0, 12.0),
			"drag_marker": "npc_teammate_host",
			"has_night_bg": true,
			"npc_count": 1,
			"door_start": Vector2.ZERO,
			"door_expect_gt": 0.0,
		},
		{
			"id": &"friend_home_4",
			"size": Vector2(336.0, 144.0),
			"exit_pos": Vector2(-4.0, 56.0),
			"spawn_pos": Vector2(-4.0, 38.0),
			"walls_count": 17,
			"zones": ["Orta Sahanin Studyosu", "Yatak & Dinlenme Odasi"],
			"required_markers": ["door", "center", "player_spawn", "npc_teammate_host"],
			"base_stations": [&"watch_match_tv"],
			"anim_tags": ["wall_clock", "friend_tv"],
			"linked_prop_path": "Props/FriendTV",
			"linked_inter_path": "Interactables/WatchMatchTV",
			"linked_offset": Vector2(0.0, 12.0),
			"drag_marker": "npc_teammate_host",
			"has_night_bg": true,
			"npc_count": 1,
			"door_start": Vector2.ZERO,
			"door_expect_gt": 0.0,
		},
		{
			"id": &"hospital",
			"size": Vector2(384.0, 144.0),
			"exit_pos": Vector2(0.0, 56.0),
			"spawn_pos": Vector2(0.0, 38.0),
			"walls_count": 6,
			"zones": ["Acil Kabul & Bekleme", "Ortopedi & Fizik Tedavi"],
			"required_markers": [
				"door", "center", "player_spawn",
				"hosp_door", "hosp_bed", "hosp_player", "hosp_doctor", "hosp_cam",
				"npc_regular_101", "npc_regular_102", "npc_regular_103"
			],
			"base_stations": [&"hospital_physio"],
			"anim_tags": ["wall_clock"],
			"linked_prop_path": "Props/HospBedPhysio",
			"linked_inter_path": "Interactables/HospitalPhysio",
			"linked_offset": Vector2.ZERO,
			"drag_marker": "hosp_bed",
			"has_night_bg": false,
			"npc_count": 3,
			"door_start": Vector2(80.0, 8.0),
			"door_expect_gt": 114.0,
		},
		{
			"id": &"halisaha_arena",
			"size": Vector2(432.0, 160.0),
			"exit_pos": Vector2(0.0, 70.0),
			"spawn_pos": Vector2(0.0, 52.0),
			"walls_count": 4,
			"zones": ["Halisaha Yapay Cim Saha"],
			"required_markers": [
				"door", "center", "player_spawn",
				"halisaha_door", "halisaha_center", "halisaha_player", "halisaha_cam",
				"uk_p_warm", "uk_eng1", "uk_eng2", "uk_eng3", "uk_eng4",
				"uk_aunty1", "uk_aunty2", "uk_shaman_side", "uk_pitch_cam",
				"npc_regular_201", "npc_regular_202", "npc_regular_203", "npc_regular_204"
			],
			"base_stations": [&"halisaha_play_match", &"halisaha_solo_drill"],
			"anim_tags": [],
			"linked_prop_path": "Props/Cone1",
			"linked_inter_path": "Interactables/HalisahaSoloDrill",
			"linked_offset": Vector2(0.0, 6.0),
			"drag_marker": "uk_p_warm",
			"has_night_bg": false,
			"npc_count": 4,
			"door_start": Vector2.ZERO,
			"door_expect_gt": 0.0,
		},
	]

	for spec in runtime_specs:
		var bid: StringName = spec["id"] as StringName
		var tag: String = String(bid)
		gs.call("start_new_career", "H4Base_%s" % tag, FootballerStats.Position.CAM)
		gs.call("add_flag", "father_lease_intro_done")
		gs.set("landlord_knocked_today", true)
		gs.set("current_time_minutes", 13 * 60)
		gs.set("current_country_code", "TR")
		gs.set("current_interior_id", bid)

		var vp := SubViewport.new()
		vp.size = Vector2i(320, 180)
		root.add_child(vp)
		var bi: Node2D = bi_scene.instantiate() as Node2D
		vp.add_child(bi)
		await process_frame

		var room: Node2D = bi.get("_active_room_scene") as Node2D
		assert_true(room != null, "h4_loaded_as_scene:%s" % tag)
		assert_eq(room.get("room_size"), spec["size"], "h4_room_size:%s" % tag)
		assert_eq(bi.get("_exit_pos"), spec["exit_pos"], "h4_exit_pos:%s" % tag)
		var pl: CharacterBody2D = bi.get_node_or_null("TownPlayer") as CharacterBody2D
		assert_true(pl != null and pl.position == (spec["spawn_pos"] as Vector2), "h4_player_spawn:%s" % tag)

		var zones: Array = bi.get("_room_zones") as Array
		var exp_zones: Array = spec["zones"] as Array
		assert_eq(zones.size(), exp_zones.size(), "h4_zones_count:%s" % tag)
		for zi in range(mini(zones.size(), exp_zones.size())):
			assert_eq(str((zones[zi] as Dictionary).get("name", "")), str(exp_zones[zi]), "h4_zone_name:%s:%d" % [tag, zi])

		var walls: Node = bi.get_node_or_null("Walls")
		assert_eq(walls.get_child_count() if walls != null else -1, int(spec["walls_count"]), "h4_walls_and_baked_colliders:%s" % tag)

		var ctx: Dictionary = bi.call("get_cutscene_context") as Dictionary
		var anchors: Dictionary = ctx.get("anchors", {}) as Dictionary
		for cmk_v in (spec["required_markers"] as Array):
			var cmk: String = str(cmk_v)
			assert_true(anchors.has(cmk), "h4_cutscene_anchor:%s:%s" % [tag, cmk])
		var drag_mk_name: String = str(spec["drag_marker"])
		var drag_mk: Marker2D = room.get_node_or_null("Markers/%s" % drag_mk_name) as Marker2D
		if drag_mk != null:
			drag_mk.position = Vector2(21.0, -13.0)
			var upd_anchors: Dictionary = (bi.call("get_cutscene_context") as Dictionary).get("anchors", {}) as Dictionary
			assert_eq(upd_anchors.get(drag_mk_name, Vector2.ZERO), Vector2(21.0, -13.0), "h4_marker_drag_updates_anchor:%s" % tag)

		var acts: Dictionary = _station_action_set(bi)
		for act_v in (spec["base_stations"] as Array):
			var act_id: StringName = act_v as StringName
			assert_true(acts.has(act_id), "h4_base_station:%s:%s" % [tag, String(act_id)])

		var anim_tags: Dictionary = {}
		for fx_v in (bi.get("_anim_fixtures") as Array):
			if fx_v is Dictionary:
				anim_tags[str((fx_v as Dictionary).get("prefix", ""))] = true
		for exp_fx_v in (spec["anim_tags"] as Array):
			var exp_fx: String = str(exp_fx_v)
			assert_true(anim_tags.has(exp_fx), "h4_anim_fixture:%s:%s" % [tag, exp_fx])

		var l_prop: Node2D = room.get_node_or_null(str(spec["linked_prop_path"])) as Node2D
		var l_inter: Node = room.get_node_or_null(str(spec["linked_inter_path"]))
		var l_off: Vector2 = spec["linked_offset"] as Vector2
		assert_true(l_prop != null and l_inter != null, "h4_linked_nodes_present:%s" % tag)
		if l_prop != null and l_inter != null:
			l_prop.position = Vector2(24.0, -18.0)
			assert_eq(l_inter.call("get_effective_position"), Vector2(24.0, -18.0) + l_off, "h4_linked_prop_follows:%s" % tag)

		bi.call("_load_interior_bg", bid, true)
		var bg: Sprite2D = room.get_node_or_null("Visuals/RoomBackground") as Sprite2D
		if bool(spec["has_night_bg"]):
			assert_true(bg != null and bg.texture == room.get("night_bg_texture"), "h4_night_bg_swaps:%s" % tag)
		else:
			assert_true(bg != null and bg.texture == null, "h4_procedural_bg_remains_clean:%s" % tag)

		assert_eq((bi.get("_spawned_npcs") as Array).size(), int(spec["npc_count"]), "h4_npc_count:%s" % tag)

		var d_start: Vector2 = spec["door_start"] as Vector2
		if pl != null and d_start != Vector2.ZERO:
			pl.position = d_start
			for _j in range(36):
				pl.velocity = Vector2(80.0, 0.0)
				pl.move_and_slide()
				await physics_frame
			assert_true(pl.position.x > float(spec["door_expect_gt"]), "h4_divider_doorway_passable:%s:%s" % [tag, str(pl.position)])

		vp.free()
		await process_frame

	# 18c. Takim arkadasi evi varyantlari (friend_home_2/3/4: kanepe filtresi + dogru NPC ID)
	var tm_variants: Array[Dictionary] = [
		{ "id": &"friend_home_2", "keep_sofa": "SofaTeal", "drop_sofa": "SofaGrey", "npc_id": &"capt_main" },
		{ "id": &"friend_home_3", "keep_sofa": "SofaGrey", "drop_sofa": "SofaTeal", "npc_id": &"mate_striker" },
		{ "id": &"friend_home_4", "keep_sofa": "SofaGrey", "drop_sofa": "SofaTeal", "npc_id": &"mate_mid" },
	]
	for tv in tm_variants:
		var t_id: StringName = tv["id"] as StringName
		var t_tag2: String = String(t_id)
		gs.call("start_new_career", "H4TM_%s" % t_tag2, FootballerStats.Position.CAM)
		gs.call("add_flag", "father_lease_intro_done")
		gs.set("landlord_knocked_today", true)
		gs.set("current_time_minutes", 13 * 60)
		gs.set("current_interior_id", t_id)
		var vp_tm := SubViewport.new()
		vp_tm.size = Vector2i(320, 180)
		root.add_child(vp_tm)
		var bi_tm: Node2D = bi_scene.instantiate() as Node2D
		vp_tm.add_child(bi_tm)
		await process_frame
		var rm_tm: Node2D = bi_tm.get("_active_room_scene") as Node2D
		var keep_n: CanvasItem = rm_tm.get_node_or_null("Props/%s" % str(tv["keep_sofa"])) as CanvasItem
		var drop_n: Node = rm_tm.get_node_or_null("Props/%s" % str(tv["drop_sofa"]))
		assert_true(keep_n != null and keep_n.visible, "h4_teammate_sofa_kept:%s" % t_tag2)
		assert_true(drop_n == null, "h4_teammate_other_sofa_removed:%s" % t_tag2)
		var npcs_tm: Array = bi_tm.get("_spawned_npcs") as Array
		assert_true(npcs_tm.size() == 1 and (npcs_tm[0].get("npc_profile").get("id") as StringName) == (tv["npc_id"] as StringName), "h4_teammate_npc_id:%s" % t_tag2)
		vp_tm.free()
		await process_frame

	# 18d. Ozel mekanlarin gorsel mimarisi ve zemin sesi (hospital & halisaha_arena)
	gs.call("start_new_career", "H4Specials", FootballerStats.Position.CAM)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("landlord_knocked_today", true)
	gs.set("current_time_minutes", 14 * 60)
	gs.set("current_interior_id", &"hospital")
	var vp_h := SubViewport.new()
	vp_h.size = Vector2i(320, 180)
	root.add_child(vp_h)
	var bi_h: Node2D = bi_scene.instantiate() as Node2D
	vp_h.add_child(bi_h)
	await process_frame
	var rm_h: Node2D = bi_h.get("_active_room_scene") as Node2D
	var h_arch: Node = rm_h.get_node_or_null("Visuals/HospitalArchitecture")
	assert_true(h_arch != null and bool(h_arch.get_meta("_edit_lock_", false)), "h4_hospital_arch_locked")
	assert_true(rm_h.get_node_or_null("Visuals/HospitalArchitecture/RedCrossV") != null and rm_h.get_node_or_null("Visuals/HospitalArchitecture/RedCrossH") != null, "h4_hospital_red_cross_present")
	var pl_h: Node = bi_h.get_node_or_null("TownPlayer")
	assert_eq(pl_h.get("default_surface"), &"stone", "h4_hospital_stone_surface")
	vp_h.free()
	await process_frame

	gs.set("current_interior_id", &"halisaha_arena")
	var vp_a := SubViewport.new()
	vp_a.size = Vector2i(320, 180)
	root.add_child(vp_a)
	var bi_a: Node2D = bi_scene.instantiate() as Node2D
	vp_a.add_child(bi_a)
	await process_frame
	var rm_a: Node2D = bi_a.get("_active_room_scene") as Node2D
	var a_pitch: Node = rm_a.get_node_or_null("Visuals/PitchVisuals")
	assert_true(a_pitch != null and bool(a_pitch.get_meta("_edit_lock_", false)), "h4_halisaha_pitch_locked")
	assert_true(rm_a.get_node_or_null("Visuals/PitchVisuals/CenterCircle") is Line2D, "h4_halisaha_center_circle_line2d")
	assert_true(rm_a.get_node_or_null("Visuals/FloodlightLeft") != null and rm_a.get_node_or_null("Visuals/FloodlightCenter") != null and rm_a.get_node_or_null("Visuals/FloodlightRight") != null, "h4_halisaha_3_floodlights")
	var pl_a: Node = bi_a.get_node_or_null("TownPlayer")
	assert_eq(pl_a.get("default_surface"), &"grass", "h4_halisaha_grass_surface")
	assert_true(bool(pl_a.get("enable_foot_dust")), "h4_halisaha_foot_dust_enabled")
	vp_a.free()
	await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 19. 3 Sahneli Acilis Ozeti, Kanonik Baba Girisi & Ilk Hafta Dogal Tutorial
# ---------------------------------------------------------------------------
func test_opening_prologue_and_first_week_onboarding() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var qd: Node = root.get_node_or_null("QuestDirector")
	var udb: Node = root.get_node_or_null("UniverseDB")
	assert_true(gs != null and qd != null and udb != null, "intro_autoloads_present")
	if gs == null or qd == null or udb == null:
		return true

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "PrologTest", FootballerStats.Position.CAM)

	# 1. intro_first_morning.json veri & ton dogrulamasi
	var qdefs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(qdefs.has("intro_first_morning"), "intro_quest_loaded")
	var intro_q: Dictionary = qdefs.get("intro_first_morning", {}) as Dictionary
	var intro_nodes: Dictionary = intro_q.get("nodes", {}) as Dictionary
	assert_true(intro_nodes.has("morning_key_drop"), "intro_start_node_exists")
	var start_n: Dictionary = intro_nodes.get("morning_key_drop", {}) as Dictionary
	var seq: Array = start_n.get("sequence", []) as Array
	var has_neseli: bool = false
	for st_v in seq:
		if st_v is Dictionary and str((st_v as Dictionary).get("mood", "")) == "neseli":
			has_neseli = true
	assert_eq(has_neseli, false, "intro_baba_no_cheerful_mood")
	var choices: Array = start_n.get("choices", []) as Array
	assert_eq(choices.size(), 3, "intro_baba_3_choices")
	for ch_v in choices:
		if ch_v is Dictionary:
			var lbl: String = str((ch_v as Dictionary).get("label", ""))
			assert_true(not ("(" in lbl) and not ("+" in lbl), "intro_choice_no_stat_spoiler:" + lbl)

	# 2. inner_voice.json first_morning girisi
	var iv_data: Dictionary = udb.get("inner_voice_data") as Dictionary
	var fm_dict: Variant = iv_data.get("first_morning", {})
	assert_true(fm_dict is Dictionary and not (fm_dict as Dictionary).is_empty(), "intro_first_morning_mirror_json_present")
	assert_eq(str((fm_dict as Dictionary).get("title", "")), "ILK SABAH", "intro_first_morning_mirror_title")

	# 3. OpeningPrologue sahnesi 320x180 layout, 3 diorama & odak kontrolu
	var pro_scene: PackedScene = load("res://scenes/ui/opening_prologue.tscn") as PackedScene
	assert_true(pro_scene != null, "opening_prologue_scene_loads")
	var vp_p := SubViewport.new()
	vp_p.size = Vector2i(320, 180)
	root.add_child(vp_p)
	var pro: Control = pro_scene.instantiate() as Control
	vp_p.add_child(pro)
	await process_frame
	await process_frame
	assert_true(pro.size.x >= 319.0 and pro.size.y >= 179.0, "opening_prologue_full_rect:%s" % str(pro.size))
	var stages: Array = pro.get("_stage_scenes") as Array
	assert_eq(stages.size(), 3, "opening_prologue_3_dioramas")
	var stage_cam: Camera2D = pro.get("_stage_cam") as Camera2D
	var vig_rect: TextureRect = pro.get("_vignette_rect") as TextureRect
	var fade_mat: ShaderMaterial = pro.get("_fade_mat") as ShaderMaterial
	assert_true(stage_cam != null and stage_cam.enabled, "opening_prologue_cinema_camera_active")
	assert_true(vig_rect != null and vig_rect.texture != null, "opening_prologue_vignette_loaded")
	assert_true(fade_mat != null, "opening_prologue_transition_mask_shader_loaded")
	for mk in ["dither_fade", "doors_horizontal", "eyelids"]:
		assert_true(pro.call("_get_transition_mask", mk) != null, "opening_prologue_mask_exists:" + mk)
	var nar_panel: Control = pro.get("_narration_panel") as Control
	var skip_btn: Button = pro.get("_skip_btn") as Button
	var cont_btn: Button = pro.get("_continue_btn") as Button
	assert_true(nar_panel != null and nar_panel.get_global_rect().end.y <= 180.0 and nar_panel.get_global_rect().position.x >= 6.0, "opening_prologue_narration_onscreen")
	assert_true(skip_btn != null and skip_btn.get_global_rect().end.x <= 320.0, "opening_prologue_skip_onscreen")
	assert_true(cont_btn != null and cont_btn.get_global_rect().end.x <= 320.0, "opening_prologue_continue_onscreen")
	assert_true(vp_p.gui_get_focus_owner() != null, "opening_prologue_has_initial_focus")

	pro.call("debug_jump_to_beat", 2)
	await process_frame
	assert_eq(int(pro.get("_active_scene_idx")), 1, "opening_prologue_beat2_club_stage")
	assert_true(stage_cam.zoom.x >= 1.45, "opening_prologue_club_closeup_no_sidebars:%s" % str(stage_cam.zoom))

	# Dokunsal An 1: Muhurlu zarf (oyuncuyu bekler)
	pro.call("debug_jump_to_beat", 3)
	await process_frame
	var env_ov: Control = pro.get("_envelope_overlay") as Control
	assert_true(env_ov != null and env_ov.visible, "opening_prologue_beat3_envelope_visible")
	assert_true(bool(pro.get("_envelope_ready")), "opening_prologue_beat3_envelope_ready")
	assert_true(float(pro.get("_auto_advance_wait")) < 0.0, "opening_prologue_beat3_waits_for_player")

	# Dokunsal An 2: Acilmis sozlesme belgesi + Madde 14 + imza & damga
	pro.call("debug_jump_to_beat", 4)
	await process_frame
	var con_ov: Control = pro.get("_contract_overlay") as Control
	var con_sheet: Control = pro.get("_contract_sheet") as Control
	var con_clauses: Array = pro.get("_contract_clause_labels") as Array
	assert_true(con_ov != null and con_ov.visible, "opening_prologue_beat4_contract_visible")
	assert_true(con_sheet != null and con_sheet.get_global_rect().position.y >= 20.0 and con_sheet.get_global_rect().end.y <= 134.0, "opening_prologue_contract_sheet_inside_stage:%s" % str(con_sheet.get_global_rect() if con_sheet else Rect2()))
	assert_eq(con_clauses.size(), 4, "opening_prologue_contract_4_clauses")
	assert_true("Md.14" in (con_clauses[3] as Label).text, "opening_prologue_contract_has_article_14")
	assert_true(float(pro.get("_auto_advance_wait")) < 0.0, "opening_prologue_beat4_waits_for_signature")

	pro.call("debug_preview_contract_signed")
	await process_frame
	var con_stamp: Control = pro.get("_contract_stamp") as Control
	assert_true(con_stamp != null and con_stamp.visible, "opening_prologue_contract_stamp_visible_after_sign")

	# Sahne 3 + Perde 1 Karti (Beat 6)
	pro.call("debug_jump_to_beat", 6)
	await process_frame
	assert_eq(int(pro.get("_active_scene_idx")), 2, "opening_prologue_beat6_studio_stage")
	assert_true(stage_cam.zoom.x >= 1.55, "opening_prologue_studio_closeup_no_sidebars:%s" % str(stage_cam.zoom))
	var act_card: Control = pro.get("_act_card_overlay") as Control
	assert_true(act_card != null and act_card.visible, "opening_prologue_beat6_act_card_visible")
	vp_p.free()
	await process_frame

	# 4. Ilk hafta HUD rehber adimlari (QuestDirector.get_onboarding_hint)
	gs.call("start_new_career", "HintTest", FootballerStats.Position.ST)
	assert_true("[1/3]" in str(qd.call("get_onboarding_hint", true)), "hint_step1_pc")
	gs.call("add_flag", "intro_pc_checked")
	assert_true("[2/3]" in str(qd.call("get_onboarding_hint", true)), "hint_step2_mirror")
	gs.call("add_flag", "intro_mirror_checked")
	assert_true("[3/3]" in str(qd.call("get_onboarding_hint", true)), "hint_step3_exit")
	gs.call("add_flag", "intro_left_home")
	assert_eq(str(qd.call("get_onboarding_hint", true)), "", "hint_home_day_clear_after_exit")
	assert_true("[ILK GUN]" in str(qd.call("get_active_quest_hint")), "hint_town_day1_active")
	gs.set("current_time_minutes", 20 * 60 + 15)
	assert_true("[GECE]" in str(qd.call("get_onboarding_hint", true)), "hint_home_night_brush")
	assert_true("[GECE]" in str(qd.call("get_onboarding_hint", false)), "hint_town_night_return")
	gs.set("total_days", 2)
	gs.set("day_of_week", 4)
	gs.set("current_time_minutes", 8 * 60)
	assert_true("[ILK IDMAN]" in str(qd.call("get_onboarding_hint", false)), "hint_thursday_training_town")
	assert_true("[ILK IDMAN]" in str(qd.call("get_onboarding_hint", true)), "hint_thursday_training_home")
	gs.set("trained_today", true)
	assert_eq(str(qd.call("get_onboarding_hint", false)), "", "hint_clears_after_first_training")

	# 5. BuildingInterior icinde yumusak kapi hatirlatmasi & ic mekan rehber bandi
	gs.call("start_new_career", "HomeIntroTest", FootballerStats.Position.WING)
	gs.call("add_flag", "father_lease_intro_done")
	gs.set("current_interior_id", &"home")
	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	var vp_h := SubViewport.new()
	vp_h.size = Vector2i(320, 180)
	root.add_child(vp_h)
	var bi: Node2D = bi_scene.instantiate() as Node2D
	vp_h.add_child(bi)
	await process_frame
	await process_frame
	var hbar: Control = bi.get("_interior_hint_bar") as Control
	assert_true(hbar != null and hbar.visible, "home_day1_hint_bar_visible")
	assert_eq(bool(bi.call("_should_soft_remind_before_first_exit")), true, "home_soft_exit_reminds_first_time")
	bi.set("_first_exit_reminded", true)
	assert_eq(bool(bi.call("_should_soft_remind_before_first_exit")), false, "home_soft_exit_allows_second_press")
	bi.set("_first_exit_reminded", false)
	gs.call("add_flag", "intro_pc_checked")
	gs.call("add_flag", "intro_mirror_checked")
	assert_eq(bool(bi.call("_should_soft_remind_before_first_exit")), false, "home_soft_exit_silent_after_pc_and_mirror")
	vp_h.free()
	await process_frame

	gs.set("current_interior_id", &"home")
	gs.set("suppress_disk_save", false)
	return true


# ---------------------------------------------------------------------------
# 20. Bolum 1 Hazir Varliklar, Genisletilmis Animasyon Yukleyici & 8 Editor Kiti
# ---------------------------------------------------------------------------
func test_section1_ready_assets_and_editor_kits() -> bool:
	var loader_script: Script = load("res://scripts/world/interior_scene_loader.gd") as Script
	var catalog_script: Script = load("res://scripts/world/interior_prop_catalog.gd") as Script
	assert_true(loader_script != null, "s1_loader_script_loaded")
	assert_true(catalog_script != null, "s1_catalog_script_loaded")

	# 20a. Yeni animasyon kaynak yolu cozucusu (7 kisayol + dogrudan res:// oneki)
	if loader_script != null:
		var path_checks: Array[Array] = [
			["interiors", "wall_clock", 1, "res://assets/sprites/interiors/anim/wall_clock_f1.png"],
			["sprint3", "food/pan", 2, "res://assets/sprites/sprint3/food/pan_f2.png"],
			["pixel16", "interiors/stone_fireplace", 5, "res://assets/sprites/pixel16/interiors/stone_fireplace_f5.png"],
			["office_home", "sliding_door", 4, "res://assets/sprites/props/office_home/anim/sliding_door_f4.png"],
			["food_extra", "coffee_steaming", 4, "res://assets/sprites/props/food_extra/anim/coffee_steaming_f4.png"],
			["town_modern", "traffic_light", 3, "res://assets/sprites/props/town_modern/anim/traffic_light_f3.png"],
			["lights", "fluorescent", 12, "res://assets/sprites/lights/anim/fluorescent_f12.png"],
			["", "res://assets/sprites/props/office_home/anim/sliding_door", 2, "res://assets/sprites/props/office_home/anim/sliding_door_f2.png"]
		]
		for chk in path_checks:
			var got: String = str(loader_script.call("resolve_anim_frame_path", str(chk[0]), str(chk[1]), int(chk[2])))
			assert_eq(got, str(chk[3]), "s1_anim_path:%s" % str(chk[1]))
			assert_true(ResourceLoader.exists(got), "s1_anim_file_exists:%s" % got.get_file())

	# 20b. InteriorPropCatalog food_extra 32x32 merkezi olceklemesi
	if catalog_script != null:
		for cat in ["anim", "bakery", "drinks", "meals", "kitchen"]:
			var sc: Vector2 = catalog_script.call("resolve_food_extra_scale", "%s/sample.png" % cat, Vector2.ONE) as Vector2
			assert_true(sc.x > 0.2 and sc.x < 0.5 and is_equal_approx(sc.x, sc.y), "s1_food_extra_scale_norm:%s" % cat)
		var custom_sc: Vector2 = catalog_script.call("resolve_food_extra_scale", "bakery/x.png", Vector2(0.5, 0.5)) as Vector2
		assert_eq(custom_sc, Vector2(0.5, 0.5), "s1_food_extra_explicit_scale_preserved")

	# 20c. Kilit 1.1 Meins + 1.3 aktarilmis kaynak varligi
	var key_assets: PackedStringArray = [
		"res://assets/sprites/props/meins_export/whistle.png",
		"res://assets/sprites/props/meins_export/wall_painting.png",
		"res://assets/sprites/props/meins_export/bus_icon.png",
		"res://assets/sprites/props/meins_export/embles_strip.png",
		"res://assets/sprites/props/meins_export/goal_64.png",
		"res://assets/sprites/props/town_modern/bicycle_left.png",
		"res://assets/sprites/props/town_modern/awnings/awning_red_middle.png",
		"res://assets/sprites/props/office_home/wall/ac_unit.png",
		"res://assets/sprites/props/office_home/wall/fire_extinguisher.png",
		"res://assets/sprites/props/office_home/furniture/copier.png",
		"res://assets/sprites/props/food_extra/bakery/bread_loaf.png",
		"res://assets/sprites/portraits/layers/accessory/acc_bandage_beige.png",
		"res://assets/sprites/portraits/layers/accessory/acc_scar_red.png",
		"res://assets/sprites/portraits/layers/headwear/head_headset_black.png",
		"res://assets/sprites/portraits/layers/outfit/outfit_labcoat_white.png",
		"res://assets/sprites/portraits/layers/outfit/outfit_chef_white.png",
		"res://assets/sprites/character/modern/accessory/beanie_tint.png",
		"res://assets/sprites/lights/anim/fluorescent_f1.png",
		"res://assets/sprites/weather/icons_anim/icon_rain.png",
		"res://assets/sprites/vfx/explosion_fire.png",
		"res://assets/sprites/icons/ui_cozy/map.png",
		"res://assets/sprites/icons/ui_cozy/settings.png",
		"res://assets/sprites/playing_cards/backs/back_emblem_red.png",
		"res://assets/sprites/playing_cards/chips/chip_value_100_black.png",
		"res://assets/sprites/playing_cards/dice/d6_small_white_6.png",
		"res://assets/sprites/card_ui/frames/card_attack_legendary.png",
		"res://assets/sprites/card_ui/relics/relic_whistle.png"
	]
	for ap in key_assets:
		assert_true(ResourceLoader.exists(ap), "s1_key_asset_exists:%s" % ap.get_file())

	# 20d. Tum 8 Editor Vitrin/Palet sahnesi yuklenir, kilitli Backdrop + gecerli dokular tasir
	var kit_specs: Array[Dictionary] = [
		{ "path": "res://scenes/editor_kits/01_animated_props_and_lights.tscn", "min_nodes": 28 },
		{ "path": "res://scenes/editor_kits/02_office_and_home_modern.tscn", "min_nodes": 47 },
		{ "path": "res://scenes/editor_kits/03_pixel16_furniture_and_rugs.tscn", "min_nodes": 130 },
		{ "path": "res://scenes/editor_kits/04_pixel16_kitchen_and_pub.tscn", "min_nodes": 49 },
		{ "path": "res://scenes/editor_kits/05_food_and_cafe_decor.tscn", "min_nodes": 70 },
		{ "path": "res://scenes/editor_kits/06_town_outdoor_and_nature.tscn", "min_nodes": 120 },
		{ "path": "res://scenes/editor_kits/07_story_match_and_meins.tscn", "min_nodes": 30 },
		{ "path": "res://scenes/editor_kits/08_ui_portraits_and_cards_showcase.tscn", "min_nodes": 135 }
	]
	for spec in kit_specs:
		var kpath: String = str(spec["path"])
		var ktag: String = kpath.get_file().get_basename()
		assert_true(ResourceLoader.exists(kpath), "s1_kit_exists:%s" % ktag)
		var packed: PackedScene = load(kpath) as PackedScene
		assert_true(packed != null, "s1_kit_loads:%s" % ktag)
		if packed == null:
			continue
		var inst: Node2D = packed.instantiate() as Node2D
		assert_true(inst != null, "s1_kit_instantiates:%s" % ktag)
		var bdrop: Node = inst.get_node_or_null("Backdrop")
		assert_true(bdrop != null and bool(bdrop.get_meta("_edit_lock_", false)), "s1_kit_backdrop_locked:%s" % ktag)
		var prop_count: int = 0
		var missing_tex: int = 0
		for grp in inst.get_children():
			if grp.name == "Backdrop":
				continue
			for item in grp.get_children():
				prop_count += 1
				var spr: Sprite2D = item as Sprite2D if (item is Sprite2D) else (item.get_node_or_null("Sprite2D") as Sprite2D)
				if spr == null or spr.texture == null:
					missing_tex += 1
		assert_true(prop_count >= int(spec["min_nodes"]), "s1_kit_node_count:%s(%d)" % [ktag, prop_count])
		assert_eq(missing_tex, 0, "s1_kit_zero_missing_textures:%s" % ktag)
		inst.free()

	# 20e. Kit 01 uzerinden InteriorSceneLoader animasyon kayit testi (tum yeni kaynaklar + strip AtlasTexture)
	if loader_script != null:
		var kit01_packed: PackedScene = load("res://scenes/editor_kits/01_animated_props_and_lights.tscn") as PackedScene
		var kit01: Node2D = kit01_packed.instantiate() as Node2D
		var dummy_host := Node2D.new()
		var dummy_script := GDScript.new()
		dummy_script.source_code = "extends Node2D\nvar _anim_fixtures: Array = []\n"
		dummy_script.reload()
		dummy_host.set_script(dummy_script)
		loader_script.call("_register_anim_fixtures_recursive", dummy_host, kit01)
		var reg: Array = dummy_host.get("_anim_fixtures") as Array
		assert_eq(reg.size(), 28, "s1_kit01_all_28_anim_fixtures_registered")
		var multi_frame_ok: int = 0
		var saw_stone_fire: bool = false
		var saw_sliding_door: bool = false
		var saw_coffee_steam: bool = false
		var saw_fluorescent: bool = false
		var saw_corner_strip: bool = false
		for fx_v in reg:
			var fx: Dictionary = fx_v as Dictionary
			var frs: Array = fx.get("frames", []) as Array
			if frs.size() >= 2:
				multi_frame_ok += 1
			var pfx: String = str(fx.get("prefix", ""))
			if pfx == "stone_fireplace" and frs.size() == 5:
				saw_stone_fire = true
			elif pfx == "sliding_door" and frs.size() == 4:
				saw_sliding_door = true
			elif pfx == "coffee_steaming" and frs.size() == 4:
				saw_coffee_steam = true
			elif pfx == "fluorescent" and frs.size() == 12:
				saw_fluorescent = true
			elif pfx == "corner_flag" and frs.size() == 3 and (frs[0] is AtlasTexture):
				saw_corner_strip = true
		assert_eq(multi_frame_ok, 28, "s1_kit01_all_28_multi_frame")
		assert_true(saw_stone_fire, "s1_anim_pixel16_stone_fireplace_5f")
		assert_true(saw_sliding_door, "s1_anim_office_sliding_door_4f")
		assert_true(saw_coffee_steam, "s1_anim_food_coffee_steaming_4f")
		assert_true(saw_fluorescent, "s1_anim_lights_fluorescent_12f")
		assert_true(saw_corner_strip, "s1_anim_strip_corner_flag_3f_atlas")
		reg.clear()
		kit01.free()
		dummy_host.free()
	return true


# ---------------------------------------------------------------------------
# 21. Dalga 1 — NPC & Karakter Katmanlari (Portre, 16x16 Sprite, Rol Esleme & Creator)
# ---------------------------------------------------------------------------
func test_dalga1_npc_character_layers() -> bool:
	# 21a. CharacterAppearance genisletilmis havuzlar & geriye uyumlu kayit
	assert_eq(CharacterAppearance.HAIR_STYLES.size(), 13, "d1_hair_styles_13")
	assert_eq(CharacterAppearance.HAIR_STYLE_LABELS.size(), 13, "d1_hair_labels_13")
	assert_eq(CharacterAppearance.BEARD_KEYS.size(), 6, "d1_beard_keys_6")
	assert_eq(CharacterAppearance.ACCESSORY_KEYS.size(), 7, "d1_accessory_keys_7")
	var legacy_app: CharacterAppearance = CharacterAppearance.from_dict({
		"hair_idx": 2, "beard_idx": 1, "accessory_idx": 1, "outfit_style": "kit"
	})
	assert_eq(legacy_app.headwear_id, &"", "d1_legacy_save_default_headwear_empty")
	var custom_app := CharacterAppearance.new()
	custom_app.hair_idx = 10 # mohawk
	custom_app.beard_idx = 5 # long
	custom_app.accessory_idx = 3 # bandage
	custom_app.headwear_id = &"headset"
	custom_app.outfit_style = &"chef"
	var roundtrip: CharacterAppearance = CharacterAppearance.from_dict(custom_app.to_dict())
	assert_eq(roundtrip.hair_idx, 10, "d1_roundtrip_hair")
	assert_eq(roundtrip.beard_idx, 5, "d1_roundtrip_beard_long")
	assert_eq(roundtrip.accessory_idx, 3, "d1_roundtrip_bandage")
	assert_eq(roundtrip.headwear_id, &"headset", "d1_roundtrip_headwear")
	assert_eq(roundtrip.outfit_style, &"chef", "d1_roundtrip_outfit_chef")
	var kit_copy: CharacterAppearance = roundtrip.with_kit_colors(Color.BLUE, Color.WHITE)
	assert_eq(kit_copy.headwear_id, &"", "d1_with_kit_clears_headwear_on_pitch")

	# 21b. CharacterPortrait (64x64) tum yeni kiyafet, aksesuar, sapka, sac & uzun sakal dokulari
	var port_scene: PackedScene = load("res://scenes/character/character_portrait.tscn") as PackedScene
	var proc_scene: PackedScene = load("res://scenes/character/procedural_character.tscn") as PackedScene
	assert_true(port_scene != null and proc_scene != null, "d1_char_scenes_load")
	if port_scene != null and proc_scene != null:
		var vp := SubViewport.new()
		vp.size = Vector2i(128, 128)
		root.add_child(vp)
		var port: Control = port_scene.instantiate() as Control
		var proc: Node2D = proc_scene.instantiate() as Node2D
		vp.add_child(port)
		vp.add_child(proc)
		await process_frame

		var port_hw: Sprite2D = port.get_node_or_null("LayersRoot/HeadwearSprite") as Sprite2D
		var port_out: Sprite2D = port.get_node_or_null("LayersRoot/OutfitSprite") as Sprite2D
		var port_acc: Sprite2D = port.get_node_or_null("LayersRoot/AccessorySprite") as Sprite2D
		var port_hair: Sprite2D = port.get_node_or_null("LayersRoot/HairFrontSprite") as Sprite2D
		var port_beard: Sprite2D = port.get_node_or_null("LayersRoot/BeardSprite") as Sprite2D
		var proc_hw: Sprite2D = proc.get_node_or_null("HeadwearSprite") as Sprite2D
		var proc_hair: Sprite2D = proc.get_node_or_null("HairSprite") as Sprite2D
		var proc_acc: Sprite2D = proc.get_node_or_null("AccessorySprite") as Sprite2D
		assert_true(port_hw != null and proc_hw != null, "d1_headwear_sprites_exist")

		# Yeni meslek kiyafetleri + sapkalar + aksesuarlar
		for st_name in [&"doctor", &"chef", &"uniform"]:
			var a := CharacterAppearance.new()
			a.outfit_style = st_name
			a.body_idx = 0
			port.call("apply_appearance", a)
			proc.call("apply_appearance", a)
			assert_true(port_out.texture != null, "d1_port_outfit_tex:%s" % String(st_name))

		for acc_i in range(1, CharacterAppearance.ACCESSORY_KEYS.size()):
			var a := CharacterAppearance.new()
			a.accessory_idx = acc_i
			port.call("apply_appearance", a)
			proc.call("apply_appearance", a)
			assert_true(port_acc.visible and port_acc.texture != null, "d1_port_acc_tex:%d" % acc_i)
			if acc_i >= 3:
				assert_eq(proc_acc.visible, false, "d1_proc_skips_portrait_only_acc:%d" % acc_i)

		for hw_id in [&"beanie", &"cap", &"bandana", &"headset", &"chef_hat", &"hardhat", &"police_cap", &"backpack"]:
			var a := CharacterAppearance.new()
			a.headwear_id = hw_id
			port.call("apply_appearance", a)
			proc.call("apply_appearance", a)
			if hw_id != &"backpack":
				assert_true(port_hw.visible and port_hw.texture != null, "d1_port_hw_tex:%s" % String(hw_id))
			if hw_id in [&"beanie", &"cap", &"headset", &"backpack", &"hardhat"]:
				assert_true(proc_hw.visible and proc_hw.texture != null, "d1_proc_hw_tex:%s" % String(hw_id))

		for h_i in [8, 9, 10, 11, 12]:
			var a := CharacterAppearance.new()
			a.hair_idx = h_i
			a.beard_idx = 5
			port.call("apply_appearance", a)
			proc.call("apply_appearance", a)
			assert_true(port_hair.texture != null and port_beard.texture != null, "d1_port_new_hair_beard:%d" % h_i)
			assert_true(proc_hair.texture != null, "d1_proc_fallback_hair:%d" % h_i)

		vp.free()
		await process_frame

	# 21c. Dogal NPC rol eslemeleri (UniverseDB & CutsceneDirector) + Baba/Barista korumasi
	var udb: Node = root.get_node_or_null("UniverseDB")
	var cd: Node = root.get_node_or_null("CutsceneDirector")
	assert_true(udb != null and cd != null, "d1_udb_cd_autoloads")
	if udb != null and cd != null:
		udb.call("generate_town_cast_for_country", "TR")
		var baba: NPCProfile = udb.call("find_npc_by_id", &"father_main") as NPCProfile
		var bar: NPCProfile = udb.call("find_npc_by_id", &"barista_main") as NPCProfile
		var mus: NPCProfile = udb.call("find_npc_by_id", &"romance_musician") as NPCProfile
		var bistro: NPCProfile = udb.call("find_npc_by_id", &"bistro_host") as NPCProfile
		var sec: NPCProfile = udb.call("find_npc_by_id", &"club_secretary") as NPCProfile
		var shop: NPCProfile = udb.call("find_npc_by_id", &"shop_owner") as NPCProfile
		assert_true(baba != null and baba.appearance.headwear_id == &"" and baba.appearance.accessory_idx == 0, "d1_father_grounded_clean")
		assert_true(bar != null and bar.appearance.headwear_id == &"" and bar.appearance.accessory_idx == 0, "d1_barista_grounded_clean")
		assert_true(mus != null and mus.appearance.headwear_id == &"headset" and mus.appearance.accessory_idx == 5, "d1_musician_headset_earrings")
		assert_true(bistro != null and bistro.appearance.outfit_style == &"chef", "d1_bistro_host_chef")
		assert_true(sec != null and sec.appearance.outfit_style == &"uniform", "d1_club_secretary_uniform")
		assert_true(shop != null and shop.appearance.headwear_id == &"cap", "d1_shop_owner_cap")

		var doc_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_ufak_kacamak_01", "doctor") as CharacterAppearance
		var nep_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_baskanin_yegeni_01", "nephew_baker") as CharacterAppearance
		var shark_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_spiral_loan_shark", "loan_shark") as CharacterAppearance
		assert_true(doc_app != null and doc_app.outfit_style == &"doctor" and doc_app.accessory_idx == 1, "d1_doctor_labcoat_glasses")
		assert_true(nep_app != null and nep_app.outfit_style == &"chef" and nep_app.headwear_id == &"chef_hat", "d1_nephew_baker_chef_hat")
		assert_true(shark_app != null and shark_app.accessory_idx == 2, "d1_loan_shark_sunglasses")

		# Prosedurel sokak sivilleri (student / fan) deterministik headwear dagilimi
		var saw_student_hw: bool = false
		var saw_fan_hw: bool = false
		for s in range(1, 25):
			var st_bot: NPCProfile = udb.call("create_procedural_bot_profile", 9000 + s, &"student", "TR") as NPCProfile
			if st_bot != null and st_bot.appearance.headwear_id in [&"backpack", &"headset", &"beanie"]:
				saw_student_hw = true
			var fn_bot: NPCProfile = udb.call("create_procedural_bot_profile", 9500 + s, &"fan", "TR") as NPCProfile
			if fn_bot != null and fn_bot.appearance.headwear_id in [&"cap", &"beanie", &"bandana"]:
				saw_fan_hw = true
		assert_true(saw_student_hw, "d1_ambient_students_get_headwear_or_backpack")
		assert_true(saw_fan_hw, "d1_ambient_fans_get_cap_beanie_bandana")

	# 21d. MainMenu Karakter Olusturma yeni havuzlari tasmadan sergiler
	var mm_scene: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	if mm_scene != null:
		var vp_m := SubViewport.new()
		vp_m.size = Vector2i(320, 180)
		root.add_child(vp_m)
		var mm: Control = mm_scene.instantiate() as Control
		vp_m.add_child(mm)
		await process_frame
		await process_frame
		var c_app: CharacterAppearance = mm.get("_custom_app") as CharacterAppearance
		assert_true(c_app != null, "d1_main_menu_custom_app_exists")
		if c_app != null:
			c_app.hair_idx = 0
			c_app.beard_idx = 0
			c_app.accessory_idx = 0
			mm.call("_step_appearance", "hair_idx", 10, CharacterAppearance.HAIR_STYLE_LABELS.size())
			mm.call("_step_appearance", "beard_idx", 5, CharacterAppearance.BEARD_LABELS.size())
			mm.call("_step_appearance", "accessory_idx", 3, CharacterAppearance.ACCESSORY_LABELS.size())
			assert_eq(c_app.hair_idx, 10, "d1_creator_steps_to_mohawk")
			assert_eq(c_app.beard_idx, 5, "d1_creator_steps_to_long_beard")
			assert_eq(c_app.accessory_idx, 3, "d1_creator_steps_to_bandage")
		vp_m.free()
		await process_frame

	return true


# ---------------------------------------------------------------------------
# 22. Dalga 2 — 18 Ic Mekan Cerrahi Zenginlestirme (16 Sablon, Halisaha, Hastane & Yeni Animasyonlar)
# ---------------------------------------------------------------------------
func test_dalga2_interior_surgical_enrichment() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	assert_true(gs != null, "d2_gs_present")
	if gs == null:
		return true
	gs.set("suppress_disk_save", true)
	var qd: Node = root.get_node_or_null("QuestDirector")
	if qd != null:
		qd.call("reset_all")

	# 22a. Tum 16 oda sablonunda sifir eksik doku, tum StaticBody2D'lerde collider+_edit_group_, tum halilar carpismasiz z=-3
	var all_templates: PackedStringArray = [
		"res://scenes/world/interiors/home_studio.tscn",
		"res://scenes/world/interiors/home_apt.tscn",
		"res://scenes/world/interiors/home_garden.tscn",
		"res://scenes/world/interiors/home_villa.tscn",
		"res://scenes/world/interiors/corner_cafe.tscn",
		"res://scenes/world/interiors/gol_cafe.tscn",
		"res://scenes/world/interiors/bistro_cafe.tscn",
		"res://scenes/world/interiors/nightclub.tscn",
		"res://scenes/world/interiors/sport_shop.tscn",
		"res://scenes/world/interiors/clubhouse.tscn",
		"res://scenes/world/interiors/press_center.tscn",
		"res://scenes/world/interiors/real_estate.tscn",
		"res://scenes/world/interiors/student_house.tscn",
		"res://scenes/world/interiors/teammate_house.tscn",
		"res://scenes/world/interiors/hospital.tscn",
		"res://scenes/world/interiors/halisaha_arena.tscn",
	]
	for tpath in all_templates:
		var tname: String = tpath.get_file().get_basename()
		var ps: PackedScene = load(tpath) as PackedScene
		assert_true(ps != null, "d2_scene_loads:%s" % tname)
		if ps == null:
			continue
		var inst: Node2D = ps.instantiate() as Node2D
		var missing_tex: int = 0
		var bad_rugs: int = 0
		var rug_count: int = 0
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back() as Node
			if cur is Sprite2D and cur.name != "RoomBackground":
				var spr := cur as Sprite2D
				if spr.texture == null:
					missing_tex += 1
				elif spr.texture.resource_path.contains("/pixel16/rugs/"):
					var rp: String = spr.texture.resource_path
					if rp.contains("doormat_") or rp.contains("rug_"):
						rug_count += 1
						if spr.z_index != -3 or (spr.get_parent() is StaticBody2D):
							bad_rugs += 1
			for ch in cur.get_children():
				stack.append(ch)
		assert_eq(missing_tex, 0, "d2_zero_missing_sprite_textures:%s" % tname)
		assert_eq(bad_rugs, 0, "d2_rugs_non_colliding_z_minus_3:%s" % tname)
		if tname != "halisaha_arena":
			assert_true(rug_count >= 1, "d2_has_pixel16_rug_or_mat:%s" % tname)

		var props_node: Node = inst.get_node_or_null("Props")
		var bodies: Array = []
		if props_node != null:
			_collect_static_bodies_recursive(props_node, bodies)
		var all_ok: bool = true
		for bv in bodies:
			var b := bv as StaticBody2D
			if b.get_node_or_null("CollisionShape2D") == null or not bool(b.get_meta("_edit_group_", false)):
				all_ok = false
		assert_true(all_ok, "d2_all_props_collider_and_edit_group:%s" % tname)
		if tname == "hospital":
			assert_eq(bodies.size(), 13, "d2_hospital_handcrafted_13_props_preserved")
			for wall_n in ["ACUnitWaiting", "CorkBoardWaiting", "ExitSignWaiting", "FireExtinguisherWaiting", "ACUnitOrtho", "WhiteboardOrtho", "WallCabinetOrtho", "TowelRailOrtho"]:
				assert_true(inst.get_node_or_null("Visuals/%s" % wall_n) != null, "d2_hospital_wall:%s" % wall_n)
		elif tname == "halisaha_arena":
			assert_true(inst.get_node_or_null("Visuals/PitchVisuals/GoalBoxLeft") == null, "d2_halisaha_white_goal_left_removed")
			assert_true(inst.get_node_or_null("Visuals/PitchVisuals/GoalBoxRight") == null, "d2_halisaha_white_goal_right_removed")
			var gl: Sprite2D = inst.get_node_or_null("Props/GoalLeft/Sprite2D") as Sprite2D
			var gr: Sprite2D = inst.get_node_or_null("Props/GoalRight/Sprite2D") as Sprite2D
			assert_true(gl != null and gl.flip_h and gl.texture.resource_path.ends_with("mini_goal.png"), "d2_halisaha_mini_goal_left")
			assert_true(gr != null and not gr.flip_h and gr.texture.resource_path.ends_with("mini_goal.png"), "d2_halisaha_mini_goal_right")
			assert_true(inst.get_node_or_null("Props/PitchStretcher") != null, "d2_halisaha_stretcher_present")
			assert_true(inst.get_node_or_null("Visuals/SidelineMedkit") != null, "d2_halisaha_medkit_present")
			for cf in ["CornerFlagTL", "CornerFlagTR", "CornerFlagBL", "CornerFlagBR"]:
				assert_true(inst.get_node_or_null("Visuals/%s" % cf) != null, "d2_halisaha_flag:%s" % cf)
		inst.free()

	# 22b. Calisma zamani animasyonlu Dalga 2 objelerinin BuildingInterior icinde otomatik kaydi
	var bi_scene: PackedScene = load("res://scenes/world/building_interior.tscn") as PackedScene
	assert_true(bi_scene != null, "d2_bi_scene_loaded")
	if bi_scene != null:
		var anim_checks: Array[Dictionary] = [
			{ "id": &"halisaha_arena", "tags": { "corner_flag": 4 } },
			{ "id": &"hospital", "tags": { "fluorescent": 2 } },
			{ "id": &"home", "tags": { "coffee_steaming": 1, "fluorescent": 1 } },
			{ "id": &"home_villa", "tags": { "fireplace_glow": 1, "coffee_steaming": 1, "fluorescent": 1 } },
			{ "id": &"corner_cafe", "tags": { "fireplace_glow": 1, "coffee_steaming": 2, "fluorescent": 1 } },
			{ "id": &"gol_cafe", "tags": { "coffee_steaming": 1, "fluorescent": 1 } },
			{ "id": &"bistro_cafe", "tags": { "coffee_steaming": 3 } },
			{ "id": &"nightclub", "tags": { "candle_glow": 4, "fluorescent": 1 } },
			{ "id": &"clubhouse", "tags": { "coffee_steaming": 2 } },
		]
		for chk in anim_checks:
			var bid: StringName = chk["id"] as StringName
			gs.call("start_new_career", "D2_%s" % String(bid), FootballerStats.Position.CAM)
			gs.call("add_flag", "father_lease_intro_done")
			gs.set("landlord_knocked_today", true)
			gs.set("current_country_code", "TR")
			gs.set("current_time_minutes", 13 * 60)
			gs.set("current_interior_id", bid)
			var vp := SubViewport.new()
			vp.size = Vector2i(320, 180)
			root.add_child(vp)
			var bi: Node2D = bi_scene.instantiate() as Node2D
			vp.add_child(bi)
			await process_frame
			var counts: Dictionary = {}
			for fx_v in (bi.get("_anim_fixtures") as Array):
				if fx_v is Dictionary:
					var fx := fx_v as Dictionary
					var pfx: String = str(fx.get("prefix", ""))
					var frs: Array = fx.get("frames", []) as Array
					if frs.size() >= 2:
						counts[pfx] = int(counts.get(pfx, 0)) + 1
			var exp_tags: Dictionary = chk["tags"] as Dictionary
			for k in exp_tags.keys():
				assert_true(int(counts.get(k, 0)) >= int(exp_tags[k]), "d2_runtime_anim:%s:%s(%d)" % [String(bid), str(k), int(counts.get(k, 0))])
			vp.free()
			await process_frame

	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 23. Faz 2 — Paket A (2.1 Dinamik & Garantili Kadro, 2.2 Piksel Etiket UI, 2.4 Hafta 2-4 Zamanlama)
# ---------------------------------------------------------------------------
func test_phase2_paket_a_dynamic_cast_ui_and_timing() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var qd: Node = root.get_node_or_null("QuestDirector")
	assert_true(gs != null and udb != null and qd != null, "p2a_autoloads_present")
	if gs == null or udb == null or qd == null:
		return true

	gs.set("suppress_disk_save", true)

	# 23a. 16 farkli cekiliste Baba & Barista sabit, 8 dinamik rol cesitli ve canli 2 gorev %100 garantili
	var capt_pairs: Dictionary = {}
	var agent_pairs: Dictionary = {}
	var press_pairs: Dictionary = {}
	var shop_pairs: Dictionary = {}
	var aldatan_bound_ids: Dictionary = {}
	var chair_phils: Dictionary = {}
	var seen_live_quests: Dictionary = {}

	for run_i in range(16):
		udb.call("generate_town_cast_for_country", "TR", 51000 + run_i * 97)
		var baba: NPCProfile = udb.call("find_npc_by_id", &"father_main") as NPCProfile
		var bar: NPCProfile = udb.call("find_npc_by_id", &"barista_main") as NPCProfile
		assert_true(
			baba != null and baba.temperament == &"calm" and baba.interest == &"family" and baba.philosophy == &"stoic",
			"p2a_father_anchor_fixed_%d" % run_i
		)
		assert_true(
			bar != null and bar.temperament == &"introverted" and bar.interest == &"family" and bar.philosophy == &"loyal",
			"p2a_barista_anchor_fixed_%d" % run_i
		)

		var m7: NPCProfile = udb.call("find_npc_by_id", &"mate_nightlife") as NPCProfile
		var m9: NPCProfile = udb.call("find_npc_by_id", &"mate_striker") as NPCProfile
		var m8: NPCProfile = udb.call("find_npc_by_id", &"mate_mid") as NPCProfile
		var mate_pair_set: Dictionary = {}
		for m in [m7, m9, m8]:
			assert_true(m != null, "p2a_mate_present_%d" % run_i)
			if m != null:
				mate_pair_set["%s:%s" % [String(m.temperament), String(m.interest)]] = true
				if m.has_tag(&"temperament:introverted") and m.has_tag(&"interest:nightlife"):
					aldatan_bound_ids[m.id] = true
		assert_eq(mate_pair_set.size(), 3, "p2a_three_teammates_distinct_pairs_%d" % run_i)

		var capt: NPCProfile = udb.call("find_npc_by_id", &"capt_main") as NPCProfile
		var ag: NPCProfile = udb.call("find_npc_by_id", &"agent_main") as NPCProfile
		var pr: NPCProfile = udb.call("find_npc_by_id", &"press_main") as NPCProfile
		var sh: NPCProfile = udb.call("find_npc_by_id", &"shop_owner") as NPCProfile
		var ch: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
		if capt != null:
			capt_pairs["%s:%s" % [String(capt.temperament), String(capt.interest)]] = true
		if ag != null:
			agent_pairs["%s:%s" % [String(ag.temperament), String(ag.interest)]] = true
		if pr != null:
			press_pairs["%s:%s" % [String(pr.temperament), String(pr.interest)]] = true
		if sh != null:
			shop_pairs["%s:%s" % [String(sh.temperament), String(sh.interest)]] = true
		if ch != null:
			chair_phils[String(ch.philosophy)] = true

		var matched: PackedStringArray = udb.call("get_matched_dual_trait_quest_ids") as PackedStringArray
		assert_true(matched.size() >= 2, "p2a_guaranteed_at_least_2_%d:%d" % [run_i, matched.size()])
		for mqid in matched:
			seen_live_quests[mqid] = true

	assert_true(seen_live_quests.has("sq_aldatan_es_01"), "p2a_seen_live_aldatan_es")
	assert_true(seen_live_quests.has("sq_baskanin_yegeni_01"), "p2a_seen_live_baskanin_yegeni")
	assert_true(seen_live_quests.has("sq_mucize_iksir_01"), "p2a_seen_live_mucize_iksir")
	assert_true(seen_live_quests.has("sq_her_sey_iyilik_icin_01"), "p2a_seen_live_her_sey_iyilik_icin")
	assert_true(capt_pairs.size() >= 3, "p2a_captain_traits_vary:%d" % capt_pairs.size())
	assert_true(agent_pairs.size() >= 3, "p2a_agent_traits_vary:%d" % agent_pairs.size())
	assert_true(press_pairs.size() >= 3, "p2a_press_traits_vary:%d" % press_pairs.size())
	assert_true(shop_pairs.size() >= 3, "p2a_shop_traits_vary:%d" % shop_pairs.size())
	assert_true(chair_phils.size() >= 2, "p2a_chairman_philosophy_varies:%d" % chair_phils.size())
	assert_true(aldatan_bound_ids.size() >= 2, "p2a_aldatan_es_rotates_teammates:%d" % aldatan_bound_ids.size())

	# 23b. Faz 2.3 uyumlu sentetik 6'li ikili-ozellik havuzunda 2-3 gorev garantisi & sabit capa korumasi
	var synth_bindings: Array[Dictionary] = [
		{ "quest_id": "synth_1", "role": "teammate", "required_tags_all": ["temperament:introverted", "interest:nightlife"] },
		{ "quest_id": "synth_2", "role": "chairman", "required_tags_all": ["aggressive", "money"] },
		{ "quest_id": "synth_3", "role": "teammate", "required_tags_all": ["arrogant", "cars"] },
		{ "quest_id": "synth_4", "role": "shopkeeper", "required_tags_all": ["cheerful", "money"] },
		{ "quest_id": "synth_5", "role": "captain", "required_tags_all": ["aggressive", "family"] },
		{ "quest_id": "synth_6", "role": "agent", "required_tags_all": ["calm", "machiavellian"] }
	]
	for s_i in range(6):
		udb.call("generate_town_cast_for_country", "TR", 88000 + s_i * 131)
		var rng_s := RandomNumberGenerator.new()
		rng_s.seed = 99000 + s_i * 53
		var cov: PackedStringArray = udb.call("ensure_guaranteed_dual_trait_coverage", rng_s, synth_bindings) as PackedStringArray
		assert_true(cov.size() >= 2 and cov.size() <= 3, "p2a_synth_pool_covers_2_to_3:%d" % cov.size())
		var mat_s: PackedStringArray = udb.call("get_matched_dual_trait_quest_ids", synth_bindings) as PackedStringArray
		assert_true(mat_s.size() >= 2, "p2a_synth_pool_matched_at_least_2:%d" % mat_s.size())
		var b_chk: NPCProfile = udb.call("find_npc_by_id", &"father_main") as NPCProfile
		var br_chk: NPCProfile = udb.call("find_npc_by_id", &"barista_main") as NPCProfile
		assert_true(b_chk.temperament == &"calm" and b_chk.interest == &"family", "p2a_synth_keeps_father_%d" % s_i)
		assert_true(br_chk.temperament == &"introverted" and br_chk.interest == &"family", "p2a_synth_keeps_barista_%d" % s_i)

	# 23c. SaveManager / CareerPersistence disk round-trip: cekilen kadro + ozellik kesfi kayit sonrasi korunur
	var save_path: String = SaveManager.SAVE_PATH
	var bak_path: String = save_path + ".bak"
	var had_orig_save: bool = FileAccess.file_exists(save_path)
	var had_orig_bak: bool = FileAccess.file_exists(bak_path)
	var orig_save_bytes: PackedByteArray = FileAccess.get_file_as_bytes(save_path) if had_orig_save else PackedByteArray()
	var orig_bak_bytes: PackedByteArray = FileAccess.get_file_as_bytes(bak_path) if had_orig_bak else PackedByteArray()

	gs.call("start_new_career", "PaketA SaveTest", FootballerStats.Position.CAM)
	var saved_seed: int = int(udb.get("cast_seed"))
	var saved_code: String = str(udb.get("cast_code"))
	var cap_before: NPCProfile = udb.call("find_npc_by_id", &"capt_main") as NPCProfile
	var cap_name_before: String = cap_before.full_name
	var cap_temp_before: StringName = cap_before.temperament
	var cap_int_before: StringName = cap_before.interest
	var cap_phil_before: StringName = cap_before.philosophy
	udb.call("record_npc_interaction", &"capt_main", 1)
	udb.call("record_npc_interaction", &"mate_nightlife", 2)
	assert_eq(int(udb.call("get_npc_trait_reveal_stage", cap_before)), 1, "p2a_save_cap_stage1")

	gs.set("suppress_disk_save", false)
	gs.call("save_to_disk")
	gs.set("suppress_disk_save", true)

	# Farkli kadro uretip diskten geri yukle -> eski kadro ve kesif asamasi birebir donmeli!
	udb.call("generate_town_cast_for_country", "TR", saved_seed + 12345)
	assert_true(int(udb.get("cast_seed")) != saved_seed, "p2a_cast_changed_before_load")
	var loaded_ok: bool = bool(gs.call("load_from_disk"))
	assert_eq(loaded_ok, true, "p2a_load_from_disk_ok")
	assert_eq(int(udb.get("cast_seed")), saved_seed, "p2a_cast_seed_preserved_after_load")
	assert_eq(str(udb.get("cast_code")), saved_code, "p2a_cast_code_preserved_after_load")
	var cap_after: NPCProfile = udb.call("find_npc_by_id", &"capt_main") as NPCProfile
	var m7_after: NPCProfile = udb.call("find_npc_by_id", &"mate_nightlife") as NPCProfile
	assert_true(cap_after != null and cap_after.full_name == cap_name_before, "p2a_cap_name_preserved")
	assert_true(cap_after != null and cap_after.temperament == cap_temp_before and cap_after.interest == cap_int_before and cap_after.philosophy == cap_phil_before, "p2a_cap_traits_preserved")
	assert_eq(int(udb.call("get_npc_trait_reveal_stage", cap_after)), 1, "p2a_cap_stage1_preserved")
	assert_eq(int(udb.call("get_npc_trait_reveal_stage", m7_after)), 2, "p2a_m7_stage2_preserved")

	# Eski universe_state icermeyen kayit dosyasinda guvenli geri donus
	var legacy_payload: Dictionary = { "schema_version": 2, "player_name": "Legacy", "season": 1, "week": 2, "cash": 450, "current_country_code": "TR" }
	SaveManager.save_career_to_path(legacy_payload, save_path)
	var leg_ok: bool = bool(gs.call("load_from_disk"))
	assert_eq(leg_ok, true, "p2a_legacy_save_without_universe_state_loads")
	assert_true((udb.get("npcs") as Array).size() >= 12, "p2a_legacy_fallback_generates_cast")

	# Kullanicinin gercek kayit dosyasini geri yukle / temizle
	if had_orig_save:
		var fr := FileAccess.open(save_path, FileAccess.WRITE)
		if fr != null:
			fr.store_buffer(orig_save_bytes)
			fr.close()
	else:
		_cleanup_user_file(save_path)
	if had_orig_bak:
		var fb := FileAccess.open(bak_path, FileAccess.WRITE)
		if fb != null:
			fb.store_buffer(orig_bak_bytes)
			fb.close()
	else:
		_cleanup_user_file(bak_path)

	# 23d. 2.2: Yeni kariyer kadro dosyasi + 0 -> 1 -> 2 etiket kesfi + PhoneModal & SocialPanel 320x180 UI testi
	gs.call("start_new_career", "PaketA UI", FootballerStats.Position.CAM)
	var msgs: Array = gs.get("pc_messages") as Array
	var has_dossier_msg: bool = false
	for mv in msgs:
		if mv is Dictionary and str((mv as Dictionary).get("id", "")) == "cast_dossier":
			has_dossier_msg = str((mv as Dictionary).get("title", "")).contains(str(udb.get("cast_code")))
	assert_true(has_dossier_msg, "p2a_new_career_has_cast_dossier_message")

	var test_npc: NPCProfile = udb.call("find_npc_by_id", &"mate_nightlife") as NPCProfile
	var info0: Dictionary = udb.call("get_npc_trait_badge_info", test_npc) as Dictionary
	assert_eq(int(info0.get("stage", -1)), 0, "p2a_trait_starts_stage_0")
	assert_eq(str(info0.get("summary_text", "")), "??? · ???", "p2a_trait_starts_masked")

	var dr_script: Script = load("res://scripts/core/dialogue_runner.gd") as Script
	assert_true(dr_script != null, "p2a_dialogue_runner_loaded")
	if dr_script != null:
		var r1: Dictionary = dr_script.call("resolve_daily_choice", test_npc, { "id": "talk_friendly", "effects": { "affection": 3, "pitch_trust": 0 } }, udb.get("personalities_data")) as Dictionary
		assert_true(str(r1.get("feedback", "")).contains("[OZELLIK ACILDI:"), "p2a_first_chat_unlock_notice")
		var info1: Dictionary = udb.call("get_npc_trait_badge_info", test_npc) as Dictionary
		assert_eq(int(info1.get("stage", -1)), 1, "p2a_first_chat_reaches_stage_1")
		assert_true(bool(info1.get("trait1_unlocked", false)) and not bool(info1.get("trait2_unlocked", true)), "p2a_stage1_only_first_trait")

		var r2: Dictionary = dr_script.call("resolve_daily_choice", test_npc, { "id": "talk_friendly", "effects": { "affection": 3, "pitch_trust": 0 } }, udb.get("personalities_data")) as Dictionary
		assert_true(str(r2.get("feedback", "")).contains("[OZELLIK ACILDI:"), "p2a_second_chat_unlock_notice")
		var info2: Dictionary = udb.call("get_npc_trait_badge_info", test_npc) as Dictionary
		assert_eq(int(info2.get("stage", -1)), 2, "p2a_second_chat_reaches_stage_2")
		assert_true(bool(info2.get("trait1_unlocked", false)) and bool(info2.get("trait2_unlocked", false)), "p2a_stage2_both_traits_unlocked")
		assert_eq(str(info2.get("trait1_label", "")), str(udb.call("get_tag_label", "temperament", test_npc.temperament)), "p2a_stage2_t1_matches_label")

		# Samimiyet sonradan dusse bile acilan etiket tekrar kilitlenmez (ratchet)
		test_npc.modify_affection(-20.0)
		assert_eq(int(udb.call("get_npc_trait_reveal_stage", test_npc)), 2, "p2a_unlocked_traits_never_relock")

	# PhoneModal 320x180 & Iliski piksel etiket satirlari
	var pm_script: Script = load("res://scripts/ui/phone_modal.gd") as Script
	if pm_script != null:
		var p_vp := SubViewport.new()
		p_vp.size = Vector2i(320, 180)
		root.add_child(p_vp)
		var pm: Control = pm_script.new() as Control
		p_vp.add_child(pm)
		await process_frame
		pm.call("open_phone", &"romance")
		await process_frame
		await process_frame
		var screen_r := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
		var p_card: Control = pm.get("_card") as Control
		assert_true(p_card != null and screen_r.encloses(p_card.get_global_rect()), "p2a_phone_card_inside_320x180")
		var mate_row: Node = pm.find_child("CastRow_mate_nightlife", true, false)
		assert_true(mate_row != null, "p2a_phone_has_cast_row_mate_nightlife")
		var badge_rows: Array[Node] = pm.find_children("TraitBadgesRow", "HBoxContainer", true, false)
		assert_true(badge_rows.size() >= 10, "p2a_phone_renders_trait_badge_rows:%d" % badge_rows.size())
		p_vp.free()
		await process_frame

	# SocialPanel 320x180 & piksel etiket pill'leri
	var sp_scene: PackedScene = load("res://scenes/ui/social_panel.tscn") as PackedScene
	if sp_scene != null:
		var s_vp := SubViewport.new()
		s_vp.size = Vector2i(320, 180)
		root.add_child(s_vp)
		var sp: Control = sp_scene.instantiate() as Control
		s_vp.add_child(sp)
		await process_frame
		await process_frame
		var screen_s := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
		var capt_sp: NPCProfile = udb.call("find_npc_by_id", &"capt_main") as NPCProfile
		sp.call("_select_npc", capt_sp)
		await process_frame
		var t1_lbl: Label = sp.get("_trait1_label") as Label
		var t2_lbl: Label = sp.get("_trait2_label") as Label
		var t_row: Control = sp.get("_trait_badges_row") as Control
		var hdr_lbl: Label = sp.get("header_meta_label") as Label
		assert_true(t1_lbl != null and t1_lbl.text == "???" and t2_lbl != null and t2_lbl.text == "???", "p2a_social_starts_masked")
		assert_true(t_row != null and screen_s.encloses(t_row.get_global_rect()), "p2a_social_trait_row_inside_320x180")
		assert_true(hdr_lbl != null and hdr_lbl.text.contains("#" + str(udb.get("cast_code"))), "p2a_social_header_shows_cast_code")
		udb.call("record_npc_interaction", &"capt_main", 2)
		await process_frame
		assert_true(t1_lbl.text != "???" and t2_lbl.text != "???", "p2a_social_updates_badges_on_unlock")
		assert_true(screen_s.encloses(t_row.get_global_rect()), "p2a_social_unlocked_badges_inside_320x180")
		s_vp.free()
		await process_frame

	# 23e. 2.4: Hafta 2-4 Demo penceresi erken tetikleme ve 3 gun / 6 gun bekleme zamanlamasi
	gs.call("start_new_career", "PaketA Timing", FootballerStats.Position.CAM)
	qd.call("reset_all")
	var tm_timing: NPCProfile = udb.call("find_npc_by_id", &"mate_nightlife") as NPCProfile
	var ch_timing: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
	if tm_timing != null:
		tm_timing.temperament = &"introverted"
		tm_timing.interest = &"nightlife"
	if ch_timing != null:
		ch_timing.temperament = &"aggressive"
		ch_timing.interest = &"money"

	# H1: Aldatan Es (H2) ve Baskanin Yegeni (H4) henuz acilmaz
	gs.set("season", 1)
	gs.set("weeks_at_club", 1)
	gs.set("total_days", 2)
	gs.set("last_quest_started_day", -10)
	assert_eq(bool(qd.call("has_available_trigger_at", "cafe_interior")), false, "p2a_w1_aldatan_es_not_ready")
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_nephew")), false, "p2a_w1_nephew_not_ready")

	# H1 Gun 2'de main_act1_01 baslasin -> H2 Gun 6'da (aradan 4 gun >= 3 gun) Aldatan Es dogal tetiklenir!
	gs.set("last_quest_started_day", 2)
	gs.set("weeks_at_club", 2)
	gs.set("total_days", 6)
	assert_eq(bool(qd.call("has_available_trigger_at", "cafe_interior")), true, "p2a_w2_aldatan_es_ready_in_demo_window")
	var pkt_ae: Dictionary = qd.call("check_location_trigger", "cafe_interior", false) as Dictionary
	assert_eq(str(pkt_ae.get("quest_id", "")), "sq_aldatan_es_01", "p2a_w2_aldatan_es_starts_naturally")

	# H3 Cumartesi (Gun 18) Baba arki baslasa bile H4 Sali (Gun 21, 3 gun sonra) Baskanin Yegeni tetiklenir!
	gs.set("weeks_at_club", 3)
	gs.set("total_days", 18)
	gs.set("last_quest_started_day", 18)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_nephew")), false, "p2a_w3_nephew_not_ready")

	gs.set("weeks_at_club", 4)
	gs.set("total_days", 20) # 20 - 18 = 2 < 3 -> henuz bekler
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_nephew")), false, "p2a_w4_respects_3_day_early_cooldown")
	gs.set("total_days", 21) # 21 - 18 = 3 >= 3 -> tetiklenir!
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_nephew")), true, "p2a_w4_nephew_ready_in_demo_window")
	var pkt_by: Dictionary = qd.call("check_location_trigger", "training_ground_nephew", false) as Dictionary
	assert_eq(str(pkt_by.get("quest_id", "")), "sq_baskanin_yegeni_01", "p2a_w4_nephew_starts_naturally")

	# H5+: 6 gunluk sakin sezon temposu korunur
	gs.set("weeks_at_club", 5)
	gs.set("total_days", 25) # 25 - 21 = 4 < 6 -> H5'te bekler
	assert_eq(bool(qd.call("has_available_trigger_at", "waterfront_wallet")), false, "p2a_w5_uses_standard_6_day_cooldown")
	gs.set("total_days", 27) # 27 - 21 = 6 >= 6 -> acilir
	assert_eq(bool(qd.call("has_available_trigger_at", "waterfront_wallet")), true, "p2a_w5_wallet_ready_after_6_days")

	qd.call("reset_all")
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 24. Dalga 3 — Kasaba & Sehir Dis Mekani Zenginlestirmesi (30 Kombinasyon)
# ---------------------------------------------------------------------------
func _dist_point_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len_sq: float = ab.length_squared()
	if len_sq <= 0.0001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func test_dalga3_exterior_town_city_enrichment() -> bool:
	var gs: Node = root.get_node("GameState")
	var wzb_script: Script = load("res://scripts/world/world_zone_builder.gd") as Script
	var tzs_script: Script = load("res://scripts/world/town_zone_spawner.gd") as Script
	assert_true(wzb_script != null and tzs_script != null, "d3_scripts_loaded")
	if wzb_script == null or tzs_script == null:
		return false

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "Dalga3 Tester", FootballerStats.Position.CAM)

	# 24a. Trafik isigi 3 fazli dongu dogrulamasi (f1 RED -> f2 GREEN -> f3 YELLOW)
	var p_red: Dictionary = tzs_script.call("get_traffic_light_phase_info", 0.5) as Dictionary
	var p_grn: Dictionary = tzs_script.call("get_traffic_light_phase_info", 5.0) as Dictionary
	var p_yel: Dictionary = tzs_script.call("get_traffic_light_phase_info", 9.5) as Dictionary
	var p_wrap: Dictionary = tzs_script.call("get_traffic_light_phase_info", 11.0) as Dictionary
	assert_eq(int(p_red.get("index", -1)), 0, "d3_tl_phase_red")
	assert_eq(int(p_grn.get("index", -1)), 1, "d3_tl_phase_green")
	assert_eq(int(p_yel.get("index", -1)), 2, "d3_tl_phase_yellow")
	assert_eq(int(p_wrap.get("index", -1)), 0, "d3_tl_phase_wraps_to_red")
	assert_true((p_red["color"] as Color).r > 0.9 and (p_grn["color"] as Color).g > 0.9 and (p_yel["color"] as Color).g > 0.7, "d3_tl_phase_colors_match")

	# 24b. 6 harita x 5 bolge = 30 kombinasyon tam varlik, kontrast ve koridor guvenligi taramasi
	var maps: Array[String] = [
		"town_coastal", "town_river", "town_inland",
		"city_industrial", "city_boulevard", "city_metropolis"
	]
	var zones: Array[StringName] = [&"residential", &"north_avenue", &"square", &"club_campus", &"waterfront"]
	var civ_routes: Dictionary = {
		&"residential": [
			[Vector2(-212.0, 10.0), Vector2(188.0, 10.0)],
			[Vector2(-190.0, 138.0), Vector2(190.0, 138.0)],
			[Vector2(18.0, 16.0), Vector2(18.0, 134.0)]
		],
		&"north_avenue": [
			[Vector2(-196.0, 10.0), Vector2(196.0, 10.0)],
			[Vector2(-184.0, 138.0), Vector2(184.0, 138.0)],
			[Vector2(-18.0, 18.0), Vector2(-18.0, 130.0)]
		],
		&"square": [
			[Vector2(-212.0, 32.0), Vector2(212.0, 32.0)],
			[Vector2(-164.0, 86.0), Vector2(168.0, 86.0)],
			[Vector2(-38.0, 26.0), Vector2(-38.0, 128.0)],
			[Vector2(42.0, 28.0), Vector2(204.0, 28.0)],
			[Vector2(-196.0, 74.0), Vector2(-56.0, 74.0)]
		],
		&"club_campus": [
			[Vector2(-190.0, 44.0), Vector2(46.0, 44.0)],
			[Vector2(-168.0, 122.0), Vector2(88.0, 122.0)],
			[Vector2(-132.0, 32.0), Vector2(72.0, 32.0)]
		],
		&"waterfront": [
			[Vector2(-178.0, 12.0), Vector2(182.0, 12.0)],
			[Vector2(-120.0, 24.0), Vector2(146.0, 24.0)],
			[Vector2(62.0, 16.0), Vector2(198.0, 16.0)],
			[Vector2(-164.0, 34.0), Vector2(-24.0, 34.0)]
		]
	}
	var wf_protected_pts: Array[Vector2] = [
		Vector2(-214.0, -28.0), Vector2(174.0, 18.0), Vector2(56.0, 26.0),
		Vector2(-84.0, 16.0), Vector2(-106.0, 22.0), Vector2(-46.0, 18.0),
		Vector2(12.0, 22.0), Vector2(-12.0, 22.0), Vector2(96.0, 22.0)
	]

	for map_id in maps:
		var is_city: bool = map_id.begins_with("city_")
		for zid in zones:
			var spec: Dictionary = wzb_script.call("build_zone_spec", map_id, zid) as Dictionary
			var tag: String = "%s_%s" % [map_id, String(zid)]
			var extra_props: Array = spec.get("extra_props", []) as Array
			var tls: Array = spec.get("traffic_lights", []) as Array
			var pigeons: Array = spec.get("pigeons", []) as Array
			var ducks: Array = spec.get("water_ducks", []) as Array

			var tex_set: Dictionary = {}
			var solid_entries: Array[Dictionary] = []
			for ep_v in extra_props:
				var ep: Dictionary = ep_v as Dictionary
				var tp: String = str(ep.get("tex", ""))
				assert_true(ResourceLoader.exists(tp), "d3_tex_exists_%s_%s" % [tag, tp.get_file()])
				tex_set[tp] = true
				var cs: Vector2 = ep.get("col_size", Vector2.ZERO) as Vector2
				if cs.x > 0.0 and cs.y > 0.0:
					solid_entries.append({ "pos": ep["pos"] as Vector2, "cs": cs, "name": tp.get_file() })

			for tl_v in tls:
				var tld: Dictionary = tl_v as Dictionary
				solid_entries.append({ "pos": tld["pos"] as Vector2, "cs": Vector2(6.0, 5.0), "name": "traffic_light" })

			# Kasaba vs Sehir kontrast kurallari
			if not is_city:
				assert_eq(tls.size(), 0, "d3_town_has_no_traffic_lights_%s" % tag)
				assert_true(not tex_set.has("res://assets/sprites/props/town_modern/parking_meter.png"), "d3_town_no_parking_meter_%s" % tag)
				assert_true(not tex_set.has("res://assets/sprites/props/town_modern/recycling_bins.png"), "d3_town_no_recycling_%s" % tag)
			else:
				assert_true(tex_set.has("res://assets/sprites/props/town_modern/parking_meter.png"), "d3_city_has_parking_meter_%s" % tag)
				assert_true(tex_set.has("res://assets/sprites/props/town_modern/recycling_bins.png"), "d3_city_has_recycling_%s" % tag)

			# Bolgeye ozel zorunlu yerlesimler
			match zid:
				&"residential":
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/bicycle_right.png"), "d3_res_bike_%s" % tag)
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/mailbox.png"), "d3_res_mailbox_%s" % tag)
				&"north_avenue":
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/bicycle_left.png"), "d3_na_bike_%s" % tag)
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/mailbox.png"), "d3_na_mailbox_%s" % tag)
				&"square":
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/newspaper_box.png"), "d3_sq_press_newsbox_%s" % tag)
					assert_eq(pigeons.size(), 4 if is_city else 3, "d3_sq_pigeon_count_%s" % tag)
					assert_eq(tls.size(), 2 if is_city else 0, "d3_sq_tl_count_%s" % tag)
				&"club_campus":
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/road_barrier.png"), "d3_cc_barrier_%s" % tag)
					assert_true(tex_set.has("res://assets/sprites/props/town_modern/traffic_cone.png"), "d3_cc_cone_%s" % tag)
					assert_eq(tls.size(), 1 if is_city else 0, "d3_cc_tl_count_%s" % tag)
				&"waterfront":
					var wf_k: String = str(spec.get("waterfront_kind", ""))
					if wf_k in ["beach", "river", "marina"]:
						assert_eq(ducks.size(), 1, "d3_wf_duck_present_%s" % tag)
						var d0: Dictionary = ducks[0] as Dictionary
						assert_true(float(d0.get("max_x", 0.0)) > float(d0.get("min_x", 0.0)) + 20.0, "d3_wf_duck_swim_span_%s" % tag)
					else:
						assert_eq(ducks.size(), 0, "d3_wf_no_duck_%s" % tag)
					if wf_k == "neon_strip":
						assert_eq(tls.size(), 2, "d3_neon_strip_2_traffic_lights")
					else:
						assert_eq(tls.size(), 0, "d3_non_neon_wf_no_tl_%s" % tag)
					if wf_k == "river":
						assert_true(tex_set.has("res://assets/sprites/pixel16/nature/lilypad_flower.png"), "d3_river_lilypads")
					elif wf_k == "bazaar":
						assert_true(tex_set.has("res://assets/sprites/pixel16/market/crates_tarp.png"), "d3_bazaar_crates")

			# Tum kati proplar kapilari, spawn'lari, cikislari, cutscene noktalarini ve sivil rotalarini tikamaz!
			var buildings: Array = spec.get("buildings", []) as Array
			var spawns_d: Dictionary = spec.get("spawns", {}) as Dictionary
			var exits_a: Array = spec.get("exits", []) as Array
			var z_routes: Array = civ_routes.get(zid, []) as Array

			for se in solid_entries:
				var sp_pos: Vector2 = se["pos"] as Vector2
				var sp_name: String = str(se["name"])
				var half_r: float = maxf((se["cs"] as Vector2).x, (se["cs"] as Vector2).y) * 0.5
				# Yeni Dalga 3 proplari icin kapi/spawn/rota guvenligi kontrolu (mevcut eski taksi/phone/crates haric)
				if sp_name in ["taxi_right.png", "phone_booth.png", "shop_crates.png", "harbor_crates.png", "dumpster.png", "bike_rack.png", "for_sale_sign.png"]:
					continue
				if sp_name == "newspaper_box.png" and sp_pos.distance_to(Vector2(-144.0, -8.0)) < 2.0:
					continue
				for bd_v in buildings:
					var bd: Dictionary = bd_v as Dictionary
					var dpos: Vector2 = bd["door_pos"] as Vector2
					assert_true(sp_pos.distance_to(dpos) >= 18.0, "d3_clear_door_%s_%s" % [tag, sp_name])
				for sk in spawns_d.keys():
					var spos: Vector2 = spawns_d[sk] as Vector2
					assert_true(sp_pos.distance_to(spos) >= 16.0, "d3_clear_spawn_%s_%s" % [tag, sp_name])
				for ex_v in exits_a:
					var er: Rect2 = (ex_v as Dictionary)["rect"] as Rect2
					assert_true(not er.has_point(sp_pos), "d3_clear_exit_%s_%s" % [tag, sp_name])
				for r_v in z_routes:
					var seg: Array = r_v as Array
					var d_seg: float = _dist_point_to_segment(sp_pos, seg[0] as Vector2, seg[1] as Vector2)
					assert_true(d_seg >= 11.0 + minf(half_r * 0.25, 3.0), "d3_clear_civ_route_%s_%s_d%.1f" % [tag, sp_name, d_seg])
				if zid == &"waterfront":
					for wp in wf_protected_pts:
						assert_true(sp_pos.distance_to(wp) >= 16.0, "d3_clear_wf_anchor_%s_%s" % [tag, sp_name])

	# 24c. Canli sahne testi 1: Kasaba Meydani (guvercin surusu urkme & donus + serce korunumu)
	var town_scene: PackedScene = load("res://scenes/world/starter_town.tscn") as PackedScene
	assert_true(town_scene != null, "d3_starter_town_scene_loaded")
	if town_scene != null:
		gs.set("current_map_id", "town_coastal")
		gs.set("current_zone_id", &"square")
		gs.set("current_time_minutes", 12 * 60)
		var st_town: Node = town_scene.instantiate()
		root.add_child(st_town)
		await process_frame
		await process_frame
		var pg_arr: Array = st_town.get("_ambient_pigeons") as Array
		var ani_arr: Array = st_town.get("_spawned_animals") as Array
		var tl_town: Array = st_town.get("_traffic_lights") as Array
		assert_eq(pg_arr.size(), 3, "d3_live_town_square_3_pigeons")
		assert_eq(ani_arr.size(), 1, "d3_live_town_square_sparrow_preserved")
		assert_eq(tl_town.size(), 0, "d3_live_town_square_no_tl")
		# Oyuncuyu ilk guvercinin yanina cek -> flight durumuna gecmeli
		var pl_node: Node2D = st_town.get("player") as Node2D
		var p0: Dictionary = pg_arr[0] as Dictionary
		var p0_root: Node2D = p0["root"] as Node2D
		pl_node.global_position = p0_root.global_position + Vector2(6.0, 0.0)
		tzs_script.call("update_living_props", st_town, 0.12)
		assert_eq(str(p0["state"]), "flight", "d3_pigeon_startles_into_flight")
		assert_true(float(p0["alt"]) > 0.0, "d3_pigeon_rises_altitude")
		# Oyuncu uzaklasinca ve sure gecince geri donmeli
		pl_node.global_position = Vector2(180.0, 20.0)
		for _step in range(80):
			tzs_script.call("update_living_props", st_town, 0.1)
		assert_true(str(p0["state"]) != "flight" and float(p0["alt"]) <= 0.1, "d3_pigeon_lands_back_home")
		st_town.queue_free()
		await process_frame
		await process_frame

		# 24d. Canli sahne testi 2: Kasaba Sahili (Meins ordek yuzme + yon cevirme)
		gs.set("current_map_id", "town_coastal")
		gs.set("current_zone_id", &"waterfront")
		gs.set("current_time_minutes", 12 * 60)
		var st_beach: Node = town_scene.instantiate()
		root.add_child(st_beach)
		await process_frame
		await process_frame
		var ducks_b: Array = st_beach.get("_water_ducks") as Array
		assert_eq(ducks_b.size(), 1, "d3_live_beach_1_duck")
		if not ducks_b.is_empty():
			var dk: Dictionary = ducks_b[0] as Dictionary
			var d_root: Node2D = dk["root"] as Node2D
			var start_x: float = d_root.position.x
			for _di in range(15):
				tzs_script.call("update_living_props", st_beach, 0.1)
			assert_true(absf(d_root.position.x - start_x) > 4.0, "d3_live_beach_duck_swims")
			assert_true(d_root.position.x >= float(dk["min_x"]) - 0.1 and d_root.position.x <= float(dk["max_x"]) + 0.1, "d3_live_beach_duck_stays_in_bounds")
		st_beach.queue_free()
		await process_frame
		await process_frame

		# 24e. Canli sahne testi 3: Sehir Meydani gunduz vs gece (trafik isigi + gece halo + 4 guvercin)
		gs.set("current_map_id", "city_metropolis")
		gs.set("current_zone_id", &"square")
		gs.set("current_time_minutes", 12 * 60)
		var st_city: Node = town_scene.instantiate()
		root.add_child(st_city)
		await process_frame
		await process_frame
		var tl_city: Array = st_city.get("_traffic_lights") as Array
		var pg_city: Array = st_city.get("_ambient_pigeons") as Array
		assert_eq(tl_city.size(), 2, "d3_live_city_square_2_traffic_lights")
		assert_eq(pg_city.size(), 4, "d3_live_city_square_4_pigeons")
		var tl0: Dictionary = tl_city[0] as Dictionary
		var tl0_halo: Sprite2D = tl0["halo"] as Sprite2D
		var tl0_light: PointLight2D = tl0["light"] as PointLight2D
		assert_true(tl0_halo != null and not tl0_halo.visible, "d3_city_tl_halo_hidden_daytime")
		assert_true(tl0_light != null and not tl0_light.enabled, "d3_city_tl_light_disabled_daytime")
		# Gece 21:00 -> halo ve PointLight2D gorunur + faz degisimiyle renk degisir
		gs.set("current_time_minutes", 21 * 60)
		st_city.call("_sync_daylight_color")
		assert_true(tl0_halo.visible, "d3_city_tl_halo_visible_night")
		assert_true(tl0_light.enabled, "d3_city_tl_light_enabled_night")
		var idx_before: int = int(tl0["last_idx"])
		tzs_script.call("update_living_props", st_city, 4.6)
		assert_true(int(tl0["last_idx"]) != idx_before, "d3_city_tl_cycles_frame")
		st_city.queue_free()
		await process_frame
		await process_frame

	gs.set("current_map_id", "town_coastal")
	gs.set("current_zone_id", &"residential")
	gs.set("current_time_minutes", 8 * 60)
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 25. Faz 2.3 — "Mucize Iksir" (sq_mucize_iksir_01) Ikili-Ozellik, Graf, Ekonomi & 4 Son Testi
# ---------------------------------------------------------------------------
func test_phase2_quest_mucize_iksir() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var qd: Node = root.get_node_or_null("QuestDirector")
	var cd: Node = root.get_node_or_null("CutsceneDirector")
	assert_true(gs != null and udb != null and qd != null and cd != null, "mi_autoloads_present")
	if gs == null or udb == null or qd == null or cd == null:
		return true

	gs.set("suppress_disk_save", true)

	# 25a. JSON yukleme, ikili-ozellik kaydi, konuk aktar gorunumu ve graf butunlugu
	var q_defs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(q_defs.has("sq_mucize_iksir_01"), "mi_quest_loaded_in_director")
	if not q_defs.has("sq_mucize_iksir_01"):
		gs.set("suppress_disk_save", false)
		return true

	var qd_def: Dictionary = q_defs["sq_mucize_iksir_01"] as Dictionary
	var bindings: Array = udb.call("get_dual_trait_quest_bindings") as Array
	var mi_binding_found: bool = false
	for b_v in bindings:
		if b_v is Dictionary and str((b_v as Dictionary).get("quest_id", "")) == "sq_mucize_iksir_01":
			var bd: Dictionary = b_v as Dictionary
			mi_binding_found = str(bd.get("role", "")) == "agent" and (bd.get("required_tags_all", []) as Array).size() == 2
	assert_true(mi_binding_found, "mi_registered_in_universe_db_dual_trait_bindings")

	var herb_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_mucize_iksir_01", "herbalist") as CharacterAppearance
	assert_true(herb_app != null and herb_app.outfit_style == &"coach", "mi_herbalist_appearance_resolved")

	# Sahne marker dogrulamasi (bistro_cafe, gol_cafe, locker_room)
	var bistro_markers: Dictionary = {}
	var bistro_sc: PackedScene = load("res://scenes/world/interiors/bistro_cafe.tscn") as PackedScene
	if bistro_sc != null:
		var b_inst: Node = bistro_sc.instantiate()
		var bm_root: Node = b_inst.get_node_or_null("Markers")
		if bm_root != null:
			for c in bm_root.get_children():
				bistro_markers[c.name] = true
		b_inst.free()
	var gol_markers: Dictionary = {}
	var gol_sc: PackedScene = load("res://scenes/world/interiors/gol_cafe.tscn") as PackedScene
	if gol_sc != null:
		var g_inst: Node = gol_sc.instantiate()
		var gm_root: Node = g_inst.get_node_or_null("Markers")
		if gm_root != null:
			for c in gm_root.get_children():
				gol_markers[c.name] = true
		g_inst.free()
	var locker_markers: Dictionary = {
		"center": true, "by_player_corner": true, "by_capt_walk_in": true, "locker_vet": true,
		"by_chair_start": true, "locker_door": true, "by_cam_corner": true, "by_cam_center": true,
		"by_chair_talk": true, "locker_baba": true, "by_capt_cheer": true, "by_chair_exit": true
	}

	var nodes_map: Dictionary = qd_def.get("nodes", {}) as Dictionary
	var ev_map: Dictionary = qd_def.get("scheduled_events", {}) as Dictionary
	assert_true(nodes_map.has(str(qd_def.get("start_node", ""))), "mi_start_node_exists")
	var spoiler_tokens: PackedStringArray = PackedStringArray(["+160", "+150", "-45", "Stamina", "Samimiyet", "Hoca Uyumu"])
	for nid_v in nodes_map.keys():
		var nid: String = str(nid_v)
		var nd: Dictionary = nodes_map[nid_v] as Dictionary
		var loc: String = str(nd.get("location", ""))
		var eff: Dictionary = nd.get("effects", {}) as Dictionary
		var choices: Array = nd.get("choices", []) as Array
		var has_exit: bool = bool(nd.get("is_ending", false)) or not choices.is_empty() or nd.get("next", null) != null or eff.has("unlock_trigger")
		assert_true(has_exit, "mi_node_not_dead_end:%s" % nid)

		# Ekonomi enflasyon koruma: tekil nakit odulu 1+0 haftalik kirayi (180 TL) asmaz
		if eff.has("cash_delta"):
			assert_true(int(eff["cash_delta"]) <= 180, "mi_node_cash_below_rent:%s:%d" % [nid, int(eff["cash_delta"])])
		if eff.has("unlock_trigger") and eff["unlock_trigger"] is Dictionary:
			var ut_nid: String = str((eff["unlock_trigger"] as Dictionary).get("node_id", ""))
			assert_true(nodes_map.has(ut_nid), "mi_unlock_target_exists:%s->%s" % [nid, ut_nid])
		if eff.has("schedule_event") and eff["schedule_event"] is Dictionary:
			var se_id: String = str((eff["schedule_event"] as Dictionary).get("event_id", ""))
			assert_true(ev_map.has(se_id), "mi_sched_event_exists:%s->%s" % [nid, se_id])
		if eff.has("schedule_events") and eff["schedule_events"] is Array:
			for sev_v in (eff["schedule_events"] as Array):
				if sev_v is Dictionary:
					var sev_id: String = str((sev_v as Dictionary).get("event_id", ""))
					assert_true(ev_map.has(sev_id), "mi_sched_events_exists:%s->%s" % [nid, sev_id])

		for ch_v in choices:
			if ch_v is Dictionary:
				var ch_d: Dictionary = ch_v as Dictionary
				var ch_next: String = str(ch_d.get("next", ""))
				assert_true(nodes_map.has(ch_next), "mi_choice_target_exists:%s->%s" % [nid, ch_next])
				var ch_lbl: String = str(ch_d.get("label", ""))
				for tok in spoiler_tokens:
					assert_true(not ch_lbl.contains(tok), "mi_choice_no_stat_spoiler:%s:%s" % [nid, tok])
				var ch_eff: Dictionary = ch_d.get("effects", {}) as Dictionary
				if ch_eff.has("cash_delta"):
					assert_true(int(ch_eff["cash_delta"]) <= 180, "mi_choice_cash_below_rent:%s:%d" % [nid, int(ch_eff["cash_delta"])])
				if ch_eff.has("schedule_event") and ch_eff["schedule_event"] is Dictionary:
					var cse_id: String = str((ch_eff["schedule_event"] as Dictionary).get("event_id", ""))
					assert_true(ev_map.has(cse_id), "mi_choice_sched_event_exists:%s->%s" % [nid, cse_id])

		var valid_m: Dictionary = bistro_markers if loc == "bistro_cafe" else (gol_markers if loc == "cafe_interior" else locker_markers)
		for st_v in (nd.get("sequence", []) as Array):
			if st_v is Dictionary:
				var st: Dictionary = st_v as Dictionary
				var op: String = str(st.get("op", ""))
				if op in ["place", "spawn"] and st.has("at"):
					assert_true(valid_m.has(str(st["at"])), "mi_marker_exists:%s:%s" % [nid, str(st["at"])])
				elif op in ["walk", "run", "camera"] and st.has("to"):
					assert_true(valid_m.has(str(st["to"])), "mi_marker_to_exists:%s:%s" % [nid, str(st["to"])])

	# 25b. Etiket kapisi & Hafta 3 tetikleme + Dal C (Reddet + 4 gun sonra Rakip Forvet PC Haberi)
	gs.call("start_new_career", "Mucize C", FootballerStats.Position.ST)
	qd.call("reset_all")
	var ag_c: NPCProfile = udb.call("find_npc_by_id", &"agent_main") as NPCProfile
	ag_c.temperament = &"calm"
	ag_c.interest = &"cars"
	gs.set("weeks_at_club", 3)
	gs.set("total_days", 15)
	gs.set("last_quest_started_day", -10)
	assert_eq(bool(qd.call("has_available_trigger_at", "bistro_cafe")), false, "mi_does_not_trigger_without_traits")

	ag_c.temperament = &"cheerful"
	ag_c.interest = &"money"
	gs.set("weeks_at_club", 2)
	assert_eq(bool(qd.call("has_available_trigger_at", "bistro_cafe")), false, "mi_does_not_trigger_week_2")
	gs.set("weeks_at_club", 3)
	assert_eq(bool(qd.call("has_available_trigger_at", "bistro_cafe")), true, "mi_triggers_week_3_at_bistro")

	var pkt_c1: Dictionary = qd.call("check_location_trigger", "bistro_cafe", false) as Dictionary
	assert_eq(str(pkt_c1.get("quest_id", "")), "sq_mucize_iksir_01", "mi_c_starts_correct_quest")
	assert_eq(str(pkt_c1.get("node_id", "")), "act1_bistro_pitch", "mi_c_starts_at_act1")
	var c1_choices: Array = pkt_c1.get("choices", []) as Array
	assert_eq(c1_choices.size(), 3, "mi_act1_has_3_choices")
	var ag_aff_before: float = ag_c.affection
	var mt_before: float = float(gs.get("manager_trust"))
	var ch_refuse: Dictionary = c1_choices[2] as Dictionary
	qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", ch_refuse.get("effects", {}))
	assert_true(ag_c.affection < ag_aff_before, "mi_c_lowers_agent_affection")
	assert_true(float(gs.get("manager_trust")) > mt_before, "mi_c_raises_manager_trust")
	assert_true(bool(gs.call("has_flag", "mi_refused")), "mi_c_sets_refused_flag")
	var pkt_c_end: Dictionary = qd.call("get_next_node_packet", "sq_mucize_iksir_01", str(ch_refuse.get("next", ""))) as Dictionary
	assert_eq(bool(pkt_c_end.get("is_ending", false)), true, "mi_c_refuse_is_ending")
	qd.call("mark_quest_finished", "sq_mucize_iksir_01")
	# 4 gun sonra rakip forvet PC haberi dusmeli
	qd.call("_on_day_advanced", 19, 3, 5)
	var news_c: Array = gs.get("pc_news") as Array
	var found_rival_news: bool = false
	for nv in news_c:
		if nv is Dictionary and str((nv as Dictionary).get("headline", "")).contains("Kudret Ozu") and str((nv as Dictionary).get("text", "")).contains("Damat Ozel"):
			found_rival_news = true
	assert_true(found_rival_news, "mi_c_delivers_rival_damat_news_after_4_days")

	# 25c. Dal B (Suyla Degistir -> +160 TL, 0 stamina kaybi -> 10 gun sonra sizinti -140 TL & cirak mesaji)
	gs.call("start_new_career", "Mucize B", FootballerStats.Position.ST)
	qd.call("reset_all")
	var ag_b: NPCProfile = udb.call("find_npc_by_id", &"agent_main") as NPCProfile
	ag_b.temperament = &"cheerful"
	ag_b.interest = &"money"
	gs.set("weeks_at_club", 3)
	gs.set("total_days", 15)
	gs.set("last_quest_started_day", -10)
	var pkt_b1: Dictionary = qd.call("check_location_trigger", "bistro_cafe", false) as Dictionary
	var ch_swap: Dictionary = (pkt_b1.get("choices", []) as Array)[1] as Dictionary
	qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", ch_swap.get("effects", {}))
	var pkt_b1_ack: Dictionary = qd.call("get_next_node_packet", "sq_mucize_iksir_01", str(ch_swap.get("next", ""))) as Dictionary
	qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", pkt_b1_ack.get("effects", {}))
	gs.set("total_days", 16)
	var pkt_b2: Dictionary = qd.call("check_location_trigger", "locker_room_pre_match", false) as Dictionary
	assert_eq(str(pkt_b2.get("node_id", "")), "act2b_water_swap", "mi_b_triggers_water_swap_pre_match")
	assert_eq(bool(pkt_b2.get("is_ending", false)), true, "mi_b_water_swap_is_ending")
	var cash_b_before: int = int(gs.get("cash"))
	var stam_b_before: float = float(gs.get("current_stamina"))
	var fan_b_before: float = float(gs.get("fan_reputation"))
	qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", pkt_b2.get("effects", {}))
	assert_eq(int(gs.get("cash")), cash_b_before + 160, "mi_b_pays_160_cash")
	assert_eq(float(gs.get("current_stamina")), stam_b_before, "mi_b_preserves_stamina")
	# 10 gun sonra sizinti (-140 TL, Taraftar -15) + cirak Damat Ozel mesaji
	qd.call("_on_day_advanced", 26, 4, 5)
	assert_eq(int(gs.get("cash")), cash_b_before + 20, "mi_b_leak_deducts_140_after_10_days")
	assert_true(float(gs.get("fan_reputation")) < fan_b_before, "mi_b_leak_drops_fan_rep")
	var found_cirak_msg: bool = false
	for mv in (gs.get("pc_messages") as Array):
		if mv is Dictionary and str((mv as Dictionary).get("sender", "")) == "Aktar Ciragi" and str((mv as Dictionary).get("text", "")).contains("Damat Ozel"):
			found_cirak_msg = true
	assert_true(found_cirak_msg, "mi_b_delivers_apprentice_damat_secret_message")

	# 25d. Dal A -> Perde 2A (+160 TL, -45 Stamina) -> Perde 3 (Damat Ozel surprizi) -> 3A & 3B sonlari
	for branch_idx in range(2):
		gs.call("start_new_career", "Mucize A%d" % branch_idx, FootballerStats.Position.CAM)
		qd.call("reset_all")
		var ag_a: NPCProfile = udb.call("find_npc_by_id", &"agent_main") as NPCProfile
		ag_a.temperament = &"cheerful"
		ag_a.interest = &"money"
		gs.set("weeks_at_club", 3)
		gs.set("total_days", 15)
		gs.set("last_quest_started_day", -10)
		var pkt_a1: Dictionary = qd.call("check_location_trigger", "bistro_cafe", false) as Dictionary
		var ch_drink: Dictionary = (pkt_a1.get("choices", []) as Array)[0] as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", ch_drink.get("effects", {}))
		var pkt_a1_ack: Dictionary = qd.call("get_next_node_packet", "sq_mucize_iksir_01", str(ch_drink.get("next", ""))) as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", pkt_a1_ack.get("effects", {}))

		# Perde 2A: Soyunma odasi tunelinde icis -> +160 TL, -45 stamina, #KudretOzu postu
		gs.set("total_days", 16)
		var pkt_a2: Dictionary = qd.call("check_location_trigger", "locker_room_pre_match", false) as Dictionary
		assert_eq(str(pkt_a2.get("node_id", "")), "act2a_tunnel_shoot", "mi_a%d_triggers_act2a" % branch_idx)
		var c2_before: int = int(gs.get("cash"))
		var s2_before: float = float(gs.get("current_stamina"))
		qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", pkt_a2.get("effects", {}))
		assert_eq(int(gs.get("cash")), c2_before + 160, "mi_a%d_act2_pays_160" % branch_idx)
		assert_eq(float(gs.get("current_stamina")), maxf(s2_before - 45.0, 0.0), "mi_a%d_act2_drains_45_stamina" % branch_idx)
		assert_true(bool(gs.call("has_flag", "mi_drank_real")), "mi_a%d_sets_drank_real" % branch_idx)

		# Perde 3: Ertesi gun Gol Kafe'de Damat Ozel ifsa sahnesi!
		gs.set("total_days", 17)
		var pkt_a3: Dictionary = qd.call("check_location_trigger", "cafe_interior", false) as Dictionary
		assert_eq(str(pkt_a3.get("node_id", "")), "act3_cafe_reveal", "mi_a%d_triggers_act3_at_gol_cafe" % branch_idx)
		var a3_choices: Array = pkt_a3.get("choices", []) as Array
		assert_eq(a3_choices.size(), 2, "mi_a%d_act3_has_2_choices" % branch_idx)
		var picked: Dictionary = a3_choices[branch_idx] as Dictionary
		var c3_before: int = int(gs.get("cash"))
		var bar_before: float = (udb.call("find_npc_by_id", &"barista_main") as NPCProfile).affection
		qd.call("apply_node_or_choice_effects", "sq_mucize_iksir_01", picked.get("effects", {}))
		var pkt_end: Dictionary = qd.call("get_next_node_packet", "sq_mucize_iksir_01", str(picked.get("next", ""))) as Dictionary
		assert_eq(bool(pkt_end.get("is_ending", false)), true, "mi_a%d_ending_marked_true" % branch_idx)
		if branch_idx == 0:
			assert_eq(int(gs.get("cash")), c3_before + 150, "mi_a0_double_down_pays_150")
			assert_true(bool(gs.call("has_flag", "mi_ended_viral_king")), "mi_a0_sets_viral_king_flag")
		else:
			assert_eq(int(gs.get("cash")), c3_before, "mi_a1_walk_away_no_extra_cash")
			assert_true((udb.call("find_npc_by_id", &"barista_main") as NPCProfile).affection > bar_before, "mi_a1_raises_barista_affection")
			assert_true(bool(gs.call("has_flag", "mi_ended_dignity")), "mi_a1_sets_dignity_flag")

	qd.call("reset_all")
	gs.set("suppress_disk_save", false)
	return true

# ---------------------------------------------------------------------------
# 26. Faz 2.3 — "Her Sey Iyilik Icin" (sq_her_sey_iyilik_icin_01) 5 Perde, Graf, Ekonomi & 5 Son Testi
# ---------------------------------------------------------------------------
func test_phase2_quest_her_sey_iyilik_icin() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var qd: Node = root.get_node_or_null("QuestDirector")
	var cd: Node = root.get_node_or_null("CutsceneDirector")
	assert_true(gs != null and udb != null and qd != null and cd != null, "hi_autoloads_present")
	if gs == null or udb == null or qd == null or cd == null:
		return true

	gs.set("suppress_disk_save", true)

	# 26a. JSON yukleme, ikili-ozellik kaydi ve konuk karakter gorunumleri
	var q_defs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(q_defs.has("sq_her_sey_iyilik_icin_01"), "hi_quest_loaded")
	if not q_defs.has("sq_her_sey_iyilik_icin_01"):
		gs.set("suppress_disk_save", false)
		return true

	var qd_def: Dictionary = q_defs["sq_her_sey_iyilik_icin_01"] as Dictionary
	var bindings: Array = udb.call("get_dual_trait_quest_bindings") as Array
	var hi_binding_ok: bool = false
	for b_v in bindings:
		if b_v is Dictionary and str((b_v as Dictionary).get("quest_id", "")) == "sq_her_sey_iyilik_icin_01":
			var bd: Dictionary = b_v as Dictionary
			hi_binding_ok = str(bd.get("role", "")) == "shopkeeper" and (bd.get("required_tags_all", []) as Array).size() == 2
	assert_true(hi_binding_ok, "hi_registered_in_dual_trait_bindings")

	var om_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_her_sey_iyilik_icin_01", "old_man") as CharacterAppearance
	var omg_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_her_sey_iyilik_icin_01", "old_man_groom") as CharacterAppearance
	var br_app: CharacterAppearance = cd.call("resolve_speaker_appearance", "sq_her_sey_iyilik_icin_01", "bride_aunty") as CharacterAppearance
	assert_true(om_app != null and om_app.outfit_style == &"coach", "hi_old_man_appearance_ok")
	assert_true(omg_app != null and omg_app.outfit_style == &"suit" and omg_app.skin_color_idx == om_app.skin_color_idx, "hi_old_man_groom_matches_face_and_suit")
	assert_true(br_app != null and br_app.is_female and br_app.outfit_style == &"smart", "hi_bride_aunty_appearance_ok")

	# 26b. Sahne markerlari, graf butunlugu, 180 TL kira alti ekonomi & stat spoiler yasagi
	var markers_by_loc: Dictionary = {}
	for pair in [
		["hospital", "res://scenes/world/interiors/hospital.tscn"],
		["corner_cafe", "res://scenes/world/interiors/corner_cafe.tscn"],
		["bistro_cafe", "res://scenes/world/interiors/bistro_cafe.tscn"]
	]:
		var m_set: Dictionary = {}
		var sc: PackedScene = load(pair[1]) as PackedScene
		if sc != null:
			var inst: Node = sc.instantiate()
			var mr: Node = inst.get_node_or_null("Markers")
			if mr != null:
				for ch in mr.get_children():
					m_set[ch.name] = true
			inst.free()
		markers_by_loc[pair[0]] = m_set
	markers_by_loc["training_ground_exit"] = {
		"uk_p_warm": true, "uk_eng1": true, "uk_eng2": true, "uk_pitch_cam": true,
		"by_capt_pitch": true, "by_coach_pitch": true
	}

	var nodes_map: Dictionary = qd_def.get("nodes", {}) as Dictionary
	var ev_map: Dictionary = qd_def.get("scheduled_events", {}) as Dictionary
	assert_true(nodes_map.has(str(qd_def.get("start_node", ""))), "hi_start_node_exists")
	var spoiler_tokens: PackedStringArray = PackedStringArray(["+140", "+80", "-80", "Stres", "Samimiyet", "Taraftar", "Medya"])
	for nid_v in nodes_map.keys():
		var nid: String = str(nid_v)
		var nd: Dictionary = nodes_map[nid_v] as Dictionary
		var loc: String = str(nd.get("location", ""))
		var eff: Dictionary = nd.get("effects", {}) as Dictionary
		var choices: Array = nd.get("choices", []) as Array
		var redirs: Array = nd.get("redirect_by_flag", []) as Array
		var has_exit: bool = bool(nd.get("is_ending", false)) or not choices.is_empty() or not redirs.is_empty() or nd.get("next", null) != null or eff.has("unlock_trigger")
		assert_true(has_exit, "hi_node_not_dead_end:%s" % nid)

		if eff.has("cash_delta"):
			assert_true(int(eff["cash_delta"]) <= 180, "hi_node_cash_below_rent:%s:%d" % [nid, int(eff["cash_delta"])])
		if eff.has("unlock_trigger") and eff["unlock_trigger"] is Dictionary:
			assert_true(nodes_map.has(str((eff["unlock_trigger"] as Dictionary).get("node_id", ""))), "hi_unlock_target_exists:%s" % nid)
		if eff.has("schedule_event") and eff["schedule_event"] is Dictionary:
			assert_true(ev_map.has(str((eff["schedule_event"] as Dictionary).get("event_id", ""))), "hi_sched_event_exists:%s" % nid)
		for rv in redirs:
			if rv is Dictionary:
				assert_true(nodes_map.has(str((rv as Dictionary).get("node_id", ""))), "hi_redirect_target_exists:%s" % nid)
		for ch_v in choices:
			if ch_v is Dictionary:
				var ch_d: Dictionary = ch_v as Dictionary
				assert_true(nodes_map.has(str(ch_d.get("next", ""))), "hi_choice_target_exists:%s" % nid)
				var ch_lbl: String = str(ch_d.get("label", ""))
				for tok in spoiler_tokens:
					assert_true(not ch_lbl.contains(tok), "hi_choice_no_spoiler:%s:%s" % [nid, tok])
				var ch_eff: Dictionary = ch_d.get("effects", {}) as Dictionary
				if ch_eff.has("cash_delta"):
					assert_true(int(ch_eff["cash_delta"]) <= 180, "hi_choice_cash_below_rent:%s:%d" % [nid, int(ch_eff["cash_delta"])])
				if ch_eff.has("schedule_event") and ch_eff["schedule_event"] is Dictionary:
					assert_true(ev_map.has(str((ch_eff["schedule_event"] as Dictionary).get("event_id", ""))), "hi_choice_sched_exists:%s" % nid)

		var valid_m: Dictionary = markers_by_loc.get(loc, {}) as Dictionary
		for st_v in (nd.get("sequence", []) as Array):
			if st_v is Dictionary:
				var st: Dictionary = st_v as Dictionary
				var op: String = str(st.get("op", ""))
				if op in ["place", "spawn"] and st.has("at"):
					assert_true(valid_m.has(str(st["at"])), "hi_marker_at_exists:%s:%s" % [nid, str(st["at"])])
				elif op in ["walk", "run", "camera"] and st.has("to"):
					assert_true(valid_m.has(str(st["to"])), "hi_marker_to_exists:%s:%s" % [nid, str(st["to"])])

	# 26c. Etiket & Hafta 4 kapisi + Dal 1C (Reddet -> 5 gun sonra #DumanliDugun sosyal postu)
	gs.call("start_new_career", "Iyilik Refuse", FootballerStats.Position.CAM)
	qd.call("reset_all")
	var sh_r: NPCProfile = udb.call("find_npc_by_id", &"shop_owner") as NPCProfile
	sh_r.temperament = &"calm"
	sh_r.interest = &"cars"
	gs.set("weeks_at_club", 4)
	gs.set("total_days", 22)
	gs.set("last_quest_started_day", -10)
	assert_eq(bool(qd.call("has_available_trigger_at", "hospital")), false, "hi_blocked_without_traits")

	sh_r.temperament = &"cheerful"
	sh_r.interest = &"family"
	gs.set("weeks_at_club", 3)
	assert_eq(bool(qd.call("has_available_trigger_at", "hospital")), false, "hi_blocked_week_3")
	gs.set("weeks_at_club", 4)
	assert_eq(bool(qd.call("has_available_trigger_at", "hospital")), true, "hi_ready_week_4_at_hospital")

	var pkt_r1: Dictionary = qd.call("check_location_trigger", "hospital", false) as Dictionary
	assert_eq(str(pkt_r1.get("quest_id", "")), "sq_her_sey_iyilik_icin_01", "hi_r_starts_quest")
	var ch_ref: Dictionary = (pkt_r1.get("choices", []) as Array)[2] as Dictionary
	var sh_aff_r: float = sh_r.affection
	qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", ch_ref.get("effects", {}))
	assert_true(sh_r.affection < sh_aff_r, "hi_r_drops_shopkeeper_affection")
	var pkt_r_end: Dictionary = qd.call("get_next_node_packet", "sq_her_sey_iyilik_icin_01", str(ch_ref.get("next", ""))) as Dictionary
	assert_eq(bool(pkt_r_end.get("is_ending", false)), true, "hi_r_is_ending")
	qd.call("_on_day_advanced", 27, 4, 6)
	var saw_ref_social: bool = false
	for spv in (gs.get("pc_social_posts") as Array):
		if spv is Dictionary and str((spv as Dictionary).get("tag", "")) == "#DumanliDugun":
			saw_ref_social = true
	assert_true(saw_ref_social, "hi_r_delivers_dumanli_dugun_social_after_5_days")

	# 26d. Tam 5 Perde — 4 yol: (1A->5A Sahit), (1A->5B 80 TL iade), (1B->5B 0 TL iade), (1B->5C +140 TL PR)
	var routes: Array[Dictionary] = [
		{ "name": "5A_witness", "act1_idx": 0, "act4_idx": 0 },
		{ "name": "5B_paid_refund", "act1_idx": 0, "act4_idx": 1 },
		{ "name": "5B_collect_refund", "act1_idx": 1, "act4_idx": 1 },
		{ "name": "5C_pr_sponsor", "act1_idx": 1, "act4_idx": 2 }
	]
	for rt in routes:
		var rname: String = str(rt["name"])
		var a1_idx: int = int(rt["act1_idx"])
		var a4_idx: int = int(rt["act4_idx"])
		gs.call("start_new_career", "Iyilik " + rname, FootballerStats.Position.ST)
		qd.call("reset_all")
		var sh: NPCProfile = udb.call("find_npc_by_id", &"shop_owner") as NPCProfile
		sh.temperament = &"cheerful"
		sh.interest = &"family"
		gs.set("weeks_at_club", 4)
		gs.set("total_days", 22)
		gs.set("last_quest_started_day", -10)

		var c_start: int = int(gs.get("cash"))
		var p1: Dictionary = qd.call("check_location_trigger", "hospital", false) as Dictionary
		var c1: Dictionary = (p1.get("choices", []) as Array)[a1_idx] as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", c1.get("effects", {}))
		var p1_ack: Dictionary = qd.call("get_next_node_packet", "sq_her_sey_iyilik_icin_01", str(c1.get("next", ""))) as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", p1_ack.get("effects", {}))
		assert_eq(int(gs.get("cash")), c_start - (80 if a1_idx == 0 else 0), "hi_%s_act1_cash" % rname)

		# Perde 2: Idman cikisi
		gs.set("total_days", 23)
		var p2: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
		assert_eq(str(p2.get("node_id", "")), "act2_locker_collection", "hi_%s_act2_node" % rname)
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", p2.get("effects", {}))

		# Perde 3: Kose Kahve teslimi + ertesi gun manset
		gs.set("total_days", 24)
		var p3: Dictionary = qd.call("check_location_trigger", "corner_cafe", false) as Dictionary
		assert_eq(str(p3.get("node_id", "")), "act3_cafe_handover", "hi_%s_act3_node" % rname)
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", p3.get("effects", {}))
		qd.call("_on_day_advanced", 25, 4, 4)
		var saw_angel: bool = false
		for nv in (gs.get("pc_news") as Array):
			if nv is Dictionary and str((nv as Dictionary).get("headline", "")).contains("MAHALLEDE MELEK"):
				saw_angel = true
		assert_true(saw_angel, "hi_%s_delivers_angel_headline" % rname)

		# Perde 4: Bistro ifsa
		gs.set("total_days", 26)
		var p4: Dictionary = qd.call("check_location_trigger", "bistro_cafe", false) as Dictionary
		assert_eq(str(p4.get("node_id", "")), "act4_bistro_reveal", "hi_%s_act4_node" % rname)
		var c4: Dictionary = (p4.get("choices", []) as Array)[a4_idx] as Dictionary
		var cash_before_a4: int = int(gs.get("cash"))
		var stress_before_a4: float = float(gs.get("stress"))
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", c4.get("effects", {}))
		var p_next: Dictionary = qd.call("get_next_node_packet", "sq_her_sey_iyilik_icin_01", str(c4.get("next", ""))) as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", p_next.get("effects", {}))

		if rname == "5A_witness":
			assert_eq(str(p_next.get("node_id", "")), "act4a_witness_promise", "hi_5a_promise_node")
			gs.set("total_days", 27)
			var p5a: Dictionary = qd.call("check_location_trigger", "corner_cafe", false) as Dictionary
			assert_eq(str(p5a.get("node_id", "")), "act5a_wedding_tea", "hi_5a_wedding_tea_node")
			assert_eq(bool(p5a.get("is_ending", false)), true, "hi_5a_is_ending")
			qd.call("apply_node_or_choice_effects", "sq_her_sey_iyilik_icin_01", p5a.get("effects", {}))
			assert_true(float(gs.get("stress")) < stress_before_a4, "hi_5a_lowers_stress")
			assert_true(bool(gs.call("has_flag", "hi_ended_wedding_witness")), "hi_5a_flag_set")
		elif rname == "5B_paid_refund":
			assert_eq(str(p_next.get("node_id", "")), "act5b_refund_with_cash", "hi_5b_paid_routes_to_cash_refund")
			assert_eq(bool(p_next.get("is_ending", false)), true, "hi_5b_paid_is_ending")
			assert_eq(int(gs.get("cash")), cash_before_a4 + 80, "hi_5b_paid_refunds_exact_80")
		elif rname == "5B_collect_refund":
			assert_eq(str(p_next.get("node_id", "")), "act5b_refund_team_only", "hi_5b_collect_routes_to_zero_refund")
			assert_eq(bool(p_next.get("is_ending", false)), true, "hi_5b_collect_is_ending")
			assert_eq(int(gs.get("cash")), cash_before_a4, "hi_5b_collect_zero_personal_profit")
		elif rname == "5C_pr_sponsor":
			assert_eq(str(p_next.get("node_id", "")), "act5c_pr_show", "hi_5c_pr_node")
			assert_eq(bool(p_next.get("is_ending", false)), true, "hi_5c_is_ending")
			assert_eq(int(gs.get("cash")), cash_before_a4 + 140, "hi_5c_pays_140_below_rent")
			assert_true(bool(gs.call("has_flag", "hi_ended_pr_sponsor")), "hi_5c_flag_set")

	qd.call("reset_all")
	gs.set("suppress_disk_save", false)
	return true

# ==============================================================================
# 25. Dalga 4 — UI, Mini-Oyunlar, Hava & VFX (Kulvar 2 / 4)
# ==============================================================================
func test_dalga4_ui_minigames_weather_vfx() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var sm: Node = root.get_node_or_null("SettingsManager")
	assert_true(gs != null and sm != null, "d4_autoloads_present")
	if gs == null or sm == null:
		return false

	gs.set("suppress_disk_save", true)
	gs.call("start_new_career", "DalgaDort", FootballerStats.Position.CAM)
	gs.set("cash", 1250)

	# 25a. Dis mekan HUD 8 kare animasyonlu hava ikonu (WeatherOverlay + StarterTown)
	var wx_cases: Array[Array] = [
		["clear", 8 * 60, "icon_sunrise.png"],
		["clear", 12 * 60, "icon_sunny.png"],
		["clear", 17 * 60, "icon_sunset.png"],
		["clear", 21 * 60, "icon_clear_night.png"],
		["rain", 12 * 60, "icon_rain.png"],
		["rain", 21 * 60, "icon_rainy_night.png"],
		["leaves", 13 * 60, "icon_windy.png"]
	]
	for wc in wx_cases:
		var p: String = WeatherOverlay.get_anim_icon_path_for(str(wc[0]), int(wc[1]))
		assert_true(p.contains("icons_anim/") and p.ends_with(str(wc[2])), "d4_wx_anim_path:%s_%d" % [str(wc[0]), int(wc[1])])
		assert_true(ResourceLoader.exists(p), "d4_wx_anim_exists:" + str(wc[2]))
		var tex: Texture2D = load(p) as Texture2D
		assert_true(tex != null and tex.get_width() == 256 and tex.get_height() == 32, "d4_wx_anim_256x32:" + str(wc[2]))

	var town_scene: PackedScene = load("res://scenes/world/starter_town.tscn") as PackedScene
	assert_true(town_scene != null, "d4_starter_town_loaded")
	if town_scene != null:
		gs.set("current_map_id", "town_coastal")
		gs.set("current_zone_id", &"square")
		gs.set("current_time_minutes", 12 * 60)
		var vp_t := SubViewport.new()
		vp_t.size = Vector2i(320, 180)
		root.add_child(vp_t)
		var st: Node = town_scene.instantiate()
		vp_t.add_child(st)
		await process_frame
		await process_frame
		var wx_ic: TextureRect = st.get("hud_weather_icon") as TextureRect
		assert_true(wx_ic != null and wx_ic.texture is AtlasTexture, "d4_hud_weather_uses_atlas_texture")
		assert_eq(int(st.get("_weather_icon_frames")), 8, "d4_hud_weather_has_8_frames")
		if wx_ic != null and wx_ic.texture is AtlasTexture:
			var at: AtlasTexture = wx_ic.texture as AtlasTexture
			assert_eq(at.region.size, Vector2(32.0, 32.0), "d4_hud_weather_frame_size_32x32")
			var x0: float = at.region.position.x
			st.call("_process", 0.35)
			assert_true(at.region.position.x != x0, "d4_hud_weather_advances_frame")
		vp_t.free()
		await process_frame

	# 25b. 21 Masasi: deger yazili cipler + dealer pulu + mekana gore masa/kart arkasi varyanti
	var cards_script: Script = load("res://scripts/minigames/cafe_cards_scene.gd") as Script
	assert_true(cards_script != null, "d4_cafe_cards_script_loaded")
	var theme_cases: Array[Array] = [
		[&"corner_cafe", "TR", "town_coastal", "town_kahve", "felt_green.png", "back_lattice_blue.png"],
		[&"corner_cafe", "UK", "town_coastal", "foreign_pub", "felt_red.png", "back_emblem_red.png"],
		[&"corner_cafe", "TR", "city_metropolis", "city_lounge", "felt_blue.png", "back_emblem_blue.png"],
		[&"nightclub", "TR", "city_metropolis", "nightclub_vip", "felt_charcoal.png", "back_emblem_purple.png"]
	]
	for tc in theme_cases:
		var th: Dictionary = cards_script.call("resolve_venue_theme", tc[0], str(tc[1]), str(tc[2])) as Dictionary
		assert_eq(str(th.get("theme_id", "")), str(tc[3]), "d4_cards_theme_id:" + str(tc[3]))
		assert_true(str(th.get("felt_path", "")).ends_with(str(tc[4])) and ResourceLoader.exists(str(th.get("felt_path", ""))), "d4_cards_felt_exists:" + str(tc[3]))
		assert_true(str(th.get("back_path", "")).ends_with(str(tc[5])) and ResourceLoader.exists(str(th.get("back_path", ""))), "d4_cards_back_exists:" + str(tc[3]))

	var chip_50: Array = cards_script.call("pick_value_chip_paths", 50, 2) as Array
	var chip_1500: Array = cards_script.call("pick_value_chip_paths", 1500, 3) as Array
	assert_true(chip_50.size() == 1 and str(chip_50[0]).ends_with("chip_value_50_orange.png"), "d4_chip_50_orange")
	assert_true(chip_1500.size() == 2 and str(chip_1500[0]).ends_with("chip_value_1K_yellow.png") and str(chip_1500[1]).ends_with("chip_value_500_purple.png"), "d4_chip_1500_1k_500")

	var cards_scene: PackedScene = load("res://scenes/minigames/cafe_cards_scene.tscn") as PackedScene
	assert_true(cards_scene != null, "d4_cafe_cards_scene_loaded")
	if cards_scene != null:
		gs.set("current_interior_id", &"corner_cafe")
		gs.set("current_country_code", "UK")
		gs.set("current_map_id", "town_coastal")
		var vp_c := SubViewport.new()
		vp_c.size = Vector2i(320, 180)
		root.add_child(vp_c)
		var cs_inst: Control = cards_scene.instantiate() as Control
		vp_c.add_child(cs_inst)
		await process_frame
		await process_frame
		var dealer_ic: TextureRect = cs_inst.find_child("DealerButtonIcon", true, false) as TextureRect
		var pot_box: HBoxContainer = cs_inst.find_child("PotChipsBox", true, false) as HBoxContainer
		var bank_box: HBoxContainer = cs_inst.find_child("BankrollChipsBox", true, false) as HBoxContainer
		var felt_node: TextureRect = cs_inst.get_node_or_null("FeltTile") as TextureRect
		assert_true(dealer_ic != null and dealer_ic.texture != null, "d4_cards_dealer_puck_present")
		assert_true(pot_box != null and pot_box.get_child_count() >= 1, "d4_cards_pot_chips_present")
		assert_true(bank_box != null and bank_box.get_child_count() >= 1, "d4_cards_bankroll_chips_present")
		assert_true(felt_node != null and felt_node.texture != null and felt_node.texture.resource_path.ends_with("felt_red.png"), "d4_cards_pub_red_felt_applied")
		cs_inst.call("_start_hand")
		await process_frame
		var screen_320 := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
		assert_true(screen_320.encloses(dealer_ic.get_global_rect()), "d4_cards_dealer_inside_320x180")
		assert_true(screen_320.encloses(pot_box.get_global_rect()), "d4_cards_pot_inside_320x180")
		vp_c.free()
		await process_frame
		gs.set("current_country_code", "TR")

	# 25c. Kartli Antrenman: nadirlik cerceveleri (epic/legendary + _plus) + kart FX
	var deck_script: Script = load("res://scripts/minigames/training_deck_scene.gd") as Script
	assert_true(deck_script != null, "d4_training_deck_script_loaded")
	var deck_json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/json/training_deck.json"))
	assert_true(deck_json is Dictionary, "d4_training_deck_json_parsed")
	var epic_count: int = 0
	var legendary_count: int = 0
	if deck_json is Dictionary:
		for c_v in ((deck_json as Dictionary).get("cards", []) as Array):
			if not (c_v is Dictionary):
				continue
			var card: Dictionary = c_v as Dictionary
			var rar: String = str(deck_script.call("resolve_card_rarity", card))
			if rar == "epic":
				epic_count += 1
			elif rar == "legendary":
				legendary_count += 1
			var fp_base: String = str(deck_script.call("resolve_card_frame_path", card, false))
			var fp_plus: String = str(deck_script.call("resolve_card_frame_path", card, true))
			assert_true(fp_base.contains("card_ui/frames/") and ResourceLoader.exists(fp_base), "d4_deck_frame_exists:" + str(card.get("id", "")))
			assert_true(fp_plus.contains("_plus.png") and ResourceLoader.exists(fp_plus), "d4_deck_frame_plus_exists:" + str(card.get("id", "")))
	assert_true(epic_count >= 3, "d4_deck_has_epic_cards:%d" % epic_count)
	assert_true(legendary_count >= 3, "d4_deck_has_legendary_cards:%d" % legendary_count)

	var deck_scene: PackedScene = load("res://scenes/minigames/training_deck_scene.tscn") as PackedScene
	if deck_scene != null:
		gs.set("training_deck_mode", &"team")
		var vp_d := SubViewport.new()
		vp_d.size = Vector2i(320, 180)
		root.add_child(vp_d)
		var td_inst: Control = deck_scene.instantiate() as Control
		vp_d.add_child(td_inst)
		await process_frame
		await process_frame
		await process_frame
		var fx_ov: TextureRect = td_inst.find_child("CardFxOverlay", true, false) as TextureRect
		var f_rect: TextureRect = td_inst.get("frame_card_rect") as TextureRect
		var c_panel: Control = td_inst.get("card_panel") as Control
		assert_true(fx_ov != null, "d4_deck_fx_overlay_exists")
		assert_true(f_rect != null and f_rect.texture != null and f_rect.texture.resource_path.contains("card_ui/frames/"), "d4_deck_uses_rarity_frame")
		td_inst.call("_play_card_fx", &"play", Color.WHITE)
		assert_true(fx_ov.visible and fx_ov.texture != null and fx_ov.texture.resource_path.contains("card_play_01.png"), "d4_deck_play_fx_activates")
		td_inst.call("_play_card_fx", &"exhaust", Color.WHITE)
		assert_true(fx_ov.visible and fx_ov.texture != null and fx_ov.texture.resource_path.contains("card_exhaust_01.png"), "d4_deck_exhaust_fx_activates")
		td_inst.call("_process", 0.50)
		assert_true(not fx_ov.visible, "d4_deck_fx_completes_cleanly")
		assert_true(Rect2(Vector2.ZERO, Vector2(320.0, 180.0)).encloses(c_panel.get_global_rect()), "d4_deck_panel_inside_320x180")
		vp_d.free()
		await process_frame

	# 25d. Harita / Gorev Gunlugu / Ayarlar basliklarina Cozy UI ikonlari (320x180 sifir tasma)
	var vp_ui := SubViewport.new()
	vp_ui.size = Vector2i(320, 180)
	root.add_child(vp_ui)
	var map_script: Script = load("res://scripts/ui/town_map_modal.gd") as Script
	var journal_script: Script = load("res://scripts/ui/quest_journal_modal.gd") as Script
	var map_m: Control = map_script.new() as Control
	var jrn_m: Control = journal_script.new() as Control
	vp_ui.add_child(map_m)
	vp_ui.add_child(jrn_m)
	map_m.call("open_map", &"square", Vector2.ZERO, &"")
	jrn_m.call("open_journal", &"daily")
	await process_frame
	await process_frame
	var map_ic: TextureRect = map_m.find_child("HeaderIcon", true, false) as TextureRect
	var jrn_ic: TextureRect = jrn_m.find_child("HeaderIcon", true, false) as TextureRect
	var map_card: Control = map_m.get("_card") as Control
	var jrn_card: Control = jrn_m.get("_card") as Control
	var scr320 := Rect2(Vector2.ZERO, Vector2(320.0, 180.0))
	assert_true(map_ic != null and map_ic.texture != null and map_ic.texture.resource_path.ends_with("ui_cozy/map.png"), "d4_map_cozy_icon")
	assert_true(jrn_ic != null and jrn_ic.texture != null and jrn_ic.texture.resource_path.ends_with("ui_cozy/journal.png"), "d4_journal_cozy_icon")
	assert_true(map_card != null and scr320.encloses(map_card.get_global_rect()), "d4_map_card_inside_320x180")
	assert_true(jrn_card != null and scr320.encloses(jrn_card.get_global_rect()), "d4_journal_card_inside_320x180")
	vp_ui.free()
	await process_frame

	sm.call("open_settings_only")
	await process_frame
	await process_frame
	var sm_bd: Control = sm.call("get_overlay_root") as Control
	var sm_card: Control = sm_bd.find_child("SettingsCard", true, false) as Control if sm_bd != null else null
	var sm_ic: TextureRect = sm_card.find_child("SettingsHeaderIcon", true, false) as TextureRect if sm_card != null else null
	var sm_snd_ic: TextureRect = sm_card.find_child("AudioHeaderIcon", true, false) as TextureRect if sm_card != null else null
	assert_true(sm_ic != null and sm_ic.texture != null and sm_ic.texture.resource_path.ends_with("ui_cozy/settings.png"), "d4_settings_cozy_icon")
	assert_true(sm_snd_ic != null and sm_snd_ic.texture != null and sm_snd_ic.texture.resource_path.ends_with("ui_cozy/sound.png"), "d4_settings_sound_cozy_icon")
	if sm_card != null:
		assert_true(scr320.encloses(sm_card.get_global_rect()), "d4_settings_card_inside_320x180")
		for bname in ["SettingsResetBtn", "SettingsBackBtn"]:
			var b_c: Control = sm_card.find_child(bname, true, false) as Control
			assert_true(b_c != null and scr320.encloses(b_c.get_global_rect()), "d4_settings_btn_inside_320x180:" + bname)
	sm.call("close_menu")

	# 25e. 2D Mac Pixel VFX: sut/gol/yagmur (shockwave/sparkle/splash)
	var md_script: Script = load("res://scripts/match/match_director.gd") as Script
	assert_true(md_script != null, "d4_match_director_script_loaded")
	var w_fire: String = str(md_script.call("pick_shot_vfx_path", &"shot", 0.85, 0.0, false))
	var w_volley: String = str(md_script.call("pick_shot_vfx_path", &"volley", 0.45, 0.0, false))
	var w_steel: String = str(md_script.call("pick_shot_vfx_path", &"shot", 0.55, 0.45, false))
	var w_sand: String = str(md_script.call("pick_shot_vfx_path", &"shot", 0.50, 0.0, false))
	assert_true(w_fire.ends_with("shockwave_fire.png") and ResourceLoader.exists(w_fire), "d4_vfx_power_shot_fire")
	assert_true(w_volley.ends_with("shockwave_fire.png"), "d4_vfx_volley_fire")
	assert_true(w_steel.ends_with("shockwave_steel.png") and ResourceLoader.exists(w_steel), "d4_vfx_curve_shot_steel")
	assert_true(w_sand.ends_with("shockwave_sand.png") and ResourceLoader.exists(w_sand), "d4_vfx_std_shot_sand")
	for vp_path in [
		"res://assets/sprites/vfx/sparkle_holy.png",
		"res://assets/sprites/vfx/sparkle_steel.png",
		"res://assets/sprites/vfx/splash_ice.png",
		"res://assets/sprites/vfx/splash_nature.png"
	]:
		assert_true(ResourceLoader.exists(vp_path), "d4_vfx_asset_exists:" + vp_path.get_file())

	var match_scene: PackedScene = load("res://scenes/match/match_prototype.tscn") as PackedScene
	assert_true(match_scene != null, "d4_match_scene_loaded")
	if match_scene != null:
		gs.call("add_flag", "match_tutorial_seen")
		var m_inst: Node = match_scene.instantiate()
		root.add_child(m_inst)
		await process_frame
		await process_frame
		m_inst.call("set_match_rainy", true)
		var ball_n: Node2D = m_inst.get("ball") as Node2D
		var pw: Node2D = m_inst.get("pitch_world") as Node2D
		assert_eq(bool(ball_n.get("is_wet_pitch")), true, "d4_match_rainy_sets_ball_wet")
		var vfx_before: int = 0
		for ch in pw.get_children():
			if ch is PixelVFX:
				vfx_before += 1
		# Islak zeminde top sut + sekme + gol VFX testi
		m_inst.call("_on_player_action_executed", &"shot", Vector2.RIGHT, 0.88, 0.40, null)
		ball_n.set("height_z", 0.5)
		ball_n.set("vel_z", -60.0)
		ball_n.call("_physics_process", 0.05)
		m_inst.set("current_state", 1)
		m_inst.set("_scenario_goal_scored", false)
		m_inst.set("_scenario_outcome_locked", false)
		m_inst.call("_on_goal_entered", ball_n, 0)
		var spawned_sheets: PackedStringArray = PackedStringArray()
		for ch in pw.get_children():
			if ch is PixelVFX:
				var spr: Sprite2D = ch.get("_sprite") as Sprite2D
				if spr != null and spr.texture != null:
					spawned_sheets.append(spr.texture.resource_path.get_file())
		assert_true(spawned_sheets.size() > vfx_before + 4, "d4_match_spawned_layered_vfx:%d" % spawned_sheets.size())
		assert_true("shockwave_fire.png" in spawned_sheets, "d4_match_vfx_has_shockwave_fire")
		assert_true("sparkle_steel.png" in spawned_sheets, "d4_match_vfx_has_sparkle_steel")
		assert_true("sparkle_holy.png" in spawned_sheets, "d4_match_vfx_has_sparkle_holy")
		assert_true("splash_ice.png" in spawned_sheets, "d4_match_vfx_has_splash_ice")
		assert_true("splash_nature.png" in spawned_sheets, "d4_match_vfx_has_splash_nature")
		m_inst.queue_free()
		await process_frame
		await process_frame

	Engine.time_scale = 1.0
	gs.set("suppress_disk_save", false)
	return true

# ==============================================================================
# 27. Faz 2.3 — Ikili-Ozellik Yan Hikaye #5: "Kayip Prim ve Spor Araba"
# ==============================================================================
func test_phase2_quest_kayip_prim_spor_araba() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var qd: Node = root.get_node_or_null("QuestDirector")
	var cd: Node = root.get_node_or_null("CutsceneDirector")
	assert_true(gs != null and udb != null and qd != null and cd != null, "kp_autoloads_present")
	if gs == null or udb == null or qd == null or cd == null:
		return false

	gs.set("suppress_disk_save", true)

	# 27a. JSON yukleme, dual-trait binding, marker, mood, ekonomi (<= 180 TL) & spoiler kontrolu
	var defs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(defs.has("sq_kayip_prim_spor_araba_01"), "kp_quest_json_loaded")
	var qd_def: Dictionary = defs.get("sq_kayip_prim_spor_araba_01", {}) as Dictionary
	var bindings: Array = udb.call("get_dual_trait_quest_bindings") as Array
	var found_binding: Dictionary = {}
	for b_v in bindings:
		if b_v is Dictionary and str((b_v as Dictionary).get("quest_id", "")) == "sq_kayip_prim_spor_araba_01":
			found_binding = b_v as Dictionary
			break
	assert_true(not found_binding.is_empty(), "kp_registered_in_dual_trait_bindings")
	assert_eq(str(found_binding.get("role", "")), "chairman", "kp_binding_role_chairman")
	assert_eq(str(found_binding.get("npc_id", "")), "chairman_main", "kp_binding_npc_id_chairman_main")

	var markers_by_loc: Dictionary = {}
	var club_sc: PackedScene = load("res://scenes/world/interiors/clubhouse.tscn") as PackedScene
	var club_m: Dictionary = {}
	if club_sc != null:
		var c_inst: Node = club_sc.instantiate()
		var cm_root: Node = c_inst.get_node_or_null("Markers")
		if cm_root != null:
			for ch in cm_root.get_children():
				club_m[ch.name] = true
		c_inst.free()
	markers_by_loc["clubhouse"] = club_m
	markers_by_loc["cafe_back_alley"] = {
		"alley_wife": true, "alley_entry": true, "alley_player": true,
		"alley_corner": true, "alley_far_away": true, "alley_stealth_peek": true,
		"alley_lover_spawn": true, "alley_lover": true, "alley_cam": true
	}
	markers_by_loc["training_ground_exit"] = {
		"uk_p_warm": true, "uk_eng1": true, "uk_eng2": true, "uk_eng3": true, "uk_eng4": true,
		"uk_pitch_cam": true, "by_chair_spot": true, "by_chair_exit": true,
		"by_capt_pitch": true, "by_coach_pitch": true, "train_mate_start": true
	}

	var valid_moods: Dictionary = {
		"mutlu": true, "neseli": true, "kizgin": true, "uzgun": true,
		"saskin": true, "dusunuyor": true, "sakin": true, "utangac": true,
		"yorgun": true, "ciddi": true, "soguk": true, "kibirli": true
	}
	var nodes_map: Dictionary = qd_def.get("nodes", {}) as Dictionary
	var ev_map: Dictionary = qd_def.get("scheduled_events", {}) as Dictionary
	assert_true(nodes_map.has(str(qd_def.get("start_node", ""))), "kp_start_node_exists")
	var spoiler_tokens: PackedStringArray = PackedStringArray(["+150", "+95", "-25", "-18", "Samimiyet", "Guven", "Medya", "Taraftar", "Stres"])
	for nid_v in nodes_map.keys():
		var nid: String = str(nid_v)
		var nd: Dictionary = nodes_map[nid_v] as Dictionary
		var loc: String = str(nd.get("location", ""))
		var eff: Dictionary = nd.get("effects", {}) as Dictionary
		var choices: Array = nd.get("choices", []) as Array
		var has_exit: bool = bool(nd.get("is_ending", false)) or not choices.is_empty() or nd.get("next", null) != null or eff.has("unlock_trigger")
		assert_true(has_exit, "kp_node_not_dead_end:%s" % nid)

		if eff.has("cash_delta"):
			assert_true(int(eff["cash_delta"]) <= 180, "kp_node_cash_below_rent:%s:%d" % [nid, int(eff["cash_delta"])])
		if eff.has("unlock_trigger") and eff["unlock_trigger"] is Dictionary:
			assert_true(nodes_map.has(str((eff["unlock_trigger"] as Dictionary).get("node_id", ""))), "kp_unlock_target_exists:%s" % nid)
		if eff.has("schedule_event") and eff["schedule_event"] is Dictionary:
			assert_true(ev_map.has(str((eff["schedule_event"] as Dictionary).get("event_id", ""))), "kp_sched_event_exists:%s" % nid)

		for ch_v in choices:
			if ch_v is Dictionary:
				var ch_d: Dictionary = ch_v as Dictionary
				assert_true(nodes_map.has(str(ch_d.get("next", ""))), "kp_choice_target_exists:%s" % nid)
				var ch_lbl: String = str(ch_d.get("label", ""))
				for tok in spoiler_tokens:
					assert_true(not ch_lbl.contains(tok), "kp_choice_no_spoiler:%s:%s" % [nid, tok])
				var ch_eff: Dictionary = ch_d.get("effects", {}) as Dictionary
				if ch_eff.has("cash_delta"):
					assert_true(int(ch_eff["cash_delta"]) <= 180, "kp_choice_cash_below_rent:%s:%d" % [nid, int(ch_eff["cash_delta"])])
				if ch_eff.has("unlock_trigger") and ch_eff["unlock_trigger"] is Dictionary:
					assert_true(nodes_map.has(str((ch_eff["unlock_trigger"] as Dictionary).get("node_id", ""))), "kp_choice_unlock_target:%s" % nid)
				if ch_eff.has("schedule_event") and ch_eff["schedule_event"] is Dictionary:
					assert_true(ev_map.has(str((ch_eff["schedule_event"] as Dictionary).get("event_id", ""))), "kp_choice_sched_exists:%s" % nid)

		var valid_m: Dictionary = markers_by_loc.get(loc, {}) as Dictionary
		for st_v in (nd.get("sequence", []) as Array):
			if st_v is Dictionary:
				var st: Dictionary = st_v as Dictionary
				var op: String = str(st.get("op", ""))
				if op in ["place", "spawn", "spawn_prop"] and st.has("at"):
					assert_true(valid_m.has(str(st["at"])), "kp_marker_at_exists:%s:%s" % [nid, str(st["at"])])
				elif op in ["walk", "run", "camera"] and st.has("to"):
					assert_true(valid_m.has(str(st["to"])), "kp_marker_to_exists:%s:%s" % [nid, str(st["to"])])
				if op == "spawn_prop":
					assert_true(ResourceLoader.exists(str(st.get("tex", ""))), "kp_prop_tex_exists:%s" % str(st.get("tex", "")))
				if op == "say":
					var m_str: String = str(st.get("mood", ""))
					assert_true(valid_moods.has(m_str), "kp_valid_mood:%s:%s" % [nid, m_str])

	# 27b. CutsceneDirector gecici prop spawn & otomatik temizlik dogrulamasi
	var tmp_root := Node2D.new()
	root.add_child(tmp_root)
	cd.set("_active_ctx", { "actors_root": tmp_root, "anchors": { "alley_lover": Vector2(-228.0, -36.0) } })
	cd.call("_spawn_cutscene_prop", {
		"id": "sports_car",
		"tex": "res://assets/sprites/props/car_red_right.png",
		"at": "alley_lover",
		"offset": [6.0, -10.0]
	})
	var active_p: Dictionary = cd.get("_active_props") as Dictionary
	assert_true(active_p.has("sports_car"), "kp_cutscene_prop_spawned")
	assert_eq(tmp_root.get_child_count(), 1, "kp_cutscene_prop_added_to_root")
	cd.call("_clear_active_props")
	await process_frame
	assert_eq((cd.get("_active_props") as Dictionary).size(), 0, "kp_cutscene_prop_cleared")
	assert_eq(tmp_root.get_child_count(), 0, "kp_cutscene_prop_freed_cleanly")
	cd.set("_active_ctx", {})
	tmp_root.queue_free()
	await process_frame

	# 27c. UniverseDB primary_cat (Spor Arabalar · Makyavelist) + kayit/yukleme geriye uyumluluk
	gs.call("start_new_career", "Prim Badge", FootballerStats.Position.CAM)
	var single_bind: Array[Dictionary] = [found_binding]
	udb.call("ensure_guaranteed_dual_trait_coverage", null, single_bind)
	var ch_b: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
	assert_true(ch_b != null, "kp_chairman_exists")
	assert_eq(ch_b.interest, &"cars", "kp_chairman_gets_cars")
	assert_eq(ch_b.philosophy, &"machiavellian", "kp_chairman_gets_machiavellian")
	var b0: Dictionary = udb.call("get_npc_trait_badge_info", ch_b) as Dictionary
	assert_eq(str(b0.get("primary_category", "")), "interest", "kp_badge_primary_is_interest")
	assert_eq(str(b0.get("secondary_category", "")), "philosophy", "kp_badge_secondary_is_philosophy")
	assert_eq(str(b0.get("summary_text", "")), "??? · ???", "kp_badge_stage0_masked")
	udb.call("record_npc_interaction", &"chairman_main", 1)
	var b1: Dictionary = udb.call("get_npc_trait_badge_info", ch_b) as Dictionary
	assert_eq(str(b1.get("summary_text", "")), "Spor Arabalar · ???", "kp_badge_stage1_cars")
	udb.call("record_npc_interaction", &"chairman_main", 1)
	var b2: Dictionary = udb.call("get_npc_trait_badge_info", ch_b) as Dictionary
	assert_eq(str(b2.get("summary_text", "")), "Spor Arabalar · Makyavelist", "kp_badge_stage2_cars_machiavellian")

	var saved_udb: Dictionary = udb.call("to_save_dict") as Dictionary
	udb.call("from_save_dict", saved_udb, "TR")
	var ch_b_restored: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
	var b2_restored: Dictionary = udb.call("get_npc_trait_badge_info", ch_b_restored) as Dictionary
	assert_eq(str(b2_restored.get("summary_text", "")), "Spor Arabalar · Makyavelist", "kp_badge_persists_after_save_load")

	# Eski kayit (primary_cat anahtari olmayan) guvenli fallback kontrolu
	var legacy_udb: Dictionary = saved_udb.duplicate(true)
	var legacy_prog: Dictionary = legacy_udb.get("npc_trait_progress", {}) as Dictionary
	if legacy_prog.has("chairman_main") and legacy_prog["chairman_main"] is Dictionary:
		(legacy_prog["chairman_main"] as Dictionary).erase("primary_cat")
	udb.call("from_save_dict", legacy_udb, "TR")
	var ch_leg: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
	var b_leg: Dictionary = udb.call("get_npc_trait_badge_info", ch_leg) as Dictionary
	assert_eq(str(b_leg.get("primary_category", "")), "temperament", "kp_legacy_save_primary_fallback_temperament")

	# 27d. Etiket, Hafta 3 ve 18:00 arka sokak kapilari + 3 tam dal (A, B, C)
	gs.call("start_new_career", "Prim Gate", FootballerStats.Position.CAM)
	qd.call("reset_all")
	var ch_g: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
	ch_g.interest = &"money"
	ch_g.philosophy = &"stoic"
	gs.set("weeks_at_club", 3)
	gs.set("total_days", 16)
	gs.set("last_quest_started_day", -10)
	assert_eq(bool(qd.call("has_available_trigger_at", "clubhouse")), false, "kp_blocked_without_traits")
	ch_g.interest = &"cars"
	ch_g.philosophy = &"machiavellian"
	gs.set("weeks_at_club", 2)
	assert_eq(bool(qd.call("has_available_trigger_at", "clubhouse")), false, "kp_blocked_week_2")
	gs.set("weeks_at_club", 3)
	assert_eq(bool(qd.call("has_available_trigger_at", "clubhouse")), true, "kp_ready_week_3_at_clubhouse")

	for branch_idx in range(3):
		var b_tag: String = ["A_hush", "B_stand_up", "C_leak"][branch_idx]
		gs.call("start_new_career", "Prim " + b_tag, FootballerStats.Position.ST)
		qd.call("reset_all")
		var ch_n: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
		ch_n.interest = &"cars"
		ch_n.philosophy = &"machiavellian"
		gs.set("weeks_at_club", 3)
		gs.set("total_days", 16)
		gs.set("last_quest_started_day", -10)
		gs.set("current_time_minutes", 14 * 60)

		# Perde 1: Kulup binasi
		var p1: Dictionary = qd.call("check_location_trigger", "clubhouse", false) as Dictionary
		assert_eq(str(p1.get("quest_id", "")), "sq_kayip_prim_spor_araba_01", "kp_%s_act1_qid" % b_tag)
		assert_eq(str(p1.get("node_id", "")), "act1_clubhouse_sugar", "kp_%s_act1_node" % b_tag)
		qd.call("apply_node_or_choice_effects", "sq_kayip_prim_spor_araba_01", p1.get("effects", {}))
		assert_true(bool(gs.call("has_flag", "kp_act1_done")), "kp_%s_act1_flag" % b_tag)

		# Perde 2: 14:00'te kilitli, 19:30'da acik (cafe_back_alley)
		assert_eq(bool(qd.call("has_available_trigger_at", "cafe_back_alley")), false, "kp_%s_alley_blocked_daytime" % b_tag)
		gs.set("current_time_minutes", 19 * 60 + 30)
		assert_eq(bool(qd.call("has_available_trigger_at", "cafe_back_alley")), true, "kp_%s_alley_ready_evening" % b_tag)

		var p2: Dictionary = qd.call("check_location_trigger", "cafe_back_alley", false) as Dictionary
		assert_eq(str(p2.get("node_id", "")), "act2_alley_red_handed", "kp_%s_act2_node" % b_tag)
		var chs2: Array = p2.get("choices", []) as Array
		assert_eq(chs2.size(), 3, "kp_%s_act2_has_3_choices" % b_tag)

		var cash_before: int = int(gs.get("cash"))
		var ch_aff_before: float = ch_n.affection
		var trust_before: int = int(udb.call("get_average_team_pitch_trust"))
		var morale_before: float = float(gs.get("locker_room_morale"))
		var stress_before: float = float(gs.get("stress"))
		var media_before: float = float(gs.get("media_reputation"))
		var fan_before: float = float(gs.get("fan_reputation"))

		var picked: Dictionary = chs2[branch_idx] as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_kayip_prim_spor_araba_01", picked.get("effects", {}))
		var p2_ack: Dictionary = qd.call("get_next_node_packet", "sq_kayip_prim_spor_araba_01", str(picked.get("next", ""))) as Dictionary
		assert_true(not p2_ack.is_empty(), "kp_%s_act2_ack_exists" % b_tag)
		qd.call("apply_node_or_choice_effects", "sq_kayip_prim_spor_araba_01", p2_ack.get("effects", {}))

		if branch_idx == 2:
			qd.call("_on_day_advanced", 17, 3, 3)
			var saw_news: bool = false
			for nv in (gs.get("pc_news") as Array):
				if nv is Dictionary and str((nv as Dictionary).get("headline", "")).contains("KIRMIZI KUPA"):
					saw_news = true
			assert_true(saw_news, "kp_C_delivers_press_scandal_news")

		# Perde 3: 2 gun sonra training_ground_exit
		gs.set("total_days", 18)
		var p3: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
		assert_eq(bool(p3.get("is_ending", false)), true, "kp_%s_act3_is_ending" % b_tag)
		qd.call("apply_node_or_choice_effects", "sq_kayip_prim_spor_araba_01", p3.get("effects", {}))

		if branch_idx == 0:
			assert_eq(str(p3.get("node_id", "")), "act3a_wax_bib_exposed", "kp_A_act3_node")
			assert_eq(int(gs.get("cash")), cash_before + 150, "kp_A_cash_150")
			assert_true(ch_n.affection > ch_aff_before, "kp_A_chairman_aff_up")
			assert_true(int(udb.call("get_average_team_pitch_trust")) < trust_before, "kp_A_team_trust_down")
			assert_true(float(gs.get("locker_room_morale")) < morale_before, "kp_A_morale_down")
			assert_true(float(gs.get("stress")) > stress_before, "kp_A_stress_up")
			assert_true(bool(gs.call("has_flag", "car_bonus_chairman_favor")), "kp_A_favor_flag")
			qd.call("_on_day_advanced", 21, 4, 0)
			var saw_msg: bool = false
			for mv in (gs.get("pc_messages") as Array):
				if mv is Dictionary and str((mv as Dictionary).get("title", "")).contains("Iki kup seker"):
					saw_msg = true
			assert_true(saw_msg, "kp_A_delivers_gossip_message_after_3_days")
		elif branch_idx == 1:
			assert_eq(str(p3.get("node_id", "")), "act3b_deducted_bonus", "kp_B_act3_node")
			assert_eq(int(gs.get("cash")), cash_before + 95, "kp_B_cash_95")
			assert_true(ch_n.affection < ch_aff_before, "kp_B_chairman_aff_down")
			assert_true(int(udb.call("get_average_team_pitch_trust")) > trust_before, "kp_B_team_trust_up")
			assert_true(float(gs.get("locker_room_morale")) > morale_before, "kp_B_morale_up")
			assert_true(float(gs.get("stress")) < stress_before, "kp_B_stress_down")
			assert_true(bool(gs.call("has_flag", "car_bonus_defied_chairman")), "kp_B_defied_flag")
		else:
			assert_eq(str(p3.get("node_id", "")), "act3c_mole_hunt", "kp_C_act3_node")
			assert_eq(int(gs.get("cash")), cash_before + 95, "kp_C_cash_95")
			assert_true(float(gs.get("media_reputation")) > media_before, "kp_C_media_up")
			assert_true(float(gs.get("fan_reputation")) > fan_before, "kp_C_fan_up")
			assert_true(float(gs.get("locker_room_morale")) < morale_before, "kp_C_morale_down")
			assert_true(float(gs.get("stress")) > stress_before, "kp_C_stress_up")
			var saw_sp: bool = false
			for spv in (gs.get("pc_social_posts") as Array):
				if spv is Dictionary and str((spv as Dictionary).get("tag", "")) == "#ArkaSokakCilasi":
					saw_sp = true
			assert_true(saw_sp, "kp_C_posts_arka_sokak_social")

	# 27e. NegotiationModal sozlesme masasi hafizasi (car_bonus_chairman_favor vs car_bonus_defied_chairman)
	var neg_sc: PackedScene = load("res://scenes/ui/negotiation_modal.tscn") as PackedScene
	assert_true(neg_sc != null, "kp_negotiation_scene_loaded")
	if neg_sc != null:
		var neg_vp := SubViewport.new()
		neg_vp.size = Vector2i(320, 180)
		root.add_child(neg_vp)
		var neg_m: Control = neg_sc.instantiate() as Control
		neg_vp.add_child(neg_m)
		await process_frame

		gs.call("start_new_career", "Prim Neg", FootballerStats.Position.CAM)
		neg_m.call("open_negotiation")
		var base_pat: float = float(neg_m.get("_patience_mult"))

		gs.call("add_flag", "car_bonus_chairman_favor")
		neg_m.call("open_negotiation")
		var fav_pat: float = float(neg_m.get("_patience_mult"))
		var fav_speech: String = str((neg_m.get("speech_label") as Label).text)
		assert_true(fav_pat > base_pat, "kp_neg_favor_increases_patience")
		assert_true(fav_speech.contains("Arka sokaktaki"), "kp_neg_favor_speech_matches")

		(gs.get("story_flags") as Dictionary).erase("car_bonus_chairman_favor")
		gs.call("add_flag", "car_bonus_defied_chairman")
		neg_m.call("open_negotiation")
		var def_pat: float = float(neg_m.get("_patience_mult"))
		var def_speech: String = str((neg_m.get("speech_label") as Label).text)
		assert_true(def_pat < base_pat, "kp_neg_defied_decreases_patience")
		assert_true(def_speech.contains("Prim meselesinde"), "kp_neg_defied_speech_matches")

		neg_vp.free()
		await process_frame

	qd.call("reset_all")
	gs.set("suppress_disk_save", false)
	return true

# ==============================================================================
# 28. Faz 2.3 — Ikili-Ozellik Yan Hikaye #6: "Hayalet Transfer"
# ==============================================================================
func test_phase2_quest_hayalet_transfer() -> bool:
	var gs: Node = root.get_node_or_null("GameState")
	var udb: Node = root.get_node_or_null("UniverseDB")
	var qd: Node = root.get_node_or_null("QuestDirector")
	assert_true(gs != null and udb != null and qd != null, "ht_autoloads_present")
	if gs == null or udb == null or qd == null:
		return false

	gs.set("suppress_disk_save", true)

	# 28a. JSON, dual-trait binding, marker, mood, ekonomi (<= 180 TL), spoiler & cast cakisma kontrolu
	var defs: Dictionary = qd.get("quest_definitions") as Dictionary
	assert_true(defs.has("sq_hayalet_transfer_01"), "ht_quest_json_loaded")
	var qd_def: Dictionary = defs.get("sq_hayalet_transfer_01", {}) as Dictionary
	var cast_def: Dictionary = qd_def.get("cast", {}) as Dictionary
	assert_true(not cast_def.has("striker"), "ht_cast_avoids_teammate_striker_collision")

	var bindings: Array = udb.call("get_dual_trait_quest_bindings") as Array
	var found_binding: Dictionary = {}
	for b_v in bindings:
		if b_v is Dictionary and str((b_v as Dictionary).get("quest_id", "")) == "sq_hayalet_transfer_01":
			found_binding = b_v as Dictionary
			break
	assert_true(not found_binding.is_empty(), "ht_registered_in_dual_trait_bindings")
	assert_eq(str(found_binding.get("role", "")), "teammate", "ht_binding_role_teammate")

	var markers_by_loc: Dictionary = {}
	for pair in [
		{ "loc": "clubhouse", "path": "res://scenes/world/interiors/clubhouse.tscn" },
		{ "loc": "corner_cafe", "path": "res://scenes/world/interiors/corner_cafe.tscn" }
	]:
		var mset: Dictionary = {}
		var psc: PackedScene = load(str(pair["path"])) as PackedScene
		if psc != null:
			var inst: Node = psc.instantiate()
			var mr: Node = inst.get_node_or_null("Markers")
			if mr != null:
				for ch in mr.get_children():
					mset[ch.name] = true
			inst.free()
		markers_by_loc[str(pair["loc"])] = mset
	markers_by_loc["training_ground_exit"] = {
		"uk_p_warm": true, "uk_eng1": true, "uk_eng2": true, "uk_eng3": true, "uk_eng4": true,
		"uk_pitch_cam": true, "by_coach_spot": true, "by_coach_pitch": true, "by_capt_pitch": true,
		"train_mate_start": true, "train_player_catch": true, "train_bus_exit": true
	}

	var valid_moods: Dictionary = {
		"mutlu": true, "neseli": true, "kizgin": true, "uzgun": true,
		"saskin": true, "dusunuyor": true, "sakin": true, "utangac": true,
		"yorgun": true, "ciddi": true, "soguk": true, "kibirli": true
	}
	var nodes_map: Dictionary = qd_def.get("nodes", {}) as Dictionary
	var ev_map: Dictionary = qd_def.get("scheduled_events", {}) as Dictionary
	assert_true(nodes_map.has(str(qd_def.get("start_node", ""))), "ht_start_node_exists")
	var spoiler_tokens: PackedStringArray = PackedStringArray(["+150", "-12", "+18", "+25", "Samimiyet", "Hoca Uyumu", "Stres", "Blof Kalkani"])
	for nid_v in nodes_map.keys():
		var nid: String = str(nid_v)
		var nd: Dictionary = nodes_map[nid_v] as Dictionary
		var loc: String = str(nd.get("location", ""))
		var eff: Dictionary = nd.get("effects", {}) as Dictionary
		var choices: Array = nd.get("choices", []) as Array
		var has_exit: bool = bool(nd.get("is_ending", false)) or not choices.is_empty() or nd.get("next", null) != null or eff.has("unlock_trigger")
		assert_true(has_exit, "ht_node_not_dead_end:%s" % nid)

		if eff.has("cash_delta"):
			assert_true(int(eff["cash_delta"]) <= 180, "ht_node_cash_below_rent:%s:%d" % [nid, int(eff["cash_delta"])])
		if eff.has("unlock_trigger") and eff["unlock_trigger"] is Dictionary:
			assert_true(nodes_map.has(str((eff["unlock_trigger"] as Dictionary).get("node_id", ""))), "ht_unlock_target_exists:%s" % nid)
		if eff.has("schedule_event") and eff["schedule_event"] is Dictionary:
			assert_true(ev_map.has(str((eff["schedule_event"] as Dictionary).get("event_id", ""))), "ht_sched_event_exists:%s" % nid)

		for ch_v in choices:
			if ch_v is Dictionary:
				var ch_d: Dictionary = ch_v as Dictionary
				assert_true(nodes_map.has(str(ch_d.get("next", ""))), "ht_choice_target_exists:%s" % nid)
				var ch_lbl: String = str(ch_d.get("label", ""))
				for tok in spoiler_tokens:
					assert_true(not ch_lbl.contains(tok), "ht_choice_no_spoiler:%s:%s" % [nid, tok])
				var ch_eff: Dictionary = ch_d.get("effects", {}) as Dictionary
				if ch_eff.has("cash_delta"):
					assert_true(int(ch_eff["cash_delta"]) <= 180, "ht_choice_cash_below_rent:%s:%d" % [nid, int(ch_eff["cash_delta"])])

		var valid_m: Dictionary = markers_by_loc.get(loc, {}) as Dictionary
		for st_v in (nd.get("sequence", []) as Array):
			if st_v is Dictionary:
				var st: Dictionary = st_v as Dictionary
				var op: String = str(st.get("op", ""))
				if op in ["place", "spawn"] and st.has("at"):
					assert_true(valid_m.has(str(st["at"])), "ht_marker_at_exists:%s:%s" % [nid, str(st["at"])])
				elif op in ["walk", "run", "camera"] and st.has("to"):
					assert_true(valid_m.has(str(st["to"])), "ht_marker_to_exists:%s:%s" % [nid, str(st["to"])])
				if op == "say":
					assert_true(valid_moods.has(str(st.get("mood", ""))), "ht_valid_mood:%s:%s" % [nid, str(st.get("mood", ""))])

	# 28b. UniverseDB dinamik teammate cekilisi & "Neseli · Makyavelist" etiketi
	gs.call("start_new_career", "Hayalet Badge", FootballerStats.Position.CAM)
	var one_ht: Array[Dictionary] = [found_binding]
	udb.call("ensure_guaranteed_dual_trait_coverage", null, one_ht)
	var matched_mate: NPCProfile = null
	for mid in [&"mate_nightlife", &"mate_striker", &"mate_mid"]:
		var mp: NPCProfile = udb.call("find_npc_by_id", mid) as NPCProfile
		if mp != null and mp.temperament == &"cheerful" and mp.philosophy == &"machiavellian":
			matched_mate = mp
			break
	assert_true(matched_mate != null, "ht_guaranteed_coverage_assigns_teammate")
	if matched_mate != null:
		udb.call("record_npc_interaction", matched_mate.id, 2)
		var badge: Dictionary = udb.call("get_npc_trait_badge_info", matched_mate) as Dictionary
		assert_eq(str(badge.get("summary_text", "")), "Neseli · Makyavelist", "ht_badge_shows_cheerful_machiavellian")

	# 28c. Etiket & Hafta 3 kapisi + 3 tam dal (A: Sahte Faul, B: Ispiyon, C: Blof Dersi)
	gs.call("start_new_career", "Hayalet Gate", FootballerStats.Position.CAM)
	qd.call("reset_all")
	(qd.get("started_quests") as Dictionary)["main_act1_01"] = { "cast_vars": {}, "bound_npc_id": "", "finished": true }
	for mid in [&"mate_nightlife", &"mate_striker", &"mate_mid"]:
		var mp_g: NPCProfile = udb.call("find_npc_by_id", mid) as NPCProfile
		if mp_g != null:
			mp_g.temperament = &"calm"
			mp_g.philosophy = &"loyal"
	gs.set("weeks_at_club", 3)
	gs.set("total_days", 16)
	gs.set("last_quest_started_day", -10)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_exit")), false, "ht_blocked_without_traits")
	var m8_g: NPCProfile = udb.call("find_npc_by_id", &"mate_mid") as NPCProfile
	m8_g.temperament = &"cheerful"
	m8_g.philosophy = &"machiavellian"
	gs.set("weeks_at_club", 2)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_exit")), false, "ht_blocked_week_2")
	gs.set("weeks_at_club", 3)
	assert_eq(bool(qd.call("has_available_trigger_at", "training_ground_exit")), true, "ht_ready_week_3_at_training")

	for branch_idx in range(3):
		var b_tag: String = ["A_foul", "B_snitch", "C_bluff"][branch_idx]
		gs.call("start_new_career", "Hayalet " + b_tag, FootballerStats.Position.ST)
		qd.call("reset_all")
		(qd.get("started_quests") as Dictionary)["main_act1_01"] = { "cast_vars": {}, "bound_npc_id": "", "finished": true }
		for mid in [&"mate_nightlife", &"mate_striker", &"mate_mid"]:
			var mp_c: NPCProfile = udb.call("find_npc_by_id", mid) as NPCProfile
			if mp_c != null:
				mp_c.temperament = &"calm"
				mp_c.philosophy = &"loyal"
		var mate: NPCProfile = udb.call("find_npc_by_id", &"mate_mid") as NPCProfile
		mate.temperament = &"cheerful"
		mate.philosophy = &"machiavellian"
		var chair: NPCProfile = udb.call("find_npc_by_id", &"chairman_main") as NPCProfile
		gs.set("weeks_at_club", 3)
		gs.set("total_days", 16)
		gs.set("last_quest_started_day", -10)

		var p1: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
		assert_eq(str(p1.get("quest_id", "")), "sq_hayalet_transfer_01", "ht_%s_act1_qid" % b_tag)
		assert_eq(str(p1.get("node_id", "")), "act1_pitch_hamstring", "ht_%s_act1_node" % b_tag)
		var chs1: Array = p1.get("choices", []) as Array
		assert_eq(chs1.size(), 3, "ht_%s_act1_has_3_choices" % b_tag)

		var cash_0: int = int(gs.get("cash"))
		var mt_0: float = float(gs.get("manager_trust"))
		var mate_aff_0: float = mate.affection
		var chair_aff_0: float = chair.affection
		var trust_0: int = int(udb.call("get_average_team_pitch_trust"))
		var morale_0: float = float(gs.get("locker_room_morale"))
		var stress_0: float = float(gs.get("stress"))
		var media_0: float = float(gs.get("media_reputation"))

		var pick1: Dictionary = chs1[branch_idx] as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", pick1.get("effects", {}))
		var p1_ack: Dictionary = qd.call("get_next_node_packet", "sq_hayalet_transfer_01", str(pick1.get("next", ""))) as Dictionary
		qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p1_ack.get("effects", {}))

		gs.set("total_days", 17)
		if branch_idx == 0:
			var p2a: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
			assert_eq(str(p2a.get("node_id", "")), "act2a_fake_foul_theatre", "ht_A_act2_node")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p2a.get("effects", {}))
			assert_eq(int(gs.get("cash")), cash_0 + 150, "ht_A_cash_150_below_rent")
			assert_true(mate.affection > mate_aff_0, "ht_A_mate_aff_up")
			assert_true(float(gs.get("manager_trust")) < mt_0, "ht_A_manager_trust_down")

			gs.set("total_days", 20)
			var p3a: Dictionary = qd.call("check_location_trigger", "corner_cafe", false) as Dictionary
			assert_eq(str(p3a.get("node_id", "")), "act3a_cafe_acl_truth", "ht_A_act3_node")
			assert_eq(bool(p3a.get("is_ending", false)), true, "ht_A_act3_is_ending")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p3a.get("effects", {}))
			assert_true(float(gs.get("stress")) > stress_0, "ht_A_stress_up")
			qd.call("_on_day_advanced", 27, 4, 6)
			var saw_tape_news: bool = false
			for nv in (gs.get("pc_news") as Array):
				if nv is Dictionary and str((nv as Dictionary).get("headline", "")).contains("480P KASET SKANDALI"):
					saw_tape_news = true
			assert_true(saw_tape_news, "ht_A_delivers_480p_scandal_news_after_7_days")
			assert_true(float(gs.get("media_reputation")) < media_0, "ht_A_scandal_drops_media_rep")
		elif branch_idx == 1:
			var p2b: Dictionary = qd.call("check_location_trigger", "clubhouse", false) as Dictionary
			assert_eq(str(p2b.get("node_id", "")), "act2b_clubhouse_snitch", "ht_B_act2_node")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p2b.get("effects", {}))
			assert_eq(int(gs.get("cash")), cash_0, "ht_B_cash_zero")
			assert_true(float(gs.get("manager_trust")) > mt_0, "ht_B_manager_trust_up")
			assert_true(chair.affection > chair_aff_0, "ht_B_chairman_aff_up")

			gs.set("total_days", 19)
			var p3b: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
			assert_eq(str(p3b.get("node_id", "")), "act3b_pitch_cold_shoulder", "ht_B_act3_node")
			assert_eq(bool(p3b.get("is_ending", false)), true, "ht_B_act3_is_ending")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p3b.get("effects", {}))
			assert_true(int(udb.call("get_average_team_pitch_trust")) < trust_0, "ht_B_team_trust_down")
			assert_true(float(gs.get("locker_room_morale")) < morale_0, "ht_B_morale_down")
			assert_true(mate.affection < mate_aff_0, "ht_B_mate_aff_down")
			var saw_ht_sp: bool = false
			for spv in (gs.get("pc_social_posts") as Array):
				if spv is Dictionary and str((spv as Dictionary).get("tag", "")) == "#HayaletTransfer":
					saw_ht_sp = true
			assert_true(saw_ht_sp, "ht_B_posts_hayalet_transfer_social")
		else:
			var p2c: Dictionary = qd.call("check_location_trigger", "corner_cafe", false) as Dictionary
			assert_eq(str(p2c.get("node_id", "")), "act2c_cafe_bluff_lesson", "ht_C_act2_node")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p2c.get("effects", {}))
			assert_eq(int(gs.get("cash")), cash_0, "ht_C_cash_zero")
			assert_true(bool(gs.call("has_flag", "ghost_transfer_bluff_ready")), "ht_C_grants_bluff_shield_flag")

			gs.set("total_days", 20)
			var p3c: Dictionary = qd.call("check_location_trigger", "training_ground_exit", false) as Dictionary
			assert_eq(str(p3c.get("node_id", "")), "act3c_quiet_farewell", "ht_C_act3_node")
			assert_eq(bool(p3c.get("is_ending", false)), true, "ht_C_act3_is_ending")
			qd.call("apply_node_or_choice_effects", "sq_hayalet_transfer_01", p3c.get("effects", {}))
			assert_true(float(gs.get("stress")) < stress_0, "ht_C_stress_down")
			qd.call("_on_day_advanced", 25, 4, 4)
			var saw_pc_msg: bool = false
			for mv in (gs.get("pc_messages") as Array):
				if mv is Dictionary and str((mv as Dictionary).get("title", "")).contains("Dort saniye"):
					saw_pc_msg = true
			assert_true(saw_pc_msg, "ht_C_delivers_bluff_postcard_after_5_days")

	# 28d. NegotiationModal tek seferlik Blof Kalkani dogrulamasi (1. rette sabir=100, 2. rette sabir duser!)
	var neg_sc: PackedScene = load("res://scenes/ui/negotiation_modal.tscn") as PackedScene
	assert_true(neg_sc != null, "ht_negotiation_scene_loaded")
	if neg_sc != null:
		var neg_vp := SubViewport.new()
		neg_vp.size = Vector2i(320, 180)
		root.add_child(neg_vp)
		var neg_m: Control = neg_sc.instantiate() as Control
		neg_vp.add_child(neg_m)
		await process_frame

		gs.call("start_new_career", "Hayalet Bluff", FootballerStats.Position.CAM)
		gs.call("add_flag", "ghost_transfer_bluff_ready")
		neg_m.call("open_negotiation")
		var t_lbl: Label = neg_m.get("tags_label") as Label
		assert_true(t_lbl != null and t_lbl.text.contains("[BLOF HAZIR]"), "ht_neg_shows_bluff_ready_tag")

		# 1. Asiri yuksek teklif -> Blof Kalkani devreye girer, sabir %100 korunur ve bayrak tuketilir
		neg_m.set("_offer_wage", 4500)
		neg_m.set("_offer_bonus", 2000)
		neg_m.call("_on_submit_offer")
		assert_eq(float(neg_m.get("_patience")), 100.0, "ht_neg_bluff_protects_patience_first_reject")
		assert_true(str((neg_m.get("speech_label") as Label).text).contains("[BLOF KALKANI]"), "ht_neg_bluff_feedback_shown")
		assert_eq(bool(gs.call("has_flag", "ghost_transfer_bluff_ready")), false, "ht_neg_bluff_consumed_once")
		assert_eq(bool(gs.call("has_flag", "ghost_transfer_bluff_used")), true, "ht_neg_bluff_used_flag_set")
		assert_true(not t_lbl.text.contains("[BLOF HAZIR]"), "ht_neg_tag_cleared_after_use")

		# 2. Ayni asiri teklif tekrar -> artik kalkan yok, sabir normal sekilde dusmeli!
		neg_m.call("_on_submit_offer")
		assert_true(float(neg_m.get("_patience")) < 100.0, "ht_neg_second_reject_drains_patience")

		neg_vp.free()
		await process_frame

	qd.call("reset_all")
	gs.set("suppress_disk_save", false)
	return true
