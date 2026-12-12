extends SceneTree

## Developer-only Visual QA Harness for Ocean Kingdom's 6 Animal Mascots:
## Generates contact sheets inside reports/ocean_kingdom_mascots/:
## - all_6_ocean_home_mascots.png
## - all_6_mascot_poses_sheet.png
## - mascot_modals_and_gallery.png

func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _snap(abs_path: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/ocean_kingdom_mascots")
	DirAccess.make_dir_recursive_absolute(rep_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://qa_ocean_mascots_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["unlocked_themes"] = [
			"ocean_coral_lagoon", "ocean_lost_atlantis", "ocean_jellyfish_forest",
			"ocean_treasure_bay", "ocean_pearl_cavern", "ocean_midnight"
		]
		st["coins"] = 2500
		st["hearts"] = 5
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var modals := main.get_node("UILayer/Modals") as Modals
	var splash := main.get_node("UILayer/SplashView") as SplashView

	# 1. All 6 Ocean Kingdom live Home Screens with respective animal mascots
	main.call("show_home")
	await _wait_rendered(8)
	var home_items: Array[Dictionary] = []
	var ocean_order := [
		{"tid": "ocean_coral_lagoon", "label": "Coral Lagoon\n(Baby Octopus)"},
		{"tid": "ocean_lost_atlantis", "label": "Lost Atlantis\n(Baby Sea Turtle)"},
		{"tid": "ocean_jellyfish_forest", "label": "Jellyfish Forest\n(Baby Jellyfish)"},
		{"tid": "ocean_treasure_bay", "label": "Treasure Bay\n(Baby Clownfish)"},
		{"tid": "ocean_pearl_cavern", "label": "Pearl Cavern\n(Baby Seahorse)"},
		{"tid": "ocean_midnight", "label": "Midnight Ocean\n(Baby Anglerfish)"},
	]
	for item in ocean_order:
		gm.call("select_theme", str(item["tid"]))
		await _wait_rendered(22)
		home_items.append({"img": await _snap(""), "title": str(item["label"])})
	await _stitch_grid(home_items, 3, 2, rep_dir.path_join("all_6_ocean_home_mascots.png"), 216, 384)

	# 2. Modals & Splash Showcase: Turtle Splash, Gallery Ocean, Clownfish Win, Anglerfish Fail, Seahorse Unlock
	var home_n := main.get_node("UILayer/HomeView") as Control
	var mod_items: Array[Dictionary] = []
	gm.call("select_theme", "ocean_lost_atlantis")
	home_n.visible = false
	splash.visible = true
	splash.debug_jump_to_loading(0.68)
	splash.refresh_selected_mascot()
	await _wait_rendered(12)
	mod_items.append({"img": await _snap(""), "title": "Splash (Turtle Sleep)"})
	splash.visible = false
	home_n.visible = true

	main.call("show_home")
	await _wait_rendered(6)
	modals.show_themes_modal()
	await _wait_rendered(12)
	(modals.find_child("FilterBtn_ocean", true, false) as Button).emit_signal("pressed")
	await _wait_rendered(8)
	mod_items.append({"img": await _snap(""), "title": "Gallery Ocean Cameos"})
	modals.close_all()
	await _wait_rendered(4)

	gm.call("select_theme", "ocean_treasure_bay")
	await _wait_rendered(10)
	modals.show_perfect_win_modal(35, {"coin_reward": 50, "completed_count": 35}, func(_p: Vector2) -> void: pass)
	await _wait_rendered(12)
	mod_items.append({"img": await _snap(""), "title": "Win (Clownfish)"})
	modals.close_all()
	await _wait_rendered(4)

	gm.call("select_theme", "ocean_midnight")
	await _wait_rendered(10)
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 100)
	await _wait_rendered(12)
	mod_items.append({"img": await _snap(""), "title": "Fail (Anglerfish)"})
	modals.close_all()
	await _wait_rendered(4)

	modals.show_theme_unlock_modal(ThemeCatalog.get_theme("ocean_pearl_cavern"), func() -> void: pass)
	await _wait_rendered(12)
	mod_items.append({"img": await _snap(""), "title": "Unlock (Seahorse)"})
	modals.close_all()
	await _wait_rendered(4)

	await _stitch_grid(mod_items, 5, 1, rep_dir.path_join("mascot_modals_and_gallery.png"), 216, 384)

	# 3. 6x5 Character Pose Matrix Sheet (Idle, Win, Sad, Sleep/Splash, Portrait) on Deep Ocean backdrop
	await _render_pose_matrix(rep_dir.path_join("all_6_mascot_poses_sheet.png"))

	main.queue_free()
	await _wait_rendered(3)
	var abs_p := ProjectSettings.globalize_path("user://qa_ocean_mascots_save.json")
	if FileAccess.file_exists("user://qa_ocean_mascots_save.json"):
		DirAccess.remove_absolute(abs_p)
	print("QA_OCEAN_MASCOTS_OK")
	quit(0)


func _render_pose_matrix(out_path: String) -> void:
	var mascots := MascotCatalog.all_mascots()
	var poses := ["idle", "win", "sad", "sleep", "portrait"]
	var cell := 160
	var pad := 12
	var left_lbl := 148
	var top_hdr := 40
	var sv := SubViewport.new()
	sv.size = Vector2i(left_lbl + poses.size() * (cell + pad) + pad, top_hdr + mascots.size() * (cell + pad) + pad)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.color = Color("#062D46")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)

	for c in poses.size():
		var hl := Label.new()
		hl.text = str(poses[c]).capitalize()
		hl.position = Vector2(left_lbl + c * (cell + pad), 8)
		hl.size = Vector2(cell, 28)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.add_theme_font_size_override("font_size", 16)
		hl.add_theme_color_override("font_color", Color("#FFE0A3"))
		sv.add_child(hl)

	for r in mascots.size():
		var m: Dictionary = mascots[r]
		var y := top_hdr + r * (cell + pad)
		var rl := Label.new()
		rl.text = "%s\n(%s)" % [str(m["name"]), str(ThemeCatalog.get_theme(str(m["theme_id"]))["name"])]
		rl.position = Vector2(8, y + 48)
		rl.size = Vector2(left_lbl - 16, 64)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_font_size_override("font_size", 13)
		rl.add_theme_color_override("font_color", Color("#E9FFF8"))
		sv.add_child(rl)

		for c in poses.size():
			var x := left_lbl + c * (cell + pad)
			var tile := Panel.new()
			tile.position = Vector2(x, y)
			tile.size = Vector2(cell, cell)
			tile.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.03, 0.25, 0.36, 0.90), Color("#42D9D0"), 16, 1))
			sv.add_child(tile)

			var tex := MascotCatalog.load_pose_texture(str(m["id"]), str(poses[c]))
			if tex != null:
				var tr := TextureRect.new()
				tr.texture = tex
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.position = Vector2(x + 10, y + 10)
				tr.size = Vector2(cell - 20, cell - 20)
				sv.add_child(tr)

	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet := sv.get_texture().get_image()
	if sheet != null:
		sheet.save_png(out_path)
		print("STITCHED ", out_path)
	sv.queue_free()
	await process_frame


func _stitch_grid(items: Array, cols: int, rows: int, out_path: String, cell_w: int, cell_h: int) -> void:
	var lbl_h := 36
	var sv := SubViewport.new()
	sv.size = Vector2i(cols * (cell_w + 12) + 12, rows * (cell_h + lbl_h + 10) + 12)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.color = Color("#062033")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)

	for i in items.size():
		var item: Dictionary = items[i]
		var c := i % cols
		var r := i / cols
		var x := 12 + c * (cell_w + 12)
		var y := 12 + r * (cell_h + lbl_h + 10)
		var img: Image = item.get("img")
		if img != null:
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.position = Vector2(x, y)
			tr.size = Vector2(cell_w, cell_h)
			sv.add_child(tr)
		var lbl := Label.new()
		lbl.text = str(item.get("title", ""))
		lbl.position = Vector2(x, y + cell_h + 2)
		lbl.size = Vector2(cell_w, lbl_h)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#E9FFF8"))
		sv.add_child(lbl)

	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet := sv.get_texture().get_image()
	if sheet != null:
		sheet.save_png(out_path)
		print("STITCHED ", out_path)
	sv.queue_free()
	await process_frame
