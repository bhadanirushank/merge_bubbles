extends SceneTree

## Deterministic 15-second (450 frames @ 30 FPS) Movie Maker showcase cycling through
## the 3 newly completed Ice Kingdom environments (Frost Valley, Crystal Woods, Glacier Palace)
## across Home and Level 5 Gameplay, verifying snowfall, crystal sparkles, cold mist, and legibility.

const CAPTURE_SAVE_PATH := "user://qa_ice_movie_save.json"

const THEMES := [
	"ice_frost_valley",
	"ice_crystal_woods",
	"ice_glacier_palace",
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
		st["selected_theme"] = THEMES[0]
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

	# 5.0s (150f) per completed Ice environment: 75f Home + 75f Level 5 Gameplay
	for tid in THEMES:
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_frames(75)
		main.call("start_level", 4)
		await _wait_frames(75)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("ICE_EXPANSION_MOVIE_DONE")
	quit(0)
