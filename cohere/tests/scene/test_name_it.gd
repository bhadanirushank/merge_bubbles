extends RefCounted

const HUD_SCENE := "res://ark/ui/screens/gameplay/ark_gameplay_hud.tscn"
const NameItScript := preload("res://ark/systems/name_it/name_it_system.gd")
const SAVE_PATH := "user://test_name_it_save.json"


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var gm := tree.root.get_node_or_null("/root/GameManager")
	var sm := tree.root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	if gm != null:
		var st := SaveService.default_data(100000)
		st["settings"]["name_it_enabled"] = true
		gm.set("state", st)
		gm.call("emit_all")

	# Levels 1..5 never show Name-It
	if not NameItScript.is_eligible(1, gm) and not NameItScript.is_eligible(5, gm) and NameItScript.is_eligible(6, gm):
		p += 1
	else:
		f += 1
		errs.append("Name-It must be off in levels 1..5 and on in level 6+")

	# Build 3 unique choices with real title + 2 same-realm decoys
	var choices := NameItScript.build_choices("Citrus", "fire", 77)
	var uniq := {}
	for c in choices:
		uniq[str(c).to_lower()] = true
	if choices.size() == 3 and uniq.size() == 3 and choices.has("Citrus"):
		p += 1
	else:
		f += 1
		errs.append("build_choices should return 3 unique options containing real title, got %s" % str(choices))

	# Scene integration with ArkGameplayHUD + LevelSession
	var host := Control.new()
	host.size = Vector2(390, 844)
	tree.root.add_child(host)

	var packed := load(HUD_SCENE) as PackedScene
	var hud := packed.instantiate() as ArkGameplayHUD
	host.add_child(hud)
	hud.set_viewport_size_override(Vector2(390, 844))
	await tree.process_frame

	var ls := LevelSession.new()
	ls.bind(null, gm)
	ls.start_session(14) # Level 15 (fire)
	ls.state_updated.connect(hud.apply_session_snapshot)
	hud.name_it_choice_pressed.connect(ls.submit_name_it_choice)

	# Trigger category completion on L15
	ls.on_external_category_completed("Volcanoes")
	await tree.process_frame

	var row := hud.find_child("NameItRow", true, false) as Control
	var chip0 := hud.find_child("NameItChoice_0", true, false) as BaseButton
	var chip1 := hud.find_child("NameItChoice_1", true, false) as BaseButton
	var chip2 := hud.find_child("NameItChoice_2", true, false) as BaseButton
	if row != null and row.visible and row.mouse_filter == Control.MOUSE_FILTER_IGNORE and chip0 != null and chip1 != null and chip2 != null:
		p += 1
	else:
		f += 1
		errs.append("NameItRow should be visible and non-blocking (MOUSE_FILTER_IGNORE) with 3 chips")

	# Tapping the real title grants +15 hit and hides row
	var real_btn: BaseButton = null
	for ch in [chip0, chip1, chip2]:
		if ch != null and ch.text == "Volcanoes":
			real_btn = ch
			break
	if real_btn != null:
		real_btn.pressed.emit()
		await tree.process_frame
		if ls.name_it_hits == 1 and not row.visible:
			p += 1
		else:
			f += 1
			errs.append("Tapping real Name-It chip should increment name_it_hits (got %d) and hide row" % ls.name_it_hits)
	else:
		f += 1
		errs.append("Real category title 'Volcanoes' missing from Name-It chips")

	var econ := EconomyService.level_reward(3, "easy", 0, 0, ls.name_it_hits, {})
	if int(econ["name_it"]) == 15:
		p += 1
	else:
		f += 1
		errs.append("EconomyService should grant +15 coins for 1 Name-It hit, got %s" % str(econ))

	ls.unbind()
	host.queue_free()
	await tree.process_frame
	for sp in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(sp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(sp))

	return {"passed": p, "failed": f, "errors": errs}
