# Phase 4 Fresh-Eyes Review

**Reviewed:** `git diff phase-4-start..phase-4-done`, `AC-4.1..AC-4.5`, `docs/captures/phase-4/` (`36` PNGs), and `bash scripts/verify.sh full` (`22` files, `365/365` passing, `0` failed).

## Summary
Phase 4 delivered the Word Ark cold-start onboarding flow (`ark/data/onboarding.json`, `OnboardingService` with 9-locale Copy Deck registration, `OnboardingStorm` Beat 1 with 1.5 s Skip reveal, `RescuePodOverlay` Beat 2 non-blocking Pip indicator on Level 1, `FirstRescueCard` Beat 3 crack/hop sequence + Pip & Word Cards grant, `ArkTab` Beat 4 coach mark + Roster preview, and the one-time `ReturningPlayerSheet` for migrated saves). Captures across `375x667`, `390x844`, `430x932`, and `1024x1366` in `en`, `de`, and `ja` show clean layout, legible Copy Deck strings, and zero text truncation.

## Findings
- **BLOCKING:** None.
- **MINOR:** A leftover gitignored `.phase-lock` file remained on disk after `phase-4-done`; remove it cleanly before locking Phase 5 tests.
- **MINOR:** In `docs/captures/phase-4/beat1_storm_en_375x667.png`, the procedural `Panel` drifting bubbles in `onboarding_storm.gd` show the same faint vertical center seam in `gl_compatibility` noted for `ark_splash.gd` in `reviews/phase-3.md`.
- **MINOR:** In `docs/captures/phase-4/beat4_ark_en_375x667.png`, `"Coral Lagoon · Ocean Kingdom"` sits right at the scroll fold above `ArkTabBar` at `375x667` (scrollable, not clipped; `test_shell_safe_area.gd` passes).
- **MINOR:** In `docs/captures/phase-4/beat4_ark_de_375x667.png`, pre-existing Phase 3 `ArkTab` chrome strings (`Set Sail`, `Friends`, `Backdrop`, `Ark Roster`) remain in English until the Phase 11 localization pass, while all Phase 4 onboarding copy is localized across `en`, `de`, and `ja`.
- **MINOR:** `verify.sh full` still reports `WARNING: 5 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` on process shutdown (carried over from Phase 3 scene tests); all `365/365` assertions pass with `0` failures.

## AC Verification
- `AC-4.1`: PASS (`tests/unit/test_onboarding_state.gd` `31/31` — Pip in roster, Companion set, Word Cards in Journal, `onboarding_done = true`).
- `AC-4.2`: PASS (`tests/scene/test_onboarding_skip.gd` `15/15` — Skip reveals at 1.5 s, launches Level 1 with `RescuePodOverlay`, and grants Pip on win).
- `AC-4.3`: PASS (`tests/scene/test_cold_start_nonempty.gd` `8/8` — Ark, Voyage, Daily, and Journal tabs all populated after onboarding).
- `AC-4.4`: PASS (`tests/scene/test_returning_sheet.gd` `11/11` — migrated save skips onboarding and displays `ReturningPlayerSheet` once).
- `AC-4.5`: PASS (`bash scripts/capture.sh 4` `36` PNGs across `en`/`de`/`ja` and `375x667`..`1024x1366` with zero truncation).
