# Theme-to-Mascot Automatic Integration & Persistence

## Architecture
- **Data Catalog:** `MascotCatalog` (`cohere/scripts/core/mascot_catalog.gd`) + `ThemeCatalog` (`cohere/scripts/core/theme_catalog.gd`).
- **Single Authoritative Save Key:** `SaveManager` / `GameManager` persists only `selected_theme` (`"ocean_coral_lagoon"` by default). No conflicting independent mascot save preference exists; the displayed mascot is always derived via `ThemeCatalog.get_mascot_id_for_theme(theme_id)`.
- **Future Kingdom Extensibility:** Every theme dictionary supports `"mascot_id"`. Fire, Ice, and Heaven themes cleanly resolve through `MascotCatalog` so future animal mascots drop in with zero screen rewrites.

## Screen Integration Points
1. **Home Screen (`cohere/scripts/ui/home_view.gd`):** Uses `MascotDisplay` (`HeroMascotDisplay`, interactive tapping enabled via `MascotTapButton`). Listening to `theme_changed`, it executes `transition_to_mascot(mascot_id, "idle")` with a 0.24s smooth crossfade and cleans up outgoing snapshots automatically.
2. **Splash / Loading Screen (`cohere/scripts/ui/splash_view.gd`):** Initializes `SplashMascotDisplay` in `Sleep` state from persisted `selected_theme` (defaulting to Coral Lagoon's Octopus on fresh install).
3. **Gallery (`cohere/scripts/ui/modals.gd`):** Displays `128x128` `MascotCameo_<theme_id>` badges on Ocean cards without obscuring theme titles or lock milestones. Unlocking an environment automatically unlocks its animal with zero separate mascot purchases.
4. **Milestone Unlock Celebration (`show_theme_unlock_modal()`):** Renders the unlocked Ocean mascot's cameo portrait beside the unlocked theme title.
5. **Victory & Failure Modals (`show_perfect_win_modal()`, `show_level_failed_modal()`):** Render `WinMascotDisplay` (`Celebrate` state / `"win"` pose) and `FailedMascotDisplay` (`Disappointed` state / `"sad"` pose) matched to the active theme.

Visual proof across screens: [all_6_ocean_home_mascots.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/ocean_kingdom_mascots/all_6_ocean_home_mascots.png) and [mascot_modals_and_gallery.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/ocean_kingdom_mascots/mascot_modals_and_gallery.png).
