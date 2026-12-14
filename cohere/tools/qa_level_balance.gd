extends SceneTree

## Renders representative rebalanced levels into PNG screenshots and a clean 3x3 contact sheet
## under reports/level_difficulty_rebalance/ using an isolated temporary QA save.

const TARGET_LEVELS := [1, 2, 5, 11, 25, 100, 500, 1500, 2350]
const SAVE_PATH := "user://qa_level_balance_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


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

	var rep_dir := ProjectSettings.globalize_path("res://../reports/level_difficulty_rebalance")
	var screens_dir := rep_dir.path_join("screens")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	DirAccess.make_dir_recursive_absolute(screens_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(12)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	var shots: Array[Image] = []
	for lid in TARGET_LEVELS:
		main.call("start_level", lid - 1)
		modals.close_all()
		var guard := 0
		while not bc.is_board_settled() and guard < 180:
			await physics_frame
			guard += 1
		await _wait_rendered(10)
		var out_p := screens_dir.path_join("level_%04d.png" % lid)
		var img := await _snap(out_p)
		if img != null:
			shots.append(img)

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
		sheet.save_png(rep_dir.path_join("representative_levels_contact_sheet.png"))

	main.queue_free()
	await _wait_rendered(3)
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	print("QA_BALANCE_CAPTURES_OK count=%d" % shots.size())
	quit(0)
