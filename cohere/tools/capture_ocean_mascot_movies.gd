extends SceneTree

## Records deterministic 30 FPS Movie Maker videos for:
## 1) Individual 10.5s animal idle + natural blink + tap reaction animations (CAPTURE_MASCOT_THEME=<theme_id>)
## 2) Full 6-theme switching sequence in Gallery + Home crossfade (CAPTURE_MASCOT_MODE=switch_all)

func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var mode := OS.get_environment("CAPTURE_MASCOT_MODE")
	var req_theme := OS.get_environment("CAPTURE_MASCOT_THEME")
	if req_theme == "":
		req_theme = "ocean_coral_lagoon"

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://capture_ocean_mascot_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", 1733570000)
		st["unlocked_themes"] = [
			"ocean_coral_lagoon", "ocean_lost_atlantis", "ocean_jellyfish_forest",
			"ocean_treasure_bay", "ocean_pearl_cavern", "ocean_midnight"
		]
		st["selected_theme"] = req_theme
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)
	main.call("show_home")
	await _wait_frames(8)

	var home := main.get_node("UILayer/HomeView") as HomeView
	var modals := main.get_node("UILayer/Modals") as Modals
	var hero_m := home.find_child("HeroMascotDisplay", true, false) as MascotDisplay

	if mode == "switch_all":
		# Show transitions across all 6 Ocean themes via Gallery & Home live
		await _wait_frames(30)
		modals.show_themes_modal()
		await _wait_frames(22)
		var f_ocean := modals.find_child("FilterBtn_ocean", true, false) as Button
		if f_ocean != null:
			f_ocean.emit_signal("pressed")
		await _wait_frames(18)

		for tid in ["ocean_lost_atlantis", "ocean_jellyfish_forest", "ocean_treasure_bay", "ocean_pearl_cavern", "ocean_midnight", "ocean_coral_lagoon"]:
			gm.call("select_theme", tid)
			await _wait_frames(28)

		modals.close_all()
		await _wait_frames(15)
		for tid in ["ocean_lost_atlantis", "ocean_jellyfish_forest", "ocean_treasure_bay", "ocean_pearl_cavern", "ocean_midnight"]:
			gm.call("select_theme", tid)
			await _wait_frames(36)
	else:
		# Record 10.5 seconds (315+ rendered frames at --fixed-fps 30) of continuous idle animation, blink, and a playful tap at ~6.5s
		await _wait_frames(195)
		if hero_m != null:
			var tap_btn := hero_m.find_child("MascotTapButton", true, false) as Button
			if tap_btn != null:
				tap_btn.emit_signal("pressed")
		await _wait_frames(130)

	quit(0)
