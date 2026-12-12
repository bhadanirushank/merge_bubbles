class_name WordObjectProfile
extends RefCounted

## Reusable theme-scoped appearance profile manager for word puzzle objects.
## Keeps physics, collisions, merging rules, and word typography 100% independent of
## surface material rendering. Currently activates custom `molten_stone` appearance strictly
## for Ember Valley (`fire_ember_valley`), while all other 29 themes retain `glass_orb`.
## Extensible to future Ocean Pearls, Frost Crystals, and Celestial Gems.

const PROFILE_GLASS_ORB := "glass_orb"
const PROFILE_MOLTEN_STONE := "molten_stone"

const GLASS_SHADER_PATH := "res://shaders/glass_bubble.gdshader"
const MOLTEN_STONE_SHADER_PATH := "res://shaders/molten_stone.gdshader"
const BASALT_ALBEDO_PATH := "res://assets/textures/stones/molten_basalt_albedo.png"
const BASALT_RELIEF_PATH := "res://assets/textures/stones/molten_basalt_relief.png"

static var _active_theme_id: String = ThemeCatalog.DEFAULT_THEME_ID
static var _active_profile_id: String = PROFILE_GLASS_ORB
static var _albedo_tex: Texture2D = null
static var _relief_tex: Texture2D = null
static var _stone_shader: Shader = null
static var _glass_shader: Shader = null


static func profile_id_for_theme(theme_id: String) -> String:
	# Molten Stone prototype enabled strictly for Ember Valley (`fire_ember_valley`) only.
	if theme_id == "fire_ember_valley":
		return PROFILE_MOLTEN_STONE
	return PROFILE_GLASS_ORB


static func for_theme(theme_id: String) -> Dictionary:
	var pid := profile_id_for_theme(theme_id)
	if pid == PROFILE_MOLTEN_STONE:
		return {
			"profile_id": PROFILE_MOLTEN_STONE,
			"theme_id": theme_id,
			"shader_path": MOLTEN_STONE_SHADER_PATH,
			"albedo_tex": BASALT_ALBEDO_PATH,
			"relief_tex": BASALT_RELIEF_PATH,
			"merge_vfx": "molten_fusion",
			"invalid_vfx": "scorch_shake",
			"destroy_vfx": "magma_shatter",
		}
	return {
		"profile_id": PROFILE_GLASS_ORB,
		"theme_id": theme_id,
		"shader_path": GLASS_SHADER_PATH,
		"albedo_tex": "",
		"relief_tex": "",
		"merge_vfx": "sparkle_burst",
		"invalid_vfx": "error_flash",
		"destroy_vfx": "bubble_fountain",
	}


static func activate_for_theme(theme_id: String) -> String:
	_active_theme_id = theme_id
	_active_profile_id = profile_id_for_theme(theme_id)
	if _active_profile_id == PROFILE_MOLTEN_STONE:
		_ensure_stone_resources()
	else:
		release_unused_resources()
	return _active_profile_id


static func get_active_profile_id() -> String:
	return _active_profile_id


static func is_molten_stone_active() -> bool:
	return _active_profile_id == PROFILE_MOLTEN_STONE


static func get_albedo_texture() -> Texture2D:
	if _albedo_tex == null and ResourceLoader.exists(BASALT_ALBEDO_PATH):
		_albedo_tex = ResourceLoader.load(BASALT_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _albedo_tex


static func get_relief_texture() -> Texture2D:
	if _relief_tex == null and ResourceLoader.exists(BASALT_RELIEF_PATH):
		_relief_tex = ResourceLoader.load(BASALT_RELIEF_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _relief_tex


static func _ensure_stone_resources() -> void:
	if _stone_shader == null and ResourceLoader.exists(MOLTEN_STONE_SHADER_PATH):
		_stone_shader = load(MOLTEN_STONE_SHADER_PATH) as Shader
	get_albedo_texture()
	get_relief_texture()


static func get_shader_for_profile(profile_id: String) -> Shader:
	if profile_id == PROFILE_MOLTEN_STONE:
		if _stone_shader == null and ResourceLoader.exists(MOLTEN_STONE_SHADER_PATH):
			_stone_shader = load(MOLTEN_STONE_SHADER_PATH) as Shader
		return _stone_shader
	if _glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_glass_shader = load(GLASS_SHADER_PATH) as Shader
	return _glass_shader


static func release_unused_resources() -> void:
	_albedo_tex = null
	_relief_tex = null
	if _active_profile_id == PROFILE_MOLTEN_STONE:
		_ensure_stone_resources()


static func clear_runtime_caches() -> void:
	_active_profile_id = PROFILE_GLASS_ORB
	_albedo_tex = null
	_relief_tex = null
