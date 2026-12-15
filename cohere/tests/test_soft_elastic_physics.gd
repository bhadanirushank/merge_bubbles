extends SceneTree

## Comprehensive QA suite for Soft Elastic Bubble Physics, Squash & Stretch,
## Natural Collision Rebound, Spring Recovery, Summer/Winter & Autumn/Spring Tests,
## Multi-FPS Spring Consistency, and Free-Drag / Support-Removal Preservation.

const SAVE_PATH := "user://test_soft_elastic_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SOFT_ELASTIC_FAIL: %s" % msg)


func _step_world(bc: BoardController, ticks: int, fps: float = 60.0) -> void:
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
		gm.set("state", save_cls.call("default_data", 1733570200))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController

	# =====================================================================
	# 1. Strength-Dependent Strain, Boundedness & Resting Gate + 30/60/120 FPS Spring Consistency
	# =====================================================================
	var fps_peaks: Array[float] = []
	for fps in [30.0, 60.0, 120.0]:
		var probe := BubbleEntity.new()
		probe.radius = 48.0
		root.add_child(probe)
		await process_frame
		# Below-threshold resting speed must produce ZERO deformation
		probe.apply_impact_deformation(Vector2.DOWN, AnimationConfig.IMPACT_DEFORM_MIN_SPEED - 10.0)
		_check(is_zero_approx(probe.get_impact_strain()) and is_zero_approx(probe.get_impact_peak_observed()),
			"Below-threshold speed must not deform bubble (fps=%.0f)" % fps)

		probe.apply_impact_deformation(Vector2(1.0, 1.0).normalized(), 320.0)
		var peak_obs := 0.0
		var settled_at := -1.0
		var steps := int(round(0.45 * fps))
		for s in steps:
			probe.call("_process", 1.0 / fps)
			peak_obs = maxf(peak_obs, probe.get_impact_strain())
			if s > int(0.18 * fps) and absf(probe.get_impact_strain()) < 0.002 and settled_at < 0.0:
				settled_at = float(s) / fps
		fps_peaks.append(peak_obs)
		_check(peak_obs >= 0.04 and peak_obs <= AnimationConfig.IMPACT_MAX_STRAIN + 0.002,
			"Medium impact peak bounded in soft range at %.0ffps (got %.4f)" % [fps, peak_obs])
		_check(settled_at > 0.0 and settled_at <= 0.36,
			"Spring settles smoothly within 0.36s at %.0ffps (settled=%.3fs)" % [fps, settled_at])
		_check(absf(probe.get_impact_axis().dot(Vector2(1.0, 1.0).normalized())) > 0.98,
			"Impact axis preserves diagonal collision normal at %.0ffps" % fps)
		probe.queue_free()
	_check(absf(fps_peaks[0] - fps_peaks[2]) <= 0.018,
		"Spring peak consistent across 30/60/120 FPS (peaks=%s)" % str(fps_peaks))

	# Proportionality across Gentle / Medium / Strong speeds
	var tier_peaks: Array[float] = []
	for spd in [95.0, 260.0, 540.0]:
		var te := BubbleEntity.new()
		te.radius = 48.0
		root.add_child(te)
		await process_frame
		te.apply_impact_deformation(Vector2.DOWN, float(spd))
		var tp := 0.0
		for _s in 16:
			te.call("_process", 1.0 / 60.0)
			tp = maxf(tp, te.get_impact_strain())
		tier_peaks.append(tp)
		te.queue_free()
	_check(tier_peaks[0] < tier_peaks[1] and tier_peaks[1] < tier_peaks[2],
		"Stronger impacts strictly yield greater deformation (%s)" % str(tier_peaks))
	_check(tier_peaks[2] <= AnimationConfig.IMPACT_MAX_STRAIN + 0.002,
		"Strongest impact stays bounded within limit (%.4f)" % tier_peaks[2])

	# =====================================================================
	# 2. Level 1 Floor Impact + Mandatory Summer -> Winter & Autumn -> Spring Tests
	# =====================================================================
	main.call("start_level", 0)
	var initial_four := bc._entities.values()
	var summer := _find_by_word(bc, "Apple")
	var winter := _find_by_word(bc, "Mango")
	var autumn := _find_by_word(bc, "Banana")
	var spring := _find_by_word(bc, "Orange")
	_check(summer != null and winter != null and autumn != null and spring != null, "Located Level 1 Fruits bubbles")
	for bid in bc._entities.keys():
		var extra_e: BubbleEntity = bc._entities[bid]
		if extra_e not in [summer, winter, autumn, spring]:
			bc._entities.erase(bid)
			extra_e.queue_free()
	_step_world(bc, 40)

	# Settle initial 4 bubbles and check vertical floor deformation & calm settle
	_step_world(bc, 150)
	_check(bc.is_board_settled(), "Level 1 initial 4 bubbles settle calmly")
	for ent_raw in bc._entities.values():
		var e := ent_raw as BubbleEntity
		_check(e.get_impact_peak_observed() > 0.025, "Initial spawn floor/pile impact recorded deformation on %d" % e.bubble_id)
		_check(absf(e.get_impact_strain()) < 0.001, "Settled bubble %d shows zero residual vibration" % e.bubble_id)

	# Resting calmness check (90 frames at rest must NEVER trigger spurious deformation)
	for ent_raw in bc._entities.values():
		(ent_raw as BubbleEntity).reset_impact_peak_observed()
	_step_world(bc, 90)
	for ent_raw in bc._entities.values():
		var e := ent_raw as BubbleEntity
		_check(is_zero_approx(e.get_impact_peak_observed()) and e.is_sleeping, "Resting bubble %d stays completely calm" % e.bubble_id)

	# Mandatory Summer -> Winter test across 3 heights (low / medium / high)
	var moves_start := int(bc.board["moves"])
	var bubbles_start: int = (bc.board["bubbles"] as Array).size()
	for height_offset in [145.0, 260.0, 420.0]:
		summer.reset_impact_peak_observed()
		winter.reset_impact_peak_observed()
		var drop_pt := Vector2(winter.position.x - winter.radius * 0.72, clampf(winter.position.y - float(height_offset), bc.play_bounds.position.y + 44.0, winter.position.y - 110.0))
		bc.call("_begin_pointer", bc.to_global(summer.position), 0)
		bc.call("_move_pointer", bc.to_global(drop_pt), 0)
		_step_world(bc, 4)
		bc.call("_end_pointer", bc.to_global(drop_pt), 0)

		var saw_rebound := false
		var min_after_hit := 9999.0
		var hit_seen := false
		var prev_vy := 0.0
		var max_strain_sw := 0.0
		var max_strain_win := 0.0
		var diag_ok := false
		for _t in 140:
			_step_world(bc, 1)
			max_strain_sw = maxf(max_strain_sw, absf(summer.get_impact_strain()))
			max_strain_win = maxf(max_strain_win, absf(winter.get_impact_strain()))
			if summer.position.distance_to(winter.position) <= (summer.radius + winter.radius) * 1.02:
				hit_seen = true
				var expected_n := (winter.position - summer.position).normalized()
				if absf(summer.get_impact_axis().dot(expected_n)) > 0.75:
					diag_ok = true
			if hit_seen and prev_vy > 40.0 and summer.velocity.y < -15.0:
				saw_rebound = true
			prev_vy = summer.velocity.y
			var labels := summer.get_word_labels()
			if not labels.is_empty():
				_check(is_zero_approx(labels[0].rotation), "Word label remains upright without rotation during Summer/Winter impact")
		var gs_sw := 0
		while not bc.is_board_settled() and gs_sw < 120:
			_step_world(bc, 1)
			gs_sw += 1
		_check(hit_seen, "Summer contacted Winter on height %.0f" % height_offset)
		_check(saw_rebound, "Summer exhibited natural elastic rebound off Winter/floor on height %.0f" % height_offset)
		_check(max_strain_sw >= 0.025 and max_strain_win >= 0.015, "Both Summer (%.3f) & Winter (%.3f) visibly deformed at height %.0f" % [max_strain_sw, max_strain_win, height_offset])
		_check(diag_ok, "Summer deformation aligned with diagonal Summer->Winter normal (height %.0f)" % height_offset)
		_check(int(bc.board["moves"]) == moves_start and bc.board["bubbles"].size() == bubbles_start,
			"Physical Summer/Winter collision caused zero auto-merge and zero move cost")
		_check(bc.is_board_settled() and absf(summer.get_impact_strain()) < 0.002, "Summer settled cleanly after rebound (height %.0f)" % height_offset)

	# Mandatory Autumn -> Spring test (keep Summer/Winter clear on opposite side so floor positions don't obstruct Autumn->Spring contact)
	summer.position = Vector2(bc.play_bounds.end.x - 18.0 - summer.radius, bc.play_bounds.end.y - 4.0 - summer.radius)
	winter.position = Vector2(summer.position.x - summer.radius * 2.1, bc.play_bounds.end.y - 4.0 - winter.radius)
	spring.position = Vector2(bc.play_bounds.position.x + 18.0 + spring.radius * 2.5, bc.play_bounds.end.y - 4.0 - spring.radius)
	for ce in [summer, winter, spring]:
		ce.velocity = Vector2.ZERO
		ce.wake()
	_step_world(bc, 20)
	autumn.reset_impact_peak_observed()
	spring.reset_impact_peak_observed()
	var as_side := -1.0 if spring.position.x > bc.play_bounds.get_center().x else 1.0
	var as_pt := Vector2(spring.position.x + as_side * spring.radius * 0.68, maxf(bc.play_bounds.position.y + 82.0, spring.position.y - 320.0))
	bc.call("_begin_pointer", bc.to_global(autumn.position), 0)
	bc.call("_move_pointer", bc.to_global(as_pt), 0)
	_step_world(bc, 4)
	bc.call("_end_pointer", bc.to_global(as_pt), 0)
	var as_rebound := false
	var as_hit := false
	var as_strain := 0.0
	var sp_strain := 0.0
	var as_prev_vy := 0.0
	for _t in 140:
		_step_world(bc, 1)
		as_strain = maxf(as_strain, absf(autumn.get_impact_strain()))
		sp_strain = maxf(sp_strain, absf(spring.get_impact_strain()))
		if autumn.position.distance_to(spring.position) <= (autumn.radius + spring.radius) * 1.02:
			as_hit = true
		if as_hit and as_prev_vy > 40.0 and autumn.velocity.y < -15.0:
			as_rebound = true
		as_prev_vy = autumn.velocity.y
	_check(as_hit and as_rebound and as_strain >= 0.03 and sp_strain >= 0.015,
		"Autumn->Spring produced soft elastic compression & rebound (hit=%s reb=%s a=%.3f s=%.3f)" % [str(as_hit), str(as_rebound), as_strain, sp_strain])
	_check(int(bc.board["moves"]) == moves_start and bc.board["bubbles"].size() == bubbles_start,
		"Autumn/Spring physical collision did not auto-merge")

	# =====================================================================
	# 3. Small Bubble Hitting Large Merged Bubble + Horizontal Collision
	# =====================================================================
	var merge1: Dictionary = MergeRuleEngine.merge(bc.board, spring.bubble_id, autumn.bubble_id)
	bc.call("_commit_valid_merge", spring.bubble_id, autumn.bubble_id, merge1)
	var merge2: Dictionary = MergeRuleEngine.merge(bc.board, spring.bubble_id, summer.bubble_id)
	bc.call("_commit_valid_merge", spring.bubble_id, summer.bubble_id, merge2)
	_step_world(bc, 90)
	_check(spring.radius > winter.radius * 1.15, "Merged 3-word bubble has larger mass/radius than single Winter")
	var winter_top := Vector2(spring.position.x + spring.radius * 0.45, bc.play_bounds.position.y + 52.0)
	var spring_pos_before := spring.position
	bc.call("_begin_pointer", bc.to_global(winter.position), 0)
	bc.call("_move_pointer", bc.to_global(winter_top), 0)
	_step_world(bc, 3)
	bc.call("_end_pointer", bc.to_global(winter_top), 0)
	var w_start := winter_top
	var gs_m := 0
	while not bc.is_board_settled() and gs_m < 260:
		_step_world(bc, 1)
		gs_m += 1
	_check(spring.position.distance_to(spring_pos_before) < winter.position.distance_to(w_start),
		"Larger merged bubble displaces less than smaller falling bubble")
	_check(bc.is_board_settled(), "Post-merge collision settles cleanly (%d ticks)" % gs_m)

	# =====================================================================
	# 4. Dense Pile (Level 32) Support Removal & Top Free Drop Preservation
	# =====================================================================
	main.call("start_level", 31)
	var gl2 := 0
	while not bc.is_board_settled() and gl2 < 260:
		_step_world(bc, 1)
		gl2 += 1
	var copper: BubbleEntity = null
	var best_deps := -1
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
		if deps > best_deps:
			best_deps = deps
			copper = cand
	var bronze: BubbleEntity = null
	for bid in bc._entities.keys():
		if copper != null and int(bid) != copper.bubble_id:
			var cand_b: BubbleEntity = bc._entities[bid]
			if cand_b != null and cand_b.is_interactable():
				bronze = cand_b
				break
	_check(copper != null and bronze != null and best_deps >= 1, "Located supported dense-pile bubble (deps=%d) and drop bubble in Level 32" % best_deps)
	if copper != null:
		var cop_y := copper.position.y
		var above_cop: Array[Dictionary] = []
		for bid in bc._entities.keys():
			if int(bid) == copper.bubble_id:
				continue
			var oe: BubbleEntity = bc._entities[bid]
			if oe.position.y < cop_y - 10.0 and absf(oe.position.x - copper.position.x) < copper.radius * 2.2:
				above_cop.append({"ent": oe, "y0": oe.position.y})
		bc.call("_begin_pointer", bc.to_global(copper.position), 0)
		bc.call("_move_pointer", bc.to_global(Vector2(bc.play_bounds.end.x - 80.0, bc.play_bounds.position.y + 120.0)), 0)
		_step_world(bc, 110)
		var max_drop := 0.0
		for item in above_cop:
			max_drop = maxf(max_drop, (item["ent"] as BubbleEntity).position.y - float(item["y0"]))
		_check(max_drop >= 18.0, "Copper support removal preserved: upper dependent descends while Copper held (dy=%.1f)" % max_drop)
		bc.call("_end_pointer", bc.to_global(Vector2(bc.play_bounds.end.x - 80.0, bc.play_bounds.position.y + 120.0)), 0)
		var g_rec := 0
		while not bc.is_board_settled() and g_rec < 220:
			_step_world(bc, 1)
			g_rec += 1

	if bronze != null:
		var b_moves := int(bc.board["moves"])
		var b_top := Vector2(bc.play_bounds.position.x + bc.play_bounds.size.x * 0.5, bc.play_bounds.position.y + 44.0)
		bronze.reset_impact_peak_observed()
		bc.call("_begin_pointer", bc.to_global(bronze.position), 0)
		bc.call("_move_pointer", bc.to_global(b_top), 0)
		_step_world(bc, 3)
		bc.call("_end_pointer", bc.to_global(b_top), 0)
		var g_br := 0
		while not bc.is_board_settled() and g_br < 260:
			_step_world(bc, 1)
			g_br += 1
		_check(bc.is_board_settled(), "Level 2 settles after Bronze top drop (%d ticks)" % g_br)
		_step_world(bc, 20)
		_check(int(bc.board["moves"]) == b_moves, "Bronze top release spends 0 moves")
		_check(bronze.position.y > b_top.y + 100.0 and bronze.get_impact_peak_observed() > 0.03,
			"Bronze falls into Level 2 pile with soft elastic deformation and settles cleanly")
		for id in bc._entities.keys():
			var e: BubbleEntity = bc._entities[id]
			_check(e.is_supported and absf(e.get_impact_strain()) < 0.002,
				"Level 2 bubble %d settled supported and calm" % int(id))

	print("SOFT_ELASTIC_TESTS passed=%d failed=%d" % [_passed, _failed])
	main.queue_free()
	await process_frame
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	if _failed == 0:
		print("SOFT_ELASTIC_OK")
	quit(1 if _failed > 0 else 0)
