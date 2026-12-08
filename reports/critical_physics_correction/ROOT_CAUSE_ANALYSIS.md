# Root Cause Analysis — Floating & Slow-Falling Bubbles

Reproduced directly on unmodified `cohere` HEAD `ca644c8` and analyzed against `Screen Recording 2026-12-08 135915.mp4` (`84.80s`, `544x982`, `30 FPS`).

## Four Interlocking Solver Bugs Identified

1. **Unconditional Total-Velocity Braking (`0.86^8 = 0.299/frame`) Inside Substep Loop:**
   - Old `board_controller.gd` applied `a.velocity *= CONTACT_DAMPING` (`0.86`) whenever `abs(vn) < 85.0` across all `8` substeps per frame.
   - When two falling bubbles lightly brushed in midair (`Spring` + `Autumn`, `Cloud` + `Bread`), their relative normal velocity was ~`0`, multiplying BOTH bubbles' falling vertical velocities by **`0.299` every frame** (`Autumn` & `Bread/Cloud` slowed to `17.8 px/s` and `68.0 px/s` while neighbors accelerated cleanly at `1464 px/s`).
2. **One-Hop Non-Transitive Local `supported` Check:**
   - Old `_physics_process` set `supported[a.bubble_id] = true` whenever `normal.y > 0.10` with any neighbor `b`, regardless of whether `b` itself was touching the floor or falling through midair.
   - When `Spring` + `Autumn` slowed to `17.8 px/s`, `Autumn` logged `Autumn(y=269.8, vy=0.0, slp=true)` while `Spring` accelerated downward from beneath it.
3. **Blind Board-Wide Force-Sleeping on Settle:**
   - When `max_spd <= settle_limit` held for `0.14s` (e.g., at a bounce apex or slow contact), old lines `for n in nodes: n.is_sleeping = true` forced every node — including unsupported airborne `Moth` (`def_45_moth_cricket.png`) and `Compass` (`def_82_level2_compass.png`) — into `is_sleeping = true`, skipping gravity indefinitely.
4. **Missing Floor-Rooted Re-Evaluation & Impulse Leak Into Sleeping Bodies:**
   - `_wake_near(pop_pos, radius * 5.0)` missed chained dependents farther away (`Cricket` after `Workshop` pop), and old `if n.is_sleeping: continue` never re-verified whether sleeping bubbles still had floor support.
