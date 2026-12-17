class_name LevelSolverTool
extends RefCounted

## Phase 1 solver skeleton wrapping the locked LevelSolver for Phase 8 move rebalancing.
## Computes deterministic minimum required moves and solvability metadata per level.


static func compute_min_moves(level_dict: Dictionary) -> int:
	var res: Dictionary = LevelSolver.validate_level(level_dict)
	if not bool(res.get("ok", false)):
		return -1
	return int(res.get("min_merges", -1))


static func audit_level(level_dict: Dictionary) -> Dictionary:
	return LevelSolver.validate_level(level_dict)
