extends ArkBottomSheet

## Phase 10 Word Card detail sheet (spec §5.8 & §6.11):
## Shows category title, realm & source level badge, member word chips, and clue/fun fact.

var _card: Dictionary = {}
var _badges_row: HFlowContainer
var _realm_badge: ArkBadge
var _lvl_badge: ArkBadge
var _words_hdr: Label
var _words_flow: HFlowContainer
var _clue_panel: ArkPanel
var _clue_lbl: Label
var _built_content: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Word Card"))
	_build_content()


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.get("card") is Dictionary:
		_card = WordJournalService.get_card_detail(params["card"] as Dictionary)
	if params.has("realm"):
		set_realm(str(params["realm"]))
	elif str(_card.get("realm", "")) != "":
		set_realm(str(_card.get("realm", "ocean")))
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	_badges_row = HFlowContainer.new()
	_badges_row.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	_badges_row.add_theme_constant_override("v_separation", ArkTokens.SPACE_XS)
	add_content(_badges_row)

	_realm_badge = ArkBadge.new()
	_badges_row.add_child(_realm_badge)

	_lvl_badge = ArkBadge.new()
	_badges_row.add_child(_lvl_badge)

	_words_hdr = Label.new()
	_words_hdr.text = tr("Words in this group")
	add_content(_words_hdr)

	_words_flow = HFlowContainer.new()
	_words_flow.name = "WordCardWordsFlow"
	_words_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words_flow.add_theme_constant_override("h_separation", 8)
	_words_flow.add_theme_constant_override("v_separation", 8)
	add_content(_words_flow)

	_clue_panel = ArkPanel.new()
	_clue_panel.name = "WordCardCluePanel"
	_clue_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_clue_panel)

	_clue_lbl = Label.new()
	_clue_lbl.name = "WordCardClueLabel"
	_clue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clue_panel.add_child(_clue_lbl)
	_refresh()


func _refresh() -> void:
	if not _built_content:
		return
	var title := str(_card.get("title", "Word Card"))
	var kd := str(_card.get("realm", realm))
	var lvl_num := int(_card.get("level_num", 0))
	set_title(title)
	_realm_badge.configure("difficulty", "%s Kingdom" % kd.capitalize(), "easy")
	if lvl_num > 0:
		_lvl_badge.visible = true
		_lvl_badge.configure("wind", "%s %d" % [tr("Level"), lvl_num], "easy")
	else:
		_lvl_badge.visible = false

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_words_hdr.add_theme_font_override("font", disp_f)
	_words_hdr.add_theme_font_size_override("font_size", cap_sz)
	_words_hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)

	for ch in _words_flow.get_children():
		ch.queue_free()
	var words: Array = _card.get("words", []) if _card.get("words") is Array else []
	for w in words:
		var pill := ArkPanel.new()
		pill.realm = kd
		var wl := Label.new()
		wl.text = str(w)
		wl.add_theme_font_override("font", disp_f)
		wl.add_theme_font_size_override("font_size", body_sz)
		wl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
		pill.add_child(wl)
		_words_flow.add_child(pill)

	_clue_panel.set_realm(kd)
	_clue_lbl.text = str(_card.get("clue", ""))
	_clue_lbl.add_theme_font_override("font", body_f)
	_clue_lbl.add_theme_font_size_override("font_size", body_sz)
	_clue_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	call_deferred("_layout_sheet")
