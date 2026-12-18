extends RefCounted

const SpecialScript := preload("res://ark/systems/special_bubbles/special_bubble_system.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# Realm mapping verification
	var expected_map := {
		"ocean": "pearl_pulse",
		"fire": "ember_burst",
		"ice": "frost_hold",
		"heaven": "sky_breeze",
	}
	for realm in expected_map.keys():
		if SpecialScript.kind_for_realm(realm) == expected_map[realm]:
			p += 1
		else:
			f += 1
			errs.append("Expected special bubble for %s to be %s" % [realm, expected_map[realm]])

	# 1 category complete -> no spawn yet
	var sys := SpecialScript.new("fire")
	var s1 := sys.on_category_completed()
	if s1 == "" and sys.held_kind == "" and sys.consecutive_categories == 1:
		p += 1
	else:
		f += 1
		errs.append("1 category complete should not spawn yet, got '%s'" % s1)

	# 2nd category complete without rejection -> spawns realm-correct Special Bubble
	var s2 := sys.on_category_completed()
	if s2 == "ember_burst" and sys.held_kind == "ember_burst":
		p += 1
	else:
		f += 1
		errs.append("2 consecutive categories in fire should spawn ember_burst, got '%s'" % s2)

	# Max 1 held: 2 more consecutive categories do NOT replace or stack while held
	var s3 := sys.on_category_completed()
	var s4 := sys.on_category_completed()
	if s3 == "" and s4 == "" and sys.held_kind == "ember_burst":
		p += 1
	else:
		f += 1
		errs.append("Max 1 held should prevent extra spawns while held")

	# Consume clears held, allowing another 2 consecutive completions to spawn
	var consumed := sys.consume_held()
	if consumed == "ember_burst" and sys.held_kind == "":
		p += 1
	else:
		f += 1
		errs.append("consume_held should return ember_burst and clear held_kind")

	# Rejection resets consecutive category streak
	sys.on_category_completed() # count -> 1
	sys.on_merge_rejected()     # reset -> 0
	var after_rej := sys.on_category_completed() # count -> 1 (not 2!)
	if after_rej == "" and sys.held_kind == "" and sys.consecutive_categories == 1:
		p += 1
	else:
		f += 1
		errs.append("Rejected merge must reset consecutive category count")

	# Completing one more reaches 2 -> spawns again
	var respawn := sys.on_category_completed()
	if respawn == "ember_burst" and sys.held_kind == "ember_burst":
		p += 1
	else:
		f += 1
		errs.append("Completing 2 clean categories after consume should spawn again")

	return {"passed": p, "failed": f, "errors": errs}
