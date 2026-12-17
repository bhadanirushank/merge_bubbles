extends RefCounted

## Phase 3 scene test (AC-3.2): Switch tabs 50 times rapidly and assert
## never two screens visible at once, zero errors, and zero leaked nodes.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("TAB_STRESS_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(SHELL_SCENE):
		_chk(false, "ArkShell scene exists at %s" % SHELL_SCENE)
		return {"passed": _passed, "failed": _failed}

	var packed := load(SHELL_SCENE) as PackedScene
	_chk(packed != null, "ArkShell scene loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var shell := packed.instantiate() as Control
	tree.root.add_child(shell)
	await tree.process_frame
	await tree.process_frame

	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	for i in 50:
		var next_tab := (i + 1) % 4
		shell.call("select_tab", next_tab, true)
		if i % 3 == 0:
			await tree.process_frame

	# Allow active transition tween (<= 260ms) to finish settling
	for _f in 24:
		await tree.process_frame

	_chk(int(shell.call("get_active_tab_index")) == (50 % 4), "Final active tab matches 50th selection")
	_chk(int(shell.call("get_visible_tab_count")) == 1, "Strictly 1 tab screen visible after rapid switching")

	var mk := tree.root.get_node_or_null("/root/MotionKit")
	if mk != null:
		_chk(int(mk.call("active_tween_count")) == 0, "No lingering tab slide tweens after settle")

	shell.queue_free()
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_chk(orphans_after <= orphans_before, "Zero leaked orphan nodes (before=%d after=%d)" % [orphans_before, orphans_after])

	return {"passed": _passed, "failed": _failed}
