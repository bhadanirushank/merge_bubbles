extends RefCounted

## Phase 1 unit tests (AC-1.4): Verify EconomyConfig and EconomyService pure functions
## against spec §6.1–6.6 for all difficulty tiers, Treasure Tide, Name-It, combos,
## companion perks, continue prices, daily/festival rewards, and spend/grant guards.

const ECON_CFG_PATH := "res://ark/config/economy_config.gd"
const ECON_SVC_PATH := "res://ark/core/economy/economy_service.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ECON_FAIL: %s" % msg)


func run_suite(_tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(ECON_CFG_PATH) or not ResourceLoader.exists(ECON_SVC_PATH):
		_chk(false, "EconomyConfig and EconomyService exist")
		return {"passed": _passed, "failed": _failed}

	var cfg_cls := load(ECON_CFG_PATH) as GDScript
	var svc_cls := load(ECON_SVC_PATH) as GDScript
	_chk(cfg_cls != null and svc_cls != null, "EconomyConfig and EconomyService load cleanly")
	if cfg_cls == null or svc_cls == null:
		return {"passed": _passed, "failed": _failed}

	# 1. Level win base rewards (30 + 10*stars) * tier multiplier (rounded)
	_chk(int((svc_cls.call("level_reward", 1, "easy", 0, 0, 0, {}) as Dictionary)["total"]) == 40, "Easy 1* = 40")
	_chk(int((svc_cls.call("level_reward", 2, "easy", 0, 0, 0, {}) as Dictionary)["total"]) == 50, "Easy 2* = 50")
	_chk(int((svc_cls.call("level_reward", 3, "easy", 0, 0, 0, {}) as Dictionary)["total"]) == 60, "Easy 3* = 60")
	_chk(int((svc_cls.call("level_reward", 3, "medium", 0, 0, 0, {}) as Dictionary)["total"]) == 60, "Medium 3* = 60")
	_chk(int((svc_cls.call("level_reward", 1, "hard", 0, 0, 0, {}) as Dictionary)["total"]) == 60, "Hard 1* = 60 (40*1.5)")
	_chk(int((svc_cls.call("level_reward", 2, "hard", 0, 0, 0, {}) as Dictionary)["total"]) == 75, "Hard 2* = 75 (50*1.5)")
	_chk(int((svc_cls.call("level_reward", 3, "hard", 0, 0, 0, {}) as Dictionary)["total"]) == 90, "Hard 3* = 90 (60*1.5)")
	_chk(int((svc_cls.call("level_reward", 1, "super_hard", 0, 0, 0, {}) as Dictionary)["total"]) == 80, "Super Hard 1* = 80")
	_chk(int((svc_cls.call("level_reward", 2, "super_hard", 0, 0, 0, {}) as Dictionary)["total"]) == 100, "Super Hard 2* = 100")
	_chk(int((svc_cls.call("level_reward", 3, "super_hard", 0, 0, 0, {}) as Dictionary)["total"]) == 120, "Super Hard 3* = 120")

	# 2. Treasure Tide (5/move, cap 60) + Name-It (+15) + combo + edge cases
	var r_tide: Dictionary = svc_cls.call("level_reward", 3, "easy", 5, 10, 2, {})
	_chk(int(r_tide["treasure_tide"]) == 25, "5 leftover moves = 25 Treasure Tide coins")
	_chk(int(r_tide["name_it"]) == 30, "2 Name-It hits = 30 coins")
	_chk(int(r_tide["combo"]) == 10, "Combo bonus 10 passed through")
	_chk(int(r_tide["total"]) == 60 + 25 + 10 + 30, "Total stacks base + tide + combo + name_it (125)")

	var r_cap: Dictionary = svc_cls.call("level_reward", 3, "easy", 20, 0, 0, {})
	_chk(int(r_cap["treasure_tide"]) == 60, "20 leftover moves caps Treasure Tide at 60")

	var r_zero: Dictionary = svc_cls.call("level_reward", 0, "hard", 10, 5, 1, {})
	_chk(int(r_zero["total"]) == 0, "0 stars yields 0 reward")

	var r_neg: Dictionary = svc_cls.call("level_reward", 4, "easy", -5, -10, -2, {})
	_chk(int(r_neg["base"]) == 60 and int(r_neg["treasure_tide"]) == 0 and int(r_neg["total"]) == 60, "Clamps stars<=3 and negative inputs to 0")

	# 3. Companion perks (+10% level coins, +10 Treasure Tide cap)
	var r_comp_coins: Dictionary = svc_cls.call("level_reward", 3, "hard", 0, 0, 0, {"perk_type": "coin_bonus_pct", "perk_value": 10})
	_chk(int(r_comp_coins["companion_bonus"]) == 9 and int(r_comp_coins["total"]) == 99, "+10% coin perk adds 9 on Hard 3* (90->99)")
	var r_comp_tide: Dictionary = svc_cls.call("level_reward", 3, "easy", 20, 0, 0, {"perk_type": "treasure_tide_cap", "perk_value": 10})
	_chk(int(r_comp_tide["treasure_tide"]) == 70, "+10 Treasure Tide cap perk raises cap 60->70")

	# 4. Continue prices (300, 450, max 2)
	_chk(int(svc_cls.call("continue_price", 0)) == 300, "Continue buy 0 costs 300")
	_chk(int(svc_cls.call("continue_price", 1)) == 450, "Continue buy 1 costs 450")
	_chk(int(svc_cls.call("continue_price", 2)) == -1, "Continue buy 2 rejected (-1)")
	_chk(int(svc_cls.call("continue_price", -1)) == -1, "Negative buy_index rejected (-1)")

	# 5. Daily Rescue, Festival, Booster, Heart Refill, Difficulty tiers
	_chk(int(svc_cls.call("daily_rescue_reward", 0)) == 100, "Daily Rescue day 0 = 100")
	_chk(int(svc_cls.call("daily_rescue_reward", 4)) == 140, "Daily Rescue day 4 = 140")
	_chk(int(svc_cls.call("daily_rescue_reward", 12)) == 170, "Daily Rescue bonus capped at +70 (170)")
	_chk(int(svc_cls.call("festival_reward", 60)) == 90, "Festival x1.5 on 60 = 90")
	_chk(int(svc_cls.call("get_booster_price")) == 250, "Booster price == 250")
	_chk(int(svc_cls.call("get_heart_refill_price")) == 300, "Heart refill price == 300")
	_chk(str(svc_cls.call("difficulty_tier_for_level", 1)) == "easy", "L1 tier is easy")
	_chk(str(svc_cls.call("difficulty_tier_for_level", 12)) == "hard", "L12 tier is hard")
	_chk(str(svc_cls.call("difficulty_tier_for_level", 17)) == "hard", "L17 (p=7) tier is hard")
	_chk(str(svc_cls.call("difficulty_tier_for_level", 20)) == "super_hard", "L20 (p=10) tier is super_hard")

	# 6. can_afford, spend, grant
	_chk(bool(svc_cls.call("can_afford", 300, 300)), "can_afford true when equal")
	_chk(not bool(svc_cls.call("can_afford", 299, 300)), "can_afford false when short")
	_chk(not bool(svc_cls.call("can_afford", 500, -1)), "can_afford false when cost < 0")

	var wallet := {"coins": 500}
	_chk(bool(svc_cls.call("spend", wallet, 300)) and int(wallet["coins"]) == 200, "spend deducts 300 (500->200)")
	_chk(not bool(svc_cls.call("spend", wallet, 300)) and int(wallet["coins"]) == 200, "spend rejects insufficient balance")
	_chk(int(svc_cls.call("grant", wallet, 125)) == 325 and int(wallet["coins"]) == 325, "grant adds 125 (200->325)")
	_chk(int(svc_cls.call("grant", wallet, -50)) == 325 and int(wallet["coins"]) == 325, "grant ignores negative amount")

	return {"passed": _passed, "failed": _failed}
