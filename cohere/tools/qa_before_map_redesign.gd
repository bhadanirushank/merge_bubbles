extends SceneTree

## Captures clean BEFORE visual baseline screenshots of the current Adventure Trail
## across Ocean, Fire, Ice, and Heaven before visual redesign.

const SAVE_PATH := "user://qa_before_map_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 12) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _snap(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(abs_path)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var before_dir := ProjectSettings.globalize_path("res://../reports/adventure_map_visual_redesign/before")
	DirAccess.make_dir_recursive_absolute(before_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	st["current_level_index"] = 104
	st["highest_unlocked_index"] = 104
	for ln in range(1, 105):
		st["completed_levels"][str(ln)] = true
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(10)

	app.call("show_kingdom_trail", "ocean", 4)
	await _wait_rendered(12)
	await _snap(before_dir.path_join("before_ocean_trail_early.png"))

	app.call("show_kingdom_trail", "fire", 125)
	await _wait_rendered(12)
	await _snap(before_dir.path_join("before_fire_trail.png"))

	app.call("show_kingdom_trail", "ice", 155)
	await _wait_rendered(12)
	await _snap(before_dir.path_join("before_ice_trail.png"))

	app.call("show_kingdom_trail", "heaven", 185)
	await _wait_rendered(12)
	await _snap(before_dir.path_join("before_heaven_trail.png"))

	app.queue_free()
	await _wait_rendered(4)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("BEFORE_BASELINES_DONE")
	quit(0)
