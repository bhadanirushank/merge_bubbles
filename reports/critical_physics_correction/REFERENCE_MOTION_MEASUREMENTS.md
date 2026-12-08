# Reference vs Baseline vs Reconstructed Motion Measurements

Measured normalized `y/H` bubble band trajectories across `30 FPS` extracted frames (`measure_motion.mjs` and `measure_after_init.mjs`):

| Metric | Original Reference (`VID_20261207_162939`, `860x1920`) | Defect Baseline (`Screen Recording 135915`, `544x982`) | Reconstructed Build (`after_level1.mp4`, `540x960`) |
|---|---|---|---|
| **Wave 0 Visible Entry -> Floor Arrival** | `~0.60s` (`meanY 0.395 -> 0.795`, settled `~1.10s`) | `0.93s` (`Summer/Winter`) to **`2.13s`** (`Spring/Autumn` split arrival!) | **`~0.70s`** (`0.40s` exit HUD -> `1.10s` floor contact, `settled ~1.40s`) |
| **Arrival Spread (First vs Last Bubble)** | Cohesive (`~0.1s`) | Split (`~1.20s` lag!) | Cohesive (`~0.08s`) |
| **Upward Impact Rebound** | Soft single bounce before settling | Dampened / suppressed | Measured `vy < -15 px/s` upward rebound verified in `test_spawn_physics.gd` |
| **Unsupported Stationary Ordinary Bubbles** | `0` | Multiple (`Cloud`, `Bread`, `Moth`, `Cricket`, `Compass` up to `30s`) | **`0`** across all waves, pops, and 50 stress seeds |
