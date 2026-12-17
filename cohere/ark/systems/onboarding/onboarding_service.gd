class_name OnboardingService
extends RefCounted

## Phase 4 onboarding state, Copy Deck translation registry, Pip first-rescue
## rewards, and returning-player sheet eligibility.

const DATA_PATH := "res://ark/data/onboarding.json"
const PIP_MASCOT_ID := "mascot_ocean_octopus"

static var _config_cache: Dictionary = {}
static var _translations_registered: bool = false


static func load_config() -> Dictionary:
	if not _config_cache.is_empty():
		return _config_cache
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var j := JSON.new()
	if j.parse(raw) == OK and j.data is Dictionary:
		_config_cache = j.data
	return _config_cache


static func register_translations() -> void:
	if _translations_registered:
		return
	_translations_registered = true
	var cfg := load_config()
	var tr_map: Variant = cfg.get("translations", {})
	if not (tr_map is Dictionary):
		return
	for loc_key in (tr_map as Dictionary).keys():
		var entries: Variant = (tr_map as Dictionary)[loc_key]
		if not (entries is Dictionary):
			continue
		var tr_obj := Translation.new()
		tr_obj.locale = str(loc_key)
		for msg_k in (entries as Dictionary).keys():
			tr_obj.add_message(str(msg_k), str((entries as Dictionary)[msg_k]))
		TranslationServer.add_translation(tr_obj)


static func get_pip_meta() -> Dictionary:
	var cfg := load_config()
	var pip: Variant = cfg.get("pip", {})
	if pip is Dictionary and not (pip as Dictionary).is_empty():
		return (pip as Dictionary).duplicate(true)
	return {
		"mascot_id": PIP_MASCOT_ID,
		"name": "Pip",
		"species": "Baby Octopus",
		"territory": "Coral Lagoon",
		"realm": "ocean",
		"perk_summary": "+1 wind move at level start",
	}


static func get_returning_bullets() -> Array[String]:
	var cfg := load_config()
	var rs: Variant = cfg.get("returning_sheet", {})
	var out: Array[String] = []
	if rs is Dictionary and (rs as Dictionary).get("bullets") is Array:
		for b in (rs as Dictionary)["bullets"]:
			out.append(str(b))
	if out.is_empty():
		out = [
			"Your friends are already aboard the Ark.",
			"Pick a Companion for a helping perk.",
			"A Daily Rescue and Weekly Festival are waiting.",
		]
	return out


static func complete_onboarding(state: Dictionary, completed_categories: Array = []) -> void:
	if state.is_empty():
		return
	var pip_id := PIP_MASCOT_ID

	var roster: Array = []
	if state.get("roster") is Array:
		roster = (state["roster"] as Array).duplicate()
	if not roster.has(pip_id):
		roster.append(pip_id)
	state["roster"] = roster

	if str(state.get("companion", "")) == "":
		state["companion"] = pip_id

	var r_log: Dictionary = {}
	if state.get("rescue_log") is Dictionary:
		r_log = (state["rescue_log"] as Dictionary).duplicate(true)
	else:
		r_log = {"total_rescued": 0, "by_species": {}, "by_realm": {"ocean": 0, "fire": 0, "ice": 0, "heaven": 0}, "friends_joined": []}
	var joined: Array = (r_log.get("friends_joined", []) as Array).duplicate() if r_log.get("friends_joined") is Array else []
	if not joined.has(pip_id):
		joined.append(pip_id)
	r_log["friends_joined"] = joined
	state["rescue_log"] = r_log

	var cats_to_add: Array[String] = []
	for c in completed_categories:
		var cs := str(c).strip_edges()
		if cs != "" and not cats_to_add.has(cs):
			cats_to_add.append(cs)
	if cats_to_add.is_empty():
		var lvl1 := LevelRepository.get_level(0)
		for s_raw in (lvl1.get("sets", []) as Array):
			var title := str((s_raw as Dictionary).get("title", "")).strip_edges()
			if title != "" and not cats_to_add.has(title):
				cats_to_add.append(title)
	if cats_to_add.is_empty():
		cats_to_add = ["Fruits", "Animals"]

	var disc: Array = []
	if state.get("discovered_categories") is Array:
		disc = (state["discovered_categories"] as Array).duplicate()
	for ct in cats_to_add:
		if not disc.has(ct):
			disc.append(ct)
	state["discovered_categories"] = disc

	var journal: Dictionary = {}
	if state.get("journal") is Dictionary:
		journal = (state["journal"] as Dictionary).duplicate(true)
	else:
		journal = {"cards": []}
	var cards: Array = (journal.get("cards", []) as Array).duplicate(true) if journal.get("cards") is Array else []
	var existing_titles := {}
	for item in cards:
		if item is Dictionary:
			existing_titles[str((item as Dictionary).get("title", ""))] = true

	var lvl1_sets: Array = LevelRepository.get_level(0).get("sets", [])
	for ct in cats_to_add:
		if existing_titles.has(ct):
			continue
		var words := PackedStringArray()
		for s_raw in lvl1_sets:
			var sd: Dictionary = s_raw
			if str(sd.get("title", "")) == ct:
				var wlist: Variant = sd.get("words", [])
				if wlist is Array or wlist is PackedStringArray:
					for w in wlist:
						words.append(str(w))
				break
		cards.append({
			"title": ct,
			"words": Array(words),
			"realm": "ocean",
		})
		existing_titles[ct] = true
	journal["cards"] = cards
	state["journal"] = journal

	var tut_seen: Dictionary = (state.get("tutorials_seen", {}) as Dictionary).duplicate(true) if state.get("tutorials_seen") is Dictionary else {}
	tut_seen["first_merge"] = true
	tut_seen["first_merge_pop"] = true
	state["tutorials_seen"] = tut_seen

	state["onboarding_done"] = true
	state["returning_sheet_seen"] = true


static func should_show_returning_sheet(state: Dictionary) -> bool:
	if state.is_empty():
		return false
	if not bool(state.get("onboarding_done", false)):
		return false
	if bool(state.get("returning_sheet_seen", false)):
		return false
	var cur_idx := int(state.get("current_level_index", 0))
	var completed: Variant = state.get("completed_levels", {})
	var has_completed := completed is Dictionary and not (completed as Dictionary).is_empty()
	return cur_idx > 0 or has_completed


static func mark_returning_sheet_seen(state: Dictionary) -> void:
	if not state.is_empty():
		state["returning_sheet_seen"] = true


static func get_roster_preview_entries(state: Dictionary, limit: int = 4) -> Array[Dictionary]:
	var roster: Array = state.get("roster", []) if state.get("roster") is Array else []
	var companion_id := str(state.get("companion", ""))
	var out: Array[Dictionary] = []
	var unlocked_entries: Array[Dictionary] = []
	var locked_entries: Array[Dictionary] = []

	for terr in MapCatalog.get_chronological_territories():
		var mid := str(terr.get("mascot_id", ""))
		if mid == "":
			continue
		var m_meta := MascotCatalog.get_mascot(mid)
		var m_name := "Pip" if mid == PIP_MASCOT_ID else str(m_meta.get("name", mid))
		var t_name := str(terr.get("name", "Coral Lagoon"))
		var realm_id := str(terr.get("kingdom", "ocean"))
		var is_unlocked := roster.has(mid)
		var entry := {
			"mascot_id": mid,
			"name": m_name,
			"territory": t_name,
			"realm": realm_id,
			"unlocked": is_unlocked,
			"is_companion": is_unlocked and mid == companion_id,
			"start_level": int(terr.get("start_level", 1)),
		}
		if is_unlocked:
			unlocked_entries.append(entry)
		else:
			locked_entries.append(entry)

	for u in unlocked_entries:
		out.append(u)
		if out.size() >= limit:
			return out
	for l in locked_entries:
		out.append(l)
		if out.size() >= limit:
			return out
	return out
