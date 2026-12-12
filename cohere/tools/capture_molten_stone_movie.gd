extends SceneTree

## Deterministic 15-second (450 frames @ 30 FPS) Movie Maker showcase of Ember Valley Molten Stones:
## Demonstrates falling + collisions, smooth dragging, invalid red scorch rejection,
## Stage 1->2->3->4 consecutive merges, glowing Magma Core transform, and final volcanic stone shatter!

const CAPTURE_SAVE_PATH := "user://qa_molten_movie_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for _i in count:
		await process_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", CAPTURE_SAVE_PATH)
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
		st["coins"] = 2500
		st["hearts"] = 5
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)

	# 1. Start Level 2 (rich 2-category pile cleanly unblocked by Level 1 intro) on Ember Valley
	main.call("start_level", 1)
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	await _wait_frames(75) # 2.5s: falling + collisions + settling

	# Find 2 distinct sets for invalid vs valid demonstration
	var by_set := {}
	for b in bc.board["bubbles"]:
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	var keys: Array = by_set.keys()
	var g0: Array = by_set[keys[0]]
	var g1: Array = by_set[keys[1]] if keys.size() > 1 else g0

	# 2. Invalid merge demonstration + visual stone hover lift (red scorch + rejection sparks)
	var drag_ent := bc._entities.get(int(g0[0])) as BubbleEntity
	if drag_ent != null:
		drag_ent.set_dragging(true)
		drag_ent.position += Vector2(18.0, -36.0)
		await _wait_frames(22)
		drag_ent.release_free(Vector2(-10.0, 60.0))
		await _wait_frames(20)
	if keys.size() >= 2:
		bc._attempt_merge(int(g0[0]), int(g1[0]))
		await _wait_frames(40) # 1.3s to observe red scorch & recovery

	# 3. Valid consecutive merges: Stage 1 -> Awakened Stage 2 -> Charged Stage 3 -> Magma Core Stage 4 -> Shatter!
	var keep := int(g0[0])
	for i in range(1, g0.size()):
		bc._attempt_merge(keep, int(g0[i]))
		await _wait_frames(38 if i < g0.size() - 1 else 65) # Extra frames at Stage 4 to showcase shatter & settling!

	# Remaining frames to reach smooth >= 15.5s showing cascading stones settling
	await _wait_frames(170)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("MOLTEN_STONE_MOVIE_DONE")
	quit(0)
