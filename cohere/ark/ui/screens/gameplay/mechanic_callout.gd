class_name MechanicCallout
extends PanelContainer

## Phase 6 small anchored non-blocking mechanic callout (spec §5.6 & §8).
## Replaces legacy full-screen mechanic popups without blocking bubble drags.

signal closed

const MECHANIC_COPY := {
	"chain_lock": {
		"title": "Chain Lock",
		"body": "Chained bubbles open after other groups are done.",
		"icon": "res://assets/textures/ui_home/ui_lock_gold.png",
	},
	"rescue_intro": {
		"title": "Animal Rescue",
		"body": "Complete full groups to break the bubble and free the baby animal.",
		"icon": "res://assets/textures/ui_home/ui_heart_ruby.png",
	},
	"capsule_intro": {
		"title": "Mystery Capsule",
		"body": "Complete groups to open the capsule and release hidden words.",
		"icon": "res://assets/textures/capsules/capsule_ocean_shell.png",
	},
	"frozen": {
		"title": "Frozen",
		"body": "Frozen bubbles can't move. Merge nearby to crack the ice.",
		"icon": "res://assets/textures/ui_hud/ui_elem_ice.png",
	},
	"locked": {
		"title": "Locked",
		"body": "Locked bubbles open as groups are completed.",
		"icon": "res://assets/textures/ui_home/ui_lock_gold.png",
	},
	"hidden": {
		"title": "Hidden Words",
		"body": "'???' bubbles reveal their word as you progress.",
		"icon": "res://assets/textures/ui_hud/ui_booster_hint.png",
	},
	"scrambled": {
		"title": "Scrambled Letters",
		"body": "Scrambled letters settle once you start their group.",
		"icon": "res://assets/textures/ui_hud/ui_booster_shuffle.png",
	},
	"subcategories": {
		"title": "Subcategory",
		"body": "Some groups become a new word — keep merging!",
		"icon": "res://assets/textures/ui_hud/ui_booster_link.png",
	},
}

var _realm: String = "ocean"
var _icon: TextureRect
var _title_lbl: Label
var _body_lbl: Label
var _close_btn: ArkButton
var _built: bool = false
var _acc_connected: bool = false


func _ready() -> void:
	name = "MechanicCallout"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()
	_connect_acc()
	_apply_style()


func _exit_tree() -> void:
	if _acc_connected:
		var acc := ArkTheme.get_service(self, "AccessibilityService")
		if acc != null and acc.changed.is_connected(_apply_style):
			acc.changed.disconnect(_apply_style)
		_acc_connected = false


func _connect_acc() -> void:
	if _acc_connected:
		return
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	if acc != null:
		acc.changed.connect(_apply_style)
		_acc_connected = true


func _build_ui() -> void:
	if _built:
		return
	_built = true
	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", ArkTokens.SPACE_SM)
	add_child(hbox)

	_icon = TextureRect.new()
	_icon.name = "CalloutIcon"
	_icon.custom_minimum_size = Vector2(32, 32)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_icon)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_theme_constant_override("separation", 2)
	hbox.add_child(text_col)

	_title_lbl = Label.new()
	_title_lbl.name = "CalloutTitle"
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.name = "CalloutBody"
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_body_lbl)

	_close_btn = ArkButton.new()
	_close_btn.name = "CalloutCloseButton"
	_close_btn.variant = "icon"
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(44, 44)
	_close_btn.pressed.connect(func() -> void:
		hide_callout()
		closed.emit()
	)
	hbox.add_child(_close_btn)


func show_mechanic(kind: String, next_realm: String = "ocean") -> void:
	_build_ui()
	_realm = next_realm
	var spec: Dictionary = MECHANIC_COPY.get(kind, {})
	if spec.is_empty():
		hide_callout()
		return
	var title_txt := tr(str(spec.get("title", "")))
	var body_txt := tr(str(spec.get("body", "")))
	var icon_p := str(spec.get("icon", ""))
	if kind == "capsule_intro" and VoyageProgressService.CAPSULE_ART.has(_realm):
		icon_p = str(VoyageProgressService.CAPSULE_ART[_realm])
	show_custom(title_txt, body_txt, icon_p, _realm, true)


func show_custom(title_txt: String, body_txt: String, icon_path: String = "", next_realm: String = "ocean", show_close: bool = false) -> void:
	_build_ui()
	_realm = next_realm
	_title_lbl.text = title_txt
	_title_lbl.visible = title_txt != ""
	_body_lbl.text = body_txt
	_body_lbl.visible = body_txt != ""
	if icon_path != "" and ResourceLoader.exists(icon_path):
		_icon.texture = load(icon_path) as Texture2D
		_icon.visible = true
	else:
		_icon.visible = false
	_close_btn.visible = show_close
	visible = true
	_apply_style()
	var mk := ArkTheme.get_service(self, "MotionKit")
	if mk != null and DisplayServer.get_name() != "headless":
		mk.call("fade_in", self, 0.18)


func hide_callout() -> void:
	visible = false


func _apply_style() -> void:
	if not _built:
		return
	var rt := ArkTokens.get_realm_tokens(_realm)
	add_theme_stylebox_override("panel", ArkTheme._make_box(Color(rt["surface"], 0.94), rt["edge"], ArkTokens.RADIUS_MD, 2, 12, 8, 8))
	_close_btn.set_realm(_realm)
	var acc := ArkTheme.get_service(self, "AccessibilityService")
	var disp_f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_f: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var t_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION + 1)) if acc != null else (ArkTokens.FONT_CAPTION + 1)
	var b_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_CAPTION)) if acc != null else ArkTokens.FONT_CAPTION
	_title_lbl.add_theme_font_override("font", disp_f)
	_title_lbl.add_theme_font_size_override("font_size", t_sz)
	_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	_body_lbl.add_theme_font_override("font", body_f)
	_body_lbl.add_theme_font_size_override("font_size", b_sz)
	_body_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
