class_name FireKingdomEnv
extends Control

## Unified on-demand animated environment controller for the 7 Fire Kingdom expansion themes:
## Molten Caverns, Crimson Dunes, Phoenix Temple, Obsidian Fortress,
## Blazing Forest, Dragon's Summit, and Eternal Sun.
## Preserves Ember Valley (`EmberValleyEnv`) untouched, lazy-loads only active theme assets,
## adapts ambient particle species per biome, and suspends/releases resources on switch/pause.

const SHADER_PATH := "res://shaders/fire_kingdom_env.gdshader"
const PARTICLE_BUDGET := 24

const THEME_CONFIG := {
	"fire_molten_caverns": {
		"mode": 0,
		"bg": "res://assets/textures/themes/fire_molten_caverns.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_molten_caverns_mask.png",
		"particle": "caverns",
		"game_dim": 0.20,
		"home_dim": 0.04,
	},
	"fire_crimson_dunes": {
		"mode": 1,
		"bg": "res://assets/textures/themes/fire_crimson_dunes.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_crimson_dunes_mask.png",
		"particle": "dunes",
		"game_dim": 0.24,
		"home_dim": 0.05,
	},
	"fire_phoenix_temple": {
		"mode": 2,
		"bg": "res://assets/textures/themes/fire_phoenix_temple.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_phoenix_temple_mask.png",
		"particle": "temple",
		"game_dim": 0.20,
		"home_dim": 0.04,
	},
	"fire_obsidian_fortress": {
		"mode": 3,
		"bg": "res://assets/textures/themes/fire_obsidian_fortress.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_obsidian_fortress_mask.png",
		"particle": "fortress",
		"game_dim": 0.18,
		"home_dim": 0.03,
	},
	"fire_blazing_forest": {
		"mode": 4,
		"bg": "res://assets/textures/themes/fire_blazing_forest.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_blazing_forest_mask.png",
		"particle": "forest",
		"game_dim": 0.22,
		"home_dim": 0.04,
	},
	"fire_dragon_summit": {
		"mode": 5,
		"bg": "res://assets/textures/themes/fire_dragon_summit.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_dragon_summit_mask.png",
		"particle": "summit",
		"game_dim": 0.18,
		"home_dim": 0.03,
	},
	"fire_eternal_sun": {
		"mode": 6,
		"bg": "res://assets/textures/themes/fire_eternal_sun.png",
		"mask": "res://assets/textures/themes/fire_masks/fire_eternal_sun_mask.png",
		"particle": "sun",
		"game_dim": 0.24,
		"home_dim": 0.05,
	},
}

var _env_rect: ColorRect
var _mat: ShaderMaterial
var _particles: _BiomeParticlesOverlay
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
	_env_rect.name = "FireKingdomShaderLayer"
	_env_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_env_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shared_shader == null:
		_shared_shader = load(SHADER_PATH) as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = _shared_shader
	_env_rect.material = _mat
	add_child(_env_rect)

	_particles = _BiomeParticlesOverlay.new()
	_particles.name = "FireBiomeParticlesLayer"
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


class _BiomeParticlesOverlay extends Control:
	var _kind := "caverns"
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
		var vx := 0.0
		var vy := -45.0
		var rad := randf_range(1.1, 2.2)
		var max_life := randf_range(2.6, 5.2)

		match _kind:
			"dunes":
				# Wind-swept glowing desert dust & warm sparks drifting right across dunes
				x_f = randf_range(0.0, 0.95) if random_phase else randf_range(-0.08, 0.08)
				y_f = randf_range(0.45, 0.96)
				vx = randf_range(52.0, 108.0)
				vy = randf_range(-16.0, 6.0)
				rad = randf_range(1.0, 2.0)
				max_life = randf_range(3.2, 6.0)
			"temple":
				# Sacred floating & gently descending golden phoenix feathers + brazier sparks
				var is_feather := randf() < 0.45
				x_f = randf_range(0.06, 0.34) if randf() < 0.5 else randf_range(0.66, 0.94)
				y_f = randf_range(0.18, 0.88) if random_phase else (randf_range(0.14, 0.38) if is_feather else randf_range(0.55, 0.88))
				vx = randf_range(-10.0, 10.0)
				vy = randf_range(16.0, 32.0) if is_feather else -randf_range(28.0, 56.0)
				return {
					"pos": Vector2(x_f * vis.x, y_f * vis.y),
					"vx": vx,
					"vy": vy,
					"sway_f": randf_range(1.3, 2.5),
					"sway_a": randf_range(12.0, 26.0) if is_feather else randf_range(5.0, 14.0),
					"phase": randf_range(0.0, TAU),
					"rad": randf_range(5.5, 9.0) if is_feather else randf_range(1.1, 2.0),
					"life": randf_range(0.0, 3.8) if random_phase else 0.0,
					"max_life": randf_range(4.2, 7.2) if is_feather else randf_range(2.4, 4.4),
					"sub": "feather" if is_feather else "spark",
				}
			"forest":
				# Luminous golden fireflies + drifting glowing autumn leaves in forest glade
				var is_leaf := randf() < 0.35
				x_f = randf_range(0.05, 0.95)
				y_f = randf_range(0.22, 0.94) if random_phase else (randf_range(0.08, 0.28) if is_leaf else randf_range(0.52, 0.94))
				vx = randf_range(-18.0, 24.0) if is_leaf else randf_range(-14.0, 14.0)
				vy = randf_range(22.0, 42.0) if is_leaf else randf_range(-18.0, 14.0)
				return {
					"pos": Vector2(x_f * vis.x, y_f * vis.y),
					"vx": vx,
					"vy": vy,
					"sway_f": randf_range(1.4, 2.8),
					"sway_a": randf_range(14.0, 28.0),
					"phase": randf_range(0.0, TAU),
					"rad": randf_range(4.0, 6.8) if is_leaf else randf_range(1.4, 2.5),
					"life": randf_range(0.0, 3.6) if random_phase else 0.0,
					"max_life": randf_range(4.0, 6.8),
					"sub": "leaf" if is_leaf else "firefly",
				}
			"sun":
				# Ascending celestial solar motes & shimmering 4-point star sparkles
				x_f = randf_range(0.04, 0.36) if randf() < 0.5 else randf_range(0.64, 0.96)
				y_f = randf_range(0.24, 0.96) if random_phase else randf_range(0.60, 0.96)
				vx = randf_range(-8.0, 8.0)
				vy = -randf_range(22.0, 46.0)
				rad = randf_range(1.5, 2.8)
				return {
					"pos": Vector2(x_f * vis.x, y_f * vis.y),
					"vx": vx,
					"vy": vy,
					"sway_f": randf_range(1.2, 2.2),
					"sway_a": randf_range(6.0, 16.0),
					"phase": randf_range(0.0, TAU),
					"rad": rad,
					"life": randf_range(0.0, 3.4) if random_phase else 0.0,
					"max_life": randf_range(3.2, 5.6),
					"sub": "star" if randf() < 0.45 else "spark",
				}
			_:
				# Caverns, Fortress, Summit: rising edge volcanic cinders/sparks along cliffs & pools
				x_f = randf_range(0.04, 0.30) if randf() < 0.5 else randf_range(0.70, 0.96)
				y_f = randf_range(0.32, 0.96) if random_phase else randf_range(0.70, 0.98)
				vx = randf_range(-10.0, 12.0) if _kind != "summit" else randf_range(6.0, 26.0)
				vy = -randf_range(32.0, 74.0)
				rad = randf_range(1.0, 2.2)

		return {
			"pos": Vector2(x_f * vis.x, y_f * vis.y),
			"vx": vx,
			"vy": vy,
			"sway_f": randf_range(1.6, 3.2),
			"sway_a": randf_range(6.0, 18.0),
			"phase": randf_range(0.0, TAU),
			"rad": rad,
			"life": randf_range(0.0, 3.2) if random_phase else 0.0,
			"max_life": max_life,
			"sub": "spark",
		}

	func step(delta: float, t: float, vis: Vector2) -> void:
		if vis.x <= 1.0:
			vis = Vector2(540.0, 960.0)
		for i in _motes.size():
			var m: Dictionary = _motes[i]
			m["life"] = float(m["life"]) + delta
			var pos: Vector2 = m["pos"]
			if float(m["life"]) >= float(m["max_life"]) or pos.y < -20.0 or pos.y > vis.y + 20.0 or pos.x < -30.0 or pos.x > vis.x + 30.0:
				_motes[i] = _spawn(vis, false)
				continue
			var sway_vx: float = float(m["vx"]) + sin(t * float(m["sway_f"]) + float(m["phase"])) * float(m["sway_a"])
			var sway_vy: float = float(m["vy"])
			if str(m["sub"]) == "firefly":
				sway_vy += cos(t * float(m["sway_f"]) * 0.85 + float(m["phase"])) * 14.0
			m["pos"] = pos + Vector2(sway_vx, sway_vy) * delta
		queue_redraw()

	func _draw() -> void:
		for m in _motes:
			var p := clampf(float(m["life"]) / maxf(float(m["max_life"]), 0.1), 0.0, 1.0)
			var fade := sin(p * PI)
			var flick := 0.65 + 0.35 * sin(float(m["phase"]) + p * 20.0)
			var alpha := clampf(fade * flick, 0.0, 1.0)
			if alpha <= 0.02:
				continue
			var pos: Vector2 = m["pos"]
			var rad: float = float(m["rad"])
			var sub: String = str(m["sub"])
			if sub == "feather":
				var ang: float = sin(float(m["phase"]) + p * 7.5) * 0.65
				var dir := Vector2(cos(ang), sin(ang))
				var perp := Vector2(-dir.y, dir.x)
				var tip_a := pos - dir * rad
				var tip_b := pos + dir * rad
				var mid_l := pos + perp * (rad * 0.30)
				var mid_r := pos - perp * (rad * 0.30)
				draw_colored_polygon(PackedVector2Array([tip_a, mid_l, tip_b, mid_r]), Color(1.0, 0.82, 0.34, alpha * 0.72))
				draw_line(tip_a, tip_b, Color(1.0, 0.96, 0.76, alpha * 0.92), 1.3, true)
			elif sub == "leaf":
				var ang_l: float = sin(float(m["phase"]) + p * 9.0) * 0.85
				var d := Vector2(cos(ang_l), sin(ang_l))
				var n := Vector2(-d.y, d.x)
				var pts := PackedVector2Array([pos - d * rad, pos + n * (rad * 0.48), pos + d * rad, pos - n * (rad * 0.48)])
				draw_colored_polygon(pts, Color(0.98, 0.56, 0.14, alpha * 0.78))
				draw_circle(pos, rad * 0.45, Color(1.0, 0.84, 0.34, alpha * 0.35))
			elif sub == "star":
				draw_circle(pos, rad * 2.1, Color(1.0, 0.88, 0.46, alpha * 0.20))
				draw_line(pos - Vector2(rad * 2.0, 0.0), pos + Vector2(rad * 2.0, 0.0), Color(1.0, 0.95, 0.74, alpha * 0.85), 1.1, true)
				draw_line(pos - Vector2(0.0, rad * 2.0), pos + Vector2(0.0, rad * 2.0), Color(1.0, 0.95, 0.74, alpha * 0.85), 1.1, true)
				draw_circle(pos, rad * 0.65, Color(1.0, 0.98, 0.88, alpha))
			elif sub == "firefly":
				draw_circle(pos, rad * 2.4, Color(1.0, 0.72, 0.20, alpha * 0.22))
				draw_circle(pos, rad * 1.1, Color(1.0, 0.92, 0.48, alpha * 0.85))
			else:
				var tail := pos + Vector2(-float(m["vx"]) * 0.045, maxf(-float(m["vy"]) * 0.09, 4.0))
				draw_line(pos, tail, Color(1.0, 0.48, 0.12, alpha * 0.28), rad * 1.3, true)
				draw_circle(pos, rad * 2.0, Color(1.0, 0.52, 0.12, alpha * 0.18))
				draw_circle(pos, rad * 0.68, Color(1.0, 0.94, 0.74, alpha * 0.95))
