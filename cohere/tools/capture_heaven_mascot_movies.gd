extends SceneTree

## Deterministic 18-second (540 frames @ 30 FPS) Movie Maker showcase:
## Demonstrates idle breathing, natural blinking, species shader articulation,
## tap reaction sparkles, Win celebration, and Animal Rescue across the first 4
## Heaven Kingdom mascots (Angel Bunny, Baby Pegasus, Celestial Unicorn, Divine Swan).

const CAPTURE_SAVE_PATH := "user://qa_heaven_mascot_movie_save.json"

const SEQUENCE_THEMES := [
	"heaven_cloud_garden",
	"heaven_golden_gates",
	"heaven_floating_paradise",
	"heaven_celestial_lotus",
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

	# 3.6s (108 frames) per mascot: idle + blink + species motion -> tap celebration burst
	for tid in SEQUENCE_THEMES:
		gm.call("select_theme", tid)
		await _wait_frames(64)
		if hero_m != null:
			var tap_btn := hero_m.find_child("MascotTapButton", true, false) as Button
			if tap_btn != null:
				tap_btn.emit_signal("pressed")
		await _wait_frames(44)

	# Quick 2.2s Win modal celebration (Celestial Unicorn) + Rescue board preview (Angel Bunny)
	var modals := main.get_node("UILayer/Modals") as Modals
	gm.call("select_theme", "heaven_floating_paradise")
	modals.show_perfect_win_modal(12, {"completed_count": 5, "coin_reward": 60}, func(_p: Variant = null) -> void: pass)
	await _wait_frames(48)
	modals.close_all()

	gm.call("select_theme", "heaven_cloud_garden")
	main.call("start_level", 30)
	modals.close_all()
	await _wait_frames(48)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("HEAVEN_MASCOTS_MOVIE_DONE")
	quit(0)
