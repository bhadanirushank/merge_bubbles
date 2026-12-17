# Tasks — Phase Contracts (Word Ark)

Conventions:
- `{EXISTING}` = existing project files. Real paths are recorded by Phase 0 in `docs/decisions.md` → D-PATHS. "Integration points" = the only existing files a phase may edit, listed in D-PATHS under that phase.
- New code goes under `res://ark/` (subfolders: `config/ core/ services/ motion/ ui/components/ ui/screens/ systems/ data/ native/`). If the existing project has a strong feature-folder convention, mirror it inside `res://ark/` and log it.
- Every AC: `AC-N.x WHEN <trigger> THE SYSTEM SHALL <behavior>` — **Verify by:** unit | scene | lint | capture | MANUAL.
- Validation checkpoint = `bash scripts/verify.sh full` green + captures reviewed + ac-matrix updated.

---

## Phase 0 — Audit, Locked list, Test harness (no gameplay change)
**Lead:** Senior Godot Engine Architect + QA Engineer
**Goal:** Understand the project precisely, lock what must not change, and install a working test/verify pipeline with characterization tests of the current gameplay.
**Allowed files:** `docs/**`, `tests/**`, `tools/**`, `scripts/**`, `.cursor/**`, `addons/gut/**` (test addon only), `export_presets.cfg` (only to exclude `tests/*, tools/*, addons/gut/*` from export), `.gitignore`.
**Do-not-touch:** all gameplay scripts/scenes/assets/data.
**Out of scope:** any visual or behavior change.
**New packages:** GUT (Godot Unit Test) — version matching the engine major (GUT 9.x for Godot 4.x, GUT 7.x for Godot 3.x), dev-only, excluded from export. If it cannot be obtained offline, write a minimal in-repo runner `tests/runner/run_tests.gd` instead and log it.

**Build steps**
1. Read `project.godot`: engine version (`config/features`), renderer, main scene, autoloads, input map, display/stretch settings, orientation, iOS export preset (bundle ID, min iOS version, capabilities). Record in D-ENGINE.
2. Map the architecture: list scenes, autoloads, managers, data files (levels, categories, localization), save system (path, format, keys), audio, particles, shaders. Write `docs/audit.md` with a tree + one line per file's responsibility.
3. Confirm gameplay rules from code (no guessing): what counts as one move, what happens on an invalid merge (rejected? costs a move?), how categories/subcategories are defined, how each mechanic works and is triggered, star thresholds, booster effects (exact), lives max + regen interval, coins sources/sinks, daily spin rewards/odds, theme unlock rules, tutorial triggers. Record in `docs/audit.md` §Rules.
4. Count realms, territories, levels, categories, unique words, locales. Export `docs/content-review.csv` (word, count, levels, locale) sorted by ascending count (rare words first = likely typos).
5. Search the whole project for: ad SDKs (AdMob, GAD*, AppLovin, Unity Ads, IronSource), IAP/StoreKit, analytics (Firebase, GameAnalytics), network calls (HTTPRequest, HTTPClient), the strings `Merge Bubbles`, `MERGE BUBBLES`, `cohere`, `COH-`. Record findings in D-MONETIZATION-FOUND and D-ANALYTICS.
6. Write `docs/locked.md`: core merge logic, mechanic implementations, level data semantics (except `moves` via Phase 8 migration), board physics/drag handling, existing art/audio assets, existing localization keys. For each: file paths + "may be wrapped via: <signals/methods>".
7. Fill D-PATHS: real paths for `{EXISTING}` placeholders and per-phase integration points (best estimate; later phases may extend with a logged reason).
8. Install GUT (or runner), create `scripts/verify.sh`, `scripts/capture.sh`, `tools/capture/capture_runner.gd`, `.cursor/hooks.json`, `.cursor/hooks/verify-stop.sh` from this pack (adapt binary path detection only).
9. Write characterization tests (`tests/characterization/`) that load real level data and drive the gameplay logic headlessly (via existing public methods/signals) for at least: a basic 2-category level, a subcategory level, one level each with Chain Lock, Animal Rescue, Mystery Capsule, Frozen, Locked, Hidden, Scrambled; assert completion state, move count changes, star result, coins awarded. If logic is not drivable headlessly, record the seam needed in `docs/audit.md` and test what is reachable (scene instantiation + signal flow).
10. Baseline capture of current screens (`docs/captures/phase-0/`) and baseline metrics (cold-start time on desktop, scene load times) in `docs/baseline.md`.

**Acceptance criteria**
- AC-0.1 WHEN `bash scripts/verify.sh full` runs on the untouched project THE SYSTEM SHALL import without errors and pass all characterization tests — Verify by: lint + unit (`tests/characterization/*`).
- AC-0.2 WHEN Phase 0 completes THE SYSTEM SHALL have `docs/audit.md` documenting engine version, architecture, every gameplay rule from §3, and counts from §4 — Verify by: MANUAL (review checklist in docs/reviews/phase-0.md next chat).
- AC-0.3 WHEN Phase 0 completes THE SYSTEM SHALL have `docs/locked.md` and D-PATHS filled with real paths — Verify by: lint (`tests/lint/test_docs_present.gd` checks files and no `{EXISTING}` left in D-PATHS).
- AC-0.4 WHEN an iOS export is configured THE SYSTEM SHALL exclude `tests/`, `tools/`, `addons/gut/` from export — Verify by: lint (`tests/lint/test_export_excludes.gd` parses export_presets.cfg).
- AC-0.5 WHEN `scripts/capture.sh 0` runs THE SYSTEM SHALL produce baseline PNGs of home, map, gameplay, popups — Verify by: capture.

---

## Phase 1 — Rebrand, cleanup, save v2, content QA
**Lead:** Apple Compliance Expert + Senior Godot Engine Architect + Word Content Editor
**Goal:** Remove every trace of the old/competitor branding and monetization code, introduce BrandConfig, a versioned save with migration, an economy config, and a content linter; fix known content bugs.
**Allowed files:** `res://ark/config/**`, `res://ark/core/save/**`, `res://ark/core/economy/**`, `tools/content_lint.gd`, `tools/level_solver.gd` (skeleton used in Phase 8), `tests/**`, `docs/**`, D-PATHS Phase 1 integration points (splash/loader assets references, strings containing old names, ad/IAP files to delete, save manager hook, level data text fixes), `project.godot` (app name only), `export_presets.cfg` (display name, min iOS version only).
**Do-not-touch:** locked gameplay logic.
**Out of scope:** new UI.
**New packages:** none.

**Build steps**
1. `brand_config.gd`: `GAME_NAME := "Word Ark"`, `STORE_NAME := "Word Ark: Animal Rescue"`, `PLAYER_ID_PREFIX := "WA-"`, `TODO_FROM_JJ_PRIVACY_URL`, `TODO_FROM_JJ_TERMS_URL`, `TODO_FROM_JJ_SUPPORT_URL`, `TODO_FROM_JJ_SUPPORT_EMAIL`, `TODO_FROM_JJ_TRADEMARK_CHECKED := false`. All other code reads names only from here.
2. Replace splash "cohere" with the small wordmark (rendered text using an existing display font, ≤ 40% width) and remove the "MERGE BUBBLES — OCEAN KINGDOM" loading logo asset usage (keep the asset file only if referenced elsewhere; otherwise delete and verify no broken references). Update display name to "Word Ark" and min iOS to 15.6 in the iOS export preset (Godot 4: `application/min_ios_version` if the option exists in this version; otherwise document the Xcode `IPHONEOS_DEPLOYMENT_TARGET` step in `docs/rules/release-checklist.md`).
3. Remove ad/IAP/purchase code found in Phase 0 completely (scripts, autoloads, plugins, export capabilities, Info.plist keys like GADApplicationIdentifier/SKAdNetworkItems, UI buttons that offered ads/purchases). Replace each former ad/purchase action with the coin-based or free alternative defined in spec §6.1, keeping the existing UI working until Phase 6 replaces it.
4. Save v2: `SaveService` (autoload) with `save_version = 2`, atomic write (write `.tmp` → rename), one rolling backup, corruption fallback to backup, and a migration from v1 that preserves levels/stars/coins/boosters/themes/lives/settings/player ID number. New fields: roster, companion, rescue_log, voyage_rank cache, combo/streak stats, fair_winds, daily (last_date, streak, shields), festival (week_id, progress), journal (cards), achievements, notification prefs, accessibility prefs, onboarding_done, returning_sheet_seen, second_wind_date, welcome_gift_given. Derive initial roster for migrated players from completed territories.
5. Economy config resource with every number from spec §6.1–6.6; `EconomyService` with pure functions (`level_reward(stars, tier, leftover_moves, combo_bonus, name_it_hits, companion)`, `continue_price(buy_index)`, `can_afford`, `spend`, `grant`). Wire existing coin grants/spends through it without changing locked logic (adapter).
6. Content linter `tools/content_lint.gd` (callable from tests): per level — unique words, category sizes valid per rule, no empty names, no forbidden strings, no double spaces/trailing spaces, word length fits bubble rule from Phase 0, scrambled words stored correctly (scrambled display handled by mechanic), all levels reference existing territories. Fix known issues: "Mcil Truck" → "Mail Truck" (category with Stamp/Parcel); any other issues the linter proves. Do not invent content changes beyond linter findings; list uncertain words in `docs/content-review.csv` with a `needs_jj_review` column.
7. Player ID display uses `WA-` + existing numeric ID.

**Acceptance criteria**
- AC-1.1 WHEN the project is scanned THE SYSTEM SHALL contain no `Merge Bubbles`, `MERGE BUBBLES`, `cohere`, `Cohere`, `COH-`, ad SDK, StoreKit/IAP or purchase symbols in exported paths — Verify by: lint (verify.sh forbidden scan + `tests/lint/test_forbidden_symbols.gd`).
- AC-1.2 WHEN a v1 save file (fixtures from Phase 0 format) is loaded THE SYSTEM SHALL migrate to v2 preserving levels, stars, coins, boosters, themes, lives, settings and player ID, and derive the roster — Verify by: unit (`tests/unit/test_save_migration.gd` with 3 fixtures: new, mid-game, late-game).
- AC-1.3 WHEN a save write is interrupted or the save is corrupted THE SYSTEM SHALL load the last good backup without crashing — Verify by: unit (`tests/unit/test_save_atomic.gd`).
- AC-1.4 WHEN EconomyService computes rewards and prices THE SYSTEM SHALL match spec §6.1 tables for all tiers and edge cases — Verify by: unit (`tests/unit/test_economy.gd`).
- AC-1.5 WHEN the content linter runs over all levels THE SYSTEM SHALL report zero errors — Verify by: lint (`tests/lint/test_content_lint.gd`).

---

## Phase 2 — Design system, MotionKit, core services
**Lead:** UI/UX Designer + Game Animation Specialist
**Goal:** A premium, reusable UI kit and motion system built on the existing colors and art style.
**Allowed files:** `res://ark/ui/theme/**`, `res://ark/ui/components/**`, `res://ark/motion/**`, `res://ark/services/{haptics,audio_fx,accessibility,input_guard}.gd`, `res://ark/fonts/**`, `tests/**`, `tools/capture/**`, `docs/**`, `project.godot` (register new autoloads only).
**Do-not-touch:** existing screens (still used until Phase 3+).
**New packages:** Atkinson Hyperlegible font files (SIL OFL) + license text in `res://ark/fonts/LICENSES/`. If the font files cannot be obtained in the agent environment → add `TODO_FROM_JJ_EASY_READ_FONT` (JJ drops the .ttf files into `res://ark/fonts/`), build and unit-test the Easy-Read logic, and do not show the Easy-Read row until the files exist. The release gate fails until this is resolved, so the shipped build always has the complete feature.

**Build steps**
1. **Tokens** (`ark_tokens.gd`/`.tres`): extract palette from existing UI (deep teal, aqua, gold accents, coral; realm tints Ocean teal, Fire ember orange/brown, Ice pale blue/lavender, Heaven pastel violet/pink). Define semantic tokens: surface, surface_raised, scrim, primary (existing green CTA), accent_gold, text_primary, text_muted, danger, success, realm_{ocean,fire,ice,heaven}_{base,glow,edge}. Spacing scale 4/8/12/16/24/32; radii 12/20/28; elevation via soft shadows (StyleBoxFlat shadow) and glass panels (semi-opaque + border).
2. **Typography**: keep existing display font for titles; body font existing; Easy-Read swaps body + labels; TextScale service multiplies font sizes (100/115/130) through Theme overrides; fallbacks for CJK.
3. **Godot Theme** resource `ark_theme.tres` covering Button, Label, Panel, PanelContainer, ScrollContainer, TabBar/TabContainer as used, LineEdit (Journal search), ProgressBar, CheckButton/Slider.
4. **Components** (each a scene + script, documented in `res://ark/ui/components/README.md`): `ArkButton` (primary/secondary/ghost/icon; press scale, haptic, disabled state, 44pt min), `ArkPanel` (glass), `BottomSheet` (grabber, swipe-down dismiss, scrim tap, safe-area padding, max height 92%), `ArkDialog` (center card for critical confirms), `Toast`, `Pill/Chip`, `ResourceCounter` (rolling digits, fly-in target), `TabBar` (4 tabs, sliding indicator, badges), `CardTile`, `StaggerList` (entrance stagger helper for VBox/Grid via wrappers), `SafeAreaContainer` (applies insets; debug override for captures), `RealmBackdrop` (layered background with optional parallax), `ProgressRing`, `StarRow`, `Badge (difficulty, rescue, treasure, wind)`.
5. **MotionKit** autoload (`res://ark/motion/motion_kit.gd`) per `docs/rules/motion.md`: presets (`press`, `release`, `pop_in`, `fade_in/out`, `slide_up/down`, `sheet_in/out`, `stagger`, `count_roll`, `fly_to`, `pulse`, `shake_soft`, `bob_loop`, `glow_loop`), realm variants, reduce-motion substitution, tween ownership (tween bound to target node; auto-kill on `tree_exiting`), `MotionKit.busy` counter for InputGuard.
6. **Services**: `HapticsService` (light/medium/success/warning; uses plugin in Phase 11, falls back to `Input.vibrate_handheld` short pulses now), `AudioFx` (UI sounds via existing audio buses; pitch-step API for combos), `AccessibilityService` (font, text scale, patterns, reduce motion pref; emits `changed`), `InputGuard` (blocks double taps and input during blocking transitions).
7. **Component gallery** dev scene `tools/ui_gallery.tscn` (not exported) showing every component in each realm tint, used by capture.

**Acceptance criteria**
- AC-2.1 WHEN any ArkButton is pressed THE SYSTEM SHALL give visual press feedback within 1 frame, haptic (if enabled) and ignore repeat taps within 300 ms — Verify by: scene (`tests/scene/test_ark_button.gd`).
- AC-2.2 WHEN a node with active MotionKit tweens exits the tree THE SYSTEM SHALL kill its tweens with no errors or orphan nodes — Verify by: scene (`tests/scene/test_motion_lifecycle.gd`, GUT orphan check).
- AC-2.3 WHEN Reduce Motion is on THE SYSTEM SHALL replace movement/scale presets with ≤ 120 ms fades and disable particles — Verify by: unit (`tests/unit/test_motion_reduce.gd`).
- AC-2.4 WHEN text scale is 130% or Easy-Read is on THE SYSTEM SHALL render every component in the gallery without clipping at 375×667 and 1024×1366 — Verify by: capture + scene (`tests/scene/test_text_fit.gd` checks label min sizes vs containers).
- AC-2.5 WHEN a BottomSheet opens on a device with safe-area insets THE SYSTEM SHALL keep all content and controls inside the safe area — Verify by: scene (`tests/scene/test_safe_area.gd` with debug insets).

---

## Phase 3 — Navigation shell, scene router, splash & loader
**Lead:** Senior Godot Engine Architect + UI/UX Designer
**Goal:** New IA with persistent tab shell and a robust scene router.
**Allowed files:** `res://ark/core/router/**`, `res://ark/ui/screens/{shell,splash,loader,ark,voyage,daily,journal,settings}/**` (screens may start minimal but must be functional — see note), `tests/**`, `docs/**`, `project.godot` (main scene + autoloads), D-PATHS Phase 3 integration points (old home/map entry wiring).
**Note on "no placeholders":** in this phase each tab must already be real: Ark shows Set Sail + resources (full hub comes in Phase 9), Voyage reuses a simple list of territories (full chart in Phase 5), Daily shows the Daily Rescue lock/unlock state with real rules (full in Phase 10), Journal shows Stats (real numbers). No "coming soon".
**Out of scope:** gameplay screen redesign.

**Build steps**
1. `SceneRouter` autoload: `push(scene_path, params)`, `pop()`, `replace()`, `open_sheet()`, `close_sheet()`, transitions (`tide_wipe` realm-tinted 450 ms, `fade` 200 ms), threaded preloading (Godot 4: `ResourceLoader.load_threaded_request/get_status/get`; Godot 3: `ResourceLoader.load_interactive`), one active screen + sheet stack, InputGuard during transitions, emits `screen_changed`.
2. `ArkShell`: ResourceBar (hearts + timer, coins), content host, TabBar; tab switch = horizontal slide 260 ms with parallax backdrop shift; remembers scroll positions per tab.
3. Splash → Loader → (onboarding if new) → Shell. Loader preloads shell + first realm backdrop; min display 600 ms to avoid flash, max wait guarded with progress.
4. Hearts timer logic moved behind `HeartsService` adapter over the existing lives system (no rule change).
5. Settings sheet (full content of spec §5.9 except notification rows that arrive in Phase 11): Sound, Music, Haptics, Language (existing system), Easy-Read, Text Size, Colorblind Patterns, Reduce Motion, Privacy/Terms/Support (open URLs from BrandConfig; when a URL is still `TODO_FROM_JJ` the row opens an in-app sheet with the bundled text of the policy summary and contact instructions — not a dead button), Copy Player ID (toast "Copied"), About (version, credits, licenses).
6. Old home/map screens are no longer reachable (keep files until Phase 13 cleanup only if referenced by locked systems; otherwise remove in Phase 13).

**Acceptance criteria**
- AC-3.1 WHEN the app launches with a fresh save THE SYSTEM SHALL show splash → loader → onboarding entry, and with a migrated save THE SYSTEM SHALL show splash → loader → Ark tab — Verify by: scene (`tests/scene/test_boot_flow.gd`).
- AC-3.2 WHEN the user switches tabs 50 times rapidly THE SYSTEM SHALL never show two screens at once, leak nodes, or throw errors — Verify by: scene (`tests/scene/test_tab_stress.gd`, orphan check).
- AC-3.3 WHEN a sheet is open and the user swipes down or taps the scrim THE SYSTEM SHALL dismiss it and restore input to the screen beneath — Verify by: scene (`tests/scene/test_sheet_dismiss.gd`).
- AC-3.4 WHEN any screen is shown at 375×667, 390×844, 430×932 and 1024×1366 with debug safe-area insets THE SYSTEM SHALL keep tab bar, resource bar and buttons fully inside the safe area — Verify by: capture + scene (`tests/scene/test_shell_safe_area.gd`).
- AC-3.5 WHEN Settings toggles change THE SYSTEM SHALL persist them via SaveService and apply them immediately — Verify by: unit (`tests/unit/test_settings_persist.gd`).

---

## Phase 4 — Onboarding & first session (cold start)
**Lead:** AAA Game Director + UX Writer
**Goal:** Establish the new positioning in the first 90 seconds; no empty screens anywhere after onboarding.
**Allowed files:** `res://ark/ui/screens/onboarding/**`, `res://ark/systems/onboarding/**`, `res://ark/data/onboarding.json`, `tests/**`, `docs/**`, D-PATHS Phase 4 integration points (tutorial hand-guide hook, Level 1 launch params).
**Out of scope:** gameplay HUD redesign (tutorial runs on the current gameplay screen until Phase 6; Phase 6 must keep it working).

**Build steps**
1. Beat 1 storm moment (existing ocean backdrop + bubble particles + octopus in bubble), skip button appears after 1.5 s.
2. Beat 2 runs real Level 1 with the existing hand guide and new copy; Rescue Pod overlay shows Pip.
3. Beat 3 first-rescue sequence (crack, hop to Ark icon, Rescue Card) — grants Pip, sets companion, collects the tutorial categories as the first Word Cards.
4. Beat 4 Ark tab with coach mark; Daily card shows "Unlocks after Level 5 — {n} to go"; Fair Winds card shows rules; Journal has the first cards; Roster shows Pip + silhouettes of others with "Complete the first level of {territory} to welcome {name}".
5. Returning-player sheet for migrated saves (spec §5.3), shown once.
6. All copy from Copy Deck; localized via existing system (new keys).

**Acceptance criteria**
- AC-4.1 WHEN a fresh install completes onboarding THE SYSTEM SHALL have Pip in the roster as Companion, ≥ 1 Word Card in Journal, and `onboarding_done = true` — Verify by: unit (`tests/unit/test_onboarding_state.gd`).
- AC-4.2 WHEN the player taps Skip during Beat 1 THE SYSTEM SHALL go directly to the Level 1 tutorial and still grant Pip on completion — Verify by: scene (`tests/scene/test_onboarding_skip.gd`).
- AC-4.3 WHEN onboarding completes THE SYSTEM SHALL show no empty list/grid on Ark, Voyage, Daily, Journal tabs — Verify by: scene (`tests/scene/test_cold_start_nonempty.gd`).
- AC-4.4 WHEN a migrated save opens for the first time THE SYSTEM SHALL skip onboarding and show the "Your voyage continues" sheet once — Verify by: scene (`tests/scene/test_returning_sheet.gd`).
- AC-4.5 WHEN onboarding runs at 375×667 and 1024×1366 THE SYSTEM SHALL show all copy without truncation in English, Deutsch and 日本語 — Verify by: capture.

---

## Phase 5 — Voyage Chart (level selection)
**Lead:** UI/UX Designer + Game Animation Specialist
**Goal:** Replace the winding-path map with the Voyage Chart.
**Allowed files:** `res://ark/ui/screens/voyage/**`, `res://ark/systems/progress/**` (read models over existing progress), `tests/**`, `docs/**`, D-PATHS Phase 5 integration points (level launch API, territory/level data readers, treasure chest claim API).
**Out of scope:** difficulty tiers numbers (Phase 8) — show tier markers using `DifficultyService` stub that returns real tiers computed by the spec formula (implemented here as a pure function; Phase 8 adds move rebalance).

**Build steps**
1. Realm carousel (snap, scale 0.92→1.0 focus, realm glow) with stars and friends counts; locked realm card shows requirement.
2. Territory island cards (horizontal snap list, completion ring, mascot portrait, level range, stars).
3. Level Grid sheet (virtualized: instantiate only visible rows + 2 buffer rows; recycle cells; must handle 2,200+ levels smoothly), difficulty/rescue/treasure badges, current-level pulse, locked cells.
4. Level Preview sheet with mechanic icons + one-liners, Fair Winds pre-equip preview, Play.
5. Treasure chests: claim from the grid cell or the territory card using the existing chest logic; coin fly-to-counter animation.
6. "Jump to current" chip scrolls carousel + list + grid.

**Acceptance criteria**
- AC-5.1 WHEN the Level Grid shows a territory with the most levels THE SYSTEM SHALL keep instantiated cells ≤ (visible + 2 rows) and scroll at ≥ 58 fps median on desktop profile — Verify by: scene (`tests/scene/test_grid_virtualization.gd`) + MANUAL device check.
- AC-5.2 WHEN the player taps a playable level THE SYSTEM SHALL open the Level Preview with correct groups, moves, mechanics, best stars — Verify by: scene (`tests/scene/test_level_preview_data.gd`).
- AC-5.3 WHEN the player taps Play THE SYSTEM SHALL launch that exact level through the existing level-launch API — Verify by: scene (`tests/scene/test_voyage_launch.gd`).
- AC-5.4 WHEN a locked level/realm is tapped THE SYSTEM SHALL show the unlock requirement and not launch — Verify by: scene (`tests/scene/test_voyage_locks.gd`).
- AC-5.5 WHEN a treasure chest is claimed THE SYSTEM SHALL grant the existing amount once and persist the claim — Verify by: unit (`tests/unit/test_chest_claim.gd`).

---

## Phase 6 — Gameplay screen, HUD and result flows
**Lead:** UI/UX Designer + Gameplay Designer + Game Animation Specialist
**Goal:** New gameplay presentation around the locked mechanics.
**Allowed files:** `res://ark/ui/screens/gameplay/**`, `res://ark/ui/screens/results/**`, `res://ark/systems/level_session/**` (session state + adapter over locked logic), `tests/**`, `docs/**`, D-PATHS Phase 6 integration points (gameplay scene root, HUD nodes, popup triggers, booster invocation API, tutorial overlay hooks).
**Do-not-touch:** locked merge/mechanic logic and board physics.

**Build steps**
1. `LevelSession` adapter: subscribes to locked logic signals (merge success/reject, category complete, rescue progress, capsule open, moves changed, level won/lost) and exposes a clean API for HUD and fun systems.
2. HUD: Pause, Group Knots, Wind counter, Rescue Pod, combo slot, Toolbelt with new booster names (D-BOOSTER-NAMES from Phase 0), Special Bubble tray slot (wired in Phase 7). Realm-skinned (rope color, dock material).
3. Pause sheet: Resume, Restart (uses 1 heart, confirm), Settings (sound/music/haptics quick toggles), Leave (confirm "You'll lose 1 heart").
4. Rescue Card results (stars, coin breakdown lines, rescued friend moment, Fair Winds progress, Next/Voyage), Out of Moves sheet (coins + Second Wind + retry), Failed sheet — per spec §5.6, all coin math via EconomyService.
5. Restyle category-complete and rescue feedback through MotionKit (realm-specific) without altering timing-sensitive logic (if logic waits for an animation signal, keep the signal contract).
6. Tutorials for mechanics re-skinned as small anchored callouts (not full popups), using rewritten copy and existing triggers.
7. Interruption handling: app background → auto-pause; returning shows Pause sheet; session state saved on pause.

**Acceptance criteria**
- AC-6.1 WHEN characterization tests run against the new gameplay screen THE SYSTEM SHALL produce identical outcomes to Phase 0 baselines — Verify by: unit (`tests/characterization/*` unchanged, now run through new scene).
- AC-6.2 WHEN moves reach 0 with groups remaining THE SYSTEM SHALL show the Out of Moves sheet with correct price, Second Wind availability, and group count — Verify by: scene (`tests/scene/test_out_of_moves.gd`).
- AC-6.3 WHEN a level is won THE SYSTEM SHALL show the Rescue Card with stars and a coin breakdown that sums to the EconomyService result and persists coins — Verify by: scene + unit (`tests/scene/test_results_card.gd`).
- AC-6.4 WHEN the app goes to background during a level THE SYSTEM SHALL pause, save session, and resume exactly — Verify by: scene (`tests/scene/test_pause_resume.gd` simulating NOTIFICATION_APPLICATION_PAUSED / focus-out).
- AC-6.5 WHEN the gameplay screen runs at 375×667 and 1024×1366 with debug insets THE SYSTEM SHALL keep HUD, Toolbelt and board inside the safe area with no overlap — Verify by: capture + scene (`tests/scene/test_gameplay_layout.gd`).

---

## Phase 7 — Juice & flow systems
**Lead:** Gameplay Designer + Game Animation Specialist
**Goal:** Ripple Combo, Special Bubbles, Treasure Tide, Fair Winds.
**Allowed files:** `res://ark/systems/{combo,special_bubbles,treasure_tide,fair_winds}/**`, `res://ark/ui/screens/gameplay/**`, `res://ark/ui/screens/results/**`, `res://ark/ui/screens/voyage/level_preview*`, `tests/**`, `docs/**`.
**Out of scope:** difficulty rebalance.

**Build steps**
1. ComboSystem (spec §6.2) driven by LevelSession events; combo chip, pitch step via AudioFx, haptic step.
2. SpecialBubbleSystem (spec §6.3) — effects call existing mechanic APIs only; realm-specific creation + use animations.
3. TreasureTide (spec §6.4) on Rescue Card; tap to fast-forward; reduce-motion instant total.
4. FairWinds (spec §6.5): streak tracking on first-attempt wins, pre-equip at level start, reset rules, UI on Ark card, Level Preview and Toolbelt wind badges.

**Acceptance criteria**
- AC-7.1 WHEN correct merges occur within 2.5 s of each other THE SYSTEM SHALL step combo x2→x4 and end it on timeout or a rejected attempt, adding the specified coin bonus — Verify by: unit (`tests/unit/test_combo.gd`).
- AC-7.2 WHEN two categories complete consecutively without a rejected attempt THE SYSTEM SHALL spawn exactly one realm-correct Special Bubble (max 1 held) — Verify by: unit (`tests/unit/test_special_spawn.gd`).
- AC-7.3 WHEN each Special Bubble is used THE SYSTEM SHALL apply its effect via existing mechanic APIs and fallback rules when no target exists — Verify by: unit (`tests/unit/test_special_effects.gd`, one case per realm + fallback).
- AC-7.4 WHEN a level is won with leftover moves THE SYSTEM SHALL award 5 coins per move capped at 60 — Verify by: unit (`tests/unit/test_treasure_tide.gd`).
- AC-7.5 WHEN the player wins 3/5/7 levels in a row on first attempt THE SYSTEM SHALL pre-equip 1/2/3 free boosters on the next level and reset on loss/quit — Verify by: unit (`tests/unit/test_fair_winds.gd`).

---

## Phase 8 — Difficulty tiers, move budgets, Name-It, near-miss
**Lead:** Gameplay Designer + QA Engineer
**Goal:** Fair, readable challenge curve with data-only migration.
**Allowed files:** `tools/level_solver.gd`, `tools/rebalance_moves.gd`, `res://ark/systems/difficulty/**`, `res://ark/systems/name_it/**`, `res://ark/data/moves_override.json` (or the level data `moves` field if Phase 0 decided in-place with backup), `res://ark/ui/screens/gameplay/**`, `tests/**`, `docs/**`.
**Do-not-touch:** level words/categories (only moves).

**Build steps**
1. Solver computes `min_moves` using the confirmed move/merge rules and mechanics (document assumptions per mechanic in `docs/decisions.md` D-SOLVER). Validate solver on Phase 0 characterization levels (min ≤ original moves always).
2. Rebalance tool writes new moves per spec §6.6 with clamp and backup of originals; generate `docs/difficulty-report.csv` (level, tier, min, original, new).
3. DifficultyService exposes tier per level; rewards multipliers applied via EconomyService; markers already shown (Phase 5) now read final data.
4. Name-It bonus row (spec §6.7) with decoys from same realm pool, non-blocking, setting toggle.
5. Near-miss copy and group count in Out of Moves sheet (already wired) verified for 1 vs many groups.

**Acceptance criteria**
- AC-8.1 WHEN the solver runs on all levels THE SYSTEM SHALL produce min_moves ≤ new moves for every level (every level solvable) — Verify by: lint (`tests/lint/test_all_levels_solvable.gd`).
- AC-8.2 WHEN tiers are computed THE SYSTEM SHALL follow the cycle rule for levels ≥ 16 and the Level 12 Hard rule — Verify by: unit (`tests/unit/test_difficulty_tiers.gd`).
- AC-8.3 WHEN moves are rebalanced THE SYSTEM SHALL respect buffers and clamps and keep originals restorable — Verify by: unit (`tests/unit/test_rebalance.gd`).
- AC-8.4 WHEN a category completes outside levels 1–5 THE SYSTEM SHALL show 3 unique options including the correct name for 3 s without blocking board input, granting +15 coins on a correct tap — Verify by: scene (`tests/scene/test_name_it.gd`).
- AC-8.5 WHEN Name-It is turned off in Settings THE SYSTEM SHALL never show the row — Verify by: unit (`tests/unit/test_name_it_toggle.gd`).

---

## Phase 9 — The Ark: roster, companions, rank, supplies, hearts, backdrops, wheel, achievements
**Lead:** AAA Game Director + Gameplay Designer + UI/UX Designer
**Goal:** Complete the Ark hub and progression meta.
**Allowed files:** `res://ark/ui/screens/ark/**`, `res://ark/systems/{roster,companion,rank,achievements,supplies,daily_wheel,backdrops}/**`, `res://ark/data/{friends.json,achievements.json}`, `tests/**`, `docs/**`, D-PATHS Phase 9 integration points (themes apply API, daily spin logic, lives refill).
**Build steps**
1. Full Ark hub (spec §5.4): deck scene with up to 8 friends idling (realm-appropriate idle motion), friend sheet, Companion selection, Set Sail, Daily/Fair Winds cards, secondary row.
2. Roster screen (30 friends: rescued + silhouettes with join requirement), Rescue Log counts.
3. Companion perks applied at level start / reward time via LevelSession + EconomyService (table in friends.json; one perk per friend; values per spec §6.8).
4. Voyage Rank thresholds + rank-up celebration (once per rank).
5. Ark Supplies sheet: buy boosters with coins (250 each, ×1 / ×3 bundles at 250/750 — no discounts that imply purchase), insufficient-coins state shows how to earn ("Win levels, Daily Rescue, Treasure Tide").
6. Hearts sheet: timer, refill all 300 coins, Practice Heart (existing rule).
7. Backdrops (existing themes) under Customize with realm filter and unlock requirements.
8. Daily Wheel restyle: free once per day, show reward odds on screen; uses existing reward logic or the documented table.
9. Achievements engine (event-driven, ≥ 25 from spec §6.8) with toast + Journal list.

**Acceptance criteria**
- AC-9.1 WHEN the player completes the first level of a territory THE SYSTEM SHALL add that territory's friend to the roster exactly once and show the join moment — Verify by: unit (`tests/unit/test_roster_join.gd`).
- AC-9.2 WHEN a Companion is active THE SYSTEM SHALL apply only that friend's perk with the specified value — Verify by: unit (`tests/unit/test_companion_perks.gd`, one case per perk type).
- AC-9.3 WHEN the player buys a booster with enough coins THE SYSTEM SHALL deduct 250 per booster and add it; with insufficient coins THE SYSTEM SHALL not change balances — Verify by: unit (`tests/unit/test_supplies.gd`).
- AC-9.4 WHEN the Daily Wheel was used today THE SYSTEM SHALL disable it until the next local day and show the time remaining — Verify by: unit (`tests/unit/test_daily_wheel.gd`).
- AC-9.5 WHEN achievement conditions are met THE SYSTEM SHALL unlock each achievement once, persist it and show one toast — Verify by: unit (`tests/unit/test_achievements.gd`).

---

## Phase 10 — Daily Rescue, Weekly Realm Festival, Word Journal
**Lead:** Gameplay Designer + Word Content Editor
**Allowed files:** `res://ark/ui/screens/{daily,journal}/**`, `res://ark/systems/{daily_rescue,festival,journal}/**`, `res://ark/data/word_cards.json`, `tests/**`, `docs/**`.
**Build steps**
1. Daily Rescue (spec §6.9) with deterministic selection, streak, shields, clock guard, no hearts used, reward via EconomyService; Daily tab full UI with 7-day track and flame animation.
2. Weekly Realm Festival (spec §6.10): deterministic realm and 10 levels per ISO week, progress, badge.
3. Word Journal (spec §6.11): cards collection on category complete, search, detail, Rescue Log, Achievements, Stats segments; segmented control with sliding indicator.
4. Author `word_cards.json` for the defined scope: plain, accurate, culture-neutral lines; `review_status: needs_jj_review`; content lint checks length limits and coverage.

**Acceptance criteria**
- AC-10.1 WHEN the date is the same THE SYSTEM SHALL select the same Daily Rescue level, and different dates select per the seed rule from the Medium pool — Verify by: unit (`tests/unit/test_daily_seed.gd`).
- AC-10.2 WHEN days are completed, missed with/without shields, or the clock moves backwards THE SYSTEM SHALL update streak and shields exactly per spec — Verify by: unit (`tests/unit/test_daily_streak.gd`, ≥ 8 cases).
- AC-10.3 WHEN the ISO week changes THE SYSTEM SHALL rotate the festival realm, pick 10 deterministic levels and reset progress — Verify by: unit (`tests/unit/test_festival.gd`).
- AC-10.4 WHEN a category completes THE SYSTEM SHALL add a Word Card once and update "words learned" — Verify by: unit (`tests/unit/test_journal.gd`).
- AC-10.5 WHEN content lint runs THE SYSTEM SHALL confirm word_cards.json covers every in-scope category with lines within length limits — Verify by: lint (`tests/lint/test_word_cards_coverage.gd`).

---

## Phase 11 — Native iOS plugin (notifications, haptics, reduce motion), accessibility & localization
**Lead:** Senior Godot Engine Architect + Apple Compliance Expert + UI/UX Designer
**Allowed files:** `res://ark/native/**`, `ios/plugins/word_ark_native/**` (plugin source + build script), `res://ark/services/{notifications,haptics,accessibility}.gd`, `res://ark/ui/screens/settings/**`, localization files (new keys only), `export_presets.cfg` (enable plugin only), `tests/**`, `docs/**`.
**New packages:** none third-party. Build a first-party Godot iOS plugin following the official "Creating iOS plugins" documentation for the exact engine version (D-ENGINE), using the matching Godot headers. If the toolchain (Xcode, headers) is unavailable in the agent environment, implement and unit-test the GDScript side + write the plugin sources and `ios/plugins/word_ark_native/BUILD.md`, then mark the binary build step BLOCKED for JJ (release gate fails until built and verified on device).

**Build steps**
1. Plugin `WordArkNative` (Objective-C/Swift per version support) exposing: `request_notification_permission()` → signal `permission_result(granted)`; `get_notification_status()`; `schedule_daily(id, hour, minute, title, body)`; `schedule_once(id, seconds, title, body)`; `cancel(id)`; `cancel_all()`; `open_app_settings()`; `is_reduce_motion_enabled()`; `impact(style)` (light/medium/heavy), `notify_feedback(type)` (success/warning/error). Uses `UNUserNotificationCenter`, `UIAccessibility`, `UIImpactFeedbackGenerator`/`UINotificationFeedbackGenerator`. iOS 15.6 compatible APIs only.
2. GDScript `NotificationService`: checks `Engine.has_singleton("WordArkNative")`; on non-iOS returns `available = false` and Settings shows "Available on iPhone and iPad" for notification rows (honest platform guard). Implements spec §6.12 scheduling rules (max 1/day, Daily reminder time picker, Hearts full one-shot), pre-prompt sheet trigger, re-schedule on app start and on settings change, cancel on toggle off.
3. HapticsService switches to plugin; AccessibilityService "System" reduce-motion reads plugin.
4. Settings: Notifications section (toggle, time picker sheet, Hearts full toggle, denied-state with Open iOS Settings).
5. Localization: every new string key present in all existing locales; no hardcoded English in scenes/scripts; length check vs containers (German and Japanese captures).
6. Colorblind patterns implemented on merged groups/states.

**Acceptance criteria**
- AC-11.1 WHEN the player first completes Level 10 or the first Daily Rescue THE SYSTEM SHALL show the soft pre-prompt once, and only "Yes" requests iOS permission — Verify by: unit (`tests/unit/test_notification_preprompt.gd` with a mock native bridge).
- AC-11.2 WHEN notifications are enabled THE SYSTEM SHALL schedule at most one notification per calendar day and cancel all when disabled — Verify by: unit (`tests/unit/test_notification_schedule.gd`).
- AC-11.3 WHEN running on a non-iOS platform THE SYSTEM SHALL report notifications unavailable without errors and show the platform note — Verify by: scene (`tests/scene/test_native_fallback.gd`).
- AC-11.4 WHEN any locale is selected THE SYSTEM SHALL have no missing translation keys for new UI — Verify by: lint (`tests/lint/test_l10n_keys.gd`).
- AC-11.5 WHEN installed on a physical iPhone THE SYSTEM SHALL deliver a scheduled test notification, play haptics and honor iOS Reduce Motion — Verify by: MANUAL (device checklist item N1–N3).

---

## Phase 12 — Performance, polish & iPad
**Lead:** Performance Optimization Engineer + Game Animation Specialist
**Allowed files:** any `res://ark/**`, `tests/**`, `tools/**`, `docs/**`, import settings of UI textures added by this project, D-PATHS Phase 12 integration points (texture import settings of realm backgrounds only if profiling proves need).
**Build steps**
1. Profile (Godot profiler + Monitors): frame time per screen, draw calls, node counts, memory, load times. Record `docs/perf-report.md` vs `docs/baseline.md`.
2. Pool bubbles' FX, particles, toasts, grid cells; preload per-realm assets and unload other realms' large backdrops when leaving; avoid per-frame allocations in `_process`; disable `_process` on idle nodes; cap particle counts; prefer CPUParticles2D where GPU particles cost more on low-end devices (choose per profiling, keep consistent with renderer).
3. Animation audit: every animation listed in `docs/rules/motion.md` table exists, is interruptible where required, has a reduce-motion variant, and is consistent per realm.
4. Battery: when no animation/input for 10 s on menus, lower to idle loops only; respect `Engine.max_fps` decision (D-FPS: 60).
5. iPad: dedicated layouts (Voyage two-pane: territories left, grid right; Journal two columns; Rescue Card centered max width 560 pt; tab bar centered max width).
6. Polish pass: alignment, spacing tokens, text contrast (≥ 4.5:1 for body text), touch targets ≥ 44 pt, empty/edge states, long-name truncation rules.

**Acceptance criteria**
- AC-12.1 WHEN the perf scene suite runs (desktop profile) THE SYSTEM SHALL keep median frame time ≤ 16.7 ms and p95 ≤ 25 ms on Ark, Voyage grid scroll, gameplay with combo + special FX, Rescue Card — Verify by: scene (`tests/perf/test_frame_budget.gd`) + MANUAL device (iPhone 8-class median ≥ 55 fps, iPhone 11-class 60 fps).
- AC-12.2 WHEN navigating through all tabs, 20 levels and back THE SYSTEM SHALL not grow node count or static memory by more than 5% after returning to the Ark — Verify by: scene (`tests/perf/test_leaks.gd`).
- AC-12.3 WHEN cold-starting THE SYSTEM SHALL reach an interactive Ark (or onboarding) in ≤ 3.5 s on an iPhone 11-class device — Verify by: MANUAL (device checklist P1).
- AC-12.4 WHEN every screen is captured at the 4 sizes with insets, 130% text and Easy-Read THE SYSTEM SHALL show no clipping/overlap — Verify by: capture (`docs/captures/phase-12/` reviewed list in progress.md).
- AC-12.5 WHEN contrast is checked on token pairs THE SYSTEM SHALL meet ≥ 4.5:1 for body text and ≥ 3:1 for large text/icons — Verify by: unit (`tests/unit/test_contrast_tokens.gd`).

---

## Phase 13 — Compliance, release prep, full regression, final report
**Lead:** Apple Compliance Expert + QA Engineer
**Allowed files:** `docs/**`, `tests/**`, `res://ark/config/brand_config.gd` (no value invention), cleanup of unreachable old UI files proven unused, `export_presets.cfg`, `ios/**` (Info.plist additions via export options), `res://ark/legal/**`.
**Build steps**
1. Remove unreachable legacy screens/assets proven unused (search references; verify no broken paths).
2. Compliance pass against `docs/rules/appstore-compliance.md` checklist; produce `docs/compliance-report.md` with evidence per item.
3. Privacy: confirm no network calls, no tracking, no ad SDK; privacy manifest (`PrivacyInfo.xcprivacy`) present in the exported Xcode project with any required-reason API declarations used by the engine version (verify what the engine generates; add only what is true). Export compliance `ITSAppUsesNonExemptEncryption = NO` if no non-exempt encryption.
4. In-app legal: Privacy Policy, Terms and Support open BrandConfig URLs; bundled short in-app summaries exist for offline viewing.
5. Store package in `docs/store/`: name, subtitle, keywords, promotional text, description (< 4,000 chars, from the draft below), What's New, screenshot storyboard captions (8), App Review notes, age-rating answers, privacy label answers.
6. Full regression: all unit/scene/lint/characterization tests; full captures; device checklist prepared.
7. `docs/FINAL-REPORT.md`: what changed, AC matrix summary, perf numbers, BLOCKED/TODO_FROM_JJ list, manual device checklist (below), release steps.

**Acceptance criteria**
- AC-13.1 WHEN `bash scripts/verify.sh full` runs THE SYSTEM SHALL pass with zero failing tests, zero engine errors, zero forbidden strings/symbols — Verify by: lint + unit + scene.
- AC-13.2 WHEN the release gate runs THE SYSTEM SHALL fail if any `TODO_FROM_JJ_*` is unresolved and list each one — Verify by: lint (`tests/lint/test_release_gate.gd`, run with `RELEASE=1`).
- AC-13.3 WHEN the store package is generated THE SYSTEM SHALL keep name ≤ 30, subtitle ≤ 30, keywords ≤ 100, description < 4,000 characters and contain no competitor or trademarked names — Verify by: lint (`tests/lint/test_store_metadata.gd`).
- AC-13.4 WHEN the app is reviewed against the compliance checklist THE SYSTEM SHALL have evidence for every item — Verify by: MANUAL (`docs/compliance-report.md`).
- AC-13.5 WHEN the device checklist is executed on iPhone (small + large) and iPad THE SYSTEM SHALL pass every item — Verify by: MANUAL (FINAL-REPORT checklist).

### Manual device checklist (copy into FINAL-REPORT)
- D1 Fresh install: onboarding → first rescue → Ark with Pip; no empty screens.
- D2 Update install over old build with progress: progress intact, returning sheet once, friends derived.
- D3 Play 10 levels across 2 realms: combo, special bubble, Treasure Tide, Fair Winds, Name-It all appear and work.
- D4 Out of moves: coin continue, Second Wind once/day, retry uses heart.
- D5 Daily Rescue complete; change date forward/back in iOS Settings: streak/shield/clock guard behave.
- D6 Notifications: pre-prompt after Level 10, permission, test schedule (debug menu in non-release builds only), toggle off cancels.
- D7 Accessibility: Easy-Read, 130% text, patterns, iOS Reduce Motion respected.
- D8 Interruptions: phone call/notification banner/background during animation and during level → resumes cleanly.
- D9 Safe areas: notch, Dynamic Island, home indicator, iPad split view not supported → app full screen correct.
- D10 Performance: smooth on oldest test device; no thermal warning after 15 min.
- D11 Airplane mode: everything works.
- D12 Legal links open (URLs filled), Copy Player ID works.

### App Store description draft (< 4,000 chars)
```
Word Ark: Animal Rescue is a cozy word puzzle adventure. A storm scattered the little ones — group words that belong together to free baby animals and bring them home to your Ark.

HOW TO PLAY
• Drag word bubbles that belong together, like Lion, Tiger and Cat.
• Complete a group to reveal its category and set a trapped friend free.
• Watch words evolve: Giant, Huge, Immense and Enormous become BIG — keep merging!
• Plan your moves. Leftover moves turn into Treasure Tide coins.

SAIL FOUR REALMS
• Ocean, Fire, Ice and Heaven, each with its own bubbles, puzzles and baby animals.
• Thousands of handcrafted levels with clear Easy, Medium, Hard and Super Hard markers.
• Chain Locks, Mystery Capsules, Frozen, Locked, Hidden and Scrambled bubbles keep every voyage fresh.

YOUR ARK
• Welcome 30 adorable friends aboard and choose a Companion with a helpful perk.
• Win in a row to catch the Fair Winds and start levels with free helpers.
• Complete two groups in a row to earn realm Special Bubbles.

EVERY DAY
• A new Daily Rescue puzzle with streak rewards.
• A Weekly Realm Festival with its own badge.
• A Word Journal that keeps every category and word you've learned.

PLAY YOUR WAY
• Easy-Read font, larger text, colorblind-friendly patterns and reduced motion.
• Optional gentle reminders — only if you want them.
• Plays fully offline.

Completely free: no ads and no in-app purchases.
```

### App Review notes draft
```
Word Ark: Animal Rescue is an original word-category puzzle game. Distinct systems: baby-animal rescue goals shown in every level, an Ark hub with 30 collectible friends that act as Companions with gameplay perks, realm-specific Special Bubbles, Fair Winds win streak, Daily Rescue with streaks, Weekly Realm Festival, and a Word Journal of learned words. Accessibility: Easy-Read font, text size, colorblind patterns, reduce motion.
No ads, no in-app purchases, no accounts, no data collection; works fully offline.
Quick path: launch → short storm intro → Level 1 tutorial → first rescue → Ark tab → Voyage tab → Daily tab → Journal tab.
Local notifications are optional and requested only after the player completes Level 10.
```
