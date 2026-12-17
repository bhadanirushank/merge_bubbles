# Testing rules
- Framework: GUT (dev-only) or the in-repo runner chosen in Phase 0. Tests live in `res://tests/{unit,scene,lint,perf,characterization}`.
- Tests first; confirm red; lock with `.phase-lock` (paths + sha256). verify.sh fails if a locked test changed during the phase.
- Unit tests: pure logic (economy, streaks, seeds, solver, save migration). No real time: inject a `Clock` interface (`now_unix()`, `local_date()`); tests use a fake clock.
- Scene tests: instantiate scenes, simulate input via `InputEventScreenTouch`/`InputEventMouseButton`, await frames, assert node states, assert no orphans (GUT `assert_no_new_orphans`) where supported.
- Characterization tests: lock current gameplay outcomes; must stay green from Phase 0 to Phase 13.
- Lint tests: content, forbidden symbols, l10n keys, export excludes, store metadata, release gate.
- Perf tests: measure frame times with `Performance` monitors over N frames under scripted actions; thresholds in tasks.md.
- Captures: `scripts/capture.sh <phase>` writes PNGs for registered screens at 375×667, 390×844, 430×932, 1024×1366 with debug safe-area insets (top 47/59, bottom 34 for phones; 24/20 for iPad).
- Never mark an AC PASS without evidence path in ac-matrix.md.
