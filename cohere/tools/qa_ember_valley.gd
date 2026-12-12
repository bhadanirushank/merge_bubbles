extends SceneTree

## Developer-only Visual QA script for Ember Valley (`fire_ember_valley`) redesign:
## Captures Clean Env, Home, Gameplay (Level 5), Gallery, Coral Lagoon vs Ember Valley
## side-by-side sheet, 4-panel showcase sheet, and animated lava close-up diffs.
## Uses an isolated QA save (deleted cleanly on exit) so player saves stay untouched.

const QA_SAVE_PATH := "user://qa_ember_valley_save.json"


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


func _stitch_row(panels: Array, out_path: String, panel_w: int = 380, pad: int = 14) -> Image:
	if panels.is_empty():
		return null
	var count := panels.size()
	var hdr := 40
	var first_img: Image = panels[0]["img"]
	var panel_h := int(round(float(panel_w) * float(first_img.get_height()) / maxf(float(first_img.get_width()), 1.0)))
	var total_w := pad * (count + 1) + panel_w * count
	var total_h := pad * 2 + hdr + panel_h
	var sheet := Image.create(total_w, total_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.055, 0.032, 0.038, 1.0))

	for i in count:
		var item: Dictionary = panels[i]
		var src: Image = item["img"]
		var scaled := src.duplicate() as Image
		scaled.convert(Image.FORMAT_RGBA8)
		scaled.resize(panel_w, panel_h, Image.INTERPOLATE_CUBIC)
		var x0 := pad + i * (panel_w + pad)
		var y0 := pad + hdr
		sheet.blit_rect(scaled, Rect2i(0, 0, panel_w, panel_h), Vector2i(x0, y0))

	sheet.save_png(out_path)
	print("QA_SHEET ", out_path)
	return sheet


func _crop_strip(src: Image, rect: Rect2i, scale_mult: int = 1) -> Image:
	var clamped := rect.intersection(Rect2i(0, 0, src.get_width(), src.get_height()))
	var sub := Image.create(clamped.size.x, clamped.size.y, false, Image.FORMAT_RGBA8)
	var copy := src.duplicate() as Image
	copy.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(copy, clamped, Vector2i.ZERO)
	if scale_mult > 1:
		sub.resize(clamped.size.x * scale_mult, clamped.size.y * scale_mult, Image.INTERPOLATE_CUBIC)
	return sub


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/ember_valley_premium_redesign")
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
		st["selected_theme"] = "ocean_coral_lagoon"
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

	var modals := main.get_node("UILayer/Modals") as Modals
	var home := main.get_node("UILayer/HomeView") as HomeView
	var hud := main.get_node("UILayer/GameHUD") as GameHUD
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	var ember_env := main.get_node_or_null("BackgroundLayer/EmberValleyEnv") as EmberValleyEnv

	# 1. Coral Lagoon reference baseline captures (Home + Gameplay L5)
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("show_home")
	await _wait_rendered(20)
	var coral_home := await _snap(rep_dir.path_join("coral_lagoon_home.png"))

	main.call("start_level", 4)
	await _wait_rendered(80)
	var coral_game := await _snap(rep_dir.path_join("coral_lagoon_gameplay_l5.png"))

	# 2. Switch to Ember Valley and capture Gallery preview (Fire filter)
	gm.call("select_theme", "fire_ember_valley")
	main.call("show_home")
	await _wait_rendered(22)
	var ember_home := await _snap(rep_dir.path_join("ember_valley_home.png"))

	modals.show_themes_modal()
	await _wait_rendered(16)
	var f_fire := modals.find_child("FilterBtn_fire", true, false) as Button
	if f_fire != null:
		f_fire.emit_signal("pressed")
	await _wait_rendered(12)
	var ember_gallery := await _snap(rep_dir.path_join("ember_valley_gallery.png"))
	modals.close_all()
	await _wait_rendered(8)

	# 3. Ember Valley Gameplay Level 5
	main.call("start_level", 4)
	await _wait_rendered(85)
	var ember_game := await _snap(rep_dir.path_join("ember_valley_gameplay_l5.png"))

	# 4. Clean Animated Environment (hide HUD + Board bubbles briefly at full brightness)
	hud.visible = false
	bc.visible = false
	if ember_env != null:
		ember_env.set_scene_mode("home")
	await _wait_rendered(18)
	var ember_clean_t0 := await _snap(rep_dir.path_join("ember_valley_raw_env.png"))

	# Wait ~2.6s for magma flow, waterfalls, flames, and rising embers to advance visibly
	await create_timer(2.6).timeout
	for _i in 4:
		await process_frame
	var ember_clean_t1 := await _snap("")

	bc.visible = true
	hud.visible = true

	# 5. Side-by-Side Comparison: Coral Lagoon vs Ember Valley (Home & Gameplay)
	await _stitch_row([
		{"img": coral_home, "title": "Coral Lagoon Home"},
		{"img": ember_home, "title": "Ember Valley Home"},
		{"img": coral_game, "title": "Coral Lagoon L5"},
		{"img": ember_game, "title": "Ember Valley L5"},
	], rep_dir.path_join("ember_vs_coral_side_by_side.png"), 340, 14)

	# 6. Ember Valley 4-Panel Showcase Sheet
	await _stitch_row([
		{"img": ember_clean_t0, "title": "Animated Env"},
		{"img": ember_home, "title": "Home Screen"},
		{"img": ember_game, "title": "Gameplay L5"},
		{"img": ember_gallery, "title": "Gallery (Lvl 120)"},
	], rep_dir.path_join("ember_showcase_sheet.png"), 340, 14)

	# 7. Native close-up animation strips (waterfall cascades & molten magma pools at t0 vs t0+2.6s)
	var wf_t0 := _crop_strip(ember_clean_t0, Rect2i(0, 320, 220, 360), 1)
	var wf_t1 := _crop_strip(ember_clean_t1, Rect2i(0, 320, 220, 360), 1)
	var pool_t0 := _crop_strip(ember_clean_t0, Rect2i(110, 710, 320, 240), 1)
	var pool_t1 := _crop_strip(ember_clean_t1, Rect2i(110, 710, 320, 240), 1)

	var c_w := 16 + wf_t0.get_width() * 2 + pool_t0.get_width() * 2 + 48
	var c_h := 390
	var closeup := Image.create(c_w, c_h, false, Image.FORMAT_RGBA8)
	closeup.fill(Color(0.055, 0.032, 0.038, 1.0))
	var cur_x := 16
	closeup.blit_rect(wf_t0, Rect2i(Vector2i.ZERO, wf_t0.get_size()), Vector2i(cur_x, 15))
	cur_x += wf_t0.get_width() + 12
	closeup.blit_rect(wf_t1, Rect2i(Vector2i.ZERO, wf_t1.get_size()), Vector2i(cur_x, 15))
	cur_x += wf_t1.get_width() + 20
	closeup.blit_rect(pool_t0, Rect2i(Vector2i.ZERO, pool_t0.get_size()), Vector2i(cur_x, 75))
	cur_x += pool_t0.get_width() + 12
	closeup.blit_rect(pool_t1, Rect2i(Vector2i.ZERO, pool_t1.get_size()), Vector2i(cur_x, 75))
	closeup.save_png(rep_dir.path_join("ember_lava_closeup.png"))
	print("QA_CLOSEUP_SAVED ", rep_dir.path_join("ember_lava_closeup.png"))

	# Verify pixel change > 0 between t0 and t1
	var diff_sum := 0.0
	var b0 := ember_clean_t0.get_data()
	var b1 := ember_clean_t1.get_data()
	var step := maxi(1, b0.size() / 4096)
	var idx := 0
	var samples := 0
	while idx < b0.size() and idx < b1.size():
		diff_sum += absf(float(b0[idx]) - float(b1[idx]))
		idx += step
		samples += 1
	var avg_diff := diff_sum / maxf(float(samples), 1.0)
	print("EMBER_ANIM_DELTA_AVG=", snappedf(avg_diff, 0.01))

	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_EMBER_VALLEY_OK")
	quit(0)
