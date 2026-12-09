# Free-Space Release & 5-Outcome Drop Classification Implementation (Part C)

## 1. Architecture Overview

Modified `DragSession`, `BubbleEntity`, `BoardController`, and `AnimationConfig` to classify every completed pointer gesture cleanly into five explicit outcomes without breaking merge logic, audio feedback, or word transitions.

### Modified Files
- `cohere/scripts/game/drag_session.gd`: Added `State.FREE_RELEASED`; disabled `slot_reserved` by default; permitted `PICKED_UP / DRAGGING / VALIDATING_DROP -> FREE_RELEASED -> IDLE`.
- `cohere/scripts/core/animation_config.gd`: Added `FREE_RELEASE_MAX_SPEED := 360.0` and `FREE_RELEASE_INHERIT_GAIN := 0.55`.
- `cohere/scripts/game/bubble_entity.gd`: Added `release_free(release_velocity: Vector2)` and generalized `play_return_to_pos(target_pos, session, duration, on_finished)`.
- `cohere/scripts/game/board_controller.gd`: Replaced generic empty-space cancellation with the 5-outcome drop pipeline and added signal `bubble_free_released`.

## 2. Five-Outcome Drop State Machine

| Outcome | Condition | Behavior Implemented |
| :--- | :--- | :--- |
| **OUTCOME A** (Valid Merge) | `_pick_drop_target` matches compatible category | Commits `MergeRuleEngine.merge()`, deducts 1 move, runs word handoff & merge SFX/VFX, wakes pile. |
| **OUTCOME B** (Invalid/Blocked Merge) | `_pick_drop_target` hits incompatible or locked target | Plays red error flash & SFX, deducts 1 move on `rejected` (0 on `blocked`), safely returns via `_find_safe_return_pos()`. |
| **OUTCOME C** (Free Empty-Space Release) | Released inside `play_bounds.grow_individual(24, 44, 24, 12)` with no merge target | **0 moves spent, streak preserved, 0 error SFX, no return tween.** Clamps safely inside board walls/top (`_resolve_free_release_pos`), applies clamped inertia (`<= 360 px/s`), restores full gravity/collision via `release_free()`, wakes neighbors, emits `bubble_free_released`. |
| **OUTCOME D** (Outside Playable Bounds) | Released outside expanded playable zone (e.g., offscreen or over bottom tray) | Plays soft `deselect`, safely returns within bounds with 0 moves lost and no escape. |
| **OUTCOME E** (Interrupted / Cancelled) | OS cancel (`canceled = true`), modal pause (`lock_input`), focus loss | Clears `drag_session` cleanly, restores safe resting state without duplicate moves or stale flags. |
