class_name PCHubModal
extends PanelContainer

signal closed()
signal quest_packet_triggered(packet: Dictionary)
signal home_upgraded()

const MAIN_MENU_PATH: String = "res://scenes/ui/main_menu.tscn"
const RPG_STATS: Array[Dictionary] = [
	{ "key": "speed", "label": "Hiz (Speed)" },
	{ "key": "dribbling", "label": "Calim (Dribbling)" },
	{ "key": "passing", "label": "Pas (Passing)" },
	{ "key": "vision", "label": "Oyun Gorusu (Vision)" },
	{ "key": "positioning", "label": "Pozisyon Alma" },
	{ "key": "shooting", "label": "Sut (Shooting)" },
	{ "key": "curve", "label": "Falso (Curve)" },
	{ "key": "physical", "label": "Fizik (Physical)" },
	{ "key": "stamina", "label": "Dayaniklilik (Stamina)" }
]

@onready var tab_msg_btn: Button = %TabMsgBtn
@onready var tab_quest_btn: Button = %TabQuestBtn
@onready var tab_social_btn: Button = %TabSocialBtn
@onready var tab_league_btn: Button = %TabLeagueBtn
@onready var tab_shop_btn: Button = %TabShopBtn
@onready var tab_rpg_btn: Button = %TabRpgBtn
@onready var close_btn: Button = %CloseBtn
@onready var pc_content_label: RichTextLabel = %PCContentLabel
@onready var pc_quest_btn: Button = %PCQuestBtn

@onready var shop_container: VBoxContainer = %ShopContainer
@onready var shop_header_label: Label = %ShopHeaderLabel
@onready var shop_feedback_label: Label = %ShopFeedbackLabel
@onready var shop_list_box: VBoxContainer = %ShopListBox

@onready var rpg_container: VBoxContainer = %RpgContainer
@onready var rpg_header_label: Label = %RpgHeaderLabel
@onready var rpg_list_box: VBoxContainer = %RpgListBox
@onready var legacy_summary_label: Label = %LegacySummaryLabel
@onready var retire_export_btn: Button = %RetireExportBtn
@onready var main_menu_btn: Button = %MainMenuBtn

var _current_tab: StringName = &"messages"
var _physical_sport_shop_mode: bool = false
var _real_estate_shop_mode: bool = false
var _pc_action_bar: HBoxContainer = null
var _tape_btn: Button = null
var _repay_debt_btn: Button = null
var _fake_sick_btn: Button = null
var _tab_pay_btn: Button = null
var _social_container: VBoxContainer = null
var _social_list_box: VBoxContainer = null
var _fan_bar: ProgressBar = null
var _fan_status_lbl: Label = null
var _payments_container: VBoxContainer = null
var _payments_list_box: VBoxContainer = null
var _payments_feedback_lbl: Label = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 8.0
	offset_top = 5.0
	offset_right = -8.0
	offset_bottom = -5.0
	visible = false
	_build_sprint4_pc_tabs()
	_build_pc_action_bar()
	_apply_modern_skin()
	tab_msg_btn.text = "Mesaj"
	tab_quest_btn.text = "Gorev"
	tab_social_btn.text = "X"
	tab_league_btn.text = "Lig"
	tab_shop_btn.text = "Magaza"
	tab_rpg_btn.text = "RPG"
	close_btn.text = "X"
	tab_msg_btn.pressed.connect(func() -> void: _show_tab(&"messages"))
	tab_quest_btn.pressed.connect(func() -> void: _show_tab(&"quests"))
	tab_social_btn.pressed.connect(func() -> void: _show_tab(&"social"))
	tab_league_btn.pressed.connect(func() -> void: _show_tab(&"league"))
	tab_shop_btn.pressed.connect(func() -> void: _show_tab(&"shop"))
	tab_rpg_btn.pressed.connect(func() -> void: _show_tab(&"rpg"))
	close_btn.pressed.connect(_on_close_pressed)
	pc_quest_btn.pressed.connect(_on_pc_quest_pressed)
	retire_export_btn.pressed.connect(_on_retire_export_pressed)
	main_menu_btn.pressed.connect(_on_return_main_menu)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close_pressed()

func _build_sprint4_pc_tabs() -> void:
	var top_bar: Node = tab_social_btn.get_parent()
	if top_bar != null:
		_tab_pay_btn = Button.new()
		_tab_pay_btn.text = "Odeme"
		_tab_pay_btn.add_theme_font_size_override("font_size", 5)
		_tab_pay_btn.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
		_tab_pay_btn.pressed.connect(func() -> void: _show_tab(&"payments"))
		top_bar.add_child(_tab_pay_btn)
		top_bar.move_child(_tab_pay_btn, tab_social_btn.get_index() + 1)

	var vbox: Node = pc_content_label.get_parent()
	if vbox == null:
		return

	# 1. X (Twitter) Sosyal Medya Simulasyonu Paneli
	_social_container = VBoxContainer.new()
	_social_container.name = "SocialXContainer"
	_social_container.visible = false
	_social_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_social_container.add_theme_constant_override("separation", 3)
	vbox.add_child(_social_container)

	var fan_card := PanelContainer.new()
	PixelUITheme.apply_inset_panel(fan_card, Vector4(5.0, 3.0, 5.0, 3.0))
	_social_container.add_child(fan_card)
	var fan_vb := VBoxContainer.new()
	fan_vb.add_theme_constant_override("separation", 2)
	fan_card.add_child(fan_vb)

	var fan_row := HBoxContainer.new()
	fan_row.add_theme_constant_override("separation", 4)
	fan_vb.add_child(fan_row)

	_fan_status_lbl = Label.new()
	_fan_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fan_status_lbl.add_theme_font_size_override("font_size", 5)
	fan_row.add_child(_fan_status_lbl)

	_fan_bar = ProgressBar.new()
	_fan_bar.custom_minimum_size = Vector2(72.0, 7.0)
	_fan_bar.min_value = 0.0
	_fan_bar.max_value = 100.0
	_fan_bar.show_percentage = false
	_fan_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fan_row.add_child(_fan_bar)

	var x_scroll := ScrollContainer.new()
	x_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	x_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_social_container.add_child(x_scroll)

	_social_list_box = VBoxContainer.new()
	_social_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_social_list_box.add_theme_constant_override("separation", 3)
	x_scroll.add_child(_social_list_box)

	# 2. Odemeler (Kira, Elektrik/Su, Internet, Borc) Paneli
	_payments_container = VBoxContainer.new()
	_payments_container.name = "PaymentsContainer"
	_payments_container.visible = false
	_payments_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_payments_container.add_theme_constant_override("separation", 3)
	vbox.add_child(_payments_container)

	_payments_feedback_lbl = Label.new()
	_payments_feedback_lbl.visible = false
	_payments_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_payments_feedback_lbl.add_theme_font_size_override("font_size", 5)
	_payments_container.add_child(_payments_feedback_lbl)

	var p_scroll := ScrollContainer.new()
	p_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_payments_container.add_child(p_scroll)

	_payments_list_box = VBoxContainer.new()
	_payments_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_payments_list_box.add_theme_constant_override("separation", 3)
	p_scroll.add_child(_payments_list_box)

func _build_pc_action_bar() -> void:
	var parent_box: Node = pc_quest_btn.get_parent()
	if parent_box == null:
		return
	_pc_action_bar = HBoxContainer.new()
	_pc_action_bar.add_theme_constant_override("separation", 4)
	_tape_btn = Button.new()
	_tape_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tape_btn.add_theme_font_size_override("font_size", 5)
	_tape_btn.text = "Rakip Mac Kaseti Izle (+90 dk · 0 TL)"
	_tape_btn.pressed.connect(_on_watch_tape_pressed)
	_pc_action_bar.add_child(_tape_btn)

	_repay_debt_btn = Button.new()
	_repay_debt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_repay_debt_btn.add_theme_font_size_override("font_size", 5)
	_repay_debt_btn.text = "Borc Ode"
	_repay_debt_btn.visible = false
	_repay_debt_btn.pressed.connect(_on_repay_debt_pressed)
	_pc_action_bar.add_child(_repay_debt_btn)

	_fake_sick_btn = Button.new()
	_fake_sick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fake_sick_btn.add_theme_font_size_override("font_size", 5)
	_fake_sick_btn.text = "Hocaya 'Hastayim' De"
	_fake_sick_btn.visible = false
	_fake_sick_btn.pressed.connect(_on_fake_sick_pressed)
	_pc_action_bar.add_child(_fake_sick_btn)

	parent_box.add_child(_pc_action_bar)
	parent_box.move_child(_pc_action_bar, pc_quest_btn.get_index() + 1)

func _refresh_pc_action_bar() -> void:
	if _pc_action_bar == null:
		return
	var is_home_pc: bool = (not _physical_sport_shop_mode) and (not _real_estate_shop_mode)
	_pc_action_bar.visible = is_home_pc
	if not is_home_pc:
		return
	if _tape_btn != null:
		if GameState.studied_tape_today:
			_tape_btn.disabled = true
			_tape_btn.text = "Mac Kaseti Analiz Edildi ✓ (Sonraki Mac Bonusu Hazir)"
			PixelUITheme.apply_secondary_button(_tape_btn, Vector4(5.0, 2.0, 5.0, 2.0))
		elif GameState.is_match_day() and GameState.match_played_today:
			_tape_btn.disabled = true
			_tape_btn.text = "Bugunun Maci Bitti — Yarin Yeni Rakibi Incele"
			PixelUITheme.apply_secondary_button(_tape_btn, Vector4(5.0, 2.0, 5.0, 2.0))
		elif GameState.current_time_minutes >= 24 * 60 + 30:
			_tape_btn.disabled = true
			_tape_btn.text = "Kaset Analizi Icin Saat Cok Gec (+90 dk)"
			PixelUITheme.apply_secondary_button(_tape_btn, Vector4(5.0, 2.0, 5.0, 2.0))
		else:
			_tape_btn.disabled = false
			_tape_btn.text = "Rakip Kaseti Izle: %s (+90 dk · 0 TL)" % GameState.next_opponent_name
			PixelUITheme.apply_primary_button(_tape_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	if _repay_debt_btn != null:
		_repay_debt_btn.visible = (GameState.debt > 0)
		if GameState.debt > 0:
			var pay_amt: int = mini(GameState.debt, GameState.cash)
			_repay_debt_btn.disabled = (pay_amt <= 0)
			_repay_debt_btn.text = "Borc Ode (-%d TL | Kalan: %d TL)" % [pay_amt, GameState.debt] if pay_amt > 0 else "Borc: %d TL (Nakit Yok)" % GameState.debt
			PixelUITheme.apply_secondary_button(_repay_debt_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	if _fake_sick_btn != null:
		var show_sick: bool = GameState.is_training_day() and not GameState.trained_today and not GameState.is_injured() and GameState.current_time_minutes < 17 * 60
		_fake_sick_btn.visible = show_sick
		if show_sick:
			if GameState.excuse_caught_today:
				_fake_sick_btn.disabled = true
				_fake_sick_btn.text = "SAHTE RAPOR YAKALANDI!"
				PixelUITheme.apply_secondary_button(_fake_sick_btn, Vector4(4.0, 2.0, 4.0, 2.0))
			elif GameState.fake_sick_excuse_today:
				_fake_sick_btn.disabled = true
				_fake_sick_btn.text = "'Hastayim' Mesaji Atildi (Disari Riskli!)"
				PixelUITheme.apply_secondary_button(_fake_sick_btn, Vector4(4.0, 2.0, 4.0, 2.0))
			else:
				_fake_sick_btn.disabled = false
				_fake_sick_btn.text = "Hocaya 'Hastayim' Mesaji At (Riskli!)"
				PixelUITheme.apply_secondary_button(_fake_sick_btn, Vector4(4.0, 2.0, 4.0, 2.0))

func _on_watch_tape_pressed() -> void:
	if GameState.studied_tape_today or GameState.current_time_minutes >= 24 * 60 + 30:
		return
	GameState.studied_tape_today = true
	GameState.tape_study_bonus_match = true
	GameState.manager_trust = clampf(GameState.manager_trust + 3.0, 0.0, 100.0)
	GameState.modify_sharpness(4.0)
	GameState.modify_stress(2.0)
	GameState.advance_time_minutes(90)
	GameState.add_pc_message(
		"Taktik Analiz Notun",
		"Rakip Kaseti: %s" % GameState.next_opponent_name,
		"%s savunmasinin gecis bosluklarini not aldin (+90 dk). Pazar macinda erken pozisyon ve daha keskin pas gorusu kazandin! (Guven +3, Form +4, Stres +2)" % GameState.next_opponent_name
	)
	SoundFX.play_confirm()
	GameState.save_to_disk()
	_refresh_pc_action_bar()
	_show_tab(_current_tab)

func _on_fake_sick_pressed() -> void:
	var res: Dictionary = GameState.send_fake_sick_excuse()
	if not bool(res.get("ok", false)):
		SoundFX.play_error()
		return
	SoundFX.play_notification()
	_refresh_pc_action_bar()
	_show_tab(&"messages")

func _on_repay_debt_pressed() -> void:
	var paid: int = GameState.repay_debt(GameState.debt)
	if paid <= 0:
		SoundFX.play_error()
		return
	SoundFX.play_cash()
	GameState.add_pc_message(
		"Finans Ozeti",
		"Borc Odemesi (-%d TL)" % paid,
		"Borcundan %d TL odedin. Kalan borc: %d TL." % [paid, GameState.debt]
	)
	_refresh_pc_action_bar()
	_show_tab(_current_tab)

func _apply_modern_skin() -> void:
	PixelUITheme.apply_modern_panel(self, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	PixelUITheme.apply_secondary_button(close_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_primary_button(pc_quest_btn, Vector4(6.0, 2.0, 6.0, 2.0))
	PixelUITheme.apply_secondary_button(retire_export_btn, Vector4(6.0, 2.0, 6.0, 2.0))
	PixelUITheme.apply_primary_button(main_menu_btn, Vector4(6.0, 2.0, 6.0, 2.0))

func _refresh_tab_styles() -> void:
	PixelUITheme.apply_tab_button(tab_msg_btn, _current_tab == &"messages")
	PixelUITheme.apply_tab_button(tab_quest_btn, _current_tab == &"quests")
	PixelUITheme.apply_tab_button(tab_social_btn, _current_tab == &"social")
	if _tab_pay_btn != null:
		PixelUITheme.apply_tab_button(_tab_pay_btn, _current_tab == &"payments")
	PixelUITheme.apply_tab_button(tab_league_btn, _current_tab == &"league")
	PixelUITheme.apply_tab_button(tab_shop_btn, _current_tab == &"shop")
	PixelUITheme.apply_tab_button(tab_rpg_btn, _current_tab == &"rpg")

func open_pc(initial_tab: StringName = &"messages") -> void:
	_physical_sport_shop_mode = false
	_real_estate_shop_mode = false
	tab_msg_btn.visible = true
	tab_quest_btn.visible = true
	tab_social_btn.visible = true
	if _tab_pay_btn != null:
		_tab_pay_btn.visible = true
		var unp: int = GameState.get_unpaid_bills_total()
		_tab_pay_btn.text = "Odeme!" if unp > 0 else "Odeme"
	tab_league_btn.visible = true
	tab_shop_btn.visible = true
	tab_rpg_btn.visible = true
	tab_shop_btn.text = "Magaza"
	tab_rpg_btn.text = "RPG(+%d)" % GameState.free_stat_points if GameState.free_stat_points > 0 else "RPG"
	visible = true
	shop_feedback_label.visible = false
	if _payments_feedback_lbl != null:
		_payments_feedback_lbl.visible = false
	main_menu_btn.visible = false
	retire_export_btn.disabled = false

	if QuestDirector.has_available_trigger_at("home_pc_messages"):
		pc_quest_btn.visible = true
		pc_quest_btn.text = "[!] YENI ACIL MESAJI OKU!"
	else:
		pc_quest_btn.visible = false
	_refresh_pc_action_bar()
	_show_tab(initial_tab)

func open_pc_to_tab(tab: StringName) -> void:
	open_pc(tab)

func open_physical_sport_shop() -> void:
	_physical_sport_shop_mode = true
	_real_estate_shop_mode = false
	tab_msg_btn.visible = false
	tab_quest_btn.visible = false
	tab_social_btn.visible = false
	if _tab_pay_btn != null:
		_tab_pay_btn.visible = false
	tab_league_btn.visible = false
	tab_rpg_btn.visible = false
	tab_shop_btn.visible = true
	tab_shop_btn.text = "KRAMPON & SPOR MAGAZASI"
	pc_quest_btn.visible = false
	visible = true
	shop_feedback_label.visible = false
	_refresh_pc_action_bar()
	_show_tab(&"shop")

func open_real_estate_shop() -> void:
	_physical_sport_shop_mode = false
	_real_estate_shop_mode = true
	tab_msg_btn.visible = false
	tab_quest_btn.visible = false
	tab_social_btn.visible = false
	if _tab_pay_btn != null:
		_tab_pay_btn.visible = false
	tab_league_btn.visible = false
	tab_rpg_btn.visible = false
	tab_shop_btn.visible = true
	tab_shop_btn.text = "EMLAK OFISI — SATILIK EVLER"
	pc_quest_btn.visible = false
	visible = true
	shop_feedback_label.visible = false
	_refresh_pc_action_bar()
	_show_tab(&"shop")

func _show_tab(tab: StringName) -> void:
	SoundFX.play_click()
	_current_tab = tab
	if tab == &"messages":
		GameState.mark_messages_read()
	_refresh_tab_styles()
	pc_content_label.visible = false
	shop_container.visible = false
	rpg_container.visible = false
	if _social_container != null:
		_social_container.visible = false
	if _payments_container != null:
		_payments_container.visible = false

	if tab == &"shop":
		shop_container.visible = true
		_rebuild_shop_list()
		return
	if tab == &"rpg":
		rpg_container.visible = true
		_rebuild_rpg_panel()
		return
	if tab == &"social" and _social_container != null:
		_social_container.visible = true
		_rebuild_social_x_panel()
		return
	if tab == &"payments" and _payments_container != null:
		_payments_container.visible = true
		_rebuild_payments_panel()
		return

	pc_content_label.visible = true
	var lines := PackedStringArray()
	match tab:
		&"messages":
			var debt_txt: String = (" | [color=#ff6b6b]BORC: %d TL (Vade: H%d)[/color]" % [GameState.debt, GameState.debt_due_week]) if GameState.debt > 0 else ""
			lines.append("[color=#ffe66d]Kadro: %s | Form: %s | Stres: %%%d | Haftalik Kira: %d TL%s[/color]" % [
				GameState.get_squad_role_label(), GameState.get_form_arrow(), roundi(GameState.stress), GameState.weekly_living_cost, debt_txt
			])
			lines.append("[color=#70e1ff][b]=== GELEN MESAJLAR ===[/b][/color]")
			for m in GameState.pc_messages:
				lines.append("[color=#ffe66d][b]%s[/b] — %s[/color]\n%s\n" % [str(m.get("sender", "")), str(m.get("title", "")), str(m.get("text", ""))])
		&"quests":
			var snap: Dictionary = QuestDirector.get_journal_snapshot()
			lines.append("[color=#ffe66d][b]=== GUNLUK GOREVLER ===[/b][/color]")
			for d_v in (snap.get("daily", []) as Array):
				var d: Dictionary = d_v as Dictionary
				var d_col: String = "#5cff7a" if bool(d.get("done", false)) else "#ffd166"
				lines.append("[color=%s][b]%s[/b] — %s[/color]\nKonum: %s\n" % [d_col, str(d.get("status_text", "")), str(d.get("title", "")), str(d.get("location", ""))])
			lines.append("[color=#70e1ff][b]=== AKTIF HIKAYELER ===[/b][/color]")
			var act_a: Array = snap.get("active", []) as Array
			if act_a.is_empty():
				lines.append("[color=#9fb0c8]Su an baslamis aktif hikaye yok. Kasabada [!] isaretli yerleri kesfet![/color]\n")
			else:
				for a_v in act_a:
					var a: Dictionary = a_v as Dictionary
					var a_col: String = "#ffe66d" if bool(a.get("ready", false)) else "#8be9fd"
					lines.append("[color=%s][b][%s] %s[/b] (%s)[/color]\nHedef: %s\n" % [a_col, str(a.get("category", "")), str(a.get("title", "")), str(a.get("status", "")), str(a.get("location", ""))])
			var comp_a: Array = snap.get("completed", []) as Array
			if not comp_a.is_empty():
				lines.append("[color=#5cff7a][b]=== TAMAMLANAN HIKAYELER ===[/b][/color]")
				for c_v in comp_a:
					var c: Dictionary = c_v as Dictionary
					lines.append("[color=#8fd6a8]• [%s] %s[/color]" % [str(c.get("category", "")), str(c.get("title", ""))])
		&"social":
			lines.append("[color=#70e1ff][b]=== SOSYAL MEDYA AKISI (Taraftar: %%%d | Medya: %%%d) ===[/b][/color]" % [roundi(GameState.fan_reputation), roundi(GameState.media_reputation)])
			for p in GameState.pc_social_posts:
				lines.append("[color=#ff9e64][b]%s[/b] %s[/color]\n%s\n" % [str(p.get("author", "")), str(p.get("tag", "")), str(p.get("text", ""))])
		&"league":
			lines.append("[color=#70e1ff][b]=== LIG PUAN DURUMU (%s — S%d H%d/%d) ===[/b][/color]" % [GameState.current_country_code, GameState.season, mini(GameState.week, GameState.SEASON_WEEKS), GameState.SEASON_WEEKS])
			var rank: int = 1
			for row in GameState.league_table:
				var col: String = "#5cff7a" if bool(row.get("is_player_club", false)) else "#dce8f5"
				var club_n: String = str(row["name"])
				var crest_d: Dictionary = GameState.get_club_crest_info(club_n)
				var crest_p: String = str(crest_d.get("path", ""))
				var crest_hex: String = (crest_d.get("color", Color.WHITE) as Color).to_html(false)
				var crest_bb: String = ("[img=10x10 color=#%s]%s[/img] " % [crest_hex, crest_p]) if ResourceLoader.exists(crest_p) else ""
				lines.append("%s[color=%s]%d. %s  —  O:%d  AV:%+d  P:%d[/color]" % [crest_bb, col, rank, club_n, int(row["played"]), int(row["gd"]), int(row["pts"])])
				rank += 1
			lines.append("\n[color=#ffe66d][b]=== GOL KRALLIGI YARISI (ILK 5) ===[/b][/color]")
			var scorers: Array[Dictionary] = GameState.get_top_scorers_table()
			var sc_rank: int = 1
			for sc_r in scorers:
				if sc_rank > 5:
					break
				var sc_col: String = "#5cff7a" if bool(sc_r.get("is_player", false)) else "#dce8f5"
				lines.append("[color=%s]%d. %s (%s) — %d Gol | Ort: %.1f | MVP: %d[/color]" % [
					sc_col, sc_rank, str(sc_r["name"]), str(sc_r["club"]), int(sc_r["goals"]), float(sc_r["rating_avg"]), int(sc_r["mvps"])
				])
				sc_rank += 1
			lines.append("\n[color=#ffe66d][b]=== SPOR HABERLERI ===[/b][/color]")
			for n in GameState.pc_news:
				lines.append("[b]%s[/b]\n%s\n" % [str(n.get("headline", "")), str(n.get("text", ""))])

	pc_content_label.text = "\n".join(lines)

func _rebuild_shop_list() -> void:
	for child in shop_list_box.get_children():
		child.queue_free()

	var st: FootballerStats = GameState.get_effective_match_stats()
	var anomaly_txt: String = " [FIZIKSEL ANOMALI!]" if (st != null and st.is_physical_anomaly) else ""
	var stat_line: String = ""
	if st != null:
		stat_line = "\nSUT:%d FAL:%d PAS:%d CAL:%d HIZ:%d (Eff:%d) FIZ:%d%s" % [
			st.shooting, st.curve, st.passing, st.dribbling, st.speed, roundi(st.get_effective_speed()), st.physical, anomaly_txt
		]
	var mode_hint: String = " | (Ev Dekoru icin PC, Yeni Evler icin Emlak Ofisi!)" if _physical_sport_shop_mode else (" | (Aldigin evler Mahallende ve Kuzey Bulvari'nda acilir!)" if _real_estate_shop_mode else "")
	var boot_line: String = " | Aktif Krampon: %s" % GameState.get_boot_display_name()
	shop_header_label.text = "Nakit: %d TL | Maas: %d TL/hf | Pasif: +%d TL/hf%s%s%s" % [
		GameState.cash, GameState.weekly_wage, GameState.passive_weekly_income, boot_line, mode_hint, stat_line
	]

	for item in GameState.shop_catalog:
		var cat: String = str(item.get("category", "equipment"))
		if _physical_sport_shop_mode and cat != "equipment" and cat != "service":
			continue
		if _real_estate_shop_mode and cat != "real_estate" and cat != "furniture":
			continue

		var item_id := StringName(str(item.get("id", "")))
		var is_consumable: bool = bool(item.get("consumable", false))
		var owned: bool = (not is_consumable) and (item_id in GameState.owned_items)
		var price: int = int(item.get("price", 0))

		var row_card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(row_card, "shop_row", Vector4(5.0, 3.0, 5.0, 3.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row_card.add_child(row)

		var icon_path: String = _shop_icon_path(item_id)
		if ResourceLoader.exists(icon_path):
			var icon_rect := TextureRect.new()
			icon_rect.custom_minimum_size = Vector2(16.0, 16.0)
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture = load(icon_path) as Texture2D
			row.add_child(icon_rect)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 5)
		info_lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		info_lbl.text = "[%s] %s — %s" % [_category_label(cat), str(item.get("name", "")), str(item.get("description", ""))]
		row.add_child(info_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(56.0, 0.0)
		buy_btn.add_theme_font_size_override("font_size", 5)
		if owned and GameState.is_boot_item(item_id):
			if GameState.equipped_boots == item_id:
				buy_btn.text = "KUSANILDI"
				buy_btn.disabled = true
				PixelUITheme.apply_primary_button(buy_btn, Vector4(4.0, 2.0, 4.0, 2.0))
				buy_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42, 1.0))
			else:
				buy_btn.text = "KUSAN"
				buy_btn.disabled = false
				PixelUITheme.apply_secondary_button(buy_btn, Vector4(4.0, 2.0, 4.0, 2.0))
				buy_btn.pressed.connect(_on_equip_boots_pressed.bind(item_id))
		elif owned:
			buy_btn.text = "ALINDI"
			buy_btn.disabled = true
			PixelUITheme.apply_secondary_button(buy_btn, Vector4(4.0, 2.0, 4.0, 2.0))
		else:
			buy_btn.text = "%d TL" % price
			buy_btn.disabled = (GameState.cash < price)
			PixelUITheme.apply_primary_button(buy_btn, Vector4(4.0, 2.0, 4.0, 2.0))
			buy_btn.pressed.connect(_on_buy_item_pressed.bind(item_id))
		row.add_child(buy_btn)

		shop_list_box.add_child(row_card)

func _rebuild_rpg_panel() -> void:
	for c in rpg_list_box.get_children():
		c.queue_free()

	var base_st: FootballerStats = GameState.player_stats
	var eff_st: FootballerStats = GameState.get_effective_match_stats()
	var anomaly_txt: String = " | [FIZIKSEL ANOMALI!]" if (base_st != null and base_st.is_physical_anomaly) else ""
	var sleep_note: String = " | Uyudugunda Dagitilacak Puan: %d!" % GameState.free_stat_points if GameState.free_stat_points > 0 else ""
	rpg_header_label.text = "%s (%d yas) — Seviye %d (XP: %d/%d)%s%s" % [
		GameState.player_name, GameState.player_age, GameState.career_level, GameState.career_xp, GameState.get_xp_for_next_level(), sleep_note, anomaly_txt
	]
	tab_rpg_btn.text = "RPG (+%d)" % GameState.free_stat_points if GameState.free_stat_points > 0 else "RPG"

	# Gridwright 6-Rozetli Kariyer Başarım & Kupa Vitrini
	var ach_hdr := Label.new()
	ach_hdr.text = "=== BASARIM & KUPA VITRINI (%d / %d) ===" % [GameState.unlocked_achievements.size(), GameState.ACHIEVEMENTS.size()]
	ach_hdr.add_theme_font_size_override("font_size", 5)
	ach_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	rpg_list_box.add_child(ach_hdr)

	var ach_grid := GridContainer.new()
	ach_grid.columns = 3
	ach_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_grid.add_theme_constant_override("h_separation", 4)
	ach_grid.add_theme_constant_override("v_separation", 2)
	for meta in GameState.ACHIEVEMENTS:
		var aid: String = str(meta["id"])
		var title: String = str(meta["title"])
		var desc: String = str(meta["desc"])
		var is_unlocked: bool = GameState.has_achievement(aid)

		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 3)
		cell.tooltip_text = "%s\n%s" % [title, desc]

		var badge_path: String = "res://assets/sprites/icons/achievements/%s_%s.png" % [aid, "unlocked" if is_unlocked else "locked"]
		if ResourceLoader.exists(badge_path):
			var b_rect := TextureRect.new()
			b_rect.custom_minimum_size = Vector2(18.0, 18.0)
			b_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			b_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			b_rect.texture = load(badge_path) as Texture2D
			cell.add_child(b_rect)

		var b_lbl := Label.new()
		b_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_lbl.add_theme_font_size_override("font_size", 4)
		b_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56, 1.0) if is_unlocked else Color(0.55, 0.62, 0.72, 1.0))
		b_lbl.text = title
		cell.add_child(b_lbl)

		ach_grid.add_child(cell)
	rpg_list_box.add_child(ach_grid)

	if not GameState.earned_trophies.is_empty():
		var tr_hdr := Label.new()
		tr_hdr.text = "=== KAZANILAN KUPALAR (%d) ===" % GameState.earned_trophies.size()
		tr_hdr.add_theme_font_size_override("font_size", 5)
		tr_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34, 1.0))
		rpg_list_box.add_child(tr_hdr)

		var tr_grid := GridContainer.new()
		tr_grid.columns = 2
		tr_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr_grid.add_theme_constant_override("h_separation", 4)
		tr_grid.add_theme_constant_override("v_separation", 2)
		for tr_v in GameState.earned_trophies:
			var tr: Dictionary = tr_v as Dictionary
			var tr_row := HBoxContainer.new()
			tr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tr_row.add_theme_constant_override("separation", 3)
			var tp: String = "res://assets/sprites/props/story/%s.png" % str(tr.get("id", "trophy_gold"))
			if ResourceLoader.exists(tp):
				var tr_ic := TextureRect.new()
				tr_ic.custom_minimum_size = Vector2(14.0, 14.0)
				tr_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr_ic.texture = load(tp) as Texture2D
				tr_row.add_child(tr_ic)
			var tr_lbl := Label.new()
			tr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tr_lbl.add_theme_font_size_override("font_size", 4)
			tr_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0))
			tr_lbl.text = "S%d %s (%s)" % [int(tr.get("season", 1)), str(tr.get("title", "Kupa")), str(tr.get("club", ""))]
			tr_row.add_child(tr_lbl)
			tr_grid.add_child(tr_row)
		rpg_list_box.add_child(tr_grid)

	var stat_hdr := Label.new()
	stat_hdr.text = "=== FUTBOLCU OZELLIKLERI ==="
	stat_hdr.add_theme_font_size_override("font_size", 5)
	stat_hdr.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0, 1.0))
	rpg_list_box.add_child(stat_hdr)

	if base_st != null:
		for meta in RPG_STATS:
			var k: String = str(meta["key"])
			var cur_val: int = int(base_st.get(k))
			var eff_val: int = int(eff_st.get(k)) if eff_st != null else cur_val
			var boot_diff: int = eff_val - cur_val
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)

			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 5)
			var xp_cur: float = float(GameState.skill_xp.get(k, 0.0))
			var xp_th: float = GameState.get_skill_xp_threshold(k)
			var xp_pct: int = clampi(roundi((xp_cur / maxf(xp_th, 1.0)) * 100.0), 0, 99)
			lbl.text = "%s  [Ustalik %%%d]" % [str(meta["label"]), xp_pct]
			row.add_child(lbl)

			var val_lbl := Label.new()
			val_lbl.custom_minimum_size = Vector2(44.0, 0.0)
			val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			val_lbl.add_theme_font_size_override("font_size", 5)
			val_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0) if boot_diff > 0 else Color(1.0, 0.92, 0.42, 1.0))
			val_lbl.text = ("%d (+%d)" % [cur_val, boot_diff]) if boot_diff > 0 else str(cur_val)
			row.add_child(val_lbl)

			if GameState.free_stat_points > 0 and cur_val < 100:
				var plus_btn := Button.new()
				plus_btn.text = "+1"
				plus_btn.custom_minimum_size = Vector2(22.0, 0.0)
				plus_btn.add_theme_font_size_override("font_size", 5)
				PixelUITheme.apply_primary_button(plus_btn, Vector4(3.0, 1.0, 3.0, 1.0))
				plus_btn.pressed.connect(_on_spend_rpg_point.bind(k))
				row.add_child(plus_btn)

			rpg_list_box.add_child(row)

	var countries_str: String = ", ".join(GameState.countries_played)
	legacy_summary_label.text = "KARIYER MUZESI: %d Sezon | %d Mac | %d Gol | %d Asist | %d MVP | %d Kupa | Ulkeler: [%s]" % [
		GameState.season, GameState.career_total_matches, GameState.career_total_goals, GameState.career_total_assists, GameState.career_mvp_count, GameState.career_trophies, countries_str
	]

func _on_spend_rpg_point(stat_key: String) -> void:
	GameState.spend_stat_point(stat_key)
	_rebuild_rpg_panel()

func _on_retire_export_pressed() -> void:
	SoundFX.play_whistle()
	var exported_path: String = GameState.export_career_legacy()
	retire_export_btn.disabled = true
	main_menu_btn.visible = true
	legacy_summary_label.modulate = Color(1.0, 0.92, 0.38, 1.0)
	legacy_summary_label.text = "EMEKLI OLDUN! Efsane kariyerin devam oyunu icin disa aktarildi:\n%s" % exported_path

func _on_return_main_menu() -> void:
	SceneTransition.change_scene(MAIN_MENU_PATH, "circles_centre", 0.26)

func _shop_icon_path(item_id: StringName) -> String:
	match item_id:
		&"boots_power": return "res://assets/sprites/icons/shop/boots_power.png"
		&"boots_curve": return "res://assets/sprites/icons/shop/boots_curve.png"
		&"boots_carbon": return "res://assets/sprites/icons/shop/boots_carbon.png"
		&"physio_session": return "res://assets/sprites/icons/status/buff_regen.png"
		&"ortho_bed": return "res://assets/sprites/props/bed.png"
		&"home_arcade_tv": return "res://assets/sprites/props/arcade_tv.png"
		&"home_gym_corner": return "res://assets/sprites/props/home_gym.png"
		&"home_trophy_shelf": return "res://assets/sprites/icons/shop/trophy_icon.png"
		&"pr_agency": return "res://assets/sprites/icons/shop/pr_agency.png"
		&"cafe_share": return "res://assets/sprites/icons/shop/coffee.png"
		&"shop_partnership": return "res://assets/sprites/icons/shop/shop_partnership.png"
		&"sport_coupe": return "res://assets/sprites/props/car_red_right.png"
		&"home_upgrade_1": return "res://assets/sprites/props/bed.png"
		&"home_upgrade_garden": return "res://assets/sprites/props/bed.png"
		&"home_upgrade_2": return "res://assets/sprites/icons/shop/trophy_icon.png"
		_: return "res://assets/sprites/icons/hud/star.png"

func _category_label(cat: String) -> String:
	match cat:
		"equipment": return "EKIPMAN"
		"service": return "SAGLIK/PR"
		"lifestyle": return "YASAM"
		"furniture": return "EV DEKOR"
		"real_estate": return "EMLAK"
		"investment": return "YATIRIM"
		_: return "DIGER"

func _on_equip_boots_pressed(item_id: StringName) -> void:
	if GameState.equip_boots(item_id):
		shop_feedback_label.visible = true
		shop_feedback_label.text = "Aktif Krampon: %s (%s)" % [GameState.get_boot_display_name(item_id), GameState.get_boot_short_perk(item_id)]
		shop_feedback_label.modulate = Color(0.45, 0.96, 1.0, 1.0)
		_rebuild_shop_list()

func _on_buy_item_pressed(item_id: StringName) -> void:
	var res: Dictionary = GameState.purchase_shop_item(item_id)
	shop_feedback_label.visible = true
	shop_feedback_label.text = str(res.get("message", ""))
	shop_feedback_label.modulate = Color(0.45, 1.0, 0.58, 1.0) if bool(res.get("ok", false)) else Color(1.0, 0.45, 0.38, 1.0)
	_rebuild_shop_list()
	if bool(res.get("ok", false)) and item_id in [&"home_upgrade_1", &"home_upgrade_garden", &"home_upgrade_2", &"home_arcade_tv", &"home_gym_corner", &"home_trophy_shelf"]:
		home_upgraded.emit()

func _on_pc_quest_pressed() -> void:
	var pkt: Dictionary = QuestDirector.check_location_trigger("home_pc_messages", false)
	if not pkt.is_empty():
		visible = false
		quest_packet_triggered.emit(pkt)

func _on_close_pressed() -> void:
	SoundFX.play_click()
	visible = false
	closed.emit()

func _rebuild_social_x_panel() -> void:
	if _social_list_box == null:
		return
	for c in _social_list_box.get_children():
		c.queue_free()

	var sent: Dictionary = GameState.get_fan_sentiment_info()
	if _fan_status_lbl != null:
		_fan_status_lbl.text = "X GUNDEM  |  Taraftar: %s (%%%d) | Medya: %%%d" % [
			str(sent["label"]), roundi(GameState.fan_reputation), roundi(GameState.media_reputation)
		]
		_fan_status_lbl.add_theme_color_override("font_color", Color.from_string(str(sent["color"]), Color.WHITE))
	if _fan_bar != null:
		_fan_bar.value = GameState.fan_reputation
		_fan_bar.modulate = Color.from_string(str(sent["color"]), Color.WHITE)

	if GameState.is_internet_cut():
		var warn := PanelContainer.new()
		PixelUITheme.apply_modern_panel(warn, "shop_row", Vector4(6.0, 4.0, 6.0, 4.0))
		var wl := Label.new()
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.add_theme_font_size_override("font_size", 6)
		wl.add_theme_color_override("font_color", Color(0.86, 0.16, 0.18, 1.0))
		wl.text = "INTERNET BAGLANTISI KESIK!\nEv Interneti faturan gecikti. X akisina erismek icin 'Odeme' sekmesinden interneti ode!"
		warn.add_child(wl)
		_social_list_box.add_child(warn)
		return

	# Trend Hashtag Bandi + Taraftar Dusus Uyarisi
	var trend_lbl := Label.new()
	var club_tag: String = "#" + GameState.current_club_name.replace(" ", "")
	var mood_tag: String = "#YildizDoguyor" if GameState.fan_reputation >= 65.0 else ("#TaraftarTepkili" if GameState.fan_reputation < 38.0 else "#MacGunu")
	trend_lbl.text = "TRENDLER: %s   %s   #SuperLig   — %s" % [club_tag, mood_tag, str(sent["desc"])]
	trend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trend_lbl.add_theme_font_size_override("font_size", 5)
	trend_lbl.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0, 1.0))
	_social_list_box.add_child(trend_lbl)

	for i in range(mini(GameState.pc_social_posts.size(), 14)):
		var p: Dictionary = GameState.pc_social_posts[i]
		var card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(card, "shop_row", Vector4(5.0, 3.0, 5.0, 3.0))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var top_r := HBoxContainer.new()
		vb.add_child(top_r)
		var auth_lbl := Label.new()
		var ver_tag: String = " [v]" if bool(p.get("verified", false)) else ""
		auth_lbl.text = "%s%s   %s" % [str(p.get("author", "@Taraftar")), ver_tag, str(p.get("tag", ""))]
		auth_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		auth_lbl.add_theme_font_size_override("font_size", 5)
		auth_lbl.add_theme_color_override("font_color", Color(0.10, 0.34, 0.62, 1.0))
		top_r.add_child(auth_lbl)

		var like_btn := Button.new()
		var is_liked: bool = bool(p.get("liked", false))
		var likes_cnt: int = int(p.get("likes", 14))
		like_btn.text = "♥ %d" % likes_cnt
		like_btn.add_theme_font_size_override("font_size", 5)
		if is_liked:
			PixelUITheme.apply_primary_button(like_btn, Vector4(4.0, 1.0, 4.0, 1.0))
			like_btn.add_theme_color_override("font_color", Color(1.0, 0.45, 0.65, 1.0))
		else:
			PixelUITheme.apply_secondary_button(like_btn, Vector4(4.0, 1.0, 4.0, 1.0))
		var cap_idx: int = i
		like_btn.pressed.connect(func() -> void:
			SoundFX.play_click()
			GameState.toggle_like_social_post(cap_idx)
			_rebuild_social_x_panel()
		)
		top_r.add_child(like_btn)

		var body_lbl := Label.new()
		body_lbl.text = str(p.get("text", ""))
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 5)
		body_lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		vb.add_child(body_lbl)
		_social_list_box.add_child(card)

func _rebuild_payments_panel() -> void:
	if _payments_list_box == null:
		return
	for c in _payments_list_box.get_children():
		c.queue_free()

	var unpaid: int = GameState.get_unpaid_bills_total()
	var hdr_lbl := Label.new()
	hdr_lbl.text = "Nakit: %d TL  |  Haftalik Maas: %d TL  |  Kalan Fatura: %d TL  |  Borc: %d TL" % [
		GameState.cash, GameState.weekly_wage, unpaid, GameState.debt
	]
	hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_lbl.add_theme_font_size_override("font_size", 5)
	hdr_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0, 1.0))
	_payments_list_box.add_child(hdr_lbl)

	for b in GameState.pending_bills:
		var bid: String = str(b.get("id", ""))
		var paid: bool = bool(b.get("paid", false))
		var overdue: int = int(b.get("overdue_weeks", 0))
		var amt: int = int(b.get("amount", 0))

		var card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(card, "shop_row", Vector4(5.0, 3.0, 5.0, 3.0))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		card.add_child(hb)

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", 5)
		info.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		var status_str: String = "ODENDI ✓" if paid else ("GECIKTI (%d Hf)!" % overdue if overdue > 0 else "Hafta %d" % int(b.get("due_week", GameState.week)))
		info.text = "%s — %d TL  [%s]" % [str(b.get("title", "Fatura")), amt, status_str]
		hb.add_child(info)

		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(54.0, 0.0)
		pbtn.add_theme_font_size_override("font_size", 5)
		if paid:
			pbtn.text = "ODENDI"
			pbtn.disabled = true
			PixelUITheme.apply_secondary_button(pbtn, Vector4(4.0, 2.0, 4.0, 2.0))
		else:
			pbtn.text = "Ode (%d)" % amt
			pbtn.disabled = (GameState.cash < amt)
			PixelUITheme.apply_primary_button(pbtn, Vector4(4.0, 2.0, 4.0, 2.0))
			var cap_bid: String = bid
			pbtn.pressed.connect(func() -> void:
				var r: Dictionary = GameState.pay_bill(cap_bid)
				_payments_feedback_lbl.visible = true
				_payments_feedback_lbl.text = str(r.get("message", ""))
				_payments_feedback_lbl.modulate = Color(0.45, 1.0, 0.62, 1.0) if bool(r.get("ok", false)) else Color(1.0, 0.45, 0.38, 1.0)
				if bool(r.get("ok", false)):
					SoundFX.play_cash()
				else:
					SoundFX.play_error()
				_rebuild_payments_panel()
			)
		hb.add_child(pbtn)
		_payments_list_box.add_child(card)

	if unpaid > 0:
		var all_btn := Button.new()
		all_btn.text = "TUM FATURALARI TEK TIKLA ODE (-%d TL)" % unpaid
		all_btn.disabled = (GameState.cash < unpaid)
		all_btn.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_primary_button(all_btn, Vector4(6.0, 2.0, 6.0, 2.0))
		all_btn.pressed.connect(func() -> void:
			var ra: Dictionary = GameState.pay_all_bills()
			_payments_feedback_lbl.visible = true
			_payments_feedback_lbl.text = str(ra.get("message", ""))
			_payments_feedback_lbl.modulate = Color(0.45, 1.0, 0.62, 1.0) if bool(ra.get("ok", false)) else Color(1.0, 0.45, 0.38, 1.0)
			if bool(ra.get("ok", false)):
				SoundFX.play_cash()
			else:
				SoundFX.play_error()
			_rebuild_payments_panel()
		)
		_payments_list_box.add_child(all_btn)
