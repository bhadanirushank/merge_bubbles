class_name RescueBubbleEntity
extends Node2D

## Physical & animated Elemental Animal Rescue prison bubble.
## Houses a live species-animated MascotDisplay inside a transparent kingdom-themed
## magic sphere with progressive fracture cracks, bottom countdown badge, gentle tap/reject
## feedback, and species-appropriate rescue escape flight.
## Participates in gravity, soft bounces, and free dragging without merging with words.

const PRISON_SHADER := preload("res://shaders/rescue_prison.gdshader")

var target_id: String = "rescue_1"
var bubble_id: int = 90001
var required_count: int = 1
var remaining_count: int = 1
var rescued: bool = false
var mascot_id: String = MascotCatalog.DEFAULT_MASCOT_ID
var mascot_name: String = "Baby Octopus"
var kingdom_id: int = 0
var kingdom_name: String = "ocean"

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
var _back_rect: ColorRect
var _back_mat: ShaderMaterial
var _mascot_holder: Node2D
var _mascot: MascotDisplay
var _front_rect: ColorRect
var _front_mat: ShaderMaterial
var _badge_root: Node2D
var _badge_pill: PanelContainer
var _badge_lbl: Label

var _drag_tween: Tween
var _return_tween: Tween
var _punch_tween: Tween
var _pulse_tween: Tween
var _reject_tween: Tween
var _escape_tween: Tween
var _elast_axis := Vector2.DOWN
var _elast_strain: float = 0.0
var _elast_vel: float = 0.0
var _nudge_timer: float = 3.2


func _ready() -> void:
	_ensure_visuals()


func _exit_tree() -> void:
	cancel_active_tweens()


func setup(target_data: Dictionary, base_r: float, theme_id: String) -> void:
	target_id = str(target_data.get("id", "rescue_1"))
	required_count = maxi(int(target_data.get("required", target_data.get("required_categories", 1))), 1)
	remaining_count = clampi(int(target_data.get("remaining", required_count)), 0, required_count)
	rescued = bool(target_data.get("rescued", false)) or remaining_count <= 0
	radius = clampf(base_r * 1.24, 42.0, 108.0)

	_ensure_visuals()
	_apply_theme_identity(theme_id, str(target_data.get("mascot_id", "")))
	_layout_geometry()
	_sync_visual_state()
	wake()


func refresh_for_theme(theme_id: String, explicit_mascot_id: String = "") -> void:
	_ensure_visuals()
	_apply_theme_identity(theme_id, explicit_mascot_id)
	_sync_visual_state()


func _apply_theme_identity(theme_id: String, explicit_mascot_id: String = "") -> void:
	var t := ThemeCatalog.get_theme(theme_id)
	kingdom_id = int(t.get("kingdom_index", 0))
	kingdom_name = str(t.get("kingdom", "ocean"))
	if explicit_mascot_id != "" and MascotCatalog.is_mascot_asset_ready(explicit_mascot_id):
		mascot_id = explicit_mascot_id
	else:
		mascot_id = MascotCatalog.get_rescue_mascot_id_for_theme(t)
	var m := MascotCatalog.get_mascot(mascot_id)
	mascot_name = str(m.get("name", "Baby Octopus"))
	if _mascot != null:
		var m_dim := radius * 1.48
		if _mascot.get_current_mascot_id() != mascot_id or _mascot.get_active_child_sprite_count() == 0:
			_mascot.configure(mascot_id, "idle", Vector2(m_dim, m_dim), false)
		if remaining_count == 1 and not rescued:
			_mascot.play_state(&"Excited")
	_apply_badge_palette()


func _ensure_visuals() -> void:
	if _visual_root == null:
		_visual_root = Node2D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _back_rect == null:
		_back_rect = ColorRect.new()
		_back_rect.name = "PrisonBackGlow"
		_back_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_back_rect.z_index = 0
		_back_mat = ShaderMaterial.new()
		_back_mat.shader = PRISON_SHADER
		_back_mat.set_shader_parameter("is_front_layer", 0)
		_back_rect.material = _back_mat
		_visual_root.add_child(_back_rect)

	if _mascot_holder == null:
		_mascot_holder = Node2D.new()
		_mascot_holder.name = "TrappedMascotHolder"
		_mascot_holder.z_index = 1
		_visual_root.add_child(_mascot_holder)

	if _mascot == null:
		_mascot = MascotDisplay.new()
		_mascot.name = "TrappedMascotDisplay"
		_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mascot_holder.add_child(_mascot)

	if _front_rect == null:
		_front_rect = ColorRect.new()
		_front_rect.name = "PrisonFrontShell"
		_front_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_front_rect.z_index = 2
		_front_mat = ShaderMaterial.new()
		_front_mat.shader = PRISON_SHADER
		_front_mat.set_shader_parameter("is_front_layer", 1)
		_front_rect.material = _front_mat
		_visual_root.add_child(_front_rect)

	if _badge_root == null:
		_badge_root = Node2D.new()
		_badge_root.name = "RescueCounterRoot"
		_badge_root.z_index = 4
		add_child(_badge_root)

		_badge_pill = PanelContainer.new()
		_badge_pill.name = "RescueCounterPill"
		_badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge_pill.custom_minimum_size = Vector2(36.0, 30.0)
		_badge_root.add_child(_badge_pill)

		_badge_lbl = Label.new()
		_badge_lbl.name = "RescueCounterLabel"
		_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge_lbl.add_theme_font_override("font", UITheme.get_rounded_font(800))
		_badge_lbl.add_theme_font_size_override("font_size", 20)
		_badge_lbl.add_theme_color_override("font_color", Color.WHITE)
		_badge_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.12, 0.22, 0.96))
		_badge_lbl.add_theme_constant_override("outline_size", 5)
		_badge_pill.add_child(_badge_lbl)


func _layout_geometry() -> void:
	var quad_size: float = radius * 2.40
	var half_q := Vector2(quad_size * 0.5, quad_size * 0.5)
	_back_rect.size = Vector2(quad_size, quad_size)
	_back_rect.position = -half_q
	_front_rect.size = Vector2(quad_size, quad_size)
	_front_rect.position = -half_q

	var m_dim: float = radius * 1.48
	_mascot.custom_minimum_size = Vector2(m_dim, m_dim)
	_mascot.size = Vector2(m_dim, m_dim)
	_mascot.position = Vector2(-m_dim * 0.5, -m_dim * 0.54)
	_mascot_holder.position = Vector2(0.0, -radius * 0.05)

	# Anchor counter badge strictly at bottom rim so animal face remains crystal clear
	_badge_root.position = Vector2(0.0, radius * 0.66)
	var b_sc: float = clampf(radius / 54.0, 0.72, 1.32)
	_badge_root.scale = Vector2(b_sc, b_sc)
	_badge_pill.position = Vector2(-18.0, -15.0)


func _apply_badge_palette() -> void:
	if _badge_pill == null:
		return
	var fill := Color("#084F6B")
	var border := Color("#4AE6DF")
	match kingdom_id:
		1:
			fill = Color("#4B1712")
			border = Color("#FF9436")
		2:
			fill = Color("#16466F")
			border = Color("#8FEAFF")
		3:
			fill = Color("#48386E")
			border = Color("#FFD96A")
		_:
			pass
	_badge_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(fill, border, 13, 2, 4))


func _damage_for_counts() -> float:
	if rescued or remaining_count <= 0:
		return 1.0
	if remaining_count >= required_count:
		return 0.0
	return clampf(1.0 - float(remaining_count) / float(maxi(required_count, 1)), 0.0, 0.92)


func _sync_visual_state() -> void:
	var dmg: float = _damage_for_counts()
	for mat in [_back_mat, _front_mat]:
		if mat != null:
			mat.set_shader_parameter("kingdom_id", kingdom_id)
			mat.set_shader_parameter("damage_level", dmg)
			mat.set_shader_parameter("shatter_progress", 0.0 if not rescued else 1.0)
	if _badge_lbl != null:
		_badge_lbl.text = str(remaining_count)
	visible = not rescued or is_transforming


func wake() -> void:
	is_sleeping = false
	calm_frames = 0


func get_mass() -> float:
	return 1.45


func is_interactable() -> bool:
	# Rescue prison NEVER merges or participates in word combos
	return false


func is_draggable() -> bool:
	return not rescued and not is_transforming and not is_returning


func set_dragging(dragging: bool) -> void:
	is_dragging = dragging
	z_index = 46 if dragging else 2
	if dragging:
		_elast_strain = 0.0
		_elast_vel = 0.0
		if _mascot != null:
			_mascot.play_state(&"Surprised")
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
	if impact_speed > 260.0 and _mascot != null:
		_mascot.play_state(&"Wake")


func play_rejected_shake() -> void:
	_ensure_visuals()
	if _mascot != null:
		_mascot.play_state(&"TapReaction")
	_kill_tween(_reject_tween)
	_kill_tween(_pulse_tween)
	if _front_mat != null:
		_front_mat.set_shader_parameter("reject_flash", 1.0)
		_front_mat.set_shader_parameter("glow_pulse", 0.9)
		_pulse_tween = create_tween().set_parallel(true)
		_pulse_tween.tween_method(_set_prison_float.bind("reject_flash"), 1.0, 0.0, 0.30)
		_pulse_tween.tween_method(_set_prison_float.bind("glow_pulse"), 0.9, 0.0, 0.30)
	_reject_tween = create_tween()
	for dx in [-5.0, 5.0, -3.5, 3.5, 0.0]:
		_reject_tween.tween_property(_visual_root, "position:x", dx, 0.036)
	_badge_pill.pivot_offset = Vector2(18.0, 15.0)
	var btw := create_tween()
	btw.tween_property(_badge_pill, "scale", Vector2(1.22, 1.22), 0.08)
	btw.tween_property(_badge_pill, "scale", Vector2.ONE, 0.14)


func play_nudge_bounce() -> void:
	if _visual_root == null:
		return
	_kill_tween(_punch_tween)
	_visual_root.scale = Vector2(1.06, 0.95)
	_punch_tween = create_tween()
	_punch_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _mascot != null:
		_mascot.play_state(&"TapReaction")


func play_countdown_step(from_count: int, to_count: int) -> void:
	_ensure_visuals()
	remaining_count = maxi(to_count, 0)
	rescued = remaining_count <= 0

	_kill_tween(_pulse_tween)
	for mat in [_back_mat, _front_mat]:
		if mat != null:
			mat.set_shader_parameter("glow_pulse", 1.0)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_prison_float.bind("glow_pulse"), 1.0, 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if _front_mat != null:
		_front_mat.set_shader_parameter("damage_level", _damage_for_counts())

	_badge_pill.pivot_offset = Vector2(18.0, 15.0)
	_badge_lbl.text = str(from_count)
	var b_tw := create_tween()
	b_tw.tween_property(_badge_pill, "scale", Vector2(1.36, 1.36), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b_tw.tween_callback(func() -> void:
		if is_instance_valid(self) and _badge_lbl != null:
			_badge_lbl.text = str(to_count)
	)
	b_tw.tween_property(_badge_pill, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _mascot != null:
		_mascot.play_state(&"Excited" if to_count <= 1 else &"Happy")


func play_rescue_escape(particles: ParticleManager, safe_exit: Vector2, on_escaped: Callable = Callable()) -> void:
	_ensure_visuals()
	remaining_count = 0
	rescued = true
	is_transforming = true
	z_index = 62

	_kill_tween(_escape_tween)
	if _badge_lbl != null:
		_badge_lbl.text = "0"

	if _front_mat != null:
		_front_mat.set_shader_parameter("damage_level", 1.0)
		_front_mat.set_shader_parameter("glow_pulse", 1.0)

	# Switch trapped animal to joyful win/celebrate pose right inside the shattering sphere!
	if _mascot != null:
		var m_dim := radius * 1.48
		_mascot.configure(mascot_id, "win", Vector2(m_dim, m_dim), false)
		_mascot.play_state(&"Celebrate")

	if particles != null:
		particles.spawn_rescue_break(position, radius, kingdom_name)

	# Compute species-appropriate escape arc toward safety
	var sp_name: String = MascotCatalog.get_mascot(mascot_id).get("species", "octopus")
	var dur: float = 0.85

	_escape_tween = create_tween().set_parallel(true)
	_escape_tween.tween_method(_set_prison_float.bind("shatter_progress"), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_escape_tween.tween_property(_badge_root, "modulate:a", 0.0, 0.20)
	_escape_tween.tween_property(_visual_root, "scale", Vector2(1.16, 1.16), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Animate _mascot_holder along species flight/swim/hop escape curve after brief celebratory pop
	var start_m := _mascot_holder.position
	var delta_target: Vector2 = safe_exit - position
	_escape_tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(self) or _mascot_holder == null:
			return
		var u := clampf(t, 0.0, 1.0)
		var base_p := start_m.lerp(delta_target, pow(u, 1.35))
		var offset_fx := Vector2.ZERO
		if sp_name in ["fire_phoenix", "fire_solar_bird", "ice_snowy_owl", "fire_dragon"]:
			# Winged soaring arc with upward flutter
			offset_fx.x = sin(u * PI * 2.2) * 32.0 * (1.0 - u * 0.4)
			offset_fx.y = -absf(sin(u * PI * 3.0)) * 18.0
		elif sp_name in ["octopus", "turtle", "jellyfish", "clownfish", "seahorse", "anglerfish"]:
			# Smooth aquatic swim wave
			offset_fx.x = sin(u * PI * 3.0) * 28.0
			offset_fx.y = cos(u * PI * 2.0) * 10.0
		else:
			# Joyful bounding hops upward to safety
			offset_fx.y = -absf(sin(u * PI * 3.0)) * 28.0
		_mascot_holder.position = base_p + offset_fx
		_mascot_holder.scale = Vector2.ONE * lerpf(1.0, 0.68, u)
		_mascot_holder.modulate.a = 1.0 - smoothstep(0.68, 1.0, u)
	, 0.0, 1.0, dur).set_delay(0.16)

	_escape_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			visible = false
			is_transforming = false
		if on_escaped.is_valid():
			on_escaped.call()
		if is_instance_valid(self):
			queue_free()
	)


func get_prison_shader_damage() -> float:
	if _front_mat == null:
		return 0.0
	var v: Variant = _front_mat.get_shader_parameter("damage_level")
	return float(v) if v != null else 0.0


func get_mascot_display() -> MascotDisplay:
	return _mascot


func cancel_active_tweens() -> void:
	for tw in [_drag_tween, _return_tween, _punch_tween, _pulse_tween, _reject_tween, _escape_tween]:
		_kill_tween(tw)


func _process(delta: float) -> void:
	if rescued or is_transforming:
		return
	# Gentle periodic prison tap interaction while waiting calmly inside
	_nudge_timer -= delta
	if _nudge_timer <= 0.0:
		_nudge_timer = randf_range(3.5, 6.2)
		if _mascot != null and not is_dragging:
			_mascot.play_state(&"Wake" if remaining_count <= 1 else &"Idle")

	if absf(_elast_strain) > 0.0001 or absf(_elast_vel) > 0.0001:
		var rem: float = minf(delta, 0.05)
		while rem > 0.0001:
			var sub_dt: float = minf(rem, 1.0 / 90.0)
			var acc: float = -AnimationConfig.ELASTIC_SPRING_STIFFNESS * _elast_strain - AnimationConfig.ELASTIC_SPRING_DAMPING * _elast_vel
			_elast_vel += acc * sub_dt
			_elast_strain = clampf(_elast_strain + _elast_vel * sub_dt, -0.13, 0.13)
			rem -= sub_dt
		if absf(_elast_strain) < 0.0006 and absf(_elast_vel) < 0.008:
			_elast_strain = 0.0
			_elast_vel = 0.0

	for mat in [_back_mat, _front_mat]:
		if mat != null:
			mat.set_shader_parameter("impact_axis", _elast_axis)
			mat.set_shader_parameter("impact_strain", _elast_strain)
			if not is_dragging and not is_returning:
				var spd: float = clampf(velocity.length() / 580.0, 0.0, 0.04)
				mat.set_shader_parameter("squash", Vector2(1.0 - spd * 0.45, 1.0 + spd * 0.45))


func _set_prison_float(val: float, param_name: String) -> void:
	for mat in [_back_mat, _front_mat]:
		if mat != null:
			mat.set_shader_parameter(param_name, val)


func set_hammer_dim(dimmed: bool) -> void:
	if rescued or is_transforming:
		return
	modulate = Color(0.66, 0.68, 0.78, 0.88) if dimmed else Color.WHITE


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
