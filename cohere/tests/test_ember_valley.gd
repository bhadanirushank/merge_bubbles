extends SceneTree

## Verification test suite for the Ember Valley (`fire_ember_valley`) redesign:
## - ThemeCatalog identity, unlock level (120), Kingdom (fire), and 30-theme isolation
## - Asset dimensions (1080x1920 bg, 200x310 preview, 540x960 RGB lava mask)
## - EmberValleyEnv lazy activation, scene mode dim switching, ember particle budget,
##   and clean deactivation/texture release on switching to Coral Lagoon or another Fire theme
## - Legacy generator overwrite guard in bake_fire_kingdom_art.gd

const SAVE_PATH := "user://test_ember_valley_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("EMBER_TEST_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)

	# 1. Catalog invariants (preserve ID, Name, Kingdom, Level 120 unlock, and 29 other themes)
	var all_t := ThemeCatalog.all_themes()
	_check(all_t.size() == 30, "Catalog still has 30 themes (got %d)" % all_t.size())
	var t := ThemeCatalog.get_theme("fire_ember_valley")
	_check(str(t.get("id", "")) == "fire_ember_valley", "Theme ID preserved as fire_ember_valley")
	_check(str(t.get("name", "")) == "Ember Valley", "Theme name preserved as Ember Valley")
	_check(str(t.get("kingdom", "")) == "fire", "Theme kingdom preserved as fire")
	_check(int(t.get("unlock_levels", -1)) == 120, "Unlock requirement preserved at 120 levels (got %s)" % str(t.get("unlock_levels")))

	# 2. Asset dimensions
	var bg_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/fire_ember_valley.png"))
	_check(bg_img != null and bg_img.get_width() == 1080 and bg_img.get_height() == 1920,
		"Ember Valley bg is 1080x1920 (got %s)" % str(bg_img.get_size() if bg_img != null else Vector2i.ZERO))

	var prev_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/previews/fire_ember_valley.png"))
	_check(prev_img != null and prev_img.get_width() == 200 and prev_img.get_height() == 310,
		"Ember Valley preview is 200x310 (got %s)" % str(prev_img.get_size() if prev_img != null else Vector2i.ZERO))

	var mask_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/themes/ember_valley_masks/ember_lava_mask.png"))
	_check(mask_img != null and mask_img.get_width() == 540 and mask_img.get_height() == 960,
		"Ember lava mask is 540x960 (got %s)" % str(mask_img.get_size() if mask_img != null else Vector2i.ZERO))

	# 3. Overwrite guard check in bake_fire_kingdom_art.gd
	var bake_src := FileAccess.get_file_as_string("res://tools/bake_fire_kingdom_art.gd")
	_check(bake_src.contains("if id == \"fire_ember_valley\""), "bake_fire_kingdom_art.gd skips fire_ember_valley")

	# 4. Runtime integration in main.tscn (clean isolated save)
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
	_check(ember_env != null, "EmberValleyEnv attached under BackgroundLayer")

	if ember_env != null:
		# Default Coral Lagoon: EmberValleyEnv stays inactive with 0 GPU overhead
		gm.call("select_theme", "ocean_coral_lagoon")
		main.call("show_home")
		await _wait_seconds(0.05)
		_check(not ember_env.is_active(), "EmberValleyEnv inactive on ocean_coral_lagoon")
		_check(ember_env.get_ember_count() == 0, "Zero ember particles allocated when inactive")
		_check(is_equal_approx(BubbleEntity.active_ember_boost, 0.0), "BubbleEntity.active_ember_boost == 0.0 on Coral Lagoon")

		# Switch to Ember Valley on Home & Gameplay
		gm.call("select_theme", "fire_ember_valley")
		await _wait_seconds(0.06)
		_check(ember_env.is_active(), "EmberValleyEnv active when fire_ember_valley selected")
		_check(ember_env.get_ember_count() == EmberValleyEnv.EMBER_BUDGET, "Ember budget active (%d)" % ember_env.get_ember_count())
		_check(BubbleEntity.active_ember_boost > 0.5, "BubbleEntity.active_ember_boost enabled on Ember Valley")
		var mat := ember_env.get("_mat") as ShaderMaterial
		_check(mat != null and float(mat.get_shader_parameter("scene_dim")) < 0.10, "Home mode uses brighter valley dim")

		main.call("start_level", 0)
		await _wait_seconds(0.08)
		_check(mat != null and float(mat.get_shader_parameter("scene_dim")) >= 0.18, "Gameplay mode applies darker center contrast dim")

		# Switch to another Fire theme (Molten Caverns): EmberValleyEnv must deactivate & free textures
		gm.call("select_theme", "fire_molten_caverns")
		await _wait_seconds(0.05)
		_check(not ember_env.is_active(), "EmberValleyEnv deactivates when switching to another Fire theme")
		_check(ember_env.get_ember_count() == 0, "Embers cleared on switching to fire_molten_caverns")
		_check(ember_env.get("_base_tex_ref") == null, "EmberValleyEnv releases base texture on deactivate")
		_check(is_equal_approx(BubbleEntity.active_ember_boost, 0.0), "BubbleEntity.active_ember_boost resets to 0.0")

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("EMBER_VALLEY_TEST_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
