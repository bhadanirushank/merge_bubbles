class_name SplashView
extends Control

## Two-phase Ocean Kingdom launch flow:
## 1) Deep ocean caustic light-ray brand splash (small Word Ark wordmark)
## 2) Underwater loading screen with sleeping baby octopus
##    in a glowing pearl, drifting water bubbles, quote card, and aqua progress bar.

signal finished

const PUB_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5, 0.44);
	float glow = exp(-dot(d, d) * 3.8);
	float skew = UV.x + UV.y * 0.18 - 0.50;
	float ray = smoothstep(0.24, 0.0, abs(sin(skew * 9.0))) * exp(-UV.y * 1.9);
	vec3 edge = vec3(0.024, 0.176, 0.275);
	vec3 center = vec3(0.045, 0.520, 0.610);
	vec3 col = mix(edge, center, glow);
	col += vec3(0.259, 0.851, 0.816) * ray * 0.22;
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
"""

var _pub_layer: ColorRect
var _pub_logo: Label
var _load_layer: Control
var _bubbles_layer: Control
var _mascot: MascotDisplay
var _progress_track: PanelContainer
var _progress_fill: Panel
var _pct_label: Label
var _ambient_nodes: Array[Dictionary] = []

var _elapsed := 0.0
var _duration := 1.5
var _done := false
var _force_loading := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func start(duration_sec: float = 1.5) -> void:
	_duration = maxf(duration_sec, 0.08)
	_elapsed = 0.0
	_done = false
	_force_loading = false
	visible = true
	if _pub_layer != null:
		_pub_layer.visible = true
		_pub_layer.modulate.a = 1.0
	if _load_layer != null:
		_load_layer.modulate.a = 0.0
	refresh_selected_mascot()


func refresh_selected_mascot() -> void:
	if _mascot == null:
		return
	var gm := get_node_or_null("/root/GameManager")
	var tid: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	_mascot.configure(ThemeCatalog.get_mascot_id_for_theme(tid), "sleep", Vector2(276, 276), false)


func debug_jump_to_loading(progress: float = 0.65) -> void:
	_force_loading = true
	_done = false
	_elapsed = lerpf(_duration * 0.34, _duration * 0.96, clampf(progress, 0.05, 0.95))
	if _pub_layer != null:
		_pub_layer.visible = false
		_pub_layer.modulate.a = 0.0
	if _load_layer != null:
		_load_layer.modulate.a = 1.0
	_update_visuals(clampf(progress, 0.05, 0.98))


func _build_ui() -> void:
	# Stage B container (Cosmic Loading) sits below Stage A crossfade
	_load_layer = Control.new()
	_load_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_load_layer)

	_bubbles_layer = Control.new()
	_bubbles_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubbles_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_layer.add_child(_bubbles_layer)
	_spawn_ambient_bubbles()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 38)
	margin.add_theme_constant_override("margin_bottom", 34)
	_load_layer.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	# 1. Subtle tide header (no brand logo on loader)
	var logo_wrap := CenterContainer.new()
	logo_wrap.custom_minimum_size = Vector2(0, 64)
	vbox.add_child(logo_wrap)
	var tide_hdr := UITheme.make_label("Setting sail...", 26, UITheme.COL_PEARL_WHITE, 3)
	logo_wrap.add_child(tide_hdr)

	# 2. Sleeping Baby Octopus curled inside Glowing Ocean Pearl
	var moon_stage := CenterContainer.new()
	moon_stage.custom_minimum_size = Vector2(280, 280)
	moon_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(moon_stage)

	_mascot = MascotDisplay.new()
	_mascot.name = "SplashMascotDisplay"
	var gm := get_node_or_null("/root/GameManager")
	var tid: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	_mascot.configure(ThemeCatalog.get_mascot_id_for_theme(tid), "sleep", Vector2(276, 276), false)
	moon_stage.add_child(_mascot)

	# 3. Translucent Deep-Ocean Quote Box
	var quote_center := CenterContainer.new()
	vbox.add_child(quote_center)
	var tip_panel := PanelContainer.new()
	tip_panel.custom_minimum_size = Vector2(310, 0)
	tip_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.024, 0.176, 0.275, 0.72), Color(0.259, 0.851, 0.816, 0.42), 18, 2, 6))
	quote_center.add_child(tip_panel)

	var tip_pad := MarginContainer.new()
	tip_pad.add_theme_constant_override("margin_left", 20)
	tip_pad.add_theme_constant_override("margin_right", 20)
	tip_pad.add_theme_constant_override("margin_top", 14)
	tip_pad.add_theme_constant_override("margin_bottom", 12)
	tip_panel.add_child(tip_pad)

	var tip_col := VBoxContainer.new()
	tip_col.add_theme_constant_override("separation", 6)
	tip_pad.add_child(tip_col)

	var tip_lbl := UITheme.make_label("Connect enchanted ocean pearls to\nuncover hidden secrets!", 16, UITheme.COL_PEARL_WHITE, 2, HORIZONTAL_ALIGNMENT_LEFT)
	tip_lbl.custom_minimum_size = Vector2(330, 0)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_col.add_child(tip_lbl)

	var sig_lbl := UITheme.make_label("Ocean Kingdom", 13, UITheme.COL_PEARL_GOLD, 1, HORIZONTAL_ALIGNMENT_RIGHT)
	tip_col.add_child(sig_lbl)

	# 4. Aqua Glass & Pearl Gold Gradient Progress Bar
	var bar_center := CenterContainer.new()
	vbox.add_child(bar_center)
	_progress_track = PanelContainer.new()
	_progress_track.custom_minimum_size = Vector2(336, 24)
	_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.016, 0.13, 0.22, 0.90), UITheme.COL_PEARL_GOLD.darkened(0.18), 12, 2))
	bar_center.add_child(_progress_track)

	var track_holder := Control.new()
	track_holder.custom_minimum_size = Vector2(328, 16)
	_progress_track.add_child(track_holder)

	_progress_fill = Panel.new()
	_progress_fill.position = Vector2(2, 2)
	_progress_fill.size = Vector2(0, 12)
	_progress_fill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#42D9D0"), Color("#E9FFF8"), 6, 1))
	track_holder.add_child(_progress_fill)

	_pct_label = UITheme.make_label("Bubbling..", 20, UITheme.COL_PEARL_WHITE, 3)
	vbox.add_child(_pct_label)

	# Stage A container (Publisher Splash)
	_pub_layer = ColorRect.new()
	_pub_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pub_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pub_sh := Shader.new()
	pub_sh.code = PUB_SHADER
	var pub_mat := ShaderMaterial.new()
	pub_mat.shader = pub_sh
	_pub_layer.material = pub_mat
	add_child(_pub_layer)

	var pub_center := CenterContainer.new()
	pub_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pub_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pub_layer.add_child(pub_center)

	_pub_logo = UITheme.make_label(BrandConfig.GAME_NAME, 38, Color.WHITE, 4)
	_pub_logo.custom_minimum_size = Vector2(0, 48)
	pub_center.add_child(_pub_logo)


func _spawn_ambient_bubbles() -> void:
	var presets := [
		{"pos": Vector2(0.11, 0.19), "size": 92.0, "phase": 0.2, "tint": 0.45},
		{"pos": Vector2(0.86, 0.30), "size": 58.0, "phase": 1.6, "tint": 0.20},
		{"pos": Vector2(0.14, 0.78), "size": 84.0, "phase": 2.5, "tint": 0.35},
		{"pos": Vector2(0.88, 0.77), "size": 74.0, "phase": 3.9, "tint": 0.50},
	]
	for p in presets:
		var orb: ColorRect = UITheme.make_glass_orb(float(p["size"]), float(p["tint"]), float(p["phase"]))
		_bubbles_layer.add_child(orb)
		_ambient_nodes.append({"node": orb, "anchor": p["pos"], "phase": float(p["phase"])})


func _update_visuals(load_t: float) -> void:
	var vis := get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(540.0, 960.0)
	for item in _ambient_nodes:
		var orb: Control = item["node"]
		var a: Vector2 = item["anchor"]
		var ph: float = float(item["phase"]) + _elapsed * 1.15
		orb.position = Vector2(a.x * vis.x - orb.size.x * 0.5 + sin(ph) * 9.0, a.y * vis.y - orb.size.y * 0.5 + cos(ph * 0.8) * 11.0)

	var eased := 1.0 - pow(1.0 - clampf(load_t, 0.0, 1.0), 2.1)
	var track_w := maxf(_progress_track.size.x - 10.0, 320.0)
	_progress_fill.size.x = maxf(16.0, track_w * eased) if eased > 0.01 else 0.0
	var dots := ".".repeat(1 + (int(floor(_elapsed * 3.0)) % 3))
	_pct_label.text = "Bubbling%s" % dots


func _process(delta: float) -> void:
	if not visible or _done:
		return
	_elapsed += delta
	var split := _duration * 0.28
	var fade_span := _duration * 0.14
	if not _force_loading:
		if _elapsed < split:
			_pub_layer.visible = true
			_pub_layer.modulate.a = 1.0
			_load_layer.modulate.a = 0.0
			var pub_sc := lerpf(0.95, 1.0, clampf(_elapsed / maxf(split, 0.05), 0.0, 1.0))
			_pub_logo.pivot_offset = _pub_logo.size * 0.5
			_pub_logo.scale = Vector2(pub_sc, pub_sc)
		elif _elapsed < split + fade_span:
			var ft := clampf((_elapsed - split) / maxf(fade_span, 0.05), 0.0, 1.0)
			_pub_layer.visible = true
			_pub_layer.modulate.a = 1.0 - ft
			_load_layer.modulate.a = ft
		else:
			_pub_layer.visible = false
			_load_layer.modulate.a = 1.0

	var load_t := clampf((_elapsed - split * 0.7) / maxf(_duration - split * 0.7, 0.1), 0.0, 1.0)
	_update_visuals(load_t)
	if _elapsed >= _duration:
		_done = true
		finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _elapsed > 0.25 and not _done:
		_done = true
		finished.emit()
