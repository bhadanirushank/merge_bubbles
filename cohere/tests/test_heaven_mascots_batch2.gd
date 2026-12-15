extends SceneTree

## Comprehensive automated test & full 30-mascot audit for Heaven Kingdom Batch 2:
## - Moonlight Kitten (heaven_moon_palace, L910)
## - Rainbow Peacock (heaven_rainbow_sanctuary, L1220)
## - Golden Deer (heaven_divine_sanctuary, L1670)
## - Celestial Griffin (heaven_eternal_paradise, L2300)
## Also audits all 30/30 themes (6 Ocean + 8 Fire + 8 Ice + 8 Heaven) & all UI/Map/Rescue flows.

const SAVE_PATH := "user://test_heaven_b2_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("HEAVEN_B2_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	var expected_b2 := {
		"heaven_moon_palace":         {"mid": "mascot_heaven_moonlight_kitten",  "sp": "moonlight_kitten",  "prof": "kitten_moon_tail",      "unlock": 910},
		"heaven_rainbow_sanctuary":   {"mid": "mascot_heaven_rainbow_peacock",   "sp": "rainbow_peacock",   "prof": "peacock_rainbow_fan",   "unlock": 1220},
		"heaven_divine_sanctuary":    {"mid": "mascot_heaven_golden_deer",       "sp": "golden_deer",       "prof": "deer_golden_antlers",   "unlock": 1670},
		"heaven_eternal_paradise":    {"mid": "mascot_heaven_celestial_griffin", "sp": "celestial_griffin", "prof": "griffin_golden_wings",  "unlock": 2300},
	}

	# 1. Complete 30/30 campaign mascot audit (Ocean=6, Fire=8, Ice=8, Heaven=8)
	var all_m := MascotCatalog.all_mascots()
	_check(all_m.size() == 30, "Catalog contains exact 30/30 mascots (got %d)" % all_m.size())
	var counts_by_k := {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0}
	var all_species := {}
	var all_profiles := {}
	for m in all_m:
		var kd := str(m.get("kingdom", ""))
		counts_by_k[kd] = int(counts_by_k.get(kd, 0)) + 1
		all_species[str(m.get("species", ""))] = true
		all_profiles[str(m.get("animation_profile", ""))] = true
	_check(int(counts_by_k["ocean"]) == 6 and int(counts_by_k["fire"]) == 8 and int(counts_by_k["ice"]) == 8 and int(counts_by_k["heaven"]) == 8,
		"Kingdom breakdown exact (Ocean=6, Fire=8, Ice=8, Heaven=8): %s" % str(counts_by_k))
	_check(all_species.size() == 30 and all_profiles.size() == 30, "All 30 mascots have unique species and animation profiles")

	for th_all in ThemeCatalog.all_themes():
		var tid_a := str(th_all["id"])
		var mid_a := ThemeCatalog.get_mascot_id_for_theme(tid_a)
		_check(MascotCatalog.has_mascot(mid_a) and MascotCatalog.is_mascot_asset_ready(mid_a),
			"Theme %s maps to ready mascot %s" % [tid_a, mid_a])
		_check(str(MascotCatalog.get_mascot(mid_a).get("kingdom", "")) == str(th_all["kingdom"]),
			"Theme %s uses same-kingdom mascot %s" % [tid_a, mid_a])

	# 2. Verify Batch 2 milestones, poses, transparent alpha corners, part_mask, and Peacock split layers
	for tid in expected_b2:
		var exp: Dictionary = expected_b2[tid]
		var th: Dictionary = ThemeCatalog.get_theme(tid)
		_check(int(th.get("unlock_levels", -1)) == int(exp["unlock"]), "%s unlock milestone %d preserved" % [tid, int(exp["unlock"])])
		_check(str(th.get("mascot_id", "")) == str(exp["mid"]), "%s maps to %s" % [tid, exp["mid"]])
		var md: Dictionary = MascotCatalog.get_mascot(str(exp["mid"]))
		_check(str(md.get("species", "")) == str(exp["sp"]) and str(md.get("animation_profile", "")) == str(exp["prof"]),
			"%s species & profile match" % exp["mid"])
		var mask_p := str(md.get("part_mask", ""))
		_check(mask_p != "" and ResourceLoader.exists(mask_p), "%s localized animation mask exists" % exp["mid"])
		for pkey in ["idle", "win", "sad", "sleep", "portrait"]:
			var tex := MascotCatalog.load_pose_texture(str(exp["mid"]), pkey)
			_check(tex != null and tex.get_width() >= 64 and tex.get_height() >= 64, "%s %s texture valid" % [exp["mid"], pkey])
			if tex != null:
				var im := tex.get_image()
				_check(im.get_pixel(2, 2).a < 0.05 and im.get_pixel(im.get_width() - 3, im.get_height() - 3).a < 0.05,
					"%s %s corners cleanly transparent" % [exp["mid"], pkey])
	for extra_p in [
		"res://assets/textures/mascots/mascot_heaven_rainbow_peacock_body.png",
		"res://assets/textures/mascots/mascot_heaven_rainbow_peacock_fan.png",
	]:
		_check(ResourceLoader.exists(extra_p) and ResourceLoader.load(extra_p) != null, "Peacock split layer exists: %s" % extra_p)

	# 3. Runtime state machine, Peacock fan layer, Splash/Win/Fail/Gallery/Adventure Map/Rescue integration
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
		st["selected_theme"] = "heaven_rainbow_sanctuary"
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

	_check(hero != null and hero.get_current_mascot_id() == "mascot_heaven_rainbow_peacock", "Home displays Rainbow Peacock on Rainbow Sanctuary")
	var fan_node := hero.find_child("MascotFanLayer", true, false) as TextureRect
	_check(fan_node != null and fan_node.visible and fan_node.texture != null, "Rainbow Peacock separates fan layer cleanly during Idle")

	for st_name in [&"Idle", &"Blink", &"Happy", &"Excited", &"Celebrate", &"Surprised", &"Disappointed", &"Sleep", &"Wake", &"TapReaction"]:
		hero.play_state(st_name)
		_check(hero.get_current_state() == st_name, "Rainbow Peacock handles state %s" % st_name)

	for pair in [
		["heaven_moon_palace", "mascot_heaven_moonlight_kitten"],
		["heaven_divine_sanctuary", "mascot_heaven_golden_deer"],
		["heaven_eternal_paradise", "mascot_heaven_celestial_griffin"],
		["heaven_rainbow_sanctuary", "mascot_heaven_rainbow_peacock"],
	]:
		gm.call("select_theme", str(pair[0]))
		await _wait_seconds(0.28)
		_check(hero.get_current_mascot_id() == str(pair[1]), "Home switches cleanly to %s" % pair[1])
		_check(hero.get_active_child_sprite_count() == 1, "Single primary sprite counter on %s" % pair[1])
		_check(fan_node.visible == (str(pair[1]) == "mascot_heaven_rainbow_peacock"), "Fan layer only active on Rainbow Peacock")

	# SplashView + Win + Fail + Gallery cameos across all 8 Heaven themes
	gm.call("select_theme", "heaven_moon_palace")
	main.call("show_splash", 1.2)
	await _wait_seconds(0.05)
	var sp_m := splash.find_child("SplashMascotDisplay", true, false) as MascotDisplay
	_check(sp_m != null and sp_m.get_current_mascot_id() == "mascot_heaven_moonlight_kitten", "SplashView displays sleeping Moonlight Kitten")

	gm.call("select_theme", "heaven_eternal_paradise")
	modals.show_perfect_win_modal(5, {"completed_count": 5, "coin_reward": 50}, func(_p: Variant = null) -> void: pass)
	await _wait_seconds(0.05)
	var win_m := modals.find_child("WinMascotDisplay", true, false) as MascotDisplay
	_check(win_m != null and win_m.get_current_mascot_id() == "mascot_heaven_celestial_griffin", "Win modal displays Celestial Griffin")
	modals.close_all()

	gm.call("select_theme", "heaven_divine_sanctuary")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_seconds(0.05)
	var fail_m := modals.find_child("FailedMascotDisplay", true, false) as MascotDisplay
	_check(fail_m != null and fail_m.get_current_mascot_id() == "mascot_heaven_golden_deer", "Failed modal displays Golden Deer")
	modals.close_all()

	modals.show_themes_modal()
	await _wait_seconds(0.06)
	var heaven_tab := modals.find_child("FilterBtn_heaven", true, false) as BaseButton
	if heaven_tab != null:
		heaven_tab.emit_signal("pressed")
		await _wait_seconds(0.04)
	for tid_g in expected_b2.keys():
		var cameo := modals.find_child("MascotCameo_%s" % tid_g, true, false) as Control
		var cameo_ic: TextureRect = cameo.get_child(0) as TextureRect if cameo != null and cameo.get_child_count() > 0 else null
		_check(cameo != null and cameo_ic != null and cameo_ic.texture != null, "Gallery cameo rendered for %s" % tid_g)
	modals.close_all()

	# Adventure Map trail companion across all 4 Batch 2 territories + Rescue (independent of global selected_theme)
	var orig_lvl_idx: int = int(gm.get("state").get("current_level_index", 0))
	gm.call("select_theme", "ocean_coral_lagoon")
	for pair_kt in [
		["heaven_moon_palace", "mascot_heaven_moonlight_kitten"],
		["heaven_rainbow_sanctuary", "mascot_heaven_rainbow_peacock"],
		["heaven_divine_sanctuary", "mascot_heaven_golden_deer"],
		["heaven_eternal_paradise", "mascot_heaven_celestial_griffin"],
	]:
		var t_meta := MapCatalog.get_territory_by_id(str(pair_kt[0]))
		var t_lvl := int(t_meta["start_level"])
		gm.get("state")["current_level_index"] = t_lvl - 1
		main.call("show_kingdom_trail", "heaven", t_lvl)
		await _wait_seconds(0.05)
		var comp := (main._kingdom_trail_view as KingdomTrailView).find_child("TrailCompanionMascot", true, false) as MascotDisplay
		_check(comp != null and comp.get_current_mascot_id() == str(pair_kt[1]), "KingdomTrail companion at %s (Lvl %d) shows %s" % [pair_kt[0], t_lvl, pair_kt[1]])

		var rent := RescueBubbleEntity.new()
		main.add_child(rent)
		rent.setup({"id": "r_%s" % pair_kt[0], "required": 2, "remaining": 1}, 46.0, str(pair_kt[0]))
		var r_disp := rent.find_child("TrappedMascotDisplay", true, false) as MascotDisplay
		_check(r_disp != null and r_disp.get_current_mascot_id() == str(pair_kt[1]), "RescueBubbleEntity hosts %s" % pair_kt[1])
		rent.queue_free()
	gm.get("state")["current_level_index"] = orig_lvl_idx

	# Persistence
	gm.call("select_theme", "heaven_eternal_paradise")
	sm.call("save_atomic", gm.get("state"))
	var reloaded: Dictionary = sm.call("load_save")
	_check(str(reloaded.get("selected_theme", "")) == "heaven_eternal_paradise", "Theme persisted cleanly across save")

	main.queue_free()
	await _wait_seconds(0.05)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("HEAVEN_B2_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
