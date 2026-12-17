extends Control

## Phase 3 Loader screen (spec §5.2): Animated rising tide line, bobbing Ark
## silhouette/mascot, rotating 12-tip Copy Deck line, threaded preload of shell
## and first realm backdrop, >= 600ms min display and guarded max wait.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const ONBOARDING_SCENE := "res://ark/ui/screens/shell/onboarding_entry.tscn"
const MIN_DISPLAY_SEC := 0.60
const MAX_WAIT_SEC := 4.0

const LOADER_TIPS := [
	"Words that belong together set a friend free.",
	"Stuck? Light the Lantern to see where a word belongs.",
	"Two groups in a row? A Special Bubble washes ashore.",
	"Leftover moves turn into Treasure Tide coins.",
	"Win three in a row to catch the Fair Winds.",
	"Every friend aboard lends a helping perk.",
	"Frozen bubbles crack when you merge nearby.",
	"Chained bubbles open after other groups are done.",
	"A Mystery Capsule hides words until you complete a group.",
	"Scrambled letters settle once you start their group.",
	"A new Daily Rescue waits every day.",
	"Visit the Journal to see every word you've learned.",
]

var _backdrop: ArkRealmBackdrop
var _safe_area: ArkSafeAreaContainer
var _title_lbl: Label
var _ark_ship_holder: Control
var _mascot: MascotDisplay
var _tip_lbl: Label
var _progress_bar: ProgressBar
var _tide_wave: Control

var _elapsed: float = 0.0
var _tip_elapsed: float = 0.0
var _tip_index: int = 0
var _target_scene: String = SHELL_SCENE
var _target_realm: String = "ocean"
var _backdrop_tex_path: String = ""
var _backdrop_req_active: bool = false
var _done: bool = false
var _params: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	if _backdrop != null:
		return
	_backdrop = ArkRealmBackdrop.new()
	_backdrop.name = "LoaderBackdrop"
	add_child(_backdrop)

	_tide_wave = Control.new()
	_tide_wave.name = "TideWaveLayer"
	_tide_wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tide_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tide_wave.draw.connect(_on_draw_tide)
	add_child(_tide_wave)

	_safe_area = ArkSafeAreaContainer.new()
	_safe_area.name = "LoaderSafeArea"
	_safe_area.extra_padding = ArkTokens.SPACE_XL
	add_child(_safe_area)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", ArkTokens.SPACE_LG)
	_safe_area.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.name = "SettingSailLabel"
	_title_lbl.text = tr("Setting sail...")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	var stage := CenterContainer.new()
	stage.custom_minimum_size = Vector2(220, 220)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(stage)

	_ark_ship_holder = Control.new()
	_ark_ship_holder.name = "ArkSilhouetteHolder"
	_ark_ship_holder.custom_minimum_size = Vector2(200, 200)
	stage.add_child(_ark_ship_holder)

	_mascot = MascotDisplay.new()
	_mascot.name = "LoaderMascot"
	_mascot.position = Vector2(10, 0)
	_ark_ship_holder.add_child(_mascot)

	var tip_panel := ArkPanel.new()
	tip_panel.name = "TipPanel"
	tip_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(tip_panel)

	_tip_lbl = Label.new()
	_tip_lbl.name = "TipLabel"
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_lbl.custom_minimum_size = Vector2(220, 44)
	tip_panel.add_child(_tip_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.name = "LoaderProgress"
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 10.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(240, 16)
	vbox.add_child(_progress_bar)

	_apply_style()


func _apply_style() -> void:
	var acc := get_node_or_null("/root/AccessibilityService")
	var disp_font: Font = acc.call("get_display_font", 700) if acc != null else ThemeDB.fallback_font
	var body_font: Font = acc.call("get_body_font", false) if acc != null else ThemeDB.fallback_font
	var title_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_TITLE)) if acc != null else ArkTokens.FONT_TITLE
	var body_sz: int = int(acc.call("scaled_font_size", ArkTokens.FONT_BODY)) if acc != null else ArkTokens.FONT_BODY

	if _title_lbl != null:
		_title_lbl.add_theme_font_override("font", disp_font)
		_title_lbl.add_theme_font_size_override("font_size", title_sz)
		_title_lbl.add_theme_color_override("font_color", ArkTokens.ACCENT_GOLD)
	if _tip_lbl != null:
		_tip_lbl.add_theme_font_override("font", body_font)
		_tip_lbl.add_theme_font_size_override("font_size", body_sz)
		_tip_lbl.add_theme_color_override("font_color", ArkTokens.TEXT_PRIMARY)
	if _progress_bar != null:
		var t := ArkTheme.get_active_theme(get_tree(), _target_realm)
		_progress_bar.theme = t


func on_enter(params: Dictionary) -> void:
	_params = params.duplicate(true)
	_elapsed = 0.0
	_tip_elapsed = 0.0
	_done = false

	var gm := get_node_or_null("/root/GameManager")
	var onboarding_done := false
	var sel_theme := ThemeCatalog.DEFAULT_THEME_ID
	if gm != null:
		var st_var: Variant = gm.get("state")
		if st_var is Dictionary:
			onboarding_done = bool((st_var as Dictionary).get("onboarding_done", false))
		sel_theme = str(gm.call("get_selected_theme"))
		_target_realm = str(gm.call("get_selected_kingdom"))

	_target_scene = SHELL_SCENE if onboarding_done else ONBOARDING_SCENE
	_backdrop.set_realm(_target_realm)
	_apply_style()

	var mid := ThemeCatalog.get_mascot_id_for_theme(sel_theme)
	_mascot.configure(mid, "sleep", Vector2(180, 180), false)

	_tip_index = int(Time.get_unix_time_from_system()) % LOADER_TIPS.size()
	_tip_lbl.text = tr(LOADER_TIPS[_tip_index])

	var mk := get_node_or_null("/root/MotionKit")
	if mk != null:
		mk.call("bob_loop", _ark_ship_holder, 7.0, 2.4, _target_realm)

	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("preload_scene", _target_scene)

	var theme_dict := ThemeCatalog.get_theme(sel_theme)
	_backdrop_tex_path = str(theme_dict.get("bg_tex", ""))
	if _backdrop_tex_path != "" and ResourceLoader.exists(_backdrop_tex_path):
		var err := ResourceLoader.load_threaded_request(_backdrop_tex_path, "Texture2D")
		_backdrop_req_active = (err == OK)

	set_process(true)


func on_exit() -> void:
	set_process(false)
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and _ark_ship_holder != null:
		mk.call("kill_node_tweens", _ark_ship_holder)


func on_resume() -> void:
	pass


func _on_draw_tide() -> void:
	var vis := size
	if vis.x <= 1.0 or vis.y <= 1.0:
		return
	var prog := clampf(_progress_bar.value / 100.0, 0.05, 1.0) if _progress_bar != null else 0.35
	var base_y := vis.y * (0.90 - 0.10 * prog)
	var rt: Dictionary = ArkTokens.get_realm_tokens(_target_realm)
	var col: Color = rt["base"]
	var crest: Color = rt["glow"]
	var pts := PackedVector2Array()
	var steps := 24
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var x := t * vis.x
		var wave := sin(t * TAU * 1.5 + _elapsed * 3.0) * 8.0
		pts.append(Vector2(x, base_y + wave))
	pts.append(Vector2(vis.x, vis.y))
	pts.append(Vector2(0.0, vis.y))
	_tide_wave.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.45))
	for i in range(steps):
		_tide_wave.draw_line(pts[i], pts[i + 1], Color(crest.r, crest.g, crest.b, 0.72), 2.5)


func _process(delta: float) -> void:
	if _done:
		return
	var step := maxf(delta, 1.0 / 60.0) if DisplayServer.get_name() == "headless" else delta
	_elapsed += step
	_tip_elapsed += step
	if _tip_elapsed >= 2.2:
		_tip_elapsed = 0.0
		_tip_index = (_tip_index + 1) % LOADER_TIPS.size()
		_tip_lbl.text = tr(LOADER_TIPS[_tip_index])

	var router := get_node_or_null("/root/SceneRouter")
	var scene_prog := float(router.call("get_preload_progress", _target_scene)) if router != null else 1.0
	var tex_prog := 1.0
	if _backdrop_req_active and _backdrop_tex_path != "":
		var st := ResourceLoader.load_threaded_get_status(_backdrop_tex_path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var _tex := ResourceLoader.load_threaded_get(_backdrop_tex_path)
			_backdrop_req_active = false
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_backdrop_req_active = false
		else:
			tex_prog = 0.5

	var time_prog := clampf(_elapsed / MIN_DISPLAY_SEC, 0.0, 1.0)
	var combined := minf((scene_prog * 0.65 + tex_prog * 0.35), time_prog)
	_progress_bar.value = clampf(combined * 100.0, 8.0, 100.0)

	var mk := get_node_or_null("/root/MotionKit")
	var rm: bool = mk != null and bool(mk.call("is_reduce_motion"))
	if not rm and _tide_wave != null:
		_tide_wave.queue_redraw()

	var ready_assets := scene_prog >= 1.0 and not _backdrop_req_active
	if (_elapsed >= MIN_DISPLAY_SEC and ready_assets) or _elapsed >= MAX_WAIT_SEC:
		_finish_loading()


func _finish_loading() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	var router := get_node_or_null("/root/SceneRouter")
	if router != null:
		router.call("replace", _target_scene, {"tab": 0}, "tide_wipe", _target_realm)
