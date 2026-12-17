class_name ArkToast
extends PanelContainer

## Lightweight non-blocking toast banner sliding down from top safe area
## and auto-dismissing after 2 seconds.

signal dismissed

@export var realm: String = "ocean"

var _label: Label
var _timer: SceneTreeTimer = null
var _acc_connected: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_label()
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


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_label)


func show_toast(msg: String, duration_sec: float = 2.0) -> void:
	_ensure_label()
	_label.text = msg
	visible = true
	_apply_style()
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("fade_in", self, 0.20)
	_timer = get_tree().create_timer(maxf(duration_sec, 0.2))
	_timer.timeout.connect(_on_timeout)


func _on_timeout() -> void:
	if not is_instance_valid(self) or not visible:
		return
	hide_toast()


func hide_toast() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		var tw: Tween = mk.call("fade_out", self, 0.16)
		if tw != null:
			tw.finished.connect(func() -> void:
				if is_instance_valid(self):
					visible = false
					dismissed.emit()
			)
			return
	visible = false
	dismissed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		hide_toast()


func _apply_style() -> void:
	_ensure_label()
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	add_theme_stylebox_override("panel", ArkTheme._make_box(rt["surface_raised"], ArkTokens.ACCENT_GOLD, 20, 2, 18, 10, 8))
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	_label.add_theme_font_override("font", f)
	_label.add_theme_font_size_override("font_size", fs)
	_label.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
