extends Control

## Phase 3 Journal Tab (real Stats & discovered Word Cards from GameManager / SaveService).
## Word Card search & full segments arrive in Phase 10.

var _scroll: ScrollContainer
var _title_lbl: Label
var _stats_panel: ArkPanel
var _stats_col: VBoxContainer
var _cards_hdr: Label
var _cards_col: VBoxContainer
var _realm: String = "ocean"
var _acc_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_acc()
	refresh()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(refresh):
			acc.changed.disconnect(refresh)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.changed.connect(refresh)
		_acc_connected = true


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
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	_stats_panel = ArkPanel.new()
	_stats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_stats_panel)

	_stats_col = VBoxContainer.new()
	_stats_col.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_stats_panel.add_child(_stats_col)

	_cards_hdr = Label.new()
	_cards_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_cards_hdr)

	_cards_col = VBoxContainer.new()
	_cards_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	vbox.add_child(_cards_col)


func on_enter(_params: Dictionary) -> void:
	refresh()


func on_exit() -> void:
	pass


func on_resume() -> void:
	refresh()


func _add_stat_line(text_val: String, body_f: Font, body_sz: int) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", body_f)
	lbl.add_theme_font_size_override("font_size", body_sz)
	lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_stats_col.add_child(lbl)


func refresh() -> void:
	if _stats_col == null:
		return
	for ch in _stats_col.get_children():
		ch.queue_free()
	for ch2 in _cards_col.get_children():
		ch2.queue_free()

	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var completed := int(gm.call("get_completed_count")) if gm != null else 0
	var stars := int(gm.call("get_total_stars")) if gm != null else 0
	var rescued := int(gm.call("get_total_animals_rescued")) if gm != null else 0
	var discovered: Array = gm.call("get_discovered_categories") if gm != null else []
	var j_dict: Dictionary = st.get("journal", {}) if st.get("journal") is Dictionary else {}
	var j_cards: Array = j_dict.get("cards", []) if j_dict.get("cards") is Array else []
	var card_words_by_title := {}
	for jc in j_cards:
		if jc is Dictionary:
			var t_str := str((jc as Dictionary).get("title", ""))
			if t_str != "":
				if not discovered.has(t_str):
					discovered.append(t_str)
				var w_arr: Variant = (jc as Dictionary).get("words", [])
				if w_arr is Array and not (w_arr as Array).is_empty():
					var joined_w := PackedStringArray()
					for w in (w_arr as Array):
						joined_w.append(str(w))
					card_words_by_title[t_str] = ", ".join(joined_w)
	var roster: Variant = st.get("roster", [])
	var roster_cnt := (roster as Array).size() if roster is Array else 0
	var cs: Dictionary = st.get("combo_stats", {}) if st.get("combo_stats") is Dictionary else {}
	var fw: Dictionary = st.get("fair_winds", {}) if st.get("fair_winds") is Dictionary else {}
	var rank := SaveService.compute_voyage_rank(stars)

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	_title_lbl.text = tr("Journal & Stats")
	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", head_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_add_stat_line("%s: %s" % [tr("Voyage Rank"), rank], body_f, body_sz)
	_add_stat_line("%s: %d / %d" % [tr("Levels Completed"), completed, LevelRepository.count()], body_f, body_sz)
	_add_stat_line("%s: %d / %d ★" % [tr("Stars"), stars, LevelRepository.count() * 3], body_f, body_sz)
	_add_stat_line("%s: %d" % [tr("Baby Animals Rescued"), rescued], body_f, body_sz)
	_add_stat_line("%s: %d / 30" % [tr("Friends Aboard"), roster_cnt], body_f, body_sz)
	_add_stat_line("%s: %d" % [tr("Groups Discovered"), discovered.size()], body_f, body_sz)
	_add_stat_line("%s: x%d · %s: %d" % [tr("Best Combo"), maxi(int(cs.get("best_combo", 0)), 1), tr("Best Fair Winds"), int(fw.get("best_streak", 0))], body_f, body_sz)

	_cards_hdr.text = "%s (%d)" % [tr("Word Cards"), discovered.size()]
	_cards_hdr.add_theme_font_override("font", disp_f)
	_cards_hdr.add_theme_font_size_override("font_size", int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY)
	_cards_hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	if discovered.is_empty():
		var empty_card := ArkPanel.new()
		empty_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var empty_lbl := Label.new()
		empty_lbl.text = tr("Complete a group to collect your first Word Card.")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_override("font", body_f)
		empty_lbl.add_theme_font_size_override("font_size", body_sz)
		empty_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
		empty_card.add_child(empty_lbl)
		_cards_col.add_child(empty_card)
	else:
		var shown := mini(discovered.size(), 20)
		for i in shown:
			var tile := ArkCardTile.new()
			var c_title := str(discovered[i])
			var c_sub := str(card_words_by_title.get(c_title, tr("Discovered Word Card")))
			tile.configure(c_title, c_sub, _realm)
			_cards_col.add_child(tile)
