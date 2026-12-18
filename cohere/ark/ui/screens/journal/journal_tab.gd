extends Control

## Phase 10/12 Journal Tab (spec §5.8 & §6.11):
## Segments (Word Cards, Rescue Log, Achievements, Stats), live search across
## category titles & words, tappable Word Card detail sheet, lifetime totals,
## and responsive 2-column grid on iPad (>= 700px).

const WORD_CARD_SHEET_SCENE := "res://ark/ui/screens/journal/word_card_sheet.tscn"

var _scroll: ScrollContainer
var _title_lbl: Label
var _seg_flow: HFlowContainer
var _seg_btns: Dictionary = {}
var _search_input: LineEdit
var _content_vbox: VBoxContainer
var _cards_col: GridContainer
var _active_segment: String = "cards"
var _search_query: String = ""
var _realm: String = "ocean"
var _acc_connected: bool = false
var _gm_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_services()
	resized.connect(_update_grid_columns)
	refresh()


func _exit_tree() -> void:
	_disconnect_services()


func _connect_services() -> void:
	if not _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null:
			acc.changed.connect(refresh)
			_acc_connected = true
	if not _gm_connected:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.has_signal("progression_changed"):
			gm.connect("progression_changed", Callable(self, "refresh"))
			_gm_connected = true


func _disconnect_services() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(refresh):
			acc.changed.disconnect(refresh)
		_acc_connected = false
	if _gm_connected:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.has_signal("progression_changed") and gm.is_connected("progression_changed", Callable(self, "refresh")):
			gm.disconnect("progression_changed", Callable(self, "refresh"))
		_gm_connected = false


func get_scroll_container() -> ScrollContainer:
	return _scroll


func _build_ui() -> void:
	if _scroll != null:
		return
	_scroll = ScrollContainer.new()
	_scroll.name = "JournalScroll"
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", ArkTokens.SPACE_MD)
	pad.add_theme_constant_override("margin_right", ArkTokens.SPACE_MD)
	pad.add_theme_constant_override("margin_top", ArkTokens.SPACE_SM)
	pad.add_theme_constant_override("margin_bottom", ArkTokens.SPACE_MD)
	_scroll.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	pad.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.name = "JournalTitleLabel"
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	# Segments
	_seg_flow = HFlowContainer.new()
	_seg_flow.name = "JournalSegments"
	_seg_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seg_flow.add_theme_constant_override("h_separation", 6)
	_seg_flow.add_theme_constant_override("v_separation", 6)
	vbox.add_child(_seg_flow)

	var seg_defs := [
		["cards", "Word Cards"],
		["log", "Rescue Log"],
		["achievements", "Achievements"],
		["stats", "Stats"],
	]
	for sd in seg_defs:
		var seg_k: String = str(sd[0])
		var seg_t: String = str(sd[1])
		var sb := ArkButton.new()
		sb.name = "JournalSeg_%s" % seg_k
		sb.variant = "primary" if seg_k == _active_segment else "secondary"
		sb.base_font_size = 12
		sb.custom_minimum_size = Vector2(84, 44)
		sb.text = tr(seg_t)
		sb.pressed.connect(func() -> void:
			_active_segment = seg_k
			refresh()
		)
		_seg_flow.add_child(sb)
		_seg_btns[seg_k] = sb

	# Live Search Input (Word Cards segment)
	_search_input = LineEdit.new()
	_search_input.name = "JournalSearchInput"
	_search_input.placeholder_text = tr("Search categories or words...")
	_search_input.clear_button_enabled = true
	_search_input.custom_minimum_size = Vector2(0, 44)
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.text_changed.connect(func(new_txt: String) -> void:
		_search_query = new_txt
		_rebuild_segment_body()
	)
	vbox.add_child(_search_input)

	_content_vbox = VBoxContainer.new()
	_content_vbox.name = "JournalBodyVBox"
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	vbox.add_child(_content_vbox)

	_cards_col = GridContainer.new()
	_cards_col.name = "JournalCardsList"
	_cards_col.columns = 1
	_cards_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_col.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	_cards_col.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	vbox.add_child(_cards_col)
	_update_grid_columns()


func on_enter(_params: Dictionary) -> void:
	refresh()


func on_exit() -> void:
	pass


func on_resume() -> void:
	refresh()


func _add_panel_line(parent: VBoxContainer, text_val: String, disp_f: Font, sz: int, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", disp_f)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)


func refresh() -> void:
	if _title_lbl == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	_title_lbl.text = tr("Word Journal")
	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", head_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	for sk: String in _seg_btns.keys():
		var btn := _seg_btns[sk] as ArkButton
		if btn != null:
			btn.variant = "primary" if sk == _active_segment else "secondary"
			btn.set_realm(_realm)

	_search_input.visible = (_active_segment == "cards")
	_search_input.add_theme_font_override("font", body_f)
	_search_input.add_theme_font_size_override("font_size", body_sz)
	_update_grid_columns()
	_rebuild_segment_body()


func _update_grid_columns() -> void:
	if _cards_col == null:
		return
	var w := size.x
	if w <= 1.0:
		var p := get_parent() as Control
		w = p.size.x if p != null and p.size.x > 1.0 else get_viewport_rect().size.x
	_cards_col.columns = 2 if w >= 700.0 else 1


func _rebuild_segment_body() -> void:
	if _content_vbox == null or _cards_col == null:
		return
	for ch in _content_vbox.get_children():
		ch.queue_free()
	for ch2 in _cards_col.get_children():
		ch2.queue_free()

	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	match _active_segment:
		"cards":
			_cards_col.visible = true
			var all_cards := WordJournalService.get_collected_cards(st)
			var filtered := WordJournalService.search_cards(all_cards, _search_query)

			var hdr := Label.new()
			hdr.text = "%s (%d / %d)" % [tr("Collected Word Cards"), filtered.size(), all_cards.size()]
			hdr.add_theme_font_override("font", disp_f)
			hdr.add_theme_font_size_override("font_size", body_sz)
			hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
			_content_vbox.add_child(hdr)

			if filtered.is_empty():
				var empty_panel := ArkPanel.new()
				empty_panel.realm = _realm
				empty_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var el := Label.new()
				el.text = tr("No Word Cards match your search.") if _search_query.strip_edges() != "" else tr("Complete a group to collect your first Word Card.")
				el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				el.add_theme_font_override("font", body_f)
				el.add_theme_font_size_override("font_size", body_sz)
				el.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
				empty_panel.add_child(el)
				_cards_col.add_child(empty_panel)
			else:
				var shown := mini(filtered.size(), 40)
				for i in shown:
					var c_dict: Dictionary = filtered[i]
					var tile := ArkCardTile.new()
					tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var c_title := str(c_dict.get("title", ""))
					var c_words: Array = c_dict.get("words", []) if c_dict.get("words") is Array else []
					var joined := ", ".join(PackedStringArray(c_words))
					var c_sub := joined if joined != "" else tr("Discovered Word Card")
					var c_realm := str(c_dict.get("realm", _realm))
					tile.configure(c_title, c_sub, c_realm)
					tile.tapped.connect(func() -> void:
						var router := ArkTheme.get_service(self, "SceneRouter")
						if router != null:
							router.call("open_sheet", WORD_CARD_SHEET_SCENE, {
								"card": c_dict,
								"realm": c_realm,
								"instant": DisplayServer.get_name() == "headless",
							})
					)
					_cards_col.add_child(tile)

		"log":
			_cards_col.visible = false
			var log_panel := ArkPanel.new()
			log_panel.realm = _realm
			log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_content_vbox.add_child(log_panel)
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 6)
			log_panel.add_child(col)
			var rsum := RosterService.get_rescue_log_summary(st)
			_add_panel_line(col, "%s: %d" % [tr("Total Rescued"), int(rsum.get("total_rescued", 0))], disp_f, body_sz, ArkTokens.ACCENT_GOLD)
			_add_panel_line(col, "%s: %d / 30" % [tr("Friends Welcomed"), int(rsum.get("friends_count", 0))], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			var by_r: Dictionary = rsum.get("by_realm", {}) if rsum.get("by_realm") is Dictionary else {}
			for rk in ["ocean", "fire", "ice", "heaven"]:
				_add_panel_line(col, "%s Kingdom: %d" % [str(rk).capitalize(), int(by_r.get(rk, 0))], body_f, cap_sz, ArkTokens.TEXT_MUTED)

		"achievements":
			_cards_col.visible = false
			var a_list := AchievementsService.get_entries_with_status(st)
			var unl_cnt := 0
			for ae in a_list:
				if bool(ae.get("unlocked", false)):
					unl_cnt += 1
			var ahdr := Label.new()
			ahdr.text = "%s: %d / %d" % [tr("Achievements"), unl_cnt, a_list.size()]
			ahdr.add_theme_font_override("font", disp_f)
			ahdr.add_theme_font_size_override("font_size", body_sz)
			ahdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
			_content_vbox.add_child(ahdr)

			for ae in a_list:
				var is_u := bool(ae.get("unlocked", false))
				var p := ArkPanel.new()
				p.realm = _realm
				p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_content_vbox.add_child(p)
				var pc := VBoxContainer.new()
				p.add_child(pc)
				_add_panel_line(pc, "%s %s" % ["★" if is_u else "○", str(ae.get("title", ""))], disp_f, body_sz, ArkTokens.ACCENT_GOLD if is_u else ArkTokens.TEXT_MUTED)
				_add_panel_line(pc, str(ae.get("subtitle", "")), body_f, cap_sz, ArkTokens.TEXT_PRIMARY if is_u else ArkTokens.TEXT_MUTED)

		"stats":
			_cards_col.visible = false
			var completed := int(gm.call("get_completed_count")) if gm != null else 0
			var stars := int(gm.call("get_total_stars")) if gm != null else 0
			var rescued := int(gm.call("get_total_animals_rescued")) if gm != null else 0
			var roster: Variant = st.get("roster", [])
			var roster_cnt := (roster as Array).size() if roster is Array else 0
			var cs: Dictionary = st.get("combo_stats", {}) if st.get("combo_stats") is Dictionary else {}
			var fw: Dictionary = st.get("fair_winds", {}) if st.get("fair_winds") is Dictionary else {}
			var fest := FestivalService.get_status(st)
			var rank := SaveService.compute_voyage_rank(stars)

			var stats_panel := ArkPanel.new()
			stats_panel.realm = _realm
			stats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_content_vbox.add_child(stats_panel)
			var scol := VBoxContainer.new()
			scol.add_theme_constant_override("separation", 6)
			stats_panel.add_child(scol)

			_add_panel_line(scol, "%s: %s" % [tr("Voyage Rank"), rank], disp_f, body_sz, ArkTokens.ACCENT_GOLD)
			_add_panel_line(scol, "%s: %d / %d" % [tr("Levels Completed"), completed, LevelRepository.count()], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			_add_panel_line(scol, "%s: %d / %d ★" % [tr("Stars"), stars, LevelRepository.count() * 3], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			_add_panel_line(scol, "%s: %d" % [tr("Baby Animals Rescued"), rescued], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			_add_panel_line(scol, "%s: %d / 30" % [tr("Friends Aboard"), roster_cnt], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			_add_panel_line(scol, "%s: x%d · %s: %d" % [tr("Best Combo"), maxi(int(cs.get("best_combo", 0)), 1), tr("Best Fair Winds"), int(fw.get("best_streak", 0))], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
			_add_panel_line(scol, "%s: %d" % [tr("Festival Badges"), int(fest.get("badges_count", 0))], body_f, body_sz, ArkTokens.TEXT_PRIMARY)
