# 14 — Remaining Gaps, Limitations & Classification

Every behavior or feature in the project is classified below with transparent provenance and explicit disclosure of unverified surfaces.

## 1. Deliberate Exclusions (Non-Clone Boundaries & SDK Safety)

| Item | Reason |
|---|---|
| **AppLovin MAX / AdMob / Firebase / Adjust / Tenjin SDKs** | Commercial monetization & tracking SDKs identified in `rea-apk` static inventory were intentionally omitted. Rewarded-ad entry points (Lives refill / Second-Wind revive / Shop pouch) are replaced with clean local offline alternatives (`+1 Practice Heart`, `+5 Second Wind`, `Practice Pouch`). |
| **Google Play Billing / Real IAP** | No paid transactions implemented or executed; Shop lets players exchange earned Coins for boosters locally. |
| **Online Leaderboard & Cloud Sync** | Deferred cleanly behind the Home `Rank` tile (toast unlock message before Level 21, local `Profile` summary at Level 21+). |
| **Proprietary Assets & Level Bundles** | Zero binary assets, words, fonts, or audio were extracted from `com.games.mergebubbles` APKs into `cohere/`. |

## 2. Verification & Tooling Disclosures

1. **Direct YouTube Video Playback Unavailable (`429` Quota):**
   - The `browser` subagent hit `RESOURCE_EXHAUSTED (code 429)` when attempting to stream `https://www.youtube.com/watch?v=WAMYIegKego`.
   - Gameplay/animation reconstruction relied strictly on **directly observed** Android APK runtime sessions (`QCTCRO79MJMZW8GI`), the full **183.2s local Android screen recording** (`rea-apk/Screenrecorder-2026-12-03-13-37-03-81.mp4`), REA device frames, and the 26 sampled YouTube frame descriptions already archived in `rea-apk/blueprint/PLAY_OBSERVATION.md`.
2. **Untested Deferred Reference Surfaces:**
   - Out of `87` screens inventoried by `rea-apk`, `13` primary gameplay/navigation/dialog screens were investigated and implemented; the remaining `74` deferred Unity/SDK/remote-event/telemetry surfaces (plus levels beyond Level 3 on the live Android APK) were **not directly observed at runtime** (`[Unverified]`).
   - Advanced Cohere mechanics (`Frozen`, `Locked`, `Hidden`, `Scrambled` modifiers, `Lightbulb`, `Compass`, `Daily Spin`, `Reward` unlocks for Levels 4/7, and `Gallery`) are independently designed and verified in `cohere` via solver/rule/UI tests (`[Original Design]` / `[Inferred]` where extending beyond Level 3).
3. **Android Device Sideloading:**
   - Because official Godot `4.7.2` Android export templates are not installed on this Windows host, Cohere could not be exported as a `.apk` and sideloaded onto `QCTCRO79MJMZW8GI`. All rendering, layout, audio bus, physics, persistence, and end-to-end flows were verified under Windows OpenGL 3.3 (`540×960`) and Godot headless CLI (`4.7.2.stable`).

## 3. Recommended Next Studio Milestones (Optional Post-Delivery)

- Install `Godot_v4.7.2-stable_export_templates.tpz` and test an `arm64` debug APK directly on `QCTCRO79MJMZW8GI` to validate touchscreen thumb feel and mobile vibration intensity live.
- Add localized UI string tables (`tr()`) keyed off the Settings Language preference (`English`, `Español`, `Français`), which currently persists cleanly as a preference.
- Extend `levels.json` from 35 levels toward 100+ using `scratch/build_levels.mjs` + `test_solver.gd` validation.
