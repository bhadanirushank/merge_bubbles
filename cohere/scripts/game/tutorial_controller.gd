class_name TutorialController
extends Control

## Reference-driven interactive tutorial & contextual suggestion state machine.
## Drives visual-only GhostBubble proxy + 3D TutorialHand without mutating gameplay state.

enum State {
	WAITING_FOR_BOARD,
	SHOWING_INSTRUCTION,
	SELECTING_VALID_PAIR,
	HAND_ENTERING,
	DEMONSTRATING_PICKUP,
	DEMONSTRATING_DRAG,
	DEMONSTRATING_RELEASE,
	WAITING_FOR_PLAYER,
	PLAYER_INTERACTING,
	WAITING_FOR_MERGE,
	WAITING_FOR_CATEGORY_COMPLETION,
	WAITING_FOR_NEW_WAVE,
	NEXT_TUTORIAL_STEP,
	COMPLETED,
}

const HAND_SCENE := preload("res://scenes/tutorial_hand.tscn")

var state: State = State.COMPLETED

var _board_controller: BoardController
var _hud: GameHUD
var _bg_dim_rect: ColorRect

var _hand: TutorialHand
var _ghost_bubble: BubbleEntity

var _mode: String = "none" # "first_merge" | "contextual_idle" | "none"
var _onboarding_mode: bool = false
var _stage: int = 0 # 0 = initial focus, 1 = post-pop stage 2
var _paused_by_modal: bool = false
var _active: bool = false
var _anim_gen: int = 0
var _idle_elapsed: float = 0.0
var _pending_delay: float = 0.0

var _src_id: int = -1
var _dst_id: int = -1
var _drag_progress: float = 0.0
var _is_dragging_demo: bool = false
var _dim_tween: Tween
var _demo_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60

	_ghost_bubble = BubbleEntity.new()
	_ghost_bubble.name = "TutorialGhostBubble"
	_ghost_bubble.visible = false
	_ghost_bubble.is_visual_proxy = true
	_ghost_bubble.set_physics_process(false)
	_ghost_bubble.z_index = 1
	add_child(_ghost_bubble)

	_hand = HAND_SCENE.instantiate() as TutorialHand
	_hand.name = "TutorialHand"
	_hand.z_index = 2
	add_child(_hand)
	_hand.reset_visual()


func bind(bc: BoardController, hud: GameHUD, bg_dim: ColorRect) -> void:
	_board_controller = bc
	_hud = hud
	_bg_dim_rect = bg_dim
	if _board_controller != null:
		if not _board_controller.board_settled.is_connected(_on_board_settled):
			_board_controller.board_settled.connect(_on_board_settled)
		if not _board_controller.player_drag_started.is_connected(_on_player_drag_started):
			_board_controller.player_drag_started.connect(_on_player_drag_started)
		if not _board_controller.player_drag_finished.is_connected(_on_player_drag_finished):
			_board_controller.player_drag_finished.connect(_on_player_drag_finished)
		if not _board_controller.tutorial_step_advanced.is_connected(_on_tutorial_step_advanced):
			_board_controller.tutorial_step_advanced.connect(_on_tutorial_step_advanced)
		if not _board_controller.category_sequence_started.is_connected(_on_category_sequence_started):
			_board_controller.category_sequence_started.connect(_on_category_sequence_started)
		if not _board_controller.level_won.is_connected(_on_level_ended):
			_board_controller.level_won.connect(_on_level_ended)
		if not _board_controller.level_failed.is_connected(_on_level_failed):
			_board_controller.level_failed.connect(_on_level_failed)


func set_onboarding_mode(enabled: bool) -> void:
	_onboarding_mode = enabled
	if enabled:
		OnboardingService.register_translations()


func start_for_level(board: Dictionary) -> void:
	stop_and_reset()
	var lvl_id: int = int(board.get("level_id", 1))
	var tut_id: String = str(board.get("tutorial_id", ""))
	var gm := get_node_or_null("/root/GameManager")
	var chain_seen: bool = bool(gm.call("is_tutorial_seen", "chain_lock")) if gm != null else false
	var rescue_seen: bool = bool(gm.call("is_tutorial_seen", "rescue_intro")) if gm != null else false
	var capsule_seen: bool = bool(gm.call("is_tutorial_seen", "capsule_intro")) if gm != null else false
	if tut_id == "first_merge" or (lvl_id == 1 and tut_id == ""):
		_mode = "first_merge"
	elif tut_id == "chain_lock" and not chain_seen:
		_mode = "chain_lock"
	elif tut_id == "rescue_intro" and not rescue_seen:
		_mode = "rescue_intro"
	elif tut_id == "capsule_intro" and not capsule_seen:
		_mode = "capsule_intro"
	elif tut_id == "contextual_idle" or (lvl_id == 2 and tut_id == ""):
		_mode = "contextual_idle"
	else:
		_mode = "none"

	if _mode == "none":
		_apply_stage_presentation(board, true)
		state = State.COMPLETED
		return

	_active = true
	_stage = 0 if int(board.get("displayed_pops", 0)) == 0 else 1
	_idle_elapsed = 0.0
	_pending_delay = AnimationConfig.TUT_L1_FIRST_DELAY if (_mode == "first_merge" or _mode == "chain_lock" or _mode == "rescue_intro" or _mode == "capsule_intro") else AnimationConfig.TUT_L2_IDLE_DELAY
	if _board_controller != null and _board_controller.is_board_settled():
		_enter_ready_to_suggest()
	else:
		_set_focus_dim(false, true)
		if _hud != null:
			_hud.set_tutorial_banner(false, "", "")
		state = State.WAITING_FOR_BOARD


func stop_and_reset() -> void:
	_anim_gen += 1
	_active = false
	_mode = "none"
	_stage = 0
	_paused_by_modal = false
	_is_dragging_demo = false
	_src_id = -1
	_dst_id = -1
	_idle_elapsed = 0.0
	_kill_demo_visuals()
	_set_focus_dim(false, true)
	if _hud != null:
		_hud.set_tutorial_banner(false, "", "")
	state = State.COMPLETED


func set_modal_blocked(blocked: bool) -> void:
	_paused_by_modal = blocked
	if blocked:
		_cancel_demo_only()
	elif _active:
		_idle_elapsed = 0.0


func get_hand_node() -> TutorialHand:
	return _hand


func get_ghost_bubble() -> BubbleEntity:
	return _ghost_bubble


func is_demonstration_visible() -> bool:
	return _hand != null and _hand.visible


func _process(delta: float) -> void:
	if not _active or _paused_by_modal or _board_controller == null:
		return

	if _is_dragging_demo:
		if not _board_controller.is_valid_tutorial_bubble(_src_id) or not _board_controller.is_valid_tutorial_bubble(_dst_id):
			_cancel_demo_only()
			state = State.SELECTING_VALID_PAIR
			_idle_elapsed = _pending_delay
			return
		var src_ent: BubbleEntity = _board_controller.get_bubble_entity(_src_id)
		var dst_ent: BubbleEntity = _board_controller.get_bubble_entity(_dst_id)
		var src_pos: Vector2 = src_ent.global_position
		var dst_pos: Vector2 = dst_ent.global_position
		var cur_pos: Vector2 = src_pos.lerp(dst_pos, _drag_progress)
		_ghost_bubble.position = cur_pos
		var d_dst: float = cur_pos.distance_to(dst_pos)
		var overlap_span: float = maxf(src_ent.radius + dst_ent.radius, 1.0)
		_ghost_bubble.set_word_overlap_dim(clampf((d_dst - overlap_span * 0.25) / (overlap_span * 0.75), 0.14, 1.0))
		_hand.set_tip_position(_contact_point_on(cur_pos, src_ent.radius))
		return

	if state == State.WAITING_FOR_BOARD:
		if _board_controller.is_board_settled() and not _board_controller.has_active_animations():
			_enter_ready_to_suggest()
		return

	if state == State.WAITING_FOR_PLAYER or state == State.WAITING_FOR_NEW_WAVE:
		if _board_controller.has_active_animations():
			_idle_elapsed = 0.0
			return
		if not _board_controller.is_board_settled():
			return
		if state == State.WAITING_FOR_NEW_WAVE:
			state = State.WAITING_FOR_PLAYER
		_idle_elapsed += delta
		if _idle_elapsed >= _pending_delay:
			_idle_elapsed = 0.0
			_begin_demonstration_loop()


func _enter_ready_to_suggest() -> void:
	if not _active:
		return
	state = State.SHOWING_INSTRUCTION
	_apply_stage_presentation(_board_controller.board if _board_controller != null else {}, false)
	_pending_delay = (AnimationConfig.TUT_L1_FIRST_DELAY if _stage == 0 else AnimationConfig.TUT_L1_NEXT_DELAY) if _mode == "first_merge" else (1.2 if (_mode == "chain_lock" or _mode == "rescue_intro" or _mode == "capsule_intro") else AnimationConfig.TUT_L2_IDLE_DELAY)
	_idle_elapsed = 0.0
	state = State.WAITING_FOR_PLAYER


func _apply_stage_presentation(board: Dictionary, immediate: bool) -> void:
	if _hud == null:
		return
	if _mode == "first_merge":
		var cleared: int = int(board.get("displayed_pops", board.get("cleared", 0)))
		if _onboarding_mode:
			OnboardingService.register_translations()
			if cleared <= 0:
				_stage = 0
				_set_focus_dim(true, immediate)
				_hud.set_tutorial_banner(true, tr("Drag words that belong together."), tr("Lion, Tiger, Cat… all big cats!"))
			else:
				_stage = 1
				_set_focus_dim(false, immediate)
				_hud.set_tutorial_banner(true, tr("Complete the group to free a friend."), tr("Drag words that belong together."))
			return
		if cleared <= 0:
			_stage = 0
			_set_focus_dim(true, immediate)
			_hud.set_tutorial_banner(true, "Merge the bubbles", "that belong to the same category!")
		else:
			_stage = 1
			_set_focus_dim(false, immediate)
			_hud.set_tutorial_banner(true, "Keep merging", "to complete the category and get more bubbles!")
		return

	if _mode == "chain_lock":
		_set_focus_dim(false, immediate)
		var has_chained := false
		if _board_controller != null:
			for id in _board_controller._entities.keys():
				var ce: BubbleEntity = _board_controller._entities[id]
				if is_instance_valid(ce) and ce.is_chain_locked():
					has_chained = true
					ce.play_chain_tutorial_highlight(true)
		if has_chained:
			_hud.set_tutorial_banner(true, "Chain Lock", "Complete another category to break the chain!")
		else:
			_hud.set_tutorial_banner(true, "Chain Broken!", "Now merge the unlocked category!")
		return

	if _mode == "rescue_intro":
		_set_focus_dim(false, immediate)
		if not MergeRuleEngine.is_all_rescued(board):
			_hud.set_tutorial_banner(true, "Animal Rescue", "Complete word categories to rescue this animal!")
		else:
			_hud.set_tutorial_banner(true, "Animal Rescued!", "Complete the remaining category to finish!")
		return

	if _mode == "capsule_intro":
		_set_focus_dim(false, immediate)
		var all_open := MergeRuleEngine.are_all_capsules_opened(board)
		if _board_controller != null:
			for cent in _board_controller.get_capsule_entities():
				cent.set_tutorial_focus(not all_open)
		if not all_open:
			_hud.set_tutorial_banner(true, "Mystery Capsules", "Complete categories to open Mystery Capsules and release hidden words!")
		else:
			_hud.set_tutorial_banner(true, "Capsule Opened!", "Match the released hidden words to complete the level!")
		return

	_set_focus_dim(false, immediate)
	var intro: String = str(board.get("mechanic_intro", ""))
	if intro == "frozen":
		_hud.set_tutorial_banner(true, "Frozen Bubbles", "Complete merges nearby to crack their ice!")
	elif intro == "locked":
		_hud.set_tutorial_banner(true, "Locked Bubbles", "Finish categories to break open the lock!")
	elif intro == "hidden":
		_hud.set_tutorial_banner(true, "Hidden Bubbles", "'???' bubbles reveal as you start merging!")
	elif intro == "scrambled":
		_hud.set_tutorial_banner(true, "Scrambled Words", "Tap or drag scrambled bubbles to unscramble!")
	else:
		_hud.set_tutorial_banner(false, "", "")


func _set_focus_dim(active: bool, immediate: bool) -> void:
	if _hud != null:
		_hud.set_focus_dim(active, immediate)
	if _bg_dim_rect == null:
		return
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()
	var target_a: float = AnimationConfig.TUT_DIM_ALPHA if active else 0.0
	if immediate:
		_bg_dim_rect.color.a = target_a
	else:
		_dim_tween = create_tween()
		_dim_tween.tween_property(_bg_dim_rect, "color:a", target_a, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _begin_demonstration_loop() -> void:
	if not _active or _paused_by_modal or _board_controller == null:
		return
	if _board_controller.has_active_animations() or not _board_controller.is_board_settled():
		return

	state = State.SELECTING_VALID_PAIR
	var pair: Dictionary = _board_controller.select_best_tutorial_pair()
	if pair.is_empty():
		state = State.WAITING_FOR_PLAYER
		_pending_delay = 0.45
		return

	_src_id = int(pair["source_id"])
	_dst_id = int(pair["target_id"])
	var src_ent: BubbleEntity = _board_controller.get_bubble_entity(_src_id)
	var dst_ent: BubbleEntity = _board_controller.get_bubble_entity(_dst_id)
	if src_ent == null or dst_ent == null:
		state = State.WAITING_FOR_PLAYER
		return

	_anim_gen += 1
	var my_gen: int = _anim_gen
	_run_demo_sequence(my_gen, pair)


func _run_demo_sequence(my_gen: int, pair: Dictionary) -> void:
	if not _is_demo_still_valid(my_gen):
		return

	var src_ent: BubbleEntity = _board_controller.get_bubble_entity(_src_id)
	var dst_ent: BubbleEntity = _board_controller.get_bubble_entity(_dst_id)
	var src_pos: Vector2 = src_ent.global_position
	var dst_pos: Vector2 = dst_ent.global_position
	var contact_src: Vector2 = _contact_point_on(src_pos, src_ent.radius)

	# 1. Hand Entering cleanly onto lower-right edge of source bubble
	state = State.HAND_ENTERING
	_hand.reset_visual()
	_hand.set_tip_position(contact_src + Vector2(18.0, 22.0))
	_hand.visible = true
	_ghost_bubble.visible = false

	_kill_demo_tween()
	_demo_tween = create_tween().set_parallel(true)
	_demo_tween.tween_property(_hand, "modulate:a", 1.0, AnimationConfig.TUT_HAND_ENTER_TIME)
	_demo_tween.tween_property(_hand, "position", contact_src, AnimationConfig.TUT_HAND_ENTER_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _demo_tween.finished
	if not _is_demo_still_valid(my_gen):
		return

	# 2. Pickup anticipation & ghost visual copy fade-in (zero mutation on real bubbles)
	state = State.DEMONSTRATING_PICKUP
	src_ent = _board_controller.get_bubble_entity(_src_id)
	if src_ent == null or not _board_controller.is_valid_tutorial_bubble(_src_id):
		_cancel_demo_only()
		return
	var spec: Dictionary = _board_controller.board.get("sets", {}).get(str(pair["set_id"]), {})
	var src_data: Dictionary = pair["source_data"]
	if not src_data.is_empty():
		_ghost_bubble.setup_from_data(src_data, spec, src_ent.radius / _scale_factor_for_words(src_data))
	_ghost_bubble.position = src_ent.global_position
	_ghost_bubble.scale = Vector2.ONE
	_ghost_bubble.set_word_overlap_dim(1.0)
	_ghost_bubble.set_proxy_appearance(0.0, 1.0)
	_ghost_bubble.visible = true

	_kill_demo_tween()
	_demo_tween = create_tween().set_parallel(true)
	_demo_tween.tween_method(_hand.set_press_scale, 1.0, 0.88, AnimationConfig.TUT_PICKUP_PRESS_TIME * 0.55)
	_demo_tween.tween_method(_set_ghost_alpha, 0.0, AnimationConfig.TUT_PROXY_ALPHA, AnimationConfig.TUT_PICKUP_PRESS_TIME)
	_demo_tween.tween_property(_ghost_bubble, "scale", Vector2(1.05, 1.05), AnimationConfig.TUT_PICKUP_PRESS_TIME)
	await _demo_tween.finished
	if not _is_demo_still_valid(my_gen):
		return

	# 3. Synchronized Drag Glide from live source -> live target
	state = State.DEMONSTRATING_DRAG
	_drag_progress = 0.0
	_is_dragging_demo = true
	_kill_demo_tween()
	_demo_tween = create_tween()
	_demo_tween.tween_property(self, "_drag_progress", 1.0, AnimationConfig.TUT_DRAG_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await _demo_tween.finished
	_is_dragging_demo = false
	if not _is_demo_still_valid(my_gen):
		return

	# 4. Target overlap hold -> release lift & smooth fade-out
	state = State.DEMONSTRATING_RELEASE
	dst_ent = _board_controller.get_bubble_entity(_dst_id)
	if dst_ent != null:
		_ghost_bubble.position = dst_ent.global_position
		_hand.set_tip_position(_contact_point_on(dst_ent.global_position, src_ent.radius if is_instance_valid(src_ent) else 48.0))
	await get_tree().create_timer(AnimationConfig.TUT_OVERLAP_HOLD_TIME).timeout
	if not _is_demo_still_valid(my_gen):
		return

	_kill_demo_tween()
	_demo_tween = create_tween().set_parallel(true)
	_demo_tween.tween_method(_hand.set_press_scale, 0.88, 1.0, AnimationConfig.TUT_RELEASE_FADE_TIME * 0.6)
	_demo_tween.tween_property(_hand, "modulate:a", 0.0, AnimationConfig.TUT_RELEASE_FADE_TIME)
	_demo_tween.tween_method(_set_ghost_alpha, AnimationConfig.TUT_PROXY_ALPHA, 0.0, AnimationConfig.TUT_RELEASE_FADE_TIME)
	_demo_tween.tween_property(_ghost_bubble, "scale", Vector2(0.95, 0.95), AnimationConfig.TUT_RELEASE_FADE_TIME)
	await _demo_tween.finished
	if my_gen != _anim_gen:
		return

	_kill_demo_visuals()
	state = State.WAITING_FOR_PLAYER
	_idle_elapsed = 0.0
	_pending_delay = AnimationConfig.TUT_LOOP_DELAY_L1 if _mode == "first_merge" else AnimationConfig.TUT_L2_IDLE_DELAY


func _is_demo_still_valid(my_gen: int) -> bool:
	if my_gen != _anim_gen or not _active or _paused_by_modal or not is_instance_valid(self):
		return false
	if _board_controller == null or _board_controller.has_active_animations():
		_cancel_demo_only()
		return false
	if not _board_controller.is_valid_tutorial_bubble(_src_id) or not _board_controller.is_valid_tutorial_bubble(_dst_id):
		_cancel_demo_only()
		return false
	return true


func _contact_point_on(bubble_center: Vector2, r: float) -> Vector2:
	# Point onto lower-right hemisphere so the bubble word stays readable above the fingertip
	return bubble_center + Vector2(r * 0.10, r * 0.32)


func _scale_factor_for_words(data: Dictionary) -> float:
	var words: PackedStringArray = data.get("words", PackedStringArray())
	var wc: int = words.size()
	if wc <= 1:
		return 1.0
	if wc == 2:
		return 1.18
	if wc == 3:
		return 1.28
	return 1.35


func _set_ghost_alpha(a: float) -> void:
	if _ghost_bubble != null and is_instance_valid(_ghost_bubble):
		_ghost_bubble.set_proxy_appearance(a, 1.0)


func _kill_demo_tween() -> void:
	if _demo_tween != null and _demo_tween.is_valid():
		_demo_tween.kill()
	_demo_tween = null


func _kill_demo_visuals() -> void:
	_kill_demo_tween()
	_is_dragging_demo = false
	if _hand != null:
		_hand.reset_visual()
	if _ghost_bubble != null:
		_ghost_bubble.visible = false
		_ghost_bubble.modulate.a = 0.0


func _cancel_demo_only() -> void:
	_anim_gen += 1
	_kill_demo_visuals()


func _on_board_settled() -> void:
	if not _active:
		return
	if state == State.WAITING_FOR_BOARD or state == State.WAITING_FOR_NEW_WAVE:
		_enter_ready_to_suggest()


func _on_player_drag_started() -> void:
	if not _active:
		return
	_cancel_demo_only()
	_idle_elapsed = 0.0
	state = State.PLAYER_INTERACTING


func _on_player_drag_finished() -> void:
	if not _active:
		return
	_idle_elapsed = 0.0
	if _board_controller != null and _board_controller.has_active_animations():
		state = State.WAITING_FOR_NEW_WAVE
	else:
		state = State.WAITING_FOR_PLAYER
		_pending_delay = AnimationConfig.TUT_LOOP_DELAY_L1 if _mode == "first_merge" else AnimationConfig.TUT_L2_IDLE_DELAY


func _on_category_sequence_started(_title: String) -> void:
	if not _active:
		return
	_cancel_demo_only()
	state = State.WAITING_FOR_CATEGORY_COMPLETION


func _on_tutorial_step_advanced(step: String) -> void:
	if not _active:
		return
	_cancel_demo_only()
	_idle_elapsed = 0.0
	if step == "merged":
		state = State.WAITING_FOR_PLAYER
		_pending_delay = AnimationConfig.TUT_L1_NEXT_DELAY if _mode == "first_merge" else AnimationConfig.TUT_L2_IDLE_DELAY
	elif step == "capsule_opened":
		state = State.NEXT_TUTORIAL_STEP
		_apply_stage_presentation(_board_controller.board if _board_controller != null else {}, false)
		_pending_delay = AnimationConfig.TUT_L2_IDLE_DELAY
		state = State.WAITING_FOR_NEW_WAVE
	elif step == "popped":
		state = State.NEXT_TUTORIAL_STEP
		_apply_stage_presentation(_board_controller.board if _board_controller != null else {}, false)
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and _mode == "first_merge":
			gm.call("mark_tutorial_seen", "first_merge_pop")
		_pending_delay = AnimationConfig.TUT_L1_NEXT_DELAY if _mode == "first_merge" else AnimationConfig.TUT_L2_IDLE_DELAY
		state = State.WAITING_FOR_NEW_WAVE


func _on_level_ended(_coin_reward: int) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and _mode != "none":
		gm.call("mark_tutorial_seen", _mode)
	stop_and_reset()


func _on_level_failed() -> void:
	_cancel_demo_only()
	state = State.WAITING_FOR_PLAYER
