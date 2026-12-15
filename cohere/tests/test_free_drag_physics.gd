extends SceneTree

## Comprehensive automated QA for:
## 1. Smooth continuous 3-bubble decorative animation (>=15s, independent periods/phases, zero resets)
## 2. Immediate support removal (Copper scenario: Bronze/upper chain falls WHILE Copper is still held)
## 3. Free empty-space release (Bronze scenario: left/center/right top releases fall & settle naturally)
## 4. >=50 randomized empty-space releases + >=50 support-removal chains
## 5. Invalid merge over newly occupied origin (safe non-overlapping return) & gesture cancellation

const SAVE_PATH := "user://test_free_drag_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FREE_DRAG_FAIL: %s" % msg)


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step_phys(bc: BoardController, ticks: int) -> void:
	for _i in ticks:
		bc.call("_physics_process", 1.0 / 60.0)


func _wait_phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _find_by_word(bc: BoardController, word: String) -> BubbleEntity:
	for b in bc.board.get("bubbles", []):
		var d: Dictionary = b
		var w: Array = d.get("words", [])
		if w.size() == 1 and str(w[0]) == word:
			var e := bc.get_bubble_entity(int(d["id"]))
			if e != null and is_instance_valid(e):
				return e
	return null


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1733570100))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var am := root.get_node_or_null("/root/AudioManager")
	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var home: HomeView = main.get_node("UILayer/HomeView") as HomeView

	# =====================================================================
	# 1. Decorative 3-Bubble Continuous Animation (>=15.5s rendered simulation)
	# =====================================================================
	main.call("show_home")
	await _wait_frames(3)
	var orbs: Array = home.get("_ambient_orbs")
	_check(orbs.size() == 3, "HomeView must animate exactly 3 decorative bubbles (got %d)" % orbs.size())

	var periods: Array[float] = []
	var phases: Array[float] = []
	var prev_pos: Array[Vector2] = []
	var min_pos: Array[Vector2] = []
	var max_pos: Array[Vector2] = []
	var max_jump := 0.0
	var vel_signs: Array[int] = [0, 0, 0]
	for i in orbs.size():
		var item: Dictionary = orbs[i]
		var n: Control = item["node"]
		periods.append(float(item.get("period", 0.0)))
		phases.append(float(item.get("phase", 0.0)))
		prev_pos.append(n.position)
		min_pos.append(n.position)
		max_pos.append(n.position)

	_check(periods.size() == 3 and not is_equal_approx(periods[0], periods[1]) and not is_equal_approx(periods[1], periods[2]) and not is_equal_approx(periods[0], periods[2]),
		"All 3 decorative bubbles must use independent periods: %s" % str(periods))
	_check(not is_equal_approx(phases[0], phases[1]) and not is_equal_approx(phases[1], phases[2]),
		"All 3 decorative bubbles must use distinct phases: %s" % str(phases))

	# Simulate 15.5s (465 steps at dt=1/30) directly driving _process with real delta
	var max_y_delta_mismatch := 0
	for frame_idx in 465:
		home.call("_process", 1.0 / 30.0)
		var dirs: Array[int] = []
		for i in orbs.size():
			var n: Control = (orbs[i] as Dictionary)["node"]
			var p: Vector2 = n.position
			var d: float = p.distance_to(prev_pos[i])
			if d > max_jump:
				max_jump = d
			min_pos[i] = Vector2(minf(min_pos[i].x, p.x), minf(min_pos[i].y, p.y))
			max_pos[i] = Vector2(maxf(max_pos[i].x, p.x), maxf(max_pos[i].y, p.y))
			dirs.append(1 if (p.y - prev_pos[i].y) >= 0.0 else -1)
			prev_pos[i] = p
		if dirs[0] == dirs[1] and dirs[1] == dirs[2]:
			max_y_delta_mismatch += 1

	_check(max_jump < 3.0, "Decorative bubble movement must be continuous with zero snap jumps (max_step=%.3fpx)" % max_jump)
	_check(max_y_delta_mismatch < 380, "Decorative bubbles must not stay locked in synchronized Y phase (%d/465 frames)" % max_y_delta_mismatch)
	for i in orbs.size():
		var span := max_pos[i] - min_pos[i]
		_check(span.y >= 12.0, "Decorative orb %d vertical float range >= 12px (got %.2fpx)" % [i, span.y])
		_check(span.x >= 5.0, "Decorative orb %d horizontal drift range >= 5px (got %.2fpx)" % [i, span.x])

	# =====================================================================
	# 2. Dense Pile (Level 31): Immediate Support Removal While Held (>=2s)
	# =====================================================================
	main.call("start_level", 30) # Level 31 (16-bubble clean dense pile)
	var g0 := 0
	while not bc.is_board_settled() and g0 < 240:
		await physics_frame
		g0 += 1
	_check(bc.is_board_settled(), "Level 31 settles cleanly before support-removal test")

	var copper: BubbleEntity = null
	var best_sup_deps := -1
	for bid in bc._entities.keys():
		var cand: BubbleEntity = bc._entities[bid]
		if cand == null or not cand.is_interactable():
			continue
		var deps := 0
		for obid in bc._entities.keys():
			if int(obid) == int(bid):
				continue
			var oe: BubbleEntity = bc._entities[obid]
			if oe.position.y < cand.position.y - 10.0 and absf(oe.position.x - cand.position.x) < cand.radius * 2.2:
				deps += 1
		if deps > best_sup_deps:
			best_sup_deps = deps
			copper = cand
	_check(copper != null and best_sup_deps >= 1, "Located supported lower bubble in dense pile (deps=%d)" % best_sup_deps)
	if copper != null:
		var cop_origin := copper.position
		# Collect resting bubbles whose vertical position depends on Copper's slot
		var above_copper: Array[Dictionary] = []
		for bid in bc._entities.keys():
			if int(bid) == copper.bubble_id:
				continue
			var e: BubbleEntity = bc._entities[bid]
			if e.position.y < cop_origin.y - 10.0 and absf(e.position.x - cop_origin.x) < copper.radius * 2.2:
				above_copper.append({"ent": e, "orig_y": e.position.y})
		_check(not above_copper.is_empty(), "Found stacked bubbles supported by Copper (%d)" % above_copper.size())

		var hold_pos := Vector2(bc.play_bounds.end.x - 85.0, bc.play_bounds.position.y + 135.0)
		bc.call("_begin_pointer", bc.to_global(cop_origin), 0)
		_check(bc.drag_session != null and not bc.drag_session.slot_reserved, "DragSession must NOT reserve origin collider slot")
		bc.call("_move_pointer", bc.to_global(hold_pos), 0)
		await _wait_phys(120) # Hold Copper continuously for 2.0 seconds!
		_check(bc.drag_session != null and copper.is_dragging, "Copper must still be held after 2.0s hold")

		var max_fall := 0.0
		var fell_count := 0
		for item in above_copper:
			var e: BubbleEntity = item["ent"]
			var dy: float = e.position.y - float(item["orig_y"])
			if dy > max_fall:
				max_fall = dy
			if dy > 16.0:
				fell_count += 1
		_check(fell_count >= 1 and max_fall >= 28.0, "At least one upper bubble must fall immediately while Copper is held (fell=%d max_dy=%.1fpx)" % [fell_count, max_fall])

		# Ensure Copper's vacated space no longer contains a hollow gap above the dropped occupant
		var slot_occupied := false
		for bid in bc._entities.keys():
			if int(bid) == copper.bubble_id:
				continue
			var e: BubbleEntity = bc._entities[bid]
			if e.position.distance_to(cop_origin) < copper.radius * 1.25:
				slot_occupied = true
				break
		_check(slot_occupied, "A neighboring bubble naturally moved into Copper's vacated slot while Copper was held")

		# Now test OUTCOME B while origin IS occupied! Release onto incompatible bubble
		var lemon: BubbleEntity = null
		for bid in bc._entities.keys():
			var oe: BubbleEntity = bc._entities[bid]
			if oe != null and oe.bubble_id != copper.bubble_id and oe.set_id != copper.set_id and oe.is_interactable():
				lemon = oe
				break
		if lemon != null:
			var occ_moves := int(bc.board["moves"])
			am.call("reset_play_counts")
			bc.call("_move_pointer", bc.to_global(lemon.position), 0)
			bc.call("_end_pointer", bc.to_global(lemon.position), 0)
			var gret := 0
			while copper.is_returning and gret < 300:
				await process_frame
				gret += 1
			_check(int(bc.board["moves"]) == occ_moves - 1, "Invalid merge onto Lemon costs 1 move")
			# Check Copper did NOT intersect any bubble deeply (no origin force-teleport)
			var deep_ov := 0.0
			for bid in bc._entities.keys():
				if int(bid) == copper.bubble_id:
					continue
				var other: BubbleEntity = bc._entities[bid]
				var d := copper.position.distance_to(other.position)
				var min_d := (copper.radius + other.radius) * 0.72
				if d < min_d:
					deep_ov = maxf(deep_ov, min_d - d)
			_check(deep_ov <= 2.0, "Occupied-origin invalid return must avoid deep overlap/teleport (ov=%.2fpx)" % deep_ov)
			await _wait_phys(60)

	# =====================================================================
	# 3. Free Top-of-Screen Release (left, center, right)
	# =====================================================================
	var bronze: BubbleEntity = null
	for bid in bc._entities.keys():
		var oe: BubbleEntity = bc._entities[bid]
		if oe != null and (copper == null or oe.bubble_id != copper.bubble_id) and oe.is_interactable():
			bronze = oe
			break
	_check(bronze != null, "Located free-drop bubble in dense pile")
	if bronze != null:
		var x_fracs := [0.22, 0.52, 0.78]
		for xf in x_fracs:
			var moves_b := int(bc.board["moves"])
			var streak_b := int(bc.board["streak"])
			am.call("reset_play_counts")
			var br_start := bronze.position
			var drop_pt := Vector2(bc.play_bounds.position.x + bc.play_bounds.size.x * float(xf), bc.play_bounds.position.y + 44.0)
			bc.call("_begin_pointer", bc.to_global(br_start), 0)
			bc.call("_move_pointer", bc.to_global(drop_pt), 0)
			await _wait_phys(4)
			bc.call("_end_pointer", bc.to_global(drop_pt), 0)

			_check(int(bc.board["moves"]) == moves_b, "Bronze top free release (x=%.2f) deducts 0 moves" % xf)
			_check(int(bc.board["streak"]) == streak_b, "Bronze top free release (x=%.2f) preserves streak" % xf)
			_check(int(am.call("get_play_count", "error")) == 0, "Bronze top free release (x=%.2f) plays 0 error SFX" % xf)
			_check(not bronze.is_returning and not bronze.is_dragging, "Bronze immediately enters active free physics")

			var drop_y := bronze.position.y
			var gb := 0
			while not bc.is_board_settled() and gb < 240:
				await physics_frame
				gb += 1
			_check(bronze.position.y > drop_y + 110.0, "Bronze falls naturally under gravity from top (x=%.2f, dy=%.1fpx)" % [xf, bronze.position.y - drop_y])
			_check(bronze.is_supported and bronze.is_sleeping, "Bronze settles stably with support after free fall (x=%.2f)" % xf)
			_check(bc.play_bounds.grow(4.0).has_point(bronze.position), "Bronze remains cleanly inside playable board bounds")

	# =====================================================================
	# 4. 54 Randomized Free Empty-Space Releases (OUTCOME C)
	# =====================================================================
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var free_tested := 0
	var b_ids: Array = bc._entities.keys()
	for trial in range(54):
		var picked: BubbleEntity = bc._entities.get(int(b_ids[trial % b_ids.size()]))
		if picked == null or not is_instance_valid(picked) or picked.is_transforming:
			continue
		var moves_now := int(bc.board["moves"])
		var try_x := rng.randf_range(bc.play_bounds.position.x + picked.radius * 1.2, bc.play_bounds.end.x - picked.radius * 1.2)
		var rel_pt := Vector2(try_x, bc.play_bounds.position.y + rng.randf_range(34.0, 74.0))
		am.call("reset_play_counts")
		bc.call("_begin_pointer", bc.to_global(picked.position), 0)
		bc.call("_move_pointer", bc.to_global(rel_pt), 0)
		_step_phys(bc, 2)
		bc.call("_end_pointer", bc.to_global(rel_pt), 0)
		_check(int(bc.board["moves"]) == moves_now, "Free trial %d spent 0 moves" % trial)
		_check(int(am.call("get_play_count", "error")) == 0, "Free trial %d played 0 errors" % trial)
		_step_phys(bc, 36)
		_check(picked.position.y > rel_pt.y + 8.0 and (picked.position.y > rel_pt.y + 40.0 or picked.is_supported),
			"Free trial %d falls under gravity (dy=%.1fpx, supported=%s)" % [trial, picked.position.y - rel_pt.y, str(picked.is_supported)])
		_check(bc.play_bounds.grow(6.0).has_point(picked.position), "Free trial %d stays inside board bounds" % trial)
		free_tested += 1
	_check(free_tested >= 50, "Ran >=50 randomized empty-space releases (ran %d)" % free_tested)

	var gs := 0
	while not bc.is_board_settled() and gs < 240:
		_step_phys(bc, 1)
		gs += 1
	_check(bc.is_board_settled(), "Board settles with zero unsupported floating bubbles after 54 free releases")

	# =====================================================================
	# 5. 52 Randomized Support-Removal Chains
	# =====================================================================
	var sup_tested := 0
	for s_idx in range(52):
		# Pick a bubble that currently has at least one dependent above it
		var sup_ent: BubbleEntity = null
		var deps: Array[BubbleEntity] = []
		var keys_now: Array = bc._entities.keys()
		for k in range(keys_now.size()):
			var cand_id := int(keys_now[(s_idx + k) % keys_now.size()])
			var cand: BubbleEntity = bc._entities[cand_id]
			if not is_instance_valid(cand) or cand.is_transforming:
				continue
			var found_deps: Array[BubbleEntity] = []
			for oid in keys_now:
				var oe: BubbleEntity = bc._entities[oid]
				if oe != cand and is_instance_valid(oe) and oe.position.y < cand.position.y - 8.0 and oe.position.distance_to(cand.position) <= (cand.radius + oe.radius) * 1.1:
					found_deps.append(oe)
			if not found_deps.is_empty():
				sup_ent = cand
				deps = found_deps
				break
		if sup_ent == null:
			continue
		bc.call("_begin_pointer", bc.to_global(sup_ent.position), 0)
		var out_spot := Vector2(bc.play_bounds.position.x + bc.play_bounds.size.x * 0.5, bc.play_bounds.position.y + 40.0)
		bc.call("_move_pointer", bc.to_global(out_spot), 0)
		_step_phys(bc, 1)
		_check(not deps[0].is_sleeping, "Support chain %d wakes dependent immediately on pickup" % s_idx)
		_step_phys(bc, 17)
		bc.call("_end_pointer", bc.to_global(out_spot), 0)
		_step_phys(bc, 45)
		sup_tested += 1
	_check(sup_tested >= 50, "Ran >=50 support-removal drag scenarios (ran %d)" % sup_tested)

	# Final board settle invariant check
	var gf := 0
	while not bc.is_board_settled() and gf < 260:
		_step_phys(bc, 1)
		gf += 1
	_check(bc.is_board_settled(), "Final board settles completely without stalled floating bubbles")
	for bid in bc._entities.keys():
		var final_e: BubbleEntity = bc._entities[bid]
		_check(final_e.is_supported and not final_e.is_dragging and not final_e.is_returning,
			"Bubble %d settled supported with zero stale flags" % int(bid))

	print("FREE_DRAG_TESTS passed=%d failed=%d free_trials=%d sup_trials=%d" % [_passed, _failed, free_tested, sup_tested])
	main.queue_free()
	await _wait_frames(3)
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	if _failed == 0:
		print("FREE_DRAG_OK")
	quit(1 if _failed > 0 else 0)
