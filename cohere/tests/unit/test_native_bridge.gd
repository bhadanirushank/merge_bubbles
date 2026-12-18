extends RefCounted


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. WordArkNative plugin files & build instructions exist under ios/plugins/word_ark_native/
	var req_files := [
		"res://ios/plugins/word_ark_native/word_ark_native.gdip",
		"res://ios/plugins/word_ark_native/WordArkNative.h",
		"res://ios/plugins/word_ark_native/WordArkNative.mm",
		"res://ios/plugins/word_ark_native/WordArkNativeBridge.swift",
		"res://ios/plugins/word_ark_native/BUILD.md",
	]
	var all_present := true
	for rf in req_files:
		if not FileAccess.file_exists(rf):
			all_present = false
			errs.append("Missing iOS plugin artifact: %s" % rf)
	if all_present:
		p += 1
	else:
		f += 1

	# 2. Validate plugin exports reduce motion, voiceover, text scale, haptics & notifications
	var swift_src := FileAccess.get_file_as_string("res://ios/plugins/word_ark_native/WordArkNativeBridge.swift")
	var mm_src := FileAccess.get_file_as_string("res://ios/plugins/word_ark_native/WordArkNative.mm")
	if swift_src.find("isReduceMotionEnabled") >= 0 and swift_src.find("UNUserNotificationCenter") >= 0 and swift_src.find("UIImpactFeedbackGenerator") >= 0 and mm_src.find("WordArkNative") >= 0:
		p += 1
	else:
		f += 1
		errs.append("WordArkNative iOS bridge must implement Reduce Motion, Haptics, and UserNotifications")

	# 3. AccessibilityService sync_from_platform and reduce_motion modes work safely headless
	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	if acc != null and acc.has_method("sync_from_platform") and acc.has_method("set_system_reduce_motion"):
		var orig_mode := str(acc.get("reduce_motion_mode"))
		var orig_sys := bool(acc.get("system_reduce_motion"))
		acc.call("set_reduce_motion_mode", "system")
		acc.call("set_system_reduce_motion", true)
		var rm_true := bool(acc.call("is_reduce_motion"))
		acc.call("set_system_reduce_motion", false)
		var rm_false := bool(acc.call("is_reduce_motion"))
		acc.call("sync_from_platform")
		acc.call("set_system_reduce_motion", orig_sys)
		acc.call("set_reduce_motion_mode", orig_mode)
		if rm_true and not rm_false:
			p += 1
		else:
			f += 1
			errs.append("AccessibilityService must honor system_reduce_motion when reduce_motion_mode == 'system'")
	else:
		f += 1
		errs.append("AccessibilityService must implement sync_from_platform() and set_system_reduce_motion()")

	# 4. HapticsService safely dispatches without crashing when singleton is absent
	var hap := tree.root.get_node_or_null("/root/HapticsService")
	if hap != null:
		hap.call("clear_last_event")
		hap.call("light")
		hap.call("medium")
		hap.call("success")
		p += 1
	else:
		f += 1
		errs.append("HapticsService autoload must exist")

	return {"passed": p, "failed": f, "errors": errs}
