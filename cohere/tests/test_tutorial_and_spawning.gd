extends SceneTree

## Regression tests for Interactive Tutorial, Smart Suggestions, Visual Proxy Isolation,
## Focus Dimming, Level 1 vs Level 2 Behavior, and Top-Entry Wave Physics & Settling.

const SAVE_PATH := "user://test_tut_phys_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("TUT_PHYS_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	var n := maxi(1, int(ceil(secs * 60.0)))
	for _i in n:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", int(Time.get_unix_time_from_system())))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.1)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var hud: GameHUD = main.get_node("UILayer/GameHUD") as GameHUD
	var tc: TutorialController = main.get_node("UILayer/TutorialController") as TutorialController
	var bg_dim: ColorRect = main.get_node("BackgroundDimLayer/TutorialDimRect") as ColorRect
	var am := root.get_node_or_null("/root/AudioManager")

	_check(bc != null and hud != null and tc != null and bg_dim != null, "Required game & tutorial nodes exist")

	# 1. Start Level 1: verify initial wave spawns ABOVE visible board and falls under gravity
	main.call("start_level", 0)
	await physics_frame
	var saw_above_top := false
	for id in bc._entities.keys():
		var ent: BubbleEntity = bc._entities[id]
		if ent.position.y < 0.0:
			saw_above_top = true
	_check(saw_above_top, "Initial Wave 0 bubbles must spawn above y = 0 behind HUD")
	_check(not bc.is_board_settled(), "Board must report unsettled right after spawn")
	_check(not tc.is_demonstration_visible(), "Tutorial hand must NOT appear while initial bubbles are falling")
	_check(bg_dim.color.a < 0.05, "Focus dim must wait until initial bubbles finish falling")

	var guard := 0
	while not bc.is_board_settled() and guard < 240:
		await physics_frame
		guard += 1
	_check(bc.is_board_settled(), "Level 1 initial wave settles cleanly within 4s (%d frames)" % guard)

	# All settled bubbles strictly within playable bounds, tangent-kissing (no ugly heavy overlap), and Wave 0 clustered centrally
	var ids_l1 := bc._entities.keys()
	var min_x_l1 := 99999.0
	var max_x_l1 := -99999.0
	for i in ids_l1.size():
		var ent: BubbleEntity = bc._entities[ids_l1[i]]
		min_x_l1 = minf(min_x_l1, ent.position.x)
		max_x_l1 = maxf(max_x_l1, ent.position.x)
		_check(bc.play_bounds.grow(8.0).has_point(ent.position), "Settled bubble %d stays inside play_bounds" % ent.bubble_id)
		_check(ent.position.y + ent.radius <= bc.play_bounds.end.y + 4.0, "Bubble does not fall behind bottom dock")
		for j in range(i + 1, ids_l1.size()):
			var ob: BubbleEntity = bc._entities[ids_l1[j]]
			var d_sep := ent.position.distance_to(ob.position)
			var req_sep := (ent.radius + ob.radius) * 0.96
			_check(d_sep >= req_sep, "Settled pair (%d,%d) overlap %.1f < %.1f" % [ent.bubble_id, ob.bubble_id, d_sep, req_sep])
	_check((max_x_l1 - min_x_l1) <= bc.play_bounds.size.x * 0.72, "Level 1 4-bubble initial cluster stays cohesive (span=%.1f)" % (max_x_l1 - min_x_l1))

	# 2. Verify Stage 0 Focus Dim + Two-Line Banner + Non-Blocking Filters
	_check(tc.get_hand_node() != null and tc.get_hand_node().mouse_filter == Control.MOUSE_FILTER_IGNORE, "TutorialHand must ignore mouse/touch input")
	_check(bg_dim.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Dim scrim must ignore mouse/touch input")
	await _wait_seconds(AnimationConfig.TUT_L1_FIRST_DELAY + 0.28)
	_check(bg_dim.color.a > 0.4, "Focus dim must activate in Stage 0 (alpha=%.2f)" % bg_dim.color.a)

	# Snapshot authoritative gameplay state BEFORE waiting through full suggestion animation cycle
	var moves_before := int(bc.board["moves"])
	var streak_before := int(bc.board["streak"])
	var cleared_before := int(bc.board["cleared"])
	var count_before := (bc.board["bubbles"] as Array).size()
	var coins_before := int(gm.call("get_coins")) if gm != null else 0
	var ent_count_before := bc._entities.size()
	var origin_map := {}
	for id in bc._entities.keys():
		origin_map[id] = (bc._entities[id] as BubbleEntity).position
	if am != null:
		am.call("reset_play_counts")

	# Wait for demonstration hand & ghost proxy to become visible and traverse source -> target
	var saw_hand := false
	var saw_ghost := false
	var min_ghost_x := 99999.0
	var max_ghost_x := -99999.0
	for _f in range(95):
		await physics_frame
		if tc.is_demonstration_visible():
			saw_hand = true
		var g: BubbleEntity = tc.get_ghost_bubble()
		if g != null and g.visible:
			saw_ghost = true
			min_ghost_x = minf(min_ghost_x, g.position.x)
			max_ghost_x = maxf(max_ghost_x, g.position.x)
	_check(saw_hand, "TutorialHand becomes visible after settle")
	_check(saw_ghost, "Visual GhostBubble proxy travels alongside TutorialHand")
	_check(max_ghost_x - min_ghost_x > 15.0, "GhostBubble glides across board during drag demonstration")
	_check(tc.get_ghost_bubble().is_visual_proxy, "GhostBubble marked visual-only proxy")
	_check(not bc._entities.values().has(tc.get_ghost_bubble()), "GhostBubble must never enter BoardController._entities")

	# Verify NO gameplay state mutation or merge SFX happened during suggestion loop
	_check(int(bc.board["moves"]) == moves_before, "Tutorial suggestion must not consume moves")
	_check(int(bc.board["streak"]) == streak_before, "Tutorial suggestion must not change streak")
	_check(int(bc.board["cleared"]) == cleared_before, "Tutorial suggestion must not clear categories")
	_check((bc.board["bubbles"] as Array).size() == count_before, "Tutorial suggestion must not merge/remove bubbles")
	_check(bc._entities.size() == ent_count_before, "No duplicate gameplay BubbleEntity created")
	if gm != null:
		_check(int(gm.call("get_coins")) == coins_before, "Tutorial suggestion must not add coins")
	if am != null:
		_check(int(am.call("get_play_count", "merge")) == 0, "Tutorial suggestion must not play real merge audio")
	for id in origin_map.keys():
		var e: BubbleEntity = bc._entities.get(id)
		_check(e != null and e.position.distance_to(origin_map[id]) < 0.2, "Real bubbles remain stationary during demonstration")

	# 3. Verify player drag immediately cancels active suggestion; incorrect merge preserves step & returns cleanly
	await _wait_seconds(AnimationConfig.TUT_LOOP_DELAY_L1 + 0.15)
	var b0: BubbleEntity = bc._entities[bc._entities.keys()[0]]
	bc.call("_begin_pointer", bc.to_global(b0.position), 0)
	await physics_frame
	_check(not tc.is_demonstration_visible(), "Real player drag must immediately hide tutorial hand")
	_check(tc.state == TutorialController.State.PLAYER_INTERACTING, "TutorialController enters PLAYER_INTERACTING")
	bc.call("_end_pointer", bc.to_global(b0.position), 0)
	await _wait_seconds(0.2)

	# 4. Complete 1st category on Level 1 -> triggers Wave 1 pouring from top & transitions to Stage 1
	for _m in range(3):
		var pair: Dictionary = bc.select_best_tutorial_pair()
		_check(not pair.is_empty(), "Valid matching pair exists for Level 1 category completion")
		if pair.is_empty():
			break
		var sa: BubbleEntity = bc.get_bubble_entity(int(pair["source_id"]))
		var sb: BubbleEntity = bc.get_bubble_entity(int(pair["target_id"]))
		bc.call("_begin_pointer", bc.to_global(sa.position), 0)
		bc.call("_move_pointer", bc.to_global(sb.position), 0)
		await _wait_seconds(0.14)
		bc.call("_end_pointer", bc.to_global(sb.position), 0)
		await _wait_seconds(0.10)

	# Wait for category pop + Stage 1 transition on Level 1 (2 categories, 8 words -> 4 remaining)
	await _wait_seconds(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.25)
	_check(int(bc.board.get("displayed_pops", 0)) == 1, "First Level 1 category popped cleanly (displayed_pops=1)")
	_check(bc._entities.size() >= 4, "Remaining category bubbles stay cleanly on board after pop 1")

	# Wait for Level 1 Stage 1 settle & transition
	var g2 := 0
	while not bc.is_board_settled() and g2 < 280:
		await physics_frame
		g2 += 1
	_check(bc.is_board_settled(), "Level 1 remaining bubbles settle smoothly without oscillation (%d frames)" % g2)
	await _wait_seconds(0.4)
	_check(bg_dim.color.a < 0.05, "Focus dimming smoothly lifted after Stage 0 category pop (alpha=%.3f)" % bg_dim.color.a)

	var heading_lbl: Label = hud.find_child("TutorialHeading", true, false) as Label
	_check(heading_lbl != null and heading_lbl.text == "Keep merging", "Banner updates to Stage 1 heading 'Keep merging'")

	# 4b. Multi-wave spawn check: pop 1st category on a multi-wave level -> Wave 1 pours from top behind HUD
	var wave_idx := -1
	for idx in LevelRepository.get_all_levels().size():
		var lv: Dictionary = LevelRepository.get_all_levels()[idx]
		if not (lv.get("chain_locks", []) as Array).is_empty() or not (lv.get("rescues", []) as Array).is_empty() or not (lv.get("capsules", []) as Array).is_empty():
			continue
		for s in (lv.get("sets", []) as Array):
			if int((s as Dictionary).get("wave", 0)) >= 1:
				wave_idx = idx
				break
		if wave_idx >= 0:
			break
	_check(wave_idx >= 0, "Found clean multi-wave campaign level (index=%d)" % wave_idx)
	if wave_idx >= 0:
		main.call("start_level", wave_idx)
		(main.get_node("UILayer/Modals") as Modals).close_all()
		var gw := 0
		while not bc.is_board_settled() and gw < 280:
			await physics_frame
			gw += 1
		var trig_pops := 1
		for wraw in bc.board.get("waves", []):
			var wd: Dictionary = wraw
			if not bool(wd.get("released", false)):
				trig_pops = maxi(1, int(wd.get("trigger_pops", 1)))
				break
		var w0_sids: Array[String] = []
		for sid in bc.board.get("sets", {}).keys():
			if int(bc.board["sets"][sid].get("wave", 0)) != 0:
				continue
			var clean_cnt := 0
			for b in bc.board.get("bubbles", []):
				if str((b as Dictionary).get("set_id", "")) == str(sid):
					var be := bc.get_bubble_entity(int(b["id"]))
					if be != null and be.is_interactable():
						clean_cnt += 1
			if clean_cnt == 4:
				w0_sids.append(str(sid))
				if w0_sids.size() >= trig_pops:
					break
		_check(w0_sids.size() >= trig_pops, "Found enough interactable Wave-0 sets (%d/%d) to trigger Wave 1" % [w0_sids.size(), trig_pops])
		var saw_wave1_top := false
		var pop_wait_frames := int(ceil((AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME + 0.35) * 60.0))
		for w0_sid in w0_sids:
			for _step in 3:
				var wpair: Array[int] = []
				for b in bc.board.get("bubbles", []):
					if str((b as Dictionary).get("set_id", "")) == w0_sid:
						var bid := int(b["id"])
						if bc.get_bubble_entity(bid) != null and bc.get_bubble_entity(bid).is_interactable():
							wpair.append(bid)
							if wpair.size() == 2:
								break
				if wpair.size() < 2:
					break
				bc.call("_attempt_merge", wpair[0], wpair[1])
				await _wait_seconds(0.05)
			for _pf in pop_wait_frames:
				await physics_frame
				for id in bc._entities.keys():
					if (bc._entities[id] as BubbleEntity).position.y < bc.play_bounds.position.y:
						saw_wave1_top = true
		_check(bc._entities.size() >= 8, "Wave 1 spawned multiple bubbles after pop")
		_check(saw_wave1_top, "Wave 1 enters from above play_bounds behind top HUD")
		var gw2 := 0
		while not bc.is_board_settled() and gw2 < 280:
			await physics_frame
			gw2 += 1
		_check(bc.is_board_settled(), "Wave 1 settles smoothly without oscillation (%d frames)" % gw2)

	# 5. Restart / Modal / Completion clean cancellation & single-hand guarantee
	var modal_mgr: Modals = main.get_node("UILayer/Modals") as Modals
	modal_mgr.show_in_game_settings(func() -> void: pass, func() -> void: pass)
	await physics_frame
	_check(not tc.is_demonstration_visible(), "Opening modal suspends active tutorial demonstration")
	modal_mgr.close_all()

	var hands_found := tc.find_children("*", "TutorialHand", true, false)
	_check(hands_found.size() == 1, "Exactly one TutorialHand node exists (got %d)" % hands_found.size())

	# 6. Level 2 behavior: NO Level 1 banner, NO focus dim, contextual idle hint only after ~4.2s
	main.call("start_level", 1)
	var g3 := 0
	while not bc.is_board_settled() and g3 < 300:
		await physics_frame
		g3 += 1
	_check(bc.is_board_settled(), "Level 2 initial wave settles cleanly (%d frames)" % g3)
	await _wait_seconds(0.6)
	var banner := hud.find_child("TutorialBanner", true, false) as Control
	_check(banner == null or not banner.visible or banner.modulate.a < 0.05, "Level 2 must not show Level 1 tutorial banner")
	_check(bg_dim.color.a < 0.05, "Level 2 must not enable focus dimming")
	_check(not tc.is_demonstration_visible(), "Level 2 must not trigger hand suggestion immediately (< 1s)")

	# Poll across idle delay window -> contextual hand appears!
	var l2_saw_hand := false
	var l2_frames := int((AnimationConfig.TUT_L2_IDLE_DELAY + 1.5) * 60.0)
	for _k in range(l2_frames):
		await physics_frame
		if tc.is_demonstration_visible():
			l2_saw_hand = true
			break
	_check(l2_saw_hand, "Level 2 triggers contextual suggestion after inactivity delay")
	if l2_saw_hand:
		var any_b: BubbleEntity = bc._entities[bc._entities.keys()[0]]
		bc.call("_begin_pointer", bc.to_global(any_b.position), 0)
		await physics_frame
		_check(not tc.is_demonstration_visible(), "Touch immediately cancels Level 2 contextual suggestion")
		bc.call("_end_pointer", bc.to_global(any_b.position), 0)

	# Clean exit & completion stop
	tc.stop_and_reset()
	_check(not tc.is_demonstration_visible(), "stop_and_reset hides hand immediately")

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("TUT_PHYS_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("TUT_PHYS_OK")
	quit(1 if _failed > 0 else 0)
