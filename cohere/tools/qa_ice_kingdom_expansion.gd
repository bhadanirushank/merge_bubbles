extends SceneTree

## Developer-only Visual QA Harness for the Ice Kingdom Expansion:
## Captures updated Gallery (Ice filter), Home, and Level 5 Gameplay renders for the
## 3 completed Ice Kingdom themes (Frost Valley, Crystal Woods, Glacier Palace),
## checks live shader/particle animation delta, and stitches comparison sheets into
## reports/ice_kingdom_expansion/.

const QA_SAVE_PATH := "user://qa_ice_expansion_save.json"

const COMPLETED_ICE_IDS := [
	"ice_frost_valley",
	"ice_crystal_woods",
	"ice_glacier_palace",
]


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
	return img


func _pixel_delta(a: Image, b: Image) -> float:
	if a == null or b == null:
		return 0.0
	var da := a.get_data()
	var db := b.get_data()
	var n := mini(da.size(), db.size())
	var step := maxi(1, n / 4096)
	var acc := 0.0
	var cnt := 0
	var i := 0
	while i < n:
		acc += absf(float(da[i]) - float(db[i]))
		i += step
		cnt += 1
	return acc / maxf(float(cnt), 1.0)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/ice_kingdom_expansion")
	var screens_dir := rep_dir.path_join("screens")
	DirAccess.make_dir_recursive_absolute(screens_dir)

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
		st["selected_theme"] = "ice_frost_valley"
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

	# 1. Capture Gallery (Ice filter showing updated cards)
	main.call("show_home")
	await _wait_rendered(12)
	modals.show_themes_modal()
	await _wait_rendered(16)
	var f_ice := modals.find_child("FilterBtn_ice", true, false) as Button
	if f_ice != null:
		f_ice.emit_signal("pressed")
	await _wait_rendered(14)
	var img_gal := await _snap(rep_dir.path_join("ice_gallery_updated.png"))
	modals.close_all()
	await _wait_rendered(6)

	# 2. Capture Home & Level 5 Gameplay for the 3 completed Ice themes + check animation delta
	var home_imgs: Array[Image] = []
	var game_imgs: Array[Image] = []

	for idx in COMPLETED_ICE_IDS.size():
		var tid: String = COMPLETED_ICE_IDS[idx]
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_rendered(20)
		var h0 := await _snap(screens_dir.path_join("%02d_%s_home.png" % [idx + 1, tid]))
		home_imgs.append(h0)

		main.call("start_level", 4)
		await _wait_rendered(78)
		var g0 := await _snap(screens_dir.path_join("%02d_%s_gameplay_l5.png" % [idx + 1, tid]))
		game_imgs.append(g0)

		await create_timer(1.2).timeout
		for _f in 3:
			await process_frame
		var g1 := await _snap("")
		var d := _pixel_delta(g0, g1)
		print("ICE_THEME_CAPTURED ", tid, " anim_delta=", snappedf(d, 0.01))

	# 3. Compose 3-Theme Home + Gameplay + Gallery Master Sheet
	var pw := 270
	var ph := 480
	var pad := 12
	var cols := COMPLETED_ICE_IDS.size()
	var total_w := pad * (cols + 2) + pw * (cols + 1)
	var total_h := pad * 3 + ph * 2
	var sheet := Image.create(total_w, total_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.035, 0.058, 0.095, 1.0))

	for i in cols:
		var h_scaled := home_imgs[i].duplicate() as Image
		h_scaled.convert(Image.FORMAT_RGBA8)
		h_scaled.resize(pw, ph, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(h_scaled, Rect2i(0, 0, pw, ph), Vector2i(pad + i * (pw + pad), pad))

		var g_scaled := game_imgs[i].duplicate() as Image
		g_scaled.convert(Image.FORMAT_RGBA8)
		g_scaled.resize(pw, ph, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(g_scaled, Rect2i(0, 0, pw, ph), Vector2i(pad + i * (pw + pad), pad * 2 + ph))

	var gal_scaled := img_gal.duplicate() as Image
	gal_scaled.convert(Image.FORMAT_RGBA8)
	gal_scaled.resize(pw, ph, Image.INTERPOLATE_CUBIC)
	sheet.blit_rect(gal_scaled, Rect2i(0, 0, pw, ph), Vector2i(pad + cols * (pw + pad), pad))

	var sheet_path := rep_dir.path_join("ice_3_themes_comparison_sheet.png")
	sheet.save_png(sheet_path)
	print("ICE_3_SHEET_SAVED ", sheet_path)

	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_ICE_EXPANSION_OK")
	quit(0)
