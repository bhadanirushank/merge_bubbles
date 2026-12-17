class_name ArkProgressRing
extends Control

## Radial circular progress ring with realm accent stroke and centered value label.

@export_range(0.0, 1.0) var progress: float = 0.65
@export var realm: String = "ocean"
@export var ring_size: float = 64.0
@export var thickness: float = 6.0

var _label: Label
var _acc_connected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(ring_size, ring_size)
	_ensure_label()
	_connect_acc()
	_update_label()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := ArkTheme.get_service(self, "AccessibilityService")
		if acc != null and acc.changed.is_connected(_update_label):
			acc.changed.disconnect(_update_label)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_update_label)
		_acc_connected = true


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func set_progress(value_01: float, label_text: String = "") -> void:
	progress = clampf(value_01, 0.0, 1.0)
	_ensure_label()
	_label.text = label_text if label_text != "" else "%d%%" % int(round(progress * 100.0))
	_update_label()
	queue_redraw()


func set_realm(next_realm: String) -> void:
	realm = next_realm
	queue_redraw()


func _update_label() -> void:
	_ensure_label()
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var fs: int = int(acc.call("scaled_font_size", 13)) if acc != null else 13
	var f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	_label.add_theme_font_override("font", f)
	_label.add_theme_font_size_override("font_size", fs)
	_label.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _label.text == "":
		_label.text = "%d%%" % int(round(progress * 100.0))
	var min_dim := maxf(ring_size, float(fs) * 3.4)
	custom_minimum_size = Vector2(min_dim, min_dim)


func _draw() -> void:
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var center := size * 0.5
	var rad := minf(size.x, size.y) * 0.5 - thickness * 0.8 - 2.0
	if rad <= 4.0:
		return
	var track_col: Color = rt["surface_raised"]
	var fill_col: Color = rt["glow"]
	draw_arc(center, rad, 0.0, TAU, 48, Color(track_col.r, track_col.g, track_col.b, 0.85), thickness, true)
	if progress > 0.005:
		var start_a := -PI * 0.5
		var end_a := start_a + TAU * progress
		draw_arc(center, rad, start_a, end_a, 48, fill_col, thickness, true)
