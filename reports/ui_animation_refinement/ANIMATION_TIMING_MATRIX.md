# Animation Timing Matrix (Measured at 60 FPS / 88 FPS vs. Cohere Implementation)

Timings marked `[Measured]` were counted from consecutive frames in `Screenrecorder-2026-12-03-17-40-41-614.mp4` (`60fps` extracted `sheet_butter_flour_60fps_*.jpg`, `16.67 ms/frame`) and `Screenrecorder-2026-12-03-13-37-03-81.mp4`. Unobserved durations carry `[Estimate]`.

| Animation Event | Ref. Frame Span & Duration | Cohere Parameter (`AnimationConfig` / Script) | Easing & Curve | Input State During Anim |
|---|---|---|---|---|
| **Bubble Drag Pickup** | ~4 frames @ 60fps (`~67 ms`) `[Measured]` | `DRAG_PICKUP_TIME = 0.065 s`, `DRAG_PICKUP_SCALE = 1.07`, `DRAG_ALPHA = 0.92` | `TRANS_QUAD`, `EASE_OUT`; bright white outer bloom `select_glow -> 1.0` | Active drag tracking (`_active_touch_index`) |
| **Hover Target Lock-On** | Instant upon `0.85 * (R_a + R_b)` overlap (`< 16 ms`) `[Measured]` | `set_hover_highlight(true)` -> target `select_glow = 0.95` | Instant shader highlight on drop target | Active drag tracking |
| **Valid Merge Convergence** | ~4–5 frames (`~67–85 ms`) `[Measured f_123..127]` | `MERGE_CONVERGE_TIME = 0.085 s` | `TRANS_QUAD`, `EASE_IN` lerp to keeper center + scale `0.2` + alpha `0.0` | Next drag starts freely |
| **Merge Impact Punch & Text Reflow** | ~11 frames total (`~183 ms` settle) `[Measured f_124..133]` | `MERGE_PUNCH_SCALE = (1.16, 0.88)`, `MERGE_PUNCH_TIME = 0.20 s`; label `0.84 -> 1.0` (`0.16 s`) | `TRANS_BACK`, `EASE_OUT` overshoot settle + neighbor radial push + 7-spark burst | Unlocked immediately |
| **Invalid Merge Rejection** | ~48 frames (`~200 ms` red hold + `~600 ms` fade = `~800 ms`) `[Measured f_070..118]` | `INVALID_FLASH_HOLD = 0.20 s`, `INVALID_FLASH_FADE = 0.60 s`, `INVALID_REBOUND_IMPULSE = 340.0` | Spring impulse back toward `_drag_origin_pos` + label horizontal shake (`±8 px -> 0`) | Unlocked immediately |
| **Category Completion Transform** | Words fade `~500 ms`, cyan hold `~1.15 s` `[Measured 13-37-03 MP4]` | `CAT_WORDS_FADE_TIME = 0.50 s`, `CAT_HOLD_TIME = 1.15 s` | `category_cyan -> 1.0` (`0.25 s`), title pop-in `0.7 -> 1.0` (`TRANS_BACK`) | Board remains responsive to non-transforming bubbles |
| **Category Auto-Pop & Wave Spawn** | Shrink `~160 ms` + bubble fountain + wave drop `[Measured 13-37-03 MP4]` | `CAT_POP_SHRINK_TIME = 0.16 s`, `spawn_bubble_fountain(14)`, `spawn_sparkle_burst(16)` | `TRANS_QUAD`, `EASE_IN` shrink + upward fountain motes + `wave_drop.wav` | Safe against ghost colliders |
| **Subcategory Transform** | Cyan hold `~750 ms` + shrink `~250 ms` `[Measured 13-37-03 MP4]` | `SUBCAT_HOLD_TIME = 0.75 s`, `SUBCAT_SHRINK_TIME = 0.25 s` | Holds `spawn_word` in cyan orb, shrinks cleanly back to clear glass bubble | Bubble locked while `is_transforming` |
| **Streak `+1` Arc Flyout** | `~600 ms` arc to `MOVES` pill `[Measured 13-37-03 MP4]` | `STREAK_FLY_TIME = 0.60 s` (`ParticleManager.spawn_streak_fly`) | Quadratic out-then-in arc | Non-blocking |
| **Screen Transition Curtain** | `~450 ms` black fade (`sheet_home_to_subcat.jpg`) `[Measured]` | `_curtain` alpha `0.85 -> 0.0` (`0.28 s`) on `start_level()` | `TRANS_QUAD`, `EASE_OUT` fade-in | HUD/modal ready immediately |
| **Modal Open / Close** | Fast pop scale-in `[Estimate]` | `MODAL_OPEN_TIME = 0.22 s`, `MODAL_CLOSE_TIME = 0.15 s` | `TRANS_BACK`, `EASE_OUT` (`0.84 -> 1.0`) | Board input locked via `modal_count_changed` |
