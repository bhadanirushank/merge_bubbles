extends RefCounted

const TideScript := preload("res://ark/systems/treasure_tide/treasure_tide.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var c0 := TideScript.calculate(0)
	if int(c0["total_coins"]) == 0 and int(c0["bubble_count"]) == 0:
		p += 1
	else:
		f += 1
		errs.append("0 leftover moves should give 0 Treasure Tide coins")

	var c4 := TideScript.calculate(4)
	if int(c4["total_coins"]) == 20 and int(c4["bubble_count"]) == 4 and int(c4["coins_per_bubble"]) == 5:
		p += 1
	else:
		f += 1
		errs.append("4 leftover moves should give 20 coins (4 bubbles x 5), got %s" % str(c4))

	var c12 := TideScript.calculate(12)
	if int(c12["total_coins"]) == 60 and int(c12["bubble_count"]) == 12:
		p += 1
	else:
		f += 1
		errs.append("12 leftover moves should give 60 coins, got %s" % str(c12))

	var c20 := TideScript.calculate(20)
	if int(c20["total_coins"]) == 60 and int(c20["cap"]) == 60 and int(c20["bubble_count"]) == 12:
		p += 1
	else:
		f += 1
		errs.append("20 leftover moves must cap at 60 coins (12 bubbles), got %s" % str(c20))

	# Companion perk treasure_tide_cap +10 -> cap 70
	var c_perk := TideScript.calculate(20, {"perk_type": "treasure_tide_cap", "perk_value": 10})
	if int(c_perk["total_coins"]) == 70 and int(c_perk["cap"]) == 70:
		p += 1
	else:
		f += 1
		errs.append("Companion treasure_tide_cap +10 should raise cap to 70, got %s" % str(c_perk))

	# Consistency with EconomyService.level_reward
	var econ := EconomyService.level_reward(3, "easy", 15, 0, 0, {})
	if int(econ["treasure_tide"]) == int(TideScript.calculate(15)["total_coins"]):
		p += 1
	else:
		f += 1
		errs.append("TreasureTide must match EconomyService.level_reward")

	return {"passed": p, "failed": f, "errors": errs}
