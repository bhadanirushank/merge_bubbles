extends Control

## Phase 3 Ark Tab (spec §5.4 initial): Companion / territory friend stage,
## Voyage Rank badge, Set Sail primary CTA, real Daily Rescue status card,
## and Fair Winds win-streak card. Full deck & hub meta arrives in Phase 9.

signal switch_tab_requested(tab_index: int)
signal launch_level_requested(level_index: int)

var _scroll: ScrollContainer
var _vbox: VBoxContainer
var _rank_badge: ArkBadge
var _realm_badge: ArkBadge
var _mascot: MascotDisplay
var _companion_title: Label
var _companion_sub: Label
var _set_sail_btn: ArkButton
var _territory_lbl: Label
var _daily_card: ArkCardTile
var _winds_card: ArkCardTile
var _coach_panel: ArkPanel
var _coach_lbl: Label
var _roster_hdr: Label
var _roster_list: VBoxContainer
var _show_coach_mark: bool = false
var _realm: String = "ocean"
var _acc_connected: bool = false


func _ready() -> void:
	OnboardingService.register_translations()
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
	_scroll.name = "ArkScroll"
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

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	pad.add_child(_vbox)

	# Rank + Realm badges row
	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_vbox.add_child(badge_row)

	_rank_badge = ArkBadge.new()
	_rank_badge.name = "VoyageRankBadge"
	badge_row.add_child(_rank_badge)

	_realm_badge = ArkBadge.new()
	_realm_badge.name = "ActiveRealmBadge"
	badge_row.add_child(_realm_badge)

	# Ark Deck Friend Stage
	var stage_panel := ArkPanel.new()
	stage_panel.name = "ArkDeckStage"
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_child(stage_panel)

	var stage_col := VBoxContainer.new()
	stage_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	stage_panel.add_child(stage_col)

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(156, 156)
	stage_col.add_child(m_wrap)

	_mascot = MascotDisplay.new()
	_mascot.name = "ArkCompanionDisplay"
	m_wrap.add_child(_mascot)

	_companion_title = Label.new()
	_companion_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_companion_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_col.add_child(_companion_title)

	_companion_sub = Label.new()
	_companion_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_companion_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_col.add_child(_companion_sub)

	# Set Sail CTA
	_set_sail_btn = ArkButton.new()
	_set_sail_btn.name = "SetSailButton"
	_set_sail_btn.variant = "primary"
	_set_sail_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_sail_btn.base_font_size = 18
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

	# Roster preview (unlocked friends + next silhouettes)
	_roster_hdr = Label.new()
	_roster_hdr.name = "ArkRosterHeader"
	_roster_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vbox.add_child(_roster_hdr)

	_roster_list = VBoxContainer.new()
	_roster_list.name = "ArkRosterList"
	_roster_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_list.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_vbox.add_child(_roster_list)


func set_onboarding_coach(active: bool) -> void:
	_show_coach_mark = active
	if _coach_panel != null:
		_coach_panel.visible = active
	if active:
		refresh()


func on_enter(_params: Dictionary) -> void:
	refresh()
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _mascot != null:
		mk.call("bob_loop", _mascot, 6.0, 2.6, _realm)


func on_exit() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _mascot != null:
		mk.call("kill_node_tweens", _mascot)


func on_resume() -> void:
	refresh()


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
	var comp_id: String = str(st_dict.get("companion", ""))
	if comp_id == "":
		comp_id = MapCatalog.get_mascot_id_for_level(cur_num)
	var mascot_meta := MascotCatalog.get_mascot(comp_id)
	var mascot_name := "Pip" if comp_id == OnboardingService.PIP_MASCOT_ID else str(mascot_meta.get("name", "Octopus"))
	var rank_title := SaveService.compute_voyage_rank(total_stars)

	_rank_badge.configure("wind", rank_title, "easy")
	_realm_badge.configure("difficulty", "%s · %d ★" % [_realm.capitalize(), total_stars], "easy")
	_mascot.configure(comp_id, "idle", Vector2(148, 148), false)

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_companion_title.text = mascot_name
	_companion_title.add_theme_font_override("font", disp_f)
	_companion_title.add_theme_font_size_override("font_size", head_sz)
	_companion_title.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	var roster: Variant = st_dict.get("roster", [])
	var roster_count: int = (roster as Array).size() if roster is Array else 0
	_companion_sub.text = "%s: %d / 30 · %s: %s" % [tr("Friends"), roster_count, tr("Backdrop"), str(ThemeCatalog.get_theme(sel_theme).get("name", "Coral Lagoon"))]
	_companion_sub.add_theme_font_override("font", body_f)
	_companion_sub.add_theme_font_size_override("font_size", cap_sz)
	_companion_sub.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_set_sail_btn.set_realm(_realm)
	_set_sail_btn.text = "%s · %s" % [tr("Set Sail"), tr("Level %d") % cur_num]
	_territory_lbl.text = "%s · %s Kingdom" % [terr_title, _realm.capitalize()]
	_territory_lbl.add_theme_font_override("font", body_f)
	_territory_lbl.add_theme_font_size_override("font_size", cap_sz)
	_territory_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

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
		_roster_hdr.add_theme_font_size_override("font_size", int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY)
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
				var sub_line := tr("+1 wind move at level start") if bool(entry["is_companion"]) else e_terr
				tile.configure(e_name, sub_line, e_realm)
			else:
				tile.configure("??? · %s" % e_name, tr("Complete the first level of %s to welcome %s") % [e_terr, e_name], e_realm)
			_roster_list.add_child(tile)


func _on_set_sail_pressed() -> void:
	set_onboarding_coach(false)
	var gm := get_node_or_null("/root/GameManager")
	var cur_idx: int = int(gm.call("get_current_level_index")) if gm != null else 0
	launch_level_requested.emit(cur_idx)
