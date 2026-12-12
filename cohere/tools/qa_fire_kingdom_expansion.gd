extends SceneTree

## Developer-only Visual QA Harness for the 7 Fire Kingdom Expansion Themes:
## Captures Home, Gameplay Level 5, Updated Gallery, and builds an 8-theme comparison
## contact sheet (preserved Ember Valley + 7 new environments) inside reports/fire_kingdom_premium_expansion/.

const QA_SAVE_PATH := "user://qa_fire_expansion_save.json"

const FIRE_IDS := [
	"fire_ember_valley",
	"fire_molten_caverns",
	"fire_crimson_dunes",
	"fire_phoenix_temple",
	"fire_obsidian_fortress",
	"fire_blazing_forest",
	"fire_dragon_summit",
	"fire_eternal_sun",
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

	var rep_dir := ProjectSettings.globalize_path("res://../reports/fire_kingdom_premium_expansion")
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

	var modals := main.get_node("UILayer/Modals") as Modals
	var hud := main.get_node("UILayer/GameHUD") as GameHUD
	var bc := main.get_node("BoardLayer/BoardController") as BoardController

	# 1. Capture Gallery (Fire Kingdom filter showing all 8 custom cards)
	main.call("show_home")
	await _wait_rendered(12)
	modals.show_themes_modal()
	await _wait_rendered(16)
	var f_fire := modals.find_child("FilterBtn_fire", true, false) as Button
	if f_fire != null:
		f_fire.emit_signal("pressed")
	await _wait_rendered(14)
	await _snap(rep_dir.path_join("fire_gallery_updated.png"))
	modals.close_all()
	await _wait_rendered(6)

	# 2. Capture Home & Level 5 Gameplay for all 8 Fire themes + check animation delta
	var home_imgs: Array[Image] = []
	var game_imgs: Array[Image] = []

	for idx in FIRE_IDS.size():
		var tid: String = FIRE_IDS[idx]
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_rendered(20)
		var h0 := await _snap(screens_dir.path_join("%02d_%s_home.png" % [idx + 1, tid]))
		home_imgs.append(h0)

		main.call("start_level", 4)
		await _wait_rendered(78)
		var g0 := await _snap(screens_dir.path_join("%02d_%s_gameplay_l5.png" % [idx + 1, tid]))
		game_imgs.append(g0)

		# Verify animation continues visibly over 1.2s in gameplay
		await create_timer(1.2).timeout
		for _f in 3:
			await process_frame
		var g1 := await _snap("")
		var d := _pixel_delta(g0, g1)
		print("FIRE_THEME_CAPTURED ", tid, " anim_delta=", snappedf(d, 0.01))

	# 3. Compose 8-Theme Master Comparison Sheet (8 columns x 2 rows: Home over Gameplay L5)
	var pw := 220
	var ph := 391
	var pad := 12
	var cols := FIRE_IDS.size()
	var total_w := pad * (cols + 1) + pw * cols
	var total_h := pad * 3 + ph * 2
	var sheet := Image.create(total_w, total_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.028, 0.035, 1.0))

	for i in cols:
		var h_scaled := home_imgs[i].duplicate() as Image
		h_scaled.convert(Image.FORMAT_RGBA8)
		h_scaled.resize(pw, ph, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(h_scaled, Rect2i(0, 0, pw, ph), Vector2i(pad + i * (pw + pad), pad))

		var g_scaled := game_imgs[i].duplicate() as Image
		g_scaled.convert(Image.FORMAT_RGBA8)
		g_scaled.resize(pw, ph, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(g_scaled, Rect2i(0, 0, pw, ph), Vector2i(pad + i * (pw + pad), pad * 2 + ph))

	var sheet_path := rep_dir.path_join("fire_8_themes_comparison_sheet.png")
	sheet.save_png(sheet_path)
	print("FIRE_8_SHEET_SAVED ", sheet_path)

	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE_PATH))

	print("QA_FIRE_EXPANSION_OK")
	quit(0)
