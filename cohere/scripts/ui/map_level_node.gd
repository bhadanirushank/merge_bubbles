class_name MapLevelNode
extends Control

## Pooled interactive Adventure Trail level node representing one global level (1..2350).
## Zero allocations on bind(); dynamically reflects completion, current pulse, lock,
## Chain Lock indicator, Animal Rescue theme-matched mascot preview, and Final Milestone crest.

signal level_selected(level_index: int)

var level_index: int = -1
var level_num: int = 1
var is_unlocked: bool = false
var is_completed: bool = false
var is_current: bool = false
var is_finale: bool = false

var _btn: Button
var _ring_panel: PanelContainer
var _num_lbl: Label
var _pulse_ring: Panel
var _status_badge: PanelContainer
var _status_icon: TextureRect
var _chain_badge: PanelContainer
var _chain_lbl: Label
var _rescue_badge: PanelContainer
var _rescue_portrait: TextureRect
var _rescue_check: TextureRect
var _pulse_time: float = 0.0
var _last_rescue_mid: String = ""


func _ready() -> void:
	custom_minimum_size = Vector2(92, 92)
	size = Vector2(92, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _build_ui() -> void:
	_pulse_ring = Panel.new()
	_pulse_ring.name = "CurrentPulseRing"
	_pulse_ring.visible = false
	_pulse_ring.position = Vector2(4, 4)
	_pulse_ring.size = Vector2(84, 84)
	_pulse_ring.pivot_offset = Vector2(42, 42)
	_pulse_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_sb := StyleBoxFlat.new()
	p_sb.draw_center = false
	p_sb.border_color = Color("#FFE066")
	p_sb.set_border_width_all(4)
	p_sb.set_corner_radius_all(42)
	_pulse_ring.add_theme_stylebox_override("panel", p_sb)
	add_child(_pulse_ring)

	_ring_panel = PanelContainer.new()
	_ring_panel.name = "NodeCircle"
	_ring_panel.position = Vector2(12, 12)
	_ring_panel.size = Vector2(68, 68)
	_ring_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring_panel)

	_num_lbl = UITheme.make_label("1", 20, Color.WHITE, 2)
	_num_lbl.name = "LevelNumberLabel"
	_ring_panel.add_child(_num_lbl)

	# Hit button covers the main circular medallion cleanly (passes drags up when trail scrolls)
	_btn = Button.new()
	_btn.name = "HitButton"
	_btn.flat = true
	_btn.position = Vector2(10, 10)
	_btn.size = Vector2(72, 72)
	_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		_btn.add_theme_stylebox_override(s, empty)
	_btn.pressed.connect(func() -> void:
		if level_index >= 0:
			level_selected.emit(level_index)
	)
	add_child(_btn)

	# Bottom-center completion/lock indicator badge
	_status_badge = PanelContainer.new()
	_status_badge.name = "StatusBadge"
	_status_badge.position = Vector2(33, 66)
	_status_badge.size = Vector2(26, 24)
	_status_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_badge)
	var s_cc := CenterContainer.new()
	s_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_badge.add_child(s_cc)
	_status_icon = UITheme.make_icon("res://assets/textures/icon_check.png", Vector2(15, 15))
	s_cc.add_child(_status_icon)

	# Upper-left Chain Lock challenge indicator
	_chain_badge = PanelContainer.new()
	_chain_badge.name = "ChainBadge"
	_chain_badge.visible = false
	_chain_badge.position = Vector2(2, 4)
	_chain_badge.size = Vector2(30, 24)
	_chain_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chain_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#2D213B"), Color("#F5B85B"), 10, 2, 2))
	add_child(_chain_badge)
	_chain_lbl = UITheme.make_label("⛓", 11, Color("#FFE299"), 1)
	_chain_badge.add_child(_chain_lbl)

	# Upper-right Animal Rescue indicator showing theme-matched mascot portrait
	_rescue_badge = PanelContainer.new()
	_rescue_badge.name = "RescueBadge"
	_rescue_badge.visible = false
	_rescue_badge.position = Vector2(58, 0)
	_rescue_badge.size = Vector2(32, 32)
	_rescue_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rescue_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0D3B54"), Color("#6BE8FF"), 16, 2, 3))
	add_child(_rescue_badge)
	var r_wrap := Control.new()
	r_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_wrap.custom_minimum_size = Vector2(24, 24)
	_rescue_badge.add_child(r_wrap)
	_rescue_portrait = TextureRect.new()
	_rescue_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rescue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rescue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rescue_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_wrap.add_child(_rescue_portrait)
	_rescue_check = UITheme.make_icon("res://assets/textures/icon_check.png", Vector2(14, 14))
	_rescue_check.position = Vector2(14, 14)
	_rescue_check.visible = false
	r_wrap.add_child(_rescue_check)


func bind_level(meta: Dictionary, terr: Dictionary, unlocked: bool, completed: bool, current: bool, rescue_mascot_id: String) -> void:
	level_num = int(meta.get("level_num", 1))
	level_index = level_num - 1
	is_unlocked = unlocked
	is_completed = completed
	is_current = current
	is_finale = (level_num == MapCatalog.TOTAL_CAMPAIGN_LEVELS)

	_num_lbl.text = str(level_num)
	_num_lbl.add_theme_font_size_override("font_size", 15 if level_num >= 1000 else (17 if level_num >= 100 else 20))

	var glow_col: Color = terr.get("glow", Color("#42D9D0"))
	var mid_col: Color = terr.get("mid", Color("#074E6B"))
	var bg_col: Color
	var border_col: Color
	var bwidth := 3

	if current:
		bg_col = Color("#1B8D68")
		border_col = Color("#FFE066")
		bwidth = 4
		_num_lbl.add_theme_color_override("font_color", Color.WHITE)
	elif completed:
		bg_col = mid_col.lightened(0.14)
		border_col = glow_col.lightened(0.22)
		bwidth = 3
		_num_lbl.add_theme_color_override("font_color", Color("#F3FFF9"))
	elif unlocked:
		bg_col = mid_col
		border_col = glow_col
		_num_lbl.add_theme_color_override("font_color", Color.WHITE)
	else:
		bg_col = Color(0.14, 0.17, 0.24, 0.88)
		border_col = Color(0.36, 0.42, 0.54, 0.85)
		bwidth = 2
		_num_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 0.90))

	if is_finale:
		border_col = Color("#FFD75A") if unlocked else Color("#9C8244")
		bwidth = 4

	_ring_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 34, bwidth, 5))
	_pulse_ring.visible = current or is_finale

	# Status badge
	if completed:
		_status_badge.visible = true
		_status_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#19B86B"), Color("#A6FFD2"), 12, 2, 2))
		_status_icon.texture = ResourceLoader.load("res://assets/textures/icon_check.png") as Texture2D
		_status_icon.modulate = Color.WHITE
	elif not unlocked:
		_status_badge.visible = true
		_status_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1E2433"), Color("#6C7B99"), 12, 1, 2))
		_status_icon.texture = ResourceLoader.load("res://assets/textures/icon_lock.png") as Texture2D
		_status_icon.modulate = Color("#D2DCF0")
	else:
		_status_badge.visible = false

	# Chain Lock challenge badge
	var has_chain := bool(meta.get("has_chain_lock", false))
	_chain_badge.visible = has_chain
	if has_chain:
		var kd := str(terr.get("kingdom", "ocean"))
		var ch_bg := Color("#3D1E14") if kd == "fire" else (Color("#163956") if kd == "ice" else (Color("#3C2F5E") if kd == "heaven" else Color("#0A394E")))
		_chain_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(ch_bg, glow_col, 10, 2, 2))
		var cc: int = maxi(int(meta.get("chain_count", 1)), 1)
		_chain_lbl.text = "C%d" % cc if cc > 1 else "C"

	# Animal Rescue challenge badge matching active theme mascot
	var has_rescue := bool(meta.get("has_rescue", false))
	_rescue_badge.visible = has_rescue
	if has_rescue:
		if rescue_mascot_id != _last_rescue_mid:
			_last_rescue_mid = rescue_mascot_id
			var ptex := MascotCatalog.load_portrait_texture(rescue_mascot_id)
			if ptex != null:
				_rescue_portrait.texture = ptex
		_rescue_check.visible = completed
		_rescue_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color("#124D3A") if completed else Color("#0E3650"),
			Color("#7BFFB5") if completed else glow_col,
			16, 2, 3
		))


func _process(delta: float) -> void:
	if not visible or not _pulse_ring.visible:
		return
	_pulse_time += delta
	var s := 1.0 + sin(_pulse_time * 3.4) * 0.085
	_pulse_ring.scale = Vector2(s, s)
	_pulse_ring.modulate.a = 0.65 + sin(_pulse_time * 3.4) * 0.30
