extends ArkBottomSheet

## Phase 6 Pause Bottom Sheet (spec §5.6):
## Resume, inline quick audio/haptics toggles, Restart (1-heart confirm),
## and Leave (1-heart confirm).

signal resumed
signal restart_requested
signal leave_requested

var _level_num: int = 1
var _hearts: int = 5
var _pending_confirm: String = "" # "" | "restart" | "leave"

var _sub_lbl: Label
var _settings_panel: ArkPanel
var _music_tog: CheckButton
var _sfx_tog: CheckButton
var _hap_tog: CheckButton
var _resume_btn: ArkButton
var _restart_btn: ArkButton
var _leave_btn: ArkButton
var _confirm_panel: ArkPanel
var _confirm_lbl: Label
var _confirm_yes_btn: ArkButton
var _confirm_no_btn: ArkButton
var _built_body: bool = false


func _ready() -> void:
	name = "PauseSheet"
	sheet_title = tr("Paused")
	super._ready()
	_ensure_body()
	_sync_from_state()


func _ensure_body() -> void:
	if _built_body:
		return
	_built_body = true

	_sub_lbl = Label.new()
	_sub_lbl.name = "PauseLevelLabel"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_content(_sub_lbl)

	_settings_panel = ArkPanel.new()
	_settings_panel.name = "PauseQuickSettings"
	_settings_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_settings_panel)

	var s_col := VBoxContainer.new()
	s_col.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_settings_panel.add_child(s_col)

	_music_tog = _make_toggle_row("PauseMusicToggle", tr("Music"), "music", s_col)
	_sfx_tog = _make_toggle_row("PauseSfxToggle", tr("Sound Effects"), "sfx", s_col)
	_hap_tog = _make_toggle_row("PauseHapticsToggle", tr("Haptics"), "haptics", s_col)

	_confirm_panel = ArkPanel.new()
	_confirm_panel.name = "PauseConfirmPanel"
	_confirm_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_panel.visible = false
	add_content(_confirm_panel)

	var c_col := VBoxContainer.new()
	c_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_confirm_panel.add_child(c_col)

	_confirm_lbl = Label.new()
	_confirm_lbl.name = "PauseConfirmLabel"
	_confirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_lbl.text = tr("You'll lose 1 heart.")
	c_col.add_child(_confirm_lbl)

	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	c_col.add_child(c_row)

	_confirm_no_btn = ArkButton.new()
	_confirm_no_btn.name = "PauseConfirmCancelButton"
	_confirm_no_btn.variant = "secondary"
	_confirm_no_btn.text = tr("Stay")
	_confirm_no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no_btn.pressed.connect(func() -> void: _show_confirm(""))
	c_row.add_child(_confirm_no_btn)

	_confirm_yes_btn = ArkButton.new()
	_confirm_yes_btn.name = "PauseConfirmAcceptButton"
	_confirm_yes_btn.variant = "primary"
	_confirm_yes_btn.text = tr("Confirm")
	_confirm_yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes_btn.pressed.connect(_on_confirm_accepted)
	c_row.add_child(_confirm_yes_btn)

	_resume_btn = ArkButton.new()
	_resume_btn.name = "PauseResumeButton"
	_resume_btn.variant = "primary"
	_resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume_btn.text = tr("Resume")
	_resume_btn.pressed.connect(func() -> void:
		resumed.emit()
		close_sheet()
	)
	add_content(_resume_btn)

	_restart_btn = ArkButton.new()
	_restart_btn.name = "PauseRestartButton"
	_restart_btn.variant = "secondary"
	_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restart_btn.text = tr("Restart")
	_restart_btn.pressed.connect(func() -> void: _show_confirm("restart"))
	add_content(_restart_btn)

	_leave_btn = ArkButton.new()
	_leave_btn.name = "PauseLeaveButton"
	_leave_btn.variant = "ghost"
	_leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leave_btn.text = tr("Leave")
	_leave_btn.pressed.connect(func() -> void: _show_confirm("leave"))
	add_content(_leave_btn)


func _make_toggle_row(ctrl_name: String, label_txt: String, setting_key: String, parent: VBoxContainer) -> CheckButton:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	var tog := CheckButton.new()
	tog.name = ctrl_name
	tog.custom_minimum_size = Vector2(56, 44)
	tog.toggled.connect(func(on: bool) -> void:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null:
			gm.call("set_setting", setting_key, on)
		var afx := get_node_or_null("/root/AudioFx")
		if afx != null and afx.has_method("apply_settings"):
			afx.call("apply_settings")
	)
	row.add_child(tog)
	return tog


func on_enter(params: Dictionary) -> void:
	_ensure_body()
	realm = str(params.get("realm", "ocean")).to_lower()
	_level_num = maxi(int(params.get("level_num", 1)), 1)
	_hearts = maxi(int(params.get("hearts", 5)), 0)
	set_realm(realm)
	_show_confirm("")
	_sync_from_state()


func _sync_from_state() -> void:
	if not _built_body:
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		_music_tog.set_pressed_no_signal(bool(gm.call("get_setting", "music", true)))
		_sfx_tog.set_pressed_no_signal(bool(gm.call("get_setting", "sfx", true)))
		_hap_tog.set_pressed_no_signal(bool(gm.call("get_setting", "haptics", true)))
		_hearts = int(gm.call("get_hearts"))
	_sub_lbl.text = "%s %d · ♥ %d" % [tr("Level"), _level_num, _hearts]
	_apply_body_fonts()


func _show_confirm(kind: String) -> void:
	_pending_confirm = kind
	var active := kind != ""
	_confirm_panel.visible = active
	_resume_btn.visible = not active
	_restart_btn.visible = not active
	_leave_btn.visible = not active
	if kind == "restart":
		_confirm_lbl.text = tr("Restart this level? You'll lose 1 heart.")
		_confirm_yes_btn.text = tr("Restart")
	elif kind == "leave":
		_confirm_lbl.text = tr("You'll lose 1 heart.")
		_confirm_yes_btn.text = tr("Leave")
	call_deferred("_layout_sheet")


func _on_confirm_accepted() -> void:
	var action := _pending_confirm
	_show_confirm("")
	if action == "restart":
		restart_requested.emit()
		close_sheet(true)
	elif action == "leave":
		leave_requested.emit()
		close_sheet(true)


func _apply_body_fonts() -> void:
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	_sub_lbl.add_theme_font_override("font", body_f)
	_sub_lbl.add_theme_font_size_override("font_size", body_sz)
	_sub_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	_confirm_lbl.add_theme_font_override("font", body_f)
	_confirm_lbl.add_theme_font_size_override("font_size", body_sz)
	_confirm_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_resume_btn.set_realm(realm)
	_restart_btn.set_realm(realm)
	_leave_btn.set_realm(realm)
