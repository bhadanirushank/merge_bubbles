# Performance rules
- Targets: 60 fps (16.7 ms) median; p95 ≤ 25 ms; no hitch > 50 ms after first load; cold start ≤ 3.5 s (iPhone 11-class); memory peak ≤ 400 MB; IPA size growth ≤ 15% vs baseline.
- Load realm backdrops on demand; keep at most current + adjacent realm in memory.
- Pool: FX nodes, particles, coins, toasts, grid cells, bubbles' overlay badges.
- Particles: cap 64 per emitter on phones; disable in Reduce Motion; low-power mode when the device reports thermal pressure is not available → keep caps conservative.
- UI textures: use atlases where possible; compressed imports for large images per platform rules of D-ENGINE.
- Avoid `get_node` in loops; cache references. Avoid string building per frame.
