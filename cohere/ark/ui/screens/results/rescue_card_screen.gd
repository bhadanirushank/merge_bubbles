class_name RescueCardScreen
extends Control

## Phase 6 Rescue Card Results Screen (spec §5.6 & §8):
## Displays "Rescued!" / "Voyage on!", animated ArkStarRow, EconomyService coin
## breakdown lines + total, rescued friend / territory mascot moment, Fair Winds
## progress, unlock notices, and Next Level / Voyage actions.

const MAIN_SCENE := "res://scenes/main.tscn"
const HEARTS_SHEET_SCENE := "res://ark/ui/screens/shell/hearts_sheet.tscn"
const COIN_TEX_PATH := "res://assets/textures/ui_home/ui_coin_medallion.png"

var _summary: Dictionary = {}
var _realm: String = "ocean"
var _return_tab: int = 1
var _navigated: bool = false
var _built: bool = false
var _acc_connected: bool = false
var _tide_player: TreasureTide.TidePlayer = null

var _backdrop: ArkRealmBackdrop
var _safe_area: ArkSafeAreaContainer
var _card_wrap: CenterContainer
var _card_panel: ArkPanel
var _scroll: ScrollContainer
var _vbox: VBoxContainer
var _title_lbl: Label
var _sub_row: HBoxContainer
var _sub_lbl: Label
var _tier_badge: ArkBadge
var _star_row: ArkStarRow
var _mascot_panel: ArkPanel
var _mascot_wrap: CenterContainer
var _mascot: MascotDisplay
var _mascot_lbl: Label
var _breakdown_panel: ArkPanel
var _breakdown_col: VBoxContainer
var _tot_cap_lbl: Label
var _total_lbl: Label
var _winds_panel: ArkPanel
var _winds_lbl: Label
var _unlock_panel: ArkPanel
var _unlock_lbl: Label
var _btn_col: VBoxContainer
var _next_btn: ArkButton
var _voyage_btn: ArkButton


func _ready() -> void:
	name = "RescueCardScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_connect_acc()
	_refresh_view(false)
	resized.connect(_update_card_width)


func _exit_tree() -> void:
	if _tide_player != null and is_instance_valid(_tide_player):
		_tide_player.fast_forward()
		_tide_player.queue_free()
		_tide_player = null
	if _acc_connected:
		var acc := ArkTheme.get_service(self, "AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_fonts_and_colors):
			acc.changed.disconnect(_apply_fonts_and_colors)
		_acc_connected = false


func _gui_input(event: InputEvent) -> void:
	if _tide_player != null and is_instance_valid(_tide_player) and not _tide_player.is_completed():
		var tapped := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		if tapped:
			_tide_player.fast_forward()
			accept_event()


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_fonts_and_colors)
		_acc_connected = true


func _build_ui() -> void:
	if _built:
		return
	_built = true

	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "RescueBackdrop"
	add_child(_backdrop)

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "RescueCardSafeArea"
	_safe_area.extra_padding = ArkTokens.SPACE_MD
	add_child(_safe_area)

	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_safe_area.add_child(outer)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)

	_card_wrap = CenterContainer.new()
	_card_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_card_wrap)

	_card_panel = ArkPanel.new()
	_card_panel.name = "RescueCardPanel"
	_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_wrap.add_child(_card_panel)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_card_panel.add_child(_vbox)

	_title_lbl = Label.new()
	_title_lbl.name = "RescueCardTitle"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vbox.add_child(_title_lbl)

	_sub_row = HBoxContainer.new()
	_sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sub_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_vbox.add_child(_sub_row)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_row.add_child(_sub_lbl)

	_tier_badge = ArkBadge.new()
	_sub_row.add_child(_tier_badge)

	_star_row = ArkStarRow.new()
	_star_row.name = "RescueCardStars"
	_star_row.star_size = Vector2(44, 44)
	_star_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_vbox.add_child(_star_row)

	_mascot_panel = ArkPanel.new()
	_mascot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_mascot_panel)

	var m_col := VBoxContainer.new()
	m_col.alignment = BoxContainer.ALIGNMENT_CENTER
	m_col.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_mascot_panel.add_child(m_col)

	_mascot_wrap = CenterContainer.new()
	_mascot_wrap.custom_minimum_size = Vector2(116, 116)
	m_col.add_child(_mascot_wrap)

	_mascot = MascotDisplay.new()
	_mascot.name = "RescueCardMascot"
	_mascot.configure(MascotCatalog.DEFAULT_MASCOT_ID, "win", Vector2(110, 110), false)
	_mascot_wrap.add_child(_mascot)

	_mascot_lbl = Label.new()
	_mascot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mascot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_col.add_child(_mascot_lbl)

	_breakdown_panel = ArkPanel.new()
	_breakdown_panel.name = "RescueCoinBreakdown"
	_breakdown_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_breakdown_panel)

	var bd_wrap := VBoxContainer.new()
	bd_wrap.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
	_breakdown_panel.add_child(bd_wrap)

	_breakdown_col = VBoxContainer.new()
	_breakdown_col.add_theme_constant_override("separation", 4)
	bd_wrap.add_child(_breakdown_col)

	var sep := HSeparator.new()
	bd_wrap.add_child(sep)

	var tot_row := HBoxContainer.new()
	tot_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	bd_wrap.add_child(tot_row)

	_tot_cap_lbl = Label.new()
	_tot_cap_lbl.text = tr("Total Coins")
	_tot_cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tot_row.add_child(_tot_cap_lbl)

	var coin_ic := TextureRect.new()
	coin_ic.custom_minimum_size = Vector2(22, 22)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(COIN_TEX_PATH):
		coin_ic.texture = load(COIN_TEX_PATH) as Texture2D
	tot_row.add_child(coin_ic)

	_total_lbl = Label.new()
	_total_lbl.name = "RescueCardTotalLabel"
	_total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tot_row.add_child(_total_lbl)

	_winds_panel = ArkPanel.new()
	_winds_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_winds_panel)

	_winds_lbl = Label.new()
	_winds_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winds_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_winds_panel.add_child(_winds_lbl)

	_unlock_panel = ArkPanel.new()
	_unlock_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unlock_panel.visible = false
	_vbox.add_child(_unlock_panel)

	_unlock_lbl = Label.new()
	_unlock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unlock_panel.add_child(_unlock_lbl)

	# Sticky bottom CTAs
	_btn_col = VBoxContainer.new()
	_btn_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	outer.add_child(_btn_col)

	_next_btn = ArkButton.new()
	_next_btn.name = "RescueCardNextButton"
	_next_btn.variant = "primary"
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.base_font_size = 18
	_next_btn.text = tr("Next Level")
	_next_btn.pressed.connect(_on_next_pressed)
	_btn_col.add_child(_next_btn)

	_voyage_btn = ArkButton.new()
	_voyage_btn.name = "RescueCardVoyageButton"
	_voyage_btn.variant = "secondary"
	_voyage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_voyage_btn.text = tr("Voyage")
	_voyage_btn.pressed.connect(_on_voyage_pressed)
	_btn_col.add_child(_voyage_btn)


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)
	_update_card_width()


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)
	_update_card_width()


func on_enter(params: Dictionary) -> void:
	_build_ui()
	_navigated = false
	_return_tab = int(params.get("return_tab", 1))
	var sum: Variant = params.get("summary", params)
	if sum is Dictionary:
		configure(sum as Dictionary, bool(params.get("animate", true)))


func on_resume() -> void:
	_refresh_view(false)


func configure(summary: Dictionary, animate: bool = false) -> void:
	_build_ui()
	_summary = summary.duplicate(true)
	_realm = str(_summary.get("realm", "ocean")).to_lower()
	_backdrop.set_realm(_realm)
	_refresh_view(animate)


func get_summary() -> Dictionary:
	return _summary.duplicate(true)


func _update_card_width() -> void:
	if not _built or _card_panel == null:
		return
	var vp: Vector2 = _safe_area._viewport_override
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(390.0, 844.0)
	var target_w: float = maxf(minf(vp.x - float(ArkTokens.SPACE_LG) * 2.0, 560.0), 260.0)
	_card_panel.custom_minimum_size.x = target_w
	if _btn_col != null:
		_btn_col.custom_minimum_size.x = target_w
	var compact: bool = vp.y < 760.0
	if _vbox != null:
		_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_XS if compact else ArkTokens.SPACE_SM)
	if _star_row != null:
		_star_row.star_size = Vector2(32, 32) if compact else Vector2(44, 44)
	if _mascot_wrap != null:
		_mascot_wrap.custom_minimum_size = Vector2(84, 84) if compact else Vector2(116, 116)
	if _mascot != null:
		var m_sz: Vector2 = Vector2(80, 80) if compact else Vector2(110, 110)
		var mid := str(_summary.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
		_mascot.configure(mid, "win", m_sz, false)


func _refresh_view(animate: bool) -> void:
	if not _built:
		return
	_update_card_width()
	var is_rescue := bool(_summary.get("rescue_active", false))
	_title_lbl.text = tr("Rescued!") if is_rescue else tr("Voyage on!")

	var terr_name := str(_summary.get("territory_name", ""))
	var lvl_num := maxi(int(_summary.get("level_num", 1)), 1)
	_sub_lbl.text = "%s · %s %d" % [terr_name, tr("Level"), lvl_num] if terr_name != "" else ("%s %d" % [tr("Level"), lvl_num])

	var tier := str(_summary.get("tier", "easy"))
	_tier_badge.configure("difficulty", tr(DifficultyService.get_tier_label(tier)), tier)

	var stars := clampi(int(_summary.get("stars", 3)), 1, 3)
	_star_row.set_stars(stars, animate and DisplayServer.get_name() != "headless")

	var mid := str(_summary.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	var mname := str(_summary.get("mascot_name", "Pip"))
	var vp_sz: Vector2 = _safe_area._viewport_override if _safe_area._viewport_override.y > 1.0 else get_viewport_rect().size
	var m_sz: Vector2 = Vector2(80, 80) if (vp_sz.y > 1.0 and vp_sz.y < 760.0) else Vector2(110, 110)
	_mascot.configure(mid, "win", m_sz, false)
	_mascot_lbl.text = (tr("%s is safe!") % mname) if is_rescue else (tr("%s cheers you on!") % mname)

	for ch in _breakdown_col.get_children():
		ch.queue_free()
	var bd: Dictionary = _summary.get("coin_breakdown", {}) if _summary.get("coin_breakdown") is Dictionary else {}
	_add_breakdown_line(tr("Level clear"), int(bd.get("base", 0)))
	var tide_c := int(bd.get("treasure_tide", 0))
	if tide_c > 0:
		_add_breakdown_line(tr("Treasure Tide"), tide_c)
	var comp_c := int(bd.get("companion_bonus", 0))
	if comp_c > 0:
		_add_breakdown_line(tr("Companion perk"), comp_c)
	var combo_c := int(bd.get("combo", 0))
	if combo_c > 0:
		_add_breakdown_line(tr("Ripple Combo"), combo_c)
	var name_c := int(bd.get("name_it", 0))
	if name_c > 0:
		_add_breakdown_line(tr("Name-It"), name_c)
	var res_c := int(_summary.get("rescue_bonus_coins", 0))
	if res_c > 0:
		_add_breakdown_line(tr("Animal Rescue"), res_c)

	var total_coins := int(_summary.get("total_coins", int(bd.get("total", 0)) + res_c))
	_total_lbl.text = "+%d" % total_coins
	if _tide_player != null and is_instance_valid(_tide_player):
		_tide_player.fast_forward()
		_tide_player.queue_free()
		_tide_player = null
	if animate and tide_c > 0:
		var leftover_m := int(_summary.get("leftover_moves", 0))
		var tide_calc := TreasureTide.calculate(leftover_m)
		var b_cnt := int(tide_calc.get("bubble_count", 0))
		if b_cnt > 0:
			var base_no_tide := maxi(total_coins - tide_c, 0)
			_tide_player = TreasureTide.start_overlay(self, _total_lbl, base_no_tide, tide_c, b_cnt, _realm)

	var fw_streak := int(_summary.get("fair_winds_streak", 0))
	var fw_cnt := FairWindsSystem.get_pre_equip_count(fw_streak)
	if fw_cnt > 0:
		_winds_lbl.text = "%s · %d (%d %s)" % [tr("Fair Winds"), fw_streak, fw_cnt, tr("free helpers next")]
	else:
		_winds_lbl.text = "%s · %d" % [tr("Fair Winds"), fw_streak]

	var unlock_msgs: PackedStringArray = PackedStringArray()
	var ub: Variant = _summary.get("unlocked_booster", {})
	if ub is Dictionary and not (ub as Dictionary).is_empty():
		var b_key := str((ub as Dictionary).get("booster", ""))
		var b_disp := str(LevelSession.BOOSTER_DISPLAY_NAMES.get(b_key, str((ub as Dictionary).get("label", b_key))))
		unlock_msgs.append(tr("Helper unlocked: %s") % b_disp)
	var ut: Variant = _summary.get("unlocked_theme", {})
	if ut is Dictionary and not (ut as Dictionary).is_empty():
		unlock_msgs.append(tr("Backdrop unlocked: %s") % str((ut as Dictionary).get("name", "")))
	var jf: Variant = _summary.get("joined_friend", {})
	if jf is Dictionary and bool((jf as Dictionary).get("joined", false)):
		unlock_msgs.append(tr("%s joined your Ark!") % str((jf as Dictionary).get("name", "")))
	var rk: Variant = _summary.get("rank_up", {})
	if rk is Dictionary and bool((rk as Dictionary).get("ranked_up", false)):
		unlock_msgs.append(tr("Voyage Rank up: %s!") % str((rk as Dictionary).get("new_rank", "")))
	var achs: Variant = _summary.get("unlocked_achievements", [])
	if achs is Array:
		for ac_v in (achs as Array):
			if ac_v is Dictionary:
				unlock_msgs.append(tr("Achievement: %s") % str((ac_v as Dictionary).get("title", "")))
	_unlock_panel.visible = not unlock_msgs.is_empty()
	_unlock_lbl.text = "\n".join(unlock_msgs)

	var next_idx := int(_summary.get("level_index", 0)) + 1
	_next_btn.visible = next_idx < LevelRepository.count()
	_apply_fonts_and_colors()


func _add_breakdown_line(label_txt: String, amount: int) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var r := Label.new()
	r.text = "+%d" % amount
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(r)
	_breakdown_col.add_child(row)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	l.add_theme_font_override("font", body_f)
	l.add_theme_font_size_override("font_size", cap_sz)
	l.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	r.add_theme_font_override("font", body_f)
	r.add_theme_font_size_override("font_size", cap_sz)
	r.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)


func _apply_fonts_and_colors() -> void:
	if not _built:
		return
	_card_panel.set_realm(_realm)
	_mascot_panel.set_realm(_realm)
	_breakdown_panel.set_realm(_realm)
	_winds_panel.set_realm(_realm)
	_unlock_panel.set_realm(_realm)
	_next_btn.set_realm(_realm)
	_voyage_btn.set_realm(_realm)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var t_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var h_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", t_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_sub_lbl.add_theme_font_override("font", body_f)
	_sub_lbl.add_theme_font_size_override("font_size", cap_sz)
	_sub_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	_mascot_lbl.add_theme_font_override("font", disp_f)
	_mascot_lbl.add_theme_font_size_override("font_size", body_sz)
	_mascot_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _tot_cap_lbl != null:
		_tot_cap_lbl.add_theme_font_override("font", disp_f)
		_tot_cap_lbl.add_theme_font_size_override("font_size", body_sz)
		_tot_cap_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_total_lbl.add_theme_font_override("font", disp_f)
	_total_lbl.add_theme_font_size_override("font_size", h_sz)
	_total_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_winds_lbl.add_theme_font_override("font", body_f)
	_winds_lbl.add_theme_font_size_override("font_size", cap_sz)
	_winds_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_unlock_lbl.add_theme_font_override("font", body_f)
	_unlock_lbl.add_theme_font_size_override("font_size", cap_sz)
	_unlock_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)


func _on_next_pressed() -> void:
	if _navigated:
		return
	var gm := get_node_or_null("/root/GameManager")
	var router := get_node_or_null("/root/SceneRouter")
	if gm != null and int(gm.call("get_hearts")) <= 0:
		if router != null and ResourceLoader.exists(HEARTS_SHEET_SCENE):
			router.call("open_sheet", HEARTS_SHEET_SCENE, {"realm": _realm})
		return
	_navigated = true
	var next_idx := mini(int(_summary.get("level_index", 0)) + 1, maxi(LevelRepository.count() - 1, 0))
	if router != null:
		router.call("replace", MAIN_SCENE, {
			"embedded_router": true,
			"level_index": next_idx,
			"return_tab": _return_tab,
			"ark_ui": true,
		}, "tide_wipe", _realm)


func _on_voyage_pressed() -> void:
	if _navigated:
		return
	_navigated = true
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("pop", "tide_wipe", _realm)
