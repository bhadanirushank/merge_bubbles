# Merge Bubbles (`cohere`) — Project State

**Last Updated:** 2026-12-14 (Elemental Kingdom Adventure Map Checkpointed; Dedicated Map Art Quota-Blocked)

## 1. Environment & Paths
- **Repo Root:** `D:\antigravity workspace\game\merge_bubbles`
- **Godot Project:** `D:\antigravity workspace\game\merge_bubbles\cohere` (`Godot v4.7.2.stable`, `gl_compatibility`, `540x960`)
- **Godot Binary:** `C:\Users\rushank\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- **Remote:** `https://github.com/bhadanirushank/merge_bubbles` (`main`)

## 2. Core Architecture & Key Files
- **Boot & Screen Coordinator:** `cohere/scripts/main.gd` (`SplashView` -> `HomeView` -> `BoardController` + `GameHUD` + `Modals`)
- **Services (Autoloads):** `save_manager.gd`, `audio_manager.gd`, `haptic_manager.gd`, `game_manager.gd`
- **Core Rules & Data (`scripts/core/`):**
  - `merge_rule_engine.gd`, `animation_config.gd`, `level_repository.gd` (`2,350` balanced levels + `get_level_map_summary()`), `level_solver.gd`, `level_schema.gd`
  - `theme_catalog.gd` (**30 themes** across 4 kingdoms + `LEGACY_THEME_MIGRATION` + `MAX_BG_CACHE = 3` LRU), `map_catalog.gd` (global 1..2350 chronological partition across 30 territories + 19 Treasure Milestones + `MAX_MAP_TEX_CACHE = 4` LRU)
  - `word_object_profile.gd` (theme-scoped appearance profiles: `molten_stone` on `fire_ember_valley`, `glass_orb` on all 29 other themes)
  - `mascot_catalog.gd` (**19 active mascots:** 6 Ocean + 8 Fire + 5 Ice + `MAX_POSE_CACHE = 6` LRU + `128x128` portraits + safe same-kingdom/Octopus fallback)
  - `localization.gd`, `heart_rules.gd`, `daily_spin_rules.gd`
- **Gameplay (`scripts/game/`):** `board_controller.gd`, `bubble_entity.gd`, `chain_lock_overlay.gd`, `rescue_bubble_entity.gd`, `drag_session.gd`, `particle_manager.gd`, `tutorial_controller.gd`
- **UI & Mascot Renderer (`scripts/ui/`):** `ui_theme.gd`, `home_view.gd`, `world_map_view.gd`, `kingdom_trail_view.gd`, `map_level_node.gd`, `map_treasure_node.gd`, `splash_view.gd`, `game_hud.gd`, `modals.gd`, `tutorial_hand.gd`, `mascot_display.gd`, `ember_valley_env.gd`, `fire_kingdom_env.gd`, `ice_kingdom_env.gd`
- **Shaders (`shaders/`):** `starfield_bg.gdshader`, `glass_bubble.gdshader`, `chain_lock.gdshader`, `rescue_prison.gdshader`, `map_env.gdshader`, `mascot_character.gdshader`, `ember_valley_env.gdshader`, `fire_kingdom_env.gdshader`, `ice_kingdom_env.gdshader`, `molten_stone.gdshader`

## 3. Protected Gameplay & Features
- Word-association 4-bubble merging, `2,350` solver-validated levels, custom bubble gravity/soft-elastic bounce/squash-and-stretch/angled deflection/free-drag physics, synchronized per-word animations, centered category titles, tutorial glove, streak/move/heart/coin economy, boosters (`link`, `lightbulb`, `compass`), 9-language localization, audio + haptics.

## 4. Theme & Mascot Catalog
- **Ocean (6):** `ocean_coral_lagoon` (0, Octopus), `ocean_lost_atlantis` (10, Sea Turtle), `ocean_jellyfish_forest` (20, Jellyfish), `ocean_treasure_bay` (35, Clownfish), `ocean_pearl_cavern` (60, Seahorse), `ocean_midnight` (100, Anglerfish).
- **Fire (8):** `fire_ember_valley` (120, Baby Fire Dragon), `fire_molten_caverns` (220, Magma Turtle), `fire_crimson_dunes` (350, Fire Salamander), `fire_phoenix_temple` (520, Baby Phoenix), `fire_obsidian_fortress` (740, Obsidian Wolf), `fire_blazing_forest` (1000, Fire Fox), `fire_dragon_summit` (1350, Flame Lion), `fire_eternal_sun` (1850, Solar Bird).
- **Ice (8):** `ice_frost_valley` (150, Baby Penguin), `ice_crystal_woods` (260, Arctic Fox), `ice_frozen_falls` (400, Seal Pup), `ice_glacier_palace` (590, Snowy Owl Chick), `ice_aurora_lake` (820, Baby Reindeer), `ice_winter_bloom` (1100) .. `ice_eternal_winter` (2050).
- **Heaven (8):** `heaven_cloud_garden` (180) through `heaven_eternal_paradise` (2300).

## 5. Known Issues & Pending Work
- **Molten Stone Prototype (Ember Valley Only):** Realistic volcanic basalt stones (`WordObjectProfile`, `molten_stone.gdshader`, stone fusion/scorch/shatter VFX) active strictly for `fire_ember_valley`, pending user review before applying to the remaining 7 Fire themes.
- **Fire Mascots Complete (`8/8`):** All 8 stylized 3D Fire mascots (`mascot_fire_dragon` through `mascot_fire_solar_bird`) are complete cleanly.
- **Ice Mascots Quota Block (`5/8` Complete, `3/8` Remaining):** `mascot_ice_penguin`, `mascot_ice_arctic_fox`, `mascot_ice_seal`, `mascot_ice_snowy_owl`, and `mascot_ice_reindeer` are complete with 5 poses + species animations. `mascot_ice_arctic_hare` (Winter Bloom), `mascot_ice_polar_bear` (Frost Dragon Realm), and `mascot_ice_mammoth` (Eternal Winter) hit `image-generator` **HTTP 429 `RESOURCE_EXHAUSTED`** (resets ~`4h47m5s` from `2026-12-14T05:50Z`); those 3 Ice themes and 8 Heaven themes retain clean `mascot_ocean_octopus` fallback without crude placeholders until quota resets.
- **Ice Kingdom Environments Complete (`8/8` Animated Themes):** All 8 stylized-realistic Ice themes (`ice_frost_valley` through `ice_eternal_winter` via `IceKingdomEnv` + `ice_kingdom_env.gdshader` modes `0..7`) are complete with `1080x1920` art, `200x310` previews, and `540x960` masks. Heaven (`8`) remains at current catalog visuals until requested.
- **Adventure Map Dedicated Artwork Quota Block:** Probing `image-generator` for `world_map_overview.png` hit **HTTP 429 `RESOURCE_EXHAUSTED`** (reset ~`3h15m55s`). Layer A & B currently render approved `ThemeCatalog` textures cleanly via `MapCatalog` override paths (`res://assets/textures/map/`); dedicated World Map overview, 30 diorama territory maps, custom Map button icon, and 3D Treasure Chest icon await quota reset.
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
