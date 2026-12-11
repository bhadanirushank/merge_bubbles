# Underwater Environments & Background Art Report (`BACKGROUND_ART_REPORT.md`)

## Ocean World Gallery Catalog (`cohere/scripts/core/theme_catalog.gd`)
The Theme Gallery presents Ocean Kingdom underwater worlds on a responsive 3-column phone grid (4-column on tablets) with `1:1.55` portrait card proportions:

| Theme ID | Display Name | Unlock Milestone | Artwork / Visual Source |
|---|---|---|---|
| `coral_lagoon` | Coral Lagoon | Default (0 levels) | `res://assets/textures/themes/coral_lagoon.png` (`540x960`) |
| `lost_atlantis` | Lost Atlantis | Complete 10 levels | `res://assets/textures/themes/lost_atlantis.png` (`540x960`) |
| `jellyfish_forest` | Jellyfish Forest | Complete 20 levels | `res://assets/textures/themes/jellyfish_forest.png` (`540x960`) |
| `treasure_bay` | Treasure Bay | Complete 35 levels | `res://assets/textures/themes/treasure_bay.png` (`540x960`) |
| `pearl_cavern` | Pearl Cavern | Complete 60 levels | `res://assets/textures/themes/pearl_cavern.png` (`540x960`) |
| `midnight_ocean` | Midnight Ocean | Complete 100 levels | `res://assets/textures/themes/midnight_ocean.png` (`540x960`) |

All 24 additional progression milestones (`80`, `130..2300` levels) were retained in `ThemeCatalog` with ocean-themed palettes and names (`Seafoam Shelf`, `Sapphire Current`, `Kelp Sanctuary`, ..., `Ocean Kingdom`), rendering live ocean-depth shader previews inside unlocked Gallery cards. Legacy saved IDs (`space`, `cloudy_blue`, `golden_coast`, `violet_sky`, `blue_beam`, `blush_dawn`) migrate safely via `ThemeCatalog.migrate_theme_id` and `SaveManager.validate_and_sanitize`.

## Asset Production Note
Because the external image generation tool hit a ~5-hour `RESOURCE_EXHAUSTED` capacity quota after generating the 4 hero mascot poses, the 3D logo, `coral_heart`, `merge_link`, and 5 of the 6 portrait Ocean World paintings (`coral_lagoon`, `lost_atlantis`, `jellyfish_forest`, `pearl_cavern`, `midnight_ocean`), the remaining 6th portrait scene (`treasure_bay.png`) and stylized 3D-shaded UI/booster icons (`icon_coin`, `icon_lightbulb`, `icon_compass`, `icon_trophy`, `icon_gallery`, `icon_heart_x`, `icon_home_feature_card`, `icon_gear`, `icon_close`, `icon_palette`, `icon_lock`) were rendered cleanly to high-resolution PNGs via Godot OpenGL 3.3 GLSL Viewport baking (`cohere/tools/bake_ocean_assets.gd`) and verified visually on `ocean_asset_contact_sheet.png`.
