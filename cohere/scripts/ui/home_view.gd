class_name HomeView
extends Control

## Redesigned Premium Fantasy Home Screen:
## - Safe-area Top Sanctuary Bar: Cameo Mascot Portrait Medallion, Ruby Hearts Gem
##   Capsule, Sun-Gold Coin Medallion Capsule, and Brass-Pearl Settings Medallion.
## - Center Sanctuary Stage: Elemental Halo & Floating Pedestal cradling the
##   active animated HeroMascotDisplay + strictly 3 orbiting ambient glass orbs.
## - Hierarchical Bottom Command Deck: Luminous jewel-framed Primary Play CTA
##   with specular glint sweep above 3 symmetrical framed utility medallions
##   (Gallery, Adventure Map, Rank/Trophy) with integrated nameplates.

signal play_pressed
signal settings_pressed
signal gallery_pressed
signal adventure_map_pressed
signal lives_pressed
signal shop_pressed
signal daily_spin_pressed
signal profile_pressed
signal leaderboard_pressed

const HOME_CHROME_SHADER := preload("res://shaders/home_chrome_ui.gdshader")
const TEX_HEART_GEM := "res://assets/textures/ui_home/ui_heart_gem.png"
const TEX_COIN_MEDALLION := "res://assets/textures/ui_home/ui_coin_medallion.png"
const TEX_GEAR_MEDALLION := "res://assets/textures/ui_home/ui_gear_medallion.png"
const TEX_GALLERY_FRAME := "res://assets/textures/ui_home/ui_gallery_frame.png"
const TEX_MAP_SCROLL := "res://assets/textures/ui_home/ui_map_scroll.png"
const TEX_TROPHY_CHALICE := "res://assets/textures/ui_home/ui_trophy_chalice.png"
const TEX_PLAY_CHEVRON := "res://assets/textures/ui_home/ui_play_chevron.png"
const TEX_LOCK_GOLD := "res://assets/textures/ui_home/ui_lock_gold.png"
const TEX_PLUS_GEM := "res://assets/textures/ui_home/ui_plus_gem.png"

const KINGDOM_ACCENTS := {
	"ocean": {
		"kingdom_id": 0,
		"primary": Color("#22B9D6"),
		"gold": Color("#F6CF70"),
		"rim": Color("#BDF8FA"),
		"pill_top": Color(0.08, 0.28, 0.42, 0.92),
		"pill_bot": Color(0.04, 0.16, 0.28, 0.95),
		"pill_lip": Color(0.02, 0.09, 0.18, 0.96),
		"nameplate": Color(0.04, 0.14, 0.25, 0.94),
		"play_top": Color("#5AF7A8"),
		"play_mid": Color("#17C978"),
		"play_bot": Color("#0B8D5A"),
		"play_lip": Color("#055638"),
	},
	"fire": {
		"kingdom_id": 1,
		"primary": Color("#F06E2E"),
		"gold": Color("#FFD166"),
		"rim": Color("#FFE6BA"),
		"pill_top": Color(0.32, 0.12, 0.08, 0.92),
		"pill_bot": Color(0.18, 0.06, 0.05, 0.95),
		"pill_lip": Color(0.10, 0.03, 0.03, 0.96),
		"nameplate": Color(0.20, 0.07, 0.05, 0.94),
		"play_top": Color("#55F49E"),
		"play_mid": Color("#16C973"),
		"play_bot": Color("#0C8C52"),
		"play_lip": Color("#065433"),
	},
	"ice": {
		"kingdom_id": 2,
		"primary": Color("#48BCEE"),
		"gold": Color("#EAD89C"),
		"rim": Color("#E4F7FF"),
		"pill_top": Color(0.10, 0.24, 0.44, 0.92),
		"pill_bot": Color(0.05, 0.13, 0.28, 0.95),
		"pill_lip": Color(0.03, 0.07, 0.18, 0.96),
		"nameplate": Color(0.06, 0.14, 0.28, 0.94),
		"play_top": Color("#54EDAC"),
		"play_mid": Color("#14C384"),
		"play_bot": Color("#0B8662"),
		"play_lip": Color("#054F3E"),
	},
	"heaven": {
		"kingdom_id": 3,
		"primary": Color("#A284F0"),
		"gold": Color("#F8D47C"),
		"rim": Color("#FFEBF4"),
		"pill_top": Color(0.28, 0.20, 0.48, 0.92),
		"pill_bot": Color(0.16, 0.11, 0.32, 0.95),
		"pill_lip": Color(0.09, 0.06, 0.21, 0.96),
		"nameplate": Color(0.18, 0.12, 0.34, 0.94),
		"play_top": Color("#58F4A6"),
		"play_mid": Color("#17C879"),
		"play_bot": Color("#0B8A58"),
		"play_lip": Color("#065337"),
	},
}

# Top HUD controls
var _top_bar: Control
var _prof_btn: Button
var _prof_backplate: ColorRect
var _prof_portrait: TextureRect
var _prof_shine: ColorRect
var _prof_badge_panel: PanelContainer
var _prof_badge_lbl: Label
var _prof_badge_ic: TextureRect

var _hearts_btn: Button
var _hearts_lbl: Label
var _hearts_timer_lbl: Label
var _hearts_gem: TextureRect
var _hearts_plus: TextureRect

var _coins_btn: Button
var _coins_lbl: Label
var _coins_gem: TextureRect
var _coins_plus: TextureRect

var _gear_btn: Button
var _gear_backplate: ColorRect
var _gear_ic: TextureRect

# Hero Sanctuary Stage + Orbs
var _orb_layer: Control
var _hero_stage: Control
var _sanctuary_halo: ColorRect
var _mascot: MascotDisplay
var _ambient_orbs: Array[Dictionary] = []

# Bottom Command Deck
var _bottom_deck: Control
var _play_btn: Button
var _play_chevron: TextureRect
var _play_glint: ColorRect

var _gal_btn: Button
var _gal_backplate: ColorRect
var _gal_ic: TextureRect
var _gal_nameplate: PanelContainer
var _gal_pill_lbl: Label

var _map_btn: Button
var _map_backplate: ColorRect
var _map_ic: TextureRect
var _map_nameplate: PanelContainer
var _map_pill_lbl: Label

var _lb_btn: Button
var _lb_backplate: ColorRect
var _lb_ic: TextureRect
var _lb_nameplate: PanelContainer
var _lb_badge_lbl: Label
var _lb_lock_ic: TextureRect

var _pulse_time: float = 0.0
var _safe_top: float = 12.0
var _safe_bottom: float = 12.0
var _active_kingdom: String = "ocean"
var _cached_mascot_id: String = ""
var _cached_portrait_id: String = ""
var _last_layout_sig: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS
	_build_ui()
	_spawn_orbs()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.coins_changed.connect(func(_c: int) -> void: refresh())
		gm.hearts_changed.connect(func(_h: int, _m: int, _s: int) -> void: refresh())
		if gm.has_signal("state_changed"):
			gm.state_changed.connect(refresh)
	resized.connect(_apply_responsive_layout)
	call_deferred("apply_safe_area", get_viewport())
	call_deferred("refresh")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func apply_safe_area(vp: Viewport) -> void:
	var margins: Dictionary = UITheme.get_safe_margins(vp)
	_safe_top = float(margins.get("top", 12.0))
	_safe_bottom = float(margins.get("bottom", 12.0))
	_last_layout_sig = ""
	_apply_responsive_layout()


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _make_chrome_shader_mat(mode: int, kp: Dictionary, corner_norm: float = 0.30, phase: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HOME_CHROME_SHADER
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("kingdom_id", int(kp.get("kingdom_id", 0)))
	mat.set_shader_parameter("corner_norm", corner_norm)
	mat.set_shader_parameter("shimmer_phase", phase)
	mat.set_shader_parameter("primary_tint", kp.get("primary", Color("#22B9D6")))
	mat.set_shader_parameter("accent_gold", kp.get("gold", Color("#F6CF70")))
	mat.set_shader_parameter("rim_tint", kp.get("rim", Color("#BDF8FA")))
	return mat


func _build_ui() -> void:
	var init_kp: Dictionary = KINGDOM_ACCENTS["ocean"]

	# 1. Floating Glass Orbs Layer (behind hero stage)
	_orb_layer = Control.new()
	_orb_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_orb_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_orb_layer)

	# 2. Central Hero Sanctuary Stage
	_hero_stage = Control.new()
	_hero_stage.name = "HeroStage"
	_hero_stage.mouse_filter = MOUSE_FILTER_PASS
	add_child(_hero_stage)

	_sanctuary_halo = ColorRect.new()
	_sanctuary_halo.name = "HeroSanctuaryHalo"
	_sanctuary_halo.mouse_filter = MOUSE_FILTER_IGNORE
	_sanctuary_halo.material = _make_chrome_shader_mat(0, init_kp, 1.0, 0.0)
	_hero_stage.add_child(_sanctuary_halo)

	_mascot = MascotDisplay.new()
	_mascot.name = "HeroMascotDisplay"
	_hero_stage.add_child(_mascot)
	_mascot.configure("mascot_ocean_octopus", "idle", Vector2(270.0, 270.0), true)

	# 3. Top Sanctuary HUD Bar
	_top_bar = Control.new()
	_top_bar.name = "HomeTopBar"
	_top_bar.mouse_filter = MOUSE_FILTER_PASS
	add_child(_top_bar)

	# 3a. Profile Mascot Cameo Medallion
	_prof_btn = _make_bare_button("ProfileButton", "click", func() -> void: profile_pressed.emit())
	_top_bar.add_child(_prof_btn)

	_prof_backplate = ColorRect.new()
	_prof_backplate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_prof_backplate.mouse_filter = MOUSE_FILTER_IGNORE
	_prof_backplate.material = _make_chrome_shader_mat(2, init_kp, 0.94, 0.0)
	_prof_btn.add_child(_prof_backplate)

	_prof_portrait = TextureRect.new()
	_prof_portrait.name = "ProfilePortrait"
	_prof_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prof_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prof_portrait.mouse_filter = MOUSE_FILTER_IGNORE
	_prof_portrait.material = _make_chrome_shader_mat(3, init_kp, 1.0, 0.0)
	_prof_btn.add_child(_prof_portrait)

	_prof_shine = ColorRect.new()
	_prof_shine.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_prof_shine.mouse_filter = MOUSE_FILTER_IGNORE
	_prof_shine.material = _make_chrome_shader_mat(1, init_kp, 0.94, 0.15)
	_prof_btn.add_child(_prof_shine)

	_prof_badge_panel = PanelContainer.new()
	_prof_badge_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_prof_btn.add_child(_prof_badge_panel)
	var p_badge_row := HBoxContainer.new()
	p_badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p_badge_row.add_theme_constant_override("separation", 3)
	p_badge_row.mouse_filter = MOUSE_FILTER_IGNORE
	_prof_badge_panel.add_child(p_badge_row)
	_prof_badge_ic = UITheme.make_icon(TEX_LOCK_GOLD, Vector2(12, 12))
	p_badge_row.add_child(_prof_badge_ic)
	_prof_badge_lbl = UITheme.make_label("Lvl 21", 11, Color("#FFF7E4"), 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_prof_badge_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	p_badge_row.add_child(_prof_badge_lbl)

	# 3b. Ruby Heart Capsule
	_hearts_btn = _make_styled_button("HeartsPillButton", "click", func() -> void: lives_pressed.emit())
	_top_bar.add_child(_hearts_btn)
	_hearts_gem = UITheme.make_icon(TEX_HEART_GEM, Vector2(40, 40))
	_hearts_btn.add_child(_hearts_gem)
	var h_text_col := VBoxContainer.new()
	h_text_col.name = "HeartsTextCol"
	h_text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	h_text_col.add_theme_constant_override("separation", -3)
	h_text_col.mouse_filter = MOUSE_FILTER_IGNORE
	_hearts_btn.add_child(h_text_col)
	_hearts_lbl = UITheme.make_label("5", 19, Color.WHITE, 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_hearts_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.16, 0.88))
	_hearts_lbl.add_theme_constant_override("outline_size", 3)
	h_text_col.add_child(_hearts_lbl)
	_hearts_timer_lbl = UITheme.make_label("Full", 11, Color("#D6F8FF"), 1, HORIZONTAL_ALIGNMENT_CENTER, 600)
	h_text_col.add_child(_hearts_timer_lbl)
	_hearts_plus = UITheme.make_icon(TEX_PLUS_GEM, Vector2(24, 24))
	_hearts_btn.add_child(_hearts_plus)

	# 3c. Sun-Gold Coin Capsule
	_coins_btn = _make_styled_button("CoinsPillButton", "click", func() -> void: shop_pressed.emit())
	_top_bar.add_child(_coins_btn)
	_coins_gem = UITheme.make_icon(TEX_COIN_MEDALLION, Vector2(40, 40))
	_coins_btn.add_child(_coins_gem)
	_coins_lbl = UITheme.make_label("0", 19, Color("#FFF7DD"), 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_coins_lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.08, 0.02, 0.88))
	_coins_lbl.add_theme_constant_override("outline_size", 3)
	_coins_btn.add_child(_coins_lbl)
	_coins_plus = UITheme.make_icon(TEX_PLUS_GEM, Vector2(24, 24))
	_coins_btn.add_child(_coins_plus)

	# 3d. Ornate Brass-Pearl Settings Medallion
	_gear_btn = _make_bare_button("HomeSettingsButton", "click", func() -> void:
		_animate_gear_spin()
		settings_pressed.emit()
	)
	_top_bar.add_child(_gear_btn)
	_gear_backplate = ColorRect.new()
	_gear_backplate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_gear_backplate.mouse_filter = MOUSE_FILTER_IGNORE
	_gear_backplate.material = _make_chrome_shader_mat(2, init_kp, 0.96, 0.0)
	_gear_btn.add_child(_gear_backplate)
	_gear_ic = UITheme.make_icon(TEX_GEAR_MEDALLION, Vector2(42, 42))
	_gear_btn.add_child(_gear_ic)

	# 4. Bottom Command Deck
	_bottom_deck = Control.new()
	_bottom_deck.name = "HomeBottomDeck"
	_bottom_deck.mouse_filter = MOUSE_FILTER_PASS
	add_child(_bottom_deck)

	# 4a. Primary Focal Action Button: Level N Jewel CTA
	_play_btn = Button.new()
	_play_btn.name = "PlayLevelButton"
	_play_btn.text = tr("Level %d") % 1
	_play_btn.focus_mode = Control.FOCUS_ALL
	_play_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_play_btn.set_meta(&"ui_sound_override", "play_start")
	UITheme.attach_press_bounce(_play_btn)
	_play_btn.pressed.connect(func() -> void: play_pressed.emit())
	_bottom_deck.add_child(_play_btn)

	_play_chevron = UITheme.make_icon(TEX_PLAY_CHEVRON, Vector2(32, 32))
	_play_btn.add_child(_play_chevron)

	_play_glint = ColorRect.new()
	_play_glint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_play_glint.mouse_filter = MOUSE_FILTER_IGNORE
	_play_glint.material = _make_chrome_shader_mat(1, init_kp, 0.96, 0.0)
	_play_btn.add_child(_play_glint)

	# 4b. Utility Medallion 1: Gallery Frame
	_gal_btn = _make_bare_button("GalleryButton", "click", func() -> void: gallery_pressed.emit())
	_bottom_deck.add_child(_gal_btn)
	_gal_backplate = ColorRect.new()
	_gal_backplate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_gal_backplate.mouse_filter = MOUSE_FILTER_IGNORE
	_gal_backplate.material = _make_chrome_shader_mat(2, init_kp, 0.28, 0.0)
	_gal_btn.add_child(_gal_backplate)
	_gal_ic = UITheme.make_icon(TEX_GALLERY_FRAME, Vector2(54, 54))
	_gal_btn.add_child(_gal_ic)
	_gal_nameplate = _make_nameplate()
	_gal_btn.add_child(_gal_nameplate)
	_gal_pill_lbl = UITheme.make_label(tr("Gallery"), 13, Color("#FFF9ED"), 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_gal_nameplate.add_child(_gal_pill_lbl)

	# 4c. Utility Medallion 2: Adventure Map Scroll
	_map_btn = _make_bare_button("AdventureMapButton", "click", func() -> void: adventure_map_pressed.emit())
	_bottom_deck.add_child(_map_btn)
	_map_backplate = ColorRect.new()
	_map_backplate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_map_backplate.mouse_filter = MOUSE_FILTER_IGNORE
	_map_backplate.material = _make_chrome_shader_mat(2, init_kp, 0.28, 0.0)
	_map_btn.add_child(_map_backplate)
	_map_ic = UITheme.make_icon(TEX_MAP_SCROLL, Vector2(56, 56))
	_map_btn.add_child(_map_ic)
	_map_nameplate = _make_nameplate()
	_map_btn.add_child(_map_nameplate)
	_map_pill_lbl = UITheme.make_label(tr("Map"), 13, Color("#FFF9ED"), 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_map_nameplate.add_child(_map_pill_lbl)

	# 4d. Utility Medallion 3: Trophy Rank / Leaderboard
	_lb_btn = _make_bare_button("LeaderboardButton", "click", func() -> void: leaderboard_pressed.emit())
	_bottom_deck.add_child(_lb_btn)
	_lb_backplate = ColorRect.new()
	_lb_backplate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lb_backplate.mouse_filter = MOUSE_FILTER_IGNORE
	_lb_backplate.material = _make_chrome_shader_mat(2, init_kp, 0.28, 0.0)
	_lb_btn.add_child(_lb_backplate)
	_lb_ic = UITheme.make_icon(TEX_TROPHY_CHALICE, Vector2(54, 54))
	_lb_btn.add_child(_lb_ic)
	_lb_nameplate = _make_nameplate()
	_lb_btn.add_child(_lb_nameplate)
	var lb_row := HBoxContainer.new()
	lb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lb_row.add_theme_constant_override("separation", 3)
	lb_row.mouse_filter = MOUSE_FILTER_IGNORE
	_lb_nameplate.add_child(lb_row)
	_lb_lock_ic = UITheme.make_icon(TEX_LOCK_GOLD, Vector2(13, 13))
	lb_row.add_child(_lb_lock_ic)
	_lb_badge_lbl = UITheme.make_label("Lvl 21", 12, Color("#FFF5DE"), 2, HORIZONTAL_ALIGNMENT_CENTER, 700)
	_lb_badge_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	lb_row.add_child(_lb_badge_lbl)


func _make_bare_button(node_name: String, sound_key: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta(&"ui_sound_override", sound_key)
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("disabled", empty)
	UITheme.attach_press_bounce(b)
	b.pressed.connect(on_press)
	return b


func _make_styled_button(node_name: String, sound_key: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta(&"ui_sound_override", sound_key)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UITheme.attach_press_bounce(b)
	b.pressed.connect(on_press)
	return b


func _make_nameplate() -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	return pc


func _make_beveled_capsule_style(kp: Dictionary, state: String) -> StyleBoxTexture:
	var top_c: Color = kp["pill_top"]
	var mid_c: Color = kp["pill_bot"]
	var bot_c: Color = kp["pill_lip"]
	var lip_c: Color = kp["pill_lip"]
	var rim_c := Color(1.0, 1.0, 1.0, 0.34)
	var lip_h := 3.5
	if state == "hover":
		top_c = top_c.lightened(0.10)
		mid_c = mid_c.lightened(0.08)
	elif state == "pressed":
		top_c = mid_c
		mid_c = bot_c
		lip_h = 1.5
	var tex: ImageTexture = UITheme._build_capsule_texture(top_c, mid_c, bot_c, lip_c, rim_c, 76, 18.0, lip_h, 2.5, kp["gold"], 3.0)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 20.0
	sb.texture_margin_right = 20.0
	sb.texture_margin_top = 14.0
	sb.texture_margin_bottom = 16.0
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 6.0
	return sb


func _make_play_button_style(kp: Dictionary, state: String) -> StyleBoxTexture:
	var top_c: Color = kp["play_top"]
	var mid_c: Color = kp["play_mid"]
	var bot_c: Color = kp["play_bot"]
	var lip_c: Color = kp["play_lip"]
	var rim_c := Color(1.0, 1.0, 0.96, 0.50)
	var lip_h := 5.0
	if state == "hover":
		top_c = top_c.lightened(0.08)
		mid_c = mid_c.lightened(0.07)
	elif state == "pressed":
		top_c = mid_c
		mid_c = bot_c
		lip_h = 2.0
	var tex: ImageTexture = UITheme._build_capsule_texture(top_c, mid_c, bot_c, lip_c, rim_c, 84, 34.0, lip_h, 3.5, kp["gold"], 4.0)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 36.0
	sb.texture_margin_right = 36.0
	sb.texture_margin_top = 16.0
	sb.texture_margin_bottom = 20.0
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 10.0
	return sb


func _make_nameplate_style(kp: Dictionary, muted: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var bg: Color = kp["nameplate"]
	var rim: Color = kp["gold"]
	if muted:
		bg = bg.darkened(0.15)
		rim = rim.darkened(0.22)
	sb.bg_color = bg
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(11)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _spawn_orbs() -> void:
	# Strictly preserve 3 animated decorative glass orbs in _ambient_orbs
	for item in _ambient_orbs:
		var old_n := item.get("node") as Node
		if is_instance_valid(old_n):
			old_n.queue_free()
	_ambient_orbs.clear()

	var specs := [
		{"name": "DecorOrb_1", "parent": _hero_stage, "base": Vector2(214, 174), "size": 50.0, "tint": 0.14, "period": 5.4, "speed": TAU / 5.4, "amp_y": 8.0,  "amp_x": 4.0, "phase": 0.4, "clarity": 0.94},
		{"name": "DecorOrb_2", "parent": _orb_layer,  "base": Vector2(68,  218), "size": 46.0, "tint": 0.36, "period": 6.8, "speed": TAU / 6.8, "amp_y": 11.0, "amp_x": 6.0, "phase": 2.3, "clarity": 0.90},
		{"name": "DecorOrb_3", "parent": _orb_layer,  "base": Vector2(408, 304), "size": 36.0, "tint": 0.24, "period": 8.1, "speed": TAU / 8.1, "amp_y": 9.0,  "amp_x": 5.0, "phase": 4.5, "clarity": 0.88},
	]
	for sp in specs:
		var orb := UITheme.make_glass_orb(float(sp["size"]), float(sp["tint"]), float(sp["phase"]), float(sp["clarity"]))
		orb.name = str(sp["name"])
		orb.position = sp["base"]
		(sp["parent"] as Control).add_child(orb)
		var entry: Dictionary = sp.duplicate()
		entry["node"] = orb
		_ambient_orbs.append(entry)


func _animate_gear_spin() -> void:
	if not is_instance_valid(_gear_ic):
		return
	_gear_ic.pivot_offset = _gear_ic.size * 0.5
	var tw := _gear_ic.create_tween()
	tw.tween_property(_gear_ic, "rotation", _gear_ic.rotation + TAU * 0.25, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_shader_kingdom_params(mat: ShaderMaterial, kp: Dictionary) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("kingdom_id", int(kp.get("kingdom_id", 0)))
	mat.set_shader_parameter("primary_tint", kp.get("primary", Color("#22B9D6")))
	mat.set_shader_parameter("accent_gold", kp.get("gold", Color("#F6CF70")))
	mat.set_shader_parameter("rim_tint", kp.get("rim", Color("#BDF8FA")))


func apply_kingdom_theme() -> void:
	if not is_instance_valid(_top_bar):
		return
	var gm := get_node_or_null("/root/GameManager")
	var theme_id := "ocean_coral_lagoon"
	if gm != null and gm.has_method("get_selected_theme"):
		theme_id = str(gm.call("get_selected_theme"))
	var tdict := ThemeCatalog.get_theme(theme_id)
	var k := str(tdict.get("kingdom", "ocean"))
	if not KINGDOM_ACCENTS.has(k):
		k = "ocean"
	_active_kingdom = k
	var kp: Dictionary = KINGDOM_ACCENTS[k]
	var kid: int = int(kp["kingdom_id"])

	# Sync shader materials on chrome, medallion backplates, hero sanctuary & glint
	for rect_n in [_sanctuary_halo, _prof_backplate, _prof_portrait, _prof_shine, _gear_backplate, _play_glint, _gal_backplate, _map_backplate, _lb_backplate]:
		if is_instance_valid(rect_n) and rect_n.material is ShaderMaterial:
			_update_shader_kingdom_params(rect_n.material as ShaderMaterial, kp)

	# Sync top resource capsules
	for pill_btn in [_hearts_btn, _coins_btn]:
		if is_instance_valid(pill_btn):
			pill_btn.add_theme_stylebox_override("normal", _make_beveled_capsule_style(kp, "normal"))
			pill_btn.add_theme_stylebox_override("hover", _make_beveled_capsule_style(kp, "hover"))
			pill_btn.add_theme_stylebox_override("pressed", _make_beveled_capsule_style(kp, "pressed"))

	# Sync Primary CTA style & typography
	if is_instance_valid(_play_btn):
		_play_btn.add_theme_stylebox_override("normal", _make_play_button_style(kp, "normal"))
		_play_btn.add_theme_stylebox_override("hover", _make_play_button_style(kp, "hover"))
		_play_btn.add_theme_stylebox_override("pressed", _make_play_button_style(kp, "pressed"))
		_play_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_play_btn.add_theme_font_override("font", UITheme.get_rounded_font(700))
		_play_btn.add_theme_color_override("font_color", Color.WHITE)
		_play_btn.add_theme_color_override("font_hover_color", Color("#FFFDF4"))
		_play_btn.add_theme_color_override("font_pressed_color", Color("#ECFFF6"))
		_play_btn.add_theme_color_override("font_focus_color", Color.WHITE)
		_play_btn.add_theme_color_override("font_outline_color", Color(0.02, 0.20, 0.14, 0.85))
		_play_btn.add_theme_constant_override("outline_size", 4)
		_play_btn.add_theme_color_override("font_shadow_color", Color(0.01, 0.12, 0.08, 0.65))
		_play_btn.add_theme_constant_override("shadow_offset_y", 2)

	# Sync integrated nameplates on Profile & Dock Medallions
	if is_instance_valid(_prof_badge_panel):
		_prof_badge_panel.add_theme_stylebox_override("panel", _make_nameplate_style(kp, false))
	if is_instance_valid(_gal_nameplate):
		_gal_nameplate.add_theme_stylebox_override("panel", _make_nameplate_style(kp, false))
	if is_instance_valid(_map_nameplate):
		_map_nameplate.add_theme_stylebox_override("panel", _make_nameplate_style(kp, false))

	# Sync ambient glass orbs with current kingdom material
	for entry in _ambient_orbs:
		var orb := entry.get("node") as ColorRect
		if is_instance_valid(orb) and orb.material is ShaderMaterial:
			(orb.material as ShaderMaterial).set_shader_parameter("kingdom_id", kid)

	_sync_active_mascot(tdict)


func _sync_active_mascot(tdict: Dictionary) -> void:
	var mascot_id := MascotCatalog.get_mascot_id_for_theme(tdict)
	if is_instance_valid(_mascot) and mascot_id != _cached_mascot_id:
		var was_empty := _cached_mascot_id == ""
		_cached_mascot_id = mascot_id
		if was_empty:
			var sz_v: Vector2 = _mascot.custom_minimum_size if _mascot.custom_minimum_size.x > 10.0 else Vector2(270.0, 270.0)
			_mascot.configure(mascot_id, "idle", sz_v, true)
		else:
			_mascot.transition_to_mascot(mascot_id, "idle")

	if is_instance_valid(_prof_portrait) and mascot_id != _cached_portrait_id:
		_cached_portrait_id = mascot_id
		var ptex := MascotCatalog.load_portrait_texture(mascot_id)
		if ptex == null:
			ptex = _load_tex("res://assets/textures/icon_home_feature_card.png")
		_prof_portrait.texture = ptex


func refresh() -> void:
	if not is_instance_valid(_top_bar):
		return
	apply_kingdom_theme()
	var gm := get_node_or_null("/root/GameManager")
	var kp: Dictionary = KINGDOM_ACCENTS.get(_active_kingdom, KINGDOM_ACCENTS["ocean"])

	var lvl_num: int = 1
	var coins: int = 0
	var hearts: int = 5
	var max_hearts: int = 5
	var secs: int = 0
	var theme_id := "ocean_coral_lagoon"

	if gm != null:
		lvl_num = int(gm.call("get_current_level_number"))
		coins = int(gm.call("get_coins"))
		hearts = int(gm.call("get_hearts"))
		max_hearts = int(gm.call("get_max_hearts"))
		secs = int(gm.call("get_seconds_to_next_heart"))
		if gm.has_method("get_selected_theme"):
			theme_id = str(gm.call("get_selected_theme"))

	if is_instance_valid(_coins_lbl):
		_coins_lbl.text = str(coins)
	if is_instance_valid(_hearts_lbl):
		_hearts_lbl.text = str(hearts)
	if is_instance_valid(_hearts_timer_lbl):
		_hearts_timer_lbl.text = tr("Full") if hearts >= max_hearts else UITheme.format_mmss(secs)

	if is_instance_valid(_play_btn):
		_play_btn.text = tr("Level %d") % lvl_num
		_position_play_chevron()

	var unlocked_21: bool = lvl_num >= 21
	if is_instance_valid(_prof_badge_lbl):
		_prof_badge_lbl.text = tr("Hub") if unlocked_21 else tr("Lvl %d") % 21
	if is_instance_valid(_prof_badge_ic):
		_prof_badge_ic.visible = not unlocked_21

	if is_instance_valid(_gal_pill_lbl):
		_gal_pill_lbl.text = tr("Gallery")
	if is_instance_valid(_map_pill_lbl):
		_map_pill_lbl.text = tr("Map")

	if is_instance_valid(_lb_badge_lbl):
		_lb_badge_lbl.text = tr("Rank") if unlocked_21 else tr("Lvl %d") % 21
	if is_instance_valid(_lb_lock_ic):
		_lb_lock_ic.visible = not unlocked_21
	if is_instance_valid(_lb_nameplate):
		_lb_nameplate.add_theme_stylebox_override("panel", _make_nameplate_style(kp, not unlocked_21))
	if is_instance_valid(_lb_ic):
		_lb_ic.modulate = Color.WHITE if unlocked_21 else Color(0.86, 0.86, 0.94, 0.88)

	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if not is_inside_tree() or not is_instance_valid(_top_bar):
		return
	var vis: Vector2 = get_viewport_rect().size
	if vis.x < 10.0 or vis.y < 10.0:
		return
	var is_tablet := vis.x >= 680.0
	var is_narrow := vis.x < 430.0
	var sig := "%dx%d|%.1f|%.1f" % [int(vis.x), int(vis.y), _safe_top, _safe_bottom]
	if sig == _last_layout_sig:
		return
	_last_layout_sig = sig

	# --- 1. Top Sanctuary Bar ---
	var side_pad: float = clampf(vis.x * 0.034, 12.0, 28.0)
	var prof_sz: float = 92.0 if is_tablet else (68.0 if is_narrow else 78.0)
	var gear_sz: float = 68.0 if is_tablet else (52.0 if is_narrow else 60.0)
	var pill_h: float = 54.0 if is_tablet else (44.0 if is_narrow else 48.0)
	var bar_h: float = maxf(prof_sz + 8.0, pill_h + 18.0)
	var top_y: float = maxf(_safe_top + 6.0, 12.0)

	_top_bar.position = Vector2(0.0, top_y)
	_top_bar.size = Vector2(vis.x, bar_h)

	# Profile Cameo Medallion (left)
	_prof_btn.position = Vector2(side_pad, (bar_h - prof_sz) * 0.5)
	_prof_btn.size = Vector2(prof_sz, prof_sz)
	var inset_p: float = prof_sz * 0.13
	_prof_portrait.position = Vector2(inset_p, inset_p)
	_prof_portrait.size = Vector2(prof_sz - inset_p * 2.0, prof_sz - inset_p * 2.0)
	var pb_w: float = clampf(prof_sz * 0.86, 54.0, 82.0)
	_prof_badge_panel.position = Vector2((prof_sz - pb_w) * 0.5, prof_sz - 17.0)
	_prof_badge_panel.size = Vector2(pb_w, 20.0)

	# Settings Medallion (right)
	_gear_btn.position = Vector2(vis.x - side_pad - gear_sz, (bar_h - gear_sz) * 0.5)
	_gear_btn.size = Vector2(gear_sz, gear_sz)
	var g_ic_sz: float = gear_sz * 0.72
	_gear_ic.position = Vector2((gear_sz - g_ic_sz) * 0.5, (gear_sz - g_ic_sz) * 0.5)
	_gear_ic.size = Vector2(g_ic_sz, g_ic_sz)

	# Center Hearts & Coins Capsules cleanly in the exact gap between Profile & Settings
	var center_left: float = side_pad + prof_sz + 8.0
	var center_right: float = vis.x - side_pad - gear_sz - 8.0
	var gap_r: float = 14.0 if is_tablet else (6.0 if is_narrow else 10.0)
	var avail_r: float = maxf(center_right - center_left - gap_r, 176.0)
	var pill_w: float = clampf(avail_r * 0.48, 86.0, 162.0 if is_tablet else 132.0)
	if pill_w * 2.0 + gap_r > avail_r + 1.0:
		pill_w = floorf((avail_r - gap_r) * 0.5)
	var row_w: float = pill_w * 2.0 + gap_r
	var row_x: float = center_left + (center_right - center_left - row_w) * 0.5
	var pill_y: float = (bar_h - pill_h) * 0.5

	_layout_resource_capsule(_hearts_btn, _hearts_gem, _hearts_plus, Vector2(row_x, pill_y), Vector2(pill_w, pill_h), is_narrow)
	_layout_resource_capsule(_coins_btn, _coins_gem, _coins_plus, Vector2(row_x + pill_w + gap_r, pill_y), Vector2(pill_w, pill_h), is_narrow)
	var h_col := _hearts_btn.get_node_or_null("HeartsTextCol") as Control
	if h_col != null:
		var gem_r: float = _hearts_gem.position.x + _hearts_gem.size.x - 2.0
		var plus_l: float = _hearts_plus.position.x + 1.0
		h_col.position = Vector2(gem_r, 0.0)
		h_col.size = Vector2(maxf(plus_l - gem_r, 34.0), pill_h)
	var c_gem_r: float = _coins_gem.position.x + _coins_gem.size.x - 2.0
	var c_plus_l: float = _coins_plus.position.x + 1.0
	_coins_lbl.position = Vector2(c_gem_r, 0.0)
	_coins_lbl.size = Vector2(maxf(c_plus_l - c_gem_r, 34.0), pill_h)
	_coins_lbl.add_theme_font_size_override("font_size", 18 if is_tablet else (14 if is_narrow else 17))
	_hearts_lbl.add_theme_font_size_override("font_size", 18 if is_tablet else (14 if is_narrow else 17))
	_hearts_timer_lbl.add_theme_font_size_override("font_size", 12 if is_tablet else (10 if is_narrow else 11))

	# --- 2. Bottom Command Deck ---
	var play_w: float = clampf(vis.x * (0.42 if is_tablet else 0.58), 222.0, 326.0)
	var play_h: float = 84.0 if is_tablet else (68.0 if is_narrow else 74.0)
	var tile_w: float = clampf((vis.x - side_pad * 2.0 - 36.0) / 3.2, 86.0, 134.0 if is_tablet else 114.0)
	var tile_h: float = 104.0 if is_tablet else (82.0 if is_narrow else 92.0)
	var tile_gap: float = clampf(vis.x * 0.036, 12.0, 28.0)
	var tier_gap: float = 20.0 if is_tablet else (16.0 if is_narrow else 18.0)
	var deck_h: float = play_h + tier_gap + tile_h
	var deck_top: float = vis.y - maxf(_safe_bottom + 14.0, 20.0) - deck_h

	_bottom_deck.position = Vector2(0.0, deck_top)
	_bottom_deck.size = Vector2(vis.x, deck_h)

	# Focal Play Jewel CTA
	_play_btn.custom_minimum_size = Vector2(play_w, play_h)
	_play_btn.position = Vector2((vis.x - play_w) * 0.5, 0.0)
	_play_btn.size = Vector2(play_w, play_h)
	_position_play_chevron()
	var actual_play_h: float = maxf(play_h, _play_btn.get_combined_minimum_size().y)
	if actual_play_h > play_h:
		play_h = actual_play_h
		_play_btn.size = Vector2(play_w, play_h)
		deck_h = play_h + tier_gap + tile_h
		deck_top = vis.y - maxf(_safe_bottom + 14.0, 20.0) - deck_h
		_bottom_deck.position = Vector2(0.0, deck_top)
		_bottom_deck.size = Vector2(vis.x, deck_h)
		_position_play_chevron()

	# 3-Medallion Symmetrical Utility Bar
	var dock_row_w: float = tile_w * 3.0 + tile_gap * 2.0
	var dock_x: float = (vis.x - dock_row_w) * 0.5
	var tile_y: float = play_h + tier_gap
	_layout_utility_medallion(_gal_btn, _gal_ic, _gal_nameplate, Vector2(dock_x, tile_y), Vector2(tile_w, tile_h), is_narrow)
	_layout_utility_medallion(_map_btn, _map_ic, _map_nameplate, Vector2(dock_x + tile_w + tile_gap, tile_y), Vector2(tile_w, tile_h), is_narrow)
	_layout_utility_medallion(_lb_btn, _lb_ic, _lb_nameplate, Vector2(dock_x + (tile_w + tile_gap) * 2.0, tile_y), Vector2(tile_w, tile_h), is_narrow)

	# --- 3. Hero Sanctuary Stage ---
	var corridor_top: float = top_y + bar_h + 12.0
	var corridor_bot: float = deck_top - 14.0
	var corridor_h: float = maxf(corridor_bot - corridor_top, 160.0)
	var hero_px: float = clampf(minf(corridor_h * 0.72, vis.x * 0.56), 196.0, 326.0 if is_tablet else 284.0)
	var hero_center_y: float = (corridor_top + corridor_bot) * 0.5
	var hero_origin := Vector2((vis.x - hero_px) * 0.5, hero_center_y - hero_px * 0.5)

	_hero_stage.position = hero_origin
	_hero_stage.size = Vector2(hero_px, hero_px)

	var halo_sz: float = hero_px * 1.24
	_sanctuary_halo.position = Vector2((hero_px - halo_sz) * 0.5, (hero_px - halo_sz) * 0.48)
	_sanctuary_halo.size = Vector2(halo_sz, halo_sz)

	_mascot.position = Vector2.ZERO
	_mascot.custom_minimum_size = Vector2(hero_px, hero_px)
	_mascot.size = Vector2(hero_px, hero_px)

	# Re-anchor the 3 ambient glass orbs cleanly around hero corridor (never overlapping UI)
	if _ambient_orbs.size() >= 3:
		_ambient_orbs[0]["base"] = Vector2(hero_px * 0.80, hero_px * 0.14)
		_ambient_orbs[1]["base"] = Vector2(maxf(side_pad + 12.0, hero_origin.x - 54.0), hero_center_y - hero_px * 0.28)
		_ambient_orbs[2]["base"] = Vector2(minf(vis.x - side_pad - 50.0, hero_origin.x + hero_px + 10.0), hero_center_y + hero_px * 0.22)


func _position_play_chevron() -> void:
	if not is_instance_valid(_play_btn) or not is_instance_valid(_play_chevron):
		return
	var vis_w: float = get_viewport_rect().size.x if is_inside_tree() else 540.0
	var is_tablet := vis_w >= 680.0
	var is_narrow := vis_w < 430.0
	var play_w: float = maxf(_play_btn.size.x, 222.0)
	var play_h: float = maxf(_play_btn.size.y, 66.0)
	var chev_sz: float = 32.0 if is_tablet else (24.0 if is_narrow else 28.0)
	var chosen_fs: int = UITheme.fit_button_font_size(_play_btn, play_w - 86.0, 26 if is_tablet else (21 if is_narrow else 24), 15)
	var txt_w: float = UITheme.get_rounded_font(700).get_string_size(_play_btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, chosen_fs).x
	var chev_x: float = maxf((play_w - txt_w) * 0.5 - chev_sz - 12.0, 22.0)
	_play_chevron.position = Vector2(chev_x, (play_h - chev_sz) * 0.5 - 2.0)
	_play_chevron.size = Vector2(chev_sz, chev_sz)


func _layout_resource_capsule(btn: Button, gem: TextureRect, plus: TextureRect, pos: Vector2, sz: Vector2, is_narrow: bool) -> void:
	btn.position = pos
	btn.size = sz
	var g_sz: float = sz.y * (0.78 if is_narrow else 0.84)
	gem.position = Vector2(6.0, (sz.y - g_sz) * 0.5)
	gem.size = Vector2(g_sz, g_sz)
	var p_sz: float = sz.y * 0.48
	plus.position = Vector2(sz.x - p_sz - 6.0, (sz.y - p_sz) * 0.5)
	plus.size = Vector2(p_sz, p_sz)


func _layout_utility_medallion(btn: Button, ic: TextureRect, plate: PanelContainer, pos: Vector2, sz: Vector2, is_narrow: bool) -> void:
	btn.position = pos
	btn.size = sz
	var ic_sz: float = minf(sz.x * 0.62, sz.y * 0.64)
	ic.position = Vector2((sz.x - ic_sz) * 0.5, 8.0 if is_narrow else 9.0)
	ic.size = Vector2(ic_sz, ic_sz)
	var plate_h: float = 22.0 if is_narrow else 24.0
	var plate_w: float = sz.x - 10.0
	plate.position = Vector2(5.0, sz.y - plate_h - 3.0)
	plate.size = Vector2(plate_w, plate_h)


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	for entry in _ambient_orbs:
		var orb := entry.get("node") as Control
		if not is_instance_valid(orb):
			continue
		var phase: float = float(entry["phase"])
		var speed: float = float(entry["speed"])
		var t := _pulse_time * speed + phase
		var base: Vector2 = entry["base"]
		var off := Vector2(sin(t * 0.72) * float(entry["amp_x"]), cos(t) * float(entry["amp_y"]))
		orb.position = base + off
		if orb.material is ShaderMaterial:
			(orb.material as ShaderMaterial).set_shader_parameter("wobble_phase", t)
	# Subtle gentle breath on the Play button to draw the eye without distracting
	if is_instance_valid(_play_btn) and _play_btn.scale != Vector2.ZERO:
		if not _play_btn.button_pressed and not _play_btn.is_hovered():
			var breath := 1.0 + sin(_pulse_time * 2.1) * 0.012
			_play_btn.pivot_offset = _play_btn.size * 0.5
			_play_btn.scale = Vector2(breath, breath)
