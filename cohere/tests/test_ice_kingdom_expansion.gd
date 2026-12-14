extends SceneTree

## Automated integration & regression tests for the Ice Kingdom Expansion:
## - Preserves all 30 catalog themes and all 8 Ice Kingdom IDs, names & unlock levels (150..2050)
## - Validates 1080x1920 backgrounds, 200x310 previews, and 540x960 RGB masks for the 3 completed Ice themes
## - Exercises IceKingdomEnv activation, biome modes 0..2, particle budgets, Home/Game dims,
##   mutual exclusion with FireKingdomEnv / EmberValleyEnv, texture cleanup, and bake overwrite guard.

const SAVE_PATH := "user://test_ice_expansion_save.json"

const COMPLETED_ICE := {
	"ice_frost_valley":   {"name": "Frost Valley",   "unlock": 150, "mode": 0},
	"ice_crystal_woods":  {"name": "Crystal Woods",  "unlock": 260, "mode": 1},
	"ice_glacier_palace": {"name": "Glacier Palace", "unlock": 590, "mode": 2},
}

const PENDING_ICE := {
	"ice_frozen_falls":   {"name": "Frozen Falls",       "unlock": 400},
	"ice_aurora_lake":    {"name": "Aurora Lake",        "unlock": 820},
	"ice_winter_bloom":   {"name": "Winter Bloom",       "unlock": 1100},
	"ice_frost_dragon":   {"name": "Frost Dragon Realm", "unlock": 1500},
	"ice_eternal_winter": {"name": "Eternal Winter",     "unlock": 2050},
}

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("ICE_EXPANSION_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "ThemeCatalog retains 30 themes (got %d)" % all_t.size())

	# 1. Verify metadata & 3 assets for the 3 newly redesigned Ice environments
	for tid in COMPLETED_ICE:
		var exp: Dictionary = COMPLETED_ICE[tid]
		var t := ThemeCatalog.get_theme(tid)
		_check(str(t.get("id", "")) == tid, "ID intact for %s" % tid)
		_check(str(t.get("name", "")) == str(exp["name"]), "Name intact for %s" % tid)
		_check(int(t.get("unlock_levels", -1)) == int(exp["unlock"]), "Unlock level %d intact for %s" % [int(exp["unlock"]), tid])
		_check(IceKingdomEnv.supports_theme(tid), "IceKingdomEnv supports %s" % tid)

		var bg_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/%s.png" % tid))
		_check(bg_img != null and bg_img.get_width() == 1080 and bg_img.get_height() == 1920,
			"%s bg is 1080x1920" % tid)
		var prev_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/previews/%s.png" % tid))
		_check(prev_img != null and prev_img.get_width() == 200 and prev_img.get_height() == 310,
			"%s preview is 200x310" % tid)
		var mask_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/ice_masks/%s_mask.png" % tid))
		_check(mask_img != null and mask_img.get_width() == 540 and mask_img.get_height() == 960,
			"%s mask is 540x960" % tid)

	# 2. Verify pending Ice themes stay safely preserved without errors
	for tid in PENDING_ICE:
		var exp_p: Dictionary = PENDING_ICE[tid]
		var tp := ThemeCatalog.get_theme(tid)
		_check(str(tp.get("name", "")) == str(exp_p["name"]), "Pending Ice name intact for %s" % tid)
		_check(int(tp.get("unlock_levels", -1)) == int(exp_p["unlock"]), "Pending Ice unlock intact for %s" % tid)
		_check(not IceKingdomEnv.supports_theme(tid), "Quota-pending %s falls back safely to preserved catalog bg" % tid)

	# 3. Overwrite guard check in bake_elemental_themes.gd
	var bake_src := FileAccess.get_file_as_string("res://tools/bake_elemental_themes.gd")
	_check(bake_src.contains("ice_frost_valley") and bake_src.contains("ice_crystal_woods") and bake_src.contains("ice_glacier_palace"),
		"bake_elemental_themes.gd protects completed Ice Kingdom art from overwrites")

	# 4. Runtime lifecycle checks in main.tscn
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for item in all_t:
			all_ids.append(str(item["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "ocean_coral_lagoon"
		st["coins"] = 2000
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.06)

	var ember_env := main.get_node_or_null("BackgroundLayer/EmberValleyEnv") as EmberValleyEnv
	var fire_env := main.get_node_or_null("BackgroundLayer/FireKingdomEnv") as FireKingdomEnv
	var ice_env := main.get_node_or_null("BackgroundLayer/IceKingdomEnv") as IceKingdomEnv
	_check(ice_env != null, "IceKingdomEnv attached under BackgroundLayer")

	if ice_env != null and fire_env != null and ember_env != null:
		gm.call("select_theme", "ocean_coral_lagoon")
		main.call("show_home")
		await _wait_seconds(0.04)
		_check(not ice_env.is_active() and ice_env.get_particle_count() == 0, "IceKingdomEnv inactive on Ocean")

		for tid in COMPLETED_ICE:
			gm.call("select_theme", tid)
			await _wait_seconds(0.04)
			_check(ice_env.is_active(), "IceKingdomEnv active for %s" % tid)
			_check(not fire_env.is_active() and not ember_env.is_active(), "Fire envs stay inactive for %s" % tid)
			_check(ice_env.get_active_theme_id() == tid, "Active theme ID matches %s" % tid)
			_check(ice_env.get_particle_count() == IceKingdomEnv.PARTICLE_BUDGET, "Particle budget active for %s" % tid)
			var imat := ice_env.get("_mat") as ShaderMaterial
			_check(imat != null and int(imat.get_shader_parameter("theme_mode")) == int(COMPLETED_ICE[tid]["mode"]),
				"Shader theme_mode matches for %s" % tid)

		gm.call("select_theme", "fire_ember_valley")
		await _wait_seconds(0.04)
		_check(ember_env.is_active() and not ice_env.is_active(), "Switching to Fire releases IceKingdomEnv")
		_check(ice_env.get("_base_tex_ref") == null, "IceKingdomEnv frees texture on Fire switch")

		gm.call("select_theme", "ice_aurora_lake")
		await _wait_seconds(0.04)
		_check(not ice_env.is_active(), "Quota-pending Ice theme falls back cleanly without IceKingdomEnv error")

	main.queue_free()
	await _wait_seconds(0.04)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("ICE_EXPANSION_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
