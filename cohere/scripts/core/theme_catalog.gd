class_name ThemeCatalog
extends RefCounted

## Unlockable Ocean Kingdom underwater worlds across 0–2,300 levels.
## First 6 flagship worlds include painted portrait illustrations plus shader ambience;
## additional higher-milestone ocean trenches keep deep-level rewards & save compatibility intact.

const DEFAULT_THEME_ID := "coral_lagoon"

const LEGACY_THEME_MIGRATION := {
	"space": "coral_lagoon",
	"cloudy_blue": "lost_atlantis",
	"golden_coast": "jellyfish_forest",
	"violet_sky": "treasure_bay",
	"blue_beam": "pearl_cavern",
	"blush_dawn": "midnight_ocean",
}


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
		{"id": "coral_lagoon", "name": "Coral Lagoon", "unlock_levels": 0, "preview_tex": "res://assets/textures/themes/coral_lagoon.png", "top": Color("#0A8EA4"), "mid": Color("#074E6B"), "glow": Color("#42D9D0"), "stars": Color("#E9FFF8")},
		{"id": "lost_atlantis", "name": "Lost Atlantis", "unlock_levels": 10, "preview_tex": "res://assets/textures/themes/lost_atlantis.png", "top": Color("#0B7894"), "mid": Color("#053B56"), "glow": Color("#38CFC7"), "stars": Color("#FFE0A3")},
		{"id": "jellyfish_forest", "name": "Jellyfish Forest", "unlock_levels": 20, "preview_tex": "res://assets/textures/themes/jellyfish_forest.png", "top": Color("#065874"), "mid": Color("#042D46"), "glow": Color("#FF8D91"), "stars": Color("#42D9D0")},
		{"id": "treasure_bay", "name": "Treasure Bay", "unlock_levels": 35, "preview_tex": "res://assets/textures/themes/treasure_bay.png", "top": Color("#0B8B9E"), "mid": Color("#054863"), "glow": Color("#FFE0A3"), "stars": Color("#E9FFF8")},
		{"id": "pearl_cavern", "name": "Pearl Cavern", "unlock_levels": 60, "preview_tex": "res://assets/textures/themes/pearl_cavern.png", "top": Color("#055272"), "mid": Color("#042B43"), "glow": Color("#5AEBE2"), "stars": Color("#FFE0A3")},
		{"id": "emerald_fields", "name": "Seafoam Shelf", "unlock_levels": 80, "preview_tex": "", "top": Color("#077D7D"), "mid": Color("#043E46"), "glow": Color("#2EDAC6"), "stars": Color("#E9FFF8")},
		{"id": "midnight_ocean", "name": "Midnight Ocean", "unlock_levels": 100, "preview_tex": "res://assets/textures/themes/midnight_ocean.png", "top": Color("#032238"), "mid": Color("#062D46"), "glow": Color("#34C4C2"), "stars": Color("#42D9D0")},
		{"id": "twilight_mist", "name": "Sapphire Current", "unlock_levels": 130, "preview_tex": "", "top": Color("#084D76"), "mid": Color("#05284A"), "glow": Color("#49BCE8"), "stars": Color("#E9FFF8")},
		{"id": "foggy_forest", "name": "Kelp Sanctuary", "unlock_levels": 160, "preview_tex": "", "top": Color("#066368"), "mid": Color("#04323C"), "glow": Color("#44CFAF"), "stars": Color("#D8FFF4")},
		{"id": "neon_haze", "name": "Siren Glow", "unlock_levels": 200, "preview_tex": "", "top": Color("#08547E"), "mid": Color("#052B4E"), "glow": Color("#FF8D91"), "stars": Color("#42D9D0")},
		{"id": "night_harbor", "name": "Night Harbor", "unlock_levels": 250, "preview_tex": "", "top": Color("#043354"), "mid": Color("#052039"), "glow": Color("#2C9EC6"), "stars": Color("#C9F7FA")},
		{"id": "moonlit_bay", "name": "Moonlit Cove", "unlock_levels": 310, "preview_tex": "", "top": Color("#07527A"), "mid": Color("#062B4D"), "glow": Color("#55C8EE"), "stars": Color("#FFE0A3")},
		{"id": "solar_flare", "name": "Sunlit Shallows", "unlock_levels": 370, "preview_tex": "", "top": Color("#0E8999"), "mid": Color("#074E64"), "glow": Color("#FFD88A"), "stars": Color("#FFF5D6")},
		{"id": "crystal_reef", "name": "Crystal Reef", "unlock_levels": 440, "preview_tex": "", "top": Color("#087690"), "mid": Color("#043C54"), "glow": Color("#42D9D0"), "stars": Color("#E9FFF8")},
		{"id": "aurora_veil", "name": "Tidal Aurora", "unlock_levels": 520, "preview_tex": "", "top": Color("#066A78"), "mid": Color("#053348"), "glow": Color("#45E4C3"), "stars": Color("#E9FFF8")},
		{"id": "velvet_dusk", "name": "Twilight Atoll", "unlock_levels": 600, "preview_tex": "", "top": Color("#0A5878"), "mid": Color("#072D49"), "glow": Color("#F5959E"), "stars": Color("#FFE0A3")},
		{"id": "jade_glow", "name": "Jade Lagoon", "unlock_levels": 700, "preview_tex": "", "top": Color("#067570"), "mid": Color("#03383F"), "glow": Color("#3CE0BA"), "stars": Color("#E9FFF8")},
		{"id": "deep_abyss", "name": "Deep Abyss", "unlock_levels": 800, "preview_tex": "", "top": Color("#032842"), "mid": Color("#03192D"), "glow": Color("#2AA2C2"), "stars": Color("#9CEFF5")},
		{"id": "summer_drift", "name": "Turquoise Drift", "unlock_levels": 900, "preview_tex": "", "top": Color("#0C8DA0"), "mid": Color("#064E6B"), "glow": Color("#50E2D4"), "stars": Color("#E9FFF8")},
		{"id": "amber_nebula", "name": "Amber Reef", "unlock_levels": 1020, "preview_tex": "", "top": Color("#0B6C82"), "mid": Color("#07364F"), "glow": Color("#F6C374"), "stars": Color("#FFE0A3")},
		{"id": "starlight_sea", "name": "Bioluminescent Bay", "unlock_levels": 1140, "preview_tex": "", "top": Color("#05486A"), "mid": Color("#042642"), "glow": Color("#42D9D0"), "stars": Color("#E9FFF8")},
		{"id": "pink_cosmos", "name": "Coral Garden", "unlock_levels": 1280, "preview_tex": "", "top": Color("#0A627E"), "mid": Color("#063350"), "glow": Color("#FF8D91"), "stars": Color("#FFE0A3")},
		{"id": "cobalt_prism", "name": "Cobalt Trench", "unlock_levels": 1420, "preview_tex": "", "top": Color("#054470"), "mid": Color("#042347"), "glow": Color("#3DBDF2"), "stars": Color("#E9FFF8")},
		{"id": "silver_comet", "name": "Pearl Tide", "unlock_levels": 1560, "preview_tex": "", "top": Color("#085C78"), "mid": Color("#052E44"), "glow": Color("#99EAE6"), "stars": Color("#FFFFFF")},
		{"id": "crimson_pulse", "name": "Anemone Bloom", "unlock_levels": 1700, "preview_tex": "", "top": Color("#095B74"), "mid": Color("#062C42"), "glow": Color("#FA7C87"), "stars": Color("#FFE0A3")},
		{"id": "glacial_arc", "name": "Arctic Fjord", "unlock_levels": 1850, "preview_tex": "", "top": Color("#097E96"), "mid": Color("#043E57"), "glow": Color("#63EDF2"), "stars": Color("#E9FFF8")},
		{"id": "mystic_crown", "name": "Poseidon Vault", "unlock_levels": 2000, "preview_tex": "", "top": Color("#075274"), "mid": Color("#052845"), "glow": Color("#F5C97B"), "stars": Color("#42D9D0")},
		{"id": "astral_horizon", "name": "Azure Horizon", "unlock_levels": 2150, "preview_tex": "", "top": Color("#0A7B96"), "mid": Color("#053D5A"), "glow": Color("#4CE3DA"), "stars": Color("#E9FFF8")},
		{"id": "zenith_bloom", "name": "Sunken Crown", "unlock_levels": 2225, "preview_tex": "", "top": Color("#086684"), "mid": Color("#05304A"), "glow": Color("#FFA0A3"), "stars": Color("#FFE0A3")},
		{"id": "celestial_vault", "name": "Ocean Kingdom", "unlock_levels": 2300, "preview_tex": "", "top": Color("#0A8A9E"), "mid": Color("#062D46"), "glow": Color("#42D9D0"), "stars": Color("#FFE0A3")},
	]


static func get_theme(theme_id: String) -> Dictionary:
	var canonical := migrate_theme_id(theme_id)
	var list: Array[Dictionary] = all_themes()
	for t in list:
		if str(t["id"]) == canonical:
			return t
	return list[0]


static func next_unlock_target(completed_count: int) -> Dictionary:
	for t in all_themes():
		var req: int = int(t["unlock_levels"])
		if req > completed_count:
			return t
	return {}
