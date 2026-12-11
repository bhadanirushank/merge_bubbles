# Complete Theme Catalog — 30 Elemental Kingdoms Environments

The `ThemeCatalog` (`cohere/scripts/core/theme_catalog.gd`) defines **30 named themes** across **4 Elemental Kingdoms**, spanning the existing 2,350-level catalog (`LevelRepository.count() == 2350`).

## Summary Distribution

| Kingdom | Key | Material Family | Theme Count | Unlock Span (Completed Levels) |
|---|---|---|---:|---|
| Ocean Kingdom | `ocean` | Water Pearl | 6 | 0 – 100 |
| Fire Kingdom | `fire` | Amber Flame Orb | 8 | 120 – 1,850 |
| Ice Kingdom | `ice` | Frost Glass Crystal | 8 | 150 – 2,050 |
| Heaven Kingdom | `heaven` | Celestial Pastel Pearl | 8 | 180 – 2,300 |

## Full 30-Theme Progression & Asset Mapping

| # | Theme ID | Display Name | Kingdom | Unlocked After (Levels) | Background Asset | Preview Asset |
|---:|---|---|---|---:|---|---|
| 1 | `ocean_coral_lagoon` | Coral Lagoon | Ocean | 0 | `res://assets/textures/themes/coral_lagoon.png` | `res://assets/textures/themes/previews/ocean_coral_lagoon.png` |
| 2 | `ocean_lost_atlantis` | Lost Atlantis | Ocean | 10 | `res://assets/textures/themes/lost_atlantis.png` | `res://assets/textures/themes/previews/ocean_lost_atlantis.png` |
| 3 | `ocean_jellyfish_forest` | Jellyfish Forest | Ocean | 20 | `res://assets/textures/themes/jellyfish_forest.png` | `res://assets/textures/themes/previews/ocean_jellyfish_forest.png` |
| 4 | `ocean_treasure_bay` | Treasure Bay | Ocean | 35 | `res://assets/textures/themes/treasure_bay.png` | `res://assets/textures/themes/previews/ocean_treasure_bay.png` |
| 5 | `ocean_pearl_cavern` | Pearl Cavern | Ocean | 60 | `res://assets/textures/themes/pearl_cavern.png` | `res://assets/textures/themes/previews/ocean_pearl_cavern.png` |
| 6 | `ocean_midnight` | Midnight Ocean | Ocean | 100 | `res://assets/textures/themes/midnight_ocean.png` | `res://assets/textures/themes/previews/ocean_midnight.png` |
| 7 | `fire_ember_valley` | Ember Valley | Fire | 120 | `res://assets/textures/themes/fire_ember_valley.png` | `res://assets/textures/themes/previews/fire_ember_valley.png` |
| 8 | `ice_frost_valley` | Frost Valley | Ice | 150 | `res://assets/textures/themes/ice_frost_valley.png` | `res://assets/textures/themes/previews/ice_frost_valley.png` |
| 9 | `heaven_cloud_garden` | Cloud Garden | Heaven | 180 | `res://assets/textures/themes/heaven_cloud_garden.png` | `res://assets/textures/themes/previews/heaven_cloud_garden.png` |
| 10 | `fire_molten_caverns` | Molten Caverns | Fire | 220 | `res://assets/textures/themes/fire_molten_caverns.png` | `res://assets/textures/themes/previews/fire_molten_caverns.png` |
| 11 | `ice_crystal_woods` | Crystal Woods | Ice | 260 | `res://assets/textures/themes/ice_crystal_woods.png` | `res://assets/textures/themes/previews/ice_crystal_woods.png` |
| 12 | `heaven_golden_gates` | Golden Gates | Heaven | 300 | `res://assets/textures/themes/heaven_golden_gates.png` | `res://assets/textures/themes/previews/heaven_golden_gates.png` |
| 13 | `fire_crimson_dunes` | Crimson Dunes | Fire | 350 | `res://assets/textures/themes/fire_crimson_dunes.png` | `res://assets/textures/themes/previews/fire_crimson_dunes.png` |
| 14 | `ice_frozen_falls` | Frozen Falls | Ice | 400 | `res://assets/textures/themes/ice_frozen_falls.png` | `res://assets/textures/themes/previews/ice_frozen_falls.png` |
| 15 | `heaven_floating_paradise` | Floating Paradise | Heaven | 460 | `res://assets/textures/themes/heaven_floating_paradise.png` | `res://assets/textures/themes/previews/heaven_floating_paradise.png` |
| 16 | `fire_phoenix_temple` | Phoenix Temple | Fire | 520 | `res://assets/textures/themes/fire_phoenix_temple.png` | `res://assets/textures/themes/previews/fire_phoenix_temple.png` |
| 17 | `ice_glacier_palace` | Glacier Palace | Ice | 590 | `res://assets/textures/themes/ice_glacier_palace.png` | `res://assets/textures/themes/previews/ice_glacier_palace.png` |
| 18 | `heaven_celestial_lotus` | Celestial Lotus | Heaven | 660 | `res://assets/textures/themes/heaven_celestial_lotus.png` | `res://assets/textures/themes/previews/heaven_celestial_lotus.png` |
| 19 | `fire_obsidian_fortress` | Obsidian Fortress | Fire | 740 | `res://assets/textures/themes/fire_obsidian_fortress.png` | `res://assets/textures/themes/previews/fire_obsidian_fortress.png` |
| 20 | `ice_aurora_lake` | Aurora Lake | Ice | 820 | `res://assets/textures/themes/ice_aurora_lake.png` | `res://assets/textures/themes/previews/ice_aurora_lake.png` |
| 21 | `heaven_moon_palace` | Moon Palace | Heaven | 910 | `res://assets/textures/themes/heaven_moon_palace.png` | `res://assets/textures/themes/previews/heaven_moon_palace.png` |
| 22 | `fire_blazing_forest` | Blazing Forest | Fire | 1000 | `res://assets/textures/themes/fire_blazing_forest.png` | `res://assets/textures/themes/previews/fire_blazing_forest.png` |
| 23 | `ice_winter_bloom` | Winter Bloom | Ice | 1100 | `res://assets/textures/themes/ice_winter_bloom.png` | `res://assets/textures/themes/previews/ice_winter_bloom.png` |
| 24 | `heaven_rainbow_sanctuary` | Rainbow Sanctuary | Heaven | 1220 | `res://assets/textures/themes/heaven_rainbow_sanctuary.png` | `res://assets/textures/themes/previews/heaven_rainbow_sanctuary.png` |
| 25 | `fire_dragon_summit` | Dragon's Summit | Fire | 1350 | `res://assets/textures/themes/fire_dragon_summit.png` | `res://assets/textures/themes/previews/fire_dragon_summit.png` |
| 26 | `ice_frost_dragon` | Frost Dragon Realm | Ice | 1500 | `res://assets/textures/themes/ice_frost_dragon.png` | `res://assets/textures/themes/previews/ice_frost_dragon.png` |
| 27 | `heaven_divine_sanctuary` | Divine Sanctuary | Heaven | 1670 | `res://assets/textures/themes/heaven_divine_sanctuary.png` | `res://assets/textures/themes/previews/heaven_divine_sanctuary.png` |
| 28 | `fire_eternal_sun` | Eternal Sun | Fire | 1850 | `res://assets/textures/themes/fire_eternal_sun.png` | `res://assets/textures/themes/previews/fire_eternal_sun.png` |
| 29 | `ice_eternal_winter` | Eternal Winter | Ice | 2050 | `res://assets/textures/themes/ice_eternal_winter.png` | `res://assets/textures/themes/previews/ice_eternal_winter.png` |
| 30 | `heaven_eternal_paradise` | Eternal Paradise | Heaven | 2300 | `res://assets/textures/themes/heaven_eternal_paradise.png` | `res://assets/textures/themes/previews/heaven_eternal_paradise.png` |

## Legacy Save Migration (`LEGACY_THEME_MIGRATION`)

Existing player save IDs from early Cosmic prototypes (`space`, `cloudy_blue`, `golden_coast`, `violet_sky`, `blue_beam`, `emerald_fields`, etc.) and Phase-1 Ocean aliases (`coral_lagoon`, `lost_atlantis`, `jellyfish_forest`, `treasure_bay`, `pearl_cavern`, `midnight_ocean`) automatically migrate in `SaveManager.sanitize()` via `ThemeCatalog.normalize_theme_id()`.

Reference visual proof: [all_30_themes_sheet.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/all_30_themes_sheet.png).
