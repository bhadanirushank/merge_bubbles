extends SceneTree

## Deterministic OpenGL 3.3 Movie Maker capture script for Before/After comparison.
## Driven via env vars:
##   CAPTURE_LEVEL: 0 (Level 1), 1 (Level 2), 2 (Level 3)

var _lvl := 0


func _initialize() -> void:
	var raw_lvl := OS.get_environment("CAPTURE_LEVEL")
	if raw_lvl != "":
		_lvl = maxi(int(raw_lvl), 0)
	var raw_theme := OS.get_environment("CAPTURE_THEME")
	if raw_theme != "":
		set_meta("capture_theme", raw_theme)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _smooth_drag(bc: BoardController, from_pos: Vector2, to_pos: Vector2, frames: int = 18) -> void:
	bc.call("_begin_pointer", from_pos)
	await _wait_frames(3)
	for i in range(1, frames + 1):
		var t: float = float(i) / float(frames)
		var ease_t: float = t * t * (3.0 - 2.0 * t)
		bc.call("_move_pointer", from_pos.lerp(to_pos, ease_t))
		await physics_frame
	await _wait_frames(2)
	bc.call("_end_pointer", to_pos)


func _find_first_same_pair(bc: BoardController, prefer_single: bool = false) -> Array[BubbleEntity]:
	var bubbles: Array = bc.board.get("bubbles", [])
	for i in bubbles.size():
		var bi: Dictionary = bubbles[i]
		var ei: BubbleEntity = bc.get_bubble_entity(int(bi["id"]))
		if ei == null or not ei.is_interactable():
			continue
		if prefer_single and (bi["words"] as Array).size() > 1:
			continue
		for j in range(i + 1, bubbles.size()):
			var bj: Dictionary = bubbles[j]
			if str(bi["set_id"]) != str(bj["set_id"]):
				continue
			var ej: BubbleEntity = bc.get_bubble_entity(int(bj["id"]))
			if ej != null and ej.is_interactable():
				return [ei, ej]
	return []


func _run() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", "user://capture_recon_save.json")
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var st: Dictionary = save_cls.call("default_data", 1733570000)
		st["current_level"] = _lvl
		st["unlocked_level"] = maxi(_lvl + 1, 1)
		st["coins"] = 1500
		if has_meta("capture_theme"):
			var req_t := str(get_meta("capture_theme"))
			st["unlocked_themes"] = [req_t]
			st["selected_theme"] = req_t
		gm.set("state", st)
		if has_meta("capture_theme"):
			gm.call("emit_all")

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await _wait_frames(3)

	main.call("start_level", _lvl)
	var bc: BoardController = main.get_node("BoardLayer/BoardController") as BoardController

	# 1. Capture initial top-entry spawn fall + settle + tutorial focus (~3.2s)
	await _wait_frames(45)
	var guard := 0
	while not bc.is_board_settled() and guard < 120:
		await physics_frame
		guard += 1
	await _wait_frames(55) # Show banner + animated tutorial hand trajectory

	# 2. Complete first category cleanly step-by-step (triggers merge VFX, green partial, category pop, fountain + Wave 1)
	for _m in 4:
		var pair := _find_first_same_pair(bc)
		if pair.size() < 2:
			break
		var src: BubbleEntity = pair[0]
		var dst: BubbleEntity = pair[1]
		if src.words.size() > dst.words.size():
			var tmp := src
			src = dst
			dst = tmp
		await _smooth_drag(bc, src.position, dst.position, 16)
		await _wait_frames(22)

	# 3. Wait through Category Transform + Pop + Fountain + Wave 1 Fall + Settle
	await _wait_frames(115)
	guard = 0
	while not bc.is_board_settled() and guard < 150:
		await physics_frame
		guard += 1
	await _wait_frames(15)

	# 4. Complete Bakery on Level 1 to trigger Wave 2 (Hammer/Wrench/Beetle/Moth/Cricket) or 1 partial merge on L2/L3
	if _lvl == 0:
		for _set_id in ["bakery", "tools"]:
			for _m2 in 4:
				var pb: Array[BubbleEntity] = []
				for b in bc.board.get("bubbles", []):
					if str((b as Dictionary).get("set_id", "")) == _set_id:
						var e: BubbleEntity = bc.get_bubble_entity(int(b["id"]))
						if e != null and e.is_interactable():
							pb.append(e)
							if pb.size() == 2:
								break
				if pb.size() < 2:
					break
				await _smooth_drag(bc, pb[0].position, pb[1].position, 14)
				await _wait_frames(18)
			await _wait_frames(115)
			guard = 0
			while not bc.is_board_settled() and guard < 150:
				await physics_frame
				guard += 1
			await _wait_frames(18)
	else:
		var p2 := _find_first_same_pair(bc)
		if p2.size() == 2:
			await _smooth_drag(bc, p2[0].position, p2[1].position, 15)
			await _wait_frames(45)

	quit(0)
