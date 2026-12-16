extends SceneTree

## Movie Maker showcase (30 FPS) demonstrating the redesigned Home screen across
## all 4 kingdoms (Ocean -> Fire -> Ice -> Heaven), spotlighting the cameo portrait,
## top resource capsules, central sanctuary pedestal + interactive mascot tap, and
## primary Play CTA glint sweep.

var _main: Node
var _home: HomeView
var _gm: Node
var _elapsed := 0.0
var _stage := 0


func _initialize() -> void:
	call_deferred("_setup")


func _setup() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://qa_home_movie_save.json")
	_gm = root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))
	if _gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 2480
		st["hearts"] = 4
		st["last_heart_refill_unix"] = now_u - 12
		st["current_level_index"] = 12
		st["unlocked_themes"] = all_ids
		_gm.set("state", st)
		_gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 12, now_u))
		_gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	for _i in 3:
		await process_frame
	var splash := _main.get_node("UILayer/SplashView") as SplashView
	splash.debug_jump_to_loading(0.8)
	for _i in 2:
		await process_frame
	_main.call("show_home")
	_home = _main.get_node("UILayer/HomeView") as HomeView
	_gm.call("select_theme", "ocean_coral_lagoon")
	_home.refresh()
	_home.apply_safe_area(root)


func _process(delta: float) -> bool:
	if _home == null or _gm == null:
		return false
	_elapsed += delta
	if _stage == 0 and _elapsed >= 0.7:
		_stage = 1
		var pbtn := _home.find_child("PlayLevelButton", true, false) as Button
		if pbtn != null:
			pbtn.emit_signal("button_down")
	elif _stage == 1 and _elapsed >= 0.92:
		_stage = 2
		var pbtn := _home.find_child("PlayLevelButton", true, false) as Button
		if pbtn != null:
			pbtn.emit_signal("button_up")
	elif _stage == 2 and _elapsed >= 1.6:
		_stage = 3
		var hero := _home.find_child("HeroMascotDisplay", true, false) as MascotDisplay
		if hero != null:
			var htap := hero.find_child("MascotTapButton", true, false) as Button
			if htap != null:
				htap.emit_signal("pressed")
	elif _stage == 3 and _elapsed >= 3.0:
		_stage = 4
		_gm.call("select_theme", "fire_ember_valley")
	elif _stage == 4 and _elapsed >= 4.6:
		_stage = 5
		_gm.call("select_theme", "ice_frost_valley")
	elif _stage == 5 and _elapsed >= 6.2:
		_stage = 6
		_gm.call("select_theme", "heaven_cloud_garden")
	elif _stage == 6 and _elapsed >= 8.0:
		quit(0)
		return true
	return false
