# Fresh-Eyes Review — Phase 10 (Daily Rescue, Weekly Realm Festival, Word Journal)

- **Scope Reviewed:** Phase 10 diff against `phase-10-start` (`0997ac4`), locked acceptance tests (`test_daily_rescue.gd`, `test_festival.gd`, `test_word_journal.gd`, `test_journal_search.gd`), `verify.sh full`, and `docs/captures/phase-10/*.png`.

## What Was Built
1. **Daily Rescue (`DailyRescueService` + `DailyTab`):** Unlocks after 5 campaign wins, runs with 0 hearts, selects a deterministic `YYYY-MM-DD` puzzle from the Medium-tier pool, tracks a 7-day flame cycle, grants Streak Shields (max 2) that automatically cover 1 missed day, and guards against clock rollback manipulation.
2. **Weekly Realm Festival (`FestivalService` + `DailyTab`):** Rotates realm via `ISO_week mod 4` across Ocean/Fire/Ice/Heaven, offers 10 deterministic levels per ISO week, rewards `×1.5` coins via `EconomyService.festival_reward()`, and records week badges in `save.festival.completed_weeks`.
3. **Word Journal (`word_cards.json`, `WordJournalService`, `JournalTab`, `WordCardSheet`):** Generated `614` real Word Cards from Levels 1–300 (`review_status: needs_jj_review`), deduplicated category collection on win across all modes, added 4 segments (`Word Cards`, `Rescue Log`, `Achievements`, `Stats`), live search across category titles & words (`JournalSearchInput`), and tappable `WordCardSheet` clue modal.
4. **Mode Routing:** Extended `SceneRouter`, `ArkShell`, and `main.gd` cleanly with `play_mode` (`campaign` / `daily` / `festival`) so Daily/Festival runs never overwrite campaign `current_level_index` or spend Daily hearts.

## Findings Caught & Fixed During Phase 10
1. **`LevelSchema` `sets` Type:** Initial `generate_word_cards.gd` treated `lvl["sets"]` as a `Dictionary`, producing 0 cards; fixed to iterate the `Array[Dictionary]` (`PackedStringArray` words) produced by `LevelSchema.normalize_level()`, generating all `614` authored Word Cards from Levels 1–300.

## Verification Evidence
- **Full Suite:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=50 passed=656 failed=0`, 0 engine errors, 0 forbidden strings, 0 placeholders.
- **Captures:** `12` PNGs in `docs/captures/phase-10/` (`daily_tab`, `journal_cards`, `word_card_sheet` across `375x667`..`1024x1366`) inspected with zero overlap or clipping.
- **Remaining Follow-Ups (non-blocking):** Authored clues in `ark/data/word_cards.json` are marked `needs_jj_review` for JJ copy sign-off per spec §6.11.
