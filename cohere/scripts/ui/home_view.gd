class_name HomeView
extends Control

## Ocean Kingdom Main Menu:
## - Top bar: Explorer Pearl Cameo Card, Coral Heart+Timer Pill, Seashell Coin Pill, Pearl Settings Gear
## - Center hero stage: Large luminous ocean pearl dome cradling animated Baby Octopus mascot
##                      (calm breathing, gentle underwater buoyancy, interactive happy reaction)
##                      plus 3 smoothly floating decorative glass water-pearls
## - Bottom deck: Coral Gallery Frame | Pearl-Gold-Framed Emerald Play Level | Ocean Chalice Rank

signal play_pressed
signal settings_pressed
signal gallery_pressed
signal adventure_map_pressed
signal lives_pressed
signal shop_pressed
signal daily_spin_pressed
signal profile_pressed
signal leaderboard_pressed

var _top_margin: MarginContainer
var _bottom_margin: MarginContainer
var _top_bar: HBoxContainer
var _action_row: HBoxContainer

var _prof_btn: Button
var _prof_badge_lbl: Label
var _hearts_btn: Button
var _hearts_lbl: Label
var _hearts_timer_lbl: Label
var _coins_btn: Button
var _coins_lbl: Label
var _gear_btn: Button
var _play_btn: Button
var _gal_btn: Button
var _gal_pill_lbl: Label
var _map_btn: Button
var _map_pill: PanelContainer
var _map_pill_lbl: Label
var _lb_btn: Button
var _lb_badge_lbl: Label
var _lb_lock_ic: TextureRect

var _card_box: PanelContainer
var _prof_pill: PanelContainer
var _h_pill: PanelContainer
var _c_pill: PanelContainer
var _gal_pill: PanelContainer
var _lb_pill: PanelContainer

var _hero_stage: Control
var _big_bubble: ColorRect
var _mascot: MascotDisplay
var _orb_layer: Control
var _ambient_orbs: Array[Dictionary] = []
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
		_gm.connect("settings_changed", Callable(self, "_on_economy_updated"))
	resized.connect(_apply_responsive_layout)
	refresh()
	call_deferred("_apply_responsive_layout")


func refresh() -> void:
	apply_kingdom_theme()
	if _gm == null:
		_gm = get_node_or_null("/root/GameManager")
	if _gm == null:
		return
	var coins: int = _gm.call("get_coins")
	var hearts: int = _gm.call("get_hearts")
	var max_h: int = _gm.call("get_max_hearts")
	var secs: int = _gm.call("get_seconds_to_next_heart")
	var lvl_num: int = _gm.call("get_current_level_number")
	var unlocked_social: bool = lvl_num >= 21

	_coins_lbl.text = str(coins)
	_hearts_lbl.text = str(hearts)
	_hearts_timer_lbl.text = tr("Full") if hearts >= max_h else UITheme.format_mmss(secs)
	_play_btn.text = tr("Level %d") % lvl_num
	if _prof_badge_lbl != null:
		_prof_badge_lbl.text = tr("Hub") if unlocked_social else (tr("Lvl %d") % 21)
	if _gal_pill_lbl != null:
		_gal_pill_lbl.text = tr("Gallery")
	if _map_pill_lbl != null:
		_map_pill_lbl.text = tr("Map")
	if _lb_badge_lbl != null:
		_lb_badge_lbl.text = tr("Rank") if unlocked_social else (tr("Lvl %d") % 21)
	if _lb_lock_ic != null:
		_lb_lock_ic.visible = not unlocked_social


func apply_kingdom_theme() -> void:
	var kp: Dictionary = UITheme.get_kingdom_colors()
	var k_idx: int = int(ThemeCatalog.get_kingdom_meta(UITheme.active_kingdom).get("index", 0))
	if _card_box != null:
		_card_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["tray_bg"], kp["frame_accent"], 16, 2, 4))
	for pill in [_prof_pill, _h_pill, _c_pill, _gal_pill, _map_pill]:
		if pill != null:
			pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["light_bg"], kp["pill_border"], 13, 2, 4))
	for lbl in [_prof_badge_lbl, _hearts_timer_lbl, _coins_lbl, _gal_pill_lbl, _map_pill_lbl]:
		if lbl != null:
			lbl.add_theme_color_override("font_color", kp["light_text"])
	if _lb_pill != null:
		_lb_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(kp["pill_bg"], kp["pill_border"], 12, 1, 4))
	if _lb_lock_ic != null:
		_lb_lock_ic.modulate = kp["frame_accent"]
	if _lb_badge_lbl != null:
		_lb_badge_lbl.add_theme_color_override("font_color", kp["body_offwhite"])
	if _gear_btn != null:
		UITheme.style_button(_gear_btn, "light_circle", 23, 14)
	if _play_btn != null:
		UITheme.style_button(_play_btn, "framed_green", 34, 27)
	if _big_bubble != null and _big_bubble.material is ShaderMaterial:
		(_big_bubble.material as ShaderMaterial).set_shader_parameter("kingdom_id", k_idx)
	if _mascot != null:
		var sel_tid: String = str(_gm.call("get_selected_theme")) if _gm != null else ThemeCatalog.DEFAULT_THEME_ID
		var mascot_id: String = ThemeCatalog.get_mascot_id_for_theme(sel_tid)
		_mascot.transition_to_mascot(mascot_id, "idle")
	for item in _ambient_orbs:
		var orb: ColorRect = item["node"] as ColorRect
		if orb != null and orb.material is ShaderMaterial:
			(orb.material as ShaderMaterial).set_shader_parameter("kingdom_id", k_idx)


func _on_economy_updated(_arg: Variant = null) -> void:
	refresh()


func _on_hearts_updated(_h: int, _m: int, _s: int) -> void:
	refresh()


func _make_transparent_hit_button(node_name: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("disabled", empty)
	var focus_st := StyleBoxFlat.new()
	focus_st.draw_center = false
	focus_st.border_color = Color(1, 1, 1, 0.45)
	focus_st.set_border_width_all(2)
	focus_st.set_corner_radius_all(18)
	b.add_theme_stylebox_override("focus", focus_st)
	UITheme.attach_press_bounce(b)
	return b


func _build_ui() -> void:
	_orb_layer = Control.new()
	_orb_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_orb_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_orb_layer)
	_spawn_orbs()

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_vbox)

	# 1. Top Status Bar
	_top_margin = MarginContainer.new()
	_top_margin.add_theme_constant_override("margin_left", 12)
	_top_margin.add_theme_constant_override("margin_right", 12)
	_top_margin.add_theme_constant_override("margin_top", 14)
	root_vbox.add_child(_top_margin)

	_top_bar = HBoxContainer.new()
	_top_bar.add_theme_constant_override("separation", 6)
	_top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_margin.add_child(_top_bar)

	# 1a. Top-Left Feature Card + Badge
	_prof_btn = _make_transparent_hit_button("ProfileButton", Vector2(68, 72))
	_prof_btn.tooltip_text = "Explorer Hub & Daily Spin"
	_prof_btn.pressed.connect(func() -> void: profile_pressed.emit())
	_top_bar.add_child(_prof_btn)

	var card_box := PanelContainer.new()
	_card_box = card_box
	card_box.position = Vector2(4, 0)
	card_box.size = Vector2(60, 58)
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#063752"), UITheme.COL_PEARL_GOLD, 16, 2, 4))
	_prof_btn.add_child(card_box)
	var card_art := UITheme.make_icon("res://assets/textures/icon_home_feature_card.png", Vector2(56, 54))
	card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card_box.add_child(card_art)

	var prof_pill := PanelContainer.new()
	_prof_pill = prof_pill
	prof_pill.position = Vector2(0, 48)
	prof_pill.size = Vector2(68, 22)
	prof_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_AQUA_GLASS, 11, 1, 3))
	_prof_btn.add_child(prof_pill)
	var pp_row := HBoxContainer.new()
	pp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pp_row.add_theme_constant_override("separation", 3)
	pp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_pill.add_child(pp_row)
	var pp_lock := UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(11, 11))
	pp_lock.modulate = UITheme.COL_INDIGO_TEXT
	pp_row.add_child(pp_lock)
	_prof_badge_lbl = UITheme.make_label("Lvl 21", 11, UITheme.COL_INDIGO_TEXT, 0)
	pp_row.add_child(_prof_badge_lbl)

	var left_sp := Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(left_sp)

	# 1b. Hearts Counter + Overlapping Lavender Timer Pill + Green +
	_hearts_btn = _make_transparent_hit_button("HeartsPillButton", Vector2(108, 48))
	_hearts_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hearts_btn.pressed.connect(func() -> void: lives_pressed.emit())
	_top_bar.add_child(_hearts_btn)

	var h_pill := PanelContainer.new()
	_h_pill = h_pill
	h_pill.position = Vector2(22, 9)
	h_pill.size = Vector2(84, 30)
	h_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_AQUA_GLASS, 15, 2, 4))
	_hearts_btn.add_child(h_pill)
	var hp_pad := MarginContainer.new()
	hp_pad.add_theme_constant_override("margin_left", 22)
	hp_pad.add_theme_constant_override("margin_right", 6)
	hp_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_pill.add_child(hp_pad)
	_hearts_timer_lbl = UITheme.make_label("Full", 14, UITheme.COL_INDIGO_TEXT, 0)
	hp_pad.add_child(_hearts_timer_lbl)

	var heart_ic := UITheme.make_icon("res://assets/textures/icon_heart.png", Vector2(44, 44))
	heart_ic.position = Vector2(0, 2)
	heart_ic.size = Vector2(44, 44)
	_hearts_btn.add_child(heart_ic)
	_hearts_lbl = UITheme.make_label("5", 19, Color.WHITE, 3)
	_hearts_lbl.position = Vector2(0, 1)
	_hearts_lbl.size = Vector2(44, 42)
	_hearts_btn.add_child(_hearts_lbl)
	var h_plus := UITheme.make_icon("res://assets/textures/icon_plus_green.png", Vector2(20, 20))
	h_plus.position = Vector2(28, 28)
	h_plus.size = Vector2(20, 20)
	_hearts_btn.add_child(h_plus)

	# 1c. Coin Wallet Counter + Overlapping Lavender Pill + Green +
	_coins_btn = _make_transparent_hit_button("CoinsPillButton", Vector2(114, 48))
	_coins_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_coins_btn.pressed.connect(func() -> void: shop_pressed.emit())
	_top_bar.add_child(_coins_btn)

	var c_pill := PanelContainer.new()
	_c_pill = c_pill
	c_pill.position = Vector2(22, 9)
	c_pill.size = Vector2(90, 30)
	c_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_AQUA_GLASS, 15, 2, 4))
	_coins_btn.add_child(c_pill)
	var cp_pad := MarginContainer.new()
	cp_pad.add_theme_constant_override("margin_left", 22)
	cp_pad.add_theme_constant_override("margin_right", 8)
	cp_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_pill.add_child(cp_pad)
	_coins_lbl = UITheme.make_label("1500", 14, UITheme.COL_INDIGO_TEXT, 0)
	cp_pad.add_child(_coins_lbl)

	var coin_ic := UITheme.make_icon("res://assets/textures/icon_coin.png", Vector2(44, 44))
	coin_ic.position = Vector2(0, 2)
	coin_ic.size = Vector2(44, 44)
	_coins_btn.add_child(coin_ic)
	var c_plus := UITheme.make_icon("res://assets/textures/icon_plus_green.png", Vector2(20, 20))
	c_plus.position = Vector2(28, 28)
	c_plus.size = Vector2(20, 20)
	_coins_btn.add_child(c_plus)

	var right_sp := Control.new()
	right_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(right_sp)

	# 1d. Top-Right Circular Settings Gear Button
	_gear_btn = UITheme.make_button("", "light_circle", Vector2(46, 46), 14, 23)
	_gear_btn.name = "HomeSettingsButton"
	_gear_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gear_btn.pressed.connect(func() -> void: settings_pressed.emit())
	_top_bar.add_child(_gear_btn)
	var gear_center := CenterContainer.new()
	gear_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_btn.add_child(gear_center)
	gear_center.add_child(UITheme.make_icon("res://assets/textures/icon_gear.png", Vector2(26, 26)))

	# 2. Central Hero Stage (Luminous Ocean Water Pearl + Animated Baby Octopus Mascot)
	var hero_center := CenterContainer.new()
	hero_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(hero_center)

	_hero_stage = Control.new()
	_hero_stage.custom_minimum_size = Vector2(310, 360)
	_hero_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_center.add_child(_hero_stage)

	_big_bubble = UITheme.make_glass_orb(248.0, 0.0, 0.4, 1.0)
	_big_bubble.position = Vector2(31, 96)
	_hero_stage.add_child(_big_bubble)

	_mascot = MascotDisplay.new()
	_mascot.name = "HeroMascotDisplay"
	_mascot.position = Vector2(56, 118)
	_hero_stage.add_child(_mascot)
	var init_tid: String = str(_gm.call("get_selected_theme")) if _gm != null else ThemeCatalog.DEFAULT_THEME_ID
	_mascot.configure(ThemeCatalog.get_mascot_id_for_theme(init_tid), "idle", Vector2(198, 198), true)

	# Bubble 1: Foreground lower-left overlapping rim glass bubble (64px)
	var fg_orb := UITheme.make_glass_orb(64.0, 0.25, 0.45)
	fg_orb.name = "DecorOrb_1"
	fg_orb.position = Vector2(44, 278)
	fg_orb.pivot_offset = fg_orb.size * 0.5
	_hero_stage.add_child(fg_orb)
	_ambient_orbs.append({
		"node": fg_orb,
		"local_base": Vector2(44, 278),
		"phase": 0.45,
		"period": 3.2,
		"amp_y": 10.0,
		"amp_x": 4.0,
		"scale_amp": 0.022,
		"scale_period": 3.9,
		"is_hero_child": true,
	})

	# 3. Bottom Action Deck: Gallery | Level N | Leaderboard
	_bottom_margin = MarginContainer.new()
	_bottom_margin.add_theme_constant_override("margin_left", 14)
	_bottom_margin.add_theme_constant_override("margin_right", 14)
	_bottom_margin.add_theme_constant_override("margin_bottom", 26)
	root_vbox.add_child(_bottom_margin)

	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", 12)
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_margin.add_child(_action_row)

	# Gallery Icon + Pill
	_gal_btn = _make_transparent_hit_button("GalleryButton", Vector2(72, 82))
	_gal_btn.pressed.connect(func() -> void: gallery_pressed.emit())
	_action_row.add_child(_gal_btn)
	var gal_ic := UITheme.make_icon("res://assets/textures/icon_gallery.png", Vector2(52, 52))
	gal_ic.position = Vector2(10, 2)
	gal_ic.size = Vector2(52, 52)
	_gal_btn.add_child(gal_ic)
	var gal_pill := PanelContainer.new()
	_gal_pill = gal_pill
	gal_pill.position = Vector2(2, 54)
	gal_pill.size = Vector2(68, 24)
	gal_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gal_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_AQUA_GLASS, 12, 1, 4))
	_gal_btn.add_child(gal_pill)
	_gal_pill_lbl = UITheme.make_label(tr("Gallery"), 11, UITheme.COL_INDIGO_TEXT, 0)
	gal_pill.add_child(_gal_pill_lbl)

	# Adventure Map Icon + Pill
	_map_btn = _make_transparent_hit_button("AdventureMapButton", Vector2(72, 82))
	_map_btn.tooltip_text = "Explore Elemental Kingdoms & 2,350-Level Adventure Map"
	_map_btn.pressed.connect(func() -> void: adventure_map_pressed.emit())
	_action_row.add_child(_map_btn)
	var map_ic_path := "res://assets/textures/map/icon_adventure_map.png" if ResourceLoader.exists("res://assets/textures/map/icon_adventure_map.png") else "res://assets/textures/icon_compass.png"
	var map_ic := UITheme.make_icon(map_ic_path, Vector2(52, 52))
	map_ic.position = Vector2(10, 2)
	map_ic.size = Vector2(52, 52)
	_map_btn.add_child(map_ic)
	var map_pill := PanelContainer.new()
	_map_pill = map_pill
	map_pill.position = Vector2(2, 54)
	map_pill.size = Vector2(68, 24)
	map_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PEARL_WHITE, UITheme.COL_AQUA_GLASS, 12, 1, 4))
	_map_btn.add_child(map_pill)
	_map_pill_lbl = UITheme.make_label(tr("Map"), 11, UITheme.COL_INDIGO_TEXT, 0)
	map_pill.add_child(_map_pill_lbl)

	# Center Primary Play Level Button (~48% screen width)
	var play_holder := CenterContainer.new()
	play_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_row.add_child(play_holder)

	_play_btn = UITheme.make_button("Level 1", "framed_green", Vector2(216, 68), 27, 34)
	_play_btn.name = "PlayLevelButton"
	_play_btn.set_meta(&"ui_sound_override", "play_start")
	_play_btn.pressed.connect(func() -> void: play_pressed.emit())
	play_holder.add_child(_play_btn)

	# Leaderboard Trophy Icon + Pill
	_lb_btn = _make_transparent_hit_button("LeaderboardButton", Vector2(82, 84))
	_lb_btn.pressed.connect(func() -> void: leaderboard_pressed.emit())
	_action_row.add_child(_lb_btn)
	var lb_ic := UITheme.make_icon("res://assets/textures/icon_trophy.png", Vector2(58, 58))
	lb_ic.position = Vector2(12, 0)
	lb_ic.size = Vector2(58, 58)
	_lb_btn.add_child(lb_ic)
	var lb_pill := PanelContainer.new()
	_lb_pill = lb_pill
	lb_pill.position = Vector2(2, 56)
	lb_pill.size = Vector2(78, 24)
	lb_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#086680"), UITheme.COL_AQUA_GLASS, 12, 1, 4))
	_lb_btn.add_child(lb_pill)
	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 3)
	lb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb_pill.add_child(lb_row)
	_lb_lock_ic = UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(11, 11))
	_lb_lock_ic.modulate = UITheme.COL_PEARL_GOLD
	lb_row.add_child(_lb_lock_ic)
	_lb_badge_lbl = UITheme.make_label("Lvl 21", 12, UITheme.COL_PEARL_WHITE, 1)
	lb_row.add_child(_lb_badge_lbl)


func _spawn_orbs() -> void:
	var specs := [
		{
			"name": "DecorOrb_2",
			"a": Vector2(0.24, 0.35),
			"s": 44.0,
			"p": 2.35,
			"tint": 0.30,
			"period": 4.1,
			"amp_y": 15.0,
			"amp_x": 6.5,
			"scale_amp": 0.028,
			"scale_period": 4.7,
		},
		{
			"name": "DecorOrb_3",
			"a": Vector2(0.79, 0.42),
			"s": 34.0,
			"p": 4.65,
			"tint": 0.15,
			"period": 2.8,
			"amp_y": 8.5,
			"amp_x": 4.5,
			"scale_amp": 0.025,
			"scale_period": 3.4,
		},
	]
	for sp in specs:
		var orb: ColorRect = UITheme.make_glass_orb(float(sp["s"]), float(sp["tint"]), float(sp["p"]))
		orb.name = str(sp["name"])
		orb.pivot_offset = orb.size * 0.5
		_orb_layer.add_child(orb)
		_ambient_orbs.append({
			"node": orb,
			"anchor": sp["a"],
			"phase": float(sp["p"]),
			"period": float(sp["period"]),
			"amp_y": float(sp["amp_y"]),
			"amp_x": float(sp["amp_x"]),
			"scale_amp": float(sp["scale_amp"]),
			"scale_period": float(sp["scale_period"]),
			"is_hero_child": false,
		})


func _apply_responsive_layout() -> void:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(540.0, 960.0)
	var compact: bool = vis.x < 420.0
	if _top_margin != null:
		_top_margin.add_theme_constant_override("margin_left", 6 if compact else 12)
		_top_margin.add_theme_constant_override("margin_right", 6 if compact else 12)
	if _bottom_margin != null:
		_bottom_margin.add_theme_constant_override("margin_left", 8 if compact else 14)
		_bottom_margin.add_theme_constant_override("margin_right", 8 if compact else 14)
	if _top_bar != null:
		_top_bar.add_theme_constant_override("separation", 3 if compact else 8)
	if _action_row != null:
		_action_row.add_theme_constant_override("separation", 6 if compact else 12)
	if _prof_btn != null:
		_prof_btn.custom_minimum_size = Vector2(58, 68) if compact else Vector2(68, 72)
	if _hearts_btn != null:
		_hearts_btn.custom_minimum_size = Vector2(98, 46) if compact else Vector2(108, 48)
	if _coins_btn != null:
		_coins_btn.custom_minimum_size = Vector2(102, 46) if compact else Vector2(114, 48)
	if _gear_btn != null:
		_gear_btn.custom_minimum_size = Vector2(40, 40) if compact else Vector2(46, 46)
	if _hero_stage != null:
		var hero_h: float = clampf(vis.y * 0.38, 220.0, 360.0)
		_hero_stage.custom_minimum_size = Vector2(260.0 if compact else 310.0, hero_h)
		var sc: float = clampf(hero_h / 360.0, 0.72, 1.0)
		_hero_stage.pivot_offset = _hero_stage.custom_minimum_size * 0.5
		_hero_stage.scale = Vector2(sc, sc)
	if _gal_btn != null:
		_gal_btn.custom_minimum_size = Vector2(62, 78) if compact else Vector2(72, 82)
	if _map_btn != null:
		_map_btn.custom_minimum_size = Vector2(62, 78) if compact else Vector2(72, 82)
	if _lb_btn != null:
		_lb_btn.custom_minimum_size = Vector2(62, 78) if compact else Vector2(72, 82)
	if _play_btn != null:
		var w_play := clampf(vis.x * 0.40, 146.0, 260.0)
		_play_btn.custom_minimum_size = Vector2(w_play, clampf(vis.y * 0.072, 56.0, 74.0))


func apply_safe_area(vp: Viewport) -> void:
	var m := UITheme.get_safe_margins(vp)
	_top_margin.add_theme_constant_override("margin_top", int(m["top"]) + 6)
	_bottom_margin.add_theme_constant_override("margin_bottom", int(m["bottom"]) + 18)
	_apply_responsive_layout()


func _process(delta: float) -> void:
	if not visible:
		return
	_bob_time += delta
	if _big_bubble != null:
		_big_bubble.position.y = 96.0 + sin(_bob_time * 1.45) * 5.0
	var vis := get_viewport_rect().size
	var ui_s: float = clampf(minf(vis.x / 540.0, vis.y / 960.0), 0.78, 1.45)
	for item in _ambient_orbs:
		var orb: Control = item["node"]
		var ph0: float = float(item["phase"])
		var period: float = maxf(float(item.get("period", 3.2)), 0.5)
		var amp_x: float = float(item.get("amp_x", 5.0)) * ui_s
		var amp_y: float = float(item.get("amp_y", 10.0)) * ui_s
		var omega: float = TAU / period
		var ang_y: float = ph0 + _bob_time * omega
		var ang_x: float = ph0 * 0.73 + _bob_time * (omega * 0.87)
		var dx: float = cos(ang_x) * amp_x
		var dy: float = sin(ang_y) * amp_y
		var sc_amp: float = float(item.get("scale_amp", 0.02))
		var sc_omega: float = TAU / maxf(float(item.get("scale_period", period * 1.18)), 0.5)
		var sc := 1.0 + sin(ph0 * 1.37 + _bob_time * sc_omega) * sc_amp
		orb.pivot_offset = orb.size * 0.5
		orb.scale = Vector2(sc, sc)
		if bool(item.get("is_hero_child", false)):
			var base: Vector2 = item["local_base"]
			orb.position = Vector2(base.x + dx, base.y + dy)
		else:
			var a: Vector2 = item["anchor"]
			orb.position = Vector2(a.x * vis.x - orb.size.x * 0.5 + dx, a.y * vis.y - orb.size.y * 0.5 + dy)
