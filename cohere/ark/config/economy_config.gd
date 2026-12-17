class_name EconomyConfig
extends Resource

## Authoritative tunables for Word Ark economy, rewards, Fair Winds,
## Ripple Combo, Special Bubbles, and difficulty tier move budgets (spec §6.1–6.6).

@export var level_win_base: int = 30
@export var level_win_per_star: int = 10
@export var tier_multipliers: Dictionary = {
	"easy": 1.0,
	"medium": 1.0,
	"hard": 1.5,
	"super_hard": 2.0,
}

@export var treasure_tide_per_move: int = 5
@export var treasure_tide_cap: int = 60
@export var name_it_bonus_per_hit: int = 15

@export var daily_rescue_base: int = 100
@export var daily_rescue_streak_per_day: int = 10
@export var daily_rescue_streak_bonus_cap: int = 70
@export var festival_multiplier: float = 1.5

@export var booster_price: int = 250
@export var continue_prices: PackedInt32Array = PackedInt32Array([300, 450])
@export var continue_max_buys: int = 2
@export var continue_moves_granted: int = 5
@export var second_wind_moves: int = 5

@export var hearts_max: int = 5
@export var heart_regen_seconds: int = 1800
@export var heart_refill_all_coins: int = 300

@export var new_install_coins: int = 1500
@export var new_install_boosters: int = 2
@export var migrated_welcome_boosters: int = 1

@export var combo_window_seconds: float = 2.5
@export var combo_max_multiplier: int = 4
@export var combo_coins_by_multiplier: Dictionary = {
	2: 2,
	3: 3,
	4: 4,
}

@export var special_bubble_consecutive_categories: int = 2
@export var special_bubble_max_held: int = 1
@export var frost_hold_bonus_moves: int = 3
@export var sky_breeze_fallback_moves: int = 2

@export var fair_winds_thresholds: Dictionary = {
	3: 1,
	5: 2,
	7: 3,
}

@export var difficulty_buffers: Dictionary = {
	"easy": 8,
	"medium": 4,
	"hard": 2,
	"super_hard": 1,
}
@export var difficulty_clamp_extra_over_original: int = 6
