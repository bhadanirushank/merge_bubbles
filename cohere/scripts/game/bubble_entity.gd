class_name BubbleEntity
extends Node2D

## Visual & physical bubble entity backed by glass_bubble.gdshader.
## Uses a hierarchical scene structure so word labels always inherit BubbleEntity's
## exact physical transform and smooth VisualRoot deformation while animating local
## per-word layout transitions independently without jitter or duplication.

const BUBBLE_SHADER := preload("res://shaders/glass_bubble.gdshader")
const LOCK_TEX := preload("res://assets/textures/icon_lock.png")
const BASE_WORD_FONT_PX := 28
const ICE_SHAPE_COUNT := 12
const CLOUD_SHAPE_COUNT := 12

static var active_kingdom_id: int = 0
static var active_ember_boost: float = 0.0
static var active_profile_id: String = WordObjectProfile.PROFILE_GLASS_ORB

var bubble_id: int = 0
var words := PackedStringArray()
var set_id: String = ""
var form: String = "word"
var required_size: int = 4
var frozen_layers: int = 0
var is_locked: bool = false
var is_hidden: bool = false
var is_scrambled: bool = false
var chain_lock_count: int = 0
var chain_lock_initial: int = 0

var velocity := Vector2.ZERO
var radius: float = 48.0
var is_dragging: bool = false
var is_returning: bool = false
var is_transforming: bool = false
var has_entered_board: bool = false
var is_sleeping: bool = false
var is_supported: bool = false
var is_visual_proxy: bool = false
var calm_frames: int = 0
var prev_stable_pos := Vector2.ZERO

var _visual_root: Node2D
var _sphere_rect: ColorRect
var _mat: ShaderMaterial
var _word_container: Node2D
var _word_labels: Array[Label] = []
var _word_keys: Array[String] = []
var _category_title_label: Label
var _lock_icon: Sprite2D
var _chain_overlay: ChainLockOverlay
var _tut_ring: Node2D
var _hammer_ring: _HammerHighlightNode
var _colorblind_badge: Label
var _cb_acc_connected: bool = false

var _state_tween: Tween
var _punch_tween: Tween
var _drag_tween: Tween
var _return_tween: Tween
var _error_tween: Tween
var _layout_tween: Tween
var _cat_tween: Tween
var _cat_absorb_tween: Tween
var _cat_title_tween: Tween
var _cat_mat_tween: Tween
var _merge_surge_tween: Tween
var _ice_fuse_tween: Tween
var _cloud_fuse_tween: Tween
var _appearance_profile: String = ""
var _ice_variant_override: int = -1
var _ice_shape: int = -1
var _ice_stage_val: float = 1.0
var _cloud_shape: int = -1
var _cloud_stage_val: float = 1.0
var _display_override: String = ""
var _base_radius: float = 48.0
var _overlap_dim: float = 1.0
var _elast_axis := Vector2.DOWN
var _elast_strain: float = 0.0
var _elast_vel: float = 0.0
var _elast_peak: float = 0.0
var _elast_pushed_strain: float = -99.0
var _elast_pushed_axis := Vector2.ZERO


func _ready() -> void:
	_ensure_visuals()
	_connect_cb_acc()
	refresh_accessibility_patterns()


func _connect_cb_acc() -> void:
	if _cb_acc_connected:
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null and acc.has_signal("changed"):
		acc.connect("changed", Callable(self, "refresh_accessibility_patterns"))
		_cb_acc_connected = true


func setup_from_data(data: Dictionary, spec: Dictionary, base_r: float = 48.0) -> void:
	var prev_r: float = radius
	_apply_logical_data(data, spec, base_r)
	if form != "category_pop" and form != "subcat_transform":
		_display_override = ""
	_ensure_visuals()
	_apply_surface_geometry(prev_r, false)
	if _display_override != "":
		_apply_category_title_immediate(_display_override)
	else:
		_apply_word_layout_immediate()
	_refresh_shader_state()
	wake()


func merge_from_data(data: Dictionary, spec: Dictionary, base_r: float, incoming_handoffs: Array[Dictionary]) -> void:
	## Smoothly transitions existing word labels to their updated multi-line layout
	## while sliding incoming transferred words cleanly into their target line slots.
	var prev_r: float = radius
	_apply_logical_data(data, spec, base_r)
	_ensure_visuals()
	_apply_surface_geometry(prev_r, true)
	_animate_word_layout(incoming_handoffs)
	_refresh_shader_state()
	wake()


func capture_word_handoffs_into(target_ent: BubbleEntity) -> Array[Dictionary]:
	var handoffs: Array[Dictionary] = []
	if target_ent == null or not is_instance_valid(target_ent):
		return handoffs
	for i in range(mini(_word_labels.size(), _word_keys.size())):
		var lbl: Label = _word_labels[i]
		if not is_instance_valid(lbl) or not lbl.visible or lbl.modulate.a <= 0.01:
			continue
		var world_center: Vector2 = _word_container.to_global(lbl.position + lbl.pivot_offset)
		var local_center_in_target: Vector2 = target_ent._word_container.to_local(world_center) if target_ent._word_container != null else target_ent.to_local(world_center)
		handoffs.append({
			"key": _word_keys[i],
			"text": lbl.text,
			"local_center": local_center_in_target,
			"scale": lbl.scale * _visual_root.scale * scale,
			"alpha": lbl.modulate.a * modulate.a,
		})
	return handoffs


func hide_words_immediately() -> void:
	_kill_tween(_layout_tween)
	_kill_tween(_cat_tween)
	_kill_tween(_cat_absorb_tween)
	_kill_tween(_cat_title_tween)
	for lbl in _word_labels:
		if is_instance_valid(lbl):
			lbl.visible = false
			lbl.modulate.a = 0.0
	if _category_title_label != null and is_instance_valid(_category_title_label):
		_category_title_label.visible = false
		_category_title_label.modulate.a = 0.0


func get_word_labels() -> Array[Label]:
	var active: Array[Label] = []
	if _category_title_label != null and is_instance_valid(_category_title_label) and _category_title_label.visible:
		active.append(_category_title_label)
		return active
	for lbl in _word_labels:
		if is_instance_valid(lbl) and lbl.visible:
			active.append(lbl)
	return active


func has_active_text_animation() -> bool:
	return (_layout_tween != null and _layout_tween.is_valid()) \
		or (_cat_tween != null and _cat_tween.is_valid()) \
		or (_cat_absorb_tween != null and _cat_absorb_tween.is_valid()) \
		or (_cat_title_tween != null and _cat_title_tween.is_valid())


func set_display_override(text_override: String) -> void:
	_display_override = text_override
	_ensure_visuals()
	if _display_override != "":
		_apply_category_title_immediate(_display_override)
	else:
		_apply_word_layout_immediate()


func _exit_tree() -> void:
	cancel_active_tweens()
	if _cb_acc_connected:
		var acc := get_node_or_null("/root/AccessibilityService")
		if acc != null and acc.is_connected("changed", Callable(self, "refresh_accessibility_patterns")):
			acc.disconnect("changed", Callable(self, "refresh_accessibility_patterns"))
		_cb_acc_connected = false
	if _chain_overlay != null and is_instance_valid(_chain_overlay):
		_chain_overlay.cleanup()


func is_interactable() -> bool:
	return not is_visual_proxy and not is_transforming and not is_returning and frozen_layers <= 0 and not is_locked and chain_lock_count <= 0


func is_draggable() -> bool:
	return not is_visual_proxy and not is_transforming and not is_returning and frozen_layers <= 0 and not is_locked


func is_chain_locked() -> bool:
	return chain_lock_count > 0


func wake() -> void:
	is_sleeping = false
	calm_frames = 0


func get_mass() -> float:
	var ratio: float = radius / maxf(_base_radius, 1.0)
	return maxf(ratio * ratio, 1.0)


func set_proxy_appearance(alpha: float, glow: float = 0.85) -> void:
	is_visual_proxy = true
	var ghost_a: float = clampf(alpha * 0.64, 0.0, 0.62)
	modulate.a = ghost_a
	_update_proxy_word_dim()
	if _mat != null:
		_mat.set_shader_parameter("drag_alpha", ghost_a)
		_mat.set_shader_parameter("select_glow", glow)


func set_word_overlap_dim(factor: float) -> void:
	_overlap_dim = clampf(factor, 0.14, 1.0)
	_update_proxy_word_dim()


func _update_proxy_word_dim() -> void:
	var word_a: float = clampf(0.58 * _overlap_dim, 0.08, 0.60)
	for lbl in _word_labels:
		if is_instance_valid(lbl) and lbl.visible:
			lbl.modulate.a = word_a
			lbl.add_theme_constant_override("outline_size", 2)


func cancel_active_tweens() -> void:
	for tw in [_state_tween, _punch_tween, _drag_tween, _return_tween, _error_tween, _layout_tween, _cat_tween, _cat_absorb_tween, _cat_title_tween, _cat_mat_tween, _merge_surge_tween, _ice_fuse_tween, _cloud_fuse_tween]:
		_kill_tween(tw)
	if _visual_root != null:
		_visual_root.scale = Vector2.ONE
	if _word_container != null:
		_word_container.position = Vector2.ZERO
		_word_container.modulate.a = 1.0
	if _chain_overlay != null and is_instance_valid(_chain_overlay):
		_chain_overlay.cleanup()
	if _mat != null:
		_mat.set_shader_parameter("error_flash", 0.0)
		_mat.set_shader_parameter("select_glow", 0.0)
		_mat.set_shader_parameter("drag_alpha", 1.0)


func set_dragging(dragging: bool) -> void:
	is_dragging = dragging
	z_index = 45 if dragging else 1
	if dragging:
		reset_impact_deformation()
	if _mat == null:
		return
	_kill_tween(_drag_tween)
	_drag_tween = create_tween().set_parallel(true)
	_drag_tween.tween_property(self, "scale", Vector2.ONE * (AnimationConfig.DRAG_PICKUP_SCALE if dragging else 1.0), AnimationConfig.DRAG_PICKUP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drag_tween.tween_method(_set_shader_float.bind("drag_alpha"), _get_shader_float("drag_alpha", 1.0), AnimationConfig.DRAG_ALPHA if dragging else 1.0, AnimationConfig.DRAG_PICKUP_TIME)
	_drag_tween.tween_method(_set_shader_float.bind("select_glow"), _get_shader_float("select_glow", 0.0), 1.0 if dragging else 0.0, AnimationConfig.DRAG_PICKUP_TIME)


func release_free(release_velocity: Vector2) -> void:
	is_dragging = false
	is_returning = false
	z_index = 1
	rotation = 0.0
	velocity = release_velocity
	has_entered_board = true
	wake()
	_kill_tween(_drag_tween)
	_kill_tween(_return_tween)
	if _mat == null:
		scale = Vector2.ONE
		return
	_drag_tween = create_tween().set_parallel(true)
	_drag_tween.tween_property(self, "scale", Vector2.ONE, AnimationConfig.DRAG_PICKUP_TIME * 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drag_tween.tween_method(_set_shader_float.bind("drag_alpha"), _get_shader_float("drag_alpha", 1.0), 1.0, AnimationConfig.DRAG_PICKUP_TIME * 1.1)
	_drag_tween.tween_method(_set_shader_float.bind("select_glow"), _get_shader_float("select_glow", 0.0), 0.0, AnimationConfig.DRAG_PICKUP_TIME * 1.1)


func play_return_to_origin(session: DragSession, duration: float, on_finished: Callable) -> void:
	play_return_to_pos(session.origin_pos, session, duration, on_finished)


func play_return_to_pos(target_pos: Vector2, session: DragSession, duration: float, on_finished: Callable) -> void:
	is_dragging = false
	is_returning = true
	velocity = Vector2.ZERO
	z_index = 42
	_kill_tween(_drag_tween)
	_kill_tween(_return_tween)
	_return_tween = create_tween().set_parallel(true)
	_return_tween.tween_property(self, "position", target_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, "scale", session.origin_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, "rotation", session.origin_rotation, duration)
	if _mat != null:
		_return_tween.tween_method(_set_shader_float.bind("drag_alpha"), _get_shader_float("drag_alpha", 1.0), 1.0, duration * 0.7)
		_return_tween.tween_method(_set_shader_float.bind("select_glow"), _get_shader_float("select_glow", 0.0), 0.0, duration * 0.6)
	_return_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			position = target_pos
			rotation = session.origin_rotation
			scale = session.origin_scale
			z_index = session.origin_z_index
			velocity = Vector2.ZERO
			is_returning = false
		if on_finished.is_valid():
			on_finished.call()
	)


func set_hover_highlight(active: bool) -> void:
	if _mat == null or is_dragging:
		return
	_mat.set_shader_parameter("select_glow", 0.95 if active else 0.0)


func set_hint_pulse(active: bool) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("hint_pulse", 1.0 if active else 0.0)


func set_hammer_target_state(targeting_active: bool, eligible: bool) -> void:
	_ensure_visuals()
	if not targeting_active:
		modulate = Color.WHITE
		if _hammer_ring != null:
			_hammer_ring.visible = false
		if _mat != null and not is_dragging:
			_mat.set_shader_parameter("select_glow", 0.0)
		return
	if eligible:
		modulate = Color.WHITE
		if _hammer_ring != null:
			_hammer_ring.configure(radius)
			_hammer_ring.visible = true
		if _mat != null and not is_dragging:
			_mat.set_shader_parameter("select_glow", 0.58)
	else:
		modulate = Color(0.68, 0.70, 0.78, 0.88)
		if _hammer_ring != null:
			_hammer_ring.visible = false
		if _mat != null and not is_dragging:
			_mat.set_shader_parameter("select_glow", 0.0)


func play_merge_punch() -> void:
	if _visual_root == null:
		return
	_kill_tween(_punch_tween)
	_visual_root.scale = _visual_root.scale * AnimationConfig.MERGE_PUNCH_SCALE
	_punch_tween = create_tween()
	_punch_tween.tween_property(_visual_root, "scale", Vector2.ONE, AnimationConfig.MERGE_PUNCH_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_merge_surge() -> void:
	if _mat == null or (_appearance_profile != WordObjectProfile.PROFILE_MOLTEN_STONE and _appearance_profile != WordObjectProfile.PROFILE_OCEAN_PEARL and _appearance_profile != WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK and _appearance_profile != WordObjectProfile.PROFILE_MAGICAL_CLOUD):
		return
	_kill_tween(_merge_surge_tween)
	_mat.set_shader_parameter("merge_surge", 1.0)
	_merge_surge_tween = create_tween()
	_merge_surge_tween.tween_method(_set_shader_float.bind("merge_surge"), 1.0, 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_nudge_bounce() -> void:
	if _visual_root == null:
		return
	_kill_tween(_punch_tween)
	_visual_root.scale = Vector2(1.08, 0.93)
	_punch_tween = create_tween()
	_punch_tween.tween_property(_visual_root, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_error_flash() -> void:
	_kill_tween(_error_tween)
	if _mat != null:
		_mat.set_shader_parameter("error_flash", 1.0)
	_error_tween = create_tween()
	_error_tween.tween_interval(AnimationConfig.INVALID_FLASH_HOLD)
	_error_tween.tween_method(_set_shader_float.bind("error_flash"), 1.0, 0.0, AnimationConfig.INVALID_FLASH_FADE)
	if _word_container != null:
		var shake := create_tween()
		for dx in [-6.0, 6.0, -4.0, 4.0, 0.0]:
			shake.tween_property(_word_container, "position:x", dx, 0.045)


func play_category_transform(title_text: String) -> void:
	is_transforming = true
	reset_impact_deformation()
	_kill_tween(_cat_mat_tween)
	if _mat != null:
		_cat_mat_tween = create_tween().set_parallel(true)
		_cat_mat_tween.tween_method(_set_shader_float.bind("category_cyan"), _get_shader_float("category_cyan", 0.0), 1.0, 0.25)
		if _appearance_profile == WordObjectProfile.PROFILE_MOLTEN_STONE or _appearance_profile == WordObjectProfile.PROFILE_OCEAN_PEARL or _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK or _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
			_cat_mat_tween.tween_method(_set_shader_float.bind("shatter_progress"), 0.0, 0.55, 0.35)
		if _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
			var from_st: float = clampf(_get_shader_float("stage_blend", _ice_stage_val), 1.0, 4.0)
			_ice_stage_val = 4.0
			_mat.set_shader_parameter("prev_stage_blend", from_st)
			_cat_mat_tween.tween_method(_set_shader_float.bind("stage_blend"), from_st, 4.0, 0.34)
		elif _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
			var from_cst: float = clampf(_get_shader_float("stage_blend", _cloud_stage_val), 1.0, 4.0)
			_cloud_stage_val = 4.0
			_mat.set_shader_parameter("prev_stage_blend", from_cst)
			_cat_mat_tween.tween_method(_set_shader_float.bind("stage_blend"), from_cst, 4.0, 0.34)

	_kill_tween(_cat_tween)
	_kill_tween(_cat_absorb_tween)
	_kill_tween(_cat_title_tween)
	_ensure_visuals()
	if _category_title_label != null:
		_category_title_label.visible = false
		_category_title_label.modulate.a = 0.0

	_cat_tween = create_tween()
	# Let brief incoming word convergence settle before absorbing words into category title
	_cat_tween.tween_interval(AnimationConfig.CAT_WORDS_ABSORB_DELAY)
	_cat_tween.tween_callback(func() -> void:
		if not is_instance_valid(self):
			return
		_kill_tween(_layout_tween)
		_kill_tween(_cat_absorb_tween)
		_cat_absorb_tween = create_tween().set_parallel(true)
		var absorb_dur: float = AnimationConfig.CAT_WORDS_FADE_TIME * 0.42
		for lbl in _word_labels:
			if is_instance_valid(lbl) and lbl.visible:
				_cat_absorb_tween.tween_property(lbl, "position", -lbl.pivot_offset, absorb_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_cat_absorb_tween.tween_property(lbl, "scale", lbl.scale * 0.65, absorb_dur)
				_cat_absorb_tween.tween_property(lbl, "modulate:a", 0.0, absorb_dur * 0.92)
	)
	_cat_tween.tween_interval(AnimationConfig.CAT_WORDS_FADE_TIME * 0.48)
	_cat_tween.tween_callback(func() -> void:
		if not is_instance_valid(self):
			return
		_kill_tween(_layout_tween)
		_kill_tween(_cat_absorb_tween)
		_kill_tween(_cat_title_tween)
		for lbl in _word_labels:
			if is_instance_valid(lbl):
				lbl.visible = false
				lbl.modulate.a = 0.0
		_display_override = title_text
		_word_keys = ["title:" + title_text]
		var spec := _compute_category_title_spec(title_text)
		var title_lbl: Label = _ensure_category_title_label()
		_configure_category_label_from_spec(title_lbl, spec)
		var target_s: Vector2 = spec["scale"]
		title_lbl.position = -title_lbl.pivot_offset
		title_lbl.scale = target_s * 0.65
		title_lbl.modulate.a = 0.0
		title_lbl.visible = true
		_cat_title_tween = create_tween().set_parallel(true)
		_cat_title_tween.tween_property(title_lbl, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_cat_title_tween.tween_property(title_lbl, "scale", target_s, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


func play_pop_shrink() -> Tween:
	_kill_tween(_punch_tween)
	_kill_tween(_layout_tween)
	_kill_tween(_cat_tween)
	_kill_tween(_cat_absorb_tween)
	_kill_tween(_cat_title_tween)
	var target_node: Node2D = _visual_root if _visual_root != null else self
	var tw := create_tween().set_parallel(true)
	if _mat != null and (_appearance_profile == WordObjectProfile.PROFILE_MOLTEN_STONE or _appearance_profile == WordObjectProfile.PROFILE_OCEAN_PEARL or _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK or _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD):
		tw.tween_method(_set_shader_float.bind("shatter_progress"), _get_shader_float("shatter_progress", 0.4), 1.0, AnimationConfig.CAT_POP_SHRINK_TIME * 0.75)
	tw.tween_property(target_node, "scale", Vector2.ZERO, AnimationConfig.CAT_POP_SHRINK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, AnimationConfig.CAT_POP_SHRINK_TIME)
	return tw


func _process(delta: float) -> void:
	# Words stay 100% locked inside _word_container with zero independent bobbing/drift.
	if is_visual_proxy:
		if _mat != null:
			_mat.set_shader_parameter("squash", Vector2.ONE)
			_mat.set_shader_parameter("impact_strain", 0.0)
		return

	# Integrate continuous damped elastic impact spring (frame-rate independent at 30/60/120 FPS)
	if absf(_elast_strain) > 0.0001 or absf(_elast_vel) > 0.0001:
		var rem: float = minf(delta, 0.05)
		while rem > 0.0001:
			var sub_dt: float = minf(rem, 1.0 / 90.0)
			var acc: float = -AnimationConfig.ELASTIC_SPRING_STIFFNESS * _elast_strain - AnimationConfig.ELASTIC_SPRING_DAMPING * _elast_vel
			_elast_vel += acc * sub_dt
			_elast_strain = clampf(_elast_strain + _elast_vel * sub_dt, -AnimationConfig.IMPACT_MAX_STRAIN * 0.65, AnimationConfig.IMPACT_MAX_STRAIN)
			rem -= sub_dt
		if absf(_elast_strain) < 0.0006 and absf(_elast_vel) < 0.008:
			_elast_strain = 0.0
			_elast_vel = 0.0

	if _word_container != null and not (_error_tween != null and _error_tween.is_valid()):
		if absf(_elast_strain) > 0.0006:
			_word_container.position = -_elast_axis * (_elast_strain * radius * 0.07)
			var w_sc: float = 1.0 - absf(_elast_strain) * 0.14
			_word_container.scale = Vector2(w_sc, w_sc)
		else:
			_word_container.position = Vector2.ZERO
			_word_container.scale = Vector2.ONE
	if _category_title_label != null and is_instance_valid(_category_title_label) and _category_title_label.visible:
		_category_title_label.position = -_category_title_label.pivot_offset

	if _mat != null:
		if is_dragging or is_returning:
			_mat.set_shader_parameter("squash", Vector2.ONE)
		else:
			var impact_suppress: float = clampf(1.0 - absf(_elast_strain) * 14.0, 0.0, 1.0)
			var eff_spd: float = maxf(velocity.length() - 28.0, 0.0)
			var spd: float = clampf(eff_spd / 560.0, 0.0, 0.045) * impact_suppress
			var sx: float = 1.0 - spd * 0.45
			var sy: float = 1.0 + spd * 0.45
			_mat.set_shader_parameter("squash", Vector2(sx, sy))
		if absf(_elast_strain - _elast_pushed_strain) > 0.0003 or _elast_axis.distance_squared_to(_elast_pushed_axis) > 0.0001:
			_mat.set_shader_parameter("impact_axis", _elast_axis)
			_mat.set_shader_parameter("impact_strain", _elast_strain)
			_elast_pushed_strain = _elast_strain
			_elast_pushed_axis = _elast_axis


func apply_impact_deformation(world_normal: Vector2, impact_speed: float) -> void:
	if is_visual_proxy or is_dragging or is_returning or is_transforming:
		return
	if impact_speed < AnimationConfig.IMPACT_DEFORM_MIN_SPEED:
		return
	var norm_dir: Vector2 = world_normal.normalized() if world_normal.length_squared() > 0.0001 else Vector2.DOWN
	var t_norm: float = clampf((impact_speed - AnimationConfig.IMPACT_DEFORM_MIN_SPEED) / (AnimationConfig.IMPACT_DEFORM_MAX_SPEED - AnimationConfig.IMPACT_DEFORM_MIN_SPEED), 0.0, 1.0)
	var peak_strain: float = clampf(0.022 + pow(t_norm, 0.72) * 0.123, 0.0, AnimationConfig.IMPACT_MAX_STRAIN)
	if absf(_elast_strain) > 0.012:
		var aligned: Vector2 = -norm_dir if _elast_axis.dot(norm_dir) < 0.0 else norm_dir
		_elast_axis = _elast_axis.lerp(aligned, clampf(peak_strain / (absf(_elast_strain) + peak_strain + 0.01), 0.25, 0.88)).normalized()
	else:
		_elast_axis = norm_dir
	# Kick normalized for (k=380, c=14.5) so actual first compression peak cleanly hits peak_strain (~55ms)
	_elast_vel = clampf(_elast_vel + peak_strain * 29.8, -AnimationConfig.IMPACT_MAX_STRAIN * 24.0, AnimationConfig.IMPACT_MAX_STRAIN * 34.0)
	_elast_peak = maxf(_elast_peak, peak_strain)


func reset_impact_deformation() -> void:
	_elast_strain = 0.0
	_elast_vel = 0.0
	_elast_peak = 0.0
	_elast_axis = Vector2.DOWN
	_elast_pushed_strain = -99.0
	if _mat != null:
		_mat.set_shader_parameter("impact_strain", 0.0)
	if _word_container != null:
		_word_container.position = Vector2.ZERO
		_word_container.scale = Vector2.ONE


func get_impact_strain() -> float:
	return _elast_strain


func get_impact_axis() -> Vector2:
	return _elast_axis


func get_impact_peak_observed() -> float:
	return _elast_peak


func reset_impact_peak_observed() -> void:
	_elast_peak = 0.0


func _ensure_visuals() -> void:
	if _visual_root == null:
		_visual_root = Node2D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _sphere_rect == null:
		_sphere_rect = ColorRect.new()
		_sphere_rect.name = "GlassSurface"
		_sphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_sphere_rect.material = _mat
		_visual_root.add_child(_sphere_rect)
	apply_appearance_profile(active_profile_id)

	if _word_container == null:
		_word_container = Node2D.new()
		_word_container.name = "WordContainer"
		_word_container.z_index = 6
		_visual_root.add_child(_word_container)

	if _lock_icon == null:
		_lock_icon = Sprite2D.new()
		_lock_icon.name = "LockIcon"
		_lock_icon.texture = LOCK_TEX
		_lock_icon.scale = Vector2(0.32, 0.32)
		_lock_icon.visible = false
		_visual_root.add_child(_lock_icon)

	if _chain_overlay == null:
		_chain_overlay = ChainLockOverlay.new()
		_chain_overlay.name = "ChainLockOverlay"
		_chain_overlay.visible = false
		_visual_root.add_child(_chain_overlay)

	if _hammer_ring == null:
		_hammer_ring = _HammerHighlightNode.new()
		_hammer_ring.name = "HammerTargetOutline"
		_hammer_ring.visible = false
		_hammer_ring.z_index = 9
		_visual_root.add_child(_hammer_ring)

	if _colorblind_badge == null:
		_colorblind_badge = Label.new()
		_colorblind_badge.name = "ColorblindPatternBadge"
		_colorblind_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_colorblind_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_colorblind_badge.z_index = 12
		_colorblind_badge.visible = false
		_colorblind_badge.add_theme_font_size_override("font_size", 13)
		_colorblind_badge.add_theme_color_override("font_color", Color("#FFF8DC"))
		_colorblind_badge.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.14, 0.92))
		_colorblind_badge.add_theme_constant_override("outline_size", 3)
		_visual_root.add_child(_colorblind_badge)


func _apply_logical_data(data: Dictionary, spec: Dictionary, base_r: float) -> void:
	_base_radius = base_r
	bubble_id = int(data["id"])
	words = data["words"]
	set_id = str(data["set_id"])
	form = str(data["form"])
	required_size = maxi(int(spec.get("required_size", 4)), 2)
	frozen_layers = int(data.get("frozen_layers", 0))
	is_locked = bool(data.get("locked", false))
	is_hidden = bool(data.get("hidden", false))
	is_scrambled = bool(data.get("scrambled", false))
	chain_lock_count = maxi(int(data.get("chain_lock_count", 0)), 0)
	chain_lock_initial = maxi(int(data.get("chain_lock_initial", chain_lock_count)), chain_lock_count)

	if form == "category_pop" or form == "subcat_transform":
		is_transforming = true
		radius = _base_radius * 1.36
	else:
		is_transforming = false
		var w_count: int = words.size()
		if w_count <= 1:
			radius = _base_radius
		elif w_count == 2:
			radius = _base_radius * 1.18
		elif w_count == 3:
			radius = _base_radius * 1.28
		else:
			radius = _base_radius * 1.35


func _apply_surface_geometry(prev_r: float, smooth_growth: bool) -> void:
	var quad_size: float = radius * 2.48
	_sphere_rect.size = Vector2(quad_size, quad_size)
	_sphere_rect.position = -_sphere_rect.size * 0.5

	if _lock_icon != null:
		_lock_icon.visible = is_locked and chain_lock_count <= 0
		_lock_icon.position = Vector2(radius * 0.52, -radius * 0.52)

	if _chain_overlay != null:
		_chain_overlay.configure(radius, chain_lock_count, active_kingdom_id)

	if _hammer_ring != null:
		_hammer_ring.configure(radius)

	if smooth_growth and prev_r > 1.0 and absf(radius - prev_r) > 0.5 and _visual_root != null:
		_kill_tween(_punch_tween)
		var start_s: float = clampf(prev_r / radius, 0.68, 1.05)
		_visual_root.scale = Vector2(start_s, start_s)
		_punch_tween = create_tween()
		_punch_tween.tween_property(_visual_root, "scale", Vector2.ONE, AnimationConfig.MERGE_PUNCH_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_display_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _display_override != "":
		out.append({"key": "title:" + _display_override, "text": _display_override})
		return out
	if is_hidden:
		out.append({"key": "hidden", "text": "???"})
		return out
	for idx in words.size():
		var raw_w: String = str(words[idx])
		var shown_w: String = _scramble_word(raw_w, bubble_id) if (is_scrambled and words.size() == 1) else raw_w
		out.append({"key": raw_w, "text": shown_w})
	return out


func _compute_word_layout_specs() -> Array[Dictionary]:
	var entries: Array[Dictionary] = _build_display_lines()
	var n: int = entries.size()
	if n == 0:
		return []

	var font: Font = UITheme.get_rounded_font(700)
	var is_ice_prof := _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK
	var is_cloud_prof := _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD
	var safe_r: float = radius * (0.74 if (is_ice_prof and get_ice_shape() == 9 and n >= 3) else (0.80 if (is_ice_prof or is_cloud_prof) else 0.84))
	var desired_h: float = radius * (0.44 if n == 1 else (0.35 if n == 2 else (0.29 if n == 3 else 0.25)))
	var max_vertical_span: float = safe_r * (0.0 if n == 1 else (0.72 if n == 2 else (1.12 if n == 3 else 1.38)))
	var dy: float = 0.0 if n <= 1 else max_vertical_span / float(n - 1)

	# Determine uniform visual scale fitting ALL lines cleanly within the shape/circle chord at each y
	var target_scale_f: float = desired_h / float(BASE_WORD_FONT_PX)
	var widths: Array[float] = []
	var ys: Array[float] = []
	for i in n:
		var y_i: float = (-radius * 0.31 if (chain_lock_count > 0 and _display_override == "") else 0.0) if n == 1 else (float(i) - float(n - 1) * 0.5) * dy
		ys.append(y_i)
		var str_sz: Vector2 = font.get_string_size(str(entries[i]["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
		widths.append(str_sz.x)
		var chord_w: float = 2.0 * sqrt(maxf(safe_r * safe_r - y_i * y_i, 144.0))
		if is_ice_prof:
			chord_w *= _ice_shape_safe_width_scale(y_i / maxf(radius, 1.0))
		elif is_cloud_prof:
			chord_w *= _cloud_shape_safe_width_scale(y_i / maxf(radius, 1.0))
		if str_sz.x > 1.0:
			var fit_s: float = (chord_w * 0.90) / str_sz.x
			target_scale_f = minf(target_scale_f, fit_s)

	# Keep single/category titles readable while capping oversized short words
	target_scale_f = clampf(target_scale_f, 0.34, 0.86)

	var specs: Array[Dictionary] = []
	for i in n:
		specs.append({
			"key": entries[i]["key"],
			"text": entries[i]["text"],
			"center": Vector2(0.0, ys[i]),
			"scale": Vector2(target_scale_f, target_scale_f),
		})
	return specs


func _apply_word_layout_immediate() -> void:
	_kill_tween(_layout_tween)
	if _display_override != "":
		_apply_category_title_immediate(_display_override)
		return
	if _category_title_label != null and is_instance_valid(_category_title_label):
		_category_title_label.visible = false
		_category_title_label.modulate.a = 0.0
	var specs: Array[Dictionary] = _compute_word_layout_specs()
	_word_keys.clear()
	for i in specs.size():
		var lbl: Label = _ensure_slot(i)
		_word_keys.append(str(specs[i]["key"]))
		_configure_word_label_text(lbl, str(specs[i]["text"]))
		lbl.position = Vector2(specs[i]["center"]) - lbl.pivot_offset
		lbl.scale = specs[i]["scale"]
		lbl.modulate.a = 1.0
		lbl.visible = true
	for i in range(specs.size(), _word_labels.size()):
		_word_labels[i].visible = false
		_word_labels[i].modulate.a = 0.0
	if is_visual_proxy:
		_update_proxy_word_dim()


func _animate_word_layout(incoming_handoffs: Array[Dictionary]) -> void:
	_kill_tween(_layout_tween)
	var specs: Array[Dictionary] = _compute_word_layout_specs()
	if specs.is_empty():
		return

	# Index current live slots by key (capturing exact rendered center/scale/alpha in case interrupting)
	var existing_by_key: Dictionary = {}
	for i in range(mini(_word_labels.size(), _word_keys.size())):
		var old_lbl: Label = _word_labels[i]
		if is_instance_valid(old_lbl) and old_lbl.visible:
			existing_by_key[_word_keys[i]] = {
				"center": old_lbl.position + old_lbl.pivot_offset,
				"scale": old_lbl.scale,
				"alpha": old_lbl.modulate.a,
			}

	var handoff_by_key: Dictionary = {}
	for h in incoming_handoffs:
		handoff_by_key[str(h["key"])] = h

	_word_keys.clear()
	_layout_tween = create_tween().set_parallel(true)

	for i in specs.size():
		var spec: Dictionary = specs[i]
		var key: String = str(spec["key"])
		var target_center: Vector2 = spec["center"]
		var target_scale: Vector2 = spec["scale"]
		var lbl: Label = _ensure_slot(i)
		_word_keys.append(key)
		_configure_word_label_text(lbl, str(spec["text"]))
		var target_pos: Vector2 = target_center - lbl.pivot_offset
		lbl.visible = true

		if existing_by_key.has(key):
			var cur: Dictionary = existing_by_key[key]
			lbl.position = Vector2(cur["center"]) - lbl.pivot_offset
			lbl.scale = cur["scale"]
			lbl.modulate.a = float(cur["alpha"])
			_layout_tween.tween_property(lbl, "position", target_pos, AnimationConfig.WORD_LAYOUT_MOVE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_layout_tween.tween_property(lbl, "scale", target_scale, AnimationConfig.WORD_SCALE_TRANS_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			if float(cur["alpha"]) < 0.99:
				_layout_tween.tween_property(lbl, "modulate:a", 1.0, 0.12)
		elif handoff_by_key.has(key):
			var h: Dictionary = handoff_by_key[key]
			lbl.position = Vector2(h["local_center"]) - lbl.pivot_offset
			lbl.scale = h["scale"]
			lbl.modulate.a = clampf(float(h["alpha"]), 0.45, 1.0)
			_layout_tween.tween_property(lbl, "position", target_pos, AnimationConfig.WORD_INCOMING_TRANSFER_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_layout_tween.tween_property(lbl, "scale", target_scale, AnimationConfig.WORD_INCOMING_TRANSFER_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_layout_tween.tween_property(lbl, "modulate:a", 1.0, AnimationConfig.WORD_INCOMING_TRANSFER_TIME * 0.7)
		else:
			lbl.position = target_pos
			lbl.scale = target_scale * 0.78
			lbl.modulate.a = 0.0
			_layout_tween.tween_property(lbl, "scale", target_scale, AnimationConfig.WORD_SCALE_TRANS_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_layout_tween.tween_property(lbl, "modulate:a", 1.0, 0.14)

	for j in range(specs.size(), _word_labels.size()):
		_word_labels[j].visible = false
		_word_labels[j].modulate.a = 0.0


func _apply_label_palette(lbl: Label) -> void:
	if not is_instance_valid(lbl):
		return
	if _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		lbl.add_theme_color_override("font_color", Color("#231C48"))
		lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.985, 0.94, 0.96))
		lbl.add_theme_color_override("font_shadow_color", Color(0.78, 0.66, 0.88, 0.55))
		lbl.add_theme_constant_override("outline_size", 4)
	else:
		lbl.add_theme_color_override("font_color", Color(0.97, 1.0, 0.99))
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.14, 0.22, 0.92))
		lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.07, 0.13, 0.72))
		lbl.add_theme_constant_override("outline_size", 5)


func _ensure_slot(idx: int) -> Label:
	while _word_labels.size() <= idx:
		var lbl := Label.new()
		lbl.name = "WordLabel_%d" % _word_labels.size()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", UITheme.get_rounded_font(700))
		lbl.add_theme_font_size_override("font_size", BASE_WORD_FONT_PX)
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_constant_override("shadow_outline_size", 2)
		_apply_label_palette(lbl)
		lbl.visible = false
		_word_container.add_child(lbl)
		_word_labels.append(lbl)
	return _word_labels[idx]


func _configure_word_label_text(lbl: Label, txt: String) -> void:
	lbl.text = txt
	var font: Font = UITheme.get_rounded_font(700)
	var sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
	var box := Vector2(maxf(sz.x + 28.0, 80.0), maxf(sz.y + 12.0, 38.0))
	lbl.size = box
	lbl.pivot_offset = box * 0.5


func _ensure_category_title_label() -> Label:
	if _category_title_label == null or not is_instance_valid(_category_title_label):
		var lbl := Label.new()
		lbl.name = "CategoryTitleLabel"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", UITheme.get_rounded_font(700))
		lbl.add_theme_font_size_override("font_size", BASE_WORD_FONT_PX)
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_constant_override("shadow_outline_size", 2)
		_apply_label_palette(lbl)
		lbl.visible = false
		_word_container.add_child(lbl)
		_category_title_label = lbl
	return _category_title_label


func _compute_category_title_spec(title_text: String) -> Dictionary:
	var clean_title := title_text.strip_edges()
	var font: Font = UITheme.get_rounded_font(700)
	# Reserve 15-17% radial margin for rim, outline/shadow ink, and pop-overshoot safety
	var safe_r: float = maxf(radius * (0.78 if _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK else 0.83), 18.0)

	var sz_1: Vector2 = font.get_string_size(clean_title, HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
	var half_1 := Vector2(sz_1.x * 0.5 + 7.0, sz_1.y * 0.5 + 4.0)
	var scale_1: float = clampf(safe_r / maxf(half_1.length(), 1.0), 0.22, 0.86)

	var chosen_txt := clean_title
	var chosen_sz := sz_1
	var chosen_scale := scale_1

	if scale_1 < 0.58 and clean_title.contains(" "):
		var best_s2 := 0.0
		var best_txt := clean_title
		var best_sz := sz_1
		for idx in range(clean_title.length()):
			if clean_title.substr(idx, 1) != " ":
				continue
			var l1 := clean_title.substr(0, idx).strip_edges()
			var l2 := clean_title.substr(idx + 1).strip_edges()
			if l1.is_empty() or l2.is_empty():
				continue
			var cand := l1 + "\n" + l2
			var s_top: Vector2 = font.get_string_size(l1, HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
			var s_bot: Vector2 = font.get_string_size(l2, HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
			var s_m: Vector2 = font.get_multiline_string_size(cand, HORIZONTAL_ALIGNMENT_CENTER, -1, BASE_WORD_FONT_PX)
			var half_m_w: float = maxf(s_top.x, s_bot.x) * 0.5 + 7.0
			var half_m_h: float = s_m.y * 0.5 + 4.0
			var cand_scale: float = clampf(safe_r / maxf(Vector2(half_m_w, half_m_h).length(), 1.0), 0.22, 0.78)
			if cand_scale > best_s2:
				best_s2 = cand_scale
				best_txt = cand
				best_sz = Vector2(maxf(s_top.x, s_bot.x), s_m.y)
		if best_s2 > scale_1 * 1.04:
			chosen_txt = best_txt
			chosen_sz = best_sz
			chosen_scale = best_s2

	return {
		"text": chosen_txt,
		"size": chosen_sz,
		"scale": Vector2(chosen_scale, chosen_scale),
	}


func _configure_category_label_from_spec(lbl: Label, spec: Dictionary) -> void:
	lbl.text = str(spec["text"])
	var measured: Vector2 = spec["size"]
	var box := Vector2(maxf(ceilf(measured.x) + 18.0, 64.0), maxf(ceilf(measured.y) + 10.0, 34.0))
	lbl.custom_minimum_size = box
	lbl.size = box
	lbl.pivot_offset = box * 0.5
	lbl.position = -lbl.pivot_offset


func _apply_category_title_immediate(title_text: String) -> void:
	_kill_tween(_layout_tween)
	_kill_tween(_cat_absorb_tween)
	_kill_tween(_cat_title_tween)
	for lbl in _word_labels:
		if is_instance_valid(lbl):
			lbl.visible = false
			lbl.modulate.a = 0.0
	_word_keys = ["title:" + title_text]
	var spec := _compute_category_title_spec(title_text)
	var title_lbl := _ensure_category_title_label()
	_configure_category_label_from_spec(title_lbl, spec)
	title_lbl.scale = spec["scale"]
	title_lbl.modulate.a = 1.0
	title_lbl.visible = true


func apply_appearance_profile(profile_id: String) -> void:
	if _mat == null:
		return
	var target_pid := WordObjectProfile.PROFILE_GLASS_ORB
	if profile_id == WordObjectProfile.PROFILE_MOLTEN_STONE or profile_id == WordObjectProfile.PROFILE_OCEAN_PEARL or profile_id == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK or profile_id == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		target_pid = profile_id
	if _appearance_profile != target_pid:
		_appearance_profile = target_pid
		var sh: Shader = WordObjectProfile.get_shader_for_profile(target_pid)
		_mat.shader = sh if sh != null else BUBBLE_SHADER
		if target_pid == WordObjectProfile.PROFILE_MOLTEN_STONE:
			_mat.set_shader_parameter("basalt_albedo", WordObjectProfile.get_albedo_texture())
			_mat.set_shader_parameter("basalt_relief", WordObjectProfile.get_relief_texture())
			_mat.set_shader_parameter("merge_surge", 0.0)
			_mat.set_shader_parameter("shatter_progress", 0.0)
		elif target_pid == WordObjectProfile.PROFILE_OCEAN_PEARL:
			_mat.set_shader_parameter("pearl_albedo", WordObjectProfile.get_pearl_albedo_texture())
			_mat.set_shader_parameter("royal_pearl_albedo", WordObjectProfile.get_royal_pearl_albedo_texture())
			_mat.set_shader_parameter("pearl_relief", WordObjectProfile.get_pearl_relief_texture())
			_mat.set_shader_parameter("merge_surge", 0.0)
			_mat.set_shader_parameter("shatter_progress", 0.0)
		elif target_pid == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
			_mat.set_shader_parameter("ice_albedo", WordObjectProfile.get_ice_albedo_texture())
			_mat.set_shader_parameter("ice_royal_albedo", WordObjectProfile.get_ice_royal_albedo_texture())
			_mat.set_shader_parameter("ice_relief", WordObjectProfile.get_ice_relief_texture())
			_mat.set_shader_parameter("ice_shape", get_ice_shape())
			_mat.set_shader_parameter("fuse_from_shape", get_ice_shape())
			_mat.set_shader_parameter("fuse_progress", 1.0)
			_mat.set_shader_parameter("fuse_dir", Vector2.RIGHT)
			_mat.set_shader_parameter("merge_surge", 0.0)
			_mat.set_shader_parameter("shatter_progress", 0.0)
		elif target_pid == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
			_mat.set_shader_parameter("cloud_albedo", WordObjectProfile.get_cloud_albedo_texture())
			_mat.set_shader_parameter("cloud_royal_albedo", WordObjectProfile.get_cloud_royal_albedo_texture())
			_mat.set_shader_parameter("cloud_relief", WordObjectProfile.get_cloud_relief_texture())
			_mat.set_shader_parameter("cloud_shape", get_cloud_shape())
			_mat.set_shader_parameter("fuse_from_shape", get_cloud_shape())
			_mat.set_shader_parameter("fuse_progress", 1.0)
			_mat.set_shader_parameter("fuse_dir", Vector2.RIGHT)
			_mat.set_shader_parameter("merge_surge", 0.0)
			_mat.set_shader_parameter("shatter_progress", 0.0)
		for lbl in _word_labels:
			_apply_label_palette(lbl)
		_apply_label_palette(_category_title_label)
		_mat.set_shader_parameter("kingdom_id", active_kingdom_id)
		_mat.set_shader_parameter("ember_boost", active_ember_boost)
		_refresh_shader_state()


func set_cloud_shape(sid: int) -> void:
	_cloud_shape = posmod(sid, CLOUD_SHAPE_COUNT)
	if _mat != null and _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		_mat.set_shader_parameter("cloud_shape", _cloud_shape)
	if _word_container != null and _display_override == "":
		_apply_word_layout_immediate()


func get_cloud_shape() -> int:
	if _cloud_shape >= 0:
		return _cloud_shape
	return posmod(bubble_id * 5 + 1, CLOUD_SHAPE_COUNT)


func _cloud_shape_safe_width_scale(y_norm: float) -> float:
	var sid := get_cloud_shape()
	match sid:
		1, 5, 6:
			return 0.96
		3, 4:
			return lerpf(0.94, 0.78, clampf(-y_norm * 0.65 + 0.25, 0.0, 1.0))
		8, 9, 10:
			return 0.88
		_:
			return 0.91


func play_cloud_shape_fusion(from_shape: int, contact_dir: Vector2, prev_stage: float, target_stage: float) -> void:
	if _mat == null or _appearance_profile != WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		return
	_kill_tween(_cloud_fuse_tween)
	var fdir := contact_dir.normalized() if contact_dir.length_squared() > 0.0001 else Vector2.RIGHT
	_cloud_stage_val = clampf(target_stage, 1.0, 4.0)
	_mat.set_shader_parameter("fuse_from_shape", posmod(from_shape, CLOUD_SHAPE_COUNT))
	_mat.set_shader_parameter("fuse_dir", fdir)
	_mat.set_shader_parameter("prev_stage_blend", clampf(prev_stage, 1.0, 4.0))
	_mat.set_shader_parameter("stage_blend", _cloud_stage_val)
	_mat.set_shader_parameter("fuse_progress", 0.0)
	_cloud_fuse_tween = create_tween()
	_cloud_fuse_tween.tween_method(_set_shader_float.bind("fuse_progress"), 0.0, 1.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func set_ice_shape(sid: int) -> void:
	_ice_shape = posmod(sid, ICE_SHAPE_COUNT)
	if _mat != null and _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
		_mat.set_shader_parameter("ice_shape", _ice_shape)
	if _word_container != null and _display_override == "":
		_apply_word_layout_immediate()


func get_ice_shape() -> int:
	if _ice_shape >= 0:
		return _ice_shape
	return posmod(bubble_id * 7 + 3, ICE_SHAPE_COUNT)


func _ice_shape_safe_width_scale(y_norm: float) -> float:
	var sid := get_ice_shape()
	match sid:
		1, 8:
			return 0.96
		2:
			# Rounded Triangle narrows smoothly toward apex (-y)
			return lerpf(0.92, 0.72, clampf(-y_norm * 1.45 + 0.35, 0.0, 1.0))
		5:
			return clampf(0.95 - absf(y_norm) * 0.28, 0.74, 0.95)
		6, 9, 11:
			return 0.87
		7:
			# Rounded Trapezoid wider at base (+y), narrower at crown (-y)
			return lerpf(0.93, 0.79, clampf(-y_norm * 0.8 + 0.45, 0.0, 1.0))
		_:
			return 0.91


func play_ice_shape_fusion(from_shape: int, contact_dir: Vector2, prev_stage: float, target_stage: float) -> void:
	if _mat == null or _appearance_profile != WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
		return
	_kill_tween(_ice_fuse_tween)
	var fdir := contact_dir.normalized() if contact_dir.length_squared() > 0.0001 else Vector2.RIGHT
	_ice_stage_val = clampf(target_stage, 1.0, 4.0)
	_mat.set_shader_parameter("fuse_from_shape", posmod(from_shape, ICE_SHAPE_COUNT))
	_mat.set_shader_parameter("fuse_dir", fdir)
	_mat.set_shader_parameter("prev_stage_blend", clampf(prev_stage, 1.0, 4.0))
	_mat.set_shader_parameter("stage_blend", _ice_stage_val)
	_mat.set_shader_parameter("fuse_progress", 0.0)
	_ice_fuse_tween = create_tween()
	_ice_fuse_tween.tween_method(_set_shader_float.bind("fuse_progress"), 0.0, 1.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func set_ice_variant(vid: int) -> void:
	_ice_variant_override = posmod(vid, 8)


func get_ice_variant() -> int:
	if _ice_variant_override >= 0:
		return _ice_variant_override
	return 0


func get_appearance_profile() -> String:
	return _appearance_profile


func set_kingdom_id(kid: int) -> void:
	if _mat != null:
		_mat.set_shader_parameter("kingdom_id", kid)
	if _chain_overlay != null and is_instance_valid(_chain_overlay):
		_chain_overlay.set_kingdom(kid)


func play_chain_countdown(from_count: int, to_count: int, on_unlocked: Callable = Callable()) -> void:
	_ensure_visuals()
	chain_lock_count = maxi(to_count, 0)
	if to_count == 0:
		# Smoothly glide word label back to geometric center when chains break
		_animate_word_layout([])
	else:
		_apply_word_layout_immediate()
	_refresh_shader_state()
	if _chain_overlay != null and is_instance_valid(_chain_overlay):
		_chain_overlay.play_countdown_transition(from_count, to_count, on_unlocked)
	elif on_unlocked.is_valid() and to_count == 0:
		on_unlocked.call()


func play_chain_lock_rejected() -> void:
	play_error_flash()
	if _chain_overlay != null and is_instance_valid(_chain_overlay) and chain_lock_count > 0:
		_chain_overlay.play_lock_shake()


func play_chain_tutorial_highlight(active: bool) -> void:
	if _chain_overlay != null and is_instance_valid(_chain_overlay) and active:
		_chain_overlay.play_padlock_pulse()
	set_hint_pulse(active)


func get_chain_overlay() -> ChainLockOverlay:
	return _chain_overlay


func set_ember_boost(amt: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("ember_boost", amt)


func _refresh_shader_state() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("kingdom_id", active_kingdom_id)
	_mat.set_shader_parameter("ember_boost", active_ember_boost)
	_mat.set_shader_parameter("wobble_phase", float(bubble_id))
	var is_cat: float = 1.0 if (form == "category_pop" or form == "subcat_transform") else 0.0
	var is_green: float = 1.0 if (form == "stack" and words.size() >= required_size - 1) else 0.0
	var is_pink: float = 1.0 if (form == "stack" and words.size() >= 2 and words.size() < required_size - 1) else 0.0
	_mat.set_shader_parameter("category_cyan", is_cat)
	_mat.set_shader_parameter("stack_green", is_green)
	_mat.set_shader_parameter("stack_pink", is_pink)
	_mat.set_shader_parameter("frozen_amount", 1.0 if frozen_layers > 0 else 0.0)
	_mat.set_shader_parameter("locked_amount", 1.0 if (is_locked and chain_lock_count <= 0) else 0.0)
	if _appearance_profile == WordObjectProfile.PROFILE_ROUNDED_ICE_BLOCK:
		_mat.set_shader_parameter("ice_shape", get_ice_shape())
		var st_target := 4.0 if (form == "category_pop" or form == "subcat_transform") else clampf(float(maxi(words.size(), 1)), 1.0, 4.0)
		_ice_stage_val = st_target
		if _ice_fuse_tween == null or not _ice_fuse_tween.is_valid():
			_mat.set_shader_parameter("stage_blend", st_target)
			_mat.set_shader_parameter("prev_stage_blend", st_target)
			_mat.set_shader_parameter("fuse_progress", 1.0)
	elif _appearance_profile == WordObjectProfile.PROFILE_MAGICAL_CLOUD:
		_mat.set_shader_parameter("cloud_shape", get_cloud_shape())
		var cst_target := 4.0 if (form == "category_pop" or form == "subcat_transform") else clampf(float(maxi(words.size(), 1)), 1.0, 4.0)
		_cloud_stage_val = cst_target
		if _cloud_fuse_tween == null or not _cloud_fuse_tween.is_valid():
			_mat.set_shader_parameter("stage_blend", cst_target)
			_mat.set_shader_parameter("prev_stage_blend", cst_target)
			_mat.set_shader_parameter("fuse_progress", 1.0)
	if _chain_overlay != null and is_instance_valid(_chain_overlay):
		_chain_overlay.set_kingdom(active_kingdom_id)
	refresh_accessibility_patterns()


func refresh_accessibility_patterns() -> void:
	if _colorblind_badge == null or not is_inside_tree():
		return
	var acc := get_node_or_null("/root/AccessibilityService")
	var cb_on: bool = acc != null and bool(acc.get("colorblind_patterns"))
	if not cb_on:
		_colorblind_badge.visible = false
		return
	var glyph := ""
	if frozen_layers > 0:
		glyph = "❄"
	elif is_locked or chain_lock_count > 0:
		glyph = "◆"
	elif is_hidden:
		glyph = "▲"
	elif is_scrambled:
		glyph = "✦"
	elif form == "category_pop" or form == "subcat_transform":
		glyph = "★"
	elif form == "stack" and words.size() >= required_size - 1:
		glyph = "●●"
	elif form == "stack" and words.size() >= 2:
		glyph = "●"
	if glyph == "":
		_colorblind_badge.visible = false
		return
	_colorblind_badge.text = glyph
	_colorblind_badge.position = Vector2(radius * 0.35 - 12.0, -radius * 0.72)
	_colorblind_badge.size = Vector2(28, 22)
	_colorblind_badge.visible = true


func _scramble_word(word: String, seed_id: int) -> String:
	if word.length() <= 3:
		return word
	var chars: Array[String] = []
	for i in word.length():
		chars.append(word.substr(i, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 71 + word.length()
	for i in range(chars.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = chars[i]
		chars[i] = chars[j]
		chars[j] = tmp
	var out: String = "".join(chars)
	if out == word and chars.size() >= 2:
		var t: String = chars[0]
		chars[0] = chars[1]
		chars[1] = t
		out = "".join(chars)
	return out


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _set_shader_float(val: float, param_name: String) -> void:
	if _mat != null:
		_mat.set_shader_parameter(param_name, val)


func _get_shader_float(param_name: String, fallback: float) -> float:
	if _mat == null:
		return fallback
	var v: Variant = _mat.get_shader_parameter(param_name)
	return float(v) if v != null else fallback


class _HammerHighlightNode extends Node2D:
	var _ring_radius: float = 48.0
	var _phase: float = 0.0

	func configure(r: float) -> void:
		_ring_radius = maxf(r, 20.0)
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		_phase += delta * 5.2
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_phase)
		var r_outer: float = _ring_radius * (1.03 + 0.05 * pulse)
		draw_arc(Vector2.ZERO, r_outer, 0.0, TAU, 44, Color(1.0, 0.85, 0.25, 0.28 + 0.22 * pulse), 7.5, true)
		draw_arc(Vector2.ZERO, r_outer - 1.5, 0.0, TAU, 44, Color(1.0, 0.94, 0.55, 0.86 + 0.14 * pulse), 3.0, true)
