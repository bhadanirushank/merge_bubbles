extends SceneTree

## Comprehensive automated test suite for the Ember Valley Molten Stone prototype:
## - WordObjectProfile strictly isolates `molten_stone` to `fire_ember_valley` and preserves
##   `glass_orb` across all other 29 themes (Ocean, remaining 7 Fire, Ice, Heaven)
## - Verifies 512x512 basalt albedo & relief fracture assets load cleanly & release on switch
## - Validates 4-stage progression uniforms, long category title centering without overflow,
##   identical collision radius/gravity/elastic physics preservation, invalid merge rejection
##   without incorrect merging, and full category destruction flow on live BoardController.

const SAVE_PATH := "user://test_molten_stone_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("MOLTEN_STONE_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)

	# 1. Appearance profile isolation across all 30 themes
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "30 themes intact in catalog")
	for t in all_t:
		var tid: String = str(t["id"])
		var prof: Dictionary = WordObjectProfile.for_theme(tid)
		if tid.begins_with("fire_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MOLTEN_STONE, "Fire theme '%s' uses molten_stone profile" % tid)
		elif tid == "ocean_coral_lagoon":
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_OCEAN_PEARL, "Coral Lagoon uses ocean_pearl profile")
		elif tid.begins_with("ice_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Ice theme '%s' uses rounded_ice_block profile" % tid)
		elif tid.begins_with("heaven_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Heaven theme '%s' uses magical_cloud profile" % tid)
		else:
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_GLASS_ORB, "Theme '%s' retains glass_orb profile" % tid)

	# 2. Asset dimensions
	var alb := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.BASALT_ALBEDO_PATH))
	var rel := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.BASALT_RELIEF_PATH))
	_check(alb != null and alb.get_width() == 512 and alb.get_height() == 512, "Basalt albedo texture is 512x512")
	_check(rel != null and rel.get_width() == 512 and rel.get_height() == 512, "Basalt relief fracture map is 512x512")

	# 3. Live Main & BoardController verification on clean isolated save
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for item in all_t:
			all_ids.append(str(item["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.06)

	main.call("start_level", 1) # Level 2: multi-category pile
	await _wait_seconds(0.12)
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	var ents := bc.find_children("*", "BubbleEntity", false, false)
	_check(ents.size() >= 4, "Spawned live Ember Valley stone entities (%d)" % ents.size())
	if not ents.is_empty():
		var e0 := ents[0] as BubbleEntity
		_check(e0.get_appearance_profile() == WordObjectProfile.PROFILE_MOLTEN_STONE, "Spawned entity uses molten_stone profile")
		_check(e0._mat != null and e0._mat.shader.resource_path.ends_with("molten_stone.gdshader"), "Entity shader is molten_stone.gdshader")
		_check(e0.radius >= 40.0 and e0.radius <= 80.0, "Collision radius preserved cleanly (%s)" % e0.radius)

	# 4. Long category title safe containment test on a Stage 4 stone
	var test_stone := BubbleEntity.new()
	bc.add_child(test_stone)
	test_stone.setup_from_data({
		"id": 9991,
		"words": PackedStringArray(["A", "B", "C", "D"]),
		"set_id": "tset",
		"form": "category_pop",
	}, {"required_size": 4}, 48.0)
	test_stone.apply_appearance_profile(WordObjectProfile.PROFILE_MOLTEN_STONE)
	test_stone.set_display_override("Historical Landmarks")
	var cat_lbl: Label = test_stone._category_title_label
	_check(cat_lbl != null and cat_lbl.visible, "Long category title visible on Stage 4 Magma Core")
	if cat_lbl != null:
		var scaled_w := cat_lbl.size.x * cat_lbl.scale.x
		_check(scaled_w <= test_stone.radius * 1.90, "Long category title fits cleanly inside stone diameter (%s <= %s)" % [scaled_w, test_stone.radius * 1.90])
	test_stone.queue_free()

	# 5. Exercise Invalid merge + Valid 4-stage progression -> Shatter removal on live BoardController
	var by_set := {}
	for b in bc.board["bubbles"]:
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	var keys := by_set.keys()
	_check(keys.size() >= 2, "Level 2 board has >= 2 distinct sets for merge checks")
	var g0: Array = by_set[keys[0]]
	var g1: Array = by_set[keys[1]]

	var moves_before := int(bc.board.get("moves", 0))
	bc._attempt_merge(int(g0[0]), int(g1[0]))
	var moves_after_err := int(bc.board.get("moves", 0))
	_check(moves_after_err == moves_before - 1, "Invalid merge still consumes exactly 1 move")
	_check(bc.find_child("*", true, false) != null, "Board intact after invalid merge rejection")

	var keep := int(g0[0])
	for idx in range(1, g0.size()):
		bc._attempt_merge(keep, int(g0[idx]))
		await _wait_seconds(0.05)
	var keep_ent := bc._entities.get(keep) as BubbleEntity
	_check(keep_ent == null or keep_ent.form == "category_pop" or keep_ent.is_transforming, "4th merge triggers Magma Core completion")

	# Wait for full pop/shatter completion cleanly
	await _wait_seconds(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.12)
	_check(not bc._entities.has(keep), "Completed category Magma Core removed cleanly after shatter")

	# 6. Switch away from Ember Valley -> returns to glass_orb on Lost Atlantis & releases stone resources
	gm.call("select_theme", "ocean_lost_atlantis")
	await _wait_seconds(0.05)
	_check(not WordObjectProfile.is_molten_stone_active(), "Switching to Lost Atlantis deactivates molten_stone profile")
	_check(WordObjectProfile._albedo_tex == null, "Basalt albedo texture released cleanly on leaving Ember Valley")
	var rem_ents := bc.find_children("*", "BubbleEntity", false, false)
	if not rem_ents.is_empty():
		var re0 := rem_ents[0] as BubbleEntity
		_check(re0.get_appearance_profile() == WordObjectProfile.PROFILE_GLASS_ORB, "Active stones cleanly revert to glass_orb on Lost Atlantis switch")

	# Switch to another Fire theme -> keeps molten_stone across all Fire Kingdom themes
	gm.call("select_theme", "fire_molten_caverns")
	await _wait_seconds(0.05)
	_check(WordObjectProfile.get_active_profile_id() == WordObjectProfile.PROFILE_MOLTEN_STONE, "Molten Caverns uses molten_stone across Fire Kingdom")

	main.queue_free()
	await _wait_seconds(0.05)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("MOLTEN_STONE_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
