extends SceneTree

## Audible OpenGL 3.3 Movie Maker Verification for Frost Valley Rounded Ice Blocks:
## Demonstrates 12 random natural shapes, uniform Stage 1 icy blue, invalid red reject knock,
## Stage 2 turquoise fusion, Stage 3 purple fusion, Stage 4 golden-white crack & shatter,
## with full audible 48 kHz ice audio.

const CAP_SAVE := "user://qa_ice_restore_movie.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(cnt: int) -> void:
	for _i in cnt:
		await process_frame


func _find_match_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bs: Array = bc.board.get("bubbles", [])
	for i in bs.size():
		var b1 := bs[i] as Dictionary
		if str(b1.get("form", "")) in ["category_pop", "subcat_transform"]:
			continue
		var e1 := bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bs.size()):
			var b2 := bs[j] as Dictionary
			if str(b1["set_id"]) != str(b2["set_id"]) or str(b2.get("form", "")) in ["category_pop", "subcat_transform"]:
				continue
			var e2 := bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _find_diff_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bs: Array = bc.board.get("bubbles", [])
	for i in bs.size():
		var b1 := bs[i] as Dictionary
		var e1 := bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bs.size()):
			var b2 := bs[j] as Dictionary
			if str(b1["set_id"]) == str(b2["set_id"]):
				continue
			var e2 := bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _drag(bc: BoardController, drag_e: BubbleEntity, target_e: BubbleEntity) -> void:
	var p0 := drag_e.position
	var p1 := target_e.position
	bc.call("_begin_pointer", bc.to_global(p0), 0)
	await _wait_frames(3)
	for s in range(1, 7):
		bc.call("_move_pointer", bc.to_global(p0.lerp(p1, float(s) / 6.0)), 0)
		await _wait_frames(2)
	bc.call("_end_pointer", bc.to_global(p1), 0)


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var am := root.get_node_or_null("/root/AudioManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if sm != null:
		sm.set("save_path", CAP_SAVE)
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "ice_frost_valley"
		st["selected_mascot"] = "mascot_ice_penguin"
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")
	if am != null:
		am.call("apply_settings", false, true) # Clean SFX-focused capture without background music drowning SFX

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(6)
	main.call("start_level", 1)
	await _wait_frames(42)

	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# Invalid knock (red flash + ice knock SFX)
	var dp := _find_diff_pair(bc)
	if dp.size() == 2:
		await _drag(bc, dp[0], dp[1])
	await _wait_frames(22)

	# Full 4-stage progressive merge sequence -> Stage 2 Turquoise -> Stage 3 Purple -> Stage 4 Gold-White Shatter
	var fp := _find_match_pair(bc)
	if fp.size() == 2:
		var keep_id := fp[1].bubble_id
		var set_k := fp[1].set_id
		await _drag(bc, fp[0], fp[1])
		await _wait_frames(28)

		for st_idx in [3, 4]:
			var keep_e := bc.get_bubble_entity(keep_id)
			var next_e: BubbleEntity = null
			for b in bc.board.get("bubbles", []):
				var bd := b as Dictionary
				if int(bd["id"]) != keep_id and str(bd["set_id"]) == set_k:
					next_e = bc.get_bubble_entity(int(bd["id"]))
					break
			if keep_e != null and next_e != null:
				await _drag(bc, next_e, keep_e)
				await _wait_frames(30 if st_idx == 3 else 62)

	main.queue_free()
	await _wait_frames(4)
	if FileAccess.file_exists(CAP_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAP_SAVE))
	print("ICE_RESTORE_MOVIE_DONE")
	quit(0)
