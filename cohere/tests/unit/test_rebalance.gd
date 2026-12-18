extends RefCounted

const RebalanceScript := preload("res://tools/rebalance_moves.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# Easy (+8): min=6, orig=16 -> 6+8=14 in [7, 22]
	var r_easy := RebalanceScript.compute_entry(1, 6, 16)
	if str(r_easy["tier"]) == "easy" and int(r_easy["new"]) == 14:
		p += 1
	else:
		f += 1
		errs.append("Easy buffer failed: %s" % str(r_easy))

	# Medium (+4): min=9, orig=18 -> 9+4=13 in [10, 24]
	var r_med := RebalanceScript.compute_entry(6, 9, 18)
	if str(r_med["tier"]) == "medium" and int(r_med["new"]) == 13:
		p += 1
	else:
		f += 1
		errs.append("Medium buffer failed: %s" % str(r_med))

	# Hard (+2): L12 min=9, orig=19 -> 9+2=11 in [10, 25]
	var r_hard := RebalanceScript.compute_entry(12, 9, 19)
	if str(r_hard["tier"]) == "hard" and int(r_hard["new"]) == 11:
		p += 1
	else:
		f += 1
		errs.append("Hard buffer failed: %s" % str(r_hard))

	# Super Hard (+1): L20 min=9, orig=17 -> 9+1=10 in [10, 23]
	var r_sh := RebalanceScript.compute_entry(20, 9, 17)
	if str(r_sh["tier"]) == "super_hard" and int(r_sh["new"]) == 10:
		p += 1
	else:
		f += 1
		errs.append("Super Hard buffer failed: %s" % str(r_sh))

	# Upper clamp: original_moves + 6 (Easy min=12, orig=12 -> raw 20 -> clamped to 18)
	var r_hi := RebalanceScript.compute_entry(1, 12, 12)
	if int(r_hi["new"]) == 18:
		p += 1
	else:
		f += 1
		errs.append("Upper clamp original+6 failed: %s" % str(r_hi))

	# Lower clamp: min_moves + 1 (if original is even lower, never below min+1)
	var r_lo := RebalanceScript.compute_entry(20, 12, 5)
	if int(r_lo["new"]) == 13:
		p += 1
	else:
		f += 1
		errs.append("Lower clamp min+1 failed: %s" % str(r_lo))

	# Round-trip rebalance + restore backup preserves original moves & words
	var sample_levels := [
		{
			"id": 1,
			"moves": 16,
			"goal": 2,
			"sets": [
				{"id": "a", "title": "Fruits", "words": ["Apple", "Pear", "Plum", "Fig"], "required_size": 4},
				{"id": "b", "title": "Gems", "words": ["Ruby", "Jade", "Opal", "Onyx"], "required_size": 4},
			],
		},
		{
			"id": 12,
			"moves": 19,
			"goal": 2,
			"sets": [
				{"id": "a", "title": "Fruits", "words": ["Apple", "Pear", "Plum", "Fig"], "required_size": 4},
				{"id": "b", "title": "Gems", "words": ["Ruby", "Jade", "Opal", "Onyx"], "required_size": 4},
			],
		},
	]
	var report := RebalanceScript.rebalance_levels_array(sample_levels)
	if report.size() == 2 and int(sample_levels[0]["moves"]) == 14 and int(sample_levels[0]["original_moves"]) == 16 and int(sample_levels[1]["moves"]) == 8 and int(sample_levels[1]["original_moves"]) == 19:
		p += 1
	else:
		f += 1
		errs.append("rebalance_levels_array mismatch: %s" % str(sample_levels))

	RebalanceScript.restore_originals_in_array(sample_levels)
	if int(sample_levels[0]["moves"]) == 16 and int(sample_levels[1]["moves"]) == 19:
		p += 1
	else:
		f += 1
		errs.append("restore_originals_in_array failed: %s" % str(sample_levels))

	return {"passed": p, "failed": f, "errors": errs}
