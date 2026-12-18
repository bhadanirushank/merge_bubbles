class_name RosterService
extends RefCounted

## Phase 9 Ark Roster catalog & territory friend join rules (spec §6.8).
## Maps all 30 territories 1:1 to their MascotCatalog friends and deterministic perks.

const DATA_PATH := "res://ark/data/friends.json"

static var _friends_cache: Array[Dictionary] = []
static var _by_mascot: Dictionary = {}
static var _by_start_level: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _friends_cache.is_empty():
		return
	if not FileAccess.file_exists(DATA_PATH):
		return
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var j := JSON.new()
	if j.parse(raw) != OK or not (j.data is Dictionary):
		return
	var arr: Variant = (j.data as Dictionary).get("friends", [])
	if not (arr is Array):
		return
	for item in (arr as Array):
		if not (item is Dictionary):
			continue
		var d := (item as Dictionary).duplicate(true)
		var mid := str(d.get("mascot_id", ""))
		var sl := int(d.get("start_level", 0))
		if mid == "":
			continue
		_friends_cache.append(d)
		_by_mascot[mid] = d
		if sl > 0:
			_by_start_level[sl] = d


static func get_all_friends() -> Array[Dictionary]:
	_ensure_loaded()
	var out: Array[Dictionary] = []
	for item in _friends_cache:
		out.append(item.duplicate(true))
	return out


static func get_friend(mascot_id: String) -> Dictionary:
	_ensure_loaded()
	if _by_mascot.has(mascot_id):
		return (_by_mascot[mascot_id] as Dictionary).duplicate(true)
	return {}


static func get_friend_for_start_level(level_num: int) -> Dictionary:
	_ensure_loaded()
	if _by_start_level.has(level_num):
		return (_by_start_level[level_num] as Dictionary).duplicate(true)
	return {}


static func is_unlocked(state: Dictionary, mascot_id: String) -> bool:
	var roster: Variant = state.get("roster", [])
	if roster is Array:
		return (roster as Array).has(mascot_id)
	return false


static func try_welcome_territory_friend(state: Dictionary, level_num: int) -> Dictionary:
	_ensure_loaded()
	var friend := get_friend_for_start_level(level_num)
	if friend.is_empty():
		return {"joined": false}
	var mid := str(friend.get("mascot_id", ""))
	if mid == "":
		return {"joined": false}

	var roster: Array = (state.get("roster", []) as Array).duplicate() if state.get("roster") is Array else []
	if roster.has(mid):
		return {"joined": false, "already_unlocked": true, "mascot_id": mid}

	roster.append(mid)
	state["roster"] = roster

	var r_log: Dictionary = (state.get("rescue_log", {}) as Dictionary).duplicate(true) if state.get("rescue_log") is Dictionary else {
		"total_rescued": 0,
		"by_species": {},
		"by_realm": {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0},
		"friends_joined": [],
	}
	var joined_arr: Array = (r_log.get("friends_joined", []) as Array).duplicate() if r_log.get("friends_joined") is Array else []
	if not joined_arr.has(mid):
		joined_arr.append(mid)
	r_log["friends_joined"] = joined_arr
	var kingdom := str(friend.get("kingdom", "ocean"))
	if not (r_log.get("by_realm") is Dictionary):
		r_log["by_realm"] = {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0}
	var by_r: Dictionary = r_log["by_realm"]
	by_r[kingdom] = int(by_r.get(kingdom, 0)) + 1
	r_log["by_realm"] = by_r
	state["rescue_log"] = r_log

	if str(state.get("companion", "")) == "":
		state["companion"] = mid
		state["companion_perk"] = friend.duplicate(true)

	return {
		"joined": true,
		"mascot_id": mid,
		"name": str(friend.get("name", "")),
		"territory_name": str(friend.get("territory_name", "")),
		"kingdom": kingdom,
		"perk_label": str(friend.get("perk_label", "")),
		"friend": friend,
	}


static func get_roster_entries(state: Dictionary, kingdom_filter: String = "all") -> Array[Dictionary]:
	_ensure_loaded()
	var roster: Array = state.get("roster", []) if state.get("roster") is Array else []
	var active_comp := str(state.get("companion", ""))
	var kf := kingdom_filter.to_lower()
	var out: Array[Dictionary] = []
	for item in _friends_cache:
		var kd := str(item.get("kingdom", "ocean"))
		if kf != "" and kf != "all" and kd != kf:
			continue
		var mid := str(item.get("mascot_id", ""))
		var d := item.duplicate(true)
		d["unlocked"] = roster.has(mid)
		d["is_companion"] = (mid == active_comp and roster.has(mid))
		out.append(d)
	return out


static func get_unlocked_friends(state: Dictionary, limit: int = 0) -> Array[Dictionary]:
	var entries := get_roster_entries(state, "all")
	var out: Array[Dictionary] = []
	for e in entries:
		if bool(e.get("unlocked", false)):
			out.append(e)
	# Put active companion first so it's always featured on the Ark deck
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ac := bool(a.get("is_companion", false))
		var bc := bool(b.get("is_companion", false))
		if ac != bc:
			return ac
		return int(a.get("order", 0)) < int(b.get("order", 0))
	)
	if limit > 0 and out.size() > limit:
		out.resize(limit)
	return out


static func get_rescue_log_summary(state: Dictionary) -> Dictionary:
	var r_log: Dictionary = state.get("rescue_log", {}) if state.get("rescue_log") is Dictionary else {}
	var r_stats: Dictionary = state.get("rescue_stats", {}) if state.get("rescue_stats") is Dictionary else {}
	var roster: Array = state.get("roster", []) if state.get("roster") is Array else []
	var by_realm: Dictionary = (r_log.get("by_realm", {}) as Dictionary).duplicate(true)
	var total_levels_rescued := maxi(int(r_log.get("total_rescued", 0)), int(r_stats.get("total_rescued", 0)))
	return {
		"total_rescued": total_levels_rescued,
		"friends_count": roster.size(),
		"total_friends": 30,
		"by_realm": by_realm,
	}
