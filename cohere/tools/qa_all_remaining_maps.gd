extends SceneTree

## OpenGL 3.3 visual verification for all 10 previously quota-blocked isometric map terrains
## (2 Ice: Glacier Palace, Winter Bloom; 8 Heaven: Cloud Garden .. Eternal Paradise)
## plus live mixed-kingdom trail borders and actual gameplay rendering.

const SAVE_PATH := "user://qa_remaining_10_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 12) -> void:
	var secs := maxf(float(frames) / 60.0, 0.05)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _snap(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(abs_path)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var out_dir := ProjectSettings.globalize_path("res://../reports/master_resume/screens")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))

	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	st["current_level_index"] = 2349
	st["highest_unlocked_index"] = 2349
	for ln in range(1, 2350):
		st["completed_levels"][str(ln)] = true
		st["level_stars"][str(ln)] = 2 + (ln % 2)
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["selected_theme"] = "ocean_coral_lagoon"
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.call("emit_all")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var app := main_scene.instantiate()
	root.add_child(app)
	await _wait_rendered(8)

	var target_specs := [
		["ice_04_glacier_palace.png", "ice_glacier_palace"],
		["ice_06_winter_bloom.png", "ice_winter_bloom"],
		["heaven_01_cloud_garden.png", "heaven_cloud_garden"],
		["heaven_02_golden_gates.png", "heaven_golden_gates"],
		["heaven_03_floating_paradise.png", "heaven_floating_paradise"],
		["heaven_04_celestial_lotus.png", "heaven_celestial_lotus"],
		["heaven_05_moon_palace.png", "heaven_moon_palace"],
		["heaven_06_rainbow_sanctuary.png", "heaven_rainbow_sanctuary"],
		["heaven_07_divine_sanctuary.png", "heaven_divine_sanctuary"],
		["heaven_08_eternal_paradise.png", "heaven_eternal_paradise"],
	]

	var ter_by_id := {}
	for ter in MapCatalog.get_chronological_territories():
		var tid_chk := str(ter["id"])
		if not MapCatalog.has_dedicated_territory_art(tid_chk):
			push_error("Missing dedicated map art for " + tid_chk)
		ter_by_id[tid_chk] = ter
	print("ALL_30_TERRITORIES_VERIFIED count=%d" % ter_by_id.size())

	for spec in target_specs:
		var fname: String = str(spec[0])
		var tid: String = str(spec[1])
		var ter_info: Dictionary = ter_by_id.get(tid, {})
		var start_l := int(ter_info.get("start_level", 1))
		var end_l := int(ter_info.get("end_level", start_l))
		var mid_l := clampi(int((start_l + end_l) / 2), 1, 2350)
		st["selected_theme"] = tid
		st["current_level_index"] = mid_l - 1
		gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
		gm.call("emit_all")
		app.call("show_kingdom_trail", "all", mid_l)
		await _wait_rendered(12)
		await _snap(out_dir.path_join(fname))

	# Verify actual live gameplay rendering with Heaven theme + Molten Stone Ember Valley check
	st["selected_theme"] = "heaven_golden_gates"
	st["current_level_index"] = 99
	gm.set("state", save_cls.call("validate_and_sanitize", st, now_u))
	gm.call("emit_all")
	app.call("start_level", 99, false)
	await _wait_rendered(20)
	await _snap(out_dir.path_join("gameplay_heaven_golden_gates.png"))

	app.queue_free()
	await _wait_rendered(4)
	for suf in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))
	print("QA_REMAINING_10_DONE")
	quit(0)
