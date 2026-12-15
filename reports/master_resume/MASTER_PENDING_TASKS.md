# Merge Bubbles (`cohere`) — Master Pending Tasks Checklist

**Audit Date:** 2026-12-15 (Live Quota Check: `15:10:26+05:30` / `09:40:26Z`)  
**Repository:** `D:\antigravity workspace\game\merge_bubbles\cohere`  
**Audit Baseline Commit:** `0dcc658`  

---

## Summary Matrix

| Area | System / Feature | Status | Notes |
|---|---|---|---|
| **A** | **Kingdom Environments (30/30)** | **COMPLETED** | Ocean (`6/6`), Fire (`8/8`), Ice (`8/8`), Heaven (`8/8`) artwork, gallery previews, shaders (`EmberValleyEnv`, `FireKingdomEnv`, `IceKingdomEnv`, `starfield_bg.gdshader`), and runtime integration verified. |
| **B** | **Animal Mascots (22/22)** | **COMPLETED** | Ocean (`6/6`), Fire (`8/8`), Ice (`8/8`) with 5 poses each (`idle`, `win`, `sad`, `sleep`, `portrait`), species animations (`0..21`), Rescue & Trail integration. Heaven uses clean `mascot_ocean_octopus` fallback (separate Heaven mascots never requested). |
| **C** | **Kingdom Gameplay Objects** | **COMPLETED** (Prototype Boundaries) | `fire_ember_valley` -> `molten_stone` (`molten_stone.gdshader`, basalt textures, 4 stages, VFX); `ocean_coral_lagoon` -> `ocean_pearl` (`ocean_pearl.gdshader`, pearl textures, 4 stages, VFX). Remaining 28 themes intentionally keep `glass_orb`. |
| **D** | **Category Chain Lock** | **COMPLETED** | `chain_lock.gdshader`, `ChainLockOverlay`, 4 kingdom profiles, L21 tutorial, move rules, solver dependency check, save persistence, booster compatibility. |
| **E** | **Elemental Animal Rescue** | **COMPLETED** | `RescueBubbleEntity`, `rescue_prison.gdshader`, live mascot inside glass prison, Voronoi crack states, HUD `RescueObjectiveBar`, L31 tutorial, `+25` coin achievement, Chain Lock coexistence, persistence. |
| **F** | **Adventure Map Engine & 3D Platforms (16/16)** | **COMPLETED** | `WorldMapView`, `KingdomTrailView`, `MapCatalog` (mixed `Ocean->Fire->Ice->Heaven` `1..2350` + 19 chests), `16/16` transparent 3D pedestals, cross-kingdom `map_trail_path.gdshader`, `map_section_bg.gdshader`, `map_env.gdshader`, contrast outlines, HUD stars (`7,050` max), auto-return celebration + mascot travel, phone & tablet layout. |
| **F+** | **Three-Star Rating & Victory Progression** | **COMPLETED** | `StarRating` (`>=60%` 3★ / `>=25%` 2★ / `<25%` 1★ on spare move allowance, revive safety), OpenGL-baked 3D `icon_star_gold.png` / `icon_star_empty.png`, `SaveManager.level_stars` + `pending_celebration`, Victory & pedestal star displays. |
| **F** | **Adventure Map: Ocean 3/4 Terrains (6/6)** | **COMPLETED** | `ocean_coral_lagoon`, `ocean_lost_atlantis`, `ocean_jellyfish_forest`, `ocean_treasure_bay`, `ocean_pearl_cavern`, `ocean_midnight`. |
| **F** | **Adventure Map: Fire 3/4 Terrains (8/8)** | **COMPLETED** (Updated This Session) | Added remaining 7 (`fire_ember_valley`, `fire_crimson_dunes`, `fire_phoenix_temple`, `fire_obsidian_fortress`, `fire_blazing_forest`, `fire_dragon_summit`, `fire_eternal_sun`) alongside `fire_molten_caverns`. |
| **F** | **Adventure Map: Ice 3/4 Terrains (6/8)** | **PARTIALLY COMPLETED** (6 Done, 2 Quota-Blocked) | Completed: `ice_frost_valley`, `ice_crystal_woods`, `ice_frozen_falls`, `ice_aurora_lake`, `ice_frost_dragon`, `ice_eternal_winter`. Remaining blocked (`HTTP 429` verified `09:40:26Z`, reset `3h44m24s`): `ice_glacier_palace`, `ice_winter_bloom`. |
| **F** | **Adventure Map: Heaven 3/4 Pathway Terrains (0/8 Dedicated)** | **BLOCKED (HTTP 429)** | Currently `map/territories/heaven_*.png` contain MD5-identical copies of `themes/heaven_*.png` (upright painterly sky artwork works cleanly with `map_section_bg.gdshader`, but lacks dedicated elevated 3/4 isometric central pathway art). |
| **G** | **Level Balancing & Vocabulary (2,350 Levels)** | **COMPLETED** | `611`-category / `3,099+`-word database, tiered Easy/Medium progression, solver-verified `2,350/2,350`. |
| **H** | **Core Gameplay, Physics, Typography, UI, Audio** | **COMPLETED** | Soft-elastic bubble physics, angled slide fix, free drag-and-drop, synchronized word/title layout, Gallery/Settings/Languages UI, background music (`audio_manager.gd` preserved). |

---

## Remaining Pending Asset Checklist (`10 / 30` Dedicated Isometric Maps)

All remaining `10 / 30` landscapes remain strictly blocked by `image-generator` capacity/quota — re-verified live on `ice_glacier_palace_map` at `2026-12-15T15:10:26+05:30` (`09:40:26Z`): `HTTP 429 RESOURCE_EXHAUSTED` (`You have exhausted your capacity on this model. Your quota will reset after 3h44m24s.` -> expected reset `~18:54:50+05:30`). Per Quality Override, **zero** crude SVG or placeholder replacements were generated:

1. **Ice Kingdom (2 remaining isometric maps -> `cohere/assets/textures/map/territories/` @ `1080x1920`):**
   - [ ] `ice_glacier_palace.png` — Elevated 3/4 crystal palace spires, silver-marble promenade, sapphire palace windows.
   - [ ] `ice_winter_bloom.png` — Elevated 3/4 frozen garden walkway, glowing ice blossoms, frosted pergolas.
2. **Heaven Kingdom (8 dedicated 3/4 winding-pathway isometric map upgrades -> `cohere/assets/textures/map/territories/` @ `1080x1920`):**
   - [ ] `heaven_cloud_garden.png` — Dedicated 3/4 cloud-garden sky bridge & blossom terrace road.
   - [ ] `heaven_golden_gates.png` — Dedicated 3/4 golden arch bridge & celestial gates.
   - [ ] `heaven_floating_paradise.png` — Dedicated 3/4 suspended waterfall islands & marble footpath.
   - [ ] `heaven_celestial_lotus.png` — Dedicated 3/4 giant glowing lotus pond bridges.
   - [ ] `heaven_moon_palace.png` — Dedicated 3/4 moonlit sapphire palace terrace causeway.
   - [ ] `heaven_rainbow_sanctuary.png` — Dedicated 3/4 prismatic crystal sky bridge over waterfall cliffs.
   - [ ] `heaven_divine_sanctuary.png` — Dedicated 3/4 radiant white-marble temple stairway.
   - [ ] `heaven_eternal_paradise.png` — Dedicated 3/4 grand pinnacle crown sanctuary bridge.
