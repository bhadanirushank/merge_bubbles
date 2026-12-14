extends SceneTree

## Deterministic 25-second (750 frames @ 30 FPS) Movie Maker showcase:
## Demonstrates continuous idle breathing, natural blinking, species articulation,
## and tap celebration across all 5 newly generated Fire Kingdom mascots
## (Baby Phoenix, Obsidian Wolf, Fire Fox, Flame Lion, Solar Bird).

const CAPTURE_SAVE_PATH := "user://qa_fire_mascot_movie_save.json"

const SEQUENCE_THEMES := [
	"fire_phoenix_temple",
	"fire_obsidian_fortress",
	"fire_blazing_forest",
	"fire_dragon_summit",
	"fire_eternal_sun",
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

	# 5.0s (150 frames) per mascot: ~3s continuous idle+blink + tap reaction + recovery
	for tid in SEQUENCE_THEMES:
		gm.call("select_theme", tid)
		await _wait_frames(90)
		if hero_m != null:
			var tap_btn := hero_m.find_child("MascotTapButton", true, false) as Button
			if tap_btn != null:
				tap_btn.emit_signal("pressed")
		await _wait_frames(60)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("FIRE_MASCOTS_MOVIE_DONE")
	quit(0)
