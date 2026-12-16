extends SceneTree

## Renders OpenGL 3.3 visual verification screenshots and contact sheet for the
## early-introduction special mechanics rebalance under reports/special_mechanics_rebalance/.

const SAVE_PATH := "user://qa_spec_mech_rebalance_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _wait_settled(bc: BoardController, max_frames: int = 240) -> void:
	for _i in max_frames:
		await physics_frame
		if bc.is_board_settled():
			break
	await _wait_rendered(8)


func _snap(abs_path: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/special_mechanics_rebalance")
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
		st["unlocked_level"] = 2350
		gm.set("state", st)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var app := packed.instantiate()
	root.add_child(app)
	await _wait_rendered(12)

	var bc: BoardController = app.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = app.get_node("UILayer/Modals") as Modals
	var shots: Array[Image] = []

	var targets := [
		{"lid": 1, "close_modal": true, "fname": "l0001_normal_intro.png"},
		{"lid": 3, "close_modal": false, "fname": "l0003_chain_lock_tutorial.png"},
		{"lid": 6, "close_modal": false, "fname": "l0006_animal_rescue_tutorial.png"},
		{"lid": 9, "close_modal": false, "fname": "l0009_mystery_capsule_tutorial.png"},
		{"lid": 15, "close_modal": true, "fname": "l0015_first_double_feature.png"},
		{"lid": 18, "close_modal": true, "fname": "l0018_rescue_capsule_combo.png"},
		{"lid": 2350, "close_modal": true, "fname": "l2350_triple_feature_endgame.png"},
	]

	for t in targets:
		var lid: int = int(t["lid"])
		app.call("start_level", lid - 1)
		if bool(t["close_modal"]):
			modals.close_all()
		await _wait_settled(bc)
		var img := await _snap(screens_dir.path_join(str(t["fname"])))
		if img != null:
			shots.append(img)

	# Adventure Map trail around Levels 1-10 showing Chain (L3), Rescue (L6), Capsule (L9) badges
	app.call("show_kingdom_trail", "all", 6)
	await _wait_rendered(18)
	var map_img := await _snap(screens_dir.path_join("map_l01_l10_feature_badges.png"))
	if map_img != null:
		shots.append(map_img)

	# Preview Modal on Level 9 showing Mystery Capsule preview badge & mascot
	modals.show_map_level_preview(8, Callable())
	await _wait_rendered(14)
	var prev_img := await _snap(screens_dir.path_join("map_preview_l0009_capsule.png"))
	if prev_img != null:
		shots.append(prev_img)
	modals.close_all()

	# Build 3x3 contact sheet
	if not shots.is_empty():
		var tw := 360
		var th := 640
		var pad := 16
		var cols := 3
		var rows := int(ceil(float(shots.size()) / float(cols)))
		var sheet := Image.create(cols * tw + (cols + 1) * pad, rows * th + (rows + 1) * pad, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.08, 0.11, 0.17, 1.0))
		for idx in shots.size():
			var thumb := shots[idx].duplicate() as Image
			thumb.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			var c := idx % cols
			var r := idx / cols
			var dst := Vector2i(pad + c * (tw + pad), pad + r * (th + pad))
			sheet.blit_rect(thumb, Rect2i(0, 0, tw, th), dst)
		sheet.save_png(rep_dir.path_join("special_mechanics_sheet.png"))

	app.queue_free()
	await _wait_rendered(3)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_SPECIAL_MECHANICS_CAPTURES_OK count=%d" % shots.size())
	quit(0)
