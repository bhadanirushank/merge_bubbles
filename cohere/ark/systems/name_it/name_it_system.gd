class_name NameItSystem
extends RefCounted

## Phase 8 Name-It bonus system (spec §6.7):
## When a category completes outside tutorial levels 1-5, offers 3 unique choices
## (real category name + 2 decoys from same realm pool) for 3s without blocking board input.
## Correct tap = +15 coins via EconomyService; wrong/ignored = no penalty.

const MIN_LEVEL_NUM := 6
const DISPLAY_SECONDS := 3.0

const FALLBACK_REALM_TITLES := {
	"ocean": ["Sea Creatures", "Coral Reef", "Tides & Waves", "Sailing", "Shells", "Islands"],
	"fire": ["Volcanoes", "Campfire", "Spices", "Gems", "Desert", "Metals"],
	"ice": ["Winter Wear", "Arctic Life", "Glaciers", "Snow Sports", "Hot Drinks", "Peaks"],
	"heaven": ["Clouds", "Stars", "Music", "Flowers", "Dreams", "Light"],
}

static var _realm_pool_cache: Dictionary = {}


static func is_enabled(gm: Node) -> bool:
	if gm == null:
		return true
	return bool(gm.call("get_setting", "name_it_enabled", true))


static func set_enabled(gm: Node, enabled: bool) -> void:
	if gm != null and gm.has_method("set_setting"):
		gm.call("set_setting", "name_it_enabled", enabled)


static func is_eligible(level_num: int, gm: Node) -> bool:
	return level_num >= MIN_LEVEL_NUM and is_enabled(gm)


static func get_realm_categories(realm: String) -> PackedStringArray:
	var r := realm.to_lower()
	if not FALLBACK_REALM_TITLES.has(r):
		r = "ocean"
	if _realm_pool_cache.has(r):
		return _realm_pool_cache[r] as PackedStringArray

	var seen := {}
	var out := PackedStringArray()
	var total := LevelRepository.count()
	for i in total:
		var terr := MapCatalog.get_territory_for_level(i + 1)
		if str(terr.get("kingdom", "")).to_lower() != r:
			continue
		var lvl := LevelRepository.get_level(i)
		var sets_v: Variant = lvl.get("sets", [])
		if sets_v is Array:
			for s_var in (sets_v as Array):
				if s_var is Dictionary:
					var title := str((s_var as Dictionary).get("title", "")).strip_edges()
					if title != "" and not seen.has(title.to_lower()):
						seen[title.to_lower()] = true
						out.append(title)
		if out.size() >= 64:
			break

	for fb in (FALLBACK_REALM_TITLES[r] as Array):
		var fs := str(fb)
		if not seen.has(fs.to_lower()):
			seen[fs.to_lower()] = true
			out.append(fs)

	_realm_pool_cache[r] = out
	return out


static func build_choices(real_title: String, realm: String, seed_val: int = -1) -> Array[String]:
	var clean_real := real_title.strip_edges()
	var pool := get_realm_categories(realm)
	var decoys: Array[String] = []
	for cand in pool:
		var cs := str(cand)
		if cs.to_lower() != clean_real.to_lower():
			decoys.append(cs)

	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var picked: Array[String] = []
	while picked.size() < 2 and not decoys.is_empty():
		var idx := rng.randi_range(0, decoys.size() - 1)
		picked.append(decoys[idx])
		decoys.remove_at(idx)

	var choices: Array[String] = [clean_real]
	for d in picked:
		choices.append(d)

	# Fisher-Yates shuffle
	for i in range(choices.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := choices[i]
		choices[i] = choices[j]
		choices[j] = tmp
	return choices
