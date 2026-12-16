extends SceneTree

## Exhaustive verification across ALL 30 Elemental Kingdom themes, multiple levels,
## restart persistence, theme switching, merge stages, final completion SFX/VFX,
## and direct BoardController sync guard.

const SAVE_PATH := "user://test_kingdom_appearances_all_save.json"

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: ", msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	await process_frame


func _make_full_state(selected_theme: String) -> Dictionary:
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	var all_ids := []
	for item in ThemeCatalog.all_themes():
		all_ids.append(str(item["id"]))
	st["unlocked_themes"] = all_ids
	st["selected_theme"] = selected_theme
	st["coins"] = 2500
	st["current_level_index"] = 7
	return st


func _find_complete_set(bc: BoardController) -> Array:
	var by_set := {}
	for b in bc.board.get("bubbles", []):
		if str(b.get("form", "word")) == "capsule" or str(b.get("form", "word")) == "category_pop":
			continue
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	for k in by_set.keys():
		var arr: Array = by_set[k]
		if arr.size() >= 4:
			return arr
	return []


func _run() -> void:
	root.size = Vector2i(540, 960)
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var am := root.get_node_or_null("/root/AudioManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)

	# 1. All 30 canonical themes + legacy aliases resolve cleanly
	var fire_themes: Array[String] = []
	var ice_themes: Array[String] = []
	var heaven_themes: Array[String] = []
	var ocean_orb_themes: Array[String] = []
	for item in ThemeCatalog.all_themes():
		var tid := str(item["id"])
		var pid := WordObjectProfile.profile_id_for_theme(tid)
		if tid.begins_with("fire_"):
			fire_themes.append(tid)
			_check(pid == WordObjectProfile.PROFILE_MOLTEN_STONE, "Catalog mapping: %s -> molten_stone" % tid)
		elif tid.begins_with("ice_"):
			ice_themes.append(tid)
			_check(pid == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Catalog mapping: %s -> rounded_ice_block" % tid)
		elif tid.begins_with("heaven_"):
			heaven_themes.append(tid)
			_check(pid == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Catalog mapping: %s -> magical_cloud" % tid)
		elif tid == "ocean_coral_lagoon":
			_check(pid == WordObjectProfile.PROFILE_OCEAN_PEARL, "Catalog mapping: ocean_coral_lagoon -> ocean_pearl")
		else:
			ocean_orb_themes.append(tid)
			_check(pid == WordObjectProfile.PROFILE_GLASS_ORB, "Catalog mapping: %s -> glass_orb" % tid)

	_check(fire_themes.size() == 8, "Verified all 8 Fire themes")
	_check(ice_themes.size() == 8, "Verified all 8 Ice themes")
	_check(heaven_themes.size() == 8, "Verified all 8 Heaven themes")
	_check(ocean_orb_themes.size() == 5, "Verified 5 remaining Ocean orb themes")

	for legacy_fire in ["foggy_forest", "moonlit_bay", "solar_flare", "velvet_dusk", "summer_drift", "pink_cosmos", "crimson_pulse", "astral_horizon"]:
		_check(WordObjectProfile.profile_id_for_theme(legacy_fire) == WordObjectProfile.PROFILE_MOLTEN_STONE, "Legacy Fire alias '%s' resolves to molten_stone" % legacy_fire)
	for legacy_ice in ["neon_haze", "crystal_reef", "jade_glow", "amber_nebula", "cobalt_prism", "glacial_arc", "zenith_bloom"]:
		_check(WordObjectProfile.profile_id_for_theme(legacy_ice) == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Legacy Ice alias '%s' resolves to rounded_ice_block" % legacy_ice)

	# 2. Live gameplay tests across ALL 8 Fire themes and multiple levels
	if gm != null:
		gm.set("state", _make_full_state("fire_ember_valley"))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.10)
	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	var fire_levels := [1, 7]
	for ftid in fire_themes:
		gm.call("select_theme", ftid)
		modals.close_all()
		await _wait_seconds(0.05)
		for lvl_idx in fire_levels:
			main.call("start_level", lvl_idx)
			modals.close_all()
			await _wait_seconds(0.15)
			_check(WordObjectProfile.is_molten_stone_active(), "%s L%d keeps molten_stone active" % [ftid, lvl_idx + 1])
			_check(am != null and bool(am.call("is_stone_sound_profile_active")), "%s L%d keeps stone audio profile active" % [ftid, lvl_idx + 1])
			_check(is_equal_approx(BubbleEntity.active_ember_boost, 1.0), "%s keeps uniform fire active_ember_boost=1.0" % ftid)
			var f_ents := bc.find_children("*", "BubbleEntity", false, false)
			_check(f_ents.size() >= 6, "%s L%d spawned entities (%d)" % [ftid, lvl_idx + 1, f_ents.size()])
			for fe in f_ents:
				var bent := fe as BubbleEntity
				_check(bent.get_appearance_profile() == WordObjectProfile.PROFILE_MOLTEN_STONE, "%s L%d entity %d has molten_stone profile" % [ftid, lvl_idx + 1, bent.bubble_id])
				_check(bent._mat != null and bent._mat.shader.resource_path.ends_with("molten_stone.gdshader"), "%s L%d entity %d uses molten_stone.gdshader" % [ftid, lvl_idx + 1, bent.bubble_id])

	# Merge stages & final category shatter on non-prototype Fire themes (fire_molten_caverns & fire_dragon_summit)
	for ft_merge in ["fire_molten_caverns", "fire_dragon_summit"]:
		gm.call("select_theme", ft_merge)
		main.call("start_level", 7)
		modals.close_all()
		await _wait_seconds(0.25)
		var g_fire := _find_complete_set(bc)
		_check(g_fire.size() >= 4, "%s L8 has mergeable 4-word set" % ft_merge)
		if g_fire.size() >= 4:
			var keep_f := int(g_fire[0])
			am.call("reset_transient_sfx_state")
			am.call("reset_play_counts")
			bc._attempt_merge(keep_f, int(g_fire[1]))
			await _wait_seconds(0.18)
			_check(int(am.call("get_play_count", "stone_merge_1")) >= 1, "%s stage 2 merge plays stone_merge_1" % ft_merge)
			bc._attempt_merge(keep_f, int(g_fire[2]))
			await _wait_seconds(0.18)
			_check(int(am.call("get_play_count", "stone_merge_2")) >= 1, "%s stage 3 merge plays stone_merge_2" % ft_merge)
			bc._attempt_merge(keep_f, int(g_fire[3]))
			await _wait_seconds(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.15)
			_check(int(am.call("get_play_count", "stone_shatter")) >= 1, "%s completion plays stone_shatter" % ft_merge)
			_check(not bc._entities.has(keep_f), "%s completed stone removed cleanly" % ft_merge)

	# 3. Live gameplay tests across ALL 8 Ice themes and multiple levels
	var ice_levels := [1, 7]
	for itid in ice_themes:
		gm.call("select_theme", itid)
		modals.close_all()
		await _wait_seconds(0.05)
		for lvl_idx in ice_levels:
			main.call("start_level", lvl_idx)
			modals.close_all()
			await _wait_seconds(0.15)
			_check(WordObjectProfile.is_rounded_ice_block_active(), "%s L%d keeps rounded_ice_block active" % [itid, lvl_idx + 1])
			_check(am != null and bool(am.call("is_ice_sound_profile_active")), "%s L%d keeps ice audio profile active" % [itid, lvl_idx + 1])
			_check(is_equal_approx(BubbleEntity.active_ember_boost, 0.0), "%s resets active_ember_boost=0.0" % itid)
			var i_ents := bc.find_children("*", "BubbleEntity", false, false)
			_check(i_ents.size() >= 6, "%s L%d spawned entities (%d)" % [itid, lvl_idx + 1, i_ents.size()])
			for ie in i_ents:
				var ibent := ie as BubbleEntity
				_check(ibent.get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "%s L%d entity %d has rounded_ice_block profile" % [itid, lvl_idx + 1, ibent.bubble_id])
				_check(ibent.get_ice_shape() >= 0 and ibent.get_ice_shape() < BubbleEntity.ICE_SHAPE_COUNT, "%s L%d block %d has valid ice shape" % [itid, lvl_idx + 1, ibent.bubble_id])
				_check(ibent._mat != null and ibent._mat.shader.resource_path.ends_with("rounded_ice_block.gdshader"), "%s L%d entity %d uses rounded_ice_block.gdshader" % [itid, lvl_idx + 1, ibent.bubble_id])

	# Progressive Ice merge colors (1->2->3->4) + shatter audio on non-prototype Ice themes
	for it_merge in ["ice_crystal_woods", "ice_glacier_palace"]:
		gm.call("select_theme", it_merge)
		main.call("start_level", 7)
		modals.close_all()
		await _wait_seconds(0.25)
		var g_ice := _find_complete_set(bc)
		_check(g_ice.size() >= 4, "%s L8 has mergeable 4-word set" % it_merge)
		if g_ice.size() >= 4:
			var keep_i := int(g_ice[0])
			var ke := bc.get_bubble_entity(keep_i)
			_check(ke != null and is_equal_approx(float(ke.call("_get_shader_float", "stage_blend", -1.0)), 1.0), "%s initial block is stage 1 icy blue" % it_merge)
			am.call("reset_transient_sfx_state")
			am.call("reset_play_counts")
			bc._attempt_merge(keep_i, int(g_ice[1]))
			await _wait_seconds(0.25)
			_check(ke != null and absf(float(ke.call("_get_shader_float", "stage_blend", 0.0)) - 2.0) < 0.35, "%s 2-word merge progresses to turquoise (~2.0)" % it_merge)
			_check(int(am.call("get_play_count", "ice_merge_1")) >= 1, "%s stage 2 merge plays ice_merge_1" % it_merge)
			bc._attempt_merge(keep_i, int(g_ice[2]))
			await _wait_seconds(0.25)
			_check(ke != null and absf(float(ke.call("_get_shader_float", "stage_blend", 0.0)) - 3.0) < 0.35, "%s 3-word merge progresses to lavender (~3.0)" % it_merge)
			_check(int(am.call("get_play_count", "ice_merge_2")) >= 1, "%s stage 3 merge plays ice_merge_2" % it_merge)
			bc._attempt_merge(keep_i, int(g_ice[3]))
			await _wait_seconds(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.15)
			_check(int(am.call("get_play_count", "ice_shatter")) >= 1, "%s completion plays ice_shatter" % it_merge)
			_check(not bc._entities.has(keep_i), "%s completed ice block shattered cleanly" % it_merge)

	# 4. Ocean & Heaven preservation checks
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("start_level", 1)
	modals.close_all()
	await _wait_seconds(0.15)
	_check(WordObjectProfile.is_ocean_pearl_active(), "Ocean Coral Lagoon preserved ocean_pearl")
	for oc_e in bc.find_children("*", "BubbleEntity", false, false):
		_check((oc_e as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_OCEAN_PEARL, "Coral Lagoon entity uses ocean_pearl")
		break

	gm.call("select_theme", "ocean_lost_atlantis")
	main.call("start_level", 1)
	modals.close_all()
	await _wait_seconds(0.15)
	_check(WordObjectProfile.get_active_profile_id() == WordObjectProfile.PROFILE_GLASS_ORB, "Ocean Lost Atlantis preserved glass_orb")
	for oa_e in bc.find_children("*", "BubbleEntity", false, false):
		_check((oa_e as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_GLASS_ORB, "Lost Atlantis entity uses glass_orb")
		break

	gm.call("select_theme", "heaven_moon_palace")
	main.call("start_level", 1)
	modals.close_all()
	await _wait_seconds(0.15)
	_check(WordObjectProfile.is_magical_cloud_active(), "Heaven Moon Palace preserved magical_cloud")
	_check(bool(am.call("is_cloud_sound_profile_active")), "Heaven preserves cloud audio profile")
	for hv_e in bc.find_children("*", "BubbleEntity", false, false):
		_check((hv_e as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_MAGICAL_CLOUD, "Heaven entity uses magical_cloud")
		break

	# 5. Direct BoardController.start_level() sync guard test
	gm.call("select_theme", "fire_phoenix_temple")
	modals.close_all()
	BubbleEntity.active_profile_id = WordObjectProfile.PROFILE_GLASS_ORB
	WordObjectProfile.clear_runtime_caches()
	am.call("set_sound_profile", WordObjectProfile.PROFILE_GLASS_ORB)
	bc.start_level(7)
	await _wait_seconds(0.12)
	_check(WordObjectProfile.is_molten_stone_active(), "Direct BoardController.start_level self-heals molten_stone for Phoenix Temple")
	_check(bool(am.call("is_stone_sound_profile_active")), "Direct BoardController.start_level self-heals stone audio")
	for dp_e in bc.find_children("*", "BubbleEntity", false, false):
		_check((dp_e as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_MOLTEN_STONE, "Direct start spawns molten_stone entity")
		break

	# 6. Restart persistence check for Fire (Obsidian Fortress) and Ice (Glacier Palace)
	gm.call("select_theme", "fire_obsidian_fortress")
	sm.call("save_atomic", gm.get("state"))
	main.queue_free()
	await _wait_seconds(0.10)

	WordObjectProfile.clear_runtime_caches()
	gm.set("state", sm.call("load_save"))
	gm.call("emit_all")
	var main_fire_re := packed.instantiate()
	root.add_child(main_fire_re)
	await _wait_seconds(0.15)
	main_fire_re.call("start_level", 7)
	(main_fire_re.get_node("UILayer/Modals") as Modals).close_all()
	await _wait_seconds(0.15)
	_check(str(gm.call("get_selected_theme")) == "fire_obsidian_fortress", "Restart persisted fire_obsidian_fortress")
	_check(WordObjectProfile.is_molten_stone_active(), "Restart restored molten_stone active")
	_check(bool(am.call("is_stone_sound_profile_active")), "Restart restored stone audio active")
	var bc_fre := main_fire_re.get_node("BoardLayer/BoardController") as BoardController
	for fre in bc_fre.find_children("*", "BubbleEntity", false, false):
		_check((fre as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_MOLTEN_STONE, "Restart spawned molten_stone objects")
		break

	gm.call("select_theme", "ice_glacier_palace")
	sm.call("save_atomic", gm.get("state"))
	main_fire_re.queue_free()
	await _wait_seconds(0.10)

	WordObjectProfile.clear_runtime_caches()
	gm.set("state", sm.call("load_save"))
	gm.call("emit_all")
	var main_ice_re := packed.instantiate()
	root.add_child(main_ice_re)
	await _wait_seconds(0.15)
	main_ice_re.call("start_level", 9)
	(main_ice_re.get_node("UILayer/Modals") as Modals).close_all()
	await _wait_seconds(0.15)
	_check(str(gm.call("get_selected_theme")) == "ice_glacier_palace", "Restart persisted ice_glacier_palace")
	_check(WordObjectProfile.is_rounded_ice_block_active(), "Restart restored rounded_ice_block active")
	_check(bool(am.call("is_ice_sound_profile_active")), "Restart restored ice audio active")
	var bc_ire := main_ice_re.get_node("BoardLayer/BoardController") as BoardController
	for ire in bc_ire.find_children("*", "BubbleEntity", false, false):
		_check((ire as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "Restart spawned rounded_ice_block objects")
		break

	# Level-to-level transition preservation
	main_ice_re.call("start_level", 14)
	await _wait_seconds(0.12)
	_check(WordObjectProfile.is_rounded_ice_block_active(), "Level change L10->L15 preserves rounded_ice_block")
	for l15_e in bc_ire.find_children("*", "BubbleEntity", false, false):
		_check((l15_e as BubbleEntity).get_appearance_profile() == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK, "L15 entities retain rounded_ice_block")
		break

	main_ice_re.queue_free()
	await _wait_seconds(0.08)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("KINGDOM_APPEARANCES_ALL_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _initialize() -> void:
	call_deferred("_run")
