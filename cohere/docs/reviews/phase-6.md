# Phase 6 Fresh-Eyes Review

**Reviewed:** `git diff phase-6-start..phase-6-done`, `AC-6.1..AC-6.5`, `docs/captures/phase-6/` (`16` PNGs), and `bash scripts/verify.sh full` (`31` files, `512/512` passing, `0` failed).

## Summary
Phase 6 delivered the Word Ark gameplay HUD and session flows without altering locked gameplay rules or physics: `LevelSession` (`ark/systems/level_session/level_session.gd`), `ArkGameplayHUD` (`ark/ui/screens/gameplay/ark_gameplay_hud.{tscn,gd}` with Pause, Group Knots rope, Wind moves counter pulsing amber at `<=5` and red at `<=3`, Rescue Pod chip, Combo slot, and 4-slot realm-skinned Toolbelt + Special Bubble tray slot), non-blocking `MechanicCallout`, `PauseSheet` with background auto-pause & snapshot persistence, `OutOfMovesSheet` (`300 -> 450` + once-daily `Second Wind`), `LevelFailedSheet`, and `RescueCardScreen` (`EconomyService.level_reward()` breakdown + coin persistence). `D-018` documents the two additive signals in `board_controller.gd` (`merge_succeeded`, `merge_rejected`), `tutorial_forward_target` in `game_hud.gd`, and keeping `Mallet` (`hammer`) alongside `Kin Thread`, `Lantern`, and `Compass`.

## Findings
- **BLOCKING:** None.
- **MINOR:** In `docs/captures/phase-6/rescue_card_375x667.png`, the `Fair Winds · 5` panel inside `RescueCardScreen`'s `ScrollContainer` sits slightly below the scroll fold above the sticky `Next Level` / `Voyage` buttons on the compact `375x667` viewport (scrollable and legible; Phase 12 polish will tighten compact padding), and at `1024x1366` the bottom CTA container expands beyond the `560px` card width (`size_flags_horizontal = SIZE_SHRINK_CENTER` vs `custom_minimum_size` / container width, queued for Phase 12 iPad layout pass).
- **MINOR:** Tapping an empty Toolbelt booster slot in `Main._on_booster_pressed()` currently falls back to `_modals.show_shop_modal()`; Phase 9 will route this to `ArkSuppliesSheet`.
- **MINOR:** `verify.sh full` continues to log `WARNING: 6 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` on process exit (carried over from Phase 3 scene tests); all `512/512` assertions pass with `0` failures.

## AC Verification
- `AC-6.1`: PASS (`tests/characterization/test_characterization_core.gd` `39/39` unchanged + `verify.sh full` `512/512` — locked `MergeRuleEngine`, `BoardController`, `StarRating`, `HeartRules`, `DailySpinRules` remain identical).
- `AC-6.2`: PASS (`tests/scene/test_out_of_moves.gd` `16/16` — `OutOfMovesSheet` shows remaining group count, `300 -> 450` escalating coin continues capped at 2 buys, once-daily `Second Wind`, `Try again`, and `Leave`).
- `AC-6.3`: PASS (`tests/scene/test_results_card.gd` `10/10` — `RescueCardScreen` displays earned stars, `EconomyService.level_reward()` coin lines summing to exact total, mascot moment, Fair Winds progress, and persisted coins).
- `AC-6.4`: PASS (`tests/scene/test_pause_resume.gd` `14/14` — `NOTIFICATION_APPLICATION_PAUSED` locks board, opens `PauseSheet`, saves `in_progress_board` + `ark_session_meta` to disk, and resumes cleanly).
- `AC-6.5`: PASS (`tests/scene/test_gameplay_layout.gd` `39/39` + `docs/captures/phase-6/gameplay_hud_*.png` — top bar, Rescue Pod, MechanicCallout, Toolbelt slots `>= 44x44pt`, and `get_board_play_rect()` stay inside safe-area insets across `375x667`, `390x844`, `430x932`, and `1024x1366`).
