# Phase 0 Baseline Metrics & Screen Captures

- **Captured:** 2026-12-17 (`phase-0-start`, commit `b31932f`)
- **Platform / Driver:** Windows 11 desktop · Godot `4.7.2.stable` · OpenGL `3.3.0` (`gl_compatibility`, NVIDIA GeForce GTX 1650)

## 1. Performance & Load Timing Baseline
Measured via `res://tests/test_performance.gd` (`10` bubbles simulated on live `BoardController`):
- **Scene + LevelRepository Load (`load_ms`):** `476.046 ms` (includes initial parse of `2,350` levels from `levels.json` and `main.tscn` instantiation)
- **Gameplay Frame Time (`avg_ms`):** `0.465 ms`
- **p95 Frame Time (`p95_ms`):** `1.023 ms`
- **p99 Frame Time (`p99_ms`):** `1.445 ms`
- **Max Frame Time (`max_ms`):** `1.743 ms`
- **Orphan Node Delta (`orphan_delta`):** `0`

## 2. Baseline Visual Captures (`docs/captures/phase-0/`)
Generated via `bash scripts/capture.sh 0` across 4 required resolutions (`375x667`, `390x844`, `430x932`, `1024x1366`), totaling 20 PNGs:
- `home_<size>.png` — Pre-rebrand Cohere Home (`Level 9`, `HeroMascotDisplay`, Hearts/Coins/Settings HUD, Gallery/Map medallions)
- `popup_settings_<size>.png` — Settings popup (Sound/Music/Haptics, Languages, Privacy, Terms, `COH-10042` User-Id, Support)
- `popup_shop_<size>.png` — Cosmic Supply shop (coin-only booster purchases at `1200` coins, Practice Pouch `+250 Coins`)
- `map_<size>.png` — Adventure Trail map (`Elemental Compass HUD`, filter tabs, virtualized level platforms, companion)
- `gameplay_<size>.png` — Level 9 Ocean (`Mystery Capsule` + golden/cyan bubbles, Moves/Progress/Streak HUD, 5-slot bottom toolbar)
