class_name ArkCardTile
extends PanelContainer

## Interactive card tile with title, subtitle, optional icon, press lift,
## and wrapped autowrap typography safe at 130% text scale.

signal tapped

@export var title: String = "Coral Lagoon"
@export var subtitle: String = "Levels 1–10"
@export var realm: String = "ocean"
@export var interactive: bool = true

var _hbox: HBoxContainer
var _icon: TextureRect
var _vbox: VBoxContainer
var _title_lbl: Label
var _sub_lbl: Label
var _acc_connected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(160, 72)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_PASS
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
	_hbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	add_child(_hbox)

	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(44, 44)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.visible = false
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hbox.add_child(_icon)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 4)
	_hbox.add_child(_vbox)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_sub_lbl)


func configure(next_title: String, next_sub: String, next_realm: String = "ocean", icon_path: String = "") -> void:
	title = next_title
	subtitle = next_sub
	realm = next_realm
	_build_ui()
	if icon_path != "" and ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path) as Texture2D
		_icon.visible = true
	else:
		_icon.visible = false
	_apply_style()


func _apply_style() -> void:
	_build_ui()
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	add_theme_stylebox_override("panel", ArkTheme._make_box(rt["surface_raised"], rt["edge"], ArkTokens.RADIUS_MD, 2, 14, 12, 8))
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var title_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var sub_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	var f_bold: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var f_reg: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font

	_title_lbl.text = title
	_title_lbl.add_theme_font_override("font", f_bold)
	_title_lbl.add_theme_font_size_override("font_size", title_fs)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	_sub_lbl.text = subtitle
	_sub_lbl.visible = subtitle.strip_edges() != ""
	_sub_lbl.add_theme_font_override("font", f_reg)
	_sub_lbl.add_theme_font_size_override("font_size", sub_fs)
	_sub_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	var pressed_now := false
	var released_now := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			pressed_now = mb.pressed
			released_now = not mb.pressed
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pressed_now = st.pressed
		released_now = not st.pressed

	var mk := get_node_or_null("/root/MotionKit")
	if pressed_now:
		if mk != null:
			mk.call("press", self, realm)
	elif released_now:
		if mk != null:
			mk.call("release", self, realm)
		var ig := get_node_or_null("/root/InputGuard")
		if ig == null or bool(ig.call("can_accept_tap", "card_%d" % get_instance_id(), 300)):
			tapped.emit()
