extends SceneTree

## Visual QA Capture & Gameplay Movie Demo for Elemental Mystery Capsules:
## Modes:
##   Default: captures 4-kingdom capsules (Ocean Mystery Seashell, Fire Phoenix Egg,
##            Ice Frozen Crystal, Heaven Celestial Lotus), Level 60 Interactive Tutorial,
##            Opened Capsule Word Release, Multi-Capsule 3-Word Mixed, Combined Chain+Rescue+Capsule,
##            Adventure Map Node + Preview Modal, and Tablet 800x1280 layout under
##            reports/elemental_mystery_capsules/.
##   --movie-demo: records clean 30 FPS showcase of countdown (2 -> 1 -> 0), energy trails,
##                 opening animation, released hidden words, and level completion.

const SAVE_PATH := "user://qa_capsules_save.json"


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


func _ent_by_word(bc: BoardController, word: String) -> BubbleEntity:
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		if is_instance_valid(e) and e.words.has(word):
			return e
	return null


func _merge_category(bc: BoardController, set_id: String, step_wait: int = 7) -> void:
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


func _find_level_matching(need_multi: bool, need_chain: bool, need_rescue: bool, min_req: int = 1) -> int:
	var all_lvls := LevelRepository.get_all_levels()
	for i in range(59, all_lvls.size()):
		var l: Dictionary = all_lvls[i]
		var caps: Array = l.get("capsules", [])
		if caps.is_empty():
			continue
		if need_multi and caps.size() < 2:
			continue
		var has_min_req := false
		for c_raw in caps:
			if int((c_raw as Dictionary).get("required_categories", 1)) >= min_req:
				has_min_req = true
				break
		if not has_min_req:
			continue
		var has_chain := false
		for mk in (l.get("modifiers", {}) as Dictionary).keys():
			var mv: Dictionary = l["modifiers"][mk]
			if str(mv.get("kind", "")) == "chain_lock" or int(mv.get("chain_lock_count", 0)) > 0:
				has_chain = true
				break
		var has_rescue := bool((l.get("rescue", {}) as Dictionary).get("enabled", false))
		if need_chain and not has_chain:
			continue
		if need_rescue and not has_rescue:
			continue
		return i
	return 59


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/elemental_mystery_capsules")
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
		st["current_level_index"] = 83
		st["highest_unlocked_index"] = 83
		gm.set("state", st)

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(12)

	var bc: BoardController = app._board_controller
	var is_movie := OS.get_cmdline_user_args().has("--movie-demo")
	var req2_idx := _find_level_matching(false, false, false, 2)

	if is_movie:
		gm.call("select_theme", "fire_ember_valley")
		app.call("start_level", req2_idx) # Real capsule level with countdown >= 2 in Fire Phoenix Egg!
		await _wait_movie_frames(42)

		var cent := bc.get_primary_capsule_entity()
		if cent != null:
			# 1. Demonstrate non-merge reject shake (0 move cost!)
			var w0 := bc.get_bubble_entity(int((bc.board["bubbles"][0] as Dictionary)["id"]))
			if w0 != null:
				bc.call("_begin_pointer", bc.to_global(w0.position), 0)
				for stp in 8:
					bc.call("_move_pointer", bc.to_global(w0.position.lerp(cent.position, float(stp + 1) / 8.0)), 0)
					await _wait_movie_frames(1)
				bc.call("_end_pointer", bc.to_global(cent.position), 0)
				await _wait_movie_frames(20)

		# 2. Complete Wave-0 categories so countdown steps 2 -> 1 -> 0 & opens Phoenix Egg!
		for _step in 4:
			var best_sid := ""
			var best_cnt := 0
			for s_key in bc.board["sets"].keys():
				var cnt := 0
				for b in bc.board.get("bubbles", []):
					if str((b as Dictionary)["set_id"]) == str(s_key):
						var e := bc.get_bubble_entity(int(b["id"]))
						if e != null and e.is_interactable():
							cnt += (b["words"] as PackedStringArray).size()
				if cnt >= 4 and cnt > best_cnt:
					best_cnt = cnt
					best_sid = str(s_key)
			if best_sid == "":
				break
			await _merge_category(bc, best_sid, 6)
			await _wait_movie_frames(42) # Capture energy trail, crack/countdown, and opening word release!
			if str(bc.board.get("status", "")) == "won":
				break

		await _wait_movie_frames(46)
		app.queue_free()
		await _wait_movie_frames(2)
		_cleanup_save()
		print("QA_CAPSULE_MOVIE_OK")
		quit(0)
		return

	# 1. Four-Kingdom Mystery Capsule Appearances on real boards (countdown=2)
	var kingdom_shots := [
		{"tid": "ocean_coral_lagoon", "fname": "kingdom_01_ocean_shell.png"},
		{"tid": "fire_ember_valley", "fname": "kingdom_02_fire_phoenix_egg.png"},
		{"tid": "ice_frost_valley", "fname": "kingdom_03_ice_crystal.png"},
		{"tid": "heaven_cloud_garden", "fname": "kingdom_04_heaven_lotus.png"},
	]
	for ks in kingdom_shots:
		gm.call("select_theme", str(ks["tid"]))
		app.call("start_level", req2_idx)
		await _wait_settled(bc)
		await _snap(screens_dir.path_join(str(ks["fname"])))

	# 2. Level 60 Interactive Mystery Capsule Tutorial + Opening Release
	gm.call("select_theme", "ocean_coral_lagoon")
	app.call("start_level", 59) # Level 60
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("l60_tutorial_highlight.png"))

	var lvl60: Dictionary = LevelRepository.get_level(59)
	var k0 := str((lvl60["sets"][0] as Dictionary)["id"])
	await _merge_category(bc, k0, 6)
	await _wait_rendered(68)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("l60_opened_released_words.png"))

	# 3. Multi-Capsule (2 capsules) & Combined Chain Lock + Animal Rescue + Capsule
	var multi_idx := _find_level_matching(true, false, false)
	gm.call("select_theme", "ice_frost_valley")
	app.call("start_level", multi_idx)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("multi_capsule_level.png"))

	var combo_idx := _find_level_matching(false, true, true)
	gm.call("select_theme", "fire_molten_caverns")
	app.call("start_level", combo_idx)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("combined_capsule_chain_rescue.png"))

	# 4. Adventure Map Trail & Level Preview Modal showing compact Capsule indicator
	gm.call("select_theme", "ocean_coral_lagoon")
	app.call("show_kingdom_trail", "all", 60)
	await _wait_rendered(18)
	await _snap(screens_dir.path_join("adventure_map_capsule_node.png"))
	app._modals.show_map_level_preview(59, Callable())
	await _wait_rendered(14)
	await _snap(screens_dir.path_join("preview_modal_capsule_badge.png"))
	app._modals.close_all()

	# 5. Tablet 800x1280 responsive layout check
	root.size = Vector2i(800, 1280)
	if win != null:
		win.size = Vector2i(800, 1280)
		win.content_scale_size = Vector2i(800, 1280)
	gm.call("select_theme", "heaven_cloud_garden")
	app.call("start_level", multi_idx)
	await _wait_settled(bc)
	await _snap(screens_dir.path_join("tablet_800x1280_heaven_lotus.png"))

	app.queue_free()
	await _wait_rendered(2)
	_cleanup_save()
	print("QA_CAPSULE_SCREENS_OK -> %s" % screens_dir)
	quit(0)


func _cleanup_save() -> void:
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
