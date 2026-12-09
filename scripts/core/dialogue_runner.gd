class_name DialogueRunner
extends RefCounted

static func build_world_reaction_context(npc: NPCProfile) -> Dictionary:
	if npc == null:
		return {}
	return UniverseDB.generate_world_reaction(npc)

static func build_daily_chat(
	npc: NPCProfile,
	dialogues_data: Dictionary,
	personalities_data: Dictionary,
	has_hangover: bool,
	is_outdoors: bool = false
) -> Dictionary:
	var world_react: Dictionary = build_world_reaction_context(npc)
	if npc != null and npc.role == &"father":
		var f_chat: Dictionary = _build_father_daily_chat(npc, personalities_data, has_hangover, is_outdoors)
		var w_kind: String = str(world_react.get("kind", ""))
		if not has_hangover and not world_react.is_empty() and w_kind in ["rescuer", "side_job_spotted", "injured", "match_echo_mvp", "match_echo_win", "match_echo_loss"]:
			f_chat["line"] = str(world_react["line"])
			f_chat["reaction_kind"] = w_kind
			f_chat["reaction_mood"] = str(world_react.get("mood", "sakin"))
		return f_chat

	var line_text: String = ""
	var react_kind: String = ""
	var react_mood: String = ""
	if has_hangover:
		var hang_react: Dictionary = UniverseDB.generate_npc_reaction(npc, { "hangover": true, "is_outdoors": is_outdoors }, "hangover")
		line_text = "[AKSAMDAN KALMA TEPKISI]\n%s" % str(hang_react.get("line", ""))
		react_kind = "hangover"
		react_mood = str(hang_react.get("mood", "dusunuyor"))
	elif not world_react.is_empty():
		line_text = str(world_react["line"])
		react_kind = str(world_react["kind"])
		react_mood = str(world_react.get("mood", "sakin"))
	else:
		var amb_react: Dictionary = UniverseDB.generate_npc_reaction(npc, { "is_outdoors": is_outdoors }, "ambient_daily")
		line_text = str(amb_react.get("line", ""))
		react_kind = str(amb_react.get("kind", "ambient_daily"))
		react_mood = str(amb_react.get("mood", "sakin"))
		if line_text.is_empty():
			var openings_map: Dictionary = dialogues_data.get("openings_by_temperament", {})
			var bodies_map: Dictionary = dialogues_data.get("body_by_interest", {})
			var opening_pool: Array = openings_map.get(String(npc.temperament), ["Selam."])
			var body_pool: Array = bodies_map.get(String(npc.interest), ["Bugun guzel bir gun."])
			var opening: String = str(opening_pool[randi() % opening_pool.size()]) if not opening_pool.is_empty() else "Selam."
			var body: String = str(body_pool[randi() % body_pool.size()]) if not body_pool.is_empty() else ""
			line_text = "%s\n%s" % [opening, body]

	var raw_choices: Array = dialogues_data.get("daily_choices", [])
	var choices_out: Array[Dictionary] = []
	for item in raw_choices:
		if item is Dictionary:
			var c: Dictionary = (item as Dictionary).duplicate(true)
			if not npc.is_football_world and str(c.get("id", "")) == "talk_football":
				c["text"] = "Kasaba ve gunluk hayat hakkinda konus."
				c["effects"] = { "affection": 7, "pitch_trust": 0 }
			choices_out.append(c)

	# Kahveci Abi (cafe2_host) — Gercek hayattaki gibi yan is basvurusu ve vardiya saati kaydi!
	if npc.id == &"cafe2_host":
		var cur_j: StringName = GameState.active_side_job_id
		choices_out.append({
			"id": "apply_job_cafe",
			"text": "[YAN IS] Kafe / Barista Vardiyasi (12:00-17:00)%s" % (" [AKTIF]" if cur_j == &"cafe_barista" else ""),
			"effects": {}
		})
		choices_out.append({
			"id": "apply_job_shop",
			"text": "[YAN IS] Spor Magazasi Depo (13:00-18:00)%s" % (" [AKTIF]" if cur_j == &"shop_stock" else ""),
			"effects": {}
		})
		choices_out.append({
			"id": "apply_job_harbor",
			"text": "[YAN IS] Liman Kasa Yukleme (15:00-20:00)%s" % (" [AKTIF]" if cur_j == &"harbor_crates" else ""),
			"effects": {}
		})

	# Takim arkadasi (mate_mid / mate_nightlife) -> Spor Foto Muhabiriyle Tanistirma!
	if (npc.id == &"mate_mid" or npc.id == &"mate_nightlife"):
		var rep_st: Dictionary = GameState.get_romance_state(&"romance_reporter")
		if not bool(rep_st.get("introduced", false)):
			choices_out.append({
				"id": "friend_intro_reporter",
				"text": "[TANISTIRMA] Bahsettigin foto muhabiri arkadasinla tanistirsana!",
				"effects": {}
			})

	# 3 karakterli karmasik romantik iliski secenekleri (Barista, Foto Muhabiri, Muzisyen)
	if npc.id in GameState.ROMANCE_PARTNER_IDS:
		var r_st: Dictionary = GameState.get_romance_state(npc.id)
		var r_stage: int = int(r_st.get("stage", 0))
		var r_jeal: float = float(r_st.get("jealousy", 0.0))
		if r_jeal >= 50.0:
			line_text = "Dun aksam seni baska biriyle gorduklerini soylediler %s... Benimle gercekten durust musun, yoksa sadece vakit mi geciriyorsun?" % GameState.player_name
			react_kind = "romance_jealousy"
			react_mood = "kizgin"
			choices_out.append({ "id": "rom_reconcile", "text": "[ILISKI] Gozlerinin icine bakip acikca ozur dile ve konus.", "effects": {} })
			choices_out.append({ "id": "rom_breakup", "text": "[ILISKI] \"Haklisin, boyle yurumuyor... Yollarimizi ayiralim.\"", "effects": {} })
		elif r_stage != 4:
			if npc.id == &"romance_reporter" and not bool(r_st.get("introduced", false)):
				choices_out.append({ "id": "rom_call", "text": "[ILISKI] Kendini tanit ve fotograf cekimleri hakkinda sohbet et.", "effects": {} })
			else:
				choices_out.append({ "id": "rom_date", "text": "[ILISKI] Bas basa bulusmaya / randevuya davet et (120 TL · 1.5s)", "effects": {} })
				choices_out.append({ "id": "rom_call", "text": "[ILISKI] Samimi bir sohbet edip halini hatirini sor.", "effects": {} })
			if r_stage == 2 or r_stage == 3:
				choices_out.append({ "id": "rom_breakup", "text": "[ILISKI] \"Kariyerim cok yogun, iliskiye ara verelim.\"", "effects": {} })

	return {
		"title": "%s — Gunluk Sohbet" % npc.full_name,
		"line": line_text,
		"choices": choices_out,
		"personalities_ref": personalities_data,
		"reaction_kind": react_kind,
		"reaction_mood": react_mood
	}

static func _append_trait_unlock_note(feedback: String, unlock_info: Dictionary) -> String:
	var unlocked: PackedStringArray = unlock_info.get("newly_unlocked", PackedStringArray()) as PackedStringArray
	if unlocked.is_empty():
		return feedback
	return "%s\n[OZELLIK ACILDI: %s]" % [feedback, " · ".join(unlocked)]

static func resolve_daily_choice(npc: NPCProfile, choice: Dictionary, _personalities_data: Dictionary) -> Dictionary:
	if npc != null and npc.role == &"father":
		return _resolve_father_daily_choice(npc, choice)
	var cid: String = str(choice.get("id", ""))
	if cid == "apply_job_cafe" or cid == "apply_job_shop" or cid == "apply_job_harbor":
		var target_job: StringName = &"cafe_barista" if cid == "apply_job_cafe" else (&"shop_stock" if cid == "apply_job_shop" else &"harbor_crates")
		var apply_res: Dictionary = GameState.apply_for_side_job(target_job)
		var m: Dictionary = apply_res.get("meta", {}) as Dictionary
		var msg_txt: String = "Tamamdir evlat, %s isine adini yazdirdim! Vardiya saatlerin %s (%s). Saatinde gel, bahsisini kap!" % [
			str(m.get("title", "Yan Is")), str(m.get("hours_txt", "")), str(m.get("venue", ""))
		]
		npc.modify_affection(3.0)
		var u_job: Dictionary = UniverseDB.record_npc_interaction(npc.id, 1)
		UniverseDB.relationships_changed.emit()
		return {
			"feedback": _append_trait_unlock_note("Kahveci Abi defterine adini yazip omzuna vurdu:\n\"%s\"" % msg_txt, u_job),
			"affection_delta": 3.0,
			"pitch_trust_delta": 0.0,
			"unlocked_traits": u_job.get("newly_unlocked", PackedStringArray())
		}
	if cid == "friend_intro_reporter":
		var intro_msg: String = GameState.introduce_romance_partner(&"romance_reporter", npc.full_name.split(" (")[0])
		npc.modify_affection(4.0)
		var u_intro: Dictionary = UniverseDB.record_npc_interaction(npc.id, 1)
		UniverseDB.relationships_changed.emit()
		return {
			"feedback": _append_trait_unlock_note("%s gulup telefonunu cikardi:\n\"Kardesim hemen numarani attim! %s\"" % [npc.full_name.split(" (")[0], intro_msg], u_intro),
			"affection_delta": 4.0,
			"pitch_trust_delta": 0.0,
			"unlocked_traits": u_intro.get("newly_unlocked", PackedStringArray())
		}
	if cid == "rom_date" or cid == "rom_call" or cid == "rom_reconcile" or cid == "rom_breakup":
		var act_id: StringName = &"date" if cid == "rom_date" else (&"call" if cid == "rom_call" else (&"reconcile" if cid == "rom_reconcile" else &"breakup"))
		var r_res: Dictionary = GameState.perform_romance_action(npc.id, act_id)
		var r_ok: bool = bool(r_res.get("ok", false))
		var u_rom: Dictionary = UniverseDB.record_npc_interaction(npc.id, 1) if r_ok else { "newly_unlocked": PackedStringArray() }
		return {
			"feedback": _append_trait_unlock_note(str(r_res.get("message", "")), u_rom),
			"affection_delta": (5.0 if act_id == &"date" else (3.0 if act_id == &"call" else (-8.0 if act_id == &"breakup" else 2.0))) if r_ok else 0.0,
			"pitch_trust_delta": 0.0,
			"unlocked_traits": u_rom.get("newly_unlocked", PackedStringArray())
		}
	var eff: Dictionary = choice.get("effects", {})
	var aff_delta: float = float(eff.get("affection", 0.0))
	var trust_delta: float = float(eff.get("pitch_trust", 0.0))
	var feedback: String = ""

	if bool(eff.get("ego_check", false)):
		if npc.temperament == &"arrogant" or npc.philosophy == &"perfectionist":
			aff_delta = -6.0
			trust_delta = -4.0
			feedback = "%s bu ozguveni biraz ukalaca buldu." % npc.full_name
		else:
			aff_delta = 6.0
			trust_delta = 8.0
			feedback = "%s hirsina hayran kaldi!" % npc.full_name
	else:
		if str(choice.get("id", "")) == "talk_football" and npc.interest == &"tactics":
			trust_delta *= 1.5
			feedback = "%s taktik bakis acini cok begendi! (Bonus Guven)" % npc.full_name
		elif str(choice.get("id", "")) == "talk_friendly" and (npc.temperament == &"cheerful" or npc.philosophy == &"hedonist"):
			aff_delta *= 1.4
			feedback = "%s sohbetinden cok keyif aldi! (Bonus Samimiyet)" % npc.full_name
		else:
			feedback = "%s ile aran biraz daha isindi." % npc.full_name

	npc.modify_affection(aff_delta)
	npc.modify_pitch_trust(trust_delta)
	var u_daily: Dictionary = UniverseDB.record_npc_interaction(npc.id, 1)
	UniverseDB.relationships_changed.emit()

	return {
		"feedback": _append_trait_unlock_note(feedback, u_daily),
		"affection_delta": aff_delta,
		"pitch_trust_delta": trust_delta if npc.is_football_world else 0.0,
		"unlocked_traits": u_daily.get("newly_unlocked", PackedStringArray())
	}

static func build_bot_chat(
	npc: NPCProfile,
	bot_barks_data: Dictionary,
	personalities_data: Dictionary,
	context: Dictionary
) -> Dictionary:
	var reaction: Dictionary = UniverseDB.generate_npc_reaction(npc, context)
	var combined: String = str(reaction.get("line", ""))
	var react_kind: String = str(reaction.get("kind", "ambient_daily"))
	var react_mood: String = str(reaction.get("mood", "sakin"))
	if combined.is_empty():
		var open_map: Dictionary = bot_barks_data.get("chat_openings_by_temperament", {})
		var open_pool: Array = open_map.get(String(npc.temperament), ["Selam."]) as Array
		combined = str(open_pool[randi() % open_pool.size()]) if not open_pool.is_empty() else "Selam."
	combined = UniverseDB.format_bot_text(combined, npc)

	var raw_choices: Array = bot_barks_data.get("bot_choices", []) as Array
	var choices_out: Array[Dictionary] = []
	for item in raw_choices:
		if item is Dictionary:
			var cd: Dictionary = (item as Dictionary).duplicate(true)
			cd["text"] = UniverseDB.format_bot_text(str(cd.get("text", "Devam et")), npc)
			choices_out.append(cd)

	return {
		"title": "%s — Kisa Sohbet" % npc.full_name,
		"line": combined,
		"choices": choices_out,
		"personalities_ref": personalities_data,
		"reaction_kind": react_kind,
		"reaction_mood": react_mood
	}

static func resolve_bot_choice(npc: NPCProfile, choice: Dictionary, bot_barks_data: Dictionary) -> Dictionary:
	var cid: String = str(choice.get("id", "bot_friendly"))
	var react_map: Dictionary = bot_barks_data.get("choice_reactions", {})
	var r_entry: Dictionary = react_map.get(cid, {}) as Dictionary
	var match_tags: Array = r_entry.get("match_tags", []) as Array

	var matched: bool = false
	for t in match_tags:
		if npc.has_tag(StringName(str(t))):
			matched = true
			break

	var aff_delta: float = 5.0 if matched else 2.0
	var fan_delta: float = 0.8 if matched else 0.0
	if cid == "bot_autonomous" and not matched:
		aff_delta = -1.0

	npc.modify_affection(aff_delta)
	if absf(fan_delta) > 0.01:
		GameState.fan_reputation = clampf(GameState.fan_reputation + fan_delta, 0.0, 100.0)

	var raw_fb: String = str(r_entry.get("good_text", "")) if matched else str(r_entry.get("neutral_text", ""))
	if raw_fb.is_empty():
		raw_fb = "{bot_name} basini sallayip yoluna devam etti."
	var feedback: String = UniverseDB.format_bot_text(raw_fb, npc)

	return {
		"feedback": feedback,
		"affection_delta": aff_delta,
		"pitch_trust_delta": 0.0,
		"matched": matched
	}

static func _build_father_daily_chat(
	npc: NPCProfile,
	personalities_data: Dictionary,
	has_hangover: bool,
	is_outdoors: bool = false
) -> Dictionary:
	var has_played_match: bool = GameState.career_total_matches > 0
	var line_text: String = ""
	if has_hangover:
		line_text = ("Temiz hava al, konusma. Aksamdan kalma haliyle kimseye akil verecek degilim, kendi bedelini kendin odersin." if is_outdoors
			else "Cayini ic, konusma. Aksamdan kalma haliyle kimseye akil verecek degilim, kendi bedelini kendin odersin.")
	elif GameState.has_flag("baba_confessed_truth"):
		if GameState.has_flag("baba_took_compromise"):
			line_text = ("Gecmisin ustunu ortmek kolaydir {player}. Zor olan, bir dahaki masada kalkabilmektir.\nYine de yanindayim, yuruyelim istersen." if is_outdoors
				else "Gecmisin ustunu ortmek kolaydir {player}. Zor olan, bir dahaki masada kalkabilmektir.\nYine de cayin taze, otur istersen.")
		else:
			line_text = "Benden farkli bir yol cizdin. Kolay olmayacak ama aksam basini yastiga koydugunda yuzun kizarmayacak.\nBu yeter."
	elif GameState.has_flag("baba_took_compromise"):
		line_text = "Baskanla el sikismissin. Yeni kontrat hayirli olsun.\nPeki gozlerinin alti neden mor?"
	elif GameState.has_flag("baba_refused_compromise"):
		line_text = "Baskan bugun kahvenin onunden gecerken selam vermedi.\nDemek ki dogru bir sey yapmissin."
	elif GameState.has_flag("baba_act1_done"):
		line_text = ("Deniz ruzgari iyi geliyor. Antrenman nasil gidiyor demeyecegim, omuzlarindan okunuyor.\nKendini kulube teslim etme, yeter." if is_outdoors
			else "Cayin sogumasin. Antrenman nasil gidiyor demeyecegim, omuzlarindan okunuyor.\nKendini kulube teslim etme, yeter.")
	else:
		line_text = ("Yuru biraz bakalim. Kasabada herkes senin adini konusuyor ama alkis karnini doyurmaz.\nAyagin yere bassin." if is_outdoors
			else "Otur bakalim. Kasabada herkes senin adini konusuyor ama alkis karnini doyurmaz.\nAyagin yere bassin.")

	line_text = UniverseDB.format_bot_text(line_text, npc).replace("bassın", "bassin")
	var choices_out: Array[Dictionary] = []
	if is_outdoors:
		choices_out.append({ "id": "father_quiet_out", "text": "Sessizce yaninda durup denize bak." })
	else:
		choices_out.append({ "id": "father_tea", "text": "Sessizce karsisina otur ve bir cay ic." })
	if has_played_match:
		choices_out.append({ "id": "father_pitch", "text": "Oynadigin son mactan kisaca bahset." })
	else:
		choices_out.append({ "id": "father_prep", "text": "Antrenmanlardan ve ilk mac heyecanindan bahset." })
	choices_out.append({ "id": "father_distance", "text": "Basini sallayip kendi yoluna git." })
	return {
		"title": "%s — %s" % [npc.full_name, "Sahil Havasi" if is_outdoors else "Sessiz Masa"],
		"line": line_text,
		"choices": choices_out,
		"personalities_ref": personalities_data
	}

static func _resolve_father_daily_choice(npc: NPCProfile, choice: Dictionary) -> Dictionary:
	var cid: String = str(choice.get("id", "father_tea"))
	var aff_delta: float = 0.0
	var fb: String = ""
	match cid:
		"father_tea":
			aff_delta = 4.0
			fb = "On dakika boyunca hic konusmadan cay ictiniz. Bazen en durust sohbet sessizliktir."
		"father_quiet_out":
			aff_delta = 4.0
			fb = "Bir sure hic konusmadan ufka baktiniz. Dalga sesi ikinize de iyi geldi."
		"father_pitch":
			aff_delta = 1.0 if GameState.has_flag("baba_confessed_truth") else -1.0
			fb = "Baban sadece basini salladi. \"Sahada ne yaptigindan cok, sahadan cikinca kim kaldigin onemli.\""
		"father_prep":
			aff_delta = 2.0
			fb = "Baban gozlerini kisti. \"Ilk dudukten once herkes yildizdir. Sahaya cikinca gorecegiz.\""
		_:
			aff_delta = 0.0
			fb = "Baban arkandan tek kelime etmeden kendi dusuncelerine dondu."
	npc.modify_affection(aff_delta)
	var u_father: Dictionary = UniverseDB.record_npc_interaction(npc.id, 1)
	UniverseDB.relationships_changed.emit()
	return {
		"feedback": _append_trait_unlock_note(fb, u_father),
		"affection_delta": aff_delta,
		"pitch_trust_delta": 0.0,
		"unlocked_traits": u_father.get("newly_unlocked", PackedStringArray())
	}
