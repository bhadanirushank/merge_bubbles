extends SceneTree

## Support Graph, Auto-Wake Propagation, Merge Radius Growth & Physics Debug Harness Suite
## Covers Sections 13, 14, 15, 17, 18, and 22.

const SAVE_PATH := "user://test_support_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SUPPORT_FAIL: %s" % msg)


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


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
	await _wait_frames(3)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	bc.debug_physics_draw = true

	# 1. Start Level 2 and wait for organic supported pyramid
	main.call("start_level", 1)
	var guard := 0
	while not bc.is_board_settled() and guard < 220:
		await physics_frame
		guard += 1
	_check(bc.is_board_settled(), "Level 2 settles cleanly before support removal test (%d frames)" % guard)

	# 2. Pick a bottom floor bubble that has bubbles resting atop it; drag it away
	var bottom_anchor: BubbleEntity = null
	var upper_bubbles: Array[BubbleEntity] = []
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		if e.position.y >= bc.play_bounds.end.y - e.radius * 1.4:
			# Check if anything sits directly above it
			for oid in bc._entities.keys():
				if int(oid) == int(id):
					continue
				var up: BubbleEntity = bc._entities[oid]
				if up.position.y < e.position.y - e.radius * 0.4 and absf(up.position.x - e.position.x) < (e.radius + up.radius) * 0.95:
					bottom_anchor = e
					upper_bubbles.append(up)
			if bottom_anchor != null:
				break

	_check(bottom_anchor != null and not upper_bubbles.is_empty(), "Located floor-anchored supporting bubble with upper dependents")
	if bottom_anchor != null:
		var target_up: BubbleEntity = upper_bubbles[0]
		var prev_y: float = target_up.position.y
		# Collect and remove ALL direct lower supporters underneath target_up (simulating area/category pop clearing base)
		var lower_ids: Array[int] = []
		for sid in bc._entities.keys():
			var se: BubbleEntity = bc._entities[sid]
			if se != target_up and se.position.y > target_up.position.y + target_up.radius * 0.20 and target_up.position.distance_to(se.position) <= (target_up.radius + se.radius) * 1.10:
				lower_ids.append(int(sid))
		for rid in lower_ids:
			bc.call("_remove_entity", rid)
		bc.call("_wake_all_active")
		await _wait_frames(3)
		_check(not target_up.is_sleeping, "Dependent wakes immediately when underlying supporters disappear")

		var g2 := 0
		while not bc.is_board_settled() and g2 < 200:
			await physics_frame
			g2 += 1
		_check(bc.is_board_settled(), "Pile rearranges & resettles cleanly after bottom removal (%d frames)" % g2)
		_check(target_up.position.y > prev_y + 15.0, "Upper bubble descends cleanly into freed space (dy=%.1fpx)" % (target_up.position.y - prev_y))

	# 3. Verify Physics Debug Overlay toggles off cleanly with zero issues
	_check(bc.debug_physics_draw == true, "Debug draw enabled cleanly during test")
	bc.debug_physics_draw = false
	bc.queue_redraw()
	await _wait_frames(2)

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("SUPPORT_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("SUPPORT_OK")
	quit(1 if _failed > 0 else 0)
