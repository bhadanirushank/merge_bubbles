class_name HeartRules
extends RefCounted

## Pure heart pool and time-based refill logic (L-007).
## Observed values: cap = 5, refill interval = 1800s (30:00), coin refill = 1200.

const DEFAULT_MAX_HEARTS := 5
const DEFAULT_REFILL_SECONDS := 1800
const DEFAULT_REFILL_COIN_COST := 1200


static func init_with_data(hearts: int, last_refill_unix: int, now_unix: int, max_hearts: int = DEFAULT_MAX_HEARTS, refill_seconds: int = DEFAULT_REFILL_SECONDS) -> Dictionary:
	var state := {
		"initialized": true,
		"hearts": clampi(hearts, 0, max_hearts),
		"max_hearts": max_hearts,
		"refill_seconds": maxi(refill_seconds, 1),
		"last_refill_unix": last_refill_unix,
	}
	return sync_time(state, now_unix)


static func sync_time(state: Dictionary, now_unix: int) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	if not bool(next.get("initialized", false)):
		return next
	var cap: int = int(next["max_hearts"])
	var current: int = int(next["hearts"])
	if current >= cap:
		next["last_refill_unix"] = now_unix
		return next
	var interval: int = int(next["refill_seconds"])
	var elapsed: int = maxi(now_unix - int(next["last_refill_unix"]), 0)
	var gained: int = elapsed / interval
	if gained > 0:
		next["hearts"] = mini(current + gained, cap)
		if int(next["hearts"]) >= cap:
			next["last_refill_unix"] = now_unix
		else:
			next["last_refill_unix"] = int(next["last_refill_unix"]) + gained * interval
	return next


static func spend_heart(state: Dictionary, now_unix: int) -> Dictionary:
	var next: Dictionary = sync_time(state, now_unix)
	if not bool(next.get("initialized", false)):
		return next
	var cap: int = int(next["max_hearts"])
	var before: int = int(next["hearts"])
	if before <= 0:
		return next
	next["hearts"] = before - 1
	if before >= cap:
		next["last_refill_unix"] = now_unix
	return next


static func refill_full(state: Dictionary, now_unix: int) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	if not bool(next.get("initialized", false)):
		return next
	next["hearts"] = int(next["max_hearts"])
	next["last_refill_unix"] = now_unix
	return next


static func add_hearts(state: Dictionary, amount: int, now_unix: int) -> Dictionary:
	var next: Dictionary = sync_time(state, now_unix)
	if not bool(next.get("initialized", false)):
		return next
	next["hearts"] = clampi(int(next["hearts"]) + maxi(amount, 0), 0, int(next["max_hearts"]))
	if int(next["hearts"]) >= int(next["max_hearts"]):
		next["last_refill_unix"] = now_unix
	return next


static func seconds_until_next(state: Dictionary, now_unix: int) -> int:
	if not bool(state.get("initialized", false)):
		return 0
	if int(state["hearts"]) >= int(state["max_hearts"]):
		return 0
	var interval: int = int(state["refill_seconds"])
	var elapsed: int = maxi(now_unix - int(state["last_refill_unix"]), 0)
	return maxi(interval - (elapsed % interval), 0)
