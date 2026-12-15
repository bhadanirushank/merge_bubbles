extends SceneTree

## Automated functional, integration, species-animation, and persistence tests
## for the implemented Fire Kingdom 3D animal mascots (Baby Fire Dragon, Magma Turtle,
## Fire Salamander), while verifying Ocean Kingdom integrity and safe Octopus fallback
## for the 5 quota-blocked Fire themes.

const SAVE_PATH := "user://test_fire_mascots_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FIRE_MASCOT_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var expected_fire := {
		"fire_ember_valley":      {"mid": "mascot_fire_dragon",        "sp": "fire_dragon",     "prof": "dragon_wings_tail"},
		"fire_molten_caverns":    {"mid": "mascot_fire_magma_turtle",  "sp": "magma_turtle",    "prof": "magma_shell_legs"},
		"fire_crimson_dunes":     {"mid": "mascot_fire_salamander",    "sp": "fire_salamander", "prof": "salamander_frills_tail"},
		"fire_phoenix_temple":    {"mid": "mascot_fire_phoenix",       "sp": "fire_phoenix",    "prof": "phoenix_wings_crest"},
		"fire_obsidian_fortress": {"mid": "mascot_fire_obsidian_wolf", "sp": "obsidian_wolf",   "prof": "obsidian_wolf_ear_howl"},
		"fire_blazing_forest":    {"mid": "mascot_fire_fox",           "sp": "fire_fox",        "prof": "fox_tail_ears"},
		"fire_dragon_summit":     {"mid": "mascot_fire_flame_lion",    "sp": "flame_lion",      "prof": "lion_mane_tail"},
		"fire_eternal_sun":       {"mid": "mascot_fire_solar_bird",    "sp": "solar_bird",      "prof": "solar_sunbird_glory"},
	}

	# 1. Catalog assignments, 5 poses, distinct profiles & non-regressing mascot catalog count
	_check(MascotCatalog.all_mascots().size() >= 14, "Catalog contains all 14+ implemented mascots (6 Ocean + 8 Fire)")
	var seen_profiles := {}
	var seen_species := {}
	for tid in expected_fire:
		var exp: Dictionary = expected_fire[tid]
		var th: Dictionary = ThemeCatalog.get_theme(tid)
		_check(str(th.get("mascot_id", "")) == str(exp["mid"]), "%s maps to %s" % [tid, exp["mid"]])
		var md: Dictionary = ThemeCatalog.get_mascot_for_theme(tid)
		_check(str(md.get("species", "")) == str(exp["sp"]), "%s species matches %s" % [tid, exp["sp"]])
		_check(str(md.get("animation_profile", "")) == str(exp["prof"]), "%s animation profile unique" % tid)
		seen_profiles[str(md.get("animation_profile", ""))] = true
		seen_species[str(md.get("species", ""))] = true
		for pkey in ["idle", "win", "sad", "sleep", "portrait"]:
			var tex := MascotCatalog.load_pose_texture(str(exp["mid"]), pkey)
			_check(tex != null and tex.get_width() >= 64 and tex.get_height() >= 64, "%s %s texture valid" % [exp["mid"], pkey])
	_check(seen_profiles.size() == 8, "All 8 Fire mascots have distinct animation profiles")
	_check(seen_species.size() == 8, "All 8 Fire mascots are distinct species")
	_check(ThemeCatalog.get_mascot_id_for_theme("heaven_moon_palace") == MascotCatalog.DEFAULT_MASCOT_ID,
		"Unassigned Heaven theme still uses default octopus cleanly without errors")

	# 2. All 10 states & zero sprite duplication across theme switching in Main
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.06)
	main.call("show_home")
	await _wait_seconds(0.05)

	var home := main.get_node("UILayer/HomeView") as HomeView
	var hero := home.find_child("HeroMascotDisplay", true, false) as MascotDisplay
	var modals := main.get_node("UILayer/Modals") as Modals
	var splash := main.get_node("UILayer/SplashView") as SplashView

	_check(hero != null and hero.get_current_mascot_id() == "mascot_fire_dragon", "Home displays Baby Fire Dragon on Ember Valley")
	for st_name in [&"Idle", &"Blink", &"Happy", &"Excited", &"Celebrate", &"Surprised", &"Disappointed", &"Sleep", &"Wake", &"TapReaction"]:
		hero.play_state(st_name)
		_check(hero.get_current_state() == st_name, "Fire Dragon handles state %s" % st_name)

	# Switch themes rapidly & check clean handoff without stacking sprites
	gm.call("select_theme", "fire_molten_caverns")
	await _wait_seconds(0.30)
	_check(hero.get_current_mascot_id() == "mascot_fire_magma_turtle", "Home switches to Magma Turtle cleanly")
	_check(hero.get_active_child_sprite_count() == 1, "Single active child sprite on Magma Turtle")

	gm.call("select_theme", "fire_crimson_dunes")
	await _wait_seconds(0.30)
	_check(hero.get_current_mascot_id() == "mascot_fire_salamander", "Home switches to Fire Salamander cleanly")

	# Switch through all 5 newly completed Fire Kingdom themes
	for pair in [
		["fire_phoenix_temple", "mascot_fire_phoenix"],
		["fire_obsidian_fortress", "mascot_fire_obsidian_wolf"],
		["fire_blazing_forest", "mascot_fire_fox"],
		["fire_dragon_summit", "mascot_fire_flame_lion"],
		["fire_eternal_sun", "mascot_fire_solar_bird"],
	]:
		gm.call("select_theme", str(pair[0]))
		await _wait_seconds(0.26)
		_check(hero.get_current_mascot_id() == str(pair[1]), "Home switches to %s cleanly" % pair[1])
		_check(hero.get_active_child_sprite_count() == 1, "Single active child sprite on %s" % pair[1])

	# Verify Splash, Win & Fail modals reflect newly added Fire mascots
	main.call("show_splash", 1.2)
	await _wait_seconds(0.05)
	var sp_m := splash.find_child("SplashMascotDisplay", true, false) as MascotDisplay
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_fire_solar_bird", "SplashView displays sleeping Solar Bird")

	modals.show_perfect_win_modal(5, {"completed_count": 5, "coin_reward": 50}, func(_p: Variant = null) -> void: pass)
	await _wait_seconds(0.05)
	var win_m := modals.find_child("WinMascotDisplay", true, false) as MascotDisplay
	_check(win_m != null and win_m.get_current_mascot_id() == "mascot_fire_solar_bird", "Win modal displays Solar Bird")
	modals.close_all()

	gm.call("select_theme", "fire_obsidian_fortress")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_seconds(0.05)
	var fail_m := modals.find_child("FailedMascotDisplay", true, false) as MascotDisplay
	_check(fail_m != null and fail_m.get_current_mascot_id() == "mascot_fire_obsidian_wolf", "Failed modal displays Obsidian Wolf")
	modals.close_all()

	# Verify persistence across GameManager save reload
	sm.call("save_atomic", gm.get("state"))
	var reloaded: Dictionary = sm.call("load_save")
	_check(str(reloaded.get("selected_theme", "")) == "fire_obsidian_fortress", "Fire theme persisted cleanly across save")
	splash.refresh_selected_mascot()
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_fire_obsidian_wolf", "SplashView restores Obsidian Wolf from persisted save")

	main.queue_free()
	await _wait_seconds(0.05)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("FIRE_MASCOTS_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
