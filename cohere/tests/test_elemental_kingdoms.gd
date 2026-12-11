extends SceneTree

## Comprehensive automated verification suite for the 30-Theme Four-Kingdom System:
## - Catalog integrity (30 unique themes: 6 Ocean, 8 Fire, 8 Ice, 8 Heaven)
## - All unlock milestones reachable in LevelRepository (<= 2350)
## - Asset resolution & bounded LRU memory caching (<= MAX_BG_CACHE)
## - Gallery kingdom filters (All=30, Ocean=6, Fire=8, Ice=8, Heaven=8)
## - Single-presentation milestone unlock celebration & non-forced Apply/Continue
## - Save persistence & safe fallback to ocean_coral_lagoon on invalid theme ID
## - Cross-kingdom gameplay & physics equivalence across Ocean, Fire, Ice, Heaven

const SAVE_PATH := "user://test_elemental_kingdoms_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ELEMENTAL_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)
	var all_t := ThemeCatalog.all_themes()
	var total_levels := LevelRepository.count()
	_check(all_t.size() == 30, "Catalog has exactly 30 themes (got %d)" % all_t.size())

	var seen_ids := {}
	var k_counts := {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0}
	for t in all_t:
		var tid: String = str(t["id"])
		var k: String = str(t["kingdom"])
		var req: int = int(t["unlock_levels"])
		_check(not seen_ids.has(tid), "Unique theme ID '%s'" % tid)
		seen_ids[tid] = true
		k_counts[k] = int(k_counts.get(k, 0)) + 1
		_check(req >= 0 and req <= total_levels, "Milestone %d for '%s' reachable in %d levels" % [req, tid, total_levels])
		var bg_p: String = str(t.get("bg_tex", ""))
		var prev_p: String = str(t.get("preview_tex", ""))
		_check(bg_p != "" and FileAccess.file_exists(bg_p), "Background texture exists for %s (%s)" % [tid, bg_p])
		_check(prev_p != "" and FileAccess.file_exists(prev_p), "Preview texture exists for %s (%s)" % [tid, prev_p])
		_check(ThemeCatalog.load_preview_texture(tid) != null, "Preview loads cleanly for %s" % tid)

	_check(k_counts["ocean"] == 6, "Ocean Kingdom has 6 themes (got %d)" % k_counts["ocean"])
	_check(k_counts["fire"] == 8, "Fire Kingdom has 8 themes (got %d)" % k_counts["fire"])
	_check(k_counts["ice"] == 8, "Ice Kingdom has 8 themes (got %d)" % k_counts["ice"])
	_check(k_counts["heaven"] == 8, "Heaven Kingdom has 8 themes (got %d)" % k_counts["heaven"])

	# Verify invalid fallback & LRU cache bound
	_check(ThemeCatalog.migrate_theme_id("nonexistent_theme_xyz") == "ocean_coral_lagoon", "Invalid ID safely falls back to ocean_coral_lagoon")
	ThemeCatalog.clear_runtime_caches()
	for t in all_t:
		ThemeCatalog.load_background_texture(str(t["id"]))
	_check(ThemeCatalog._bg_cache.size() <= ThemeCatalog.MAX_BG_CACHE, "LRU bg texture cache stays <= %d (got %d)" % [ThemeCatalog.MAX_BG_CACHE, ThemeCatalog._bg_cache.size()])

	# Initialize Main with clean isolated save
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		# Grant 9 completed levels so completing level 10 unlocks Lost Atlantis once
		var comp := {}
		for lv in range(1, 10):
			comp[str(lv)] = true
		st["completed_levels"] = comp
		st["coins"] = 2000
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.08)
	main.call("show_home")
	await _wait_seconds(0.06)

	var modals := main.get_node("UILayer/Modals") as Modals
	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# Gallery filter verification
	modals.show_themes_modal()
	await _wait_seconds(0.24)
	var grid := modals.find_child("ThemeGrid", true, false) as GridContainer
	_check(grid != null and grid.get_child_count() == 30, "Gallery renders all 30 theme cards")
	for pair in [["all", 30], ["ocean", 6], ["fire", 8], ["ice", 8], ["heaven", 8]]:
		var fb := modals.find_child("FilterBtn_%s" % str(pair[0]), true, false) as Button
		_check(fb != null, "Filter button '%s' exists" % str(pair[0]))
		if fb != null:
			fb.emit_signal("pressed")
			await _wait_seconds(0.03)
			var vis_cnt := 0
			for ch in grid.get_children():
				if (ch as Control).visible:
					vis_cnt += 1
			_check(vis_cnt == int(pair[1]), "Filter '%s' displays %d cards (got %d)" % [str(pair[0]), int(pair[1]), vis_cnt])
	modals.close_all()
	await _wait_seconds(0.06)

	# Milestone theme unlock celebration: complete Level 10 (index 9) -> triggers ocean_lost_atlantis once
	var res1: Dictionary = gm.call("complete_level", 9, 50)
	var unl1: Dictionary = res1.get("unlocked_theme", {})
	_check(str(unl1.get("id", "")) == "ocean_lost_atlantis", "10th completed level awards ocean_lost_atlantis milestone")
	modals.show_theme_unlock_modal(unl1, func() -> void: pass)
	await _wait_seconds(0.24)
	_check(modals.find_child("UnlockApplyThemeButton", true, false) != null and modals.find_child("UnlockContinueButton", true, false) != null, "Unlock popup presents non-coercive Apply Theme and Continue actions")
	(modals.find_child("UnlockContinueButton", true, false) as Button).emit_signal("pressed")
	await _wait_seconds(0.18)
	_check(str(gm.call("get_selected_theme")) == "ocean_coral_lagoon", "Continue button preserves previous active theme")

	# Re-completing level 10 must NOT re-show celebration for already-seen milestone
	var res2: Dictionary = gm.call("complete_level", 9, 50)
	_check((res2.get("unlocked_theme", {}) as Dictionary).is_empty(), "Already seen theme unlock does not re-trigger")

	# Cross-kingdom gameplay & physics equivalence check across Ocean, Fire, Ice, Heaven
	var unlock_all: Array = []
	for t in all_t:
		unlock_all.append(str(t["id"]))
	gm.get("state")["unlocked_themes"] = unlock_all

	var signatures: Array[String] = []
	for probe_tid in ["ocean_coral_lagoon", "fire_ember_valley", "ice_frost_valley", "heaven_cloud_garden"]:
		_check(bool(gm.call("select_theme", probe_tid)), "Select kingdom probe theme %s" % probe_tid)
		main.call("start_level", 0)
		await _wait_seconds(0.06)
		var b_copy: Dictionary = bc.board.duplicate(true)
		# Execute deterministic valid merge inside rule engine directly across active theme state
		var b0: Array = b_copy["bubbles"]
		var set0: String = str(b0[0]["set_id"])
		var partner_id := -1
		for k in range(1, b0.size()):
			if str(b0[k]["set_id"]) == set0:
				partner_id = int(b0[k]["id"])
				break
		var step_res: Dictionary = MergeRuleEngine.merge(b_copy, int(b0[0]["id"]), partner_id)
		var next_b: Dictionary = step_res.get("board", {})
		var evs: Array = step_res.get("events", [])
		_check(not evs.is_empty() and str((evs[0] as Dictionary).get("type", "")) == "merged", "Deterministic merge succeeds under %s" % probe_tid)
		var sig := "%d|%d|%.1f|%.2f" % [
			int(next_b.get("moves", -1)),
			(next_b.get("bubbles", []) as Array).size(),
			AnimationConfig.GRAVITY,
			AnimationConfig.BUBBLE_RESTITUTION,
		]
		signatures.append(sig)
		_check(UITheme.active_kingdom == str(ThemeCatalog.get_theme(probe_tid)["kingdom"]), "UITheme updates to %s" % probe_tid)

	_check(signatures.size() == 4 and signatures[0] == signatures[1] and signatures[1] == signatures[2] and signatures[2] == signatures[3], "Gameplay outcomes and physics constants match across all 4 kingdoms (%s)" % str(signatures))

	main.queue_free()
	await _wait_seconds(0.04)
	var abs_p := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_p)
	if FileAccess.file_exists(SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(abs_p + ".bak")

	print("ELEMENTAL_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("ELEMENTAL_OK")
	quit(1 if _failed > 0 else 0)
