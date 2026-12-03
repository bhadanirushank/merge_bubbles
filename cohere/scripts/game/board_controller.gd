class_name BoardController
extends Node2D

## Physics-driven bubble board supporting drag-and-drop merging,
## deterministic sub-stepped circle collision, auto-pop categories,
## in-place subcategory transformation, wave drops, and boosters.

signal board_changed(board: Dictionary)
signal category_popped(title: String, world_pos: Vector2)
signal streak_reward_triggered(bonus: int)
signal tutorial_step_advanced(step: String)
signal level_failed
signal level_won(coin_reward: int)

var play_bounds := Rect2(12.0, 140.0, 516.0, 680.0)
var board: Dictionary = {}
var level_index: int = 0
var particles: ParticleManager

var _entities: Dictionary = {} # bubble_id -> BubbleEntity
var _input_locked: bool = false
var _dragging_id: int = -1
var _drag_pointer_pos := Vector2.ZERO
var _drag_start_pos := Vector2.ZERO
var _drag_origin_pos := Vector2.ZERO
var _drag_offset := Vector2.ZERO
var _hover_target_id: int = -1
var _tap_selected_id: int = -1
var _active_touch_index: int = -1
var _rng := RandomNumberGenerator.new()
var _base_bubble_radius: float = 48.0
var _pop_queue: Array[int] = []
var _hint_clear_timer: float = 0.0
var _hint_ids: Array[int] = []


func _ready() -> void:
	particles = ParticleManager.new()
	add_child(particles)


func lock_input(locked: bool) -> void:
	_input_locked = locked
	if locked and _dragging_id != -1:
		_cancel_drag()


func configure_bounds(rect: Rect2) -> void:
	play_bounds = rect
	_base_radius_from_width()


func _base_radius_from_width() -> void:
	# ~5.1 bubbles comfortably across board width (matching 1220px Android density)
	_base_bubble_radius = clampf(play_bounds.size.x / 10.9, 36.0, 62.0)


func start_level(index: int) -> void:
	level_index = index
	_cancel_drag()
	_tap_selected_id = -1
	_pop_queue.clear()
	_hint_ids.clear()
	for id in _entities.keys():
		var node: BubbleEntity = _entities[id]
		if is_instance_valid(node):
			node.queue_free()
	_entities.clear()

	var level: Dictionary = LevelRepository.get_level(index)
	_rng.seed = int(level.get("seed", index * 97 + 13))
	board = MergeRuleEngine.new_board(level)
	_base_radius_from_width()

	var initial_events: Array = board.get("initial_events", [])
	for ev in initial_events:
		var event: Dictionary = ev
		if str(event["type"]) == "wave_spawned":
			_spawn_wave_views(event["bubble_ids"])

	board_changed.emit(board)


func get_bubble_entity(bubble_id: int) -> BubbleEntity:
	return _entities.get(bubble_id) as BubbleEntity


func get_first_matching_pair_positions() -> Array[Vector2]:
	var hint: Dictionary = MergeRuleEngine.find_lightbulb_hint(board)
	if hint.is_empty():
		return []
	var ids: Array = hint["bubble_ids"]
	var a: BubbleEntity = _entities.get(int(ids[0]))
	var b: BubbleEntity = _entities.get(int(ids[1]))
	if a == null or b == null:
		return []
	return [a.global_position, b.global_position]


func execute_booster_link() -> bool:
	if _input_locked or str(board.get("status", "")) != "playing":
		return false
	var res: Dictionary = MergeRuleEngine.apply_booster_link(board)
	var events: Array = res["events"]
	if events.is_empty() or str((events[0] as Dictionary)["type"]) == "booster_failed":
		return false

	_input_locked = true
	var link_ev: Dictionary = events[0]
	var keep_id: int = int(link_ev["keep_id"])
	var absorbed: Array = link_ev["absorbed_ids"]
	var keep_node: BubbleEntity = _entities.get(keep_id)

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "booster")
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_merge")

	if keep_node != null:
		keep_node.set_hint_pulse(true)
	for aid in absorbed:
		var n: BubbleEntity = _entities.get(int(aid))
		if n != null:
			n.set_hint_pulse(true)

	await get_tree().create_timer(AnimationConfig.LINK_HIGHLIGHT_TIME).timeout
	if not is_instance_valid(self):
		return true

	# Swoop absorbed bubbles smoothly into keep_node
	if keep_node != null:
		var tw := create_tween().set_parallel(true)
		for aid in absorbed:
			var n: BubbleEntity = _entities.get(int(aid))
			if n != null and is_instance_valid(n):
				n.z_index = 45
				tw.tween_property(n, "position", keep_node.position, AnimationConfig.LINK_SWOOP_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				tw.tween_property(n, "scale", Vector2(0.3, 0.3), AnimationConfig.LINK_SWOOP_TIME)
		await tw.finished
		if not is_instance_valid(self):
			return true

	for aid in absorbed:
		_remove_entity(int(aid))

	if keep_node != null:
		keep_node.set_hint_pulse(false)

	board = res["board"]
	_sync_entity(keep_id)
	if keep_node != null:
		keep_node.play_merge_punch()
		var spark_col := Color(0.88, 0.72, 1.0)
		if keep_node.words.size() >= keep_node.required_size - 1:
			spark_col = Color(0.45, 1.0, 0.68)
		particles.spawn_sparkle_burst(keep_node.position, spark_col, 7)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)
	_input_locked = false
	_handle_events(events)
	board_changed.emit(board)
	return true


func execute_booster_lightbulb() -> bool:
	if str(board.get("status", "")) != "playing":
		return false
	var hint: Dictionary = MergeRuleEngine.find_lightbulb_hint(board)
	if hint.is_empty():
		return false
	_clear_hints()
	for bid in hint["bubble_ids"]:
		var id_i: int = int(bid)
		_hint_ids.append(id_i)
		var ent: BubbleEntity = _entities.get(id_i)
		if ent != null:
			ent.set_hint_pulse(true)
			ent.play_nudge_bounce()
	_hint_clear_timer = 3.5
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "booster")
	return true


func execute_booster_compass() -> bool:
	if _input_locked or str(board.get("status", "")) != "playing":
		return false
	var res: Dictionary = MergeRuleEngine.apply_booster_compass(board)
	var events: Array = res["events"]
	if events.is_empty() or str((events[0] as Dictionary)["type"]) == "booster_failed":
		return false

	_input_locked = true
	var comp_ev: Dictionary = events[0]
	var keep_id: int = int(comp_ev["keep_id"])
	var drop_id: int = int(comp_ev["removed_id"])
	var keep_node: BubbleEntity = _entities.get(keep_id)
	var drop_node: BubbleEntity = _entities.get(drop_id)

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "booster")

	if keep_node != null and drop_node != null:
		keep_node.set_hint_pulse(true)
		drop_node.set_hint_pulse(true)
		drop_node.z_index = 45
		var tw := create_tween().set_parallel(true)
		tw.tween_property(drop_node, "position", keep_node.position, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(drop_node, "scale", Vector2(0.3, 0.3), 0.28)
		await tw.finished
		if not is_instance_valid(self):
			return true
		keep_node.set_hint_pulse(false)

	_remove_entity(drop_id)
	board = res["board"]
	_sync_entity(keep_id)
	if keep_node != null:
		keep_node.play_merge_punch()
		var spark_col := Color(0.88, 0.72, 1.0)
		if keep_node.words.size() >= keep_node.required_size - 1:
			spark_col = Color(0.45, 1.0, 0.68)
		particles.spawn_sparkle_burst(keep_node.position, spark_col, 7)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)
	_input_locked = false
	_handle_events(events)
	board_changed.emit(board)
	return true


func revive_with_moves(extra_moves: int) -> void:
	var res: Dictionary = MergeRuleEngine.revive_add_moves(board, extra_moves)
	board = res["board"]
	board_changed.emit(board)


func _unhandled_input(event: InputEvent) -> void:
	if _input_locked or board.is_empty() or str(board.get("status", "")) != "playing":
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _active_touch_index == -1:
			_active_touch_index = st.index
			_begin_pointer(st.position)
		elif not st.pressed and st.index == _active_touch_index:
			_active_touch_index = -1
			_end_pointer(st.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _active_touch_index:
			_move_pointer(sd.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_pointer(mb.position)
			else:
				_end_pointer(mb.position)
	elif event is InputEventMouseMotion:
		if _dragging_id != -1:
			_move_pointer((event as InputEventMouseMotion).position)


func _begin_pointer(screen_pos: Vector2) -> void:
	var local_pos: Vector2 = to_local(screen_pos)
	var hit: BubbleEntity = _pick_topmost(local_pos)
	if hit == null:
		_tap_selected_id = -1
		return
	if hit.is_scrambled:
		var u_res: Dictionary = MergeRuleEngine.unscramble_bubble(board, hit.bubble_id)
		board = u_res["board"]
		_sync_entity(hit.bubble_id)
	if not hit.is_interactable():
		hit.play_error_flash()
		return
	_dragging_id = hit.bubble_id
	_drag_start_pos = local_pos
	_drag_origin_pos = hit.position
	_drag_pointer_pos = local_pos
	_drag_offset = hit.position - local_pos
	hit.set_dragging(true)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "grab")
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_grab")


func _move_pointer(screen_pos: Vector2) -> void:
	if _dragging_id == -1:
		return
	_drag_pointer_pos = to_local(screen_pos)
	_update_hover_target()


func _end_pointer(screen_pos: Vector2) -> void:
	if _dragging_id == -1:
		return
	var local_pos: Vector2 = to_local(screen_pos)
	_drag_pointer_pos = local_pos
	_update_hover_target()

	var drag_ent: BubbleEntity = _entities.get(_dragging_id)
	var drag_dist: float = _drag_start_pos.distance_to(local_pos)
	var target_id: int = _hover_target_id
	var dragged_id: int = _dragging_id

	if drag_ent != null:
		drag_ent.set_dragging(false)
	_dragging_id = -1
	_set_hover_target(-1)

	# Quick tap without drag: playful bounce (or optional tap-assist accessibility)
	if drag_dist < AnimationConfig.DRAG_MIN_DISTANCE:
		var gm := get_node_or_null("/root/GameManager")
		var tap_assist: bool = bool(gm.call("get_setting", "tap_assist", false)) if gm != null else false
		if tap_assist:
			if _tap_selected_id == -1 or _tap_selected_id == dragged_id:
				_tap_selected_id = dragged_id
				if drag_ent != null:
					drag_ent.play_nudge_bounce()
			else:
				var prev_id: int = _tap_selected_id
				_tap_selected_id = -1
				_attempt_merge(dragged_id, prev_id)
		else:
			if drag_ent != null:
				drag_ent.play_nudge_bounce()
		return

	_tap_selected_id = -1
	if target_id != -1 and target_id != dragged_id:
		_attempt_merge(target_id, dragged_id)


func _cancel_drag() -> void:
	if _dragging_id != -1:
		var ent: BubbleEntity = _entities.get(_dragging_id)
		if ent != null:
			ent.set_dragging(false)
	_dragging_id = -1
	_active_touch_index = -1
	_set_hover_target(-1)


func _update_hover_target() -> void:
	var drag_ent: BubbleEntity = _entities.get(_dragging_id)
	if drag_ent == null:
		_set_hover_target(-1)
		return
	var best_id: int = -1
	var best_dist: float = 99999.0
	for id in _entities.keys():
		var bid: int = int(id)
		if bid == _dragging_id:
			continue
		var other: BubbleEntity = _entities[bid]
		if not is_instance_valid(other) or not other.is_interactable():
			continue
		var d: float = drag_ent.position.distance_to(other.position)
		var overlap_thresh: float = (drag_ent.radius + other.radius) * 0.85
		if d <= overlap_thresh and d < best_dist:
			best_dist = d
			best_id = bid
	_set_hover_target(best_id)


func _set_hover_target(next_id: int) -> void:
	if _hover_target_id == next_id:
		return
	if _hover_target_id != -1:
		var prev: BubbleEntity = _entities.get(_hover_target_id)
		if prev != null:
			prev.set_hover_highlight(false)
	_hover_target_id = next_id
	if _hover_target_id != -1:
		var cur: BubbleEntity = _entities.get(_hover_target_id)
		if cur != null:
			cur.set_hover_highlight(true)


func _attempt_merge(keep_id: int, drop_id: int) -> void:
	var res: Dictionary = MergeRuleEngine.merge(board, keep_id, drop_id)
	var events: Array = res["events"]
	var rejected := false
	for ev in events:
		if str((ev as Dictionary)["type"]) == "rejected":
			rejected = true
			break

	board = res["board"]
	if rejected:
		var keep_ent: BubbleEntity = _entities.get(keep_id)
		var drop_ent: BubbleEntity = _entities.get(drop_id)
		if keep_ent != null:
			keep_ent.play_error_flash()
		if drop_ent != null:
			drop_ent.play_error_flash()
			var return_vec: Vector2 = _drag_origin_pos - drop_ent.position
			if return_vec.length() > 16.0:
				drop_ent.velocity += return_vec.normalized() * AnimationConfig.INVALID_REBOUND_IMPULSE
			elif keep_ent != null:
				var away: Vector2 = (drop_ent.position - keep_ent.position).normalized()
				if away.length_squared() < 0.01:
					away = Vector2.UP
				drop_ent.velocity += away * AnimationConfig.INVALID_REBOUND_IMPULSE
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("play_sfx", "error")
		var hm := get_node_or_null("/root/HapticManager")
		if hm != null:
			hm.call("pulse_error")
		_handle_events(events)
		board_changed.emit(board)
		return

	# Valid merge! Animate drop_ent smoothly into keep_ent, then free drop_ent
	_clear_hints()
	var keep_node: BubbleEntity = _entities.get(keep_id)
	var drop_node: BubbleEntity = _entities.get(drop_id)
	if drop_node != null and keep_node != null:
		_entities.erase(drop_id)
		drop_node.z_index = 45
		var tw := create_tween().set_parallel(true)
		tw.tween_property(drop_node, "position", keep_node.position, AnimationConfig.MERGE_CONVERGE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(drop_node, "scale", Vector2(0.2, 0.2), AnimationConfig.MERGE_CONVERGE_TIME)
		tw.tween_property(drop_node, "modulate:a", 0.0, AnimationConfig.MERGE_CONVERGE_TIME)
		tw.chain().tween_callback(drop_node.queue_free)
	else:
		_remove_entity(drop_id)

	_sync_entity(keep_id)
	if keep_node != null:
		keep_node.play_merge_punch()
		var spark_col := Color(0.88, 0.72, 1.0)
		if keep_node.words.size() >= keep_node.required_size - 1:
			spark_col = Color(0.45, 1.0, 0.68)
		particles.spawn_sparkle_burst(keep_node.position, spark_col, 7)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		var step: int = int(board.get("streak", 1))
		if step == 0:
			step = int(board.get("streak_required", 5))
		am.call("play_merge_streak", step)
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_merge")

	tutorial_step_advanced.emit("merged")
	_handle_events(events)
	board_changed.emit(board)


func _handle_events(events: Array) -> void:
	for ev in events:
		var event: Dictionary = ev
		var kind: String = str(event["type"])
		if kind == "streak_reward":
			var bonus: int = int(event["bonus"])
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.call("play_sfx", "streak")
			streak_reward_triggered.emit(bonus)
		elif kind == "category_completed":
			_begin_category_sequence(event)
		elif kind == "wave_spawned":
			_spawn_wave_views(event["bubble_ids"])
		elif kind == "modifier_updated":
			_sync_entity(int(event["id"]))
		elif kind == "failed":
			level_failed.emit()
		elif kind == "won":
			level_won.emit(int(board.get("coin_reward", 50)))


func _begin_category_sequence(event: Dictionary) -> void:
	var bid: int = int(event["id"])
	var is_subcat: bool = bool(event.get("is_subcategory", false))
	var display_title: String = str(event["spawn_word"]) if is_subcat else str(event["title"])
	var node: BubbleEntity = _entities.get(bid)
	if node != null:
		node.play_category_transform(display_title)
		particles.spawn_sparkle_burst(node.position, Color(0.55, 0.94, 1.0), 14)

	var hold: float = AnimationConfig.SUBCAT_HOLD_TIME if is_subcat else (AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME)
	await get_tree().create_timer(hold).timeout
	if not is_instance_valid(self) or board.is_empty():
		return

	var pop_pos: Vector2 = play_bounds.get_center()
	node = _entities.get(bid)
	if node != null and is_instance_valid(node):
		pop_pos = node.position
		if is_subcat:
			var tw := create_tween()
			tw.tween_property(node, "scale", Vector2(0.85, 0.85), AnimationConfig.SUBCAT_SHRINK_TIME * 0.5)
			tw.tween_property(node, "scale", Vector2.ONE, AnimationConfig.SUBCAT_SHRINK_TIME * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await tw.finished
		else:
			var ptw: Tween = node.play_pop_shrink()
			await ptw.finished

	if not is_instance_valid(self) or board.is_empty():
		return

	var pop_res: Dictionary = MergeRuleEngine.resolve_category_pop(board, bid)
	board = pop_res["board"]
	board = MergeRuleEngine.advance_displayed_pop(board)

	var gm := get_node_or_null("/root/GameManager")
	if gm != null:
		gm.call("record_discovered_category", str(event["title"]))

	if is_subcat:
		_sync_entity(bid)
		particles.spawn_sparkle_burst(pop_pos, Color(0.75, 0.95, 1.0), 10)
	else:
		_remove_entity(bid)
		particles.spawn_sparkle_burst(pop_pos, Color(0.55, 0.94, 1.0), 16)
		particles.spawn_bubble_fountain(Vector2(play_bounds.get_center().x, play_bounds.end.y - 30.0), 14)

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "pop")
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_pop")

	category_popped.emit(str(event["title"]), pop_pos)
	tutorial_step_advanced.emit("popped")
	_handle_events(pop_res["events"])
	board_changed.emit(board)


func _spawn_wave_views(bubble_ids: Array) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and bubble_ids.size() > 1:
		am.call("play_sfx", "wave")

	var cols: int = clampi(int(floor(play_bounds.size.x / (_base_bubble_radius * 2.08))), 4, 5)
	for idx in bubble_ids.size():
		var bid: int = int(bubble_ids[idx])
		var data: Dictionary = _find_bubble_data(bid)
		if data.is_empty():
			continue
		var col: int = idx % cols
		var row: int = idx / cols
		var lane_w: float = (play_bounds.size.x - _base_bubble_radius * 2.1) / maxf(float(cols - 1), 1.0)
		var hex_shift: float = (_base_bubble_radius * 0.42) if (row % 2 == 1) else 0.0
		var spawn_x: float = clampf(play_bounds.position.x + _base_bubble_radius * 1.05 + float(col) * lane_w + hex_shift + _rng.randf_range(-8.0, 8.0), play_bounds.position.x + _base_bubble_radius, play_bounds.end.x - _base_bubble_radius)
		var spawn_y: float = play_bounds.position.y + _base_bubble_radius * 0.45 - float(row) * (_base_bubble_radius * 1.92) - _rng.randf_range(0.0, 12.0)
		_spawn_entity(data, Vector2(spawn_x, spawn_y))


func _push_neighbors(origin_id: int, origin_pos: Vector2, reach: float, strength: float) -> void:
	for id in _entities.keys():
		if int(id) == origin_id:
			continue
		var ent: BubbleEntity = _entities[id]
		if not is_instance_valid(ent) or ent.is_dragging:
			continue
		var diff: Vector2 = ent.position - origin_pos
		var d: float = diff.length()
		if d > 1.0 and d < reach:
			var falloff: float = 1.0 - d / reach
			ent.velocity += (diff / d) * strength * falloff


func _spawn_entity(data: Dictionary, at: Vector2) -> void:
	var bid: int = int(data["id"])
	var spec: Dictionary = board["sets"].get(str(data["set_id"]), {})
	var ent := BubbleEntity.new()
	ent.position = at
	ent.velocity = Vector2(_rng.randf_range(-35.0, 35.0), _rng.randf_range(30.0, 110.0))
	ent.setup_from_data(data, spec, _base_bubble_radius)
	add_child(ent)
	_entities[bid] = ent


func _sync_entity(bid: int) -> void:
	var data: Dictionary = _find_bubble_data(bid)
	var ent: BubbleEntity = _entities.get(bid)
	if data.is_empty() or ent == null or not is_instance_valid(ent):
		return
	var spec: Dictionary = board["sets"].get(str(data["set_id"]), {})
	ent.setup_from_data(data, spec, _base_bubble_radius)


func _remove_entity(bid: int) -> void:
	var ent: BubbleEntity = _entities.get(bid)
	_entities.erase(bid)
	if ent != null and is_instance_valid(ent):
		ent.queue_free()


func _clear_hints() -> void:
	for bid in _hint_ids:
		var ent: BubbleEntity = _entities.get(bid)
		if ent != null and is_instance_valid(ent):
			ent.set_hint_pulse(false)
	_hint_ids.clear()
	_hint_clear_timer = 0.0


func _process(delta: float) -> void:
	if _hint_clear_timer > 0.0:
		_hint_clear_timer -= delta
		if _hint_clear_timer <= 0.0:
			_clear_hints()


func _physics_process(delta: float) -> void:
	if _entities.is_empty():
		return

	var nodes: Array[BubbleEntity] = []
	for id in _entities.keys():
		var ent: BubbleEntity = _entities[id]
		if is_instance_valid(ent):
			nodes.append(ent)

	var sub_dt: float = delta / float(AnimationConfig.PHYSICS_SUBSTEPS)
	var left_w: float = play_bounds.position.x + 6.0
	var right_w: float = play_bounds.end.x - 6.0
	var floor_y: float = play_bounds.end.y - 4.0

	for _step in AnimationConfig.PHYSICS_SUBSTEPS:
		for n in nodes:
			if n.is_dragging:
				var desired: Vector2 = _drag_pointer_pos + _drag_offset
				desired.x = clampf(desired.x, left_w + n.radius, right_w - n.radius)
				desired.y = clampf(desired.y, play_bounds.position.y + n.radius * 0.5, floor_y - n.radius * 0.4)
				var prev: Vector2 = n.position
				n.position = n.position.lerp(desired, clampf(sub_dt * AnimationConfig.DRAG_FOLLOW_SPEED, 0.0, 1.0))
				n.velocity = (n.position - prev) / maxf(sub_dt, 0.001) * 0.35
				continue

			n.velocity.y += AnimationConfig.GRAVITY * sub_dt
			n.velocity.x *= AnimationConfig.AIR_DAMPING
			n.position += n.velocity * sub_dt

			if n.position.y > floor_y - n.radius:
				n.position.y = floor_y - n.radius
				if absf(n.velocity.y) < 35.0:
					n.velocity.y = 0.0
				else:
					n.velocity.y *= -AnimationConfig.FLOOR_BOUNCE
				n.velocity.x *= 0.96

			if n.position.x < left_w + n.radius:
				n.position.x = left_w + n.radius
				n.velocity.x = absf(n.velocity.x) * AnimationConfig.WALL_BOUNCE
			elif n.position.x > right_w - n.radius:
				n.position.x = right_w - n.radius
				n.velocity.x = -absf(n.velocity.x) * AnimationConfig.WALL_BOUNCE

			# Prevent upward bounce behind top HUD once inside play area
			if n.position.y < play_bounds.position.y + n.radius and n.velocity.y < 0.0:
				n.position.y = play_bounds.position.y + n.radius
				n.velocity.y = absf(n.velocity.y) * 0.15

		# Pairwise soft elastic circle resolution with normal-only impulse damping
		var count: int = nodes.size()
		for i in count:
			var a: BubbleEntity = nodes[i]
			if a.is_dragging:
				continue
			for j in range(i + 1, count):
				var b: BubbleEntity = nodes[j]
				if b.is_dragging:
					continue
				var diff: Vector2 = b.position - a.position
				var dist_sq: float = diff.length_squared()
				var min_dist: float = (a.radius + b.radius) * AnimationConfig.SOFT_OVERLAP_FACTOR
				if dist_sq < min_dist * min_dist:
					var dist: float = sqrt(dist_sq)
					var normal: Vector2 = diff / dist if dist > 0.01 else Vector2(1.0, 0.0)
					var overlap: float = min_dist - dist
					var push: Vector2 = normal * overlap * 0.46
					a.position -= push
					b.position += push
					var rel_v: Vector2 = b.velocity - a.velocity
					var vn: float = rel_v.dot(normal)
					if vn < 0.0:
						var j_imp: float = -1.15 * vn * 0.5
						a.velocity -= normal * j_imp
						b.velocity += normal * j_imp
						a.velocity.x *= 0.995
						b.velocity.x *= 0.995

	# Sleep micro-jitter clamp
	for n in nodes:
		if not n.is_dragging and n.velocity.length() < AnimationConfig.SLEEP_SPEED_THRESHOLD and n.position.y >= floor_y - n.radius - 2.0:
			n.velocity = Vector2.ZERO


func _pick_topmost(at: Vector2) -> BubbleEntity:
	var best: BubbleEntity = null
	var best_score: float = 999999.0
	for id in _entities.keys():
		var ent: BubbleEntity = _entities[id]
		if not is_instance_valid(ent):
			continue
		var dist: float = ent.position.distance_to(at)
		if dist <= ent.radius * 1.06:
			var score: float = dist - float(ent.z_index) * 10.0
			if score < best_score:
				best_score = score
				best = ent
	return best


func _find_bubble_data(bid: int) -> Dictionary:
	for b in board.get("bubbles", []):
		var item: Dictionary = b
		if int(item["id"]) == bid:
			return item
	return {}
