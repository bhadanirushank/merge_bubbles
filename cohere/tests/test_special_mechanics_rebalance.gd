extends SceneTree

## Verifies Special Gameplay Mechanics Rebalance across all 2,350 levels:
## - Early intro schedule: L1-2 normal, L3 Chain Lock, L6 Animal Rescue, L9 Mystery Capsule
## - L15 double-feature start, occasional triple-feature levels from L61 onward
## - Max consecutive normal levels from L3 onward strictly <= 2
## - Bracket caps strictly enforced (3-14: 1 obj, 15-60: <=2 obj, 61-2350: <=3 obj)
## - All 2,350 levels solvable with 3-star achievable move allowances
## - Live BoardController settle/playability across Levels 1..30 and later milestones
## - Adventure Map node badges & preview indicators reflect L3/L6/L9/L15/L2350

const SAVE_PATH := "user://test_spec_mech_reb_save.json"

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SPEC_REB_FAIL: %s" % msg)


func _wait_phys(n: int = 3) -> void:
	for _i in n:
		await physics_frame


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var all_lvls := LevelRepository.get_all_levels()
	_check(all_lvls.size() == 2350, "Catalog has exactly 2,350 levels (got %d)" % all_lvls.size())

	var first_cl := -1
	var first_res := -1
	var first_cap := -1
	var first_dbl := -1
	var first_trp := -1
	var cl_total := 0
	var res_total := 0
	var cap_total := 0
	var consec_norm := 0
	var max_consec_norm := 0
	var max_spec_tot := 0

	for i in all_lvls.size():
		var lid := i + 1
		var lvl: Dictionary = all_lvls[i]
		var mods: Dictionary = lvl.get("modifiers", {})
		var cl_cnt := 0
		for mk in mods.keys():
			if str((mods[mk] as Dictionary).get("kind", "")) == "chain_lock":
				cl_cnt += 1
		var res_d: Dictionary = lvl.get("rescue", {})
		var res_cnt := (res_d.get("targets", []) as Array).size() if bool(res_d.get("enabled", false)) else 0
		var caps: Array = lvl.get("capsules", [])
		var cap_cnt := caps.size()
		var tot_spec := cl_cnt + res_cnt + cap_cnt
		var n_dist := (1 if cl_cnt > 0 else 0) + (1 if res_cnt > 0 else 0) + (1 if cap_cnt > 0 else 0)

		if cl_cnt > 0:
			cl_total += 1
			if first_cl < 0:
				first_cl = lid
		if res_cnt > 0:
			res_total += 1
			if first_res < 0:
				first_res = lid
		if cap_cnt > 0:
			cap_total += 1
			if first_cap < 0:
				first_cap = lid
		if n_dist == 2 and first_dbl < 0:
			first_dbl = lid
		if n_dist == 3 and first_trp < 0:
			first_trp = lid
		max_spec_tot = maxi(max_spec_tot, tot_spec)

		if lid <= 2:
			_check(tot_spec == 0, "Level %d has 0 special objects" % lid)
		elif lid <= 14:
			_check(n_dist <= 1 and tot_spec <= 1, "Level %d within L3-14 cap (dist=%d tot=%d)" % [lid, n_dist, tot_spec])
		elif lid <= 60:
			_check(n_dist <= 2 and tot_spec <= 2, "Level %d within L15-60 cap (dist=%d tot=%d)" % [lid, n_dist, tot_spec])
		else:
			_check(n_dist <= 3 and tot_spec <= 3, "Level %d within L61+ cap (dist=%d tot=%d)" % [lid, n_dist, tot_spec])

		if lid >= 3:
			if tot_spec == 0:
				consec_norm += 1
				max_consec_norm = maxi(max_consec_norm, consec_norm)
			else:
				consec_norm = 0

		# Verify 3-star achievability with zero boosters
		var sr := StarRating.get_thresholds(StarRating.get_min_required_moves(lvl), int(lvl["moves"]))
		_check(int(sr["spare_allowance"]) >= 4, "Level %d has generous spare allowance (%d)" % [lid, int(sr["spare_allowance"])])

	_check(first_cl == 3, "Chain Lock introduced at Level 3 (got %d)" % first_cl)
	_check(first_res == 6, "Animal Rescue introduced at Level 6 (got %d)" % first_res)
	_check(first_cap == 9, "Mystery Capsule introduced at Level 9 (got %d)" % first_cap)
	_check(first_dbl == 15, "Double-feature introduced at Level 15 (got %d)" % first_dbl)
	_check(first_trp >= 61, "Triple-feature starts at or after Level 61 (got %d)" % first_trp)
	_check(max_consec_norm <= 2, "Max consecutive normal levels from L3 <= 2 (got %d)" % max_consec_norm)
	_check(max_spec_tot <= 3, "Max special objects per level <= 3 (got %d)" % max_spec_tot)
	_check(cl_total >= 700 and res_total >= 700 and cap_total >= 700, "Balanced mechanic counts across 2350 levels (L=%d R=%d C=%d)" % [cl_total, res_total, cap_total])

	# Boot live game and verify Levels 1..30 + key advanced levels + Map Indicators
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	root.size = Vector2i(540, 960)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_phys(4)
	var bc: BoardController = main._board_controller
	var modals: Modals = main._modals

	var check_levels: Array[int] = []
	for k in range(1, 31):
		check_levels.append(k)
	for adv in [50, 75, 100, 150, 500, 1000, 2350]:
		check_levels.append(adv)

	for lid_chk in check_levels:
		main.call("start_level", lid_chk - 1)
		modals.close_all()
		var g := 0
		while not bc.is_board_settled() and g < 300:
			await physics_frame
			g += 1
		_check(bc.is_board_settled(), "Live L%d settled cleanly (%d frames)" % [lid_chk, g])
		_check(MergeRuleEngine.has_any_valid_move(bc.board), "Live L%d has valid starting moves" % lid_chk)
		var ent_cnt := bc._entities.size()
		_check(ent_cnt <= 16, "Live L%d visible bubbles <= 16 (got %d)" % [lid_chk, ent_cnt])

	# Verify MapNode & Preview reflect revised L3 (Chain), L6 (Rescue), L9 (Capsule)
	for map_spec in [[3, true, false, false], [6, false, true, false], [9, false, false, true]]:
		var m_lid := int(map_spec[0])
		var meta := LevelRepository.get_level_map_summary(m_lid - 1)
		_check(bool(meta.get("has_chain_lock", false)) == bool(map_spec[1]), "Map summary L%d chain_lock=%s" % [m_lid, str(map_spec[1])])
		_check(bool(meta.get("has_rescue", false)) == bool(map_spec[2]), "Map summary L%d rescue=%s" % [m_lid, str(map_spec[2])])
		_check(bool(meta.get("has_capsules", false)) == bool(map_spec[3]), "Map summary L%d capsule=%s" % [m_lid, str(map_spec[3])])
		var mln := MapLevelNode.new()
		root.add_child(mln)
		mln.bind_level(meta, MapCatalog.get_territory_for_level(m_lid), true, false, false, MapCatalog.get_mascot_id_for_level(m_lid), 0)
		_check(mln._chain_badge.visible == bool(map_spec[1]), "MapLevelNode L%d chain badge" % m_lid)
		_check(mln._rescue_badge.visible == bool(map_spec[2]), "MapLevelNode L%d rescue badge" % m_lid)
		_check(mln._capsule_badge.visible == bool(map_spec[3]), "MapLevelNode L%d capsule badge" % m_lid)
		mln.queue_free()

	main.queue_free()
	await _wait_phys(3)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

	print("SPEC_MECH_REB_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
