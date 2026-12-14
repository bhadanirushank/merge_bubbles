extends SceneTree

## Visual QA Capture & Gameplay Movie Demo for Elemental Animal Rescue:
## Modes:
##   Default: captures 4-kingdom prisons (Ocean Water, Fire Molten Energy + Molten Stones,
##            Ice Frozen, Heaven Celestial), Level 31 Rescue Tutorial, Countdown 3->2->1 stages,
##            and combined Chain Lock + Rescue board.
##   --movie-demo: records clean Ember Valley Rescue 2 -> 1 -> Rescue Escape + Level Completed
##                 at 30 FPS under reports/elemental_animal_rescue/.

const SAVE_PATH := "user://qa_rescue_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 12) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _wait_movie_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_settled(bc: BoardController, max_steps: int = 160) -> void:
	for _i in max_steps:
		await create_timer(0.016).timeout
		await process_frame
		if bc.is_board_settled() and not bc.has_active_animations():
			break
	await _wait_rendered(14)


func _snap(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)


func _merge_category(bc: BoardController, set_id: String, step_wait: int = 8) -> void:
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
		for st in 8:
			var cur_pos := sa.position.lerp(sb.position, float(st + 1) / 8.0)
			bc.call("_move_pointer", bc.to_global(cur_pos), 0)
			await _wait_movie_frames(1)
		bc.call("_end_pointer", bc.to_global(sb.position), 0)
		await _wait_movie_frames(step_wait)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/elemental_animal_rescue")
	var screens_dir := rep_dir.path_join("screens")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	DirAccess.make_dir_recursive_absolute(screens_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		var unlocked: Array = st["unlocked_themes"]
		for t in ThemeCatalog.all_themes():
			var tid: String = str(t["id"])
			if not unlocked.has(tid):
				unlocked.append(tid)
		st["unlocked_themes"] = unlocked
		gm.set("state", st)

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(12)

	var bc: BoardController = app._board_controller
	var is_movie := OS.get_cmdline_user_args().has("--movie-demo")

	if is_movie:
		gm.call("select_theme", "fire_ember_valley")
		app.call("start_level", 30) # Level 31: 3 Easy sets, rescue_required=2
		await _wait_movie_frames(46)

		var rent := bc.get_primary_rescue_entity()
		if rent != null:
			# Briefly demonstrate non-merge reject shake (0 move cost!)
			var w0 := bc.get_bubble_entity(int((bc.board["bubbles"][0] as Dictionary)["id"]))
			if w0 != null:
				bc.call("_begin_pointer", bc.to_global(w0.position), 0)
				for stp in 8:
					bc.call("_move_pointer", bc.to_global(w0.position.lerp(rent.position, float(stp + 1) / 8.0)), 0)
					await _wait_movie_frames(1)
				bc.call("_end_pointer", bc.to_global(rent.position), 0)
				await _wait_movie_frames(22)

		var set_keys: Array = bc.board["sets"].keys()
		for i in range(set_keys.size()):
			await _merge_category(bc, str(set_keys[i]), 7)
			await _wait_movie_frames(38) # Allow pop, energy trail, countdown 2->1 / 1->0 escape!

		await _wait_movie_frames(52) # Capture escape arc + win modal
		app.queue_free()
		await _wait_movie_frames(2)
		_cleanup_save()
		print("QA_RESCUE_MOVIE_OK")
		quit(0)
		return

	# 1. Four-Kingdom Prisons across real Gameplay boards
	var kingdom_shots := [
		{"tid": "ocean_coral_lagoon", "fname": "kingdom_ocean_coral_lagoon.png"},
		{"tid": "fire_ember_valley", "fname": "kingdom_fire_ember_valley.png"},
		{"tid": "ice_frost_valley", "fname": "kingdom_ice_frost_valley.png"},
		{"tid": "heaven_cloud_garden", "fname": "kingdom_heaven_cloud_garden.png"},
	]
	for ks in kingdom_shots:
		gm.call("select_theme", str(ks["tid"]))
		app.call("start_level", 30) # Level 31 Rescue Intro
		await _wait_settled(bc)
		await _snap(screens_dir.path_join(str(ks["fname"])))

	# 2. Level 31 Rescue Tutorial + Countdown 2 -> 1 Cracks
	gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))
	gm.call("select_theme", "ocean_coral_lagoon")
	app.call("start_level", 30)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("l31_tutorial_stage_2.png"))

	# Pop 1 category -> Counter 2 -> 1 (voronoi crack visible!)
	var k0 := str(bc.board["sets"].keys()[0])
	await _merge_category(bc, k0, 8)
	await _wait_rendered(85)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("l31_cracked_stage_1.png"))

	# 3. Combined Chain Lock + Animal Rescue level in Fire Molten Caverns!
	var u3: Array = gm.state["unlocked_themes"]
	u3.append("fire_molten_caverns")
	gm.state["unlocked_themes"] = u3
	gm.call("select_theme", "fire_molten_caverns")
	app.call("start_level", 106) # Level 107 (Chain Lock + Rescue + Magma Turtle!)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("combined_chain_rescue_107.png"))

	app.queue_free()
	await _wait_rendered(2)
	_cleanup_save()
	print("QA_RESCUE_SCREENS_OK -> %s" % screens_dir)
	quit(0)


func _cleanup_save() -> void:
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
