extends Control

## Beat 2 Rescue Pod overlay shown on Level 1 gameplay during onboarding:
## displays Pip baby octopus portrait and remaining group count ("Free Pip · 2 left")
## without intercepting any board drag input.

var _safe_area: ArkSafeAreaContainer
var _pill: PanelContainer
var _mascot: MascotDisplay
var _label: Label
var _remaining: int = 2
var _acc_connected: bool = false


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 45
	_build_ui()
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


func _build_ui() -> void:
	if _pill != null:
		return
	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "PodSafeArea"
	_safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_area.extra_padding = ArkTokens.SPACE_SM
	add_child(_safe_area)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_area.add_child(vbox)

	# Offset dynamically beneath GameHUD top bar / TutorialBanner so they never overlap
	var top_pad := Control.new()
	top_pad.name = "PodTopSpacer"
	top_pad.custom_minimum_size = Vector2(0, 72)
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_pad)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(center)

	_pill = PanelContainer.new()
	_pill.name = "RescuePodPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_pill)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_pill.add_child(hbox)

	_mascot = MascotDisplay.new()
	_mascot.name = "RescuePodPip"
	_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mascot.configure(OnboardingService.PIP_MASCOT_ID, "idle", Vector2(40, 40), false)
	hbox.add_child(_mascot)

	_label = Label.new()
	_label.name = "RescuePodLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(_label)


func _process(_delta: float) -> void:
	if not visible:
		return
	var top_spacer := find_child("PodTopSpacer", true, false) as Control
	if top_spacer == null:
		return
	var target_h := 72.0
	var root_n := get_parent()
	if root_n != null:
		var tut_banner := root_n.find_child("TutorialBanner", true, false) as Control
		if tut_banner != null and tut_banner.visible:
			var ins := _safe_area.get_resolved_insets()
			var banner_bottom := tut_banner.get_global_rect().end.y
			if banner_bottom > 10.0:
				target_h = maxf(72.0, banner_bottom - float(ins.get("top", 0)) - float(ArkTokens.SPACE_SM) + 6.0)
	if absf(top_spacer.custom_minimum_size.y - target_h) > 1.0:
		top_spacer.custom_minimum_size.y = target_h


func set_remaining(groups_left: int) -> void:
	_remaining = maxi(groups_left, 0)
	_apply_style()


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)


func _apply_style() -> void:
	if _pill == null:
		return
	var rt: Dictionary = ArkTokens.get_realm_tokens("ocean")
	_pill.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.94), ArkTokens.ACCENT_GOLD, 18, 2, 14, 6, 4))
	var acc := get_node_or_null("/root/AccessibilityService")
	var body_f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	if _label != null:
		_label.text = tr("Free Pip · %d left") % _remaining
		_label.add_theme_font_override("font", body_f)
		_label.add_theme_font_size_override("font_size", sz)
		_label.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
