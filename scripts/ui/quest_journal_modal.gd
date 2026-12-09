class_name QuestJournalModal
extends Control

signal closed()

const COZY_JOURNAL_ICON_PATH: String = "res://assets/sprites/icons/ui_cozy/journal.png"
const FALLBACK_JOURNAL_ICON_PATH: String = "res://assets/sprites/icons/hud/quest_book.png"

var _card: PanelContainer = null
var _tab_daily_btn: Button = null
var _tab_active_btn: Button = null
var _tab_done_btn: Button = null
var _list_box: VBoxContainer = null
var _footer_lbl: Label = null
var _current_tab: StringName = &"daily"
var _snapshot: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.68)
	add_child(dim)

	_card = PanelContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.offset_left = -142.0
	_card.offset_top = -78.0
	_card.offset_right = 142.0
	_card.offset_bottom = 78.0
	PixelUITheme.apply_modern_panel(_card, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_card.add_child(vbox)

	# Üst başlık
	var hdr := HBoxContainer.new()
	hdr.name = "HeaderRow"
	hdr.add_theme_constant_override("separation", 4)
	vbox.add_child(hdr)

	var icon_path: String = COZY_JOURNAL_ICON_PATH if ResourceLoader.exists(COZY_JOURNAL_ICON_PATH) else FALLBACK_JOURNAL_ICON_PATH
	if ResourceLoader.exists(icon_path):
		var book_ic := TextureRect.new()
		book_ic.name = "HeaderIcon"
		book_ic.texture = load(icon_path) as Texture2D
		book_ic.custom_minimum_size = Vector2(12.0, 12.0)
		book_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		book_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		book_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		book_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		book_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_child(book_ic)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 6)
	title_lbl.add_theme_color_override("font_color", PixelUITheme.INK_TITLE)
	title_lbl.text = "GOREV DEFTERI"
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Kapat [G]"
	close_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(close_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	close_btn.pressed.connect(close_journal)
	hdr.add_child(close_btn)

	# 3 Sekme: Gunluk / Aktif Hikayeler / Tamamlanan
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	vbox.add_child(tabs)

	_tab_daily_btn = Button.new()
	_tab_daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_daily_btn.add_theme_font_size_override("font_size", 5)
	_tab_daily_btn.text = "Gunluk"
	_tab_daily_btn.pressed.connect(func() -> void: _select_tab(&"daily"))
	tabs.add_child(_tab_daily_btn)

	_tab_active_btn = Button.new()
	_tab_active_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_active_btn.add_theme_font_size_override("font_size", 5)
	_tab_active_btn.text = "Aktif Hikayeler"
	_tab_active_btn.pressed.connect(func() -> void: _select_tab(&"active"))
	tabs.add_child(_tab_active_btn)

	_tab_done_btn = Button.new()
	_tab_done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_done_btn.add_theme_font_size_override("font_size", 5)
	_tab_done_btn.text = "Tamamlanan"
	_tab_done_btn.pressed.connect(func() -> void: _select_tab(&"completed"))
	tabs.add_child(_tab_done_btn)

	# Kaydırılabilir Görev Listesi
	var inset := PanelContainer.new()
	inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	PixelUITheme.apply_inset_panel(inset, Vector4(4.0, 4.0, 4.0, 4.0))
	vbox.add_child(inset)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inset.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_list_box)

	_footer_lbl = Label.new()
	_footer_lbl.add_theme_font_size_override("font_size", 5)
	_footer_lbl.add_theme_color_override("font_color", PixelUITheme.INK_MUTED)
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.text = "[G]/[J] kapat  ·  Baslamamis hikayeler kasabada [!] ile kesfedilir."
	vbox.add_child(_footer_lbl)

func open_journal(initial_tab: StringName = &"") -> void:
	SoundFX.play_text_advance()
	_snapshot = QuestDirector.get_journal_snapshot()
	var active_arr: Array = _snapshot.get("active", []) as Array
	if initial_tab != &"":
		_current_tab = initial_tab
	elif not active_arr.is_empty():
		var has_ready: bool = false
		for a_v in active_arr:
			if a_v is Dictionary and bool((a_v as Dictionary).get("ready", false)):
				has_ready = true
				break
		_current_tab = &"active" if has_ready else &"daily"
	else:
		_current_tab = &"daily"
	_refresh_tab_headers()
	_rebuild_list()
	visible = true

func close_journal() -> void:
	if not visible:
		return
	SoundFX.play_click()
	visible = false
	closed.emit()

func _select_tab(tab: StringName) -> void:
	SoundFX.play_click()
	_current_tab = tab
	_refresh_tab_headers()
	_rebuild_list()

func _refresh_tab_headers() -> void:
	var daily_arr: Array = _snapshot.get("daily", []) as Array
	var active_arr: Array = _snapshot.get("active", []) as Array
	var done_arr: Array = _snapshot.get("completed", []) as Array
	var daily_pending: int = 0
	for d_v in daily_arr:
		if d_v is Dictionary and not bool((d_v as Dictionary).get("done", false)):
			daily_pending += 1

	_tab_daily_btn.text = "Gunluk (%d)" % daily_pending if daily_pending > 0 else "Gunluk"
	_tab_active_btn.text = "Aktif (%d)" % active_arr.size()
	_tab_done_btn.text = "Biten (%d)" % done_arr.size()

	PixelUITheme.apply_tab_button(_tab_daily_btn, _current_tab == &"daily")
	PixelUITheme.apply_tab_button(_tab_active_btn, _current_tab == &"active")
	PixelUITheme.apply_tab_button(_tab_done_btn, _current_tab == &"completed")

func _rebuild_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()

	match _current_tab:
		&"daily":
			var daily_arr: Array = _snapshot.get("daily", []) as Array
			for item_v in daily_arr:
				if not (item_v is Dictionary):
					continue
				var item: Dictionary = item_v as Dictionary
				var is_done: bool = bool(item.get("done", false))
				var badge_col: Color = Color(0.28, 0.72, 0.38, 1.0) if is_done else Color(0.92, 0.64, 0.14, 1.0)
				var prefix: String = "[TAMAM] " if is_done else "[ ] "
				_add_entry_card(
					prefix + str(item.get("title", "")),
					"Konum: " + str(item.get("location", "")),
					str(item.get("status_text", "")),
					badge_col
				)

		&"active":
			var active_arr: Array = _snapshot.get("active", []) as Array
			if active_arr.is_empty():
				_add_empty_note("Su an baslamis bir hikaye yok.\nKasabadaki [!] isaretli mekanlari ve kisileri kesfederek yeni hikayeler baslatabilirsin.")
			else:
				for item_v in active_arr:
					if not (item_v is Dictionary):
						continue
					var item: Dictionary = item_v as Dictionary
					var is_ready: bool = bool(item.get("ready", false))
					var b_col: Color = Color(0.96, 0.74, 0.16, 1.0) if is_ready else Color(0.26, 0.62, 0.84, 1.0)
					_add_entry_card(
						"[%s] %s" % [str(item.get("category", "HIKAYE")), str(item.get("title", ""))],
						"Hedef: " + str(item.get("location", "")),
						str(item.get("status", "")),
						b_col
					)

		&"completed":
			var done_arr: Array = _snapshot.get("completed", []) as Array
			if done_arr.is_empty():
				_add_empty_note("Henuz tamamlanmis bir hikaye yok.")
			else:
				for item_v in done_arr:
					if not (item_v is Dictionary):
						continue
					var item: Dictionary = item_v as Dictionary
					_add_entry_card(
						"[%s] %s" % [str(item.get("category", "HIKAYE")), str(item.get("title", ""))],
						"Hikaye tamamlandi.",
						"TAMAMLANDI",
						Color(0.28, 0.72, 0.38, 1.0)
					)

func _add_entry_card(title_txt: String, sub_txt: String, badge_txt: String, badge_col: Color) -> void:
	var card := PanelContainer.new()
	PixelUITheme.apply_modern_panel(card, "shop_row", Vector4(5.0, 3.0, 5.0, 3.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)

	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 1)
	row.add_child(left_v)

	var t_lbl := Label.new()
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.add_theme_font_size_override("font_size", 5)
	t_lbl.add_theme_color_override("font_color", PixelUITheme.INK_DARK)
	t_lbl.text = title_txt
	left_v.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_lbl.add_theme_font_size_override("font_size", 5)
	s_lbl.add_theme_color_override("font_color", PixelUITheme.INK_MUTED)
	s_lbl.text = sub_txt
	left_v.add_child(s_lbl)

	var b_lbl := Label.new()
	b_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_lbl.add_theme_font_size_override("font_size", 5)
	b_lbl.add_theme_color_override("font_color", badge_col)
	b_lbl.text = badge_txt
	row.add_child(b_lbl)

	_list_box.add_child(card)

func _add_empty_note(msg: String) -> void:
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", PixelUITheme.INK_MUTED)
	lbl.text = msg
	_list_box.add_child(lbl)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.is_echo():
			if ke.physical_keycode == KEY_G or ke.physical_keycode == KEY_J or ke.physical_keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				close_journal()
