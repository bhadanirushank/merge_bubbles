extends SceneTree

## Developer-only Visual QA Harness for Ember Valley Molten Stones Prototype:
## Captures 4-Stage Progression + Special States sheet, Glass Orbs vs Molten Stones
## side-by-side gameplay comparison, live Level 5 Ember gameplay, and Magma Core shatter VFX
## inside reports/molten_stone_prototype/.

const QA_SAVE_PATH := "user://qa_molten_stone_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 3:
		await process_frame


func _snap(abs_path: String = "") -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
		print("QA_SNAP ", abs_path)
	return img


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/molten_stone_prototype")
	DirAccess.make_dir_recursive_absolute(rep_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", QA_SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_molten_caverns"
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
	await _wait_rendered(6)

	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# 1. Baseline Fire Glass Orbs on Molten Caverns (non-Ember Valley reference comparison)
	gm.call("select_theme", "fire_molten_caverns")
	main.call("start_level", 4)
	await _wait_rendered(78)
	var img_glass := await _snap(rep_dir.path_join("ref_fire_glass_orbs_l5.png"))

	# 2. Switch live to Ember Valley -> Molten Stones activate immediately!
	gm.call("select_theme", "fire_ember_valley")
	await _wait_rendered(20)
	var img_stones_l5 := await _snap(rep_dir.path_join("ember_gameplay_stones_l5.png"))

	# Side-by-side comparison sheet: Glass Orbs vs Molten Stones
	var pad := 14
	var pw := 380
	var ph := int(round(380.0 * 960.0 / 540.0))
	var comp := Image.create(pad * 3 + pw * 2, pad * 2 + ph, false, Image.FORMAT_RGBA8)
	comp.fill(Color(0.055, 0.030, 0.036, 1.0))
	var s1 := img_glass.duplicate() as Image
	s1.convert(Image.FORMAT_RGBA8)
	s1.resize(pw, ph, Image.INTERPOLATE_CUBIC)
	var s2 := img_stones_l5.duplicate() as Image
	s2.convert(Image.FORMAT_RGBA8)
	s2.resize(pw, ph, Image.INTERPOLATE_CUBIC)
	comp.blit_rect(s1, Rect2i(0, 0, pw, ph), Vector2i(pad, pad))
	comp.blit_rect(s2, Rect2i(0, 0, pw, ph), Vector2i(pad * 2 + pw, pad))
	comp.save_png(rep_dir.path_join("molten_vs_glass_comparison.png"))

	# 3. Showcase Card of All 4 Molten Stone Stages + Special States + Error/Surge
	var stage_layer := Control.new()
	stage_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.get_node("UILayer").add_child(stage_layer)

	var card := PanelContainer.new()
	card.position = Vector2(22, 130)
	card.size = Vector2(496, 680)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.045, 0.05, 0.86), Color("#FF9A3C"), 24, 2))
	stage_layer.add_child(card)

	var demos := [
		{"pos": Vector2(142, 232), "txt": "Stage 1: Dormant", "words": PackedStringArray(["Ember"]), "form": "word", "r": 49.0, "title": "", "frozen": 0, "locked": false, "err": 0.0},
		{"pos": Vector2(394, 232), "txt": "Stage 2: Awakened (2/4)", "words": PackedStringArray(["Spring", "Autumn"]), "form": "stack", "r": 58.0, "title": "", "frozen": 0, "locked": false, "err": 0.0},
		{"pos": Vector2(142, 412), "txt": "Stage 3: Charged (3/4)", "words": PackedStringArray(["Crater", "Orbit", "Lunar"]), "form": "stack", "r": 63.0, "title": "", "frozen": 0, "locked": false, "err": 0.0},
		{"pos": Vector2(394, 412), "txt": "Stage 4: Magma Core", "words": PackedStringArray(["Crater", "Orbit", "Lunar", "Galaxy"]), "form": "category_pop", "r": 67.0, "title": "Solar System", "frozen": 0, "locked": false, "err": 0.0},
		{"pos": Vector2(142, 592), "txt": "Invalid Scorch", "words": PackedStringArray(["Comet"]), "form": "word", "r": 49.0, "title": "", "frozen": 0, "locked": false, "err": 0.92},
		{"pos": Vector2(394, 592), "txt": "Frozen / Sealed", "words": PackedStringArray(["Frost"]), "form": "word", "r": 49.0, "title": "", "frozen": 1, "locked": true, "err": 0.0},
	]
	for idx in demos.size():
		var d: Dictionary = demos[idx]
		var ent := BubbleEntity.new()
		stage_layer.add_child(ent)
		ent.position = d["pos"]
		ent.setup_from_data({
			"id": 910 + idx,
			"words": d["words"],
			"set_id": "demo",
			"form": d["form"],
			"frozen_layers": d["frozen"],
			"locked": d["locked"],
		}, {"required_size": 4}, 48.0)
		ent.apply_appearance_profile(WordObjectProfile.PROFILE_MOLTEN_STONE)
		if float(d["err"]) > 0.0:
			ent._set_shader_float(float(d["err"]), "error_flash")
		if str(d["title"]) != "":
			ent.set_display_override(str(d["title"]))
		var cap := UITheme.make_label(str(d["txt"]), 13, Color("#FFD9A8"), 2)
		cap.position = (d["pos"] as Vector2) + Vector2(-95, float(d["r"]) + 10)
		cap.size = Vector2(190, 24)
		stage_layer.add_child(cap)

	await _wait_rendered(16)
	await _snap(rep_dir.path_join("molten_4_stages_sheet.png"))
	stage_layer.queue_free()
	await _wait_rendered(6)

	# 4. Live Shatter Destruction Showcase (complete a full 4-word group on live board & snap shatter!)
	main.call("start_level", 0)
	await _wait_rendered(60)
	# Perform 3 real merges inside set 0 to reach Magma Core + Shatter on Level 1!
	var b0: Dictionary = bc.board
	var set_ids_map := {}
	for b in b0["bubbles"]:
		var sid: String = str(b["set_id"])
		if not set_ids_map.has(sid):
			set_ids_map[sid] = []
		(set_ids_map[sid] as Array).append(int(b["id"]))
	var first_sid: String = str(set_ids_map.keys()[0])
	var group_ids: Array = set_ids_map[first_sid]
	var keep_id := int(group_ids[0])
	for m_idx in range(1, group_ids.size()):
		bc._attempt_merge(keep_id, int(group_ids[m_idx]))
		await _wait_rendered(10)
	# Wait right through category transform hold + pop into shatter burst
	await create_timer(AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME + AnimationConfig.CAT_POP_SHRINK_TIME * 0.95).timeout
	for _s in 3:
		await process_frame
	await _snap(rep_dir.path_join("ember_shatter_moment.png"))

	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_MOLTEN_STONE_OK")
	quit(0)
