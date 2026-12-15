class_name ThemeCatalog
extends RefCounted

## Data-driven catalog of 30 visual environments across 4 Elemental Kingdoms:
## Ocean (6), Fire (8), Ice (8), Heaven (8) interleaved across 2,350 levels.
## Manages safe legacy ID migration and memory-bounded LRU background caching.

const DEFAULT_THEME_ID := "ocean_coral_lagoon"
const MAX_BG_CACHE := 3

const KINGDOM_META := {
	"ocean": {
		"id": "ocean",
		"index": 0,
		"name": "Ocean",
		"badge_color": Color("#42D9D0"),
		"locked_bg": Color("#074B66"),
		"locked_border": Color("#38C8C0"),
		"strip_bg": Color(0.02, 0.16, 0.26, 0.90),
	},
	"fire": {
		"id": "fire",
		"index": 1,
		"name": "Fire",
		"badge_color": Color("#FF8736"),
		"locked_bg": Color("#5C1E1C"),
		"locked_border": Color("#FF8736"),
		"strip_bg": Color(0.16, 0.06, 0.08, 0.92),
	},
	"ice": {
		"id": "ice",
		"index": 2,
		"name": "Ice",
		"badge_color": Color("#8FEAFF"),
		"locked_bg": Color("#1B4970"),
		"locked_border": Color("#8FEAFF"),
		"strip_bg": Color(0.06, 0.16, 0.28, 0.92),
	},
	"heaven": {
		"id": "heaven",
		"index": 3,
		"name": "Heaven",
		"badge_color": Color("#EFC66E"),
		"locked_bg": Color("#514678"),
		"locked_border": Color("#EFC66E"),
		"strip_bg": Color(0.20, 0.16, 0.34, 0.92),
	},
}

const LEGACY_THEME_MIGRATION := {
	"space": "ocean_coral_lagoon",
	"coral_lagoon": "ocean_coral_lagoon",
	"cloudy_blue": "ocean_lost_atlantis",
	"lost_atlantis": "ocean_lost_atlantis",
	"golden_coast": "ocean_jellyfish_forest",
	"jellyfish_forest": "ocean_jellyfish_forest",
	"violet_sky": "ocean_treasure_bay",
	"treasure_bay": "ocean_treasure_bay",
	"blue_beam": "ocean_pearl_cavern",
	"pearl_cavern": "ocean_pearl_cavern",
	"blush_dawn": "ocean_midnight",
	"midnight_ocean": "ocean_midnight",
	"emerald_fields": "ocean_pearl_cavern",
	"twilight_mist": "ocean_midnight",
	"foggy_forest": "fire_ember_valley",
	"neon_haze": "ice_frost_valley",
	"night_harbor": "heaven_cloud_garden",
	"moonlit_bay": "fire_molten_caverns",
	"solar_flare": "fire_crimson_dunes",
	"crystal_reef": "ice_frozen_falls",
	"aurora_veil": "heaven_floating_paradise",
	"velvet_dusk": "fire_phoenix_temple",
	"jade_glow": "ice_glacier_palace",
	"deep_abyss": "heaven_celestial_lotus",
	"summer_drift": "fire_obsidian_fortress",
	"amber_nebula": "ice_aurora_lake",
	"starlight_sea": "heaven_moon_palace",
	"pink_cosmos": "fire_blazing_forest",
	"cobalt_prism": "ice_winter_bloom",
	"silver_comet": "heaven_rainbow_sanctuary",
	"crimson_pulse": "fire_dragon_summit",
	"glacial_arc": "ice_frost_dragon",
	"mystic_crown": "heaven_divine_sanctuary",
	"astral_horizon": "fire_eternal_sun",
	"zenith_bloom": "ice_eternal_winter",
	"celestial_vault": "heaven_eternal_paradise",
}

static var _bg_lru_order: Array[String] = []
static var _bg_cache: Dictionary = {}
static var _preview_cache: Dictionary = {}


static func clear_runtime_caches() -> void:
	_bg_lru_order.clear()
	_bg_cache.clear()
	_preview_cache.clear()


static func migrate_theme_id(raw_id: String) -> String:
	var tid := raw_id.strip_edges()
	if LEGACY_THEME_MIGRATION.has(tid):
		return str(LEGACY_THEME_MIGRATION[tid])
	for t in all_themes():
		if str(t["id"]) == tid:
			return tid
	return DEFAULT_THEME_ID


static func all_themes() -> Array[Dictionary]:
	return [
		# --- OCEAN KINGDOM (6) ---
		{"id": "ocean_coral_lagoon", "name": "Coral Lagoon", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_octopus", "unlock_levels": 0, "bg_tex": "res://assets/textures/themes/coral_lagoon.png", "preview_tex": "res://assets/textures/themes/previews/ocean_coral_lagoon.png", "top": Color("#0A8EA4"), "mid": Color("#074E6B"), "glow": Color("#42D9D0"), "stars": Color("#E9FFF8"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#FFE0A3")},
		{"id": "ocean_lost_atlantis", "name": "Lost Atlantis", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_turtle", "unlock_levels": 10, "bg_tex": "res://assets/textures/themes/lost_atlantis.png", "preview_tex": "res://assets/textures/themes/previews/ocean_lost_atlantis.png", "top": Color("#0B7894"), "mid": Color("#053B56"), "glow": Color("#38CFC7"), "stars": Color("#FFE0A3"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#FFE0A3")},
		{"id": "ocean_jellyfish_forest", "name": "Jellyfish Forest", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_jellyfish", "unlock_levels": 20, "bg_tex": "res://assets/textures/themes/jellyfish_forest.png", "preview_tex": "res://assets/textures/themes/previews/ocean_jellyfish_forest.png", "top": Color("#065874"), "mid": Color("#042D46"), "glow": Color("#FF8D91"), "stars": Color("#42D9D0"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#FF8D91")},
		{"id": "ocean_treasure_bay", "name": "Treasure Bay", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_clownfish", "unlock_levels": 35, "bg_tex": "res://assets/textures/themes/treasure_bay.png", "preview_tex": "res://assets/textures/themes/previews/ocean_treasure_bay.png", "top": Color("#0B8B9E"), "mid": Color("#054863"), "glow": Color("#FFE0A3"), "stars": Color("#E9FFF8"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#FFE0A3")},
		{"id": "ocean_pearl_cavern", "name": "Pearl Cavern", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_seahorse", "unlock_levels": 60, "bg_tex": "res://assets/textures/themes/pearl_cavern.png", "preview_tex": "res://assets/textures/themes/previews/ocean_pearl_cavern.png", "top": Color("#055272"), "mid": Color("#042B43"), "glow": Color("#5AEBE2"), "stars": Color("#FFE0A3"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#FFE0A3")},
		{"id": "ocean_midnight", "name": "Midnight Ocean", "kingdom": "ocean", "kingdom_index": 0, "mascot_id": "mascot_ocean_anglerfish", "unlock_levels": 100, "bg_tex": "res://assets/textures/themes/midnight_ocean.png", "preview_tex": "res://assets/textures/themes/previews/ocean_midnight.png", "top": Color("#032238"), "mid": Color("#062D46"), "glow": Color("#34C4C2"), "stars": Color("#42D9D0"), "merge_fx": Color("#42D9D0"), "cat_fx": Color("#E9FFF8")},

		# --- INTERLEAVED FIRE (8), ICE (8), HEAVEN (8) ACROSS LEVELS 120-2300 ---
		{"id": "fire_ember_valley", "name": "Ember Valley", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_dragon", "unlock_levels": 120, "bg_tex": "res://assets/textures/themes/fire_ember_valley.png", "preview_tex": "res://assets/textures/themes/previews/fire_ember_valley.png", "top": Color("#4C1B1E"), "mid": Color("#29121C"), "glow": Color("#FF8736"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_frost_valley", "name": "Frost Valley", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_penguin", "unlock_levels": 150, "bg_tex": "res://assets/textures/themes/ice_frost_valley.png", "preview_tex": "res://assets/textures/themes/previews/ice_frost_valley.png", "top": Color("#2E6D9C"), "mid": Color("#102B48"), "glow": Color("#8FEAFF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_cloud_garden", "name": "Cloud Garden", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_bunny", "unlock_levels": 180, "bg_tex": "res://assets/textures/themes/heaven_cloud_garden.png", "preview_tex": "res://assets/textures/themes/previews/heaven_cloud_garden.png", "top": Color("#8D80CA"), "mid": Color("#514678"), "glow": Color("#FFC8D8"), "stars": Color("#FFF9EE"), "merge_fx": Color("#EFC66E"), "cat_fx": Color("#FFF9EE")},

		{"id": "fire_molten_caverns", "name": "Molten Caverns", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_magma_turtle", "unlock_levels": 220, "bg_tex": "res://assets/textures/themes/fire_molten_caverns.png", "preview_tex": "res://assets/textures/themes/previews/fire_molten_caverns.png", "top": Color("#5E2019"), "mid": Color("#29121C"), "glow": Color("#FF6A2B"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_crystal_woods", "name": "Crystal Woods", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_arctic_fox", "unlock_levels": 260, "bg_tex": "res://assets/textures/themes/ice_crystal_woods.png", "preview_tex": "res://assets/textures/themes/previews/ice_crystal_woods.png", "top": Color("#215984"), "mid": Color("#102B48"), "glow": Color("#70E2FF"), "stars": Color("#C5DFF3"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_golden_gates", "name": "Golden Gates", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_pegasus", "unlock_levels": 300, "bg_tex": "res://assets/textures/themes/heaven_golden_gates.png", "preview_tex": "res://assets/textures/themes/previews/heaven_golden_gates.png", "top": Color("#9988CD"), "mid": Color("#514678"), "glow": Color("#EFC66E"), "stars": Color("#FFF9EE"), "merge_fx": Color("#EFC66E"), "cat_fx": Color("#FFF9EE")},

		{"id": "fire_crimson_dunes", "name": "Crimson Dunes", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_salamander", "unlock_levels": 350, "bg_tex": "res://assets/textures/themes/fire_crimson_dunes.png", "preview_tex": "res://assets/textures/themes/previews/fire_crimson_dunes.png", "top": Color("#A63425"), "mid": Color("#3C161D"), "glow": Color("#FF9B48"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_frozen_falls", "name": "Frozen Falls", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_seal", "unlock_levels": 400, "bg_tex": "res://assets/textures/themes/ice_frozen_falls.png", "preview_tex": "res://assets/textures/themes/previews/ice_frozen_falls.png", "top": Color("#327DA8"), "mid": Color("#102B48"), "glow": Color("#8FEAFF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_floating_paradise", "name": "Floating Paradise", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_unicorn", "unlock_levels": 460, "bg_tex": "res://assets/textures/themes/heaven_floating_paradise.png", "preview_tex": "res://assets/textures/themes/previews/heaven_floating_paradise.png", "top": Color("#7F8CE0"), "mid": Color("#484274"), "glow": Color("#FFC8D8"), "stars": Color("#EFC66E"), "merge_fx": Color("#EFC66E"), "cat_fx": Color("#FFF9EE")},

		{"id": "fire_phoenix_temple", "name": "Phoenix Temple", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_phoenix", "unlock_levels": 520, "bg_tex": "res://assets/textures/themes/fire_phoenix_temple.png", "preview_tex": "res://assets/textures/themes/previews/fire_phoenix_temple.png", "top": Color("#78251F"), "mid": Color("#2C121B"), "glow": Color("#FFA042"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_glacier_palace", "name": "Glacier Palace", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_snowy_owl", "unlock_levels": 590, "bg_tex": "res://assets/textures/themes/ice_glacier_palace.png", "preview_tex": "res://assets/textures/themes/previews/ice_glacier_palace.png", "top": Color("#2E6C9E"), "mid": Color("#122C4A"), "glow": Color("#A8EEFF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_celestial_lotus", "name": "Celestial Lotus", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_swan", "unlock_levels": 660, "bg_tex": "res://assets/textures/themes/heaven_celestial_lotus.png", "preview_tex": "res://assets/textures/themes/previews/heaven_celestial_lotus.png", "top": Color("#7A68B8"), "mid": Color("#4A3D6E"), "glow": Color("#FFC8D8"), "stars": Color("#EFC66E"), "merge_fx": Color("#FFC8D8"), "cat_fx": Color("#FFF9EE")},

		{"id": "fire_obsidian_fortress", "name": "Obsidian Fortress", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_obsidian_wolf", "unlock_levels": 740, "bg_tex": "res://assets/textures/themes/fire_obsidian_fortress.png", "preview_tex": "res://assets/textures/themes/previews/fire_obsidian_fortress.png", "top": Color("#42191E"), "mid": Color("#1F0D14"), "glow": Color("#FF8736"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_aurora_lake", "name": "Aurora Lake", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_reindeer", "unlock_levels": 820, "bg_tex": "res://assets/textures/themes/ice_aurora_lake.png", "preview_tex": "res://assets/textures/themes/previews/ice_aurora_lake.png", "top": Color("#194F74"), "mid": Color("#0B203A"), "glow": Color("#5CE6D6"), "stars": Color("#C5DFF3"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_moon_palace", "name": "Moon Palace", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_moonlight_kitten", "unlock_levels": 910, "bg_tex": "res://assets/textures/themes/heaven_moon_palace.png", "preview_tex": "res://assets/textures/themes/previews/heaven_moon_palace.png", "top": Color("#6A63A8"), "mid": Color("#383462"), "glow": Color("#C5D7FF"), "stars": Color("#FFF9EE"), "merge_fx": Color("#C5D7FF"), "cat_fx": Color("#EFC66E")},

		{"id": "fire_blazing_forest", "name": "Blazing Forest", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_fox", "unlock_levels": 1000, "bg_tex": "res://assets/textures/themes/fire_blazing_forest.png", "preview_tex": "res://assets/textures/themes/previews/fire_blazing_forest.png", "top": Color("#7B2A1E"), "mid": Color("#2E141B"), "glow": Color("#FF9A3C"), "stars": Color("#FFF0D9"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_winter_bloom", "name": "Winter Bloom", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_arctic_hare", "unlock_levels": 1100, "bg_tex": "res://assets/textures/themes/ice_winter_bloom.png", "preview_tex": "res://assets/textures/themes/previews/ice_winter_bloom.png", "top": Color("#34759E"), "mid": Color("#153152"), "glow": Color("#A9D8FF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_rainbow_sanctuary", "name": "Rainbow Sanctuary", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_rainbow_peacock", "unlock_levels": 1220, "bg_tex": "res://assets/textures/themes/heaven_rainbow_sanctuary.png", "preview_tex": "res://assets/textures/themes/previews/heaven_rainbow_sanctuary.png", "top": Color("#7D7BC8"), "mid": Color("#4A4478"), "glow": Color("#FFD7A6"), "stars": Color("#FFF9EE"), "merge_fx": Color("#FFC8D8"), "cat_fx": Color("#EFC66E")},

		{"id": "fire_dragon_summit", "name": "Dragon's Summit", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_flame_lion", "unlock_levels": 1350, "bg_tex": "res://assets/textures/themes/fire_dragon_summit.png", "preview_tex": "res://assets/textures/themes/previews/fire_dragon_summit.png", "top": Color("#632022"), "mid": Color("#240E16"), "glow": Color("#FF7D2E"), "stars": Color("#FFD17A"), "merge_fx": Color("#FF8736"), "cat_fx": Color("#FFD17A")},
		{"id": "ice_frost_dragon", "name": "Frost Dragon Realm", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_polar_bear", "unlock_levels": 1500, "bg_tex": "res://assets/textures/themes/ice_frost_dragon.png", "preview_tex": "res://assets/textures/themes/previews/ice_frost_dragon.png", "top": Color("#255A88"), "mid": Color("#0D2440"), "glow": Color("#7CE4FF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_divine_sanctuary", "name": "Divine Sanctuary", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_golden_deer", "unlock_levels": 1670, "bg_tex": "res://assets/textures/themes/heaven_divine_sanctuary.png", "preview_tex": "res://assets/textures/themes/previews/heaven_divine_sanctuary.png", "top": Color("#8A7BC6"), "mid": Color("#4C4175"), "glow": Color("#EFC66E"), "stars": Color("#FFF9EE"), "merge_fx": Color("#EFC66E"), "cat_fx": Color("#FFF9EE")},

		{"id": "fire_eternal_sun", "name": "Eternal Sun", "kingdom": "fire", "kingdom_index": 1, "mascot_id": "mascot_fire_solar_bird", "unlock_levels": 1850, "bg_tex": "res://assets/textures/themes/fire_eternal_sun.png", "preview_tex": "res://assets/textures/themes/previews/fire_eternal_sun.png", "top": Color("#A94A22"), "mid": Color("#381519"), "glow": Color("#FFD17A"), "stars": Color("#FFF0D9"), "merge_fx": Color("#FFD17A"), "cat_fx": Color("#FFF0D9")},
		{"id": "ice_eternal_winter", "name": "Eternal Winter", "kingdom": "ice", "kingdom_index": 2, "mascot_id": "mascot_ice_mammoth", "unlock_levels": 2050, "bg_tex": "res://assets/textures/themes/ice_eternal_winter.png", "preview_tex": "res://assets/textures/themes/previews/ice_eternal_winter.png", "top": Color("#3880AD"), "mid": Color("#123152"), "glow": Color("#B6F2FF"), "stars": Color("#F3FCFF"), "merge_fx": Color("#8FEAFF"), "cat_fx": Color("#F3FCFF")},
		{"id": "heaven_eternal_paradise", "name": "Eternal Paradise", "kingdom": "heaven", "kingdom_index": 3, "mascot_id": "mascot_heaven_celestial_griffin", "unlock_levels": 2300, "bg_tex": "res://assets/textures/themes/heaven_eternal_paradise.png", "preview_tex": "res://assets/textures/themes/previews/heaven_eternal_paradise.png", "top": Color("#8E84D4"), "mid": Color("#4C4378"), "glow": Color("#FFE0A3"), "stars": Color("#FFF9EE"), "merge_fx": Color("#EFC66E"), "cat_fx": Color("#FFF9EE")},
	]


static func themes_for_kingdom(kingdom: String) -> Array[Dictionary]:
	if kingdom == "" or kingdom == "all":
		return all_themes()
	var out: Array[Dictionary] = []
	for t in all_themes():
		if str(t.get("kingdom", "ocean")) == kingdom:
			out.append(t)
	return out


static func get_kingdom_meta(kingdom: String) -> Dictionary:
	return KINGDOM_META.get(kingdom, KINGDOM_META["ocean"])


static func get_theme(theme_id: String) -> Dictionary:
	var canonical := migrate_theme_id(theme_id)
	var list: Array[Dictionary] = all_themes()
	for t in list:
		if str(t["id"]) == canonical:
			return t
	return list[0]


static func load_background_texture(theme_id: String) -> Texture2D:
	var t := get_theme(theme_id)
	var tid: String = str(t["id"])
	if _bg_cache.has(tid):
		_bg_lru_order.erase(tid)
		_bg_lru_order.append(tid)
		return _bg_cache[tid] as Texture2D

	var bg_path: String = str(t.get("bg_tex", ""))
	if bg_path == "" or not ResourceLoader.exists(bg_path):
		return null
	var tex := ResourceLoader.load(bg_path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if tex != null:
		_bg_cache[tid] = tex
		_bg_lru_order.append(tid)
		while _bg_lru_order.size() > MAX_BG_CACHE:
			var evict_id: String = _bg_lru_order.pop_front()
			_bg_cache.erase(evict_id)
	return tex


static func load_preview_texture(theme_id: String) -> Texture2D:
	var t := get_theme(theme_id)
	var tid: String = str(t["id"])
	if _preview_cache.has(tid):
		return _preview_cache[tid] as Texture2D
	var prev_path: String = str(t.get("preview_tex", ""))
	var tex: Texture2D = null
	if prev_path != "" and ResourceLoader.exists(prev_path):
		tex = load(prev_path) as Texture2D
	else:
		var bg_path: String = str(t.get("bg_tex", ""))
		if bg_path != "" and ResourceLoader.exists(bg_path):
			tex = load(bg_path) as Texture2D
	if tex != null:
		_preview_cache[tid] = tex
	return tex


static func get_mascot_id_for_theme(theme_id: String) -> String:
	var t := get_theme(theme_id)
	return MascotCatalog.get_mascot_id_for_theme(t)


static func get_mascot_for_theme(theme_id: String) -> Dictionary:
	return MascotCatalog.get_mascot(get_mascot_id_for_theme(theme_id))


static func next_unlock_target(completed_count: int) -> Dictionary:
	for t in all_themes():
		var req: int = int(t["unlock_levels"])
		if req > completed_count:
			return t
	return {}
