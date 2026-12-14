class_name ChainLockOverlay
extends Node2D

## Visual Category Chain Lock overlay inside BubbleEntity._visual_root.
## Renders kingdom-specific metallic/crystalline chains + central numbered padlock,
## inherits exact physical position/drag/impact deformation, and drives smooth
## non-blocking countdown, crack, and chain-break unlock animations.

const CHAIN_SHADER := preload("res://shaders/chain_lock.gdshader")

var _rect: ColorRect
var _mat: ShaderMaterial
var _num_label: Label
var _badge_root: Node2D

var _radius: float = 48.0
var _kingdom_id: int = 0
var _count: int = 0
var _unlocking: bool = false

var _pulse_tween: Tween
var _num_tween: Tween
var _shake_tween: Tween
var _unlock_tween: Tween


func _ready() -> void:
	mouse_filter_ignore()
	_ensure_nodes()


func mouse_filter_ignore() -> void:
	z_index = 4


func _ensure_nodes() -> void:
	if _rect == null:
		_rect = ColorRect.new()
		_rect.name = "ChainShaderRect"
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = CHAIN_SHADER
		_rect.material = _mat
		add_child(_rect)

	if _badge_root == null:
		_badge_root = Node2D.new()
		_badge_root.name = "PadlockNumberBadge"
		_badge_root.z_index = 2
		add_child(_badge_root)

	if _num_label == null:
		_num_label = Label.new()
		_num_label.name = "ChainCountLabel"
		_num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_num_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_num_label.add_theme_font_override("font", UITheme.get_rounded_font(800))
		_num_label.add_theme_font_size_override("font_size", 26)
		_num_label.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0))
		_num_label.add_theme_color_override("font_outline_color", Color(0.04, 0.10, 0.18, 0.96))
		_num_label.add_theme_constant_override("outline_size", 6)
		var sz := Vector2(36.0, 34.0)
		_num_label.size = sz
		_num_label.custom_minimum_size = sz
		_num_label.pivot_offset = sz * 0.5
		_num_label.position = -sz * 0.5
		_badge_root.add_child(_num_label)


func configure(bubble_radius: float, count: int, kingdom_id: int) -> void:
	_ensure_nodes()
	_radius = maxf(bubble_radius, 24.0)
	_kingdom_id = clampi(kingdom_id, 0, 3)

	var quad_size: float = _radius * 2.48
	_rect.size = Vector2(quad_size, quad_size)
	_rect.position = -_rect.size * 0.5

	# Anchor number directly over padlock body center (padlock_y_offset = 0.34 in normalized r space)
	_badge_root.position = Vector2(0.0, _radius * 0.355)
	var badge_scale: float = clampf(_radius / 48.0, 0.62, 1.30)
	_badge_root.scale = Vector2(badge_scale, badge_scale)

	_apply_kingdom_numeral_palette(_kingdom_id)
	_mat.set_shader_parameter("kingdom_id", _kingdom_id)
	_mat.set_shader_parameter("padlock_y_offset", 0.34)

	if count > 0:
		_kill_unlock_tween()
		_unlocking = false
		_count = count
		visible = true
		modulate.a = 1.0
		_badge_root.visible = true
		_badge_root.modulate.a = 1.0
		_num_label.text = str(count)
		_sync_strength_uniforms(count)
		_mat.set_shader_parameter("unlock_progress", 0.0)
		_mat.set_shader_parameter("crack_progress", 0.0)
	elif not _unlocking:
		_count = 0
		visible = false


func set_kingdom(kingdom_id: int) -> void:
	_ensure_nodes()
	_kingdom_id = clampi(kingdom_id, 0, 3)
	_mat.set_shader_parameter("kingdom_id", _kingdom_id)
	_apply_kingdom_numeral_palette(_kingdom_id)


func _apply_kingdom_numeral_palette(kid: int) -> void:
	if _num_label == null:
		return
	match kid:
		1: # Fire: bright molten amber-white numeral on dark volcanic iron
			_num_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
			_num_label.add_theme_color_override("font_outline_color", Color(0.18, 0.04, 0.02, 0.98))
		2: # Ice: crisp snowy white with deep arctic sapphire outline
			_num_label.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
			_num_label.add_theme_color_override("font_outline_color", Color(0.04, 0.16, 0.34, 0.98))
		3: # Heaven: luminous pearl gold with deep bronze outline
			_num_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88))
			_num_label.add_theme_color_override("font_outline_color", Color(0.26, 0.15, 0.03, 0.98))
		_: # Ocean: bright pearl white with deep navy outline
			_num_label.add_theme_color_override("font_color", Color(0.95, 1.0, 1.0))
			_num_label.add_theme_color_override("font_outline_color", Color(0.03, 0.13, 0.24, 0.98))


func _sync_strength_uniforms(cnt: int) -> void:
	var strength: float = 1.0 if cnt >= 3 else (0.82 if cnt == 2 else 0.58)
	var sec_vis: float = 1.0 if cnt >= 2 else 0.0
	_mat.set_shader_parameter("chain_strength", strength)
	_mat.set_shader_parameter("secondary_visible", sec_vis)


func play_countdown_transition(from_count: int, to_count: int, on_finished: Callable = Callable()) -> void:
	_ensure_nodes()
	_count = maxi(to_count, 0)
	visible = true
	modulate.a = 1.0

	_kill_tween(_pulse_tween)
	_kill_tween(_num_tween)
	_mat.set_shader_parameter("highlight_glow", 1.0)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_mat_float.bind("highlight_glow"), 1.0, 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if to_count > 0:
		_unlocking = false
		# Partial countdown (e.g. 3->2 or 2->1): flash number pop + gradual chain weakening
		_num_label.text = str(from_count)
		_badge_root.visible = true
		_badge_root.modulate.a = 1.0
		_sync_strength_uniforms(from_count)
		_mat.set_shader_parameter("crack_progress", 0.85)
		_num_tween = create_tween()
		_num_tween.tween_property(_num_label, "scale", Vector2(1.38, 1.38), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_num_tween.tween_callback(func() -> void:
			if not is_instance_valid(self):
				return
			_num_label.text = str(to_count)
			_sync_strength_uniforms(to_count)
		)
		_num_tween.parallel().tween_method(_set_mat_float.bind("crack_progress"), 0.85, 0.0, 0.24)
		_num_tween.tween_property(_num_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if on_finished.is_valid():
			_num_tween.tween_callback(on_finished)
	else:
		# Final unlock (1 -> 0): briefly display 0 -> open shackle & snap chains -> fade out
		_kill_unlock_tween()
		_unlocking = true
		_num_label.text = "0"
		_badge_root.visible = true
		_unlock_tween = create_tween()
		_unlock_tween.tween_property(_num_label, "scale", Vector2(1.35, 1.35), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_unlock_tween.parallel().tween_method(_set_mat_float.bind("crack_progress"), 0.0, 1.0, 0.10)
		_unlock_tween.tween_property(_badge_root, "modulate:a", 0.0, 0.10)
		_unlock_tween.parallel().tween_method(_set_mat_float.bind("unlock_progress"), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_unlock_tween.parallel().tween_property(self, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_unlock_tween.tween_callback(func() -> void:
			if not is_instance_valid(self):
				return
			_unlocking = false
			visible = false
			modulate.a = 1.0
			_mat.set_shader_parameter("unlock_progress", 0.0)
			_mat.set_shader_parameter("crack_progress", 0.0)
			if on_finished.is_valid():
				on_finished.call()
		)


func play_lock_shake() -> void:
	_ensure_nodes()
	_kill_tween(_shake_tween)
	_kill_tween(_pulse_tween)
	_mat.set_shader_parameter("reject_flash", 1.0)
	_mat.set_shader_parameter("highlight_glow", 0.85)
	_pulse_tween = create_tween().set_parallel(true)
	_pulse_tween.tween_method(_set_mat_float.bind("reject_flash"), 1.0, 0.0, 0.28)
	_pulse_tween.tween_method(_set_mat_float.bind("highlight_glow"), 0.85, 0.0, 0.28)

	_shake_tween = create_tween()
	var base_y: float = _radius * 0.355
	for dx in [-4.5, 4.5, -3.0, 3.0, -1.5, 0.0]:
		_shake_tween.tween_property(_badge_root, "position", Vector2(dx, base_y), 0.036)
	_shake_tween.parallel().tween_property(self, "rotation", 0.0, 0.036)


func play_padlock_pulse() -> void:
	_ensure_nodes()
	_kill_tween(_pulse_tween)
	_mat.set_shader_parameter("highlight_glow", 0.9)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_mat_float.bind("highlight_glow"), 0.9, 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_num_tween = create_tween()
	_num_tween.tween_property(_num_label, "scale", Vector2(1.22, 1.22), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_num_tween.tween_property(_num_label, "scale", Vector2.ONE, 0.14)


func cleanup() -> void:
	_kill_tween(_pulse_tween)
	_kill_tween(_num_tween)
	_kill_tween(_shake_tween)
	_kill_unlock_tween()
	_unlocking = false


func _kill_unlock_tween() -> void:
	if _unlock_tween != null and _unlock_tween.is_valid():
		_unlock_tween.kill()


func _kill_tween(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


func _set_mat_float(val: float, param: String) -> void:
	if _mat != null:
		_mat.set_shader_parameter(param, val)
