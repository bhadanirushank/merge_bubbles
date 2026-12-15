class_name MapCatalog
extends RefCounted

## Authoritative catalog organizing the single global 2,350-level campaign across
## all 30 interleaved Elemental Kingdom territories (Ocean 6, Fire 8, Ice 8, Heaven 8),
## deterministic Treasure Milestones, World Map regions, and bounded texture caching.
## Dedicated map artwork paths (res://assets/textures/map/...) override seamlessly once
## generated; otherwise falls back cleanly to approved ThemeCatalog hero artwork (no crude SVGs).

const TOTAL_CAMPAIGN_LEVELS := 2350
const WORLD_MAP_OVERRIDE_PATH := "res://assets/textures/map/world_map_overview.png"
const TERRITORY_MAP_DIR := "res://assets/textures/map/territories/"
const PLATFORM_TEX_DIR := "res://assets/textures/map/platforms/"
const MAX_MAP_TEX_CACHE := 4

const TERRITORY_DESCRIPTIONS := {
	"ocean_coral_lagoon": "Colorful coral reefs, sunlit turquoise currents, and pearlescent seashells.",
	"ocean_lost_atlantis": "Ancient submerged temples, marble colonnades, and glowing azure pathways.",
	"ocean_jellyfish_forest": "Luminous jellyfish groves drifting along bioluminescent reef streams.",
	"ocean_treasure_bay": "Sunken galleons, sparkling golden coves, and ancient pearl artifacts.",
	"ocean_pearl_cavern": "Vaulted underwater crystal caverns humming with luminous giant pearls.",
	"ocean_midnight": "Deep abyssal trenches aglow with lantern kelp and radiant sea creatures.",
	"fire_ember_valley": "Black basalt crags carved by molten lava rivers and golden sparks.",
	"fire_molten_caverns": "Subterranean magma vaults lit by towering amber crystal clusters.",
	"fire_crimson_dunes": "Sweeping crimson desert arches glowing under an ember dusk sky.",
	"fire_phoenix_temple": "Sacred sandstone colonnades flanked by carved phoenix braziers.",
	"fire_obsidian_fortress": "Dark obsidian ramparts, fortified bridges, and blazing lava moats.",
	"fire_blazing_forest": "Living golden flame-trees illuminating warm forest trails.",
	"fire_dragon_summit": "Jagged volcanic peaks crowned by ancient dragon shrines.",
	"fire_eternal_sun": "Sky-borne solar citadel ringfed by cascading golden magma falls.",
	"ice_frost_valley": "Rolling alpine snowdrifts, glacial cliffs, and crisp winter sunlight.",
	"ice_crystal_woods": "Frosted pines shimmering beside glowing cyan ice crystal groves.",
	"ice_frozen_falls": "Monumental frozen cascades overlooking glassy blue cavern pools.",
	"ice_glacier_palace": "Soaring silver-blue crystal spires and carved frozen bridges.",
	"ice_aurora_lake": "Mirror-smooth frozen waters reflecting dancing emerald-violet auroras.",
	"ice_winter_bloom": "Enchanted frosted gardens blooming with crystalline ice blossoms.",
	"ice_frost_dragon": "Ancient dragon peaks guarded by frosted stone bastions.",
	"ice_eternal_winter": "Vast silver glacier Citadel at the apex of the Frozen Kingdom.",
	"heaven_cloud_garden": "Suspended gardens cradled in luminous clouds and gentle starlight cascades.",
	"heaven_golden_gates": "Gilded celestial archways spanning radiant sky bridges.",
	"heaven_floating_paradise": "Lush floating sanctuaries trailing mist waterfalls into open sky.",
	"heaven_celestial_lotus": "Giant pearlescent lotus pools glowing along tranquil sky terraces.",
	"heaven_moon_palace": "Silver crescent courtyards bathed in calm sapphire moonlight.",
	"heaven_rainbow_sanctuary": "Prismatic sky bridges linking vibrant waterfall gardens.",
	"heaven_divine_sanctuary": "Radiant celestial marble temples gleaming with warm golden light.",
	"heaven_eternal_paradise": "Grand crown sanctuary shimmering at the pinnacle of all 2,350 levels.",
}

const WORLD_KINGDOM_LAYOUT := {
	"ocean": {
		"kingdom": "ocean",
		"index": 0,
		"name": "Ocean Kingdom",
		"subtitle": "Sunlit Reefs & Abyssal Vaults",
		"anchor": Vector2(0.50, 0.80),
		"hero_theme_id": "ocean_coral_lagoon",
		"accent": Color("#42D9D0"),
		"border": Color("#9FFAF3"),
		"card_bg": Color(0.03, 0.24, 0.36, 0.92),
	},
	"fire": {
		"kingdom": "fire",
		"index": 1,
		"name": "Fire Kingdom",
		"subtitle": "Volcanic Forges & Solar Peaks",
		"anchor": Vector2(0.75, 0.52),
		"hero_theme_id": "fire_ember_valley",
		"accent": Color("#FF8736"),
		"border": Color("#FFD17A"),
		"card_bg": Color(0.24, 0.08, 0.09, 0.92),
	},
	"ice": {
		"kingdom": "ice",
		"index": 2,
		"name": "Ice Kingdom",
		"subtitle": "Crystal Glaciers & Aurora Peaks",
		"anchor": Vector2(0.25, 0.42),
		"hero_theme_id": "ice_frost_valley",
		"accent": Color("#8FEAFF"),
		"border": Color("#E0F9FF"),
		"card_bg": Color(0.07, 0.20, 0.34, 0.92),
	},
	"heaven": {
		"kingdom": "heaven",
		"index": 3,
		"name": "Heaven Kingdom",
		"subtitle": "Cloud Sanctuaries & Golden Gates",
		"anchor": Vector2(0.50, 0.17),
		"hero_theme_id": "heaven_cloud_garden",
		"accent": Color("#EFC66E"),
		"border": Color("#FFF5CE"),
		"card_bg": Color(0.24, 0.20, 0.42, 0.92),
	},
}

static var _chronological_cache: Array[Dictionary] = []
static var _treasures_cache: Array[Dictionary] = []
static var _treasure_by_level: Dictionary = {}
static var _tex_lru: Array[String] = []
static var _tex_cache: Dictionary = {}
static var _platform_tex_cache: Dictionary = {}


static func clear_runtime_caches() -> void:
	_tex_lru.clear()
	_tex_cache.clear()
	_platform_tex_cache.clear()
	_chronological_cache.clear()
	_treasures_cache.clear()
	_treasure_by_level.clear()


static func has_platform_art(kingdom: String) -> bool:
	return ResourceLoader.exists(PLATFORM_TEX_DIR + "%s_completed.png" % kingdom)


static func load_platform_texture(kingdom: String, state_key: String) -> Texture2D:
	var cache_key := "%s:%s" % [kingdom, state_key]
	if _platform_tex_cache.has(cache_key):
		return _platform_tex_cache[cache_key] as Texture2D
	var candidates := PackedStringArray([
		PLATFORM_TEX_DIR + "%s_%s.png" % [kingdom, state_key],
		PLATFORM_TEX_DIR + "%s_completed.png" % kingdom,
	])
	for p in candidates:
		if ResourceLoader.exists(p):
			var tex := ResourceLoader.load(p, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
			if tex != null:
				_platform_tex_cache[cache_key] = tex
				return tex
	return null


static func has_dedicated_world_map_art() -> bool:
	return ResourceLoader.exists(WORLD_MAP_OVERRIDE_PATH)


static func has_dedicated_territory_art(theme_id: String) -> bool:
	return ResourceLoader.exists(TERRITORY_MAP_DIR + "%s.png" % theme_id)


const TERRITORY_CHAPTER_LENGTHS := [
	10, 15, 20, 25,
	30, 35, 40, 45,
	55, 60, 65, 70,
	75, 80, 85, 90,
	95, 95, 100, 100,
	105, 105, 110, 110,
	115, 120, 120,
	120, 125, 130,
]


static func get_chronological_territories() -> Array[Dictionary]:
	if not _chronological_cache.is_empty():
		return _chronological_cache

	# Bucket all 30 existing territories by kingdom while preserving each kingdom's
	# internal unlock progression order (`Ocean 0..5`, `Fire 0..7`, `Ice 0..7`, `Heaven 0..7`).
	var by_kingdom := {
		"ocean": [],
		"fire": [],
		"ice": [],
		"heaven": [],
	}
	for t in ThemeCatalog.all_themes():
		var kd := str(t.get("kingdom", "ocean"))
		if by_kingdom.has(kd):
			(by_kingdom[kd] as Array).append(t.duplicate())
	for kd_key in by_kingdom.keys():
		var arr: Array = by_kingdom[kd_key]
		arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("unlock_levels", 0)) < int(b.get("unlock_levels", 0))
		)
		by_kingdom[kd_key] = arr

	# Interleave kingdoms round-robin (`Ocean -> Fire -> Ice -> Heaven -> Ocean ...`)
	# then continue `Fire -> Ice -> Heaven` once Ocean completes, guaranteeing all 30
	# territories appear exactly once with zero consecutive same-kingdom neighbors.
	var mixed_raw: Array[Dictionary] = []
	var k_order := ["ocean", "fire", "ice", "heaven"]
	var cursors := {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0}
	while mixed_raw.size() < 30:
		var progressed := false
		for kd in k_order:
			var arr: Array = by_kingdom[kd]
			var idx: int = int(cursors[kd])
			if idx < arr.size():
				mixed_raw.append(arr[idx] as Dictionary)
				cursors[kd] = idx + 1
				progressed = true
		if not progressed:
			break

	var out: Array[Dictionary] = []
	var count := mixed_raw.size()
	var next_lvl := 1
	for i in range(count):
		var t: Dictionary = mixed_raw[i]
		var tid: String = str(t["id"])
		var unlock_lvl: int = int(t["unlock_levels"])
		var span: int = int(TERRITORY_CHAPTER_LENGTHS[i]) if i < TERRITORY_CHAPTER_LENGTHS.size() else 80
		var start_lvl: int = next_lvl
		var end_lvl: int = TOTAL_CAMPAIGN_LEVELS if i == count - 1 else mini(start_lvl + span - 1, TOTAL_CAMPAIGN_LEVELS)
		next_lvl = end_lvl + 1
		var mascot_id := MascotCatalog.get_rescue_mascot_id_for_theme(t)
		var entry := {
			"order": i,
			"id": tid,
			"name": str(t["name"]),
			"kingdom": str(t["kingdom"]),
			"kingdom_index": int(t["kingdom_index"]),
			"unlock_levels": unlock_lvl,
			"start_level": start_lvl,
			"end_level": end_lvl,
			"level_count": end_lvl - start_lvl + 1,
			"mascot_id": mascot_id,
			"has_native_mascot": str(MascotCatalog.get_mascot(mascot_id).get("theme_id", "")) == tid,
			"description": str(TERRITORY_DESCRIPTIONS.get(tid, str(t["name"]))),
			"top": t["top"],
			"mid": t["mid"],
			"glow": t["glow"],
			"stars": t["stars"],
			"bg_tex": str(t.get("bg_tex", "")),
			"preview_tex": str(t.get("preview_tex", "")),
			"map_tex": TERRITORY_MAP_DIR + "%s.png" % tid,
		}
		out.append(entry)
	_chronological_cache = out
	return _chronological_cache


static func get_territory_by_id(tid: String) -> Dictionary:
	var canonical := ThemeCatalog.migrate_theme_id(tid)
	for terr in get_chronological_territories():
		if str(terr["id"]) == canonical:
			return terr
	return get_chronological_territories()[0]


static func get_territories_for_kingdom(kingdom: String) -> Array[Dictionary]:
	var all := get_chronological_territories()
	if kingdom == "" or kingdom == "all":
		return all
	var out: Array[Dictionary] = []
	for terr in all:
		if str(terr["kingdom"]) == kingdom:
			out.append(terr)
	return out


static func get_territory_for_level(level_num: int) -> Dictionary:
	var n := clampi(level_num, 1, TOTAL_CAMPAIGN_LEVELS)
	var list := get_chronological_territories()
	for terr in list:
		if n >= int(terr["start_level"]) and n <= int(terr["end_level"]):
			return terr
	return list[list.size() - 1]


static func get_mascot_id_for_territory(territory_id: String) -> String:
	var terr := get_territory_by_id(territory_id)
	return str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))


static func get_mascot_id_for_level(level_num: int) -> String:
	var terr := get_territory_for_level(level_num)
	return str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))


static func get_treasure_milestones() -> Array[Dictionary]:
	if not _treasures_cache.is_empty():
		return _treasures_cache

	# Balanced one-time treasure chests anchored beside milestone levels without replacing any level node.
	var specs: Array[Dictionary] = [
		{"level": 15, "coins": 75, "booster": "", "amount": 0, "title": "Atlantis Tide Chest"},
		{"level": 30, "coins": 50, "booster": "link", "amount": 1, "title": "Jellyfish Link Chest"},
		{"level": 50, "coins": 100, "booster": "", "amount": 0, "title": "Treasure Bay Vault"},
		{"level": 75, "coins": 60, "booster": "lightbulb", "amount": 1, "title": "Pearl Lantern Cache"},
		{"level": 100, "coins": 150, "booster": "compass", "amount": 1, "title": "Abyssal Century Chest"},
		{"level": 140, "coins": 120, "booster": "", "amount": 0, "title": "Volcanic Ember Cache"},
		{"level": 180, "coins": 120, "booster": "link", "amount": 1, "title": "Cloud Garden Relic"},
		{"level": 240, "coins": 140, "booster": "", "amount": 0, "title": "Molten Vault Chest"},
		{"level": 300, "coins": 150, "booster": "lightbulb", "amount": 1, "title": "Golden Gates Coffer"},
		{"level": 400, "coins": 160, "booster": "", "amount": 0, "title": "Frozen Falls Chest"},
		{"level": 500, "coins": 200, "booster": "compass", "amount": 1, "title": "Crimson Crest Chest"},
		{"level": 660, "coins": 180, "booster": "link", "amount": 1, "title": "Celestial Lotus Cache"},
		{"level": 820, "coins": 200, "booster": "", "amount": 0, "title": "Aurora Crown Chest"},
		{"level": 1000, "coins": 250, "booster": "compass", "amount": 1, "title": "Millennium Blaze Chest"},
		{"level": 1220, "coins": 220, "booster": "lightbulb", "amount": 1, "title": "Rainbow Prism Chest"},
		{"level": 1500, "coins": 260, "booster": "", "amount": 0, "title": "Frost Dragon Hoard"},
		{"level": 1850, "coins": 300, "booster": "link", "amount": 1, "title": "Eternal Sun Vault"},
		{"level": 2050, "coins": 320, "booster": "", "amount": 0, "title": "Eternal Winter Cache"},
		{"level": 2350, "coins": 500, "booster": "compass", "amount": 1, "title": "Eternal Paradise Crown"},
	]
	var out: Array[Dictionary] = []
	for sp in specs:
		var lvl: int = int(sp["level"])
		var tid := "treasure_L%d" % lvl
		var terr := get_territory_for_level(lvl)
		var entry := {
			"id": tid,
			"level_num": lvl,
			"title": str(sp["title"]),
			"coins": int(sp["coins"]),
			"booster": str(sp["booster"]),
			"booster_amount": int(sp["amount"]),
			"territory_id": str(terr["id"]),
			"kingdom": str(terr["kingdom"]),
		}
		out.append(entry)
		_treasure_by_level[lvl] = entry
	_treasures_cache = out
	return _treasures_cache


static func get_treasure_for_level(level_num: int) -> Dictionary:
	if _treasures_cache.is_empty():
		get_treasure_milestones()
	return _treasure_by_level.get(level_num, {})


static func get_treasure_by_id(treasure_id: String) -> Dictionary:
	for tr in get_treasure_milestones():
		if str(tr["id"]) == treasure_id:
			return tr
	return {}


static func load_territory_map_texture(theme_id: String, prefer_preview: bool = false) -> Texture2D:
	var terr := get_territory_by_id(theme_id)
	var canonical := str(terr["id"])
	var cache_key := "%s:%s" % [canonical, "prev" if prefer_preview else "full"]
	if _tex_cache.has(cache_key):
		_tex_lru.erase(cache_key)
		_tex_lru.append(cache_key)
		return _tex_cache[cache_key] as Texture2D

	var candidates: PackedStringArray = PackedStringArray()
	var map_path := str(terr.get("map_tex", ""))
	if map_path != "":
		candidates.append(map_path)
	if prefer_preview:
		candidates.append(str(terr.get("preview_tex", "")))
		candidates.append(str(terr.get("bg_tex", "")))
	else:
		candidates.append(str(terr.get("bg_tex", "")))
		candidates.append(str(terr.get("preview_tex", "")))

	var tex: Texture2D = null
	for p in candidates:
		if p != "" and ResourceLoader.exists(p):
			tex = ResourceLoader.load(p, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
			if tex != null:
				break
	if tex != null:
		_tex_cache[cache_key] = tex
		_tex_lru.append(cache_key)
		while _tex_lru.size() > MAX_MAP_TEX_CACHE:
			var old_key: String = _tex_lru.pop_front()
			_tex_cache.erase(old_key)
	return tex
