extends RefCounted

## Phase 0 lint (AC-0.2 / AC-0.3): Verify audit, locked systems, decisions, baseline,
## and content review CSV exist, are populated, and leave no `{EXISTING}` tokens.


func run_suite(_tree: SceneTree) -> Dictionary:
	var passed := 0
	var failed := 0

	var required_docs := [
		"res://docs/audit.md",
		"res://docs/locked.md",
		"res://docs/decisions.md",
		"res://docs/baseline.md",
		"res://docs/content-review.csv",
	]
	for p in required_docs:
		if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p).length() >= 120:
			passed += 1
		else:
			push_error("DOC_MISSING_OR_EMPTY: %s" % p)
			failed += 1

	var dec := FileAccess.get_file_as_string("res://docs/decisions.md") if FileAccess.file_exists("res://docs/decisions.md") else ""
	if dec.find("{EXISTING}") == -1 and dec.length() > 0:
		passed += 1
	else:
		push_error("D_PATHS_CONTAINS_EXISTING_PLACEHOLDER")
		failed += 1

	for marker in ["D-ENGINE", "D-PATHS", "D-MONETIZATION-FOUND", "D-ANALYTICS", "D-BOOSTER-NAMES", "D-MERGE-RULE", "D-FPS"]:
		var idx := dec.find(marker)
		if idx >= 0 and not dec.substr(idx, 120).ends_with("—\n"):
			# Confirm key exists and has content after marker
			var line_end := dec.find("\n", idx)
			var line := dec.substr(idx, (line_end - idx) if line_end > idx else 120)
			if not line.strip_edges().ends_with("—") and line.length() > marker.length() + 4:
				passed += 1
			else:
				push_error("DECISION_UNFILLED: %s" % marker)
				failed += 1
		else:
			push_error("DECISION_MISSING: %s" % marker)
			failed += 1

	var locked := FileAccess.get_file_as_string("res://docs/locked.md") if FileAccess.file_exists("res://docs/locked.md") else ""
	if locked.length() > 0 and locked.find("(Phase 0 fills)") == -1 and locked.find("merge_rule_engine.gd") >= 0:
		passed += 1
	else:
		push_error("LOCKED_MD_NOT_POPULATED")
		failed += 1

	var audit := FileAccess.get_file_as_string("res://docs/audit.md") if FileAccess.file_exists("res://docs/audit.md") else ""
	if audit.find("2350") >= 0 and audit.find("## Rules") >= 0 and audit.find("StarRating") >= 0:
		passed += 1
	else:
		push_error("AUDIT_MD_INCOMPLETE")
		failed += 1

	return {"passed": passed, "failed": failed}
