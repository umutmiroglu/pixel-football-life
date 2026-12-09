class_name CareerSeasonEngine
extends RefCounted

# Lig tablosu, fikstur, gol kralligi, kacirilan mac simulasyonu, MVP ve sezon sonu odul motoru
static func init_league_table(gs: Variant) -> void:
	gs.league_table.clear()
	gs.fixture_opponents.clear()
	gs.league_table.append({ "name": gs.current_club_name, "played": 0, "pts": 0, "gd": 0, "is_player_club": true })
	for _i in gs.LEAGUE_OPPONENT_COUNT:
		var opp_club: String = NameGenerator.generate_club_name(gs.current_country_code)
		gs.league_table.append({
			"name": opp_club,
			"played": 0,
			"pts": 0,
			"gd": 0,
			"is_player_club": false
		})
	build_double_round_robin_fixtures(gs)
	init_league_scorers(gs)

static func init_league_scorers(gs: Variant) -> void:
	gs.league_scorers.clear()
	for row in gs.league_table:
		if bool(row.get("is_player_club", false)):
			continue
		var c_name: String = str(row.get("name", "Rakip FK"))
		gs.league_scorers.append({
			"name": NameGenerator.generate_male_name(gs.current_country_code, true),
			"club": c_name,
			"goals": 0,
			"rating_sum": 0.0,
			"matches": 0,
			"mvps": 0
		})

static func advance_league_scorers_week(gs: Variant, played_opp: String, away_g: int) -> void:
	if gs.league_scorers.is_empty():
		init_league_scorers(gs)
	for sc in gs.league_scorers:
		var club_n: String = str(sc.get("club", ""))
		var g_add: int = 0
		var r_val: float = randf_range(6.1, 7.6)
		if club_n == played_opp:
			if away_g >= 2 and randf() < 0.72:
				g_add = 2 if (away_g >= 3 and randf() < 0.35) else 1
				r_val = clampf(6.8 + float(g_add) * 0.65, 6.4, 8.8)
			elif away_g == 1 and randf() < 0.58:
				g_add = 1
				r_val = randf_range(6.9, 7.9)
		else:
			var roll: float = randf()
			if roll < 0.10:
				g_add = 2
				r_val = randf_range(7.7, 8.6)
			elif roll < 0.42:
				g_add = 1
				r_val = randf_range(6.9, 7.8)
		sc["goals"] = int(sc.get("goals", 0)) + g_add
		sc["matches"] = int(sc.get("matches", 0)) + 1
		sc["rating_sum"] = float(sc.get("rating_sum", 0.0)) + r_val
		if r_val >= 7.85:
			sc["mvps"] = int(sc.get("mvps", 0)) + 1

static func get_top_scorers_table(gs: Variant) -> Array[Dictionary]:
	if gs.league_scorers.is_empty():
		init_league_scorers(gs)
	var rows: Array[Dictionary] = []
	rows.append({
		"name": gs.player_name,
		"club": gs.current_club_name,
		"goals": gs.season_goals,
		"rating_avg": gs.get_season_average_rating(),
		"mvps": gs.season_mvp_count,
		"is_player": true
	})
	for sc in gs.league_scorers:
		var m_cnt: int = maxi(int(sc.get("matches", 0)), 1)
		rows.append({
			"name": str(sc.get("name", "Forvet")),
			"club": str(sc.get("club", "")),
			"goals": int(sc.get("goals", 0)),
			"rating_avg": float(sc.get("rating_sum", 6.5 * float(m_cnt))) / float(m_cnt),
			"mvps": int(sc.get("mvps", 0)),
			"is_player": false
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["goals"]) != int(b["goals"]):
			return int(a["goals"]) > int(b["goals"])
		return float(a["rating_avg"]) > float(b["rating_avg"])
	)
	return rows

static func build_double_round_robin_fixtures(gs: Variant) -> void:
	gs.fixture_opponents.clear()
	var clubs: Array[String] = []
	for row in gs.league_table:
		if not bool(row.get("is_player_club", false)):
			clubs.append(str(row.get("name", "")))
	if clubs.is_empty():
		gs.next_opponent_name = "Anadolu FK"
		return
	var first_half: Array[String] = clubs.duplicate()
	first_half.shuffle()
	var second_half: Array[String] = clubs.duplicate()
	second_half.shuffle()
	if second_half.size() >= 2 and second_half[0] == first_half[first_half.size() - 1]:
		var swapped: String = second_half[0]
		second_half[0] = second_half[1]
		second_half[1] = swapped
	for opp in first_half:
		gs.fixture_opponents.append(opp)
	for opp in second_half:
		gs.fixture_opponents.append(opp)
	gs.next_opponent_name = gs.fixture_opponents[0] if not gs.fixture_opponents.is_empty() else "Anadolu FK"

static func get_club_crest_info(gs: Variant, club_name: String) -> Dictionary:
	var palette: Array[Color] = [
		Color(0.20, 0.56, 0.96, 1.0),
		Color(0.90, 0.24, 0.26, 1.0),
		Color(0.96, 0.78, 0.20, 1.0),
		Color(0.22, 0.76, 0.40, 1.0),
		Color(0.68, 0.34, 0.90, 1.0),
		Color(0.96, 0.48, 0.18, 1.0),
		Color(0.20, 0.80, 0.86, 1.0),
		Color(0.76, 0.20, 0.44, 1.0)
	]
	var h: int = absi(club_name.hash())
	var crest_idx: int = (h % 6) + 1
	var col: Color = palette[(h / 7) % palette.size()]
	if club_name == gs.current_club_name and gs.player_appearance != null:
		col = gs.player_appearance.primary_color
	return {
		"path": "res://assets/sprites/ui/crests/crest_%02d.png" % crest_idx,
		"color": col
	}

# Sakatlik veya kadro disi nedeniyle tribunden izlenen macin tek kaynakli simulasyonu
static func simulate_missed_match(gs: Variant, reason: StringName) -> String:
	var played_opp: String = gs.next_opponent_name
	var home_g: int = randi_range(0, 3)
	var away_g: int = randi_range(0, 3)
	gs.season_matches += 1
	gs.match_played_today = true
	if reason == &"suspended":
		gs.suspended_matches_left = maxi(gs.suspended_matches_left - 1, 0)
		if gs.suspended_matches_left == 0:
			gs.clear_status(&"Suspended")
	gs.advance_time_minutes(180)

	var pts_earned: int = 3 if home_g > away_g else (1 if home_g == away_g else 0)
	var opp_pts: int = 0 if home_g > away_g else (1 if home_g == away_g else 3)
	for entry in gs.league_table:
		entry["played"] = int(entry["played"]) + 1
		if bool(entry.get("is_player_club", false)):
			entry["pts"] = int(entry["pts"]) + pts_earned
			entry["gd"] = int(entry["gd"]) + (home_g - away_g)
		elif str(entry.get("name", "")) == played_opp:
			entry["pts"] = int(entry["pts"]) + opp_pts
			entry["gd"] = int(entry["gd"]) + (away_g - home_g)
		else:
			var r_pts: int = [0, 1, 3][randi() % 3]
			entry["pts"] = int(entry["pts"]) + r_pts
			entry["gd"] = int(entry["gd"]) + randi_range(-2, 2)

	gs.league_table.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		return int(a["gd"]) > int(b["gd"])
	)

	advance_league_scorers_week(gs, played_opp, away_g)
	if reason == &"suspended":
		gs.add_pc_news(
			"KADRO DISI: %s Tribunde Oturdu (%s %d - %d %s)" % [gs.player_name, gs.current_club_name, home_g, away_g, played_opp],
			"Disiplin cezasi nedeniyle kadro disi birakilan %s maci tribunden takip etti. Skor: %d-%d." % [gs.player_name, home_g, away_g]
		)
		gs.last_match_summary = "Kadro Disi (Tribun): %s %d - %d %s" % [gs.current_club_name, home_g, away_g, played_opp]
	else:
		gs.add_pc_news(
			"SAKAT RAPORU: %s Maci Tribunden Izledi (%s %d - %d %s)" % [gs.player_name, gs.current_club_name, home_g, away_g, played_opp],
			"%s sakatligi nedeniyle (%d gun kaldi) forma giyemedi. Takim sahadan %d-%d ile ayrildi." % [gs.player_name, gs.injured_days_left, home_g, away_g]
		)
		gs.last_match_summary = "Tribunden Izledin (Sakat): %s %d - %d %s" % [gs.current_club_name, home_g, away_g, played_opp]

	if gs.season_matches >= gs.SEASON_WEEKS:
		gs.season_completed_pending = true
		evaluate_season_awards(gs)
	elif not gs.fixture_opponents.is_empty():
		gs.next_opponent_name = gs.fixture_opponents[gs.season_matches % gs.fixture_opponents.size()]

	gs.player_resources_changed.emit()
	gs.save_to_disk()
	return gs.last_match_summary

static func evaluate_match_mvp(
	gs: Variant,
	home_g: int,
	away_g: int,
	player_rating: float,
	user_goals: int,
	user_assists: int,
	opponent_name: String
) -> Dictionary:
	var mate_goals: int = maxi(home_g - user_goals, 0)
	var mate_npc: NPCProfile = UniverseDB.find_npc_by_id(&"mate_striker") if mate_goals > 0 else UniverseDB.find_npc_by_id(&"capt_main")
	var mate_name: String = (mate_npc.full_name.split(" (")[0]) if mate_npc != null else "Takim Kaptani"
	var mate_rating: float = clampf(6.35 + float(mate_goals) * 0.72 + (0.35 if home_g > away_g else 0.0) + randf_range(-0.18, 0.28), 6.0, 9.2)

	var opp_star_name: String = opponent_name + " #9"
	for sc in gs.league_scorers:
		if str(sc.get("club", "")) == opponent_name:
			opp_star_name = str(sc.get("name", opp_star_name))
			break
	var opp_rating: float = clampf(6.25 + float(away_g) * 0.68 + (0.48 if away_g > home_g else 0.0) + randf_range(-0.15, 0.28), 6.0, 9.4)

	var player_mvp_score: float = player_rating + float(user_goals) * 0.14 + float(user_assists) * 0.09
	var best_rival_name: String = mate_name
	var best_rival_club: String = gs.current_club_name
	var best_rival_rating: float = mate_rating
	if opp_rating > mate_rating:
		best_rival_name = opp_star_name
		best_rival_club = opponent_name
		best_rival_rating = opp_rating

	var player_won_mvp: bool = (player_rating >= 6.8 and player_mvp_score >= best_rival_rating)
	var mvp_base_cash: int = 350 if gs.current_club_tier == "city" else 150
	var mvp_bonus: int = mvp_base_cash if player_won_mvp else 0
	if player_won_mvp:
		gs.season_mvp_count += 1
		gs.career_mvp_count += 1
		gs.cash += mvp_bonus
		gs.fan_reputation = clampf(gs.fan_reputation + 3.0, 0.0, 100.0)
		gs.media_reputation = clampf(gs.media_reputation + 3.0, 0.0, 100.0)
		gs.add_pc_social("@LigMVP", "#MacinAdami", "MACIN ADAMI: %s (%.1f)! %s %d-%d %s macina damgasini vurdu (+%d TL MVP Primi)!" % [
			gs.player_name, player_rating, gs.current_club_name, home_g, away_g, opponent_name, mvp_bonus
		])

	return {
		"is_player_mvp": player_won_mvp,
		"mvp_name": gs.player_name if player_won_mvp else best_rival_name,
		"mvp_club": gs.current_club_name if player_won_mvp else best_rival_club,
		"mvp_rating": player_rating if player_won_mvp else snappedf(best_rival_rating, 0.1),
		"mvp_bonus": mvp_bonus
	}

static func evaluate_season_awards(gs: Variant) -> Dictionary:
	if not gs.last_season_awards_cache.is_empty() and int(gs.last_season_awards_cache.get("season", -1)) == gs.season:
		return gs.last_season_awards_cache

	var rank: int = gs.get_player_league_rank()
	var avg_rating: float = gs.get_season_average_rating()
	var scorers: Array[Dictionary] = get_top_scorers_table(gs)
	var top_scorer_row: Dictionary = scorers[0] if not scorers.is_empty() else { "name": gs.player_name, "club": gs.current_club_name, "goals": gs.season_goals, "is_player": true }
	var max_rival_goals: int = 0
	for sc in gs.league_scorers:
		max_rival_goals = maxi(max_rival_goals, int(sc.get("goals", 0)))

	var won_awards: Array[Dictionary] = []
	var total_prize: int = 0

	if rank == 1:
		total_prize += 2000
		won_awards.append({
			"id": "trophy_gold",
			"title": "Lig Sampiyonlugu Kupasi",
			"subtitle": "1. Sira — %s" % gs.current_club_name,
			"prize": 2000,
			"sprite": "res://assets/sprites/props/story/trophy_gold.png"
		})
	elif rank == 2:
		total_prize += 1200
		won_awards.append({
			"id": "trophy_silver",
			"title": "Lig Ikinciligi Kupasi",
			"subtitle": "2. Sira — %s" % gs.current_club_name,
			"prize": 1200,
			"sprite": "res://assets/sprites/props/story/trophy_silver.png"
		})
	elif rank == 3:
		total_prize += 800
		won_awards.append({
			"id": "trophy_bronze",
			"title": "Lig Ucunculugu Kupasi",
			"subtitle": "3. Sira — %s" % gs.current_club_name,
			"prize": 800,
			"sprite": "res://assets/sprites/props/story/trophy_bronze.png"
		})
	else:
		total_prize += 400

	var won_top_scorer: bool = (gs.season_goals >= 5 and gs.season_goals >= max_rival_goals)
	if won_top_scorer:
		total_prize += 750
		won_awards.append({
			"id": "trophy_golden_ball",
			"title": "Altin Top — Gol Krali",
			"subtitle": "%d Gol ile Ligin Zirvesi!" % gs.season_goals,
			"prize": 750,
			"sprite": "res://assets/sprites/props/story/trophy_golden_ball.png"
		})

	var won_season_star: bool = (avg_rating >= 7.4 and gs.season_mvp_count >= 4)
	if won_season_star:
		total_prize += 750
		won_awards.append({
			"id": "trophy_star",
			"title": "Sezonun Yildizi (MVP)",
			"subtitle": "%.1f Ort. Puan | %d Macin Adami" % [avg_rating, gs.season_mvp_count],
			"prize": 750,
			"sprite": "res://assets/sprites/props/story/trophy_star.png"
		})

	gs.modify_cash(total_prize)
	for aw in won_awards:
		gs.career_trophies += 1
		gs.earned_trophies.append({
			"id": str(aw["id"]),
			"title": str(aw["title"]),
			"season": gs.season,
			"club": gs.current_club_name,
			"country": gs.current_country_code,
			"tier": gs.current_club_tier
		})

	if rank == 1:
		gs.add_career_xp(65)
		gs.unlock_achievement("club_champion")
		gs.fan_reputation = clampf(gs.fan_reputation + 15.0, 0.0, 100.0)
		gs.media_reputation = clampf(gs.media_reputation + 12.0, 0.0, 100.0)
	elif not won_awards.is_empty():
		gs.add_career_xp(35)
		gs.fan_reputation = clampf(gs.fan_reputation + 8.0, 0.0, 100.0)
		gs.media_reputation = clampf(gs.media_reputation + 7.0, 0.0, 100.0)

	if won_top_scorer or won_season_star:
		gs.fan_reputation = clampf(gs.fan_reputation + 8.0, 0.0, 100.0)
		gs.media_reputation = clampf(gs.media_reputation + 10.0, 0.0, 100.0)

	if gs.career_trophies >= 3 or gs.career_total_goals >= 25:
		gs.unlock_achievement("world_legend")

	var award_names := PackedStringArray()
	for aw2 in won_awards:
		award_names.append(str(aw2["title"]))
	var news_head: String = ("SAMPIYON %s! (SEZON %d)" % [gs.current_club_name, gs.season]) if rank == 1 else (
		"SEZON %d ODUL GECESI: %s (%d Kupa!)" % [gs.season, gs.player_name, won_awards.size()] if not won_awards.is_empty() else "SEZON %d TAMAMLANDI (%s — %d. Sira)" % [gs.season, gs.current_club_name, rank]
	)
	var news_body: String = "%s sezonu %d Gol, %d Asist, %.1f Ort. Puan ve %d MVP ile bitirdi. Oduller: %s | Toplam Prim: +%d TL" % [
		gs.player_name, gs.season_goals, gs.season_assists, avg_rating, gs.season_mvp_count,
		(", ".join(award_names) if not award_names.is_empty() else "Yok"), total_prize
	]
	gs.add_pc_news(news_head, news_body)

	var should_gala: bool = (gs.current_club_tier == "city") or (rank <= 3) or (not won_awards.is_empty())
	gs.pending_season_gala = should_gala

	gs.last_season_awards_cache = {
		"season": gs.season,
		"rank": rank,
		"avg_rating": avg_rating,
		"goals": gs.season_goals,
		"assists": gs.season_assists,
		"mvps": gs.season_mvp_count,
		"total_prize": total_prize,
		"won_awards": won_awards,
		"top_scorer_name": str(top_scorer_row.get("name", gs.player_name)),
		"top_scorer_club": str(top_scorer_row.get("club", gs.current_club_name)),
		"top_scorer_goals": int(top_scorer_row.get("goals", gs.season_goals)),
		"won_top_scorer": won_top_scorer,
		"won_season_star": won_season_star,
		"tier": gs.current_club_tier,
		"should_play_gala": should_gala
	}
	gs.save_to_disk()
	return gs.last_season_awards_cache

static func get_trophy_counts(gs: Variant) -> Dictionary:
	var counts: Dictionary = {
		"trophy_gold": 0,
		"trophy_silver": 0,
		"trophy_bronze": 0,
		"trophy_golden_ball": 0,
		"trophy_star": 0
	}
	for t in gs.earned_trophies:
		var tid: String = str(t.get("id", ""))
		if counts.has(tid):
			counts[tid] = int(counts[tid]) + 1
	return counts

static func get_recent_season_performance_tier(gs: Variant) -> Dictionary:
	var rank: int = gs.get_player_league_rank()
	var avg_r: float = gs.get_season_average_rating()
	var season_trophies: int = 0
	if not gs.last_season_awards_cache.is_empty():
		season_trophies = (gs.last_season_awards_cache.get("won_awards", []) as Array).size()
	var qualified_for_city: bool = (
		gs.current_club_tier == "city"
		or season_trophies >= 1
		or rank <= 3
		or avg_r >= 7.1
		or gs.season_goals >= 7
		or gs.season_mvp_count >= 3
		or gs.career_trophies >= 1
		or gs.scout_lunch_endorsement
	)
	var leverage_mult: float = 1.0 + float(season_trophies) * 0.14 + float(mini(gs.career_trophies, 5)) * 0.04 + float(mini(gs.season_mvp_count, 6)) * 0.025 + (0.12 if gs.scout_lunch_endorsement else 0.0)
	if rank == 1:
		leverage_mult += 0.10
	elif rank >= 7 and season_trophies == 0 and avg_r < 6.4:
		leverage_mult -= 0.12
	return {
		"qualified_for_city": qualified_for_city,
		"leverage_mult": clampf(leverage_mult, 0.85, 1.75),
		"season_trophies": season_trophies,
		"rank": rank,
		"avg_rating": avg_r
	}
