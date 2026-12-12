extends SceneTree

## Records a deterministic 17-second (510 frames @ 30 FPS) Movie Maker showcase
## of the redesigned Ember Valley (`fire_ember_valley`) across Home, Gallery & Level 5 Gameplay,
## highlighting magma flow, waterfalls, flames, heat shimmer, smoke, and embers.

const CAPTURE_SAVE_PATH := "user://qa_ember_movie_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_frames(count: int) -> void:
	for _i in count:
		await process_frame


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", CAPTURE_SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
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
	await _wait_frames(4)

	# 1. Home screen animation showcase (5.0s = 150 frames @ 30 FPS)
	main.call("show_home")
	await _wait_frames(150)

	# 2. Brief Gallery preview showing Ember Valley card (2.0s = 60 frames)
	var modals := main.get_node("UILayer/Modals") as Modals
	modals.show_themes_modal()
	await _wait_frames(12)
	var f_fire := modals.find_child("FilterBtn_fire", true, false) as Button
	if f_fire != null:
		f_fire.emit_signal("pressed")
	await _wait_frames(48)
	modals.close_all()
	await _wait_frames(8)

	# 3. Level 5 gameplay with continuous embers, heat haze, waterfalls & flames (10.0s = 300 frames)
	main.call("start_level", 4)
	await _wait_frames(300)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("EMBER_MOVIE_CAPTURE_DONE")
	quit(0)
