extends SceneTree

## OpenGL 3.3 Visual Verification Capture across Fire & Ice Kingdom themes and Ocean/Heaven baseline.

var _out_dir: String = ""


func _initialize() -> void:
	var env_dir := OS.get_environment("KA_CAP_OUT")
	if env_dir != "":
		_out_dir = env_dir
	else:
		_out_dir = ProjectSettings.globalize_path("res://../reports/kingdom_object_appearance_fix/frames")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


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
		print("KA_SNAP ", tag, " -> ", path)


func _find_complete_set(bc: BoardController) -> Array:
	var by_set := {}
	for b in bc.board.get("bubbles", []):
		if str(b.get("form", "word")) == "capsule" or str(b.get("form", "word")) == "category_pop":
			continue
		var sid: String = str(b["set_id"])
		if not by_set.has(sid):
			by_set[sid] = []
		(by_set[sid] as Array).append(int(b["id"]))
	for k in by_set.keys():
		var arr: Array = by_set[k]
		if arr.size() >= 4:
			return arr
	return []


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_path := "user://ka_capture_isolated_save.json"
	if sm != null:
		sm.set("save_path", save_path)
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for item in ThemeCatalog.all_themes():
			all_ids.append(str(item["id"]))
		st["unlocked_themes"] = all_ids
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(0.25)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# Fire Kingdom non-prototype themes & merge stage
	for spec in [
		["fire_molten_caverns", 7, "01_fire_molten_caverns_l8"],
		["fire_phoenix_temple", 9, "02_fire_phoenix_temple_l10"],
		["fire_dragon_summit", 11, "03_fire_dragon_summit_l12"],
	]:
		gm.call("select_theme", str(spec[0]))
		main.call("start_level", int(spec[1]))
		modals.close_all()
		await _wait_rendered(1.05)
		await _snap(str(spec[2]))

	# Fire Molten Caverns 2-word + 3-word molten stone merge close-up
	gm.call("select_theme", "fire_molten_caverns")
	main.call("start_level", 7)
	modals.close_all()
	await _wait_rendered(0.95)
	var fg := _find_complete_set(bc)
	if fg.size() >= 4:
		bc._attempt_merge(int(fg[0]), int(fg[1]))
		await _wait_rendered(0.45)
		bc._attempt_merge(int(fg[0]), int(fg[2]))
		await _wait_rendered(0.45)
	await _snap("04_fire_molten_caverns_merged")

	# Ice Kingdom non-prototype themes & progressive merge colors
	for spec in [
		["ice_crystal_woods", 7, "05_ice_crystal_woods_l8"],
		["ice_glacier_palace", 9, "06_ice_glacier_palace_l10"],
		["ice_aurora_lake", 11, "07_ice_aurora_lake_l12"],
	]:
		gm.call("select_theme", str(spec[0]))
		main.call("start_level", int(spec[1]))
		modals.close_all()
		await _wait_rendered(1.05)
		await _snap(str(spec[2]))

	# Ice Crystal Woods progressive 2-word turquoise + 3-word lavender merge
	gm.call("select_theme", "ice_crystal_woods")
	main.call("start_level", 7)
	modals.close_all()
	await _wait_rendered(0.95)
	var ig1 := _find_complete_set(bc)
	if ig1.size() >= 4:
		bc._attempt_merge(int(ig1[0]), int(ig1[1]))
		await _wait_rendered(0.45)
		bc._attempt_merge(int(ig1[0]), int(ig1[2]))
		await _wait_rendered(0.45)
	# Merge a second pair so turquoise & lavender show simultaneously
	for b in bc.board.get("bubbles", []):
		if str(b.get("set_id", "")) != str(bc.board.get("bubbles")[0].get("set_id", "")) and str(b.get("form", "")) == "word":
			var sid2 := str(b["set_id"])
			var pair2 := []
			for b2 in bc.board.get("bubbles", []):
				if str(b2.get("set_id", "")) == sid2 and str(b2.get("form", "")) == "word":
					pair2.append(int(b2["id"]))
			if pair2.size() >= 2:
				bc._attempt_merge(int(pair2[0]), int(pair2[1]))
				await _wait_rendered(0.45)
			break
	await _snap("08_ice_crystal_woods_merged")

	# Ocean Pearl & Heaven Cloud preservation verification shots
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("start_level", 1)
	modals.close_all()
	await _wait_rendered(0.95)
	await _snap("09_ocean_coral_lagoon_pearls")

	gm.call("select_theme", "heaven_moon_palace")
	main.call("start_level", 1)
	modals.close_all()
	await _wait_rendered(0.95)
	await _snap("10_heaven_moon_palace_clouds")

	main.queue_free()
	await _wait_rendered(0.1)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	print("KINGDOM_APPEARANCE_CAPTURE_DONE")
	quit(0)
