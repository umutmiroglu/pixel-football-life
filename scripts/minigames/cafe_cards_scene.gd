class_name CafeCardsScene
extends Control

const INTERIOR_SCENE_PATH: String = "res://scenes/world/building_interior.tscn"
const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const CARDS_DIR: String = "res://assets/sprites/playing_cards/cards/"
const CARD_BACK_PATH: String = "res://assets/sprites/playing_cards/back_lattice_blue.png"
const BET_AMOUNT: int = 50
const SUIT_KEYS: PackedStringArray = ["spades", "hearts", "diamonds", "clubs"]
const RANK_KEYS: PackedStringArray = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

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

func _ready() -> void:
	Engine.time_scale = 1.0
	MusicManager.play_track(&"arcade", 0.5)
	_card_back_tex = load(CARD_BACK_PATH) as Texture2D

	_opp_npc = _pick_opponent()
	_opp_visual = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	_opp_visual.scale = Vector2(1.75, 1.75)
	opp_holder.add_child(_opp_visual)
	if _opp_npc != null and _opp_npc.appearance != null:
		_opp_visual.apply_appearance(_opp_npc.appearance)
		_opp_visual.update_locomotion(Vector2.ZERO, Vector2.DOWN, 0.0, 0.0)
	opp_name_label.text = _opp_npc.full_name if _opp_npc != null else "Kasabali"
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

func _on_leave() -> void:
	SoundFX.play_door()
	GameState.current_interior_id = &"corner_cafe"
	SceneTransition.change_scene(INTERIOR_SCENE_PATH, "dither_fade", 0.24)
