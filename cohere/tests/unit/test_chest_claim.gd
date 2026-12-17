extends RefCounted

## Phase 5 unit test (AC-5.5): DifficultyService tier stub and one-time
## Voyage treasure chest claim persistence via VoyageProgressService + GameManager.

const DIFF_SVC_PATH := "res://ark/systems/progress/difficulty_service.gd"
const VOYAGE_SVC_PATH := "res://ark/systems/progress/voyage_progress_service.gd"
const SAVE_PATH := "user://test_chest_claim_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CHEST_CLAIM_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	_chk(ResourceLoader.exists(DIFF_SVC_PATH), "difficulty_service.gd exists")
	_chk(ResourceLoader.exists(VOYAGE_SVC_PATH), "voyage_progress_service.gd exists")
	if not ResourceLoader.exists(DIFF_SVC_PATH) or not ResourceLoader.exists(VOYAGE_SVC_PATH):
		return {"passed": _passed, "failed": _failed}

	var diff_cls := load(DIFF_SVC_PATH) as GDScript
	var v_cls := load(VOYAGE_SVC_PATH) as GDScript

	# Spec §6.6 tier formula check
	_chk(str(diff_cls.call("get_tier", 1)) == "easy", "Level 1 tier is easy")
	_chk(str(diff_cls.call("get_tier", 12)) == "hard", "Level 12 tier is hard")
	_chk(str(diff_cls.call("get_tier", 17)) == "hard", "Level 17 (p=7) tier is hard")
	_chk(str(diff_cls.call("get_tier", 20)) == "super_hard", "Level 20 (p=10) tier is super_hard")

	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	_chk(gm != null and sm != null, "GameManager and SaveManager autoloads available")
	if gm == null or sm == null:
		return {"passed": _passed, "failed": _failed}

	sm.set("save_path", SAVE_PATH)
	var st: Dictionary = SaveService.default_data(100000)
	st["coins"] = 500
	st["completed_levels"] = {"1": true}
	st["highest_unlocked_index"] = 14
	st["current_level_index"] = 14
	gm.set("state", st)
	gm.call("emit_all")

	# Chest at Level 15 cannot be claimed before Level 15 is completed
	var blocked_res: Variant = v_cls.call("claim_treasure", "treasure_L15", gm)
	_chk(blocked_res is Dictionary and not bool((blocked_res as Dictionary).get("ok", true)), "Uncompleted L15 chest cannot be claimed")
	_chk(int(gm.call("get_coins")) == 500, "Coins unchanged on blocked chest claim")

	# Complete Level 15 and Level 30 -> claim treasure_L15 (75 coins)
	st["completed_levels"]["15"] = true
	st["completed_levels"]["30"] = true
	gm.set("state", st)
	var res15: Variant = v_cls.call("claim_treasure", "treasure_L15", gm)
	_chk(res15 is Dictionary and bool((res15 as Dictionary).get("ok", false)), "Completed L15 chest claims cleanly")
	_chk(int(gm.call("get_coins")) == 575, "L15 chest grants exact 75 coins (got %d)" % int(gm.call("get_coins")))
	_chk(bool(gm.call("is_treasure_claimed", "treasure_L15")), "treasure_L15 marked claimed")

	# Second claim attempt is rejected and idempotent
	var dup15: Variant = v_cls.call("claim_treasure", "treasure_L15", gm)
	_chk(dup15 is Dictionary and not bool((dup15 as Dictionary).get("ok", true)), "Duplicate L15 chest claim rejected")
	_chk(int(gm.call("get_coins")) == 575, "Coins unchanged after duplicate chest claim")

	# Claim L30 chest (50 coins + 1 link booster)
	var prev_link := int(gm.call("get_booster_charges", "link"))
	var res30: Variant = v_cls.call("claim_treasure", "treasure_L30", gm)
	_chk(res30 is Dictionary and bool((res30 as Dictionary).get("ok", false)), "Completed L30 chest claims cleanly")
	_chk(int(gm.call("get_coins")) == 625, "L30 chest grants exact 50 coins")
	_chk(int(gm.call("get_booster_charges", "link")) == prev_link + 1, "L30 chest grants +1 link booster")

	# Verify persistence across disk reload
	var save_svc := SaveService.new()
	save_svc.save_path = SAVE_PATH
	var reloaded: Dictionary = save_svc.load_save("", 100005)
	var claimed_map: Dictionary = (reloaded.get("map_state", {}) as Dictionary).get("claimed_treasures", {})
	_chk(bool(claimed_map.get("treasure_L15", false)), "treasure_L15 claim persisted on disk")
	_chk(bool(claimed_map.get("treasure_L30", false)), "treasure_L30 claim persisted on disk")
	_chk(int(reloaded.get("coins", 0)) == 625, "Reloaded save keeps exact chest coin balance")

	for p in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
