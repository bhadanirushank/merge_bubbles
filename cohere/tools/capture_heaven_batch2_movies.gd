extends SceneTree

## Deterministic 18-second (540 frames @ 30 FPS) Movie Maker showcase for
## Heaven Kingdom Batch 2 mascots: Moonlight Kitten, Rainbow Peacock (with separated
## expanding rainbow fan), Golden Deer, and Celestial Griffin.

const CAPTURE_SAVE_PATH := "user://qa_heaven_b2_movie_save.json"

const SEQUENCE_THEMES := [
	"heaven_moon_palace",
	"heaven_rainbow_sanctuary",
	"heaven_divine_sanctuary",
	"heaven_eternal_paradise",
]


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
		st["selected_theme"] = SEQUENCE_THEMES[0]
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)
	main.call("show_home")
	await _wait_frames(6)

	var home := main.get_node("UILayer/HomeView") as HomeView
	var hero_m := home.find_child("HeroMascotDisplay", true, false) as MascotDisplay

	for tid in SEQUENCE_THEMES:
		gm.call("select_theme", tid)
		await _wait_frames(64)
		if hero_m != null:
			var tap_btn := hero_m.find_child("MascotTapButton", true, false) as Button
			if tap_btn != null:
				tap_btn.emit_signal("pressed")
		await _wait_frames(44)

	var modals := main.get_node("UILayer/Modals") as Modals
	gm.call("select_theme", "heaven_eternal_paradise")
	modals.show_perfect_win_modal(12, {"completed_count": 5, "coin_reward": 60}, func(_p: Variant = null) -> void: pass)
	await _wait_frames(48)
	modals.close_all()

	gm.call("select_theme", "heaven_rainbow_sanctuary")
	main.call("start_level", 30)
	modals.close_all()
	await _wait_frames(48)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("HEAVEN_B2_MOVIE_DONE")
	quit(0)
