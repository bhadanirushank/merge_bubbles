class_name GameHUD
extends Control

## Redesigned Fantasy Gameplay HUD & Evenly Distributed Kingdom Booster Toolbar:
## - Top Bar: Prominent Beveled Moves Crest, Stacked Level Plaque + Animated
##   Elemental Category Progress Meter, Coin Vault Capsule + Connected 5-Gem Streak Meter.
## - Bottom Dock: Compact Kingdom-Themed Translucent Toolbar with 4 evenly spaced
##   dimensional medallions (Settings | Link | Hint | Shuffle) and zero empty gap.

signal settings_pressed
signal coins_pressed
signal booster_pressed(kind: String)
signal hammer_cancel_pressed

const HUD_SHADER := preload("res://shaders/hud_compass_ui.gdshader")
const TEX_MOVES_ARROWS := "res://assets/textures/ui_hud/ui_moves_arrows.png"
const TEX_BOOSTER_LINK := "res://assets/textures/ui_hud/ui_booster_link.png"
const TEX_BOOSTER_HINT := "res://assets/textures/ui_hud/ui_booster_hint.png"
const TEX_BOOSTER_SHUFFLE := "res://assets/textures/ui_hud/ui_booster_shuffle.png"
const TEX_BOOSTER_HAMMER := "res://assets/textures/ui_hud/ui_booster_hammer.png"
const TEX_STREAK_ON := "res://assets/textures/ui_hud/ui_streak_gem_on.png"
const TEX_STREAK_OFF := "res://assets/textures/ui_hud/ui_streak_gem_off.png"
const TEX_COIN := "res://assets/textures/ui_home/ui_coin_medallion.png"
const TEX_PLUS := "res://assets/textures/ui_home/ui_plus_gem.png"
const TEX_GEAR := "res://assets/textures/ui_home/ui_gear_medallion.png"
const TEX_LOCK := "res://assets/textures/ui_home/ui_lock_gold.png"

var _top_margin: MarginContainer
var _top_row: HBoxContainer
var _dock_panel: PanelContainer
var _dock_backdrop: ColorRect
var _dock_row: HBoxContainer
var _bottom_margin: MarginContainer

var _moves_lbl: Label
var _moves_title_lbl: Label
var _moves_pill: PanelContainer
var _moves_bg: ColorRect

var _level_lbl: Label
var _goal_lbl: Label
var _lvl_top_pill: PanelContainer
var _lvl_top_bg: ColorRect
var _lvl_pill: PanelContainer
var _lvl_pill_bg: ColorRect

var _gear_btn: Button
var _progress_track: PanelContainer
var _progress_fill: Panel
var _progress_fill_bg: ColorRect
var _prog_flash_tw: Tween

var _coins_lbl: Label
var _coins_btn: Button
var _coins_bg: ColorRect

var _streak_gems: Array[TextureRect] = []
var _streak_conduit: ColorRect
var _streak_pill: PanelContainer
var _streak_bg: ColorRect
var _last_streak: int = -1

var _tutorial_card: PanelContainer
var _tut_heading_lbl: Label
var _tutorial_lbl: Label
var _hammer_banner_card: PanelContainer
var _hammer_prompt_lbl: Label
var _hammer_cancel_btn: Button
var _hammer_banner_tween: Tween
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
var _booster_bgs: Dictionary = {} # kind -> ColorRect (mode=4 shader plate)
var _booster_badges: Dictionary = {} # kind -> Label
var _booster_badge_pills: Dictionary = {} # kind -> PanelContainer
var _booster_locks: Dictionary = {} # kind -> TextureRect
var _booster_icons: Dictionary = {} # kind -> TextureRect
var _booster_selected_kind: String = ""
var _tex_streak_on: Texture2D
var _tex_streak_off: Texture2D
var _board_controller: BoardController
var tutorial_forward_target: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_STREAK_ON):
		_tex_streak_on = load(TEX_STREAK_ON) as Texture2D
	if ResourceLoader.exists(TEX_STREAK_OFF):
		_tex_streak_off = load(TEX_STREAK_OFF) as Texture2D
	_build_ui()
	_apply_responsive_sizes()
	apply_kingdom_theme()
	resized.connect(_apply_responsive_sizes)
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.connect("settings_changed", Callable(self, "_on_settings_changed"))


func _make_hud_shader(mode: int, corner_norm: float, aspect: Vector2) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HUD_SHADER
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("corner_norm", corner_norm)
	mat.set_shader_parameter("rect_aspect", aspect)
	mat.set_shader_parameter("fill_pct", 0.0)
	mat.set_shader_parameter("flash_boost", 0.0)
	mat.set_shader_parameter("selected_glow", 0.0)
	return mat


func _add_shader_backdrop(host: Control, mode: int, corner_norm: float, aspect: Vector2) -> ColorRect:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.material = _make_hud_shader(mode, corner_norm, aspect)
	host.add_child(bg)
	return bg


func _sync_shader_palette(bg: ColorRect, top_c: Color, bot_c: Color, rim_c: Color, accent_c: Color, glow_c: Color, selected_glow: float = 0.0) -> void:
	if bg == null or not is_instance_valid(bg) or not (bg.material is ShaderMaterial):
		return
	var mat := bg.material as ShaderMaterial
	mat.set_shader_parameter("base_top", top_c)
	mat.set_shader_parameter("base_bot", bot_c)
	mat.set_shader_parameter("gold_rim", rim_c)
	mat.set_shader_parameter("elem_accent", accent_c)
	mat.set_shader_parameter("glow_col", glow_c)
	mat.set_shader_parameter("selected_glow", selected_glow)
	if bg.size.x > 4.0 and bg.size.y > 4.0:
		mat.set_shader_parameter("rect_aspect", Vector2(bg.size.x / maxf(bg.size.y, 1.0), 1.0))


func _make_empty_box() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


func apply_kingdom_theme() -> void:
	var kp: Dictionary = UITheme.get_kingdom_colors()
	var top_glass := Color(kp["pill_bg"], 0.94)
	var bot_glass := Color(kp["track_bg"], 0.96)
	var gold_c: Color = kp.get("modal_frame", UITheme.COL_PEARL_GOLD)
	var elem_c: Color = kp.get("pill_border", UITheme.COL_AQUA_GLASS)
	var fill_c: Color = kp.get("fill_bg", Color("#2CE5AC"))

	# Top HUD dimensional bevels
	_sync_shader_palette(_moves_bg, top_glass.lightened(0.06), bot_glass, gold_c, elem_c, fill_c)
	_sync_shader_palette(_lvl_top_bg, top_glass.lightened(0.10), bot_glass, gold_c, elem_c, fill_c)
	_sync_shader_palette(_lvl_pill_bg, top_glass, bot_glass, gold_c, elem_c, fill_c)
	_sync_shader_palette(_streak_bg, top_glass, bot_glass, gold_c, elem_c, fill_c)
	_sync_shader_palette(_coins_bg, top_glass.lightened(0.08), bot_glass, gold_c, gold_c.lightened(0.16), fill_c)

	if _streak_conduit != null:
		_streak_conduit.color = Color(gold_c.r, gold_c.g, gold_c.b, 0.58)

	if _progress_track != null:
		_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(kp["track_bg"], 0.96), Color(gold_c, 0.65), 11, 1))
	if _progress_fill != null:
		_progress_fill.add_theme_stylebox_override("panel", _make_empty_box())
	if _progress_fill_bg != null:
		var m_top: Color = Color(fill_c).lightened(0.24)
		var m_bot: Color = Color(fill_c).darkened(0.22)
		_sync_shader_palette(_progress_fill_bg, m_top, m_bot, gold_c, kp.get("fill_border", Color.WHITE), Color("#FFF6B8"))

	if _tutorial_card != null:
		_tutorial_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["modal_mid"], kp["modal_border"], 22, 2, 6))
	if _hammer_banner_card != null:
		_hammer_banner_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["pill_bg"], gold_c, 20, 2, 6))
	if _hammer_prompt_lbl != null:
		_hammer_prompt_lbl.add_theme_color_override("font_color", kp["body_offwhite"])
	if _hammer_cancel_btn != null:
		UITheme.style_button(_hammer_cancel_btn, "coral", 14, 13)
	if _rescue_pill != null:
		_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["pill_bg"], gold_c, 16, 2, 4))
	if _rescue_lbl != null:
		_rescue_lbl.add_theme_color_override("font_color", kp["body_offwhite"])
	if _rescue_count_lbl != null:
		_rescue_count_lbl.add_theme_color_override("font_color", kp["heading_accent"])
	if _tut_heading_lbl != null:
		_tut_heading_lbl.add_theme_color_override("font_color", kp["heading_accent"])
	if _tutorial_lbl != null:
		_tutorial_lbl.add_theme_color_override("font_color", kp["body_offwhite"])

	if _dock_panel != null:
		_dock_panel.add_theme_stylebox_override("panel", _make_empty_box())
	_sync_shader_palette(
		_dock_backdrop,
		Color(kp["dock_bg"], 0.93),
		Color((kp["track_bg"] as Color).darkened(0.22), 0.97),
		gold_c,
		elem_c,
		fill_c
	)
	if _gear_btn != null:
		UITheme.style_button(_gear_btn, "light_circle", 29, 14)

	update_economy()


func set_booster_selected(kind: String) -> void:
	_booster_selected_kind = kind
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
	var is_tablet := vis.x >= 680.0
	var is_narrow := vis.x < 420.0

	if _moves_pill != null:
		_moves_pill.custom_minimum_size = Vector2(114.0, 68.0) if is_tablet else (Vector2(82.0, 56.0) if is_narrow else Vector2(96.0, 62.0))
	if _moves_lbl != null:
		_moves_lbl.add_theme_font_size_override("font_size", 28 if is_tablet else (23 if is_narrow else 26))

	var lvl_w: float = clampf(vis.x * 0.34, 120.0, 232.0)
	if _lvl_pill != null:
		_lvl_pill.custom_minimum_size = Vector2(lvl_w, 34.0 if is_tablet else 31.0)
	if _lvl_top_pill != null:
		_lvl_top_pill.custom_minimum_size = Vector2(clampf(lvl_w * 0.66, 98.0, 152.0), 28.0 if is_tablet else 26.0)
	if _progress_track != null:
		_progress_track.custom_minimum_size = Vector2(clampf(vis.x * 0.30, 104.0, 210.0), 22.0 if is_tablet else 20.0)

	var right_w: float = clampf(vis.x * 0.24, 102.0, 146.0)
	if _coins_btn != null:
		_coins_btn.custom_minimum_size = Vector2(right_w, 36.0 if is_tablet else 34.0)
	if _streak_pill != null:
		_streak_pill.custom_minimum_size = Vector2(right_w, 28.0 if is_tablet else 26.0)
	if _tutorial_card != null:
		_tutorial_card.custom_minimum_size.x = clampf(vis.x * 0.84, 290.0, 480.0)
	if _hammer_banner_card != null:
		_hammer_banner_card.custom_minimum_size.x = clampf(vis.x * 0.86, 300.0, 460.0)

	# Compact bottom toolbar with 5 evenly balanced controls (Settings + 4 Boosters)
	var m := UITheme.get_safe_margins(get_viewport())
	var dock_h: float = (102.0 if is_tablet else (82.0 if is_narrow else 88.0)) + float(m["bottom"])
	if _dock_panel != null:
		_dock_panel.custom_minimum_size.y = dock_h
	var dock_pad_node := _dock_panel.get_child(1) as MarginContainer if _dock_panel != null and _dock_panel.get_child_count() > 1 else null
	if dock_pad_node != null:
		var side_pad := 10 if is_narrow else (20 if is_tablet else 14)
		dock_pad_node.add_theme_constant_override("margin_left", side_pad)
		dock_pad_node.add_theme_constant_override("margin_right", side_pad)
	if _dock_row != null:
		_dock_row.add_theme_constant_override("separation", 4 if is_narrow else (10 if is_tablet else 6))
	var gear_sz: float = 66.0 if is_tablet else (50.0 if is_narrow else 58.0)
	if _gear_btn != null:
		_gear_btn.custom_minimum_size = Vector2(gear_sz, gear_sz)
	var b_w: float = 96.0 if is_tablet else (58.0 if is_narrow else 78.0)
	var b_h: float = 68.0 if is_tablet else (56.0 if is_narrow else 64.0)
	var ic_sz: float = 42.0 if is_tablet else (32.0 if is_narrow else 38.0)
	for kind in _booster_btns.keys():
		var btn := _booster_btns[kind] as Button
		if btn != null:
			btn.custom_minimum_size = Vector2(b_w, b_h)
			btn.size = Vector2(b_w, b_h)
		var slot := btn.get_parent() as Control if btn != null else null
		if slot != null:
			slot.custom_minimum_size = Vector2(b_w + 5.0, b_h + 6.0)
			slot.size = Vector2(b_w + 5.0, b_h + 6.0)
		var lock_ic := _booster_locks.get(kind) as Control
		if lock_ic != null:
			lock_ic.position = Vector2(b_w - 14.0, -3.0)
		var bp := _booster_badge_pills.get(kind) as Control
		if bp != null:
			bp.position = Vector2(b_w - 36.0, b_h - 19.0)
			bp.custom_minimum_size = Vector2(40.0 if is_narrow else 44.0, 20.0)
		var ic := _booster_icons.get(kind) as Control
		if ic != null:
			ic.custom_minimum_size = Vector2(ic_sz, ic_sz)

	for bg in [_moves_bg, _lvl_top_bg, _lvl_pill_bg, _streak_bg, _coins_bg, _dock_backdrop, _progress_fill_bg]:
		if bg != null and is_instance_valid(bg) and bg.material is ShaderMaterial and bg.size.x > 4.0:
			(bg.material as ShaderMaterial).set_shader_parameter("rect_aspect", Vector2(bg.size.x / maxf(bg.size.y, 1.0), 1.0))
	for bg_b in _booster_bgs.values():
		var bgr := bg_b as ColorRect
		if bgr != null and is_instance_valid(bgr) and bgr.material is ShaderMaterial:
			(bgr.material as ShaderMaterial).set_shader_parameter("rect_aspect", Vector2(b_w / maxf(b_h, 1.0), 1.0))


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 4)
	_bottom_margin.add_theme_constant_override("margin_bottom", 0)
	_apply_responsive_sizes()


func get_board_play_rect() -> Rect2:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0 or vis.y <= 1.0:
		vis = Vector2(540.0, 960.0)
	var m := UITheme.get_safe_margins(get_viewport())
	var top_y := float(m["top"]) + (128.0 if _has_rescue_objective else 96.0)
	var is_tablet := vis.x >= 680.0
	var is_narrow := vis.x < 420.0
	var dock_h: float = (102.0 if is_tablet else (82.0 if is_narrow else 88.0)) + float(m["bottom"])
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
		_moves_lbl.add_theme_color_override("font_color", Color("#FFFFF6"))

	_level_lbl.text = tr("Level %d") % lvl_num
	_goal_lbl.text = "%d/%d" % [cleared, total]
	var pct := clampf(float(cleared) / float(total), 0.0, 1.0)
	var track_w := maxf(_progress_track.size.x - 4.0, 108.0)
	var target_w := 0.0 if pct <= 0.001 else maxf(track_w * pct, 20.0)
	var tw := create_tween()
	tw.tween_property(_progress_fill, "size:x", target_w, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _progress_fill_bg != null and _progress_fill_bg.material is ShaderMaterial:
		(_progress_fill_bg.material as ShaderMaterial).set_shader_parameter("fill_pct", pct)

	if cleared > _last_cleared and _last_cleared >= 0:
		_progress_track.pivot_offset = _progress_track.size * 0.5
		var ptw := create_tween()
		ptw.tween_property(_progress_track, "scale", Vector2(1.07, 1.10), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ptw.tween_property(_progress_track, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD)
		if _progress_fill_bg != null and _progress_fill_bg.material is ShaderMaterial:
			var pmat := _progress_fill_bg.material as ShaderMaterial
			if _prog_flash_tw != null and _prog_flash_tw.is_valid():
				_prog_flash_tw.kill()
			pmat.set_shader_parameter("flash_boost", 1.0)
			_prog_flash_tw = create_tween()
			_prog_flash_tw.tween_method(func(v: float) -> void: pmat.set_shader_parameter("flash_boost", v), 1.0, 0.0, 0.42)
	_last_cleared = cleared

	for i in range(_streak_gems.size()):
		var gem: TextureRect = _streak_gems[i]
		var active := i < streak
		gem.texture = _tex_streak_on if active else _tex_streak_off
		gem.modulate = Color.WHITE if active else Color(0.84, 0.90, 0.98, 0.78)
		if active and _last_streak >= 0 and i >= _last_streak:
			gem.pivot_offset = gem.size * 0.5
			var gtw := create_tween()
			gtw.tween_property(gem, "scale", Vector2(1.32, 1.32), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			gtw.tween_property(gem, "scale", Vector2.ONE, 0.16)
	_last_streak = streak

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
		top_vbox_node.add_theme_constant_override("separation", 8 if enabled else 20)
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
			_rescue_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp_r["pill_bg"], kp_r.get("modal_frame", kp_r["pill_border"]), 16, 2, 4))


func update_economy() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	var coins: int = int(gm.call("get_coins"))
	var b_cost: int = int(gm.get("BOOSTER_COIN_COST")) if gm.get("BOOSTER_COIN_COST") != null else 1200
	_coins_lbl.text = str(coins)
	var kp: Dictionary = UITheme.get_kingdom_colors()
	var gold_c: Color = kp.get("modal_frame", UITheme.COL_PEARL_GOLD)
	var elem_c: Color = kp.get("pill_border", UITheme.COL_AQUA_GLASS)
	var fill_c: Color = kp.get("fill_bg", Color("#2CE5AC"))

	for kind in ["link", "lightbulb", "compass", "hammer"]:
		var unlocked: bool = gm.call("is_booster_unlocked", kind)
		var charges: int = int(gm.call("get_booster_charges", kind))
		var affordable: bool = unlocked and (charges > 0 or coins >= b_cost)
		var is_sel: bool = unlocked and (_booster_selected_kind == kind)
		var lock_ic: TextureRect = _booster_locks.get(kind)
		var badge: Label = _booster_badges.get(kind)
		var badge_pill: PanelContainer = _booster_badge_pills.get(kind)
		var btn: Button = _booster_btns.get(kind)
		var bg: ColorRect = _booster_bgs.get(kind)
		var b_ic: TextureRect = _booster_icons.get(kind)

		if bg != null:
			if not unlocked:
				_sync_shader_palette(bg, Color(kp["sq_locked_bg"]).lightened(0.10), Color(kp["track_bg"], 0.94), Color(gold_c, 0.55), Color(elem_c, 0.40), elem_c, 0.0)
			elif is_sel:
				_sync_shader_palette(bg, Color(kp["blue_top"]).lightened(0.06), Color(kp["pill_bg"]), Color("#FFE88A"), Color("#86FFE0"), Color("#4AF7B6"), 1.0)
			elif charges > 0:
				_sync_shader_palette(bg, Color(kp["pill_bg"]).lightened(0.16), Color(kp["track_bg"]).lightened(0.05), gold_c, elem_c, fill_c, 0.52)
			elif affordable:
				_sync_shader_palette(bg, Color(kp["pill_bg"], 0.95), Color(kp["track_bg"], 0.96), gold_c.darkened(0.10), elem_c, fill_c, 0.16)
			else:
				_sync_shader_palette(bg, Color(kp["sq_locked_bg"], 0.90), Color(kp["track_bg"], 0.94), Color("#7F8C9B"), Color("#4B6378"), elem_c, 0.0)

		if btn != null:
			btn.disabled = false
			btn.modulate = Color.WHITE if (unlocked and affordable) else (Color(0.84, 0.88, 0.96, 0.88) if unlocked else Color(0.76, 0.82, 0.90, 0.78))
		if b_ic != null:
			b_ic.modulate = Color.WHITE if unlocked else Color(0.72, 0.78, 0.88, 0.72)
		if lock_ic != null:
			lock_ic.visible = not unlocked
		if badge_pill != null:
			badge_pill.visible = unlocked
		if badge != null:
			if unlocked and charges > 0:
				badge.text = "x%d" % charges
				badge.add_theme_color_override("font_color", Color("#FFFFFF"))
				badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#12B878"), Color("#94FFCE"), 9, 1))
			elif unlocked and affordable:
				badge.text = str(b_cost)
				badge.add_theme_color_override("font_color", Color("#341800"))
				badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_GOLD, UITheme.COL_GOLD_TOP, 9, 1))
			elif unlocked:
				badge.text = str(b_cost)
				badge.add_theme_color_override("font_color", Color("#D8E2EE"))
				badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#2D3B4A"), Color("#7B8FA4"), 9, 1))


func set_tutorial_banner(show_banner: bool, heading: String, body: String) -> void:
	if tutorial_forward_target != null and is_instance_valid(tutorial_forward_target) and tutorial_forward_target.has_method("set_tutorial_banner"):
		tutorial_forward_target.call("set_tutorial_banner", show_banner, heading, body)
		return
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
	if tutorial_forward_target != null and is_instance_valid(tutorial_forward_target) and tutorial_forward_target.has_method("set_focus_dim"):
		tutorial_forward_target.call("set_focus_dim", active, immediate)
		return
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
	var empty_sb := _make_empty_box()

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_vbox)

	# --- TOP HUD ---
	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_theme_constant_override("margin_left", 10)
	_top_margin.add_theme_constant_override("margin_right", 10)
	_top_margin.add_theme_constant_override("margin_top", 8)
	root_vbox.add_child(_top_margin)

	var top_vbox := VBoxContainer.new()
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_theme_constant_override("separation", 20)
	_top_margin.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_vbox.add_child(top_row)
	_top_row = top_row

	# 1. Prominent Beveled Moves Crest (left)
	_moves_pill = PanelContainer.new()
	_moves_pill.custom_minimum_size = Vector2(96, 62)
	_moves_pill.add_theme_stylebox_override("panel", empty_sb)
	top_row.add_child(_moves_pill)
	_moves_bg = _add_shader_backdrop(_moves_pill, 0, 0.44, Vector2(96.0 / 62.0, 1.0))

	var moves_pad := MarginContainer.new()
	moves_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moves_pad.add_theme_constant_override("margin_left", 8)
	moves_pad.add_theme_constant_override("margin_right", 8)
	moves_pad.add_theme_constant_override("margin_top", 4)
	moves_pad.add_theme_constant_override("margin_bottom", 4)
	_moves_pill.add_child(moves_pad)

	var moves_col := VBoxContainer.new()
	moves_col.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_col.add_theme_constant_override("separation", -2)
	moves_pad.add_child(moves_col)

	var moves_top := HBoxContainer.new()
	moves_top.alignment = BoxContainer.ALIGNMENT_CENTER
	moves_top.add_theme_constant_override("separation", 5)
	moves_col.add_child(moves_top)
	moves_top.add_child(UITheme.make_icon(TEX_MOVES_ARROWS, Vector2(24, 24)))
	_moves_lbl = UITheme.make_label("50", 26, Color("#FFFFF6"), 2)
	moves_top.add_child(_moves_lbl)
	_moves_title_lbl = UITheme.make_label(tr("MOVES"), 10, UITheme.COL_PEARL_GOLD, 1)
	moves_col.add_child(_moves_title_lbl)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(left_spacer)

	# 2. Stacked Level Nameplate + Animated Elemental Progress Meter (center)
	var lvl_wrap := VBoxContainer.new()
	lvl_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lvl_wrap.add_theme_constant_override("separation", -5)
	lvl_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(lvl_wrap)

	_lvl_top_pill = PanelContainer.new()
	_lvl_top_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lvl_top_pill.custom_minimum_size = Vector2(114, 26)
	_lvl_top_pill.add_theme_stylebox_override("panel", empty_sb)
	lvl_wrap.add_child(_lvl_top_pill)
	_lvl_top_bg = _add_shader_backdrop(_lvl_top_pill, 0, 0.85, Vector2(114.0 / 26.0, 1.0))
	_level_lbl = UITheme.make_label("Level 1", 14, UITheme.COL_PEARL_WHITE, 2)
	_lvl_top_pill.add_child(_level_lbl)

	_lvl_pill = PanelContainer.new()
	_lvl_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lvl_pill.custom_minimum_size = Vector2(180, 31)
	_lvl_pill.add_theme_stylebox_override("panel", empty_sb)
	lvl_wrap.add_child(_lvl_pill)
	_lvl_pill_bg = _add_shader_backdrop(_lvl_pill, 0, 0.86, Vector2(180.0 / 31.0, 1.0))

	var lvl_pad := MarginContainer.new()
	lvl_pad.add_theme_constant_override("margin_left", 7)
	lvl_pad.add_theme_constant_override("margin_right", 7)
	lvl_pad.add_theme_constant_override("margin_top", 5)
	lvl_pad.add_theme_constant_override("margin_bottom", 5)
	_lvl_pill.add_child(lvl_pad)

	_progress_track = PanelContainer.new()
	_progress_track.custom_minimum_size = Vector2(124, 20)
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
	_progress_fill.add_theme_stylebox_override("panel", empty_sb)
	track_inner.add_child(_progress_fill)
	_progress_fill_bg = _add_shader_backdrop(_progress_fill, 1, 0.90, Vector2(4.0, 1.0))
	_progress_fill.resized.connect(func() -> void:
		if _progress_fill_bg != null and is_instance_valid(_progress_fill_bg) and _progress_fill_bg.material is ShaderMaterial:
			(_progress_fill_bg.material as ShaderMaterial).set_shader_parameter("rect_aspect", Vector2(maxf(_progress_fill.size.x, 4.0) / maxf(_progress_fill.size.y, 1.0), 1.0))
	)

	_goal_lbl = UITheme.make_label("0/6", 13, Color.WHITE, 2)
	_goal_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_progress_track.add_child(_goal_lbl)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_spacer)

	# 3. Currency Capsule + Connected 5-Gem Streak Conduit (right)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 4)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_col)

	_coins_btn = Button.new()
	_coins_btn.name = "HudCoinsButton"
	_coins_btn.custom_minimum_size = Vector2(122, 34)
	_coins_btn.focus_mode = Control.FOCUS_ALL
	_coins_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_coins_btn.add_theme_stylebox_override("normal", empty_sb)
	_coins_btn.add_theme_stylebox_override("hover", empty_sb)
	_coins_btn.add_theme_stylebox_override("pressed", empty_sb)
	_coins_btn.add_theme_stylebox_override("focus", empty_sb)
	UITheme.attach_press_bounce(_coins_btn)
	_coins_btn.pressed.connect(func() -> void: coins_pressed.emit())
	right_col.add_child(_coins_btn)
	_coins_bg = _add_shader_backdrop(_coins_btn, 0, 0.90, Vector2(122.0 / 34.0, 1.0))

	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 5)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_btn.add_child(c_row)
	c_row.add_child(UITheme.make_icon(TEX_COIN, Vector2(22, 22)))
	_coins_lbl = UITheme.make_label("1500", 15, Color.WHITE, 2)
	c_row.add_child(_coins_lbl)
	c_row.add_child(UITheme.make_icon(TEX_PLUS, Vector2(18, 18)))

	# Connected 5-Gemstone Streak Meter
	_streak_pill = PanelContainer.new()
	_streak_pill.custom_minimum_size = Vector2(122, 26)
	_streak_pill.add_theme_stylebox_override("panel", empty_sb)
	right_col.add_child(_streak_pill)
	_streak_bg = _add_shader_backdrop(_streak_pill, 0, 0.88, Vector2(122.0 / 26.0, 1.0))

	var st_pad := MarginContainer.new()
	st_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_pad.add_theme_constant_override("margin_left", 7)
	st_pad.add_theme_constant_override("margin_right", 7)
	st_pad.add_theme_constant_override("margin_top", 2)
	st_pad.add_theme_constant_override("margin_bottom", 2)
	_streak_pill.add_child(st_pad)

	var st_wrap := Control.new()
	st_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st_pad.add_child(st_wrap)

	_streak_conduit = ColorRect.new()
	_streak_conduit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_conduit.anchor_left = 0.08
	_streak_conduit.anchor_right = 0.72
	_streak_conduit.anchor_top = 0.5
	_streak_conduit.anchor_bottom = 0.5
	_streak_conduit.offset_top = -1.0
	_streak_conduit.offset_bottom = 1.0
	_streak_conduit.color = Color(UITheme.COL_PEARL_GOLD.r, UITheme.COL_PEARL_GOLD.g, UITheme.COL_PEARL_GOLD.b, 0.55)
	st_wrap.add_child(_streak_conduit)

	var st_row := HBoxContainer.new()
	st_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_theme_constant_override("separation", 3)
	st_wrap.add_child(st_row)
	for i in range(5):
		var gem := TextureRect.new()
		gem.texture = _tex_streak_off
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gem.custom_minimum_size = Vector2(15, 16)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st_row.add_child(gem)
		_streak_gems.append(gem)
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

	# Tutorial Banner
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

	# Magic Hammer Targeting Prompt Banner (shown only during active Hammer selection)
	var ham_center := CenterContainer.new()
	ham_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(ham_center)

	_hammer_banner_card = PanelContainer.new()
	_hammer_banner_card.name = "HammerTargetingBanner"
	_hammer_banner_card.visible = false
	_hammer_banner_card.custom_minimum_size = Vector2(316, 48)
	_hammer_banner_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_hammer_banner_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PILL_HUD, UITheme.COL_PEARL_GOLD, 20, 2, 6))
	ham_center.add_child(_hammer_banner_card)

	var ham_pad := MarginContainer.new()
	ham_pad.add_theme_constant_override("margin_left", 12)
	ham_pad.add_theme_constant_override("margin_right", 10)
	ham_pad.add_theme_constant_override("margin_top", 7)
	ham_pad.add_theme_constant_override("margin_bottom", 7)
	_hammer_banner_card.add_child(ham_pad)

	var ham_row := HBoxContainer.new()
	ham_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ham_row.add_theme_constant_override("separation", 10)
	ham_pad.add_child(ham_row)
	ham_row.add_child(UITheme.make_icon(TEX_BOOSTER_HAMMER, Vector2(28, 28)))
	_hammer_prompt_lbl = UITheme.make_label(tr("Tap a word to destroy it."), 15, Color.WHITE, 2, HORIZONTAL_ALIGNMENT_LEFT)
	_hammer_prompt_lbl.name = "HammerPromptLabel"
	_hammer_prompt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ham_row.add_child(_hammer_prompt_lbl)
	_hammer_cancel_btn = UITheme.make_button(tr("Cancel"), "coral", Vector2(78, 34), 13, 14)
	_hammer_cancel_btn.name = "HammerCancelButton"
	_hammer_cancel_btn.pressed.connect(func() -> void: hammer_cancel_pressed.emit())
	ham_row.add_child(_hammer_cancel_btn)

	# Board spacer
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(mid_spacer)

	# --- COMPACT KINGDOM-THEMED BOTTOM TOOLBAR (Evenly Distributed 4-Slot Layout) ---
	_bottom_margin = MarginContainer.new()
	_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.add_theme_constant_override("margin_left", 0)
	_bottom_margin.add_theme_constant_override("margin_right", 0)
	_bottom_margin.add_theme_constant_override("margin_bottom", 0)
	root_vbox.add_child(_bottom_margin)

	_dock_panel = PanelContainer.new()
	_dock_panel.custom_minimum_size = Vector2(0, 90)
	_dock_panel.add_theme_stylebox_override("panel", empty_sb)
	_bottom_margin.add_child(_dock_panel)
	_dock_backdrop = _add_shader_backdrop(_dock_panel, 2, 0.25, Vector2(6.0, 1.0))

	var dock_pad := MarginContainer.new()
	dock_pad.add_theme_constant_override("margin_left", 16)
	dock_pad.add_theme_constant_override("margin_right", 16)
	dock_pad.add_theme_constant_override("margin_top", 8)
	dock_pad.add_theme_constant_override("margin_bottom", 8)
	_dock_panel.add_child(dock_pad)

	_dock_row = HBoxContainer.new()
	_dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dock_row.add_theme_constant_override("separation", 8)
	dock_pad.add_child(_dock_row)

	# Slot 1: Settings Circular Jewel Medallion (balanced inside equal flex column)
	var gear_cell := CenterContainer.new()
	gear_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dock_row.add_child(gear_cell)

	_gear_btn = UITheme.make_button("", "light_circle", Vector2(60, 60), 14, 30)
	_gear_btn.name = "HudSettingsButton"
	_gear_btn.pressed.connect(func() -> void: settings_pressed.emit())
	gear_cell.add_child(_gear_btn)
	var gc := CenterContainer.new()
	gc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_btn.add_child(gc)
	gc.add_child(UITheme.make_icon(TEX_GEAR, Vector2(40, 40)))

	# Slots 2-5: Link | Hint | Compass | Magic Hammer — large 3D medallions with integrated price/qty pills
	var boosters := [
		{"kind": "link", "icon": TEX_BOOSTER_LINK},
		{"kind": "lightbulb", "icon": TEX_BOOSTER_HINT},
		{"kind": "compass", "icon": TEX_BOOSTER_SHUFFLE},
		{"kind": "hammer", "icon": TEX_BOOSTER_HAMMER},
	]
	for b in boosters:
		var kind: String = str(b["kind"])
		var b_cell := CenterContainer.new()
		b_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dock_row.add_child(b_cell)

		var slot := Control.new()
		slot.custom_minimum_size = Vector2(90, 70)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_cell.add_child(slot)

		var btn := Button.new()
		btn.name = "Booster_%s" % kind
		btn.custom_minimum_size = Vector2(84, 64)
		btn.size = Vector2(84, 64)
		btn.position = Vector2(0, 3)
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.add_theme_stylebox_override("disabled", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)
		UITheme.attach_press_bounce(btn)
		btn.pressed.connect(func() -> void: booster_pressed.emit(kind))
		slot.add_child(btn)

		var bg_plate := _add_shader_backdrop(btn, 4, 0.36, Vector2(84.0 / 64.0, 1.0))

		var bc_center := CenterContainer.new()
		bc_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bc_center.offset_bottom = -6.0
		bc_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(bc_center)
		var b_ic := UITheme.make_icon(str(b["icon"]), Vector2(38, 38))
		bc_center.add_child(b_ic)

		var lock_ic := UITheme.make_icon(TEX_LOCK, Vector2(22, 22))
		lock_ic.position = Vector2(70, -2)
		slot.add_child(lock_ic)

		var badge_pill := PanelContainer.new()
		badge_pill.visible = false
		badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_pill.position = Vector2(44, 46)
		badge_pill.custom_minimum_size = Vector2(44, 20)
		badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#12B878"), Color("#94FFCE"), 9, 1))
		slot.add_child(badge_pill)

		var badge := UITheme.make_label("x1", 11, Color.WHITE, 1)
		badge_pill.add_child(badge)

		_booster_btns[kind] = btn
		_booster_bgs[kind] = bg_plate
		_booster_icons[kind] = b_ic
		_booster_badges[kind] = badge
		_booster_badge_pills[kind] = badge_pill
		_booster_locks[kind] = lock_ic


func set_hammer_targeting(active: bool) -> void:
	if _hammer_banner_card == null:
		return
	if _hammer_banner_tween != null and _hammer_banner_tween.is_valid():
		_hammer_banner_tween.kill()
	if not active:
		_hammer_banner_card.visible = false
		return
	if _hammer_prompt_lbl != null:
		_hammer_prompt_lbl.text = tr("Tap a word to destroy it.")
	if _hammer_cancel_btn != null:
		_hammer_cancel_btn.text = tr("Cancel")
	_hammer_banner_card.visible = true
	_hammer_banner_card.modulate.a = 0.0
	_hammer_banner_card.scale = Vector2(0.92, 0.92)
	_hammer_banner_card.pivot_offset = _hammer_banner_card.size * 0.5
	_hammer_banner_tween = create_tween().set_parallel(true)
	_hammer_banner_tween.tween_property(_hammer_banner_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hammer_banner_tween.tween_property(_hammer_banner_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
