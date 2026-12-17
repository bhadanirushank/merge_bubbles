extends RefCounted

## Phase 2 scene test (AC-2.1): Verify ArkButton gives visual press feedback within
## 1 frame, triggers light haptic, enforces >= 44pt minimum target, and ignores
## repeat taps within 300 ms via InputGuard.

const ARK_BUTTON_SCENE := "res://ark/ui/components/ark_button.tscn"
const INPUT_GUARD_PATH := "res://ark/services/input_guard.gd"
const HAPTICS_PATH := "res://ark/services/haptics.gd"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ARK_BUTTON_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(ARK_BUTTON_SCENE) or not ResourceLoader.exists(INPUT_GUARD_PATH) or not ResourceLoader.exists(HAPTICS_PATH):
		_chk(false, "ArkButton scene and InputGuard/HapticsService scripts exist")
		return {"passed": _passed, "failed": _failed}

	var ig := tree.root.get_node_or_null("/root/InputGuard")
	var hap := tree.root.get_node_or_null("/root/HapticsService")
	_chk(ig != null and hap != null, "InputGuard and HapticsService autoloads registered")
	if ig == null or hap == null:
		return {"passed": _passed, "failed": _failed}

	var packed := load(ARK_BUTTON_SCENE) as PackedScene
	_chk(packed != null, "ArkButton scene loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var host := Control.new()
	host.size = Vector2(390, 844)
	tree.root.add_child(host)

	var btn := packed.instantiate() as Button
	btn.text = "Set Sail"
	btn.position = Vector2(40, 120)
	btn.size = Vector2(200, 52)
	host.add_child(btn)
	await tree.process_frame

	# 1. Minimum touch target >= 44x44 pt across variants
	_chk(btn.custom_minimum_size.x >= 44.0 and btn.custom_minimum_size.y >= 44.0, "Default ArkButton min size >= 44x44")
	btn.call("set_variant", "icon")
	await tree.process_frame
	_chk(btn.custom_minimum_size.x >= 44.0 and btn.custom_minimum_size.y >= 44.0, "Icon ArkButton min size >= 44x44")
	btn.call("set_variant", "primary")
	await tree.process_frame

	# 2. Simulate tap 1 via InputEventMouseButton -> immediate press feedback within 1 frame + haptic
	ig.call("clear_all")
	hap.call("clear_last_event")
	var counts := {"press": 0}
	btn.pressed.connect(func() -> void: counts["press"] = int(counts["press"]) + 1)

	var center := btn.get_global_rect().get_center()
	var ev_down := InputEventMouseButton.new()
	ev_down.button_index = MOUSE_BUTTON_LEFT
	ev_down.pressed = true
	ev_down.position = center
	ev_down.global_position = center
	tree.root.push_input(ev_down, true)
	await tree.process_frame

	_chk(btn.scale.x < 0.99 or btn.self_modulate != Color.WHITE, "Visual press feedback applied within 1 frame")
	_chk(str(hap.call("get_last_event")) == "light", "Light haptic fired on ArkButton press")

	var ev_up := InputEventMouseButton.new()
	ev_up.button_index = MOUSE_BUTTON_LEFT
	ev_up.pressed = false
	ev_up.position = center
	ev_up.global_position = center
	tree.root.push_input(ev_up, true)
	await tree.process_frame
	_chk(int(counts["press"]) == 1, "First tap activates ArkButton once (count=%d)" % int(counts["press"]))

	# 3. Repeat tap within 300 ms must be ignored
	var ev_down2 := InputEventMouseButton.new()
	ev_down2.button_index = MOUSE_BUTTON_LEFT
	ev_down2.pressed = true
	ev_down2.position = center
	ev_down2.global_position = center
	tree.root.push_input(ev_down2, true)
	await tree.process_frame
	var ev_up2 := InputEventMouseButton.new()
	ev_up2.button_index = MOUSE_BUTTON_LEFT
	ev_up2.pressed = false
	ev_up2.position = center
	ev_up2.global_position = center
	tree.root.push_input(ev_up2, true)
	await tree.process_frame
	_chk(int(counts["press"]) == 1, "Repeat tap within 300 ms ignored (count=%d)" % int(counts["press"]))

	# 4. After 320 ms, next tap succeeds
	await tree.create_timer(0.32).timeout
	var ev_down3 := InputEventMouseButton.new()
	ev_down3.button_index = MOUSE_BUTTON_LEFT
	ev_down3.pressed = true
	ev_down3.position = center
	ev_down3.global_position = center
	tree.root.push_input(ev_down3, true)
	await tree.process_frame
	var ev_up3 := InputEventMouseButton.new()
	ev_up3.button_index = MOUSE_BUTTON_LEFT
	ev_up3.pressed = false
	ev_up3.position = center
	ev_up3.global_position = center
	tree.root.push_input(ev_up3, true)
	await tree.process_frame
	_chk(int(counts["press"]) == 2, "Tap after 300 ms accepted (count=%d)" % int(counts["press"]))

	host.queue_free()
	await tree.process_frame
	await tree.process_frame
	ig.call("clear_all")
	return {"passed": _passed, "failed": _failed}
