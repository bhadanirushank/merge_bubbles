extends SceneTree

## Multi-resolution UI & screen capture runner (never exported).
## Invoked by `scripts/capture.sh <phase>` with `--out=<dir> --size=<WxH>`.
## Phase 0/1: captures Home, Settings, Shop, Map, Gameplay L9.
## Phase 2: captures UI Gallery across realms, Easy-Read 130%, and safe-area BottomSheet.

const SAVE_PATH := "user://qa_capture_runner_save.json"


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(out_dir: String, fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(fname))


func _parse_args() -> Dictionary:
	var out_dir := "res://docs/captures/phase-0"
	var w := 390
	var h := 844
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--size="):
			var parts := a.substr(7).split("x")
			if parts.size() == 2:
				w = int(parts[0])
				h = int(parts[1])
	return {
		"out_raw": out_dir,
		"out_dir": ProjectSettings.globalize_path(out_dir),
		"w": w,
		"h": h,
	}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var cfg := _parse_args()
	var out_raw: String = str(cfg["out_raw"])
	var out_dir: String = str(cfg["out_dir"])
	var w: int = int(cfg["w"])
	var h: int = int(cfg["h"])
	var size_tag := "%dx%d" % [w, h]
	DirAccess.make_dir_recursive_absolute(out_dir)

	root.size = Vector2i(w, h)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(w, h)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)

	if out_raw.find("phase-2") >= 0:
		await _run_phase_2_gallery(out_dir, size_tag, w, h)
		return

	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
	st["current_level_index"] = 8
	st["highest_unlocked_index"] = 8
	st["coins"] = 2125
	st["boosters"] = {"link": 2, "lightbulb": 2, "compass": 2, "hammer": 2}
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	gm.set("state", st)
	gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(8)

	var modals := main.get_node("UILayer/Modals") as Modals

	main.call("show_home")
	await _wait_frames(18)
	await _snap(out_dir, "home_%s.png" % size_tag)

	modals.show_menu_settings()
	await _wait_frames(12)
	await _snap(out_dir, "popup_settings_%s.png" % size_tag)
	modals.close_all()
	await _wait_frames(6)

	modals.show_shop_modal()
	await _wait_frames(12)
	await _snap(out_dir, "popup_shop_%s.png" % size_tag)
	modals.close_all()
	await _wait_frames(6)

	main.call("show_kingdom_trail", "all", 9)
	await _wait_frames(22)
	await _snap(out_dir, "map_%s.png" % size_tag)

	main.call("start_level", 8)
	modals.close_all()
	await _wait_frames(32)
	await _snap(out_dir, "gameplay_%s.png" % size_tag)

	main.queue_free()
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_2_gallery(out_dir: String, size_tag: String, w: int, h: int) -> void:
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var acc := root.get_node_or_null("/root/AccessibilityService")
	var packed := load("res://tools/ui_gallery.tscn") as PackedScene
	var gallery := packed.instantiate() as Control
	gallery.size = Vector2(w, h)
	root.add_child(gallery)
	var top_in := 24 if w >= 900 else 47
	var bot_in := 20 if w >= 900 else 34
	gallery.call("set_viewport_size_override", Vector2(w, h))
	gallery.call("set_debug_safe_insets", top_in, bot_in, 0, 0)

	# 1. Ocean default
	if acc != null:
		acc.call("set_easy_read", false)
		acc.call("set_text_scale", 100)
		acc.call("set_colorblind_patterns", false)
	gallery.call("set_realm", "ocean")
	await _wait_frames(10)
	await _snap(out_dir, "gallery_ocean_%s.png" % size_tag)

	# 2. Fire realm
	gallery.call("set_realm", "fire")
	await _wait_frames(10)
	await _snap(out_dir, "gallery_fire_%s.png" % size_tag)

	# 3. Easy-Read + 130% text scale + colorblind patterns (Heaven)
	if acc != null:
		acc.call("set_easy_read", true)
		acc.call("set_text_scale", 130)
		acc.call("set_colorblind_patterns", true)
	gallery.call("set_realm", "heaven")
	await _wait_frames(10)
	await _snap(out_dir, "gallery_easyread_130_%s.png" % size_tag)

	# 4. Safe-area BottomSheet open (Ice)
	if acc != null:
		acc.call("set_easy_read", false)
		acc.call("set_text_scale", 100)
		acc.call("set_colorblind_patterns", false)
	gallery.call("set_realm", "ice")
	gallery.call("open_demo_sheet")
	await _wait_frames(10)
	await _snap(out_dir, "gallery_sheet_ice_%s.png" % size_tag)

	gallery.queue_free()
	await _wait_frames(6)
	print("CAPTURE_RUNNER_PHASE2_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)
