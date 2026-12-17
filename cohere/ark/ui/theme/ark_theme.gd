class_name ArkTheme
extends RefCounted

## Builds Godot Theme resources from ArkTokens, realm tints, and AccessibilityService
## (Easy-Read font + 100/115/130% text scale).

const THEME_RES_PATH := "res://ark/ui/theme/ark_theme.tres"


static func _make_box(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int = 2,
	pad_x: int = 14,
	pad_y: int = 10,
	shadow_size: int = 6
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow_size > 0:
		sb.shadow_color = ArkTokens.SHADOW_SOFT
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func build_theme(
	realm: String = "ocean",
	easy_read: bool = false,
	text_scale_pct: int = 100
) -> Theme:
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var surf: Color = rt["surface"]
	var raised: Color = rt["surface_raised"]
	var edge: Color = rt["edge"]
	var glow: Color = rt["glow"]
	var scale_f := float(clampi(text_scale_pct, 100, 130)) / 100.0
	var font_body := _resolve_body_font(easy_read)
	var font_bold := _resolve_body_font(easy_read, true)

	var t := Theme.new()
	t.default_font = font_body
	t.default_font_size = int(round(float(ArkTokens.FONT_BODY) * scale_f))

	# Label
	t.set_font("font", "Label", font_body)
	t.set_font_size("font_size", "Label", int(round(float(ArkTokens.FONT_BODY) * scale_f)))
	t.set_color("font_color", "Label", ArkTokens.TEXT_PRIMARY)

	# Button
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", int(round(float(ArkTokens.FONT_BODY) * scale_f)))
	t.set_color("font_color", "Button", ArkTokens.TEXT_ON_PRIMARY)
	t.set_color("font_hover_color", "Button", ArkTokens.TEXT_ON_PRIMARY)
	t.set_color("font_pressed_color", "Button", ArkTokens.TEXT_ON_PRIMARY)
	t.set_color("font_disabled_color", "Button", Color(0.84, 0.90, 0.94, 0.68))
	t.set_stylebox("normal", "Button", _make_box(ArkTokens.PRIMARY, ArkTokens.BORDER_GOLD, ArkTokens.RADIUS_MD, 2, 16, 10, 6))
	t.set_stylebox("hover", "Button", _make_box(ArkTokens.PRIMARY_TOP, ArkTokens.BORDER_GOLD, ArkTokens.RADIUS_MD, 2, 16, 10, 6))
	t.set_stylebox("pressed", "Button", _make_box(ArkTokens.PRIMARY_LIP, ArkTokens.BORDER_GOLD, ArkTokens.RADIUS_MD, 2, 16, 10, 2))
	t.set_stylebox("disabled", "Button", _make_box(Color(0.20, 0.28, 0.34, 0.85), Color(0.45, 0.54, 0.60, 0.65), ArkTokens.RADIUS_MD, 1, 16, 10, 0))
	t.set_stylebox("focus", "Button", _make_box(Color(0, 0, 0, 0), glow, ArkTokens.RADIUS_MD, 3, 16, 10, 0))

	# Panel & PanelContainer
	var panel_sb := _make_box(Color(surf.r, surf.g, surf.b, 0.92), edge, ArkTokens.RADIUS_MD, 2, 14, 14, 8)
	t.set_stylebox("panel", "Panel", panel_sb)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# ScrollContainer
	var empty_sb := StyleBoxEmpty.new()
	t.set_stylebox("panel", "ScrollContainer", empty_sb)

	# TabBar & TabContainer
	t.set_font("font", "TabBar", font_bold)
	t.set_font_size("font_size", "TabBar", int(round(float(ArkTokens.FONT_CAPTION) * scale_f)))
	t.set_color("font_selected_color", "TabBar", ArkTokens.ACCENT_GOLD)
	t.set_color("font_unselected_color", "TabBar", ArkTokens.TEXT_MUTED)
	t.set_stylebox("tab_selected", "TabBar", _make_box(raised, ArkTokens.ACCENT_GOLD, ArkTokens.RADIUS_SM, 2, 14, 8, 2))
	t.set_stylebox("tab_unselected", "TabBar", _make_box(surf, Color(edge.r, edge.g, edge.b, 0.35), ArkTokens.RADIUS_SM, 1, 14, 8, 0))
	t.set_stylebox("panel", "TabContainer", panel_sb)

	# LineEdit (Journal search)
	t.set_font("font", "LineEdit", font_body)
	t.set_font_size("font_size", "LineEdit", int(round(float(ArkTokens.FONT_BODY) * scale_f)))
	t.set_color("font_color", "LineEdit", ArkTokens.TEXT_PRIMARY)
	t.set_stylebox("normal", "LineEdit", _make_box(surf.darkened(0.18), edge, ArkTokens.RADIUS_SM, 2, 14, 10, 0))
	t.set_stylebox("focus", "LineEdit", _make_box(surf.darkened(0.12), ArkTokens.ACCENT_GOLD, ArkTokens.RADIUS_SM, 2, 14, 10, 2))

	# ProgressBar
	t.set_stylebox("background", "ProgressBar", _make_box(surf.darkened(0.28), Color(edge.r, edge.g, edge.b, 0.50), ArkTokens.RADIUS_SM, 1, 2, 2, 0))
	t.set_stylebox("fill", "ProgressBar", _make_box(glow, Color.WHITE, ArkTokens.RADIUS_SM, 1, 2, 2, 0))

	# CheckButton & HSlider
	t.set_font("font", "CheckButton", font_body)
	t.set_font_size("font_size", "CheckButton", int(round(float(ArkTokens.FONT_BODY) * scale_f)))
	t.set_color("font_color", "CheckButton", ArkTokens.TEXT_PRIMARY)
	t.set_stylebox("slider", "HSlider", _make_box(surf.darkened(0.25), edge, 6, 1, 4, 4, 0))
	t.set_stylebox("grabber_area", "HSlider", _make_box(glow, glow, 6, 0, 4, 4, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _make_box(ArkTokens.ACCENT_GOLD, ArkTokens.ACCENT_GOLD, 6, 0, 4, 4, 0))

	return t


static func _resolve_body_font(easy_read: bool, bold: bool = false) -> Font:
	var path := ""
	if easy_read:
		path = AccessibilityServicePath(bold)
	if path != "" and ResourceLoader.exists(path):
		var f := load(path) as Font
		if f != null:
			return f
	if ResourceLoader.exists("res://assets/fonts/Fredoka.ttf"):
		var f2 := load("res://assets/fonts/Fredoka.ttf") as Font
		if f2 != null:
			return f2
	return ThemeDB.fallback_font


static func AccessibilityServicePath(bold: bool) -> String:
	return "res://ark/fonts/AtkinsonHyperlegible-Bold.ttf" if bold else "res://ark/fonts/AtkinsonHyperlegible-Regular.ttf"


static func get_service(node: Node, service_name: String) -> Node:
	if node != null and node.is_inside_tree():
		return node.get_node_or_null("/root/" + service_name)
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("/root/" + service_name)
	return null


static func get_active_theme(tree: SceneTree, realm: String = "ocean") -> Theme:
	var easy := false
	var sc := 100
	if tree != null:
		var acc := tree.root.get_node_or_null("/root/AccessibilityService")
		if acc != null:
			easy = bool(acc.get("easy_read"))
			sc = int(acc.get("text_scale"))
	return build_theme(realm, easy, sc)
