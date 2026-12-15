class_name LevelSchema
extends RefCounted

## Data-driven level specification schema & normalizer.
## Supports categories, waves, subcategory spawns, bubble modifiers,
## streak config, booster unlocks, and tutorial flags.

const VALID_MODIFIERS: Array[String] = ["normal", "frozen", "locked", "hidden", "scrambled", "chain_lock"]


static func normalize_level(raw: Dictionary, fallback_id: int = 1) -> Dictionary:
	var level_id: int = int(raw.get("id", fallback_id))
	var sets_out: Array[Dictionary] = []
	var raw_sets: Array = raw.get("sets", [])
	for entry in raw_sets:
		var s: Dictionary = entry
		var packed := PackedStringArray()
		var raw_words: Array = s.get("words", [])
		for w in raw_words:
			packed.append(str(w))
		var required_size: int = int(s.get("required_size", packed.size()))
		if required_size <= 0:
			required_size = packed.size()
		var spawn_word: String = str(s.get("spawn_word", ""))
		var spawn_set: String = str(s.get("spawn_set", ""))
		var is_subcat: bool = bool(s.get("is_subcategory", spawn_word != ""))
		sets_out.append({
			"id": str(s.get("id", "")),
			"title": str(s.get("title", "")),
			"words": packed,
			"required_size": required_size,
			"spawn_word": spawn_word,
			"spawn_set": spawn_set,
			"is_subcategory": is_subcat,
			"wave": int(s.get("wave", 0)),
		})

	# Normalize Elemental Mystery Capsules (nested 2-3 hidden word objects)
	var capsules_out: Array[Dictionary] = []
	var capsule_held_words: Dictionary = {}
	var raw_capsules: Variant = raw.get("capsules", [])
	if raw_capsules is Array:
		for c_raw in (raw_capsules as Array):
			if not (c_raw is Dictionary):
				continue
			var cd: Dictionary = c_raw
			var c_words := PackedStringArray()
			var raw_cw: Variant = cd.get("words", [])
			if raw_cw is Array or raw_cw is PackedStringArray:
				for cw in raw_cw:
					var ws := str(cw)
					if ws != "":
						c_words.append(ws)
						capsule_held_words[ws] = true
			var req_cats: int = maxi(int(cd.get("required_categories", cd.get("countdown", cd.get("required", 1)))), 1)
			capsules_out.append({
				"id": str(cd.get("id", "capsule_%d" % (capsules_out.size() + 1))),
				"required_categories": req_cats,
				"words": c_words,
				"kingdom": str(cd.get("kingdom", "")),
			})

	var waves_out: Array[Dictionary] = []
	var raw_waves: Array = raw.get("waves", [])
	for w_entry in raw_waves:
		var w: Dictionary = w_entry
		var w_words := PackedStringArray()
		for ww in w.get("words", []):
			w_words.append(str(ww))
		waves_out.append({
			"index": int(w.get("index", waves_out.size())),
			"trigger_pops": int(w.get("trigger_pops", 0)),
			"words": w_words,
		})

	if waves_out.is_empty():
		waves_out = _derive_waves_from_sets(sets_out, capsule_held_words)

	var modifiers_out: Dictionary = {}
	var raw_mods: Dictionary = raw.get("modifiers", {})
	for key in raw_mods.keys():
		var m: Dictionary = raw_mods[key]
		var m_kind: String = str(m.get("kind", "normal"))
		var chain_cnt: int = clampi(int(m.get("chain_lock_count", m.get("chain_lock", 1 if m_kind == "chain_lock" else 0))), 0, 3)
		modifiers_out[str(key)] = {
			"kind": m_kind,
			"frozen_layers": int(m.get("frozen_layers", 0)),
			"locked": bool(m.get("locked", false)),
			"hidden": bool(m.get("hidden", false)),
			"scrambled": bool(m.get("scrambled", false)),
			"chain_lock_count": chain_cnt,
		}

	var goal: int = int(raw.get("goal", sets_out.size()))
	if goal <= 0:
		goal = sets_out.size()

	# Normalize extensible Elemental Animal Rescue objective block
	var rescue_raw: Variant = raw.get("rescue", {})
	var rescue_targets: Array[Dictionary] = []
	var rescue_enabled: bool = false
	if rescue_raw is Dictionary:
		var rdict: Dictionary = rescue_raw
		rescue_enabled = bool(rdict.get("enabled", false))
		var raw_targets: Variant = rdict.get("targets", [])
		if raw_targets is Array:
			for rt in raw_targets:
				if rt is Dictionary:
					var rtd: Dictionary = rt
					var req_cats: int = int(rtd.get("required_categories", rtd.get("required", 1)))
					rescue_targets.append({
						"id": str(rtd.get("id", "rescue_%d" % (rescue_targets.size() + 1))),
						"required_categories": req_cats,
						"mascot_id": str(rtd.get("mascot_id", "")),
					})
		if rescue_enabled and rescue_targets.is_empty():
			var fallback_req: int = int(rdict.get("required_categories", rdict.get("required", 1)))
			rescue_targets.append({
				"id": "rescue_1",
				"required_categories": fallback_req,
				"mascot_id": str(rdict.get("mascot_id", "")),
			})
		elif not rescue_targets.is_empty() and not rdict.has("enabled"):
			rescue_enabled = true
	var rescue_out := {
		"enabled": rescue_enabled and not rescue_targets.is_empty(),
		"targets": rescue_targets,
	}

	var raw_tut_id: String = str(raw.get("tutorial_id", ""))
	if raw_tut_id == "" and level_id == 2:
		raw_tut_id = "contextual_idle"

	return {
		"id": level_id,
		"name": str(raw.get("name", "Level %d" % level_id)),
		"moves": int(raw.get("moves", 30)),
		"goal": goal,
		"streak_required": int(raw.get("streak_required", 5)),
		"streak_bonus": int(raw.get("streak_bonus", 1)),
		"spend_move_on_invalid": bool(raw.get("spend_move_on_invalid", true)),
		"coin_reward": int(raw.get("coin_reward", 50)),
		"seed": int(raw.get("seed", level_id * 97 + 13)),
		"tutorial_id": raw_tut_id,
		"lesson": str(raw.get("lesson", "")),
		"mechanic_intro": str(raw.get("mechanic_intro", "")),
		"hint_charges": int(raw.get("hint_charges", 0)),
		"sets": sets_out,
		"waves": waves_out,
		"modifiers": modifiers_out,
		"rescue": rescue_out,
		"capsules": capsules_out,
	}


static func _derive_waves_from_sets(sets_out: Array[Dictionary], capsule_held_words: Dictionary = {}) -> Array[Dictionary]:
	var by_wave: Dictionary = {}
	var held_subcat_words: Dictionary = {}
	for spec in sets_out:
		if str(spec["spawn_word"]) != "":
			held_subcat_words[str(spec["spawn_word"])] = true
	for spec in sets_out:
		var w_idx: int = int(spec["wave"])
		if not by_wave.has(w_idx):
			by_wave[w_idx] = PackedStringArray()
		var arr: PackedStringArray = by_wave[w_idx]
		for word in spec["words"]:
			var ws := str(word)
			if held_subcat_words.has(ws) or capsule_held_words.has(ws):
				continue
			arr.append(ws)
		by_wave[w_idx] = arr

	var keys: Array = by_wave.keys()
	keys.sort()
	var waves: Array[Dictionary] = []
	for i in keys.size():
		var k: int = int(keys[i])
		waves.append({
			"index": k,
			"trigger_pops": k,
			"words": by_wave[k],
		})
	return waves
