extends SceneTree

## Developer-only Visual QA Harness (Section 41 & 43):
## Previews all 30 environments across all 4 kingdoms using an isolated QA save,
## captures individual gameplay frames, 30-theme contact sheet, 4-kingdom bubbles/HUD/FX,
## Gallery filters, Theme Unlock celebration, and responsive viewport comparisons.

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

	var rep_dir := ProjectSettings.globalize_path("res://../reports/elemental_kingdoms")
	var t30_dir := rep_dir.path_join("themes_30")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	DirAccess.make_dir_recursive_absolute(t30_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://qa_elemental_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["coins"] = 2500
		st["hearts"] = 5
		st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true}
		st["boosters"] = {"link": 3, "lightbulb": 2, "compass": 1}
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(4)

	var modals := main.get_node("UILayer/Modals") as Modals
	var hud := main.get_node("UILayer/GameHUD") as GameHUD
	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# 1. Capture Gallery (All + Fire/Ice/Heaven filters) & Theme Unlock popup
	main.call("show_home")
	await _wait_rendered(8)
	modals.show_themes_modal()
	await _wait_rendered(16)
	var img_gal_all := await _snap(rep_dir.path_join("qa_gallery_all.png"))
	(modals.find_child("FilterBtn_fire", true, false) as Button).emit_signal("pressed")
	await _wait_rendered(6)
	var img_gal_fire := await _snap("")
	(modals.find_child("FilterBtn_ice", true, false) as Button).emit_signal("pressed")
	await _wait_rendered(6)
	var img_gal_ice := await _snap("")
	(modals.find_child("FilterBtn_heaven", true, false) as Button).emit_signal("pressed")
	await _wait_rendered(6)
	var img_gal_heaven := await _snap("")
	modals.close_all()
	await _wait_rendered(4)

	# Unlock popup capture
	var demo_unl := ThemeCatalog.get_theme("heaven_eternal_paradise")
	modals.show_theme_unlock_modal(demo_unl, func() -> void: pass)
	await _wait_rendered(16)
	var img_unlock := await _snap(rep_dir.path_join("theme_unlock_celebration.png"))
	modals.close_all()
	await _wait_rendered(4)

	# Compose gallery & unlock showcase sheet
	await _stitch_row([
		{"img": img_gal_all, "title": "Gallery: All (30)"},
		{"img": img_gal_fire, "title": "Filter: Fire (8)"},
		{"img": img_gal_ice, "title": "Filter: Ice (8)"},
		{"img": img_gal_heaven, "title": "Filter: Heaven (8)"},
		{"img": img_unlock, "title": "Milestone Unlock"},
	], rep_dir.path_join("gallery_and_unlock.png"))

	# 2. Capture all 30 themes live on gameplay board (Level 5 = index 4 for calm full board)
	main.call("start_level", 4)
	await _wait_rendered(60)
	var shots_30: Array[Dictionary] = []
	for t in ThemeCatalog.all_themes():
		var tid: String = str(t["id"])
		gm.call("select_theme", tid)
		await _wait_rendered(4)
		var frame_path := t30_dir.path_join("%s.png" % tid)
		var shot := await _snap(frame_path)
		shots_30.append({"img": shot, "title": "%s (%d)" % [str(t["name"]), int(t["unlock_levels"])], "kingdom": str(t["kingdom"])})
	await _stitch_grid(shots_30, 6, 5, rep_dir.path_join("all_30_themes_sheet.png"))

	# 3. Four Kingdom HUD + Category FX + Bubble Material Family Showcases
	var hud_shots: Array[Dictionary] = []
	var fx_shots: Array[Dictionary] = []
	var mat_shots: Array[Dictionary] = []
	var rep_themes := [
		{"tid": "ocean_coral_lagoon", "label": "Ocean Kingdom"},
		{"tid": "fire_ember_valley", "label": "Fire Kingdom"},
		{"tid": "ice_frost_valley", "label": "Ice Kingdom"},
		{"tid": "heaven_cloud_garden", "label": "Heaven Kingdom"},
	]
	for item in rep_themes:
		var tid: String = str(item["tid"])
		var label: String = str(item["label"])
		# Clear previous kingdom's active wave/motes before snapping clean per-kingdom shots
		for ch in bc.particles.get_children():
			if ch.has_method("configure_fountain"):
				ch.visible = false
				ch.set_process(false)
			else:
				ch.queue_free()
		gm.call("select_theme", tid)
		await _wait_rendered(4)
		hud_shots.append({"img": await _snap(""), "title": label})

		# Spawn representative category burst
		bc.particles.spawn_bubble_fountain(Vector2(270, 540), 28)
		bc.particles.spawn_sparkle_burst(Vector2(270, 540), Color.WHITE, 18)
		await _wait_rendered(6)
		fx_shots.append({"img": await _snap(""), "title": label + " Pop FX"})

		# Material showcase overlay for this kingdom (hide real board cleanly behind overlay)
		bc.visible = false
		var ov := _spawn_bubble_material_board(main, UITheme.get_kingdom_colors(), int(ThemeCatalog.get_theme(tid)["kingdom_index"]))
		await _wait_rendered(6)
		mat_shots.append({"img": await _snap(""), "title": label + " Materials"})
		ov.queue_free()
		bc.visible = true
		await _wait_rendered(3)

	await _stitch_row(hud_shots, rep_dir.path_join("four_kingdom_hud.png"))
	await _stitch_row(fx_shots, rep_dir.path_join("four_kingdom_category_fx.png"))
	await _stitch_row(mat_shots, rep_dir.path_join("four_kingdom_bubbles.png"))

	# 4. Responsive Phone vs Tall vs Tablet layout captures using clean expand-mode window sizes
	var resp_shots: Array[Dictionary] = []
	for vp in [Vector2i(360, 640), Vector2i(540, 960), Vector2i(720, 960)]:
		gm.call("select_theme", "heaven_eternal_paradise")
		if win != null:
			win.size = vp
			win.content_scale_size = Vector2i(540, 960)
		main.call("_on_viewport_resized")
		main.call("start_level", 4)
		await _wait_rendered(58)
		resp_shots.append({"img": await _snap(""), "title": "%dx%d" % [vp.x, vp.y]})
	await _stitch_row(resp_shots, rep_dir.path_join("responsive_viewports.png"))

	main.queue_free()
	await _wait_rendered(3)
	var abs_p := ProjectSettings.globalize_path("user://qa_elemental_save.json")
	if FileAccess.file_exists("user://qa_elemental_save.json"):
		DirAccess.remove_absolute(abs_p)
	print("QA_ELEMENTAL_SHOWCASE_OK")
	quit(0)


func _spawn_bubble_material_board(main: Node, kp: Dictionary, k_idx: int) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.get_node("UILayer").add_child(layer)

	var card := PanelContainer.new()
	card.position = Vector2(20, 140)
	card.size = Vector2(500, 640)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(kp["tray_bg"].r, kp["tray_bg"].g, kp["tray_bg"].b, 0.78), kp["modal_border"], 24, 2))
	layer.add_child(card)

	var samples := [
		{"pos": Vector2(140, 240), "lbl": "1/4 Base", "words": PackedStringArray(["Aura"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "fr": 0, "lk": false},
		{"pos": Vector2(398, 240), "lbl": "Selected", "words": PackedStringArray(["Glow"]), "form": "word", "r": 50.0, "glow": 1.0, "err": 0.0, "fr": 0, "lk": false},
		{"pos": Vector2(140, 396), "lbl": "2/4 Partial", "words": PackedStringArray(["Spark", "Ember"]), "form": "stack", "r": 58.0, "glow": 0.0, "err": 0.0, "fr": 0, "lk": false},
		{"pos": Vector2(398, 396), "lbl": "3/4 Near", "words": PackedStringArray(["Sun", "Ray", "Dawn"]), "form": "stack", "r": 62.0, "glow": 0.0, "err": 0.0, "fr": 0, "lk": false},
		{"pos": Vector2(140, 560), "lbl": "4/4 Complete", "words": PackedStringArray(["Sky"]), "form": "category_pop", "r": 66.0, "glow": 0.0, "err": 0.0, "fr": 0, "lk": false, "title": "Elemental"},
		{"pos": Vector2(398, 560), "lbl": "Invalid", "words": PackedStringArray(["Void"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 1.0, "fr": 0, "lk": false},
		{"pos": Vector2(140, 704), "lbl": "Frozen", "words": PackedStringArray(["Frost"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "fr": 1, "lk": false},
		{"pos": Vector2(398, 704), "lbl": "Locked", "words": PackedStringArray(["Seal"]), "form": "word", "r": 50.0, "glow": 0.0, "err": 0.0, "fr": 0, "lk": true},
	]
	for sp in samples:
		var ent := BubbleEntity.new()
		ent.position = sp["pos"]
		layer.add_child(ent)
		var spec := {"required_size": 4, "title": str(sp.get("title", ""))}
		var bdata := {"id": 990, "words": sp["words"], "set_id": "qa", "form": str(sp["form"]), "frozen_layers": int(sp["fr"]), "locked": bool(sp["lk"])}
		if str(sp.get("title", "")) != "":
			ent.set_display_override(str(sp["title"]))
		var div := 1.36 if str(sp["form"]) == "category_pop" else (1.28 if (sp["words"] as PackedStringArray).size() == 3 else (1.18 if (sp["words"] as PackedStringArray).size() == 2 else 1.0))
		ent.setup_from_data(bdata, spec, float(sp["r"]) / div)
		ent.set_kingdom_id(k_idx)
		if ent._mat != null:
			ent._mat.set_shader_parameter("select_glow", float(sp["glow"]))
			ent._mat.set_shader_parameter("error_flash", float(sp["err"]))
		var cap := UITheme.make_label(str(sp["lbl"]), 12, kp["heading_accent"], 2)
		cap.position = Vector2(sp["pos"].x - 54, sp["pos"].y + 56)
		cap.size = Vector2(108, 22)
		layer.add_child(cap)
	return layer


func _stitch_row(items: Array, out_path: String) -> void:
	await _stitch_grid(items, items.size(), 1, out_path)


func _stitch_grid(items: Array, cols: int, rows: int, out_path: String) -> void:
	var cell_w := 216
	var cell_h := 384
	var lbl_h := 28
	var sv := SubViewport.new()
	sv.size = Vector2i(cols * (cell_w + 12) + 12, rows * (cell_h + lbl_h + 10) + 12)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var bg := ColorRect.new()
	bg.color = Color("#081622")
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
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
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
