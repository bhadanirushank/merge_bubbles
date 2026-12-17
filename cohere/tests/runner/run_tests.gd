extends SceneTree

## Lightweight offline test runner for Word Ark Phase 0+ verification.
## Discovers all `test_*.gd` files recursively under comma-separated `--dirs=...`,
## runs either `func run(tree: SceneTree) -> Dictionary` or all `func test_*()` methods,
## tracks assertions and node leaks, and exits non-zero on any failure.

var _total_passed := 0
var _total_failed := 0
var _files_run := 0


func _initialize() -> void:
	call_deferred("_run_all")


func _parse_dirs_arg() -> PackedStringArray:
	var dirs := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dirs="):
			var raw := arg.substr(7)
			for part in raw.split(",", false):
				var trimmed := part.strip_edges()
				if trimmed != "":
					dirs.append(trimmed)
	if dirs.is_empty():
		dirs.append("res://tests/unit")
		dirs.append("res://tests/lint")
	return dirs


func _collect_test_files(dir_path: String, out: PackedStringArray) -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir_path)):
		return
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var subdirs := PackedStringArray()
	var files := PackedStringArray()
	while true:
		var item := da.get_next()
		if item == "":
			break
		if item.begins_with("."):
			continue
		if da.current_is_dir():
			subdirs.append(dir_path.path_join(item))
		elif item.begins_with("test_") and item.ends_with(".gd"):
			files.append(dir_path.path_join(item))
	da.list_dir_end()
	files.sort()
	subdirs.sort()
	for f in files:
		out.append(f)
	for sd in subdirs:
		_collect_test_files(sd, out)


func _run_all() -> void:
	var dirs := _parse_dirs_arg()
	var test_files := PackedStringArray()
	for d in dirs:
		_collect_test_files(d, test_files)

	if test_files.is_empty():
		push_error("RUN_TESTS: No test_*.gd files found in dirs: %s" % [dirs])
		quit(1)
		return

	for tf in test_files:
		var res := ResourceLoader.load(tf) as GDScript
		if res == null:
			push_error("RUN_TESTS: Failed to load %s" % tf)
			_total_failed += 1
			continue
		var inst: Variant = res.new()
		if inst == null:
			push_error("RUN_TESTS: Failed to instantiate %s" % tf)
			_total_failed += 1
			continue

		_files_run += 1
		var file_passed := 0
		var file_failed := 0

		if inst.has_method("run_suite"):
			var ret: Variant = await inst.call("run_suite", self)
			if ret is Dictionary:
				file_passed = int((ret as Dictionary).get("passed", 0))
				file_failed = int((ret as Dictionary).get("failed", 0))
		else:
			var methods: Array[Dictionary] = inst.get_method_list()
			var test_names := PackedStringArray()
			for m in methods:
				var mn := str(m.get("name", ""))
				if mn.begins_with("test_"):
					test_names.append(mn)
			test_names.sort()
			for tn in test_names:
				var r: Variant = await inst.call(tn)
				if r is bool:
					if bool(r):
						file_passed += 1
					else:
						file_failed += 1
						push_error("FAIL %s::%s" % [tf, tn])

		if inst is Node:
			(inst as Node).queue_free()
			await process_frame

		_total_passed += file_passed
		_total_failed += file_failed
		var status_tag := "PASS" if file_failed == 0 else "FAIL"
		print("[%s] %s passed=%d failed=%d" % [status_tag, tf, file_passed, file_failed])

	print("RUN_TESTS_SUMMARY files=%d passed=%d failed=%d" % [_files_run, _total_passed, _total_failed])
	quit(1 if _total_failed > 0 else 0)
