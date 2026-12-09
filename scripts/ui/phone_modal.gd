class_name PhoneModal
extends Control

## [P] tusu ile kasabada veya ic mekanda her an acilabilen kompakt Akilli Telefon arayuzu.
## Mesajlar, Gorevler, X (Taraftar/Sosyal) ve Hizli Fatura Odemeleri tek elde!

signal closed()

var _card: PanelContainer = null
var _status_lbl: Label = null
var _tab_btns: Dictionary = {}
var _body_scroll: ScrollContainer = null
var _body_vbox: VBoxContainer = null
var _feedback_lbl: Label = null
var _current_tab: StringName = &"messages"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.62)
	add_child(dim)

	_card = PanelContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.offset_left = -94.0
	_card.offset_top = -84.0
	_card.offset_right = 94.0
	_card.offset_bottom = 84.0
	PixelUITheme.apply_modern_panel(_card, "panel", Vector4(6.0, 5.0, 6.0, 5.0))
	add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	_card.add_child(vb)

	# Telefon ust durum cubugu
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	vb.add_child(top)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 5)
	_status_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0, 1.0))
	top.add_child(_status_lbl)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(18.0, 0.0)
	close_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(close_btn, Vector4(3.0, 1.0, 3.0, 1.0))
	close_btn.pressed.connect(close_phone)
	top.add_child(close_btn)

	# 4 Sekme: Mesaj | Gorev | X | Odeme
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 2)
	vb.add_child(tab_row)
	_tab_btns.clear()
	var defs: Array[Dictionary] = [
		{ "id": &"messages", "label": "Mesaj" },
		{ "id": &"quests", "label": "Gorev" },
		{ "id": &"social", "label": "X" },
		{ "id": &"payments", "label": "Odeme" },
		{ "id": &"romance", "label": "Iliski" }
	]
	for d in defs:
		var tb := Button.new()
		tb.text = str(d["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 5)
		var cap_id: StringName = d["id"] as StringName
		tb.pressed.connect(func() -> void:
			SoundFX.play_click()
			_show_tab(cap_id)
		)
		tab_row.add_child(tb)
		_tab_btns[cap_id] = tb

	_feedback_lbl = Label.new()
	_feedback_lbl.visible = false
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 5)
	_feedback_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65, 1.0))
	vb.add_child(_feedback_lbl)

	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(frame, Vector4(4.0, 3.0, 4.0, 3.0))
	vb.add_child(frame)

	_body_scroll = ScrollContainer.new()
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_body_scroll)

	_body_vbox = VBoxContainer.new()
	_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vbox.add_theme_constant_override("separation", 3)
	_body_scroll.add_child(_body_vbox)

func open_phone(initial_tab: StringName = &"messages") -> void:
	SoundFX.play_text_advance()
	visible = true
	_feedback_lbl.visible = false
	_show_tab(initial_tab)

func close_phone() -> void:
	if not visible:
		return
	SoundFX.play_click()
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_phone()
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo() and ke.physical_keycode == KEY_P:
			get_viewport().set_input_as_handled()
			close_phone()

func _show_tab(tab: StringName) -> void:
	_current_tab = tab
	if tab == &"messages":
		GameState.mark_messages_read()
	var net_tag: String = "NO-NET" if GameState.is_internet_cut() else "4.5G"
	_status_lbl.text = "%s  |  %s  |  %d TL" % [GameState.get_time_string(), net_tag, GameState.cash]
	for tid_v in _tab_btns.keys():
		var tid: StringName = tid_v as StringName
		PixelUITheme.apply_tab_button(_tab_btns[tid] as Button, tid == tab)
	for c in _body_vbox.get_children():
		c.queue_free()
	if _body_scroll != null:
		_body_scroll.scroll_vertical = 0

	match tab:
		&"messages":
			_fill_messages()
		&"quests":
			_fill_quests()
		&"social":
			_fill_social()
		&"payments":
			_fill_payments()
		&"romance":
			_fill_romance()

func _make_trait_pill(text_val: String, state_kind: StringName) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0

	var font_col: Color = Color(0.56, 0.64, 0.75, 0.95)
	if state_kind == &"trait1":
		sb.bg_color = Color(0.10, 0.22, 0.34, 0.96)
		sb.border_color = Color(0.42, 0.80, 1.0, 0.96)
		font_col = Color(0.84, 0.96, 1.0, 1.0)
	elif state_kind == &"trait2":
		sb.bg_color = Color(0.26, 0.20, 0.08, 0.96)
		sb.border_color = Color(0.99, 0.82, 0.36, 0.98)
		font_col = Color(1.0, 0.94, 0.72, 1.0)
	else:
		sb.bg_color = Color(0.08, 0.11, 0.17, 0.92)
		sb.border_color = Color(0.28, 0.36, 0.48, 0.85)
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	if ui_font != null:
		lbl.add_theme_font_override("font", ui_font)
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", font_col)
	pill.add_child(lbl)
	return pill

func _create_trait_badges_row(npc: NPCProfile) -> HBoxContainer:
	var info: Dictionary = UniverseDB.get_npc_trait_badge_info(npc)
	var row := HBoxContainer.new()
	row.name = "TraitBadgesRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)

	var p1: PanelContainer = _make_trait_pill(
		str(info.get("trait1_label", "???")),
		&"trait1" if bool(info.get("trait1_unlocked", false)) else &"locked"
	)
	p1.name = "TraitBadge1"
	row.add_child(p1)

	var dot := Label.new()
	dot.text = "·"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	if ui_font != null:
		dot.add_theme_font_override("font", ui_font)
	dot.add_theme_font_size_override("font_size", 5)
	dot.add_theme_color_override("font_color", Color(0.55, 0.65, 0.78, 0.85))
	row.add_child(dot)

	var p2: PanelContainer = _make_trait_pill(
		str(info.get("trait2_label", "???")),
		&"trait2" if bool(info.get("trait2_unlocked", false)) else &"locked"
	)
	p2.name = "TraitBadge2"
	row.add_child(p2)
	return row

func _add_card_text(bbcode: String) -> void:
	var pnl := PanelContainer.new()
	PixelUITheme.apply_modern_panel(pnl, "shop_row", Vector4(4.0, 2.0, 4.0, 2.0))
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.add_theme_font_size_override("normal_font_size", 5)
	rtl.add_theme_font_size_override("bold_font_size", 5)
	rtl.add_theme_color_override("default_color", PixelUITheme.INK_DARK)
	rtl.text = bbcode
	pnl.add_child(rtl)
	_body_vbox.add_child(pnl)

func _fill_messages() -> void:
	if GameState.pc_messages.is_empty():
		_add_card_text("Gelen kutusu bos.")
		return
	for m in GameState.pc_messages:
		var is_dossier: bool = (str(m.get("id", "")) == "cast_dossier")
		if is_dossier:
			_add_card_text("[color=#ffd45c][b]%s[/b][/color] — [b]%s[/b]\n%s" % [
				str(m.get("sender", "")), str(m.get("title", "")), str(m.get("text", ""))
			])
		else:
			_add_card_text("[b]%s[/b] — %s\n%s" % [
				str(m.get("sender", "")), str(m.get("title", "")), str(m.get("text", ""))
			])

func _fill_quests() -> void:
	var snap: Dictionary = QuestDirector.get_journal_snapshot()
	var job_meta: Dictionary = GameState.get_side_job_meta()
	if not job_meta.is_empty():
		_add_card_text("[b]YAN IS VARDIYAN:[/b] %s\nSaat: %s | Yer: %s" % [str(job_meta["title"]), str(job_meta["hours_txt"]), str(job_meta["venue"])])
	for d_v in (snap.get("daily", []) as Array):
		var d: Dictionary = d_v as Dictionary
		var mark: String = "[OK]" if bool(d.get("done", false)) else "[..]"
		_add_card_text("[b]%s %s[/b]\n%s" % [mark, str(d.get("title", "")), str(d.get("location", ""))])
	for a_v in (snap.get("active", []) as Array):
		var a: Dictionary = a_v as Dictionary
		_add_card_text("[b][%s] %s[/b]\nHedef: %s" % [str(a.get("category", "")), str(a.get("title", "")), str(a.get("location", ""))])

func _fill_social() -> void:
	if GameState.is_internet_cut():
		_add_card_text("[b]INTERNET KESIK![/b]\nGecikmis Ev Interneti faturasini Odeme sekmesinden ode.")
		return
	var sent: Dictionary = GameState.get_fan_sentiment_info()
	_add_card_text("[b]TARAFTAR: %s (%%%d)[/b]\n%s" % [str(sent["label"]), roundi(GameState.fan_reputation), str(sent["desc"])])
	var shown: int = 0
	for p in GameState.pc_social_posts:
		if shown >= 8:
			break
		var ver: String = " [v]" if bool(p.get("verified", false)) else ""
		_add_card_text("[b]%s%s[/b] %s\n%s\n[color=#5a6a7d]♥ %d   Yanit %d[/color]" % [
			str(p.get("author", "")), ver, str(p.get("tag", "")), str(p.get("text", "")),
			int(p.get("likes", 18)), int(p.get("replies", 3))
		])
		shown += 1

func _fill_payments() -> void:
	var unpaid: int = GameState.get_unpaid_bills_total()
	_add_card_text("[b]HAFTALIK FATURALAR[/b]\nNakit: %d TL | Kalan Fatura: %d TL | Borc: %d TL" % [GameState.cash, unpaid, GameState.debt])
	for b in GameState.pending_bills:
		var bid: String = str(b.get("id", ""))
		var paid: bool = bool(b.get("paid", false))
		var overdue: int = int(b.get("overdue_weeks", 0))
		var amt: int = int(b.get("amount", 0))
		var row_card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(row_card, "shop_row", Vector4(4.0, 2.0, 4.0, 2.0))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 3)
		row_card.add_child(hb)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		var st_tag: String = "ODENDI" if paid else ("GECIKTI!" if overdue > 0 else "%d TL" % amt)
		lbl.text = "%s (%s)" % [str(b.get("title", "")), st_tag]
		hb.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(36.0, 0.0)
		btn.add_theme_font_size_override("font_size", 5)
		btn.text = "OK" if paid else "Ode"
		btn.disabled = paid or (GameState.cash < amt)
		if not paid and GameState.cash >= amt:
			PixelUITheme.apply_primary_button(btn, Vector4(3.0, 1.0, 3.0, 1.0))
		else:
			PixelUITheme.apply_secondary_button(btn, Vector4(3.0, 1.0, 3.0, 1.0))
		var cap_id: String = bid
		btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.pay_bill(cap_id)
			_feedback_lbl.visible = true
			_feedback_lbl.text = str(res.get("message", ""))
			if bool(res.get("ok", false)):
				SoundFX.play_cash()
			else:
				SoundFX.play_error()
			_show_tab(&"payments")
		)
		hb.add_child(btn)
		_body_vbox.add_child(row_card)
	if unpaid > 0:
		var pay_all := Button.new()
		pay_all.text = "Tumunu Ode (-%d TL)" % unpaid
		pay_all.disabled = (GameState.cash < unpaid)
		pay_all.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_primary_button(pay_all, Vector4(4.0, 2.0, 4.0, 2.0))
		pay_all.pressed.connect(func() -> void:
			var r2: Dictionary = GameState.pay_all_bills()
			_feedback_lbl.visible = true
			_feedback_lbl.text = str(r2.get("message", ""))
			if bool(r2.get("ok", false)):
				SoundFX.play_cash()
			else:
				SoundFX.play_error()
			_show_tab(&"payments")
		)
		_body_vbox.add_child(pay_all)

func _fill_romance() -> void:
	var active_cnt: int = GameState.get_active_dating_partners().size()
	var warn_txt: String = "  [color=#ff6b6b][COKLU ILISKI RISKI!][/color]" if active_cnt >= 2 else ""
	var dossier: Dictionary = UniverseDB.get_cast_dossier_summary()
	_add_card_text(
		"[b]ILISKILER & OZEL KADRO (#%s)[/b]  [color=#ffd45c]Kesif: %d/%d[/color]%s\nBu kariyerin kadrosu sana ozel cekildi. Sohbet ettikce 2 ozellik acilir." % [
			str(dossier.get("cast_code", UniverseDB.cast_code)),
			int(dossier.get("revealed", 0)),
			int(dossier.get("total", 0)),
			warn_txt
		]
	)
	for pid in GameState.ROMANCE_PARTNER_IDS:
		var st: Dictionary = GameState.get_romance_state(pid)
		var npc: NPCProfile = UniverseDB.find_npc_by_id(pid)
		var p_name: String = npc.full_name if npc != null else String(pid)
		var intro: bool = bool(st.get("introduced", false))
		var stage: int = int(st.get("stage", 0))
		var trust_v: int = roundi(float(st.get("trust", 40.0)))
		var jeal_v: int = roundi(float(st.get("jealousy", 0.0)))
		var row_card := PanelContainer.new()
		PixelUITheme.apply_modern_panel(row_card, "shop_row", Vector4(4.0, 2.0, 4.0, 2.0))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		row_card.add_child(vb)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 5)
		lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		if not intro:
			lbl.text = "%s — [Tanisilmadi]\nTakim arkadasinla konusup tanisabilirsin! (%s)" % [p_name, str(st.get("hangout", ""))]
			vb.add_child(lbl)
			if npc != null:
				vb.add_child(_create_trait_badges_row(npc))
		else:
			var jeal_str: String = (" | Kiskanclik: %%%d!" % jeal_v) if jeal_v >= 15 else ""
			lbl.text = "%s [%s]\nGuven: %%%d%s | Yer: %s\nTarz: %s" % [
				p_name, GameState.get_romance_stage_label(stage), trust_v, jeal_str,
				str(st.get("hangout", "")), str(st.get("style", ""))
			]
			vb.add_child(lbl)
			if npc != null:
				vb.add_child(_create_trait_badges_row(npc))
			if stage != 4:
				var call_btn := Button.new()
				var called_today: bool = (int(st.get("last_contact_day", -1)) == GameState.total_days)
				call_btn.text = "Bugun Konusuldu" if called_today else "Ara / Mesaj At (Guven +6)"
				call_btn.disabled = called_today
				call_btn.add_theme_font_size_override("font_size", 5)
				if called_today:
					PixelUITheme.apply_secondary_button(call_btn, Vector4(4.0, 1.0, 4.0, 1.0))
				else:
					PixelUITheme.apply_primary_button(call_btn, Vector4(4.0, 1.0, 4.0, 1.0))
				var cap_pid: StringName = pid
				call_btn.pressed.connect(func() -> void:
					var res: Dictionary = GameState.perform_romance_action(cap_pid, &"call")
					var msg_txt: String = str(res.get("message", ""))
					if bool(res.get("ok", false)):
						var u_info: Dictionary = UniverseDB.record_npc_interaction(cap_pid, 1)
						var new_tags: PackedStringArray = u_info.get("newly_unlocked", PackedStringArray()) as PackedStringArray
						if not new_tags.is_empty():
							msg_txt += " [OZELLIK: %s]" % " · ".join(new_tags)
						SoundFX.play_confirm()
					else:
						SoundFX.play_error()
					_feedback_lbl.visible = true
					_feedback_lbl.text = msg_txt
					_show_tab(&"romance")
				)
				vb.add_child(call_btn)
		_body_vbox.add_child(row_card)

	# Soyunma Odasi & Kasaba Ana Kadrosu (2 karakteristik piksel etiketli)
	var cast_hdr := Label.new()
	cast_hdr.text = "SOYUNMA ODASI & KASABA KADROSU"
	var hdr_font: Font = PixelUITheme.get_crisp_ui_font()
	if hdr_font != null:
		cast_hdr.add_theme_font_override("font", hdr_font)
	cast_hdr.add_theme_font_size_override("font_size", 5)
	cast_hdr.add_theme_color_override("font_color", PixelUITheme.INK_TITLE)
	_body_vbox.add_child(cast_hdr)

	for cid in UniverseDB.PHONE_CAST_ORDER:
		var c_npc: NPCProfile = UniverseDB.find_npc_by_id(cid)
		if c_npc == null:
			continue
		var c_card := PanelContainer.new()
		c_card.name = "CastRow_%s" % String(cid)
		PixelUITheme.apply_modern_panel(c_card, "shop_row", Vector4(4.0, 2.0, 4.0, 2.0))
		var c_vb := VBoxContainer.new()
		c_vb.add_theme_constant_override("separation", 2)
		c_card.add_child(c_vb)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 3)
		c_vb.add_child(top_r)

		var role_lbl: String = UniverseDB.get_tag_label("role", c_npc.role)
		var short_name: String = c_npc.full_name.split(" (")[0]
		if c_npc.shirt_number > 0:
			short_name = "#%d %s" % [c_npc.shirt_number, short_name]
		var name_l := Label.new()
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if hdr_font != null:
			name_l.add_theme_font_override("font", hdr_font)
		name_l.add_theme_font_size_override("font_size", 5)
		name_l.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
		name_l.text = "%s · %s" % [short_name, role_lbl]
		top_r.add_child(name_l)

		var stat_l := Label.new()
		if hdr_font != null:
			stat_l.add_theme_font_override("font", hdr_font)
		stat_l.add_theme_font_size_override("font_size", 5)
		stat_l.add_theme_color_override("font_color", PixelUITheme.INK_MUTED)
		stat_l.text = ("I:%d G:%d" % [roundi(c_npc.affection), roundi(c_npc.pitch_trust)]) if c_npc.is_football_world else ("I:%d" % roundi(c_npc.affection))
		top_r.add_child(stat_l)

		c_vb.add_child(_create_trait_badges_row(c_npc))
		_body_vbox.add_child(c_card)
