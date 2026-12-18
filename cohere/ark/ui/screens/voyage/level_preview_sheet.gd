extends ArkBottomSheet

## Phase 5 Level Preview Sheet (spec §5.5): territory/realm header, difficulty badge,
## best stars, groups & moves count, mechanic icons & one-liners, Fair Winds preview,
## optional claimable treasure chest, and Play CTA.

signal play_requested(level_index: int)
signal treasure_claimed(treasure_id: String, from_global_pos: Vector2)

var _level_num: int = 1
var _preview_data: Dictionary = {}

var _top_row: HBoxContainer
var _tier_badge: ArkBadge
var _star_row: ArkStarRow
var _stats_lbl: Label
var _winds_panel: ArkPanel
var _winds_lbl: Label
var _treasure_panel: ArkPanel
var _treasure_lbl: Label
var _treasure_btn: ArkButton
var _mech_hdr: Label
var _mech_list: VBoxContainer
var _play_btn: ArkButton
var _built_body: bool = false


func _ready() -> void:
	name = "LevelPreviewSheet"
	sheet_title = tr("Level Preview")
	super._ready()
	_ensure_body()
	_refresh_view()


func _ensure_body() -> void:
	if _built_body:
		return
	_built_body = true

	_top_row = HBoxContainer.new()
	_top_row.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_content(_top_row)

	_tier_badge = ArkBadge.new()
	_tier_badge.name = "PreviewTierBadge"
	_top_row.add_child(_tier_badge)

	_star_row = ArkStarRow.new()
	_star_row.name = "PreviewStarRow"
	_star_row.star_size = Vector2(26, 26)
	_top_row.add_child(_star_row)

	_stats_lbl = Label.new()
	_stats_lbl.name = "PreviewStatsLabel"
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_content(_stats_lbl)

	_winds_panel = ArkPanel.new()
	_winds_panel.name = "PreviewFairWindsPanel"
	_winds_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_winds_panel)

	var winds_row := HBoxContainer.new()
	winds_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_winds_panel.add_child(winds_row)

	var wind_badge := ArkBadge.new()
	wind_badge.configure("wind", tr("Fair Winds"), "easy")
	winds_row.add_child(wind_badge)

	_winds_lbl = Label.new()
	_winds_lbl.name = "PreviewFairWindsLabel"
	_winds_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_winds_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	winds_row.add_child(_winds_lbl)

	_treasure_panel = ArkPanel.new()
	_treasure_panel.name = "PreviewTreasurePanel"
	_treasure_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_treasure_panel.visible = false
	add_content(_treasure_panel)

	var tr_row := HBoxContainer.new()
	tr_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_treasure_panel.add_child(tr_row)

	var tr_icon := TextureRect.new()
	tr_icon.custom_minimum_size = Vector2(36, 36)
	tr_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(VoyageProgressService.CHEST_ICON_PATH):
		tr_icon.texture = load(VoyageProgressService.CHEST_ICON_PATH) as Texture2D
	tr_row.add_child(tr_icon)

	_treasure_lbl = Label.new()
	_treasure_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_treasure_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_row.add_child(_treasure_lbl)

	_treasure_btn = ArkButton.new()
	_treasure_btn.name = "PreviewClaimChestButton"
	_treasure_btn.variant = "primary"
	_treasure_btn.text = tr("Claim")
	_treasure_btn.custom_minimum_size = Vector2(96, 44)
	_treasure_btn.pressed.connect(_on_claim_treasure_pressed)
	tr_row.add_child(_treasure_btn)

	_mech_hdr = Label.new()
	_mech_hdr.name = "PreviewMechanicsHeader"
	_mech_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_content(_mech_hdr)

	_mech_list = VBoxContainer.new()
	_mech_list.name = "PreviewMechanicsList"
	_mech_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mech_list.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	add_content(_mech_list)

	_play_btn = ArkButton.new()
	_play_btn.name = "PreviewPlayButton"
	_play_btn.variant = "primary"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.base_font_size = 18
	_play_btn.text = tr("Play")
	_play_btn.pressed.connect(_on_play_pressed)
	var panel_vbox := _panel.get_child(0) as VBoxContainer
	if panel_vbox != null:
		panel_vbox.add_child(_play_btn)
	else:
		add_content(_play_btn)


func _layout_sheet() -> void:
	super._layout_sheet()
	if _built_body and _panel != null and _scroll != null and _play_btn != null:
		var stage_sz := _stage.size if _stage != null and _stage.size.y > 1.0 else Vector2(390, 760)
		var max_h := floorf(stage_sz.y * 0.92)
		var footer_h := maxf(_play_btn.get_combined_minimum_size().y, 52.0) + float(ArkTokens.SPACE_MD)
		var desired_h := clampf(_panel.size.y + footer_h, 240.0, max_h)
		var avail_scroll_h := maxf(desired_h - 116.0 - footer_h, 96.0)
		_scroll.custom_minimum_size.y = minf(_scroll.custom_minimum_size.y, avail_scroll_h)
		_panel.size.y = desired_h
		_panel_rest_y = stage_sz.y - desired_h
		if not _dragging:
			_panel.position.y = _panel_rest_y


func on_enter(params: Dictionary) -> void:
	_ensure_body()
	var lvl := int(params.get("level_num", 1))
	configure_for_level(lvl)


func configure_for_level(level_num: int) -> void:
	_ensure_body()
	_level_num = maxi(level_num, 1)
	var gm := get_node_or_null("/root/GameManager")
	_preview_data = VoyageProgressService.get_level_preview_data(_level_num, gm)
	_refresh_view()


func get_preview_data() -> Dictionary:
	return _preview_data.duplicate(true)


func _refresh_view() -> void:
	if not _built_body or _preview_data.is_empty():
		return
	var r := str(_preview_data.get("realm", "ocean"))
	var t_name := str(_preview_data.get("territory_name", "Coral Lagoon"))
	var lvl_num := int(_preview_data.get("level_num", 1))
	set_realm(r)
	set_title("%s · %s" % [t_name, tr("Level %d") % lvl_num])

	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	var tier := str(_preview_data.get("tier", "easy"))
	var tier_lbl := str(_preview_data.get("tier_label", "Easy"))
	_tier_badge.configure("difficulty", tr(tier_lbl), tier)
	_star_row.set_stars(int(_preview_data.get("best_stars", 0)), false)

	var groups := int(_preview_data.get("groups", 2))
	var moves := int(_preview_data.get("moves", 20))
	_stats_lbl.text = tr("%d groups · %d moves") % [groups, moves]
	_stats_lbl.add_theme_font_override("font", disp_f)
	_stats_lbl.add_theme_font_size_override("font_size", body_sz)
	_stats_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	var fw: Dictionary = _preview_data.get("fair_winds", {})
	var b_cnt := int(fw.get("booster_count", 0))
	var fw_streak := int(fw.get("streak", 0))
	_winds_panel.realm = r
	if b_cnt > 0:
		var names_raw: Variant = fw.get("booster_names", [])
		var names_str := ", ".join(PackedStringArray(names_raw)) if names_raw is Array else ""
		_winds_lbl.text = "%d %s (%s)" % [b_cnt, tr("free helpers ready"), names_str]
	else:
		var nxt := FairWindsSystem.next_milestone_info(fw_streak)
		_winds_lbl.text = "%s: %d / %d" % [tr("Streak"), fw_streak, int(nxt["next_target"])]
	_winds_lbl.add_theme_font_override("font", body_f)
	_winds_lbl.add_theme_font_size_override("font_size", cap_sz)
	_winds_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	var tr_spec: Dictionary = _preview_data.get("treasure", {})
	if tr_spec.is_empty():
		_treasure_panel.visible = false
	else:
		_treasure_panel.visible = true
		_treasure_panel.realm = r
		var tr_id := str(tr_spec.get("id", ""))
		var gm := get_node_or_null("/root/GameManager")
		var claimed := bool(_preview_data.get("treasure_claimed", false))
		var claimable := gm != null and bool(gm.call("can_claim_treasure", tr_id))
		var tr_coins := int(tr_spec.get("coins", 0))
		_treasure_lbl.text = "%s · +%d" % [str(tr_spec.get("title", "Chest")), tr_coins]
		_treasure_lbl.add_theme_font_override("font", body_f)
		_treasure_lbl.add_theme_font_size_override("font_size", cap_sz)
		_treasure_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
		_treasure_btn.visible = claimable
		_treasure_btn.disabled = claimed or not claimable

	_mech_hdr.text = tr("Board Highlights")
	_mech_hdr.add_theme_font_override("font", disp_f)
	_mech_hdr.add_theme_font_size_override("font_size", cap_sz)
	_mech_hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	for ch in _mech_list.get_children():
		ch.queue_free()
	var mechs: Array = _preview_data.get("mechanics", [])
	if mechs.is_empty():
		var classic := ArkCardTile.new()
		classic.interactive = false
		classic.configure(tr("Word Merge"), tr("Drag words that belong together."), r, str(VoyageProgressService.REALM_ART.get(r, "")))
		_mech_list.add_child(classic)
	else:
		for m in mechs:
			if not (m is Dictionary):
				continue
			var md := m as Dictionary
			var tile := ArkCardTile.new()
			tile.interactive = false
			tile.configure(tr(str(md.get("title", ""))), tr(str(md.get("desc", ""))), r, str(md.get("icon_path", "")))
			_mech_list.add_child(tile)

	var unlocked := bool(_preview_data.get("unlocked", false))
	_play_btn.set_realm(r)
	_play_btn.disabled = not unlocked
	_play_btn.text = tr("Play") if unlocked else (tr("Reach Level %d to unlock") % lvl_num)
	call_deferred("_layout_sheet")


func _on_claim_treasure_pressed() -> void:
	var tr_spec: Dictionary = _preview_data.get("treasure", {})
	var tr_id := str(tr_spec.get("id", ""))
	if tr_id == "":
		return
	var gm := get_node_or_null("/root/GameManager")
	var res := VoyageProgressService.claim_treasure(tr_id, gm)
	if bool(res.get("ok", false)):
		var from_pos := _treasure_btn.get_global_rect().get_center()
		treasure_claimed.emit(tr_id, from_pos)
		configure_for_level(_level_num)


func _on_play_pressed() -> void:
	if not bool(_preview_data.get("unlocked", false)):
		return
	var idx := int(_preview_data.get("level_index", maxi(_level_num - 1, 0)))
	close_sheet(true)
	play_requested.emit(idx)
