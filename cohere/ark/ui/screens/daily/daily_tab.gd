extends Control

## Phase 3 Daily Tab (spec §5.7 / §6.9 / §6.10 real lock/unlock rules & dates).
## Full 7-day flame track and Festival board arrive in Phase 10.

signal launch_level_requested(level_index: int)

var _scroll: ScrollContainer
var _title_lbl: Label
var _status_lbl: Label
var _unlock_bar: ProgressBar
var _streak_lbl: Label
var _play_btn: ArkButton
var _festival_lbl: Label
var _toast: ArkToast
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

	var daily_panel := ArkPanel.new()
	daily_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(daily_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	daily_panel.add_child(col)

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
	_unlock_bar.custom_minimum_size = Vector2(0, 14)
	col.add_child(_unlock_bar)

	_streak_lbl = Label.new()
	_streak_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_streak_lbl)

	_play_btn = ArkButton.new()
	_play_btn.name = "DailyPlayButton"
	_play_btn.variant = "primary"
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(_on_play_daily)
	col.add_child(_play_btn)

	var fest_panel := ArkPanel.new()
	fest_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(fest_panel)

	_festival_lbl = Label.new()
	_festival_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fest_panel.add_child(_festival_lbl)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)


func _today_seed_int() -> int:
	var dt := Time.get_date_dict_from_system(false)
	return int(dt.get("year", 2026)) * 10000 + int(dt.get("month", 1)) * 100 + int(dt.get("day", 1))


func _daily_level_index() -> int:
	var total := maxi(LevelRepository.count(), 1)
	var seed_val := _today_seed_int()
	# Deterministic index in unlocked Medium band (levels 10..min(250, total))
	var pool_span := mini(total - 10, 240)
	if pool_span <= 1:
		return 0
	return 10 + (seed_val % pool_span)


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
	var completed := int(gm.call("get_completed_count")) if gm != null else 0
	var st_dict: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var dy: Dictionary = st_dict.get("daily", {}) if st_dict.get("daily") is Dictionary else {}
	var streak := int(dy.get("streak", 0))
	var shields := int(dy.get("shields", 0))
	var last_date := str(dy.get("last_date", ""))
	var today_str := "%08d" % _today_seed_int()

	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_HEADING)) if acc != null else ArkTokens.FONT_HEADING
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	_title_lbl.text = tr("Daily Rescue")
	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", head_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_unlock_bar.value = float(mini(completed, 5))
	_unlock_bar.visible = completed < 5

	var unlocked := completed >= 5
	if not unlocked:
		_status_lbl.text = tr("Unlocks after Level 5 — %d to go") % (5 - completed)
		_play_btn.disabled = true
		_play_btn.text = tr("Unlocks after Level 5")
	elif last_date == today_str:
		_status_lbl.text = tr("Today's Daily Rescue is complete. Return tomorrow!")
		_play_btn.disabled = true
		_play_btn.text = tr("Completed Today")
	else:
		_status_lbl.text = "%s · %s" % [tr("A new Daily Rescue waits every day."), tr("Does not use hearts.")]
		_play_btn.disabled = false
		_play_btn.text = tr("Play Daily Rescue")

	_streak_lbl.text = "%s: %d · %s: %d / 2" % [tr("Streak"), streak, tr("Streak Shields"), shields]
	_festival_lbl.text = "%s\n%s: %s · 0 / 10" % [tr("Weekly Realm Festival"), tr("Active Realm"), _realm.capitalize()]

	for lbl in [_status_lbl, _streak_lbl, _festival_lbl]:
		lbl.add_theme_font_override("font", body_f)
		lbl.add_theme_font_size_override("font_size", body_sz)
		lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)


func _on_play_daily() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var completed := int(gm.call("get_completed_count")) if gm != null else 0
	if completed < 5:
		if _toast != null:
			_toast.realm = _realm
			_toast.show_toast(tr("Unlocks after Level 5 — %d to go") % (5 - completed), 2.0)
		return
	launch_level_requested.emit(_daily_level_index())
