extends SceneTree

## OpenGL 3.3 Visual QA Harness for Heaven Animals Batch 1:
## Captures Home screens across all 4 Heaven Batch 1 themes, Gallery cameo modal,
## Win/Fail/Splash states, Animal Rescue prison bubble, and Adventure Map Shrine/Trail
## into reports/heaven_animals_batch_1/.

const QA_SAVE_PATH := "user://qa_heaven_mascots_save.json"

const HEAVEN_THEMES := [
	{"tid": "heaven_cloud_garden",      "mid": "mascot_heaven_bunny"},
	{"tid": "heaven_golden_gates",      "mid": "mascot_heaven_pegasus"},
	{"tid": "heaven_floating_paradise", "mid": "mascot_heaven_unicorn"},
	{"tid": "heaven_celestial_lotus",   "mid": "mascot_heaven_swan"},
]


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 3:
		await process_frame


func _snap(abs_path: String = "") -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _build_sheet(imgs: Array[Image], cols: int, tw: int, th: int, pad: int, bg: Color, out_p: String) -> void:
	if imgs.is_empty():
		return
	var rows := int(ceil(float(imgs.size()) / float(cols)))
	var sheet := Image.create(pad * (cols + 1) + tw * cols, pad * (rows + 1) + th * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(bg)
	for i in imgs.size():
		var col := i % cols
		var row := i / cols
		var sc := imgs[i].duplicate() as Image
		sc.convert(Image.FORMAT_RGBA8)
		sc.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(sc, Rect2i(0, 0, tw, th), Vector2i(pad + col * (tw + pad), pad + row * (th + pad)))
	sheet.save_png(out_p)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/heaven_animals_batch_1")
	var screens_dir := rep_dir.path_join("screens")
	DirAccess.make_dir_recursive_absolute(screens_dir)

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
		st["selected_theme"] = "heaven_cloud_garden"
		st["coins"] = 2500
		st["hearts"] = 5
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var modals := main.get_node("UILayer/Modals") as Modals

	# 1. Home screens for all 4 Heaven Batch 1 mascots (4x1 sheet)
	var home_imgs: Array[Image] = []
	for idx in HEAVEN_THEMES.size():
		var tid: String = str(HEAVEN_THEMES[idx]["tid"])
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_rendered(24)
		home_imgs.append(await _snap(screens_dir.path_join("%02d_%s_home.png" % [idx + 1, tid])))
	_build_sheet(home_imgs, 4, 270, 480, 12, Color(0.11, 0.09, 0.20, 1.0), rep_dir.path_join("heaven_mascots_4_home_sheet.png"))

	# 2. UI Integration Sheet (Win, Fail, Splash, Gallery, Rescue, WorldMap)
	var int_imgs: Array[Image] = []

	gm.call("select_theme", "heaven_floating_paradise")
	main.call("show_home")
	await _wait_rendered(8)
	modals.show_perfect_win_modal(12, {"completed_count": 5, "coin_reward": 60}, func(_p: Variant = null) -> void: pass)
	await _wait_rendered(16)
	int_imgs.append(await _snap(screens_dir.path_join("05_win_unicorn.png")))
	modals.close_all()

	gm.call("select_theme", "heaven_celestial_lotus")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_rendered(14)
	int_imgs.append(await _snap(screens_dir.path_join("06_fail_swan.png")))
	modals.close_all()

	gm.call("select_theme", "heaven_golden_gates")
	main.call("show_splash", 4.0)
	var splash_v := main.get_node("UILayer/SplashView") as SplashView
	splash_v.debug_jump_to_loading(0.65)
	await _wait_rendered(14)
	int_imgs.append(await _snap(screens_dir.path_join("07_splash_pegasus.png")))

	main.call("show_home")
	await _wait_rendered(8)
	modals.show_themes_modal()
	await _wait_rendered(8)
	var h_filter := modals.find_child("FilterBtn_heaven", true, false) as BaseButton
	if h_filter != null:
		h_filter.emit_signal("pressed")
	await _wait_rendered(12)
	int_imgs.append(await _snap(screens_dir.path_join("08_gallery_cameos.png")))
	modals.close_all()

	# Animal Rescue board sample (Level 660 Celestial Lotus or Level 31 theme-scoped)
	gm.call("select_theme", "heaven_cloud_garden")
	main.call("start_level", 30)
	modals.close_all()
	await _wait_rendered(45)
	int_imgs.append(await _snap(screens_dir.path_join("09_rescue_bunny_board.png")))

	# World Map Hero Shrine (Heaven Sanctuary card)
	main.call("show_world_map")
	await _wait_rendered(14)
	int_imgs.append(await _snap(screens_dir.path_join("10_world_map_shrine.png")))

	_build_sheet(int_imgs, 3, 270, 480, 12, Color(0.11, 0.09, 0.20, 1.0), rep_dir.path_join("heaven_mascots_integrations_sheet.png"))

	# Re-build 4x5 poses sheet reflecting final warm-gold Win stars
	var cw := 200
	var pad := 12
	var pkeys := ["idle", "win", "sad", "sleep", "portrait"]
	var pose_sheet := Image.create(pad * 6 + cw * 5, pad * 5 + cw * HEAVEN_THEMES.size(), false, Image.FORMAT_RGBA8)
	pose_sheet.fill(Color(0.18, 0.14, 0.30, 1.0))
	for r_i in HEAVEN_THEMES.size():
		var mid_r := str(HEAVEN_THEMES[r_i]["mid"])
		for c_i in pkeys.size():
			var tex := MascotCatalog.load_pose_texture(mid_r, pkeys[c_i])
			if tex != null:
				var pimg := tex.get_image().duplicate() as Image
				pimg.convert(Image.FORMAT_RGBA8)
				pimg.resize(cw, cw, Image.INTERPOLATE_LANCZOS)
				pose_sheet.blend_rect(pimg, Rect2i(0, 0, cw, cw), Vector2i(pad + c_i * (cw + pad), pad + r_i * (cw + pad)))
	pose_sheet.save_png(rep_dir.path_join("heaven_mascots_5_poses_sheet.png"))

	main.queue_free()
	await _wait_rendered(3)
	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_HEAVEN_MASCOTS_OK")
	quit(0)
