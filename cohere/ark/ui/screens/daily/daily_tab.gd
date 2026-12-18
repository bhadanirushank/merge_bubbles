extends Control

## Phase 10 Daily & Weekly Realm Festival Tab (spec §5.7, §6.9, §6.10):
## - Daily Rescue card: unlocks L5, deterministic Medium pool YYYY-MM-DD, 0 hearts,
##   7-day flame track + Streak Shields (max 2) + clock guard.
## - Weekly Realm Festival card: ISO week mod 4 realm rotation, 10 stages, x1.5 reward & badge.

signal launch_level_requested(level_index: int)
signal launch_special_requested(level_index: int, params: Dictionary)

var _scroll: ScrollContainer
var _daily_panel: ArkPanel
var _title_lbl: Label
var _status_lbl: Label
var _unlock_bar: ProgressBar
var _flame_row: HFlowContainer
var _streak_lbl: Label
var _play_btn: ArkButton

var _fest_panel: ArkPanel
var _fest_title_lbl: Label
var _fest_sub_lbl: Label
var _fest_stages: HFlowContainer
var _fest_btn: ArkButton

var _toast: ArkToast
var _realm: String = "ocean"
var _acc_connected: bool = false
var _gm_connected: bool = false


func _ready() -> void:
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
	_scroll.name = "DailyScroll"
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

	# Panel 1: Daily Rescue
	_daily_panel = ArkPanel.new()
	_daily_panel.name = "DailyRescuePanel"
	_daily_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_daily_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_daily_panel.add_child(col)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_title_lbl)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status_lbl)

	_unlock_bar = ProgressBar.new()
	_unlock_bar.min_value = 0.0
	_unlock_bar.max_value = 5.0
	_unlock_bar.show_percentage = false
	_unlock_bar.custom_minimum_size = Vector2(0, 12)
	col.add_child(_unlock_bar)

	_flame_row = HFlowContainer.new()
	_flame_row.name = "DailyFlameTrack"
	_flame_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flame_row.add_theme_constant_override("h_separation", 6)
	_flame_row.add_theme_constant_override("v_separation", 6)
	col.add_child(_flame_row)

	_streak_lbl = Label.new()
	_streak_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_streak_lbl)

	_play_btn = ArkButton.new()
	_play_btn.name = "DailyPlayButton"
	_play_btn.variant = "primary"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(_on_play_daily)
	col.add_child(_play_btn)

	# Panel 2: Weekly Realm Festival
	_fest_panel = ArkPanel.new()
	_fest_panel.name = "WeeklyFestivalPanel"
	_fest_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_fest_panel)

	var fcol := VBoxContainer.new()
	fcol.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_fest_panel.add_child(fcol)

	_fest_title_lbl = Label.new()
	_fest_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fcol.add_child(_fest_title_lbl)

	_fest_sub_lbl = Label.new()
	_fest_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fcol.add_child(_fest_sub_lbl)

	_fest_stages = HFlowContainer.new()
	_fest_stages.name = "FestivalStageTrack"
	_fest_stages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fest_stages.add_theme_constant_override("h_separation", 6)
	_fest_stages.add_theme_constant_override("v_separation", 6)
	fcol.add_child(_fest_stages)

	_fest_btn = ArkButton.new()
	_fest_btn.name = "FestivalPlayButton"
	_fest_btn.variant = "secondary"
	_fest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fest_btn.pressed.connect(_on_play_festival)
	fcol.add_child(_fest_btn)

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
	if _title_lbl == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var acc := get_node_or_null("/root/AccessibilityService")
	_realm = str(gm.call("get_selected_kingdom")) if gm != null else "ocean"
	var st_dict: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var completed_n := int(gm.call("get_completed_count")) if gm != null else 0

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	# 1. Daily Rescue section
	var d_status := DailyRescueService.get_status(st_dict)
	_daily_panel.set_realm(_realm)
	_title_lbl.text = tr("Daily Rescue")
	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", head_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	var unl := bool(d_status.get("unlocked", false))
	_unlock_bar.value = float(mini(completed_n, 5))
	_unlock_bar.visible = not unl

	_play_btn.set_realm(_realm)
	if not unl:
		_status_lbl.text = tr("Unlocks after Level 5 — %d to go") % int(d_status.get("remaining_to_unlock", 5))
		_play_btn.disabled = true
		_play_btn.text = tr("Unlocks after Level 5")
	elif bool(d_status.get("clock_tampered", false)):
		_status_lbl.text = tr("Daily Rescue paused until device date matches your latest voyage log.")
		_play_btn.disabled = true
		_play_btn.text = tr("Date Check")
	elif bool(d_status.get("completed_today", false)):
		_status_lbl.text = tr("Today's Daily Rescue is complete. Return tomorrow!")
		_play_btn.disabled = true
		_play_btn.text = tr("Completed Today")
	else:
		_status_lbl.text = "%s · +%d %s" % [tr("Does not use hearts."), int(d_status.get("next_reward", 100)), tr("Coins")]
		_play_btn.disabled = false
		_play_btn.text = tr("Play Daily Rescue")

	for ch in _flame_row.get_children():
		ch.queue_free()
	var flame_day := int(d_status.get("flame_day", 0))
	for d_i in range(1, 8):
		var lit := d_i <= flame_day
		var badge := ArkPanel.new()
		badge.realm = _realm
		badge.custom_minimum_size = Vector2(36, 36)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.text = ("🛡" if d_i == 7 and not lit else ("%d" % d_i))
		lbl.add_theme_font_override("font", disp_f)
		lbl.add_theme_font_size_override("font_size", cap_sz)
		lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if lit else ArkTokens.TEXT_MUTED)
		badge.add_child(lbl)
		_flame_row.add_child(badge)

	_streak_lbl.text = "%s: %d · %s: %d / 2" % [
		tr("Streak"),
		int(d_status.get("streak", 0)),
		tr("Streak Shields"),
		int(d_status.get("shields", 0)),
	]

	# 2. Weekly Realm Festival section
	var fest := FestivalService.get_status(st_dict)
	var f_realm := str(fest.get("realm", "ocean"))
	var wid := str(fest.get("week_id", ""))
	var f_done := int(fest.get("completed_count", 0))
	var f_total := int(fest.get("stage_count", 10))
	var f_next := int(fest.get("next_stage", 0))
	var f_prog: Array = fest.get("progress", [])
	var badges_n := int(fest.get("badges_count", 0))

	_fest_panel.set_realm(f_realm)
	_fest_title_lbl.text = "%s · %s" % [tr("Weekly Realm Festival"), f_realm.capitalize()]
	_fest_title_lbl.add_theme_font_override("font", disp_f)
	_fest_title_lbl.add_theme_font_size_override("font_size", head_sz)
	_fest_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_fest_sub_lbl.text = "%s · %d / %d · x1.5 %s · %s: %d" % [
		wid,
		f_done,
		f_total,
		tr("Coins"),
		tr("Badges"),
		badges_n,
	]

	for ch2 in _fest_stages.get_children():
		ch2.queue_free()
	for s_i in range(f_total):
		var s_done := f_prog.has(s_i)
		var sp := ArkPanel.new()
		sp.realm = f_realm
		sp.custom_minimum_size = Vector2(36, 36)
		var sl := Label.new()
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.text = "✓" if s_done else str(s_i + 1)
		sl.add_theme_font_override("font", disp_f)
		sl.add_theme_font_size_override("font_size", cap_sz)
		sl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if (s_done or s_i == f_next) else ArkTokens.TEXT_MUTED)
		sp.add_child(sl)
		_fest_stages.add_child(sp)

	_fest_btn.set_realm(f_realm)
	if f_next < 0:
		_fest_btn.disabled = true
		_fest_btn.text = tr("Festival Complete ★")
	else:
		_fest_btn.disabled = false
		_fest_btn.text = tr("Play Stage %d · x1.5") % (f_next + 1)

	for lbl in [_status_lbl, _streak_lbl, _fest_sub_lbl]:
		lbl.add_theme_font_override("font", body_f)
		lbl.add_theme_font_size_override("font_size", body_sz)
		lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)


func _on_play_daily() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var status := DailyRescueService.get_status(st)
	if not bool(status.get("can_play", false)):
		if _toast != null:
			_toast.realm = _realm
			if not bool(status.get("unlocked", false)):
				_toast.show_toast(tr("Unlocks after Level 5 — %d to go") % int(status.get("remaining_to_unlock", 5)), 2.0)
			else:
				_toast.show_toast(tr("Today's Daily Rescue is complete!"), 2.0)
		return
	var lvl_idx := int(status.get("level_index", 9))
	launch_special_requested.emit(lvl_idx, {
		"play_mode": "daily",
		"daily_date": str(status.get("date", "")),
	})
	launch_level_requested.emit(lvl_idx)


func _on_play_festival() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var fest := FestivalService.get_status(st)
	var next_stage := int(fest.get("next_stage", -1))
	var lvls: Array = fest.get("levels", [])
	if next_stage < 0 or next_stage >= lvls.size():
		return
	var lvl_idx := int(lvls[next_stage])
	launch_special_requested.emit(lvl_idx, {
		"play_mode": "festival",
		"festival_year": int(fest.get("year", 2026)),
		"festival_week": int(fest.get("week", 1)),
		"festival_stage": next_stage,
		"festival_realm": str(fest.get("realm", "ocean")),
	})
	launch_level_requested.emit(lvl_idx)
