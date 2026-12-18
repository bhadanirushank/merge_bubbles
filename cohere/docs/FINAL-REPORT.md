# Word Ark: Animal Rescue — Final Engineering Report (Phases 0–13)

- **Branch:** `word-ark` (`cohere/`)
- **Engine:** Godot `4.7.2.stable` (`gl_compatibility`, `canvas_items` stretch)
- **Target Identity:** **Word Ark: Animal Rescue** (`com.wordark.animalrescue`), 4+ offline puzzle game — zero ads, zero IAPs, zero telemetry.

## 1. Architecture & Systems Delivered
| Phase | Scope Delivered | Key Modules |
|---|---|---|
| **0–1** | Audit, baselines, Word Ark rebrand, forbidden-symbol lint, save v1→v2 migration | `ark/config/BrandConfig`, `ark/core/save/SaveService`, `verify.sh`, `capture.sh` |
| **2–3** | Design tokens (`ArkTokens`), components, shell router (`ArkShell`), 130% Easy-Read, Settings | `ark/core/router/SceneRouter`, `ark/ui/components/*`, `ark/services/AccessibilityService` |
| **4–5** | Cold-start onboarding (Pip first rescue), 4-realm Voyage Chart (`2,350` levels, 30 territories) | `ark/systems/onboarding/*`, `ark/ui/screens/voyage/*`, `ark/systems/progress/*` |
| **6–7** | Gameplay HUD, Pause, Out-of-Moves + Second Wind, Rescue Card, Combo, Special Bubbles, Treasure Tide, Fair Winds | `ark/systems/{level_session,combo,special_bubbles,treasure_tide,fair_winds}/*`, `ark/ui/screens/{gameplay,results}/*` |
| **8** | Difficulty tier rebalancing (`2,350` solvable levels, 0 unsolvable) & opt-out Name-It | `tools/rebalance_moves.gd`, `ark/systems/{difficulty,name_it}/*`, `docs/difficulty-report.csv` |
| **9** | Ark Deck, 30 friends & 6 Companion perks, Voyage Rank, Supplies (250/750 coins), Hearts + Practice Heart, Backdrops, Daily Wheel, 28 Achievements | `ark/data/{friends,achievements}.json`, `ark/systems/{roster,companion,rank,supplies,daily_wheel,backdrops,achievements}/*` |
| **10** | Daily Rescue (Medium pool, 0 hearts, Streak Shields, clock guard), Weekly Festival (ISO week `mod 4`, 10 stages, ×1.5), Word Journal (`614` cards) | `ark/data/word_cards.json`, `ark/systems/{daily,festival,journal}/*`, `ark/ui/screens/{daily,journal}/*` |
| **11** | `WordArkNative` iOS plugin source (`BUILD.md` documented BLOCKED on Windows for JJ macOS), `NotificationService` (max 1/day + L10/Daily pre-prompt), 9-locale L10n, bubble Colorblind pattern badges | `ios/plugins/word_ark_native/*`, `ark/services/notification_service.gd`, `ark/data/localization_ark.json`, `scripts/game/bubble_entity.gd` |
| **12** | iPad two-pane Voyage & 2-col Journal layouts, WCAG contrast lint, 0 orphan leaks, frame budget profiling vs Phase 0 baseline | `docs/perf-report.md`, `tests/perf/*`, `tests/scene/test_ipad_layout.gd` |
| **13** | Offline Legal suite, `ios/PrivacyInfo.xcprivacy`, Compliance Report, App Store metadata pack & release gate | `ark/legal/*`, `ios/PrivacyInfo.xcprivacy`, `docs/compliance-report.md`, `docs/store/*` |

## 2. Verification Summary
- **Full Automated Verify (`bash scripts/verify.sh full`):** `60` test suites (`tests/unit`, `tests/lint`, `tests/characterization`, `tests/scene`, `tests/perf`), `0` failures, `0` engine errors, `0` forbidden symbols, `0` placeholder markers in `res://ark/`.
- **Level Solvability & Balance (`test_level_balance.gd` & `rebalance_moves.gd`):** All `2,350` levels verified solvable (`0` unsolvable).
- **Performance (`docs/perf-report.md`):** `load_ms = 434.1ms` (vs `476.0ms` baseline), `avg_ms = 0.458ms` (`0.586ms` on Level 2350), `orphan_delta = 0`.
- **Visual Captures (`docs/captures/phase-0..12/`):** Verified across `375x667`, `390x844`, `430x932`, and `1024x1366` iPad viewports including 130% Easy-Read & German/Japanese localization.

## 3. Pre-Submission Handoff Items Remaining for JJ
1. Populate `TODO_FROM_JJ_*` constants in [brand_config.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/ark/config/brand_config.gd) (Privacy URL, Terms URL, Support URL, Support Email, Trademark check = `true`), then run `RELEASE=1 bash scripts/verify.sh full`.
2. Compile `word_ark_native.xcframework` on macOS Xcode following `ios/plugins/word_ark_native/BUILD.md` (`AC-11.1` Xcode binary step was `BLOCKED` on Windows).
3. Review `review_status: "needs_jj_review"` clue copy in `ark/data/word_cards.json` and `docs/content-review.csv` if custom editorial edits are desired.
