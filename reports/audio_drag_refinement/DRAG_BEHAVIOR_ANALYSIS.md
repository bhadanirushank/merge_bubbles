# Drag Behavior Analysis & State Machine Architecture

## 1. Reference Recording Findings (`sheet_skincare_25_28.jpg` @ 30fps)
1. **Pickup (`f_034`, `~26.2s`):** Selected bubble (`Skincare`) scales gently with a bright white rim halo and lifts into the foreground drag layer (`z_index = 45`).
2. **Drag Across Board (`f_035 – f_045`):**
   - Dragged bubble glides cleanly over stationary neighbors (`Gym Socks`, `Rotten Egg`, `Egg`) without colliding or displacing them.
   - Its original `(row 2, col 2)` circular slot stays visibly **open and reserved**; surrounding bubbles do not collapse into the empty gap while the bubble is being dragged.
3. **Cancel / Empty-Space / Outside-Bounds / Locked Drops:**
   - Releasing outside playable bounds or over open air spends `0` moves, emits soft `deselect`, and glides smoothly back to its preserved `origin_pos`.
   - Attempting to drag/drop onto locked or frozen bubbles spends `0` moves and triggers `ui_disabled` feedback.

## 2. Implemented Architecture (`cohere/scripts/game/drag_session.gd` & `board_controller.gd`)
- **`DragSession` (`RefCounted` State Machine):**
  - Captures an immutable pre-drag snapshot (`origin_pos`, `origin_global_pos`, `origin_rotation`, `origin_scale`, `origin_radius`, `origin_z_index`, `words`, `set_id`, `pointer_id`) on pointer down.
  - Strictly validates transitions across `IDLE -> PICKED_UP -> DRAGGING -> VALIDATING_DROP -> {MERGING -> MERGE_COMPLETE -> IDLE | REJECTED -> RETURNING_TO_ORIGIN -> IDLE | CANCELLED -> RETURNING_TO_ORIGIN -> IDLE}`.
- **Physics & Collision Isolation (`BoardController._physics_process`):**
  - While `is_dragging` or `is_returning`, the active bubble is excluded from pairwise circle collisions and gravity forces.
  - A stationary reserved-slot entry (`origin_pos`, `origin_radius`, compliant `0.94 * (r_a + r_b)` soft push `0.46`) keeps surrounding resting bubbles from sliding into the open slot during drag and return animations.
- **Safety Edge Cases:**
  - Single-active-pointer guard (`_active_touch_index`) ignores extra simultaneous touches safely.
  - `cancel_active_drag()` cleanly restores bubbles to exact `origin_pos` if `lock_input()`, `start_level()`, modal open, or `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT` interrupts a drag.
