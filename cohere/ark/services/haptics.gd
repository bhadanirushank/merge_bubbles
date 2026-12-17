extends Node

## Haptic feedback service wrapping WordArkNative (Phase 11) with mobile fallback
## to existing HapticManager / Input.vibrate_handheld.

var _last_event: String = ""
var _event_count: int = 0


func _is_haptics_enabled() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_setting"):
		return bool(gm.call("get_setting", "haptics", true))
	return true


func _is_mobile_platform() -> bool:
	var os_name := OS.get_name()
	return os_name == "Android" or os_name == "iOS"


func _record(event_name: String) -> void:
	_last_event = event_name
	_event_count += 1


func get_last_event() -> String:
	return _last_event


func get_event_count() -> int:
	return _event_count


func clear_last_event() -> void:
	_last_event = ""


func light() -> void:
	if not _is_haptics_enabled():
		return
	_record("light")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("impact", "light")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(10, 0.30)


func medium() -> void:
	if not _is_haptics_enabled():
		return
	_record("medium")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("impact", "medium")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(20, 0.55)


func heavy() -> void:
	if not _is_haptics_enabled():
		return
	_record("heavy")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("impact", "heavy")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(32, 0.80)


func success() -> void:
	if not _is_haptics_enabled():
		return
	_record("success")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("notify_feedback", "success")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(28, 0.72)


func warning() -> void:
	if not _is_haptics_enabled():
		return
	_record("warning")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("notify_feedback", "warning")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(24, 0.65)


func error() -> void:
	if not _is_haptics_enabled():
		return
	_record("error")
	if Engine.has_singleton("WordArkNative"):
		Engine.get_singleton("WordArkNative").call("notify_feedback", "error")
		return
	if _is_mobile_platform():
		Input.vibrate_handheld(42, 0.80)
