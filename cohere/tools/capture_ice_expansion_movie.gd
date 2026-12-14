extends SceneTree

## Deterministic 24-second (720 frames @ 30 FPS) Movie Maker showcase cycling through
## all 8 Ice Kingdom environments (Frost Valley through Eternal Winter) across Home
## and Level 5 Gameplay, verifying snowfall, aurora curtains, frosted petals,
## frozen cave glow, and crystal sparkle animation cleanly.

const CAPTURE_SAVE_PATH := "user://qa_ice_movie_save.json"

const THEMES := [
	"ice_frost_valley",
	"ice_crystal_woods",
	"ice_frozen_falls",
	"ice_glacier_palace",
	"ice_aurora_lake",
	"ice_winter_bloom",
	"ice_frost_dragon",
	"ice_eternal_winter",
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

	# 3.0s (90f) per Ice environment: 45f Home + 45f Level 5 Gameplay = 720 frames = 24.0s
	for tid in THEMES:
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_frames(45)
		main.call("start_level", 4)
		await _wait_frames(45)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("ICE_EXPANSION_MOVIE_DONE")
	quit(0)
