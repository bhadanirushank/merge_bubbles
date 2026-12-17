extends Control

## Beat 3 First-Rescue Sequence & Rescue Card (spec §5.3):
## Bubble crack -> Pip curved arc hop to Ark icon -> Rescue Card revealing
## Pip as active Companion and the tutorial Word Cards collected from Level 1.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"

var _backdrop: ArkRealmBackdrop
var _safe_area: ArkSafeAreaContainer
var _anim_stage: Control
var _pod_bubble: PanelContainer
var _crack_label: Label
var _ark_icon_panel: ArkPanel
var _pip_anim: MascotDisplay
var _card_scroll: ScrollContainer
var _card_vbox: VBoxContainer
var _title_lbl: Label
var _body_lbl: Label
var _comp_badge: ArkBadge
var _comp_mascot: MascotDisplay
var _comp_perk_lbl: Label
var _cards_hdr: Label
var _cards_col: VBoxContainer
var _board_btn: ArkButton

var _completed_categories: Array = []
var _sequence_done: bool = false
var _navigated: bool = false
var _anim_tween: Tween = null
var _seq_active: bool = false
var _seq_elapsed: float = 0.0
var _seq_start_p: Vector2 = Vector2.ZERO
var _seq_ctrl_p: Vector2 = Vector2.ZERO
var _seq_end_p: Vector2 = Vector2.ZERO
var _acc_connected: bool = false


func _ready() -> void:
	OnboardingService.register_translations()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_connect_acc()
	_apply_style()


func _exit_tree() -> void:
	_kill_anim()
	if _acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_style):
			acc.changed.disconnect(_apply_style)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_style)
		_acc_connected = true


func _build_ui() -> void:
	if _backdrop != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "RescueCardBackdrop"
	add_child(_backdrop)
	_backdrop.set_realm("ocean")

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "RescueCardSafeArea"
	_safe_area.extra_padding = ArkTokens.SPACE_MD
	add_child(_safe_area)

	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_safe_area.add_child(outer)

	# Stage A/B animation stage (crack & arc hop)
	_anim_stage = Control.new()
	_anim_stage.name = "RescueAnimStage"
	_anim_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anim_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_anim_stage.gui_input.connect(_on_stage_input)
	outer.add_child(_anim_stage)

	_pod_bubble = PanelContainer.new()
	_pod_bubble.custom_minimum_size = Vector2(180, 180)
	_pod_bubble.size = Vector2(180, 180)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.22, 0.78, 0.84, 0.28)
	b_sb.border_color = Color(0.82, 0.99, 0.99, 0.82)
	b_sb.set_border_width_all(3)
	b_sb.set_corner_radius_all(90)
	_pod_bubble.add_theme_stylebox_override("panel", b_sb)
	_anim_stage.add_child(_pod_bubble)

	_crack_label = Label.new()
	_crack_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crack_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crack_label.text = ""
	_pod_bubble.add_child(_crack_label)

	_ark_icon_panel = ArkPanel.new()
	_ark_icon_panel.custom_minimum_size = Vector2(88, 88)
	_ark_icon_panel.size = Vector2(88, 88)
	var ark_lbl := Label.new()
	ark_lbl.text = "Ark"
	ark_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ark_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ark_icon_panel.add_child(ark_lbl)
	_anim_stage.add_child(_ark_icon_panel)

	_pip_anim = MascotDisplay.new()
	_pip_anim.name = "RescuePipHop"
	_pip_anim.configure(OnboardingService.PIP_MASCOT_ID, "win", Vector2(124, 124), false)
	_anim_stage.add_child(_pip_anim)

	# Stage C Rescue Card content
	_card_scroll = ScrollContainer.new()
	_card_scroll.name = "RescueCardScroll"
	_card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_scroll.visible = false
	outer.add_child(_card_scroll)

	_card_vbox = VBoxContainer.new()
	_card_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_vbox.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	_card_scroll.add_child(_card_vbox)

	_title_lbl = Label.new()
	_title_lbl.name = "RescueCardTitle"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_vbox.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.name = "RescueCardBody"
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_vbox.add_child(_body_lbl)

	var comp_panel := ArkPanel.new()
	comp_panel.name = "CompanionRewardPanel"
	comp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_vbox.add_child(comp_panel)

	var comp_col := VBoxContainer.new()
	comp_col.alignment = BoxContainer.ALIGNMENT_CENTER
	comp_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	comp_panel.add_child(comp_col)

	_comp_badge = ArkBadge.new()
	_comp_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	comp_col.add_child(_comp_badge)

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(148, 148)
	comp_col.add_child(m_wrap)

	_comp_mascot = MascotDisplay.new()
	_comp_mascot.name = "RescueCardPipMascot"
	_comp_mascot.configure(OnboardingService.PIP_MASCOT_ID, "win", Vector2(140, 140), false)
	m_wrap.add_child(_comp_mascot)

	_comp_perk_lbl = Label.new()
	_comp_perk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_comp_perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comp_col.add_child(_comp_perk_lbl)

	_cards_hdr = Label.new()
	_cards_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_vbox.add_child(_cards_hdr)

	_cards_col = VBoxContainer.new()
	_cards_col.name = "RescueWordCards"
	_cards_col.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	_card_vbox.add_child(_cards_col)

	_board_btn = ArkButton.new()
	_board_btn.name = "BoardArkButton"
	_board_btn.variant = "primary"
	_board_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_btn.base_font_size = 18
	_board_btn.visible = false
	_board_btn.pressed.connect(_on_board_ark_pressed)
	outer.add_child(_board_btn)


func _apply_style() -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var title_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	var cap_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION

	if _title_lbl != null:
		_title_lbl.text = tr("Pip the baby octopus is safe!")
		_title_lbl.add_theme_font_override("font", disp_f)
		_title_lbl.add_theme_font_size_override("font_size", title_sz)
		_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	if _body_lbl != null:
		_body_lbl.text = tr("Welcome aboard. Every word group helps another friend home.")
		_body_lbl.add_theme_font_override("font", body_f)
		_body_lbl.add_theme_font_size_override("font_size", body_sz)
		_body_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _comp_badge != null:
		_comp_badge.configure("rescue", tr("Active Companion"), "easy")
	if _comp_perk_lbl != null:
		_comp_perk_lbl.text = "Pip · %s" % tr("+1 wind move at level start")
		_comp_perk_lbl.add_theme_font_override("font", body_f)
		_comp_perk_lbl.add_theme_font_size_override("font_size", cap_sz)
		_comp_perk_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _cards_hdr != null:
		_cards_hdr.text = tr("First Word Cards Collected")
		_cards_hdr.add_theme_font_override("font", disp_f)
		_cards_hdr.add_theme_font_size_override("font_size", body_sz)
		_cards_hdr.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	if _board_btn != null:
		_board_btn.text = tr("Board the Ark")


func _populate_word_cards() -> void:
	if _cards_col == null:
		return
	for ch in _cards_col.get_children():
		ch.queue_free()
	var gm := get_node_or_null("/root/GameManager")
	var cats: Array = _completed_categories.duplicate()
	if cats.is_empty() and gm != null:
		cats = gm.call("get_discovered_categories")
	if cats.is_empty():
		cats = ["Fruits", "Animals"]
	var lvl1_sets: Array = LevelRepository.get_level(0).get("sets", [])
	for c_raw in cats:
		var title := str(c_raw)
		var words_str := tr("Discovered Word Card")
		for s_raw in lvl1_sets:
			var sd: Dictionary = s_raw
			if str(sd.get("title", "")) == title:
				var w_arr: PackedStringArray = PackedStringArray()
				for w in (sd.get("words", []) as Array):
					w_arr.append(str(w))
				if not w_arr.is_empty():
					words_str = ", ".join(w_arr)
				break
		var tile := ArkCardTile.new()
		tile.configure(title, words_str, "ocean")
		_cards_col.add_child(tile)


func set_debug_safe_insets(top_px: int, bottom_px: int, left_px: int = 0, right_px: int = 0) -> void:
	_build_ui()
	_safe_area.set_debug_insets(top_px, bottom_px, left_px, right_px)


func set_viewport_size_override(vp_size: Vector2) -> void:
	_build_ui()
	_safe_area.set_viewport_size_override(vp_size)


func show_card_immediately(cats: Array = []) -> void:
	if not cats.is_empty():
		_completed_categories = cats.duplicate()
	_apply_onboarding_rewards()
	_show_rescue_card()


func on_enter(params: Dictionary) -> void:
	OnboardingService.register_translations()
	var raw_cats: Variant = params.get("completed_categories", [])
	if raw_cats is Array:
		_completed_categories = (raw_cats as Array).duplicate()
	else:
		_completed_categories = []
	_navigated = false
	_sequence_done = false
	_apply_style()
	_apply_onboarding_rewards()
	_run_rescue_sequence()


func on_exit() -> void:
	_kill_anim()


func on_resume() -> void:
	_apply_style()


func _kill_anim() -> void:
	_seq_active = false
	set_process(false)
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null


func _apply_onboarding_rewards() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		var st_var: Variant = gm.get("state")
		if st_var is Dictionary:
			OnboardingService.complete_onboarding(st_var as Dictionary, _completed_categories)
			gm.call("flush_save")
			gm.call("emit_all")


func _run_rescue_sequence() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if rm:
		_show_rescue_card()
		return

	_anim_stage.visible = true
	_card_scroll.visible = false
	_board_btn.visible = false

	var stage_sz := _anim_stage.size
	if stage_sz.x < 40.0 or stage_sz.y < 40.0:
		stage_sz = Vector2(350, 420)
	var bubble_pos := stage_sz * Vector2(0.5, 0.52) - Vector2(90, 90)
	var ark_pos := Vector2(stage_sz.x * 0.5 - 44.0, 28.0)
	_pod_bubble.position = bubble_pos
	_pod_bubble.scale = Vector2.ONE
	_pod_bubble.modulate.a = 1.0
	_ark_icon_panel.position = ark_pos
	_pip_anim.position = bubble_pos + Vector2(28, 28)
	_pip_anim.scale = Vector2.ONE

	_kill_anim()
	_seq_start_p = _pip_anim.position
	_seq_end_p = ark_pos + Vector2(-18, -10)
	_seq_ctrl_p = (_seq_start_p + _seq_end_p) * 0.5 + Vector2(-72, -64)
	_seq_elapsed = 0.0
	_seq_active = true
	set_process(true)


func _process(delta: float) -> void:
	if not _seq_active or _sequence_done:
		return
	var step := maxf(delta, 1.0 / 60.0) if DisplayServer.get_name() == "headless" else delta
	_seq_elapsed += step
	var crack_dur := 0.45
	var hop_dur := 0.50
	if _seq_elapsed < crack_dur:
		var ct := _seq_elapsed / crack_dur
		if is_instance_valid(_crack_label):
			_crack_label.text = "✦"
		if is_instance_valid(_pod_bubble):
			var wobble := sin(ct * PI * 3.0) * 0.07
			_pod_bubble.scale = Vector2(1.0 + wobble, 1.0 - wobble)
			if ct > 0.65:
				_pod_bubble.modulate.a = clampf(1.0 - (ct - 0.65) / 0.35, 0.0, 1.0)
	elif _seq_elapsed < crack_dur + hop_dur:
		if is_instance_valid(_pod_bubble):
			_pod_bubble.modulate.a = 0.0
		var t := clampf((_seq_elapsed - crack_dur) / hop_dur, 0.0, 1.0)
		var u := 1.0 - t
		if is_instance_valid(_pip_anim):
			_pip_anim.position = u * u * _seq_start_p + 2.0 * u * t * _seq_ctrl_p + t * t * _seq_end_p
			_pip_anim.scale = Vector2.ONE * lerpf(1.0, 0.72, t)
	else:
		_show_rescue_card()


func _show_rescue_card() -> void:
	if _sequence_done:
		return
	_sequence_done = true
	_kill_anim()
	_populate_word_cards()
	_anim_stage.visible = false
	_card_scroll.visible = true
	_board_btn.visible = true
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and DisplayServer.get_name() != "headless":
		mk.call("fade_in", _card_scroll, 0.22)


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_show_rescue_card()


func _on_board_ark_pressed() -> void:
	if _navigated:
		return
	_navigated = true
	_apply_onboarding_rewards()
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", SHELL_SCENE, {"tab": 0, "onboarding_just_completed": true}, "tide_wipe", "ocean")
