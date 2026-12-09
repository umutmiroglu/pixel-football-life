# Export edilmis .pck icindeki gercek UI modal anchor & gorunurluk dogrulamasi
# Calistirma: godot --headless --main-pack build/windows/smoke_test.pck --script tools/check_exported_ui_layout.gd
extends SceneTree

var _failed: int = 0

func _initialize() -> void:
	await _verify()
	var mm: Node = root.get_node_or_null("MusicManager")
	if mm != null and mm.has_method("stop_all"):
		mm.call("stop_all")
	var sfx: Node = root.get_node_or_null("SoundFX")
	if sfx != null and sfx.has_method("stop_all"):
		sfx.call("stop_all")
	await process_frame
	quit(1 if _failed > 0 else 0)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failed += 1
		push_error("PCK_UI_FAIL: " + msg)

func _verify() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.set("suppress_disk_save", true)
		gs.call("start_new_career", "ExportCheck", FootballerStats.Position.CAM)

	# 0. OpeningPrologue 320x180 anchor & diorama kontrolu
	change_scene_to_file("res://scenes/ui/opening_prologue.tscn")
	await create_timer(0.3).timeout
	await process_frame
	var pro_root: Control = current_scene as Control
	_check(pro_root != null and pro_root.size.x >= 319.0 and pro_root.size.y >= 179.0, "prologue_full_rect:%s" % str(pro_root.get_global_rect() if pro_root else Rect2()))
	if pro_root != null:
		var pro_nar: Control = pro_root.get("_narration_panel") as Control
		var pro_skip: Control = pro_root.get("_skip_btn") as Control
		_check(pro_nar != null and pro_nar.get_global_rect().position.y >= 120.0 and pro_nar.get_global_rect().end.y <= 180.0, "prologue_narration_onscreen:%s" % str(pro_nar.get_global_rect() if pro_nar else Rect2()))
		_check(pro_skip != null and pro_skip.get_global_rect().end.x <= 320.0, "prologue_skip_onscreen:%s" % str(pro_skip.get_global_rect() if pro_skip else Rect2()))

	# 1. BuildingInterior icinde StoryDialogueBox & PCHubModal kontrolu
	change_scene_to_file("res://scenes/world/building_interior.tscn")
	await create_timer(0.6).timeout
	await process_frame
	var bi_dbox: Control = current_scene.get_node_or_null("HUD/Root/StoryDialogueBox") as Control
	var bi_pc: Control = current_scene.get_node_or_null("HUD/Root/PCHubModal") as Control
	_check(bi_dbox != null and bi_dbox.size.x >= 319.0 and bi_dbox.size.y >= 179.0, "bi_dbox_full_rect:%s" % str(bi_dbox.get_global_rect() if bi_dbox else Rect2()))
	if bi_dbox != null:
		var bi_card: Control = bi_dbox.find_child("DialogueCard", true, false) as Control
		_check(bi_card != null and bi_card.get_global_rect().position.y >= 100.0 and bi_card.get_global_rect().end.y <= 180.0, "bi_dialogue_card_onscreen:%s" % str(bi_card.get_global_rect() if bi_card else Rect2()))
	_check(bi_pc != null and bi_pc.size.x >= 295.0 and bi_pc.size.y >= 160.0, "bi_pc_hub_full_rect:%s" % str(bi_pc.get_global_rect() if bi_pc else Rect2()))
	var bi_root: Control = current_scene.get_node_or_null("HUD/Root") as Control
	var bi_iv: Control = null
	if bi_root != null:
		for ch in bi_root.get_children():
			if ch.has_method("open_reflection"):
				bi_iv = ch as Control
				break
	_check(bi_iv != null and bi_iv.size.x >= 319.0 and bi_iv.size.y >= 179.0, "bi_inner_voice_full_rect:%s" % str(bi_iv.get_global_rect() if bi_iv else Rect2()))
	if bi_iv != null:
		bi_iv.call("open_reflection", {
			"id": "pck_iv_check",
			"title": "IKI BIN LIRALIK SESSIZLIK",
			"mood": "dusunuyor",
			"lines": ["Kasabada herkes bir sey konusuyor."],
			"choices": [{"label": "\"Haklisin... Kazanirken neyi kaybettigimi ilk kez bu kadar net goruyorum.\"", "reply": "Ok."}]
		}, true)
		bi_iv.call("_finish_typewriter")
		await process_frame
		await process_frame
		var iv_frame: Control = bi_iv.get("_frame") as Control
		var iv_rect: Rect2 = iv_frame.get_global_rect() if iv_frame != null else Rect2()
		_check(iv_frame != null and iv_rect.position.x >= 8.0 and iv_rect.end.x <= 312.0 and iv_rect.position.y >= 60.0 and iv_rect.end.y <= 180.0, "bi_inner_voice_frame_onscreen:%s" % str(iv_rect))
		bi_iv.visible = false

	# 2. StarterTown icinde tum HUD modallari + TopBar sol pay + Prompt bandi kontrolu
	change_scene_to_file("res://scenes/world/starter_town.tscn")
	await create_timer(0.5).timeout
	await process_frame
	var st_root: Control = current_scene.get_node_or_null("TownHUD/Root") as Control
	_check(st_root != null, "st_root_exists")
	if st_root != null:
		var st_qhint: Label = st_root.find_child("QuestHintLabel", true, false) as Label
		if st_qhint != null:
			st_qhint.text = "[YEDEK] Yenimahalle Spor (TR) — [P] Tel(2!) | [G] Gorev | [M] Harita"
			await process_frame
			var qh_rect: Rect2 = st_qhint.get_global_rect()
			_check(qh_rect.position.x >= 6.0 and qh_rect.end.x <= 314.0, "st_quest_hint_no_left_clip:%s" % str(qh_rect))
		var st_prompt: Label = st_root.get_node_or_null("PromptLabel") as Label
		_check(st_prompt != null and st_prompt.get_theme_stylebox("normal") is StyleBoxFlat, "st_prompt_has_dark_band")
		var st_dbox: Control = st_root.get_node_or_null("StoryDialogueBox") as Control
		var st_pc: Control = st_root.get_node_or_null("PCHubModal") as Control
		var st_sleep: Control = st_root.get_node_or_null("SleepTransitionOverlay") as Control
		_check(st_dbox != null and st_dbox.size.x >= 319.0 and st_dbox.size.y >= 179.0, "st_dbox_full_rect:%s" % str(st_dbox.get_global_rect() if st_dbox else Rect2()))
		_check(st_pc != null and st_pc.size.x >= 295.0 and st_pc.size.y >= 160.0, "st_pc_full_rect:%s" % str(st_pc.get_global_rect() if st_pc else Rect2()))
		_check(st_sleep != null and st_sleep.size.x >= 319.0 and st_sleep.size.y >= 179.0, "st_sleep_full_rect:%s" % str(st_sleep.get_global_rect() if st_sleep else Rect2()))
		# SideJobMinigameModal dahil tum dinamik tam-ekran modallar 320x180 olmali
		var full_count: int = 0
		for ch in st_root.get_children():
			if ch is Control and (ch as Control).anchor_right == 1.0 and (ch as Control).anchor_bottom == 1.0:
				var c: Control = ch as Control
				if c.size.x >= 295.0 and c.size.y >= 160.0:
					full_count += 1
		_check(full_count >= 7, "st_all_full_rect_modals_valid:%d" % full_count)

	# 3. MatchPrototype icinde FMSimOverlay + 2D MatchHUD + NSSStrikeWidget kontrolu (Paket 4)
	if gs != null:
		gs.set("match_tutorial_seen", true)
		gs.set("current_club_name", "Vadi Genclik")
		gs.set("next_opponent_name", "Anadolu Idman Yurdu")
	change_scene_to_file("res://scenes/match/match_prototype.tscn")
	await create_timer(0.5).timeout
	await process_frame
	var m_hud: CanvasLayer = current_scene.get_node_or_null("MatchHUD") as CanvasLayer
	var m_fm: Control = current_scene.get_node_or_null("MatchHUD/RootControl/FMSimOverlay") as Control
	_check(m_hud != null and m_fm != null, "match_hud_and_fm_exist")
	if m_hud != null and m_fm != null:
		m_hud.call("hide_match_tutorial")
		m_fm.visible = true
		m_hud.call("set_action_hud_visible", false)
		m_fm.call("update_header", 24, 2.0, 1, 0, 56, 5, 3, "Vadi Genclik", "Anadolu Idman Yurdu")
		await process_frame
		await process_frame
		_check(m_fm.size.x >= 319.0 and m_fm.size.y >= 179.0, "fm_full_rect:%s" % str(m_fm.get_global_rect()))
		var sp1: Button = m_fm.get_node_or_null("%Speed1Btn") as Button
		var tr_b: Button = m_fm.get_node_or_null("%TriggerBtn") as Button
		var so_b: Button = m_fm.get_node_or_null("%SocialBtn") as Button
		var fm_h: Label = m_fm.get_node_or_null("MainMargin/MainVBox/SimControlsRow/HintLbl") as Label
		_check(sp1 != null and sp1.get_global_rect().position.x >= 4.0, "fm_speed1_onscreen:%s" % str(sp1.get_global_rect() if sp1 else Rect2()))
		_check(fm_h != null and fm_h.get_global_rect().end.x <= 316.0, "fm_hint_onscreen:%s" % str(fm_h.get_global_rect() if fm_h else Rect2()))
		_check(tr_b != null and tr_b.get_theme_stylebox("normal") is StyleBoxFlat, "fm_trigger_btn_clean_flat")
		_check(so_b != null and so_b.get_theme_stylebox("normal") is StyleBoxFlat, "fm_social_btn_clean_flat")
		var rel_hint: String = str(m_fm.call("format_controls_hint", false))
		_check(not ("[TAB]" in rel_hint), "fm_release_hint_hides_tab:" + rel_hint)

		m_fm.visible = false
		m_hud.call("set_action_hud_visible", true)
		m_hud.call("on_match_state_changed", "LIVE", true, true)
		m_hud.call("on_effort_mode_changed", 1)
		m_hud.call("on_shot_metrics_changed", 0.0, 0.0, false, false)
		await process_frame
		await process_frame
		var bab: Control = m_hud.get_node_or_null("RootControl/BottomPanel/BottomRow/BottomActionBar") as Control
		var chint: Label = m_hud.get_node_or_null("RootControl/BottomPanel/BottomRow/ControlsHint") as Label
		var nss: Control = m_hud.get("nss_widget") as Control
		_check(bab != null and bab.get_global_rect().position.x >= 4.0 and bab.get_global_rect().end.x <= 120.0, "match_bab_unclipped:%s" % str(bab.get_global_rect() if bab else Rect2()))
		_check(chint != null and chint.get_global_rect().end.x <= 316.0, "match_hint_onscreen:%s" % str(chint.get_global_rect() if chint else Rect2()))
		_check(nss != null and nss.size.x >= 319.0 and nss.size.y >= 179.0, "nss_widget_full_rect:%s" % str(nss.get_global_rect() if nss else Rect2()))

	if _failed == 0:
		print("PCK_UI_PASS: Tum export UI modallari 320x180 icinde dogrulandi!")
