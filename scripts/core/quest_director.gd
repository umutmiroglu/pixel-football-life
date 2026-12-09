extends Node

signal active_triggers_changed()
signal scheduled_event_delivered(channel: String, title: String)

const QUESTS_DIR: String = "res://data/json/quests"
const EARLY_WEEK_QUEST_COOLDOWN_DAYS: int = 3
const STANDARD_QUEST_COOLDOWN_DAYS: int = 6

# Yüklenen tüm multi-act yan görev tanımları: quest_id -> Dictionary
var quest_definitions: Dictionary = {}

# Aktif / tamamlanmış görev durumları
var started_quests: Dictionary = {}       # quest_id -> { "cast_vars": Dictionary, "bound_npc_id": StringName, "finished": bool }
var pending_triggers: Array[Dictionary] = [] # [{ "quest_id": String, "node_id": String, "location": String, "unlock_day": int }]
var pending_scheduled_events: Array[Dictionary] = [] # [{ "quest_id": String, "event_id": String, "trigger_day": int }]

func _ready() -> void:
	_load_all_quest_files()
	GameState.day_advanced.connect(_on_day_advanced)

func reset_all() -> void:
	started_quests.clear()
	pending_triggers.clear()
	pending_scheduled_events.clear()
	active_triggers_changed.emit()

func _load_all_quest_files() -> void:
	quest_definitions.clear()
	var dir := DirAccess.open(QUESTS_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json"):
			var path: String = "%s/%s" % [QUESTS_DIR, fname]
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				var qd: Dictionary = parsed as Dictionary
				var qid: String = str(qd.get("quest_id", fname.get_basename()))
				quest_definitions[qid] = qd
		fname = dir.get_next()
	dir.list_dir_end()

func check_location_trigger(
	location_id: String,
	ignore_day_delay: bool = false,
	extra_vars: Dictionary = {},
	fallback_npc: NPCProfile = null
) -> Dictionary:
	# Kafe arka sokagi gorevleri yalnizca aksam 18:00'den sonra tetiklenir
	if location_id == "cafe_back_alley" and not ignore_day_delay and GameState.current_time_minutes < 18 * 60:
		return {}

	# 1. Önce bekleyen devam düğümlerine (unlock_trigger) bak!
	for i in range(pending_triggers.size()):
		var trig: Dictionary = pending_triggers[i]
		if str(trig.get("location", "")) == location_id:
			var unlock_day: int = int(trig.get("unlock_day", 0))
			var min_s: int = int(trig.get("min_season", 1))
			if ignore_day_delay or (GameState.total_days >= unlock_day and GameState.season >= min_s):
				var qid: String = str(trig["quest_id"])
				var nid: String = str(trig["node_id"])
				if _node_requires_match(qid, nid) and GameState.is_injured():
					continue
				if not ignore_day_delay and _node_requires_post_training(qid, nid) and not GameState.trained_today:
					continue
				pending_triggers.remove_at(i)
				active_triggers_changed.emit()
				return _build_node_packet(qid, nid)

	# Demo penceresinde (S1 H1-4) haftalik akisi kilitmeden 3 gun, H5+ icin 6 gunluk sakin tempo
	if not ignore_day_delay and GameState.last_quest_started_day >= 0 and (GameState.total_days - GameState.last_quest_started_day) < _get_new_quest_cooldown_days():
		return {}

	# 2. Yeni başlayabilecek görevlerin triggers bloğunu kontrol et!
	for qid in quest_definitions.keys():
		if started_quests.has(qid):
			continue
		var qd: Dictionary = quest_definitions[qid]
		var tr: Dictionary = qd.get("triggers", {})
		if str(tr.get("location", "")) != location_id:
			continue
		var p_cond: Dictionary = tr.get("player_conditions", {})
		if not _check_player_conditions(p_cond, ignore_day_delay):
			continue

		var bound_npc: NPCProfile = _find_matching_npc_for_binding(tr.get("npc_binding", {}))
		if tr.has("npc_binding") and bound_npc == null:
			continue
		if bound_npc == null and fallback_npc != null:
			bound_npc = fallback_npc

		_initialize_quest_cast(qid, bound_npc, extra_vars)
		GameState.last_quest_started_day = GameState.total_days
		var first_node_id: String = _get_first_node_id(qd)
		active_triggers_changed.emit()
		return _build_node_packet(qid, first_node_id)

	return {}

func _node_requires_match(qid: String, nid: String) -> bool:
	var qd: Dictionary = quest_definitions.get(qid, {}) as Dictionary
	var nodes: Dictionary = qd.get("nodes", {}) as Dictionary
	var nd: Dictionary = nodes.get(nid, {}) as Dictionary
	var eff: Variant = nd.get("effects", {})
	if eff is Dictionary and (bool((eff as Dictionary).get("transition_to_match", false)) or (eff as Dictionary).has("match_modifier")):
		return true
	return false

func _node_requires_post_training(qid: String, nid: String) -> bool:
	var qd: Dictionary = quest_definitions.get(qid, {}) as Dictionary
	var nodes: Dictionary = qd.get("nodes", {}) as Dictionary
	var nd: Dictionary = nodes.get(nid, {}) as Dictionary
	return str(nd.get("time_slot", "")) == "post_training"

func start_quest_by_id(
	quest_id: String,
	extra_vars: Dictionary = {},
	fallback_npc: NPCProfile = null
) -> Dictionary:
	if quest_id.is_empty() or not quest_definitions.has(quest_id):
		return {}
	if started_quests.has(quest_id):
		return {}
	var qd: Dictionary = quest_definitions[quest_id] as Dictionary
	var tr: Dictionary = qd.get("triggers", {}) as Dictionary
	var bound_npc: NPCProfile = _find_matching_npc_for_binding(tr.get("npc_binding", {}))
	if bound_npc == null and fallback_npc != null:
		bound_npc = fallback_npc
	_initialize_quest_cast(quest_id, bound_npc, extra_vars)
	var first_node_id: String = _get_first_node_id(qd)
	active_triggers_changed.emit()
	return _build_node_packet(quest_id, first_node_id)

func has_available_trigger_at(location_id: String) -> bool:
	if location_id == "cafe_back_alley" and GameState.current_time_minutes < 18 * 60:
		return false
	for trig in pending_triggers:
		if str(trig.get("location", "")) == location_id:
			var min_s: int = int(trig.get("min_season", 1))
			if GameState.total_days >= int(trig.get("unlock_day", 0)) and GameState.season >= min_s:
				var qid_c: String = str(trig.get("quest_id", ""))
				var nid_c: String = str(trig.get("node_id", ""))
				if _node_requires_match(qid_c, nid_c) and GameState.is_injured():
					continue
				if _node_requires_post_training(qid_c, nid_c) and not GameState.trained_today:
					continue
				return true
	if GameState.last_quest_started_day >= 0 and (GameState.total_days - GameState.last_quest_started_day) < _get_new_quest_cooldown_days():
		return false
	for qid in quest_definitions.keys():
		if started_quests.has(qid):
			continue
		var qd: Dictionary = quest_definitions[qid]
		var tr: Dictionary = qd.get("triggers", {})
		if str(tr.get("location", "")) == location_id:
			var p_cond: Dictionary = tr.get("player_conditions", {}) as Dictionary
			if _check_player_conditions(p_cond, false):
				if not tr.has("npc_binding") or _find_matching_npc_for_binding(tr.get("npc_binding", {})) != null:
					return true
	return false

func _get_new_quest_cooldown_days() -> int:
	if GameState.season == 1 and GameState.weeks_at_club <= 4:
		return EARLY_WEEK_QUEST_COOLDOWN_DAYS
	return STANDARD_QUEST_COOLDOWN_DAYS

func _check_player_conditions(p_cond: Dictionary, ignore_day_delay: bool) -> bool:
	var min_season: int = int(p_cond.get("min_season", 1))
	if not ignore_day_delay and GameState.season < min_season:
		return false
	var min_weeks: int = int(p_cond.get("min_weeks_at_club", 0))
	if not ignore_day_delay and GameState.weeks_at_club < min_weeks:
		return false
	if bool(p_cond.get("require_not_injured", false)) and GameState.is_injured():
		return false
	if p_cond.has("min_hour") and not ignore_day_delay:
		if GameState.current_time_minutes < int(p_cond["min_hour"]) * 60:
			return false
	if p_cond.has("min_fame") and GameState.fan_reputation < float(p_cond["min_fame"]):
		return false
	if p_cond.has("max_fame") and GameState.fan_reputation > float(p_cond["max_fame"]):
		return false
	if p_cond.has("min_debt") and GameState.debt < int(p_cond["min_debt"]):
		return false
	if p_cond.has("min_debt_overdue_weeks") and int(GameState.spiral_trackers.get("debt_overdue_weeks", 0)) < int(p_cond["min_debt_overdue_weeks"]):
		return false
	if p_cond.has("min_late_nights") and int(GameState.spiral_trackers.get("late_nights_this_week", 0)) < int(p_cond["min_late_nights"]):
		return false
	if p_cond.has("min_clean_weeks") and int(GameState.spiral_trackers.get("clean_discipline_weeks", 0)) < int(p_cond["min_clean_weeks"]):
		return false
	if bool(p_cond.get("require_captain", false)) and GameState.get_squad_role() != &"captain":
		return false
	if p_cond.has("require_club_tier") and GameState.current_club_tier != str(p_cond["require_club_tier"]):
		return false
	if p_cond.has("required_flags") and p_cond["required_flags"] is Array:
		for rf in (p_cond["required_flags"] as Array):
			if not GameState.story_flags.has(str(rf)):
				return false
	if p_cond.has("forbidden_flags") and p_cond["forbidden_flags"] is Array:
		for ff in (p_cond["forbidden_flags"] as Array):
			if GameState.story_flags.has(str(ff)):
				return false
	return true

func get_onboarding_hint(in_home: bool = false) -> String:
	if GameState.season != 1 or GameState.week > 1 or GameState.total_days > 3:
		return ""
	if started_quests.has("main_act1_01") or GameState.has_flag("act1_pitch_hungry") or GameState.has_flag("act1_pitch_calm"):
		return ""
	if GameState.total_days == 1:
		if in_home:
			if GameState.current_time_minutes >= 20 * 60:
				if not GameState.brushed_teeth_today:
					return "[GECE] Banyo aynasinda [E] dislerini fircala, sonra yatakta [E] uyu -> Yarin ilk idman!"
				return "[GECE] Uykuya hazirsin! Yatakta [E] gunu bitir -> Yarin ilk idman!"
			if not GameState.has_flag("intro_pc_checked"):
				return "[1/3] Masadaki PC'ye [E] ile bak: kulup mesaji, fikstur ve kira takibi."
			if not GameState.has_flag("intro_mirror_checked"):
				return "[2/3] Banyo aynasina [E] ile bak — ilk sabahin hatirasini birak."
			if not GameState.has_flag("intro_left_home"):
				return "[3/3] Hazirsin! Kapidan [E] ile kasabaya cik — ilk gun senin."
			return ""
		if GameState.current_time_minutes >= 20 * 60:
			return "[GECE] 1+0 evine don, aynada dislerini fircala ve yarin ilk idman icin uyu!"
		return "[ILK GUN] Kasabayi gez ([M] Harita, [G] Gorevler) · Yan is: Kose Kahve · 20:00'de eve don."
	if GameState.is_training_day() and not GameState.trained_today and not GameState.is_injured():
		if in_home:
			return "[ILK IDMAN] Kapidan cik, doguda Kulup & Durak'tan otobusle tesislere git!"
		return "[ILK IDMAN] Doguda Kulup & Durak'a git ([M] Harita) -> Otobusle tesislere cik!"
	return ""

func get_active_quest_hint() -> String:
	for trig in pending_triggers:
		if GameState.season < int(trig.get("min_season", 1)):
			continue
		var qid: String = str(trig["quest_id"])
		var title: String = str((quest_definitions.get(qid, {}) as Dictionary).get("title", qid))
		var loc: String = _localize_location(str(trig["location"]))
		var days_left: int = maxi(int(trig["unlock_day"]) - GameState.total_days, 0)
		if days_left == 0:
			return "GOREV HAZIR [%s]: %s konumuna git! ([G] Gorevler)" % [title, loc]
		return "GOREV [%s]: %d gun sonra -> %s ([G] Gorevler)" % [title, days_left, loc]
	return get_onboarding_hint(false)

func get_journal_snapshot() -> Dictionary:
	var daily: Array[Dictionary] = []
	if GameState.is_injured():
		if GameState.is_match_day():
			daily.append({
				"title": "Lig Macini Tribunden Izle (Sakat)",
				"location": "Kulup Otobus Duragi -> Stadyum",
				"done": GameState.match_played_today,
				"status_text": "TAMAMLANDI" if GameState.match_played_today else ("SAKAT (%dG)" % GameState.injured_days_left)
			})
		else:
			daily.append({
				"title": "Sakatlik Istirahati (%d Gun Kaldi)" % GameState.injured_days_left,
				"location": "Kasaba / Ev (Antrenman Kapali)",
				"done": false,
				"status_text": "ISTIRAHAT"
			})
	elif GameState.is_suspended() and GameState.is_match_day():
		daily.append({
			"title": "Lig Macini Tribunden Izle (Kadro Disi)",
			"location": "Kulup Otobus Duragi -> Stadyum",
			"done": GameState.match_played_today,
			"status_text": "TAMAMLANDI" if GameState.match_played_today else ("KADRO DISI (%dM)" % GameState.suspended_matches_left)
		})
	elif GameState.is_match_day():
		daily.append({
			"title": "Lig Maci — Rakip: %s" % GameState.next_opponent_name,
			"location": "Kulup Otobus Duragi -> Stadyum",
			"done": GameState.match_played_today,
			"status_text": "TAMAMLANDI" if GameState.match_played_today else "BUGUN"
		})
	elif GameState.is_training_day():
		daily.append({
			"title": "Kulup Takim Antrenmani",
			"location": "Kulup Otobus Duragi -> Tesisler",
			"done": GameState.trained_today,
			"status_text": "TAMAMLANDI" if GameState.trained_today else ("HASTA BAHANE" if GameState.fake_sick_excuse_today else "BUGUN")
		})
		if GameState.is_training_clash_window_open():
			var cl: Dictionary = GameState.active_training_clash
			daily.append({
				"title": "[FIRSAT] %s (Idmanla Cakisir!)" % str(cl.get("short_title", "Idman Saati Firsati")),
				"location": str(cl.get("location_label", "Kasaba")) + " (10:00-17:00)",
				"done": false,
				"status_text": "10:00-17:00"
			})
	elif GameState.is_echo_day():
		daily.append({
			"title": "Pazartesi Yanki Gunu (Kira & Mac Etkisi)",
			"location": "Ev PC'si, Meydan veya Yan Is",
			"done": true,
			"status_text": "YANKI GUNU"
		})
	else:
		daily.append({
			"title": "Serbest Gun (Kasabayi Kesfet / Yan Is)",
			"location": "Meydan, Kordon veya Sut Poligonu",
			"done": true,
			"status_text": "SERBEST"
		})

	daily.append({
		"title": "Uykuya Hazirlan (Aynada Dis Fircala)",
		"location": "Evdeki Banyo Aynasi",
		"done": GameState.brushed_teeth_today,
		"status_text": "TAMAMLANDI" if GameState.brushed_teeth_today else "UYKUDAN ONCE"
	})

	var active: Array[Dictionary] = []
	var completed: Array[Dictionary] = []
	for qid_v in started_quests.keys():
		var qid: String = str(qid_v)
		var q_state: Dictionary = started_quests[qid_v] as Dictionary
		var qd: Dictionary = quest_definitions.get(qid, {}) as Dictionary
		var title: String = str(qd.get("title", qid))
		var cat_lbl: String = _localize_category(str(qd.get("category", "side_story")))
		if bool(q_state.get("finished", false)):
			completed.append({
				"quest_id": qid,
				"title": title,
				"category": cat_lbl,
				"status": "TAMAMLANDI"
			})
			continue

		var loc_txt: String = "Hikaye devam ediyor"
		var st_txt: String = "AKTIF"
		var is_ready: bool = false
		for trig in pending_triggers:
			if str(trig.get("quest_id", "")) == qid:
				loc_txt = _localize_location(str(trig.get("location", "")))
				var min_s: int = int(trig.get("min_season", 1))
				var d_left: int = maxi(int(trig.get("unlock_day", 0)) - GameState.total_days, 0)
				if GameState.season < min_s:
					st_txt = "SEZON %d" % min_s
				elif d_left == 0:
					st_txt = "HAZIR!"
					is_ready = true
				else:
					st_txt = "%d GUN SONRA" % d_left
				break
		active.append({
			"quest_id": qid,
			"title": title,
			"category": cat_lbl,
			"location": loc_txt,
			"status": st_txt,
			"ready": is_ready
		})

	return { "daily": daily, "active": active, "completed": completed }

func _localize_category(cat: String) -> String:
	match cat:
		"main_story", "main_story_prologue", "main_story_act1", "main_story_act2": return "ANA HIKAYE"
		"character_arc", "character_arc_baba", "character_arc_barista": return "KARAKTER ARKI"
		"systemic_spiral": return "SISTEMIK HIKAYE"
		"absurd_comedy_arc": return "YAN HIKAYE"
		_: return "YAN HIKAYE"

func to_save_dict() -> Dictionary:
	return {
		"started_quests": started_quests.duplicate(true),
		"pending_triggers": pending_triggers.duplicate(true),
		"pending_scheduled_events": pending_scheduled_events.duplicate(true)
	}

func from_save_dict(d: Dictionary) -> void:
	started_quests.clear()
	pending_triggers.clear()
	pending_scheduled_events.clear()
	var sq: Variant = d.get("started_quests", {})
	if sq is Dictionary:
		for k in (sq as Dictionary).keys():
			var v: Variant = (sq as Dictionary)[k]
			if v is Dictionary:
				started_quests[str(k)] = (v as Dictionary).duplicate(true)
	var pt: Variant = d.get("pending_triggers", [])
	if pt is Array:
		for item in (pt as Array):
			if item is Dictionary:
				pending_triggers.append((item as Dictionary).duplicate(true))
	var pse: Variant = d.get("pending_scheduled_events", [])
	if pse is Array:
		for ev in (pse as Array):
			if ev is Dictionary:
				pending_scheduled_events.append((ev as Dictionary).duplicate(true))
	active_triggers_changed.emit()

func get_next_node_packet(quest_id: String, node_id: String) -> Dictionary:
	return _build_node_packet(quest_id, node_id)

func apply_node_or_choice_effects(quest_id: String, effects: Dictionary) -> Dictionary:
	var result: Dictionary = { "notes": PackedStringArray(), "transition_to_match": false }
	if effects.is_empty():
		return result

	var notes: PackedStringArray = PackedStringArray()
	var q_state: Dictionary = started_quests.get(quest_id, {})
	var bound_npc: NPCProfile = UniverseDB.find_npc_by_id(StringName(str(q_state.get("bound_npc_id", ""))))

	if effects.has("cash_delta"):
		var dc: int = int(effects["cash_delta"])
		GameState.modify_cash(dc)
		notes.append("%+d TL" % dc)

	if effects.has("passive_weekly_income_delta"):
		var dp: int = int(effects["passive_weekly_income_delta"])
		GameState.modify_passive_income(dp)
		notes.append("Pasif Gelir %+d TL/hf" % dp)

	if effects.has("stamina_delta"):
		var ds: float = float(effects["stamina_delta"])
		GameState.modify_stamina(ds)
		notes.append("Stamina %+d" % roundi(ds))

	if effects.has("stress_delta"):
		var dstr: float = float(effects["stress_delta"])
		GameState.modify_stress(dstr)
		notes.append("Stres %+d" % roundi(dstr))

	if effects.has("sharpness_delta"):
		var dshp: float = float(effects["sharpness_delta"])
		GameState.modify_sharpness(dshp)
		notes.append("Form %+d" % roundi(dshp))

	if bool(effects.get("set_emergency_starter", false)):
		GameState.emergency_starter_match = true
		GameState.player_resources_changed.emit()
		notes.append("PAZAR ILK 11 FIRSATI!")

	if effects.has("status_effect_add"):
		var st_name := StringName(str(effects["status_effect_add"]))
		GameState.add_status(st_name)
		notes.append("DURUM: %s" % String(st_name))

	if effects.has("injury_days"):
		var inj_d: int = int(effects["injury_days"])
		GameState.apply_injury(inj_d)
		notes.append("SAKATLIK: %d Gun" % inj_d)

	if effects.has("suspend_matches"):
		var susp_m: int = int(effects["suspend_matches"])
		GameState.apply_suspension(susp_m)
		notes.append("KADRO DISI: %d Mac" % susp_m)

	if bool(effects.get("debt_clear", false)):
		GameState.debt = 0
		GameState.debt_due_week = 0
		GameState.spiral_trackers["debt_overdue_weeks"] = 0
		GameState.player_resources_changed.emit()
		notes.append("BORC SILINDI!")

	if effects.has("debt_delta"):
		var dd: int = int(effects["debt_delta"])
		GameState.debt = maxi(GameState.debt + dd, 0)
		if GameState.debt > 0 and GameState.debt_due_week <= 0:
			GameState.debt_due_week = GameState.week + 2
		elif GameState.debt == 0:
			GameState.debt_due_week = 0
		GameState.player_resources_changed.emit()
		notes.append("Borc %+d TL" % dd)

	if effects.has("stat_deltas") and effects["stat_deltas"] is Dictionary:
		for sk_v in (effects["stat_deltas"] as Dictionary).keys():
			var s_note: String = GameState.add_stat_delta(str(sk_v), int((effects["stat_deltas"] as Dictionary)[sk_v]))
			if not s_note.is_empty():
				notes.append(s_note)

	if effects.has("npc_closeness_delta") and bound_npc != null:
		var da: float = float(effects["npc_closeness_delta"])
		bound_npc.modify_affection(da)
		UniverseDB.record_npc_interaction(bound_npc.id, 1)
		notes.append("%s Samimiyet %+d" % [bound_npc.full_name, roundi(da)])

	if effects.has("npc_team_trust_delta") and bound_npc != null:
		var dt: float = float(effects["npc_team_trust_delta"])
		bound_npc.modify_pitch_trust(dt)
		notes.append("%s Saha Guveni %+d" % [bound_npc.full_name, roundi(dt)])

	if effects.has("npc_team_trust_set") and bound_npc != null:
		bound_npc.pitch_trust = clampf(float(effects["npc_team_trust_set"]), 0.0, 100.0)
		notes.append("%s Saha Guveni = %d" % [bound_npc.full_name, roundi(bound_npc.pitch_trust)])

	if effects.has("all_team_trust_delta"):
		var d_all: float = float(effects["all_team_trust_delta"])
		for sq_npc in UniverseDB.npcs:
			if sq_npc.is_football_world and (sq_npc.role == &"teammate" or sq_npc.role == &"captain"):
				sq_npc.modify_pitch_trust(d_all)
		notes.append("Takim Saha Guveni %+d" % roundi(d_all))

	if effects.has("locker_room_morale_delta"):
		GameState.locker_room_morale = clampf(GameState.locker_room_morale + float(effects["locker_room_morale_delta"]), 0.0, 100.0)
	if effects.has("manager_trust_delta"):
		GameState.manager_trust = clampf(GameState.manager_trust + float(effects["manager_trust_delta"]), 0.0, 100.0)
	if effects.has("media_reputation_delta"):
		GameState.media_reputation = clampf(GameState.media_reputation + float(effects["media_reputation_delta"]), 0.0, 100.0)
	if effects.has("fan_reputation_delta"):
		GameState.fan_reputation = clampf(GameState.fan_reputation + float(effects["fan_reputation_delta"]), 0.0, 100.0)
	if effects.has("father_affection_delta"):
		var f_npc: NPCProfile = UniverseDB.find_npc_by_id(&"father_main")
		if f_npc != null:
			f_npc.modify_affection(float(effects["father_affection_delta"]))
			UniverseDB.record_npc_interaction(&"father_main", 1)
	if effects.has("barista_affection_delta"):
		var b_npc: NPCProfile = UniverseDB.find_npc_by_id(&"barista_main")
		if b_npc != null:
			b_npc.modify_affection(float(effects["barista_affection_delta"]))
			UniverseDB.record_npc_interaction(&"barista_main", 1)
	if effects.has("chairman_affection_delta"):
		var ch_npc_eff: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
		if ch_npc_eff != null:
			ch_npc_eff.modify_affection(float(effects["chairman_affection_delta"]))
			UniverseDB.record_npc_interaction(&"chairman_main", 1)
	if effects.has("romance_status_set"):
		var rst := StringName(str(effects["romance_status_set"]))
		GameState.romance_status = rst
		if rst == &"dating" or rst == &"moved_together" or rst == &"long_distance":
			var b_npc2: NPCProfile = UniverseDB.find_npc_by_id(&"barista_main")
			if b_npc2 != null:
				GameState.romance_partner_name = b_npc2.full_name.split(" (")[0]

	if effects.has("flags_add") and effects["flags_add"] is Array:
		for fl in (effects["flags_add"] as Array):
			GameState.add_flag(str(fl))

	if effects.has("flags_remove") and effects["flags_remove"] is Array:
		for rfl in (effects["flags_remove"] as Array):
			GameState.story_flags.erase(str(rfl))

	if effects.has("match_modifiers") and effects["match_modifiers"] is Dictionary:
		for mk in (effects["match_modifiers"] as Dictionary).keys():
			GameState.pending_match_modifiers[str(mk)] = (effects["match_modifiers"] as Dictionary)[mk]

	if effects.has("unlock_trigger_by_flag") and effects["unlock_trigger_by_flag"] is Array:
		for rule_v in (effects["unlock_trigger_by_flag"] as Array):
			if not (rule_v is Dictionary):
				continue
			var rd: Dictionary = rule_v as Dictionary
			var req_f: String = str(rd.get("flag", ""))
			if req_f.is_empty() or GameState.has_flag(req_f):
				pending_triggers.append({
					"quest_id": quest_id,
					"node_id": str(rd.get("node_id", "")),
					"location": str(rd.get("location", "")),
					"unlock_day": GameState.total_days + int(rd.get("delay_days", 1)),
					"min_season": int(rd.get("min_season", 1))
				})
				active_triggers_changed.emit()
				break

	if effects.has("unlock_trigger") and effects["unlock_trigger"] is Dictionary:
		var ut: Dictionary = effects["unlock_trigger"] as Dictionary
		pending_triggers.append({
			"quest_id": quest_id,
			"node_id": str(ut.get("node_id", "")),
			"location": str(ut.get("location", "")),
			"unlock_day": GameState.total_days + int(ut.get("delay_days", 1)),
			"min_season": int(ut.get("min_season", 1))
		})
		active_triggers_changed.emit()

	if effects.has("schedule_event") and effects["schedule_event"] is Dictionary:
		var se: Dictionary = effects["schedule_event"] as Dictionary
		pending_scheduled_events.append({
			"quest_id": quest_id,
			"event_id": str(se.get("event_id", "")),
			"trigger_day": GameState.total_days + int(se.get("delay_days", 7))
		})

	if effects.has("schedule_events") and effects["schedule_events"] is Array:
		for sev_v in (effects["schedule_events"] as Array):
			if sev_v is Dictionary:
				var se_item: Dictionary = sev_v as Dictionary
				pending_scheduled_events.append({
					"quest_id": quest_id,
					"event_id": str(se_item.get("event_id", "")),
					"trigger_day": GameState.total_days + int(se_item.get("delay_days", 1))
				})

	if effects.has("social_post") and effects["social_post"] is Dictionary:
		var sp_d: Dictionary = effects["social_post"] as Dictionary
		var sp_vars: Dictionary = q_state.get("cast_vars", {}) as Dictionary
		var sp_author: String = NameGenerator.format_template(str(sp_d.get("author", "@KasabaTribunu")), sp_vars)
		var sp_tag: String = NameGenerator.format_template(str(sp_d.get("tag", "#Gundem")), sp_vars)
		var sp_text: String = NameGenerator.format_template(str(sp_d.get("text", "")), sp_vars)
		GameState.add_pc_social(sp_author, sp_tag, sp_text)

	if effects.has("post_match_locker_node"):
		GameState.pending_post_match_return = {
			"quest_id": quest_id,
			"node_id": str(effects["post_match_locker_node"]),
			"scene": "locker_room"
		}

	if effects.has("halisaha_return_node"):
		GameState.pending_halisaha_return = {
			"quest_id": quest_id,
			"node_id": str(effects["halisaha_return_node"])
		}
		GameState.pending_match_modifiers["halisaha_mode"] = true
		result["transition_to_match"] = true

	if effects.has("transfer_to_interior"):
		GameState.pending_interior_transfer = StringName(str(effects["transfer_to_interior"]))

	if effects.has("transfer_to_zone"):
		GameState.pending_zone_transfer = StringName(str(effects["transfer_to_zone"]))

	if bool(effects.get("transition_to_match", false)):
		result["transition_to_match"] = true

	UniverseDB.relationships_changed.emit()
	result["notes"] = notes
	return result

func mark_quest_finished(quest_id: String) -> void:
	if started_quests.has(quest_id):
		(started_quests[quest_id] as Dictionary)["finished"] = true

func _on_day_advanced(total_day: int, _week: int, _dow: int) -> void:
	for i in range(pending_scheduled_events.size() - 1, -1, -1):
		var ev_entry: Dictionary = pending_scheduled_events[i]
		if total_day >= int(ev_entry.get("trigger_day", 0)):
			_deliver_scheduled_event(str(ev_entry["quest_id"]), str(ev_entry["event_id"]))
			pending_scheduled_events.remove_at(i)
	active_triggers_changed.emit()

func _deliver_scheduled_event(quest_id: String, event_id: String) -> void:
	var qd: Dictionary = quest_definitions.get(quest_id, {})
	var events_map: Dictionary = qd.get("scheduled_events", {})
	if not events_map.has(event_id):
		return
	var ev: Dictionary = events_map[event_id]
	var vars: Dictionary = (started_quests.get(quest_id, {}) as Dictionary).get("cast_vars", {})
	var channel: String = str(ev.get("delivery_channel", "home_pc_news"))
	var body_txt: String = NameGenerator.format_template(str(ev.get("text", "")), vars)

	match channel:
		"home_pc_messages":
			var sender: String = NameGenerator.format_template(str(ev.get("sender", "Bilinmeyen")), vars)
			var title: String = NameGenerator.format_template(str(ev.get("title", "Yeni Mesaj")), vars)
			GameState.add_pc_message(sender, title, body_txt)
			scheduled_event_delivered.emit(channel, title)
		"home_pc_news":
			var headline: String = NameGenerator.format_template(str(ev.get("headline", "Son Dakika")), vars)
			GameState.add_pc_news(headline, body_txt)
			scheduled_event_delivered.emit(channel, headline)
		"home_pc_social_media":
			var author: String = str(ev.get("author", "@FutbolGundem"))
			var tag: String = str(ev.get("trending_tag", "#Gundem"))
			GameState.add_pc_social(author, tag, body_txt)
			scheduled_event_delivered.emit(channel, tag)

	if ev.has("effects") and ev["effects"] is Dictionary:
		apply_node_or_choice_effects(quest_id, ev["effects"] as Dictionary)

func _initialize_quest_cast(quest_id: String, bound_npc: NPCProfile, extra_vars: Dictionary = {}) -> void:
	var cc: String = GameState.current_country_code
	var f_npc: NPCProfile = UniverseDB.find_npc_by_id(&"father_main")
	var ch_npc: NPCProfile = UniverseDB.find_npc_by_id(&"chairman_main")
	var ag_npc: NPCProfile = UniverseDB.find_npc_by_id(&"agent_main")
	var co_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
	var cp_npc: NPCProfile = UniverseDB.find_npc_by_id(&"capt_main")
	var ba_npc: NPCProfile = UniverseDB.find_npc_by_id(&"barista_main")
	var sh_npc: NPCProfile = UniverseDB.find_npc_by_id(&"shop_owner")
	var pr_npc: NPCProfile = UniverseDB.find_npc_by_id(&"press_main")
	var st_npc: NPCProfile = UniverseDB.find_npc_by_id(&"mate_striker")
	var cf_npc: NPCProfile = UniverseDB.find_npc_by_id(&"cafe2_host")
	var cf_clean: String = NameGenerator.generate_male_name(cc, false)
	if cf_npc != null:
		cf_clean = cf_npc.full_name.split(" (")[0]
	var bi_npc: NPCProfile = UniverseDB.ensure_bistro_host(cc)
	var bi_clean: String = bi_npc.full_name.split(" (")[0] if bi_npc != null else NameGenerator.generate_female_name(cc, false)
	var vars: Dictionary = {
		"player": GameState.player_name,
		"player_name": GameState.player_name,
		"club": GameState.current_club_name,
		"club_name": GameState.current_club_name,
		"father_name": (f_npc.full_name.split(" (")[0]) if f_npc != null else NameGenerator.generate_male_name(cc, false),
		"chairman_name": (ch_npc.full_name.split(" (")[0]) if ch_npc != null else NameGenerator.generate_male_name(cc, false),
		"agent_name": (ag_npc.full_name.split(" (")[0]) if ag_npc != null else NameGenerator.generate_male_name(cc, false),
		"coach_name": (co_npc.full_name.split(" (")[0]) if co_npc != null else NameGenerator.generate_male_name(cc, false),
		"captain_name": (cp_npc.full_name.split(" (")[0]) if cp_npc != null else NameGenerator.generate_male_name(cc, false),
		"barista_name": (ba_npc.full_name.split(" (")[0]) if ba_npc != null else NameGenerator.generate_female_name(cc, false),
		"cafe_host_name": cf_clean,
		"bistro_host_name": bi_clean,
		"nephew_name": NameGenerator.generate_male_name(cc, false),
		"scout_1_name": NameGenerator.generate_male_name(cc, true),
		"scout_2_name": NameGenerator.generate_male_name(cc, true),
		"old_friend_name": NameGenerator.generate_male_name(cc, false),
		"vet_player_name": NameGenerator.generate_male_name(cc, false),
		"ex_keeper_name": NameGenerator.generate_male_name(cc, false),
		"uncle_name": NameGenerator.generate_male_name(cc, false),
		"eng_lover_name": NameGenerator.generate_male_name(cc, false),
		"eng_2_name": NameGenerator.generate_male_name(cc, false),
		"eng_3_name": NameGenerator.generate_male_name(cc, false),
		"eng_4_name": NameGenerator.generate_male_name(cc, false),
		"hearse_girl_name": NameGenerator.generate_female_name(cc, false),
		"club_pal_name": NameGenerator.generate_male_name(cc, false),
		"shaman_uncle_name": NameGenerator.generate_male_name(cc, false),
		"bot_name": bound_npc.full_name if bound_npc != null else NameGenerator.generate_male_name(cc, false),
		"teammate_name": bound_npc.full_name if bound_npc != null else NameGenerator.generate_male_name(cc, false),
		"wife_name": NameGenerator.generate_female_name(cc, false),
		"ex_gf_name": NameGenerator.generate_female_name(cc, false),
		"lover_name": NameGenerator.generate_male_name(cc, false),
		"loan_shark_name": NameGenerator.generate_male_name(cc, false),
		"tabloid_name": NameGenerator.generate_female_name(cc, false),
		"fixer_name": NameGenerator.generate_male_name(cc, false),
		"secretary_name": NameGenerator.generate_female_name(cc, false),
		"doctor_name": "Dr. " + NameGenerator.generate_male_name(cc, false),
		"wallet_owner_name": NameGenerator.generate_male_name(cc, false),
		"herbalist_name": NameGenerator.generate_male_name(cc, false),
		"shopkeeper_name": (sh_npc.full_name.split(" (")[0]) if sh_npc != null else NameGenerator.generate_male_name(cc, false),
		"journalist_name": (pr_npc.full_name.split(" (")[0]) if pr_npc != null else NameGenerator.generate_female_name(cc, false),
		"striker_name": (st_npc.full_name.split(" (")[0]) if st_npc != null else NameGenerator.generate_male_name(cc, false),
		"old_man_name": NameGenerator.generate_male_name(cc, false),
		"bride_name": NameGenerator.generate_female_name(cc, false),
		"kit_man_name": NameGenerator.generate_male_name(cc, false)
	}
	for ek in extra_vars.keys():
		vars[str(ek)] = str(extra_vars[ek])
	started_quests[quest_id] = {
		"cast_vars": vars,
		"bound_npc_id": String(bound_npc.id) if bound_npc != null else "",
		"finished": false
	}

func get_cast_var(quest_id: String, key: String, fallback: String = "") -> String:
	var q_state: Dictionary = started_quests.get(quest_id, {}) as Dictionary
	var vars: Dictionary = q_state.get("cast_vars", {}) as Dictionary
	return str(vars.get(key, fallback))

func _build_node_packet(quest_id: String, node_id: String) -> Dictionary:
	var qd: Dictionary = quest_definitions.get(quest_id, {})
	var nodes: Dictionary = qd.get("nodes", {})
	var resolved_id: String = node_id
	for _hop in 4:
		if not nodes.has(resolved_id):
			return {}
		var cand: Dictionary = nodes[resolved_id] as Dictionary
		var redirects: Array = cand.get("redirect_by_flag", []) as Array
		if redirects.is_empty():
			break
		var jumped: bool = false
		for rv in redirects:
			if not (rv is Dictionary):
				continue
			var rd: Dictionary = rv as Dictionary
			var rf: String = str(rd.get("flag", ""))
			var forb_f: String = str(rd.get("forbidden_flag", ""))
			var target_nid: String = str(rd.get("node_id", ""))
			if target_nid.is_empty():
				continue
			var cond_ok: bool = (rf.is_empty() or GameState.has_flag(rf))
			if cond_ok and not forb_f.is_empty() and GameState.has_flag(forb_f):
				cond_ok = false
			if cond_ok and rd.has("romance_in") and rd["romance_in"] is Array:
				var allowed_rom: Array = rd["romance_in"] as Array
				cond_ok = String(GameState.romance_status) in allowed_rom
			if cond_ok:
				resolved_id = target_nid
				jumped = true
				break
		if not jumped:
			break
	if not nodes.has(resolved_id):
		return {}
	var node_d: Dictionary = (nodes[resolved_id] as Dictionary).duplicate(true)
	var q_state: Dictionary = started_quests.get(quest_id, {})
	var vars: Dictionary = q_state.get("cast_vars", { "player_name": GameState.player_name })
	var cast_def: Dictionary = qd.get("cast", {})

	# Diyalog satırlarındaki tüm {placeholder} değişkenlerini doldur
	var formatted_lines: Array[Dictionary] = []
	for line_item in node_d.get("dialogue", []):
		if line_item is Dictionary:
			var ld: Dictionary = (line_item as Dictionary).duplicate()
			var spk_key: String = str(ld.get("speaker", "narrator"))
			var spk_display: String = NameGenerator.format_template(str(cast_def.get(spk_key, spk_key)), vars)
			ld["speaker_key"] = spk_key
			ld["speaker_name"] = "ANLATICI" if spk_key == "narrator" else spk_display
			ld["text"] = NameGenerator.format_template(str(ld.get("text", "")), vars)
			formatted_lines.append(ld)

	var formatted_seq: Array[Dictionary] = []
	for step_item in node_d.get("sequence", []):
		if step_item is Dictionary:
			var sd: Dictionary = (step_item as Dictionary).duplicate(true)
			if str(sd.get("op", "say")) == "say":
				var spk_k: String = str(sd.get("speaker", "player"))
				var spk_disp: String = NameGenerator.format_template(str(cast_def.get(spk_k, spk_k)), vars)
				sd["speaker_key"] = spk_k
				sd["speaker_name"] = spk_disp
				sd["text"] = NameGenerator.format_template(str(sd.get("text", "")), vars)
			formatted_seq.append(sd)

	var formatted_choices: Array[Dictionary] = []
	for ch_item in node_d.get("choices", []):
		if ch_item is Dictionary:
			var cd: Dictionary = (ch_item as Dictionary).duplicate(true)
			cd["label"] = NameGenerator.format_template(str(cd.get("label", "Sec")), vars)
			formatted_choices.append(cd)

	return {
		"quest_id": quest_id,
		"quest_title": str(qd.get("title", quest_id)),
		"node_id": resolved_id,
		"bound_npc_id": StringName(str(q_state.get("bound_npc_id", ""))),
		"dialogue": formatted_lines,
		"sequence": formatted_seq,
		"choices": formatted_choices,
		"effects": node_d.get("effects", {}),
		"next": node_d.get("next", null),
		"is_ending": bool(node_d.get("is_ending", false))
	}

func _find_matching_npc_for_binding(binding: Dictionary) -> NPCProfile:
	if binding.is_empty():
		return null
	var req_npc_id: String = str(binding.get("npc_id", ""))
	var req_role: String = str(binding.get("role", ""))
	var req_tags: Array = binding.get("required_tags_all", [])
	for npc in UniverseDB.npcs:
		if not req_npc_id.is_empty() and String(npc.id) != req_npc_id:
			continue
		if not req_role.is_empty() and String(npc.role) != req_role:
			continue
		var ok: bool = true
		for t in req_tags:
			if not npc.has_tag(StringName(str(t))):
				ok = false
				break
		if ok:
			return npc
	return null

func _get_first_node_id(qd: Dictionary) -> String:
	var nodes: Dictionary = qd.get("nodes", {})
	var explicit_start: String = str(qd.get("start_node", ""))
	if not explicit_start.is_empty() and nodes.has(explicit_start):
		return explicit_start
	if nodes.has("act1_cafe_intro"):
		return "act1_cafe_intro"
	var keys: Array = nodes.keys()
	return str(keys[0]) if not keys.is_empty() else ""

func _localize_location(loc: String) -> String:
	match loc:
		"cafe_interior": return "Gol Kafe"
		"cafe_back_alley": return "Kafe Arka Sokagi"
		"corner_cafe": return "Kose Kahve (Meydan)"
		"cafe_card_table": return "Kose Kahve — 21 Masasi (Meydan)"
		"student_flat": return "Ogrenci Evi (Ev & Mahalle)"
		"clubhouse": return "Kulup Evi"
		"waterfront_baba": return "Sahil / Kordon (Baba)"
		"waterfront_barista": return "Sahil Iskelesi (Barista)"
		"waterfront_old_friend": return "Sahil / Kordon (Eski 8 Numara)"
		"waterfront_uk": return "Sahil / Kordon (Muhendis)"
		"home_interior": return "Evin"
		"training_ground_exit": return "Antrenman Tesisleri (Otobus ile)"
		"training_ground_nephew": return "Antrenman Tesisleri — Kenar Banki (#99)"
		"bistro_cafe": return "Bulvar Bistro & Kafe (Kuzey Bulvari)"
		"press_center": return "Basin Merkezi (Meydan)"
		"sport_shop": return "Spor Magazasi (Meydan)"
		"home_pc_messages": return "Evdeki Bilgisayar (Mesajlar)"
		"nightclub_interior": return "Gece Kulubu"
		"hospital": return "Sehir Hastanesi (Meydan)"
		"halisaha_arena": return "Gece Halisaha Arena (Kulup Kampusu)"
		"waterfront_walk": return "Sahil / Kordon (Gece Yuruyusu)"
		"waterfront_wallet": return "Sahil / Kordon (Kayip Cuzdan)"
		"locker_room_pre_match": return "Stadyum Soyunma Odasi (Otobus ile)"
		"street_encounter": return "Sokak Karsilasmasi"
	return loc
