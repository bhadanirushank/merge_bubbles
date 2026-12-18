extends RefCounted

const SETTINGS_SCENE := "res://ark/ui/screens/settings/settings_sheet.tscn"


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	var orig_cb := bool(acc.get("colorblind_patterns")) if acc != null else false

	# 1. SettingsSheet renders Notifications section with honest fallback
	var packed := load(SETTINGS_SCENE) as PackedScene
	var sheet := packed.instantiate() as Control
	tree.root.add_child(sheet)
	await tree.process_frame
	await tree.process_frame

	var n_toggle := sheet.find_child("NotificationsDailyToggle", true, false) as BaseButton
	var n_hearts := sheet.find_child("NotificationsHeartsToggle", true, false) as BaseButton
	var n_status := sheet.find_child("NotificationsStatusLabel", true, false) as Label
	if n_toggle != null and n_hearts != null and n_status != null and n_status.text.find("iPhone and iPad") >= 0:
		p += 1
	else:
		f += 1
		errs.append("SettingsSheet must expose Notifications controls and honest iOS fallback status")

	sheet.queue_free()
	await tree.process_frame

	# 2. BubbleEntity displays colorblind pattern badge when colorblind_patterns is enabled
	var ent := BubbleEntity.new()
	tree.root.add_child(ent)
	await tree.process_frame

	if acc != null:
		acc.call("set_colorblind_patterns", true)
	ent.setup_from_data({
		"id": 99,
		"words": ["Coral", "Kelp"],
		"set_id": "set_ocean",
		"form": "stack",
		"frozen_layers": 1,
		"locked": false,
		"hidden": false,
		"scrambled": false,
		"chain_lock_count": 0,
	}, {"required_size": 4}, 48.0)
	await tree.process_frame

	var cb_lbl := ent.find_child("ColorblindPatternBadge", true, false) as Label
	if cb_lbl != null and cb_lbl.visible and cb_lbl.text != "":
		p += 1
	else:
		f += 1
		errs.append("BubbleEntity must show ColorblindPatternBadge when colorblind_patterns is ON")

	# Turning colorblind_patterns OFF hides badge cleanly
	if acc != null:
		acc.call("set_colorblind_patterns", false)
	ent.refresh_accessibility_patterns()
	await tree.process_frame
	if cb_lbl == null or not cb_lbl.visible:
		p += 1
	else:
		f += 1
		errs.append("ColorblindPatternBadge must hide when colorblind_patterns is OFF")

	ent.queue_free()
	await tree.process_frame
	if acc != null:
		acc.call("set_colorblind_patterns", orig_cb)

	return {"passed": p, "failed": f, "errors": errs}
