class_name HomeView
extends Control

## Home / Main Hub screen matching reference cosmic layout:
## Top status bar (Profile, Hearts + timer, Coins, Settings), floating mascot,
## Daily Spin prompt, and Bottom deck (Gallery, Level N Play button, Leaderboard).

signal play_pressed
signal settings_pressed
signal gallery_pressed
signal lives_pressed
signal shop_pressed
signal daily_spin_pressed
signal profile_pressed
signal leaderboard_pressed

var _top_margin: MarginContainer
var _bottom_margin: MarginContainer
var _hearts_lbl: Label
var _hearts_timer_lbl: Label
var _coins_lbl: Label
var _play_btn: Button
var _spin_btn: Button
var _mascot: TextureRect
var _progress_sub_lbl: Label
var _ambient_orbs: Array[Dictionary] = []
var _orb_layer: Control
var _bob_time := 0.0
var _gm: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_gm = get_node_or_null("/root/GameManager")
	if _gm != null:
		_gm.connect("coins_changed", Callable(self, "_on_economy_updated"))
		_gm.connect("hearts_changed", Callable(self, "_on_hearts_updated"))
		_gm.connect("progression_changed", Callable(self, "_on_economy_updated"))
		_gm.connect("theme_changed", Callable(self, "_on_economy_updated"))
	refresh()


func refresh() -> void:
	if _gm == null:
		_gm = get_node_or_null("/root/GameManager")
	if _gm == null:
		return
	var coins: int = _gm.call("get_coins")
	var hearts: int = _gm.call("get_hearts")
	var max_h: int = _gm.call("get_max_hearts")
	var secs: int = _gm.call("get_seconds_to_next_heart")
	var lvl_num: int = _gm.call("get_current_level_number")
	var done: int = _gm.call("get_completed_count")
	var spin_ready: bool = _gm.call("is_daily_spin_ready")

	_coins_lbl.text = str(coins)
	_hearts_lbl.text = str(hearts)
	_hearts_timer_lbl.text = "Full" if hearts >= max_h else UITheme.format_mmss(secs)
	_play_btn.text = "Level %d" % lvl_num
	_spin_btn.text = "Daily Spin  NEW!" if spin_ready else "Daily Spin"
	_spin_btn.modulate = Color.WHITE if spin_ready else Color(0.82, 0.85, 0.96, 0.85)
	var next_t: Dictionary = ThemeCatalog.next_unlock_target(done)
	if next_t.is_empty():
		_progress_sub_lbl.text = "All %d cosmic themes unlocked!" % ThemeCatalog.all_themes().size()
	else:
		var req: int = int(next_t["unlock_levels"])
		_progress_sub_lbl.text = "Next Theme (%s): %d/%d" % [str(next_t["name"]), mini(done, req), req]


func _on_economy_updated(_arg: Variant = null) -> void:
	refresh()


func _on_hearts_updated(_h: int, _m: int, _s: int) -> void:
	refresh()


func _build_ui() -> void:
	_orb_layer = Control.new()
	_orb_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_orb_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_orb_layer)
	_spawn_orbs()

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_vbox)

	# Top Bar
	_top_margin = MarginContainer.new()
	_top_margin.add_theme_constant_override("margin_left", 8)
	_top_margin.add_theme_constant_override("margin_right", 8)
	_top_margin.add_theme_constant_override("margin_top", 12)
	root_vbox.add_child(_top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_margin.add_child(top_bar)

	# Profile button
	var prof_btn := UITheme.make_button("", "pill", Vector2(40, 42), 14, 21)
	prof_btn.name = "ProfileButton"
	prof_btn.tooltip_text = "Player Profile"
	prof_btn.pressed.connect(func() -> void: profile_pressed.emit())
	top_bar.add_child(prof_btn)
	var prof_center := CenterContainer.new()
	prof_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_btn.add_child(prof_center)
	var prof_icon := UITheme.make_icon("res://assets/textures/mascot_home.png", Vector2(26, 26))
	prof_center.add_child(prof_icon)

	# Hearts Pill
	var hearts_btn := Button.new()
	hearts_btn.name = "HeartsPillButton"
	hearts_btn.custom_minimum_size = Vector2(96, 42)
	hearts_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(hearts_btn, "pill", 21, 14)
	hearts_btn.pressed.connect(func() -> void: lives_pressed.emit())
	top_bar.add_child(hearts_btn)

	var h_row := HBoxContainer.new()
	h_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h_row.alignment = BoxContainer.ALIGNMENT_CENTER
	h_row.add_theme_constant_override("separation", 4)
	h_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts_btn.add_child(h_row)
	h_row.add_child(UITheme.make_icon("res://assets/textures/icon_heart.png", Vector2(20, 20)))
	_hearts_lbl = UITheme.make_label("5", 15, Color.WHITE, 2)
	h_row.add_child(_hearts_lbl)
	_hearts_timer_lbl = UITheme.make_label("Full", 12, UITheme.COL_LAVENDER, 1)
	h_row.add_child(_hearts_timer_lbl)
	var h_plus := UITheme.make_label("+", 16, Color("#49EB77"), 2)
	h_row.add_child(h_plus)

	# Coins Pill
	var coins_btn := Button.new()
	coins_btn.name = "CoinsPillButton"
	coins_btn.custom_minimum_size = Vector2(96, 42)
	coins_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(coins_btn, "pill", 21, 14)
	coins_btn.pressed.connect(func() -> void: shop_pressed.emit())
	top_bar.add_child(coins_btn)

	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 4)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins_btn.add_child(c_row)
	c_row.add_child(UITheme.make_icon("res://assets/textures/icon_coin.png", Vector2(20, 20)))
	_coins_lbl = UITheme.make_label("1500", 14, Color.WHITE, 2)
	c_row.add_child(_coins_lbl)
	var c_plus := UITheme.make_label("+", 16, Color("#49EB77"), 2)
	c_row.add_child(c_plus)

	# Settings Gear
	var gear_btn := UITheme.make_button("", "light_circle", Vector2(42, 42), 14, 21)
	gear_btn.name = "HomeSettingsButton"
	gear_btn.pressed.connect(func() -> void: settings_pressed.emit())
	top_bar.add_child(gear_btn)
	var gear_center := CenterContainer.new()
	gear_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_btn.add_child(gear_center)
	gear_center.add_child(UITheme.make_icon("res://assets/textures/icon_gear.png", Vector2(24, 24)))

	# Compact Daily Spin bar neatly tucked below top bar
	var spin_sub := MarginContainer.new()
	spin_sub.add_theme_constant_override("margin_left", 14)
	spin_sub.add_theme_constant_override("margin_right", 14)
	spin_sub.add_theme_constant_override("margin_top", 6)
	root_vbox.add_child(spin_sub)
	var spin_row := HBoxContainer.new()
	spin_row.alignment = BoxContainer.ALIGNMENT_END
	spin_sub.add_child(spin_row)
	_spin_btn = UITheme.make_button("Daily Spin", "gold", Vector2(138, 34), 13, 17)
	_spin_btn.name = "DailySpinButton"
	_spin_btn.pressed.connect(func() -> void: daily_spin_pressed.emit())
	spin_row.add_child(_spin_btn)

	# Middle Hero Section
	var hero_center := CenterContainer.new()
	hero_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(hero_center)

	var hero_col := VBoxContainer.new()
	hero_col.add_theme_constant_override("separation", 10)
	hero_col.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_center.add_child(hero_col)

	var mascot_stage := CenterContainer.new()
	mascot_stage.custom_minimum_size = Vector2(256, 256)
	hero_col.add_child(mascot_stage)

	var ring_panel := Panel.new()
	ring_panel.custom_minimum_size = Vector2(220, 220)
	ring_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.28, 0.45, 0.85, 0.12), Color(0.68, 0.84, 1.0, 0.32), 110, 3))
	mascot_stage.add_child(ring_panel)

	_mascot = UITheme.make_icon("res://assets/textures/mascot_home.png", Vector2(228, 228))
	mascot_stage.add_child(_mascot)

	_progress_sub_lbl = UITheme.make_label("Next Theme (Cloudy Blue): 0/10", 14, UITheme.COL_MUTED, 2)
	hero_col.add_child(_progress_sub_lbl)

	# Bottom Controls (matching Gallery | Play Frame | Rank symmetry)
	_bottom_margin = MarginContainer.new()
	_bottom_margin.add_theme_constant_override("margin_left", 12)
	_bottom_margin.add_theme_constant_override("margin_right", 12)
	_bottom_margin.add_theme_constant_override("margin_bottom", 22)
	root_vbox.add_child(_bottom_margin)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_margin.add_child(action_row)

	# Gallery tile
	var gal_btn := UITheme.make_button("", "violet", Vector2(72, 70), 12, 22)
	gal_btn.name = "GalleryButton"
	gal_btn.pressed.connect(func() -> void: gallery_pressed.emit())
	action_row.add_child(gal_btn)
	var gal_col := VBoxContainer.new()
	gal_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gal_col.alignment = BoxContainer.ALIGNMENT_CENTER
	gal_col.add_theme_constant_override("separation", 2)
	gal_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gal_btn.add_child(gal_col)
	var gal_ic_wrap := CenterContainer.new()
	gal_ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gal_ic_wrap.add_child(UITheme.make_icon("res://assets/textures/icon_gallery.png", Vector2(28, 28)))
	gal_col.add_child(gal_ic_wrap)
	gal_col.add_child(UITheme.make_label("Gallery", 12, Color.WHITE, 2))

	# Primary Play Level N button framed by reference lavender-white bevel
	var play_frame := PanelContainer.new()
	play_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#D8D0FF"), Color("#7B6AE0"), 28, 2, 8))
	action_row.add_child(play_frame)
	var pf_pad := MarginContainer.new()
	pf_pad.add_theme_constant_override("margin_left", 4)
	pf_pad.add_theme_constant_override("margin_right", 4)
	pf_pad.add_theme_constant_override("margin_top", 4)
	pf_pad.add_theme_constant_override("margin_bottom", 4)
	play_frame.add_child(pf_pad)

	_play_btn = UITheme.make_button("Level 1", "green", Vector2(150, 62), 26, 24)
	_play_btn.name = "PlayLevelButton"
	_play_btn.set_meta(&"ui_sound_override", "play_start")
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(func() -> void: play_pressed.emit())
	pf_pad.add_child(_play_btn)

	# Leaderboard / Trophy tile
	var lb_btn := UITheme.make_button("", "violet", Vector2(72, 70), 12, 22)
	lb_btn.name = "LeaderboardButton"
	lb_btn.pressed.connect(func() -> void: leaderboard_pressed.emit())
	action_row.add_child(lb_btn)
	var lb_col := VBoxContainer.new()
	lb_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb_col.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_col.add_theme_constant_override("separation", 2)
	lb_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb_btn.add_child(lb_col)
	var lb_ic_wrap := CenterContainer.new()
	lb_ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb_ic_wrap.add_child(UITheme.make_icon("res://assets/textures/icon_trophy.png", Vector2(26, 26)))
	lb_col.add_child(lb_ic_wrap)
	lb_col.add_child(UITheme.make_label("Rank", 11, Color.WHITE, 2))


func _spawn_orbs() -> void:
	var specs := [
		{"a": Vector2(0.16, 0.34), "s": 54.0, "p": 0.3},
		{"a": Vector2(0.84, 0.38), "s": 44.0, "p": 1.6},
		{"a": Vector2(0.22, 0.62), "s": 68.0, "p": 2.8},
		{"a": Vector2(0.80, 0.60), "s": 52.0, "p": 4.1},
	]
	for sp in specs:
		var orb := Panel.new()
		var sz := float(sp["s"])
		orb.custom_minimum_size = Vector2(sz, sz)
		orb.size = Vector2(sz, sz)
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.35, 0.60, 0.92, 0.12), Color(0.75, 0.90, 1.0, 0.30), int(sz * 0.5), 2))
		_orb_layer.add_child(orb)
		_ambient_orbs.append({"node": orb, "anchor": sp["a"], "phase": float(sp["p"])})


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 4)
	_bottom_margin.add_theme_constant_override("margin_bottom", int(m["bottom"]) + 14)


func _process(delta: float) -> void:
	if not visible:
		return
	_bob_time += delta
	if _mascot != null:
		_mascot.position.y = sin(_bob_time * 2.4) * 7.0
	var vis := get_viewport_rect().size
	for item in _ambient_orbs:
		var orb: Control = item["node"]
		var a: Vector2 = item["anchor"]
		var ph: float = float(item["phase"]) + _bob_time * 0.9
		orb.position = Vector2(a.x * vis.x - orb.size.x * 0.5 + sin(ph) * 9.0, a.y * vis.y - orb.size.y * 0.5 + cos(ph * 0.7) * 11.0)
