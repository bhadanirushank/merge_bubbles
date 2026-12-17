extends Control

## Phase 2 Component Gallery (dev tool, never exported).
## Renders every Ark UI component across Ocean, Fire, Ice, and Heaven realm tints
## with safe-area support, Easy-Read / 130% text scale responsiveness, and
## optional BottomSheet / Dialog showcase.

const REALMS := ["ocean", "fire", "ice", "heaven"]

@export var active_realm: String = "ocean"

var _backdrop: ArkRealmBackdrop
var _safe: ArkSafeAreaContainer
var _root_vbox: VBoxContainer
var _header_lbl: Label
var _sub_lbl: Label
var _scroll: ScrollContainer
var _sections_vbox: VBoxContainer
var _bottom_sheet: ArkBottomSheet
var _toast: ArkToast
var _acc_connected: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_gallery()
	_connect_acc()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(_refresh_typography):
			acc.changed.disconnect(_refresh_typography)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.changed.connect(_refresh_typography)
		_acc_connected = true


func set_viewport_size_override(vp_sz: Vector2) -> void:
	size = vp_sz
	if _safe != null:
		_safe.set_viewport_size_override(vp_sz)


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	if _safe != null:
		_safe.set_debug_insets(top_px, bottom_px, left_px, right_px)
	if _bottom_sheet != null:
		_bottom_sheet.set_debug_safe_insets(top_px, bottom_px, left_px, right_px)


func set_realm(next_realm: String) -> void:
	active_realm = next_realm if REALMS.has(next_realm) else "ocean"
	_rebuild_sections()


func open_demo_sheet() -> void:
	if _bottom_sheet != null:
		_bottom_sheet.set_realm(active_realm)
		_bottom_sheet.open_sheet(true)


func close_demo_sheet() -> void:
	if _bottom_sheet != null:
		_bottom_sheet.close_sheet(true)


func _build_gallery() -> void:
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.realm = active_realm
	add_child(_backdrop)

	_safe = ArkSafeAreaContainer.new()
	_safe.extra_padding = ArkTokens.SPACE_MD
	add_child(_safe)

	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_safe.add_child(_root_vbox)

	_header_lbl = Label.new()
	_header_lbl.text = "Word Ark Component Gallery"
	_header_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_header_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Design tokens, realm tints, typography, and MotionKit controls."
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_sub_lbl)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_scroll)

	_sections_vbox = VBoxContainer.new()
	_sections_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_scroll.add_child(_sections_vbox)

	var tab_bar := ArkTabBar.new()
	tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.set_badge(2, true)
	_root_vbox.add_child(tab_bar)

	_toast = ArkToast.new()
	_toast.visible = false
	add_child(_toast)

	_bottom_sheet = ArkBottomSheet.new()
	_bottom_sheet.visible = false
	_bottom_sheet.set_title("Voyage Sheet Preview")
	var sheet_lbl := Label.new()
	sheet_lbl.text = "Safe-area bottom sheet supporting swipe down and scrim tap dismiss."
	sheet_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_sheet.add_content(sheet_lbl)
	var sheet_cta := ArkButton.new()
	sheet_cta.text = "Set Sail"
	_bottom_sheet.add_content(sheet_cta)
	add_child(_bottom_sheet)

	_rebuild_sections()
	_refresh_typography()


func _refresh_typography() -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	var f_bold: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var f_reg: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var h_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var b_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	if _header_lbl != null:
		_header_lbl.add_theme_font_override("font", f_bold)
		_header_lbl.add_theme_font_size_override("font_size", h_fs)
		_header_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
		_header_lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.05, 0.12, 0.80))
		_header_lbl.add_theme_constant_override("shadow_offset_y", 2)
	if _sub_lbl != null:
		_sub_lbl.add_theme_font_override("font", f_reg)
		_sub_lbl.add_theme_font_size_override("font_size", b_fs)
		_sub_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
		_sub_lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.05, 0.12, 0.80))
		_sub_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_rebuild_sections()


func _rebuild_sections() -> void:
	if _sections_vbox == null:
		return
	for ch in _sections_vbox.get_children():
		ch.queue_free()
	if _backdrop != null:
		_backdrop.set_realm(active_realm)

	var acc := get_node_or_null("/root/AccessibilityService")
	var f_bold: Font = acc.call("get_body_font", true) if acc != null else ThemeDB.fallback_font
	var cap_fs: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	# Section 1: Realm Switcher Chips
	var realm_panel := ArkPanel.new()
	realm_panel.realm = active_realm
	realm_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_vbox.add_child(realm_panel)

	var rp_box := VBoxContainer.new()
	rp_box.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	realm_panel.add_child(rp_box)

	var rp_title := Label.new()
	rp_title.text = "Realm Tints & Chips"
	rp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rp_title.add_theme_font_override("font", f_bold)
	rp_title.add_theme_font_size_override("font_size", cap_fs)
	rp_title.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	rp_box.add_child(rp_title)

	var chip_flow := HFlowContainer.new()
	chip_flow.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	chip_flow.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	rp_box.add_child(chip_flow)
	for r_name: String in REALMS:
		var ch := ArkChip.new()
		ch.text = r_name.capitalize()
		ch.realm = r_name
		ch.selected = (r_name == active_realm)
		var r_capture: String = r_name
		ch.pressed.connect(func() -> void: set_realm(r_capture))
		chip_flow.add_child(ch)

	# Section 2: Buttons & Resource Counters
	var btn_panel := ArkPanel.new()
	btn_panel.realm = active_realm
	btn_panel.raised = true
	btn_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_vbox.add_child(btn_panel)

	var bp_box := VBoxContainer.new()
	bp_box.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	btn_panel.add_child(bp_box)

	var bp_title := Label.new()
	bp_title.text = "Buttons & Resource Counters"
	bp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bp_title.add_theme_font_override("font", f_bold)
	bp_title.add_theme_font_size_override("font_size", cap_fs)
	bp_title.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	bp_box.add_child(bp_title)

	var btn_flow := HFlowContainer.new()
	btn_flow.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	btn_flow.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	bp_box.add_child(btn_flow)

	for pair in [["primary", "Set Sail"], ["secondary", "Open Sheet"], ["ghost", "Details"], ["icon", "★"]]:
		var ab := ArkButton.new()
		ab.variant = pair[0]
		ab.text = pair[1]
		ab.realm = active_realm
		if pair[0] == "secondary":
			ab.pressed.connect(open_demo_sheet)
		btn_flow.add_child(ab)

	var res_flow := HFlowContainer.new()
	res_flow.add_theme_constant_override("h_separation", ArkTokens.SPACE_SM)
	res_flow.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	bp_box.add_child(res_flow)

	var coins_rc := ArkResourceCounter.new()
	coins_rc.realm = active_realm
	coins_rc.icon_path = ArkResourceCounter.ICON_COIN_PATH
	coins_rc.set_value(1500, false)
	res_flow.add_child(coins_rc)

	var hearts_rc := ArkResourceCounter.new()
	hearts_rc.realm = active_realm
	hearts_rc.icon_path = ArkResourceCounter.ICON_HEART_PATH
	hearts_rc.show_plus_button = true
	hearts_rc.set_value(5, false)
	res_flow.add_child(hearts_rc)

	# Section 3: Progress, Stars, Badges & Stagger Cards
	var meta_panel := ArkPanel.new()
	meta_panel.realm = active_realm
	meta_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_vbox.add_child(meta_panel)

	var mp_box := VBoxContainer.new()
	mp_box.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	meta_panel.add_child(mp_box)

	var mp_title := Label.new()
	mp_title.text = "Badges, Progress Ring & Stagger Cards"
	mp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mp_title.add_theme_font_override("font", f_bold)
	mp_title.add_theme_font_size_override("font_size", cap_fs)
	mp_title.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	mp_box.add_child(mp_title)

	var ring_row := HFlowContainer.new()
	ring_row.add_theme_constant_override("h_separation", ArkTokens.SPACE_MD)
	ring_row.add_theme_constant_override("v_separation", ArkTokens.SPACE_SM)
	mp_box.add_child(ring_row)

	var pr := ArkProgressRing.new()
	pr.realm = active_realm
	pr.set_progress(0.75, "75%")
	ring_row.add_child(pr)

	var sr := ArkStarRow.new()
	sr.set_stars(3, false)
	ring_row.add_child(sr)

	for b_spec in [
		["difficulty", "Easy", "easy"],
		["difficulty", "Hard", "hard"],
		["difficulty", "Super Hard", "super_hard"],
		["rescue", "Rescue", "easy"],
		["treasure", "Chest", "easy"],
		["wind", "Fair Winds x3", "easy"],
	]:
		var bg := ArkBadge.new()
		bg.configure(b_spec[0], b_spec[1], b_spec[2])
		ring_row.add_child(bg)

	var stagger_list := ArkStaggerList.new()
	stagger_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_box.add_child(stagger_list)

	var card1 := ArkCardTile.new()
	card1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card1.configure("Pip · Baby Octopus", "Companion Perk: +1 starting move", active_realm, "res://assets/textures/mascots/mascot_ocean_octopus_portrait.png")
	stagger_list.add_stagger_item(card1)

	var card2 := ArkCardTile.new()
	card2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card2.configure("Coral Lagoon", "Territory 1 · Levels 1–10", active_realm, "res://assets/textures/ui_home/ui_map_scroll.png")
	stagger_list.add_stagger_item(card2)
