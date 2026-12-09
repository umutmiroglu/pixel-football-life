class_name StoryDialogueBox
extends Control

signal finished(transition_to_match: bool)
signal _cutscene_step_done(result: Dictionary)

const TYPE_CPS: float = 30.0

const ACCENT_NPC: Color = Color(0.95, 0.80, 0.36, 0.95)
const ACCENT_PLAYER: Color = Color(0.32, 0.88, 1.0, 0.95)
const ACCENT_ROMANCE: Color = Color(1.0, 0.48, 0.72, 0.95)
const ACCENT_CLUB: Color = Color(0.36, 0.92, 0.56, 0.95)
const ACCENT_NARRATOR: Color = Color(0.58, 0.68, 0.82, 0.90)

@onready var dialogue_card: PanelContainer = %DialogueCard
@onready var nameplate_panel: PanelContainer = %NameplatePanel
@onready var title_pill: PanelContainer = %TitlePill
@onready var portrait_frame: PanelContainer = %PortraitFrame
@onready var dialogue_portrait: CharacterPortrait = %DialoguePortrait
@onready var title_label: Label = %TitleLabel
@onready var speaker_label: Label = %SpeakerLabel
@onready var mood_label: Label = %MoodLabel
@onready var text_scroll: ScrollContainer = %TextScroll
@onready var text_label: Label = %TextLabel
@onready var hint_label: Label = %HintLabel
@onready var choice_panel: PanelContainer = %ChoicePanel
@onready var choice_title_label: Label = %ChoiceTitleLabel
@onready var choice_hint_label: Label = %ChoiceHintLabel
@onready var choices_scroll: ScrollContainer = %ChoicesScroll
@onready var choices_box: VBoxContainer = %ChoicesBox
@onready var next_btn: Button = %NextBtn

var _mode: StringName = &"quest" # &"quest", &"daily", &"bot_chat", &"street_event" veya &"cutscene"
var _packet: Dictionary = {}
var _line_index: int = 0
var _daily_npc: NPCProfile = null
var _pending_match_transition: bool = false
var _daily_done: bool = false
var _street_event_data: Dictionary = {}
var _street_event_done: bool = false
var _pending_followup_quest_id: String = ""
var _choice_buttons: Array[Button] = []
var _choice_raw_texts: Array[String] = []
var _selected_choice_idx: int = 0
var _choice_input_lock: float = 0.0
var _advance_lock: float = 0.0

# Harf harf diyalog (typewriter) & karakter ses tonu durumu
var _typing: bool = false
var _type_full_text: String = ""
var _type_chars: float = 0.0
var _type_last_blip: int = -4
var _type_voice: StringName = &"male"
var _pending_has_choices: bool = false
var _pulse_t: float = 0.0

var _card_sb: StyleBoxFlat = null
var _nameplate_sb: StyleBoxFlat = null
var _portrait_sb: StyleBoxFlat = null
var _choice_panel_sb: StyleBoxFlat = null
var _choice_normal_sb: StyleBoxFlat = null
var _choice_selected_sb: StyleBoxFlat = null
var _choice_pressed_sb: StyleBoxFlat = null
var _crisp_font: Font = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.pressed.connect(_on_next_pressed)
	visibility_changed.connect(_on_visibility_changed)
	text_scroll.gui_input.connect(_on_text_scroll_gui_input)
	_setup_modern_styles()

func _exit_tree() -> void:
	_set_dialogue_music_duck(false)

func _on_visibility_changed() -> void:
	_set_dialogue_music_duck(visible)

func _set_dialogue_music_duck(active: bool) -> void:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("set_music_duck"):
		sm.call("set_music_duck", &"dialogue", active)

func _get_active_type_cps() -> float:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("get_typewriter_cps"):
		return float(sm.call("get_typewriter_cps"))
	return TYPE_CPS

func _build_crisp_dialogue_font() -> Font:
	return PixelUITheme.get_crisp_ui_font()

func _setup_modern_styles() -> void:
	_crisp_font = _build_crisp_dialogue_font()
	if _crisp_font != null:
		for lbl in [text_label, speaker_label, mood_label, title_label, hint_label, choice_title_label, choice_hint_label]:
			if lbl != null:
				lbl.add_theme_font_override("font", _crisp_font)
		next_btn.add_theme_font_override("font", _crisp_font)

	_card_sb = StyleBoxFlat.new()
	_card_sb.bg_color = Color(0.055, 0.082, 0.138, 0.96)
	_card_sb.set_border_width_all(1)
	_card_sb.border_color = ACCENT_NPC
	_card_sb.set_corner_radius_all(3)
	_card_sb.content_margin_left = 6.0
	_card_sb.content_margin_top = 7.0
	_card_sb.content_margin_right = 6.0
	_card_sb.content_margin_bottom = 4.0
	_card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	_card_sb.shadow_size = 3
	_card_sb.shadow_offset = Vector2(0.0, 2.0)
	dialogue_card.add_theme_stylebox_override("panel", _card_sb)

	_nameplate_sb = StyleBoxFlat.new()
	_nameplate_sb.bg_color = Color(0.08, 0.12, 0.20, 0.98)
	_nameplate_sb.border_width_left = 2
	_nameplate_sb.border_width_top = 1
	_nameplate_sb.border_width_right = 1
	_nameplate_sb.border_width_bottom = 1
	_nameplate_sb.border_color = ACCENT_NPC
	_nameplate_sb.set_corner_radius_all(2)
	_nameplate_sb.content_margin_left = 6.0
	_nameplate_sb.content_margin_top = 2.0
	_nameplate_sb.content_margin_right = 6.0
	_nameplate_sb.content_margin_bottom = 2.0
	nameplate_panel.add_theme_stylebox_override("panel", _nameplate_sb)

	_portrait_sb = StyleBoxFlat.new()
	_portrait_sb.bg_color = Color(0.08, 0.12, 0.20, 1.0)
	_portrait_sb.set_border_width_all(1)
	_portrait_sb.border_color = ACCENT_NPC
	_portrait_sb.set_corner_radius_all(2)
	_portrait_sb.content_margin_left = 2.0
	_portrait_sb.content_margin_top = 2.0
	_portrait_sb.content_margin_right = 2.0
	_portrait_sb.content_margin_bottom = 2.0
	portrait_frame.add_theme_stylebox_override("panel", _portrait_sb)

	_choice_panel_sb = StyleBoxFlat.new()
	_choice_panel_sb.bg_color = Color(0.045, 0.070, 0.122, 0.96)
	_choice_panel_sb.set_border_width_all(1)
	_choice_panel_sb.border_color = ACCENT_NPC
	_choice_panel_sb.set_corner_radius_all(3)
	_choice_panel_sb.content_margin_left = 5.0
	_choice_panel_sb.content_margin_top = 3.0
	_choice_panel_sb.content_margin_right = 5.0
	_choice_panel_sb.content_margin_bottom = 3.0
	_choice_panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_choice_panel_sb.shadow_size = 3
	_choice_panel_sb.shadow_offset = Vector2(0.0, 2.0)
	choice_panel.add_theme_stylebox_override("panel", _choice_panel_sb)

	_choice_normal_sb = StyleBoxFlat.new()
	_choice_normal_sb.bg_color = Color(0.085, 0.125, 0.205, 0.94)
	_choice_normal_sb.set_border_width_all(1)
	_choice_normal_sb.border_color = Color(0.28, 0.36, 0.50, 0.78)
	_choice_normal_sb.set_corner_radius_all(2)
	_choice_normal_sb.content_margin_left = 5.0
	_choice_normal_sb.content_margin_top = 2.0
	_choice_normal_sb.content_margin_right = 5.0
	_choice_normal_sb.content_margin_bottom = 2.0

	_choice_selected_sb = StyleBoxFlat.new()
	_choice_selected_sb.bg_color = Color(0.18, 0.23, 0.34, 1.0)
	_choice_selected_sb.border_width_left = 3
	_choice_selected_sb.border_width_top = 1
	_choice_selected_sb.border_width_right = 1
	_choice_selected_sb.border_width_bottom = 1
	_choice_selected_sb.border_color = Color(1.0, 0.86, 0.38, 1.0)
	_choice_selected_sb.set_corner_radius_all(2)
	_choice_selected_sb.content_margin_left = 5.0
	_choice_selected_sb.content_margin_top = 2.0
	_choice_selected_sb.content_margin_right = 5.0
	_choice_selected_sb.content_margin_bottom = 2.0

	_choice_pressed_sb = StyleBoxFlat.new()
	_choice_pressed_sb.bg_color = Color(0.28, 0.34, 0.46, 1.0)
	_choice_pressed_sb.border_width_left = 3
	_choice_pressed_sb.border_width_top = 1
	_choice_pressed_sb.border_width_right = 1
	_choice_pressed_sb.border_width_bottom = 1
	_choice_pressed_sb.border_color = Color(1.0, 0.94, 0.56, 1.0)
	_choice_pressed_sb.set_corner_radius_all(2)
	_choice_pressed_sb.content_margin_left = 5.0
	_choice_pressed_sb.content_margin_top = 2.0
	_choice_pressed_sb.content_margin_right = 5.0
	_choice_pressed_sb.content_margin_bottom = 2.0

	var next_norm := StyleBoxFlat.new()
	next_norm.bg_color = Color(0.14, 0.34, 0.22, 0.96)
	next_norm.set_border_width_all(1)
	next_norm.border_color = Color(0.42, 0.86, 0.54, 0.95)
	next_norm.set_corner_radius_all(2)
	next_norm.content_margin_left = 6.0
	next_norm.content_margin_top = 1.0
	next_norm.content_margin_right = 6.0
	next_norm.content_margin_bottom = 1.0
	var next_hov := next_norm.duplicate() as StyleBoxFlat
	next_hov.bg_color = Color(0.20, 0.48, 0.30, 1.0)
	next_hov.border_color = Color(1.0, 0.90, 0.48, 1.0)
	next_btn.add_theme_stylebox_override("normal", next_norm)
	next_btn.add_theme_stylebox_override("hover", next_hov)
	next_btn.add_theme_stylebox_override("focus", next_hov)
	next_btn.add_theme_stylebox_override("pressed", next_hov)
	next_btn.add_theme_color_override("font_color", Color(0.98, 1.0, 0.94, 1.0))
	next_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.62, 1.0))
	next_btn.add_theme_color_override("font_focus_color", Color(1.0, 0.96, 0.62, 1.0))

	_style_thin_scrollbar(text_scroll)
	_style_thin_scrollbar(choices_scroll)

func _style_thin_scrollbar(sc: ScrollContainer) -> void:
	if sc == null:
		return
	var vbar: VScrollBar = sc.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size = Vector2(4.0, 0.0)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.05, 0.09, 0.82)
	track.set_corner_radius_all(1)
	track.content_margin_left = 2.0
	track.content_margin_right = 2.0
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.62, 0.56, 0.36, 0.85)
	grab.set_corner_radius_all(1)
	var grab_hl := StyleBoxFlat.new()
	grab_hl.bg_color = Color(0.98, 0.84, 0.38, 1.0)
	grab_hl.set_corner_radius_all(1)
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.add_theme_stylebox_override("grabber", grab)
	vbar.add_theme_stylebox_override("grabber_highlight", grab_hl)
	vbar.add_theme_stylebox_override("grabber_pressed", grab_hl)

func _apply_speaker_accent(spk_key: String, npc_ref: NPCProfile = null) -> void:
	var k: String = spk_key.to_lower().strip_edges()
	var col: Color = ACCENT_NPC
	if k == "player":
		col = ACCENT_PLAYER
	elif k == "narrator" or k == "system":
		col = ACCENT_NARRATOR
	elif (npc_ref != null and npc_ref.is_romantic_partner) or k in ["barista", "romance_reporter", "romance_musician"]:
		col = ACCENT_ROMANCE
	elif k in ["coach", "captain"] or (npc_ref != null and npc_ref.role in [&"coach", &"captain"]):
		col = ACCENT_CLUB

	if _card_sb != null:
		_card_sb.border_color = col
	if _nameplate_sb != null:
		_nameplate_sb.border_color = col
	if _portrait_sb != null:
		_portrait_sb.border_color = col
	if _choice_panel_sb != null:
		_choice_panel_sb.border_color = Color(col.r, col.g, col.b, 0.88)
	speaker_label.add_theme_color_override("font_color", col if k != "narrator" else Color(0.84, 0.90, 0.98, 1.0))

func _animate_open() -> void:
	dialogue_card.modulate.a = 0.0
	nameplate_panel.modulate.a = 0.0
	title_pill.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(dialogue_card, "modulate:a", 1.0, 0.14)
	tw.tween_property(nameplate_panel, "modulate:a", 1.0, 0.14)
	tw.tween_property(title_pill, "modulate:a", 1.0, 0.16)

func _update_title_pill(raw_title: String) -> void:
	var clean: String = raw_title.strip_edges()
	if clean.is_empty():
		title_pill.visible = false
	else:
		title_pill.visible = true
		if clean.length() > 36:
			var cut: String = clean.left(34)
			var last_sp: int = cut.rfind(" ")
			if last_sp >= 18:
				cut = cut.left(last_sp)
			clean = cut.strip_edges() + ".."
		title_label.text = clean

func _process(delta: float) -> void:
	if not visible:
		return
	if _choice_input_lock > 0.0:
		_choice_input_lock = maxf(_choice_input_lock - delta, 0.0)
	if _advance_lock > 0.0:
		_advance_lock = maxf(_advance_lock - delta, 0.0)
	_pulse_t += delta
	if next_btn.visible and not _typing:
		next_btn.modulate = Color(1.0, 1.0, 1.0, 0.86 + 0.14 * sin(_pulse_t * 6.5))
	elif next_btn.visible:
		next_btn.modulate = Color.WHITE

	if not _typing:
		return
	var cps: float = _get_active_type_cps()
	if cps <= 0.0:
		_finish_typewriter()
		return
	_type_chars += cps * delta
	var target_c: int = mini(int(floor(_type_chars)), _type_full_text.length())
	if target_c != text_label.visible_characters:
		text_label.visible_characters = target_c
		if text_scroll != null:
			var vbar: VScrollBar = text_scroll.get_v_scroll_bar()
			if vbar != null:
				text_scroll.scroll_vertical = int(vbar.max_value)
		if target_c > 0 and target_c - _type_last_blip >= 3:
			var ch: String = _type_full_text.substr(target_c - 1, 1)
			if ch != " " and ch != "." and ch != ",":
				_type_last_blip = target_c
				SoundFX.play_voice_blip(_type_voice)
	if target_c >= _type_full_text.length():
		_finish_typewriter()

func _start_typewriter(full_text: String, voice_kind: StringName, has_choices: bool) -> void:
	_type_full_text = full_text
	_type_voice = voice_kind
	_type_chars = 0.0
	_type_last_blip = -4
	_pending_has_choices = has_choices
	_advance_lock = 0.22
	text_label.text = full_text
	if text_scroll != null:
		text_scroll.scroll_vertical = 0
	if _get_active_type_cps() <= 0.0:
		_finish_typewriter()
		return
	text_label.visible_characters = 0
	_typing = true
	choice_panel.visible = false
	next_btn.visible = true
	next_btn.text = "Atla >>"
	hint_label.text = "[Space / Tikla] Hizlandir"

func _finish_typewriter() -> void:
	_typing = false
	_advance_lock = 0.28
	text_label.visible_characters = -1
	if _pending_has_choices and not _choice_buttons.is_empty():
		_choice_input_lock = 0.14
		_show_choice_drawer()
		next_btn.visible = false
		var can_esc: bool = (_mode == &"daily" or _mode == &"bot_chat")
		hint_label.text = "[W/S] Sec · [1-%d / E / Tikla] Onayla%s" % [mini(_choice_buttons.size(), 9), " · [ESC] Kapat" if can_esc else ""]
		_select_choice_index(0)
	else:
		choice_panel.visible = false
		next_btn.visible = true
		if (_mode == &"daily" or _mode == &"bot_chat") and _daily_done:
			next_btn.text = "Kapat [X]"
			hint_label.text = "[Space / E / Tikla] Kapat"
		elif _mode == &"street_event":
			if _street_event_done:
				next_btn.text = "Devam >>" if not _pending_followup_quest_id.is_empty() else "Kapat [X]"
				hint_label.text = "[Space / E / Tikla]"
			else:
				next_btn.text = "Devam >>"
				hint_label.text = "[Space / E / Tikla] Devam"
		elif _mode == &"cutscene":
			next_btn.text = "Devam >>"
			hint_label.text = "[Space / E / Tikla] Devam"
		else:
			var lines: Array = _packet.get("dialogue", [])
			var is_last: bool = (_line_index >= lines.size() - 1)
			next_btn.text = "Tamamla" if is_last else "Devam >>"
			hint_label.text = "[Space / E / Tikla]"

func _show_choice_drawer() -> void:
	var count: int = _choice_buttons.size()
	choice_title_label.text = "SECIMINI YAP (%d/%d)" % [_selected_choice_idx + 1, count]
	choice_hint_label.text = "W/S · 1-%d · E/Tikla" % mini(count, 9)
	var est_h: float = clampf(20.0 + float(count) * 14.0, 38.0, 78.0)
	choice_panel.offset_bottom = -83.0
	choice_panel.offset_top = -83.0 - est_h
	choice_panel.visible = true
	choices_scroll.scroll_vertical = 0
	choice_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(choice_panel, "modulate:a", 1.0, 0.12)
	call_deferred("_fit_choice_drawer_height")

func _fit_choice_drawer_height() -> void:
	if not is_inside_tree() or not choice_panel.visible or _choice_buttons.is_empty():
		return
	var header_h: float = maxf(choice_title_label.get_combined_minimum_size().y, 8.0)
	var box_h: float = choices_box.get_combined_minimum_size().y
	var chrome_h: float = header_h + 10.0 # ust/alt 3px margin + 2px border + 2px separation
	var desired_h: float = chrome_h + box_h
	# Eger liste kaydirma gerektiriyorsa, en alta yarim kesilmis satir birakmamak icin tam satir yuksekligine yuvarla
	if desired_h > 79.0 and not _choice_buttons.is_empty():
		var row_h: float = maxf(_choice_buttons[0].get_combined_minimum_size().y, 11.0)
		var avail: float = 79.0 - chrome_h
		var full_rows: int = maxi(1, int(floor((avail + 2.0) / (row_h + 2.0))))
		desired_h = chrome_h + float(full_rows) * row_h + float(maxi(0, full_rows - 1)) * 2.0 + 1.0
		choice_hint_label.text = "W/S (Kaydir) · 1-%d · E/Tikla" % mini(_choice_buttons.size(), 9)
	var final_h: float = clampf(desired_h, 32.0, 79.0)
	choice_panel.offset_bottom = -83.0
	choice_panel.offset_top = -83.0 - final_h

func _add_choice_button(label_txt: String, on_pick: Callable) -> Button:
	var idx: int = _choice_buttons.size()
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.focus_mode = Control.FOCUS_ALL
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _crisp_font != null:
		btn.add_theme_font_override("font", _crisp_font)
	btn.add_theme_font_size_override("font_size", 6)
	btn.add_theme_stylebox_override("normal", _choice_normal_sb)
	btn.add_theme_stylebox_override("hover", _choice_selected_sb)
	btn.add_theme_stylebox_override("focus", _choice_selected_sb)
	btn.add_theme_stylebox_override("pressed", _choice_pressed_sb)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.52, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.52, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 0.85, 1.0))
	btn.pressed.connect(on_pick)
	btn.mouse_entered.connect(_on_choice_hovered.bind(idx))
	btn.focus_entered.connect(_on_choice_focus_entered.bind(idx))
	choices_box.add_child(btn)
	_choice_buttons.append(btn)
	_choice_raw_texts.append(label_txt)
	_refresh_single_choice_visual(idx)
	return btn

func _on_choice_hovered(idx: int) -> void:
	if idx >= 0 and idx < _choice_buttons.size() and idx != _selected_choice_idx:
		_selected_choice_idx = idx
		_refresh_choice_highlights()

func _on_choice_focus_entered(idx: int) -> void:
	if idx >= 0 and idx < _choice_buttons.size():
		_selected_choice_idx = idx
		_refresh_choice_highlights()

func _select_choice_index(idx: int) -> void:
	if _choice_buttons.is_empty():
		_selected_choice_idx = 0
		return
	_selected_choice_idx = clampi(idx, 0, _choice_buttons.size() - 1)
	var btn: Button = _choice_buttons[_selected_choice_idx]
	if is_instance_valid(btn):
		btn.grab_focus()
		if choices_scroll != null:
			choices_scroll.ensure_control_visible(btn)
	_refresh_choice_highlights()

func _refresh_choice_highlights() -> void:
	for i in range(_choice_buttons.size()):
		_refresh_single_choice_visual(i)
	if choice_panel.visible and not _choice_buttons.is_empty():
		choice_title_label.text = "SECIMINI YAP (%d/%d)" % [_selected_choice_idx + 1, _choice_buttons.size()]

func _refresh_single_choice_visual(idx: int) -> void:
	if idx < 0 or idx >= _choice_buttons.size():
		return
	var b: Button = _choice_buttons[idx]
	if not is_instance_valid(b):
		return
	var raw: String = _choice_raw_texts[idx] if idx < _choice_raw_texts.size() else ""
	var is_sel: bool = (idx == _selected_choice_idx)
	b.text = ("» %d) %s" % [idx + 1, raw]) if is_sel else ("  %d) %s" % [idx + 1, raw])
	var base_col: Color = Color(0.92, 0.94, 0.97, 1.0)
	if raw.begins_with("[YAN IS]"):
		base_col = Color(1.0, 0.80, 0.42, 1.0)
	elif raw.begins_with("[ILISKI]"):
		base_col = Color(1.0, 0.68, 0.84, 1.0)
	elif raw.begins_with("[TANISTIRMA]"):
		base_col = Color(0.54, 0.92, 1.0, 1.0)
	b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.52, 1.0) if is_sel else base_col)
	b.add_theme_stylebox_override("normal", _choice_selected_sb if is_sel else _choice_normal_sb)

func _activate_choice_index(idx: int) -> void:
	if idx < 0 or idx >= _choice_buttons.size():
		return
	var btn: Button = _choice_buttons[idx]
	if is_instance_valid(btn):
		btn.pressed.emit()

func _resolve_voice_for_speaker(spk_key: String, app: CharacterAppearance = null) -> StringName:
	var k: String = spk_key.to_lower().strip_edges()
	if k in ["wife", "ex_girlfriend", "bar_girl", "barista", "secretary", "romance_reporter", "romance_musician"] or (app != null and app.is_female):
		return &"female"
	if k in ["coach", "chairman", "captain", "father", "baba"]:
		return &"gruff"
	if k in ["journalist", "press", "agent"]:
		return &"fast"
	return &"male"

func open_quest_packet(packet: Dictionary) -> void:
	if packet.is_empty():
		return
	_mode = &"quest"
	_packet = packet.duplicate(true)
	var dlg_lines: Array = _packet.get("dialogue", []) as Array
	if dlg_lines.is_empty():
		var seq_steps: Array = _packet.get("sequence", []) as Array
		var extracted: Array[Dictionary] = []
		for st in seq_steps:
			if st is Dictionary and str((st as Dictionary).get("op", "")) == "say":
				extracted.append(st as Dictionary)
		if not extracted.is_empty():
			_packet["dialogue"] = extracted
	_line_index = 0
	_pending_match_transition = false
	visible = true
	_animate_open()
	_update_title_pill(str(_packet.get("quest_title", "Olay")).to_upper())
	_show_current_quest_line()

func play_cutscene_line(packet: Dictionary, step: Dictionary, choices: Array) -> Dictionary:
	_mode = &"cutscene"
	_packet = packet
	_clear_choices()
	var was_hidden: bool = not visible
	visible = true
	if was_hidden:
		_animate_open()
	_update_title_pill(str(packet.get("quest_title", "Olay")).to_upper())

	var spk_key: String = str(step.get("speaker_key", step.get("speaker", "player")))
	speaker_label.text = str(step.get("speaker_name", spk_key))
	var mood_str: String = str(step.get("mood", ""))
	mood_label.text = ("[%s]" % mood_str) if not mood_str.is_empty() else ""

	var spk_app: CharacterAppearance = _resolve_quest_speaker_appearance(spk_key)
	if spk_app != null:
		portrait_frame.visible = true
		dialogue_portrait.apply_appearance(spk_app)
		dialogue_portrait.set_mood_from_text(mood_str, 1.15)
	else:
		portrait_frame.visible = false

	_apply_speaker_accent(spk_key)

	var has_ch: bool = not choices.is_empty()
	if has_ch:
		for c in choices:
			if not (c is Dictionary):
				continue
			var cd: Dictionary = c as Dictionary
			_add_choice_button(str(cd.get("label", "Sec")), func() -> void:
				SoundFX.play_confirm()
				_clear_choices()
				_cutscene_step_done.emit({ "choice": cd })
			)

	var voice: StringName = _resolve_voice_for_speaker(spk_key, spk_app)
	_start_typewriter(str(step.get("text", "")), voice, has_ch)

	var res: Variant = await _cutscene_step_done
	return (res as Dictionary) if res is Dictionary else {}

func hide_cutscene_box() -> void:
	_typing = false
	visible = false
	_clear_choices()

func open_daily_chat(npc: NPCProfile) -> void:
	if npc != null and npc.is_procedural_bot():
		open_bot_chat(npc)
		return
	_mode = &"daily"
	_daily_npc = npc
	_daily_done = false
	_pending_match_transition = false
	visible = true
	_animate_open()
	var t_role: String = UniverseDB.get_tag_label("role", npc.role)
	_update_title_pill(t_role.to_upper())

	var is_hangover: bool = GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")
	var is_outdoors: bool = not (get_tree().current_scene is BuildingInterior)
	var chat: Dictionary = DialogueRunner.build_daily_chat(
		npc,
		UniverseDB.dialogues_data,
		UniverseDB.personalities_data,
		is_hangover,
		is_outdoors
	)
	speaker_label.text = npc.full_name.split(" (")[0]
	var rel_info: String = "Iliski:%d" % roundi(npc.affection)
	if npc.is_football_world:
		rel_info += " · G:%d" % roundi(npc.pitch_trust)
	mood_label.text = rel_info
	_apply_speaker_accent(String(npc.id), npc)

	if npc.appearance != null:
		portrait_frame.visible = true
		dialogue_portrait.apply_appearance(npc.appearance)
		var react_mood: String = str(chat.get("reaction_mood", ""))
		if not react_mood.is_empty():
			dialogue_portrait.set_mood_from_text(react_mood, 1.15)
		else:
			var init_expr: int = CharacterPortrait.EXPR_NEUTRAL
			if is_hangover:
				init_expr = CharacterPortrait.EXPR_SURPRISED if npc.is_football_world else CharacterPortrait.EXPR_THINKING
			elif npc.affection >= 75.0 or npc.temperament == &"cheerful":
				init_expr = CharacterPortrait.EXPR_HAPPY
			elif npc.affection <= 30.0:
				init_expr = CharacterPortrait.EXPR_ANGRY
			elif npc.temperament == &"aggressive" or npc.temperament == &"arrogant":
				init_expr = CharacterPortrait.EXPR_THINKING
			dialogue_portrait.set_expression(init_expr, 1.15)
	else:
		portrait_frame.visible = false

	_clear_choices()
	var choices: Array = chat.get("choices", [])
	for c in choices:
		if c is Dictionary:
			var cd: Dictionary = c as Dictionary
			_add_choice_button(str(cd.get("text", "...")), _on_daily_choice_selected.bind(cd))

	var voice: StringName = _resolve_voice_for_speaker(String(npc.role), npc.appearance)
	var reaction_line: String = str(chat.get("line", ""))
	if str(chat.get("reaction_kind", "")) == "rescuer":
		GameState.pending_rescuer_reaction = false
	_start_typewriter(reaction_line, voice, not choices.is_empty())

func open_bot_chat(npc: NPCProfile, weather: String = "clear") -> void:
	if npc == null:
		return
	_mode = &"bot_chat"
	_daily_npc = npc
	_daily_done = false
	_pending_match_transition = false
	visible = true
	_animate_open()

	var t_role: String = UniverseDB.get_tag_label("role", npc.role)
	_update_title_pill(t_role.to_upper())

	var ctx: Dictionary = UniverseDB.build_live_world_context(weather)
	if get_tree().current_scene is BuildingInterior and GameState.current_interior_id == &"nightclub":
		ctx["is_nightclub_guest"] = true
		ctx["venue_type"] = &"nightclub"
	var chat: Dictionary = DialogueRunner.build_bot_chat(
		npc,
		UniverseDB.bot_barks_data,
		UniverseDB.personalities_data,
		ctx
	)
	speaker_label.text = npc.full_name
	mood_label.text = ""
	_apply_speaker_accent(String(npc.role), npc)

	if npc.appearance != null:
		portrait_frame.visible = true
		dialogue_portrait.apply_appearance(npc.appearance)
		var react_mood: String = str(chat.get("reaction_mood", ""))
		if not react_mood.is_empty():
			dialogue_portrait.set_mood_from_text(react_mood, 1.15)
		else:
			var init_expr: int = CharacterPortrait.EXPR_NEUTRAL
			if npc.temperament == &"cheerful":
				init_expr = CharacterPortrait.EXPR_HAPPY
			elif npc.temperament == &"aggressive" or npc.temperament == &"arrogant":
				init_expr = CharacterPortrait.EXPR_THINKING
			dialogue_portrait.set_expression(init_expr, 1.15)
	else:
		portrait_frame.visible = false

	_clear_choices()
	var choices: Array = chat.get("choices", []) as Array
	for c in choices:
		if c is Dictionary:
			var cd: Dictionary = c as Dictionary
			_add_choice_button(str(cd.get("text", "...")), _on_bot_choice_selected.bind(cd))

	var voice: StringName = _resolve_voice_for_speaker(String(npc.role), npc.appearance)
	var reaction_line: String = str(chat.get("line", ""))
	if str(chat.get("reaction_kind", "")) == "rescuer":
		GameState.pending_rescuer_reaction = false
	_start_typewriter(reaction_line, voice, not choices.is_empty())

func _on_bot_choice_selected(choice: Dictionary) -> void:
	if _daily_npc == null:
		return
	var res: Dictionary = DialogueRunner.resolve_bot_choice(_daily_npc, choice, UniverseDB.bot_barks_data)
	SoundFX.play_confirm()
	_clear_choices()
	if portrait_frame.visible:
		if bool(res.get("matched", false)):
			dialogue_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.15)
		elif float(res.get("affection_delta", 0.0)) < 0.0:
			dialogue_portrait.set_expression(CharacterPortrait.EXPR_THINKING, 1.05)
		else:
			dialogue_portrait.set_expression(CharacterPortrait.EXPR_NEUTRAL, 0.95)
	_daily_done = true
	var voice: StringName = _resolve_voice_for_speaker(String(_daily_npc.role), _daily_npc.appearance)
	_start_typewriter(str(res.get("feedback", "")), voice, false)

func open_street_event(npc: NPCProfile, event_data: Dictionary) -> void:
	if npc == null or event_data.is_empty():
		return
	_mode = &"street_event"
	_daily_npc = npc
	_street_event_data = event_data.duplicate(true)
	_street_event_done = false
	_pending_followup_quest_id = ""
	_pending_match_transition = false
	_line_index = 0
	visible = true
	_animate_open()

	var ev_title: String = str(_street_event_data.get("title", "Sokak Olayi"))
	_update_title_pill(ev_title.to_upper())
	_show_current_street_event_line()

func _show_current_street_event_line() -> void:
	_clear_choices()
	var lines: Array = _street_event_data.get("intro_lines", []) as Array
	if _line_index >= lines.size():
		_street_event_done = true
		_close_box()
		return
	var item: Dictionary = lines[_line_index] as Dictionary
	var spk: String = str(item.get("speaker", "bot"))
	var mood_str: String = str(item.get("mood", ""))
	mood_label.text = ("[%s]" % mood_str) if not mood_str.is_empty() else ""

	var spk_app: CharacterAppearance = null
	if spk == "narrator":
		speaker_label.text = "ANLATICI"
		portrait_frame.visible = false
		_apply_speaker_accent("narrator")
	elif spk == "player":
		speaker_label.text = GameState.player_name
		spk_app = GameState.player_appearance
		_apply_speaker_accent("player")
	else:
		speaker_label.text = _daily_npc.full_name if _daily_npc != null else "Kasabali"
		spk_app = _daily_npc.appearance if _daily_npc != null else null
		_apply_speaker_accent("npc", _daily_npc)

	if spk_app != null:
		portrait_frame.visible = true
		dialogue_portrait.apply_appearance(spk_app)
		dialogue_portrait.set_mood_from_text(mood_str, 1.15)
	elif spk != "narrator":
		portrait_frame.visible = false

	var is_last_line: bool = (_line_index == lines.size() - 1)
	var choices: Array = _street_event_data.get("choices", []) as Array
	var has_ch: bool = is_last_line and not choices.is_empty()
	if has_ch:
		for c in choices:
			if not (c is Dictionary):
				continue
			var cd: Dictionary = c as Dictionary
			_add_choice_button(
				UniverseDB.format_bot_text(str(cd.get("label", "Sec")), _daily_npc),
				_on_street_event_choice_picked.bind(cd)
			)

	var body_txt: String = UniverseDB.format_bot_text(str(item.get("text", "")), _daily_npc)
	var voice: StringName = _resolve_voice_for_speaker(spk, spk_app)
	_start_typewriter(body_txt, voice, has_ch)

func _on_street_event_choice_picked(choice: Dictionary) -> void:
	SoundFX.play_confirm()
	_clear_choices()
	var eid: String = str(_street_event_data.get("id", ""))
	if not eid.is_empty():
		GameState.add_flag("se_done_" + eid)
	GameState.last_street_event_day = GameState.total_days

	var eff: Variant = choice.get("effects", {})
	if eff is Dictionary:
		var fq: String = UniverseDB.apply_street_event_effects(eff as Dictionary, _daily_npc)
		if not fq.is_empty():
			_pending_followup_quest_id = fq

	var out_mood: String = str(choice.get("mood", "sakin"))
	mood_label.text = ("[%s]" % out_mood) if not out_mood.is_empty() else ""
	if portrait_frame.visible and _daily_npc != null and _daily_npc.appearance != null:
		dialogue_portrait.apply_appearance(_daily_npc.appearance)
		dialogue_portrait.set_mood_from_text(out_mood, 1.15)

	speaker_label.text = "SONUC"
	_apply_speaker_accent("narrator")
	_street_event_done = true
	var out_txt: String = UniverseDB.format_bot_text(str(choice.get("outcome_text", "Olay kapandi.")), _daily_npc)
	var voice: StringName = _resolve_voice_for_speaker("narrator", null)
	_start_typewriter(out_txt, voice, false)

func _on_daily_choice_selected(choice: Dictionary) -> void:
	if _daily_npc == null:
		return
	var res: Dictionary = DialogueRunner.resolve_daily_choice(_daily_npc, choice, UniverseDB.personalities_data)
	SoundFX.play_confirm()
	_clear_choices()

	var delta_sum: float = float(res.get("affection_delta", 0.0)) + float(res.get("pitch_trust_delta", 0.0))
	if portrait_frame.visible:
		if delta_sum > 0.5:
			dialogue_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.15)
		elif delta_sum < -0.5:
			dialogue_portrait.set_expression(
				CharacterPortrait.EXPR_ANGRY if (_daily_npc.temperament == &"aggressive" or _daily_npc.temperament == &"arrogant") else CharacterPortrait.EXPR_SAD,
				1.15
			)
		else:
			dialogue_portrait.set_expression(CharacterPortrait.EXPR_NEUTRAL, 0.95)

	_daily_done = true
	var voice: StringName = _resolve_voice_for_speaker(String(_daily_npc.role), _daily_npc.appearance)
	_start_typewriter(str(res.get("feedback", "")), voice, false)

func _show_current_quest_line() -> void:
	_clear_choices()
	var lines: Array = _packet.get("dialogue", [])
	if _line_index < lines.size():
		var item: Dictionary = lines[_line_index] as Dictionary
		var spk_key: String = str(item.get("speaker_key", "player"))
		speaker_label.text = str(item.get("speaker_name", ""))
		var mood_str: String = str(item.get("mood", ""))
		mood_label.text = ("[%s]" % mood_str) if not mood_str.is_empty() else ""

		var spk_app: CharacterAppearance = _resolve_quest_speaker_appearance(spk_key)
		if spk_app != null:
			portrait_frame.visible = true
			dialogue_portrait.apply_appearance(spk_app)
			dialogue_portrait.set_mood_from_text(mood_str, 1.15)
		else:
			portrait_frame.visible = false

		_apply_speaker_accent(spk_key)

		var is_last_line: bool = (_line_index == lines.size() - 1)
		var choices: Array = _packet.get("choices", [])
		var has_ch: bool = is_last_line and not choices.is_empty()
		if has_ch:
			_populate_quest_choices(choices)
		var voice: StringName = _resolve_voice_for_speaker(spk_key, spk_app)
		_start_typewriter(str(item.get("text", "")), voice, has_ch)
	else:
		_complete_current_quest_node()

func _resolve_quest_speaker_appearance(spk_key: String) -> CharacterAppearance:
	var qid: String = str(_packet.get("quest_id", "quest"))
	var bid: StringName = _packet.get("bound_npc_id", &"") as StringName
	return CutsceneDirector.resolve_speaker_appearance(qid, spk_key, bid)

func _populate_quest_choices(choices: Array) -> void:
	for c in choices:
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c as Dictionary
		# GDD Kuralı: Diyalog seçeneklerinde asla parantez içi kazanç/maliyet spoiler'ı gösterilmez!
		_add_choice_button(str(cd.get("label", "Sec")), _on_quest_choice_picked.bind(cd))

func _on_quest_choice_picked(choice: Dictionary) -> void:
	SoundFX.play_confirm()
	var qid: String = str(_packet.get("quest_id", ""))
	if choice.has("effects") and choice["effects"] is Dictionary:
		var eff_res: Dictionary = QuestDirector.apply_node_or_choice_effects(qid, choice["effects"] as Dictionary)
		if bool(eff_res.get("transition_to_match", false)):
			_pending_match_transition = true

	var next_id: Variant = choice.get("next", null)
	if next_id != null and not str(next_id).is_empty():
		var next_pkt: Dictionary = QuestDirector.get_next_node_packet(qid, str(next_id))
		if not next_pkt.is_empty():
			_packet = next_pkt
			_line_index = 0
			_show_current_quest_line()
			return
	_close_box()

func _complete_current_quest_node() -> void:
	var qid: String = str(_packet.get("quest_id", ""))
	var node_eff: Variant = _packet.get("effects", {})
	if node_eff is Dictionary and not (node_eff as Dictionary).is_empty():
		var eff_res: Dictionary = QuestDirector.apply_node_or_choice_effects(qid, node_eff as Dictionary)
		if bool(eff_res.get("transition_to_match", false)):
			_pending_match_transition = true

	if bool(_packet.get("is_ending", false)):
		QuestDirector.mark_quest_finished(qid)

	var next_id: Variant = _packet.get("next", null)
	if next_id != null and not str(next_id).is_empty():
		var next_pkt: Dictionary = QuestDirector.get_next_node_packet(qid, str(next_id))
		if not next_pkt.is_empty():
			_packet = next_pkt
			_line_index = 0
			_show_current_quest_line()
			return

	_close_box()

func _on_next_pressed() -> void:
	if _advance_lock > 0.0:
		return
	if _typing:
		_finish_typewriter()
		return
	_advance_lock = 0.22
	SoundFX.play_text_advance()
	if _mode == &"cutscene":
		_cutscene_step_done.emit({})
		return
	if _mode == &"daily" or _mode == &"bot_chat":
		if _daily_done:
			_close_box()
		return
	if _mode == &"street_event":
		if _street_event_done:
			if not _pending_followup_quest_id.is_empty():
				var fq_id: String = _pending_followup_quest_id
				_pending_followup_quest_id = ""
				var extra: Dictionary = { "bot_name": _daily_npc.full_name if _daily_npc != null else "Kasabali" }
				var pkt: Dictionary = QuestDirector.start_quest_by_id(fq_id, extra, _daily_npc)
				if not pkt.is_empty():
					open_quest_packet(pkt)
					return
			_close_box()
		else:
			_line_index += 1
			_show_current_street_event_line()
		return
	_line_index += 1
	_show_current_quest_line()

func _on_text_scroll_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			text_scroll.accept_event()
			get_viewport().set_input_as_handled()
			if _advance_lock > 0.0:
				return
			if _typing:
				_finish_typewriter()
			elif not choice_panel.visible and next_btn.visible:
				_on_next_pressed()

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if _advance_lock > 0.0:
				return
			if _typing:
				_finish_typewriter()
			elif not choice_panel.visible and next_btn.visible:
				_on_next_pressed()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("is_menu_open") and bool(sm.call("is_menu_open")):
		return
	if _typing:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			if _advance_lock <= 0.0:
				_finish_typewriter()
		return
	if choice_panel.visible and not _choice_buttons.is_empty():
		if event.is_action_pressed("ui_cancel") and (_mode == &"daily" or _mode == &"bot_chat"):
			get_viewport().set_input_as_handled()
			SoundFX.play_click()
			_close_box()
			return
		var count: int = _choice_buttons.size()
		if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
			get_viewport().set_input_as_handled()
			SoundFX.play_click()
			_select_choice_index((_selected_choice_idx - 1 + count) % count)
			return
		if event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
			get_viewport().set_input_as_handled()
			SoundFX.play_click()
			_select_choice_index((_selected_choice_idx + 1) % count)
			return
		if _choice_input_lock <= 0.0:
			if event is InputEventKey:
				var ke := event as InputEventKey
				if ke.pressed and not ke.is_echo():
					var digit_idx: int = -1
					if ke.physical_keycode >= KEY_1 and ke.physical_keycode <= KEY_9:
						digit_idx = int(ke.physical_keycode - KEY_1)
					elif ke.physical_keycode >= KEY_KP_1 and ke.physical_keycode <= KEY_KP_9:
						digit_idx = int(ke.physical_keycode - KEY_KP_1)
					if digit_idx >= 0 and digit_idx < count:
						get_viewport().set_input_as_handled()
						_activate_choice_index(digit_idx)
						return
			if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
				get_viewport().set_input_as_handled()
				_activate_choice_index(_selected_choice_idx)
				return
	elif next_btn.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			if _advance_lock <= 0.0:
				_on_next_pressed()
		elif event.is_action_pressed("ui_cancel") and (_mode == &"daily" or _mode == &"bot_chat") and _daily_done:
			get_viewport().set_input_as_handled()
			_close_box()

func _clear_choices() -> void:
	_choice_buttons.clear()
	_choice_raw_texts.clear()
	_selected_choice_idx = 0
	for child in choices_box.get_children():
		choices_box.remove_child(child)
		child.queue_free()
	choice_panel.visible = false

func _close_box() -> void:
	_typing = false
	visible = false
	_clear_choices()
	finished.emit(_pending_match_transition)
