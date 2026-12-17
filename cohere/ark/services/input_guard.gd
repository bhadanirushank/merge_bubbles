extends Node

## Debounces rapid repeated taps and blocks UI input during blocking transitions.

const DEFAULT_DEBOUNCE_MS := 300

var _locks: Dictionary = {}
var _last_tap_ms: Dictionary = {}


func push_lock(reason: String) -> void:
	if reason == "":
		return
	_locks[reason] = int(_locks.get(reason, 0)) + 1


func pop_lock(reason: String) -> void:
	if not _locks.has(reason):
		return
	var next := int(_locks[reason]) - 1
	if next <= 0:
		_locks.erase(reason)
	else:
		_locks[reason] = next


func is_locked() -> bool:
	if not _locks.is_empty():
		return true
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and bool(mk.call("is_blocking_busy")):
		return true
	return false


func can_accept_tap(key: String, debounce_ms: int = DEFAULT_DEBOUNCE_MS, now_ms: int = -1) -> bool:
	if is_locked():
		return false
	var t_ms: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var prev_ms: int = int(_last_tap_ms.get(key, -1000000))
	if (t_ms - prev_ms) < debounce_ms:
		return false
	_last_tap_ms[key] = t_ms
	return true


func reset_tap(key: String) -> void:
	_last_tap_ms.erase(key)


func clear_locks() -> void:
	_locks.clear()


func clear_all() -> void:
	_locks.clear()
	_last_tap_ms.clear()
