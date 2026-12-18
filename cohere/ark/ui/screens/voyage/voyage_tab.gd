extends Control

## Phase 5 Voyage Chart (spec §5.5):
## Realm Carousel (snap + 0.92 -> 1.0 focus + glow) -> Territory Island Strip
## (horizontal snap + completion ring + mascot portrait + chest claim) ->
## Virtualized LevelGridSheet -> LevelPreviewSheet -> Play, plus Jump to current.

signal launch_level_requested(level_index: int)

const GRID_SHEET_SCENE := "res://ark/ui/screens/voyage/level_grid_sheet.tscn"
const REALM_CARD_W := 228.0
const REALM_CARD_H := 132.0
const REALM_GAP := 12.0
const ISLAND_CARD_W := 256.0
const ISLAND_GAP := 12.0

var _scroll: ScrollContainer
var _header_lbl: Label
var _jump_btn: ArkButton
var _two_pane: BoxContainer
var _left_pane: VBoxContainer
var _right_pane: VBoxContainer
var _realm_scroll: ScrollContainer
var _realm_hbox: BoxContainer
var _terr_hdr_lbl: Label
var _terr_scroll: ScrollContainer
var _terr_hbox: HBoxContainer
var _toast: ArkToast
var _fx_layer: Control

var _realm: String = "ocean"
var _selected_realm: String = "ocean"
var _last_lock_notice: String = ""
var _realm_cards: Dictionary = {} # realm -> Dictionary of refs
var _island_entries: Array[Dictionary] = []
var _cards: Array[ArkCardTile] = []
var _active_fly_fx: Array[Control] = []
var _snap_tweens: Dictionary = {}
var _acc_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_acc()
	_sync_initial_realm()
	resized.connect(_apply_responsive_layout)
	refresh()


func _exit_tree() -> void:
	for k in _snap_tweens.keys():
		var tw: Variant = _snap_tweens[k]
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_snap_tweens.clear()
	for fx in _active_fly_fx:
		if is_instance_valid(fx):
			fx.queue_free()
	_active_fly_fx.clear()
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


func _sync_initial_realm() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var cur_num: int = (int(gm.call("get_current_level_index")) + 1) if gm != null else 1
	var cur_terr := MapCatalog.get_territory_for_level(cur_num)
	_selected_realm = str(cur_terr.get("kingdom", "ocean"))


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
	root_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	pad.add_child(root_col)

	# Header + Jump to current chip
	var hdr_row := HBoxContainer.new()
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	root_col.add_child(hdr_row)

	_header_lbl = Label.new()
	_header_lbl.name = "VoyageHeaderLabel"
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_row.add_child(_header_lbl)

	_jump_btn = ArkButton.new()
	_jump_btn.name = "VoyageJumpCurrentButton"
	_jump_btn.variant = "secondary"
	_jump_btn.text = tr("Jump to current")
	_jump_btn.base_font_size = 14
	_jump_btn.custom_minimum_size = Vector2(138, 44)
	_jump_btn.pressed.connect(jump_to_current)
	hdr_row.add_child(_jump_btn)

	# Responsive iPad Two-Pane / Phone Stacked Host
	_two_pane = BoxContainer.new()
	_two_pane.name = "VoyageTwoPane"
	_two_pane.vertical = true
	_two_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_two_pane.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	root_col.add_child(_two_pane)

	_left_pane = VBoxContainer.new()
	_left_pane.name = "VoyageLeftPane"
	_left_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_two_pane.add_child(_left_pane)

	_right_pane = VBoxContainer.new()
	_right_pane.name = "VoyageRightPane"
	_right_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_pane.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_two_pane.add_child(_right_pane)

	# 1) Realm Carousel (horizontal on phone, vertical rail on iPad >= 700px)
	_realm_scroll = ScrollContainer.new()
	_realm_scroll.name = "RealmCarouselScroll"
	_realm_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_realm_scroll.custom_minimum_size = Vector2(0, REALM_CARD_H + 16.0)
	_realm_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_realm_scroll.scroll_ended.connect(_on_realm_scroll_ended)
	_left_pane.add_child(_realm_scroll)

	_realm_hbox = BoxContainer.new()
	_realm_hbox.name = "RealmCarouselHBox"
	_realm_hbox.vertical = false
	_realm_hbox.add_theme_constant_override("separation", int(REALM_GAP))
	_realm_scroll.add_child(_realm_hbox)

	for r_id in VoyageProgressService.REALM_ORDER:
		_create_realm_card(r_id)

	# 2) Territory Island Cards (horizontal snap)
	_terr_hdr_lbl = Label.new()
	_terr_hdr_lbl.name = "TerritoryStripHeader"
	_terr_hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right_pane.add_child(_terr_hdr_lbl)

	_terr_scroll = ScrollContainer.new()
	_terr_scroll.name = "TerritoryCarouselScroll"
	_terr_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terr_scroll.custom_minimum_size = Vector2(0, 210.0)
	_terr_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_terr_scroll.scroll_ended.connect(_on_terr_scroll_ended)
	_right_pane.add_child(_terr_scroll)

	_terr_hbox = HBoxContainer.new()
	_terr_hbox.name = "TerritoryList"
	_terr_hbox.add_theme_constant_override("separation", int(ISLAND_GAP))
	_terr_scroll.add_child(_terr_hbox)

	for terr in MapCatalog.get_chronological_territories():
		_create_territory_island_card(terr)
	_apply_responsive_layout()

	_toast = ArkToast.new()
	_toast.visible = false
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	_fx_layer = Control.new()
	_fx_layer.name = "VoyageCoinFxLayer"
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)


func _create_realm_card(realm_id: String) -> void:
	var card := PanelContainer.new()
	card.name = "RealmCard_%s" % realm_id
	card.custom_minimum_size = Vector2(REALM_CARD_W, REALM_CARD_H)
	card.pivot_offset = Vector2(REALM_CARD_W * 0.5, REALM_CARD_H * 0.5)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_tap_release(ev):
			tap_realm_card(realm_id)
	)
	_realm_hbox.add_child(card)

	var inner := Control.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.modulate = Color(0.85, 0.90, 0.95, 0.45)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(bg_tex)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_p := str(VoyageProgressService.REALM_ART.get(realm_id, ""))
	if icon_p != "" and ResourceLoader.exists(icon_p):
		icon.texture = load(icon_p) as Texture2D
	top.add_child(icon)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(title_lbl)

	var lock_icon := TextureRect.new()
	lock_icon.custom_minimum_size = Vector2(22, 22)
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock_icon.visible = false
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VoyageProgressService.LOCK_ICON_PATH):
		lock_icon.texture = load(VoyageProgressService.LOCK_ICON_PATH) as Texture2D
	top.add_child(lock_icon)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	var stats_lbl := Label.new()
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(stats_lbl)

	var friends_lbl := Label.new()
	friends_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	friends_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(friends_lbl)

	_realm_cards[realm_id] = {
		"panel": card,
		"bg_tex": bg_tex,
		"title": title_lbl,
		"lock_icon": lock_icon,
		"stats": stats_lbl,
		"friends": friends_lbl,
	}


func _create_territory_island_card(terr: Dictionary) -> void:
	var tid := str(terr.get("id", ""))
	var k_name := str(terr.get("kingdom", "ocean"))

	var wrapper := PanelContainer.new()
	wrapper.name = "IslandCard_%s" % tid
	wrapper.custom_minimum_size = Vector2(ISLAND_CARD_W, 186.0)
	wrapper.mouse_filter = Control.MOUSE_FILTER_PASS
	_terr_hbox.add_child(wrapper)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	wrapper.add_child(col)

	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 8)
	col.add_child(hero_row)

	var preview_rect := TextureRect.new()
	preview_rect.custom_minimum_size = Vector2(76, 52)
	preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ptex := str(terr.get("preview_tex", terr.get("bg_tex", "")))
	if ptex != "" and ResourceLoader.exists(ptex):
		preview_rect.texture = load(ptex) as Texture2D
	hero_row.add_child(preview_rect)

	var mascot_rect := TextureRect.new()
	mascot_rect.custom_minimum_size = Vector2(48, 48)
	mascot_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mid := str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	mascot_rect.texture = MascotCatalog.load_portrait_texture(mid)
	hero_row.add_child(mascot_rect)

	var ring := ArkProgressRing.new()
	ring.ring_size = 48.0
	ring.thickness = 5.0
	ring.set_realm(k_name)
	hero_row.add_child(ring)

	var card := ArkCardTile.new()
	card.name = "TerritoryTile_%s" % tid
	card.set_meta(&"territory_id", tid)
	card.tapped.connect(func() -> void: tap_territory_card(tid))
	col.add_child(card)
	_cards.append(card)

	var chest_pill := PanelContainer.new()
	chest_pill.name = "TerritoryChest_%s" % tid
	chest_pill.custom_minimum_size = Vector2(0, 44)
	chest_pill.visible = false
	chest_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	chest_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	col.add_child(chest_pill)

	var c_row := HBoxContainer.new()
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 6)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_pill.add_child(c_row)

	var c_icon := TextureRect.new()
	c_icon.custom_minimum_size = Vector2(22, 22)
	c_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VoyageProgressService.CHEST_ICON_PATH):
		c_icon.texture = load(VoyageProgressService.CHEST_ICON_PATH) as Texture2D
	c_row.add_child(c_icon)

	var c_lbl := Label.new()
	c_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_row.add_child(c_lbl)

	chest_pill.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_tap_release(ev):
			_on_territory_chest_tapped(tid, chest_pill)
	)

	_island_entries.append({
		"id": tid,
		"kingdom": k_name,
		"wrapper": wrapper,
		"ring": ring,
		"card": card,
		"mascot_rect": mascot_rect,
		"chest_pill": chest_pill,
		"chest_lbl": c_lbl,
		"claimable_tr_id": "",
	})


func _is_tap_release(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed
	if event is InputEventScreenTouch:
		return not (event as InputEventScreenTouch).pressed
	return false


func on_enter(_params: Dictionary) -> void:
	_sync_initial_realm()
	refresh()
	call_deferred("_scroll_realm_to", _selected_realm, false)


func on_exit() -> void:
	pass


func on_resume() -> void:
	refresh()
	call_deferred("_scroll_realm_to", _selected_realm, false)


func select_realm(realm_id: String) -> void:
	if not (realm_id in VoyageProgressService.REALM_ORDER):
		return
	_selected_realm = realm_id
	refresh()
	call_deferred("_scroll_realm_to", realm_id, true)
	if _terr_scroll != null:
		_terr_scroll.scroll_horizontal = 0


func get_selected_realm() -> String:
	return _selected_realm


func get_last_lock_notice() -> String:
	return _last_lock_notice


func refresh() -> void:
	if _terr_hbox == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"
	var total_stars: int = int(gm.call("get_total_stars")) if gm != null else 0
	var max_stars: int = int(gm.call("get_max_stars")) if gm != null else (MapCatalog.TOTAL_CAMPAIGN_LEVELS * 3)

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var bold_f: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_header_lbl.text = "%s · %d / %d ★" % [tr("Voyage Chart"), total_stars, max_stars]
	_header_lbl.add_theme_font_override("font", disp_f)
	_header_lbl.add_theme_font_size_override("font_size", body_sz)
	_header_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_jump_btn.set_realm(_selected_realm)

	# Update Realm Carousel
	var realm_sums := VoyageProgressService.get_realm_summaries(gm)
	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	for rs in realm_sums:
		var r_id := str(rs["realm"])
		if not _realm_cards.has(r_id):
			continue
		var refs: Dictionary = _realm_cards[r_id]
		var card: PanelContainer = refs["panel"]
		var bg_tex: TextureRect = refs["bg_tex"]
		var title_lbl: Label = refs["title"]
		var lock_icon: TextureRect = refs["lock_icon"]
		var stats_lbl: Label = refs["stats"]
		var friends_lbl: Label = refs["friends"]

		var p_tex := str(rs.get("preview_tex", ""))
		if p_tex != "" and bg_tex.texture == null and ResourceLoader.exists(p_tex):
			bg_tex.texture = load(p_tex) as Texture2D

		var unl := bool(rs.get("unlocked", false))
		var focused := (r_id == _selected_realm)
		var rt: Dictionary = ArkTokens.get_realm_tokens(r_id)
		var border_col: Color = rt["glow"] if focused else rt["edge"]
		var border_w := 3 if focused else 1
		var bg_col: Color = rt["surface_raised"] if unl else Color(0.05, 0.08, 0.14, 0.86)
		card.add_theme_stylebox_override("panel", ArkTheme._make_box(bg_col, border_col, ArkTokens.RADIUS_MD, border_w, 12, 10, 6 if focused else 2))

		var target_scale := Vector2.ONE if focused else Vector2(0.92, 0.92)
		var target_alpha := (1.0 if focused else 0.88) if unl else 0.68
		if rm or DisplayServer.get_name() == "headless":
			card.scale = target_scale
			card.modulate.a = target_alpha
		else:
			var tw := card.create_tween().set_parallel(true)
			tw.tween_property(card, "scale", target_scale, 0.20).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", target_alpha, 0.20)

		title_lbl.text = str(rs.get("name", r_id.capitalize()))
		title_lbl.add_theme_font_override("font", disp_f)
		title_lbl.add_theme_font_size_override("font_size", body_sz)
		title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if focused else ArkTokens.TEXT_PRIMARY)

		lock_icon.visible = not unl
		if unl:
			stats_lbl.text = "%d / %d ★" % [int(rs["stars_earned"]), int(rs["stars_max"])]
			friends_lbl.text = "%s: %d / %d" % [tr("Friends"), int(rs["friends_rescued"]), int(rs["friends_total"])]
		else:
			stats_lbl.text = tr("Reach Level %d to unlock") % int(rs["unlock_level"])
			friends_lbl.text = "%d %s" % [int(rs["friends_total"]), tr("Friends")]

		stats_lbl.add_theme_font_override("font", bold_f)
		stats_lbl.add_theme_font_size_override("font_size", cap_sz)
		stats_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
		friends_lbl.add_theme_font_override("font", body_f)
		friends_lbl.add_theme_font_size_override("font_size", cap_sz)
		friends_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	# Update Territory Strip Header & Island Cards
	var sel_layout: Dictionary = MapCatalog.WORLD_KINGDOM_LAYOUT.get(_selected_realm, {})
	_terr_hdr_lbl.text = "%s · %s" % [str(sel_layout.get("name", _selected_realm.capitalize())), tr("Territories")]
	_terr_hdr_lbl.add_theme_font_override("font", disp_f)
	_terr_hdr_lbl.add_theme_font_size_override("font_size", body_sz)
	_terr_hdr_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	var territories := MapCatalog.get_chronological_territories()
	for i in mini(_island_entries.size(), territories.size()):
		var terr: Dictionary = territories[i]
		var t_sum := VoyageProgressService.get_territory_summary(terr, gm)
		var ent := _island_entries[i]
		var tid := str(t_sum["id"])
		var k_name := str(t_sum["kingdom"])
		var wrapper: PanelContainer = ent["wrapper"]
		var ring: ArkProgressRing = ent["ring"]
		var card: ArkCardTile = ent["card"]
		var mascot_rect: TextureRect = ent["mascot_rect"]
		var chest_pill: PanelContainer = ent["chest_pill"]
		var chest_lbl: Label = ent["chest_lbl"]

		wrapper.visible = (k_name == _selected_realm)
		var rt_t: Dictionary = ArkTokens.get_realm_tokens(k_name)
		var unl_t := bool(t_sum["unlocked"])
		wrapper.add_theme_stylebox_override("panel", ArkTheme._make_box(rt_t["surface"], rt_t["edge"], ArkTokens.RADIUS_MD, 2, 10, 10, 4))
		wrapper.modulate = Color.WHITE if unl_t else Color(0.75, 0.80, 0.88, 0.72)
		mascot_rect.modulate = Color.WHITE if unl_t else Color(0.25, 0.30, 0.38, 0.85)

		var comp_cnt := int(t_sum["completed_count"])
		var lvl_cnt := int(t_sum["level_count"])
		ring.set_realm(k_name)
		ring.set_progress(float(t_sum["progress_01"]), "%d/%d" % [comp_cnt, lvl_cnt])

		var sl := int(t_sum["start_level"])
		var el := int(t_sum["end_level"])
		var status_str := "%d / %d ★" % [int(t_sum["stars_earned"]), int(t_sum["stars_max"])] if unl_t else (tr("Reach Level %d to unlock") % sl)
		card.configure(str(t_sum["name"]), "%s %d–%d · %s" % [tr("Levels"), sl, el, status_str], k_name)

		var claimable: Dictionary = t_sum.get("claimable_treasure", {})
		if claimable.is_empty():
			ent["claimable_tr_id"] = ""
			chest_pill.visible = false
		else:
			ent["claimable_tr_id"] = str(claimable.get("id", ""))
			chest_pill.visible = true
			chest_pill.add_theme_stylebox_override("panel", ArkTheme._make_box(ArkTokens.PRIMARY, ArkTokens.BORDER_GOLD, 16, 2, 10, 6, 2))
			chest_lbl.text = "%s +%d" % [tr("Claim"), int(claimable.get("coins", 0))]
			chest_lbl.add_theme_font_override("font", bold_f)
			chest_lbl.add_theme_font_size_override("font_size", cap_sz)
			chest_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_ON_PRIMARY)


func _scroll_realm_to(realm_id: String, animate: bool) -> void:
	if _realm_scroll == null:
		return
	var idx := VoyageProgressService.REALM_ORDER.find(realm_id)
	if idx < 0:
		idx = 0
	var target_x := int(round(float(idx) * (REALM_CARD_W + REALM_GAP)))
	if not animate or DisplayServer.get_name() == "headless":
		_realm_scroll.scroll_horizontal = target_x
		return
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and bool(mk.call("is_reduce_motion")):
		_realm_scroll.scroll_horizontal = target_x
		return
	var tw := create_tween()
	tw.tween_property(_realm_scroll, "scroll_horizontal", target_x, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_snap_tweens["realm"] = tw


func _on_realm_scroll_ended() -> void:
	if _realm_scroll == null:
		return
	var stride := REALM_CARD_W + REALM_GAP
	var idx := clampi(int(round(float(_realm_scroll.scroll_horizontal) / stride)), 0, VoyageProgressService.REALM_ORDER.size() - 1)
	var target_realm: String = VoyageProgressService.REALM_ORDER[idx]
	var gm := get_node_or_null("/root/GameManager")
	for rs in VoyageProgressService.get_realm_summaries(gm):
		if str(rs["realm"]) == target_realm:
			if bool(rs.get("unlocked", false)) and target_realm != _selected_realm:
				select_realm(target_realm)
			else:
				_scroll_realm_to(target_realm, true)
			break


func _on_terr_scroll_ended() -> void:
	if _terr_scroll == null:
		return
	var stride := ISLAND_CARD_W + ISLAND_GAP
	var idx := maxi(int(round(float(_terr_scroll.scroll_horizontal) / stride)), 0)
	var target_x := int(round(float(idx) * stride))
	_terr_scroll.scroll_horizontal = target_x


func jump_to_current() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var cur_num: int = (int(gm.call("get_current_level_index")) + 1) if gm != null else 1
	var cur_terr := MapCatalog.get_territory_for_level(cur_num)
	var tid := str(cur_terr.get("id", "ocean_coral_lagoon"))
	var k_name := str(cur_terr.get("kingdom", "ocean"))
	select_realm(k_name)

	# Scroll horizontal territory strip to the current territory within the selected realm
	var vis_idx := 0
	for ent in _island_entries:
		if str(ent["kingdom"]) != _selected_realm:
			continue
		if str(ent["id"]) == tid:
			if _terr_scroll != null:
				_terr_scroll.scroll_horizontal = int(round(float(vis_idx) * (ISLAND_CARD_W + ISLAND_GAP)))
			break
		vis_idx += 1

	var grid_sheet := open_territory_grid(tid)
	if grid_sheet != null and grid_sheet.has_method("scroll_to_level"):
		grid_sheet.call("scroll_to_level", cur_num)


func tap_realm_card(realm_id: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	for rs in VoyageProgressService.get_realm_summaries(gm):
		if str(rs["realm"]) != realm_id:
			continue
		if not bool(rs.get("unlocked", false)):
			_show_lock_notice(tr("Reach Level %d to unlock") % int(rs["unlock_level"]))
			var refs: Dictionary = _realm_cards.get(realm_id, {})
			var panel := refs.get("panel") as Control
			var mk := get_node_or_null("/root/MotionKit")
			if panel != null and mk != null:
				mk.call("shake_soft", panel, 5.0, 0.18)
			return
		select_realm(realm_id)
		return


func tap_territory_card(tid: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var terr := MapCatalog.get_territory_by_id(tid)
	if terr.is_empty():
		return
	var sl := int(terr.get("start_level", 1))
	var highest_num: int = (int(gm.call("get_highest_unlocked_index")) + 1) if gm != null else 1
	if highest_num < sl:
		_show_lock_notice(tr("Reach Level %d to unlock") % sl)
		return
	open_territory_grid(tid)


func open_territory_grid(tid: String) -> Control:
	var router := get_node_or_null("/root/SceneRouter")
	if router == null:
		return null
	var gm := get_node_or_null("/root/GameManager")
	var cur_num: int = (int(gm.call("get_current_level_index")) + 1) if gm != null else 1
	var terr := MapCatalog.get_territory_by_id(tid)
	var sl := int(terr.get("start_level", 1))
	var el := int(terr.get("end_level", 10))
	var scroll_target := clampi(cur_num, sl, el)
	var sheet := router.call("open_sheet", GRID_SHEET_SCENE, {
		"territory_id": tid,
		"scroll_to_level": scroll_target,
		"instant": DisplayServer.get_name() == "headless",
	}) as Control
	if sheet != null:
		if sheet.has_signal("play_requested"):
			sheet.connect("play_requested", func(idx: int) -> void:
				launch_level_requested.emit(idx)
			)
		if sheet.has_signal("treasure_claimed"):
			sheet.connect("treasure_claimed", func(_tr_id: String, from_p: Vector2) -> void:
				refresh()
				_play_coin_fly_animation(from_p)
			)
	return sheet


func _on_territory_chest_tapped(tid: String, chest_ctrl: Control) -> void:
	for ent in _island_entries:
		if str(ent["id"]) == tid:
			var tr_id := str(ent.get("claimable_tr_id", ""))
			if tr_id == "":
				return
			var gm := get_node_or_null("/root/GameManager")
			var res := VoyageProgressService.claim_treasure(tr_id, gm)
			if bool(res.get("ok", false)):
				var from_p := chest_ctrl.get_global_rect().get_center()
				refresh()
				_play_coin_fly_animation(from_p)
			return


func _play_coin_fly_animation(from_global_pos: Vector2) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var coins_node := get_tree().root.find_child("CoinsCounter", true, false)
	if coins_node == null or not coins_node.has_method("get_fly_target_global_pos"):
		return
	var target_global: Vector2 = coins_node.call("get_fly_target_global_pos")
	var start_local := _fx_layer.get_global_transform().affine_inverse() * from_global_pos - Vector2(14, 14)
	var end_local := _fx_layer.get_global_transform().affine_inverse() * target_global - Vector2(14, 14)

	var coin := TextureRect.new()
	coin.custom_minimum_size = Vector2(28, 28)
	coin.size = Vector2(28, 28)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ArkResourceCounter.ICON_COIN_PATH):
		coin.texture = load(ArkResourceCounter.ICON_COIN_PATH) as Texture2D
	_fx_layer.add_child(coin)
	_active_fly_fx.append(coin)

	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		var tw: Tween = mk.call("fly_to", coin, start_local, end_local, 0.45)
		if tw != null:
			tw.finished.connect(func() -> void:
				_active_fly_fx.erase(coin)
				if is_instance_valid(coin):
					coin.queue_free()
			)
			return
	_active_fly_fx.erase(coin)
	coin.queue_free()


func _resolve_effective_width() -> float:
	if size.x > 1.0:
		return size.x
	var p := get_parent() as Control
	if p != null and p.size.x > 1.0:
		return p.size.x
	var vr := get_viewport_rect().size.x
	return vr if vr > 1.0 else 390.0


func _apply_responsive_layout() -> void:
	if _two_pane == null:
		return
	var is_tablet := _resolve_effective_width() >= 700.0
	_two_pane.vertical = not is_tablet
	if is_tablet:
		_left_pane.custom_minimum_size = Vector2(256, 0)
		_left_pane.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_realm_hbox.vertical = true
		_realm_scroll.custom_minimum_size = Vector2(252, (REALM_CARD_H + REALM_GAP) * 4.0)
		_realm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_realm_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	else:
		_left_pane.custom_minimum_size = Vector2.ZERO
		_left_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_realm_hbox.vertical = false
		_realm_scroll.custom_minimum_size = Vector2(0, REALM_CARD_H + 16.0)
		_realm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_realm_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED


func _show_lock_notice(msg: String) -> void:
	_last_lock_notice = msg
	if _toast != null:
		_toast.realm = _selected_realm
		_toast.show_toast(msg, 2.0)
