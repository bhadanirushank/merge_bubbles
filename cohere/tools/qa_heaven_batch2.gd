extends SceneTree

## OpenGL 3.3 Visual QA Harness for Heaven Animals Batch 2 (Moonlight Kitten,
## Rainbow Peacock, Golden Deer, Celestial Griffin) + complete 8/8 Heaven collage.

const QA_SAVE_PATH := "user://qa_heaven_b2_save.json"

const HEAVEN_B2_THEMES := [
	{"tid": "heaven_moon_palace",       "mid": "mascot_heaven_moonlight_kitten"},
	{"tid": "heaven_rainbow_sanctuary", "mid": "mascot_heaven_rainbow_peacock"},
	{"tid": "heaven_divine_sanctuary",  "mid": "mascot_heaven_golden_deer"},
	{"tid": "heaven_eternal_paradise",  "mid": "mascot_heaven_celestial_griffin"},
]

const ALL_8_HEAVEN := [
	"heaven_cloud_garden", "heaven_golden_gates", "heaven_floating_paradise", "heaven_celestial_lotus",
	"heaven_moon_palace", "heaven_rainbow_sanctuary", "heaven_divine_sanctuary", "heaven_eternal_paradise",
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


func _build_sheet(imgs: Array[Image], cols: int, tw: int, th: int, pad: int, bg: Color, out_p: String) -> void:
	if imgs.is_empty():
		return
	var rows := int(ceil(float(imgs.size()) / float(cols)))
	var sheet := Image.create(pad * (cols + 1) + tw * cols, pad * (rows + 1) + th * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(bg)
	for i in imgs.size():
		var col := i % cols
		var row := i / cols
		var sc := imgs[i].duplicate() as Image
		sc.convert(Image.FORMAT_RGBA8)
		sc.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(sc, Rect2i(0, 0, tw, th), Vector2i(pad + col * (tw + pad), pad + row * (th + pad)))
	sheet.save_png(out_p)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/heaven_animals_batch_2_external_art")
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
		st["selected_theme"] = "heaven_moon_palace"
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

	# 1. All 8 Heaven Homes (4x2 sheet) + Batch 2 Home 4x1 sheet
	var all8_imgs: Array[Image] = []
	for idx in ALL_8_HEAVEN.size():
		var tid: String = ALL_8_HEAVEN[idx]
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_rendered(22)
		all8_imgs.append(await _snap(screens_dir.path_join("%02d_%s_home.png" % [idx + 1, tid])))
	_build_sheet(all8_imgs, 4, 270, 480, 12, Color(0.11, 0.09, 0.20, 1.0), rep_dir.path_join("heaven_all_8_home_sheet.png"))
	_build_sheet(all8_imgs.slice(4, 8), 4, 270, 480, 12, Color(0.11, 0.09, 0.20, 1.0), rep_dir.path_join("heaven_b2_4_home_sheet.png"))

	# 2. UI & Gameplay Integrations (Win, Fail, Splash, Gallery Heaven 8/8, Rescue, Adventure Map Trail)
	var int_imgs: Array[Image] = []

	gm.call("select_theme", "heaven_eternal_paradise")
	main.call("show_home")
	await _wait_rendered(8)
	modals.show_perfect_win_modal(12, {"completed_count": 5, "coin_reward": 60}, func(_p: Variant = null) -> void: pass)
	await _wait_rendered(16)
	int_imgs.append(await _snap(screens_dir.path_join("09_win_griffin.png")))
	modals.close_all()

	gm.call("select_theme", "heaven_divine_sanctuary")
	modals.show_level_failed_modal(func() -> void: pass, func() -> void: pass, 5)
	await _wait_rendered(14)
	int_imgs.append(await _snap(screens_dir.path_join("10_fail_deer.png")))
	modals.close_all()

	gm.call("select_theme", "heaven_moon_palace")
	main.call("show_splash", 4.0)
	var splash_v := main.get_node("UILayer/SplashView") as SplashView
	splash_v.debug_jump_to_loading(0.65)
	await _wait_rendered(14)
	int_imgs.append(await _snap(screens_dir.path_join("11_splash_kitten.png")))

	main.call("show_home")
	await _wait_rendered(8)
	modals.show_themes_modal()
	await _wait_rendered(6)
	var h_filter := modals.find_child("FilterBtn_heaven", true, false) as BaseButton
	if h_filter != null:
		h_filter.emit_signal("pressed")
	await _wait_rendered(12)
	int_imgs.append(await _snap(screens_dir.path_join("12_gallery_heaven_all8.png")))
	modals.close_all()

	gm.call("select_theme", "heaven_rainbow_sanctuary")
	main.call("start_level", 30)
	modals.close_all()
	await _wait_rendered(42)
	int_imgs.append(await _snap(screens_dir.path_join("13_rescue_peacock_board.png")))

	gm.call("select_theme", "heaven_eternal_paradise")
	main.call("show_kingdom_trail", "heaven", 46)
	await _wait_rendered(18)
	int_imgs.append(await _snap(screens_dir.path_join("14_adventure_trail_griffin.png")))

	_build_sheet(int_imgs, 3, 270, 480, 12, Color(0.11, 0.09, 0.20, 1.0), rep_dir.path_join("heaven_b2_integrations_sheet.png"))

	main.queue_free()
	await _wait_rendered(3)
	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_HEAVEN_B2_OK")
	quit(0)
