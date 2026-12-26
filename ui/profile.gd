extends RefCounted

const PlayerName = preload("res://core/player_name.gd")
const SCORE_TABLE := "ranks_combo"
const PATH := "user://heavy_wallet_profile.cfg"
var data := ConfigFile.new()
var storage_path: String


func _init(path: String = PATH) -> void:
	storage_path = path
	var error := data.load(storage_path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("讀取本機遊戲資料失敗")


func save() -> void:
	if data.save(storage_path) != OK:
		push_warning("無法儲存遊戲資料")


func nickname() -> String:
	return data.get_value("player", "nickname", "")


func set_nickname(raw: String) -> bool:
	var parsed := PlayerName.inspect(raw)
	if not parsed.valid:
		return false
	if parsed.value != nickname():
		data.set_value("player", "nickname", parsed.value)
		save()
	return true


func language() -> String:
	return "en" if data.get_value("settings", "language", "zh_TW") == "en" else "zh_TW"


func set_language(locale: String) -> void:
	if locale in ["zh_TW", "en"] and language() != locale:
		data.set_value("settings", "language", locale)
		save()


func enabled(key: String) -> bool:
	return data.get_value("settings", key, true)


func toggle(key: String) -> void:
	data.set_value("settings", key, not enabled(key))
	save()


func tutorial_finished() -> bool:
	return data.get_value("tutorial", "finished", false)


func asked() -> bool:
	return tutorial_finished() or data.get_value("tutorial", "asked", false)


func acknowledge_prompt() -> void:
	if asked():
		return
	data.set_value("tutorial", "asked", true)
	save()


func complete_tutorial() -> void:
	if tutorial_finished():
		return
	data.set_value("tutorial", "asked", true)
	data.set_value("tutorial", "finished", true)
	save()


func unlocked() -> int:
	return clampi(data.get_value("progress", "unlocked", 1), 1, 4)


func has_legacy_scores() -> bool:
	return data.has_section("ranks")


func ranks(stage: int, hard: bool, legacy := false) -> Array:
	return data.get_value("ranks" if legacy else SCORE_TABLE, "%d_%d" % [stage, int(hard)], [])


# Each nonempty basic leaderboard proves at least one clear, including old saves.
func hard_unlocked() -> bool:
	for stage in range(1, 5):
		if ranks(stage, false).is_empty() and ranks(stage, false, true).is_empty():
			return false
	return true


func record_clear(stage: int, hard: bool, points: int, remaining: float) -> void:
	var entries := ranks(stage, hard)
	var entry := {"nickname": nickname(), "points": points, "seconds": remaining, "date": Time.get_date_string_from_system()}
	var pos := 0
	for old in entries:
		if points > old.points or (points == old.points and remaining > old.seconds):
			break
		pos += 1
	entries.insert(pos, entry)
	data.set_value(SCORE_TABLE, "%d_%d" % [stage, int(hard)], entries.slice(0, 5))
	data.set_value("progress", "unlocked", maxi(unlocked(), mini(stage + 1, 4)))
	save()
