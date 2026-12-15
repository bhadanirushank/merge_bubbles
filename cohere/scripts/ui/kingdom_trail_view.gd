class_name KingdomTrailView
extends Control

## Layer B — Virtualized Global Adventure Trail spanning all 2,350 levels across 30 territories.
## Uses fixed node/section pools (24 MapLevelNodes, 6 MapTreasureNodes, 4 Territory backdrops)
## + O(log T) binary search + bounded LRU texture cache + off-screen animation suspension.

signal back_to_world_pressed
signal level_preview_requested(level_index: int)
signal treasure_claim_requested(treasure_id: String, world_pos: Vector2)

const ROW_H := 108.0
const HEADER_H := 124.0
const SECTION_PAD_TOP := 22.0
const SECTION_PAD_BOT := 66.0
const NODE_POOL_SIZE := 24
const TREASURE_POOL_SIZE := 6
const TERR_POOL_SIZE := 4
const MAP_ENV_SHADER := preload("res://shaders/map_env.gdshader")
const TRAIL_PATH_SHADER := preload("res://shaders/map_trail_path.gdshader")
const SECTION_BG_SHADER := preload("res://shaders/map_section_bg.gdshader")

var _gm: Node
var _kingdom_filter: String = "all" # "all" | "ocean" | "fire" | "ice" | "heaven"
var _segments: Array[Dictionary] = [] # Ordered top-to-bottom (highest level first)
var _seg_by_terr: Dictionary = {}
var _total_height: float = 1000.0
var _scroll_y: float = 0.0
var _scroll_vel: float = 0.0
var _dragging_scroll: bool = false
var _drag_last_y: float = 0.0
var _drag_total_dist: float = 0.0
var _scroll_tween: Tween

var _top_margin: MarginContainer
var _viewport_area: Control
var _path_canvas: _TrailPathCanvas
var _filter_btns: Dictionary = {}
var _current_btn: Button
var _coins_lbl: Label
var _jump_overlay: Control
var _jump_list: VBoxContainer
var _unlock_banner: PanelContainer
var _unlock_lbl: Label
var _unlock_sub_lbl: Label
var _fx: ParticleManager

var _terr_pool: Array[_TerritorySection] = []
var _terr_header_pool: Array[_TerritoryHeaderCard] = []
var _node_pool: Array[MapLevelNode] = []
var _treasure_pool: Array[MapTreasureNode] = []
var _companion_shadow: Panel
var _companion: MascotDisplay
var _travel_active: bool = false
var _travel_from_lvl: int = -1
var _travel_to_lvl: int = -1
var _travel_t: float = 0.0
var _pending_celebration_lvl: int = -1
var _dirty_layout: bool = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gm = get_node_or_null("/root/GameManager")
	if _gm != null:
		_gm.connect("coins_changed", Callable(self, "_on_state_updated"))
		_gm.connect("progression_changed", Callable(self, "_on_state_updated"))
		_gm.connect("theme_changed", Callable(self, "_on_theme_updated"))
		_gm.connect("map_state_changed", Callable(self, "_on_state_updated"))
	_build_ui()
	_rebuild_segments("all")
	resized.connect(func() -> void:
		_dirty_layout = true
		call_deferred("_sync_visible")
	)
	call_deferred("scroll_to_level", _get_current_level_num(), true)


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	if _top_margin != null:
		_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 4)
	_dirty_layout = true
	_sync_visible()


func open_with_state(kingdom_filter: String = "all", focus_level: int = -1, celebrate_from: int = -1) -> void:
	var target_filter := kingdom_filter if kingdom_filter in ["all", "ocean", "fire", "ice", "heaven"] else "all"
	_rebuild_segments(target_filter)
	var cur_lvl := _get_current_level_num()
	var target_lvl := focus_level if focus_level >= 1 else cur_lvl
	if _gm != null:
		var m_state: Dictionary = _gm.call("get_map_state")
		if focus_level < 1 and int(m_state.get("last_scroll_level", 0)) >= 1:
			target_lvl = int(m_state["last_scroll_level"])
	scroll_to_level(target_lvl, true)
	refresh()

	if celebrate_from >= 1 and celebrate_from < cur_lvl:
		_start_companion_travel(celebrate_from, cur_lvl)
	_check_unseen_territory_unlock()


func set_kingdom_filter(kingdom_filter: String) -> void:
	var f := kingdom_filter if kingdom_filter in ["all", "ocean", "fire", "ice", "heaven"] else "all"
	if f == _kingdom_filter and not _segments.is_empty():
		return
	_rebuild_segments(f)
	var cur_lvl := _get_current_level_num()
	var target := cur_lvl
	if f != "all":
		var terrs := MapCatalog.get_territories_for_kingdom(f)
		if not terrs.is_empty():
			var in_f := false
			for t in terrs:
				if cur_lvl >= int(t["start_level"]) and cur_lvl <= int(t["end_level"]):
					in_f = true
					break
			if not in_f:
				target = int(terrs[0]["start_level"])
	scroll_to_level(target, true)
	refresh()


func refresh() -> void:
	if _gm == null:
		_gm = get_node_or_null("/root/GameManager")
	if _gm != null:
		if _coins_lbl != null:
			_coins_lbl.text = str(_gm.call("get_coins"))
		if _current_btn != null:
			_current_btn.text = tr("Lvl %d") % _get_current_level_num()
	for kf in _filter_btns.keys():
		var btn: Button = _filter_btns[kf]
		var sel: bool = (str(kf) == _kingdom_filter)
		UITheme.style_button(btn, "aqua" if sel else "violet", 12, 14)
	_sync_companion_identity()
	_sync_visible()


func get_active_pool_counts() -> Dictionary:
	var vis_nodes := 0
	for n in _node_pool:
		if n.visible:
			vis_nodes += 1
	var vis_terr := 0
	for ts in _terr_pool:
		if ts.visible:
			vis_terr += 1
	var vis_tr := 0
	for tr in _treasure_pool:
		if tr.visible:
			vis_tr += 1
	return {
		"total_node_pool": _node_pool.size(),
		"visible_nodes": vis_nodes,
		"visible_territories": vis_terr,
		"visible_treasures": vis_tr,
	}


func get_node_for_level(level_num: int) -> MapLevelNode:
	for n in _node_pool:
		if n.visible and n.level_num == level_num:
			return n
	return null


func scroll_to_level(level_num: int, immediate: bool = false) -> void:
	var clamped := clampi(level_num, 1, MapCatalog.TOTAL_CAMPAIGN_LEVELS)
	var vp_h := _get_vp_size().y
	var target_world_y := _get_level_world_pos(clamped).y
	var desired_scroll := clampf(target_world_y - vp_h * 0.52, 0.0, _max_scroll())
	_scroll_vel = 0.0
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	if immediate or not is_inside_tree():
		_scroll_y = desired_scroll
		_sync_visible()
	else:
		_scroll_tween = create_tween()
		_scroll_tween.tween_method(func(val: float) -> void:
			_scroll_y = val
			_sync_visible()
		, _scroll_y, desired_scroll, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _get_current_level_num() -> int:
	if _gm != null:
		return clampi(int(_gm.call("get_current_level_number")), 1, MapCatalog.TOTAL_CAMPAIGN_LEVELS)
	return 1


func _on_state_updated(_a: Variant = null) -> void:
	refresh()


func _on_theme_updated(_tid: String = "") -> void:
	_sync_companion_identity()
	_sync_visible()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#051625")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Virtualized Scroll Viewport
	_viewport_area = Control.new()
	_viewport_area.name = "TrailViewport"
	_viewport_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_area.clip_contents = true
	_viewport_area.gui_input.connect(_on_trail_gui_input)
	add_child(_viewport_area)

	# 1. Pooled Territory Backdrops (backmost)
	for i in TERR_POOL_SIZE:
		var ts := _TerritorySection.new()
		ts.visible = false
		_viewport_area.add_child(ts)
		_terr_pool.append(ts)

	# 2. Continuous Physical Winding Path Canvas (underneath Territory Headers & 3D Pedestals!)
	_path_canvas = _TrailPathCanvas.new()
	_path_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_path_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_canvas.z_index = 2
	_viewport_area.add_child(_path_canvas)

	# 2B. Pooled Territory Banner Cards (sits cleanly ABOVE the path ribbon so road never crosses text!)
	for i in TERR_POOL_SIZE:
		var hc := _TerritoryHeaderCard.new()
		hc.visible = false
		hc.z_index = 3
		_viewport_area.add_child(hc)
		_terr_header_pool.append(hc)

	# 3. Pooled Treasure Chest Nodes
	for i in TREASURE_POOL_SIZE:
		var tr := MapTreasureNode.new()
		tr.visible = false
		tr.z_index = 4
		tr.treasure_selected.connect(func(tid: String) -> void:
			if _drag_total_dist > 10.0:
				return
			treasure_claim_requested.emit(tid, tr.global_position + tr.size * 0.5)
		)
		_viewport_area.add_child(tr)
		_treasure_pool.append(tr)

	# 4. Pooled 3D Playable Pedestals (above path strip!)
	for i in NODE_POOL_SIZE:
		var ln := MapLevelNode.new()
		ln.visible = false
		ln.z_index = 5
		ln.level_selected.connect(func(l_idx: int) -> void:
			if _drag_total_dist > 10.0:
				return
			if _gm != null:
				_gm.call("set_last_map_position", l_idx + 1, _kingdom_filter)
			level_preview_requested.emit(l_idx)
		)
		_viewport_area.add_child(ln)
		_node_pool.append(ln)

	# 5. Live Animated Traveling Mascot Companion + Ground Contact Shadow
	_companion_shadow = Panel.new()
	_companion_shadow.name = "TrailCompanionShadow"
	_companion_shadow.visible = false
	_companion_shadow.z_index = 7
	_companion_shadow.size = Vector2(54, 18)
	_companion_shadow.pivot_offset = Vector2(27, 9)
	_companion_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csh := StyleBoxFlat.new()
	csh.bg_color = Color(0.01, 0.04, 0.08, 0.42)
	csh.set_corner_radius_all(12)
	_companion_shadow.add_theme_stylebox_override("panel", csh)
	_viewport_area.add_child(_companion_shadow)

	_companion = MascotDisplay.new()
	_companion.name = "TrailCompanionMascot"
	_companion.visible = false
	_companion.z_index = 8
	_companion.mouse_filter = Control.MOUSE_FILTER_PASS
	_companion.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_companion.play_state(&"Happy")
	)
	_viewport_area.add_child(_companion)
	_sync_companion_identity()

	_fx = ParticleManager.new()
	_fx.name = "TrailFX"
	_fx.z_index = 20
	add_child(_fx)

	# Compact Floating Translucent Top Navigation & Kingdom Filter Bar
	var hud_vbox := VBoxContainer.new()
	hud_vbox.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_vbox.z_index = 15
	add_child(hud_vbox)

	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_theme_constant_override("margin_left", 8)
	_top_margin.add_theme_constant_override("margin_right", 8)
	_top_margin.add_theme_constant_override("margin_top", 6)
	hud_vbox.add_child(_top_margin)

	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.03, 0.12, 0.21, 0.78), Color("#5CE8DF", 0.90), 18, 2, 5))
	_top_margin.add_child(header_panel)

	var hdr_pad := MarginContainer.new()
	hdr_pad.add_theme_constant_override("margin_left", 7)
	hdr_pad.add_theme_constant_override("margin_right", 7)
	hdr_pad.add_theme_constant_override("margin_top", 5)
	hdr_pad.add_theme_constant_override("margin_bottom", 6)
	header_panel.add_child(hdr_pad)

	var hdr_col := VBoxContainer.new()
	hdr_col.add_theme_constant_override("separation", 4)
	hdr_pad.add_child(hdr_col)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 5)
	hdr_col.add_child(row1)

	var back_btn := UITheme.make_button("< World", "violet", Vector2(78, 32), 12, 14)
	back_btn.name = "TrailBackWorldButton"
	back_btn.pressed.connect(func() -> void:
		if _gm != null:
			_gm.call("set_last_map_position", _center_visible_level(), _kingdom_filter)
		back_to_world_pressed.emit()
	)
	row1.add_child(back_btn)

	_current_btn = UITheme.make_button("Lvl 1", "framed_green", Vector2(92, 32), 12, 16)
	_current_btn.name = "TrailJumpCurrentButton"
	_current_btn.pressed.connect(func() -> void:
		if _kingdom_filter != "all":
			_rebuild_segments("all")
			refresh()
		scroll_to_level(_get_current_level_num(), false)
	)
	row1.add_child(_current_btn)

	var jump_btn := UITheme.make_button("Territories", "aqua", Vector2(98, 32), 12, 14)
	jump_btn.name = "TrailJumpTerritoryButton"
	jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jump_btn.pressed.connect(_open_jump_picker)
	row1.add_child(jump_btn)

	var coin_pill := PanelContainer.new()
	coin_pill.custom_minimum_size = Vector2(74, 32)
	coin_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.04, 0.16, 0.27, 0.90), Color("#FFD96A"), 14, 1, 2))
	row1.add_child(coin_pill)
	var cr := HBoxContainer.new()
	cr.alignment = BoxContainer.ALIGNMENT_CENTER
	cr.add_theme_constant_override("separation", 4)
	coin_pill.add_child(cr)
	cr.add_child(UITheme.make_icon("res://assets/textures/icon_coin.png", Vector2(15, 15)))
	_coins_lbl = UITheme.make_label("1500", 12, UITheme.COL_PEARL_GOLD, 1)
	cr.add_child(_coins_lbl)

	# Compact segmented elemental filter bar
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 4)
	hdr_col.add_child(row2)
	for fspec in [
		{"id": "all", "label": "All (30)"},
		{"id": "ocean", "label": "Ocean"},
		{"id": "fire", "label": "Fire"},
		{"id": "ice", "label": "Ice"},
		{"id": "heaven", "label": "Heaven"},
	]:
		var fid := str(fspec["id"])
		var fb := UITheme.make_button(str(fspec["label"]), "violet", Vector2(64, 24), 11, 10)
		fb.name = "FilterBtn_%s" % fid
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func() -> void: set_kingdom_filter(fid))
		row2.add_child(fb)
		_filter_btns[fid] = fb

	# Territory Unlock Celebration Banner (hidden by default)
	_unlock_banner = PanelContainer.new()
	_unlock_banner.name = "TerritoryUnlockBanner"
	_unlock_banner.visible = false
	_unlock_banner.custom_minimum_size = Vector2(310, 0)
	_unlock_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_unlock_banner.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#124A42", 0.96), Color("#FFE066"), 20, 3, 8))
	hud_vbox.add_child(_unlock_banner)
	var ub_pad := MarginContainer.new()
	ub_pad.add_theme_constant_override("margin_left", 16)
	ub_pad.add_theme_constant_override("margin_right", 16)
	ub_pad.add_theme_constant_override("margin_top", 8)
	ub_pad.add_theme_constant_override("margin_bottom", 8)
	_unlock_banner.add_child(ub_pad)
	var ub_col := VBoxContainer.new()
	ub_col.alignment = BoxContainer.ALIGNMENT_CENTER
	ub_pad.add_child(ub_col)
	_unlock_lbl = UITheme.make_label("New Territory Unlocked!", 16, UITheme.COL_PEARL_GOLD, 2)
	ub_col.add_child(_unlock_lbl)
	_unlock_sub_lbl = UITheme.make_label("Lost Atlantis", 13, Color.WHITE, 1)
	ub_col.add_child(_unlock_sub_lbl)

	_build_jump_picker()


func _build_jump_picker() -> void:
	_jump_overlay = Control.new()
	_jump_overlay.name = "TerritoryJumpPicker"
	_jump_overlay.visible = false
	_jump_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_jump_overlay.z_index = 30
	add_child(_jump_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.10, 0.72)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_jump_overlay.visible = false
	)
	_jump_overlay.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jump_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 520)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#082438"), Color("#4CE4DC"), 22, 3, 10))
	cc.add_child(card)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	card.add_child(pad)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pad.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var t_lbl := UITheme.make_label("All 30 Territories", 19, UITheme.COL_PEARL_GOLD, 2)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr.add_child(t_lbl)
	var cb := UITheme.make_button("X", "coral", Vector2(36, 36), 14, 18)
	cb.pressed.connect(func() -> void: _jump_overlay.visible = false)
	hdr.add_child(cb)

	var scr := ScrollContainer.new()
	scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scr)
	_jump_list = VBoxContainer.new()
	_jump_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_jump_list.add_theme_constant_override("separation", 6)
	scr.add_child(_jump_list)


func _open_jump_picker() -> void:
	for ch in _jump_list.get_children():
		ch.queue_free()
	var active_terrs := MapCatalog.get_territories_for_kingdom(_kingdom_filter)
	for t in active_terrs:
		var tid := str(t["id"])
		var unlocked := _gm == null or bool(_gm.call("is_theme_unlocked", tid))
		var sl := int(t["start_level"])
		var el := int(t["end_level"])
		var km := str(t["kingdom"]).capitalize()
		var btn := UITheme.make_button(
			"%s (%s) • Lvl %d–%d" % [str(t["name"]), km, sl, el],
			"aqua" if unlocked else "violet",
			Vector2(0, 42), 13, 14
		)
		btn.pressed.connect(func() -> void:
			_jump_overlay.visible = false
			scroll_to_level(sl, false)
		)
		_jump_list.add_child(btn)
	_jump_overlay.visible = true


func _rebuild_segments(kingdom_filter: String) -> void:
	_kingdom_filter = kingdom_filter
	_segments.clear()
	_seg_by_terr.clear()
	var terrs := MapCatalog.get_territories_for_kingdom(kingdom_filter)
	# Order segments TOP = highest level territory -> BOTTOM = lowest level territory
	var cur_y := 112.0
	for idx in range(terrs.size() - 1, -1, -1):
		var t: Dictionary = terrs[idx]
		var sl: int = int(t["start_level"])
		var el: int = int(t["end_level"])
		var count: int = el - sl + 1
		var seg_h: float = SECTION_PAD_TOP + HEADER_H + float(count) * ROW_H + SECTION_PAD_BOT
		var seg := {
			"terr": t,
			"id": str(t["id"]),
			"start_level": sl,
			"end_level": el,
			"y_top": cur_y,
			"y_bottom": cur_y + seg_h,
			"height": seg_h,
		}
		_segments.append(seg)
		_seg_by_terr[str(t["id"])] = seg
		cur_y += seg_h
	_total_height = maxf(cur_y + 40.0, 960.0)


func _get_vp_size() -> Vector2:
	var vis := _viewport_area.size if _viewport_area != null else size
	if vis.x <= 1.0 or vis.y <= 1.0:
		return Vector2(540.0, 960.0)
	return vis


func _max_scroll() -> float:
	return maxf(_total_height - _get_vp_size().y, 0.0)


func _get_level_x(level_num: int, vp_w: float) -> float:
	var amp := clampf(vp_w * 0.23, 72.0, 146.0)
	var s1 := sin(float(level_num) * 0.68) * 0.78
	var s2 := sin(float(level_num) * 0.31 + 1.15) * 0.28
	return clampf(vp_w * 0.5 + (s1 + s2) * amp, 78.0, vp_w - 78.0)


func _get_level_world_pos(level_num: int) -> Vector2:
	var vp_w := _get_vp_size().x
	var seg := _find_segment_for_level(level_num)
	if seg.is_empty():
		return Vector2(vp_w * 0.5, 200.0)
	var sl: int = int(seg["start_level"])
	var yb: float = float(seg["y_bottom"])
	var local_idx := level_num - sl
	var y := yb - SECTION_PAD_BOT - ROW_H * 0.5 - float(local_idx) * ROW_H
	return Vector2(_get_level_x(level_num, vp_w), y)


func _find_segment_for_level(level_num: int) -> Dictionary:
	for seg in _segments:
		if level_num >= int(seg["start_level"]) and level_num <= int(seg["end_level"]):
			return seg
	return _segments[_segments.size() - 1] if not _segments.is_empty() else {}


func _center_visible_level() -> int:
	var mid_y := _scroll_y + _get_vp_size().y * 0.5
	for seg in _segments:
		if mid_y >= float(seg["y_top"]) and mid_y <= float(seg["y_bottom"]):
			var sl: int = int(seg["start_level"])
			var el: int = int(seg["end_level"])
			var yb: float = float(seg["y_bottom"])
			var est := sl + int(round((yb - SECTION_PAD_BOT - ROW_H * 0.5 - mid_y) / ROW_H))
			return clampi(est, sl, el)
	return _get_current_level_num()


func _sync_companion_identity() -> void:
	if _companion == null:
		return
	var sel_tid := str(_gm.call("get_selected_theme")) if _gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var mid := ThemeCatalog.get_mascot_id_for_theme(sel_tid)
	if _companion.get_current_mascot_id() != mid or _companion.get_active_child_sprite_count() == 0:
		_companion.configure(mid, "idle", Vector2(70, 70), true)


func _start_companion_travel(from_lvl: int, to_lvl: int) -> void:
	_travel_active = true
	_travel_from_lvl = from_lvl
	_travel_to_lvl = to_lvl
	_travel_t = 0.0
	if _companion != null:
		_companion.play_state(&"Celebrate")


func _check_unseen_territory_unlock() -> void:
	if _gm == null:
		return
	var cur_lvl := _get_current_level_num()
	var terr := MapCatalog.get_territory_for_level(cur_lvl)
	var tid := str(terr["id"])
	if bool(_gm.call("is_theme_unlocked", tid)) and not bool(_gm.call("has_seen_territory_unlock", tid)):
		_gm.call("mark_territory_unlock_seen", tid)
		_show_unlock_celebration(terr)


func _show_unlock_celebration(terr: Dictionary) -> void:
	if _unlock_banner == null:
		return
	_unlock_lbl.text = tr("Territory Unlocked!")
	_unlock_sub_lbl.text = str(terr["name"])
	_unlock_banner.visible = true
	_unlock_banner.modulate.a = 0.0
	_unlock_banner.scale = Vector2(0.88, 0.88)
	_unlock_banner.pivot_offset = _unlock_banner.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_unlock_banner, "modulate:a", 1.0, 0.24)
	tw.tween_property(_unlock_banner, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _fx != null:
		var prev_k := ParticleManager.active_kingdom
		ParticleManager.set_active_kingdom(str(terr["kingdom"]))
		_fx.spawn_bubble_fountain(_get_vp_size() * Vector2(0.5, 0.32), 24)
		ParticleManager.set_active_kingdom(prev_k)
	if _companion != null:
		_companion.play_state(&"Celebrate")
	get_tree().create_timer(2.8).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(_unlock_banner):
			var ftw := create_tween()
			ftw.tween_property(_unlock_banner, "modulate:a", 0.0, 0.30)
			ftw.tween_callback(func() -> void:
				if is_instance_valid(_unlock_banner):
					_unlock_banner.visible = false
			)
	)


func _sync_visible() -> void:
	if _viewport_area == null or _segments.is_empty():
		return
	var vis := _get_vp_size()
	var view_top := _scroll_y - 160.0
	var view_bot := _scroll_y + vis.y + 160.0

	# Binary search segments intersecting [view_top, view_bot]
	var vis_segs: Array[Dictionary] = []
	var lo := 0
	var hi := _segments.size() - 1
	while lo <= hi:
		var mid := (lo + hi) >> 1
		if float(_segments[mid]["y_bottom"]) < view_top:
			lo = mid + 1
		else:
			hi = mid - 1
	var first_idx := maxi(lo, 0)
	for i in range(first_idx, _segments.size()):
		var seg := _segments[i]
		if float(seg["y_top"]) > view_bot:
			break
		vis_segs.append(seg)

	# Bind pooled Territory Backdrops + Header Cards (headers layered above trail path cleanly)
	for ti in range(_terr_pool.size()):
		var ts := _terr_pool[ti]
		var hc := _terr_header_pool[ti]
		if ti < vis_segs.size():
			var s := vis_segs[ti]
			var terr: Dictionary = s["terr"]
			var tid := str(terr["id"])
			var unlocked := _gm == null or bool(_gm.call("is_theme_unlocked", tid))
			var sec_h := float(s["height"])
			var sec_y := float(s["y_top"]) - _scroll_y
			ts.visible = true
			ts.position = Vector2(0.0, sec_y)
			ts.size = Vector2(vis.x, sec_h)
			var parallax := clampf(-sec_y / maxf(sec_h, 400.0), -0.35, 1.35) * 0.055
			ts.bind_territory(terr, unlocked, vis.x, sec_h, parallax)

			hc.visible = true
			hc.position = Vector2(0.0, sec_y + 16.0)
			hc.size = Vector2(vis.x, 76.0)
			hc.bind_header(terr, unlocked)
		else:
			ts.visible = false
			hc.visible = false

	# Collect visible playable levels and treasure milestones across visible segments only
	var cur_lvl := _get_current_level_num()
	var sel_tid := str(_gm.call("get_selected_theme")) if _gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var rescue_mid := MascotCatalog.get_rescue_mascot_id_for_theme(ThemeCatalog.get_theme(sel_tid))

	var vis_nodes_data: Array[Dictionary] = []
	var vis_treasures_data: Array[Dictionary] = []

	for s in vis_segs:
		var sl: int = int(s["start_level"])
		var el: int = int(s["end_level"])
		var yb: float = float(s["y_bottom"])
		var row_base := yb - SECTION_PAD_BOT - ROW_H * 0.5
		var idx_min := clampi(int(floor((row_base - view_bot) / ROW_H)), 0, el - sl)
		var idx_max := clampi(int(ceil((row_base - view_top) / ROW_H)), 0, el - sl)
		for l_off in range(idx_min, idx_max + 1):
			var lnum := sl + l_off
			var wy := row_base - float(l_off) * ROW_H
			var wx := _get_level_x(lnum, vis.x)
			var screen_p := Vector2(wx, wy - _scroll_y)
			var meta := LevelRepository.get_level_map_summary(lnum - 1)
			var unlocked := _gm == null or bool(_gm.call("is_level_unlocked", lnum - 1))
			var completed := _gm != null and bool(_gm.call("is_level_completed", lnum))
			vis_nodes_data.append({
				"level_num": lnum,
				"pos": screen_p,
				"meta": meta,
				"terr": s["terr"],
				"unlocked": unlocked,
				"completed": completed,
				"current": lnum == cur_lvl,
			})
			var tr_spec := MapCatalog.get_treasure_for_level(lnum)
			if not tr_spec.is_empty():
				var tr_x := clampf(vis.x * 0.5 - (wx - vis.x * 0.5) * 0.94, 52.0, vis.x - 52.0)
				vis_treasures_data.append({
					"spec": tr_spec,
					"pos": Vector2(tr_x, screen_p.y),
					"claimed": _gm != null and bool(_gm.call("is_treasure_claimed", str(tr_spec["id"]))),
					"claimable": _gm != null and bool(_gm.call("can_claim_treasure", str(tr_spec["id"]))),
				})

	# Sort ascending by level_num so path splines render continuously between consecutive nodes
	vis_nodes_data.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["level_num"]) < int(b["level_num"])
	)

	# Bind pooled 3D Pedestal Level Nodes
	for ni in range(_node_pool.size()):
		var ln := _node_pool[ni]
		if ni < vis_nodes_data.size():
			var d := vis_nodes_data[ni]
			var sp: Vector2 = d["pos"]
			ln.visible = true
			ln.position = sp - MapLevelNode.NODE_SIZE * 0.5
			ln.bind_level(d["meta"], d["terr"], bool(d["unlocked"]), bool(d["completed"]), bool(d["current"]), rescue_mid)
		else:
			ln.visible = false

	# Bind pooled Treasure Nodes
	for tri in range(_treasure_pool.size()):
		var tn := _treasure_pool[tri]
		if tri < vis_treasures_data.size():
			var td := vis_treasures_data[tri]
			var tp: Vector2 = td["pos"]
			tn.visible = true
			tn.position = tp - Vector2(38.0, 38.0)
			tn.bind_treasure(td["spec"], bool(td["claimed"]), bool(td["claimable"]))
		else:
			tn.visible = false

	# Continuous Physical Trail Strip
	if _path_canvas != null:
		_path_canvas.set_path_nodes(vis_nodes_data)

	# Companion mascot anchored on trail beside current pedestal with ground-contact shadow
	if _companion != null:
		var comp_world := _get_level_world_pos(cur_lvl)
		var lift_h := 0.0
		if _travel_active:
			var p0 := _get_level_world_pos(_travel_from_lvl)
			var p1 := _get_level_world_pos(_travel_to_lvl)
			comp_world = _eval_species_travel_pos(p0, p1, _travel_t)
			lift_h = clampf((p0.lerp(p1, _travel_t).y - comp_world.y), 0.0, 32.0)
		var comp_screen_y := comp_world.y - _scroll_y
		if comp_screen_y >= -90.0 and comp_screen_y <= vis.y + 90.0:
			_companion.visible = true
			var side_dx := -94.0 if comp_world.x >= vis.x * 0.50 else 28.0
			var cpos := Vector2(clampf(comp_world.x + side_dx, 8.0, vis.x - 78.0), comp_screen_y - 46.0)
			_companion.position = cpos
			if _companion_shadow != null:
				_companion_shadow.visible = true
				var sh_scale := clampf(1.0 - lift_h / 45.0, 0.55, 1.0)
				_companion_shadow.scale = Vector2(sh_scale, sh_scale)
				_companion_shadow.modulate.a = 0.85 * sh_scale
				_companion_shadow.position = Vector2(cpos.x + 8.0, comp_screen_y + 16.0)
		else:
			_companion.visible = false
			if _companion_shadow != null:
				_companion_shadow.visible = false


func _eval_species_travel_pos(p0: Vector2, p1: Vector2, t: float) -> Vector2:
	var u := clampf(t, 0.0, 1.0)
	var base := p0.lerp(p1, pow(u, 0.88))
	var sp: String = str(MascotCatalog.get_mascot(_companion.get_current_mascot_id()).get("species", "octopus"))
	if sp in ["octopus", "turtle", "jellyfish", "clownfish", "seahorse", "anglerfish"]:
		return base + Vector2(sin(u * PI * 3.0) * 18.0, cos(u * PI * 2.0) * 6.0)
	elif sp in ["fire_dragon", "fire_phoenix", "fire_solar_bird", "ice_snowy_owl"]:
		return base + Vector2(sin(u * PI * 2.0) * 22.0, -absf(sin(u * PI * 2.0)) * 24.0)
	else:
		return base + Vector2(0.0, -absf(sin(u * PI * 3.0)) * 22.0)


func _process(delta: float) -> void:
	if not visible:
		return
	if _travel_active:
		_travel_t += delta / 0.95
		if _travel_t >= 1.0:
			_travel_active = false
			_travel_t = 1.0
		_sync_visible()
	if not _dragging_scroll and absf(_scroll_vel) > 4.0:
		_scroll_y = clampf(_scroll_y + _scroll_vel * delta, 0.0, _max_scroll())
		_scroll_vel *= exp(-6.2 * delta)
		if absf(_scroll_vel) <= 6.0:
			_scroll_vel = 0.0
		_sync_visible()


func _on_trail_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_scroll_vel = 0.0
			_scroll_y = clampf(_scroll_y - 120.0, 0.0, _max_scroll())
			_sync_visible()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_scroll_vel = 0.0
			_scroll_y = clampf(_scroll_y + 120.0, 0.0, _max_scroll())
			_sync_visible()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging_scroll = true
				_drag_last_y = mb.position.y
				_drag_total_dist = 0.0
				_scroll_vel = 0.0
			else:
				_dragging_scroll = false
	elif event is InputEventMouseMotion and _dragging_scroll:
		var mm := event as InputEventMouseMotion
		var dy := mm.position.y - _drag_last_y
		_drag_last_y = mm.position.y
		_drag_total_dist += absf(dy)
		_scroll_y = clampf(_scroll_y - dy, 0.0, _max_scroll())
		_scroll_vel = -dy * 18.0
		_sync_visible()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_dragging_scroll = true
			_drag_last_y = st.position.y
			_drag_total_dist = 0.0
			_scroll_vel = 0.0
		else:
			_dragging_scroll = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_drag_total_dist += absf(sd.relative.y)
		_scroll_y = clampf(_scroll_y - sd.relative.y, 0.0, _max_scroll())
		_scroll_vel = -sd.relative.y * 18.0
		_sync_visible()


class _TerritorySection extends Control:
	var _bg_tex: TextureRect
	var _bg_mat: ShaderMaterial
	var _env_overlay: ColorRect
	var _env_mat: ShaderMaterial
	var _last_tid: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		_bg_tex = TextureRect.new()
		_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
		_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = SECTION_BG_SHADER
		_bg_tex.material = _bg_mat
		add_child(_bg_tex)

		_env_overlay = ColorRect.new()
		_env_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_env_overlay.color = Color(0, 0, 0, 0)
		_env_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_env_mat = ShaderMaterial.new()
		_env_mat.shader = MAP_ENV_SHADER
		_env_overlay.material = _env_mat
		add_child(_env_overlay)

	func bind_territory(terr: Dictionary, unlocked: bool, vp_w: float = 540.0, sec_h: float = 960.0, parallax_v: float = 0.0) -> void:
		var tid := str(terr["id"])
		var k_idx := int(terr.get("kingdom_index", 0))
		var mid_col: Color = terr.get("mid", Color("#074E6B"))
		if tid != _last_tid:
			_last_tid = tid
			_bg_tex.texture = MapCatalog.load_territory_map_texture(tid, false)
		var page_h := maxf(vp_w * 1.7778, 600.0)
		_bg_mat.set_shader_parameter("section_pages", sec_h / page_h)
		_bg_mat.set_shader_parameter("parallax_v", parallax_v)
		_bg_mat.set_shader_parameter("locked_dim", 0.0 if unlocked else 0.58)
		_bg_mat.set_shader_parameter("seam_fog_color", mid_col.darkened(0.42))
		_env_mat.set_shader_parameter("kingdom_id", k_idx)
		_env_mat.set_shader_parameter("locked_dim", 0.0 if unlocked else 0.58)


class _TerritoryHeaderCard extends CenterContainer:
	var _header_pill: PanelContainer
	var _title_lbl: Label
	var _sub_lbl: Label
	var _mascot_badge: TextureRect
	var _lock_ic: TextureRect
	var _last_tid: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_header_pill = PanelContainer.new()
		_header_pill.custom_minimum_size = Vector2(336, 68)
		_header_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_header_pill)

		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 14)
		pad.add_theme_constant_override("margin_right", 14)
		pad.add_theme_constant_override("margin_top", 7)
		pad.add_theme_constant_override("margin_bottom", 7)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_header_pill.add_child(pad)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(row)

		_mascot_badge = TextureRect.new()
		_mascot_badge.custom_minimum_size = Vector2(44, 44)
		_mascot_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_mascot_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_mascot_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_mascot_badge)

		var txt_col := VBoxContainer.new()
		txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(txt_col)

		_title_lbl = UITheme.make_label("Coral Lagoon", 18, Color.WHITE, 2)
		_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		txt_col.add_child(_title_lbl)

		_sub_lbl = UITheme.make_label("Ocean • Levels 1–10", 12, Color("#B9F7F1"), 1)
		_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		txt_col.add_child(_sub_lbl)

		_lock_ic = UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(22, 22))
		_lock_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_lock_ic)

	func bind_header(terr: Dictionary, unlocked: bool) -> void:
		var tid := str(terr["id"])
		var accent: Color = terr.get("glow", Color("#42D9D0"))
		var mid_col: Color = terr.get("mid", Color("#074E6B"))
		if tid != _last_tid:
			_last_tid = tid
			_mascot_badge.texture = MascotCatalog.load_portrait_texture(str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID)))
		_title_lbl.text = str(terr["name"])
		var kd_name := str(terr["kingdom"]).capitalize()
		var sl := int(terr["start_level"])
		var el := int(terr["end_level"])
		var req := int(terr["unlock_levels"])
		_sub_lbl.text = ("%s • Levels %d–%d" % [kd_name, sl, el]) if unlocked else ("%s • Unlock at %d Cleared" % [kd_name, req])
		_lock_ic.visible = not unlocked
		_header_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(mid_col.r * 0.45, mid_col.g * 0.45, mid_col.b * 0.55, 0.90) if unlocked else Color(0.11, 0.14, 0.20, 0.92),
			accent if unlocked else Color("#667794"),
			18, 2, 6
		))


class _TrailPathCanvas extends Control:
	var _nodes: Array[Dictionary] = []
	var _mat: ShaderMaterial

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = TRAIL_PATH_SHADER
		material = _mat

	func set_path_nodes(nodes: Array[Dictionary]) -> void:
		_nodes = nodes
		queue_redraw()

	func _draw() -> void:
		if _nodes.size() < 2:
			return
		var half_w := 24.0
		var v_accum := 0.0
		for i in range(_nodes.size() - 1):
			var a_d := _nodes[i]
			var b_d := _nodes[i + 1]
			if int(b_d["level_num"]) - int(a_d["level_num"]) != 1:
				continue
			var p0: Vector2 = a_d["pos"]
			var p1: Vector2 = b_d["pos"]
			var terr_a: Dictionary = a_d["terr"]
			var k_idx := float(terr_a.get("kingdom_index", 0))
			var unl_f := 1.0 if (bool(a_d["unlocked"]) and bool(b_d["unlocked"])) else 0.0
			var comp_f := 1.0 if (bool(a_d["completed"]) and bool(b_d["completed"])) else 0.0
			var vcol := Color(k_idx / 3.0, unl_f, comp_f, 1.0)

			var c1 := p0 + Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)
			var c2 := p1 - Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)

			var steps := 10
			var prev_l := Vector2.ZERO
			var prev_r := Vector2.ZERO
			var prev_v := v_accum
			for s in range(steps + 1):
				var t := float(s) / float(steps)
				var u := 1.0 - t
				var pt := u*u*u*p0 + 3.0*u*u*t*c1 + 3.0*u*t*t*c2 + t*t*t*p1
				var tan_v := 3.0*u*u*(c1 - p0) + 6.0*u*t*(c2 - c1) + 3.0*t*t*(p1 - c2)
				var tang := tan_v.normalized() if tan_v.length_squared() > 0.001 else Vector2.UP
				var perp := Vector2(-tang.y, tang.x) * half_w
				var cur_l := pt - perp
				var cur_r := pt + perp
				var cur_v := v_accum + t * p0.distance_to(p1) * 0.028
				if s > 0:
					var poly := PackedVector2Array([prev_l, prev_r, cur_r, cur_l])
					var cols := PackedColorArray([vcol, vcol, vcol, vcol])
					var uvs := PackedVector2Array([
						Vector2(0.0, prev_v),
						Vector2(1.0, prev_v),
						Vector2(1.0, cur_v),
						Vector2(0.0, cur_v),
					])
					draw_polygon(poly, cols, uvs)
				prev_l = cur_l
				prev_r = cur_r
				prev_v = cur_v
			v_accum = prev_v
