class_name MapLevelNode
extends Control

## Pooled interactive Adventure Trail 3D stepping-stone level platform (Levels 1..2350).
## Displays dedicated 3D isometric pedestal art where available (Ocean Kingdom prototype)
## and multi-layered beveled elemental stone pedestals elsewhere, keeping crisp dynamic
## typography, zero-allocation pooling, Chain Lock, Animal Rescue bubble, and landmark states.

signal level_selected(level_index: int)

const NODE_SIZE := Vector2(108, 96)
const STAR_GOLD_TEX := preload("res://assets/textures/icon_star_gold.png")
const STAR_EMPTY_TEX := preload("res://assets/textures/icon_star_empty.png")

var level_index: int = -1
var level_num: int = 1
var is_unlocked: bool = false
var is_completed: bool = false
var is_current: bool = false
var is_finale: bool = false
var is_landmark: bool = false

var _btn: Button
var _floor_shadow: Panel
var _pulse_ring: Panel
var _pedestal_tex: TextureRect
var _ring_panel: PanelContainer
var _current_arrow: PanelContainer
var _num_lbl: Label
var _status_badge: PanelContainer
var _status_icon: TextureRect
var _chain_badge: PanelContainer
var _chain_lbl: Label
var _rescue_badge: PanelContainer
var _rescue_portrait: TextureRect
var _rescue_check: TextureRect
var _capsule_badge: PanelContainer
var _capsule_icon: TextureRect
var _capsule_lbl: Label
var _star_holder: Control
var _star_icons: Array[TextureRect] = []
var _last_stars: int = 0
var _pulse_time: float = 0.0
var _last_rescue_mid: String = ""


func _ready() -> void:
	custom_minimum_size = NODE_SIZE
	size = NODE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _build_ui() -> void:
	# Soft grounded contact shadow beneath every 3D pedestal
	_floor_shadow = Panel.new()
	_floor_shadow.name = "PedestalShadow"
	_floor_shadow.position = Vector2(12, 26)
	_floor_shadow.size = Vector2(84, 58)
	_floor_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.01, 0.04, 0.08, 0.44)
	sh_sb.set_corner_radius_all(36)
	sh_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	sh_sb.shadow_size = 6
	sh_sb.shadow_offset = Vector2(0, 4)
	_floor_shadow.add_theme_stylebox_override("panel", sh_sb)
	add_child(_floor_shadow)

	# Isometric glowing aurora ellipse hugging current / landmark platforms
	_pulse_ring = Panel.new()
	_pulse_ring.name = "CurrentPulseRing"
	_pulse_ring.visible = false
	_pulse_ring.position = Vector2(2, 14)
	_pulse_ring.size = Vector2(104, 72)
	_pulse_ring.pivot_offset = Vector2(52, 36)
	_pulse_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_sb := StyleBoxFlat.new()
	p_sb.draw_center = false
	p_sb.border_color = Color("#FFE47A", 0.92)
	p_sb.set_border_width_all(4)
	p_sb.set_corner_radius_all(46)
	p_sb.shadow_color = Color("#FFE066", 0.45)
	p_sb.shadow_size = 8
	_pulse_ring.add_theme_stylebox_override("panel", p_sb)
	add_child(_pulse_ring)

	# Dedicated 3D isometric pedestal sprite (Ocean completed / current / locked / landmark)
	_pedestal_tex = TextureRect.new()
	_pedestal_tex.name = "PedestalArt"
	_pedestal_tex.position = Vector2(2, 2)
	_pedestal_tex.size = Vector2(104, 90)
	_pedestal_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pedestal_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pedestal_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pedestal_tex.visible = false
	add_child(_pedestal_tex)

	# Fallback beveled 3D-extruded stone medallion for kingdoms awaiting dedicated pedestal PNGs
	_ring_panel = PanelContainer.new()
	_ring_panel.name = "NodeCircle"
	_ring_panel.position = Vector2(13, 16)
	_ring_panel.size = Vector2(82, 64)
	_ring_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring_panel)

	# Dynamic crisp level numeral floating centered on pedestal surface
	_num_lbl = UITheme.make_label("1", 19, Color.WHITE, 2)
	_num_lbl.name = "LevelNumberLabel"
	_num_lbl.position = Vector2(18, 22)
	_num_lbl.size = Vector2(72, 42)
	_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.22, 0.96))
	_num_lbl.add_theme_constant_override("outline_size", 5)
	_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_num_lbl)

	# Interactive hit target spanning full platform footprint
	_btn = Button.new()
	_btn.name = "HitButton"
	_btn.flat = true
	_btn.position = Vector2(8, 8)
	_btn.size = Vector2(92, 80)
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

	# Floating golden "NOW" beacon chevron above Current node
	_current_arrow = PanelContainer.new()
	_current_arrow.name = "CurrentBeacon"
	_current_arrow.visible = false
	_current_arrow.position = Vector2(38, -14)
	_current_arrow.size = Vector2(32, 20)
	_current_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_current_arrow.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#19B86B"), Color("#FFE066"), 10, 2, 3))
	var arr_lbl := UITheme.make_label("▼", 11, Color("#FFF8D4"), 1)
	_current_arrow.add_child(arr_lbl)
	add_child(_current_arrow)

	# Bottom-front integrated status gem (check or lock) nestled on stone front rim
	_status_badge = PanelContainer.new()
	_status_badge.name = "StatusBadge"
	_status_badge.position = Vector2(41, 66)
	_status_badge.size = Vector2(26, 22)
	_status_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_badge)
	var s_cc := CenterContainer.new()
	s_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_badge.add_child(s_cc)
	_status_icon = UITheme.make_icon("res://assets/textures/icon_check.png", Vector2(14, 14))
	s_cc.add_child(_status_icon)

	# Upper-left Chain Lock challenge emblem (crisp padlock icon + chain count, zero tofu glyphs)
	_chain_badge = PanelContainer.new()
	_chain_badge.name = "ChainBadge"
	_chain_badge.visible = false
	_chain_badge.position = Vector2(2, 6)
	_chain_badge.size = Vector2(36, 22)
	_chain_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chain_badge)
	var ch_hb := HBoxContainer.new()
	ch_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_hb.add_theme_constant_override("separation", 2)
	ch_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chain_badge.add_child(ch_hb)
	var ch_ic := UITheme.make_icon("res://assets/textures/icon_lock.png", Vector2(11, 11))
	ch_ic.modulate = Color("#FFD470")
	ch_hb.add_child(ch_ic)
	_chain_lbl = UITheme.make_label("2", 11, Color("#FFE299"), 1)
	ch_hb.add_child(_chain_lbl)

	# Upper-right Animal Rescue transparent glass bubble miniature
	_rescue_badge = PanelContainer.new()
	_rescue_badge.name = "RescueBadge"
	_rescue_badge.visible = false
	_rescue_badge.position = Vector2(72, 2)
	_rescue_badge.size = Vector2(34, 34)
	_rescue_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rescue_badge)
	var r_wrap := Control.new()
	r_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_wrap.custom_minimum_size = Vector2(26, 26)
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

	# Compact Mystery Capsule indicator (upper-right when no Rescue badge, or left-rim when Rescue is present)
	_capsule_badge = PanelContainer.new()
	_capsule_badge.name = "CapsuleBadge"
	_capsule_badge.visible = false
	_capsule_badge.position = Vector2(72, 4)
	_capsule_badge.size = Vector2(36, 26)
	_capsule_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_capsule_badge)
	var cap_hb := HBoxContainer.new()
	cap_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cap_hb.add_theme_constant_override("separation", 2)
	cap_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capsule_badge.add_child(cap_hb)
	_capsule_icon = TextureRect.new()
	_capsule_icon.custom_minimum_size = Vector2(16, 16)
	_capsule_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_capsule_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_capsule_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_hb.add_child(_capsule_icon)
	_capsule_lbl = UITheme.make_label("1", 10, Color("#FFF7D6"), 1)
	cap_hb.add_child(_capsule_lbl)

	# Bottom-rim 3D star rating display (visible on completed levels only; zero numeral overlap)
	_star_holder = Control.new()
	_star_holder.name = "StarRatingRow"
	_star_holder.visible = false
	_star_holder.position = Vector2(21, 64)
	_star_holder.size = Vector2(66, 22)
	_star_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_star_holder)
	var s_coords := [Vector2(2, 4), Vector2(22, 0), Vector2(46, 4)]
	var s_sizes := [Vector2(18, 18), Vector2(22, 22), Vector2(18, 18)]
	for si in 3:
		var st := TextureRect.new()
		st.name = "NodeStar_%d" % (si + 1)
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.custom_minimum_size = s_sizes[si]
		st.texture = STAR_EMPTY_TEX
		st.position = s_coords[si]
		st.size = s_sizes[si]
		st.pivot_offset = s_sizes[si] * 0.5
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_star_holder.add_child(st)
		_star_icons.append(st)


func bind_level(meta: Dictionary, terr: Dictionary, unlocked: bool, completed: bool, current: bool, rescue_mascot_id: String, best_stars: int = 0) -> void:
	level_num = int(meta.get("level_num", 1))
	level_index = level_num - 1
	is_unlocked = unlocked
	is_completed = completed
	is_current = current
	is_finale = (level_num == MapCatalog.TOTAL_CAMPAIGN_LEVELS)
	is_landmark = is_finale or (level_num == int(terr.get("end_level", -1)))

	var kd := str(terr.get("kingdom", "ocean"))
	var glow_col: Color = terr.get("glow", Color("#42D9D0"))
	var mid_col: Color = terr.get("mid", Color("#074E6B"))

	_num_lbl.text = str(level_num)
	_num_lbl.add_theme_font_size_override("font_size", 15 if level_num >= 1000 else (17 if level_num >= 100 else 19))

	var has_3d_tex := MapCatalog.has_platform_art(kd)
	if has_3d_tex:
		var state_key := "locked"
		if is_landmark and unlocked:
			state_key = "landmark"
		elif current:
			state_key = "current"
		elif completed or unlocked:
			state_key = "completed"
		var ptex := MapCatalog.load_platform_texture(kd, state_key)
		_pedestal_tex.texture = ptex
		_pedestal_tex.visible = (ptex != null)
		_ring_panel.visible = (ptex == null)
		var outline_col := Color(0.02, 0.14, 0.22, 0.96)
		var outline_px := 5
		if kd == "fire":
			outline_col = Color(0.18, 0.04, 0.01, 0.98)
		elif kd == "ice":
			outline_col = Color(0.03, 0.14, 0.28, 0.98)
			outline_px = 6
		elif kd == "heaven":
			outline_col = Color(0.24, 0.12, 0.02, 0.98)
			outline_px = 6
		_num_lbl.add_theme_color_override("font_outline_color", outline_col)
		_num_lbl.add_theme_constant_override("outline_size", outline_px)
		if is_landmark and unlocked:
			_pedestal_tex.modulate = Color.WHITE
			if kd == "fire":
				_num_lbl.position = Vector2(12, 42)
			elif kd == "ice":
				_num_lbl.position = Vector2(18, 40)
			elif kd == "heaven":
				_num_lbl.position = Vector2(18, 42)
			else:
				_num_lbl.position = Vector2(10, 34)
			_num_lbl.size = Vector2(72, 34)
			_num_lbl.add_theme_color_override("font_color", Color("#FFF8DF"))
		elif current:
			_pedestal_tex.modulate = Color.WHITE
			_num_lbl.position = Vector2(18, 22)
			_num_lbl.size = Vector2(72, 38)
			_num_lbl.add_theme_color_override("font_color", Color("#FFFDF5") if kd == "heaven" else Color("#FFFFFF"))
		elif completed:
			_pedestal_tex.modulate = Color.WHITE
			_num_lbl.position = Vector2(18, 22)
			_num_lbl.size = Vector2(72, 38)
			_num_lbl.add_theme_color_override("font_color", Color("#FFFDF5") if kd == "heaven" else Color("#F5FFF9"))
		elif unlocked:
			_pedestal_tex.modulate = Color(0.95, 0.98, 1.0, 1.0)
			_num_lbl.position = Vector2(18, 22)
			_num_lbl.size = Vector2(72, 38)
			_num_lbl.add_theme_color_override("font_color", Color.WHITE)
		else:
			_pedestal_tex.modulate = Color(0.90, 0.94, 1.0, 0.96)
			_num_lbl.position = Vector2(18, 22)
			_num_lbl.size = Vector2(72, 38)
			_num_lbl.add_theme_color_override("font_color", Color("#D4CBE2") if kd == "heaven" else Color("#B9C5D8"))
	else:
		_pedestal_tex.visible = false
		_ring_panel.visible = true
		_num_lbl.position = Vector2(18, 24)
		_num_lbl.size = Vector2(72, 38)
		var bg_col: Color
		var border_col: Color
		if current:
			bg_col = Color("#1B8D68")
			border_col = Color("#FFE066")
			_num_lbl.add_theme_color_override("font_color", Color.WHITE)
		elif completed:
			bg_col = mid_col.lightened(0.16)
			border_col = glow_col.lightened(0.24)
			_num_lbl.add_theme_color_override("font_color", Color("#F3FFF9"))
		elif unlocked:
			bg_col = mid_col
			border_col = glow_col
			_num_lbl.add_theme_color_override("font_color", Color.WHITE)
		else:
			bg_col = Color("#261518") if kd == "fire" else (Color("#16283B") if kd == "ice" else (Color("#26223C") if kd == "heaven" else Color(0.13, 0.16, 0.22, 0.94)))
			border_col = Color("#7A4B3E") if kd == "fire" else (Color("#4D789C") if kd == "ice" else (Color("#7C6FA6") if kd == "heaven" else Color(0.36, 0.42, 0.54, 0.90)))
			_num_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.94))

		if is_landmark or is_finale:
			border_col = Color("#FFD75A") if unlocked else Color("#8F7846")

		# Layered 3D beveled stone pedestal StyleBox (thick bottom slab lip + shadow)
		var slab := StyleBoxFlat.new()
		slab.bg_color = bg_col
		slab.border_color = border_col
		slab.border_width_left = 3
		slab.border_width_right = 3
		slab.border_width_top = 3
		slab.border_width_bottom = 9
		slab.set_corner_radius_all(30)
		slab.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
		slab.shadow_size = 5
		slab.shadow_offset = Vector2(0, 3)
		_ring_panel.add_theme_stylebox_override("panel", slab)

	_pulse_ring.visible = current or is_finale
	_current_arrow.visible = current

	# Integrated completion/lock jewel on front rim
	if completed:
		var clamped_stars := clampi(best_stars, 1, 3)
		_last_stars = clamped_stars
		_star_holder.visible = true
		for si in range(_star_icons.size()):
			var st := _star_icons[si]
			var earned := (si < clamped_stars)
			st.texture = STAR_GOLD_TEX if earned else STAR_EMPTY_TEX
			st.modulate = Color.WHITE if earned else Color(0.72, 0.78, 0.90, 0.85)
		_status_badge.visible = true
		_status_badge.position = Vector2(76, 62)
		_status_badge.size = Vector2(22, 20)
		_status_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#19B86B"), Color("#A6FFD2"), 10, 2, 2))
		_status_icon.texture = ResourceLoader.load("res://assets/textures/icon_check.png") as Texture2D
		_status_icon.modulate = Color.WHITE
	elif not unlocked:
		_last_stars = 0
		_star_holder.visible = false
		_status_badge.visible = true
		_status_badge.position = Vector2(41, 66)
		_status_badge.size = Vector2(26, 22)
		_status_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1E2433"), Color("#6C7B99"), 12, 1, 2))
		_status_icon.texture = ResourceLoader.load("res://assets/textures/icon_lock.png") as Texture2D
		_status_icon.modulate = Color("#D2DCF0")
	else:
		_last_stars = 0
		_star_holder.visible = false
		_status_badge.visible = false

	# Chain Lock indicator
	var has_chain := bool(meta.get("has_chain_lock", false))
	_chain_badge.visible = has_chain
	if has_chain:
		var ch_bg := Color("#3D1E14") if kd == "fire" else (Color("#163956") if kd == "ice" else (Color("#3C2F5E") if kd == "heaven" else Color("#0A394E")))
		_chain_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(ch_bg, glow_col, 10, 2, 2))
		var cc: int = maxi(int(meta.get("chain_count", 1)), 1)
		_chain_lbl.text = "%d" % cc

	# Animal Rescue transparent crystal orb preview matching active theme mascot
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
			Color(0.08, 0.36, 0.44, 0.65) if completed else Color(0.06, 0.24, 0.42, 0.72),
			Color("#7BFFB5") if completed else Color("#8CF2FF"),
			17, 2, 4
		))

	# Compact Mystery Capsule indicator
	var has_capsules := bool(meta.get("has_capsules", false))
	_capsule_badge.visible = has_capsules
	if has_capsules:
		_capsule_badge.position = Vector2(-2, 40) if has_rescue else Vector2(72, 4)
		_capsule_icon.texture = MysteryCapsuleEntity.load_capsule_texture(kd)
		var cap_cnt: int = maxi(int(meta.get("capsule_count", 1)), 1)
		_capsule_lbl.text = "%d" % cap_cnt
		var cap_bg := Color("#3D1E14") if kd == "fire" else (Color("#163956") if kd == "ice" else (Color("#3C2F5E") if kd == "heaven" else Color("#0A394E")))
		_capsule_badge.add_theme_stylebox_override("panel", UITheme.make_panel_style(cap_bg, glow_col, 11, 2, 2))


func _process(delta: float) -> void:
	if not visible or (not _pulse_ring.visible and not _current_arrow.visible):
		return
	_pulse_time += delta
	if _pulse_ring.visible:
		var s := 1.0 + sin(_pulse_time * 3.4) * 0.08
		_pulse_ring.scale = Vector2(s, s)
		_pulse_ring.modulate.a = 0.62 + sin(_pulse_time * 3.4) * 0.32
	if _current_arrow.visible:
		_current_arrow.position.y = -15.0 + sin(_pulse_time * 4.5) * 3.5


func play_star_celebration(earned_stars: int, glow_col: Color) -> void:
	var count := clampi(earned_stars, 1, 3)
	_star_holder.visible = true
	if _pulse_ring != null:
		_pulse_ring.visible = true
		_pulse_ring.modulate = glow_col.lightened(0.25)
		var rtw := _pulse_ring.create_tween()
		rtw.tween_property(_pulse_ring, "scale", Vector2(1.22, 1.22), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rtw.tween_property(_pulse_ring, "scale", Vector2(1.0, 1.0), 0.25)
	if _pedestal_tex != null and _pedestal_tex.visible:
		_pedestal_tex.pivot_offset = _pedestal_tex.size * 0.5
		var ptw := _pedestal_tex.create_tween()
		ptw.tween_property(_pedestal_tex, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ptw.tween_property(_pedestal_tex, "scale", Vector2.ONE, 0.18)
	for si in range(_star_icons.size()):
		var st := _star_icons[si]
		var earned := (si < count)
		st.texture = STAR_GOLD_TEX if earned else STAR_EMPTY_TEX
		st.modulate = Color.WHITE if earned else Color(0.72, 0.78, 0.90, 0.85)
		if earned:
			st.scale = Vector2(0.15, 0.15)
			var tw := st.create_tween()
			tw.tween_interval(0.08 + float(si) * 0.16)
			tw.tween_property(st, "scale", Vector2(1.36, 1.36), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "scale", Vector2.ONE, 0.12)
		else:
			st.scale = Vector2.ONE
