extends SceneTree

## Automated functional, integration, species-animation, and persistence tests
## for all 8 Ice Kingdom 3D animal mascots (Baby Penguin, Arctic Fox, Seal Pup,
## Snowy Owl Chick, Baby Reindeer, Arctic Hare, Polar Bear Cub, Woolly Mammoth Calf),
## while verifying Ocean/Fire integrity and zero fallbacks.

const SAVE_PATH := "user://test_ice_mascots_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ICE_MASCOT_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var expected_ice := {
		"ice_frost_valley":   {"mid": "mascot_ice_penguin",     "sp": "ice_penguin",     "prof": "penguin_waddle_wings"},
		"ice_crystal_woods":  {"mid": "mascot_ice_arctic_fox",  "sp": "arctic_fox",      "prof": "arctic_fox_ears_tail"},
		"ice_frozen_falls":   {"mid": "mascot_ice_seal",        "sp": "ice_seal",        "prof": "seal_flipper_clap"},
		"ice_glacier_palace": {"mid": "mascot_ice_snowy_owl",   "sp": "snowy_owl",       "prof": "snowy_owl_wings_head"},
		"ice_aurora_lake":    {"mid": "mascot_ice_reindeer",    "sp": "ice_reindeer",    "prof": "reindeer_antlers_hooves"},
		"ice_winter_bloom":   {"mid": "mascot_ice_arctic_hare", "sp": "arctic_hare",     "prof": "hare_ears_hop"},
		"ice_frost_dragon":   {"mid": "mascot_ice_polar_bear",  "sp": "polar_bear",      "prof": "polar_bear_paw_wave"},
		"ice_eternal_winter": {"mid": "mascot_ice_mammoth",     "sp": "woolly_mammoth",  "prof": "mammoth_trunk_ears"},
	}

	# 1. Catalog assignments, 5 poses, distinct profiles & total count (6 Ocean + 8 Fire + 8 Ice = 22)
	_check(MascotCatalog.all_mascots().size() >= 22, "Catalog contains all 22+ implemented mascots (6 Ocean + 8 Fire + 8 Ice)")
	var seen_profiles := {}
	var seen_species := {}
	for tid in expected_ice:
		var exp: Dictionary = expected_ice[tid]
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
	_check(seen_profiles.size() == 8, "Implemented Ice mascots have 8 distinct animation profiles")
	_check(seen_species.size() == 8, "Implemented Ice mascots are 8 distinct species")

	# Confirm zero Octopus fallbacks across all 8 Ice themes
	for tid_check in expected_ice:
		_check(ThemeCatalog.get_mascot_id_for_theme(tid_check) != MascotCatalog.DEFAULT_MASCOT_ID,
			"%s uses dedicated Ice mascot, never octopus fallback" % tid_check)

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
		st["selected_theme"] = "ice_frost_valley"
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

	_check(hero != null and hero.get_current_mascot_id() == "mascot_ice_penguin", "Home displays Baby Penguin on Frost Valley")
	for st_name in [&"Idle", &"Blink", &"Happy", &"Excited", &"Celebrate", &"Surprised", &"Disappointed", &"Sleep", &"Wake", &"TapReaction"]:
		hero.play_state(st_name)
		_check(hero.get_current_state() == st_name, "Baby Penguin handles state %s" % st_name)

	# Switch through all remaining completed Ice themes cleanly
	for pair in [
		["ice_crystal_woods", "mascot_ice_arctic_fox"],
		["ice_frozen_falls", "mascot_ice_seal"],
		["ice_glacier_palace", "mascot_ice_snowy_owl"],
		["ice_aurora_lake", "mascot_ice_reindeer"],
		["ice_winter_bloom", "mascot_ice_arctic_hare"],
		["ice_frost_dragon", "mascot_ice_polar_bear"],
		["ice_eternal_winter", "mascot_ice_mammoth"],
	]:
		gm.call("select_theme", str(pair[0]))
		await _wait_seconds(0.28)
		_check(hero.get_current_mascot_id() == str(pair[1]), "Home switches to %s cleanly" % pair[1])
		_check(hero.get_active_child_sprite_count() == 1, "Single active child sprite on %s" % pair[1])

	# Verify Splash, Win & Fail modals reflect newly added Ice mascots
	main.call("show_splash", 1.2)
	await _wait_seconds(0.05)
	var sp_m := splash.find_child("SplashMascotDisplay", true, false) as MascotDisplay
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_ice_mammoth", "SplashView displays sleeping Woolly Mammoth Calf")

	modals.show_perfect_win_modal(5, {"completed_count": 5, "coin_reward": 50}, func(_p: Variant = null) -> void: pass)
	await _wait_seconds(0.05)
	var win_m := modals.find_child("WinMascotDisplay", true, false) as MascotDisplay
	_check(win_m != null and win_m.get_current_mascot_id() == "mascot_ice_mammoth", "Win modal displays Woolly Mammoth Calf")
	modals.close_all()

	gm.call("select_theme", "ice_winter_bloom")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_seconds(0.05)
	var fail_m := modals.find_child("FailedMascotDisplay", true, false) as MascotDisplay
	_check(fail_m != null and fail_m.get_current_mascot_id() == "mascot_ice_arctic_hare", "Failed modal displays Arctic Hare")
	modals.close_all()

	# Verify persistence across GameManager save reload
	sm.call("save_atomic", gm.get("state"))
	var reloaded: Dictionary = sm.call("load_save")
	_check(str(reloaded.get("selected_theme", "")) == "ice_winter_bloom", "Ice theme persisted cleanly across save")
	splash.refresh_selected_mascot()
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_ice_arctic_hare", "SplashView restores Arctic Hare from persisted save")

	main.queue_free()
	await _wait_seconds(0.05)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("ICE_MASCOTS_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
