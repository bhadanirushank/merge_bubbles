extends ArkBottomSheet

const NotifCls := preload("res://ark/services/notification_service.gd")

## Full Phase 3 Settings sheet (spec §5.9, excluding Phase 11 Notifications).
## Persists Audio, Haptics, Language, and Accessibility toggles via SaveService
## and presents offline bundled Legal/Support/About notices when URLs are unset.

var _sfx_btn: ArkButton
var _music_btn: ArkButton
var _haptics_btn: ArkButton
var _name_it_btn: ArkButton
var _lang_btn: ArkButton
var _easy_read_btn: ArkButton
var _colorblind_btn: ArkButton
var _scale_chips: Dictionary = {}
var _rm_chips: Dictionary = {}
var _notif_daily_btn: ArkButton
var _notif_time_btn: ArkButton
var _notif_hearts_btn: ArkButton
var _notif_status_lbl: Label
var _player_id_btn: ArkButton
var _toast: ArkToast
var _dialog: ArkDialog
var _syncing: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Settings"))
	if _safe_area != null:
		_safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _stage != null:
		_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _panel != null:
		_panel.gui_input.connect(_on_panel_grab_input)
	_build_settings_rows()
	_refresh_controls()


func _on_panel_grab_input(event: InputEvent) -> void:
	if _panel == null:
		return
	var top_limit := _panel.global_position.y + 72.0
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.global_position.y > top_limit:
			return
		_on_grab_input(event)
	elif event is InputEventMouseMotion and _dragging:
		_on_grab_input(event)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and st.position.y > top_limit:
			return
		_on_grab_input(event)
	elif event is InputEventScreenDrag and _dragging:
		_on_grab_input(event)


func on_enter(params: Dictionary) -> void:
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_refresh_controls()


func close_sheet(instant: bool = false) -> void:
	if DisplayServer.get_name() == "headless":
		super.close_sheet(true)
	else:
		super.close_sheet(instant)


func _section_label(title_text: String) -> Label:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var acc := get_node_or_null("/root/AccessibilityService")
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", fs)
	lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	return lbl


func _make_toggle_row(row_name: String, label_text: String, on_press: Callable) -> ArkButton:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var acc := get_node_or_null("/root/AccessibilityService")
	var f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", fs)
	lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	row.add_child(lbl)

	var btn := ArkButton.new()
	btn.name = row_name
	btn.variant = "secondary"
	btn.realm = realm
	btn.custom_minimum_size = Vector2(96, 44)
	btn.pressed.connect(on_press)
	row.add_child(btn)

	add_content(row)
	return btn


func _build_settings_rows() -> void:
	add_content(_section_label(tr("Audio & Touch")))
	_sfx_btn = _make_toggle_row("SoundToggleButton", tr("Sound"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var cur := bool(gm.call("get_setting", "sfx", true)) if gm != null else true
		set_sfx_enabled(not cur)
	)
	_music_btn = _make_toggle_row("MusicToggleButton", tr("Music"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var cur := bool(gm.call("get_setting", "music", true)) if gm != null else true
		set_music_enabled(not cur)
	)
	_haptics_btn = _make_toggle_row("HapticsToggleButton", tr("Haptics"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var cur := bool(gm.call("get_setting", "haptics", true)) if gm != null else true
		set_haptics_enabled(not cur)
	)
	_name_it_btn = _make_toggle_row("NameItToggleButton", tr("Name-It Bonus"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var cur := NameItSystem.is_enabled(gm)
		set_name_it_enabled(not cur)
	)

	add_content(_section_label(tr("Languages")))
	_lang_btn = ArkButton.new()
	_lang_btn.name = "LanguageCycleButton"
	_lang_btn.variant = "ghost"
	_lang_btn.realm = realm
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_btn.pressed.connect(_on_cycle_language)
	add_content(_lang_btn)

	add_content(_section_label(tr("Accessibility")))
	_easy_read_btn = _make_toggle_row("EasyReadToggleButton", tr("Easy-Read Font"), func() -> void:
		var acc := get_node_or_null("/root/AccessibilityService")
		var cur := bool(acc.get("easy_read")) if acc != null else false
		set_easy_read_enabled(not cur)
	)

	var scale_lbl := _section_label(tr("Text Size"))
	scale_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	add_content(scale_lbl)
	var scale_row := HBoxContainer.new()
	scale_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	for pct: int in [100, 115, 130]:
		var chip := ArkChip.new()
		chip.name = "TextScaleChip_%d" % pct
		chip.text = "%d%%" % pct
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p_val := pct
		chip.pressed.connect(func() -> void: set_text_scale_pct(p_val))
		scale_row.add_child(chip)
		_scale_chips[pct] = chip
	add_content(scale_row)

	_colorblind_btn = _make_toggle_row("ColorblindToggleButton", tr("Colorblind Patterns"), func() -> void:
		var acc := get_node_or_null("/root/AccessibilityService")
		var cur := bool(acc.get("colorblind_patterns")) if acc != null else false
		set_colorblind_enabled(not cur)
	)

	var rm_lbl := _section_label(tr("Reduce Motion"))
	rm_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	add_content(rm_lbl)
	var rm_row := HBoxContainer.new()
	rm_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rm_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	for mode_spec in [{"id": "system", "label": "System"}, {"id": "on", "label": "On"}, {"id": "off", "label": "Off"}]:
		var chip := ArkChip.new()
		var mode_id := str(mode_spec["id"])
		chip.name = "ReduceMotionChip_%s" % mode_id
		chip.text = tr(str(mode_spec["label"]))
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.pressed.connect(func() -> void: set_reduce_motion_mode(mode_id))
		rm_row.add_child(chip)
		_rm_chips[mode_id] = chip
	add_content(rm_row)

	add_content(_section_label(tr("Notifications")))
	_notif_daily_btn = _make_toggle_row("NotificationsDailyToggle", tr("Daily Reminder"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.get("state") is Dictionary:
			var st := gm.get("state") as Dictionary
			if not (st.get("notification_prefs") is Dictionary):
				st["notification_prefs"] = {"enabled": false, "daily_time": "19:00", "hearts_full": true, "prompt_shown": true}
			var np: Dictionary = st["notification_prefs"]
			np["enabled"] = not bool(np.get("enabled", false))
			if bool(np["enabled"]):
				NotifCls.request_permission_if_native()
			gm.call("flush_save")
			var ns := get_node_or_null("/root/NotificationService")
			if ns != null and ns.has_method("sync_schedule_from_game_manager"):
				ns.call("sync_schedule_from_game_manager")
			_refresh_controls()
	)
	_notif_time_btn = _make_toggle_row("NotificationsTimeButton", tr("Reminder Time"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.get("state") is Dictionary:
			var st := gm.get("state") as Dictionary
			if not (st.get("notification_prefs") is Dictionary):
				st["notification_prefs"] = {"enabled": false, "daily_time": "19:00", "hearts_full": true, "prompt_shown": true}
			var np: Dictionary = st["notification_prefs"]
			var cur_t := str(np.get("daily_time", "19:00"))
			var idx := NotifCls.ALLOWED_TIMES.find(cur_t)
			var next_idx := (idx + 1) % NotifCls.ALLOWED_TIMES.size()
			np["daily_time"] = NotifCls.ALLOWED_TIMES[next_idx]
			gm.call("flush_save")
			_refresh_controls()
	)
	_notif_hearts_btn = _make_toggle_row("NotificationsHeartsToggle", tr("Hearts Full"), func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.get("state") is Dictionary:
			var st := gm.get("state") as Dictionary
			if not (st.get("notification_prefs") is Dictionary):
				st["notification_prefs"] = {"enabled": false, "daily_time": "19:00", "hearts_full": true, "prompt_shown": true}
			var np: Dictionary = st["notification_prefs"]
			np["hearts_full"] = not bool(np.get("hearts_full", true))
			gm.call("flush_save")
			_refresh_controls()
	)
	_notif_status_lbl = Label.new()
	_notif_status_lbl.name = "NotificationsStatusLabel"
	_notif_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notif_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_content(_notif_status_lbl)

	add_content(_section_label(tr("Support & Legal")))
	var legal_row := HBoxContainer.new()
	legal_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legal_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)

	var priv_btn := ArkButton.new()
	priv_btn.name = "PrivacyButton"
	priv_btn.variant = "ghost"
	priv_btn.realm = realm
	priv_btn.text = tr("Privacy")
	priv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	priv_btn.pressed.connect(func() -> void: _open_legal_doc_or_url(tr("Privacy Policy"), BrandConfig.TODO_FROM_JJ_PRIVACY_URL, "res://ark/legal/privacy_policy.md", tr("Privacy Notice")))
	legal_row.add_child(priv_btn)

	var terms_btn := ArkButton.new()
	terms_btn.name = "TermsButton"
	terms_btn.variant = "ghost"
	terms_btn.realm = realm
	terms_btn.text = tr("Terms")
	terms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terms_btn.pressed.connect(func() -> void: _open_legal_doc_or_url(tr("Terms of Use"), BrandConfig.TODO_FROM_JJ_TERMS_URL, "res://ark/legal/terms_of_use.md", tr("Terms Notice")))
	legal_row.add_child(terms_btn)

	var sup_btn := ArkButton.new()
	sup_btn.name = "SupportButton"
	sup_btn.variant = "ghost"
	sup_btn.realm = realm
	sup_btn.text = tr("Support")
	sup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sup_btn.pressed.connect(func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var uid := str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()
		_open_legal_or_notice(tr("Support"), BrandConfig.TODO_FROM_JJ_SUPPORT_URL, tr("Support Notice") % uid)
	)
	legal_row.add_child(sup_btn)
	add_content(legal_row)

	_player_id_btn = ArkButton.new()
	_player_id_btn.name = "CopyPlayerIdButton"
	_player_id_btn.variant = "secondary"
	_player_id_btn.realm = realm
	_player_id_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_id_btn.pressed.connect(_on_copy_player_id)
	add_content(_player_id_btn)

	var about_btn := ArkButton.new()
	about_btn.name = "AboutButton"
	about_btn.variant = "ghost"
	about_btn.realm = realm
	about_btn.text = tr("About")
	about_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about_btn.pressed.connect(_on_about_pressed)
	add_content(about_btn)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)

	_dialog = ArkDialog.new()
	_dialog.visible = false
	add_child(_dialog)


func set_sfx_enabled(enabled: bool) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("set_setting", "sfx", enabled)
	_refresh_controls()


func set_music_enabled(enabled: bool) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("set_setting", "music", enabled)
	_refresh_controls()


func set_haptics_enabled(enabled: bool) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("set_setting", "haptics", enabled)
	_refresh_controls()


func set_name_it_enabled(enabled: bool) -> void:
	var gm := get_node_or_null("/root/GameManager")
	NameItSystem.set_enabled(gm, enabled)
	_refresh_controls()


func set_language_name(lang_name: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("set_setting", "language", lang_name)
	_refresh_controls()


func set_easy_read_enabled(enabled: bool) -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.call("set_easy_read", enabled)
	_ensure_save_flushed()
	_refresh_controls()


func set_text_scale_pct(pct: int) -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.call("set_text_scale", pct)
	_ensure_save_flushed()
	_refresh_controls()


func set_colorblind_enabled(enabled: bool) -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.call("set_colorblind_patterns", enabled)
	_ensure_save_flushed()
	_refresh_controls()


func set_reduce_motion_mode(mode: String) -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.call("set_reduce_motion_mode", mode)
	_ensure_save_flushed()
	_refresh_controls()


func _ensure_save_flushed() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("flush_save"):
		gm.call("flush_save")


func _on_cycle_language() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var cur := str(gm.call("get_setting", "language", "English")) if gm != null else "English"
	var idx := 0
	for i in Localization.LANGUAGE_ENTRIES.size():
		if str(Localization.LANGUAGE_ENTRIES[i]["name"]) == cur:
			idx = (i + 1) % Localization.LANGUAGE_ENTRIES.size()
			break
	set_language_name(str(Localization.LANGUAGE_ENTRIES[idx]["name"]))


func _open_legal_or_notice(title_text: String, url: String, fallback_notice: String) -> void:
	if BrandConfig.is_url_configured(url):
		OS.shell_open(url)
		return
	if _dialog != null:
		_dialog.realm = realm
		_dialog.open_dialog(title_text, fallback_notice, tr("Close"), "")


func _open_legal_doc_or_url(title_text: String, url: String, doc_path: String, fallback_notice: String) -> void:
	if BrandConfig.is_url_configured(url):
		OS.shell_open(url)
		return
	var doc_body := FileAccess.get_file_as_string(doc_path) if FileAccess.file_exists(doc_path) else fallback_notice
	if doc_body.strip_edges() == "":
		doc_body = fallback_notice
	if _dialog != null:
		_dialog.realm = realm
		_dialog.open_dialog(title_text, doc_body, tr("Close"), "")


func _on_copy_player_id() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var uid := str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()
	DisplayServer.clipboard_set(uid)
	if _toast != null:
		_toast.realm = realm
		_toast.show_toast(tr("Copied") + ": " + uid, 2.0)


func _on_about_pressed() -> void:
	var ver := str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var body := "%s (%s)\n%s\n\n%s" % [
		BrandConfig.STORE_NAME,
		ver,
		BrandConfig.TAGLINE,
		"Atkinson Hyperlegible Font — SIL Open Font License 1.1",
	]
	if _dialog != null:
		_dialog.realm = realm
		_dialog.open_dialog(tr("About"), body, tr("Close"), "")


func _refresh_controls() -> void:
	if _syncing or _sfx_btn == null:
		return
	_syncing = true
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")

	var sfx_on := bool(gm.call("get_setting", "sfx", true)) if gm != null else true
	var mus_on := bool(gm.call("get_setting", "music", true)) if gm != null else true
	var hap_on := bool(gm.call("get_setting", "haptics", true)) if gm != null else true
	var ni_on := NameItSystem.is_enabled(gm)
	var lang := str(gm.call("get_setting", "language", "English")) if gm != null else "English"
	var uid := str(gm.call("get_user_id")) if gm != null else BrandConfig.format_player_id()

	_sfx_btn.text = tr("On") if sfx_on else tr("Off")
	_music_btn.text = tr("On") if mus_on else tr("Off")
	_haptics_btn.text = tr("On") if hap_on else tr("Off")
	if _name_it_btn != null:
		_name_it_btn.text = tr("On") if ni_on else tr("Off")
	_lang_btn.text = "%s: %s" % [tr("Languages"), lang]
	_player_id_btn.text = "%s · %s" % [tr("Copy Player ID"), uid]

	if acc != null:
		var er := bool(acc.get("easy_read"))
		var sc := int(acc.get("text_scale"))
		var cb := bool(acc.get("colorblind_patterns"))
		var rm := str(acc.get("reduce_motion_mode"))
		_easy_read_btn.text = tr("On") if er else tr("Off")
		_colorblind_btn.text = tr("On") if cb else tr("Off")
		for k in _scale_chips.keys():
			(_scale_chips[k] as ArkChip).set_selected(int(k) == sc)
		for rk in _rm_chips.keys():
			(_rm_chips[rk] as ArkChip).set_selected(str(rk) == rm)
	if _notif_daily_btn != null and gm != null and gm.get("state") is Dictionary:
		var np: Dictionary = (gm.get("state") as Dictionary).get("notification_prefs", {})
		_notif_daily_btn.text = tr("On") if bool(np.get("enabled", false)) else tr("Off")
		if _notif_time_btn != null:
			_notif_time_btn.text = str(np.get("daily_time", "19:00"))
		if _notif_hearts_btn != null:
			_notif_hearts_btn.text = tr("On") if bool(np.get("hearts_full", true)) else tr("Off")
		if _notif_status_lbl != null:
			_notif_status_lbl.text = NotifCls.get_platform_status_text()
			if acc != null:
				_notif_status_lbl.add_theme_font_override("font", acc.call("get_body_font", false))
				_notif_status_lbl.add_theme_font_size_override("font_size", int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)))
			_notif_status_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	_syncing = false
