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
const COMPASS_HUD_SHADER := preload("res://shaders/hud_compass_ui.gdshader")

const TEX_WORLD_BACK := "res://assets/textures/ui_hud/ui_world_back.png"
const TEX_ELEM_ALL := "res://assets/textures/ui_hud/ui_elem_all.png"
const TEX_ELEM_OCEAN := "res://assets/textures/ui_hud/ui_elem_ocean.png"
const TEX_ELEM_FIRE := "res://assets/textures/ui_hud/ui_elem_fire.png"
const TEX_ELEM_ICE := "res://assets/textures/ui_hud/ui_elem_ice.png"
const TEX_ELEM_HEAVEN := "res://assets/textures/ui_hud/ui_elem_heaven.png"

const COMPASS_FILTER_SPECS := {
	"all": {
		"label": "All (30)",
		"icon": TEX_ELEM_ALL,
		"top": Color("#145874"), "bot": Color("#072233"),
		"sel_top": Color("#1FA0B4"), "sel_bot": Color("#0B4B62"),
		"rim": Color("#FFE094"), "accent": Color("#62F4EB"), "glow": Color("#6BFFEC"),
		"text_sel": Color("#FFFFFF"), "text_unsel": Color("#D8F4F6"),
	},
	"ocean": {
		"label": "Ocean",
		"icon": TEX_ELEM_OCEAN,
		"top": Color("#0C667A"), "bot": Color("#052E3C"),
		"sel_top": Color("#16A8B8"), "sel_bot": Color("#07586A"),
		"rim": Color("#B8FAF2"), "accent": Color("#5EF4EC"), "glow": Color("#74FFF8"),
		"text_sel": Color("#FFFFFF"), "text_unsel": Color("#CCF5F4"),
	},
	"fire": {
		"label": "Fire",
		"icon": TEX_ELEM_FIRE,
		"top": Color("#7E2B14"), "bot": Color("#381108"),
		"sel_top": Color("#D1541E"), "sel_bot": Color("#7A230C"),
		"rim": Color("#FFC96E"), "accent": Color("#FF9A3C"), "glow": Color("#FFB648"),
		"text_sel": Color("#FFF8EC"), "text_unsel": Color("#F5D7C4"),
	},
	"ice": {
		"label": "Ice",
		"icon": TEX_ELEM_ICE,
		"top": Color("#1D527C"), "bot": Color("#0B2542"),
		"sel_top": Color("#338CC4"), "sel_bot": Color("#144B7A"),
		"rim": Color("#D8F5FF"), "accent": Color("#7FE4FF"), "glow": Color("#9CF2FF"),
		"text_sel": Color("#FFFFFF"), "text_unsel": Color("#D2EEFF"),
	},
	"heaven": {
		"label": "Heaven",
		"icon": TEX_ELEM_HEAVEN,
		"top": Color("#6D598E"), "bot": Color("#3A2D56"),
		"sel_top": Color("#E4BF64"), "sel_bot": Color("#9E7426"),
		"rim": Color("#FFF5D4"), "accent": Color("#FFE69A"), "glow": Color("#FFF0A8"),
		"text_sel": Color("#2E1900"), "text_unsel": Color("#F6ECFF"),
	},
}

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
var _compass_panel: PanelContainer
var _compass_bg: ColorRect
var _viewport_area: Control
var _path_canvas: _TrailPathCanvas
var _filter_btns: Dictionary = {}
var _filter_bgs: Dictionary = {}
var _filter_lbls: Dictionary = {}
var _current_btn: Button
var _realms_btn: Button
var _realms_bg: ColorRect
var _star_pill_bg: ColorRect
var _coin_pill_bg: ColorRect
var _coins_lbl: Label
var _stars_lbl: Label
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
var _travel_duration: float = 1.15
var _travel_cross_territory: bool = false
var _travel_boundary_t: float = 0.48
var _travel_swapped: bool = false
var _travel_from_terr: Dictionary = {}
var _travel_to_terr: Dictionary = {}
var _pending_celebration_lvl: int = -1
var _celeb_hide_current_until_done: bool = false
var _celeb_sequence_id: int = 0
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
	_cancel_celebration_sequence()
	_rebuild_segments(target_filter)
	var cur_lvl := _get_current_level_num()
	var pend := {}
	if _gm != null:
		pend = _gm.call("get_pending_map_celebration") as Dictionary
	var eff_celeb_lvl := celebrate_from
	if eff_celeb_lvl < 1 and (focus_level < 1 or int(pend.get("level_num", -1)) == focus_level) and not pend.is_empty():
		eff_celeb_lvl = int(pend.get("level_num", -1))

	var target_lvl := focus_level if focus_level >= 1 else cur_lvl
	if eff_celeb_lvl >= 1:
		target_lvl = eff_celeb_lvl
		_pending_celebration_lvl = eff_celeb_lvl
		var was_rep := bool(pend.get("was_replay", eff_celeb_lvl < cur_lvl))
		var nxt := int(pend.get("next_level", cur_lvl))
		_celeb_hide_current_until_done = (not was_rep and nxt > eff_celeb_lvl)
	elif _gm != null:
		var m_state: Dictionary = _gm.call("get_map_state")
		if focus_level < 1 and int(m_state.get("last_scroll_level", 0)) >= 1:
			target_lvl = int(m_state["last_scroll_level"])

	scroll_to_level(target_lvl, true)
	refresh()

	if eff_celeb_lvl >= 1:
		if _gm != null:
			_gm.call("clear_pending_map_celebration")
		_start_completion_sequence(eff_celeb_lvl, pend, cur_lvl)
	else:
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
		if _stars_lbl != null:
			var sp: Dictionary = _gm.call("get_kingdom_star_progress", _kingdom_filter)
			_stars_lbl.text = "%d/%d" % [int(sp.get("earned", 0)), int(sp.get("max", 7050))]
		if _current_btn != null:
			_current_btn.text = tr("Lvl %d") % _get_current_level_num()
	_refresh_compass_hud_styles()
	_sync_companion_identity()
	_sync_visible()


func _make_compass_mat(mode: int, corner_norm: float, aspect: Vector2) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = COMPASS_HUD_SHADER
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("corner_norm", corner_norm)
	mat.set_shader_parameter("rect_aspect", aspect)
	return mat


func _sync_compass_mat(bg: ColorRect, top_c: Color, bot_c: Color, rim_c: Color, acc_c: Color, glow_c: Color, sel: float) -> void:
	if bg == null or not is_instance_valid(bg) or not (bg.material is ShaderMaterial):
		return
	var m := bg.material as ShaderMaterial
	m.set_shader_parameter("base_top", top_c)
	m.set_shader_parameter("base_bot", bot_c)
	m.set_shader_parameter("gold_rim", rim_c)
	m.set_shader_parameter("elem_accent", acc_c)
	m.set_shader_parameter("glow_col", glow_c)
	m.set_shader_parameter("selected_glow", sel)
	if bg.size.x > 4.0 and bg.size.y > 4.0:
		m.set_shader_parameter("rect_aspect", Vector2(bg.size.x / maxf(bg.size.y, 1.0), 1.0))


func _refresh_compass_hud_styles() -> void:
	# Accent the translucent Elemental Compass panel lightly after active filter realm
	var spec: Dictionary = COMPASS_FILTER_SPECS.get(_kingdom_filter, COMPASS_FILTER_SPECS["all"])
	var hdr_top := Color(spec["bot"]).lightened(0.06)
	hdr_top.a = 0.80
	var hdr_bot := Color(spec["bot"]).darkened(0.18)
	hdr_bot.a = 0.86
	_sync_compass_mat(_compass_bg, hdr_top, hdr_bot, spec["rim"], spec["accent"], spec["glow"], 0.25)
	_sync_compass_mat(_realms_bg, Color("#114D66", 0.94), Color("#072434", 0.96), Color("#FFE094"), Color("#5EE8DF"), Color("#78FFF2"), 0.30)
	_sync_compass_mat(_star_pill_bg, Color("#103A58", 0.92), Color("#071C2D", 0.96), Color("#FFE070"), Color("#FFD24D"), Color("#FFE684"), 0.12)
	_sync_compass_mat(_coin_pill_bg, Color("#103A58", 0.92), Color("#071C2D", 0.96), Color("#FFE070"), Color("#FFD24D"), Color("#FFE684"), 0.12)

	for kf in _filter_btns.keys():
		var f_id := str(kf)
		var fspec: Dictionary = COMPASS_FILTER_SPECS.get(f_id, COMPASS_FILTER_SPECS["all"])
		var sel := (f_id == _kingdom_filter)
		var fb := _filter_btns[f_id] as Button
		var fbg := _filter_bgs.get(f_id) as ColorRect
		var flbl := _filter_lbls.get(f_id) as Label
		if fbg != null:
			_sync_compass_mat(
				fbg,
				Color(fspec["sel_top"] if sel else fspec["top"], 0.98 if sel else 0.86),
				Color(fspec["sel_bot"] if sel else fspec["bot"], 0.99 if sel else 0.92),
				fspec["rim"] if sel else Color(fspec["rim"]).darkened(0.32),
				fspec["accent"],
				fspec["glow"],
				1.0 if sel else 0.0
			)
		if flbl != null:
			var tcol: Color = fspec["text_sel"] if sel else fspec["text_unsel"]
			flbl.add_theme_color_override("font_color", tcol)
			flbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.98, 0.86, 0.45) if (sel and f_id == "heaven") else Color(0.015, 0.08, 0.14, 0.72))
		if fb != null:
			fb.modulate = Color.WHITE if sel else Color(0.88, 0.91, 0.96, 0.92)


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

	# Elemental Compass HUD — Compact Translucent Glass & Antique Gold Navigation Bar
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

	var empty_sb := StyleBoxEmpty.new()
	_compass_panel = PanelContainer.new()
	_compass_panel.name = "ElementalCompassHUD"
	_compass_panel.add_theme_stylebox_override("panel", empty_sb)
	_top_margin.add_child(_compass_panel)

	_compass_bg = ColorRect.new()
	_compass_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_compass_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_bg.material = _make_compass_mat(3, 0.24, Vector2(5.2, 1.0))
	_compass_panel.add_child(_compass_bg)

	var hdr_pad := MarginContainer.new()
	hdr_pad.add_theme_constant_override("margin_left", 9)
	hdr_pad.add_theme_constant_override("margin_right", 9)
	hdr_pad.add_theme_constant_override("margin_top", 7)
	hdr_pad.add_theme_constant_override("margin_bottom", 8)
	_compass_panel.add_child(hdr_pad)

	var hdr_col := VBoxContainer.new()
	hdr_col.add_theme_constant_override("separation", 6)
	hdr_pad.add_child(hdr_col)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 5)
	hdr_col.add_child(row1)

	# 1. Back / World Icon Button
	var back_btn := Button.new()
	back_btn.name = "TrailBackWorldButton"
	back_btn.custom_minimum_size = Vector2(84, 38)
	back_btn.focus_mode = Control.FOCUS_ALL
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_stylebox_override("normal", empty_sb)
	back_btn.add_theme_stylebox_override("hover", empty_sb)
	back_btn.add_theme_stylebox_override("pressed", empty_sb)
	back_btn.add_theme_stylebox_override("focus", empty_sb)
	UITheme.attach_press_bounce(back_btn)
	var back_bg := ColorRect.new()
	back_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_bg.material = _make_compass_mat(4, 0.56, Vector2(84.0 / 38.0, 1.0))
	_sync_compass_mat(back_bg, Color("#185C7E", 0.94), Color("#0A2C44", 0.96), Color("#FFE094"), Color("#56E8DF"), Color("#74FFF4"), 0.16)
	back_btn.add_child(back_bg)
	var back_row := HBoxContainer.new()
	back_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	back_row.add_theme_constant_override("separation", 4)
	back_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.add_child(back_row)
	back_row.add_child(UITheme.make_icon(TEX_WORLD_BACK, Vector2(20, 20)))
	back_row.add_child(UITheme.make_label(tr("World"), 12, Color("#FFFDF5"), 1))
	back_btn.pressed.connect(func() -> void:
		_cancel_celebration_sequence()
		if _gm != null:
			_gm.call("set_last_map_position", _center_visible_level(), _kingdom_filter)
		back_to_world_pressed.emit()
	)
	row1.add_child(back_btn)

	# 2. Prominent Current-Level Emerald Shortcut
	_current_btn = UITheme.make_button("Lvl 1", "framed_green", Vector2(78, 38), 12, 18)
	_current_btn.name = "TrailJumpCurrentButton"
	_current_btn.pressed.connect(func() -> void:
		_cancel_celebration_sequence()
		if _kingdom_filter != "all":
			_rebuild_segments("all")
			refresh()
		scroll_to_level(_get_current_level_num(), false)
	)
	row1.add_child(_current_btn)

	# 3. Prominent Realms Compass Navigation Button (sleek frosted obsidian + antique gold, NO neon cyan slab)
	_realms_btn = Button.new()
	_realms_btn.name = "TrailJumpTerritoryButton"
	_realms_btn.custom_minimum_size = Vector2(90, 38)
	_realms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_realms_btn.focus_mode = Control.FOCUS_ALL
	_realms_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_realms_btn.add_theme_stylebox_override("normal", empty_sb)
	_realms_btn.add_theme_stylebox_override("hover", empty_sb)
	_realms_btn.add_theme_stylebox_override("pressed", empty_sb)
	_realms_btn.add_theme_stylebox_override("focus", empty_sb)
	UITheme.attach_press_bounce(_realms_btn)
	_realms_bg = ColorRect.new()
	_realms_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_realms_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_realms_bg.material = _make_compass_mat(4, 0.56, Vector2(3.0, 1.0))
	_realms_btn.add_child(_realms_bg)
	var realms_row := HBoxContainer.new()
	realms_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	realms_row.alignment = BoxContainer.ALIGNMENT_CENTER
	realms_row.add_theme_constant_override("separation", 5)
	realms_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_realms_btn.add_child(realms_row)
	realms_row.add_child(UITheme.make_icon(TEX_ELEM_ALL, Vector2(18, 18)))
	realms_row.add_child(UITheme.make_label(tr("Realms"), 13, Color("#FFF7DC"), 2))
	_realms_btn.pressed.connect(_open_jump_picker)
	row1.add_child(_realms_btn)

	# 4. Compact Jeweled Star Counter
	var star_pill := PanelContainer.new()
	star_pill.name = "TrailStarProgressPill"
	star_pill.custom_minimum_size = Vector2(84, 38)
	star_pill.add_theme_stylebox_override("panel", empty_sb)
	row1.add_child(star_pill)
	_star_pill_bg = ColorRect.new()
	_star_pill_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_star_pill_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_pill_bg.material = _make_compass_mat(0, 0.72, Vector2(84.0 / 38.0, 1.0))
	star_pill.add_child(_star_pill_bg)
	var sr := HBoxContainer.new()
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_theme_constant_override("separation", 4)
	star_pill.add_child(sr)
	sr.add_child(UITheme.make_icon("res://assets/textures/icon_star_gold.png", Vector2(16, 16)))
	_stars_lbl = UITheme.make_label("0/7050", 12, Color("#FFF4BF"), 1)
	_stars_lbl.name = "TrailStarProgressLabel"
	sr.add_child(_stars_lbl)

	# 5. Premium Coin Counter
	var coin_pill := PanelContainer.new()
	coin_pill.custom_minimum_size = Vector2(70, 38)
	coin_pill.add_theme_stylebox_override("panel", empty_sb)
	row1.add_child(coin_pill)
	_coin_pill_bg = ColorRect.new()
	_coin_pill_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_coin_pill_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_pill_bg.material = _make_compass_mat(0, 0.72, Vector2(70.0 / 38.0, 1.0))
	coin_pill.add_child(_coin_pill_bg)
	var cr := HBoxContainer.new()
	cr.alignment = BoxContainer.ALIGNMENT_CENTER
	cr.add_theme_constant_override("separation", 4)
	coin_pill.add_child(cr)
	cr.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(17, 17)))
	_coins_lbl = UITheme.make_label("1500", 12, UITheme.COL_PEARL_GOLD, 1)
	cr.add_child(_coins_lbl)

	# Elemental Kingdom Filter Row — Unique 3D Icons + Per-Kingdom Jewel Palettes
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 5)
	hdr_col.add_child(row2)
	for fid in ["all", "ocean", "fire", "ice", "heaven"]:
		var fspec: Dictionary = COMPASS_FILTER_SPECS[fid]
		var fb := Button.new()
		fb.name = "FilterBtn_%s" % fid
		fb.custom_minimum_size = Vector2(64, 38)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.clip_contents = true
		fb.focus_mode = Control.FOCUS_ALL
		fb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		fb.add_theme_stylebox_override("normal", empty_sb)
		fb.add_theme_stylebox_override("hover", empty_sb)
		fb.add_theme_stylebox_override("pressed", empty_sb)
		fb.add_theme_stylebox_override("focus", empty_sb)
		UITheme.attach_press_bounce(fb)
		fb.pressed.connect(func() -> void: set_kingdom_filter(fid))
		row2.add_child(fb)

		var fbg := ColorRect.new()
		fbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fbg.material = _make_compass_mat(4, 0.52, Vector2(2.4, 1.0))
		fb.add_child(fbg)

		var frow := HBoxContainer.new()
		frow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frow.alignment = BoxContainer.ALIGNMENT_CENTER
		frow.add_theme_constant_override("separation", 4)
		frow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fb.add_child(frow)
		frow.add_child(UITheme.make_icon(str(fspec["icon"]), Vector2(18, 18)))
		var flbl := UITheme.make_label(tr(str(fspec["label"])), 12 if fid != "all" else 11, Color.WHITE, 1)
		frow.add_child(flbl)

		_filter_btns[fid] = fb
		_filter_bgs[fid] = fbg
		_filter_lbls[fid] = flbl

	_refresh_compass_hud_styles()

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
	var cb := UITheme.make_button("", "light_circle", Vector2(44, 44), 16, 22)
	var cb_cc := CenterContainer.new()
	cb_cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cb_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cb.add_child(cb_cc)
	cb_cc.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_close_gem.png", Vector2(20, 20)))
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
	var highest_lvl: int = (int(_gm.call("get_highest_unlocked_index")) + 1) if _gm != null else 1
	for t in active_terrs:
		var tid := str(t["id"])
		var sl := int(t["start_level"])
		var el := int(t["end_level"])
		var reached := _gm == null or highest_lvl >= sl
		var tsp: Dictionary = _gm.call("get_territory_star_progress", tid) if _gm != null else {"earned": 0, "max": (el - sl + 1) * 3}
		var km := str(t["kingdom"]).capitalize()
		var btn := UITheme.make_button(
			"%s (%s) • L%d–%d • %d/%d★" % [str(t["name"]), km, sl, el, int(tsp["earned"]), int(tsp["max"])],
			"aqua" if reached else "violet",
			Vector2(0, 48), 13, 15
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


func _has_level_in_segments(level_num: int) -> bool:
	for seg in _segments:
		if level_num >= int(seg["start_level"]) and level_num <= int(seg["end_level"]):
			return true
	return false


func _companion_target_level_num() -> int:
	if _travel_active:
		if _travel_cross_territory and not _travel_swapped:
			return _travel_from_lvl
		return _travel_to_lvl if _travel_to_lvl >= 1 else _get_current_level_num()
	if _pending_celebration_lvl >= 1 and _celeb_hide_current_until_done:
		return _pending_celebration_lvl
	return _get_current_level_num()


func _sync_companion_identity(override_mid: String = "") -> void:
	if _companion == null:
		return
	var mid := override_mid
	if mid == "":
		mid = MapCatalog.get_mascot_id_for_level(_companion_target_level_num())
	if _companion.get_current_mascot_id() != mid or _companion.get_active_child_sprite_count() == 0:
		_companion.configure(mid, "idle", Vector2(70, 70), true)
	_companion.pivot_offset = Vector2(35, 35)


func _cancel_celebration_sequence() -> void:
	_celeb_sequence_id += 1
	_travel_active = false
	_travel_cross_territory = false
	_travel_swapped = false
	_celeb_hide_current_until_done = false
	_pending_celebration_lvl = -1
	if _companion != null:
		_companion.scale = Vector2.ONE
		_companion.modulate = Color.WHITE
		_sync_companion_identity()
		_companion.play_state(&"Idle")


func _start_companion_travel(from_lvl: int, to_lvl: int, duration_sec: float = 1.15, cross_territory: bool = false, from_terr: Dictionary = {}, to_terr: Dictionary = {}) -> void:
	_travel_active = true
	_travel_from_lvl = from_lvl
	_travel_to_lvl = to_lvl
	_travel_t = 0.0
	_travel_duration = maxf(duration_sec, 0.35)
	_travel_cross_territory = cross_territory
	_travel_boundary_t = 0.48
	_travel_swapped = false
	_travel_from_terr = from_terr
	_travel_to_terr = to_terr
	if _companion != null:
		_companion.scale = Vector2.ONE
		_companion.modulate = Color.WHITE
		_sync_companion_identity()
		_companion.play_state(&"Celebrate")


func _spawn_territory_handoff_fx(screen_center: Vector2, from_terr: Dictionary, to_terr: Dictionary) -> void:
	if _fx == null:
		return
	var prev_k := ParticleManager.active_kingdom
	var k_out := str(from_terr.get("kingdom", "ocean"))
	var k_in := str(to_terr.get("kingdom", "ocean"))
	var col_out: Color = from_terr.get("glow", Color("#42D9D0"))
	var col_in: Color = to_terr.get("glow", Color("#FFD17A"))
	ParticleManager.set_active_kingdom(k_out)
	_fx.spawn_sparkle_burst(screen_center, col_out, 14)
	ParticleManager.set_active_kingdom(k_in)
	_fx.spawn_sparkle_burst(screen_center, col_in, 18)
	ParticleManager.set_active_kingdom(prev_k)


func _start_completion_sequence(completed_lvl: int, pend: Dictionary, cur_lvl: int) -> void:
	_celeb_sequence_id += 1
	var my_seq := _celeb_sequence_id
	_pending_celebration_lvl = completed_lvl

	var earned_stars := clampi(int(pend.get("stars", _gm.call("get_level_best_stars", completed_lvl) if _gm != null else 3)), 1, 3)
	var was_replay := bool(pend.get("was_replay", completed_lvl < cur_lvl))
	var terr_completed := bool(pend.get("territory_completed", false))
	var next_lvl := int(pend.get("next_level", cur_lvl))
	var is_finale := bool(pend.get("is_finale", completed_lvl >= MapCatalog.TOTAL_CAMPAIGN_LEVELS))
	var comp_terr := MapCatalog.get_territory_for_level(completed_lvl)
	var next_terr := MapCatalog.get_territory_for_level(next_lvl)
	var comp_mid := str(comp_terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	var next_mid := str(next_terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	var cross_territory := (not was_replay and next_lvl > completed_lvl and (str(comp_terr.get("id", "")) != str(next_terr.get("id", "")) or comp_mid != next_mid))
	var glow_col: Color = comp_terr.get("glow", Color("#42D9D0"))

	# During initial advance animation, pause beacon on next node until mascot arrives
	_celeb_hide_current_until_done = (not was_replay and next_lvl > completed_lvl)
	_sync_companion_identity(comp_mid if _celeb_hide_current_until_done else "")
	_sync_visible()
	if _companion != null:
		_companion.play_state(&"Celebrate")

	# Stage 1 (0.12s): Completed platform illumination + stars pop + burst particles
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		if not is_instance_valid(self) or _celeb_sequence_id != my_seq:
			return
		var comp_node := get_node_for_level(completed_lvl)
		if comp_node != null:
			comp_node.play_star_celebration(earned_stars, glow_col)
			if _fx != null:
				var prev_k := ParticleManager.active_kingdom
				ParticleManager.set_active_kingdom(str(comp_terr.get("kingdom", "ocean")))
				_fx.spawn_sparkle_burst(comp_node.position + MapLevelNode.NODE_SIZE * 0.5, glow_col, 16)
				ParticleManager.set_active_kingdom(prev_k)
		if _companion != null:
			_companion.play_state(&"Celebrate")
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("play_sfx", "streak")
		if terr_completed:
			var t_prog: Dictionary = _gm.call("get_territory_star_progress", str(comp_terr["id"])) if _gm != null else {"earned": earned_stars, "max": 30}
			_show_territory_transition_banner(comp_terr, next_terr, t_prog, is_finale)
	)

	# Stage 2 (0.72s): Illuminate path & smoothly travel mascot (and hand off across territory boundaries)
	if not was_replay and next_lvl > completed_lvl:
		get_tree().create_timer(0.72).timeout.connect(func() -> void:
			if not is_instance_valid(self) or _celeb_sequence_id != my_seq:
				return
			_start_companion_travel(completed_lvl, next_lvl, 1.55 if cross_territory else 1.15, cross_territory, comp_terr, next_terr)
		)
	else:
		get_tree().create_timer(0.85).timeout.connect(func() -> void:
			if not is_instance_valid(self) or _celeb_sequence_id != my_seq:
				return
			_celeb_hide_current_until_done = false
			_pending_celebration_lvl = -1
			_sync_companion_identity()
			_sync_visible()
			if _companion != null:
				_companion.play_state(&"Idle")
		)


func _show_territory_transition_banner(comp_terr: Dictionary, next_terr: Dictionary, star_prog: Dictionary, is_finale: bool) -> void:
	if _unlock_banner == null:
		return
	if is_finale:
		_unlock_lbl.text = tr("Campaign Complete!  ★ %d/%d") % [int(star_prog["earned"]), int(star_prog["max"])]
		_unlock_sub_lbl.text = tr("%s Conquered!") % str(comp_terr.get("name", "Eternal Paradise"))
	else:
		_unlock_lbl.text = tr("%s Complete!  ★ %d/%d") % [str(comp_terr.get("name", "")), int(star_prog["earned"]), int(star_prog["max"])]
		_unlock_sub_lbl.text = tr("Entering %s • %s") % [str(next_terr.get("kingdom", "")).capitalize(), str(next_terr.get("name", ""))]
	_unlock_banner.visible = true
	_unlock_banner.modulate.a = 0.0
	_unlock_banner.scale = Vector2(0.88, 0.88)
	_unlock_banner.pivot_offset = _unlock_banner.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_unlock_banner, "modulate:a", 1.0, 0.24)
	tw.tween_property(_unlock_banner, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _fx != null:
		var prev_k := ParticleManager.active_kingdom
		ParticleManager.set_active_kingdom(str(next_terr.get("kingdom", "ocean")))
		_fx.spawn_bubble_fountain(_get_vp_size() * Vector2(0.5, 0.36), 24)
		ParticleManager.set_active_kingdom(prev_k)
	if _companion != null:
		_companion.play_state(&"Celebrate")
	get_tree().create_timer(2.6).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(_unlock_banner):
			var ftw := create_tween()
			ftw.tween_property(_unlock_banner, "modulate:a", 0.0, 0.30)
			ftw.tween_callback(func() -> void:
				if is_instance_valid(_unlock_banner):
					_unlock_banner.visible = false
			)
	)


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
	var highest_lvl: int = (int(_gm.call("get_highest_unlocked_index")) + 1) if _gm != null else 1
	for ti in range(_terr_pool.size()):
		var ts := _terr_pool[ti]
		var hc := _terr_header_pool[ti]
		if ti < vis_segs.size():
			var s := vis_segs[ti]
			var seg_idx := _segments.find(s)
			var terr: Dictionary = s["terr"]
			var tid := str(terr["id"])
			var reached := (_gm == null) or (highest_lvl >= int(terr["start_level"]))
			var sec_h := float(s["height"])
			var sec_y := float(s["y_top"]) - _scroll_y
			ts.visible = true
			ts.position = Vector2(0.0, sec_y)
			ts.size = Vector2(vis.x, sec_h)
			var parallax := clampf(-sec_y / maxf(sec_h, 400.0), -0.35, 1.35) * 0.055
			var top_terr: Dictionary = (_segments[seg_idx - 1]["terr"] as Dictionary) if seg_idx > 0 else terr
			var bot_terr: Dictionary = (_segments[seg_idx + 1]["terr"] as Dictionary) if (seg_idx >= 0 and seg_idx + 1 < _segments.size()) else terr
			ts.bind_territory(terr, reached, vis.x, sec_h, parallax, top_terr, bot_terr)

			hc.visible = true
			hc.position = Vector2(0.0, sec_y + 16.0)
			hc.size = Vector2(vis.x, 76.0)
			var terr_stars: Dictionary = _gm.call("get_territory_star_progress", tid) if _gm != null else {"earned": 0, "max": (int(s["end_level"]) - int(s["start_level"]) + 1) * 3}
			hc.bind_header(terr, reached, terr_stars)
		else:
			ts.visible = false
			hc.visible = false

	# Collect visible playable levels and treasure milestones across visible segments only
	var cur_lvl := _get_current_level_num()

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
			var stars_i := int(_gm.call("get_level_best_stars", lnum)) if (completed and _gm != null) else 0
			var show_as_current := (lnum == cur_lvl) and (not _celeb_hide_current_until_done)
			vis_nodes_data.append({
				"level_num": lnum,
				"pos": screen_p,
				"meta": meta,
				"terr": s["terr"],
				"unlocked": unlocked,
				"completed": completed,
				"stars": stars_i,
				"current": show_as_current,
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
			var node_terr: Dictionary = d["terr"]
			var node_rescue_mid := str(node_terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
			ln.bind_level(d["meta"], node_terr, bool(d["unlocked"]), bool(d["completed"]), bool(d["current"]), node_rescue_mid, int(d.get("stars", 0)))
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

	# Companion mascot anchored on trail beside current progression level (only when in active trail segments)
	if _companion != null:
		var anchor_lvl := _companion_target_level_num()
		var seg_visible := _has_level_in_segments(anchor_lvl)
		if seg_visible:
			var comp_world := _get_level_world_pos(anchor_lvl)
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
					_companion_shadow.modulate.a = 0.85 * sh_scale * _companion.modulate.a
					_companion_shadow.position = Vector2(cpos.x + 8.0, comp_screen_y + 16.0)
			else:
				_companion.visible = false
				if _companion_shadow != null:
					_companion_shadow.visible = false
		else:
			_companion.visible = false
			if _companion_shadow != null:
				_companion_shadow.visible = false


func _eval_species_travel_pos(p0: Vector2, p1: Vector2, t: float) -> Vector2:
	# Travel directly along the cubic Bezier trail curve + species-characteristic gait/flight
	var u := clampf(pow(clampf(t, 0.0, 1.0), 0.90), 0.0, 1.0)
	var c1 := p0 + Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)
	var c2 := p1 - Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)
	var iu := 1.0 - u
	var base := iu*iu*iu*p0 + 3.0*iu*iu*u*c1 + 3.0*iu*u*u*c2 + u*u*u*p1
	var env := sin(u * PI)
	var sp: String = str(MascotCatalog.get_mascot(_companion.get_current_mascot_id()).get("species", "octopus"))
	if sp in ["octopus", "turtle", "jellyfish", "clownfish", "seahorse", "anglerfish", "ice_seal"]:
		# Aquatic swim wave (smooth lateral S-glide + gentle buoyancy)
		return base + Vector2(sin(u * PI * 3.0) * 18.0 * env, cos(u * PI * 2.0) * 6.0 * env)
	elif sp in ["fire_dragon", "fire_phoenix", "fire_solar_bird", "ice_snowy_owl", "baby_pegasus", "divine_swan", "celestial_griffin"]:
		# Winged aerial arc & swoop
		return base + Vector2(sin(u * PI * 2.0) * 20.0 * env, -absf(sin(u * PI * 2.0)) * 28.0)
	elif sp in ["ice_arctic_hare", "angel_bunny"]:
		# Tall bounding rabbit hops
		return base + Vector2(0.0, -absf(sin(u * PI * 3.0)) * 30.0)
	elif sp == "rainbow_peacock":
		# Rhythmic playful bird dance strut & flutter
		return base + Vector2(sin(u * PI * 5.0) * 12.0 * env, -absf(sin(u * PI * 5.0)) * 12.0)
	elif sp == "ice_penguin":
		# Rhythmic side-to-side waddle tilt + tiny hop
		return base + Vector2(sin(u * PI * 6.0) * 11.0 * env, -absf(sin(u * PI * 6.0)) * 9.0)
	else:
		# Ground mammals / celestial trot & hop
		return base + Vector2(sin(u * PI * 2.0) * 6.0 * env, -absf(sin(u * PI * 3.0)) * 20.0)


func _process(delta: float) -> void:
	if not visible:
		return
	if _travel_active:
		_travel_t += delta / maxf(_travel_duration, 0.35)
		var p0 := _get_level_world_pos(_travel_from_lvl)
		var p1 := _get_level_world_pos(_travel_to_lvl)
		var cur_world := _eval_species_travel_pos(p0, p1, clampf(_travel_t, 0.0, 1.0))
		if _travel_cross_territory and _companion != null:
			var fade_start := _travel_boundary_t - 0.13
			var emerge_end := _travel_boundary_t + 0.16
			if _travel_t < _travel_boundary_t:
				if _travel_t > fade_start:
					var f_out := clampf((_travel_t - fade_start) / 0.13, 0.0, 1.0)
					_companion.modulate = Color(1.0, 1.0, 1.0, 1.0 - f_out)
					var sc := lerpf(1.0, 0.52, f_out)
					_companion.scale = Vector2(sc, sc)
			else:
				if not _travel_swapped:
					_travel_swapped = true
					var vis := _get_vp_size()
					var side_dx := -94.0 if cur_world.x >= vis.x * 0.50 else 28.0
					var burst_center := Vector2(clampf(cur_world.x + side_dx, 8.0, vis.x - 78.0), cur_world.y - _scroll_y - 46.0) + Vector2(35.0, 35.0)
					_spawn_territory_handoff_fx(burst_center, _travel_from_terr, _travel_to_terr)
					var am_b := get_node_or_null("/root/AudioManager")
					if am_b != null:
						am_b.call("play_sfx", "unlock")
					var next_mid := str(_travel_to_terr.get("mascot_id", MapCatalog.get_mascot_id_for_level(_travel_to_lvl)))
					_sync_companion_identity(next_mid)
					_companion.play_state(&"Celebrate")
				if _travel_t < emerge_end:
					var f_in := clampf((_travel_t - _travel_boundary_t) / 0.16, 0.0, 1.0)
					_companion.modulate = Color(1.0, 1.0, 1.0, f_in)
					var sc_in := lerpf(0.52, 1.08, sin(f_in * PI * 0.5)) if f_in < 0.7 else lerpf(1.08, 1.0, (f_in - 0.7) / 0.3)
					_companion.scale = Vector2(sc_in, sc_in)
				else:
					_companion.modulate = Color.WHITE
					_companion.scale = Vector2.ONE
		if _travel_t >= 1.0:
			var arr_seq := _celeb_sequence_id
			var arr_terr := _travel_to_terr if _travel_cross_territory else MapCatalog.get_territory_for_level(_travel_to_lvl)
			_travel_active = false
			_travel_t = 1.0
			_travel_cross_territory = false
			_travel_swapped = false
			_celeb_hide_current_until_done = false
			_pending_celebration_lvl = -1
			if _companion != null:
				_companion.scale = Vector2.ONE
				_companion.modulate = Color.WHITE
				_sync_companion_identity()
				_companion.play_state(&"Celebrate")
				if _fx != null:
					var arr_node := get_node_for_level(_travel_to_lvl)
					if arr_node != null:
						var prev_ka := ParticleManager.active_kingdom
						ParticleManager.set_active_kingdom(str(arr_terr.get("kingdom", "ocean")))
						_fx.spawn_sparkle_burst(arr_node.position + MapLevelNode.NODE_SIZE * 0.5, arr_terr.get("glow", Color("#42D9D0")), 12)
						ParticleManager.set_active_kingdom(prev_ka)
				get_tree().create_timer(0.70).timeout.connect(func() -> void:
					if not is_instance_valid(self) or _celeb_sequence_id != arr_seq or _travel_active:
						return
					if _companion != null:
						_companion.play_state(&"Idle")
				)
		else:
			# Smoothly glide camera alongside moving mascot along the trail
			var vp_h := _get_vp_size().y
			var desired := clampf(cur_world.y - vp_h * 0.52, 0.0, _max_scroll())
			_scroll_y = lerpf(_scroll_y, desired, clampf(delta * 5.2, 0.0, 1.0))
		_sync_visible()
	if not _dragging_scroll and absf(_scroll_vel) > 4.0:
		_scroll_y = clampf(_scroll_y + _scroll_vel * delta, 0.0, _max_scroll())
		_scroll_vel *= exp(-6.2 * delta)
		if absf(_scroll_vel) <= 6.0:
			_scroll_vel = 0.0
		_sync_visible()


func _on_trail_gui_input(event: InputEvent) -> void:
	if _travel_active or _celeb_hide_current_until_done:
		if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			_cancel_celebration_sequence()
			_sync_visible()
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

	func bind_territory(terr: Dictionary, unlocked: bool, vp_w: float = 540.0, sec_h: float = 960.0, parallax_v: float = 0.0, top_terr: Dictionary = {}, bot_terr: Dictionary = {}) -> void:
		var tid := str(terr["id"])
		var k_idx := int(terr.get("kingdom_index", 0))
		var mid_col: Color = terr.get("mid", Color("#074E6B"))
		if tid != _last_tid:
			_last_tid = tid
			_bg_tex.texture = MapCatalog.load_territory_map_texture(tid, false)
		var page_h := maxf(vp_w * 1.7778, 600.0)
		var t_kd := int(top_terr.get("kingdom_index", k_idx)) if not top_terr.is_empty() else k_idx
		var b_kd := int(bot_terr.get("kingdom_index", k_idx)) if not bot_terr.is_empty() else k_idx
		var t_col: Color = top_terr.get("mid", mid_col) if not top_terr.is_empty() else mid_col
		var b_col: Color = bot_terr.get("mid", mid_col) if not bot_terr.is_empty() else mid_col
		_bg_mat.set_shader_parameter("section_pages", sec_h / page_h)
		_bg_mat.set_shader_parameter("parallax_v", parallax_v)
		_bg_mat.set_shader_parameter("locked_dim", 0.0 if unlocked else 0.58)
		_bg_mat.set_shader_parameter("kingdom_id", k_idx)
		_bg_mat.set_shader_parameter("top_kingdom_id", t_kd)
		_bg_mat.set_shader_parameter("bottom_kingdom_id", b_kd)
		_bg_mat.set_shader_parameter("seam_fog_color", mid_col.darkened(0.42))
		_bg_mat.set_shader_parameter("top_seam_color", t_col.darkened(0.42))
		_bg_mat.set_shader_parameter("bottom_seam_color", b_col.darkened(0.42))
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

	func bind_header(terr: Dictionary, unlocked: bool, star_prog: Dictionary = {}) -> void:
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
		var se := int(star_prog.get("earned", 0))
		var smax := int(star_prog.get("max", (el - sl + 1) * 3))
		_sub_lbl.text = ("%s • Lvl %d–%d • %d/%d★" % [kd_name, sl, el, se, smax]) if unlocked else ("%s • Reach Lvl %d (%d/%d★)" % [kd_name, sl, se, smax])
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
			var terr_b: Dictionary = b_d["terr"]
			var k_a := int(terr_a.get("kingdom_index", 0))
			var k_b := int(terr_b.get("kingdom_index", k_a))
			var packed_r := (float(k_a * 4 + k_b) + 0.5) / 16.0
			var unl_f := 1.0 if (bool(a_d["unlocked"]) and bool(b_d["unlocked"])) else 0.0
			var comp_f := 1.0 if (bool(a_d["completed"]) and bool(b_d["completed"])) else 0.0

			var c1 := p0 + Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)
			var c2 := p1 - Vector2((p1.x - p0.x) * 0.18, (p1.y - p0.y) * 0.42)

			var steps := 10
			var prev_l := Vector2.ZERO
			var prev_r := Vector2.ZERO
			var prev_v := v_accum
			var prev_t := 0.0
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
					var ca := Color(packed_r, unl_f, comp_f, prev_t)
					var cb := Color(packed_r, unl_f, comp_f, t)
					var cols := PackedColorArray([ca, ca, cb, cb])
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
				prev_t = t
			v_accum = prev_v
