# Phase 0 Audit — Cohere (Merge Bubbles Baseline)

## 1. Engine & Build Configuration
- **Engine:** Godot `4.7.2.stable` (`config/features=PackedStringArray("4.7", "GL Compatibility")`)
- **Renderer:** `gl_compatibility` (`textures/vram_compression/import_etc2_astc=true`)
- **Viewport & Orientation:** `540×960`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, portrait (`window/handheld/orientation=1`), `pointing/emulate_touch_from_mouse=true`, `physics_interpolation=true`
- **Main Scene:** `res://scenes/main.tscn` (`scripts/main.gd`)
- **Autoloads (in order):** `SaveManager` (`res://scripts/services/save_manager.gd`), `AudioManager` (`res://scripts/services/audio_manager.gd`), `HapticManager` (`res://scripts/services/haptic_manager.gd`), `GameManager` (`res://scripts/services/game_manager.gd`)
- **Export Preset (`export_presets.cfg`):** Only `[preset.0]` (`Android`, `package/unique_name="com.cohere.mergebubbles"`, `package/name="Cohere"`) currently configured. **No iOS preset exists yet.**

## 2. Project Architecture Tree
- `scenes/`
  - `scenes/main.tscn` — Root scene hosting `BackdropLayer`, `BoardLayer` (`BoardController`), `UILayer` (`SplashView`, `HomeView`, `KingdomTrailView`, `GameHUD`, `Modals`), `TutorialOverlay` (`TutorialController`).
  - `scenes/tutorial_hand.tscn` — Animated tutorial pointer hand rig.
- `scripts/main.gd` — App lifecycle, screen switching (`SplashView <-> HomeView <-> KingdomTrailView <-> Gameplay`), theme application, signal wiring, pause/quit handling.
- `scripts/levels.gd`, `scripts/rules.gd` — Thin global compatibility accessors over `LevelRepository` / `MergeRuleEngine`.
- `scripts/services/`
  - `save_manager.gd` — Atomic save (`.tmp` -> rename, `.bak` fallback, schema `SAVE_VERSION=1`, `user://cohere_save.json`).
  - `game_manager.gd` — Progression, coins, hearts sync, 4 boosters, shop coin spends, unlocks, settings, Daily Spin orchestration.
  - `audio_manager.gd` — Music + profile-routed SFX pools (`glass_orb`, `ocean_pearl`, `molten_stone`, `rounded_ice_block`, `magical_cloud`).
  - `haptic_manager.gd` — Toggleable vibration wrapper (`pulse_pop`, `pulse_merge`, etc.).
- `scripts/core/`
  - `level_schema.gd` — Normalizes raw level dictionaries (`sets`, `waves`, `modifiers`, `rescue`, `capsules`, `tutorial_id`).
  - `level_repository.gd` — Loads `res://data/levels/levels.json` once, lazily normalizes levels and caches map summaries.
  - `level_solver.gd` — Deterministic solver validating solvability & dependency cycles (Chain Lock, Capsules, Rescue, Waves) across all 2,350 levels.
  - `merge_rule_engine.gd` — Pure state machine for board initialization, merges, blocked checks, category pop, rescue/capsule/modifier ticks, boosters (`link`, `lightbulb`, `compass`, `hammer`), snapshotting.
  - `star_rating.gd` — Move-efficiency 1–3★ rating (`three_req = ceil(spare * 0.60)`, `two_req = ceil(spare * 0.25)`, zero-spare optimal = 3★, revive past budget = 1★ cap).
  - `heart_rules.gd` — Pure lives math (`max=5`, `refill=1800s`, `coin_refill=1200`).
  - `daily_spin_rules.gd` — Seeded 7-entry weighted wheel (`cooldown=86400s`).
  - `theme_catalog.gd` — 30 visual themes across 4 kingdoms + legacy ID migration + `MAX_BG_CACHE=3` LRU.
  - `map_catalog.gd` — Interleaves 30 territories (`Ocean->Fire->Ice->Heaven`) across 2,350 levels + 19 one-time Treasure Milestones + map art LRU.
  - `mascot_catalog.gd` — 30 animal mascots (`6` Ocean, `8` Fire, `8` Ice, `8` Heaven), poses, and animations (`species_index 0..29`).
  - `word_object_profile.gd` — Maps active theme to appearance profile (`glass_orb`, `ocean_pearl`, `molten_stone`, `rounded_ice_block`, `magical_cloud`).
  - `localization.gd` — 9-language UI translation table (`en, tr, es, ja, de, fr, pt, ru, ko`).
  - `animation_config.gd` — Tuned physics/settle/tween timing constants (`SETTLE_SPEED_THRESHOLD`, `SETTLE_HOLD_SECONDS`).
- `scripts/game/`
  - `board_controller.gd` — 2D custom bubble gravity, soft-elastic collisions, drag & drop, wave spawns, hammer targeting, booster execution, snapshotting.
  - `bubble_entity.gd` — Renders word bubbles (`molten_stone`, `rounded_ice_block`, `ocean_pearl`, `magical_cloud`, `glass_orb`), modifiers (`frozen`, `locked`, `hidden`, `scrambled`), hammer highlight ring.
  - `chain_lock_overlay.gd` — Renders chain links + countdown badge.
  - `rescue_bubble_entity.gd` — Elemental prison + trapped `MascotDisplay` + countdown + escape trajectory.
  - `mystery_capsule_entity.gd` — Kingdom capsule (`Seashell`/`Phoenix Egg`/`Frozen Crystal`/`Celestial Lotus`) holding 2–3 hidden words.
  - `drag_session.gd` — Pointer drag smoothing & drop-target resolution.
  - `particle_manager.gd` — Pooled/lightweight bursts (merges, category shatters, clouds, ice shards, magic hammer impacts).
  - `magic_hammer_vfx.gd` — Handle-pivot swing animation + ribbon arc + kingdom SFX/particles for Magic Hammer booster.
  - `tutorial_controller.gd` — Sequenced onboarding & mechanic tutorial hand/callouts.
- `scripts/ui/`
  - `splash_view.gd` — Publisher `"cohere"` reveal + `"logo_merge_bubbles.png"` Ocean Kingdom loader.
  - `home_view.gd` — Hero mascot stage, Play Level CTA, Gallery & Map medallions, Hearts/Coins/Settings HUD.
  - `kingdom_trail_view.gd` — Elemental Compass HUD, filters, virtualized scrolling level platforms (`map_level_node.gd`, `map_treasure_node.gd`), companion travel.
  - `game_hud.gd` — Top Moves/Level/Progress/Coins/Streak bar + bottom 5-slot toolbar (`Settings | Link | Lightbulb | Compass | Hammer`) + Hammer targeting banner.
  - `modals.gd` — Win/Fail/Out-of-Moves/Quit/Settings/Gallery/Cosmic Supply Shop/Daily Spin/Reward/Map Preview/Lives dialogs.
  - `mascot_display.gd`, `tutorial_hand.gd`, `ui_theme.gd`, `ember_valley_env.gd`, `fire_kingdom_env.gd`, `ice_kingdom_env.gd` — Visuals & theme styling helpers.
- `shaders/` — 18 GLSL shaders (`compile_shaders.gd` compiles all 18 with `0` failures).
- `data/levels/` — `levels.json` (`2,350` levels) and `category_word_catalog.json` (`612` categories).

## Rules
Confirmed directly from code (no assumptions):
- **Core Merge & Moves (`MergeRuleEngine.merge`):**
  - Valid compatible drop (`keep.set_id == drop.set_id`, both `is_interactable()`): spends `1` move, appends words into `keep["words"]`, sets `streak += 1`. When `streak >= streak_required` (default `5`), awards `+streak_bonus` (default `+1`) move and resets `streak = 0`.
  - Invalid drop (`keep.set_id != drop.set_id`): if `board["spend_move_on_invalid"] == true` (default), spends `1` move, resets `streak = 0`, emits `rejected`.
  - Blocked drop (`frozen_layers > 0`, `locked == true`, `chain_lock_count > 0`): emits `blocked`, spends `0` moves. Capsule/Rescue drops reject cleanly for `0` moves.
- **Categories & Subcategories (`LevelSchema`, `MergeRuleEngine.resolve_category_pop`):**
  - Most categories require `4` words (`required_size`); sets with `is_subcategory = true` and `spawn_word != ""` transform in-place into a single word belonging to `spawn_set`.
  - Completing any category pops it (`cleared += 1`) and ticks `-1` on: active `chain_lock_count`, `frozen_layers`, `locked`, `hidden`, Rescue targets, and Mystery Capsules.
  - Win condition requires **all 3**: `cleared >= goal`, `is_all_rescued(board)`, AND `are_all_capsules_opened(board)`.
- **Modifiers (`MergeRuleEngine.is_interactable`):**
  - `frozen` (`frozen_layers > 0`), `locked` (`locked == true`), and `chain_lock` (`chain_lock_count > 0`) prevent dragging/merging until decremented to `0`.
  - `hidden` (`???`) and `scrambled` remain physically draggable/mergeable; `hidden` unveils automatically on any category pop, `scrambled` unscrambles via `unscramble_bubble` or first merge.
- **Word Length Rule:**Longest authored word in `levels.json` is `13` chars (`"Treasure Hunt"` at Level 41); `BubbleEntity` dynamically wraps/scales labels for multi-word stacks and narrow silhouettes.
- **Star Rating (`StarRating`):** 1–3★ based solely on spare moves remaining (`>=60%` spare -> 3★, `>=25%` spare -> 2★, `<25%` or revived beyond `initial_moves` -> 1★; `0`-spare optimal -> 3★).
- **Boosters (`GameManager`, `MergeRuleEngine`, `GameHUD`):** **4 active boosters** (each `1200` coins in shop, `0` moves spent to use):
  1. `link` (unlocks L2) — merges one completable category currently on board.
  2. `lightbulb` (unlocks L4) — highlights matching group & shows category title.
  3. `compass` (unlocks L7) — pulls & merges one matching pair on board.
  4. `hammer` (unlocks L8, Magic Hammer) — targets & destroys 1 unlocked single-word object (`words.size() == 1`, max 1/category), crediting that word without completing on fewer than 3 remaining source bubbles.
- **Lives / Hearts (`HeartRules`):** Pool max `5`, passive refill `1800s` (30 min), full coin refill `1200` coins, Practice Heart free modal button grants +1 life when empty, Out-of-Moves offers Free (`+5` moves) or Coins (`1500` coins for `+15` moves).
- **Coins & Rewards:** Level completion (`coin_reward`, default `50`), first-time Animal Rescue bonus (`+25 * targets.size()`), Adventure Map 19 one-time Treasure Chests (`50–150+` coins & booster drops), Daily Spin wheel (`86400s` cooldown, weights total `109`: coins `50/150/500`, boosters `link/lightbulb/compass/hammer x1`). New installs start with `1,500` coins, `5` hearts, `0` booster charges.
- **Theme Unlocks & Tutorials:** 30 themes unlock strictly by `completed_levels.size() >= unlock_levels` (`0..2,300`). 12 authored tutorial triggers (`L1, L2, L3, L4, L5, L6, L8, L9, L11, L14, L17, L20`).

## 3. Catalog & Data Counts
- **Realms:** `4` (`Ocean`, `Fire`, `Ice`, `Heaven`) · **Territories:** `30` (`6 / 8 / 8 / 8`)
- **Campaign Levels:** `2350`
- **Categories:** `628` unique set IDs / `614` unique display titles (`612` catalog categories in `category_word_catalog.json`)
- **Unique Words:** `3,104` (sorted ascending by frequency in `docs/content-review.csv`; `0` leading/trailing/double-space issues)
- **Mechanic Distribution:** Chain Lock `920` levels (`1,241` words) · Animal Rescue `921` levels (`921` targets) · Mystery Capsules `920` levels (`1,182` capsules, `3,082` hidden words) · Frozen `1,471` · Locked `1,454` · Hidden `1,493` · Scrambled `1,617` · Subcategory `1`
- **Locales (`9`):** `en`, `tr`, `es`, `ja`, `de`, `fr`, `pt`, `ru`, `ko`

## 4. Monetization / Analytics / Network / Branding Scan Summary
- **Ads / IAP / Analytics / Network:** `0` matches found (`AdMob`, `GAD*`, `StoreKit`, `RevenueCat`, `Firebase`, `GameAnalytics`, `HTTPRequest`, `HTTPClient` are completely absent). Project runs 100% offline.
- **Forbidden Branding to Clean in Phase 1:** `project.godot` (`Cohere`), `export_presets.cfg` (`Cohere`, `com.cohere.mergebubbles`, `cohere-debug.apk`), `scripts/ui/splash_view.gd` (`"cohere"` text + `logo_merge_bubbles.png`), `scripts/services/{save_manager.gd,game_manager.gd}` & `modals.gd` (`COH-10042`, `user://cohere_save.json`), `scripts/core/localization.gd` (`Cohere` notices across 9 locales), `scripts/main.gd` header comment.
