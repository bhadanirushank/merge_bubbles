# Phase 7 Fresh-Eyes Review

**Reviewed:** `git diff phase-7-start..phase-7-done`, `AC-7.1..AC-7.5`, `docs/captures/phase-7/` (`8` PNGs), and `bash scripts/verify.sh full` (`36` files, `551/551` passing, `0` failed).

## Summary
Phase 7 delivered the four juice and progression-feel systems without altering locked core merge/physics rules (`test_characterization_core.gd` `39/39` unchanged):
- `ComboSystem` (`ark/systems/combo/combo_system.gd`): injectable-clock `2.5 s` Ripple Combo window scaling `x2 -> x3 -> x4` (`+2 / +3 / +4` coins per merge), resetting cleanly on timeout or rejected merge, driving `ArkGameplayHUD` `ComboSlot` pop/pulse, `AudioFx.play_combo_step()`, `HapticsService`, and `combo_stats` persistence.
- `SpecialBubbleSystem` (`ark/systems/special_bubbles/special_bubble_system.gd`): spawns realm-correct Special Bubbles (`pearl_pulse` / `ember_burst` / `frost_hold` / `sky_breeze`) after 2 consecutive clean categories, resets on rejection, caps at 1 held per level (non-persistent), and applies effects + documented fallbacks using `MergeRuleEngine` APIs (`apply_booster_compass`, `serialize_board`) + `BoardController.sync_external_board_mutation()`.
- `TreasureTide` (`ark/systems/treasure_tide/treasure_tide.gd`): `5` coins per leftover move capped at `60` (+ companion `treasure_tide_cap` perk), `50 ms` staggered rising bubble pops into `RescueCardScreen`'s coin total, tap-anywhere fast-forward, and instant display under Reduce Motion / headless.
- `FairWindsSystem` (`ark/systems/fair_winds/fair_winds_system.gd`): consecutive first-attempt wins (`3 -> 1`, `5 -> 2`, `7+ -> 3` free level-only helpers), `Wind` badges on Toolbelt & `LevelPreviewSheet`, reset on loss/quit, and dirty-level retry guard so second attempts never inflate streak.

## Findings
- **BLOCKING:** None.
- **MINOR:** In `docs/captures/phase-7/rescue_card_tide_375x667.png`, when all 4 coin breakdown lines (`Level clear`, `Treasure Tide`, `Ripple Combo`, `Animal Rescue`) appear together on the compact `375x667` viewport, the `Fair Winds` summary sits below the `ScrollContainer` fold above the sticky CTAs (scrollable, readable; Phase 12 polish will tighten compact spacing).
- **MINOR:** `D-019` adds `merge_rejected.emit("rejected")` inside `BoardController._resolve_drop()` and `sync_external_board_mutation()` on `board_controller.gd`; `merge_rule_engine.gd` remained 100% untouched.
- **MINOR:** `verify.sh full` preserves the baseline `WARNING: 6 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` from Phase 3 scene tests (zero new leaks introduced by Phase 7); all `551/551` assertions pass with `0` failures.

## AC Verification
- `AC-7.1`: PASS (`tests/unit/test_combo.gd` `10/10` + `docs/captures/phase-7/gameplay_juice_*.png` — x2->x4 within 2.5 s, timeout & reject reset, +2/+3/+4 coins matching `EconomyService.level_reward`).
- `AC-7.2`: PASS (`tests/unit/test_special_spawn.gd` `10/10` + `docs/captures/phase-7/gameplay_juice_*.png` — 2 clean consecutive categories spawn realm-correct Special Bubble, max 1 held, rejection resets counter).
- `AC-7.3`: PASS (`tests/unit/test_special_effects.gd` `6/6` — `Pearl Pulse`, `Ember Burst` + fallback, `Frost Hold`, and `Sky Breeze` + fallback verified).
- `AC-7.4`: PASS (`tests/unit/test_treasure_tide.gd` `6/6` + `docs/captures/phase-7/rescue_card_tide_*.png` — 5 coins/move capped at 60 + companion cap perk, matching `EconomyService`).
- `AC-7.5`: PASS (`tests/unit/test_fair_winds.gd` `7/7` + `docs/captures/phase-7/gameplay_juice_*.png` — 3/5/7 wins pre-equip 1/2/3 free helpers with `Wind` Toolbelt badges, reset on loss/quit, retry guard active).
