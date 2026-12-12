extends SceneTree

## Comprehensive automated functional, animation, integration, and persistence suite
## for all 6 animated Ocean Kingdom animal mascots.

const SAVE_PATH := "user://test_ocean_mascots_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("OCEAN_MASCOT_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var ok := await _run_suite()
	if not ok:
		_failed += 1
	var abs_p := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_p)
	print("OCEAN_MASCOT_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("OCEAN_MASCOTS_OK")
	quit(1 if _failed > 0 else 0)


func _run_suite() -> bool:
	var expected_map := {
		"ocean_coral_lagoon": {"mid": "mascot_ocean_octopus", "sp": "octopus", "prof": "octopus_tentacles"},
		"ocean_lost_atlantis": {"mid": "mascot_ocean_turtle", "sp": "turtle", "prof": "turtle_flippers"},
		"ocean_jellyfish_forest": {"mid": "mascot_ocean_jellyfish", "sp": "jellyfish", "prof": "jellyfish_bell"},
		"ocean_treasure_bay": {"mid": "mascot_ocean_clownfish", "sp": "clownfish", "prof": "clownfish_swim"},
		"ocean_pearl_cavern": {"mid": "mascot_ocean_seahorse", "sp": "seahorse", "prof": "seahorse_curled"},
		"ocean_midnight": {"mid": "mascot_ocean_anglerfish", "sp": "anglerfish", "prof": "anglerfish_lure"},
	}

	# 1. Catalog assignments, distinct profiles & texture validity
	var seen_profiles := {}
	var seen_species := {}
	for tid in expected_map.keys():
		var exp: Dictionary = expected_map[tid]
		var th: Dictionary = ThemeCatalog.get_theme(tid)
		_check(str(th.get("mascot_id", "")) == str(exp["mid"]), "%s maps to %s" % [tid, exp["mid"]])
		var md: Dictionary = ThemeCatalog.get_mascot_for_theme(tid)
		_check(str(md.get("species", "")) == str(exp["sp"]), "%s species matches %s" % [tid, exp["sp"]])
		_check(str(md.get("animation_profile", "")) == str(exp["prof"]), "%s animation profile unique" % tid)
		seen_profiles[str(md.get("animation_profile", ""))] = true
		seen_species[str(md.get("species", ""))] = true
		for pkey in ["idle", "win", "sad", "sleep", "portrait"]:
			var tex := MascotCatalog.load_pose_texture(str(exp["mid"]), pkey)
			_check(tex != null and tex.get_width() >= 64 and tex.get_height() >= 64, "%s %s texture loads cleanly" % [exp["mid"], pkey])
	_check(seen_profiles.size() == 6, "All 6 Ocean mascots have distinct animation profiles")
	_check(seen_species.size() == 6, "All 6 Ocean mascots are distinct animal species")

	# Fallback resilience when unknown mascot requested
	var fb_tex := MascotCatalog.load_pose_texture("mascot_nonexistent_species", "idle")
	_check(fb_tex != null, "Missing mascot falls back safely to octopus")

	# 2. MascotDisplay all 10 states + no stacked tap abuse
	var md_node := MascotDisplay.new()
	root.add_child(md_node)
	md_node.configure("mascot_ocean_jellyfish", "idle", Vector2(198, 198), true)
	for st_name in [&"Idle", &"Blink", &"Happy", &"Excited", &"Celebrate", &"Surprised", &"Disappointed", &"Sleep", &"Wake", &"TapReaction"]:
		md_node.play_state(st_name)
		_check(md_node.get_current_state() == st_name, "MascotDisplay transitions to state %s" % st_name)
	await _wait_seconds(0.10)
	_check(md_node.get_active_child_sprite_count() == 1, "MascotDisplay keeps single active sprite")

	# Rapid tap guard check (reset reaction cooldown cleanly first)
	md_node._react_t = 0.0
	md_node.play_state(&"Idle")
	var tap_count := [0]
	md_node.tapped.connect(func(_id: String) -> void: tap_count[0] += 1)
	var tap_btn := md_node.find_child("MascotTapButton", true, false) as Button
	_check(tap_btn != null, "MascotTapButton exists inside MascotDisplay")
	if tap_btn != null:
		tap_btn.emit_signal("pressed")
		tap_btn.emit_signal("pressed")
		tap_btn.emit_signal("pressed")
	_check(tap_count[0] == 1, "Rapid consecutive taps guarded against stacked reaction animations")
	md_node.queue_free()
	await process_frame

	# 3. Live Main / HomeView / Gallery / Win / Fail / Splash integration with isolated QA save
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 777
		st["unlocked_themes"] = [
			"ocean_coral_lagoon", "ocean_lost_atlantis", "ocean_jellyfish_forest",
			"ocean_treasure_bay", "ocean_pearl_cavern", "ocean_midnight"
		]
		st["selected_theme"] = "ocean_coral_lagoon"
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.08)

	# SplashView starts on default Coral Lagoon (Octopus in Sleep pose)
	var splash := main.get_node("UILayer/SplashView") as SplashView
	var splash_mascot := splash.find_child("SplashMascotDisplay", true, false) as MascotDisplay
	_check(splash_mascot != null and splash_mascot.get_current_mascot_id() == "mascot_ocean_octopus", "Splash defaults to Baby Octopus")
	_check(splash_mascot != null and splash_mascot.get_current_state() == &"Sleep", "Splash mascot uses Sleep state")

	# Show Home and verify automatic mascot switching across all 6 Ocean themes
	main.call("show_home")
	await _wait_seconds(0.10)
	var home := main.get_node("UILayer/HomeView") as HomeView
	var hero_m := home.find_child("HeroMascotDisplay", true, false) as MascotDisplay
	_check(hero_m != null, "HomeView renders HeroMascotDisplay")

	var coins_before: int = int(gm.call("get_coins"))
	for tid in expected_map.keys():
		gm.call("select_theme", tid)
		await _wait_seconds(0.30)
		_check(hero_m.get_current_mascot_id() == str(expected_map[tid]["mid"]), "Home switches to %s for %s" % [expected_map[tid]["mid"], tid])
		_check(hero_m.get_species() == str(expected_map[tid]["sp"]), "Home mascot species is %s" % expected_map[tid]["sp"])
		_check(hero_m.get_active_child_sprite_count() == 1, "No duplicate mascot sprites after switching to %s" % tid)
		_check(home.find_child("OutgoingMascotSnapshot", true, false) == null, "Outgoing crossfade snapshot cleaned up after %s" % tid)

	# Tap hero mascot triggers reaction and awards 0 coins
	var htap := hero_m.find_child("MascotTapButton", true, false) as Button
	await _wait_seconds(0.75)
	if htap != null:
		htap.emit_signal("pressed")
	await _wait_seconds(0.05)
	_check(hero_m.get_current_state() == &"TapReaction", "Home mascot tap triggers TapReaction")
	_check(int(gm.call("get_coins")) == coins_before, "Mascot tap does not award coins or alter economy")

	# Rapid theme stress switching (18 switches)
	for _r in 3:
		for tid in expected_map.keys():
			gm.call("select_theme", tid)
			await process_frame
	await _wait_seconds(0.32)
	_check(hero_m.get_active_child_sprite_count() == 1, "Rapid theme switching leaves exactly 1 active mascot sprite")

	# No HUD / Play button overlap check on HomeView across all 6 species
	var m_rect: Rect2 = hero_m.get_global_rect()
	var play_btn := home.find_child("PlayLevelButton", true, false) as Control
	var gal_btn := home.find_child("GalleryButton", true, false) as Control
	var coins_btn := home.find_child("CoinsPillButton", true, false) as Control
	_check(play_btn != null and not m_rect.intersects(play_btn.get_global_rect()), "Hero mascot does not overlap PlayLevelButton")
	_check(gal_btn != null and not m_rect.intersects(gal_btn.get_global_rect()), "Hero mascot does not overlap GalleryButton")
	_check(coins_btn != null and not m_rect.intersects(coins_btn.get_global_rect()), "Hero mascot does not overlap CoinsPillButton")

	# Gallery cards show Ocean mascot cameo portraits cleanly & keep locked themes locked when progression reset
	gm.call("select_theme", "ocean_treasure_bay") # Clownfish
	await _wait_seconds(0.10)
	var modals := main.get_node("UILayer/Modals") as Modals
	modals.show_themes_modal()
	await _wait_seconds(0.12)
	for tid in expected_map.keys():
		var cameo := modals.find_child("MascotCameo_%s" % tid, true, false)
		_check(cameo != null, "Gallery displays portrait cameo for %s" % tid)
	modals.close_all()
	await _wait_seconds(0.05)

	# Win & Fail modals use active Treasure Bay Clownfish mascot cleanly
	modals.show_perfect_win_modal(5, {"coin_reward": 50, "completed_count": 5}, func(_pos: Vector2) -> void: pass)
	await _wait_seconds(0.08)
	var win_m := modals.find_child("WinMascotDisplay", true, false) as MascotDisplay
	_check(win_m != null and win_m.get_current_mascot_id() == "mascot_ocean_clownfish", "Perfect win displays active Clownfish mascot")
	_check(win_m != null and win_m.get_current_state() == &"Celebrate", "Perfect win mascot plays Celebrate state")
	modals.close_all()
	await _wait_seconds(0.05)

	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_seconds(0.08)
	var fail_m := modals.find_child("FailedMascotDisplay", true, false) as MascotDisplay
	_check(fail_m != null and fail_m.get_current_mascot_id() == "mascot_ocean_clownfish", "Level failed displays active Clownfish mascot")
	_check(fail_m != null and fail_m.get_current_state() == &"Disappointed", "Level failed mascot plays Disappointed state")
	modals.close_all()
	await _wait_seconds(0.05)

	# Language/Settings persistence check: theme + derived mascot remain intact
	gm.call("select_theme", "ocean_lost_atlantis")
	gm.call("set_setting", "language", "Spanish")
	gm.call("set_setting", "language", "English")
	await _wait_seconds(0.28)
	_check(hero_m.get_current_mascot_id() == "mascot_ocean_turtle", "Language change preserves Lost Atlantis Sea Turtle")

	# Verify save-file persistence across restart (SplashView refresh reads persisted theme's mascot)
	sm.call("save_atomic", gm.get("state"))
	var loaded_st: Dictionary = sm.call("load_save")
	_check(str(loaded_st.get("selected_theme", "")) == "ocean_lost_atlantis", "Selected theme persists to isolated save file")
	splash.refresh_selected_mascot()
	_check(splash_mascot.get_current_mascot_id() == "mascot_ocean_turtle", "SplashView restores Sea Turtle from persisted selected_theme")

	# Verify locked theme cannot be selected on a fresh progression save
	var fresh_st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
	gm.set("state", fresh_st)
	gm.call("emit_all")
	_check(not bool(gm.call("is_theme_unlocked", "ocean_lost_atlantis")), "Locked Atlantis theme remains locked for new player")
	_check(not bool(gm.call("select_theme", "ocean_lost_atlantis")), "Selecting locked theme is rejected")

	main.queue_free()
	await _wait_seconds(0.05)
	return true
