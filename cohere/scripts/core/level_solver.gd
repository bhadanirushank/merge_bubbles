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

	# Check wave + Mystery Capsule word coverage (every set word must live in wave XOR subcategory spawn XOR capsule)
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

	var capsule_words: Dictionary = {}
	var capsule_ids: Dictionary = {}
	var raw_caps: Array = raw_level.get("capsules", [])
	var norm_caps: Array = level.get("capsules", [])
	for ci in range(norm_caps.size()):
		var cap: Dictionary = norm_caps[ci]
		var cid: String = str(cap.get("id", ""))
		if cid == "" or capsule_ids.has(cid):
			errors.append("Duplicate or empty capsule id '%s' in level %d" % [cid, int(level["id"])])
		capsule_ids[cid] = true
		var raw_req: int = int((raw_caps[ci] as Dictionary).get("required_categories", 1)) if ci < raw_caps.size() and raw_caps[ci] is Dictionary else int(cap.get("required_categories", 1))
		if raw_req <= 0:
			errors.append("Capsule '%s' in level %d requires positive category count (got %d)" % [cid, int(level["id"]), raw_req])
		elif raw_req > int(level["goal"]):
			errors.append("Capsule '%s' in level %d requires %d categories > level goal %d" % [cid, int(level["id"]), raw_req, int(level["goal"])])
		var cwords: PackedStringArray = cap.get("words", PackedStringArray())
		if cwords.size() < 2 or cwords.size() > 3:
			errors.append("Capsule '%s' in level %d must contain 2 or 3 words (got %d)" % [cid, int(level["id"]), cwords.size()])
		for cw in cwords:
			var cws := str(cw)
			if not all_words.has(cws):
				errors.append("Capsule '%s' word '%s' does not belong to any set in level %d" % [cid, cws, int(level["id"])])
			if capsule_words.has(cws):
				errors.append("Word '%s' appears in multiple capsules in level %d" % [cws, int(level["id"])])
			if wave_words.has(cws):
				errors.append("Word '%s' appears in both a wave and a capsule in level %d" % [cws, int(level["id"])])
			if spawn_words.has(cws):
				errors.append("Word '%s' is both a subcategory spawn_word and inside a capsule in level %d" % [cws, int(level["id"])])
			capsule_words[cws] = cid

	for ws in all_words.keys():
		if not wave_words.has(ws) and not spawn_words.has(ws) and not capsule_words.has(ws):
			errors.append("Word '%s' is neither in a wave, spawned by a subcategory, nor inside a capsule" % str(ws))

	# Validate raw lock bounds (0..3) and static chain-lock / wave dependency solvability
	var raw_mods: Dictionary = raw_level.get("modifiers", {})
	for mk in raw_mods.keys():
		var mv: Dictionary = raw_mods[mk]
		var cl_raw: int = int(mv.get("chain_lock_count", mv.get("chain_lock", 0)))
		if cl_raw < 0 or cl_raw > 3:
			errors.append("Invalid chain_lock_count=%d on '%s' in level %d (must be 0..3)" % [cl_raw, str(mk), int(level["id"])])

	# Validate Elemental Animal Rescue targets (count, positive range, <= achievable goal)
	var rescue_cfg: Dictionary = level.get("rescue", {"enabled": false, "targets": []})
	if bool(rescue_cfg.get("enabled", false)):
		var rtargets: Array = rescue_cfg.get("targets", [])
		if rtargets.is_empty():
			errors.append("Level %d enables rescue with 0 targets" % int(level["id"]))
		for rt_raw in rtargets:
			var rt: Dictionary = rt_raw
			var rreq: int = int(rt.get("required_categories", 0))
			if rreq <= 0:
				errors.append("Level %d rescue target '%s' requires positive category count (got %d)" % [int(level["id"]), str(rt.get("id", "")), rreq])
			elif rreq > int(level["goal"]):
				errors.append("Level %d rescue target '%s' requires %d categories > level goal %d" % [int(level["id"]), str(rt.get("id", "")), rreq, int(level["goal"])])

	if not errors.is_empty():
		return _result(false, errors, 0, 0)

	var dep_errors: Array[String] = _validate_chain_dependencies(level, sets_by_id)
	for de in dep_errors:
		errors.append(de)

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
	elif not MergeRuleEngine.is_all_rescued(board):
		errors.append("Level %d ended won without completing rescue objectives" % int(level["id"]))
	elif not MergeRuleEngine.are_all_capsules_opened(board):
		errors.append("Level %d ended won with unopened Mystery Capsules" % int(level["id"]))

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

	var all_counts: Dictionary = {}
	for b in board["bubbles"]:
		var item_all: Dictionary = b
		var sid_all: String = str(item_all["set_id"])
		var ws_all: PackedStringArray = item_all["words"]
		all_counts[sid_all] = int(all_counts.get(sid_all, 0)) + ws_all.size()

	var best_sid: String = ""
	var best_score: int = -999
	for sid in by_set.keys():
		var items: Array = by_set[sid]
		if items.size() < 2:
			continue
		var spec: Dictionary = board["sets"][sid]
		var req_sz: int = int(spec.get("required_size", 4))
		var total_words: int = 0
		for it in items:
			var ws: PackedStringArray = it["words"]
			total_words += ws.size()
		var can_complete_now: bool = (total_words >= req_sz and int(all_counts.get(sid, 0)) == total_words)
		var score: int = (200 if can_complete_now else 0) + total_words * 10 - items.size()
		if bool(spec.get("is_subcategory", false)):
			score += 20
		if score > best_score:
			best_score = score
			best_sid = str(sid)

	if best_sid == "":
		return []
	var chosen: Array = by_set[best_sid]
	return [int(chosen[0]["id"]), int(chosen[1]["id"])]


static func _validate_chain_dependencies(level: Dictionary, sets_by_id: Dictionary) -> Array[String]:
	## Verifies category completion reachability considering wave release triggers,
	## subcategory spawns, frozen/locked modifiers, and Category Chain Lock counters.
	var errs: Array[String] = []
	var word_to_wave := {}
	var word_trigger := {}
	for w_entry in level.get("waves", []):
		var w: Dictionary = w_entry
		var wi: int = int(w["index"])
		var trig: int = int(w["trigger_pops"])
		for ww in w["words"]:
			word_to_wave[str(ww)] = wi
			word_trigger[str(ww)] = trig

	# Simulates category completion order ignoring sub-merges until all required_size words are unlocked
	var b_sim: Dictionary = MergeRuleEngine.new_board(level)
	var completed: Dictionary = {}
	var goal: int = int(level["goal"])
	var safety: int = 0
	while completed.size() < goal and safety <= sets_by_id.size() + 2:
		safety += 1
		var by_sid := {}
		var all_by_sid := {}
		for b in b_sim["bubbles"]:
			var item: Dictionary = b
			var sid: String = str(item["set_id"])
			if not all_by_sid.has(sid):
				all_by_sid[sid] = []
			all_by_sid[sid].append(item)
			if MergeRuleEngine.is_interactable(item):
				if not by_sid.has(sid):
					by_sid[sid] = []
				by_sid[sid].append(item)

		var pick_sid: String = ""
		for sid in by_sid.keys():
			if completed.has(sid):
				continue
			var spec: Dictionary = sets_by_id[sid]
			var req_sz: int = int(spec["required_size"])
			var avail_words: Array = by_sid[sid]
			var spawned_total: Array = all_by_sid.get(sid, [])
			# All required words must be present on board and unlocked
			if spawned_total.size() == avail_words.size() and avail_words.size() >= req_sz:
				pick_sid = str(sid)
				break

		if pick_sid == "":
			if completed.is_empty():
				errs.append("Level %d has no completable initial category (all blocked by locks/capsules/waves)" % int(level["id"]))
			else:
				errs.append("Level %d has circular or unresolvable dependency (chain-lock/capsule/wave) after %d/%d clears" % [int(level["id"]), completed.size(), goal])
			break

		completed[pick_sid] = true
		var items: Array = by_sid[pick_sid]
		var kid: int = int(items[0]["id"])
		# Fast-forward complete that category on simulation board
		for k in range(1, items.size()):
			var res: Dictionary = MergeRuleEngine.merge(b_sim, kid, int(items[k]["id"]))
			b_sim = res["board"]
		var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(b_sim, kid)
		b_sim = pop_res["board"]

	return errs


static func _result(ok: bool, errors: Array[String], merges: int, moves_left: int) -> Dictionary:
	return {
		"ok": ok,
		"errors": errors,
		"min_merges": merges,
		"moves_remaining": moves_left,
	}
