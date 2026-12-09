class_name NegotiationModal
extends PanelContainer

signal closed(did_transfer: bool)

const FOREIGN_COUNTRIES: PackedStringArray = ["EN", "ES", "IT", "DE", "BR", "FR"]

@onready var mode_renew_btn: Button = %ModeRenewBtn
@onready var mode_transfer_btn: Button = %ModeTransferBtn
@onready var close_btn: Button = %CloseBtn

@onready var neg_portrait: CharacterPortrait = %NegPortrait
@onready var name_label: Label = %NegNameLabel
@onready var club_label: Label = %NegClubLabel
@onready var tags_label: Label = %NegTagsLabel
@onready var patience_bar: ProgressBar = %PatienceBar
@onready var patience_val: Label = %PatienceVal
@onready var speech_label: Label = %NegSpeechLabel

@onready var wage_minus_btn: Button = %WageMinusBtn
@onready var wage_val_label: Label = %WageValLabel
@onready var wage_plus_btn: Button = %WagePlusBtn

@onready var bonus_minus_btn: Button = %BonusMinusBtn
@onready var bonus_val_label: Label = %BonusValLabel
@onready var bonus_plus_btn: Button = %BonusPlusBtn

@onready var years_minus_btn: Button = %YearsMinusBtn
@onready var years_val_label: Label = %YearsValLabel
@onready var years_plus_btn: Button = %YearsPlusBtn

@onready var starter_check: CheckBox = %StarterCheck
@onready var submit_btn: Button = %SubmitOfferBtn

var _counterparty: NPCProfile = null
var _target_club_name: String = ""
var _target_country_code: String = "TR"
var _target_club_tier: String = "town"
var _target_map_id: String = "town_coastal"
var _is_transfer: bool = false
var _transfer_offers: Array[Dictionary] = []
var _selected_offer_idx: int = 0
var _offer_bar: HBoxContainer = null
var _offer_buttons: Array[Button] = []

var _patience: float = 100.0
var _patience_mult: float = 1.0
var _max_fair_wage: int = 550
var _max_fair_bonus: int = 300

var _offer_wage: int = 500
var _offer_bonus: int = 250
var _offer_years: int = 2
var _offer_starter: bool = false

var _negotiation_done: bool = false
var _transfer_signed: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 8.0
	offset_top = 6.0
	offset_right = -8.0
	offset_bottom = -6.0
	visible = false
	PixelUITheme.apply_modern_panel(self, "panel", Vector4(7.0, 6.0, 7.0, 6.0))
	PixelUITheme.apply_secondary_button(mode_renew_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_secondary_button(mode_transfer_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_secondary_button(close_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	PixelUITheme.apply_primary_button(submit_btn, Vector4(6.0, 3.0, 6.0, 3.0))
	for b in [wage_minus_btn, wage_plus_btn, bonus_minus_btn, bonus_plus_btn, years_minus_btn, years_plus_btn]:
		PixelUITheme.apply_secondary_button(b, Vector4(4.0, 1.0, 4.0, 1.0))
	mode_transfer_btn.text = "Transfer Teklifleri (3)"
	_build_offer_selector_bar()

	mode_renew_btn.pressed.connect(_start_renewal_session)
	mode_transfer_btn.pressed.connect(_start_foreign_transfer_session)
	close_btn.pressed.connect(_on_close_pressed)

	wage_minus_btn.pressed.connect(func() -> void: _adjust_wage(-50))
	wage_plus_btn.pressed.connect(func() -> void: _adjust_wage(50))
	bonus_minus_btn.pressed.connect(func() -> void: _adjust_bonus(-50))
	bonus_plus_btn.pressed.connect(func() -> void: _adjust_bonus(50))
	years_minus_btn.pressed.connect(func() -> void: _adjust_years(-1))
	years_plus_btn.pressed.connect(func() -> void: _adjust_years(1))
	starter_check.toggled.connect(func(v: bool) -> void: _offer_starter = v)
	submit_btn.pressed.connect(_on_submit_offer)

func _build_offer_selector_bar() -> void:
	var vbox: VBoxContainer = $VBox as VBoxContainer
	if vbox == null:
		return
	_offer_bar = HBoxContainer.new()
	_offer_bar.add_theme_constant_override("separation", 3)
	_offer_bar.visible = false
	vbox.add_child(_offer_bar)
	vbox.move_child(_offer_bar, 1)

	_offer_buttons.clear()
	for i in 3:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 5)
		btn.pressed.connect(_select_transfer_offer.bind(i))
		_offer_bar.add_child(btn)
		_offer_buttons.append(btn)

func open_negotiation() -> void:
	visible = true
	_transfer_signed = false
	_transfer_offers.clear()
	_start_renewal_session()

func _start_renewal_session() -> void:
	_is_transfer = false
	if _offer_bar != null:
		_offer_bar.visible = false
	_target_club_name = GameState.current_club_name
	_target_country_code = GameState.current_country_code
	_target_club_tier = GameState.current_club_tier
	_target_map_id = GameState.current_map_id
	var chair: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
	if chair == null:
		chair = _make_temp_director(GameState.current_country_code)
	_counterparty = chair
	_init_session_numbers(1.0)
	var perf_renew: Dictionary = GameState.get_recent_season_performance_tier()
	var s_trophies: int = int(perf_renew.get("season_trophies", 0))
	if GameState.has_flag("nephew_chairman_favor"):
		speech_label.modulate = Color(0.76, 0.98, 0.78, 1.0)
		speech_label.text = "\"Otur bakalim aslanim %s. Yegenime yaptigin o asisti unutmadim, bu masada kredin acik!\"" % GameState.player_name
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.2)
	elif GameState.has_flag("nephew_defied_chairman"):
		speech_label.modulate = Color(1.0, 0.78, 0.56, 1.0)
		speech_label.text = "\"Otur bakalim %s. Gecen mac benim lafimi cigneyip kendi sovunu yaptin ya, simdi sira benim kalemimde!\"" % GameState.player_name
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_ANGRY, 1.25)
	elif GameState.has_flag("car_bonus_chairman_favor"):
		speech_label.modulate = Color(0.76, 0.98, 0.78, 1.0)
		speech_label.text = "\"Otur bakalim %s. Arka sokaktaki o ufak meselede agzini sikica tuttun, bu masada kredin acik!\"" % GameState.player_name
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.2)
	elif GameState.has_flag("car_bonus_defied_chairman"):
		speech_label.modulate = Color(1.0, 0.78, 0.56, 1.0)
		speech_label.text = "\"Otur bakalim %s. Prim meselesinde beni takim onunde koseye sikistirdin ya, simdi kalem benim elimde!\"" % GameState.player_name
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_ANGRY, 1.25)
	elif s_trophies >= 1:
		speech_label.modulate = Color(1.0, 0.92, 0.48, 1.0)
		speech_label.text = "\"Bu sezon kazandigin %d kupa ile masada elin cok guclu %s! Seni tutmak icin butceyi zorlayabiliriz.\"" % [s_trophies, GameState.player_name]
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.25)
	else:
		speech_label.modulate = Color(0.92, 0.96, 1.0, 1.0)
		speech_label.text = "\"Otur bakalim %s. Kulubumuzde kalmak istiyorsan sartlarini masaya koy.\"" % GameState.player_name
		_refresh_ui()
		neg_portrait.set_expression(CharacterPortrait.EXPR_THINKING, 1.15)

func _start_foreign_transfer_session() -> void:
	_is_transfer = true
	if _transfer_offers.is_empty():
		_generate_three_transfer_offers()
	if _offer_bar != null:
		_offer_bar.visible = true
	_select_transfer_offer(0)

func _generate_three_transfer_offers() -> void:
	_transfer_offers.clear()
	var other_countries := PackedStringArray()
	for c in FOREIGN_COUNTRIES:
		if c != GameState.current_country_code:
			other_countries.append(c)
	if GameState.current_country_code != "TR":
		other_countries.append("TR")

	var perf: Dictionary = GameState.get_recent_season_performance_tier()
	var city_open: bool = bool(perf.get("qualified_for_city", false))
	var s_trophies: int = int(perf.get("season_trophies", 0))

	# Teklif 1: Farklı tip bir Kasaba kulübü (yurt içi veya komşu lig)
	var c1: String = GameState.current_country_code if randf() < 0.45 else other_countries[randi() % other_countries.size()]
	var m1: String = GameState.pick_map_for_club(c1, "town", GameState.current_map_id)
	_transfer_offers.append({
		"club": NameGenerator.generate_club_name(c1, "town"),
		"country": c1,
		"tier": "town",
		"map_id": m1,
		"mult": randf_range(1.15, 1.36) if city_open else randf_range(1.02, 1.18),
		"director": _make_temp_director(c1)
	})

	# Teklif 2: Yurt dışı kulüp (Şehir kapısı açıksa yüksek ihtimalle şehir, değilse kasaba)
	var c2: String = other_countries[randi() % other_countries.size()]
	var city_chance_2: float = 0.70 if s_trophies >= 1 else 0.42
	var t2: String = "city" if (city_open and randf() < city_chance_2) else "town"
	var m2: String = GameState.pick_map_for_club(c2, t2, m1)
	_transfer_offers.append({
		"club": NameGenerator.generate_club_name(c2, t2),
		"country": c2,
		"tier": t2,
		"map_id": m2,
		"mult": randf_range(1.42, 1.72) if t2 == "city" else randf_range(1.12, 1.32),
		"director": _make_temp_director(c2)
	})

	# Teklif 3: Performansla hak edilmiş BÜYÜK ŞEHİR KULÜBÜ (kötü sezonda 3. teklif de gerçekçi bir Kasaba kulübü olur!)
	var c3: String = other_countries[randi() % other_countries.size()]
	if randf() < 0.30:
		c3 = GameState.current_country_code
	var t3: String = "city" if city_open else "town"
	var m3: String = GameState.pick_map_for_club(c3, t3, m2 if t2 == t3 else GameState.current_map_id)
	var mult3: float = randf_range(1.80, 2.20) if (t3 == "city" and s_trophies >= 1) else (randf_range(1.65, 1.98) if t3 == "city" else randf_range(1.18, 1.36))
	_transfer_offers.append({
		"club": NameGenerator.generate_club_name(c3, t3),
		"country": c3,
		"tier": t3,
		"map_id": m3,
		"mult": mult3,
		"director": _make_temp_director(c3)
	})

	for i in range(mini(_offer_buttons.size(), _transfer_offers.size())):
		var off: Dictionary = _transfer_offers[i]
		var meta: Dictionary = GameState.get_map_meta(str(off["map_id"]))
		var tier_tag: String = "SEHIR" if str(off["tier"]) == "city" else "KASABA"
		_offer_buttons[i].text = "%d. [%s] %s (%s)" % [i + 1, tier_tag, str(meta.get("short_label", "Harita")), str(off["country"])]

func _select_transfer_offer(idx: int) -> void:
	if idx < 0 or idx >= _transfer_offers.size():
		return
	SoundFX.play_click()
	_selected_offer_idx = idx
	for i in range(_offer_buttons.size()):
		_offer_buttons[i].modulate = Color(1.0, 0.92, 0.36, 1.0) if i == idx else Color(0.75, 0.84, 0.95, 1.0)

	var off: Dictionary = _transfer_offers[idx]
	_target_club_name = str(off["club"])
	_target_country_code = str(off["country"])
	_target_club_tier = str(off["tier"])
	_target_map_id = str(off["map_id"])
	_counterparty = off["director"] as NPCProfile
	_init_session_numbers(float(off["mult"]))

	var meta: Dictionary = GameState.get_map_meta(_target_map_id)
	var tier_lbl: String = "BUYUK SEHIR" if _target_club_tier == "city" else "KASABA"
	speech_label.modulate = Color(0.75, 0.94, 1.0, 1.0)
	speech_label.text = "\"Merhaba %s! %s (%s — %s • %s) adina geldim. Seni kadromuzda gormek istiyoruz!\"" % [
		GameState.player_name, _target_club_name, _target_country_code, tier_lbl, str(meta.get("short_label", ""))
	]
	_refresh_ui()
	neg_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.15)

func _make_temp_director(country_code: String) -> NPCProfile:
	var n := NPCProfile.new()
	n.id = &"foreign_director"
	n.full_name = "%s (Direktor)" % NameGenerator.generate_male_name(country_code, true)
	n.age = randi_range(42, 60)
	var temps: Array[StringName] = [&"calm", &"aggressive", &"arrogant", &"cheerful"]
	var ints: Array[StringName] = [&"money", &"tactics", &"cars"]
	var phils: Array[StringName] = [&"machiavellian", &"perfectionist", &"stoic", &"loyal"]
	n.temperament = temps[randi() % temps.size()]
	n.interest = ints[randi() % ints.size()]
	n.philosophy = phils[randi() % phils.size()]
	n.role = &"chairman"
	n.is_football_world = true
	n.affection = 50.0
	n.pitch_trust = 60.0
	n.appearance = CharacterAppearance.create_random(Color(0.22, 0.24, 0.34, 1.0), Color(0.14, 0.16, 0.22, 1.0), -1, false, &"suit", true)
	if n.age >= 48:
		n.appearance.hair_color_idx = 5 if randf() < 0.7 else 0
	return n

func _init_session_numbers(club_mult: float) -> void:
	_negotiation_done = false
	_patience = 100.0
	_patience_mult = 1.0
	var temp_dict: Dictionary = UniverseDB.personalities_data.get("temperament", {})
	var t_info: Dictionary = temp_dict.get(String(_counterparty.temperament), {})
	_patience_mult = float(t_info.get("patience", 1.0))

	var perf_tier: Dictionary = GameState.get_recent_season_performance_tier()
	var trophy_leverage: float = float(perf_tier.get("leverage_mult", 1.0))
	if int(perf_tier.get("season_trophies", 0)) >= 1:
		_patience_mult *= 1.15
	elif not bool(perf_tier.get("qualified_for_city", true)):
		_patience_mult *= 0.88

	var perf_bonus: float = (1.0 + float(GameState.season_goals) * 0.08 + float(GameState.season_assists) * 0.05 + (GameState.fan_reputation - 45.0) * 0.004) * trophy_leverage
	var personality_budget: float = 1.0
	if _counterparty.interest == &"money":
		personality_budget *= 0.90
	if not _is_transfer and _counterparty.philosophy == &"loyal":
		personality_budget *= 1.10
	if not _is_transfer:
		if GameState.has_flag("nephew_chairman_favor"):
			_patience_mult *= 1.35
			personality_budget *= 1.12
		elif GameState.has_flag("nephew_defied_chairman"):
			_patience_mult *= 0.70
			personality_budget *= 0.88
		if GameState.has_flag("car_bonus_chairman_favor"):
			_patience_mult *= 1.25
			personality_budget *= 1.08
		elif GameState.has_flag("car_bonus_defied_chairman"):
			_patience_mult *= 0.75
			personality_budget *= 0.90

	var base_wage: float = float(maxi(GameState.weekly_wage, 450))
	_max_fair_wage = int(roundf((base_wage * club_mult * perf_bonus * personality_budget) / 50.0) * 50.0)
	var min_tier_wage: int = 1350 if (_is_transfer and _target_club_tier == "city") else 500
	_max_fair_wage = maxi(_max_fair_wage, min_tier_wage)
	_max_fair_bonus = int(roundf((float(maxi(GameState.goal_bonus, 200)) * club_mult * perf_bonus) / 50.0) * 50.0)
	_max_fair_bonus = maxi(_max_fair_bonus, 300 if (_is_transfer and _target_club_tier == "city") else 200)

	_offer_wage = int(roundf(float(_max_fair_wage) * 0.95 / 50.0) * 50.0)
	_offer_bonus = int(roundf(float(_max_fair_bonus) * 0.95 / 50.0) * 50.0)
	_offer_years = 2
	_offer_starter = GameState.starter_guarantee
	starter_check.button_pressed = _offer_starter
	submit_btn.disabled = false
	submit_btn.text = "TEKLIFI MASAYA KOY"
	close_btn.text = "Ayril [X]"

func _adjust_wage(delta_val: int) -> void:
	if _negotiation_done:
		return
	_offer_wage = clampi(_offer_wage + delta_val, 300, 5000)
	_refresh_offer_labels()

func _adjust_bonus(delta_val: int) -> void:
	if _negotiation_done:
		return
	_offer_bonus = clampi(_offer_bonus + delta_val, 100, 3000)
	_refresh_offer_labels()

func _adjust_years(delta_val: int) -> void:
	if _negotiation_done:
		return
	_offer_years = clampi(_offer_years + delta_val, 1, 3)
	_refresh_offer_labels()

func _refresh_ui() -> void:
	if _counterparty != null:
		name_label.text = _counterparty.full_name
		var meta: Dictionary = GameState.get_map_meta(_target_map_id)
		var tier_lbl: String = "BUYUK SEHIR" if _target_club_tier == "city" else "KASABA"
		club_label.text = "%s (%s) | [%s • %s]" % [_target_club_name, _target_country_code, tier_lbl, str(meta.get("short_label", ""))]
		var base_role_lbl: String = "Kulup Baskani" if not _is_transfer else "Transfer Direktoru"
		tags_label.text = (base_role_lbl + " · [BLOF HAZIR]") if GameState.has_flag("ghost_transfer_bluff_ready") else base_role_lbl
		if neg_portrait != null and _counterparty.appearance != null:
			neg_portrait.apply_appearance(_counterparty.appearance)

	patience_bar.value = _patience
	patience_val.text = "%d%%" % roundi(_patience)
	_refresh_offer_labels()

func _refresh_offer_labels() -> void:
	wage_val_label.text = "%d TL" % _offer_wage
	bonus_val_label.text = "%d TL" % _offer_bonus
	years_val_label.text = "%d Sezon" % _offer_years

func _on_submit_offer() -> void:
	if _negotiation_done or _counterparty == null:
		return

	var wage_ratio: float = float(_offer_wage) / float(maxi(_max_fair_wage, 1))
	var bonus_ratio: float = float(_offer_bonus) / float(maxi(_max_fair_bonus, 1))
	var greed: float = wage_ratio * 0.72 + bonus_ratio * 0.28

	# İlk 11 garantisi talep baskısı
	if _offer_starter:
		if GameState.manager_trust < 70.0 and GameState.season_goals < 2:
			greed += 0.16
		else:
			greed += 0.05

	# Uzun sözleşme kulüp lehinedir (hafif tolerans)
	if _offer_years == 3:
		greed -= 0.05
	elif _offer_years == 1:
		greed += 0.04

	if greed <= 1.02:
		_negotiation_done = true
		submit_btn.disabled = true
		submit_btn.text = "ANLASMA IMZALANDI!"
		GameState.apply_signed_contract(
			_target_club_name,
			_target_country_code,
			_offer_wage,
			_offer_bonus,
			_offer_years,
			_offer_starter,
			_is_transfer,
			_target_club_tier,
			_target_map_id
		)
		speech_label.modulate = Color(0.45, 1.0, 0.58, 1.0)
		SoundFX.play_confirm()
		neg_portrait.set_expression(CharacterPortrait.EXPR_HAPPY, 1.4)
		if _is_transfer:
			_transfer_signed = true
			var m_meta: Dictionary = GameState.get_map_meta(_target_map_id)
			speech_label.text = "\"Anlastik! %s (%s • %s) formasina hos geldin! Yeni sehrinde yeni kadro seni bekliyor!\"" % [_target_club_name, _target_country_code, str(m_meta.get("short_label", ""))]
			close_btn.text = "Yeni Sehre Tasin!"
		else:
			speech_label.text = "\"El sikistik! Yeni sozlesmen hayirli olsun %s. Haftalik %d TL maasla devam!\"" % [GameState.player_name, _offer_wage]
			close_btn.text = "Imzala & Cik"
		return

	# Reddedildi -> Hayalet Transfer Dal C tek seferlik Blof Kalkani kontrolu!
	if GameState.has_flag("ghost_transfer_bluff_ready"):
		GameState.story_flags.erase("ghost_transfer_bluff_ready")
		GameState.add_flag("ghost_transfer_bluff_used")
		SoundFX.play_confirm()
		speech_label.modulate = Color(0.68, 0.96, 1.0, 1.0)
		speech_label.text = "[BLOF KALKANI] Dort saniye susup kaleme baktin — karsi taraf gerildi ama sabir barin hic dusmedi! Teklifini biraz daha makul yap."
		neg_portrait.set_expression(CharacterPortrait.EXPR_THINKING, 1.2)
		_refresh_ui()
		return

	# Reddedildi -> Sabır düşüşü!
	var drop: float = clampf((greed - 0.94) * 48.0 / maxf(_patience_mult, 0.45), 14.0, 56.0)
	_patience = maxf(_patience - drop, 0.0)
	patience_bar.value = _patience
	patience_val.text = "%d%%" % roundi(_patience)
	SoundFX.play_error()

	if _patience <= 0.0:
		_negotiation_done = true
		submit_btn.disabled = true
		submit_btn.text = "MASA DAGILDI!"
		speech_label.modulate = Color(1.0, 0.36, 0.32, 1.0)
		speech_label.text = "\"Sabrimi tasirdin! Bu sartlarla anlasmamiz imkansiz, gorusme bitmistir!\""
		neg_portrait.set_expression(CharacterPortrait.EXPR_ANGRY, 1.5)
		return

	speech_label.modulate = Color(1.0, 0.82, 0.38, 1.0)
	if _counterparty.temperament == &"aggressive" or _counterparty.temperament == &"arrogant" or _patience < 45.0:
		neg_portrait.set_expression(CharacterPortrait.EXPR_ANGRY, 1.15)
		speech_label.text = "\"Dalga mi geciyorsun? Bu rakamlar cok yuksek, hemen asagi cek!\""
	elif _counterparty.interest == &"money":
		neg_portrait.set_expression(CharacterPortrait.EXPR_SURPRISED if greed > 1.25 else CharacterPortrait.EXPR_THINKING, 1.15)
		speech_label.text = "\"Butce disiplinimiz var. Maasi veya gol primini biraz daha kirpman lazim.\""
	else:
		neg_portrait.set_expression(CharacterPortrait.EXPR_THINKING, 1.1)
		speech_label.text = "\"Seni cok istiyoruz ama bu sartlar bizi biraz asiyor. Daha makul bir teklifle gel.\""

func _on_close_pressed() -> void:
	visible = false
	closed.emit(_transfer_signed)
