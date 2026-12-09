# Category Bubble Title Centering & Overflow Fix Report

## 1. Executive Summary
Fixed the completed-category title right-shift and boundary overflow defect (shown in the uploaded `"Ocean Life"` defect screenshot) cleanly across all category names, bubble radii, animation phases, and viewports without modifying gameplay physics, bounce, squash-and-stretch, drag-and-drop, UI chrome, audio, or level definitions.

- **Reproduced Before Fix (`30 FPS`):** `OCEAN_SUMMARY max_abs_ctr=27.50px max_right_ov=24.40px` (`pos=(-55.0, -23.5)`, `piv=(82.5, 23.5)`, `r=66.2`).
- **Verified After Fix (`30 FPS`):** `OCEAN_SUMMARY max_abs_ctr=0.00px max_right_ov=0.00px` (`pos=(-77.5, -22.5)`, `piv=(77.5, 22.5)`, `r=66.2`), `CPU 1.31 ms/frame`, `GPU 1.16 ms/frame`.
- **Automated Verification:** `1,725` layout assertions across `120` category transforms (`CAT_TITLE_OK`, `0` failures) + all `20/20` project Godot test suites passing with `0` failures.

---

## 2. Root Cause Analysis (`cohere/scripts/game/bubble_entity.gd`)
1. **Shared Label Reuse Race (`_ensure_slot(0)` / `WordLabel_0`):**
   `play_category_transform()` reused `_ensure_slot(0)` (the same `Label` node that previously held an absorbed single word such as `"Shark"` or `"Whale"`) to display the completed category title.
2. **Untracked Inner Tween Overwrite (`absorb_tw`):**
   An untracked local `var absorb_tw := create_tween()` was started inside a callback scheduled on `_cat_tween` (`CAT_WORDS_FADE_TIME * 0.45 = 0.225s` vs the outer callback at `0.48 * CAT_WORDS_FADE_TIME = 0.240s`, a `15 ms` margin). At `30 FPS` (`33.3 ms/frame`) or frame jitter, `absorb_tw` stepped *after* the outer callback assigned `title_lbl.position = -new_pivot` (`-82.5`), overwriting `position.x` back to `-old_pivot` (`-55.0`) while `pivot_offset.x` remained `82.5`. This shifted `"Ocean Life"` rightward by `+27.50 px` (`+24.40 px` past the bubble rim at `r = 66.2`).
3. **Lack of Circle-Inscribed Fitting & Balanced Wrapping:**
   Category titles lacked true chord/circle-radius constraint checking and automatic balanced two-line wrapping for longer multi-word names.

---

## 3. Architectural Changes
Implemented in [bubble_entity.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/bubble_entity.gd):
- **Isolated Category Title Node (`_category_title_label`):**
  Added a dedicated `_category_title_label: Label` inside `_word_container`, completely decoupled from `_word_labels` and word-layout tweens.
- **Explicit Tween Ownership & Cancellation:**
  Added member Tween handles (`_cat_absorb_tween`, `_cat_title_tween`, `_cat_mat_tween`) and explicitly kill `_layout_tween`, `_cat_tween`, `_cat_absorb_tween`, and `_cat_title_tween` before revealing `_category_title_label` while hiding all `_word_labels`.
- **Locked Local Centering Guard:**
  Enforces `_category_title_label.position = -_category_title_label.pivot_offset` inside `_process()` whenever visible so no deferred layout update can drift the label off-center.
- **Circle-Inscribed Dynamic Fitting & Balanced 2-Line Layout:**
  Added `_compute_category_title_spec()`, `_configure_category_label_from_spec()`, `_apply_category_title_immediate()`, and `_ensure_category_title_label()` measuring actual font dimensions + outline/shadow padding against `safe_r = radius * 0.83` (`hypot(half_w, half_h) <= safe_r`), automatically switching to a balanced two-line split if single-line scaling drops below `0.58`.
- **Clean State Reset:**
  Clears `_display_override = ""` inside `setup_from_data()` whenever `form != "category_pop"` and `form != "subcat_transform"`.

---

## 4. Before / After Evidence
Side-by-side rendered comparison saved at [compare_ocean_title.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/category_title_fix/compare_ocean_title.png):

| Metric | Before Fix (`before_ocean.mp4`) | After Fix (`after_ocean.mp4`) |
| --- | --- | --- |
| `"Ocean Life"` center offset (`max_abs_ctr`) | `27.50 px` (shifted right) | `0.00 px` (centered) |
| Right boundary overflow (`max_right_ov`) | `24.40 px` (protruding past rim) | `0.00 px` (fully contained) |
| Observed transform label state | `pos=(-55.0, -23.5)`, `piv=(82.5, 23.5)` | `pos=(-77.5, -22.5)`, `piv=(77.5, 22.5)` |

---

## 5. Automated Verification (All 20/20 Suites Passing)
Every suite below ran cleanly after the final edit with exit code `0` (`failed=0`):

| Test Suite | Result Summary |
| --- | --- |
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=2 failed=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
| `tests/test_category_title_layout.gd` | `CAT_TITLE_TESTS passed=1725 failed=0 transforms=120` (`CAT_TITLE_OK`) |
| `tests/test_word_animations.gd` | `WORD_ANIM_TESTS passed=16 failed=0` (`WORD_ANIM_OK`) |
| `tests/test_angled_collision_physics.gd` | `ANGLED_TESTS passed=61 failed=0 ws_slide=0.500s sw_large_slide=0.317s` (`ANGLED_OK`) |
| `tests/test_soft_elastic_physics.gd` | `SOFT_ELASTIC_TESTS passed=497 failed=0` (`SOFT_ELASTIC_OK`) |
| `tests/test_free_drag_physics.gd` | `FREE_DRAG_TESTS passed=334 failed=0 free_trials=54 sup_trials=52` (`FREE_DRAG_OK`) |
| `tests/test_spawn_physics.gd` | `SPAWN_PHYS_TESTS passed=18 failed=0` (`SPAWN_PHYS_OK`) |
| `tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=573 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=10.5671px` (`AUDIO_DRAG_OK`) |
| `tests/test_bubble_gravity.gd` | `GRAVITY_TESTS passed=28 failed=0` (`GRAVITY_OK`) |
| `tests/test_bubble_support.gd` | `SUPPORT_TESTS passed=6 failed=0` (`SUPPORT_OK`) |
| `tests/test_rules.gd` | `RULES_TESTS passed=40 failed=0` (`RULES_OK`) |
| `tests/test_solver.gd` | `SOLVER_SUMMARY total=35 failed=0` (`SOLVER_OK`) |
| `tests/test_persistence.gd` | `PERSIST_TESTS passed=14 failed=0` (`PERSIST_OK`) |
| `tests/test_interactions.gd` | `INTERACTIONS_TESTS passed=6 failed=0` (`INTERACTIONS_OK`) |
| `tests/test_premium_ui.gd` | `PREMIUM_UI_TESTS passed=23 failed=0` (`PREMIUM_UI_OK`) |
| `tests/test_tutorial_and_spawning.gd` | `TUT_PHYS_TESTS passed=60 failed=0` (`TUT_PHYS_OK`) |
| `tests/test_ui_layout.gd` | `UI_LAYOUT_SUMMARY viewports=8 failed=0` (`UI_LAYOUT_OK`) |
| `tests/test_performance.gd` | `PERF_SUMMARY load_ms=24.308 bubbles=12 avg_ms=0.418 p95_ms=0.933 p99_ms=1.035 max_ms=1.475 orphan_delta=0` (`PERF_OK`) |
| `tests/test_physics_stress.gd` | `STRESS_SUMMARY scenarios=50 max_overlap=7.41px max_settle_frames=210 passed=8564 failed=0` (`STRESS_OK`) |
