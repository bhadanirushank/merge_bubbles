# Merge Bubbles (`cohere`) — Project State

**Last Updated:** 2026-12-15 (Elemental Mystery Capsules Complete across 464/2,350 Levels + All 4 Kingdom 3D Capsule Types + Solver & 22/22 Verification Suites Passed)

## 1. Environment & Paths
- **Repo Root:** `D:\antigravity workspace\game\merge_bubbles`
- **Godot Project:** `D:\antigravity workspace\game\merge_bubbles\cohere` (`Godot v4.7.2.stable`, `gl_compatibility`, `540x960`)
- **Godot Binary:** `C:\Users\rushank\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- **Remote:** `https://github.com/bhadanirushank/merge_bubbles` (`main`)

## 2. Core Architecture & Key Files
- **Boot & Screen Coordinator:** `cohere/scripts/main.gd` (`SplashView` -> `HomeView` -> `BoardController` + `GameHUD` + `Modals`)
- **Services (Autoloads):** `save_manager.gd`, `audio_manager.gd`, `haptic_manager.gd`, `game_manager.gd`
- **Core Rules & Data (`scripts/core/`):**
  - `merge_rule_engine.gd`, `star_rating.gd` (move-efficiency `1..3★` rating + revive fairness), `animation_config.gd`, `level_repository.gd` (`2,350` balanced levels + `get_level_map_summary()`), `level_solver.gd`, `level_schema.gd`
  - `theme_catalog.gd` (**30 themes** across 4 kingdoms + `LEGACY_THEME_MIGRATION` + `MAX_BG_CACHE = 3` LRU), `map_catalog.gd` (interleaved `Ocean->Fire->Ice->Heaven` 30-territory progression partitioning `1..2350` + 19 Treasure Milestones + `MAX_MAP_TEX_CACHE = 4` LRU)
  - `word_object_profile.gd` (theme-scoped appearance profiles: `molten_stone` on `fire_ember_valley`, `ocean_pearl` on `ocean_coral_lagoon`, `glass_orb` on remaining 28 themes)
  - `mascot_catalog.gd` (**22 active mascots:** 6 Ocean + 8 Fire + 8 Ice + `MAX_POSE_CACHE = 6` LRU + `128x128` portraits + safe Octopus fallback for ungenerated Heaven themes)
  - `localization.gd`, `heart_rules.gd`, `daily_spin_rules.gd`
- **Gameplay (`scripts/game/`):** `board_controller.gd`, `bubble_entity.gd`, `chain_lock_overlay.gd`, `rescue_bubble_entity.gd`, `mystery_capsule_entity.gd`, `drag_session.gd`, `particle_manager.gd`, `tutorial_controller.gd`
- **UI & Mascot Renderer (`scripts/ui/`):** `ui_theme.gd`, `home_view.gd`, `world_map_view.gd`, `kingdom_trail_view.gd`, `map_level_node.gd`, `map_treasure_node.gd`, `splash_view.gd`, `game_hud.gd`, `modals.gd`, `tutorial_hand.gd`, `mascot_display.gd`, `ember_valley_env.gd`, `fire_kingdom_env.gd`, `ice_kingdom_env.gd`
- **Shaders (`shaders/`):** `starfield_bg.gdshader`, `glass_bubble.gdshader`, `chain_lock.gdshader`, `rescue_prison.gdshader`, `mystery_capsule.gdshader`, `map_env.gdshader`, `map_section_bg.gdshader`, `map_trail_path.gdshader`, `mascot_character.gdshader`, `ember_valley_env.gdshader`, `fire_kingdom_env.gdshader`, `ice_kingdom_env.gdshader`, `molten_stone.gdshader`, `ocean_pearl.gdshader`

## 3. Protected Gameplay & Features
- Word-association 4-bubble merging, `2,350` solver-validated levels, custom bubble gravity/soft-elastic bounce/squash-and-stretch/angled deflection/free-drag physics, synchronized per-word animations, centered category titles, tutorial glove, streak/move/heart/coin economy, boosters (`link`, `lightbulb`, `compass`), 9-language localization, audio + haptics.

## 4. Theme & Mascot Catalog
- **Ocean (6):** `ocean_coral_lagoon` (0, Octopus), `ocean_lost_atlantis` (10, Sea Turtle), `ocean_jellyfish_forest` (20, Jellyfish), `ocean_treasure_bay` (35, Clownfish), `ocean_pearl_cavern` (60, Seahorse), `ocean_midnight` (100, Anglerfish).
- **Fire (8):** `fire_ember_valley` (120, Baby Fire Dragon), `fire_molten_caverns` (220, Magma Turtle), `fire_crimson_dunes` (350, Fire Salamander), `fire_phoenix_temple` (520, Baby Phoenix), `fire_obsidian_fortress` (740, Obsidian Wolf), `fire_blazing_forest` (1000, Fire Fox), `fire_dragon_summit` (1350, Flame Lion), `fire_eternal_sun` (1850, Solar Bird).
- **Ice (8):** `ice_frost_valley` (150, Baby Penguin), `ice_crystal_woods` (260, Arctic Fox), `ice_frozen_falls` (400, Seal Pup), `ice_glacier_palace` (590, Snowy Owl Chick), `ice_aurora_lake` (820, Baby Reindeer), `ice_winter_bloom` (1100, Arctic Hare), `ice_frost_dragon` (1500, Polar Bear Cub), `ice_eternal_winter` (2050, Woolly Mammoth Calf).
- **Heaven (8):** All 8 stylized 3D painterly environments complete (`heaven_cloud_garden` 180, `heaven_golden_gates` 300, `heaven_floating_paradise` 460, `heaven_celestial_lotus` 660, `heaven_moon_palace` 910, `heaven_rainbow_sanctuary` 1220, `heaven_divine_sanctuary` 1670, `heaven_eternal_paradise` 2300).

## 5. Known Issues & Pending Work
- **Molten Stone & Ocean Pearl Prototypes:**
  - `molten_stone` active strictly on `fire_ember_valley`, awaiting user review before remaining 7 Fire themes.
  - `ocean_pearl` active strictly on `ocean_coral_lagoon` (`ocean_pearl.gdshader`, Mother-of-Pearl & Royal Rose-Champagne Pearl textures, pearl bead/droplet shatter FX), awaiting user review before remaining 5 Ocean themes.
- **Ocean/Fire/Ice Mascots Complete (`22/22`):** All 6 Ocean mascots, all 8 Fire mascots, and all 8 Ice mascots (`mascot_ice_penguin` through `mascot_ice_mammoth`) are complete with 5 poses + species animations (zero Ice Octopus fallbacks remain). Heaven Kingdom (`8` themes) retains clean `mascot_ocean_octopus` fallback (unless separate Heaven mascots are requested).
- **Adventure Map Visual Redesign Status (`30 / 30` Complete):**
  - Completed in-engine architecture (`MapLevelNode` 3D pedestal system + kingdom contrast outlines & landmark terrace positioning + Chain/Rescue/Star badges, `map_trail_path.gdshader` cross-kingdom sandy/magma/ice/gold physical ribbons, `map_section_bg.gdshader` upright crossfade chunk tiling + seamless kingdom border fog, `map_env.gdshader` animated kingdom atmospheres, compact translucent top nav HUD, `TrailCompanionShadow` ground contact) PLUS **16/16 3D platform PNGs** (`ocean`, `fire`, `ice`, `heaven` × `completed/current/locked/landmark`), **6/6 Ocean**, **8/8 Fire**, **8/8 Ice**, and **8/8 Heaven** dedicated `1080x1920` 3/4 isometric pathway maps (`TERRITORY_PNG_COUNT=30`, `THEME_DUPLICATES=0`).
- **Full 34-Suite Sweep Status:** All **34/34** headless suites passed on desktop (`test_audio_and_drag.gd` passed `580/580`, `test_solver.gd` `2350/2350`, `test_level_balance.gd` `3951/3951`, `test_physics_stress.gd` `4518/4518`, `test_adventure_map.gd` `2456/2456`).
- **Uncommitted Local User Files (Keep Unstaged):** `cohere/scripts/services/audio_manager.gd`, `cohere/assets/audio/background_music.mp3*`, `cohere/build/`, older `.uid`/report helpers.
- **Quota Note on Ocean Variant Poses:** Sea Turtle has 4 direct `image-generator` renders; Jellyfish/Clownfish/Seahorse/Anglerfish `win`/`sad`/`splash` poses were baked in Godot OpenGL 3.3 from their 3D master hero renders (`bake_ocean_mascot_variants.gd`).
- **Global Rule Duplication Note:** `~/.gemini/config/AGENTS.md` and `GEMINI.md` both hold identical REA rules (outside git repo; left unmodified).

## 6. Key Commands (PowerShell 5.1)
```powershell
$godot = "C:\Users\rushank\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$proj  = "D:\antigravity workspace\game\merge_bubbles\cohere"
& $godot --headless --path $proj --import
& $godot --headless --path $proj --script res://tests/compile_shaders.gd
& $godot --headless --path $proj --script res://tests/test_ocean_mascots.gd
& $godot --headless --path $proj --script res://tests/test_elemental_kingdoms.gd
& $godot --headless --path $proj --script res://tests/smoke.gd
```

## 7. Recent Decisions & Milestones
- **Elemental Mystery Capsules Complete:** Implemented physical nested-word capsule mechanic (`MysteryCapsuleEntity` + `mystery_capsule.gdshader` + `512x512` OpenGL 3.3 PBR 3D sprites via `bake_capsule_assets.gd` due to HTTP 429 `image-generator` quota block): Ocean Mystery Seashell, Fire Phoenix Egg (with phoenix feathers & embers), Ice Frozen Crystal (with crystal shards), Heaven Celestial Lotus (blooming petals). Extended `LevelSchema`, `LevelRepository`, `MergeRuleEngine` (0-move opening, `are_all_capsules_opened` win gate, booster/snapshot safety), `LevelSolver` (cycle/dependency validation across 2,350 levels), `BoardController` (gravity, soft bounce, drag, zero-move reject, safe word spawn), Level 60 `capsule_intro` tutorial, Adventure Map/Preview indicators, and augmented `464` levels (`702` capsules across L60..2350, `2,350/2,350` solver + `22/22` verification suites passed + `reports/elemental_mystery_capsules/` screenshots & 30 FPS showcase `.mp4`).
- **Quota-Blocked Isometric Map Completion (`30/30` Complete):** Completed the final `2` Ice (`ice_glacier_palace`, `ice_winter_bloom`) and all `8` dedicated 3/4 Heaven pathway terrains (`heaven_cloud_garden` through `heaven_eternal_paradise`) at `1080x1920` RGBA PNG (`THEME_DUPLICATES=0`); verified across OpenGL 3.3 `8/8` Ice & `8/8` Heaven contact sheets, live gameplay render, and `16/16` verification scripts (`test_adventure_map.gd` `2486/2486`, `test_mixed_map_and_stars.gd` `135/135`, `test_level_balance.gd` `3951/3951`, `test_solver.gd` `2350/2350`, `test_audio_and_drag.gd` `584/584`).
- **Mixed Elemental Map Progression & Three-Star Rating Complete:** Interleaved all 30 territories (`Ocean->Fire->Ice->Heaven`) cleanly in `MapCatalog` without altering `ThemeCatalog` unlock gates; added seamless cross-kingdom border fog (`map_section_bg.gdshader`) and dual-kingdom path material blending (`map_trail_path.gdshader`), fair `StarRating` (`Spare Move Allowance`, `moves_from_revive` safety), OpenGL-baked 3D `icon_star_gold.png` & `icon_star_empty.png`, `SaveManager` `level_stars` + `pending_celebration` persistence (`7,050★` max), Victory -> Adventure Map auto-return with completed-node star celebration + territory banner + mascot Bezier travel, `13/13` verification scripts passed (`test_mixed_map_and_stars.gd` `135/135`, `test_adventure_map.gd` `2486/2486`, `test_solver.gd` `2350/2350`), and OpenGL 3.3 contact sheet + `16s` Movie Maker showcase verified (`reports/mixed_kingdom_map_and_star_progression/`).
- **Elemental Kingdom Adventure Map Checkpoint Complete:** Implemented two-layer `WorldMapView` + virtualized `KingdomTrailView` (`MapCatalog`, `MapLevelNode`, `MapTreasureNode`, `map_env.gdshader`, `map_state` persistence + one-time Treasure chests, `Modals.show_map_level_preview`, replay frontier protection, animated mascot species travel, `33/33` suites + `2,456/2,456` `test_adventure_map.gd` + 30-territory & Movie Maker captures); dedicated `image-generator` artwork deferred on HTTP 429 quota block.
- `65cfe48`: **Elemental Animal Rescue Mechanic Complete:** Selected levels (`L31..2350`) spawn a transparent elemental prison (`RescueBubbleEntity` + `rescue_prison.gdshader`) containing the live theme-matched `MascotDisplay` (same-kingdom fallback if missing), bottom countdown badge, Voronoi fracture progression, Ocean/Fire(Molten Energy even on Molten Stone levels)/Ice/Heaven shatter + species escape arc, HUD `RescueObjectiveBar`, L31 `rescue_intro` tutorial, `rescue_stats` (`total_rescued`, `+25` coin first-clear bonus), `32/32` headless test suites + `2,350/2,350` solver + 30 FPS Movie Maker showcase.
- `772138c`: **Category Chain Lock Feature Complete:** `chain_lock_count` (`1..3`) blocks merging while keeping dragging & physics active; full 4-word category pops send energy trails that decrement counters (`3->2->1->0`) across Ocean/Fire(Molten Stone)/Ice/Heaven styles; `LevelSolver._validate_chain_dependencies` rejects deadlocks/cycles; Level 21 introduces Chain Lock cleanly; `in_progress_board` persistence preserved across pause/resume.
- `level_rebalance_2350`: **611-Category / 3,099-Word Database & 2,350-Level Difficulty Rebalance** (`category_word_catalog.json`, `624` used category IDs / `614` titles / `3,101` unique words in `levels.json`, tiered Easy/Medium pacing, <=16 active bubbles via wave staging, `20/20` headless test suites + `2,350/2,350` solver + `3,951/3,951` `test_level_balance.gd` + visual contact sheet).
- `ice_mascots_5_of_8`: **5/8 Ice Kingdom 3D Mascots Complete** (`Baby Penguin`, `Arctic Fox`, `Seal Pup`, `Snowy Owl Chick`, `Baby Reindeer` via `MascotCatalog`/`MascotDisplay`/shader `14..18`; remaining 3 quota-blocked at HTTP 429; `14/14` suites passed + `25.33s` Movie Maker showcase).
- `4cf81d8`: **8/8 Ice Kingdom Animated Environments Complete** (`Frost Valley` through `Eternal Winter` via `IceKingdomEnv` + `ice_kingdom_env.gdshader` modes `0..7`; `13/13` suites passed, `103/103` Ice expansion checks + `24.13s` Movie Maker showcase).
- `e69d427`: **3/8 Ice Kingdom Animated Environments Complete** (`Frost Valley`, `Crystal Woods`, `Glacier Palace` via `IceKingdomEnv` + `ice_kingdom_env.gdshader`; remaining 5 quota-blocked at HTTP 429; `13/13` suites passed + `15.13s` Movie Maker showcase).
- `d0e4f8a`: **8/8 3D Fire Mascots Complete** (`Phoenix`, `Obsidian Wolf`, `Fire Fox`, `Flame Lion`, `Solar Bird` added alongside `Dragon`, `Magma Turtle`, `Salamander`; `12/12` suites passed + `25.33s` Movie Maker showcase).
- `5e79225`: **Ember Valley Molten Stone Prototype Complete** (`WordObjectProfile` + `molten_stone.gdshader` + basalt textures + shatter/fusion/rejection VFX; `18/18` suites passed + `15.73s` Movie Maker capture).
- `4e267a0`: **3/8 3D Fire Mascots Complete** (`Dragon`, `Magma Turtle`, `Salamander` integrated; remaining 5 quota-blocked at HTTP 429; `13/13` suites passed + `33.33s` Movie Maker showcase).
- `feea53e`: **All 8 Fire Kingdom Environments Complete** (`12/12` headless suites passed including `test_fire_kingdom_expansion.gd`; `21.13s` 7-theme showcase `.mp4` @ `30 FPS`).
- `d3304eb`: Ember Valley (`fire_ember_valley`) premium volcanic environment redesign + `EmberValleyEnv` (`11/11` suites passed).
- `93b5a05`: Added 5 new Ocean Kingdom animal mascots + `MascotCatalog`/`MascotDisplay`/species shader (`23/23` suites passed).
- `a77eddf`: Expanded catalog to 30 Elemental Kingdom themes across Ocean/Fire/Ice/Heaven (`22/22` suites passed).
- `cb132eb`: Ocean Kingdom visual identity overhaul.
