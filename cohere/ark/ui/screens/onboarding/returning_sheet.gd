extends ArkBottomSheet

## One-time "Your voyage continues" sheet for migrated v1 saves (spec §5.3).

var _intro_col: VBoxContainer
var _friends_row: HBoxContainer
var _friends_lbl: Label
var _continue_btn: ArkButton


func _ready() -> void:
	OnboardingService.register_translations()
	name = "ReturningPlayerSheet"
	realm = "ocean"
	sheet_title = tr("Your voyage continues")
	super._ready()
	_build_content()


func _build_content() -> void:
	if _intro_col != null:
		return
	_intro_col = VBoxContainer.new()
	_intro_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intro_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	add_content(_intro_col)

	var acc := get_node_or_null("/root/AccessibilityService")
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	for bullet in OnboardingService.get_returning_bullets():
		var card := ArkPanel.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl := Label.new()
		lbl.text = "• %s" % tr(bullet)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", body_f)
		lbl.add_theme_font_size_override("font_size", body_sz)
		lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
		card.add_child(lbl)
		_intro_col.add_child(card)

	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var roster: Array = st.get("roster", []) if st.get("roster") is Array else []

	var friends_panel := ArkPanel.new()
	friends_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fp_col := VBoxContainer.new()
	fp_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	friends_panel.add_child(fp_col)

	_friends_lbl = Label.new()
	_friends_lbl.text = "%s: %d / 30" % [tr("Friends Aboard"), roster.size()]
	_friends_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_friends_lbl.add_theme_font_override("font", disp_f)
	_friends_lbl.add_theme_font_size_override("font_size", cap_sz)
	_friends_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	fp_col.add_child(_friends_lbl)

	_friends_row = HBoxContainer.new()
	_friends_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_friends_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	fp_col.add_child(_friends_row)

	var shown := mini(roster.size(), 4)
	for i in shown:
		var md := MascotDisplay.new()
		md.configure(str(roster[i]), "idle", Vector2(56, 56), false)
		_friends_row.add_child(md)

	_intro_col.add_child(friends_panel)

	_continue_btn = ArkButton.new()
	_continue_btn.name = "ReturningContinueButton"
	_continue_btn.variant = "primary"
	_continue_btn.text = tr("Continue")
	_continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_btn.pressed.connect(_on_continue_pressed)
	_intro_col.add_child(_continue_btn)


func _mark_seen() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		var st_var: Variant = gm.get("state")
		if st_var is Dictionary:
			OnboardingService.mark_returning_sheet_seen(st_var as Dictionary)
			gm.call("flush_save")


func _on_continue_pressed() -> void:
	_mark_seen()
	close_sheet()


func close_sheet(instant: bool = false) -> void:
	_mark_seen()
	super.close_sheet(instant or DisplayServer.get_name() == "headless")


func on_enter(params: Dictionary) -> void:
	set_realm(str(params.get("realm", "ocean")))
	set_title(tr("Your voyage continues"))
