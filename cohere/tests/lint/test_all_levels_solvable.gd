extends RefCounted

const SolverToolScript := preload("res://tools/level_solver.gd")
const REPORT_PATH := "res://docs/difficulty-report.csv"


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var levels := LevelRepository.get_all_levels()
	if levels.size() == 2350:
		p += 1
	else:
		f += 1
		errs.append("Expected 2350 levels, got %d" % levels.size())

	var unsolvable := 0
	var budget_bad := 0
	for lvl in levels:
		var lid := int(lvl.get("id", 0))
		var min_m := int(SolverToolScript.compute_min_moves(lvl))
		var auth_m := int(lvl.get("moves", 0))
		var res := LevelSolver.validate_level(lvl)
		if min_m <= 0 or not bool(res.get("ok", false)):
			unsolvable += 1
			if errs.size() < 10:
				errs.append("L%d unsolvable: %s" % [lid, str(res.get("errors", []))])
		elif min_m > auth_m:
			budget_bad += 1
			if errs.size() < 10:
				errs.append("L%d min_moves=%d > moves=%d" % [lid, min_m, auth_m])

	if unsolvable == 0:
		p += 1
	else:
		f += 1

	if budget_bad == 0:
		p += 1
	else:
		f += 1

	if FileAccess.file_exists(REPORT_PATH):
		var csv_txt := FileAccess.get_file_as_string(REPORT_PATH).strip_edges()
		var rows := csv_txt.split("\n", false)
		if rows.size() == 2351 and rows[0].strip_edges() == "level,tier,min,original,new":
			p += 1
		else:
			f += 1
			errs.append("difficulty-report.csv row/header mismatch: rows=%d" % rows.size())
	else:
		f += 1
		errs.append("Missing %s" % REPORT_PATH)

	return {"passed": p, "failed": f, "errors": errs}
