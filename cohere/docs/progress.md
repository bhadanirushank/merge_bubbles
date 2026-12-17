# Progress

## Phase 0 — plan
- **Goal:** Audit the untouched Cohere / Merge Bubbles codebase (`project.godot`, rules, data counts, monetization/branding scan), document `docs/locked.md` and `docs/decisions.md` (`D-ENGINE`, `D-PATHS`, `D-MONETIZATION-FOUND`, `D-ANALYTICS`, `D-BOOSTER-NAMES`, `D-MERGE-RULE`, `D-FPS`), set up offline test runner `tests/runner/run_tests.gd` + `scripts/verify.sh` + `scripts/capture.sh` + `tools/capture/capture_runner.gd` + baseline captures, and characterize locked core gameplay (`MergeRuleEngine`, `StarRating`, `HeartRules`, `DailySpinRules`).
- **Files to add/change (Phase 0 Allowed only):** `docs/{audit,locked,decisions,progress,ac-matrix,baseline}.md`, `docs/content-review.csv`, `docs/captures/.gdignore`, `tests/{runner/run_tests.gd,lint/test_docs_present.gd,lint/test_export_excludes.gd,characterization/test_characterization_core.gd}`, `tools/capture/capture_runner.gd`, `scripts/{verify.sh,capture.sh}` (binary path + hash tool adaptation only), `export_presets.cfg` (`exclude_filter` only), `.gitignore`.
- **Tests (written first, confirmed RED before Phase 0 docs/config edits):** `tests/lint/test_docs_present.gd`, `tests/lint/test_export_excludes.gd`, `tests/characterization/test_characterization_core.gd`.
- **Risks & Mitigations:** Godot 4.7 on Windows runs under Git Bash (`D:\Git\bin\bash.exe`) with `sha256sum` instead of `shasum`; `verify.sh` / `capture.sh` detect both without changing verification semantics. `cohere/export_presets.cfg` is gitignored by root `.gitignore`; local `exclude_filter` is still updated and verified by `test_export_excludes.gd`. Capture folder uses `.gdignore` so baseline PNGs are not imported as game textures.

| Phase | Status | Start tag | Done tag | Notes / BLOCKED |
|---|---|---|---|---|
| 0 Audit & harness | DONE | phase-0-start | phase-0-done | Audited `cohere/` (`2,350` levels, `0` ads/IAP/network); added offline runner (`tests/runner/run_tests.gd`), `verify.sh`, `capture.sh`, `capture_runner.gd`, `docs/{audit,locked,decisions,baseline,ac-matrix}.md`, `content-review.csv`; `57/57` tests & `20` baseline PNGs verified. Assumptions: D-008..D-011 (`word-ark` branch, no iOS preset yet in `export_presets.cfg`, `hammer`/`Mallet` booster present). |
| 1 Rebrand, cleanup, save v2, content QA | TODO | | | |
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
