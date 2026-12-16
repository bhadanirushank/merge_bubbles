extends SceneTree

## OpenGL 3.3 Visual Capture & Verification Harness for Redesigned Home Screen:
## Captures Ocean, Fire, Ice, and Heaven kingdoms plus narrow phone (390x844)
## and tablet (800x1280) responsive frames.

func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	await create_timer(maxf(float(frames) / 60.0, 0.08)).timeout
	for _i in 3:
		await process_frame


func _snap(out_dir: String, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		var path := out_dir.path_join(filename)
		img.save_png(path)
		print("HOME_SNAP ", filename)


func _set_viewport_res(w: int, h: int) -> void:
	root.size = Vector2i(w, h)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(w, h)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for _i in 3:
		await process_frame


func _run() -> void:
	var env_dir := OS.get_environment("HOME_CAP_OUT")
	var out_dir := env_dir if env_dir != "" else ProjectSettings.globalize_path("res://../reports/home_level_cta_refine/frames")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://qa_home_redesign_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 1500
		st["hearts"] = 4
		st["last_heart_refill_unix"] = now_u - 3
		st["current_level_index"] = 12 # Level 13 matches screenshot request
		st["unlocked_themes"] = all_ids
		st["completed_levels"] = {}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 3, now_u))
		gm.call("emit_all")

	await _set_viewport_res(540, 960)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var splash := main.get_node("UILayer/SplashView") as SplashView
	splash.debug_jump_to_loading(0.8)
	await _wait_rendered(4)
	main.call("show_home")
	await _wait_rendered(16)

	var home := main.get_node("UILayer/HomeView") as HomeView

	# 1. Ocean Kingdom (Phone 540x960, early Level 1 state)
	gm.call("select_theme", "ocean_coral_lagoon")
	home.refresh()
	home.apply_safe_area(root)
	await _wait_rendered(18)
	await _snap(out_dir, "home_ocean_phone.png")

	# 2. Narrow Phone (390x844, Ocean)
	await _set_viewport_res(390, 844)
	home.apply_safe_area(root)
	home.refresh()
	await _wait_rendered(10)
	await _snap(out_dir, "home_narrow_390.png")

	# Restore 540x960 and test Fire, Ice, Heaven at unlocked progression (Level 185+)
	await _set_viewport_res(540, 960)
	var st_adv: Dictionary = gm.get("state")
	st_adv["current_level_index"] = 12
	st_adv["hearts"] = 5
	st_adv["coins"] = 4820
	gm.set("state", st_adv)
	gm.set("_heart_state", HeartRules.init_with_data(5, 0, int(Time.get_unix_time_from_system())))
	gm.call("emit_all")

	# 3. Fire Kingdom (Ember Valley - Baby Fire Dragon)
	gm.call("select_theme", "fire_ember_valley")
	home.apply_safe_area(root)
	home.refresh()
	await _wait_rendered(22)
	await _snap(out_dir, "home_fire_phone.png")

	# 4. Ice Kingdom (Frost Valley - Baby Penguin)
	gm.call("select_theme", "ice_frost_valley")
	home.refresh()
	await _wait_rendered(22)
	await _snap(out_dir, "home_ice_phone.png")

	# 5. Heaven Kingdom (Cloud Garden - Angel Bunny)
	gm.call("select_theme", "heaven_cloud_garden")
	home.refresh()
	await _wait_rendered(22)
	await _snap(out_dir, "home_heaven_phone.png")

	# 6. Tablet Layout (800x1280, Heaven Angel Bunny)
	await _set_viewport_res(800, 1280)
	home.apply_safe_area(root)
	home.refresh()
	await _wait_rendered(14)
	await _snap(out_dir, "home_tablet_800.png")

	quit(0)
