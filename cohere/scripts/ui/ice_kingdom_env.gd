class_name IceKingdomEnv
extends Control

## Unified on-demand animated environment controller for all 8 Ice Kingdom themes:
## Frost Valley, Crystal Woods, Frozen Falls, Glacier Palace, Aurora Lake,
## Winter Bloom, Frost Dragon Realm, and Eternal Winter.
## Lazy-loads only active theme assets, adapts seasonal winter particles per biome,
## and suspends/releases resources cleanly on theme switch/pause.

const SHADER_PATH := "res://shaders/ice_kingdom_env.gdshader"
const PARTICLE_BUDGET := 24

const THEME_CONFIG := {
	"ice_frost_valley": {
		"mode": 0,
		"bg": "res://assets/textures/themes/ice_frost_valley.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_frost_valley_mask.png",
		"particle": "frost_valley",
		"game_dim": 0.24,
		"home_dim": 0.04,
	},
	"ice_crystal_woods": {
		"mode": 1,
		"bg": "res://assets/textures/themes/ice_crystal_woods.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_crystal_woods_mask.png",
		"particle": "crystal_woods",
		"game_dim": 0.20,
		"home_dim": 0.03,
	},
	"ice_glacier_palace": {
		"mode": 2,
		"bg": "res://assets/textures/themes/ice_glacier_palace.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_glacier_palace_mask.png",
		"particle": "glacier_palace",
		"game_dim": 0.20,
		"home_dim": 0.03,
	},
	"ice_frozen_falls": {
		"mode": 3,
		"bg": "res://assets/textures/themes/ice_frozen_falls.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_frozen_falls_mask.png",
		"particle": "frozen_falls",
		"game_dim": 0.22,
		"home_dim": 0.04,
	},
	"ice_aurora_lake": {
		"mode": 4,
		"bg": "res://assets/textures/themes/ice_aurora_lake.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_aurora_lake_mask.png",
		"particle": "aurora_lake",
		"game_dim": 0.18,
		"home_dim": 0.03,
	},
	"ice_winter_bloom": {
		"mode": 5,
		"bg": "res://assets/textures/themes/ice_winter_bloom.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_winter_bloom_mask.png",
		"particle": "winter_bloom",
		"game_dim": 0.20,
		"home_dim": 0.03,
	},
	"ice_frost_dragon": {
		"mode": 6,
		"bg": "res://assets/textures/themes/ice_frost_dragon.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_frost_dragon_mask.png",
		"particle": "frost_dragon",
		"game_dim": 0.18,
		"home_dim": 0.03,
	},
	"ice_eternal_winter": {
		"mode": 7,
		"bg": "res://assets/textures/themes/ice_eternal_winter.png",
		"mask": "res://assets/textures/themes/ice_masks/ice_eternal_winter_mask.png",
		"particle": "eternal_winter",
		"game_dim": 0.18,
		"home_dim": 0.03,
	},
}

var _env_rect: ColorRect
var _mat: ShaderMaterial
var _particles: _IceParticlesOverlay
var _active := false
var _bg_paused := false
var _active_theme_id := ""
var _elapsed := 0.0
var _base_tex_ref: Texture2D
var _mask_tex_ref: Texture2D
static var _shared_shader: Shader = null


static func supports_theme(theme_id: String) -> bool:
	return THEME_CONFIG.has(theme_id)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func _ensure_nodes() -> void:
	if _env_rect != null:
		return
	_env_rect = ColorRect.new()
	_env_rect.name = "IceKingdomShaderLayer"
	_env_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_env_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shared_shader == null:
		_shared_shader = load(SHADER_PATH) as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = _shared_shader
	_env_rect.material = _mat
	add_child(_env_rect)

	_particles = _IceParticlesOverlay.new()
	_particles.name = "IceBiomeParticlesLayer"
	_particles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_particles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_particles)


func activate(theme_id: String, screen_mode: String = "home") -> void:
	if not THEME_CONFIG.has(theme_id):
		deactivate(true)
		return
	_ensure_nodes()
	var cfg: Dictionary = THEME_CONFIG[theme_id]
	if _active_theme_id != theme_id or _base_tex_ref == null:
		_release_tex_refs()
		var bg_path: String = str(cfg["bg"])
		var mask_path: String = str(cfg["mask"])
		if ResourceLoader.exists(bg_path):
			_base_tex_ref = ResourceLoader.load(bg_path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		if ResourceLoader.exists(mask_path):
			_mask_tex_ref = ResourceLoader.load(mask_path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		_active_theme_id = theme_id

	if _mat != null:
		_mat.set_shader_parameter("base_tex", _base_tex_ref)
		_mat.set_shader_parameter("effect_mask_tex", _mask_tex_ref)
		_mat.set_shader_parameter("theme_mode", int(cfg["mode"]))
		set_scene_mode(screen_mode)
		_mat.set_shader_parameter("viewport_size", get_viewport_rect().size)
	_particles.configure(str(cfg["particle"]), PARTICLE_BUDGET, get_viewport_rect().size)
	_active = true
	visible = true
	set_process(not _bg_paused)


func set_scene_mode(screen_mode: String) -> void:
	if _mat == null or not THEME_CONFIG.has(_active_theme_id):
		return
	var cfg: Dictionary = THEME_CONFIG[_active_theme_id]
	var dim_v: float = float(cfg["game_dim"]) if screen_mode == "game" else float(cfg["home_dim"])
	_mat.set_shader_parameter("scene_dim", dim_v)


func deactivate(release_textures: bool = true) -> void:
	_active = false
	visible = false
	set_process(false)
	_active_theme_id = ""
	if release_textures:
		_release_tex_refs()
	if _particles != null:
		_particles.clear_particles()


func _release_tex_refs() -> void:
	if _mat != null:
		_mat.set_shader_parameter("base_tex", null)
		_mat.set_shader_parameter("effect_mask_tex", null)
	_base_tex_ref = null
	_mask_tex_ref = null


func is_active() -> bool:
	return _active


func get_active_theme_id() -> String:
	return _active_theme_id


func get_particle_count() -> int:
	return _particles.get_count() if _particles != null else 0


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
	if _particles != null:
		_particles.step(delta, _elapsed, get_viewport_rect().size)


class _IceParticlesOverlay extends Control:
	var _kind := "frost_valley"
	var _motes: Array[Dictionary] = []

	func get_count() -> int:
		return _motes.size()

	func clear_particles() -> void:
		_motes.clear()
		queue_redraw()

	func configure(kind: String, budget: int, vis: Vector2) -> void:
		if vis.x <= 1.0:
			vis = Vector2(540.0, 960.0)
		if _kind == kind and _motes.size() == budget:
			return
		_kind = kind
		_motes.clear()
		for _i in budget:
			_motes.append(_spawn(vis, true))
		queue_redraw()

	func _spawn(vis: Vector2, random_phase: bool) -> Dictionary:
		var x_f := randf()
		var y_f := randf()
		var vx := randf_range(-10.0, 12.0)
		var vy := randf_range(24.0, 48.0)
		var rad := randf_range(1.4, 2.8)
		var max_life := randf_range(4.2, 7.6)
		var sub := "snow"

		match _kind:
			"crystal_woods":
				var is_spark := randf() < 0.42
				if is_spark:
					sub = "sparkle"
					x_f = randf_range(0.05, 0.36) if randf() < 0.5 else randf_range(0.64, 0.95)
					y_f = randf_range(0.35, 0.95)
					vx = randf_range(-8.0, 8.0)
					vy = -randf_range(12.0, 26.0)
					rad = randf_range(1.6, 2.8)
					max_life = randf_range(2.4, 4.4)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.05, 0.92) if random_phase else randf_range(-0.04, 0.14)
					vy = randf_range(20.0, 40.0)
			"glacier_palace":
				var is_diamond := randf() < 0.46
				if is_diamond:
					sub = "sparkle"
					x_f = randf_range(0.05, 0.35) if randf() < 0.5 else randf_range(0.65, 0.95)
					y_f = randf_range(0.16, 0.88)
					vx = randf_range(-6.0, 6.0)
					vy = randf_range(-10.0, 14.0)
					rad = randf_range(1.5, 2.7)
					max_life = randf_range(2.2, 4.0)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vy = randf_range(18.0, 34.0)
			"frozen_falls":
				if randf() < 0.38:
					sub = "sparkle"
					x_f = randf_range(0.05, 0.34) if randf() < 0.5 else randf_range(0.66, 0.95)
					y_f = randf_range(0.42, 0.92)
					vx = randf_range(-10.0, 10.0)
					vy = -randf_range(12.0, 28.0)
					rad = randf_range(1.4, 2.5)
					max_life = randf_range(2.4, 4.2)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vy = randf_range(24.0, 44.0)
			"aurora_lake":
				if randf() < 0.40:
					sub = "aurora_mote"
					x_f = randf_range(0.05, 0.95)
					y_f = randf_range(0.06, 0.42) if randf() < 0.6 else randf_range(0.72, 0.95)
					vx = randf_range(-10.0, 12.0)
					vy = randf_range(-8.0, 8.0)
					rad = randf_range(1.6, 2.9)
					max_life = randf_range(3.0, 5.4)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vy = randf_range(16.0, 30.0)
			"winter_bloom":
				if randf() < 0.48:
					sub = "petal"
					x_f = randf_range(0.05, 0.35) if randf() < 0.5 else randf_range(0.65, 0.95)
					y_f = randf_range(0.18, 0.92) if random_phase else randf_range(0.10, 0.34)
					vx = randf_range(-12.0, 12.0)
					vy = randf_range(14.0, 28.0)
					rad = randf_range(3.4, 5.6)
					max_life = randf_range(3.6, 6.2)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vy = randf_range(18.0, 32.0)
			"frost_dragon":
				if randf() < 0.42:
					sub = "sparkle"
					x_f = randf_range(0.05, 0.34) if randf() < 0.5 else randf_range(0.66, 0.95)
					y_f = randf_range(0.32, 0.94) if random_phase else randf_range(0.55, 0.94)
					vx = randf_range(8.0, 24.0)
					vy = -randf_range(22.0, 44.0)
					rad = randf_range(1.6, 2.8)
					max_life = randf_range(2.4, 4.4)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vx = randf_range(14.0, 32.0)
					vy = randf_range(22.0, 40.0)
			"eternal_winter":
				if randf() < 0.50:
					sub = "aurora_mote" if randf() < 0.5 else "sparkle"
					x_f = randf_range(0.04, 0.36) if randf() < 0.5 else randf_range(0.64, 0.96)
					y_f = randf_range(0.12, 0.94)
					vx = randf_range(-10.0, 10.0)
					vy = randf_range(-16.0, 14.0)
					rad = randf_range(1.6, 3.0)
					max_life = randf_range(2.8, 5.0)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.12)
					vy = randf_range(16.0, 32.0)
			_:
				# Frost Valley: slow gentle snowfall + occasional icy cliff glint
				if randf() < 0.25:
					sub = "sparkle"
					x_f = randf_range(0.05, 0.32) if randf() < 0.5 else randf_range(0.68, 0.95)
					y_f = randf_range(0.30, 0.90)
					vy = -randf_range(8.0, 18.0)
					rad = randf_range(1.5, 2.6)
					max_life = randf_range(2.2, 3.8)
				else:
					x_f = randf_range(0.04, 0.96)
					y_f = randf_range(0.04, 0.92) if random_phase else randf_range(-0.04, 0.10)
					vx = randf_range(-10.0, 14.0)
					vy = randf_range(22.0, 42.0)

		return {
			"pos": Vector2(x_f * vis.x, y_f * vis.y),
			"vx": vx,
			"vy": vy,
			"sway_f": randf_range(1.0, 2.1),
			"sway_a": randf_range(8.0, 18.0),
			"phase": randf_range(0.0, TAU),
			"rad": rad,
			"life": randf_range(0.0, max_life * 0.7) if random_phase else 0.0,
			"max_life": max_life,
			"sub": sub,
		}

	func step(delta: float, t: float, vis: Vector2) -> void:
		if vis.x <= 1.0:
			vis = Vector2(540.0, 960.0)
		for i in _motes.size():
			var m: Dictionary = _motes[i]
			m["life"] = float(m["life"]) + delta
			var pos: Vector2 = m["pos"]
			if float(m["life"]) >= float(m["max_life"]) or pos.y < -20.0 or pos.y > vis.y + 20.0 or pos.x < -25.0 or pos.x > vis.x + 25.0:
				_motes[i] = _spawn(vis, false)
				continue
			var sway_vx: float = float(m["vx"]) + sin(t * float(m["sway_f"]) + float(m["phase"])) * float(m["sway_a"])
			m["pos"] = pos + Vector2(sway_vx, float(m["vy"])) * delta
		queue_redraw()

	func _draw() -> void:
		for m in _motes:
			var p := clampf(float(m["life"]) / maxf(float(m["max_life"]), 0.1), 0.0, 1.0)
			var fade := sin(p * PI)
			var flick := 0.65 + 0.35 * sin(float(m["phase"]) + p * 16.0)
			var alpha := clampf(fade * flick, 0.0, 1.0)
			if alpha <= 0.02:
				continue
			var pos: Vector2 = m["pos"]
			var rad: float = float(m["rad"])
			var sub: String = str(m["sub"])
			if sub == "sparkle":
				draw_circle(pos, rad * 2.0, Color(0.45, 0.90, 1.0, alpha * 0.22))
				draw_line(pos - Vector2(rad * 1.9, 0.0), pos + Vector2(rad * 1.9, 0.0), Color(0.86, 0.98, 1.0, alpha * 0.85), 1.0, true)
				draw_line(pos - Vector2(0.0, rad * 1.9), pos + Vector2(0.0, rad * 1.9), Color(0.86, 0.98, 1.0, alpha * 0.85), 1.0, true)
				draw_circle(pos, rad * 0.55, Color(1.0, 1.0, 1.0, alpha * 0.95))
			elif sub == "aurora_mote":
				var a_col := Color(0.45, 0.96, 0.84, alpha * 0.24) if fmod(float(m["phase"]), 2.0) < 1.0 else Color(0.76, 0.62, 1.0, alpha * 0.24)
				draw_circle(pos, rad * 2.2, a_col)
				draw_circle(pos, rad * 0.72, Color(0.92, 0.99, 1.0, alpha * 0.90))
			elif sub == "petal":
				var ang: float = sin(float(m["phase"]) + p * 8.0) * 0.7
				var d := Vector2(cos(ang), sin(ang))
				var n := Vector2(-d.y, d.x)
				var pts := PackedVector2Array([pos - d * rad, pos + n * (rad * 0.52), pos + d * rad, pos - n * (rad * 0.52)])
				draw_colored_polygon(pts, Color(0.82, 0.78, 1.0, alpha * 0.65))
				draw_circle(pos, rad * 0.42, Color(0.92, 0.99, 1.0, alpha * 0.75))
			else:
				draw_circle(pos, rad * 1.8, Color(0.65, 0.92, 1.0, alpha * 0.18))
				draw_circle(pos, rad * 0.72, Color(0.95, 0.99, 1.0, alpha * 0.82))
