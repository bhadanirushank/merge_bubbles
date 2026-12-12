class_name EmberValleyEnv
extends Control

## On-demand Ember Valley animated volcanic environment layer.
## Loads its artwork/masks only while `fire_ember_valley` is active, animates molten lava,
## waterfalls, flames, smoke, heat shimmer, and rising embers cleanly behind gameplay,
## and suspends processing + releases textures when leaving the theme or backgrounded.

const BG_TEX_PATH := "res://assets/textures/themes/fire_ember_valley.png"
const MASK_TEX_PATH := "res://assets/textures/themes/ember_valley_masks/ember_lava_mask.png"
const SHADER_PATH := "res://shaders/ember_valley_env.gdshader"
const EMBER_BUDGET := 26

var _env_rect: ColorRect
var _mat: ShaderMaterial
var _sparks: _EmberSparksOverlay
var _active := false
var _bg_paused := false
var _elapsed := 0.0
var _base_tex_ref: Texture2D
var _mask_tex_ref: Texture2D
static var _shared_shader: Shader = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func _ensure_nodes() -> void:
	if _env_rect != null:
		return
	_env_rect = ColorRect.new()
	_env_rect.name = "EmberValleyShaderLayer"
	_env_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_env_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shared_shader == null:
		_shared_shader = load(SHADER_PATH) as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = _shared_shader
	_env_rect.material = _mat
	add_child(_env_rect)

	_sparks = _EmberSparksOverlay.new()
	_sparks.name = "EmberSparksLayer"
	_sparks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sparks)


func activate(screen_mode: String = "home") -> void:
	_ensure_nodes()
	if _base_tex_ref == null and ResourceLoader.exists(BG_TEX_PATH):
		_base_tex_ref = ResourceLoader.load(BG_TEX_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if _mask_tex_ref == null and ResourceLoader.exists(MASK_TEX_PATH):
		_mask_tex_ref = ResourceLoader.load(MASK_TEX_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D

	if _mat != null:
		_mat.set_shader_parameter("base_tex", _base_tex_ref)
		_mat.set_shader_parameter("lava_mask_tex", _mask_tex_ref)
		set_scene_mode(screen_mode)
		_mat.set_shader_parameter("viewport_size", get_viewport_rect().size)
	_sparks.seed_embers(EMBER_BUDGET, get_viewport_rect().size)
	_active = true
	visible = true
	set_process(not _bg_paused)


func set_scene_mode(screen_mode: String) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("scene_dim", 0.22 if screen_mode == "game" else 0.05)


func deactivate(release_textures: bool = true) -> void:
	_active = false
	visible = false
	set_process(false)
	if release_textures:
		if _mat != null:
			_mat.set_shader_parameter("base_tex", null)
			_mat.set_shader_parameter("lava_mask_tex", null)
		_base_tex_ref = null
		_mask_tex_ref = null
	if _sparks != null:
		_sparks.clear_embers()


func is_active() -> bool:
	return _active


func get_ember_count() -> int:
	return _sparks.get_count() if _sparks != null else 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_bg_paused = true
		set_process(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_bg_paused = false
		if _active:
			set_process(true)


func _process(delta: float) -> void:
	if not _active or not visible:
		return
	_elapsed += delta
	if _mat != null:
		_mat.set_shader_parameter("anim_time", _elapsed)
		_mat.set_shader_parameter("viewport_size", get_viewport_rect().size)
	if _sparks != null:
		_sparks.step(delta, _elapsed, get_viewport_rect().size)


class _EmberSparksOverlay extends Control:
	var _motes: Array[Dictionary] = []

	func get_count() -> int:
		return _motes.size()

	func clear_embers() -> void:
		_motes.clear()
		queue_redraw()

	func seed_embers(budget: int, vis: Vector2) -> void:
		if vis.x <= 1.0:
			vis = Vector2(540.0, 960.0)
		if _motes.size() == budget:
			return
		_motes.clear()
		for i in budget:
			var m := _spawn_one(vis, true)
			_motes.append(m)
		queue_redraw()

	func _spawn_one(vis: Vector2, random_y: bool) -> Dictionary:
		# Spawn predominantly along glowing cliffs, waterfall bases, and bottom lava corners
		var roll := randf()
		var x_frac := 0.14
		var y_frac := 0.88
		if roll < 0.36:
			x_frac = randf_range(0.05, 0.28)
			y_frac = randf_range(0.38, 0.95) if random_y else randf_range(0.76, 0.96)
		elif roll < 0.72:
			x_frac = randf_range(0.72, 0.95)
			y_frac = randf_range(0.45, 0.95) if random_y else randf_range(0.78, 0.96)
		else:
			x_frac = randf_range(0.24, 0.76)
			y_frac = randf_range(0.74, 0.98) if random_y else randf_range(0.88, 0.98)

		var hot := randf() < 0.35
		return {
			"pos": Vector2(x_frac * vis.x, y_frac * vis.y),
			"vy": -randf_range(34.0, 78.0),
			"vx": randf_range(-10.0, 10.0),
			"sway_freq": randf_range(1.8, 3.6),
			"sway_amp": randf_range(7.0, 20.0),
			"phase": randf_range(0.0, TAU),
			"rad": randf_range(1.0, 2.0) if not hot else randf_range(1.4, 2.3),
			"life": randf_range(0.0, 3.2) if random_y else 0.0,
			"max_life": randf_range(2.4, 4.8),
			"hot": hot,
			"streak": randf_range(4.5, 10.5),
		}

	func step(delta: float, t: float, vis: Vector2) -> void:
		if vis.x <= 1.0:
			vis = Vector2(540.0, 960.0)
		for i in _motes.size():
			var m: Dictionary = _motes[i]
			m["life"] = float(m["life"]) + delta
			if float(m["life"]) >= float(m["max_life"]) or (m["pos"] as Vector2).y < -12.0:
				_motes[i] = _spawn_one(vis, false)
				continue
			var drift_x: float = float(m["vx"]) + sin(t * float(m["sway_freq"]) + float(m["phase"])) * float(m["sway_amp"])
			m["pos"] = (m["pos"] as Vector2) + Vector2(drift_x, float(m["vy"])) * delta
		queue_redraw()

	func _draw() -> void:
		for m in _motes:
			var p := clampf(float(m["life"]) / maxf(float(m["max_life"]), 0.1), 0.0, 1.0)
			var fade := sin(p * PI)
			var flicker := 0.62 + 0.38 * sin(float(m["phase"]) + p * 22.0)
			var alpha := clampf(fade * flicker, 0.0, 1.0)
			if alpha <= 0.02:
				continue
			var pos: Vector2 = m["pos"]
			var rad: float = float(m["rad"])
			var is_hot: bool = bool(m["hot"])
			var tail_len: float = float(m.get("streak", 6.0)) * (0.75 + 0.25 * flicker)
			var tail_end := pos + Vector2(-float(m["vx"]) * 0.05, tail_len)
			# Soft warm ember tail + crisp incandescent core (organic cinder look)
			draw_line(pos, tail_end, Color(1.0, 0.42, 0.08, alpha * 0.28), rad * 1.4, true)
			draw_circle(pos, rad * 2.2, Color(1.0, 0.48, 0.10, alpha * 0.18))
			draw_circle(pos, rad * 1.25, Color(1.0, 0.70, 0.24, alpha * 0.44))
			var core_col := Color(1.0, 0.90, 0.56, alpha * 0.95) if not is_hot else Color(1.0, 0.98, 0.84, alpha)
			draw_circle(pos, rad * 0.65, core_col)
