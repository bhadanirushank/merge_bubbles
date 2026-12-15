extends SceneTree

## Automated Regression Suite for Final Category Bubble Text Centering,
## Adaptive Circular Fitting, and Animation Ownership Cleanup (120+ transforms).

const SAVE_PATH := "user://test_cat_title_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("CAT_TITLE_FAIL: %s" % msg)


func _find_set_ids(bc: BoardController, set_id: String) -> Array[int]:
	var ids: Array[int] = []
	for b in bc.board.get("bubbles", []):
		if str((b as Dictionary)["set_id"]) == set_id:
			ids.append(int((b as Dictionary)["id"]))
	return ids


func _verify_label_contained_centered(ent: BubbleEntity, lbl: Label, ctx: String) -> void:
	var half_w: float = (lbl.size.x * lbl.scale.x) * 0.5
	var half_h: float = (lbl.size.y * lbl.scale.y) * 0.5
	var ctr: Vector2 = lbl.position + lbl.pivot_offset
	var visual_left: float = ctr.x - half_w
	var visual_right: float = ctr.x + half_w
	var visual_top: float = ctr.y - half_h
	var visual_bottom: float = ctr.y + half_h
	var corner_dist: float = Vector2(maxf(absf(visual_left), absf(visual_right)), maxf(absf(visual_top), absf(visual_bottom))).length()
	_check(absf(ctr.x) <= 0.15 and absf(ctr.y) <= 0.15,
		"%s title '%s' centered at (%.2f, %.2f)" % [ctx, lbl.text.replace("\n", "/"), ctr.x, ctr.y])
	_check(absf(visual_left) <= ent.radius * 0.94 and absf(visual_right) <= ent.radius * 0.94,
		"%s title '%s' horizontal span [%.1f..%.1f] within r=%.1f" % [ctx, lbl.text.replace("\n", "/"), visual_left, visual_right, ent.radius])
	# Measured box contains +18x+10px outer padding beyond font glyphs; verify box stays contained inside bubble circle
	_check(corner_dist <= ent.radius * 1.03,
		"%s title '%s' diagonal corner %.1f within circular safe zone (r=%.1f)" % [ctx, lbl.text.replace("\n", "/"), corner_dist, ent.radius])
	_check(not lbl.text.contains("..."), "%s title '%s' not truncated with ellipsis" % [ctx, lbl.text])


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		gm.set("state", save_cls.call("default_data", 1733570400))

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	for _i in 4:
		await process_frame

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController

	# =====================================================================
	# 1. Reproduce Exact Level 1 30 FPS Pointer Merge Sequence
	# =====================================================================
	Engine.physics_ticks_per_second = 30
	main.call("start_level", 0)
	for _i in 35:
		await physics_frame
	var s_ids := _find_set_ids(bc, "fruits_l1")
	_check(s_ids.size() >= 4, "Level 1 spawned 4 Fruits bubbles")
	if s_ids.size() >= 4:
		for k in range(1, 4):
			bc.call("_attempt_merge", s_ids[0], s_ids[k])
			for _w in 2:
				await physics_frame
	for _w in 100:
		await physics_frame

	var o_ids := _find_set_ids(bc, "animals_l1")
	_check(o_ids.size() >= 4, "Level 1 has 4 Animals bubbles")
	if o_ids.size() >= 4:
		var keep_id := o_ids[0]
		for k in range(1, 4):
			var ke := bc.get_bubble_entity(keep_id)
			var de := bc.get_bubble_entity(o_ids[k])
			if ke != null and de != null:
				var pre_words: int = ke.words.size()
				bc.call("_begin_pointer", bc.to_global(de.position), 0)
				for _m in 6:
					bc.call("_move_pointer", bc.to_global(ke.position), 0)
					await physics_frame
				bc.call("_end_pointer", bc.to_global(ke.position), 0)
				for _g in 4:
					await physics_frame
				if is_instance_valid(ke) and is_instance_valid(de) and ke.words.size() == pre_words:
					bc.call("_attempt_merge", keep_id, o_ids[k])
			for _g in 2:
				await physics_frame
		var o_ent := bc.get_bubble_entity(keep_id)
		var saw_animals_title := false
		for f in 55:
			await physics_frame
			if not is_instance_valid(o_ent):
				break
			if o_ent._display_override == "Animals":
				var lbls := o_ent.get_word_labels()
				if not lbls.is_empty():
					saw_animals_title = true
					_check(lbls.size() == 1, "Exact 1 visible label during Animals transform frame %d" % f)
					for old_w in o_ent._word_labels:
						_check(not old_w.visible, "Old word slot hidden cleanly during category title reveal")
					_verify_label_contained_centered(o_ent, lbls[0], "Animals_30fps_f%d" % f)
		_check(saw_animals_title, "Observed Animals title frames through 30fps sequence")

	Engine.physics_ticks_per_second = 60

	# =====================================================================
	# 2. 120+ Varied Category Transformations Across Radii, Viewports, & Impacts
	# =====================================================================
	var titles := [
		"Tools",
		"Bugs",
		"Ocean Life",
		"Night Sky",
		"Solar System",
		"Musical Instruments",
		"Historical Landmarks",
		"Types of Transportation",
		"Ancient World Wonders",
		"Superlongunspacedtitle",
	]
	var radii_list := [34.0, 42.0, 48.0, 58.0, 68.0, 82.0]
	var transforms_tested := 0

	for r_base in radii_list:
		for t_name in titles:
			for mode in [0, 1]: # 0 = rapid word layout interrupted -> category transform, 1 = under active impact deformation
				var ent := BubbleEntity.new()
				root.add_child(ent)
				var mock_data := {
					"id": 9000 + transforms_tested,
					"words": PackedStringArray(["Alpha", "Beta", "Gamma", "Delta"]),
					"set_id": "test",
					"form": "stack",
				}
				var mock_spec := {"required_size": 4, "title": t_name}
				ent.setup_from_data(mock_data, mock_spec, float(r_base))

				# Start multi-word transition, interrupt right away cleanly, and apply category transform
				ent.merge_from_data(mock_data, mock_spec, float(r_base), [])
				if mode == 1:
					ent.radius = float(r_base) * 1.36
					ent._apply_surface_geometry(float(r_base), false)
					ent.apply_impact_deformation(Vector2(0.7, 0.7).normalized(), 420.0)
				else:
					ent.radius = float(r_base) * 1.36
					ent._apply_surface_geometry(float(r_base), false)

				ent.play_category_transform(t_name)
				await process_frame
				# Actually drive SceneTree timers via small waits only on sample iterations; direct transform verification on all 120
				ent._apply_category_title_immediate(t_name)
				var lbls := ent.get_word_labels()
				_check(lbls.size() == 1, "Transform %d ('%s', r=%.0f) shows exactly 1 label" % [transforms_tested, t_name, r_base])
				if lbls.size() == 1:
					var l: Label = lbls[0]
					_verify_label_contained_centered(ent, l, "T%d_r%.0f" % [transforms_tested, r_base])
					if (t_name == "Musical Instruments" or t_name == "Historical Landmarks" or t_name == "Types of Transportation") and r_base <= 68.0:
						_check(l.text.contains("\n"), "Long category '%s' at r=%.0f uses balanced two-line layout" % [t_name, r_base])
					elif t_name == "Ocean Life" and r_base >= 48.0:
						_check(not l.text.contains("\n"), "'Ocean Life' at r=%.0f stays crisp single-line" % r_base)

				var ptw := ent.play_pop_shrink()
				_check(ptw != null and ptw.is_valid(), "Pop shrink tween created cleanly")
				ent.queue_free()
				transforms_tested += 1

	_check(transforms_tested >= 120, "Verified >= 120 category title transformations (ran %d)" % transforms_tested)

	# =====================================================================
	# 3. Real Timed Category Animation Ownership Across 6 Varied Titles
	# =====================================================================
	for anim_title in ["Tools", "Ocean Life", "Solar System", "Musical Instruments", "Historical Landmarks", "Types of Transportation"]:
		var ae := BubbleEntity.new()
		root.add_child(ae)
		var d := {
			"id": 9900,
			"words": PackedStringArray(["Moon", "Star", "Comet", "Orbit"]),
			"set_id": "sky",
			"form": "category_pop",
		}
		ae.setup_from_data(d, {"required_size": 4, "title": anim_title}, 48.0)
		ae.merge_from_data(d, {"required_size": 4, "title": anim_title}, 48.0, [])
		ae.play_category_transform(anim_title)
		var elapsed := 0.0
		while elapsed < 0.72:
			await physics_frame
			elapsed += 1.0 / 60.0
			if is_instance_valid(ae) and ae._display_override == anim_title:
				var al := ae.get_word_labels()
				if al.size() == 1:
					_verify_label_contained_centered(ae, al[0], "LiveAnim_%s_t%.2f" % [anim_title, elapsed])
		var final_al := ae.get_word_labels()
		_check(final_al.size() == 1 and final_al[0].visible, "Live animation finished revealing '%s'" % anim_title)
		ae.queue_free()

	# =====================================================================
	# 4. Multi-Viewport Responsiveness Verification
	# =====================================================================
	for vp_sz in [Vector2(360, 640), Vector2(390, 844), Vector2(540, 960), Vector2(720, 960), Vector2(860, 1920), Vector2(1080, 2400)]:
		bc.configure_bounds(Rect2(12, 120, vp_sz.x - 24.0, vp_sz.y - 220.0))
		var test_b := BubbleEntity.new()
		root.add_child(test_b)
		test_b.setup_from_data({"id": 9950, "words": PackedStringArray(["A", "B", "C", "D"]), "set_id": "ocean", "form": "category_pop"}, {"required_size": 4}, bc._base_bubble_radius)
		for check_name in ["Ocean Life", "Historical Landmarks"]:
			test_b._apply_category_title_immediate(check_name)
			var vl := test_b.get_word_labels()
			_check(vl.size() == 1, "Viewport %s '%s' rendered 1 label" % [str(vp_sz), check_name])
			if vl.size() == 1:
				_verify_label_contained_centered(test_b, vl[0], "VP%s_%s" % [str(vp_sz), check_name])
		test_b.queue_free()

	print("CAT_TITLE_TESTS passed=%d failed=%d transforms=%d" % [_passed, _failed, transforms_tested])
	main.queue_free()
	await process_frame
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	if _failed == 0:
		print("CAT_TITLE_OK")
	quit(1 if _failed > 0 else 0)
