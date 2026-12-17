class_name ArkPanel
extends PanelContainer

## Glass panel surface with realm-harmonized border, soft drop shadow,
## and configurable inner padding.

@export var realm: String = "ocean"
@export var raised: bool = false
@export var radius: int = ArkTokens.RADIUS_MD
@export var padding: int = ArkTokens.SPACE_LG


func _ready() -> void:
	_apply_style()


func set_realm(next_realm: String) -> void:
	realm = next_realm
	_apply_style()


func set_raised(is_raised: bool) -> void:
	raised = is_raised
	_apply_style()


func _apply_style() -> void:
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var bg: Color = rt["surface_raised"] if raised else rt["surface"]
	var border: Color = rt["edge"]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.92)
	sb.border_color = Color(border.r, border.g, border.b, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	sb.shadow_color = ArkTokens.SHADOW_SOFT
	sb.shadow_size = 10 if raised else 6
	sb.shadow_offset = Vector2(0, 4 if raised else 2)
	add_theme_stylebox_override("panel", sb)
