extends SceneTree

## Deterministic 21-second (630 frames @ 30 FPS) Movie Maker showcase cycling through
## all 7 new Fire Kingdom expansion environments (Molten Caverns, Crimson Dunes, Phoenix Temple,
## Obsidian Fortress, Blazing Forest, Dragon's Summit, Eternal Sun) across Home and Gameplay.

const CAPTURE_SAVE_PATH := "user://qa_fire_movie_save.json"

const THEMES := [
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

	# Show each of the 7 environments (~3.0s each: 45f Home showcase + 45f live Level 5 Gameplay = 630 frames = 21.0s)
	for tid in THEMES:
		gm.call("select_theme", tid)
		main.call("show_home")
		await _wait_frames(45)
		main.call("start_level", 4)
		await _wait_frames(45)

	if FileAccess.file_exists(CAPTURE_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAPTURE_SAVE_PATH))

	print("FIRE_EXPANSION_MOVIE_DONE")
	quit(0)
