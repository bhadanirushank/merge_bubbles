extends SceneTree

## Verification Suite for Refined Main Level CTA + Leaderboard / Explorer Hub Removal:
## - Custom 3D icon assets & PlayButtonJewelPlinth shader (mode=4) verification
## - Clean removal of ProfileButton (Explorer Hub) and LeaderboardButton from HomeView
## - Preservation of Hearts, Coins, Settings, HeroMascotDisplay, Gallery, AdventureMap
## - Signal wiring & interactive Play CTA press/release juice + return to resting scale
## - 4-kingdom accent sync + multi-resolution symmetric non-overlap (390x844, 540x960, 800x1280)

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("HOME_REDESIGN_FAIL: %s" % msg)


func _wait_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _rect_inside(r: Rect2, vp: Vector2) -> bool:
	return r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= vp.x + 1.0 and r.end.y <= vp.y + 1.0


func _run() -> void:
	var icon_paths := [
		"res://assets/textures/ui_home/ui_heart_gem.png",
		"res://assets/textures/ui_home/ui_coin_medallion.png",
		"res://assets/textures/ui_home/ui_gear_medallion.png",
		"res://assets/textures/ui_home/ui_gallery_frame.png",
		"res://assets/textures/ui_home/ui_map_scroll.png",
		"res://assets/textures/ui_home/ui_play_chevron.png",
		"res://assets/textures/ui_home/ui_plus_gem.png",
	]
	for p in icon_paths:
		_check(ResourceLoader.exists(p) and load(p) != null, "3D Home UI texture loads cleanly: %s" % p)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://test_home_redesign_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 777
		st["hearts"] = 3
		st["last_heart_refill_unix"] = now_u - 65
		st["current_level_index"] = 12 # Level 13
		st["unlocked_themes"] = all_ids
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(3, now_u - 65, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)
	main.call("show_home")
	await _wait_frames(4)

	var home := main.get_node("UILayer/HomeView") as HomeView
	_check(home != null and home.visible, "HomeView mounted cleanly")

	# Removal checks: Explorer Hub, Leaderboard, HeroSanctuaryHalo ring & DecorOrb bubbles must be absent
	_check(home.find_child("ProfileButton", true, false) == null, "ProfileButton (Explorer Hub) cleanly removed")
	_check(home.find_child("LeaderboardButton", true, false) == null, "LeaderboardButton cleanly removed")
	_check(home.find_child("HeroSanctuaryHalo", true, false) == null, "HeroSanctuaryHalo circle/ring cleanly removed")
	_check(home.find_child("DecorOrb_1", true, false) == null and home.find_child("DecorOrb_2", true, false) == null and home.find_child("DecorOrb_3", true, false) == null, "Decorative Home floating bubbles cleanly removed")

	# Preserved Home node inventory
	var hearts := home.find_child("HeartsPillButton", true, false) as BaseButton
	var coins := home.find_child("CoinsPillButton", true, false) as BaseButton
	var gear := home.find_child("HomeSettingsButton", true, false) as BaseButton
	var hero := home.find_child("HeroMascotDisplay", true, false) as MascotDisplay
	var play := home.find_child("PlayLevelButton", true, false) as Button
	var plinth := home.find_child("PlayButtonJewelPlinth", true, false) as ColorRect
	var gal := home.find_child("GalleryButton", true, false) as BaseButton
	var amap := home.find_child("AdventureMapButton", true, false) as BaseButton
	for pair in [["HeartsPillButton", hearts], ["CoinsPillButton", coins], ["HomeSettingsButton", gear], ["HeroMascotDisplay", hero], ["PlayLevelButton", play], ["PlayButtonJewelPlinth", plinth], ["GalleryButton", gal], ["AdventureMapButton", amap]]:
		_check(pair[1] != null and (pair[1] as Control).visible, "%s present and visible" % pair[0])

	_check(plinth.material is ShaderMaterial and int((plinth.material as ShaderMaterial).get_shader_parameter("mode")) == 4, "PlayButtonJewelPlinth uses mode=4 fantasy jewel CTA shader")

	# Level 13 & counters synced
	_check(play.text == "Level 13", "Play CTA text displays Level 13")
	_check((home.get("_coins_lbl") as Label).text == "777", "Coins label synced")
	_check((home.get("_hearts_lbl") as Label).text == "3", "Hearts label synced")

	# Play CTA press/release juice test + navigation integrity
	var p_mat := plinth.material as ShaderMaterial
	play.emit_signal("button_down")
	await create_timer(0.09).timeout
	await _wait_frames(2)
	_check(float(p_mat.get_shader_parameter("press_depth")) > 0.75, "Play CTA compresses into 3D plinth on press")
	_check(play.scale.y < 0.97, "Play CTA applies squash/press scale on button_down")
	play.emit_signal("button_up")
	await create_timer(0.28).timeout
	await _wait_frames(2)
	_check(float(p_mat.get_shader_parameter("press_depth")) < 0.05, "Play CTA plinth rebounds cleanly on release")
	_check(is_equal_approx(play.scale.x, 1.0) or absf(play.scale.x - 1.0) <= 0.02, "Play CTA scale returns near resting 1.0 after release")

	# Level 2350 overflow check
	var st2: Dictionary = gm.get("state")
	st2["current_level_index"] = 2349
	st2["hearts"] = 5
	gm.set("state", st2)
	gm.set("_heart_state", HeartRules.init_with_data(5, 0, int(Time.get_unix_time_from_system())))
	gm.call("emit_all")
	home.refresh()
	await _wait_frames(3)
	_check(play.text == "Level 2350", "Play CTA updates dynamically to Level 2350")
	_check((home.get("_hearts_timer_lbl") as Label).text == "Full", "Hearts timer displays Full at max hearts")

	# Kingdom switches (Ocean, Fire, Ice, Heaven) sync HeroMascotDisplay cleanly with no halo/orbs
	var kingdoms := [
		["ocean_coral_lagoon", "ocean", "mascot_ocean_octopus", 0],
		["fire_ember_valley", "fire", "mascot_fire_dragon", 1],
		["ice_frost_valley", "ice", "mascot_ice_penguin", 2],
		["heaven_cloud_garden", "heaven", "mascot_heaven_bunny", 3],
	]
	for kspec in kingdoms:
		gm.call("select_theme", kspec[0])
		await create_timer(0.18).timeout
		await _wait_frames(3)
		_check(str(home.get("_active_kingdom")) == str(kspec[1]), "Active kingdom updated to %s" % kspec[1])
		_check(hero.get_current_mascot_id() == str(kspec[2]), "Hero mascot updated to %s" % kspec[2])
		_check(home.find_child("HeroSanctuaryHalo", true, false) == null, "No sanctuary ring recreated in %s" % kspec[1])
		_check(home.find_child("DecorOrb_1", true, false) == null and home.find_child("DecorOrb_2", true, false) == null and home.find_child("DecorOrb_3", true, false) == null, "No floating Home bubbles recreated in %s" % kspec[1])

	# Multi-viewport responsive balance, non-overlap & hierarchy dominance check
	for vp_sz in [Vector2i(390, 844), Vector2i(540, 960), Vector2i(800, 1280)]:
		root.size = vp_sz
		home.apply_safe_area(root)
		home.refresh()
		await _wait_frames(3)
		var vp: Vector2 = home.get_viewport_rect().size
		var ctrls := [hearts, coins, gear, play, gal, amap]
		var rects: Array[Rect2] = []
		for c in ctrls:
			var r := (c as Control).get_global_rect()
			_check(_rect_inside(r, vp), "%s inside %s viewport (rect=%s)" % [c.name, str(vp_sz), str(r)])
			rects.append(r)
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				_check(not rects[i].intersects(rects[j]), "No overlap between %s and %s at %s" % [ctrls[i].name, ctrls[j].name, str(vp_sz)])
		var hero_r := hero.get_global_rect()
		_check(not hero_r.intersects(play.get_global_rect()) and not hero_r.intersects(coins.get_global_rect()) and not hero_r.intersects(hearts.get_global_rect()),
			"HeroMascotDisplay clears HUD & Play button at %s" % str(vp_sz))
		# Balanced 2-button dock centering check (Gallery & Map centered symmetrically under PlayLevelButton)
		var dock_mid_x: float = (gal.position.x + amap.position.x + amap.size.x) * 0.5
		_check(absf(dock_mid_x - vp.x * 0.5) <= 2.5, "Gallery & Map dock balanced symmetrically around center at %s" % str(vp_sz))
		var play_area := play.size.x * play.size.y
		var gal_area := gal.size.x * gal.size.y
		_check(play_area > gal_area * 1.75, "PlayLevelButton strongly dominates utility buttons at %s (%.0f vs %.0f)" % [str(vp_sz), play_area, gal_area])

	print("HOME_REDESIGN_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
