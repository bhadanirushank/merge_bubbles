# 01 — Reference Audit

## 1. Audited Reference Sources & Priority Hierarchy

Following the required source-of-truth hierarchy:

1. **Runtime behavior of supplied Android APK (`com.games.mergebubbles` 1010.0.0, versionCode 323)** — **Directly Observed** on physical device `2311DRK48I` (`duchamp_in`, `1220×2712`, `480 dpi`, Android 16) via ADB (`QCTCRO79MJMZW8GI`) and via the 183.2-second local Android screen recording (`rea-apk/Screenrecorder-2026-12-03-13-37-03-81.mp4`, 1220×2712 HEVC + AAC audio).
2. **Android device screenshots in REA evidence** — **Directly Observed** in `rea-apk/evidence/device-frames/` (`01-home.png`, `02-grid.png`, `02-level2-start.png`, `03-grid.png`, `live-01` through `live-07`, `screen.png`).
3. **Verified APK metadata and REA findings** — **Static-Evidence-Supported** in `rea-apk/.rea-flow/state.json`, `MANIFEST.md`, `blueprint/logic/L-001`..`L-008`, `blueprint/screens/S-001`..`S-087`.
4. **YouTube iOS gameplay video (`https://www.youtube.com/watch?v=WAMYIegKego`)** — **Partially Observed via existing REA frame log** (`rea-apk/blueprint/PLAY_OBSERVATION.md`, covering 26 sampled frames from `0:02` to `16:46`). *Disclosure:* Direct browser playback of the YouTube URL in this session was **unavailable** because the `browser` subagent encountered `RESOURCE_EXHAUSTED (code 429)` quota exhaustion; therefore no unlogged YouTube frames are claimed as directly watched.
5. **Google Play listing (`com.games.mergebubbles`)** — Context only (`rea-apk/blueprint/DATA_AND_INTERFACES.md` `B-005`).
6. **Existing Cohere Godot prototype (`cohere/`)** — Audited directly on disk and run under `Godot Engine v4.7.2.stable.official.ed1daf0bf`.

## 2. Baseline Godot Prototype (`cohere`) Audit

### Baseline Test Results (Pre-Edit)
- `Godot_v4.7.2-stable_win64_console.exe --headless --path cohere --script res://tests/test_rules.gd`: **PASS (`RULES_OK`, exit code 0)**.
- `Godot_v4.7.2-stable_win64_console.exe --headless --path cohere --script res://tests/smoke.gd`: **PASS (`SMOKE_OK`, exit code 0)**.

### Prototype Deficiencies vs. Reference APK Behavior
| Area | Existing `cohere` Prototype | Verified Reference APK Behavior | Action |
|---|---|---|---|
| **Interaction Model** | Tap bubble 1, tap bubble 2 (`_on_bubble_pressed`) | **Drag-and-drop** onto target bubble (`06_drag_red_blue.png`, `Screenrecorder`); single taps only nudge (`05a_tap1.png`) | **Replace** primary input with native touch/mouse drag-and-drop + ghost/lift feedback |
| **Invalid Merge** | Rejected with 0 move cost, no streak reset, text notice only | Consumes **1 move**, **resets streak to 0**, flashes both bubbles **crimson red** (~700ms) + bounce impulse (`seq_125_142_invalid.jpg`, `timing_136_139_10fps.jpg`) | **Implement** exact penalty, red flash shader/tween, and rebound impulse |
| **Category Completion** | Turns into `"title"` bubble and waits for player to tap it | Transforms into large cyan-blue category bubble (~0.7s), hovers with sparkles (~1.2s), **auto-pops**, increments goal, emits bubble fountain, triggers wave (`timing_31_35_10fps.jpg`) | **Replace** tap-to-clear with timed transform + auto-pop sequence |
| **Subcategory Transformation** | Deletes finished bubble and spawns `spawn_word` at `(270, 220)` | Shows `Subcategories` tutorial at Level 3; transforms completed stack (`Brownie`) briefly to large cyan bubble, increments goal (`1/10 -> 2/10`), triggers wave, and **shrinks in place** into playable word bubble (`24a/24b`) | **Implement** in-place subcategory transform |
| **Wave Spawning** | Spawns all non-held words simultaneously at level start | Spawns initial wave dropping from top; subsequent waves drop from top triggered by category pops (`13_l2_mid5.png`, `14_l2_mid6.png`) | **Implement** wave queue + pop-triggered wave drops |
| **Bottom Dock Order** | `Set` \| `Hint` \| `Link` \| `Find` | **Gear \| Link \| Lightbulb \| Compass** (`02-level2-start.png`, `live-04/bottom.png`) | **Fix** dock order & icons |
| **Boosters** | `Hint` prints text notice; `Link`/`Find` print "still locked" | `Link` unlocks after Level 2 (`REWARD x1`), highlights 4 matching bubbles with golden rings and auto-merges them for 0 moves (`21a/21b`) | **Implement** working `Link`, `Lightbulb`, `Compass` systems |
| **Win / Fail / Lives** | Basic `Win` / `Level failed` modal; no coins, no hearts, no revive | `PERFECT!` celebration + `Next Theme` (`1/10`) + `Next Reward` + `Claim 50` coin fly-up; `Out of Moves!` (`+5 Free` / `+15 1500`); `Are you sure?` (`You will lose 1 Life!`); `Level failed!` (`Retry`); `5` hearts with `30:00` refill | **Build** full flows and Home screen |
| **Visuals & Audio** | Flat `draw_circle` circles, default Godot buttons, silent | Rich translucent cosmic glass spheres, starfield, mascot, custom comic/rounded typography, audio & haptics | **Replace** with custom glass shader, original art, theme, and procedural audio |

## 3. Reconciled Cross-Build Differences (Preserved Explicitly)

| Observation | Android APK (`1010.0.0`, Observed) | iOS Video (`PLAY_OBSERVATION.md`) | Resolution in Cohere |
|---|---|---|---|
| Level 1 Moves / Goal | **50 moves / 6 goals** (`live-02/screen.png`, recording) | 50 moves / 5 goals | Data-driven per-level JSON/Resource schema |
| Level 2 Moves / Goal | **35 moves / 9 goals** (`02-level2-start.png`) | 32 moves / 8 goals | Data-driven per-level JSON/Resource schema |
| Level 3 Moves / Goal | **38 moves / 10 goals** (`20_l3_active.png`) | 32 moves / 8 goals | Data-driven per-level JSON/Resource schema |
| First Booster Unlock | **Link** unlocks after Level 2 (`17b_l2_win.png`) | Lightbulb shows `1` at Level 3 | Data-driven booster unlock table (`level_unlock`) |
| Post-Level Flow | `REWARD` (when milestone hit) -> `PERFECT!` (`Claim 50`) -> Next Level | Direct board clear -> Next Level (no win card shown) | Configurable post-level `PERFECT!` celebration matching Android APK |
| Home & Settings | Present (`01-home.png`, `live-07/screen.png`, `full_179_5.png`) | Absent in sampled iOS frames | Implemented matching Android APK |
