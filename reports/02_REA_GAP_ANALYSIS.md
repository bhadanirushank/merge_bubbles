# 02 — REA Gap Analysis

## 1. Baseline REA State Summary (`rea-apk/`)

- **Target:** `com.games.mergebubbles` `1010.0.0 (323)` (Unity IL2CPP, Addressables 2.10.3, VContainer, UniTask, R3, DOTween, Animancer, Spine).
- **Static Inventory:** 87 UI surfaces discovered, 13 investigated statically (`S-001`..`S-013`), 74 deferred (`S-014`..`S-087`), 8 logic specs (`L-001`..`L-008`), 6 reconstruction tasks (`T-001`..`T-006`), 8 unknowns (`U-001`..`U-008`).
- **Read-Only Constraint:** All files inside `rea-apk/` and `com.games.mergebubbles/` were kept untouched and read-only.

## 2. Unknowns Closure Status After Runtime Android Investigation

| Unknown ID | Original Question | Current Status | Evidence / Resolution |
|---|---|---|---|
| **U-001** | Numeric rules: words per pop, starting moves, streak steps/reward, heart cap/refill, spin weights | **Partially Closed** | **Observed:** Streak = `5` consecutive valid merges -> `+1` move (`full_42_5.png`, `07_l2_mid1.png`); Heart cap = `5`, refill interval = `30:00`, refill cost = `1200` coins (`02_hearts.png`, `full_175_5.png`); Win reward = `50` coins (`full_102_5.png`); Revive = `+15 moves` for `1500` coins (`full_166_5.png`); Level 1=`50/6`, Level 2=`35/9`, Level 3=`38/10`. **Unverified:** Spin table weights (`L-006`) remain unverified at runtime and are kept configurable (`original design` defaults). |
| **U-002** | Runtime order of popups, real button layout, fail/win copy | **Mostly Closed** | **Observed:** Cold launch splash -> Notification prompt -> Level 1 tutorial -> `PERFECT!` (`Claim 50`) -> Level 2 -> `Out of Moves!` -> `Are you sure?` (`You will lose 1 Life!`) -> `Level failed!` (`Retry`) -> Home (`Gallery`, `Lives`, `Shop`, `Settings`, `Theme`). **Observed in Level 2->3:** `REWARD` (`Link x1`) -> `PERFECT!` -> Level 3 `Subcategories` (`New item unlocked!`). |
| **U-003** | Other ABI splits (`x86_64`, `armeabi-v7a`) | **Remains Blocked (Out of Scope)** | Only `base.apk` and `split_config.arm64_v8a.apk` exist on disk. |
| **U-004** | IL2CPP field types / enum members (`BubbleType`, `LevelFailCause`, `LevelData`) | **Unblocked Behaviorally / Statically Blocked** | Ghidra is not configured (`GHIDRA_INSTALL_DIR` unset on host). Core behavior (`BubbleType` normal/stack/category/subcategory, `LevelFailCause` out of moves) was directly observed at runtime. |
| **U-005** | Shipped Addressables `levels_assets_all` word lists | **Intentionally Unopened (Clean-Room)** | Per clean-room rule, shipped proprietary level bundles are not extracted; 35+ original levels are authored independently. |
| **U-006** | Matching iOS IPA | **Blocked (No IPA on disk)** | Documented iOS differences from `PLAY_OBSERVATION.md` only. |
| **U-007** | Signature trust verification | **Remains Unverified (Out of Scope)** | Static SHA-256 fingerprints documented in `rea-apk`. |
| **U-008** | Exact behavior of `SyllaBubble`, `ScrambledBubble`, `HiddenBubble`, `ChainLock`, `MagicMail`, `Frozen`, `Locked`, `Chameleon`, `Surprise` | **Unverified in Runtime** | Levels 1–3 on the Android device did not yet reach advanced special-bubble levels (those unlock later, e.g., Level 5–21+). Per prompt rule: *"If behavior remains unverified, keep the feature disabled or explicitly mark an original proposed implementation."* Modular hooks + cleanly documented **Original Design** implementations are provided in advanced levels (with clear labeling in reports and toggleable flags). |

## 3. Booster & Mechanic Evidence Classification

- **Drag-and-Drop Merge**: **Directly Observed** (`06_drag_red_blue.png`, `Screenrecorder`).
- **Invalid Merge Penalty (-1 move, streak reset, red flash)**: **Directly Observed** (`seq_125_142_invalid.jpg`, `timing_136_139_10fps.jpg`).
- **Category Transform & Auto-Pop (~1.2s hover + pop + fountain + wave)**: **Directly Observed** (`timing_31_35_10fps.jpg`).
- **Subcategory In-Place Transform (`Brownie`, goal +1, wave spawn)**: **Directly Observed** (`24a_subcat_1s.png`, `24b_subcat_3s.png`).
- **Link Booster (auto-highlight 4 matching bubbles with gold rings + merge category for 0 moves)**: **Directly Observed** (`21a_link_1s.png`, `21b_link_3s.png`).
- **Lightbulb Booster**: **Static-Evidence-Supported** (`CategoryRevealCoordinator` / iOS unlocked icon); exact runtime effect unverified -> **Original Design** (highlights a valid mergeable pair / incomplete stack on the board with pulsing cyan-gold halos without spending moves).
- **Compass Booster**: **Static-Evidence-Supported** (compass icon on dock, locked through Level 8); exact runtime effect unverified -> **Original Design** (automatically pulls and merges one valid matching pair on the board for 0 moves, or advances an active stack by 1 word).
- **Daily Spin, Daily Challenge, Profile Avatar/Leaderboard (`Lvl 21`)**: **Static-Evidence-Supported** + **Directly Observed lock badge (`Lvl 21`)** (`00_current.png`, `sheet_4`); exact inner UI unverified -> clean **Original Design** implementations.
