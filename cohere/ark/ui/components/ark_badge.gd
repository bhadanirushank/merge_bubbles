class_name ArkBadge
extends PanelContainer

## Compact badge for difficulty (Easy/Medium/Hard/Super Hard), rescue, treasure,
## or Fair Winds; displays a colorblind-friendly pattern/shape glyph when enabled.

@export_enum("difficulty", "rescue", "treasure", "wind") var kind: String = "difficulty"
@export var label_text: String = "Hard"
@export var difficulty_tier: String = "hard"

var _hbox: HBoxContainer
var _glyph_lbl: Label
var _text_lbl: Label
var _acc_connected: bool = false


func _ready() -> void:
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_ui()
	_connect_acc()
	_refresh()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(_refresh):
			acc.changed.disconnect(_refresh)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_refresh)
		_acc_connected = true


func _build_ui() -> void:
	if _hbox != null:
		return
	_hbox = HBoxContainer.new()
	_hbox.add_theme_constant_override("separation", 4)
	add_child(_hbox)

	_glyph_lbl = Label.new()
	_glyph_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hbox.add_child(_glyph_lbl)

	_text_lbl = Label.new()
	_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hbox.add_child(_text_lbl)


func configure(next_kind: String, next_text: String, tier: String = "easy") -> void:
	kind = next_kind
	label_text = next_text
	difficulty_tier = tier.to_lower()
	_build_ui()
	_refresh()


func _refresh() -> void:
	_build_ui()
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var cb: bool = bool(acc.get("colorblind_patterns")) if acc != null else false
	var fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BADGE)) if acc != null else ArkTokens.FONT_BADGE
	var font: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font

	var bg := ArkTokens.SURFACE_RAISED
	var border := ArkTokens.BORDER_SUBTLE
	var fg := ArkTokens.TEXT_PRIMARY
	var glyph := ""

	match kind:
		"rescue":
			bg = Color("#125E75")
			border = Color("#54E3DA")
			glyph = "♥" if cb else ""
		"treasure":
			bg = Color("#6B4707")
			border = ArkTokens.ACCENT_GOLD
			glyph = "◆" if cb else ""
		"wind":
			bg = Color("#11595E")
			border = Color("#86F5E8")
			glyph = "≋" if cb else ""
		_:
			match difficulty_tier:
				"super_hard":
					bg = Color("#7A162A")
					border = Color("#FF9AA8")
					glyph = "▲▲" if cb else "▲"
				"hard":
					bg = Color("#8C3409")
					border = Color("#FFBA69")
					glyph = "▲" if cb else ""
				"medium":
					bg = Color("#0D5E7A")
					border = Color("#62E3FC")
					glyph = "●" if cb else ""
				_:
					bg = Color("#0D6949")
					border = Color("#69F0B8")
					glyph = "○" if cb else ""

	var sb := ArkTheme._make_box(bg, border, 12, 1, 10, 4, 2)
	add_theme_stylebox_override("panel", sb)

	_glyph_lbl.visible = glyph != ""
	_glyph_lbl.text = glyph
	_glyph_lbl.add_theme_font_override("font", font)
	_glyph_lbl.add_theme_font_size_override("font_size", fs)
	_glyph_lbl.add_theme_color_override("font_color", fg)

	_text_lbl.text = label_text
	_text_lbl.add_theme_font_override("font", font)
	_text_lbl.add_theme_font_size_override("font_size", fs)
	_text_lbl.add_theme_color_override("font_color", fg)
