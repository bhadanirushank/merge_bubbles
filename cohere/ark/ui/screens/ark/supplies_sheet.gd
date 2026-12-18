extends ArkBottomSheet

## Phase 9 Ark Supplies sheet (spec §6.8):
## Coins-only booster store (x1 = 250 coins, x3 = 750 coins). Zero IAPs.

var _coins_lbl: Label
var _hint_lbl: Label
var _list_vbox: VBoxContainer
var _toast: ArkToast
var _built_content: bool = false
var _focus_booster: String = ""
var _gm_connected: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Ark Supplies"))
	_build_content()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_signal("coins_changed"):
		gm.connect("coins_changed", Callable(self, "_on_coins_changed"))
		_gm_connected = true


func _exit_tree() -> void:
	super._exit_tree()
	if _gm_connected:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.is_connected("coins_changed", Callable(self, "_on_coins_changed")):
			gm.disconnect("coins_changed", Callable(self, "_on_coins_changed"))
		_gm_connected = false


func _on_coins_changed(_c: int) -> void:
	_refresh()


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.has("realm"):
		set_realm(str(params["realm"]))
	_focus_booster = str(params.get("focus_booster", ""))
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	_coins_lbl = Label.new()
	_coins_lbl.name = "SuppliesCoinsLabel"
	_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_content(_coins_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.name = "SuppliesHintLabel"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_hint_lbl)

	_list_vbox = VBoxContainer.new()
	_list_vbox.name = "SuppliesListVBox"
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
	var coins := int(st.get("coins", 0))
	var boosters: Dictionary = st.get("boosters", {}) if st.get("boosters") is Dictionary else {}
	var unlocked: Dictionary = st.get("unlocked_boosters", {}) if st.get("unlocked_boosters") is Dictionary else {}

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var head_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_coins_lbl.text = "%s: %d" % [tr("Coins"), coins]
	_coins_lbl.add_theme_font_override("font", disp_f)
	_coins_lbl.add_theme_font_size_override("font_size", head_sz)
	_coins_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	_hint_lbl.text = tr("Trade earned coins for extra helpers. Win levels & Treasure Tide to earn more coins.")
	_hint_lbl.add_theme_font_override("font", body_f)
	_hint_lbl.add_theme_font_size_override("font_size", cap_sz)
	_hint_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)

	for ch in _list_vbox.get_children():
		ch.queue_free()

	for item in SuppliesService.get_catalog():
		var bk := str(item.get("booster", ""))
		var title := str(item.get("title", ""))
		var sub := str(item.get("subtitle", ""))
		var ic_path := str(item.get("icon", ""))
		var p1 := int(item.get("price_single", 250))
		var p3 := int(item.get("price_triple", 750))
		var owned := int(boosters.get(bk, 0))
		var is_unl := bool(unlocked.get(bk, false))

		var card := ArkPanel.new()
		card.name = "SuppliesCard_%s" % bk
		card.realm = realm
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list_vbox.add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", ArkTokens.SPACE_XS)
		card.add_child(col)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
		col.add_child(top_r)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if ic_path != "" and ResourceLoader.exists(ic_path):
			ic.texture = load(ic_path) as Texture2D
		top_r.add_child(ic)

		var text_c := VBoxContainer.new()
		text_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(text_c)

		var t_lbl := Label.new()
		t_lbl.text = "%s · %s: %d%s" % [tr(title), tr("Owned"), owned, (" · Focus" if bk == _focus_booster else "")]
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.add_theme_font_override("font", disp_f)
		t_lbl.add_theme_font_size_override("font_size", head_sz)
		t_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD if is_unl else ArkTokens.TEXT_PRIMARY)
		text_c.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = tr(sub)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_override("font", body_f)
		d_lbl.add_theme_font_size_override("font_size", cap_sz)
		d_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
		text_c.add_child(d_lbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
		col.add_child(btn_row)

		var b1 := ArkButton.new()
		b1.name = "BuySingle_%s" % bk
		b1.variant = "secondary"
		b1.set_realm(realm)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b1.custom_minimum_size = Vector2(0, 44)
		b1.text = "×1 · %d" % p1
		b1.disabled = coins < p1
		b1.pressed.connect(func() -> void: _purchase(bk, 1, title))
		btn_row.add_child(b1)

		var b3 := ArkButton.new()
		b3.name = "BuyTriple_%s" % bk
		b3.variant = "primary"
		b3.set_realm(realm)
		b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b3.custom_minimum_size = Vector2(0, 44)
		b3.text = "×3 · %d" % p3
		b3.disabled = coins < p3
		b3.pressed.connect(func() -> void: _purchase(bk, 3, title))
		btn_row.add_child(b3)

	call_deferred("_layout_sheet")


func _purchase(booster_key: String, pack_size: int, title: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not (gm.get("state") is Dictionary):
		return
	var st := gm.get("state") as Dictionary
	var res := SuppliesService.buy_pack(st, booster_key, pack_size)
	if bool(res.get("ok", false)):
		AchievementsService.evaluate(st, {"type": "supplies_purchased", "booster": booster_key, "pack_size": pack_size})
		gm.call("flush_save")
		if gm.has_signal("coins_changed"):
			gm.emit_signal("coins_changed", int(st.get("coins", 0)))
		if gm.has_signal("boosters_changed"):
			gm.emit_signal("boosters_changed")
		var afx := ArkTheme.get_service(self, "AudioFx")
		if afx != null:
			afx.call("play_sfx", "coin")
		_refresh()
		_toast.realm = realm
		_toast.show_toast("+%d %s" % [pack_size, tr(title)], 1.8)
	else:
		_toast.realm = realm
		_toast.show_toast(tr("Earn more coins by winning levels or Treasure Tide."), 2.0)
