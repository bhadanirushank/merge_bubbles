# Normalized UI Measurements (`x/W`, `y/H`, `w/W`, `h/H`)

Measured via `measure_metrics.mjs` and `measure_detailed.mjs` across `VID_20261207_162939.mp4` (`860x1920`) vs `before_level1.mp4` (`540x960`) and `Screen Recording 2026-12-07 192153.mp4` (`540x978`).

| UI Element | Reference Target (Normalized) | Before State (`before_l1_key_1` / `cur_highres_gameplay`) | Reconstruction Action |
|---|---|---|---|
| **Moves Pill** | `x: 0.021..0.202` (`w = 0.181 W`), left-pinned | `x: 0.024..0.150` (`w = 0.126 W` on L1) | Compact pill `w ~ 0.17 W` anchored left with clean icon + bold count + `MOVES`. |
| **Level Dome (`Level N`)** | `x: 0.377..0.619` (`w = 0.242 W`), centered | Stretches with wide container | Compact dome centered over progress pill (`w ~ 0.22..0.25 W`). |
| **Level Progress Track** | `x: 0.330..0.670` (`w = 0.340 W`), centered green fill | `x: 0.174..0.781` (**`w = 0.607 W`**!), cyan fill | Remove `SIZE_EXPAND_FILL` on `lvl_wrap`; clamp width `~0.34..0.38 W` with spacers & emerald green fill. |
| **Coins & Streak Stack** | `x: 0.725..0.977` (`w ~ 0.25 W`), right-pinned | `x: 0.798..0.985` (`w = 0.187 W`) | Right-pinned crisp stack with aligned icon, `+` badge, and 5-pip green streak bar. |
| **Tutorial Banner** | `x: 0.042..0.960` (**`w = 0.919 W`**), `y ~ 0.205..0.310` | `x: 0.207..0.793` (`w = 0.585 W`), `y ~ 0.08..0.15` | Expand responsive width `~0.84..0.90 W` and drop vertical spacing below top HUD cleanly. |
| **Bottom Dock** | `x: 0.0..1.0`, `top = 0.8865 H`, **`h = 0.1135 H`**, flush bottom/sides | Floating pill `8px` insets (`top = 0.918 H`, `h = 0.082 H`) | Flush full-width dock (`bottom/left/right margin = 0`), top-only rounded corners (`26px`), deep indigo gradient, Gear left + 3 boosters right. |
| **Single Word Bubble (`Four`)** | `diamW = 0.2035 W`, `radius ~ 0.101 W` (`~52px` at `540w`) | `radius = 47.7px` (`diamW = 0.177 W`) | Increase base radius proportion smoothly (`~play_bounds.x / 10.1` capped cleanly so 5 orbs still breathe horizontally). |
