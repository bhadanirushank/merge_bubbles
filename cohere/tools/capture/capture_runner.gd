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
	if out_raw.find("phase-3") >= 0:
		await _run_phase_3_shell(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-4") >= 0:
		await _run_phase_4_onboarding(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-5") >= 0:
		await _run_phase_5_voyage(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-6") >= 0:
		await _run_phase_6_gameplay(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-7") >= 0:
		await _run_phase_7_juice(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-8") >= 0:
		await _run_phase_8_difficulty_name_it(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-9") >= 0:
		await _run_phase_9_ark(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-10") >= 0:
		await _run_phase_10_daily_journal(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-11") >= 0:
		await _run_phase_11_a11y_l10n(out_dir, size_tag, w, h)
		return
	if out_raw.find("phase-12") >= 0:
		await _run_phase_12_polish(out_dir, size_tag, w, h)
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


func _run_phase_3_shell(out_dir: String, size_tag: String, w: int, h: int) -> void:
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["current_level_index"] = 8
	st["highest_unlocked_index"] = 8
	st["completed_levels"] = {"1": true, "2": true, "3": true, "4": true, "5": true, "6": true, "7": true, "8": true}
	st["level_stars"] = {"1": 3, "2": 3, "3": 2, "4": 3, "5": 3, "6": 2, "7": 3, "8": 3}
	st["coins"] = 2125
	st["discovered_categories"] = ["Fruits", "Animals", "Colors", "Planets"]
	st["roster"] = ["ocean_coral_lagoon"]
	st["companion"] = "ocean_coral_lagoon"
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	# 1. Splash
	var splash := (load("res://ark/ui/screens/splash/ark_splash.tscn") as PackedScene).instantiate() as Control
	var host := Control.new()
	host.size = Vector2(w, h)
	root.add_child(host)
	host.add_child(splash)
	splash.call("on_enter", {"duration_sec": 1.2})
	splash.set_process(false)
	await _wait_frames(8)
	await _snap(out_dir, "splash_%s.png" % size_tag)
	splash.queue_free()

	# 2. Loader
	var loader := (load("res://ark/ui/screens/loader/ark_loader.tscn") as PackedScene).instantiate() as Control
	host.add_child(loader)
	loader.call("on_enter", {})
	loader.set_process(false)
	await _wait_frames(8)
	await _snap(out_dir, "loader_%s.png" % size_tag)
	loader.queue_free()
	host.queue_free()
	await _wait_frames(4)

	# 3-7. ArkShell tabs + Settings sheet
	var router := root.get_node_or_null("/root/SceneRouter")
	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 0}, "none")
	await _wait_frames(8)
	var shell: Control = router.call("get_active_screen")
	shell.call("set_viewport_size_override", Vector2(w, h))
	shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "ark_%s.png" % size_tag)

	shell.call("select_tab", 1, false)
	await _wait_frames(8)
	await _snap(out_dir, "voyage_%s.png" % size_tag)

	shell.call("select_tab", 2, false)
	await _wait_frames(8)
	await _snap(out_dir, "daily_%s.png" % size_tag)

	shell.call("select_tab", 3, false)
	await _wait_frames(8)
	await _snap(out_dir, "journal_%s.png" % size_tag)

	shell.call("select_tab", 0, false)
	await _wait_frames(6)
	var sheet: Control = router.call("open_sheet", "res://ark/ui/screens/settings/settings_sheet.tscn", {"instant": true, "realm": "ocean"})
	if sheet != null and sheet.has_method("set_debug_safe_insets"):
		sheet.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(10)
	await _snap(out_dir, "settings_sheet_%s.png" % size_tag)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE3_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_4_onboarding(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34
	var locales: Array = ["en", "de", "ja"] if (w == 375 or w == 1024) else ["en"]

	for loc in locales:
		Localization.apply_language(loc)
		var fresh: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
		fresh["onboarding_done"] = false
		if gm != null:
			gm.set("state", fresh)
			gm.call("emit_all")

		# Beat 1: Storm moment with Skip revealed
		var host := Control.new()
		host.size = Vector2(w, h)
		root.add_child(host)
		var entry := (load("res://ark/ui/screens/shell/onboarding_entry.tscn") as PackedScene).instantiate() as Control
		host.add_child(entry)
		entry.call("on_enter", {})
		entry.call("set_viewport_size_override", Vector2(w, h))
		entry.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		entry.call("reveal_skip_for_capture")
		await _wait_frames(8)
		await _snap(out_dir, "beat1_storm_%s_%s.png" % [loc, size_tag])
		entry.queue_free()
		host.queue_free()
		await _wait_frames(4)

		# Beat 3: FirstRescueCard
		var host3 := Control.new()
		host3.size = Vector2(w, h)
		root.add_child(host3)
		var frc := (load("res://ark/ui/screens/onboarding/first_rescue_card.tscn") as PackedScene).instantiate() as Control
		host3.add_child(frc)
		frc.call("set_viewport_size_override", Vector2(w, h))
		frc.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		frc.call("show_card_immediately", ["Fruits", "Animals"])
		await _wait_frames(8)
		await _snap(out_dir, "beat3_rescue_card_%s_%s.png" % [loc, size_tag])
		frc.queue_free()
		host3.queue_free()
		await _wait_frames(4)

		# Beat 4: Ark tab with Coach mark & Roster preview
		var st_done: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
		st_done["completed_levels"] = {"1": true}
		st_done["level_stars"] = {"1": 3}
		st_done["current_level_index"] = 1
		st_done["highest_unlocked_index"] = 1
		OnboardingService.complete_onboarding(st_done, ["Fruits", "Animals"])
		if gm != null:
			gm.set("state", st_done)
			gm.call("emit_all")
		router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 0, "onboarding_just_completed": true}, "none")
		await _wait_frames(8)
		var shell: Control = router.call("get_active_screen")
		if shell != null:
			shell.call("set_viewport_size_override", Vector2(w, h))
			shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		await _wait_frames(8)
		await _snap(out_dir, "beat4_ark_%s_%s.png" % [loc, size_tag])

		# Returning-player sheet (migrated save)
		var mig: Dictionary = SaveService.validate_and_sanitize({
			"version": 1,
			"current_level_index": 5,
			"completed_levels": {"1": true, "2": true, "3": true, "4": true, "5": true},
			"coins": 900,
		}, int(Time.get_unix_time_from_system()))
		if gm != null:
			gm.set("state", mig)
			gm.call("emit_all")
		var ret_sheet: Control = router.call("open_sheet", "res://ark/ui/screens/onboarding/returning_sheet.tscn", {"instant": true, "realm": "ocean"})
		if ret_sheet != null and ret_sheet.has_method("set_debug_safe_insets"):
			ret_sheet.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		await _wait_frames(8)
		await _snap(out_dir, "returning_sheet_%s_%s.png" % [loc, size_tag])
		router.call("reset_router")
		await _wait_frames(4)

	# Beat 2: Level 1 gameplay with Rescue Pod overlay & Copy Deck banner (en)
	Localization.apply_language("en")
	var fresh_l1: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	fresh_l1["onboarding_done"] = false
	if gm != null:
		gm.set("state", fresh_l1)
		gm.call("emit_all")
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)
	router.call("replace", "res://scenes/main.tscn", {"embedded_router": true, "level_index": 0, "return_tab": 0, "onboarding_mode": true}, "none")
	await _wait_frames(42)
	await _snap(out_dir, "beat2_level1_pod_%s.png" % size_tag)
	router.call("reset_router")
	await _wait_frames(6)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE4_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_5_voyage(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["current_level_index"] = 17 # Level 18 (inside fire_ember_valley 11..25)
	st["highest_unlocked_index"] = 17
	st["coins"] = 2450
	st["fair_winds"] = {"streak": 5, "best_streak": 5}
	st["roster"] = ["mascot_ocean_octopus", "mascot_fire_dragon"]
	st["companion"] = "mascot_ocean_octopus"
	for ln in range(1, 18):
		st["completed_levels"][str(ln)] = true
		st["level_stars"][str(ln)] = 3 if (ln % 3 != 0) else 2
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 1}, "none")
	await _wait_frames(8)
	var shell: Control = router.call("get_active_screen")
	if shell != null:
		shell.call("set_viewport_size_override", Vector2(w, h))
		shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "voyage_chart_%s.png" % size_tag)

	var voyage_tab := shell.get_node_or_null("ShellSafeArea/ShellVBox/ContentHost").get_child(1)
	if voyage_tab != null:
		voyage_tab.call("open_territory_grid", "fire_ember_valley")
	await _wait_frames(8)
	var sheets: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	if not sheets.is_empty():
		var grid_s: Control = sheets[sheets.size() - 1]
		if grid_s != null:
			if grid_s.has_method("set_viewport_size_override"):
				grid_s.call("set_viewport_size_override", Vector2(w, h))
			if grid_s.has_method("set_debug_safe_insets"):
				grid_s.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
			grid_s.call("scroll_to_level", 18)
	await _wait_frames(8)
	await _snap(out_dir, "voyage_grid_%s.png" % size_tag)

	var preview_s: Control = router.call("open_sheet", "res://ark/ui/screens/voyage/level_preview_sheet.tscn", {"level_num": 15, "instant": true})
	if preview_s != null and preview_s.has_method("set_debug_safe_insets"):
		preview_s.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "voyage_preview_%s.png" % size_tag)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE5_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_6_gameplay(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["selected_theme"] = "fire_ember_valley"
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley"]
	st["current_level_index"] = 14 # Level 15 (Fire Kingdom Animal Rescue)
	st["highest_unlocked_index"] = 14
	st["coins"] = 2450
	st["hearts"] = 5
	st["boosters"] = {"link": 3, "lightbulb": 2, "compass": 2, "hammer": 1}
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	st["fair_winds"] = {"streak": 4, "best_streak": 4}
	st["roster"] = ["mascot_ocean_octopus", "mascot_fire_dragon"]
	st["companion"] = "mascot_ocean_octopus"
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	# 1. Live Gameplay HUD + Board (Level 15 Fire Kingdom Animal Rescue)
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)
	router.call("replace", "res://scenes/main.tscn", {"embedded_router": true, "level_index": 14, "return_tab": 1, "ark_ui": true}, "none")
	await _wait_frames(38)
	var main_scr: Node = router.call("get_active_screen")
	var ark_hud: Control = main_scr.call("get_ark_hud") if (main_scr != null and main_scr.has_method("get_ark_hud")) else null
	if ark_hud != null:
		ark_hud.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		ark_hud.call("show_mechanic_callout", "rescue_intro")
	await _wait_frames(10)
	await _snap(out_dir, "gameplay_hud_%s.png" % size_tag)

	# 2. Pause Sheet open over gameplay
	if ark_hud != null:
		var callout := ark_hud.find_child("MechanicCallout", true, false) as Control
		if callout != null:
			callout.visible = false
	if main_scr != null:
		main_scr.call("_open_pause_sheet", true)
	await _wait_frames(8)
	var sheets_p: Array = router.get("_sheets") if router.get("_sheets") is Array else []
	if not sheets_p.is_empty():
		var ps: Control = sheets_p[sheets_p.size() - 1]
		if ps != null and ps.has_method("set_debug_safe_insets"):
			ps.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "pause_sheet_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	# 3. Out of Moves Sheet open
	var oom: Control = router.call("open_sheet", "res://ark/ui/screens/results/out_of_moves_sheet.tscn", {
		"instant": true,
		"realm": "fire",
		"level_num": 15,
		"groups_remaining": 2,
		"continue_price": 300,
		"can_buy_continue": true,
		"can_afford_continue": true,
		"coins": 2450,
		"second_wind_available": true,
	})
	if oom != null and oom.has_method("set_debug_safe_insets"):
		oom.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "out_of_moves_%s.png" % size_tag)

	# 4. Rescue Card Results Screen
	router.call("close_all_sheets", true)
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var breakdown := EconomyService.level_reward(3, "medium", 7, 0, 0, {})
	router.call("replace", "res://ark/ui/screens/results/rescue_card_screen.tscn", {
		"animate": false,
		"return_tab": 1,
		"summary": {
			"level_index": 14,
			"level_num": 15,
			"realm": "fire",
			"territory_name": "Ember Valley",
			"tier": "medium",
			"stars": 3,
			"rescue_active": true,
			"rescue_bonus_coins": 25,
			"mascot_id": "mascot_fire_dragon",
			"mascot_name": "Ember",
			"coin_breakdown": breakdown,
			"total_coins": int(breakdown["total"]) + 25,
			"fair_winds_streak": 5,
			"unlocked_booster": {},
			"unlocked_theme": {},
		},
	}, "none")
	await _wait_frames(8)
	var rc: Control = router.call("get_active_screen")
	if rc != null:
		if rc.has_method("set_viewport_size_override"):
			rc.call("set_viewport_size_override", Vector2(w, h))
		if rc.has_method("set_debug_safe_insets"):
			rc.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "rescue_card_%s.png" % size_tag)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE6_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_7_juice(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["selected_theme"] = "fire_ember_valley"
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley"]
	st["current_level_index"] = 14
	st["highest_unlocked_index"] = 14
	st["coins"] = 2450
	st["hearts"] = 5
	st["boosters"] = {"link": 3, "lightbulb": 2, "compass": 2, "hammer": 1}
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	st["fair_winds"] = {"streak": 5, "best_streak": 5, "dirty_level": 0}
	st["roster"] = ["mascot_ocean_octopus", "mascot_fire_dragon"]
	st["companion"] = "mascot_ocean_octopus"
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	# 1. Gameplay HUD with Combo x3, Ember Burst Special Bubble, and Fair Winds Toolbelt badges
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)
	router.call("replace", "res://scenes/main.tscn", {"embedded_router": true, "level_index": 14, "return_tab": 1, "ark_ui": true}, "none")
	await _wait_frames(38)
	var main_scr: Node = router.call("get_active_screen")
	var ark_hud: Control = main_scr.call("get_ark_hud") if (main_scr != null and main_scr.has_method("get_ark_hud")) else null
	var ls: LevelSession = main_scr.call("get_level_session") if (main_scr != null and main_scr.has_method("get_level_session")) else null
	if ls != null:
		ls.combo_system.on_merge_succeeded()
		ls.combo_system.on_merge_succeeded()
		ls.combo_system.on_merge_succeeded()
		ls.special_system.on_category_completed()
		ls.special_system.on_category_completed()
	if ark_hud != null:
		ark_hud.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		var callout := ark_hud.find_child("MechanicCallout", true, false) as Control
		if callout != null:
			callout.visible = false
	await _wait_frames(10)
	await _snap(out_dir, "gameplay_juice_%s.png" % size_tag)

	# 2. Rescue Card with Treasure Tide + Ripple Combo + Fair Winds
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var breakdown := EconomyService.level_reward(3, "medium", 8, 9, 0, {})
	router.call("replace", "res://ark/ui/screens/results/rescue_card_screen.tscn", {
		"animate": false,
		"return_tab": 1,
		"summary": {
			"level_index": 14,
			"level_num": 15,
			"realm": "fire",
			"territory_name": "Ember Valley",
			"tier": "medium",
			"stars": 3,
			"leftover_moves": 8,
			"rescue_active": true,
			"rescue_bonus_coins": 25,
			"mascot_id": "mascot_fire_dragon",
			"mascot_name": "Ember",
			"coin_breakdown": breakdown,
			"total_coins": int(breakdown["total"]) + 25,
			"fair_winds_streak": 6,
			"unlocked_booster": {},
			"unlocked_theme": {},
		},
	}, "none")
	await _wait_frames(8)
	var rc: Control = router.call("get_active_screen")
	if rc != null:
		if rc.has_method("set_viewport_size_override"):
			rc.call("set_viewport_size_override", Vector2(w, h))
		if rc.has_method("set_debug_safe_insets"):
			rc.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(8)
	await _snap(out_dir, "rescue_card_tide_%s.png" % size_tag)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE7_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_8_difficulty_name_it(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["selected_theme"] = "fire_ember_valley"
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley"]
	st["current_level_index"] = 11 # Level 12 (Hard 🔥)
	st["highest_unlocked_index"] = 19
	st["coins"] = 2450
	st["hearts"] = 5
	st["boosters"] = {"link": 3, "lightbulb": 2, "compass": 2, "hammer": 1}
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	# 1. Level 12 (Hard 🔥) gameplay with Name-It 3-choice chip row visible
	var win := root.get_window()
	if win != null:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)
	router.call("replace", "res://scenes/main.tscn", {"embedded_router": true, "level_index": 11, "return_tab": 1, "ark_ui": true}, "none")
	await _wait_frames(38)
	var main_scr: Node = router.call("get_active_screen")
	var ark_hud: Control = main_scr.call("get_ark_hud") if (main_scr != null and main_scr.has_method("get_ark_hud")) else null
	var ls: LevelSession = main_scr.call("get_level_session") if (main_scr != null and main_scr.has_method("get_level_session")) else null
	if ls != null:
		ls.on_external_category_completed("Water Birds")
	if ark_hud != null:
		ark_hud.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		var callout := ark_hud.find_child("MechanicCallout", true, false) as Control
		if callout != null:
			callout.visible = false
	await _wait_frames(8)
	await _snap(out_dir, "name_it_gameplay_%s.png" % size_tag)

	if ark_hud != null and ark_hud.has_method("hide_name_it_offer"):
		ark_hud.call("hide_name_it_offer")
	# 2. Near-miss OutOfMovesSheet (1 group left)
	var oom: Control = router.call("open_sheet", "res://ark/ui/screens/results/out_of_moves_sheet.tscn", {
		"instant": true,
		"realm": "fire",
		"level_num": 12,
		"groups_remaining": 1,
		"continue_price": 300,
		"can_buy_continue": true,
		"can_afford_continue": true,
		"coins": 2450,
		"second_wind_available": true,
	})
	if oom != null and oom.has_method("set_debug_safe_insets"):
		oom.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "near_miss_1_group_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE8_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_9_ark(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["selected_theme"] = "ocean_coral_lagoon"
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley", "ice_frost_valley", "heaven_cloud_garden"]
	st["current_level_index"] = 28
	st["highest_unlocked_index"] = 28
	st["coins"] = 1850
	st["hearts"] = 4
	st["roster"] = [
		"mascot_ocean_octopus",
		"mascot_fire_dragon",
		"mascot_ice_penguin",
		"mascot_heaven_bunny",
		"mascot_ocean_turtle",
		"mascot_fire_magma_turtle",
	]
	st["companion"] = "mascot_ocean_octopus"
	st["companion_perk"] = RosterService.get_friend("mascot_ocean_octopus")
	for i in range(1, 29):
		st["completed_levels"][str(i)] = true
		st["level_stars"][str(i)] = 3
	st["voyage_rank"] = VoyageRankService.update_rank(st).get("new_rank", "Sailor")
	st["fair_winds"] = {"streak": 4, "best_streak": 4}
	st["boosters"] = {"link": 2, "lightbulb": 1, "compass": 2, "hammer": 1}
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 0}, "none")
	await _wait_frames(8)
	var shell: Control = router.call("get_active_screen")
	if shell != null and shell.has_method("set_debug_safe_insets"):
		shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "ark_deck_%s.png" % size_tag)

	var roster_sh := router.call("open_sheet", "res://ark/ui/screens/ark/roster_sheet.tscn", {"instant": true, "realm": "ocean"}) as Control
	await _wait_frames(6)
	await _snap(out_dir, "roster_sheet_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	var sup_sh := router.call("open_sheet", "res://ark/ui/screens/ark/supplies_sheet.tscn", {"instant": true, "realm": "ocean"}) as Control
	await _wait_frames(6)
	await _snap(out_dir, "supplies_sheet_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	var wheel_sh := router.call("open_sheet", "res://ark/ui/screens/ark/daily_wheel_sheet.tscn", {"instant": true, "realm": "ocean"}) as Control
	await _wait_frames(6)
	await _snap(out_dir, "daily_wheel_sheet_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE9_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_10_daily_journal(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["selected_theme"] = "ocean_coral_lagoon"
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley"]
	for i in range(1, 15):
		st["completed_levels"][str(i)] = true
		st["level_stars"][str(i)] = 3
	st["current_level_index"] = 14
	st["highest_unlocked_index"] = 14
	st["coins"] = 2150
	st["daily"] = {"last_date": "2026-12-17", "streak": 4, "shields": 1}
	FestivalService.record_stage_completion(st, FestivalService.current_iso_year_week()["year"], FestivalService.current_iso_year_week()["week"], 0, 60)
	FestivalService.record_stage_completion(st, FestivalService.current_iso_year_week()["year"], FestivalService.current_iso_year_week()["week"], 1, 60)
	var sample_cards := WordJournalService.get_authored_catalog()
	for ci in mini(4, sample_cards.size()):
		var sc: Dictionary = sample_cards[ci]
		WordJournalService.record_discovered_card(st, str(sc["title"]), sc["words"] as Array, str(sc["realm"]), int(sc["level_num"]))
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 2}, "none")
	await _wait_frames(8)
	var shell: Control = router.call("get_active_screen")
	if shell != null and shell.has_method("set_debug_safe_insets"):
		shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "daily_tab_%s.png" % size_tag)

	if shell != null and shell.has_method("select_tab"):
		shell.call("select_tab", 3, false)
	await _wait_frames(6)
	await _snap(out_dir, "journal_cards_%s.png" % size_tag)

	if not sample_cards.is_empty():
		router.call("open_sheet", "res://ark/ui/screens/journal/word_card_sheet.tscn", {
			"card": sample_cards[0],
			"realm": str(sample_cards[0].get("realm", "ocean")),
			"instant": true,
		})
		await _wait_frames(6)
		await _snap(out_dir, "word_card_sheet_%s.png" % size_tag)
		router.call("close_all_sheets", true)
		await _wait_frames(4)

	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE10_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_11_a11y_l10n(out_dir: String, size_tag: String, w: int, h: int) -> void:
	Localization.ensure_registered()
	OnboardingService.register_translations()
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var acc := root.get_node_or_null("/root/AccessibilityService")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["notification_prefs"]["prompt_shown"] = true
	st["selected_theme"] = "ocean_coral_lagoon"
	st["current_level_index"] = 8
	st["highest_unlocked_index"] = 8
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	# 1. German (de) + Easy-Read + 130% scale on ArkShell
	Localization.apply_language("Deutsch")
	if acc != null:
		acc.call("set_easy_read", true)
		acc.call("set_text_scale", 130)
	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 0}, "none")
	await _wait_frames(8)
	var shell_de: Control = router.call("get_active_screen")
	if shell_de != null and shell_de.has_method("set_debug_safe_insets"):
		shell_de.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "l10n_de_easyread_%s.png" % size_tag)

	# 2. Japanese (ja) SettingsSheet with Notifications & A11y controls
	Localization.apply_language("日本語")
	router.call("open_sheet", "res://ark/ui/screens/settings/settings_sheet.tscn", {"instant": true, "realm": "ocean"})
	await _wait_frames(6)
	await _snap(out_dir, "l10n_ja_settings_%s.png" % size_tag)
	router.call("close_all_sheets", true)
	await _wait_frames(4)

	# Reset defaults before exit
	Localization.apply_language("English")
	if acc != null:
		acc.call("set_easy_read", false)
		acc.call("set_text_scale", 100)
	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE11_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)


func _run_phase_12_polish(out_dir: String, size_tag: String, w: int, h: int) -> void:
	OnboardingService.register_translations()
	Localization.apply_language("en")
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var acc := root.get_node_or_null("/root/AccessibilityService")
	var router := root.get_node_or_null("/root/SceneRouter")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	var st: Dictionary = SaveService.default_data(int(Time.get_unix_time_from_system()))
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	st["notification_prefs"]["prompt_shown"] = true
	st["selected_theme"] = "ocean_coral_lagoon"
	st["current_level_index"] = 18
	st["highest_unlocked_index"] = 18
	for i in range(1, 19):
		st["completed_levels"][str(i)] = true
		st["level_stars"][str(i)] = 3
	var sample_cards := WordJournalService.get_authored_catalog()
	for ci in mini(6, sample_cards.size()):
		var sc: Dictionary = sample_cards[ci]
		WordJournalService.record_discovered_card(st, str(sc["title"]), sc["words"] as Array, str(sc["realm"]), int(sc["level_num"]))
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	if acc != null:
		acc.call("set_easy_read", true)
		acc.call("set_text_scale", 130)

	var top_in := 24 if w >= 900 else (59 if w >= 430 else 47)
	var bot_in := 20 if w >= 900 else 34

	router.call("replace", "res://ark/ui/screens/shell/ark_shell.tscn", {"tab": 1}, "none")
	await _wait_frames(8)
	var shell: Control = router.call("get_active_screen")
	if shell != null and shell.has_method("set_debug_safe_insets"):
		shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
	await _wait_frames(6)
	await _snap(out_dir, "voyage_polish_%s.png" % size_tag)

	if shell != null and shell.has_method("select_tab"):
		shell.call("select_tab", 3, false)
	await _wait_frames(6)
	await _snap(out_dir, "journal_polish_%s.png" % size_tag)

	if acc != null:
		acc.call("set_easy_read", false)
		acc.call("set_text_scale", 100)
	router.call("reset_router")
	await _wait_frames(6)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CAPTURE_RUNNER_PHASE12_OK size=%s out=%s" % [size_tag, out_dir])
	quit(0)
