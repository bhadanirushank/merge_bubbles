class_name DailySpinRules
extends RefCounted

## Data-driven, seeded weighted Daily Spin wheel rules (L-006).
## Original design default table; weights & cooldowns are configurable.

const DEFAULT_COOLDOWN_SECONDS := 86400

static func default_table() -> Array[Dictionary]:
	return [
		{"id": "coins_50", "kind": "coins", "amount": 50, "weight": 30.0, "label": "50 Coins"},
		{"id": "coins_150", "kind": "coins", "amount": 150, "weight": 22.0, "label": "150 Coins"},
		{"id": "link_1", "kind": "booster", "booster": "link", "amount": 1, "weight": 16.0, "label": "Link x1"},
		{"id": "lightbulb_1", "kind": "booster", "booster": "lightbulb", "amount": 1, "weight": 14.0, "label": "Hint x1"},
		{"id": "compass_1", "kind": "booster", "booster": "compass", "amount": 1, "weight": 10.0, "label": "Compass x1"},
		{"id": "hammer_1", "kind": "booster", "booster": "hammer", "amount": 1, "weight": 9.0, "label": "Hammer x1"},
		{"id": "coins_500", "kind": "coins", "amount": 500, "weight": 8.0, "label": "500 Coins"},
	]


static func is_configuration_valid(table: Array[Dictionary]) -> bool:
	if table.is_empty():
		return false
	var total := 0.0
	for entry in table:
		var w: float = float(entry.get("weight", 0.0))
		if w < 0.0:
			return false
		total += w
	return total > 0.0


static func is_spin_available(last_spin_unix: int, now_unix: int, cooldown_seconds: int = DEFAULT_COOLDOWN_SECONDS) -> bool:
	if last_spin_unix <= 0:
		return true
	return (now_unix - last_spin_unix) >= cooldown_seconds


static func select_weighted_index(table: Array[Dictionary], seed_value: int) -> int:
	if not is_configuration_valid(table):
		return -1
	var weights := PackedFloat32Array()
	for entry in table:
		weights.append(maxf(float(entry.get("weight", 0.0)), 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.rand_weighted(weights)
