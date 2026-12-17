class_name ArkRealmBackdrop
extends Control

## Layered realm backdrop using existing ThemeCatalog textures + realm tint scrim
## and optional parallax drift (disabled automatically under Reduce Motion).

const REALM_BG_PATHS := {
	"ocean": "res://assets/textures/themes/coral_lagoon.png",
	"fire": "res://assets/textures/themes/fire_ember_valley.png",
	"ice": "res://assets/textures/themes/ice_frost_valley.png",
	"heaven": "res://assets/textures/themes/heaven_cloud_garden.png",
}

@export var realm: String = "ocean"

var _bg_rect: TextureRect
var _tint_rect: ColorRect
var _parallax_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_ensure_layers()
	set_realm(realm)


func _ensure_layers() -> void:
	if _bg_rect != null:
		return
	_bg_rect = TextureRect.new()
	_bg_rect.name = "BackdropTexture"
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.offset_left = -16.0
	_bg_rect.offset_top = -16.0
	_bg_rect.offset_right = 16.0
	_bg_rect.offset_bottom = 16.0
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_tint_rect = ColorRect.new()
	_tint_rect.name = "RealmTintOverlay"
	_tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tint_rect)


func set_realm(next_realm: String) -> void:
	realm = next_realm.to_lower() if REALM_BG_PATHS.has(next_realm.to_lower()) else "ocean"
	_ensure_layers()
	var path: String = REALM_BG_PATHS[realm]
	if ResourceLoader.exists(path):
		_bg_rect.texture = load(path) as Texture2D
	var rt: Dictionary = ArkTokens.get_realm_tokens(realm)
	var surf: Color = rt["surface"]
	_tint_rect.color = Color(surf.r, surf.g, surf.b, 0.32)


func set_parallax(offset: Vector2) -> void:
	_ensure_layers()
	var mk := get_node_or_null("/root/MotionKit")
	if mk != null and bool(mk.call("is_reduce_motion")):
		_parallax_offset = Vector2.ZERO
	else:
		_parallax_offset = Vector2(clampf(offset.x, -14.0, 14.0), clampf(offset.y, -14.0, 14.0))
	_bg_rect.position = _parallax_offset
