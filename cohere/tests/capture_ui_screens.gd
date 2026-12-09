extends SceneTree

## Deterministic OpenGL 3.3 UI Screenshot Capture Harness (Section 47).
## Captures every UI screen & popup cleanly using isolated test save data.
## Env vars:
##   UI_CAP_OUT    : Output directory (absolute path)
##   UI_CAP_PREFIX : Filename prefix ("before_" or "after_")
##   UI_CAP_W      : Viewport width (default 540)
##   UI_CAP_H      : Viewport height (default 960)
##   UI_CAP_ONLY   : Optional comma-separated subset of screens

var _out_dir: String = ""
var _prefix: String = "before_"
var _w: int = 540
var _h: int = 960
var _only: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	var env_dir := OS.get_environment("UI_CAP_OUT")
	if env_dir != "":
		_out_dir = env_dir
	else:
		_out_dir = ProjectSettings.globalize_path("res://../reports/premium_ui_reconstruction/before_frames")
	var env_pref := OS.get_environment("UI_CAP_PREFIX")
	if env_pref != "":
		_prefix = env_pref
	var ew := OS.get_environment("UI_CAP_W")
	var eh := OS.get_environment("UI_CAP_H")
	if ew != "" and int(ew) > 0:
		_w = int(ew)
	if eh != "" and int(eh) > 0:
		_h = int(eh)
	var eo := OS.get_environment("UI_CAP_ONLY")
	if eo != "":
		_only = eo.split(",", false)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


func _should_capture(tag: String) -> bool:
	if _only.is_empty():
		return true
	return _only.has(tag)


func _wait_rendered(frames: int = 8) -> void:
	var secs: float = maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 3:
		await process_frame


func _snap(tag: String) -> void:
	if not _should_capture(tag):
		return
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		var path := _out_dir.path_join("%s%s.png" % [_prefix, tag])
		img.save_png(path)
		print("UI_SNAP ", tag, " -> ", path)


func _run() -> void:
	root.size = Vector2i(_w, _h)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(_w, _h)
		win.content_scale_size = Vector2i(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://ui_capture_isolated_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 1500
		st["hearts"] = 4
		st["last_heart_refill_unix"] = now_u - 3
		st["current_level_index"] = 0
		st["completed_levels"] = {}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 3, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(4)

	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var splash: Control = main.get_node("UILayer/SplashView") as Control

	# 1. Publisher / Splash (early & loading phase)
	main.call("show_splash", 3.0)
	await _wait_rendered(22)
	await _snap("splash_intro")
	if splash.has_method("debug_jump_to_loading"):
		splash.call("debug_jump_to_loading", 0.68)
		await _wait_rendered(6)
	else:
		await _wait_rendered(36)
	await _snap("loading")

	# 2. Home screen
	main.call("show_home")
	await _wait_rendered(20)
	await _snap("home")

	# 3. Home locked leaderboard toast feedback
	main.call("_on_leaderboard_pressed")
	await _wait_rendered(14)
	await _snap("locked_leaderboard")
	modals.close_all()

	# 4. Home popups & theme screen
	modals.show_menu_settings()
	await _wait_rendered(18)
	await _snap("menu_settings")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_themes_modal()
	await _wait_rendered(18)
	await _snap("themes")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_gallery_modal()
	await _wait_rendered(18)
	await _snap("gallery")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_lives_modal()
	await _wait_rendered(18)
	await _snap("lives")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_shop_modal()
	await _wait_rendered(18)
	await _snap("shop")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_daily_spin_modal()
	await _wait_rendered(18)
	await _snap("daily_spin")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_profile_modal()
	await _wait_rendered(18)
	await _snap("profile")
	modals.close_all()
	await _wait_rendered(4)

	# 5. Gameplay & In-game popups
	main.call("start_level", 0)
	await _wait_rendered(75)
	await _snap("gameplay")

	main.call("_on_in_game_settings")
	await _wait_rendered(18)
	await _snap("in_game_settings")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_quit_confirm_modal(func() -> void: pass, func() -> void: pass)
	await _wait_rendered(18)
	await _snap("quit_confirm")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_out_of_moves_modal(func(_m: int) -> void: pass, func() -> void: pass)
	await _wait_rendered(18)
	await _snap("out_of_moves")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 1)
	await _wait_rendered(18)
	await _snap("level_failed")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_perfect_win_modal(1, {"coin_reward": 50, "completed_count": 1}, func(_p: Vector2) -> void: pass)
	await _wait_rendered(18)
	await _snap("perfect_win")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_reward_unlock_modal({"booster": "link", "amount": 1, "label": "Link"}, func() -> void: pass)
	await _wait_rendered(18)
	await _snap("reward_unlock")
	modals.close_all()
	await _wait_rendered(4)

	modals.show_mechanic_intro_modal("subcategories")
	await _wait_rendered(18)
	await _snap("subcategories")
	modals.close_all()
	await _wait_rendered(4)

	main.queue_free()
	await _wait_rendered(4)
	var abs_test := ProjectSettings.globalize_path("user://ui_capture_isolated_save.json")
	if FileAccess.file_exists("user://ui_capture_isolated_save.json"):
		DirAccess.remove_absolute(abs_test)
	print("UI_CAPTURE_OK")
	quit(0)
