extends SceneTree

## Audible Movie Maker showcase for Fire Kingdom Molten Stone volcanic SFX:
## Demonstrates falling rock collisions/landings, rock pickup & release, invalid stone knock,
## Stage 1 (2-word) light stone fusion, Stage 2 (3-word) medium volcanic fusion,
## 4-word lock-in, synchronized volcanic cracking, final rock destruction & falling debris.

const QA_SAVE_PATH := "user://qa_molten_stone_audio_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _find_match_group(bc: BoardController) -> Dictionary:
	var by_set := {}
	for b in bc.board.get("bubbles", []):
		var bd := b as Dictionary
		var sid := str(bd["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(bd["id"]))
	return by_set


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", QA_SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
		st["selected_mascot"] = "mascot_fire_dragon"
		st["coins"] = 2500
		st["hearts"] = 5
		st["music"] = true
		st["sfx"] = true
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(4)
	main.call("start_level", 1)
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	await _wait_frames(80)

	var by_set := _find_match_group(bc)
	var keys := by_set.keys()
	var g0: Array = by_set[keys[0]]
	var g1: Array = by_set[keys[1]] if keys.size() > 1 else g0

	# 1. Pickup & free drop -> stone_grab + rock falling collision + stone_land
	var lift_ent := bc.get_bubble_entity(int(g0[0]))
	if lift_ent != null:
		bc.call("_begin_pointer", bc.to_global(lift_ent.position), 0)
		await _wait_frames(12)
		var drop_pos := Vector2(bc.play_bounds.position.x + 88.0, bc.play_bounds.position.y + 88.0)
		bc.call("_move_pointer", bc.to_global(drop_pos), 0)
		await _wait_frames(12)
		bc.call("_end_pointer", bc.to_global(drop_pos), 0)
		await _wait_frames(44)

	# 2. Incorrect merge attempt -> blunt stone knock (stone_reject) + red scorch rejection
	var diff_a := bc.get_bubble_entity(int(g0[0]))
	var diff_b := bc.get_bubble_entity(int(g1[0]))
	if diff_a != null and diff_b != null:
		bc.call("_begin_pointer", bc.to_global(diff_a.position), 0)
		await _wait_frames(10)
		bc.call("_move_pointer", bc.to_global(diff_b.position), 0)
		await _wait_frames(12)
		bc.call("_end_pointer", bc.to_global(diff_b.position), 0)
		await _wait_frames(45)

	# 3. Progressive merges: Stage 1 (2w) -> Stage 2 (3w) -> Stage 3/4 (4w -> crack -> shatter + debris!)
	var keep_id := int(g0[0])
	for idx in range(1, g0.size()):
		var src_ent := bc.get_bubble_entity(int(g0[idx]))
		var dst_ent := bc.get_bubble_entity(keep_id)
		if src_ent != null and dst_ent != null:
			bc.call("_begin_pointer", bc.to_global(src_ent.position), 0)
			await _wait_frames(8)
			bc.call("_move_pointer", bc.to_global(dst_ent.position), 0)
			await _wait_frames(10)
			bc.call("_end_pointer", bc.to_global(dst_ent.position), 0)
		else:
			bc._attempt_merge(keep_id, int(g0[idx]))
		await _wait_frames(40 if idx < g0.size() - 1 else 135)

	# Remaining rocks settle naturally under gravity
	await _wait_frames(75)
	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))
	print("MOLTEN_STONE_MOVIE_DONE")
	quit(0)
