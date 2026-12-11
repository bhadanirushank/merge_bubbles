extends SceneTree

## Runs LevelSolver across all authored levels in LevelRepository.
## Fails with exit 1 if any level is unsolvable, cyclic, deadlocked, or out of budget.


func _initialize() -> void:
	var levels: Array[Dictionary] = LevelRepository.get_all_levels()
	var failed := 0
	if levels.size() < 30:
		push_error("Expected at least 30 levels, got %d" % levels.size())
		failed += 1

	for lvl in levels:
		var res: Dictionary = LevelSolver.validate_level(lvl)
		if not bool(res["ok"]):
			failed += 1
			for err in res["errors"]:
				push_error("Level %d error: %s" % [int(lvl["id"]), str(err)])
		else:
			var lid: int = int(lvl["id"])
			if lid <= 35 or lid % 250 == 0 or lid == levels.size():
				print("SOLVER L%02d (%s): min_merges=%d, slack=%d moves" % [
					lid, str(lvl["name"]), int(res["min_merges"]), int(res["moves_remaining"])
				])

	print("SOLVER_SUMMARY total=%d failed=%d" % [levels.size(), failed])
	if failed == 0:
		print("SOLVER_OK")
	quit(1 if failed > 0 else 0)
