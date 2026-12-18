# Fresh-Eyes Review — Phase 9 (The Ark: Roster, Companions, Rank, Supplies, Hearts, Backdrops, Daily Wheel, Achievements)

- **Scope Reviewed:** Phase 9 diff against `phase-9-start` (`4a956a9`), locked Phase 9 unit tests (`AC-9.1..AC-9.5`), full verification logs (`verify.sh full`), and `docs/captures/phase-9/*.png` across `375x667`, `390x844`, `430x932`, and `1024x1366`.

## What Was Built
1. **30-Friend Ark Catalog & Roster System:** `ark/data/friends.json` defines all 30 territory friends matching `MapCatalog` and `MascotCatalog` across 6 evenly distributed Companion perk types (`extra_move`, `free_lantern`, `reveal_hidden`, `crack_frozen`, `coin_bonus_pct`, `treasure_tide_cap`). `RosterService` grants territory join moments once per start-level completion.
2. **Active-Only Companion Perks:** `CompanionService` enforces single-Companion selection and applies start-of-board (`extra_move`, `reveal_hidden`, `crack_frozen`), in-level (`free_lantern`), and end-of-level economy (`coin_bonus_pct`, `treasure_tide_cap`) perks through `LevelSession`, `ArkGameplayHUD`, and `EconomyService`.
3. **Voyage Rank, Supplies, Hearts, Backdrops, Daily Wheel & Achievements:** `VoyageRankService` (3-star rank thresholds), `SuppliesService` (coins-only `×1`/`×3` at `250`/`750`), `HeartsSheet` (`300`-coin full refill + `+1 Practice Heart`), `BackdropsService` (30 realm-grouped backdrops), `DailyWheelService` (1 free weighted spin per local calendar day + transparent odds table + midnight countdown), and `AchievementsService` (28 achievements + single-emit toast queue).
4. **Full Ark UI Drawer Suite:** Upgraded `ArkTab` + `RosterSheet`, `FriendSheet`, `SuppliesSheet`, `BackdropsSheet`, and `DailyWheelSheet` all extending `ArkBottomSheet`.

## Findings Caught & Fixed During Phase 9
1. **Blank Helper Icons in `SuppliesSheet`:** Initial `SuppliesService` referenced nonexistent `icon_booster_*.png` filenames; corrected to `ui_booster_link.png`, `ui_booster_hint.png`, `ui_booster_shuffle.png`, `ui_booster_hammer.png` and verified visibly in `supplies_sheet_430x932.png`.
2. **Shell Safe-Area Bounds Overflow on `375x667` / `390x844`:** Tall vertical stacking on `ArkTab` pushed `SetSailButton` and `ArkSecondaryActions` below the `TabBar` safe floor (`test_shell_safe_area.gd`). Refactored `ArkDeckStage` to a compact horizontal Companion card + `HFlowContainer` Deck Crew tiles + 2×2 action grid so all buttons stay above the fold (`test_shell_safe_area.gd` `25/25`).
3. **Cold-Start Roster Preview & Economy Total Purity:** Restored `ArkRosterList` preview for `test_cold_start_nonempty.gd` (`8/8`) and ensured `AchievementsService.evaluate` does not inject unbudgeted coins outside `EconomyService.level_reward` on win (`test_results_card.gd` `10/10`).
4. **Deck Crew Labels:** Stripped `"Baby "` / `"Fire "` / `"Woolly "` prefixes on compact Deck Crew tiles so multiple starter mascots read distinctly (`Pip`, `Dragon`, `Penguin`, `Angel`, `Sea`, `Magma`).

## Verification Evidence
- **Full Suite:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=46 passed=634 failed=0` (`0` engine errors, `0` forbidden strings, `0` placeholder markers).
- **Phase 9 Captures:** `16` PNGs in `docs/captures/phase-9/` inspected at `375x667`..`1024x1366` with zero overlap/clipping.
- **Remaining Constraints / Notes:** None blocking; ready for Phase 10 (`Daily Rescue`, `Weekly Realm Festival`, `Word Journal`).
