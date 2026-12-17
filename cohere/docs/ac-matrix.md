# AC Matrix

| AC | Phase | Status | Evidence (test file / capture / manual note) |
|---|---|---|---|
| AC-0.1 | Phase 0 | PASS | `bash scripts/verify.sh full` -> `--import` clean + `tests/characterization/test_characterization_core.gd` (`passed=39 failed=0`) covering L1/streak/stars, Chain Lock (L3), Subcategory (L4), Animal Rescue (L6), Mystery Capsule (L9), Frozen/Locked/Hidden/Scrambled modifiers, HeartRules, DailySpinRules, and live `main.tscn` mount |
| AC-0.2 | Phase 0 | PASS | `docs/audit.md` documents Godot `4.7.2.stable` (`gl_compatibility`), complete file tree, verified `## Rules`, `4` realms / `30` territories / `2,350` levels / `628` set IDs (`614` titles) / `3,104` unique words / `9` locales, plus `docs/content-review.csv` (`3,104` rows) & `docs/baseline.md` (`load_ms=476.046 avg_ms=0.465 orphan_delta=0`) |
| AC-0.3 | Phase 0 | PASS | `docs/locked.md` & `docs/decisions.md` (`D-ENGINE`, `D-PATHS`, `D-MONETIZATION-FOUND`, `D-ANALYTICS`, `D-BOOSTER-NAMES`, `D-MERGE-RULE`, `D-FPS`, `D-008..D-011`) with zero `{EXISTING}` tokens; verified by `tests/lint/test_docs_present.gd` (`passed=15 failed=0`) |
| AC-0.4 | Phase 0 | PASS | `export_presets.cfg` updated (`exclude_filter="tests/*, tools/*, addons/gut/*"`); verified by `tests/lint/test_export_excludes.gd` (`passed=3 failed=0`) |
| AC-0.5 | Phase 0 | PASS | `bash scripts/capture.sh 0` generated 20 OpenGL 3.3 PNGs across `375x667`, `390x844`, `430x932`, `1024x1366` under `docs/captures/phase-0/` (Home, Settings, Shop, Map, Gameplay L9); visually reviewed cleanly |
| AC-1.1 … AC-13.5 | Phase 1–13 | TODO | |
