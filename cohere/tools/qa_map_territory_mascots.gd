extends SceneTree

## OpenGL 3.3 Visual QA for Adventure Map Territory-Specific Animal Assignment:
## Verifies that Coral Lagoon (Octopus), Ember Valley (Baby Fire Dragon),
## Frost Valley (Baby Penguin), Molten Caverns Preview (Magma Turtle),
## World Map Drawer, and Cross-Territory Transition render territory mascots
## regardless of globally selected theme.

const QA_SAVE := "user://qa_map_terr_mascots_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	await create_timer(maxf(float(frames) / 60.0, 0.04)).timeout
	for _i in 3:
		await process_frame


func _snap(abs_path: String = "") -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _build_sheet(imgs: Array[Image], cols: int, tw: int, th: int, pad: int, bg: Color, out_p: String) -> void:
	var rows := int(ceili(float(imgs.size()) / float(cols)))
	var w := cols * tw + (cols + 1) * pad
	var h := rows * th + (rows + 1) * pad
	var canvas := Image.create(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(bg)
	for i in imgs.size():
		if imgs[i] == null:
			continue
		var tile := imgs[i].duplicate() as Image
		tile.resize(tw, th, Image.INTERPOLATE_BILINEAR)
		var r := i / cols
		var c := i % cols
		canvas.blit_rect(tile, Rect2i(0, 0, tw, th), Vector2i(pad + c * (tw + pad), pad + r * (th + pad)))
	canvas.save_png(out_p)


func _run() -> void:
	var rep_dir := ProjectSettings.globalize_path("res://../reports/adventure_map_territory_mascots")
	DirAccess.make_dir_recursive_absolute(rep_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if sm != null:
		sm.set("save_path", QA_SAVE)

	var st: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))
	st["unlocked_themes"] = all_ids
	var done_dict := {}
	for i in range(1, 130):
		done_dict[str(i)] = true
	st["completed_levels"] = done_dict
	st["current_level_index"] = 0
	st["highest_unlocked_index"] = 130
	st["coins"] = 2500
	gm.set("state", st)
	gm.call("emit_all")

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var shots: Array[Image] = []

	# 1. Level 1 Coral Lagoon (Octopus) while global theme == heaven_moon_palace
	gm.call("select_theme", "heaven_moon_palace")
	st["current_level_index"] = 0
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", 1)
	await _wait_rendered(16)
	shots.append(await _snap())

	# 2. Level 15 Ember Valley (Baby Fire Dragon) while global theme == ocean_coral_lagoon
	gm.call("select_theme", "ocean_coral_lagoon")
	st["current_level_index"] = 14
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", 15)
	await _wait_rendered(16)
	shots.append(await _snap())

	# 3. Level 31 Frost Valley (Baby Penguin + Rescue badge + Preview Modal) while global theme == fire_ember_valley
	gm.call("select_theme", "fire_ember_valley")
	st["current_level_index"] = 30
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", 31)
	await _wait_rendered(16)
	var trail: KingdomTrailView = main._kingdom_trail_view
	var n31 := trail.get_node_for_level(31)
	if n31 != null:
		n31._btn.emit_signal("pressed")
	await _wait_rendered(12)
	shots.append(await _snap())
	(main._modals as Modals).close_all()
	await _wait_rendered(10)

	# 4. Scrolled to Molten Caverns Lvl 107 Preview (Magma Turtle) while global theme == ice_frost_valley
	gm.call("select_theme", "ice_frost_valley")
	trail.scroll_to_level(107, true)
	await _wait_rendered(8)
	var n107 := trail.get_node_for_level(107)
	if n107 != null:
		n107._btn.emit_signal("pressed")
	await _wait_rendered(12)
	shots.append(await _snap())
	(main._modals as Modals).close_all()
	await _wait_rendered(10)

	# 5. Cross-Territory Transition Handoff (Level 10 Coral Lagoon -> Level 11 Ember Valley)
	st["current_level_index"] = 10
	st["map_state"]["pending_celebration"] = {
		"level_num": 10, "stars": 3, "was_replay": false,
		"territory_completed": true, "next_level": 11, "is_finale": false,
	}
	gm.set("state", st)
	gm.call("emit_all")
	main.call("show_kingdom_trail", "all", -1)
	await create_timer(1.50).timeout
	await _wait_rendered(3)
	shots.append(await _snap())

	# 6. World Map Heaven Drawer showing territory mascot badges
	main.call("show_world_map")
	await _wait_rendered(6)
	(main._world_map_view as WorldMapView)._open_kingdom_drawer("heaven")
	await _wait_rendered(10)
	shots.append(await _snap())

	_build_sheet(shots, 3, 270, 480, 12, Color(0.06, 0.11, 0.19, 1.0), rep_dir.path_join("map_territory_mascots_sheet.png"))

	main.queue_free()
	await _wait_rendered(3)
	if FileAccess.file_exists(QA_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE))

	print("QA_MAP_TERR_MASCOTS_OK")
	quit(0)
