class_name ArkSafeAreaContainer
extends MarginContainer

## Applies device safe-area insets scaled to viewport coordinates, with optional
## deterministic debug insets for captures and automated layout tests.

@export var extra_padding: int = 0
@export var use_debug_insets: bool = false
@export var debug_top: int = 0
@export var debug_bottom: int = 0
@export var debug_left: int = 0
@export var debug_right: int = 0

var _viewport_override: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(apply_safe_area)
	call_deferred("apply_safe_area")


func set_debug_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	use_debug_insets = true
	debug_top = maxi(top_px, 0)
	debug_bottom = maxi(bottom_px, 0)
	debug_left = maxi(left_px, 0)
	debug_right = maxi(right_px, 0)
	apply_safe_area()


func clear_debug_insets() -> void:
	use_debug_insets = false
	apply_safe_area()


func set_viewport_size_override(vp_size: Vector2) -> void:
	_viewport_override = vp_size
	apply_safe_area()


func get_resolved_insets() -> Dictionary:
	var top := extra_padding
	var bottom := extra_padding
	var left := extra_padding
	var right := extra_padding

	if use_debug_insets:
		return {
			"top": top + debug_top,
			"bottom": bottom + debug_bottom,
			"left": left + debug_left,
			"right": right + debug_right,
		}

	var os_name := OS.get_name()
	if os_name == "iOS" or os_name == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var screen_sz := DisplayServer.screen_get_size()
		var vis := _viewport_override if _viewport_override.x > 0.0 else get_viewport_rect().size
		if screen_sz.x > 0 and screen_sz.y > 0 and vis.x > 0.0 and vis.y > 0.0:
			var sx := vis.x / float(screen_sz.x)
			var sy := vis.y / float(screen_sz.y)
			top += int(round(float(safe.position.y) * sy))
			left += int(round(float(safe.position.x) * sx))
			bottom += int(round(float(maxi(screen_sz.y - (safe.position.y + safe.size.y), 0)) * sy))
			right += int(round(float(maxi(screen_sz.x - (safe.position.x + safe.size.x), 0)) * sx))
	return {"top": top, "bottom": bottom, "left": left, "right": right}


func apply_safe_area() -> void:
	var ins := get_resolved_insets()
	add_theme_constant_override("margin_top", int(ins["top"]))
	add_theme_constant_override("margin_bottom", int(ins["bottom"]))
	add_theme_constant_override("margin_left", int(ins["left"]))
	add_theme_constant_override("margin_right", int(ins["right"]))
