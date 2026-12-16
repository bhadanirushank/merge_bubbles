extends SceneTree

## OpenGL 3.3 Movie Maker QA showcase for Fire Kingdom Level 8 resting rock stability:
## 1) Merges Moose+Deer & Violin+Flute+Drum, clears Body Parts, arranges the 5-rock bottom row.
## 2) Lets them drop & settle naturally, then leaves them untouched for 8s (rock steady, glowing lava cracks).
## 3) Drags Skunk upward to verify immediate waking & natural gravity fall of wedged neighbors.

const SAVE_PATH := "user://qa_rock_stability_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _drag_merge(bc: BoardController, id_a: int, id_b: int, steps: int = 8) -> void:
	var ea := bc.get_bubble_entity(id_a)
	var eb := bc.get_bubble_entity(id_b)
	if ea == null or eb == null:
		return
	bc.call("_begin_pointer", bc.to_global(ea.position), 0)
	for s in steps:
		var p := ea.position.lerp(eb.position, float(s + 1) / float(steps))
		bc.call("_move_pointer", bc.to_global(p), 0)
		await process_frame
	bc.call("_end_pointer", bc.to_global(eb.position), 0)
	await _wait_frames(14)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
		st["selected_mascot"] = "mascot_fire_dragon"
		st["music"] = false
		st["sfx"] = true
		gm.set("state", st)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var app := packed.instantiate()
	root.add_child(app)
	await _wait_frames(12)

	var bc: BoardController = app.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = app.get_node("UILayer/Modals") as Modals
	app.call("start_level", 7) # Level 8
	modals.close_all()
	await _wait_frames(45)

	# Perform Body Parts 4/4 clear, then Moose+Deer and Violin+Flute+Drum merges
	await _drag_merge(bc, 9, 10, 6)
	await _drag_merge(bc, 9, 11, 6)
	await _drag_merge(bc, 9, 12, 6)
	await _wait_frames(65)
	await _drag_merge(bc, 2, 4, 8)
	await _drag_merge(bc, 8, 7, 8)
	await _drag_merge(bc, 8, 6, 8)
	await _wait_frames(35)

	# Position the exact 5-rock crowded bottom row and let it settle cleanly
	var order := [1, 5, 2, 3, 8]
	var x := bc.play_bounds.position.x + 6.0 + 48.0
	for idx in order.size():
		var ent: BubbleEntity = bc.get_bubble_entity(int(order[idx]))
		if ent != null:
			ent.position = Vector2(minf(x, bc.play_bounds.end.x - 6.0 - ent.radius), bc.play_bounds.end.y - 4.0 - ent.radius - 3.0)
			ent.velocity = Vector2.ZERO
			ent.wake()
			if idx + 1 < order.size():
				var next_e := bc.get_bubble_entity(int(order[idx + 1]))
				var nr := next_e.radius if next_e != null else 48.0
				x += (ent.radius + nr) * 0.985

	# Wait for settle + save settled snapshot frame + hold 7 seconds completely untouched
	for _i in 60:
		await process_frame
	var rep_dir := ProjectSettings.globalize_path("res://../reports/rock_resting_stability")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	await RenderingServer.frame_post_draw
	var settled_img := root.get_texture().get_image()
	if settled_img != null:
		settled_img.save_png(rep_dir.path_join("after_settled_t0.png"))

	await _wait_frames(120) # +4.0s
	await RenderingServer.frame_post_draw
	var hold_img := root.get_texture().get_image()
	if hold_img != null:
		hold_img.save_png(rep_dir.path_join("after_settled_t4.png"))

	await _wait_frames(90) # +3.0s more (7s total untouched)

	# Drag Skunk out of the row to verify immediate wake & natural fall
	var skunk: BubbleEntity = bc.get_bubble_entity(3)
	if skunk != null:
		bc.call("_begin_pointer", bc.to_global(skunk.position), 0)
		var drop_p := Vector2(bc.play_bounds.get_center().x, bc.play_bounds.position.y + 120.0)
		for s in 12:
			bc.call("_move_pointer", bc.to_global(skunk.position.lerp(drop_p, float(s + 1) / 12.0)), 0)
			await process_frame
		bc.call("_end_pointer", bc.to_global(drop_p), 0)
		await _wait_frames(60)
	await RenderingServer.frame_post_draw
	var wake_img := root.get_texture().get_image()
	if wake_img != null:
		wake_img.save_png(rep_dir.path_join("after_support_removed.png"))

	app.queue_free()
	await _wait_frames(4)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_ROCK_STAB_CAPTURE_OK")
	quit(0)
