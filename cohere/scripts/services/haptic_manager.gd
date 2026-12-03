extends Node

## Mobile haptic feedback wrapper honoring user vibration setting.


func _enabled() -> bool:
	if not (OS.get_name() == "Android" or OS.get_name() == "iOS"):
		return false
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		return bool(gm.call("get_setting", "haptics", true))
	return true


func pulse_grab() -> void:
	if _enabled():
		Input.vibrate_handheld(12, 0.35)


func pulse_merge() -> void:
	if _enabled():
		Input.vibrate_handheld(22, 0.55)


func pulse_pop() -> void:
	if _enabled():
		Input.vibrate_handheld(32, 0.75)


func pulse_error() -> void:
	if _enabled():
		Input.vibrate_handheld(45, 0.8)


func pulse_button() -> void:
	if _enabled():
		Input.vibrate_handheld(10, 0.3)
