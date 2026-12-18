extends RefCounted

const ComboScript := preload("res://ark/systems/combo/combo_system.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var now_box := {"t": 0.0}
	var combo := ComboScript.new(func() -> float: return float(now_box["t"]))

	if combo.multiplier == 1 and combo.bonus_coins == 0 and combo.best_multiplier == 1:
		p += 1
	else:
		f += 1
		errs.append("Initial combo state should be x1, 0 coins")

	var ended_events := []
	combo.combo_ended.connect(func(total_c: int) -> void: ended_events.append(total_c))

	# Merge 1 at t=0.0 -> x1 (+0)
	var m1: Dictionary = combo.on_merge_succeeded()
	if int(m1["multiplier"]) == 1 and int(m1["coins_added"]) == 0 and combo.bonus_coins == 0:
		p += 1
	else:
		f += 1
		errs.append("First merge should remain x1 with +0 coins, got %s" % str(m1))

	# Merge 2 at t=1.0 (1.0s <= 2.5s) -> x2 (+2)
	now_box["t"] = 1.0
	var m2: Dictionary = combo.on_merge_succeeded()
	if int(m2["multiplier"]) == 2 and int(m2["coins_added"]) == 2 and combo.bonus_coins == 2:
		p += 1
	else:
		f += 1
		errs.append("Second merge within 2.5s should be x2 (+2), got %s" % str(m2))

	# Merge 3 at t=3.2 (2.2s <= 2.5s) -> x3 (+3 -> 5)
	now_box["t"] = 3.2
	var m3: Dictionary = combo.on_merge_succeeded()
	if int(m3["multiplier"]) == 3 and int(m3["coins_added"]) == 3 and combo.bonus_coins == 5:
		p += 1
	else:
		f += 1
		errs.append("Third merge within 2.5s should be x3 (+3), got %s" % str(m3))

	# Merge 4 at t=5.0 (1.8s <= 2.5s) -> x4 (+4 -> 9)
	now_box["t"] = 5.0
	var m4: Dictionary = combo.on_merge_succeeded()
	if int(m4["multiplier"]) == 4 and int(m4["coins_added"]) == 4 and combo.bonus_coins == 9:
		p += 1
	else:
		f += 1
		errs.append("Fourth merge within 2.5s should cap at x4 (+4), got %s" % str(m4))

	# Merge 5 at t=6.5 (1.5s <= 2.5s) -> stays x4 (+4 -> 13)
	now_box["t"] = 6.5
	var m5: Dictionary = combo.on_merge_succeeded()
	if int(m5["multiplier"]) == 4 and int(m5["coins_added"]) == 4 and combo.bonus_coins == 13:
		p += 1
	else:
		f += 1
		errs.append("Fifth merge at cap should stay x4 (+4), got %s" % str(m5))

	# Timeout after 2.6s -> ends combo back to x1 while keeping earned bonus coins
	now_box["t"] = 9.1
	combo.tick()
	if combo.multiplier == 1 and combo.bonus_coins == 13 and ended_events.size() == 1:
		p += 1
	else:
		f += 1
		errs.append("Combo should end on timeout > 2.5s while keeping 13 coins (mult=%d, ended=%s)" % [combo.multiplier, str(ended_events)])

	# Start new chain after timeout: x1 (+0) then x2 (+2 -> 15)
	now_box["t"] = 9.2
	var m6: Dictionary = combo.on_merge_succeeded()
	now_box["t"] = 10.4
	var m7: Dictionary = combo.on_merge_succeeded()
	if int(m6["multiplier"]) == 1 and int(m7["multiplier"]) == 2 and combo.bonus_coins == 15:
		p += 1
	else:
		f += 1
		errs.append("Post-timeout merges should restart x1->x2 (total 15), got %s / %s" % [str(m6), str(m7)])

	# Rejected merge immediately ends active combo
	combo.on_merge_rejected()
	if combo.multiplier == 1 and combo.bonus_coins == 15 and combo.best_multiplier == 4:
		p += 1
	else:
		f += 1
		errs.append("Rejected merge should reset multiplier to 1 and preserve best=4, bonus=15")

	# Verify EconomyService integration
	var econ := EconomyService.level_reward(3, "easy", 0, combo.bonus_coins, 0, {})
	if int(econ["combo"]) == 15 and int(econ["total"]) == 60 + 15:
		p += 1
	else:
		f += 1
		errs.append("EconomyService.level_reward should include exact 15 combo coins, got %s" % str(econ))

	return {"passed": p, "failed": f, "errors": errs}
