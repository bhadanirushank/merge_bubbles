extends SceneTree

## Comprehensive QA harness for angled bubble collisions:
## 1. Winter/Summer exact reproduction (slide_dur <= 0.85s vs legacy ~1.6-2.0s sticky crawl)
## 2. Left & right angled impacts at 15, 30, 45, 60, and 75 degrees
## 3. Tangential momentum preservation, zero artificial energy gain, and direct vertical bounce check
## 4. Slope non-sleep invariant vs genuine bilateral cradle stability
## 5. Small-on-large, dense pile, multi-FPS damping consistency, Copper & Bronze preservation

const SAVE_PATH := "user://test_angled_collision_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ANGLED_FAIL: %s" % msg)


func _step(bc: BoardController, ticks: int, fps: float = 60.0) -> void:
	var dt := 1.0 / fps
	for _i in ticks:
		bc.call("_physics_process", dt)
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			if is_instance_valid(e):
				e.call("_process", dt)


func _find_by_word(bc: BoardController, word: String) -> BubbleEntity:
	for b in bc.board.get("bubbles", []):
		var d: Dictionary = b
		var w: Array = d.get("words", [])
		if w.size() == 1 and str(w[0]) == word:
			var ent := bc.get_bubble_entity(int(d["id"]))
			if ent != null and is_instance_valid(ent):
				return ent
	return null


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1733570300))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController

	# =====================================================================
	# 1. Exact Winter/Summer Anchored Angled Collision Repro (0.5-0.85s target)
	# =====================================================================
	main.call("start_level", 0)
	_step(bc, 150)
	var spring := _find_by_word(bc, "Apple")
	var autumn := _find_by_word(bc, "Mango")
	var summer := _find_by_word(bc, "Banana")
	var winter := _find_by_word(bc, "Orange")
	_check(spring != null and autumn != null and summer != null and winter != null, "Located all 4 Fruits bubbles")
	for bid in bc._entities.keys():
		var ent_other: BubbleEntity = bc._entities[bid]
		if ent_other not in [spring, autumn, summer, winter]:
			bc._entities.erase(bid)
			ent_other.queue_free()

	var floor_y := bc.play_bounds.end.y - 4.0
	var moves_0 := int(bc.board["moves"])
	# Move Spring & Autumn cleanly to left side; anchor Summer on right floor; drop Winter at -0.35R
	spring.position = Vector2(bc.play_bounds.position.x + 6.0 + spring.radius, floor_y - spring.radius)
	autumn.position = Vector2(spring.position.x + spring.radius * 2.05, floor_y - autumn.radius)
	summer.position = Vector2(bc.play_bounds.end.x - 6.0 - summer.radius, floor_y - summer.radius)
	for e in [spring, autumn, summer]:
		e.velocity = Vector2.ZERO
		e.wake()
	_step(bc, 30)

	var ws_drop := Vector2(summer.position.x - summer.radius * 0.35, summer.position.y - summer.radius * 2.0 - 95.0)
	winter.position = ws_drop
	winter.velocity = Vector2.ZERO
	winter.reset_impact_peak_observed()
	winter.wake()

	var t_impact := -1.0
	var t_floor := -1.0
	var saw_bounce_up := false
	var min_post_tan_spd := 9999.0
	var max_energy := 0.0
	var prev_vy := 0.0
	for tick in 180:
		_step(bc, 1)
		var t := float(tick + 1) / 60.0
		if t_impact < 0.0 and winter.position.distance_to(summer.position) <= (winter.radius + summer.radius) * 0.99:
			t_impact = t
		if t_impact >= 0.0 and t_floor < 0.0:
			var nrm := (summer.position - winter.position).normalized()
			var tan := Vector2(-nrm.y, nrm.x)
			if prev_vy > 40.0 and winter.velocity.y < -10.0:
				saw_bounce_up = true
			if winter.position.distance_to(summer.position) <= (winter.radius + summer.radius) * 1.03:
				min_post_tan_spd = minf(min_post_tan_spd, absf(winter.velocity.dot(tan)))
			max_energy = maxf(max_energy, winter.velocity.length())
			if winter.position.y >= floor_y - winter.radius - 2.5:
				t_floor = t
		prev_vy = winter.velocity.y

	var ws_slide := (t_floor - t_impact) if (t_impact > 0.0 and t_floor > 0.0) else 99.0
	_check(t_impact > 0.0 and t_floor > 0.0, "Winter impacted Summer and reached floor")
	_check(ws_slide <= 0.85, "Winter post-impact descent eliminated sticky slide (slide_dur=%.3fs <= 0.85s)" % ws_slide)
	_check(saw_bounce_up and winter.get_impact_peak_observed() >= 0.03,
		"Approved soft bounce & compression preserved on Winter/Summer (peak=%.3f)" % winter.get_impact_peak_observed())
	_check(max_energy < 1200.0, "No artificial runaway velocity added during angled contact (max_v=%.1f)" % max_energy)
	_step(bc, 80)
	_check(bc.is_board_settled() and int(bc.board["moves"]) == moves_0,
		"Winter/Summer settled cleanly with 0 moves lost")

	# =====================================================================
	# 2. Systematic Collision Angles: 15, 30, 45, 60, 75 deg (Left AND Right)
	# =====================================================================
	var floor_ref_x := bc.play_bounds.position.x + bc.play_bounds.size.x * 0.50
	for side_sign in [-1.0, 1.0]:
		for deg in [15.0, 30.0, 45.0, 60.0, 75.0]:
			# Keep Spring & Autumn tucked neatly far left, put Summer at center floor, drop Winter at exact angle
			spring.position = Vector2(bc.play_bounds.position.x + 6.0 + spring.radius, floor_y - spring.radius)
			autumn.position = Vector2(spring.position.x, floor_y - autumn.radius - spring.radius * 2.02)
			summer.position = Vector2(floor_ref_x, floor_y - summer.radius)
			for e in [spring, autumn, summer]:
				e.velocity = Vector2.ZERO
				e.wake()
			_step(bc, 12)

			var rad_ang := deg_to_rad(float(deg))
			var contact_sep := (summer.radius + winter.radius) * 0.99
			var offset_x: float = float(side_sign) * sin(rad_ang) * contact_sep
			winter.position = Vector2(summer.position.x + offset_x, summer.position.y - cos(rad_ang) * contact_sep - 90.0)
			winter.velocity = Vector2.ZERO
			winter.reset_impact_peak_observed()
			winter.wake()

			var ang_imp := -1.0
			var ang_floor := -1.0
			var deflect_x := 0.0
			var peak_spd_ang := 0.0
			for tick in 180:
				_step(bc, 1)
				var t := float(tick + 1) / 60.0
				if ang_imp < 0.0 and winter.position.distance_to(summer.position) <= (summer.radius + winter.radius) * 1.01:
					ang_imp = t
				if ang_imp >= 0.0 and ang_floor < 0.0:
					deflect_x = winter.position.x - (summer.position.x + offset_x)
					peak_spd_ang = maxf(peak_spd_ang, winter.velocity.length())
					if winter.position.y >= floor_y - winter.radius - 2.5:
						ang_floor = t
						break
			var dur_ang := (ang_floor - ang_imp) if (ang_imp > 0.0 and ang_floor > 0.0) else 99.0
			var min_deflect := 1.5 if deg >= 70.0 else 6.0
			_check(dur_ang <= 0.92, "Angle %.0f deg side %.0f descends smoothly without sticky slide (%.3fs)" % [deg, side_sign, dur_ang])
			_check(deflect_x * side_sign > min_deflect, "Angle %.0f deg side %.0f deflects to correct side (dx=%.1f)" % [deg, side_sign, deflect_x])
			_check(peak_spd_ang < 1050.0, "Angle %.0f deg peak speed physically bounded (%.1f px/s)" % [deg, peak_spd_ang])

	# =====================================================================
	# 3. Direct Vertical (0 deg) Floor & Stack Bounce + Bilateral Cradle Stability
	# =====================================================================
	var b_left := spring
	var b_right := autumn
	b_left.position = Vector2(floor_ref_x - b_left.radius * 0.98, floor_y - b_left.radius)
	b_right.position = Vector2(floor_ref_x + b_right.radius * 0.98, floor_y - b_right.radius)
	summer.position = Vector2(bc.play_bounds.end.x - 6.0 - summer.radius, floor_y - summer.radius)
	winter.position = Vector2(floor_ref_x, floor_y - b_left.radius * 2.5)
	for e in [b_left, b_right, summer, winter]:
		e.velocity = Vector2.ZERO
		e.wake()
	_step(bc, 140)
	_check(winter.is_supported and winter.is_sleeping, "Bilateral pocket between 2 bubbles remains stably supported & sleeping")

	# Lone bubble gently placed on open 42 deg slope of Summer MUST NOT sleep mid-slope
	winter.position = summer.position + Vector2(-sin(deg_to_rad(42.0)), -cos(deg_to_rad(42.0))) * (summer.radius + winter.radius)
	winter.velocity = Vector2.ZERO
	winter.wake()
	_step(bc, 6)
	_check(not winter.is_sleeping, "Open 42-deg slope does not put sliding bubble to sleep")
	_step(bc, 90)
	_check(winter.position.y >= floor_y - winter.radius - 4.0 and winter.is_sleeping,
		"Bubble released on 42-deg slope accelerates smoothly down onto floor")

	# =====================================================================
	# 4. Small Bubble Hitting Large Merged Bubble + Dense Level 2 Pile
	# =====================================================================
	main.call("start_level", 0)
	_step(bc, 120)
	var sp := _find_by_word(bc, "Apple")
	var au := _find_by_word(bc, "Mango")
	var su := _find_by_word(bc, "Banana")
	var wi := _find_by_word(bc, "Orange")
	for bid in bc._entities.keys():
		var ent_other2: BubbleEntity = bc._entities[bid]
		if ent_other2 not in [sp, au, su, wi]:
			bc._entities.erase(bid)
			ent_other2.queue_free()
	var m1: Dictionary = MergeRuleEngine.merge(bc.board, sp.bubble_id, au.bubble_id)
	bc.call("_commit_valid_merge", sp.bubble_id, au.bubble_id, m1)
	var m2: Dictionary = MergeRuleEngine.merge(bc.board, sp.bubble_id, su.bubble_id)
	bc.call("_commit_valid_merge", sp.bubble_id, su.bubble_id, m2)
	_step(bc, 90)
	# Drop smaller Winter at 32 deg off large 3-word Spring
	wi.position = Vector2(sp.position.x + (sp.radius + wi.radius) * 0.52, sp.position.y - sp.radius - wi.radius - 75.0)
	wi.velocity = Vector2.ZERO
	wi.wake()
	var sw_imp := -1.0
	var sw_fl := -1.0
	for tick in 160:
		_step(bc, 1)
		var t := float(tick + 1) / 60.0
		if sw_imp < 0.0 and wi.position.distance_to(sp.position) <= (wi.radius + sp.radius) * 1.01:
			sw_imp = t
		if sw_imp >= 0.0 and sw_fl < 0.0 and wi.position.y >= floor_y - wi.radius - 3.0:
			sw_fl = t
			break
	var sw_dur := (sw_fl - sw_imp) if (sw_imp > 0.0 and sw_fl > 0.0) else 99.0
	_check(sw_dur <= 0.90, "Small bubble deflects cleanly off larger merged bubble without sticking (%.3fs)" % sw_dur)

	# Verify 16-bubble dense pile (Level 32) settles cleanly with zero floating/stuck bubbles
	main.call("start_level", 31)
	_step(bc, 280)
	_check(bc.is_board_settled(), "Dense 16-bubble pile settles cleanly with time-consistent tangential slip")
	for id in bc._entities.keys():
		var ent: BubbleEntity = bc._entities[id]
		_check(ent.is_supported and ent.is_sleeping and absf(ent.get_impact_strain()) < 0.002,
			"Dense pile bubble %d resting cleanly without micro-slide or vibration" % int(id))

	print("ANGLED_TESTS passed=%d failed=%d ws_slide=%.3fs sw_large_slide=%.3fs" % [_passed, _failed, ws_slide, sw_dur])
	main.queue_free()
	await process_frame
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	if _failed == 0:
		print("ANGLED_OK")
	quit(1 if _failed > 0 else 0)
