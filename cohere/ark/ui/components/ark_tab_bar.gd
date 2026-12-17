class_name ArkTabBar
extends PanelContainer

## 4-tab bottom navigation bar (Ark, Voyage, Daily, Journal) with animated
## sliding indicator, tab badges, and >= 44pt touch targets.

signal tab_selected(index: int)

const DEFAULT_TABS := ["Ark", "Voyage", "Daily", "Journal"]

@export var realm: String = "ocean"
@export var active_index: int = 0

var _root_vbox: VBoxContainer
var _indicator_track: Control
var _indicator_pill: ColorRect
var _row: HBoxContainer
var _buttons: Array[Button] = []
var _badges: Array[Control] = []
var _tab_names: PackedStringArray = PackedStringArray(DEFAULT_TABS)
var _acc_connected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(280, 58)
	_build_ui()
	_connect_acc()
	_apply_style()
	call_deferred("_snap_indicator", active_index, false)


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
	if _root_vbox != null:
		return
	_root_vbox = VBoxContainer.new()
	_root_vbox.add_theme_constant_override("separation", 4)
	add_child(_root_vbox)

	_indicator_track = Control.new()
	_indicator_track.custom_minimum_size = Vector2(0, 4)
	_indicator_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vbox.add_child(_indicator_track)

	_indicator_pill = ColorRect.new()
	_indicator_pill.size = Vector2(48, 4)
	_indicator_pill.color = ArkTokens.ACCENT_GOLD
	_indicator_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indicator_track.add_child(_indicator_pill)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 4)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_root_vbox.add_child(_row)

	_rebuild_tabs()
	resized.connect(func() -> void: _snap_indicator(active_index, false))


func _rebuild_tabs() -> void:
	for ch in _row.get_children():
		ch.queue_free()
	_buttons.clear()
	_badges.clear()
	for i in _tab_names.size():
		var holder := Control.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.custom_minimum_size = Vector2(56, 46)
		_row.add_child(holder)

		var btn := Button.new()
		btn.text = _tab_names[i]
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.custom_minimum_size = Vector2(44, 46)
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx := i
		btn.pressed.connect(func() -> void: select_tab(idx, true))
		holder.add_child(btn)
		_buttons.append(btn)

		var dot := ColorRect.new()
		dot.color = Color("#FF7582")
		dot.size = Vector2(10, 10)
		dot.anchor_left = 1.0
		dot.anchor_right = 1.0
		dot.offset_left = -14.0
		dot.offset_right = -4.0
		dot.offset_top = 4.0
		dot.offset_bottom = 14.0
		dot.visible = false
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(dot)
		_badges.append(dot)


func set_tabs(names: PackedStringArray) -> void:
	_tab_names = names
	if _row != null:
		_rebuild_tabs()
		_apply_style()


func set_badge(index: int, show_badge: bool) -> void:
	if index >= 0 and index < _badges.size():
		_badges[index].visible = show_badge


func set_realm(next_realm: String) -> void:
	realm = next_realm
	_apply_style()


func select_tab(index: int, emit_sig: bool = true) -> void:
	if index < 0 or index >= _buttons.size():
		return
	active_index = index
	_apply_style()
	_snap_indicator(index, true)
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("pulse", _buttons[index], 1.12, 0.18)
	var hap := get_node_or_null("/root/HapticsService")
	if hap != null:
		hap.call("light")
	if emit_sig:
		tab_selected.emit(index)


func _snap_indicator(index: int, animate: bool) -> void:
	if index < 0 or index >= _buttons.size() or _indicator_track == null:
		return
	var btn := _buttons[index]
	var track_w := maxf(_indicator_track.size.x, float(_buttons.size()) * 64.0)
	var tab_w := track_w / float(maxi(_buttons.size(), 1))
	var target_w := maxf(tab_w * 0.60, 28.0)
	var target_x := float(index) * tab_w + (tab_w - target_w) * 0.5
	if btn.size.x > 0.0:
		target_w = maxf(btn.size.x * 0.60, 28.0)
		target_x = btn.get_parent().position.x + (btn.size.x - target_w) * 0.5
	_indicator_pill.size.x = target_w
	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if animate and not rm:
		var tw := create_tween()
		tw.tween_property(_indicator_pill, "position:x", target_x, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	else:
		_indicator_pill.position.x = target_x


func _apply_style() -> void:
	_build_ui()
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	add_theme_stylebox_override("panel", ArkTheme._make_box(rt["surface"], rt["edge"], ArkTokens.RADIUS_MD, 2, 8, 6, 8))
	_indicator_pill.color = rt["accent"]

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", 12)) if acc != null else 12
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font

	for i in _buttons.size():
		var btn := _buttons[i]
		var is_sel := (i == active_index)
		btn.add_theme_font_override("font", f)
		btn.add_theme_font_size_override("font_size", fs)
		var fg: Color = rt["accent"] if is_sel else ArkTokens.TEXT_MUTED
		btn.add_theme_color_override("font_color", fg)
		btn.add_theme_color_override("font_hover_color", ArkTokens.TEXT_PRIMARY)
		btn.add_theme_color_override("font_pressed_color", ArkTokens.TEXT_PRIMARY)
		var bg: Color = rt["surface_raised"] if is_sel else Color(0, 0, 0, 0)
		var bd: Color = rt["edge"] if is_sel else Color(0, 0, 0, 0)
		btn.add_theme_stylebox_override("normal", ArkTheme._make_box(bg, bd, ArkTokens.RADIUS_SM, 1 if is_sel else 0, 4, 6, 0))
		btn.add_theme_stylebox_override("hover", ArkTheme._make_box(rt["surface_raised"], bd, ArkTokens.RADIUS_SM, 1, 4, 6, 0))
		btn.add_theme_stylebox_override("pressed", ArkTheme._make_box(rt["base"], bd, ArkTokens.RADIUS_SM, 1, 4, 6, 0))
