class_name GameHUD
extends Control

## In-game HUD matching reference Android proportions:
## - Top bar: Moves pill (with arrows icon), Level N + X/Y progress bar pill, Coins pill
## - Sub-row: 5-pip Streak +1 progress pill
## - Non-blocking tutorial card + animated ghost hand drag guide
## - Bottom purple dock: Gear | Link | Lightbulb | Compass

signal settings_pressed
signal coins_pressed
signal booster_pressed(kind: String)

var _top_margin: MarginContainer
var _bottom_margin: MarginContainer
var _moves_lbl: Label
var _moves_pill: PanelContainer
var _level_lbl: Label
var _goal_lbl: Label
var _progress_track: PanelContainer
var _progress_fill: ColorRect
var _coins_lbl: Label
var _coins_btn: Button
var _streak_pips: Array[Panel] = []
var _streak_pill: PanelContainer
var _tutorial_card: PanelContainer
var _tutorial_lbl: Label
var _hand_icon: TextureRect
var _hand_timer := 0.0
var _hand_start := Vector2.ZERO
var _hand_end := Vector2.ZERO
var _show_hand := false
var _last_cleared := -1

var _booster_btns: Dictionary = {} # kind -> Button
var _booster_badges: Dictionary = {} # kind -> Label
var _booster_locks: Dictionary = {} # kind -> TextureRect
var _board_controller: BoardController


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func bind_board(bc: BoardController) -> void:
	_board_controller = bc


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 2)
	_bottom_margin.add_theme_constant_override("margin_bottom", int(m["bottom"]) + 8)


func get_board_play_rect() -> Rect2:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0 or vis.y <= 1.0:
		vis = Vector2(540.0, 960.0)
	var m := UITheme.get_safe_margins(get_viewport())
	var top_y := float(m["top"]) + 122.0
	var bot_y := vis.y - float(m["bottom"]) - 102.0
	if bot_y - top_y < 260.0:
		bot_y = top_y + 260.0
	return Rect2(12.0, top_y, vis.x - 24.0, bot_y - top_y)


func get_moves_anchor() -> Vector2:
	if _moves_pill == null:
		return Vector2(64, 52)
	return _moves_pill.global_position + _moves_pill.size * 0.5


func get_coins_anchor() -> Vector2:
	if _coins_btn == null:
		return Vector2(460, 48)
	return _coins_btn.global_position + _coins_btn.size * 0.5


func get_progress_anchor() -> Vector2:
	if _progress_track == null:
		return Vector2(260, 56)
	return _progress_track.global_position + _progress_track.size * 0.5


func update_board(board: Dictionary) -> void:
	var moves: int = int(board.get("moves", 0))
	var lvl_num: int = int(board.get("level_id", 1))
	var cleared: int = int(board.get("displayed_pops", board.get("cleared", 0)))
	var total: int = maxi(int(board.get("goal", 1)), 1)
	var streak: int = int(board.get("streak", 0))
	var tut_id: String = str(board.get("tutorial_id", ""))
	var merges_cnt: int = int(board.get("merges_count", 0))
	var tut_step := "none"
	if tut_id == "first_merge":
		if merges_cnt == 0:
			tut_step = "first_merge"
		elif cleared == 0:
			tut_step = "keep_merging"

	_moves_lbl.text = str(moves)
	if moves <= 5:
		_moves_lbl.add_theme_color_override("font_color", Color("#FF7A70"))
	else:
		_moves_lbl.add_theme_color_override("font_color", Color.WHITE)

	_level_lbl.text = "Level %d" % lvl_num
	_goal_lbl.text = "%d/%d" % [cleared, total]
	var pct := clampf(float(cleared) / float(total), 0.0, 1.0)
	var track_w := maxf(_progress_track.size.x - 6.0, 110.0)
	var target_w := track_w * pct
	var tw := create_tween()
	tw.tween_property(_progress_fill, "size:x", target_w, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if cleared > _last_cleared and _last_cleared >= 0:
		_progress_track.pivot_offset = _progress_track.size * 0.5
		var ptw := create_tween()
		ptw.tween_property(_progress_track, "scale", Vector2(1.06, 1.08), 0.10)
		ptw.tween_property(_progress_track, "scale", Vector2.ONE, 0.16)
	_last_cleared = cleared

	for i in range(_streak_pips.size()):
		var active := i < streak
		var pip: Panel = _streak_pips[i]
		pip.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color("#3BE86A") if active else Color("#1D1647"),
			Color("#80FF9E") if active else Color("#4A3D8F"),
			4, 1
		))

	_update_tutorial_display(board, tut_step)


func update_economy() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	_coins_lbl.text = str(gm.call("get_coins"))
	for kind in ["link", "lightbulb", "compass"]:
		var unlocked: bool = gm.call("is_booster_unlocked", kind)
		var charges: int = gm.call("get_booster_charges", kind)
		var lock_ic: TextureRect = _booster_locks.get(kind)
		var badge: Label = _booster_badges.get(kind)
		var btn: Button = _booster_btns.get(kind)
		if lock_ic != null:
			lock_ic.visible = not unlocked
		if btn != null:
			btn.modulate = Color.WHITE if unlocked else Color(0.75, 0.72, 0.90, 0.75)
		if badge != null:
			if not unlocked:
				var req_lvl := 3 if kind == "link" else (5 if kind == "lightbulb" else 8)
				badge.text = "Lv.%d" % req_lvl
				badge.add_theme_color_override("font_color", UITheme.COL_LAVENDER)
			elif charges > 0:
				badge.text = "x%d" % charges
				badge.add_theme_color_override("font_color", Color("#52F57E"))
			else:
				badge.text = "1200"
				badge.add_theme_color_override("font_color", Color("#FFD658"))


func _update_tutorial_display(board: Dictionary, step: String) -> void:
	if step == "first_merge":
		_tutorial_card.visible = true
		_tutorial_lbl.text = "Merge the bubbles\nthat belong to the same category!"
		_show_hand = true
		if _board_controller != null:
			var pts: Array[Vector2] = _board_controller.get_first_matching_pair_positions()
			if pts.size() >= 2:
				_hand_start = pts[0] + Vector2(12, 16)
				_hand_end = pts[1] + Vector2(12, 16)
			else:
				_show_hand = false
	elif step == "keep_merging":
		_tutorial_card.visible = true
		_tutorial_lbl.text = "Keep merging to complete the category\nand get more bubbles!"
		_show_hand = false
	else:
		var custom_hint := ""
		var intro: String = str(board.get("mechanic_intro", ""))
		var pops_done: int = int(board.get("displayed_pops", board.get("cleared", 0)))
		if intro == "subcategories" and pops_done == 0:
			custom_hint = "Merge subcategories into matching pairs\nto unlock the main theme!"
		elif intro == "frozen":
			custom_hint = "Complete merges near Frozen bubbles\nto crack their ice!"
		elif intro == "locked":
			custom_hint = "Finish categories to break open\nLocked bubbles!"
		elif intro == "hidden":
			custom_hint = "Hidden '?' bubbles reveal\nwhen you start merging!"
		elif intro == "scrambled":
			custom_hint = "Tap or drag scrambled bubbles\nto unscramble them!"
		_tutorial_card.visible = custom_hint != ""
		_tutorial_lbl.text = custom_hint
		_show_hand = false

	_hand_icon.visible = _show_hand


func _process(delta: float) -> void:
	if not visible or not _show_hand:
		return
	if _board_controller != null:
		var pts: Array[Vector2] = _board_controller.get_first_matching_pair_positions()
		if pts.size() >= 2:
			_hand_start = pts[0] + Vector2(10, 14)
			_hand_end = pts[1] + Vector2(10, 14)
	_hand_timer += delta
	var cycle := fmod(_hand_timer, 1.35) / 1.35
	var pos := _hand_start
	var alpha := 1.0
	if cycle < 0.18:
		pos = _hand_start
		alpha = cycle / 0.18
	elif cycle < 0.72:
		var m := (cycle - 0.18) / 0.54
		var eased := m * m * (3.0 - 2.0 * m)
		pos = _hand_start.lerp(_hand_end, eased)
		alpha = 1.0
	else:
		pos = _hand_end
		alpha = clampf(1.0 - (cycle - 0.72) / 0.28, 0.0, 1.0)
	_hand_icon.position = pos - _hand_icon.size * 0.25
	_hand_icon.modulate.a = alpha


func _build_ui() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_vbox)

	# Top HUD
	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_theme_constant_override("margin_left", 8)
	_top_margin.add_theme_constant_override("margin_right", 8)
	_top_margin.add_theme_constant_override("margin_top", 8)
	root_vbox.add_child(_top_margin)

	var top_vbox := VBoxContainer.new()
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_theme_constant_override("separation", 6)
	_top_margin.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	top_vbox.add_child(top_row)

	# Moves Pill (left)
	_moves_pill = PanelContainer.new()
	_moves_pill.custom_minimum_size = Vector2(76, 56)
	_moves_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 20, 2, 4))
	top_row.add_child(_moves_pill)

	var moves_col := VBoxContainer.new()
	moves_col.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_col.add_theme_constant_override("separation", 0)
	_moves_pill.add_child(moves_col)

	var moves_top := HBoxContainer.new()
	moves_top.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_top.add_theme_constant_override("separation", 3)
	moves_col.add_child(moves_top)
	moves_top.add_child(UITheme.make_icon("res://assets/textures/icon_arrows.png", Vector2(18, 18)))
	_moves_lbl = UITheme.make_label("50", 20, Color.WHITE, 2)
	moves_top.add_child(_moves_lbl)
	moves_col.add_child(UITheme.make_label("MOVES", 10, UITheme.COL_LAVENDER, 1))

	# Level Progress Pill (center)
	var lvl_pill := PanelContainer.new()
	lvl_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_pill.custom_minimum_size = Vector2(114, 56)
	lvl_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 20, 2, 4))
	top_row.add_child(lvl_pill)

	var lvl_pad := MarginContainer.new()
	lvl_pad.add_theme_constant_override("margin_left", 8)
	lvl_pad.add_theme_constant_override("margin_right", 8)
	lvl_pad.add_theme_constant_override("margin_top", 5)
	lvl_pad.add_theme_constant_override("margin_bottom", 6)
	lvl_pill.add_child(lvl_pad)

	var lvl_col := VBoxContainer.new()
	lvl_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_col.add_theme_constant_override("separation", 3)
	lvl_pad.add_child(lvl_col)

	var lvl_header := HBoxContainer.new()
	lvl_header.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_header.add_theme_constant_override("separation", 6)
	lvl_col.add_child(lvl_header)
	_level_lbl = UITheme.make_label("Level 1", 15, Color.WHITE, 2)
	lvl_header.add_child(_level_lbl)
	_goal_lbl = UITheme.make_label("0/6", 13, Color("#8DE0FF"), 2)
	lvl_header.add_child(_goal_lbl)

	_progress_track = PanelContainer.new()
	_progress_track.custom_minimum_size = Vector2(96, 14)
	_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.06, 0.24), Color("#4A3D8F"), 7, 1))
	lvl_col.add_child(_progress_track)

	var track_inner := Control.new()
	track_inner.custom_minimum_size = Vector2(90, 10)
	_progress_track.add_child(track_inner)

	_progress_fill = ColorRect.new()
	_progress_fill.color = Color("#4DE3FF")
	_progress_fill.position = Vector2(2, 2)
	_progress_fill.size = Vector2(0, 8)
	track_inner.add_child(_progress_fill)

	# Coins + Streak stack (right)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 4)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_col)

	_coins_btn = Button.new()
	_coins_btn.name = "HudCoinsButton"
	_coins_btn.custom_minimum_size = Vector2(98, 32)
	UITheme.style_button(_coins_btn, "pill", 16, 13)
	_coins_btn.pressed.connect(func() -> void: coins_pressed.emit())
	right_col.add_child(_coins_btn)

	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 4)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_btn.add_child(c_row)
	c_row.add_child(UITheme.make_icon("res://assets/textures/icon_coin.png", Vector2(18, 18)))
	_coins_lbl = UITheme.make_label("1500", 13, Color.WHITE, 2)
	c_row.add_child(_coins_lbl)

	# 5-pip Streak pill
	_streak_pill = PanelContainer.new()
	_streak_pill.custom_minimum_size = Vector2(98, 20)
	_streak_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 10, 1))
	right_col.add_child(_streak_pill)

	var st_pad := MarginContainer.new()
	st_pad.add_theme_constant_override("margin_left", 5)
	st_pad.add_theme_constant_override("margin_right", 5)
	_streak_pill.add_child(st_pad)

	var st_row := HBoxContainer.new()
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_theme_constant_override("separation", 2)
	st_pad.add_child(st_row)
	for i in range(5):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(11, 9)
		pip.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1D1647"), Color("#4A3D8F"), 4, 1))
		st_row.add_child(pip)
		_streak_pips.append(pip)
	st_row.add_child(UITheme.make_label("+1", 10, Color("#6EFF9B"), 1))

	# Tutorial Card
	var tut_center := CenterContainer.new()
	tut_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(tut_center)

	_tutorial_card = PanelContainer.new()
	_tutorial_card.visible = false
	_tutorial_card.custom_minimum_size = Vector2(310, 0)
	_tutorial_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MODAL_VIOLET, UITheme.COL_MODAL_BORDER, 20, 2, 5))
	tut_center.add_child(_tutorial_card)

	var tut_pad := MarginContainer.new()
	tut_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_pad.add_theme_constant_override("margin_left", 16)
	tut_pad.add_theme_constant_override("margin_right", 16)
	tut_pad.add_theme_constant_override("margin_top", 10)
	tut_pad.add_theme_constant_override("margin_bottom", 10)
	_tutorial_card.add_child(tut_pad)

	_tutorial_lbl = UITheme.make_label("", 15, Color.WHITE, 2)
	_tutorial_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_pad.add_child(_tutorial_lbl)

	# Board spacer
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(mid_spacer)

	# Bottom Violet Dock (Gear | Link | Lightbulb | Compass)
	_bottom_margin = MarginContainer.new()
	_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.add_theme_constant_override("margin_left", 10)
	_bottom_margin.add_theme_constant_override("margin_right", 10)
	_bottom_margin.add_theme_constant_override("margin_bottom", 10)
	root_vbox.add_child(_bottom_margin)

	var dock_panel := PanelContainer.new()
	dock_panel.custom_minimum_size = Vector2(0, 76)
	dock_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_DOCK_VIOLET, UITheme.COL_DOCK_BORDER, 28, 2, 6))
	_bottom_margin.add_child(dock_panel)

	var dock_pad := MarginContainer.new()
	dock_pad.add_theme_constant_override("margin_left", 14)
	dock_pad.add_theme_constant_override("margin_right", 14)
	dock_pad.add_theme_constant_override("margin_top", 6)
	dock_pad.add_theme_constant_override("margin_bottom", 6)
	dock_panel.add_child(dock_pad)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 18)
	dock_pad.add_child(dock_row)

	# 1. Gear
	var gear_btn := UITheme.make_button("", "light_circle", Vector2(56, 56), 14, 28)
	gear_btn.name = "HudSettingsButton"
	gear_btn.pressed.connect(func() -> void: settings_pressed.emit())
	dock_row.add_child(gear_btn)
	var gc := CenterContainer.new()
	gc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_btn.add_child(gc)
	gc.add_child(UITheme.make_icon("res://assets/textures/icon_gear.png", Vector2(30, 30)))

	# 2-4. Link | Lightbulb | Compass
	var boosters := [
		{"kind": "link", "icon": "res://assets/textures/icon_link.png"},
		{"kind": "lightbulb", "icon": "res://assets/textures/icon_lightbulb.png"},
		{"kind": "compass", "icon": "res://assets/textures/icon_compass.png"},
	]
	for b in boosters:
		var kind: String = str(b["kind"])
		var slot := VBoxContainer.new()
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_theme_constant_override("separation", 1)
		dock_row.add_child(slot)

		var btn := UITheme.make_button("", "light_circle", Vector2(54, 48), 12, 24)
		btn.name = "Booster_%s" % kind
		btn.pressed.connect(func() -> void: booster_pressed.emit(kind))
		slot.add_child(btn)

		var bc_center := CenterContainer.new()
		bc_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bc_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(bc_center)
		bc_center.add_child(UITheme.make_icon(str(b["icon"]), Vector2(28, 28)))

		var lock_ic := UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(18, 18))
		lock_ic.position = Vector2(34, 2)
		btn.add_child(lock_ic)

		var badge := UITheme.make_label("Lv.3", 11, UITheme.COL_LAVENDER, 2)
		slot.add_child(badge)

		_booster_btns[kind] = btn
		_booster_badges[kind] = badge
		_booster_locks[kind] = lock_ic

	# Floating Ghost Hand Tutorial Overlay
	_hand_icon = UITheme.make_icon("res://assets/textures/hand_pointer.png", Vector2(54, 54))
	_hand_icon.visible = false
	_hand_icon.z_index = 60
	add_child(_hand_icon)
