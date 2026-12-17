class_name ArkStaggerList
extends VBoxContainer

## Entrance stagger helper for vertical lists: wraps each added child inside a
## lightweight Control wrapper so MotionKit animates wrapper offset without
## mutating Container-managed child positions directly.

@export var max_animated_items: int = 12
@export var stagger_step_sec: float = 0.03
@export var separation_px: int = ArkTokens.SPACE_SM

var _wrappers: Array[Control] = []


func _ready() -> void:
	add_theme_constant_override("separation", separation_px)


func add_stagger_item(ctrl: Control) -> Control:
	if ctrl == null:
		return null
	var wrapper := Control.new()
	wrapper.name = "StaggerWrap_%d" % _wrappers.size()
	wrapper.size_flags_horizontal = ctrl.size_flags_horizontal
	wrapper.mouse_filter = Control.MOUSE_FILTER_PASS

	var inner := MarginContainer.new()
	inner.name = "MotionHolder"
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.add_theme_constant_override("margin_left", 0)
	inner.add_theme_constant_override("margin_right", 0)
	inner.add_theme_constant_override("margin_top", 0)
	inner.add_theme_constant_override("margin_bottom", 0)
	inner.add_child(ctrl)
	wrapper.add_child(inner)
	add_child(wrapper)

	var min_sz := ctrl.get_combined_minimum_size()
	wrapper.custom_minimum_size = Vector2(min_sz.x, maxf(min_sz.y, 1.0))
	ctrl.minimum_size_changed.connect(func() -> void:
		if is_instance_valid(wrapper) and is_instance_valid(ctrl):
			wrapper.custom_minimum_size = ctrl.get_combined_minimum_size()
	)
	_wrappers.append(inner)
	return wrapper


func clear_items() -> void:
	_wrappers.clear()
	for ch in get_children():
		ch.queue_free()


func play_stagger() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("stagger", _wrappers, max_animated_items, stagger_step_sec)
