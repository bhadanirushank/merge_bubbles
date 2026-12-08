# Current Game Defect Audit

Defect baselines analyzed:
- User recording: `C:\Users\rushank\Videos\Screen Recordings\Screen Recording 2026-12-07 192153.mp4` (`540x978`, `30 FPS`, `56.333s`, `1690` frames)
- Deterministic Level 1 capture (HEAD `3a76c83`): `before_level1.mp4` (`540x960`, `30 FPS`, `8.40s`, `252` frames)
- Deterministic Level 2 capture (HEAD `3a76c83`): `before_level2.mp4` (`540x960`, `30 FPS`, `9.80s`, `294` frames)

## Major Commercial-Quality Defects Identified

1. **Flat Background (`shaders/starfield_bg.gdshader`):** Simple procedural cosine diagonal glow + sparse white pixel stars (`galaxyAvgRGB: [6.2, 15.5, 38.2]` on Level 1 vs rich deep-blue/teal cosmic nebula `[6.7, 46.5, 79.6]` in reference `ref_highres_gameplay.png`).
2. **Harsh Dual-Ring Dark Glass Bubbles (`shaders/glass_bubble.gdshader`):** Strong outer crisp white ring (`crisp_edge * 0.72`) paired with inner bright ring around a very dark interior (`center_alpha = 0.11`) looks thin/wireframe instead of volumetric soft-shaded translucent glass orbs.
3. **Interpenetrating Settled Bubbles (`AnimationConfig.SOFT_OVERLAP_FACTOR = 0.94`):** Resting bubbles overlap neighbors by up to 12-14% (`cur_highres_gameplay.png`: `Pancake/Flour/Waffle/Glacier/Linen`), vs crisp tangent-touching separation in reference.
4. **Thin Un-Rounded System Font (`BubbleEntity` & `UITheme`):** No custom chunky rounded bold font in `cohere/assets/fonts/`. Labels like `Pancake` and `Oatmeal` look narrow and crisp-less vs chunky rounded bold lettering (`Fredoka`).
5. **Stretched Top Level Bar (`game_hud.gd`):** `Level 1 / 0/6` bar expands across `60.7%` of screen width (`x: 0.174..0.781` in `before_l1_key_1.png`), nearly colliding with Moves and Coins pills instead of reference's compact `34.0%` centered capsule, and fills cyan `#34D6FF` instead of bright emerald green.
6. **Floating Lavender Bottom Dock (`game_hud.gd`):** Uses `8px` side/bottom margins (`heightNorm: 0.0818` floating pill) instead of grounded flush deep indigo dock (`heightNorm: 0.1135`, top corners rounded, Gear left, 3 boosters grouped right).
7. **Horizontal Line Spawning (`board_controller.gd._spawn_wave_views`):** Spawns bubbles in uniform width-spanning columns (`x = 0.08..0.92`), causing 4-bubble spawns (`Spring..Winter`, `Cinnamon..Saffron`) to drop as flat horizontal lines rather than centered organic clusters.
8. **Weak Category Pop Fountain & Merge Absorption (`particle_manager.gd`, `board_controller.gd`):** Category pop spawns 14 faint circles from near board bottom instead of ~30 radiant translucent glass highlight bubbles erupting from `pop_pos`. Merge donor shrinks to `0.2` visible tiny text inside target (`cur_highres_cat_pop.png`: tiny `Yeast Butter` artifact).
9. **Double-Text Tutorial Ghost (`before_l1_key_1.png`):** `TutorialGhostBubble` renders with high opaque font outline overlapping source/target text (`AutuAutumninter`) rather than a soft translucent milky ghost copy.
