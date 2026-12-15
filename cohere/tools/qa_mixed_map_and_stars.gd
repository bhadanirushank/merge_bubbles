extends SceneTree

## OpenGL 3.3 Visual & Movie Maker Verification for:
## - Mixed Ocean -> Fire -> Ice -> Heaven progression & seamless borders
## - 1-star, 2-star, and 3-star victory popups (with 3D stars & move count)
## - Automatic Victory -> Adventure Map return, node celebration, star reveal,
##   territory-to-territory transition, mascot Bezier travel, replay upgrade,
##   and Phone (390x844) / Tablet (800x1280) layouts.

const SAVE_PATH := "user://qa_mixed_map_stars_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 12) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _wait_movie(frames: int) -> void:
	for _i in frames:
		await process_frame


func _snap(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(abs_path)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var out_dir := ProjectSettings.globalize_path("res://../reports/mixed_kingdom_map_and_star_progression/screens")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var now_u := int(Time.get_unix_time_from_system())
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	var st: Dictionary = save_cls.call("default_data", now_u)
	st["current_level_index"] = 28
	st["highest_unlocked_index"] = 28
	for ln in range(1, 29):
		st["completed_levels"][str(ln)] = true
		st["level_stars"][str(ln)] = 1 if (ln % 3 == 1) else (2 if (ln % 3 == 2) else 3)
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(8)

	if OS.get_cmdline_user_args().has("--movie-demo"):
		# Continuous 16s @ 30 FPS showcase: Victory 3* -> Auto Map Return -> L10 Celebration + Territory Transition -> Swim Travel to L11 Fire -> Scroll Fire -> Ice -> Heaven!
		var st_mov: Dictionary = save_cls.call("default_data", now_u)
		st_mov["current_level_index"] = 9
		st_mov["highest_unlocked_index"] = 9
		for lnm in range(1, 10):
			st_mov["completed_levels"][str(lnm)] = true
			st_mov["level_stars"][str(lnm)] = 2 if (lnm % 2 == 0) else 3
		st_mov["unlocked_themes"] = all_ids
		st_mov["seen_theme_unlocks"] = all_ids.duplicate()
		st_mov["selected_theme"] = "ocean_coral_lagoon"
		gm.set("state", save_cls.call("validate_and_sanitize", st_mov, now_u))
		gm.call("emit_all")

		app.call("show_home")
		await _wait_movie(10)
		app.call("start_level", 9, false)
		await _wait_movie(20)
		# Trigger L10 3-star victory modal
		app.call("_on_level_won", 75)
		await _wait_movie(55)
		var claim_btn := app._modals.find_child("ClaimWinButton", true, false) as Button
		if claim_btn != null:
			claim_btn.emit_signal("pressed")
		await _wait_movie(30)
		# Dismiss theme unlock modal if popped at 10 clears
		if app._modals.get_open_count() > 0:
			var lat_btn := app._modals.find_child("ThemeEquipLaterButton", true, false) as Button
			if lat_btn != null:
				lat_btn.emit_signal("pressed")
			else:
				for b in app._modals.get_top_card().find_children("*", "Button", true, false):
					(b as Button).emit_signal("pressed")
					break
		# Watch completed L10 celebration, stars, transition banner, and mascot Bezier swim into Fire Ember Valley L11!
		await _wait_movie(115)
		# Scroll smoothly upward through mixed Fire -> Ice -> Heaven chapters!
		var trail_m: KingdomTrailView = app._kingdom_trail_view
		for _s in range(180):
			trail_m._scroll_y = maxf(trail_m._scroll_y - 26.0, 0.0)
			trail_m._sync_visible()
			await _wait_movie(1)
		await _wait_movie(60)
		app.queue_free()
		await _wait_movie(4)
		for suf in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(SAVE_PATH + suf):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
		print("MIXED_STAR_MOVIE_DONE")
		quit(0)
		return

	# 1. Mixed Ocean -> Fire border transition + mixed stars (1*, 2*, 3*) on pedestals
	app.call("show_kingdom_trail", "all", 10)
	await _wait_rendered(16)
	await _snap(out_dir.path_join("01_mixed_map_ocean_to_fire.png"))

	# 2. Mixed Fire -> Ice border transition (Ember Valley -> Frost Valley)
	app.call("show_kingdom_trail", "all", 26)
	await _wait_rendered(16)
	await _snap(out_dir.path_join("02_mixed_map_fire_to_ice.png"))

	# 3. Mixed Ice -> Heaven border transition (Frost Valley -> Cloud Garden)
	app.call("show_kingdom_trail", "all", 46)
	await _wait_rendered(16)
	await _snap(out_dir.path_join("03_mixed_map_ice_to_heaven.png"))

	# 4. 1-Star, 2-Star, and 3-Star Victory Modals (captured after 0.9s reveal completes)
	var modals: Modals = app._modals
	app.call("start_level", 9, false)
	await _wait_rendered(10)
	modals.show_perfect_win_modal(10, {"coin_reward": 60, "stars": 1, "moves_remaining": 1, "completed_count": 29}, func(_p: Vector2) -> void: pass)
	await create_timer(0.95).timeout
	await _wait_rendered(4)
	await _snap(out_dir.path_join("04_victory_1star.png"))
	modals.close_all()
	await _wait_rendered(4)

	modals.show_perfect_win_modal(10, {"coin_reward": 60, "stars": 2, "moves_remaining": 4, "completed_count": 29}, func(_p: Vector2) -> void: pass)
	await create_timer(0.95).timeout
	await _wait_rendered(4)
	await _snap(out_dir.path_join("05_victory_2star.png"))
	modals.close_all()
	await _wait_rendered(4)

	modals.show_perfect_win_modal(10, {"coin_reward": 60, "stars": 3, "prev_best_stars": 1, "best_stars": 3, "was_replay": true, "moves_remaining": 8, "completed_count": 29}, func(_p: Vector2) -> void: pass)
	await create_timer(0.95).timeout
	await _wait_rendered(4)
	await _snap(out_dir.path_join("06_victory_3star_replay_upgrade.png"))
	modals.close_all()
	await _wait_rendered(4)

	# 5. Live Completed Node Celebration + Territory Completion Banner + Mascot Bezier Swim Travel (L10 -> L11 Fire)
	var st_c: Dictionary = save_cls.call("default_data", now_u)
	st_c["current_level_index"] = 9
	st_c["highest_unlocked_index"] = 9
	for cl in range(1, 10):
		st_c["completed_levels"][str(cl)] = true
		st_c["level_stars"][str(cl)] = 3
	st_c["unlocked_themes"] = all_ids
	st_c["seen_theme_unlocks"] = all_ids.duplicate()
	st_c["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st_c, now_u))
	gm.call("emit_all")
	gm.call("complete_level", 9, 60, {"stars": 3, "moves_remaining": 7})
	app.call("show_kingdom_trail", "all", 10)
	await create_timer(0.95).timeout
	await _wait_rendered(4)
	await _snap(out_dir.path_join("07_map_node_celebration_and_travel.png"))
	await create_timer(1.4).timeout
	await _wait_rendered(4)
	await _snap(out_dir.path_join("08_map_arrived_fire_ember_valley.png"))

	# 6. Responsive Phone (390x844) & Tablet (800x1280) captures
	root.size = Vector2i(390, 844)
	if win != null:
		win.size = Vector2i(390, 844)
	await _wait_rendered(6)
	app.call("show_kingdom_trail", "all", 11)
	await _wait_rendered(10)
	await _snap(out_dir.path_join("09_phone_390x844.png"))

	root.size = Vector2i(800, 1280)
	if win != null:
		win.size = Vector2i(800, 1280)
	await _wait_rendered(6)
	app.call("show_kingdom_trail", "all", 26)
	await _wait_rendered(10)
	await _snap(out_dir.path_join("10_tablet_800x1280.png"))

	root.size = Vector2i(540, 960)
	if win != null:
		win.size = Vector2i(540, 960)

	app.queue_free()
	await _wait_rendered(4)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_MIXED_MAP_STARS_DONE")
	quit(0)
