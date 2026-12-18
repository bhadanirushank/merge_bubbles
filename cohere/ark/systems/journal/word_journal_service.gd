class_name WordJournalService
extends RefCounted

## Phase 10 Word Journal (spec §5.8 & §6.11):
## - Loads authored Word Cards catalog from res://ark/data/word_cards.json (Levels 1-300)
## - Records newly discovered category Word Cards without duplicates
## - Searches live across category titles and member words
## - Provides hydrated Word Card detail (words, clue, realm, review status)

const DATA_PATH := "res://ark/data/word_cards.json"

static var _catalog_cache: Array[Dictionary] = []
static var _catalog_by_key: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _catalog_cache.is_empty():
		return
	if not FileAccess.file_exists(DATA_PATH):
		return
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var j := JSON.new()
	if j.parse(raw) != OK or not (j.data is Dictionary):
		return
	var arr: Variant = (j.data as Dictionary).get("cards", [])
	if not (arr is Array):
		return
	for item in (arr as Array):
		if item is Dictionary:
			var d := (item as Dictionary).duplicate(true)
			var title := str(d.get("title", "")).strip_edges()
			if title == "":
				continue
			_catalog_cache.append(d)
			_catalog_by_key[title.to_lower()] = d


static func get_authored_catalog() -> Array[Dictionary]:
	_ensure_loaded()
	var out: Array[Dictionary] = []
	for c in _catalog_cache:
		out.append(c.duplicate(true))
	return out


static func _lookup_authored(title: String) -> Dictionary:
	_ensure_loaded()
	var k := title.strip_edges().to_lower()
	if _catalog_by_key.has(k):
		return (_catalog_by_key[k] as Dictionary).duplicate(true)
	return {}


static func record_discovered_card(state: Dictionary, title: String, words: Array = [], realm: String = "ocean", level_num: int = 0) -> bool:
	var clean_t := title.strip_edges()
	if clean_t == "":
		return false
	if not (state.get("discovered_categories") is Array):
		state["discovered_categories"] = []
	var disc: Array = state["discovered_categories"]
	if not disc.has(clean_t):
		disc.append(clean_t)

	if not (state.get("journal") is Dictionary):
		state["journal"] = {"cards": []}
	var j_dict: Dictionary = state["journal"]
	if not (j_dict.get("cards") is Array):
		j_dict["cards"] = []
	var cards: Array = j_dict["cards"]

	var auth := _lookup_authored(clean_t)
	var clean_words: Array = []
	for w in words:
		var ws := str(w).strip_edges()
		if ws != "" and not clean_words.has(ws):
			clean_words.append(ws)
	if clean_words.is_empty() and auth.get("words") is Array:
		clean_words = (auth["words"] as Array).duplicate()

	var clue := str(auth.get("clue", ""))
	if clue == "":
		var joined := ", ".join(PackedStringArray(clean_words.slice(0, mini(3, clean_words.size()))))
		clue = "Words connected under '%s'%s." % [clean_t, (" (%s)" % joined) if joined != "" else ""]

	var key := clean_t.to_lower()
	for i in cards.size():
		if cards[i] is Dictionary:
			var existing := cards[i] as Dictionary
			if str(existing.get("title", "")).strip_edges().to_lower() == key:
				if (existing.get("words", []) as Array).is_empty() and not clean_words.is_empty():
					existing["words"] = clean_words
				if str(existing.get("clue", "")) == "":
					existing["clue"] = clue
				return false

	cards.append({
		"title": clean_t,
		"words": clean_words,
		"clue": clue,
		"realm": realm if realm != "" else str(auth.get("realm", "ocean")),
		"level_num": level_num if level_num > 0 else int(auth.get("level_num", 0)),
		"review_status": str(auth.get("review_status", "needs_jj_review")),
	})
	j_dict["cards"] = cards
	state["journal"] = j_dict
	return true


static func get_collected_cards(state: Dictionary) -> Array[Dictionary]:
	_ensure_loaded()
	var out: Array[Dictionary] = []
	var seen := {}
	var j_dict: Dictionary = state.get("journal", {}) if state.get("journal") is Dictionary else {}
	var raw_cards: Variant = j_dict.get("cards", [])
	if raw_cards is Array:
		for rc in (raw_cards as Array):
			if rc is Dictionary:
				var hydrated := get_card_detail(rc as Dictionary)
				var key := str(hydrated.get("title", "")).to_lower()
				if key != "" and not seen.has(key):
					seen[key] = true
					out.append(hydrated)
	var disc: Variant = state.get("discovered_categories", [])
	if disc is Array:
		for d_title in (disc as Array):
			var ts := str(d_title).strip_edges()
			var key2 := ts.to_lower()
			if ts != "" and not seen.has(key2):
				seen[key2] = true
				out.append(get_card_detail({"title": ts}))
	return out


static func get_card_detail(card: Dictionary) -> Dictionary:
	var title := str(card.get("title", "")).strip_edges()
	var auth := _lookup_authored(title)
	var words: Array = []
	if card.get("words") is Array and not (card["words"] as Array).is_empty():
		words = (card["words"] as Array).duplicate()
	elif auth.get("words") is Array:
		words = (auth["words"] as Array).duplicate()
	var clue := str(card.get("clue", ""))
	if clue == "":
		clue = str(auth.get("clue", ""))
	if clue == "":
		var joined := ", ".join(PackedStringArray(words.slice(0, mini(3, words.size()))))
		clue = "Discovered word connection under '%s'%s." % [title, (": %s" % joined) if joined != "" else ""]
	return {
		"title": title,
		"words": words,
		"clue": clue,
		"realm": str(card.get("realm", auth.get("realm", "ocean"))),
		"level_num": int(card.get("level_num", auth.get("level_num", 0))),
		"review_status": str(card.get("review_status", auth.get("review_status", "needs_jj_review"))),
	}


static func search_cards(cards: Array[Dictionary], query: String) -> Array[Dictionary]:
	var q := query.strip_edges().to_lower()
	if q == "":
		return cards.duplicate()
	var out: Array[Dictionary] = []
	for c in cards:
		if str(c.get("title", "")).to_lower().find(q) >= 0:
			out.append(c)
			continue
		var matched_word := false
		var w_arr: Variant = c.get("words", [])
		if w_arr is Array:
			for w in (w_arr as Array):
				if str(w).to_lower().find(q) >= 0:
					matched_word = true
					break
		if matched_word:
			out.append(c)
	return out
