extends SceneTree

## Records a real-time 30 FPS UI flow walkthrough covering:
## Publisher Splash -> Cosmic Loading -> Home Menu -> Locked Leaderboard Notice ->
## Theme Grid -> Home -> Level 1 -> In-Game Settings -> Quit Confirm -> Level Failed -> Retry.

func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://ui_flow_movie_save.json")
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
	await _wait_frames(3)

	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var home: HomeView = main.get_node("UILayer/HomeView") as HomeView

	# 1. Publisher Splash -> Cosmic Loading (~2.0s)
	main.call("show_splash", 1.8)
	await _wait_frames(64)

	# 2. Home Screen + Idle Mascot & Glass Bubble (~1.2s)
	main.call("show_home")
	await _wait_frames(38)

	# 3. Locked Leaderboard Feedback (~1.1s)
	main.call("_on_leaderboard_pressed")
	await _wait_frames(34)

	# 4. Theme Grid (~1.0s)
	modals.show_themes_modal()
	await _wait_frames(32)
	modals.close_top()
	await _wait_frames(14)

	# 5. Play Level 1 (~1.8s bubble drop + tutorial settle)
	var play_btn := home.find_child("PlayLevelButton", true, false) as BaseButton
	play_btn.emit_signal("pressed")
	await _wait_frames(58)

	# 6. In-Game Settings (~0.9s)
	main.call("_on_in_game_settings")
	await _wait_frames(28)

	# 7. Quit Level? Confirmation (~0.9s)
	var quit_lvl := modals.find_child("QuitLevelButton", true, false) as BaseButton
	quit_lvl.emit_signal("pressed")
	await _wait_frames(28)

	# 8. Confirm Quit -> Level Failed popup (~0.9s)
	var conf_quit := modals.find_child("ConfirmQuitButton", true, false) as BaseButton
	conf_quit.emit_signal("pressed")
	await _wait_frames(28)

	# 9. Retry Level (~1.0s)
	var retry_btn := modals.find_child("FailedRetryButton", true, false) as BaseButton
	retry_btn.emit_signal("pressed")
	await _wait_frames(32)

	main.queue_free()
	await _wait_frames(4)
	var abs_test := ProjectSettings.globalize_path("user://ui_flow_movie_save.json")
	if FileAccess.file_exists("user://ui_flow_movie_save.json"):
		DirAccess.remove_absolute(abs_test)
	quit(0)
