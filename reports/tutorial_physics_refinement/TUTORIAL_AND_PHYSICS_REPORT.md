# Interactive Tutorial & Top-Entry Wave Physics Refinement Report

## 1. Architecture Implemented (`cohere/`)
### Part A — Interactive Tutorial & Suggestion System
- **3D Cartoon Glove Asset & Reusable Scene:**
  - Rendered 256x256 SDF-shaded snow-white/sky-blue 3D glove (`cohere/assets/textures/hand_pointer.png`, transparent RGBA, soft crease AO, flared cuff, soft shadow, `-38°` angle) eliminating the flat vector pointer.
  - Wrapped in `cohere/scenes/tutorial_hand.tscn` + `TutorialHand` (`scripts/ui/tutorial_hand.gd`, `104x104` logical px) with fingertip UV anchor `(0.2371, 0.3139)` contacting bubble lower-right edge (`pos + Vector2(r * 0.10, r * 0.32)`) so words stay uncovered.
- **Tutorial State Machine & Isolated Proxy (`scripts/game/tutorial_controller.gd`):**
  - 14 states (`WAITING_FOR_BOARD` through `COMPLETED`) gated on `BoardController.board_settled` and `has_active_animations()`.
  - Uses a visual-only `BubbleEntity` (`is_visual_proxy = true`, outside `_entities`, `set_physics_process(false)`) matching source glass shader & word typography at `0.78` alpha. Never mutates `board`, `moves`, `streak`, `coins`, or audio.
  - Dynamic valid-pair selection via `BoardController.select_best_tutorial_pair()` prioritizes partial stacks and non-locked/non-frozen bubbles inside `play_bounds`.
  - **Level 1 (`first_merge`):** Lets Wave 0 fall over un-dimmed background -> fades in Focus Dimming (`bg_dim alpha = 0.56`, HUD/dock `Color(0.42, 0.44, 0.56)`) + two-line banner (**`Merge the bubbles`** in pink `#FF86EB` / `that belong to the same category!`) -> animates hand + ghost drag -> suspends immediately on `player_drag_started` -> lifts Focus Dim on 1st pop (`Keep merging / to complete the category and get more bubbles!`) -> resumes after Wave 1 settles.
  - **Level 2 (`contextual_idle` via `LevelSchema`):** No Level 1 banner, no dimming, triggers subtle suggestion only after `4.20s` idle on a settled board (`TUT_L2_IDLE_DELAY`).

### Part B — Top-Entry Spawning, Gravity, Bounce & Settling (`board_controller.gd`, `bubble_entity.gd`, `animation_config.gd`)
- Spawns incoming waves cleanly above `y = 0` (`-_base_bubble_radius * 0.55` upward, staggered rows behind `BoardLayer` `layer = 2 < UILayer = 10` so bubbles pass cleanly behind Top HUD & Tutorial Banner).
- Entry-aware ceiling clamp keeps incoming waves unobstructed while trapping entered bubbles below `play_bounds.position.y`.
- Tuned physics (`GRAVITY = 1080.0`, `PHYSICS_SUBSTEPS = 6`, `FLOOR_BOUNCE = 0.24`, `BUBBLE_RESTITUTION = 0.22`), area-weighted inverse mass (`BubbleEntity.get_mass()`), resting contact velocity damping, widenened support angle (`normal.y > 0.10`), and calm-sleep hysteresis (`SLEEP_SPEED_THRESHOLD = 22.0`).

## 2. Verification Results (All Runs Exited `0`)
| Check | Scope | Result |
|---|---|---|
| `tests/compile_shaders.gd` | Shaders (`glass_bubble`, `starfield_bg`) | `SHADERS_COMPILED count=2 failed=0` |
| `tests/test_rules.gd` | Core merge/pop/booster/lock rules | `RULES_TESTS passed=40 failed=0` |
| `tests/test_solver.gd` | Full solvability across all 35 levels | `SOLVER_SUMMARY total=35 failed=0` |
| `tests/test_persistence.gd` | Atomic save/recovery/hearts/spin | `PERSIST_TESTS passed=14 failed=0` |
| `tests/test_ui_layout.gd` | Responsive layout across 4 viewports | `UI_LAYOUT_SUMMARY viewports=4 failed=0` |
| `tests/test_performance.gd` | Frame timings & zero orphan leaks | `avg_ms=0.520 p95=0.702 max=1.444 orphan_delta=0` |
| `tests/test_interactions.gd` | Drag/tap/modal blocking/retry | `INTERACTIONS_TESTS passed=6 failed=0` |
| `tests/test_audio_and_drag.gd` | 55+ invalid drags, 25 SFX, buses | `passed=587 failed=0 max_land_err=0.0000px max_settle_err=0.3756px` |
| `tests/test_tutorial_and_spawning.gd` | Level 1/2 tutorial, proxy isolation, wave physics | `TUT_PHYS_TESTS passed=53 failed=0` |
| `tests/smoke.gd` | Boot -> Home -> Level 1 -> Level 2 | `SMOKE_OK` |

## 3. Visual Comparison & Device Testing Notes
- **Before vs After (`reports/tutorial_physics_refinement/`):**
  - [before_tut_phys_sheet.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/before_tut_phys_sheet.jpg): Flat outline cursor chasing bubbles mid-air at frame 1 without a proxy bubble or dim.
  - [after_seq_01_init_hand.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/after_seq_01_init_hand.jpg) & [after_closeup_hand_ghost.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/after_closeup_hand_ghost.png): Top-entry fall -> settle -> Focus Dim & 2-line banner -> 3D glove + synchronized translucent proxy glide.
  - [after_seq_02_pop_wave1.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/after_seq_02_pop_wave1.jpg) & [after_closeup_wave1.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/after_closeup_wave1.png): Category pop -> Focus Dim lift -> `"Keep merging"` banner -> 12-bubble Wave 1 pour behind HUD & settle.
  - [after_seq_03_level2_idle.jpg](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/tutorial_physics_refinement/after_seq_03_level2_idle.jpg): Level 2 20-bubble fall with no Level 1 banner/dim and `4.2s` contextual idle hint.
  - **OpenGL 3.3 Movie Capture (`after_gameplay.mp4`):** `1096` frames @ `60 FPS` (`540x960`), CPU `2.24 ms/frame`, GPU `1.69 ms/frame`.
- **ADB Physical Device Check (`QCTCRO79MJMZW8GI`, POCO `2311DRK48I`, `1220x2712`):** Device detected via ADB (`com.games.mergebubbles` store app installed). Godot Android export templates (`android_debug.apk` / `export_presets.cfg`) are not installed on this workstation, so live Godot APK deployment on-device was not executed in this session.
