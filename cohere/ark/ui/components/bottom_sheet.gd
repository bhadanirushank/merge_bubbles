class_name ArkBottomSheet
extends Control

## Safe-area-aware modal bottom sheet with grabber, swipe-down dismiss,
## scrim tap dismiss, scrollable body, and <= 92% max safe height.

signal dismissed

@export var realm: String = "ocean"
@export var sheet_title: String = "Sheet"

var _scrim: ColorRect
var _safe_area: ArkSafeAreaContainer
var _stage: Control
var _panel: PanelContainer
var _grabber_bar: ColorRect
var _title_lbl: Label
var _close_btn: ArkButton
var _scroll: ScrollContainer
var _content_vbox: VBoxContainer

var _dragging: bool = false
var _drag_start_y: float = 0.0
var _panel_rest_y: float = 0.0
var _drag_last_y: float = 0.0
var _drag_vel_y: float = 0.0
var _acc_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_connect_acc()
	_apply_style()
	resized.connect(_layout_sheet)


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
	if _panel != null:
		return
	_scrim = ColorRect.new()
	_scrim.name = "SheetScrim"
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = ArkTokens.SCRIM
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "SheetSafeArea"
	add_child(_safe_area)

	_stage = Control.new()
	_stage.name = "SheetStage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.resized.connect(_layout_sheet)
	_safe_area.add_child(_stage)

	_panel = PanelContainer.new()
	_panel.name = "SheetPanel"
	_stage.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_panel.add_child(vbox)

	var grab_hit := CenterContainer.new()
	grab_hit.custom_minimum_size = Vector2(0, 16)
	grab_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	grab_hit.gui_input.connect(_on_grab_input)
	vbox.add_child(grab_hit)

	_grabber_bar = ColorRect.new()
	_grabber_bar.custom_minimum_size = Vector2(40, 5)
	_grabber_bar.color = Color(1.0, 1.0, 1.0, 0.35)
	_grabber_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grab_hit.add_child(_grabber_bar)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	header.gui_input.connect(_on_grab_input)
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.name = "SheetTitle"
	_title_lbl.text = sheet_title
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title_lbl)

	_close_btn = ArkButton.new()
	_close_btn.name = "SheetCloseButton"
	_close_btn.variant = "icon"
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(44, 44)
	_close_btn.pressed.connect(func() -> void: close_sheet())
	header.add_child(_close_btn)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_scroll.add_child(_content_vbox)


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)
	call_deferred("_layout_sheet")


func set_title(next_title: String) -> void:
	sheet_title = next_title
	_build_ui()
	_title_lbl.text = sheet_title


func set_realm(next_realm: String) -> void:
	realm = next_realm
	_apply_style()


func add_content(node: Control) -> void:
	_build_ui()
	_content_vbox.add_child(node)
	call_deferred("_layout_sheet")


func clear_content() -> void:
	_build_ui()
	for ch in _content_vbox.get_children():
		ch.queue_free()


func get_sheet_panel() -> PanelContainer:
	_build_ui()
	return _panel


func open_sheet(instant: bool = false) -> void:
	_build_ui()
	visible = true
	_safe_area.apply_safe_area()
	_layout_sheet()
	var mk := get_node_or_null("/root/MotionKit")
	if not instant and mk != null:
		mk.call("sheet_in", _scrim, _panel, _panel_rest_y, true)
	else:
		_scrim.modulate.a = 1.0
		_panel.modulate.a = 1.0
		_panel.position.y = _panel_rest_y


func close_sheet(instant: bool = false) -> void:
	if not visible:
		return
	var mk := get_node_or_null("/root/MotionKit")
	if not instant and mk != null:
		var hide_y := _stage.size.y + 40.0
		var tw: Tween = mk.call("sheet_out", _scrim, _panel, hide_y, true)
		if tw != null:
			tw.finished.connect(func() -> void:
				if is_instance_valid(self):
					visible = false
					dismissed.emit()
			)
			return
	visible = false
	dismissed.emit()


func _estimate_content_height(inner_w: float) -> float:
	var total := 0.0
	var sep := float(_content_vbox.get_theme_constant("separation"))
	var count := 0
	for ch in _content_vbox.get_children():
		if not (ch is Control) or not (ch as Control).visible:
			continue
		var ctrl := ch as Control
		var ch_h := ctrl.get_combined_minimum_size().y
		if ctrl is Label:
			var lbl := ctrl as Label
			if lbl.autowrap_mode != TextServer.AUTOWRAP_OFF:
				var f: Font = lbl.get_theme_font("font")
				var fs: int = lbl.get_theme_font_size("font_size")
				if f != null and fs > 0:
					ch_h = ceilf(f.get_multiline_string_size(lbl.text, lbl.horizontal_alignment, inner_w, fs).y) + 6.0
					lbl.custom_minimum_size = Vector2(inner_w, ch_h)
		total += ch_h
		count += 1
	if count > 1:
		total += sep * float(count - 1)
	return maxf(total, 48.0)


func _layout_sheet() -> void:
	if _stage == null or _panel == null:
		return
	var stage_sz := _stage.size
	if stage_sz.x <= 1.0 or stage_sz.y <= 1.0:
		var ins := _safe_area.get_resolved_insets()
		var vp := get_viewport_rect().size
		if vp.x <= 1.0:
			vp = Vector2(390, 844)
		stage_sz = Vector2(
			maxf(vp.x - float(ins["left"] + ins["right"]), 200.0),
			maxf(vp.y - float(ins["top"] + ins["bottom"]), 240.0)
		)

	var max_w := minf(stage_sz.x, 560.0)
	var max_h := floorf(stage_sz.y * 0.92)
	var inner_w := maxf(max_w - 40.0, 160.0)
	_scroll.custom_minimum_size = Vector2(inner_w, 0.0)
	_content_vbox.custom_minimum_size.x = inner_w
	var content_min_h := _estimate_content_height(inner_w)
	var chrome_h := 116.0
	var desired_h := clampf(content_min_h + chrome_h, 200.0, max_h)
	_scroll.custom_minimum_size.y = clampf(desired_h - chrome_h, 72.0, max_h - chrome_h)

	_panel.size = Vector2(max_w, desired_h)
	_panel.position.x = floorf((stage_sz.x - max_w) * 0.5)
	_panel_rest_y = stage_sz.y - desired_h
	if not _dragging:
		_panel.position.y = _panel_rest_y


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_sheet()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			close_sheet()


func _on_grab_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_drag(mb.global_position.y)
			elif _dragging:
				_end_drag()
	elif event is InputEventMouseMotion and _dragging:
		_update_drag((event as InputEventMouseMotion).global_position.y)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_begin_drag(st.position.y)
		elif _dragging:
			_end_drag()
	elif event is InputEventScreenDrag and _dragging:
		_update_drag((event as InputEventScreenDrag).position.y)


func _begin_drag(gy: float) -> void:
	_dragging = true
	_drag_start_y = gy
	_drag_last_y = gy
	_drag_vel_y = 0.0


func _update_drag(gy: float) -> void:
	var dy := maxf(gy - _drag_start_y, 0.0)
	var step := gy - _drag_last_y
	_drag_vel_y = step / maxf(get_process_delta_time(), 0.016)
	_drag_last_y = gy
	_panel.position.y = _panel_rest_y + dy


func _end_drag() -> void:
	_dragging = false
	var pulled := _panel.position.y - _panel_rest_y
	if pulled > _panel.size.y * 0.30 or _drag_vel_y > 450.0:
		close_sheet()
	else:
		var mk := get_node_or_null("/root/MotionKit")
		var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
		if rm:
			_panel.position.y = _panel_rest_y
		else:
			var tw := create_tween()
			tw.tween_property(_panel, "position:y", _panel_rest_y, 0.18).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _apply_style() -> void:
	_build_ui()
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	_panel.add_theme_stylebox_override("panel", ArkTheme._make_box(rt["surface"], rt["edge"], ArkTokens.RADIUS_LG, 2, 18, 14, 14))
	_close_btn.set_realm(realm)
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	_title_lbl.add_theme_font_override("font", f)
	_title_lbl.add_theme_font_size_override("font_size", fs)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	call_deferred("_layout_sheet")
