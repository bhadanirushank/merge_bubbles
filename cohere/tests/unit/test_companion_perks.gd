extends RefCounted

const ROSTER_SCRIPT_PATH := "res://ark/systems/roster/roster_service.gd"
const COMPANION_SCRIPT_PATH := "res://ark/systems/companion/companion_service.gd"


func _first_friend_with_perk(roster_cls: GDScript, perk_type: String) -> Dictionary:
	var all_f: Array = roster_cls.call("get_all_friends")
	for f in all_f:
		if str((f as Dictionary).get("perk_type", "")) == perk_type:
			return f as Dictionary
	return {}


func run_suite(_tree: SceneTree) -> Dictionary:
	if not ResourceLoader.exists(ROSTER_SCRIPT_PATH) or not ResourceLoader.exists(COMPANION_SCRIPT_PATH):
		return {"passed": 0, "failed": 1, "errors": ["Missing roster_service.gd or companion_service.gd"]}
	var RosterScript := load(ROSTER_SCRIPT_PATH) as GDScript
	var CompanionScript := load(COMPANION_SCRIPT_PATH) as GDScript
	if RosterScript == null or CompanionScript == null:
		return {"passed": 0, "failed": 1, "errors": ["Failed to load roster/companion scripts"]}

	var p := 0
	var f := 0
	var errs: Array[String] = []

	var required_perks := [
		"extra_move",
		"free_lantern",
		"reveal_hidden",
		"crack_frozen",
		"coin_bonus_pct",
		"treasure_tide_cap",
	]
	var found_all := true
	for pk in required_perks:
		if _first_friend_with_perk(RosterScript, pk).is_empty():
			found_all = false
	if found_all:
		p += 1
	else:
		f += 1
		errs.append("friends.json must include all 6 perk types")

	var f_move := _first_friend_with_perk(RosterScript, "extra_move")
	var f_lantern := _first_friend_with_perk(RosterScript, "free_lantern")
	var f_reveal := _first_friend_with_perk(RosterScript, "reveal_hidden")
	var f_crack := _first_friend_with_perk(RosterScript, "crack_frozen")
	var f_coins := _first_friend_with_perk(RosterScript, "coin_bonus_pct")
	var f_tide := _first_friend_with_perk(RosterScript, "treasure_tide_cap")

	var st := SaveService.default_data(1700000000)
	for fd in [f_move, f_lantern, f_reveal, f_crack, f_coins, f_tide]:
		var mid := str(fd.get("mascot_id", ""))
		if mid != "" and not (st["roster"] as Array).has(mid):
			(st["roster"] as Array).append(mid)

	# Locked friend cannot be set as companion
	var rejected: bool = bool(CompanionScript.call("set_companion", st, "mascot_heaven_celestial_griffin"))
	if not rejected:
		p += 1
	else:
		f += 1
		errs.append("Should reject setting a locked friend as Companion")

	# 1. extra_move: +1 wind move at start, and other owned perks stay inactive
	CompanionScript.call("set_companion", st, str(f_move.get("mascot_id", "")))
	var b1 := {"moves": 12, "initial_moves": 12, "bubbles": [
		{"id": 1, "word": "Coral", "hidden": true, "frozen_layers": 2},
	]}
	var res1: Dictionary = CompanionScript.call("apply_start_perks", st, b1)
	if int(b1["moves"]) == 13 and int(b1["initial_moves"]) == 13 and int(res1.get("extra_moves", 0)) == 1 and bool((b1["bubbles"][0] as Dictionary)["hidden"]) and int((b1["bubbles"][0] as Dictionary)["frozen_layers"]) == 2:
		p += 1
	else:
		f += 1
		errs.append("extra_move companion should add +1 move only, got %s / %s" % [str(b1), str(res1)])

	# 2. free_lantern: first Lantern is free once per session
	CompanionScript.call("set_companion", st, str(f_lantern.get("mascot_id", "")))
	var session_meta := {"free_lantern_used": false}
	var avail_before := bool(CompanionScript.call("can_use_free_lantern", st, session_meta))
	var consumed := bool(CompanionScript.call("consume_free_lantern", st, session_meta))
	var avail_after := bool(CompanionScript.call("can_use_free_lantern", st, session_meta))
	if avail_before and consumed and not avail_after:
		p += 1
	else:
		f += 1
		errs.append("free_lantern companion should grant 1 free Lantern per level")

	# Ensure extra_move did NOT apply when free_lantern is active
	var b2 := {"moves": 12, "initial_moves": 12, "bubbles": []}
	CompanionScript.call("apply_start_perks", st, b2)
	if int(b2["moves"]) == 12:
		p += 1
	else:
		f += 1
		errs.append("Inactive extra_move friend in roster must not grant moves when another Companion is active")

	# 3. reveal_hidden: reveals 1 hidden bubble at start
	CompanionScript.call("set_companion", st, str(f_reveal.get("mascot_id", "")))
	var b3 := {"moves": 10, "initial_moves": 10, "bubbles": [
		{"id": 1, "word": "Wave", "hidden": true, "frozen_layers": 0},
		{"id": 2, "word": "Reef", "hidden": true, "frozen_layers": 0},
	]}
	var res3: Dictionary = CompanionScript.call("apply_start_perks", st, b3)
	var hid_count := 0
	for bub in b3["bubbles"]:
		if bool((bub as Dictionary).get("hidden", false)):
			hid_count += 1
	if hid_count == 1 and int(res3.get("revealed_id", -1)) == 1:
		p += 1
	else:
		f += 1
		errs.append("reveal_hidden companion should reveal exactly 1 hidden bubble, remaining hidden=%d" % hid_count)

	# 4. crack_frozen: cracks 1 frozen bubble by 1 layer at start
	CompanionScript.call("set_companion", st, str(f_crack.get("mascot_id", "")))
	var b4 := {"moves": 10, "initial_moves": 10, "bubbles": [
		{"id": 10, "word": "Frost", "hidden": false, "frozen_layers": 2},
		{"id": 11, "word": "Snow", "hidden": false, "frozen_layers": 2},
	]}
	var res4: Dictionary = CompanionScript.call("apply_start_perks", st, b4)
	if int((b4["bubbles"][0] as Dictionary)["frozen_layers"]) == 1 and int((b4["bubbles"][1] as Dictionary)["frozen_layers"]) == 2 and int(res4.get("cracked_id", -1)) == 10:
		p += 1
	else:
		f += 1
		errs.append("crack_frozen companion should crack 1 frozen layer, got %s" % str(b4["bubbles"]))

	# 5. coin_bonus_pct: +10% level coins via EconomyService
	CompanionScript.call("set_companion", st, str(f_coins.get("mascot_id", "")))
	var meta_coins: Dictionary = CompanionScript.call("get_active_companion_meta", st)
	var rew_coins := EconomyService.level_reward(3, "medium", 0, 0, 0, meta_coins)
	var rew_base := EconomyService.level_reward(3, "medium", 0, 0, 0, {})
	if int(rew_coins.get("companion_bonus", 0)) > 0 and int(rew_coins["total"]) > int(rew_base["total"]):
		p += 1
	else:
		f += 1
		errs.append("coin_bonus_pct companion should increase level coin reward")

	# 6. treasure_tide_cap: +10 Treasure Tide cap (60 -> 70 coins)
	CompanionScript.call("set_companion", st, str(f_tide.get("mascot_id", "")))
	var meta_tide: Dictionary = CompanionScript.call("get_active_companion_meta", st)
	var rew_tide := EconomyService.level_reward(3, "medium", 26, 0, 0, meta_tide)
	var rew_tide_base := EconomyService.level_reward(3, "medium", 26, 0, 0, {})
	if int(rew_tide.get("treasure_tide", 0)) == 70 and int(rew_tide_base.get("treasure_tide", 0)) == 60:
		p += 1
	else:
		f += 1
		errs.append("treasure_tide_cap companion should raise leftover cap from 60 to 70, got %s" % str(rew_tide))

	return {"passed": p, "failed": f, "errors": errs}
