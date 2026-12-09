class_name InteriorActivities
extends RefCounted

# Sezon sonu odul galasi, baba kira acilisi, ev sahibi kapi calisi ve gece kulubu bar modali
static func build_season_gala_packet(awards: Dictionary) -> Dictionary:
	var rank: int = int(awards.get("rank", GameState.get_player_league_rank()))
	var avg_r: float = float(awards.get("avg_rating", GameState.get_season_average_rating()))
	var won_awards: Array = awards.get("won_awards", []) as Array
	var is_city: bool = str(awards.get("tier", GameState.current_club_tier)) == "city"

	var aw_titles := PackedStringArray()
	for aw_v in won_awards:
		if aw_v is Dictionary:
			aw_titles.append(str((aw_v as Dictionary).get("title", "Kupa")))
	var trophy_list_str: String = ", ".join(aw_titles)

	var ch_npc: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
	var co_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
	var cp_npc: NPCProfile = UniverseDB.find_npc_by_id(&"capt_main")
	var pr_npc: NPCProfile = UniverseDB.find_npc_by_id(&"press_main")
	var ch_name: String = (ch_npc.full_name.split(" (")[0] + " (Baskan)") if ch_npc != null else "Baskan"
	var co_name: String = (co_npc.full_name.split(" (")[0] + " (Hoca)") if co_npc != null else "Teknik Direktor"
	var cp_name: String = (cp_npc.full_name.split(" (")[0] + " (Kaptan)") if cp_npc != null else "Kaptan"
	var pr_name: String = (pr_npc.full_name.split(" (")[0] + " (Sunucu)") if pr_npc != null else "Gala Sunucusu"

	var seq: Array[Dictionary] = []
	if is_city:
		seq.append({ "op": "place", "actor": "player", "at": "ofis_player", "face": "up" })
		seq.append({ "op": "spawn", "actor": "chairman", "at": "ofis_baskan", "face": "down" })
		seq.append({ "op": "place", "actor": "journalist", "at": "ofis_agent", "face": "left" })
		seq.append({ "op": "camera", "to": "ofis_cam", "dur": 0.45 })
		seq.append({ "op": "flash", "color": "white", "in": 0.08, "hold": 0.08, "out": 0.22 })
		seq.append({ "op": "emote", "actor": "journalist", "kind": "!", "dur": 0.75 })
		seq.append({
			"op": "say", "speaker": "journalist", "speaker_key": "journalist", "speaker_name": pr_name, "mood": "neseli",
			"text": "Iyi aksamlar futbolseverler! Sezon %d Resmi Odul Galasi canli yayininda %s yildizi %s aramizda!" % [GameState.season, GameState.current_club_name, GameState.player_name]
		})
		if not won_awards.is_empty():
			seq.append({ "op": "flash", "color": "white", "in": 0.06, "hold": 0.08, "out": 0.20 })
			seq.append({ "op": "sfx", "name": "confirm" })
			seq.append({
				"op": "say", "speaker": "chairman", "speaker_key": "chairman", "speaker_name": ch_name, "mood": "neseli",
				"text": "Sezonu %d. sirada bitirdik, %d gol ve %d asistle %.1f ortalama yakaladin %s! Bu geceki odullerin: %s!" % [rank, GameState.season_goals, GameState.season_assists, avg_r, GameState.player_name, trophy_list_str]
			})
			seq.append({ "op": "emote", "actor": "player", "kind": "heart", "dur": 0.8 })
			seq.append({
				"op": "say", "speaker": "player", "speaker_key": "player", "speaker_name": GameState.player_name, "mood": "neseli",
				"text": "Bu geceyi hic unutmayacagim. Tum takim arkadaslarima ve taraftarimiza armagan olsun!"
			})
		else:
			seq.append({
				"op": "say", "speaker": "journalist", "speaker_key": "journalist", "speaker_name": pr_name, "mood": "ciddi",
				"text": "%s ligi %d. sirada kapatti ve bu gece vitrine kupa cikmadi. Kameralar senin ustunde %s — gelecek sezon bu sahneye kupayla donebilecek misin?" % [GameState.current_club_name, rank, GameState.player_name]
			})
			seq.append({
				"op": "say", "speaker": "player", "speaker_key": "player", "speaker_name": GameState.player_name, "mood": "ciddi",
				"text": "Bu sezonun derslerini aldik. Bir dahaki galada ismimizi kupalarla okutacagiz."
			})
		seq.append({ "op": "flash", "color": "white", "in": 0.08, "hold": 0.10, "out": 0.25 })
		seq.append({ "op": "camera_reset", "dur": 0.4 })
	else:
		seq.append({ "op": "place", "actor": "player", "at": "lobi_player", "face": "left" })
		seq.append({ "op": "spawn", "actor": "coach", "at": "lobi_baba", "face": "right" })
		seq.append({ "op": "spawn", "actor": "captain", "at": "lobi_door", "face": "up" })
		seq.append({ "op": "camera", "to": "lobi_cam", "dur": 0.45 })
		seq.append({ "op": "flash", "color": "white", "in": 0.08, "hold": 0.08, "out": 0.22 })
		seq.append({ "op": "emote", "actor": "coach", "kind": "!", "dur": 0.8 })
		seq.append({
			"op": "say", "speaker": "coach", "speaker_key": "coach", "speaker_name": co_name, "mood": "neseli",
			"text": "Bakin bu kucuk kasaba kulubu neleri basardi! %s ligi %d. sirada tamamladi ve bugun masaya koydugumuz oduller: %s!" % [GameState.current_club_name, rank, trophy_list_str]
		})
		seq.append({ "op": "sfx", "name": "confirm" })
		seq.append({ "op": "emote", "actor": "captain", "kind": "heart", "dur": 0.75 })
		seq.append({
			"op": "say", "speaker": "captain", "speaker_key": "captain", "speaker_name": cp_name, "mood": "neseli",
			"text": "Butun sezon %d gol, %d asist, %.1f puanla takimi sirtladin %s. Kasaba bu gece senin adini konusuyor!" % [GameState.season_goals, GameState.season_assists, avg_r, GameState.player_name]
		})
		seq.append({
			"op": "say", "speaker": "player", "speaker_key": "player", "speaker_name": GameState.player_name, "mood": "neseli",
			"text": "Bu formayla ter dokmek gururdu. Kupa vitrinini acalim ve onumuze bakalim!"
		})
		seq.append({ "op": "camera_reset", "dur": 0.4 })

	return {
		"quest_id": "_season_gala_%d" % GameState.season,
		"quest_title": "Sezon %d Odul Gecesi" % GameState.season,
		"node_id": "gala_stage",
		"bound_npc_id": &"",
		"dialogue": [],
		"sequence": seq,
		"choices": [],
		"effects": {},
		"next": null,
		"is_ending": true
	}

static func build_father_lease_packet() -> Dictionary:
	UniverseDB.ensure_father(GameState.current_country_code)
	var father: NPCProfile = UniverseDB.find_npc_by_id(&"father_main")
	var dad_name: String = father.full_name.split(" (")[0] if father != null else "Baban"
	var wage: int = GameState.weekly_wage
	var bill_total: int = GameState.weekly_living_cost
	return {
		"quest_id": "_father_lease_intro",
		"quest_title": "Ilk Sabah — Anahtar ve Kombi",
		"node_id": "lease_talk",
		"bound_npc_id": &"father_main",
		"dialogue": [
			{
				"speaker_key": "father",
				"speaker_name": dad_name,
				"mood": "sakin",
				"text": "Anahtar masada. Depozitoyu hallettik, gerisi sende %s. Kombinin alti yine su eksiltiyor gibi, aksam bir bak." % GameState.player_name
			},
			{
				"speaker_key": "father",
				"speaker_name": dad_name,
				"mood": "ciddi",
				"text": "Haftalik %d lira kira ve fatura. Kulubun verdigi %d lirayla anca suyun ustunde kalirsin; bilgisayardan ya da [P] telefonundan aksatma, ev sahibi laftan anlamaz." % [bill_total, wage]
			},
			{
				"speaker_key": "father",
				"speaker_name": dad_name,
				"mood": "sakin",
				"text": "Para sikisirsa Meydan'daki Kose Kahve'de Kahveci'ye ugra, vardiya cikariyor. Ben kahvedeyim — yarin ilk idmanin var, sakin gec kalma."
			}
		],
		"choices": [],
		"effects": {},
		"next": null,
		"is_ending": false
	}

static func build_club_bar_modal(
	hud_root: Control,
	on_order: Callable,
	on_close: Callable
) -> PanelContainer:
	var modal: PanelContainer = WorldUIHelpers.create_centered_modal(hud_root, "ClubBarModal", Vector2(132.0, 68.0), Vector4(7.0, 5.0, 7.0, 5.0))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	modal.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var ttl := Label.new()
	ttl.text = "NEON CLUB BARI — ICKI & EGLENCE"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 6)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.88, 1.0))
	hdr.add_child(ttl)
	var cls := Button.new()
	cls.text = "Kapat"
	cls.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(cls, Vector4(4.0, 1.0, 4.0, 1.0))
	cls.pressed.connect(on_close)
	hdr.add_child(cls)

	var items: Array[Dictionary] = [
		{ "id": &"soda", "label": "Soda / Enerji (35 TL) -> +6 Enerji, Stres -4, +15 dk" },
		{ "id": &"beer", "label": "Soguk Bira (95 TL) -> Stres -12, -4 Enerji, +30 dk" },
		{ "id": &"cocktail", "label": "Ozel Kokteyl (160 TL) -> Stres -20, +2 Taraftar, +45 dk" },
		{ "id": &"round", "label": "Masa / Kadinlara Icki Ismarla (220 TL) -> +4 Taraftar, +2 Medya!" },
		{ "id": &"party", "label": "Gece Boyu Parti (260 TL) -> Stres -30, +2 Saat (Aksamdan Kalma)" }
	]
	var first_b: Button = null
	for it in items:
		var b := Button.new()
		b.text = str(it["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 5)
		PixelUITheme.apply_secondary_button(b, Vector4(5.0, 2.0, 5.0, 2.0))
		b.pressed.connect(on_order.bind(it["id"] as StringName))
		vb.add_child(b)
		if first_b == null:
			first_b = b
	if first_b != null:
		first_b.grab_focus()
	return modal

static func build_landlord_modal(
	hud_root: Control,
	rent_amt: int,
	on_choice: Callable
) -> PanelContainer:
	var modal: PanelContainer = WorldUIHelpers.create_centered_modal(hud_root, "LandlordKnockModal", Vector2(132.0, 58.0), Vector4(8.0, 6.0, 8.0, 6.0))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	modal.add_child(vb)

	var ttl := Label.new()
	ttl.text = "EV SAHIBI KAPIDA! (GECIKMIS KIRA)"
	ttl.add_theme_font_size_override("font_size", 6)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.34, 1.0))
	vb.add_child(ttl)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 5)
	body.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	body.text = "\"Genclik, haftalik %d TL kira hala yatmadi! Futbolcu adamsin diye guvendik ama benim de masrafim var. Ne yapiyoruz?\"" % rent_amt
	vb.add_child(body)

	var pay_btn := Button.new()
	pay_btn.text = "1) Kirayi Simdi Ode (%d TL | Nakit: %d TL)" % [rent_amt, GameState.cash]
	pay_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pay_btn.disabled = (GameState.cash < rent_amt)
	pay_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_primary_button(pay_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	pay_btn.pressed.connect(on_choice.bind(&"pay", rent_amt))
	vb.add_child(pay_btn)

	var delay_btn := Button.new()
	delay_btn.text = "2) \"Abi 2 gun sure ver, mac primi yatiyor.\" (Stres +6)"
	delay_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	delay_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(delay_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	delay_btn.pressed.connect(on_choice.bind(&"delay", rent_amt))
	vb.add_child(delay_btn)

	var debt_btn := Button.new()
	debt_btn.text = "3) \"Haftaya borca yaz abi, soz odeyecegim.\" (+%d TL Borc)" % rent_amt
	debt_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	debt_btn.add_theme_font_size_override("font_size", 5)
	PixelUITheme.apply_secondary_button(debt_btn, Vector4(5.0, 2.0, 5.0, 2.0))
	debt_btn.pressed.connect(on_choice.bind(&"debt", rent_amt))
	vb.add_child(debt_btn)

	if not pay_btn.disabled:
		pay_btn.grab_focus()
	else:
		delay_btn.grab_focus()
	return modal
