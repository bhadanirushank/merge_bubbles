extends SceneTree

## Automated functional, integration, species-animation, Rescue, Adventure Map,
## and persistence test suite for the first 4 Heaven Kingdom 3D mascots:
## - Angel Bunny (heaven_cloud_garden)
## - Baby Pegasus (heaven_golden_gates)
## - Celestial Unicorn (heaven_floating_paradise)
## - Divine Swan (heaven_celestial_lotus)

const SAVE_PATH := "user://test_heaven_mascots_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("HEAVEN_MASCOT_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var expected_heaven := {
		"heaven_cloud_garden":      {"mid": "mascot_heaven_bunny",   "sp": "angel_bunny",       "prof": "bunny_halo_wings"},
		"heaven_golden_gates":      {"mid": "mascot_heaven_pegasus", "sp": "baby_pegasus",      "prof": "pegasus_wings_mane"},
		"heaven_floating_paradise": {"mid": "mascot_heaven_unicorn", "sp": "celestial_unicorn", "prof": "unicorn_horn_rainbow"},
		"heaven_celestial_lotus":   {"mid": "mascot_heaven_swan",    "sp": "divine_swan",       "prof": "swan_feathers_lotus"},
	}

	# 1. Catalog assignments, 5 poses, genuine alpha, distinct profiles & total >= 26
	_check(MascotCatalog.all_mascots().size() >= 26, "Catalog contains all 26+ mascots (6 Ocean + 8 Fire + 8 Ice + 4 Heaven)")
	var seen_profiles := {}
	var seen_species := {}
	for tid in expected_heaven:
		var exp: Dictionary = expected_heaven[tid]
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
			if tex != null:
				var im := tex.get_image()
				_check(im.get_pixel(2, 2).a < 0.05 and im.get_pixel(im.get_width() - 3, 2).a < 0.05,
					"%s %s corners transparent" % [exp["mid"], pkey])
		var rescue_mid := MascotCatalog.get_rescue_mascot_id_for_theme(th)
		_check(rescue_mid == str(exp["mid"]), "%s Animal Rescue uses %s" % [tid, exp["mid"]])
	_check(seen_profiles.size() == 4, "All 4 Heaven mascots have distinct animation profiles")
	_check(seen_species.size() == 4, "All 4 Heaven mascots are distinct species")

	# Remaining 4 Heaven themes resolve rescue mascot safely within Heaven kingdom
	for un_tid in ["heaven_moon_palace", "heaven_rainbow_sanctuary", "heaven_divine_sanctuary", "heaven_eternal_paradise"]:
		var r_mid := MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme(un_tid))
		_check(r_mid.begins_with("mascot_heaven_") and MascotCatalog.is_mascot_asset_ready(r_mid),
			"%s rescue falls back cleanly to ready Heaven mascot (%s)" % [un_tid, r_mid])

	# 2. All 10 states, zero sprite duplication across theme switching, Splash/Win/Fail/Gallery/Rescue/Map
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
		st["selected_theme"] = "heaven_cloud_garden"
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

	_check(hero != null and hero.get_current_mascot_id() == "mascot_heaven_bunny", "Home displays Angel Bunny on Cloud Garden")
	for st_name in [&"Idle", &"Blink", &"Happy", &"Excited", &"Celebrate", &"Surprised", &"Disappointed", &"Sleep", &"Wake", &"TapReaction"]:
		hero.play_state(st_name)
		_check(hero.get_current_state() == st_name, "Angel Bunny handles state %s" % st_name)

	for pair in [
		["heaven_golden_gates", "mascot_heaven_pegasus"],
		["heaven_floating_paradise", "mascot_heaven_unicorn"],
		["heaven_celestial_lotus", "mascot_heaven_swan"],
		["heaven_cloud_garden", "mascot_heaven_bunny"],
	]:
		gm.call("select_theme", str(pair[0]))
		await _wait_seconds(0.28)
		_check(hero.get_current_mascot_id() == str(pair[1]), "Home switches to %s cleanly" % pair[1])
		_check(hero.get_active_child_sprite_count() == 1, "Single active child sprite on %s" % pair[1])

	# SplashView + Win + Fail Modals + Gallery cameos
	main.call("show_splash", 1.2)
	await _wait_seconds(0.05)
	var sp_m := splash.find_child("SplashMascotDisplay", true, false) as MascotDisplay
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_heaven_bunny", "SplashView displays sleeping Angel Bunny")

	gm.call("select_theme", "heaven_floating_paradise")
	modals.show_perfect_win_modal(5, {"completed_count": 5, "coin_reward": 50}, func(_p: Variant = null) -> void: pass)
	await _wait_seconds(0.05)
	var win_m := modals.find_child("WinMascotDisplay", true, false) as MascotDisplay
	_check(win_m != null and win_m.get_current_mascot_id() == "mascot_heaven_unicorn", "Win modal displays Celestial Unicorn")
	modals.close_all()

	gm.call("select_theme", "heaven_celestial_lotus")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_seconds(0.05)
	var fail_m := modals.find_child("FailedMascotDisplay", true, false) as MascotDisplay
	_check(fail_m != null and fail_m.get_current_mascot_id() == "mascot_heaven_swan", "Failed modal displays Divine Swan")
	modals.close_all()

	modals.show_themes_modal()
	await _wait_seconds(0.06)
	var heaven_tab := modals.find_child("FilterBtn_heaven", true, false) as BaseButton
	if heaven_tab != null:
		heaven_tab.emit_signal("pressed")
		await _wait_seconds(0.04)
	for tid_g in expected_heaven.keys():
		var cameo := modals.find_child("MascotCameo_%s" % tid_g, true, false) as Control
		var cameo_ic: TextureRect = cameo.get_child(0) as TextureRect if cameo != null and cameo.get_child_count() > 0 else null
		_check(cameo != null and cameo_ic != null and cameo_ic.texture != null, "Gallery cameo rendered for %s" % tid_g)
	modals.close_all()

	# Adventure Map integration: Main WorldMapView Heaven Shrine + KingdomTrailView companion + Rescue
	main.call("show_world_map")
	await _wait_seconds(0.05)
	var wmap: WorldMapView = main._world_map_view
	var h_shrine := wmap.find_child("ShrineMascot_heaven", true, false) as MascotDisplay
	_check(h_shrine != null and h_shrine.get_current_mascot_id() == "mascot_heaven_bunny", "WorldMapView Heaven Shrine displays Angel Bunny")

	# Progression inside Golden Gates territory (level 80, heaven_golden_gates) assigns Baby Pegasus even if selected theme differs
	var gg_terr := MapCatalog.get_territory_by_id("heaven_golden_gates")
	var gg_lvl := int(gg_terr["start_level"])
	var prev_idx: int = int(gm.get("state").get("current_level_index", 0))
	gm.get("state")["current_level_index"] = gg_lvl - 1
	gm.call("select_theme", "heaven_celestial_lotus")
	main.call("show_kingdom_trail", "heaven", gg_lvl)
	await _wait_seconds(0.06)
	var kt: KingdomTrailView = main._kingdom_trail_view
	var comp := kt.find_child("TrailCompanionMascot", true, false) as MascotDisplay
	_check(comp != null and comp.get_current_mascot_id() == "mascot_heaven_pegasus",
		"KingdomTrailView displays Golden Gates Baby Pegasus (%s)" % (comp.get_current_mascot_id() if comp != null else "null"))
	gm.get("state")["current_level_index"] = prev_idx

	# Animal Rescue entity hosting Heaven mascot
	for tid_r in expected_heaven.keys():
		var rent := RescueBubbleEntity.new()
		main.add_child(rent)
		rent.setup({"id": "r_%s" % tid_r, "required": 2, "remaining": 1}, 46.0, tid_r)
		var r_disp := rent.find_child("TrappedMascotDisplay", true, false) as MascotDisplay
		_check(r_disp != null and r_disp.get_current_mascot_id() == str(expected_heaven[tid_r]["mid"]),
			"RescueBubbleEntity on %s traps %s" % [tid_r, expected_heaven[tid_r]["mid"]])
		rent.queue_free()

	# Verify persistence across GameManager save reload
	gm.call("select_theme", "heaven_golden_gates")
	sm.call("save_atomic", gm.get("state"))
	var reloaded: Dictionary = sm.call("load_save")
	_check(str(reloaded.get("selected_theme", "")) == "heaven_golden_gates", "Heaven theme persisted cleanly across save")
	splash.refresh_selected_mascot()
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_heaven_pegasus", "SplashView restores Baby Pegasus from persisted save")

	main.queue_free()
	await _wait_seconds(0.05)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("HEAVEN_MASCOTS_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
