extends ArkBottomSheet

## Phase 9 Ark Customize / Backdrops sheet (spec §6.8):
## Lists the 30 ThemeCatalog backdrops grouped by realm with unlock conditions.

var _filter_realm: String = "all"
var _filter_row: HBoxContainer
var _filter_btns: Dictionary = {}
var _list_vbox: VBoxContainer
var _toast: ArkToast
var _built_content: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Ark Backdrops"))
	_build_content()


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	_filter_row = HBoxContainer.new()
	_filter_row.name = "BackdropFilterRow"
	_filter_row.add_theme_constant_override("separation", 6)
	_filter_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_filter_row)

	for rk: String in ["all", "ocean", "fire", "ice", "heaven"]:
		var fb := ArkButton.new()
		fb.name = "BackdropFilter_%s" % rk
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
	_list_vbox.name = "BackdropsListVBox"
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
	var grouped := BackdropsService.get_backdrops_by_realm(st)

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	for rk: String in _filter_btns.keys():
		var b: ArkButton = _filter_btns[rk] as ArkButton
		if b != null:
			b.variant = "primary" if rk == _filter_realm else "secondary"
			b.set_realm(realm if rk == "all" else rk)

	for ch in _list_vbox.get_children():
		ch.queue_free()

	var order := ["ocean", "fire", "ice", "heaven"] if _filter_realm == "all" else [_filter_realm]
	for kd: String in order:
		var items: Array = grouped.get(kd, [])
		for entry_v in items:
			var entry: Dictionary = entry_v as Dictionary
			var tid := str(entry.get("id", ""))
			var tname := str(entry.get("name", ""))
			var is_unl := bool(entry.get("unlocked", false))
			var is_sel := bool(entry.get("selected", false))
			var req := int(entry.get("unlock_levels", 0))
			var rem := int(entry.get("remaining_levels", 0))

			var card := ArkPanel.new()
			card.name = "BackdropCard_%s" % tid
			card.realm = kd
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_list_vbox.add_child(card)

			var hbox := HBoxContainer.new()
			hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
			card.add_child(hbox)

			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(36, 36)
			swatch.color = entry.get("top", ArkTokens.get_realm_tokens(kd)["surface"]) as Color
			hbox.add_child(swatch)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hbox.add_child(col)

			var tl := Label.new()
			tl.text = "%s · %s" % [tname, kd.capitalize()]
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tl.add_theme_font_override("font", disp_f)
			tl.add_theme_font_size_override("font_size", body_sz)
			tl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if is_sel else (ArkTokens.TEXT_PRIMARY if is_unl else ArkTokens.TEXT_MUTED))
			col.add_child(tl)

			var sl := Label.new()
			sl.text = tr("Active Backdrop") if is_sel else (tr("Unlocked") if is_unl else tr("Complete %d levels (%d to go)") % [req, rem])
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.add_theme_font_override("font", body_f)
			sl.add_theme_font_size_override("font_size", cap_sz)
			sl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
			col.add_child(sl)

			var btn := ArkButton.new()
			btn.variant = "primary" if (is_unl and not is_sel) else "secondary"
			btn.set_realm(kd)
			btn.base_font_size = 12
			btn.custom_minimum_size = Vector2(84, 44)
			btn.disabled = (not is_unl) or is_sel
			btn.text = tr("Active") if is_sel else (tr("Use") if is_unl else tr("Locked"))
			btn.pressed.connect(func() -> void:
				if gm != null and bool(gm.call("select_theme", tid)):
					AchievementsService.evaluate(st, {"type": "backdrop_selected", "theme_id": tid})
					gm.call("flush_save")
					set_realm(kd)
					_refresh()
					_toast.realm = kd
					_toast.show_toast(tr("Backdrop set to %s!") % tname, 1.8)
			)
			hbox.add_child(btn)

	call_deferred("_layout_sheet")
