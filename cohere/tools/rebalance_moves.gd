class_name RebalanceMovesTool
extends SceneTree

## Phase 8 reversible move-budget rebalance tool (spec §6.6).
## Usage: godot --headless --path . --script res://tools/rebalance_moves.gd [--restore]
## Writes updated `moves` + `original_moves` backup in `res://data/levels/levels.json`
## without altering any words, categories, waves, or special mechanics, and exports
## `res://docs/difficulty-report.csv` (level,tier,min,original,new).

const LEVELS_PATH := "res://data/levels/levels.json"
const REPORT_PATH := "res://docs/difficulty-report.csv"
const DifficultyTiersScript := preload("res://ark/systems/difficulty/difficulty_tiers.gd")


func _initialize() -> void:
	var restore_mode := false
	for a in OS.get_cmdline_user_args():
		if a == "--restore":
			restore_mode = true
	if restore_mode:
		var ok_r := restore_levels_file()
		print("REBALANCE_RESTORE ok=%s" % str(ok_r))
		quit(0 if ok_r else 1)
		return

	var res := run_migration()
	print("REBALANCE_DONE total=%d unsolvable=%d report=%s" % [
		int(res.get("total", 0)),
		int(res.get("unsolvable", 0)),
		REPORT_PATH,
	])
	quit(0 if int(res.get("unsolvable", 1)) == 0 else 1)


static func compute_entry(level_num: int, min_moves: int, original_moves: int) -> Dictionary:
	var safe_lvl := maxi(level_num, 1)
	var tier: String = DifficultyTiersScript.get_tier(safe_lvl)
	var cfg := EconomyService.get_config()
	var buf := int(cfg.difficulty_buffers.get(tier, 8))
	var safe_min := maxi(min_moves, 1)
	var min_clamp := safe_min + 1
	var max_clamp := maxi(original_moves + cfg.difficulty_clamp_extra_over_original, min_clamp)
	var new_moves := clampi(safe_min + buf, min_clamp, max_clamp)
	return {
		"level": safe_lvl,
		"tier": tier,
		"min": safe_min,
		"original": original_moves,
		"new": new_moves,
	}


static func rebalance_levels_array(levels: Array) -> Array[Dictionary]:
	var report: Array[Dictionary] = []
	for i in levels.size():
		var lvl_var: Variant = levels[i]
		if not (lvl_var is Dictionary):
			continue
		var lvl := lvl_var as Dictionary
		var lid := int(lvl.get("id", i + 1))
		var orig := int(lvl.get("original_moves", lvl.get("moves", 20)))
		var min_m := LevelSolverTool.compute_min_moves(lvl)
		if min_m <= 0:
			var norm := LevelSchema.normalize_level(lvl, lid)
			min_m = StarRating.get_min_required_moves(norm)
		var entry := compute_entry(lid, min_m, orig)
		lvl["original_moves"] = orig
		lvl["moves"] = int(entry["new"])
		levels[i] = lvl
		report.append(entry)
	return report


static func restore_originals_in_array(levels: Array) -> void:
	for i in levels.size():
		var lvl_var: Variant = levels[i]
		if not (lvl_var is Dictionary):
			continue
		var lvl := lvl_var as Dictionary
		if lvl.has("original_moves"):
			lvl["moves"] = int(lvl["original_moves"])
			levels[i] = lvl


static func run_migration(levels_path: String = LEVELS_PATH, report_path: String = REPORT_PATH) -> Dictionary:
	var txt := FileAccess.get_file_as_string(levels_path)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return {"total": 0, "unsolvable": 1}
	var root := parsed as Dictionary
	var raw_levels: Variant = root.get("levels", [])
	if not (raw_levels is Array):
		return {"total": 0, "unsolvable": 1}
	var levels := raw_levels as Array
	var report := rebalance_levels_array(levels)
	root["levels"] = levels

	var unsolvable := 0
	for lvl_var in levels:
		if lvl_var is Dictionary:
			var vres := LevelSolver.validate_level(lvl_var as Dictionary)
			if not bool(vres.get("ok", false)):
				unsolvable += 1

	var f_out := FileAccess.open(levels_path, FileAccess.WRITE)
	if f_out != null:
		f_out.store_string(JSON.stringify(root))
		f_out.close()

	var csv_lines := PackedStringArray(["level,tier,min,original,new"])
	for row in report:
		csv_lines.append("%d,%s,%d,%d,%d" % [
			int(row["level"]),
			str(row["tier"]),
			int(row["min"]),
			int(row["original"]),
			int(row["new"]),
		])
	var f_csv := FileAccess.open(report_path, FileAccess.WRITE)
	if f_csv != null:
		f_csv.store_string("\n".join(csv_lines) + "\n")
		f_csv.close()

	LevelRepository.reload()
	return {"total": levels.size(), "unsolvable": unsolvable, "report": report}


static func restore_levels_file(levels_path: String = LEVELS_PATH) -> bool:
	var txt := FileAccess.get_file_as_string(levels_path)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return false
	var root := parsed as Dictionary
	var raw_levels: Variant = root.get("levels", [])
	if not (raw_levels is Array):
		return false
	var levels := raw_levels as Array
	restore_originals_in_array(levels)
	root["levels"] = levels
	var f_out := FileAccess.open(levels_path, FileAccess.WRITE)
	if f_out == null:
		return false
	f_out.store_string(JSON.stringify(root))
	f_out.close()
	LevelRepository.reload()
	return true
