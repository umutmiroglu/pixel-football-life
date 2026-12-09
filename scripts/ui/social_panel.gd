class_name SocialPanel
extends PanelContainer

signal closed()

@onready var npc_list_box: VBoxContainer = %NPCListBox
@onready var social_portrait: CharacterPortrait = %SocialPortrait
@onready var npc_name_label: Label = %NPCNameLabel
@onready var npc_tags_label: Label = %NPCTagsLabel
@onready var affection_bar: ProgressBar = %AffectionBar
@onready var affection_val: Label = %AffectionVal
@onready var trust_row: HBoxContainer = %TrustRow
@onready var trust_bar: ProgressBar = %TrustBar
@onready var trust_val: Label = %TrustVal
@onready var header_meta_label: Label = %HeaderMetaLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var choices_box: VBoxContainer = %ChoicesBox
@onready var chat_btn: Button = %ChatBtn
@onready var quest_btn: Button = %QuestBtn
@onready var close_btn: Button = %CloseBtn

var _selected_npc: NPCProfile = null
var _active_daily: Dictionary = {}
var _trait_badges_row: HBoxContainer = null
var _trait1_panel: PanelContainer = null
var _trait1_label: Label = null
var _trait2_panel: PanelContainer = null
var _trait2_label: Label = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 6.0
	offset_top = 5.0
	offset_right = -6.0
	offset_bottom = -5.0
	PixelUITheme.apply_modern_panel(self, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	PixelUITheme.apply_primary_button(chat_btn, Vector4(6.0, 2.0, 6.0, 2.0))
	PixelUITheme.apply_secondary_button(close_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	header_meta_label.clip_text = true
	header_meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_build_trait_badges_row()
	chat_btn.pressed.connect(_on_chat_pressed)
	quest_btn.visible = false
	close_btn.pressed.connect(_on_close_pressed)

	UniverseDB.relationships_changed.connect(_refresh_selected_profile)
	GameState.player_resources_changed.connect(_refresh_header_meta)

	_populate_npc_list()
	if not UniverseDB.npcs.is_empty():
		_select_npc(UniverseDB.npcs[0])
	_refresh_header_meta()

func _build_trait_badges_row() -> void:
	if npc_tags_label == null or npc_tags_label.get_parent() == null:
		return
	var info_vbox: Node = npc_tags_label.get_parent()
	_trait_badges_row = HBoxContainer.new()
	_trait_badges_row.name = "TraitBadgesRow"
	_trait_badges_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait_badges_row.add_theme_constant_override("separation", 2)

	_trait1_panel = PanelContainer.new()
	_trait1_panel.name = "TraitBadge1"
	_trait1_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait1_label = Label.new()
	_trait1_label.name = "Trait1Label"
	_trait1_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_font: Font = PixelUITheme.get_crisp_ui_font()
	if ui_font != null:
		_trait1_label.add_theme_font_override("font", ui_font)
	_trait1_label.add_theme_font_size_override("font_size", 5)
	_trait1_panel.add_child(_trait1_label)
	_trait_badges_row.add_child(_trait1_panel)

	var dot := Label.new()
	dot.text = "·"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ui_font != null:
		dot.add_theme_font_override("font", ui_font)
	dot.add_theme_font_size_override("font_size", 5)
	dot.add_theme_color_override("font_color", Color(0.55, 0.65, 0.78, 0.85))
	_trait_badges_row.add_child(dot)

	_trait2_panel = PanelContainer.new()
	_trait2_panel.name = "TraitBadge2"
	_trait2_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait2_label = Label.new()
	_trait2_label.name = "Trait2Label"
	_trait2_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ui_font != null:
		_trait2_label.add_theme_font_override("font", ui_font)
	_trait2_label.add_theme_font_size_override("font_size", 5)
	_trait2_panel.add_child(_trait2_label)
	_trait_badges_row.add_child(_trait2_panel)

	info_vbox.add_child(_trait_badges_row)
	info_vbox.move_child(_trait_badges_row, npc_tags_label.get_index() + 1)

func _style_trait_badge(panel: PanelContainer, lbl: Label, text_val: String, state_kind: StringName) -> void:
	if panel == null or lbl == null:
		return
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
	panel.add_theme_stylebox_override("panel", sb)
	lbl.text = text_val
	lbl.add_theme_color_override("font_color", font_col)

func open_panel() -> void:
	visible = true
	if _selected_npc != null:
		var live_npc: NPCProfile = UniverseDB.find_npc_by_id(_selected_npc.id)
		_selected_npc = live_npc if live_npc != null else (UniverseDB.npcs[0] if not UniverseDB.npcs.is_empty() else null)
	elif not UniverseDB.npcs.is_empty():
		_selected_npc = UniverseDB.npcs[0]
	_populate_npc_list()
	_refresh_header_meta()
	_refresh_selected_profile()

func _populate_npc_list() -> void:
	for child in npc_list_box.get_children():
		child.queue_free()

	for npc in UniverseDB.npcs:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 6)
		btn.text = npc.full_name
		PixelUITheme.apply_secondary_button(btn, Vector4(4.0, 2.0, 4.0, 2.0))
		btn.pressed.connect(_select_npc.bind(npc))
		npc_list_box.add_child(btn)

func _select_npc(npc: NPCProfile) -> void:
	_selected_npc = npc
	_active_daily.clear()
	_clear_choices()
	dialogue_label.text = "Sohbet etmek icin asagidaki dugmeye bas. (Buyuk yan hikayeler kasaba mekanlarinda tetiklenir!)"
	_refresh_selected_profile()

func _refresh_header_meta() -> void:
	var avg_trust: int = UniverseDB.get_average_team_pitch_trust()
	var d_stats: Dictionary = UniverseDB.get_cast_discovery_stats()
	var status_str: String = " | HANGOVER" if (GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")) else ""
	header_meta_label.text = "%d TL | Guven:%d | #%s (%d/%d)%s" % [
		GameState.cash, avg_trust, UniverseDB.cast_code,
		int(d_stats["revealed"]), int(d_stats["total"]), status_str
	]

func _refresh_selected_profile() -> void:
	_refresh_header_meta()
	if _selected_npc == null:
		return

	npc_name_label.text = "%s (%d yas)" % [_selected_npc.full_name, _selected_npc.age]
	var t4: String = UniverseDB.get_tag_label("role", _selected_npc.role)
	var badge_info: Dictionary = UniverseDB.get_npc_trait_badge_info(_selected_npc)
	if bool(badge_info.get("is_anchor", false)):
		npc_tags_label.text = "%s · Sabit" % t4
	elif bool(badge_info.get("is_dynamic", false)):
		npc_tags_label.text = "%s · Ozel Kadro" % t4
	else:
		npc_tags_label.text = t4

	_style_trait_badge(
		_trait1_panel,
		_trait1_label,
		str(badge_info.get("trait1_label", "???")),
		&"trait1" if bool(badge_info.get("trait1_unlocked", false)) else &"locked"
	)
	_style_trait_badge(
		_trait2_panel,
		_trait2_label,
		str(badge_info.get("trait2_label", "???")),
		&"trait2" if bool(badge_info.get("trait2_unlocked", false)) else &"locked"
	)

	affection_bar.value = _selected_npc.affection
	affection_val.text = "%d" % roundi(_selected_npc.affection)

	trust_row.visible = _selected_npc.is_football_world
	if _selected_npc.is_football_world:
		trust_bar.value = _selected_npc.pitch_trust
		trust_val.text = "%d" % roundi(_selected_npc.pitch_trust)

	if social_portrait != null and _selected_npc.appearance != null:
		social_portrait.apply_appearance(_selected_npc.appearance)
		var expr: int = CharacterPortrait.EXPR_HAPPY if _selected_npc.affection >= 70.0 else (
			CharacterPortrait.EXPR_SAD if _selected_npc.affection < 35.0 else CharacterPortrait.EXPR_NEUTRAL
		)
		social_portrait.set_expression(expr, 0.0)

func _on_chat_pressed() -> void:
	if _selected_npc == null:
		return
	_active_daily = DialogueRunner.build_daily_chat(
		_selected_npc,
		UniverseDB.dialogues_data,
		UniverseDB.personalities_data,
		GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")
	)
	dialogue_label.text = str(_active_daily.get("line", ""))
	if social_portrait != null:
		social_portrait.trigger_talk(1.1)
	_clear_choices()
	var choices: Array = _active_daily.get("choices", [])
	for c in choices:
		if c is Dictionary:
			var ch_dict: Dictionary = c as Dictionary
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 6)
			btn.text = "> " + str(ch_dict.get("text", "..."))
			btn.pressed.connect(_on_daily_choice_picked.bind(ch_dict))
			choices_box.add_child(btn)

func _on_daily_choice_picked(choice: Dictionary) -> void:
	if _selected_npc == null:
		return
	var res: Dictionary = DialogueRunner.resolve_daily_choice(_selected_npc, choice, UniverseDB.personalities_data)
	_clear_choices()
	var aff_d: int = roundi(float(res.get("affection_delta", 0.0)))
	var tr_d: int = roundi(float(res.get("pitch_trust_delta", 0.0)))
	if social_portrait != null:
		var expr: int = CharacterPortrait.EXPR_HAPPY if (aff_d + tr_d) > 0 else (CharacterPortrait.EXPR_ANGRY if (aff_d + tr_d) < 0 else CharacterPortrait.EXPR_NEUTRAL)
		social_portrait.set_expression(expr, 1.1)
	var delta_txt: String = "Samimiyet %+d" % aff_d
	if _selected_npc.is_football_world:
		delta_txt += " | Saha Guveni %+d" % tr_d
	dialogue_label.text = "%s\n[%s]" % [str(res.get("feedback", "")), delta_txt]
	_refresh_selected_profile()

func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

func _on_close_pressed() -> void:
	visible = false
	closed.emit()
