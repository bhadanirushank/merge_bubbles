extends SceneTree

## Automated Regression Suite for Commercial UI & Sub-Screens (Section 49):
## Covers Splash -> Home navigation, Home HUD counters, Locked Leaderboard feedback,
## Settings toggles + persistence, Theme Grid selection/lock/persistence, Quit flow
## (cancel vs single-life deduct + failed modal), Retry, Modal input blocking,
## and rapid double-press protection.

const SAVE_PATH := "user://test_premium_ui_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("PREMIUM_UI_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 1500
		st["hearts"] = 4
		st["last_heart_refill_unix"] = now_u - 3
		st["unlocked_themes"] = ["ocean_coral_lagoon", "ocean_lost_atlantis"]
		st["completed_levels"] = {"0": 1}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 3, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.08)

	var splash := main.get_node("UILayer/SplashView") as SplashView
	var home := main.get_node("UILayer/HomeView") as HomeView
	var modals := main.get_node("UILayer/Modals") as Modals
	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# 1. Splash -> Home
	_check(str(main.get("current_screen")) == "splash", "Starts on splash screen")
	splash.debug_jump_to_loading(0.75)
	await _wait_seconds(0.05)
	main.call("show_home")
	await _wait_seconds(0.08)
	_check(str(main.get("current_screen")) == "home" and home.visible, "Transitions cleanly to HomeView")
	_check((home.get("_coins_lbl") as Label).text == "1500", "Home coins display real GameManager state")
	_check((home.get("_hearts_lbl") as Label).text == "4", "Home hearts display real GameManager state")

	# 2. Verify Explorer Hub / Leaderboard shortcuts removed cleanly from HomeView
	_check(home.find_child("ProfileButton", true, false) == null, "Explorer Hub button removed cleanly from HomeView")
	_check(home.find_child("LeaderboardButton", true, false) == null, "Leaderboard button removed cleanly from HomeView")
	_check(home.find_child("AdventureMapButton", true, false) != null and home.find_child("GalleryButton", true, false) != null, "Gallery and AdventureMap remain present on HomeView")

	# 3. Home Navigation & Menu Settings toggles + persistence
	var gear_btn := home.find_child("HomeSettingsButton", true, false) as BaseButton
	_check(gear_btn != null, "HomeSettingsButton exists")
	gear_btn.emit_signal("pressed")
	await _wait_seconds(0.28)
	_check(modals.has_open_modal(), "Menu settings modal opens")
	var tog_music := modals.find_child("Toggle_music", true, false) as BaseButton
	var tog_sfx := modals.find_child("Toggle_sfx", true, false) as BaseButton
	var tog_hap := modals.find_child("Toggle_haptics", true, false) as BaseButton
	_check(tog_music != null and tog_sfx != null and tog_hap != null, "Settings exposes Music, SFX, and Haptics circular toggles")
	var before_m := bool(gm.call("get_setting", "music", true))
	tog_music.emit_signal("pressed")
	_check(bool(gm.call("get_setting", "music", true)) == (not before_m), "Music toggle updates GameManager state")
	tog_sfx.emit_signal("pressed")
	tog_hap.emit_signal("pressed")
	_check(not bool(gm.call("get_setting", "sfx", true)) and not bool(gm.call("get_setting", "haptics", true)), "SFX & Haptics toggles persist state")
	# Restore audio flags cleanly
	tog_music.emit_signal("pressed")
	tog_sfx.emit_signal("pressed")
	tog_hap.emit_signal("pressed")

	# 4. Theme Screen navigation, unlocked selection persistence & locked feedback
	modals.show_themes_modal()
	await _wait_seconds(0.26)
	var theme_buttons := modals.find_children("", "Button", true, false)
	var unlocked_btn: Button = null
	var locked_btn: Button = null
	for tb in theme_buttons:
		if str((tb as Control).name) == "ModalCloseButton":
			continue
		if tb.custom_minimum_size.y >= 120.0:
			for lbl in tb.find_children("", "Label", true, false):
				if (lbl as Label).text == "Lost Atlantis":
					unlocked_btn = tb as Button
				elif (lbl as Label).text == "Jellyfish Forest":
					locked_btn = tb as Button
	_check(unlocked_btn != null and locked_btn != null, "Theme grid renders unlocked & locked Ocean portrait cards")
	if unlocked_btn != null:
		unlocked_btn.emit_signal("pressed")
		await _wait_seconds(0.05)
		_check(str(gm.call("get_selected_theme")) == "ocean_lost_atlantis", "Selecting unlocked Lost Atlantis theme persists in GameManager")
	if locked_btn != null:
		locked_btn.emit_signal("pressed")
		await _wait_seconds(0.05)
		_check(str(gm.call("get_selected_theme")) == "ocean_lost_atlantis", "Locked theme tap must NOT overwrite active theme")
	modals.close_all()
	await _wait_seconds(0.05)

	# 5. Play -> In-Game Settings -> Quit Confirmation (cancel preserves life; confirm deducts 1 life & opens Level Failed)
	var play_btn := home.find_child("PlayLevelButton", true, false) as BaseButton
	play_btn.emit_signal("pressed")
	await _wait_seconds(0.18)
	_check(str(main.get("current_screen")) == "game", "Play button launches Level 1")

	main.call("_on_in_game_settings")
	await _wait_seconds(0.28)
	_check(bool(bc.get("_input_locked")), "Modal input blocking locks board while settings open")
	# Duplicate open guard check
	var stack_before := (modals.get("_stack") as Array).size()
	main.call("_on_in_game_settings")
	_check((modals.get("_stack") as Array).size() == stack_before, "Duplicate modal open prevented")

	var quit_lvl_btn := modals.find_child("QuitLevelButton", true, false) as BaseButton
	_check(quit_lvl_btn != null, "In-game settings displays Quit Level button")
	quit_lvl_btn.emit_signal("pressed")
	await _wait_seconds(0.28)

	# Cancel Quit via ModalCloseButton -> hearts must remain 4
	var hearts_pre_cancel := int(gm.call("get_hearts"))
	var close_btns := modals.find_children("ModalCloseButton", "Button", true, false)
	_check(close_btns.size() >= 1, "Quit confirmation has close button")
	(close_btns.back() as BaseButton).emit_signal("pressed")
	await _wait_seconds(0.20)
	_check(int(gm.call("get_hearts")) == hearts_pre_cancel, "Canceling Quit does NOT deduct life")

	# Re-open Quit Confirmation & rapid double-tap ConfirmQuitButton -> deducts EXACTLY 1 life & opens Level Failed
	quit_lvl_btn = modals.find_child("QuitLevelButton", true, false) as BaseButton
	quit_lvl_btn.emit_signal("pressed")
	await _wait_seconds(0.28)
	var confirm_quit := modals.find_child("ConfirmQuitButton", true, false) as BaseButton
	_check(confirm_quit != null, "ConfirmQuitButton exists")
	confirm_quit.emit_signal("pressed")
	confirm_quit.emit_signal("pressed") # Rapid double tap!
	await _wait_seconds(0.28)
	_check(int(gm.call("get_hearts")) == hearts_pre_cancel - 1, "Confirming Quit deducts exactly 1 heart even under rapid double tap")

	var retry_btn := modals.find_child("FailedRetryButton", true, false) as BaseButton
	_check(retry_btn != null, "Confirming Quit transitions cleanly into Level Failed popup with Retry button")
	retry_btn.emit_signal("pressed")
	await _wait_seconds(0.20)
	_check(str(main.get("current_screen")) == "game" and not modals.has_open_modal(), "Retry restarts active level cleanly and clears modals")

	main.queue_free()
	await _wait_seconds(0.06)
	var abs_test := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_test)
	if FileAccess.file_exists(SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(abs_test + ".bak")

	print("PREMIUM_UI_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed > 0:
		quit(1)
		return
	print("PREMIUM_UI_OK")
	quit(0)
