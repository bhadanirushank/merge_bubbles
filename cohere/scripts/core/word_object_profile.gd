class_name WordObjectProfile
extends RefCounted

## Reusable theme-scoped appearance profile manager for word puzzle objects.
## Keeps physics, collisions, merging rules, and word typography 100% independent of
## surface material rendering. Currently activates custom `molten_stone` appearance strictly
## for Ember Valley (`fire_ember_valley`), while all other 29 themes retain `glass_orb`.
## Extensible to future Ocean Pearls, Frost Crystals, and Celestial Gems.

const PROFILE_GLASS_ORB := "glass_orb"
const PROFILE_MOLTEN_STONE := "molten_stone"
const PROFILE_OCEAN_PEARL := "ocean_pearl"
const PROFILE_ROUNDED_ICE_BLOCK := "rounded_ice_block"
const PROFILE_MAGICAL_CLOUD := "magical_cloud"

const GLASS_SHADER_PATH := "res://shaders/glass_bubble.gdshader"
const MOLTEN_STONE_SHADER_PATH := "res://shaders/molten_stone.gdshader"
const OCEAN_PEARL_SHADER_PATH := "res://shaders/ocean_pearl.gdshader"
const ROUNDED_ICE_SHADER_PATH := "res://shaders/rounded_ice_block.gdshader"
const MAGICAL_CLOUD_SHADER_PATH := "res://shaders/magical_cloud.gdshader"
const BASALT_ALBEDO_PATH := "res://assets/textures/stones/molten_basalt_albedo.png"
const BASALT_RELIEF_PATH := "res://assets/textures/stones/molten_basalt_relief.png"
const PEARL_ALBEDO_PATH := "res://assets/textures/pearls/ocean_pearl_albedo.png"
const ROYAL_PEARL_ALBEDO_PATH := "res://assets/textures/pearls/ocean_royal_pearl_albedo.png"
const PEARL_RELIEF_PATH := "res://assets/textures/pearls/ocean_pearl_relief.png"
const PEARL_PARTICLES_PATH := "res://assets/textures/pearls/ocean_pearl_particles.png"
const ICE_ALBEDO_PATH := "res://assets/textures/ice_blocks/ice_block_base.png"
const ROYAL_ICE_ALBEDO_PATH := "res://assets/textures/ice_blocks/ice_block_royal.png"
const ICE_RELIEF_PATH := "res://assets/textures/ice_blocks/ice_block_relief.png"
const CLOUD_ALBEDO_PATH := "res://assets/textures/clouds/cloud_albedo.png"
const ROYAL_CLOUD_ALBEDO_PATH := "res://assets/textures/clouds/cloud_royal_albedo.png"
const CLOUD_RELIEF_PATH := "res://assets/textures/clouds/cloud_relief.png"

static var _active_theme_id: String = ThemeCatalog.DEFAULT_THEME_ID
static var _active_profile_id: String = PROFILE_GLASS_ORB
static var _albedo_tex: Texture2D = null
static var _relief_tex: Texture2D = null
static var _pearl_albedo_tex: Texture2D = null
static var _royal_pearl_albedo_tex: Texture2D = null
static var _pearl_relief_tex: Texture2D = null
static var _ice_albedo_tex: Texture2D = null
static var _royal_ice_albedo_tex: Texture2D = null
static var _ice_relief_tex: Texture2D = null
static var _cloud_albedo_tex: Texture2D = null
static var _royal_cloud_albedo_tex: Texture2D = null
static var _cloud_relief_tex: Texture2D = null
static var _stone_shader: Shader = null
static var _pearl_shader: Shader = null
static var _ice_shader: Shader = null
static var _cloud_shader: Shader = null
static var _glass_shader: Shader = null


static func profile_id_for_theme(theme_id: String) -> String:
	# Molten Stone across Fire Kingdom; Ocean Pearls for Coral Lagoon;
	# Rounded Ice Blocks across Ice Kingdom; Magical Clouds across Heaven Kingdom.
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	if canonical.begins_with("fire_"):
		return PROFILE_MOLTEN_STONE
	if canonical == "ocean_coral_lagoon":
		return PROFILE_OCEAN_PEARL
	if canonical.begins_with("ice_"):
		return PROFILE_ROUNDED_ICE_BLOCK
	if canonical.begins_with("heaven_"):
		return PROFILE_MAGICAL_CLOUD
	return PROFILE_GLASS_ORB


static func for_theme(theme_id: String) -> Dictionary:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var pid := profile_id_for_theme(canonical)
	if pid == PROFILE_MOLTEN_STONE:
		return {
			"profile_id": PROFILE_MOLTEN_STONE,
			"theme_id": canonical,
			"shader_path": MOLTEN_STONE_SHADER_PATH,
			"albedo_tex": BASALT_ALBEDO_PATH,
			"relief_tex": BASALT_RELIEF_PATH,
			"sound_profile": PROFILE_MOLTEN_STONE,
			"merge_vfx": "molten_fusion",
			"invalid_vfx": "scorch_shake",
			"destroy_vfx": "magma_shatter",
		}
	if pid == PROFILE_OCEAN_PEARL:
		return {
			"profile_id": PROFILE_OCEAN_PEARL,
			"theme_id": canonical,
			"shader_path": OCEAN_PEARL_SHADER_PATH,
			"albedo_tex": PEARL_ALBEDO_PATH,
			"royal_albedo_tex": ROYAL_PEARL_ALBEDO_PATH,
			"relief_tex": PEARL_RELIEF_PATH,
			"particles_tex": PEARL_PARTICLES_PATH,
			"merge_vfx": "pearl_fusion",
			"invalid_vfx": "pearl_reject",
			"destroy_vfx": "pearl_shatter",
		}
	if pid == PROFILE_ROUNDED_ICE_BLOCK:
		return {
			"profile_id": PROFILE_ROUNDED_ICE_BLOCK,
			"theme_id": canonical,
			"shader_path": ROUNDED_ICE_SHADER_PATH,
			"albedo_tex": ICE_ALBEDO_PATH,
			"royal_albedo_tex": ROYAL_ICE_ALBEDO_PATH,
			"relief_tex": ICE_RELIEF_PATH,
			"sound_profile": "ice_block",
			"merge_vfx": "ice_fusion",
			"invalid_vfx": "ice_reject",
			"destroy_vfx": "ice_shatter",
		}
	if pid == PROFILE_MAGICAL_CLOUD:
		return {
			"profile_id": PROFILE_MAGICAL_CLOUD,
			"theme_id": canonical,
			"shader_path": MAGICAL_CLOUD_SHADER_PATH,
			"albedo_tex": CLOUD_ALBEDO_PATH,
			"royal_albedo_tex": ROYAL_CLOUD_ALBEDO_PATH,
			"relief_tex": CLOUD_RELIEF_PATH,
			"sound_profile": PROFILE_MAGICAL_CLOUD,
			"merge_vfx": "cloud_fusion",
			"invalid_vfx": "cloud_reject",
			"destroy_vfx": "cloud_dissolve",
		}
	return {
		"profile_id": PROFILE_GLASS_ORB,
		"theme_id": canonical,
		"shader_path": GLASS_SHADER_PATH,
		"albedo_tex": "",
		"relief_tex": "",
		"merge_vfx": "sparkle_burst",
		"invalid_vfx": "error_flash",
		"destroy_vfx": "bubble_fountain",
	}


static func activate_for_theme(theme_id: String) -> String:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	_active_theme_id = canonical
	_active_profile_id = profile_id_for_theme(canonical)
	if _active_profile_id == PROFILE_MOLTEN_STONE:
		_release_pearl_resources()
		_release_ice_resources()
		_release_cloud_resources()
		_ensure_stone_resources()
	elif _active_profile_id == PROFILE_OCEAN_PEARL:
		_release_stone_resources()
		_release_ice_resources()
		_release_cloud_resources()
		_ensure_pearl_resources()
	elif _active_profile_id == PROFILE_ROUNDED_ICE_BLOCK:
		_release_stone_resources()
		_release_pearl_resources()
		_release_cloud_resources()
		_ensure_ice_resources()
	elif _active_profile_id == PROFILE_MAGICAL_CLOUD:
		_release_stone_resources()
		_release_pearl_resources()
		_release_ice_resources()
		_ensure_cloud_resources()
	else:
		release_unused_resources()
	return _active_profile_id


static func get_active_theme_id() -> String:
	return _active_theme_id


static func get_active_profile_id() -> String:
	return _active_profile_id


static func is_molten_stone_active() -> bool:
	return _active_profile_id == PROFILE_MOLTEN_STONE


static func is_ocean_pearl_active() -> bool:
	return _active_profile_id == PROFILE_OCEAN_PEARL


static func is_rounded_ice_block_active() -> bool:
	return _active_profile_id == PROFILE_ROUNDED_ICE_BLOCK


static func is_magical_cloud_active() -> bool:
	return _active_profile_id == PROFILE_MAGICAL_CLOUD


static func get_albedo_texture() -> Texture2D:
	if _albedo_tex == null and ResourceLoader.exists(BASALT_ALBEDO_PATH):
		_albedo_tex = ResourceLoader.load(BASALT_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _albedo_tex


static func get_relief_texture() -> Texture2D:
	if _relief_tex == null and ResourceLoader.exists(BASALT_RELIEF_PATH):
		_relief_tex = ResourceLoader.load(BASALT_RELIEF_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _relief_tex


static func get_pearl_albedo_texture() -> Texture2D:
	if _pearl_albedo_tex == null and ResourceLoader.exists(PEARL_ALBEDO_PATH):
		_pearl_albedo_tex = ResourceLoader.load(PEARL_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _pearl_albedo_tex


static func get_royal_pearl_albedo_texture() -> Texture2D:
	if _royal_pearl_albedo_tex == null and ResourceLoader.exists(ROYAL_PEARL_ALBEDO_PATH):
		_royal_pearl_albedo_tex = ResourceLoader.load(ROYAL_PEARL_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _royal_pearl_albedo_tex


static func get_pearl_relief_texture() -> Texture2D:
	if _pearl_relief_tex == null and ResourceLoader.exists(PEARL_RELIEF_PATH):
		_pearl_relief_tex = ResourceLoader.load(PEARL_RELIEF_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _pearl_relief_tex


static func get_ice_albedo_texture() -> Texture2D:
	if _ice_albedo_tex == null and ResourceLoader.exists(ICE_ALBEDO_PATH):
		_ice_albedo_tex = ResourceLoader.load(ICE_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _ice_albedo_tex


static func get_ice_royal_albedo_texture() -> Texture2D:
	if _royal_ice_albedo_tex == null and ResourceLoader.exists(ROYAL_ICE_ALBEDO_PATH):
		_royal_ice_albedo_tex = ResourceLoader.load(ROYAL_ICE_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _royal_ice_albedo_tex


static func get_ice_relief_texture() -> Texture2D:
	if _ice_relief_tex == null and ResourceLoader.exists(ICE_RELIEF_PATH):
		_ice_relief_tex = ResourceLoader.load(ICE_RELIEF_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _ice_relief_tex


static func get_cloud_albedo_texture() -> Texture2D:
	if _cloud_albedo_tex == null and ResourceLoader.exists(CLOUD_ALBEDO_PATH):
		_cloud_albedo_tex = ResourceLoader.load(CLOUD_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _cloud_albedo_tex


static func get_cloud_royal_albedo_texture() -> Texture2D:
	if _royal_cloud_albedo_tex == null and ResourceLoader.exists(ROYAL_CLOUD_ALBEDO_PATH):
		_royal_cloud_albedo_tex = ResourceLoader.load(ROYAL_CLOUD_ALBEDO_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _royal_cloud_albedo_tex


static func get_cloud_relief_texture() -> Texture2D:
	if _cloud_relief_tex == null and ResourceLoader.exists(CLOUD_RELIEF_PATH):
		_cloud_relief_tex = ResourceLoader.load(CLOUD_RELIEF_PATH, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	return _cloud_relief_tex


static func _ensure_stone_resources() -> void:
	if _stone_shader == null and ResourceLoader.exists(MOLTEN_STONE_SHADER_PATH):
		_stone_shader = load(MOLTEN_STONE_SHADER_PATH) as Shader
	get_albedo_texture()
	get_relief_texture()


static func _ensure_pearl_resources() -> void:
	if _pearl_shader == null and ResourceLoader.exists(OCEAN_PEARL_SHADER_PATH):
		_pearl_shader = load(OCEAN_PEARL_SHADER_PATH) as Shader
	get_pearl_albedo_texture()
	get_royal_pearl_albedo_texture()
	get_pearl_relief_texture()


static func _ensure_ice_resources() -> void:
	if _ice_shader == null and ResourceLoader.exists(ROUNDED_ICE_SHADER_PATH):
		_ice_shader = load(ROUNDED_ICE_SHADER_PATH) as Shader
	get_ice_albedo_texture()
	get_ice_royal_albedo_texture()
	get_ice_relief_texture()


static func _ensure_cloud_resources() -> void:
	if _cloud_shader == null and ResourceLoader.exists(MAGICAL_CLOUD_SHADER_PATH):
		_cloud_shader = load(MAGICAL_CLOUD_SHADER_PATH) as Shader
	get_cloud_albedo_texture()
	get_cloud_royal_albedo_texture()
	get_cloud_relief_texture()


static func get_shader_for_profile(profile_id: String) -> Shader:
	if profile_id == PROFILE_MOLTEN_STONE:
		if _stone_shader == null and ResourceLoader.exists(MOLTEN_STONE_SHADER_PATH):
			_stone_shader = load(MOLTEN_STONE_SHADER_PATH) as Shader
		return _stone_shader
	if profile_id == PROFILE_OCEAN_PEARL:
		if _pearl_shader == null and ResourceLoader.exists(OCEAN_PEARL_SHADER_PATH):
			_pearl_shader = load(OCEAN_PEARL_SHADER_PATH) as Shader
		return _pearl_shader
	if profile_id == PROFILE_ROUNDED_ICE_BLOCK:
		if _ice_shader == null and ResourceLoader.exists(ROUNDED_ICE_SHADER_PATH):
			_ice_shader = load(ROUNDED_ICE_SHADER_PATH) as Shader
		return _ice_shader
	if profile_id == PROFILE_MAGICAL_CLOUD:
		if _cloud_shader == null and ResourceLoader.exists(MAGICAL_CLOUD_SHADER_PATH):
			_cloud_shader = load(MAGICAL_CLOUD_SHADER_PATH) as Shader
		return _cloud_shader
	if _glass_shader == null and ResourceLoader.exists(GLASS_SHADER_PATH):
		_glass_shader = load(GLASS_SHADER_PATH) as Shader
	return _glass_shader


static func _release_stone_resources() -> void:
	_albedo_tex = null
	_relief_tex = null


static func _release_pearl_resources() -> void:
	_pearl_albedo_tex = null
	_royal_pearl_albedo_tex = null
	_pearl_relief_tex = null


static func _release_ice_resources() -> void:
	_ice_albedo_tex = null
	_royal_ice_albedo_tex = null
	_ice_relief_tex = null


static func _release_cloud_resources() -> void:
	_cloud_albedo_tex = null
	_royal_cloud_albedo_tex = null
	_cloud_relief_tex = null


static func release_unused_resources() -> void:
	_release_stone_resources()
	_release_pearl_resources()
	_release_ice_resources()
	_release_cloud_resources()
	if _active_profile_id == PROFILE_MOLTEN_STONE:
		_ensure_stone_resources()
	elif _active_profile_id == PROFILE_OCEAN_PEARL:
		_ensure_pearl_resources()
	elif _active_profile_id == PROFILE_ROUNDED_ICE_BLOCK:
		_ensure_ice_resources()
	elif _active_profile_id == PROFILE_MAGICAL_CLOUD:
		_ensure_cloud_resources()


static func clear_runtime_caches() -> void:
	_active_profile_id = PROFILE_GLASS_ORB
	_release_stone_resources()
	_release_pearl_resources()
	_release_ice_resources()
	_release_cloud_resources()
