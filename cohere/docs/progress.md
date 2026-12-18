# Progress

## Phase 8 — plan
- **Goal:** Calibrate fair, solver-verified move budgets across all 2,350 levels (`LevelSolverTool`, `RebalanceMovesTool`, `difficulty-report.csv`, `DifficultyTiers` / `DifficultyService`), deliver the non-blocking 3-choice `NameItSystem` bonus row (`+15` coins, off in levels 1–5, persisted toggle in `SettingsSheet`), and verify near-miss group counts in `OutOfMovesSheet`.
- **Files to add/change:**
  - `tools/level_solver.gd` (`LevelSolverTool.compute_min_moves` & `compute_rebalanced_entry` over `LevelSolver`)
  - `tools/rebalance_moves.gd` (`RebalanceMovesTool` migrating `data/levels/levels.json` `moves` in-place with `original_moves` backup + reversible restore + generating `docs/difficulty-report.csv`)
  - `ark/systems/difficulty/difficulty_tiers.gd` (pure spec §6.6 cycle/markers API integrated with `DifficultyService`)
  - `ark/systems/name_it/name_it_system.gd` (same-realm category decoy pool, 3-unique-option builder, L1–5 guard, `name_it_enabled` setting check)
  - Integration points: `ark/systems/level_session/level_session.gd` (`name_it_offered` / `submit_name_it_choice`), `ark/ui/screens/gameplay/ark_gameplay_hud.gd` (non-blocking `NameItRow` 3-chip bar with 3 s auto-hide + sparkle), `ark/core/save/save_service.gd` & `ark/ui/screens/settings/settings_sheet.gd` (`name_it_enabled` default `true` + `NameItToggleButton`), `tools/capture/capture_runner.gd` (`phase-8` captures), `docs/{progress,ac-matrix,decisions,difficulty-report.csv}`
  - Tests: `tests/lint/test_all_levels_solvable.gd` (AC-8.1), `tests/unit/test_difficulty_tiers.gd` (AC-8.2), `tests/unit/test_rebalance.gd` (AC-8.3), `tests/scene/test_name_it.gd` (AC-8.4), `tests/unit/test_name_it_toggle.gd` (AC-8.5)
- **Risks & Mitigations:**
  - Rebalancing `moves` in `levels.json` must preserve every word, category, wave, rescue, capsule, and characterization invariant -> keep `original_moves` backup field inside each level entry and run full `LevelSolver` + `ContentLint` + `test_characterization_core.gd` + `test_level_balance.gd`.
  - `NameItRow` must never block bubbles or shift board layout -> anchor it as a `MOUSE_FILTER_IGNORE` overlay strip in the upper header/sky zone above bubbles so only the 3 chips capture taps and auto-hide cleanly after 3.0 s.

## Phase 7 — plan
- **Goal:** Deliver the Phase 7 juice & progression-feel systems (`ComboSystem` Ripple Combo x2->x4 with 2.5 s window and pitch/haptic escalation, `SpecialBubbleSystem` realm-specific `Pearl Pulse` / `Ember Burst` / `Frost Hold` / `Sky Breeze` spawned after 2 clean consecutive categories, `TreasureTide` floating coin-pop celebration on Rescue Card with tap-to-skip and Reduce Motion instant fallback, and `FairWindsSystem` 3/5/7 first-attempt streak pre-equipped free helpers + wind badges across Ark, Level Preview, and Toolbelt) while keeping locked gameplay physics/rules 100% intact.
- **Files to add/change:**
  - `ark/systems/combo/combo_system.gd` (Ripple Combo state machine with injectable clock, 2.5 s timeout, x2->x4 cap, +2/+3/+4 coins per merge, reset on timeout or rejected attempt, `combo_stats` persistence)
  - `ark/systems/special_bubbles/special_bubble_system.gd` (consecutively completed clean categories tracker, max 1 held per level, realm mapping `pearl_pulse`/`ember_burst`/`frost_hold`/`sky_breeze`, board application using `MergeRuleEngine` APIs and documented fallbacks)
  - `ark/systems/treasure_tide/treasure_tide.gd` (pure calculation over `EconomyService.get_config()` + floating bubble pop animation helper with 50 ms stagger, tap-to-fast-forward, and Reduce Motion instant mode)
  - `ark/systems/fair_winds/fair_winds_system.gd` (3/5/7 first-attempt streak tracking, deterministic/random pre-equipped free helper selection from `link`/`lightbulb`/`compass`, reset on loss/quit, dirty-level guard so 2nd attempts don't increment streak)
  - Integration points: `ark/systems/level_session/level_session.gd` (owns `ComboSystem` & `SpecialBubbleSystem`, tracks `fair_winds_pre_equipped` free helper usage), `ark/ui/screens/gameplay/ark_gameplay_hud.gd` (Combo chip pop/punch, Special Bubble Toolbelt slot icon/label, Fair Winds wind badges on pre-equipped helpers), `ark/ui/screens/results/rescue_card_screen.gd` (`TreasureTide` visual sequence + tap fast-forward + Fair Winds status), `ark/ui/screens/ark/ark_tab.gd` & `ark/ui/screens/voyage/level_preview_sheet.gd` & `ark/systems/progress/difficulty_service.gd` (Fair Winds badge/copy polish), `scripts/game/board_controller.gd` (additive `merge_rejected.emit("rejected")` in `_resolve_drop` + additive `sync_external_board_mutation` helper logged as `D-019`), `scripts/main.gd` (Fair Winds pre-equip on start, Special Bubble use, win/loss/quit Fair Winds & `combo_stats` recording), `tools/capture/capture_runner.gd` (`phase-7` captures), `docs/{progress,ac-matrix,decisions}.md`
  - Tests: `tests/unit/test_combo.gd` (AC-7.1), `tests/unit/test_special_spawn.gd` (AC-7.2), `tests/unit/test_special_effects.gd` (AC-7.3), `tests/unit/test_treasure_tide.gd` (AC-7.4), `tests/unit/test_fair_winds.gd` (AC-7.5)
- **Risks & Mitigations:**
  - `BoardController._resolve_drop()` did not emit `merge_rejected` on real player drag-and-drop mismatches (only `_attempt_merge()` did) -> emit `merge_rejected.emit("rejected")` in `_resolve_drop()` (`D-019`) so `ComboSystem` and `SpecialBubbleSystem` react identically to both drag-and-drop and tap-assist mismatches.
  - `MergeRuleEngine.revive_add_moves()` sets `moves_from_revive`, which caps `StarRating` at 1★ -> `SpecialBubbleSystem` (`Frost Hold` +3 moves / `Sky Breeze` fallback +2 moves) updates `board["moves"]` cleanly via `MergeRuleEngine.serialize_board()` without touching `moves_from_revive` or altering `merge_rule_engine.gd`.
  - Fair Winds pre-equipped boosters must not modify permanent `state["boosters"]` or spend coins -> store pre-equipped keys in `LevelSession.fair_winds_pre_equipped` for that attempt only and consume them before inventory/coins.

## Phase 6 — plan
- **Goal:** Deliver the new Word Ark gameplay presentation (`LevelSession` adapter over locked `BoardController`/`MergeRuleEngine`, `ArkGameplayHUD` with Pause, Group Knots, Wind counter, Rescue Pod, Combo slot, and realm-skinned Toolbelt, `PauseSheet`, `RescueCardScreen`, `OutOfMovesSheet`, `LevelFailedSheet`, small anchored `MechanicCallout`, and background interruption auto-pause/save/resume) while keeping all locked gameplay physics/rules and Phase 0 characterization baselines 100% intact.
- **Files to add/change:**
  - `ark/systems/level_session/level_session.gd` (adapter over `BoardController`, `GameManager`, `EconomyService`, `DifficultyService`, and `MapCatalog` tracking moves, revives, Second Wind daily check, groups, rescue pod state, pause/resume snapshot, and win coin breakdown)
  - `ark/ui/screens/gameplay/ark_gameplay_hud.{tscn,gd}` (Top bar: Pause, Group Knots rope, Wind counter with `<=5` amber / `<=3` red pulse; Rescue Pod chip + Combo slot; realm-skinned Toolbelt dock with `Kin Thread`, `Lantern`, `Compass`, `Mallet` + Phase 7 Special Bubble tray slot + Hammer targeting banner; `MechanicCallout` / tutorial banner slot; `get_board_play_rect()` safe bounds)
  - `ark/ui/screens/gameplay/pause_sheet.{tscn,gd}` (Resume, Restart with 1-heart confirm, quick Sound/Music/Haptics toggles, Leave with 1-heart confirm)
  - `ark/ui/screens/gameplay/mechanic_callout.{tscn,gd}` (small anchored non-blocking callout using Copy Deck §8 strings for `chain_lock`, `rescue_intro`, `capsule_intro`, `frozen`, `locked`, `hidden`, `scrambled`, `subcategories`)
  - `ark/ui/screens/results/rescue_card_screen.{tscn,gd}` (stars pop, `EconomyService` coin breakdown + persistence, rescued friend / territory mascot moment, Fair Winds progress, `"Next Level"` & `"Voyage"`)
  - `ark/ui/screens/results/out_of_moves_sheet.{tscn,gd}` (`"So close! {g} group(s) left."`, `"+5 moves · {price} coins"` via `EconomyService.continue_price(buy_index)`, `"Second Wind · free today"`, `"Try again"`, `"Leave"`)
  - `ark/ui/screens/results/level_failed_sheet.{tscn,gd}` (`"The tide turned."`, mascot sad pose, `"Try again"` / `"Voyage"`)
  - Integration points (D-PATHS Phase 6): `scripts/game/board_controller.gd` (additive `merge_succeeded` / `merge_rejected` signal emits only, logged as `D-018`), `scripts/main.gd` (activate `ArkGameplayHUD` + `LevelSession` + new sheets + background pause/resume when launched via `SceneRouter` / `ark_ui` mode while preserving standalone `main.tscn` behavior for legacy & characterization tests), `tools/capture/capture_runner.gd` (Phase 6 multi-resolution captures under `docs/captures/phase-6/`), `docs/{progress,ac-matrix,decisions}.md`
  - Tests: `tests/scene/test_out_of_moves.gd` (AC-6.2), `tests/scene/test_results_card.gd` (AC-6.3), `tests/scene/test_pause_resume.gd` (AC-6.4), `tests/scene/test_gameplay_layout.gd` (AC-6.5), plus verifying `tests/characterization/test_characterization_core.gd` (AC-6.1) unchanged
- **Risks & Mitigations:**
  - `test_characterization_core.gd` and pre-existing `tests/test_*.gd` instantiate `res://scenes/main.tscn` directly and expect `UILayer/GameHUD` and `UILayer/Modals` -> keep standalone `main.tscn` defaults intact and enable `ArkGameplayHUD` + Phase 6 sheets when launched via `SceneRouter` (`on_enter`) or explicit `ark_ui = true` param.
  - `test_onboarding_skip.gd` launches `main.tscn` via `SceneRouter` with `onboarding_mode = true` and asserts `OnboardingRescuePod` and `FirstRescueCard` -> preserve `OnboardingRescuePod` & Beat 3 redirect during `onboarding_mode`, hiding `ArkGameplayHUD`'s own Rescue Pod chip during onboarding Level 1 so they never overlap.
  - `D-BOOSTER-NAMES` notes `hammer`/`Mallet` exists in code alongside `Kin Thread`, `Lantern`, `Compass` -> render 4 compact `>= 44pt` Toolbelt booster slots (`Kin Thread`, `Lantern`, `Compass`, `Mallet`) + reserve the Special Bubble tray slot cleanly so `375x667` fits without clipping or overflow.

## Phase 5 — plan
- **Goal:** Replace the Phase 3 territory list in `VoyageTab` with the full **Voyage Chart** (`Realm` carousel with focus scaling & glow, horizontal snapping `Territory` island cards with completion rings & mascot portraits, virtualized 5/6-column `LevelGridSheet` handling 2,350+ levels at >= 58 fps, `LevelPreviewSheet` with mechanic icons/one-liners & Fair Winds preview, one-time Treasure chest claims with coin fly-to-counter animation, and `"Jump to current"` synchronization).
- **Files to add/change:**
  - `ark/systems/progress/difficulty_service.gd` (spec §6.6 tier stub `easy`/`medium`/`hard`/`super_hard` + Fair Winds helper preview)
  - `ark/systems/progress/voyage_progress_service.gd` (read models over `MapCatalog`, `LevelRepository`, `ThemeCatalog`, `MascotCatalog`, and `GameManager` for realms, territories, level grid cells, level preview mechanics, and treasure chest claims)
  - `ark/ui/screens/voyage/voyage_tab.{tscn,gd}` (Realm carousel, horizontal snapping Territory island strip keeping all 30 `ArkCardTile` nodes for AC-4.3 compatibility, Territory chest claim + coin fly animation, `"Jump to current"` chip)
  - `ark/ui/screens/voyage/level_grid_sheet.{tscn,gd}` (virtualized 5-col phone / 6-col iPad grid keeping instantiated cells `<= (visible_rows + 2) * cols` via row/cell pooling, difficulty/rescue/treasure badges, current-level pulse, locked dimming, chest claim)
  - `ark/ui/screens/voyage/level_preview_sheet.{tscn,gd}` (territory/realm header, difficulty badge, `ArkStarRow`, `"{n} groups · {m} moves"`, mechanic icons & Copy Deck one-liners, Fair Winds preview, `"Play"` launch)
  - `tools/capture/capture_runner.gd` (Phase 5 captures under `docs/captures/phase-5/` across `375x667`, `390x844`, `430x932`, `1024x1366`) & `docs/{progress,ac-matrix,decisions}.md` (D-017)
  - Tests: `tests/scene/test_grid_virtualization.gd` (AC-5.1), `tests/scene/test_level_preview_data.gd` (AC-5.2), `tests/scene/test_voyage_launch.gd` (AC-5.3), `tests/scene/test_voyage_locks.gd` (AC-5.4), `tests/unit/test_chest_claim.gd` (AC-5.5)
- **Risks & Mitigations:**
  - `test_cold_start_nonempty.gd` (AC-4.3) asserts `voyage_tab.find_children("*", "ArkCardTile", true, false).size() >= 30` -> keep all 30 territory island `ArkCardTile` cards in `TerritoryStrip` and filter visibility by `_selected_realm` (scrolling to focus when realm switches).
  - Virtualized `LevelGridSheet` must never instantiate all cells for large territories (`130` levels in Heaven Eternal Paradise or `2,350` in stress test) -> pool strictly `visible_rows + 2` row nodes inside a sized `GridSpacer` and recycle cell bindings on scroll.
  - Headless `Viewport` / `ScrollContainer` layout sizes before first frame -> support explicit `set_viewport_size_override` and layout pass so both desktop profiling and headless tests measure accurate visible row bounds.

## Phase 4 — plan
- **Goal:** Establish Word Ark's cozy word-rescue positioning in the first 90 seconds (Beats 1–4 + Returning-player sheet) with zero empty screens after onboarding and full localized copy across `en`, `de`, `ja`, and all 9 locales.
- **Files to add/change:**
  - `ark/data/onboarding.json` (Beats 1–4 copy, Pip companion metadata, returning bullets, localized Copy Deck for all 9 locales)
  - `ark/systems/onboarding/onboarding_service.gd` (pure state transitions, `complete_onboarding`, `should_show_returning_sheet`, `mark_returning_sheet_seen`, `get_roster_preview_entries`, `register_translations`)
  - `ark/ui/screens/onboarding/{onboarding_storm,rescue_pod_overlay,first_rescue_card,returning_sheet}.{tscn,gd}`
  - Integration points (D-PATHS Phase 4 + D-016): `ark/ui/screens/shell/onboarding_entry.gd` (hosts Beat 1 `OnboardingStorm`), `ark/ui/screens/shell/ark_shell.gd` (Returning-player sheet + Beat 4 coach mark forwarding), `ark/ui/screens/ark/ark_tab.gd` (Beat 4 coach mark + Roster preview with Pip & upcoming silhouettes), `scripts/main.gd` (`onboarding_mode` Level 1 `RescuePodOverlay` + Beat 3 `FirstRescueCard` launch on Level 1 win), `scripts/game/tutorial_controller.gd` (onboarding Copy Deck banner strings when `onboarding_mode` is active), `tools/capture/capture_runner.gd` (Phase 4 captures in `en`, `de`, `ja` at `375x667` and `1024x1366`)
  - Tests: `tests/unit/test_onboarding_state.gd` (AC-4.1), `tests/scene/test_onboarding_skip.gd` (AC-4.2), `tests/scene/test_cold_start_nonempty.gd` (AC-4.3), `tests/scene/test_returning_sheet.gd` (AC-4.4)
- **Risks & Mitigations:**
  - Existing `test_tutorial_and_spawning.gd` asserts standalone Level 1 banner heading `"Keep merging"` -> keep standalone `TutorialController` strings unchanged and switch to Word Ark Copy Deck strings only when `onboarding_mode` is explicitly enabled via router launch.
  - Existing `test_boot_flow.gd` asserts `res://ark/ui/screens/shell/onboarding_entry.tscn` is reached on fresh boot -> keep `onboarding_entry.tscn` as the router entry point hosting `OnboardingStorm` Beat 1.
  - `test_shell_safe_area.gd` verifies all visible `BaseButton` nodes in `ArkShell` remain inside safe-area bounds -> render Roster preview tiles on `ArkTab` as `ArkCardTile` / non-`BaseButton` containers and keep `SetSailButton` above the fold.

## Phase 3 — plan
- **Goal:** Establish the Word Ark persistent navigation shell (`ArkShell`), `SceneRouter` autoload (screen stack, sheet stack, `tide_wipe` / `fade` transitions, threaded preloading), `HeartsService` adapter, `ArkSplash` -> `ArkLoader` -> `OnboardingEntry` / `ArkShell` boot flow, functional initial `Ark` / `Voyage` / `Daily` / `Journal` tabs, full offline-safe `SettingsSheet`, and Phase 3 gameplay route wiring without breaking locked gameplay or characterization tests.
- **Files to add/change:**
  - `ark/core/router/scene_router.gd`, `ark/services/hearts_service.gd`, `ark/services/accessibility.gd` (`flush_save()` persistence fix, D-015)
  - `ark/ui/screens/splash/ark_splash.{tscn,gd}`, `ark/ui/screens/loader/ark_loader.{tscn,gd}`
  - `ark/ui/screens/shell/{ark_shell,onboarding_entry,hearts_sheet}.{tscn,gd}`
  - `ark/ui/screens/ark/ark_tab.{tscn,gd}`, `ark/ui/screens/voyage/voyage_tab.{tscn,gd}`, `ark/ui/screens/daily/daily_tab.{tscn,gd}`, `ark/ui/screens/journal/journal_tab.{tscn,gd}`
  - `ark/ui/screens/settings/settings_sheet.{tscn,gd}`
  - Integration points (D-PATHS Phase 3): `project.godot` (`run/main_scene` -> `ark_splash.tscn` + `SceneRouter` / `HeartsService` autoloads), `scripts/main.gd` + `scripts/ui/modals.gd` (embedded router launch/exit mode), `tools/capture/capture_runner.gd` (Phase 3 captures)
  - Tests: `tests/scene/test_boot_flow.gd` (AC-3.1), `tests/scene/test_tab_stress.gd` (AC-3.2), `tests/scene/test_sheet_dismiss.gd` (AC-3.3), `tests/scene/test_shell_safe_area.gd` (AC-3.4), `tests/unit/test_settings_persist.gd` (AC-3.5)
- **Risks & Mitigations:**
  - Rapid tab switching could leak nodes or leave two tabs visible -> cache the 4 tab views inside `ArkShell`, cancel active slide tweens on new tab tap, and enforce single-visible-tab invariant after slide settles.
  - Characterization test `test_characterization_core.gd` instantiates `res://scenes/main.tscn` directly -> keep `main.tscn` intact with standalone behavior by default and add an opt-in router launch path (`launch_from_router`) so existing tests stay 100% unchanged.

## Phase 2 — plan
- **Goal:** Build the reusable Word Ark design system (`ArkTokens`, `ArkTheme`, `ark_theme.tres`), `MotionKit` animation engine (with realm personalities, node-owned tween cleanup, and Reduce Motion), core UI services (`HapticsService`, `AudioFx`, `AccessibilityService`, `InputGuard`), Atkinson Hyperlegible Easy-Read fonts, 15 reusable UI components under `res://ark/ui/components/`, and the `tools/ui_gallery.tscn` showcase.
- **Files to add/change (Phase 2 Allowed only):**
  - Fonts: `ark/fonts/AtkinsonHyperlegible-{Regular,Bold,Italic,BoldItalic}.ttf`, `ark/fonts/LICENSES/OFL.txt`.
  - Services & Motion: `ark/services/accessibility.gd`, `ark/services/input_guard.gd`, `ark/services/haptics.gd`, `ark/services/audio_fx.gd`, `ark/motion/motion_kit.gd`.
  - Theme & Tokens: `ark/ui/theme/ark_tokens.gd`, `ark/ui/theme/ark_theme.gd`, `ark/ui/theme/ark_theme.tres`.
  - Components (`ark/ui/components/*.{tscn,gd}` + `README.md`): `ark_button`, `ark_panel`, `bottom_sheet`, `ark_dialog`, `ark_toast`, `ark_chip`, `resource_counter`, `ark_tab_bar`, `card_tile`, `stagger_list`, `safe_area_container`, `realm_backdrop`, `progress_ring`, `star_row`, `ark_badge`.
  - Gallery & Capture: `tools/ui_gallery.tscn`, `tools/ui_gallery.gd`, `tools/capture/capture_runner.gd` (Phase 2 gallery capture mode via `--out=.../phase-2`).
  - Tests: `tests/scene/test_ark_button.gd` (AC-2.1), `tests/scene/test_motion_lifecycle.gd` (AC-2.2), `tests/unit/test_motion_reduce.gd` (AC-2.3), `tests/scene/test_text_fit.gd` (AC-2.4), `tests/scene/test_safe_area.gd` (AC-2.5).
  - Config & Docs: `project.godot` (register 5 new autoloads only: `AccessibilityService`, `InputGuard`, `HapticsService`, `AudioFx`, `MotionKit`), `docs/{progress,ac-matrix}.md`.
- **Tests (written first, confirmed RED before implementation):**
  - `tests/scene/test_ark_button.gd` (AC-2.1 — 1-frame press feedback, haptic trigger, 300 ms repeat-tap guard, 44 pt min target)
  - `tests/scene/test_motion_lifecycle.gd` (AC-2.2 — active tweens killed cleanly on `tree_exiting`, zero errors/orphans)
  - `tests/unit/test_motion_reduce.gd` (AC-2.3 — Reduce Motion swaps movement/scale presets for `<= 120 ms` fades and disables particles)
  - `tests/scene/test_text_fit.gd` (AC-2.4 — `tools/ui_gallery.tscn` renders all components without label clipping/overflow at 130% text scale and Easy-Read across `375x667` and `1024x1366`)
  - `tests/scene/test_safe_area.gd` (AC-2.5 — `BottomSheet` keeps all controls and content inside debug safe-area insets)
- **Risks & Mitigations:**
  - `BottomSheet` and `ArkButton` under `130%` text scale + Easy-Read at `375x667` can clip if labels lack `autowrap_mode` or minimum heights -> make `ArkButton` expand height smoothly when font scales and enable `AUTOWRAP_WORD_SMART` + `clip_text = false` on gallery labels with responsive wrapping.
  - `scripts/capture.sh` is outside Phase 2 Allowed files -> `tools/capture/capture_runner.gd` detects `phase-2` in `--out=` and renders the Phase 2 UI Gallery across realms, Easy-Read 130%, and safe-area BottomSheet automatically.

## Phase 1 — plan
- **Goal:** Remove every trace of old/competitor branding (`Cohere`, `Merge Bubbles`, `COH-`, `logo_merge_bubbles.png`) and confirm zero ad/IAP code; introduce `BrandConfig`, `SaveService` (v2 atomic save + backup + v1->v2 migration + roster derivation), `EconomyConfig` + `EconomyService` (spec §6.1–6.6), `tools/content_lint.gd`, and `tools/level_solver.gd` skeleton.
- **Files to add/change (Phase 1 Allowed only):**
  - New: `ark/config/brand_config.gd`, `ark/config/economy_config.gd`, `ark/core/save/save_service.gd`, `ark/core/economy/economy_service.gd`, `tools/content_lint.gd`, `tools/level_solver.gd` (skeleton), `tests/lint/test_forbidden_symbols.gd`, `tests/lint/test_content_lint.gd`, `tests/unit/test_save_migration.gd`, `tests/unit/test_save_atomic.gd`, `tests/unit/test_economy.gd`.
  - Integration points (D-PATHS Phase 1): `project.godot` (`config/name` & `config/description` only), `export_presets.cfg` (display name, clean bundle ID, iOS preset `15.6`), `scripts/ui/splash_view.gd` (remove `"cohere"` & `logo_merge_bubbles.png`), delete `assets/textures/logo_merge_bubbles.png*`, `scripts/core/localization.gd` (replace `"Cohere"` notices across 9 locales), `scripts/services/save_manager.gd` & `scripts/services/game_manager.gd` & `scripts/ui/modals.gd` (`WA-` ID + Save v2 & EconomyService adapters), `scripts/main.gd` (header comment), `docs/{progress,ac-matrix,decisions,content-review.csv,rules/release-checklist.md}`.
- **Tests (written first, confirmed RED before implementation):**
  - `tests/lint/test_forbidden_symbols.gd` (AC-1.1)
  - `tests/unit/test_save_migration.gd` (AC-1.2 — 3 fixtures: new, mid-game, late-game)
  - `tests/unit/test_save_atomic.gd` (AC-1.3 — interrupted `.tmp` / corrupted primary -> `.bak` recovery)
  - `tests/unit/test_economy.gd` (AC-1.4 — all §6.1–6.6 reward, tier, continue price, companion, and spend/grant cases)
  - `tests/lint/test_content_lint.gd` (AC-1.5 — 2,350-level content lint zero errors)
- **Risks & Mitigations:**
  - `verify.sh` fails on ANY `[Cc]ohere|COH-` in exported `.gd/.cfg/.json/.tscn` once `phase-1-start` is tagged -> `SaveService` normalizes player IDs by extracting numeric digits (never embedding `"COH-"`) and discovers legacy v1 saves in `user://` by scanning `*_save.json` with `version == 1` (never embedding `"cohere"`).
  - Existing `test_persistence.gd` and `test_characterization_core.gd` call `SaveManager` & `GameManager` -> keep `SaveManager` & `GameManager` public APIs intact as thin adapters over `SaveService` & `EconomyService`.

## Phase 0 — plan
- **Goal:** Audit the untouched Cohere / Merge Bubbles codebase (`project.godot`, rules, data counts, monetization/branding scan), document `docs/locked.md` and `docs/decisions.md` (`D-ENGINE`, `D-PATHS`, `D-MONETIZATION-FOUND`, `D-ANALYTICS`, `D-BOOSTER-NAMES`, `D-MERGE-RULE`, `D-FPS`), set up offline test runner `tests/runner/run_tests.gd` + `scripts/verify.sh` + `scripts/capture.sh` + `tools/capture/capture_runner.gd` + baseline captures, and characterize locked core gameplay (`MergeRuleEngine`, `StarRating`, `HeartRules`, `DailySpinRules`).
- **Files to add/change (Phase 0 Allowed only):** `docs/{audit,locked,decisions,progress,ac-matrix,baseline}.md`, `docs/content-review.csv`, `docs/captures/.gdignore`, `tests/{runner/run_tests.gd,lint/test_docs_present.gd,lint/test_export_excludes.gd,characterization/test_characterization_core.gd}`, `tools/capture/capture_runner.gd`, `scripts/{verify.sh,capture.sh}` (binary path + hash tool adaptation only), `export_presets.cfg` (`exclude_filter` only), `.gitignore`.
- **Tests (written first, confirmed RED before Phase 0 docs/config edits):** `tests/lint/test_docs_present.gd`, `tests/lint/test_export_excludes.gd`, `tests/characterization/test_characterization_core.gd`.
- **Risks & Mitigations:** Godot 4.7 on Windows runs under Git Bash (`D:\Git\bin\bash.exe`) with `sha256sum` instead of `shasum`; `verify.sh` / `capture.sh` detect both without changing verification semantics. `cohere/export_presets.cfg` is gitignored by root `.gitignore`; local `exclude_filter` is still updated and verified by `test_export_excludes.gd`. Capture folder uses `.gdignore` so baseline PNGs are not imported as game textures.

| Phase | Status | Start tag | Done tag | Notes / BLOCKED |
|---|---|---|---|---|
| 0 Audit & harness | DONE | phase-0-start | phase-0-done | Audited `cohere/` (`2,350` levels, `0` ads/IAP/network); added offline runner (`tests/runner/run_tests.gd`), `verify.sh`, `capture.sh`, `capture_runner.gd`, `docs/{audit,locked,decisions,baseline,ac-matrix}.md`, `content-review.csv`; `57/57` tests & `20` baseline PNGs verified. Assumptions: D-008..D-011 (`word-ark` branch, no iOS preset yet in `export_presets.cfg`, `hammer`/`Mallet` booster present). |
| 1 Rebrand, cleanup, save v2, content QA | DONE | phase-1-start | phase-1-done | Removed all old/competitor branding & `logo_merge_bubbles.png`, added `BrandConfig`, `EconomyConfig`, `EconomyService` (spec §6.1–6.6), `SaveService` v2 + v1 migration + derived roster, `tools/content_lint.gd`, `tools/level_solver.gd` skeleton, iOS export preset (`15.6`); `verify.sh full` `179/179` + `test_persistence.gd` `17/17` + 20 Phase 1 PNGs verified. D-012 logged. |
| 2 Design system & MotionKit | DONE | phase-2-start | phase-2-done | Added Atkinson Hyperlegible fonts (`OFL.txt`), `ArkTokens`, `ArkTheme` (`ark_theme.tres`), `MotionKit` (node-owned tween lifecycle + Reduce Motion), `AccessibilityService`, `InputGuard`, `HapticsService`, `AudioFx`, 15 reusable components (`ark/ui/components/*`), and `tools/ui_gallery.tscn`; `verify.sh full` `232/232` + 16 Phase 2 PNGs verified. D-013..D-014 logged. |
| 3 Navigation shell & router | DONE | phase-3-start | phase-3-done | Added `SceneRouter` (`tide_wipe`/`fade`, sheet stack, `ResourceLoader.load_threaded_*` preload), `HeartsService`, `ArkSplash` -> `ArkLoader` -> `OnboardingEntry` / `ArkShell` (4 functional tabs: `Ark`, `Voyage`, `Daily`, `Journal`), `HeartsSheet`, `SettingsSheet` (audio, language, accessibility, offline legal/support notices, Copy Player ID, About), and `main.gd` embedded router launch; `verify.sh full` `300/300` + `28` Phase 3 PNGs verified. D-015 logged. |
| 4 Onboarding & cold start | DONE | phase-4-start | phase-4-done | Added `ark/data/onboarding.json`, `OnboardingService` (9-locale Copy Deck registry + Pip `mascot_ocean_octopus` rewards + returning-sheet eligibility), Beats 1–4 (`OnboardingStorm`, `RescuePodOverlay`, `FirstRescueCard`, `ArkTab` coach mark + Roster preview), and one-time `ReturningPlayerSheet`; `verify.sh full` `365/365` (`22` files) + `36` Phase 4 PNGs (`en`/`de`/`ja` across `375x667`..`1024x1366`) verified. D-016 logged. |
| 5 Voyage Chart | DONE | phase-5-start | phase-5-done | Added `DifficultyService` (spec §6.6 tier stub & Fair Winds preview), `VoyageProgressService` read models, `VoyageTab` (Realm carousel with `0.92->1.0` focus/glow, horizontal Territory island strip with portrait/ring/chest claim & coin fly-to-counter FX, `"Jump to current"`), virtualized 5/6-col `LevelGridSheet`, and `LevelPreviewSheet` with sticky `"Play"` CTA & mechanic highlights; `verify.sh full` `433/433` (`27` files) + `12` Phase 5 PNGs verified. D-017 logged. |
| 6 Gameplay screen & results | DONE | phase-6-start | phase-6-done | Added `LevelSession` adapter over `BoardController` (with additive `merge_succeeded`/`merge_rejected` signal emits), `ArkGameplayHUD` (Pause, Group Knots rope, Wind counter `<=5` amber / `<=3` red pulse, Rescue Pod chip, Combo slot, realm Toolbelt `Kin Thread`/`Lantern`/`Compass`/`Mallet` + Special Bubble slot), `MechanicCallout` non-blocking Copy Deck callouts, `PauseSheet` (background auto-pause/save/resume + quick toggles + 1-heart confirm), `OutOfMovesSheet` (`300->450` + daily `Second Wind`), `LevelFailedSheet`, and `RescueCardScreen` (`EconomyService` breakdown + persistence); `verify.sh full` `512/512` (`31` files) + `16` Phase 6 PNGs verified. D-018 logged. |
| 7 Juice systems | DONE | phase-7-start | phase-7-done | Added `ComboSystem` (2.5 s window, x2->x4 cap, +2/+3/+4 coins, `AudioFx` pitch step, `combo_stats`), `SpecialBubbleSystem` (2 clean consecutive categories, max 1 held, `Pearl Pulse`/`Ember Burst`/`Frost Hold`/`Sky Breeze` + fallbacks), `TreasureTide` (5 coins/move cap 60, 50 ms stagger bubble pops, tap fast-forward, Reduce Motion instant), and `FairWindsSystem` (3/5/7 free per-level helpers + `Wind` Toolbelt badges + retry/quit guard); `verify.sh full` `551/551` (`36` files) + `8` Phase 7 PNGs verified. D-019..D-020 logged. |
| 8 Difficulty & Name-It | DONE | phase-8-start | phase-8-done | Added `DifficultyTiers`, `LevelSolverTool` (`D-SOLVER`), `RebalanceMovesTool` (`levels.json` reversible `moves` rebalance + `original_moves` backup + `docs/difficulty-report.csv` across `2,350` levels, `unsolvable=0`), and non-blocking `NameItSystem` (`+15` coins, same-realm decoys, off L1–5, `SettingsSheet` toggle persisted in `SaveService`), plus near-miss `1 group` / `N groups` verification; `verify.sh full` `601/601` (`41` files) + `8` Phase 8 PNGs verified. D-021 logged. |
| 9 The Ark meta | TODO | | | |
| 10 Daily, Festival, Journal | TODO | | | |
| 11 Native plugin, a11y, l10n | TODO | | | |
| 12 Performance & polish | TODO | | | |
| 13 Compliance & release | TODO | | | |

## TODO_FROM_JJ (release blockers)
- TODO_FROM_JJ_PRIVACY_URL
- TODO_FROM_JJ_TERMS_URL
- TODO_FROM_JJ_SUPPORT_URL
- TODO_FROM_JJ_SUPPORT_EMAIL
- TODO_FROM_JJ_TRADEMARK_CHECKED
- Review `docs/content-review.csv` and `word_cards.json` entries marked `needs_jj_review`

## Phase 9 — plan
- **Deliverables:**
  - `ark/data/friends.json` (30 territory friends matching `MapCatalog` & `MascotCatalog`, 6 perk types: `extra_move`, `free_lantern`, `reveal_hidden`, `crack_frozen`, `coin_bonus_pct`, `treasure_tide_cap`) & `ark/data/achievements.json` (>= 25 milestone achievements).
  - `ark/systems/{roster,companion,rank,achievements,supplies,daily_wheel,backdrops}/`: `roster_service.gd`, `companion_service.gd`, `voyage_rank_service.gd`, `achievements_service.gd`, `supplies_service.gd`, `daily_wheel_service.gd`, `backdrops_service.gd`.
  - Upgraded `ark_tab.gd` (interactive 8-friend deck stage, companion selector trigger, Set Sail CTA, Daily & Fair Winds cards, secondary Roster / Customize / Supplies / Daily Wheel row), `roster_sheet.{tscn,gd}`, `friend_sheet.{tscn,gd}`, `supplies_sheet.{tscn,gd}` (coins-only `×1`/`×3` at `250`/`750`), `backdrops_sheet.{tscn,gd}`, `daily_wheel_sheet.{tscn,gd}` (free 1/local-day + countdown + odds table), `hearts_sheet.gd` (300-coin refill + Practice Heart), plus `level_session.gd` & `main.gd` Companion perk / roster join / rank-up / achievement toast wiring.
- **Verification:** `test_roster_join.gd`, `test_companion_perks.gd`, `test_supplies.gd`, `test_daily_wheel.gd`, `test_achievements.gd`; `bash scripts/capture.sh 9`; `bash scripts/verify.sh full`.

## Phase 9 — DONE
- **Delivered:**
  - Data catalogs `ark/data/friends.json` (30 friends matching `MapCatalog` & `MascotCatalog` across 6 evenly distributed Companion perks) and `ark/data/achievements.json` (28 milestone achievements).
  - Core systems: `RosterService` (`ark/systems/roster/roster_service.gd`), `CompanionService` (`ark/systems/companion/companion_service.gd`), `VoyageRankService` (`ark/systems/rank/voyage_rank_service.gd`), `SuppliesService` (`ark/systems/supplies/supplies_service.gd`), `DailyWheelService` (`ark/systems/daily_wheel/daily_wheel_service.gd`), `BackdropsService` (`ark/systems/backdrops/backdrops_service.gd`), `AchievementsService` (`ark/systems/achievements/achievements_service.gd`), plus `SaveService` `last_daily_spin_date` persistence (`D-022`).
  - UI screens & integration: upgraded `ark_tab.gd` (compact above-the-fold Ark Deck hero card, up to 8 idling Crew tiles, Voyage Rank progress, `Set Sail`, 2×2 Roster/Customize/Supplies/Daily Wheel buttons, cold-start `ArkRosterList`), `roster_sheet.{tscn,gd}`, `friend_sheet.{tscn,gd}`, `supplies_sheet.{tscn,gd}`, `backdrops_sheet.{tscn,gd}`, `daily_wheel_sheet.{tscn,gd}`, `hearts_sheet.gd` (300-coin refill + Practice Heart), `level_session.gd`, `ark_gameplay_hud.gd` (free Companion Lantern badge), `rescue_card_screen.gd` (join / rank / achievement notices), and `main.gd` (start perks, empty booster -> `SuppliesSheet`, win join/rank/achievements).
- **Verification:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=46 passed=634 failed=0`, 0 engine errors, 0 forbidden symbols, 0 placeholders. Inspected `phase-9` captures (`ark_deck`, `roster_sheet`, `supplies_sheet`, `daily_wheel_sheet` across `375x667`..`1024x1366`).

## Phase 10 — plan
- **Deliverables:**
  - `ark/systems/daily/daily_rescue_service.gd`: Deterministic date-based Medium-pool selection (`YYYY-MM-DD`), 0-heart play, 7-day flame track, Streak Shields (`max 2`) protecting 1 missed day, and clock-manipulation guard.
  - `ark/systems/festival/festival_service.gd`: Weekly Realm Festival rotating ISO week `mod 4` (`ocean`/`fire`/`ice`/`heaven`), 10 deterministic stages per week, ×1.5 coin reward, completion badge history in `save.festival`.
  - `ark/data/word_cards.json` + `ark/systems/journal/word_journal_service.gd`: Extracted Word Cards across Levels 1–300 with clues/fun facts (`review_status: needs_jj_review`), deduplicated discovery tracking, live search across title & words, card detail sheet `ark/ui/screens/journal/word_card_sheet.{tscn,gd}`.
  - Upgraded `ark/ui/screens/daily/daily_tab.gd` (7-day flame track + Shield counter + Play Daily CTA + Weekly Realm Festival 10-stage board & Play Festival CTA) and `ark/ui/screens/journal/journal_tab.gd` (`Word Cards`, `Rescue Log`, `Achievements`, `Stats` segments + live `JournalSearchInput` + tappable Word Card detail), plus `SceneRouter` / `ArkShell` / `main.gd` daily & festival gameplay mode routing and card discovery recording.
- **Verification:** `test_daily_rescue.gd`, `test_festival.gd`, `test_word_journal.gd`, `test_journal_search.gd`; `bash scripts/capture.sh 10`; `bash scripts/verify.sh full`.

## Phase 10 — DONE
- **Delivered:**
  - `ark/systems/daily/daily_rescue_service.gd`: Deterministic date-based (`YYYY-MM-DD`) Medium-pool selection, unlocks after Level 5, 0-heart gameplay, 7-day flame track, Streak Shields (`max 2`) protecting 1 missed day, and device clock rollback guard.
  - `ark/systems/festival/festival_service.gd`: Weekly Realm Festival rotating ISO week `mod 4` (`ocean`/`fire`/`ice`/`heaven`), 10 deterministic levels per week, `×1.5` coins via `EconomyService.festival_reward()`, and completion badge persistence.
  - `ark/data/word_cards.json` (`614` authored cards from Levels 1–300 tagged `review_status: needs_jj_review` via `tools/generate_word_cards.gd`), `ark/systems/journal/word_journal_service.gd`, and `ark/ui/screens/journal/word_card_sheet.{tscn,gd}`.
  - Upgraded `ark/ui/screens/daily/daily_tab.gd` (7-day flame track + Shield counter + Play Daily CTA + Weekly Realm Festival 10-stage strip), `ark/ui/screens/journal/journal_tab.gd` (`Word Cards`, `Rescue Log`, `Achievements`, `Stats` segments + live `JournalSearchInput` + card detail sheet), plus `SceneRouter` / `ArkShell` / `main.gd` daily & festival mode routing and Word Card collection.
- **Verification:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=50 passed=656 failed=0`, 0 engine errors, 0 forbidden symbols, 0 placeholders. Inspected `phase-10` captures (`daily_tab`, `journal_cards`, `word_card_sheet` across `375x667`..`1024x1366`).

## Phase 11 — plan
- **Deliverables:**
  - `ios/plugins/word_ark_native/` (`word_ark_native.gdip`, `WordArkNative.h`, `WordArkNative.mm`, `WordArkNativeBridge.swift`, `BUILD.md`) implementing iOS Reduce Motion, VoiceOver, Dynamic Type scale, UIImpactFeedbackGenerator / UINotificationFeedbackGenerator, and UNUserNotificationCenter (Xcode `.xcframework` build documented as BLOCKED on Windows for JJ).
  - `ark/services/notification_service.gd` (Autoload `NotificationService`): max 1/day local schedule planner, L10 / first Daily Rescue pre-prompt trigger, honest `"Available on iPhone and iPad"` non-iOS fallback.
  - Updated `ark/services/accessibility.gd` (`sync_from_platform`, `set_system_reduce_motion`), `scripts/game/bubble_entity.gd` (`ColorblindPatternBadge` for states & merged stacks), `ark/ui/screens/settings/settings_sheet.gd` (Notifications section + time selector + status), `ark/data/localization_ark.json` + `scripts/core/localization.gd` covering all 9 locales.
- **Verification:** `test_notifications.gd`, `test_native_bridge.gd`, `test_localization_9_locales.gd`, `test_a11y_settings.gd`; `bash scripts/capture.sh 11`; `bash scripts/verify.sh full`.

## Phase 11 — DONE (Xcode `.xcframework` binary compilation BLOCKED on Windows -> JJ macOS)
- **Delivered:**
  - `ios/plugins/word_ark_native/` (`word_ark_native.gdip`, `WordArkNative.h`, `WordArkNative.mm`, `WordArkNativeBridge.swift`, `BUILD.md`): native Reduce Motion, VoiceOver, Dynamic Type scale, UIImpact/Notification Haptics, and `UNUserNotificationCenter` wrapper.
  - `ark/services/notification_service.gd` (Autoload `NotificationService` in `project.godot`): max 1/day local calendar schedule planner (`MAX_PER_DAY = 1`), L10 / first Daily Rescue pre-prompt trigger (`ArkShell`), honest `"Available on iPhone and iPad"` non-iOS fallback.
  - `ark/services/accessibility.gd` (`sync_from_platform()`), `scripts/game/bubble_entity.gd` (`ColorblindPatternBadge` rendered on states & merged stacks when `colorblind_patterns` is enabled), `ark/ui/screens/settings/settings_sheet.gd` (Notifications section), and `ark/data/localization_ark.json` + `Localization.ensure_registered()` covering all 9 locales.
- **Verification:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=54 passed=672 failed=0`, 0 engine errors, 0 forbidden strings, 0 placeholders. Inspected `phase-11` captures (`l10n_de_easyread_*` & `l10n_ja_settings_*`).

## Phase 12 — plan
- **Deliverables:**
  - Dedicated iPad layout (`>= 700px`): `VoyageTab` side-by-side two-pane layout (`VoyageTwoPane` = Realms column left + Territory grid/strip right) & `JournalTab` 2-column Word Cards grid (`GridContainer` `columns = 2` on `>= 700px`, `1` on mobile), preserving `TabBar` & `RescueCardScreen` `<= 560pt` centered widths.
  - Contrast & accessibility verification across `ArkTokens` & realm palettes (`test_contrast_tokens.gd`), zero orphan leaks across `ArkShell` tabs & `BoardController` (`test_leaks.gd`), and CPU frame budget profiling vs Phase 0 `docs/baseline.md` (`test_frame_budget.gd` + `docs/perf-report.md`).
  - Phase 12 visual captures at 130% Easy-Read & simulated safe-area insets across `375x667`, `390x844`, `430x932`, and `1024x1366` iPad two-pane.
- **Verification:** `test_frame_budget.gd`, `test_leaks.gd`, `test_contrast_tokens.gd`, `test_ipad_layout.gd`; `bash scripts/capture.sh 12`; `bash scripts/verify.sh full`.

## Phase 12 — DONE
- **Delivered:**
  - Dedicated iPad (`>= 700px`) responsive layouts: `VoyageTwoPane` (`voyage_tab.gd`) splits Realms (left vertical rail) & Territories (right) cleanly while staying stacked on phones `< 700px`; `JournalCardsList` (`journal_tab.gd`) adapts dynamically between `columns = 2` on iPad and `columns = 1` full-width `SIZE_EXPAND_FILL` cards on phone.
  - `docs/perf-report.md`: benchmarked against Phase 0 `docs/baseline.md` (`load_ms: 476.0 -> 434.1`, `avg_ms: 0.465 -> 0.458`, `p95_ms: 1.023 -> 0.967`, `max_ms: 1.743 -> 1.519`, `orphan_delta: 0`), plus Level 2350 late-game stress (`avg=0.586ms`, `p95=1.329ms`).
  - `tests/lint/test_contrast_tokens.gd` (`13/13` WCAG contrast checks), `tests/perf/test_frame_budget.gd` (`2/2`), `tests/perf/test_leaks.gd` (`2/2`), `tests/scene/test_ipad_layout.gd` (`4/4`).
- **Verification:** `bash scripts/verify.sh full` -> `RUN_TESTS_SUMMARY files=58 passed=693 failed=0`, 0 engine errors, 0 forbidden strings. Inspected `docs/captures/phase-12/*.png` at `130% Easy-Read` & safe insets across `375x667`..`1024x1366`.

## Phase 13 — plan
- **Deliverables:**
  - Dead-code & orphan cleanup check across `res://ark/` & `docs/`
  - Legal & compliance suite: `ark/legal/{privacy_policy.md, terms_of_use.md, licenses.md}`, `ios/PrivacyInfo.xcprivacy`, `docs/compliance-report.md`, and wired offline legal notices in `SettingsSheet`.
  - App Store submission pack: `docs/store/{app-store-metadata.md, app-review-notes.md, privacy-nutrition-label.json, icon-brief.md}`.
  - Final Verification & Handoff: `tests/lint/test_store_metadata.gd`, `tests/lint/test_release_gate.gd`, updated `docs/ac-matrix.md` (`AC-0.1..AC-13.5`), and `docs/FINAL-REPORT.md`.
- **Verification:** `bash scripts/verify.sh full` + release-gate (`RELEASE=1` check against `TODO_FROM_JJ_*` reported cleanly as JJ pre-submission gate).

## Phase 13 — DONE
- **Delivered:** `ark/legal/{privacy_policy.md, terms_of_use.md, licenses.md}` (wired into `SettingsSheet`), `ios/PrivacyInfo.xcprivacy`, `docs/compliance-report.md`, `docs/store/{app-store-metadata.md, app-review-notes.md, privacy-nutrition-label.json, icon-brief.md}`, `docs/FINAL-REPORT.md`, `tests/lint/test_store_metadata.gd`, and `tests/lint/test_release_gate.gd`.
- **Verification:** `bash scripts/verify.sh full` passing 100%, `.phase-lock` removed, all phases 0–13 complete.
