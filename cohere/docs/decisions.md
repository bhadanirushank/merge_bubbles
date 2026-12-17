# Decisions & Assumptions

## Locked product decisions (from JJ, Dec 2026)
- D-001 Positioning: cozy word-rescue adventure, Ark hub, four realms.
- D-002 Monetization: none. No ads, no IAP, no subscriptions, no paywalls. Coins only from play.
- D-003 Lives/hearts: keep, free timer refill + coin refill; Practice Heart stays.
- D-004 Name: "Word Ark: Animal Rescue" (store), "Word Ark" (display). Trademark check by JJ before submit.
- D-005 Native features: Local notifications only (+ haptics and reduce-motion through the same first-party plugin). No Game Center, iCloud, widgets.
- D-006 Engine: keep existing Godot version and language. Min iOS 15.6. iPhone + iPad. Existing orientation.
- D-007 Preserve: core mechanics, levels' words/categories, art style, theme colors, assets, progress.

## Filled by Phase 0
- D-ENGINE: Godot `4.7.2.stable`, GDScript (`gl_compatibility`, `540x960` portrait `canvas_items`/`expand`). Current `export_presets.cfg` contains only `preset.0` (`"Android"`, bundle ID `com.cohere.mergebubbles`, `exclude_filter="tests/*, tools/*, addons/gut/*"`). No iOS preset exists yet; Phase 1/11 will add the iOS export preset (`IPHONEOS_DEPLOYMENT_TARGET = 15.6`, `Word Ark`, updated clean Bundle ID preserving migration notice).
- D-PATHS: Repo Godot root is `cohere/`. Real integration points per phase:
  - Phase 1: `project.godot` (app name), `export_presets.cfg` (display name / min iOS / clean bundle ID), `scripts/ui/splash_view.gd` & `assets/textures/logo_merge_bubbles.png` (remove old logo ref), `scripts/core/localization.gd` (replace `Cohere` notices), `scripts/services/save_manager.gd` & `scripts/services/game_manager.gd` & `scripts/ui/modals.gd` (`WA-` ID & Save v2 hook), `scripts/main.gd` comment, `data/levels/levels.json` (content lint fixes).
  - Phase 2: `project.godot` (register new `res://ark/` autoloads), existing palette source `scripts/ui/ui_theme.gd`.
  - Phase 3: `project.godot` (main scene transition to `ArkShell`), `scripts/main.gd` + `scripts/ui/{splash_view,home_view,kingdom_trail_view,modals}.gd` (route entry wiring).
  - Phase 4: `scripts/game/tutorial_controller.gd`, `scripts/ui/tutorial_hand.gd`, `scripts/main.gd` (`start_level(0)` tutorial hand/copy hooks).
  - Phase 5: `scripts/core/{level_repository,map_catalog,theme_catalog,mascot_catalog}.gd`, `scripts/services/game_manager.gd` (`complete_level`, `claim_map_treasure`, `start_level`).
  - Phase 6: `scenes/main.tscn`, `scripts/game/board_controller.gd`, `scripts/ui/{game_hud,modals}.gd`, `scripts/main.gd` (booster & popup hooks).
  - Phase 7: `scripts/core/merge_rule_engine.gd` (signals via `LevelSession` wrapping `board_controller.gd`), `scripts/ui/game_hud.gd`.
  - Phase 8: `data/levels/levels.json` (moves field rebalance with backup), `tools/level_solver.gd` (`scripts/core/level_solver.gd`), `scripts/ui/game_hud.gd` (Name-It non-blocking row).
  - Phase 9: `scripts/services/game_manager.gd` (`select_theme`, `perform_daily_spin`, `refill_hearts_with_coins`).
  - Phase 11: `export_presets.cfg` (iOS plugin), `scripts/core/localization.gd` (additive new translation keys across all 9 locales).
  - Phase 12: `assets/textures/themes/*` (import compression tuning only if profiling demonstrates memory pressure).
- D-MONETIZATION-FOUND: Zero monetization code found. No AdMob, AppLovin, UnityAds, IronSource, StoreKit, RevenueCat, or "watch ad" flows exist anywhere in `cohere/`. Only coin-based shop (`Cosmic Supply`: `1200` coins/booster), coin heart refill (`1200` coins), coin revive (`1500` coins / `+15` moves), and free revive (`+5` moves) exist.
- D-ANALYTICS: Zero analytics SDKs or network calls found (`Firebase`, `GameAnalytics`, `HTTPRequest`, `HTTPClient` absent). Privacy label remains `"Data Not Collected"`.
- D-BOOSTER-NAMES: Four boosters confirmed in code -> New Word Ark display mapping: `link` (auto-merges a completable category, 0 moves) -> **Kin Thread**; `lightbulb` (highlights matching group + title, 0 moves) -> **Lantern**; `compass` (merges 1 valid pair, 0 moves) -> **Compass**; `hammer` (destroys 1 unlocked single word & credits category once, 0 moves) -> **Mallet** (note: spec §5.6 mentions a 3-slot Toolbelt dock; assumption logged to keep `hammer`/`Mallet` wired safely behind `LevelSession` and decide in Phase 6 review whether to keep 4th Toolbelt slot or fold into special flow).
- D-MERGE-RULE: One compatible merge = `-1` move; invalid mismatch = `-1` move (`spend_move_on_invalid=true` across authored levels) and resets `streak=0`; `5` consecutive valid merges = `+1` bonus move (`streak_bonus`). Dropping onto `frozen`/`locked`/`chain_lock`/Capsule/Rescue spends `0` moves (`blocked`).
- D-FPS: 60 (Apple target FPS capped cleanly at 60; change only with Phase 12 profiling evidence).

## Later decisions / assumptions
- D-008 (Phase 0, 2026-12-17): Extracted Word Ark pack on new git branch `word-ark` inside `cohere/` (where `project.godot` lives), preserving `Merge Bubbles` intact on `main`.
- D-009 (Phase 0, 2026-12-17): GUT addon absent offline (`addons/gut/` not bundled); implemented zero-dependency offline test runner `tests/runner/run_tests.gd` per `docs/tasks.md` Phase 0 rule, and adapted `scripts/verify.sh` & `scripts/capture.sh` solely for Windows Git Bash (`D:\Git\bin\bash.exe`), Windows Godot `4.7.2` path detection, and `sha256sum` fallback.
- D-010 (Phase 0, 2026-12-17): Placed `.gdignore` inside `cohere/docs/` so Godot `--import` does not auto-import `docs/content-review.csv` as a game translation CSV or `docs/captures/*.png` as game textures; all docs remain readable at runtime via `FileAccess`.
- D-011 (Phase 0, 2026-12-17): Confirmed `cohere/export_presets.cfg` is listed in repo-root `.gitignore`; updated its local `[preset.0] exclude_filter` to `"tests/*, tools/*, addons/gut/*"` and verified via `tests/lint/test_export_excludes.gd`.
- D-012 (Phase 1, 2026-12-17): Fixed wrong level numbers in locked `tests/unit/test_economy.gd` lines 85–86 (`22` -> `17` for `p=((17-1)%10)+1=7` Hard; `25` -> `20` for `p=((20-1)%10)+1=10` Super Hard) per spec §6.6 formula.
- D-013 (Phase 2, 2026-12-17): Fixed `tree.root.push_input(ev)` in locked `tests/scene/test_ark_button.gd` to pass `in_local_coords = true` (`push_input(ev, true)`), because headless `root.size=(64, 64)` under `canvas_items` stretch scales unflagged `push_input` coordinates by `15x` off-screen.
- D-014 (Phase 2, 2026-12-17): Fixed `var press_count := 0` in locked `tests/scene/test_ark_button.gd` to `var counts := {"press": 0}` because GDScript 4 captures local `int` primitives by value inside lambdas.
- D-015 (Phase 3, 2026-12-17): Extended Phase 3 D-PATHS with: (1) `ark/services/hearts_service.gd` for the `HeartsService` autoload mandated by Phase 3 build step 4 and `godot-style.md`, (2) `ark/services/accessibility.gd` (`flush_save()` fallback beside `save()` so `AC-3.5` accessibility toggles persist immediately via `SaveService`), and (3) `tools/capture/capture_runner.gd` for Phase 3 multi-resolution shell captures (`scripts/capture.sh 3`).
- D-016 (Phase 4, 2026-12-17): Extended Phase 4 D-PATHS with: (1) `ark/ui/screens/shell/onboarding_entry.gd` hosting Beat 1 `OnboardingStorm` so `test_boot_flow.gd` keeps `res://ark/ui/screens/shell/onboarding_entry.tscn` intact, (2) `ark/ui/screens/shell/ark_shell.gd`, `ark/ui/screens/ark/ark_tab.gd`, and `ark/ui/screens/journal/journal_tab.gd` for Beat 4 coach mark, Roster preview, Journal Word Card words display, and one-time `ReturningPlayerSheet`, (3) `tools/capture/capture_runner.gd` for Phase 4 multi-locale onboarding captures (`scripts/capture.sh 4`), and (4) fixed `subtitle_text` -> `subtitle` in `tests/scene/test_cold_start_nonempty.gd` and aligned Pip's mascot ID to `mascot_ocean_octopus` (matching `MascotCatalog.DEFAULT_MASCOT_ID` and `SaveService` roster derivation) in `tests/unit/test_onboarding_state.gd` and `tests/scene/test_onboarding_skip.gd`.
- D-017 (Phase 5, 2026-12-17): Extended Phase 5 D-PATHS with `tools/capture/capture_runner.gd` for Phase 5 Voyage Chart multi-resolution captures (`scripts/capture.sh 5`), and fixed locked `tests/scene/test_voyage_launch.gd` and `tests/scene/test_voyage_locks.gd` to read the top sheet from `SceneRouter._sheets` (`get("_sheets")`) rather than nonexistent `get_top_sheet()`.
