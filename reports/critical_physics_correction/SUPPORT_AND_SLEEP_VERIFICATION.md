# Support Graph, Sleep & Automatic Wake-Up Verification

Implemented in `_compute_supported_graph()` and `_physics_process()` inside [board_controller.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd):

1. **Floor-Rooted BFS Graph:**
   - Roots: active ordinary bubbles in contact with `floor_y` (`position.y >= floor_y - radius - 4.0`).
   - Propagation: propagates upward along contacts within `(rA + rB) * 1.045` when either:
     - Direct lower normal `ny >= 0.20`, OR
     - Bilateral pocket (`ny >= 0.04` on both lower-left `nx < -0.15` and lower-right `nx > 0.15`), OR
     - Container wall-backed wedge (`near left_w` + lower-right neighbor, or `near right_w` + lower-left neighbor).
2. **Sleep Preconditions & Enforcement:**
   - Sleeping requires `has_support == true`, `velocity.length() < SLEEP_SPEED_THRESHOLD * y_scale`, `pos_delta <= SLEEP_POS_DELTA_MAX * y_scale`, and `SLEEP_CALM_FRAMES = 8`.
   - Removed blind global force-sleep on `board_settled`.
   - Every physics frame, sleeping bubbles missing from `pre_support` immediately call `wake()`.
   - Sleeping bodies act with zero inverse mass (`eff_inv_m = 0`) for gentle settling contacts unless struck hard (`vn < -48.0`) or wedged laterally, preventing artificial impulse accumulation while asleep.
3. **Global Wake Triggers:**
   - Pointer grab (`_begin_pointer`), invalid return completion (`_return_bubble`), merge resolution (`_commit_valid_merge` via `_wake_all_active()`), and category pop (`_begin_category_sequence` via `_wake_all_active()`).
