class_name TutorialHand
extends Control

## Reusable animated 3D cartoon glove hand cursor.
## Node position aligns directly to the pointing index fingertip contact point.

const GLOVE_TEX := preload("res://assets/textures/hand_pointer.png")
const HAND_SIZE := Vector2(104.0, 104.0)
const FINGERTIP_UV := Vector2(0.2371, 0.3139)

@onready var _icon: TextureRect = $Icon


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ZERO
	size = Vector2.ZERO
	if _icon == null:
		_icon = TextureRect.new()
		_icon.name = "Icon"
		add_child(_icon)
	_icon.texture = GLOVE_TEX
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.size = HAND_SIZE
	_icon.position = -(HAND_SIZE * FINGERTIP_UV)
	_icon.pivot_offset = HAND_SIZE * FINGERTIP_UV
	visible = false


func get_fingertip_offset() -> Vector2:
	return HAND_SIZE * FINGERTIP_UV


func set_tip_position(tip_pos: Vector2) -> void:
	position = tip_pos


func set_press_scale(s: float) -> void:
	if _icon != null:
		_icon.scale = Vector2(s, s)


func reset_visual() -> void:
	visible = false
	modulate.a = 0.0
	if _icon != null:
		_icon.scale = Vector2.ONE
