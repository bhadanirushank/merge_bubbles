class_name GameHUD
extends Control

## In-game HUD closely matched to reference proportions & Royal Violet palette:
## - Top bar: MOVES capsule (green swap arrows), stacked Level N + X/Y cyan track capsule,
##            Coins capsule + 5-slot Streak +1 capsule
## - Non-blocking tutorial card + animated ghost hand drag guide
## - Bottom violet dock: Gear (circle) | Link | Lightbulb | Compass (squircles + top-right badges)

signal settings_pressed
signal coins_pressed
signal booster_pressed(kind: String)

var _top_margin: MarginContainer
var _top_row: HBoxContainer
var _dock_panel: PanelContainer
var _bottom_margin: MarginContainer
var _moves_lbl: Label
var _moves_title_lbl: Label
var _moves_pill: PanelContainer
var _level_lbl: Label
var _goal_lbl: Label
var _lvl_top_pill: PanelContainer
var _lvl_pill: PanelContainer
var _gear_btn: Button
var _progress_track: PanelContainer
var _progress_fill: Panel
var _coins_lbl: Label
var _coins_btn: Button
var _streak_pips: Array[Panel] = []
var _streak_pill: PanelContainer
var _tutorial_card: PanelContainer
var _tut_heading_lbl: Label
var _tutorial_lbl: Label
var _rescue_bar_center: CenterContainer
var _rescue_pill: PanelContainer
var _rescue_icon: TextureRect
var _rescue_lbl: Label
var _rescue_count_lbl: Label
var _has_rescue_objective: bool = false
var _last_rescue_mascot_id: String = ""
var _tut_dim_tween: Tween
var _tut_banner_tween: Tween
var _last_tut_key: String = ""
var _last_cleared := -1

var _booster_btns: Dictionary = {} # kind -> Button
var _booster_badges: Dictionary = {} # kind -> Label
var _booster_badge_pills: Dictionary = {} # kind -> PanelContainer
var _booster_locks: Dictionary = {} # kind -> TextureRect
var _board_controller: BoardController


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_apply_responsive_sizes()
	resized.connect(_apply_responsive_sizes)
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.connect("settings_changed", Callable(self, "_on_settings_changed"))


func apply_kingdom_theme() -> void:
	var kp: Dictionary = UITheme.get_kingdom_colors()
	var pill_sb := UITheme.make_panel_style(kp["pill_bg"], kp["pill_border"], 16, 2, 4)
	for p in [_moves_pill, _lvl_top_pill, _lvl_pill, _streak_pill]:
		if p != null:
			p.add_theme_stylebox_override("panel", pill_sb)
	if _progress_track != null:
		_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["track_bg"], kp["pill_border"], 10, 1))
	if _progress_fill != null:
		_progress_fill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["fill_bg"], kp["fill_border"], 8, 1))
	if _coins_btn != null:
		UITheme.style_button(_coins_btn, "violet", 16, 15)
	if _tutorial_card != null:
		_tutorial_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["modal_mid"], kp["modal_border"], 22, 2, 6))
	if _rescue_pill != null:
		_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["pill_bg"], kp["pill_border"], 16, 2, 4))
	if _rescue_lbl != null:
		_rescue_lbl.add_theme_color_override("font_color", kp["body_offwhite"])
	if _rescue_count_lbl != null:
		_rescue_count_lbl.add_theme_color_override("font_color", kp["heading_accent"])
	if _tut_heading_lbl != null:
		_tut_heading_lbl.add_theme_color_override("font_color", kp["heading_accent"])
	if _tutorial_lbl != null:
		_tutorial_lbl.add_theme_color_override("font_color", kp["body_offwhite"])
	if _dock_panel != null:
		var dock_sb := StyleBoxFlat.new()
		dock_sb.bg_color = kp["dock_bg"]
		dock_sb.border_color = kp["dock_border"]
		dock_sb.border_width_top = 2
		dock_sb.corner_radius_top_left = 26
		dock_sb.corner_radius_top_right = 26
		dock_sb.shadow_color = kp["shadow"]
		dock_sb.shadow_size = 8
		dock_sb.shadow_offset = Vector2(0, -2)
		_dock_panel.add_theme_stylebox_override("panel", dock_sb)
	if _gear_btn != null:
		UITheme.style_button(_gear_btn, "light_circle", 28, 14)
	update_economy()


func _on_settings_changed() -> void:
	if _moves_title_lbl != null:
		_moves_title_lbl.text = tr("MOVES")
	if _board_controller != null and not _board_controller.board.is_empty():
		_level_lbl.text = tr("Level %d") % int(_board_controller.board.get("level_id", 1))


func bind_board(bc: BoardController) -> void:
	_board_controller = bc


func _apply_responsive_sizes() -> void:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0 or vis.y <= 1.0:
		vis = Vector2(540.0, 960.0)
	if _lvl_pill != null:
		_lvl_pill.custom_minimum_size.x = clampf(vis.x * 0.33, 116.0, 224.0)
	if _progress_track != null:
		_progress_track.custom_minimum_size.x = clampf(vis.x * 0.29, 100.0, 204.0)
	var coin_w: float = clampf(vis.x * 0.23, 98.0, 128.0)
	if _coins_btn != null:
		_coins_btn.custom_minimum_size.x = coin_w
	if _streak_pill != null:
		_streak_pill.custom_minimum_size.x = coin_w
	if _tutorial_card != null:
		_tutorial_card.custom_minimum_size.x = clampf(vis.x * 0.84, 290.0, 480.0)
	if _dock_panel != null:
		var m := UITheme.get_safe_margins(get_viewport())
		var dock_h: float = clampf(vis.y * 0.092, 82.0, 108.0) + float(m["bottom"])
		_dock_panel.custom_minimum_size.y = dock_h


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 2)
	_bottom_margin.add_theme_constant_override("margin_bottom", 0)
	_apply_responsive_sizes()


func get_board_play_rect() -> Rect2:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0 or vis.y <= 1.0:
		vis = Vector2(540.0, 960.0)
	var m := UITheme.get_safe_margins(get_viewport())
	var top_y := float(m["top"]) + (126.0 if _has_rescue_objective else 96.0)
	var dock_h: float = clampf(vis.y * 0.092, 82.0, 108.0) + float(m["bottom"])
	var bot_y := vis.y - dock_h - 4.0
	if bot_y - top_y < 260.0:
		bot_y = top_y + 260.0
	return Rect2(8.0, top_y, vis.x - 16.0, bot_y - top_y)


func get_moves_anchor() -> Vector2:
	if _moves_pill == null:
		return Vector2(56, 48)
	return _moves_pill.global_position + _moves_pill.size * 0.5


func get_coins_anchor() -> Vector2:
	if _coins_btn == null:
		return Vector2(460, 40)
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

	_moves_lbl.text = str(moves)
	if moves <= 5:
		_moves_lbl.add_theme_color_override("font_color", UITheme.COL_CORAL_PINK)
	else:
		_moves_lbl.add_theme_color_override("font_color", UITheme.get_kingdom_colors()["body_offwhite"])

	_level_lbl.text = tr("Level %d") % lvl_num
	_goal_lbl.text = "%d/%d" % [cleared, total]
	var pct := clampf(float(cleared) / float(total), 0.0, 1.0)
	var track_w := maxf(_progress_track.size.x - 4.0, 110.0)
	var target_w := 0.0 if pct <= 0.001 else maxf(track_w * pct, 16.0)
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
		var kp_s := UITheme.get_kingdom_colors()
		pip.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			kp_s["fill_bg"] if active else kp_s["track_bg"],
			kp_s["fill_border"] if active else kp_s["pill_border"],
			4, 1
		))

	_update_rescue_objective(board)


func _update_rescue_objective(board: Dictionary) -> void:
	if _rescue_bar_center == null:
		return
	var summary := MergeRuleEngine.get_rescue_summary(board)
	var enabled := bool(summary.get("enabled", false))
	_has_rescue_objective = enabled
	_rescue_bar_center.visible = enabled
	var top_vbox_node := _top_margin.get_child(0) as VBoxContainer if _top_margin != null and _top_margin.get_child_count() > 0 else null
	if top_vbox_node != null:
		top_vbox_node.add_theme_constant_override("separation", 8 if enabled else 24)
	if not enabled:
		return
	var total_t: int = int(summary.get("total", 0))
	var rescued_n: int = int(summary.get("rescued_count", 0))
	var min_rem: int = int(summary.get("min_remaining", 0))
	var gm := get_node_or_null("/root/GameManager")
	var tid: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var theme_d := ThemeCatalog.get_theme(tid)
	var mid := str(summary.get("primary_mascot_id", ""))
	if mid == "" or not MascotCatalog.is_mascot_asset_ready(mid):
		mid = MascotCatalog.get_rescue_mascot_id_for_theme(theme_d)
	var m_info := MascotCatalog.get_mascot(mid)
	var m_name := str(m_info.get("name", "Animal"))
	if _rescue_icon != null and mid != _last_rescue_mascot_id:
		_last_rescue_mascot_id = mid
		var tex := MascotCatalog.load_portrait_texture(mid)
		if tex != null:
			_rescue_icon.texture = tex
	var kp_r := UITheme.get_kingdom_colors()
	if rescued_n >= total_t and total_t > 0:
		if _rescue_lbl != null:
			_rescue_lbl.text = tr("%s Rescued!") % m_name
		if _rescue_count_lbl != null:
			_rescue_count_lbl.text = "%d/%d" % [rescued_n, total_t]
			_rescue_count_lbl.add_theme_color_override("font_color", Color("#7BFFB5"))
		if _rescue_pill != null:
			_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#12473E"), Color("#6BFFB2"), 16, 2, 4))
	else:
		if _rescue_lbl != null:
			_rescue_lbl.text = tr("Rescue %s") % m_name
		if _rescue_count_lbl != null:
			_rescue_count_lbl.text = tr("%d Left") % min_rem if total_t == 1 else "%d/%d" % [rescued_n, total_t]
			_rescue_count_lbl.add_theme_color_override("font_color", kp_r["heading_accent"])
		if _rescue_pill != null:
			_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp_r["pill_bg"], kp_r["pill_border"], 16, 2, 4))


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
		var badge_pill: PanelContainer = _booster_badge_pills.get(kind)
		var btn: Button = _booster_btns.get(kind)

		if btn != null:
			UITheme.style_button(btn, "squircle_unlocked" if unlocked else "squircle_locked", 18, 13)
			btn.modulate = Color.WHITE if unlocked else Color(0.90, 0.96, 1.0, 0.95)
		if lock_ic != null:
			lock_ic.visible = not unlocked
		if badge_pill != null:
			badge_pill.visible = unlocked
		if badge != null:
			if unlocked and charges > 0:
				badge.text = "x%d" % charges
				badge.add_theme_color_override("font_color", UITheme.COL_PEARL_WHITE)
				badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#17C884"), Color("#8FFFD1"), 9, 1))
			elif unlocked:
				badge.text = "1200"
				badge.add_theme_color_override("font_color", Color("#042438"))
				badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GOLD, UITheme.COL_PEARL_GOLD, 9, 1))


func set_tutorial_banner(show_banner: bool, heading: String, body: String) -> void:
	if _tutorial_card == null:
		return
	var key := "%s|%s|%s" % [str(show_banner), heading, body]
	if key == _last_tut_key:
		return
	_last_tut_key = key
	if _tut_banner_tween != null and _tut_banner_tween.is_valid():
		_tut_banner_tween.kill()
	if not show_banner:
		if _tutorial_card.visible:
			_tut_banner_tween = create_tween()
			_tut_banner_tween.tween_property(_tutorial_card, "modulate:a", 0.0, 0.18)
			_tut_banner_tween.tween_callback(func() -> void:
				if is_instance_valid(_tutorial_card):
					_tutorial_card.visible = false
			)
		return
	if _tut_heading_lbl != null:
		_tut_heading_lbl.visible = heading != ""
		_tut_heading_lbl.text = heading
	if _tutorial_lbl != null:
		_tutorial_lbl.visible = body != ""
		_tutorial_lbl.text = body
	var was_hidden := not _tutorial_card.visible
	_tutorial_card.visible = true
	_tutorial_card.pivot_offset = _tutorial_card.size * 0.5
	if was_hidden:
		_tutorial_card.modulate.a = 0.0
		_tutorial_card.scale = Vector2(0.92, 0.92)
		_tut_banner_tween = create_tween().set_parallel(true)
		_tut_banner_tween.tween_property(_tutorial_card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tut_banner_tween.tween_property(_tutorial_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tutorial_card.modulate.a = 1.0
		_tutorial_card.scale = Vector2(1.03, 1.03)
		_tut_banner_tween = create_tween()
		_tut_banner_tween.tween_property(_tutorial_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_focus_dim(active: bool, immediate: bool = false) -> void:
	var target_mod := Color(0.42, 0.44, 0.56, 1.0) if active else Color.WHITE
	if _tut_dim_tween != null and _tut_dim_tween.is_valid():
		_tut_dim_tween.kill()
	if immediate:
		if _top_row != null:
			_top_row.modulate = target_mod
		if _dock_panel != null:
			_dock_panel.modulate = target_mod
		return
	_tut_dim_tween = create_tween().set_parallel(true)
	if _top_row != null:
		_tut_dim_tween.tween_property(_top_row, "modulate", target_mod, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _dock_panel != null:
		_tut_dim_tween.tween_property(_dock_panel, "modulate", target_mod, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
	top_vbox.add_theme_constant_override("separation", 24)
	_top_margin.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_vbox.add_child(top_row)
	_top_row = top_row

	# 1. Moves Capsule (Deep Ocean Glass w/ Aqua Pearl rim)
	_moves_pill = PanelContainer.new()
	_moves_pill.custom_minimum_size = Vector2(82, 56)
	_moves_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 20, 2, 4))
	top_row.add_child(_moves_pill)

	var moves_col := VBoxContainer.new()
	moves_col.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_col.add_theme_constant_override("separation", -2)
	_moves_pill.add_child(moves_col)

	var moves_top := HBoxContainer.new()
	moves_top.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_top.add_theme_constant_override("separation", 4)
	moves_col.add_child(moves_top)
	moves_top.add_child(UITheme.make_icon("res://assets/textures/icon_arrows.png", Vector2(20, 20)))
	_moves_lbl = UITheme.make_label("50", 23, Color.WHITE, 2)
	moves_top.add_child(_moves_lbl)
	_moves_title_lbl = UITheme.make_label(tr("MOVES"), 9, Color.WHITE, 1)
	moves_col.add_child(_moves_title_lbl)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(left_spacer)

	# 2. Compact Stacked Level Progress Capsule (center, ~34% width)
	var lvl_wrap := VBoxContainer.new()
	lvl_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lvl_wrap.add_theme_constant_override("separation", -4)
	lvl_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(lvl_wrap)

	var lvl_top_pill := PanelContainer.new()
	_lvl_top_pill = lvl_top_pill
	lvl_top_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lvl_top_pill.custom_minimum_size = Vector2(106, 25)
	lvl_top_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 13, 2, 2))
	lvl_wrap.add_child(lvl_top_pill)
	_level_lbl = UITheme.make_label("Level 1", 14, UITheme.COL_PEARL_WHITE, 2)
	lvl_top_pill.add_child(_level_lbl)

	_lvl_pill = PanelContainer.new()
	_lvl_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lvl_pill.custom_minimum_size = Vector2(176, 30)
	_lvl_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 15, 2, 4))
	lvl_wrap.add_child(_lvl_pill)

	var lvl_pad := MarginContainer.new()
	lvl_pad.add_theme_constant_override("margin_left", 6)
	lvl_pad.add_theme_constant_override("margin_right", 6)
	lvl_pad.add_theme_constant_override("margin_top", 4)
	lvl_pad.add_theme_constant_override("margin_bottom", 4)
	_lvl_pill.add_child(lvl_pad)

	_progress_track = PanelContainer.new()
	_progress_track.custom_minimum_size = Vector2(118, 20)
	_progress_track.clip_contents = true
	_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_TRACK_DEEP, Color("#156B84"), 10, 1))
	lvl_pad.add_child(_progress_track)

	var track_inner := Control.new()
	track_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_inner.clip_contents = true
	_progress_track.add_child(track_inner)

	_progress_fill = Panel.new()
	_progress_fill.position = Vector2(2, 2)
	_progress_fill.size = Vector2(0, 16)
	_progress_fill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#2CE5AC"), Color("#A2FFE3"), 8, 1))
	track_inner.add_child(_progress_fill)

	_goal_lbl = UITheme.make_label("0/6", 13, Color.WHITE, 2)
	_goal_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_progress_track.add_child(_goal_lbl)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_spacer)

	# 3. Coins + Streak stack (right)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 4)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_col)

	_coins_btn = Button.new()
	_coins_btn.name = "HudCoinsButton"
	_coins_btn.custom_minimum_size = Vector2(116, 34)
	UITheme.style_button(_coins_btn, "violet", 16, 15)
	_coins_btn.pressed.connect(func() -> void: coins_pressed.emit())
	right_col.add_child(_coins_btn)

	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 5)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_btn.add_child(c_row)
	c_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(22, 22)))
	_coins_lbl = UITheme.make_label("1500", 15, Color.WHITE, 2)
	c_row.add_child(_coins_lbl)
	c_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_plus_gem.png", Vector2(18, 18)))

	# 5-slot Streak pill
	_streak_pill = PanelContainer.new()
	_streak_pill.custom_minimum_size = Vector2(116, 24)
	_streak_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 12, 2))
	right_col.add_child(_streak_pill)

	var st_pad := MarginContainer.new()
	st_pad.add_theme_constant_override("margin_left", 6)
	st_pad.add_theme_constant_override("margin_right", 6)
	_streak_pill.add_child(st_pad)

	var st_row := HBoxContainer.new()
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_theme_constant_override("separation", 2)
	st_pad.add_child(st_row)
	for i in range(5):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(12, 11)
		pip.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_TRACK_DEEP, Color("#126582"), 4, 1))
		st_row.add_child(pip)
		_streak_pips.append(pip)
	st_row.add_child(UITheme.make_label("+1", 11, UITheme.COL_PEARL_GOLD, 2))

	# Compact Rescue Objective Pill (shown only on Animal Rescue levels)
	_rescue_bar_center = CenterContainer.new()
	_rescue_bar_center.name = "RescueObjectiveBar"
	_rescue_bar_center.visible = false
	_rescue_bar_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(_rescue_bar_center)

	_rescue_pill = PanelContainer.new()
	_rescue_pill.custom_minimum_size = Vector2(236, 34)
	_rescue_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PILL_BORDER, 16, 2, 4))
	_rescue_bar_center.add_child(_rescue_pill)

	var r_pad := MarginContainer.new()
	r_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_pad.add_theme_constant_override("margin_left", 10)
	r_pad.add_theme_constant_override("margin_right", 12)
	r_pad.add_theme_constant_override("margin_top", 3)
	r_pad.add_theme_constant_override("margin_bottom", 3)
	_rescue_pill.add_child(r_pad)

	var r_row := HBoxContainer.new()
	r_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_row.alignment = BoxContainer.ALIGNMENT_CENTER
	r_row.add_theme_constant_override("separation", 8)
	r_pad.add_child(r_row)

	_rescue_icon = TextureRect.new()
	_rescue_icon.custom_minimum_size = Vector2(26, 26)
	_rescue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rescue_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rescue_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_row.add_child(_rescue_icon)

	_rescue_lbl = UITheme.make_label("Rescue Baby Octopus", 13, UITheme.COL_PEARL_WHITE, 2)
	r_row.add_child(_rescue_lbl)

	_rescue_count_lbl = UITheme.make_label("2 Left", 13, UITheme.COL_PEARL_GOLD, 2)
	r_row.add_child(_rescue_count_lbl)

	# Tutorial Banner (Centered rounded purple pill, pink heading + white instruction text)
	var tut_center := CenterContainer.new()
	tut_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(tut_center)

	_tutorial_card = PanelContainer.new()
	_tutorial_card.name = "TutorialBanner"
	_tutorial_card.visible = false
	_tutorial_card.custom_minimum_size = Vector2(316, 0)
	_tutorial_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_MODAL_VIOLET, UITheme.COL_MODAL_BORDER, 22, 2, 6))
	tut_center.add_child(_tutorial_card)

	var tut_pad := MarginContainer.new()
	tut_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_pad.add_theme_constant_override("margin_left", 18)
	tut_pad.add_theme_constant_override("margin_right", 18)
	tut_pad.add_theme_constant_override("margin_top", 10)
	tut_pad.add_theme_constant_override("margin_bottom", 11)
	_tutorial_card.add_child(tut_pad)

	var tut_col := VBoxContainer.new()
	tut_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tut_col.add_theme_constant_override("separation", 2)
	tut_pad.add_child(tut_col)

	_tut_heading_lbl = UITheme.make_label("Merge the bubbles", 20, UITheme.COL_PEARL_GOLD, 3)
	_tut_heading_lbl.name = "TutorialHeading"
	_tut_heading_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_col.add_child(_tut_heading_lbl)

	_tutorial_lbl = UITheme.make_label("that belong to the same category!", 16, UITheme.COL_PEARL_WHITE, 2)
	_tutorial_lbl.name = "TutorialBody"
	_tutorial_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_col.add_child(_tutorial_lbl)

	# Board spacer
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(mid_spacer)

	# Bottom Flush Violet Dock (Gear far left | Link, Lightbulb, Compass grouped right)
	_bottom_margin = MarginContainer.new()
	_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.add_theme_constant_override("margin_left", 0)
	_bottom_margin.add_theme_constant_override("margin_right", 0)
	_bottom_margin.add_theme_constant_override("margin_bottom", 0)
	root_vbox.add_child(_bottom_margin)

	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = UITheme.COL_DOCK_VIOLET
	dock_sb.border_color = UITheme.COL_PEARL_GOLD
	dock_sb.border_width_top = 2
	dock_sb.corner_radius_top_left = 26
	dock_sb.corner_radius_top_right = 26
	dock_sb.corner_radius_bottom_left = 0
	dock_sb.corner_radius_bottom_right = 0
	dock_sb.shadow_color = Color(0.015, 0.08, 0.14, 0.48)
	dock_sb.shadow_size = 8
	dock_sb.shadow_offset = Vector2(0, -2)

	var dock_panel := PanelContainer.new()
	dock_panel.custom_minimum_size = Vector2(0, 88)
	dock_panel.add_theme_stylebox_override("panel", dock_sb)
	_bottom_margin.add_child(dock_panel)
	_dock_panel = dock_panel

	var dock_pad := MarginContainer.new()
	dock_pad.add_theme_constant_override("margin_left", 20)
	dock_pad.add_theme_constant_override("margin_right", 18)
	dock_pad.add_theme_constant_override("margin_top", 10)
	dock_pad.add_theme_constant_override("margin_bottom", 10)
	dock_panel.add_child(dock_pad)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 14)
	dock_pad.add_child(dock_row)

	# 1. Gear (circle, pinned left)
	var gear_btn := UITheme.make_button("", "light_circle", Vector2(56, 56), 14, 28)
	_gear_btn = gear_btn
	gear_btn.name = "HudSettingsButton"
	gear_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear_btn.pressed.connect(func() -> void: settings_pressed.emit())
	dock_row.add_child(gear_btn)
	var gc := CenterContainer.new()
	gc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_btn.add_child(gc)
	gc.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_gear_medallion.png", Vector2(38, 38)))

	var dock_spacer := Control.new()
	dock_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_row.add_child(dock_spacer)

	# 2-4. Link | Lightbulb | Compass (squircles with top-right floating badge)
	var boosters := [
		{"kind": "link", "icon": "res://assets/textures/icon_link.png"},
		{"kind": "lightbulb", "icon": "res://assets/textures/icon_lightbulb.png"},
		{"kind": "compass", "icon": "res://assets/textures/icon_compass.png"},
	]
	for b in boosters:
		var kind: String = str(b["kind"])
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(64, 58)
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dock_row.add_child(slot)

		var btn := UITheme.make_button("", "squircle_locked", Vector2(60, 56), 13, 18)
		btn.name = "Booster_%s" % kind
		btn.position = Vector2(0, 2)
		btn.pressed.connect(func() -> void: booster_pressed.emit(kind))
		slot.add_child(btn)

		var bc_center := CenterContainer.new()
		bc_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bc_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(bc_center)
		bc_center.add_child(UITheme.make_icon(str(b["icon"]), Vector2(32, 32)))

		var lock_ic := UITheme.make_icon("res://assets/textures/ui_home/ui_lock_gold.png", Vector2(22, 22))
		lock_ic.position = Vector2(44, -3)
		slot.add_child(lock_ic)

		var badge_pill := PanelContainer.new()
		badge_pill.visible = false
		badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_pill.position = Vector2(32, -4)
		badge_pill.custom_minimum_size = Vector2(32, 20)
		badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#29C95A"), Color("#86FFA8"), 10, 1))
		slot.add_child(badge_pill)

		var badge := UITheme.make_label("x1", 11, Color.WHITE, 1)
		badge_pill.add_child(badge)

		_booster_btns[kind] = btn
		_booster_badges[kind] = badge
		_booster_badge_pills[kind] = badge_pill
		_booster_locks[kind] = lock_ic
