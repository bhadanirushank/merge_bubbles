class_name EconomyService
extends Node

## Pure economy calculations and coin wallet helpers backed by EconomyConfig.

const CONFIG_RES_PATH := "res://ark/config/economy.tres"

static var _cached_config: EconomyConfig = null


static func get_config() -> EconomyConfig:
	if _cached_config != null:
		return _cached_config
	if ResourceLoader.exists(CONFIG_RES_PATH):
		var loaded := ResourceLoader.load(CONFIG_RES_PATH) as EconomyConfig
		if loaded != null:
			_cached_config = loaded
			return _cached_config
	_cached_config = EconomyConfig.new()
	return _cached_config


static func level_reward(
	stars: int,
	tier: String = "easy",
	leftover_moves: int = 0,
	combo_bonus: int = 0,
	name_it_hits: int = 0,
	companion: Dictionary = {}
) -> Dictionary:
	var cfg := get_config()
	if stars <= 0:
		return {
			"base": 0,
			"companion_bonus": 0,
			"treasure_tide": 0,
			"combo": 0,
			"name_it": 0,
			"total": 0,
		}

	var clamped_stars := clampi(stars, 1, 3)
	var mult := float(cfg.tier_multipliers.get(tier, 1.0))
	var raw_base := cfg.level_win_base + cfg.level_win_per_star * clamped_stars
	var base := roundi(float(raw_base) * mult)

	var perk_type := str(companion.get("perk_type", ""))
	var perk_val := int(companion.get("perk_value", 0))

	var companion_bonus := 0
	if perk_type == "coin_bonus_pct" and perk_val > 0:
		companion_bonus = roundi(float(base) * float(perk_val) / 100.0)

	var tide_cap := cfg.treasure_tide_cap
	if perk_type == "treasure_tide_cap" and perk_val > 0:
		tide_cap += perk_val
	var treasure_tide := mini(maxi(leftover_moves, 0) * cfg.treasure_tide_per_move, tide_cap)

	var combo := maxi(combo_bonus, 0)
	var name_it := maxi(name_it_hits, 0) * cfg.name_it_bonus_per_hit
	var total := base + companion_bonus + treasure_tide + combo + name_it

	return {
		"base": base,
		"companion_bonus": companion_bonus,
		"treasure_tide": treasure_tide,
		"combo": combo,
		"name_it": name_it,
		"total": total,
	}


static func continue_price(buy_index: int) -> int:
	var cfg := get_config()
	if buy_index < 0 or buy_index >= cfg.continue_max_buys or buy_index >= cfg.continue_prices.size():
		return -1
	return int(cfg.continue_prices[buy_index])


static func daily_rescue_reward(streak_day: int) -> int:
	var cfg := get_config()
	var bonus := mini(maxi(streak_day, 0) * cfg.daily_rescue_streak_per_day, cfg.daily_rescue_streak_bonus_cap)
	return cfg.daily_rescue_base + bonus


static func festival_reward(normal_reward: int) -> int:
	var cfg := get_config()
	return roundi(float(maxi(normal_reward, 0)) * cfg.festival_multiplier)


static func get_booster_price() -> int:
	return get_config().booster_price


static func get_heart_refill_price() -> int:
	return get_config().heart_refill_all_coins


static func difficulty_tier_for_level(level_num: int) -> String:
	if level_num <= 15:
		if level_num == 12:
			return "hard"
		if level_num <= 5:
			return "easy"
		return "medium"
	var p := ((level_num - 1) % 10) + 1
	if p <= 3 or p == 8:
		return "easy"
	if p <= 6 or p == 9:
		return "medium"
	if p == 7:
		return "hard"
	return "super_hard"


static func can_afford(balance: int, cost: int) -> bool:
	return cost >= 0 and balance >= cost


static func spend(wallet: Dictionary, cost: int) -> bool:
	if cost <= 0:
		return false
	var bal := int(wallet.get("coins", 0))
	if not can_afford(bal, cost):
		return false
	wallet["coins"] = bal - cost
	return true


static func grant(wallet: Dictionary, amount: int) -> int:
	var bal := maxi(int(wallet.get("coins", 0)), 0)
	if amount > 0:
		bal += amount
	wallet["coins"] = bal
	return bal
