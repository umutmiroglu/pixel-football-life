class_name SideJobMinigameModal
extends Control

signal finished(job_id: StringName, performance_ratio: float, score: int, max_score: int)

const CAFE_ITEMS: Array[Dictionary] = [
	{ "key": 0, "name": "SICAK CAY", "hint": "Demli ince belli!", "col": Color(1.0, 0.72, 0.34, 1.0) },
	{ "key": 1, "name": "FILTRE KAHVE", "hint": "Sade, sert olsun!", "col": Color(0.84, 0.64, 0.46, 1.0) },
	{ "key": 2, "name": "TAZE KRUVASAN", "hint": "Citir citir!", "col": Color(1.0, 0.88, 0.44, 1.0) }
]

const SHOP_ITEMS: Array[Dictionary] = [
	{ "key": 0, "name": "KRAMPON KUTUSU", "hint": "Ayakkabi Rafina [1/A]", "col": Color(0.48, 0.92, 1.0, 1.0) },
	{ "key": 1, "name": "FORMA PAKETI", "hint": "Tekstil Rafina [2/S]", "col": Color(0.55, 1.0, 0.64, 1.0) },
	{ "key": 2, "name": "MAC TOPU KOLISI", "hint": "Ekipman Rafina [3/D]", "col": Color(1.0, 0.78, 0.36, 1.0) }
]

var _job_id: StringName = &"cafe_barista"
var _running: bool = false
var _finishing: bool = false
var _round_idx: int = 0
var _max_rounds: int = 6
var _score: int = 0
var _target_key: int = 0
var _round_timer: float = 3.0
var _round_duration: float = 3.0

# Liman vinci ritim degiskenleri
var _crane_pos: float = 0.0
var _crane_dir: float = 1.0
var _crane_speed: float = 1.35
var _zone_min: float = 0.36
var _zone_max: float = 0.64

var _title_lbl: Label = null
var _score_lbl: Label = null
var _prompt_lbl: Label = null
var _sub_lbl: Label = null
var _feedback_lbl: Label = null
var _timer_bar: ProgressBar = null
var _crane_rail: ColorRect = null
var _crane_zone: ColorRect = null
var _crane_cursor: ColorRect = null
var _buttons_row: HBoxContainer = null
var _drop_btn: Button = null
var _action_btns: Array[Button] = []

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.04, 0.08, 0.78)
	add_child(scrim)

	var card := PanelContainer.new()
	PixelUITheme.apply_modern_panel(card, "panel", Vector4(8.0, 6.0, 8.0, 6.0))
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.offset_left = -134.0
	card.offset_top = -70.0
	card.offset_right = 134.0
	card.offset_bottom = 70.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 6)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	hdr.add_child(_title_lbl)

	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 6)
	_score_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68, 1.0))
	hdr.add_child(_score_lbl)

	var stage := PanelContainer.new()
	PixelUITheme.apply_modern_panel(stage, "card", Vector4(6.0, 6.0, 6.0, 6.0))
	stage.custom_minimum_size = Vector2(0.0, 56.0)
	vb.add_child(stage)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 3)
	stage.add_child(svb)

	_prompt_lbl = Label.new()
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 7)
	svb.add_child(_prompt_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 5)
	_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 1.0))
	svb.add_child(_sub_lbl)

	# Liman vinci cubugu (sadece harbor_crates modunda gorunur)
	_crane_rail = ColorRect.new()
	_crane_rail.custom_minimum_size = Vector2(224.0, 16.0)
	_crane_rail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_crane_rail.color = Color(0.12, 0.16, 0.24, 1.0)
	svb.add_child(_crane_rail)

	_crane_zone = ColorRect.new()
	_crane_zone.color = Color(0.24, 0.82, 0.44, 0.85)
	_crane_zone.position = Vector2(80.0, 1.0)
	_crane_zone.size = Vector2(64.0, 14.0)
	_crane_rail.add_child(_crane_zone)

	_crane_cursor = ColorRect.new()
	_crane_cursor.color = Color(1.0, 0.92, 0.28, 1.0)
	_crane_cursor.position = Vector2(0.0, 0.0)
	_crane_cursor.size = Vector2(8.0, 16.0)
	_crane_rail.add_child(_crane_cursor)

	_timer_bar = ProgressBar.new()
	_timer_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_timer_bar.show_percentage = false
	_timer_bar.max_value = 100.0
	_timer_bar.value = 100.0
	vb.add_child(_timer_bar)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 5)
	_feedback_lbl.text = "Hizli ve hatasiz tamamla -> Ekstra bahsis kazan!"
	vb.add_child(_feedback_lbl)

	_buttons_row = HBoxContainer.new()
	_buttons_row.add_theme_constant_override("separation", 4)
	vb.add_child(_buttons_row)

	for i in range(3):
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_primary_button(b, Vector4(4.0, 4.0, 4.0, 4.0))
		b.pressed.connect(_on_choice_pressed.bind(i))
		_buttons_row.add_child(b)
		_action_btns.append(b)

	_drop_btn = Button.new()
	_drop_btn.text = "KASAYI YESIL ALANA BIRAK! [SPACE / E]"
	_drop_btn.add_theme_font_size_override("font_size", 6)
	PixelUITheme.apply_primary_button(_drop_btn, Vector4(6.0, 4.0, 6.0, 4.0))
	_drop_btn.pressed.connect(_on_crane_drop)
	vb.add_child(_drop_btn)

func start_job(job_id: StringName) -> void:
	_job_id = job_id
	_running = true
	_finishing = false
	_round_idx = 0
	_score = 0
	_feedback_lbl.modulate = Color(0.86, 0.92, 1.0, 1.0)
	visible = true
	SoundFX.play_confirm()

	match _job_id:
		&"cafe_barista":
			_max_rounds = 6
			_title_lbl.text = "KAFE / BARISTA VARDIYASI"
			_buttons_row.visible = true
			_drop_btn.visible = false
			_crane_rail.visible = false
			_timer_bar.visible = true
			_action_btns[0].text = "[1/A] CAY"
			_action_btns[1].text = "[2/S] KAHVE"
			_action_btns[2].text = "[3/D] KRUVASAN"
			_feedback_lbl.text = "Musteri siparisini dogru tusa basarak ver!"
		&"shop_stock":
			_max_rounds = 8
			_title_lbl.text = "SPOR MAGAZASI DEPO VARDIYASI"
			_buttons_row.visible = true
			_drop_btn.visible = false
			_crane_rail.visible = false
			_timer_bar.visible = true
			_action_btns[0].text = "[1/A] KRAMPON"
			_action_btns[1].text = "[2/S] FORMA"
			_action_btns[2].text = "[3/D] TOP"
			_feedback_lbl.text = "Gelen koliyi dogru rafa hizlica yerlestir!"
		_:
			_job_id = &"harbor_crates"
			_max_rounds = 5
			_title_lbl.text = "LIMAN KASA YUKLEME VARDIYASI"
			_buttons_row.visible = false
			_drop_btn.visible = true
			_crane_rail.visible = true
			_timer_bar.visible = false
			_feedback_lbl.text = "Sari kasa yesil bolgeden gecerken [SPACE] bas!"
			_drop_btn.grab_focus()

	_setup_next_round()

func _setup_next_round() -> void:
	_score_lbl.text = "Skor: %d / %d" % [_score, _max_rounds]
	if _round_idx >= _max_rounds:
		_complete_minigame()
		return

	if _job_id == &"cafe_barista":
		_target_key = randi() % CAFE_ITEMS.size()
		var it: Dictionary = CAFE_ITEMS[_target_key]
		_round_duration = maxf(2.1, 3.4 - float(_round_idx) * 0.18)
		_round_timer = _round_duration
		_prompt_lbl.text = "SIPARIS #%d: %s" % [_round_idx + 1, str(it["name"])]
		_prompt_lbl.modulate = it["col"] as Color
		_sub_lbl.text = "\"%s\"" % str(it["hint"])
		_timer_bar.value = 100.0
	elif _job_id == &"shop_stock":
		_target_key = randi() % SHOP_ITEMS.size()
		var it2: Dictionary = SHOP_ITEMS[_target_key]
		_round_duration = maxf(1.85, 2.9 - float(_round_idx) * 0.12)
		_round_timer = _round_duration
		_prompt_lbl.text = "KOLI #%d: %s" % [_round_idx + 1, str(it2["name"])]
		_prompt_lbl.modulate = it2["col"] as Color
		_sub_lbl.text = str(it2["hint"])
		_timer_bar.value = 100.0
	else:
		_crane_pos = 0.05 if (_round_idx % 2 == 0) else 0.95
		_crane_dir = 1.0 if (_round_idx % 2 == 0) else -1.0
		_crane_speed = 1.15 + float(_round_idx) * 0.18
		var half_w: float = maxf(0.11, 0.17 - float(_round_idx) * 0.012)
		var center_z: float = randf_range(0.32, 0.68)
		_zone_min = center_z - half_w
		_zone_max = center_z + half_w
		_crane_zone.position.x = _zone_min * 224.0
		_crane_zone.size.x = (_zone_max - _zone_min) * 224.0
		_prompt_lbl.text = "LIMAN KASASI #%d / %d" % [_round_idx + 1, _max_rounds]
		_prompt_lbl.modulate = Color(1.0, 0.90, 0.42, 1.0)
		_sub_lbl.text = "Vinc sallaniyor — yesil bolgede birak!"

func _process(delta: float) -> void:
	if not visible or not _running or _finishing:
		return
	if _job_id == &"harbor_crates":
		_crane_pos += _crane_dir * _crane_speed * delta
		if _crane_pos >= 1.0:
			_crane_pos = 1.0
			_crane_dir = -1.0
		elif _crane_pos <= 0.0:
			_crane_pos = 0.0
			_crane_dir = 1.0
		_crane_cursor.position.x = clampf(_crane_pos * 216.0, 0.0, 216.0)
	else:
		_round_timer -= delta
		_timer_bar.value = clampf((_round_timer / maxf(_round_duration, 0.1)) * 100.0, 0.0, 100.0)
		if _round_timer <= 0.0:
			SoundFX.play_error()
			_feedback_lbl.text = "SURE DOLDU! Musteri / raf bekledi..."
			_feedback_lbl.modulate = Color(1.0, 0.45, 0.36, 1.0)
			_round_idx += 1
			_setup_next_round()

func _on_choice_pressed(idx: int) -> void:
	if not _running or _finishing or _job_id == &"harbor_crates":
		return
	if idx == _target_key:
		_score += 1
		SoundFX.play_confirm()
		_feedback_lbl.text = "HARIKA! Hizli servis! (+1)"
		_feedback_lbl.modulate = Color(0.52, 1.0, 0.64, 1.0)
	else:
		SoundFX.play_error()
		_feedback_lbl.text = "YANLIS! Bir sonrakine dikkat!"
		_feedback_lbl.modulate = Color(1.0, 0.45, 0.36, 1.0)
	_round_idx += 1
	_setup_next_round()

func _on_crane_drop() -> void:
	if not _running or _finishing or _job_id != &"harbor_crates":
		return
	if _crane_pos >= _zone_min - 0.02 and _crane_pos <= _zone_max + 0.02:
		_score += 1
		SoundFX.play_confirm()
		_feedback_lbl.text = "TAM ISABET! Kasa kusursuz oturdu! (+1)"
		_feedback_lbl.modulate = Color(0.52, 1.0, 0.64, 1.0)
	else:
		SoundFX.play_error()
		_feedback_lbl.text = "KAYDI! Kasa kenara carpti!"
		_feedback_lbl.modulate = Color(1.0, 0.45, 0.36, 1.0)
	_round_idx += 1
	_setup_next_round()

func _input(event: InputEvent) -> void:
	if not visible or not _running or _finishing:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.is_echo():
			return
		if _job_id == &"harbor_crates":
			if ke.physical_keycode == KEY_SPACE or ke.physical_keycode == KEY_ENTER or ke.physical_keycode == KEY_E:
				get_viewport().set_input_as_handled()
				_on_crane_drop()
		else:
			if ke.physical_keycode == KEY_1 or ke.physical_keycode == KEY_A or ke.physical_keycode == KEY_KP_1:
				get_viewport().set_input_as_handled()
				_on_choice_pressed(0)
			elif ke.physical_keycode == KEY_2 or ke.physical_keycode == KEY_S or ke.physical_keycode == KEY_KP_2:
				get_viewport().set_input_as_handled()
				_on_choice_pressed(1)
			elif ke.physical_keycode == KEY_3 or ke.physical_keycode == KEY_D or ke.physical_keycode == KEY_KP_3:
				get_viewport().set_input_as_handled()
				_on_choice_pressed(2)

func _complete_minigame() -> void:
	_finishing = true
	_running = false
	var ratio: float = clampf(float(_score) / float(maxi(_max_rounds, 1)), 0.0, 1.0)
	var pct: int = roundi(ratio * 100.0)
	_prompt_lbl.text = "VARDIYA TAMAMLANDI! (%%%d)" % pct
	_prompt_lbl.modulate = Color(0.55, 1.0, 0.68, 1.0) if ratio >= 0.6 else Color(1.0, 0.84, 0.42, 1.0)
	_sub_lbl.text = "Performans: %d / %d — Ucretin hesaplaniyor..." % [_score, _max_rounds]
	SoundFX.play_cash()
	await get_tree().create_timer(0.75).timeout
	if not is_inside_tree():
		return
	visible = false
	_finishing = false
	finished.emit(_job_id, ratio, _score, _max_rounds)
