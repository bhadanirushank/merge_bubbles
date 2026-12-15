class_name LevelRepository
extends RefCounted

## Loads authored data-driven levels from res://data/levels/levels.json.
## Parses JSON once and lazily normalizes individual levels on demand so
## catalogs with 2,350+ levels open cleanly with minimal startup overhead.

const LEVELS_PATH := "res://data/levels/levels.json"

static var _raw_levels: Array = []
static var _cached_by_index: Dictionary = {}
static var _map_summary_cache: Dictionary = {}


static func reload() -> void:
	_raw_levels.clear()
	_cached_by_index.clear()
	_map_summary_cache.clear()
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


static func get_level_map_summary(index: int) -> Dictionary:
	if _raw_levels.is_empty():
		reload()
	if _raw_levels.is_empty():
		return {}
	var safe_idx: int = clampi(index, 0, _raw_levels.size() - 1)
	if _map_summary_cache.has(safe_idx):
		return _map_summary_cache[safe_idx] as Dictionary
	var entry: Dictionary = _raw_levels[safe_idx]
	var mods: Variant = entry.get("modifiers", {})
	var chain_cnt := 0
	if mods is Dictionary:
		for wk in (mods as Dictionary).keys():
			var m_item: Variant = (mods as Dictionary)[wk]
			if m_item is Dictionary:
				var d := m_item as Dictionary
				if str(d.get("kind", "")) == "chain_lock" or int(d.get("chain_lock_count", 0)) > 0:
					chain_cnt += 1
	var rescue_v: Variant = entry.get("rescue", {})
	var has_rescue := false
	var rescue_req := 0
	if rescue_v is Dictionary and bool((rescue_v as Dictionary).get("enabled", false)):
		var targs: Variant = (rescue_v as Dictionary).get("targets", [])
		if targs is Array and not (targs as Array).is_empty():
			has_rescue = true
			for rt in (targs as Array):
				if rt is Dictionary:
					rescue_req = maxi(rescue_req, int((rt as Dictionary).get("required_categories", (rt as Dictionary).get("required", 1))))
	var capsules_v: Variant = entry.get("capsules", [])
	var capsule_count := 0
	var capsule_words_count := 0
	if capsules_v is Array:
		capsule_count = (capsules_v as Array).size()
		for c_item in (capsules_v as Array):
			if c_item is Dictionary:
				var cw_v: Variant = (c_item as Dictionary).get("words", [])
				if cw_v is Array:
					capsule_words_count += (cw_v as Array).size()
	var sets_v: Variant = entry.get("sets", [])
	var fallback_goal: int = (sets_v as Array).size() if sets_v is Array else 1
	var summary := {
		"level_num": safe_idx + 1,
		"goal": int(entry.get("goal", fallback_goal)),
		"moves": int(entry.get("moves", 20)),
		"has_chain_lock": chain_cnt > 0,
		"chain_count": chain_cnt,
		"has_rescue": has_rescue,
		"rescue_required": rescue_req,
		"has_capsules": capsule_count > 0,
		"capsule_count": capsule_count,
		"capsule_words_count": capsule_words_count,
		"tutorial_id": str(entry.get("tutorial_id", "")),
	}
	_map_summary_cache[safe_idx] = summary
	return summary


static func get_all_levels() -> Array[Dictionary]:
	if _raw_levels.is_empty():
		reload()
	var out: Array[Dictionary] = []
	for i in _raw_levels.size():
		out.append(get_level(i))
	return out
