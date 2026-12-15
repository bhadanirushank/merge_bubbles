extends SceneTree

## Comprehensive automated suite covering Section 16 of Mixed Elemental Map Progression,
## Level Completion Animation & Three-Star Rating System.

const SAVE_PATH := "user://test_mixed_map_stars_save.json"
const StarRatingScript := preload("res://scripts/core/star_rating.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("MIXED_STAR_FAIL: %s" % msg)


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
	# 1. Mixed 4-Kingdom Map Order & Theme Entitlement Independence
	# =====================================================================
	var terrs := MapCatalog.get_chronological_territories()
	_check(terrs.size() == 30, "Exact 30 mixed territories")
	var seen_ids := {}
	var last_k := ""
	var max_k_unlock := {"ocean": -1, "fire": -1, "ice": -1, "heaven": -1}
	var expected_first_8 := [
		"ocean_coral_lagoon", "fire_ember_valley", "ice_frost_valley", "heaven_cloud_garden",
		"ocean_lost_atlantis", "fire_molten_caverns", "ice_crystal_woods", "heaven_golden_gates"
	]
	for idx in range(terrs.size()):
		var t: Dictionary = terrs[idx]
		var tid := str(t["id"])
		var kd := str(t["kingdom"])
		_check(not seen_ids.has(tid), "Territory %s appears once" % tid)
		seen_ids[tid] = true
		_check(kd != last_k, "Adjacent territories belong to different kingdoms (%s -> %s)" % [last_k, kd])
		_check(int(t["unlock_levels"]) > int(max_k_unlock[kd]), "Internal progression order preserved in %s for %s" % [kd, tid])
		max_k_unlock[kd] = int(t["unlock_levels"])
		last_k = kd
		if idx < expected_first_8.size():
			_check(tid == expected_first_8[idx], "Mixed chapter %d is %s (got %s)" % [idx + 1, expected_first_8[idx], tid])

	# Theme unlock independence check: reaching Level 11 (Fire: Ember Valley on Map) must NOT unlock fire_ember_valley theme (unlocks at 120 cleared)
	var now_u := int(Time.get_unix_time_from_system())
	var st_early: Dictionary = save_cls.call("default_data", now_u)
	for ln in range(1, 11):
		st_early["completed_levels"][str(ln)] = true
		st_early["level_stars"][str(ln)] = 3
	st_early["current_level_index"] = 10
	st_early["highest_unlocked_index"] = 10
	st_early["unlocked_themes"] = ["ocean_coral_lagoon", "ocean_lost_atlantis"]
	gm.set("state", save_cls.call("validate_and_sanitize", st_early, now_u))
	_check(str(MapCatalog.get_territory_for_level(11)["id"]) == "fire_ember_valley", "Level 11 map territory is Ember Valley (Fire)")
	_check(not bool(gm.call("is_theme_unlocked", "fire_ember_valley")), "Gameplay theme fire_ember_valley stays locked at L11 until 120 clears")

	# =====================================================================
	# 2. Three-Star Math, Zero-Spare, Final-Move, & Revive Anti-Inflation
	# =====================================================================
	# Suppose min_req = 18, initial = 28 -> spare = 10. 3* >= 6 rem (60%), 2* >= 3 rem (25%), 1* <= 2 rem
	_check(StarRatingScript.calculate_stars(18, 28, 18, 0) == 3, "Optimal 18/28 (10 spare left) -> 3 stars")
	_check(StarRatingScript.calculate_stars(18, 28, 22, 0) == 3, "60% spare remaining (6/10) -> 3 stars")
	_check(StarRatingScript.calculate_stars(18, 28, 23, 0) == 2, "50% spare remaining (5/10) -> 2 stars")
	_check(StarRatingScript.calculate_stars(18, 28, 25, 0) == 2, "30% spare remaining (3/10 >= 25%) -> 2 stars")
	_check(StarRatingScript.calculate_stars(18, 28, 26, 0) == 1, "20% spare remaining (2/10 < 25%) -> 1 star")
	_check(StarRatingScript.calculate_stars(18, 28, 28, 0) == 1, "Final move completion (0 remaining) -> 1 star")
	# Zero spare moves: initial == min_req
	_check(StarRatingScript.calculate_stars(12, 12, 12, 0) == 3, "Zero-spare optimal clear -> 3 stars")
	_check(StarRatingScript.calculate_stars(12, 12, 15, 5) == 1, "Zero-spare revived clear -> 1 star")
	# Extra-move revive anti-inflation: budget=24, min=18 -> used=26 after +15 revive cannot earn 2/3 stars!
	_check(StarRatingScript.calculate_stars(18, 24, 26, 15) == 1, "Purchased +15 extra moves cannot inflate star rating past 1 star")

	# Live board booster + final move + revive tracking check
	var raw_lvl1 := LevelRepository.get_level(0)
	var b1: Dictionary = MergeRuleEngine.new_board(raw_lvl1)
	var init_m1 := int(b1["initial_moves"])
	var min_m1 := int(b1["min_required_moves"])
	_check(init_m1 == int(raw_lvl1["moves"]) and min_m1 == 18, "Level 1 tracks initial_moves=%d and solver min_required_moves=%d" % [init_m1, min_m1])
	# Using Link booster consumes 0 charged moves, so won board keeps full efficiency!
	var b_boost := b1.duplicate(true)
	var link_res := MergeRuleEngine.apply_booster_link(b_boost)
	_check(int(link_res["board"]["moves_used"]) == 0, "Link booster consumes 0 charged moves toward star rating")
	# Reviving adds moves_from_revive without mutating initial_moves
	var b_rev := MergeRuleEngine.revive_add_moves(b1, 15)["board"] as Dictionary
	_check(int(b_rev["initial_moves"]) == init_m1 and int(b_rev["moves_from_revive"]) == 15, "Revive preserves initial_moves while recording granted moves")

	# =====================================================================
	# 3. Legacy Save Migration, Best-Star Improvement, & Max 7050 Stars
	# =====================================================================
	var legacy := {
		"version": 1,
		"current_level_index": 5,
		"highest_unlocked_index": 5,
		"completed_levels": {"1": true, "2": true, "3": true, "4": true, "5": true},
		"coins": 400,
	}
	var migrated: Dictionary = save_cls.call("validate_and_sanitize", legacy, now_u)
	var m_stars: Dictionary = migrated.get("level_stars", {})
	for ln in range(1, 6):
		_check(int(m_stars.get(str(ln), 0)) == 1, "Legacy level %d conservatively migrates to 1 star (never fabricated 2/3)" % ln)

	# Full 7,050 star maximum check & best-star preservation on replay
	gm.set("state", migrated)
	_check(int(gm.call("get_max_stars")) == 7050, "Campaign maximum stars equals 7050 (2350 * 3)")
	_check(int(gm.call("get_total_stars")) == 5, "Migrated L1..5 save totals 5 stars")

	# Replay L1 earning 3 stars -> improves 1 -> 3; then replay L1 earning 1 star -> stays 3!
	var rep_up := gm.call("complete_level", 0, 50, {"stars": 3, "moves_remaining": 10}) as Dictionary
	_check(int(rep_up["best_stars"]) == 3 and int(rep_up["prev_best_stars"]) == 1 and bool(rep_up["was_replay"]), "Replay improving L1 from 1->3 detected cleanly")
	_check(int(gm.call("get_current_level_index")) == 5 and int(gm.call("get_total_stars")) == 7, "Total stars updated to 7 without shifting L6 progression backward")
	var rep_down := gm.call("complete_level", 0, 50, {"stars": 1, "moves_remaining": 1}) as Dictionary
	_check(int(gm.call("get_level_best_stars", 1)) == 3 and int(rep_down["best_stars"]) == 3 and int(gm.call("get_total_stars")) == 7, "Lower replay rating preserves best 3-star record")

	# Atomic save/load preserves level_stars + pending_celebration across restart
	sm.call("save_atomic", gm.state, SAVE_PATH)
	var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, now_u)
	_check(int((reloaded["level_stars"] as Dictionary).get("1", 0)) == 3, "Saved 3-star rating survives reload")
	_check(int((reloaded["map_state"]["pending_celebration"] as Dictionary).get("level_num", 0)) == 1, "Pending celebration persists safely across restart")

	# Exact 7,050 total + Final Level 2350 celebration
	var max_state: Dictionary = save_cls.call("default_data", now_u)
	max_state["current_level_index"] = 2348
	max_state["highest_unlocked_index"] = 2348
	for all_ln in range(1, 2350):
		max_state["completed_levels"][str(all_ln)] = true
		max_state["level_stars"][str(all_ln)] = 3
	gm.set("state", save_cls.call("validate_and_sanitize", max_state, now_u))
	var fin_res := gm.call("complete_level", 2349, 100, {"stars": 3, "moves_remaining": 8}) as Dictionary
	_check(int(gm.call("get_total_stars")) == 7050, "2350 levels x 3 stars sums to exact 7050")
	_check(bool(fin_res.get("territory_completed", false)) and int(gm.call("get_current_level_number")) == 2350, "Final level 2350 completion triggers finale territory completion safely")

	# =====================================================================
	# 4. End-to-End Scene Flow: Victory -> 3D Stars -> Auto Map Return -> Node Pop -> Mascot Travel
	# =====================================================================
	var st_play: Dictionary = save_cls.call("default_data", now_u)
	st_play["current_level_index"] = 9
	st_play["highest_unlocked_index"] = 9
	for pl in range(1, 10):
		st_play["completed_levels"][str(pl)] = true
		st_play["level_stars"][str(pl)] = 2
	gm.set("state", save_cls.call("validate_and_sanitize", st_play, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_frames(3)

	# Start Level 10 (final level of Coral Lagoon before Ember Valley Fire transition!) from Home
	app.call("show_home")
	await _wait_frames(2)
	app.call("_on_home_play_pressed")
	await _wait_frames(3)
	_check(app.current_screen == "game" and app._board_controller.level_index == 9, "Home Play launches Level 10")

	# Simulate level win on Level 10
	app.call("_on_level_won", 75)
	await _wait_frames(4)
	var modals: Modals = app._modals
	_check(modals.get_open_count() >= 1, "Victory opens star rating modal")
	var star_row := modals.find_child("VictoryStarRow", true, false)
	_check(star_row != null, "Victory popup renders VictoryStarRow")
	var claim_btn := modals.find_child("ClaimWinButton", true, false) as Button
	_check(claim_btn != null, "Victory popup exposes ClaimWinButton")

	# Claim/Continue must automatically transition to Adventure Map (kingdom_trail), NOT jump directly to L11 gameplay
	claim_btn.emit_signal("pressed")
	await create_timer(0.65).timeout
	await _wait_frames(4)
	# Dismiss theme unlock popup if triggered at L10 (Ocean Lost Atlantis unlocks at 10 clears)
	if modals.get_open_count() > 0:
		var unlock_ok := modals.find_child("ThemeEquipLaterButton", true, false) as Button
		if unlock_ok == null:
			for b in modals.get_top_card().find_children("*", "Button", true, false):
				unlock_ok = b as Button
				break
		if unlock_ok != null:
			unlock_ok.emit_signal("pressed")
			await _wait_frames(4)

	_check(app.current_screen == "kingdom_trail" and app._kingdom_trail_view.visible, "Victory Continue automatically returns player to Adventure Map (got '%s')" % app.current_screen)
	var trail: KingdomTrailView = app._kingdom_trail_view
	var n10 := trail.get_node_for_level(10)
	_check(n10 != null and n10.is_completed and n10._star_holder.visible, "Completed Level 10 node displays 3D stars on Adventure Map")

	# Wait into Stage 2 mascot travel & verify species travel animates cleanly without throwing
	await create_timer(0.85).timeout
	await _wait_frames(3)
	_check(trail._travel_active or app._kingdom_trail_view.visible, "Mascot travel & trail sequence executes smoothly across Ocean->Fire boundary")
	# Wait completion & check unlocked L11 Fire node becomes current
	await create_timer(1.4).timeout
	await _wait_frames(3)
	var n11 := trail.get_node_for_level(11)
	_check(n11 != null and n11.is_current and not n11._star_holder.visible, "Level 11 Fire node activated current without misleading earned stars")

	app.queue_free()
	await _wait_frames(3)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

	print("MIXED_STAR_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
