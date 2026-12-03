class_name SplashView
extends Control

## Animated launch screen with drifting decorative glass bubbles, mascot,
## gameplay tip, and progress fill before entering HomeView.

signal finished

var _progress_fill: ColorRect
var _progress_track: PanelContainer
var _pct_label: Label
var _mascot: TextureRect
var _bubbles_layer: Control
var _elapsed := 0.0
var _duration := 1.4
var _done := false
var _ambient_nodes: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func start(duration_sec: float = 1.4) -> void:
	_duration = maxf(duration_sec, 0.05)
	_elapsed = 0.0
	_done = false
	visible = true


func _build_ui() -> void:
	_bubbles_layer = Control.new()
	_bubbles_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubbles_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubbles_layer)
	_spawn_ambient_bubbles()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(340, 0)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	var title := UITheme.make_label("MERGE BUBBLES", 38, Color.WHITE, 6)
	vbox.add_child(title)

	var subtitle := UITheme.make_label("COHERE WORD PUZZLE", 15, UITheme.COL_LAVENDER, 2)
	vbox.add_child(subtitle)

	var mascot_wrap := CenterContainer.new()
	vbox.add_child(mascot_wrap)
	_mascot = UITheme.make_icon("res://assets/textures/mascot_splash.png", Vector2(180, 180))
	mascot_wrap.add_child(_mascot)

	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.18, 0.14, 0.42, 0.85), UITheme.COL_PILL_BORDER, 20, 2, 6))
	vbox.add_child(tip_panel)

	var tip_pad := MarginContainer.new()
	tip_pad.add_theme_constant_override("margin_left", 16)
	tip_pad.add_theme_constant_override("margin_right", 16)
	tip_pad.add_theme_constant_override("margin_top", 12)
	tip_pad.add_theme_constant_override("margin_bottom", 12)
	tip_panel.add_child(tip_pad)

	var tip_lbl := UITheme.make_label("Drag matching word bubbles together\nto discover hidden categories!", 14, UITheme.COL_OFFWHITE, 1)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_pad.add_child(tip_lbl)

	_progress_track = PanelContainer.new()
	_progress_track.custom_minimum_size = Vector2(300, 22)
	_progress_track.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.28, 0.95), UITheme.COL_PILL_BORDER, 11, 2))
	vbox.add_child(_progress_track)

	var track_holder := Control.new()
	track_holder.custom_minimum_size = Vector2(292, 14)
	_progress_track.add_child(track_holder)

	_progress_fill = ColorRect.new()
	_progress_fill.color = Color("#3CE874")
	_progress_fill.position = Vector2(2, 2)
	_progress_fill.size = Vector2(0, 10)
	track_holder.add_child(_progress_fill)

	_pct_label = UITheme.make_label("Preparing cosmos...", 14, UITheme.COL_MUTED, 1)
	vbox.add_child(_pct_label)


func _spawn_ambient_bubbles() -> void:
	var presets := [
		{"pos": Vector2(0.15, 0.18), "size": 78.0, "speed": 14.0, "phase": 0.0},
		{"pos": Vector2(0.84, 0.24), "size": 62.0, "speed": 18.0, "phase": 1.4},
		{"pos": Vector2(0.20, 0.78), "size": 92.0, "speed": 12.0, "phase": 2.3},
		{"pos": Vector2(0.82, 0.74), "size": 70.0, "speed": 16.0, "phase": 3.8},
	]
	for p in presets:
		var orb := Panel.new()
		var sz := float(p["size"])
		orb.custom_minimum_size = Vector2(sz, sz)
		orb.size = Vector2(sz, sz)
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.32, 0.56, 0.88, 0.14), Color(0.75, 0.88, 1.0, 0.35), int(sz * 0.5), 2))
		_bubbles_layer.add_child(orb)
		_ambient_nodes.append({"node": orb, "anchor": p["pos"], "phase": float(p["phase"]), "speed": float(p["speed"])})


func _process(delta: float) -> void:
	if not visible or _done:
		return
	var vis := get_viewport_rect().size
	for item in _ambient_nodes:
		var orb: Control = item["node"]
		var a: Vector2 = item["anchor"]
		var ph: float = float(item["phase"]) + _elapsed * 1.4
		orb.position = Vector2(a.x * vis.x - orb.size.x * 0.5 + sin(ph) * 10.0, a.y * vis.y - orb.size.y * 0.5 + cos(ph * 0.8) * 12.0)
	if _mascot != null:
		_mascot.position.y = sin(_elapsed * 2.8) * 5.0

	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 2.2)
	var track_w := maxf(_progress_track.size.x - 8.0, 280.0)
	_progress_fill.size.x = track_w * eased
	_pct_label.text = "Bubbling... %d%%" % int(round(eased * 100.0))
	if t >= 1.0:
		_done = true
		finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _elapsed > 0.25 and not _done:
		_done = true
		finished.emit()
