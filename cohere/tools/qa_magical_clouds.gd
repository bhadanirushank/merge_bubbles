extends SceneTree

## OpenGL 3.3 Movie Maker & Contact Sheet QA for Heaven Kingdom Magical Clouds:
## Captures all 12 cloud silhouettes, 4 merge stages, soft collisions/landings/merges/dissolve
## with audible Heaven cloud SFX, Chain Lock + Animal Rescue + Celestial Lotus Capsule
## compatibility, second Heaven territory, and 800x1280 tablet layout.

const SAVE_PATH := "user://qa_magical_clouds_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(abs_path: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _drag_merge(bc: BoardController, id_a: int, id_b: int, steps: int = 8) -> void:
	var ea := bc.get_bubble_entity(id_a)
	var eb := bc.get_bubble_entity(id_b)
	if ea == null or eb == null:
		return
	bc.call("_begin_pointer", bc.to_global(ea.position), 0)
	await _wait_frames(3)
	for s in steps:
		var p := ea.position.lerp(eb.position, float(s + 1) / float(steps))
		bc.call("_move_pointer", bc.to_global(p), 0)
		await process_frame
	bc.call("_end_pointer", bc.to_global(eb.position), 0)
	await _wait_frames(18)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/heaven_magical_clouds")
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
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["unlocked_level"] = 2350
		st["selected_theme"] = "heaven_cloud_garden"
		st["selected_mascot"] = "mascot_heaven_angel_bunny"
		st["music"] = false
		st["sfx"] = true
		gm.set("state", st)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var app := packed.instantiate()
	root.add_child(app)
	await _wait_frames(12)

	var bc: BoardController = app.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = app.get_node("UILayer/Modals") as Modals
	var shots: Array[Image] = []

	# 1. Start Heaven Cloud Garden on Level 1 (8 clean words) to showcase 12 shapes + live physics + audio
	gm.call("select_theme", "heaven_cloud_garden")
	app.call("start_level", 0)
	modals.close_all()
	await _wait_frames(38)

	# Temporarily spawn a showcase grid of all 12 Magical Cloud shapes over the live Heaven sky
	var shape_names := ["Puff", "Oval", "Twin", "Crown", "Heart", "Float", "Nimbus", "Layer", "Moon", "Wisp", "Clover", "Angel"]
	var grid_nodes: Array[BubbleEntity] = []
	for s_idx in 12:
		var ge := BubbleEntity.new()
		ge.set_cloud_shape(s_idx)
		ge.apply_appearance_profile(WordObjectProfile.PROFILE_MAGICAL_CLOUD)
		ge.setup_from_data({"id": 500 + s_idx, "words": PackedStringArray([shape_names[s_idx]]), "set_id": "show", "form": "word"}, {"required_size": 4}, 44.0)
		ge.position = Vector2(102.0 + float(s_idx % 3) * 168.0, 220.0 + float(s_idx / 3) * 145.0)
		app.get_node("BoardLayer").add_child(ge)
		grid_nodes.append(ge)
	await _wait_frames(12)
	var sh_grid := await _snap(screens_dir.path_join("01_all_12_cloud_shapes.png"))
	if sh_grid != null:
		shots.append(sh_grid)
	for gn in grid_nodes:
		gn.queue_free()
	await _wait_frames(4)

	# 2. Show 4-Stage Color Progression cleanly (1w Pearl, 2w Sky, 3w Lavender, 4w Royal Gold)
	var stage_nodes: Array[BubbleEntity] = []
	var st_defs := [
		{"w": PackedStringArray(["Angel"]), "form": "word", "sid": 0, "pos": Vector2(115, 310)},
		{"w": PackedStringArray(["Cloud", "Sky"]), "form": "stack", "sid": 2, "pos": Vector2(360, 310)},
		{"w": PackedStringArray(["Halo", "Star", "Wing"]), "form": "stack", "sid": 3, "pos": Vector2(150, 505)},
		{"w": PackedStringArray(["HEAVEN"]), "form": "category_pop", "sid": 11, "pos": Vector2(375, 505)},
	]
	for k in st_defs.size():
		var sd: Dictionary = st_defs[k]
		var se := BubbleEntity.new()
		se.set_cloud_shape(int(sd["sid"]))
		se.apply_appearance_profile(WordObjectProfile.PROFILE_MAGICAL_CLOUD)
		var f_str := str(sd["form"])
		se.setup_from_data({"id": 600 + k, "words": sd["w"], "set_id": "st", "form": f_str}, {"required_size": 4}, 50.0)
		if f_str == "category_pop":
			se.set_display_override("CELESTIAL")
			se._mat.set_shader_parameter("stage_blend", 4.0)
			se._mat.set_shader_parameter("prev_stage_blend", 4.0)
		se.position = sd["pos"]
		app.get_node("BoardLayer").add_child(se)
		stage_nodes.append(se)
	await _wait_frames(12)
	var sh_stages := await _snap(screens_dir.path_join("02_four_merge_stages.png"))
	if sh_stages != null:
		shots.append(sh_stages)
	for sn in stage_nodes:
		sn.queue_free()
	await _wait_frames(4)

	# 3. Live Gameplay & Audible Sound Showcase (Level 1 + Fruits/Animals merges + invalid reject + dissolve)
	app.call("start_level", 0)
	modals.close_all()
	await _wait_frames(42)

	# Pick up and drop a cloud near another to trigger audible collision & soft landing
	var pick_a: BubbleEntity = bc.get_bubble_entity(1)
	if pick_a != null:
		bc.call("_begin_pointer", bc.to_global(pick_a.position), 0)
		await _wait_frames(6)
		var drop_high := Vector2(pick_a.position.x + 24.0, bc.play_bounds.position.y + 160.0)
		for st_i in 6:
			bc.call("_move_pointer", bc.to_global(pick_a.position.lerp(drop_high, float(st_i + 1) / 6.0)), 0)
			await process_frame
		bc.call("_end_pointer", bc.to_global(drop_high), 0)
		await _wait_frames(38)
	var sh_live1 := await _snap(screens_dir.path_join("03_live_stage1_gameplay.png"))
	if sh_live1 != null:
		shots.append(sh_live1)

	# Invalid merge attempt (Apple id=1 onto Dog id=5) -> gentle blush flash + soft reject SFX
	await _drag_merge(bc, 1, 5, 7)
	await _wait_frames(6)
	var sh_reject := await _snap(screens_dir.path_join("04_invalid_reject_blush.png"))
	if sh_reject != null:
		shots.append(sh_reject)
	await _wait_frames(16)

	# Valid Stage 2 (2w sky-blue glow) & Stage 3 (3w lavender-blush) merges
	await _drag_merge(bc, 1, 2, 8)
	await _wait_frames(12)
	await _drag_merge(bc, 1, 3, 8)
	await _wait_frames(12)
	var sh_m23 := await _snap(screens_dir.path_join("05_merged_clouds_stage2_3.png"))
	if sh_m23 != null:
		shots.append(sh_m23)

	# Complete category (id 1 + id 4) -> Royal Cloud + golden dissolve + cloud puffs & stars + chime SFX
	await _drag_merge(bc, 1, 4, 8)
	await _wait_frames(18)
	var sh_royal := await _snap(screens_dir.path_join("06_royal_cloud_completion.png"))
	if sh_royal != null:
		shots.append(sh_royal)
	await _wait_frames(46)

	# 4. Compatibility: Level 18 (Animal Rescue + Celestial Lotus Mystery Capsule) + Level 15 (Chain Lock + Rescue) in Rainbow Sanctuary
	gm.call("select_theme", "heaven_rainbow_sanctuary")
	app.call("start_level", 14) # Level 15 (Chain Lock + Animal Rescue + Magical Clouds)
	modals.close_all()
	await _wait_frames(48)
	var sh_chain_rescue := await _snap(screens_dir.path_join("07_heaven_chain_rescue_compat.png"))
	if sh_chain_rescue != null:
		shots.append(sh_chain_rescue)

	gm.call("select_theme", "heaven_moon_palace")
	app.call("start_level", 17) # Level 18 (Celestial Lotus Mystery Capsule + Rescue)
	modals.close_all()
	await _wait_frames(48)
	var sh_capsule := await _snap(screens_dir.path_join("08_heaven_moon_capsule_compat.png"))
	if sh_capsule != null:
		shots.append(sh_capsule)

	# 5. Tablet 800x1280 layout check
	root.size = Vector2i(800, 1280)
	if win != null:
		win.size = Vector2i(800, 1280)
		win.content_scale_size = Vector2i(800, 1280)
	gm.call("select_theme", "heaven_celestial_lotus")
	app.call("start_level", 14)
	modals.close_all()
	await _wait_frames(42)
	var sh_tablet := await _snap(screens_dir.path_join("09_tablet_800x1280_heaven.png"))
	if sh_tablet != null:
		shots.append(sh_tablet)

	# Build 3x3 contact sheet
	if not shots.is_empty():
		var tw := 360
		var th := 640
		var pad := 16
		var cols := 3
		var rows := int(ceil(float(shots.size()) / float(cols)))
		var sheet := Image.create(cols * tw + (cols + 1) * pad, rows * th + (rows + 1) * pad, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.10, 0.09, 0.18, 1.0))
		for idx in shots.size():
			var thumb := shots[idx].duplicate() as Image
			thumb.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			var c := idx % cols
			var r := idx / cols
			var dst := Vector2i(pad + c * (tw + pad), pad + r * (th + pad))
			sheet.blit_rect(thumb, Rect2i(0, 0, tw, th), dst)
		sheet.save_png(rep_dir.path_join("magical_clouds_sheet.png"))

	app.queue_free()
	await _wait_frames(4)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_MAGICAL_CLOUDS_OK count=%d" % shots.size())
	quit(0)
