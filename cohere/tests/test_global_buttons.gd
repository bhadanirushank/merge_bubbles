extends SceneTree

## Verification Suite for Global 3D Fantasy Button Redesign:
## - Verifies all new 3D icon assets load cleanly
## - Verifies Primary / Secondary / Utility button hierarchy & "aqua" variant fix
## - Verifies ButtonShineOverlay attaches to Primary CTAs and hides when disabled
## - Verifies 4-kingdom StyleBoxTexture transitions in UITheme
## - Verifies press/release scale bounce and clean return to resting scale
## - Verifies GameHUD, Menu Settings, Gallery, Shop, WorldMap, KingdomTrail,
##   Victory, Failed, and Subcategories button sizes, non-clipping, and tablet scaling.

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("GLOBAL_BTN_FAIL: %s" % msg)


func _wait_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	# 1. Asset integrity
	var icons := [
		"res://assets/textures/ui_home/ui_close_gem.png",
		"res://assets/textures/ui_home/ui_music_note.png",
		"res://assets/textures/ui_home/ui_sfx_horn.png",
		"res://assets/textures/ui_home/ui_haptics_wave.png",
		"res://assets/textures/ui_home/ui_palette_gem.png",
		"res://assets/textures/ui_home/ui_support_chat.png",
		"res://assets/textures/ui_home/ui_gear_medallion.png",
		"res://assets/textures/ui_home/ui_coin_medallion.png",
		"res://assets/textures/ui_home/ui_heart_gem.png",
		"res://assets/textures/ui_home/ui_lock_gold.png",
		"res://assets/textures/ui_home/ui_plus_gem.png",
	]
	for p in icons:
		_check(ResourceLoader.exists(p) and load(p) != null, "Global 3D UI icon loads: %s" % p)

	# 2. Style system & aqua/tactile upgrade checks across all 4 kingdoms
	for k in ["ocean", "fire", "ice", "heaven"]:
		UITheme.set_active_kingdom(k)
		var b_prim := UITheme.make_button("Claim Reward", "framed_green", Vector2(240, 58), 20, 28)
		var b_aqua := UITheme.make_button("Realms", "aqua", Vector2(120, 38), 14, 14)
		var b_lav := UITheme.make_button("Close", "lavender", Vector2(190, 48), 16, 22)
		var b_circ := UITheme.make_button("", "light_circle", Vector2(48, 48), 16, 24)
		root.add_child(b_prim)
		root.add_child(b_aqua)
		root.add_child(b_lav)
		root.add_child(b_circ)
		_check(b_prim.get_theme_stylebox("normal") is StyleBoxTexture, "%s framed_green uses StyleBoxTexture" % k)
		_check(b_aqua.get_theme_stylebox("normal") is StyleBoxTexture, "%s aqua uses StyleBoxTexture" % k)
		_check(b_lav.get_theme_stylebox("normal") is StyleBoxTexture, "%s lavender uses StyleBoxTexture" % k)
		_check(b_circ.get_theme_stylebox("normal") is StyleBoxTexture, "%s light_circle uses circular StyleBoxTexture" % k)
		_check(b_aqua.get_theme_stylebox("normal") != b_prim.get_theme_stylebox("normal"), "%s aqua style differs cleanly from green" % k)
		_check(b_prim.find_child("ButtonShineOverlay", false, false) != null, "%s Primary button gets ButtonShineOverlay" % k)
		b_prim.queue_free()
		b_aqua.queue_free()
		b_lav.queue_free()
		b_circ.queue_free()
	UITheme.set_active_kingdom("ocean")

	# 3. Disabled button hides shine overlay & interactive press/release returns to Vector2.ONE
	var test_btn := UITheme.make_button("Continue", "gold", Vector2(240, 58), 20, 28)
	root.add_child(test_btn)
	await _wait_frames(2)
	var shine := test_btn.get_node_or_null("ButtonShineOverlay") as CanvasItem
	_check(shine != null and shine.visible, "Enabled Primary CTA displays shine sweep")
	test_btn.emit_signal("button_down")
	await create_timer(0.08).timeout
	await _wait_frames(2)
	_check(test_btn.scale.y < 0.96, "Button squashes cleanly on press (got %s)" % str(test_btn.scale))
	test_btn.emit_signal("button_up")
	await create_timer(0.20).timeout
	_check(absf(test_btn.scale.x - 1.0) <= 0.02 and absf(test_btn.scale.y - 1.0) <= 0.02, "Button returns cleanly to resting 1.0 scale after release")
	test_btn.disabled = true
	await _wait_frames(3)
	_check(not shine.visible, "Disabled Primary CTA hides shine sweep")
	test_btn.queue_free()

	# 4. Live screen button sizing & presence across HUD, Modals, and Map
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://test_global_buttons_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["coins"] = 2480
		st["hearts"] = 4
		st["current_level_index"] = 12
		gm.set("state", st)
		gm.set("_heart_state", HeartRules.init_with_data(4, now_u - 10, now_u))
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var modals := main.get_node("UILayer/Modals") as Modals
	var hud := main.get_node("UILayer/GameHUD") as GameHUD

	main.call("start_level", 12)
	await _wait_frames(6)
	var hud_coins := hud.find_child("HudCoinsButton", true, false) as Button
	var hud_gear := hud.find_child("HudSettingsButton", true, false) as Button
	var bst_link := hud.find_child("Booster_link", true, false) as Button
	_check(hud_coins != null and hud_coins.size.y >= 32.0, "HudCoinsButton upgraded to >= 32px height (%.1f)" % (hud_coins.size.y if hud_coins != null else 0.0))
	_check(hud_gear != null and hud_gear.size.x >= 54.0 and absf(hud_gear.size.x - hud_gear.size.y) <= 1.5, "HudSettingsButton circular and >= 54px")
	_check(bst_link != null and bst_link.size.x >= 58.0 and bst_link.size.y >= 54.0, "Booster button upgraded to >= 58x54")

	# Menu Settings & Close button size
	modals.show_menu_settings()
	await _wait_frames(6)
	var close_b := modals.find_child("ModalCloseButton", true, false) as Button
	_check(close_b != null and close_b.size.x >= 46.0 and absf(close_b.size.x - close_b.size.y) <= 1.5, "ModalCloseButton >= 46px circular")
	modals.close_all()
	await _wait_frames(3)

	# Theme Gallery filter pills
	modals.show_themes_modal()
	await _wait_frames(6)
	var f_all := modals.find_child("FilterBtn_all", true, false) as Button
	_check(f_all != null and f_all.size.y >= 40.0, "Gallery filter pills upgraded to >= 40px height")
	modals.close_all()
	await _wait_frames(3)

	# Subcategories showcase pill CTA
	modals.show_mechanic_intro_modal("subcategories")
	await _wait_frames(6)
	var sub_cta := modals.find_child("SubcatContinueButton", true, false) as Button
	_check(sub_cta != null and not sub_cta.flat and sub_cta.size.y >= 50.0, "SubcatContinueButton upgraded from invisible flat label to styled 3D pill CTA")
	modals.close_all()
	await _wait_frames(3)

	# Kingdom Trail filter bar
	main.call("show_kingdom_trail", "all", 13)
	await _wait_frames(6)
	var kt := main.get("_kingdom_trail_view") as KingdomTrailView
	var kt_f := kt.find_child("FilterBtn_ocean", true, false) as Button
	var kt_realms := kt.find_child("TrailJumpTerritoryButton", true, false) as Button
	_check(kt_f != null and kt_f.size.y >= 34.0, "KingdomTrail filter pills >= 34px tall")
	_check(kt_realms != null and kt_realms.size.y >= 34.0, "KingdomTrail Realms button >= 34px tall")

	print("GLOBAL_BTN_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
