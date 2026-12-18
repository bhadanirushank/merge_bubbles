extends ArkBottomSheet

## Phase 6 Level Failed Sheet (spec §5.6 & §8):
## "The tide turned." with companion/territory mascot in sad pose,
## Try again (1 heart), and Voyage return.

signal retry_pressed
signal voyage_pressed

var _level_num: int = 1
var _mascot_id: String = MascotCatalog.DEFAULT_MASCOT_ID

var _card_panel: ArkPanel
var _mascot: MascotDisplay
var _msg_lbl: Label
var _retry_btn: ArkButton
var _voyage_btn: ArkButton
var _built_body: bool = false


func _ready() -> void:
	name = "LevelFailedSheet"
	sheet_title = tr("Level 1")
	super._ready()
	_ensure_body()
	if _close_btn != null:
		for conn in _close_btn.pressed.get_connections():
			_close_btn.pressed.disconnect(conn["callable"])
		_close_btn.pressed.connect(func() -> void:
			voyage_pressed.emit()
			close_sheet(true)
		)
	_refresh_view()


func _on_scrim_input(_event: InputEvent) -> void:
	pass


func _ensure_body() -> void:
	if _built_body:
		return
	_built_body = true

	_card_panel = ArkPanel.new()
	_card_panel.name = "FailedCardPanel"
	_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_card_panel)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_card_panel.add_child(col)

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(120, 120)
	col.add_child(m_wrap)

	_mascot = MascotDisplay.new()
	_mascot.name = "FailedMascot"
	_mascot.configure(_mascot_id, "sad", Vector2(112, 112), false)
	m_wrap.add_child(_mascot)

	_msg_lbl = Label.new()
	_msg_lbl.name = "FailedTitleLabel"
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_lbl.text = tr("The tide turned.")
	col.add_child(_msg_lbl)

	_retry_btn = ArkButton.new()
	_retry_btn.name = "FailedRetryButton"
	_retry_btn.variant = "primary"
	_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retry_btn.text = tr("Try again")
	_retry_btn.pressed.connect(func() -> void: retry_pressed.emit())
	add_content(_retry_btn)

	_voyage_btn = ArkButton.new()
	_voyage_btn.name = "FailedVoyageButton"
	_voyage_btn.variant = "secondary"
	_voyage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_voyage_btn.text = tr("Voyage")
	_voyage_btn.pressed.connect(func() -> void: voyage_pressed.emit())
	add_content(_voyage_btn)


func on_enter(params: Dictionary) -> void:
	_ensure_body()
	_level_num = maxi(int(params.get("level_num", 1)), 1)
	var next_realm := str(params.get("realm", "ocean")).to_lower()
	_mascot_id = str(params.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	set_title(tr("Level %d") % _level_num)
	set_realm(next_realm)
	_refresh_view()


func _refresh_view() -> void:
	if not _built_body:
		return
	if _mascot != null:
		_mascot.configure(_mascot_id, "sad", Vector2(112, 112), false)
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var h_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	_msg_lbl.text = tr("The tide turned.")
	_msg_lbl.add_theme_font_override("font", disp_f)
	_msg_lbl.add_theme_font_size_override("font_size", h_sz)
	_msg_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_retry_btn.set_realm(realm)
	_voyage_btn.set_realm(realm)
	call_deferred("_layout_sheet")
