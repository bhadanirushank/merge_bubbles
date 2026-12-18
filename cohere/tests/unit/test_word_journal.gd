extends RefCounted

const JournalScript := preload("res://ark/systems/journal/word_journal_service.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var catalog: Array[Dictionary] = JournalScript.get_authored_catalog()
	if catalog.size() >= 100:
		p += 1
	else:
		f += 1
		errs.append("Expected authored word_cards.json for Levels 1-300 (>=100 cards), got %d" % catalog.size())

	# Check needs_jj_review tag & non-empty fields on authored entries
	var schema_ok := not catalog.is_empty()
	for i in mini(catalog.size(), 15):
		var c: Dictionary = catalog[i]
		if str(c.get("title", "")) == "" or not (c.get("words") is Array) or str(c.get("clue", "")) == "" or str(c.get("review_status", "")) != "needs_jj_review":
			schema_ok = false
			break
	if schema_ok:
		p += 1
	else:
		f += 1
		errs.append("Word card catalog entries must contain title, words, clue, and review_status='needs_jj_review'")

	# Recording discovered categories persists deduplicated Word Cards
	var st := SaveService.default_data(1700000000)
	JournalScript.record_discovered_card(st, "Ocean Friends", ["Coral", "Kelp", "Reef"], "ocean", 1)
	JournalScript.record_discovered_card(st, "Ocean Friends", ["Coral", "Kelp", "Reef"], "ocean", 1)
	JournalScript.record_discovered_card(st, "Volcano Spark", ["Magma", "Ash", "Ember"], "fire", 12)
	var cards: Array[Dictionary] = JournalScript.get_collected_cards(st)
	if cards.size() == 2:
		p += 1
	else:
		f += 1
		errs.append("Expected 2 deduplicated collected Word Cards, got %d" % cards.size())

	# Search matches by category title AND by member word
	var res_title := JournalScript.search_cards(cards, "ocean")
	var res_word := JournalScript.search_cards(cards, "magma")
	var res_none := JournalScript.search_cards(cards, "zzzznope")
	if res_title.size() == 1 and str(res_title[0]["title"]) == "Ocean Friends" and res_word.size() == 1 and str(res_word[0]["title"]) == "Volcano Spark" and res_none.is_empty():
		p += 1
	else:
		f += 1
		errs.append("Word Card search must filter cleanly by title and member word")

	# Card detail lookup returns words & clue
	var detail := JournalScript.get_card_detail(cards[0])
	if str(detail.get("title", "")) != "" and not (detail.get("words", []) as Array).is_empty() and str(detail.get("clue", "")) != "":
		p += 1
	else:
		f += 1
		errs.append("Card detail should include title, words, and clue")

	return {"passed": p, "failed": f, "errors": errs}
