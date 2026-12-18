extends ArkBottomSheet

## Phase 9 Ark Roster sheet (spec §6.8):
## Shows all 30 territory friends + Rescue Log counts, realm filters, and opens FriendSheet.

const FRIEND_SHEET_SCENE := "res://ark/ui/screens/ark/friend_sheet.tscn"

var _filter_realm: String = "all"
var _summary_lbl: Label
var _filter_row: HBoxContainer
var _filter_btns: Dictionary = {}
var _list_vbox: VBoxContainer
var _toast: ArkToast
var _built_content: bool = false
var _gm_connected: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Ark Roster"))
	_build_content()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_signal("progression_changed"):
		gm.connect("progression_changed", Callable(self, "_refresh"))
		_gm_connected = true


func _exit_tree() -> void:
	super._exit_tree()
	if _gm_connected:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.is_connected("progression_changed", Callable(self, "_refresh")):
			gm.disconnect("progression_changed", Callable(self, "_refresh"))
		_gm_connected = false


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_refresh()


func on_resume() -> void:
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	_summary_lbl = Label.new()
	_summary_lbl.name = "RosterSummaryLabel"
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_summary_lbl)

	_filter_row = HBoxContainer.new()
	_filter_row.name = "RosterFilterRow"
	_filter_row.add_theme_constant_override("separation", 6)
	_filter_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_filter_row)

	for rk: String in ["all", "ocean", "fire", "ice", "heaven"]:
		var fb := ArkButton.new()
		fb.name = "Filter_%s" % rk
		fb.variant = "primary" if rk == _filter_realm else "secondary"
		fb.base_font_size = 12
		fb.custom_minimum_size = Vector2(0, 36)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.text = tr(rk.capitalize())
		fb.pressed.connect(func() -> void:
			_filter_realm = rk
			_refresh()
		)
		_filter_row.add_child(fb)
		_filter_btns[rk] = fb

	_list_vbox = VBoxContainer.new()
	_list_vbox.name = "RosterListVBox"
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	add_content(_list_vbox)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)
	_refresh()


func _refresh() -> void:
	if not _built_content:
		return
	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var log_sum := RosterService.get_rescue_log_summary(st)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	_summary_lbl.text = "%s: %d / 30 · %s: %d" % [
		tr("Friends Aboard"),
		int(log_sum.get("friends_count", 0)),
		tr("Rescued Stages"),
		int(log_sum.get("total_rescued", 0)),
	]
	_summary_lbl.add_theme_font_override("font", body_f)
	_summary_lbl.add_theme_font_size_override("font_size", cap_sz)
	_summary_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	for rk: String in _filter_btns.keys():
		var b: ArkButton = _filter_btns[rk] as ArkButton
		if b != null:
			b.variant = "primary" if rk == _filter_realm else "secondary"
			b.set_realm(realm if rk == "all" else rk)

	for ch in _list_vbox.get_children():
		ch.queue_free()

	var entries := RosterService.get_roster_entries(st, _filter_realm)
	for entry in entries:
		var mid := str(entry.get("mascot_id", ""))
		var fname := str(entry.get("name", ""))
		var terr := str(entry.get("territory_name", ""))
		var kd := str(entry.get("kingdom", "ocean"))
		var sl := int(entry.get("start_level", 1))
		var unl := bool(entry.get("unlocked", false))
		var is_comp := bool(entry.get("is_companion", false))
		var perk := str(entry.get("perk_label", ""))

		var row_panel := ArkPanel.new()
		row_panel.name = "RosterRow_%s" % mid
		row_panel.realm = kd
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list_vbox.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
		row_panel.add_child(hbox)

		var icon_wrap := CenterContainer.new()
		icon_wrap.custom_minimum_size = Vector2(52, 52)
		hbox.add_child(icon_wrap)

		var md := MascotDisplay.new()
		md.configure(mid, "idle", Vector2(48, 48), not unl)
		icon_wrap.add_child(md)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		hbox.add_child(col)

		var t_lbl := Label.new()
		t_lbl.text = ("%s ★ %s" % [fname, tr("Companion")]) if is_comp else (fname if unl else "??? · %s" % fname)
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.add_theme_font_override("font", disp_f)
		t_lbl.add_theme_font_size_override("font_size", body_sz)
		t_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if is_comp else (ArkTokens.TEXT_PRIMARY if unl else ArkTokens.TEXT_MUTED))
		col.add_child(t_lbl)

		var s_lbl := Label.new()
		s_lbl.text = ("%s · %s" % [terr, perk]) if unl else (tr("Level %d · %s") % [sl, terr])
		s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s_lbl.add_theme_font_override("font", body_f)
		s_lbl.add_theme_font_size_override("font_size", cap_sz)
		s_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
		col.add_child(s_lbl)

		var act_btn := ArkButton.new()
		act_btn.variant = "secondary" if unl else "ghost"
		act_btn.base_font_size = 12
		act_btn.custom_minimum_size = Vector2(76, 44)
		act_btn.text = tr("View") if unl else tr("Locked")
		act_btn.pressed.connect(func() -> void:
			if unl:
				var router := ArkTheme.get_service(self, "SceneRouter")
				if router != null:
					router.call("open_sheet", FRIEND_SHEET_SCENE, {
						"mascot_id": mid,
						"realm": kd,
						"instant": DisplayServer.get_name() == "headless",
					})
			else:
				_toast.realm = kd
				_toast.show_toast(tr("Complete Level %d (%s) to welcome %s.") % [sl, terr, fname], 2.2)
		)
		hbox.add_child(act_btn)
	call_deferred("_layout_sheet")
