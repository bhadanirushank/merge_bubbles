class_name BoardController
extends Node2D

## Physics-driven bubble board supporting drag-and-drop merging,
## deterministic sub-stepped circle collision, auto-pop categories,
## in-place subcategory transformation, wave drops, and boosters.

signal board_changed(board: Dictionary)
signal board_settled
signal player_drag_started
signal player_drag_finished
signal category_sequence_started(title: String)
signal category_popped(title: String, world_pos: Vector2)
signal streak_reward_triggered(bonus: int)
signal tutorial_step_advanced(step: String)
signal bubble_returned(bubble_id: int, origin_pos: Vector2, landed_pos: Vector2)
signal bubble_free_released(bubble_id: int, release_pos: Vector2, release_vel: Vector2)
signal chain_lock_rejected(remaining: int)
signal chain_lock_unlocked(bubble_id: int)
signal rescue_countdown_stepped(target_id: String, mascot_name: String, remaining: int, required: int)
signal animal_rescued(target_id: String, mascot_id: String, mascot_name: String)
signal rescue_merge_rejected(remaining: int)
signal capsule_countdown_stepped(capsule_id: String, remaining: int, required: int)
signal capsule_opened(capsule_id: String, word_count: int)
signal capsule_merge_rejected(remaining: int)
signal hammer_targeting_changed(active: bool)
signal hammer_target_confirmed(bubble_id: int)
signal hammer_target_rejected(reason: String)
signal hammer_strike_finished(bubble_id: int)
signal merge_succeeded(keep_id: int, drop_id: int)
signal merge_rejected(reason: String)
signal level_failed
signal level_won(coin_reward: int)

var play_bounds := Rect2(12.0, 140.0, 516.0, 680.0)
var board: Dictionary = {}
var level_index: int = 0
var particles: ParticleManager

var _entities: Dictionary = {} # bubble_id -> BubbleEntity
var _rescue_entities: Dictionary = {} # target_id -> RescueBubbleEntity
var _capsule_entities: Dictionary = {} # capsule_id -> MysteryCapsuleEntity
var _input_locked: bool = false
var drag_session: DragSession = null
var _dragging_rescue: RescueBubbleEntity = null
var _rescue_drag_pointer_id: int = -1
var _rescue_drag_start := Vector2.ZERO
var _rescue_drag_offset := Vector2.ZERO
var _rescue_origin_pos := Vector2.ZERO
var _rescue_moved_beyond_tap: bool = false
var _dragging_capsule: MysteryCapsuleEntity = null
var _capsule_drag_pointer_id: int = -1
var _capsule_drag_start := Vector2.ZERO
var _capsule_drag_offset := Vector2.ZERO
var _capsule_origin_pos := Vector2.ZERO
var _capsule_moved_beyond_tap: bool = false
var _returning_slots: Dictionary = {} # bubble_id -> { "pos": Vector2, "radius": float }
var _drag_pointer_pos := Vector2.ZERO
var _hover_target_id: int = -1
var _tap_selected_id: int = -1
var _active_touch_index: int = -1
var _ice_shape_map: Dictionary = {} # bubble_id -> shape_id 0..11
var _ice_shape_bag: Array[int] = []
var _ice_shape_bag_idx: int = 0
var _ice_shape_rng := RandomNumberGenerator.new()
var _cloud_shape_map: Dictionary = {} # bubble_id -> shape_id 0..11
var _cloud_shape_bag: Array[int] = []
var _cloud_shape_bag_idx: int = 0
var _cloud_shape_rng := RandomNumberGenerator.new()
var _rng := RandomNumberGenerator.new()
var _base_bubble_radius: float = 48.0
var _pop_queue: Array[int] = []
var _hint_clear_timer: float = 0.0
var _hint_ids: Array[int] = []
var _low_moves_warned: bool = false
var _is_board_settled: bool = false
var _settle_timer: float = 0.0
var _active_cat_anims: int = 0
var _active_rescue_anims: int = 0
var _active_capsule_anims: int = 0
var _hammer_targeting: bool = false
var _hammer_anim_busy: bool = false
var debug_physics_draw: bool = false
var _debug_contacts: Array[Dictionary] = []
var _contact_gates: Dictionary = {}


func _ready() -> void:
	particles = ParticleManager.new()
	add_child(particles)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_active_drag(true)


func lock_input(locked: bool) -> void:
	_input_locked = locked
	if locked:
		cancel_active_drag(false)
		if _hammer_targeting:
			cancel_hammer_targeting(true)


func configure_bounds(rect: Rect2) -> void:
	play_bounds = rect
	_base_radius_from_width()


func _base_radius_from_width() -> void:
	# Anchor physical bubble scale to portrait-equivalent width and adapt cleanly to active
	# board object count so sparse levels feel bold and well-proportioned while dense /
	# multi-capsule levels preserve generous drag space and zero overlap.
	var ref_w: float = minf(play_bounds.size.x, play_bounds.size.y * 0.68)
	var eff_count: float = 12.0
	if not board.is_empty():
		var w0: int = (board.get("bubbles", []) as Array).size()
		var rescue_n: int = ((board.get("rescue", {}) as Dictionary).get("targets", []) as Array).size()
		var caps_arr: Array = board.get("capsules", []) as Array
		var cap_n: int = caps_arr.size()
		var peak_n: float = float(w0 + rescue_n + cap_n)
		if cap_n > 0:
			peak_n += minf(float(cap_n), 2.0) * 1.5
		eff_count = clampf(peak_n, 6.0, 20.0)
	var divisor: float = clampf(8.20 + (eff_count - 8.0) * 0.78, 8.00, 10.5)
	var min_r: float = clampf(ref_w / 14.5, 34.0, 44.0)
	var max_r: float = clampf(ref_w / 7.80, 64.0, 84.0)
	_base_bubble_radius = clampf(ref_w / divisor, min_r, max_r)


func start_level(index: int) -> void:
	level_index = index
	cancel_active_drag(true)
	_returning_slots.clear()
	_tap_selected_id = -1
	_pop_queue.clear()
	_hint_ids.clear()
	_low_moves_warned = false
	_is_board_settled = false
	_settle_timer = 0.0
	_active_cat_anims = 0
	_hammer_anim_busy = false
	cancel_hammer_targeting(true)
	for vfx_n in get_children():
		if vfx_n is MagicHammerVFX:
			vfx_n.queue_free()
	_contact_gates.clear()
	var am_rst := get_node_or_null("/root/AudioManager")
	if am_rst != null:
		am_rst.call("reset_transient_sfx_state")
	_clear_rescue_entities()
	_clear_capsule_entities()
	for id in _entities.keys():
		var node: BubbleEntity = _entities[id]
		if is_instance_valid(node):
			node.cancel_active_tweens()
			node.queue_free()
	_entities.clear()

	# Sync object appearance and audio profiles to the active GameManager theme so direct
	# board starts/restarts cannot fall back to glass_orb when a kingdom theme is active.
	var gm_prof := get_node_or_null("/root/GameManager")
	if gm_prof != null and gm_prof.has_method("get_selected_theme"):
		var active_t: Dictionary = ThemeCatalog.get_theme(str(gm_prof.call("get_selected_theme")))
		var active_tid: String = str(active_t.get("id", ThemeCatalog.DEFAULT_THEME_ID))
		var active_kingdom: String = str(active_t.get("kingdom", "ocean"))
		BubbleEntity.active_kingdom_id = int(active_t.get("kingdom_index", 0))
		BubbleEntity.active_ember_boost = 1.0 if active_kingdom == "fire" else 0.0
		BubbleEntity.active_profile_id = WordObjectProfile.activate_for_theme(active_tid)
		if am_rst != null and am_rst.has_method("set_sound_profile"):
			am_rst.call("set_sound_profile", BubbleEntity.active_profile_id)

	var level: Dictionary = LevelRepository.get_level(index)
	_rng.seed = int(level.get("seed", index * 97 + 13))
	_reset_shape_bags(int(_rng.seed), index)
	board = MergeRuleEngine.new_board(level)
	_base_radius_from_width()

	var initial_events: Array = board.get("initial_events", [])
	for ev in initial_events:
		var event: Dictionary = ev
		if str(event["type"]) == "wave_spawned":
			_spawn_wave_views(event["bubble_ids"])

	_spawn_rescue_views()
	_spawn_capsule_views()
	board_changed.emit(board)


func get_bubble_entity(bubble_id: int) -> BubbleEntity:
	return _entities.get(bubble_id) as BubbleEntity


func get_rescue_entities() -> Array[RescueBubbleEntity]:
	var out: Array[RescueBubbleEntity] = []
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent) and not rent.rescued:
			out.append(rent)
	return out


func get_primary_rescue_entity() -> RescueBubbleEntity:
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent):
			return rent
	return null


func refresh_rescue_theme() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var theme_id: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent):
			rent.refresh_for_theme(theme_id)


func get_capsule_entities() -> Array[MysteryCapsuleEntity]:
	var out: Array[MysteryCapsuleEntity] = []
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened:
			out.append(cent)
	return out


func get_primary_capsule_entity() -> MysteryCapsuleEntity:
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened:
			return cent
	return null


func refresh_capsule_theme() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var theme_id: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent):
			cent.refresh_for_theme(theme_id)


func get_first_matching_pair_positions() -> Array[Vector2]:
	var pair: Dictionary = select_best_tutorial_pair()
	if pair.is_empty():
		return []
	return [pair["source_pos"], pair["target_pos"]]


func is_board_settled() -> bool:
	return _is_board_settled


func has_active_animations() -> bool:
	if drag_session != null or _dragging_rescue != null or _dragging_capsule != null or not _returning_slots.is_empty() or _active_cat_anims > 0 or _active_rescue_anims > 0 or _active_capsule_anims > 0 or _hammer_anim_busy:
		return true
	for id in _entities.keys():
		var ent: BubbleEntity = _entities[id]
		if is_instance_valid(ent) and (ent.is_returning or ent.is_transforming or not ent.has_entered_board):
			return true
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent) and not rent.rescued and (rent.is_returning or rent.is_transforming or not rent.has_entered_board):
			return true
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened and (cent.is_returning or cent.is_transforming or not cent.has_entered_board):
			return true
	return false


func is_valid_tutorial_bubble(bid: int) -> bool:
	var ent: BubbleEntity = _entities.get(bid)
	if ent == null or not is_instance_valid(ent):
		return false
	if not ent.has_entered_board or ent.is_dragging or ent.is_returning or ent.is_transforming:
		return false
	if not ent.is_interactable():
		return false
	return play_bounds.grow(6.0).has_point(ent.position)


func select_best_tutorial_pair() -> Dictionary:
	if board.is_empty() or str(board.get("status", "")) != "playing":
		return {}
	var b_list: Array = board.get("bubbles", [])
	var candidates: Array[BubbleEntity] = []
	for raw in b_list:
		var bid: int = int((raw as Dictionary)["id"])
		if is_valid_tutorial_bubble(bid):
			candidates.append(_entities[bid])
	if candidates.size() < 2:
		return {}

	var best_score: float = -1e9
	var best_src: BubbleEntity = null
	var best_dst: BubbleEntity = null

	for i in range(candidates.size()):
		var a: BubbleEntity = candidates[i]
		for j in range(i + 1, candidates.size()):
			var b: BubbleEntity = candidates[j]
			if a.set_id != b.set_id:
				continue
			# Prefer merging larger/partially grown stack into partner or closest clear horizontal pair
			var src := a
			var dst := b
			if b.words.size() > a.words.size() or (b.words.size() == a.words.size() and b.position.x < a.position.x):
				src = b
				dst = a
			var dist := src.position.distance_to(dst.position)
			var score: float = float(src.words.size() + dst.words.size()) * 140.0 - dist * 0.45
			if score > best_score:
				best_score = score
				best_src = src
				best_dst = dst

	if best_src == null or best_dst == null:
		return {}
	return {
		"source_id": best_src.bubble_id,
		"target_id": best_dst.bubble_id,
		"source_pos": best_src.global_position,
		"target_pos": best_dst.global_position,
		"source_data": _find_bubble_data(best_src.bubble_id),
		"set_id": best_src.set_id,
		"source_radius": best_src.radius,
	}


func is_hammer_targeting() -> bool:
	return _hammer_targeting


func enter_hammer_targeting() -> bool:
	if _input_locked or _hammer_anim_busy or str(board.get("status", "")) != "playing":
		return false
	if not MergeRuleEngine.has_eligible_hammer_target(board):
		return false
	cancel_active_drag(true)
	_clear_hints()
	_hammer_targeting = true
	_refresh_hammer_highlights()
	hammer_targeting_changed.emit(true)
	return true


func cancel_hammer_targeting(emit_sig: bool = true) -> void:
	var was_on := _hammer_targeting
	_hammer_targeting = false
	_refresh_hammer_highlights()
	if was_on and emit_sig:
		hammer_targeting_changed.emit(false)


func _refresh_hammer_highlights() -> void:
	var eligible_map: Dictionary = {}
	if _hammer_targeting and not board.is_empty():
		for bid in MergeRuleEngine.find_eligible_hammer_ids(board):
			eligible_map[int(bid)] = true
	for id in _entities.keys():
		var ent: BubbleEntity = _entities[id]
		if is_instance_valid(ent):
			ent.set_hammer_target_state(_hammer_targeting, eligible_map.has(int(id)))
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent):
			rent.set_hammer_dim(_hammer_targeting)
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent):
			cent.set_hammer_dim(_hammer_targeting)


func _handle_hammer_tap(screen_pos: Vector2) -> void:
	if not _hammer_targeting or _input_locked or _hammer_anim_busy:
		return
	var local_pos: Vector2 = to_local(screen_pos)
	var hit: BubbleEntity = _pick_topmost(local_pos)
	var hit_rescue: RescueBubbleEntity = _pick_topmost_rescue(local_pos)
	var hit_capsule: MysteryCapsuleEntity = _pick_topmost_capsule(local_pos)
	var word_score: float = (hit.position.distance_to(local_pos) - float(hit.z_index) * 10.0) if hit != null else 1e9
	var rescue_score: float = (hit_rescue.position.distance_to(local_pos) - float(hit_rescue.z_index) * 10.0) if hit_rescue != null else 1e9
	var capsule_score: float = (hit_capsule.position.distance_to(local_pos) - float(hit_capsule.z_index) * 10.0) if hit_capsule != null else 1e9

	if hit_capsule != null and capsule_score < word_score and capsule_score <= rescue_score:
		hit_capsule.play_rejected_shake()
		var am_cr := get_node_or_null("/root/AudioManager")
		if am_cr != null:
			am_cr.call("play_ui", "ui_disabled")
		hammer_target_rejected.emit("Mystery Capsules cannot be destroyed by the Hammer!")
		return
	if hit_rescue != null and (hit == null or rescue_score < word_score):
		hit_rescue.play_rejected_shake()
		var am_rr := get_node_or_null("/root/AudioManager")
		if am_rr != null:
			am_rr.call("play_ui", "ui_disabled")
		hammer_target_rejected.emit("Animal Rescue prisons cannot be targeted directly!")
		return
	if hit == null:
		return

	var bdata := _find_bubble_data(hit.bubble_id)
	if not bdata.is_empty() and MergeRuleEngine.is_hammer_eligible_bubble(board, bdata):
		execute_booster_hammer(hit.bubble_id)
		return

	hit.play_error_flash()
	var am_rej := get_node_or_null("/root/AudioManager")
	if am_rej != null:
		am_rej.call("play_ui", "ui_disabled")
	var msg := "Select an unlocked single word!"
	if hit.chain_lock_count > 0:
		msg = "Break the Chain Lock first!"
	elif hit.frozen_layers > 0 or hit.is_locked:
		msg = "Unlock or thaw this word first!"
	elif hit.words.size() > 1:
		msg = "Hammer only destroys single-word objects!"
	elif MergeRuleEngine.is_hammer_used_on_set(board, hit.set_id):
		msg = "Already used a Hammer on this category!"
	else:
		msg = "Merge the remaining words to finish this category!"
	hammer_target_rejected.emit(msg)


func execute_booster_hammer(target_id: int) -> bool:
	if _input_locked or _hammer_anim_busy or str(board.get("status", "")) != "playing":
		return false
	var bdata := _find_bubble_data(target_id)
	if bdata.is_empty() or not MergeRuleEngine.is_hammer_eligible_bubble(board, bdata):
		return false
	var ent: BubbleEntity = _entities.get(target_id)
	if ent == null or not is_instance_valid(ent):
		return false

	var my_lvl := level_index
	_hammer_targeting = false
	_hammer_anim_busy = true
	_input_locked = true
	_refresh_hammer_highlights()
	hammer_targeting_changed.emit(false)
	hammer_target_confirmed.emit(target_id)

	ent.cancel_active_tweens()
	ent.velocity = Vector2.ZERO
	ent.is_transforming = true
	var impact_pos := ent.position
	var impact_r := ent.radius

	var vfx := MagicHammerVFX.new()
	vfx.name = "MagicHammerStrikeVFX"
	add_child(vfx)
	vfx.play_strike(
		impact_pos,
		impact_r,
		play_bounds,
		ParticleManager.active_kingdom,
		particles,
		func() -> void:
			if not is_instance_valid(self) or board.is_empty() or level_index != my_lvl:
				return
			var res: Dictionary = MergeRuleEngine.apply_booster_hammer(board, target_id)
			var events: Array = res["events"]
			if events.is_empty() or str((events[0] as Dictionary).get("type", "")) == "booster_failed":
				return
			board = res["board"]
			_remove_entity(target_id)
			_wake_unsupported_and_near(target_id, impact_pos, impact_r * 4.5)
			_wake_all_active()
			_is_board_settled = false
			_settle_timer = 0.0
			_handle_events(events, impact_pos)
			board_changed.emit(board),
		func() -> void:
			if not is_instance_valid(self):
				return
			_hammer_anim_busy = false
			if level_index == my_lvl:
				_input_locked = false
			hammer_strike_finished.emit(target_id)
	)
	return true


func execute_booster_link() -> bool:
	if _input_locked or _hammer_anim_busy or str(board.get("status", "")) != "playing":
		return false
	if _hammer_targeting:
		cancel_hammer_targeting(true)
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
		_play_object_merge_fx(keep_node, spark_col)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)
	_input_locked = false
	_handle_events(events)
	board_changed.emit(board)
	return true


func execute_booster_lightbulb() -> bool:
	if _hammer_anim_busy or str(board.get("status", "")) != "playing":
		return false
	if _hammer_targeting:
		cancel_hammer_targeting(true)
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
	if _input_locked or _hammer_anim_busy or str(board.get("status", "")) != "playing":
		return false
	if _hammer_targeting:
		cancel_hammer_targeting(true)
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
		_play_object_merge_fx(keep_node, spark_col)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)
	_input_locked = false
	_handle_events(events)
	board_changed.emit(board)
	return true


func sync_external_board_mutation(updated_board: Dictionary, touched_ids: Array[int] = []) -> void:
	board = updated_board
	for bid in touched_ids:
		_sync_entity(bid)
	_wake_all_active()
	board_changed.emit(board)


func revive_with_moves(extra_moves: int) -> void:
	_low_moves_warned = false
	var res: Dictionary = MergeRuleEngine.revive_add_moves(board, extra_moves)
	board = res["board"]
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "revive")
	board_changed.emit(board)


# Once a drag is captured, receive its motion/release even over HUD Controls.
# Only the initial press is unhandled input, so UI buttons retain priority.
func _input(event: InputEvent) -> void:
	if drag_session == null and _dragging_rescue == null and _dragging_capsule == null:
		return
	var pointer_id: int = drag_session.pointer_id if drag_session != null else (_rescue_drag_pointer_id if _dragging_rescue != null else _capsule_drag_pointer_id)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.index == pointer_id and not st.pressed:
			_active_touch_index = -1
			if st.canceled:
				cancel_active_drag(false)
			else:
				_end_pointer(st.position, st.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == pointer_id:
			_move_pointer(sd.position, sd.index)
			get_viewport().set_input_as_handled()
	elif pointer_id == -1 and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_end_pointer(mb.position, -1)
			get_viewport().set_input_as_handled()
	elif pointer_id == -1 and event is InputEventMouseMotion:
		_move_pointer((event as InputEventMouseMotion).position, -1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _input_locked or drag_session != null or _dragging_rescue != null or _dragging_capsule != null or board.is_empty() or str(board.get("status", "")) != "playing":
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			_begin_pointer(st.position, st.index)
			if _hammer_targeting or _hammer_anim_busy or drag_session != null or _dragging_rescue != null or _dragging_capsule != null:
				if drag_session != null or _dragging_rescue != null or _dragging_capsule != null:
					_active_touch_index = st.index
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_begin_pointer(mb.position, -1)
			if _hammer_targeting or _hammer_anim_busy or drag_session != null or _dragging_rescue != null or _dragging_capsule != null:
				get_viewport().set_input_as_handled()


func _begin_pointer(screen_pos: Vector2, pointer_id: int = -1) -> void:
	if _hammer_targeting:
		_handle_hammer_tap(screen_pos)
		return
	if drag_session != null or _dragging_rescue != null or _dragging_capsule != null:
		return
	var local_pos: Vector2 = to_local(screen_pos)
	var hit: BubbleEntity = _pick_topmost(local_pos)
	var hit_rescue: RescueBubbleEntity = _pick_topmost_rescue(local_pos)
	var hit_capsule: MysteryCapsuleEntity = _pick_topmost_capsule(local_pos)
	var word_score: float = (hit.position.distance_to(local_pos) - float(hit.z_index) * 10.0) if hit != null else 1e9
	var rescue_score: float = (hit_rescue.position.distance_to(local_pos) - float(hit_rescue.z_index) * 10.0) if hit_rescue != null else 1e9
	var capsule_score: float = (hit_capsule.position.distance_to(local_pos) - float(hit_capsule.z_index) * 10.0) if hit_capsule != null else 1e9
	if hit_capsule != null and capsule_score < word_score and capsule_score <= rescue_score:
		if not hit_capsule.is_draggable():
			return
		_dragging_capsule = hit_capsule
		_capsule_drag_pointer_id = pointer_id
		_capsule_drag_start = local_pos
		_capsule_drag_offset = hit_capsule.position - local_pos
		_capsule_origin_pos = hit_capsule.position
		_capsule_moved_beyond_tap = false
		_drag_pointer_pos = local_pos
		var cap_deps := _collect_upper_contact_chain(hit_capsule.bubble_id)
		hit_capsule.wake()
		hit_capsule.set_dragging(true)
		for dep in cap_deps:
			if is_instance_valid(dep) and not dep.is_dragging and not dep.is_returning:
				dep.wake()
		_wake_unsupported_and_near(hit_capsule.bubble_id, hit_capsule.position, hit_capsule.radius * 4.5)
		_is_board_settled = false
		_settle_timer = 0.0
		player_drag_started.emit()
		var am_c := get_node_or_null("/root/AudioManager")
		if am_c != null:
			am_c.call("play_sfx", "grab")
		var hm_c := get_node_or_null("/root/HapticManager")
		if hm_c != null:
			hm_c.call("pulse_grab")
		return
	if hit_rescue != null:
		if hit == null or rescue_score < word_score:
			if not hit_rescue.is_draggable():
				return
			_dragging_rescue = hit_rescue
			_rescue_drag_pointer_id = pointer_id
			_rescue_drag_start = local_pos
			_rescue_drag_offset = hit_rescue.position - local_pos
			_rescue_origin_pos = hit_rescue.position
			_rescue_moved_beyond_tap = false
			_drag_pointer_pos = local_pos
			var rescue_deps := _collect_upper_contact_chain(hit_rescue.bubble_id)
			hit_rescue.wake()
			hit_rescue.set_dragging(true)
			for dep in rescue_deps:
				if is_instance_valid(dep) and not dep.is_dragging and not dep.is_returning:
					dep.wake()
			_wake_unsupported_and_near(hit_rescue.bubble_id, hit_rescue.position, hit_rescue.radius * 4.5)
			_is_board_settled = false
			_settle_timer = 0.0
			player_drag_started.emit()
			var am_r := get_node_or_null("/root/AudioManager")
			if am_r != null:
				am_r.call("play_sfx", "grab")
			var hm_r := get_node_or_null("/root/HapticManager")
			if hm_r != null:
				hm_r.call("pulse_grab")
			return
	if hit == null:
		_tap_selected_id = -1
		return
	if hit.is_returning or hit.is_transforming:
		return
	if hit.is_scrambled:
		var u_res: Dictionary = MergeRuleEngine.unscramble_bubble(board, hit.bubble_id)
		board = u_res["board"]
		_sync_entity(hit.bubble_id)
	if not hit.is_draggable():
		hit.play_error_flash()
		var am_dis := get_node_or_null("/root/AudioManager")
		if am_dis != null:
			am_dis.call("play_sfx", "ui_disabled")
		return

	drag_session = DragSession.capture(hit, local_pos, pointer_id)
	_drag_pointer_pos = local_pos
	var chain_dependents := _collect_upper_contact_chain(hit.bubble_id)
	hit.wake()
	hit.set_dragging(true)
	for dep in chain_dependents:
		if is_instance_valid(dep) and not dep.is_dragging and not dep.is_returning:
			dep.wake()
	_wake_unsupported_and_near(hit.bubble_id, hit.position, hit.radius * 4.5)
	_is_board_settled = false
	_settle_timer = 0.0
	player_drag_started.emit()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "grab")
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_grab")


func _move_pointer(screen_pos: Vector2, pointer_id: int = -1) -> void:
	if _dragging_capsule != null:
		if pointer_id != _capsule_drag_pointer_id:
			return
		_drag_pointer_pos = to_local(screen_pos)
		if not _capsule_moved_beyond_tap and _capsule_drag_start.distance_to(_drag_pointer_pos) >= AnimationConfig.DRAG_MIN_DISTANCE:
			_capsule_moved_beyond_tap = true
		return
	if _dragging_rescue != null:
		if pointer_id != _rescue_drag_pointer_id:
			return
		_drag_pointer_pos = to_local(screen_pos)
		if not _rescue_moved_beyond_tap and _rescue_drag_start.distance_to(_drag_pointer_pos) >= AnimationConfig.DRAG_MIN_DISTANCE:
			_rescue_moved_beyond_tap = true
		return
	if drag_session == null or drag_session.pointer_id != pointer_id:
		return
	_drag_pointer_pos = to_local(screen_pos)
	if not drag_session.moved_beyond_tap and drag_session.drag_start_pos.distance_to(_drag_pointer_pos) >= AnimationConfig.DRAG_MIN_DISTANCE:
		drag_session.moved_beyond_tap = true
		drag_session.transition_to(DragSession.State.DRAGGING)
	_update_hover_target()


func _end_pointer(screen_pos: Vector2, pointer_id: int = -1) -> void:
	if _dragging_capsule != null:
		if pointer_id != _capsule_drag_pointer_id:
			return
		var c_ent: MysteryCapsuleEntity = _dragging_capsule
		var c_orig := _capsule_origin_pos
		var c_off := _capsule_drag_offset
		var c_start := _capsule_drag_start
		var c_moved := _capsule_moved_beyond_tap
		_dragging_capsule = null
		_capsule_drag_pointer_id = -1
		_capsule_moved_beyond_tap = false
		if not is_instance_valid(c_ent) or c_ent.opened:
			player_drag_finished.emit()
			return
		var lpos_c := to_local(screen_pos)
		_drag_pointer_pos = lpos_c
		if not c_moved and c_start.distance_to(lpos_c) < AnimationConfig.DRAG_MIN_DISTANCE:
			c_ent.play_nudge_bounce()
			c_ent.release_free(Vector2.ZERO)
			_wake_unsupported_and_near(c_ent.bubble_id, c_ent.position, c_ent.radius * 3.5)
			capsule_merge_rejected.emit(c_ent.remaining_count)
			player_drag_finished.emit()
			return
		var zone_c := play_bounds.grow_individual(24.0, 44.0, 24.0, 12.0)
		if not zone_c.has_point(lpos_c):
			_return_capsule_bubble(c_ent, c_orig, AnimationConfig.CANCEL_RETURN_TIME)
			player_drag_finished.emit()
			return
		var rel_center_c := _clamp_drag_center(c_ent.radius, c_off, lpos_c)
		var overlap_word_c := _pick_word_overlapping_rescue(rel_center_c, c_ent.radius)
		if overlap_word_c != null:
			c_ent.play_rejected_shake()
			overlap_word_c.play_error_flash()
			var am_cw := get_node_or_null("/root/AudioManager")
			if am_cw != null:
				am_cw.call("play_sfx", "ui_disabled")
			capsule_merge_rejected.emit(c_ent.remaining_count)
			_return_capsule_bubble(c_ent, c_orig, AnimationConfig.INVALID_RETURN_TIME)
			player_drag_finished.emit()
			return
		var safe_c := _resolve_free_release_pos(rel_center_c, c_ent)
		var c_vel := c_ent.velocity * AnimationConfig.FREE_RELEASE_INHERIT_GAIN
		if c_vel.length() > AnimationConfig.FREE_RELEASE_MAX_SPEED:
			c_vel = c_vel.normalized() * AnimationConfig.FREE_RELEASE_MAX_SPEED
		c_ent.position = safe_c
		c_ent.prev_stable_pos = safe_c
		c_ent.calm_frames = 0
		c_ent.release_free(c_vel)
		c_ent.reset_physics_interpolation()
		_wake_unsupported_and_near(c_ent.bubble_id, safe_c, c_ent.radius * 4.0)
		_is_board_settled = false
		_settle_timer = 0.0
		player_drag_finished.emit()
		return
	if _dragging_rescue != null:
		if pointer_id != _rescue_drag_pointer_id:
			return
		var r_ent: RescueBubbleEntity = _dragging_rescue
		var origin_p := _rescue_origin_pos
		var offset_p := _rescue_drag_offset
		var start_p := _rescue_drag_start
		var moved := _rescue_moved_beyond_tap
		_dragging_rescue = null
		_rescue_drag_pointer_id = -1
		_rescue_moved_beyond_tap = false
		if not is_instance_valid(r_ent) or r_ent.rescued:
			player_drag_finished.emit()
			return
		var lpos := to_local(screen_pos)
		_drag_pointer_pos = lpos
		if not moved and start_p.distance_to(lpos) < AnimationConfig.DRAG_MIN_DISTANCE:
			r_ent.play_nudge_bounce()
			r_ent.release_free(Vector2.ZERO)
			_wake_unsupported_and_near(r_ent.bubble_id, r_ent.position, r_ent.radius * 3.5)
			player_drag_finished.emit()
			return
		var zone_r := play_bounds.grow_individual(24.0, 44.0, 24.0, 12.0)
		if not zone_r.has_point(lpos):
			_return_rescue_bubble(r_ent, origin_p, AnimationConfig.CANCEL_RETURN_TIME)
			player_drag_finished.emit()
			return
		var rel_center_r := _clamp_drag_center(r_ent.radius, offset_p, lpos)
		var overlap_word := _pick_word_overlapping_rescue(rel_center_r, r_ent.radius)
		if overlap_word != null:
			r_ent.play_rejected_shake()
			overlap_word.play_error_flash()
			var am_rw := get_node_or_null("/root/AudioManager")
			if am_rw != null:
				am_rw.call("play_sfx", "ui_disabled")
			rescue_merge_rejected.emit(r_ent.remaining_count)
			_return_rescue_bubble(r_ent, origin_p, AnimationConfig.INVALID_RETURN_TIME)
			player_drag_finished.emit()
			return
		var safe_r := _resolve_free_release_pos(rel_center_r, r_ent)
		var r_vel := r_ent.velocity * AnimationConfig.FREE_RELEASE_INHERIT_GAIN
		if r_vel.length() > AnimationConfig.FREE_RELEASE_MAX_SPEED:
			r_vel = r_vel.normalized() * AnimationConfig.FREE_RELEASE_MAX_SPEED
		r_ent.position = safe_r
		r_ent.prev_stable_pos = safe_r
		r_ent.calm_frames = 0
		r_ent.release_free(r_vel)
		r_ent.reset_physics_interpolation()
		_wake_unsupported_and_near(r_ent.bubble_id, safe_r, r_ent.radius * 4.0)
		_is_board_settled = false
		_settle_timer = 0.0
		player_drag_finished.emit()
		return
	if drag_session == null or drag_session.pointer_id != pointer_id:
		return
	var session := drag_session
	drag_session = null
	_set_hover_target(-1)

	var local_pos: Vector2 = to_local(screen_pos)
	_drag_pointer_pos = local_pos
	var drag_ent: BubbleEntity = _entities.get(session.bubble_id)
	if drag_ent == null or not is_instance_valid(drag_ent):
		player_drag_finished.emit()
		return

	var drag_dist: float = session.drag_start_pos.distance_to(local_pos)

	# Quick tap without drag: playful bounce (or optional tap-assist accessibility)
	if not session.moved_beyond_tap and drag_dist < AnimationConfig.DRAG_MIN_DISTANCE:
		var gm := get_node_or_null("/root/GameManager")
		var tap_assist: bool = bool(gm.call("get_setting", "tap_assist", false)) if gm != null else false
		if tap_assist:
			if _tap_selected_id == -1 or _tap_selected_id == session.bubble_id:
				session.transition_to(DragSession.State.FREE_RELEASED)
				_tap_selected_id = session.bubble_id
				drag_ent.play_nudge_bounce()
				if drag_ent.is_chain_locked():
					var co_tap := drag_ent.get_chain_overlay()
					if co_tap != null:
						co_tap.play_padlock_pulse()
				drag_ent.release_free(Vector2.ZERO)
				_wake_unsupported_and_near(drag_ent.bubble_id, drag_ent.position, drag_ent.radius * 3.5)
				session.transition_to(DragSession.State.IDLE)
			else:
				var prev_id: int = _tap_selected_id
				_tap_selected_id = -1
				var prev_ent: BubbleEntity = _entities.get(prev_id)
				if prev_ent != null and is_instance_valid(prev_ent) and not prev_ent.is_returning and not prev_ent.is_transforming:
					session.transition_to(DragSession.State.VALIDATING_DROP)
					_resolve_drop(session, drag_ent, prev_ent)
				else:
					session.transition_to(DragSession.State.FREE_RELEASED)
					drag_ent.release_free(Vector2.ZERO)
					_wake_unsupported_and_near(drag_ent.bubble_id, drag_ent.position, drag_ent.radius * 3.5)
					session.transition_to(DragSession.State.IDLE)
		else:
			session.transition_to(DragSession.State.FREE_RELEASED)
			drag_ent.play_nudge_bounce()
			if drag_ent.is_chain_locked():
				var co_tap2 := drag_ent.get_chain_overlay()
				if co_tap2 != null:
					co_tap2.play_padlock_pulse()
			drag_ent.release_free(Vector2.ZERO)
			_wake_unsupported_and_near(drag_ent.bubble_id, drag_ent.position, drag_ent.radius * 3.5)
			session.transition_to(DragSession.State.IDLE)
		player_drag_finished.emit()
		return

	_tap_selected_id = -1

	# OUTCOME D: Released clearly outside playable board bounds (e.g., off-screen or over bottom tray)
	var playable_release_zone := play_bounds.grow_individual(24.0, 44.0, 24.0, 12.0)
	if not playable_release_zone.has_point(local_pos):
		session.transition_to(DragSession.State.CANCELLED)
		var am_out := get_node_or_null("/root/AudioManager")
		if am_out != null:
			am_out.call("play_sfx", "deselect")
		_return_bubble(session, drag_ent, AnimationConfig.CANCEL_RETURN_TIME)
		player_drag_finished.emit()
		return

	# Resolve at the final finger position, not the smoothed visual position.
	var release_center: Vector2 = _drag_center(drag_ent, session, local_pos)
	var target: BubbleEntity = _pick_drop_target(drag_ent, release_center)
	var rescue_hit: RescueBubbleEntity = _pick_rescue_overlapping_center(release_center, drag_ent.radius)
	var cap_hit: MysteryCapsuleEntity = _pick_capsule_overlapping_center(release_center, drag_ent.radius)
	if cap_hit != null and (target == null or release_center.distance_to(cap_hit.position) < release_center.distance_to(target.position)) and (rescue_hit == null or release_center.distance_to(cap_hit.position) <= release_center.distance_to(rescue_hit.position)):
		session.transition_to(DragSession.State.REJECTED)
		cap_hit.play_rejected_shake()
		drag_ent.play_error_flash()
		var am_cblk := get_node_or_null("/root/AudioManager")
		if am_cblk != null:
			am_cblk.call("play_sfx", "ui_disabled")
		capsule_merge_rejected.emit(cap_hit.remaining_count)
		_return_bubble(session, drag_ent, AnimationConfig.INVALID_RETURN_TIME)
		player_drag_finished.emit()
		return
	if rescue_hit != null and (target == null or release_center.distance_to(rescue_hit.position) < release_center.distance_to(target.position)):
		session.transition_to(DragSession.State.REJECTED)
		rescue_hit.play_rejected_shake()
		drag_ent.play_error_flash()
		var am_rblk := get_node_or_null("/root/AudioManager")
		if am_rblk != null:
			am_rblk.call("play_sfx", "ui_disabled")
		rescue_merge_rejected.emit(rescue_hit.remaining_count)
		_return_bubble(session, drag_ent, AnimationConfig.INVALID_RETURN_TIME)
		player_drag_finished.emit()
		return
	if target == null or target.bubble_id == session.bubble_id:
		# OUTCOME C: Free release in empty playable space -> restore physics & let gravity take over
		_release_bubble_free(session, drag_ent, release_center)
		player_drag_finished.emit()
		return

	session.transition_to(DragSession.State.VALIDATING_DROP)
	session.drop_target_id = target.bubble_id
	_resolve_drop(session, drag_ent, target)
	player_drag_finished.emit()


func cancel_active_drag(instant: bool = false) -> void:
	_active_touch_index = -1
	_set_hover_target(-1)
	if _dragging_capsule != null:
		var c_ent := _dragging_capsule
		var c_orig := _capsule_origin_pos
		_dragging_capsule = null
		_capsule_drag_pointer_id = -1
		_capsule_moved_beyond_tap = false
		player_drag_finished.emit()
		if is_instance_valid(c_ent):
			if instant:
				var safe_ci := _find_safe_return_pos(c_orig, c_ent)
				c_ent.is_dragging = false
				c_ent.is_returning = false
				c_ent.position = safe_ci
				c_ent.prev_stable_pos = safe_ci
				c_ent.scale = Vector2.ONE
				c_ent.z_index = 2
				c_ent.velocity = Vector2.ZERO
				c_ent.wake()
				_wake_unsupported_and_near(c_ent.bubble_id, safe_ci, c_ent.radius * 3.5)
			else:
				_return_capsule_bubble(c_ent, c_orig, AnimationConfig.CANCEL_RETURN_TIME)
	if _dragging_rescue != null:
		var r_ent := _dragging_rescue
		var r_orig := _rescue_origin_pos
		_dragging_rescue = null
		_rescue_drag_pointer_id = -1
		_rescue_moved_beyond_tap = false
		player_drag_finished.emit()
		if is_instance_valid(r_ent):
			if instant:
				var safe_ri := _find_safe_return_pos(r_orig, r_ent)
				r_ent.is_dragging = false
				r_ent.is_returning = false
				r_ent.position = safe_ri
				r_ent.prev_stable_pos = safe_ri
				r_ent.scale = Vector2.ONE
				r_ent.z_index = 2
				r_ent.velocity = Vector2.ZERO
				r_ent.wake()
				_wake_unsupported_and_near(r_ent.bubble_id, safe_ri, r_ent.radius * 3.5)
			else:
				_return_rescue_bubble(r_ent, r_orig, AnimationConfig.CANCEL_RETURN_TIME)
	if drag_session == null:
		return
	var session := drag_session
	drag_session = null
	player_drag_finished.emit()
	session.transition_to(DragSession.State.CANCELLED)
	var ent: BubbleEntity = _entities.get(session.bubble_id)
	if ent == null or not is_instance_valid(ent):
		return
	if instant:
		var safe_instant: Vector2 = _find_safe_return_pos(session.origin_pos, ent)
		ent.is_dragging = false
		ent.is_returning = false
		ent.position = safe_instant
		ent.prev_stable_pos = safe_instant
		ent.rotation = session.origin_rotation
		ent.scale = session.origin_scale
		ent.z_index = session.origin_z_index
		ent.velocity = Vector2.ZERO
		ent.cancel_active_tweens()
		ent.wake()
		_wake_unsupported_and_near(ent.bubble_id, safe_instant, ent.radius * 3.5)
		session.transition_to(DragSession.State.IDLE)
	else:
		_return_bubble(session, ent, AnimationConfig.CANCEL_RETURN_TIME)


func _cancel_drag() -> void:
	cancel_active_drag(true)


func _update_hover_target() -> void:
	if drag_session == null:
		_set_hover_target(-1)
		return
	var drag_ent: BubbleEntity = _entities.get(drag_session.bubble_id)
	if drag_ent == null:
		_set_hover_target(-1)
		return
	var target: BubbleEntity = _pick_drop_target(drag_ent, _drag_center(drag_ent, drag_session, _drag_pointer_pos))
	var can_hover: bool = target != null and drag_ent.is_interactable() and target.is_interactable()
	var next_id: int = target.bubble_id if can_hover else -1
	_set_hover_target(next_id)


func _clamp_drag_center(ent_radius: float, drag_offset: Vector2, pointer: Vector2) -> Vector2:
	var desired := pointer + drag_offset
	desired.x = clampf(desired.x, play_bounds.position.x + 6.0 + ent_radius * 0.6, play_bounds.end.x - 6.0 - ent_radius * 0.6)
	desired.y = clampf(desired.y, play_bounds.position.y + ent_radius * 0.35, play_bounds.end.y - 4.0 - ent_radius * 0.25)
	return desired


func _drag_center(ent: BubbleEntity, session: DragSession, pointer: Vector2) -> Vector2:
	return _clamp_drag_center(ent.radius, session.drag_offset, pointer)


func _pick_drop_target(drag_ent: BubbleEntity, at: Vector2 = Vector2.INF) -> BubbleEntity:
	var center := drag_ent.position if at == Vector2.INF else at
	var best: BubbleEntity = null
	var best_dist: float = 99999.0
	for id in _entities.keys():
		var bid: int = int(id)
		if bid == drag_ent.bubble_id:
			continue
		var other: BubbleEntity = _entities[bid]
		if not is_instance_valid(other) or other.is_transforming or other.is_returning:
			continue
		var d: float = center.distance_to(other.position)
		var overlap_thresh: float = (drag_ent.radius + other.radius) * 0.88
		if d <= overlap_thresh and d < best_dist:
			best_dist = d
			best = other
	return best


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
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.call("play_sfx", "hover")


func _resolve_drop(session: DragSession, drag_ent: BubbleEntity, target: BubbleEntity) -> void:
	var res: Dictionary = MergeRuleEngine.merge(board, target.bubble_id, drag_ent.bubble_id)
	var events: Array = res["events"]
	if events.is_empty():
		session.transition_to(DragSession.State.CANCELLED)
		_return_bubble(session, drag_ent, AnimationConfig.CANCEL_RETURN_TIME)
		return

	var ev0_type: String = str((events[0] as Dictionary).get("type", ""))
	if ev0_type == "blocked" or ev0_type == "ignored" or ev0_type == "self_drop":
		session.transition_to(DragSession.State.REJECTED)
		if ev0_type == "blocked":
			var ev0: Dictionary = events[0]
			var reason: String = str(ev0.get("reason", ""))
			if reason == "chain_lock":
				var locked_id: int = int(ev0.get("locked_id", -1))
				var rem: int = int(ev0.get("remaining", 1))
				if target.bubble_id == locked_id:
					target.play_chain_lock_rejected()
					drag_ent.play_error_flash()
				else:
					drag_ent.play_chain_lock_rejected()
					target.play_error_flash()
				chain_lock_rejected.emit(rem)
			else:
				target.play_error_flash()
				drag_ent.play_error_flash()
			var am_blk := get_node_or_null("/root/AudioManager")
			if am_blk != null:
				am_blk.call("play_sfx", "ui_disabled")
		_return_bubble(session, drag_ent, AnimationConfig.INVALID_RETURN_TIME)
		return

	if ev0_type == "rejected":
		session.transition_to(DragSession.State.REJECTED)
		board = res["board"]
		target.play_error_flash()
		drag_ent.play_error_flash()
		var am_err := get_node_or_null("/root/AudioManager")
		if am_err != null:
			am_err.call("play_sfx", "error")
		var hm_err := get_node_or_null("/root/HapticManager")
		if hm_err != null:
			hm_err.call("pulse_error")

		var has_failed := false
		var non_fail_events: Array = []
		for ev in events:
			if str((ev as Dictionary)["type"]) == "failed":
				has_failed = true
			else:
				non_fail_events.append(ev)
		_handle_events(non_fail_events)
		merge_rejected.emit("rejected")
		board_changed.emit(board)
		_check_low_moves_audio()
		_return_bubble(session, drag_ent, AnimationConfig.INVALID_RETURN_TIME, has_failed)
		return

	# Valid merge!
	session.transition_to(DragSession.State.MERGING)
	session.slot_reserved = false
	drag_ent.is_dragging = false
	_commit_valid_merge(target.bubble_id, drag_ent.bubble_id, res)
	session.transition_to(DragSession.State.MERGE_COMPLETE)
	session.transition_to(DragSession.State.IDLE)


func _release_bubble_free(session: DragSession, drag_ent: BubbleEntity, release_center: Vector2) -> void:
	session.transition_to(DragSession.State.FREE_RELEASED)
	var final_pos := _resolve_free_release_pos(release_center, drag_ent)
	var rel_vel := drag_ent.velocity * AnimationConfig.FREE_RELEASE_INHERIT_GAIN
	if rel_vel.length() > AnimationConfig.FREE_RELEASE_MAX_SPEED:
		rel_vel = rel_vel.normalized() * AnimationConfig.FREE_RELEASE_MAX_SPEED
	drag_ent.position = final_pos
	drag_ent.prev_stable_pos = final_pos
	drag_ent.calm_frames = 0
	drag_ent.release_free(rel_vel)
	drag_ent.reset_physics_interpolation()
	_wake_unsupported_and_near(drag_ent.bubble_id, final_pos, drag_ent.radius * 4.0)
	_is_board_settled = false
	_settle_timer = 0.0
	if WordObjectProfile.is_rounded_ice_block_active() or WordObjectProfile.is_molten_stone_active() or WordObjectProfile.is_magical_cloud_active():
		var am_rel := get_node_or_null("/root/AudioManager")
		if am_rel != null:
			am_rel.call("play_sfx", "deselect")
	session.transition_to(DragSession.State.IDLE)
	bubble_free_released.emit(drag_ent.bubble_id, final_pos, rel_vel)


func _resolve_free_release_pos(desired: Vector2, ent: Node2D) -> Vector2:
	var er: float = float(ent.get("radius"))
	var ebid: int = int(ent.get("bubble_id"))
	var left_w: float = play_bounds.position.x + 6.0
	var right_w: float = play_bounds.end.x - 6.0
	var top_w: float = play_bounds.position.y + er * 0.45
	var floor_y: float = play_bounds.end.y - 4.0
	var p := Vector2(
		clampf(desired.x, left_w + er, right_w - er),
		clampf(desired.y, top_w, floor_y - er)
	)
	var all_nodes: Array = _get_all_phys_nodes()
	for _pass in 3:
		for other in all_nodes:
			var bid: int = int(other.bubble_id)
			if bid == ebid:
				continue
			if other.is_dragging or other.is_transforming:
				continue
			var diff: Vector2 = p - other.position
			var min_d: float = (er + float(other.radius)) * 0.90
			var dist_sq: float = diff.length_squared()
			if dist_sq < min_d * min_d:
				var dist: float = sqrt(dist_sq)
				var nrm: Vector2 = diff / dist if dist > 0.01 else Vector2.UP
				p += nrm * (min_d - dist + 1.0)
				p.x = clampf(p.x, left_w + er, right_w - er)
				p.y = clampf(p.y, top_w, floor_y - er)
	return p


func _find_safe_return_pos(desired: Vector2, ent: Node2D) -> Vector2:
	var er: float = float(ent.get("radius"))
	var ebid: int = int(ent.get("bubble_id"))
	var left_w: float = play_bounds.position.x + 6.0
	var right_w: float = play_bounds.end.x - 6.0
	var top_w: float = play_bounds.position.y + er * 0.45
	var floor_y: float = play_bounds.end.y - 4.0
	var base := Vector2(
		clampf(desired.x, left_w + er, right_w - er),
		clampf(desired.y, top_w, floor_y - er)
	)
	var all_nodes: Array = _get_all_phys_nodes()
	var occupied_pen := 0.0
	for other in all_nodes:
		var bid: int = int(other.bubble_id)
		if bid == ebid:
			continue
		if other.is_dragging or other.is_transforming:
			continue
		var occupy_thresh: float = (er + float(other.radius)) * 0.68
		var ov: float = occupy_thresh - base.distance_to(other.position)
		if ov > occupied_pen:
			occupied_pen = ov
	if occupied_pen <= 0.0:
		return desired

	# Origin was filled by moving neighbors while dragged; pick closest non-overlapping safe spot
	var best_pos := base
	var best_score := 1e9
	var radii: Array[float] = [24.0, 48.0, 76.0, 108.0, 144.0, 184.0]
	for rad_step in radii:
		for k in 16:
			var ang: float = (float(k) / 16.0) * TAU - PI * 0.5
			var cand := Vector2(
				clampf(base.x + cos(ang) * rad_step, left_w + er, right_w - er),
				clampf(base.y + sin(ang) * rad_step, top_w, floor_y - er)
			)
			var pen := 0.0
			for other in all_nodes:
				var bid: int = int(other.bubble_id)
				if bid == ebid:
					continue
				if other.is_dragging or other.is_transforming:
					continue
				var min_d: float = (er + float(other.radius)) * 0.96
				var d: float = cand.distance_to(other.position)
				if d < min_d:
					pen = maxf(pen, min_d - d)
			var score: float = cand.distance_to(base) + pen * 12.0
			if score < best_score:
				best_score = score
				best_pos = cand
				if pen <= 0.5:
					return best_pos
	return best_pos


func _return_rescue_bubble(r_ent: RescueBubbleEntity, origin_pos: Vector2, duration: float) -> void:
	var return_target := _find_safe_return_pos(origin_pos, r_ent)
	r_ent.play_return_to_pos(return_target, duration, func() -> void:
		if is_instance_valid(r_ent):
			r_ent.prev_stable_pos = r_ent.position
			r_ent.wake()
			_wake_unsupported_and_near(r_ent.bubble_id, r_ent.position, r_ent.radius * 3.5)
	)


func _pick_topmost_rescue(at: Vector2) -> RescueBubbleEntity:
	var best: RescueBubbleEntity = null
	var best_score: float = 999999.0
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if not is_instance_valid(rent) or rent.rescued or rent.is_transforming or rent.is_returning:
			continue
		var dist: float = rent.position.distance_to(at)
		if dist <= rent.radius * 1.06:
			var score: float = dist - float(rent.z_index) * 10.0
			if score < best_score:
				best_score = score
				best = rent
	return best


func _pick_rescue_overlapping_center(center: Vector2, word_radius: float) -> RescueBubbleEntity:
	var best: RescueBubbleEntity = null
	var best_d: float = 999999.0
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if not is_instance_valid(rent) or rent.rescued or rent.is_transforming or rent.is_returning:
			continue
		var d: float = center.distance_to(rent.position)
		if d <= (word_radius + rent.radius) * 0.88 and d < best_d:
			best_d = d
			best = rent
	return best


func _pick_word_overlapping_rescue(center: Vector2, rescue_radius: float) -> BubbleEntity:
	var best: BubbleEntity = null
	var best_d: float = 999999.0
	for id in _entities.keys():
		var other: BubbleEntity = _entities[id]
		if not is_instance_valid(other) or other.is_transforming or other.is_returning:
			continue
		var d: float = center.distance_to(other.position)
		if d <= (rescue_radius + other.radius) * 0.88 and d < best_d:
			best_d = d
			best = other
	return best


func _return_capsule_bubble(c_ent: MysteryCapsuleEntity, origin_pos: Vector2, duration: float) -> void:
	var return_target := _find_safe_return_pos(origin_pos, c_ent)
	c_ent.play_return_to_pos(return_target, duration, func() -> void:
		if is_instance_valid(c_ent):
			c_ent.prev_stable_pos = c_ent.position
			c_ent.wake()
			_wake_unsupported_and_near(c_ent.bubble_id, c_ent.position, c_ent.radius * 3.5)
	)


func _pick_topmost_capsule(at: Vector2) -> MysteryCapsuleEntity:
	var best: MysteryCapsuleEntity = null
	var best_score: float = 999999.0
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if not is_instance_valid(cent) or cent.opened or cent.is_transforming or cent.is_returning:
			continue
		var dist: float = cent.position.distance_to(at)
		if dist <= cent.radius * 1.06:
			var score: float = dist - float(cent.z_index) * 10.0
			if score < best_score:
				best_score = score
				best = cent
	return best


func _pick_capsule_overlapping_center(center: Vector2, word_radius: float) -> MysteryCapsuleEntity:
	var best: MysteryCapsuleEntity = null
	var best_d: float = 999999.0
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if not is_instance_valid(cent) or cent.opened or cent.is_transforming or cent.is_returning:
			continue
		var d: float = center.distance_to(cent.position)
		if d <= (word_radius + cent.radius) * 0.88 and d < best_d:
			best_d = d
			best = cent
	return best


func _return_bubble(session: DragSession, drag_ent: BubbleEntity, duration: float, emit_fail_after: bool = false) -> void:
	session.transition_to(DragSession.State.RETURNING_TO_ORIGIN)
	_returning_slots[session.bubble_id] = true
	var return_target: Vector2 = _find_safe_return_pos(session.origin_pos, drag_ent)
	drag_ent.play_return_to_pos(return_target, session, duration, func() -> void:
		_returning_slots.erase(session.bubble_id)
		session.transition_to(DragSession.State.IDLE)
		var landed := drag_ent.position if is_instance_valid(drag_ent) else return_target
		if is_instance_valid(drag_ent):
			drag_ent.prev_stable_pos = landed
			drag_ent.wake()
			_wake_unsupported_and_near(drag_ent.bubble_id, landed, drag_ent.radius * 3.5)
		bubble_returned.emit(session.bubble_id, session.origin_pos, landed)
		if emit_fail_after and not board.is_empty():
			level_failed.emit()
	)


func _attempt_merge(keep_id: int, drop_id: int) -> void:
	var res: Dictionary = MergeRuleEngine.merge(board, keep_id, drop_id)
	var events: Array = res["events"]
	if events.is_empty():
		return
	var ev0_type: String = str((events[0] as Dictionary).get("type", ""))
	if ev0_type == "rejected" or ev0_type == "blocked":
		board = res["board"]
		var keep_ent: BubbleEntity = _entities.get(keep_id)
		var drop_ent: BubbleEntity = _entities.get(drop_id)
		if keep_ent != null:
			_play_object_rejection_fx(keep_ent)
		if drop_ent != null:
			_play_object_rejection_fx(drop_ent)
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("play_sfx", "error" if ev0_type == "rejected" else "ui_disabled")
		var hm := get_node_or_null("/root/HapticManager")
		if hm != null:
			hm.call("pulse_error")
		_handle_events(events)
		merge_rejected.emit(ev0_type)
		board_changed.emit(board)
		_check_low_moves_audio()
		return
	_commit_valid_merge(keep_id, drop_id, res)


func _commit_valid_merge(keep_id: int, drop_id: int, res: Dictionary) -> void:
	var events: Array = res["events"]
	board = res["board"]
	_clear_hints()
	var keep_node: BubbleEntity = _entities.get(keep_id)
	var drop_node: BubbleEntity = _entities.get(drop_id)
	var prev_stage_f: float = clampf(float(maxi(keep_node.words.size(), 1)), 1.0, 4.0) if keep_node != null else 1.0
	var drop_shape: int = drop_node.get_ice_shape() if drop_node != null else int(_ice_shape_map.get(drop_id, 0))
	var drop_cloud_shape: int = drop_node.get_cloud_shape() if drop_node != null else int(_cloud_shape_map.get(drop_id, 0))
	var fusion_dir: Vector2 = (drop_node.position - keep_node.position).normalized() if (drop_node != null and keep_node != null and drop_node.position.distance_squared_to(keep_node.position) > 1.0) else Vector2.RIGHT
	var handoffs: Array[Dictionary] = []
	if drop_node != null and keep_node != null:
		handoffs = drop_node.capture_word_handoffs_into(keep_node)
		# Transfer word ownership immediately so drop_node never duplicates text over keep_node
		drop_node.hide_words_immediately()
		_entities.erase(drop_id)
		drop_node.z_index = 46
		var tw := create_tween().set_parallel(true)
		tw.tween_property(drop_node, "position", keep_node.position, AnimationConfig.MERGE_CONVERGE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(drop_node, "scale", Vector2(0.54, 0.54), AnimationConfig.MERGE_CONVERGE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(drop_node, "modulate:a", 0.0, AnimationConfig.MERGE_CONVERGE_TIME * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(drop_node.queue_free)
	else:
		_remove_entity(drop_id)

	var keep_data: Dictionary = _find_bubble_data(keep_id)
	if not keep_data.is_empty() and keep_node != null and is_instance_valid(keep_node):
		var spec: Dictionary = board["sets"].get(str(keep_data["set_id"]), {})
		keep_node.merge_from_data(keep_data, spec, _base_bubble_radius, handoffs)
	else:
		_sync_entity(keep_id)
	var is_green_partial := false
	if keep_node != null:
		keep_node.play_merge_punch()
		var next_stage_f := 4.0 if (keep_node.form == "category_pop" or keep_node.form == "subcat_transform") else clampf(float(maxi(keep_node.words.size(), 1)), 1.0, 4.0)
		if WordObjectProfile.is_rounded_ice_block_active():
			keep_node.play_ice_shape_fusion(drop_shape, fusion_dir, prev_stage_f, next_stage_f)
		elif WordObjectProfile.is_magical_cloud_active():
			keep_node.play_cloud_shape_fusion(drop_cloud_shape, fusion_dir, prev_stage_f, next_stage_f)
		is_green_partial = keep_node.form == "stack" and keep_node.words.size() >= keep_node.required_size - 1
		var spark_col := Color(0.45, 1.0, 0.68) if is_green_partial else Color(0.88, 0.72, 1.0)
		_play_object_merge_fx(keep_node, spark_col)
		_push_neighbors(keep_id, keep_node.position, keep_node.radius * 2.5, 90.0)
		_wake_all_active()
		_is_board_settled = false
		_settle_timer = 0.0

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if WordObjectProfile.is_rounded_ice_block_active():
			var merged_wc: int = keep_node.words.size() if keep_node != null else 2
			var req_sz: int = keep_node.required_size if keep_node != null else 4
			var step_ice: int = int(board.get("streak", 1))
			if step_ice == 0:
				step_ice = int(board.get("streak_required", 5))
			am.call("play_ice_merge_stage", merged_wc, req_sz, step_ice)
		elif WordObjectProfile.is_molten_stone_active():
			var merged_wc_s: int = keep_node.words.size() if keep_node != null else 2
			var req_sz_s: int = keep_node.required_size if keep_node != null else 4
			var step_st: int = int(board.get("streak", 1))
			if step_st == 0:
				step_st = int(board.get("streak_required", 5))
			am.call("play_stone_merge_stage", merged_wc_s, req_sz_s, step_st)
		elif WordObjectProfile.is_magical_cloud_active():
			var merged_wc_c: int = keep_node.words.size() if keep_node != null else 2
			var req_sz_c: int = keep_node.required_size if keep_node != null else 4
			var step_c: int = int(board.get("streak", 1))
			if step_c == 0:
				step_c = int(board.get("streak_required", 5))
			am.call("play_cloud_merge_stage", merged_wc_c, req_sz_c, step_c)
		elif is_green_partial:
			am.call("play_sfx", "partial_green")
		else:
			var step: int = int(board.get("streak", 1))
			if step == 0:
				step = int(board.get("streak_required", 5))
			am.call("play_merge_streak", step)
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_merge")

	tutorial_step_advanced.emit("merged")
	merge_succeeded.emit(keep_id, drop_id)
	_handle_events(events)
	board_changed.emit(board)
	_check_low_moves_audio()


func _check_low_moves_audio() -> void:
	if _low_moves_warned or str(board.get("status", "")) != "playing":
		return
	var moves_left: int = int(board.get("moves", 0))
	if moves_left > 0 and moves_left <= 5:
		_low_moves_warned = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("play_sfx", "low_moves")


func _handle_events(events: Array, origin_pos: Vector2 = Vector2.INF) -> void:
	var chain_handled_ids := {}
	for ev in events:
		var event: Dictionary = ev
		var kind: String = str(event["type"])
		if kind == "chain_lock_decremented":
			var bid_c: int = int(event["id"])
			chain_handled_ids[bid_c] = true
			var from_c: int = int(event["from_count"])
			var to_c: int = int(event["to_count"])
			var ent_c: BubbleEntity = _entities.get(bid_c)
			if ent_c != null and is_instance_valid(ent_c):
				ent_c.chain_lock_count = to_c
				var src_p: Vector2 = origin_pos if origin_pos != Vector2.INF else play_bounds.get_center()
				var gen_lvl := level_index
				particles.spawn_chain_energy_trail(src_p, ent_c, ParticleManager.active_kingdom, func() -> void:
					if not is_instance_valid(self) or level_index != gen_lvl or not is_instance_valid(ent_c):
						return
					var am_c := get_node_or_null("/root/AudioManager")
					if am_c != null:
						am_c.call("play_sfx", "booster" if to_c == 0 else "coin")
					if to_c == 0:
						particles.spawn_chain_break(ent_c.position, ent_c.radius, ParticleManager.active_kingdom)
						ent_c.play_chain_countdown(from_c, 0, func() -> void:
							if is_instance_valid(self) and is_instance_valid(ent_c):
								_wake_all_active()
						)
						chain_lock_unlocked.emit(bid_c)
					else:
						particles.spawn_chain_crack(ent_c.position, ParticleManager.active_kingdom)
						ent_c.play_chain_countdown(from_c, to_c)
				)
			elif to_c == 0:
				chain_lock_unlocked.emit(bid_c)

	var saw_rescue_break := false
	for ev_r in events:
		var er_dict: Dictionary = ev_r
		var rkind: String = str(er_dict["type"])
		if rkind == "rescue_decremented" or rkind == "animal_rescued":
			var r_tid: String = str(er_dict.get("target_id", er_dict.get("id", "rescue_1")))
			var from_rc: int = int(er_dict.get("from_count", 1))
			var to_rc: int = int(er_dict.get("to_count", 0))
			var req_rc: int = int(er_dict.get("required", maxi(from_rc, 1)))
			var r_ent: RescueBubbleEntity = _rescue_entities.get(r_tid)
			if r_ent != null and is_instance_valid(r_ent):
				var r_name: String = r_ent.mascot_name
				var r_mid: String = r_ent.mascot_id
				var src_pr: Vector2 = origin_pos if origin_pos != Vector2.INF else play_bounds.get_center()
				var gen_rlvl := level_index
				req_rc = maxi(r_ent.required_count, req_rc)
				r_ent.remaining_count = to_rc
				if to_rc <= 0:
					saw_rescue_break = true
					r_ent.rescued = true
					r_ent.is_transforming = true
					_active_rescue_anims += 1
				particles.spawn_chain_energy_trail(src_pr, r_ent, ParticleManager.active_kingdom, func() -> void:
					if not is_instance_valid(self) or level_index != gen_rlvl:
						if to_rc <= 0:
							_active_rescue_anims = maxi(_active_rescue_anims - 1, 0)
						return
					if not is_instance_valid(r_ent):
						if to_rc <= 0:
							_active_rescue_anims = maxi(_active_rescue_anims - 1, 0)
						return
					var am_re := get_node_or_null("/root/AudioManager")
					if to_rc > 0:
						if am_re != null:
							am_re.call("play_sfx", "coin")
						particles.spawn_chain_crack(r_ent.position, ParticleManager.active_kingdom)
						r_ent.play_countdown_step(from_rc, to_rc)
						rescue_countdown_stepped.emit(r_tid, r_name, to_rc, req_rc)
					else:
						if am_re != null:
							am_re.call("play_sfx", "booster")
						var safe_exit := Vector2(play_bounds.get_center().x, maxf(play_bounds.position.y - 44.0, r_ent.position.y - 190.0))
						animal_rescued.emit(r_tid, r_mid, r_name)
						rescue_countdown_stepped.emit(r_tid, r_name, 0, req_rc)
						r_ent.play_rescue_escape(particles, safe_exit, func() -> void:
							_active_rescue_anims = maxi(_active_rescue_anims - 1, 0)
							if is_instance_valid(self):
								_rescue_entities.erase(r_tid)
								_wake_all_active()
						)
				)
			elif to_rc <= 0:
				var fallback_mid := str(er_dict.get("mascot_id", MascotCatalog.DEFAULT_MASCOT_ID))
				if fallback_mid == "":
					fallback_mid = MascotCatalog.DEFAULT_MASCOT_ID
				var fallback_name := str(MascotCatalog.get_mascot(fallback_mid).get("name", "Baby Animal"))
				animal_rescued.emit(r_tid, fallback_mid, fallback_name)

	var saw_capsule_open := false
	for ev_c in events:
		var ec_dict: Dictionary = ev_c
		var ckind: String = str(ec_dict["type"])
		if ckind == "capsule_decremented" or ckind == "capsule_opened":
			var cap_id: String = str(ec_dict.get("capsule_id", ""))
			var from_cc: int = int(ec_dict.get("from_count", 1))
			var to_cc: int = int(ec_dict.get("to_count", 0))
			var req_cc: int = int(ec_dict.get("required", maxi(from_cc, 1)))
			var rel_bids: Array = ec_dict.get("bubble_ids", [])
			var c_ent: MysteryCapsuleEntity = _capsule_entities.get(cap_id)
			if c_ent != null and is_instance_valid(c_ent):
				var src_pc: Vector2 = origin_pos if origin_pos != Vector2.INF else play_bounds.get_center()
				var gen_clvl := level_index
				req_cc = maxi(c_ent.required_count, req_cc)
				c_ent.remaining_count = to_cc
				if to_cc <= 0:
					saw_capsule_open = true
					c_ent.opened = true
					c_ent.is_transforming = true
					_active_capsule_anims += 1
				particles.spawn_chain_energy_trail(src_pc, c_ent, c_ent.kingdom_name, func() -> void:
					if not is_instance_valid(self) or level_index != gen_clvl:
						if to_cc <= 0:
							_active_capsule_anims = maxi(_active_capsule_anims - 1, 0)
						return
					if not is_instance_valid(c_ent):
						if to_cc <= 0:
							_active_capsule_anims = maxi(_active_capsule_anims - 1, 0)
						return
					var am_ce := get_node_or_null("/root/AudioManager")
					if to_cc > 0:
						if am_ce != null:
							am_ce.call("play_sfx", "coin")
						particles.spawn_capsule_tick(c_ent.position, c_ent.kingdom_name)
						c_ent.play_countdown_step(from_cc, to_cc)
						capsule_countdown_stepped.emit(cap_id, to_cc, req_cc)
					else:
						if am_ce != null:
							am_ce.call("play_sfx", "booster")
						var rel_origin := c_ent.position
						var rel_rad := c_ent.radius
						_capsule_entities.erase(cap_id)
						c_ent.play_open_sequence(particles, func() -> void:
							if is_instance_valid(self) and level_index == gen_clvl:
								_spawn_released_capsule_words(rel_origin, rel_rad, rel_bids)
								capsule_opened.emit(cap_id, rel_bids.size())
								capsule_countdown_stepped.emit(cap_id, 0, req_cc)
								tutorial_step_advanced.emit("capsule_opened")
						, func() -> void:
							_active_capsule_anims = maxi(_active_capsule_anims - 1, 0)
							if is_instance_valid(self):
								_wake_all_active()
						)
				)
			elif to_cc <= 0 and not rel_bids.is_empty():
				_spawn_released_capsule_words(play_bounds.get_center(), _base_bubble_radius * 1.18, rel_bids)
				capsule_opened.emit(cap_id, rel_bids.size())
				capsule_countdown_stepped.emit(cap_id, 0, req_cc)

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
			var uid_m: int = int(event["id"])
			if not chain_handled_ids.has(uid_m):
				_sync_entity(uid_m)
		elif kind == "failed":
			level_failed.emit()
		elif kind == "won":
			var won_coin: int = int(board.get("coin_reward", 50))
			if saw_rescue_break or saw_capsule_open:
				var win_lvl := level_index
				get_tree().create_timer(0.75).timeout.connect(func() -> void:
					if is_instance_valid(self) and level_index == win_lvl and not board.is_empty():
						level_won.emit(won_coin)
				)
			else:
				level_won.emit(won_coin)


func _begin_category_sequence(event: Dictionary) -> void:
	var bid: int = int(event["id"])
	var my_lvl := level_index
	_active_cat_anims += 1
	_is_board_settled = false
	_settle_timer = 0.0
	category_sequence_started.emit(str(event.get("title", "")))
	var is_subcat: bool = bool(event.get("is_subcategory", false))
	var display_title: String = str(event["spawn_word"]) if is_subcat else str(event["title"])
	var node: BubbleEntity = _entities.get(bid)
	if node != null:
		node.play_category_transform(display_title)
		particles.spawn_sparkle_burst(node.position, Color(0.55, 0.94, 1.0), 14)

	var hold: float = AnimationConfig.SUBCAT_HOLD_TIME if is_subcat else (AnimationConfig.CAT_WORDS_FADE_TIME + AnimationConfig.CAT_HOLD_TIME)
	if not is_subcat and WordObjectProfile.is_rounded_ice_block_active():
		var pre_crack_wait: float = hold * 0.56
		await get_tree().create_timer(pre_crack_wait).timeout
		if not is_instance_valid(self) or board.is_empty() or level_index != my_lvl:
			_active_cat_anims = maxi(_active_cat_anims - 1, 0)
			return
		var crack_ent: BubbleEntity = _entities.get(bid)
		if crack_ent != null and is_instance_valid(crack_ent):
			particles.spawn_ice_crack_sparks(crack_ent.position, crack_ent.radius)
		var am_crack := get_node_or_null("/root/AudioManager")
		if am_crack != null:
			am_crack.call("play_ice_crack")
		await get_tree().create_timer(maxf(hold - pre_crack_wait, 0.04)).timeout
	elif not is_subcat and WordObjectProfile.is_molten_stone_active():
		# Synchronize volcanic cracking sound cleanly with shatter_progress fracture spread without changing visuals/timing
		var pre_stone_wait: float = hold * 0.34
		await get_tree().create_timer(pre_stone_wait).timeout
		if not is_instance_valid(self) or board.is_empty() or level_index != my_lvl:
			_active_cat_anims = maxi(_active_cat_anims - 1, 0)
			return
		var am_scrack := get_node_or_null("/root/AudioManager")
		if am_scrack != null:
			am_scrack.call("play_stone_crack")
		await get_tree().create_timer(maxf(hold - pre_stone_wait, 0.04)).timeout
	else:
		await get_tree().create_timer(hold).timeout
	if not is_instance_valid(self) or board.is_empty() or level_index != my_lvl:
		_active_cat_anims = maxi(_active_cat_anims - 1, 0)
		return

	var pop_pos: Vector2 = play_bounds.get_center()
	var pop_radius: float = _base_bubble_radius * 1.36
	node = _entities.get(bid)
	if node != null and is_instance_valid(node):
		pop_pos = node.position
		pop_radius = node.radius
		if is_subcat:
			var tw := create_tween()
			tw.tween_property(node, "scale", Vector2(0.85, 0.85), AnimationConfig.SUBCAT_SHRINK_TIME * 0.5)
			tw.tween_property(node, "scale", Vector2.ONE, AnimationConfig.SUBCAT_SHRINK_TIME * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await tw.finished
		else:
			var ptw: Tween = node.play_pop_shrink()
			await ptw.finished

	_active_cat_anims = maxi(_active_cat_anims - 1, 0)
	if not is_instance_valid(self) or board.is_empty() or level_index != my_lvl:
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
		if WordObjectProfile.is_molten_stone_active():
			particles.spawn_stone_shatter(pop_pos, pop_radius)
		elif WordObjectProfile.is_ocean_pearl_active():
			particles.spawn_pearl_shatter(pop_pos, pop_radius)
		elif WordObjectProfile.is_rounded_ice_block_active():
			particles.spawn_ice_shatter(pop_pos, pop_radius)
		elif WordObjectProfile.is_magical_cloud_active():
			particles.spawn_cloud_dissolve(pop_pos, pop_radius)
		else:
			particles.spawn_sparkle_burst(pop_pos, Color(0.55, 0.94, 1.0), 16)
			particles.spawn_bubble_fountain(pop_pos, 32)

	# Removing/popping a category opens space anywhere in the pile: wake all non-floor-rooted bubbles cleanly
	_wake_all_active()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "subcat_transform" if is_subcat else "pop")
	var hm := get_node_or_null("/root/HapticManager")
	if hm != null:
		hm.call("pulse_pop")

	category_popped.emit(str(event["title"]), pop_pos)
	tutorial_step_advanced.emit("popped")
	_handle_events(pop_res["events"], pop_pos)
	board_changed.emit(board)


func _spawn_wave_views(bubble_ids: Array) -> void:
	if bubble_ids.is_empty():
		return
	_is_board_settled = false
	_settle_timer = 0.0
	var am := get_node_or_null("/root/AudioManager")
	if am != null and bubble_ids.size() > 1:
		am.call("play_sfx", "wave")

	# Ensure incoming wave enters smoothly from above y = 0 behind HUD & never overlaps airborne bubbles
	var base_top_y: float = -_base_bubble_radius * 0.65
	for id in _entities.keys():
		var existing: BubbleEntity = _entities[id]
		if is_instance_valid(existing) and existing.position.y < play_bounds.position.y + _base_bubble_radius * 1.4:
			base_top_y = minf(base_top_y, existing.position.y - _base_bubble_radius * 2.2)

	var total_n: int = bubble_ids.size()
	var center_x: float = play_bounds.position.x + play_bounds.size.x * 0.50
	var min_x: float = play_bounds.position.x + _base_bubble_radius * 1.04
	var max_x: float = play_bounds.end.x - _base_bubble_radius * 1.04
	var min_sep: float = _base_bubble_radius * 2.06

	# Organic compact cluster geometry adapting column span to board density cleanly
	var cluster_cols: int = 2 if total_n <= 4 else (3 if total_n <= 8 else (4 if total_n <= 15 else 5))
	var width_frac: float = 0.50 if total_n <= 4 else (0.76 if total_n <= 11 else 0.88)
	var span_w: float = minf(play_bounds.size.x * width_frac, float(cluster_cols) * _base_bubble_radius * 2.08)
	var placed: Array[Vector2] = []
	var y_scale: float = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)

	for idx in total_n:
		var bid: int = int(bubble_ids[idx])
		var data: Dictionary = _find_bubble_data(bid)
		if data.is_empty():
			continue

		var layer: int = idx / cluster_cols
		var slot: int = idx % cluster_cols
		var row_n: int = mini(cluster_cols, total_n - layer * cluster_cols)
		var row_w: float = span_w * (float(maxi(row_n - 1, 0)) / maxf(float(cluster_cols - 1), 1.0)) if row_n > 1 else 0.0
		var hex_shift: float = (_base_bubble_radius * 0.72) * (1.0 if (layer % 2 == 1) else -0.68)
		var base_x: float = center_x - row_w * 0.5 + (float(slot) * (row_w / maxf(float(row_n - 1), 1.0)) if row_n > 1 else 0.0) + hex_shift
		var jitter_x: float = _rng.randf_range(-_base_bubble_radius * 0.24, _base_bubble_radius * 0.24)
		var spawn_x: float = clampf(base_x + jitter_x, min_x, max_x)
		var spawn_y: float = base_top_y - float(layer) * (_base_bubble_radius * 1.84) - _rng.randf_range(0.0, _base_bubble_radius * 0.34)
		var pos := Vector2(spawn_x, spawn_y)

		# Resolve any accidental cluster overlap strictly upward/horizontally before spawn
		for _try in 8:
			var overlap_found := false
			for prev_p in placed:
				var d_vec := pos - prev_p
				var dist := d_vec.length()
				if dist < min_sep:
					overlap_found = true
					var push_dir := Vector2(_rng.randf_range(-0.4, 0.4), -1.0).normalized() if dist < 1.0 else d_vec / dist
					if push_dir.y > -0.25:
						push_dir.y = -0.6
						push_dir = push_dir.normalized()
					pos += push_dir * (min_sep - dist + 2.0)
					pos.x = clampf(pos.x, min_x, max_x)
			if not overlap_found:
				break

		placed.append(pos)
		_spawn_entity(data, pos)
		var spawned_ent: BubbleEntity = _entities.get(bid)
		if spawned_ent != null:
			var inward: float = clampf((center_x - pos.x) * 0.14, -24.0, 24.0)
			spawned_ent.velocity = Vector2(inward + _rng.randf_range(-14.0, 14.0), _rng.randf_range(185.0, 235.0) * y_scale)
			spawned_ent.prev_stable_pos = pos
			spawned_ent.reset_physics_interpolation()


func _push_neighbors(origin_id: int, origin_pos: Vector2, reach: float, strength: float) -> void:
	for ent in _get_all_phys_nodes():
		if int(ent.bubble_id) == origin_id or ent.is_dragging:
			continue
		var diff: Vector2 = ent.position - origin_pos
		var d: float = diff.length()
		if d > 1.0 and d < reach:
			var falloff: float = 1.0 - d / reach
			ent.velocity += (diff / d) * strength * falloff


func _collect_upper_contact_chain(source_id: int) -> Array:
	var out: Array = []
	var src := _find_phys_node(source_id)
	if src == null or not is_instance_valid(src):
		return out
	var all_nodes: Array = _get_all_phys_nodes()
	var visited: Dictionary = {source_id: true}
	var queue: Array = [src]
	var head := 0
	while head < queue.size():
		var cur = queue[head]
		head += 1
		for cand in all_nodes:
			var bid: int = int(cand.bubble_id)
			if visited.has(bid):
				continue
			var contact_d: float = (float(cur.radius) + float(cand.radius)) * 1.12
			if cand.position.y <= cur.position.y + float(cur.radius) * 0.35 and cand.position.distance_to(cur.position) <= contact_d:
				visited[bid] = true
				out.append(cand)
				queue.append(cand)
	return out


func _wake_unsupported_and_near(exclude_id: int, center: Vector2, reach: float) -> void:
	var nodes: Array = _get_all_phys_nodes()
	var left_w: float = play_bounds.position.x + 6.0
	var right_w: float = play_bounds.end.x - 6.0
	var floor_y: float = play_bounds.end.y - 4.0
	var supported: Dictionary = _compute_supported_graph(nodes, floor_y, left_w, right_w)
	for n in nodes:
		if int(n.bubble_id) == exclude_id or n.is_dragging or n.is_returning or n.is_transforming:
			continue
		if not supported.has(int(n.bubble_id)) or n.position.distance_to(center) <= reach:
			n.wake()


func _wake_near(center: Vector2, reach: float) -> void:
	for ent in _get_all_phys_nodes():
		if ent.is_dragging or ent.is_returning:
			continue
		if ent.position.distance_to(center) <= reach:
			ent.wake()


func _wake_all_active() -> void:
	for ent in _get_all_phys_nodes():
		if not ent.is_dragging and not ent.is_returning:
			ent.wake()


func _compute_supported_graph(nodes: Array, floor_y: float, left_w: float, right_w: float) -> Dictionary:
	# Exact BFS from floor-touching anchors upward through active physical contact normals,
	# including bilateral pockets (left+right lower contacts) and container wall wedges.
	# Guarantee: floating bubbles in empty midair are NEVER marked supported.
	var by_id: Dictionary = {}
	var supported: Dictionary = {}
	var queue: Array[int] = []
	var left_sup: Dictionary = {}
	var right_sup: Dictionary = {}

	for n in nodes:
		var nbid: int = int(n.bubble_id)
		by_id[nbid] = n
		if n.is_dragging or n.is_returning or n.is_transforming or not n.has_entered_board:
			continue
		var nr: float = float(n.radius)
		if n.position.y >= floor_y - nr - 4.0:
			supported[nbid] = true
			queue.append(nbid)
		if n.position.x <= left_w + nr + 3.5:
			left_sup[nbid] = true
		if n.position.x >= right_w - nr - 3.5:
			right_sup[nbid] = true

	var head := 0
	while head < queue.size():
		var cur_id: int = queue[head]
		head += 1
		var supporter = by_id.get(cur_id)
		if supporter == null:
			continue
		for cand in nodes:
			var cbid: int = int(cand.bubble_id)
			if supported.has(cbid):
				continue
			if cand.is_dragging or cand.is_returning or cand.is_transforming or not cand.has_entered_board:
				continue
			var diff: Vector2 = supporter.position - cand.position # points from cand toward supporter
			var contact_dist: float = (float(cand.radius) + float(supporter.radius)) * 1.045
			var dist_sq: float = diff.length_squared()
			if dist_sq <= contact_dist * contact_dist and dist_sq > 0.001:
				var dist: float = sqrt(dist_sq)
				var nx: float = diff.x / dist
				var ny: float = diff.y / dist
				var anchored := ny >= 0.20
				if not anchored and ny >= 0.04:
					if nx < -0.15:
						left_sup[cbid] = true
					elif nx > 0.15:
						right_sup[cbid] = true
					if left_sup.has(cbid) and right_sup.has(cbid):
						anchored = true
				if anchored:
					supported[cbid] = true
					queue.append(cbid)

	return supported


func _clear_rescue_entities() -> void:
	_dragging_rescue = null
	_rescue_drag_pointer_id = -1
	_rescue_moved_beyond_tap = false
	_active_rescue_anims = 0
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent):
			rent.cancel_active_tweens()
			rent.queue_free()
	_rescue_entities.clear()


func _spawn_rescue_views(positions: Dictionary = {}) -> void:
	var rescue: Dictionary = board.get("rescue", {})
	if not bool(rescue.get("enabled", false)):
		return
	var targets: Array = rescue.get("targets", [])
	if targets.is_empty():
		return
	var gm := get_node_or_null("/root/GameManager")
	var theme_id: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var cx: float = play_bounds.get_center().x
	var y_scale: float = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)
	var base_top_y: float = -_base_bubble_radius * 1.9
	var all_existing: Array = _entities.values()

	for i in range(targets.size()):
		var t: Dictionary = targets[i]
		if bool(t.get("rescued", false)):
			continue
		var tid: String = str(t.get("id", "rescue_%d" % (i + 1)))
		var rent := RescueBubbleEntity.new()
		rent.bubble_id = 90001 + i
		rent.z_index = 2
		var p_saved: Variant = positions.get(tid, null)
		var spawn_p: Vector2
		if p_saved is Dictionary:
			spawn_p = Vector2(float(p_saved["x"]), float(p_saved["y"]))
			rent.velocity = Vector2.ZERO
			rent.has_entered_board = true
		else:
			var spread_x: float = (_base_bubble_radius * 1.65) if targets.size() <= 1 else (float(i) - float(targets.size() - 1) * 0.5) * _base_bubble_radius * 2.6
			spawn_p = Vector2(clampf(cx + spread_x, play_bounds.position.x + _base_bubble_radius * 1.4, play_bounds.end.x - _base_bubble_radius * 1.4), base_top_y - float(i) * _base_bubble_radius * 2.4)
			var min_r_sep: float = _base_bubble_radius * 2.35
			for _pass_r in 8:
				var bumped := false
				for eb in all_existing:
					if not is_instance_valid(eb):
						continue
					var dv: Vector2 = spawn_p - eb.position
					var dl: float = dv.length()
					if dl < min_r_sep:
						bumped = true
						var pdir: Vector2 = Vector2(0.0, -1.0) if dl < 1.0 else (dv / dl)
						if pdir.y > -0.35:
							pdir.y = -0.75
							pdir = pdir.normalized()
						spawn_p += pdir * (min_r_sep - dl + 2.0)
						spawn_p.x = clampf(spawn_p.x, play_bounds.position.x + _base_bubble_radius * 1.4, play_bounds.end.x - _base_bubble_radius * 1.4)
				if not bumped:
					break
			rent.velocity = Vector2(_rng.randf_range(-16.0, 16.0), 210.0 * y_scale)
			rent.has_entered_board = false
		rent.position = spawn_p
		rent.prev_stable_pos = spawn_p
		add_child(rent)
		rent.setup(t, _base_bubble_radius, theme_id)
		rent.reset_physics_interpolation()
		_rescue_entities[tid] = rent


func _clear_capsule_entities() -> void:
	_dragging_capsule = null
	_capsule_drag_pointer_id = -1
	_capsule_moved_beyond_tap = false
	_active_capsule_anims = 0
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent):
			cent.cancel_active_tweens()
			cent.queue_free()
	_capsule_entities.clear()


func _spawn_capsule_views(positions: Dictionary = {}) -> void:
	var caps: Array = board.get("capsules", [])
	if caps.is_empty():
		return
	var gm := get_node_or_null("/root/GameManager")
	var theme_id: String = str(gm.call("get_selected_theme")) if gm != null else ThemeCatalog.DEFAULT_THEME_ID
	var cx: float = play_bounds.get_center().x
	var y_scale: float = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)
	var base_top_y: float = -_base_bubble_radius * 2.1

	for i in range(caps.size()):
		var c: Dictionary = caps[i]
		if bool(c.get("opened", false)) or int(c.get("remaining", 0)) <= 0:
			continue
		var cid: String = str(c.get("id", "capsule_%d" % (i + 1)))
		var cent := MysteryCapsuleEntity.new()
		cent.bubble_id = 80001 + i
		cent.z_index = 2
		var p_saved: Variant = positions.get(cid, null)
		var spawn_p: Vector2
		if p_saved is Dictionary:
			spawn_p = Vector2(float(p_saved["x"]), float(p_saved["y"]))
			cent.velocity = Vector2.ZERO
			cent.has_entered_board = true
		else:
			var spread_x: float = (-_base_bubble_radius * 1.55) if caps.size() <= 1 else (float(i) - float(caps.size() - 1) * 0.5) * _base_bubble_radius * 2.5
			spawn_p = Vector2(clampf(cx + spread_x, play_bounds.position.x + _base_bubble_radius * 1.4, play_bounds.end.x - _base_bubble_radius * 1.4), base_top_y - float(i) * _base_bubble_radius * 2.3)
			var min_c_sep: float = _base_bubble_radius * 2.30
			var existing_nodes := _get_all_phys_nodes()
			for _pass_c in 10:
				var bumped_c := false
				for eb in existing_nodes:
					if not is_instance_valid(eb):
						continue
					var dv: Vector2 = spawn_p - eb.position
					var dl: float = dv.length()
					if dl < min_c_sep:
						bumped_c = true
						var pdir: Vector2 = Vector2(0.0, -1.0) if dl < 1.0 else (dv / dl)
						if pdir.y > -0.35:
							pdir.y = -0.75
							pdir = pdir.normalized()
						spawn_p += pdir * (min_c_sep - dl + 2.0)
						spawn_p.x = clampf(spawn_p.x, play_bounds.position.x + _base_bubble_radius * 1.4, play_bounds.end.x - _base_bubble_radius * 1.4)
				if not bumped_c:
					break
			cent.velocity = Vector2(_rng.randf_range(-16.0, 16.0), 205.0 * y_scale)
			cent.has_entered_board = false
		cent.position = spawn_p
		cent.prev_stable_pos = spawn_p
		add_child(cent)
		cent.setup(c, _base_bubble_radius, theme_id)
		cent.reset_physics_interpolation()
		_capsule_entities[cid] = cent


func _spawn_released_capsule_words(origin: Vector2, cap_radius: float, bubble_ids: Array) -> void:
	if bubble_ids.is_empty():
		return
	var total_n: int = bubble_ids.size()
	var left_w: float = play_bounds.position.x + _base_bubble_radius * 1.08
	var right_w: float = play_bounds.end.x - _base_bubble_radius * 1.08
	var top_w: float = play_bounds.position.y + _base_bubble_radius * 1.08
	var bot_w: float = play_bounds.end.y - _base_bubble_radius * 1.08
	var min_sep: float = _base_bubble_radius * 2.08
	var y_scale: float = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)
	var existing_nodes := _get_all_phys_nodes()
	var placed: Array[Vector2] = []

	for idx in range(total_n):
		var bid: int = int(bubble_ids[idx])
		if _entities.has(bid):
			continue
		var data: Dictionary = _find_bubble_data(bid)
		if data.is_empty():
			continue
		var rel_off: float = (float(idx) - float(total_n - 1) * 0.5)
		var fan_ang: float = rel_off * 0.62 - PI * 0.5
		var offset_dist: float = maxf(cap_radius * 0.85, _base_bubble_radius * 1.15)
		var pos := origin + Vector2(cos(fan_ang), sin(fan_ang) * 0.45) * offset_dist
		pos.x = clampf(pos.x, left_w, right_w)
		pos.y = clampf(pos.y, top_w, bot_w)

		for _pass_w in 12:
			var bumped := false
			for prev_p in placed:
				var dv: Vector2 = pos - prev_p
				var dl: float = dv.length()
				if dl < min_sep:
					bumped = true
					var pdir: Vector2 = Vector2(rel_off if absf(rel_off) > 0.05 else 1.0, -0.6).normalized() if dl < 1.0 else (dv / dl)
					pos += pdir * (min_sep - dl + 2.0)
					pos.x = clampf(pos.x, left_w, right_w)
					pos.y = clampf(pos.y, top_w, bot_w)
			for eb in existing_nodes:
				if not is_instance_valid(eb):
					continue
				var dv2: Vector2 = pos - eb.position
				var dl2: float = dv2.length()
				var req_d: float = _base_bubble_radius + float(eb.radius) * 0.96
				if dl2 < req_d:
					bumped = true
					var pdir2: Vector2 = Vector2(0.0, -1.0) if dl2 < 1.0 else (dv2 / dl2)
					pos += pdir2 * (req_d - dl2 + 2.0)
					pos.x = clampf(pos.x, left_w, right_w)
					pos.y = clampf(pos.y, top_w, bot_w)
			if not bumped:
				break

		placed.append(pos)
		_spawn_entity(data, pos)
		var ent: BubbleEntity = _entities.get(bid)
		if ent != null:
			ent.has_entered_board = true
			ent.velocity = Vector2(rel_off * 96.0, -110.0 * y_scale)
			ent.prev_stable_pos = pos
			ent.wake()
			ent.reset_physics_interpolation()
			ent.scale = Vector2(0.35, 0.35)
			var tw := ent.create_tween()
			tw.tween_property(ent, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wake_all_active()
	_is_board_settled = false
	_settle_timer = 0.0


func _get_all_phys_nodes() -> Array:
	var out: Array = []
	for id in _entities.keys():
		var ent: BubbleEntity = _entities[id]
		if is_instance_valid(ent):
			out.append(ent)
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent) and not rent.rescued and not rent.is_transforming:
			out.append(rent)
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened and not cent.is_transforming:
			out.append(cent)
	return out


func _find_phys_node(bid: int) -> Node2D:
	var ent: BubbleEntity = _entities.get(bid)
	if ent != null and is_instance_valid(ent):
		return ent
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent) and not rent.rescued and rent.bubble_id == bid:
			return rent
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened and cent.bubble_id == bid:
			return cent
	return null


func _reset_shape_bags(seed_val: int, lvl_idx: int) -> void:
	_ice_shape_map.clear()
	_ice_shape_bag.clear()
	_ice_shape_bag_idx = 0
	_ice_shape_rng.seed = seed_val * 919 + lvl_idx * 37 + 17
	_cloud_shape_map.clear()
	_cloud_shape_bag.clear()
	_cloud_shape_bag_idx = 0
	_cloud_shape_rng.seed = seed_val * 1237 + lvl_idx * 53 + 29


func _draw_balanced_shape_id(bid: int, shape_map: Dictionary, bag: Array[int], bag_idx_ref: int, rng: RandomNumberGenerator, shape_count: int) -> Array[int]:
	if shape_map.has(bid):
		return [int(shape_map[bid]), bag_idx_ref]
	if bag_idx_ref >= bag.size():
		var last_s: int = bag[-1] if not bag.is_empty() else -1
		bag.clear()
		for s in shape_count:
			bag.append(s)
		for i in range(bag.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: int = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		# Avoid boundary consecutive duplicate across bag refill
		if last_s >= 0 and bag.size() >= 2 and bag[0] == last_s:
			var t0: int = bag[0]
			bag[0] = bag[1]
			bag[1] = t0
		bag_idx_ref = 0
	var picked: int = bag[bag_idx_ref]
	bag_idx_ref += 1
	shape_map[bid] = picked
	return [picked, bag_idx_ref]


func _assign_ice_shape_for_id(bid: int) -> int:
	var res := _draw_balanced_shape_id(bid, _ice_shape_map, _ice_shape_bag, _ice_shape_bag_idx, _ice_shape_rng, BubbleEntity.ICE_SHAPE_COUNT)
	_ice_shape_bag_idx = res[1]
	return res[0]


func _assign_cloud_shape_for_id(bid: int) -> int:
	var res := _draw_balanced_shape_id(bid, _cloud_shape_map, _cloud_shape_bag, _cloud_shape_bag_idx, _cloud_shape_rng, BubbleEntity.CLOUD_SHAPE_COUNT)
	_cloud_shape_bag_idx = res[1]
	return res[0]


func _spawn_entity(data: Dictionary, at: Vector2) -> void:
	var bid: int = int(data["id"])
	var spec: Dictionary = board["sets"].get(str(data["set_id"]), {})
	var ent := BubbleEntity.new()
	ent.set_ice_shape(_assign_ice_shape_for_id(bid))
	ent.set_cloud_shape(_assign_cloud_shape_for_id(bid))
	ent.position = at
	ent.velocity = Vector2(_rng.randf_range(-34.0, 34.0), _rng.randf_range(90.0, 155.0))
	ent.has_entered_board = at.y >= play_bounds.position.y + _base_bubble_radius * 0.72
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
	if _entities.is_empty() and _rescue_entities.is_empty() and _capsule_entities.is_empty():
		return

	var nodes: Array = _get_all_phys_nodes()
	if nodes.is_empty():
		return

	var sub_dt: float = delta / float(AnimationConfig.PHYSICS_SUBSTEPS)
	var left_w: float = play_bounds.position.x + 6.0
	var right_w: float = play_bounds.end.x - 6.0
	var floor_y: float = play_bounds.end.y - 4.0
	var y_scale: float = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)
	var grav_y: float = AnimationConfig.GRAVITY * y_scale

	# Wake any sleeping bubble immediately if its floor-connected support disappeared
	var pre_support: Dictionary = _compute_supported_graph(nodes, floor_y, left_w, right_w)
	for n in nodes:
		if n.is_sleeping and (not pre_support.has(int(n.bubble_id)) or not n.has_entered_board):
			n.wake()

	if debug_physics_draw:
		_debug_contacts.clear()

	var frame_impacts: Dictionary = {}
	var seen_contacts: Dictionary = {}
	var near_contacts: Dictionary = {}

	for _step in AnimationConfig.PHYSICS_SUBSTEPS:
		var pre_solve_y: Dictionary = {}
		for n in nodes:
			if n.is_returning:
				continue
			if n.is_dragging:
				var desired: Vector2
				if n is RescueBubbleEntity:
					if _dragging_rescue != n:
						continue
					desired = _clamp_drag_center(float(n.radius), _rescue_drag_offset, _drag_pointer_pos)
				elif n is MysteryCapsuleEntity:
					if _dragging_capsule != n:
						continue
					desired = _clamp_drag_center(float(n.radius), _capsule_drag_offset, _drag_pointer_pos)
				else:
					if drag_session == null:
						continue
					desired = _drag_center(n, drag_session, _drag_pointer_pos)
				var prev: Vector2 = n.position
				n.position = n.position.lerp(desired, clampf(sub_dt * AnimationConfig.DRAG_FOLLOW_SPEED, 0.0, 1.0))
				n.velocity = (n.position - prev) / maxf(sub_dt, 0.001) * 0.25
				n.has_entered_board = true
				n.wake()
				continue

			if n.is_sleeping:
				continue

			var nbid: int = int(n.bubble_id)
			var nr: float = float(n.radius)
			n.velocity.y += grav_y * sub_dt
			n.velocity.x *= pow(AnimationConfig.AIR_DAMPING, 60.0 * sub_dt)
			n.position += n.velocity * sub_dt

			if not n.has_entered_board and n.position.y >= play_bounds.position.y + nr * 0.72:
				n.has_entered_board = true

			var floor_key: int = -1000000 - nbid
			if n.position.y > floor_y - nr:
				n.position.y = floor_y - nr
				seen_contacts[floor_key] = true
				near_contacts[floor_key] = true
				if n.velocity.y > 0.0:
					var vy_in: float = n.velocity.y
					if vy_in >= AnimationConfig.IMPACT_DEFORM_MIN_SPEED * y_scale and not _contact_gates.has(floor_key):
						_contact_gates[floor_key] = true
						_record_frame_impact(frame_impacts, nbid, Vector2.DOWN, vy_in)
					if vy_in < AnimationConfig.FLOOR_STOP_VY * y_scale:
						n.velocity.y = 0.0
					else:
						n.velocity.y = -vy_in * AnimationConfig.FLOOR_BOUNCE
				n.velocity.x *= 0.94
			elif n.position.y >= floor_y - nr - 2.5:
				near_contacts[floor_key] = true

			var lw_key: int = -2000000 - nbid
			var rw_key: int = -3000000 - nbid
			if n.position.x < left_w + nr:
				n.position.x = left_w + nr
				var vx_l: float = absf(n.velocity.x)
				seen_contacts[lw_key] = true
				near_contacts[lw_key] = true
				if n.velocity.x < 0.0 and vx_l >= AnimationConfig.IMPACT_DEFORM_MIN_SPEED * y_scale and not _contact_gates.has(lw_key):
					_contact_gates[lw_key] = true
					_record_frame_impact(frame_impacts, nbid, Vector2.LEFT, vx_l)
				n.velocity.x = vx_l * AnimationConfig.WALL_BOUNCE
			elif n.position.x <= left_w + nr + 2.5:
				near_contacts[lw_key] = true

			if n.position.x > right_w - nr:
				n.position.x = right_w - nr
				var vx_r: float = absf(n.velocity.x)
				seen_contacts[rw_key] = true
				near_contacts[rw_key] = true
				if n.velocity.x > 0.0 and vx_r >= AnimationConfig.IMPACT_DEFORM_MIN_SPEED * y_scale and not _contact_gates.has(rw_key):
					_contact_gates[rw_key] = true
					_record_frame_impact(frame_impacts, nbid, Vector2.RIGHT, vx_r)
				n.velocity.x = -vx_r * AnimationConfig.WALL_BOUNCE
			elif n.position.x >= right_w - nr - 2.5:
				near_contacts[rw_key] = true

			# Prevent upward bounce behind top HUD only after entering play area
			if n.has_entered_board and n.position.y < play_bounds.position.y + nr and n.velocity.y < 0.0:
				n.position.y = play_bounds.position.y + nr
				n.velocity.y = absf(n.velocity.y) * 0.15

			pre_solve_y[nbid] = n.position.y

		# Mass-weighted soft elastic circle resolution
		var count: int = nodes.size()
		var sub_up_contact: Dictionary = {}
		for i in count:
			var a = nodes[i]
			if a.is_dragging or a.is_returning:
				continue
			var inv_ma: float = 1.0 / float(a.get_mass())
			for j in range(i + 1, count):
				var b = nodes[j]
				if b.is_dragging or b.is_returning:
					continue
				if a.is_sleeping and b.is_sleeping:
					continue
				var pair_key: int = mini(int(a.bubble_id), int(b.bubble_id)) * 100000 + maxi(int(a.bubble_id), int(b.bubble_id))
				var diff: Vector2 = b.position - a.position
				var dist_sq: float = diff.length_squared()
				var min_dist: float = (float(a.radius) + float(b.radius)) * AnimationConfig.SOFT_OVERLAP_FACTOR
				var gate_dist: float = min_dist + 2.5
				if dist_sq < gate_dist * gate_dist:
					near_contacts[pair_key] = true
				if dist_sq < min_dist * min_dist:
					seen_contacts[pair_key] = true
					var dist: float = sqrt(dist_sq)
					var normal: Vector2 = diff / dist if dist > 0.01 else Vector2(0.15, 0.988).normalized()
					var overlap: float = min_dist - dist

					var rel_v: Vector2 = b.velocity - a.velocity
					var vn: float = rel_v.dot(normal)
					if vn < -34.0 * y_scale or overlap > 3.5 or (overlap > 2.4 and vn < -12.0 * y_scale and absf(normal.x) > 0.72 and (a.is_sleeping != b.is_sleeping)):
						a.wake()
						b.wake()

					var inv_mb: float = 1.0 / float(b.get_mass())
					# Floor-braced supporters softly transfer part of downward vertical shock into the floor so falling bubbles rebound naturally
					var a_floor: bool = a.position.y >= floor_y - float(a.radius) - 3.5
					var b_floor: bool = b.position.y >= floor_y - float(b.radius) - 3.5
					var eff_inv_ma: float = 0.0 if a.is_sleeping else (inv_ma * (0.58 if (a_floor and normal.y < -0.25) else 1.0))
					var eff_inv_mb: float = 0.0 if b.is_sleeping else (inv_mb * (0.58 if (b_floor and normal.y > 0.25) else 1.0))
					var inv_sum: float = eff_inv_ma + eff_inv_mb
					if inv_sum <= 0.0001:
						continue
					var share_a: float = eff_inv_ma / inv_sum
					var share_b: float = eff_inv_mb / inv_sum
					var push_vec: Vector2 = normal * (overlap * AnimationConfig.COLLISION_POS_COMPLIANCE)
					a.position -= push_vec * share_a
					b.position += push_vec * share_b
					if normal.y > 0.04 and share_a > 0.0:
						sub_up_contact[int(a.bubble_id)] = true
					if normal.y < -0.04 and share_b > 0.0:
						sub_up_contact[int(b.bubble_id)] = true

					if vn < 0.0:
						var impact_spd: float = -vn
						var rest_ramp: float = clampf((impact_spd - AnimationConfig.RESTITUTION_DEADZONE_VN * y_scale) / (AnimationConfig.RESTITUTION_FULL_VN * y_scale), 0.0, 1.0)
						var rest: float = AnimationConfig.BUBBLE_RESTITUTION * rest_ramp
						var impulse_mag: float = -(1.0 + rest) * vn / inv_sum
						a.velocity -= normal * (impulse_mag * eff_inv_ma)
						b.velocity += normal * (impulse_mag * eff_inv_mb)

						if impact_spd >= AnimationConfig.IMPACT_DEFORM_MIN_SPEED * y_scale and not _contact_gates.has(pair_key):
							_contact_gates[pair_key] = true
							var scale_a: float = clampf(share_a * 1.25 + 0.35, 0.42, 1.0)
							var scale_b: float = clampf(share_b * 1.25 + 0.35, 0.42, 1.0)
							_record_frame_impact(frame_impacts, int(a.bubble_id), normal, impact_spd * scale_a)
							_record_frame_impact(frame_impacts, int(b.bubble_id), -normal, impact_spd * scale_b)

						# Natural lateral deflection when hitting near top-dead-center of a lower sphere
						if absf(normal.x) < 0.24 and vn < -75.0 * y_scale:
							var sign_x: float = -1.0 if (normal.x < -0.02 or (absf(normal.x) <= 0.02 and (int(a.bubble_id) + int(b.bubble_id)) % 2 == 0)) else 1.0
							var lat := Vector2(sign_x, 0.0) * clampf(absf(vn) * 0.16, 20.0, 68.0)
							a.velocity -= lat * share_a
							b.velocity += lat * share_b

					# Dual-regime tangential damping: ultra-low kinetic slip for free sliding, firm resting grip below 24 px/s
					var tangent := Vector2(-normal.y, normal.x)
					var vt: float = rel_v.dot(tangent)
					if absf(vt) > 0.5:
						var damp_rate: float = 6.0 if absf(vt) <= 24.0 * y_scale else AnimationConfig.RELATIVE_SLIDE_DAMPING_RATE
						var slide_damp: float = 1.0 - exp(-damp_rate * sub_dt)
						var fric_impulse: float = -vt * slide_damp / inv_sum
						a.velocity -= tangent * (fric_impulse * eff_inv_ma)
						b.velocity += tangent * (fric_impulse * eff_inv_mb)

					if debug_physics_draw and _step == AnimationConfig.PHYSICS_SUBSTEPS - 1:
						_debug_contacts.append({"a": a.position, "b": b.position, "n": normal})

		# Prevent shallow wedge position-compliance lifts on resting objects from pumping phantom downward gravity velocity
		for n in nodes:
			if n.is_sleeping or n.is_dragging or n.is_returning or not n.is_supported:
				continue
			var nbid_p: int = int(n.bubble_id)
			if sub_up_contact.has(nbid_p) and pre_solve_y.has(nbid_p) and n.position.distance_to(n.prev_stable_pos) <= 0.85 * y_scale:
				var push_dy: float = n.position.y - float(pre_solve_y[nbid_p])
				if push_dy < -0.0005 and n.velocity.y > 0.0 and n.velocity.y < 120.0 * y_scale:
					n.velocity.y = maxf(0.0, n.velocity.y + (push_dy / maxf(sub_dt, 0.0001)) * 0.85)

	# Prune separated contacts (with 2.5px hysteresis) from gate table and dispatch genuine visual/audio impacts
	for g_key in _contact_gates.keys():
		if not near_contacts.has(g_key):
			_contact_gates.erase(g_key)
	var is_ice_active := WordObjectProfile.is_rounded_ice_block_active()
	var is_stone_active := WordObjectProfile.is_molten_stone_active()
	var is_cloud_active := WordObjectProfile.is_magical_cloud_active()
	var max_profile_floor_spd := 0.0
	var max_profile_coll_spd := 0.0
	for imp_id in frame_impacts.keys():
		var ent_imp: Node2D = _find_phys_node(int(imp_id))
		if ent_imp != null and is_instance_valid(ent_imp):
			var d_imp: Dictionary = frame_impacts[imp_id]
			var imp_nrm: Vector2 = d_imp["normal"]
			var unscaled_spd: float = float(d_imp["speed"]) / y_scale
			ent_imp.call("apply_impact_deformation", imp_nrm, unscaled_spd)
			if (is_ice_active or is_stone_active or is_cloud_active) and ent_imp is BubbleEntity:
				var imp_r := float((ent_imp as BubbleEntity).radius)
				if imp_nrm.y > 0.85 and ent_imp.position.y >= floor_y - imp_r - 8.0:
					max_profile_floor_spd = maxf(max_profile_floor_spd, unscaled_spd)
				else:
					max_profile_coll_spd = maxf(max_profile_coll_spd, unscaled_spd)
				if is_ice_active and unscaled_spd >= 135.0:
					particles.spawn_ice_impact_sparkle(ent_imp.position + imp_nrm * (imp_r * 0.72), unscaled_spd)
				elif is_cloud_active and unscaled_spd >= 120.0:
					particles.spawn_cloud_impact_mist(ent_imp.position + imp_nrm * (imp_r * 0.72), unscaled_spd)
	if (is_ice_active or is_stone_active or is_cloud_active) and (max_profile_floor_spd > 0.0 or max_profile_coll_spd > 0.0):
		var am_imp := get_node_or_null("/root/AudioManager")
		if am_imp != null:
			if max_profile_floor_spd > 0.0:
				am_imp.call("play_ice_land" if is_ice_active else ("play_cloud_land" if is_cloud_active else "play_stone_land"), max_profile_floor_spd)
			if max_profile_coll_spd > 0.0:
				am_imp.call("play_ice_collision" if is_ice_active else ("play_cloud_collision" if is_cloud_active else "play_stone_collision"), max_profile_coll_spd)

	# Recompute authoritative floor-rooted support graph AFTER step
	var supported_graph: Dictionary = _compute_supported_graph(nodes, floor_y, left_w, right_w)

	# Enforce non-negotiable invariant: ONLY floor-connected, calm, position-stable bubbles may sleep
	var max_spd: float = 0.0
	var max_strain: float = 0.0
	var all_ready: bool = not nodes.is_empty() and not has_active_animations()
	var all_supported: bool = true
	var all_calm: bool = true
	for n in nodes:
		if n.has_method("get_impact_strain"):
			max_strain = maxf(max_strain, absf(n.get_impact_strain()))
		var has_support: bool = supported_graph.has(int(n.bubble_id))
		n.is_supported = has_support
		if not n.has_entered_board or n.is_dragging or n.is_returning or n.is_transforming:
			all_ready = false
			all_supported = false
			all_calm = false
			n.calm_frames = 0
			n.prev_stable_pos = n.position
			continue

		if not has_support:
			all_supported = false
			all_calm = false
			n.wake()
			n.prev_stable_pos = n.position
			var air_spd: float = n.velocity.length()
			if air_spd > max_spd:
				max_spd = air_spd
			continue

		if n.is_sleeping:
			continue

		var spd: float = n.velocity.length()
		var pos_delta: float = n.position.distance_to(n.prev_stable_pos)
		n.prev_stable_pos = n.position
		if spd > max_spd:
			max_spd = spd
		var is_calm_motion: bool = spd < AnimationConfig.SLEEP_SPEED_THRESHOLD * y_scale and pos_delta <= AnimationConfig.SLEEP_POS_DELTA_MAX * y_scale
		var is_pinched_still: bool = n.is_supported and pos_delta <= 0.065 * y_scale and spd < 85.0 * y_scale
		if is_calm_motion or is_pinched_still:
			n.calm_frames += 1
			if n.calm_frames >= AnimationConfig.SLEEP_CALM_FRAMES:
				n.velocity = Vector2.ZERO
				n.is_sleeping = true
		else:
			n.calm_frames = 0
			n.is_sleeping = false
			all_calm = false

	var settle_limit: float = (28.0 if _is_board_settled else AnimationConfig.SETTLE_SPEED_THRESHOLD) * y_scale
	if all_ready and all_supported and (all_calm or max_spd <= settle_limit) and (_is_board_settled or max_strain < 0.0018):
		_settle_timer += delta
		if not _is_board_settled and _settle_timer >= AnimationConfig.SETTLE_HOLD_SECONDS:
			_is_board_settled = true
			board_settled.emit()
	else:
		_settle_timer = 0.0
		_is_board_settled = false

	if debug_physics_draw:
		queue_redraw()


func _record_frame_impact(impacts: Dictionary, bid: int, normal: Vector2, speed: float) -> void:
	if impacts.has(bid) and float((impacts[bid] as Dictionary)["speed"]) >= speed:
		return
	impacts[bid] = {"normal": normal, "speed": speed}


func _draw() -> void:
	if not debug_physics_draw:
		return
	draw_rect(play_bounds, Color(0.3, 0.9, 1.0, 0.55), false, 2.0)
	for c in _debug_contacts:
		var a: Vector2 = c["a"]
		var b: Vector2 = c["b"]
		var nrm: Vector2 = c["n"]
		draw_line(a, b, Color(1.0, 0.9, 0.2, 0.55), 1.5)
		var mid := (a + b) * 0.5
		draw_line(mid, mid + nrm * 18.0, Color(1.0, 0.35, 0.35, 0.8), 2.0)
	for id in _entities.keys():
		var e: BubbleEntity = _entities[id]
		if not is_instance_valid(e):
			continue
		var col := Color(0.25, 0.95, 0.45, 0.85) if e.is_sleeping else (Color(0.95, 0.85, 0.2, 0.85) if e.is_supported else Color(0.25, 0.75, 1.0, 0.90))
		if e.is_dragging or e.is_returning:
			col = Color(1.0, 0.45, 0.15, 0.95)
		draw_arc(e.position, e.radius, 0.0, TAU, 28, col, 2.0)
		if e.velocity.length() > 5.0:
			draw_line(e.position, e.position + e.velocity * 0.15, Color(1.0, 1.0, 1.0, 0.85), 2.0)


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


func export_board_snapshot() -> Dictionary:
	if board.is_empty():
		return {}
	var snap: Dictionary = MergeRuleEngine.serialize_board(board)
	snap["level_index"] = level_index
	var pos_map := {}
	for id in _entities.keys():
		var e: BubbleEntity = _entities[id]
		if is_instance_valid(e):
			pos_map[str(id)] = {"x": e.position.x, "y": e.position.y}
	snap["positions"] = pos_map
	var rescue_pos_map := {}
	for tid in _rescue_entities.keys():
		var rent: RescueBubbleEntity = _rescue_entities[tid]
		if is_instance_valid(rent) and not rent.rescued:
			rescue_pos_map[str(tid)] = {"x": rent.position.x, "y": rent.position.y}
	snap["rescue_positions"] = rescue_pos_map
	var capsule_pos_map := {}
	for cid in _capsule_entities.keys():
		var cent: MysteryCapsuleEntity = _capsule_entities[cid]
		if is_instance_valid(cent) and not cent.opened:
			capsule_pos_map[str(cid)] = {"x": cent.position.x, "y": cent.position.y}
	snap["capsule_positions"] = capsule_pos_map
	var shapes_save := {}
	for k in _ice_shape_map.keys():
		shapes_save[str(k)] = int(_ice_shape_map[k])
	snap["ice_shapes"] = shapes_save
	var cloud_shapes_save := {}
	for ck in _cloud_shape_map.keys():
		cloud_shapes_save[str(ck)] = int(_cloud_shape_map[ck])
	snap["cloud_shapes"] = cloud_shapes_save
	return snap


func restore_board_snapshot(snap: Dictionary) -> bool:
	if snap.is_empty() or not snap.has("bubbles"):
		return false
	cancel_active_drag(true)
	_returning_slots.clear()
	_tap_selected_id = -1
	_pop_queue.clear()
	_hint_ids.clear()
	_low_moves_warned = false
	_is_board_settled = false
	_settle_timer = 0.0
	_active_cat_anims = 0
	_hammer_anim_busy = false
	cancel_hammer_targeting(true)
	for vfx_n in get_children():
		if vfx_n is MagicHammerVFX:
			vfx_n.queue_free()
	_contact_gates.clear()
	var am_rst := get_node_or_null("/root/AudioManager")
	if am_rst != null:
		am_rst.call("reset_transient_sfx_state")
	_clear_rescue_entities()
	_clear_capsule_entities()
	for id in _entities.keys():
		var node: BubbleEntity = _entities[id]
		if is_instance_valid(node):
			node.cancel_active_tweens()
			node.queue_free()
	_entities.clear()

	level_index = int(snap.get("level_index", maxi(int(snap.get("level_id", 1)) - 1, 0)))
	_rng.seed = int(snap.get("seed", level_index * 97 + 13))
	_reset_shape_bags(int(_rng.seed), level_index)
	var saved_shapes: Variant = snap.get("ice_shapes", {})
	if saved_shapes is Dictionary:
		for sk in (saved_shapes as Dictionary).keys():
			_ice_shape_map[int(sk)] = int((saved_shapes as Dictionary)[sk])
	var saved_cloud_shapes: Variant = snap.get("cloud_shapes", {})
	if saved_cloud_shapes is Dictionary:
		for csk in (saved_cloud_shapes as Dictionary).keys():
			_cloud_shape_map[int(csk)] = int((saved_cloud_shapes as Dictionary)[csk])
	board = MergeRuleEngine.deserialize_board(snap)
	_base_radius_from_width()
	var pos_map: Dictionary = snap.get("positions", {})
	var cx: float = play_bounds.get_center().x
	var cy: float = play_bounds.end.y - _base_bubble_radius * 2.2
	for raw_b in board.get("bubbles", []):
		var bd: Dictionary = raw_b
		var bid: int = int(bd["id"])
		var p_saved: Variant = pos_map.get(str(bid), null)
		var spawn_p := Vector2(float(p_saved["x"]), float(p_saved["y"])) if (p_saved is Dictionary) else Vector2(cx + _rng.randf_range(-80.0, 80.0), cy)
		_spawn_entity(bd, spawn_p)
		var ent_s: BubbleEntity = _entities.get(bid)
		if ent_s != null:
			ent_s.velocity = Vector2.ZERO
			ent_s.has_entered_board = true
	_spawn_rescue_views(snap.get("rescue_positions", {}))
	_spawn_capsule_views(snap.get("capsule_positions", {}))
	board_changed.emit(board)
	return true


func _play_object_merge_fx(keep_node: BubbleEntity, spark_col: Color) -> void:
	if WordObjectProfile.is_molten_stone_active():
		keep_node.play_merge_surge()
		particles.spawn_stone_fusion(keep_node.position, spark_col)
	elif WordObjectProfile.is_ocean_pearl_active():
		keep_node.play_merge_surge()
		particles.spawn_pearl_fusion(keep_node.position, spark_col)
	elif WordObjectProfile.is_rounded_ice_block_active():
		keep_node.play_merge_surge()
		var is_charged := keep_node.form == "stack" and keep_node.words.size() >= keep_node.required_size - 1
		var merged_wc := 4 if (keep_node.form == "category_pop" or keep_node.form == "subcat_transform") else maxi(keep_node.words.size(), 2)
		particles.spawn_ice_fusion(keep_node.position, spark_col, is_charged, merged_wc)
	elif WordObjectProfile.is_magical_cloud_active():
		keep_node.play_merge_surge()
		var is_charged_c := keep_node.form == "stack" and keep_node.words.size() >= keep_node.required_size - 1
		var merged_wc_c := 4 if (keep_node.form == "category_pop" or keep_node.form == "subcat_transform") else maxi(keep_node.words.size(), 2)
		particles.spawn_cloud_fusion(keep_node.position, spark_col, is_charged_c, merged_wc_c)
	else:
		particles.spawn_sparkle_burst(keep_node.position, spark_col, 7)


func _play_object_rejection_fx(ent: BubbleEntity) -> void:
	ent.play_error_flash()
	if WordObjectProfile.is_molten_stone_active():
		particles.spawn_stone_rejection(ent.position)
	elif WordObjectProfile.is_ocean_pearl_active():
		particles.spawn_pearl_rejection(ent.position)
	elif WordObjectProfile.is_rounded_ice_block_active():
		particles.spawn_ice_rejection(ent.position)
	elif WordObjectProfile.is_magical_cloud_active():
		particles.spawn_cloud_rejection(ent.position)
