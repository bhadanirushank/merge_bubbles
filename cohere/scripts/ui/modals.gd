class_name Modals
extends Control

## Centralized OceanModal dialog stack, full-screen Ocean World Theme Grid,
## center feedback notices, and non-blocking toast manager.
## All popups share one unified Deep Ocean / Aqua Glass / Pearl Gold surface family.

signal modal_count_changed(count: int)

var _stack: Array[Dictionary] = [] # { "overlay": Control, "card": Control, "tag": String, "dismissible": bool, "on_cancel": Callable }
var _toast_layer: Control
var _toast_tween: Tween
var _notice_tween: Tween
var _spin_busy := false
var _last_push_ms := 0
var _last_push_tag := ""
var last_copied_user_id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer = Control.new()
	_toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.z_index = 90
	add_child(_toast_layer)


func has_open_modal() -> bool:
	return not _stack.is_empty()


func get_open_count() -> int:
	return _stack.size()


func get_top_card() -> Control:
	if _stack.is_empty():
		return null
	return _stack.back().get("card") as Control


func close_top() -> void:
	if _stack.is_empty():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_ui", "popup_close")
	var entry: Dictionary = _stack.pop_back()
	var overlay: Control = entry["overlay"]
	var card: Control = entry["card"]
	UITheme.animate_modal_out(overlay, card, func() -> void:
		if is_instance_valid(overlay):
			overlay.queue_free()
	)
	if not _stack.is_empty():
		var prev: Dictionary = _stack.back()
		var prev_ov: Control = prev.get("overlay")
		if is_instance_valid(prev_ov):
			prev_ov.visible = true
			prev_ov.modulate.a = 1.0
			prev_ov.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
			prev_ov.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		var prev_focus: Control = prev.get("default_focus")
		if is_instance_valid(prev_focus):
			prev_focus.grab_focus()
		var on_resume: Callable = prev.get("on_resume", Callable())
		if on_resume.is_valid():
			on_resume.call()
	modal_count_changed.emit(_stack.size())


func close_all() -> void:
	while not _stack.is_empty():
		var entry: Dictionary = _stack.pop_back()
		var overlay: Control = entry["overlay"]
		if is_instance_valid(overlay):
			overlay.queue_free()
	modal_count_changed.emit(0)


func _unhandled_input(event: InputEvent) -> void:
	if _stack.is_empty():
		return
	if event.is_action_pressed("ui_cancel"):
		var top: Dictionary = _stack.back()
		if bool(top.get("dismissible", true)):
			var cb: Callable = top.get("on_cancel", Callable())
			if cb.is_valid():
				cb.call()
			else:
				close_top()
			get_viewport().set_input_as_handled()


func _clear_notices() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	for c in _toast_layer.get_children():
		c.queue_free()


func show_toast(msg: String) -> void:
	_clear_notices()
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -152
	wrap.offset_bottom = -96
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(wrap)

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.94, 1.0, 0.98, 0.98), UITheme.COL_AQUA_GLASS, 18, 2, 8))
	wrap.add_child(pill)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	pill.add_child(pad)

	pad.add_child(UITheme.make_label(msg, 15, UITheme.COL_DEEP_OCEAN, 0, HORIZONTAL_ALIGNMENT_CENTER, 700))
	wrap.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(wrap, "modulate:a", 1.0, 0.08)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(wrap, "modulate:a", 0.0, 0.25)
	_toast_tween.finished.connect(func() -> void:
		if is_instance_valid(wrap):
			wrap.queue_free()
	)


func show_center_notice(msg: String) -> void:
	## Displays centered bold white feedback ("Reach level 21 to unlock\nLeaderboard") matching reference.
	_clear_notices()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(center)

	var lbl := UITheme.make_label(msg, 22, Color.WHITE, 6)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(310, 0)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.22, 0.78))
	lbl.add_theme_constant_override("outline_size", 4)
	center.add_child(lbl)

	center.modulate.a = 0.0
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(center, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_notice_tween.tween_interval(1.6)
	_notice_tween.tween_property(center, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_notice_tween.finished.connect(func() -> void:
		if is_instance_valid(center):
			center.queue_free()
	)


func _prevent_duplicate_open(tag: String) -> bool:
	var now_ms := Time.get_ticks_msec()
	if not _stack.is_empty() and str(_stack.back().get("tag", "")) == tag:
		return true
	if tag == _last_push_tag and (now_ms - _last_push_ms) < 120:
		return true
	_last_push_tag = tag
	_last_push_ms = now_ms
	return false


func _make_close_button(on_pressed: Callable) -> Button:
	var close_btn := UITheme.make_button("", "light_circle", Vector2(48, 48), 16, 24)
	close_btn.name = "ModalCloseButton"
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_btn.add_child(cc)
	cc.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_close_gem.png", Vector2(24, 24)))
	close_btn.pressed.connect(on_pressed)
	return close_btn


func _push_card(title: String, preferred_width: float = 368.0, dismissible: bool = true, on_cancel: Callable = Callable(), tag: String = "", pad_bottom: int = 24) -> Dictionary:
	_clear_notices()
	if not _stack.is_empty():
		var prev_ov: Control = _stack.back().get("overlay")
		if is_instance_valid(prev_ov):
			prev_ov.visible = false
			prev_ov.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
			prev_ov.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.015, 0.055, 0.095, 0.80)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40 + _stack.size() * 2
	add_child(overlay)
	_toast_layer.move_to_front()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var vis_w: float = get_viewport_rect().size.x
	var card_w: float = UITheme.get_modal_width(vis_w, preferred_width)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(card_w, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_modal_panel_style(32))
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", pad_bottom)
	card.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	pad.add_child(vbox)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header)

	var left_sp := Control.new()
	left_sp.custom_minimum_size = Vector2(48, 48)
	header.add_child(left_sp)

	var title_lbl := UITheme.make_label(title, 30, Color.WHITE, 4)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	var close_btn: Button = null
	if dismissible or on_cancel.is_valid():
		close_btn = _make_close_button(func() -> void:
			if on_cancel.is_valid():
				on_cancel.call()
			else:
				close_top()
		)
		header.add_child(close_btn)
	else:
		var right_sp := Control.new()
		right_sp.custom_minimum_size = Vector2(48, 48)
		header.add_child(right_sp)

	_stack.append({"overlay": overlay, "card": card, "tag": tag if tag != "" else title, "dismissible": dismissible, "on_cancel": on_cancel})
	modal_count_changed.emit(_stack.size())
	var am_open := get_node_or_null("/root/AudioManager")
	if am_open != null:
		am_open.call("play_ui", "popup_open")
	UITheme.animate_modal_in(overlay, card)
	return {"overlay": overlay, "card": card, "body": vbox, "close_btn": close_btn, "title_lbl": title_lbl, "card_w": card_w}


func _make_toggle_row(gm: Node, btn_sz: float = 80.0, sep: int = 18) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", sep)
	var items := [
		{"key": "music", "icon": "res://assets/textures/ui_home/ui_music_note.png"},
		{"key": "sfx", "icon": "res://assets/textures/ui_home/ui_sfx_horn.png"},
		{"key": "haptics", "icon": "res://assets/textures/ui_home/ui_haptics_wave.png"},
	]
	for item in items:
		var k: String = str(item["key"])
		var btn := UITheme.make_button("", "light_circle", Vector2(btn_sz, btn_sz), 14, int(round(btn_sz * 0.5)))
		btn.name = "Toggle_%s" % k
		btn.set_meta(&"suppress_default_click", true)
		row.add_child(btn)

		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cc)
		var ic_sz: float = roundf(btn_sz * 0.54)
		var ic := UITheme.make_icon(str(item["icon"]), Vector2(ic_sz, ic_sz))
		cc.add_child(ic)

		# Smooth rounded coral-red diagonal slash (lower-left -> upper-right) preserving button luminance
		var slash := Panel.new()
		slash.name = "DisabledSlash_%s" % k
		var sw: float = roundf(btn_sz * 0.68)
		var sh: float = clampf(btn_sz * 0.088, 5.5, 8.0)
		slash.size = Vector2(sw, sh)
		slash.position = Vector2((btn_sz - sw) * 0.5, (btn_sz - sh) * 0.5)
		slash.pivot_offset = Vector2(sw * 0.5, sh * 0.5)
		slash.rotation_degrees = -42.0
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var slash_st := StyleBoxFlat.new()
		slash_st.bg_color = UITheme.COL_CORAL
		slash_st.border_color = UITheme.COL_CORAL_LIP
		slash_st.border_width_bottom = 1
		slash_st.set_corner_radius_all(int(ceil(sh * 0.5)))
		slash_st.shadow_color = Color(0.18, 0.04, 0.08, 0.35)
		slash_st.shadow_size = 3
		slash_st.shadow_offset = Vector2(0, 1)
		slash.add_theme_stylebox_override("panel", slash_st)
		btn.add_child(slash)

		var slash_tw := [null]
		var sync_fn := func(animate: bool = false) -> void:
			var on: bool = bool(gm.call("get_setting", k, true)) if gm != null else true
			btn.modulate = Color.WHITE
			ic.modulate = Color.WHITE
			if slash_tw[0] != null and (slash_tw[0] as Tween).is_valid():
				(slash_tw[0] as Tween).kill()
			if not animate:
				slash.visible = not on
				slash.scale = Vector2.ONE
				slash.modulate.a = 1.0
			elif not on:
				slash.visible = true
				slash.scale = Vector2(0.25, 1.0)
				slash.modulate.a = 0.0
				var tw := btn.create_tween().set_parallel(true)
				tw.tween_property(slash, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(slash, "modulate:a", 1.0, 0.11)
				slash_tw[0] = tw
			else:
				var tw := btn.create_tween().set_parallel(true)
				tw.tween_property(slash, "scale", Vector2(0.25, 1.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(slash, "modulate:a", 0.0, 0.11)
				tw.finished.connect(func() -> void:
					if is_instance_valid(slash) and (gm == null or bool(gm.call("get_setting", k, true))):
						slash.visible = false
				)
				slash_tw[0] = tw

		sync_fn.call(false)
		btn.pressed.connect(func() -> void:
			if gm == null:
				return
			var cur: bool = bool(gm.call("get_setting", k, true))
			var next_state := not cur
			gm.call("set_setting", k, next_state)
			var am_tog := get_node_or_null("/root/AudioManager")
			if am_tog != null:
				am_tog.call("play_ui", "toggle_on" if next_state else "toggle_off")
			sync_fn.call(true)
		)
	return row


func show_in_game_settings(on_themes: Callable, on_quit_request: Callable) -> void:
	if _prevent_duplicate_open("in_game_settings"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var vis_in: float = get_viewport_rect().size.x
	var dlg := _push_card(tr("Settings"), 424.0 if vis_in >= 680.0 else 368.0, true, Callable(), "in_game_settings")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_recessed_purple_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 20)
	tray_pad.add_theme_constant_override("margin_bottom", 20)
	tray.add_child(tray_pad)
	var vis_w: float = get_viewport_rect().size.x
	var tog_sz: float = 78.0 if vis_w >= 680.0 else (60.0 if (vis_w > 1.0 and vis_w < 400.0) else 70.0)
	tray_pad.add_child(_make_toggle_row(gm, tog_sz, 16))

	# Compact centered pearl-gold pill THEMES button (direct child of body for focus/layout tree parity)
	var themes_btn := UITheme.make_button("", "lavender", Vector2(206, 50), 17, 24)
	themes_btn.name = "SettingsThemesButton"
	themes_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tb_row := HBoxContainer.new()
	tb_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tb_row.add_theme_constant_override("separation", 8)
	tb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	themes_btn.add_child(tb_row)
	tb_row.add_child(UITheme.make_label(tr("THEMES"), 17, UITheme.COL_DARK_INDIGO, 0))
	tb_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_palette_gem.png", Vector2(24, 24)))
	themes_btn.pressed.connect(func() -> void:
		on_themes.call()
	)
	body.add_child(themes_btn)

	var quit_btn := UITheme.make_button(tr("Quit Level"), "coral", Vector2(256, 58), 22, 28)
	quit_btn.name = "QuitLevelButton"
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_btn.pressed.connect(func() -> void:
		on_quit_request.call()
	)
	body.add_child(quit_btn)
	_stack.back()["default_focus"] = themes_btn
	themes_btn.grab_focus()


func show_menu_settings() -> void:
	## Reference-matched Home Settings modal:
	## Recessed 3-circle toggle tray | Language | Privacy + Terms | Copy User-Id | Green Support
	if _prevent_duplicate_open("menu_settings"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var vis := get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(540.0, 960.0)
	var pref_w := vis.x * 0.92 if vis.x < 680.0 else 480.0
	var pad_bot := clampi(int(round(vis.y * 0.058)), 34, 62)
	var dlg := _push_card(tr("Settings"), pref_w, true, Callable(), "menu_settings", pad_bot)
	var body: VBoxContainer = dlg["body"]
	body.add_theme_constant_override("separation", clampi(int(round(vis.y * 0.015)), 11, 16))
	var title_lbl: Label = dlg["title_lbl"]
	var card_w: float = float(dlg["card_w"])

	# 1. Recessed lighter-purple container housing circular Music, Sound & Vibration toggles
	var tray := PanelContainer.new()
	tray.name = "SettingsToggleTray"
	tray.add_theme_stylebox_override("panel", UITheme.make_recessed_purple_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", clampi(int(round(vis.y * 0.022)), 14, 24))
	tray_pad.add_theme_constant_override("margin_bottom", clampi(int(round(vis.y * 0.022)), 14, 24))
	tray.add_child(tray_pad)
	var tog_sz := clampf(card_w * 0.215, 62.0, 88.0)
	var tog_sep := clampi(int(round(card_w * 0.048)), 12, 24)
	tray_pad.add_child(_make_toggle_row(gm, tog_sz, tog_sep))

	var btn_col_sp := Control.new()
	btn_col_sp.custom_minimum_size = Vector2(0, 2)
	body.add_child(btn_col_sp)

	var btn_w := clampf(card_w * 0.77, 232.0, 384.0)
	var btn_h := clampf(vis.y * 0.064, 48.0, 66.0)
	var btn_fs := clampi(int(round(btn_h * 0.41)), 19, 26)

	var cur_lang: String = Localization.normalize_language_name(str(gm.call("get_setting", "language", "English")) if gm != null else "English")
	var lang_btn := UITheme.make_button(cur_lang, "blue", Vector2(btn_w, btn_h), btn_fs, 20)
	lang_btn.name = "SettingsLanguageButton"
	lang_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.fit_button_font_size(lang_btn, btn_w, btn_fs, 14)
	body.add_child(lang_btn)

	# Privacy | Terms side by side matching total width of full buttons
	var pair_row := HBoxContainer.new()
	pair_row.custom_minimum_size = Vector2(btn_w, btn_h)
	pair_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pair_row.add_theme_constant_override("separation", 12)
	body.add_child(pair_row)

	var half_w := (btn_w - 12.0) * 0.5
	var half_fs := clampi(btn_fs - 3, 17, 23)
	var priv_btn := UITheme.make_button(tr("Privacy"), "blue", Vector2(0, btn_h), half_fs, 20)
	priv_btn.name = "SettingsPrivacyButton"
	priv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	priv_btn.clip_text = true
	UITheme.fit_button_font_size(priv_btn, half_w, half_fs, 13)
	priv_btn.pressed.connect(func() -> void:
		show_legal_notice_modal("privacy")
	)
	pair_row.add_child(priv_btn)

	var terms_btn := UITheme.make_button(tr("Terms"), "blue", Vector2(0, btn_h), half_fs, 20)
	terms_btn.name = "SettingsTermsButton"
	terms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terms_btn.clip_text = true
	UITheme.fit_button_font_size(terms_btn, half_w, half_fs, 13)
	terms_btn.pressed.connect(func() -> void:
		show_legal_notice_modal("terms")
	)
	pair_row.add_child(terms_btn)

	var uid: String = str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()
	var copy_fs := clampi(btn_fs - 2, 18, 24)
	var copy_btn := UITheme.make_button(tr("Copy User-Id"), "blue", Vector2(btn_w, btn_h), copy_fs, 20)
	copy_btn.name = "SettingsCopyIdButton"
	copy_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	copy_btn.clip_text = true
	UITheme.fit_button_font_size(copy_btn, btn_w, copy_fs, 13)
	copy_btn.pressed.connect(func() -> void:
		var live_uid: String = str(gm.call("get_user_id")) if gm != null else uid
		last_copied_user_id = live_uid
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			DisplayServer.clipboard_set(live_uid)
		show_toast(tr("User-Id copied: %s") % live_uid)
	)
	body.add_child(copy_btn)

	var sup_btn := UITheme.make_button("", "green", Vector2(btn_w, btn_h), btn_fs, 20)
	sup_btn.name = "SettingsSupportButton"
	sup_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sup_row := HBoxContainer.new()
	sup_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sup_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sup_row.add_theme_constant_override("separation", 10)
	sup_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sup_btn.add_child(sup_row)
	var sup_ic_sz := roundf(btn_h * 0.56)
	sup_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_support_chat.png", Vector2(sup_ic_sz, sup_ic_sz)))
	var sup_lbl := UITheme.make_label(tr("Support"), btn_fs, Color.WHITE, 4)
	sup_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.24, 0.09, 0.62))
	sup_lbl.add_theme_constant_override("outline_size", 3)
	sup_row.add_child(sup_lbl)
	sup_btn.pressed.connect(func() -> void:
		show_legal_notice_modal("support")
	)
	body.add_child(sup_btn)

	var sync_texts := func() -> void:
		if not is_instance_valid(title_lbl):
			return
		title_lbl.text = tr("Settings")
		var active_lang := Localization.normalize_language_name(str(gm.call("get_setting", "language", "English")) if gm != null else "English")
		lang_btn.text = active_lang
		priv_btn.text = tr("Privacy")
		terms_btn.text = tr("Terms")
		copy_btn.text = tr("Copy User-Id")
		sup_lbl.text = tr("Support")
		UITheme.fit_button_font_size(lang_btn, btn_w, btn_fs, 14)
		UITheme.fit_button_font_size(priv_btn, half_w, half_fs, 13)
		UITheme.fit_button_font_size(terms_btn, half_w, half_fs, 13)
		UITheme.fit_button_font_size(copy_btn, btn_w, copy_fs, 13)

	lang_btn.pressed.connect(func() -> void:
		show_languages_modal(sync_texts)
	)
	_stack.back()["default_focus"] = lang_btn
	_stack.back()["on_resume"] = sync_texts
	lang_btn.grab_focus()


func show_languages_modal(on_language_updated: Callable = Callable()) -> void:
	## Reference-matched Languages modal over dimmed Home Screen:
	## Fixed header ("Languages" + close), recessed scroll tray with ~6 visible native buttons,
	## selected item in bright green primary style and unselected items in cyan-blue style.
	if _prevent_duplicate_open("languages"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var vis := get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(540.0, 960.0)
	var pref_w := vis.x * 0.92 if vis.x < 680.0 else 480.0
	var dlg := _push_card(tr("Languages"), pref_w, true, Callable(), "languages", 22)
	var body: VBoxContainer = dlg["body"]
	var title_lbl: Label = dlg["title_lbl"]
	var card_w: float = float(dlg["card_w"])

	var tray := PanelContainer.new()
	tray.name = "LanguagesScrollTray"
	tray.clip_contents = true
	tray.add_theme_stylebox_override("panel", UITheme.make_recessed_purple_tray_style(24))
	body.add_child(tray)

	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 16)
	tray_pad.add_theme_constant_override("margin_bottom", 16)
	tray.add_child(tray_pad)

	var scroll := ScrollContainer.new()
	scroll.name = "LanguagesScroll"
	scroll.custom_minimum_size = Vector2(0, clampf(vis.y * 0.45, 240.0, 428.0))
	scroll.clip_contents = true
	UITheme.attach_kinetic_scroll(scroll)
	tray_pad.add_child(scroll)

	var list_center := CenterContainer.new()
	list_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(list_center)

	var list_col := VBoxContainer.new()
	list_col.name = "LanguagesList"
	list_col.alignment = BoxContainer.ALIGNMENT_CENTER
	list_col.add_theme_constant_override("separation", clampi(int(round(vis.y * 0.012)), 9, 13))
	list_center.add_child(list_col)

	var btn_w := clampf(card_w * 0.77, 224.0, 384.0)
	var btn_h := clampf(vis.y * 0.060, 46.0, 60.0)
	var btn_fs := clampi(int(round(btn_h * 0.41)), 18, 25)
	var cur_lang := Localization.normalize_language_name(str(gm.call("get_setting", "language", "English")) if gm != null else "English")

	var lang_btns: Dictionary = {}
	var first_focus: Button = null
	var apply_btn_styles := func(selected_name: String) -> void:
		for ln in lang_btns.keys():
			var b: Button = lang_btns[ln]
			var is_sel := str(ln) == selected_name
			UITheme.style_button(b, "green" if is_sel else "blue", 20, btn_fs)
			b.set_meta(&"selected", is_sel)

	for lang_name in Localization.supported_languages():
		var is_sel := lang_name == cur_lang
		var b := UITheme.make_button(lang_name, "green" if is_sel else "blue", Vector2(btn_w, btn_h), btn_fs, 20)
		b.name = "Lang_%s" % Localization.language_to_locale(lang_name)
		b.set_meta(&"selected", is_sel)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		list_col.add_child(b)
		lang_btns[lang_name] = b
		if is_sel or first_focus == null:
			first_focus = b
		b.pressed.connect(func() -> void:
			if UITheme.is_scroll_drag_suppressing_tap(scroll):
				return
			if gm != null:
				gm.call("set_setting", "language", lang_name)
			else:
				Localization.apply_language(lang_name)
			apply_btn_styles.call(lang_name)
			if is_instance_valid(title_lbl):
				title_lbl.text = tr("Languages")
			if on_language_updated.is_valid():
				on_language_updated.call()
		)

	_stack.back()["default_focus"] = first_focus
	if first_focus != null:
		first_focus.grab_focus()


func show_legal_notice_modal(kind: String) -> void:
	## Offline/honest in-app Privacy Policy, Terms of Use & Support notice dialog.
	var tag := "notice_%s" % kind
	if _prevent_duplicate_open(tag):
		return
	var gm := get_node_or_null("/root/GameManager")
	var uid: String = str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()
	var title_key := "Privacy Policy"
	var body_txt := tr("Privacy Notice")
	if kind == "terms":
		title_key = "Terms of Use"
		body_txt = tr("Terms Notice")
	elif kind == "support":
		title_key = "Support"
		body_txt = tr("Support Notice") % uid

	var dlg := _push_card(tr(title_key), 368.0, true, Callable(), tag, 24)
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_recessed_purple_tray_style(22))
	body.add_child(tray)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 18)
	tray.add_child(pad)

	var desc := UITheme.make_label(body_txt, 15, Color.WHITE, 1)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.add_child(desc)

	var focus_target: Button = null
	if kind == "support":
		var cp := UITheme.make_button(tr("Copy User-Id"), "blue", Vector2(236, 50), 17, 20)
		cp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cp.pressed.connect(func() -> void:
			last_copied_user_id = uid
			if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
				DisplayServer.clipboard_set(uid)
			show_toast(tr("User-Id copied: %s") % uid)
		)
		body.add_child(cp)
		focus_target = cp

	var ok := UITheme.make_button(tr("Close"), "green", Vector2(210, 50), 18, 20)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func() -> void: close_top())
	body.add_child(ok)
	if focus_target == null:
		focus_target = ok
	_stack.back()["default_focus"] = focus_target
	focus_target.grab_focus()


func show_themes_modal() -> void:
	## Full-screen scrollable 3-column tall portrait Theme Grid matching reference (1-5.5s).
	if _prevent_duplicate_open("themes_grid"):
		return
	_clear_notices()
	if not _stack.is_empty():
		var prev_ov: Control = _stack.back().get("overlay")
		if is_instance_valid(prev_ov):
			prev_ov.visible = false
			prev_ov.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
			prev_ov.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED

	var gm := get_node_or_null("/root/GameManager")
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.012, 0.055, 0.095, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40 + _stack.size() * 2
	add_child(overlay)
	_toast_layer.move_to_front()

	var vis := get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(540.0, 960.0)
	var safe := UITheme.get_safe_margins(get_viewport())
	var side_margin := clampi(int(round(vis.x * 0.025)), 8, 22)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", side_margin)
	margin.add_theme_constant_override("margin_right", side_margin)
	margin.add_theme_constant_override("margin_top", int(safe["top"]) + 10)
	margin.add_theme_constant_override("margin_bottom", int(safe["bottom"]) + 8)
	overlay.add_child(margin)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	margin.add_child(root_col)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	root_col.add_child(hdr)
	var sp_l := Control.new()
	sp_l.custom_minimum_size = Vector2(48, 48)
	hdr.add_child(sp_l)
	var title_lbl := UITheme.make_label(tr("Theme"), 34, UITheme.COL_PEARL_WHITE, 5)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.16, 0.25, 0.75))
	title_lbl.add_theme_constant_override("outline_size", 4)
	hdr.add_child(title_lbl)
	var close_btn := _make_close_button(func() -> void: close_top())
	hdr.add_child(close_btn)

	var filter_row := HBoxContainer.new()
	filter_row.name = "KingdomFilterBar"
	filter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	filter_row.add_theme_constant_override("separation", 6)
	root_col.add_child(filter_row)

	var scroll := ScrollContainer.new()
	scroll.name = "ThemeGalleryScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.clip_contents = true
	UITheme.attach_kinetic_scroll(scroll)
	root_col.add_child(scroll)

	var scroll_center := CenterContainer.new()
	scroll_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(scroll_center)

	var cols: int = 4 if vis.x >= 700.0 else 3
	var gap: float = float(clampi(int(round(vis.x * 0.022)), 7, 14))
	var usable_w: float = minf(vis.x - float(side_margin * 2) - 4.0, 760.0)
	var card_w: float = floor((usable_w - gap * float(cols - 1)) / float(cols))
	card_w = clampf(card_w, 96.0, 192.0)
	var card_h: float = round(card_w * 1.55)

	var grid := GridContainer.new()
	grid.name = "ThemeGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", int(gap))
	grid.add_theme_constant_override("v_separation", int(round(gap * 1.15)))
	scroll_center.add_child(grid)

	var selected: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var card_refs: Dictionary = {}
	var filter_btns: Dictionary = {}
	var active_filter := ["all"]
	var first_focus: Control = null

	var apply_filter := func(fk: String) -> void:
		active_filter[0] = fk
		for k_key in filter_btns.keys():
			var fb: Button = filter_btns[k_key]
			var is_on := str(k_key) == fk
			UITheme.style_button(fb, "gold" if is_on else "blue", 18, 14)
			UITheme.fit_button_font_size(fb, maxf(fb.size.x, 62.0), 14, 11)
			fb.set_meta(&"filter_active", is_on)
		for tid_k in card_refs.keys():
			var rec: Dictionary = card_refs[tid_k]
			var btn: Button = rec["btn"]
			btn.visible = (fk == "all" or str(rec["kingdom"]) == fk)
		scroll.scroll_vertical = 0

	var filter_specs := [
		{"id": "all", "label": "All"},
		{"id": "ocean", "label": "Ocean"},
		{"id": "fire", "label": "Fire"},
		{"id": "ice", "label": "Ice"},
		{"id": "heaven", "label": "Heaven"},
	]
	for fs in filter_specs:
		var fk_id: String = str(fs["id"])
		var fb_w: float = clampf((usable_w - 28.0) / 5.0, 58.0, 108.0)
		var fb := UITheme.make_button(str(fs["label"]), "gold" if fk_id == "all" else "blue", Vector2(fb_w, 42), 14, 18)
		UITheme.fit_button_font_size(fb, fb_w, 14, 11)
		fb.name = "FilterBtn_%s" % fk_id
		fb.set_meta(&"filter_active", fk_id == "all")
		fb.pressed.connect(func() -> void: apply_filter.call(fk_id))
		filter_row.add_child(fb)
		filter_btns[fk_id] = fb

	var update_selection_rings := func(new_sel: String) -> void:
		for tid_k in card_refs.keys():
			var rec: Dictionary = card_refs[tid_k]
			var is_s := str(tid_k) == new_sel
			var ring: Panel = rec["ring"]
			var btn: Button = rec["btn"]
			var unl: bool = bool(rec["unlocked"])
			var km: Dictionary = ThemeCatalog.get_kingdom_meta(str(rec["kingdom"]))
			ring.visible = is_s
			btn.set_meta(&"theme_selected", is_s)
			var base_col: Color = (km["locked_bg"] as Color) if not unl else (rec["mid"] as Color)
			var brd_col: Color = Color.WHITE if is_s else (km["locked_border"] as Color).darkened(0.15)
			var st := UITheme.make_panel_style(base_col, brd_col, 18, 3 if is_s else 2, 6 if is_s else 2)
			btn.add_theme_stylebox_override("normal", st)
			btn.add_theme_stylebox_override("hover", st)
			btn.add_theme_stylebox_override("pressed", st)

	for t in ThemeCatalog.all_themes():
		var tid: String = str(t["id"])
		var k_id: String = str(t.get("kingdom", "ocean"))
		var km: Dictionary = ThemeCatalog.get_kingdom_meta(k_id)
		var unlocked: bool = bool(gm.call("is_theme_unlocked", tid)) if gm != null else (tid == ThemeCatalog.DEFAULT_THEME_ID)
		var is_sel: bool = tid == selected
		var card_btn := Button.new()
		card_btn.name = "ThemeCard_%s" % tid
		card_btn.custom_minimum_size = Vector2(card_w, card_h)
		card_btn.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		card_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_btn.focus_mode = Control.FOCUS_ALL
		card_btn.set_meta(&"theme_id", tid)
		card_btn.set_meta(&"theme_kingdom", k_id)
		card_btn.set_meta(&"theme_unlocked", unlocked)
		card_btn.set_meta(&"theme_selected", is_sel)

		var base_col: Color = (km["locked_bg"] as Color) if not unlocked else (t["mid"] as Color)
		var base_st := UITheme.make_panel_style(
			base_col,
			Color.WHITE if is_sel else (km["locked_border"] as Color).darkened(0.15),
			18,
			3 if is_sel else 2,
			6 if is_sel else 2
		)
		card_btn.add_theme_stylebox_override("normal", base_st)
		card_btn.add_theme_stylebox_override("hover", base_st)
		card_btn.add_theme_stylebox_override("pressed", base_st)
		var focus_st := base_st.duplicate() as StyleBoxFlat
		focus_st.border_color = UITheme.COL_PEARL_GOLD
		focus_st.set_border_width_all(3)
		card_btn.add_theme_stylebox_override("focus", focus_st)
		if not unlocked:
			card_btn.set_meta(&"ui_sound_override", "ui_disabled")
		UITheme.attach_press_bounce(card_btn)
		grid.add_child(card_btn)
		if first_focus == null:
			first_focus = card_btn

		var strip_h := clampf(card_h * 0.165, 28.0, 38.0)
		if unlocked:
			var prev_tex: Texture2D = ThemeCatalog.load_preview_texture(tid)
			if prev_tex != null:
				var bg_art := TextureRect.new()
				bg_art.texture = prev_tex
				bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				bg_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				bg_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
				card_btn.add_child(bg_art)
		else:
			var lock_fs := clampi(int(round(card_w * 0.125)), 12, 18)
			var lock_lbl := UITheme.make_label(tr("Complete\n%d levels") % int(t["unlock_levels"]), lock_fs, Color.WHITE, 2)
			lock_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lock_lbl.offset_bottom = -strip_h
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card_btn.add_child(lock_lbl)

		# Subtle top-left Kingdom pill tag
		var k_pill := PanelContainer.new()
		k_pill.position = Vector2(7, 7)
		k_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.02, 0.05, 0.10, 0.72), km["badge_color"] as Color, 8, 1))
		card_btn.add_child(k_pill)
		var kp_pad := MarginContainer.new()
		kp_pad.add_theme_constant_override("margin_left", 6)
		kp_pad.add_theme_constant_override("margin_right", 6)
		kp_pad.add_theme_constant_override("margin_top", 2)
		kp_pad.add_theme_constant_override("margin_bottom", 2)
		kp_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k_pill.add_child(kp_pad)
		kp_pad.add_child(UITheme.make_label(str(km["name"]), clampi(int(round(card_w * 0.082)), 9, 12), km["badge_color"] as Color, 1))

		# Ocean theme subtle top-right character cameo badge
		var mid: String = str(t.get("mascot_id", ""))
		if mid != "":
			var p_tex: Texture2D = MascotCatalog.load_portrait_texture(mid)
			if p_tex != null:
				var cameo := PanelContainer.new()
				cameo.name = "MascotCameo_%s" % tid
				cameo.position = Vector2(card_w - 34.0, 6.0)
				cameo.size = Vector2(28, 28)
				cameo.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cameo.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.02, 0.08, 0.15, 0.80), km["badge_color"] as Color, 14, 1))
				card_btn.add_child(cameo)
				var c_ic := TextureRect.new()
				c_ic.texture = p_tex
				c_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				c_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				c_ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				c_ic.modulate.a = 0.98 if unlocked else 0.72
				cameo.add_child(c_ic)

		# Kingdom bottom name strip matching Gallery hierarchy
		var strip := PanelContainer.new()
		strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		strip.offset_top = -strip_h
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", UITheme.make_panel_style(km["strip_bg"] as Color, Color(0, 0, 0, 0), 0, 0))
		card_btn.add_child(strip)
		var name_fs := clampi(int(round(card_w * 0.112)), 11, 16)
		var nm := UITheme.make_label(str(t["name"]), name_fs, Color.WHITE, 2)
		strip.add_child(nm)

		# Crisp white inner/outer frame highlight if active
		var sel_ring := Panel.new()
		sel_ring.name = "SelectedBorder"
		sel_ring.visible = is_sel
		sel_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sel_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring_st := StyleBoxFlat.new()
		ring_st.draw_center = false
		ring_st.border_color = Color.WHITE
		ring_st.set_border_width_all(4)
		ring_st.set_corner_radius_all(18)
		sel_ring.add_theme_stylebox_override("panel", ring_st)
		card_btn.add_child(sel_ring)

		card_refs[tid] = {"btn": card_btn, "ring": sel_ring, "unlocked": unlocked, "mid": t["mid"], "kingdom": k_id}
		card_btn.pressed.connect(func() -> void:
			if UITheme.is_scroll_drag_suppressing_tap(scroll):
				return
			if not unlocked:
				show_toast(tr("Complete %d levels to unlock %s!") % [int(t["unlock_levels"]), str(t["name"])])
				return
			if gm != null:
				gm.call("select_theme", tid)
			update_selection_rings.call(tid)
		)

	_stack.append({"overlay": overlay, "card": root_col, "tag": "themes_grid", "dismissible": true, "on_cancel": Callable(), "default_focus": first_focus})
	modal_count_changed.emit(_stack.size())
	var am_open := get_node_or_null("/root/AudioManager")
	if am_open != null:
		am_open.call("play_ui", "popup_open")
	UITheme.animate_modal_in(overlay, root_col)
	if first_focus != null:
		first_focus.grab_focus()


func show_gallery_modal() -> void:
	## Gallery shortcut directly opens the 3-column Theme selection grid.
	show_themes_modal()


func show_theme_unlock_modal(theme_dict: Dictionary, on_done: Callable) -> void:
	## Non-coercive theme milestone unlock celebration with preview, kingdom particles,
	## Apply Theme, and Continue actions. Shown once per theme milestone.
	if _prevent_duplicate_open("theme_unlock"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var tid: String = str(theme_dict.get("id", ThemeCatalog.DEFAULT_THEME_ID))
	if gm != null:
		gm.call("mark_theme_unlock_seen", tid)
	var k_id: String = str(theme_dict.get("kingdom", "ocean"))
	var km: Dictionary = ThemeCatalog.get_kingdom_meta(k_id)
	var prev_kingdom := UITheme.active_kingdom
	UITheme.set_active_kingdom(k_id)

	var dlg := _push_card("WORLD UNLOCKED!", 368.0, false, Callable(), "theme_unlock")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 18)
	tray_pad.add_theme_constant_override("margin_bottom", 18)
	tray_pad.add_theme_constant_override("margin_left", 16)
	tray_pad.add_theme_constant_override("margin_right", 16)
	tray.add_child(tray_pad)

	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 10)
	tray_pad.add_child(tray_col)

	var k_badge := UITheme.make_label("%s Kingdom" % str(km["name"]), 14, km["badge_color"] as Color, 2)
	tray_col.add_child(k_badge)

	var prev_center := CenterContainer.new()
	tray_col.add_child(prev_center)
	var prev_frame := PanelContainer.new()
	prev_frame.custom_minimum_size = Vector2(146, 224)
	prev_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	prev_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(theme_dict["mid"] as Color, km["badge_color"] as Color, 18, 3, 6))
	prev_center.add_child(prev_frame)
	var prev_tex: Texture2D = ThemeCatalog.load_preview_texture(tid)
	if prev_tex != null:
		var p_img := TextureRect.new()
		p_img.texture = prev_tex
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		prev_frame.add_child(p_img)

	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 8)
	tray_col.add_child(name_row)
	var unl_mid: String = str(theme_dict.get("mascot_id", ""))
	if unl_mid != "":
		var m_port := MascotCatalog.load_portrait_texture(unl_mid)
		if m_port != null:
			var m_ic := TextureRect.new()
			m_ic.texture = m_port
			m_ic.custom_minimum_size = Vector2(36, 36)
			m_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			name_row.add_child(m_ic)
	name_row.add_child(UITheme.make_label(str(theme_dict.get("name", tid)), 22, Color.WHITE, 3))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	body.add_child(btn_row)

	var acted := [false]
	var apply_btn := UITheme.make_button("Apply Theme", "framed_green", Vector2(166, 56), 17, 26)
	apply_btn.name = "UnlockApplyThemeButton"
	apply_btn.pressed.connect(func() -> void:
		if acted[0]:
			return
		acted[0] = true
		if gm != null:
			gm.call("select_theme", tid)
		close_top()
		on_done.call()
	)
	btn_row.add_child(apply_btn)

	var cont_btn := UITheme.make_button("Continue", "blue", Vector2(150, 56), 17, 26)
	cont_btn.name = "UnlockContinueButton"
	cont_btn.pressed.connect(func() -> void:
		if acted[0]:
			return
		acted[0] = true
		UITheme.set_active_kingdom(prev_kingdom)
		close_top()
		on_done.call()
	)
	btn_row.add_child(cont_btn)
	apply_btn.grab_focus()


func show_lives_modal() -> void:
	if _prevent_duplicate_open("lives"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Lives", 356.0, true, Callable(), "lives")
	var body: VBoxContainer = dlg["body"]

	var hearts: int = int(gm.call("get_hearts")) if gm != null else 5
	var max_h: int = int(gm.call("get_max_hearts")) if gm != null else 5
	var secs: int = int(gm.call("get_seconds_to_next_heart")) if gm != null else 0
	var coins: int = int(gm.call("get_coins")) if gm != null else 0

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 20)
	tray_pad.add_theme_constant_override("margin_bottom", 20)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 12)
	tray_pad.add_child(tray_col)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	tray_col.add_child(row)
	for i in range(max_h):
		var path := "res://assets/textures/ui_home/ui_heart_gem.png" if i < hearts else "res://assets/textures/icon_heart_x.png"
		var ic := UITheme.make_icon(path, Vector2(44, 44))
		if i >= hearts:
			ic.modulate = Color(0.85, 0.80, 0.95, 0.65)
		row.add_child(ic)

	var timer_lbl := UITheme.make_label("Full Lives (%d/%d)" % [hearts, max_h] if hearts >= max_h else "Next life in %s" % UITheme.format_mmss(secs), 17, UITheme.COL_PEARL_GOLD, 2)
	tray_col.add_child(timer_lbl)

	var heart_cost: int = EconomyService.get_heart_refill_price()
	var refill_btn := UITheme.make_button("Refill All (%d Coins)" % heart_cost, "gold", Vector2(268, 56), 17, 26)
	refill_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	refill_btn.disabled = hearts >= max_h or coins < heart_cost
	refill_btn.pressed.connect(func() -> void:
		if gm != null and gm.call("refill_hearts_with_coins"):
			show_toast("Lives refilled!")
			close_top()
	)
	body.add_child(refill_btn)

	var free_btn := UITheme.make_button("+1 Practice Heart (Free)", "framed_green", Vector2(268, 58), 17, 28)
	free_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	free_btn.disabled = hearts >= max_h
	free_btn.pressed.connect(func() -> void:
		if gm != null:
			gm.call("grant_free_heart")
			show_toast("+1 Heart granted!")
			close_top()
	)
	body.add_child(free_btn)
	free_btn.grab_focus()


func show_shop_modal() -> void:
	if _prevent_duplicate_open("shop"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Cosmic Supply", 364.0, true, Callable(), "shop")
	var body: VBoxContainer = dlg["body"]

	var coins: int = int(gm.call("get_coins")) if gm != null else 0
	var bal_row := HBoxContainer.new()
	bal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bal_row.add_theme_constant_override("separation", 8)
	body.add_child(bal_row)
	bal_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(32, 32)))
	bal_row.add_child(UITheme.make_label("%d Coins" % coins, 20, UITheme.COL_PEARL_GOLD, 2))

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 16)
	tray_pad.add_theme_constant_override("margin_bottom", 16)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.add_theme_constant_override("separation", 10)
	tray_pad.add_child(tray_col)

	var items := [
		{"kind": "link", "name": "Link Booster x1", "icon": "res://assets/textures/icon_link.png"},
		{"kind": "lightbulb", "name": "Lightbulb Hint x1", "icon": "res://assets/textures/icon_lightbulb.png"},
		{"kind": "compass", "name": "Compass Booster x1", "icon": "res://assets/textures/icon_compass.png"},
		{"kind": "hammer", "name": "Magic Hammer x1", "icon": "res://assets/textures/ui_hud/ui_booster_hammer.png"},
	]
	var booster_cost: int = EconomyService.get_booster_price()
	for item in items:
		var k: String = str(item["kind"])
		var btn := UITheme.make_button("", "blue", Vector2(288, 48), 15, 20)
		btn.disabled = coins < booster_cost
		var row_i := HBoxContainer.new()
		row_i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_i.alignment = BoxContainer.ALIGNMENT_CENTER
		row_i.add_theme_constant_override("separation", 8)
		row_i.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row_i)
		row_i.add_child(UITheme.make_icon(str(item["icon"]), Vector2(26, 26)))
		var n_lbl := UITheme.make_label(str(item["name"]), 14, Color.WHITE, 2, HORIZONTAL_ALIGNMENT_LEFT)
		row_i.add_child(n_lbl)
		row_i.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(20, 20)))
		row_i.add_child(UITheme.make_label(str(booster_cost), 14, UITheme.COL_PEARL_GOLD, 2))
		btn.pressed.connect(func() -> void:
			if gm != null and gm.call("spend_coins", booster_cost):
				gm.call("add_booster_charges", k, 1)
				show_toast("Added %s!" % str(item["name"]))
				close_top()
		)
		tray_col.add_child(btn)

	var bonus_btn := UITheme.make_button("Practice Pouch (+250 Coins)", "framed_green", Vector2(288, 58), 16, 28)
	UITheme.fit_button_font_size(bonus_btn, 288.0, 16, 13)
	bonus_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bonus_btn.pressed.connect(func() -> void:
		if gm != null:
			gm.call("add_coins", 250)
			show_toast("+250 Coins added!")
			close_top()
	)
	body.add_child(bonus_btn)
	bonus_btn.grab_focus()


func show_daily_spin_modal() -> void:
	if _spin_busy or _prevent_duplicate_open("daily_spin"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var ready: bool = bool(gm.call("is_daily_spin_ready")) if gm != null else true
	var dlg := _push_card("Daily Spin", 360.0, true, Callable(), "daily_spin")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 18)
	tray_pad.add_theme_constant_override("margin_bottom", 18)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 12)
	tray_pad.add_child(tray_col)

	var wheel_wrap := CenterContainer.new()
	wheel_wrap.custom_minimum_size = Vector2(190, 190)
	tray_col.add_child(wheel_wrap)

	var wheel := Panel.new()
	wheel.custom_minimum_size = Vector2(174, 174)
	wheel.pivot_offset = Vector2(87, 87)
	wheel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MODAL_VIOLET, UITheme.COL_PEARL_GOLD, 87, 5, 8))
	wheel_wrap.add_child(wheel)

	var wheel_lbl := UITheme.make_label("SPIN\n&\nWIN", 22, UITheme.COL_PEARL_GOLD, 3)
	wheel_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel.add_child(wheel_lbl)

	var result_lbl := UITheme.make_label("Ready to spin!" if ready else "Already spun today (24h cooldown)", 15, UITheme.COL_OFFWHITE, 2)
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tray_col.add_child(result_lbl)

	var spin_btn := UITheme.make_button("SPIN NOW!" if ready else "Come Back Later", "gold" if ready else "lavender", Vector2(248, 58), 19, 28)
	spin_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spin_btn.disabled = not ready
	body.add_child(spin_btn)

	spin_btn.pressed.connect(func() -> void:
		if gm == null or _spin_busy:
			return
		_spin_busy = true
		spin_btn.disabled = true
		var reward: Dictionary = gm.call("perform_daily_spin")
		var tw := wheel.create_tween()
		tw.tween_property(wheel, "rotation", TAU * 3.0 + randf_range(0.4, 2.8), 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func() -> void:
			_spin_busy = false
			if not is_instance_valid(result_lbl):
				return
			var label_txt: String = str(reward.get("label", "Reward"))
			result_lbl.text = "Won: %s!" % label_txt
			wheel_lbl.text = label_txt
			show_toast("Daily Spin Reward: %s!" % label_txt)
		)
	)
	spin_btn.grab_focus()


func show_out_of_moves_modal(on_revive: Callable, on_give_up: Callable) -> void:
	if _prevent_duplicate_open("out_of_moves"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var coins: int = int(gm.call("get_coins")) if gm != null else 0
	var dlg := _push_card("Out of Moves!", 364.0, false, on_give_up, "out_of_moves")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 20)
	tray_pad.add_theme_constant_override("margin_bottom", 18)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 10)
	tray_pad.add_child(tray_col)

	var ic_row := HBoxContainer.new()
	ic_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ic_row.add_theme_constant_override("separation", 8)
	tray_col.add_child(ic_row)
	ic_row.add_child(UITheme.make_label("+", 50, UITheme.COL_AQUA_GLASS, 4))
	ic_row.add_child(UITheme.make_icon("res://assets/textures/icon_arrows.png", Vector2(96, 96)))
	tray_col.add_child(UITheme.make_label("Get Extra Moves", 18, Color.WHITE, 2))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	body.add_child(btn_row)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 4)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(left_col)
	left_col.add_child(UITheme.make_label("+5 moves", 14, UITheme.COL_LAVENDER, 2))
	var free_btn := UITheme.make_button("Free", "gold", Vector2(148, 58), 20, 26)
	free_btn.name = "ReviveFreeButton"
	free_btn.pressed.connect(func() -> void:
		close_top()
		on_revive.call(5)
	)
	left_col.add_child(free_btn)

	var revive_cost: int = int(gm.get("REVIVE_COIN_COST")) if gm != null else 1500
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 4)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(right_col)
	right_col.add_child(UITheme.make_label("+15 moves", 14, UITheme.COL_LAVENDER, 2))
	var buy_btn := UITheme.make_button("", "framed_green", Vector2(148, 58), 20, 26)
	buy_btn.name = "ReviveCoinsButton"
	buy_btn.disabled = coins < revive_cost
	var buy_row := HBoxContainer.new()
	buy_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	buy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_row.add_theme_constant_override("separation", 6)
	buy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buy_btn.add_child(buy_row)
	buy_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(24, 24)))
	buy_row.add_child(UITheme.make_label(str(revive_cost), 19, Color.WHITE, 2))
	buy_btn.pressed.connect(func() -> void:
		if gm != null and gm.call("spend_coins", revive_cost):
			close_top()
			on_revive.call(15)
	)
	right_col.add_child(buy_btn)
	free_btn.grab_focus()


func show_quit_confirm_modal(on_confirm_quit: Callable, on_keep_playing: Callable) -> void:
	## Reference Quit Level confirmation (40.1-41s): "Quit Level?", large tray with 3D Heart-X + "You will lose 1 Life!", red "Quit" button.
	if _prevent_duplicate_open("quit_confirm"):
		return
	var dlg := _push_card(tr("Quit Level?"), 360.0, true, on_keep_playing, "quit_confirm")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 16)
	tray_pad.add_theme_constant_override("margin_right", 16)
	tray_pad.add_theme_constant_override("margin_top", 26)
	tray_pad.add_theme_constant_override("margin_bottom", 24)
	tray.add_child(tray_pad)

	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 18)
	tray_pad.add_child(tray_col)

	var ic_wrap := CenterContainer.new()
	tray_col.add_child(ic_wrap)
	ic_wrap.add_child(UITheme.make_icon("res://assets/textures/icon_heart_x.png", Vector2(124, 124)))

	var warn := UITheme.make_label(tr("You will lose 1 Life!"), 20, Color.WHITE, 3)
	tray_col.add_child(warn)

	var acted := [false]
	var quit_btn := UITheme.make_button(tr("Quit"), "coral", Vector2(256, 58), 23, 28)
	quit_btn.name = "ConfirmQuitButton"
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_btn.pressed.connect(func() -> void:
		if acted[0]:
			return
		acted[0] = true
		close_top()
		on_confirm_quit.call()
	)
	body.add_child(quit_btn)
	quit_btn.grab_focus()


func show_level_failed_modal(on_retry: Callable, on_home: Callable, lvl_num: int = 1) -> void:
	## Reference Level Failed popup (41-43s): "Level N", tray with 3D Heart-X + "Level failed!", framed green "Retry".
	if _prevent_duplicate_open("level_failed"):
		return
	var dlg := _push_card(tr("Level %d") % lvl_num, 360.0, true, on_home, "level_failed")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 16)
	tray_pad.add_theme_constant_override("margin_right", 16)
	tray_pad.add_theme_constant_override("margin_top", 24)
	tray_pad.add_theme_constant_override("margin_bottom", 22)
	tray.add_child(tray_pad)

	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 16)
	tray_pad.add_child(tray_col)

	var ic_wrap := CenterContainer.new()
	tray_col.add_child(ic_wrap)
	var fail_row := HBoxContainer.new()
	fail_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fail_row.add_theme_constant_override("separation", 10)
	ic_wrap.add_child(fail_row)
	var gm_fail := get_node_or_null("/root/GameManager")
	var fail_tid: String = str(gm_fail.call("get_selected_theme")) if gm_fail != null else ThemeCatalog.DEFAULT_THEME_ID
	var fail_mascot := MascotDisplay.new()
	fail_mascot.name = "FailedMascotDisplay"
	fail_mascot.configure(ThemeCatalog.get_mascot_id_for_theme(fail_tid), "sad", Vector2(114, 114), false)
	fail_row.add_child(fail_mascot)
	fail_row.add_child(UITheme.make_icon("res://assets/textures/icon_heart_x.png", Vector2(82, 82)))

	var msg := UITheme.make_label(tr("Level failed!"), 21, Color.WHITE, 3)
	tray_col.add_child(msg)

	var acted := [false]
	var retry_btn := UITheme.make_button(tr("Retry"), "framed_green", Vector2(264, 66), 25, 32)
	retry_btn.name = "FailedRetryButton"
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.set_meta(&"ui_sound_override", "play_start")
	retry_btn.pressed.connect(func() -> void:
		if acted[0]:
			return
		acted[0] = true
		close_top()
		on_retry.call()
	)
	body.add_child(retry_btn)
	retry_btn.grab_focus()


func show_perfect_win_modal(lvl_num: int, reward_info: Dictionary, on_claim_next: Callable) -> void:
	if _prevent_duplicate_open("perfect_win"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var am := get_node_or_null("/root/AudioManager")
	var earned_stars := clampi(int(reward_info.get("stars", 3)), 1, 3)
	var prev_best := clampi(int(reward_info.get("prev_best_stars", 0)), 0, 3)
	var best_stars := clampi(int(reward_info.get("best_stars", earned_stars)), 1, 3)
	var was_replay := bool(reward_info.get("was_replay", false))
	var moves_left := int(reward_info.get("moves_remaining", 0))
	var headline := "Perfect Victory!" if earned_stars == 3 else ("Great Job!" if earned_stars == 2 else "Level Completed!")

	var dlg := _push_card(headline, 368.0, false, Callable(), "perfect_win")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 14)
	tray_pad.add_theme_constant_override("margin_right", 14)
	tray_pad.add_theme_constant_override("margin_top", 14)
	tray_pad.add_theme_constant_override("margin_bottom", 14)
	tray.add_child(tray_pad)

	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 8)
	tray_pad.add_child(tray_col)

	# Three dimensional star slots with left-to-right animated gold reveal & sparkle rings
	var gold_tex := load("res://assets/textures/icon_star_gold.png") as Texture2D
	var empty_tex := load("res://assets/textures/icon_star_empty.png") as Texture2D
	var star_row := HBoxContainer.new()
	star_row.name = "VictoryStarRow"
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	star_row.custom_minimum_size = Vector2(260, 82)
	tray_col.add_child(star_row)

	var gold_nodes: Array[TextureRect] = []
	var slot_sizes := [Vector2(62, 62), Vector2(76, 76), Vector2(62, 62)]
	var y_offsets := [8.0, 0.0, 8.0]
	for si in 3:
		var slot := Control.new()
		slot.name = "StarSlot_%d" % (si + 1)
		slot.custom_minimum_size = slot_sizes[si] + Vector2(4, y_offsets[si])
		star_row.add_child(slot)

		var empty_tr := TextureRect.new()
		empty_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		empty_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		empty_tr.custom_minimum_size = slot_sizes[si]
		empty_tr.texture = empty_tex
		empty_tr.position = Vector2(2.0, y_offsets[si])
		empty_tr.size = slot_sizes[si]
		slot.add_child(empty_tr)

		var glow_ring := Panel.new()
		glow_ring.position = Vector2(2.0, y_offsets[si]) - Vector2(6, 6)
		glow_ring.size = slot_sizes[si] + Vector2(12, 12)
		glow_ring.pivot_offset = glow_ring.size * 0.5
		glow_ring.visible = false
		glow_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gs := StyleBoxFlat.new()
		gs.draw_center = false
		gs.border_color = Color("#FFE47A", 0.90)
		gs.set_border_width_all(3)
		gs.set_corner_radius_all(42)
		glow_ring.add_theme_stylebox_override("panel", gs)
		slot.add_child(glow_ring)

		var gold_tr := TextureRect.new()
		gold_tr.name = "GoldStar_%d" % (si + 1)
		gold_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gold_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gold_tr.custom_minimum_size = slot_sizes[si]
		gold_tr.texture = gold_tex
		gold_tr.position = Vector2(2.0, y_offsets[si])
		gold_tr.size = slot_sizes[si]
		gold_tr.pivot_offset = slot_sizes[si] * 0.5
		gold_tr.visible = false
		slot.add_child(gold_tr)
		gold_nodes.append(gold_tr)

		if si < earned_stars:
			var delay_sec := 0.16 + float(si) * 0.22
			var target_sc := Vector2(1.16, 1.16) if (si == 1 and earned_stars == 3) else Vector2.ONE
			gold_tr.visible = true
			gold_tr.modulate.a = 0.0
			gold_tr.scale = Vector2(0.18, 0.18)
			var tw := gold_tr.create_tween()
			tw.tween_interval(delay_sec)
			tw.tween_callback(func() -> void:
				if is_instance_valid(glow_ring):
					glow_ring.visible = true
					glow_ring.modulate.a = 0.92
					glow_ring.scale = Vector2(0.6, 0.6)
					var rtw := glow_ring.create_tween().set_parallel(true)
					rtw.tween_property(glow_ring, "scale", Vector2(1.38, 1.38), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					rtw.tween_property(glow_ring, "modulate:a", 0.0, 0.34)
				if am != null:
					am.call("play_sfx", "streak" if si == 2 else "coin")
			)
			tw.tween_property(gold_tr, "modulate:a", 1.0, 0.08)
			tw.parallel().tween_property(gold_tr, "scale", target_sc * 1.24, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(gold_tr, "scale", target_sc, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	var moves_lbl := UITheme.make_label("Remaining Moves: %d" % moves_left, 14, Color("#FFE799"), 1)
	moves_lbl.name = "VictoryMovesLabel"
	tray_col.add_child(moves_lbl)

	if was_replay:
		var record_txt := ("New Best Record: %d -> %d Stars!" % [prev_best, best_stars]) if earned_stars > prev_best else ("Saved Best: %d/3 Stars" % best_stars)
		var rec_col := Color("#7BFFB5") if earned_stars > prev_best else Color("#B8D6F0")
		var rec_lbl := UITheme.make_label(record_txt, 13, rec_col, 1)
		rec_lbl.name = "VictoryReplayBestLabel"
		tray_col.add_child(rec_lbl)

	var mascot_wrap := CenterContainer.new()
	tray_col.add_child(mascot_wrap)
	var win_tid: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var win_mascot := MascotDisplay.new()
	win_mascot.name = "WinMascotDisplay"
	win_mascot.configure(ThemeCatalog.get_mascot_id_for_theme(win_tid), "win", Vector2(118, 118), false)
	mascot_wrap.add_child(win_mascot)

	var done: int = int(reward_info.get("completed_count", lvl_num))
	var next_t: Dictionary = ThemeCatalog.next_unlock_target(done)
	var theme_txt := "All Themes Unlocked!"
	if not next_t.is_empty():
		theme_txt = "Next Theme (%s): %d/%d" % [str(next_t["name"]), mini(done, int(next_t["unlock_levels"])), int(next_t["unlock_levels"])]
	tray_col.add_child(UITheme.make_label(theme_txt, 14, UITheme.COL_AQUA_GLASS.lightened(0.28), 2))

	if gm != null:
		var rp: Dictionary = gm.call("get_reward_progress", lvl_num + 1)
		tray_col.add_child(UITheme.make_label("Next Booster (%s): %d/%d" % [str(rp["label"]), int(rp["current"]), int(rp["target"])], 13, UITheme.COL_LAVENDER, 1))

	var coins_amt: int = int(reward_info.get("coin_reward", 50))
	var claim_btn := UITheme.make_button("Continue  +%d Coins" % coins_amt, "gold", Vector2(276, 62), 20, 30)
	claim_btn.name = "ClaimWinButton"
	claim_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	claim_btn.pressed.connect(func() -> void:
		close_top()
		on_claim_next.call(claim_btn.global_position + claim_btn.size * 0.5)
	)
	body.add_child(claim_btn)
	claim_btn.grab_focus()


func show_reward_unlock_modal(unlocked: Dictionary, on_claim: Callable) -> void:
	if _prevent_duplicate_open("reward_unlock"):
		return
	var b_kind: String = str(unlocked.get("booster", "link"))
	var icon_path := "res://assets/textures/ui_hud/ui_booster_hammer.png" if b_kind == "hammer" else ("res://assets/textures/icon_%s.png" % b_kind)
	var dlg := _push_card("REWARD", 356.0, false, Callable(), "reward_unlock")
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(24))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_top", 22)
	tray_pad.add_theme_constant_override("margin_bottom", 20)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 12)
	tray_pad.add_child(tray_col)

	var ic_wrap := CenterContainer.new()
	tray_col.add_child(ic_wrap)
	var medallion := Panel.new()
	medallion.custom_minimum_size = Vector2(114, 114)
	medallion.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_PEARL_GOLD, 57, 4, 8))
	ic_wrap.add_child(medallion)
	var med_c := CenterContainer.new()
	med_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medallion.add_child(med_c)
	med_c.add_child(UITheme.make_icon(icon_path, Vector2(72, 72)))

	var lbl := UITheme.make_label("Booster Unlocked:\n%s  x%d" % [str(unlocked.get("label", b_kind.capitalize())), int(unlocked.get("amount", 1))], 18, UITheme.COL_PEARL_GOLD, 2)
	tray_col.add_child(lbl)

	var claim_btn := UITheme.make_button("Claim", "framed_green", Vector2(248, 62), 23, 30)
	claim_btn.name = "ClaimRewardButton"
	claim_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	claim_btn.pressed.connect(func() -> void:
		close_top()
		on_claim.call()
	)
	body.add_child(claim_btn)
	claim_btn.grab_focus()


func show_mechanic_intro_modal(kind: String) -> void:
	if kind == "subcategories":
		_show_subcategories_showcase()
		return
	if _prevent_duplicate_open("mechanic_" + kind):
		return
	var titles := {
		"frozen": "Frozen Bubbles",
		"locked": "Locked Bubbles",
		"chain_lock": "Chain Lock",
		"rescue_intro": "Animal Rescue",
		"capsule_intro": "Mystery Capsules",
		"hidden": "Hidden Bubbles",
		"scrambled": "Scrambled Bubbles",
	}
	var bodies := {
		"frozen": "Ice-coated bubbles cannot move or merge yet.\nComplete valid merges on the board to crack the ice!",
		"locked": "Padlocked bubbles unlock automatically as you complete categories on the board.",
		"chain_lock": "Chained bubbles show how many other categories you must complete before they unlock!",
		"rescue_intro": "Complete full 4-word categories on the board to break the prison and rescue the trapped animal!",
		"capsule_intro": "Complete categories to open Mystery Capsules and release hidden words!",
		"hidden": "Mystery '?' bubbles keep their word secret until you advance merges or reveal them!",
		"scrambled": "Scrambled letters hide the word until you start forming its category.",
	}
	var dlg := _push_card(str(titles.get(kind, "New Mechanic")), 356.0, true, Callable(), "mechanic_" + kind)
	var body: VBoxContainer = dlg["body"]

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(22))
	body.add_child(tray)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 18)
	tray.add_child(pad)

	var desc := UITheme.make_label(str(bodies.get(kind, "")), 16, UITheme.COL_OFFWHITE, 1)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.add_child(desc)

	var ok_btn := UITheme.make_button("Got it!", "framed_green", Vector2(232, 58), 20, 28)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(func() -> void: close_top())
	body.add_child(ok_btn)
	ok_btn.grab_focus()


func _show_subcategories_showcase() -> void:
	if _prevent_duplicate_open("subcategories"):
		return
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.015, 0.055, 0.095, 0.86)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40 + _stack.size() * 2
	add_child(overlay)
	_toast_layer.move_to_front()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(360, 0)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	var hdr := UITheme.make_label("Subcategories", 36, UITheme.COL_PEARL_GOLD, 6)
	hdr.add_theme_color_override("font_outline_color", Color("#054860"))
	vbox.add_child(hdr)
	vbox.add_child(UITheme.make_label("New item unlocked!", 20, Color.WHITE, 3))

	var diagram := Control.new()
	diagram.custom_minimum_size = Vector2(320, 210)
	vbox.add_child(diagram)

	var cyan_orb := UITheme.make_glass_orb(138.0, 0.0, 0.2, 0.0)
	cyan_orb.position = Vector2(32, 14)
	(cyan_orb.material as ShaderMaterial).set_shader_parameter("category_cyan", 1.0)
	diagram.add_child(cyan_orb)
	var cyan_lbl := UITheme.make_label("Giant\nImmense\nEnormous\nHuge", 16, Color.WHITE, 3)
	cyan_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cyan_orb.add_child(cyan_lbl)

	var arrow_arc := _CurvedArrow.new()
	arrow_arc.position = Vector2(178, 34)
	arrow_arc.size = Vector2(68, 72)
	diagram.add_child(arrow_arc)

	var word_orb := UITheme.make_glass_orb(92.0, 0.0, 1.4, 0.0)
	word_orb.position = Vector2(198, 108)
	diagram.add_child(word_orb)
	var word_lbl := UITheme.make_label("Big", 20, Color.WHITE, 3)
	word_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	word_orb.add_child(word_lbl)

	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(326, 0)
	pill.add_theme_stylebox_override("panel", UITheme.make_modal_panel_style(26))
	vbox.add_child(pill)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	pill.add_child(pad)
	var desc := UITheme.make_label("Some categories turn into new words.\nKeep merging to discover new matches!", 15, Color.WHITE, 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.add_child(desc)

	var tap_btn := UITheme.make_button("Tap to continue", "aqua", Vector2(242, 54), 19, 26)
	tap_btn.name = "SubcatContinueButton"
	tap_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tap_btn.pressed.connect(func() -> void: close_top())
	vbox.add_child(tap_btn)

	overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_top()
	)

	_stack.append({"overlay": overlay, "card": vbox, "tag": "subcategories", "dismissible": true, "on_cancel": Callable()})
	modal_count_changed.emit(_stack.size())
	UITheme.animate_modal_in(overlay, vbox)
	tap_btn.grab_focus()


func show_profile_modal() -> void:
	if _prevent_duplicate_open("profile"):
		return
	var gm := get_node_or_null("/root/GameManager")
	var dlg := _push_card("Explorer Hub", 356.0, true, Callable(), "profile")
	var body: VBoxContainer = dlg["body"]
	var lvl: int = int(gm.call("get_current_level_number")) if gm != null else 1
	var done: int = int(gm.call("get_completed_count")) if gm != null else 0
	var cats: int = (gm.call("get_discovered_categories") as Array).size() if gm != null else 0
	var rescued_cnt: int = int(gm.call("get_total_animals_rescued")) if gm != null and gm.has_method("get_total_animals_rescued") else 0
	var uid: String = str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()
	var spin_ready: bool = bool(gm.call("is_daily_spin_ready")) if gm != null else false

	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.make_tray_style(22))
	body.add_child(tray)
	var tray_pad := MarginContainer.new()
	tray_pad.add_theme_constant_override("margin_left", 16)
	tray_pad.add_theme_constant_override("margin_right", 16)
	tray_pad.add_theme_constant_override("margin_top", 16)
	tray_pad.add_theme_constant_override("margin_bottom", 16)
	tray.add_child(tray_pad)
	var tray_col := VBoxContainer.new()
	tray_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_col.add_theme_constant_override("separation", 8)
	tray_pad.add_child(tray_col)

	tray_col.add_child(UITheme.make_icon("res://assets/textures/icon_home_feature_card.png", Vector2(72, 72)))
	tray_col.add_child(UITheme.make_label("Explorer: %s" % uid, 17, UITheme.COL_AQUA_GLASS.lightened(0.28), 2))
	tray_col.add_child(UITheme.make_label("Current Level: %d\nLevels Cleared: %d\nCategories Collected: %d\nAnimals Rescued: %d" % [lvl, done, cats, rescued_cnt], 15, UITheme.COL_OFFWHITE, 1))

	var spin_btn := UITheme.make_button("Daily Spin  NEW!" if spin_ready else "Daily Spin", "gold", Vector2(226, 50), 17, 24)
	spin_btn.name = "DailySpinButton"
	spin_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spin_btn.pressed.connect(func() -> void:
		close_top()
		show_daily_spin_modal()
	)
	body.add_child(spin_btn)

	var ok := UITheme.make_button("Close", "lavender", Vector2(180, 46), 17, 22)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func() -> void: close_top())
	body.add_child(ok)
	spin_btn.grab_focus()


func show_map_level_preview(level_index: int, on_play: Callable) -> void:
	if _prevent_duplicate_open("map_level_preview"):
		return
	var level_num := level_index + 1
	var gm := get_node_or_null("/root/GameManager")
	var meta := LevelRepository.get_level_map_summary(level_index)
	var terr := MapCatalog.get_territory_for_level(level_num)
	var completed := gm != null and bool(gm.call("is_level_completed", level_num))
	var unlocked := gm == null or bool(gm.call("is_level_unlocked", level_index))

	var dlg := _push_card(tr("Level %d") % level_num, 366.0, true, Callable(), "map_level_preview")
	var body: VBoxContainer = dlg["body"]

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_tray_style(20))
	body.add_child(card)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	card.add_child(pad)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pad.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(64, 82)
	thumb.texture = MapCatalog.load_territory_map_texture(str(terr["id"]), true)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	top_hb.add_child(thumb)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.alignment = BoxContainer.ALIGNMENT_CENTER
	info_col.add_theme_constant_override("separation", 3)
	top_hb.add_child(info_col)

	var terr_lbl := UITheme.make_label("%s (%s)" % [str(terr["name"]), str(terr["kingdom"]).capitalize()], 16, UITheme.COL_PEARL_GOLD, 1)
	terr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info_col.add_child(terr_lbl)

	var terr_mid := MapCatalog.get_mascot_id_for_level(level_num)
	var terr_m := MascotCatalog.get_mascot(terr_mid)
	var terr_m_name := str(terr_m.get("name", "Companion"))
	var comp_row := HBoxContainer.new()
	comp_row.add_theme_constant_override("separation", 6)
	info_col.add_child(comp_row)
	var comp_ic := TextureRect.new()
	comp_ic.name = "PreviewCompanionPortrait"
	comp_ic.custom_minimum_size = Vector2(22, 22)
	comp_ic.texture = MascotCatalog.load_portrait_texture(terr_mid)
	comp_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	comp_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	comp_row.add_child(comp_ic)
	var comp_lbl := UITheme.make_label(terr_m_name, 13, Color("#8DF7FF"), 1)
	comp_lbl.name = "PreviewCompanionLabel"
	comp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	comp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comp_row.add_child(comp_lbl)

	var stats_lbl := UITheme.make_label("Categories: %d  •  Moves: %d" % [int(meta.get("goal", 1)), int(meta.get("moves", 20))], 13, UITheme.COL_OFFWHITE, 1)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info_col.add_child(stats_lbl)

	if completed:
		var best_s := int(gm.call("get_level_best_stars", level_num)) if gm != null else 1
		var rep_lbl := UITheme.make_label(tr("Best: %d/3 Stars — Replayable to improve rating") % best_s, 11, Color("#7BFFB5"), 0)
		rep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rep_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_col.add_child(rep_lbl)

	# Objective badges matching actual level configuration & player's selected theme rescue mascot
	var has_chain := bool(meta.get("has_chain_lock", false))
	var has_rescue := bool(meta.get("has_rescue", false))
	var has_capsules := bool(meta.get("has_capsules", false))
	if has_chain or has_rescue or has_capsules:
		var obj_box := VBoxContainer.new()
		obj_box.add_theme_constant_override("separation", 5)
		vb.add_child(obj_box)
		if has_chain:
			var cl_row := HBoxContainer.new()
			cl_row.add_theme_constant_override("separation", 8)
			obj_box.add_child(cl_row)
			cl_row.add_child(UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(20, 20)))
			var cl_txt := UITheme.make_label("Chain Lock Challenge (%d chained words)" % maxi(int(meta.get("chain_count", 1)), 1), 13, Color("#FFD280"), 1)
			cl_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cl_row.add_child(cl_txt)
		if has_rescue:
			var r_mid := terr_mid
			var r_name := terr_m_name
			var rs_row := HBoxContainer.new()
			rs_row.add_theme_constant_override("separation", 8)
			obj_box.add_child(rs_row)
			var m_ic := TextureRect.new()
			m_ic.custom_minimum_size = Vector2(24, 24)
			m_ic.texture = MascotCatalog.load_portrait_texture(r_mid)
			m_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rs_row.add_child(m_ic)
			var req_r := maxi(int(meta.get("rescue_required", 1)), 1)
			var rs_txt := UITheme.make_label("Rescue %s (Complete %d %s)" % [r_name, req_r, "category" if req_r == 1 else "categories"], 13, Color("#8DF7FF"), 1)
			rs_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			rs_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rs_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rs_row.add_child(rs_txt)
		if has_capsules:
			var cap_row := HBoxContainer.new()
			cap_row.add_theme_constant_override("separation", 8)
			obj_box.add_child(cap_row)
			var cap_ic := TextureRect.new()
			cap_ic.custom_minimum_size = Vector2(24, 24)
			cap_ic.texture = MysteryCapsuleEntity.load_capsule_texture(str(terr.get("kingdom", "ocean")))
			cap_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cap_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cap_row.add_child(cap_ic)
			var cap_cnt := maxi(int(meta.get("capsule_count", 1)), 1)
			var cap_words := maxi(int(meta.get("capsule_words_count", 2)), 2)
			var cap_txt := UITheme.make_label("Mystery Capsule%s (%d %s, %d hidden words)" % ["s" if cap_cnt > 1 else "", cap_cnt, "capsule" if cap_cnt == 1 else "capsules", cap_words], 13, Color("#FFE484"), 1)
			cap_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cap_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cap_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cap_row.add_child(cap_txt)

	# Available boosters strip
	if gm != null:
		var bst_row := HBoxContainer.new()
		bst_row.alignment = BoxContainer.ALIGNMENT_CENTER
		bst_row.add_theme_constant_override("separation", 8)
		vb.add_child(bst_row)
		for bk in ["link", "lightbulb", "compass", "hammer"]:
			var unl := bool(gm.call("is_booster_unlocked", bk))
			var chg := int(gm.call("get_booster_charges", bk))
			var bpill := PanelContainer.new()
			bpill.custom_minimum_size = Vector2(72, 30)
			bpill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#123952") if unl else Color("#1D2430"), Color("#4CE4DC") if unl else Color("#53617A"), 12, 1))
			bst_row.add_child(bpill)
			var bl := UITheme.make_label("%s %s" % [bk.capitalize(), ("x%d" % chg) if unl else "Locked"], 10, Color.WHITE if unl else Color("#8D99AE"), 0)
			bpill.add_child(bl)

	if unlocked:
		var play_btn := UITheme.make_button(tr("Play Level %d") % level_num, "framed_green", Vector2(258, 60), 20, 29)
		play_btn.name = "PreviewPlayLevelButton"
		play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		play_btn.pressed.connect(func() -> void:
			close_top()
			if on_play.is_valid():
				on_play.call(level_index)
		)
		body.add_child(play_btn)
		play_btn.grab_focus()
	else:
		var req_lvl := level_num - 1
		var lock_lbl := UITheme.make_label(tr("Complete Level %d first to unlock this level!") % req_lvl, 14, UITheme.COL_CORAL_PINK, 1)
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(lock_lbl)

	var close_btn := UITheme.make_button(tr("Close"), "lavender", Vector2(198, 48), 16, 24)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: close_top())
	body.add_child(close_btn)


class _CurvedArrow extends Control:
	func _draw() -> void:
		var pts := PackedVector2Array()
		var steps := 18
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p0 := Vector2(4, 16)
			var p1 := Vector2(46, 12)
			var p2 := Vector2(50, 62)
			var pt := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
			pts.append(pt)
		draw_polyline(pts, Color.WHITE, 5.5, true)
		var tip := Vector2(50, 65)
		draw_line(tip, tip + Vector2(-12, -13), Color.WHITE, 5.5, true)
		draw_line(tip, tip + Vector2(11, -13), Color.WHITE, 5.5, true)
