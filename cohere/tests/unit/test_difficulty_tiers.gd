extends RefCounted

const DiffTiersScript := preload("res://ark/systems/difficulty/difficulty_tiers.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# L1..5 Easy
	for ln in [1, 2, 3, 4, 5]:
		if DiffTiersScript.get_tier(ln) == "easy":
			p += 1
		else:
			f += 1
			errs.append("L%d should be easy" % ln)

	# L6..15 Medium except L12 Hard
	for ln in [6, 7, 10, 11, 13, 15]:
		if DiffTiersScript.get_tier(ln) == "medium":
			p += 1
		else:
			f += 1
			errs.append("L%d should be medium" % ln)

	if DiffTiersScript.get_tier(12) == "hard" and DiffTiersScript.get_marker("hard") == "🔥":
		p += 1
	else:
		f += 1
		errs.append("Level 12 must be hard with fire marker")

	# Cycle rule for >= 16: p = ((level-1) % 10)+1
	var cycle_cases := {
		16: "medium", # p=6
		17: "hard",   # p=7
		18: "easy",   # p=8
		19: "medium", # p=9
		20: "super_hard", # p=10
		21: "easy",   # p=1
		22: "easy",   # p=2
		23: "easy",   # p=3
		24: "medium", # p=4
		25: "medium", # p=5
		26: "medium", # p=6
		27: "hard",   # p=7
		28: "easy",   # p=8
		29: "medium", # p=9
		30: "super_hard", # p=10
	}
	for ln in cycle_cases.keys():
		var expected := str(cycle_cases[ln])
		var got := str(DiffTiersScript.get_tier(int(ln)))
		if got == expected:
			p += 1
		else:
			f += 1
			errs.append("L%d expected %s got %s" % [int(ln), expected, got])

	if DiffTiersScript.get_marker("super_hard") == "💀" and DiffTiersScript.get_marker("easy") == "":
		p += 1
	else:
		f += 1
		errs.append("Difficulty markers mismatch")

	# Economy multipliers for Hard (1.5x) and Super Hard (2.0x)
	var r_hard := EconomyService.level_reward(3, "hard", 0, 0, 0, {})
	var r_sh := EconomyService.level_reward(3, "super_hard", 0, 0, 0, {})
	if int(r_hard["base"]) == 90 and int(r_sh["base"]) == 120:
		p += 1
	else:
		f += 1
		errs.append("Reward multipliers mismatch: hard=%s super_hard=%s" % [str(r_hard), str(r_sh)])

	return {"passed": p, "failed": f, "errors": errs}
