extends SceneTree

## Visual QA & Movie Maker Demo for Elemental Kingdom Adventure Map:
## Modes:
##   Default: captures Home w/ Map entry, World Map Overview (Ocean/Fire/Ice/Heaven + Drawer),
##            Trail Early (Ocean L1-10), Mid (Combined L107 + Treasure L100/L15), Advanced (Fire/Ice/Heaven),
##            Level Preview Modal, Phone (390x844) & Tablet (800x1280) layouts, plus all 30 territories contact sheet.
##   --movie-demo: records Home -> World Map -> Kingdom Trail -> Select Level -> Gameplay -> Level Completed -> Next Map Node @ 30 FPS.

const SAVE_PATH := "user://qa_adv_map_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _wait_movie_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)


func _merge_category(bc: BoardController, set_id: String, step_wait: int = 6) -> void:
	for _k in 3:
		var pair: Array[int] = []
		for b in bc.board.get("bubbles", []):
			if str((b as Dictionary)["set_id"]) == set_id:
				var bid := int(b["id"])
				var e := bc.get_bubble_entity(bid)
				if e != null and e.is_interactable():
					pair.append(bid)
					if pair.size() == 2:
						break
		if pair.size() < 2:
			break
		var sa := bc.get_bubble_entity(pair[0])
		var sb := bc.get_bubble_entity(pair[1])
		bc.call("_begin_pointer", bc.to_global(sa.position), 0)
		for st in 6:
			bc.call("_move_pointer", bc.to_global(sa.position.lerp(sb.position, float(st + 1) / 6.0)), 0)
			await _wait_movie_frames(1)
		bc.call("_end_pointer", bc.to_global(sb.position), 0)
		await _wait_movie_frames(step_wait)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/kingdom_adventure_map")
	var scr_dir := rep_dir.path_join("screens")
	var terr_dir := rep_dir.path_join("territories_30")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	DirAccess.make_dir_recursive_absolute(scr_dir)
	DirAccess.make_dir_recursive_absolute(terr_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var is_movie := OS.get_cmdline_user_args().has("--movie-demo")

	if is_movie:
		var fresh: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		fresh["current_level_index"] = 3
		fresh["highest_unlocked_index"] = 3
		fresh["completed_levels"] = {"1": true, "2": true, "3": true}
		gm.set("state", fresh)

		var main_scene := load("res://scenes/main.tscn") as PackedScene
		var app := main_scene.instantiate()
		root.add_child(app)
		await _wait_movie_frames(6)

		# 1. Home screen -> tap Map
		app.call("show_home")
		await _wait_movie_frames(22)
		app.call("show_world_map")
		await _wait_movie_frames(26)

		# 2. Trail @ Level 4
		app.call("show_kingdom_trail", "all", 4)
		await _wait_movie_frames(24)

		# 3. Preview popup -> Play Level 4 (2 quick categories!)
		app.call("_on_map_level_preview", 3)
		await _wait_movie_frames(24)
		var pbtn := app._modals.find_child("PreviewPlayLevelButton", true, false) as Button
		pbtn.emit_signal("pressed")
		await _wait_movie_frames(46)

		var bc: BoardController = app._board_controller
		for sk in bc.board["sets"].keys():
			await _merge_category(bc, str(sk), 5)
			await _wait_movie_frames(46)
		await _wait_movie_frames(34)

		# 4. Claim win -> Auto return to Trail -> Mascot advances Level 4 -> Level 5!
		var claim_btn := app._modals.find_child("ClaimCoinsButton", true, false) as Button
		if claim_btn != null:
			claim_btn.emit_signal("pressed")
		await _wait_movie_frames(64)

		app.queue_free()
		await _wait_movie_frames(2)
		_cleanup()
		print("QA_ADVENTURE_MAP_MOVIE_OK")
		quit(0)
		return

	# Rich progression state at Level 125 for capturing unlocked/locked/chain/rescue/treasure states!
	var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
	st["current_level_index"] = 124
	st["highest_unlocked_index"] = 124
	for ln in range(1, 125):
		st["completed_levels"][str(ln)] = true
	var unl := []
	for t in ThemeCatalog.all_themes():
		if int(t["unlock_levels"]) <= 120:
			unl.append(str(t["id"]))
	st["unlocked_themes"] = unl
	st["seen_theme_unlocks"] = unl.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st, int(Time.get_unix_time_from_system())))

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(10)

	# 1. Home with Adventure Map entry
	app.call("show_home")
	await _wait_rendered(20)
	await _snap(scr_dir.path_join("home_with_map.png"))

	# 2. Layer A — World Map Overview & Ocean Drawer
	app.call("show_world_map")
	await _wait_rendered(20)
	await _snap(scr_dir.path_join("world_map_overview.png"))
	app._world_map_view.call("_open_kingdom_drawer", "fire")
	await _wait_rendered(12)
	await _snap(scr_dir.path_join("world_map_fire_drawer.png"))
	app._world_map_view._drawer_overlay.visible = false

	# 3. Layer B — Early, Mid (Chain+Rescue+Treasure), Current L125 (Ember Valley), & Locked Heaven Finale
	app.call("show_kingdom_trail", "all", 15)
	await _wait_rendered(18)
	await _snap(scr_dir.path_join("trail_ocean_early_treasure15.png"))

	app.call("show_kingdom_trail", "all", 107)
	await _wait_rendered(18)
	await _snap(scr_dir.path_join("trail_chain_rescue_107.png"))

	# Unlock Fire celebration + Current Level 125
	app._kingdom_trail_view.scroll_to_level(125, true)
	await _wait_rendered(18)
	await _snap(scr_dir.path_join("trail_fire_current_125.png"))

	# Tap L107 -> Level Preview Modal
	app._kingdom_trail_view.scroll_to_level(107, true)
	await _wait_rendered(8)
	app.call("_on_map_level_preview", 106)
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("level_preview_107.png"))
	app._modals.close_all()

	# Locked L2350 Finale
	app.call("show_kingdom_trail", "all", 2350)
	await _wait_rendered(18)
	await _snap(scr_dir.path_join("trail_heaven_finale_2350.png"))

	# Responsive Phone (390x844) & Tablet (800x1280)
	root.size = Vector2i(390, 844)
	win.size = Vector2i(390, 844)
	win.content_scale_size = Vector2i(390, 844)
	app.call("show_world_map")
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("world_map_phone_390x844.png"))

	root.size = Vector2i(800, 1280)
	win.size = Vector2i(800, 1280)
	win.content_scale_size = Vector2i(800, 1280)
	app.call("show_kingdom_trail", "all", 125)
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("trail_tablet_800x1280.png"))

	# Reset to 540x960 and verify every single one of the 30 territory headers & backgrounds renders cleanly
	root.size = Vector2i(540, 960)
	win.size = Vector2i(540, 960)
	win.content_scale_size = Vector2i(540, 960)
	var all_terrs := MapCatalog.get_chronological_territories()
	for idx in range(all_terrs.size()):
		var t: Dictionary = all_terrs[idx]
		var sl := int(t["start_level"])
		app.call("show_kingdom_trail", "all", sl)
		await _wait_rendered(4)
		await _snap(terr_dir.path_join("%02d_%s.png" % [idx + 1, str(t["id"])]))

	app.queue_free()
	await _wait_rendered(2)
	_cleanup()
	print("QA_ADVENTURE_MAP_SCREENS_OK -> %s" % scr_dir)
	quit(0)


func _cleanup() -> void:
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
