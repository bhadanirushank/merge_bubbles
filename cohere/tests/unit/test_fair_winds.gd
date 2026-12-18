extends RefCounted

const FairWindsScript := preload("res://ark/systems/fair_winds/fair_winds_system.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var st := SaveService.default_data(1700000000)

	# Win 1, 2 -> streak 2 -> 0 pre-equipped
	FairWindsScript.record_win(st, 1)
	FairWindsScript.record_win(st, 2)
	if FairWindsScript.get_streak(st) == 2 and FairWindsScript.get_pre_equip_count(2) == 0:
		p += 1
	else:
		f += 1
		errs.append("2 consecutive wins should give streak 2 and 0 boosters")

	# Win 3 -> streak 3 -> 1 random booster pre-equipped
	FairWindsScript.record_win(st, 3)
	var b3 := FairWindsScript.select_pre_equipped_boosters(FairWindsScript.get_streak(st), 42)
	if FairWindsScript.get_streak(st) == 3 and b3.size() == 1 and b3[0] in ["link", "lightbulb", "compass"]:
		p += 1
	else:
		f += 1
		errs.append("3 wins should pre-equip 1 valid booster, got %s" % str(b3))

	# Win 4, 5 -> streak 5 -> 2 distinct boosters pre-equipped
	FairWindsScript.record_win(st, 4)
	FairWindsScript.record_win(st, 5)
	var b5 := FairWindsScript.select_pre_equipped_boosters(FairWindsScript.get_streak(st), 42)
	if FairWindsScript.get_streak(st) == 5 and b5.size() == 2 and b5[0] != b5[1]:
		p += 1
	else:
		f += 1
		errs.append("5 wins should pre-equip 2 distinct boosters, got %s" % str(b5))

	# Win 6, 7 -> streak 7 -> all 3 boosters (one of each)
	FairWindsScript.record_win(st, 6)
	FairWindsScript.record_win(st, 7)
	var b7 := FairWindsScript.select_pre_equipped_boosters(FairWindsScript.get_streak(st), 42)
	if FairWindsScript.get_streak(st) == 7 and b7.size() == 3 and b7.has("link") and b7.has("lightbulb") and b7.has("compass"):
		p += 1
	else:
		f += 1
		errs.append("7 wins should pre-equip all 3 boosters (one of each), got %s" % str(b7))

	# Loss / quit on Level 8 resets streak to 0 and marks Level 8 dirty
	FairWindsScript.record_loss_or_quit(st, 8)
	var b_after_loss := FairWindsScript.select_pre_equipped_boosters(FairWindsScript.get_streak(st), 42)
	if FairWindsScript.get_streak(st) == 0 and b_after_loss.is_empty():
		p += 1
	else:
		f += 1
		errs.append("Loss/quit should reset Fair Winds streak to 0")

	# Winning Level 8 on 2nd attempt (dirty) keeps streak at 0 (not first-attempt win)
	FairWindsScript.record_win(st, 8)
	if FairWindsScript.get_streak(st) == 0:
		p += 1
	else:
		f += 1
		errs.append("Winning a level after prior loss/quit on it must not count as first-attempt win")

	# Winning fresh Level 9 on 1st attempt starts new streak at 1, without altering permanent booster inventory
	var before_inv := (st["boosters"] as Dictionary).duplicate(true)
	FairWindsScript.record_win(st, 9)
	if FairWindsScript.get_streak(st) == 1 and st["boosters"] == before_inv:
		p += 1
	else:
		f += 1
		errs.append("First-attempt win on Level 9 should set streak=1 and keep permanent booster inventory untouched")

	return {"passed": p, "failed": f, "errors": errs}
