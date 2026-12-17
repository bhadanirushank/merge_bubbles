extends ArkBottomSheet

## Phase 5 Virtualized Level Grid Sheet (spec §5.5, AC-5.1):
## 5 columns on phone / 6 columns on iPad; pools strictly <= (visible_rows + 2) rows
## inside a sized spacer so 130+ and 2,350-level ranges scroll smoothly at >= 58 fps.

signal play_requested(level_index: int)
signal treasure_claimed(treasure_id: String, from_global_pos: Vector2)

const PREVIEW_SHEET_SCENE := "res://ark/ui/screens/voyage/level_preview_sheet.tscn"
const STAR_GOLD_PATH := "res://assets/textures/icon_star_gold.png"
const STAR_EMPTY_PATH := "res://assets/textures/icon_star_empty.png"
const RESCUE_ICON_PATH := "res://assets/textures/ui_home/ui_heart_gem.png"


class _LevelGridCell extends PanelContainer:
	signal cell_tapped(level_num: int)

	var level_num: int = 0
	var unlocked: bool = false
	var is_current: bool = false
	var _num_lbl: Label
	var _marker_lbl: Label
	var _stars: Array[TextureRect] = []
	var _rescue_icon: TextureRect
	var _chest_icon: TextureRect
	var _lock_lbl: Label
	var _styles: Dictionary = {}
	var _tex_gold: Texture2D
	var _tex_empty: Texture2D
	var _tex_rescue: Texture2D
	var _tex_chest: Texture2D
	var _bound_key: String = ""

	func setup(styles: Dictionary, t_gold: Texture2D, t_empty: Texture2D, t_rescue: Texture2D, t_chest: Texture2D, disp_f: Font, body_f: Font) -> void:
		_styles = styles
		_tex_gold = t_gold
		_tex_empty = t_empty
		_tex_rescue = t_rescue
		_tex_chest = t_chest
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 2)
		col.add_child(top)

		_num_lbl = Label.new()
		_num_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_num_lbl.add_theme_font_override("font", disp_f)
		_num_lbl.add_theme_font_size_override("font_size", 15)
		top.add_child(_num_lbl)

		_marker_lbl = Label.new()
		_marker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_marker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_lbl.add_theme_font_override("font", body_f)
		_marker_lbl.add_theme_font_size_override("font_size", 12)
		top.add_child(_marker_lbl)

		var mid := HBoxContainer.new()
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 2)
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(mid)

		for _i in 3:
			var sr := TextureRect.new()
			sr.custom_minimum_size = Vector2(12, 12)
			sr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mid.add_child(sr)
			_stars.append(sr)

		var bot := HBoxContainer.new()
		bot.alignment = BoxContainer.ALIGNMENT_CENTER
		bot.add_theme_constant_override("separation", 4)
		bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bot)

		_rescue_icon = TextureRect.new()
		_rescue_icon.custom_minimum_size = Vector2(14, 14)
		_rescue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_rescue_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_rescue_icon.texture = _tex_rescue
		_rescue_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bot.add_child(_rescue_icon)

		_chest_icon = TextureRect.new()
		_chest_icon.custom_minimum_size = Vector2(14, 14)
		_chest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_chest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_chest_icon.texture = _tex_chest
		_chest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bot.add_child(_chest_icon)

		_lock_lbl = Label.new()
		_lock_lbl.text = "🔒"
		_lock_lbl.add_theme_font_override("font", body_f)
		_lock_lbl.add_theme_font_size_override("font_size", 11)
		_lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bot.add_child(_lock_lbl)

	func bind(data: Dictionary, cell_sz: Vector2, force: bool = false) -> void:
		custom_minimum_size = cell_sz
		size = cell_sz
		var ln := int(data.get("level_num", 0))
		var unl := bool(data.get("unlocked", false))
		var comp := bool(data.get("completed", false))
		var cur := bool(data.get("is_current", false))
		var st_cnt := int(data.get("stars", 0))
		var marker := str(data.get("tier_marker", ""))
		var rescue := bool(data.get("has_rescue", false))
		var has_tr := bool(data.get("has_treasure", false))
		var tr_claimable := bool(data.get("treasure_claimable", false))
		var tr_claimed := bool(data.get("treasure_claimed", false))
		var next_key := "%d|%d|%d|%d|%d|%s|%d|%d|%d|%d" % [
			ln, int(unl), int(comp), int(cur), st_cnt, marker, int(rescue), int(has_tr), int(tr_claimable), int(tr_claimed)
		]
		if not force and next_key == _bound_key:
			return
		_bound_key = next_key
		level_num = ln
		unlocked = unl
		is_current = cur

		_num_lbl.text = str(ln)
		_marker_lbl.text = marker
		_marker_lbl.visible = marker != ""

		var state_key := "locked"
		if cur:
			state_key = "current"
		elif comp:
			state_key = "completed"
		elif unl:
			state_key = "unlocked"

		if _styles.has(state_key):
			add_theme_stylebox_override("panel", _styles[state_key] as StyleBox)

		_num_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if cur else (ArkTokens.TEXT_PRIMARY if unl else ArkTokens.TEXT_MUTED))
		modulate = Color.WHITE if unl else Color(0.75, 0.80, 0.88, 0.68)

		for i in 3:
			var sr := _stars[i]
			sr.visible = comp or st_cnt > 0
			sr.texture = _tex_gold if i < st_cnt else _tex_empty
			sr.modulate = Color.WHITE if i < st_cnt else Color(0.7, 0.78, 0.85, 0.45)

		_rescue_icon.visible = rescue
		_chest_icon.visible = has_tr
		if has_tr:
			_chest_icon.modulate = Color(1.0, 0.92, 0.45, 1.0) if tr_claimable else (Color(0.7, 0.75, 0.8, 0.45) if tr_claimed else Color.WHITE)
		_lock_lbl.visible = not unl

		var mk := get_node_or_null("/root/MotionKit")
		if mk != null:
			mk.call("kill_node_tweens", self)
			modulate.a = 1.0 if unl else 0.68
			if cur:
				mk.call("glow_loop", self, 0.80, 1.0, 1.8)

	func _gui_input(event: InputEvent) -> void:
		if level_num <= 0:
			return
		var pressed_now := false
		var released_now := false
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				pressed_now = mb.pressed
				released_now = not mb.pressed
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			pressed_now = st.pressed
			released_now = not st.pressed

		if pressed_now:
			var mk := get_node_or_null("/root/MotionKit")
			if mk != null:
				mk.call("press", self, "ocean")
		elif released_now:
			var mk := get_node_or_null("/root/MotionKit")
			if mk != null:
				mk.call("release", self, "ocean")
			var ig := get_node_or_null("/root/InputGuard")
			if ig == null or bool(ig.call("can_accept_tap", "grid_cell_%d" % level_num, 260)):
				cell_tapped.emit(level_num)


var _territory_id: String = "ocean_coral_lagoon"
var _start_level: int = 1
var _end_level: int = 10
var _cols: int = 5
var _visible_rows: int = 5
var _total_rows: int = 2
var _cell_size: Vector2 = Vector2(60, 70)
var _row_stride: float = 78.0
var _grid_view_h: float = 420.0
var _first_pool_row: int = -1
var _last_lock_notice: String = ""
var _claimable_tr_id: String = ""

var _hdr_row: HBoxContainer
var _hdr_info: Label
var _chest_btn: ArkButton
var _grid_scroll: ScrollContainer
var _grid_spacer: Control
var _row_pool: Array[HBoxContainer] = []
var _cell_pool: Array[_LevelGridCell] = []
var _toast: ArkToast
var _built_body: bool = false

var _cached_styles: Dictionary = {}
var _cached_realm_style: String = ""
var _tex_gold: Texture2D
var _tex_empty: Texture2D
var _tex_rescue: Texture2D
var _tex_chest: Texture2D


func _ready() -> void:
	name = "LevelGridSheet"
	sheet_title = tr("Levels")
	super._ready()
	_preload_shared_textures()
	_ensure_body()
	_rebuild_pool()


func _preload_shared_textures() -> void:
	if _tex_gold == null and ResourceLoader.exists(STAR_GOLD_PATH):
		_tex_gold = load(STAR_GOLD_PATH) as Texture2D
	if _tex_empty == null and ResourceLoader.exists(STAR_EMPTY_PATH):
		_tex_empty = load(STAR_EMPTY_PATH) as Texture2D
	if _tex_rescue == null and ResourceLoader.exists(RESCUE_ICON_PATH):
		_tex_rescue = load(RESCUE_ICON_PATH) as Texture2D
	if _tex_chest == null and ResourceLoader.exists(VoyageProgressService.CHEST_ICON_PATH):
		_tex_chest = load(VoyageProgressService.CHEST_ICON_PATH) as Texture2D


func _ensure_styles() -> void:
	if _cached_realm_style == realm and not _cached_styles.is_empty():
		return
	_cached_realm_style = realm
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var surf: Color = rt["surface_raised"]
	var edge: Color = rt["edge"]
	_cached_styles = {
		"current": ArkTheme._make_box(Color(surf.r + 0.08, surf.g + 0.14, surf.b + 0.14, 0.98), ArkTokens.ACCENT_GOLD, 12, 2, 6, 4, 2),
		"completed": ArkTheme._make_box(Color(surf.r, surf.g + 0.05, surf.b + 0.05, 0.92), edge, 12, 2, 6, 4, 2),
		"unlocked": ArkTheme._make_box(surf, edge, 12, 1, 6, 4, 1),
		"locked": ArkTheme._make_box(Color(0.05, 0.09, 0.14, 0.65), Color(0.30, 0.40, 0.50, 0.45), 12, 1, 6, 4, 0),
	}


func _ensure_body() -> void:
	if _built_body:
		return
	_built_body = true
	_preload_shared_textures()

	_hdr_row = HBoxContainer.new()
	_hdr_row.name = "GridHeaderRow"
	_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	add_content(_hdr_row)

	_hdr_info = Label.new()
	_hdr_info.name = "GridHeaderInfo"
	_hdr_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hdr_row.add_child(_hdr_info)

	_chest_btn = ArkButton.new()
	_chest_btn.name = "GridClaimChestButton"
	_chest_btn.variant = "primary"
	_chest_btn.custom_minimum_size = Vector2(132, 44)
	_chest_btn.visible = false
	_chest_btn.pressed.connect(_on_claim_chest_pressed)
	_hdr_row.add_child(_chest_btn)

	_grid_scroll = ScrollContainer.new()
	_grid_scroll.name = "LevelGridScroll"
	_grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
	add_content(_grid_scroll)

	_grid_spacer = Control.new()
	_grid_spacer.name = "GridSpacer"
	_grid_spacer.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid_scroll.add_child(_grid_spacer)

	_toast = ArkToast.new()
	_toast.visible = false
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)


func on_enter(params: Dictionary) -> void:
	_ensure_body()
	if params.has("territory_id"):
		open_territory(str(params["territory_id"]))
	elif params.has("start_level") and params.has("end_level"):
		open_level_range(int(params["start_level"]), int(params["end_level"]), str(params.get("realm", "ocean")), str(params.get("title", "Levels")))
	if params.has("scroll_to_level"):
		scroll_to_level(int(params["scroll_to_level"]))


func open_territory(territory_id: String) -> void:
	_territory_id = territory_id
	var terr := MapCatalog.get_territory_by_id(territory_id)
	var sl := int(terr.get("start_level", 1))
	var el := int(terr.get("end_level", 10))
	var r := str(terr.get("kingdom", "ocean"))
	var t_name := str(terr.get("name", territory_id))
	open_level_range(sl, el, r, t_name)


func open_level_range(start_lvl: int, end_lvl: int, realm_id: String, title_str: String) -> void:
	_ensure_body()
	_start_level = maxi(start_lvl, 1)
	_end_level = maxi(end_lvl, _start_level)
	set_realm(realm_id)
	set_title(title_str)
	_refresh_header()
	_rebuild_pool()


func _refresh_header() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	var body_f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	var terr := MapCatalog.get_territory_by_id(_territory_id)
	var t_sum := VoyageProgressService.get_territory_summary(terr, gm)
	_hdr_info.text = "%s %d–%d · %d / %d ★" % [tr("Levels"), _start_level, _end_level, int(t_sum["stars_earned"]), int(t_sum["stars_max"])]
	_hdr_info.add_theme_font_override("font", body_f)
	_hdr_info.add_theme_font_size_override("font_size", cap_sz)
	_hdr_info.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	var claimable: Dictionary = t_sum.get("claimable_treasure", {})
	if claimable.is_empty():
		_claimable_tr_id = ""
		_chest_btn.visible = false
	else:
		_claimable_tr_id = str(claimable.get("id", ""))
		_chest_btn.set_realm(realm)
		_chest_btn.text = "%s +%d" % [tr("Claim"), int(claimable.get("coins", 0))]
		_chest_btn.visible = true


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)
	_ensure_body()
	_rebuild_pool()


func _compute_grid_metrics() -> void:
	var vp_override_v: Variant = _safe_area.get("_viewport_override")
	var vp_override: Vector2 = vp_override_v as Vector2 if vp_override_v is Vector2 else Vector2.ZERO
	var vp_w := vp_override.x if vp_override.x > 1.0 else (size.x if size.x > 1.0 else get_viewport_rect().size.x)
	if vp_w <= 1.0:
		vp_w = 390.0
	var vp_h := vp_override.y if vp_override.y > 1.0 else (size.y if size.y > 1.0 else get_viewport_rect().size.y)
	if vp_h <= 1.0:
		vp_h = 844.0
	var ins := _safe_area.get_resolved_insets()
	var safe_w := maxf(vp_w - float(ins["left"] + ins["right"]), 240.0)
	var safe_h := maxf(vp_h - float(ins["top"] + ins["bottom"]), 320.0)
	var max_w := minf(safe_w, 560.0)
	var max_h := floorf(safe_h * 0.92)
	var inner_w := maxf(max_w - 40.0, 200.0)

	_cols = 6 if vp_w >= 720.0 else 5
	var col_gap := 6.0
	var avail_w := maxf(inner_w - 14.0, 180.0)
	var cell_w := floorf((avail_w - col_gap * float(_cols - 1)) / float(_cols))
	var cell_h := maxf(68.0, floorf(cell_w * 1.12))
	_cell_size = Vector2(cell_w, cell_h)
	_row_stride = cell_h + 8.0
	_grid_view_h = clampf(max_h - 196.0, 220.0, 740.0)

	var total_lvls := maxi(_end_level - _start_level + 1, 1)
	_total_rows = int(ceil(float(total_lvls) / float(_cols)))
	_visible_rows = maxi(int(ceil(_grid_view_h / _row_stride)), 1)

	_grid_scroll.custom_minimum_size = Vector2(inner_w, _grid_view_h)
	_grid_spacer.custom_minimum_size = Vector2(avail_w, float(_total_rows) * _row_stride)


func _rebuild_pool() -> void:
	if not _built_body:
		return
	_ensure_styles()
	_compute_grid_metrics()

	for r in _row_pool:
		if is_instance_valid(r):
			r.queue_free()
	_row_pool.clear()
	_cell_pool.clear()
	_first_pool_row = -1

	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font

	var pool_rows := mini(_total_rows, _visible_rows + 2)
	for _ri in pool_rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_grid_spacer.add_child(row)
		_row_pool.append(row)
		for _ci in _cols:
			var cell := _LevelGridCell.new()
			cell.setup(_cached_styles, _tex_gold, _tex_empty, _tex_rescue, _tex_chest, disp_f, body_f)
			cell.cell_tapped.connect(tap_level)
			row.add_child(cell)
			_cell_pool.append(cell)

	_update_visible_rows(_grid_scroll.scroll_vertical, true)
	call_deferred("_layout_sheet")


func _on_scroll_changed(val: float) -> void:
	_update_visible_rows(val, false)


func _update_visible_rows(scroll_y: float, force_bind: bool = false) -> void:
	if _row_pool.is_empty():
		return
	var gm := get_node_or_null("/root/GameManager")
	var pool_rows := _row_pool.size()
	var top_vis := int(floor(maxf(scroll_y, 0.0) / _row_stride))
	var first_row := clampi(top_vis - 1, 0, maxi(_total_rows - pool_rows, 0))
	if not force_bind and first_row == _first_pool_row:
		return
	_first_pool_row = first_row

	for r_i in pool_rows:
		var data_row := first_row + r_i
		var row := _row_pool[r_i]
		row.position = Vector2(0.0, float(data_row) * _row_stride)
		row.size = Vector2(_grid_spacer.custom_minimum_size.x, _cell_size.y)
		for c_i in _cols:
			var cell := _cell_pool[r_i * _cols + c_i]
			var lvl := _start_level + data_row * _cols + c_i
			if lvl <= _end_level:
				cell.visible = true
				var cdata := VoyageProgressService.get_level_cell_data(lvl, gm)
				cell.bind(cdata, _cell_size, force_bind)
			else:
				cell.visible = false
				cell.level_num = 0


func _layout_sheet() -> void:
	super._layout_sheet()
	if _built_body:
		var prev_cols := _cols
		var prev_vis := _visible_rows
		_compute_grid_metrics()
		if prev_cols != _cols or prev_vis != _visible_rows:
			_rebuild_pool()


func get_columns() -> int:
	return _cols


func get_visible_row_capacity() -> int:
	return _visible_rows


func get_instantiated_cell_count() -> int:
	var cnt := 0
	for c in _cell_pool:
		if is_instance_valid(c):
			cnt += 1
	return cnt


func scroll_to_level(level_num: int) -> void:
	var clamped := clampi(level_num, _start_level, _end_level)
	var row_idx := int((clamped - _start_level) / maxi(_cols, 1))
	var max_scroll := maxf(_grid_spacer.custom_minimum_size.y - _grid_view_h, 0.0)
	var target_y := clampf(float(row_idx) * _row_stride - _row_stride, 0.0, max_scroll)
	_grid_scroll.scroll_vertical = int(round(target_y))
	_update_visible_rows(target_y, true)


func get_cell_for_level(level_num: int) -> Control:
	for c in _cell_pool:
		if is_instance_valid(c) and c.visible and c.level_num == level_num:
			return c
	return null


func get_last_lock_notice() -> String:
	return _last_lock_notice


func tap_level(level_num: int) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var cdata := VoyageProgressService.get_level_cell_data(level_num, gm)
	if not bool(cdata.get("unlocked", false)):
		_last_lock_notice = tr("Reach Level %d to unlock") % level_num
		if _toast != null:
			_toast.realm = realm
			_toast.show_toast(_last_lock_notice, 2.0)
		var cell := get_cell_for_level(level_num)
		var mk := get_node_or_null("/root/MotionKit")
		if cell != null and mk != null:
			mk.call("shake_soft", cell, 5.0, 0.18)
		return

	var router := get_node_or_null("/root/SceneRouter")
	if router != null and is_inside_tree():
		var preview := router.call("open_sheet", PREVIEW_SHEET_SCENE, {"level_num": level_num, "instant": DisplayServer.get_name() == "headless"}) as Control
		if preview != null:
			if preview.has_signal("play_requested"):
				preview.connect("play_requested", func(idx: int) -> void:
					close_sheet(true)
					play_requested.emit(idx)
				)
			if preview.has_signal("treasure_claimed"):
				preview.connect("treasure_claimed", func(tr_id: String, from_p: Vector2) -> void:
					_refresh_header()
					_update_visible_rows(_grid_scroll.scroll_vertical, true)
					treasure_claimed.emit(tr_id, from_p)
				)


func _on_claim_chest_pressed() -> void:
	if _claimable_tr_id == "":
		return
	var gm := get_node_or_null("/root/GameManager")
	var res := VoyageProgressService.claim_treasure(_claimable_tr_id, gm)
	if bool(res.get("ok", false)):
		var from_p := _chest_btn.get_global_rect().get_center()
		var claimed_id := _claimable_tr_id
		_refresh_header()
		_update_visible_rows(_grid_scroll.scroll_vertical, true)
		treasure_claimed.emit(claimed_id, from_p)
