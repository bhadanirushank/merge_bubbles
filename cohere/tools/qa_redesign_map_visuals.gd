extends SceneTree

## Visual QA & Movie Maker Showcase for Redesigned Elemental Adventure Map:
## Default mode: Captures Ocean Prototype screens (Coral Lagoon 3D Pedestals + Current +
##               Landmark + Sand Path + Companion Shadow, Lost Atlantis 3D Map + Rescue/Chain),
##               plus Fire, Ice, Heaven trail views and Phone/Tablet responsive captures.
## --movie-demo mode: Records smooth 15-second scrolling showcase across all 4 kingdoms @ 30 FPS.

const SAVE_PATH := "user://qa_redesign_map_save.json"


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

	var out_dir := ProjectSettings.globalize_path("res://../reports/adventure_map_visual_redesign/after")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	st["current_level_index"] = 3
	st["highest_unlocked_index"] = 3
	for ln in range(1, 4):
		st["completed_levels"][str(ln)] = true
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(8)

	if OS.get_cmdline_user_args().has("--master-resume"):
		var mr_dir := ProjectSettings.globalize_path("res://../reports/master_resume/screens")
		DirAccess.make_dir_recursive_absolute(mr_dir)
		var st_m: Dictionary = save_cls.call("default_data", now_u)
		st_m["current_level_index"] = 2299
		st_m["highest_unlocked_index"] = 2299
		for lnm in range(1, 2300):
			st_m["completed_levels"][str(lnm)] = true
		st_m["unlocked_themes"] = all_ids
		st_m["seen_theme_unlocks"] = all_ids.duplicate()
		var fire_shots := [
			["fire_01_ember_valley.png", "fire_ember_valley", 145],
			["fire_02_molten_caverns.png", "fire_molten_caverns", 240],
			["fire_03_crimson_dunes.png", "fire_crimson_dunes", 370],
			["fire_04_phoenix_temple.png", "fire_phoenix_temple", 550],
			["fire_05_obsidian_fortress.png", "fire_obsidian_fortress", 770],
			["fire_06_blazing_forest.png", "fire_blazing_forest", 1050],
			["fire_07_dragon_summit.png", "fire_dragon_summit", 1420],
			["fire_08_eternal_sun.png", "fire_eternal_sun", 1950],
		]
		for spec in fire_shots:
			st_m["selected_theme"] = str(spec[1])
			st_m["current_level_index"] = int(spec[2]) - 1
			gm.set("state", save_cls.call("validate_and_sanitize", st_m, now_u))
			gm.call("emit_all")
			app.call("show_kingdom_trail", "fire", int(spec[2]))
			await _wait_rendered(12)
			await _snap(mr_dir.path_join(str(spec[0])))
		var ice_shots := [
			["ice_01_frost_valley.png", "ice_frost_valley", 170],
			["ice_02_crystal_woods.png", "ice_crystal_woods", 280],
			["ice_03_frozen_falls.png", "ice_frozen_falls", 430],
			["ice_05_aurora_lake.png", "ice_aurora_lake", 860],
			["ice_07_frost_dragon.png", "ice_frost_dragon", 1580],
			["ice_08_eternal_winter.png", "ice_eternal_winter", 2175],
		]
		for spec_i in ice_shots:
			st_m["selected_theme"] = str(spec_i[1])
			st_m["current_level_index"] = int(spec_i[2]) - 1
			gm.set("state", save_cls.call("validate_and_sanitize", st_m, now_u))
			gm.call("emit_all")
			app.call("show_kingdom_trail", "ice", int(spec_i[2]))
			await _wait_rendered(12)
			await _snap(mr_dir.path_join(str(spec_i[0])))
		app.queue_free()
		await _wait_rendered(4)
		for suf in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(SAVE_PATH + suf):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
		print("QA_MASTER_RESUME_DONE")
		quit(0)
		return

	if OS.get_cmdline_user_args().has("--movie-demo"):
		# Continuous 16.0s (480 frames @ 30 FPS) showcase across all 4 kingdoms + new 3D territories/platforms!
		var st_m: Dictionary = save_cls.call("default_data", now_u)
		st_m["current_level_index"] = 232
		st_m["highest_unlocked_index"] = 232
		for lnm in range(1, 233):
			st_m["completed_levels"][str(lnm)] = true
		st_m["unlocked_themes"] = all_ids
		st_m["seen_theme_unlocks"] = all_ids.duplicate()
		st_m["selected_theme"] = "ocean_coral_lagoon"
		gm.set("state", save_cls.call("validate_and_sanitize", st_m, now_u))
		gm.call("emit_all")

		app.call("show_kingdom_trail", "ocean", 10)
		await _wait_movie(45)
		var trail: KingdomTrailView = app._kingdom_trail_view
		# Smooth scroll inside Ocean into Lost Atlantis & Jellyfish Forest
		for i in range(60):
			trail._scroll_y = maxf(trail._scroll_y - 12.0, 0.0)
			trail._sync_visible()
			await _wait_movie(1)
		app.call("show_kingdom_trail", "ocean", 28)
		await _wait_movie(60)
		app.call("show_kingdom_trail", "fire", 233)
		await _wait_movie(85)
		app.call("show_kingdom_trail", "ice", 176)
		await _wait_movie(80)
		app.call("show_kingdom_trail", "heaven", 216)
		await _wait_movie(80)
		app.call("show_world_map")
		await _wait_movie(45)
		app.call("show_kingdom_trail", "ocean", 4)
		await _wait_movie(25)
		app.queue_free()
		await _wait_movie(4)
		for suf in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(SAVE_PATH + suf):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
		print("REDESIGN_MOVIE_DONE")
		quit(0)
		return

	# 1. Ocean Coral Lagoon Prototype (Levels 1-10: Completed, Current, Locked, Landmark, Sand Trail, Octopus Companion)
	app.call("show_kingdom_trail", "ocean", 4)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_01_ocean_coral_lagoon.png"))

	# Unlock up to Level 233 cleanly so Ocean (6 territories), Fire (Ember Valley + Molten Caverns), Ice, & Heaven display completed/current/locked/landmark 3D platforms!
	var st2: Dictionary = save_cls.call("default_data", now_u)
	st2["current_level_index"] = 232
	st2["highest_unlocked_index"] = 232
	for ln2 in range(1, 233):
		st2["completed_levels"][str(ln2)] = true
	st2["unlocked_themes"] = all_ids
	st2["seen_theme_unlocks"] = all_ids.duplicate()
	st2["selected_theme"] = "ocean_lost_atlantis"
	gm.set("state", save_cls.call("validate_and_sanitize", st2, now_u))
	gm.call("emit_all")

	app.call("show_kingdom_trail", "ocean", 10)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_02_ocean_landmark_and_atlantis.png"))

	app.call("show_kingdom_trail", "ocean", 15)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_03_ocean_atlantis_treasure.png"))

	app.call("show_kingdom_trail", "ocean", 28)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_08_ocean_jellyfish_forest.png"))

	app.call("show_kingdom_trail", "ocean", 48)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_09_ocean_treasure_bay.png"))

	app.call("show_kingdom_trail", "ocean", 75)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_10_ocean_pearl_cavern.png"))

	app.call("show_kingdom_trail", "ocean", 110)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_11_ocean_midnight.png"))

	app.call("show_kingdom_trail", "fire", 146)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_04_fire_trail.png"))

	app.call("show_kingdom_trail", "fire", 233)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_12_fire_molten_caverns.png"))

	app.call("show_kingdom_trail", "ice", 176)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_05_ice_trail.png"))

	app.call("show_kingdom_trail", "heaven", 216)
	await _wait_rendered(14)
	await _snap(out_dir.path_join("after_06_heaven_trail.png"))

	# Responsive Tablet (800x1280) check on Ocean Prototype
	root.size = Vector2i(800, 1280)
	if win != null:
		win.size = Vector2i(800, 1280)
	await _wait_rendered(6)
	app.call("show_kingdom_trail", "ocean", 28)
	await _wait_rendered(12)
	await _snap(out_dir.path_join("after_07_tablet_ocean_800x1280.png"))

	root.size = Vector2i(540, 960)
	if win != null:
		win.size = Vector2i(540, 960)

	app.queue_free()
	await _wait_rendered(4)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_REDESIGN_VISUALS_DONE")
	quit(0)
