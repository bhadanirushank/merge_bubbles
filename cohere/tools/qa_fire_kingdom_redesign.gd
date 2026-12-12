extends SceneTree
## Render every Fire theme in the real game with a disposable QA save.
const SAVE := "user://qa_fire_redesign_save.json"

func _initialize() -> void:
	call_deferred("_run")

func _wait_frame() -> void:
	await create_timer(0.20).timeout
	await process_frame
	await RenderingServer.frame_post_draw

func _run() -> void:
	root.size = Vector2i(540, 960)
	root.content_scale_size = Vector2i(540, 960)
	var sm := root.get_node_or_null("SaveManager")
	var gm := root.get_node_or_null("GameManager")
	if sm == null or gm == null:
		quit(1)
		return
	sm.set("save_path", SAVE)
	var state: Dictionary = load("res://scripts/services/save_manager.gd").call("default_data", int(Time.get_unix_time_from_system()))
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))
	state["unlocked_themes"] = all_ids
	gm.set("state", state)
	gm.call("emit_all")
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frame()
	main.call("start_level", 4)
	await create_timer(1.5).timeout
	var sheet := Image.create(1080, 960, false, Image.FORMAT_RGB8)
	var idx := 0
	for t in ThemeCatalog.all_themes():
		if t["kingdom"] != "fire":
			continue
		gm.call("select_theme", t["id"])
		await _wait_frame()
		var img := root.get_texture().get_image()
		if img == null or img.is_empty():
			quit(2)
			return
		img.convert(Image.FORMAT_RGB8)
		img.resize(270, 480, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((idx % 4) * 270, int(idx / 4) * 480))
		idx += 1
		print("FIRE_GAME_RENDER ", t["id"])
	var report_dir := ProjectSettings.globalize_path("res://../reports/fire_kingdom_redesign")
	if sheet.save_png(report_dir.path_join("fire_gameplay_contact_sheet.png")) != OK:
		quit(3)
		return
	main.call("show_home")
	await _wait_frame()
	var modals := main.get_node("UILayer/Modals") as Modals
	modals.show_themes_modal()
	await _wait_frame()
	var fire_filter := modals.find_child("FilterBtn_fire", true, false) as Button
	if fire_filter != null:
		fire_filter.emit_signal("pressed")
		await _wait_frame()
		root.get_texture().get_image().save_png(report_dir.path_join("fire_gallery.png"))
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("FIRE_GAME_RENDER_OK count=", idx)
	quit(0 if idx == 8 else 4)
