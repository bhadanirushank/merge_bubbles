extends RefCounted

## Phase 2 unit test (AC-2.3): Verify Reduce Motion replaces movement/scale
## presets with <= 120 ms fades, disables loops/shakes, and disables particles.

const MOTION_KIT_PATH := "res://ark/motion/motion_kit.gd"
const ACCESSIBILITY_PATH := "res://ark/services/accessibility.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("MOTION_REDUCE_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(MOTION_KIT_PATH) or not ResourceLoader.exists(ACCESSIBILITY_PATH):
		_chk(false, "MotionKit and AccessibilityService exist")
		return {"passed": _passed, "failed": _failed}

	var mk := tree.root.get_node_or_null("/root/MotionKit")
	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	_chk(mk != null and acc != null, "MotionKit and AccessibilityService autoloads registered")
	if mk == null or acc == null:
		return {"passed": _passed, "failed": _failed}

	# 1. Normal mode: particles enabled
	acc.call("set_reduce_motion_mode", "off")
	_chk(not bool(mk.call("is_reduce_motion")), "Reduce motion OFF detected")
	_chk(bool(mk.call("should_enable_particles")), "Particles enabled when Reduce Motion is OFF")

	# 2. Reduce Motion ON: particles disabled, effective durations <= 0.12s, no scale/position motion
	acc.call("set_reduce_motion_mode", "on")
	_chk(bool(mk.call("is_reduce_motion")), "Reduce motion ON detected")
	_chk(not bool(mk.call("should_enable_particles")), "Particles disabled when Reduce Motion is ON")
	_chk(float(mk.call("get_effective_duration", 0.35)) <= 0.12 + 0.0001, "Effective duration clamped to <= 120 ms")

	var host := Control.new()
	tree.root.add_child(host)
	var node := Control.new()
	node.position = Vector2(50, 80)
	node.size = Vector2(120, 48)
	host.add_child(node)
	await tree.process_frame

	var t_pop: Tween = mk.call("pop_in", node, 0.0, "ocean")
	_chk(node.scale == Vector2.ONE, "pop_in keeps scale == ONE in Reduce Motion")
	if t_pop != null:
		_chk(float(t_pop.get_meta(&"duration_sec", 99.0)) <= 0.12 + 0.0001, "pop_in duration <= 120 ms in Reduce Motion")

	var start_pos := node.position
	var t_slide: Tween = mk.call("slide_up", node, 32.0, 0.30)
	_chk(node.position == start_pos, "slide_up performs no position offset in Reduce Motion")
	if t_slide != null:
		_chk(float(t_slide.get_meta(&"duration_sec", 99.0)) <= 0.12 + 0.0001, "slide_up duration <= 120 ms in Reduce Motion")

	var t_bob: Variant = mk.call("bob_loop", node, 6.0, 2.5, "ocean")
	var t_glow: Variant = mk.call("glow_loop", node, 0.7, 1.0, 2.0)
	var t_shake: Variant = mk.call("shake_soft", node, 8.0, 0.2)
	_chk(t_bob == null, "bob_loop disabled (returns null) in Reduce Motion")
	_chk(t_glow == null, "glow_loop disabled (returns null) in Reduce Motion")
	_chk(t_shake == null, "shake_soft disabled (returns null) in Reduce Motion")

	var t_fly: Tween = mk.call("fly_to", node, Vector2(10, 10), Vector2(200, 300), 0.45)
	_chk(node.position == Vector2(200, 300), "fly_to snaps directly to target without travel in Reduce Motion")
	if t_fly != null:
		_chk(float(t_fly.get_meta(&"duration_sec", 99.0)) <= 0.12 + 0.0001, "fly_to fade <= 120 ms in Reduce Motion")

	host.queue_free()
	await tree.process_frame
	acc.call("set_reduce_motion_mode", "system")

	return {"passed": _passed, "failed": _failed}
