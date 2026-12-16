class_name WorldMapView
extends Control

## Layer A — Elemental World Map displaying all 4 interconnected kingdoms
## (Ocean 6, Fire 8, Ice 8, Heaven 8 territories) with pinch-to-zoom/pan,
## live MascotDisplay guardians, animated golden bridges, territory drawer preview,
## and smooth transition into the global Kingdom Adventure Trail.

signal close_pressed
signal open_trail_requested(kingdom_filter: String, focus_level: int)
signal world_territory_selected(territory_id: String, start_level: int)

const MAP_ENV_SHADER := preload("res://shaders/map_env.gdshader")

var _gm: Node
var _top_margin: MarginContainer
var _bottom_margin: MarginContainer
var _viewport_area: Control
var _zoom_canvas: Control
var _world_bg_tex: TextureRect
var _path_canvas: _WorldPathLayer
var _kingdom_cards: Dictionary = {} # kingdom -> Dictionary
var _drawer_overlay: Control
var _drawer_title: Label
var _drawer_sub: Label
var _drawer_list: VBoxContainer
var _active_drawer_kingdom: String = ""

var _coins_lbl: Label
var _hearts_lbl: Label
var _trail_cta_btn: Button
var _zoom_level: float = 1.0
var _pan_offset: Vector2 = Vector2.ZERO
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _panning: bool = false
var _last_pointer := Vector2.ZERO
var _drag_accum := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gm = get_node_or_null("/root/GameManager")
	if _gm != null:
		_gm.connect("coins_changed", Callable(self, "_on_state_updated"))
		_gm.connect("hearts_changed", Callable(self, "_on_hearts_updated"))
		_gm.connect("progression_changed", Callable(self, "_on_state_updated"))
		_gm.connect("theme_changed", Callable(self, "_on_state_updated"))
		_gm.connect("map_state_changed", Callable(self, "_on_state_updated"))
	_build_ui()
	resized.connect(_layout_world_nodes)
	refresh()
	call_deferred("_layout_world_nodes")


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	if _top_margin != null:
		_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 6)
	if _bottom_margin != null:
		_bottom_margin.add_theme_constant_override("margin_bottom", int(m["bottom"]) + 10)
	_layout_world_nodes()


func refresh() -> void:
	if _gm == null:
		_gm = get_node_or_null("/root/GameManager")
	if _gm == null:
		return
	var lvl_num: int = int(_gm.call("get_current_level_number"))
	var coins: int = int(_gm.call("get_coins"))
	var hearts: int = int(_gm.call("get_hearts"))
	if _coins_lbl != null:
		_coins_lbl.text = str(coins)
	if _hearts_lbl != null:
		_hearts_lbl.text = str(hearts)
	if _trail_cta_btn != null:
		_trail_cta_btn.text = tr("Explore Trail (Lvl %d)") % lvl_num

	var cur_terr := MapCatalog.get_territory_for_level(lvl_num)
	var cur_kingdom := str(cur_terr.get("kingdom", "ocean"))
	var highest_lvl: int = int(_gm.call("get_highest_unlocked_index")) + 1

	for k in _kingdom_cards.keys():
		var kd: String = str(k)
		var info: Dictionary = _kingdom_cards[kd]
		var prog: Dictionary = _gm.call("get_kingdom_map_progress", kd)
		var lc: int = int(prog.get("levels_completed", 0))
		var lt: int = int(prog.get("levels_total", 100))
		var se: int = int(prog.get("stars_earned", 0))
		var sm: int = int(prog.get("stars_max", lt * 3))
		var reached_cnt := 0
		for tr in MapCatalog.get_territories_for_kingdom(kd):
			if highest_lvl >= int(tr["start_level"]):
				reached_cnt += 1
		var lbl_prog: Label = info["prog_lbl"]
		lbl_prog.text = "%d/%d Lvls • %d/%d★" % [lc, lt, se, sm]
		var badge: PanelContainer = info["active_badge"]
		badge.visible = (kd == cur_kingdom)
		var lock_pill: Control = info["lock_pill"]
		lock_pill.visible = (reached_cnt == 0)
		var env_rect: ColorRect = info["env_rect"]
		if env_rect != null and env_rect.material is ShaderMaterial:
			(env_rect.material as ShaderMaterial).set_shader_parameter("locked_dim", 0.55 if reached_cnt == 0 else 0.0)
	if _active_drawer_kingdom != "" and _drawer_overlay != null and _drawer_overlay.visible:
		_populate_drawer(_active_drawer_kingdom)


func _on_state_updated(_a: Variant = null) -> void:
	refresh()


func _on_hearts_updated(_h: int, _m: int, _s: int) -> void:
	refresh()


func _build_ui() -> void:
	# Deep celestial ocean/world gradient backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#061C2E")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Interactive Zoom/Pan Map Canvas
	_viewport_area = Control.new()
	_viewport_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_area.clip_contents = true
	_viewport_area.gui_input.connect(_on_map_gui_input)
	add_child(_viewport_area)

	_zoom_canvas = Control.new()
	_zoom_canvas.name = "WorldZoomCanvas"
	_zoom_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_area.add_child(_zoom_canvas)

	if MapCatalog.has_dedicated_world_map_art():
		_world_bg_tex = TextureRect.new()
		_world_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_world_bg_tex.texture = ResourceLoader.load(MapCatalog.WORLD_MAP_OVERRIDE_PATH) as Texture2D
		_world_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_world_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_world_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_zoom_canvas.add_child(_world_bg_tex)

	_path_canvas = _WorldPathLayer.new()
	_path_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_path_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_canvas.visible = (_world_bg_tex == null)
	_zoom_canvas.add_child(_path_canvas)

	for kd_key in ["ocean", "ice", "fire", "heaven"]:
		_build_kingdom_shrine(kd_key)

	# Overlay HUD (Top bar + Bottom Trail button + Zoom controls)
	var overlay := VBoxContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_theme_constant_override("margin_left", 12)
	_top_margin.add_theme_constant_override("margin_right", 12)
	_top_margin.add_theme_constant_override("margin_top", 10)
	overlay.add_child(_top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 8)
	_top_margin.add_child(top_bar)

	var back_btn := UITheme.make_button("< Home", "violet", Vector2(106, 44), 15, 18)
	back_btn.name = "WorldBackHomeButton"
	back_btn.pressed.connect(func() -> void: close_pressed.emit())
	top_bar.add_child(back_btn)

	var title_pill := PanelContainer.new()
	title_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_pill.custom_minimum_size = Vector2(150, 42)
	title_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#082942", 0.92), Color("#5CE8DF"), 18, 2, 4))
	top_bar.add_child(title_pill)
	title_pill.add_child(UITheme.make_label(tr("Elemental World"), 17, UITheme.COL_PEARL_WHITE, 2))

	var res_pill := PanelContainer.new()
	res_pill.custom_minimum_size = Vector2(118, 42)
	res_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#082942", 0.92), Color("#FFD96A"), 18, 2, 4))
	top_bar.add_child(res_pill)
	var r_row := HBoxContainer.new()
	r_row.alignment = BoxContainer.ALIGNMENT_CENTER
	r_row.add_theme_constant_override("separation", 6)
	res_pill.add_child(r_row)
	r_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_heart_gem.png", Vector2(20, 20)))
	_hearts_lbl = UITheme.make_label("5", 14, Color.WHITE, 1)
	r_row.add_child(_hearts_lbl)
	r_row.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_coin_medallion.png", Vector2(20, 20)))
	_coins_lbl = UITheme.make_label("1500", 14, UITheme.COL_PEARL_GOLD, 1)
	r_row.add_child(_coins_lbl)

	# Zoom controls docked unobtrusively upper-right under header
	var zoom_row := HBoxContainer.new()
	zoom_row.alignment = BoxContainer.ALIGNMENT_END
	zoom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom_row.add_theme_constant_override("separation", 6)
	var zoom_pad := MarginContainer.new()
	zoom_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom_pad.add_theme_constant_override("margin_right", 14)
	zoom_pad.add_theme_constant_override("margin_top", 6)
	zoom_pad.add_child(zoom_row)
	overlay.add_child(zoom_pad)

	var z_out := UITheme.make_button("-", "violet", Vector2(44, 44), 20, 16)
	z_out.pressed.connect(func() -> void: _set_zoom(_zoom_level - 0.18))
	zoom_row.add_child(z_out)
	var z_in := UITheme.make_button("+", "violet", Vector2(44, 44), 20, 16)
	z_in.pressed.connect(func() -> void: _set_zoom(_zoom_level + 0.18))
	zoom_row.add_child(z_in)

	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(mid_sp)

	_bottom_margin = MarginContainer.new()
	_bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.add_theme_constant_override("margin_left", 16)
	_bottom_margin.add_theme_constant_override("margin_right", 16)
	_bottom_margin.add_theme_constant_override("margin_bottom", 14)
	overlay.add_child(_bottom_margin)

	var bot_center := CenterContainer.new()
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_margin.add_child(bot_center)

	_trail_cta_btn = UITheme.make_button("Explore Trail (Lvl 1)", "framed_green", Vector2(300, 62), 19, 30)
	_trail_cta_btn.name = "WorldExploreTrailButton"
	_trail_cta_btn.pressed.connect(func() -> void:
		var cl: int = int(_gm.call("get_current_level_number")) if _gm != null else 1
		open_trail_requested.emit("all", cl)
	)
	bot_center.add_child(_trail_cta_btn)

	_build_territory_drawer()


func _build_kingdom_shrine(kingdom: String) -> void:
	var meta: Dictionary = MapCatalog.WORLD_KINGDOM_LAYOUT[kingdom]
	var k_idx: int = int(meta["index"])
	var accent: Color = meta["accent"]
	var border_col: Color = meta["border"]
	var card_bg: Color = meta["card_bg"]
	var hero_tid: String = str(meta["hero_theme_id"])
	var terr_info := MapCatalog.get_territory_by_id(hero_tid)
	var mid: String = str(terr_info["mascot_id"])

	var has_hero_world := (_world_bg_tex != null)
	var shrine := Control.new()
	shrine.name = "KingdomShrine_%s" % kingdom
	shrine.custom_minimum_size = Vector2(204, 108) if has_hero_world else Vector2(214, 152)
	shrine.size = shrine.custom_minimum_size
	shrine.mouse_filter = Control.MOUSE_FILTER_PASS
	_zoom_canvas.add_child(shrine)

	var frame := PanelContainer.new()
	if has_hero_world:
		frame.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		frame.offset_top = -54
		frame.offset_left = 4
		frame.offset_right = -4
	else:
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fbg := Color(card_bg.r, card_bg.g, card_bg.b, 0.84) if has_hero_world else card_bg
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(fbg, border_col, 18 if has_hero_world else 24, 2 if has_hero_world else 3, 6))
	shrine.add_child(frame)

	# Approved hero kingdom landscape preview inside portal card (shown when overview diorama absent)
	var tex_rect := TextureRect.new()
	tex_rect.visible = not has_hero_world
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.texture = MapCatalog.load_territory_map_texture(hero_tid, false)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.modulate = Color(1, 1, 1, 0.84)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tex_rect)

	var env_rect := ColorRect.new()
	env_rect.visible = not has_hero_world
	env_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	env_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	env_rect.color = Color(0, 0, 0, 0)
	var mat := ShaderMaterial.new()
	mat.shader = MAP_ENV_SHADER
	mat.set_shader_parameter("kingdom_id", k_idx)
	mat.set_shader_parameter("tint_mix", 0.22)
	env_rect.material = mat
	frame.add_child(env_rect)

	# Bottom readable vignette gradient strip
	var foot := PanelContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if not has_hero_world else Control.PRESET_FULL_RECT)
	if not has_hero_world:
		foot.offset_top = -46
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.03, 0.06, 0.12, 0.0 if has_hero_world else 0.85), Color(1, 1, 1, 0.0), 0, 0))
	frame.add_child(foot)

	var fc := VBoxContainer.new()
	fc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fc.alignment = BoxContainer.ALIGNMENT_CENTER
	fc.add_theme_constant_override("separation", 1)
	foot.add_child(fc)

	var k_title := UITheme.make_label(tr(str(meta["name"])), 14, Color.WHITE, 2)
	k_title.add_theme_color_override("font_color", accent.lightened(0.32))
	fc.add_child(k_title)

	var prog_lbl := UITheme.make_label("0/6 Realms", 11, UITheme.COL_OFFWHITE, 1)
	fc.add_child(prog_lbl)

	# Live animated kingdom guardian mascot perched on top-right sky without covering text
	var mascot := MascotDisplay.new()
	mascot.name = "ShrineMascot_%s" % kingdom
	mascot.position = Vector2(150, 6)
	mascot.configure(mid, "idle", Vector2(56, 56), false)
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shrine.add_child(mascot)

	var active_badge := PanelContainer.new()
	active_badge.visible = false
	active_badge.position = Vector2(8, -10)
	active_badge.size = Vector2(92, 24)
	active_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#19B86B"), Color("#FFE066"), 12, 2, 3))
	active_badge.add_child(UITheme.make_label(tr("You Are Here"), 10, Color.WHITE, 1))
	shrine.add_child(active_badge)

	var lock_pill := PanelContainer.new()
	lock_pill.visible = false
	lock_pill.position = Vector2(10, 10)
	lock_pill.size = Vector2(28, 28)
	lock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1E2433", 0.92), accent, 14, 1, 2))
	var lc := CenterContainer.new()
	lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_pill.add_child(lc)
	lc.add_child(UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(14, 14)))
	shrine.add_child(lock_pill)

	var hit := Button.new()
	hit.name = "KingdomBtn_%s" % kingdom
	hit.flat = true
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		hit.add_theme_stylebox_override(s, empty)
	hit.pressed.connect(func() -> void:
		if _drag_accum > 10.0:
			return
		_open_kingdom_drawer(kingdom)
	)
	shrine.add_child(hit)

	_kingdom_cards[kingdom] = {
		"root": shrine,
		"anchor": meta["anchor"],
		"prog_lbl": prog_lbl,
		"active_badge": active_badge,
		"lock_pill": lock_pill,
		"env_rect": env_rect,
		"mascot": mascot,
	}


func _build_territory_drawer() -> void:
	_drawer_overlay = Control.new()
	_drawer_overlay.name = "KingdomTerritoryDrawer"
	_drawer_overlay.visible = false
	_drawer_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_overlay.z_index = 25
	add_child(_drawer_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.10, 0.72)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_drawer_overlay.visible = false
	)
	_drawer_overlay.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(368, 520)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0A253A"), Color("#4CE4DC"), 24, 3, 10))
	cc.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_bottom", 16)
	card.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pad.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_box)
	_drawer_title = UITheme.make_label("Ocean Kingdom", 22, UITheme.COL_PEARL_GOLD, 2)
	_drawer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_box.add_child(_drawer_title)
	_drawer_sub = UITheme.make_label("6 Territories", 13, UITheme.COL_OFFWHITE, 1)
	_drawer_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_box.add_child(_drawer_sub)

	var close_b := UITheme.make_button("", "light_circle", Vector2(44, 44), 16, 22)
	var dc := CenterContainer.new()
	dc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_b.add_child(dc)
	dc.add_child(UITheme.make_icon("res://assets/textures/ui_home/ui_close_gem.png", Vector2(22, 22)))
	close_b.pressed.connect(func() -> void: _drawer_overlay.visible = false)
	hdr.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_drawer_list = VBoxContainer.new()
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_drawer_list)

	var enter_btn := UITheme.make_button(tr("Open Kingdom Trail"), "framed_green", Vector2(276, 56), 18, 28)
	enter_btn.name = "DrawerOpenTrailButton"
	enter_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	enter_btn.pressed.connect(func() -> void:
		var kd := _active_drawer_kingdom
		_drawer_overlay.visible = false
		var terrs := MapCatalog.get_territories_for_kingdom(kd)
		var focus_lvl := int(terrs[0]["start_level"]) if not terrs.is_empty() else 1
		if _gm != null:
			var cur_lvl: int = int(_gm.call("get_current_level_number"))
			var cur_t := MapCatalog.get_territory_for_level(cur_lvl)
			if str(cur_t["kingdom"]) == kd:
				focus_lvl = cur_lvl
		open_trail_requested.emit(kd, focus_lvl)
	)
	vb.add_child(enter_btn)


func _open_kingdom_drawer(kingdom: String) -> void:
	_active_drawer_kingdom = kingdom
	_populate_drawer(kingdom)
	_drawer_overlay.visible = true


func _populate_drawer(kingdom: String) -> void:
	for ch in _drawer_list.get_children():
		ch.queue_free()
	var km: Dictionary = MapCatalog.WORLD_KINGDOM_LAYOUT.get(kingdom, {})
	var terrs := MapCatalog.get_territories_for_kingdom(kingdom)
	_drawer_title.text = tr(str(km.get("name", "Kingdom")))
	_drawer_sub.text = "%d Territories • %s" % [terrs.size(), str(km.get("subtitle", ""))]

	var done_cnt := 0
	var cur_lvl := 1
	if _gm != null:
		done_cnt = int(_gm.call("get_completed_count"))
		cur_lvl = int(_gm.call("get_current_level_number"))

	for t in terrs:
		var tid: String = str(t["id"])
		var unlocked: bool = _gm == null or bool(_gm.call("is_theme_unlocked", tid))
		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(0, 74)
		var accent: Color = t["glow"]
		row.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color("#11344E") if unlocked else Color("#19212E"),
			accent if unlocked else Color("#52607A"),
			16, 2, 3
		))
		_drawer_list.add_child(row)

		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 10)
		pad.add_theme_constant_override("margin_right", 10)
		pad.add_theme_constant_override("margin_top", 6)
		pad.add_theme_constant_override("margin_bottom", 6)
		row.add_child(pad)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		pad.add_child(hb)

		var prev := TextureRect.new()
		prev.custom_minimum_size = Vector2(46, 58)
		prev.texture = MapCatalog.load_territory_map_texture(tid, true)
		prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		prev.modulate = Color.WHITE if unlocked else Color(0.55, 0.58, 0.65, 0.85)
		hb.add_child(prev)

		var t_mid := str(t.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
		var m_badge := PanelContainer.new()
		m_badge.name = "DrawerMascotBadge_%s" % tid
		m_badge.position = Vector2(22, 34)
		m_badge.size = Vector2(26, 26)
		m_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.05, 0.14, 0.24, 0.90), accent, 13, 1, 2))
		prev.add_child(m_badge)
		var m_port := TextureRect.new()
		m_port.name = "DrawerMascot_%s" % tid
		m_port.texture = MascotCatalog.load_portrait_texture(t_mid)
		m_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		m_port.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_port.set_meta("mascot_id", t_mid)
		m_badge.add_child(m_port)

		var tx_col := VBoxContainer.new()
		tx_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx_col.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(tx_col)

		var n_lbl := UITheme.make_label(str(t["name"]), 15, Color.WHITE if unlocked else Color("#9AA8BE"), 1)
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tx_col.add_child(n_lbl)

		var sl: int = int(t["start_level"])
		var el: int = int(t["end_level"])
		var req: int = int(t["unlock_levels"])
		var sub_txt := "Levels %d–%d" % [sl, el] if unlocked else ("Levels %d–%d • Unlock: %d Cleared (%d/%d)" % [sl, el, req, mini(done_cnt, req), req])
		var s_lbl := UITheme.make_label(sub_txt, 11, accent.lightened(0.25) if unlocked else Color("#8998B2"), 0)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tx_col.add_child(s_lbl)

		var go_btn := UITheme.make_button("View" if unlocked else "Peek", "aqua" if unlocked else "violet", Vector2(78, 40), 13, 15)
		go_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var focus_target := clampi(cur_lvl, sl, el) if (cur_lvl >= sl and cur_lvl <= el) else sl
		go_btn.pressed.connect(func() -> void:
			_drawer_overlay.visible = false
			world_territory_selected.emit(tid, focus_target)
			open_trail_requested.emit(kingdom, focus_target)
		)
		hb.add_child(go_btn)


func _layout_world_nodes() -> void:
	if _viewport_area == null or _zoom_canvas == null:
		return
	var vis := _viewport_area.size
	if vis.x <= 1.0 or vis.y <= 1.0:
		vis = Vector2(540.0, 960.0)
	_zoom_canvas.size = vis
	var has_hero_world := (_world_bg_tex != null)
	var card_w := clampf(vis.x * 0.40, 174.0, 236.0) if has_hero_world else clampf(vis.x * 0.41, 174.0, 260.0)
	var card_h := 106.0 if has_hero_world else clampf(vis.y * 0.165, 132.0, 178.0)

	var pts: Dictionary = {}
	for k in _kingdom_cards.keys():
		var info: Dictionary = _kingdom_cards[k]
		var shrine: Control = info["root"]
		var anch: Vector2 = info["anchor"]
		shrine.custom_minimum_size = Vector2(card_w, card_h)
		shrine.size = Vector2(card_w, card_h)
		var pos := Vector2(anch.x * vis.x - card_w * 0.5, anch.y * vis.y - card_h * 0.5)
		shrine.position = pos
		var m_node: MascotDisplay = info["mascot"]
		m_node.position = Vector2(card_w - 60.0, 0.0 if has_hero_world else 6.0)
		pts[k] = pos + Vector2(card_w * 0.5, card_h * 0.5)

	if _path_canvas != null and pts.has("ocean") and pts.has("ice") and pts.has("fire") and pts.has("heaven"):
		_path_canvas.set_points(pts["ocean"], pts["ice"], pts["fire"], pts["heaven"])
	_apply_zoom_transform()


func _set_zoom(next_z: float) -> void:
	_zoom_level = clampf(next_z, 1.0, 1.65)
	_apply_zoom_transform()


func _apply_zoom_transform() -> void:
	if _zoom_canvas == null or _viewport_area == null:
		return
	var vis := _viewport_area.size
	_zoom_canvas.pivot_offset = vis * 0.5
	_zoom_canvas.scale = Vector2(_zoom_level, _zoom_level)
	var max_pan := (vis * (_zoom_level - 1.0)) * 0.5
	_pan_offset.x = clampf(_pan_offset.x, -max_pan.x, max_pan.x)
	_pan_offset.y = clampf(_pan_offset.y, -max_pan.y, max_pan.y)
	_zoom_canvas.position = _pan_offset


func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_zoom(_zoom_level + 0.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_zoom(_zoom_level - 0.12)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_panning = true
				_last_pointer = mb.position
				_drag_accum = 0.0
			else:
				_panning = false
	elif event is InputEventMouseMotion and _panning:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _last_pointer
		_last_pointer = mm.position
		_drag_accum += delta.length()
		_pan_offset += delta
		_apply_zoom_transform()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
			_drag_accum = 0.0
			if _touches.size() == 2:
				var ks := _touches.keys()
				_prev_pinch_dist = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
		else:
			_touches.erase(st.index)
			_prev_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		_drag_accum += sd.relative.length()
		if _touches.size() == 2:
			var ks := _touches.keys()
			var d := (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
			if _prev_pinch_dist > 1.0:
				_set_zoom(_zoom_level * (d / _prev_pinch_dist))
			_prev_pinch_dist = d
		elif _touches.size() == 1:
			_pan_offset += sd.relative
			_apply_zoom_transform()


class _WorldPathLayer extends Control:
	var _p_ocean := Vector2.ZERO
	var _p_ice := Vector2.ZERO
	var _p_fire := Vector2.ZERO
	var _p_heaven := Vector2.ZERO
	var _t := 0.0

	func set_points(p_o: Vector2, p_i: Vector2, p_f: Vector2, p_h: Vector2) -> void:
		_p_ocean = p_o
		_p_ice = p_i
		_p_fire = p_f
		_p_heaven = p_h
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _p_ocean == Vector2.ZERO:
			return
		_draw_bridge(_p_ocean, _p_ice, Color("#56E5E0"), Color("#A4F4FF"))
		_draw_bridge(_p_ocean, _p_fire, Color("#56E5E0"), Color("#FF9748"))
		_draw_bridge(_p_ice, _p_fire, Color("#8FEAFF"), Color("#FF8736"))
		_draw_bridge(_p_ice, _p_heaven, Color("#8FEAFF"), Color("#FFE082"))
		_draw_bridge(_p_fire, _p_heaven, Color("#FF9B48"), Color("#FFE082"))

	func _draw_bridge(a: Vector2, b: Vector2, c1: Color, c2: Color) -> void:
		var steps := 14
		var mid := (a + b) * 0.5 + Vector2((b.y - a.y) * 0.10, (a.x - b.x) * 0.06)
		for i in range(steps):
			var t0 := float(i) / float(steps)
			var u := 1.0 - t0
			var p := u * u * a + 2.0 * u * t0 * mid + t0 * t0 * b
			var pulse := 0.5 + 0.5 * sin(_t * 3.0 - t0 * 6.0)
			var col := c1.lerp(c2, t0)
			col.a = 0.45 + 0.40 * pulse
			draw_circle(p, 5.5 + 1.8 * pulse, col)
			draw_circle(p, 2.8, Color(1.0, 0.96, 0.84, col.a))
