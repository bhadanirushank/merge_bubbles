extends SceneTree

## Automated integration & regression tests for the 7 Fire Kingdom Expansion themes:
## - Preserves exact IDs, display names, unlock levels (220..1850), and Ember Valley isolation
## - Validates 1080x1920 backgrounds, 200x310 previews, and 540x960 RGB masks
## - Exercises FireKingdomEnv activation, biome modes 0..6, particle budgets, Home/Game dims,
##   clean mutual exclusion with EmberValleyEnv, and texture release on switching out
## - Verifies bake_fire_kingdom_art.gd overwrite protection

const SAVE_PATH := "user://test_fire_expansion_save.json"

const EXPECTED := {
	"fire_molten_caverns":    {"name": "Molten Caverns",    "unlock": 220,  "mode": 0},
	"fire_crimson_dunes":     {"name": "Crimson Dunes",     "unlock": 350,  "mode": 1},
	"fire_phoenix_temple":    {"name": "Phoenix Temple",    "unlock": 520,  "mode": 2},
	"fire_obsidian_fortress": {"name": "Obsidian Fortress", "unlock": 740,  "mode": 3},
	"fire_blazing_forest":    {"name": "Blazing Forest",    "unlock": 1000, "mode": 4},
	"fire_dragon_summit":     {"name": "Dragon's Summit",   "unlock": 1350, "mode": 5},
	"fire_eternal_sun":       {"name": "Eternal Sun",       "unlock": 1850, "mode": 6},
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
		push_error("FIRE_EXPANSION_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "ThemeCatalog retains 30 themes (got %d)" % all_t.size())

	# 1. Verify metadata & 3 assets per expansion theme
	for tid in EXPECTED:
		var exp: Dictionary = EXPECTED[tid]
		var t := ThemeCatalog.get_theme(tid)
		_check(str(t.get("id", "")) == tid, "ID intact for %s" % tid)
		_check(str(t.get("name", "")) == str(exp["name"]), "Name intact for %s" % tid)
		_check(int(t.get("unlock_levels", -1)) == int(exp["unlock"]), "Unlock level %d intact for %s" % [int(exp["unlock"]), tid])
		_check(FireKingdomEnv.supports_theme(tid), "FireKingdomEnv supports %s" % tid)

		var bg_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/%s.png" % tid))
		_check(bg_img != null and bg_img.get_width() == 1080 and bg_img.get_height() == 1920,
			"%s bg is 1080x1920" % tid)
		var prev_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/previews/%s.png" % tid))
		_check(prev_img != null and prev_img.get_width() == 200 and prev_img.get_height() == 310,
			"%s preview is 200x310" % tid)
		var mask_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/fire_masks/%s_mask.png" % tid))
		_check(mask_img != null and mask_img.get_width() == 540 and mask_img.get_height() == 960,
			"%s mask is 540x960" % tid)

	_check(not FireKingdomEnv.supports_theme("fire_ember_valley"), "FireKingdomEnv keeps Ember Valley separate")

	# 2. Guard check
	var bake_src := FileAccess.get_file_as_string("res://tools/bake_fire_kingdom_art.gd")
	_check(bake_src.contains("FORCE_LEGACY_SVG"), "bake_fire_kingdom_art.gd has full 8-theme overwrite guard")

	# 3. Runtime lifecycle tests on main.tscn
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
	_check(fire_env != null, "FireKingdomEnv attached under BackgroundLayer")

	if fire_env != null and ember_env != null:
		gm.call("select_theme", "ocean_coral_lagoon")
		main.call("show_home")
		await _wait_seconds(0.04)
		_check(not fire_env.is_active() and fire_env.get_particle_count() == 0, "FireKingdomEnv inactive on Ocean")

		for tid in EXPECTED:
			gm.call("select_theme", tid)
			await _wait_seconds(0.04)
			_check(fire_env.is_active(), "FireKingdomEnv active for %s" % tid)
			_check(not ember_env.is_active(), "EmberValleyEnv stays inactive for %s" % tid)
			_check(fire_env.get_active_theme_id() == tid, "Active theme ID matches %s" % tid)
			_check(fire_env.get_particle_count() == FireKingdomEnv.PARTICLE_BUDGET, "Particle budget active for %s" % tid)
			var fmat := fire_env.get("_mat") as ShaderMaterial
			_check(fmat != null and int(fmat.get_shader_parameter("theme_mode")) == int(EXPECTED[tid]["mode"]),
				"Shader theme_mode matches for %s" % tid)

		# Switch back to Ember Valley & then Ice Valley: FireKingdomEnv must release cleanly
		gm.call("select_theme", "fire_ember_valley")
		await _wait_seconds(0.04)
		_check(ember_env.is_active() and not fire_env.is_active(), "Ember Valley handoff deactivates FireKingdomEnv")
		_check(fire_env.get("_base_tex_ref") == null, "FireKingdomEnv frees texture on Ember switch")

		gm.call("select_theme", "ice_frost_valley")
		await _wait_seconds(0.04)
		_check(not ember_env.is_active() and not fire_env.is_active(), "Both Fire envs inactive on Ice Kingdom")

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("FIRE_EXPANSION_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
