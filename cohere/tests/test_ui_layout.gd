extends SceneTree

## Verifies responsive layout invariants, zero clipping, HUD/play-area separation,
## non-overlapping controls, and modal focus ownership across target aspect ratios.


func _initialize() -> void:
	call_deferred("_run")


func _assert_true(cond: bool, msg: String, fails: Array[String]) -> void:
	if not cond:
		fails.append(msg)


func _rects_overlap(a: Rect2, b: Rect2) -> bool:
	return a.grow(-2.0).intersects(b.grow(-2.0))


func _inside(r: Rect2, vp_size: Vector2) -> bool:
	return r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= vp_size.x + 1.0 and r.end.y <= vp_size.y + 1.0


func _run() -> void:
	var fails: Array[String] = []
	var viewports := [
		Vector2i(360, 640),
		Vector2i(390, 844),
		Vector2i(540, 960),
		Vector2i(540, 1200),
		Vector2i(720, 960),
		Vector2i(860, 1920),
		Vector2i(1080, 2400),
		Vector2i(1220, 2712),
	]

	var passed := 0
	for vp_size in viewports:
		var sv := SubViewport.new()
		sv.size = vp_size
		sv.disable_3d = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)

		var home := HomeView.new()
		sv.add_child(home)
		for _i in 3:
			await process_frame

		var sz := Vector2(vp_size)
		var h_hearts := (home.find_child("HeartsPillButton", true, false) as Control).get_global_rect()
		var h_coins := (home.find_child("CoinsPillButton", true, false) as Control).get_global_rect()
		var h_gear := (home.find_child("HomeSettingsButton", true, false) as Control).get_global_rect()
		var h_gal := (home.find_child("GalleryButton", true, false) as Control).get_global_rect()
		var h_map := (home.find_child("AdventureMapButton", true, false) as Control).get_global_rect()
		var h_play := (home.find_child("PlayLevelButton", true, false) as Control).get_global_rect()

		_assert_true(home.find_child("ProfileButton", true, false) == null and home.find_child("LeaderboardButton", true, false) == null, "%s Home removes ProfileButton/LeaderboardButton" % str(vp_size), fails)
		_assert_true(_inside(h_hearts, sz) and _inside(h_coins, sz) and _inside(h_gear, sz), "%s Home top bar out of bounds" % str(vp_size), fails)
		_assert_true(_inside(h_gal, sz) and _inside(h_map, sz) and _inside(h_play, sz), "%s Home bottom bar out of bounds" % str(vp_size), fails)
		_assert_true(not _rects_overlap(h_hearts, h_coins) and not _rects_overlap(h_coins, h_gear), "%s Home top buttons overlap" % str(vp_size), fails)
		_assert_true(not _rects_overlap(h_gal, h_play) and not _rects_overlap(h_map, h_play) and not _rects_overlap(h_gal, h_map), "%s Home bottom buttons overlap" % str(vp_size), fails)

		home.visible = false
		var hud := GameHUD.new()
		sv.add_child(hud)
		for _i in 3:
			await process_frame

		var play_rect := hud.get_board_play_rect()
		_assert_true(play_rect.size.x >= 320.0 and play_rect.size.y >= 260.0, "%s Play rect too small: %s" % [str(vp_size), str(play_rect)], fails)
		var g_coins := (hud.find_child("HudCoinsButton", true, false) as Control).get_global_rect()
		var g_gear := (hud.find_child("HudSettingsButton", true, false) as Control).get_global_rect()
		var g_link := (hud.find_child("Booster_link", true, false) as Control).get_global_rect()
		var g_bulb := (hud.find_child("Booster_lightbulb", true, false) as Control).get_global_rect()
		var g_comp := (hud.find_child("Booster_compass", true, false) as Control).get_global_rect()
		var g_ham := (hud.find_child("Booster_hammer", true, false) as Control).get_global_rect()

		_assert_true(_inside(g_coins, sz), "%s HUD coins out of bounds" % str(vp_size), fails)
		_assert_true(_inside(g_ham, sz), "%s Hammer booster button out of bounds: %s" % [str(vp_size), str(g_ham)], fails)
		_assert_true(g_gear.position.y >= play_rect.end.y - 2.0, "%s Dock overlaps play rect" % str(vp_size), fails)
		_assert_true(absf(g_gear.size.x - g_gear.size.y) <= 2.5, "%s Settings gear must stay circular (%s)" % [str(vp_size), str(g_gear.size)], fails)
		_assert_true(not _rects_overlap(g_gear, g_link) and not _rects_overlap(g_link, g_bulb) and not _rects_overlap(g_bulb, g_comp) and not _rects_overlap(g_comp, g_ham), "%s Dock buttons overlap" % str(vp_size), fails)
		var g_prog := (hud.get("_progress_track") as Control).get_global_rect()
		_assert_true(g_prog.size.x <= sz.x * 0.44, "%s Center level bar too wide: %.1f / %.1f" % [str(vp_size), g_prog.size.x, sz.x], fails)
		var g_dock := (hud.get("_dock_panel") as Control).get_global_rect()
		_assert_true(g_dock.position.x <= 1.0 and g_dock.end.x >= sz.x - 1.0 and g_dock.end.y >= sz.y - 1.0, "%s Bottom dock must sit flush to bottom/side edges (%s)" % [str(vp_size), str(g_dock)], fails)

		var modals := Modals.new()
		sv.add_child(modals)
		modals.show_in_game_settings(func() -> void: pass, func() -> void: pass)
		for _i in 4:
			await process_frame
		var themes_btn := modals.find_child("SettingsThemesButton", true, false) as Control
		_assert_true(themes_btn != null and themes_btn.has_focus(), "%s Settings modal should own focus" % str(vp_size), fails)
		var card := themes_btn.get_parent().get_parent().get_parent() as Control
		_assert_true(_inside(card.get_global_rect(), sz), "%s Settings card clipped" % str(vp_size), fails)

		sv.queue_free()
		for _i in 2:
			await process_frame
		passed += 1

	for f in fails:
		push_error("LAYOUT_FAIL: " + f)

	print("UI_LAYOUT_SUMMARY viewports=%d failed=%d" % [passed, fails.size()])
	if not fails.is_empty():
		quit(1)
		return
	print("UI_LAYOUT_OK")
	quit(0)
