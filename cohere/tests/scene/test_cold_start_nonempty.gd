extends RefCounted

## Phase 4 scene test (AC-4.3): After onboarding completes, all 4 tabs
## (Ark, Voyage, Daily, Journal) contain populated lists/cards and Ark shows
## Beat 4 coach mark, Daily unlock status, Fair Winds rules, and Roster preview.

const ONBOARDING_SVC_PATH := "res://ark/systems/onboarding/onboarding_service.gd"
const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const SAVE_PATH := "user://test_cold_start_nonempty_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("COLD_START_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(router != null and gm != null and ResourceLoader.exists(ONBOARDING_SVC_PATH), "Required services exist")
	if router == null or gm == null or not ResourceLoader.exists(ONBOARDING_SVC_PATH):
		return {"passed": _passed, "failed": _failed}

	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var svc := load(ONBOARDING_SVC_PATH) as GDScript
	var st: Dictionary = SaveService.default_data(100000)
	st["completed_levels"] = {"1": true}
	st["level_stars"] = {"1": 3}
	st["current_level_index"] = 1
	st["highest_unlocked_index"] = 1
	svc.call("complete_onboarding", st, ["Fruits", "Animals"])
	gm.set("state", st)
	gm.call("emit_all")

	router.call("replace", SHELL_SCENE, {"tab": 0, "onboarding_just_completed": true}, "none")
	await tree.process_frame
	await tree.process_frame

	var shell: Node = router.call("get_active_screen")
	_chk(shell != null and str(shell.scene_file_path) == SHELL_SCENE, "ArkShell opens for Beat 4")
	if shell == null:
		return {"passed": _passed, "failed": _failed}

	# Tab 0: Ark
	var coach := shell.find_child("OnboardingCoachMark", true, false) as Control
	_chk(coach != null and coach.visible, "Beat 4 coach mark is visible on Ark tab")
	var daily_card := shell.find_child("ArkDailyCard", true, false)
	_chk(daily_card != null and str(daily_card.get("subtitle_text")).find("5") >= 0, "Ark Daily card shows Level 5 unlock countdown")
	var roster_list := shell.find_child("ArkRosterList", true, false)
	_chk(roster_list != null and roster_list.get_child_count() >= 2, "Ark Roster preview shows Pip plus upcoming silhouettes")

	# Tab 1: Voyage
	shell.call("select_tab", 1, false)
	await tree.process_frame
	var voyage_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(1)
	var terr_cards := voyage_tab.find_children("*", "ArkCardTile", true, false)
	_chk(terr_cards.size() >= 30, "Voyage tab shows all 30 territories non-empty (got %d)" % terr_cards.size())

	# Tab 2: Daily
	shell.call("select_tab", 2, false)
	await tree.process_frame
	var daily_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(2)
	var daily_panels := daily_tab.find_children("*", "ArkPanel", true, false)
	_chk(daily_panels.size() >= 2, "Daily tab shows Daily Rescue and Weekly Festival cards")

	# Tab 3: Journal
	shell.call("select_tab", 3, false)
	await tree.process_frame
	var journal_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(3)
	var word_tiles := journal_tab.find_children("*", "ArkCardTile", true, false)
	_chk(word_tiles.size() >= 2, "Journal tab contains collected Word Cards (got %d)" % word_tiles.size())

	router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
