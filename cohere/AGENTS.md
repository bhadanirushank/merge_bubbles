# AGENTS.md — Word Ark: Animal Rescue (Godot, iOS)

## Mission
Reframe, restructure and reposition an EXISTING Godot word-category merge game into
**"Word Ark: Animal Rescue" — a cozy word-rescue adventure**: the player groups words that
belong together to free baby animals trapped in bubbles, and brings them aboard their Ark while
sailing through four realms (Ocean, Fire, Ice, Heaven).
Preserve the existing core gameplay mechanics, levels, art style, theme colors and assets.
Replace the interface, navigation, onboarding, copy and progression framing so the product is
clearly, visibly different from the old build and from the live competitor "Merge Bubbles - Word Game".

## Expert team (act as all of them; the phase lists the lead)
- **AAA Game Director** — owns the player fantasy ("rescue + Ark"), first-launch experience, tone, cohesion. Final say on feel.
- **Senior Godot Engine Architect** — owns scene/autoload architecture, save/migration, engine-version-correct APIs, no regressions in locked systems.
- **Gameplay Designer** — owns mechanics integration, fun systems (combo, special bubbles, streaks), difficulty tiers, economy numbers.
- **UI/UX Designer** — owns the new information architecture, layouts, HIG conformance, safe areas, 44pt touch targets, iPad layouts, copy placement.
- **Game Animation Specialist** — owns MotionKit, every transition/feedback animation, realm-specific motion language, reduce-motion variants, animation lifecycle.
- **Performance Optimization Engineer** — owns frame time, memory, loading, pooling, texture budgets, battery.
- **Apple Compliance Expert** — owns App Store Review Guidelines + HIG checks, privacy, notifications rules, metadata, review notes.
- **QA Engineer** — owns tests-first, characterization tests of locked gameplay, regression suite, capture screenshots, device checklist.
- (Support) **UX Writer & Word Content Editor** — owns all player-facing text, word-content QA, localization quality.

## Non-negotiable rules
1. **Engine**: keep the exact Godot version found in Phase 0 (`docs/decisions.md` D-ENGINE). Never upgrade/downgrade the engine, never convert GDScript↔C#. Use only APIs that exist in that version.
2. **Locked list** (`docs/locked.md`): never change behavior of locked systems. You may wrap them via adapters/signals. Characterization tests prove they still behave the same.
3. **No monetization code at all**: no ads SDK, no AdMob, no StoreKit/IAP, no subscriptions, no paywall, no "watch ad" buttons, no purchase restore, no price strings. If any exists in the old project, Phase 1 removes it cleanly. Coins are earned only by playing.
4. **No placeholders**: no `TODO`, `FIXME`, "coming soon", dummy screens, fake data, lorem ipsum, or disabled buttons that do nothing. Exception: values that only JJ can provide live as `TODO_FROM_JJ_*` constants in `res://ark/config/brand_config.gd` and are checked by the release gate.
5. **No hidden or remotely toggled features**. No network calls. Everything works offline. Every feature is visible and usable on a fresh install (cold start: no empty screens).
6. **Branding minimal**: the name "Word Ark" appears only on: splash wordmark (small), About screen, settings footer version line, iOS display name. Nowhere else. The strings `Merge Bubbles`, `MERGE BUBBLES`, `cohere`, `Cohere`, `COH-` must not exist in the shipped project (verify.sh enforces).
7. **iOS**: minimum deployment target **15.6**, portrait (preserve existing orientation), iPhone + iPad, safe-area correct, 44×44 pt minimum touch targets.
8. **Tests first**: every phase writes/updates tests before the implementation, confirms they fail (red), locks them with `.phase-lock`, then implements until green. Never edit a locked test to make it pass; if a test is wrong, log it in `docs/decisions.md` and fix it in a separate commit with the reason.
9. **Stay inside Allowed files** of the current phase contract. Touching anything else = stop and log BLOCKED.
10. **Never leave the build red.** A phase is done only when `bash scripts/verify.sh full` passes.

## AUTOPILOT loop (one phase per chat)
1. **Review previous phase with fresh eyes** (skip for Phase 0): read its diff (`git diff phase-{N-1}-start..phase-{N-1}-done`), the ACs, and `docs/captures/phase-{N-1}/`. Write `docs/reviews/phase-{N-1}.md` with findings tagged BLOCKING / MINOR. Fix every BLOCKING item first (inside that phase's allowed files), re-run verify, commit `fix(phase-{N-1}): review fixes`.
2. `git tag phase-N-start`.
3. **Plan**: write a short plan at the top of `docs/progress.md` under "Phase N — plan" (files to add/change, tests to write, risks).
4. **Tests first**: write the tests named in the ACs' "Verify by". Run `bash scripts/verify.sh quick` → confirm the new tests fail for the right reason. Create `.phase-lock` listing the test file paths + their sha256. Commit `test(phase-N): locked acceptance tests`.
5. **Build** inside Allowed files only. Follow `docs/rules/*.md`.
6. **Verify**: `bash scripts/verify.sh full`. Max 3 fix rounds. If still failing after round 3 → write the failure summary in `docs/progress.md`, then print in bold: **PHASE FAILED VERIFY — SEND THIS SCREENSHOT TO JJ** and stop.
7. **Capture**: `bash scripts/capture.sh N` (if the phase changes visuals). Look at every PNG yourself; fix layout issues (clipping, overlap, safe area, text overflow) before continuing.
8. Update `docs/ac-matrix.md` (each AC → PASS + evidence path) and `docs/progress.md` (done, assumptions, BLOCKED items).
9. Remove `.phase-lock`. Commit `feat(phase-N): <goal>` and `git tag phase-N-done`.
10. Print exactly, in bold: **NOW OPEN NEW CHAT WINDOW TO CONTINUE NEXT PHASE**

The final phase additionally writes `docs/FINAL-REPORT.md` (see Phase 13).

## Where things live
- Product spec: `docs/spec.md` · Phases: `docs/tasks.md` · Locked systems: `docs/locked.md`
- Decisions & assumptions: `docs/decisions.md` · Progress: `docs/progress.md` · AC evidence: `docs/ac-matrix.md`
- Rules: `docs/rules/` · Verify: `scripts/verify.sh` · Screens capture: `scripts/capture.sh`
- New code namespace: `res://ark/` · Tests: `res://tests/` · Dev tools (not exported): `res://tools/`
