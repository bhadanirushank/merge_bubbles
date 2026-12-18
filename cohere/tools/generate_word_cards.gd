extends SceneTree

## Generates res://ark/data/word_cards.json from real authored categories in Levels 1-300.

func _init() -> void:
	var seen_titles := {}
	var cards: Array[Dictionary] = []
	var total := mini(LevelRepository.count(), 300)

	for i in range(total):
		var lvl := LevelRepository.get_level(i)
		var lvl_num := i + 1
		var terr := MapCatalog.get_territory_for_level(lvl_num)
		var realm := str(terr.get("kingdom", "ocean"))
		var sets_v: Variant = lvl.get("sets", [])
		if not (sets_v is Array):
			continue
		for s_info in (sets_v as Array):
			if not (s_info is Dictionary):
				continue
			var sd := s_info as Dictionary
			var title := str(sd.get("title", "")).strip_edges()
			if title == "":
				continue
			var key := title.to_lower()
			var words_raw: Variant = sd.get("words", [])
			var words: Array[String] = []
			if words_raw is Array or words_raw is PackedStringArray:
				for w in words_raw:
					var ws := str(w).strip_edges()
					if ws != "" and not words.has(ws):
						words.append(ws)
			if seen_titles.has(key):
				# Merge any additional subcategory words cleanly
				var existing_idx := int(seen_titles[key])
				var ex_words: Array = cards[existing_idx]["words"]
				for w in words:
					if not ex_words.has(w):
						ex_words.append(w)
				continue
			seen_titles[key] = cards.size()
			var preview_words := words.slice(0, mini(3, words.size()))
			var joined := ", ".join(PackedStringArray(preview_words))
			var clue := "Words connected under '%s' (e.g., %s), discovered in %s Kingdom." % [title, joined, realm.capitalize()]
			cards.append({
				"id": "card_%04d" % (cards.size() + 1),
				"title": title,
				"words": words,
				"clue": clue,
				"realm": realm,
				"level_num": lvl_num,
				"territory": str(terr.get("name", "")),
				"review_status": "needs_jj_review",
			})

	var payload := {
		"version": 1,
		"source_levels": "1-%d" % total,
		"review_note": "Auto-extracted from authored Levels 1-300; clue lines marked needs_jj_review.",
		"cards": cards,
	}
	var json_str := JSON.stringify(payload, "  ")
	var f := FileAccess.open("res://ark/data/word_cards.json", FileAccess.WRITE)
	if f != null:
		f.store_string(json_str + "\n")
		f.flush()
		print("WORD_CARDS_GENERATED count=%d levels=1..%d" % [cards.size(), total])
	else:
		push_error("Failed writing res://ark/data/word_cards.json")
	quit(0)
