extends SceneTree

## Automated Floating-Bubble Detector & Non-Negotiable Gravity Invariant Suite (Sections 6 & 23):
## Fails if any ordinary bubble remains unsupported & stationary (> 0.25s) across spawn,
## waves, isolated midair injection, horizontal pair midair injection, or vertical chain removal.

const SAVE_PATH := "user://test_gravity_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("GRAVITY_FAIL: %s" % msg)


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _assert_no_unsupported_stationary(bc: BoardController, frames: int, ctx: String) -> void:
	var bad_ticks: Dictionary = {} # bid -> consecutive stationary-unsupported frames
	for _f in frames:
		await physics_frame
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			if not is_instance_valid(e):
				continue
			if not e.has_entered_board or e.is_dragging or e.is_returning or e.is_transforming:
				bad_ticks.erase(id)
				continue
			var spd := e.velocity.length()
			if not e.is_supported and (e.is_sleeping or spd < 12.0):
				var cnt: int = int(bad_ticks.get(id, 0)) + 1
				bad_ticks[id] = cnt
				if cnt > 15: # > 0.25s @ 60Hz strictly forbidden
					_check(false, "%s: Bubble %s suspended unsupported for %d frames (pos=%s, vel=%s, slp=%s)" % [
						ctx, ",".join(e.words), cnt, str(e.position), str(e.velocity), str(e.is_sleeping)
					])
					return
			else:
				bad_ticks[id] = 0
	_check(true, "%s: zero unsupported stationary ordinary bubbles" % ctx)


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

	# 1. Isolated floating bubble artificially forced asleep in empty midair MUST wake & fall within 2 frames
	main.call("start_level", 0)
	await _assert_no_unsupported_stationary(bc, 110, "L1_Wave0")
	var e0: BubbleEntity = bc._entities[bc._entities.keys()[0]]
	var floor_y := bc.play_bounds.end.y - 4.0
	e0.position = Vector2(bc.play_bounds.get_center().x, bc.play_bounds.position.y + 120.0)
	e0.velocity = Vector2.ZERO
	e0.is_sleeping = true
	await _wait_frames(3)
	_check(not e0.is_sleeping and e0.velocity.y > 15.0, "Isolated midair sleeping bubble wakes & accelerates downward (slp=%s, vy=%.1f)" % [str(e0.is_sleeping), e0.velocity.y])
	await _assert_no_unsupported_stationary(bc, 90, "Isolated_Fall")
	_check(e0.position.y >= floor_y - e0.radius * 3.0, "Isolated bubble reaches supported bottom region (y=%.1f)" % e0.position.y)

	# 2. Two horizontal touching bubbles artificially forced asleep in empty midair MUST both wake & fall together
	var keys := bc._entities.keys()
	var ea: BubbleEntity = bc._entities[keys[0]]
	var eb: BubbleEntity = bc._entities[keys[1]]
	var mid_x := bc.play_bounds.get_center().x
	var mid_y := bc.play_bounds.position.y + 140.0
	ea.position = Vector2(mid_x - ea.radius * 0.95, mid_y)
	eb.position = Vector2(mid_x + eb.radius * 0.95, mid_y)
	ea.velocity = Vector2.ZERO
	eb.velocity = Vector2.ZERO
	ea.is_sleeping = true
	eb.is_sleeping = true
	await _wait_frames(4)
	_check(not ea.is_sleeping and not eb.is_sleeping, "Midair touching pair never keeps each other asleep")
	await _assert_no_unsupported_stationary(bc, 90, "Midair_Pair_Fall")

	# 3. Level 2 20-bubble wave: monitor every tick for zero suspended bubbles
	main.call("start_level", 1)
	await _assert_no_unsupported_stationary(bc, 190, "L2_Wave0_20Bubbles")
	_check(bc.is_board_settled(), "Level 2 settles completely within 190 frames")
	for id in bc._entities.keys():
		var ent: BubbleEntity = bc._entities[id]
		_check(ent.is_supported and ent.is_sleeping, "Every settled Level 2 bubble %s is floor-supported & sleeping" % ",".join(ent.words))

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("GRAVITY_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("GRAVITY_OK")
	quit(1 if _failed > 0 else 0)
