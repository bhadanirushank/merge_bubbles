extends SceneTree

## Records the Gallery kingdom filtering, locked vs unlocked card states,
## live theme switching, and Milestone Unlock Celebration modal at 30 FPS.

func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://capture_gal_flow_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", 1733570000)
		st["unlocked_themes"] = [
			"ocean_coral_lagoon", "ocean_lost_atlantis", "ocean_jellyfish_forest",
			"fire_ember_valley", "ice_frost_valley", "heaven_cloud_garden"
		]
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(6)
	main.call("show_home")
	await _wait_frames(22)

	var modals := main.get_node("UILayer/Modals") as Modals
	modals.show_themes_modal()
	await _wait_frames(28)

	for k in ["ocean", "fire", "ice", "heaven", "all"]:
		var btn := modals.find_child("FilterBtn_%s" % k, true, false) as Button
		if btn != null:
			btn.emit_signal("pressed")
		await _wait_frames(24)

	# Switch live to Fire -> Heaven -> Ocean
	for tid in ["fire_ember_valley", "heaven_cloud_garden", "ocean_coral_lagoon"]:
		gm.call("select_theme", tid)
		await _wait_frames(22)

	modals.close_all()
	await _wait_frames(15)

	# Milestone Unlock Celebration Demo
	var demo_unl := ThemeCatalog.get_theme("heaven_eternal_paradise")
	modals.show_theme_unlock_modal(demo_unl, func() -> void: pass)
	await _wait_frames(38)
	var apply_btn := modals.find_child("UnlockApplyThemeButton", true, false) as Button
	if apply_btn != null:
		apply_btn.emit_signal("pressed")
	await _wait_frames(25)

	quit(0)
