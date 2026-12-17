extends RefCounted

## Phase 1 lint (AC-1.5): Verify tools/content_lint.gd runs over all 2,350 levels
## with zero errors, verifies typo fix ("Mcil Truck" absent, "Mail Truck" present),
## validates docs/content-review.csv schema, and checks tools/level_solver.gd skeleton.

const LINT_PATH := "res://tools/content_lint.gd"
const SOLVER_TOOL_PATH := "res://tools/level_solver.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CONTENT_LINT_FAIL: %s" % msg)


func run_suite(_tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(LINT_PATH):
		_chk(false, "content_lint.gd exists at %s" % LINT_PATH)
		return {"passed": _passed, "failed": _failed}

	var lint_cls := load(LINT_PATH) as GDScript
	_chk(lint_cls != null, "content_lint.gd loads cleanly")
	if lint_cls == null:
		return {"passed": _passed, "failed": _failed}

	var res: Dictionary = lint_cls.call("run_all")
	_chk(int(res.get("levels_checked", 0)) == 2350, "Content linter checked all 2,350 levels (got %d)" % int(res.get("levels_checked", 0)))
	var errs: Array = res.get("errors", [])
	_chk(errs.is_empty(), "Content linter reports 0 errors (got %d: %s)" % [errs.size(), str(errs.slice(0, 5))])

	# Explicitly confirm Mcil Truck is absent and Mail Truck is present
	var levels_txt := FileAccess.get_file_as_string("res://data/levels/levels.json")
	var cat_txt := FileAccess.get_file_as_string("res://data/levels/category_word_catalog.json")
	_chk(levels_txt.findn("Mcil") == -1 and cat_txt.findn("Mcil") == -1, "No 'Mcil' typo in level or catalog JSON")
	_chk(cat_txt.find("Mail Truck") >= 0 or levels_txt.find("Mail Truck") >= 0, "'Mail Truck' present cleanly")

	# Verify docs/content-review.csv exists and includes needs_jj_review column
	var csv_txt := FileAccess.get_file_as_string("res://docs/content-review.csv")
	var first_line := csv_txt.split("\n")[0].strip_edges()
	_chk(first_line.find("needs_jj_review") >= 0, "docs/content-review.csv has needs_jj_review column")

	# Verify tools/level_solver.gd skeleton exists and can compute min moves on L1
	_chk(ResourceLoader.exists(SOLVER_TOOL_PATH), "tools/level_solver.gd skeleton exists")
	if ResourceLoader.exists(SOLVER_TOOL_PATH):
		var solver_cls := load(SOLVER_TOOL_PATH) as GDScript
		_chk(solver_cls != null, "tools/level_solver.gd loads cleanly")
		if solver_cls != null:
			var l1 := LevelRepository.get_level(0)
			var mm := int(solver_cls.call("compute_min_moves", l1))
			_chk(mm > 0 and mm <= int(l1.get("moves", 16)), "level_solver.gd computes valid min_moves for L1 (got %d)" % mm)

	return {"passed": _passed, "failed": _failed}
