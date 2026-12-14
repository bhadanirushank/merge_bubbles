extends SceneTree

## Developer-only Visual QA Harness for the Ice Kingdom 3D Mascots:
## Captures Home screens across all 8 Ice themes, all 5 pose variants (idle, win, sad, sleep, portrait)
## for the 5 completed Ice animals, and Gallery portraits + Win + Fail + Splash modal screens
## inside reports/ice_kingdom_mascots/.

const QA_SAVE_PATH := "user://qa_ice_mascots_save.json"

const ALL_ICE_THEMES := [
	{"tid": "ice_frost_valley",   "mid": "mascot_ice_penguin"},
	{"tid": "ice_crystal_woods",  "mid": "mascot_ice_arctic_fox"},
	{"tid": "ice_frozen_falls",   "mid": "mascot_ice_seal"},
	{"tid": "ice_glacier_palace", "mid": "mascot_ice_snowy_owl"},
	{"tid": "ice_aurora_lake",    "mid": "mascot_ice_reindeer"},
	{"tid": "ice_winter_bloom",   "mid": "mascot_ocean_octopus"},
	{"tid": "ice_frost_dragon",   "mid": "mascot_ocean_octopus"},
	{"tid": "ice_eternal_winter", "mid": "mascot_ocean_octopus"},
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


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/ice_kingdom_mascots")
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
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(5, now_u, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(6)

	var modals := main.get_node("UILayer/Modals") as Modals
	var splash := main.get_node("UILayer/SplashView") as SplashView

	# 1. Home screens for all 8 Ice themes (4x2 contact sheet)
	var home_imgs: Array[Image] = []
	for idx in ALL_ICE_THEMES.size():
		var item: Dictionary = ALL_ICE_THEMES[idx]
		var tid: String = str(item["tid"])
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_rendered(24)
		var img := await _snap(screens_dir.path_join("%02d_%s_home.png" % [idx + 1, tid]))
		home_imgs.append(img)

	var hw := 270
	var hh := 480
	var pad := 12
	var home_sheet := Image.create(pad * 5 + hw * 4, pad * 3 + hh * 2, false, Image.FORMAT_RGBA8)
	home_sheet.fill(Color(0.035, 0.058, 0.095, 1.0))
	for i in home_imgs.size():
		var col := i % 4
		var row := int(i / 4.0)
		var sc := home_imgs[i].duplicate() as Image
		sc.convert(Image.FORMAT_RGBA8)
		sc.resize(hw, hh, Image.INTERPOLATE_CUBIC)
		home_sheet.blit_rect(sc, Rect2i(0, 0, hw, hh), Vector2i(pad + col * (hw + pad), pad + row * (hh + pad)))
	home_sheet.save_png(rep_dir.path_join("ice_mascots_8_home_sheet.png"))

	# 2. All 5 Pose Variants Sheet for the 5 completed Ice mascots (5 rows x 5 cols)
	var cw := 200
	var pkeys := ["idle", "win", "sad", "sleep", "portrait"]
	var completed := ALL_ICE_THEMES.slice(0, 5)
	var pose_sheet := Image.create(pad * 6 + cw * 5, pad * 6 + cw * completed.size(), false, Image.FORMAT_RGBA8)
	pose_sheet.fill(Color(0.055, 0.095, 0.165, 1.0))
	for row_idx in completed.size():
		var mid_r: String = str(completed[row_idx]["mid"])
		for col_idx in pkeys.size():
			var tex := MascotCatalog.load_pose_texture(mid_r, pkeys[col_idx])
			if tex != null:
				var pimg := tex.get_image().duplicate() as Image
				pimg.convert(Image.FORMAT_RGBA8)
				pimg.resize(cw, cw, Image.INTERPOLATE_CUBIC)
				pose_sheet.blend_rect(pimg, Rect2i(0, 0, cw, cw), Vector2i(pad + col_idx * (cw + pad), pad + row_idx * (cw + pad)))
	pose_sheet.save_png(rep_dir.path_join("ice_mascots_5_poses_sheet.png"))

	# 3. Gallery + Win + Fail + Splash live integrations
	gm.call("select_theme", "ice_frost_valley")
	main.call("show_home")
	await _wait_rendered(12)
	modals.show_themes_modal()
	await _wait_rendered(16)
	var f_ice := modals.find_child("FilterBtn_ice", true, false) as Button
	if f_ice != null:
		f_ice.emit_signal("pressed")
	await _wait_rendered(14)
	var img_gal := await _snap(screens_dir.path_join("ice_mascots_gallery.png"))
	modals.close_all()
	await _wait_rendered(4)

	modals.show_perfect_win_modal(5, {"completed_count": 5, "coin_reward": 50}, func(_p: Variant = null) -> void: pass)
	await _wait_rendered(18)
	var img_win := await _snap(screens_dir.path_join("ice_penguin_win_modal.png"))
	modals.close_all()
	await _wait_rendered(4)

	gm.call("select_theme", "ice_crystal_woods")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_rendered(18)
	var img_fail := await _snap(screens_dir.path_join("arctic_fox_fail_modal.png"))
	modals.close_all()
	await _wait_rendered(4)

	gm.call("select_theme", "ice_frozen_falls")
	main.call("show_splash", 1.5)
	await _wait_rendered(14)
	var img_splash := await _snap(screens_dir.path_join("seal_pup_splash.png"))

	var mw := 340
	var mh := 604
	var modal_sheet := Image.create(pad * 5 + mw * 4, pad * 2 + mh, false, Image.FORMAT_RGBA8)
	modal_sheet.fill(Color(0.035, 0.058, 0.095, 1.0))
	var m_list := [img_gal, img_win, img_fail, img_splash]
	for idx in m_list.size():
		var ms := m_list[idx].duplicate() as Image
		ms.convert(Image.FORMAT_RGBA8)
		ms.resize(mw, mh, Image.INTERPOLATE_CUBIC)
		modal_sheet.blit_rect(ms, Rect2i(0, 0, mw, mh), Vector2i(pad + idx * (mw + pad), pad))
	modal_sheet.save_png(rep_dir.path_join("ice_mascots_modals_and_splash.png"))

	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_ICE_MASCOTS_OK")
	quit(0)
