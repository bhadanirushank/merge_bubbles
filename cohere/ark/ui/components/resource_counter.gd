class_name ArkResourceCounter
extends PanelContainer

## Displays an icon + animated rolling count (coins, hearts, stars) and exposes
## a global fly-in target point for Treasure Tide / reward animations.

signal action_pressed

const ICON_COIN_PATH := "res://assets/textures/ui_home/ui_coin_medallion.png"
const ICON_HEART_PATH := "res://assets/textures/ui_home/ui_heart_gem.png"
const ICON_PLUS_PATH := "res://assets/textures/ui_home/ui_plus_gem.png"

@export var icon_path: String = ICON_COIN_PATH
@export var realm: String = "ocean"
@export var show_plus_button: bool = false

var _value: int = 0
var _hbox: HBoxContainer
var _icon: TextureRect
var _value_lbl: Label
var _plus_btn: Button
var _acc_connected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(110, 44)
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
	if _hbox != null:
		return
	_hbox = HBoxContainer.new()
	_hbox.add_theme_constant_override("separation", 6)
	_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_hbox)

	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(24, 24)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hbox.add_child(_icon)

	_value_lbl = Label.new()
	_value_lbl.text = "0"
	_value_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hbox.add_child(_value_lbl)

	_plus_btn = Button.new()
	_plus_btn.text = "+"
	_plus_btn.custom_minimum_size = Vector2(44, 44)
	_plus_btn.visible = show_plus_button
	_plus_btn.focus_mode = Control.FOCUS_ALL
	_plus_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_plus_btn.pressed.connect(func() -> void: action_pressed.emit())
	_hbox.add_child(_plus_btn)


func set_icon_path(path: String) -> void:
	icon_path = path
	_build_ui()
	if ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path) as Texture2D


func set_value(next_val: int, animate: bool = true) -> void:
	_build_ui()
	var prev := _value
	_value = next_val
	var mk := ArkTheme.get_service(self, "MotionKit")
	if animate and prev != next_val and mk != null:
		mk.call("count_roll", prev, next_val, func(v: int) -> void:
			if is_instance_valid(_value_lbl):
				_value_lbl.text = str(v)
		, 0.36, self)
		if next_val > prev:
			mk.call("pulse", self, 1.08, 0.22)
	else:
		_value_lbl.text = str(_value)


func get_fly_target_global_pos() -> Vector2:
	_build_ui()
	return _icon.get_global_rect().get_center()


func _apply_style() -> void:
	_build_ui()
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	add_theme_stylebox_override("panel", ArkTheme._make_box(rt["surface"], rt["edge"], 22, 2, 12, 4, 4))
	if ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path) as Texture2D
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	_value_lbl.add_theme_font_override("font", f)
	_value_lbl.add_theme_font_size_override("font_size", fs)
	_value_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_plus_btn.visible = show_plus_button
	_plus_btn.add_theme_font_override("font", f)
	_plus_btn.add_theme_font_size_override("font_size", fs)
	_plus_btn.add_theme_color_override("font_color", ArkTokens.TEXT_ON_PRIMARY)
	_plus_btn.add_theme_stylebox_override("normal", ArkTheme._make_box(ArkTokens.PRIMARY, ArkTokens.BORDER_GOLD, 22, 2, 8, 6, 2))
	_plus_btn.add_theme_stylebox_override("hover", ArkTheme._make_box(ArkTokens.PRIMARY_TOP, ArkTokens.BORDER_GOLD, 22, 2, 8, 6, 2))
	_plus_btn.add_theme_stylebox_override("pressed", ArkTheme._make_box(ArkTokens.PRIMARY_LIP, ArkTokens.BORDER_GOLD, 22, 2, 8, 6, 0))
	var min_w := 96.0 + (48.0 if show_plus_button else 0.0)
	if f != null:
		var sz := f.get_string_size("88888", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		min_w = maxf(min_w, sz.x + 56.0 + (48.0 if show_plus_button else 0.0))
	custom_minimum_size = Vector2(min_w, maxf(44.0, float(fs) + 22.0))
