extends Node

signal relationships_changed()

const PERSONALITIES_PATH: String = "res://data/json/personalities.json"
const DIALOGUES_PATH: String = "res://data/json/dialogues.json"
const BOT_BARKS_PATH: String = "res://data/json/bot_barks.json"
const STREET_EVENTS_PATH: String = "res://data/json/street_events.json"
const INNER_VOICE_PATH: String = "res://data/json/inner_voice.json"
const QUESTS_DIR: String = "res://data/json/quests"
const STREET_EVENT_COOLDOWN_DAYS: int = 2

const FIXED_ANCHOR_IDS: Array[StringName] = [
	&"father_main",
	&"barista_main"
]

const DYNAMIC_CAST_IDS: Array[StringName] = [
	&"capt_main",
	&"mate_nightlife",
	&"mate_striker",
	&"mate_mid",
	&"chairman_main",
	&"agent_main",
	&"press_main",
	&"shop_owner"
]

const PHONE_CAST_ORDER: Array[StringName] = [
	&"father_main",
	&"capt_main",
	&"mate_nightlife",
	&"mate_striker",
	&"mate_mid",
	&"chairman_main",
	&"agent_main",
	&"press_main",
	&"shop_owner",
	&"coach_main"
]

const ROLE_TRAIT_POOLS: Dictionary = {
	"capt_main": {
		"temperament": [&"calm", &"aggressive", &"cheerful", &"introverted"],
		"interest": [&"family", &"tactics", &"nightlife", &"cars"],
		"philosophy": [&"loyal", &"stoic", &"perfectionist"]
	},
	"mate_nightlife": {
		"temperament": [&"introverted", &"arrogant", &"cheerful", &"aggressive", &"calm"],
		"interest": [&"nightlife", &"cars", &"tactics", &"money", &"family"],
		"philosophy": [&"stoic", &"machiavellian", &"loyal", &"hedonist", &"perfectionist"]
	},
	"mate_striker": {
		"temperament": [&"arrogant", &"aggressive", &"cheerful", &"introverted", &"calm"],
		"interest": [&"cars", &"nightlife", &"money", &"tactics", &"family"],
		"philosophy": [&"machiavellian", &"hedonist", &"perfectionist", &"stoic", &"loyal"]
	},
	"mate_mid": {
		"temperament": [&"cheerful", &"calm", &"introverted", &"arrogant", &"aggressive"],
		"interest": [&"tactics", &"family", &"nightlife", &"money", &"cars"],
		"philosophy": [&"loyal", &"perfectionist", &"stoic", &"hedonist", &"machiavellian"]
	},
	"chairman_main": {
		"temperament": [&"aggressive", &"arrogant", &"calm"],
		"interest": [&"money", &"cars", &"family"],
		"philosophy": [&"machiavellian", &"perfectionist", &"stoic"]
	},
	"agent_main": {
		"temperament": [&"arrogant", &"calm", &"cheerful"],
		"interest": [&"money", &"nightlife", &"cars"],
		"philosophy": [&"machiavellian", &"hedonist", &"perfectionist"]
	},
	"press_main": {
		"temperament": [&"cheerful", &"calm", &"aggressive", &"arrogant"],
		"interest": [&"money", &"nightlife", &"tactics"],
		"philosophy": [&"machiavellian", &"perfectionist", &"stoic"]
	},
	"shop_owner": {
		"temperament": [&"cheerful", &"calm", &"introverted"],
		"interest": [&"money", &"family", &"tactics", &"cars"],
		"philosophy": [&"stoic", &"loyal", &"hedonist"]
	}
}

var personalities_data: Dictionary = {}
var dialogues_data: Dictionary = {}
var bot_barks_data: Dictionary = {}
var street_events_data: Dictionary = {}
var inner_voice_data: Dictionary = {}
var npcs: Array[NPCProfile] = []
var transient_bot_profiles: Dictionary = {} # StringName -> NPCProfile (aktif sahne sokak/mekan botlari)
var _recent_reaction_keys: Array[String] = []
var cast_seed: int = 0
var cast_code: String = "0000"
var npc_trait_progress: Dictionary = {} # String(npc_id) -> { "chats": int, "base_affection": float, "stage": int, "secondary_cat": String }
var guaranteed_quest_ids: PackedStringArray = PackedStringArray()
var _dual_trait_quest_bindings: Array[Dictionary] = []

func _ready() -> void:
	personalities_data = _read_json_dict(PERSONALITIES_PATH)
	dialogues_data = _read_json_dict(DIALOGUES_PATH)
	bot_barks_data = _read_json_dict(BOT_BARKS_PATH)
	street_events_data = _read_json_dict(STREET_EVENTS_PATH)
	inner_voice_data = _read_json_dict(INNER_VOICE_PATH)
	_load_dual_trait_quest_bindings()
	generate_town_cast_for_country(GameState.current_country_code)

func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("UniverseDB missing JSON: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}

func _load_dual_trait_quest_bindings() -> void:
	_dual_trait_quest_bindings.clear()
	var dir := DirAccess.open(QUESTS_DIR)
	if dir == null:
		return
	var files: PackedStringArray = PackedStringArray()
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json"):
			files.append(fname)
		fname = dir.get_next()
	dir.list_dir_end()
	files.sort()

	for f_item in files:
		var path: String = "%s/%s" % [QUESTS_DIR, f_item]
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (parsed is Dictionary):
			continue
		var qd: Dictionary = parsed as Dictionary
		var qid: String = str(qd.get("quest_id", f_item.get_basename()))
		var tr_v: Variant = qd.get("triggers", {})
		if not (tr_v is Dictionary):
			continue
		var nb_v: Variant = (tr_v as Dictionary).get("npc_binding", {})
		if not (nb_v is Dictionary):
			continue
		var nb: Dictionary = nb_v as Dictionary
		var req_v: Variant = nb.get("required_tags_all", [])
		if not (req_v is Array) or (req_v as Array).is_empty():
			continue
		var clean_tags: Array[String] = []
		for t_v in (req_v as Array):
			var ts: String = str(t_v).strip_edges()
			if not ts.is_empty():
				clean_tags.append(ts)
		if clean_tags.size() >= 2:
			_dual_trait_quest_bindings.append({
				"quest_id": qid,
				"role": str(nb.get("role", "")),
				"npc_id": str(nb.get("npc_id", "")),
				"required_tags_all": clean_tags
			})

func get_dual_trait_quest_bindings() -> Array[Dictionary]:
	if _dual_trait_quest_bindings.is_empty():
		_load_dual_trait_quest_bindings()
	var out: Array[Dictionary] = []
	for b in _dual_trait_quest_bindings:
		out.append(b.duplicate(true))
	return out

func _resolve_tag_category_and_value(raw_tag: String) -> Dictionary:
	var s: String = raw_tag.strip_edges()
	if s.contains(":"):
		var parts: PackedStringArray = s.split(":", false, 1)
		if parts.size() == 2:
			var cat_raw: String = parts[0].strip_edges()
			var cat: String = "interest" if cat_raw == "obsession" else cat_raw
			return { "category": cat, "value": StringName(parts[1].strip_edges()) }
	for cat_name in ["temperament", "interest", "philosophy"]:
		var cat_map_v: Variant = personalities_data.get(cat_name, {})
		if cat_map_v is Dictionary and (cat_map_v as Dictionary).has(s):
			return { "category": cat_name, "value": StringName(s) }
	if s in ["arrogant", "cheerful", "calm", "aggressive", "introverted"]:
		return { "category": "temperament", "value": StringName(s) }
	if s in ["nightlife", "tactics", "money", "family", "cars"]:
		return { "category": "interest", "value": StringName(s) }
	if s in ["hedonist", "perfectionist", "loyal", "machiavellian", "stoic"]:
		return { "category": "philosophy", "value": StringName(s) }
	return {}

func _roll_traits_for_dynamic_role(
	npc_id: StringName,
	rng: RandomNumberGenerator,
	used_pairs: Dictionary = {}
) -> Dictionary:
	var key: String = String(npc_id)
	var pool: Dictionary = ROLE_TRAIT_POOLS.get(key, {}) as Dictionary
	var temps: Array = pool.get("temperament", [&"calm", &"cheerful", &"introverted"]) as Array
	var ints: Array = pool.get("interest", [&"tactics", &"family", &"money"]) as Array
	var phils: Array = pool.get("philosophy", [&"stoic", &"loyal", &"perfectionist"]) as Array

	var chosen_temp: StringName = temps[rng.randi() % temps.size()] as StringName
	var chosen_int: StringName = ints[rng.randi() % ints.size()] as StringName
	var chosen_phil: StringName = phils[rng.randi() % phils.size()] as StringName

	for _attempt in range(12):
		var pair_key: String = "%s:%s" % [String(chosen_temp), String(chosen_int)]
		if not used_pairs.has(pair_key):
			break
		chosen_temp = temps[rng.randi() % temps.size()] as StringName
		chosen_int = ints[rng.randi() % ints.size()] as StringName

	return {
		"temperament": chosen_temp,
		"interest": chosen_int,
		"philosophy": chosen_phil
	}

func _shuffle_bindings_deterministic(items: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for item in items:
		arr.append(item.duplicate(true))
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr

func _npc_matches_binding(npc: NPCProfile, binding: Dictionary) -> bool:
	if npc == null:
		return false
	var req_npc_id: String = str(binding.get("npc_id", ""))
	if not req_npc_id.is_empty() and String(npc.id) != req_npc_id:
		return false
	var req_role: String = str(binding.get("role", ""))
	if not req_role.is_empty() and String(npc.role) != req_role:
		return false
	var req_tags: Array = binding.get("required_tags_all", []) as Array
	if req_tags.is_empty():
		return false
	for t_v in req_tags:
		if not npc.has_tag(StringName(str(t_v))):
			return false
	return true

func _sync_trait_badge_categories_for_binding(npc: NPCProfile, binding: Dictionary) -> void:
	if npc == null:
		return
	var req_tags: Array = binding.get("required_tags_all", []) as Array
	var touched_temp: bool = false
	var touched_int: bool = false
	var touched_phil: bool = false
	for t_v in req_tags:
		var cat_s: String = str(_resolve_tag_category_and_value(str(t_v)).get("category", ""))
		if cat_s == "temperament":
			touched_temp = true
		elif cat_s == "interest":
			touched_int = true
		elif cat_s == "philosophy":
			touched_phil = true
	var entry: Dictionary = _ensure_trait_progress_entry(npc)
	if touched_int and touched_phil and not touched_temp:
		entry["primary_cat"] = "interest"
		entry["secondary_cat"] = "philosophy"
	elif touched_phil and not touched_int:
		entry["primary_cat"] = "temperament"
		entry["secondary_cat"] = "philosophy"
	else:
		entry["primary_cat"] = "temperament"
		entry["secondary_cat"] = "interest"

func _apply_binding_tags_to_npc(npc: NPCProfile, binding: Dictionary) -> void:
	if npc == null or is_fixed_anchor(npc.id):
		return
	var req_tags: Array = binding.get("required_tags_all", []) as Array
	for t_v in req_tags:
		var parsed: Dictionary = _resolve_tag_category_and_value(str(t_v))
		var cat: String = str(parsed.get("category", ""))
		var val: StringName = parsed.get("value", &"") as StringName
		if String(val).is_empty():
			continue
		match cat:
			"temperament":
				npc.temperament = val
			"interest":
				npc.interest = val
			"philosophy":
				npc.philosophy = val
	_sync_trait_badge_categories_for_binding(npc, binding)

func ensure_guaranteed_dual_trait_coverage(
	rng: RandomNumberGenerator = null,
	bindings_override: Array[Dictionary] = []
) -> PackedStringArray:
	var active_rng: RandomNumberGenerator = rng
	if active_rng == null:
		active_rng = RandomNumberGenerator.new()
		active_rng.seed = cast_seed if cast_seed > 0 else 47209

	var source_bindings: Array[Dictionary] = bindings_override if not bindings_override.is_empty() else get_dual_trait_quest_bindings()
	if source_bindings.is_empty():
		guaranteed_quest_ids = PackedStringArray()
		return guaranteed_quest_ids

	var shuffled: Array[Dictionary] = _shuffle_bindings_deterministic(source_bindings, active_rng)
	var target_count: int = mini(shuffled.size(), active_rng.randi_range(2, 3))
	var covered_ids: PackedStringArray = PackedStringArray()
	var locked_npc_ids: Dictionary = {}

	# 1. Zaten dogal cekiliste eslesen gorevleri say ve ilgili NPC'yi kilitle
	for b in shuffled:
		if covered_ids.size() >= target_count:
			break
		var qid: String = str(b.get("quest_id", ""))
		if qid.is_empty() or covered_ids.has(qid):
			continue
		for npc in npcs:
			if locked_npc_ids.has(npc.id):
				continue
			if _npc_matches_binding(npc, b):
				covered_ids.append(qid)
				locked_npc_ids[npc.id] = true
				_sync_trait_badge_categories_for_binding(npc, b)
				break

	# 2. Eksik kalan garanti gorevlerini yalnizca dinamik kadro rollerine (sabit capalara dokunmadan) ata
	for b in shuffled:
		if covered_ids.size() >= target_count:
			break
		var qid: String = str(b.get("quest_id", ""))
		if qid.is_empty() or covered_ids.has(qid):
			continue
		var req_role: String = str(b.get("role", ""))
		var req_npc_id: String = str(b.get("npc_id", ""))
		var candidates: Array[NPCProfile] = []
		for npc in npcs:
			if not is_dynamic_cast(npc.id) or is_fixed_anchor(npc.id):
				continue
			if locked_npc_ids.has(npc.id):
				continue
			if not req_npc_id.is_empty() and String(npc.id) != req_npc_id:
				continue
			if req_role.is_empty() or String(npc.role) == req_role:
				candidates.append(npc)
		if candidates.is_empty():
			continue
		var chosen: NPCProfile = candidates[active_rng.randi() % candidates.size()]
		_apply_binding_tags_to_npc(chosen, b)
		locked_npc_ids[chosen.id] = true
		covered_ids.append(qid)

	# 2b. Garanti kotasi disinda dogal eslesen dinamik NPC'lerin etiket eksenlerini de hizala
	for b in source_bindings:
		for npc in npcs:
			if locked_npc_ids.has(npc.id) or is_fixed_anchor(npc.id):
				continue
			if _npc_matches_binding(npc, b):
				_sync_trait_badge_categories_for_binding(npc, b)
				locked_npc_ids[npc.id] = true
				break

	# 3. Kilitsiz takim arkadaslarinda kopya (temperament, interest) cifti kaldiysa yeniden cek
	var mate_pairs: Dictionary = {}
	for npc in npcs:
		if npc.role == &"teammate" and locked_npc_ids.has(npc.id):
			mate_pairs["%s:%s" % [String(npc.temperament), String(npc.interest)]] = true
	for npc in npcs:
		if npc.role != &"teammate" or locked_npc_ids.has(npc.id):
			continue
		var pk: String = "%s:%s" % [String(npc.temperament), String(npc.interest)]
		if mate_pairs.has(pk):
			var reroll: Dictionary = _roll_traits_for_dynamic_role(npc.id, active_rng, mate_pairs)
			npc.temperament = reroll["temperament"] as StringName
			npc.interest = reroll["interest"] as StringName
			npc.philosophy = reroll["philosophy"] as StringName
			pk = "%s:%s" % [String(npc.temperament), String(npc.interest)]
		mate_pairs[pk] = true

	guaranteed_quest_ids = covered_ids
	return covered_ids

func get_matched_dual_trait_quest_ids(bindings_override: Array[Dictionary] = []) -> PackedStringArray:
	var source_bindings: Array[Dictionary] = bindings_override if not bindings_override.is_empty() else get_dual_trait_quest_bindings()
	var matched: PackedStringArray = PackedStringArray()
	for b in source_bindings:
		var qid: String = str(b.get("quest_id", ""))
		if qid.is_empty():
			continue
		for npc in npcs:
			if _npc_matches_binding(npc, b):
				matched.append(qid)
				break
	return matched

func generate_town_cast_for_country(country_code: String, seed_override: int = -1) -> void:
	npcs.clear()
	npc_trait_progress.clear()
	guaranteed_quest_ids = PackedStringArray()

	var next_seed: int = seed_override
	if next_seed < 0:
		next_seed = absi((randi() * 1103515245 + int(Time.get_ticks_usec())) & 0x7FFFFFFF)
		if next_seed == cast_seed:
			next_seed = (next_seed + 7919) & 0x7FFFFFFF
		if next_seed == 0:
			next_seed = 47209
	cast_seed = next_seed
	cast_code = "%04X" % (cast_seed & 0xFFFF)

	var cast_rng := RandomNumberGenerator.new()
	cast_rng.seed = cast_seed
	var used_mate_pairs: Dictionary = {}

	var home_primary := Color(0.16, 0.52, 0.95, 1.0)
	var home_secondary := Color(0.92, 0.95, 0.98, 1.0)

	# 1. Teknik Direktör (ülkeye göre rastgele isim + Mükemmeliyetçi / Taktik Dehası)
	var coach_name: String = "%s Hoca" % NameGenerator.generate_male_name(country_code, false)
	var coach_npc: NPCProfile = _make_npc(&"coach_main", coach_name, 46, 0, &"calm", &"tactics", &"perfectionist", &"coach", Color(0.24, 0.30, 0.40, 1.0), Color(0.18, 0.20, 0.26, 1.0), 58.0, 65.0, false, &"coach")
	if coach_npc.appearance != null and randf() < 0.40:
		coach_npc.appearance.headwear_id = &"cap"
	npcs.append(coach_npc)

	# 2. Takım Kaptanı (#4 Stoper — dinamik kontrollü havuz)
	var capt_name: String = NameGenerator.generate_male_name(country_code, false)
	var capt_traits: Dictionary = _roll_traits_for_dynamic_role(&"capt_main", cast_rng)
	var capt_npc: NPCProfile = _make_npc(&"capt_main", "%s (Kaptan)" % capt_name, 31, 4, capt_traits["temperament"] as StringName, capt_traits["interest"] as StringName, capt_traits["philosophy"] as StringName, &"captain", home_primary, home_secondary, 56.0, 68.0, false, &"kit")
	if capt_npc.appearance != null:
		var capt_mark: float = randf()
		if capt_mark < 0.35:
			capt_npc.appearance.accessory_idx = 3 # Yara bandi (stoper mucadelesi)
		elif capt_mark < 0.55:
			capt_npc.appearance.accessory_idx = 4 # Eski mac izi
	npcs.append(capt_npc)

	# 3. Takım Arkadaşı (#7 — dinamik kontrollü havuz)
	var intro_mate: String = NameGenerator.generate_male_name(country_code, false)
	var m7_traits: Dictionary = _roll_traits_for_dynamic_role(&"mate_nightlife", cast_rng, used_mate_pairs)
	used_mate_pairs["%s:%s" % [String(m7_traits["temperament"]), String(m7_traits["interest"])]] = true
	npcs.append(_make_npc(&"mate_nightlife", intro_mate, 24, 7, m7_traits["temperament"] as StringName, m7_traits["interest"] as StringName, m7_traits["philosophy"] as StringName, &"teammate", home_primary, home_secondary, 58.0, 64.0, false, &"kit"))

	# 4. Takım Arkadaşı (#9 Santrfor — dinamik kontrollü havuz)
	var fwd_mate: String = NameGenerator.generate_male_name(country_code, false)
	var m9_traits: Dictionary = _roll_traits_for_dynamic_role(&"mate_striker", cast_rng, used_mate_pairs)
	used_mate_pairs["%s:%s" % [String(m9_traits["temperament"]), String(m9_traits["interest"])]] = true
	var fwd_npc: NPCProfile = _make_npc(&"mate_striker", fwd_mate, 25, 9, m9_traits["temperament"] as StringName, m9_traits["interest"] as StringName, m9_traits["philosophy"] as StringName, &"teammate", home_primary, home_secondary, 46.0, 62.0, false, &"kit")
	if fwd_npc.appearance != null:
		var sleek_hairs: Array[int] = [9, 10, 1] # slick, mohawk, spiky
		fwd_npc.appearance.hair_idx = sleek_hairs[randi() % sleek_hairs.size()]
		if randf() < 0.35:
			fwd_npc.appearance.accessory_idx = 5 # Altin kupe (yildiz santrfor havasi)
	npcs.append(fwd_npc)

	# 5. Takım Arkadaşı (#8 Orta Saha — dinamik kontrollü havuz)
	var mid_mate: String = NameGenerator.generate_male_name(country_code, false)
	var m8_traits: Dictionary = _roll_traits_for_dynamic_role(&"mate_mid", cast_rng, used_mate_pairs)
	used_mate_pairs["%s:%s" % [String(m8_traits["temperament"]), String(m8_traits["interest"])]] = true
	npcs.append(_make_npc(&"mate_mid", mid_mate, 23, 8, m8_traits["temperament"] as StringName, m8_traits["interest"] as StringName, m8_traits["philosophy"] as StringName, &"teammate", home_primary, home_secondary, 62.0, 72.0, false, &"kit"))

	# 6. Menajer (dinamik kontrollü havuz)
	var agent_name: String = NameGenerator.generate_male_name(country_code, false)
	var ag_traits: Dictionary = _roll_traits_for_dynamic_role(&"agent_main", cast_rng)
	npcs.append(_make_npc(&"agent_main", "%s (Menajer)" % agent_name, 38, 0, ag_traits["temperament"] as StringName, ag_traits["interest"] as StringName, ag_traits["philosophy"] as StringName, &"agent", Color(0.32, 0.26, 0.42, 1.0), Color(0.20, 0.20, 0.24, 1.0), 52.0, 55.0, false, &"suit"))

	# 7. Gazeteci (Sivil - Kadın — dinamik kontrollü havuz)
	var press_name: String = NameGenerator.generate_female_name(country_code, false)
	var pr_traits: Dictionary = _roll_traits_for_dynamic_role(&"press_main", cast_rng)
	var press_npc: NPCProfile = _make_npc(&"press_main", "%s (Gazeteci)" % press_name, 27, 0, pr_traits["temperament"] as StringName, pr_traits["interest"] as StringName, pr_traits["philosophy"] as StringName, &"journalist", Color(0.78, 0.34, 0.44, 1.0), Color(0.24, 0.26, 0.34, 1.0), 50.0, 0.0, true, &"smart")
	if press_npc.appearance != null and press_npc.appearance.accessory_idx == 0 and randf() < 0.50:
		press_npc.appearance.accessory_idx = 5
	npcs.append(press_npc)

	# 8. Kafe Baristası / Partner Adayı 1 (Sakin kasaba hayatı — sabit duygusal çapa, sade & klişesiz)
	var barista_name: String = NameGenerator.generate_female_name(country_code, false)
	var barista: NPCProfile = _make_npc(&"barista_main", "%s (Gol Kafe)" % barista_name, 22, 0, &"introverted", &"family", &"loyal", &"barista", Color(0.28, 0.66, 0.50, 1.0), Color(0.26, 0.28, 0.36, 1.0), 58.0, 0.0, true, &"casual")
	barista.is_romantic_partner = true
	if barista.appearance != null:
		barista.appearance.accessory_idx = 0
		barista.appearance.headwear_id = &""
	npcs.append(barista)

	# 8b. Foto Muhabiri & Spor Yazarı / Partner Adayı 2 (Takım arkadaşı tanıştırır — kariyer & medya dengesi!)
	var rep_name: String = NameGenerator.generate_female_name(country_code, false)
	var rep_npc: NPCProfile = _make_npc(&"romance_reporter", "%s (Foto Muhabiri)" % rep_name, 24, 0, &"cheerful", &"tactics", &"perfectionist", &"journalist", Color(0.86, 0.40, 0.42, 1.0), Color(0.18, 0.22, 0.32, 1.0), 50.0, 0.0, true, &"smart")
	rep_npc.is_romantic_partner = true
	if rep_npc.appearance != null and rep_npc.appearance.accessory_idx == 0 and randf() < 0.50:
		rep_npc.appearance.accessory_idx = 6
	npcs.append(rep_npc)

	# 8c. Müzisyen & Üniversiteli / Partner Adayı 3 (Kulüp & sahil akşamları — kulaklık + altın küpe!)
	var mus_name: String = NameGenerator.generate_female_name(country_code, false)
	var mus_npc: NPCProfile = _make_npc(&"romance_musician", "%s (Muzisyen)" % mus_name, 21, 0, &"cheerful", &"nightlife", &"hedonist", &"student", Color(0.62, 0.32, 0.78, 1.0), Color(0.20, 0.18, 0.28, 1.0), 52.0, 0.0, true, &"casual")
	mus_npc.is_romantic_partner = true
	if mus_npc.appearance != null:
		mus_npc.appearance.headwear_id = &"headset"
		mus_npc.appearance.accessory_idx = 5 # Altin kupe
	npcs.append(mus_npc)

	# 9. Spor Mağazası Esnafı (Sivil — sportif şapka, dinamik kontrollü havuz)
	var shop_name: String = NameGenerator.generate_male_name(country_code, false)
	var sh_traits: Dictionary = _roll_traits_for_dynamic_role(&"shop_owner", cast_rng)
	var shop_npc: NPCProfile = _make_npc(&"shop_owner", "%s (Spor Mag.)" % shop_name, 41, 0, sh_traits["temperament"] as StringName, sh_traits["interest"] as StringName, sh_traits["philosophy"] as StringName, &"shopkeeper", Color(0.84, 0.58, 0.24, 1.0), Color(0.24, 0.26, 0.32, 1.0), 52.0, 0.0, false, &"casual")
	if shop_npc.appearance != null:
		shop_npc.appearance.headwear_id = &"cap"
		shop_npc.appearance.body_idx = 1
	npcs.append(shop_npc)

	# 10. Kulüp Başkanı (Kulüp Evi / Lokal — dinamik kontrollü havuz)
	var chair_name: String = NameGenerator.generate_male_name(country_code, false)
	var ch_traits: Dictionary = _roll_traits_for_dynamic_role(&"chairman_main", cast_rng)
	npcs.append(_make_npc(&"chairman_main", "%s (Baskan)" % chair_name, 54, 0, ch_traits["temperament"] as StringName, ch_traits["interest"] as StringName, ch_traits["philosophy"] as StringName, &"chairman", Color(0.22, 0.26, 0.36, 1.0), Color(0.16, 0.18, 0.24, 1.0), 50.0, 58.0, false, &"suit"))

	# 11. Köşe Kahve (2. Kafe) Baristası / Müdavimi (Sivil - Kadın)
	var cafe2_name: String = NameGenerator.generate_female_name(country_code, false)
	npcs.append(_make_npc(&"cafe2_host", "%s (Kose Kahve)" % cafe2_name, 34, 0, &"calm", &"family", &"loyal", &"shopkeeper", Color(0.68, 0.48, 0.28, 1.0), Color(0.26, 0.24, 0.22, 1.0), 54.0, 0.0, true, &"casual"))

	# 12. Kulüp Sekreteri (Kulüp Lobisi & Resepsiyon)
	ensure_club_secretary(country_code)

	# 13. Emlak Danışmanı (Kuzey Bulvarı — Emlak Ofisi)
	ensure_realtor(country_code)

	# 14. Bulvar Bistro & Kafe Şefi/Baristası (Kuzey Bulvarı — Emlak Ofisi yanı)
	ensure_bistro_host(country_code)

	# 15. Baba (Ark 1 — Sabit duygusal çapa: kuru-stoacı, sessiz, eski kirli tavizinin gölgesiyle yaşayan baba)
	ensure_father(country_code)

	for n in npcs:
		_ensure_trait_progress_entry(n)

	ensure_guaranteed_dual_trait_coverage(cast_rng)
	sync_cast_dossier_message()
	relationships_changed.emit()

func ensure_father(country_code: String) -> NPCProfile:
	for n in npcs:
		if n.id == &"father_main":
			return n
	var f_name: String = NameGenerator.generate_male_name(country_code, false)
	var father: NPCProfile = _make_npc(
		&"father_main",
		"%s (Baba)" % f_name,
		52,
		0,
		&"calm",
		&"family",
		&"stoic",
		&"father",
		Color(0.24, 0.28, 0.36, 1.0),
		Color(0.18, 0.19, 0.23, 1.0),
		52.0,
		0.0,
		false,
		&"coach"
	)
	if father.appearance != null:
		father.appearance.body_idx = 0 # Koyu palto / ceket
		father.appearance.hair_idx = 0 # Kisa klasik sac
		father.appearance.hair_color_idx = 5 # Kir / gumus sac
		father.appearance.beard_idx = 1 # Hafif kirli sakal
		father.appearance.accessory_idx = 0 # Sade ve klisesiz
		father.appearance.headwear_id = &""
		father.appearance.is_female = false
	npcs.append(father)
	return father

func ensure_bistro_host(country_code: String) -> NPCProfile:
	var existing: NPCProfile = find_npc_by_id(&"bistro_host")
	if existing != null:
		return existing
	var b_name: String = NameGenerator.generate_female_name(country_code, false)
	var host: NPCProfile = _make_npc(
		&"bistro_host",
		"%s (Bulvar Bistro)" % b_name,
		29,
		0,
		&"cheerful",
		&"family",
		&"loyal",
		&"shopkeeper",
		Color(0.84, 0.42, 0.32, 1.0),
		Color(0.24, 0.22, 0.26, 1.0),
		58.0,
		0.0,
		true,
		&"chef"
	)
	if host.appearance != null:
		host.appearance.body_idx = 1 # Koyu bistro sef ceketi (outfit_chef_black)
		host.appearance.accessory_idx = 6 # Gumus kupe
	npcs.append(host)
	return host

func ensure_realtor(country_code: String) -> NPCProfile:
	var existing: NPCProfile = find_npc_by_id(&"realtor_main")
	if existing != null:
		return existing
	var r_name: String = NameGenerator.generate_male_name(country_code, false)
	var realt: NPCProfile = _make_npc(
		&"realtor_main",
		"%s (Emlakci)" % r_name,
		35,
		0,
		&"cheerful",
		&"money",
		&"loyal",
		&"realtor",
		Color(0.16, 0.56, 0.36, 1.0),
		Color(0.18, 0.22, 0.28, 1.0),
		58.0,
		0.0,
		false,
		&"suit"
	)
	npcs.append(realt)
	return realt

func ensure_club_secretary(country_code: String) -> NPCProfile:
	var existing: NPCProfile = find_npc_by_id(&"club_secretary")
	if existing != null:
		return existing
	var sec_name: String = NameGenerator.generate_female_name(country_code, false)
	var sec: NPCProfile = _make_npc(
		&"club_secretary",
		"%s (Sekreter)" % sec_name,
		26,
		0,
		&"cheerful",
		&"tactics",
		&"loyal",
		&"secretary",
		Color(0.24, 0.56, 0.88, 1.0),
		Color(0.18, 0.22, 0.30, 1.0),
		60.0,
		0.0,
		true,
		&"uniform"
	)
	if sec.appearance != null:
		sec.appearance.body_idx = 0 # Lacivert kulup uniformasi (outfit_uniform_navy)
		sec.appearance.accessory_idx = 6 # Gumus kupe
	npcs.append(sec)
	return sec

func _make_npc(
	p_id: StringName,
	p_name: String,
	p_age: int,
	p_num: int,
	p_temp: StringName,
	p_int: StringName,
	p_phil: StringName,
	p_role: StringName,
	p_col1: Color,
	p_col2: Color,
	p_aff: float,
	p_trust: float,
	p_is_female: bool = false,
	p_outfit_style: StringName = &"kit"
) -> NPCProfile:
	var n := NPCProfile.new()
	n.id = p_id
	n.full_name = p_name
	n.age = p_age
	n.shirt_number = p_num
	n.temperament = p_temp
	n.interest = p_int
	n.philosophy = p_phil
	n.role = p_role
	n.is_football_world = (p_role in NPCProfile.FOOTBALL_ROLES)
	n.affection = p_aff
	n.pitch_trust = p_trust if n.is_football_world else 0.0
	var allow_glasses: bool = (p_role == &"coach" or p_role == &"chairman" or p_role == &"agent" or p_role == &"journalist")
	n.appearance = CharacterAppearance.create_random(p_col1, p_col2, -1, p_is_female, p_outfit_style, allow_glasses)
	if p_age >= 45:
		n.appearance.hair_color_idx = 5 if randf() < 0.65 else 0 # Kır/Gümüş veya siyah saç
	return n

func find_npc_by_id(npc_id: StringName) -> NPCProfile:
	for n in npcs:
		if n.id == npc_id:
			return n
	if npc_id == &"father_main":
		return ensure_father(GameState.current_country_code)
	if transient_bot_profiles.has(npc_id):
		var tb: Variant = transient_bot_profiles[npc_id]
		if tb is NPCProfile:
			return tb as NPCProfile
	return null

func mark_inner_voice_seen(entry_id: String, is_once: bool) -> void:
	if not entry_id.is_empty():
		if is_once:
			GameState.add_flag("iv_seen_" + entry_id)
		GameState.add_flag("iv_last_day_%s_%d" % [entry_id, GameState.total_days])
	GameState.last_inner_voice_day = GameState.total_days

func pick_inner_voice_reflection(auto_sleep_only: bool = true) -> Dictionary:
	if inner_voice_data.is_empty():
		return {}
	var ctx: Dictionary = build_live_world_context("clear")
	var refs: Array = inner_voice_data.get("reflections", []) as Array
	var best_entry: Dictionary = {}
	var best_prio: int = -9999

	for rv in refs:
		if not (rv is Dictionary):
			continue
		var entry: Dictionary = rv as Dictionary
		var eid: String = str(entry.get("id", ""))
		if eid.is_empty():
			continue
		var is_once: bool = bool(entry.get("once", true))
		if is_once and GameState.has_flag("iv_seen_" + eid):
			continue

		var cd_days: int = int(entry.get("cooldown_days", 0))
		if cd_days > 0 and (GameState.total_days - GameState.last_inner_voice_day) < cd_days:
			continue

		if GameState.total_days < int(entry.get("min_day", 0)):
			continue
		if entry.has("min_fame") and GameState.fan_reputation < float(entry["min_fame"]):
			continue
		if entry.has("min_stress") and GameState.stress < float(entry["min_stress"]):
			continue
		if bool(entry.get("require_debt", false)) and GameState.debt <= 0:
			continue
		if bool(entry.get("require_hangover", false)) and not bool(ctx.get("hangover", false)):
			continue
		if bool(entry.get("require_after_loss", false)) and not bool(ctx.get("after_loss", false)):
			continue
		if bool(entry.get("require_after_win", false)) and not bool(ctx.get("after_win", false)):
			continue

		var flags_ok: bool = true
		for rf in (entry.get("required_flags", []) as Array):
			if not GameState.has_flag(str(rf)):
				flags_ok = false
				break
		if not flags_ok:
			continue
		for ff in (entry.get("forbidden_flags", []) as Array):
			if GameState.has_flag(str(ff)):
				flags_ok = false
				break
		if not flags_ok:
			continue

		var prio: int = int(entry.get("priority", 10))
		if prio > best_prio:
			best_prio = prio
			best_entry = entry

	if not best_entry.is_empty():
		return best_entry.duplicate(true)

	if auto_sleep_only:
		return {}

	var ambient_list: Array = inner_voice_data.get("mirror_ambient", []) as Array
	if ambient_list.is_empty():
		return {}
	return (ambient_list[randi() % ambient_list.size()] as Dictionary).duplicate(true)

func pick_mirror_brush_reflection() -> Dictionary:
	# 1. Önce kırılma anı, maç sonu veya hangover varsa kesin olarak canlandır!
	var special: Dictionary = pick_inner_voice_reflection(true)
	if not special.is_empty():
		return special
	# 2. Uzun süre (4+ gün) hiç iç ses çıkmadıysa %20 ihtimalle kısa bir sakin gece düşüncesi belirsin
	if (GameState.total_days - GameState.last_inner_voice_day) >= 4 and randf() < 0.20:
		var ambient_list: Array = inner_voice_data.get("mirror_ambient", []) as Array
		if not ambient_list.is_empty():
			GameState.last_inner_voice_day = GameState.total_days
			return (ambient_list[randi() % ambient_list.size()] as Dictionary).duplicate(true)
	return {}

func clear_transient_bots() -> void:
	transient_bot_profiles.clear()

func create_procedural_bot_profile(
	seed_val: int,
	role_override: StringName = &"",
	country_code: String = ""
) -> NPCProfile:
	var cc: String = country_code if not country_code.is_empty() else GameState.current_country_code
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed_val) + 104729

	var temps: Array[StringName] = [&"arrogant", &"cheerful", &"calm", &"aggressive", &"introverted"]
	var ints: Array[StringName] = [&"nightlife", &"tactics", &"money", &"family", &"cars"]
	var phils: Array[StringName] = [&"hedonist", &"perfectionist", &"loyal", &"machiavellian", &"stoic"]

	var chosen_role: StringName = role_override
	if String(chosen_role).is_empty():
		var role_roll: int = rng.randi() % 100
		if role_roll < 38:
			chosen_role = &"local"
		elif role_roll < 65:
			chosen_role = &"fan"
		elif role_roll < 83:
			chosen_role = &"student"
		elif role_roll < 95:
			chosen_role = &"regular"
		else:
			chosen_role = &"elder"
	var chosen_temp: StringName = temps[rng.randi() % temps.size()]
	var chosen_int: StringName = ints[rng.randi() % ints.size()]
	var chosen_phil: StringName = phils[rng.randi() % phils.size()]

	var is_fem: bool = (rng.randi() % 2 == 1)
	if chosen_role == &"elder":
		is_fem = false

	var age_val: int = rng.randi_range(21, 48)
	if chosen_role == &"student":
		age_val = rng.randi_range(17, 22)
	elif chosen_role == &"elder":
		age_val = rng.randi_range(47, 64)

	var bot_name: String = NameGenerator.generate_seeded_person_name(cc, is_fem, seed_val, false)

	var palette: Array[Color] = [
		Color(0.28, 0.48, 0.72, 1.0),
		Color(0.72, 0.34, 0.38, 1.0),
		Color(0.32, 0.58, 0.42, 1.0),
		Color(0.68, 0.54, 0.28, 1.0),
		Color(0.46, 0.38, 0.64, 1.0),
		Color(0.26, 0.32, 0.40, 1.0),
		Color(0.62, 0.40, 0.30, 1.0)
	]
	var top_col: Color = palette[absi(seed_val) % palette.size()]
	var bot_col: Color = Color(0.20, 0.22, 0.30, 1.0) if (absi(seed_val) % 2 == 0) else Color(0.28, 0.24, 0.22, 1.0)
	var style: StringName = &"casual"
	if chosen_role == &"regular" or chosen_int == &"money":
		style = &"smart"
	elif chosen_role == &"elder" or chosen_int == &"tactics":
		style = &"coach"
	elif absi(seed_val) % 4 == 0:
		style = &"smart"

	var prof := NPCProfile.new()
	prof.id = StringName("bot_%d" % absi(seed_val))
	prof.full_name = bot_name
	prof.age = age_val
	prof.shirt_number = 0
	prof.temperament = chosen_temp
	prof.interest = chosen_int
	prof.philosophy = chosen_phil
	prof.role = chosen_role
	prof.is_football_world = false
	prof.affection = float(rng.randi_range(42, 58))
	prof.pitch_trust = 0.0
	prof.appearance = CharacterAppearance.create_random(top_col, bot_col, absi(seed_val), is_fem, style, true)
	if age_val >= 47:
		prof.appearance.hair_color_idx = 5
	var hw_roll: int = rng.randi() % 100
	match chosen_role:
		&"student":
			if hw_roll < 30:
				prof.appearance.headwear_id = &"backpack"
			elif hw_roll < 52:
				prof.appearance.headwear_id = &"headset"
			elif hw_roll < 68:
				prof.appearance.headwear_id = &"beanie"
		&"fan":
			if hw_roll < 36:
				prof.appearance.headwear_id = &"cap"
			elif hw_roll < 56:
				prof.appearance.headwear_id = &"beanie"
			elif hw_roll < 68:
				prof.appearance.headwear_id = &"bandana"
		&"local":
			if hw_roll < 14:
				prof.appearance.headwear_id = &"beanie"
			elif hw_roll < 26:
				prof.appearance.headwear_id = &"cap"
		&"elder":
			if not is_fem and hw_roll < 28:
				prof.appearance.beard_idx = 5 # Uzun kir sakal
	if is_fem and prof.appearance.accessory_idx == 0 and (rng.randi() % 100) < 32:
		prof.appearance.accessory_idx = 5 if (absi(seed_val) % 2 == 0) else 6
	transient_bot_profiles[prof.id] = prof
	return prof

func build_live_world_context(weather: String = "clear") -> Dictionary:
	var summary_low: String = GameState.last_match_summary.to_lower()
	var after_win: bool = summary_low.contains("galibiyet") or summary_low.contains("kazand") or summary_low.contains("zafer")
	var after_loss: bool = summary_low.contains("maglubiyet") or summary_low.contains("yenil") or summary_low.contains("kaybet")
	var is_night: bool = (GameState.current_time_minutes >= 20 * 60 or GameState.current_time_minutes < 6 * 60)
	var is_hangover: bool = GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")
	return {
		"after_win": after_win,
		"after_loss": after_loss,
		"high_fame": GameState.fan_reputation >= 65.0,
		"low_fame": GameState.fan_reputation <= 35.0,
		"hangover": is_hangover,
		"night": is_night,
		"rain": weather == "rain",
		"match_day": GameState.is_match_day(),
		"club_tier": GameState.current_club_tier
	}

func format_bot_text(raw: String, npc: NPCProfile = null) -> String:
	var vars: Dictionary = {
		"player": GameState.player_name,
		"player_name": GameState.player_name,
		"club": GameState.current_club_name,
		"club_name": GameState.current_club_name,
		"bot_name": npc.full_name if npc != null else "Kasabali"
	}
	return NameGenerator.format_template(raw, vars)

func pick_street_bark(npc: NPCProfile, context: Dictionary) -> String:
	if npc == null or bot_barks_data.is_empty():
		return ""
	var ctx_map: Dictionary = bot_barks_data.get("street_barks_by_context", {})
	var active_ctx_keys: Array[String] = []
	for k in ["hangover", "match_day", "after_win", "after_loss", "rain", "night", "high_fame", "low_fame"]:
		if bool(context.get(k, false)) and ctx_map.has(k):
			active_ctx_keys.append(k)

	var pool: Array = []
	var roll: float = randf()
	if not active_ctx_keys.is_empty() and roll < 0.36:
		var ck: String = active_ctx_keys[randi() % active_ctx_keys.size()]
		pool = ctx_map.get(ck, []) as Array
	elif roll < 0.78:
		var temp_map: Dictionary = bot_barks_data.get("street_barks_by_temperament", {})
		pool = temp_map.get(String(npc.temperament), []) as Array
	else:
		var int_map: Dictionary = bot_barks_data.get("street_barks_by_interest", {})
		pool = int_map.get(String(npc.interest), []) as Array

	if pool.is_empty():
		var fallback_map: Dictionary = bot_barks_data.get("street_barks_by_temperament", {})
		pool = fallback_map.get("calm", ["Selam."]) as Array
	if pool.is_empty():
		return ""
	var chosen: String = str(pool[randi() % pool.size()])
	return format_bot_text(chosen, npc)

func can_spawn_daily_street_event() -> bool:
	return (GameState.total_days - GameState.last_street_event_day) >= STREET_EVENT_COOLDOWN_DAYS

func get_street_event_by_id(event_id: String) -> Dictionary:
	if event_id.is_empty() or street_events_data.is_empty():
		return {}
	for ev_v in (street_events_data.get("events", []) as Array):
		if ev_v is Dictionary and str((ev_v as Dictionary).get("id", "")) == event_id:
			return (ev_v as Dictionary).duplicate(true)
	return {}

func apply_street_event_effects(effects: Dictionary, npc: NPCProfile = null) -> String:
	if effects.is_empty():
		return ""
	if effects.has("cash_delta"):
		GameState.modify_cash(int(effects["cash_delta"]))
	if effects.has("stamina_delta"):
		GameState.modify_stamina(float(effects["stamina_delta"]))
	if effects.has("stress_delta"):
		GameState.modify_stress(float(effects["stress_delta"]))
	if effects.has("sharpness_delta"):
		GameState.modify_sharpness(float(effects["sharpness_delta"]))
	if effects.has("fan_reputation_delta"):
		GameState.fan_reputation = clampf(GameState.fan_reputation + float(effects["fan_reputation_delta"]), 0.0, 100.0)
	if effects.has("media_reputation_delta"):
		GameState.media_reputation = clampf(GameState.media_reputation + float(effects["media_reputation_delta"]), 0.0, 100.0)
	if effects.has("locker_room_morale_delta"):
		GameState.locker_room_morale = clampf(GameState.locker_room_morale + float(effects["locker_room_morale_delta"]), 0.0, 100.0)
	if effects.has("flags_add") and effects["flags_add"] is Array:
		for fl in (effects["flags_add"] as Array):
			GameState.add_flag(str(fl))
	if effects.has("pc_news") and effects["pc_news"] is Dictionary:
		var pn: Dictionary = effects["pc_news"] as Dictionary
		GameState.add_pc_news(
			format_bot_text(str(pn.get("headline", "Kasaba Gundemi")), npc),
			format_bot_text(str(pn.get("body", "")), npc)
		)
	if effects.has("pc_social") and effects["pc_social"] is Dictionary:
		var ps: Dictionary = effects["pc_social"] as Dictionary
		GameState.add_pc_social(
			str(ps.get("author", "@KasabaGundem")),
			str(ps.get("tag", "#Sokak")),
			format_bot_text(str(ps.get("text", "")), npc)
		)
	GameState.player_resources_changed.emit()
	return str(effects.get("trigger_quest_id", ""))

func pick_street_event_for_bot(
	npc: NPCProfile,
	zone_id: String,
	context: Dictionary,
	excluded_ids: PackedStringArray = PackedStringArray()
) -> Dictionary:
	if npc == null or street_events_data.is_empty() or not can_spawn_daily_street_event():
		return {}
	var events_arr: Array = street_events_data.get("events", []) as Array
	if events_arr.is_empty():
		return {}

	var is_night: bool = bool(context.get("night", false))
	var fame: float = GameState.fan_reputation
	var tag_matches: Array[Dictionary] = []
	var generic_matches: Array[Dictionary] = []

	for ev_v in events_arr:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v as Dictionary
		if not str(ev.get("location_trigger", "")).is_empty():
			continue
		var eid: String = str(ev.get("id", ""))
		if eid.is_empty() or excluded_ids.has(eid):
			continue
		if bool(ev.get("once_per_save", true)) and GameState.story_flags.has("se_done_" + eid):
			continue
		if bool(ev.get("night_only", false)) and not is_night:
			continue
		if fame < float(ev.get("min_fame", 0.0)) or fame > float(ev.get("max_fame", 100.0)):
			continue

		var zones: Array = ev.get("zones", ["any"]) as Array
		if not zones.is_empty() and not zones.has("any") and not zones.has(zone_id):
			continue

		var flags_ok: bool = true
		for rf in (ev.get("required_flags", []) as Array):
			if not GameState.story_flags.has(str(rf)):
				flags_ok = false
				break
		if not flags_ok:
			continue
		for ff in (ev.get("forbidden_flags", []) as Array):
			if GameState.story_flags.has(str(ff)):
				flags_ok = false
				break
		if not flags_ok:
			continue

		var req_tags: Array = ev.get("required_tags_any", []) as Array
		if req_tags.is_empty():
			generic_matches.append(ev)
		else:
			var matched_tag: bool = false
			for t in req_tags:
				if npc.has_tag(StringName(str(t))):
					matched_tag = true
					break
			if matched_tag:
				tag_matches.append(ev)

	if not tag_matches.is_empty():
		return (tag_matches[randi() % tag_matches.size()] as Dictionary).duplicate(true)
	if not generic_matches.is_empty():
		return (generic_matches[randi() % generic_matches.size()] as Dictionary).duplicate(true)
	return {}

func get_tag_label(category: String, tag: StringName) -> String:
	var cat: Dictionary = personalities_data.get(category, {})
	var entry: Dictionary = cat.get(String(tag), {})
	return str(entry.get("label", String(tag)))

func is_fixed_anchor(npc_id: StringName) -> bool:
	return npc_id in FIXED_ANCHOR_IDS

func is_dynamic_cast(npc_id: StringName) -> bool:
	return npc_id in DYNAMIC_CAST_IDS

func _get_trait_value_for_cat(npc: NPCProfile, cat: String) -> StringName:
	match cat:
		"interest":
			return npc.interest
		"philosophy":
			return npc.philosophy
		_:
			return npc.temperament

func _ensure_trait_progress_entry(npc: NPCProfile) -> Dictionary:
	var key: String = String(npc.id)
	if not npc_trait_progress.has(key) or not (npc_trait_progress[key] is Dictionary):
		npc_trait_progress[key] = {
			"chats": 0,
			"base_affection": npc.affection,
			"stage": 0,
			"primary_cat": "temperament",
			"secondary_cat": "interest"
		}
	var entry: Dictionary = npc_trait_progress[key] as Dictionary
	if not entry.has("primary_cat"):
		entry["primary_cat"] = "temperament"
	return entry

func get_npc_trait_reveal_stage(npc: NPCProfile) -> int:
	if npc == null or npc.is_procedural_bot():
		return 0
	var entry: Dictionary = _ensure_trait_progress_entry(npc)
	var chats: int = int(entry.get("chats", 0))
	var base_aff: float = float(entry.get("base_affection", npc.affection))
	var stored_stage: int = clampi(int(entry.get("stage", 0)), 0, 2)
	var aff_gain: float = npc.affection - base_aff

	var computed: int = stored_stage
	if chats >= 1 or aff_gain >= 5.0 or npc.affection >= 68.0:
		computed = maxi(computed, 1)
	if chats >= 2 or aff_gain >= 12.0 or npc.affection >= 76.0:
		computed = maxi(computed, 2)

	if computed > stored_stage:
		entry["stage"] = computed
	return clampi(computed, 0, 2)

func record_npc_interaction(npc_id: StringName, weight: int = 1) -> Dictionary:
	var npc: NPCProfile = find_npc_by_id(npc_id)
	if npc == null or npc.is_procedural_bot():
		return { "changed": false, "stage": 0, "newly_unlocked": PackedStringArray() }
	var prev_stage: int = get_npc_trait_reveal_stage(npc)
	var entry: Dictionary = _ensure_trait_progress_entry(npc)
	entry["chats"] = int(entry.get("chats", 0)) + maxi(weight, 1)
	var new_stage: int = get_npc_trait_reveal_stage(npc)

	var newly_unlocked: PackedStringArray = PackedStringArray()
	if prev_stage < 1 and new_stage >= 1:
		var prim_cat: String = str(entry.get("primary_cat", "temperament"))
		if prim_cat not in ["temperament", "interest", "philosophy"]:
			prim_cat = "temperament"
		newly_unlocked.append(get_tag_label(prim_cat, _get_trait_value_for_cat(npc, prim_cat)))
	if prev_stage < 2 and new_stage >= 2:
		var sec_cat: String = str(entry.get("secondary_cat", "interest"))
		if sec_cat != "philosophy":
			sec_cat = "interest"
		newly_unlocked.append(get_tag_label(sec_cat, _get_trait_value_for_cat(npc, sec_cat)))

	if new_stage > prev_stage:
		relationships_changed.emit()

	return {
		"changed": new_stage > prev_stage,
		"stage": new_stage,
		"newly_unlocked": newly_unlocked
	}

func get_npc_trait_badge_info(npc: NPCProfile) -> Dictionary:
	if npc == null:
		return {
			"stage": 0,
			"trait1_unlocked": false,
			"trait2_unlocked": false,
			"trait1_label": "???",
			"trait2_label": "???",
			"trait1_raw": "",
			"trait2_raw": "",
			"primary_category": "temperament",
			"secondary_category": "interest",
			"summary_text": "??? · ???",
			"is_anchor": false,
			"is_dynamic": false
		}
	var entry: Dictionary = _ensure_trait_progress_entry(npc)
	var stage: int = get_npc_trait_reveal_stage(npc)
	var prim_cat: String = str(entry.get("primary_cat", "temperament"))
	if prim_cat not in ["temperament", "interest", "philosophy"]:
		prim_cat = "temperament"
	var sec_cat: String = str(entry.get("secondary_cat", "interest"))
	if sec_cat != "philosophy":
		sec_cat = "interest"
	var t1_raw: String = get_tag_label(prim_cat, _get_trait_value_for_cat(npc, prim_cat))
	var t2_raw: String = get_tag_label(sec_cat, _get_trait_value_for_cat(npc, sec_cat))
	var t1_lbl: String = t1_raw if stage >= 1 else "???"
	var t2_lbl: String = t2_raw if stage >= 2 else "???"
	return {
		"stage": stage,
		"trait1_unlocked": stage >= 1,
		"trait2_unlocked": stage >= 2,
		"trait1_label": t1_lbl,
		"trait2_label": t2_lbl,
		"trait1_raw": t1_raw,
		"trait2_raw": t2_raw,
		"primary_category": prim_cat,
		"secondary_category": sec_cat,
		"summary_text": "%s · %s" % [t1_lbl, t2_lbl],
		"is_anchor": is_fixed_anchor(npc.id),
		"is_dynamic": is_dynamic_cast(npc.id)
	}

func get_cast_discovery_stats() -> Dictionary:
	var revealed: int = 0
	var total: int = 0
	var seen: Dictionary = {}
	var track_ids: Array[StringName] = []
	for pid in GameState.ROMANCE_PARTNER_IDS:
		track_ids.append(pid)
	for cid in PHONE_CAST_ORDER:
		track_ids.append(cid)
	for tid in track_ids:
		if seen.has(tid):
			continue
		var n: NPCProfile = find_npc_by_id(tid)
		if n == null:
			continue
		seen[tid] = true
		total += 2
		revealed += get_npc_trait_reveal_stage(n)
	return {
		"revealed": revealed,
		"total": total
	}

func get_cast_dossier_summary() -> Dictionary:
	var capt: NPCProfile = find_npc_by_id(&"capt_main")
	var chair: NPCProfile = find_npc_by_id(&"chairman_main")
	var m7: NPCProfile = find_npc_by_id(&"mate_nightlife")
	var m9: NPCProfile = find_npc_by_id(&"mate_striker")
	var m8: NPCProfile = find_npc_by_id(&"mate_mid")
	var capt_n: String = capt.full_name.split(" (")[0] if capt != null else "Kaptan"
	var chair_n: String = chair.full_name.split(" (")[0] if chair != null else "Baskan"
	var mate_names: PackedStringArray = PackedStringArray()
	for m in [m7, m8, m9]:
		if m != null:
			mate_names.append("#%d %s" % [m.shirt_number, m.full_name.split(" (")[0]])
	var stats: Dictionary = get_cast_discovery_stats()
	var mate_line: String = ", ".join(mate_names)
	var body_txt: String = (
		"Bu kariyere ozel soyunma odasi ve kasaba kadron cekildi (Kod #%s). "
		+ "Kaptan %s, Baskan %s ve takim arkadaslarin (%s) her oyunda farkli 2 karakteristik ozellikle gelir. "
		+ "Sohbet edip iliskini ilerlettikce Telefon [P] > Iliski sekmesinde gizli ozellikleri acilir!"
	) % [cast_code, capt_n, chair_n, mate_line]
	return {
		"cast_seed": cast_seed,
		"cast_code": cast_code,
		"captain_name": capt_n,
		"chairman_name": chair_n,
		"teammate_names": mate_names,
		"revealed": int(stats["revealed"]),
		"total": int(stats["total"]),
		"title": "Kadro Dosyasi (#%s)" % cast_code,
		"body": body_txt
	}

func sync_cast_dossier_message() -> void:
	if GameState == null or npcs.is_empty():
		return
	var dossier: Dictionary = get_cast_dossier_summary()
	var entry: Dictionary = {
		"id": "cast_dossier",
		"sender": "Kulup Scout Masasi",
		"title": str(dossier["title"]),
		"text": str(dossier["body"]),
		"day": 1
	}
	for i in range(GameState.pc_messages.size()):
		var mv: Variant = GameState.pc_messages[i]
		if mv is Dictionary and str((mv as Dictionary).get("id", "")) == "cast_dossier":
			GameState.pc_messages[i] = entry
			return
	if GameState.pc_messages.is_empty():
		GameState.pc_messages.append(entry)
	else:
		GameState.pc_messages.insert(1, entry)

func to_save_dict() -> Dictionary:
	var npcs_arr: Array[Dictionary] = []
	for n in npcs:
		npcs_arr.append(n.to_dict())
	var prog_out: Dictionary = {}
	for k in npc_trait_progress.keys():
		var ev: Variant = npc_trait_progress[k]
		if ev is Dictionary:
			var ed: Dictionary = ev as Dictionary
			prog_out[str(k)] = {
				"chats": int(ed.get("chats", 0)),
				"base_affection": float(ed.get("base_affection", 50.0)),
				"stage": clampi(int(ed.get("stage", 0)), 0, 2),
				"primary_cat": str(ed.get("primary_cat", "temperament")),
				"secondary_cat": str(ed.get("secondary_cat", "interest"))
			}
	var gq_arr: Array[String] = []
	for qid in guaranteed_quest_ids:
		gq_arr.append(qid)
	return {
		"cast_seed": cast_seed,
		"cast_code": cast_code,
		"guaranteed_quest_ids": gq_arr,
		"npc_trait_progress": prog_out,
		"npcs": npcs_arr
	}

func from_save_dict(d: Dictionary, country_code: String = "") -> bool:
	if d.is_empty():
		return false
	var raw_npcs: Variant = d.get("npcs", [])
	if not (raw_npcs is Array) or (raw_npcs as Array).is_empty():
		return false

	var restored: Array[NPCProfile] = []
	for item_v in (raw_npcs as Array):
		if item_v is Dictionary:
			var prof: NPCProfile = NPCProfile.from_dict(item_v as Dictionary)
			if not String(prof.id).is_empty():
				restored.append(prof)
	if restored.is_empty():
		return false

	npcs = restored
	cast_seed = int(d.get("cast_seed", 47209))
	var saved_code: String = str(d.get("cast_code", "")).strip_edges()
	cast_code = saved_code if not saved_code.is_empty() else ("%04X" % (cast_seed & 0xFFFF))

	guaranteed_quest_ids = PackedStringArray()
	var gq_v: Variant = d.get("guaranteed_quest_ids", [])
	if gq_v is Array:
		for q_v in (gq_v as Array):
			var qs: String = str(q_v).strip_edges()
			if not qs.is_empty():
				guaranteed_quest_ids.append(qs)

	npc_trait_progress.clear()
	var prog_v: Variant = d.get("npc_trait_progress", {})
	if prog_v is Dictionary:
		for k in (prog_v as Dictionary).keys():
			var ev: Variant = (prog_v as Dictionary)[k]
			if ev is Dictionary:
				var ed: Dictionary = ev as Dictionary
				npc_trait_progress[str(k)] = {
					"chats": int(ed.get("chats", 0)),
					"base_affection": float(ed.get("base_affection", 50.0)),
					"stage": clampi(int(ed.get("stage", 0)), 0, 2),
					"primary_cat": str(ed.get("primary_cat", "temperament")),
					"secondary_cat": str(ed.get("secondary_cat", "interest"))
				}

	var cc: String = country_code if not country_code.is_empty() else GameState.current_country_code
	ensure_club_secretary(cc)
	ensure_realtor(cc)
	ensure_bistro_host(cc)
	ensure_father(cc)
	for n in npcs:
		_ensure_trait_progress_entry(n)

	relationships_changed.emit()
	return true

func get_average_team_pitch_trust() -> int:
	var sum: float = 0.0
	var count: int = 0
	for npc in npcs:
		if npc.role == &"teammate" or npc.role == &"captain":
			sum += npc.pitch_trust
			count += 1
	if count == 0:
		return 65
	return clampi(roundi(sum / float(count)), 10, 100)

func reset_reaction_history() -> void:
	_recent_reaction_keys.clear()

func build_reaction_world_context(extra: Dictionary = {}) -> Dictionary:
	var summary_low: String = GameState.last_match_summary.to_lower()
	var after_win: bool = summary_low.contains("galibiyet") or summary_low.contains("kazand") or summary_low.contains("zafer")
	var after_loss: bool = summary_low.contains("maglubiyet") or summary_low.contains("yenil") or summary_low.contains("kaybet")
	var is_night: bool = (GameState.current_time_minutes >= 20 * 60 or GameState.current_time_minutes < 6 * 60)
	var is_hangover: bool = GameState.has_status(&"HangoverActive") or GameState.has_status(&"Hangover")
	var sj_active: bool = (
		GameState.side_job_spotted_day >= 0
		and (GameState.total_days - GameState.side_job_spotted_day) <= 2
		and not GameState.side_job_spotted_venue.is_empty()
	)
	var latest_headline: String = ""
	if not GameState.pc_news.is_empty():
		var latest_v: Variant = GameState.pc_news[0]
		if latest_v is Dictionary:
			latest_headline = str((latest_v as Dictionary).get("headline", "")).strip_edges()

	var style_label: String = "Dengeli"
	match GameState.manager_style:
		MatchEvaluator.ManagerStyle.TIKI_TAKA:
			style_label = "Tiki-Taka (Pas)"
		MatchEvaluator.ManagerStyle.DIRECT_COUNTER:
			style_label = "Dikey / Kontra"
		MatchEvaluator.ManagerStyle.FREE_FLAIR:
			style_label = "Ozgur Yildiz"

	var ctx: Dictionary = {
		"player_name": GameState.player_name,
		"club_name": GameState.current_club_name,
		"club_tier": GameState.current_club_tier,
		"opponent": GameState.next_opponent_name,
		"match_echo": GameState.last_match_echo,
		"is_echo_day": GameState.is_echo_day(),
		"after_win": after_win,
		"after_loss": after_loss,
		"media_reputation": GameState.media_reputation,
		"fan_reputation": GameState.fan_reputation,
		"manager_trust": GameState.manager_trust,
		"locker_room_morale": GameState.locker_room_morale,
		"side_job_spotted": sj_active,
		"side_job_venue": GameState.side_job_spotted_venue,
		"injured": GameState.is_injured(),
		"injured_days_left": GameState.injured_days_left,
		"hangover": is_hangover,
		"pending_rescuer_reaction": GameState.pending_rescuer_reaction,
		"last_rescuer_id": GameState.last_rescuer_id,
		"latest_headline": latest_headline,
		"tactic": GameState.get_tactic_display_name(),
		"tactic_id": GameState.active_match_tactic,
		"squad_role": GameState.get_squad_role(),
		"coach_style": style_label,
		"stamina": roundi(GameState.current_stamina),
		"stress": GameState.stress,
		"is_night": is_night,
		"total_days": GameState.total_days,
		"season": GameState.season,
		"week": GameState.week
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	return ctx

func generate_world_reaction(npc: NPCProfile, extra_ctx: Dictionary = {}) -> Dictionary:
	if npc == null:
		return {}
	return DialogueReactionEngine.build_world_reaction(npc, build_reaction_world_context(extra_ctx), _recent_reaction_keys)

func generate_npc_reaction(npc: NPCProfile, extra_ctx: Dictionary = {}, kind_override: String = "") -> Dictionary:
	return DialogueReactionEngine.build_npc_reaction(npc, build_reaction_world_context(extra_ctx), _recent_reaction_keys, kind_override)

func generate_coach_talk(extra_ctx: Dictionary = {}) -> String:
	var coach_npc: NPCProfile = find_npc_by_id(&"coach_main")
	var res: Dictionary = DialogueReactionEngine.build_coach_talk(coach_npc, build_reaction_world_context(extra_ctx), _recent_reaction_keys)
	return str(res.get("line", ""))

func generate_nightclub_drink_reaction(npc: NPCProfile, extra_ctx: Dictionary = {}) -> String:
	var merged_extra: Dictionary = extra_ctx.duplicate(true)
	merged_extra["is_nightclub_guest"] = true
	var res: Dictionary = DialogueReactionEngine.build_nightclub_drink_reaction(npc, build_reaction_world_context(merged_extra), _recent_reaction_keys)
	return str(res.get("line", ""))
