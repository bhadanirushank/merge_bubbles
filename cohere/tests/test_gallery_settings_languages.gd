extends SceneTree

## Comprehensive automated regression suite for Gallery (Theme Grid), Home Settings,
## Languages modal, Localization (all 9 native scripts + glyph check), disabled toggle slashes,
## Privacy/Terms/Support dialogs, Copy User-Id clipboard, swipe vs tap isolation, Android Back,
## and multi-viewport responsiveness (phone -> tall Android -> portrait tablet).

const SAVE_PATH := "user://test_gal_set_lang_save.json"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("GAL_SET_LANG_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		st["unlocked_themes"] = ["ocean_coral_lagoon", "ocean_lost_atlantis"]
		st["completed_levels"] = {"1": true}
		st["user_id"] = "COH-77889"
		st["settings"]["language"] = "English"
		gm.set("state", st)
		gm.call("set_setting", "language", "English")
		gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_seconds(0.06)
	main.call("show_home")
	await _wait_seconds(0.08)

	var home := main.get_node("UILayer/HomeView") as HomeView
	var modals := main.get_node("UILayer/Modals") as Modals

	# 1. Gallery shortcut opens 3-column Theme Grid directly
	var gal_btn := home.find_child("GalleryButton", true, false) as BaseButton
	_check(gal_btn != null, "GalleryButton exists on HomeView")
	gal_btn.emit_signal("pressed")
	await _wait_seconds(0.24)
	_check(modals.has_open_modal(), "Gallery opens modal directly")
	_check(home.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "Home focus disabled while Gallery open")
	_check(home.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED, "Home mouse disabled while Gallery open")

	var grid := modals.find_child("ThemeGrid", true, false) as GridContainer
	_check(grid != null and grid.columns == 3, "Gallery displays 3 columns on 540w phone")
	var c_space := modals.find_child("ThemeCard_ocean_coral_lagoon", true, false) as Button
	var c_cloudy := modals.find_child("ThemeCard_ocean_lost_atlantis", true, false) as Button
	var c_gold := modals.find_child("ThemeCard_ocean_jellyfish_forest", true, false) as Button
	_check(c_space != null and c_cloudy != null and c_gold != null, "Gallery displays unlocked & locked Ocean theme cards")
	if c_space != null:
		var ratio := c_space.size.y / maxf(c_space.size.x, 1.0)
		_check(absf(ratio - 1.55) <= 0.08, "Gallery portrait card aspect ratio ~1:1.55 (got %.2f)" % ratio)
		_check(bool(c_space.get_meta(&"theme_selected", false)), "Default Coral Lagoon theme is selected initially")
		var padlocks := c_space.find_children("*lock*", "TextureRect", true, false)
		_check(padlocks.is_empty(), "No padlock texture injected inside theme cards")
	if c_gold != null:
		var gold_locks := c_gold.find_children("*lock*", "TextureRect", true, false)
		_check(gold_locks.is_empty(), "Locked cards omit center padlock icon matching design")

	# Unlocked selection updates border immediately & locked card stays locked
	c_cloudy.emit_signal("pressed")
	await _wait_seconds(0.05)
	_check(str(gm.call("get_selected_theme")) == "ocean_lost_atlantis", "Unlocked theme selection persists")
	_check(bool(c_cloudy.get_meta(&"theme_selected", false)) and not bool(c_space.get_meta(&"theme_selected", false)), "White selected border transfers to Lost Atlantis immediately")

	c_gold.emit_signal("pressed")
	await _wait_seconds(0.05)
	_check(str(gm.call("get_selected_theme")) == "ocean_lost_atlantis", "Locked theme tap keeps previous selection")

	# Swipe scroll suppression check
	var g_scroll := modals.find_child("ThemeGalleryScroll", true, false) as ScrollContainer
	_check(g_scroll != null, "ThemeGalleryScroll exists")
	if g_scroll != null:
		g_scroll.set_meta(&"last_drag_ms", Time.get_ticks_msec())
		c_space.emit_signal("pressed")
		_check(str(gm.call("get_selected_theme")) == "ocean_lost_atlantis", "Card press suppressed immediately after scroll swipe")
		g_scroll.set_meta(&"last_drag_ms", -999999)

	# Close Gallery back to Home
	(modals.find_child("ModalCloseButton", true, false) as BaseButton).emit_signal("pressed")
	await _wait_seconds(0.20)
	_check(not modals.has_open_modal(), "Gallery closes back to Home")
	_check(home.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "Home focus restored on modal close")

	# Restart persistence check for selected theme
	var reloaded: Dictionary = sm.call("load_save", SAVE_PATH, int(Time.get_unix_time_from_system()))
	_check(str(reloaded.get("selected_theme", "")) == "ocean_lost_atlantis", "Selected theme persists cleanly on disk reload")

	# 2. Home Settings Structure, Toggle Slashes, Copy User-Id, Privacy, Terms, Support
	var gear_btn := home.find_child("HomeSettingsButton", true, false) as BaseButton
	gear_btn.emit_signal("pressed")
	await _wait_seconds(0.25)
	_check(modals.has_open_modal(), "Home Settings opens")
	_check(modals.find_child("QuitLevelButton", true, false) == null, "Home Settings hides Quit Level button")
	_check(modals.find_child("SettingsThemesButton", true, false) == null, "Home Settings hides redundant Themes button")

	var lang_btn := modals.find_child("SettingsLanguageButton", true, false) as Button
	var priv_btn := modals.find_child("SettingsPrivacyButton", true, false) as Button
	var terms_btn := modals.find_child("SettingsTermsButton", true, false) as Button
	var copy_btn := modals.find_child("SettingsCopyIdButton", true, false) as Button
	var sup_btn := modals.find_child("SettingsSupportButton", true, false) as Button
	_check(lang_btn != null and priv_btn != null and terms_btn != null and copy_btn != null and sup_btn != null, "All reference Home Settings controls exist")
	_check(absf(priv_btn.size.x - terms_btn.size.x) <= 2.0 and absf(priv_btn.size.y - terms_btn.size.y) <= 2.0, "Privacy and Terms have equal dimensions")
	_check(lang_btn.text == "English", "Language button displays active native language")

	# Toggle Music/SFX/Haptics independently & check red diagonal slash without greying button
	for key in ["music", "sfx", "haptics"]:
		var tog := modals.find_child("Toggle_%s" % key, true, false) as Button
		var slash := modals.find_child("DisabledSlash_%s" % key, true, false) as Control
		_check(tog != null and slash != null, "Toggle and red slash exist for %s" % key)
		_check(not slash.visible, "Slash hidden when %s enabled" % key)
		tog.emit_signal("pressed")
		await _wait_seconds(0.18)
		_check(slash.visible and not bool(gm.call("get_setting", key, true)), "Slash visible when %s disabled" % key)
		_check(tog.modulate == Color.WHITE, "Disabled %s preserves bright circular button color" % key)
		_check(is_equal_approx(slash.rotation_degrees, -42.0), "Red diagonal slash angled lower-left to upper-right")
		tog.emit_signal("pressed")
		await _wait_seconds(0.15)
		_check(not slash.visible and bool(gm.call("get_setting", key, true)), "Slash clears cleanly when %s re-enabled" % key)

	# Copy User-Id sets real clipboard (when DisplayServer supports it) & keeps Settings open
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set("")
	modals.set("last_copied_user_id", "")
	copy_btn.emit_signal("pressed")
	await _wait_seconds(0.08)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_check(DisplayServer.clipboard_get() == "COH-77889", "Copy User-Id writes persistent ID to system clipboard")
	_check(str(modals.get("last_copied_user_id")) == "COH-77889", "Copy User-Id records copied persistent ID cleanly")
	_check(modals.has_open_modal() and (modals.get("_stack") as Array).size() == 1, "Copy User-Id keeps Settings modal open")

	# Privacy / Terms / Support open cleanly and close back to Settings
	for pair in [["SettingsPrivacyButton", "Privacy Policy"], ["SettingsTermsButton", "Terms of Use"], ["SettingsSupportButton", "Support"]]:
		var btn_p := modals.find_child(str(pair[0]), true, false) as BaseButton
		btn_p.emit_signal("pressed")
		await _wait_seconds(0.24)
		_check((modals.get("_stack") as Array).size() == 2, "%s opens secondary modal on stack" % str(pair[0]))
		var cb_list := modals.find_children("ModalCloseButton", "Button", true, false)
		(cb_list.back() as BaseButton).emit_signal("pressed")
		await _wait_seconds(0.20)
		_check((modals.get("_stack") as Array).size() == 1, "Closing %s returns to Settings" % str(pair[0]))

	# 3. Languages Popup, 9 Native Scripts, Unicode Font Coverage & Live Localization
	lang_btn.emit_signal("pressed")
	lang_btn.emit_signal("pressed") # Duplicate guard check
	await _wait_seconds(0.24)
	_check((modals.get("_stack") as Array).size() == 2, "Languages modal opens once under double-tap")

	var expected_langs := Localization.supported_languages()
	_check(expected_langs.size() == 9, "All 9 reference languages registered cleanly")
	var font_bold := UITheme.get_rounded_font(700)
	for ln in expected_langs:
		var loc := Localization.language_to_locale(ln)
		var lb := modals.find_child("Lang_%s" % loc, true, false) as Button
		_check(lb != null and lb.text == ln, "Language button '%s' displays native script" % ln)
		for i in ln.length():
			_check(font_bold.has_char(ln.unicode_at(i)), "Rounded UI font + fallbacks support glyph '%s' (%s)" % [ln.substr(i, 1), ln])

	# Select Japanese -> verifies translation + updates Settings on close back to Settings
	var ja_btn := modals.find_child("Lang_ja", true, false) as Button
	ja_btn.emit_signal("pressed")
	await _wait_seconds(0.06)
	_check(TranslationServer.get_locale() == "ja", "Locale switches to 'ja'")
	_check(bool(ja_btn.get_meta(&"selected", false)), "Japanese button switches to green selected state")
	_check(not bool((modals.find_child("Lang_en", true, false) as Button).get_meta(&"selected", true)), "English button switches back to unselected blue")

	# Android back (ui_cancel) closes Languages -> returns to Settings (NOT Home!)
	var back_ev := InputEventAction.new()
	back_ev.action = "ui_cancel"
	back_ev.pressed = true
	modals._unhandled_input(back_ev)
	await _wait_seconds(0.20)
	_check(modals.has_open_modal() and (modals.get("_stack") as Array).size() == 1, "Closing Languages returns to Settings popup (not Home)")
	_check(lang_btn.text == "日本語", "Settings language button reflects updated Japanese selection")

	# Puzzle words untouched by localization (Level 1 still has English gameplay words)
	var lvl1 := LevelRepository.get_level(0)
	var sets1: Array = lvl1.get("sets", [])
	_check(not sets1.is_empty() and str(sets1[0].get("words", [])[0]) in ["One", "Spring", "Apple"], "Gameplay word sets remain untouched by UI localization")

	# Restore English cleanly and close Settings back to Home
	gm.call("set_setting", "language", "English")
	(modals.find_children("ModalCloseButton", "Button", true, false).back() as BaseButton).emit_signal("pressed")
	await _wait_seconds(0.20)
	_check(not modals.has_open_modal(), "Settings closes cleanly back to Home")

	# 4. Responsive sweep across target viewports (Gallery 3-col / 4-col + Settings + Languages)
	var viewports := [
		Vector2i(360, 640),
		Vector2i(390, 844),
		Vector2i(540, 960),
		Vector2i(540, 1200),
		Vector2i(720, 960),
		Vector2i(860, 1920),
		Vector2i(1080, 2400),
	]
	for vp_sz in viewports:
		var sv := SubViewport.new()
		sv.size = vp_sz
		sv.disable_3d = true
		root.add_child(sv)
		var m2 := Modals.new()
		sv.add_child(m2)
		await _wait_seconds(0.04)

		m2.show_themes_modal()
		await _wait_seconds(0.24)
		var g2 := m2.find_child("ThemeGrid", true, false) as GridContainer
		var expected_cols := 4 if vp_sz.x >= 700 else 3
		_check(g2 != null and g2.columns == expected_cols, "%s Gallery column count == %d" % [str(vp_sz), expected_cols])
		m2.close_all()
		await _wait_seconds(0.03)

		m2.show_menu_settings()
		await _wait_seconds(0.24)
		var t_mus := m2.find_child("Toggle_music", true, false) as Control
		var b_priv := m2.find_child("SettingsPrivacyButton", true, false) as Control
		var b_term := m2.find_child("SettingsTermsButton", true, false) as Control
		var tray := m2.find_child("SettingsToggleTray", true, false) as Control
		_check(t_mus != null and absf(t_mus.size.x - t_mus.size.y) <= 2.0, "%s Circular toggle stays 1:1" % str(vp_sz))
		_check(b_priv != null and b_term != null and absf(b_priv.size.x - b_term.size.x) <= 2.0, "%s Privacy/Terms equal widths" % str(vp_sz))
		if tray != null:
			var modal_card := tray.get_parent().get_parent().get_parent() as Control
			var cr := modal_card.get_global_rect()
			_check(cr.position.x >= 0.0 and cr.end.x <= float(vp_sz.x) + 1.0, "%s Settings modal fits within screen width (%s)" % [str(vp_sz), str(cr)])
			if vp_sz.x >= 720:
				_check(cr.size.x <= 540.0, "%s Tablet Settings modal keeps balanced max width (%.1f)" % [str(vp_sz), cr.size.x])
		m2.close_all()
		sv.queue_free()
		await _wait_seconds(0.03)

	main.queue_free()
	await _wait_seconds(0.04)
	var abs_p := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_p)
	if FileAccess.file_exists(SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(abs_p + ".bak")

	print("GAL_SET_LANG_TESTS passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("GAL_SET_LANG_OK")
	quit(1 if _failed > 0 else 0)
