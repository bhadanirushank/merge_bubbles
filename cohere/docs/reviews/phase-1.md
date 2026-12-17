# Phase 1 Fresh-Eyes Review

**Reviewed:** `git diff phase-1-start..phase-1-done`, `AC-1.1..AC-1.5`, `docs/captures/phase-1/` (20 PNGs), and `bash scripts/verify.sh full` (`179/179` passing).

## Summary
Phase 1 stayed within its allowed files and D-PATHS Phase 1 integration points, removed all legacy/competitor branding (`logo_merge_bubbles.png`, `"Cohere"`, `"Merge Bubbles"`, `"COH-"`) from exported paths, confirmed zero ads/IAP/network code, updated `project.godot` and `export_presets.cfg` (display name `Word Ark`, iOS preset `min_ios_version="15.6"`), introduced `BrandConfig`, `EconomyConfig`, `EconomyService`, `SaveService` (v2 atomic `.tmp -> rename`, `.bak` rotation, v1->v2 migration, roster derivation), `tools/content_lint.gd`, and `tools/level_solver.gd` skeleton, and verified `179/179` tests green with zero engine errors.

## Findings
- **BLOCKING:** None.
- **MINOR:** `splash_view.gd` still shows legacy loader tip copy (`"Connect enchanted ocean pearls to\nuncover hidden secrets!"` / `"Ocean Kingdom"`) during the loader stage; Phase 3 replaces the loader with the 12-tip Copy Deck loader (`docs/spec.md` §5.2 & §8).
- **MINOR:** In `docs/captures/phase-1/gameplay_375x667.png`, the top-left Mystery Capsule on Level 9 sits slightly behind the existing `Moves` crest at `375x667`; this is pre-existing legacy HUD/board positioning (identical to `phase-0`) and will be resolved by the Phase 6 HUD/safe-area redesign.
- **MINOR:** `SaveManager` and `GameManager` remain active as thin compatibility adapters over `SaveService` and `EconomyService` (logged in `D-PATHS`), keeping existing `test_persistence.gd` (`17/17`) and `test_characterization_core.gd` (`39/39`) green.

## AC Verification
- `AC-1.1`: PASS (`verify.sh full` forbidden scan `0` hits; `tests/lint/test_forbidden_symbols.gd` `5/5`).
- `AC-1.2`: PASS (`tests/unit/test_save_migration.gd` `53/53` across new, mid-game, and late-game fixtures).
- `AC-1.3`: PASS (`tests/unit/test_save_atomic.gd` `11/11` + `.bak` corruption recovery).
- `AC-1.4`: PASS (`tests/unit/test_economy.gd` `41/41` matching spec §6.1–6.6).
- `AC-1.5`: PASS (`tests/lint/test_content_lint.gd` `9/9` across `2,350` levels, `0` errors).
