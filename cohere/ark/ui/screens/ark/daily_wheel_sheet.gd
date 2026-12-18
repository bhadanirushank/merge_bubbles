extends ArkBottomSheet

## Phase 9 Daily Wheel sheet (spec §6.8):
## 1 free weighted spin/day using DailySpinRules.default_table(),
## transparent odds table, and countdown until next local day.

var _status_lbl: Label
var _timer_lbl: Label
var _spin_btn: ArkButton
var _odds_panel: ArkPanel
var _odds_vbox: VBoxContainer
var _result_lbl: Label
var _toast: ArkToast
var _built_content: bool = false
var _tick_accum: float = 0.0
var _last_won_index: int = -1


func _ready() -> void:
	super._ready()
	set_title(tr("Daily Wheel"))
	_build_content()


func _process(delta: float) -> void:
	if not visible:
		return
	_tick_accum += delta
	if _tick_accum >= 1.0:
		_tick_accum = 0.0
		_update_timer_only()


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	_status_lbl = Label.new()
	_status_lbl.name = "WheelStatusLabel"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_status_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.name = "WheelTimerLabel"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_timer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_timer_lbl)

	_result_lbl = Label.new()
	_result_lbl.name = "WheelResultLabel"
	_result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_lbl.visible = false
	add_content(_result_lbl)

	_spin_btn = ArkButton.new()
	_spin_btn.name = "WheelSpinButton"
	_spin_btn.variant = "primary"
	_spin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spin_btn.pressed.connect(_on_spin_pressed)
	add_content(_spin_btn)

	_odds_panel = ArkPanel.new()
	_odds_panel.name = "WheelOddsPanel"
	_odds_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_odds_panel)

	_odds_vbox = VBoxContainer.new()
	_odds_vbox.add_theme_constant_override("separation", 6)
	_odds_panel.add_child(_odds_vbox)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)
	_refresh()


func _update_timer_only() -> void:
	if _timer_lbl == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	if DailyWheelService.is_available(st):
		_timer_lbl.text = tr("1 free spin ready today!")
	else:
		var rem := DailyWheelService.seconds_until_next_local_day()
		_timer_lbl.text = "%s: %s" % [tr("Next spin in"), DailyWheelService.format_countdown(rem)]


func _refresh() -> void:
	if not _built_content:
		return
	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var avail := DailyWheelService.is_available(st)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_status_lbl.text = tr("Spin for coins or free helper supplies!") if avail else tr("Today's spin claimed!")
	_status_lbl.add_theme_font_override("font", disp_f)
	_status_lbl.add_theme_font_size_override("font_size", head_sz)
	_status_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if avail else ArkTokens.TEXT_PRIMARY)

	_update_timer_only()
	_timer_lbl.add_theme_font_override("font", body_f)
	_timer_lbl.add_theme_font_size_override("font_size", cap_sz)
	_timer_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	_result_lbl.add_theme_font_override("font", disp_f)
	_result_lbl.add_theme_font_size_override("font_size", head_sz)
	_result_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_spin_btn.set_realm(realm)
	_spin_btn.disabled = not avail
	_spin_btn.text = tr("Spin Daily Wheel") if avail else tr("Come Back Tomorrow")

	_odds_panel.set_realm(realm)
	for ch in _odds_vbox.get_children():
		ch.queue_free()

	var hdr := Label.new()
	hdr.text = tr("Prize Odds")
	hdr.add_theme_font_override("font", disp_f)
	hdr.add_theme_font_size_override("font_size", cap_sz)
	hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_odds_vbox.add_child(hdr)

	var odds := DailyWheelService.get_odds_table()
	for i in odds.size():
		var entry: Dictionary = odds[i]
		var row := HBoxContainer.new()
		var l := Label.new()
		var won_mark := " ★" if i == _last_won_index else ""
		l.text = "%s%s" % [str(entry.get("display_label", entry.get("label", ""))), won_mark]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_override("font", disp_f if i == _last_won_index else body_f)
		l.add_theme_font_size_override("font_size", cap_sz)
		l.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if i == _last_won_index else ArkTokens.TEXT_PRIMARY)
		row.add_child(l)

		var r := Label.new()
		r.text = "%.1f%%" % float(entry.get("percent", 0.0))
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_theme_font_override("font", body_f)
		r.add_theme_font_size_override("font_size", cap_sz)
		r.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
		row.add_child(r)
		_odds_vbox.add_child(row)

	call_deferred("_layout_sheet")


func _on_spin_pressed() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not (gm.get("state") is Dictionary):
		return
	var st := gm.get("state") as Dictionary
	var res := DailyWheelService.spin(st)
	if not bool(res.get("ok", false)):
		_refresh()
		return

	_last_won_index = int(res.get("index", -1))
	var rew: Dictionary = res.get("reward", {})
	var lbl := DailyWheelService.display_label(rew)
	AchievementsService.evaluate(st, {"type": "daily_wheel_spun"})
	gm.call("flush_save")
	if gm.has_signal("coins_changed"):
		gm.emit_signal("coins_changed", int(st.get("coins", 0)))
	if gm.has_signal("boosters_changed"):
		gm.emit_signal("boosters_changed")
	if gm.has_signal("progression_changed"):
		gm.emit_signal("progression_changed")

	var afx := ArkTheme.get_service(self, "AudioFx")
	if afx != null:
		afx.call("play_sfx", "coin")

	_result_lbl.visible = true
	_result_lbl.text = "%s: %s!" % [tr("Prize Won"), lbl]
	_refresh()
	_toast.realm = realm
	_toast.show_toast(tr("Won: %s!") % lbl, 2.2)
