class_name CareerPersistence
extends RefCounted

# Kariyer kayit, yukleme ve emeklilik arsiv (legacy) diske yazim motoru
static func export_career_legacy(gs: Variant) -> String:
	var title_rank: String = "Dunya Efsanesi" if (gs.career_trophies >= 3 or gs.career_total_goals >= 30) else (
		"Yildiz 10 Numara" if (gs.career_trophies >= 1 or gs.career_total_goals >= 12) else "Kasaba Emektari"
	)
	var legacy: Dictionary = {
		"schema_version": 1,
		"legacy_title": title_rank,
		"player_name": gs.player_name,
		"retired_age": gs.player_age,
		"position": gs.player_stats.get_position_code() if gs.player_stats != null else "CAM",
		"career_level": gs.career_level,
		"seasons_played": gs.season,
		"career_total_matches": gs.career_total_matches,
		"career_total_goals": gs.career_total_goals,
		"career_total_assists": gs.career_total_assists,
		"career_trophies": gs.career_trophies,
		"career_mvp_count": gs.career_mvp_count,
		"earned_trophies": gs.earned_trophies,
		"countries_played": gs.countries_played,
		"final_club": gs.current_club_name,
		"final_country": gs.current_country_code,
		"final_cash": gs.cash,
		"passive_weekly_income": gs.passive_weekly_income,
		"fan_reputation": roundi(gs.fan_reputation),
		"media_reputation": roundi(gs.media_reputation),
		"romance_status": String(gs.romance_status),
		"romance_partner": gs.romance_partner_name
	}
	var path: String = "user://career_legacy.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		var ok: bool = f.store_string(JSON.stringify(legacy, "\t"))
		f.flush()
		f.close()
		if ok:
			return ProjectSettings.globalize_path(path)
	return ""

static func save_to_disk(gs: Variant) -> void:
	if gs.suppress_disk_save:
		return
	var owned_str: Array[String] = []
	for oid in gs.owned_items:
		owned_str.append(String(oid))
	var stats_dict: Dictionary = {}
	if gs.player_stats != null:
		stats_dict = {
			"position": int(gs.player_stats.position),
			"speed": gs.player_stats.speed,
			"dribbling": gs.player_stats.dribbling,
			"passing": gs.player_stats.passing,
			"vision": gs.player_stats.vision,
			"positioning": gs.player_stats.positioning,
			"shooting": gs.player_stats.shooting,
			"curve": gs.player_stats.curve,
			"physical": gs.player_stats.physical,
			"stamina": gs.player_stats.stamina,
			"is_physical_anomaly": gs.player_stats.is_physical_anomaly
		}
	var payload: Dictionary = {
		"season": gs.season,
		"week": gs.week,
		"day_of_week": gs.day_of_week,
		"total_days": gs.total_days,
		"weeks_at_club": gs.weeks_at_club,
		"season_completed_pending": gs.season_completed_pending,
		"current_country_code": gs.current_country_code,
		"current_club_name": gs.current_club_name,
		"current_club_tier": gs.current_club_tier,
		"current_map_id": gs.current_map_id,
		"current_zone_id": String(gs.current_zone_id),
		"next_opponent_name": gs.next_opponent_name,
		"fixture_opponents": gs.fixture_opponents,
		"league_table": gs.league_table,
		"league_scorers": gs.league_scorers,
		"player_name": gs.player_name,
		"player_age": gs.player_age,
		"player_stats": stats_dict,
		"cash": gs.cash,
		"weekly_wage": gs.weekly_wage,
		"weekly_living_cost": gs.weekly_living_cost,
		"debt": gs.debt,
		"debt_due_week": gs.debt_due_week,
		"goal_bonus": gs.goal_bonus,
		"contract_seasons_left": gs.contract_seasons_left,
		"starter_guarantee": gs.starter_guarantee,
		"passive_weekly_income": gs.passive_weekly_income,
		"owned_items": owned_str,
		"equipped_boots": String(gs.equipped_boots),
		"current_stamina": gs.current_stamina,
		"max_stamina": gs.max_stamina,
		"stress": gs.stress,
		"match_sharpness": gs.match_sharpness,
		"emergency_starter_match": gs.emergency_starter_match,
		"nutrition_buff_next_day": gs.nutrition_buff_next_day,
		"tape_study_bonus_match": gs.tape_study_bonus_match,
		"late_night_penalty_match": gs.late_night_penalty_match,
		"spiral_trackers": gs.spiral_trackers.duplicate(true),
		"manager_trust": gs.manager_trust,
		"fan_reputation": gs.fan_reputation,
		"media_reputation": gs.media_reputation,
		"story_flags": gs.story_flags,
		"injured_days_left": gs.injured_days_left,
		"suspended_matches_left": gs.suspended_matches_left,
		"brushed_teeth_today": gs.brushed_teeth_today,
		"quest_state": QuestDirector.to_save_dict() if QuestDirector != null else {},
		"universe_state": UniverseDB.to_save_dict() if UniverseDB != null else {},
		"last_street_event_day": gs.last_street_event_day,
		"last_inner_voice_day": gs.last_inner_voice_day,
		"romance_partner_name": gs.romance_partner_name,
		"romance_status": String(gs.romance_status),
		"romance_states": gs.romance_states.duplicate(true),
		"career_level": gs.career_level,
		"career_xp": gs.career_xp,
		"free_stat_points": gs.free_stat_points,
		"skill_xp": gs.skill_xp.duplicate(true),
		"pending_bills": gs.pending_bills.duplicate(true),
		"active_side_job_id": String(gs.active_side_job_id),
		"side_job_spotted_day": gs.side_job_spotted_day,
		"side_job_spotted_venue": gs.side_job_spotted_venue,
		"unread_messages_count": gs.unread_messages_count,
		"career_total_goals": gs.career_total_goals,
		"career_total_assists": gs.career_total_assists,
		"career_total_matches": gs.career_total_matches,
		"career_trophies": gs.career_trophies,
		"season_mvp_count": gs.season_mvp_count,
		"career_mvp_count": gs.career_mvp_count,
		"earned_trophies": gs.earned_trophies,
		"last_season_awards_cache": gs.last_season_awards_cache,
		"pending_season_gala": gs.pending_season_gala,
		"last_match_echo": String(gs.last_match_echo),
		"echo_free_treat_used": gs.echo_free_treat_used,
		"echo_fan_encounter_done": gs.echo_fan_encounter_done,
		"scout_lunch_endorsement": gs.scout_lunch_endorsement,
		"active_training_clash": gs.active_training_clash.duplicate(true),
		"fake_sick_excuse_today": gs.fake_sick_excuse_today,
		"excuse_caught_today": gs.excuse_caught_today,
		"countries_played": gs.countries_played,
		"unlocked_achievements": gs.unlocked_achievements,
		"season_goals": gs.season_goals,
		"season_assists": gs.season_assists,
		"season_matches": gs.season_matches,
		"season_rating_sum": gs.season_rating_sum,
		"appearance": gs.player_appearance.to_dict() if gs.player_appearance != null else {}
	}
	SaveManager.save_career(payload)

static func load_from_disk(gs: Variant) -> bool:
	var data: Dictionary = SaveManager.load_career()
	if data.is_empty():
		return false

	gs.season = int(data.get("season", 1))
	gs.week = int(data.get("week", 1))
	gs.day_of_week = int(data.get("day_of_week", 3))
	gs.total_days = int(data.get("total_days", 1))
	gs.weeks_at_club = int(data.get("weeks_at_club", 1))
	gs.season_completed_pending = bool(data.get("season_completed_pending", false))
	gs.current_country_code = str(data.get("current_country_code", "TR"))
	gs.current_club_name = str(data.get("current_club_name", "Kasaba Spor"))
	gs.current_club_tier = str(data.get("current_club_tier", "town"))
	gs.current_map_id = str(data.get("current_map_id", "town_coastal"))
	if not gs.world_maps_meta.is_empty() and not gs.world_maps_meta.has(gs.current_map_id):
		gs.current_map_id = gs.pick_map_for_club(gs.current_country_code, gs.current_club_tier)
	gs.current_zone_id = &"residential"
	gs.next_opponent_name = str(data.get("next_opponent_name", "Anadolu FK"))
	gs.player_name = str(data.get("player_name", "Umut"))
	gs.player_age = int(data.get("player_age", 19))

	gs.cash = int(data.get("cash", 400))
	gs.weekly_wage = int(data.get("weekly_wage", 350))
	gs.weekly_living_cost = int(data.get("weekly_living_cost", 1150 if gs.current_club_tier == "city" else 280))
	gs.debt = int(data.get("debt", 0))
	gs.debt_due_week = int(data.get("debt_due_week", 0))
	gs.goal_bonus = int(data.get("goal_bonus", 250))
	gs.contract_seasons_left = int(data.get("contract_seasons_left", 1))
	gs.starter_guarantee = bool(data.get("starter_guarantee", false))
	gs.passive_weekly_income = int(data.get("passive_weekly_income", 0))
	gs.current_stamina = float(data.get("current_stamina", 100.0))
	gs.max_stamina = float(data.get("max_stamina", 100.0))
	gs.stress = clampf(float(data.get("stress", 28.0)), 0.0, 100.0)
	gs.match_sharpness = clampf(float(data.get("match_sharpness", 64.0)), 15.0, 100.0)
	gs.emergency_starter_match = bool(data.get("emergency_starter_match", false))
	gs.nutrition_buff_next_day = bool(data.get("nutrition_buff_next_day", false))
	gs.tape_study_bonus_match = bool(data.get("tape_study_bonus_match", false))
	gs.late_night_penalty_match = int(data.get("late_night_penalty_match", 0))

	var st_v: Variant = data.get("spiral_trackers", {})
	gs.spiral_trackers = {
		"gambling_losses_streak": 0,
		"late_nights_this_week": 0,
		"clean_discipline_weeks": 0,
		"debt_overdue_weeks": 0
	}
	if st_v is Dictionary:
		for sk in (st_v as Dictionary).keys():
			gs.spiral_trackers[str(sk)] = int((st_v as Dictionary)[sk])

	gs.manager_trust = float(data.get("manager_trust", 41.0))
	gs.fan_reputation = float(data.get("fan_reputation", 45.0))
	gs.media_reputation = float(data.get("media_reputation", 50.0))
	gs.romance_partner_name = str(data.get("romance_partner_name", ""))
	gs.romance_status = StringName(str(data.get("romance_status", "none")))
	gs.romance_states.clear()
	var rs_v: Variant = data.get("romance_states", {})
	if rs_v is Dictionary:
		gs.romance_states = (rs_v as Dictionary).duplicate(true)
	gs._ensure_romance_states()

	gs.career_level = int(data.get("career_level", 1))
	gs.career_xp = int(data.get("career_xp", 0))
	gs.free_stat_points = int(data.get("free_stat_points", 0))
	gs.skill_xp.clear()
	var sx_v: Variant = data.get("skill_xp", {})
	if sx_v is Dictionary:
		for sk_k in (sx_v as Dictionary).keys():
			gs.skill_xp[str(sk_k)] = float((sx_v as Dictionary)[sk_k])

	gs.career_total_goals = int(data.get("career_total_goals", 0))
	gs.career_total_assists = int(data.get("career_total_assists", 0))
	gs.career_total_matches = int(data.get("career_total_matches", 0))
	gs.career_trophies = int(data.get("career_trophies", 0))
	gs.season_mvp_count = int(data.get("season_mvp_count", 0))
	gs.career_mvp_count = int(data.get("career_mvp_count", 0))
	gs.pending_season_gala = bool(data.get("pending_season_gala", false))
	gs.last_match_echo = StringName(str(data.get("last_match_echo", "")))
	gs.echo_free_treat_used = bool(data.get("echo_free_treat_used", false))
	gs.echo_fan_encounter_done = bool(data.get("echo_fan_encounter_done", false))
	gs.scout_lunch_endorsement = bool(data.get("scout_lunch_endorsement", false))
	gs.fake_sick_excuse_today = bool(data.get("fake_sick_excuse_today", false))
	gs.excuse_caught_today = bool(data.get("excuse_caught_today", false))

	gs.active_training_clash.clear()
	var atc_v: Variant = data.get("active_training_clash", {})
	if atc_v is Dictionary:
		gs.active_training_clash = (atc_v as Dictionary).duplicate(true)

	gs.earned_trophies.clear()
	var et_v: Variant = data.get("earned_trophies", [])
	if et_v is Array:
		for et_item in (et_v as Array):
			if et_item is Dictionary:
				gs.earned_trophies.append((et_item as Dictionary).duplicate(true))

	gs.last_season_awards_cache.clear()
	var lsa_v: Variant = data.get("last_season_awards_cache", {})
	if lsa_v is Dictionary:
		gs.last_season_awards_cache = (lsa_v as Dictionary).duplicate(true)

	gs.league_scorers.clear()
	var ls_v: Variant = data.get("league_scorers", [])
	if ls_v is Array:
		for ls_item in (ls_v as Array):
			if ls_item is Dictionary:
				gs.league_scorers.append((ls_item as Dictionary).duplicate(true))

	var cp: Variant = data.get("countries_played", ["TR"])
	gs.countries_played.clear()
	if cp is Array:
		for c_code in (cp as Array):
			gs.countries_played.append(str(c_code))
	if gs.countries_played.is_empty():
		gs.countries_played.append(gs.current_country_code)

	var ua: Variant = data.get("unlocked_achievements", [])
	gs.unlocked_achievements.clear()
	if ua is Array:
		for aid in (ua as Array):
			gs.unlocked_achievements.append(str(aid))

	gs.season_goals = int(data.get("season_goals", 0))
	gs.season_assists = int(data.get("season_assists", 0))
	gs.season_matches = int(data.get("season_matches", 0))
	gs.season_rating_sum = float(data.get("season_rating_sum", 0.0))

	gs.owned_items.clear()
	for oid in data.get("owned_items", []):
		gs.owned_items.append(StringName(str(oid)))
	gs.equipped_boots = StringName(str(data.get("equipped_boots", "")))
	if gs.equipped_boots != &"" and not (gs.equipped_boots in gs.owned_items):
		gs.equipped_boots = &""
	if gs.equipped_boots == &"":
		for bid in gs.BOOT_IDS:
			if bid in gs.owned_items:
				gs.equipped_boots = bid

	gs.story_flags.clear()
	var sf: Variant = data.get("story_flags", {})
	if sf is Dictionary:
		for k in (sf as Dictionary).keys():
			gs.story_flags[str(k)] = bool((sf as Dictionary)[k])

	gs.last_street_event_day = int(data.get("last_street_event_day", -10))
	gs.last_inner_voice_day = int(data.get("last_inner_voice_day", -10))
	gs.injured_days_left = int(data.get("injured_days_left", 0))
	gs.suspended_matches_left = int(data.get("suspended_matches_left", 0))
	gs.brushed_teeth_today = bool(data.get("brushed_teeth_today", false))
	gs.match_played_today = false
	gs.pending_halisaha_return.clear()
	gs.active_status_effects.clear()
	if gs.injured_days_left > 0:
		gs.add_status(&"Injured")
	if gs.suspended_matches_left > 0:
		gs.add_status(&"Suspended")
	var qs_v: Variant = data.get("quest_state", {})
	if qs_v is Dictionary and not (qs_v as Dictionary).is_empty() and QuestDirector != null:
		QuestDirector.from_save_dict(qs_v as Dictionary)

	var sd: Variant = data.get("player_stats", {})
	if sd is Dictionary and not (sd as Dictionary).is_empty():
		var d: Dictionary = sd as Dictionary
		gs.player_stats = FootballerStats.create_preset(
			int(d.get("speed", 74)),
			int(d.get("dribbling", 78)),
			int(d.get("passing", 76)),
			int(d.get("vision", 78)),
			int(d.get("positioning", 72)),
			int(d.get("shooting", 76)),
			int(d.get("curve", 80)),
			50, 48, 66,
			int(d.get("position", 0)) as FootballerStats.Position,
			int(d.get("physical", 64)),
			int(d.get("stamina", 74))
		)
		gs.player_stats.is_physical_anomaly = bool(d.get("is_physical_anomaly", false))

	var app_d: Variant = data.get("appearance", {})
	if app_d is Dictionary and not (app_d as Dictionary).is_empty():
		gs.player_appearance = CharacterAppearance.from_dict(app_d as Dictionary)
	gs._sync_player_boot_appearance()

	var lt: Variant = data.get("league_table", [])
	if lt is Array and not (lt as Array).is_empty():
		gs.league_table.clear()
		for row in (lt as Array):
			if row is Dictionary:
				gs.league_table.append(row as Dictionary)
	else:
		gs._init_league_table()
	if gs.league_scorers.is_empty() and gs.league_table.size() >= 2:
		gs._init_league_scorers()

	var fx: Variant = data.get("fixture_opponents", [])
	gs.fixture_opponents.clear()
	if fx is Array:
		for opp in (fx as Array):
			gs.fixture_opponents.append(str(opp))
	if gs.fixture_opponents.size() < gs.SEASON_WEEKS and gs.league_table.size() >= 2:
		while gs.league_table.size() < gs.LEAGUE_OPPONENT_COUNT + 1:
			gs.league_table.append({
				"name": NameGenerator.generate_club_name(gs.current_country_code),
				"played": 0,
				"pts": 0,
				"gd": 0,
				"is_player_club": false
			})
		gs._build_double_round_robin_fixtures()
		if gs.season_matches < gs.fixture_opponents.size():
			gs.next_opponent_name = gs.fixture_opponents[gs.season_matches]
	gs.pending_post_match_return.clear()

	var us_v: Variant = data.get("universe_state", {})
	var restored_cast: bool = false
	if us_v is Dictionary and not (us_v as Dictionary).is_empty() and UniverseDB != null:
		restored_cast = UniverseDB.from_save_dict(us_v as Dictionary, gs.current_country_code)
	if not restored_cast:
		UniverseDB.generate_town_cast_for_country(gs.current_country_code)
	gs._init_starter_pc_feeds()
	UniverseDB.sync_cast_dossier_message()
	gs.unread_messages_count = int(data.get("unread_messages_count", 0))
	gs.active_side_job_id = StringName(str(data.get("active_side_job_id", "")))
	gs.side_job_spotted_day = int(data.get("side_job_spotted_day", -10))
	gs.side_job_spotted_venue = str(data.get("side_job_spotted_venue", ""))
	gs.last_pass_out_location = &"street"
	gs.last_rescuer_id = &""
	gs.last_rescuer_name = ""
	gs.pending_rescuer_reaction = false

	var pb_v: Variant = data.get("pending_bills", [])
	gs.pending_bills.clear()
	if pb_v is Array and not (pb_v as Array).is_empty():
		for b_item in (pb_v as Array):
			if b_item is Dictionary:
				gs.pending_bills.append((b_item as Dictionary).duplicate(true))
	else:
		gs._generate_weekly_bills(false)

	gs.trained_today = false
	gs.extra_shoot_done_today = false
	gs.cooked_meal_today = false
	gs.studied_tape_today = false
	gs.worked_side_job_today = false
	gs.current_time_minutes = gs.WAKE_UP_MINUTES
	gs._clock_accum = 0.0
	gs._pass_out_triggered = false
	gs.pending_town_spawn = &"home"
	gs.player_resources_changed.emit()
	return true
