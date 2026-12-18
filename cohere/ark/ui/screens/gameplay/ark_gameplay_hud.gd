class_name ArkGameplayHUD
extends Control

## Phase 6 Word Ark Gameplay HUD (spec §5.6):
## - Top Bar: Pause (circular), Group Knots rope meter, Wind moves counter (<=5 amber, <=3 red pulse)
## - Sub-header: Rescue Pod chip + Combo slot
## - Anchored MechanicCallout / TutorialBanner + Hammer targeting bar
## - Bottom Toolbelt: curved realm-skinned dock with Kin Thread, Lantern, Compass, Mallet
##   plus Special Bubble tray slot ready for Phase 7.

signal pause_pressed
signal booster_pressed(kind: String)
signal hammer_cancel_pressed
signal special_bubble_pressed
signal name_it_choice_pressed(choice_title: String)

const BOOSTER_ORDER := ["link", "lightbulb", "compass", "hammer"]
const BOOSTER_LABELS := {
	"link": "Kin Thread",
	"lightbulb": "Lantern",
	"compass": "Compass",
	"hammer": "Mallet",
}
const BOOSTER_ICONS := {
	"link": "res://assets/textures/ui_hud/ui_booster_link.png",
	"lightbulb": "res://assets/textures/ui_hud/ui_booster_hint.png",
	"compass": "res://assets/textures/ui_hud/ui_booster_shuffle.png",
	"hammer": "res://assets/textures/ui_hud/ui_booster_hammer.png",
}
const TEX_WIND_ARROWS := "res://assets/textures/ui_hud/ui_moves_arrows.png"
const TEX_LOCK := "res://assets/textures/ui_home/ui_lock_gold.png"

var _safe_area: ArkSafeAreaContainer
var _root_vbox: VBoxContainer
var _top_bar: HBoxContainer
var _pause_btn: ArkButton
var _knots_panel: PanelContainer
var _knots_level_lbl: Label
var _knots_row: HBoxContainer
var _knot_beads: Array[Panel] = []
var _knot_ropes: Array[ColorRect] = []
var _wind_pill: PanelContainer
var _wind_lbl: Label
var _wind_cap_lbl: Label

var _sub_row: HBoxContainer
var _rescue_chip: PanelContainer
var _rescue_mascot: MascotDisplay
var _rescue_lbl: Label
var _combo_slot: PanelContainer
var _combo_lbl: Label

var _callout: MechanicCallout
var _name_it_row: HBoxContainer
var _name_it_btns: Array[ArkButton] = []
var _name_it_timer: SceneTreeTimer = null
var _name_it_token: int = 0
var _last_session_ni_token: int = 0
var _hammer_bar: PanelContainer
var _hammer_lbl: Label
var _hammer_cancel_btn: ArkButton
var _board_spacer: Control

var _toolbelt_dock: PanelContainer
var _toolbelt_row: HBoxContainer
var _booster_btns: Dictionary = {}
var _booster_name_lbls: Dictionary = {}
var _booster_count_lbls: Dictionary = {}
var _booster_locks: Dictionary = {}
var _booster_wind_badges: Dictionary = {}
var _special_slot_btn: ArkButton
var _special_icon: TextureRect
var _special_lbl: Label

var _snapshot: Dictionary = {}
var _realm: String = "ocean"
var _suppress_rescue_pod: bool = false
var _hammer_active: bool = false
var _last_groups_done: int = -1
var _last_moves_warn: int = 99
var _last_combo_mult: int = 1
var _last_special_kind: String = ""
var _combo_tick_cb: Callable = Callable()
var _wind_pulse_tween: Tween = null
var _built: bool = false
var _acc_connected: bool = false


func _ready() -> void:
	name = "ArkGameplayHUD"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_build_ui()
	_connect_acc()
	_apply_style()
	resized.connect(_on_resized)


func set_combo_tick_handler(cb: Callable) -> void:
	_combo_tick_cb = cb


func _process(_delta: float) -> void:
	if _combo_tick_cb.is_valid():
		_combo_tick_cb.call()


func _exit_tree() -> void:
	_kill_wind_pulse()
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
	if _built:
		return
	_built = true

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "GameplaySafeArea"
	_safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_area.extra_padding = ArkTokens.SPACE_SM
	add_child(_safe_area)

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "GameplayRootVBox"
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_safe_area.add_child(_root_vbox)

	# 1. Top Bar: Pause | Group Knots | Wind
	_top_bar = HBoxContainer.new()
	_top_bar.name = "GameplayTopBar"
	_top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_root_vbox.add_child(_top_bar)

	_pause_btn = ArkButton.new()
	_pause_btn.name = "GameplayPauseButton"
	_pause_btn.variant = "icon"
	_pause_btn.text = "⏸"
	_pause_btn.custom_minimum_size = Vector2(48, 48)
	_pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	_top_bar.add_child(_pause_btn)

	_knots_panel = PanelContainer.new()
	_knots_panel.name = "GroupKnotsPanel"
	_knots_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_knots_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_knots_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_knots_panel)

	var knots_col := VBoxContainer.new()
	knots_col.alignment = BoxContainer.ALIGNMENT_CENTER
	knots_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knots_col.add_theme_constant_override("separation", 4)
	_knots_panel.add_child(knots_col)

	_knots_level_lbl = Label.new()
	_knots_level_lbl.name = "GroupKnotsLabel"
	_knots_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_knots_level_lbl.text = tr("Level 1")
	_knots_level_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knots_col.add_child(_knots_level_lbl)

	_knots_row = HBoxContainer.new()
	_knots_row.name = "GroupKnotsContainer"
	_knots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_knots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knots_row.add_theme_constant_override("separation", 0)
	knots_col.add_child(_knots_row)

	_wind_pill = PanelContainer.new()
	_wind_pill.name = "WindCounterPill"
	_wind_pill.custom_minimum_size = Vector2(76, 48)
	_wind_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wind_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_wind_pill)

	var wind_hbox := HBoxContainer.new()
	wind_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	wind_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_hbox.add_theme_constant_override("separation", 5)
	_wind_pill.add_child(wind_hbox)

	var wind_icon := TextureRect.new()
	wind_icon.custom_minimum_size = Vector2(22, 22)
	wind_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wind_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wind_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_WIND_ARROWS):
		wind_icon.texture = load(TEX_WIND_ARROWS) as Texture2D
	wind_hbox.add_child(wind_icon)

	var wind_col := VBoxContainer.new()
	wind_col.alignment = BoxContainer.ALIGNMENT_CENTER
	wind_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_col.add_theme_constant_override("separation", 0)
	wind_hbox.add_child(wind_col)

	_wind_lbl = Label.new()
	_wind_lbl.name = "WindMovesLabel"
	_wind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wind_lbl.text = "20"
	_wind_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_col.add_child(_wind_lbl)

	_wind_cap_lbl = Label.new()
	_wind_cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wind_cap_lbl.text = tr("Wind")
	_wind_cap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind_col.add_child(_wind_cap_lbl)

	# 2. Sub-header: Rescue Pod chip + Combo slot
	_sub_row = HBoxContainer.new()
	_sub_row.name = "GameplaySubRow"
	_sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_root_vbox.add_child(_sub_row)

	_rescue_chip = PanelContainer.new()
	_rescue_chip.name = "RescuePodChip"
	_rescue_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_row.add_child(_rescue_chip)

	var rescue_hbox := HBoxContainer.new()
	rescue_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rescue_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rescue_hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_rescue_chip.add_child(rescue_hbox)

	_rescue_mascot = MascotDisplay.new()
	_rescue_mascot.name = "RescuePodMascot"
	_rescue_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rescue_mascot.configure(MascotCatalog.DEFAULT_MASCOT_ID, "portrait", Vector2(32, 32), false)
	rescue_hbox.add_child(_rescue_mascot)

	_rescue_lbl = Label.new()
	_rescue_lbl.name = "RescuePodLabel"
	_rescue_lbl.text = tr("Next friend in 10 levels")
	_rescue_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rescue_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rescue_hbox.add_child(_rescue_lbl)

	_combo_slot = PanelContainer.new()
	_combo_slot.name = "ComboSlot"
	_combo_slot.visible = false
	_combo_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_row.add_child(_combo_slot)

	_combo_lbl = Label.new()
	_combo_lbl.name = "ComboLabel"
	_combo_lbl.text = tr("Combo x%d") % 2
	_combo_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_slot.add_child(_combo_lbl)

	# 3. Anchored MechanicCallout (non-blocking)
	_callout = MechanicCallout.new()
	_callout.name = "MechanicCallout"
	_callout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_callout)

	# 3b. Non-blocking Name-It Bonus 3-choice chip row (Phase 8)
	_name_it_row = HBoxContainer.new()
	_name_it_row.name = "NameItRow"
	_name_it_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_name_it_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_it_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_it_row.visible = false
	_name_it_row.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_root_vbox.add_child(_name_it_row)
	for i in 3:
		var ni_btn := ArkButton.new()
		ni_btn.name = "NameItChoice_%d" % i
		ni_btn.variant = "secondary"
		ni_btn.custom_minimum_size = Vector2(96, 44)
		ni_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ni_btn.base_font_size = 13
		ni_btn.pressed.connect(func() -> void:
			var chosen := ni_btn.text
			hide_name_it_offer()
			name_it_choice_pressed.emit(chosen)
		)
		_name_it_row.add_child(ni_btn)
		_name_it_btns.append(ni_btn)

	# 4. Flexible spacer representing board zone
	_board_spacer = Control.new()
	_board_spacer.name = "BoardZoneSpacer"
	_board_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vbox.add_child(_board_spacer)

	# 5. Hammer targeting banner (hidden until hammer selected)
	_hammer_bar = PanelContainer.new()
	_hammer_bar.name = "HammerTargetingBar"
	_hammer_bar.visible = false
	_root_vbox.add_child(_hammer_bar)

	var ham_hbox := HBoxContainer.new()
	ham_hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_hammer_bar.add_child(ham_hbox)

	_hammer_lbl = Label.new()
	_hammer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hammer_lbl.text = tr("Tap a word to destroy it.")
	_hammer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ham_hbox.add_child(_hammer_lbl)

	_hammer_cancel_btn = ArkButton.new()
	_hammer_cancel_btn.name = "HammerCancelButton"
	_hammer_cancel_btn.variant = "secondary"
	_hammer_cancel_btn.text = tr("Cancel")
	_hammer_cancel_btn.custom_minimum_size = Vector2(88, 44)
	_hammer_cancel_btn.pressed.connect(func() -> void: hammer_cancel_pressed.emit())
	ham_hbox.add_child(_hammer_cancel_btn)

	# 6. Bottom Toolbelt Dock
	_toolbelt_dock = PanelContainer.new()
	_toolbelt_dock.name = "ToolbeltDock"
	_toolbelt_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_toolbelt_dock)

	_toolbelt_row = HBoxContainer.new()
	_toolbelt_row.name = "ToolbeltRow"
	_toolbelt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_toolbelt_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toolbelt_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_toolbelt_dock.add_child(_toolbelt_row)

	for kind: String in BOOSTER_ORDER:
		var slot_btn := ArkButton.new()
		slot_btn.name = "ToolbeltBtn_%s" % kind
		slot_btn.variant = "secondary"
		slot_btn.text = ""
		slot_btn.custom_minimum_size = Vector2(68, 56)
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.pressed.connect(func() -> void: booster_pressed.emit(kind))
		_toolbelt_row.add_child(slot_btn)
		_booster_btns[kind] = slot_btn

		var slot_v := VBoxContainer.new()
		slot_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_v.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_v.add_theme_constant_override("separation", 1)
		slot_btn.add_child(slot_v)

		var top_ic := HBoxContainer.new()
		top_ic.alignment = BoxContainer.ALIGNMENT_CENTER
		top_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_ic.add_theme_constant_override("separation", 3)
		slot_v.add_child(top_ic)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(24, 24)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic_p := str(BOOSTER_ICONS.get(kind, ""))
		if ic_p != "" and ResourceLoader.exists(ic_p):
			ic.texture = load(ic_p) as Texture2D
		top_ic.add_child(ic)

		var cnt_lbl := Label.new()
		cnt_lbl.name = "ToolbeltCount_%s" % kind
		cnt_lbl.text = "0"
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_ic.add_child(cnt_lbl)
		_booster_count_lbls[kind] = cnt_lbl

		var lock_ic := TextureRect.new()
		lock_ic.custom_minimum_size = Vector2(14, 14)
		lock_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_ic.visible = false
		if ResourceLoader.exists(TEX_LOCK):
			lock_ic.texture = load(TEX_LOCK) as Texture2D
		top_ic.add_child(lock_ic)
		_booster_locks[kind] = lock_ic

		var nm_lbl := Label.new()
		nm_lbl.name = "ToolbeltLabel_%s" % kind
		nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_lbl.text = tr(str(BOOSTER_LABELS.get(kind, kind.capitalize())))
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_v.add_child(nm_lbl)
		_booster_name_lbls[kind] = nm_lbl

		var wind_tag := Label.new()
		wind_tag.name = "ToolbeltWindBadge_%s" % kind
		wind_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wind_tag.text = tr("Wind")
		wind_tag.visible = false
		wind_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_ic.add_child(wind_tag)
		_booster_wind_badges[kind] = wind_tag

	# Phase 7 Special Bubble tray slot (hidden until earned)
	_special_slot_btn = ArkButton.new()
	_special_slot_btn.name = "ToolbeltSpecialSlot"
	_special_slot_btn.variant = "primary"
	_special_slot_btn.text = ""
	_special_slot_btn.custom_minimum_size = Vector2(56, 54)
	_special_slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_special_slot_btn.visible = false
	_special_slot_btn.pressed.connect(func() -> void: special_bubble_pressed.emit())
	_toolbelt_row.add_child(_special_slot_btn)

	var spec_v := VBoxContainer.new()
	spec_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spec_v.alignment = BoxContainer.ALIGNMENT_CENTER
	spec_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spec_v.add_theme_constant_override("separation", 1)
	_special_slot_btn.add_child(spec_v)

	_special_icon = TextureRect.new()
	_special_icon.custom_minimum_size = Vector2(22, 22)
	_special_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_special_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_special_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_special_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spec_v.add_child(_special_icon)

	_special_lbl = Label.new()
	_special_lbl.name = "ToolbeltSpecialLabel"
	_special_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_special_lbl.text = tr("Special")
	_special_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spec_v.add_child(_special_lbl)


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)
	_update_responsive_toolbelt()


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)
	_update_responsive_toolbelt()


func apply_safe_area(vp: Viewport = null) -> void:
	_build_ui()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 10.0 and vs.y > 10.0:
			_safe_area.set_viewport_size_override(vs)
	_safe_area.apply_safe_area()
	_update_responsive_toolbelt()


func set_suppress_rescue_pod(suppressed: bool) -> void:
	_suppress_rescue_pod = suppressed
	if _rescue_chip != null:
		_rescue_chip.visible = not suppressed


func set_booster_selected(kind: String) -> void:
	for k: String in BOOSTER_ORDER:
		var btn: ArkButton = _booster_btns.get(k) as ArkButton
		if btn != null:
			btn.variant = "primary" if k == kind else "secondary"


func set_hammer_targeting(active: bool) -> void:
	_hammer_active = active
	if _hammer_bar != null:
		_hammer_bar.visible = active


func show_mechanic_callout(kind: String) -> void:
	_build_ui()
	if _callout != null:
		_callout.show_mechanic(kind, _realm)


func set_tutorial_banner(show_banner: bool, heading: String, body: String) -> void:
	_build_ui()
	if _callout == null:
		return
	if not show_banner or (heading == "" and body == ""):
		_callout.hide_callout()
	else:
		_callout.show_custom(heading, body, "", _realm, false)


func show_name_it_offer(_real_title: String, choices: Array) -> void:
	_build_ui()
	if _name_it_row == null or choices.size() < 3:
		return
	_name_it_token += 1
	var tok := _name_it_token
	for i in 3:
		if i < _name_it_btns.size() and _name_it_btns[i] != null:
			_name_it_btns[i].set_realm(_realm)
			_name_it_btns[i].text = str(choices[i])
	_name_it_row.visible = true
	if DisplayServer.get_name() != "headless":
		var mk := ArkTheme.get_service(self, "MotionKit")
		if mk != null:
			mk.call("fade_in", _name_it_row, 0.18)
	var tree := get_tree()
	if tree != null:
		_name_it_timer = tree.create_timer(NameItSystem.DISPLAY_SECONDS)
		_name_it_timer.timeout.connect(func() -> void:
			if is_instance_valid(self) and tok == _name_it_token:
				hide_name_it_offer()
		)


func hide_name_it_offer() -> void:
	_name_it_token += 1
	_name_it_timer = null
	if _name_it_row != null:
		_name_it_row.visible = false


func set_focus_dim(_active: bool, _immediate: bool) -> void:
	pass


func get_moves_anchor() -> Vector2:
	if _wind_pill != null and is_instance_valid(_wind_pill):
		return _wind_pill.get_global_rect().get_center()
	return Vector2(460.0, 48.0)


func get_board_play_rect() -> Rect2:
	_build_ui()
	var vp_sz: Vector2 = _safe_area._viewport_override
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		var vr := get_viewport_rect().size
		vp_sz = vr if vr.x > 10.0 else Vector2(540.0, 960.0)
	var ins: Dictionary = _safe_area.get_resolved_insets()
	var left_x: float = float(ins.get("left", 0)) + 10.0
	var right_x: float = vp_sz.x - float(ins.get("right", 0)) - 10.0

	var top_y: float = float(ins.get("top", 0)) + 128.0
	if _top_bar != null and _top_bar.get_global_rect().end.y > 10.0:
		top_y = _top_bar.get_global_rect().end.y + 8.0
	if _rescue_chip != null and _rescue_chip.visible and _rescue_chip.get_global_rect().end.y > 10.0:
		top_y = maxf(top_y, _rescue_chip.get_global_rect().end.y + 8.0)

	var bot_y: float = vp_sz.y - float(ins.get("bottom", 0)) - 86.0
	if _toolbelt_dock != null and _toolbelt_dock.get_global_rect().position.y > 40.0:
		bot_y = _toolbelt_dock.get_global_rect().position.y - 8.0

	return Rect2(left_x, top_y, maxf(right_x - left_x, 260.0), maxf(bot_y - top_y, 240.0))


func apply_session_snapshot(snap: Dictionary) -> void:
	_build_ui()
	_snapshot = snap.duplicate(true)
	var next_realm := str(snap.get("realm", "ocean")).to_lower()
	var realm_changed := next_realm != _realm
	_realm = next_realm

	var lvl_num := int(snap.get("level_num", 1))
	var marker := str(snap.get("tier_marker", ""))
	var g_done := int(snap.get("groups_completed", 0))
	var g_tot := maxi(int(snap.get("groups_total", 1)), 1)
	if _knots_level_lbl != null:
		var marker_sfx := (" " + marker) if marker != "" else ""
		_knots_level_lbl.text = "%s %d%s · %d/%d" % [tr("Level"), lvl_num, marker_sfx, g_done, g_tot]

	_rebuild_knots(g_tot, g_done)

	var mvs := int(snap.get("moves", 0))
	if _wind_lbl != null:
		_wind_lbl.text = str(mvs)
	_update_wind_warning(mvs)

	if _rescue_chip != null:
		_rescue_chip.visible = not _suppress_rescue_pod
	var rescue_active := bool(snap.get("rescue_active", false))
	var mid := str(snap.get("rescue_mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	var mname := str(snap.get("rescue_mascot_name", "Pip"))
	if _rescue_mascot != null:
		_rescue_mascot.configure(mid, "portrait", Vector2(32, 32), false)
	if _rescue_lbl != null:
		if rescue_active:
			var rem := maxi(int(snap.get("rescue_remaining", 0)), 0)
			if rem > 0:
				_rescue_lbl.text = tr("Free %s · %d left") % [mname, rem]
			else:
				_rescue_lbl.text = tr("%s is safe!") % mname
		else:
			var next_in := int(snap.get("next_friend_in_levels", 0))
			if next_in > 0:
				_rescue_lbl.text = tr("Next friend in %d levels") % next_in
			else:
				_rescue_lbl.text = tr("Sailing with %s") % mname

	var combo_m := int(snap.get("combo_multiplier", 1))
	set_process(combo_m > 1 and _combo_tick_cb.is_valid())
	if _combo_slot != null:
		var was_vis := _combo_slot.visible
		_combo_slot.visible = combo_m > 1
		if _combo_lbl != null:
			_combo_lbl.text = tr("Combo x%d") % combo_m
		if combo_m > 1 and combo_m != _last_combo_mult and DisplayServer.get_name() != "headless":
			var mk_c := ArkTheme.get_service(self, "MotionKit")
			if mk_c != null:
				if not was_vis:
					mk_c.call("pop_in", _combo_slot, 0.0, _realm)
				else:
					mk_c.call("pulse", _combo_slot, 1.12, 0.20)
	_last_combo_mult = combo_m

	var spec_kind := str(snap.get("special_bubble_kind", ""))
	if _special_slot_btn != null:
		var spec_was_vis := _special_slot_btn.visible
		_special_slot_btn.visible = spec_kind != ""
		if spec_kind != "":
			var smeta := SpecialBubbleSystem.get_special_meta(spec_kind)
			if _special_lbl != null:
				_special_lbl.text = tr(str(smeta.get("title", "Special")))
			var sp_path := str(smeta.get("icon_path", ""))
			if _special_icon != null and sp_path != "" and ResourceLoader.exists(sp_path):
				_special_icon.texture = load(sp_path) as Texture2D
			if (not spec_was_vis or spec_kind != _last_special_kind) and DisplayServer.get_name() != "headless":
				var mk_s := ArkTheme.get_service(self, "MotionKit")
				if mk_s != null:
					mk_s.call("pop_in", _special_slot_btn, 0.0, _realm)
	_last_special_kind = spec_kind

	var boosters: Dictionary = snap.get("boosters", {}) if snap.get("boosters") is Dictionary else {}
	var unlocked: Dictionary = snap.get("unlocked_boosters", {}) if snap.get("unlocked_boosters") is Dictionary else {}
	var fw_pre: Dictionary = snap.get("fair_winds_pre_equipped", {}) if snap.get("fair_winds_pre_equipped") is Dictionary else {}
	var comp_free_lantern := bool(snap.get("free_lantern_available", false))
	for kind: String in BOOSTER_ORDER:
		var is_unl := bool(unlocked.get(kind, false))
		var has_wind := bool(fw_pre.get(kind, false))
		var has_comp_free := (kind == "lightbulb") and comp_free_lantern and (not has_wind)
		var has_free := has_wind or has_comp_free
		var ch := int(boosters.get(kind, 0))
		var cnt_lbl: Label = _booster_count_lbls.get(kind) as Label
		var lock_ic: TextureRect = _booster_locks.get(kind) as TextureRect
		var wind_tag: Label = _booster_wind_badges.get(kind) as Label
		var btn: ArkButton = _booster_btns.get(kind) as ArkButton
		if lock_ic != null:
			lock_ic.visible = (not is_unl) and (not has_free)
		if wind_tag != null:
			wind_tag.visible = has_free
			wind_tag.text = tr("Wind") if has_wind else (tr("Free") if has_comp_free else tr("Wind"))
		if cnt_lbl != null:
			cnt_lbl.visible = is_unl and (not has_free)
			cnt_lbl.text = str(ch) if ch > 0 else "+"
		if btn != null:
			btn.disabled = (not is_unl) and (not has_free)

	var ni_v: Variant = snap.get("name_it_offer", {})
	if ni_v is Dictionary:
		var ni_d := ni_v as Dictionary
		var ni_tok := int(ni_d.get("token", 0))
		var ni_title := str(ni_d.get("title", ""))
		var ni_choices: Variant = ni_d.get("choices", [])
		if ni_title != "" and ni_choices is Array and (ni_choices as Array).size() >= 3 and ni_tok != _last_session_ni_token:
			_last_session_ni_token = ni_tok
			show_name_it_offer(ni_title, ni_choices as Array)
		elif ni_title == "" and _name_it_row != null and _name_it_row.visible:
			hide_name_it_offer()

	_update_responsive_toolbelt()
	if realm_changed or true:
		_apply_style()


func _rebuild_knots(total: int, completed: int) -> void:
	if _knots_row == null:
		return
	var clamped_tot := clampi(total, 1, 14)
	if _knot_beads.size() != clamped_tot:
		for ch in _knots_row.get_children():
			ch.queue_free()
		_knot_beads.clear()
		_knot_ropes.clear()
		for i in clamped_tot:
			if i > 0:
				var rope := ColorRect.new()
				rope.custom_minimum_size = Vector2(10 if clamped_tot <= 8 else 6, 3)
				rope.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				rope.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_knots_row.add_child(rope)
				_knot_ropes.append(rope)
			var bead := Panel.new()
			var b_sz := 14 if clamped_tot <= 8 else 11
			bead.custom_minimum_size = Vector2(b_sz, b_sz)
			bead.pivot_offset = Vector2(b_sz * 0.5, b_sz * 0.5)
			bead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bead.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_knots_row.add_child(bead)
			_knot_beads.append(bead)

	var rt := ArkTokens.get_realm_tokens(_realm)
	var newly_tied := _last_groups_done >= 0 and completed > _last_groups_done
	_last_groups_done = completed
	var mk := ArkTheme.get_service(self, "MotionKit")
	for i in _knot_beads.size():
		var tied := i < completed
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(8)
		sb.set_border_width_all(1)
		sb.bg_color = ArkTokens.ACCENT_GOLD if tied else Color(rt["surface"], 0.72)
		sb.border_color = Color("#FFF4D4") if tied else Color(rt["rope"], 0.65)
		_knot_beads[i].add_theme_stylebox_override("panel", sb)
		if newly_tied and i == completed - 1 and mk != null and DisplayServer.get_name() != "headless":
			mk.call("pop_in", _knot_beads[i], 0.0, _realm)
	for j in _knot_ropes.size():
		var rope_lit := j < completed
		_knot_ropes[j].color = ArkTokens.ACCENT_GOLD if rope_lit else Color(rt["rope"], 0.55)


func _update_wind_warning(moves: int) -> void:
	if _wind_pill == null:
		return
	var rt := ArkTokens.get_realm_tokens(_realm)
	var bg_c: Color = Color(rt["surface"], 0.92)
	var rim_c: Color = rt["edge"]
	if moves <= 3:
		bg_c = Color("#6B1520", 0.96)
		rim_c = Color("#FF8F9E")
	elif moves <= 5:
		bg_c = Color("#663C08", 0.95)
		rim_c = Color("#FFD17A")
	_wind_pill.add_theme_stylebox_override("panel", ArkTheme._make_box(bg_c, rim_c, 18, 2, 10, 4, 4))

	if moves == 3 and _last_moves_warn > 3:
		var hap := ArkTheme.get_service(self, "HapticsService")
		if hap != null:
			hap.call("light")
	_last_moves_warn = moves

	if moves <= 5 and DisplayServer.get_name() != "headless":
		var mk := ArkTheme.get_service(self, "MotionKit")
		var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
		if rm:
			_kill_wind_pulse()
		else:
			_start_wind_pulse(0.5 if moves <= 3 else 1.0)
	else:
		_kill_wind_pulse()


func _start_wind_pulse(period_sec: float) -> void:
	_kill_wind_pulse()
	if _wind_pill == null:
		return
	_wind_pill.pivot_offset = _wind_pill.size * 0.5
	_wind_pulse_tween = _wind_pill.create_tween().set_loops()
	_wind_pulse_tween.tween_property(_wind_pill, "scale", Vector2(1.06, 1.06), period_sec * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_wind_pulse_tween.tween_property(_wind_pill, "scale", Vector2.ONE, period_sec * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _kill_wind_pulse() -> void:
	if _wind_pulse_tween != null and _wind_pulse_tween.is_valid():
		_wind_pulse_tween.kill()
	_wind_pulse_tween = null
	if _wind_pill != null and is_instance_valid(_wind_pill):
		_wind_pill.scale = Vector2.ONE


func _update_responsive_toolbelt() -> void:
	if not _built or _toolbelt_row == null:
		return
	var vp_w: float = _safe_area._viewport_override.x
	if vp_w <= 1.0:
		vp_w = get_viewport_rect().size.x
	if vp_w <= 1.0:
		vp_w = 390.0
	var compact: bool = vp_w < 410.0
	var spec_vis := _special_slot_btn != null and _special_slot_btn.visible
	_toolbelt_row.add_theme_constant_override("separation", 4 if (compact and spec_vis) else (6 if compact else ArkTokens.SPACE_SM))
	var btn_w := 54 if (compact and spec_vis) else (64 if compact else 78)
	var btn_h := 54 if compact else 60
	for kind: String in BOOSTER_ORDER:
		var btn := _booster_btns.get(kind) as ArkButton
		if btn != null:
			btn.custom_minimum_size = Vector2(btn_w, btn_h)
	if _special_slot_btn != null:
		_special_slot_btn.custom_minimum_size = Vector2(btn_w + 6, btn_h)


func _on_resized() -> void:
	_update_responsive_toolbelt()


func _apply_style() -> void:
	if not _built:
		return
	var rt := ArkTokens.get_realm_tokens(_realm)
	_pause_btn.set_realm(_realm)
	_hammer_cancel_btn.set_realm(_realm)
	_knots_panel.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.90), rt["edge"], 18, 2, 12, 6, 6))
	_rescue_chip.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.92), ArkTokens.ACCENT_GOLD, 16, 2, 12, 5, 4))
	_combo_slot.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface_raised"], 0.94), ArkTokens.ACCENT_GOLD, 14, 2, 10, 5, 4))
	_hammer_bar.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.95), ArkTokens.ACCENT_GOLD, 16, 2, 12, 8, 8))
	_toolbelt_dock.add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.94), rt["edge"], ArkTokens.RADIUS_MD, 2, 10, 8, 8))

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	var badge_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BADGE)) if acc != null else ArkTokens.FONT_BADGE
	var wind_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING

	_knots_level_lbl.add_theme_font_override("font", disp_f)
	_knots_level_lbl.add_theme_font_size_override("font_size", mini(cap_sz, 14))
	_knots_level_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_wind_lbl.add_theme_font_override("font", disp_f)
	_wind_lbl.add_theme_font_size_override("font_size", wind_sz)
	_wind_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	_wind_cap_lbl.add_theme_font_override("font", body_f)
	_wind_cap_lbl.add_theme_font_size_override("font_size", 10)
	_wind_cap_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_rescue_lbl.add_theme_font_override("font", body_f)
	_rescue_lbl.add_theme_font_size_override("font_size", mini(cap_sz, 14))
	_rescue_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	_combo_lbl.add_theme_font_override("font", disp_f)
	_combo_lbl.add_theme_font_size_override("font_size", badge_sz)
	_combo_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_hammer_lbl.add_theme_font_override("font", body_f)
	_hammer_lbl.add_theme_font_size_override("font_size", cap_sz)
	_hammer_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	for kind: String in BOOSTER_ORDER:
		var btn: ArkButton = _booster_btns.get(kind) as ArkButton
		if btn != null:
			btn.set_realm(_realm)
		var cnt_l: Label = _booster_count_lbls.get(kind) as Label
		if cnt_l != null:
			cnt_l.add_theme_font_override("font", disp_f)
			cnt_l.add_theme_font_size_override("font_size", mini(cap_sz, 14))
			cnt_l.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
		var nm_l: Label = _booster_name_lbls.get(kind) as Label
		if nm_l != null:
			nm_l.add_theme_font_override("font", body_f)
			nm_l.add_theme_font_size_override("font_size", 11)
			nm_l.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
		var wt: Label = _booster_wind_badges.get(kind) as Label
		if wt != null:
			wt.add_theme_font_override("font", disp_f)
			wt.add_theme_font_size_override("font_size", 11)
			wt.add_theme_color_override("font_color", Color("#80FFCE"))
	if _special_slot_btn != null:
		_special_slot_btn.set_realm(_realm)
	if _special_lbl != null:
		_special_lbl.add_theme_font_override("font", disp_f)
		_special_lbl.add_theme_font_size_override("font_size", 10)
		_special_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
