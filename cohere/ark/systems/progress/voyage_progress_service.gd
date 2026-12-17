class_name VoyageProgressService
extends RefCounted

## Read models over MapCatalog, LevelRepository, ThemeCatalog, MascotCatalog,
## DifficultyService, and GameManager for the Phase 5 Voyage Chart.

const REALM_ORDER := ["ocean", "fire", "ice", "heaven"]

const REALM_ART := {
	"ocean": "res://assets/textures/ui_hud/ui_elem_ocean.png",
	"fire": "res://assets/textures/ui_hud/ui_elem_fire.png",
	"ice": "res://assets/textures/ui_hud/ui_elem_ice.png",
	"heaven": "res://assets/textures/ui_hud/ui_elem_heaven.png",
}

const CAPSULE_ART := {
	"ocean": "res://assets/textures/capsules/capsule_ocean_shell.png",
	"fire": "res://assets/textures/capsules/capsule_fire_phoenix_egg.png",
	"ice": "res://assets/textures/capsules/capsule_ice_crystal.png",
	"heaven": "res://assets/textures/capsules/capsule_heaven_lotus.png",
}

const CHEST_ICON_PATH := "res://assets/textures/map/icon_treasure_chest.png"
const LOCK_ICON_PATH := "res://assets/textures/ui_home/ui_lock_gold.png"


static func _gm_state(gm: Node) -> Dictionary:
	if gm == null:
		return {}
	var raw: Variant = gm.get("state")
	return raw as Dictionary if raw is Dictionary else {}


static func _highest_unlocked_num(gm: Node) -> int:
	if gm == null:
		return 1
	return int(gm.call("get_highest_unlocked_index")) + 1


static func _current_level_num(gm: Node) -> int:
	if gm == null:
		return 1
	return int(gm.call("get_current_level_index")) + 1


static func get_realm_summaries(gm: Node) -> Array[Dictionary]:
	var highest_num := _highest_unlocked_num(gm)
	var st := _gm_state(gm)
	var roster: Array = st.get("roster", []) if st.get("roster") is Array else []
	var completed: Dictionary = st.get("completed_levels", {}) if st.get("completed_levels") is Dictionary else {}

	var out: Array[Dictionary] = []
	for realm in REALM_ORDER:
		var terrs := MapCatalog.get_territories_for_kingdom(realm)
		var layout: Dictionary = MapCatalog.WORLD_KINGDOM_LAYOUT.get(realm, {})
		var min_start := MapCatalog.TOTAL_CAMPAIGN_LEVELS
		var friends_rescued := 0
		for terr in terrs:
			var sl := int(terr.get("start_level", 1))
			min_start = mini(min_start, sl)
			var mid := str(terr.get("mascot_id", ""))
			if (mid != "" and roster.has(mid)) or bool(completed.get(str(sl), false)):
				friends_rescued += 1

		var stars_info: Dictionary = gm.call("get_kingdom_star_progress", realm) if gm != null else {"earned": 0, "max": 0}
		var hero_tid := str(layout.get("hero_theme_id", ThemeCatalog.DEFAULT_THEME_ID))
		var hero_theme := ThemeCatalog.get_theme(hero_tid)
		var map_p := MapCatalog.TERRITORY_MAP_DIR + "%s.png" % hero_tid
		var card_art := map_p if ResourceLoader.exists(map_p) else str(hero_theme.get("preview_tex", hero_theme.get("bg_tex", "")))
		out.append({
			"realm": realm,
			"name": str(layout.get("name", realm.capitalize())),
			"subtitle": str(layout.get("subtitle", "")),
			"unlock_level": min_start,
			"unlocked": highest_num >= min_start,
			"stars_earned": int(stars_info.get("earned", 0)),
			"stars_max": int(stars_info.get("max", 0)),
			"friends_rescued": friends_rescued,
			"friends_total": terrs.size(),
			"territory_count": terrs.size(),
			"icon_path": str(REALM_ART.get(realm, "")),
			"preview_tex": card_art,
		})
	return out


static func get_territory_summary(terr: Dictionary, gm: Node) -> Dictionary:
	var tid := str(terr.get("id", ""))
	var sl := int(terr.get("start_level", 1))
	var el := int(terr.get("end_level", 1))
	var total_lvls := maxi(el - sl + 1, 1)
	var highest_num := _highest_unlocked_num(gm)
	var st := _gm_state(gm)
	var completed_dict: Dictionary = st.get("completed_levels", {}) if st.get("completed_levels") is Dictionary else {}
	var completed_cnt := 0
	for ln in range(sl, el + 1):
		if bool(completed_dict.get(str(ln), false)):
			completed_cnt += 1

	var star_info: Dictionary = gm.call("get_territory_star_progress", tid) if gm != null else {"earned": 0, "max": total_lvls * 3}
	var claimable_tr := {}
	var territory_treasures: Array[Dictionary] = []
	for tr_item in MapCatalog.get_treasure_milestones():
		var tr_lvl := int(tr_item.get("level_num", 0))
		if tr_lvl >= sl and tr_lvl <= el:
			var tr_id := str(tr_item.get("id", ""))
			var is_claimed: bool = bool(gm.call("is_treasure_claimed", tr_id)) if gm != null else false
			var is_claimable: bool = bool(gm.call("can_claim_treasure", tr_id)) if gm != null else false
			var tr_copy := tr_item.duplicate(true)
			tr_copy["claimed"] = is_claimed
			tr_copy["claimable"] = is_claimable
			territory_treasures.append(tr_copy)
			if is_claimable and claimable_tr.is_empty():
				claimable_tr = tr_copy

	var mid := str(terr.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
	var mascot_meta := MascotCatalog.get_mascot(mid)
	var portrait_tex: Dictionary = mascot_meta.get("textures", {})
	return {
		"id": tid,
		"name": str(terr.get("name", tid)),
		"kingdom": str(terr.get("kingdom", "ocean")),
		"start_level": sl,
		"end_level": el,
		"level_count": total_lvls,
		"unlocked": highest_num >= sl,
		"completed_count": completed_cnt,
		"progress_01": float(completed_cnt) / float(total_lvls),
		"stars_earned": int(star_info.get("earned", 0)),
		"stars_max": int(star_info.get("max", total_lvls * 3)),
		"mascot_id": mid,
		"mascot_name": "Pip" if mid == "mascot_ocean_octopus" else str(mascot_meta.get("name", "")),
		"portrait_path": str(portrait_tex.get("portrait", portrait_tex.get("idle", ""))),
		"preview_tex": str(terr.get("preview_tex", terr.get("bg_tex", ""))),
		"treasures": territory_treasures,
		"claimable_treasure": claimable_tr,
	}


static func get_level_cell_data(level_num: int, gm: Node) -> Dictionary:
	var idx := clampi(level_num - 1, 0, maxi(LevelRepository.count() - 1, 0))
	var highest_num := _highest_unlocked_num(gm)
	var cur_num := _current_level_num(gm)
	var unlocked: bool = level_num <= highest_num
	var completed: bool = bool(gm.call("is_level_completed", level_num)) if gm != null else false
	var stars: int = int(gm.call("get_level_best_stars", level_num)) if gm != null else 0
	var summary := LevelRepository.get_level_map_summary(idx)
	var tier := DifficultyService.get_tier(level_num)
	var tr_spec := MapCatalog.get_treasure_for_level(level_num)
	var has_treasure := not tr_spec.is_empty()
	var tr_id := str(tr_spec.get("id", ""))
	var tr_claimed: bool = bool(gm.call("is_treasure_claimed", tr_id)) if (has_treasure and gm != null) else false
	var tr_claimable: bool = bool(gm.call("can_claim_treasure", tr_id)) if (has_treasure and gm != null) else false
	return {
		"level_num": level_num,
		"level_index": idx,
		"unlocked": unlocked,
		"completed": completed,
		"is_current": unlocked and level_num == cur_num,
		"stars": stars,
		"tier": tier,
		"tier_marker": DifficultyService.get_tier_marker(tier),
		"has_rescue": bool(summary.get("has_rescue", false)),
		"has_treasure": has_treasure,
		"treasure": tr_spec,
		"treasure_id": tr_id,
		"treasure_claimed": tr_claimed,
		"treasure_claimable": tr_claimable,
	}


static func get_level_preview_data(level_num: int, gm: Node) -> Dictionary:
	var safe_num := clampi(level_num, 1, maxi(LevelRepository.count(), 1))
	var idx := safe_num - 1
	var terr := MapCatalog.get_territory_for_level(safe_num)
	var realm := str(terr.get("kingdom", "ocean"))
	var summary := LevelRepository.get_level_map_summary(idx)
	var lvl := LevelRepository.get_level(idx)
	var st := _gm_state(gm)
	var unlocked: bool = safe_num <= _highest_unlocked_num(gm)
	var completed: bool = bool(gm.call("is_level_completed", safe_num)) if gm != null else false
	var best_stars: int = int(gm.call("get_level_best_stars", safe_num)) if gm != null else 0
	var tier := DifficultyService.get_tier(safe_num)

	var mechs: Array[Dictionary] = []
	if bool(summary.get("has_rescue", false)):
		mechs.append({
			"id": "rescue",
			"title": "Animal Rescue",
			"desc": "Complete full groups to break the bubble and free the baby animal.",
			"icon_path": "res://assets/textures/ui_home/ui_heart_gem.png",
		})
	if bool(summary.get("has_chain_lock", false)):
		mechs.append({
			"id": "chain_lock",
			"title": "Chain Lock",
			"desc": "Chained bubbles open after other groups are done.",
			"icon_path": str(LOCK_ICON_PATH),
		})
	if bool(summary.get("has_capsules", false)):
		mechs.append({
			"id": "capsule",
			"title": "Mystery Capsule",
			"desc": "Complete groups to open the capsule and release hidden words.",
			"icon_path": str(CAPSULE_ART.get(realm, CAPSULE_ART["ocean"])),
		})

	var mods: Variant = lvl.get("modifiers", {})
	var has_frozen := false
	var has_locked := false
	var has_hidden := false
	var has_scrambled := false
	if mods is Dictionary:
		for wk in (mods as Dictionary).keys():
			var m_item: Variant = (mods as Dictionary)[wk]
			if not (m_item is Dictionary):
				continue
			var md := m_item as Dictionary
			var kind := str(md.get("kind", "normal"))
			if kind == "frozen" or int(md.get("frozen_layers", 0)) > 0:
				has_frozen = true
			if kind == "locked" or bool(md.get("locked", false)):
				has_locked = true
			if kind == "hidden" or bool(md.get("hidden", false)):
				has_hidden = true
			if kind == "scrambled" or bool(md.get("scrambled", false)):
				has_scrambled = true

	if has_frozen:
		mechs.append({
			"id": "frozen",
			"title": "Frozen",
			"desc": "Frozen bubbles can't move. Merge nearby to crack the ice.",
			"icon_path": str(REALM_ART["ice"]),
		})
	if has_locked:
		mechs.append({
			"id": "locked",
			"title": "Locked",
			"desc": "Locked bubbles open as groups are completed.",
			"icon_path": str(LOCK_ICON_PATH),
		})
	if has_hidden:
		mechs.append({
			"id": "hidden",
			"title": "Hidden",
			"desc": "'???' bubbles reveal their word as you progress.",
			"icon_path": "res://assets/textures/ui_hud/ui_booster_hint.png",
		})
	if has_scrambled:
		mechs.append({
			"id": "scrambled",
			"title": "Scrambled",
			"desc": "Scrambled letters settle once you start their group.",
			"icon_path": "res://assets/textures/ui_hud/ui_booster_shuffle.png",
		})

	var has_subcat := false
	var sets_v: Variant = lvl.get("sets", [])
	if sets_v is Array:
		for s_raw in (sets_v as Array):
			if s_raw is Dictionary and bool((s_raw as Dictionary).get("is_subcategory", false)):
				has_subcat = true
				break
	if has_subcat:
		mechs.append({
			"id": "subcategory",
			"title": "Subcategory",
			"desc": "Some groups become a new word — keep merging!",
			"icon_path": "res://assets/textures/ui_hud/ui_booster_link.png",
		})

	var tr_spec := MapCatalog.get_treasure_for_level(safe_num)
	var tr_id := str(tr_spec.get("id", ""))
	var tr_claimed: bool = bool(gm.call("is_treasure_claimed", tr_id)) if (tr_id != "" and gm != null) else false

	return {
		"level_num": safe_num,
		"level_index": idx,
		"territory_id": str(terr.get("id", "")),
		"territory_name": str(terr.get("name", "Coral Lagoon")),
		"realm": realm,
		"unlocked": unlocked,
		"completed": completed,
		"best_stars": best_stars,
		"tier": tier,
		"tier_label": DifficultyService.get_tier_label(tier),
		"groups": int(summary.get("goal", 2)),
		"moves": int(summary.get("moves", 20)),
		"mechanics": mechs,
		"fair_winds": DifficultyService.get_fair_winds_preview(st),
		"treasure": tr_spec,
		"treasure_claimed": tr_claimed,
	}


static func claim_treasure(treasure_id: String, gm: Node) -> Dictionary:
	if gm == null or treasure_id == "":
		return {"ok": false}
	var res: Variant = gm.call("claim_map_treasure", treasure_id)
	if res is Dictionary:
		return res as Dictionary
	return {"ok": false}
