extends SceneTree

## Comprehensive automated unit, physics, audio & live UI integration tests
## for the 3D Magic Hammer Booster across all 4 Kingdoms and special mechanics.

const SAVE_PATH := "user://test_magic_hammer_save.json"

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("HAMMER_FAIL: %s" % msg)


func _wait_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	await _wait_frames(2)


func _initialize() -> void:
	call_deferred("_run")


func _build_sample_board(with_chain: bool = false, with_rescue: bool = false, with_capsule: bool = false) -> Dictionary:
	var sets := [
		{"id": "s_fruits", "title": "Fruits", "words": ["Apple", "Mango", "Banana", "Orange"]},
		{"id": "s_animals", "title": "Animals", "words": ["Dog", "Cat", "Lion", "Tiger"]},
	]
	var mods := {}
	if with_chain:
		mods["Dog"] = {"kind": "chain_lock", "chain_lock_count": 1}
	var raw := {
		"id": 999,
		"moves": 20,
		"goal": 2,
		"sets": sets,
		"modifiers": mods,
	}
	if with_rescue:
		raw["rescue"] = {"enabled": true, "targets": [{"id": "rescue_1", "required_categories": 1, "mascot_id": "mascot_ocean_octopus"}]}
	if with_capsule:
		sets.append({"id": "s_colors", "title": "Colors", "words": ["Red", "Blue", "Green", "Yellow"]})
		raw["goal"] = 3
		raw["capsules"] = [{"id": "cap_1", "required_categories": 1, "words": ["Red", "Blue"]}]
	return MergeRuleEngine.new_board(raw)


func _find_bid(board: Dictionary, word_txt: String) -> int:
	for b in board.get("bubbles", []):
		for w in (b as Dictionary).get("words", []):
			if str(w) == word_txt:
				return int((b as Dictionary)["id"])
	return -1


func _run() -> void:
	# 1. Verify extracted assets & synthesized WAV streams
	var asset_paths := [
		"res://assets/textures/hammer/hammer_hero.png",
		"res://assets/textures/ui_hud/ui_booster_hammer.png",
		"res://assets/audio/hammer/hammer_whoosh.wav",
		"res://assets/audio/hammer/hammer_impact_magic.wav",
		"res://assets/audio/hammer/hammer_ocean_splash.wav",
	]
	for idx_f in 8:
		asset_paths.append("res://assets/textures/hammer/frames/hammer_frame_%d.png" % idx_f)
	for ap in asset_paths:
		_check(ResourceLoader.exists(ap) and load(ap) != null, "Hammer asset loads cleanly: %s" % ap)

	# 2. Pure rule engine checks: credits, max 1/cat, 0 move cost, remaining 3 merge completion
	var b := _build_sample_board(true, false, false)
	var apple_id := _find_bid(b, "Apple")
	var mango_id := _find_bid(b, "Mango")
	var banana_id := _find_bid(b, "Banana")
	var orange_id := _find_bid(b, "Orange")
	var dog_id := _find_bid(b, "Dog")

	_check(apple_id > 0 and dog_id > 0, "Sample board initialized word IDs cleanly")
	_check(MergeRuleEngine.is_hammer_eligible_bubble(b, b["bubbles"][MergeRuleEngine._index_of(b, apple_id)]), "Single-word Apple is Hammer eligible")
	_check(not MergeRuleEngine.is_hammer_eligible_bubble(b, b["bubbles"][MergeRuleEngine._index_of(b, dog_id)]), "Chain-locked Dog is NOT Hammer eligible")

	var moves_before := int(b["moves"])
	var h_res := MergeRuleEngine.apply_booster_hammer(b, apple_id)
	var b1: Dictionary = h_res["board"]
	_check(str((h_res["events"][0] as Dictionary).get("type", "")) == "booster_hammer", "Hammer emits booster_hammer event")
	_check(_find_bid(b1, "Apple") < 0, "Apple destroyed from board")
	_check(int(b1["moves"]) == moves_before and int(b1["moves_used"]) == 0, "Hammer deducts zero gameplay moves")
	_check(int(b1["cleared"]) == 0, "Hammer does not immediately complete category")
	_check(MergeRuleEngine.get_hammer_credited_words(b1, "s_fruits") == PackedStringArray(["Apple"]), "Apple credited toward Fruits set")

	# Second Hammer on same category rejected
	var h_res2 := MergeRuleEngine.apply_booster_hammer(b1, mango_id)
	_check(str((h_res2["events"][0] as Dictionary).get("type", "")) == "booster_failed", "Second Hammer on same category rejected")

	# Partially merged stack rejected & 3-stack + 1-word leftover guarded
	var m_res1 := MergeRuleEngine.merge(b1, mango_id, banana_id)
	var b2: Dictionary = m_res1["board"]
	var m_idx := MergeRuleEngine._index_of(b2, mango_id)
	_check(not MergeRuleEngine.is_hammer_eligible_bubble(b2, b2["bubbles"][m_idx]), "Partially merged stack is NOT Hammer eligible")

	# Complete category by merging remaining 3rd word (Orange) into Mango+Banana stack
	var m_res2 := MergeRuleEngine.merge(b2, mango_id, orange_id)
	var b3: Dictionary = m_res2["board"]
	var saw_cat_comp := false
	for ev in m_res2["events"]:
		if str((ev as Dictionary).get("type", "")) == "category_completed":
			saw_cat_comp = true
	_check(saw_cat_comp, "Merging remaining 3 words after Hammer credit triggers category_completed")
	var pop_r := MergeRuleEngine.resolve_category_pop(b3, mango_id)
	b3 = pop_r["board"]
	_check(int(b3["cleared"]) == 1, "Fruits category cleared cleanly after merging 3 remaining words")
	_check(_find_bid(b3, "Dog") > 0 and int((b3["bubbles"][MergeRuleEngine._index_of(b3, dog_id)] as Dictionary).get("chain_lock_count", 0)) == 0, "Category completion unlocks Chain Lock on Dog cleanly")

	# JSON Save/Restore snapshot persistence check
	var snap_json := JSON.stringify(MergeRuleEngine.serialize_board(b1))
	var parsed_snap: Dictionary = JSON.parse_string(snap_json)
	var b_restored := MergeRuleEngine.deserialize_board(parsed_snap)
	_check(MergeRuleEngine.is_hammer_used_on_set(b_restored, "s_fruits"), "JSON snapshot preserves hammer credit")
	var mr1: Dictionary = MergeRuleEngine.merge(b_restored, _find_bid(b_restored, "Mango"), _find_bid(b_restored, "Banana"))["board"]
	var mr2_res := MergeRuleEngine.merge(mr1, _find_bid(mr1, "Mango"), _find_bid(mr1, "Orange"))
	_check(mr2_res["events"].any(func(ev): return str((ev as Dictionary).get("type", "")) == "category_completed"), "Restored board completes category after 3 merges")

	# Prevent 3-word stack + 1 single word leftover via Hammer
	var b_no_orphan := _build_sample_board(false, false, false)
	var aid := _find_bid(b_no_orphan, "Apple")
	b_no_orphan = MergeRuleEngine.merge(b_no_orphan, aid, _find_bid(b_no_orphan, "Mango"))["board"]
	b_no_orphan = MergeRuleEngine.merge(b_no_orphan, aid, _find_bid(b_no_orphan, "Banana"))["board"]
	var oid_left := _find_bid(b_no_orphan, "Orange")
	_check(not MergeRuleEngine.is_hammer_eligible_bubble(b_no_orphan, b_no_orphan["bubbles"][MergeRuleEngine._index_of(b_no_orphan, oid_left)]), "Single word alongside 3-word stack is blocked from creating orphaned 3-word stack")

	# Special mechanics compatibility: Hammer does NOT tick capsule or rescue directly
	var b_spec := _build_sample_board(false, true, true)
	var hs: Dictionary = MergeRuleEngine.apply_booster_hammer(b_spec, _find_bid(b_spec, "Apple"))["board"]
	_check(int((MergeRuleEngine.get_capsule_data(hs, "cap_1")).get("remaining", 0)) == 1, "Hammering a word does not prematurely open Mystery Capsule")
	_check(int(MergeRuleEngine.get_rescue_summary(hs).get("min_remaining", 0)) == 1, "Hammering a word does not prematurely free Rescue animal")
	# Link booster compatibility with hammered set
	var link_r := MergeRuleEngine.apply_booster_link(hs)
	_check(link_r["events"].any(func(ev): return str((ev as Dictionary).get("type", "")) == "category_completed"), "Link booster completes 3-word set after Hammer credit")

	# 3. Live Main Scene Integration: UI Toolbar, Cancel, Highlighting, All 4 Kingdoms Strikes & Physics
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	var all_themes := []
	for t in ThemeCatalog.all_themes():
		all_themes.append(str(t["id"]))
	st["unlocked_themes"] = all_themes
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	st["boosters"] = {"link": 3, "lightbulb": 3, "compass": 3, "hammer": 6}
	st["coins"] = 2500
	st["current_level_index"] = 8
	gm.set("state", st)
	gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var hud := main.get_node("UILayer/GameHUD") as GameHUD
	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	var modals := main.get_node("UILayer/Modals") as Modals

	var ham_btn := hud.find_child("Booster_hammer", true, false) as Button
	_check(ham_btn != null and ham_btn.visible, "HUD toolbar renders Booster_hammer button")

	# Shop lists Hammer item
	modals.show_shop_modal()
	await _wait_frames(4)
	var found_shop_hammer := false
	for ch in modals.find_children("*", "Label", true, false):
		if "Magic Hammer" in (ch as Label).text:
			found_shop_hammer = true
			break
	_check(found_shop_hammer, "Cosmic Supply shop displays Magic Hammer x1")
	modals.close_all()
	await _wait_frames(2)

	# Test cancellation preserves charge and coins on L9 (Mystery Capsule level)
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("start_level", 8)
	modals.close_all()
	await _wait_seconds(0.95)
	var start_charges := int(gm.call("get_booster_charges", "hammer"))
	var start_coins := int(gm.call("get_coins"))

	main.call("_on_booster_pressed", "hammer")
	await _wait_frames(3)
	_check(bc.is_hammer_targeting(), "Pressing Booster_hammer activates hammer targeting mode")
	var banner := hud.find_child("HammerTargetingBanner", true, false) as Control
	var p_lbl := hud.find_child("HammerPromptLabel", true, false) as Label
	_check(banner != null and banner.visible and p_lbl != null and "Tap a word" in p_lbl.text, "Prompt 'Tap a word to destroy it.' visible")

	# Eligible bubble shows outline ring
	var elig_ids := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
	_check(not elig_ids.is_empty(), "L9 has eligible hammer word targets")
	var first_elig := bc.get_bubble_entity(int(elig_ids[0]))
	var outline := first_elig.find_child("HammerTargetOutline", true, false) as CanvasItem
	_check(outline != null and outline.visible, "Eligible bubble displays golden HammerTargetOutline")

	# Tapping Mystery Capsule during targeting must reject cleanly without losing charge
	var caps := bc.get_capsule_entities()
	if not caps.is_empty():
		var c_pos := bc.get_viewport().get_canvas_transform() * (caps[0].global_position)
		bc._begin_pointer(caps[0].global_position, -1)
		await _wait_frames(2)
		_check(bc.is_hammer_targeting(), "Tapping Mystery Capsule stays in targeting mode safely")
		_check(int(gm.call("get_booster_charges", "hammer")) == start_charges, "Rejected capsule tap consumes zero hammer charges")

	# Cancel via Cancel button
	var cancel_btn := hud.find_child("HammerCancelButton", true, false) as Button
	_check(cancel_btn != null, "HammerCancelButton exists inside targeting banner")
	if cancel_btn != null:
		cancel_btn.emit_signal("pressed")
	await _wait_frames(3)
	_check(not bc.is_hammer_targeting(), "Cancel button exits targeting cleanly")
	_check(not banner.visible, "Targeting banner hides after cancel")
	_check(not outline.visible, "Golden target outline clears after cancel")
	_check(int(gm.call("get_booster_charges", "hammer")) == start_charges and int(gm.call("get_coins")) == start_coins, "Cancel consumes 0 charges and 0 coins")

	# Execute full live Hammer strike across all 4 Kingdoms!
	var kingdom_themes := [
		["ocean_coral_lagoon", 6],
		["fire_ember_valley", 7],
		["ice_frost_valley", 10],
		["heaven_cloud_garden", 12],
	]
	for ks in kingdom_themes:
		var tid := str(ks[0])
		var l_idx := int(ks[1])
		gm.call("select_theme", tid)
		main.call("start_level", l_idx)
		modals.close_all()
		await _wait_seconds(1.05)

		var k_elig := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
		_check(not k_elig.is_empty(), "%s L%d has eligible single-word target" % [tid, l_idx + 1])
		# Pick an edge or interior eligible bubble dynamically
		var tid_pick := int(k_elig[k_elig.size() / 2])
		var tent := bc.get_bubble_entity(tid_pick)
		var word_destroyed := str(tent.words[0])
		var set_destroyed := tent.set_id
		var m_pre := int(bc.board["moves"])
		var ch_pre := int(gm.call("get_booster_charges", "hammer"))

		main.call("_on_booster_pressed", "hammer")
		await _wait_frames(3)
		_check(bc.is_hammer_targeting(), "%s enters hammer targeting" % tid)
		# Simulate tapping the bubble directly via _begin_pointer
		bc._begin_pointer(tent.position, -1)
		await _wait_frames(3)
		_check(not bc.is_hammer_targeting(), "%s exits targeting upon confirmation" % tid)
		_check(int(gm.call("get_booster_charges", "hammer")) == ch_pre - 1, "%s consumes strictly 1 Hammer charge on confirm" % tid)

		# Wait ~1.0s for full swing, impact, shatter, wake & settle
		await _wait_seconds(1.05)
		_check(bc.get_bubble_entity(tid_pick) == null, "%s destroyed target entity removed cleanly" % tid)
		_check(int(bc.board["moves"]) == m_pre, "%s hammer strike costs 0 gameplay moves" % tid)
		_check(MergeRuleEngine.get_hammer_credited_words(bc.board, set_destroyed) == PackedStringArray([word_destroyed]), "%s credited '%s' to category" % [tid, word_destroyed])
		_check(not bc.has_active_animations(), "%s hammer strike VFX completed within ~1s" % tid)

		# Now merge the remaining 3 words of that category in Fire & verify pop!
		if tid == "fire_ember_valley":
			var rem_ids := []
			for bd in bc.board.get("bubbles", []):
				if str((bd as Dictionary).get("set_id", "")) == set_destroyed:
					rem_ids.append(int((bd as Dictionary)["id"]))
			_check(rem_ids.size() == 3, "Fire category has exactly 3 remaining words after Hammer")
			if rem_ids.size() == 3:
				bc._attempt_merge(int(rem_ids[0]), int(rem_ids[1]))
				await _wait_seconds(0.30)
				bc._attempt_merge(int(rem_ids[0]), int(rem_ids[2]))
				await _wait_seconds(2.15)
				_check(int(bc.board["cleared"]) >= 1, "Fire category cleared after merging remaining 3 words post-Hammer")

		var settle_waited := 0.0
		while not bc.is_board_settled() and settle_waited < 2.6:
			await _wait_seconds(0.15)
			settle_waited += 0.15
		_check(bc.is_board_settled(), "%s board settles stably after Hammer removal" % tid)

	main.queue_free()
	await _wait_frames(4)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("MAGIC_HAMMER_TESTS passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
