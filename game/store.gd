extends RefCounted

const SLOT := "user://pinball_test"
const PREVIOUS_SLOT := "user://saltwind"
const Odds := preload("res://gacha/draw.gd")

static func empty() -> Dictionary:
	return {"schema": 1, "run": {}, "history": [], "gacha_credits": 1500, "gacha_owned": {}, "gacha_serial": 0}

# JSON numbers load as floats. Keep the same whole-stone balance that the
# draw calculation accepts, including receipts copied from a previous slot.
static func _whole_stones(data: Dictionary) -> void:
	data.gacha_credits = int(data.get("gacha_credits",1500))
	if data.has("gacha_pity"): data.gacha_pity=Odds.pity(data)
	if data.has("gacha_first_ten"): data.gacha_first_ten=Odds.first_ten(data)
	for field: String in ["gacha_vouchers","gacha_serial","drill_records","merchant_investment"]:
		if not data.has(field): continue
		var amount: Variant=data[field]
		if amount is int or amount is float: data[field]=clampi(int(amount),0,2147483647)
		else: data[field]=0
	for entry in data.get("history",[]):
		if entry is Dictionary and entry.has("guidestones"):
			entry.guidestones = int(entry.guidestones)

static func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not value is Dictionary or value.get("schema",0)!=1: return {}
	if not value.get("run") is Dictionary or not value.get("history") is Array: return {}
	if not value.get("gacha_owned",{}) is Dictionary: return {}
	var run: Dictionary = value.run
	if not run.is_empty() and (not run.get("team") is Array or not run.get("phase") is String):
		return {}
	_whole_stones(value)
	return value

static func read(slot: String = SLOT) -> Dictionary:
	var primary := read_file(slot + ".json")
	if not primary.is_empty():
		return primary
	var backup := read_file(slot + ".backup.json")
	if not backup.is_empty():
		return backup
	if slot == SLOT:
		# Copy profile progress only. Leave the original expedition and roster in the legacy slot.
		var previous := OS.get_user_data_dir().get_base_dir().path_join("盐风信标 · 独立原型/saltwind")
		for base in [PREVIOUS_SLOT, previous]:
			for suffix in [".json", ".backup.json"]:
				var legacy := read_file(base + suffix)
				if not legacy.is_empty():
					return test_profile_from(legacy)
	return empty()

static func test_profile_from(legacy: Dictionary) -> Dictionary:
	var result := empty()
	for key in ["gacha_credits", "gacha_owned", "gacha_serial", "gacha_seed", "gacha_pity", "gacha_first_ten", "gacha_vouchers", "field_service", "training", "drill_records", "merchant_investment", "lineups", "pins", "history", "deepest_floor", "discovered_relics", "muted", "briefing_read"]:
		if legacy.has(key):
			result[key] = legacy[key]
	var copy := result.duplicate(true)
	for key in ["base_volume", "battle_volume", "music_volume", "sfx_volume"]:
		if legacy.has(key): copy[key] = legacy[key]
	_whole_stones(copy)
	return copy

static func save(data: Dictionary, slot: String = SLOT) -> bool:
	var primary := slot + ".json"
	var temp := slot + ".writing.json"
	var backup_path := slot + ".backup.json"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	_whole_stones(data)
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or read_file(temp).is_empty():
		return false
	var current := ProjectSettings.globalize_path(primary)
	var backup := ProjectSettings.globalize_path(backup_path)
	if not read_file(primary).is_empty():
		if DirAccess.rename_absolute(current, backup) != OK:
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), current) == OK:
		return true
	if not FileAccess.file_exists(primary) and FileAccess.file_exists(backup_path):
		DirAccess.copy_absolute(backup, current)
	return false
