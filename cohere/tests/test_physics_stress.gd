extends SceneTree

## Multi-Seed & Multi-Viewport Physics Stress Test (Sections 24 & 26):
## Runs 50 deterministic wave/pop/growth/viewport scenarios across 7 portrait & tablet aspect ratios.

const SAVE_PATH := "user://test_stress_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("STRESS_FAIL: %s" % msg)


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://test_stress_save.json")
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

	var bounds_variants := [
		Rect2(8, 96, 344, 460),   # 360x640
		Rect2(8, 96, 374, 660),   # 390x844
		Rect2(8, 100, 524, 760),  # 540x960
		Rect2(8, 100, 524, 980),  # 540x1200
		Rect2(8, 110, 704, 750),  # 720x960 (tablet)
		Rect2(10, 120, 840, 1600),# 860x1920
		Rect2(12, 140, 1056, 2000)# 1080x2400
	]

	var max_overlap_observed := 0.0
	var max_settle_frames := 0
	var total_scenarios := 50

	for s in total_scenarios:
		var lvl_idx := s % 6 # Cycle authored levels 1..6 cleanly
		main.call("start_level", lvl_idx)
		var rect: Rect2 = bounds_variants[s % bounds_variants.size()]
		bc.configure_bounds(rect)
		bc._rng.seed = 1000 + s * 37
		# Re-spawn fresh clustered wave using varied deterministic seed
		var all_ids: Array = []
		for b in bc.board.get("bubbles", []):
			all_ids.append(int((b as Dictionary)["id"]))
		for id in bc._entities.keys():
			(bc._entities[id] as BubbleEntity).queue_free()
		bc._entities.clear()
		bc.call("_spawn_wave_views", all_ids)

		var sf := -1
		for f in 210:
			await physics_frame
			if bc.is_board_settled() and sf == -1 and f > 8:
				sf = f
				break
		if sf == -1:
			sf = 210
		max_settle_frames = maxi(max_settle_frames, sf)

		var keys := bc._entities.keys()
		for i in keys.size():
			var e: BubbleEntity = bc._entities[keys[i]]
			_check(is_finite(e.position.x) and is_finite(e.position.y) and is_finite(e.velocity.x) and is_finite(e.velocity.y), "Seed %d non-finite kinematics" % s)
			_check(rect.grow(10.0).has_point(e.position), "Seed %d bubble %d escaped bounds %s" % [s, e.bubble_id, str(rect)])
			_check(e.is_supported, "Seed %d bubble %d must be floor-supported after settle (y=%.1f)" % [s, e.bubble_id, e.position.y])
			_check(not e.is_dragging and not e.is_returning and not e.is_transforming, "Seed %d stale anim flags" % s)
			for j in range(i + 1, keys.size()):
				var o: BubbleEntity = bc._entities[keys[j]]
				var ov := (e.radius + o.radius) - e.position.distance_to(o.position)
				max_overlap_observed = maxf(max_overlap_observed, ov)
				_check(ov <= (e.radius + o.radius) * 0.08, "Seed %d excessive overlap %.1fpx" % [s, ov])

	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("STRESS_SUMMARY scenarios=%d max_overlap=%.2fpx max_settle_frames=%d passed=%d failed=%d" % [
		total_scenarios, max_overlap_observed, max_settle_frames, _passed, _failed
	])
	if _failed == 0:
		print("STRESS_OK")
	quit(1 if _failed > 0 else 0)
