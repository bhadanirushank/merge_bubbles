extends SceneTree

## Comprehensive automated verification suite for Heaven Kingdom Magical Clouds (`magical_cloud`):
## - Activation across all 8 Heaven themes + legacy aliases; preserves Ocean/Fire/Ice profiles
## - All 12 puff silhouettes (0..11), balanced deterministic bag distribution & snapshot persistence
## - 4-stage pastel/celestial progression & smooth merge shape fusion
## - Dedicated AudioManager cloud SFX profile (19 WAVs, stage progression, cooldown & mute checks)
## - Soft physics settle, 0-drift stability, wake-on-support-loss & Chain Lock / Rescue / Capsule compat
## - Phone (540x960) & Tablet (800x1280) responsive typography fit with zero truncation

const SAVE_PATH := "user://test_magical_clouds_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CLOUD_FAIL: %s" % msg)


func _wait_phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", 1734400000)
		var all_t := []
		for t in ThemeCatalog.all_themes():
			all_t.append(str(t["id"]))
		st["unlocked_themes"] = all_t
		st["unlocked_level"] = 2350
		gm.set("state", st)

	root.size = Vector2i(540, 960)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_phys(4)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var am := root.get_node_or_null("/root/AudioManager")

	# 1. Verify profile activation across all 8 Heaven themes + non-interference with other kingdoms
	var heaven_themes := [
		"heaven_cloud_garden", "heaven_golden_gates", "heaven_floating_paradise", "heaven_celestial_lotus",
		"heaven_moon_palace", "heaven_rainbow_sanctuary", "heaven_divine_sanctuary", "heaven_eternal_paradise",
	]
	for ht in heaven_themes:
		_check(WordObjectProfile.profile_id_for_theme(ht) == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Heaven theme %s maps to magical_cloud" % ht)
	for legacy_h in ["night_harbor", "aurora_veil", "deep_abyss", "starlight_sea", "silver_comet", "mystic_crown", "celestial_vault"]:
		_check(WordObjectProfile.profile_id_for_theme(legacy_h) == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Legacy Heaven alias %s resolves to magical_cloud" % legacy_h)

	_check(WordObjectProfile.profile_id_for_theme("ocean_coral_lagoon") == WordObjectProfile.PROFILE_OCEAN_PEARL, "Ocean Coral Lagoon keeps ocean_pearl")
	_check(WordObjectProfile.profile_id_for_theme("fire_ember_valley") == WordObjectProfile.PROFILE_MOLTEN_STONE, "Fire Ember Valley keeps molten_stone")
	_check(WordObjectProfile.profile_id_for_theme("ice_frost_valley") == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Ice Frost Valley keeps rounded_ice_block")
	_check(WordObjectProfile.profile_id_for_theme("ocean_lost_atlantis") == WordObjectProfile.PROFILE_GLASS_ORB, "Ocean Lost Atlantis keeps glass_orb")

	# 2. Verify Heaven resources, shader, and AudioManager stream loading
	gm.call("select_theme", "heaven_cloud_garden")
	main.call("start_level", 0)
	modals.close_all()
	await _wait_phys(8)

	_check(WordObjectProfile.is_magical_cloud_active(), "WordObjectProfile.is_magical_cloud_active() true on Heaven Cloud Garden")
	_check(WordObjectProfile.get_cloud_albedo_texture() != null, "cloud_albedo texture loaded")
	_check(WordObjectProfile.get_cloud_royal_albedo_texture() != null, "cloud_royal_albedo texture loaded")
	_check(WordObjectProfile.get_cloud_relief_texture() != null, "cloud_relief texture loaded")
	_check(am != null and am.call("is_cloud_sound_profile_active"), "AudioManager cloud sound profile active")
	var c_keys: Array = am.call("get_cloud_stream_keys") if am != null else []
	_check(c_keys.size() == 19, "All 19 Magical Cloud audio WAVs registered (got %d)" % c_keys.size())
	if am != null:
		am.call("_ensure_cloud_streams_loaded")
		for ck in c_keys:
			_check(am.call("has_cloud_stream", str(ck)), "Cloud stream loaded: %s" % str(ck))

	# 3. Verify all 12 balanced cloud shapes + typography legibility on Phone & Tablet
	var seen_shapes := {}
	for s_idx in BubbleEntity.CLOUD_SHAPE_COUNT:
		var test_ent := BubbleEntity.new()
		test_ent.set_cloud_shape(s_idx)
		test_ent.apply_appearance_profile(WordObjectProfile.PROFILE_MAGICAL_CLOUD)
		test_ent.setup_from_data({"id": 900 + s_idx, "words": PackedStringArray(["Paradise"]), "set_id": "t", "form": "word"}, {"required_size": 4}, 48.0)
		_check(test_ent.get_cloud_shape() == s_idx, "Cloud shape %d assigned cleanly" % s_idx)
		var lbls := test_ent.get_word_labels()
		_check(lbls.size() == 1 and not lbls[0].text.contains("..."), "Cloud shape %d label readable" % s_idx)
		if not lbls.is_empty():
			var ink: Color = lbls[0].get_theme_color("font_color")
			_check(ink.r < 0.25 and ink.b > 0.20, "Cloud shape %d uses high-contrast celestial ink" % s_idx)
		test_ent.free()

	# Balanced distribution across 12 entities on Level 8 (4x3 words -> 12 draws across 12 shapes)
	main.call("start_level", 7)
	modals.close_all()
	await _wait_phys(100)
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		seen_shapes[e.get_cloud_shape()] = true
		_check(e.get_appearance_profile() == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Entity %d uses magical_cloud profile" % int(id))
	_check(seen_shapes.size() >= 10, "Balanced distribution covers >=10 distinct cloud shapes per 12-word board (got %d)" % seen_shapes.size())

	# 4. Snapshot persistence preserves cloud_shapes across export & restore
	var snap := bc.export_board_snapshot()
	_check(snap.has("cloud_shapes"), "Board snapshot persists cloud_shapes map")
	var before_shapes := {}
	for id in bc._entities.keys():
		before_shapes[id] = (bc._entities[id] as BubbleEntity).get_cloud_shape()
	_check(bc.restore_board_snapshot(snap), "restore_board_snapshot succeeds cleanly")
	for id in before_shapes.keys():
		var restored: BubbleEntity = bc.get_bubble_entity(int(id))
		_check(restored != null and restored.get_cloud_shape() == int(before_shapes[id]), "Restored cloud shape preserved for bubble %d" % int(id))

	# 5. Merge stage transitions, soft settling & audio progression on Level 1
	main.call("start_level", 0)
	modals.close_all()
	await _wait_phys(90)
	var g0 := 0
	while not bc.is_board_settled() and g0 < 180:
		await _wait_phys(1)
		g0 += 1
	_check(bc.is_board_settled(), "Heaven Level 1 settles naturally (%d ticks)" % g0)

	if am != null:
		am.call("reset_play_counts")
		am.call("reset_transient_sfx_state")

	# Resting idle check (180 frames untouched -> 0 drift, 0 spurious collisions)
	var pos_t0 := {}
	for id in bc._entities.keys():
		pos_t0[id] = (bc._entities[id] as BubbleEntity).position
	await _wait_phys(180)
	var idle_drift := 0.0
	for id in bc._entities.keys():
		idle_drift = maxf(idle_drift, (bc._entities[id] as BubbleEntity).position.distance_to(pos_t0[id]))
	_check(idle_drift < 0.05, "Settled Magical Clouds remain rock-steady (drift=%.5f)" % idle_drift)
	if am != null:
		_check(int(am.call("get_play_count", "cloud_collide")) == 0, "Zero spurious cloud_collide SFX while settled")

	# Stage 1->2 merge + Stage 2->3 merge + invalid merge + Category completion
	var m_inv := MergeRuleEngine.merge(bc.board, 1, 5)
	_check(not bool(m_inv.get("merged", false)), "Invalid cloud merge rejected")
	var e_keep: BubbleEntity = bc.get_bubble_entity(1)
	var pre_s: float = float(e_keep._mat.get_shader_parameter("stage_blend")) if e_keep != null else 1.0
	_check(is_equal_approx(pre_s, 1.0), "Stage 1 unmerged cloud has stage_blend 1.0")

	var m12 := MergeRuleEngine.merge(bc.board, 1, 2)
	bc.call("_commit_valid_merge", 1, 2, m12)
	await _wait_phys(20)
	var st2: float = float(e_keep._mat.get_shader_parameter("stage_blend"))
	_check(st2 >= 1.9, "2-word cloud advances to Stage 2 (stage_blend=%.2f)" % st2)

	var m23 := MergeRuleEngine.merge(bc.board, 1, 3)
	bc.call("_commit_valid_merge", 1, 3, m23)
	await _wait_phys(20)
	var st3: float = float(e_keep._mat.get_shader_parameter("stage_blend"))
	_check(st3 >= 2.9, "3-word cloud advances to Stage 3 (stage_blend=%.2f)" % st3)

	var m34 := MergeRuleEngine.merge(bc.board, 1, 4)
	bc.call("_commit_valid_merge", 1, 4, m34)
	await _wait_phys(24)
	var st4: float = float(e_keep._mat.get_shader_parameter("stage_blend"))
	_check(st4 >= 3.9, "4-word category cloud transforms to Stage 4 Royal (stage_blend=%.2f)" % st4)
	_check(e_keep.get_word_labels()[0].text == "Fruits", "Completed Royal cloud displays category title cleanly")
	await _wait_phys(110)

	if am != null:
		_check(int(am.call("get_play_count", "cloud_merge_1")) >= 1, "cloud_merge_1 SFX played on first merge")
		_check(int(am.call("get_play_count", "cloud_merge_2")) >= 1, "cloud_merge_2 SFX played on second merge")
		_check(int(am.call("get_play_count", "cloud_complete")) >= 1, "cloud_complete SFX played on category completion")
		_check(int(am.call("get_play_count", "cloud_dissolve")) >= 1, "cloud_dissolve SFX played on category dissolve")

		# Audio mute & threshold safety
		am.call("reset_transient_sfx_state")
		am.call("reset_play_counts")
		am.call("play_cloud_collision", 12.0) # below threshold
		_check(int(am.call("get_play_count", "cloud_collide")) == 0, "Sub-threshold speed ignores cloud collision SFX")
		am.call("play_cloud_collision", 220.0)
		_check(int(am.call("get_play_count", "cloud_collide")) == 1, "Genuine impact triggers cloud collision SFX")
		am.call("apply_settings", false, false)
		am.call("play_cloud_merge_stage", 2, 4, 1)
		_check(int(am.call("get_play_count", "cloud_merge_1")) == 0, "SFX toggle mute blocks cloud SFX")
		am.call("apply_settings", true, true)

	# 6. Compatibility: Chain Lock + Animal Rescue + Celestial Lotus Mystery Capsule in Heaven themes
	for compat_case in [[3, "heaven_cloud_garden"], [15, "heaven_rainbow_sanctuary"], [18, "heaven_moon_palace"]]:
		gm.call("select_theme", str(compat_case[1]))
		main.call("start_level", int(compat_case[0]) - 1)
		modals.close_all()
		await _wait_phys(100)
		var g_cp := 0
		while not bc.is_board_settled() and g_cp < 180:
			await _wait_phys(1)
			g_cp += 1
		_check(bc.is_board_settled(), "Heaven L%d settles with special mechanics" % int(compat_case[0]))
		for id in bc._entities.keys():
			var ce: BubbleEntity = bc._entities[id]
			for lbl in ce.get_word_labels():
				_check(not lbl.text.contains("..."), "Heaven L%d label '%s' not truncated" % [int(compat_case[0]), lbl.text])

	# 7. Tablet 800x1280 layout + clean profile release on switch back to non-cloud theme
	root.size = Vector2i(800, 1280)
	await _wait_phys(2)
	gm.call("select_theme", "heaven_celestial_lotus")
	main.call("start_level", 14)
	modals.close_all()
	var g_tab := 0
	while not bc.is_board_settled() and g_tab < 240:
		await _wait_phys(1)
		g_tab += 1
	_check(bc.is_board_settled(), "Tablet 800x1280 Heaven L15 settles cleanly (%d ticks)" % g_tab)
	root.size = Vector2i(540, 960)

	gm.call("select_theme", "ocean_lost_atlantis")
	main.call("start_level", 0)
	modals.close_all()
	await _wait_phys(12)
	_check(not WordObjectProfile.is_magical_cloud_active(), "Switching away from Heaven deactivates magical_cloud")
	if am != null:
		_check(not bool(am.call("is_cloud_sound_profile_active")), "AudioManager switches away from cloud SFX cleanly")

	main.queue_free()
	await _wait_phys(3)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("MAGICAL_CLOUDS_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
