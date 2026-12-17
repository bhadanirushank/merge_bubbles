extends RefCounted

## Phase 1 lint (AC-1.1): Verify zero forbidden branding, competitor names,
## old logo assets, or ad/IAP/purchase symbols exist in exported paths.

const FORBIDDEN_EXACT := [
	"Merge Bubbles",
	"MERGE BUBBLES",
	"COH-",
	"logo_merge_bubbles",
	"GADApplicationIdentifier",
	"GoogleMobileAds",
	"AdMob",
	"StoreKit",
	"SKProduct",
	"SKPayment",
	"RevenueCat",
	"InAppStore",
	"in_app_store",
	"watch ad",
	"Watch Ad",
	"Watch ad",
]

const FORBIDDEN_NOCASE := [
	"cohere",
	"admob",
]

const SCAN_EXTS := ["gd", "tscn", "tres", "cfg", "godot", "json", "csv", "translation", "po", "plist", "gdip"]
const EXCLUDE_DIRS := [".git", "docs", "tests", "tools", "addons", ".godot", ".import", ".verify", "build"]


func _collect_files(dir_path: String, out: PackedStringArray) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	while true:
		var item := da.get_next()
		if item == "":
			break
		if item == "." or item == "..":
			continue
		var full := dir_path.path_join(item) if dir_path != "res://" else "res://" + item
		if da.current_is_dir():
			if EXCLUDE_DIRS.has(item):
				continue
			_collect_files(full, out)
		else:
			var ext := item.get_extension().to_lower()
			if SCAN_EXTS.has(ext):
				out.append(full)
	da.list_dir_end()


func run_suite(_tree: SceneTree) -> Dictionary:
	var passed := 0
	var failed := 0

	# 1. BrandConfig must exist with Word Ark identity
	if ResourceLoader.exists("res://ark/config/brand_config.gd"):
		var bc := load("res://ark/config/brand_config.gd") as GDScript
		if bc != null:
			var ok_name := str(bc.get("GAME_NAME")) == "Word Ark"
			var ok_store := str(bc.get("STORE_NAME")) == "Word Ark: Animal Rescue"
			var ok_prefix := str(bc.get("PLAYER_ID_PREFIX")) == "WA-"
			var ok_todos := bc.get("TODO_FROM_JJ_PRIVACY_URL") != null \
				and bc.get("TODO_FROM_JJ_TERMS_URL") != null \
				and bc.get("TODO_FROM_JJ_SUPPORT_URL") != null \
				and bc.get("TODO_FROM_JJ_SUPPORT_EMAIL") != null \
				and bc.get("TODO_FROM_JJ_TRADEMARK_CHECKED") != null
			if ok_name and ok_store and ok_prefix and ok_todos:
				passed += 1
			else:
				push_error("BRAND_CONFIG_INVALID")
				failed += 1
		else:
			push_error("BRAND_CONFIG_LOAD_FAILED")
			failed += 1
	else:
		push_error("BRAND_CONFIG_MISSING")
		failed += 1

	# 2. Old loading logo asset must be removed
	if not FileAccess.file_exists("res://assets/textures/logo_merge_bubbles.png"):
		passed += 1
	else:
		push_error("OLD_LOGO_ASSET_STILL_EXISTS")
		failed += 1

	# 3. project.godot must use Word Ark display name
	var proj_txt := FileAccess.get_file_as_string("res://project.godot")
	if proj_txt.find("config/name=\"Word Ark\"") >= 0:
		passed += 1
	else:
		push_error("PROJECT_GODOT_NAME_NOT_WORD_ARK")
		failed += 1

	# 4. export_presets.cfg must have Word Ark iOS preset with min iOS 15.6
	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") == OK:
		var found_ios := false
		for sec in cfg.get_sections():
			if not sec.ends_with(".options") and sec.begins_with("preset."):
				if str(cfg.get_value(sec, "platform", "")) == "iOS":
					found_ios = true
					var opt_sec := sec + ".options"
					var dname := str(cfg.get_value(opt_sec, "application/display_name", ""))
					var min_ios := str(cfg.get_value(opt_sec, "application/min_ios_version", ""))
					if dname == "Word Ark" and min_ios == "15.6":
						passed += 1
					else:
						push_error("IOS_PRESET_INVALID dname='%s' min_ios='%s'" % [dname, min_ios])
						failed += 1
		if not found_ios:
			push_error("IOS_EXPORT_PRESET_MISSING")
			failed += 1
	else:
		push_error("EXPORT_PRESETS_CFG_LOAD_FAILED")
		failed += 1

	# 5. Scan all exported project text files for forbidden strings/symbols
	var files := PackedStringArray()
	_collect_files("res://", files)
	var hits: Array[String] = []
	for path in files:
		var content := FileAccess.get_file_as_string(path)
		var matched := ""
		for pat in FORBIDDEN_EXACT:
			if content.find(pat) >= 0:
				matched = pat
				break
		if matched == "":
			for pat in FORBIDDEN_NOCASE:
				if content.findn(pat) >= 0:
					matched = pat
					break
		if matched != "":
			hits.append("%s -> %s" % [path, matched])
	if hits.is_empty():
		passed += 1
	else:
		for h in hits:
			push_error("FORBIDDEN_SYMBOL_FOUND: %s" % h)
		failed += 1

	return {"passed": passed, "failed": failed}
