extends RefCounted

## Phase 4 unit test (AC-4.1): Onboarding completion state, Pip roster/companion grant,
## first Word Cards in Journal, idempotency, disk persistence, and returning-sheet eligibility.

const ONBOARDING_DATA_PATH := "res://ark/data/onboarding.json"
const ONBOARDING_SVC_PATH := "res://ark/systems/onboarding/onboarding_service.gd"
const SAVE_TEST_PATH := "user://test_onboarding_state_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ONBOARDING_STATE_FAIL: %s" % msg)


func run_suite(_tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	_chk(FileAccess.file_exists(ONBOARDING_DATA_PATH), "onboarding.json exists")
	_chk(ResourceLoader.exists(ONBOARDING_SVC_PATH), "onboarding_service.gd exists")
	if not FileAccess.file_exists(ONBOARDING_DATA_PATH) or not ResourceLoader.exists(ONBOARDING_SVC_PATH):
		return {"passed": _passed, "failed": _failed}

	var raw_json := FileAccess.get_file_as_string(ONBOARDING_DATA_PATH)
	var jp := JSON.new()
	_chk(jp.parse(raw_json) == OK and jp.data is Dictionary, "onboarding.json parses as Dictionary")
	if jp.data is Dictionary:
		var data: Dictionary = jp.data
		var tr_dict: Dictionary = data.get("translations", {})
		for loc in ["en", "de", "ja", "tr", "es", "fr", "pt", "ru", "ko"]:
			_chk(tr_dict.has(loc) and tr_dict[loc] is Dictionary and not (tr_dict[loc] as Dictionary).is_empty(), "onboarding.json has translations for %s" % loc)

	var svc := load(ONBOARDING_SVC_PATH) as GDScript
	var save_svc := SaveService.new()
	save_svc.save_path = SAVE_TEST_PATH

	var fresh: Dictionary = SaveService.default_data(100000)
	_chk(not bool(fresh.get("onboarding_done", true)), "Fresh save starts with onboarding_done = false")
	_chk((fresh.get("roster", []) as Array).is_empty(), "Fresh save starts with empty roster")
	_chk(str(fresh.get("companion", "")) == "", "Fresh save starts with empty companion")
	_chk(not bool(svc.call("should_show_returning_sheet", fresh)), "Fresh save does not show returning sheet")

	svc.call("complete_onboarding", fresh, ["Fruits", "Animals"])
	_chk(bool(fresh.get("onboarding_done", false)), "onboarding_done becomes true")
	_chk(bool(fresh.get("returning_sheet_seen", false)), "Fresh onboarding marks returning_sheet_seen = true")
	var roster: Array = fresh.get("roster", [])
	_chk(roster.has("mascot_ocean_octopus"), "Pip (mascot_ocean_octopus) added to roster")
	_chk(str(fresh.get("companion", "")) == "mascot_ocean_octopus", "Pip set as active Companion")
	var cards: Array = (fresh.get("journal", {}) as Dictionary).get("cards", [])
	_chk(cards.size() >= 2, "Journal contains at least 2 Word Cards after Level 1 onboarding")
	var disc: Array = fresh.get("discovered_categories", [])
	_chk(disc.has("Fruits") and disc.has("Animals"), "discovered_categories includes tutorial categories")

	# Idempotency check
	svc.call("complete_onboarding", fresh, ["Fruits", "Animals"])
	_chk((fresh.get("roster", []) as Array).size() == 1, "Repeat complete_onboarding does not duplicate Pip in roster")
	_chk(((fresh.get("journal", {}) as Dictionary).get("cards", []) as Array).size() == cards.size(), "Repeat complete_onboarding does not duplicate Journal cards")

	# Atomic disk persistence check
	var err: Error = save_svc.save_atomic(fresh)
	_chk(err == OK, "SaveService persists onboarding state atomically")
	var reloaded: Dictionary = save_svc.load_save("", 100010)
	_chk(bool(reloaded.get("onboarding_done", false)), "Reloaded save retains onboarding_done = true")
	_chk((reloaded.get("roster", []) as Array).has("mascot_ocean_octopus"), "Reloaded save retains Pip in roster")
	_chk(str(reloaded.get("companion", "")) == "mascot_ocean_octopus", "Reloaded save retains Pip as Companion")
	_chk(((reloaded.get("journal", {}) as Dictionary).get("cards", []) as Array).size() >= 2, "Reloaded save retains Journal Word Cards")

	# Returning sheet eligibility on migrated save
	var v1_mig := SaveService.validate_and_sanitize({
		"version": 1,
		"current_level_index": 5,
		"completed_levels": {"1": true, "2": true, "3": true, "4": true, "5": true},
		"coins": 500,
	}, 100000)
	_chk(bool(svc.call("should_show_returning_sheet", v1_mig)), "Migrated v1 save with progress is eligible for returning sheet")
	svc.call("mark_returning_sheet_seen", v1_mig)
	_chk(not bool(svc.call("should_show_returning_sheet", v1_mig)), "Returning sheet becomes ineligible after marking seen")

	for p in [SAVE_TEST_PATH, SAVE_TEST_PATH + ".bak", SAVE_TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	return {"passed": _passed, "failed": _failed}
