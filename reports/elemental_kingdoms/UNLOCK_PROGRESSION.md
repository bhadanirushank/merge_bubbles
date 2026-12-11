# Unlock Progression Architecture (2,350 Levels)

## Milestone Structure
The 30 themes interlock chronologically across the four kingdoms so players regularly experience visual variety instead of finishing one kingdom in full before seeing another:
- **Levels 0–100:** Ocean Kingdom introductory arc (`0`, `10`, `20`, `35`, `60`, `100`).
- **Levels 120–1,850:** Fire Kingdom progression interleaved with Ice & Heaven (`120`, `220`, `350`, `520`, `740`, `1000`, `1350`, `1850`).
- **Levels 150–2,050:** Ice Kingdom progression (`150`, `260`, `400`, `590`, `820`, `1100`, `1500`, `2050`).
- **Levels 180–2,300:** Heaven Kingdom progression culminating at `2,300` (`180`, `300`, `460`, `660`, `910`, `1220`, `1670`, `2300`).

Every threshold `unlock_levels` is strictly monotonically non-decreasing across the full ordered catalog (`ThemeCatalog.all_themes()`), verified automatically in `test_elemental_kingdoms.gd`.

## Milestone Celebration Flow (`GameManager` + `SaveManager` + `Main` + `Modals`)
1. When `GameManager.complete_level()` increments `completed_levels` past a theme's `unlock_levels`, the theme ID is added to `state["unlocked_themes"]` and returned in `result["newly_unlocked_themes"]`.
2. `SaveManager` persists `state["seen_theme_unlocks"]` so each milestone unlock celebration triggers **at most once**.
3. After claiming level rewards in `Main._on_level_won()`, if the newly unlocked theme has not yet been marked seen, `Modals.show_theme_unlock_modal()` displays its artwork preview, kingdom label, theme name, **"Apply Theme"** button, and **"Continue"** button without forcing the player to switch themes.
4. Selecting any theme in the upgraded **Gallery** (`All`, `Ocean`, `Fire`, `Ice`, `Heaven` filter tabs) updates the live background shader, bubble material family, particle effects, and UI accents immediately.

Visual evidence: [gallery_and_unlock.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/gallery_and_unlock.png) and [theme_unlock_celebration.png](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/elemental_kingdoms/theme_unlock_celebration.png).
