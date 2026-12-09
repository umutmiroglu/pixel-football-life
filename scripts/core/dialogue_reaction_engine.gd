class_name DialogueReactionEngine
extends RefCounted

## 0 ms Yerel Turkce Tepki Motoru (After Hours FC)
## temperament x philosophy x interest x match_echo x media_reputation x side_job_spotted x iliski duzeyi
## eksenlerini tek merkezde birlestirip her arketip icin klisesiz, anlik Turkce tepkiler uretir.

const ARCHETYPES: Array[StringName] = [
	&"stoic",
	&"cheerful",
	&"tense_car",
	&"strict_coach",
	&"journalist",
	&"nightclub_guest"
]

const MAX_RECENT_HISTORY: int = 24

static func resolve_archetype(npc: NPCProfile, ctx: Dictionary = {}) -> StringName:
	var venue_type: StringName = StringName(str(ctx.get("venue_type", "")))
	if bool(ctx.get("is_nightclub_guest", false)) or venue_type == &"nightclub" or venue_type == &"nightclub_guest":
		return &"nightclub_guest"
	if npc == null:
		return &"stoic"
	if npc.role == &"nightclub_guest":
		return &"nightclub_guest"
	if npc.role == &"coach":
		return &"strict_coach"
	if npc.role == &"journalist":
		return &"journalist"
	if npc.role == &"father" or npc.temperament == &"stoic":
		return &"stoic"
	if npc.interest == &"cars" or npc.temperament == &"aggressive" or npc.temperament == &"arrogant" or npc.temperament == &"grumpy":
		return &"tense_car"
	if npc.temperament == &"cheerful" or npc.temperament == &"flamboyant":
		return &"cheerful"
	if npc.philosophy == &"stoic" or npc.temperament == &"calm" or npc.temperament == &"introverted":
		return &"stoic"
	if npc.philosophy == &"hedonist":
		return &"cheerful"
	return &"stoic"

static func resolve_relation_tier(npc: NPCProfile, ctx: Dictionary = {}) -> StringName:
	var score: float = 50.0
	if ctx.has("relation_score"):
		score = float(ctx.get("relation_score", 50.0))
	elif npc != null:
		if npc.is_football_world:
			score = npc.affection * 0.65 + npc.pitch_trust * 0.35
		else:
			score = npc.affection
	if score < 35.0:
		return &"cold"
	if score >= 70.0:
		return &"close"
	return &"neutral"

static func resolve_media_tier(ctx: Dictionary) -> StringName:
	var rep: float = float(ctx.get("media_reputation", 50.0))
	if rep < 35.0:
		return &"hostile"
	if rep >= 68.0:
		return &"spotlight"
	return &"normal"

static func detect_reaction_kind(npc: NPCProfile, ctx: Dictionary) -> String:
	var player_name: String = str(ctx.get("player_name", "Dostum"))
	if bool(ctx.get("pending_rescuer_reaction", false)):
		var rescuer_id: StringName = StringName(str(ctx.get("last_rescuer_id", "")))
		if npc != null and rescuer_id != &"":
			var is_rescuer: bool = (npc.id == rescuer_id)
			if not is_rescuer and rescuer_id == &"mate_nightlife" and npc.role == &"teammate":
				is_rescuer = true
			if is_rescuer:
				return "rescuer"

	var venue: String = str(ctx.get("side_job_venue", "")).strip_edges()
	if bool(ctx.get("side_job_spotted", false)) and not venue.is_empty():
		return "side_job_spotted"

	if bool(ctx.get("injured", false)) and int(ctx.get("injured_days_left", 0)) > 0:
		return "injured"

	if bool(ctx.get("hangover", false)):
		return "hangover"

	var echo: StringName = StringName(str(ctx.get("match_echo", "")))
	if echo == &"mvp_hero":
		return "match_echo_mvp"
	if echo == &"big_win":
		return "match_echo_win"
	if echo == &"tough_loss":
		return "match_echo_loss"

	if float(ctx.get("fan_reputation", 50.0)) < 38.0:
		return "fan_drop"

	if float(ctx.get("media_reputation", 50.0)) < 35.0:
		return "media_crisis"

	var headline: String = str(ctx.get("latest_headline", "")).strip_edges()
	if not headline.is_empty() and (headline.contains(player_name) or float(ctx.get("media_reputation", 50.0)) >= 56.0):
		return "media_news"

	if float(ctx.get("media_reputation", 50.0)) >= 72.0:
		return "media_hype"

	if bool(ctx.get("after_win", false)):
		return "after_win"
	if bool(ctx.get("after_loss", false)):
		return "after_loss"

	return "ambient_daily"

static func build_world_reaction(npc: NPCProfile, ctx: Dictionary, recent_keys: Array[String] = []) -> Dictionary:
	if npc == null:
		return {}
	var kind: String = detect_reaction_kind(npc, ctx)
	if kind == "ambient_daily" or kind == "hangover" or kind == "after_win" or kind == "after_loss":
		return {}
	return build_npc_reaction(npc, ctx, recent_keys, kind)

static func build_npc_reaction(
	npc: NPCProfile,
	ctx: Dictionary,
	recent_keys: Array[String] = [],
	kind_override: String = ""
) -> Dictionary:
	var arch: StringName = resolve_archetype(npc, ctx)
	var rel_tier: StringName = resolve_relation_tier(npc, ctx)
	var media_tier: StringName = resolve_media_tier(ctx)
	var kind: String = kind_override if not kind_override.is_empty() else detect_reaction_kind(npc, ctx)
	var player_name: String = str(ctx.get("player_name", "Dostum")).strip_edges()
	if player_name.is_empty():
		player_name = "Dostum"
	var club_name: String = str(ctx.get("club_name", "Kasaba Spor"))
	var venue: String = str(ctx.get("side_job_venue", "ek mesai yaparken"))
	var inj_days: int = maxi(1, int(ctx.get("injured_days_left", 1)))
	var headline: String = str(ctx.get("latest_headline", "Kasaba Gundemi")).strip_edges()
	var is_cars: bool = (npc != null and npc.interest == &"cars")
	var is_father: bool = (npc != null and npc.role == &"father")
	var temp_tag: StringName = npc.temperament if npc != null else &"calm"
	var phil_tag: StringName = npc.philosophy if npc != null else &"stoic"
	var int_tag: StringName = npc.interest if npc != null else &"tactics"

	var seed_val: int = _compute_seed(npc, ctx, kind, recent_keys.size())
	var lead_pool: Array[String] = _get_lead_pool(kind, arch, is_cars, is_father, temp_tag)
	var lead_pick: Dictionary = _pick_variant(lead_pool, "%s_%s_lead" % [kind, String(arch)], seed_val, recent_keys)
	var lead_txt: String = _format_vars(str(lead_pick["text"]), {
		"player": player_name,
		"club": club_name,
		"venue": venue,
		"days": str(inj_days),
		"headline": headline
	})

	var mod_txt: String = _build_modulator_clause(
		kind,
		arch,
		rel_tier,
		media_tier,
		temp_tag,
		phil_tag,
		int_tag,
		ctx,
		seed_val + 17,
		recent_keys
	)
	mod_txt = _format_vars(mod_txt, {
		"player": player_name,
		"club": club_name,
		"venue": venue,
		"days": str(inj_days),
		"headline": headline
	})

	var full_line: String = lead_txt
	if not mod_txt.is_empty():
		full_line = "%s %s" % [lead_txt, mod_txt]
	full_line = _clean_line(full_line, 240)

	return {
		"line": full_line,
		"kind": kind,
		"archetype": arch,
		"relation_tier": rel_tier,
		"media_tier": media_tier,
		"mood": _resolve_mood(kind, arch, rel_tier),
		"variant_key": str(lead_pick["key"])
	}

static func build_coach_talk(
	coach_npc: NPCProfile,
	ctx: Dictionary,
	recent_keys: Array[String] = []
) -> Dictionary:
	var phase: String = str(ctx.get("phase", "pre_match"))
	var player_name: String = str(ctx.get("player_name", "Evlat")).strip_edges()
	if player_name.is_empty():
		player_name = "Evlat"
	var opponent: String = str(ctx.get("opponent", "Rakip"))
	var tactic: String = str(ctx.get("tactic", "Dengeli"))
	var tactic_id: StringName = StringName(str(ctx.get("tactic_id", "balanced")))
	var style_name: String = str(ctx.get("coach_style", "Dengeli"))
	var trust: float = float(ctx.get("manager_trust", 55.0))
	var rel_tier: StringName = &"close" if trust >= 70.0 else (&"cold" if trust < 40.0 else &"neutral")
	var seed_val: int = _compute_seed(coach_npc, ctx, "coach_" + phase, recent_keys.size())

	if phase == "halftime":
		return _build_halftime_coach_talk(ctx, player_name, opponent, tactic, style_name, trust, rel_tier, seed_val, recent_keys)
	return _build_pre_match_coach_talk(ctx, player_name, opponent, tactic, tactic_id, style_name, trust, rel_tier, seed_val, recent_keys)

static func build_nightclub_drink_reaction(
	npc: NPCProfile,
	ctx: Dictionary,
	recent_keys: Array[String] = []
) -> Dictionary:
	var player_name: String = str(ctx.get("player_name", "Dostum")).strip_edges()
	if player_name.is_empty():
		player_name = "Dostum"
	var rel_tier: StringName = resolve_relation_tier(npc, ctx)
	var media_tier: StringName = resolve_media_tier(ctx)
	var echo: StringName = StringName(str(ctx.get("match_echo", "")))
	var temp_tag: StringName = npc.temperament if npc != null else &"calm"
	var phil_tag: StringName = npc.philosophy if npc != null else &"hedonist"
	var int_tag: StringName = npc.interest if npc != null else &"nightlife"
	var seed_val: int = _compute_seed(npc, ctx, "nightclub_drink", recent_keys.size())

	var pool: Array[String] = []
	var bucket: String = "club_base"

	if bool(ctx.get("injured", false)) and int(ctx.get("injured_days_left", 0)) > 0:
		bucket = "club_injured"
		pool = [
			"Sargili bacakla bile ikram ediyorsun {player}! Otur suraya, bu gece dans degil sohbet olsun.",
			"Sakat halinle kadeh ismarlamak da buyuk jest {player}. Eyvallah, cabuk don sahaya."
		]
	elif bool(ctx.get("side_job_spotted", false)):
		bucket = "club_sidejob"
		pool = [
			"Gunduz ek mesai, gece barda ikram ha {player}? Helal olsun, cizgini bozmamissin!",
			"Ek isten sonra bile elin acik {player}... Eyvallah, bu kadeh senin emegine kalksin."
		]
	elif echo == &"mvp_hero":
		bucket = "club_mvp"
		pool = [
			"Macin adamindan ikram ha {player}! Bu gece pistin de yildizi sensin, serefe!",
			"Dun sahayi yaktin, bugun kadeh kaldiriyorsun {player}. Eyvallah, hak ettin bu geceyi!"
		]
	elif echo == &"big_win":
		bucket = "club_win"
		pool = [
			"Galibiyetin ustune bu ikram cok iyi gitti {player}! Serefe, boyle devam!",
			"Dun uc puani aldiniz, bugun keyif zamani {player}. Tesekkurler, gece senin!"
		]
	elif echo == &"tough_loss":
		bucket = "club_loss"
		pool = [
			"Dunku yenilgiyi burada mi dagitiyorsun {player}? Eyvallah, bu barda skor tabelasi yok.",
			"Kotu gunden sonra bile kibarligin kalmis {player}. Serefe, haftaya acisini cikarirsin."
		]
	elif media_tier == &"spotlight":
		bucket = "club_media_high"
		pool = [
			"Gazetelerde gordugumuzden daha samimisin {player}! Serefe, burada flas yok.",
			"Mansetlerden inip kadeh ismarlamak guzel hareket {player}. Eyvallah, bu gece rahat ol."
		]
	elif media_tier == &"hostile":
		bucket = "club_media_low"
		pool = [
			"Basin ustune giderken sen burada ikram ediyorsun {player}... Sinirlerin saglammis, serefe.",
			"Kose yazarlarini bos ver {player}, su muzigi acalim. Ikram icin eyvallah!"
		]
	elif int_tag == &"cars":
		bucket = "club_cars"
		pool = [
			"Eyvallah {player}! Bu kadeh son surat bir gece surusu gibi temiz vurdu!",
			"Hizli topcu, hizli ikram {player}! Serefe, gece daha yeni devir aliyor."
		]
	elif temp_tag == &"arrogant" or temp_tag == &"aggressive" or temp_tag == &"grumpy" or phil_tag == &"machiavellian":
		bucket = "club_edge"
		pool = [
			"Zevkin fena degilmis {player}. Barda da sahadaki kadar dogru hamle yapiyorsun.",
			"Kolay begenmem ama bu jesti yazdim bir kenara {player}. Eyvallah, serefe."
		]
	elif temp_tag == &"stoic" or temp_tag == &"calm" or temp_tag == &"introverted" or phil_tag == &"stoic":
		bucket = "club_stoic"
		pool = [
			"Beklemiyordum {player}... Az laf, temiz jest. Eyvallah, kadehimi kaldiriyorum.",
			"Kalabaligin icinde sakin bir selam gibi oldu bu {player}. Tesekkurler, afiyet olsun."
		]
	elif rel_tier == &"close":
		bucket = "club_close"
		pool = [
			"Seninle bu masada icmek ayri keyif {player}! Serefe, dostlugumuz daim olsun!",
			"Biliyordum bos gecmeyecegini {player}! Hadi kadehleri tokusturalim!"
		]
	elif rel_tier == &"cold":
		bucket = "club_cold"
		pool = [
			"Buzlari kirmaya mi calisiyorsun {player}? Fena baslangic degil, eyvallah.",
			"Pek aramiz yoktu ama bu ikrami geri cevirmem {player}. Tesekkurler."
		]
	else:
		bucket = "club_cheerful"
		pool = [
			"Serefe {player}! Bu ritmin ustune senden gelen ikram ilac gibi oldu!",
			"Vay {player}, geceye renk kattin! Kadehler bu haftanin sansina kalksin!"
		]

	var pick: Dictionary = _pick_variant(pool, bucket, seed_val, recent_keys)
	var line: String = _format_vars(str(pick["text"]), { "player": player_name })
	return {
		"line": _clean_line(line, 130),
		"kind": "nightclub_drink",
		"archetype": &"nightclub_guest",
		"relation_tier": rel_tier,
		"media_tier": media_tier,
		"mood": "mutlu",
		"variant_key": str(pick["key"])
	}

static func _build_pre_match_coach_talk(
	ctx: Dictionary,
	player_name: String,
	opponent: String,
	tactic: String,
	tactic_id: StringName,
	style_name: String,
	trust: float,
	rel_tier: StringName,
	seed_val: int,
	recent_keys: Array[String]
) -> Dictionary:
	var role: StringName = StringName(str(ctx.get("squad_role", "starter")))
	var echo: StringName = StringName(str(ctx.get("match_echo", "")))
	var media_tier: StringName = resolve_media_tier(ctx)

	var lead_pool: Array[String] = []
	var lead_key: String = "coach_pre_starter"
	if role == &"captain":
		lead_key = "coach_pre_captain"
		lead_pool = [
			"Kaptan {player}, bugun {opp} karsisinda sahadaki gozum kulagim sensin. {tactic} planini bozan olursa ilk sen uyaracaksin.",
			"Pazubant omuzunda {player}; {opp} ilk on dakikada ustumuze gelecek. {tactic} duzeninde sakin kalip takimi hizaya cek."
		]
	elif role == &"bench":
		lead_key = "coach_pre_bench"
		lead_pool = [
			"Bugun {opp} karsisinda kulubedesin {player}, yuzunu asma. Ikinci yari {tactic} planina taze bacak lazim oldugunda seni ates hattina surecegim.",
			"Kenardan iyi izle {player}, {opp} bekleri 60'tan sonra dusecek. Oyuna girdiginde {tactic} ritmini tek hamlede degistirmeni istiyorum."
		]
	elif trust >= 72.0:
		lead_key = "coach_pre_trusted"
		lead_pool = [
			"Sana guveniyorum {player}, {opp} kilidini acacak ayak sende. {tactic} planinda bosluklari okuyup oyunu yonlendir.",
			"Ilk 11'in omurgasisin {player}. {opp} sana sert oynayacak; {tactic} disiplininden kopmadan cevabini topla ver."
		]
	elif trust < 40.0:
		lead_key = "coach_pre_lowtrust"
		lead_pool = [
			"Kredin daraldi {player}, bunu acik konusayim. {opp} karsisinda {tactic} planina sadik kalmazsan seni devrede cekerim.",
			"Bahane devri bitti {player}. {opp} macinda {tactic} gorevini harfiyen yap ki formayi hak ettigini goster."
		]
	else:
		lead_key = "coach_pre_mid"
		lead_pool = [
			"Dinle {player}, {opp} bosluk affetmez. {tactic} planina sadik kal, basit oyna ve ilk temasta net ol.",
			"Odaklan {player}; {opp} karsisinda kolay top kaybi istemiyorum. {tactic} duzeninde mesafeni koru, firsat gelince bitir."
		]

	var second_pool: Array[String] = []
	var sec_key: String = "coach_pre_ctx"
	if bool(ctx.get("hangover", false)):
		sec_key = "coach_pre_hangover"
		second_pool = [
			"Gozlerinin halini goruyorum; bir daha mac oncesi boyle gelirsen kadro disi kalirsin.",
			"Dun geceyi yuzunden okuyorum; bugun iki kat kosup o hatayi cimde odeyeceksin."
		]
	elif bool(ctx.get("side_job_spotted", false)):
		sec_key = "coach_pre_sidejob"
		second_pool = [
			"Disarida ek mesai yaptigini duydum; bacaklarin 70'te dusmesin, enerjini akilli kullan.",
			"Gecim derdini anlarim ama su 90 dakikada kafanda sadece bu saha olacak."
		]
	elif echo == &"tough_loss":
		sec_key = "coach_pre_loss"
		second_pool = [
			"Gecen haftaki maglubiyetin izi duruyor; bugun sahaya karakter koyma gunu.",
			"Son mactaki daginikligi unutmadim, bugun ilk dudukten itibaren dis gostereceksin."
		]
	elif echo == &"mvp_hero" or echo == &"big_win":
		sec_key = "coach_pre_win"
		second_pool = [
			"Dunku alkis bugun skor yazmaz; rehavete kapilani aninda kenara alirim.",
			"Son macta parlaman guzel ama {opp} bunun icin sana kirmizi hali sermeyecek."
		]
	elif media_tier == &"hostile":
		sec_key = "coach_pre_media_low"
		second_pool = [
			"Gazeteler ne yazarsa yazsin kulagini kapat, cevabi cimde ver.",
			"Basindaki gurultuyu soyunma odasina sokma; 90 dakika boyunca isine bak."
		]
	elif media_tier == &"spotlight":
		sec_key = "coach_pre_media_high"
		second_pool = [
			"Mansetler kafani sisirmesin; sahada calismayan yildizin bende yeri yok.",
			"Kameralar sana donuk diye sov pesinde kosma, once takim plani."
		]
	elif tactic_id == &"high_press":
		sec_key = "coach_pre_press"
		second_pool = [
			"Rakip stoper nefes almayacak; onde basip topu kapar kapmaz kaleye git."
		]
	elif tactic_id == &"counter":
		sec_key = "coach_pre_counter"
		second_pool = [
			"Sabirli bekle, kaptigimiz ilk topta arkaya ok gibi sark."
		]
	elif tactic_id == &"park_bus":
		sec_key = "coach_pre_bus"
		second_pool = [
			"Bloklar arasini kapat, tek bir gereksiz calimla takimi eksik yakalatma."
		]
	elif style_name.to_lower().contains("tiki"):
		sec_key = "coach_pre_tiki"
		second_pool = [
			"Ucgenleri bozma, topu ayaginda fazla ezmeden tek pasla hizlan."
		]
	elif style_name.to_lower().contains("kontra") or style_name.to_lower().contains("dikey"):
		sec_key = "coach_pre_direct"
		second_pool = [
			"Yana oyalanma; boslugu gordugun an dikine vurup isi bitir."
		]
	else:
		sec_key = "coach_pre_flair"
		second_pool = [
			"Yaraticiligini kullan ama takim savunmasini unutursan bozusuruz."
		]

	var p1: Dictionary = _pick_variant(lead_pool, lead_key, seed_val, recent_keys)
	var p2: Dictionary = _pick_variant(second_pool, sec_key, seed_val + 11, recent_keys)
	var raw_line: String = "%s %s" % [str(p1["text"]), str(p2["text"])]
	raw_line = raw_line.replace("dağınıkligi", "daginikligi")
	var final_line: String = _format_vars(raw_line, {
		"player": player_name,
		"opp": opponent,
		"tactic": tactic
	})
	return {
		"line": _clean_line(final_line, 210),
		"kind": "coach_pre_match",
		"archetype": &"strict_coach",
		"relation_tier": rel_tier,
		"variant_key": str(p1["key"])
	}

static func _build_halftime_coach_talk(
	ctx: Dictionary,
	player_name: String,
	opponent: String,
	tactic: String,
	style_name: String,
	trust: float,
	rel_tier: StringName,
	seed_val: int,
	recent_keys: Array[String]
) -> Dictionary:
	var home_g: int = int(ctx.get("home_goals", 0))
	var away_g: int = int(ctx.get("away_goals", 0))
	var diff: int = home_g - away_g
	var rating: float = float(ctx.get("match_rating", 6.5))
	var stamina: int = int(ctx.get("stamina", 75))
	var subbed_off: bool = bool(ctx.get("subbed_off", false))
	var bench_waiting: bool = bool(ctx.get("bench_waiting", false))
	var sub_min: int = int(ctx.get("bench_sub_in_min", 60))
	var is_captain: bool = bool(ctx.get("is_captain", false))

	var lead_pool: Array[String] = []
	var lead_key: String = "coach_ht"
	if bench_waiting:
		lead_key = "coach_ht_bench"
		lead_pool = [
			"Ilk yari {score} bitti {player}. Kenarda hemen isinmaya basla, {sub_min}. dakikada {opp} savunmasinin ustune seni salacagim!",
			"Skor {score} {player}; rakip yoruldu. {sub_min}. dakikada oyuna girip {tactic} ritmini patlatmaya hazir ol."
		]
	elif subbed_off:
		lead_key = "coach_ht_subbed"
		lead_pool = [
			"Ilk yarida deponu bitirdin {player}, riske atamam. Nefeslen ve ikinci yariyi kulubeden izleyip oyuna kafa yor.",
			"Bacaklarin agirlasti {player}, seni dinlendiriyorum. Ilk yaridaki emege saglik, simdi kulubeden takima ses ver."
		]
	elif diff >= 2:
		lead_key = "coach_ht_biglead"
		lead_pool = [
			"{score} ondesiniz diye mac bitti sanma {player}! Rehavet gol yedirir; {tactic} disiplinini bozmadan isi temiz kapat.",
			"Tabela {score} ama ben skora degil ciddiyete bakarim {player}. Topu dolastirip {opp} umudunu tamamen bitir."
		]
	elif diff == 1:
		lead_key = "coach_ht_lead"
		lead_pool = [
			"{score} onde kapattik {player}, ama tek fark pamuk ipligidir. Ikinci yarida {tactic} planina sadik kalip fisi cek!",
			"Ilk yari bizimdi ({score}) {player}. Rakip risk alacak; acilan arkayi okuyup ikinci golu bulmadan rahatlamak yok."
		]
	elif diff <= -2:
		lead_key = "coach_ht_bigtrail"
		lead_pool = [
			"{score} gerideyiz {player}, bu goruntu bu formaya yakismiyor! Kaptan gibi cik, {tactic} temposunu zorla ve maci uyandir!" if is_captain else "{score} gerideyiz {player}, sahada uyuyor muyuz?! Ikinci yari her ikili mucadeleye disinle tirnaginla gir, reaksiyon ver!",
			"Tabela {score} {player}; utanacak degil savasacak 45 dakikamiz var. {tactic} planinda cesur oyna, erken bir gol her seyi yakar."
		]
	elif diff == -1:
		lead_key = "coach_ht_trail"
		lead_pool = [
			"{score} gerideyiz {player} ama {opp} kirilmaya musait. Ikinci yarida saklanma, sorumluluk al ve su maci cevir!",
			"Tek gol geridesin {player} ({score}), panik yok. {tactic} duzeninde daha sert bas, bir temiz golle tribun ayaga kalkar."
		]
	else:
		lead_key = "coach_ht_draw"
		lead_pool = [
			"Mac {score} ortada {player}. Bir kilit pas ya da temiz bir vurus {opp} direncini kirar; ikinci yarida sahneyi al.",
			"Ilk 45 dakika kilitlendi ({score}) {player}. {tactic} planinda sabrini koru ama ceza sahasina girdiginde acimadan vur."
		]

	var tail_pool: Array[String] = []
	var tail_key: String = "coach_ht_tail"
	if not bench_waiting and not subbed_off:
		if stamina < 38:
			tail_key = "coach_ht_tired"
			tail_pool = [
				"Nefesin dusmus; bos kosu yapma, dogru anda patla.",
				"Enerjin kritik seviyede; aklinla oyna, gereksiz deparla kendini yakma."
			]
		elif rating >= 7.8:
			tail_key = "coach_ht_fire"
			tail_pool = [
				"Ilk yarida oyunu domine ettin; bu seviyeyi dusurmeden devam et.",
				"Bugun top ayagina yapisiyor; rakibi ustune cekip takimi rahatlat."
			]
		elif rating < 6.2:
			tail_key = "coach_ht_poor"
			tail_pool = [
				"Ilk yarida cok tutuk kaldin; ikinci yarida bu halini affetmem." if trust < 50.0 else "Ilk yari istedigim gibi degildi; basit pasla ritmini bulup toparlan.",
				"Top ayaginda titremesin; ilk bes dakikada sert bir hamleyle maca don."
			]
		elif style_name.to_lower().contains("tiki"):
			tail_key = "coach_ht_style_tiki"
			tail_pool = [
				"Kisa pas temposunu dusurme, rakibi kosturup acigi bul."
			]
		elif style_name.to_lower().contains("kontra") or style_name.to_lower().contains("dikey"):
			tail_key = "coach_ht_style_counter"
			tail_pool = [
				"Kaptigimiz an dikine cik, geriye donup hizi oldurme."
			]
		else:
			tail_key = "coach_ht_style_default"
			tail_pool = [
				"Oyunu sen kur, kritik anda inisiyatif almaktan cekinme."
			]

	var p1: Dictionary = _pick_variant(lead_pool, lead_key, seed_val, recent_keys)
	var line: String = str(p1["text"])
	if not tail_pool.is_empty():
		var p2: Dictionary = _pick_variant(tail_pool, tail_key, seed_val + 13, recent_keys)
		line = "%s %s" % [line, str(p2["text"])]
	line = _format_vars(line, {
		"player": player_name,
		"opp": opponent,
		"tactic": tactic,
		"score": "%d-%d" % [home_g, away_g],
		"sub_min": str(sub_min)
	})
	return {
		"line": _clean_line(line, 195),
		"kind": "coach_halftime",
		"archetype": &"strict_coach",
		"relation_tier": rel_tier,
		"variant_key": str(p1["key"])
	}

static func _get_lead_pool(
	kind: String,
	arch: StringName,
	is_cars: bool,
	is_father: bool,
	temp_tag: StringName
) -> Array[String]:
	match kind:
		"rescuer":
			match arch:
				&"stoic":
					if is_father:
						return [
							"Dun gece 02:00'de seni sokaktan toplayip eve biraktim {player}. Kendini bu kadar hirpalarsan ne futbol kalir ne nefes.",
							"Gece yarisi ayakta duracak halin yoktu {player}, eve kadar getirdim. Bu tempoya beden dayanmaz."
						]
					return [
						"Dun gece 02:00'de seni disaridan alip eve goturdum {player}. Kendini boyle tuketirsen sahada yarim saat bile cikaramiyorsun.",
						"Gece sizip kaldiginda seni eve biraktim {player}. Kimseye anlatmadim ama bir daha bu siniri zorlama."
					]
				&"cheerful":
					return [
						"Dun gece 02:00'de pilin tamamen bitmisti {player}, koluna girip eve biraktim! Bugun bol su ic, beni bir daha korkutma.",
						"Gece yorgunluktan gozlerin kapaniyordu {player}, seni kapina kadar goturdum. Iyi uyudun mu bari?"
					]
				&"tense_car":
					if is_cars:
						return [
							"Dun gece motoru tamamen yakmistin {player}! Cekici gibi eve kadar tasidim seni, bu depoyla yola cikilmaz.",
							"02:00'de hararet yapip yolda kaldin {player}, eve attim seni. Bir kahve borcun yazildi."
						]
					return [
						"Dun gece 02:00'de sirtimda eve tasidim seni {player}! Bir daha boyle dagilirsan taksi cagirip birakirim haberin olsun.",
						"Gece yorgunluktan devrilmistin {player}, eve ben soktum. Kendine gel, bu halinle idmana cikamazsin."
					]
				&"strict_coach":
					return [
						"Dun gece 02:00'de seni bu halde eve birakmak zorunda kaldim {player}. Disiplin sadece cimde degil, gece saatinde de baslar."
					]
				&"journalist":
					return [
						"Dun gece 02:00'de seni eve ben biraktim {player}; kamera acmadim, bu aramizda. Ama baska bir muhabir denk gelseydi yarinki manset hazirdi."
					]
				_:
					return [
						"Dun gece pistten cikinca halin kalmamisti {player}, eve kadar eslik ettim. Bugun biraz yavasla olur mu?"
					]

		"side_job_spotted":
			match arch:
				&"stoic":
					if is_father:
						return [
							"Seni {venue} gormusler {player}. Hic utanma; alin teri utanilacak sey degildir, asil ayip egilmek olur.",
							"{venue} goruldugunu duydum {player}. Ekmegini kazanana laf dusmez ama uykundan calarsan saha affetmez."
						]
					return [
						"Seni {venue} gormusler {player}. Gocunacak bir sey yok; kendi ayagi ustunde duran adam sahada da kolay kirilmaz.",
						"Kasabada seni {venue} konustular {player}. Kimin ne dedigi onemli degil, yorgunlugunu sakatliga cevirmemeye bak."
					]
				&"cheerful":
					return [
						"Seni {venue} gormusler {player}! Ilk duyunca sasirdim ama halkin icinden olman acayip hosuma gitti.",
						"Vay be {player}, {venue} gorulmusun! Yildiz havasina girmeyen topcu kalmisti demek, helal sana!"
					]
				&"tense_car":
					if is_cars:
						return [
							"Seni {venue} gormusler {player}! Yildiz topcu ek mesaiyle motoru eskitir mi? Garajdaki araba gibi bacaklara da bakim sart.",
							"{venue} calistigini duydum {player}. Bu kadar kilometre yaparsan hafta sonu devir ceviremezsin, soyleyeyim."
						]
					if temp_tag == &"aggressive":
						return [
							"Sen {venue} ne ariyordun {player}?! Kulup maasi yetmiyorsa baskana cikip masaya yumrugu vursana!",
							"{venue} gorulmusun {player}! Futbolcu adamin isi saha, baska yerde hirpalanip maci yakma!"
						]
					return [
						"Duydum ki {venue} gorulmusun {player}... Vay be, sahadaki yildizimiz simdi de ek vardiya mi kovaliyor?",
						"Seni {venue} gorenler olmus {player}. Imajina dikkat et; bu piyasa zayiflik kokusu aldi mi affetmez."
					]
				&"strict_coach":
					return [
						"Seni {venue} gormusler {player}. Profesyonel futbolcusun; dinlenme saatinde bacaklarini yorarsan 70. dakikada bana lazim oldugunda yoksun!",
						"{venue} calistigin kulagima geldi {player}. Hayat zor biliyorum ama sakatlanirsan ne kulup bekler ne de forma."
					]
				&"journalist":
					return [
						"Seni {venue} cekenler olmus {player}. 'Gunduz topcu, aksam emekci' hikayesi cok okunur; resmi bir yorumun var mi?",
						"Sosyal medya seni {venue} konusuyor {player}. Kulup maaslari mi yetersiz, yoksa bu kendi tercihin mi?"
					]
				_:
					return [
						"Seni {venue} gormusler {player}! Gunduz ter dokup gece buraya geliyorsan senden saglam enerji yok.",
						"Vay {player}, {venue} calistigini konustular! Bu kasabada maskesiz gezen tek topcu sensin galiba."
					]

		"injured":
			match arch:
				&"stoic":
					if is_father:
						return [
							"{days} gun kenardasin demek {player}. Bedenin dur dediginde inatlasmak yigitlik degil, akilsizliktir; bekle.",
							"Sakatlik icin {days} gun vermisler {player}. Acele etme; erken donup bir sezonu yakmaktansa dort gun sabret."
						]
					return [
						"{days} gun sahadan uzaksin {player}. Bedenin sinirini zorlamak bazen sadece sessiz bir uyaridir; dinlen.",
						"Sakatligin {days} gun surecekmis {player}. Kenarda oturmak agir gelir ama saglam donmeyen ertesi hafta tekrar duser."
					]
				&"cheerful":
					return [
						"Cok gecmis olsun {player}, {days} gun goz acip kapayincaya kadar gecer! Sen yokken idmanin tadi tuzu kalmadi.",
						"Sakatligini duydum {player}, moralini hic bozma! {days} gun guzelce dinlen, dondugunde kaldigin yerden esersin!"
					]
				&"tense_car":
					if is_cars:
						return [
							"Motor hararet yapmis {player}, {days} gun garajdasin! Parca oturmadan gaza basarsan sanzimani tamamen dagitirsin.",
							"{days} gun pitte kalacakmissin {player}. Sabirsizlanip erken cikarsan viraji alamazsin, once tamamen toparlan."
						]
					return [
						"{days} gun yoksun demek {player}... Bu takimda bos kalan formayi kapan hemen birakmaz, bir an once ayaga kalk.",
						"Tam ritim tutacakken {days} gun kenara dusmek kotu oldu {player}. Kendine bak, geri dondugunde bahane kalmasin."
					]
				&"strict_coach":
					return [
						"Doktor raporu onumde {player}: {days} gun saha yasak. Kendi basina topa vurmaya kalkarsan seni bir ay kadroya almam; simdi taktik calis.",
						"{days} gunluk sakatlik planimi bozdu {player}, yalan soylemem. Ama yarim yamalak donersen ikimiz de zarar ederiz; tam iyiles."
					]
				&"journalist":
					return [
						"{days} gun sahalardan uzak kalacagin konusuluyor {player}. Kulup 'hafif' diyor ama gercekten sadece {days} gun mu surecek?",
						"Sakatlik haberin dustu {player}; {days} gunluk ara transfer piyasasini etkiler mi, yoksa kisa bir mola mi?"
					]
				_:
					return [
						"Sargili bacakla bile disari cikmissin {player}! {days} gun dinlen dedilerse bari burada ayakta kalma, otur soluklan.",
						"{days} gun sakatmissin {player}, gecmis olsun! Bu gece dans yok, sadece muzik ve kafa dinleme."
					]

		"hangover":
			match arch:
				&"stoic":
					return [
						"Gozlerinin alti konusuyor {player}. Secim senindi, bugunku bas agrisi da faturasi; kimseye bahane uretme.",
						"Dun geceyi biraz uzun tutmussun {player}. Su ic, temiz hava al; beden unutsa da saha unutmaz."
					]
				&"cheerful":
					return [
						"Hah, dun gece epey hareketli gecmis belli {player}! Bol kahve ic de aksama kadar ayilalim.",
						"Yuzunden okunuyor {player}, geceyi yakmissin! Bir bardak limonlu su ic, hemen toparlarsin."
					]
				&"tense_car":
					if is_cars:
						return [
							"Dun gece yakiti yanlis koymussun {player}, rolantin bile bozulmus! Bu halde ne depar atilir ne viraj alinir.",
							"Gozler far gibi kizarmis {player}! Kendini bu kadar dagitirsan hafta sonu ikinci viteste kalirsin."
						]
					return [
						"Bu hal ne {player}?! Dun geceyi fazla kacirmissin, hoca seni boyle gorurse yuzune bile bakmaz.",
						"Yorgun gorunuyorsun {player}... Umarim bu gece hayati benim degil senin dakikalardan goturur."
					]
				&"strict_coach":
					return [
						"Gozlerin kipkirmizi {player}! Dun gece saat kacta yattin? Bu disiplinsizlikle ilk 11 hayali kurma!",
						"Bana bak {player}, bu suratla tesis kapisindan girmek profesyonellik degil. Bugunku idmanda kimseden merhamet bekleme."
					]
				&"journalist":
					return [
						"Gozlerin biraz yorgun duruyor {player}... Dun gece Neon Club'da goruldugun dedikodusu dogru mu yoksa?",
						"Sabah serinligi yetmemis gibi {player}. Magazin muhabirleri seni bu halde yakalamadan bir kahve ic bence."
					]
				_:
					return [
						"Dun gece pistten en son sen ciktin galiba {player}! Bir sade kahve patlat, aksama yine enerjin gelir.",
						"O gozler dun gecenin imzasi {player}! Neyse, arada kafayi dagitmak da lazim."
					]

		"match_echo_mvp":
			match arch:
				&"stoic":
					if is_father:
						return [
							"Dun macin adami secmisler seni {player}. Guzel, hak ettin. Ama bugun alkislayanlar, ilk hatada sustugunda sasirma.",
							"Herkes dunku oyununu konusuyor {player}. Iyi oynadin, ama alkis karnini doyurmaz; kafan temiz kalsin."
						]
					return [
						"Dunku macta sahanin en iyisiydin {player}. Gurur duy ama omuzlarin kalkmasin; asil test bir sonraki siradan macta baslar.",
						"Macin adami olmussun {player}. Temiz isti, abartmadan ayni ciddiyetle devam et."
					]
				&"cheerful":
					return [
						"Dunku macin yildizi gelmis! Helal olsun {player}, butun kasaba hala senin golunu ve paslarini anlatiyor!",
						"Macin adami sensin {player}! Kahvede herkes telefonundan senin pozisyonlari acip tekrar izliyor!"
					]
				&"tense_car":
					if is_cars:
						return [
							"Dun tam gaz gitmissin {player}, ibre sona dayandi! Macin adami olmak guzel ama ayni devri haftaya da tutturabilecek misin?",
							"Dunku performans turbo acmis gibiydi {player}. Simdi butun rakipler sana cift kilit vuracak, hazir ol."
						]
					return [
						"Dun iyi parladin {player}, hakki yenmez. Ama tek macla taht kurulmaz; istikrarini gorelim bakalim.",
						"Macin adami olmussun {player}, tebrikler. Yalniz soyunma odasinda herkesin gozu artik daha cok uzerinde."
					]
				&"strict_coach":
					return [
						"Dun macin adami oldun {player}, tebrik ederim. Simdi o kupayi rafa koy; bugunku idman sifirdan basliyor.",
						"Dunku oyunun tam istedigim seviyeydi {player}. Ama bir maclik parlama degil, butun sezon bu standardi istiyorum."
					]
				&"journalist":
					return [
						"Macin adami {player} karsimda! Dun sahada her top sana geldi; buyuk kulup gozlemcileri seni aramaya basladi mi?",
						"Dunku performansinla spor sayfalarini kapattin {player}. Bu cikisi tek bir cumleyle ozetlesen ne dersin?"
					]
				_:
					return [
						"Dun macin adami olan kisi karsimda duruyor! Helal {player}, bu gece atmosfer bile sana calisiyor!",
						"Dunku sovdan sonra burada gorulmen olay olur {player}! Yine de bu gece kutlamayi hak ettin."
					]

		"match_echo_win", "after_win":
			match arch:
				&"stoic":
					if is_father:
						return [
							"Iyi galibiyetti {player}. Takim derli topluydu. Bu havayi korursan gerisi gelir, fazla gaza gelme.",
							"Kazanmissiniz {player}, gozun aydin. Uc puan cebe girdi, simdi sira bir sonraki haftaya sakin hazirlanmakta."
						]
					return [
						"Dunku galibiyet ilac gibi geldi {player}. Skora aldanmadan dogru yaptigimiz seylere tutunmak lazim.",
						"Temiz bir galibiyet oldu {player}. Sakin kaldigimizda bu ligde kiminle oynasak basabas gideriz."
					]
				&"cheerful":
					return [
						"Ne galibiyetti be {player}! Dun gece kasabada herkesin yuzu guluyordu, ayagina saglik!",
						"Tebrikler {player}! {club} boyle top oynayinca hafta sonunu beklemek bile keyifli oluyor!"
					]
				&"tense_car":
					if is_cars:
						return [
							"Dunku galibiyette takim sonunda vites yukseltti {player}! Bu tempoyu tutarsak kimse ruzgarimizda kalamaz.",
							"Iyi hizlandiniz dun {player}! Ama onunde uzun duzluk var, bir galibiyetle ayagi gazdan cekme."
						]
					return [
						"Guzel galibiyetti {player}, sonunda sahada dis gosterdiniz. Simdi bu sertligi kaybetmeden ustune koyun.",
						"Uc puani sokup aldiniz {player}. Guzel, ama deplasmanda da ayni ciddiyeti gormek isterim."
					]
				&"strict_coach":
					return [
						"Iyi galibiyetti {player}, plan tuttugunda skor kendiliginden geliyor. Yine de ikinci yari verdigimiz iki boslugu unutmadim.",
						"Uc puan guzel {player}, hak ettiniz. Ama bugun kutlama bitti; rakip analizi masada bekliyor."
					]
				&"journalist":
					return [
						"Dunku galibiyet {club} etrafindaki havayi bir anda cevirdi {player}. Soyunma odasinda hedef artik yukari mi?",
						"Tebrikler {player}, net bir galibiyetti. Bu cikis gecici bir ruzgar mi yoksa kalici bir ivme mi?"
					]
				_:
					return [
						"Dunku galibiyetin kutlamasi suruyor ha {player}? Hak ettiniz, bu gece muzik bile daha iyi geliyor!",
						"Tebrikler {player}, dun uc puani aldiniz diye butun sokak ayaktaydi!"
					]

		"match_echo_loss", "after_loss":
			match arch:
				&"stoic":
					if is_father:
						return [
							"Dunku maglubiyet agir oldu {player}, gizlemeye gerek yok. Ama yenilgide dagilmayan topcu gercek topcudur.",
							"Kaybetmissiniz {player}. Otur, nefes al; kaybetmek dunyanin sonu degil, paniklemek sonudur."
						]
					return [
						"Dunku yenilgi icimize oturdu {player}. Ama ofkeyle degil, nerede eksik kaldigimizi gorerek toparlaniriz.",
						"Kotu bir skor oldu {player}. Bir macla kimse bitmez; kafani dik tutup isine bak."
					]
				&"cheerful":
					return [
						"Dunku skor can sikti {player}, yalan yok... Ama sen moralini bozma, haftaya bu kasabayi yine ayaga kaldiririz!",
						"Bazen top girmez be {player}, dunku mac oyle bir gundu. Silkelen, bir sonraki macta telafisi gelir!"
					]
				&"tense_car":
					if is_cars:
						return [
							"Dun takim ucuncu viteste takili kaldi {player}! Devir dusunce rakip uzerimizden gecti, haftaya gazi koklemeden olmaz.",
							"Dunku yenilgi fren tutmayan araba gibiydi {player}. Bu haftaki idmanda motoru bastan ayarlamak sart!"
						]
					return [
						"Dunku oyun hic yakismadi {player}! Bu formayla sahada oyle silik kalinmaz, herkes aynaya baksin.",
						"Agir yenilgiydi {player}. Bahane uretmenin anlami yok; bir dahaki macta sahayi isirmadan bu leke cikmaz."
					]
				&"strict_coach":
					return [
						"Dun sahada disiplin dagildi {player}. Skor tabelasi yalan soylemez; bu hafta idmanda kimsenin gozunun yasina bakmayacagim.",
						"Dunku maglubiyetin faturasini hep beraber odeyecegiz {player}. Kimin gercekten savastigini bu hafta gorecegim."
					]
				&"journalist":
					return [
						"Dunku maglubiyetten sonra mansetler sert {player}. Soyunma odasinda catlak mi var, yoksa sadece kotu bir gun muydu?",
						"Zor bir skor oldu {player}; taraftar tepkili. Hafta sonu icin camiaya verecegin bir mesaj var mi?"
					]
				_:
					return [
						"Dunku yenilgiyi burada mi unutmaya calisiyorsun {player}? Bos ver, bu pistte skor tabelasi yok; bir nefes al.",
						"Dun canin sikilmis belli {player}. Gece kisa, kafani bosalt da yarin temiz basla."
					]

		"fan_drop":
			match arch:
				&"stoic":
					return [
						"Tribun biraz kirgin {player}, sokakta hava soguk. Ama iki durust macla ruzgar yine doner, egilme.",
						"Taraftarin sesi yukseldi {player}. Kalabaligin sevgisi de ofkesi de cabuk degisir; sen isine odaklan."
					]
				&"cheerful":
					return [
						"Tribunlerle aran biraz acilmis gibi {player}... Guzel bir golle gonullerini bir aksamda geri alirsin, sikma canini.",
						"Sosyal medyada homurdananlar var {player} ama bu kasaba seni sever; iki iyi pasla herkes yine alkislar!"
					]
				&"tense_car":
					return [
						"Tribunler sana fena bilenmis {player}! Bir dahaki macta susmayanlari sahada susturmazsan bu baski katlanir.",
						"Taraftar sabirsizlaniyor {player}. Laf yetistirmeye kalkma; sahada vitesi yukselt, tek dil o."
					]
				&"strict_coach":
					return [
						"Tribunlerden gelen ugultuyu ben de duyuyorum {player}. Taraftari susturmanin tek yolu 90 dakika ter dokmektir."
					]
				&"journalist":
					return [
						"Taraftar forumlari seni fena elestiriyor {player}. Bu tepkiyi haksiz mi buluyorsun, yoksa oz elestiri zamani mi?"
					]
				_:
					return [
						"Tribunler bu hafta biraz gerginmis {player}... Neyse, burada kimse islik calmaz; biraz nefes al."
					]

		"media_crisis":
			match arch:
				&"stoic":
					return [
						"Gazeteler yine kisa yoldan gunah kecisi ariyor {player}. Kagit uzerindeki gurultuye bakip kendi ritmini bozma.",
						"Basin bu hafta sert vuruyor {player}. Cevap yetistirdikce buyuturler; en agir cevap sessiz calismaktir."
					]
				&"cheerful":
					return [
						"Gazetelerde seni fazla hirpalamislar {player}, hic takma! Yarin baska manset bulup unuturlar bile.",
						"Kose yazarlari abartmayi sever {player}; seni bilen biliyor, gul gec!"
					]
				&"tense_car":
					return [
						"Basin ustune cullanmis {player}! Ya cikip sahada agizlarinin payini verirsin ya da her hafta ayni masali yazarlar.",
						"Medya ruzgari tersten esiyor {player}. Bu camiada zayif gorundun mu kose yazarlari yakani birakmaz."
					]
				&"strict_coach":
					return [
						"Basindaki haberleri okudum {player}. Medyayla kavgayi birak, cevabini sadece idmanda ve macta ver."
					]
				&"journalist":
					return [
						"Acik konusayim {player}, su an medya cephesinde ruzgar aleyhine esiyor. Akilli bir roportajla tabloyu cevirmezsen bu etiket ustune yapisir.",
						"Editoryal masada adin elestiri listesinde {player}. Kendi hikayeni sen anlatmazsan baskalari yazmaya devam eder."
					]
				_:
					return [
						"Basin bu hafta seni fena hedef almis {player}... Kulakligini takar gibi bos ver, bu gece kafa dagit."
					]

		"media_news":
			match arch:
				&"stoic":
					return [
						"'{headline}' haberini gordum {player}. Mansetler mac kazandirmaz; ayagin yere bassin, calismaya devam.",
						"Gazetede '{headline}' basligi vardi {player}. Bugunun haberi yarin balik sarar; sen oyununa bak."
					]
				&"cheerful":
					return [
						"Vay vay! '{headline}' diye haberlere cikmissin {player}! Yarin bir gun imza icin siraya gireriz artik!",
						"'{headline}' mansetini kahvede herkes okudu {player}, kasabanin gundemi sensin!"
					]
				&"tense_car":
					return [
						"'{headline}' basligini gordum {player}. Medya seni sisirmeyi seviyor, bakalim sahada altini doldurabilecek misin.",
						"'{headline}' diye yazmislar {player}. Guzel reklam, ama bu piyasada reklam degil skor konusur."
					]
				&"strict_coach":
					return [
						"'{headline}' mansetini gordum {player}. Gazete kupuruyle forma verilmez; ayni ciddiyeti idmanda da gorecegim."
					]
				&"journalist":
					return [
						"'{headline}' haberi epey tiklandi {player}. Okuyucu devamini bekliyor; haftaya yeni bir hikaye verecek misin?"
					]
				_:
					return [
						"'{headline}' mansetini gordum {player}! Unlu biriyle ayni mekandayiz desenize!"
					]

		"media_hype":
			match arch:
				&"stoic":
					return [
						"Adin her gazetede geciyor {player}. Fazla isik bazen onunu gormeni zorlastirir; gozunu toptan ayirma.",
						"Medya seni goklere cikariyor {player}. Ovguleri ciddiye alan, ilk elestiride darmadagin olur."
					]
				&"cheerful":
					return [
						"Hangi sayfayi acsam sen varsin {player}! Kasabadan boyle bir yildiz cikmasi hepimizi gururlandiriyor!",
						"Medyanin gozbebegi olmussun {player}! Yine de bizi unutma ha!"
					]
				&"tense_car":
					return [
						"Kameralar pesinden ayrilmiyor {player}. Guzel hiz yakaladin ama zirvede kalmak cikmaktan zordur.",
						"Herkes seni konusuyor {player}. Piyasa degerin artarken egon da arabanin onune gecmesin."
					]
				&"strict_coach":
					return [
						"Medya seni fazla sisiriyor {player}. Ben mansetlere degil, kosu mesafene ve pas tercihine bakarim."
					]
				&"journalist":
					return [
						"Su an sehirde en cok okunan isim sensin {player}. Bir ozel roportaj ayarlarsak ikimiz de kazaniriz."
					]
				_:
					return [
						"Gazetelerin yildizi bizim sokaklarda geziyor ha {player}! Kameralar yokken nefes almak iyi geliyordur."
					]

		_:
			# ambient_daily
			match arch:
				&"stoic":
					if is_father:
						return [
							"Otur bakalim {player}. Gunler hizli geciyor ama acele eden genelde yanlis kapiyi calar.",
							"Omuzlarin biraz gergin duruyor {player}. Futbolun gurultusunu disarida birak, iki dakika nefes al."
						]
					return [
						"Sakin bir gun {player}. Gurultu yokken insan kendi oyununu daha net dusunuyor.",
						"Selam {player}. Herkes hiz pesinde ama dogru yerde duran hep bir adim onde olur."
					]
				&"cheerful":
					return [
						"Selam {player}! Yuzune renk gelmis, bugun kasabanin havasi bile ayri guzel!",
						"Ooo {player}, tam seni gorecegim tutmustu! Isler yolunda mi, hafta sonu icin hazir miyiz?"
					]
				&"tense_car":
					if is_cars:
						return [
							"Selam {player}, motorlar sicak mi? Bulvardan gecen eski coupe'yi gordun mu, senin deparlar gibi ses veriyordu!",
							"Tempo dusmesin {player}! Sahada da yolda da devri dusuren arkada kalir."
						]
					return [
						"Selam {player}. Laf dolandirmadan sorayim: bu hafta sahada fark yaratmaya hazir misin?",
						"Bos durmaya vakit yok {player}; bu ligde bir gun gevseyeni uc kisi gecer."
					]
				&"strict_coach":
					return [
						"Dinle {player}, idman disi saatlerde ne yaptigin da sahaya yansir. Uykuna ve beslenmene dikkat et.",
						"Gozum uzerinde {player}. Fizik olarak iyisin ama karar hizini bir tik daha yukari cekmen lazim."
					]
				&"journalist":
					return [
						"Selam {player}, nabiz yokluyorum. {club} cephesinde bu hafta kimsenin bilmedigi bir gelisme var mi?",
						"Karsilasacagimizi biliyordum {player}. Kasabada fisilti cok; bana temiz bir alinti verir misin?"
					]
				_:
					return [
						"Bu saatte sokaklar ve muzik daha durust oluyor degil mi {player}? Biraz kafayi dagitmaya mi geldin?",
						"Selam {player}, isiklar yaninca kasabanin yuzu degisiyor. Bu gece tempoyu biraz dusur."
					]

static func _build_modulator_clause(
	kind: String,
	arch: StringName,
	rel_tier: StringName,
	media_tier: StringName,
	temp_tag: StringName,
	phil_tag: StringName,
	int_tag: StringName,
	ctx: Dictionary,
	seed_val: int,
	recent_keys: Array[String]
) -> String:
	var pool: Array[String] = []
	var mod_key: String = "mod_%s_%s" % [String(rel_tier), String(phil_tag)]

	# 1. Media reputation katmani (ozellikle side_job, injury, match_echo veya gazetecide belirgin!)
	if kind in ["side_job_spotted", "injured", "match_echo_mvp", "match_echo_win", "match_echo_loss"] and media_tier != &"normal":
		if media_tier == &"hostile":
			mod_key = "mod_media_hostile_%s" % String(arch)
			if arch == &"journalist":
				pool = ["Su an basin zaten pusuda; tek bir yanlis cumle ertesi gun manset olur."]
			elif arch == &"stoic":
				pool = ["Gazeteler zaten bahane ariyor, sen sakin kalip kendi isini yap."]
			elif arch == &"tense_car":
				pool = ["Kose yazarlari zaten dis biliyor; onlara yeni malzeme verme!"]
			else:
				pool = ["Basin bu ara ustune fazla geliyor, kulagini tikayip yoluna bak."]
		elif media_tier == &"spotlight":
			mod_key = "mod_media_spot_%s" % String(arch)
			if arch == &"journalist":
				pool = ["Su an her hareketin haber degeri tasiyor; bu ilgiyi akilli yonet."]
			elif arch == &"stoic":
				pool = ["Kameralar ustundeyken en zor sey ayni insan kalmaktir."]
			elif arch == &"tense_car":
				pool = ["Spot isiklari ustundeyken vites dusurmek olmaz, beklenti buyuk."]
			else:
				pool = ["Artik her adimini konusuyorlar, bu ilgiyi lehine cevir."]

	# 2. Iliski duzeyi (cold / close) katmani — yakinlik veya mesafe tonu acikca degistirir!
	if pool.is_empty() and rel_tier == &"close":
		mod_key = "mod_close_%s_%s" % [String(arch), String(phil_tag)]
		if arch == &"stoic":
			pool = [
				"Bana guvenebilirsin, gerektiginde sessizce arkandayim.",
				"Aramizda laf olmaz; bir seye ihtiyacin olursa kapiyi calman yeter."
			]
		elif arch == &"cheerful":
			pool = [
				"Sen benim dostumsun, ne zaman istersen oturup iki cay icelim!",
				"Sana hep destek tam destek, birlikte bu sezonu guzel bitirecegiz!"
			]
		elif arch == &"tense_car":
			pool = [
				"Sana sert konusuyorsam deger verdigimdendir; baskasina bu kadar nefes tuketmem.",
				"Kendi ekibimden saydigim icin acik soyluyorum, aklinda olsun."
			]
		elif arch == &"strict_coach":
			pool = [
				"Sana guvenim tam olmasa bu kadar ustune dusmezdim, bunu bil."
			]
		elif arch == &"journalist":
			pool = [
				"Aramiz iyi oldugu icin dost tavsiyesi veriyorum; bunu kayit disi say."
			]
		else:
			pool = [
				"Seninle muhabbet ayri keyifli, bu masada yerin hep hazir."
			]
	elif pool.is_empty() and rel_tier == &"cold":
		mod_key = "mod_cold_%s_%s" % [String(arch), String(temp_tag)]
		if arch == &"stoic":
			pool = [
				"Henuz aramizda fazla bir guven yok, zaman gosterecek.",
				"Fazla uzatmaya gerek yok; herkes kendi isine baksin."
			]
		elif arch == &"cheerful":
			pool = [
				"Aramiz biraz mesafeli kaldi ama zamanla isiniriz herhalde.",
				"Neyse, seni tutmayayim; yolun acik olsun."
			]
		elif arch == &"tense_car":
			pool = [
				"Aramiz pek sicak degil, o yuzden suslu laf bekleme benden.",
				"Kendini bana lafla degil sahada kanitla, sonra tekrar konusuruz."
			]
		elif arch == &"strict_coach":
			pool = [
				"Guvenimi yeniden kazanmak senin elinde; laf degil is goruyorum."
			]
		elif arch == &"journalist":
			pool = [
				"Mesafeni koruyorsun, anladim; o zaman ben de gordugumu oldugu gibi yazarim."
			]
		else:
			pool = [
				"Pek tanismiyoruz ama neyse, iyi eglenceler."
			]

	# 3. Neutral iliskide interest x philosophy kombinasyonu!
	if pool.is_empty():
		mod_key = "mod_ip_%s_%s" % [String(int_tag), String(phil_tag)]
		match int_tag:
			&"cars":
				if phil_tag == &"perfectionist":
					pool = ["Makine gibi kusursuz ayar tutturmadan hiz yapilmaz."]
				elif phil_tag == &"machiavellian":
					pool = ["Iyi bir kontrat, garajdaki yeni anahtar demektir; hesabini iyi yap."]
				else:
					pool = ["Devri yuksek tut ama motoru gereksiz yere yakma."]
			&"tactics":
				if phil_tag == &"perfectionist":
					pool = ["Detaylari kaciran takim kucuk maclarda puan birakir."]
				elif phil_tag == &"loyal":
					pool = ["{club} duzenine sadik kaldigimiz surece her rakibi cozeriz."]
				else:
					pool = ["Ikinci bolgedeki ilk pas her seyin anahtari, gozun acik olsun."]
			&"money":
				if phil_tag == &"machiavellian":
					pool = ["Bu piyasa duygusalligi sevmez; degerini koruyacak hamleyi erken yap."]
				elif phil_tag == &"stoic":
					pool = ["Para arac olur ama efendin olursa oyunu kaybedersin."]
				else:
					pool = ["Ay sonu hesabi sasmadan kafayi futbola vermek zor, bilirim."]
			&"family":
				if phil_tag == &"loyal":
					pool = ["Kokunu ve yaninda duranlari unutmazsan yolun hic sasmaz."]
				else:
					pool = ["Aksam eve huzurla donmek, butun alkislardan daha degerlidir."]
			&"nightlife":
				if phil_tag == &"hedonist":
					pool = ["Hayat sadece idman degil, arada muzigin sesini acmak lazim."]
				else:
					pool = ["Gece isiklari guzeldir ama saati kacirmayi bilmek gerekir."]
			_:
				if bool(ctx.get("is_night", false)):
					pool = ["Gece saatinde kasaba daha sakin, dusunmek icin iyi vakit."]
				else:
					pool = ["Kendi ritmini korudugun surece gerisi zamanla yerine oturur."]

	var pick: Dictionary = _pick_variant(pool, mod_key, seed_val, recent_keys)
	return str(pick["text"])

static func _resolve_mood(kind: String, arch: StringName, rel_tier: StringName) -> String:
	if kind == "match_echo_mvp" or kind == "match_echo_win" or kind == "after_win":
		return "mutlu"
	if kind == "match_echo_loss" or kind == "after_loss" or kind == "injured":
		return "uzgun" if arch != &"tense_car" and arch != &"strict_coach" else "kizgin"
	if kind == "hangover" or kind == "fan_drop" or kind == "media_crisis":
		return "kizgin" if arch in [&"strict_coach", &"tense_car"] else "dusunuyor"
	if kind == "side_job_spotted":
		return "saskin" if arch == &"cheerful" or arch == &"journalist" else "dusunuyor"
	if rel_tier == &"cold":
		return "kizgin"
	if rel_tier == &"close" or arch == &"cheerful":
		return "mutlu"
	return "sakin"

static func _compute_seed(npc: NPCProfile, ctx: Dictionary, kind: String, history_len: int) -> int:
	var raw: String = "%s|%s|%s|%s|%s|%d|%d|%d" % [
		String(npc.id) if npc != null else "none",
		String(npc.temperament) if npc != null else "calm",
		String(npc.philosophy) if npc != null else "stoic",
		String(npc.interest) if npc != null else "tactics",
		kind,
		int(ctx.get("total_days", 1)),
		int(ctx.get("week", 1)),
		history_len
	]
	return absi(raw.hash())

static func _pick_variant(
	pool: Array[String],
	key_prefix: String,
	seed_val: int,
	recent_keys: Array[String]
) -> Dictionary:
	if pool.is_empty():
		return { "text": "", "key": "" }
	var count: int = pool.size()
	var start_idx: int = posmod(seed_val, count)
	var chosen_idx: int = start_idx
	var chosen_key: String = "%s:%d" % [key_prefix, start_idx]
	for off in range(count):
		var idx: int = (start_idx + off) % count
		var k: String = "%s:%d" % [key_prefix, idx]
		if not recent_keys.has(k):
			chosen_idx = idx
			chosen_key = k
			break
	recent_keys.append(chosen_key)
	while recent_keys.size() > MAX_RECENT_HISTORY:
		recent_keys.pop_front()
	return { "text": pool[chosen_idx], "key": chosen_key }

static func _format_vars(template: String, vars: Dictionary) -> String:
	var out: String = template
	for k in vars.keys():
		out = out.replace("{%s}" % str(k), str(vars[k]))
	return out

static func _clean_line(txt: String, max_len: int) -> String:
	var out: String = txt.strip_edges()
	out = out.replace("tadı", "tadi").replace("kaldığın", "kaldigin")
	while out.contains("  "):
		out = out.replace("  ", " ")
	if out.length() > max_len:
		out = out.substr(0, max_len - 3).strip_edges() + "..."
	return out
