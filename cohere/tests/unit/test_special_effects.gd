extends RefCounted

const SpecialScript := preload("res://ark/systems/special_bubbles/special_bubble_system.gd")


func _make_test_board() -> Dictionary:
	var raw := {
		"id": 9001,
		"name": "Special Test",
		"moves": 10,
		"goal": 2,
		"sets": [
			{"id": "s1", "title": "Fruits", "words": ["Apple", "Pear", "Plum", "Fig"], "required_size": 4},
			{"id": "s2", "title": "Gems", "words": ["Ruby", "Jade", "Opal", "Onyx"], "required_size": 4},
		],
		"waves": [
			{"index": 0, "trigger_pops": 0, "words": ["Apple", "Pear", "Plum", "Fig", "Ruby", "Jade", "Opal", "Onyx"]},
		],
		"modifiers": {},
	}
	return MergeRuleEngine.new_board(raw)


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. Ocean — Pearl Pulse: merges one valid pair into best partial group without spending moves
	var b_ocean := _make_test_board()
	var res_o := SpecialScript.apply_to_board(b_ocean, "pearl_pulse")
	var nb_o: Dictionary = res_o.get("board", {})
	if bool(res_o.get("applied", false)) and int(nb_o.get("moves", 0)) == 10 and (nb_o.get("bubbles", []) as Array).size() == 7:
		p += 1
	else:
		f += 1
		errs.append("Pearl Pulse should merge 1 valid pair for 0 moves (bubbles=7, moves=10), got %s" % str(res_o.get("effect", "")))

	# 2. Fire — Ember Burst: breaks 1 Frozen or Locked bubble
	var b_fire := _make_test_board()
	(b_fire["bubbles"][0] as Dictionary)["frozen_layers"] = 2
	(b_fire["bubbles"][1] as Dictionary)["locked"] = true
	var res_f := SpecialScript.apply_to_board(b_fire, "ember_burst")
	var nb_f: Dictionary = res_f.get("board", {})
	var b0: Dictionary = nb_f["bubbles"][0]
	var b1: Dictionary = nb_f["bubbles"][1]
	if bool(res_f.get("applied", false)) and int(b0.get("frozen_layers", -1)) == 0 and bool(b1.get("locked", false)) == true:
		p += 1
	else:
		f += 1
		errs.append("Ember Burst should break exactly one Frozen or Locked bubble")

	# 2b. Fire fallback — no Frozen/Locked -> acts as Pearl Pulse
	var b_fire_fb := _make_test_board()
	var res_ffb := SpecialScript.apply_to_board(b_fire_fb, "ember_burst")
	var nb_ffb: Dictionary = res_ffb.get("board", {})
	if bool(res_ffb.get("applied", false)) and bool(res_ffb.get("used_fallback", false)) and (nb_ffb.get("bubbles", []) as Array).size() == 7:
		p += 1
	else:
		f += 1
		errs.append("Ember Burst with no Frozen/Locked should fall back to Pearl Pulse")

	# 3. Ice — Frost Hold: +3 moves without marking moves_from_revive
	var b_ice := _make_test_board()
	var res_i := SpecialScript.apply_to_board(b_ice, "frost_hold")
	var nb_i: Dictionary = res_i.get("board", {})
	if bool(res_i.get("applied", false)) and int(nb_i.get("moves", 0)) == 13 and int(nb_i.get("moves_from_revive", 0)) == 0:
		p += 1
	else:
		f += 1
		errs.append("Frost Hold should add +3 moves (13) without moves_from_revive, got moves=%d" % int(nb_i.get("moves", 0)))

	# 4. Heaven — Sky Breeze: reveals all Hidden and unscrambles all Scrambled
	var b_heav := _make_test_board()
	(b_heav["bubbles"][0] as Dictionary)["hidden"] = true
	(b_heav["bubbles"][2] as Dictionary)["scrambled"] = true
	(b_heav["bubbles"][4] as Dictionary)["hidden"] = true
	(b_heav["bubbles"][4] as Dictionary)["scrambled"] = true
	var res_h := SpecialScript.apply_to_board(b_heav, "sky_breeze")
	var nb_h: Dictionary = res_h.get("board", {})
	var any_hs := false
	for raw_b in nb_h.get("bubbles", []):
		var bd: Dictionary = raw_b
		if bool(bd.get("hidden", false)) or bool(bd.get("scrambled", false)):
			any_hs = true
	if bool(res_h.get("applied", false)) and not any_hs and int(nb_h.get("moves", 0)) == 10:
		p += 1
	else:
		f += 1
		errs.append("Sky Breeze should reveal all Hidden and unscramble all Scrambled bubbles")

	# 4b. Heaven fallback — no Hidden/Scrambled -> +2 moves
	var b_heav_fb := _make_test_board()
	var res_hfb := SpecialScript.apply_to_board(b_heav_fb, "sky_breeze")
	var nb_hfb: Dictionary = res_hfb.get("board", {})
	if bool(res_hfb.get("applied", false)) and bool(res_hfb.get("used_fallback", false)) and int(nb_hfb.get("moves", 0)) == 12:
		p += 1
	else:
		f += 1
		errs.append("Sky Breeze fallback should add +2 moves (12), got %d" % int(nb_hfb.get("moves", 0)))

	return {"passed": p, "failed": f, "errors": errs}
