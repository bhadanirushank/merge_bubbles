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

	# Defect A: Level 1 initial 4 bubbles cohesive fall & rebound
	main.call("start_level", 0)
	var r0 := await _scan_board(bc, 125, "L1_Init4")
	_check(bool(r0["ok"]), "Defect A check: cohesive initial fall with zero suspended bubbles")
	_check(bool(r0["rebound"]), "Defect G check: measurable upward rebound after impact")
	_check(int(r0["settle_frame"]) > 0 and int(r0["settle_frame"]) <= 120, "L1 initial 4 bubbles settle cohesively in %d frames (<= 2.0s)" % int(r0["settle_frame"]))

	# Defect B: Pop Seasons -> Wave 1 spawns (Cloud, Bread, Whale, Dolphin...) -> zero Cloud/Bread suspension
	await _complete_set_on_board(bc, "seasons")
	var r1 := await _scan_board(bc, 160, "L1_Wave1_CloudBread")
	_check(bool(r1["ok"]), "Defect B check: Cloud & Bread obey gravity with zero suspension")
	_check(bc.is_board_settled(), "Wave 1 settles completely")

	# Defect C/D/E: Pop Bakery -> Wave 2 (Hammer, Wrench, Pliers, Saw, Beetle, Firefly, Cricket, Moth)
	await _complete_set_on_board(bc, "bakery")
	var r2 := await _scan_board(bc, 170, "L1_Wave2_MothCricket")
	_check(bool(r2["ok"]), "Defect C/D check: Moth & Cricket settle with zero midair suspension")

	# Pop Workshop + Ocean Life + Night Sky -> remaining Insect bubbles MUST fall cleanly onto floor
	await _complete_set_on_board(bc, "tools")
	var r3 := await _scan_board(bc, 120, "L1_AfterWorkshopPop")
	_check(bool(r3["ok"]), "Defect E check (post-Workshop pop): Cricket falls cleanly without freezing")
	await _complete_set_on_board(bc, "ocean")
	var r4 := await _scan_board(bc, 120, "L1_AfterOceanPop")
	_check(bool(r4["ok"]), "Defect E check (post-Ocean pop): remaining pile rearranges cleanly")

	# Check Moth & Cricket positions directly on supported pile/floor
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		_check(e.is_supported and e.is_sleeping, "Post-pop bubble %s rests floor-supported & sleeping (y=%.1f)" % [",".join(e.words), e.position.y])

	# Defect F: Level 2 (Ruby, Tent, Trail, Compass) 20-bubble cascade
	main.call("start_level", 1)
	var r_l2 := await _scan_board(bc, 200, "L2_CompassTentRuby")
	_check(bool(r_l2["ok"]), "Defect F check: Level 2 Compass/Ruby/Tent/Trail have zero suspended clusters")
	_check(bc.is_board_settled(), "Level 2 20-bubble cascade settles stably (%d frames)" % int(r_l2["settle_frame"]))

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("SPAWN_PHYS_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("SPAWN_PHYS_OK")
	quit(1 if _failed > 0 else 0)
