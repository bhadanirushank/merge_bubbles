class_name ThemeCatalog
extends RefCounted

## Unlockable cosmic & sky themes with original palettes (30 themes across 0–2,300 levels).

static func all_themes() -> Array[Dictionary]:
	return [
		{"id": "space", "name": "Space", "unlock_levels": 0, "top": Color(0.018, 0.048, 0.125), "mid": Color(0.032, 0.145, 0.275), "glow": Color(0.058, 0.255, 0.415), "stars": Color(0.92, 0.96, 1.0)},
		{"id": "cloudy_blue", "name": "Cloudy Blue", "unlock_levels": 10, "top": Color(0.055, 0.165, 0.380), "mid": Color(0.110, 0.310, 0.580), "glow": Color(0.240, 0.520, 0.800), "stars": Color(0.95, 0.98, 1.0)},
		{"id": "golden_coast", "name": "Golden Coast", "unlock_levels": 20, "top": Color(0.125, 0.085, 0.215), "mid": Color(0.285, 0.155, 0.245), "glow": Color(0.560, 0.310, 0.220), "stars": Color(1.0, 0.91, 0.72)},
		{"id": "violet_sky", "name": "Violet Sky", "unlock_levels": 35, "top": Color(0.085, 0.040, 0.210), "mid": Color(0.195, 0.095, 0.385), "glow": Color(0.360, 0.190, 0.580), "stars": Color(0.94, 0.86, 1.0)},
		{"id": "blue_beam", "name": "Blue Beam", "unlock_levels": 60, "top": Color(0.020, 0.095, 0.220), "mid": Color(0.045, 0.220, 0.420), "glow": Color(0.110, 0.430, 0.650), "stars": Color(0.80, 0.97, 1.0)},
		{"id": "emerald_fields", "name": "Emerald Fields", "unlock_levels": 80, "top": Color(0.025, 0.115, 0.125), "mid": Color(0.045, 0.235, 0.225), "glow": Color(0.110, 0.410, 0.340), "stars": Color(0.84, 1.0, 0.92)},
		{"id": "blush_dawn", "name": "Blush Dawn", "unlock_levels": 100, "top": Color(0.150, 0.065, 0.180), "mid": Color(0.310, 0.120, 0.265), "glow": Color(0.520, 0.230, 0.350), "stars": Color(1.0, 0.88, 0.94)},
		{"id": "twilight_mist", "name": "Twilight Mist", "unlock_levels": 130, "top": Color(0.055, 0.060, 0.165), "mid": Color(0.120, 0.135, 0.310), "glow": Color(0.240, 0.260, 0.480), "stars": Color(0.90, 0.92, 1.0)},
		{"id": "foggy_forest", "name": "Foggy Forest", "unlock_levels": 160, "top": Color(0.035, 0.095, 0.095), "mid": Color(0.075, 0.185, 0.165), "glow": Color(0.155, 0.305, 0.255), "stars": Color(0.86, 0.96, 0.88)},
		{"id": "neon_haze", "name": "Neon Haze", "unlock_levels": 200, "top": Color(0.080, 0.025, 0.220), "mid": Color(0.180, 0.065, 0.410), "glow": Color(0.380, 0.160, 0.640), "stars": Color(0.92, 0.88, 1.0)},
		{"id": "night_harbor", "name": "Night Harbor", "unlock_levels": 250, "top": Color(0.015, 0.055, 0.150), "mid": Color(0.035, 0.135, 0.295), "glow": Color(0.090, 0.265, 0.460), "stars": Color(0.86, 0.95, 1.0)},
		{"id": "moonlit_bay", "name": "Moonlit Bay", "unlock_levels": 310, "top": Color(0.045, 0.080, 0.195), "mid": Color(0.095, 0.175, 0.365), "glow": Color(0.195, 0.350, 0.560), "stars": Color(0.95, 0.98, 1.0)},
		{"id": "solar_flare", "name": "Solar Flare", "unlock_levels": 370, "top": Color(0.165, 0.055, 0.125), "mid": Color(0.335, 0.115, 0.185), "glow": Color(0.580, 0.265, 0.210), "stars": Color(1.0, 0.92, 0.78)},
		{"id": "crystal_reef", "name": "Crystal Reef", "unlock_levels": 440, "top": Color(0.015, 0.125, 0.215), "mid": Color(0.040, 0.265, 0.390), "glow": Color(0.120, 0.485, 0.590), "stars": Color(0.84, 1.0, 0.98)},
		{"id": "aurora_veil", "name": "Aurora Veil", "unlock_levels": 520, "top": Color(0.025, 0.090, 0.185), "mid": Color(0.055, 0.240, 0.320), "glow": Color(0.145, 0.490, 0.435), "stars": Color(0.88, 1.0, 0.92)},
		{"id": "velvet_dusk", "name": "Velvet Dusk", "unlock_levels": 600, "top": Color(0.105, 0.035, 0.195), "mid": Color(0.225, 0.085, 0.345), "glow": Color(0.415, 0.185, 0.495), "stars": Color(0.98, 0.88, 0.98)},
		{"id": "jade_glow", "name": "Jade Glow", "unlock_levels": 700, "top": Color(0.020, 0.110, 0.115), "mid": Color(0.045, 0.245, 0.205), "glow": Color(0.115, 0.455, 0.325), "stars": Color(0.86, 1.0, 0.90)},
		{"id": "deep_abyss", "name": "Deep Abyss", "unlock_levels": 800, "top": Color(0.012, 0.028, 0.105), "mid": Color(0.028, 0.075, 0.225), "glow": Color(0.065, 0.175, 0.390), "stars": Color(0.88, 0.94, 1.0)},
		{"id": "summer_drift", "name": "Summer Drift", "unlock_levels": 900, "top": Color(0.065, 0.145, 0.320), "mid": Color(0.135, 0.285, 0.510), "glow": Color(0.275, 0.490, 0.720), "stars": Color(0.98, 0.96, 0.88)},
		{"id": "amber_nebula", "name": "Amber Nebula", "unlock_levels": 1020, "top": Color(0.140, 0.075, 0.165), "mid": Color(0.295, 0.165, 0.235), "glow": Color(0.540, 0.335, 0.225), "stars": Color(1.0, 0.93, 0.76)},
		{"id": "starlight_sea", "name": "Starlight Sea", "unlock_levels": 1140, "top": Color(0.022, 0.070, 0.195), "mid": Color(0.050, 0.170, 0.375), "glow": Color(0.125, 0.355, 0.595), "stars": Color(0.90, 0.98, 1.0)},
		{"id": "pink_cosmos", "name": "Pink Cosmos", "unlock_levels": 1280, "top": Color(0.145, 0.045, 0.195), "mid": Color(0.305, 0.105, 0.340), "glow": Color(0.545, 0.225, 0.475), "stars": Color(1.0, 0.90, 0.96)},
		{"id": "cobalt_prism", "name": "Cobalt Prism", "unlock_levels": 1420, "top": Color(0.025, 0.065, 0.240), "mid": Color(0.060, 0.155, 0.455), "glow": Color(0.145, 0.345, 0.710), "stars": Color(0.90, 0.95, 1.0)},
		{"id": "silver_comet", "name": "Silver Comet", "unlock_levels": 1560, "top": Color(0.050, 0.070, 0.160), "mid": Color(0.120, 0.155, 0.295), "glow": Color(0.255, 0.310, 0.495), "stars": Color(0.96, 0.98, 1.0)},
		{"id": "crimson_pulse", "name": "Crimson Pulse", "unlock_levels": 1700, "top": Color(0.155, 0.035, 0.140), "mid": Color(0.315, 0.080, 0.245), "glow": Color(0.555, 0.175, 0.355), "stars": Color(1.0, 0.88, 0.90)},
		{"id": "glacial_arc", "name": "Glacial Arc", "unlock_levels": 1850, "top": Color(0.025, 0.130, 0.240), "mid": Color(0.065, 0.285, 0.455), "glow": Color(0.165, 0.525, 0.695), "stars": Color(0.92, 1.0, 1.0)},
		{"id": "mystic_crown", "name": "Mystic Crown", "unlock_levels": 2000, "top": Color(0.095, 0.035, 0.235), "mid": Color(0.215, 0.085, 0.455), "glow": Color(0.415, 0.205, 0.695), "stars": Color(0.96, 0.90, 1.0)},
		{"id": "astral_horizon", "name": "Astral Horizon", "unlock_levels": 2150, "top": Color(0.030, 0.085, 0.215), "mid": Color(0.075, 0.215, 0.415), "glow": Color(0.185, 0.435, 0.655), "stars": Color(0.94, 0.98, 1.0)},
		{"id": "zenith_bloom", "name": "Zenith Bloom", "unlock_levels": 2225, "top": Color(0.115, 0.045, 0.220), "mid": Color(0.255, 0.110, 0.395), "glow": Color(0.480, 0.245, 0.595), "stars": Color(1.0, 0.92, 0.98)},
		{"id": "celestial_vault", "name": "Celestial Vault", "unlock_levels": 2300, "top": Color(0.025, 0.060, 0.180), "mid": Color(0.075, 0.185, 0.385), "glow": Color(0.210, 0.445, 0.695), "stars": Color(0.98, 0.98, 1.0)},
	]


static func get_theme(theme_id: String) -> Dictionary:
	var list: Array[Dictionary] = all_themes()
	for t in list:
		if str(t["id"]) == theme_id:
			return t
	return list[0]


static func next_unlock_target(completed_count: int) -> Dictionary:
	for t in all_themes():
		var req: int = int(t["unlock_levels"])
		if req > completed_count:
			return t
	return {}
