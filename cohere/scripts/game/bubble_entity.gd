class_name BubbleEntity
extends Node2D

## Visual & physical bubble entity backed by glass_bubble.gdshader.
## Separates logical data from GPU shader state, squash/stretch, and word typography.

const BUBBLE_SHADER := preload("res://shaders/glass_bubble.gdshader")
const LOCK_TEX := preload("res://assets/textures/icon_lock.png")

var bubble_id: int = 0
var words := PackedStringArray()
var set_id: String = ""
var form: String = "word"
var required_size: int = 4
var frozen_layers: int = 0
var is_locked: bool = false
var is_hidden: bool = false
var is_scrambled: bool = false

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

var _sphere_rect: ColorRect
var _mat: ShaderMaterial
var _label: Label
var _lock_icon: Sprite2D
var _state_tween: Tween
var _punch_tween: Tween
var _drag_tween: Tween
var _return_tween: Tween
var _error_tween: Tween
var _display_override: String = ""
var _base_radius: float = 48.0


func _ready() -> void:
	_ensure_visuals()


func setup_from_data(data: Dictionary, spec: Dictionary, base_r: float = 48.0) -> void:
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

	_ensure_visuals()
	_refresh_layout()
	_refresh_shader_state()
	wake()


func set_display_override(text_override: String) -> void:
	_display_override = text_override
	_refresh_layout()


func is_interactable() -> bool:
	return not is_visual_proxy and not is_transforming and not is_returning and frozen_layers <= 0 and not is_locked


func wake() -> void:
	is_sleeping = false
	calm_frames = 0


func get_mass() -> float:
	var ratio: float = radius / maxf(_base_radius, 1.0)
	return maxf(ratio * ratio, 1.0)


func set_proxy_appearance(alpha: float, glow: float = 0.85) -> void:
	is_visual_proxy = true
	var ghost_a: float = clampf(alpha * 0.68, 0.0, 0.65)
	modulate.a = ghost_a
	if _label != null:
		_label.modulate.a = 0.72
		_label.add_theme_constant_override("outline_size", 3)
	if _mat != null:
		_mat.set_shader_parameter("drag_alpha", ghost_a)
		_mat.set_shader_parameter("select_glow", glow)


func cancel_active_tweens() -> void:
	for tw in [_state_tween, _punch_tween, _drag_tween, _return_tween, _error_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	if _mat != null:
		_mat.set_shader_parameter("error_flash", 0.0)
		_mat.set_shader_parameter("select_glow", 0.0)
		_mat.set_shader_parameter("drag_alpha", 1.0)


func set_dragging(dragging: bool) -> void:
	is_dragging = dragging
	z_index = 45 if dragging else 1
	if _mat == null:
		return
	if _drag_tween != null and _drag_tween.is_valid():
		_drag_tween.kill()
	_drag_tween = create_tween().set_parallel(true)
	_drag_tween.tween_property(self, "scale", Vector2.ONE * (AnimationConfig.DRAG_PICKUP_SCALE if dragging else 1.0), AnimationConfig.DRAG_PICKUP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_drag_tween.tween_method(_set_shader_float.bind("drag_alpha"), _get_shader_float("drag_alpha", 1.0), AnimationConfig.DRAG_ALPHA if dragging else 1.0, AnimationConfig.DRAG_PICKUP_TIME)
	_drag_tween.tween_method(_set_shader_float.bind("select_glow"), _get_shader_float("select_glow", 0.0), 1.0 if dragging else 0.0, AnimationConfig.DRAG_PICKUP_TIME)


func play_return_to_origin(session: DragSession, duration: float, on_finished: Callable) -> void:
	is_dragging = false
	is_returning = true
	velocity = Vector2.ZERO
	z_index = 42
	if _drag_tween != null and _drag_tween.is_valid():
		_drag_tween.kill()
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = create_tween().set_parallel(true)
	_return_tween.tween_property(self, "position", session.origin_pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, "scale", session.origin_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, "rotation", session.origin_rotation, duration)
	if _mat != null:
		_return_tween.tween_method(_set_shader_float.bind("drag_alpha"), _get_shader_float("drag_alpha", 1.0), 1.0, duration * 0.7)
		_return_tween.tween_method(_set_shader_float.bind("select_glow"), _get_shader_float("select_glow", 0.0), 0.0, duration * 0.6)
	_return_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			position = session.origin_pos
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


func play_merge_punch() -> void:
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	scale = AnimationConfig.MERGE_PUNCH_SCALE
	_punch_tween = create_tween()
	_punch_tween.tween_property(self, "scale", Vector2.ONE, AnimationConfig.MERGE_PUNCH_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _label != null:
		_label.scale = Vector2(0.84, 0.84)
		var ltw := _label.create_tween()
		ltw.tween_property(_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_nudge_bounce() -> void:
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	scale = Vector2(1.12, 0.90)
	_punch_tween = create_tween()
	_punch_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_error_flash() -> void:
	if _error_tween != null and _error_tween.is_valid():
		_error_tween.kill()
	if _mat != null:
		_mat.set_shader_parameter("error_flash", 1.0)
	_error_tween = create_tween()
	_error_tween.tween_interval(AnimationConfig.INVALID_FLASH_HOLD)
	_error_tween.tween_method(_set_shader_float.bind("error_flash"), 1.0, 0.0, AnimationConfig.INVALID_FLASH_FADE)
	if _label != null:
		var shake := create_tween()
		for dx in [-8.0, 8.0, -5.0, 5.0, 0.0]:
			shake.tween_property(_label, "position:x", -_label.size.x * 0.5 + dx, 0.05)


func play_category_transform(title_text: String) -> void:
	is_transforming = true
	if _mat != null:
		var tw := create_tween()
		tw.tween_method(_set_shader_float.bind("category_cyan"), _get_shader_float("category_cyan", 0.0), 1.0, 0.25)
	if _label != null:
		var ltw := create_tween()
		ltw.tween_property(_label, "modulate:a", 0.0, AnimationConfig.CAT_WORDS_FADE_TIME * 0.6)
		ltw.tween_callback(func() -> void:
			if is_instance_valid(self):
				set_display_override(title_text)
				_label.scale = Vector2(0.7, 0.7)
		)
		ltw.tween_property(_label, "modulate:a", 1.0, 0.18)
		ltw.parallel().tween_property(_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_pop_shrink() -> Tween:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ZERO, AnimationConfig.CAT_POP_SHRINK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, AnimationConfig.CAT_POP_SHRINK_TIME)
	return tw


func _process(_delta: float) -> void:
	if _label == null:
		return
	if is_visual_proxy:
		_label.position.y = -_label.size.y * 0.5
		if _mat != null:
			_mat.set_shader_parameter("squash", Vector2.ONE)
		return
	var bob: float = sin(Time.get_ticks_msec() / 460.0 + float(bubble_id) * 1.37) * 1.4
	_label.position.y = -_label.size.y * 0.5 + bob
	if _mat != null and not is_dragging and not is_returning:
		var spd: float = clampf(velocity.length() / 420.0, 0.0, 0.12)
		var sx: float = 1.0 - spd * 0.45
		var sy: float = 1.0 + spd * 0.45
		_mat.set_shader_parameter("squash", Vector2(sx, sy))
		_mat.set_shader_parameter("wobble_phase", float(bubble_id) + velocity.length() * 0.01)


func _ensure_visuals() -> void:
	if _sphere_rect == null:
		_sphere_rect = ColorRect.new()
		_sphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = BUBBLE_SHADER
		_sphere_rect.material = _mat
		add_child(_sphere_rect)

	if _label == null:
		_label = Label.new()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.add_theme_font_override("font", UITheme.get_rounded_font(700))
		_label.add_theme_color_override("font_color", Color(0.99, 0.995, 1.0))
		_label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.24, 0.92))
		_label.add_theme_color_override("font_shadow_color", Color(0.01, 0.03, 0.12, 0.72))
		_label.add_theme_constant_override("outline_size", 5)
		_label.add_theme_constant_override("shadow_offset_x", 0)
		_label.add_theme_constant_override("shadow_offset_y", 2)
		_label.add_theme_constant_override("shadow_outline_size", 2)
		_label.add_theme_constant_override("line_spacing", 0)
		add_child(_label)

	if _lock_icon == null:
		_lock_icon = Sprite2D.new()
		_lock_icon.texture = LOCK_TEX
		_lock_icon.scale = Vector2(0.32, 0.32)
		_lock_icon.visible = false
		add_child(_lock_icon)


func _refresh_layout() -> void:
	var quad_size: float = radius * 2.28
	_sphere_rect.size = Vector2(quad_size, quad_size)
	_sphere_rect.position = -_sphere_rect.size * 0.5

	var lines: PackedStringArray = PackedStringArray()
	if _display_override != "":
		lines.append(_display_override)
	elif is_hidden:
		lines.append("???")
	else:
		for w in words:
			var ws: String = str(w)
			if is_scrambled and words.size() == 1:
				ws = _scramble_word(ws, bubble_id)
			lines.append(ws)

	_label.text = "\n".join(lines)

	var max_chars: int = 1
	for line in lines:
		max_chars = maxi(max_chars, str(line).length())

	# Dynamically fit chunky rounded word size matching reference circle occupancy without clipping
	var base_font: float = radius * 0.44
	if lines.size() >= 3:
		base_font = radius * 0.29
	elif lines.size() == 2:
		base_font = radius * 0.36
	var width_fit: float = (radius * 1.66) / maxf(float(max_chars) * 0.54, 1.0)
	var font_px: int = clampi(int(minf(base_font, width_fit)), 11, 24)
	_label.add_theme_font_size_override("font_size", font_px)
	_label.size = Vector2(radius * 1.88, radius * 1.88)
	_label.pivot_offset = _label.size * 0.5
	_label.position = -_label.size * 0.5

	if _lock_icon != null:
		_lock_icon.visible = is_locked
		_lock_icon.position = Vector2(radius * 0.52, -radius * 0.52)


func _refresh_shader_state() -> void:
	if _mat == null:
		return
	var is_cat: float = 1.0 if (form == "category_pop" or form == "subcat_transform") else 0.0
	var is_green: float = 1.0 if (form == "stack" and words.size() >= required_size - 1) else 0.0
	var is_pink: float = 1.0 if (form == "stack" and words.size() >= 2 and words.size() < required_size - 1) else 0.0
	_mat.set_shader_parameter("category_cyan", is_cat)
	_mat.set_shader_parameter("stack_green", is_green)
	_mat.set_shader_parameter("stack_pink", is_pink)
	_mat.set_shader_parameter("frozen_amount", 1.0 if frozen_layers > 0 else 0.0)
	_mat.set_shader_parameter("locked_amount", 1.0 if is_locked else 0.0)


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


func _set_shader_float(val: float, param_name: String) -> void:
	if _mat != null:
		_mat.set_shader_parameter(param_name, val)


func _get_shader_float(param_name: String, fallback: float) -> float:
	if _mat == null:
		return fallback
	var v: Variant = _mat.get_shader_parameter(param_name)
	return float(v) if v != null else fallback
