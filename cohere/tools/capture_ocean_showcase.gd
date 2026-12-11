extends SceneTree

## Captures extended Ocean Kingdom showcase screens (Unlocked 6 Ocean Worlds Gallery,
## Bubble Material States 1/4..4/4 + Frozen/Locked, Level 2 & Level 5 gameplay) and builds
## side-by-side Before vs. After comparison sheets inside reports/ocean_kingdom_transformation/.

func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 8) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 3:
		await process_frame


func _snap_to(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(abs_path)
		print("SHOWCASE_SNAP ", abs_path)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/ocean_kingdom_transformation")
	var after_dir := rep_dir.path_join("after_frames")
	var before_dir := rep_dir.path_join("before_frames")
	DirAccess.make_dir_recursive_absolute(after_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://ocean_showcase_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 2450
		st["hearts"] = 5
		st["current_level_index"] = 4
		st["unlocked_themes"] = [
			"coral_lagoon", "lost_atlantis", "jellyfish_forest",
			"treasure_bay", "pearl_cavern", "midnight_ocean",
		]
		st["selected_theme"] = "coral_lagoon"
		st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true}
		st["boosters"] = {"link": 3, "lightbulb": 2, "compass": 1}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(4)

	var modals: Modals = main.get_node("UILayer/Modals") as Modals

	# 1. Unlocked Ocean Gallery (all 6 painted Ocean Worlds visible)
	main.call("show_home")
	await _wait_rendered(10)
	modals.show_gallery_modal()
	await _wait_rendered(18)
	await _snap_to(after_dir.path_join("after_gallery_unlocked.png"))
	modals.close_all()
	await _wait_rendered(4)

	# 2. Level 2 & Level 5 gameplay captures (active ocean boosters & richer piles)
	main.call("start_level", 1)
	await _wait_rendered(72)
	await _snap_to(after_dir.path_join("after_gameplay_l2.png"))

	main.call("start_level", 4)
	await _wait_rendered(72)
	await _snap_to(after_dir.path_join("after_gameplay_l5.png"))

	# 3. Showcase all Water-Pearl Bubble Material States on Coral Lagoon
	main.call("start_level", 0)
	await _wait_rendered(16)
	var showcase_layer := Control.new()
	showcase_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	showcase_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.get_node("UILayer").add_child(showcase_layer)

	var card := PanelContainer.new()
	card.position = Vector2(18, 128)
	card.size = Vector2(504, 680)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.024, 0.176, 0.275, 0.72), UITheme.COL_AQUA_GLASS, 24, 2))
	showcase_layer.add_child(card)

	var samples := [
		{"pos": Vector2(142, 238), "lbl": "Coral\n1/4 Pearl", "words": PackedStringArray(["Coral"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "frozen": 0, "locked": false},
		{"pos": Vector2(398, 238), "lbl": "Selected\nPearl", "words": PackedStringArray(["Reef"]), "form": "word", "r": 50.0, "glow": 1.0, "err": 0.0, "frozen": 0, "locked": false},
		{"pos": Vector2(142, 396), "lbl": "2/4 Coral\nPearl", "words": PackedStringArray(["Wave", "Tide"]), "form": "stack", "r": 58.0, "glow": 0.0, "err": 0.0, "frozen": 0, "locked": false},
		{"pos": Vector2(398, 396), "lbl": "3/4 Aqua\nEmerald", "words": PackedStringArray(["Kelp", "Foam", "Surf"]), "form": "stack", "r": 62.0, "glow": 0.0, "err": 0.0, "frozen": 0, "locked": false},
		{"pos": Vector2(142, 570), "lbl": "4/4 Category\nTitle", "words": PackedStringArray(["Seasons"]), "form": "category_pop", "r": 66.0, "glow": 0.0, "err": 0.0, "frozen": 0, "locked": false, "title": "Ocean Life"},
		{"pos": Vector2(398, 570), "lbl": "Invalid\nReject", "words": PackedStringArray(["Lava"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 1.0, "frozen": 0, "locked": false},
		{"pos": Vector2(142, 728), "lbl": "Frozen\nIce", "words": PackedStringArray(["Frost"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "frozen": 1, "locked": false},
		{"pos": Vector2(398, 728), "lbl": "Locked\nShell", "words": PackedStringArray(["Vault"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "frozen": 0, "locked": true},
	]
	for sp in samples:
		var ent := BubbleEntity.new()
		ent.position = sp["pos"]
		showcase_layer.add_child(ent)
		var spec := {"required_size": 4, "title": str(sp.get("title", ""))}
		var bdata := {
			"id": 900,
			"words": sp["words"],
			"set_id": "showcase",
			"form": str(sp["form"]),
			"frozen_layers": int(sp["frozen"]),
			"locked": bool(sp["locked"]),
		}
		if str(sp.get("title", "")) != "":
			ent.set_display_override(str(sp["title"]))
		ent.setup_from_data(bdata, spec, float(sp["r"]) / (1.36 if str(sp["form"]) == "category_pop" else (1.28 if (sp["words"] as PackedStringArray).size() == 3 else (1.18 if (sp["words"] as PackedStringArray).size() == 2 else 1.0))))
		var mat := ent._mat
		if mat != null:
			mat.set_shader_parameter("select_glow", float(sp["glow"]))
			mat.set_shader_parameter("error_flash", float(sp["err"]))
		var cap := UITheme.make_label(str(sp["lbl"]), 12, UITheme.COL_PEARL_GOLD, 2)
		cap.position = Vector2(sp["pos"].x - 54, sp["pos"].y + 62)
		cap.size = Vector2(108, 30)
		showcase_layer.add_child(cap)
	await _wait_rendered(14)
	await _snap_to(after_dir.path_join("after_bubble_states.png"))
	showcase_layer.queue_free()

	# 4. Build two high-res side-by-side Before vs. After Comparison Sheets
	await _make_comparison_sheet(before_dir, after_dir, rep_dir.path_join("before_vs_after_core.png"), [
		["before_loading.png", "after_loading.png", "Loading"],
		["before_home.png", "after_home.png", "Home Screen"],
		["before_gameplay.png", "after_gameplay.png", "Gameplay L1"],
	])
	await _make_comparison_sheet(before_dir, after_dir, rep_dir.path_join("before_vs_after_modals.png"), [
		["before_gallery.png", "after_gallery_unlocked.png", "Ocean Gallery"],
		["before_menu_settings.png", "after_menu_settings.png", "Settings"],
		["before_level_failed.png", "after_level_failed.png", "Level Failed"],
		["before_perfect_win.png", "after_perfect_win.png", "Perfect Win"],
	])

	main.queue_free()
	await _wait_rendered(3)
	var abs_test := ProjectSettings.globalize_path("user://ocean_showcase_save.json")
	if FileAccess.file_exists("user://ocean_showcase_save.json"):
		DirAccess.remove_absolute(abs_test)
	print("SHOWCASE_OK")
	quit(0)


func _make_comparison_sheet(before_dir: String, after_dir: String, out_path: String, rows: Array) -> void:
	var n := rows.size()
	var col_w := 280
	var row_h := 490
	var sv := SubViewport.new()
	sv.size = Vector2i(n * col_w + 32, row_h * 2 + 120)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.color = Color("#062D46")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(bg)

	for i in n:
		var item: Array = rows[i]
		var x := 16 + i * col_w + 8
		var title := Label.new()
		title.text = str(item[2]) + " (Before / After)"
		title.position = Vector2(x, 10)
		title.size = Vector2(col_w - 16, 30)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_color_override("font_color", Color("#FFE0A3"))
		sv.add_child(title)

		for row_idx in 2:
			var fpath: String = (before_dir if row_idx == 0 else after_dir).path_join(str(item[row_idx]))
			if FileAccess.file_exists(fpath):
				var tx := ImageTexture.create_from_image(Image.load_from_file(fpath))
				var tr := TextureRect.new()
				tr.texture = tx
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.position = Vector2(x, 48 + row_idx * (row_h + 24))
				tr.size = Vector2(col_w - 16, row_h)
				sv.add_child(tr)

	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet := sv.get_texture().get_image()
	if sheet != null:
		sheet.save_png(out_path)
		print("COMP_SHEET ", out_path)
	sv.queue_free()
	await process_frame
