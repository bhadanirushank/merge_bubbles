# Performance Results

Measured on headless Level 35 (`tests/test_performance.gd`) after all physics solver, BFS support graph, and bounce changes:

- **Level Load Time:** `30.801 ms` (`12` initial bubbles)
- **Average Frame CPU Time:** `0.405 ms`
- **95th Percentile (`p95`):** `0.781 ms`
- **99th Percentile (`p99`):** `1.004 ms`
- **Peak Frame Spike (`max`):** `1.263 ms` (`< 8%` of `16.67 ms` 60 FPS frame budget)
- **Orphan / Memory Leaks (`orphan_delta`):** `0`

OpenGL 3.3 Movie Maker renders captured smoothly at locked `30 FPS`:
- `after_level1.mp4`: `540x960`, multi-wave Level 1 playthrough
- `after_level2.mp4`: `540x960`, 20-bubble cascade + pop + wave settle
