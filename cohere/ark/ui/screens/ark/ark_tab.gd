extends Control

## Phase 9 Ark Tab (spec §5.4 & §6.8):
## Compact above-the-fold Ark Deck with active Companion, up to 8 idling friends,
## Voyage Rank progress, Set Sail CTA, 2x2 Roster/Customize/Supplies/Wheel grid,
## Daily Rescue & Fair Winds cards, and cold-start ArkRosterList preview.

signal switch_tab_requested(tab_index: int)
signal launch_level_requested(level_index: int)

const ROSTER_SHEET_SCENE := "res://ark/ui/screens/ark/roster_sheet.tscn"
const FRIEND_SHEET_SCENE := "res://ark/ui/screens/ark/friend_sheet.tscn"
const SUPPLIES_SHEET_SCENE := "res://ark/ui/screens/ark/supplies_sheet.tscn"
const BACKDROPS_SHEET_SCENE := "res://ark/ui/screens/ark/backdrops_sheet.tscn"
const DAILY_WHEEL_SHEET_SCENE := "res://ark/ui/screens/ark/daily_wheel_sheet.tscn"

var _scroll: ScrollContainer
var _vbox: VBoxContainer
var _stage_panel: ArkPanel
var _rank_badge: ArkBadge
var _realm_badge: ArkBadge
var _rank_prog_lbl: Label
var _mascot: MascotDisplay
var _companion_btn: ArkButton
var _companion_title: Label
var _companion_perk_lbl: Label
var _companion_sub: Label
var _deck_strip_lbl: Label
var _deck_strip: HFlowContainer
var _deck_mascots: Array[MascotDisplay] = []
var _set_sail_btn: ArkButton
var _territory_lbl: Label
var _daily_card: ArkCardTile
var _winds_card: ArkCardTile
var _actions_grid: GridContainer
var _roster_btn: ArkButton
var _customize_btn: ArkButton
var _supplies_btn: ArkButton
var _wheel_btn: ArkButton
var _coach_panel: ArkPanel
var _coach_lbl: Label
var _roster_hdr: Label
var _roster_list: VBoxContainer
var _toast: ArkToast

var _show_coach_mark: bool = false
var _realm: String = "ocean"
var _acc_connected: bool = false
var _gm_connected: bool = false
var _tab_active: bool = true


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_services()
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
		if gm != null:
			for sig in ["progression_changed", "coins_changed", "boosters_changed", "theme_changed"]:
				if gm.has_signal(sig):
					gm.connect(sig, Callable(self, "_on_gm_updated"))
			_gm_connected = true


func _disconnect_services() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(refresh):
			acc.changed.disconnect(refresh)
		_acc_connected = false
	if _gm_connected:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null:
			for sig in ["progression_changed", "coins_changed", "boosters_changed", "theme_changed"]:
				if gm.has_signal(sig) and gm.is_connected(sig, Callable(self, "_on_gm_updated")):
					gm.disconnect(sig, Callable(self, "_on_gm_updated"))
		_gm_connected = false


func _on_gm_updated(_a: Variant = null) -> void:
	if _tab_active:
		refresh()


func get_scroll_container() -> ScrollContainer:
	return _scroll


func _build_ui() -> void:
	if _scroll != null:
		return
	_scroll = ScrollContainer.new()
	_scroll.name = "ArkScroll"
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", ArkTokens.SPACE_MD)
	pad.add_theme_constant_override("margin_right", ArkTokens.SPACE_MD)
	pad.add_theme_constant_override("margin_top", ArkTokens.SPACE_XS)
	pad.add_theme_constant_override("margin_bottom", ArkTokens.SPACE_MD)
	_scroll.add_child(pad)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	pad.add_child(_vbox)

	# Rank + Realm badges row + rank progress
	var badge_row := HFlowContainer.new()
	badge_row.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	badge_row.add_theme_constant_override("v_separation", 2)
	_vbox.add_child(badge_row)

	_rank_badge = ArkBadge.new()
	_rank_badge.name = "VoyageRankBadge"
	badge_row.add_child(_rank_badge)

	_realm_badge = ArkBadge.new()
	_realm_badge.name = "ActiveRealmBadge"
	badge_row.add_child(_realm_badge)

	_rank_prog_lbl = Label.new()
	_rank_prog_lbl.name = "VoyageRankProgressLabel"
	_rank_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_row.add_child(_rank_prog_lbl)

	# Compact horizontal Ark Deck Friend Stage so CTAs stay above the fold at 375x667
	_stage_panel = ArkPanel.new()
	_stage_panel.name = "ArkDeckStage"
	_stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(_stage_panel)

	var stage_col := VBoxContainer.new()
	stage_col.add_theme_constant_override("separation", 6)
	_stage_panel.add_child(stage_col)

	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_col.add_child(hero_row)

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(96, 96)
	hero_row.add_child(m_wrap)

	_mascot = MascotDisplay.new()
	_mascot.name = "ArkCompanionDisplay"
	m_wrap.add_child(_mascot)

	var hero_info := VBoxContainer.new()
	hero_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_info.add_theme_constant_override("separation", 2)
	hero_row.add_child(hero_info)

	_companion_title = Label.new()
	_companion_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_info.add_child(_companion_title)

	_companion_perk_lbl = Label.new()
	_companion_perk_lbl.name = "ArkCompanionPerkLabel"
	_companion_perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_info.add_child(_companion_perk_lbl)

	_companion_sub = Label.new()
	_companion_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_info.add_child(_companion_sub)

	_companion_btn = ArkButton.new()
	_companion_btn.name = "InspectCompanionButton"
	_companion_btn.variant = "secondary"
	_companion_btn.base_font_size = 12
	_companion_btn.custom_minimum_size = Vector2(76, 44)
	_companion_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_companion_btn.text = tr("Perk")
	_companion_btn.pressed.connect(func() -> void:
		var gm := get_node_or_null("/root/GameManager")
		var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
		var cid := CompanionService.get_active_companion_id(st)
		if cid == "":
			cid = OnboardingService.PIP_MASCOT_ID
		open_friend_sheet(cid)
	)
	hero_row.add_child(_companion_btn)

	_deck_strip_lbl = Label.new()
	_deck_strip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_strip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deck_strip_lbl.text = tr("Deck Crew (tap to switch)")
	stage_col.add_child(_deck_strip_lbl)

	_deck_strip = HFlowContainer.new()
	_deck_strip.name = "ArkDeckStrip"
	_deck_strip.alignment = FlowContainer.ALIGNMENT_CENTER
	_deck_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_strip.add_theme_constant_override("h_separation", 6)
	_deck_strip.add_theme_constant_override("v_separation", 6)
	stage_col.add_child(_deck_strip)

	# Set Sail CTA
	_set_sail_btn = ArkButton.new()
	_set_sail_btn.name = "SetSailButton"
	_set_sail_btn.variant = "primary"
	_set_sail_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_sail_btn.custom_minimum_size = Vector2(0, 48)
	_set_sail_btn.base_font_size = 17
	_set_sail_btn.pressed.connect(_on_set_sail_pressed)
	_vbox.add_child(_set_sail_btn)

	_coach_panel = ArkPanel.new()
	_coach_panel.name = "OnboardingCoachMark"
	_coach_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coach_panel.visible = false
	_coach_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			set_onboarding_coach(false)
	)
	_vbox.add_child(_coach_panel)

	_coach_lbl = Label.new()
	_coach_lbl.name = "CoachMarkLabel"
	_coach_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coach_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_panel.add_child(_coach_lbl)

	# Secondary 2x2 Action Row (Roster, Customize, Supplies, Daily Wheel)
	_actions_grid = GridContainer.new()
	_actions_grid.name = "ArkSecondaryActions"
	_actions_grid.columns = 2
	_actions_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_grid.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	_actions_grid.add_theme_constant_override("v_separation", 6)
	_vbox.add_child(_actions_grid)

	_roster_btn = ArkButton.new()
	_roster_btn.name = "ArkRosterButton"
	_roster_btn.variant = "secondary"
	_roster_btn.base_font_size = 13
	_roster_btn.custom_minimum_size = Vector2(0, 44)
	_roster_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_btn.pressed.connect(open_roster_sheet)
	_actions_grid.add_child(_roster_btn)

	_customize_btn = ArkButton.new()
	_customize_btn.name = "ArkCustomizeButton"
	_customize_btn.variant = "secondary"
	_customize_btn.base_font_size = 13
	_customize_btn.custom_minimum_size = Vector2(0, 44)
	_customize_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_customize_btn.pressed.connect(open_backdrops_sheet)
	_actions_grid.add_child(_customize_btn)

	_supplies_btn = ArkButton.new()
	_supplies_btn.name = "ArkSuppliesButton"
	_supplies_btn.variant = "secondary"
	_supplies_btn.base_font_size = 13
	_supplies_btn.custom_minimum_size = Vector2(0, 44)
	_supplies_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_supplies_btn.pressed.connect(open_supplies_sheet)
	_actions_grid.add_child(_supplies_btn)

	_wheel_btn = ArkButton.new()
	_wheel_btn.name = "ArkWheelButton"
	_wheel_btn.variant = "secondary"
	_wheel_btn.base_font_size = 13
	_wheel_btn.custom_minimum_size = Vector2(0, 44)
	_wheel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wheel_btn.pressed.connect(open_daily_wheel_sheet)
	_actions_grid.add_child(_wheel_btn)

	_territory_lbl = Label.new()
	_territory_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_territory_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vbox.add_child(_territory_lbl)

	# Daily Rescue & Fair Winds cards
	_daily_card = ArkCardTile.new()
	_daily_card.name = "ArkDailyCard"
	_daily_card.tapped.connect(func() -> void: switch_tab_requested.emit(2))
	_vbox.add_child(_daily_card)

	_winds_card = ArkCardTile.new()
	_winds_card.name = "ArkFairWindsCard"
	_winds_card.tapped.connect(_on_set_sail_pressed)
	_vbox.add_child(_winds_card)

	# Roster preview & silhouettes (preserved for cold-start clarity & Phase 4 contract)
	_roster_hdr = Label.new()
	_roster_hdr.name = "ArkRosterHeader"
	_vbox.add_child(_roster_hdr)

	_roster_list = VBoxContainer.new()
	_roster_list.name = "ArkRosterList"
	_roster_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_list.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_vbox.add_child(_roster_list)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)


func set_onboarding_coach(show_coach: bool) -> void:
	_show_coach_mark = show_coach
	if _coach_panel != null:
		_coach_panel.visible = show_coach


func set_tab_active(active: bool) -> void:
	_tab_active = active
	if active:
		refresh()
		_start_deck_animations()
	else:
		_stop_deck_animations()


func on_enter(_params: Dictionary) -> void:
	_tab_active = true
	refresh()
	_start_deck_animations()
	_flush_achievement_toasts()


func on_exit() -> void:
	_tab_active = false
	_stop_deck_animations()


func on_resume() -> void:
	refresh()
	_start_deck_animations()
	_flush_achievement_toasts()


func _flush_achievement_toasts() -> void:
	var pending := AchievementsService.pop_pending_toasts()
	if not pending.is_empty() and _toast != null:
		var first: Dictionary = pending[0]
		_toast.realm = _realm
		_toast.show_toast(tr("Achievement Unlocked: %s") % str(first.get("title", "")), 2.5)


func _start_deck_animations() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk == null or DisplayServer.get_name() == "headless":
		return
	if _mascot != null:
		mk.call("bob_loop", _mascot, 5.0, 2.6, _realm)
	for i in _deck_mascots.size():
		var dm := _deck_mascots[i]
		if dm != null and is_instance_valid(dm):
			mk.call("bob_loop", dm, 2.5, 2.2 + float(i % 3) * 0.35, _realm)


func _stop_deck_animations() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk == null:
		return
	if _mascot != null:
		mk.call("kill_node_tweens", _mascot)
	for dm in _deck_mascots:
		if dm != null and is_instance_valid(dm):
			mk.call("kill_node_tweens", dm)


func refresh() -> void:
	if _set_sail_btn == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	var cur_idx: int = int(gm.call("get_current_level_index")) if gm != null else 0
	var cur_num: int = cur_idx + 1
	var completed: int = int(gm.call("get_completed_count")) if gm != null else 0
	var total_stars: int = int(gm.call("get_total_stars")) if gm != null else 0
	var sel_theme: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"

	var terr: Dictionary = MapCatalog.get_territory_for_level(cur_num)
	var terr_title: String = str(terr.get("name", "Coral Lagoon"))
	var st_dict: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var comp_meta := CompanionService.get_active_companion_meta(st_dict)
	var comp_id: String = str(comp_meta.get("mascot_id", ""))
	if comp_id == "":
		comp_id = MapCatalog.get_mascot_id_for_level(cur_num)
		comp_meta = RosterService.get_friend(comp_id)
	var mascot_name := str(comp_meta.get("name", ""))
	if mascot_name == "":
		mascot_name = "Pip" if comp_id == OnboardingService.PIP_MASCOT_ID else str(MascotCatalog.get_mascot(comp_id).get("name", "Octopus"))
	var rank_info := VoyageRankService.get_rank_info(total_stars)
	var rank_title := str(rank_info.get("title", "Deckhand"))

	if _stage_panel != null:
		_stage_panel.set_realm(_realm)
	_rank_badge.configure("wind", rank_title, "easy")
	_realm_badge.configure("difficulty", "%s · %d ★" % [_realm.capitalize(), total_stars], "easy")
	_mascot.configure(comp_id, "idle", Vector2(92, 92), false)

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	if bool(rank_info.get("is_max_rank", false)):
		_rank_prog_lbl.text = tr("Max Rank")
	else:
		_rank_prog_lbl.text = "%d/%d ★ %s %s" % [
			total_stars,
			int(rank_info.get("next_stars", 60)),
			tr("to"),
			str(rank_info.get("next_title", "Sailor")),
		]
	_rank_prog_lbl.add_theme_font_override("font", body_f)
	_rank_prog_lbl.add_theme_font_size_override("font_size", cap_sz)
	_rank_prog_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_companion_title.text = mascot_name
	_companion_title.add_theme_font_override("font", disp_f)
	_companion_title.add_theme_font_size_override("font_size", head_sz)
	_companion_title.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	var perk_str := str(comp_meta.get("perk_label", "+1 wind move at level start"))
	_companion_perk_lbl.text = "%s: %s" % [tr("Companion"), perk_str]
	_companion_perk_lbl.add_theme_font_override("font", disp_f)
	_companion_perk_lbl.add_theme_font_size_override("font_size", cap_sz)
	_companion_perk_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	var roster: Variant = st_dict.get("roster", [])
	var roster_count: int = (roster as Array).size() if roster is Array else 0
	_companion_sub.text = "%s: %d / 30 · %s" % [tr("Friends"), roster_count, str(ThemeCatalog.get_theme(sel_theme).get("name", "Coral Lagoon"))]
	_companion_sub.add_theme_font_override("font", body_f)
	_companion_sub.add_theme_font_size_override("font_size", cap_sz)
	_companion_sub.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_companion_btn.set_realm(_realm)
	_companion_btn.visible = roster_count > 0

	# Populate up to 8 idling friends on the Ark deck (tappable tiles without inflating small-screen button bounds)
	_deck_strip_lbl.add_theme_font_override("font", body_f)
	_deck_strip_lbl.add_theme_font_size_override("font_size", cap_sz)
	_deck_strip_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	for dm in _deck_mascots:
		if dm != null and is_instance_valid(dm):
			var mk := get_node_or_null("/root/MotionKit")
			if mk != null:
				mk.call("kill_node_tweens", dm)
	_deck_mascots.clear()
	for ch in _deck_strip.get_children():
		ch.queue_free()

	var deck_friends := RosterService.get_unlocked_friends(st_dict, 8)
	var show_deck_strip := deck_friends.size() > 1
	_deck_strip_lbl.visible = show_deck_strip
	_deck_strip.visible = show_deck_strip
	if show_deck_strip:
		for df in deck_friends:
			var df_mid := str(df.get("mascot_id", ""))
			var df_name := str(df.get("name", ""))
			var df_comp := bool(df.get("is_companion", false))
			var tile := ArkPanel.new()
			tile.name = "DeckFriend_%s" % df_mid
			tile.realm = str(df.get("kingdom", _realm))
			tile.custom_minimum_size = Vector2(56, 60)
			tile.mouse_filter = Control.MOUSE_FILTER_STOP
			tile.gui_input.connect(func(ev: InputEvent) -> void:
				var tapped := (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed) or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed)
				if tapped:
					open_friend_sheet(df_mid)
			)
			_deck_strip.add_child(tile)

			var vb := VBoxContainer.new()
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_theme_constant_override("separation", 1)
			tile.add_child(vb)

			var mc := CenterContainer.new()
			mc.custom_minimum_size = Vector2(36, 36)
			mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(mc)

			var md := MascotDisplay.new()
			md.configure(df_mid, "idle", Vector2(34, 34), false)
			md.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mc.add_child(md)
			_deck_mascots.append(md)

			var nl := Label.new()
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var short_name := df_name.replace("Baby ", "").replace("Fire ", "").replace("Woolly ", "")
			nl.text = short_name.split(" ")[0] if short_name.length() > 8 else short_name
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			nl.add_theme_font_override("font", body_f)
			nl.add_theme_font_size_override("font_size", maxi(cap_sz - 2, 10))
			nl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if df_comp else ArkTokens.TEXT_PRIMARY)
			vb.add_child(nl)

	_set_sail_btn.set_realm(_realm)
	_set_sail_btn.text = "%s · %s" % [tr("Set Sail"), tr("Level %d") % cur_num]
	_territory_lbl.text = "%s · %s Kingdom" % [terr_title, _realm.capitalize()]
	_territory_lbl.add_theme_font_override("font", body_f)
	_territory_lbl.add_theme_font_size_override("font_size", cap_sz)
	_territory_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_roster_btn.set_realm(_realm)
	_roster_btn.text = "%s · %d/30" % [tr("Roster"), roster_count]
	_customize_btn.set_realm(_realm)
	_customize_btn.text = tr("Customize")
	_supplies_btn.set_realm(_realm)
	_supplies_btn.text = tr("Supplies")
	var wheel_ready := DailyWheelService.is_available(st_dict)
	_wheel_btn.set_realm(_realm)
	_wheel_btn.variant = "primary" if wheel_ready else "secondary"
	_wheel_btn.text = "%s ★" % tr("Daily Wheel") if wheel_ready else tr("Daily Wheel")

	if completed < 5:
		var rem := 5 - completed
		_daily_card.configure(tr("Daily Rescue"), tr("Unlocks after Level 5 — %d to go") % rem, _realm)
	else:
		var dy: Dictionary = st_dict.get("daily", {}) if st_dict.get("daily") is Dictionary else {}
		var streak := int(dy.get("streak", 0))
		_daily_card.configure(tr("Daily Rescue"), "%s · %s: %d" % [tr("Ready to play"), tr("Streak"), streak], _realm)

	var fw_streak := FairWindsSystem.get_streak(st_dict)
	var fw_cnt := FairWindsSystem.get_pre_equip_count(fw_streak)
	if fw_cnt > 0:
		_winds_card.configure(tr("Fair Winds"), "%s: %d · %d %s" % [tr("Streak"), fw_streak, fw_cnt, tr("free helpers ready")], _realm)
	else:
		var nxt := FairWindsSystem.next_milestone_info(fw_streak)
		_winds_card.configure(tr("Fair Winds"), "%s: %d · %s" % [tr("Streak"), fw_streak, tr("Win %d more for a free helper") % int(nxt["remaining"])], _realm)

	if _coach_panel != null and _coach_lbl != null:
		_coach_panel.realm = _realm
		_coach_panel.visible = _show_coach_mark
		_coach_lbl.text = tr("Tap Set Sail to continue your voyage.")
		_coach_lbl.add_theme_font_override("font", disp_f)
		_coach_lbl.add_theme_font_size_override("font_size", cap_sz)
		_coach_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	if _roster_hdr != null and _roster_list != null:
		_roster_hdr.text = tr("Ark Roster")
		_roster_hdr.add_theme_font_override("font", disp_f)
		_roster_hdr.add_theme_font_size_override("font_size", body_sz)
		_roster_hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
		for ch in _roster_list.get_children():
			ch.queue_free()
		for entry in OnboardingService.get_roster_preview_entries(st_dict, 4):
			var tile := ArkCardTile.new()
			tile.interactive = false
			var e_name := str(entry["name"])
			var e_terr := str(entry["territory"])
			var e_realm := str(entry["realm"])
			if bool(entry["unlocked"]):
				var f_perk := str(RosterService.get_friend(str(entry.get("mascot_id", ""))).get("perk_label", "+1 wind move at level start"))
				tile.configure(e_name, f_perk if bool(entry["is_companion"]) else e_terr, e_realm)
			else:
				tile.configure("??? · %s" % e_name, tr("Complete the first level of %s to welcome %s") % [e_terr, e_name], e_realm)
			_roster_list.add_child(tile)


func open_roster_sheet() -> void:
	_open_sheet(ROSTER_SHEET_SCENE, {"realm": _realm})


func open_backdrops_sheet() -> void:
	_open_sheet(BACKDROPS_SHEET_SCENE, {"realm": _realm})


func open_supplies_sheet() -> void:
	_open_sheet(SUPPLIES_SHEET_SCENE, {"realm": _realm})


func open_daily_wheel_sheet() -> void:
	_open_sheet(DAILY_WHEEL_SHEET_SCENE, {"realm": _realm})


func open_friend_sheet(mascot_id: String) -> void:
	_open_sheet(FRIEND_SHEET_SCENE, {"mascot_id": mascot_id, "realm": _realm})


func _open_sheet(scene_path: String, params: Dictionary) -> void:
	var router := get_node_or_null("/root/SceneRouter")
	if router == null:
		return
	var p := params.duplicate(true)
	if not p.has("instant"):
		p["instant"] = DisplayServer.get_name() == "headless"
	router.call("open_sheet", scene_path, p)


func _on_set_sail_pressed() -> void:
	set_onboarding_coach(false)
	var gm := get_node_or_null("/root/GameManager")
	var cur_idx: int = int(gm.call("get_current_level_index")) if gm != null else 0
	launch_level_requested.emit(cur_idx)
