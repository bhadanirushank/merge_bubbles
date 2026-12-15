extends SceneTree

## Visual & Audible QA Runner for Frost Valley Rounded Ice Blocks.
## Modes:
##   1) Default: Captures high-res screenshots to reports/rounded_ice_block_prototype/ and logs perf metrics.
##   2) `-- --movie-demo` (used with `--write-movie ... --fixed-fps 30`): Runs a deterministic
##      18-second (540 frames @ 30 FPS) audible gameplay showcase covering:
##      - Falling ice block collisions & floor landings
##      - Pickup & free release onto board
##      - Invalid merge rejection (red edge glow + hard ice knock)
##      - Consecutive Stage 2 (Fused) -> Stage 3 (Charged) -> Stage 4 (Royal) merges
##      - Progressive ice cracking + full crystal shatter & falling shards + settling

const QA_SAVE_PATH := "user://qa_rounded_ice_blocks_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(abs_path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	img.save_png(abs_path)
	print("QA_SHOT saved %dx%d -> %s" % [img.get_width(), img.get_height(), abs_path])


func _find_match_group(bc: BoardController) -> Dictionary:
	var by_set := {}
	for b in bc.board.get("bubbles", []):
		var bd := b as Dictionary
		var sid := str(bd["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(bd["id"]))
	return by_set


func _init_isolated_save(music_on: bool = true) -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", QA_SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "ice_frost_valley"
		st["selected_mascot"] = "mascot_ice_penguin"
		st["unlocked_mascots"] = ["mascot_ocean_dolphin", "mascot_ice_penguin"]
		st["coins"] = 2500
		st["hearts"] = 5
		st["music"] = music_on
		st["sfx"] = true
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")


func _run() -> void:
	var is_movie := OS.get_cmdline_user_args().has("--movie-demo")
	_init_isolated_save(true)
	if is_movie:
		await _run_movie_demo()
	else:
		await _run_screenshots_and_perf()
	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))
	quit(0)


func _run_screenshots_and_perf() -> void:
	var out_dir := ProjectSettings.globalize_path("res://../reports/ice_shapes_and_progressive_colors")
	root.size = Vector2i(540, 960)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(8)

	# Shot 1: Frost Valley gameplay board (uniform Stage 1 icy blue across 12 random ice shapes)
	main.call("start_level", 1)
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	await _wait_frames(90)
	await _capture(out_dir.path_join("01_frost_valley_board.png"))

	# Shot 2: Clean gallery of ALL 12 Natural 3D Ice Shapes (all uniform Stage 1 Natural Icy Blue)
	var showcase_layer := CanvasLayer.new()
	showcase_layer.layer = 50
	var showcase := Node2D.new()
	var bg := ColorRect.new()
	bg.size = Vector2(540, 960)
	bg.color = Color("#123254")
	showcase.add_child(bg)
	var shape_names := [
		"Square", "Rectangle", "Triangle", "Pentagon",
		"Hexagon", "Diamond", "Ice Chunk", "Trapezoid",
		"Oval", "Glacier", "Octagon", "Fractured"
	]
	for idx in 12:
		var blk := BubbleEntity.new()
		var col: int = idx % 3
		var row: int = idx / 3
		blk.position = Vector2(104.0 + float(col) * 166.0, 175.0 + float(row) * 195.0)
		showcase.add_child(blk)
		blk.setup_from_data({
			"id": 8000 + idx,
			"words": PackedStringArray([shape_names[idx]]),
			"set_id": "s_%d" % idx,
			"form": "word",
		}, {"required_size": 4}, 50.0)
		blk.apply_appearance_profile(WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK)
		blk.set_ice_shape(idx)
	showcase_layer.add_child(showcase)
	main.add_child(showcase_layer)
	await _wait_frames(10)
	await _capture(out_dir.path_join("02_all_12_ice_shapes_gallery.png"))
	showcase_layer.queue_free()
	await _wait_frames(4)

	# Shot 3: 4 Merge Stages & Progressive Colors (Icy Blue -> Turquoise -> Lavender-Purple -> Golden-White Royal)
	var stage_layer := CanvasLayer.new()
	stage_layer.layer = 50
	var stage_show := Node2D.new()
	var bg2 := ColorRect.new()
	bg2.size = Vector2(540, 960)
	bg2.color = Color("#133356")
	stage_show.add_child(bg2)
	var stage_defs := [
		{"words": PackedStringArray(["Glacier"]), "form": "word", "pos": Vector2(150, 260), "shape": 4},
		{"words": PackedStringArray(["Glacier", "Snowfall"]), "form": "stack", "pos": Vector2(390, 260), "shape": 6},
		{"words": PackedStringArray(["Glacier", "Snowfall", "Frostbite"]), "form": "stack", "pos": Vector2(150, 590), "shape": 9},
		{"words": PackedStringArray(["A", "B", "C", "D"]), "form": "category_pop", "pos": Vector2(390, 590), "shape": 10, "title": "Winter Magic"},
	]
	for sidx in stage_defs.size():
		var sd: Dictionary = stage_defs[sidx]
		var sblk := BubbleEntity.new()
		sblk.position = sd["pos"]
		stage_show.add_child(sblk)
		sblk.setup_from_data({
			"id": 8100 + sidx,
			"words": sd["words"],
			"set_id": "stage_demo",
			"form": sd["form"],
		}, {"required_size": 4}, 56.0)
		sblk.apply_appearance_profile(WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK)
		sblk.set_ice_shape(int(sd["shape"]))
		if sd.has("title"):
			sblk.set_display_override(str(sd["title"]))
			sblk._set_shader_float(0.45, "shatter_progress")
	stage_layer.add_child(stage_show)
	main.add_child(stage_layer)
	await _wait_frames(10)
	await _capture(out_dir.path_join("03_all_4_merge_stages.png"))
	stage_layer.queue_free()
	await _wait_frames(4)

	# Shot 4: Combo Mechanics (Mystery Capsule + Animal Rescue + Chain Lock compatibility + Hint pulse)
	var combo_lvl := 59
	for li in range(59, 130):
		var ld: Dictionary = LevelRepository.get_level(li)
		var caps_v: Variant = ld.get("capsules", [])
		var has_caps := (caps_v is Array and not (caps_v as Array).is_empty())
		var res_v: Variant = ld.get("rescue", {})
		var has_res := res_v is Dictionary and bool((res_v as Dictionary).get("enabled", false))
		if has_caps and has_res:
			combo_lvl = li
			break
	main.call("start_level", combo_lvl)
	await _wait_frames(95)
	bc.execute_booster_lightbulb()
	await _wait_frames(12)
	await _capture(out_dir.path_join("04_combo_mechanics.png"))

	# Performance benchmark over 120 rendered physics + shader frames on Frost Valley
	var frame_dts: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _f in 120:
		await process_frame
		var now_us := Time.get_ticks_usec()
		frame_dts.append(float(now_us - prev_us) / 1000.0)
		prev_us = now_us
	frame_dts.sort()
	var sum_ms := 0.0
	for ms in frame_dts:
		sum_ms += ms
	var avg_ms := sum_ms / float(frame_dts.size())
	var p95_ms := frame_dts[int(float(frame_dts.size()) * 0.95)]
	print("QA_PERF_FROST_VALLEY avg_frame_ms=%.2f p95_frame_ms=%.2f est_fps=%.1f" % [avg_ms, p95_ms, 1000.0 / maxf(avg_ms, 0.1)])

	# Shot 5: Tablet viewport 900x1200 layout
	root.size = Vector2i(900, 1200)
	main.call("start_level", 1)
	await _wait_frames(85)
	await _capture(out_dir.path_join("05_tablet_layout.png"))


func _run_movie_demo() -> void:
	# Start Level 2 on Frost Valley so falling blocks trigger authentic ice_collide + ice_land audio
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(4)
	main.call("start_level", 1)
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	await _wait_frames(80)

	var by_set := _find_match_group(bc)
	var keys := by_set.keys()
	var g0: Array = by_set[keys[0]]
	var g1: Array = by_set[keys[1]] if keys.size() > 1 else g0

	# 1. Pickup & free drop into open space -> ice_grab, fall, floor/block ice_collide + ice_land!
	var lift_ent := bc.get_bubble_entity(int(g0[0]))
	if lift_ent != null:
		bc.call("_begin_pointer", bc.to_global(lift_ent.position), 0)
		await _wait_frames(12)
		var drop_pos := Vector2(bc.play_bounds.position.x + 88.0, bc.play_bounds.position.y + 85.0)
		bc.call("_move_pointer", bc.to_global(drop_pos), 0)
		await _wait_frames(12)
		bc.call("_end_pointer", bc.to_global(drop_pos), 0)
		await _wait_frames(42)

	# 2. Invalid merge attempt -> ice_grab, hard ice knock (ice_reject), red flash, safe return!
	var diff_a := bc.get_bubble_entity(int(g0[0]))
	var diff_b := bc.get_bubble_entity(int(g1[0]))
	if diff_a != null and diff_b != null:
		bc.call("_begin_pointer", bc.to_global(diff_a.position), 0)
		await _wait_frames(10)
		bc.call("_move_pointer", bc.to_global(diff_b.position), 0)
		await _wait_frames(12)
		bc.call("_end_pointer", bc.to_global(diff_b.position), 0)
		await _wait_frames(45)

	# 3. Stage 2 (Fused) -> Stage 3 (Charged) -> Stage 4 (Royal Ice Block) -> Crack -> Shatter!
	var keep_id := int(g0[0])
	for idx in range(1, g0.size()):
		var src_ent := bc.get_bubble_entity(int(g0[idx]))
		var dst_ent := bc.get_bubble_entity(keep_id)
		if src_ent != null and dst_ent != null:
			bc.call("_begin_pointer", bc.to_global(src_ent.position), 0)
			await _wait_frames(8)
			bc.call("_move_pointer", bc.to_global(dst_ent.position), 0)
			await _wait_frames(10)
			bc.call("_end_pointer", bc.to_global(dst_ent.position), 0)
		else:
			bc._attempt_merge(keep_id, int(g0[idx]))
		await _wait_frames(38 if idx < g0.size() - 1 else 130)

	# Let shattered shards scatter & remaining ice blocks fall and settle cleanly
	await _wait_frames(75)
	print("ROUNDED_ICE_MOVIE_DONE")
