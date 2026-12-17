extends RefCounted

## Phase 0 lint (AC-0.4): Verify export_presets.cfg excludes tests/*, tools/*, addons/gut/*.


func run_suite(_tree: SceneTree) -> Dictionary:
	var passed := 0
	var failed := 0
	var cfg := ConfigFile.new()
	var err := cfg.load("res://export_presets.cfg")
	if err != OK:
		push_error("EXPORT_PRESETS_LOAD_FAILED err=%d" % err)
		return {"passed": 0, "failed": 1}

	var preset_sections := PackedStringArray()
	for sec in cfg.get_sections():
		if not sec.ends_with(".options") and sec.begins_with("preset."):
			preset_sections.append(sec)

	if preset_sections.is_empty():
		push_error("EXPORT_PRESETS_EMPTY")
		return {"passed": 0, "failed": 1}

	for sec in preset_sections:
		var excl := str(cfg.get_value(sec, "exclude_filter", ""))
		var items := PackedStringArray()
		for tok in excl.split(",", false):
			items.append(tok.strip_edges())
		for req in ["tests/*", "tools/*", "addons/gut/*"]:
			if items.has(req):
				passed += 1
			else:
				push_error("EXPORT_MISSING_EXCLUDE sec=%s missing=%s got='%s'" % [sec, req, excl])
				failed += 1

	return {"passed": passed, "failed": failed}
