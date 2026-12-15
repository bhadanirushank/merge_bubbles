extends SceneTree

## Visual QA screenshot capture for Master Visual Completion:
## Renders real OpenGL 3.3 frames of:
## - Home (Coral Lagoon + new Adventure Map scroll icon)
## - World Map Overview (world_map_overview.png + refined jewel shrines)
## - Heaven Cloud Garden Home + Heaven Floating Paradise Trail (with custom Treasure Chest icons)
## - Ice Kingdom Mascots 6-8/8 (Arctic Hare, Polar Bear Cub, Woolly Mammoth Calf)
## - Coral Lagoon Magical Ocean Pearls Stages 1-4 (Aqua Pearl -> Royal Rose-Champagne Pearl) + Chain Lock + Rescue Prison

const SAVE_PATH := "user://qa_master_completion_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 2:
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

	var scr_dir := ProjectSettings.globalize_path("res://../reports/master_visual_completion/screens")
	DirAccess.make_dir_recursive_absolute(scr_dir)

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
	st["current_level_index"] = 470
	st["highest_unlocked_index"] = 470
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	st["coins"] = 2500
	st["hearts"] = 5
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(10)

	# 1. Home with new Adventure Map scroll icon
	app.call("show_home")
	await _wait_rendered(10)
	await _snap(scr_dir.path_join("01_home_coral_lagoon_map_icon.png"))

	# 2. World Map Overview (world_map_overview.png + refined jewel shrines)
	app.call("show_world_map")
	await _wait_rendered(12)
	await _snap(scr_dir.path_join("02_world_map_overview.png"))

	# 3. Heaven Cloud Garden Home
	app.call("show_home")
	gm.call("select_theme", "heaven_cloud_garden")
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("03_heaven_cloud_garden_home.png"))

	# 4. Heaven Floating Paradise Trail + Chest icon
	app.call("show_kingdom_trail", "heaven", 465)
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("04_heaven_floating_paradise_trail.png"))

	# 5-7. Ice Mascots 6, 7, 8 on their respective Home realms
	app.call("show_home")
	for pair in [
		["ice_winter_bloom", "05_ice_mascot_arctic_hare.png"],
		["ice_frost_dragon", "06_ice_mascot_polar_bear.png"],
		["ice_eternal_winter", "07_ice_mascot_mammoth.png"],
	]:
		gm.call("select_theme", str(pair[0]))
		await _wait_rendered(18)
		await _snap(scr_dir.path_join(str(pair[1])))

	# 8. Coral Lagoon Ocean Pearls Stages 1-4 + Chain Lock + Rescue Prison showcase
	gm.call("select_theme", "ocean_coral_lagoon")
	await _wait_rendered(8)
	app.call("start_level", 1)
	await _wait_rendered(20)
	var bc := app.get_node("BoardLayer/BoardController") as BoardController
	var by_set := {}
	for b in bc.board["bubbles"]:
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	var keys := by_set.keys()
	if keys.size() >= 1:
		var g0: Array = by_set[keys[0]]
		var keep0 := int(g0[0])
		# Push into Stage 3 (3 words) + create Stage 2 & Stage 4 Royal showcase nodes
		if g0.size() >= 3:
			bc._attempt_merge(keep0, int(g0[1]))
			await _wait_rendered(8)
			bc._attempt_merge(keep0, int(g0[2]))
			await _wait_rendered(8)
	# Also spawn visual showcase probes for Stage 4 Royal Pearl & Chain Lock Pearl cleanly on board
	var royal_probe := BubbleEntity.new()
	bc.add_child(royal_probe)
	royal_probe.setup_from_data({
		"id": 9801,
		"words": PackedStringArray(["A", "B", "C", "D"]),
		"set_id": "royal",
		"form": "category_pop",
	}, {"required_size": 4}, 54.0)
	royal_probe.apply_appearance_profile(WordObjectProfile.PROFILE_OCEAN_PEARL)
	royal_probe.set_display_override("Ocean Wonders")
	royal_probe.position = Vector2(bc.play_bounds.get_center().x + 92.0, bc.play_bounds.get_center().y - 40.0)

	var lock_probe := BubbleEntity.new()
	bc.add_child(lock_probe)
	lock_probe.setup_from_data({
		"id": 9802,
		"words": PackedStringArray(["Seashell"]),
		"set_id": "locked",
		"form": "word",
		"chain_lock_count": 2,
		"chain_lock_initial": 2,
	}, {"required_size": 4}, 48.0)
	lock_probe.apply_appearance_profile(WordObjectProfile.PROFILE_OCEAN_PEARL)
	lock_probe.position = Vector2(bc.play_bounds.get_center().x - 102.0, bc.play_bounds.get_center().y - 36.0)

	await _wait_rendered(16)
	await _snap(scr_dir.path_join("08_ocean_pearls_stages_gameplay.png"))

	# 9-11. Remaining Heaven Showcase + World Map Heaven Drawer (all 8 custom thumbnails)
	app.call("show_home")
	gm.call("select_theme", "heaven_moon_palace")
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("09_heaven_moon_palace_home.png"))

	gm.call("select_theme", "heaven_eternal_paradise")
	await _wait_rendered(14)
	await _snap(scr_dir.path_join("10_heaven_eternal_paradise_home.png"))

	app.call("show_world_map")
	await _wait_rendered(8)
	var wm := app.find_child("WorldMapView", true, false)
	if wm != null:
		wm.call("_open_kingdom_drawer", "heaven")
	await _wait_rendered(10)
	await _snap(scr_dir.path_join("11_world_map_heaven_drawer_all8.png"))

	app.queue_free()
	await _wait_rendered(4)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("QA_MASTER_COMPLETION_DONE")
	quit(0)
