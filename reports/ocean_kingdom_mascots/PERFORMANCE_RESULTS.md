# Performance & Memory Architecture Results

## 1. Automated Benchmark (`res://tests/test_performance.gd`)
- **Command:** `Godot_v4.7.2_console.exe --headless --path cohere --script res://tests/test_performance.gd`
- **Measured Result (`PERF_OK`):**
  - `load_ms`: `712.188 ms`
  - `bubbles`: `8`
  - `avg_ms`: `0.545 ms` (well within the `16.67 ms` 60 FPS frame budget)
  - `p95_ms`: `1.261 ms`
  - `p99_ms`: `1.462 ms`
  - `max_ms`: `1.675 ms`
  - `orphan_delta`: `0` (zero leaked nodes/resources)

## 2. Resource & GPU Memory Optimizations
- **Single Active Hero Renderer:** `HomeView` uses a single `MascotDisplay` node instead of keeping six simultaneous animated character rigs alive. Outgoing crossfade snapshots auto-free after `0.20s` (verified clean across 18 rapid switches in `test_ocean_mascots.gd`).
- **Bounded LRU Pose Cache (`MascotCatalog.MAX_POSE_CACHE = 6`) + Auto-Eviction:** Only the active theme's full-resolution `512x512` pose textures are retained (`evict_unused_except()` releases old non-default species when switching themes).
- **Lightweight Gallery Portraits (`128x128`):** Gallery Ocean theme cards and milestone unlock popups load cached `128x128` cameo portraits rather than decoding full `512x512` character sprites.
- **Shared Lightweight Shader (`mascot_character.gdshader`):** All six animal species share one compiled GL Compatibility 3.3 shader switched via `uniform int species_id`.
- **Single-Burst Overlay Node:** Tap sparkles render via a single `_MascotFxOverlay._draw()` canvas call bounded to `<= 20` active motes rather than spawning child Sprite nodes.
