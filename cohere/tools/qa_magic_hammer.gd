extends SceneTree

## OpenGL 3.3 Visual QA & Audible Movie Maker Showcase for the 3D Magic Hammer Booster.
## Covers all 4 Kingdoms (Ocean, Fire, Ice, Heaven), left/right/upper target positions,
## golden target highlighting, prompt banner, cancel preservation, exact head impact,
## kingdom shatter FX + audio, remaining-3-word category completion, and natural settling.

const SAVE_PATH := "user://qa_magic_hammer_save.json"


func _wait_real_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_sim(secs: float) -> void:
	# Both QA screenshot run and Movie Maker run pass `--fixed-fps 30`, so
	# `int(round(secs * 30.0))` frames gives exact simulated time regardless of save_png I/O!
	await _wait_real_frames(maxi(1, int(round(secs * 30.0))))


func _snap(out_dir: String, name_str: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and out_dir != "":
		img.save_png(out_dir.path_join(name_str))
		print("HAMMER_SNAP ", name_str)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var is_movie := OS.get_environment("HAMMER_MOVIE") == "1"
	var snap_dir := ""
	if not is_movie:
		snap_dir = ProjectSettings.globalize_path("res://../reports/magic_hammer_booster/frames")
		DirAccess.make_dir_recursive_absolute(snap_dir)
		root.size = Vector2i(1080, 1920)
		var win := root.get_window()
		if win != null:
			win.size = Vector2i(1080, 1920)
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			win.content_scale_size = Vector2i(540, 960)
	else:
		root.size = Vector2i(540, 960)

	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	var now_u: int = int(Time.get_unix_time_from_system())
	var st: Dictionary = save_cls.call("default_data", now_u)
	var all_ids := []
	for t in ThemeCatalog.all_themes():
		all_ids.append(str(t["id"]))
	st["unlocked_themes"] = all_ids
	st["seen_theme_unlocks"] = all_ids.duplicate()
	st["unlocked_boosters"] = {"link": true, "lightbulb": true, "compass": true, "hammer": true}
	st["boosters"] = {"link": 2, "lightbulb": 2, "compass": 2, "hammer": 8}
	st["coins"] = 2500
	st["current_level_index"] = 8
	gm.set("state", st)
	gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_real_frames(6)

	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	var hud := main.get_node("UILayer/GameHUD") as GameHUD
	var modals := main.get_node("UILayer/Modals") as Modals

	# 1. Ocean Kingdom (Coral Lagoon, L7): Targeting UI + Cancel + Left Pearl Strike
	gm.call("select_theme", "ocean_coral_lagoon")
	main.call("start_level", 6)
	modals.close_all()
	await _wait_sim(1.15)

	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.50)
	await _snap(snap_dir, "01_ocean_hammer_targeting.png")

	# Cancel once to verify safe cancel in UI, then re-activate & strike leftmost eligible bubble
	bc.cancel_hammer_targeting(true)
	await _wait_sim(0.25)
	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.25)

	var o_ids := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
	var left_ent: BubbleEntity = null
	for bid in o_ids:
		var e := bc.get_bubble_entity(int(bid))
		if e != null and (left_ent == null or e.position.x < left_ent.position.x):
			left_ent = e
	if left_ent != null:
		bc._begin_pointer(left_ent.position, -1)
		await _wait_real_frames(9)  # t=0.300s: mid-accelerating downward swing + arc ribbon
		await _snap(snap_dir, "02_ocean_hammer_swing.png")
		await _wait_real_frames(4)  # t=0.433s: exact impact + Ocean splash/pearl shatter
		await _snap(snap_dir, "03_ocean_hammer_impact.png")
		await _wait_sim(0.95)

	# 2. Fire Kingdom (Molten Caverns, L8): Rightmost stone strike (flip-aware) + 3-word completion!
	gm.call("select_theme", "fire_molten_caverns")
	main.call("start_level", 7)
	modals.close_all()
	await _wait_sim(1.15)

	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.35)
	var f_ids := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
	var right_ent: BubbleEntity = null
	for bid in f_ids:
		var e := bc.get_bubble_entity(int(bid))
		if e != null and (right_ent == null or e.position.x > right_ent.position.x):
			right_ent = e
	if right_ent != null:
		var fire_set := right_ent.set_id
		bc._begin_pointer(right_ent.position, -1)
		await _wait_real_frames(14) # t=0.467s: exact impact + volcanic basalt shatter
		await _snap(snap_dir, "04_fire_hammer_impact.png")
		await _wait_sim(0.95)

		# Complete the remaining 3 words of that hammered category!
		var rem_fire := []
		for b in bc.board.get("bubbles", []):
			if str((b as Dictionary).get("set_id", "")) == fire_set:
				rem_fire.append(int((b as Dictionary)["id"]))
		if rem_fire.size() == 3:
			bc._attempt_merge(int(rem_fire[0]), int(rem_fire[1]))
			await _wait_sim(0.35)
			bc._attempt_merge(int(rem_fire[0]), int(rem_fire[2]))
			await _wait_sim(2.20)
			await _snap(snap_dir, "05_fire_3words_completed.png")
			await _wait_sim(0.55)

	# 3. Ice Kingdom (Frost Valley, L12): Upper/highest ice block + shard shatter + cascading fall
	gm.call("select_theme", "ice_frost_valley")
	main.call("start_level", 11)
	modals.close_all()
	await _wait_sim(1.20)

	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.35)
	var i_ids := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
	var top_ent: BubbleEntity = null
	for bid in i_ids:
		var e := bc.get_bubble_entity(int(bid))
		if e != null and (top_ent == null or e.position.y < top_ent.position.y):
			top_ent = e
	if top_ent != null:
		bc._begin_pointer(top_ent.position, -1)
		await _wait_real_frames(14) # t=0.467s: exact impact + ice shard shatter
		await _snap(snap_dir, "06_ice_hammer_impact.png")
		await _wait_sim(0.95)

	# 4. Heaven Kingdom (Cloud Garden, L13): Cloud burst + golden stars
	gm.call("select_theme", "heaven_cloud_garden")
	main.call("start_level", 12)
	modals.close_all()
	await _wait_sim(1.20)

	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.35)
	var h_ids := MergeRuleEngine.find_eligible_hammer_ids(bc.board)
	if not h_ids.is_empty():
		var h_ent := bc.get_bubble_entity(int(h_ids[mini(2, h_ids.size() - 1)]))
		if h_ent != null:
			bc._begin_pointer(h_ent.position, -1)
			await _wait_real_frames(14) # t=0.467s: exact impact + cloud burst & stars
			await _snap(snap_dir, "07_heaven_hammer_impact.png")
			await _wait_sim(0.95)

	# 5. Mystery Capsule Level (L9): Targeting mode shows capsules dimmed cleanly + Shop modal shows Magic Hammer
	gm.call("select_theme", "ocean_pearl_cavern")
	main.call("start_level", 8)
	modals.close_all()
	await _wait_sim(1.10)
	main.call("_on_booster_pressed", "hammer")
	await _wait_sim(0.45)
	await _snap(snap_dir, "08_capsule_level_hammer_targeting.png")
	bc.cancel_hammer_targeting(true)

	if not is_movie:
		modals.show_shop_modal()
		await _wait_sim(0.55)
		await _snap(snap_dir, "09_shop_with_magic_hammer.png")
		modals.close_all()

	main.queue_free()
	await _wait_real_frames(4)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("QA_MAGIC_HAMMER_DONE movie=", is_movie)
	quit(0)
