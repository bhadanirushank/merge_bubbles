class_name FestivalService
extends RefCounted

## Phase 10 Weekly Realm Festival (spec §6.10):
## - Realm rotates every ISO week (week mod 4: Ocean -> Fire -> Ice -> Heaven)
## - 10 deterministic levels matched to the active Festival realm
## - Rewards x1.5 base coins via EconomyService.festival_reward() & earns a week badge at 10/10

const REALMS := ["ocean", "fire", "ice", "heaven"]
const STAGE_COUNT := 10

static var _realm_pool_cache: Dictionary = {}


static func _day_of_week(y: int, m: int, d: int) -> int:
	# Sakamoto algorithm: 0=Sunday .. 6=Saturday -> ISO: 1=Mon .. 7=Sun
	var t := [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
	var yr := y - (1 if m < 3 else 0)
	var sun0 := (yr + yr / 4 - yr / 100 + yr / 400 + int(t[m - 1]) + d) % 7
	return 7 if sun0 == 0 else sun0


static func _day_of_year(y: int, m: int, d: int) -> int:
	var mdays := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var is_leap := (y % 4 == 0 and y % 100 != 0) or (y % 400 == 0)
	var doy := d
	for i in range(m - 1):
		doy += int(mdays[i])
		if i == 1 and is_leap:
			doy += 1
	return doy


static func current_iso_year_week() -> Dictionary:
	var dt := Time.get_date_dict_from_system(false)
	var y := int(dt.get("year", 2026))
	var m := int(dt.get("month", 1))
	var d := int(dt.get("day", 1))
	var dow := _day_of_week(y, m, d)
	var doy := _day_of_year(y, m, d)
	var iso_week := (doy - dow + 10) / 7
	var iso_year := y
	if iso_week < 1:
		iso_year = y - 1
		iso_week = 52
	elif iso_week > 52:
		var dec31_dow := _day_of_week(y, 12, 31)
		if dec31_dow < 4:
			iso_year = y + 1
			iso_week = 1
	return {"year": iso_year, "week": iso_week}


static func format_week_id(year: int = -1, week: int = -1) -> String:
	var y := year
	var w := week
	if y <= 0 or w <= 0:
		var cur := current_iso_year_week()
		y = int(cur["year"])
		w = int(cur["week"])
	return "%04d-W%02d" % [y, w]


static func get_realm_for_week(iso_week: int) -> String:
	var idx := posmod(iso_week - 1, REALMS.size())
	return REALMS[idx]


static func _pool_for_realm(realm: String) -> Array[int]:
	if _realm_pool_cache.has(realm):
		return _realm_pool_cache[realm] as Array[int]
	var out: Array[int] = []
	for terr in MapCatalog.get_chronological_territories():
		if str(terr.get("kingdom", "")) == realm:
			var sl := int(terr.get("start_level", 1))
			var el := mini(int(terr.get("end_level", sl)), LevelRepository.count())
			for lvl_num in range(sl, el + 1):
				if lvl_num >= 6:
					out.append(lvl_num - 1)
	if out.is_empty():
		var total := LevelRepository.count()
		for i in range(mini(total, 50)):
			out.append(i)
	_realm_pool_cache[realm] = out
	return out


static func get_week_levels(year: int = -1, week: int = -1) -> Array[int]:
	var y := year
	var w := week
	if y <= 0 or w <= 0:
		var cur := current_iso_year_week()
		y = int(cur["year"])
		w = int(cur["week"])
	var realm := get_realm_for_week(w)
	var pool := _pool_for_realm(realm)
	var out: Array[int] = []
	if pool.is_empty():
		return out
	var step := maxi(pool.size() / STAGE_COUNT, 1)
	var start_off := posmod(int(hash(format_week_id(y, w))), pool.size())
	for s in range(STAGE_COUNT):
		var idx := (start_off + s * step) % pool.size()
		out.append(pool[idx])
	return out


static func _sync_week(state: Dictionary, wid: String) -> Dictionary:
	if not (state.get("festival") is Dictionary):
		state["festival"] = {"week_id": wid, "progress": [], "completed_weeks": []}
	var fs: Dictionary = state["festival"]
	if str(fs.get("week_id", "")) != wid:
		fs["week_id"] = wid
		fs["progress"] = []
	if not (fs.get("progress") is Array):
		fs["progress"] = []
	if not (fs.get("completed_weeks") is Array):
		fs["completed_weeks"] = []
	state["festival"] = fs
	return fs


static func get_status(state: Dictionary, year: int = -1, week: int = -1) -> Dictionary:
	var y := year
	var w := week
	if y <= 0 or w <= 0:
		var cur := current_iso_year_week()
		y = int(cur["year"])
		w = int(cur["week"])
	var wid := format_week_id(y, w)
	var realm := get_realm_for_week(w)
	var fs := _sync_week(state, wid)
	var prog: Array = fs["progress"]
	var completed_weeks: Array = fs["completed_weeks"]
	var levels := get_week_levels(y, w)
	var next_stage := -1
	for i in range(STAGE_COUNT):
		if not prog.has(i):
			next_stage = i
			break
	return {
		"week_id": wid,
		"year": y,
		"week": w,
		"realm": realm,
		"levels": levels,
		"progress": prog.duplicate(),
		"completed_count": prog.size(),
		"stage_count": STAGE_COUNT,
		"next_stage": next_stage,
		"week_completed": completed_weeks.has(wid),
		"badges_count": completed_weeks.size(),
	}


static func record_stage_completion(state: Dictionary, year: int, week: int, stage_idx: int, base_coins: int) -> Dictionary:
	if stage_idx < 0 or stage_idx >= STAGE_COUNT:
		return {"ok": false, "reason": "invalid_stage"}
	var wid := format_week_id(year, week)
	var fs := _sync_week(state, wid)
	var prog: Array = fs["progress"]
	if prog.has(stage_idx):
		return {"ok": false, "reason": "already_completed"}

	prog.append(stage_idx)
	fs["progress"] = prog
	var reward_coins := EconomyService.festival_reward(base_coins)
	var week_done := false
	var badges: Array = fs["completed_weeks"]
	if prog.size() >= STAGE_COUNT and not badges.has(wid):
		badges.append(wid)
		fs["completed_weeks"] = badges
		week_done = true
	state["festival"] = fs

	return {
		"ok": true,
		"week_id": wid,
		"stage_index": stage_idx,
		"reward_coins": reward_coins,
		"completed_count": prog.size(),
		"festival_completed": week_done,
		"badges_count": badges.size(),
	}
