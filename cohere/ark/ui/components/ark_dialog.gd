class_name ArkDialog
extends Control

## Centered confirmation dialog inside safe area with scrim, title, body,
## and primary/secondary ArkButtons.

signal confirmed
signal cancelled

@export var realm: String = "ocean"

var _scrim: ColorRect
var _safe_area: ArkSafeAreaContainer
var _center: CenterContainer
var _card: ArkPanel
var _title_lbl: Label
var _body_lbl: Label
var _confirm_btn: ArkButton
var _cancel_btn: ArkButton
var _acc_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_connect_acc()
	_apply_style()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := ArkTheme.get_service(self, "AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_style):
			acc.changed.disconnect(_apply_style)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_style)
		_acc_connected = true


func _build_ui() -> void:
	if _card != null:
		return
	_scrim = ColorRect.new()
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = ArkTokens.SCRIM
	_scrim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_dialog(false)
	)
	add_child(_scrim)

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.extra_padding = ArkTokens.SPACE_LG
	add_child(_safe_area)

	_center = CenterContainer.new()
	_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_safe_area.add_child(_center)

	_card = ArkPanel.new()
	_card.custom_minimum_size = Vector2(300, 0)
	_card.raised = true
	_center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_card.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_body_lbl)

	var btn_row := HFlowContainer.new()
	btn_row.alignment = FlowContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("h_separation", ArkTokens.SPACE_MD)
	btn_row.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	vbox.add_child(btn_row)

	_cancel_btn = ArkButton.new()
	_cancel_btn.variant = "secondary"
	_cancel_btn.text = "Cancel"
	_cancel_btn.pressed.connect(func() -> void: close_dialog(false))
	btn_row.add_child(_cancel_btn)

	_confirm_btn = ArkButton.new()
	_confirm_btn.variant = "primary"
	_confirm_btn.text = "Confirm"
	_confirm_btn.pressed.connect(func() -> void: close_dialog(true))
	btn_row.add_child(_confirm_btn)


func open_dialog(title_txt: String, body_txt: String, confirm_txt: String = "Confirm", cancel_txt: String = "Cancel") -> void:
	_build_ui()
	_title_lbl.text = title_txt
	_body_lbl.text = body_txt
	_confirm_btn.text = confirm_txt
	_cancel_btn.text = cancel_txt
	_cancel_btn.visible = cancel_txt != ""
	_apply_style()
	visible = true
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("fade_in", _scrim, 0.16)
		mk.call("pop_in", _card, 0.0, realm)


func close_dialog(is_confirmed: bool) -> void:
	visible = false
	if is_confirmed:
		confirmed.emit()
	else:
		cancelled.emit()


func _apply_style() -> void:
	_build_ui()
	_card.set_realm(realm)
	_confirm_btn.set_realm(realm)
	_cancel_btn.set_realm(realm)
	var vp_w := get_viewport_rect().size.x
	if vp_w <= 1.0:
		vp_w = 390.0
	_card.custom_minimum_size.x = minf(vp_w - 40.0, 420.0)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var t_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var b_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var f_bold: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var f_reg: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font

	_title_lbl.add_theme_font_override("font", f_bold)
	_title_lbl.add_theme_font_size_override("font_size", t_fs)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_body_lbl.add_theme_font_override("font", f_reg)
	_body_lbl.add_theme_font_size_override("font_size", b_fs)
	_body_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
