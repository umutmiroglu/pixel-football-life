extends Node

signal day_advanced(total_day: int, week: int, day_of_week: int)
signal time_changed(minutes_from_midnight: int)
signal passed_out_at_night()
signal player_resources_changed()
signal pc_inbox_updated()
signal status_effects_changed()

const SEASON_WEEKS: int = 18
const LEAGUE_OPPONENT_COUNT: int = 9
const WAKE_UP_MINUTES: int = 8 * 60     # 08:00
const PASS_OUT_MINUTES: int = 26 * 60   # 02:00 (ertesi gece)
const SECONDS_PER_TEN_MINUTES: float = 2.0 # 2 saniye = 10 oyun dakikası!
const DAY_NAMES: PackedStringArray = [
	"", "Pazartesi", "Sali", "Carsamba", "Persembe", "Cuma", "Cumartesi", "Pazar"
]
const BOOT_IDS: Array[StringName] = [&"boots_power", &"boots_curve", &"boots_carbon"]
const ACHIEVEMENTS: Array[Dictionary] = [
	{ "id": "first_goal", "title": "Ilk Gol", "desc": "Kariyerindeki ilk resmi golunu at." },
	{ "id": "hat_trick", "title": "Hat-Trick!", "desc": "Tek macta 3 veya daha fazla gol at." },
	{ "id": "foreign_transfer", "title": "Yurt Disi", "desc": "Baska bir ulkenin ligine transfer ol." },
	{ "id": "club_champion", "title": "Sampiyon", "desc": "Sezonu lider bitirip kupa kaldir." },
	{ "id": "star_level5", "title": "Yildiz Sv.5", "desc": "Kariyer Seviye 5'e ulas." },
	{ "id": "world_legend", "title": "Efsane", "desc": "25 kariyer golune veya 3 kupaya ulas." }
]

# Kariyer ve Takvim
var season: int = 1
var week: int = 1
var day_of_week: int = 3 # Çarşamba (Serbest Gün)
var total_days: int = 1
var weeks_at_club: int = 1
var current_time_minutes: int = WAKE_UP_MINUTES
var _clock_accum: float = 0.0
var _pass_out_triggered: bool = false
var trained_today: bool = false
var extra_shoot_done_today: bool = false
var interviewed_today: bool = false
var played_console_today: bool = false
var petted_animal_today: bool = false
var showered_today: bool = false
var brushed_teeth_today: bool = false
var read_cafe_mag_today: bool = false
var cooked_meal_today: bool = false
var watched_tv_today: bool = false
var hospital_treated_today: bool = false
var halisaha_played_today: bool = false
var club_danced_today: bool = false
var landlord_knocked_today: bool = false
var studied_tape_today: bool = false
var worked_side_job_today: bool = false
var cozy_coffee_today: bool = false
var club_entry_paid_today: bool = false
var fake_sick_excuse_today: bool = false
var excuse_caught_today: bool = false
var active_training_clash: Dictionary = {}
var last_match_echo: StringName = &"" # &"", &"mvp_hero", &"big_win", &"tough_loss"
var echo_free_treat_used: bool = false
var echo_fan_encounter_done: bool = false
var scout_lunch_endorsement: bool = false
var last_street_event_day: int = -10
var last_inner_voice_day: int = -10
var last_quest_started_day: int = -10
var season_completed_pending: bool = false
var current_interior_id: StringName = &"home"
var active_friend_home_npc_id: StringName = &"mate_nightlife"
var training_deck_mode: StringName = &"team"

# Faz 6: Romantizm, Transfer Draması & Medya Krizleri
var romance_partner_name: String = ""
var romance_status: StringName = &"none" # none, dating, moved_together, long_distance, broken_up
var romance_states: Dictionary = {} # partner_id -> { introduced, stage, trust, jealousy, dates_count, last_contact_day }
var pending_romance_transfer_drama: bool = false
var pending_crisis_tag: String = ""
var world_archetypes: Dictionary = {}
var world_maps_meta: Dictionary = {}

# Ülke & Kulüp Kimliği (Transfer olunca ülke kodu + harita arketipi değişir!)
var current_country_code: String = "TR"
var current_club_name: String = "Kasaba Spor"
var current_club_tier: String = "town" # "town" | "city"
var current_map_id: String = "town_coastal"
var current_zone_id: StringName = &"residential"
var next_opponent_name: String = "Anadolu FK"
var fixture_opponents: Array[String] = []

# Oyuncu Profili & Sözleşme
var player_name: String = "Umut"
var player_age: int = 19
var player_stats: FootballerStats = null
var player_appearance: CharacterAppearance = null
var current_stamina: float = 100.0
var max_stamina: float = 100.0
var town_sprint_energy: float = 100.0
var cash: int = 400
var weekly_wage: int = 350
var weekly_living_cost: int = 280
var debt: int = 0
var debt_due_week: int = 0
var goal_bonus: int = 140
var contract_seasons_left: int = 1
var starter_guarantee: bool = false
var passive_weekly_income: int = 0
var owned_items: Array[StringName] = []
var equipped_boots: StringName = &""

# Core Loop 5. Kaynaklar, Disiplin & Kadro Rolu
var stress: float = 28.0
var match_sharpness: float = 64.0
var emergency_starter_match: bool = false
var nutrition_buff_next_day: bool = false
var tape_study_bonus_match: bool = false
var late_night_penalty_match: int = 0
var spiral_trackers: Dictionary = {
	"gambling_losses_streak": 0,
	"late_nights_this_week": 0,
	"clean_discipline_weeks": 0,
	"debt_overdue_weeks": 0
}

# İtibarlar & Hoca Tarzı
var manager_style: int = MatchEvaluator.ManagerStyle.TIKI_TAKA
var manager_trust: float = 41.0
var fan_reputation: float = 45.0
var media_reputation: float = 50.0
var locker_room_morale: float = 65.0

# Durum Etkileri & Maç Modifiyerleri
var active_status_effects: Array[StringName] = []
var story_flags: Dictionary[String, bool] = {}
var pending_match_modifiers: Dictionary = {}
var injured_days_left: int = 0
var suspended_matches_left: int = 0
var match_played_today: bool = false
var pending_halisaha_return: Dictionary = {}
var pending_post_match_return: Dictionary = {}
var pending_interior_transfer: StringName = &""
var pending_zone_transfer: StringName = &""

# Evdeki PC Hub'ı Verileri
var pc_messages: Array[Dictionary] = []
var pc_news: Array[Dictionary] = []
var pc_social_posts: Array[Dictionary] = []
var unread_messages_count: int = 0
var pending_bills: Array[Dictionary] = []
var active_side_job_id: StringName = &"" # &"", &"cafe_barista", &"shop_stock", &"harbor_crates"
var side_job_spotted_day: int = -10
var side_job_spotted_venue: String = ""
var last_pass_out_location: StringName = &"street"
var last_rescuer_id: StringName = &""
var last_rescuer_name: String = ""
var pending_rescuer_reaction: bool = false
var league_table: Array[Dictionary] = []
var league_scorers: Array[Dictionary] = []
var shop_catalog: Array[Dictionary] = []

# Kariyer İstatistikleri & RPG Seviye Sistemi
var career_level: int = 1
var career_xp: int = 0
var free_stat_points: int = 0
var skill_xp: Dictionary = {} # Skyrim-tarzi kullanim ustaligi XP barlari (stat_key -> float)
var active_match_tactic: StringName = &"balanced" # balanced, high_press, counter, possession, park_bus
var career_total_goals: int = 0
var career_total_assists: int = 0
var career_total_matches: int = 0
var career_trophies: int = 0
var season_mvp_count: int = 0
var career_mvp_count: int = 0
var earned_trophies: Array[Dictionary] = []
var last_match_report: Dictionary = {}
var last_season_awards_cache: Dictionary = {}
var pending_season_gala: bool = false
var suppress_disk_save: bool = false
var countries_played: Array[String] = ["TR"]
var unlocked_achievements: Array[String] = []

var season_goals: int = 0
var season_assists: int = 0
var season_matches: int = 0
var season_rating_sum: float = 0.0
var last_match_summary: String = ""

var pending_town_spawn: StringName = &"home"

func _ready() -> void:
	_register_gamepad_bindings()
	_load_shop_catalog()
	_load_world_archetypes()
	_init_new_career_defaults("", FootballerStats.Position.CAM)

func _register_gamepad_bindings() -> void:
	# Tüm gamepad tuş ve analog eksenlerini InputMap'e güvenli biçimde ekle (Fare+Klavye ile birebir çalışır!)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_btn("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_btn("move_up", JOY_BUTTON_DPAD_UP)
	_add_joy_btn("move_down", JOY_BUTTON_DPAD_DOWN)

	_add_joy_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_add_joy_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_add_joy_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_add_joy_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)

	_add_joy_btn("shoot", JOY_BUTTON_X)
	_add_joy_axis("shoot", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_btn("pass_direct", JOY_BUTTON_A)
	_add_joy_btn("pass_through", JOY_BUTTON_Y)
	_add_joy_btn("call_for_pass", JOY_BUTTON_Y)
	_add_joy_btn("sprint_dribble", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_btn("sprint_dribble", JOY_BUTTON_B)
	_add_joy_btn("toggle_lob", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_btn("interact", JOY_BUTTON_A)

	# Klasik Eski PES Klavye (Ok Tuşları + X=Pas, A=Şut/Müdahale, W=Ara Pası, D=Orta, Q=Aşırtma, C=Falso/Çalım, E=Hız) + Gamepad!
	_add_key_bind("pes_move_left", KEY_LEFT)
	_add_key_bind("pes_move_right", KEY_RIGHT)
	_add_key_bind("pes_move_up", KEY_UP)
	_add_key_bind("pes_move_down", KEY_DOWN)
	_add_joy_axis("pes_move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("pes_move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("pes_move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("pes_move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_btn("pes_move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_btn("pes_move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_btn("pes_move_up", JOY_BUTTON_DPAD_UP)
	_add_joy_btn("pes_move_down", JOY_BUTTON_DPAD_DOWN)

	_add_key_bind("pes_shoot", KEY_A)
	_add_joy_btn("pes_shoot", JOY_BUTTON_X)

	_add_key_bind("pes_pass_short", KEY_X)
	_add_joy_btn("pes_pass_short", JOY_BUTTON_A)

	_add_key_bind("pes_pass_through", KEY_W)
	_add_joy_btn("pes_pass_through", JOY_BUTTON_Y)

	_add_key_bind("pes_cross_long", KEY_D)
	_add_joy_btn("pes_cross_long", JOY_BUTTON_B)

	_add_key_bind("pes_chip_mod", KEY_Q)
	_add_joy_btn("pes_chip_mod", JOY_BUTTON_LEFT_SHOULDER)

	_add_key_bind("pes_finesse_feint", KEY_C)
	_add_key_bind("pes_finesse_feint", KEY_SHIFT)
	_add_joy_btn("pes_finesse_feint", JOY_BUTTON_RIGHT_SHOULDER)

	_add_key_bind("pes_sprint", KEY_E)
	_add_joy_axis("pes_sprint", JOY_AXIS_TRIGGER_RIGHT, 1.0)

func _add_key_bind(action_name: StringName, phys_key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == phys_key:
			(ev as InputEventKey).device = -1
			return
	var ke := InputEventKey.new()
	ke.device = -1
	ke.physical_keycode = phys_key
	InputMap.action_add_event(action_name, ke)

func _add_joy_btn(action_name: StringName, btn: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn:
			(ev as InputEventJoypadButton).device = -1
			return
	var jb := InputEventJoypadButton.new()
	jb.device = -1
	jb.button_index = btn
	InputMap.action_add_event(action_name, jb)

func _add_joy_axis(action_name: StringName, axis: JoyAxis, axis_val: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.22)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadMotion:
			var jm := ev as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == signf(axis_val):
				jm.device = -1
				return
	var m := InputEventJoypadMotion.new()
	m.device = -1
	m.axis = axis
	m.axis_value = axis_val
	InputMap.action_add_event(action_name, m)

func _load_world_archetypes() -> void:
	world_archetypes.clear()
	world_maps_meta.clear()
	var path: String = "res://data/json/world_archetypes.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		var pd: Dictionary = parsed as Dictionary
		var arch: Variant = pd.get("archetypes", {})
		if arch is Dictionary:
			world_archetypes = arch as Dictionary
		var maps_v: Variant = pd.get("maps", {})
		if maps_v is Dictionary:
			world_maps_meta = maps_v as Dictionary

func get_current_world_archetype() -> Dictionary:
	return world_archetypes.get(current_country_code, world_archetypes.get("TR", {
		"city_type": "Anadolu Kasabasi",
		"tint": [1.0, 1.0, 1.0, 1.0],
		"weather": "clear",
		"square_label": "KASABA MEYDANI",
		"vibe_note": ""
	})) as Dictionary

func get_map_meta(map_id: String) -> Dictionary:
	return world_maps_meta.get(map_id, world_maps_meta.get("town_coastal", {
		"tier": "town",
		"label": "Sahil & Liman Kasabasi",
		"short_label": "Sahil Kasabasi",
		"waterfront_kind": "beach",
		"tree_style": "cypress",
		"zone_labels": {
			"residential": "EV & MAHALLE",
			"square": "KASABA MEYDANI",
			"club_campus": "KULUP & DURAK",
			"waterfront": "SAHIL KORDONU"
		}
	})) as Dictionary

func get_current_map_meta() -> Dictionary:
	return get_map_meta(current_map_id)

func pick_map_for_club(country_code: String, club_tier: String, exclude_map_id: String = "") -> String:
	var arch: Dictionary = world_archetypes.get(country_code, world_archetypes.get("TR", {})) as Dictionary
	var key: String = "city_maps" if club_tier == "city" else "town_maps"
	var raw_list: Variant = arch.get(key, [])
	var candidates: Array[String] = []
	if raw_list is Array:
		for m in (raw_list as Array):
			var ms: String = str(m)
			if ms != exclude_map_id:
				candidates.append(ms)
	if candidates.is_empty():
		var fallback_all: Array[String] = ["town_coastal", "town_river", "town_inland"]
		if club_tier == "city":
			fallback_all = ["city_industrial", "city_boulevard", "city_metropolis"]
		for m in fallback_all:
			if m != exclude_map_id:
				candidates.append(m)
	return candidates[randi() % candidates.size()]

func get_zone_for_building(bid: StringName) -> StringName:
	match bid:
		&"home", &"home_apt", &"home_garden", &"friend_home_1", &"friend_home_2": return &"residential"
		&"real_estate", &"bistro_cafe", &"home_villa", &"friend_home_3", &"friend_home_4": return &"north_avenue"
		&"sport_shop", &"corner_cafe", &"press_center", &"hospital": return &"square"
		&"clubhouse", &"bus_stop", &"halisaha_arena": return &"club_campus"
		&"gol_cafe", &"nightclub", &"cafe_back_alley": return &"waterfront"
		_: return &"square"

func get_primary_home_id() -> StringName:
	if has_item(&"home_upgrade_2"):
		return &"home_villa"
	if has_item(&"home_upgrade_garden"):
		return &"home_garden"
	if has_item(&"home_upgrade_1"):
		return &"home_apt"
	return &"home"

func get_today_weather() -> String:
	var arch: Dictionary = get_current_world_archetype()
	var base_w: String = str(arch.get("weather", "clear"))
	var c_code_val: int = current_country_code.unicode_at(0) if not current_country_code.is_empty() else 84
	var roll: int = posmod(season * 131 + total_days * 29 + c_code_val * 17, 100)
	if base_w == "rain":
		return "rain" if roll < 75 else "leaves"
	if base_w == "sun_dust":
		return "sun_dust" if roll < 75 else "clear"
	if base_w == "confetti":
		return "confetti" if roll < 70 else "sun_dust"
	if total_days == 1:
		return "sun_dust"
	if roll < 26:
		return "rain"
	if roll < 48:
		return "leaves"
	if roll < 74:
		return "sun_dust"
	return "clear"

func has_achievement(ach_id: String) -> bool:
	return ach_id in unlocked_achievements

func unlock_achievement(ach_id: String) -> bool:
	if ach_id in unlocked_achievements:
		return false
	var title_txt: String = ach_id
	for meta in ACHIEVEMENTS:
		if str(meta["id"]) == ach_id:
			title_txt = str(meta["title"])
			break
	unlocked_achievements.append(ach_id)
	SceneTransition.enqueue_achievement_toast(ach_id, title_txt)
	player_resources_changed.emit()
	return true

func has_item(item_id: StringName) -> bool:
	return item_id in owned_items

func get_home_tier() -> int:
	if has_item(&"home_upgrade_2"):
		return 3
	if has_item(&"home_upgrade_garden"):
		return 2
	if has_item(&"home_upgrade_1"):
		return 1
	return 0

func _load_shop_catalog() -> void:
	shop_catalog.clear()
	var path: String = "res://data/json/shop_items.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for item in (parsed as Dictionary).get("items", []):
			if item is Dictionary:
				shop_catalog.append(item as Dictionary)

func start_new_career(
	chosen_name: String,
	chosen_position: FootballerStats.Position,
	custom_appearance: CharacterAppearance = null,
	bonus_stats: Dictionary = {}
) -> void:
	_init_new_career_defaults(chosen_name, chosen_position)
	if custom_appearance != null:
		player_appearance = custom_appearance
	for stat_key in bonus_stats.keys():
		var pts: int = int(bonus_stats[stat_key])
		if pts > 0:
			add_stat_delta(str(stat_key), pts)
	UniverseDB.generate_town_cast_for_country(current_country_code)
	QuestDirector.reset_all()
	save_to_disk()
	player_resources_changed.emit()

func has_personal_trainer() -> bool:
	return has_item(&"personal_trainer")

func get_xp_for_next_level() -> int:
	return 140 + (career_level - 1) * 55

func get_skill_xp_threshold(stat_key: String) -> float:
	# Skyrim-tarzi zorlasan ustalik egrisi: stat yukseldikce +1 kazanmak ciddi emek ister
	var cur: int = int(player_stats.get(stat_key)) if player_stats != null else 65
	return float(maxi(85, 70 + maxi(cur - 55, 0) * 6))

func add_skill_usage_xp(stat_key: String, raw_xp: float) -> String:
	if player_stats == null or raw_xp <= 0.0:
		return ""
	var mult: float = 2.0 if has_personal_trainer() else 1.0
	var cur_xp: float = float(skill_xp.get(stat_key, 0.0)) + raw_xp * mult
	var thresh: float = get_skill_xp_threshold(stat_key)
	var gained_str: String = ""
	while cur_xp >= thresh:
		cur_xp -= thresh
		gained_str = add_stat_delta(stat_key, 1)
		thresh = get_skill_xp_threshold(stat_key)
	skill_xp[stat_key] = snappedf(cur_xp, 0.1)
	return gained_str

func add_career_xp(amount: int) -> bool:
	if amount <= 0:
		return false
	career_xp += amount
	var leveled_up: bool = false
	var need: int = get_xp_for_next_level()
	while career_xp >= need:
		career_xp -= need
		career_level += 1
		if has_personal_trainer():
			free_stat_points += 2
		elif not has_flag("hint_personal_trainer_sent"):
			add_flag("hint_personal_trainer_sent")
			add_pc_message(
				"Performans Kocu",
				"Ozel Antrenor Tavsiyesi (Seviye %d)" % career_level,
				"Seviye atladin %s! Ozel Antrenor tutana dek yeteneklerin sadece sahada kullandikca (Skyrim tarzi) yavas gelisir. Magazadan Ozel Bireysel Antrenor tutarsan hem gelisim hizin 2x olur hem serbest RPG puani acilir." % player_name
			)
		leveled_up = true
		need = get_xp_for_next_level()
	if career_level >= 5:
		unlock_achievement("star_level5")
	player_resources_changed.emit()
	return leveled_up

func tick_clock(delta: float, is_paused: bool) -> void:
	if is_paused or _pass_out_triggered:
		return
	_clock_accum += delta
	while _clock_accum >= SECONDS_PER_TEN_MINUTES:
		_clock_accum -= SECONDS_PER_TEN_MINUTES
		advance_time_minutes(10)

func advance_time_minutes(mins: int) -> void:
	if mins <= 0:
		return
	current_time_minutes = mini(current_time_minutes + mins, PASS_OUT_MINUTES)
	time_changed.emit(current_time_minutes)
	if current_time_minutes >= PASS_OUT_MINUTES and not _pass_out_triggered:
		_pass_out_triggered = true
		passed_out_at_night.emit()

func get_time_string() -> String:
	var wrapped: int = current_time_minutes % (24 * 60)
	var hh: int = wrapped / 60
	var mm: int = wrapped % 60
	return "%02d:%02d" % [hh, mm]

func get_daylight_tint() -> Color:
	# 08:00..16:30 parlak gunduz -> 16:30..18:30 sicak gunbatimi -> 18:30..20:30 alacakaranlik -> 20:30..02:00 lacivert gece
	if current_time_minutes < 16 * 60 + 30:
		return Color(1.0, 1.0, 1.0, 1.0)
	if current_time_minutes < 18 * 60 + 30:
		var t: float = float(current_time_minutes - (16 * 60 + 30)) / 120.0
		return Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.96, 0.72, 0.52, 1.0), t)
	if current_time_minutes < 20 * 60 + 30:
		var t2: float = float(current_time_minutes - (18 * 60 + 30)) / 120.0
		return Color(0.96, 0.72, 0.52, 1.0).lerp(Color(0.34, 0.40, 0.64, 1.0), t2)
	return Color(0.30, 0.36, 0.60, 1.0)

func spend_stat_point(stat_name: String) -> String:
	if free_stat_points <= 0:
		return ""
	var note: String = add_stat_delta(stat_name, 1)
	if not note.is_empty():
		free_stat_points -= 1
		SoundFX.play_click()
		player_resources_changed.emit()
		save_to_disk()
	return note

func export_career_legacy() -> String:
	return CareerPersistence.export_career_legacy(self)

func _init_new_career_defaults(chosen_name: String = "", chosen_position: FootballerStats.Position = FootballerStats.Position.CAM) -> void:
	NameGenerator.reset_used_names()
	season = 1
	week = 1
	day_of_week = 3 # Çarşamba (İlk gün serbest gün -> kasabayı keşfet, ilk olayı gör!)
	total_days = 1
	weeks_at_club = 1
	current_time_minutes = WAKE_UP_MINUTES
	_clock_accum = 0.0
	_pass_out_triggered = false
	trained_today = false
	extra_shoot_done_today = false
	interviewed_today = false
	played_console_today = false
	petted_animal_today = false
	showered_today = false
	brushed_teeth_today = false
	read_cafe_mag_today = false
	cooked_meal_today = false
	watched_tv_today = false
	hospital_treated_today = false
	halisaha_played_today = false
	club_danced_today = false
	landlord_knocked_today = false
	studied_tape_today = false
	worked_side_job_today = false
	cozy_coffee_today = false
	club_entry_paid_today = false
	fake_sick_excuse_today = false
	excuse_caught_today = false
	active_training_clash.clear()
	last_match_echo = &""
	echo_free_treat_used = false
	echo_fan_encounter_done = false
	scout_lunch_endorsement = false
	season_completed_pending = false
	romance_partner_name = ""
	romance_status = &"none"
	pending_romance_transfer_drama = false
	pending_crisis_tag = ""

	current_country_code = "TR"
	current_club_tier = "town"
	current_map_id = "town_coastal"
	current_zone_id = &"residential"
	player_name = chosen_name.strip_edges()
	if player_name.is_empty():
		player_name = NameGenerator.generate_male_name(current_country_code, false)
	player_age = 19
	current_club_name = NameGenerator.generate_club_name(current_country_code, "town")

	match chosen_position:
		FootballerStats.Position.ST:
			player_stats = FootballerStats.create_preset(76, 72, 68, 70, 82, 82, 74, 44, 44, 66, FootballerStats.Position.ST)
		FootballerStats.Position.WING:
			player_stats = FootballerStats.create_preset(84, 82, 72, 74, 76, 74, 78, 46, 46, 66, FootballerStats.Position.WING)
		_:
			player_stats = FootballerStats.create_preset(74, 78, 80, 82, 76, 76, 80, 50, 48, 66, FootballerStats.Position.CAM)

	# GDD 2.4: Nadir (%10) Fiziksel Anomali genetik özelliği
	player_stats.is_physical_anomaly = (randf() < 0.10)
	player_appearance = CharacterAppearance.create_random(Color(0.14, 0.84, 0.98, 1.0), Color(0.95, 0.97, 1.0, 1.0), 1010)

	current_stamina = 100.0
	max_stamina = 100.0
	cash = 400
	weekly_wage = 350
	weekly_living_cost = 280
	debt = 0
	debt_due_week = 0
	goal_bonus = 140
	contract_seasons_left = 1
	starter_guarantee = false
	passive_weekly_income = 0
	owned_items.clear()
	equipped_boots = &""
	_sync_player_boot_appearance()

	stress = 28.0
	match_sharpness = 64.0
	emergency_starter_match = false
	nutrition_buff_next_day = false
	tape_study_bonus_match = false
	late_night_penalty_match = 0
	spiral_trackers = {
		"gambling_losses_streak": 0,
		"late_nights_this_week": 0,
		"clean_discipline_weeks": 0,
		"debt_overdue_weeks": 0
	}

	manager_trust = 41.0
	fan_reputation = 45.0
	media_reputation = 50.0
	locker_room_morale = 65.0
	active_status_effects.clear()
	story_flags.clear()
	pending_match_modifiers.clear()
	injured_days_left = 0
	suspended_matches_left = 0
	match_played_today = false
	pending_halisaha_return.clear()
	pending_post_match_return.clear()

	season_goals = 0
	season_assists = 0
	season_matches = 0
	season_rating_sum = 0.0
	season_mvp_count = 0
	career_mvp_count = 0
	earned_trophies.clear()
	last_match_report.clear()
	last_season_awards_cache.clear()
	pending_season_gala = false
	career_level = 1
	career_xp = 0
	free_stat_points = 0
	skill_xp.clear()
	active_match_tactic = &"balanced"
	career_total_goals = 0
	career_total_assists = 0
	career_total_matches = 0
	career_trophies = 0
	countries_played = ["TR"]
	unlocked_achievements.clear()
	last_match_summary = ""
	last_street_event_day = -10
	last_inner_voice_day = -10
	pending_town_spawn = &"home"

	_init_league_table()
	_init_starter_pc_feeds()
	unread_messages_count = 1
	active_side_job_id = &""
	side_job_spotted_day = -10
	side_job_spotted_venue = ""
	last_pass_out_location = &"street"
	last_rescuer_id = &""
	last_rescuer_name = ""
	pending_rescuer_reaction = false
	romance_states.clear()
	_ensure_romance_states()
	_generate_weekly_bills(false)

func _init_league_table() -> void:
	CareerSeasonEngine.init_league_table(self)

func _init_league_scorers() -> void:
	CareerSeasonEngine.init_league_scorers(self)

func _advance_league_scorers_week(played_opp: String, away_g: int) -> void:
	CareerSeasonEngine.advance_league_scorers_week(self, played_opp, away_g)

func get_top_scorers_table() -> Array[Dictionary]:
	return CareerSeasonEngine.get_top_scorers_table(self)

func _build_double_round_robin_fixtures() -> void:
	CareerSeasonEngine.build_double_round_robin_fixtures(self)

func _init_starter_pc_feeds() -> void:
	var anomaly_note: String = " [Nadir Genetik: FIZIKSEL ANOMALI!]" if player_stats.is_physical_anomaly else ""
	pc_messages = [
		{
			"sender": "Kulup Sekreterligi",
			"title": "Hos Geldin %s!" % player_name,
			"text": "%s formasiyla Sezon %d basladi (%d haftalik lig)!%s Simdilik yedek kulubesindesin; Sali ve Persembe idmanlarina cik, haftalik %d TL kirani denklestir, Pazar gunu stadyumda formayi kap!" % [
				current_club_name, season, SEASON_WEEKS, anomaly_note, weekly_living_cost
			],
			"day": total_days
		}
	]
	pc_news = [
		{
			"headline": "%s Yeni Genc Yetenegi %s (%s) Ile Sozlesme Imzaladi" % [current_club_name, player_name, player_stats.get_position_code()],
			"text": "Ligin iddiali ekibi %s, %d yasindaki yetenegi kadrosuna katti. Ilk rakip: %s." % [current_club_name, player_age, next_opponent_name],
			"day": total_days
		}
	]
	pc_social_posts = [
		{
			"author": "@KasabaTribunu",
			"tag": "#YeniSezon",
			"text": "Yeni transfer %s bakalim bu %d haftalik maratonda bizi sampiyonluga tasiyabilecek mi?" % [player_name, SEASON_WEEKS],
			"day": total_days
		}
	]

func get_day_label() -> String:
	var d_name: String = DAY_NAMES[clampi(day_of_week, 1, 7)]
	return "S%d H%d/%d — %s (%s)" % [season, mini(week, SEASON_WEEKS), SEASON_WEEKS, d_name, get_day_type_label()]

func get_day_type_label() -> String:
	if day_of_week == 7:
		return "MAC GUNU!"
	if day_of_week == 1:
		return "Yanki Gunu"
	if day_of_week in [2, 4]:
		return "Antrenman"
	return "Serbest Gun"

func is_match_day() -> bool:
	return day_of_week == 7

func is_training_day() -> bool:
	return day_of_week in [2, 4]

func is_echo_day() -> bool:
	return day_of_week == 1

func is_free_day() -> bool:
	return day_of_week in [1, 3, 5, 6]

func get_player_league_rank() -> int:
	for i in range(league_table.size()):
		if bool(league_table[i].get("is_player_club", false)):
			return i + 1
	return 1

func get_club_crest_info(club_name: String) -> Dictionary:
	return CareerSeasonEngine.get_club_crest_info(self, club_name)

func get_season_average_rating() -> float:
	if season_matches <= 0:
		return 6.5
	return season_rating_sum / float(season_matches)

func has_status(st: StringName) -> bool:
	var low: String = String(st).to_lower()
	for s in active_status_effects:
		if String(s).to_lower() == low:
			return true
	return false

func add_status(st: StringName) -> void:
	if not has_status(st):
		active_status_effects.append(st)
		status_effects_changed.emit()

func clear_status(st: StringName) -> void:
	var low: String = String(st).to_lower()
	for i in range(active_status_effects.size() - 1, -1, -1):
		if String(active_status_effects[i]).to_lower() == low:
			active_status_effects.remove_at(i)
	status_effects_changed.emit()

func apply_injury(days: int) -> void:
	if days <= 0:
		return
	injured_days_left = maxi(injured_days_left, days)
	add_status(&"Injured")
	player_resources_changed.emit()

func is_injured() -> bool:
	return injured_days_left > 0

func apply_suspension(matches: int) -> void:
	if matches <= 0:
		return
	suspended_matches_left = maxi(suspended_matches_left, matches)
	add_status(&"Suspended")
	player_resources_changed.emit()

func is_suspended() -> bool:
	return suspended_matches_left > 0

func evaluate_spiral_thresholds() -> void:
	# Sarmal 1: Borc vadesi gecti VEYA borc varken ust uste 3+ kumar kaybi
	var overdue_w: int = int(spiral_trackers.get("debt_overdue_weeks", 0))
	var gamble_streak: int = int(spiral_trackers.get("gambling_losses_streak", 0))
	if debt > 0 and (overdue_w >= 1 or (debt_due_week > 0 and week >= debt_due_week) or gamble_streak >= 3):
		if not has_flag("spiral_debt_threshold_hit"):
			add_flag("spiral_debt_threshold_hit")
			add_pc_message(
				"Bilinmeyen Numara",
				"Stadyum Tunelinde Gorusecegiz",
				"Borcun (%d TL) birikti %s. Pazar gunu sahaya cikmadan once soyunma odasi kapisinda seni bekleyen biri olacak." % [debt, player_name]
			)
	# Sarmal 2: Hafta icinde 2+ kez gece 00:00 sonrasi uyuma (veya aksamdan kalma + gec saat)
	var lates_w: int = int(spiral_trackers.get("late_nights_this_week", 0))
	if lates_w >= 2:
		if not has_flag("spiral_nightlife_threshold_hit"):
			add_flag("spiral_nightlife_threshold_hit")
			add_pc_social("@KasabaMagazin", "#GeceHayati", "Gecenin ikisinde kulup cikisinda goruntulenen %s icin kulup icinde kazan kayniyor!" % player_name)
	# Sarmal 3: Ust uste 2+ temiz disiplin haftasi + Kaptanlik pazubandi
	var clean_w: int = int(spiral_trackers.get("clean_discipline_weeks", 0))
	if clean_w >= 2 and get_squad_role() == &"captain":
		if not has_flag("spiral_captain_threshold_hit"):
			add_flag("spiral_captain_threshold_hit")
			add_pc_message(
				"Kulup Sekreterligi",
				"Kaptan Icin Ozel Gorusme",
				"Tebrikler %s, ornek disiplinin herkesin dilinde. Kulup binasina ugradiginda hem Hoca hem de ozel bir misafir seninle konusmak istiyor." % player_name
			)

func modify_cash(delta_val: int) -> void:
	cash = maxi(cash + delta_val, 0)
	player_resources_changed.emit()

func modify_passive_income(delta_val: int) -> void:
	passive_weekly_income = maxi(passive_weekly_income + delta_val, 0)
	player_resources_changed.emit()

func modify_stamina(delta_val: float) -> void:
	current_stamina = clampf(current_stamina + delta_val, 5.0, max_stamina)
	player_resources_changed.emit()

func set_stamina(val: float) -> void:
	current_stamina = clampf(val, 5.0, max_stamina)
	player_resources_changed.emit()

func modify_stress(delta_val: float) -> void:
	stress = clampf(stress + delta_val, 0.0, 100.0)
	player_resources_changed.emit()

func modify_sharpness(delta_val: float) -> void:
	match_sharpness = clampf(match_sharpness + delta_val, 15.0, 100.0)
	player_resources_changed.emit()

func get_form_arrow() -> String:
	if match_sharpness >= 82.0:
		return "↑↑"
	if match_sharpness >= 68.0:
		return "↑"
	if match_sharpness >= 50.0:
		return "→"
	if match_sharpness >= 35.0:
		return "↓"
	return "↓↓"

func get_squad_role() -> StringName:
	if manager_trust >= 80.0:
		return &"captain"
	if manager_trust >= 45.0 or starter_guarantee or emergency_starter_match:
		return &"starter"
	return &"bench"

func get_squad_role_label() -> String:
	var r: StringName = get_squad_role()
	if r == &"captain":
		return "KAPTAN"
	if r == &"starter":
		if emergency_starter_match and manager_trust < 45.0 and not starter_guarantee:
			return "ILK 11 (FIRSAT)"
		return "ILK 11"
	return "YEDEK"

func take_loan(principal: int, interest_rate: float = 0.20, weeks_due: int = 2) -> int:
	if principal <= 0:
		return 0
	var owed: int = roundi(float(principal) * (1.0 + interest_rate))
	cash += principal
	debt += owed
	var target_due: int = week + maxi(weeks_due, 1)
	if debt_due_week <= 0 or target_due < debt_due_week:
		debt_due_week = target_due
	stress = clampf(stress + 12.0, 0.0, 100.0)
	add_pc_message(
		"Masa Aracisi",
		"Vadeli Borc Notu (%d TL)" % owed,
		"%d TL nakit aldin. Hafta %d sonuna kadar toplam %d TL geri odemen gerekiyor. Geciktirme." % [principal, debt_due_week, debt]
	)
	player_resources_changed.emit()
	save_to_disk()
	return owed

func repay_debt(amount: int) -> int:
	if debt <= 0 or cash <= 0 or amount <= 0:
		return 0
	var paid: int = mini(mini(amount, debt), cash)
	if paid <= 0:
		return 0
	cash -= paid
	debt -= paid
	if debt == 0:
		debt_due_week = 0
		spiral_trackers["debt_overdue_weeks"] = 0
		stress = clampf(stress - 10.0, 0.0, 100.0)
	else:
		stress = clampf(stress - 3.0, 0.0, 100.0)
	player_resources_changed.emit()
	save_to_disk()
	return paid

func add_flag(flag_name: String) -> void:
	story_flags[flag_name] = true

func has_flag(flag_name: String) -> bool:
	return story_flags.get(flag_name, false)

func add_stat_delta(stat_name: String, delta_val: int) -> String:
	if player_stats == null or delta_val == 0:
		return ""
	var prev_eff_spd: float = player_stats.get_effective_speed()
	match stat_name:
		"speed": player_stats.speed = clampi(player_stats.speed + delta_val, 1, 100)
		"dribbling": player_stats.dribbling = clampi(player_stats.dribbling + delta_val, 1, 100)
		"passing": player_stats.passing = clampi(player_stats.passing + delta_val, 1, 100)
		"vision": player_stats.vision = clampi(player_stats.vision + delta_val, 1, 100)
		"positioning": player_stats.positioning = clampi(player_stats.positioning + delta_val, 1, 100)
		"shooting": player_stats.shooting = clampi(player_stats.shooting + delta_val, 1, 100)
		"curve": player_stats.curve = clampi(player_stats.curve + delta_val, 1, 100)
		"physical": player_stats.physical = clampi(player_stats.physical + delta_val, 1, 100)
		"stamina": player_stats.stamina = clampi(player_stats.stamina + delta_val, 1, 100)
		_: return ""

	var note: String = "%s %+d" % [stat_name.capitalize(), delta_val]
	if stat_name == "physical" and player_stats.get_effective_speed() < prev_eff_spd - 0.1:
		note += " (Yuksek kas kutlesi hizini hafifce azaltti!)"
	player_resources_changed.emit()
	return note

func is_boot_item(item_id: StringName) -> bool:
	return item_id in BOOT_IDS

func get_owned_boots() -> Array[StringName]:
	var res: Array[StringName] = []
	for bid in BOOT_IDS:
		if bid in owned_items:
			res.append(bid)
	return res

func get_boot_display_name(boot_id: StringName = &"__active__") -> String:
	var bid: StringName = equipped_boots if boot_id == &"__active__" else boot_id
	match bid:
		&"boots_power": return "Keskin Vurus"
		&"boots_curve": return "Falso Ustasi"
		&"boots_carbon": return "Hafif Karbon"
		_: return "Standart Krampon"

func get_boot_tint_color(boot_id: StringName = &"__active__") -> Color:
	var bid: StringName = equipped_boots if boot_id == &"__active__" else boot_id
	match bid:
		&"boots_power": return Color(0.95, 0.24, 0.18, 1.0)
		&"boots_curve": return Color(0.20, 0.62, 1.0, 1.0)
		&"boots_carbon": return Color(0.96, 0.80, 0.22, 1.0)
		_: return Color(0.0, 0.0, 0.0, 0.0)

func get_boot_short_perk(boot_id: StringName = &"__active__") -> String:
	var bid: StringName = equipped_boots if boot_id == &"__active__" else boot_id
	match bid:
		&"boots_power": return "Sut +4 | +%12 Sut Hizi | Genis Mukemmel Bar"
		&"boots_curve": return "Falso +6 | %90 NSS Kenar | +%22 Kavis"
		&"boots_carbon": return "Hiz +4, Calim +3 | +%10 Depar | -%25 Yorgunluk"
		_: return "Temel kulup kramponu (ekstra bonus yok)"

func _sync_player_boot_appearance() -> void:
	if player_appearance != null:
		player_appearance.boot_tint_override = get_boot_tint_color(equipped_boots)

func equip_boots(boot_id: StringName) -> bool:
	if boot_id != &"" and not (boot_id in owned_items):
		return false
	if boot_id != &"" and not is_boot_item(boot_id):
		return false
	equipped_boots = boot_id
	_sync_player_boot_appearance()
	SoundFX.play_click()
	player_resources_changed.emit()
	save_to_disk()
	return true

func get_effective_match_stats() -> FootballerStats:
	var base_st: FootballerStats = player_stats if player_stats != null else FootballerStats.create_preset(76, 80, 78, 80, 74, 78, 82, 52, 50, 68)
	var eff_st: FootballerStats = base_st.duplicate() as FootballerStats
	match equipped_boots:
		&"boots_power":
			eff_st.shooting = clampi(eff_st.shooting + 4, 1, 100)
		&"boots_curve":
			eff_st.curve = clampi(eff_st.curve + 6, 1, 100)
		&"boots_carbon":
			eff_st.speed = clampi(eff_st.speed + 4, 1, 100)
			eff_st.dribbling = clampi(eff_st.dribbling + 3, 1, 100)
	return eff_st

func purchase_shop_item(item_id: StringName) -> Dictionary:
	for item in shop_catalog:
		if StringName(str(item.get("id", ""))) != item_id:
			continue
		var is_consumable: bool = bool(item.get("consumable", false))
		if not is_consumable and (item_id in owned_items):
			return { "ok": false, "message": "Bu esyaya zaten sahipsin!" }
		var price: int = int(item.get("price", 0))
		if cash < price:
			return { "ok": false, "message": "Yeterli nakit yok! (%d TL gerekli)" % price }

		cash -= price
		if not is_consumable:
			owned_items.append(item_id)

		if is_boot_item(item_id):
			equipped_boots = item_id
			_sync_player_boot_appearance()
			SoundFX.play_cash()
			player_resources_changed.emit()
			save_to_disk()
			return { "ok": true, "message": "%s satin alindi ve kusanildi! (%s)" % [str(item.get("name", "Krampon")), get_boot_short_perk(item_id)] }

		var eff: Dictionary = item.get("effects", {})
		if eff.has("stat"):
			add_stat_delta(str(eff["stat"]), int(eff.get("stat_delta", 0)))
		if eff.has("stat2"):
			add_stat_delta(str(eff["stat2"]), int(eff.get("stat2_delta", 0)))
		if bool(eff.get("full_recovery", false)):
			clear_status(&"Hangover")
			clear_status(&"HangoverActive")
			current_stamina = max_stamina
		if eff.has("max_stamina_delta"):
			max_stamina = clampf(max_stamina + float(eff["max_stamina_delta"]), 100.0, 140.0)
			current_stamina = max_stamina
		if eff.has("passive_income_delta"):
			passive_weekly_income += int(eff["passive_income_delta"])
		if eff.has("fan_rep_delta"):
			fan_reputation = clampf(fan_reputation + float(eff["fan_rep_delta"]), 0.0, 100.0)
			add_pc_social("@KasabaMagazin", "#LuksHayat", "%s yeni aldigi %s ile kasaba caddelerinde goruntulendi!" % [player_name, str(item["name"])])
		if eff.has("media_rep_delta"):
			media_reputation = clampf(media_reputation + float(eff["media_rep_delta"]), 0.0, 100.0)

		SoundFX.play_cash()
		player_resources_changed.emit()
		return { "ok": true, "message": "%s satin alindi!" % str(item.get("name", "Esya")) }
	return { "ok": false, "message": "Esya bulunamadi." }

func apply_signed_contract(
	new_club_name: String,
	new_country_code: String,
	new_wage: int,
	new_goal_bonus: int,
	new_seasons: int,
	new_starter: bool,
	is_transfer: bool,
	new_club_tier: String = "",
	new_map_id: String = ""
) -> void:
	weekly_wage = new_wage
	goal_bonus = new_goal_bonus
	contract_seasons_left = new_seasons
	starter_guarantee = new_starter

	if is_transfer:
		var prev_country: String = current_country_code
		if romance_status == &"dating" and not romance_partner_name.is_empty():
			pending_romance_transfer_drama = true
		current_club_name = new_club_name
		current_country_code = new_country_code
		if not new_club_tier.is_empty():
			current_club_tier = new_club_tier
		weekly_living_cost = (1150 if current_club_tier == "city" else 280) + (180 if has_personal_trainer() else 0)
		emergency_starter_match = false
		if not new_map_id.is_empty():
			current_map_id = new_map_id
		else:
			current_map_id = pick_map_for_club(current_country_code, current_club_tier, current_map_id)
		current_zone_id = &"residential"
		pending_town_spawn = &"home"
		if not (current_country_code in countries_played):
			countries_played.append(current_country_code)
		if current_country_code != prev_country or countries_played.size() >= 2:
			unlock_achievement("foreign_transfer")
		weeks_at_club = 1
		manager_trust = 56.0 if starter_guarantee else 48.0
		NameGenerator.reset_used_names()
		_init_league_table()
		UniverseDB.generate_town_cast_for_country(current_country_code)
		add_pc_news(
			"FLAS TRANSFER: %s -> %s (%s)!" % [player_name, current_club_name, current_country_code],
			"Yeni haftalik maas %d TL, gol primi %d TL. Yeni ulkede yepyeni bir kadro seni bekliyor!" % [weekly_wage, goal_bonus]
		)
		add_pc_social("@TransferFirtinasi", "#ResmiAciklama", "%s resmen %s (%s) formasini giydi! Yeni ligde basarilar!" % [player_name, current_club_name, current_country_code])
	else:
		add_pc_news(
			"SOZLESME YENILENDI: %s %s Ile Devam Ediyor" % [player_name, current_club_name],
			"Haftalik maas %d TL, gol primi %d TL, %d sezonluk anlasma imzalandi." % [weekly_wage, goal_bonus, contract_seasons_left]
		)

	player_resources_changed.emit()
	save_to_disk()

func advance_to_next_season() -> void:
	season += 1
	week = 1
	day_of_week = 1 # Yeni sezon Pazartesi antrenmanıyla başlar
	player_age += 1
	contract_seasons_left = maxi(contract_seasons_left - 1, 0)
	season_matches = 0
	season_goals = 0
	season_assists = 0
	season_rating_sum = 0.0
	season_mvp_count = 0
	last_season_awards_cache.clear()
	pending_season_gala = false
	season_completed_pending = false
	trained_today = false
	extra_shoot_done_today = false
	match_played_today = false
	brushed_teeth_today = false
	cooked_meal_today = false
	watched_tv_today = false
	hospital_treated_today = false
	halisaha_played_today = false
	club_danced_today = false
	landlord_knocked_today = false
	studied_tape_today = false
	worked_side_job_today = false
	cozy_coffee_today = false
	club_entry_paid_today = false
	fake_sick_excuse_today = false
	excuse_caught_today = false
	active_training_clash.clear()
	last_match_echo = &""
	echo_free_treat_used = false
	echo_fan_encounter_done = false
	scout_lunch_endorsement = false
	emergency_starter_match = false
	nutrition_buff_next_day = false
	tape_study_bonus_match = false
	late_night_penalty_match = 0
	injured_days_left = 0
	suspended_matches_left = 0
	pending_halisaha_return.clear()
	pending_post_match_return.clear()
	current_stamina = max_stamina
	clear_status(&"Hangover")
	clear_status(&"HangoverActive")
	clear_status(&"Injured")
	clear_status(&"Suspended")

	# Mevcut lig tablosundaki kulüpleri koruyup puanları sıfırla (eksik takım varsa 10 takıma tamamla!)
	if league_table.size() < 2:
		_init_league_table()
	else:
		for row in league_table:
			row["played"] = 0
			row["pts"] = 0
			row["gd"] = 0
		while league_table.size() < LEAGUE_OPPONENT_COUNT + 1:
			league_table.append({
				"name": NameGenerator.generate_club_name(current_country_code),
				"played": 0,
				"pts": 0,
				"gd": 0,
				"is_player_club": false
			})
		_build_double_round_robin_fixtures()
		_init_league_scorers()

	add_pc_news(
		"SEZON %d BASLIYOR! (%s — %s)" % [season, current_club_name, current_country_code],
		"Yeni %d haftalik lig maratonu acildi! Ilk hafta rakibimiz: %s." % [SEASON_WEEKS, next_opponent_name]
	)
	player_resources_changed.emit()
	save_to_disk()

func add_pc_message(sender: String, title: String, text: String) -> void:
	pc_messages.push_front({ "sender": sender, "title": title, "text": text, "day": total_days })
	unread_messages_count += 1
	pc_inbox_updated.emit()

func mark_messages_read() -> void:
	if unread_messages_count > 0:
		unread_messages_count = 0
		pc_inbox_updated.emit()

func add_pc_news(headline: String, text: String) -> void:
	pc_news.push_front({ "headline": headline, "text": text, "day": total_days })
	pc_inbox_updated.emit()

func add_pc_social(author: String, tag: String, text: String, verified_override: bool = false) -> void:
	var is_ver: bool = verified_override or author.contains("Spor") or author.contains("Transfer") or author.contains("Magazin") or author.contains("Kulup")
	var base_likes: int = maxi(12, roundi(fan_reputation * 2.4) + (total_days * 7 % 45))
	var base_replies: int = maxi(2, base_likes / 8)
	pc_social_posts.push_front({
		"author": author,
		"tag": tag,
		"text": text,
		"day": total_days,
		"likes": base_likes,
		"replies": base_replies,
		"liked": false,
		"verified": is_ver
	})
	pc_inbox_updated.emit()

func toggle_like_social_post(idx: int) -> void:
	if idx < 0 or idx >= pc_social_posts.size():
		return
	var p: Dictionary = pc_social_posts[idx]
	var was_liked: bool = bool(p.get("liked", false))
	p["liked"] = not was_liked
	p["likes"] = maxi(0, int(p.get("likes", 10)) + (-1 if was_liked else 1))
	pc_social_posts[idx] = p
	pc_inbox_updated.emit()

func get_fan_sentiment_info() -> Dictionary:
	if fan_reputation >= 72.0:
		return { "label": "COSKULU (YILDIZ)", "color": "#4dff88", "desc": "Tribunler adini haykiriyor, formalarin yok satiyor!" }
	if fan_reputation >= 50.0:
		return { "label": "DESTEKLI", "color": "#66e8ff", "desc": "Taraftar arkanda; kritik gollerle efsanelesebilirsin." }
	if fan_reputation >= 35.0:
		return { "label": "KARARSIZ", "color": "#ffd166", "desc": "Sosyal medyada homurdanmalar basladi — sahada cevap ver!" }
	return { "label": "TEPKILI / DUSUSTE!", "color": "#ff5c5c", "desc": "Taraftarla aran cok acildi! X'te elestiriler yagiyor!" }

func sleep_and_advance_day(passed_out: bool = false) -> String:
	var was_training_day: bool = is_training_day()
	var was_match_day: bool = is_match_day()
	var missed_training: bool = was_training_day and not trained_today and not is_injured()
	var slept_late: bool = passed_out or current_time_minutes >= 24 * 60
	var slept_early: bool = (not passed_out) and current_time_minutes < 23 * 60
	var had_nutrition: bool = nutrition_buff_next_day
	nutrition_buff_next_day = false

	var extra_notes: String = ""
	if missed_training:
		if fake_sick_excuse_today and not excuse_caught_today:
			# "Hastayım" bahanesi tuttu! Hoca güveni korundu, sadece hafif form kaybı + stres!
			match_sharpness = clampf(match_sharpness - 4.0, 15.0, 100.0)
			stress = clampf(stress + 5.0, 0.0, 100.0)
			add_pc_message(
				"Teknik Direktor",
				"Gecmis Olsun %s" % player_name,
				"Bugun evde dinlendigini dusunuyorum %s. Yarin toparlanip sahaya don, bu hafta forma savasi sert." % player_name
			)
			extra_notes += " [HASTAYIM BAHANESI TUTTU: Form -4]"
		else:
			manager_trust = clampf(manager_trust - 7.0, 0.0, 100.0)
			match_sharpness = clampf(match_sharpness - 8.0, 15.0, 100.0)
			stress = clampf(stress + 7.0, 0.0, 100.0)
			var coach_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
			if coach_npc != null:
				coach_npc.pitch_trust = clampf(coach_npc.pitch_trust - 7.0, 0.0, 100.0)
				UniverseDB.relationships_changed.emit()
			add_pc_message(
				"Teknik Direktor",
				"Idmana Neden Gelmedin?",
				"Bugun takim idmaninda yoktun %s. Bu kulupte disiplin her seyden once gelir — bir daha tekrarlarsan formayi unut." % player_name
			)
			extra_notes += " [IDMAN EKILDI: Guven -7, Form -8]"

	var woke_hangover: bool = has_status(&"Hangover")
	if woke_hangover:
		current_stamina = minf(56.0 if passed_out else 62.0, max_stamina)
		clear_status(&"Hangover")
		add_status(&"HangoverActive")
	else:
		clear_status(&"HangoverActive")
		if passed_out:
			current_stamina = minf(66.0, max_stamina)
		elif slept_late:
			current_stamina = minf(82.0, max_stamina)
		else:
			current_stamina = max_stamina

	if had_nutrition:
		current_stamina = minf(current_stamina + 12.0, max_stamina)
		match_sharpness = clampf(match_sharpness + 3.0, 15.0, 100.0)
		extra_notes += " [Sporcu Ogunu: +Form]"

	# İdman ve maç olmayan günlerde doğal maç keskinliği düşüşü (formu canlı tutmak için idman şart!)
	if not was_training_day and not was_match_day and not extra_shoot_done_today and match_sharpness > 48.0:
		match_sharpness = clampf(match_sharpness - 2.0, 15.0, 100.0)

	if slept_late:
		spiral_trackers["late_nights_this_week"] = int(spiral_trackers.get("late_nights_this_week", 0)) + 1
		late_night_penalty_match = mini(late_night_penalty_match + 1, 3)
		match_sharpness = clampf(match_sharpness - 3.5, 15.0, 100.0)
		stress = clampf(stress + 3.0, 0.0, 100.0)
	elif slept_early:
		match_sharpness = clampf(match_sharpness + 0.5, 15.0, 100.0)
		stress = clampf(stress - 1.5, 0.0, 100.0)
	else:
		stress = clampf(stress - 0.5, 0.0, 100.0)

	current_time_minutes = WAKE_UP_MINUTES
	_clock_accum = 0.0
	_pass_out_triggered = false
	trained_today = false
	extra_shoot_done_today = false
	match_played_today = false
	interviewed_today = false
	played_console_today = false
	petted_animal_today = false
	showered_today = false
	brushed_teeth_today = false
	read_cafe_mag_today = false
	cooked_meal_today = false
	watched_tv_today = false
	hospital_treated_today = false
	halisaha_played_today = false
	club_danced_today = false
	landlord_knocked_today = false
	studied_tape_today = false
	worked_side_job_today = false
	cozy_coffee_today = false
	club_entry_paid_today = false
	fake_sick_excuse_today = false
	excuse_caught_today = false
	active_training_clash.clear()
	total_days += 1
	day_of_week += 1
	var payday_note: String = ""
	if day_of_week > 7:
		day_of_week = 1
		week += 1
		weeks_at_club += 1
		echo_free_treat_used = false
		echo_fan_encounter_done = false
		weekly_living_cost = (1150 if current_club_tier == "city" else 280) + (180 if has_personal_trainer() else 0)
		var already_paid_bills: int = _get_paid_bills_this_week_total()
		var remaining_living: int = maxi(weekly_living_cost - already_paid_bills, 0)
		var total_income: int = weekly_wage + passive_weekly_income
		var net_cash: int = total_income - remaining_living
		if cash + net_cash >= 0:
			cash += net_cash
			_mark_all_current_bills_paid()
			payday_note = " (Pzt: +%d Maas - %d Kalan Gider = %+d TL)" % [total_income, remaining_living, net_cash]
		else:
			var shortfall: int = -(cash + net_cash)
			cash = 0
			debt += shortfall
			if debt_due_week <= 0:
				debt_due_week = week + 2
			_increment_overdue_bills()
			stress = clampf(stress + 10.0, 0.0, 100.0)
			payday_note = " (Kira/Fatura Acigi! +%d TL Borc, Stres +10)" % shortfall
			add_pc_message(
				"Ev Sahibi",
				"Kira & Faturalar Odenemedi!",
				"Bu haftaki %d TL kira ve faturalarin %d TL kismi odenemedi! Kapina gelecegim, borcu PC/Telefon Odemeler'den kapat." % [weekly_living_cost, shortfall]
			)
		_generate_weekly_bills(true)
		if current_club_tier == "city":
			# Şehir liginin haftalık medya/tribün baskısı
			stress = clampf(stress + 5.0, 0.0, 100.0)
		if debt > 0 and debt_due_week > 0 and week > debt_due_week:
			spiral_trackers["debt_overdue_weeks"] = int(spiral_trackers.get("debt_overdue_weeks", 0)) + 1
			stress = clampf(stress + 7.0, 0.0, 100.0)
			add_pc_message(
				"Masa Aracisi",
				"Borc Vadesi Gecti!",
				"%d TL borcunun vadesi gecti %s. Bu hafta odemezsen mac gunu sahada yanina geliriz." % [debt, player_name]
			)
		var lates_w: int = int(spiral_trackers.get("late_nights_this_week", 0))
		if lates_w == 0 and debt == 0:
			spiral_trackers["clean_discipline_weeks"] = int(spiral_trackers.get("clean_discipline_weeks", 0)) + 1
		elif lates_w >= 2:
			spiral_trackers["clean_discipline_weeks"] = 0
		evaluate_spiral_thresholds()
		spiral_trackers["late_nights_this_week"] = 0

		if romance_status == &"long_distance" and not romance_partner_name.is_empty():
			add_pc_message(
				romance_partner_name,
				"Seni Cok Ozledim! [Goruntulu Mesaj]",
				"Yeni sehrinde her sey yolunda mi %s? Hafta sonu macini ekrandan izleyecegim, kendine iyi bak!" % player_name
			)
	_tick_daily_romance_dynamics()

	var injury_note: String = ""
	if injured_days_left > 0:
		injured_days_left = maxi(injured_days_left - 1, 0)
		if injured_days_left == 0:
			clear_status(&"Injured")
			injury_note = " (Sakatligin iyilesti, sahalara donmeye hazirsin!)"
		else:
			add_status(&"Injured")
			injury_note = " [SAKAT: %d Gun]" % injured_days_left

	# Gece 00:00+ sonrasi yattiysan idman sabahinda %40 uyuyakalma riski!
	if slept_late and is_training_day() and not is_injured() and randf() < 0.40:
		current_time_minutes = 10 * 60 + 30
		manager_trust = clampf(manager_trust - 4.0, 0.0, 100.0)
		match_sharpness = clampf(match_sharpness - 4.0, 15.0, 100.0)
		stress = clampf(stress + 5.0, 0.0, 100.0)
		extra_notes += " [UYUYAKALDIN 10:30: Guven -4, Form -4]"

	# Faz 6: Medya / Taraftar Kriz Tetikleyici + Paket B Sarmal Esikleri + Rota 3 Idman Saati Firsatlari
	evaluate_spiral_thresholds()
	roll_daily_training_clash()
	if not active_training_clash.is_empty():
		extra_notes += " [FIRSAT: %s (10:00-17:00)]" % str(active_training_clash.get("short_title", "Idmanla Cakisan"))
	if woke_hangover and randf() < 0.60:
		pending_crisis_tag = "hangover"
	elif total_days >= 8 and (total_days % 9 == 0) and (season_matches >= 2 or fan_reputation >= 55.0):
		pending_crisis_tag = "general"

	town_sprint_energy = 100.0
	day_advanced.emit(total_days, week, day_of_week)
	time_changed.emit(current_time_minutes)
	player_resources_changed.emit()
	save_to_disk()

	if passed_out:
		var resc: Dictionary = resolve_pass_out_rescuer(last_pass_out_location)
		last_rescuer_id = resc["id"] as StringName
		last_rescuer_name = str(resc["name"])
		pending_rescuer_reaction = true
		return "%s [Stamina %%%d]%s%s%s" % [str(resc["summary"]), roundi(current_stamina), payday_note, injury_note, extra_notes]
	if has_status(&"HangoverActive"):
		return "Basin zonklayarak uyandin! [Aksamdan Kalma: Stamina %%%d]%s%s%s" % [roundi(current_stamina), payday_note, injury_note, extra_notes]
	return "Yeni gun: %s%s%s%s — Oto-kaydedildi!" % [get_day_label(), payday_note, injury_note, extra_notes]

func roll_daily_training_clash() -> void:
	active_training_clash.clear()
	# Yalnızca Salı/Perşembe antrenman günlerinde, Hafta 2+ ve sakat değilken çakışan fırsat açılır!
	if not is_training_day() or is_injured() or week < 2:
		return
	if randf() > 0.48:
		return
	var is_city: bool = (current_club_tier == "city")
	var pick: int = (total_days + week) % 3
	if pick == 0:
		var pay: int = 950 if is_city else 420
		active_training_clash = {
			"id": "sponsor_shoot",
			"short_title": "Gizli Sponsor Cekimi",
			"title": "Idman Saatinde Gizli Reklam Cekimi",
			"location": "press_center",
			"zone": "square",
			"location_label": "Basin Merkezi (Meydan)",
			"cash_reward": pay,
			"duration_min": 270,
			"completed": false,
			"catch_bonus": 0.25
		}
		add_pc_message(
			"Yerel Ajans",
			"ACIL FIRSAT: Bugun 10:00-17:00 Reklam Cekimi (+%d TL)" % pay,
			"Bugun yalnizca 10:00-17:00 arasinda Basin Merkezi studyosunda spor icerigi cekimi var (+%d TL, Medya +8). Idmanla cakisiyor — secim senin %s!" % [pay, player_name]
		)
	elif pick == 1:
		active_training_clash = {
			"id": "scout_lunch",
			"short_title": "Gizli Scout Yemegi",
			"title": "Buyuk Sehir Kulubu Scout Bulusmasi",
			"location": "bistro_cafe",
			"zone": "north_avenue",
			"location_label": "Bulvar Bistro & Kafe (Kuzey Bulvari)",
			"cash_reward": 120,
			"duration_min": 240,
			"completed": false,
			"catch_bonus": 0.15
		}
		add_pc_message(
			"Menajer",
			"GIZLI DAVET: 10:00-17:00 Scout Yemegi (Bulvar Bistro)",
			"Ust ligden bir gozlemci sadece bugun ogle saatlerinde (10:00-17:00) Bulvar Bistro'da seni gormek istiyor. Idmani ekmen gerekecek ama transfer pazarliginda buyuk kredi acar!"
		)
	else:
		active_training_clash = {
			"id": "urgent_charity",
			"short_title": "Altyapi Cocuk Turnuvasi",
			"title": "Kasaba Cocuk Turnuvasi Surpriz Konugu",
			"location": "gol_cafe",
			"zone": "waterfront",
			"location_label": "Gol Kafe / Sahil Meydani",
			"cash_reward": 180,
			"duration_min": 240,
			"completed": false,
			"catch_bonus": 0.10
		}
		add_pc_message(
			"Kasaba Taraftar Dernegi",
			"SURPRIZ CAGRI: 10:00-17:00 Altyapi Turnuvasi (Gol Kafe)",
			"Cocuklarin turnuvasi tam idman saatinde (10:00-17:00) Gol Kafe sahilinde! Gelirsen kasaba seni el ustunde tutar ve kafan dagilir (Taraftar +14, Stres -16, +180 TL)."
		)

func is_training_clash_window_open() -> bool:
	if active_training_clash.is_empty():
		return false
	if bool(active_training_clash.get("completed", false)):
		return false
	if trained_today:
		return false
	return current_time_minutes >= 10 * 60 and current_time_minutes < 17 * 60

func has_active_training_clash_at(interior_id: StringName) -> bool:
	if not is_training_clash_window_open():
		return false
	return String(interior_id) == str(active_training_clash.get("location", ""))

func complete_training_clash() -> String:
	if not is_training_clash_window_open():
		return ""
	var cid: String = str(active_training_clash.get("id", ""))
	var dur: int = int(active_training_clash.get("duration_min", 240))
	var pay: int = int(active_training_clash.get("cash_reward", 0))
	active_training_clash["completed"] = true
	add_flag("skipped_training_for_clash")
	advance_time_minutes(dur)
	if pay > 0:
		modify_cash(pay)

	var summary: String = ""
	if cid == "sponsor_shoot":
		media_reputation = clampf(media_reputation + 8.0, 0.0, 100.0)
		fan_reputation = clampf(fan_reputation + 5.0, 0.0, 100.0)
		modify_stress(4.0)
		add_pc_social("@SporReklam", "#YeniYuz", "%s bugun gizli bir spor cekiminde objektiflere takildi! (+%d TL, Medya +8)" % [player_name, pay])
		summary = "Sponsor cekimi tamamlandi! (+%d TL, Medya +8, Taraftar +5 | Idman saati gecti!)" % pay
	elif cid == "scout_lunch":
		scout_lunch_endorsement = true
		modify_stress(-10.0)
		media_reputation = clampf(media_reputation + 4.0, 0.0, 100.0)
		add_pc_message(
			"Menajer",
			"Scout Raporu Olumlu!",
			"Gozlemci senden cok etkilendi %s! Sezon sonu sozlesme/transfer masasinda Buyuk Sehir kredin ve maas tavanin (+%%12) artti." % player_name
		)
		summary = "Scout yemegi harika gecti! (+%d TL, Stres -10, Transfer Kredisi +%%12 | Idman saati gecti!)" % pay
	else:
		fan_reputation = clampf(fan_reputation + 14.0, 0.0, 100.0)
		locker_room_morale = clampf(locker_room_morale + 6.0, 0.0, 100.0)
		modify_stress(-16.0)
		add_pc_social("@KasabaTribunu", "#GonullerinKaptani", "%s cocuk turnuvasina gelip miniklerle mac yapti! Tum kasaba alkisliyor!" % player_name)
		summary = "Cocuk turnuvasinda harika vakit gecirdin! (+%d TL, Taraftar +14, Stres -16 | Idman saati gecti!)" % pay

	player_resources_changed.emit()
	save_to_disk()
	return summary

func send_fake_sick_excuse() -> Dictionary:
	if not is_training_day() or trained_today or is_injured():
		return { "ok": false, "message": "Bu bahane yalnizca idman gunu idmandan once kullanilabilir." }
	if fake_sick_excuse_today:
		return { "ok": false, "message": "Hocaya bugun zaten 'hastayim' mesaji attin!" }
	if current_time_minutes >= 17 * 60:
		return { "ok": false, "message": "Idman saati coktan gecti, bahane icin cok gec!" }
	fake_sick_excuse_today = true
	excuse_caught_today = false
	modify_stress(4.0)
	add_pc_message(
		"Teknik Direktor",
		"YNT: Bugun Biraz Kirginim Hocam",
		"Gecmis olsun %s, bugun evde yat dinlen. Ama sokakta, kafede gozume veya basina takilirsan bozusuruz!" % player_name
	)
	player_resources_changed.emit()
	save_to_disk()
	return { "ok": true, "message": "Hocaya 'Hastayim' mesaji gonderildi! Disarida yakalanmazsan guven kaybi olmadan kurtulursun." }

func check_and_trigger_fake_sick_catch(extra_risk: float = 0.0, venue_label: String = "kasaba sokaklarinda") -> Dictionary:
	if not fake_sick_excuse_today or excuse_caught_today or trained_today:
		return {}
	if current_time_minutes < 9 * 60 or current_time_minutes >= 19 * 60 + 30:
		return {}
	var catch_prob: float = clampf(0.38 + extra_risk, 0.25, 0.85)
	if randf() > catch_prob:
		return {}

	excuse_caught_today = true
	add_flag("caught_fake_sick_once")
	manager_trust = clampf(manager_trust - 18.0, 0.0, 100.0)
	media_reputation = clampf(media_reputation - 8.0, 0.0, 100.0)
	modify_stress(14.0)
	var coach_npc: NPCProfile = UniverseDB.find_npc_by_id(&"coach_main")
	if coach_npc != null:
		coach_npc.pitch_trust = clampf(coach_npc.pitch_trust - 14.0, 0.0, 100.0)
		UniverseDB.relationships_changed.emit()
	add_pc_social(
		"@KasabaMagazin",
		"#SahteRapor",
		"Idmana 'hastayim' diyerek gelmeyen %s az once %s turpalarken objektife yakalandi! Hoca cok ofkeli!" % [player_name, venue_label]
	)
	add_pc_message(
		"Teknik Direktor",
		"SOKAKTA YAKALANDIN!",
		"Bana 'atesim var' deyip %s geziyorsun oyle mi %s?! Guvenimi cok fena sarstin!" % [venue_label, player_name]
	)
	player_resources_changed.emit()
	save_to_disk()
	return {
		"caught": true,
		"venue": venue_label,
		"message": "YAKALANDIN! Hoca/basin seni 'hastayim' dedigin gun %s gordu! (Guven -18, Medya -8, Stres +14)" % venue_label
	}

func get_echo_treat_info() -> Dictionary:
	if not is_echo_day():
		return { "active": false, "free": false, "tag": "" }
	if last_match_echo == &"mvp_hero":
		return {
			"active": true,
			"free": not echo_free_treat_used,
			"tag": "MVP IKRAMI (UCRETSIZ!)" if not echo_free_treat_used else "MVP YANKISI",
			"greeting": "Dunku macta Macin Adami olmussun %s, bu ikram bizden!" % player_name
		}
	if last_match_echo == &"big_win":
		return {
			"active": true,
			"free": not echo_free_treat_used,
			"tag": "GALIBIYET IKRAMI (UCRETSIZ!)" if not echo_free_treat_used else "GALIBIYET YANKISI",
			"greeting": "Harika galibiyetti %s, ilk ikram muesseseden!" % player_name
		}
	if last_match_echo == &"tough_loss":
		return {
			"active": true,
			"free": false,
			"tag": "MORAL DESTEGI",
			"greeting": "Dunku maci kafana takma %s, sicak bir seyler ic moralini topla." % player_name
		}
	return { "active": false, "free": false, "tag": "" }

func simulate_missed_match_while_injured() -> String:
	return CareerSeasonEngine.simulate_missed_match(self, &"injured")

func simulate_missed_match_while_suspended() -> String:
	return CareerSeasonEngine.simulate_missed_match(self, &"suspended")

func evaluate_match_mvp(
	home_g: int,
	away_g: int,
	player_rating: float,
	user_goals: int,
	user_assists: int,
	opponent_name: String
) -> Dictionary:
	return CareerSeasonEngine.evaluate_match_mvp(self, home_g, away_g, player_rating, user_goals, user_assists, opponent_name)

func record_match_result(
	home_g: int,
	away_g: int,
	rating: float,
	new_coach_trust: float,
	user_goals: int,
	user_assists: int,
	key_passes: int,
	dribbles_won: int,
	ended_stamina: float
) -> PackedStringArray:
	var played_opp: String = next_opponent_name
	var prev_trust: float = manager_trust
	var prev_sharp: float = match_sharpness
	var prev_stress: float = stress

	season_matches += 1
	match_played_today = true
	season_goals += user_goals
	season_assists += user_assists
	career_total_matches += 1
	career_total_goals += user_goals
	career_total_assists += user_assists
	season_rating_sum += rating
	manager_trust = new_coach_trust
	current_stamina = clampf(ended_stamina, 15.0, max_stamina)
	var earned_xp: int = 25 + user_goals * 18 + user_assists * 14 + key_passes * 6 + (15 if rating >= 7.5 else 0)
	add_career_xp(earned_xp)
	if career_total_goals >= 1:
		unlock_achievement("first_goal")
	if user_goals >= 3:
		unlock_achievement("hat_trick")
	if career_total_goals >= 25 or career_trophies >= 3:
		unlock_achievement("world_legend")

	# Skyrim-tarzi kullanim ustaligi: sahada neyi yaparsan o yetenegin XP'si dolar (Ozel Antrenorle 2x!)
	var growth_notes := PackedStringArray()
	var g_sh: String = add_skill_usage_xp("shooting", 20.0 + float(user_goals) * 34.0)
	if not g_sh.is_empty():
		growth_notes.append(g_sh)
	var g_pa: String = add_skill_usage_xp("passing", 16.0 + float(user_assists) * 28.0 + float(key_passes) * 14.0)
	if not g_pa.is_empty():
		growth_notes.append(g_pa)
	var g_vi: String = add_skill_usage_xp("vision", 12.0 + float(key_passes) * 18.0 + float(user_assists) * 16.0)
	if not g_vi.is_empty():
		growth_notes.append(g_vi)
	var g_dr: String = add_skill_usage_xp("dribbling", 14.0 + float(dribbles_won) * 26.0)
	if not g_dr.is_empty():
		growth_notes.append(g_dr)
	var g_po: String = add_skill_usage_xp("positioning", 16.0 + (26.0 if rating >= 7.5 else 6.0))
	if not g_po.is_empty():
		growth_notes.append(g_po)
	var g_sp: String = add_skill_usage_xp("speed", 14.0 + float(dribbles_won) * 10.0)
	if not g_sp.is_empty():
		growth_notes.append(g_sp)
	var g_st: String = add_skill_usage_xp("stamina", 18.0)
	if not g_st.is_empty():
		growth_notes.append(g_st)

	var is_city: bool = (current_club_tier == "city")
	var goal_cash: int = user_goals * goal_bonus
	var assist_cash: int = user_assists * (160 if is_city else 80)
	var win_cash: int = 320 if is_city else 150
	var draw_cash: int = 110 if is_city else 50
	var result_cash: int = win_cash if home_g > away_g else (draw_cash if home_g == away_g else 0)
	var bonus: int = goal_cash + assist_cash + result_cash
	cash += bonus

	var mvp_info: Dictionary = evaluate_match_mvp(home_g, away_g, rating, user_goals, user_assists, played_opp)
	var mvp_bonus: int = int(mvp_info.get("mvp_bonus", 0))
	var total_cash_earned: int = bonus + mvp_bonus
	if bool(mvp_info.get("is_player_mvp", false)):
		last_match_echo = &"mvp_hero"
	elif home_g > away_g and (rating >= 7.0 or user_goals >= 1):
		last_match_echo = &"big_win"
	elif home_g < away_g or rating < 5.8:
		last_match_echo = &"tough_loss"
	else:
		last_match_echo = &""

	if rating >= 7.5:
		fan_reputation = clampf(fan_reputation + 6.0, 0.0, 100.0)
		if not bool(mvp_info.get("is_player_mvp", false)):
			add_pc_social("@KasabaTribunu", "#YildizPerformans", "%s bugun sahada sov yapti! Puan: %.1f (%d Gol, %d Asist)" % [player_name, rating, user_goals, user_assists])
	elif rating < 5.5:
		fan_reputation = clampf(fan_reputation - 4.0, 0.0, 100.0)

	var pts_earned: int = 3 if home_g > away_g else (1 if home_g == away_g else 0)
	var opp_pts: int = 0 if home_g > away_g else (1 if home_g == away_g else 3)
	for entry in league_table:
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

	league_table.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		return int(a["gd"]) > int(b["gd"])
	)
	_advance_league_scorers_week(played_opp, away_g)

	var growth_str: String = (" | Gelisim: " + ", ".join(growth_notes)) if not growth_notes.is_empty() else ""
	var mvp_news_tag: String = " [MACIN ADAMI!]" if bool(mvp_info.get("is_player_mvp", false)) else ""
	add_pc_news(
		"MAC SONUCU: %s %d - %d %s%s" % [current_club_name, home_g, away_g, played_opp, mvp_news_tag],
		"%s sahada %.1f puanla oynadi (%d gol, %d asist). Prim: +%d TL%s" % [player_name, rating, user_goals, user_assists, total_cash_earned, growth_str]
	)

	var was_emergency: bool = emergency_starter_match
	emergency_starter_match = false
	tape_study_bonus_match = false
	late_night_penalty_match = 0
	if rating >= 7.5:
		match_sharpness = clampf(match_sharpness + 5.0, 15.0, 100.0)
		stress = clampf(stress - 2.0, 0.0, 100.0)
	elif rating >= 6.5:
		match_sharpness = clampf(match_sharpness + 2.0, 15.0, 100.0)
		stress = clampf(stress + 2.5, 0.0, 100.0)
	elif rating < 5.5:
		match_sharpness = clampf(match_sharpness - 6.0, 15.0, 100.0)
		stress = clampf(stress + 9.0, 0.0, 100.0)
	else:
		stress = clampf(stress + 5.0, 0.0, 100.0)

	if was_emergency:
		if manager_trust >= 45.0:
			add_pc_message(
				"Teknik Direktor",
				"Ilk 11 Formasi Senin!",
				"Sana verdigim sansi iyi degerlendirdin %s (Puan: %.1f). Gelecek hafta da ilk 11'de sahadasin." % [player_name, rating]
			)
		else:
			add_pc_message(
				"Teknik Direktor",
				"Kulubeye Donuyorsun",
				"Sana verdigim ilk 11 sansini tutamadin %s (Puan: %.1f). Haftaya kulubeden oyuna gireceksin — kendini tekrar kanitla." % [player_name, rating]
			)

	pending_match_modifiers.clear()
	evaluate_spiral_thresholds()
	if season_matches >= SEASON_WEEKS:
		season_completed_pending = true
		evaluate_season_awards()
	elif not fixture_opponents.is_empty():
		next_opponent_name = fixture_opponents[season_matches % fixture_opponents.size()]

	last_match_report = {
		"home_club": current_club_name,
		"away_club": played_opp,
		"home_goals": home_g,
		"away_goals": away_g,
		"rating": rating,
		"goals": user_goals,
		"assists": user_assists,
		"key_passes": key_passes,
		"dribbles": dribbles_won,
		"cash_total": total_cash_earned,
		"goal_cash": goal_cash,
		"assist_cash": assist_cash,
		"result_cash": result_cash,
		"mvp_bonus": mvp_bonus,
		"is_player_mvp": bool(mvp_info.get("is_player_mvp", false)),
		"mvp_name": str(mvp_info.get("mvp_name", "")),
		"mvp_club": str(mvp_info.get("mvp_club", "")),
		"mvp_rating": float(mvp_info.get("mvp_rating", 7.0)),
		"trust_delta": roundi(manager_trust - prev_trust),
		"new_trust": roundi(manager_trust),
		"squad_role": get_squad_role_label(),
		"sharp_delta": roundi(match_sharpness - prev_sharp),
		"stress_delta": roundi(stress - prev_stress),
		"form_arrow": get_form_arrow(),
		"xp_earned": earned_xp,
		"growth_notes": Array(growth_notes),
		"equipped_boots": get_boot_display_name(),
		"season_mvp_count": season_mvp_count
	}

	last_match_summary = "Son Mac: %d-%d | Puan: %.1f%s | Prim: +%d TL%s" % [home_g, away_g, rating, (" [MVP!]" if bool(mvp_info.get("is_player_mvp", false)) else ""), total_cash_earned, growth_str]
	current_zone_id = &"club_campus"
	pending_town_spawn = &"bus_stop"
	player_resources_changed.emit()
	save_to_disk()
	return growth_notes

func evaluate_season_awards() -> Dictionary:
	return CareerSeasonEngine.evaluate_season_awards(self)

func get_trophy_counts() -> Dictionary:
	return CareerSeasonEngine.get_trophy_counts(self)

func get_recent_season_performance_tier() -> Dictionary:
	return CareerSeasonEngine.get_recent_season_performance_tier(self)

func save_to_disk() -> void:
	CareerPersistence.save_to_disk(self)

func load_from_disk() -> bool:
	return CareerPersistence.load_from_disk(self)

func get_tactic_display_name(tactic: StringName = &"") -> String:
	var t: StringName = active_match_tactic if tactic == &"" else tactic
	match t:
		&"high_press":
			return "Yuksek Pres"
		&"counter":
			return "Kontra Atak"
		&"park_bus":
			return "Skoru Koru"
		_:
			return "Dengeli"

func get_tactic_description(tactic: StringName = &"") -> String:
	var t: StringName = active_match_tactic if tactic == &"" else tactic
	match t:
		&"high_press":
			return "Onde yogun baski: +Pozisyon sikligi, +Yuksek cizgi, biraz daha fazla efor."
		&"counter":
			return "Hizli gecis: Forvetler savunma arkasina sarkar, kontra gol sansi artar."
		&"park_bus":
			return "Kati savunma: Rakip gol tehdidi duser, orta saha geride kilitlenir."
		_:
			return "Dengeli dizilis: Savunma ve hucum arasinda kontrollu tempo."

# ==============================================================================
# SPRINT 4: KALEM KALEM FATURALAR, YAN IS BASVURUSU & BAYILMA KURTARICISI
# ==============================================================================
const ROMANCE_PARTNER_IDS: Array[StringName] = CareerLifeSystems.ROMANCE_PARTNER_IDS

func _generate_weekly_bills(keep_overdue: bool = true) -> void:
	CareerLifeSystems.generate_weekly_bills(self, keep_overdue)

func _get_paid_bills_this_week_total() -> int:
	return CareerLifeSystems.get_paid_bills_this_week_total(self)

func _mark_all_current_bills_paid() -> void:
	CareerLifeSystems.mark_all_current_bills_paid(self)

func _increment_overdue_bills() -> void:
	CareerLifeSystems.increment_overdue_bills(self)

func get_unpaid_bills_total() -> int:
	return CareerLifeSystems.get_unpaid_bills_total(self)

func is_internet_cut() -> bool:
	return CareerLifeSystems.is_internet_cut(self)

func has_overdue_rent() -> bool:
	return CareerLifeSystems.has_overdue_rent(self)

func pay_bill(bill_id: String) -> Dictionary:
	return CareerLifeSystems.pay_bill(self, bill_id)

func pay_all_bills() -> Dictionary:
	return CareerLifeSystems.pay_all_bills(self)

func get_side_job_meta(job_id: StringName = &"__active__") -> Dictionary:
	return CareerLifeSystems.get_side_job_meta(self, job_id)

func apply_for_side_job(job_id: StringName) -> Dictionary:
	return CareerLifeSystems.apply_for_side_job(self, job_id)

func is_within_side_job_shift(job_id: StringName = &"__active__") -> bool:
	return CareerLifeSystems.is_within_side_job_shift(self, job_id)

func validate_side_job_start(job_id: StringName) -> Dictionary:
	return CareerLifeSystems.validate_side_job_start(self, job_id)

func complete_side_job_shift(job_id: StringName, performance_ratio: float, score: int, max_score: int) -> Dictionary:
	return CareerLifeSystems.complete_side_job_shift(self, job_id, performance_ratio, score, max_score)

func resolve_pass_out_rescuer(loc: StringName) -> Dictionary:
	return CareerLifeSystems.resolve_pass_out_rescuer(loc)

func _ensure_romance_states() -> void:
	CareerLifeSystems.ensure_romance_states(self)

func get_romance_state(partner_id: StringName) -> Dictionary:
	return CareerLifeSystems.get_romance_state(self, partner_id)

func get_romance_stage_label(stage: int) -> String:
	return CareerLifeSystems.get_romance_stage_label(stage)

func get_active_dating_partners() -> Array[StringName]:
	return CareerLifeSystems.get_active_dating_partners(self)

func introduce_romance_partner(partner_id: StringName, introducer_name: String = "Takim Arkadasin") -> String:
	return CareerLifeSystems.introduce_romance_partner(self, partner_id, introducer_name)

func perform_romance_action(partner_id: StringName, action: StringName) -> Dictionary:
	return CareerLifeSystems.perform_romance_action(self, partner_id, action)

func _tick_daily_romance_dynamics() -> void:
	CareerLifeSystems.tick_daily_romance_dynamics(self)
