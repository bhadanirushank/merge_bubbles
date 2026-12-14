extends SceneTree

## Visual QA Capture & Gameplay Movie Demo for Category Chain Lock (Section 17):
## Modes:
##   Default: captures 4-kingdom screenshots (Ocean/Fire-MoltenStone/Ice/Heaven),
##            counters 1/2/3 contact sheet, L21 tutorial, lock-shake feedback.
##   --movie-demo: records clean Lock 2 -> Lock 1 -> Unlocked -> Merge sequence
##                 at 30 FPS under reports/category_chain_lock/.

const SAVE_PATH := "user://qa_chain_lock_save.json"


func _initialize() -> void:
	call_deferred("_run")


func _wait_rendered(frames: int = 10) -> void:
	var secs := maxf(float(frames) / 60.0, 0.04)
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _wait_movie_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(abs_path: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and abs_path != "":
		img.save_png(abs_path)
	return img


func _merge_category_on_board(bc: BoardController, set_id: String, step_wait: int = 8) -> void:
	for _k in 3:
		var pair: Array[int] = []
		for b in bc.board.get("bubbles", []):
			if str((b as Dictionary)["set_id"]) == set_id:
				var bid := int(b["id"])
				var e := bc.get_bubble_entity(bid)
				if e != null and e.is_interactable():
					pair.append(bid)
					if pair.size() == 2:
						break
		if pair.size() < 2:
			break
		var sa := bc.get_bubble_entity(pair[0])
		var sb := bc.get_bubble_entity(pair[1])
		bc.call("_begin_pointer", bc.to_global(sa.position), 0)
		for st in 8:
			var cur_pos := sa.position.lerp(sb.position, float(st + 1) / 8.0)
			bc.call("_move_pointer", bc.to_global(cur_pos), 0)
			await _wait_movie_frames(1)
		bc.call("_end_pointer", bc.to_global(sb.position), 0)
		await _wait_movie_frames(step_wait)


func _run() -> void:
	root.size = Vector2i(540, 960)
	var win := root.get_window()
	if win != null:
		win.size = Vector2i(540, 960)
		win.content_scale_size = Vector2i(540, 960)

	var rep_dir := ProjectSettings.globalize_path("res://../reports/category_chain_lock")
	var screens_dir := rep_dir.path_join("screens")
	DirAccess.make_dir_recursive_absolute(rep_dir)
	DirAccess.make_dir_recursive_absolute(screens_dir)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var d: Dictionary = save_cls.call("default_data", int(Time.get_unix_time_from_system()))
		var all_t: Array = []
		for t in ThemeCatalog.all_themes():
			all_t.append(str(t["id"]))
		d["unlocked_themes"] = all_t
		d["seen_theme_unlocks"] = all_t
		gm.set("state", d)

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_rendered(12)

	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController
	var modals: Modals = main.get_node("UILayer/Modals") as Modals
	var args := OS.get_cmdline_user_args()
	var is_movie := args.has("--movie-demo")

	if is_movie:
		# Movie Maker 30 FPS demo: Level 500 (or custom showcase board with Lock 2 & Lock 1 + 4-cat clear)
		# Use Level 500 or Level 60? Let's load Level 500 or Level 100! Wait: let's inspect Level 60 or Level 252!
		# Wait: load a guaranteed Lock-2 level (Level 60 has Lock 2 + Lock 1 + unlocked sets cleanly on Wave 0!)
		# Or use Level 252 (has Lock 2 / Lock 1 on Wave 0): let's pick first level >= 52 with Lock 2!
		var demo_idx := 51
		for idx in range(50, 260):
			var raw := LevelRepository.get_level(idx)
			var mods: Dictionary = raw.get("modifiers", {})
			var has_l2 := false
			for mk in mods.keys():
				if int((mods[mk] as Dictionary).get("chain_lock_count", 0)) == 2:
					has_l2 = true
					break
			if has_l2:
				demo_idx = idx
				break

		main.call("start_level", demo_idx)
		modals.close_all()
		await _wait_movie_frames(65) # Let initial wave fall, bounce, and settle smoothly (2.1s)

		# Find 2 unlocked sets on Wave 0 + the Lock 2 set
		var unlocked_sids: Array[String] = []
		var lock2_sid := ""
		var lock2_word := ""
		for sid_v in bc.board["sets"].keys():
			var sid := str(sid_v)
			if int(bc.board["sets"][sid]["wave"]) != 0:
				continue
			var has_lock := false
			for b in bc.board["bubbles"]:
				var bd: Dictionary = b
				if str(bd["set_id"]) == sid and int(bd.get("chain_lock_count", 0)) > 0:
					has_lock = true
					if int(bd["chain_lock_count"]) == 2:
						lock2_sid = sid
						lock2_word = str(bd["words"][0])
			if not has_lock:
				unlocked_sids.append(sid)

		# 1. Brief lock-shake preview if lock2 exists (dragging chained bubble slightly onto unlocked & release free -> then reject!)
		if lock2_sid != "":
			var locked_e: BubbleEntity = null
			var partner_e: BubbleEntity = null
			for id in bc._entities.keys():
				var e: BubbleEntity = bc._entities[id]
				if e.words.has(lock2_word):
					locked_e = e
				elif e.set_id == lock2_sid and e.is_interactable():
					partner_e = e
			if locked_e != null and partner_e != null:
				# Free drag in air + collide settle
				bc.call("_begin_pointer", bc.to_global(locked_e.position), 0)
				for st in 10:
					bc.call("_move_pointer", bc.to_global(locked_e.position.lerp(bc.play_bounds.get_center() + Vector2(0, -80), float(st + 1) / 10.0)), 0)
					await _wait_movie_frames(1)
				bc.call("_end_pointer", bc.to_global(bc.play_bounds.get_center() + Vector2(0, -80)), 0)
				await _wait_movie_frames(28)
				# Merge attempt onto partner -> shake + padlock glow + toast + return!
				bc.call("_begin_pointer", bc.to_global(locked_e.position), 0)
				for st2 in 10:
					bc.call("_move_pointer", bc.to_global(locked_e.position.lerp(partner_e.position, float(st2 + 1) / 10.0)), 0)
					await _wait_movie_frames(1)
				bc.call("_end_pointer", bc.to_global(partner_e.position), 0)
				await _wait_movie_frames(26)

		# 2. Pop 1st unlocked category -> Lock 2 becomes Lock 1!
		if unlocked_sids.size() >= 1:
			await _merge_category_on_board(bc, unlocked_sids[0], 6)
			await _wait_movie_frames(52)

		# 3. Pop 2nd unlocked category -> Lock 1 becomes Unlocked (0 -> chain break)!
		if unlocked_sids.size() >= 2:
			await _merge_category_on_board(bc, unlocked_sids[1], 6)
			await _wait_movie_frames(58)

		# 4. Now merge the previously Lock-2 category cleanly!
		if lock2_sid != "":
			await _merge_category_on_board(bc, lock2_sid, 6)
			await _wait_movie_frames(48)

		main.queue_free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		print("QA_CHAIN_MOVIE_OK")
		quit(0)
		return

	# Static Contact Sheet & 4-Kingdom Visual Captures
	var shots: Array[Image] = []

	# 1. Level 21 First Lock Tutorial (Ocean Kingdom silver/pearl chain)
	main.call("start_level", 20)
	modals.close_all()
	for _s in 160:
		if bc.is_board_settled():
			break
		await physics_frame
	await _wait_rendered(14)
	shots.append(await _snap(screens_dir.path_join("01_l21_tutorial_ocean.png")))

	# 2. Advanced multi-lock level where Wave 0 itself displays Lock 2 and Lock 3 together across all 4 Kingdoms
	var lvl_with_3 := 251
	for idx in range(250, 1200):
		var raw := LevelRepository.get_level(idx)
		var mods: Dictionary = raw.get("modifiers", {})
		var w0_words := {}
		var waves_arr: Array = raw.get("waves", [])
		if not waves_arr.is_empty():
			for w0w in (waves_arr[0] as Dictionary).get("words", []):
				w0_words[str(w0w)] = true
		var c2 := 0
		var c3 := 0
		for mk in mods.keys():
			if not w0_words.has(str(mk)):
				continue
			var cl := int((mods[mk] as Dictionary).get("chain_lock_count", 0))
			if cl == 2: c2 += 1
			elif cl == 3: c3 += 1
		if c2 >= 1 and c3 >= 1:
			lvl_with_3 = idx
			break

	main.call("start_level", lvl_with_3)
	modals.close_all()
	for _s in 180:
		if bc.is_board_settled():
			break
		await physics_frame

	for kp in [
		["ocean_coral_lagoon", "02_counters_ocean.png"],
		["fire_ember_valley", "03_counters_fire_molten_stone.png"],
		["ice_frost_valley", "04_counters_ice.png"],
		["heaven_cloud_garden", "05_counters_heaven.png"],
	]:
		if gm != null:
			gm.call("select_theme", str(kp[0]))
		await _wait_rendered(12)
		shots.append(await _snap(screens_dir.path_join(str(kp[1]))))

	# 6. Rejection Shake & Contextual Message Snapshot (Ocean or Fire)
	if gm != null:
		gm.call("select_theme", "ocean_coral_lagoon")
	await _wait_rendered(6)
	for id in bc._entities.keys():
		var e: BubbleEntity = bc._entities[id]
		if e.chain_lock_count >= 2:
			e.play_chain_lock_rejected()
			modals.show_toast("Complete %d more categories to unlock." % e.chain_lock_count)
			break
	await _wait_rendered(4)
	shots.append(await _snap(screens_dir.path_join("06_lock_rejected_toast.png")))

	# Build 3x2 contact sheet
	if not shots.is_empty():
		var tw := 360
		var th := 640
		var pad := 16
		var cols := 3
		var rows := int(ceil(float(shots.size()) / float(cols)))
		var sheet := Image.create(cols * tw + (cols + 1) * pad, rows * th + (rows + 1) * pad, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.08, 0.11, 0.17, 1.0))
		for idx in shots.size():
			var thumb := shots[idx].duplicate() as Image
			thumb.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			var c := idx % cols
			var r := idx / cols
			sheet.blit_rect(thumb, Rect2i(0, 0, tw, th), Vector2i(pad + c * (tw + pad), pad + r * (th + pad)))
		sheet.save_png(rep_dir.path_join("chain_lock_4kingdoms_contact_sheet.png"))

	main.queue_free()
	await _wait_rendered(4)
	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(abs_save)
	print("QA_CHAIN_CAPTURES_OK count=%d" % shots.size())
	quit(0)
