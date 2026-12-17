# Progress

## Phase 1 — plan
- **Goal:** Remove every trace of old/competitor branding (`Cohere`, `Merge Bubbles`, `COH-`, `logo_merge_bubbles.png`) and confirm zero ad/IAP code; introduce `BrandConfig`, `SaveService` (v2 atomic save + backup + v1->v2 migration + roster derivation), `EconomyConfig` + `EconomyService` (spec §6.1–6.6), `tools/content_lint.gd`, and `tools/level_solver.gd` skeleton.
- **Files to add/change (Phase 1 Allowed only):**
  - New: `ark/config/brand_config.gd`, `ark/config/economy_config.gd`, `ark/core/save/save_service.gd`, `ark/core/economy/economy_service.gd`, `tools/content_lint.gd`, `tools/level_solver.gd` (skeleton), `tests/lint/test_forbidden_symbols.gd`, `tests/lint/test_content_lint.gd`, `tests/unit/test_save_migration.gd`, `tests/unit/test_save_atomic.gd`, `tests/unit/test_economy.gd`.
  - Integration points (D-PATHS Phase 1): `project.godot` (`config/name` & `config/description` only), `export_presets.cfg` (display name, clean bundle ID, iOS preset `15.6`), `scripts/ui/splash_view.gd` (remove `"cohere"` & `logo_merge_bubbles.png`), delete `assets/textures/logo_merge_bubbles.png*`, `scripts/core/localization.gd` (replace `"Cohere"` notices across 9 locales), `scripts/services/save_manager.gd` & `scripts/services/game_manager.gd` & `scripts/ui/modals.gd` (`WA-` ID + Save v2 & EconomyService adapters), `scripts/main.gd` (header comment), `docs/{progress,ac-matrix,decisions,content-review.csv,rules/release-checklist.md}`.
- **Tests (written first, confirmed RED before implementation):**
  - `tests/lint/test_forbidden_symbols.gd` (AC-1.1)
  - `tests/unit/test_save_migration.gd` (AC-1.2 — 3 fixtures: new, mid-game, late-game)
  - `tests/unit/test_save_atomic.gd` (AC-1.3 — interrupted `.tmp` / corrupted primary -> `.bak` recovery)
  - `tests/unit/test_economy.gd` (AC-1.4 — all §6.1–6.6 reward, tier, continue price, companion, and spend/grant cases)
  - `tests/lint/test_content_lint.gd` (AC-1.5 — 2,350-level content lint zero errors)
- **Risks & Mitigations:**
  - `verify.sh` fails on ANY `[Cc]ohere|COH-` in exported `.gd/.cfg/.json/.tscn` once `phase-1-start` is tagged -> `SaveService` normalizes player IDs by extracting numeric digits (never embedding `"COH-"`) and discovers legacy v1 saves in `user://` by scanning `*_save.json` with `version == 1` (never embedding `"cohere"`).
  - Existing `test_persistence.gd` and `test_characterization_core.gd` call `SaveManager` & `GameManager` -> keep `SaveManager` & `GameManager` public APIs intact as thin adapters over `SaveService` & `EconomyService`.

## Phase 0 — plan
- **Goal:** Audit the untouched Cohere / Merge Bubbles codebase (`project.godot`, rules, data counts, monetization/branding scan), document `docs/locked.md` and `docs/decisions.md` (`D-ENGINE`, `D-PATHS`, `D-MONETIZATION-FOUND`, `D-ANALYTICS`, `D-BOOSTER-NAMES`, `D-MERGE-RULE`, `D-FPS`), set up offline test runner `tests/runner/run_tests.gd` + `scripts/verify.sh` + `scripts/capture.sh` + `tools/capture/capture_runner.gd` + baseline captures, and characterize locked core gameplay (`MergeRuleEngine`, `StarRating`, `HeartRules`, `DailySpinRules`).
- **Files to add/change (Phase 0 Allowed only):** `docs/{audit,locked,decisions,progress,ac-matrix,baseline}.md`, `docs/content-review.csv`, `docs/captures/.gdignore`, `tests/{runner/run_tests.gd,lint/test_docs_present.gd,lint/test_export_excludes.gd,characterization/test_characterization_core.gd}`, `tools/capture/capture_runner.gd`, `scripts/{verify.sh,capture.sh}` (binary path + hash tool adaptation only), `export_presets.cfg` (`exclude_filter` only), `.gitignore`.
- **Tests (written first, confirmed RED before Phase 0 docs/config edits):** `tests/lint/test_docs_present.gd`, `tests/lint/test_export_excludes.gd`, `tests/characterization/test_characterization_core.gd`.
- **Risks & Mitigations:** Godot 4.7 on Windows runs under Git Bash (`D:\Git\bin\bash.exe`) with `sha256sum` instead of `shasum`; `verify.sh` / `capture.sh` detect both without changing verification semantics. `cohere/export_presets.cfg` is gitignored by root `.gitignore`; local `exclude_filter` is still updated and verified by `test_export_excludes.gd`. Capture folder uses `.gdignore` so baseline PNGs are not imported as game textures.

| Phase | Status | Start tag | Done tag | Notes / BLOCKED |
|---|---|---|---|---|
| 0 Audit & harness | DONE | phase-0-start | phase-0-done | Audited `cohere/` (`2,350` levels, `0` ads/IAP/network); added offline runner (`tests/runner/run_tests.gd`), `verify.sh`, `capture.sh`, `capture_runner.gd`, `docs/{audit,locked,decisions,baseline,ac-matrix}.md`, `content-review.csv`; `57/57` tests & `20` baseline PNGs verified. Assumptions: D-008..D-011 (`word-ark` branch, no iOS preset yet in `export_presets.cfg`, `hammer`/`Mallet` booster present). |
| 1 Rebrand, cleanup, save v2, content QA | DONE | phase-1-start | phase-1-done | Removed all old/competitor branding & `logo_merge_bubbles.png`, added `BrandConfig`, `EconomyConfig`, `EconomyService` (spec §6.1–6.6), `SaveService` v2 + v1 migration + derived roster, `tools/content_lint.gd`, `tools/level_solver.gd` skeleton, iOS export preset (`15.6`); `verify.sh full` `179/179` + `test_persistence.gd` `17/17` + 20 Phase 1 PNGs verified. D-012 logged. |
| 2 Design system & MotionKit | TODO | | | |
| 3 Navigation shell & router | TODO | | | |
| 4 Onboarding & cold start | TODO | | | |
| 5 Voyage Chart | TODO | | | |
| 6 Gameplay screen & results | TODO | | | |
| 7 Juice systems | TODO | | | |
| 8 Difficulty & Name-It | TODO | | | |
| 9 The Ark meta | TODO | | | |
| 10 Daily, Festival, Journal | TODO | | | |
| 11 Native plugin, a11y, l10n | TODO | | | |
| 12 Performance & polish | TODO | | | |
| 13 Compliance & release | TODO | | | |

## TODO_FROM_JJ (release blockers)
- TODO_FROM_JJ_PRIVACY_URL
- TODO_FROM_JJ_TERMS_URL
- TODO_FROM_JJ_SUPPORT_URL
- TODO_FROM_JJ_SUPPORT_EMAIL
- TODO_FROM_JJ_TRADEMARK_CHECKED
- Review `docs/content-review.csv` and `word_cards.json` entries marked `needs_jj_review`
