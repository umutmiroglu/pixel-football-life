class_name SaveManager
extends RefCounted

# GDD 1.1: Stardew Kayıt Felsefesi — Tek slota yalnızca gün sonu uyunduğunda
# .tmp -> .bak -> .json çift katmanlı atomik otomatik kayıt ve v1 -> v2 şema göçü.
const SAVE_PATH: String = "user://career_save.json"
const SAVE_SCHEMA_VERSION: int = 2

static func save_career(payload: Dictionary) -> bool:
	return save_career_to_path(payload, SAVE_PATH)

static func save_career_to_path(payload: Dictionary, target_path: String) -> bool:
	var out: Dictionary = payload.duplicate(true)
	out["schema_version"] = SAVE_SCHEMA_VERSION
	out["saved_at_unix"] = int(Time.get_unix_time_from_system())

	var json_str: String = JSON.stringify(out, "\t")
	var tmp_path: String = target_path + ".tmp"
	var bak_path: String = target_path + ".bak"

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: gecici kayit dosyasi acilamadi: %s" % tmp_path)
		return false
	var wrote_ok: bool = f.store_string(json_str)
	f.flush()
	f.close()
	if not wrote_ok:
		push_error("SaveManager: gecici kayit dosyasina yazma basarisiz: %s" % tmp_path)
		var abs_bad_tmp: String = ProjectSettings.globalize_path(tmp_path)
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_bad_tmp)
		return false

	# Yazılan .tmp dosyasının bozulmamış JSON olduğunu doğrulamadan asıl kayda dokunma
	var verify_txt: String = FileAccess.get_file_as_string(tmp_path)
	var verify_json := JSON.new()
	if verify_json.parse(verify_txt) != OK or not (verify_json.data is Dictionary):
		push_error("SaveManager: yazilan gecici dosya JSON dogrulamasindan gecemedi.")
		return false

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(target_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)

	# Mevcut sağlam kaydı önce .bak olarak yedekle; Windows'ta asla diskte 0 geçerli dosya kalmasın
	if FileAccess.file_exists(target_path):
		var cur_res: Dictionary = _try_read_file(target_path)
		if str(cur_res.get("status", "")) == "ok":
			var bak_err: Error = DirAccess.copy_absolute(abs_dst, abs_bak)
			if bak_err != OK:
				push_warning("SaveManager: .bak yedegi olusturulamadi (err=%d)" % int(bak_err))

	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		if FileAccess.file_exists(target_path):
			DirAccess.remove_absolute(abs_dst)
		err = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err != OK and FileAccess.file_exists(bak_path):
			DirAccess.copy_absolute(abs_bak, abs_dst)
	return err == OK

static func has_save(target_path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(target_path) or FileAccess.file_exists(target_path + ".bak")

static func load_career() -> Dictionary:
	return load_career_from_path(SAVE_PATH)

static func load_career_from_path(target_path: String) -> Dictionary:
	var primary: Dictionary = _try_read_file(target_path)
	var p_status: String = str(primary.get("status", "missing"))
	if p_status == "ok":
		return primary["data"] as Dictionary
	if p_status == "future_version":
		push_warning("SaveManager: kayit dosyasi daha yeni bir oyun surumune ait (v%d > v%d); yuklenmedi." % [
			int(primary.get("version", 0)),
			SAVE_SCHEMA_VERSION
		])
		return {}

	var bak_path: String = target_path + ".bak"
	if FileAccess.file_exists(bak_path):
		var backup: Dictionary = _try_read_file(bak_path)
		if str(backup.get("status", "")) == "ok":
			push_warning("SaveManager: ana kayit okunamadi (%s); .bak yedeginden otomatik kurtarildi." % p_status)
			var data: Dictionary = backup["data"] as Dictionary
			data["_recovered_from_backup"] = true
			return data
	return {}

static func get_save_metadata(target_path: String = SAVE_PATH) -> Dictionary:
	var data: Dictionary = load_career_from_path(target_path)
	if data.is_empty():
		return {}
	return {
		"player_name": str(data.get("player_name", "Oyuncu")),
		"current_club_name": str(data.get("current_club_name", "Kulup")),
		"season": int(data.get("season", 1)),
		"week": int(data.get("week", 1)),
		"cash": int(data.get("cash", 0)),
		"schema_version": int(data.get("schema_version", SAVE_SCHEMA_VERSION)),
		"saved_at_unix": int(data.get("saved_at_unix", 0)),
		"recovered_from_backup": bool(data.get("_recovered_from_backup", false))
	}

static func _try_read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return { "status": "missing" }
	var txt: String = FileAccess.get_file_as_string(path)
	if txt.strip_edges().is_empty():
		return { "status": "empty" }
	var json := JSON.new()
	if json.parse(txt) != OK or not (json.data is Dictionary):
		return { "status": "invalid_json" }
	var raw: Dictionary = json.data as Dictionary
	if not raw.has("player_name") and not raw.has("season"):
		return { "status": "missing_core_fields" }

	var ver: int = int(raw.get("schema_version", 1))
	if ver < 1:
		return { "status": "invalid_version", "version": ver }
	if ver > SAVE_SCHEMA_VERSION:
		return { "status": "future_version", "version": ver }

	var migrated: Dictionary = _migrate_payload(raw, ver)
	return { "status": "ok", "data": migrated }

static func _migrate_payload(raw: Dictionary, from_version: int) -> Dictionary:
	var data: Dictionary = raw.duplicate(true)
	var ver: int = from_version
	while ver < SAVE_SCHEMA_VERSION:
		if ver == 1:
			data = _migrate_v1_to_v2(data)
			ver = 2
		else:
			break
	data["schema_version"] = SAVE_SCHEMA_VERSION
	return data

static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
	var st_v: Variant = data.get("spiral_trackers", {})
	var st: Dictionary = {
		"gambling_losses_streak": 0,
		"late_nights_this_week": 0,
		"clean_discipline_weeks": 0,
		"debt_overdue_weeks": 0
	}
	if st_v is Dictionary:
		for sk in (st_v as Dictionary).keys():
			st[str(sk)] = int((st_v as Dictionary)[sk])
	data["spiral_trackers"] = st

	if not data.has("equipped_boots"):
		data["equipped_boots"] = ""
	if not data.has("earned_trophies") or not (data["earned_trophies"] is Array):
		data["earned_trophies"] = []
	if not data.has("last_match_echo"):
		data["last_match_echo"] = ""
	if not data.has("active_training_clash") or not (data["active_training_clash"] is Dictionary):
		data["active_training_clash"] = {}
	if not data.has("saved_at_unix"):
		data["saved_at_unix"] = 0
	data["schema_version"] = 2
	return data
