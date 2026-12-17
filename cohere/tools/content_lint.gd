class_name ContentLint
extends RefCounted

## Campaign content linter for all 2,350 levels in res://data/levels/levels.json.
## Verifies unique words per level, valid category sizes, empty/whitespace hygiene,
## forbidden brand strings, word length rules, scrambled modifier integrity, and
## territory mapping across the full campaign.

const FORBIDDEN_EXACT := ["Merge Bubbles", "MERGE BUBBLES", "COH-"]
const FORBIDDEN_NOCASE := ["cohere"]
const MAX_WORD_CHARS := 16


static func _check_forbidden(text: String) -> String:
	for p: String in FORBIDDEN_EXACT:
		if text.find(p) >= 0:
			return p
	for p: String in FORBIDDEN_NOCASE:
		if text.findn(p) >= 0:
			return p
	return ""


static func lint_level(level_idx: int, raw_lvl: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var level_num := int(raw_lvl.get("id", level_idx + 1))

	if level_num != level_idx + 1:
		errors.append("L%d: id mismatch (%d)" % [level_idx + 1, level_num])

	var terr := MapCatalog.get_territory_for_level(level_num)
	if terr.is_empty() or str(terr.get("id", "")) == "":
		errors.append("L%d: missing MapCatalog territory" % level_num)

	var sets_arr: Array = raw_lvl.get("sets", [])
	if sets_arr.is_empty():
		errors.append("L%d: empty sets array" % level_num)

	var seen_words := {}
	var seen_set_ids := {}
	for s_var in sets_arr:
		if not (s_var is Dictionary):
			errors.append("L%d: non-dictionary set entry" % level_num)
			continue
		var s: Dictionary = s_var
		var sid := str(s.get("id", ""))
		var title := str(s.get("title", ""))
		var req_size := int(s.get("required_size", 4))
		var words: Array = s.get("words", [])
		var is_sub := bool(s.get("is_subcategory", false))

		if sid == "":
			errors.append("L%d: empty set id" % level_num)
		elif seen_set_ids.has(sid):
			errors.append("L%d: duplicate set id '%s'" % [level_num, sid])
		seen_set_ids[sid] = true

		if title.strip_edges() == "":
			errors.append("L%d (%s): empty set title" % [level_num, sid])
		elif title != title.strip_edges() or title.find("  ") >= 0:
			errors.append("L%d (%s): whitespace issue in title '%s'" % [level_num, sid, title])
		var bad_t := _check_forbidden(title)
		if bad_t != "":
			errors.append("L%d (%s): forbidden string '%s' in title '%s'" % [level_num, sid, bad_t, title])

		if req_size <= 0 or words.size() != req_size:
			errors.append("L%d (%s): words.size()=%d != required_size=%d" % [level_num, sid, words.size(), req_size])

		if is_sub:
			var spawn_word := str(s.get("spawn_word", ""))
			var spawn_set := str(s.get("spawn_set", ""))
			if spawn_word == "" or spawn_set == "":
				errors.append("L%d (%s): subcategory missing spawn_word or spawn_set" % [level_num, sid])

		for w_var in words:
			var w := str(w_var)
			if w.strip_edges() == "":
				errors.append("L%d (%s): empty word" % [level_num, sid])
				continue
			if w != w.strip_edges() or w.find("  ") >= 0:
				errors.append("L%d (%s): whitespace issue in word '%s'" % [level_num, sid, w])
			var bad_w := _check_forbidden(w)
			if bad_w != "":
				errors.append("L%d (%s): forbidden string '%s' in word '%s'" % [level_num, sid, bad_w, w])
			if w.length() > MAX_WORD_CHARS:
				errors.append("L%d (%s): word '%s' exceeds max length %d" % [level_num, sid, w, MAX_WORD_CHARS])
			elif w.length() > 13:
				warnings.append("L%d (%s): long word '%s' (%d chars)" % [level_num, sid, w, w.length()])
			if seen_words.has(w):
				errors.append("L%d: duplicate word '%s'" % [level_num, w])
			seen_words[w] = sid

	# Verify scrambled & modifier entries reference valid words on the level
	var mods: Variant = raw_lvl.get("modifiers", {})
	if mods is Dictionary:
		for mod_word in (mods as Dictionary).keys():
			var mw := str(mod_word)
			if not seen_words.has(mw):
				errors.append("L%d: modifier references unknown word '%s'" % [level_num, mw])
			var m_spec: Variant = (mods as Dictionary)[mod_word]
			if m_spec is Dictionary and str((m_spec as Dictionary).get("kind", "")) == "scrambled":
				if not bool((m_spec as Dictionary).get("scrambled", false)):
					errors.append("L%d: scrambled modifier on '%s' missing scrambled=true" % [level_num, mw])
				if mw.length() < 2:
					errors.append("L%d: scrambled word '%s' too short" % [level_num, mw])

	# Verify capsules words exist in sets
	var caps: Variant = raw_lvl.get("capsules", [])
	if caps is Array:
		for c_var in (caps as Array):
			if c_var is Dictionary:
				for cw_var in (c_var as Dictionary).get("words", []):
					var cw := str(cw_var)
					if not seen_words.has(cw):
						errors.append("L%d: capsule references unknown word '%s'" % [level_num, cw])

	return {"errors": errors, "warnings": warnings}


static func run_all() -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var total := LevelRepository.count()
	for i in total:
		var raw_lvl := LevelRepository.get_level(i)
		var res := lint_level(i, raw_lvl)
		for e: String in res["errors"]:
			errors.append(e)
		for w: String in res["warnings"]:
			warnings.append(w)
	return {
		"levels_checked": total,
		"error_count": errors.size(),
		"errors": errors,
		"warning_count": warnings.size(),
		"warnings": warnings,
	}
