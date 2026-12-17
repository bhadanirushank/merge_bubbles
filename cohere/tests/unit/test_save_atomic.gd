extends RefCounted

## Phase 1 unit tests (AC-1.3): Verify SaveService atomic writes (.tmp -> rename),
## rolling backup (.bak), interrupted write resilience, and corruption fallback.

const SAVE_SVC_PATH := "res://ark/core/save/save_service.gd"
const TEST_PATH := "user://test_phase1_atomic_save.json"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SAVE_ATOMIC_FAIL: %s" % msg)


func _cleanup() -> void:
	for p in [TEST_PATH, TEST_PATH + ".bak", TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func run_suite(_tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0
	_cleanup()

	if not ResourceLoader.exists(SAVE_SVC_PATH):
		_chk(false, "SaveService exists at %s" % SAVE_SVC_PATH)
		return {"passed": _passed, "failed": _failed}

	var svc_cls := load(SAVE_SVC_PATH) as GDScript
	if svc_cls == null:
		_chk(false, "SaveService loads cleanly")
		return {"passed": _passed, "failed": _failed}

	var svc: Node = svc_cls.new()

	# 1. First atomic save
	var d1: Dictionary = svc_cls.call("default_data", 1000)
	d1["coins"] = 1111
	d1["current_level_index"] = 3
	_chk(svc.call("save_atomic", d1, TEST_PATH) == OK, "First atomic save returns OK")
	_chk(FileAccess.file_exists(TEST_PATH), "Primary save exists after first write")
	_chk(not FileAccess.file_exists(TEST_PATH + ".tmp"), "No leftover .tmp file after atomic rename")

	# 2. Second atomic save rotates first to .bak
	var d2: Dictionary = d1.duplicate(true)
	d2["coins"] = 2222
	_chk(svc.call("save_atomic", d2, TEST_PATH) == OK, "Second atomic save returns OK")
	_chk(FileAccess.file_exists(TEST_PATH + ".bak"), "Rolling backup .bak exists after second save")

	var loaded_ok: Dictionary = svc.call("load_save", TEST_PATH, 1000)
	_chk(int(loaded_ok.get("coins", 0)) == 2222, "Normal load reads primary (2222)")

	# 3. Leftover corrupt .tmp simulates interrupted mid-write before rename
	var ftmp := FileAccess.open(TEST_PATH + ".tmp", FileAccess.WRITE)
	ftmp.store_string("{\"version\": 2, \"coins\": ")
	ftmp.close()
	var after_tmp: Dictionary = svc.call("load_save", TEST_PATH, 1000)
	_chk(int(after_tmp.get("coins", 0)) == 2222, "Interrupted .tmp does not corrupt primary (2222)")

	# 4. Corrupted primary must fall back to .bak (1111)
	var fbad := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	fbad.store_string("{\"version\": 2, \"coins\": ")
	fbad.close()
	var recovered: Dictionary = svc.call("load_save", TEST_PATH, 1000)
	_chk(int(recovered.get("coins", 0)) == 1111, "Corrupt primary falls back cleanly to .bak (1111)")
	_chk(int(recovered.get("current_level_index", 0)) == 3, "Backup preserves current_level_index=3")

	# 5. Both primary & backup corrupt -> graceful default_data without crash
	var fbak := FileAccess.open(TEST_PATH + ".bak", FileAccess.WRITE)
	fbak.store_string("not json")
	fbak.close()
	var fallback: Dictionary = svc.call("load_save", TEST_PATH, 1000)
	_chk(int(fallback.get("version", 0)) == 2, "Total corruption falls back safely to v2 default_data")
	_chk(int(fallback.get("coins", 0)) == 1500, "Total corruption default coins == 1500")

	svc.free()
	_cleanup()
	return {"passed": _passed, "failed": _failed}
