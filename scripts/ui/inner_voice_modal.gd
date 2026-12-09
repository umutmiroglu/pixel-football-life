class_name InnerVoiceModal
extends Control

signal closed(chosen_flag: String)

const PORTRAIT_SCENE: PackedScene = preload("res://scenes/character/character_portrait.tscn")
const TYPE_CPS: float = 34.0

var _backdrop: ColorRect = null
var _frame: PanelContainer = null
var _portrait: CharacterPortrait = null
var _header_label: Label = null
var _title_label: Label = null
var _text_label: Label = null
var _choices_scroll: ScrollContainer = null
var _choices_box: VBoxContainer = null
var _continue_btn: Button = null
var _choice_norm_sb: StyleBoxFlat = null
var _choice_sel_sb: StyleBoxFlat = null

var _entry: Dictionary = {}
var _lines: Array[String] = []
var _line_idx: int = 0
var _typing: bool = false
var _type_full: String = ""
var _type_chars: float = 0.0
var _type_last_blip: int = -4
var _pending_has_choices: bool = false
var _reply_mode: bool = false
var _chosen_flag: String = ""
var _choice_buttons: Array[Button] = []
var _selected_choice_idx: int = 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	visibility_changed.connect(_on_visibility_changed)
	_build_ui()

func _exit_tree() -> void:
	_set_inner_voice_audio(false)

func _on_visibility_changed() -> void:
	_set_inner_voice_audio(visible)

func _set_inner_voice_audio(active: bool) -> void:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("set_inner_voice_atmosphere"):
		sm.call("set_inner_voice_atmosphere", active)

func _get_active_type_cps() -> float:
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("get_typewriter_cps"):
		var v: float = float(sm.call("get_typewriter_cps"))
		return 0.0 if v <= 0.0 else v * 0.80
	return TYPE_CPS

func _sync_frame_bounds() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	if _backdrop != null:
		_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _frame != null:
		_frame.anchor_left = 0.0
		_frame.anchor_right = 1.0
		_frame.anchor_top = 1.0
		_frame.anchor_bottom = 1.0
		_frame.grow_horizontal = Control.GROW_DIRECTION_END
		_frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_frame.offset_left = 10.0
		_frame.offset_right = -10.0
		_frame.offset_top = -94.0
		_frame.offset_bottom = -6.0

func _build_ui() -> void:
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	# Hafif loş perde: üst yarıda aynanın karşısındaki oyuncu ve banyo net görünür kalır!
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.04, 0.08, 0.24)
	add_child(_backdrop)

	_frame = PanelContainer.new()
	_frame.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.95)
	sb.border_color = Color(0.50, 0.68, 0.84, 0.94)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	_frame.add_theme_stylebox_override("panel", sb)
	add_child(_frame)
	_sync_frame_bounds()

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 3)
	_frame.add_child(root_v)

	# Üst şerit: [IC SES] etiketi + başlık
	var top_h := HBoxContainer.new()
	top_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_theme_constant_override("separation", 6)
	root_v.add_child(top_h)

	_header_label = Label.new()
	_header_label.text = "[ IC SES · AYNA ]"
	if ui_font != null:
		_header_label.add_theme_font_override("font", ui_font)
	_header_label.add_theme_font_size_override("font_size", 5)
	_header_label.add_theme_color_override("font_color", Color(0.58, 0.86, 1.0, 1.0))
	top_h.add_child(_header_label)

	_title_label = Label.new()
	_title_label.text = "GECE AYNASI"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_label.clip_text = true
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if ui_font != null:
		_title_label.add_theme_font_override("font", ui_font)
	_title_label.add_theme_font_size_override("font_size", 5)
	_title_label.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 0.92))
	top_h.add_child(_title_label)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = Color(0.32, 0.44, 0.58, 0.65)
	root_v.add_child(sep)

	# Orta alan: Ayna yansıması portresi + monolog metni
	var body_h := HBoxContainer.new()
	body_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 7)
	root_v.add_child(body_h)

	var mirror_box := PanelContainer.new()
	mirror_box.custom_minimum_size = Vector2(46.0, 46.0)
	mirror_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.09, 0.14, 0.21, 1.0)
	msb.border_color = Color(0.60, 0.78, 0.92, 0.95)
	msb.set_border_width_all(1)
	msb.set_corner_radius_all(0)
	msb.content_margin_left = 2.0
	msb.content_margin_right = 2.0
	msb.content_margin_top = 2.0
	msb.content_margin_bottom = 2.0
	mirror_box.add_theme_stylebox_override("panel", msb)
	body_h.add_child(mirror_box)

	_portrait = PORTRAIT_SCENE.instantiate() as CharacterPortrait
	_portrait.custom_minimum_size = Vector2(42.0, 42.0)
	_portrait.modulate = Color(0.84, 0.93, 1.0, 0.95)
	mirror_box.add_child(_portrait)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.clip_contents = true
	right_v.add_theme_constant_override("separation", 3)
	body_h.add_child(right_v)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if ui_font != null:
		_text_label.add_theme_font_override("font", ui_font)
	_text_label.add_theme_font_size_override("font_size", 6)
	_text_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	right_v.add_child(_text_label)

	_choices_scroll = ScrollContainer.new()
	_choices_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choices_scroll.visible = false
	right_v.add_child(_choices_scroll)

	_choices_box = VBoxContainer.new()
	_choices_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_box.add_theme_constant_override("separation", 2)
	_choices_box.visible = false
	_choices_scroll.add_child(_choices_box)

	_choice_norm_sb = StyleBoxFlat.new()
	_choice_norm_sb.bg_color = Color(0.09, 0.13, 0.21, 0.96)
	_choice_norm_sb.border_color = Color(0.38, 0.54, 0.72, 0.88)
	_choice_norm_sb.set_border_width_all(1)
	_choice_norm_sb.set_corner_radius_all(0)
	_choice_norm_sb.content_margin_left = 5.0
	_choice_norm_sb.content_margin_right = 5.0
	_choice_norm_sb.content_margin_top = 2.0
	_choice_norm_sb.content_margin_bottom = 2.0

	_choice_sel_sb = StyleBoxFlat.new()
	_choice_sel_sb.bg_color = Color(0.16, 0.22, 0.34, 1.0)
	_choice_sel_sb.border_width_left = 2
	_choice_sel_sb.border_width_top = 1
	_choice_sel_sb.border_width_right = 1
	_choice_sel_sb.border_width_bottom = 1
	_choice_sel_sb.border_color = Color(1.0, 0.86, 0.38, 1.0)
	_choice_sel_sb.set_corner_radius_all(0)
	_choice_sel_sb.content_margin_left = 5.0
	_choice_sel_sb.content_margin_right = 5.0
	_choice_sel_sb.content_margin_top = 2.0
	_choice_sel_sb.content_margin_bottom = 2.0

	var bot_h := HBoxContainer.new()
	bot_h.alignment = BoxContainer.ALIGNMENT_END
	right_v.add_child(bot_h)

	_continue_btn = Button.new()
	_continue_btn.text = "Devam [Space]"
	if ui_font != null:
		_continue_btn.add_theme_font_override("font", ui_font)
	_continue_btn.add_theme_font_size_override("font_size", 5)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.12, 0.18, 0.26, 1.0)
	bsb.border_color = Color(0.50, 0.70, 0.86, 0.92)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(0)
	bsb.content_margin_left = 6.0
	bsb.content_margin_right = 6.0
	bsb.content_margin_top = 1.0
	bsb.content_margin_bottom = 1.0
	var bsb_hi := bsb.duplicate() as StyleBoxFlat
	bsb_hi.bg_color = Color(0.18, 0.27, 0.38, 1.0)
	bsb_hi.border_color = Color(1.0, 0.88, 0.42, 1.0)
	_continue_btn.add_theme_stylebox_override("normal", bsb)
	_continue_btn.add_theme_stylebox_override("hover", bsb_hi)
	_continue_btn.add_theme_stylebox_override("focus", bsb_hi)
	_continue_btn.add_theme_stylebox_override("pressed", bsb_hi)
	_continue_btn.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0, 1.0))
	_continue_btn.pressed.connect(_on_continue_pressed)
	bot_h.add_child(_continue_btn)

func open_reflection(entry: Dictionary, is_before_sleep: bool = false) -> void:
	if entry.is_empty():
		closed.emit("")
		return
	_entry = entry.duplicate(true)
	_chosen_flag = ""
	_reply_mode = false
	_line_idx = 0
	_lines.clear()

	for lv in (_entry.get("lines", []) as Array):
		_lines.append(UniverseDB.format_bot_text(str(lv), null))
	if _lines.is_empty():
		_lines.append("Aynaya bakip derin bir nefes aldin.")

	var eid: String = str(_entry.get("id", ""))
	if not eid.is_empty():
		UniverseDB.mark_inner_voice_seen(eid, bool(_entry.get("once", false)))

	_header_label.text = "[ IC SES · GECE AYNASI ]" if is_before_sleep else "[ IC SES · AYNA ]"
	_title_label.text = str(_entry.get("title", "AYNA")).to_upper()
	_sync_frame_bounds()

	if _portrait != null and GameState.player_appearance != null:
		_portrait.apply_appearance(GameState.player_appearance)
		_portrait.set_mood_from_text(str(_entry.get("mood", "dusunuyor")), 1.2)

	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_current_line()

func _show_current_line() -> void:
	_clear_choices()
	var is_last: bool = (_line_idx >= _lines.size() - 1)
	var choices: Array = _entry.get("choices", []) as Array
	var has_ch: bool = is_last and not choices.is_empty() and not _reply_mode
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()

	if has_ch:
		for cv in choices:
			if not (cv is Dictionary):
				continue
			var cd: Dictionary = cv as Dictionary
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if ui_font != null:
				btn.add_theme_font_override("font", ui_font)
			btn.add_theme_font_size_override("font_size", 5)
			btn.add_theme_stylebox_override("normal", _choice_norm_sb)
			btn.add_theme_stylebox_override("hover", _choice_sel_sb)
			btn.add_theme_stylebox_override("focus", _choice_sel_sb)
			btn.add_theme_stylebox_override("pressed", _choice_sel_sb)
			btn.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0, 1.0))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.56, 1.0))
			btn.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.56, 1.0))
			var c_idx: int = _choice_buttons.size()
			var c_lbl: String = UniverseDB.format_bot_text(str(cd.get("label", "...")), null)
			btn.text = "%d) %s" % [c_idx + 1, c_lbl]
			btn.focus_mode = Control.FOCUS_ALL
			btn.pressed.connect(_on_choice_picked.bind(cd))
			btn.mouse_entered.connect(_select_choice_index.bind(c_idx))
			_choices_box.add_child(btn)
			_choice_buttons.append(btn)

	_start_typewriter(_lines[_line_idx], has_ch)

func _start_typewriter(txt: String, has_choices: bool) -> void:
	_type_full = txt
	_type_chars = 0.0
	_type_last_blip = -4
	_pending_has_choices = has_choices
	_text_label.text = txt
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _get_active_type_cps() <= 0.0:
		_finish_typewriter()
		return
	_text_label.visible_characters = 0
	_typing = true
	_choices_box.visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	_continue_btn.visible = true
	_continue_btn.text = "... [Space]"

func _finish_typewriter() -> void:
	_typing = false
	_text_label.visible_characters = -1
	if _pending_has_choices and not _choice_buttons.is_empty():
		_text_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_choices_box.visible = true
		if _choices_scroll != null:
			_choices_scroll.visible = true
			_choices_scroll.scroll_vertical = 0
		_continue_btn.visible = false
		_select_choice_index(0)
	else:
		_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_choices_box.visible = false
		if _choices_scroll != null:
			_choices_scroll.visible = false
		_continue_btn.visible = true
		var is_last: bool = _reply_mode or (_line_idx >= _lines.size() - 1)
		_continue_btn.text = "Aynadan Cekil [E / Space]" if is_last else "Devam [Space]"

func _select_choice_index(idx: int) -> void:
	if _choice_buttons.is_empty():
		_selected_choice_idx = 0
		return
	_selected_choice_idx = clampi(idx, 0, _choice_buttons.size() - 1)
	var b: Button = _choice_buttons[_selected_choice_idx]
	if is_instance_valid(b):
		b.grab_focus()
		if _choices_scroll != null:
			_choices_scroll.ensure_control_visible(b)
	for i in range(_choice_buttons.size()):
		if is_instance_valid(_choice_buttons[i]):
			var is_sel: bool = (i == _selected_choice_idx)
			_choice_buttons[i].add_theme_stylebox_override("normal", _choice_sel_sb if is_sel else _choice_norm_sb)
			_choice_buttons[i].add_theme_color_override("font_color", Color(1.0, 0.94, 0.56, 1.0) if is_sel else Color(0.88, 0.93, 1.0, 0.95))

func _process(delta: float) -> void:
	if not visible or not _typing:
		return
	var cps: float = _get_active_type_cps()
	if cps <= 0.0:
		_finish_typewriter()
		return
	_type_chars += cps * delta
	var target_c: int = mini(int(floor(_type_chars)), _type_full.length())
	if target_c != _text_label.visible_characters:
		_text_label.visible_characters = target_c
		if target_c > 0 and target_c - _type_last_blip >= 4:
			var ch: String = _type_full.substr(target_c - 1, 1)
			if ch != " " and ch != "." and ch != ",":
				_type_last_blip = target_c
				SoundFX.play_voice_blip(&"gruff")
	if target_c >= _type_full.length():
		_finish_typewriter()

func _on_choice_picked(cd: Dictionary) -> void:
	SoundFX.play_confirm()
	_clear_choices()
	var fl: String = str(cd.get("flag_add", ""))
	if not fl.is_empty():
		GameState.add_flag(fl)
		_chosen_flag = fl
	if cd.has("stress_delta"):
		GameState.modify_stress(float(cd["stress_delta"]))
	if cd.has("sharpness_delta"):
		GameState.modify_sharpness(float(cd["sharpness_delta"]))
	if cd.has("stamina_delta"):
		GameState.modify_stamina(float(cd["stamina_delta"]))
	var reply: String = UniverseDB.format_bot_text(str(cd.get("reply", "")), null)
	if reply.is_empty():
		_close_modal()
		return
	_reply_mode = true
	_start_typewriter(reply, false)

func _on_continue_pressed() -> void:
	if _typing:
		_finish_typewriter()
		return
	SoundFX.play_text_advance()
	if _reply_mode or _line_idx >= _lines.size() - 1:
		_close_modal()
		return
	_line_idx += 1
	_show_current_line()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_method("is_menu_open") and bool(sm.call("is_menu_open")):
		return
	if _typing:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_finish_typewriter()
		return
	if _choices_box.visible and not _choice_buttons.is_empty():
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
					if is_instance_valid(_choice_buttons[digit_idx]):
						_choice_buttons[digit_idx].pressed.emit()
					return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			if _selected_choice_idx >= 0 and _selected_choice_idx < count and is_instance_valid(_choice_buttons[_selected_choice_idx]):
				_choice_buttons[_selected_choice_idx].pressed.emit()
			return
	elif _continue_btn.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_on_continue_pressed()

func _clear_choices() -> void:
	_choice_buttons.clear()
	_selected_choice_idx = 0
	for c in _choices_box.get_children():
		_choices_box.remove_child(c)
		c.queue_free()

func _close_modal() -> void:
	_typing = false
	visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	_clear_choices()
	closed.emit(_chosen_flag)
