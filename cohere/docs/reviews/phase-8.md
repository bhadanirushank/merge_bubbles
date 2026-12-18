# Phase 8 Fresh-Eyes Review

**Reviewed:** `git diff phase-8-start..phase-8-done`, `AC-8.1..AC-8.5`, `docs/difficulty-report.csv` (`2,350` levels), `docs/captures/phase-8/` (`8` PNGs), `tests/test_level_balance.gd` (`2,914/2,914`), and `bash scripts/verify.sh full` (`41` files, `601/601` passing, `0` failed).

## Summary
Phase 8 calibrated solver-verified move budgets across all `2,350` levels and implemented the non-blocking Name-It bonus:
- `DifficultyTiers` (`ark/systems/difficulty/difficulty_tiers.gd`) & `DifficultyService` enforce spec §6.6 tiers (`L1..5` Easy, `L6..15` Medium except `L12` Hard `🔥`, `>= 16` 10-level cycle with `🔥` Hard and `💀` Super Hard) and `1.0 / 1.5 / 2.0` reward multipliers.
- `LevelSolverTool` (`tools/level_solver.gd`, documented in `D-SOLVER`) computes exact `min_moves` independently of authored move budgets.
- `RebalanceMovesTool` (`tools/rebalance_moves.gd`) updated `data/levels/levels.json` `moves` in-place with `+8/+4/+2/+1` buffers clamped to `[min+1, original+6]`, preserved `original_moves` inside each level for lossless `--restore`, left every word/category/wave/mechanic untouched, and exported `docs/difficulty-report.csv` (`2,350/2,350` solvable, `unsolvable=0`).
- `NameItSystem` (`ark/systems/name_it/name_it_system.gd`), `LevelSession`, `ArkGameplayHUD` (`NameItRow` with `MOUSE_FILTER_IGNORE` and 3 unique same-realm choices, `3 s` auto-hide), `SaveService` (`settings.name_it_enabled = true`), and `SettingsSheet` (`NameItToggleButton`) deliver the `+15` coin bonus cleanly for `L6+`.

## Findings
- **BLOCKING:** None.
- **MINOR:** `test_all_levels_solvable.gd` runs both `LevelSolverTool.compute_min_moves()` and `LevelSolver.validate_level()` across all `2,350` levels (~35 s in `verify.sh full`), keeping full verification rigorous while still completing within ~70 s total.
- **MINOR:** `verify.sh full` continues to log `WARNING: 7 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` on process shutdown (carried over from scene tests); all `601/601` assertions and `2,914/2,914` `test_level_balance.gd` checks pass with `0` failures.

## AC Verification
- `AC-8.1`: PASS (`tests/lint/test_all_levels_solvable.gd` `4/4` + `docs/difficulty-report.csv` — `2,350/2,350` levels pass `min_moves <= moves` and `LevelSolver.validate_level()`).
- `AC-8.2`: PASS (`tests/unit/test_difficulty_tiers.gd` `29/29` — L1–5 Easy, L12 Hard `🔥`, L16+ cycle `🔥`/`💀`, and `1.5x`/`2.0x` Economy multipliers).
- `AC-8.3`: PASS (`tests/unit/test_rebalance.gd` `8/8` — buffers, `[min+1, original+6]` clamps, and `original_moves` restore round-trip verified).
- `AC-8.4`: PASS (`tests/scene/test_name_it.gd` `5/5` + `docs/captures/phase-8/name_it_gameplay_*.png` — non-blocking 3-choice same-realm row for `L6+`, `+15` coins on correct tap, off on `L1..5`).
- `AC-8.5`: PASS (`tests/unit/test_name_it_toggle.gd` `4/4` — `SettingsSheet` `NameItToggleButton` persists `name_it_enabled = false` via `SaveService` and suppresses the row).
