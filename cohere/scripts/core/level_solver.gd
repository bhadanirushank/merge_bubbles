class_name LevelSolver
extends RefCounted

## Automated solvability, cycle-check, wave-unlock, and move-budget validator.
## Verifies that every level is reachable, acyclic, deadlock-free, and solvable
## within its authored move budget.


static func validate_level(raw_level: Dictionary) -> Dictionary:
	var level: Dictionary = LevelSchema.normalize_level(raw_level)
	var errors: Array[String] = []
	var sets_by_id: Dictionary = {}
	var spawn_words: Dictionary = {}
	var all_words: Dictionary = {}

	var sets: Array = level["sets"]
	if sets.is_empty():
		errors.append("Level %d has no sets" % int(level["id"]))
		return _result(false, errors, 0, 0)

	if int(level["goal"]) > sets.size():
		errors.append("Level %d goal (%d) exceeds category count (%d)" % [int(level["id"]), int(level["goal"]), sets.size()])

	for entry in sets:
		var s: Dictionary = entry
		var sid: String = str(s["id"])
		if sid == "":
			errors.append("Empty set id in level %d" % int(level["id"]))
			continue
		if sets_by_id.has(sid):
			errors.append("Duplicate set id '%s' in level %d" % [sid, int(level["id"])])
		sets_by_id[sid] = s
		var sw: String = str(s.get("spawn_word", ""))
		if sw != "":
			spawn_words[sw] = str(s.get("spawn_set", ""))

	# Check subcategory targets & acyclic dependencies
	for sid in sets_by_id.keys():
		var s: Dictionary = sets_by_id[sid]
		var sw: String = str(s.get("spawn_word", ""))
		var target_sid: String = str(s.get("spawn_set", ""))
		if sw != "":
			if not sets_by_id.has(target_sid):
				errors.append("Subcategory '%s' spawns into missing set '%s'" % [sid, target_sid])
			else:
				var target_words: PackedStringArray = sets_by_id[target_sid]["words"]
				if not target_words.has(sw):
					errors.append("Spawn word '%s' missing from target set '%s'" % [sw, target_sid])
		# Cycle check
		var seen: Dictionary = {}
		var cur: String = str(sid)
		while cur != "" and sets_by_id.has(cur):
			if seen.has(cur):
				errors.append("Subcategory cycle detected involving '%s'" % cur)
				break
			seen[cur] = true
			cur = str(sets_by_id[cur].get("spawn_set", ""))

	# Check duplicate words across categories
	for sid in sets_by_id.keys():
		var s: Dictionary = sets_by_id[sid]
		for w in s["words"]:
			var ws: String = str(w)
			if all_words.has(ws):
				errors.append("Duplicate word '%s' in sets '%s' and '%s'" % [ws, str(all_words[ws]), str(sid)])
			all_words[ws] = sid

	# Check wave word coverage
	var wave_words: Dictionary = {}
	for w_entry in level["waves"]:
		var w: Dictionary = w_entry
		for ww in w["words"]:
			var wws: String = str(ww)
			if wave_words.has(wws):
				errors.append("Word '%s' appears in multiple waves" % wws)
			wave_words[wws] = true
			if not all_words.has(wws):
				errors.append("Wave word '%s' does not belong to any set" % wws)

	for ws in all_words.keys():
		if not wave_words.has(ws) and not spawn_words.has(ws):
			errors.append("Word '%s' is neither in a wave nor spawned by a subcategory" % str(ws))

	if not errors.is_empty():
		return _result(false, errors, 0, 0)

	# Simulate full playthrough via MergeRuleEngine
	var board: Dictionary = MergeRuleEngine.new_board(level)
	var guard: int = 0
	var max_steps: int = 500
	while str(board["status"]) == "playing" and guard < max_steps:
		guard += 1
		var pair: Array[int] = _pick_next_pair(board)
		if pair.is_empty():
			errors.append("Deadlock in level %d at %d/%d cleared" % [int(level["id"]), int(board["cleared"]), int(board["goal"])])
			break
		var res: Dictionary = MergeRuleEngine.merge(board, pair[0], pair[1])
		board = res["board"]
		var popped := false
		for ev in res["events"]:
			var event: Dictionary = ev
			if str(event["type"]) == "category_completed":
				var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, int(event["id"]))
				board = pop_res["board"]
				popped = true
		if str(board["status"]) == "failed" and not popped:
			errors.append("Ran out of moves in level %d at %d/%d cleared" % [int(level["id"]), int(board["cleared"]), int(board["goal"])])
			break

	if str(board["status"]) != "won":
		errors.append("Level %d ended with status '%s' (%d/%d cleared, %d moves left)" % [
			int(level["id"]), str(board["status"]), int(board["cleared"]), int(board["goal"]), int(board["moves"])
		])

	for w in board["waves"]:
		var wd: Dictionary = w
		if not bool(wd["released"]):
			errors.append("Wave %d was never released in level %d" % [int(wd["index"]), int(level["id"])])

	return _result(errors.is_empty(), errors, int(board["merges_count"]), int(board["moves"]))


static func _pick_next_pair(board: Dictionary) -> Array[int]:
	## Prefer completing non-subcategory sets first or sets closest to completion,
	## so pop-triggered modifiers and waves unlock smoothly.
	var by_set: Dictionary = {}
	for b in board["bubbles"]:
		var item: Dictionary = b
		if not MergeRuleEngine.is_interactable(item):
			continue
		var sid: String = str(item["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		var arr: Array = by_set[sid]
		arr.append(item)
		by_set[sid] = arr

	var best_sid: String = ""
	var best_score: int = -999
	for sid in by_set.keys():
		var items: Array = by_set[sid]
		if items.size() < 2:
			continue
		var spec: Dictionary = board["sets"][sid]
		var total_words: int = 0
		for it in items:
			var ws: PackedStringArray = it["words"]
			total_words += ws.size()
		var score: int = total_words * 10 - items.size()
		if bool(spec.get("is_subcategory", false)):
			score += 20
		if score > best_score:
			best_score = score
			best_sid = str(sid)

	if best_sid == "":
		return []
	var chosen: Array = by_set[best_sid]
	return [int(chosen[0]["id"]), int(chosen[1]["id"])]


static func _result(ok: bool, errors: Array[String], merges: int, moves_left: int) -> Dictionary:
	return {
		"ok": ok,
		"errors": errors,
		"min_merges": merges,
		"moves_remaining": moves_left,
	}
