# 03 — Screen Inventory (87 REA Surfaces + Cohere Implementation Status)

Status classification key:
- **Implemented (Observed)**: Built to match directly observed Android runtime screens.
- **Implemented (Original Design)**: Built cleanly from static REA metadata & cohesive UI style where runtime frames were unavailable.
- **Deferred (Post-MVP / Live-Ops)**: Out-of-scope commercial live-ops, ad mediation, IAP billing, or seasonal events.
- **Intentionally Excluded**: Proprietary ad/telemetry/debug/force-update surfaces omitted per clean-room rules.

| REA IDs | Surface Name | Evidence Status | Implementation Status | Notes |
|---|---|---|---|---|
| `S-001`, `S-058` | UnityPlayerLaunch / IntroScene / Splash | Directly Observed (`Screenrecorder` 0–17s, `live-01`) | **Implemented (Observed)** | Starfield, drifting glass bubbles, title, sleeping mascot, tip card, progress bar |
| `S-002`, `S-018` | HomeScene / HomeView | Directly Observed (`01-home.png`, `00_current.png`) | **Implemented (Observed)** | Top bar (Profile Lvl 21 lock, Hearts+timer, Coins, Settings), floating helmet mascot, `Gallery`, `Level N` Play button, `Leaderboard` Lvl 21 lock |
| `S-003`, `S-017` | GameScene / GameHeaderView | Directly Observed (`02-level2-start.png`, `Screenrecorder`) | **Implemented (Observed)** | Moves pill, Level+Goal pill, Coin pill, 5-slot Streak `+1` pill, physics bubble heap, Purple dock (Gear, Link, Lightbulb, Compass) |
| `S-004`, `S-078` | WinPopupView / `PERFECT!` + `RewardPopupView` | Directly Observed (`full_102_5.png`, `17b_l2_win.png`) | **Implemented (Observed)** | Starfish mascot celebration, `Next Theme` bar, `Claim 50` coins + coin fly-up, `Next Reward` bar, Booster unlock `REWARD` modal |
| `S-005`, `S-047`, `S-063` | LevelFailedPopupView / FailPopupView | Directly Observed (`full_173.png`) | **Implemented (Observed)** | `Level N` title, `X` close, red heart-X icon, `Level failed!`, green `Retry` button |
| `S-006` | RevivePopupView (`Out of Moves!`) | Directly Observed (`full_166_5.png`) | **Implemented (Observed)** | `Out of Moves!`, green `+arrows`, `+5 moves` (Free/Ad stub) and `+15 moves` (`1500` coins), `X` leads to quit/fail |
| `S-007` | LevelQuitConfirmationPopupView (`Are you sure?`) | Directly Observed (`full_170.png`) | **Implemented (Observed)** | `Are you sure?`, red heart-X + `"You will lose 1 Life!"`, confirm quit / keep playing (`+15 moves` or resume) |
| `S-008` | InGameSettingsPopupView | Directly Observed (`live-07/screen.png`) | **Implemented (Observed)** | `Settings`, Music / SFX / Haptics circle toggles, `THEMES` button, red `Quit Level` button, `X` close |
| `S-009` | MenuSettingsPopupView | Directly Observed (`full_179_5.png`) | **Implemented (Observed)** | Music / SFX / Haptics toggles, Language (`English`), `Privacy`, `Terms`, `Copy User-Id`, `Support` |
| `S-010` | ShopPopupView | Directly Observed (`03_shop.png`) | **Implemented (Observed - Local)** | Local coin packs / daily free coin claim + booster bundles (no real billing SDK) |
| `S-011`, `S-059`, `S-060` | LanguageSelection / Confirmation | Static-Evidence-Supported | **Implemented (Original Design)** | Clean language selector modal accessible from Home Settings (English + selectable locale strings) |
| `S-012` | OutOfHeartsPopupView (`Lives`) | Directly Observed (`02_hearts.png`) | **Implemented (Observed)** | `Lives`, heart timer (`30:00`), 5 heart slots, `Refill 1200` coins, `+1 Free` refill option |
| `S-014`, `S-015` | TutorialOverlayView / TutorialPanelView | Directly Observed (`live-02..06`, `Screenrecorder`) | **Implemented (Observed)** | Dimmed HUD, purple tutorial banner, animated white glove drag ghost, progression only on valid merge |
| `S-016` | CategoryRevealView | Static-Evidence-Supported | **Implemented (Original Design)** | Triggered by Lightbulb booster / category reveal highlight |
| `S-034`, `S-084` | CollectionsGalleryPopupView / ThemeSelectionPopupView | Directly Observed (`01_gallery.png`, `full_177_2.png`) | **Implemented (Observed)** | `Theme` 3-column grid (`Space` unlocked + milestone themes `Cloudy Blue`, `Golden Coast`, `Violet Sky`, etc.) + Word/Category Collections tab |
| `S-043` | DailySpinPopupView | Static-Evidence-Supported (`L-006`) | **Implemented (Original Design)** | Deterministic seeded weighted daily spin wheel accessible from Home |
| `S-056`, `S-057` | InGameBoosterPurchase / Unlocked | Directly Observed (`17b_l2_win.png`, `21a_link_1s.png`) | **Implemented (Observed)** | Booster unlock modal + in-level coin purchase (`1200` coins) when 0 charges |
| `S-066` | MechanicIntroductionPopupView (`Subcategories`) | Directly Observed (`19_l3_board.png`) | **Implemented (Observed)** | Dimmed board, `Subcategories / New item unlocked!`, visual arrow diagram, purple banner, tap to continue |
| `S-082`, `S-083`, `S-030`, `S-067`, `S-068` | Streak & Streak Tutorials | Directly Observed (HUD 5-pip `+1` meter) | **Implemented (Observed)** | 5-pip in-level `+1` move streak + post-win theme/reward streak bars |
| `S-024`, `S-031`..`S-035`, `S-036`, `S-037`..`S-042`, `S-044`, `S-071`..`S-072`, `S-086`..`S-087` | Collection sets, Daily Challenge, Profile (`Lvl 21`), Leaderboard (`Lvl 21`), Daily Bonus/Task | Static-Evidence-Supported (`Lvl 21` lock observed) | **Implemented (Original Design)** / **Gated** | Profile/Leaderboard show `Lvl 21` lock toast (`sheet_4 sec 182`) until Level 21, and unlock cleanly with local data |
| `S-013`, `S-045`, `S-046`, `S-023`, `S-054`, `S-055`, `S-076`, `S-077` | ForceUpdate, DebugInfo, DeepLink, IAP Completed/Failed, Restore | Static-Evidence-Supported | **Intentionally Excluded** | Commercial backend, live-ops IAP, and debug panels excluded per clean-room guidelines |
| `S-026`..`S-029`, `S-022`, `S-069`..`S-070`, `S-079`, `S-081`, `S-085`, `S-064`..`S-065`, `S-050`..`S-052`, `S-073`..`S-074` | Christmas Event, No-Ads/Starter/Upsell Offers, Rate Us, Magic Mail, Golden Moves | Static-Evidence-Supported | **Deferred** (38 live-ops/monetization/unverified event popups) | Documented in inventory; not surfaced as dead buttons |
| `S-019`..`S-021`, `S-048`..`S-049`, `S-053`, `S-062`, `S-075`, `S-080` | Base popup classes / generic reward containers / entry banner | Static-Evidence-Supported | **Subsumed into Reusable `BaseModal` / `PopupManager`** | Architectural base classes rather than distinct player screens |
