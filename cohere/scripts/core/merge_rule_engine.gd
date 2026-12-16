class_name MergeRuleEngine
extends RefCounted

## Pure word-bubble game rule engine matching observed Android APK behavior:
## - Drag-merge same-category bubbles: consumes 1 move, advances streak (+1 move at threshold).
## - Invalid merge (different category): consumes 1 move, resets streak, emits rejected event.
## - Category completion: enters transforming state (category banner or subcategory), then
##   auto-pops via resolve_category_pop() to increment cleared/displayed pops and release waves.
## - Final-move safety: completing the final goal on the last move triggers victory, never fail.
## - Supports data-driven modifiers (frozen, locked, hidden, scrambled) and boosters
##   (link, lightbulb, compass, hammer).

const DEFAULT_STREAK_NEED := 5
const DEFAULT_STREAK_BONUS := 1


static func new_board(raw_level: Dictionary) -> Dictionary:
	var level: Dictionary = LevelSchema.normalize_level(raw_level)
	var sets: Dictionary = {}
	var word_to_set: Dictionary = {}
	var held_subcat: Dictionary = {}

	for entry in level["sets"]:
		var spec: Dictionary = entry
		var sid: String = str(spec["id"])
		sets[sid] = spec
		if str(spec["spawn_word"]) != "":
			held_subcat[str(spec["spawn_word"])] = true
		var words: PackedStringArray = spec["words"]
		for w in words:
			word_to_set[str(w)] = sid

	var waves: Array = []
	for w_entry in level["waves"]:
		var w: Dictionary = w_entry
		waves.append({
			"index": int(w["index"]),
			"trigger_pops": int(w["trigger_pops"]),
			"words": w["words"],
			"released": false,
		})

	var rescue_spec: Dictionary = level.get("rescue", {"enabled": false, "targets": []})
	var rescue_targets: Array = []
	var rescue_enabled: bool = bool(rescue_spec.get("enabled", false))
	if rescue_enabled:
		for t_raw in rescue_spec.get("targets", []):
			var td: Dictionary = t_raw
			var req_c: int = maxi(int(td.get("required_categories", 1)), 1)
			rescue_targets.append({
				"id": str(td.get("id", "rescue_%d" % (rescue_targets.size() + 1))),
				"required": req_c,
				"remaining": req_c,
				"rescued": false,
				"mascot_id": str(td.get("mascot_id", "")),
			})
		if rescue_targets.is_empty():
			rescue_enabled = false

	var capsules_spec: Array = level.get("capsules", [])
	var capsules_out: Array = []
	for c_raw in capsules_spec:
		var cd: Dictionary = c_raw
		var c_words := PackedStringArray()
		for cw in cd.get("words", PackedStringArray()):
			c_words.append(str(cw))
		var req_cap: int = maxi(int(cd.get("required_categories", 1)), 1)
		capsules_out.append({
			"id": str(cd.get("id", "capsule_%d" % (capsules_out.size() + 1))),
			"required": req_cap,
			"remaining": req_cap,
			"opened": false,
			"words": c_words,
			"kingdom": str(cd.get("kingdom", "")),
		})

	var min_req: int = StarRating.get_min_required_moves(level)

	var board := {
		"level_id": int(level["id"]),
		"level_name": str(level["name"]),
		"moves": int(level["moves"]),
		"initial_moves": int(level["moves"]),
		"moves_used": 0,
		"moves_from_streak": 0,
		"moves_from_revive": 0,
		"min_required_moves": min_req,
		"goal": int(level["goal"]),
		"cleared": 0,
		"displayed_pops": 0,
		"merges_count": 0,
		"streak": 0,
		"streak_required": int(level["streak_required"]),
		"streak_bonus": int(level["streak_bonus"]),
		"spend_move_on_invalid": bool(level["spend_move_on_invalid"]),
		"coin_reward": int(level["coin_reward"]),
		"next_id": 1,
		"bubbles": [],
		"sets": sets,
		"word_to_set": word_to_set,
		"waves": waves,
		"modifiers": level["modifiers"].duplicate(true),
		"rescue": {
			"enabled": rescue_enabled,
			"targets": rescue_targets,
		},
		"capsules": capsules_out,
		"hint_charges": int(level["hint_charges"]),
		"tutorial_id": str(level.get("tutorial_id", "")),
		"mechanic_intro": str(level.get("mechanic_intro", "")),
		"lesson": str(level.get("lesson", "")),
		"resolved_pop_sets": {},
		"hammer_credited_words": {},
		"status": "playing",
	}

	# Release wave 0 (and any wave with trigger_pops <= 0) at start.
	var initial_events: Array = _release_eligible_waves(board)
	board["initial_events"] = initial_events
	return board


static func merge(board: Dictionary, keep_id: int, drop_id: int) -> Dictionary:
	var next: Dictionary = _copy_board(board)
	var events: Array = []
	if str(next["status"]) != "playing":
		return {"board": next, "events": [{"type": "ignored", "reason": "level_ended"}]}
	if keep_id == drop_id:
		return {"board": next, "events": [{"type": "self_drop"}]}

	var keep_i: int = _index_of(next, keep_id)
	var drop_i: int = _index_of(next, drop_id)
	if keep_i < 0 or drop_i < 0:
		return {"board": next, "events": [{"type": "ignored", "reason": "missing_bubble"}]}

	var keep: Dictionary = next["bubbles"][keep_i]
	var drop: Dictionary = next["bubbles"][drop_i]

	if not is_interactable(keep) or not is_interactable(drop):
		var keep_cl: int = int(keep.get("chain_lock_count", 0))
		var drop_cl: int = int(drop.get("chain_lock_count", 0))
		var reason: String = "chain_lock" if (keep_cl > 0 or drop_cl > 0) else "blocked"
		var locked_id: int = drop_id if drop_cl > 0 else keep_id
		var rem_cnt: int = maxi(keep_cl, drop_cl)
		return {"board": next, "events": [{
			"type": "blocked",
			"reason": reason,
			"keep_id": keep_id,
			"drop_id": drop_id,
			"locked_id": locked_id,
			"remaining": rem_cnt,
		}]}

	if int(next["moves"]) <= 0:
		next["status"] = "failed"
		events.append({"type": "failed"})
		return {"board": next, "events": events}

	# Check category match
	if str(keep["set_id"]) != str(drop["set_id"]):
		if bool(next["spend_move_on_invalid"]):
			next["moves"] = maxi(int(next["moves"]) - 1, 0)
			next["moves_used"] = int(next["moves_used"]) + 1
		next["streak"] = 0
		events.append({
			"type": "rejected",
			"keep_id": keep_id,
			"drop_id": drop_id,
			"move_spent": bool(next["spend_move_on_invalid"]),
			"streak_reset": true,
		})
		_evaluate_failure_if_needed(next, events)
		return {"board": next, "events": events}

	# Valid merge!
	var merged_words := PackedStringArray()
	for w in keep["words"]:
		merged_words.append(str(w))
	for w in drop["words"]:
		merged_words.append(str(w))

	keep["words"] = merged_words
	keep["form"] = "stack"
	next["bubbles"][keep_i] = keep
	next["bubbles"].remove_at(drop_i)

	next["moves"] = maxi(int(next["moves"]) - 1, 0)
	next["moves_used"] = int(next["moves_used"]) + 1
	next["merges_count"] = int(next["merges_count"]) + 1
	next["streak"] = int(next["streak"]) + 1

	events.append({
		"type": "merged",
		"id": keep_id,
		"removed_id": drop_id,
		"words": merged_words,
	})

	if int(next["streak"]) >= int(next["streak_required"]):
		var bonus: int = int(next["streak_bonus"])
		next["streak"] = 0
		next["moves"] = int(next["moves"]) + bonus
		next["moves_from_streak"] = int(next["moves_from_streak"]) + bonus
		events.append({"type": "streak_reward", "bonus": bonus})

	# Check category completion
	var spec: Dictionary = next["sets"][str(keep["set_id"])]
	if _is_category_satisfied(next, str(keep["set_id"]), merged_words):
		var cur_i: int = _index_of(next, keep_id)
		keep = next["bubbles"][cur_i]
		var is_subcat: bool = bool(spec.get("is_subcategory", false)) and str(spec.get("spawn_word", "")) != ""
		keep["form"] = "subcat_transform" if is_subcat else "category_pop"
		next["bubbles"][cur_i] = keep
		events.append({
			"type": "category_completed",
			"id": keep_id,
			"set_id": str(keep["set_id"]),
			"title": str(spec["title"]),
			"is_subcategory": is_subcat,
			"spawn_word": str(spec.get("spawn_word", "")),
			"spawn_set": str(spec.get("spawn_set", "")),
		})

	_evaluate_failure_if_needed(next, events)
	return {"board": next, "events": events}


static func resolve_category_pop(board: Dictionary, bubble_id: int) -> Dictionary:
	## Resolves the auto-pop (or subcategory in-place shrink) after the visual hold completes.
	var next: Dictionary = _copy_board(board)
	var events: Array = []
	var index: int = _index_of(next, bubble_id)
	if index < 0:
		return {"board": next, "events": [{"type": "ignored"}]}

	var bubble: Dictionary = next["bubbles"][index]
	var form: String = str(bubble["form"])
	if form != "category_pop" and form != "subcat_transform":
		return {"board": next, "events": [{"type": "ignored"}]}
	var pop_sid: String = str(bubble["set_id"])
	var popped_sets: Dictionary = next.get("resolved_pop_sets", {})
	if popped_sets.has(pop_sid):
		return {"board": next, "events": [{"type": "ignored"}]}
	popped_sets[pop_sid] = true
	next["resolved_pop_sets"] = popped_sets

	var spec: Dictionary = next["sets"][pop_sid]
	next["cleared"] = int(next["cleared"]) + 1
	events.append({
		"type": "cleared",
		"id": bubble_id,
		"set_id": str(bubble["set_id"]),
		"title": str(spec["title"]),
		"is_subcategory": form == "subcat_transform",
	})

	if form == "subcat_transform":
		var spawn_word: String = str(spec.get("spawn_word", ""))
		var spawn_set: String = str(spec.get("spawn_set", ""))
		if spawn_word != "" and next["sets"].has(spawn_set):
			# Subcategory transforms in-place into the new playable word bubble
			bubble["words"] = PackedStringArray([spawn_word])
			bubble["set_id"] = spawn_set
			bubble["form"] = "word"
			next["bubbles"][index] = bubble
			events.append({
				"type": "subcategory_transformed",
				"id": bubble_id,
				"word": spawn_word,
				"set_id": spawn_set,
			})
		else:
			next["bubbles"].remove_at(index)
	else:
		next["bubbles"].remove_at(index)

	# Tick modifiers (frozen thaw, locked unlock, hidden reveal, chain_lock countdown) on category pop
	_tick_modifiers_on_pop(next, events, bubble_id)

	# Tick Elemental Animal Rescue objectives once per popped category
	_tick_rescue_on_pop(next, events, bubble_id)

	# Tick Elemental Mystery Capsules once per popped category & release hidden words at 0
	_tick_capsules_on_pop(next, events, bubble_id)

	# Release any newly unlocked waves
	var wave_events: Array = _release_eligible_waves(next)
	for wev in wave_events:
		events.append(wev)

	# Check win first (beats out-of-moves if final pop completed on 0 moves!)
	# Levels require all categories cleared, all rescue animals freed, AND all capsules opened.
	if int(next["cleared"]) >= int(next["goal"]) and is_all_rescued(next) and are_all_capsules_opened(next):
		next["status"] = "won"
		events.append({"type": "won"})
	else:
		_evaluate_failure_if_needed(next, events)

	return {"board": next, "events": events}


static func advance_displayed_pop(board: Dictionary) -> Dictionary:
	## Mirrors LevelSystem.CatchUpDisplayedPops: advances displayed_pops by 1 toward cleared.
	var next: Dictionary = _copy_board(board)
	if int(next["displayed_pops"]) < int(next["cleared"]):
		next["displayed_pops"] = int(next["displayed_pops"]) + 1
	return next


static func apply_booster_link(board: Dictionary) -> Dictionary:
	## Link Booster (Directly Observed): selects a completable category currently on board,
	## merges all its bubbles into 1 completed category for 0 moves!
	var next: Dictionary = _copy_board(board)
	var events: Array = []
	if str(next["status"]) != "playing":
		return {"board": next, "events": [{"type": "booster_failed", "reason": "not_playing"}]}

	var target_set: String = _pick_link_category(next)
	if target_set == "":
		return {"board": next, "events": [{"type": "booster_failed", "reason": "no_completable_set"}]}

	var matching_ids: Array[int] = []
	var combined := PackedStringArray()
	for b in next["bubbles"]:
		var item: Dictionary = b
		if str(item["set_id"]) == target_set and is_interactable(item):
			matching_ids.append(int(item["id"]))
			for w in item["words"]:
				combined.append(str(w))

	if matching_ids.size() < 2:
		return {"board": next, "events": [{"type": "booster_failed", "reason": "insufficient_bubbles"}]}

	var keep_id: int = matching_ids[0]
	var absorbed_ids: Array[int] = []
	for i in range(1, matching_ids.size()):
		var rid: int = matching_ids[i]
		absorbed_ids.append(rid)
		var ridx: int = _index_of(next, rid)
		if ridx >= 0:
			next["bubbles"].remove_at(ridx)

	var keep_idx: int = _index_of(next, keep_id)
	var keep: Dictionary = next["bubbles"][keep_idx]
	keep["words"] = combined
	var spec: Dictionary = next["sets"][target_set]
	var is_complete: bool = _is_category_satisfied(next, target_set, combined)
	var is_subcat: bool = bool(spec.get("is_subcategory", false)) and str(spec.get("spawn_word", "")) != ""
	if is_complete:
		keep["form"] = "subcat_transform" if is_subcat else "category_pop"
	else:
		keep["form"] = "stack"
	next["bubbles"][keep_idx] = keep

	events.append({
		"type": "booster_link",
		"keep_id": keep_id,
		"absorbed_ids": absorbed_ids,
		"set_id": target_set,
		"words": combined,
	})
	if is_complete:
		events.append({
			"type": "category_completed",
			"id": keep_id,
			"set_id": target_set,
			"title": str(spec["title"]),
			"is_subcategory": is_subcat,
			"spawn_word": str(spec.get("spawn_word", "")),
			"spawn_set": str(spec.get("spawn_set", "")),
		})
	return {"board": next, "events": events}


static func find_lightbulb_hint(board: Dictionary) -> Dictionary:
	## Lightbulb Booster (Original Design): returns a matching pair/group of interactable
	## bubble IDs + category title without spending moves.
	var by_set: Dictionary = {}
	for b in board["bubbles"]:
		var item: Dictionary = b
		if not is_interactable(item):
			continue
		var sid: String = str(item["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		var arr: Array = by_set[sid]
		arr.append(int(item["id"]))
		by_set[sid] = arr

	# Prefer partially stacked sets first
	var best_sid: String = ""
	var best_count: int = 0
	for sid in by_set.keys():
		var ids: Array = by_set[sid]
		if ids.size() >= 2 and ids.size() > best_count:
			best_sid = str(sid)
			best_count = ids.size()
	if best_sid == "":
		return {}
	var spec: Dictionary = board["sets"][best_sid]
	return {
		"set_id": best_sid,
		"title": str(spec["title"]),
		"bubble_ids": by_set[best_sid],
	}


static func apply_booster_compass(board: Dictionary) -> Dictionary:
	## Compass Booster (Original Design): pulls together and merges one valid matching pair
	## on the board for 0 moves.
	var next: Dictionary = _copy_board(board)
	var events: Array = []
	if str(next["status"]) != "playing":
		return {"board": next, "events": [{"type": "booster_failed"}]}

	var hint: Dictionary = find_lightbulb_hint(next)
	if hint.is_empty():
		return {"board": next, "events": [{"type": "booster_failed"}]}

	var ids: Array = hint["bubble_ids"]
	var keep_id: int = int(ids[0])
	var drop_id: int = int(ids[1])
	var keep_i: int = _index_of(next, keep_id)
	var drop_i: int = _index_of(next, drop_id)
	var keep: Dictionary = next["bubbles"][keep_i]
	var drop: Dictionary = next["bubbles"][drop_i]

	var combined := PackedStringArray()
	for w in keep["words"]:
		combined.append(str(w))
	for w in drop["words"]:
		combined.append(str(w))
	keep["words"] = combined
	keep["form"] = "stack"
	next["bubbles"][keep_i] = keep
	next["bubbles"].remove_at(drop_i)

	events.append({
		"type": "booster_compass",
		"keep_id": keep_id,
		"removed_id": drop_id,
		"words": combined,
	})

	var spec: Dictionary = next["sets"][str(keep["set_id"])]
	if _is_category_satisfied(next, str(keep["set_id"]), combined):
		var cur_i: int = _index_of(next, keep_id)
		keep = next["bubbles"][cur_i]
		var is_subcat: bool = bool(spec.get("is_subcategory", false)) and str(spec.get("spawn_word", "")) != ""
		keep["form"] = "subcat_transform" if is_subcat else "category_pop"
		next["bubbles"][cur_i] = keep
		events.append({
			"type": "category_completed",
			"id": keep_id,
			"set_id": str(keep["set_id"]),
			"title": str(spec["title"]),
			"is_subcategory": is_subcat,
			"spawn_word": str(spec.get("spawn_word", "")),
			"spawn_set": str(spec.get("spawn_set", "")),
		})
	return {"board": next, "events": events}


static func get_hammer_credited_words(board: Dictionary, set_id: String) -> PackedStringArray:
	var hmap: Variant = board.get("hammer_credited_words", {})
	if not (hmap is Dictionary) or not (hmap as Dictionary).has(set_id):
		return PackedStringArray()
	var raw: Variant = (hmap as Dictionary)[set_id]
	var out := PackedStringArray()
	if raw is PackedStringArray or raw is Array:
		for w in raw:
			out.append(str(w))
	return out


static func is_hammer_used_on_set(board: Dictionary, set_id: String) -> bool:
	return not get_hammer_credited_words(board, set_id).is_empty()


static func _is_category_satisfied(board: Dictionary, set_id: String, merged_words: PackedStringArray) -> bool:
	var sets_d: Dictionary = board.get("sets", {})
	if not sets_d.has(set_id):
		return false
	var spec: Dictionary = sets_d[set_id]
	var needed: PackedStringArray = spec["words"]
	var req_size: int = int(spec["required_size"])
	var credited := get_hammer_credited_words(board, set_id)
	var eff := PackedStringArray()
	for w in merged_words:
		eff.append(str(w))
	for cw in credited:
		if not eff.has(str(cw)):
			eff.append(str(cw))
	return eff.size() >= req_size and _covers(eff, needed)


static func _count_total_set_sources(board: Dictionary, set_id: String) -> int:
	var total := 0
	for b in board.get("bubbles", []):
		if str((b as Dictionary).get("set_id", "")) == set_id:
			total += 1
	var w2s: Dictionary = board.get("word_to_set", {})
	for w in board.get("waves", []):
		var wd: Dictionary = w
		if bool(wd.get("released", false)):
			continue
		for word_v in wd.get("words", PackedStringArray()):
			if str(w2s.get(str(word_v), "")) == set_id:
				total += 1
	for c_raw in board.get("capsules", []):
		var cd: Dictionary = c_raw
		if bool(cd.get("opened", false)):
			continue
		for cw in cd.get("words", PackedStringArray()):
			if str(w2s.get(str(cw), "")) == set_id:
				total += 1
	var resolved: Dictionary = board.get("resolved_pop_sets", {})
	var sets_d: Dictionary = board.get("sets", {})
	for other_sid in sets_d.keys():
		if resolved.has(other_sid):
			continue
		var ospec: Dictionary = sets_d[other_sid]
		if str(ospec.get("spawn_set", "")) == set_id and str(ospec.get("spawn_word", "")) != "":
			total += 1
	return total


static func is_hammer_eligible_bubble(board: Dictionary, bubble: Dictionary) -> bool:
	if str(board.get("status", "")) != "playing":
		return false
	if str(bubble.get("form", "word")) != "word":
		return false
	var bwords: Variant = bubble.get("words", PackedStringArray())
	var wc: int = 0
	if bwords is PackedStringArray:
		wc = (bwords as PackedStringArray).size()
	elif bwords is Array:
		wc = (bwords as Array).size()
	if wc != 1:
		return false
	if not is_interactable(bubble):
		return false
	var sid := str(bubble.get("set_id", ""))
	var sets_d: Dictionary = board.get("sets", {})
	if sid == "" or not sets_d.has(sid):
		return false
	if (board.get("resolved_pop_sets", {}) as Dictionary).has(sid):
		return false
	if is_hammer_used_on_set(board, sid):
		return false
	# Ensure destroying this single word still leaves at least 2 mergeable entities so a merge is required.
	return _count_total_set_sources(board, sid) >= 3


static func find_eligible_hammer_ids(board: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for b in board.get("bubbles", []):
		var bd: Dictionary = b
		if is_hammer_eligible_bubble(board, bd):
			out.append(int(bd["id"]))
	return out


static func has_eligible_hammer_target(board: Dictionary) -> bool:
	return not find_eligible_hammer_ids(board).is_empty()


static func apply_booster_hammer(board: Dictionary, target_id: int) -> Dictionary:
	## Magic Hammer Booster: destroys one eligible single-word object and credits that word
	## to its original category without spending moves or prematurely completing the category.
	var next: Dictionary = _copy_board(board)
	var events: Array = []
	if str(next.get("status", "")) != "playing":
		return {"board": next, "events": [{"type": "booster_failed", "reason": "not_playing"}]}
	var idx: int = _index_of(next, target_id)
	if idx < 0:
		return {"board": next, "events": [{"type": "booster_failed", "reason": "missing_bubble"}]}
	var target: Dictionary = next["bubbles"][idx]
	if not is_hammer_eligible_bubble(next, target):
		return {"board": next, "events": [{"type": "booster_failed", "reason": "ineligible_target"}]}

	var sid: String = str(target["set_id"])
	var word_str: String = str((target["words"] as PackedStringArray)[0])
	var hmap: Dictionary = next.get("hammer_credited_words", {})
	var arr := PackedStringArray([word_str])
	hmap[sid] = arr
	next["hammer_credited_words"] = hmap
	next["bubbles"].remove_at(idx)

	var mods: Dictionary = next.get("modifiers", {})
	if mods.has(word_str):
		mods.erase(word_str)
		next["modifiers"] = mods

	events.append({
		"type": "booster_hammer",
		"id": target_id,
		"word": word_str,
		"set_id": sid,
		"remaining_words": maxi(int(next["sets"][sid]["required_size"]) - arr.size(), 0),
	})

	var wave_events: Array = _release_eligible_waves(next)
	for wev in wave_events:
		events.append(wev)

	return {"board": next, "events": events}


static func revive_add_moves(board: Dictionary, extra_moves: int) -> Dictionary:
	var next: Dictionary = _copy_board(board)
	var added: int = maxi(extra_moves, 1)
	next["moves"] = int(next["moves"]) + added
	next["moves_from_revive"] = int(next.get("moves_from_revive", 0)) + added
	next["status"] = "playing"
	return {"board": next, "events": [{"type": "revived", "added": added}]}


static func unscramble_bubble(board: Dictionary, bubble_id: int) -> Dictionary:
	var next: Dictionary = _copy_board(board)
	var idx: int = _index_of(next, bubble_id)
	if idx < 0:
		return {"board": next, "events": []}
	var b: Dictionary = next["bubbles"][idx]
	if bool(b.get("scrambled", false)):
		b["scrambled"] = false
		next["bubbles"][idx] = b
		return {"board": next, "events": [{"type": "unscrambled", "id": bubble_id}]}
	return {"board": next, "events": []}


static func has_any_valid_move(board: Dictionary) -> bool:
	var counts: Dictionary = {}
	for b in board["bubbles"]:
		var item: Dictionary = b
		if not is_interactable(item):
			continue
		var sid: String = str(item["set_id"])
		counts[sid] = int(counts.get(sid, 0)) + 1
		if int(counts[sid]) >= 2:
			return true
	return false


static func is_chain_locked(bubble: Dictionary) -> bool:
	return int(bubble.get("chain_lock_count", 0)) > 0


static func is_rescue_enabled(board: Dictionary) -> bool:
	var r: Dictionary = board.get("rescue", {})
	return bool(r.get("enabled", false)) and not (r.get("targets", []) as Array).is_empty()


static func is_all_rescued(board: Dictionary) -> bool:
	if not is_rescue_enabled(board):
		return true
	var r: Dictionary = board.get("rescue", {})
	for t_raw in r.get("targets", []):
		var t: Dictionary = t_raw
		if not bool(t.get("rescued", false)) or int(t.get("remaining", 0)) > 0:
			return false
	return true


static func get_rescue_summary(board: Dictionary) -> Dictionary:
	if not is_rescue_enabled(board):
		return {"enabled": false, "total": 0, "rescued_count": 0, "min_remaining": 0, "all_rescued": true, "targets": []}
	var r: Dictionary = board.get("rescue", {})
	var tlist: Array = r.get("targets", [])
	var done := 0
	var min_rem := 999
	for t_raw in tlist:
		var t: Dictionary = t_raw
		if bool(t.get("rescued", false)) and int(t.get("remaining", 0)) <= 0:
			done += 1
		else:
			min_rem = mini(min_rem, int(t.get("remaining", 0)))
	if min_rem == 999:
		min_rem = 0
	return {
		"enabled": true,
		"total": tlist.size(),
		"rescued_count": done,
		"min_remaining": min_rem,
		"all_rescued": done >= tlist.size(),
		"targets": tlist,
	}


static func is_capsules_enabled(board: Dictionary) -> bool:
	var caps: Variant = board.get("capsules", [])
	return caps is Array and not (caps as Array).is_empty()


static func are_all_capsules_opened(board: Dictionary) -> bool:
	if not is_capsules_enabled(board):
		return true
	for c_raw in (board.get("capsules", []) as Array):
		var c: Dictionary = c_raw
		if not bool(c.get("opened", false)) or int(c.get("remaining", 0)) > 0:
			return false
	return true


static func get_capsules_summary(board: Dictionary) -> Dictionary:
	if not is_capsules_enabled(board):
		return {"enabled": false, "total": 0, "opened_count": 0, "unopened_count": 0, "min_remaining": 0, "all_opened": true, "capsules": []}
	var clist: Array = board.get("capsules", [])
	var opened_n := 0
	var min_rem := 999
	for c_raw in clist:
		var c: Dictionary = c_raw
		if bool(c.get("opened", false)) and int(c.get("remaining", 0)) <= 0:
			opened_n += 1
		else:
			min_rem = mini(min_rem, int(c.get("remaining", 0)))
	if min_rem == 999:
		min_rem = 0
	return {
		"enabled": true,
		"total": clist.size(),
		"opened_count": opened_n,
		"unopened_count": clist.size() - opened_n,
		"min_remaining": min_rem,
		"all_opened": opened_n >= clist.size(),
		"capsules": clist,
	}


static func get_capsule_data(board: Dictionary, capsule_id: String) -> Dictionary:
	for c_raw in board.get("capsules", []):
		var c: Dictionary = c_raw
		if str(c.get("id", "")) == capsule_id:
			return c
	return {}


static func is_interactable(bubble: Dictionary) -> bool:
	var form: String = str(bubble.get("form", "word"))
	if form == "category_pop" or form == "subcat_transform":
		return false
	if int(bubble.get("chain_lock_count", 0)) > 0:
		return false
	if int(bubble.get("frozen_layers", 0)) > 0:
		return false
	if bool(bubble.get("locked", false)):
		return false
	return true


static func _release_eligible_waves(board: Dictionary) -> Array:
	var events: Array = []
	var cleared: int = int(board["cleared"])
	var waves: Array = board["waves"]
	for i in waves.size():
		var w: Dictionary = waves[i]
		if bool(w["released"]):
			continue
		# Release if pop trigger met, OR safety fallback if board has <= 1 interactable pair left
		var trigger: int = int(w["trigger_pops"])
		if cleared >= trigger or (cleared > 0 and not has_any_valid_move(board) and not _has_pending_pop(board)):
			w["released"] = true
			waves[i] = w
			var spawned_ids: Array[int] = []
			var words: PackedStringArray = w["words"]
			for word in words:
				var word_str: String = str(word)
				var sid: String = str(board["word_to_set"].get(word_str, ""))
				if sid == "":
					continue
				var bid: int = int(board["next_id"])
				board["next_id"] = bid + 1
				var mod: Dictionary = board["modifiers"].get(word_str, {})
				var chain_cnt: int = int(mod.get("chain_lock_count", 0))
				board["bubbles"].append({
					"id": bid,
					"words": PackedStringArray([word_str]),
					"set_id": sid,
					"form": "word",
					"frozen_layers": int(mod.get("frozen_layers", 0)),
					"locked": bool(mod.get("locked", false)),
					"hidden": bool(mod.get("hidden", false)),
					"scrambled": bool(mod.get("scrambled", false)),
					"chain_lock_count": chain_cnt,
					"chain_lock_initial": chain_cnt,
				})
				spawned_ids.append(bid)
			events.append({
				"type": "wave_spawned",
				"wave_index": int(w["index"]),
				"bubble_ids": spawned_ids,
			})
	board["waves"] = waves
	return events


static func _tick_modifiers_on_pop(board: Dictionary, events: Array, source_bubble_id: int = -1) -> void:
	var bubbles: Array = board["bubbles"]
	for i in bubbles.size():
		var b: Dictionary = bubbles[i]
		var changed := false
		var cur_chain: int = int(b.get("chain_lock_count", 0))
		if cur_chain > 0:
			var next_chain: int = maxi(cur_chain - 1, 0)
			b["chain_lock_count"] = next_chain
			changed = true
			events.append({
				"type": "chain_lock_decremented",
				"id": int(b["id"]),
				"from_count": cur_chain,
				"to_count": next_chain,
				"unlocked": next_chain == 0,
				"source_bubble_id": source_bubble_id,
			})
		if int(b.get("frozen_layers", 0)) > 0:
			b["frozen_layers"] = int(b["frozen_layers"]) - 1
			changed = true
		if bool(b.get("locked", false)):
			b["locked"] = false
			changed = true
		if bool(b.get("hidden", false)):
			b["hidden"] = false
			changed = true
		if changed:
			bubbles[i] = b
			events.append({"type": "modifier_updated", "id": int(b["id"])})
	board["bubbles"] = bubbles


static func _evaluate_failure_if_needed(board: Dictionary, events: Array) -> void:
	if int(board["cleared"]) >= int(board["goal"]) and is_all_rescued(board) and are_all_capsules_opened(board):
		return
	if _has_pending_pop(board):
		return
	if int(board["moves"]) <= 0:
		board["status"] = "failed"
		events.append({"type": "failed", "cause": "out_of_moves"})


static func _tick_capsules_on_pop(board: Dictionary, events: Array, source_bubble_id: int = -1) -> void:
	if not is_capsules_enabled(board):
		return
	var caps: Array = board["capsules"]
	for i in caps.size():
		var c: Dictionary = caps[i]
		if bool(c.get("opened", false)) or int(c.get("remaining", 0)) <= 0:
			continue
		var prev: int = int(c.get("remaining", 1))
		var nxt: int = maxi(prev - 1, 0)
		c["remaining"] = nxt
		var cap_id: String = str(c.get("id", "capsule_%d" % (i + 1)))
		var req_c: int = int(c.get("required", prev))
		if nxt == 0:
			c["opened"] = true
			caps[i] = c
			var released_ids: Array[int] = []
			var hidden_words: PackedStringArray = c.get("words", PackedStringArray())
			for hw in hidden_words:
				var word_str := str(hw)
				var sid: String = str(board["word_to_set"].get(word_str, ""))
				if sid == "":
					continue
				var bid: int = int(board["next_id"])
				board["next_id"] = bid + 1
				var mod: Dictionary = board["modifiers"].get(word_str, {})
				var chain_cnt: int = int(mod.get("chain_lock_count", 0))
				board["bubbles"].append({
					"id": bid,
					"words": PackedStringArray([word_str]),
					"set_id": sid,
					"form": "word",
					"frozen_layers": int(mod.get("frozen_layers", 0)),
					"locked": bool(mod.get("locked", false)),
					"hidden": bool(mod.get("hidden", false)),
					"scrambled": bool(mod.get("scrambled", false)),
					"chain_lock_count": chain_cnt,
					"chain_lock_initial": chain_cnt,
				})
				released_ids.append(bid)
			events.append({
				"type": "capsule_opened",
				"capsule_id": cap_id,
				"from_count": prev,
				"to_count": 0,
				"required": req_c,
				"bubble_ids": released_ids,
				"words": hidden_words,
				"source_bubble_id": source_bubble_id,
			})
		else:
			caps[i] = c
			events.append({
				"type": "capsule_decremented",
				"capsule_id": cap_id,
				"from_count": prev,
				"to_count": nxt,
				"required": req_c,
				"source_bubble_id": source_bubble_id,
			})
	board["capsules"] = caps


static func _tick_rescue_on_pop(board: Dictionary, events: Array, source_bubble_id: int = -1) -> void:
	if not is_rescue_enabled(board):
		return
	var r: Dictionary = board["rescue"]
	var targets: Array = r["targets"]
	for i in targets.size():
		var t: Dictionary = targets[i]
		var prev: int = int(t.get("remaining", 0))
		if bool(t.get("rescued", false)) or prev <= 0:
			continue
		var nxt: int = maxi(prev - 1, 0)
		t["remaining"] = nxt
		if nxt == 0:
			t["rescued"] = true
			targets[i] = t
			events.append({
				"type": "animal_rescued",
				"target_id": str(t["id"]),
				"from_count": prev,
				"to_count": 0,
				"required": int(t.get("required", 1)),
				"mascot_id": str(t.get("mascot_id", "")),
				"source_bubble_id": source_bubble_id,
			})
		else:
			targets[i] = t
			events.append({
				"type": "rescue_decremented",
				"target_id": str(t["id"]),
				"from_count": prev,
				"to_count": nxt,
				"required": int(t.get("required", 1)),
				"mascot_id": str(t.get("mascot_id", "")),
				"source_bubble_id": source_bubble_id,
			})
	r["targets"] = targets
	board["rescue"] = r


static func _has_pending_pop(board: Dictionary) -> bool:
	for b in board["bubbles"]:
		var item: Dictionary = b
		var f: String = str(item["form"])
		if f == "category_pop" or f == "subcat_transform":
			return true
	return false


static func _pick_link_category(board: Dictionary) -> String:
	var counts: Dictionary = {}
	var word_totals: Dictionary = {}
	for b in board["bubbles"]:
		var item: Dictionary = b
		if not is_interactable(item):
			continue
		var sid: String = str(item["set_id"])
		counts[sid] = int(counts.get(sid, 0)) + 1
		var words: PackedStringArray = item["words"]
		word_totals[sid] = int(word_totals.get(sid, 0)) + words.size()

	var full_match: String = ""
	var partial_match: String = ""
	for sid in counts.keys():
		if int(counts[sid]) < 2:
			continue
		var spec: Dictionary = board["sets"][sid]
		var eff_req: int = maxi(int(spec["required_size"]) - get_hammer_credited_words(board, sid).size(), 1)
		if int(word_totals[sid]) >= eff_req:
			full_match = str(sid)
			break
		if partial_match == "":
			partial_match = str(sid)
	return full_match if full_match != "" else partial_match


static func _covers(have: PackedStringArray, needed: PackedStringArray) -> bool:
	for word in needed:
		var found := false
		for owned in have:
			if str(owned) == str(word):
				found = true
				break
		if not found:
			return false
	return true


static func _index_of(board: Dictionary, bubble_id: int) -> int:
	var bubbles: Array = board["bubbles"]
	for i in bubbles.size():
		var item: Dictionary = bubbles[i]
		if int(item["id"]) == bubble_id:
			return i
	return -1


static func _copy_board(board: Dictionary) -> Dictionary:
	var bubbles: Array = []
	for b in board["bubbles"]:
		var src: Dictionary = b
		var words := PackedStringArray()
		for w in src["words"]:
			words.append(str(w))
		bubbles.append({
			"id": int(src["id"]),
			"words": words,
			"set_id": str(src["set_id"]),
			"form": str(src["form"]),
			"frozen_layers": int(src.get("frozen_layers", 0)),
			"locked": bool(src.get("locked", false)),
			"hidden": bool(src.get("hidden", false)),
			"scrambled": bool(src.get("scrambled", false)),
			"chain_lock_count": int(src.get("chain_lock_count", 0)),
			"chain_lock_initial": int(src.get("chain_lock_initial", 0)),
		})
	var waves_copy: Array = []
	for w in board["waves"]:
		var ws: Dictionary = w
		waves_copy.append({
			"index": int(ws["index"]),
			"trigger_pops": int(ws["trigger_pops"]),
			"words": ws["words"],
			"released": bool(ws["released"]),
		})
	var caps_copy: Array = []
	for c_raw in board.get("capsules", []):
		var cs: Dictionary = c_raw
		var cw := PackedStringArray()
		for w in cs.get("words", PackedStringArray()):
			cw.append(str(w))
		caps_copy.append({
			"id": str(cs.get("id", "")),
			"required": int(cs.get("required", 1)),
			"remaining": int(cs.get("remaining", 1)),
			"opened": bool(cs.get("opened", false)),
			"words": cw,
			"kingdom": str(cs.get("kingdom", "")),
		})
	var hammer_copy: Dictionary = {}
	var raw_hmap: Variant = board.get("hammer_credited_words", {})
	if raw_hmap is Dictionary:
		for hk in (raw_hmap as Dictionary).keys():
			var h_arr := PackedStringArray()
			var raw_v: Variant = (raw_hmap as Dictionary)[hk]
			if raw_v is PackedStringArray or raw_v is Array:
				for hw in raw_v:
					h_arr.append(str(hw))
			hammer_copy[str(hk)] = h_arr
	return {
		"level_id": int(board["level_id"]),
		"level_name": str(board["level_name"]),
		"moves": int(board["moves"]),
		"initial_moves": int(board.get("initial_moves", board["moves"])),
		"moves_used": int(board["moves_used"]),
		"moves_from_streak": int(board["moves_from_streak"]),
		"moves_from_revive": int(board.get("moves_from_revive", 0)),
		"min_required_moves": int(board.get("min_required_moves", 1)),
		"goal": int(board["goal"]),
		"cleared": int(board["cleared"]),
		"displayed_pops": int(board["displayed_pops"]),
		"merges_count": int(board["merges_count"]),
		"streak": int(board["streak"]),
		"streak_required": int(board["streak_required"]),
		"streak_bonus": int(board["streak_bonus"]),
		"spend_move_on_invalid": bool(board["spend_move_on_invalid"]),
		"coin_reward": int(board["coin_reward"]),
		"next_id": int(board["next_id"]),
		"bubbles": bubbles,
		"sets": board["sets"].duplicate(true),
		"word_to_set": board["word_to_set"].duplicate(true),
		"waves": waves_copy,
		"modifiers": board["modifiers"].duplicate(true),
		"rescue": (board.get("rescue", {"enabled": false, "targets": []}) as Dictionary).duplicate(true),
		"capsules": caps_copy,
		"hint_charges": int(board["hint_charges"]),
		"tutorial_id": str(board.get("tutorial_id", "")),
		"mechanic_intro": str(board.get("mechanic_intro", "")),
		"lesson": str(board.get("lesson", "")),
		"resolved_pop_sets": (board.get("resolved_pop_sets", {}) as Dictionary).duplicate(true),
		"hammer_credited_words": hammer_copy,
		"status": str(board["status"]),
	}


static func serialize_board(board: Dictionary) -> Dictionary:
	return _copy_board(board)


static func deserialize_board(snap: Dictionary) -> Dictionary:
	var restored: Dictionary = _copy_board(snap)
	var fixed_bubbles: Array = []
	for b in restored.get("bubbles", []):
		var d: Dictionary = b
		var packed := PackedStringArray()
		for w in d.get("words", []):
			packed.append(str(w))
		d["words"] = packed
		fixed_bubbles.append(d)
	restored["bubbles"] = fixed_bubbles
	var fixed_caps: Array = []
	for c_raw in restored.get("capsules", []):
		var cd: Dictionary = c_raw
		var cw := PackedStringArray()
		for w in cd.get("words", []):
			cw.append(str(w))
		cd["words"] = cw
		fixed_caps.append(cd)
	restored["capsules"] = fixed_caps
	return restored
