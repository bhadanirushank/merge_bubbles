extends RefCounted

const NameItScript := preload("res://ark/systems/name_it/name_it_system.gd")
const SETTINGS_SCENE := "res://ark/ui/screens/settings/settings_sheet.tscn"
const SAVE_PATH := "user://test_name_it_toggle_save.json"


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	if gm != null:
		gm.set("state", SaveService.default_data(100000))
		gm.call("emit_all")

	# Default is ON
	if NameItScript.is_enabled(gm) and NameItScript.is_eligible(15, gm):
		p += 1
	else:
		f += 1
		errs.append("Name-It should default to enabled on Level 15")

	# Toggle off in SettingsSheet -> persists and disables eligibility
	var packed := load(SETTINGS_SCENE) as PackedScene
	var sheet := packed.instantiate() as Control
	tree.root.add_child(sheet)
	await tree.process_frame

	var toggle_btn := sheet.find_child("NameItToggleButton", true, false) as BaseButton
	if toggle_btn != null:
		toggle_btn.pressed.emit()
		await tree.process_frame
		p += 1
	else:
		f += 1
		errs.append("NameItToggleButton missing from SettingsSheet")

	if not NameItScript.is_enabled(gm) and not NameItScript.is_eligible(15, gm):
		p += 1
	else:
		f += 1
		errs.append("Turning Name-It off in Settings must disable NameItSystem eligibility")

	# Verify persistence across disk reload
	var svc := SaveService.new()
	svc.save_path = SAVE_PATH
	var reloaded := svc.load_save("", 100005)
	var settings_d: Dictionary = reloaded.get("settings", {})
	if settings_d.has("name_it_enabled") and not bool(settings_d["name_it_enabled"]):
		p += 1
	else:
		f += 1
		errs.append("name_it_enabled=false did not persist via SaveService")

	sheet.queue_free()
	await tree.process_frame
	for sp in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(sp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(sp))

	return {"passed": p, "failed": f, "errors": errs}
