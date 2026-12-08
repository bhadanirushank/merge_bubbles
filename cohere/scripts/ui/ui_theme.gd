class_name UITheme
extends RefCounted

## Reusable Cosmic Glass & Tactile 3D Pill UI builders for Cohere.

const COL_MODAL_VIOLET := Color("#5741D9")
const COL_MODAL_BORDER := Color("#917FF7")
const COL_TRAY_DEEP := Color("#3D28A3")
const COL_PILL_HUD := Color("#5B42D8")
const COL_PILL_BORDER := Color("#8B76F7")
const COL_TRACK_DEEP := Color("#3B259E")
const COL_DOCK_VIOLET := Color("#5F44E0")
const COL_DOCK_BORDER := Color("#8E7AF8")

const COL_GREEN := Color("#2CC95A")
const COL_GREEN_LIP := Color("#1B873A")
const COL_GOLD := Color("#F5B822")
const COL_GOLD_LIP := Color("#B87D0B")
const COL_CORAL := Color("#E65345")
const COL_CORAL_LIP := Color("#9E2C22")
const COL_BLUE := Color("#3895F0")
const COL_BLUE_LIP := Color("#1E5FA8")
const COL_LAVENDER := Color("#CAC4FC")
const COL_LAVENDER_LIP := Color("#8F85D6")
const COL_INDIGO_TEXT := Color("#281B6B")
const COL_OFFWHITE := Color("#F5F7FF")
const COL_MUTED := Color("#BAC3EB")

static var _font_cache: Dictionary = {}


static func get_rounded_font(weight: int = 700) -> Font:
	if _font_cache.has(weight):
		return _font_cache[weight]
	var base: Font = load("res://assets/fonts/Fredoka.ttf") as Font
	if base == null:
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	# 2003265652 = 'wght' (300..700), 2003072104 = 'wdth' (75..125)
	fv.variation_opentype = {2003265652: clampi(weight, 300, 700), 2003072104: 100}
	if weight >= 650:
		fv.variation_embolden = 0.08
	_font_cache[weight] = fv
	return fv


static func make_panel_style(
	bg: Color,
	border: Color = Color(1, 1, 1, 0.2),
	radius: int = 24,
	border_width: int = 2,
	shadow_size: int = 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	if shadow_size > 0:
		sb.shadow_color = Color(0.02, 0.03, 0.08, 0.45)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_tactile_style(base: Color, lip: Color, radius: int = 24, hover_boost: float = 0.08) -> Dictionary:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base
	normal.border_color = lip
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 6
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 10
	normal.shadow_color = Color(0.02, 0.02, 0.08, 0.35)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 3)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = base.lightened(hover_boost)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = base.darkened(0.10)
	pressed.border_width_bottom = 2
	pressed.border_width_top = 4
	pressed.content_margin_top = 10
	pressed.content_margin_bottom = 8

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.32, 0.30, 0.45, 0.7)
	disabled.border_color = Color(0.22, 0.20, 0.35, 0.7)

	return {"normal": normal, "hover": hover, "pressed": pressed, "disabled": disabled}


static func style_button(btn: Button, variant: String = "green", radius: int = 22, font_size: int = 20) -> void:
	var base := COL_GREEN
	var lip := COL_GREEN_LIP
	var txt_col := Color.WHITE
	match variant:
		"gold":
			base = COL_GOLD
			lip = COL_GOLD_LIP
			txt_col = Color("#3A2000")
		"coral":
			base = COL_CORAL
			lip = COL_CORAL_LIP
		"blue":
			base = COL_BLUE
			lip = COL_BLUE_LIP
		"lavender":
			base = COL_LAVENDER
			lip = COL_LAVENDER_LIP
			txt_col = COL_INDIGO_TEXT
		"violet":
			base = Color("#654EE8")
			lip = Color("#3D2B9E")
		"pill":
			base = COL_PILL_HUD
			lip = Color("#3A239E")
		"light_circle":
			base = Color("#EFEAFF")
			lip = Color("#B5ACEB")
			txt_col = COL_INDIGO_TEXT
		"squircle_unlocked":
			base = Color("#EFEAFF")
			lip = Color("#ABA0E8")
			txt_col = COL_INDIGO_TEXT
		"squircle_locked":
			base = Color("#4B33B8")
			lip = Color("#34208F")
			txt_col = COL_LAVENDER
		_:
			pass

	var styles: Dictionary = make_tactile_style(base, lip, radius)
	var focus_st := StyleBoxFlat.new()
	focus_st.draw_center = false
	focus_st.border_color = Color(1.0, 1.0, 1.0, 0.45)
	focus_st.set_border_width_all(2)
	focus_st.set_corner_radius_all(radius)
	btn.add_theme_stylebox_override("normal", styles["normal"])
	btn.add_theme_stylebox_override("hover", styles["hover"])
	btn.add_theme_stylebox_override("pressed", styles["pressed"])
	btn.add_theme_stylebox_override("disabled", styles["disabled"])
	btn.add_theme_stylebox_override("focus", focus_st)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_focus_color", txt_col)
	btn.add_theme_color_override("font_hover_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.78, 0.90, 0.6))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_font_override("font", get_rounded_font(700))
	if txt_col == Color.WHITE:
		btn.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.16, 0.65))
		btn.add_theme_constant_override("outline_size", 3)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	attach_press_bounce(btn)


static func make_button(text: String, variant: String = "green", min_size: Vector2 = Vector2(180, 56), font_size: int = 20, radius: int = 22) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	style_button(btn, variant, radius, font_size)
	return btn


static func make_label(text: String, font_size: int = 18, color: Color = COL_OFFWHITE, outline_size: int = 2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, weight: int = 700) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", get_rounded_font(weight))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.75))
		lbl.add_theme_constant_override("outline_size", outline_size)
	return lbl


static func make_icon(path: String, size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	if ResourceLoader.exists(path):
		tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func attach_press_bounce(btn: BaseButton) -> void:
	if btn.has_meta(&"ui_bounce_wired"):
		return
	btn.set_meta(&"ui_bounce_wired", true)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.button_down.connect(func() -> void:
		var am := btn.get_node_or_null("/root/AudioManager")
		if btn.disabled:
			if am != null and not bool(btn.get_meta(&"suppress_disabled_click", false)):
				am.call("play_ui", "ui_disabled")
			return
		if am != null and not bool(btn.get_meta(&"suppress_default_click", false)):
			var override_key: String = str(btn.get_meta(&"ui_sound_override", "click"))
			am.call("play_ui", override_key)
		var hm := btn.get_node_or_null("/root/HapticManager")
		if hm != null:
			hm.call("pulse_ui")
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if btn.scale != Vector2.ONE:
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
	)


static func animate_modal_in(overlay: Control, card: Control) -> void:
	overlay.modulate.a = 0.0
	card.modulate.a = 0.0
	card.scale = Vector2(0.84, 0.84)
	card.pivot_offset = card.custom_minimum_size * 0.5
	if card.size.x > 0.0:
		card.pivot_offset = card.size * 0.5
	var tw := overlay.create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "scale", Vector2.ONE, AnimationConfig.MODAL_OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func animate_modal_out(overlay: Control, card: Control, on_done: Callable) -> void:
	card.pivot_offset = card.size * 0.5
	var tw := overlay.create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 0.0, AnimationConfig.MODAL_CLOSE_TIME)
	tw.tween_property(card, "scale", Vector2(0.88, 0.88), AnimationConfig.MODAL_CLOSE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(on_done)


static func format_mmss(total_seconds: int) -> String:
	var s: int = maxi(total_seconds, 0)
	var mins: int = s / 60
	var secs: int = s % 60
	return "%02d:%02d" % [mins, secs]


static func get_safe_margins(viewport: Viewport) -> Dictionary:
	var top := 10.0
	var bottom := 10.0
	if viewport == null:
		return {"top": top, "bottom": bottom}
	var os_name := OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		var safe := DisplayServer.get_display_safe_area()
		var screen_size := DisplayServer.screen_get_size()
		var vis := viewport.get_visible_rect().size
		if screen_size.y > 0 and vis.y > 0.0:
			var scale_y := vis.y / float(screen_size.y)
			top = maxf(top, float(safe.position.y) * scale_y + 4.0)
			var bot_px := maxi(screen_size.y - (safe.position.y + safe.size.y), 0)
			bottom = maxf(bottom, float(bot_px) * scale_y + 6.0)
	return {"top": top, "bottom": bottom}
