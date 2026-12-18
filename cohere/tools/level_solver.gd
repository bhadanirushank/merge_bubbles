class_name LevelSolverTool
extends RefCounted

## Phase 8 solver wrapper over LevelSolver.
## Computes deterministic minimum required moves (min_moves) regardless of
## the level's currently authored moves budget, and audits full solvability.


static func compute_min_moves(level_dict: Dictionary) -> int:
	var probe: Dictionary = level_dict.duplicate(true)
	probe["moves"] = 999
	var res: Dictionary = LevelSolver.validate_level(probe)
	if not bool(res.get("ok", false)):
		return -1
	return int(res.get("min_merges", -1))


static func audit_level(level_dict: Dictionary) -> Dictionary:
	return LevelSolver.validate_level(level_dict)
