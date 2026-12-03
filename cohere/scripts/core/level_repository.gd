class_name LevelRepository
extends RefCounted

## Loads authored data-driven levels from res://data/levels/levels.json.

const LEVELS_PATH := "res://data/levels/levels.json"

static var _cached_levels: Array[Dictionary] = []


static func reload() -> void:
	_cached_levels.clear()
	if not FileAccess.file_exists(LEVELS_PATH):
		push_error("LevelRepository: missing %s" % LEVELS_PATH)
		return
	var text: String = FileAccess.get_file_as_string(LEVELS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("LevelRepository: invalid JSON root in %s" % LEVELS_PATH)
		return
	var root: Dictionary = parsed
	var raw_levels: Array = root.get("levels", [])
	for i in raw_levels.size():
		var entry: Dictionary = raw_levels[i]
		_cached_levels.append(LevelSchema.normalize_level(entry, i + 1))


static func count() -> int:
	if _cached_levels.is_empty():
		reload()
	return _cached_levels.size()


static func get_level(index: int) -> Dictionary:
	if _cached_levels.is_empty():
		reload()
	if _cached_levels.is_empty():
		return {}
	var safe_idx: int = clampi(index, 0, _cached_levels.size() - 1)
	return _cached_levels[safe_idx].duplicate(true)


static func get_all_levels() -> Array[Dictionary]:
	if _cached_levels.is_empty():
		reload()
	var out: Array[Dictionary] = []
	for lvl in _cached_levels:
		out.append(lvl.duplicate(true))
	return out
