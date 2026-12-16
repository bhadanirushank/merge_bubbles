extends SceneTree

## Comprehensive Verification Suite for Adventure Map Territory-Specific Animal Assignment:
## - All 30 territories -> exact mascot ID & name (Ocean 6, Fire 8, Ice 8, Heaven 8)
## - Global selected theme / Gallery selection isolation (does NOT leak into map)
## - Level previews (unlocked, locked & completed replay) show level's territory mascot
## - Map scrolling & Rescue orb badges display each scrolled territory's own animal
## - Kingdom filters keep progression companion tied strictly to actual progression level
## - Same-territory travel & cross-territory / cross-kingdom smooth animal transition -> Idle
## - Restart / save persistence + zero unreached Gallery theme auto-unlocking + zero duplicates

const SAVE_PATH := "user://test_map_terr_mascots_save.json"

const EXPECTED_30 := {
	# Ocean (6)
	"ocean_coral_lagoon":     "mascot_ocean_octopus",
	"ocean_lost_atlantis":    "mascot_ocean_turtle",
	"ocean_jellyfish_forest": "mascot_ocean_jellyfish",
	"ocean_treasure_bay":     "mascot_ocean_clownfish",
	"ocean_pearl_cavern":     "mascot_ocean_seahorse",
	"ocean_midnight":         "mascot_ocean_anglerfish",
	# Fire (8)
	"fire_ember_valley":      "mascot_fire_dragon",
	"fire_molten_caverns":    "mascot_fire_magma_turtle",
	"fire_crimson_dunes":     "mascot_fire_salamander",
	"fire_phoenix_temple":    "mascot_fire_phoenix",
	"fire_obsidian_fortress": "mascot_fire_obsidian_wolf",
	"fire_blazing_forest":    "mascot_fire_fox",
	"fire_dragon_summit":     "mascot_fire_flame_lion",
	"fire_eternal_sun":       "mascot_fire_solar_bird",
	# Ice (8)
	"ice_frost_valley":       "mascot_ice_penguin",
	"ice_crystal_woods":      "mascot_ice_arctic_fox",
	"ice_frozen_falls":       "mascot_ice_seal",
	"ice_glacier_palace":     "mascot_ice_snowy_owl",
	"ice_aurora_lake":        "mascot_ice_reindeer",
	"ice_winter_bloom":       "mascot_ice_arctic_hare",
	"ice_frost_dragon":       "mascot_ice_polar_bear",
	"ice_eternal_winter":     "mascot_ice_mammoth",
	# Heaven (8)
	"heaven_cloud_garden":      "mascot_heaven_bunny",
	"heaven_golden_gates":      "mascot_heaven_pegasus",
	"heaven_floating_paradise": "mascot_heaven_unicorn",
	"heaven_celestial_lotus":   "mascot_heaven_swan",
	"heaven_moon_palace":       "mascot_heaven_moonlight_kitten",
	"heaven_rainbow_sanctuary": "mascot_heaven_rainbow_peacock",
	"heaven_divine_sanctuary":  "mascot_heaven_golden_deer",
	"heaven_eternal_paradise":  "mascot_heaven_celestial_griffin",
}

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: %s" % msg)


func _wait_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	await _wait_frames(2)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1. Exact 30/30 Territory-to-Animal Mapping in MapCatalog & Level Resolver
	var terrs := MapCatalog.get_chronological_territories()
	_check(terrs.size() == 30, "Chronological territories count == 30")
	for t in terrs:
		var tid := str(t["id"])
		var exp_mid := str(EXPECTED_30.get(tid, ""))
		_check(exp_mid != "", "Expected mapping exists for %s" % tid)
		_check(str(t.get("mascot_id", "")) == exp_mid, "Territory %s mascot_id == %s (got %s)" % [tid, exp_mid, str(t.get("mascot_id", ""))])
		_check(bool(t.get("has_native_mascot", false)), "Territory %s has native mascot ready (no fallback)" % tid)
		_check(MapCatalog.get_mascot_id_for_territory(tid) == exp_mid, "get_mascot_id_for_territory(%s) == %s" % [tid, exp_mid])
		var sl := int(t["start_level"])
		var el := int(t["end_level"])
		var ml := (sl + el) / 2
		_check(MapCatalog.get_mascot_id_for_level(sl) == exp_mid, "Start level %d of %s resolves to %s" % [sl, tid, exp_mid])
		_check(MapCatalog.get_mascot_id_for_level(ml) == exp_mid, "Mid level %d of %s resolves to %s" % [ml, tid, exp_mid])
		_check(MapCatalog.get_mascot_id_for_level(el) == exp_mid, "End level %d of %s resolves to %s" % [el, tid, exp_mid])

	# 2. Boot Real Game with Isolated Test Save
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var now_u := int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	# Unlock ONLY Coral Lagoon initially, advance progression to Level 1 (Coral Lagoon),
	# yet select another Gallery theme/mascot if unlocked later to verify total decoupling.
	st["current_level_index"] = 0
	st["highest_unlocked_index"] = 0
	st["completed_levels"] = {}
	st["coins"] = 500
	gm.set("state", st)
	gm.call("emit_all")

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var trail: KingdomTrailView = main._kingdom_trail_view
	var wmap: WorldMapView = main._world_map_view
	var modals: Modals = main._modals

	# Verify exact single companion node exists (no overlapping/duplicate companion instances)
	var all_comps := trail.find_children("TrailCompanionMascot*", "MascotDisplay", true, false)
	_check(all_comps.size() == 1, "Exactly one TrailCompanionMascot exists (count=%d)" % all_comps.size())
	var comp := all_comps[0] as MascotDisplay

	# Verify Coral Lagoon (Level 1) displays ONLY Octopus even if player unlocks & selects Moonlight Kitten globally
	st["unlocked_themes"] = ["ocean_coral_lagoon", "heaven_moon_palace", "fire_ember_valley", "ice_frost_valley"]
	gm.set("state", st)
	gm.call("emit_all")
	gm.call("select_theme", "heaven_moon_palace")
	_check(str(gm.call("get_selected_theme")) == "heaven_moon_palace", "Global gameplay theme switched to heaven_moon_palace outside map")

	main.call("show_kingdom_trail", "all", 1)
	await _wait_frames(4)
	_check(comp.visible and comp.get_current_mascot_id() == "mascot_ocean_octopus",
		"Level 1 Coral Lagoon displays Octopus even when global theme is Moon Palace (got %s)" % comp.get_current_mascot_id())
	_check(str(gm.call("get_selected_theme")) == "heaven_moon_palace", "Opening map preserves player's globally selected theme")

	# 3. Verify territory-to-companion checks for Ember Valley (Lvl 15), Frost Valley (Lvl 30), Moon Palace
	var mp_lvl := int(MapCatalog.get_territory_by_id("heaven_moon_palace")["start_level"])
	for case_spec in [
		[15, "fire_ember_valley", "mascot_fire_dragon", "ocean_coral_lagoon"],
		[30, "ice_frost_valley", "mascot_ice_penguin", "fire_ember_valley"],
		[mp_lvl, "heaven_moon_palace", "mascot_heaven_moonlight_kitten", "ocean_coral_lagoon"],
	]:
		var lvl_c: int = int(case_spec[0])
		var tid_c: String = str(case_spec[1])
		var exp_c: String = str(case_spec[2])
		var global_override: String = str(case_spec[3])
		_check(str(MapCatalog.get_territory_for_level(lvl_c)["id"]) == tid_c, "Level %d belongs to %s" % [lvl_c, tid_c])
		gm.call("select_theme", global_override)
		st["current_level_index"] = lvl_c - 1
		st["highest_unlocked_index"] = lvl_c - 1
		gm.set("state", st)
		gm.call("emit_all")
		main.call("show_kingdom_trail", "all", lvl_c)
		await _wait_frames(3)
		_check(comp.get_current_mascot_id() == exp_c,
			"Level %d (%s) displays %s even with global theme=%s (got %s)" % [lvl_c, tid_c, exp_c, global_override, comp.get_current_mascot_id()])

	# 4. World Map Kingdom Drawer Badges show exact 30 territory mascots without unlocking themes
	st["unlocked_themes"] = ["ocean_coral_lagoon"]
	st["current_level_index"] = 0
	st["highest_unlocked_index"] = 0
	gm.set("state", st)
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("show_world_map")
	await _wait_frames(3)
	for kd_name in ["ocean", "fire", "ice", "heaven"]:
		wmap._open_kingdom_drawer(kd_name)
		await _wait_frames(2)
		for t_kd in MapCatalog.get_territories_for_kingdom(kd_name):
			var d_tid := str(t_kd["id"])
			var badge_rect := wmap.find_child("DrawerMascot_%s" % d_tid, true, false) as TextureRect
			_check(badge_rect != null and badge_rect.texture != null and str(badge_rect.get_meta("mascot_id", "")) == str(t_kd["mascot_id"]),
				"Drawer shows exact territory mascot %s for %s" % [t_kd["mascot_id"], d_tid])
	wmap._drawer_overlay.visible = false
	_check(gm.get("state")["unlocked_themes"].size() == 1, "Browsing World Map & territories does NOT auto-unlock locked Gallery themes")

	# 5. Map Scrolling & Kingdom Filters Keep Companion Tied to Progression Level; Scrolled Headers/Rescue Nodes Match Scrolled Territory
	# Unlock first 130 levels so completed replay & Rescue badges can be tapped & inspected cleanly
	var comp_dict := {}
	for li in range(1, 131):
		comp_dict[str(li)] = true
	st["completed_levels"] = comp_dict
	st["current_level_index"] = 130 # Level 131 (still in Molten Caverns)
	st["highest_unlocked_index"] = 130
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley"]
	gm.set("state", st)
	gm.call("select_theme", "fire_ember_valley")
	gm.call("emit_all")

	main.call("show_kingdom_trail", "all", 131)
	await _wait_frames(4)
	_check(comp.get_current_mascot_id() == "mascot_fire_magma_turtle", "Progression Lvl 131 uses Molten Caverns Magma Turtle")

	# Filter to Heaven while progression stays Lvl 131 (Fire): companion should hide (not sit on Heaven!) & progression stays 131
	trail.set_kingdom_filter("heaven")
	await _wait_frames(3)
	_check(not comp.visible, "Companion hides cleanly when filtered to a kingdom outside actual progression level")
	_check(int(gm.call("get_current_level_number")) == 131, "Filtering kingdom does not alter progression level")

	# Return to "all", scroll away to Coral Lagoon (Level 1) & check companion stays Magma Turtle (and hides offscreen), while Level 1 replay preview shows Octopus!
	trail.set_kingdom_filter("all")
	trail.scroll_to_level(1, true)
	await _wait_frames(3)
	_check(int(gm.call("get_current_level_number")) == 131, "Scrolling to Level 1 does not alter saved progression")
	_check(comp.get_current_mascot_id() == "mascot_fire_magma_turtle", "Companion identity stays tied to progression Level 131 while browsing Level 1")

	var n1 := trail.get_node_for_level(1)
	_check(n1 != null, "Level 1 node visible after scrolling to Coral Lagoon")
	n1._btn.emit_signal("pressed")
	await _wait_frames(3)
	var prev_card := modals.get_top_card()
	var prev_lbl := prev_card.find_child("PreviewCompanionLabel", true, false) as Label if prev_card != null else null
	_check(prev_lbl != null and prev_lbl.text == "Baby Octopus", "Completed Level 1 replay preview shows Coral Lagoon Baby Octopus (got %s)" % (prev_lbl.text if prev_lbl != null else "null"))
	modals.close_all()
	await _wait_seconds(0.16)

	# Scroll to Frost Valley Level 32 (Rescue level) & verify Rescue node orb & preview show Baby Penguin!
	trail.scroll_to_level(32, true)
	await _wait_frames(3)
	var n32 := trail.get_node_for_level(32)
	_check(n32 != null and n32._last_rescue_mid == "mascot_ice_penguin",
		"Level 32 Rescue orb badge displays Frost Valley's Baby Penguin (got %s)" % (n32._last_rescue_mid if n32 != null else "null"))
	n32._btn.emit_signal("pressed")
	await _wait_frames(3)
	var r32_card := modals.get_top_card()
	var r32_lbl := r32_card.find_child("PreviewCompanionLabel", true, false) as Label if r32_card != null else null
	var r32_txt := ""
	if r32_card != null:
		for lb in r32_card.find_children("*", "Label", true, false):
			r32_txt += (lb as Label).text + " | "
	_check(r32_lbl != null and r32_lbl.text == "Baby Penguin" and r32_txt.contains("Rescue Baby Penguin"),
		"Completed Level 32 replay preview shows Baby Penguin + Rescue Baby Penguin")
	modals.close_all()
	await _wait_frames(3)

	# 6. Same-Territory Travel Transition (Level 1 -> Level 2 keeps Octopus -> settles Idle)
	st["current_level_index"] = 1
	st["highest_unlocked_index"] = 1
	st["completed_levels"] = {"1": true}
	st["unlocked_themes"] = ["ocean_coral_lagoon", "fire_ember_valley", "ice_frost_valley"]
	st["map_state"]["pending_celebration"] = {
		"level_num": 1,
		"stars": 3,
		"was_replay": false,
		"territory_completed": false,
		"next_level": 2,
		"is_finale": false,
	}
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", -1)
	await _wait_frames(4)
	_check(comp.get_current_mascot_id() == "mascot_ocean_octopus", "Same-territory celebration starts with Octopus")
	await _wait_seconds(2.8)
	_check(comp.get_current_mascot_id() == "mascot_ocean_octopus", "Same-territory travel keeps Octopus after arriving at Level 2")
	_check(comp.get_current_state() == &"Idle", "Same-territory arrival settles into Idle animation (state=%s)" % str(comp.get_current_state()))

	# 7. Cross-Territory & Cross-Kingdom Automatic Animal Transition (Level 10 Coral Lagoon -> Level 11 Ember Valley)
	# Global theme deliberately set to ice_frost_valley to prove transition uses ONLY territory mascots!
	gm.call("select_theme", "ice_frost_valley")
	st["current_level_index"] = 10
	st["highest_unlocked_index"] = 10
	var done10 := {}
	for d_i in range(1, 11):
		done10[str(d_i)] = true
	st["completed_levels"] = done10
	st["map_state"]["pending_celebration"] = {
		"level_num": 10,
		"stars": 3,
		"was_replay": false,
		"territory_completed": true,
		"next_level": 11,
		"is_finale": false,
	}
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", -1)
	await _wait_frames(4)
	_check(comp.get_current_mascot_id() == "mascot_ocean_octopus",
		"Final-level celebration at Level 10 starts as outgoing Coral Lagoon Octopus (got %s)" % comp.get_current_mascot_id())
	_check(comp.get_current_state() == &"Celebrate",
		"Step 1: Outgoing Octopus celebrates on Level 10 (state=%s)" % str(comp.get_current_state()))

	# Wait into Leg 1 (~1.05s from start = 0.33s into 1.55s travel): still Octopus heading toward boundary
	await _wait_seconds(1.05)
	_check(comp.get_current_mascot_id() == "mascot_ocean_octopus",
		"Step 2: Octopus remains active while traveling toward territory boundary (got %s)" % comp.get_current_mascot_id())

	# Wait past boundary handoff into Leg 2 (~1.75s total = +0.70s): swapped cleanly to incoming Baby Fire Dragon!
	await _wait_seconds(0.75)
	_check(comp.get_current_mascot_id() == "mascot_fire_dragon",
		"Steps 3-5: After boundary transition, companion swaps cleanly to incoming Ember Valley Baby Fire Dragon (got %s)" % comp.get_current_mascot_id())

	# Wait for full arrival + settle into Idle (~3.2s total)
	await _wait_seconds(1.45)
	_check(comp.get_current_mascot_id() == "mascot_fire_dragon" and comp.modulate.a >= 0.99 and comp.scale.is_equal_approx(Vector2.ONE),
		"Incoming Baby Fire Dragon arrives cleanly at full opacity & scale beside Level 11")
	_check(comp.get_current_state() == &"Idle",
		"Step 6: Incoming Baby Fire Dragon activates species Idle animation upon arrival (state=%s)" % str(comp.get_current_state()))

	# 8. Cross-Kingdom Ice -> Heaven Transition Check (Level 45 Frost Valley -> Level 46 Cloud Garden)
	st["current_level_index"] = 45
	st["highest_unlocked_index"] = 45
	st["map_state"]["pending_celebration"] = {
		"level_num": 45,
		"stars": 3,
		"was_replay": false,
		"territory_completed": true,
		"next_level": 46,
		"is_finale": false,
	}
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", -1)
	await _wait_frames(4)
	_check(comp.get_current_mascot_id() == "mascot_ice_penguin", "Level 45 celebration starts as outgoing Baby Penguin")
	await _wait_seconds(3.1)
	_check(comp.get_current_mascot_id() == "mascot_heaven_bunny" and comp.get_current_state() == &"Idle",
		"Ice -> Heaven transition hands off cleanly to Angel Bunny Idle (got %s / %s)" % [comp.get_current_mascot_id(), str(comp.get_current_state())])

	# 9. Game Save & Reload Preserves Territory Companion & Global Theme Independently
	sm.call("save_atomic", gm.get("state"))
	var reloaded: Dictionary = sm.call("load_save")
	_check(int(reloaded.get("current_level_index", -1)) == 45, "Save reload preserves exact progression level index 45")
	_check(str(reloaded.get("selected_theme", "")) == "ice_frost_valley", "Save reload preserves global gameplay theme independently of map territory")

	main.queue_free()
	await _wait_frames(3)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("MAP_TERR_MASCOTS_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
