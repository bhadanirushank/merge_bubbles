class_name ComboSystem
extends RefCounted

## Phase 7 Ripple Combo system (spec §6.2):
## Correct merges within 2.5s raise multiplier x2 -> x3 -> x4 (cap), adding
## +2 / +3 / +4 coins per merge at level end. Ends on timeout or rejected merge.

signal combo_changed(multiplier: int, coins_added: int, total_bonus_coins: int)
signal combo_ended(total_bonus_coins: int)

var multiplier: int = 1
var best_multiplier: int = 1
var bonus_coins: int = 0

var _has_last_merge: bool = false
var _last_merge_sec: float = 0.0
var _clock_fn: Callable


func _init(clock_fn: Callable = Callable()) -> void:
	if clock_fn.is_valid():
		_clock_fn = clock_fn
	else:
		_clock_fn = func() -> float: return float(Time.get_ticks_msec()) / 1000.0


func _now_sec() -> float:
	if _clock_fn.is_valid():
		return float(_clock_fn.call())
	return float(Time.get_ticks_msec()) / 1000.0


func reset() -> void:
	multiplier = 1
	best_multiplier = 1
	bonus_coins = 0
	_has_last_merge = false
	_last_merge_sec = 0.0


func get_window_seconds() -> float:
	return EconomyService.get_config().combo_window_seconds


func get_remaining_window() -> float:
	if not _has_last_merge:
		return 0.0
	return maxf(get_window_seconds() - (_now_sec() - _last_merge_sec), 0.0)


func is_active() -> bool:
	return multiplier > 1 and _has_last_merge


func tick() -> bool:
	if not _has_last_merge:
		return false
	var elapsed := _now_sec() - _last_merge_sec
	if elapsed > get_window_seconds():
		var was_multi := multiplier > 1
		multiplier = 1
		_has_last_merge = false
		if was_multi:
			combo_ended.emit(bonus_coins)
			combo_changed.emit(1, 0, bonus_coins)
		return true
	return false


func on_merge_succeeded() -> Dictionary:
	var cfg := EconomyService.get_config()
	var now := _now_sec()
	var win_sec := cfg.combo_window_seconds
	if _has_last_merge and (now - _last_merge_sec) <= win_sec:
		multiplier = mini(multiplier + 1, cfg.combo_max_multiplier)
	else:
		multiplier = 1

	_has_last_merge = true
	_last_merge_sec = now
	best_multiplier = maxi(best_multiplier, multiplier)

	var added := int(cfg.combo_coins_by_multiplier.get(multiplier, 0))
	if added > 0:
		bonus_coins += added
	combo_changed.emit(multiplier, added, bonus_coins)
	return {
		"multiplier": multiplier,
		"coins_added": added,
		"total_bonus_coins": bonus_coins,
		"best_multiplier": best_multiplier,
	}


func on_merge_rejected() -> void:
	var was_multi := multiplier > 1
	multiplier = 1
	_has_last_merge = false
	if was_multi:
		combo_ended.emit(bonus_coins)
		combo_changed.emit(1, 0, bonus_coins)


func export_state() -> Dictionary:
	return {
		"bonus_coins": bonus_coins,
		"best_multiplier": best_multiplier,
	}


func restore_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	bonus_coins = maxi(int(data.get("bonus_coins", 0)), 0)
	best_multiplier = maxi(int(data.get("best_multiplier", 1)), 1)
	multiplier = 1
	_has_last_merge = false


static func record_combo_stats(state: Dictionary, session_best_mult: int, session_bonus_coins: int) -> void:
	var cs: Dictionary = state.get("combo_stats", {"best_combo": 0, "total_combo_coins": 0, "longest_win_streak": 0})
	if not (cs is Dictionary):
		cs = {"best_combo": 0, "total_combo_coins": 0, "longest_win_streak": 0}
	if session_best_mult > 1:
		cs["best_combo"] = maxi(int(cs.get("best_combo", 0)), session_best_mult)
	if session_bonus_coins > 0:
		cs["total_combo_coins"] = int(cs.get("total_combo_coins", 0)) + session_bonus_coins
	state["combo_stats"] = cs
