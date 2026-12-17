extends Control

## Phase 3 Voyage Tab (functional territory list over MapCatalog & GameManager).
## Full Voyage Chart carousel & virtualized grid arrives in Phase 5.

signal launch_level_requested(level_index: int)

var _scroll: ScrollContainer
var _header_lbl: Label
var _list: VBoxContainer
var _toast: ArkToast
var _realm: String = "ocean"
var _cards: Array[ArkCardTile] = []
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
	_scroll.name = "VoyageScroll"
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

	var root_col := VBoxContainer.new()
	root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_col.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	pad.add_child(root_col)

	_header_lbl = Label.new()
	_header_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_col.add_child(_header_lbl)

	var jump_btn := ArkButton.new()
	jump_btn.name = "VoyageJumpCurrentButton"
	jump_btn.variant = "secondary"
	jump_btn.text = tr("Jump to current")
	jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jump_btn.pressed.connect(_on_jump_to_current)
	root_col.add_child(jump_btn)

	_list = VBoxContainer.new()
	_list.name = "TerritoryList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	root_col.add_child(_list)

	var territories := MapCatalog.get_chronological_territories()
	for terr in territories:
		var card := ArkCardTile.new()
		card.set_meta(&"territory_id", str(terr.get("id", "")))
		var tid := str(terr.get("id", ""))
		card.tapped.connect(func() -> void: _on_territory_tapped(tid))
		_list.add_child(card)
		_cards.append(card)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)


func on_enter(_params: Dictionary) -> void:
	refresh()


func on_exit() -> void:
	pass


func on_resume() -> void:
	refresh()


func refresh() -> void:
	if _list == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"
	var highest_num: int = (int(gm.call("get_highest_unlocked_index")) + 1) if gm != null else 1
	var total_stars: int = int(gm.call("get_total_stars")) if gm != null else 0
	var max_stars: int = int(gm.call("get_max_stars")) if gm != null else (MapCatalog.TOTAL_CAMPAIGN_LEVELS * 3)

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	_header_lbl.text = "%s · %d / %d ★" % [tr("Voyage Chart"), total_stars, max_stars]
	_header_lbl.add_theme_font_override("font", disp_f)
	_header_lbl.add_theme_font_size_override("font_size", head_sz)
	_header_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	var territories := MapCatalog.get_chronological_territories()
	for i in mini(_cards.size(), territories.size()):
		var terr: Dictionary = territories[i]
		var card := _cards[i]
		var tid := str(terr.get("id", ""))
		var sl := int(terr.get("start_level", 1))
		var el := int(terr.get("end_level", 1))
		var k_name := str(terr.get("kingdom", "ocean"))
		var star_info: Dictionary = gm.call("get_territory_star_progress", tid) if gm != null else {"earned": 0, "max": (el - sl + 1) * 3}
		var unlocked := highest_num >= sl
		var status_str := "%d / %d ★" % [int(star_info["earned"]), int(star_info["max"])] if unlocked else (tr("Reach Level %d to unlock") % sl)
		card.configure(str(terr.get("name", tid)), "%s %d–%d · %s" % [tr("Levels"), sl, el, status_str], k_name)


func _on_jump_to_current() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var cur_idx: int = int(gm.call("get_current_level_index")) if gm != null else 0
	launch_level_requested.emit(cur_idx)


func _on_territory_tapped(tid: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var terr := MapCatalog.get_territory_by_id(tid)
	if terr.is_empty():
		return
	var sl := int(terr.get("start_level", 1))
	var el := int(terr.get("end_level", 1))
	var highest_num: int = (int(gm.call("get_highest_unlocked_index")) + 1) if gm != null else 1
	if highest_num < sl:
		if _toast != null:
			_toast.realm = _realm
			_toast.show_toast(tr("Reach Level %d to unlock") % sl, 2.0)
		return

	var router := get_node_or_null("/root/SceneRouter")
	if router == null:
		return
	var sheet := ArkBottomSheet.new()
	sheet.set_title(str(terr.get("name", tid)))
	sheet.set_realm(str(terr.get("kingdom", "ocean")))

	var info := Label.new()
	info.text = "%s %d–%d" % [tr("Levels"), sl, el]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_content(info)

	var play_lvl := clampi(highest_num, sl, el)
	var play_btn := ArkButton.new()
	play_btn.variant = "primary"
	play_btn.text = "%s · %s" % [tr("Play"), tr("Level %d") % play_lvl]
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var target_idx := play_lvl - 1
	play_btn.pressed.connect(func() -> void:
		router.call("close_sheet", true)
		launch_level_requested.emit(target_idx)
	)
	sheet.add_content(play_btn)

	if play_lvl > sl:
		var replay_btn := ArkButton.new()
		replay_btn.variant = "secondary"
		replay_btn.text = "%s · %s" % [tr("Play"), tr("Level %d") % sl]
		replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var first_idx := sl - 1
		replay_btn.pressed.connect(func() -> void:
			router.call("close_sheet", true)
			launch_level_requested.emit(first_idx)
		)
		sheet.add_content(replay_btn)

	router.call("open_sheet", sheet, {"instant": false})
