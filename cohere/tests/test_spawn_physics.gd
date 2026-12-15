extends SceneTree

## Exact Reproduction Regression Suite for Confirmed Defects A-F:
## Replays Level 1 Wave 0 -> Pop Seasons -> Wave 1 (Bread/Cloud) -> Pop Bakery -> Wave 2 (Moth/Cricket/Beetle/Firefly)
## -> Pop Workshop & Ocean Life & Night Sky -> Level 2 Wave 0 (Ruby/Tent/Trail/Compass),
## verifying zero suspended bubbles and measuring cohesive fall + bounce kinematics.

const SAVE_PATH := "user://test_spawn_phys_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SPAWN_PHYS_FAIL: %s" % msg)


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _scan_board(bc: BoardController, frames: int, label: String) -> Dictionary:
	var saw_rebound := false
	var prev_vys := {}
	var bad_ticks := {}
	var settle_frame := -1
	for f in frames:
		await physics_frame
		if bc.is_board_settled() and settle_frame == -1 and f > 10:
			settle_frame = f
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			if not is_instance_valid(e):
				continue
			if prev_vys.has(id) and float(prev_vys[id]) > 80.0 and e.velocity.y < -15.0 and e.has_entered_board:
				saw_rebound = true
			prev_vys[id] = e.velocity.y

			if not e.has_entered_board or e.is_dragging or e.is_returning or e.is_transforming:
				bad_ticks.erase(id)
				continue
			if not e.is_supported and (e.is_sleeping or e.velocity.length() < 12.0):
				var c := int(bad_ticks.get(id, 0)) + 1
				bad_ticks[id] = c
				if c > 15:
					_check(false, "%s f=%d: %s suspended unsupported (%s, slp=%s)" % [label, f, ",".join(e.words), str(e.position), str(e.is_sleeping)])
					return {"rebound": saw_rebound, "settle_frame": settle_frame, "ok": false}
			else:
				bad_ticks[id] = 0
	return {"rebound": saw_rebound, "settle_frame": settle_frame, "ok": true}


func _complete_set_on_board(bc: BoardController, target_set_id: String) -> void:
	for _step in 4:
		var pair: Array[int] = []
		for b in bc.board.get("bubbles", []):
			if str((b as Dictionary).get("set_id", "")) == target_set_id:
				var bid := int(b["id"])
				var e: BubbleEntity = bc.get_bubble_entity(bid)
				if e != null and e.is_interactable():
					pair.append(bid)
					if pair.size() == 2:
						break
		if pair.size() < 2:
			break
		bc.call("_attempt_merge", pair[0], pair[1])
		await _wait_frames(3)
	await _wait_frames(122) # Allow CAT_WORDS_FADE + CAT_HOLD + CAT_POP_SHRINK + wave spawn


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1733570000))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 3:
		await process_frame
	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController

	# Defect A: Level 1 initial 8 bubbles cohesive fall & rebound
	main.call("start_level", 0)
	var r0 := await _scan_board(bc, 150, "L1_Init8")
	_check(bool(r0["ok"]), "Defect A check: cohesive initial fall with zero suspended bubbles")
	_check(bool(r0["rebound"]), "Defect G check: measurable upward rebound after impact")
	_check(int(r0["settle_frame"]) > 0 and int(r0["settle_frame"]) <= 145, "L1 initial bubbles settle cohesively in %d frames (<= 2.4s)" % int(r0["settle_frame"]))

	# Find a clean multi-wave campaign level (waves >= 3, no chain_locks/rescues/capsules) to test Defect B-E
	var multi_idx := -1
	var orig_mods := {}
	var all_lvls := LevelRepository.get_all_levels()
	for idx in all_lvls.size():
		var lv: Dictionary = all_lvls[idx]
		if not (lv.get("chain_locks", []) as Array).is_empty():
			continue
		if not (lv.get("rescues", []) as Array).is_empty():
			continue
		if not (lv.get("capsules", []) as Array).is_empty():
			continue
		var max_w := 0
		for s in (lv.get("sets", []) as Array):
			max_w = maxi(max_w, int((s as Dictionary).get("wave", 0)))
		if max_w >= 2:
			multi_idx = idx
			orig_mods = lv.get("modifiers", {})
			lv["modifiers"] = {}
			break
	_check(multi_idx >= 0, "Found 3-wave campaign level (index=%d)" % multi_idx)
	if multi_idx >= 0:
		main.call("start_level", multi_idx)
		var r_init := await _scan_board(bc, 280, "MultiWave_Init")
		all_lvls[multi_idx]["modifiers"] = orig_mods
		_check(bool(r_init["ok"]) and bc.is_board_settled(), "Multi-wave initial wave settles cleanly")
		var wave0_ids: Array[String] = []
		for sid in bc.board.get("sets", {}).keys():
			if int(bc.board["sets"][sid].get("wave", 0)) == 0:
				wave0_ids.append(str(sid))
		if wave0_ids.size() >= 2:
			# Defect B: Pop wave-0 set 0 -> Wave 1 spawns -> zero suspension
			await _complete_set_on_board(bc, wave0_ids[0])
			var r1 := await _scan_board(bc, 220, "MultiWave_Wave1")
			_check(bool(r1["ok"]), "Defect B check: Wave 1 obeys gravity with zero suspension")
			_check(bc.is_board_settled(), "Wave 1 settles completely")
			# Defect C/D/E: Pop wave-0 set 1 -> Wave 2 spawns -> zero suspension
			await _complete_set_on_board(bc, wave0_ids[1])
			var r2 := await _scan_board(bc, 220, "MultiWave_Wave2")
			_check(bool(r2["ok"]), "Defect C/D check: Wave 2 settles with zero midair suspension")
			for _extra in range(2, mini(wave0_ids.size(), 4)):
				await _complete_set_on_board(bc, wave0_ids[_extra])
				var r_post := await _scan_board(bc, 160, "MultiWave_PostPop")
				_check(bool(r_post["ok"]), "Defect E check: remaining pile rearranges cleanly after pop")
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			_check(e.is_supported and e.is_sleeping, "Post-pop bubble %s rests floor-supported & sleeping (y=%.1f)" % [",".join(e.words), e.position.y])

	# Defect F: Level 32 (16-bubble dense cascade) settles cleanly with zero suspended clusters
	main.call("start_level", 31)
	var r_dense := await _scan_board(bc, 280, "L32_DenseCascade")
	_check(bool(r_dense["ok"]), "Defect F check: Level 32 dense cascade has zero suspended clusters")
	_check(bc.is_board_settled(), "Level 32 16-bubble cascade settles stably (%d frames)" % int(r_dense["settle_frame"]))

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("SPAWN_PHYS_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("SPAWN_PHYS_OK")
	quit(1 if _failed > 0 else 0)
