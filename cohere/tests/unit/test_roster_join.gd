extends RefCounted

const ROSTER_SCRIPT_PATH := "res://ark/systems/roster/roster_service.gd"


func _first_fail(msg: String) -> Dictionary:
	return {"passed": 0, "failed": 1, "errors": [msg]}


func run_suite(_tree: SceneTree) -> Dictionary:
	if not ResourceLoader.exists(ROSTER_SCRIPT_PATH):
		return _first_fail("Missing %s" % ROSTER_SCRIPT_PATH)
	var RosterScript := load(ROSTER_SCRIPT_PATH) as GDScript
	if RosterScript == null:
		return _first_fail("Failed to load %s" % ROSTER_SCRIPT_PATH)

	var p := 0
	var f := 0
	var errs: Array[String] = []

	var friends: Array[Dictionary] = RosterScript.call("get_all_friends")
	var territories := MapCatalog.get_chronological_territories()
	if friends.size() == 30 and territories.size() == 30:
		p += 1
	else:
		f += 1
		errs.append("Expected 30 friends matching 30 territories, got %d / %d" % [friends.size(), territories.size()])

	# Verify every territory mascot maps 1:1 to a valid friend with a valid MascotCatalog entry
	var all_matched := friends.size() == 30
	var mid_set := {}
	for t in territories:
		var mid := str(t.get("mascot_id", ""))
		var f_meta: Dictionary = RosterScript.call("get_friend", mid)
		var m_meta := MascotCatalog.get_mascot(mid)
		if f_meta.is_empty() or str(m_meta.get("id", "")) != mid or mid_set.has(mid):
			all_matched = false
			break
		mid_set[mid] = true
	if all_matched and mid_set.size() == 30:
		p += 1
	else:
		f += 1
		errs.append("Every territory mascot must appear once in friends.json and MascotCatalog")

	var st := SaveService.default_data(1700000000)

	# Completing Level 1 (first level of Coral Lagoon) welcomes Pip once
	var join1: Dictionary = RosterScript.call("try_welcome_territory_friend", st, 1)
	var roster_arr: Array = st.get("roster", [])
	if bool(join1.get("joined", false)) and str(join1.get("mascot_id", "")) == "mascot_ocean_octopus" and roster_arr.has("mascot_ocean_octopus") and roster_arr.size() == 1:
		p += 1
	else:
		f += 1
		errs.append("Completing level 1 should welcome Pip to roster, got %s" % str(join1))

	# Replaying Level 1 does NOT duplicate join moment or roster entry
	var join_dup: Dictionary = RosterScript.call("try_welcome_territory_friend", st, 1)
	if not bool(join_dup.get("joined", false)) and (st.get("roster", []) as Array).size() == 1:
		p += 1
	else:
		f += 1
		errs.append("Replaying territory start level must not duplicate roster join")

	# Completing a mid-territory level (Level 5) does not add a friend
	var join_mid: Dictionary = RosterScript.call("try_welcome_territory_friend", st, 5)
	if not bool(join_mid.get("joined", false)) and (st.get("roster", []) as Array).size() == 1:
		p += 1
	else:
		f += 1
		errs.append("Mid-territory level completion should not trigger friend join")

	# Completing the first level of Territory #2 welcomes Baby Sea Turtle once
	var t2 := territories[1]
	var t2_start := int(t2.get("start_level", 11))
	var t2_mid := str(t2.get("mascot_id", ""))
	var join2: Dictionary = RosterScript.call("try_welcome_territory_friend", st, t2_start)
	var fj: Array = (st.get("rescue_log", {}) as Dictionary).get("friends_joined", [])
	if bool(join2.get("joined", false)) and str(join2.get("mascot_id", "")) == t2_mid and fj.has(t2_mid) and (st["roster"] as Array).size() == 2:
		p += 1
	else:
		f += 1
		errs.append("Territory 2 first level (%d) should welcome %s once, got %s" % [t2_start, t2_mid, str(join2)])

	return {"passed": p, "failed": f, "errors": errs}
