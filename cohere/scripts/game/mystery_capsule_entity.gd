class_name MysteryCapsuleEntity
extends Node2D

## Physical & animated Elemental Mystery Capsule housing 2 or 3 hidden word objects.
## Displays kingdom-specific 3D artwork (Ocean Mystery Seashell, Fire Phoenix Egg,
## Ice Frozen Crystal, Heaven Celestial Lotus), a large readable countdown numeral,
## a compact nested-word count indicator (2 or 3 mini-orbs), and animated magical energy.
## Participates naturally in gravity, soft bounces, and free dragging without merging.

const CAPSULE_SHADER := preload("res://shaders/mystery_capsule.gdshader")
const TEX_BY_KINGDOM := {
	"ocean": "res://assets/textures/capsules/capsule_ocean_shell.png",
	"fire": "res://assets/textures/capsules/capsule_fire_phoenix_egg.png",
	"ice": "res://assets/textures/capsules/capsule_ice_crystal.png",
	"heaven": "res://assets/textures/capsules/capsule_heaven_lotus.png",
}

static var _tex_cache: Dictionary = {}

var capsule_id: String = "capsule_1"
var bubble_id: int = 80001
var required_count: int = 1
var remaining_count: int = 1
var word_count: int = 2
var opened: bool = false
var kingdom_id: int = 0
var kingdom_name: String = "ocean"
var _explicit_kingdom: String = ""

var velocity := Vector2.ZERO
var radius: float = 54.0
var is_dragging: bool = false
var is_returning: bool = false
var is_transforming: bool = false
var has_entered_board: bool = false
var is_sleeping: bool = false
var is_supported: bool = false
var calm_frames: int = 0
var prev_stable_pos := Vector2.ZERO

var _visual_root: Node2D
var _sprite_rect: ColorRect
var _mat: ShaderMaterial
var _count_root: Node2D
var _count_pill: PanelContainer
var _count_lbl: Label
var _contents_root: Node2D
var _contents_pill: PanelContainer
var _contents_dots: Array[Panel] = []
var _contents_lbl: Label

var _drag_tween: Tween
var _return_tween: Tween
var _punch_tween: Tween
var _pulse_tween: Tween
var _reject_tween: Tween
var _open_tween: Tween
var _elast_axis := Vector2.DOWN
var _elast_strain: float = 0.0
var _elast_vel: float = 0.0
var _tutorial_focus: bool = false


func _ready() -> void:
	_ensure_visuals()


func _exit_tree() -> void:
	cancel_active_tweens()


static func load_capsule_texture(kingdom: String) -> Texture2D:
	var k := kingdom if TEX_BY_KINGDOM.has(kingdom) else "ocean"
	if _tex_cache.has(k) and _tex_cache[k] != null:
		return _tex_cache[k] as Texture2D
	var path: String = str(TEX_BY_KINGDOM[k])
	if ResourceLoader.exists(path):
		var tex := ResourceLoader.load(path) as Texture2D
		if tex != null:
			_tex_cache[k] = tex
			return tex
	return null


func setup(cap_data: Dictionary, base_r: float, theme_id: String) -> void:
	capsule_id = str(cap_data.get("id", "capsule_1"))
	required_count = maxi(int(cap_data.get("required", cap_data.get("required_categories", 1))), 1)
	remaining_count = clampi(int(cap_data.get("remaining", required_count)), 0, required_count)
	var words_v: Variant = cap_data.get("words", PackedStringArray())
	var wc := 2
	if words_v is PackedStringArray:
		wc = (words_v as PackedStringArray).size()
	elif words_v is Array:
		wc = (words_v as Array).size()
	word_count = clampi(wc, 2, 3)
	opened = bool(cap_data.get("opened", false)) or remaining_count <= 0
	_explicit_kingdom = str(cap_data.get("kingdom", ""))
	radius = clampf(base_r * 1.18, 40.0, 98.0)

	_ensure_visuals()
	_apply_theme_identity(theme_id)
	_layout_geometry()
	_sync_visual_state()
	wake()


func refresh_for_theme(theme_id: String) -> void:
	_ensure_visuals()
	_apply_theme_identity(theme_id)
	_sync_visual_state()


func _apply_theme_identity(theme_id: String) -> void:
	var k := _explicit_kingdom
	if not (k in ["ocean", "fire", "ice", "heaven"]):
		var t := ThemeCatalog.get_theme(theme_id)
		k = str(t.get("kingdom", "ocean"))
	kingdom_name = k
	match k:
		"fire":
			kingdom_id = 1
		"ice":
			kingdom_id = 2
		"heaven":
			kingdom_id = 3
		_:
			kingdom_id = 0
	if _mat != null:
		var tex := load_capsule_texture(kingdom_name)
		if tex != null:
			_mat.set_shader_parameter("sprite_tex", tex)
		_mat.set_shader_parameter("kingdom_id", kingdom_id)
	_apply_badge_palettes()


func _ensure_visuals() -> void:
	if _visual_root == null:
		_visual_root = Node2D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _sprite_rect == null:
		_sprite_rect = ColorRect.new()
		_sprite_rect.name = "CapsuleSpriteRect"
		_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sprite_rect.z_index = 1
		_mat = ShaderMaterial.new()
		_mat.shader = CAPSULE_SHADER
		_sprite_rect.material = _mat
		_visual_root.add_child(_sprite_rect)

	if _count_root == null:
		_count_root = Node2D.new()
		_count_root.name = "CapsuleCountdownRoot"
		_count_root.z_index = 4
		_visual_root.add_child(_count_root)

		_count_pill = PanelContainer.new()
		_count_pill.name = "CapsuleCountdownPill"
		_count_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_pill.custom_minimum_size = Vector2(40.0, 38.0)
		_count_root.add_child(_count_pill)

		_count_lbl = Label.new()
		_count_lbl.name = "CapsuleCountdownLabel"
		_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_lbl.add_theme_font_override("font", UITheme.get_rounded_font(800))
		_count_lbl.add_theme_font_size_override("font_size", 24)
		_count_lbl.add_theme_color_override("font_color", Color.WHITE)
		_count_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.16, 0.98))
		_count_lbl.add_theme_constant_override("outline_size", 6)
		_count_pill.add_child(_count_lbl)

	if _contents_root == null:
		_contents_root = Node2D.new()
		_contents_root.name = "CapsuleContentsRoot"
		_contents_root.z_index = 5
		_visual_root.add_child(_contents_root)

		_contents_pill = PanelContainer.new()
		_contents_pill.name = "CapsuleContentsPill"
		_contents_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_contents_root.add_child(_contents_pill)

		var hbox := HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 3)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_contents_pill.add_child(hbox)

		_contents_dots.clear()
		for _i in 3:
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(7.0, 7.0)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hbox.add_child(dot)
			_contents_dots.append(dot)

		_contents_lbl = Label.new()
		_contents_lbl.name = "CapsuleWordCountLabel"
		_contents_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_contents_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_contents_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_contents_lbl.add_theme_font_override("font", UITheme.get_rounded_font(800))
		_contents_lbl.add_theme_font_size_override("font_size", 11)
		_contents_lbl.add_theme_color_override("font_color", Color.WHITE)
		_contents_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.14, 0.96))
		_contents_lbl.add_theme_constant_override("outline_size", 3)
		hbox.add_child(_contents_lbl)


func _layout_geometry() -> void:
	var quad_size: float = radius * 2.42
	_sprite_rect.size = Vector2(quad_size, quad_size)
	_sprite_rect.position = -_sprite_rect.size * 0.5

	var b_sc: float = clampf(radius / 54.0, 0.72, 1.32)
	_count_root.position = Vector2(0.0, radius * 0.12)
	_count_root.scale = Vector2(b_sc, b_sc)
	_count_pill.position = Vector2(-20.0, -19.0)
	_count_pill.pivot_offset = Vector2(20.0, 19.0)

	_contents_root.position = Vector2(radius * 0.44, -radius * 0.62)
	_contents_root.scale = Vector2(b_sc * 0.95, b_sc * 0.95)
	_contents_pill.position = Vector2(-22.0, -10.0)


func _apply_badge_palettes() -> void:
	if _count_pill == null or _contents_pill == null:
		return
	var fill := Color(0.03, 0.25, 0.38, 0.90)
	var border := Color("#66F2EA")
	var dot_fill := Color("#8CFFF8")
	match kingdom_id:
		1:
			fill = Color(0.28, 0.07, 0.05, 0.92)
			border = Color("#FFB048")
			dot_fill = Color("#FFD478")
		2:
			fill = Color(0.07, 0.24, 0.44, 0.92)
			border = Color("#9CF2FF")
			dot_fill = Color("#D8FAFF")
		3:
			fill = Color(0.26, 0.20, 0.42, 0.92)
			border = Color("#FFE07D")
			dot_fill = Color("#FFF4C2")
		_:
			pass
	_count_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(fill, border, 19, 2, 4))
	_contents_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(fill, border, 10, 1, 2))
	var dot_sb := UITheme.make_panel_style(dot_fill, border, 4, 1, 0)
	for i in range(_contents_dots.size()):
		var dot := _contents_dots[i]
		dot.visible = i < word_count
		dot.add_theme_stylebox_override("panel", dot_sb)
	if _contents_lbl != null:
		_contents_lbl.text = "%d" % word_count


func _crack_for_counts() -> float:
	if opened or remaining_count <= 0:
		return 0.92
	if remaining_count >= required_count:
		return 0.0
	return clampf(1.0 - float(remaining_count) / float(maxi(required_count, 1)), 0.0, 0.88)


func _glow_for_counts() -> float:
	if opened or remaining_count <= 0:
		return 1.0
	var prog := 1.0 - float(remaining_count) / float(maxi(required_count, 1))
	return clampf(0.32 + prog * 0.56 + (0.18 if remaining_count == 1 else 0.0), 0.30, 1.0)


func _sync_visual_state() -> void:
	if _mat != null:
		_mat.set_shader_parameter("kingdom_id", kingdom_id)
		_mat.set_shader_parameter("crack_level", _crack_for_counts())
		_mat.set_shader_parameter("open_progress", 1.0 if (opened and not is_transforming) else 0.0)
		_mat.set_shader_parameter("glow_intensity", _glow_for_counts())
		_mat.set_shader_parameter("tutorial_focus", 1.0 if _tutorial_focus else 0.0)
	if _count_lbl != null:
		_count_lbl.text = str(remaining_count)
	for i in range(_contents_dots.size()):
		_contents_dots[i].visible = i < word_count
	if _contents_lbl != null:
		_contents_lbl.text = "%d" % word_count
	visible = not opened or is_transforming


func set_tutorial_focus(active: bool) -> void:
	_tutorial_focus = active
	if _mat != null:
		_mat.set_shader_parameter("tutorial_focus", 1.0 if active else 0.0)


func wake() -> void:
	is_sleeping = false
	calm_frames = 0


func get_mass() -> float:
	return 1.35


func is_interactable() -> bool:
	# Mystery capsules NEVER merge with word bubbles
	return false


func is_draggable() -> bool:
	return not opened and not is_transforming and not is_returning


func set_dragging(dragging: bool) -> void:
	is_dragging = dragging
	z_index = 46 if dragging else 2
	if dragging:
		_elast_strain = 0.0
		_elast_vel = 0.0
	_kill_tween(_drag_tween)
	_drag_tween = create_tween()
	_drag_tween.tween_property(self, "scale", Vector2.ONE * (1.06 if dragging else 1.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func release_free(release_velocity: Vector2) -> void:
	is_dragging = false
	is_returning = false
	z_index = 2
	velocity = release_velocity
	has_entered_board = true
	wake()
	_kill_tween(_drag_tween)
	_drag_tween = create_tween()
	_drag_tween.tween_property(self, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_return_to_pos(target_pos: Vector2, duration: float, on_finished: Callable) -> void:
	is_dragging = false
	is_returning = true
	velocity = Vector2.ZERO
	z_index = 42
	_kill_tween(_drag_tween)
	_kill_tween(_return_tween)
	_return_tween = create_tween().set_parallel(true)
	_return_tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, "scale", Vector2.ONE, duration)
	_return_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			position = target_pos
			scale = Vector2.ONE
			z_index = 2
			velocity = Vector2.ZERO
			is_returning = false
		if on_finished.is_valid():
			on_finished.call()
	)


func apply_impact_deformation(world_normal: Vector2, impact_speed: float) -> void:
	if is_dragging or is_returning or is_transforming or impact_speed < AnimationConfig.IMPACT_DEFORM_MIN_SPEED:
		return
	var norm_dir: Vector2 = world_normal.normalized() if world_normal.length_squared() > 0.0001 else Vector2.DOWN
	var t_norm: float = clampf((impact_speed - AnimationConfig.IMPACT_DEFORM_MIN_SPEED) / (AnimationConfig.IMPACT_DEFORM_MAX_SPEED - AnimationConfig.IMPACT_DEFORM_MIN_SPEED), 0.0, 1.0)
	var peak_strain: float = clampf(0.02 + pow(t_norm, 0.72) * 0.11, 0.0, 0.13)
	_elast_axis = norm_dir
	_elast_vel = clampf(_elast_vel + peak_strain * 28.0, -4.0, 4.5)


func play_rejected_shake() -> void:
	_ensure_visuals()
	_kill_tween(_reject_tween)
	_kill_tween(_pulse_tween)
	if _mat != null:
		_mat.set_shader_parameter("hit_flash", 1.0)
		_pulse_tween = create_tween()
		_pulse_tween.tween_method(_set_mat_float.bind("hit_flash"), 1.0, 0.0, 0.28)
	_reject_tween = create_tween()
	for dx in [-5.0, 5.0, -3.5, 3.5, 0.0]:
		_reject_tween.tween_property(_visual_root, "position:x", dx, 0.036)
	var ptw := create_tween()
	ptw.tween_property(_count_pill, "scale", Vector2(1.24, 1.24), 0.08)
	ptw.tween_property(_count_pill, "scale", Vector2.ONE, 0.14)


func play_nudge_bounce() -> void:
	if _visual_root == null:
		return
	_kill_tween(_punch_tween)
	_visual_root.scale = Vector2(1.07, 0.94)
	_punch_tween = create_tween()
	_punch_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _mat != null:
		_kill_tween(_pulse_tween)
		_mat.set_shader_parameter("hit_flash", 0.45)
		_pulse_tween = create_tween()
		_pulse_tween.tween_method(_set_mat_float.bind("hit_flash"), 0.45, 0.0, 0.22)


func play_countdown_step(from_count: int, to_count: int) -> void:
	_ensure_visuals()
	remaining_count = maxi(to_count, 0)
	opened = remaining_count <= 0

	_kill_tween(_pulse_tween)
	if _mat != null:
		_mat.set_shader_parameter("hit_flash", 0.85)
		_pulse_tween = create_tween().set_parallel(true)
		_pulse_tween.tween_method(_set_mat_float.bind("hit_flash"), 0.85, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pulse_tween.tween_method(_set_mat_float.bind("crack_level"), _get_mat_float("crack_level", 0.0), _crack_for_counts(), 0.28)
		_pulse_tween.tween_method(_set_mat_float.bind("glow_intensity"), _get_mat_float("glow_intensity", 0.35), _glow_for_counts(), 0.32)

	if _count_lbl != null:
		_count_lbl.text = str(from_count)
	var btw := create_tween()
	btw.tween_property(_count_pill, "scale", Vector2(1.34, 1.34), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	btw.tween_callback(func() -> void:
		if is_instance_valid(self) and _count_lbl != null:
			_count_lbl.text = str(remaining_count)
	)
	btw.tween_property(_count_pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	play_nudge_bounce()


func play_open_sequence(particles_mgr: ParticleManager, on_release_words: Callable = Callable(), on_finished: Callable = Callable()) -> void:
	_ensure_visuals()
	opened = true
	is_transforming = true
	is_dragging = false
	is_returning = false
	velocity = Vector2.ZERO
	z_index = 48
	set_tutorial_focus(false)

	if _count_lbl != null:
		_count_lbl.text = "0"

	_kill_tween(_open_tween)
	_open_tween = create_tween()
	_open_tween.tween_property(_count_pill, "scale", Vector2(1.32, 1.32), 0.07)
	_open_tween.parallel().tween_property(_count_root, "modulate:a", 0.0, 0.14)
	_open_tween.parallel().tween_property(_contents_root, "modulate:a", 0.0, 0.14)
	if _mat != null:
		_open_tween.parallel().tween_method(_set_mat_float.bind("crack_level"), _get_mat_float("crack_level", 0.0), 1.0, 0.15)
		_open_tween.parallel().tween_method(_set_mat_float.bind("glow_intensity"), _get_mat_float("glow_intensity", 0.5), 1.0, 0.15)
	_open_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_open_tween.tween_callback(func() -> void:
		if not is_instance_valid(self):
			return
		if particles_mgr != null:
			particles_mgr.spawn_capsule_open(position, radius, kingdom_name)
		var hm := get_node_or_null("/root/HapticManager")
		if hm != null:
			hm.call("pulse_pop")
		if on_release_words.is_valid():
			on_release_words.call()
	)

	if _mat != null:
		_open_tween.tween_method(_set_mat_float.bind("open_progress"), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_open_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.32, 1.32), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_open_tween.parallel().tween_property(_visual_root, "modulate:a", 0.0, 0.32)
	_open_tween.tween_callback(func() -> void:
		if is_instance_valid(self):
			visible = false
			is_transforming = false
			queue_free()
		if on_finished.is_valid():
			on_finished.call()
	)


func _process(delta: float) -> void:
	if _visual_root == null or is_transforming or opened:
		return
	if absf(_elast_strain) > 0.0005 or absf(_elast_vel) > 0.0005:
		var accel: float = -AnimationConfig.ELASTIC_SPRING_STIFFNESS * _elast_strain - AnimationConfig.ELASTIC_SPRING_DAMPING * _elast_vel
		_elast_vel += accel * delta
		_elast_strain += _elast_vel * delta
		var s_squash: float = clampf(_elast_strain, -0.14, 0.14)
		var sx: float = 1.0 + s_squash * (1.0 if absf(_elast_axis.y) >= absf(_elast_axis.x) else -1.0)
		var sy: float = 1.0 - s_squash * (1.0 if absf(_elast_axis.y) >= absf(_elast_axis.x) else -1.0)
		if _punch_tween == null or not _punch_tween.is_valid():
			_visual_root.scale = Vector2(sx, sy)


func cancel_active_tweens() -> void:
	for tw in [_drag_tween, _return_tween, _punch_tween, _pulse_tween, _reject_tween, _open_tween]:
		_kill_tween(tw)
	if _visual_root != null:
		_visual_root.scale = Vector2.ONE
		_visual_root.position = Vector2.ZERO
		_visual_root.modulate.a = 1.0


func set_hammer_dim(dimmed: bool) -> void:
	if opened or is_transforming:
		return
	modulate = Color(0.66, 0.68, 0.78, 0.88) if dimmed else Color.WHITE


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _set_mat_float(val: float, param: String) -> void:
	if _mat != null:
		_mat.set_shader_parameter(param, val)


func _get_mat_float(param: String, fallback: float) -> float:
	if _mat == null:
		return fallback
	var v: Variant = _mat.get_shader_parameter(param)
	return float(v) if v != null else fallback
