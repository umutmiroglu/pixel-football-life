class_name CareerLifeSystems
extends RefCounted

# Haftalik faturalar, yan is vardiya motoru, bayilma kurtarici ve coklu romantizm sistemi
const ROMANCE_PARTNER_IDS: Array[StringName] = [&"barista_main", &"romance_reporter", &"romance_musician"]

static func generate_weekly_bills(gs: Variant, keep_overdue: bool = true) -> void:
	var old_overdue: Dictionary = {}
	if keep_overdue:
		for b in gs.pending_bills:
			if not bool(b.get("paid", false)) and int(b.get("overdue_weeks", 0)) > 0:
				old_overdue[str(b.get("id", ""))] = int(b.get("overdue_weeks", 0))
	gs.pending_bills.clear()
	var is_city: bool = (gs.current_club_tier == "city")
	var rent_amt: int = 780 if is_city else 180
	var util_amt: int = 220 if is_city else 60
	var net_amt: int = 150 if is_city else 40
	gs.pending_bills.append({
		"id": "rent",
		"title": "Ev Kirasi (%s)" % ("Rezidans" if is_city else "1+0 Studyo"),
		"amount": rent_amt,
		"paid": false,
		"due_week": gs.week,
		"overdue_weeks": int(old_overdue.get("rent", 0))
	})
	gs.pending_bills.append({
		"id": "utilities",
		"title": "Elektrik & Su Faturasi",
		"amount": util_amt,
		"paid": false,
		"due_week": gs.week,
		"overdue_weeks": int(old_overdue.get("utilities", 0))
	})
	gs.pending_bills.append({
		"id": "internet",
		"title": "Ev Interneti (Fiber)",
		"amount": net_amt,
		"paid": false,
		"due_week": gs.week,
		"overdue_weeks": int(old_overdue.get("internet", 0))
	})
	if gs.has_personal_trainer():
		gs.pending_bills.append({
			"id": "trainer",
			"title": "Ozel Bireysel Antrenor",
			"amount": 180,
			"paid": false,
			"due_week": gs.week,
			"overdue_weeks": int(old_overdue.get("trainer", 0))
		})

static func get_paid_bills_this_week_total(gs: Variant) -> int:
	var total: int = 0
	for b in gs.pending_bills:
		if bool(b.get("paid", false)):
			total += int(b.get("amount", 0))
	return total

static func mark_all_current_bills_paid(gs: Variant) -> void:
	for b in gs.pending_bills:
		b["paid"] = true
		b["overdue_weeks"] = 0

static func increment_overdue_bills(gs: Variant) -> void:
	for b in gs.pending_bills:
		if not bool(b.get("paid", false)):
			b["overdue_weeks"] = int(b.get("overdue_weeks", 0)) + 1

static func get_unpaid_bills_total(gs: Variant) -> int:
	var total: int = 0
	for b in gs.pending_bills:
		if not bool(b.get("paid", false)):
			total += int(b.get("amount", 0))
	return total

static func is_internet_cut(gs: Variant) -> bool:
	for b in gs.pending_bills:
		if str(b.get("id", "")) == "internet" and not bool(b.get("paid", false)) and int(b.get("overdue_weeks", 0)) >= 1:
			return true
	return false

static func has_overdue_rent(gs: Variant) -> bool:
	for b in gs.pending_bills:
		if str(b.get("id", "")) == "rent" and not bool(b.get("paid", false)) and int(b.get("overdue_weeks", 0)) >= 1:
			return true
	return false

static func pay_bill(gs: Variant, bill_id: String) -> Dictionary:
	for b in gs.pending_bills:
		if str(b.get("id", "")) == bill_id:
			if bool(b.get("paid", false)):
				return { "ok": false, "message": "Bu fatura zaten odendi." }
			var amt: int = int(b.get("amount", 0))
			if gs.cash < amt:
				return { "ok": false, "message": "Yetersiz nakit (%d TL gerekli)." % amt }
			gs.cash -= amt
			b["paid"] = true
			b["overdue_weeks"] = 0
			gs.player_resources_changed.emit()
			gs.save_to_disk()
			return { "ok": true, "amount": amt, "title": str(b.get("title", "Fatura")), "message": "%s odendi (-%d TL)!" % [str(b.get("title", "Fatura")), amt] }
	return { "ok": false, "message": "Fatura bulunamadi." }

static func pay_all_bills(gs: Variant) -> Dictionary:
	var total: int = get_unpaid_bills_total(gs)
	if total <= 0:
		return { "ok": false, "message": "Odenecek fatura yok!" }
	if gs.cash < total:
		return { "ok": false, "message": "Tum faturalar icin %d TL gerekli (Mevcut: %d TL)." % [total, gs.cash] }
	gs.cash -= total
	for b in gs.pending_bills:
		b["paid"] = true
		b["overdue_weeks"] = 0
	gs.player_resources_changed.emit()
	gs.save_to_disk()
	return { "ok": true, "amount": total, "message": "Tum haftalik faturalar odendi (-%d TL)!" % total }

static func get_side_job_meta(gs: Variant, job_id: StringName = &"__active__") -> Dictionary:
	var jid: StringName = gs.active_side_job_id if job_id == &"__active__" else job_id
	match jid:
		&"cafe_barista":
			return {
				"id": &"cafe_barista",
				"title": "Kahve / Kafe Servis Vardiyasi",
				"venue": "Kose Kahve / Gol Kafe",
				"start_min": 12 * 60,
				"end_min": 17 * 60,
				"hours_txt": "12:00 - 17:00",
				"base_pay": 140,
				"energy_cost": 18.0,
				"stress_add": 6.0
			}
		&"shop_stock":
			return {
				"id": &"shop_stock",
				"title": "Spor Magazasi Kutu Dizme",
				"venue": "Spor Magazasi Deposu",
				"start_min": 13 * 60,
				"end_min": 18 * 60,
				"hours_txt": "13:00 - 18:00",
				"base_pay": 155,
				"energy_cost": 22.0,
				"stress_add": 7.0
			}
		&"harbor_crates":
			return {
				"id": &"harbor_crates",
				"title": "Liman Kasa Yukleme",
				"venue": "Sahil Limani",
				"start_min": 15 * 60,
				"end_min": 20 * 60,
				"hours_txt": "15:00 - 20:00",
				"base_pay": 180,
				"energy_cost": 26.0,
				"stress_add": 9.0
			}
		_:
			return {}

static func apply_for_side_job(gs: Variant, job_id: StringName) -> Dictionary:
	var meta: Dictionary = get_side_job_meta(gs, job_id)
	if meta.is_empty():
		return { "ok": false, "message": "Gecersiz yan is." }
	gs.active_side_job_id = job_id
	gs.add_pc_message(
		"Yan Is Onayi",
		"Ise Alindin: %s" % str(meta["title"]),
		"Tebrikler %s! %s icin basvurun kabul edildi. Vardiya saatlerin: %s (Taban ucret: %d TL + bahsis). Saatinde gelmeyi unutma!" % [gs.player_name, str(meta["title"]), str(meta["hours_txt"]), int(meta["base_pay"])]
	)
	gs.player_resources_changed.emit()
	gs.save_to_disk()
	return { "ok": true, "meta": meta }

static func is_within_side_job_shift(gs: Variant, job_id: StringName = &"__active__") -> bool:
	var meta: Dictionary = get_side_job_meta(gs, job_id)
	if meta.is_empty():
		return false
	return gs.current_time_minutes >= int(meta["start_min"]) and gs.current_time_minutes <= int(meta["end_min"])

# Ic mekan & kasaba yan is vardiya kontrolunu tek kaynakta toplar!
static func validate_side_job_start(gs: Variant, job_id: StringName) -> Dictionary:
	var meta: Dictionary = get_side_job_meta(gs, job_id)
	var job_title: String = str(meta.get("title", "Yan Is"))
	if gs.active_side_job_id != job_id:
		return {
			"ok": false,
			"message": "Once Kose Kahve'deki Kahveci Abi ile konusup '%s' isine basvurmalisin!" % job_title,
			"color": Color(1.0, 0.84, 0.40, 1.0)
		}
	if not is_within_side_job_shift(gs, job_id):
		return {
			"ok": false,
			"message": "Vardiya saatin %s arasi! Saatinde gelmelisin." % str(meta.get("hours_txt", "12:00 - 17:00")),
			"color": Color(1.0, 0.76, 0.38, 1.0)
		}
	if gs.worked_side_job_today:
		return {
			"ok": false,
			"message": "Bugun yan is vardiyani yaptin — vucudunu daha fazla hirpalama.",
			"color": Color(1.0, 0.78, 0.36, 1.0)
		}
	if gs.is_match_day() and not gs.match_played_today:
		return {
			"ok": false,
			"message": "Mac gunu mactan once yan is vardiyasi yapamazsin!",
			"color": Color(1.0, 0.78, 0.36, 1.0)
		}
	var req_stam: float = float(meta.get("energy_cost", 18.0)) + 2.0
	if gs.current_stamina < req_stam:
		return {
			"ok": false,
			"message": "Bu vardiya icin en az %%%d Enerji gerekli!" % roundi(req_stam),
			"color": Color(1.0, 0.48, 0.38, 1.0)
		}
	return { "ok": true, "meta": meta }

static func complete_side_job_shift(gs: Variant, job_id: StringName, performance_ratio: float, score: int, max_score: int) -> Dictionary:
	var meta: Dictionary = get_side_job_meta(gs, job_id)
	var base_pay: int = int(meta.get("base_pay", 140))
	var bonus_pay: int = roundi(performance_ratio * 60.0)
	var total_pay: int = base_pay + bonus_pay
	var stam_cost: float = float(meta.get("energy_cost", 18.0))
	var stress_gain: float = float(meta.get("stress_add", 6.0))
	gs.worked_side_job_today = true
	gs.modify_cash(total_pay)
	gs.modify_stamina(-stam_cost)
	gs.modify_stress(stress_gain)
	gs.advance_time_minutes(180)
	var skill_key: String = "vision" if job_id == &"cafe_barista" else ("physical" if job_id == &"harbor_crates" else "stamina")
	var xp_note: String = gs.add_skill_usage_xp(skill_key, 14.0 + performance_ratio * 12.0)
	var xp_suffix: String = (" | " + xp_note) if not xp_note.is_empty() else ""
	var msg: String = "%s (%d/%d): +%d TL (+%d Bahsis), -%d Enerji%s" % [
		str(meta.get("title", "Yan Is")), score, max_score, total_pay, bonus_pay, roundi(stam_cost), xp_suffix
	]
	var was_spotted: bool = false
	if randf() < 0.36:
		was_spotted = true
		gs.side_job_spotted_day = gs.total_days
		gs.side_job_spotted_venue = "kafede garsonluk yaparken" if job_id == &"cafe_barista" else (
			"limanda kasa yuklerken" if job_id == &"harbor_crates" else "spor magazasinda raf dizerken"
		)
		gs.add_pc_social(
			"@KasabaGundemi",
			"#EmekciTopcu",
			"%s topcusu %s bugun %s goruntulendi! Kulup taraftarlari ne diyor?" % [gs.current_club_name, gs.player_name, gs.side_job_spotted_venue],
			false
		)
	return { "message": msg, "total_pay": total_pay, "bonus_pay": bonus_pay, "spotted": was_spotted }

static func resolve_pass_out_rescuer(loc: StringName) -> Dictionary:
	match loc:
		&"gol_cafe", &"corner_cafe", &"bistro_cafe":
			return {
				"id": &"cafe2_host",
				"name": "Kahveci Abi",
				"summary": "Gece 02:00'de masada uyuyakaldin! Kahveci Abi seni sirtlayip eve kadar birakti, ustunu orttu."
			}
		&"nightclub":
			return {
				"id": &"mate_nightlife",
				"name": "Takim Arkadasin",
				"summary": "Gece 02:00'de Neon Club'da sizdin! Takim arkadasin seni taksiye atip eve getirdi — yarin dalga gececek."
			}
		&"waterfront", &"residential":
			return {
				"id": &"father_main",
				"name": "Baban",
				"summary": "Gece 02:00'de disarida yorgunluktan bayildin! Baban seni bulup eve tasidi — gozlerinde derin bir endise vardi."
			}
		&"club_campus", &"halisaha_arena", &"square":
			return {
				"id": &"capt_main",
				"name": "Takim Kaptani",
				"summary": "Gece 02:00'de sokakta yigildin! Takim Kaptani arabayla gecerken seni gorup eve birakti — 'Kendine dikkat et evlat.'"
			}
		_:
			return {
				"id": &"father_main",
				"name": "Baban",
				"summary": "Gece 02:00'de yorgunluktan sizip kaldin! Baban kapini acip seni yatagina yatirdi."
			}

static func ensure_romance_states(gs: Variant) -> void:
	var defaults: Dictionary = {
		"barista_main": {
			"introduced": true,
			"stage": 0,
			"trust": 45.0,
			"jealousy": 0.0,
			"dates_count": 0,
			"last_contact_day": -1,
			"neglect_warned_day": -10,
			"hangout": "Gol Kafe & Sahil Iskelesi",
			"style": "Sakin hayat & samimiyet"
		},
		"romance_reporter": {
			"introduced": false,
			"stage": 0,
			"trust": 38.0,
			"jealousy": 0.0,
			"dates_count": 0,
			"last_contact_day": -1,
			"neglect_warned_day": -10,
			"hangout": "Bulvar Bistro & Basin Merkezi",
			"style": "Kariyer hirsi & medya dengesi"
		},
		"romance_musician": {
			"introduced": true,
			"stage": 0,
			"trust": 42.0,
			"jealousy": 0.0,
			"dates_count": 0,
			"last_contact_day": -1,
			"neglect_warned_day": -10,
			"hangout": "Neon Club & Sahil Aksamlari",
			"style": "Spontan geceler & ozgur ruh"
		}
	}
	for pk in defaults.keys():
		if not gs.romance_states.has(pk) or not (gs.romance_states[pk] is Dictionary):
			gs.romance_states[pk] = (defaults[pk] as Dictionary).duplicate(true)
		else:
			var cur: Dictionary = gs.romance_states[pk] as Dictionary
			var tpl: Dictionary = defaults[pk] as Dictionary
			for fk in tpl.keys():
				if not cur.has(fk):
					cur[fk] = tpl[fk]

static func get_romance_state(gs: Variant, partner_id: StringName) -> Dictionary:
	ensure_romance_states(gs)
	var k: String = String(partner_id)
	if gs.romance_states.has(k):
		return gs.romance_states[k] as Dictionary
	return {}

static func get_romance_stage_label(stage: int) -> String:
	match stage:
		0: return "Tanidik"
		1: return "Yakin / Flort"
		2: return "Sevgili"
		3: return "Ciddi Iliski"
		4: return "Kirgin / Bitti"
		_: return "Tanidik"

static func get_active_dating_partners(gs: Variant) -> Array[StringName]:
	ensure_romance_states(gs)
	var out: Array[StringName] = []
	for pid in ROMANCE_PARTNER_IDS:
		var st: Dictionary = gs.romance_states.get(String(pid), {}) as Dictionary
		var s: int = int(st.get("stage", 0))
		if s == 2 or s == 3:
			out.append(pid)
	return out

static func introduce_romance_partner(gs: Variant, partner_id: StringName, introducer_name: String = "Takim Arkadasin") -> String:
	ensure_romance_states(gs)
	var k: String = String(partner_id)
	if not gs.romance_states.has(k):
		return ""
	var st: Dictionary = gs.romance_states[k] as Dictionary
	if bool(st.get("introduced", false)):
		return "Zaten tanismistiniz!"
	st["introduced"] = true
	st["stage"] = maxi(int(st.get("stage", 0)), 1)
	st["trust"] = maxf(float(st.get("trust", 40.0)), 48.0)
	st["last_contact_day"] = gs.total_days
	var p_npc: NPCProfile = UniverseDB.find_npc_by_id(partner_id)
	var p_name: String = p_npc.full_name.split(" (")[0] if p_npc != null else "Yeni Tanidik"
	gs.add_pc_message(
		p_name,
		"%s Numarani Verdi!" % introducer_name,
		"Selam %s! %s senden cok bahsetti, sahadaki azmini fotograflamak isterim. Bir gun Bulvar Bistro'da ya da Basin Merkezi'nde kahve icelim mi?" % [gs.player_name, introducer_name]
	)
	gs.player_resources_changed.emit()
	gs.save_to_disk()
	return "%s seni %s ile tanistirdi! Telefonuna ([P]) ilk mesaji dustu." % [introducer_name, p_name]

static func perform_romance_action(gs: Variant, partner_id: StringName, action: StringName) -> Dictionary:
	ensure_romance_states(gs)
	var k: String = String(partner_id)
	if not gs.romance_states.has(k):
		return { "ok": false, "message": "Gecersiz iliski hedefi." }
	var st: Dictionary = gs.romance_states[k] as Dictionary
	var p_npc: NPCProfile = UniverseDB.find_npc_by_id(partner_id)
	var p_name: String = p_npc.full_name.split(" (")[0] if p_npc != null else "Partner"

	match action:
		&"call":
			if int(st.get("last_contact_day", -1)) == gs.total_days:
				return { "ok": false, "message": "Bugun %s ile zaten konustun." % p_name }
			st["introduced"] = true
			st["last_contact_day"] = gs.total_days
			st["trust"] = clampf(float(st.get("trust", 45.0)) + 6.0, 0.0, 100.0)
			st["jealousy"] = clampf(float(st.get("jealousy", 0.0)) - 5.0, 0.0, 100.0)
			if int(st.get("stage", 0)) == 0 and float(st["trust"]) >= 50.0:
				st["stage"] = 1
			if p_npc != null:
				p_npc.modify_affection(3.0)
				UniverseDB.relationships_changed.emit()
			gs.modify_stress(-4.0)
			gs.player_resources_changed.emit()
			gs.save_to_disk()
			return { "ok": true, "message": "%s ile telefonda sicak bir sohbet ettin! (Guven +6, Stres -4)" % p_name }

		&"date":
			if gs.cash < 120:
				return { "ok": false, "message": "Bulusma / randevu icin 120 TL gerekli." }
			gs.modify_cash(-120)
			gs.advance_time_minutes(90)
			st["introduced"] = true
			st["last_contact_day"] = gs.total_days
			st["dates_count"] = int(st.get("dates_count", 0)) + 1
			var trust_gain: float = 11.0
			var flavor: String = ""
			if partner_id == &"barista_main":
				if gs.has_status(&"Hangover") or gs.has_status(&"HangoverActive"):
					trust_gain = 4.0
					st["jealousy"] = clampf(float(st.get("jealousy", 0.0)) + 10.0, 0.0, 100.0)
					flavor = "%s aksamdan kalma halini fark etti; biraz endiselendi ama yine de yaninda kaldi." % p_name
				else:
					gs.modify_stress(-14.0)
					flavor = "%s ile futboldan uzak, huzurlu bir aksam gecirdiniz! (Stres -14)" % p_name
			elif partner_id == &"romance_reporter":
				gs.media_reputation = clampf(gs.media_reputation + 4.0, 0.0, 100.0)
				if gs.manager_trust < 38.0:
					trust_gain = 6.0
					flavor = "%s kariyer gidisatin hakkinda sert ama samimi sorular sordu. (+4 Medya)" % p_name
				else:
					gs.modify_stress(-9.0)
					trust_gain = 13.0
					flavor = "%s ile kariyer hedeflerin ve fotograflari uzerine harika bir bulusma yaptiniz! (+4 Medya, Stres -9)" % p_name
			else:
				gs.modify_stress(-16.0)
				gs.modify_stamina(-10.0)
				trust_gain = 12.0
				flavor = "%s ile sahilde canli muzik ve kahkahalarla dolu spontan bir gece gecirdiniz! (Stres -16, Enerji -10)" % p_name

			st["trust"] = clampf(float(st.get("trust", 45.0)) + trust_gain, 0.0, 100.0)
			st["jealousy"] = clampf(float(st.get("jealousy", 0.0)) - 6.0, 0.0, 100.0)
			var cur_s: int = int(st.get("stage", 0))
			var d_cnt: int = int(st.get("dates_count", 0))
			if cur_s == 0:
				st["stage"] = 1
			elif cur_s == 1 and float(st["trust"]) >= 62.0 and d_cnt >= 2:
				st["stage"] = 2
				gs.romance_status = &"dating"
				gs.romance_partner_name = p_name
				flavor += " [ARTIK SEVGILISINIZ!]"
			elif cur_s == 2 and float(st["trust"]) >= 82.0 and d_cnt >= 4 and float(st["jealousy"]) < 30.0:
				st["stage"] = 3
				flavor += " [CIDDI ILISKI!]"
			if p_npc != null:
				p_npc.modify_affection(7.0)
				UniverseDB.relationships_changed.emit()

			for other_pid in ROMANCE_PARTNER_IDS:
				if other_pid == partner_id:
					continue
				var o_st: Dictionary = gs.romance_states.get(String(other_pid), {}) as Dictionary
				var o_stage: int = int(o_st.get("stage", 0))
				if o_stage == 2 or o_stage == 3:
					o_st["jealousy"] = clampf(float(o_st.get("jealousy", 0.0)) + 30.0, 0.0, 100.0)
					o_st["trust"] = clampf(float(o_st.get("trust", 50.0)) - 12.0, 0.0, 100.0)
					if float(o_st["jealousy"]) >= 50.0:
						var o_npc: NPCProfile = UniverseDB.find_npc_by_id(other_pid)
						var o_name: String = o_npc.full_name.split(" (")[0] if o_npc != null else "Partnerin"
						gs.add_pc_message(
							o_name,
							"Seni Baska Biriyle Gormusler...",
							"%s, dun aksam %s ile bas basa oturdugunu duydum. Benden ne sakliyorsun? Yuz yuze konusmamiz lazim!" % [gs.player_name, p_name]
						)
						gs.add_pc_social("@KasabaMagazin", "#AskUcgeni", "Dedikodu kazani kayniyor: %s kasabada ayni hafta iki farkli isimle goruntulendi!" % gs.player_name, true)
						flavor += " [DIKKAT: %s kiskandi!]" % o_name

			gs.player_resources_changed.emit()
			gs.save_to_disk()
			return { "ok": true, "message": flavor }

		&"reconcile":
			st["jealousy"] = clampf(float(st.get("jealousy", 0.0)) - 32.0, 0.0, 100.0)
			st["trust"] = clampf(float(st.get("trust", 40.0)) + 8.0, 0.0, 100.0)
			st["last_contact_day"] = gs.total_days
			gs.modify_stress(4.0)
			gs.player_resources_changed.emit()
			gs.save_to_disk()
			return { "ok": true, "message": "%s ile acikca konustun, buzlar biraz eridi. (Kiskanclik -32, Guven +8)" % p_name }

		&"breakup":
			st["stage"] = 4
			st["jealousy"] = 0.0
			st["trust"] = clampf(float(st.get("trust", 40.0)) - 25.0, 0.0, 100.0)
			gs.modify_stress(8.0)
			if get_active_dating_partners(gs).is_empty():
				gs.romance_status = &"broken"
			gs.player_resources_changed.emit()
			gs.save_to_disk()
			return { "ok": true, "message": "%s ile yollarinizi ayirdiniz. Sessiz ve agir bir veda oldu. (Stres +8)" % p_name }

	return { "ok": false, "message": "Bilinmeyen iliski eylemi." }

static func tick_daily_romance_dynamics(gs: Variant) -> void:
	ensure_romance_states(gs)
	for pid in ROMANCE_PARTNER_IDS:
		var st: Dictionary = gs.romance_states.get(String(pid), {}) as Dictionary
		var s: int = int(st.get("stage", 0))
		if s != 2 and s != 3:
			continue
		var last_d: int = int(st.get("last_contact_day", -1))
		var warned_d: int = int(st.get("neglect_warned_day", -10))
		if last_d >= 0 and (gs.total_days - last_d) >= 6 and (gs.total_days - warned_d) >= 6:
			st["neglect_warned_day"] = gs.total_days
			st["trust"] = clampf(float(st.get("trust", 50.0)) - 7.0, 0.0, 100.0)
			st["jealousy"] = clampf(float(st.get("jealousy", 0.0)) + 10.0, 0.0, 100.0)
			var p_npc: NPCProfile = UniverseDB.find_npc_by_id(pid)
			var p_name: String = p_npc.full_name.split(" (")[0] if p_npc != null else "Partnerin"
			gs.add_pc_message(
				p_name,
				"Bir Haftadir Sesin Cikmiyor...",
				"Selam %s, cok mu yogunsun? Antrenmanlarin arasinda telefon acip bir hal hatir sormak bu kadar zor olmamali..." % gs.player_name
			)
