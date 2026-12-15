extends SceneTree

## Augments existing approved 2,350-level catalog (res://data/levels/levels.json)
## with Elemental Mystery Capsules on Level 60 (capsule_intro) and selected levels
## across L61..2350, preserving L1..59, existing vocabulary, Chain Locks, and Animal Rescue.
## Validates every modified level through LevelSolver before writing levels.json.

const LEVELS_PATH := "res://data/levels/levels.json"


func _initialize() -> void:
	call_deferred("_run")


func _capsule_specs_for_level(lid: int, is_breather: bool, n_cats: int) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	if lid < 60 or is_breather or n_cats < 4:
		return specs
	if lid == 60:
		specs.append({"req": 1, "size": 2, "mixed": false})
		return specs
	if lid <= 120:
		if lid in [64, 68, 72, 78, 84, 90, 96, 104, 110, 116]:
			var sz := 3 if (lid >= 78 and (lid % 3 == 0 or lid == 78)) else 2
			var rq := 2 if (lid >= 84 and lid % 2 == 0 and n_cats >= 5) else 1
			var mx := (lid >= 90 and lid % 6 == 0)
			specs.append({"req": rq, "size": sz, "mixed": mx})
		return specs
	if lid <= 350:
		if lid % 4 == 0 or lid % 7 == 3:
			if lid >= 132 and (lid % 8 == 0 or lid % 8 == 4) and n_cats >= 6:
				specs.append({"req": 1, "size": 2, "mixed": (lid % 3 == 0)})
				specs.append({"req": 2, "size": 3 if (lid >= 180 and lid % 16 == 0) else 2, "mixed": true})
				return specs
			var sz2 := 3 if (lid % 3 == 0) else 2
			var rq2 := mini(1 + (lid % 2), maxi(n_cats - 2, 1))
			specs.append({"req": rq2, "size": sz2, "mixed": (lid % 5 == 0)})
		return specs
	if lid <= 1000:
		if lid % 4 == 0 or lid % 9 == 5:
			if lid % 8 == 0 and n_cats >= 7:
				specs.append({"req": 1, "size": 2, "mixed": (lid % 3 == 0)})
				specs.append({"req": 2 + (lid % 2), "size": 3 if lid % 16 == 0 else 2, "mixed": true})
				return specs
			specs.append({"req": 1 + (lid % 3), "size": 3 if (lid % 3 != 1) else 2, "mixed": (lid % 2 == 0)})
		return specs
	# 1001..2350
	if lid % 4 == 0 or lid % 11 == 5 or lid == 2350:
		if lid == 2350 or (n_cats >= 10 and lid % 20 == 0):
			specs.append({"req": 1, "size": 2, "mixed": false})
			specs.append({"req": 2, "size": 3, "mixed": true})
			specs.append({"req": 4, "size": 3, "mixed": true})
			return specs
		if lid % 8 == 0 and n_cats >= 8:
			specs.append({"req": 1 + (lid % 2), "size": 2, "mixed": (lid % 3 == 0)})
			specs.append({"req": 2 + (lid % 3), "size": 3, "mixed": true})
			return specs
		specs.append({"req": 1 + (lid % 3), "size": 3 if (lid % 2 == 0) else 2, "mixed": (lid % 3 != 0)})
	return specs


func _try_build_capsules(lvl_raw: Dictionary, specs: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var cand: Dictionary = lvl_raw.duplicate(true)
	var lid: int = int(cand.get("id", 1))
	var sets: Array = cand.get("sets", [])
	var mods: Dictionary = cand.get("modifiers", {})
	var waves: Array = cand.get("waves", [])
	var n_cats: int = sets.size()

	# Keep Level 60 focused purely on Mystery Capsules tutorial
	if lid == 60:
		cand["tutorial_id"] = "capsule_intro"
		cand["mechanic_intro"] = "capsule_intro"
		cand["modifiers"] = {}
		cand["rescue"] = {"enabled": false, "targets": []}
		cand["moves"] = n_cats * 3 + 10
		mods = {}

	# Identify Wave 0 set indices & sets that have blocking modifiers
	var free_w0_count := 0
	for idx in range(sets.size()):
		var s: Dictionary = sets[idx]
		var is_w0: bool = int(s.get("wave", 0)) == 0
		var has_block := false
		for w in s.get("words", []):
			var m: Dictionary = mods.get(str(w), {})
			var mk := str(m.get("kind", ""))
			if mk in ["frozen", "locked", "chain_lock"] or int(m.get("chain_lock_count", 0)) > 0 or int(m.get("frozen_layers", 0)) > 0 or bool(m.get("locked", false)):
				has_block = true
				break
		if is_w0 and not has_block:
			free_w0_count += 1

	var used_words := {}
	var capsules_out: Array = []
	var max_w0_pull: int = maxi((waves[0]["words"] as Array).size() - 8, 0) if not waves.is_empty() else 0
	var pulled_from_w0 := 0

	for ci in range(specs.size()):
		var sp: Dictionary = specs[ci]
		var req: int = clampi(int(sp["req"]), 1, maxi(n_cats - 2, 1))
		var sz: int = clampi(int(sp["size"]), 2, 3)
		var mixed: bool = bool(sp["mixed"])

		# Collect eligible set indices (>= max(2, req)) whose words are clean & keep Wave 0 >= 8 words
		var eligible_indices: Array[int] = []
		for idx in range(maxi(2, req), sets.size()):
			var s: Dictionary = sets[idx]
			# Prefer not touching sets that already have chain_lock/frozen/locked to keep dependency graph clean
			var set_has_blocker := false
			for w in s.get("words", []):
				if mods.has(str(w)):
					set_has_blocker = true
					break
			if set_has_blocker:
				continue
			eligible_indices.append(idx)

		if eligible_indices.is_empty():
			continue

		var picked: Array[String] = []
		if not mixed:
			for idx in eligible_indices:
				var s: Dictionary = sets[idx]
				var is_w0 := int(s.get("wave", 0)) == 0
				if is_w0 and pulled_from_w0 + sz > max_w0_pull:
					continue
				var avail: Array[String] = []
				for w in s.get("words", []):
					var ws := str(w)
					if not used_words.has(ws) and not mods.has(ws):
						avail.append(ws)
				if avail.size() >= sz:
					for k in sz:
						picked.append(avail[k])
					break
		else:
			var shuffled: Array[int] = eligible_indices.duplicate()
			for i in range(shuffled.size() - 1, 0, -1):
				var j: int = rng.randi_range(0, i)
				var tmp: int = shuffled[i]
				shuffled[i] = shuffled[j]
				shuffled[j] = tmp
			for idx in shuffled:
				var s: Dictionary = sets[idx]
				var is_w0 := int(s.get("wave", 0)) == 0
				if is_w0 and pulled_from_w0 + 1 > max_w0_pull:
					continue
				for w in s.get("words", []):
					var ws := str(w)
					if not used_words.has(ws) and not mods.has(ws):
						picked.append(ws)
						if is_w0:
							pulled_from_w0 += 1
						break
				if picked.size() >= sz:
					break
			if picked.size() < sz:
				# Top up if needed while respecting w0 cap
				for idx in shuffled:
					var s: Dictionary = sets[idx]
					var is_w0 := int(s.get("wave", 0)) == 0
					for w in s.get("words", []):
						var ws := str(w)
						if not used_words.has(ws) and not mods.has(ws) and not picked.has(ws):
							if is_w0 and pulled_from_w0 + 1 > max_w0_pull:
								continue
							picked.append(ws)
							if is_w0:
								pulled_from_w0 += 1
							if picked.size() >= sz:
								break
					if picked.size() >= sz:
						break
			# Undo w0 tally if aborted below
			if picked.size() < 2:
				pulled_from_w0 = 0
				for c_prev in capsules_out:
					for pw in (c_prev as Dictionary)["words"]:
						if not waves.is_empty() and (waves[0]["words"] as Array).has(pw):
							pulled_from_w0 += 1

		if picked.size() >= 2:
			if not mixed:
				# Recompute w0 pulls cleanly
				for pw in picked:
					if not waves.is_empty() and (waves[0]["words"] as Array).has(pw):
						pulled_from_w0 += 1
			for pw in picked:
				used_words[pw] = true
			capsules_out.append({
				"id": "cap_%d" % (capsules_out.size() + 1),
				"required_categories": req,
				"words": picked,
			})

	if capsules_out.is_empty():
		return {}

	# Strip capsule words from waves
	for wi in range(waves.size()):
		var wd: Dictionary = waves[wi]
		var kept: Array = []
		for w in wd.get("words", []):
			if not used_words.has(str(w)):
				kept.append(str(w))
		wd["words"] = kept
		waves[wi] = wd
	cand["waves"] = waves
	cand["capsules"] = capsules_out
	return cand


func _run() -> void:
	var raw_text := FileAccess.get_file_as_string(LEVELS_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("Invalid levels.json")
		quit(1)
		return
	var root_dict: Dictionary = parsed
	var levels: Array = root_dict.get("levels", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215

	var cap_levels := 0
	var cap_total := 0
	var cap_3word := 0
	var cap_multi := 0
	var cap_mixed := 0
	var cap_with_chain := 0
	var cap_with_rescue := 0
	var cap_with_both := 0
	var solver_failures := 0

	for i in range(levels.size()):
		var lvl: Dictionary = levels[i]
		var lid: int = int(lvl.get("id", i + 1))
		if lid < 60:
			lvl.erase("capsules")
			levels[i] = lvl
			continue

		lvl.erase("capsules")
		var is_breather: bool = (lid >= 18) and (lid % 7 == 0)
		var sets_arr: Array = lvl.get("sets", [])
		var specs := _capsule_specs_for_level(lid, is_breather, sets_arr.size())
		if specs.is_empty():
			levels[i] = lvl
			continue

		var candidate := _try_build_capsules(lvl, specs, rng)
		if candidate.is_empty():
			levels[i] = lvl
			continue

		var val := LevelSolver.validate_level(candidate)
		if not bool(val.get("ok", false)):
			# Fallback to single safe req=1, size=2 capsule if multi-capsule/high-req clashed with chain locks
			var fallback_cand := _try_build_capsules(lvl, [{"req": 1, "size": 2, "mixed": false}], rng)
			if not fallback_cand.is_empty() and bool(LevelSolver.validate_level(fallback_cand).get("ok", false)):
				candidate = fallback_cand
			else:
				# Keep original validated level without capsules
				levels[i] = lvl
				continue

		levels[i] = candidate
		cap_levels += 1
		var caps: Array = candidate.get("capsules", [])
		cap_total += caps.size()
		if caps.size() >= 2:
			cap_multi += 1
		var word_to_set := {}
		for s in candidate["sets"]:
			for w in (s as Dictionary)["words"]:
				word_to_set[str(w)] = str((s as Dictionary)["id"])
		for c_raw in caps:
			var cd: Dictionary = c_raw
			var cw: Array = cd["words"]
			if cw.size() >= 3:
				cap_3word += 1
			var seen_s := {}
			for w in cw:
				seen_s[str(word_to_set.get(str(w), ""))] = true
			if seen_s.size() > 1:
				cap_mixed += 1

		var has_chain := false
		for mk in (candidate.get("modifiers", {}) as Dictionary).keys():
			var mv: Dictionary = candidate["modifiers"][mk]
			if str(mv.get("kind", "")) == "chain_lock" or int(mv.get("chain_lock_count", 0)) > 0:
				has_chain = true
				break
		var has_rescue := bool((candidate.get("rescue", {}) as Dictionary).get("enabled", false))
		if has_chain:
			cap_with_chain += 1
		if has_rescue:
			cap_with_rescue += 1
		if has_chain and has_rescue:
			cap_with_both += 1

	root_dict["levels"] = levels
	var out_json := JSON.stringify(root_dict)
	var abs_out := ProjectSettings.globalize_path(LEVELS_PATH)
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	if f == null:
		push_error("Failed to open levels.json for writing")
		quit(1)
		return
	f.store_string(out_json)
	f.close()

	print("CAPSULE_LEVEL_AUGMENT_OK levels=%d total_capsules=%d three_word=%d multi_cap=%d mixed_cat=%d with_chain=%d with_rescue=%d with_both=%d failures=%d" % [
		cap_levels, cap_total, cap_3word, cap_multi, cap_mixed, cap_with_chain, cap_with_rescue, cap_with_both, solver_failures
	])
	quit(0)
