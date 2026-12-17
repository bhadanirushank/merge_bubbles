extends RefCounted

## Phase 3 scene test (AC-3.1): Verify splash -> loader -> onboarding entry (fresh save)
## and splash -> loader -> Ark tab (migrated save).

const SPLASH_SCENE := "res://ark/ui/screens/splash/ark_splash.tscn"
const LOADER_SCENE := "res://ark/ui/screens/loader/ark_loader.tscn"
const ONBOARDING_SCENE := "res://ark/ui/screens/shell/onboarding_entry.tscn"
const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("BOOT_FLOW_FAIL: %s" % msg)


func _wait_for_screen(tree: SceneTree, router: Node, target_path: String, timeout_sec: float = 3.0) -> Dictionary:
	var saw_loader := false
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < timeout_sec:
		var scr: Node = router.call("get_active_screen")
		if scr != null:
			var sp := str(scr.scene_file_path)
			if sp == LOADER_SCENE:
				saw_loader = true
			if sp == target_path:
				return {"found": true, "screen": scr, "saw_loader": saw_loader}
		await tree.process_frame
		t += dt
	return {"found": false, "screen": router.call("get_active_screen"), "saw_loader": saw_loader}


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	var router := tree.root.get_node_or_null("/root/SceneRouter")
	_chk(router != null, "SceneRouter autoload is registered")
	if router == null:
		return {"passed": _passed, "failed": _failed}

	for path in [SPLASH_SCENE, LOADER_SCENE, ONBOARDING_SCENE, SHELL_SCENE]:
		_chk(ResourceLoader.exists(path), "Boot scene exists: %s" % path)
		if not ResourceLoader.exists(path):
			return {"passed": _passed, "failed": _failed}

	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	var test_save := "user://test_boot_flow_save.json"
	if sm != null:
		sm.set("save_path", test_save)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript

	# Case 1: Fresh save (onboarding_done = false) -> splash -> loader -> onboarding_entry
	var fresh_state: Dictionary = save_cls.call("default_data", 100000)
	fresh_state["onboarding_done"] = false
	if gm != null:
		gm.set("state", fresh_state)
		gm.call("emit_all")

	router.call("replace", SPLASH_SCENE, {}, "none")
	await tree.process_frame
	var active_fresh: Node = router.call("get_active_screen")
	_chk(active_fresh != null and str(active_fresh.scene_file_path) == SPLASH_SCENE, "Boot starts on ArkSplash")

	var res_fresh := await _wait_for_screen(tree, router, ONBOARDING_SCENE, 3.2)
	_chk(bool(res_fresh["saw_loader"]), "Fresh boot passes through ArkLoader")
	_chk(bool(res_fresh["found"]), "Fresh boot reaches OnboardingEntry")

	# Case 2: Migrated save (onboarding_done = true) -> splash -> loader -> ArkShell (Ark tab)
	var mig_state: Dictionary = save_cls.call("default_data", 100000)
	mig_state["onboarding_done"] = true
	mig_state["current_level_index"] = 5
	if gm != null:
		gm.set("state", mig_state)
		gm.call("emit_all")

	router.call("replace", SPLASH_SCENE, {}, "none")
	await tree.process_frame
	var res_mig := await _wait_for_screen(tree, router, SHELL_SCENE, 3.2)
	_chk(bool(res_mig["saw_loader"]), "Migrated boot passes through ArkLoader")
	_chk(bool(res_mig["found"]), "Migrated boot reaches ArkShell")
	var shell: Node = res_mig["screen"]
	if shell != null and shell.has_method("get_active_tab_index"):
		_chk(int(shell.call("get_active_tab_index")) == 0, "Migrated boot lands on Ark tab (0)")
	else:
		_chk(false, "ArkShell exposes get_active_tab_index()")

	if router.has_method("reset_router"):
		router.call("reset_router")
	await tree.process_frame
	await tree.process_frame
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))

	return {"passed": _passed, "failed": _failed}
