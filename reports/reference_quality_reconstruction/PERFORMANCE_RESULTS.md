# Performance Results

Measured via `cohere/tests/test_performance.gd` on the heaviest authored stage (Level 35: `Grand Cosmic Finale`) after all shader, cluster-physics, font, HUD, and particle changes:

- **Scene Load Time (`load_ms`):** `27.994 ms`
- **Active Bubbles Benchmarked:** `12` initial wave bubbles (8-substep cluster physics + `glass_bubble.gdshader` + `starfield_bg.gdshader` + `Fredoka 700` font variation + 48-mote pool)
- **Average Frame Time (`avg_ms`):** `0.309 ms`
- **95th Percentile (`p95_ms`):** `0.595 ms`
- **99th Percentile (`p99_ms`):** `0.716 ms`
- **Peak Spike Frame (`max_ms`):** `0.919 ms` (well below `16.67 ms` 60 FPS mobile frame budget)
- **Memory / Node Leak (`orphan_delta`):** `0` orphaned objects after free.
- **OpenGL 3.3 Movie Maker Renders Verified:**
  - `after_level1.mp4`: `540x960`, `30 FPS`, `10.900s` (`327` frames)
  - `after_level2.mp4`: `540x960`, `30 FPS`, `11.933s` (`358` frames)
  - `after_level3.mp4`: `540x960`, `30 FPS`, `11.933s` (`358` frames)
