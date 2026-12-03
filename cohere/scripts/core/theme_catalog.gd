class_name ThemeCatalog
extends RefCounted

## Unlockable cosmic & sky themes with original palettes.

static func all_themes() -> Array[Dictionary]:
	return [
		{"id": "space", "name": "Space", "unlock_levels": 0, "top": Color(0.027, 0.067, 0.141), "mid": Color(0.047, 0.118, 0.235), "glow": Color(0.075, 0.215, 0.365), "stars": Color(0.88, 0.94, 1.0)},
		{"id": "cloudy_blue", "name": "Cloudy Blue", "unlock_levels": 10, "top": Color(0.055, 0.165, 0.380), "mid": Color(0.110, 0.310, 0.580), "glow": Color(0.240, 0.520, 0.800), "stars": Color(0.95, 0.98, 1.0)},
		{"id": "golden_coast", "name": "Golden Coast", "unlock_levels": 20, "top": Color(0.125, 0.085, 0.215), "mid": Color(0.285, 0.155, 0.245), "glow": Color(0.560, 0.310, 0.220), "stars": Color(1.0, 0.91, 0.72)},
		{"id": "violet_sky", "name": "Violet Sky", "unlock_levels": 35, "top": Color(0.085, 0.040, 0.210), "mid": Color(0.195, 0.095, 0.385), "glow": Color(0.360, 0.190, 0.580), "stars": Color(0.94, 0.86, 1.0)},
		{"id": "blue_beam", "name": "Blue Beam", "unlock_levels": 60, "top": Color(0.020, 0.095, 0.220), "mid": Color(0.045, 0.220, 0.420), "glow": Color(0.110, 0.430, 0.650), "stars": Color(0.80, 0.97, 1.0)},
		{"id": "emerald_fields", "name": "Emerald Fields", "unlock_levels": 80, "top": Color(0.025, 0.115, 0.125), "mid": Color(0.045, 0.235, 0.225), "glow": Color(0.110, 0.410, 0.340), "stars": Color(0.84, 1.0, 0.92)},
		{"id": "blush_dawn", "name": "Blush Dawn", "unlock_levels": 100, "top": Color(0.150, 0.065, 0.180), "mid": Color(0.310, 0.120, 0.265), "glow": Color(0.520, 0.230, 0.350), "stars": Color(1.0, 0.88, 0.94)},
		{"id": "twilight_mist", "name": "Twilight Mist", "unlock_levels": 130, "top": Color(0.055, 0.060, 0.165), "mid": Color(0.120, 0.135, 0.310), "glow": Color(0.240, 0.260, 0.480), "stars": Color(0.90, 0.92, 1.0)},
		{"id": "foggy_forest", "name": "Foggy Forest", "unlock_levels": 160, "top": Color(0.035, 0.095, 0.095), "mid": Color(0.075, 0.185, 0.165), "glow": Color(0.155, 0.305, 0.255), "stars": Color(0.86, 0.96, 0.88)},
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
