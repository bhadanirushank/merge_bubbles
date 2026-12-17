# Phase 3 Fresh-Eyes Review

**Reviewed:** `git diff phase-3-start..phase-3-done`, `AC-3.1..AC-3.5`, `docs/captures/phase-3/` (28 PNGs), and `bash scripts/verify.sh full` (`18` files, `300/300` passing, `0` failed).

## Summary
Phase 3 delivered the persistent Word Ark navigation shell (`ArkShell`), `SceneRouter` autoload (`tide_wipe` / `fade` transitions, single active screen stack, sheet stack, `InputGuard` locking, Godot 4 threaded preloading), `HeartsService` adapter, `ArkSplash` -> `ArkLoader` -> `OnboardingEntry` / `ArkShell` boot flow, four functional tabs (`Ark`, `Voyage`, `Daily`, `Journal`), `HeartsSheet`, full offline-safe `SettingsSheet` (audio, language, accessibility, bundled Privacy/Terms/Support notices, Copy Player ID, About), and embedded gameplay launch/exit in `scripts/main.gd`. Captures across `375x667`, `390x844`, `430x932`, and `1024x1366` show clean safe-area compliance, clear hierarchy, and zero overlapping controls.

## Findings
- **BLOCKING:** None.
- **MINOR:** In `docs/captures/phase-3/splash_390x844.png`, the small procedural `Panel` bubble dots in `ark_splash.gd` show a faint vertical center seam at small diameters in `gl_compatibility`; replacing `Panel` with a smooth circular draw or radial gradient dot is trivial if touched later.
- **MINOR:** `verify.sh full` reports `WARNING: 3 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` during headless exit after `test_tab_stress.gd` / `test_text_fit.gd`; all 300 assertions pass with `0` failures and `orphan_delta <= 0` per scene suite.
- **MINOR:** `onboarding_entry.gd` marks `onboarding_done = true` immediately on button tap as a Phase 3 stub; Phase 4 replaces this with full Beat 1–4 progression where `onboarding_done = true` is set only on completing Beat 3 / onboarding (or after Skip -> Beat 2 L1 completion).

## AC Verification
- `AC-3.1`: PASS (`tests/scene/test_boot_flow.gd` `11/11` + `docs/captures/phase-3/{splash,loader}_*.png`).
- `AC-3.2`: PASS (`tests/scene/test_tab_stress.gd` `5/5`, 50 rapid tab switches with `visible_tab_count == 1`).
- `AC-3.3`: PASS (`tests/scene/test_sheet_dismiss.gd` `8/8`, scrim tap + swipe-down dismiss).
- `AC-3.4`: PASS (`tests/scene/test_shell_safe_area.gd` `25/25` + `28` Phase 3 PNGs across 4 viewports).
- `AC-3.5`: PASS (`tests/unit/test_settings_persist.gd` `19/19`, immediate apply + disk persistence).
