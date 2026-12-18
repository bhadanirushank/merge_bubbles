extends ArkBottomSheet

## Phase 6 Out of Moves Sheet (spec §5.6 & §6.1):
## Shows remaining group count, escalating coin continue (+5 moves: 300 -> 450, max 2),
## once-per-day free Second Wind (+5 moves), Try again (1 heart), and Leave.

signal continue_coins_pressed
signal second_wind_pressed
signal retry_pressed
signal leave_pressed

var _info: Dictionary = {}
var _headline_lbl: Label
var _coins_status_lbl: Label
var _continue_btn: ArkButton
var _second_wind_btn: ArkButton
var _retry_btn: ArkButton
var _leave_btn: ArkButton
var _built_body: bool = false


func _ready() -> void:
	name = "OutOfMovesSheet"
	sheet_title = tr("Out of Moves")
	super._ready()
	_ensure_body()
	# Prevent accidental scrim dismissal without an explicit player choice
	if _close_btn != null:
		for conn in _close_btn.pressed.get_connections():
			_close_btn.pressed.disconnect(conn["callable"])
		_close_btn.pressed.connect(func() -> void:
			leave_pressed.emit()
			close_sheet(true)
		)
	_refresh_view()


func _on_scrim_input(_event: InputEvent) -> void:
	pass


func _ensure_body() -> void:
	if _built_body:
		return
	_built_body = true

	var info_panel := ArkPanel.new()
	info_panel.name = "OutOfMovesInfoPanel"
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(info_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	info_panel.add_child(col)

	_headline_lbl = Label.new()
	_headline_lbl.name = "OutOfMovesHeadline"
	_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_headline_lbl)

	_coins_status_lbl = Label.new()
	_coins_status_lbl.name = "OutOfMovesCoinsLabel"
	_coins_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_coins_status_lbl)

	_continue_btn = ArkButton.new()
	_continue_btn.name = "ContinueCoinsButton"
	_continue_btn.variant = "primary"
	_continue_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_btn.pressed.connect(func() -> void: continue_coins_pressed.emit())
	add_content(_continue_btn)

	_second_wind_btn = ArkButton.new()
	_second_wind_btn.name = "SecondWindButton"
	_second_wind_btn.variant = "secondary"
	_second_wind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_second_wind_btn.pressed.connect(func() -> void: second_wind_pressed.emit())
	add_content(_second_wind_btn)

	_retry_btn = ArkButton.new()
	_retry_btn.name = "OutOfMovesRetryButton"
	_retry_btn.variant = "ghost"
	_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retry_btn.text = tr("Try again")
	_retry_btn.pressed.connect(func() -> void: retry_pressed.emit())
	add_content(_retry_btn)

	_leave_btn = ArkButton.new()
	_leave_btn.name = "OutOfMovesLeaveButton"
	_leave_btn.variant = "ghost"
	_leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leave_btn.text = tr("Leave")
	_leave_btn.pressed.connect(func() -> void: leave_pressed.emit())
	add_content(_leave_btn)


func on_enter(params: Dictionary) -> void:
	_ensure_body()
	configure(params)


func configure(info: Dictionary) -> void:
	_ensure_body()
	_info = info.duplicate(true)
	var next_realm := str(_info.get("realm", "ocean")).to_lower()
	set_realm(next_realm)
	_refresh_view()


func _refresh_view() -> void:
	if not _built_body:
		return
	var g := maxi(int(_info.get("groups_remaining", 1)), 1)
	if g == 1:
		_headline_lbl.text = tr("So close! 1 group left.")
	else:
		_headline_lbl.text = tr("So close! %d groups left.") % g

	var coins := int(_info.get("coins", 0))
	_coins_status_lbl.text = "%s: %d" % [tr("Coins"), coins]

	var price := int(_info.get("continue_price", 300))
	var can_buy := bool(_info.get("can_buy_continue", price > 0))
	var can_afford := bool(_info.get("can_afford_continue", coins >= price))
	_continue_btn.visible = can_buy and price > 0
	if price > 0:
		_continue_btn.text = tr("+5 moves · %d coins") % price
	_continue_btn.disabled = not can_afford

	var sw_avail := bool(_info.get("second_wind_available", true))
	_second_wind_btn.text = tr("Second Wind · free today") if sw_avail else tr("Second Wind · used today")
	_second_wind_btn.disabled = not sw_avail

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var h_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	_headline_lbl.add_theme_font_override("font", disp_f)
	_headline_lbl.add_theme_font_size_override("font_size", h_sz)
	_headline_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_coins_status_lbl.add_theme_font_override("font", body_f)
	_coins_status_lbl.add_theme_font_size_override("font_size", cap_sz)
	_coins_status_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_continue_btn.set_realm(realm)
	_second_wind_btn.set_realm(realm)
	_retry_btn.set_realm(realm)
	_leave_btn.set_realm(realm)
	call_deferred("_layout_sheet")
