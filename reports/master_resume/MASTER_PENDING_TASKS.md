# Merge Bubbles (`cohere`) — Master Pending Tasks Checklist

**Audit Date:** 2026-12-15 (`30/30` Mascots & `30/30` Isometric Map Territories Complete)  
**Repository:** `D:\antigravity workspace\game\merge_bubbles\cohere`  
**Audit Baseline Commit:** `0dcc658` / `21aac21`  

---

## Summary Matrix

| Area | System / Feature | Status | Notes |
|---|---|---|---|
| **A** | **Kingdom Environments (30/30)** | **COMPLETED** | Ocean (`6/6`), Fire (`8/8`), Ice (`8/8`), Heaven (`8/8`) artwork, gallery previews, shaders (`EmberValleyEnv`, `FireKingdomEnv`, `IceKingdomEnv`, `starfield_bg.gdshader`), and runtime integration verified. |
| **B** | **Animal Mascots (`30/30` Complete)** | **COMPLETED** | Ocean (`6/6`), Fire (`8/8`), Ice (`8/8`), Heaven (`8/8`: Batch 1 Angel Bunny, Baby Pegasus, Celestial Unicorn, Divine Swan + Batch 2 Moonlight Kitten, Rainbow Peacock, Golden Deer, Celestial Griffin) with 5 poses each (`idle`, `win`, `sad`, `sleep`, `portrait`), localized `part_mask` animations (`species_index` `0..29`), dual-layer Peacock fan, Rescue, Gallery & Trail integration. |
| **C** | **Kingdom Gameplay Objects** | **COMPLETED** (Prototype Boundaries) | `fire_ember_valley` -> `molten_stone` (basalt visuals + 22 volcanic stone SFX WAVs); `ocean_coral_lagoon` -> `ocean_pearl`; `ice_frost_valley` (`neon_haze` alias) -> `rounded_ice_block` (12 natural 3D ice shapes, balanced seeded distribution, uniform icy-blue Stage 1 -> Turquoise Stage 2 -> Lavender-Purple Stage 3 -> Golden-White Royal Stage 4, dual-shape fusion morph, golden/blue shatter shards, 19 ice SFX WAVs + `Main.start_level()` profile sync guard). Remaining 27 themes intentionally keep `glass_orb`. |
| **D** | **Category Chain Lock** | **COMPLETED** | `chain_lock.gdshader`, `ChainLockOverlay`, 4 kingdom profiles, L21 tutorial, move rules, solver dependency check, save persistence, booster compatibility. |
| **E** | **Elemental Animal Rescue** | **COMPLETED** | `RescueBubbleEntity`, `rescue_prison.gdshader`, live mascot inside glass prison, Voronoi crack states, HUD `RescueObjectiveBar`, L31 tutorial, `+25` coin achievement, Chain Lock coexistence, persistence. |
| **F** | **Adventure Map Engine & 3D Platforms (16/16)** | **COMPLETED** | `WorldMapView`, `KingdomTrailView`, `MapCatalog` (mixed `Ocean->Fire->Ice->Heaven` `1..2350` + 19 chests), `16/16` transparent 3D pedestals, cross-kingdom `map_trail_path.gdshader`, `map_section_bg.gdshader`, `map_env.gdshader`, contrast outlines, HUD stars (`7,050` max), auto-return celebration + mascot travel, phone & tablet layout. |
| **F+** | **Three-Star Rating & Victory Progression** | **COMPLETED** | `StarRating` (`>=60%` 3★ / `>=25%` 2★ / `<25%` 1★ on spare move allowance, revive safety), OpenGL-baked 3D `icon_star_gold.png` / `icon_star_empty.png`, `SaveManager.level_stars` + `pending_celebration`, Victory & pedestal star displays. |
| **F** | **Adventure Map: Ocean 3/4 Terrains (6/6)** | **COMPLETED** | `ocean_coral_lagoon`, `ocean_lost_atlantis`, `ocean_jellyfish_forest`, `ocean_treasure_bay`, `ocean_pearl_cavern`, `ocean_midnight`. |
| **F** | **Adventure Map: Fire 3/4 Terrains (8/8)** | **COMPLETED** (Updated This Session) | Added remaining 7 (`fire_ember_valley`, `fire_crimson_dunes`, `fire_phoenix_temple`, `fire_obsidian_fortress`, `fire_blazing_forest`, `fire_dragon_summit`, `fire_eternal_sun`) alongside `fire_molten_caverns`. |
| **F** | **Adventure Map: Ice 3/4 Terrains (8/8)** | **COMPLETED** | Completed all 8 elevated 3/4 Ice terrains (`ice_glacier_palace`, `ice_winter_bloom` added alongside `ice_frost_valley`, `ice_crystal_woods`, `ice_frozen_falls`, `ice_aurora_lake`, `ice_frost_dragon`, `ice_eternal_winter`). |
| **F** | **Adventure Map: Heaven 3/4 Pathway Terrains (8/8 Dedicated)** | **COMPLETED** | Completed all 8 elevated 3/4 celestial pathway terrains (`heaven_cloud_garden` through `heaven_eternal_paradise`, zero MD5 duplicates with gameplay `themes/heaven_*.png`). |
| **G** | **Level Balancing & Vocabulary (2,350 Levels)** | **COMPLETED** | `612`-category / `3,102`-word catalog (`category_word_catalog.json`), curated ultra-easy L1–20 onboarding (`2` cats/`8`w -> `3` cats/`12`w) ramping across all 13 brackets (`10–12` cats/`40–48`w, `55%` Easy/`45%` Medium at `L2001–2350`), `<=16` wave staging, `tools/rebalance_levels.gd`, solver-verified `2,350/2,350` (`reports/campaign_rebalance_2350/`). |
| **H** | **Core Gameplay, Physics, Typography, UI, Audio** | **COMPLETED** | Soft-elastic bubble physics, angled slide fix, free drag-and-drop, synchronized word/title layout, Gallery/Settings/Languages UI, background music (`audio_manager.gd` preserved). |
| **I** | **Elemental Mystery Capsules (`464` Levels, `L60..2350`)** | **COMPLETED** | `MysteryCapsuleEntity`, `mystery_capsule.gdshader`, 4 kingdom 3D sprites (`bake_capsule_assets.gd`), 2–3 hidden words, countdown `3->2->1->0` on full category pops, 0-move free opening, `LevelSolver` cycle/dependency validation (`2,350/2,350`), L60 `capsule_intro` tutorial, Map/Preview indicators, Chain Lock + Animal Rescue combos, `test_mystery_capsules.gd` (`63/63`) + `22/22` regression suites + `reports/elemental_mystery_capsules/` evidence. |

---

## Remaining Pending Asset Checklist (`0 / 30` Remaining — All Complete)

All `30 / 30` dedicated `1080x1920` elevated 3/4 isometric Adventure Map landscapes (`Ocean 6/6`, `Fire 8/8`, `Ice 8/8`, `Heaven 8/8`) are generated, visually inspected, imported cleanly into Godot (`IMPORT_EXIT=0`, `TERRITORY_PNG_COUNT=30`, `THEME_DUPLICATES=0`), and verified across mixed kingdom progression:

1. **Ice Kingdom (`8/8` Complete):**
   - [x] `ice_glacier_palace.png` — Silver-marble & frosted-sapphire promenade leading up to crystal ice spires and pools.
   - [x] `ice_winter_bloom.png` — Frosted cobble walkway flanked by silver pergolas, crystal fountains, and glowing ice blossoms.
2. **Heaven Kingdom (`8/8` Dedicated 3/4 Pathway Terrains Complete):**
   - [x] `heaven_cloud_garden.png` — Pastel-gold & white-marble sky bridge amid cumulus terraces and blossoms.
   - [x] `heaven_golden_gates.png` — Burnished gold & ivory causeway with winged sanctuary gates and amber braziers.
   - [x] `heaven_floating_paradise.png` — White-stone arches bridging cascading waterfall sky islands.
   - [x] `heaven_celestial_lotus.png` — Mother-of-pearl lotus causeway across luminous celestial ponds and jade pavilions.
   - [x] `heaven_moon_palace.png` — Midnight-sapphire & crescent-gold terrace bridge amid domed moonlit towers.
   - [x] `heaven_rainbow_sanctuary.png` — Alabaster prism bridge arched by rainbow crystal waterfalls.
   - [x] `heaven_divine_sanctuary.png` — Vaulted white-marble temple stairway promenade with winged columns.
   - [x] `heaven_eternal_paradise.png` — Radiant pearl & star-gold pinnacle bridge ascending toward the crown citadel.
