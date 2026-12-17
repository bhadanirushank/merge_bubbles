class_name ArkChip
extends Button

## Compact pill/chip selector with selected state, realm tint, and >= 44pt height.

@export var realm: String = "ocean"
@export var selected: bool = false
@export var base_font_size: int = 14

var _acc_connected: bool = false
var _base_min_size: Vector2 = Vector2(72, 44)


func _ready() -> void:
	_base_min_size = custom_minimum_size
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)
	_connect_acc()
	_apply_style()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_style):
			acc.changed.disconnect(_apply_style)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_style)
		_acc_connected = true


func set_selected(is_sel: bool) -> void:
	selected = is_sel
	_apply_style()


func set_realm(next_realm: String) -> void:
	realm = next_realm
	_apply_style()


func _on_pressed() -> void:
	var hap := get_node_or_null("/root/HapticsService")
	if hap != null:
		hap.call("light")


func _apply_style() -> void:
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var acc := get_node_or_null("/root/AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", base_font_size)) if acc != null else base_font_size
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	add_theme_font_override("font", f)
	add_theme_font_size_override("font_size", fs)

	var bg: Color = rt["base"] if selected else rt["surface"]
	var border: Color = ArkTokens.ACCENT_GOLD if selected else rt["edge"]
	add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	add_theme_color_override("font_hover_color", ArkTokens.TEXT_PRIMARY)
	add_theme_color_override("font_pressed_color", ArkTokens.TEXT_PRIMARY)
	add_theme_stylebox_override("normal", ArkTheme._make_box(bg, border, 22, 2, 16, 8, 2))
	add_theme_stylebox_override("hover", ArkTheme._make_box(bg.lightened(0.08), border, 22, 2, 16, 8, 2))
	add_theme_stylebox_override("pressed", ArkTheme._make_box(bg.darkened(0.10), border, 22, 2, 16, 8, 0))

	var min_w := maxf(_base_min_size.x, 44.0)
	var min_h := maxf(_base_min_size.y, float(ArkTokens.MIN_TOUCH_PT))
	if text.strip_edges() != "" and f != null:
		var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		min_w = maxf(min_w, ceilf(sz.x) + 38.0)
		min_h = maxf(min_h, ceilf(sz.y) + 18.0)
	custom_minimum_size = Vector2(min_w, min_h)
