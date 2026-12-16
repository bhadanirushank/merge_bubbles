extends SceneTree

## OpenGL 3.3 Visual Capture for Gameplay HUD (incl. adaptive board sizing across sparse/medium/dense levels)
## and Adventure Map Elemental Compass HUD across phone and tablet viewports.

var _out_dir: String = ""


func _initialize() -> void:
	var env_dir := OS.get_environment("HUD_CAP_OUT")
	_out_dir = env_dir if env_dir != "" else ProjectSettings.globalize_path("res://../reports/hud_compass_redesign/before")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


func _set_res(w: int, h: int) -> void:
	root.size = Vector2i(w, h)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(w, h)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for _i in 4:
		await process_frame


func _wait_rendered(secs: float = 0.35) -> void:
	await create_timer(secs).timeout
	for _i in 4:
		await process_frame


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		var path := _out_dir.path_join("%s.png" % tag)
		img.save_png(path)
		print("HUD_SNAP ", tag)


func _run() -> void:
	await _set_res(540, 960)
	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_path := "user://qa_hud_compass_save.json"
	if sm != null:
		sm.set("save_path", save_path)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["coins"] = 2125
		st["hearts"] = 4
		st["current_level_index"] = 12
		st["completed_levels"] = {"0": 1, "1": 1, "2": 1}
		st["level_stars"] = {"0": 3, "1": 3, "2": 2}
		st["boosters"] = {"link": 2, "lightbulb": 0, "compass": 1}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 3, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(0.15)
	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var hud: GameHUD = main.get_node("UILayer/GameHUD") as GameHUD

	# 1. Early Level 1 (8 words, Ocean Coral Lagoon)
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("start_level", 0)
	modals.close_all()
	await _wait_rendered(1.05)
	await _snap("01_gameplay_ocean_l1")

	# 2. Fire Level 8 (12 words, 1 category popped + streak active + unlocked/charged boosters for HUD showcase)
	gm.call("select_theme", "fire_molten_caverns")
	var st_u: Dictionary = gm.get("state")
	st_u["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true}
	gm.set("state", st_u)
	gm.call("emit_all")
	main.call("start_level", 7)
	modals.close_all()
	await _wait_rendered(1.05)
	var by_set := {}
	for b in bc.board.get("bubbles", []):
		if str(b.get("form", "word")) == "word":
			var sid := str(b["set_id"])
			if not by_set.has(sid):
				by_set[sid] = []
			(by_set[sid] as Array).append(int(b["id"]))
	for sid_k in by_set.keys():
		var g: Array = by_set[sid_k]
		if g.size() >= 4:
			bc._attempt_merge(int(g[0]), int(g[1]))
			await _wait_rendered(0.20)
			bc._attempt_merge(int(g[0]), int(g[2]))
			await _wait_rendered(0.20)
			bc._attempt_merge(int(g[0]), int(g[3]))
			await _wait_rendered(2.35)
			break
	await _snap("02_gameplay_fire_l8")

	# 3. Ice Level 12 (12 words + Chain Lock + Capsule, Crystal Woods)
	gm.call("select_theme", "ice_crystal_woods")
	main.call("start_level", 11)
	modals.close_all()
	await _wait_rendered(1.05)
	await _snap("03_gameplay_ice_l12")

	# 4. Heaven Level 60 (Advanced 16+ objects, Cloud Garden)
	gm.call("select_theme", "heaven_cloud_garden")
	main.call("start_level", 59)
	modals.close_all()
	await _wait_rendered(1.15)
	await _snap("04_gameplay_heaven_l60")

	# 5. Tablet Gameplay (800x1280, Fire L8)
	await _set_res(800, 1280)
	gm.call("select_theme", "fire_ember_valley")
	main.call("start_level", 7)
	modals.close_all()
	hud.apply_safe_area(root)
	await _wait_rendered(1.05)
	await _snap("05_gameplay_tablet_fire_l8")

	# 6-9. Adventure Map KingdomTrailView (Phone & Tablet, multiple kingdom tabs)
	await _set_res(540, 960)
	main.call("show_kingdom_trail", "all", 13)
	await _wait_rendered(0.45)
	await _snap("06_map_trail_all")

	var kt := main.get("_kingdom_trail_view") as KingdomTrailView
	kt.set_kingdom_filter("fire")
	await _wait_rendered(0.35)
	await _snap("07_map_trail_fire")

	kt.set_kingdom_filter("heaven")
	await _wait_rendered(0.35)
	await _snap("08_map_trail_heaven")

	await _set_res(800, 1280)
	kt.set_kingdom_filter("ocean")
	kt.apply_safe_area(root)
	await _wait_rendered(0.40)
	await _snap("09_map_trail_tablet")

	main.queue_free()
	await _wait_rendered(0.08)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("HUD_AND_COMPASS_CAPTURE_DONE")
	quit(0)
