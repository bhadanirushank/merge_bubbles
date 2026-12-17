extends RefCounted

## Phase 5 scene test (AC-5.2): LevelPreviewSheet displays accurate groups,
## moves, difficulty tier, mechanics one-liners, Fair Winds preview, and best stars.

const PREVIEW_SHEET_SCENE := "res://ark/ui/screens/voyage/level_preview_sheet.tscn"
const SAVE_PATH := "user://test_level_preview_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("PREVIEW_DATA_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	_chk(ResourceLoader.exists(PREVIEW_SHEET_SCENE), "level_preview_sheet.tscn exists")
	if not ResourceLoader.exists(PREVIEW_SHEET_SCENE):
		return {"passed": _passed, "failed": _failed}

	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(gm != null and sm != null, "GameManager and SaveManager available")
	if gm == null or sm == null:
		return {"passed": _passed, "failed": _failed}

	sm.set("save_path", SAVE_PATH)
	var st: Dictionary = SaveService.default_data(100000)
	st["completed_levels"] = {"1": true, "2": true, "3": true, "4": true, "5": true, "6": true, "7": true, "8": true}
	st["level_stars"] = {"1": 3, "3": 2, "6": 1}
	st["current_level_index"] = 8
	st["highest_unlocked_index"] = 11
	st["fair_winds"] = {"streak": 5, "best_streak": 5}
	gm.set("state", st)
	gm.call("emit_all")

	var packed := load(PREVIEW_SHEET_SCENE) as PackedScene
	var host := Control.new()
	host.size = Vector2(390, 844)
	tree.root.add_child(host)

	var preview := packed.instantiate() as Control
	host.add_child(preview)
	preview.call("open_sheet", true)

	# Case 1: Level 3 (Chain Lock, 2 stars)
	preview.call("configure_for_level", 3)
	await tree.process_frame
	var sum3 := LevelRepository.get_level_map_summary(2)
	var data3: Dictionary = preview.call("get_preview_data")
	_chk(int(data3.get("level_num", 0)) == 3, "Preview level_num == 3")
	_chk(int(data3.get("groups", 0)) == int(sum3["goal"]), "L3 groups matches LevelRepository (%d)" % int(sum3["goal"]))
	_chk(int(data3.get("moves", 0)) == int(sum3["moves"]), "L3 moves matches LevelRepository (%d)" % int(sum3["moves"]))
	_chk(int(data3.get("best_stars", -1)) == 2, "L3 best_stars == 2")
	_chk(str(data3.get("tier", "")) == EconomyService.difficulty_tier_for_level(3), "L3 difficulty tier matches spec")

	var stats_lbl := preview.find_child("PreviewStatsLabel", true, false) as Label
	_chk(stats_lbl != null and stats_lbl.text.find(str(int(sum3["goal"]))) >= 0 and stats_lbl.text.find(str(int(sum3["moves"]))) >= 0, "Stats label displays groups and moves for L3")
	var mech_box := preview.find_child("PreviewMechanicsList", true, false) as Control
	_chk(mech_box != null and mech_box.get_child_count() >= 1, "L3 displays Chain Lock mechanic item")
	var winds_lbl := preview.find_child("PreviewFairWindsLabel", true, false) as Label
	_chk(winds_lbl != null and winds_lbl.text.find("2") >= 0, "Fair Winds streak 5 previews 2 free helpers")

	# Case 2: Level 6 (Animal Rescue)
	preview.call("configure_for_level", 6)
	await tree.process_frame
	var data6: Dictionary = preview.call("get_preview_data")
	var mechs6: Array = data6.get("mechanics", [])
	var has_rescue := false
	for m in mechs6:
		if m is Dictionary and str((m as Dictionary).get("id", "")) == "rescue":
			has_rescue = true
	_chk(has_rescue, "L6 preview detects Animal Rescue mechanic")

	# Case 3: Level 9 (Mystery Capsule)
	preview.call("configure_for_level", 9)
	await tree.process_frame
	var data9: Dictionary = preview.call("get_preview_data")
	var mechs9: Array = data9.get("mechanics", [])
	var has_capsule := false
	for m in mechs9:
		if m is Dictionary and str((m as Dictionary).get("id", "")) == "capsule":
			has_capsule = true
	_chk(has_capsule, "L9 preview detects Mystery Capsule mechanic")

	# Case 4: Level 12 (Hard difficulty tier)
	preview.call("configure_for_level", 12)
	await tree.process_frame
	var data12: Dictionary = preview.call("get_preview_data")
	_chk(str(data12.get("tier", "")) == "hard", "L12 preview reports Hard tier")

	host.queue_free()
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
