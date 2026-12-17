extends Control

## Beat 1 Storm Moment (spec §5.3): Illustrated Ocean storm with drifting bubbles,
## trapped Pip baby octopus inside a glass bubble, Copy Deck headline, and a
## Skip button that reveals cleanly after 1.5s.

signal begin_rescue_requested
signal skip_requested

const SKIP_REVEAL_SEC := 1.5

var _backdrop: ArkRealmBackdrop
var _storm_wave: Control
var _bubble_layer: Control
var _safe_area: ArkSafeAreaContainer
var _title_lbl: Label
var _sub_lbl: Label
var _bubble_frame: PanelContainer
var _mascot: MascotDisplay
var _begin_btn: ArkButton
var _skip_btn: ArkButton

var _elapsed: float = 0.0
var _skip_shown: bool = false
var _launched: bool = false
var _bubbles: Array[Dictionary] = []
var _acc_connected: bool = false


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_connect_acc()
	_apply_style()


func _exit_tree() -> void:
	_kill_motion()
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


func _build_ui() -> void:
	if _backdrop != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "StormBackdrop"
	add_child(_backdrop)
	_backdrop.set_realm("ocean")

	_storm_wave = Control.new()
	_storm_wave.name = "StormWaves"
	_storm_wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_storm_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_storm_wave.draw.connect(_on_draw_storm)
	add_child(_storm_wave)

	_bubble_layer = Control.new()
	_bubble_layer.name = "StormBubbles"
	_bubble_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble_layer)

	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if not rm:
		for i in 10:
			var orb := Panel.new()
			var sz := 12.0 + float(i % 4) * 6.0
			orb.custom_minimum_size = Vector2(sz, sz)
			orb.size = Vector2(sz, sz)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.55, 0.94, 0.92, 0.16)
			sb.border_color = Color(0.84, 0.99, 0.98, 0.34)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(int(sz))
			orb.add_theme_stylebox_override("panel", sb)
			orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_bubble_layer.add_child(orb)
			_bubbles.append({
				"node": orb,
				"x_frac": 0.08 + float(i) * 0.09,
				"y_base": 0.28 + float(i % 4) * 0.17,
				"speed": 20.0 + float(i % 3) * 10.0,
				"phase": float(i) * 0.85,
			})

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "StormSafeArea"
	_safe_area.extra_padding = ArkTokens.SPACE_LG
	add_child(_safe_area)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_safe_area.add_child(root_vbox)

	# Top bar with Skip button (hidden until 1.5s)
	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.custom_minimum_size = Vector2(0, 44)
	root_vbox.add_child(top_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	_skip_btn = ArkButton.new()
	_skip_btn.name = "SkipButton"
	_skip_btn.variant = "ghost"
	_skip_btn.text = tr("Skip")
	_skip_btn.custom_minimum_size = Vector2(96, 44)
	_skip_btn.visible = false
	_skip_btn.disabled = true
	_skip_btn.modulate.a = 0.0
	_skip_btn.pressed.connect(_on_skip_pressed)
	top_bar.add_child(_skip_btn)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", ArkTokens.SPACE_LG)
	root_vbox.add_child(content)

	_title_lbl = Label.new()
	_title_lbl.name = "StormHeadline"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_title_lbl)

	# Pip floating inside translucent Ocean storm bubble
	var stage_center := CenterContainer.new()
	stage_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_center.custom_minimum_size = Vector2(220, 220)
	content.add_child(stage_center)

	_bubble_frame = PanelContainer.new()
	_bubble_frame.name = "StormPipBubble"
	_bubble_frame.custom_minimum_size = Vector2(210, 210)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.18, 0.72, 0.78, 0.24)
	b_sb.border_color = Color(0.76, 0.98, 0.98, 0.78)
	b_sb.set_border_width_all(3)
	b_sb.set_corner_radius_all(105)
	b_sb.content_margin_left = 18
	b_sb.content_margin_right = 18
	b_sb.content_margin_top = 18
	b_sb.content_margin_bottom = 18
	b_sb.shadow_color = Color(0.20, 0.85, 0.92, 0.30)
	b_sb.shadow_size = 16
	_bubble_frame.add_theme_stylebox_override("panel", b_sb)
	stage_center.add_child(_bubble_frame)

	var m_center := CenterContainer.new()
	_bubble_frame.add_child(m_center)

	_mascot = MascotDisplay.new()
	_mascot.name = "StormPipMascot"
	_mascot.configure(OnboardingService.PIP_MASCOT_ID, "sad", Vector2(156, 156), false)
	m_center.add_child(_mascot)

	var copy_panel := ArkPanel.new()
	copy_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(copy_panel)

	_sub_lbl = Label.new()
	_sub_lbl.name = "StormSubline"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy_panel.add_child(_sub_lbl)

	_begin_btn = ArkButton.new()
	_begin_btn.name = "BeginRescueButton"
	_begin_btn.variant = "primary"
	_begin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_begin_btn.base_font_size = 18
	_begin_btn.pressed.connect(_on_begin_pressed)
	root_vbox.add_child(_begin_btn)


func _apply_style() -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var title_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	if _title_lbl != null:
		_title_lbl.text = tr("A storm scattered the little ones.")
		_title_lbl.add_theme_font_override("font", disp_f)
		_title_lbl.add_theme_font_size_override("font_size", title_sz)
		_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	if _sub_lbl != null:
		_sub_lbl.text = tr("Help Pip reach the Ark.")
		_sub_lbl.add_theme_font_override("font", body_f)
		_sub_lbl.add_theme_font_size_override("font_size", body_sz)
		_sub_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _begin_btn != null:
		_begin_btn.text = tr("Begin Rescue")
	if _skip_btn != null:
		_skip_btn.text = tr("Skip")


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)


func reveal_skip_for_capture() -> void:
	_skip_shown = true
	if _skip_btn != null:
		_skip_btn.visible = true
		_skip_btn.disabled = false
		_skip_btn.modulate.a = 1.0


func on_enter(_params: Dictionary) -> void:
	OnboardingService.register_translations()
	_elapsed = 0.0
	_skip_shown = false
	_launched = false
	if _skip_btn != null:
		_skip_btn.visible = false
		_skip_btn.disabled = true
		_skip_btn.modulate.a = 0.0
	_apply_style()
	set_process(true)
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _bubble_frame != null:
		mk.call("bob_loop", _bubble_frame, 8.0, 2.2, "ocean")


func on_exit() -> void:
	set_process(false)
	_kill_motion()


func on_resume() -> void:
	_apply_style()


func _kill_motion() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _bubble_frame != null:
		mk.call("kill_node_tweens", _bubble_frame)
	if mk != null and _skip_btn != null:
		mk.call("kill_node_tweens", _skip_btn)


func _on_draw_storm() -> void:
	var vis := size
	if vis.x <= 1.0 or vis.y <= 1.0:
		return
	var steps := 20
	for layer_i in 2:
		var base_y := vis.y * (0.76 + float(layer_i) * 0.08)
		var amp := 14.0 - float(layer_i) * 4.0
		var speed := 2.4 + float(layer_i) * 1.1
		var pts := PackedVector2Array()
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var y := base_y + sin(t * TAU * 2.0 + _elapsed * speed + float(layer_i)) * amp
			pts.append(Vector2(t * vis.x, y))
		pts.append(Vector2(vis.x, vis.y))
		pts.append(Vector2(0.0, vis.y))
		var col := Color(0.06, 0.34, 0.48, 0.38 if layer_i == 0 else 0.55)
		_storm_wave.draw_colored_polygon(pts, col)
		for i in range(steps):
			_storm_wave.draw_line(pts[i], pts[i + 1], Color(0.72, 0.96, 0.98, 0.35), 2.0)


func _process(delta: float) -> void:
	var step := maxf(delta, 1.0 / 60.0) if DisplayServer.get_name() == "headless" else delta
	_elapsed += step

	var vis := size if size.x > 1.0 else get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(390, 844)
	for b in _bubbles:
		var orb: Control = b["node"]
		var x := float(b["x_frac"]) * vis.x + sin(_elapsed * 1.8 + float(b["phase"])) * 10.0
		var y := fposmod(float(b["y_base"]) * vis.y - _elapsed * float(b["speed"]), vis.y)
		orb.position = Vector2(x, y)

	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if not rm and _storm_wave != null:
		_storm_wave.queue_redraw()

	if not _skip_shown and _elapsed >= SKIP_REVEAL_SEC:
		_skip_shown = true
		if _skip_btn != null:
			_skip_btn.visible = true
			_skip_btn.disabled = false
			if mk != null and DisplayServer.get_name() != "headless":
				mk.call("fade_in", _skip_btn, 0.22)
			else:
				_skip_btn.modulate.a = 1.0


func _on_begin_pressed() -> void:
	if _launched:
		return
	_launched = true
	begin_rescue_requested.emit()


func _on_skip_pressed() -> void:
	if _launched:
		return
	_launched = true
	skip_requested.emit()
