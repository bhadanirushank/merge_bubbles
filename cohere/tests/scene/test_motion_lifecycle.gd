extends RefCounted

## Phase 2 scene test (AC-2.2): Verify MotionKit binds tweens to target nodes
## and kills them cleanly on tree_exiting with zero errors or orphan nodes.

const MOTION_KIT_PATH := "res://ark/motion/motion_kit.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("MOTION_LIFECYCLE_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(MOTION_KIT_PATH):
		_chk(false, "MotionKit script exists")
		return {"passed": _passed, "failed": _failed}

	var mk := tree.root.get_node_or_null("/root/MotionKit")
	_chk(mk != null, "MotionKit autoload registered")
	if mk == null:
		return {"passed": _passed, "failed": _failed}

	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.call("set_reduce_motion_mode", "off")

	await tree.process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var host := Control.new()
	host.size = Vector2(390, 844)
	tree.root.add_child(host)

	var c1 := Control.new()
	c1.size = Vector2(100, 100)
	host.add_child(c1)

	var c2 := Control.new()
	c2.size = Vector2(100, 100)
	host.add_child(c2)

	var c3 := Control.new()
	c3.size = Vector2(100, 100)
	host.add_child(c3)

	await tree.process_frame

	mk.call("pop_in", c1, 0.0, "ocean")
	mk.call("bob_loop", c2, 6.0, 2.4, "ocean")
	mk.call("glow_loop", c3, 0.7, 1.0, 2.0)
	mk.call("slide_up", c3, 24.0, 0.35)

	_chk(int(mk.call("active_tween_count", c1)) > 0, "c1 has active MotionKit tween")
	_chk(int(mk.call("active_tween_count", c2)) > 0, "c2 has active MotionKit loop tween")
	_chk(int(mk.call("active_tween_count", c3)) > 0, "c3 has active MotionKit tweens")

	# Free host mid-animation and verify clean tween termination + 0 leaked orphans
	host.queue_free()
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	_chk(int(mk.call("active_tween_count", null)) == 0, "All MotionKit tweens cleared after target tree_exiting")
	_chk(int(mk.get("busy")) == 0, "MotionKit.busy reset to 0 after exit")
	var end_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_chk(end_orphans <= base_orphans, "No orphan nodes created (base=%d end=%d)" % [base_orphans, end_orphans])

	if acc != null:
		acc.call("set_reduce_motion_mode", "system")

	return {"passed": _passed, "failed": _failed}
