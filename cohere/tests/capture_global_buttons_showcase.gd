extends SceneTree

## Multi-Screen UI & Button Visual Verification Harness.
## Captures Home, Gameplay HUD, Menu Settings, Theme Gallery, World Map,
## Kingdom Trail, Victory, Level Failed, Shop, and Tablet (800x1280) views
## using OpenGL 3.3 and env var `BTN_CAP_DIR` (defaults to before/).

var _out_dir := ""


func _initialize() -> void:
	_out_dir = OS.get_environment("BTN_CAP_DIR")
	if _out_dir == "":
		_out_dir = ProjectSettings.globalize_path("res://../reports/global_button_redesign/before")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	await create_timer(maxf(float(frames) / 60.0, 0.08)).timeout
	for _i in 3:
		await process_frame


func _set_res(w: int, h: int) -> void:
	root.size = Vector2i(w, h)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(w, h)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for _i in 3:
		await process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_png(_out_dir.path_join(filename))
		print("BTN_SNAP ", filename)


func _run() -> void:
	await _set_res(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://qa_global_buttons_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 2480
		st["hearts"] = 4
		st["last_heart_refill_unix"] = now_u - 15
		st["current_level_index"] = 12
		st["unlocked_themes"] = all_ids
		st["completed_levels"] = {"1": 3, "2": 3, "3": 2, "4": 3, "5": 3}
		st["booster_unlocks"] = {"link": true, "lightbulb": true, "compass": false}
		st["boosters"] = {"link": 3, "lightbulb": 0, "compass": 0}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 15, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var splash := main.get_node("UILayer/SplashView") as SplashView
	var home := main.get_node("UILayer/HomeView") as HomeView
	var modals := main.get_node("UILayer/Modals") as Modals
	var hud := main.get_node("UILayer/GameHUD") as GameHUD

	splash.debug_jump_to_loading(0.8)
	await _wait_rendered(4)
	main.call("show_home")
	await _wait_rendered(16)
	await _snap("01_home_ocean.png")

	# 2. Menu Settings modal
	modals.show_menu_settings()
	await _wait_rendered(18)
	await _snap("03_menu_settings.png")
	modals.close_all()
	await _wait_rendered(4)

	# 3. Theme Gallery modal
	modals.show_themes_modal()
	await _wait_rendered(16)
	await _snap("04_gallery_themes.png")
	modals.close_all()
	await _wait_rendered(4)

	# 4. Shop modal
	modals.show_shop_modal()
	await _wait_rendered(16)
	await _snap("09_shop.png")
	modals.close_all()
	await _wait_rendered(4)

	# 5. World Map & Kingdom Trail
	main.call("show_world_map")
	await _wait_rendered(16)
	await _snap("05_world_map.png")

	main.call("show_kingdom_trail", "all", 13)
	await _wait_rendered(18)
	await _snap("06_kingdom_trail.png")

	# 6. Gameplay HUD
	main.call("start_level", 12)
	await _wait_rendered(20)
	hud.update_economy()
	await _wait_rendered(6)
	await _snap("02_gameplay_hud.png")

	# 7. Level Failed & Victory modals
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 13)
	await _wait_rendered(18)
	await _snap("08_level_failed.png")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_perfect_win_modal(13, {"stars": 3, "coin_reward": 50, "completed_count": 13}, func(_p: Vector2) -> void: pass)
	await _wait_rendered(18)
	await _snap("07_victory_win.png")
	modals.close_all()
	await _wait_rendered(4)

	# 8. Tablet (800x1280) Gameplay + In-Game Settings
	await _set_res(800, 1280)
	hud.apply_safe_area(root)
	await _wait_rendered(10)
	modals.show_in_game_settings(func() -> void: pass, func() -> void: pass)
	await _wait_rendered(18)
	await _snap("10_tablet_in_game_settings.png")

	quit(0)
