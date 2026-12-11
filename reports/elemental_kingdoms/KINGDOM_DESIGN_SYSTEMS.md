# Kingdom Design Systems & Shader Material Families

Each of the four kingdoms drives a synchronized triad across **Environment Shader**, **Bubble Material Family**, **HUD/Modal UI Palette**, and **Category Pop VFX**.

## 1. Ocean Kingdom (`ocean`, `kingdom_index = 0`)
- **UI Palette (`UITheme`):** Deep Ocean `#062D46`, Ocean Teal `#087F96`, Aqua Glass `#42D9D0`, Pearl Gold `#FFE0A3`, Pearl White `#E9FFF8`.
- **Background Atmosphere (`starfield_bg.gdshader`):** Caustic underwater light shafts, rising translucent micro-bubbles, turquoise water shimmer.
- **Bubble Material (`glass_bubble.gdshader`):** Translucent Aqua Water Pearl with wet rim sheen and crisp top-left highlight.
- **VFX (`particle_manager.gd`):** Rising shimmering water bubbles (`kind = 0`) + Aqua shockwave ring (`#42D9D0`).

## 2. Fire Kingdom (`fire`, `kingdom_index = 1`)
- **UI Palette (`UITheme`):** Obsidian panel, Volcanic Bronze tray `#351412`, Flame Gold `#FFC86B`, Crimson-Orange accents `#FF7E38`, Warm Ivory text.
- **Background Atmosphere (`starfield_bg.gdshader`):** Rising glowing embers (`stars` tinted golden-orange) and gentle thermal heat-shimmer light waves (kept subtle for reading comfort).
- **Bubble Material (`glass_bubble.gdshader`):** Warm Amber Flame Orb with heated golden rim highlight and deep mahogany shadow depth so crisp white centered word text remains high-contrast.
- **VFX (`particle_manager.gd`):** Radiant glowing ember sparks (`kind = 1`, `#FFAB42`) + Warm Orange shockwave ring (`#FF8736`).

## 3. Ice Kingdom (`ice`, `kingdom_index = 2`)
- **UI Palette (`UITheme`):** Arctic Navy `#0E2D49`, Glacier Slate tray `#153D60`, Frost Cyan `#8BEBFF`, Silver-White borders.
- **Background Atmosphere (`starfield_bg.gdshader`):** Gently drifting snowfall flecks and polar northern light shimmer.
- **Bubble Material (`glass_bubble.gdshader`):** Translucent Frost Glass Crystal with crisp specular diamond glint and cool glacial blue inner refraction.
- **VFX (`particle_manager.gd`):** Rotating 6-point crystalline snowflakes (`kind = 2`) + Frost Cyan shockwave ring (`#8FEAFF`).

## 4. Heaven Kingdom (`heaven`, `kingdom_index = 3`)
- **UI Palette (`UITheme`):** Twilight Lavender `#473B74`, Velvet Violet tray `#372C5F`, Celestial Gold `#FFE296`, Pearl Cream text.
- **Background Atmosphere (`starfield_bg.gdshader`):** Descending angelic golden motes, iridescent halo shimmer, soft dawn sunbeams.
- **Bubble Material (`glass_bubble.gdshader`):** Luminous Celestial Pastel Pearl with iridescent pearl rim and warm gold specular kiss.
- **VFX (`particle_manager.gd`):** Glowing golden feather/pearl motes (`kind = 3`, `#FFEBA8`) + Gold shockwave ring (`#EFC66E`).

## Visual Comparison Artifacts
- Bubble Material State Matrices (Base `1/4`, Selected, Partial `2/4`, Near `3/4`, Complete `4/4`, Invalid Flash, Frozen, Locked): [four_kingdom_bubbles.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/four_kingdom_bubbles.png)
- Gameplay HUD Synchronization: [four_kingdom_hud.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/four_kingdom_hud.png)
- Kingdom Category Pop FX: [four_kingdom_category_fx.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/four_kingdom_category_fx.png)
