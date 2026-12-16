extends SceneTree

## Rebalances all 2,350 Merge Bubbles levels from category_word_catalog.json using the
## Easy-to-Medium progression table, gentle curated L1-20 everyday onboarding, staged waves (<=16),
## Chain Lock / Animal Rescue / Mystery Capsule progression, generous Three-Star move slack,
## and live LevelSolver validation on every single level.

const CATALOG_PATH := "res://data/levels/category_word_catalog.json"
const LEVELS_OUT := "res://data/levels/levels.json"
const AUDIT_CSV_OUT := "res://../reports/special_mechanics_rebalance/level_audit_2350.csv"
const AUDIT_JSON_OUT := "res://../reports/special_mechanics_rebalance/level_audit_2350.json"

const EARLY_FAMILIAR_IDS := [
	"fruits_everyday", "farm_animals", "zoo_animals", "baby_animals",
	"colors_core", "veggies_everyday", "birds_common", "water_birds",
	"everyday_clothes", "body_parts", "furniture_home", "drinks_everyday",
	"hot_drinks", "sports_popular", "transport_all", "kitchen_utensils",
	"flowers_garden", "number_words", "kids_toys", "school_supplies",
	"instruments_all", "seasons", "weather_basic", "ocean_animals",
	"sweet_treats", "bakery_items", "forest_animals", "sea_animals"
]


func _initialize() -> void:
	call_deferred("_run")


func _pick_combo(cat: Dictionary, word_uses: Dictionary, used_words_lower: Dictionary, seen_sigs: Dictionary, lid: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var words: Array = cat.get("words", [])
	var n := words.size()
	if n < 4:
		return PackedStringArray()
	if n == 4:
		var exact := PackedStringArray()
		for w in words:
			var ws := str(w)
			if used_words_lower.has(ws.to_lower()):
				return PackedStringArray()
			exact.append(ws)
		return exact

	var best_score := Vector3(1e12, 1e12, 1e12)
	var best_pick := PackedStringArray()
	for start in n:
		var avail: Array = []
		for off in n:
			var ws := str(words[(start + off) % n])
			if not used_words_lower.has(ws.to_lower()):
				avail.append({"w": ws, "use": int(word_uses.get(ws.to_lower(), 0)), "ord": off})
		if avail.size() < 4:
			continue
		avail.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["use"]) != int(b["use"]):
				return int(a["use"]) < int(b["use"])
			return int(a["ord"]) < int(b["ord"])
		)
		var pick := PackedStringArray()
		var lower_keys: Array[String] = []
		var total_uses := 0
		for k in 4:
			var d: Dictionary = avail[k]
			var ws := str(d["w"])
			pick.append(ws)
			lower_keys.append(ws.to_lower())
			total_uses += int(d["use"])
		lower_keys.sort()
		var sig := str(cat["id"]) + ":" + "|".join(lower_keys)
		var last_seen := int(seen_sigs.get(sig, -9999))
		var reuse_pen := 1000.0 if (lid - last_seen) < 45 else 0.0
		var score := Vector3(reuse_pen, float(total_uses), rng.randf())
		if score < best_score:
			best_score = score
			best_pick = pick
	return best_pick


func _pick_from_pool(
	pool: Array, count: int, lid: int,
	used_cids: Dictionary, used_excl: Dictionary, used_cgs: Dictionary, used_words_lower: Dictionary,
	cat_last: Dictionary, cat_uses: Dictionary, word_uses: Dictionary, seen_sigs: Dictionary,
	chosen_sets: Array, rng: RandomNumberGenerator
) -> int:
	if count <= 0 or pool.is_empty():
		return 0
	var candidates: Array = []
	var cooldown := 10 if lid <= 20 else (18 if lid <= 50 else 30)
	for cat_v in pool:
		var cat: Dictionary = cat_v
		var cid := str(cat["id"])
		if used_cids.has(cid):
			continue
		var excl := str(cat.get("exclusive_group", ""))
		if excl != "" and used_excl.has(excl):
			continue
		var cg_hit := false
		for cg in cat.get("conflict_groups", []):
			if used_cgs.has(str(cg)):
				cg_hit = true
				break
		if cg_hit:
			continue
		var gap := lid - int(cat_last.get(cid, -9999))
		var cool_pen := maxi(0, cooldown - gap) * 100
		var min_w := 999999
		var zero_cnt := 0
		for w in cat.get("words", []):
			var u := int(word_uses.get(str(w).to_lower(), 0))
			if u < min_w:
				min_w = u
			if u == 0:
				zero_cnt += 1
		candidates.append({
			"p0": cool_pen,
			"p1": min_w,
			"p2": int(cat_uses.get(cid, 0)),
			"p3": -zero_cnt * 5,
			"p4": rng.randf(),
			"cat": cat,
		})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["p0"]) != int(b["p0"]):
			return int(a["p0"]) < int(b["p0"])
		if int(a["p1"]) != int(b["p1"]):
			return int(a["p1"]) < int(b["p1"])
		if int(a["p2"]) != int(b["p2"]):
			return int(a["p2"]) < int(b["p2"])
		if int(a["p3"]) != int(b["p3"]):
			return int(a["p3"]) < int(b["p3"])
		return float(a["p4"]) < float(b["p4"])
	)

	var picked := 0
	for item in candidates:
		if picked >= count:
			break
		var cat: Dictionary = item["cat"]
		var cid := str(cat["id"])
		var excl := str(cat.get("exclusive_group", ""))
		if excl != "" and used_excl.has(excl):
			continue
		var cg_hit := false
		for cg in cat.get("conflict_groups", []):
			if used_cgs.has(str(cg)):
				cg_hit = true
				break
		if cg_hit:
			continue
		var combo := _pick_combo(cat, word_uses, used_words_lower, seen_sigs, lid, rng)
		if combo.is_empty():
			continue

		used_cids[cid] = true
		if excl != "":
			used_excl[excl] = true
		for cg in cat.get("conflict_groups", []):
			used_cgs[str(cg)] = true
		var lkeys: Array[String] = []
		var words_arr: Array = []
		for w in combo:
			used_words_lower[w.to_lower()] = true
			word_uses[w.to_lower()] = int(word_uses.get(w.to_lower(), 0)) + 1
			lkeys.append(w.to_lower())
			words_arr.append(w)
		lkeys.sort()
		cat_last[cid] = lid
		cat_uses[cid] = int(cat_uses.get(cid, 0)) + 1
		seen_sigs[cid + ":" + "|".join(lkeys)] = lid

		chosen_sets.append({
			"id": cid,
			"title": str(cat["title"]),
			"words": words_arr,
			"required_size": 4,
			"is_subcategory": false,
			"spawn_word": "",
			"spawn_set": "",
			"wave": 0,
			"_tier": str(cat["tier"]),
		})
		picked += 1
	return picked


func _assign_waves(sets_list: Array, force_compact_w0: bool = false) -> Array:
	var n := sets_list.size()
	if n <= 4:
		var w0: Array = []
		for s in sets_list:
			(s as Dictionary)["wave"] = 0
			for w in (s as Dictionary)["words"]:
				w0.append(w)
		return [{"index": 0, "trigger_pops": 0, "words": w0}]

	var w0_count := 3 if (n == 5 or force_compact_w0) else 4
	var waves_sets: Array = [sets_list.slice(0, w0_count)]
	var idx := w0_count
	while idx < n:
		waves_sets.append(sets_list.slice(idx, mini(idx + 2, n)))
		idx += 2

	var waves: Array = []
	for wi in waves_sets.size():
		var grp: Array = waves_sets[wi]
		var trig := 0 if wi == 0 else mini(wi * 2, n - grp.size())
		var w_words: Array = []
		for s in grp:
			(s as Dictionary)["wave"] = wi
			for w in (s as Dictionary)["words"]:
				w_words.append(w)
		waves.append({"index": wi, "trigger_pops": trig, "words": w_words})
	return waves


func _assign_modifiers(sets_list: Array, mod_plan: Array, rng: RandomNumberGenerator) -> Dictionary:
	if mod_plan.is_empty():
		return {}
	var max_wave := 0
	for s in sets_list:
		max_wave = maxi(max_wave, int((s as Dictionary)["wave"]))
	var modifiers := {}
	var used_sets := {}

	for mp in mod_plan:
		var m_kind := str(mp["kind"])
		var layers := int(mp["layers"])
		var eligible: Array = []
		for idx in range(2, sets_list.size()):
			var s: Dictionary = sets_list[idx]
			if used_sets.has(str(s["id"])):
				continue
			if m_kind in ["frozen", "locked"]:
				var req_pops := 1 if m_kind == "locked" else layers
				if int(s["wave"]) * 2 + req_pops > idx:
					continue
				if max_wave > 0 and int(s["wave"]) == max_wave:
					var last_w_cnt := 0
					for sx in sets_list:
						if int((sx as Dictionary)["wave"]) == max_wave:
							last_w_cnt += 1
					if last_w_cnt < 2:
						continue
			eligible.append(s)

		if eligible.is_empty():
			for idx in range(2, sets_list.size()):
				var s: Dictionary = sets_list[idx]
				if not used_sets.has(str(s["id"])) and not (m_kind in ["frozen", "locked"]):
					eligible.append(s)
		if eligible.is_empty():
			continue

		var chosen_s: Dictionary = eligible[rng.randi_range(0, eligible.size() - 1)]
		used_sets[str(chosen_s["id"])] = true
		var words: Array = chosen_s["words"]
		var target_word := str(words[rng.randi_range(0, words.size() - 1)])
		var entry := {"kind": m_kind}
		if m_kind == "frozen":
			entry["frozen_layers"] = layers
		elif m_kind == "locked":
			entry["locked"] = true
		elif m_kind == "hidden":
			entry["hidden"] = true
		elif m_kind == "scrambled":
			entry["scrambled"] = true
		modifiers[target_word] = entry
	return modifiers


func _assign_chain_locks(sets_list: Array, waves: Array, modifiers: Dictionary, lid: int, n_locks: int, max_c: int, rng: RandomNumberGenerator) -> void:
	if n_locks <= 0:
		return
	var wave_trigs := {}
	for w in waves:
		wave_trigs[int((w as Dictionary)["index"])] = int((w as Dictionary)["trigger_pops"])
	var cands: Array = []
	var start_idx := 1 if (n_locks == 1 and max_c <= 1 and sets_list.size() >= 3) else 2
	for idx in range(start_idx, sets_list.size()):
		var s: Dictionary = sets_list[idx]
		var w_idx := int(s["wave"])
		var trig := int(wave_trigs.get(w_idx, 0))
		var pops_present := idx - trig
		var cap := mini(max_c, pops_present)
		if cap >= 1:
			var has_caps := not (s.get("_cap_words", {}) as Dictionary).is_empty()
			# Strongly prefer placing chain locks on separate categories from capsules and on Wave 0
			cands.append({"cap_prio": 1 if has_caps else 0, "w_prio": 0 if w_idx == 0 else 1, "idx": idx, "s": s, "cap": cap})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["cap_prio"]) != int(b["cap_prio"]):
			return int(a["cap_prio"]) < int(b["cap_prio"])
		if int(a["w_prio"]) != int(b["w_prio"]):
			return int(a["w_prio"]) < int(b["w_prio"])
		return int(a["idx"]) < int(b["idx"])
	)
	var placed := 0
	var used_ids := {}
	for item in cands:
		if placed >= n_locks:
			break
		var s: Dictionary = item["s"]
		var cap := int(item["cap"])
		if used_ids.has(str(s["id"])):
			continue
		var has_blocker := false
		for w in s["words"]:
			var mk := str((modifiers.get(str(w), {}) as Dictionary).get("kind", ""))
			if mk in ["frozen", "locked"]:
				has_blocker = true
				break
		if has_blocker:
			continue
		var cap_ws: Dictionary = s.get("_cap_words", {})
		var free_ws: Array[String] = []
		for w in s["words"]:
			var ws := str(w)
			if not modifiers.has(ws) and not cap_ws.has(ws):
				free_ws.append(ws)
		if free_ws.is_empty():
			continue
		var cnt := 1
		if max_c > 1:
			cnt = max_c if (placed == 0 and cap >= max_c) else mini(cap, 1 + ((lid + placed) % max_c))
		var target := free_ws[rng.randi_range(0, free_ws.size() - 1)]
		modifiers[target] = {"kind": "chain_lock", "chain_lock_count": cnt}
		used_ids[str(s["id"])] = true
		placed += 1


func _build_special_plan(lid: int, n_cats: int, is_breather: bool, counts: Dictionary, consec_normal: int, rng: RandomNumberGenerator) -> Dictionary:
	# Special-mechanic scheduler for L7..2350 (L1..6 & L9 are handled explicitly / handcrafted):
	# - L3: Chain Lock intro (1 obj)
	# - L6: Animal Rescue intro (1 obj)
	# - L9: Mystery Capsule intro (1 obj)
	# - L11, L14, L17, L20: modifier intro levels kept normal (0 special)
	# - L15: First double-feature level (Chain Lock + Animal Rescue)
	# - Max consecutive normal levels strictly <= 2
	# - Total special objects strictly 0..3; balanced L/R/C representation
	var out := {"locks": 0, "max_c": 0, "rescue": 0, "rescue_req": 0, "capsules": [], "extra": 0}
	if lid == 8 or lid == 11 or lid == 14 or lid == 17 or lid == 20:
		return out

	var pin_locks := -1
	var pin_rescue := -1
	var pin_caps := -1
	if lid == 10:
		pin_locks = 0; pin_rescue = 1; pin_caps = 0
	elif lid == 12:
		pin_locks = 0; pin_rescue = 0; pin_caps = 1
	elif lid == 15:
		pin_locks = 1; pin_rescue = 1; pin_caps = 0
	elif lid == 18:
		pin_locks = 0; pin_rescue = 1; pin_caps = 1
	elif lid == 107:
		pin_locks = 1; pin_rescue = 1; pin_caps = 0 # Preserve double-feature L+R milestone at L107
	elif lid == 2350:
		pin_locks = 1; pin_rescue = 1; pin_caps = 1

	var is_pinned := (pin_locks >= 0)
	if not is_pinned and consec_normal < 2:
		var norm_p := 0.58 if is_breather else (0.34 if lid <= 30 else 0.25)
		if rng.randf() < norm_p:
			return out

	# Determine target distinct mechanics & total special objects per bracket
	var want_l := 0
	var want_r := 0
	var want_c := 0
	if is_pinned:
		want_l = pin_locks
		want_r = pin_rescue
		want_c = pin_caps
	else:
		var diff_mechs := 1
		var roll := rng.randf()
		if lid <= 14:
			diff_mechs = 1
		elif lid <= 60:
			diff_mechs = 2 if roll < 0.36 else 1
		else:
			if roll < 0.14 and n_cats >= 5:
				diff_mechs = 3
			elif roll < 0.50:
				diff_mechs = 2
			else:
				diff_mechs = 1

		# Order mechanics by deficit (lowest appearance count first) with small tie jitter
		var mechs := [
			{"k": "L", "c": int(counts["L"]) + rng.randi_range(0, 4)},
			{"k": "R", "c": int(counts["R"]) + rng.randi_range(0, 4)},
			{"k": "C", "c": int(counts["C"]) + rng.randi_range(0, 4)},
		]
		if n_cats < 3:
			# Capsules require at least 3 categories so one category can complete before capsule opens
			for m in mechs:
				if str(m["k"]) == "C":
					m["c"] = 9999999
		mechs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["c"]) < int(b["c"])
		)

		if diff_mechs == 1:
			var k1 := str(mechs[0]["k"])
			if k1 == "L":
				if lid <= 14 or n_cats < 4:
					want_l = 1
				elif lid <= 60:
					want_l = 1 if (rng.randf() < 0.60) else 2
				elif lid <= 250:
					want_l = 1 + (1 if rng.randf() < 0.45 else 0)
				else:
					want_l = 1 + (2 if rng.randf() < 0.25 else (1 if rng.randf() < 0.55 else 0))
				want_l = mini(want_l, mini(3, maxi(1, n_cats - 1)))
			elif k1 == "R":
				want_r = 1
			else:
				if lid <= 60:
					want_c = 1
				elif lid <= 250:
					want_c = 2 if (n_cats >= 6 and rng.randf() < 0.32) else 1
				else:
					if n_cats >= 7 and rng.randf() < 0.18:
						want_c = 3
					elif n_cats >= 6 and rng.randf() < 0.40:
						want_c = 2
					else:
						want_c = 1
		elif diff_mechs == 2:
			# Balance pairs (L+R, L+C, R+C); never exceed 3 total objects
			var k_a := str(mechs[0]["k"])
			var k_b := str(mechs[1]["k"])
			if k_b == "C" and n_cats < 3:
				k_b = "R" if k_a != "R" else "L"
			for kk in [k_a, k_b]:
				if kk == "L":
					want_l = 1
				elif kk == "R":
					want_r = 1
				else:
					want_c = 1
			if lid >= 101 and n_cats >= 6 and rng.randf() < 0.30:
				if want_l == 1 and want_r == 1:
					want_l = 2
				elif want_l == 1 and want_c == 1:
					if rng.randf() < 0.5:
						want_l = 2
					else:
						want_c = 2
				elif want_r == 1 and want_c == 1 and n_cats >= 7:
					want_c = 2
		else:
			want_l = 1
			want_r = 1
			want_c = 1

	# Enforce strict hard cap <= 3 special objects
	while want_l + want_r + want_c > 3:
		if want_l > 1:
			want_l -= 1
		elif want_c > 1:
			want_c -= 1
		else:
			want_r = 0

	# Populate difficulty-appropriate countdowns & capsule word sizes
	if want_l > 0:
		var max_c := 1
		if lid <= 30:
			max_c = 1
		elif lid <= 120:
			max_c = 2 if n_cats >= 4 else 1
		elif lid <= 500:
			max_c = 2 if rng.randf() < 0.6 else 3
		else:
			max_c = 3 if rng.randf() < 0.55 else 2
		max_c = mini(max_c, maxi(1, n_cats - 2))
		out["locks"] = want_l
		out["max_c"] = max_c
		out["extra"] = maxi(int(out["extra"]), 1 if max_c <= 1 else 2)

	if want_r > 0:
		var rreq := 1
		if lid <= 30:
			rreq = 1
		elif lid <= 100:
			rreq = 1 if rng.randf() < 0.45 else 2
		elif lid <= 350:
			rreq = 2 if rng.randf() < 0.60 else 3
		elif lid <= 1000:
			rreq = rng.randi_range(2, 4)
		else:
			rreq = 5 if lid == 2350 else rng.randi_range(3, 5)
		out["rescue"] = 1
		out["rescue_req"] = mini(maxi(1, rreq), n_cats)
		out["extra"] = maxi(int(out["extra"]), 1)

	if want_c > 0:
		var cap_specs: Array = []
		for ci in want_c:
			var sz := 2
			if lid >= 24 and n_cats >= 4:
				sz = 3 if (ci > 0 or (lid >= 60 and rng.randf() < 0.48)) else 2
			var creq := 1
			if lid <= 30:
				creq = 1
			elif lid <= 120:
				creq = 1 if ci == 0 else mini(2, maxi(1, n_cats - 2))
			elif lid <= 500:
				creq = mini(1 + ci + (1 if rng.randf() < 0.35 else 0), maxi(1, n_cats - 2))
			else:
				creq = mini(1 + ci + rng.randi_range(0, 1), maxi(1, n_cats - 2))
			cap_specs.append({"req": creq, "size": sz, "mixed": (lid >= 36 and (ci > 0 or rng.randf() < 0.45))})
		out["capsules"] = cap_specs
		out["extra"] = maxi(int(out["extra"]), 1)

	return out


func _assign_capsules(chosen_sets: Array, waves: Array, specs: Array, rng: RandomNumberGenerator) -> Array:
	if specs.is_empty():
		return []
	var n_cats := chosen_sets.size()
	var used_words := {}
	var out: Array = []

	for ci in specs.size():
		var spec: Dictionary = specs[ci]
		var req := mini(maxi(1, int(spec["req"])), maxi(1, n_cats - 2))
		var sz := int(spec["size"])
		var mixed := bool(spec.get("mixed", false))
		var eligible: Array = []
		var start_e := 1 if (req == 1 and n_cats == 3) else maxi(2, req)
		for idx in range(start_e, n_cats):
			eligible.append({"idx": idx, "s": chosen_sets[idx]})
		if eligible.is_empty():
			continue

		var picked: Array[String] = []
		if not mixed:
			eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var wa := 0 if int((a["s"] as Dictionary)["wave"]) == 0 else 1
				var wb := 0 if int((b["s"] as Dictionary)["wave"]) == 0 else 1
				if wa != wb:
					return wa < wb
				return int(a["idx"]) < int(b["idx"])
			)
			for item in eligible:
				var avail: Array[String] = []
				for w in (item["s"] as Dictionary)["words"]:
					var ws := str(w)
					if not used_words.has(ws):
						avail.append(ws)
				if avail.size() >= sz:
					for k in sz:
						picked.append(avail[k])
					break
		else:
			var pool := eligible.duplicate()
			for i in range(pool.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = pool[i]
				pool[i] = pool[j]
				pool[j] = tmp
			for item in pool:
				for w in (item["s"] as Dictionary)["words"]:
					var ws := str(w)
					if not used_words.has(ws):
						picked.append(ws)
						break
				if picked.size() >= sz:
					break
			if picked.size() < sz:
				for item in eligible:
					for w in (item["s"] as Dictionary)["words"]:
						var ws := str(w)
						if not used_words.has(ws) and not picked.has(ws):
							picked.append(ws)
							if picked.size() >= sz:
								break
					if picked.size() >= sz:
						break
		if picked.size() < 2:
			continue
		for pw in picked:
			used_words[pw] = true
		var pw_out: Array = []
		for k in mini(picked.size(), 3):
			pw_out.append(picked[k])
		out.append({
			"id": "cap_%d" % (ci + 1),
			"required_categories": req,
			"words": pw_out,
		})

	if out.is_empty():
		return []
	for s_v in chosen_sets:
		var s := s_v as Dictionary
		var cws := {}
		for w in s["words"]:
			if used_words.has(str(w)):
				cws[str(w)] = true
		s["_cap_words"] = cws
	for w_v in waves:
		var w_e := w_v as Dictionary
		var kept: Array = []
		for ww in w_e["words"]:
			if not used_words.has(str(ww)):
				kept.append(ww)
		w_e["words"] = kept
	return out


func _level_spec(lid: int) -> Dictionary:
	var is_breather := (lid >= 18) and (lid % 7 == 0)
	var tut_id := ""
	var mech_intro := ""
	if lid == 5:
		tut_id = "lightbulb_booster"
	elif lid == 8:
		tut_id = "compass_booster"
	elif lid == 11:
		tut_id = "frozen_bubbles"
		mech_intro = "frozen"
	elif lid == 14:
		tut_id = "locked_bubbles"
		mech_intro = "locked"
	elif lid == 17:
		tut_id = "hidden_bubbles"
		mech_intro = "hidden"
	elif lid == 20:
		tut_id = "scrambled_bubbles"
		mech_intro = "scrambled"

	var n_cats := 2
	var med_frac := 0.0
	var extra := 10
	var mods: Array = []

	if lid <= 5:
		n_cats = 2
		med_frac = 0.0
		extra = 10 - (lid - 4)
	elif lid <= 10:
		# Bracket 6-10: 2-3 cats, 100% easy (L7 is 2 cats; L8, L10 are 3 cats)
		n_cats = 2 if lid == 7 else 3
		med_frac = 0.0
		extra = 10
	elif lid <= 20:
		# Bracket 11-20: strictly 3 cats, 100% easy
		n_cats = 3
		med_frac = 0.0
		extra = 9 - (lid - 11) / 5
		if lid == 11:
			mods = [{"kind": "frozen", "layers": 1}]
		elif lid == 14:
			mods = [{"kind": "locked", "layers": 1}]
		elif lid == 17:
			mods = [{"kind": "hidden", "layers": 1}]
		elif lid == 20:
			mods = [{"kind": "scrambled", "layers": 1}]
		elif lid in [12, 13]:
			mods = [{"kind": "frozen", "layers": 1}]
		elif lid in [15, 16]:
			mods = [{"kind": "locked", "layers": 1}]
		elif not is_breather:
			var c1 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c1[lid % 4], "layers": 1}]
	elif lid <= 30:
		# Bracket 21-30: 3-4 cats, 100% easy
		n_cats = 3 if (lid == 21 or is_breather or lid % 2 == 0) else 4
		med_frac = 0.0
		extra = 9 if is_breather else (8 - (lid - 21) / 6)
		if not is_breather:
			var c2 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c2[lid % 4], "layers": 1}]
	elif lid <= 50:
		# Bracket 31-50: strictly 4 cats, 95% easy / 5% medium
		n_cats = 4
		med_frac = 0.0 if lid == 31 else 0.05
		extra = 10 if lid == 31 else (9 if is_breather else (8 - (lid - 31) / 10))
		if not is_breather and lid != 31:
			var c3 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c3[lid % 4], "layers": 1}]
			if lid >= 42 and lid % 2 == 0:
				mods.append({"kind": c3[(lid + 1) % 4], "layers": 1})
	elif lid <= 100:
		# Bracket 51-100: 4-5 cats, 90% easy / 10% medium
		n_cats = 5 if lid == 60 else (4 if (is_breather or lid % 3 == 1) else 5)
		med_frac = 0.0 if lid == 60 else 0.10
		extra = 10 if lid == 60 else (9 if is_breather else 7)
		if not is_breather and lid != 60:
			var c4 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c4[lid % 4], "layers": 1}, {"kind": c4[(lid + 2) % 4], "layers": 1}]
	elif lid <= 250:
		# Bracket 101-250: 5-6 cats, 85% easy / 15% medium
		n_cats = 5 if (is_breather or lid % 3 == 1) else 6
		med_frac = 0.15
		extra = 8 if is_breather else 6
		if is_breather:
			mods = [{"kind": "frozen", "layers": 1}]
		else:
			var c5 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c5[lid % 4], "layers": 1}, {"kind": c5[(lid + 2) % 4], "layers": 1}]
	elif lid <= 500:
		# Bracket 251-500: 6-7 cats, 80% easy / 20% medium
		n_cats = 6 if (is_breather or lid % 3 == 1) else 7
		med_frac = 0.20
		extra = 7 if is_breather else 6
		if is_breather:
			mods = [{"kind": "hidden", "layers": 1}]
		else:
			var c6 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c6[lid % 4], "layers": 2 if (lid >= 400 and lid % 5 == 0) else 1}, {"kind": c6[(lid + 1) % 4], "layers": 1}]
			if lid % 3 != 0:
				mods.append({"kind": c6[(lid + 2) % 4], "layers": 1})
	elif lid <= 750:
		# Bracket 501-750: 7-8 cats, 75% easy / 25% medium
		n_cats = 7 if (is_breather or lid % 3 == 1) else 8
		med_frac = 0.25
		extra = 7 if is_breather else 5
		if is_breather:
			mods = [{"kind": "hidden", "layers": 1}]
		else:
			var c7 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c7[lid % 4], "layers": 2 if lid % 5 == 0 else 1}, {"kind": c7[(lid + 1) % 4], "layers": 1}, {"kind": c7[(lid + 2) % 4], "layers": 1}]
	elif lid <= 1000:
		# Bracket 751-1000: 7-9 cats, 70% easy / 30% medium
		if is_breather:
			n_cats = 7
		else:
			n_cats = 8 if lid % 2 == 0 else 9
		med_frac = 0.30
		extra = 7 if is_breather else 5
		if is_breather:
			mods = [{"kind": "scrambled", "layers": 1}]
		else:
			var c8 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": c8[lid % 4], "layers": 2 if lid % 4 == 0 else 1}, {"kind": c8[(lid + 1) % 4], "layers": 1}, {"kind": c8[(lid + 2) % 4], "layers": 1}]
	elif lid <= 1500:
		# Bracket 1001-1500: 8-10 cats, 65% easy / 35% medium
		if is_breather:
			n_cats = 8
		elif lid < 1250:
			n_cats = 8 if lid % 3 == 1 else 9
		else:
			n_cats = 9 if lid % 3 != 0 else 10
		med_frac = 0.35
		extra = 6 if is_breather else 5
		if is_breather:
			mods = [{"kind": "scrambled", "layers": 1}]
		else:
			var c9 := ["frozen", "locked", "hidden", "scrambled"]
			mods = [{"kind": "frozen", "layers": 2 if lid % 4 == 0 else 1}, {"kind": "locked", "layers": 1}, {"kind": c9[(lid + 2) % 4], "layers": 1}]
			if n_cats >= 9 and lid % 2 == 0:
				mods.append({"kind": c9[(lid + 3) % 4], "layers": 1})
	elif lid <= 2000:
		# Bracket 1501-2000: 9-11 cats, 60% easy / 40% medium
		if is_breather:
			n_cats = 9
		elif lid < 1750:
			n_cats = 9 if lid % 3 == 1 else 10
		else:
			n_cats = 10 if lid % 3 != 0 else 11
		med_frac = 0.40
		extra = 6 if is_breather else 5
		if is_breather:
			mods = [{"kind": "hidden", "layers": 1}, {"kind": "scrambled", "layers": 1}]
		else:
			mods = [{"kind": "frozen", "layers": 2 if lid % 3 == 0 else 1}, {"kind": "locked", "layers": 1}, {"kind": "hidden", "layers": 1}, {"kind": "scrambled", "layers": 1}]
	else:
		# Bracket 2001-2350: 10-12 cats, 55% easy / 45% medium
		if lid == 2350:
			n_cats = 12
		elif is_breather:
			n_cats = 10
		elif lid < 2180:
			n_cats = 10 if lid % 3 == 1 else 11
		else:
			n_cats = 11 if lid % 3 != 0 else 12
		med_frac = 0.45
		extra = 6 if is_breather else (5 if lid % 100 == 0 or lid == 2350 else 4)
		if is_breather:
			mods = [{"kind": "hidden", "layers": 1}, {"kind": "scrambled", "layers": 1}]
		else:
			mods = [{"kind": "frozen", "layers": 2 if lid % 3 == 0 else 1}, {"kind": "locked", "layers": 1}, {"kind": "hidden", "layers": 1}, {"kind": "scrambled", "layers": 1}]

	return {
		"n_cats": n_cats, "med_frac": med_frac, "extra": maxi(4, extra),
		"mods": mods, "tut_id": tut_id, "mech_intro": mech_intro, "is_breather": is_breather,
	}


func _handcrafted_levels() -> Dictionary:
	var out := {}
	# L1: Exact Section 4 example (Fruits + Animals, 2 cats, 8 words)
	out[1] = {
		"id": 1, "name": "Level 1", "moves": 16, "goal": 2,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1001, "tutorial_id": "first_merge",
		"lesson": "", "mechanic_intro": "", "hint_charges": 2,
		"sets": [
			{"id": "fruits_l1", "title": "Fruits", "words": ["Apple", "Mango", "Banana", "Orange"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "animals_l1", "title": "Animals", "words": ["Dog", "Cat", "Lion", "Tiger"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Apple", "Mango", "Banana", "Orange", "Dog", "Cat", "Lion", "Tiger"]}],
		"modifiers": {},
		"rescue": {"enabled": false, "targets": []},
	}
	# L2: 2 ultra-familiar categories (8 words), contextual_idle tutorial
	out[2] = {
		"id": 2, "name": "Level 2", "moves": 16, "goal": 2,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1002, "tutorial_id": "contextual_idle",
		"lesson": "", "mechanic_intro": "", "hint_charges": 2,
		"sets": [
			{"id": "colors_l2", "title": "Colors", "words": ["Red", "Blue", "Green", "Yellow"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "drinks_l2", "title": "Drinks", "words": ["Water", "Milk", "Juice", "Tea"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Red", "Blue", "Green", "Yellow", "Water", "Milk", "Juice", "Tea"]}],
		"modifiers": {},
		"rescue": {"enabled": false, "targets": []},
	}
	# L3: Introduce Category Chain Lock cleanly (Fruits + Animals with Tiger Lock 1, 16 moves)
	out[3] = {
		"id": 3, "name": "Level 3", "moves": 16, "goal": 2,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1003, "tutorial_id": "chain_lock",
		"lesson": "", "mechanic_intro": "chain_lock", "hint_charges": 2,
		"sets": [
			{"id": "fruits_tut3", "title": "Fruits", "words": ["Apple", "Banana", "Mango", "Orange"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "animals_tut3", "title": "Animals", "words": ["Dog", "Cat", "Lion", "Tiger"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Apple", "Banana", "Mango", "Orange", "Dog", "Cat", "Lion", "Tiger"]}],
		"modifiers": {"Tiger": {"kind": "chain_lock", "chain_lock_count": 1}},
		"rescue": {"enabled": false, "targets": []},
	}
	# L4: Gentle 2-category Subcategory tutorial (Pastry -> Brioche -> Breakfast, 8 total words)
	out[4] = {
		"id": 4, "name": "Level 4", "moves": 15, "goal": 2,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1004, "tutorial_id": "subcategories",
		"lesson": "", "mechanic_intro": "subcategories", "hint_charges": 2,
		"sets": [
			{"id": "baking_sub", "title": "Pastry", "words": ["Flour", "Sugar", "Butter", "Yeast"], "required_size": 4, "is_subcategory": true, "spawn_word": "Brioche", "spawn_set": "breakfast", "wave": 0},
			{"id": "breakfast", "title": "Breakfast", "words": ["Brioche", "Oatmeal", "Pancake", "Waffle"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Flour", "Sugar", "Butter", "Yeast", "Oatmeal", "Pancake", "Waffle"]}],
		"modifiers": {},
		"rescue": {"enabled": false, "targets": []},
	}
	# L5: 2 everyday categories (Sports + Transport, 8 words), lightbulb_booster tutorial
	out[5] = {
		"id": 5, "name": "Level 5", "moves": 15, "goal": 2,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1005, "tutorial_id": "lightbulb_booster",
		"lesson": "", "mechanic_intro": "", "hint_charges": 2,
		"sets": [
			{"id": "sports_l5", "title": "Sports", "words": ["Football", "Tennis", "Cricket", "Basketball"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "transport_l5", "title": "Transport", "words": ["Car", "Bus", "Train", "Bicycle"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Football", "Tennis", "Cricket", "Basketball", "Car", "Bus", "Train", "Bicycle"]}],
		"modifiers": {},
		"rescue": {"enabled": false, "targets": []},
	}
	# L6: Introduce Elemental Animal Rescue cleanly (Colors + Vegetables + Birds, 12 words, req=1 category)
	out[6] = {
		"id": 6, "name": "Level 6", "moves": 20, "goal": 3,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1006, "tutorial_id": "rescue_intro",
		"lesson": "", "mechanic_intro": "rescue_intro", "hint_charges": 2,
		"sets": [
			{"id": "colors_l6", "title": "Colors", "words": ["Red", "Blue", "Green", "Yellow"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "veggies_l6", "title": "Vegetables", "words": ["Potato", "Tomato", "Carrot", "Onion"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "birds_l6", "title": "Birds", "words": ["Crow", "Eagle", "Parrot", "Pigeon"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Red", "Blue", "Green", "Yellow", "Potato", "Tomato", "Carrot", "Onion", "Crow", "Eagle", "Parrot", "Pigeon"]}],
		"modifiers": {},
		"rescue": {"enabled": true, "targets": [{"id": "rescue_1", "required_categories": 1, "mascot_id": ""}]},
	}
	# L9: Introduce Mystery Capsule cleanly (10 visible words + 1 Mystery Capsule with 2 hidden words, req=1 category)
	out[9] = {
		"id": 9, "name": "Level 9", "moves": 20, "goal": 3,
		"streak_required": 5, "streak_bonus": 1, "spend_move_on_invalid": true,
		"coin_reward": 50, "seed": 1009, "tutorial_id": "capsule_intro",
		"lesson": "", "mechanic_intro": "capsule_intro", "hint_charges": 2,
		"sets": [
			{"id": "kitchen_l9", "title": "Kitchen Items", "words": ["Spoon", "Fork", "Plate", "Cup"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "weather_l9", "title": "Weather", "words": ["Sun", "Rain", "Cloud", "Wind"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
			{"id": "school_l9", "title": "School Items", "words": ["Book", "Pen", "Desk", "Ruler"], "required_size": 4, "is_subcategory": false, "spawn_word": "", "spawn_set": "", "wave": 0},
		],
		"waves": [{"index": 0, "trigger_pops": 0, "words": ["Spoon", "Fork", "Plate", "Cup", "Sun", "Rain", "Cloud", "Wind", "Book", "Pen"]}],
		"modifiers": {},
		"rescue": {"enabled": false, "targets": []},
		"capsules": [{"id": "cap_1", "required_categories": 1, "words": ["Desk", "Ruler"]}],
	}
	return out


func _run() -> void:
	var cat_abs := ProjectSettings.globalize_path(CATALOG_PATH)
	var catalog_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cat_abs))
	var categories: Array = catalog_data["categories"]
	var by_id := {}
	var easy_cats: Array = []
	var med_cats: Array = []
	var early_fam_cats: Array = []

	for c_v in categories:
		var c: Dictionary = c_v
		by_id[str(c["id"])] = c
		if str(c["tier"]) == "medium":
			med_cats.append(c)
		else:
			easy_cats.append(c)
	for eid in EARLY_FAMILIAR_IDS:
		if by_id.has(eid):
			early_fam_cats.append(by_id[eid])

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215

	var cat_last := {}
	var cat_uses := {}
	var word_uses := {}
	var seen_sigs := {}

	var handcrafted := _handcrafted_levels()
	for h_id in handcrafted.keys():
		for s in (handcrafted[h_id] as Dictionary)["sets"]:
			for w in (s as Dictionary)["words"]:
				var wl := str(w).to_lower()
				word_uses[wl] = int(word_uses.get(wl, 0)) + 1

	var levels: Array = []
	var audit_rows: Array = []
	var solver_fails := 0
	var med_acc := 0.0
	var last_bracket := ""
	var consec_normal := 0
	var max_consec_normal := 0
	var mech_counts := {"L": 0, "R": 0, "C": 0}
	var first_app := {"L": -1, "R": -1, "C": -1}
	var totals_summary := {
		"chain_levels": 0, "rescue_levels": 0, "capsule_levels": 0,
		"single_feature_levels": 0, "double_feature_levels": 0, "triple_feature_levels": 0,
		"max_special_per_level": 0, "max_consec_normal_from_l3": 0,
	}

	for lid in range(1, 2351):
		var lvl_obj := {}
		var sres := {}
		if handcrafted.has(lid):
			lvl_obj = handcrafted[lid]
			sres = LevelSolver.validate_level(lvl_obj)
			if not bool(sres["ok"]):
				push_error("Handcrafted L%d failed solver: %s" % [lid, str(sres["errors"])])
				solver_fails += 1
		else:
			var sp := _level_spec(lid)
			var n_cats := int(sp["n_cats"])
			var med_frac := float(sp["med_frac"])
			var extra := int(sp["extra"])
			var mods_plan: Array = sp["mods"]
			var tut_id := str(sp["tut_id"])
			var mech_intro := str(sp["mech_intro"])
			var is_breather := bool(sp["is_breather"])

			# Reset fractional medium error accumulator smoothly at each bracket boundary
			var bkey := "b31" if lid <= 50 else ("b51" if lid <= 100 else ("b101" if lid <= 250 else ("b251" if lid <= 500 else ("b501" if lid <= 750 else ("b751" if lid <= 1000 else ("b1001" if lid <= 1500 else ("b1501" if lid <= 2000 else "b2001")))))))
			if bkey != last_bracket:
				last_bracket = bkey
				med_acc = 0.0

			var n_med := 0
			if med_frac > 0.0:
				med_acc += float(n_cats) * med_frac
				n_med = clampi(int(round(med_acc)), 0, n_cats - 1)
				med_acc -= float(n_med)
			var n_easy := n_cats - n_med

			var chosen_sets: Array = []
			var used_cids := {}
			var used_excl := {}
			var used_cgs := {}
			var used_words := {}

			var p_med := _pick_from_pool(med_cats, n_med, lid, used_cids, used_excl, used_cgs, used_words, cat_last, cat_uses, word_uses, seen_sigs, chosen_sets, rng)
			var easy_pool := early_fam_cats if lid <= 20 else easy_cats
			_pick_from_pool(easy_pool, n_easy + (n_med - p_med), lid, used_cids, used_excl, used_cgs, used_words, cat_last, cat_uses, word_uses, seen_sigs, chosen_sets, rng)
			if chosen_sets.size() < n_cats:
				_pick_from_pool(easy_cats, n_cats - chosen_sets.size(), lid, used_cids, used_excl, used_cgs, used_words, cat_last, cat_uses, word_uses, seen_sigs, chosen_sets, rng)
			if chosen_sets.size() < n_cats:
				_pick_from_pool(categories, n_cats - chosen_sets.size(), lid, used_cids, used_excl, used_cgs, used_words, cat_last, cat_uses, word_uses, seen_sigs, chosen_sets, rng)

			# Sort Easy sets before Medium so Wave 0 stays ultra-friendly and approachable
			chosen_sets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ta := 0 if str(a.get("_tier", "easy")) == "easy" else 1
				var tb := 0 if str(b.get("_tier", "easy")) == "easy" else 1
				return ta < tb
			)
			for s in chosen_sets:
				(s as Dictionary).erase("_tier")

			var plan := _build_special_plan(lid, chosen_sets.size(), is_breather, mech_counts, consec_normal, rng)
			var compact_w0 := (int(plan["rescue"]) + (plan["capsules"] as Array).size()) >= 1
			var waves := _assign_waves(chosen_sets, compact_w0)
			var cap_sp: Array = plan["capsules"]
			var caps_cfg := _assign_capsules(chosen_sets, waves, cap_sp, rng)
			var cap_blocked := {}
			for cc in caps_cfg:
				for cw in (cc as Dictionary)["words"]:
					cap_blocked[str(cw)] = true
			var modifiers := _assign_modifiers(chosen_sets, mods_plan, rng)
			for bk in cap_blocked.keys():
				modifiers.erase(bk)
			# Avoid frozen/locked modifiers on capsule sets so capsule words remain accessible
			if not caps_cfg.is_empty():
				for s in chosen_sets:
					var sd := s as Dictionary
					if not (sd.get("_cap_words", {}) as Dictionary).is_empty():
						for w in sd["words"]:
							var m_entry: Variant = modifiers.get(str(w), null)
							if m_entry is Dictionary and str((m_entry as Dictionary).get("kind", "")) in ["frozen", "locked"]:
								modifiers.erase(str(w))

			_assign_chain_locks(chosen_sets, waves, modifiers, lid, int(plan["locks"]), int(plan["max_c"]), rng)
			for s in chosen_sets:
				(s as Dictionary).erase("_cap_words")

			var rescue_cfg := {"enabled": false, "targets": []}
			if int(plan["rescue"]) > 0:
				rescue_cfg = {"enabled": true, "targets": [{"id": "rescue_1", "required_categories": int(plan["rescue_req"]), "mascot_id": ""}]}
			var min_moves := n_cats * 3
			var total_moves := min_moves + extra + int(plan["extra"])

			lvl_obj = {
				"id": lid,
				"name": "Level %d" % lid,
				"moves": total_moves,
				"goal": n_cats,
				"streak_required": 5,
				"streak_bonus": 1,
				"spend_move_on_invalid": true,
				"coin_reward": 50 + mini(lid / 100, 10) * 5,
				"seed": 2000 + lid,
				"tutorial_id": tut_id,
				"lesson": "",
				"mechanic_intro": mech_intro,
				"hint_charges": 2,
				"sets": chosen_sets,
				"waves": waves,
				"modifiers": modifiers,
				"rescue": rescue_cfg,
			}
			if not caps_cfg.is_empty():
				lvl_obj["capsules"] = caps_cfg

			sres = LevelSolver.validate_level(lvl_obj)
			if not bool(sres["ok"]):
				# Soften blockers cleanly and re-validate before failing
				for mk in modifiers.keys():
					var md := modifiers[mk] as Dictionary
					if str(md.get("kind", "")) in ["frozen", "locked"]:
						modifiers.erase(mk)
					elif str(md.get("kind", "")) == "chain_lock":
						md["chain_lock_count"] = 1
				if lvl_obj.has("capsules"):
					for cp in lvl_obj["capsules"]:
						(cp as Dictionary)["required_categories"] = 1
				sres = LevelSolver.validate_level(lvl_obj)
			if not bool(sres["ok"]):
				push_error("Solver rejected L%d: %s" % [lid, str(sres["errors"])])
				solver_fails += 1

		levels.append(lvl_obj)

		# Record exact audit row & update live frequency balance counters
		var mods_d: Dictionary = lvl_obj.get("modifiers", {})
		var cl_cnt := 0
		for mk in mods_d.keys():
			if str((mods_d[mk] as Dictionary).get("kind", "")) == "chain_lock":
				cl_cnt += 1
		var res_d: Dictionary = lvl_obj.get("rescue", {})
		var res_cnt := (res_d.get("targets", []) as Array).size() if bool(res_d.get("enabled", false)) else 0
		var caps_a: Array = lvl_obj.get("capsules", [])
		var cap_cnt := caps_a.size()
		var hid_cnt := 0
		for cp in caps_a:
			hid_cnt += ((cp as Dictionary).get("words", []) as Array).size()
		var vis_cnt := 0
		for wv in lvl_obj.get("waves", []):
			vis_cnt += ((wv as Dictionary).get("words", []) as Array).size()
		var tot_spec := cl_cnt + res_cnt + cap_cnt
		var n_distinct := (1 if cl_cnt > 0 else 0) + (1 if res_cnt > 0 else 0) + (1 if cap_cnt > 0 else 0)

		if cl_cnt > 0:
			mech_counts["L"] = int(mech_counts["L"]) + 1
			totals_summary["chain_levels"] = int(totals_summary["chain_levels"]) + 1
			if int(first_app["L"]) < 0:
				first_app["L"] = lid
		if res_cnt > 0:
			mech_counts["R"] = int(mech_counts["R"]) + 1
			totals_summary["rescue_levels"] = int(totals_summary["rescue_levels"]) + 1
			if int(first_app["R"]) < 0:
				first_app["R"] = lid
		if cap_cnt > 0:
			mech_counts["C"] = int(mech_counts["C"]) + 1
			totals_summary["capsule_levels"] = int(totals_summary["capsule_levels"]) + 1
			if int(first_app["C"]) < 0:
				first_app["C"] = lid

		if n_distinct == 1:
			totals_summary["single_feature_levels"] = int(totals_summary["single_feature_levels"]) + 1
		elif n_distinct == 2:
			totals_summary["double_feature_levels"] = int(totals_summary["double_feature_levels"]) + 1
		elif n_distinct >= 3:
			totals_summary["triple_feature_levels"] = int(totals_summary["triple_feature_levels"]) + 1
		totals_summary["max_special_per_level"] = maxi(int(totals_summary["max_special_per_level"]), tot_spec)

		if lid >= 3:
			if tot_spec == 0:
				consec_normal += 1
				max_consec_normal = maxi(max_consec_normal, consec_normal)
			else:
				consec_normal = 0

		audit_rows.append({
			"level_number": lid,
			"categories": int(lvl_obj["goal"]),
			"visible_word_objects": vis_cnt,
			"chain_lock_count": cl_cnt,
			"animal_rescue_count": res_cnt,
			"mystery_capsule_count": cap_cnt,
			"total_special_objects": tot_spec,
			"hidden_word_count": hid_cnt,
			"move_allowance": int(lvl_obj["moves"]),
			"solver_result": "PASS" if bool(sres.get("ok", false)) else "FAIL",
		})

	totals_summary["max_consec_normal_from_l3"] = max_consec_normal
	totals_summary["first_chain_lock_level"] = first_app["L"]
	totals_summary["first_animal_rescue_level"] = first_app["R"]
	totals_summary["first_mystery_capsule_level"] = first_app["C"]

	if solver_fails > 0:
		push_error("REBALANCE ABORTED: %d levels failed solver validation" % solver_fails)
		quit(1)
		return

	var out_abs := ProjectSettings.globalize_path(LEVELS_OUT)
	var fa := FileAccess.open(out_abs, FileAccess.WRITE)
	fa.store_string(JSON.stringify({"version": 2, "levels": levels}))
	fa.close()

	var csv_abs := ProjectSettings.globalize_path(AUDIT_CSV_OUT)
	DirAccess.make_dir_recursive_absolute(csv_abs.get_base_dir())
	var fcsv := FileAccess.open(csv_abs, FileAccess.WRITE)
	fcsv.store_line("level_number,categories,visible_word_objects,chain_lock_count,animal_rescue_count,mystery_capsule_count,total_special_objects,hidden_word_count,move_allowance,solver_result")
	for row_v in audit_rows:
		var r := row_v as Dictionary
		fcsv.store_line("%d,%d,%d,%d,%d,%d,%d,%d,%d,%s" % [
			int(r["level_number"]), int(r["categories"]), int(r["visible_word_objects"]),
			int(r["chain_lock_count"]), int(r["animal_rescue_count"]), int(r["mystery_capsule_count"]),
			int(r["total_special_objects"]), int(r["hidden_word_count"]), int(r["move_allowance"]), str(r["solver_result"])
		])
	fcsv.close()

	var json_abs := ProjectSettings.globalize_path(AUDIT_JSON_OUT)
	var fj := FileAccess.open(json_abs, FileAccess.WRITE)
	fj.store_string(JSON.stringify({"summary": totals_summary, "levels": audit_rows}, "\t"))
	fj.close()

	print("REBALANCED_OK levels=%d solver_fails=%d summary=%s" % [levels.size(), solver_fails, JSON.stringify(totals_summary)])
	quit(0)
