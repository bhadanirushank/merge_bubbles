# 07 — Asset Inventory

All visual, audio, shader, and level data assets inside `cohere/` were **originally authored / procedurally synthesized** for this project. Zero proprietary images, audio files, fonts, bundles, or third-party assets from `com.games.mergebubbles` or `rea-apk/` were copied.

## 1. Visual Textures (`cohere/assets/textures/`)

| File | Dimensions / Size | Usage | Origin |
|---|---|---|---|
| `mascot_home.png` | 155,721 B | Home hub floating cosmic bubble mascot | Original procedural SDF canvas (`gen_textures.mjs`) |
| `mascot_splash.png` | 131,187 B | Splash screen mascot inside iridescent orb | Original procedural SDF canvas (`gen_textures.mjs`) |
| `mascot_win.png` | 139,597 B | `PERFECT!` win modal celebration mascot | Original procedural SDF canvas (`gen_textures.mjs`) |
| `hand_pointer.png` | 2,361 B | Animated Level 1 tutorial drag gesture hand | Original procedural RGBA icon |
| `icon_arrows.png` | 873 B | Moves counter badge icon (`MOVES` pill) | Original procedural RGBA icon |
| `icon_check.png` | 675 B | Active theme checkmark in Themes & Gallery grids | Original procedural RGBA icon |
| `icon_close.png` | 494 B | Modal top-right dismiss button (`X`) | Original procedural RGBA icon |
| `icon_coin.png` | 4,362 B | Gold star-embossed coin (HUD, Home, Win, Shop, particle fly-up) | Original procedural SDF icon |
| `icon_compass.png` | 1,652 B | Compass booster dock icon & Reward modal badge | Original procedural RGBA icon |
| `icon_gallery.png` | 881 B | Home Gallery button icon | Original procedural RGBA icon |
| `icon_gear.png` | 1,304 B | Home top-right & HUD bottom-left Settings icon | Original procedural RGBA icon |
| `icon_haptics.png` | 760 B | Settings vibration/haptics toggle icon | Original procedural RGBA icon |
| `icon_heart.png` | 2,061 B | Hearts status pill & Lives modal filled life icon | Original procedural RGBA icon |
| `icon_heart_x.png` | 2,266 B | Quit confirm ("lose 1 Life") & Level failed icon | Original procedural RGBA icon |
| `icon_lightbulb.png` | 969 B | Lightbulb hint booster dock icon & Reward badge | Original procedural RGBA icon |
| `icon_link.png` | 1,332 B | Link booster dock icon & Reward badge | Original procedural RGBA icon |
| `icon_lock.png` | 1,286 B | Padlock badge on locked boosters & locked themes | Original procedural RGBA icon |
| `icon_music.png` | 891 B | Settings Music toggle icon | Original procedural RGBA icon |
| `icon_sfx.png` | 1,180 B | Settings SFX toggle icon | Original procedural RGBA icon |
| `icon_trophy.png` | 1,376 B | Home Leaderboard/Rank tile icon | Original procedural RGBA icon |

Total textures: **20 PNGs** (all verified imported via Godot `--import`).

## 2. Shaders (`cohere/shaders/`)

| File | Purpose | Compile Status |
|---|---|---|
| `res://shaders/starfield_bg.gdshader` | 3-layer parallax twinkling starfield + Milky Way nebula glow driven dynamically by `ThemeCatalog` colors (`top_color`, `mid_color`, `glow_color`, `star_tint`, `viewport_size`) | Compiled cleanly (`SHADERS_COMPILED count=2 failed=0`) |
| `res://shaders/glass_bubble.gdshader` | Fresnel iridescent rim, upper-left specular glint, inner crescent bounce, cyan completion tint, golden booster hint pulse, crimson invalid flash, frozen ice cracks overlay, and soft radial shadow | Compiled cleanly (`SHADERS_COMPILED count=2 failed=0`) |

## 3. Procedural Audio (`cohere/assets/audio/`, 44.1 kHz 16-bit PCM WAV)

All 12 WAV streams are routed through `res://default_bus_layout.tres` (`Master` -> `Music`, `SFX`, `UI`).

| File | Size | Bus | Usage |
|---|---|---|---|
| `ambient_cosmos.wav` | 705,644 B | `Music` | Seamless ambient cosmic pad (`AudioStreamWAV.LOOP_FORWARD` configured at preload) |
| `bubble_grab.wav` | 5,776 B | `SFX` | Tactile pickup chirp when dragging a bubble |
| `bubble_merge.wav` | 22,094 B | `SFX` | Harmonic merge chime (pitch-escalated via `play_merge_streak(streak_step)`) |
| `category_pop.wav` | 38,852 B | `SFX` | Sparkling arpeggiated category completion burst |
| `merge_error.wav` | 19,448 B | `SFX` | Muffled low thud on invalid merge or locked/frozen bump |
| `streak_bonus.wav` | 30,032 B | `SFX` | Ascending `+1` streak bonus chime |
| `level_win.wav` | 83,834 B | `SFX` | Triumphant major chord fanfare on `PERFECT!` victory |
| `level_fail.wav` | 49,436 B | `SFX` | Descending mellow tone on out-of-moves |
| `coin_clink.wav` | 12,392 B | `SFX` | Metallic coin shimmer when claiming coins |
| `booster_activate.wav` | 37,088 B | `SFX` | Resonant cosmic swell for Link / Lightbulb / Compass |
| `ui_click.wav` | 4,012 B | `UI` | Crisp soft button tap |
| `wave_drop.wav` | 30,032 B | `SFX` | Subtle cosmic whoosh when new bubble waves enter |

## 4. Data (`cohere/data/levels/`)

- `res://data/levels/levels.json` (184,922 B): 35 original progressive puzzle levels with normalized categories, subcategories, wave triggers, bubble modifiers, and solver-verified move budgets.
