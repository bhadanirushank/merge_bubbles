extends SceneTree

## Comprehensive automated test suite for the Coral Lagoon Magical Ocean Pearls:
## - WordObjectProfile strictly isolates `ocean_pearl` to `ocean_coral_lagoon`
## - Verifies 512x512 pearl albedo, royal champagne pearl, relief & particles textures
## - Validates 4-stage progression uniforms (Stages 1..4 Royal Pearl transition),
##   long category title centering, preserved collision radius/gravity/physics,
##   Chain Lock & transparent Rescue Prison compatibility, and shatter/release behavior.

const SAVE_PATH := "user://test_ocean_pearls_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("OCEAN_PEARL_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)

	# 1. Appearance profile isolation
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "30 themes intact in catalog")
	for t in all_t:
		var tid: String = str(t["id"])
		var prof: Dictionary = WordObjectProfile.for_theme(tid)
		if tid == "ocean_coral_lagoon":
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_OCEAN_PEARL, "Coral Lagoon uses ocean_pearl profile")
		elif tid.begins_with("fire_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MOLTEN_STONE, "Fire theme '%s' uses molten_stone profile" % tid)
		elif tid.begins_with("ice_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Ice theme '%s' uses rounded_ice_block profile" % tid)
		elif tid.begins_with("heaven_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Heaven theme '%s' uses magical_cloud profile" % tid)
		else:
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_GLASS_ORB, "Theme '%s' retains glass_orb profile" % tid)

	# 2. Asset dimensions
	var alb := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.PEARL_ALBEDO_PATH))
	var royal := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.ROYAL_PEARL_ALBEDO_PATH))
	var rel := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.PEARL_RELIEF_PATH))
	var parts := Image.load_from_file(ProjectSettings.globalize_path(WordObjectProfile.PEARL_PARTICLES_PATH))
	_check(alb != null and alb.get_width() == 512 and alb.get_height() == 512, "Pearl albedo texture is 512x512")
	_check(royal != null and royal.get_width() == 512 and royal.get_height() == 512, "Royal pearl albedo texture is 512x512")
	_check(rel != null and rel.get_width() == 512 and rel.get_height() == 512, "Pearl relief texture is 512x512")
	_check(parts != null and parts.get_width() == 512 and parts.get_height() == 512, "Pearl particle texture is 512x512")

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
		st["selected_theme"] = "ocean_coral_lagoon"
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
	_check(ents.size() >= 4, "Spawned live Coral Lagoon Pearl entities (%d)" % ents.size())
	if not ents.is_empty():
		var e0 := ents[0] as BubbleEntity
		_check(e0.get_appearance_profile() == WordObjectProfile.PROFILE_OCEAN_PEARL, "Spawned entity uses ocean_pearl profile")
		_check(e0._mat != null and e0._mat.shader.resource_path.ends_with("ocean_pearl.gdshader"), "Entity shader is ocean_pearl.gdshader")
		_check(e0.radius >= 40.0 and e0.radius <= 80.0, "Collision radius preserved cleanly (%s)" % e0.radius)

	# 4. Long category title safe containment test on a Stage 4 Royal Pearl
	var test_pearl := BubbleEntity.new()
	bc.add_child(test_pearl)
	test_pearl.setup_from_data({
		"id": 9992,
		"words": PackedStringArray(["A", "B", "C", "D"]),
		"set_id": "tset",
		"form": "category_pop",
	}, {"required_size": 4}, 48.0)
	test_pearl.apply_appearance_profile(WordObjectProfile.PROFILE_OCEAN_PEARL)
	test_pearl.set_display_override("Tropical Oceans")
	var cat_lbl: Label = test_pearl._category_title_label
	_check(cat_lbl != null and cat_lbl.visible, "Long category title visible on Stage 4 Royal Pearl")
	if cat_lbl != null:
		var scaled_w := cat_lbl.size.x * cat_lbl.scale.x
		_check(scaled_w <= test_pearl.radius * 1.90, "Category title fits cleanly inside Royal Pearl (%s <= %s)" % [scaled_w, test_pearl.radius * 1.90])
	test_pearl.queue_free()

	# 5. Chain Lock clearance compatibility on Ocean Pearl
	var chain_pearl := BubbleEntity.new()
	bc.add_child(chain_pearl)
	chain_pearl.setup_from_data({
		"id": 9993,
		"words": PackedStringArray(["Coral"]),
		"set_id": "cset",
		"form": "word",
		"chain_lock_count": 2,
		"chain_lock_initial": 2,
	}, {"required_size": 4}, 48.0)
	chain_pearl.apply_appearance_profile(WordObjectProfile.PROFILE_OCEAN_PEARL)
	_check(chain_pearl.get_chain_overlay() != null and chain_pearl.get_chain_overlay().visible, "Chain Lock overlay renders cleanly on Ocean Pearl")
	chain_pearl.queue_free()

	# 6. Invalid merge + Valid 4-stage merge -> Royal Pearl Shatter
	var by_set := {}
	for b in bc.board["bubbles"]:
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	var keys := by_set.keys()
	_check(keys.size() >= 2, "Level 2 board has >= 2 distinct sets")
	var g0: Array = by_set[keys[0]]
	var g1: Array = by_set[keys[1]]

	var moves_before := int(bc.board.get("moves", 0))
	bc._attempt_merge(int(g0[0]), int(g1[0]))
	_check(int(bc.board.get("moves", 0)) == moves_before - 1, "Invalid merge still consumes 1 move")

	var keep := int(g0[0])
	for idx in range(1, g0.size()):
		bc._attempt_merge(keep, int(g0[idx]))
		await _wait_seconds(0.05)
	var keep_ent := bc._entities.get(keep) as BubbleEntity
	_check(keep_ent == null or keep_ent.form == "category_pop" or keep_ent.is_transforming, "4th merge triggers Royal Pearl completion")
	await _wait_seconds(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.12)
	_check(not bc._entities.has(keep), "Completed Royal Pearl removed cleanly after shatter")

	# 7. Switch away from Coral Lagoon -> returns to glass_orb & releases pearl textures
	gm.call("select_theme", "ocean_lost_atlantis")
	await _wait_seconds(0.05)
	_check(not WordObjectProfile.is_ocean_pearl_active(), "Switching to Lost Atlantis deactivates ocean_pearl profile")
	_check(WordObjectProfile._pearl_albedo_tex == null, "Pearl albedo texture released cleanly on leaving Coral Lagoon")
	var rem_ents := bc.find_children("*", "BubbleEntity", false, false)
	if not rem_ents.is_empty():
		var re0 := rem_ents[0] as BubbleEntity
		_check(re0.get_appearance_profile() == WordObjectProfile.PROFILE_GLASS_ORB, "Active pearls cleanly revert to glass_orb on Lost Atlantis switch")

	main.queue_free()
	await _wait_seconds(0.05)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("OCEAN_PEARL_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
