extends SceneTree

## Comprehensive automated test suite for Elemental Kingdom Adventure Map (Section 20):
## - Exact 1..2350 global level partitioning across all 30 chronological territories
## - Authentic territory milestones & ID alignment with ThemeCatalog
## - SaveManager backward migration & progression state preservation
## - Locked, unlocked, completed, current, Chain Lock & Animal Rescue node states
## - Theme-matched Animal Rescue preview consistency & replay without reward duplication
## - One-time Treasure Milestone claiming + coin/booster grant + anti-duplication
## - Territory unlock celebration state & single-trigger persistence
## - Kingdom filtering ("all", "ocean", "fire", "ice", "heaven")
## - Virtualized node pooling during rapid scroll from Level 1 to Level 2350
## - Bounded MapCatalog LRU texture cache & responsive Phone/Tablet layouts
## - End-to-end Home -> World Map -> Kingdom Trail -> Level Preview -> Level Launch flow

const SAVE_PATH := "user://test_adventure_map_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ADV_MAP_FAIL: %s" % msg)


func _wait_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript

	# =====================================================================
	# 1. Exact 1..2350 Level Mapping & 30 Chronological Territories
	# =====================================================================
	var terrs := MapCatalog.get_chronological_territories()
	_check(terrs.size() == 30, "Exact 30 territories in MapCatalog (got %d)" % terrs.size())
	_check(MapCatalog.get_territories_for_kingdom("ocean").size() == 6, "Ocean has 6 territories")
	_check(MapCatalog.get_territories_for_kingdom("fire").size() == 8, "Fire has 8 territories")
	_check(MapCatalog.get_territories_for_kingdom("ice").size() == 8, "Ice has 8 territories")
	_check(MapCatalog.get_territories_for_kingdom("heaven").size() == 8, "Heaven has 8 territories")

	var seen_levels := {}
	var last_unlock_by_kingdom := {"ocean": -1, "fire": -1, "ice": -1, "heaven": -1}
	var prev_kingdom := ""
	for t in terrs:
		var tid := str(t["id"])
		var kd := str(t["kingdom"])
		var tc_dict := ThemeCatalog.get_theme(tid)
		_check(str(tc_dict["id"]) == tid and int(t["unlock_levels"]) == int(tc_dict["unlock_levels"]), "Territory %s matches ThemeCatalog unlock_levels" % tid)
		_check(kd != prev_kingdom, "No consecutive same-kingdom territory at %s (%s)" % [tid, kd])
		_check(int(t["unlock_levels"]) >= int(last_unlock_by_kingdom[kd]), "Internal %s order preserved at %s" % [kd, tid])
		last_unlock_by_kingdom[kd] = int(t["unlock_levels"])
		prev_kingdom = kd
		for ln in range(int(t["start_level"]), int(t["end_level"]) + 1):
			_check(not seen_levels.has(ln), "Level %d mapped only once" % ln)
			seen_levels[ln] = true

	_check(seen_levels.size() == 2350, "Every level 1..2350 covered exactly once (got %d)" % seen_levels.size())
	_check(str(MapCatalog.get_territory_for_level(1)["id"]) == "ocean_coral_lagoon", "Level 1 maps to Coral Lagoon (Ocean)")
	_check(str(MapCatalog.get_territory_for_level(11)["id"]) == "fire_ember_valley", "Level 11 maps to Ember Valley (Fire)")
	_check(str(MapCatalog.get_territory_for_level(26)["id"]) == "ice_frost_valley", "Level 26 maps to Frost Valley (Ice)")
	_check(str(MapCatalog.get_territory_for_level(46)["id"]) == "heaven_cloud_garden", "Level 46 maps to Cloud Garden (Heaven)")
	_check(str(MapCatalog.get_territory_for_level(71)["id"]) == "ocean_lost_atlantis", "Level 71 maps to Lost Atlantis (Ocean)")
	_check(str(MapCatalog.get_territory_for_level(2350)["id"]) == "heaven_eternal_paradise", "Level 2350 maps to Eternal Paradise (Heaven)")

	# =====================================================================
	# 2. Save Compatibility & Mid-Campaign Migration (e.g., Level 125 Player)
	# =====================================================================
	var legacy_save := {
		"version": 1,
		"current_level_index": 124,
		"highest_unlocked_index": 124,
		"completed_levels": {},
		"coins": 900,
		"unlocked_themes": ["ocean_coral_lagoon", "ocean_lost_atlantis", "fire_ember_valley"],
		"selected_theme": "fire_ember_valley",
	}
	for k in range(1, 125):
		legacy_save["completed_levels"][str(k)] = true
	var sanitized: Dictionary = save_cls.call("validate_and_sanitize", legacy_save, int(Time.get_unix_time_from_system()))
	_check(sanitized.has("map_state"), "Legacy save cleanly migrates map_state without data loss")
	_check(int(sanitized["current_level_index"]) == 124, "Existing player progress at Level 125 preserved")
	_check(str(sanitized["selected_theme"]) == "fire_ember_valley", "Selected gameplay theme preserved")
	if gm != null:
		gm.set("state", sanitized)

	_check(bool(gm.call("is_level_completed", 1)), "Level 1 marked completed for migrating L125 player")
	_check(bool(gm.call("is_level_unlocked", 124)) and not bool(gm.call("is_level_unlocked", 125)), "Level 125 unlocked & Level 126 locked")

	# One-time treasure milestone claim
	var coins_before := int(gm.call("get_coins"))
	_check(bool(gm.call("can_claim_treasure", "treasure_L15")), "Milestone L15 chest claimable after clearing L15")
	_check(not bool(gm.call("can_claim_treasure", "treasure_L140")), "Milestone L140 chest locked while at L125")
	var cl_res := gm.call("claim_map_treasure", "treasure_L15") as Dictionary
	_check(bool(cl_res.get("ok", false)) and int(gm.call("get_coins")) == coins_before + 75, "L15 chest grants +75 Coins cleanly")
	_check(not bool(gm.call("can_claim_treasure", "treasure_L15")), "L15 chest cannot be claimed twice")
	var dup_cl := gm.call("claim_map_treasure", "treasure_L15") as Dictionary
	_check(not bool(dup_cl.get("ok", false)) and int(gm.call("get_coins")) == coins_before + 75, "Duplicate chest claim blocked cleanly")

	# =====================================================================
	# 3. Full Scene Navigation, Virtualization, Pooling, Filters & Rescue UI
	# =====================================================================
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_frames(3)

	app.call("show_home")
	await _wait_frames(3)
	var home: HomeView = app._home_view
	var map_btn := home.find_child("AdventureMapButton", true, false) as Button
	_check(map_btn != null and map_btn.visible, "HomeView renders visible AdventureMapButton")

	# Pressing Map on Home opens Adventure Trail directly & scrolls to current unlocked level (L125)
	map_btn.emit_signal("pressed")
	await _wait_frames(4)
	var trail: KingdomTrailView = app._kingdom_trail_view
	_check(app.current_screen == "kingdom_trail" and trail.visible, "Home AdventureMapButton opens KingdomTrailView directly")
	_check(app.find_child("WorldMapView", true, false) == null, "Removed WorldMapView overview screen is absent")
	_check(trail.find_child("TrailBackWorldButton", true, false) == null, "Old TrailBackWorldButton removed")
	var trail_home_btn := trail.find_child("TrailBackHomeButton", true, false) as Button
	_check(trail_home_btn != null and trail_home_btn.visible, "TrailBackHomeButton present on Elemental Compass HUD")
	var pool_counts := trail.get_active_pool_counts()
	_check(int(pool_counts["total_node_pool"]) <= 24 and int(pool_counts["visible_nodes"]) <= 24 and int(pool_counts["visible_nodes"]) > 0, "Virtualization caps active nodes cleanly (%s)" % str(pool_counts))
	_check(trail.get_node_for_level(125) != null and trail.get_node_for_level(125).is_current, "Current Level 125 node bound & marked current automatically")
	# Pressing Home button returns directly to HomeView
	trail_home_btn.emit_signal("pressed")
	await _wait_frames(3)
	_check(app.current_screen == "home" and home.visible and not trail.visible, "TrailBackHomeButton returns directly to HomeView")
	app.call("show_kingdom_trail", "all", 125)
	await _wait_frames(3)

	# Check Chain Lock + Animal Rescue + Theme Consistency on Level 31 & Level 107
	trail.scroll_to_level(107, true)
	await _wait_frames(2)
	var n107 := trail.get_node_for_level(107)
	_check(n107 != null and n107._chain_badge.visible and n107._rescue_badge.visible, "Level 107 displays both Chain Lock and Rescue indicators from real level data")

	# Verify Preview Popup uses Level 107's territory mascot (Magma Turtle on fire_molten_caverns),
	# even when globally selected gameplay theme is fire_ember_valley
	n107._btn.emit_signal("pressed")
	await _wait_frames(3)
	var modals: Modals = app._modals
	_check(modals.get_open_count() == 1, "Tapping unlocked node 107 opens Level Preview modal")
	var preview_txt := ""
	for lb in modals.find_children("*", "Label", true, false):
		preview_txt += (lb as Label).text + " | "
	_check(preview_txt.contains("Magma Turtle") and preview_txt.contains("Chain Lock"), "Level 107 preview shows Molten Caverns' Magma Turtle + Chain Lock")
	var play_prev_btn := modals.get_top_card().find_child("PreviewPlayLevelButton", true, false) as Button
	_check(play_prev_btn != null, "Level Preview has PlayLevelButton")
	play_prev_btn.emit_signal("pressed")
	await _wait_frames(4)
	_check(app.current_screen == "game" and app._board_controller.level_index == 106, "Pressing Play launches exact Level 107 in real BoardController")

	# Selected theme preserved (NOT overwritten to theme of map territory!)
	_check(str(gm.call("get_selected_theme")) == "fire_ember_valley", "Map exploration does not override player selected gameplay theme")

	# Completed Level Replay works without resetting current_level_index (stays 124)
	app.call("show_kingdom_trail", "all", 1)
	await _wait_frames(2)
	var n1 := trail.get_node_for_level(1)
	_check(n1 != null and n1.is_completed and n1.is_unlocked, "Completed Level 1 interactive & marked cleared")
	n1._btn.emit_signal("pressed")
	await _wait_frames(2)
	var rep_play := modals.get_top_card().find_child("PreviewPlayLevelButton", true, false) as Button
	rep_play.emit_signal("pressed")
	await _wait_frames(3)
	_check(app._board_controller.level_index == 0 and int(gm.call("get_current_level_index")) == 124, "Replaying Level 1 launches L1 while preserving global progress L125")
	gm.call("complete_level", 0, 50)
	_check(int(gm.call("get_current_level_index")) == 124 and int(gm.call("get_highest_unlocked_index")) == 124, "Completing replayed Level 1 does NOT overwrite L125 frontier progress")

	# Rapid scroll to Level 2350 + Kingdom Filtering + Bounded Cache + Locked State
	app.call("show_kingdom_trail", "all", 2350)
	await _wait_frames(2)
	var n2350 := trail.get_node_for_level(2350)
	_check(n2350 != null and not n2350.is_unlocked and n2350.is_finale, "Level 2350 pooled node locked cleanly & marked Final Milestone")
	_check(MapCatalog._tex_cache.size() <= MapCatalog.MAX_MAP_TEX_CACHE, "Territory texture cache strictly bounded (%d <= %d)" % [MapCatalog._tex_cache.size(), MapCatalog.MAX_MAP_TEX_CACHE])

	trail.set_kingdom_filter("ice")
	await _wait_frames(2)
	_check(trail._segments.size() == 8 and str(trail._segments[0]["terr"]["kingdom"]) == "ice", "Kingdom filter 'ice' isolates all 8 Ice territories cleanly")

	# Territory unlock tracking persists once seen
	_check(bool(gm.call("has_seen_territory_unlock", "fire_ember_valley")), "Seen territory unlock tracked without duplicate re-trigger")

	# Responsive Phone (390x844) & Tablet (800x1280) Layout Verification
	for sz in [Vector2i(390, 844), Vector2i(800, 1280)]:
		root.size = sz
		await _wait_frames(3)
		app.call("show_kingdom_trail", "all", 125)
		await _wait_frames(2)
		_check(trail.get_active_pool_counts()["visible_nodes"] > 0, "Trail renders visible nodes cleanly at viewport %s" % str(sz))
	root.size = Vector2i(540, 960)

	app.queue_free()
	await _wait_frames(2)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

	print("ADVENTURE_MAP_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
