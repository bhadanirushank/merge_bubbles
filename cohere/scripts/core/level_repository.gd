class_name LevelRepository
extends RefCounted

## Loads authored data-driven levels from res://data/levels/levels.json.
## Parses JSON once and lazily normalizes individual levels on demand so
## catalogs with 2,350+ levels open cleanly with minimal startup overhead.

const LEVELS_PATH := "res://data/levels/levels.json"

static var _raw_levels: Array = []
static var _cached_by_index: Dictionary = {}


static func reload() -> void:
	_raw_levels.clear()
	_cached_by_index.clear()
	if not FileAccess.file_exists(LEVELS_PATH):
		push_error("LevelRepository: missing %s" % LEVELS_PATH)
		return
	var text: String = FileAccess.get_file_as_string(LEVELS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("LevelRepository: invalid JSON root in %s" % LEVELS_PATH)
		return
	var root: Dictionary = parsed
	var raw_levels: Variant = root.get("levels", [])
	if raw_levels is Array:
		_raw_levels = raw_levels


static func count() -> int:
	if _raw_levels.is_empty():
		reload()
	return _raw_levels.size()


static func get_level(index: int) -> Dictionary:
	if _raw_levels.is_empty():
		reload()
	if _raw_levels.is_empty():
		return {}
	var safe_idx: int = clampi(index, 0, _raw_levels.size() - 1)
	if not _cached_by_index.has(safe_idx):
		var entry: Dictionary = _raw_levels[safe_idx]
		_cached_by_index[safe_idx] = LevelSchema.normalize_level(entry, safe_idx + 1)
	return (_cached_by_index[safe_idx] as Dictionary).duplicate(true)


static func get_all_levels() -> Array[Dictionary]:
	if _raw_levels.is_empty():
		reload()
	var out: Array[Dictionary] = []
	for i in _raw_levels.size():
		out.append(get_level(i))
	return out
