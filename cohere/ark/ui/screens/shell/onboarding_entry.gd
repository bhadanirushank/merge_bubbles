extends Control

## Phase 3 onboarding entry screen shown after splash -> loader on fresh saves.
## Phase 4 expands this entry point into the 4-beat storm & Level 1 rescue flow.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"

var _backdrop: ArkRealmBackdrop
var _safe_area: ArkSafeAreaContainer
var _title_lbl: Label
var _body_lbl: Label
var _mascot: MascotDisplay
var _play_btn: ArkButton
var _ark_btn: ArkButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	if _backdrop != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	add_child(_backdrop)
	_backdrop.set_realm("ocean")

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.extra_padding = ArkTokens.SPACE_LG
	add_child(_safe_area)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", ArkTokens.SPACE_LG)
	_safe_area.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.text = tr("A storm scattered the little ones.")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	var card := ArkPanel.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(card)

	var card_col := VBoxContainer.new()
	card_col.add_theme_constant_override("separation", ArkTokens.SPACE_MD)
	card.add_child(card_col)

	var m_wrap := CenterContainer.new()
	m_wrap.custom_minimum_size = Vector2(180, 180)
	card_col.add_child(m_wrap)

	_mascot = MascotDisplay.new()
	_mascot.configure(MascotCatalog.DEFAULT_MASCOT_ID, "idle", Vector2(170, 170), false)
	m_wrap.add_child(_mascot)

	_body_lbl = Label.new()
	_body_lbl.text = tr("Group words that belong together to free Pip and bring baby animals aboard your Ark.")
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_col.add_child(_body_lbl)

	_play_btn = ArkButton.new()
	_play_btn.name = "BeginVoyageButton"
	_play_btn.variant = "primary"
	_play_btn.text = tr("Set Sail · Level 1")
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(_on_begin_level_1)
	vbox.add_child(_play_btn)

	_ark_btn = ArkButton.new()
	_ark_btn.name = "EnterArkButton"
	_ark_btn.variant = "secondary"
	_ark_btn.text = tr("Open Ark")
	_ark_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ark_btn.pressed.connect(_on_enter_ark)
	vbox.add_child(_ark_btn)

	_apply_style()


func _apply_style() -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_font: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_font: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var title_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY
	_title_lbl.add_theme_font_override("font", disp_font)
	_title_lbl.add_theme_font_size_override("font_size", title_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_body_lbl.add_theme_font_override("font", body_font)
	_body_lbl.add_theme_font_size_override("font_size", body_sz)
	_body_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)


func _mark_onboarding_started() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		var st_var: Variant = gm.get("state")
		if st_var is Dictionary:
			(st_var as Dictionary)["onboarding_done"] = true
			gm.call("flush_save")


func _on_begin_level_1() -> void:
	_mark_onboarding_started()
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", SHELL_SCENE, {"tab": 0, "auto_launch_level": 0}, "tide_wipe", "ocean")


func _on_enter_ark() -> void:
	_mark_onboarding_started()
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", SHELL_SCENE, {"tab": 0}, "tide_wipe", "ocean")


func on_enter(_params: Dictionary) -> void:
	_apply_style()
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _mascot != null:
		mk.call("bob_loop", _mascot, 6.0, 2.5, "ocean")


func on_exit() -> void:
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _mascot != null:
		mk.call("kill_node_tweens", _mascot)


func on_resume() -> void:
	pass
