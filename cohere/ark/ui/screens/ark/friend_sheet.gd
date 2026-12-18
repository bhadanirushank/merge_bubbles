extends ArkBottomSheet

## Phase 9 Friend detail sheet (spec §6.8):
## Shows full mascot portrait, species & home territory, Companion perk badge,
## short bio, and Make Companion CTA.

signal companion_selected(mascot_id: String)

var _mascot_id: String = OnboardingService.PIP_MASCOT_ID
var _mascot: MascotDisplay
var _meta_lbl: Label
var _perk_panel: ArkPanel
var _perk_title_lbl: Label
var _perk_lbl: Label
var _bio_lbl: Label
var _companion_btn: ArkButton
var _toast: ArkToast
var _built_content: bool = false


func _ready() -> void:
	super._ready()
	set_title(tr("Friend"))
	_build_content()


func on_enter(params: Dictionary) -> void:
	_build_content()
	if params.has("mascot_id"):
		_mascot_id = str(params["mascot_id"])
	if params.has("realm"):
		set_realm(str(params["realm"]))
	else:
		var friend := RosterService.get_friend(_mascot_id)
		if not friend.is_empty():
			set_realm(str(friend.get("kingdom", "ocean")))
	_refresh()


func _build_content() -> void:
	if _built_content:
		return
	_built_content = true

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(132, 132)
	m_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(m_wrap)

	_mascot = MascotDisplay.new()
	_mascot.name = "FriendPortrait"
	m_wrap.add_child(_mascot)

	_meta_lbl = Label.new()
	_meta_lbl.name = "FriendMetaLabel"
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_meta_lbl)

	_perk_panel = ArkPanel.new()
	_perk_panel.name = "FriendPerkPanel"
	_perk_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_perk_panel)

	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 4)
	_perk_panel.add_child(p_col)

	_perk_title_lbl = Label.new()
	_perk_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_perk_title_lbl.text = tr("Companion Perk")
	p_col.add_child(_perk_title_lbl)

	_perk_lbl = Label.new()
	_perk_lbl.name = "FriendPerkLabel"
	_perk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_col.add_child(_perk_lbl)

	_bio_lbl = Label.new()
	_bio_lbl.name = "FriendBioLabel"
	_bio_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bio_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_content(_bio_lbl)

	_companion_btn = ArkButton.new()
	_companion_btn.name = "MakeCompanionButton"
	_companion_btn.variant = "primary"
	_companion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_companion_btn.pressed.connect(_on_make_companion)
	add_content(_companion_btn)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)
	_refresh()


func _refresh() -> void:
	if not _built_content:
		return
	var friend := RosterService.get_friend(_mascot_id)
	var fname := str(friend.get("name", "Friend"))
	var species := str(friend.get("display_species", ""))
	var terr := str(friend.get("territory_name", ""))
	var kingdom := str(friend.get("kingdom", realm)).capitalize()
	set_title(fname)

	var gm := get_node_or_null("/root/GameManager")
	var st: Dictionary = gm.get("state") if gm != null and gm.get("state") is Dictionary else {}
	var is_unl := RosterService.is_unlocked(st, _mascot_id)
	var is_active := CompanionService.get_active_companion_id(st) == _mascot_id

	_mascot.configure(_mascot_id, "win" if is_active else "idle", Vector2(124, 124), not is_unl)
	_meta_lbl.text = "%s · %s (%s)" % [species, terr, kingdom]
	_perk_lbl.text = str(friend.get("perk_label", ""))
	_bio_lbl.text = str(friend.get("bio", ""))
	_perk_panel.set_realm(str(friend.get("kingdom", realm)))

	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	_meta_lbl.add_theme_font_override("font", body_f)
	_meta_lbl.add_theme_font_size_override("font_size", cap_sz)
	_meta_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_MUTED)
	_perk_title_lbl.add_theme_font_override("font", disp_f)
	_perk_title_lbl.add_theme_font_size_override("font_size", cap_sz)
	_perk_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_perk_lbl.add_theme_font_override("font", disp_f)
	_perk_lbl.add_theme_font_size_override("font_size", body_sz)
	_perk_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_bio_lbl.add_theme_font_override("font", body_f)
	_bio_lbl.add_theme_font_size_override("font_size", body_sz)
	_bio_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)

	_companion_btn.set_realm(str(friend.get("kingdom", realm)))
	if not is_unl:
		_companion_btn.disabled = true
		_companion_btn.text = tr("Locked — Reach %s") % terr
	elif is_active:
		_companion_btn.disabled = true
		_companion_btn.text = tr("Active Companion")
	else:
		_companion_btn.disabled = false
		_companion_btn.text = tr("Make Companion")
	call_deferred("_layout_sheet")


func _on_make_companion() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not (gm.get("state") is Dictionary):
		return
	var st := gm.get("state") as Dictionary
	if CompanionService.set_companion(st, _mascot_id):
		var achs := AchievementsService.evaluate(st, {"type": "companion_selected", "mascot_id": _mascot_id})
		gm.call("flush_save")
		if gm.has_signal("progression_changed"):
			gm.emit_signal("progression_changed")
		if not achs.is_empty() and gm.has_signal("coins_changed"):
			gm.emit_signal("coins_changed", int(gm.call("get_coins")))
		var afx := ArkTheme.get_service(self, "AudioFx")
		if afx != null:
			afx.call("play_sfx", "coin")
		companion_selected.emit(_mascot_id)
		_refresh()
		var fname := str(RosterService.get_friend(_mascot_id).get("name", "Friend"))
		_toast.realm = realm
		_toast.show_toast(tr("%s is now your Companion!") % fname, 2.0)
