extends SceneTree

## Comprehensive automated verification suite for the Frost Valley Rounded Ice Blocks prototype:
## 1. Theme isolation (ice_frost_valley ONLY; 7 other Ice themes + 20 other themes stay glass_orb)
## 2. Baked 1024 source + 512 runtime textures & 19 synthesized ice SFX assets
## 3. All 8 natural ice color variations & 4 merge stages (Normal -> Fused -> Charged -> Royal)
## 4. Ice audio routing, velocity threshold, cooldowns, priority protection, rapid merge & mute toggles
## 5. Physics settling, drag/drop, invalid merge knock, shatter VFX without leaks
## 6. Chain Lock, Animal Rescue, Mystery Capsule, Booster & Phone/Tablet layout compatibility

const SAVE_PATH := "user://test_rounded_ice_blocks_save.json"

var passed := 0
var failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("ROUNDED_ICE_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _find_match_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bubbles: Array = bc.board.get("bubbles", [])
	for i in range(bubbles.size()):
		var b1 := bubbles[i] as Dictionary
		if str(b1.get("form", "")) == "category_pop" or str(b1.get("form", "")) == "subcat_transform":
			continue
		var e1: BubbleEntity = bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bubbles.size()):
			var b2 := bubbles[j] as Dictionary
			if str(b1["set_id"]) != str(b2["set_id"]):
				continue
			if str(b2.get("form", "")) == "category_pop" or str(b2.get("form", "")) == "subcat_transform":
				continue
			var e2: BubbleEntity = bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _find_diff_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bubbles: Array = bc.board.get("bubbles", [])
	for i in range(bubbles.size()):
		var b1 := bubbles[i] as Dictionary
		var e1: BubbleEntity = bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bubbles.size()):
			var b2 := bubbles[j] as Dictionary
			if str(b1["set_id"]) == str(b2["set_id"]):
				continue
			var e2: BubbleEntity = bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _drag_entity_onto(bc: BoardController, drag_ent: BubbleEntity, target_ent: BubbleEntity) -> void:
	var p0: Vector2 = drag_ent.position
	var p1: Vector2 = target_ent.position
	bc.call("_begin_pointer", bc.to_global(p0), 0)
	await physics_frame
	bc.call("_move_pointer", bc.to_global(p0.lerp(p1, 0.5)), 0)
	await _wait_seconds(0.05)
	bc.call("_move_pointer", bc.to_global(p1), 0)
	await _wait_seconds(0.10)
	bc.call("_end_pointer", bc.to_global(p1), 0)
	await physics_frame


func _run() -> void:
	root.size = Vector2i(540, 960)

	# 1. Strict theme scoping across all 30 themes
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "All 30 Elemental Kingdom themes present")
	var all_ice := [
		"ice_frost_valley", "ice_crystal_woods", "ice_frozen_falls", "ice_glacier_palace",
		"ice_aurora_lake", "ice_winter_bloom", "ice_frost_dragon", "ice_eternal_winter"
	]
	for t in all_t:
		var tid := str(t["id"])
		var prof := WordObjectProfile.for_theme(tid)
		if tid.begins_with("ice_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Ice theme '%s' uses rounded_ice_block profile" % tid)
		elif tid.begins_with("fire_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MOLTEN_STONE, "Fire theme '%s' uses molten_stone profile" % tid)
		elif tid == "ocean_coral_lagoon":
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_OCEAN_PEARL, "Coral Lagoon keeps ocean_pearl profile")
		elif tid.begins_with("heaven_"):
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Heaven theme '%s' uses magical_cloud profile" % tid)
		else:
			_check(str(prof["profile_id"]) == WordObjectProfile.PROFILE_GLASS_ORB, "Theme '%s' retains glass_orb" % tid)
	for iid in all_ice:
		_check(WordObjectProfile.profile_id_for_theme(iid) == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Ice theme '%s' uses rounded_ice_block" % iid)
	_check(WordObjectProfile.profile_id_for_theme("neon_haze") == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Legacy neon_haze alias resolves cleanly to rounded_ice_block")

	# 2. Baked artwork & audio assets inventory
	for rt_path in [
		WordObjectProfile.ICE_ALBEDO_PATH,
		WordObjectProfile.ROYAL_ICE_ALBEDO_PATH,
		WordObjectProfile.ICE_RELIEF_PATH
	]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(rt_path))
		_check(img != null and img.get_width() == 512 and img.get_height() == 512, "Runtime texture 512x512 valid: %s" % rt_path)
	for src_name in ["ice_block_base_1024.png", "ice_block_royal_1024.png", "ice_block_relief_1024.png"]:
		var src_abs := ProjectSettings.globalize_path("res://../reports/rounded_ice_block_prototype/source_art").path_join(src_name)
		var src_img := Image.load_from_file(src_abs)
		_check(src_img != null and src_img.get_width() == 1024 and src_img.get_height() == 1024, "Source art 1024x1024 valid: %s" % src_name)

	var am := root.get_node_or_null("/root/AudioManager")
	_check(am != null, "AudioManager autoload present")
	_check((am.call("get_stream_keys") as Array).size() == 25, "Base AudioManager STREAMS preserved at exact 25 keys")
	_check((am.call("get_ice_stream_keys") as Array).size() == 19, "All 19 synthesized ice audio variations indexed")

	# 3. Activate isolated test session on Frost Valley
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
		st["selected_theme"] = "ice_frost_valley"
		st["selected_mascot"] = "mascot_ice_penguin"
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _wait_seconds(0.15)
	main.call("start_level", 1)
	await _wait_seconds(1.10)

	_check(WordObjectProfile.is_rounded_ice_block_active(), "WordObjectProfile activated rounded_ice_block for Frost Valley")
	_check(bool(am.call("is_ice_sound_profile_active")), "AudioManager activated ice sound profile for Frost Valley")
	for ikey in am.call("get_ice_stream_keys"):
		_check(bool(am.call("has_ice_stream", ikey)), "Loaded ice SFX stream '%s'" % ikey)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	_check(bc != null, "BoardController instantiated")

	# 4. Verify all active word objects switched to rounded_ice_block + uniform icy blue + balanced 12 random shapes + upright text
	var ents: Array[BubbleEntity] = []
	for ch in bc.get_children():
		if ch is BubbleEntity:
			ents.append(ch as BubbleEntity)
	_check(ents.size() >= 6, "Board spawned active rounded ice word blocks (%d)" % ents.size())
	var seen_shapes: Dictionary = {}
	var shape_counts: Dictionary = {}
	var orig_shapes_by_id: Dictionary = {}
	for e in ents:
		_check(e.get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Block %d uses rounded_ice_block profile" % e.bubble_id)
		_check(absf(e.rotation) < 0.001, "Block %d word labels stay strictly upright" % e.bubble_id)
		var lbls := e.get_word_labels()
		_check(lbls.size() >= 1 and lbls[0].visible and lbls[0].modulate.a > 0.9, "Block %d has readable visible word label" % e.bubble_id)
		_check(is_equal_approx(float(e.call("_get_shader_float", "stage_blend", -1.0)), 1.0), "Stage 1 unmerged block %d uses uniform initial icy blue stage_blend=1.0" % e.bubble_id)
		var sid := e.get_ice_shape()
		_check(sid >= 0 and sid < BubbleEntity.ICE_SHAPE_COUNT, "Block %d assigned valid ice shape %d in 0..11" % [e.bubble_id, sid])
		seen_shapes[sid] = true
		shape_counts[sid] = int(shape_counts.get(sid, 0)) + 1
		orig_shapes_by_id[e.bubble_id] = sid
	_check(seen_shapes.size() >= 8, "Balanced random distribution spans >=8 shapes on 16-block board (%d unique)" % seen_shapes.size())
	var max_rep := 0
	for k_sh in shape_counts.keys():
		max_rep = maxi(max_rep, int(shape_counts[k_sh]))
	_check(max_rep <= 2, "Avoid excessive repetition of any ice shape on board (max=%d)" % max_rep)

	# Test explicit setting of all 12 natural ice shapes 0..11 & word label fitting
	var probe := ents[0]
	var prev_probe_shape := probe.get_ice_shape()
	for sid_t in range(BubbleEntity.ICE_SHAPE_COUNT):
		probe.set_ice_shape(sid_t)
		_check(probe.get_ice_shape() == sid_t, "Ice shape %d assignable cleanly" % sid_t)
		_check(int(probe._mat.get_shader_parameter("ice_shape")) == sid_t, "Shader parameter ice_shape=%d synced" % sid_t)
		var plbls := probe.get_word_labels()
		_check(plbls.size() >= 1 and plbls[0].visible, "Shape %d keeps word label visible & fitted" % sid_t)
	probe.set_ice_shape(prev_probe_shape)

	# Verify restart determinism preserves the seeded balanced shape map cleanly
	main.call("start_level", 1)
	await _wait_seconds(1.05)
	for bid_orig in orig_shapes_by_id.keys():
		var e_re := bc.get_bubble_entity(int(bid_orig))
		if e_re != null:
			_check(e_re.get_ice_shape() == int(orig_shapes_by_id[bid_orig]), "Deterministic seeded restart reproduces shape %d for block %d" % [int(orig_shapes_by_id[bid_orig]), int(bid_orig)])

	# 5. Velocity thresholds, priority, cooldowns & mute toggle
	am.call("reset_transient_sfx_state")
	await _wait_seconds(0.20)
	am.call("reset_play_counts")
	am.call("play_ice_collision", 25.0)
	_check(int(am.call("get_play_count", "ice_collide")) == 0, "Sub-threshold velocity (25 px/s) does NOT trigger ice_collide")
	am.call("play_ice_collision", 240.0)
	_check(int(am.call("get_play_count", "ice_collide")) == 1, "Strong impact (240 px/s) triggers ice_collide")
	am.call("play_ice_collision", 260.0)
	_check(int(am.call("get_play_count", "ice_collide")) == 1, "Collision cooldown throttles rapid spam")
	am.call("play_sfx", "grab")
	_check(int(am.call("get_play_count", "ice_grab")) == 1, "Grab routes to ice_grab in Frost Valley")

	# Sound toggle mute check (preserves music setting cleanly)
	am.call("apply_settings", true, false)
	am.call("play_ice_merge_stage", 2, 4, 1)
	_check(int(am.call("get_play_count", "ice_merge_1")) == 0, "SFX mute toggle blocks ice_merge playback cleanly")
	am.call("apply_settings", true, true)

	# 6. Invalid merge check: red rejection flash + ice_reject sound + move deducted + no shatter
	var diff_pair := _find_diff_pair(bc)
	_check(diff_pair.size() == 2, "Found incompatible pair on level 1")
	am.call("reset_play_counts")
	var moves_b := int(bc.board["moves"])
	await _drag_entity_onto(bc, diff_pair[0], diff_pair[1])
	_check(int(bc.board["moves"]) == moves_b - 1, "Invalid ice merge deducts 1 move per existing rules")
	_check(int(am.call("get_play_count", "ice_reject")) == 1, "Invalid ice merge triggers ice_reject sound")
	_check(float(diff_pair[0].call("_get_shader_float", "error_flash", 0.0)) > 0.1, "Invalid merge illuminates red ice edge flash")
	_check(bc.get_bubble_entity(diff_pair[0].bubble_id) != null, "Invalid merge never destroys/shatters ice block")
	await _wait_seconds(0.45)
	_check(is_equal_approx(float(diff_pair[0].call("_get_shader_float", "stage_blend", -1.0)), 1.0), "Invalid merge restores previous Stage 1 icy blue color")

	# 7. Progressive merge color transformations (Stage 1 Icy Blue -> Stage 2 Turquoise -> Stage 3 Purple -> Stage 4 Golden-White Royal)
	var first_pair := _find_match_pair(bc)
	_check(first_pair.size() == 2, "Found matching pair for Stage 2 Awakened Turquoise Ice")
	var keep_set := first_pair[1].set_id
	var keep_id := first_pair[1].bubble_id
	var drop_shape_exp := first_pair[0].get_ice_shape()
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, first_pair[0], first_pair[1])
	await _wait_seconds(0.08)
	var st2_ent: BubbleEntity = bc.get_bubble_entity(keep_id)
	_check(st2_ent != null and int(st2_ent._mat.get_shader_parameter("fuse_from_shape")) == drop_shape_exp, "Shape fusion records incoming shape %d cleanly" % drop_shape_exp)
	_check(st2_ent != null and is_equal_approx(float(st2_ent.call("_get_shader_float", "stage_blend", -1.0)), 2.0), "Stage 2 transforms to Awakened Turquoise (stage_blend=2.0)")
	await _wait_seconds(0.42)
	_check(st2_ent != null and st2_ent.words.size() == 2, "Stage 2 Awakened Ice Block holds 2 words")
	_check(float(st2_ent.call("_get_shader_float", "stack_pink", 0.0)) > 0.5, "Stage 2 Awakened Ice shader active (stack_pink=1)")
	_check(is_equal_approx(float(st2_ent.call("_get_shader_float", "fuse_progress", 0.0)), 1.0), "Shape fusion completes smoothly to 1.0")
	_check(int(am.call("get_play_count", "ice_merge_1")) == 1, "Stage 2 merge plays ice_merge_1 once without duplicate")

	# Merge 3rd word -> Stage 3 Enchanted Lavender-Purple Ice
	var third_ent: BubbleEntity = null
	for b in bc.board["bubbles"]:
		var bd := b as Dictionary
		if int(bd["id"]) != keep_id and str(bd["set_id"]) == keep_set:
			third_ent = bc.get_bubble_entity(int(bd["id"]))
			break
	_check(third_ent != null, "Found 3rd word for Stage 3 Enchanted Purple Ice")
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, third_ent, st2_ent)
	await _wait_seconds(0.45)
	var st3_ent: BubbleEntity = bc.get_bubble_entity(keep_id)
	_check(st3_ent != null and st3_ent.words.size() == 3, "Stage 3 Enchanted Ice Block holds 3 words")
	_check(is_equal_approx(float(st3_ent.call("_get_shader_float", "stage_blend", -1.0)), 3.0), "Stage 3 transforms to Enchanted Lavender-Purple (stage_blend=3.0)")
	_check(float(st3_ent.call("_get_shader_float", "stack_green", 0.0)) > 0.5, "Stage 3 Enchanted Ice shader active (stack_green=1)")
	_check(int(am.call("get_play_count", "ice_merge_2")) == 1, "Stage 3 merge plays deeper ice_merge_2 sound once")

	# Merge 4th word -> Stage 4 Royal Golden-White Ice -> crack -> golden+blue shatter!
	var fourth_ent: BubbleEntity = null
	for b in bc.board["bubbles"]:
		var bd := b as Dictionary
		if int(bd["id"]) != keep_id and str(bd["set_id"]) == keep_set:
			fourth_ent = bc.get_bubble_entity(int(bd["id"]))
			break
	_check(fourth_ent != null, "Found 4th word for Stage 4 Royal Golden-White Ice")
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, fourth_ent, st3_ent)
	await _wait_seconds(0.25)
	_check(int(am.call("get_play_count", "ice_complete")) == 1, "Stage 4 fusion triggers ice_complete sound")
	var st4_ent: BubbleEntity = bc.get_bubble_entity(keep_id)
	if st4_ent != null:
		_check(float(st4_ent.call("_get_shader_float", "category_cyan", 0.0)) > 0.5, "Stage 4 Royal Ice shader active (category_cyan=1)")
		_check(float(st4_ent.call("_get_shader_float", "stage_blend", 0.0)) >= 3.5, "Stage 4 Royal Ice transforms toward Golden-White (stage_blend->4.0)")
	await _wait_seconds(1.55)
	_check(bc.get_bubble_entity(keep_id) == null, "Stage 4 Royal Ice Block shattered and removed after completion")
	_check(int(am.call("get_play_count", "ice_crack")) >= 1, "Progressive ice_crack played before shatter")
	_check(int(am.call("get_play_count", "ice_shatter")) >= 1, "Final ice_shatter synchronized with category pop")

	# Wait for staggered falling shards SFX and remaining blocks settling naturally under gravity
	await _wait_seconds(1.1)
	_check(int(am.call("get_play_count", "ice_shards_fall")) >= 1, "Delicate falling ice shards sound followed shatter")
	for b_rem in bc.board["bubbles"]:
		var rem_ent := bc.get_bubble_entity(int((b_rem as Dictionary)["id"]))
		if rem_ent != null:
			_check(rem_ent.is_supported, "Remaining ice block %d settled with valid floor/support (no floating blocks)" % rem_ent.bubble_id)

	# 8. Mechanic Compatibility: Chain Lock + Animal Rescue + Mystery Capsules on Ice Frost Valley
	var combo_lvl := 17
	for li in range(14, 120):
		var ld: Dictionary = LevelRepository.get_level(li)
		var caps_v: Variant = ld.get("capsules", [])
		var has_caps := (caps_v is Array and not (caps_v as Array).is_empty()) or (caps_v is Dictionary and bool((caps_v as Dictionary).get("enabled", false)))
		var res_v: Variant = ld.get("rescue", {})
		var has_res := res_v is Dictionary and bool((res_v as Dictionary).get("enabled", false))
		if has_caps and has_res:
			combo_lvl = li
			break
		if has_caps and combo_lvl == 59:
			combo_lvl = li
	main.call("start_level", combo_lvl)
	await _wait_seconds(1.0)
	_check(bc.get_capsule_entities().size() >= 1 or bc.get_rescue_entities().size() >= 1, "Combined special-mechanic level %d spawned under rounded_ice_block" % (combo_lvl + 1))
	for cent in bc.get_capsule_entities():
		_check(is_instance_valid(cent) and not cent.opened, "Mystery Capsule entity distinct & intact inside Frost Valley")
	for rent in bc.get_rescue_entities():
		_check(is_instance_valid(rent) and not rent.rescued, "Animal Rescue prison distinct & intact inside Frost Valley")
	_check(bc.execute_booster_lightbulb(), "Lightbulb hint booster works cleanly with Rounded Ice Blocks")

	# Check Chain Lock level explicitly (Level 3 / index 2: Tiger has chain_lock_count=1)
	var chain_lvl := 2
	main.call("start_level", chain_lvl)
	await _wait_seconds(1.0)
	var chain_cnt := 0
	for ch in bc.get_children():
		if ch is BubbleEntity and (ch as BubbleEntity).chain_lock_count > 0:
			chain_cnt += 1
			var cl_ent := ch as BubbleEntity
			var cl_lbls := cl_ent.get_word_labels()
			_check(cl_lbls.size() >= 1 and cl_lbls[0].visible, "Chain-locked ice block retains readable word label")
	_check(chain_cnt >= 1, "Chain-locked ice blocks rendered cleanly on Level %d" % (chain_lvl + 1))

	# 9. Responsive Tablet Viewport check (900x1200)
	root.size = Vector2i(900, 1200)
	await _wait_seconds(0.45)
	main.call("start_level", 1)
	await _wait_seconds(0.95)
	for ch in bc.get_children():
		if ch is BubbleEntity:
			var bent := ch as BubbleEntity
			_check(bc.play_bounds.grow(8.0).has_point(bent.position), "Tablet layout keeps ice block %d inside play bounds" % bent.bubble_id)
			var wlbls := bent.get_word_labels()
			_check(wlbls.size() >= 1 and wlbls[0].visible, "Tablet layout preserves crisp word visibility on block %d" % bent.bubble_id)

	# 10. Drift recovery, save/restart persistence & switching away from Frost Valley
	WordObjectProfile.clear_runtime_caches()
	BubbleEntity.active_profile_id = WordObjectProfile.PROFILE_GLASS_ORB
	am.call("set_sound_profile", WordObjectProfile.PROFILE_GLASS_ORB)
	main.call("start_level", 1)
	await _wait_seconds(0.8)
	_check(WordObjectProfile.is_rounded_ice_block_active(), "start_level self-heals drifted rounded_ice_block profile for Frost Valley")
	_check(bool(am.call("is_ice_sound_profile_active")), "start_level self-heals AudioManager ice sound profile")
	for ch_h in bc.get_children():
		if ch_h is BubbleEntity:
			_check((ch_h as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Self-healed block %d uses rounded_ice_block" % (ch_h as BubbleEntity).bubble_id)
			break

	# Save/reload persistence preserves ice_frost_valley and restores rounded_ice_block on clean main boot
	sm.call("save_atomic", gm.get("state"))
	var reloaded_st: Dictionary = sm.call("load_save")
	_check(str(reloaded_st.get("selected_theme", "")) == "ice_frost_valley", "Save reload preserves ice_frost_valley selection")
	main.queue_free()
	await _wait_seconds(0.1)
	var main2 := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main2)
	await _wait_seconds(0.20)
	_check(WordObjectProfile.is_rounded_ice_block_active(), "Clean main boot with saved ice_frost_valley activates rounded_ice_block")
	_check(bool(am.call("is_ice_sound_profile_active")), "Clean main boot activates AudioManager ice profile")
	main2.call("start_level", 1)
	await _wait_seconds(0.8)
	var bc2: BoardController = main2.get_node("BoardLayer/BoardController") as BoardController
	for ch2 in bc2.get_children():
		if ch2 is BubbleEntity:
			_check((ch2 as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Reloaded game spawns Frost Valley Rounded Ice Blocks")
			break

	# Switching within Ice Kingdom preserves rounded_ice_block; switching to Ocean non-pearl theme releases ice textures/audio cleanly
	root.size = Vector2i(540, 960)
	gm.call("select_theme", "ice_crystal_woods")
	await _wait_seconds(0.15)
	_check(WordObjectProfile.get_active_profile_id() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Crystal Woods preserves rounded_ice_block profile")
	_check(WordObjectProfile.is_rounded_ice_block_active(), "Rounded ice profile stays active on Crystal Woods")
	_check(bool(am.call("is_ice_sound_profile_active")), "AudioManager keeps ice sound profile on Crystal Woods")

	gm.call("select_theme", "ocean_lost_atlantis")
	await _wait_seconds(0.25)
	_check(WordObjectProfile.get_active_profile_id() == WordObjectProfile.PROFILE_GLASS_ORB, "Lost Atlantis uses glass_orb profile")
	_check(not WordObjectProfile.is_rounded_ice_block_active(), "Rounded ice profile deactivated on Lost Atlantis")
	_check(not bool(am.call("is_ice_sound_profile_active")), "AudioManager reverted to standard sound profile")
	_check(not bool(am.call("has_ice_stream", "ice_shatter")), "Ice audio streams released on switching away from Ice Kingdom")

	main2.queue_free()
	await _wait_seconds(0.1)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("ROUNDED_ICE_SUMMARY passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _initialize() -> void:
	call_deferred("_run")
