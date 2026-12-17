extends Node

## HeartsService autoload wrapping the locked HeartRules & GameManager lives system
## so UI screens read heart counts, refill timers, and coin refills cleanly.

signal hearts_updated(hearts: int, max_hearts: int, seconds_until_next: int)

var _gm_connected: bool = false


func _ready() -> void:
	_connect_gm()


func _connect_gm() -> void:
	if _gm_connected:
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_signal("hearts_changed"):
		gm.connect("hearts_changed", Callable(self, "_on_gm_hearts_changed"))
		_gm_connected = true


func _on_gm_hearts_changed(hearts: int, max_hearts: int, seconds_until_next: int) -> void:
	hearts_updated.emit(hearts, max_hearts, seconds_until_next)


func get_hearts() -> int:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_hearts"):
		return int(gm.call("get_hearts"))
	return HeartRules.DEFAULT_MAX_HEARTS


func get_max_hearts() -> int:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_max_hearts"):
		return int(gm.call("get_max_hearts"))
	return HeartRules.DEFAULT_MAX_HEARTS


func get_seconds_until_next() -> int:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_seconds_until_next_heart"):
		return int(gm.call("get_seconds_until_next_heart"))
	return 0


func is_full() -> bool:
	return get_hearts() >= get_max_hearts()


func format_timer() -> String:
	if is_full():
		return tr("Full")
	var secs := maxi(get_seconds_until_next(), 0)
	var mins := secs / 60
	var rem := secs % 60
	return "%02d:%02d" % [mins, rem]


func get_refill_cost() -> int:
	return EconomyService.get_heart_refill_price()


func spend_heart() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("spend_heart"):
		return bool(gm.call("spend_heart"))
	return false


func refill_with_coins() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("refill_hearts_with_coins"):
		return bool(gm.call("refill_hearts_with_coins"))
	return false


func grant_free_heart() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("grant_free_heart"):
		gm.call("grant_free_heart")
