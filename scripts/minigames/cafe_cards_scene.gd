class_name CafeCardsScene
extends Control

const INTERIOR_SCENE_PATH: String = "res://scenes/world/building_interior.tscn"
const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const CARDS_DIR: String = "res://assets/sprites/playing_cards/cards/"
const BACKS_DIR: String = "res://assets/sprites/playing_cards/backs/"
const TABLES_DIR: String = "res://assets/sprites/playing_cards/tables/"
const CHIPS_DIR: String = "res://assets/sprites/playing_cards/chips/"
const CARD_BACK_PATH: String = "res://assets/sprites/playing_cards/back_lattice_blue.png"
const DEALER_BUTTON_PATH: String = "res://assets/sprites/playing_cards/tables/button_dealer.png"
const BET_AMOUNT: int = 50
const SUIT_KEYS: PackedStringArray = ["spades", "hearts", "diamonds", "clubs"]
const RANK_KEYS: PackedStringArray = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const VALUE_CHIP_DEFS: Array[Dictionary] = [
	{ "value": 1000, "file": "chip_value_1K_yellow.png" },
	{ "value": 500, "file": "chip_value_500_purple.png" },
	{ "value": 100, "file": "chip_value_100_black.png" },
	{ "value": 50, "file": "chip_value_50_orange.png" },
	{ "value": 25, "file": "chip_value_25_green.png" },
	{ "value": 10, "file": "chip_value_10_blue.png" },
	{ "value": 5, "file": "chip_value_5_red.png" },
	{ "value": 1, "file": "chip_value_1_white.png" }
]

@onready var opp_holder: Node2D = %OppCharHolder
@onready var opp_name_label: Label = %OppNameLabel
@onready var speech_label: Label = %OppSpeechLabel
@onready var cash_label: Label = %TableCashLabel
@onready var opp_cards_box: HBoxContainer = %OppCardsBox
@onready var player_cards_box: HBoxContainer = %PlayerCardsBox
@onready var opp_sum_label: Label = %OppSumLabel
@onready var player_sum_label: Label = %PlayerSumLabel
@onready var status_label: Label = %TableStatusLabel

@onready var deal_btn: Button = %TableDealBtn
@onready var hit_btn: Button = %TableHitBtn
@onready var stand_btn: Button = %TableStandBtn
@onready var tea_btn: Button = %TableTeaBtn
@onready var leave_btn: Button = %TableLeaveBtn

var _opp_npc: NPCProfile = null
var _opp_visual: ProceduralCharacter = null
var _deck_shoe: Array[Dictionary] = []
var _player_cards: Array[Dictionary] = []
var _opp_cards: Array[Dictionary] = []
var _round_active: bool = false
var _card_back_tex: Texture2D = null
var _loan_btn: Button = null
var _venue_theme: Dictionary = {}
var _dealer_icon: TextureRect = null
var _dealer_label: Label = null
var _pot_label: Label = null
var _pot_chips_box: HBoxContainer = null
var _bankroll_chips_box: HBoxContainer = null
var _return_interior_id: StringName = &"corner_cafe"

static func resolve_venue_theme(interior_id: StringName, country_code: String, map_id: String) -> Dictionary:
	if interior_id == &"nightclub":
		return {
			"theme_id": "nightclub_vip",
			"venue_tag": "VIP LOUNGE",
			"felt_path": TABLES_DIR + "felt_charcoal.png",
			"back_path": BACKS_DIR + "back_emblem_purple.png",
			"wood_color": Color(0.10, 0.07, 0.14, 1.0),
			"frame_bg": Color(0.10, 0.08, 0.16, 0.42),
			"frame_border": Color(0.58, 0.30, 0.72, 1.0),
			"portrait_bg": Color(0.08, 0.06, 0.14, 0.92)
		}
	if country_code != "TR":
		return {
			"theme_id": "foreign_pub",
			"venue_tag": "PUB MASASI",
			"felt_path": TABLES_DIR + "felt_red.png",
			"back_path": BACKS_DIR + "back_emblem_red.png",
			"wood_color": Color(0.24, 0.11, 0.08, 1.0),
			"frame_bg": Color(0.26, 0.06, 0.07, 0.36),
			"frame_border": Color(0.68, 0.46, 0.22, 1.0),
			"portrait_bg": Color(0.18, 0.05, 0.06, 0.92)
		}
	if map_id.begins_with("city_") or interior_id == &"bistro_cafe" or interior_id == &"gol_cafe":
		return {
			"theme_id": "city_lounge",
			"venue_tag": "SEHIR SALONU",
			"felt_path": TABLES_DIR + "felt_blue.png",
			"back_path": BACKS_DIR + "back_emblem_blue.png",
			"wood_color": Color(0.11, 0.14, 0.20, 1.0),
			"frame_bg": Color(0.05, 0.14, 0.26, 0.38),
			"frame_border": Color(0.32, 0.50, 0.72, 1.0),
			"portrait_bg": Color(0.05, 0.10, 0.18, 0.92)
		}
	return {
		"theme_id": "town_kahve",
		"venue_tag": "KOSE KAHVE",
		"felt_path": TABLES_DIR + "felt_green.png",
		"back_path": BACKS_DIR + "back_lattice_blue.png",
		"wood_color": Color(0.24, 0.15, 0.09, 1.0),
		"frame_bg": Color(0.06, 0.25, 0.13, 0.35),
		"frame_border": Color(0.45, 0.28, 0.15, 1.0),
		"portrait_bg": Color(0.04, 0.16, 0.08, 0.90)
	}

static func pick_value_chip_paths(amount: int, max_chips: int = 3) -> Array[String]:
	var out: Array[String] = []
	var rem: int = maxi(amount, 0)
	var limit: int = maxi(max_chips, 1)
	if rem <= 0:
		var fallback: String = CHIPS_DIR + "chip_value_5_red.png"
		if ResourceLoader.exists(fallback):
			out.append(fallback)
		return out
	for def in VALUE_CHIP_DEFS:
		var val: int = int(def["value"])
		var path: String = CHIPS_DIR + str(def["file"])
		while rem >= val and out.size() < limit:
			if ResourceLoader.exists(path):
				out.append(path)
			rem -= val
		if out.size() >= limit:
			break
	if out.is_empty():
		var min_path: String = CHIPS_DIR + "chip_value_1_white.png"
		if ResourceLoader.exists(min_path):
			out.append(min_path)
	return out

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	MusicManager.play_track(&"arcade", 0.5)
	_return_interior_id = GameState.current_interior_id if GameState.current_interior_id != &"" else &"corner_cafe"
	_apply_venue_theme()
	_build_table_chip_and_dealer_trays()

	_opp_npc = _pick_opponent()
	_opp_visual = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_opp_visual.scale = Vector2(1.75, 1.75)
	opp_holder.add_child(_opp_visual)
	if _opp_npc != null and _opp_npc.appearance != null:
		_opp_visual.apply_appearance(_opp_npc.appearance)
		_opp_visual.update_locomotion(Vector2.ZERO, Vector2.DOWN, 0.0, 0.0)
	var v_tag: String = str(_venue_theme.get("venue_tag", ""))
	var base_opp_name: String = _opp_npc.full_name if _opp_npc != null else "Kasabali"
	opp_name_label.text = ("%s · %s" % [base_opp_name, v_tag]) if not v_tag.is_empty() else base_opp_name
	speech_label.text = "\"Hadi bakalim %s, 50 TL ortaya koy da 21 atalim!\"" % GameState.player_name

	deal_btn.pressed.connect(_start_hand)
	hit_btn.pressed.connect(_on_hit)
	stand_btn.pressed.connect(_on_stand)
	tea_btn.pressed.connect(_on_tea)
	leave_btn.pressed.connect(_on_leave)
	_build_loan_button()

	_refill_shoe()
	_set_in_round(false)
	_refresh_cash()

func _apply_venue_theme() -> void:
	_venue_theme = resolve_venue_theme(_return_interior_id, GameState.current_country_code, GameState.current_map_id)
	var back_path: String = str(_venue_theme.get("back_path", CARD_BACK_PATH))
	if not ResourceLoader.exists(back_path):
		back_path = CARD_BACK_PATH
	_card_back_tex = load(back_path) as Texture2D

	var felt_path: String = str(_venue_theme.get("felt_path", ""))
	var felt_rect: TextureRect = get_node_or_null("FeltTile") as TextureRect
	if felt_rect != null and not felt_path.is_empty() and ResourceLoader.exists(felt_path):
		felt_rect.texture = load(felt_path) as Texture2D
		felt_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var wood_bg: ColorRect = get_node_or_null("WoodBg") as ColorRect
	if wood_bg != null:
		wood_bg.color = _venue_theme.get("wood_color", Color(0.24, 0.15, 0.09, 1.0)) as Color
	var table_felt: PanelContainer = get_node_or_null("TableFelt") as PanelContainer
	if table_felt != null:
		var base_sb: StyleBox = table_felt.get_theme_stylebox("panel")
		if base_sb is StyleBoxFlat:
			var dup_sb: StyleBoxFlat = (base_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			dup_sb.bg_color = _venue_theme.get("frame_bg", dup_sb.bg_color) as Color
			dup_sb.border_color = _venue_theme.get("frame_border", dup_sb.border_color) as Color
			table_felt.add_theme_stylebox_override("panel", dup_sb)
	var opp_bg: ColorRect = get_node_or_null("TableFelt/VBox/TopRow/OppPortraitBg") as ColorRect
	if opp_bg != null:
		opp_bg.color = _venue_theme.get("portrait_bg", opp_bg.color) as Color

	# Eski arka-plan etiketsiz cipleri gizle; on planda deger yazili cipler + dealer pulu gorunur
	for legacy_name in ["ChipLeft", "ChipRight"]:
		var legacy_chip: Control = get_node_or_null(legacy_name) as Control
		if legacy_chip != null:
			legacy_chip.visible = false

func _build_table_chip_and_dealer_trays() -> void:
	var opp_area: HBoxContainer = opp_cards_box.get_parent() as HBoxContainer
	if opp_area != null:
		var dealer_tray := VBoxContainer.new()
		dealer_tray.name = "DealerTray"
		dealer_tray.custom_minimum_size = Vector2(54.0, 34.0)
		dealer_tray.alignment = BoxContainer.ALIGNMENT_CENTER
		dealer_tray.add_theme_constant_override("separation", 1)
		opp_area.add_child(dealer_tray)

		var dealer_row := HBoxContainer.new()
		dealer_row.alignment = BoxContainer.ALIGNMENT_END
		dealer_row.add_theme_constant_override("separation", 3)
		dealer_tray.add_child(dealer_row)

		_dealer_icon = TextureRect.new()
		_dealer_icon.name = "DealerButtonIcon"
		_dealer_icon.custom_minimum_size = Vector2(16.0, 16.0)
		_dealer_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dealer_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_dealer_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_dealer_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_dealer_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(DEALER_BUTTON_PATH):
			_dealer_icon.texture = load(DEALER_BUTTON_PATH) as Texture2D
		dealer_row.add_child(_dealer_icon)

		_bankroll_chips_box = HBoxContainer.new()
		_bankroll_chips_box.name = "BankrollChipsBox"
		_bankroll_chips_box.alignment = BoxContainer.ALIGNMENT_END
		_bankroll_chips_box.add_theme_constant_override("separation", 1)
		dealer_row.add_child(_bankroll_chips_box)

		_dealer_label = Label.new()
		_dealer_label.name = "DealerStatusLabel"
		_dealer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_dealer_label.add_theme_font_size_override("font_size", 4)
		_dealer_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 0.92))
		_dealer_label.text = "KASA [D]"
		dealer_tray.add_child(_dealer_label)

	var player_area: HBoxContainer = player_cards_box.get_parent() as HBoxContainer
	if player_area != null:
		var pot_tray := VBoxContainer.new()
		pot_tray.name = "PotChipsTray"
		pot_tray.custom_minimum_size = Vector2(54.0, 34.0)
		pot_tray.alignment = BoxContainer.ALIGNMENT_CENTER
		pot_tray.add_theme_constant_override("separation", 1)
		player_area.add_child(pot_tray)

		_pot_chips_box = HBoxContainer.new()
		_pot_chips_box.name = "PotChipsBox"
		_pot_chips_box.alignment = BoxContainer.ALIGNMENT_END
		_pot_chips_box.add_theme_constant_override("separation", 2)
		pot_tray.add_child(_pot_chips_box)

		_pot_label = Label.new()
		_pot_label.name = "PotAmountLabel"
		_pot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_pot_label.add_theme_font_size_override("font_size", 4)
		_pot_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 0.96))
		_pot_label.text = "BAHIS: %d TL" % BET_AMOUNT
		pot_tray.add_child(_pot_label)

func _make_chip_widget(tex_path: String, chip_px: float, animate_pop: bool) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(chip_px, chip_px)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(tex_path):
		tr.texture = load(tex_path) as Texture2D
	if animate_pop:
		tr.pivot_offset = Vector2(chip_px * 0.5, chip_px * 0.5)
		tr.scale = Vector2(0.4, 0.4)
		var tw := tr.create_tween()
		tw.tween_property(tr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tr

func _refresh_table_chips(animate_pot: bool = false) -> void:
	if _pot_chips_box != null:
		for ch in _pot_chips_box.get_children():
			ch.queue_free()
		var pot_paths: Array[String] = []
		if _round_active:
			var fifty_path: String = CHIPS_DIR + "chip_value_50_orange.png"
			if ResourceLoader.exists(fifty_path):
				pot_paths = [fifty_path, fifty_path]
			else:
				pot_paths = pick_value_chip_paths(BET_AMOUNT * 2, 2)
			if _pot_label != null:
				_pot_label.text = "ORTA: %d TL" % (BET_AMOUNT * 2)
		else:
			pot_paths = pick_value_chip_paths(BET_AMOUNT, 2)
			if _pot_label != null:
				_pot_label.text = "BAHIS: %d TL" % BET_AMOUNT
		for p in pot_paths:
			_pot_chips_box.add_child(_make_chip_widget(p, 20.0, animate_pot))

	if _bankroll_chips_box != null:
		for ch in _bankroll_chips_box.get_children():
			ch.queue_free()
		var bank_paths: Array[String] = pick_value_chip_paths(maxi(GameState.cash, 25), 2)
		for p in bank_paths:
			_bankroll_chips_box.add_child(_make_chip_widget(p, 16.0, false))

	if _dealer_icon != null:
		_dealer_icon.modulate = Color(1.0, 0.96, 0.72, 1.0) if _round_active else Color(0.88, 0.90, 0.96, 0.85)
		if animate_pot:
			_dealer_icon.pivot_offset = Vector2(8.0, 8.0)
			_dealer_icon.scale = Vector2(1.22, 1.22)
			var tw_d := _dealer_icon.create_tween()
			tw_d.tween_property(_dealer_icon, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _dealer_label != null:
		_dealer_label.text = "DAGITIYOR [D]" if _round_active else "KASA [D]"

func _build_loan_button() -> void:
	var action_row: Node = deal_btn.get_parent()
	if action_row == null:
		return
	_loan_btn = Button.new()
	_loan_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loan_btn.add_theme_font_size_override("font_size", 5)
	_loan_btn.add_theme_color_override("font_color", Color(1.0, 0.45, 0.36, 1.0))
	_loan_btn.text = "Vadeli Borc (+500 TL -> 600 TL)"
	_loan_btn.visible = false
	_loan_btn.pressed.connect(_on_take_table_loan)
	action_row.add_child(_loan_btn)
	action_row.move_child(_loan_btn, deal_btn.get_index() + 1)

func _on_take_table_loan() -> void:
	if _round_active:
		return
	var owed: int = GameState.take_loan(500, 0.20, 2)
	SoundFX.play_cash()
	speech_label.text = "\"Arka masadaki adam 500 TL uzatti: 'Iki haftaya %d TL alirim, geciktirme.'\"" % owed
	status_label.modulate = Color(1.0, 0.78, 0.36, 1.0)
	status_label.text = "VADELI BORC ALINDI: +500 TL (Toplam Borc: %d TL | Vade: Hafta %d | Stres +12)" % [GameState.debt, GameState.debt_due_week]
	_refresh_cash()

func _pick_opponent() -> NPCProfile:
	var pool: Array[NPCProfile] = []
	for n in UniverseDB.npcs:
		if n.role == &"teammate" or n.role == &"shopkeeper" or n.role == &"captain":
			pool.append(n)
	if pool.is_empty():
		return null
	return pool[randi() % pool.size()]

func _refill_shoe() -> void:
	_deck_shoe.clear()
	for suit in SUIT_KEYS:
		for rank in RANK_KEYS:
			var val: int = 11 if rank == "A" else (10 if (rank == "J" or rank == "Q" or rank == "K") else int(rank))
			_deck_shoe.append({
				"suit": suit,
				"rank": rank,
				"val": val,
				"tex_path": "%scard_classic_%s_%s.png" % [CARDS_DIR, suit, rank]
			})
	_deck_shoe.shuffle()

func _draw_card() -> Dictionary:
	if _deck_shoe.size() < 6:
		_refill_shoe()
	return _deck_shoe.pop_back() as Dictionary

func _calc_sum(cards: Array[Dictionary]) -> int:
	var total: int = 0
	var aces: int = 0
	for c in cards:
		total += int(c["val"])
		if int(c["val"]) == 11:
			aces += 1
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total

func _make_card_widget(card: Dictionary, hidden: bool) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(24.0, 36.0)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if hidden:
		tr.texture = _card_back_tex
	else:
		var t_path: String = str(card.get("tex_path", ""))
		if ResourceLoader.exists(t_path):
			tr.texture = load(t_path) as Texture2D
		else:
			tr.texture = _card_back_tex

	tr.pivot_offset = Vector2(12.0, 18.0)
	tr.scale = Vector2(0.45, 0.45)
	var tw := tr.create_tween()
	tw.tween_property(tr, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tr

func _render_hands(hide_opp_second: bool) -> void:
	for c in opp_cards_box.get_children():
		c.queue_free()
	for c in player_cards_box.get_children():
		c.queue_free()

	for i in range(_opp_cards.size()):
		opp_cards_box.add_child(_make_card_widget(_opp_cards[i], hide_opp_second and i >= 1))
	for c in _player_cards:
		player_cards_box.add_child(_make_card_widget(c, false))

	opp_sum_label.text = "Rakip: ?" if hide_opp_second else "Rakip: %d" % _calc_sum(_opp_cards)
	player_sum_label.text = "Elin: %d" % _calc_sum(_player_cards)

func _start_hand() -> void:
	if GameState.cash < BET_AMOUNT:
		SoundFX.play_error()
		status_label.modulate = Color(1.0, 0.42, 0.36, 1.0)
		status_label.text = "Masaya oturmak icin en az %d TL gerekli!" % BET_AMOUNT
		return
	GameState.modify_cash(-BET_AMOUNT)
	SoundFX.play_card()
	_refresh_cash()
	_player_cards = [_draw_card(), _draw_card()]
	_opp_cards = [_draw_card(), _draw_card()]
	_round_active = true
	_set_in_round(true)
	_refresh_table_chips(true)
	_render_hands(true)
	speech_label.text = "\"Kartlar dagitildi! Bakalim riske girecek misin?\""
	status_label.modulate = Color(1.0, 0.92, 0.48, 1.0)
	status_label.text = "Ortada 100 TL var! Kart Cek veya Kal."
	if _calc_sum(_player_cards) == 21:
		_resolve_hand()

func _on_hit() -> void:
	if not _round_active:
		return
	SoundFX.play_card()
	_player_cards.append(_draw_card())
	_render_hands(true)
	speech_label.text = "\"Cesur hamle!\""
	if _calc_sum(_player_cards) >= 21:
		_resolve_hand()

func _on_stand() -> void:
	if not _round_active:
		return
	SoundFX.play_click()
	while _calc_sum(_opp_cards) < 17:
		_opp_cards.append(_draw_card())
	_resolve_hand()

func _resolve_hand() -> void:
	_round_active = false
	_set_in_round(false)
	_render_hands(false)
	var p_sum: int = _calc_sum(_player_cards)
	var o_sum: int = _calc_sum(_opp_cards)

	if p_sum > 21:
		SoundFX.play_error()
		GameState.modify_stress(5.0)
		GameState.spiral_trackers["gambling_losses_streak"] = int(GameState.spiral_trackers.get("gambling_losses_streak", 0)) + 1
		GameState.evaluate_spiral_thresholds()
		speech_label.text = "\"Haha, 21'i astin dostum! Bu el benim.\""
		status_label.modulate = Color(1.0, 0.42, 0.36, 1.0)
		status_label.text = "YANDIN! (-50 TL | Stres +5)"
	elif o_sum > 21 or p_sum > o_sum:
		SoundFX.play_cash()
		GameState.modify_cash(BET_AMOUNT * 2)
		GameState.modify_stress(-6.0)
		GameState.spiral_trackers["gambling_losses_streak"] = 0
		if _opp_npc != null:
			_opp_npc.affection = clampf(_opp_npc.affection + 3.0, 0.0, 100.0)
			UniverseDB.relationships_changed.emit()
		speech_label.text = "\"Helal olsun %s! Iyi okudun masayi.\"" % GameState.player_name
		status_label.modulate = Color(0.45, 1.0, 0.58, 1.0)
		status_label.text = "KAZANDIN! (+50 TL net | Stres -6 | Samimiyet +3)"
	elif p_sum == o_sum:
		SoundFX.play_click()
		GameState.modify_cash(BET_AMOUNT)
		speech_label.text = "\"Berabere! Paralar iade.\""
		status_label.modulate = Color(0.72, 0.94, 1.0, 1.0)
		status_label.text = "BERABERE (Bahis iade)"
	else:
		SoundFX.play_error()
		GameState.modify_stress(5.0)
		GameState.spiral_trackers["gambling_losses_streak"] = int(GameState.spiral_trackers.get("gambling_losses_streak", 0)) + 1
		GameState.evaluate_spiral_thresholds()
		speech_label.text = "\"Kusura bakma, kagitlar benden yana!\""
		status_label.modulate = Color(1.0, 0.42, 0.36, 1.0)
		status_label.text = "RAKIP KAZANDI (-50 TL | Stres +5)"
	_refresh_cash()

func _on_tea() -> void:
	if _round_active:
		return
	if GameState.cash < 35:
		SoundFX.play_error()
		status_label.modulate = Color(1.0, 0.42, 0.36, 1.0)
		status_label.text = "Cay icin 35 TL gerekli!"
		return
	SoundFX.play_confirm()
	GameState.modify_cash(-35)
	GameState.modify_stamina(16.0)
	_refresh_cash()
	speech_label.text = "\"Afiyet olsun! Tavsan kani cay iyi gider.\""
	status_label.modulate = Color(0.65, 0.98, 0.72, 1.0)
	status_label.text = "Cay ictin! Stamina: %%%d" % roundi(GameState.current_stamina)

func _set_in_round(v: bool) -> void:
	hit_btn.visible = v
	stand_btn.visible = v
	deal_btn.visible = not v
	tea_btn.visible = not v
	leave_btn.disabled = v
	if _loan_btn != null:
		_loan_btn.visible = (not v) and (GameState.cash < BET_AMOUNT)

func _refresh_cash() -> void:
	var debt_tag: String = (" [BORC:%d]" % GameState.debt) if GameState.debt > 0 else ""
	cash_label.text = "Nakit: %d TL%s | STR:%%%d | E:%%%d" % [GameState.cash, debt_tag, roundi(GameState.stress), roundi(GameState.current_stamina)]
	if _loan_btn != null:
		_loan_btn.visible = (not _round_active) and (GameState.cash < BET_AMOUNT)
	_refresh_table_chips(false)

func _on_leave() -> void:
	SoundFX.play_door()
	GameState.current_interior_id = _return_interior_id
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "dither_fade", 0.24)
