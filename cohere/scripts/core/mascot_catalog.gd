class_name MascotCatalog
extends RefCounted

## Data-driven catalog of animated animal mascots keyed by stable IDs.
## Designed for Ocean Kingdom's 6 unique animals while supporting extensible
## per-theme assignments for Fire, Ice, and Heaven kingdoms.

const DEFAULT_MASCOT_ID := "mascot_ocean_octopus"
const MAX_POSE_CACHE := 6

static var _pose_lru_order: Array[String] = []
static var _pose_cache: Dictionary = {}
static var _portrait_cache: Dictionary = {}


static func clear_runtime_caches() -> void:
	_pose_lru_order.clear()
	_pose_cache.clear()
	_portrait_cache.clear()


static func evict_unused_except(active_mascot_id: String) -> void:
	var keep_prefix := active_mascot_id + ":"
	var survivors: Array[String] = []
	for k in _pose_lru_order:
		if k.begins_with(keep_prefix) or k.begins_with(DEFAULT_MASCOT_ID + ":"):
			survivors.append(k)
		else:
			_pose_cache.erase(k)
	_pose_lru_order = survivors


static func all_mascots() -> Array[Dictionary]:
	return [
		{
			"id": "mascot_ocean_octopus",
			"species": "octopus",
			"species_index": 0,
			"name": "Baby Octopus",
			"kingdom": "ocean",
			"theme_id": "ocean_coral_lagoon",
			"animation_profile": "octopus_tentacles",
			"personality": "Cheerful, bouncy, and welcoming",
			"display_scale": Vector2(1.00, 1.00),
			"display_offset": Vector2(0.0, 0.0),
			"win_scale": Vector2(1.00, 1.00),
			"sad_scale": Vector2(1.00, 1.00),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.365, 0.455),
			"eye_r": Vector2(0.635, 0.455),
			"eye_rad": 0.088,
			"lid_color": Color("#5ED2D6"),
			"sparkle_color": Color("#42D9D0"),
			"textures": {
				"idle": "res://assets/textures/mascot_home.png",
				"win": "res://assets/textures/mascot_win.png",
				"sad": "res://assets/textures/mascot_sad.png",
				"sleep": "res://assets/textures/mascot_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_octopus_portrait.png",
			},
		},
		{
			"id": "mascot_ocean_turtle",
			"species": "turtle",
			"species_index": 1,
			"name": "Baby Sea Turtle",
			"kingdom": "ocean",
			"theme_id": "ocean_lost_atlantis",
			"animation_profile": "turtle_flippers",
			"personality": "Calm, curious, and wise",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.04, 1.04),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.245, 0.405),
			"eye_r": Vector2(0.415, 0.422),
			"eye_rad": 0.080,
			"lid_color": Color("#6AD7C4"),
			"sparkle_color": Color("#FFE0A3"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ocean_turtle_home.png",
				"win": "res://assets/textures/mascots/mascot_ocean_turtle_win.png",
				"sad": "res://assets/textures/mascots/mascot_ocean_turtle_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ocean_turtle_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_turtle_portrait.png",
			},
		},
		{
			"id": "mascot_ocean_jellyfish",
			"species": "jellyfish",
			"species_index": 2,
			"name": "Baby Jellyfish",
			"kingdom": "ocean",
			"theme_id": "ocean_jellyfish_forest",
			"animation_profile": "jellyfish_bell",
			"personality": "Dreamy, gentle, and glowing",
			"display_scale": Vector2(1.02, 1.02),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.04, 1.04),
			"sad_scale": Vector2(1.02, 1.02),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.312, 0.405),
			"eye_r": Vector2(0.562, 0.405),
			"eye_rad": 0.088,
			"lid_color": Color("#C7B0DA"),
			"sparkle_color": Color("#FF9CD8"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ocean_jellyfish_home.png",
				"win": "res://assets/textures/mascots/mascot_ocean_jellyfish_win.png",
				"sad": "res://assets/textures/mascots/mascot_ocean_jellyfish_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ocean_jellyfish_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_jellyfish_portrait.png",
			},
		},
		{
			"id": "mascot_ocean_clownfish",
			"species": "clownfish",
			"species_index": 3,
			"name": "Baby Clownfish",
			"kingdom": "ocean",
			"theme_id": "ocean_treasure_bay",
			"animation_profile": "clownfish_swim",
			"personality": "Energetic, playful, and adventurous",
			"display_scale": Vector2(1.05, 1.05),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.238, 0.468),
			"eye_r": Vector2(0.408, 0.466),
			"eye_rad": 0.080,
			"lid_color": Color("#F49342"),
			"sparkle_color": Color("#FFC966"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ocean_clownfish_home.png",
				"win": "res://assets/textures/mascots/mascot_ocean_clownfish_win.png",
				"sad": "res://assets/textures/mascots/mascot_ocean_clownfish_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ocean_clownfish_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_clownfish_portrait.png",
			},
		},
		{
			"id": "mascot_ocean_seahorse",
			"species": "seahorse",
			"species_index": 4,
			"name": "Baby Seahorse",
			"kingdom": "ocean",
			"theme_id": "ocean_pearl_cavern",
			"animation_profile": "seahorse_curled",
			"personality": "Sweet, elegant, and curious",
			"display_scale": Vector2(1.10, 1.10),
			"display_offset": Vector2(-4.0, -2.0),
			"win_scale": Vector2(1.10, 1.10),
			"sad_scale": Vector2(1.08, 1.08),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.352, 0.352),
			"eye_r": Vector2(0.512, 0.352),
			"eye_rad": 0.068,
			"lid_color": Color("#DFB7CA"),
			"sparkle_color": Color("#FFD6F0"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ocean_seahorse_home.png",
				"win": "res://assets/textures/mascots/mascot_ocean_seahorse_win.png",
				"sad": "res://assets/textures/mascots/mascot_ocean_seahorse_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ocean_seahorse_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_seahorse_portrait.png",
			},
		},
		{
			"id": "mascot_ocean_anglerfish",
			"species": "anglerfish",
			"species_index": 5,
			"name": "Baby Anglerfish",
			"kingdom": "ocean",
			"theme_id": "ocean_midnight",
			"animation_profile": "anglerfish_lure",
			"personality": "Mysterious, friendly, and playful",
			"display_scale": Vector2(1.03, 1.03),
			"display_offset": Vector2(-2.0, 0.0),
			"win_scale": Vector2(1.05, 1.05),
			"sad_scale": Vector2(1.03, 1.03),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.288, 0.518),
			"eye_r": Vector2(0.512, 0.514),
			"eye_rad": 0.090,
			"lid_color": Color("#2F6795"),
			"sparkle_color": Color("#64EFFF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ocean_anglerfish_home.png",
				"win": "res://assets/textures/mascots/mascot_ocean_anglerfish_win.png",
				"sad": "res://assets/textures/mascots/mascot_ocean_anglerfish_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ocean_anglerfish_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ocean_anglerfish_portrait.png",
			},
		},
		{
			"id": "mascot_fire_dragon",
			"species": "fire_dragon",
			"species_index": 6,
			"name": "Baby Fire Dragon",
			"kingdom": "fire",
			"theme_id": "fire_ember_valley",
			"animation_profile": "dragon_wings_tail",
			"personality": "Spunky, joyful, and warm-hearted",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.05, 1.05),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.370, 0.382),
			"eye_r": Vector2(0.548, 0.378),
			"eye_rad": 0.056,
			"lid_color": Color("#EA6C3B"),
			"sparkle_color": Color("#FFB84D"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_dragon_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_dragon_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_dragon_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_dragon_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_dragon_portrait.png",
			},
		},
		{
			"id": "mascot_fire_magma_turtle",
			"species": "magma_turtle",
			"species_index": 7,
			"name": "Magma Turtle",
			"kingdom": "fire",
			"theme_id": "fire_molten_caverns",
			"animation_profile": "magma_shell_legs",
			"personality": "Steady, glowing, and affectionate",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.228, 0.358),
			"eye_r": Vector2(0.382, 0.355),
			"eye_rad": 0.060,
			"lid_color": Color("#F08A38"),
			"sparkle_color": Color("#FF9A3C"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_magma_turtle_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_magma_turtle_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_magma_turtle_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_magma_turtle_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_magma_turtle_portrait.png",
			},
		},
		{
			"id": "mascot_fire_salamander",
			"species": "fire_salamander",
			"species_index": 8,
			"name": "Fire Salamander",
			"kingdom": "fire",
			"theme_id": "fire_crimson_dunes",
			"animation_profile": "salamander_frills_tail",
			"personality": "Curious, nimble, and sunny",
			"display_scale": Vector2(1.05, 1.05),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.342, 0.376),
			"eye_r": Vector2(0.514, 0.370),
			"eye_rad": 0.067,
			"lid_color": Color("#F6A146"),
			"sparkle_color": Color("#FF7448"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_salamander_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_salamander_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_salamander_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_salamander_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_salamander_portrait.png",
			},
		},
		{
			"id": "mascot_fire_phoenix",
			"species": "fire_phoenix",
			"species_index": 9,
			"name": "Baby Phoenix",
			"kingdom": "fire",
			"theme_id": "fire_phoenix_temple",
			"animation_profile": "phoenix_wings_crest",
			"personality": "Radiant, joyful, and soaring",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.412, 0.398),
			"eye_r": Vector2(0.584, 0.422),
			"eye_rad": 0.056,
			"lid_color": Color("#F4843D"),
			"sparkle_color": Color("#FFB647"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_phoenix_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_phoenix_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_phoenix_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_phoenix_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_phoenix_portrait.png",
			},
		},
		{
			"id": "mascot_fire_obsidian_wolf",
			"species": "obsidian_wolf",
			"species_index": 10,
			"name": "Obsidian Wolf",
			"kingdom": "fire",
			"theme_id": "fire_obsidian_fortress",
			"animation_profile": "obsidian_wolf_ear_howl",
			"personality": "Loyal, gentle, and glowing",
			"display_scale": Vector2(1.05, 1.05),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.392, 0.392),
			"eye_r": Vector2(0.566, 0.394),
			"eye_rad": 0.050,
			"lid_color": Color("#46444E"),
			"sparkle_color": Color("#FFA13A"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_obsidian_wolf_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_obsidian_wolf_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_obsidian_wolf_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_obsidian_wolf_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_obsidian_wolf_portrait.png",
			},
		},
		{
			"id": "mascot_fire_fox",
			"species": "fire_fox",
			"species_index": 11,
			"name": "Fire Fox",
			"kingdom": "fire",
			"theme_id": "fire_blazing_forest",
			"animation_profile": "fox_tail_ears",
			"personality": "Clever, sprightly, and playful",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.356, 0.378),
			"eye_r": Vector2(0.514, 0.384),
			"eye_rad": 0.050,
			"lid_color": Color("#F08338"),
			"sparkle_color": Color("#FF9D3F"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_fox_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_fox_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_fox_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_fox_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_fox_portrait.png",
			},
		},
		{
			"id": "mascot_fire_flame_lion",
			"species": "flame_lion",
			"species_index": 12,
			"name": "Flame Lion",
			"kingdom": "fire",
			"theme_id": "fire_dragon_summit",
			"animation_profile": "lion_mane_tail",
			"personality": "Brave, warm, and heroic",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.376, 0.370),
			"eye_r": Vector2(0.542, 0.376),
			"eye_rad": 0.054,
			"lid_color": Color("#F5A547"),
			"sparkle_color": Color("#FF8A2B"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_flame_lion_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_flame_lion_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_flame_lion_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_flame_lion_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_flame_lion_portrait.png",
			},
		},
		{
			"id": "mascot_fire_solar_bird",
			"species": "solar_bird",
			"species_index": 13,
			"name": "Solar Bird",
			"kingdom": "fire",
			"theme_id": "fire_eternal_sun",
			"animation_profile": "solar_sunbird_glory",
			"personality": "Serene, luminous, and celestial",
			"display_scale": Vector2(1.07, 1.07),
			"display_offset": Vector2(-2.0, 0.0),
			"win_scale": Vector2(1.08, 1.08),
			"sad_scale": Vector2(1.06, 1.06),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.370, 0.402),
			"eye_r": Vector2(0.498, 0.405),
			"eye_rad": 0.045,
			"lid_color": Color("#FCE09D"),
			"sparkle_color": Color("#FFE080"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_fire_solar_bird_home.png",
				"win": "res://assets/textures/mascots/mascot_fire_solar_bird_win.png",
				"sad": "res://assets/textures/mascots/mascot_fire_solar_bird_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_fire_solar_bird_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_fire_solar_bird_portrait.png",
			},
		},
		{
			"id": "mascot_ice_penguin",
			"species": "ice_penguin",
			"species_index": 14,
			"name": "Baby Penguin",
			"kingdom": "ice",
			"theme_id": "ice_frost_valley",
			"animation_profile": "penguin_waddle_wings",
			"personality": "Cheerful, waddling, and bubbly",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.435, 0.362),
			"eye_r": Vector2(0.578, 0.362),
			"eye_rad": 0.044,
			"lid_color": Color("#DCE7F2"),
			"sparkle_color": Color("#8FEAFF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_penguin_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_penguin_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_penguin_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_penguin_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_penguin_portrait.png",
			},
		},
		{
			"id": "mascot_ice_arctic_fox",
			"species": "arctic_fox",
			"species_index": 15,
			"name": "Arctic Fox",
			"kingdom": "ice",
			"theme_id": "ice_crystal_woods",
			"animation_profile": "arctic_fox_ears_tail",
			"personality": "Playful, curious, and snowy",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.388, 0.386),
			"eye_r": Vector2(0.556, 0.390),
			"eye_rad": 0.052,
			"lid_color": Color("#EEF4FA"),
			"sparkle_color": Color("#70E2FF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_arctic_fox_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_arctic_fox_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_arctic_fox_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_arctic_fox_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_arctic_fox_portrait.png",
			},
		},
		{
			"id": "mascot_ice_seal",
			"species": "ice_seal",
			"species_index": 16,
			"name": "Seal Pup",
			"kingdom": "ice",
			"theme_id": "ice_frozen_falls",
			"animation_profile": "seal_flipper_clap",
			"personality": "Squishy, friendly, and playful",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 4.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.354, 0.352),
			"eye_r": Vector2(0.506, 0.372),
			"eye_rad": 0.044,
			"lid_color": Color("#EEF4F8"),
			"sparkle_color": Color("#8FEAFF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_seal_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_seal_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_seal_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_seal_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_seal_portrait.png",
			},
		},
		{
			"id": "mascot_ice_snowy_owl",
			"species": "snowy_owl",
			"species_index": 17,
			"name": "Snowy Owl Chick",
			"kingdom": "ice",
			"theme_id": "ice_glacier_palace",
			"animation_profile": "snowy_owl_wings_head",
			"personality": "Wise, gentle, and downy",
			"display_scale": Vector2(1.05, 1.05),
			"display_offset": Vector2(0.0, 0.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.365, 0.340),
			"eye_r": Vector2(0.514, 0.340),
			"eye_rad": 0.050,
			"lid_color": Color("#F0F4F8"),
			"sparkle_color": Color("#A8EEFF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_snowy_owl_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_snowy_owl_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_snowy_owl_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_snowy_owl_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_snowy_owl_portrait.png",
			},
		},
		{
			"id": "mascot_ice_reindeer",
			"species": "ice_reindeer",
			"species_index": 18,
			"name": "Baby Reindeer",
			"kingdom": "ice",
			"theme_id": "ice_aurora_lake",
			"animation_profile": "reindeer_antlers_hooves",
			"personality": "Warm-hearted, joyful, and merry",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.05, 1.05),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.402, 0.406),
			"eye_r": Vector2(0.572, 0.412),
			"eye_rad": 0.052,
			"lid_color": Color("#D7A06E"),
			"sparkle_color": Color("#5CE6D6"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_reindeer_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_reindeer_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_reindeer_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_reindeer_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_reindeer_portrait.png",
			},
		},
		{
			"id": "mascot_ice_arctic_hare",
			"species": "arctic_hare",
			"species_index": 19,
			"name": "Arctic Hare",
			"kingdom": "ice",
			"theme_id": "ice_winter_bloom",
			"animation_profile": "hare_ears_hop",
			"personality": "Quick, rosy-cheeked, and spring-footed",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.528, 0.506),
			"eye_r": Vector2(0.680, 0.494),
			"eye_rad": 0.050,
			"lid_color": Color("#EEF5FB"),
			"sparkle_color": Color("#A9D8FF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_arctic_hare_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_arctic_hare_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_arctic_hare_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_arctic_hare_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_arctic_hare_portrait.png",
			},
		},
		{
			"id": "mascot_ice_polar_bear",
			"species": "polar_bear",
			"species_index": 20,
			"name": "Polar Bear Cub",
			"kingdom": "ice",
			"theme_id": "ice_frost_dragon",
			"animation_profile": "polar_bear_paw_wave",
			"personality": "Cuddly, friendly, and brave-hearted",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.414, 0.344),
			"eye_r": Vector2(0.556, 0.332),
			"eye_rad": 0.046,
			"lid_color": Color("#F2F4F8"),
			"sparkle_color": Color("#7CE4FF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_polar_bear_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_polar_bear_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_polar_bear_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_polar_bear_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_polar_bear_portrait.png",
			},
		},
		{
			"id": "mascot_ice_mammoth",
			"species": "woolly_mammoth",
			"species_index": 21,
			"name": "Woolly Mammoth Calf",
			"kingdom": "ice",
			"theme_id": "ice_eternal_winter",
			"animation_profile": "mammoth_trunk_ears",
			"personality": "Gentle, affectionate, and joyfully curious",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(-2.0, 2.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.510, 0.412),
			"eye_r": Vector2(0.664, 0.402),
			"eye_rad": 0.048,
			"lid_color": Color("#D8A679"),
			"sparkle_color": Color("#B6F2FF"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_ice_mammoth_home.png",
				"win": "res://assets/textures/mascots/mascot_ice_mammoth_win.png",
				"sad": "res://assets/textures/mascots/mascot_ice_mammoth_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_ice_mammoth_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_ice_mammoth_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_bunny",
			"species": "angel_bunny",
			"species_index": 22,
			"name": "Angel Bunny",
			"kingdom": "heaven",
			"theme_id": "heaven_cloud_garden",
			"animation_profile": "bunny_halo_wings",
			"personality": "Innocent, playful, and cloud-soft",
			"display_scale": Vector2(1.03, 1.03),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.04, 1.04),
			"sad_scale": Vector2(1.02, 1.02),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.355, 0.455),
			"eye_r": Vector2(0.519, 0.463),
			"eye_rad": 0.050,
			"lid_color": Color("#F2ECEA"),
			"sparkle_color": Color("#FFE08C"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_bunny_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_bunny_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_bunny_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_bunny_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_bunny_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_pegasus",
			"species": "baby_pegasus",
			"species_index": 23,
			"name": "Baby Pegasus",
			"kingdom": "heaven",
			"theme_id": "heaven_golden_gates",
			"animation_profile": "pegasus_wings_mane",
			"personality": "Radiant, friendly, and spirited",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(-1.0, 2.0),
			"win_scale": Vector2(1.05, 1.05),
			"sad_scale": Vector2(1.03, 1.03),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.294, 0.355),
			"eye_r": Vector2(0.467, 0.359),
			"eye_rad": 0.056,
			"lid_color": Color("#F5EFEA"),
			"sparkle_color": Color("#FFD670"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_pegasus_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_pegasus_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_pegasus_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_pegasus_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_pegasus_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_unicorn",
			"species": "celestial_unicorn",
			"species_index": 24,
			"name": "Celestial Unicorn",
			"kingdom": "heaven",
			"theme_id": "heaven_floating_paradise",
			"animation_profile": "unicorn_horn_rainbow",
			"personality": "Dreamy, magical, and cheerful",
			"display_scale": Vector2(1.03, 1.03),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.04, 1.04),
			"sad_scale": Vector2(1.02, 1.02),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.278, 0.424),
			"eye_r": Vector2(0.461, 0.437),
			"eye_rad": 0.060,
			"lid_color": Color("#F5EEEC"),
			"sparkle_color": Color("#FFB8E8"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_unicorn_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_unicorn_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_unicorn_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_unicorn_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_unicorn_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_swan",
			"species": "divine_swan",
			"species_index": 25,
			"name": "Divine Swan",
			"kingdom": "heaven",
			"theme_id": "heaven_celestial_lotus",
			"animation_profile": "swan_feathers_lotus",
			"personality": "Graceful, serene, and gentle",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.05, 1.05),
			"sad_scale": Vector2(1.03, 1.03),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.341, 0.343),
			"eye_r": Vector2(0.528, 0.353),
			"eye_rad": 0.054,
			"lid_color": Color("#F4EEEC"),
			"sparkle_color": Color("#FFC8D8"),
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_swan_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_swan_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_swan_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_swan_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_swan_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_moonlight_kitten",
			"species": "moonlight_kitten",
			"species_index": 26,
			"name": "Moonlight Kitten",
			"kingdom": "heaven",
			"theme_id": "heaven_moon_palace",
			"animation_profile": "kitten_moon_tail",
			"personality": "Dreamy, playful, and moonlit",
			"display_scale": Vector2(1.03, 1.03),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.04, 1.04),
			"sad_scale": Vector2(1.02, 1.02),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.319, 0.352),
			"eye_r": Vector2(0.456, 0.365),
			"eye_rad": 0.068,
			"lid_color": Color("#DBE0EA"),
			"sparkle_color": Color("#A8CCFF"),
			"part_mask": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_mask.png",
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_moonlight_kitten_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_rainbow_peacock",
			"species": "rainbow_peacock",
			"species_index": 27,
			"name": "Rainbow Peacock",
			"kingdom": "heaven",
			"theme_id": "heaven_rainbow_sanctuary",
			"animation_profile": "peacock_rainbow_fan",
			"personality": "Radiant, playful, and graceful",
			"display_scale": Vector2(1.04, 1.04),
			"display_offset": Vector2(0.0, 1.0),
			"win_scale": Vector2(1.05, 1.05),
			"sad_scale": Vector2(1.03, 1.03),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.299, 0.389),
			"eye_r": Vector2(0.427, 0.392),
			"eye_rad": 0.052,
			"lid_color": Color("#F5EFE6"),
			"sparkle_color": Color("#FFADE4"),
			"part_mask": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_mask.png",
			"body_layer": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_body.png",
			"fan_layer": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_fan.png",
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_rainbow_peacock_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_golden_deer",
			"species": "golden_deer",
			"species_index": 28,
			"name": "Golden Deer",
			"kingdom": "heaven",
			"theme_id": "heaven_divine_sanctuary",
			"animation_profile": "deer_golden_antlers",
			"personality": "Noble, gentle, and luminous",
			"display_scale": Vector2(1.05, 1.05),
			"display_offset": Vector2(0.0, 2.0),
			"win_scale": Vector2(1.06, 1.06),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.354, 0.397),
			"eye_r": Vector2(0.494, 0.396),
			"eye_rad": 0.055,
			"lid_color": Color("#F4EDE2"),
			"sparkle_color": Color("#FFE074"),
			"part_mask": "res://assets/textures/mascots/mascot_heaven_golden_deer_mask.png",
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_golden_deer_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_golden_deer_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_golden_deer_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_golden_deer_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_golden_deer_portrait.png",
			},
		},
		{
			"id": "mascot_heaven_celestial_griffin",
			"species": "celestial_griffin",
			"species_index": 29,
			"name": "Celestial Griffin",
			"kingdom": "heaven",
			"theme_id": "heaven_eternal_paradise",
			"animation_profile": "griffin_golden_wings",
			"personality": "Majestic, warm, and heroic",
			"display_scale": Vector2(1.06, 1.06),
			"display_offset": Vector2(0.0, 1.0),
			"win_scale": Vector2(1.07, 1.07),
			"sad_scale": Vector2(1.04, 1.04),
			"splash_scale": Vector2(1.00, 1.00),
			"eye_l": Vector2(0.323, 0.302),
			"eye_r": Vector2(0.479, 0.312),
			"eye_rad": 0.067,
			"lid_color": Color("#F5EFE8"),
			"sparkle_color": Color("#FFD566"),
			"part_mask": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_mask.png",
			"textures": {
				"idle": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_home.png",
				"win": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_win.png",
				"sad": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_sad.png",
				"sleep": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_splash.png",
				"portrait": "res://assets/textures/mascots/mascot_heaven_celestial_griffin_portrait.png",
			},
		},
	]


static func has_mascot(mascot_id: String) -> bool:
	for m in all_mascots():
		if str(m["id"]) == mascot_id:
			return true
	return false


static func get_mascot(mascot_id: String) -> Dictionary:
	var list := all_mascots()
	for m in list:
		if str(m["id"]) == mascot_id:
			return m
	return list[0]


static func get_mascot_id_for_theme(theme_dict: Dictionary) -> String:
	var explicit_id := str(theme_dict.get("mascot_id", ""))
	if explicit_id != "" and has_mascot(explicit_id):
		return explicit_id
	var tid := str(theme_dict.get("id", ""))
	for m in all_mascots():
		if str(m["theme_id"]) == tid:
			return str(m["id"])
	return DEFAULT_MASCOT_ID


static func is_mascot_asset_ready(mascot_id: String) -> bool:
	if not has_mascot(mascot_id):
		return false
	var m := get_mascot(mascot_id)
	var textures: Dictionary = m.get("textures", {})
	var idle_p := str(textures.get("idle", ""))
	return idle_p != "" and ResourceLoader.exists(idle_p)


static func get_rescue_mascot_id_for_theme(theme_dict: Dictionary) -> String:
	## Resolves the rescue animal for a theme:
	## 1. Uses the theme's own mascot when implemented and texture-ready.
	## 2. Otherwise falls back to a completed mascot from the same kingdom.
	## 3. Otherwise falls back safely to the approved default mascot (never missing/invisible).
	var preferred := get_mascot_id_for_theme(theme_dict)
	var explicit_id := str(theme_dict.get("mascot_id", ""))
	if explicit_id != "" and preferred == explicit_id and is_mascot_asset_ready(preferred):
		return preferred
	var tid := str(theme_dict.get("id", ""))
	for m in all_mascots():
		if str(m["theme_id"]) == tid and is_mascot_asset_ready(str(m["id"])):
			return str(m["id"])
	var kingdom := str(theme_dict.get("kingdom", "ocean"))
	for m in all_mascots():
		var mid := str(m["id"])
		if str(m.get("kingdom", "")) == kingdom and is_mascot_asset_ready(mid):
			return mid
	return DEFAULT_MASCOT_ID


static func load_pose_texture(mascot_id: String, pose: String = "idle") -> Texture2D:
	var m := get_mascot(mascot_id)
	var mid := str(m["id"])
	var pkey := pose if pose in ["idle", "win", "sad", "sleep", "portrait"] else "idle"
	if pkey == "portrait":
		return load_portrait_texture(mid)

	var cache_key := "%s:%s" % [mid, pkey]
	if _pose_cache.has(cache_key):
		_pose_lru_order.erase(cache_key)
		_pose_lru_order.append(cache_key)
		return _pose_cache[cache_key] as Texture2D

	var textures: Dictionary = m.get("textures", {})
	var path := str(textures.get(pkey, textures.get("idle", "")))
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
	if tex == null and mid != DEFAULT_MASCOT_ID:
		push_error("MascotCatalog: missing texture '%s' for '%s', falling back to octopus" % [path, mid])
		return load_pose_texture(DEFAULT_MASCOT_ID, pkey)

	if tex != null:
		_pose_cache[cache_key] = tex
		_pose_lru_order.append(cache_key)
		while _pose_lru_order.size() > MAX_POSE_CACHE:
			var old_key: String = _pose_lru_order.pop_front()
			_pose_cache.erase(old_key)
	return tex


static func load_portrait_texture(mascot_id: String) -> Texture2D:
	var m := get_mascot(mascot_id)
	var mid := str(m["id"])
	if _portrait_cache.has(mid):
		return _portrait_cache[mid] as Texture2D
	var textures: Dictionary = m.get("textures", {})
	var path := str(textures.get("portrait", textures.get("idle", "")))
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
	if tex == null and mid != DEFAULT_MASCOT_ID:
		return load_portrait_texture(DEFAULT_MASCOT_ID)
	if tex != null:
		_portrait_cache[mid] = tex
	return tex
