class_name ArkButton
extends Button

## Tactile reusable button with 4 variants (primary, secondary, ghost, icon),
## >= 44pt touch target enforcement, MotionKit press/release, HapticsService,
## AudioFx, InputGuard 300ms repeat-tap guard, and AccessibilityService scaling.

@export_enum("primary", "secondary", "ghost", "icon") var variant: String = "primary"
@export var realm: String = "ocean"
@export var base_font_size: int = 16
@export var tap_debounce_ms: int = 300

var _is_pressing: bool = false
var _acc_connected: bool = false
var _base_min_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	_base_min_size = custom_minimum_size
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	resized.connect(_update_pivot)
	_connect_accessibility()
	_apply_appearance()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := ArkTheme.get_service(self, "AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_appearance):
			acc.changed.disconnect(_apply_appearance)
		_acc_connected = false


func _connect_accessibility() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_appearance)
		_acc_connected = true


func set_variant(next_variant: String) -> void:
	variant = next_variant
	_apply_appearance()


func set_realm(next_realm: String) -> void:
	realm = next_realm
	_apply_appearance()


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	var is_press_start := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			is_press_start = true
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			is_press_start = true

	if is_press_start:
		var ig := get_node_or_null("/root/InputGuard")
		if ig != null and not bool(ig.call("can_accept_tap", "ark_btn_%d" % get_instance_id(), tap_debounce_ms)):
			accept_event()


func _on_button_down() -> void:
	if disabled:
		return
	_is_pressing = true
	_update_pivot()
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and bool(mk.call("is_reduce_motion")):
		self_modulate = Color(0.88, 0.90, 0.94, 1.0)
	else:
		scale = Vector2(0.94, 0.94)
		self_modulate = Color(0.92, 0.92, 0.94, 1.0)
	if mk != null:
		mk.call("press", self, realm)
	var hap := get_node_or_null("/root/HapticsService")
	if hap != null:
		hap.call("light")
	var afx := get_node_or_null("/root/AudioFx")
	if afx != null:
		afx.call("play_ui", "click")


func _on_button_up() -> void:
	if not _is_pressing:
		return
	_is_pressing = false
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("release", self, realm)
	else:
		scale = Vector2.ONE
		self_modulate = Color.WHITE


func _apply_appearance() -> void:
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var font_sz: int = int(acc.call("scaled_font_size", base_font_size)) if acc != null else base_font_size
	var btn_font: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font

	add_theme_font_override("font", btn_font)
	add_theme_font_size_override("font_size", font_sz)

	var bg: Color
	var bg_hover: Color
	var bg_press: Color
	var border: Color
	var txt_col: Color = ArkTokens.TEXT_ON_PRIMARY
	var pad_x := 18
	var pad_y := 10
	var rad := ArkTokens.RADIUS_MD

	match variant:
		"secondary":
			bg = ArkTokens.SECONDARY
			bg_hover = ArkTokens.SECONDARY_TOP
			bg_press = ArkTokens.SECONDARY_LIP
			border = rt["edge"]
		"ghost":
			bg = Color(rt["surface"].r, rt["surface"].g, rt["surface"].b, 0.72)
			bg_hover = Color(rt["surface_raised"].r, rt["surface_raised"].g, rt["surface_raised"].b, 0.88)
			bg_press = Color(rt["surface"].r, rt["surface"].g, rt["surface"].b, 0.96)
			border = rt["edge"]
		"icon":
			bg = rt["surface_raised"]
			bg_hover = rt["base"]
			bg_press = rt["surface"]
			border = rt["accent"]
			pad_x = 10
			pad_y = 10
			rad = ArkTokens.RADIUS_SM
		_:
			bg = ArkTokens.PRIMARY
			bg_hover = ArkTokens.PRIMARY_TOP
			bg_press = ArkTokens.PRIMARY_LIP
			border = ArkTokens.BORDER_GOLD

	add_theme_color_override("font_color", txt_col)
	add_theme_color_override("font_hover_color", txt_col)
	add_theme_color_override("font_pressed_color", txt_col)
	add_theme_color_override("font_disabled_color", Color(0.84, 0.90, 0.94, 0.68))

	add_theme_stylebox_override("normal", ArkTheme._make_box(bg, border, rad, 2, pad_x, pad_y, 6))
	add_theme_stylebox_override("hover", ArkTheme._make_box(bg_hover, border, rad, 2, pad_x, pad_y, 6))
	add_theme_stylebox_override("pressed", ArkTheme._make_box(bg_press, border, rad, 2, pad_x, pad_y, 2))
	add_theme_stylebox_override("disabled", ArkTheme._make_box(Color(0.20, 0.28, 0.34, 0.85), Color(0.45, 0.54, 0.60, 0.65), rad, 1, pad_x, pad_y, 0))
	add_theme_stylebox_override("focus", ArkTheme._make_box(bg, rt["glow"], rad, 3, pad_x, pad_y, 4))

	var min_w := maxf(_base_min_size.x, float(ArkTokens.MIN_TOUCH_PT))
	var min_h := maxf(_base_min_size.y, float(ArkTokens.MIN_TOUCH_PT))
	if text.strip_edges() != "" and btn_font != null:
		var text_sz := btn_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
		min_w = maxf(min_w, ceilf(text_sz.x) + float(pad_x * 2 + 10))
		min_h = maxf(min_h, ceilf(text_sz.y) + float(pad_y * 2 + 4))
	custom_minimum_size = Vector2(min_w, min_h)
	_update_pivot()
