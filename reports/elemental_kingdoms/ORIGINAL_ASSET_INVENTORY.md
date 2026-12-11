# Original Asset Inventory

All assets belong cleanly to `cohere/assets/` with zero redistribution of proprietary external game textures.

## 1. Ocean Kingdom Key Illustrations (6 Existing Approved Paintings)
Saved at `cohere/assets/textures/themes/`:
- `coral_lagoon.png` (`ocean_coral_lagoon`)
- `lost_atlantis.png` (`ocean_lost_atlantis`)
- `jellyfish_forest.png` (`ocean_jellyfish_forest`)
- `treasure_bay.png` (`ocean_treasure_bay`)
- `pearl_cavern.png` (`ocean_pearl_cavern`)
- `midnight_ocean.png` (`ocean_midnight`)

## 2. Fire, Ice & Heaven Kingdom Paintings (24 Bespoke Stylized 720x1280 Assets)
Rendered natively in Godot OpenGL 3.3 via `cohere/tools/bake_elemental_themes.gd` using domain-specific layered shaders (`SHADER_FIRE`, `SHADER_ICE`, `SHADER_HEAVEN`):
- **Fire (`fire_*.png`):** `fire_ember_valley.png`, `fire_molten_caverns.png`, `fire_crimson_dunes.png`, `fire_phoenix_temple.png`, `fire_obsidian_fortress.png`, `fire_blazing_forest.png`, `fire_dragon_summit.png`, `fire_eternal_sun.png`.
- **Ice (`ice_*.png`):** `ice_frost_valley.png`, `ice_crystal_woods.png`, `ice_frozen_falls.png`, `ice_glacier_palace.png`, `ice_aurora_lake.png`, `ice_winter_bloom.png`, `ice_frost_dragon.png`, `ice_eternal_winter.png`.
- **Heaven (`heaven_*.png`):** `heaven_cloud_garden.png`, `heaven_golden_gates.png`, `heaven_floating_paradise.png`, `heaven_celestial_lotus.png`, `heaven_moon_palace.png`, `heaven_rainbow_sanctuary.png`, `heaven_divine_sanctuary.png`, `heaven_eternal_paradise.png`.

## 3. Lightweight Gallery Thumbnails (30 × 200x310 Previews)
Downsampled via Lanczos interpolation into `cohere/assets/textures/themes/previews/<id>.png` for all 30 themes (`ocean_coral_lagoon.png` through `heaven_eternal_paradise.png`). Keeping Gallery thumbnails compact avoids decoding 30 full-size 720x1280 images into GPU memory simultaneously.

## 4. Mascot, UI & Booster Art Preserved Under `cohere/assets/`
- Mascot & loading art (`baby_octopus_mascot.png`, `mascot_octopus_win.png`, `mascot_octopus_retry.png`, `loading_octopus_bubble.png`, `merge_bubbles_logo.png`)
- Economy & UI icons (`icon_coin.png`, `icon_heart.png`, `icon_heart_x.png`, `icon_gallery.png`, `icon_trophy.png`, `icon_profile.png`, booster icons)
- User-requested background music (`cohere/assets/audio/background_music.mp3`) and sound effects.
