extends Control

## Phase 3 Splash screen (spec §5.1): Ocean-tinted backdrop, small centered
## "Word Ark" wordmark (<= 40% width), soft rising bubbles, <= 1.2s auto-advance.

const LOADER_SCENE := "res://ark/ui/screens/loader/ark_loader.tscn"
const DEFAULT_DURATION_SEC := 0.65

var _backdrop: ArkRealmBackdrop
var _wordmark: Label
var _bubble_layer: Control
var _bubbles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _duration: float = DEFAULT_DURATION_SEC
var _done: bool = false
var _params: Dictionary = {}
var _started: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	var router := get_node_or_null("/root/SceneRouter")
	if router != null and get_tree().current_scene == self:
		router.call("adopt_initial_screen", self, {})
	if not _started:
		on_enter({})


func _build_ui() -> void:
	if _backdrop != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "SplashBackdrop"
	add_child(_backdrop)
	_backdrop.set_realm("ocean")

	_bubble_layer = Control.new()
	_bubble_layer.name = "BubbleLayer"
	_bubble_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble_layer)

	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if not rm:
		for i in 8:
			var dot := Panel.new()
			var sz := 10.0 + float(i % 4) * 5.0
			dot.size = Vector2(sz, sz)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.55, 0.94, 0.92, 0.22)
			sb.border_color = Color(0.82, 0.99, 0.98, 0.38)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(int(sz))
			dot.add_theme_stylebox_override("panel", sb)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.position = Vector2((0.14 + float(i) * 0.10) * 390.0, (0.35 + float(i % 3) * 0.22) * 844.0)
			_bubble_layer.add_child(dot)
			_bubbles.append({
				"node": dot,
				"x_frac": 0.14 + float(i) * 0.10,
				"y_base": 0.35 + float(i % 3) * 0.22,
				"speed": 26.0 + float(i % 3) * 12.0,
				"phase": float(i) * 0.9,
			})

	var center := CenterContainer.new()
	center.name = "WordmarkCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_wordmark = Label.new()
	_wordmark.name = "WordmarkLabel"
	_wordmark.text = BrandConfig.GAME_NAME
	_wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var acc := get_node_or_null("/root/AccessibilityService")
	var f: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	_wordmark.add_theme_font_override("font", f)
	_wordmark.add_theme_font_size_override("font_size", 28)
	_wordmark.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	_wordmark.add_theme_color_override("font_outline_color", Color(0.02, 0.12, 0.20, 0.85))
	_wordmark.add_theme_constant_override("outline_size", 4)
	center.add_child(_wordmark)
	resized.connect(_fit_wordmark_width)
	call_deferred("_fit_wordmark_width")


func _fit_wordmark_width() -> void:
	if _wordmark == null:
		return
	var vp_w := maxf(size.x, get_viewport_rect().size.x)
	if vp_w <= 1.0:
		vp_w = 390.0
	var max_w := vp_w * 0.38
	var fs := 28
	var f := _wordmark.get_theme_font("font")
	if f != null:
		while fs > 16 and f.get_string_size(_wordmark.text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x > max_w:
			fs -= 1
	_wordmark.add_theme_font_size_override("font_size", fs)


func on_enter(params: Dictionary) -> void:
	_started = true
	_params = params.duplicate(true)
	_elapsed = 0.0
	_done = false
	_duration = clampf(float(params.get("duration_sec", DEFAULT_DURATION_SEC)), 0.15, 1.2)
	set_process(true)
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _wordmark != null:
		mk.call("fade_in", _wordmark, 0.22)
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("preload_scene", LOADER_SCENE)


func on_exit() -> void:
	set_process(false)
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _wordmark != null:
		mk.call("kill_node_tweens", _wordmark)


func on_resume() -> void:
	pass


func _process(delta: float) -> void:
	if _done:
		return
	var step := maxf(delta, 1.0 / 60.0) if DisplayServer.get_name() == "headless" else delta
	_elapsed += step
	var vis := size if size.x > 1.0 else get_viewport_rect().size
	if vis.x <= 1.0:
		vis = Vector2(390, 844)
	for b in _bubbles:
		var dot: Control = b["node"]
		var x := float(b["x_frac"]) * vis.x + sin(_elapsed * 1.6 + float(b["phase"])) * 8.0
		var y := float(b["y_base"]) * vis.y - _elapsed * float(b["speed"])
		dot.position = Vector2(x, y)

	if _elapsed >= _duration:
		_finish_splash()


func _finish_splash() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", LOADER_SCENE, _params, "fade", "ocean")
